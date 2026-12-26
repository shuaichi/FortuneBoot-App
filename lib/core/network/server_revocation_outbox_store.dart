import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/calendar/trusted_clock.dart';
import 'package:fortuneboot/core/errors/fortune_failure.dart';
import 'package:fortuneboot/core/network/async_mutex.dart';
import 'package:fortuneboot/core/network/tofu_tls_http_client_factory.dart';
import 'package:fortuneboot/core/platform/secure_vault_port.dart';
import 'package:meta/meta.dart';

/// 单条待吊销旧 JWT 记录重放裁决结果。
enum RevocationReplayOutcome {
  /// `HTTP 200` 且合法 JSON `code == 0`：服务端已删除 `loginUserCache`，物理销毁记录。
  revokedCode0,

  /// 合法 JSON `code == 107`（`INVALID_TOKEN`）：服务端确证旧票已失效，物理销毁记录。
  alreadyInvalidCode107,

  /// 经受认证服务端 `HTTP Date` + 单调时钟确证 `trustedNow > exp + 300s`，安全销毁记录。
  expiredByTrustedServerClock,

  /// 非终态（如 `106`、`108`、反代/WAF HTML `401/403/502`、断网超时或未锚定墙钟）：强制保留待下次重放。
  retainedRetryable,
}

/// 持久化于 `VaultNamespace.serverRevocationOutbox` 的单条隔离待注销旧会话记录。
@immutable
class ServerRevocationOutboxRecord extends Equatable {
  const ServerRevocationOutboxRecord({
    required this.dedupKeySha256,
    required this.serverOriginKey,
    required this.logoutUrl,
    required this.oldJwt,
    required this.jwtExpEpochSeconds,
    required this.enqueuedAtEpochSeconds,
    required this.userId,
    this.attemptCount = 0,
    this.lastFailureReason,
  });

  factory ServerRevocationOutboxRecord.fromJsonMap(Map<String, Object?> map) {
    final String rawJwt = map['oldJwt']?.toString() ?? '';
    final int? explicitUid = (map['userId'] as num?)?.toInt();
    return ServerRevocationOutboxRecord(
      dedupKeySha256: map['dedupKeySha256']?.toString() ?? '',
      serverOriginKey: map['serverOriginKey']?.toString() ?? '',
      logoutUrl: map['logoutUrl']?.toString() ?? '',
      oldJwt: rawJwt,
      jwtExpEpochSeconds: (map['jwtExpEpochSeconds'] as num?)?.toInt() ?? 0,
      enqueuedAtEpochSeconds:
          (map['enqueuedAtEpochSeconds'] as num?)?.toInt() ?? 0,
      userId: explicitUid ?? tryExtractUserIdFromJwt(rawJwt),
      attemptCount: (map['attemptCount'] as num?)?.toInt() ?? 0,
      lastFailureReason: map['lastFailureReason']?.toString(),
    );
  }

  /// `SHA-256(oldJwt)` 64 位小写摘要（幂等去重键，绝不在日志或索引暴露明文 JWT）。
  final String dedupKeySha256;
  final String serverOriginKey;
  final String logoutUrl;
  final String oldJwt;
  final int jwtExpEpochSeconds;
  final int enqueuedAtEpochSeconds;
  final int? userId;
  final int attemptCount;
  final String? lastFailureReason;

  /// 从三段式 JWT payload 中尽力提取整型 `userId`（仅作历史兼容回退；真实服务端 `TokenService.java:167`
  /// 签发的 JWT Payload 仅含 `login_user_key` / `token` 随机 UUID，不含 `userId` Claim）。
  static int? tryExtractUserIdFromJwt(String jwt) {
    final List<String> parts = jwt.trim().split('.');
    if (parts.length != 3) {
      return null;
    }
    try {
      final String normalized = base64Url.normalize(parts[1]);
      final String decoded = utf8.decode(base64Url.decode(normalized));
      final Object? json = jsonDecode(decoded);
      if (json is! Map) {
        return null;
      }
      final Object? rawUid =
          json['userId'] ?? json['user_id'] ?? json['uid'] ?? json['sub'];
      return switch (rawUid) {
        final int v when v > 0 => v,
        final num v when v > 0 => v.toInt(),
        final String s => int.tryParse(s.trim()),
        _ => null,
      };
    } on Object {
      return null;
    }
  }

  /// 【工程约束 / 防误报】图 7E 账号自助销户（`DELETE /system/user/profile`）按 `(serverOriginKey, userId)` 擦除作用域判断：
  /// 服务端 `TokenService.createTokenAndPutUserInCache`（`TokenService.java:167`）签发的 JWT Payload 仅含随机 UUID，
  /// 不含 `userId` Claim。因此：
  /// 1. 无 `userId` 的历史记录**仅当** `targetTokenDigests`（`matchingJwts`）精确命中本会话自身退场 JWT 时才允许清理；
  /// 2. 其余场景严格按 `resolvedUid != null && resolvedUid == targetUserId` 精确匹配，
  ///    严禁按 `resolvedUid == null` 通配误删同一自托管节点上其他用户的待注销凭证！
  bool matchesUserScope({
    required String targetServerOriginKey,
    int? targetUserId,
    Set<String> targetTokenDigests = const <String>{},
  }) {
    if (serverOriginKey.trim() != targetServerOriginKey.trim()) {
      return false;
    }
    if (targetTokenDigests.contains(dedupKeySha256)) {
      return true;
    }
    final int? resolvedUid = userId ?? tryExtractUserIdFromJwt(oldJwt);
    if (targetUserId != null && targetUserId > 0) {
      return resolvedUid != null && resolvedUid == targetUserId;
    }
    return false;
  }

  ServerRevocationOutboxRecord copyWith({
    int? userId,
    int? attemptCount,
    String? lastFailureReason,
  }) {
    return ServerRevocationOutboxRecord(
      dedupKeySha256: dedupKeySha256,
      serverOriginKey: serverOriginKey,
      logoutUrl: logoutUrl,
      oldJwt: oldJwt,
      jwtExpEpochSeconds: jwtExpEpochSeconds,
      enqueuedAtEpochSeconds: enqueuedAtEpochSeconds,
      userId: userId ?? this.userId,
      attemptCount: attemptCount ?? this.attemptCount,
      lastFailureReason: lastFailureReason ?? this.lastFailureReason,
    );
  }

  Map<String, Object?> toJsonMap() => <String, Object?>{
        'dedupKeySha256': dedupKeySha256,
        'serverOriginKey': serverOriginKey,
        'logoutUrl': logoutUrl,
        'oldJwt': oldJwt,
        'jwtExpEpochSeconds': jwtExpEpochSeconds,
        'enqueuedAtEpochSeconds': enqueuedAtEpochSeconds,
        if (userId != null) 'userId': userId,
        'attemptCount': attemptCount,
        'lastFailureReason': lastFailureReason,
      };

  @override
  List<Object?> get props => <Object?>[
        dedupKeySha256,
        serverOriginKey,
        logoutUrl,
        oldJwt,
        jwtExpEpochSeconds,
        enqueuedAtEpochSeconds,
        userId,
        attemptCount,
        lastFailureReason,
      ];
}

/// 单轮 `flushOutbox()` 执行汇总报告。
@immutable
class OutboxFlushSummary extends Equatable {
  const OutboxFlushSummary({
    required this.outcomesByDedupKey,
    required this.remainingCount,
  });

  final Map<String, RevocationReplayOutcome> outcomesByDedupKey;
  final int remainingCount;

  @override
  List<Object?> get props => <Object?>[outcomesByDedupKey, remainingCount];
}

/// 隔离待注销旧 JWT 重放盒仓库（严格对齐《卷 C-01 §1.3 #3 / UML 图 5 / 图 7A / 图 7E》与门禁 `G-M1-04 / G-M5-04`）。
///
/// 【工程约束 / 防误报】
/// 仅允许以下 3 种可确证终态（加账号自助注销 `DELETE /system/user/profile` 成功后的作用域粉碎）物理销毁待注销记录：
/// 1. `HTTP 200` 且合法 JSON `code == 0`；
/// 2. 合法 JSON `code == 107`（`INVALID_TOKEN`）；
/// 3. 经受认证服务端 `HTTP Date` + 单调时钟锚定推进的 `trustedServerNow > jwtExp + 300s`；
/// 遇到 `code == 106`、`code == 108`、WAF/反代 HTML `401/403/500/502/503`、网络异常或单纯调快本地设备系统时钟，
/// **100% 强制保留记录不删**！
class ServerRevocationOutboxStore {
  ServerRevocationOutboxStore({
    required SecureVaultPort secureVault,
    required TofuTlsHttpClientFactory tlsClientFactory,
    required TrustedServerClockTracker clockTracker,
    AsyncMutex? flushMutex,
    this.requestTimeout = const Duration(seconds: 10),
  })  : _vault = secureVault,
        _tlsFactory = tlsClientFactory,
        _clockTracker = clockTracker,
        _flushMutex = flushMutex ?? AsyncMutex();

  static const String outboxListStorageKey =
      'fortune.v3.revocation_outbox.records_v1';

  /// 隔离重放盒最大保留容量：`16` 条（超出时按最早入队时间裁剪最老溢出项，绝不覆写未达终态的近邻旧票）。
  static const int maxOutboxCapacity = 16;

  /// 过期宽限冗余秒数：`300` 秒（`exp + 300s`）。
  static const int expiryGraceSeconds = 300;

  final SecureVaultPort _vault;
  final TofuTlsHttpClientFactory _tlsFactory;
  final TrustedServerClockTracker _clockTracker;
  final AsyncMutex _flushMutex;
  final Duration requestTimeout;

  static String computeTokenSha256(String jwt) =>
      crypto.sha256.convert(utf8.encode(jwt.trim())).toString().toLowerCase();

  Future<List<ServerRevocationOutboxRecord>> loadAllRecords() async {
    final String? raw = await _vault.read(
      namespace: VaultNamespace.serverRevocationOutbox,
      key: outboxListStorageKey,
    );
    if (raw == null || raw.trim().isEmpty) {
      return const <ServerRevocationOutboxRecord>[];
    }
    final Object? decoded = jsonDecode(raw);
    if (decoded is! List) {
      return const <ServerRevocationOutboxRecord>[];
    }
    return decoded
        .whereType<Map<Object?, Object?>>()
        .map(
          (Map<Object?, Object?> item) =>
              ServerRevocationOutboxRecord.fromJsonMap(
            item.map(
              (Object? k, Object? v) =>
                  MapEntry<String, Object?>(k.toString(), v),
            ),
          ),
        )
        .toList(growable: false);
  }

  /// 检查给定明文 JWT 是否已处于待注销隔离盒中（用于拦截迟到的响应头滑动续期复活已驱逐旧票）。
  Future<bool> containsJwt(String jwt) async {
    final String targetDigest = computeTokenSha256(jwt);
    final List<ServerRevocationOutboxRecord> all = await loadAllRecords();
    return all.any(
      (ServerRevocationOutboxRecord r) => r.dedupKeySha256 == targetDigest,
    );
  }

  /// Write-Ahead 幂等去重预写：同一 `SHA-256(oldJwt)` 多次崩溃重入仅保留单条记录，落盘后强制逐字节回读核验。
  ///
  /// 【工程约束 / 防误报】服务端 `TokenService.createTokenAndPutUserInCache`（`TokenService.java:167`）
  /// 签发的 JWT Payload 仅含 `login_user_key` 随机 UUID，不含 `userId` Claim；
  /// 因此入队时必须由客户端从当前会话上下文显式传入 `required int? userId`，防止同节点多账号销户作用域失准。
  Future<ServerRevocationOutboxRecord> enqueueDeduplicatedAndVerifyReadback({
    required String serverOriginKey,
    required String logoutUrl,
    required String oldJwt,
    required int jwtExpEpochSeconds,
    required int? userId,
    int? enqueuedAtEpochSeconds,
  }) async {
    final String cleanJwt = oldJwt.trim();
    if (cleanJwt.isEmpty) {
      throw ArgumentError.value(oldJwt, 'oldJwt', '待吊销旧 JWT 不能为空');
    }
    // 校验 logoutUrl 本身必须通过 HTTPS 与元数据 SSRF 门禁
    _tlsFactory.endpointGuard.parseAndValidateUrl(logoutUrl);

    final String dedupKey = computeTokenSha256(cleanJwt);
    final int nowSec = enqueuedAtEpochSeconds ??
        (DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000);
    final int? resolvedUserId =
        userId ?? ServerRevocationOutboxRecord.tryExtractUserIdFromJwt(cleanJwt);

    final List<ServerRevocationOutboxRecord> current =
        List<ServerRevocationOutboxRecord>.of(await loadAllRecords());
    final int existingIdx = current.indexWhere(
      (ServerRevocationOutboxRecord r) => r.dedupKeySha256 == dedupKey,
    );

    final ServerRevocationOutboxRecord record = ServerRevocationOutboxRecord(
      dedupKeySha256: dedupKey,
      serverOriginKey: serverOriginKey,
      logoutUrl: logoutUrl,
      oldJwt: cleanJwt,
      jwtExpEpochSeconds: jwtExpEpochSeconds,
      enqueuedAtEpochSeconds: existingIdx >= 0
          ? current[existingIdx].enqueuedAtEpochSeconds
          : nowSec,
      userId: resolvedUserId ??
          (existingIdx >= 0 ? current[existingIdx].userId : null),
      attemptCount: existingIdx >= 0 ? current[existingIdx].attemptCount : 0,
      lastFailureReason:
          existingIdx >= 0 ? current[existingIdx].lastFailureReason : null,
    );

    if (existingIdx >= 0) {
      current[existingIdx] = record;
    } else {
      current.add(record);
      while (current.length > maxOutboxCapacity) {
        current.removeAt(0);
      }
    }

    await _saveAllAndVerifyReadback(current);
    return record;
  }

  /// 按 `(serverOriginKey, userId)` 作用域统计残留待注销记录条数（供 `G-M5-04` 自助注销回读核验）。
  Future<int> countRecordsForUserScope({
    required String serverOriginKey,
    int? userId,
    Iterable<String> matchingJwts = const <String>[],
  }) async {
    final Set<String> digests = <String>{
      for (final String jwt in matchingJwts)
        if (jwt.trim().isNotEmpty) computeTokenSha256(jwt),
    };
    final List<ServerRevocationOutboxRecord> all = await loadAllRecords();
    return all
        .where(
          (ServerRevocationOutboxRecord r) => r.matchesUserScope(
            targetServerOriginKey: serverOriginKey,
            targetUserId: userId,
            targetTokenDigests: digests,
          ),
        )
        .length;
  }

  /// 图 7E 账号自助注销（`DELETE /system/user/profile` 返回 `HTTP 200 & code == 0`）后，
  /// 物理擦除当前 `(serverOriginKey, userId)` 作用域内的隔离待注销记录并逐项回读核验（保留其他账号记录）。
  Future<int> purgeRecordsForUserScopeAndVerifyReadback({
    required String serverOriginKey,
    int? userId,
    Iterable<String> matchingJwts = const <String>[],
  }) {
    return _flushMutex.synchronized<int>(() async {
      final Set<String> digests = <String>{
        for (final String jwt in matchingJwts)
          if (jwt.trim().isNotEmpty) computeTokenSha256(jwt),
      };
      final List<ServerRevocationOutboxRecord> all = await loadAllRecords();
      final List<ServerRevocationOutboxRecord> survivors = all
          .where(
            (ServerRevocationOutboxRecord r) => !r.matchesUserScope(
              targetServerOriginKey: serverOriginKey,
              targetUserId: userId,
              targetTokenDigests: digests,
            ),
          )
          .toList(growable: false);
      final int removedCount = all.length - survivors.length;
      await _saveAllAndVerifyReadback(survivors);

      final int readbackRemaining = await countRecordsForUserScope(
        serverOriginKey: serverOriginKey,
        userId: userId,
        matchingJwts: matchingJwts,
      );
      if (readbackRemaining != 0) {
        throw StateError(
          'ServerRevocationOutboxStore 作用域擦除后回读仍残留 $readbackRemaining 条记录',
        );
      }
      return removedCount;
    });
  }

  /// 单飞扫描并重放待吊销队列（可选仅过滤特定 `serverOriginKey`）。
  Future<OutboxFlushSummary> flushOutbox({
    String? filterServerOriginKey,
  }) {
    return _flushMutex.synchronized<OutboxFlushSummary>(() async {
      final List<ServerRevocationOutboxRecord> records =
          List<ServerRevocationOutboxRecord>.of(await loadAllRecords());
      if (records.isEmpty) {
        return const OutboxFlushSummary(
          outcomesByDedupKey: <String, RevocationReplayOutcome>{},
          remainingCount: 0,
        );
      }

      final Map<String, RevocationReplayOutcome> outcomes =
          <String, RevocationReplayOutcome>{};
      final List<ServerRevocationOutboxRecord> survivors =
          <ServerRevocationOutboxRecord>[];

      for (final ServerRevocationOutboxRecord record in records) {
        if (filterServerOriginKey != null &&
            record.serverOriginKey != filterServerOriginKey) {
          survivors.add(record);
          continue;
        }

        // 1. 可信服务端时钟过期裁剪（严禁使用未锚定的手机本地 DateTime.now()！）
        final int? trustedNowSec = _clockTracker.trustedServerNowEpochSeconds;
        if (trustedNowSec != null &&
            trustedNowSec > record.jwtExpEpochSeconds + expiryGraceSeconds) {
          outcomes[record.dedupKeySha256] =
              RevocationReplayOutcome.expiredByTrustedServerClock;
          continue;
        }

        // 2. 经独立隔离的受钉扎 HTTPS 信道发送 POST /logout（绝不污染当前 ActiveSessionVault）
        final (
          RevocationReplayOutcome outcome,
          String? failureReason,
        ) = await _sendIsolatedLogoutRequest(record);

        outcomes[record.dedupKeySha256] = outcome;
        if (outcome == RevocationReplayOutcome.retainedRetryable) {
          survivors.add(
            record.copyWith(
              attemptCount: record.attemptCount + 1,
              lastFailureReason: failureReason,
            ),
          );
        }
      }

      await _saveAllAndVerifyReadback(survivors);
      return OutboxFlushSummary(
        outcomesByDedupKey: outcomes,
        remainingCount: survivors.length,
      );
    });
  }

  /// 纯函数评估 HTTP 状态码与响应文本是否命中合法注销终态。
  static (RevocationReplayOutcome outcome, String? failureReason)
      evaluateHttpResponse({
    required int? httpStatus,
    required String rawBody,
  }) {
    if (httpStatus == null) {
      return (RevocationReplayOutcome.retainedRetryable, 'missing_http_status');
    }

    Map<String, Object?>? jsonObject;
    final String trimmed = rawBody.trim();
    if (trimmed.startsWith('{')) {
      try {
        final Object? decoded = jsonDecode(trimmed);
        if (decoded is Map) {
          jsonObject = decoded.map(
            (Object? k, Object? v) =>
                MapEntry<String, Object?>(k.toString(), v),
          );
        }
      } on FormatException {
        jsonObject = null;
      }
    }

    if (jsonObject == null) {
      return (
        RevocationReplayOutcome.retainedRetryable,
        'non_json_gateway_or_waf_http_$httpStatus',
      );
    }

    final Object? codeObj = jsonObject['code'];
    final int? bizCode = codeObj is num
        ? codeObj.toInt()
        : (codeObj is String ? int.tryParse(codeObj) : null);

    if (httpStatus == 200 && bizCode == FortuneBizCodes.success) {
      return (RevocationReplayOutcome.revokedCode0, null);
    }
    if (bizCode == FortuneBizCodes.invalidToken) {
      return (RevocationReplayOutcome.alreadyInvalidCode107, null);
    }

    return (
      RevocationReplayOutcome.retainedRetryable,
      'retained_http_${httpStatus}_biz_${bizCode ?? "unknown"}',
    );
  }

  Future<(RevocationReplayOutcome, String?)> _sendIsolatedLogoutRequest(
    ServerRevocationOutboxRecord record,
  ) async {
    final Dio logoutDio = Dio(
      BaseOptions(
        connectTimeout: requestTimeout,
        receiveTimeout: requestTimeout,
        followRedirects: false,
        maxRedirects: 0,
        responseType: ResponseType.plain,
        // 接收所有非 3xx HTTP 状态体以便精确识别 JSON 106/107/108 vs WAF HTML 401/403/502
        validateStatus: (int? status) =>
            status != null && (status < 300 || status >= 400),
      ),
    )..httpClientAdapter = _tlsFactory.createDioAdapter();

    try {
      final Uri targetUri =
          _tlsFactory.endpointGuard.parseAndValidateUrl(record.logoutUrl);
      final Response<String> resp = await logoutDio.postUri<String>(
        targetUri,
        data: Uint8List(0),
        options: Options(
          headers: <String, Object?>{
            'Authorization': 'Bearer ${record.oldJwt}',
          },
          followRedirects: false,
          maxRedirects: 0,
        ),
      );

      // 若为 HTTP 200 且合法 JSON ResponseDTO，同步更新受认证服务端 HTTP Date 授时锚点
      final String body = resp.data ?? '';
      final (RevocationReplayOutcome outcome, String? reason) =
          evaluateHttpResponse(
        httpStatus: resp.statusCode,
        rawBody: body,
      );
      if (outcome == RevocationReplayOutcome.revokedCode0 ||
          outcome == RevocationReplayOutcome.alreadyInvalidCode107) {
        _clockTracker.recordAuthenticatedHttpDateHeader(
          resp.headers.value('date'),
        );
      }
      return (outcome, reason);
    } on DioException catch (e) {
      return (
        RevocationReplayOutcome.retainedRetryable,
        'network_or_tls_error:${e.type.name}',
      );
    } on Object catch (e) {
      return (
        RevocationReplayOutcome.retainedRetryable,
        'replay_exception:${e.runtimeType}',
      );
    } finally {
      logoutDio.close(force: true);
    }
  }

  Future<void> _saveAllAndVerifyReadback(
    List<ServerRevocationOutboxRecord> list,
  ) async {
    final String encoded = jsonEncode(
      list
          .map((ServerRevocationOutboxRecord r) => r.toJsonMap())
          .toList(growable: false),
    );
    await _vault.write(
      namespace: VaultNamespace.serverRevocationOutbox,
      key: outboxListStorageKey,
      value: encoded,
    );
    final String? readback = await _vault.read(
      namespace: VaultNamespace.serverRevocationOutbox,
      key: outboxListStorageKey,
    );
    if (readback != encoded) {
      throw StateError('ServerRevocationOutboxStore 落盘逐字节回读校验失败');
    }
  }
}

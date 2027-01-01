import 'dart:async';
import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/contracts/request_scope_snapshot.dart';
import 'package:fortuneboot/core/contracts/session_scope_reader.dart';
import 'package:fortuneboot/core/platform/secure_vault_port.dart';
import 'package:meta/meta.dart';

/// 持久化于 `VaultNamespace.activeSession` 的当前活跃会话凭证快照。
@immutable
class ActiveSessionRecord extends Equatable {
  const ActiveSessionRecord({
    required this.serverId,
    required this.serverBaseUrl,
    required this.sessionEpoch,
    this.apiPrefix = '',
    this.serverTimezone = kDefaultServerTimezone,
    this.userId,
    this.jwtToken,
    this.jwtExpiresAtEpochSeconds,
  });

  factory ActiveSessionRecord.fromJsonString(String rawJson) {
    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! Map) {
      throw const FormatException('ActiveSessionRecord JSON 非对象结构');
    }
    return ActiveSessionRecord(
      serverId: decoded['serverId']?.toString() ?? '',
      serverBaseUrl: decoded['serverBaseUrl']?.toString() ?? '',
      apiPrefix: decoded['apiPrefix']?.toString() ?? '',
      serverTimezone:
          decoded['serverTimezone']?.toString() ?? kDefaultServerTimezone,
      userId: (decoded['userId'] as num?)?.toInt(),
      jwtToken: decoded['jwtToken']?.toString(),
      jwtExpiresAtEpochSeconds:
          (decoded['jwtExpiresAtEpochSeconds'] as num?)?.toInt(),
      sessionEpoch: (decoded['sessionEpoch'] as num?)?.toInt() ?? 0,
    );
  }

  static const ActiveSessionRecord initialEmpty = ActiveSessionRecord(
    serverId: '',
    serverBaseUrl: '',
    sessionEpoch: 0,
  );

  /// 规范化服务端源主键（`ServerOriginKey.originId`，如 `127.0.0.1:8443`）。
  final String serverId;
  final String serverBaseUrl;
  final String apiPrefix;
  final String serverTimezone;
  final int? userId;
  final String? jwtToken;
  final int? jwtExpiresAtEpochSeconds;
  final int sessionEpoch;

  bool get hasActiveJwt =>
      jwtToken != null && jwtToken!.isNotEmpty && serverId.isNotEmpty;

  RequestScopeSnapshot toScopeSnapshot({int scopeRevision = 0}) {
    if (!hasActiveJwt) {
      return RequestScopeSnapshot(
        serverId: serverId,
        apiPrefix: apiPrefix,
        serverTimezone: serverTimezone,
        sessionEpoch: sessionEpoch,
        scopeRevision: scopeRevision,
      );
    }
    return RequestScopeSnapshot(
      serverId: serverId,
      apiPrefix: apiPrefix,
      serverTimezone: serverTimezone,
      userId: userId,
      sessionEpoch: sessionEpoch,
      scopeRevision: scopeRevision,
    );
  }

  String toJsonString() => jsonEncode(<String, Object?>{
        'serverId': serverId,
        'serverBaseUrl': serverBaseUrl,
        'apiPrefix': apiPrefix,
        'serverTimezone': serverTimezone,
        'userId': userId,
        'jwtToken': jwtToken,
        'jwtExpiresAtEpochSeconds': jwtExpiresAtEpochSeconds,
        'sessionEpoch': sessionEpoch,
      });

  @override
  List<Object?> get props => <Object?>[
        serverId,
        serverBaseUrl,
        apiPrefix,
        serverTimezone,
        userId,
        jwtToken,
        jwtExpiresAtEpochSeconds,
        sessionEpoch,
      ];
}

/// 活跃会话金库管理器（`VaultNamespace.activeSession` · 提供 O(1) 内存同步镜像与强制落盘回读校验）。
///
/// 同时实现 `SessionScopeReader`，当未外部注入 L3 `ActiveScopeCubit` 时可直接作为自包含作用域读取源。
class ActiveSessionVault implements SessionScopeReader {
  ActiveSessionVault({
    required SecureVaultPort secureVault,
    this.simulateEvictionReadbackCorruptionForTest = false,
    this.onJwtRotatedHook,
    this.externalEpochFloorSource,
  }) : _vault = secureVault;

  static const String storageKey = 'fortune.v3.active_session.record_v1';

  /// JWT 缺失标准 `exp` 声明时的保守上界回退期：`30` 天（严防因解析不到 `exp` 提前误删待吊销旧票）。
  static const int conservativeFallbackTtlSeconds = 30 * 24 * 3600;

  final SecureVaultPort _vault;
  final StreamController<RequestScopeSnapshot> _scopeStreamController =
      StreamController<RequestScopeSnapshot>.broadcast();

  /// 故障注入测试开关：模拟驱逐后金库回读仍残留非空 Token 以验证换证 Step 2 硬门禁阻断。
  bool simulateEvictionReadbackCorruptionForTest;

  /// 当响应头触发滑动 Token 刷新落盘后的联动回调（如同步更新 `MultiSessionVaultStore`）。
  Future<void> Function(ActiveSessionRecord updatedRecord)? onJwtRotatedHook;

  /// 外部状态机（如 `ActiveScopeCubit`）当前内存代次下界读取源，确保双端 `sessionEpoch` 单调同频。
  int Function()? externalEpochFloorSource;

  ActiveSessionRecord _mirror = ActiveSessionRecord.initialEmpty;

  ActiveSessionRecord get currentRecord => _mirror;

  @override
  RequestScopeSnapshot get currentScopeSnapshot => _mirror.toScopeSnapshot();

  @override
  Stream<RequestScopeSnapshot> get scopeSnapshots =>
      _scopeStreamController.stream;

  /// 冷启动从 `SecureVaultPort` 恢复活跃会话快照并同步至内存镜像。
  Future<ActiveSessionRecord> loadFromVault() async {
    final String? raw = await _vault.read(
      namespace: VaultNamespace.activeSession,
      key: storageKey,
    );
    if (raw == null || raw.trim().isEmpty) {
      _mirror = ActiveSessionRecord.initialEmpty;
      _emitScope();
      return _mirror;
    }
    _mirror = ActiveSessionRecord.fromJsonString(raw);
    _emitScope();
    return _mirror;
  }

  /// 建立全新已认证会话（自动推进 `sessionEpoch++` 并执行逐字节回读确认）。
  Future<ActiveSessionRecord> establishSession({
    required String serverId,
    required String serverBaseUrl,
    required int userId,
    required String jwtToken,
    String apiPrefix = '',
    String serverTimezone = kDefaultServerTimezone,
    int? issuedAtEpochSeconds,
  }) async {
    final String cleanJwt = jwtToken.trim();
    if (cleanJwt.isEmpty) {
      throw ArgumentError.value(jwtToken, 'jwtToken', '活跃会话 JWT 不能为空');
    }
    final int nowEpochSec = issuedAtEpochSeconds ??
        (DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000);
    final int expEpochSec = extractJwtExpOrConservativeFallback(
      cleanJwt,
      issuedAtEpochSeconds: nowEpochSec,
    );

    final int externalFloor = externalEpochFloorSource?.call() ?? 0;
    final int baseEpoch = externalFloor > _mirror.sessionEpoch
        ? externalFloor
        : _mirror.sessionEpoch;
    final ActiveSessionRecord next = ActiveSessionRecord(
      serverId: serverId,
      serverBaseUrl: serverBaseUrl,
      apiPrefix: apiPrefix,
      serverTimezone: serverTimezone,
      userId: userId,
      jwtToken: cleanJwt,
      jwtExpiresAtEpochSeconds: expEpochSec,
      sessionEpoch: baseEpoch + 1,
    );
    return await _writeAndVerifyReadback(next);
  }

  /// 同一会话代次内的响应头单飞滑动换票（保持 `sessionEpoch` 不变，仅更新 `jwtToken` 与 `exp`）。
  Future<ActiveSessionRecord?> rotateJwtInSameEpoch({
    required String expectedServerId,
    required int expectedUserId,
    required int expectedSessionEpoch,
    required String newJwtToken,
    int? issuedAtEpochSeconds,
  }) async {
    if (!_mirror.hasActiveJwt ||
        _mirror.serverId != expectedServerId ||
        _mirror.userId != expectedUserId ||
        _mirror.sessionEpoch != expectedSessionEpoch) {
      return null;
    }
    final String cleanJwt = newJwtToken.trim();
    if (cleanJwt.isEmpty || cleanJwt == _mirror.jwtToken) {
      return _mirror;
    }
    final int nowEpochSec = issuedAtEpochSeconds ??
        (DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000);
    final int expEpochSec = extractJwtExpOrConservativeFallback(
      cleanJwt,
      issuedAtEpochSeconds: nowEpochSec,
    );

    final ActiveSessionRecord next = ActiveSessionRecord(
      serverId: _mirror.serverId,
      serverBaseUrl: _mirror.serverBaseUrl,
      apiPrefix: _mirror.apiPrefix,
      serverTimezone: _mirror.serverTimezone,
      userId: _mirror.userId,
      jwtToken: cleanJwt,
      jwtExpiresAtEpochSeconds: expEpochSec,
      sessionEpoch: _mirror.sessionEpoch,
    );
    final ActiveSessionRecord saved = await _writeAndVerifyReadback(next);
    await onJwtRotatedHook?.call(saved);
    return saved;
  }

  /// 强驱逐当前本地活跃会话并推进 `sessionEpoch++`（强制回读确认 `jwtToken == null`）。
  Future<ActiveSessionRecord> evictActiveSessionAndBumpEpoch() async {
    final int externalFloor = externalEpochFloorSource?.call() ?? 0;
    final int baseEpoch = externalFloor > _mirror.sessionEpoch
        ? externalFloor
        : _mirror.sessionEpoch;
    final int nextEpoch = baseEpoch + 1;
    final ActiveSessionRecord evicted = ActiveSessionRecord(
      serverId: _mirror.serverId,
      serverBaseUrl: _mirror.serverBaseUrl,
      apiPrefix: _mirror.apiPrefix,
      serverTimezone: _mirror.serverTimezone,
      sessionEpoch: nextEpoch,
    );

    final String encoded = evicted.toJsonString();
    await _vault.write(
      namespace: VaultNamespace.activeSession,
      key: storageKey,
      value: encoded,
    );

    final String? readbackRaw = await _vault.read(
      namespace: VaultNamespace.activeSession,
      key: storageKey,
    );
    if (simulateEvictionReadbackCorruptionForTest || readbackRaw != encoded) {
      throw StateError('ActiveSessionVault 驱逐落盘回读不一致');
    }
    final ActiveSessionRecord verified =
        ActiveSessionRecord.fromJsonString(readbackRaw!);
    if (verified.jwtToken != null || verified.sessionEpoch != nextEpoch) {
      throw StateError('ActiveSessionVault 驱逐后回读仍残留非空 jwtToken');
    }

    _mirror = verified;
    _emitScope();
    return verified;
  }

  /// 解析标准三段式 JWT Payload 第 2 段 JSON 的 `exp` 秒级时间戳；
  /// 若缺失 `exp` 或非标准 JWT，保守回退至 `issuedAtEpochSeconds + 30 days`。
  static int extractJwtExpOrConservativeFallback(
    String jwt, {
    int? issuedAtEpochSeconds,
  }) {
    final int baseNow = issuedAtEpochSeconds ??
        (DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000);
    final int fallback = baseNow + conservativeFallbackTtlSeconds;

    final List<String> parts = jwt.trim().split('.');
    if (parts.length != 3 || parts[1].isEmpty) {
      return fallback;
    }
    try {
      final String normalizedB64 = base64Url.normalize(parts[1]);
      final String payloadJson = utf8.decode(base64Url.decode(normalizedB64));
      final Object? decoded = jsonDecode(payloadJson);
      if (decoded is Map) {
        final Object? expVal = decoded['exp'];
        if (expVal is num && expVal.toInt() > 0) {
          return expVal.toInt();
        }
        if (expVal is String) {
          final int? parsedExp = int.tryParse(expVal);
          if (parsedExp != null && parsedExp > 0) {
            return parsedExp;
          }
        }
      }
    } on Object {
      return fallback;
    }
    return fallback;
  }

  @override
  bool isCurrentSessionEpoch(int expectedEpoch) =>
      _mirror.sessionEpoch == expectedEpoch;

  @override
  bool isCurrentScopeGeneration({
    required int expectedEpoch,
    required int expectedRevision,
  }) {
    return _mirror.sessionEpoch == expectedEpoch && expectedRevision == 0;
  }

  @override
  Future<void> onSlidingTokenRotated({
    required String serverId,
    required int userId,
    required int observedSessionEpoch,
    required String newJwt,
  }) async {
    await rotateJwtInSameEpoch(
      expectedServerId: serverId,
      expectedUserId: userId,
      expectedSessionEpoch: observedSessionEpoch,
      newJwtToken: newJwt,
    );
  }

  @override
  Future<void> onUnauthorizedSessionExpired({
    required int observedSessionEpoch,
    String? reason,
  }) async {
    if (_mirror.sessionEpoch == observedSessionEpoch && _mirror.hasActiveJwt) {
      await evictActiveSessionAndBumpEpoch();
    }
  }

  Future<ActiveSessionRecord> _writeAndVerifyReadback(
    ActiveSessionRecord target,
  ) async {
    final String encoded = target.toJsonString();
    await _vault.write(
      namespace: VaultNamespace.activeSession,
      key: storageKey,
      value: encoded,
    );
    final String? readbackRaw = await _vault.read(
      namespace: VaultNamespace.activeSession,
      key: storageKey,
    );
    if (readbackRaw != encoded) {
      throw StateError('ActiveSessionVault 写入逐字节回读比对失败');
    }
    _mirror = ActiveSessionRecord.fromJsonString(readbackRaw!);
    _emitScope();
    return _mirror;
  }

  void _emitScope() {
    if (!_scopeStreamController.isClosed) {
      _scopeStreamController.add(currentScopeSnapshot);
    }
  }

  Future<void> dispose() async {
    await _scopeStreamController.close();
  }
}

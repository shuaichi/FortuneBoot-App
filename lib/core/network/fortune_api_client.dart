import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/calendar/trusted_clock.dart';
import 'package:fortuneboot/core/contracts/request_scope_snapshot.dart';
import 'package:fortuneboot/core/contracts/session_scope_reader.dart';
import 'package:fortuneboot/core/errors/fortune_failure.dart';
import 'package:fortuneboot/core/network/anonymous_endpoint_whitelist.dart';
import 'package:fortuneboot/core/network/async_mutex.dart';
import 'package:fortuneboot/core/network/https_only_endpoint_guard.dart';
import 'package:fortuneboot/core/network/server_revocation_outbox_store.dart';
import 'package:fortuneboot/core/network/tofu_tls_http_client_factory.dart';
import 'package:fortuneboot/core/security/active_session_vault.dart';
import 'package:meta/meta.dart';

/// `M0-S7` 幂等键 `requestId` / `X-Client-Request-Id` 标准 RFC-4122 UUIDv4 生成器（36 字符，严格满足 `<= 64` 与 `^[A-Za-z0-9._:-]{1,64}$`）。
@immutable
final class UuidV4Generator {
  const UuidV4Generator();

  static final math.Random _secureRandom = math.Random.secure();

  String nextUuid({math.Random? random}) => generate(random: random);

  static String generate({math.Random? random}) {
    final math.Random rng = random ?? _secureRandom;
    final Uint8List bytes = Uint8List(16);
    for (int i = 0; i < 16; i++) {
      bytes[i] = rng.nextInt(256);
    }
    // RFC 4122 §4.4: version 4 (0100xxxx) & variant 1 (10xxxxxx)
    bytes[6] = (bytes[6] & 0x0F) | 0x40;
    bytes[8] = (bytes[8] & 0x3F) | 0x80;

    final StringBuffer sb = StringBuffer();
    for (int i = 0; i < 16; i++) {
      if (i == 4 || i == 6 || i == 8 || i == 10) {
        sb.write('-');
      }
      sb.write(bytes[i].toRadixString(16).padLeft(2, '0'));
    }
    return sb.toString();
  }
}

/// Multipart `@RequestPart("files")` 二进制附件分片值对象（供流水新建、全量 PUT 合并重装与单据分录上传复用）。
@immutable
class MultipartAttachmentPart extends Equatable {
  const MultipartAttachmentPart({
    required this.fileName,
    required this.bytes,
    required this.mimeType,
  });

  final String fileName;
  final Uint8List bytes;
  final String mimeType;

  int get sizeBytes => bytes.length;

  @override
  List<Object?> get props => <Object?>[fileName, bytes, mimeType];
}

/// 受保护接口缺少本地活跃 JWT 时的前置短路异常（零未授权报文外发）。
class UnauthenticatedSessionException implements Exception {
  const UnauthenticatedSessionException(this.message);

  final String message;

  @override
  String toString() => 'UnauthenticatedSessionException: $message';
}

/// 服务端返回 `3xx` 重定向时的零跟随拦截异常（严防 `https://` -> `http://` 或内网元数据降级跳转）。
class RedirectBlockedException implements Exception {
  const RedirectBlockedException({
    required this.statusCode,
    this.locationHeader,
  });

  final int statusCode;
  final String? locationHeader;

  @override
  String toString() =>
      'RedirectBlockedException(HTTP $statusCode -> $locationHeader)';
}

/// `M0-S7` 同 `X-Client-Request-Id` 异载荷幂等冲突异常（`code == 28016` / `30016`，严禁盲目自动重试）。
class IdempotencyPayloadConflictException implements Exception {
  const IdempotencyPayloadConflictException({
    required this.bizCode,
    required this.message,
    this.clientRequestId,
  });

  final int bizCode;
  final String message;
  final String? clientRequestId;

  @override
  String toString() =>
      'IdempotencyPayloadConflictException(code=$bizCode, '
      'requestId=$clientRequestId): $message';
}

/// 服务端确证当前 JWT 已失效（JSON `code == 107` `INVALID_TOKEN`）异常。
class FortuneSessionExpiredException implements Exception {
  const FortuneSessionExpiredException({
    required this.message,
    required this.observedSessionEpoch,
  });

  final String message;
  final int observedSessionEpoch;

  @override
  String toString() =>
      'FortuneSessionExpiredException(epoch=$observedSessionEpoch): $message';
}

/// 常规非 0 业务码异常（如 `106` 未授权、`108` 令牌处理暂态失败、`102` 限流等，绝不误清活跃会话）。
class FortuneBusinessException implements Exception {
  const FortuneBusinessException({
    required this.bizCode,
    required this.message,
  });

  final int bizCode;
  final String message;

  BusinessCodeFailure toFailure() => BusinessCodeFailure(
        bizCode: bizCode,
        message: message,
      );

  @override
  String toString() => 'FortuneBusinessException(code=$bizCode): $message';
}

/// `M0-S7` 响应头 `X-Fortune-Bill-Lifecycle` 账单生命周期枚举。
enum BillLifecycleHeader {
  active('ACTIVE'),
  recycled('RECYCLED'),
  deleted('DELETED');

  const BillLifecycleHeader(this.wireValue);

  final String wireValue;

  static BillLifecycleHeader? tryParse(String? raw) {
    if (raw == null) {
      return null;
    }
    final String upper = raw.trim().toUpperCase();
    for (final BillLifecycleHeader item in values) {
      if (item.wireValue == upper) {
        return item;
      }
    }
    return null;
  }
}

/// `FortuneApiClient` 解码后的标准响应信封（含 `ResponseDTO` 与幂等生命周期响应头）。
@immutable
class FortuneApiResponse<T> extends Equatable {
  const FortuneApiResponse({
    required this.code,
    required this.message,
    required this.httpStatus,
    this.data,
    this.billLifecycle,
    this.idempotentReplayed = false,
    this.isValidJsonEnvelope = true,
  });

  final int code;
  final String message;
  final int httpStatus;
  final T? data;
  final BillLifecycleHeader? billLifecycle;
  final bool idempotentReplayed;

  /// 响应体是否成功解析为包含合法整型 `code` 的非截断 `ResponseDTO` JSON 对象（空包或半截损坏 JSON 恒为 `false`）。
  final bool isValidJsonEnvelope;

  @override
  List<Object?> get props => <Object?>[
        code,
        message,
        httpStatus,
        data,
        billLifecycle,
        idempotentReplayed,
        isValidJsonEnvelope,
      ];
}

/// 拦截器 1：受认证 HTTPS 响应头 `HTTP Date` 可信时钟同步拦截器。
class TrustedClockSyncInterceptor extends Interceptor {
  TrustedClockSyncInterceptor({required TrustedServerClockTracker clockTracker})
      : _clockTracker = clockTracker;

  final TrustedServerClockTracker _clockTracker;

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final int? status = response.statusCode;
    if (status != null && status >= 200 && status < 300) {
      _clockTracker.recordAuthenticatedHttpDateHeader(
        response.headers.value('date'),
      );
    }
    handler.next(response);
  }
}

/// 拦截器 2：`M0-S7` 幂等请求头 `X-Client-Request-Id`、`X-Fortune-Bill-Lifecycle` 与 `28016` 冲突映射拦截器。
class IdempotencyHeaderInterceptor extends Interceptor {
  const IdempotencyHeaderInterceptor();

  static const String extraClientRequestIdKey = 'fortune.clientRequestId';
  static const String extraParsedBillLifecycleKey =
      'fortune.parsedBillLifecycle';
  static const String extraIdempotentReplayedKey =
      'fortune.idempotentReplayed';
  static const String requestHeaderName = 'X-Client-Request-Id';
  static const String responseLifecycleHeaderName = 'X-Fortune-Bill-Lifecycle';
  static const String responseReplayedHeaderName =
      'X-Fortune-Idempotent-Replayed';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final Object? rawReqId = options.extra[extraClientRequestIdKey];
    if (rawReqId is String && rawReqId.trim().isNotEmpty) {
      options.headers[requestHeaderName] = rawReqId.trim();
    }
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final BillLifecycleHeader? lifecycle = BillLifecycleHeader.tryParse(
      response.headers.value(responseLifecycleHeaderName),
    );
    if (lifecycle != null) {
      response.extra[extraParsedBillLifecycleKey] = lifecycle;
    }
    final String? rawReplayed =
        response.headers.value(responseReplayedHeaderName);
    if (rawReplayed != null && rawReplayed.trim().toLowerCase() == 'true') {
      response.extra[extraIdempotentReplayedKey] = true;
    }

    final Map<String, Object?>? dto = _tryDecodeJsonMap(response.data);
    if (dto != null) {
      final int? bizCode = _extractIntCode(dto['code']);
      if (bizCode == FortuneBizCodes.billIdempotentPayloadConflict ||
          bizCode == FortuneBizCodes.orderIdempotentPayloadConflict) {
        final String? sentReqId = response.requestOptions
            .extra[extraClientRequestIdKey]
            ?.toString();
        handler.reject(
          DioException(
            requestOptions: response.requestOptions,
            response: response,
            error: IdempotencyPayloadConflictException(
              bizCode: bizCode!,
              clientRequestId: sentReqId,
              message: dto['msg']?.toString() ?? '幂等请求号携带异构载荷冲突',
            ),
          ),
        );
        return;
      }
    }

    handler.next(response);
  }
}

/// 拦截器 3：9 路径匿名白名单剥离、单飞滑动换票与 `107` vs `106/108` 严格分流拦截器（对齐 UML 图 5 & 图 7A）。
class AuthAndSingleFlightTokenInterceptor extends Interceptor {
  AuthAndSingleFlightTokenInterceptor({
    required ActiveSessionVault activeSessionVault,
    required SessionScopeReader scopeReader,
    required ServerRevocationOutboxStore outboxStore,
    HttpsOnlyEndpointGuard endpointGuard = const HttpsOnlyEndpointGuard(),
    AsyncMutex? sessionWriteMutex,
    String apiPrefix = '',
  })  : _sessionVault = activeSessionVault,
        _scopeReader = scopeReader,
        _outboxStore = outboxStore,
        _guard = endpointGuard,
        _sessionWriteMutex = sessionWriteMutex ?? AsyncMutex(),
        _apiPrefix = apiPrefix;

  static const String _extraBoundScopeKey = 'fortune.boundScopeSnapshot';
  static const String _extraBoundJwtKey = 'fortune.boundRequestJwt';

  final ActiveSessionVault _sessionVault;
  final SessionScopeReader _scopeReader;
  final ServerRevocationOutboxStore _outboxStore;
  final HttpsOnlyEndpointGuard _guard;
  final AsyncMutex _sessionWriteMutex;
  final String _apiPrefix;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // 1. 发首字节前强制执行 HTTPS 与元数据 SSRF 门禁校验，锁死零重定向
    try {
      _guard.validateUri(options.uri);
    } on EndpointSecurityException catch (e) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: e,
        ),
      );
      return;
    }
    options
      ..followRedirects = false
      ..maxRedirects = 0;

    // 2. 9 条匿名端点白名单强制剥离 Authorization 头
    final String effectivePrefix = _apiPrefix.isNotEmpty
        ? _apiPrefix
        : _sessionVault.currentRecord.apiPrefix;
    final AnonymousEndpointWhitelist whitelist = AnonymousEndpointWhitelist(
      apiPrefix: effectivePrefix,
    );
    if (whitelist.isAnonymousPath(options.uri.path)) {
      options.headers
        ..remove('Authorization')
        ..remove('authorization');
      handler.next(options);
      return;
    }

    // 3. 受保护端点：读取活跃会话快照并绑定请求代次
    final ActiveSessionRecord activeRecord = _sessionVault.currentRecord;
    final RequestScopeSnapshot scopeSnap = _scopeReader.currentScopeSnapshot;
    if (!activeRecord.hasActiveJwt || activeRecord.userId == null) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: UnauthenticatedSessionException(
            '受保护接口缺少活跃认证会话，已前置短路: ${options.uri.path}',
          ),
        ),
      );
      return;
    }

    final RequestScopeSnapshot boundScope = RequestScopeSnapshot(
      serverId: activeRecord.serverId,
      apiPrefix: activeRecord.apiPrefix,
      serverTimezone: activeRecord.serverTimezone,
      userId: activeRecord.userId,
      sessionEpoch: activeRecord.sessionEpoch,
      scopeRevision: scopeSnap.scopeRevision,
      groupId: scopeSnap.groupId,
      bookId: scopeSnap.bookId,
      baseCurrency: scopeSnap.baseCurrency,
    );
    options.headers['Authorization'] = 'Bearer ${activeRecord.jwtToken}';
    options.extra[_extraBoundScopeKey] = boundScope;
    options.extra[_extraBoundJwtKey] = activeRecord.jwtToken;
    handler.next(options);
  }

  @override
  Future<void> onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    final int? status = response.statusCode;

    // 1. 严禁跟随任何 3xx 重定向
    if (status != null && status >= 300 && status < 400) {
      handler.reject(
        DioException(
          requestOptions: response.requestOptions,
          response: response,
          error: RedirectBlockedException(
            statusCode: status,
            locationHeader: response.headers.value('location'),
          ),
        ),
      );
      return;
    }

    final Object? boundObj =
        response.requestOptions.extra[_extraBoundScopeKey];
    final RequestScopeSnapshot? boundScope =
        boundObj is RequestScopeSnapshot ? boundObj : null;
    final String? boundJwt =
        response.requestOptions.extra[_extraBoundJwtKey]?.toString();

    // 2. 单飞响应头滑动续期（TokenService.java:132 Authorization: Bearer <newToken>）
    final String? rawAuthHeader = response.headers.value('authorization');
    if (boundScope != null &&
        boundScope.userId != null &&
        rawAuthHeader != null &&
        rawAuthHeader.trim().isNotEmpty) {
      final String rotatedJwt = _stripBearerPrefix(rawAuthHeader);
      if (rotatedJwt.isNotEmpty) {
        await _sessionWriteMutex.synchronized<void>(() async {
          final RequestScopeSnapshot liveScope =
              _scopeReader.currentScopeSnapshot;
          final ActiveSessionRecord liveRecord = _sessionVault.currentRecord;

          final bool sameTriple = liveRecord.hasActiveJwt &&
              liveScope.serverId == boundScope.serverId &&
              liveScope.userId == boundScope.userId &&
              liveScope.sessionEpoch == boundScope.sessionEpoch &&
              liveRecord.sessionEpoch == boundScope.sessionEpoch;
          if (!sameTriple) {
            return;
          }

          final bool oldInOutbox =
              boundJwt != null && await _outboxStore.containsJwt(boundJwt);
          final bool newInOutbox = await _outboxStore.containsJwt(rotatedJwt);
          if (oldInOutbox || newInOutbox) {
            return;
          }

          final ActiveSessionRecord? updated =
              await _sessionVault.rotateJwtInSameEpoch(
            expectedServerId: boundScope.serverId,
            expectedUserId: boundScope.userId!,
            expectedSessionEpoch: boundScope.sessionEpoch,
            newJwtToken: rotatedJwt,
          );
          if (updated != null && !identical(_scopeReader, _sessionVault)) {
            await _scopeReader.onSlidingTokenRotated(
              serverId: boundScope.serverId,
              userId: boundScope.userId!,
              observedSessionEpoch: boundScope.sessionEpoch,
              newJwt: rotatedJwt,
            );
          }
        });
      }
    }

    // 3. 业务码分流（107 单飞失活 vs 106/108 严格保活透传错误）
    final Map<String, Object?>? dto = _tryDecodeJsonMap(response.data);
    if (dto != null) {
      final int? bizCode = _extractIntCode(dto['code']);
      final String msg = dto['msg']?.toString() ?? '请求未通过';

      if (bizCode == FortuneBizCodes.invalidToken) {
        final int targetEpoch =
            boundScope?.sessionEpoch ?? _sessionVault.currentRecord.sessionEpoch;
        await _sessionWriteMutex.synchronized<void>(() async {
          if (_sessionVault.currentRecord.hasActiveJwt &&
              _sessionVault.currentRecord.sessionEpoch == targetEpoch) {
            await _sessionVault.evictActiveSessionAndBumpEpoch();
            if (!identical(_scopeReader, _sessionVault)) {
              await _scopeReader.onUnauthorizedSessionExpired(
                observedSessionEpoch: targetEpoch,
                reason: msg,
              );
            }
          }
        });
        handler.reject(
          DioException(
            requestOptions: response.requestOptions,
            response: response,
            error: FortuneSessionExpiredException(
              message: msg,
              observedSessionEpoch: targetEpoch,
            ),
          ),
        );
        return;
      }

      if (bizCode != null &&
          bizCode != FortuneBizCodes.success &&
          bizCode != FortuneBizCodes.billIdempotentPayloadConflict &&
          bizCode != FortuneBizCodes.orderIdempotentPayloadConflict) {
        handler.reject(
          DioException(
            requestOptions: response.requestOptions,
            response: response,
            error: FortuneBusinessException(
              bizCode: bizCode,
              message: msg,
            ),
          ),
        );
        return;
      }
    }

    handler.next(response);
  }

  static String _stripBearerPrefix(String rawHeader) {
    final String trimmed = rawHeader.trim();
    if (trimmed.toLowerCase().startsWith('bearer ')) {
      return trimmed.substring(7).trim();
    }
    return trimmed;
  }
}

/// 好记 v3.0 受认证 HTTPS 核心网络客户端（装配反 DNS 重绑定 TLS 钉扎信道与三大安全拦截器）。
class FortuneApiClient {
  FortuneApiClient({
    required ServerOriginKey origin,
    required TofuTlsHttpClientFactory tlsClientFactory,
    required ActiveSessionVault activeSessionVault,
    required ServerRevocationOutboxStore outboxStore,
    required TrustedServerClockTracker clockTracker,
    SessionScopeReader? scopeReader,
    AsyncMutex? sessionWriteMutex,
    Duration timeout = const Duration(seconds: 15),
  })  : _origin = origin,
        _tlsFactory = tlsClientFactory,
        _clockTracker = clockTracker,
        _dio = Dio(
          BaseOptions(
            baseUrl: origin.baseUri.toString(),
            connectTimeout: timeout,
            receiveTimeout: timeout,
            sendTimeout: timeout,
            followRedirects: false,
            maxRedirects: 0,
            responseType: ResponseType.plain,
            // 允许 2xx~5xx 进入响应拦截器统一解析 JSON code (106/107/108/28016) 与拦截 3xx 重定向
            validateStatus: (int? status) =>
                status != null && status >= 200 && status < 600,
          ),
        ) {
    final AsyncMutex sharedMutex = sessionWriteMutex ?? AsyncMutex();
    final SessionScopeReader effectiveScopeReader =
        scopeReader ?? activeSessionVault;

    _dio.httpClientAdapter = _tlsFactory.createDioAdapter();
    _dio.interceptors.addAll(<Interceptor>[
      TrustedClockSyncInterceptor(clockTracker: clockTracker),
      AuthAndSingleFlightTokenInterceptor(
        activeSessionVault: activeSessionVault,
        scopeReader: effectiveScopeReader,
        outboxStore: outboxStore,
        endpointGuard: _tlsFactory.endpointGuard,
        sessionWriteMutex: sharedMutex,
        apiPrefix: origin.apiPrefix,
      ),
      const IdempotencyHeaderInterceptor(),
    ]);
  }

  final ServerOriginKey _origin;
  final TofuTlsHttpClientFactory _tlsFactory;
  final TrustedServerClockTracker _clockTracker;
  final Dio _dio;

  ServerOriginKey get origin => _origin;

  TrustedServerClockTracker get clockTracker => _clockTracker;

  Future<FortuneApiResponse<Object?>> getJson(
    String pathOrUrl, {
    Map<String, Object?>? queryParameters,
    String? clientRequestId,
  }) async {
    return await _requestJson(
      method: 'GET',
      pathOrUrl: pathOrUrl,
      queryParameters: queryParameters,
      clientRequestId: clientRequestId,
    );
  }

  Future<FortuneApiResponse<Object?>> postJson(
    String pathOrUrl, {
    Object? body,
    String? clientRequestId,
  }) async {
    return await _requestJson(
      method: 'POST',
      pathOrUrl: pathOrUrl,
      body: body,
      clientRequestId: clientRequestId,
    );
  }

  Future<FortuneApiResponse<Object?>> putJson(
    String pathOrUrl, {
    Object? body,
    String? clientRequestId,
  }) async {
    return await _requestJson(
      method: 'PUT',
      pathOrUrl: pathOrUrl,
      body: body,
      clientRequestId: clientRequestId,
    );
  }

  Future<FortuneApiResponse<Object?>> patchJson(
    String pathOrUrl, {
    Object? body,
    Map<String, Object?>? queryParameters,
    String? clientRequestId,
  }) async {
    return await _requestJson(
      method: 'PATCH',
      pathOrUrl: pathOrUrl,
      queryParameters: queryParameters,
      body: body,
      clientRequestId: clientRequestId,
    );
  }

  Future<FortuneApiResponse<Object?>> deleteJson(
    String pathOrUrl, {
    Object? body,
    String? clientRequestId,
  }) async {
    return await _requestJson(
      method: 'DELETE',
      pathOrUrl: pathOrUrl,
      body: body,
      clientRequestId: clientRequestId,
    );
  }

  /// 发送 Spring Boot `@RequestPart("data") application/json` + `@RequestPart("files") List<MultipartFile>` 的 `POST` 请求。
  ///
  /// 【工程约束 / 防误报】`data` 分片必须显式声明 `Content-Type: application/json`，
  /// 否则 Spring MVC `@RequestPart("data") @Valid FortuneBillAddCommand` 会抛 `415 HttpMediaTypeNotSupportedException`！
  Future<FortuneApiResponse<Object?>> postMultipartDataAndFiles(
    String pathOrUrl, {
    required Map<String, Object?> dataJson,
    List<MultipartAttachmentPart> files = const <MultipartAttachmentPart>[],
    String? clientRequestId,
  }) async {
    return await _requestMultipartDataAndFiles(
      method: 'POST',
      pathOrUrl: pathOrUrl,
      dataJson: dataJson,
      files: files,
      clientRequestId: clientRequestId,
    );
  }

  /// 发送 Spring Boot `@RequestPart("data") application/json` + `@RequestPart("files") List<MultipartFile>` 的 `PUT` 请求（含保留旧附件 Base64 解码字节重装）。
  Future<FortuneApiResponse<Object?>> putMultipartDataAndFiles(
    String pathOrUrl, {
    required Map<String, Object?> dataJson,
    List<MultipartAttachmentPart> files = const <MultipartAttachmentPart>[],
    String? clientRequestId,
  }) async {
    return await _requestMultipartDataAndFiles(
      method: 'PUT',
      pathOrUrl: pathOrUrl,
      dataJson: dataJson,
      files: files,
      clientRequestId: clientRequestId,
    );
  }

  Future<FortuneApiResponse<Object?>> _requestMultipartDataAndFiles({
    required String method,
    required String pathOrUrl,
    required Map<String, Object?> dataJson,
    required List<MultipartAttachmentPart> files,
    String? clientRequestId,
  }) async {
    final String trimmedTarget = pathOrUrl.trim();
    if (trimmedTarget.contains('://')) {
      _tlsFactory.endpointGuard.parseAndValidateUrl(trimmedTarget);
    }

    final FormData formData = FormData();
    formData.files.add(
      MapEntry<String, MultipartFile>(
        'data',
        MultipartFile.fromString(
          jsonEncode(dataJson),
          contentType: DioMediaType.parse('application/json'),
        ),
      ),
    );
    for (final MultipartAttachmentPart part in files) {
      formData.files.add(
        MapEntry<String, MultipartFile>(
          'files',
          MultipartFile.fromBytes(
            part.bytes,
            filename: part.fileName,
            contentType: DioMediaType.parse(part.mimeType),
          ),
        ),
      );
    }

    try {
      final Response<String> resp = await _dio.request<String>(
        trimmedTarget,
        data: formData,
        options: Options(
          method: method,
          followRedirects: false,
          maxRedirects: 0,
          extra: <String, Object?>{
            IdempotencyHeaderInterceptor.extraClientRequestIdKey:
                ?clientRequestId,
          },
        ),
      );
      return _decodeStandardResponse(resp);
    } on DioException catch (e) {
      _unwrapAndThrowTypedSecurityOrBizException(e);
    }
  }

  Future<FortuneApiResponse<Object?>> _requestJson({
    required String method,
    required String pathOrUrl,
    Map<String, Object?>? queryParameters,
    Object? body,
    String? clientRequestId,
  }) async {
    // 若传入完整绝对 URL（含测试注入 http:// 或畸形 SSRF URL），在进 Dio 拼接 baseUrl 前直接执行静态门禁校验！
    final String trimmedTarget = pathOrUrl.trim();
    if (trimmedTarget.contains('://')) {
      _tlsFactory.endpointGuard.parseAndValidateUrl(trimmedTarget);
    }

    try {
      final Response<String> resp = await _dio.request<String>(
        trimmedTarget,
        data: body == null ? null : jsonEncode(body),
        queryParameters: queryParameters,
        options: Options(
          method: method,
          contentType: body == null ? null : Headers.jsonContentType,
          followRedirects: false,
          maxRedirects: 0,
          extra: <String, Object?>{
            IdempotencyHeaderInterceptor.extraClientRequestIdKey:
                ?clientRequestId,
          },
        ),
      );
      return _decodeStandardResponse(resp);
    } on DioException catch (e) {
      _unwrapAndThrowTypedSecurityOrBizException(e);
    }
  }

  FortuneApiResponse<Object?> _decodeStandardResponse(Response<String> resp) {
    final int httpStatus = resp.statusCode ?? 0;
    final Map<String, Object?>? dto = _tryDecodeJsonMap(resp.data);
    final Object? lifecycleObj =
        resp.extra[IdempotencyHeaderInterceptor.extraParsedBillLifecycleKey];
    final BillLifecycleHeader? lifecycle =
        lifecycleObj is BillLifecycleHeader ? lifecycleObj : null;
    final bool idempotentReplayed =
        resp.extra[IdempotencyHeaderInterceptor.extraIdempotentReplayedKey] ==
            true;

    if (dto == null) {
      if (httpStatus < 200 || httpStatus >= 300) {
        throw FortuneBusinessException(
          bizCode: -httpStatus,
          message: '非 JSON 网关错误响应 (HTTP $httpStatus)',
        );
      }
      return FortuneApiResponse<Object?>(
        code: FortuneBizCodes.success,
        message: 'OK',
        httpStatus: httpStatus,
        data: resp.data,
        billLifecycle: lifecycle,
        idempotentReplayed: idempotentReplayed,
        isValidJsonEnvelope: false,
      );
    }

    final int? parsedCode = _extractIntCode(dto['code']);
    return FortuneApiResponse<Object?>(
      code: parsedCode ?? FortuneBizCodes.success,
      message: dto['msg']?.toString() ?? 'OK',
      httpStatus: httpStatus,
      data: dto['data'],
      billLifecycle: lifecycle,
      idempotentReplayed: idempotentReplayed,
      isValidJsonEnvelope: parsedCode != null,
    );
  }

  Never _unwrapAndThrowTypedSecurityOrBizException(DioException e) {
    final Object? inner = e.error;
    if (inner is EndpointSecurityException) {
      throw inner;
    }
    if (inner is TlsPinMismatchException) {
      throw inner;
    }
    if (inner is UntrustedSelfSignedCertException) {
      throw inner;
    }
    if (inner is UnauthenticatedSessionException) {
      throw inner;
    }
    if (inner is RedirectBlockedException) {
      throw inner;
    }
    if (inner is IdempotencyPayloadConflictException) {
      throw inner;
    }
    if (inner is FortuneSessionExpiredException) {
      throw inner;
    }
    if (inner is FortuneBusinessException) {
      throw inner;
    }
    throw e;
  }

  void close({bool force = false}) {
    _dio.close(force: force);
  }
}

Map<String, Object?>? _tryDecodeJsonMap(Object? rawData) {
  if (rawData is Map) {
    return rawData.map(
      (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
    );
  }
  if (rawData is String) {
    final String trimmed = rawData.trim();
    if (!trimmed.startsWith('{')) {
      return null;
    }
    try {
      final Object? decoded = jsonDecode(trimmed);
      if (decoded is Map) {
        return decoded.map(
          (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
        );
      }
    } on FormatException {
      return null;
    }
  }
  return null;
}

int? _extractIntCode(Object? rawCode) {
  if (rawCode is num) {
    return rawCode.toInt();
  }
  if (rawCode is String) {
    return int.tryParse(rawCode.trim());
  }
  return null;
}

import 'dart:async';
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

/// 原始二进制响应信封（`ResponseType.bytes`，供标准模板下载、可回导子集 Excel 导出与 `POST /fortune/bill/{bookId}/import` 双 `Content-Type` 分支路由使用）。
@immutable
class FortuneRawBytesResponse extends Equatable {
  const FortuneRawBytesResponse({
    required this.httpStatus,
    required this.bytes,
    required this.contentType,
    this.contentDisposition,
  });

  final int httpStatus;
  final Uint8List bytes;
  final String contentType;
  final String? contentDisposition;

  /// 判断响应头是否声明为 JSON（`application/json` 或 `+json`）。
  bool get hasJsonContentType {
    final String lower = contentType.trim().toLowerCase();
    return lower.contains('application/json') || lower.contains('+json');
  }

  /// 判断响应头或魔数是否为二进制工作簿 / 八位字节流（如 `application/octet-stream`、Excel MIME 或 ZIP/OLE2 魔数）。
  bool get isBinaryWorkbookOrOctetStream {
    final String lower = contentType.trim().toLowerCase();
    if (lower.contains('application/octet-stream') ||
        lower.contains('spreadsheetml') ||
        lower.contains('ms-excel') ||
        lower.contains('application/zip')) {
      return true;
    }
    // ZIP/XLSX (`PK\x03\x04` = `0x50, 0x4B`) 或 Legacy XLS OLE2 (`0xD0, 0xCF, 0x11, 0xE0`)
    if (bytes.length >= 2 && bytes[0] == 0x50 && bytes[1] == 0x4B) {
      return true;
    }
    if (bytes.length >= 4 &&
        bytes[0] == 0xD0 &&
        bytes[1] == 0xCF &&
        bytes[2] == 0x11 &&
        bytes[3] == 0xE0) {
      return true;
    }
    return false;
  }

  @override
  List<Object?> get props => <Object?>[
        httpStatus,
        bytes,
        contentType,
        contentDisposition,
      ];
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

/// 服务端或反向代理返回网页前端 HTML（如 Nginx SPA `index.html` 或网关 HTML 页）而非后端 JSON 接口时的阻断异常。
///
/// 【UI-P9A 铁律 / 防误报】绝对禁止将原始 HTML 源码拼入 `message` 或 `toString()`，根绝整页 `<!DOCTYPE html>...` 倾泻至 UI。
class UnexpectedHtmlResponseException implements Exception {
  const UnexpectedHtmlResponseException({
    this.httpStatus = 200,
    this.message = FortuneNetworkErrorSanitizer.htmlFrontendFallbackMessageZh,
  });

  final int httpStatus;
  final String message;

  @override
  String toString() => message;
}

/// 全局网络与四步探针异常人话净化器（最多 2 行，0 堆栈、0 HTML 标签、0 `DioException` 类名泄漏）。
abstract final class FortuneNetworkErrorSanitizer {
  const FortuneNetworkErrorSanitizer._();

  static const String htmlFrontendFallbackMessageZh =
      '该地址返回的是网页前端而非后端接口，请检查地址或填写接口路径前缀（如 /prod-api）';

  static const String htmlFrontendFallbackMessageEn =
      'This URL returned a web page instead of the API service. Check the URL or enter an API path prefix (e.g. /prod-api).';

  static const String unreachableServerMessageZh =
      '无法连接到服务器，请检查网络连接或确认服务器地址是否正确';

  static const String unreachableServerMessageEn =
      'Unable to reach the server. Please check your network or verify the server URL.';

  static const String missingApiRouteMessageZh =
      '未找到对应的服务器接口，请检查服务器地址或填写接口路径前缀（如 /prod-api）';

  static const String serverTemporarilyUnavailableMessageZh =
      '服务器暂时不可用，请稍后重试';

  static final RegExp _htmlTagSignature = RegExp(
    r'<!doctype\s+html|<html[\s>]|<head[\s>]|<body[\s>]|<title[\s>]|<div[\s>]|<script[\s>]',
    caseSensitive: false,
  );

  static final RegExp _rawTechNoiseSignature = RegExp(
    'DioException|SocketException|HandshakeException|TlsException|ClientException|HttpException|'
    r'TlsPinMismatchException|UntrustedSelfSignedCertException|FortuneSessionExpiredException|RedirectBlockedException|#0\s+',
    caseSensitive: false,
  );

  /// 判定响应 `Content-Type` 或响应体文本是否为 HTML 网页负载。
  static bool looksLikeHtmlPayload({
    String? contentType,
    Object? rawBody,
  }) {
    final String lowerCt = (contentType ?? '').trim().toLowerCase();
    if (lowerCt.contains('text/html') ||
        lowerCt.contains('application/xhtml')) {
      return true;
    }
    if (rawBody == null) {
      return false;
    }
    final String text = rawBody.toString().trimLeft();
    if (text.isEmpty) {
      return false;
    }
    final String lowerPrefix = text.length > 256
        ? text.substring(0, 256).toLowerCase()
        : text.toLowerCase();
    if (lowerPrefix.startsWith('<!doctype') || lowerPrefix.startsWith('<')) {
      return true;
    }
    return _htmlTagSignature.hasMatch(lowerPrefix);
  }

  /// 判断任意字符串是否夹带原始 HTML 标签或底层网络异常类名/堆栈。
  static bool containsRawHtmlOrTechLeak(String text) {
    final String trimmed = text.trimLeft();
    if (trimmed.isEmpty) {
      return false;
    }
    if (looksLikeHtmlPayload(rawBody: trimmed)) {
      return true;
    }
    return _rawTechNoiseSignature.hasMatch(trimmed);
  }

  /// 将任意网络、探针或序列化异常转换为简洁温和的用户提示（0 HTML、0 DioException、0 堆栈）。
  static String toUserFriendlyMessage(Object error) {
    if (error is UnexpectedHtmlResponseException) {
      return htmlFrontendFallbackMessageZh;
    }
    if (error is EndpointSecurityException) {
      return sanitizeRawMessage(error.message);
    }
    if (error is TlsPinMismatchException) {
      if (error.actualSha256 == null || error.actualSha256!.trim().isEmpty) {
        return unreachableServerMessageZh;
      }
      return '服务器 TLS 证书指纹与已信任记录不一致，已中断连接以保护账号安全（${error.originId}）';
    }
    if (error is UntrustedSelfSignedCertException) {
      return '服务器使用了尚未信任的自签安全证书，请重新连接并核对证书指纹（${error.originId}）';
    }
    if (error is RedirectBlockedException) {
      return '服务器返回了不安全的跳转响应，已阻断连接，请确认接口地址是否正确';
    }
    if (error is FortuneSessionExpiredException) {
      return '登录状态已过期，请重新登录';
    }
    if (error is UnauthenticatedSessionException) {
      return sanitizeRawMessage(error.message);
    }
    if (error is IdempotencyPayloadConflictException) {
      return sanitizeRawMessage(error.message);
    }
    if (error is FortuneBusinessException) {
      if (looksLikeHtmlPayload(rawBody: error.message)) {
        return htmlFrontendFallbackMessageZh;
      }
      if (error.bizCode == -404 ||
          error.bizCode == 404 ||
          error.bizCode == -405 ||
          error.bizCode == 405) {
        return missingApiRouteMessageZh;
      }
      if (error.bizCode <= -500) {
        return serverTemporarilyUnavailableMessageZh;
      }
      return sanitizeRawMessage(error.message);
    }
    if (error is DioException) {
      final Object? inner = error.error;
      if (inner != null && inner is! DioException) {
        if (inner is UnexpectedHtmlResponseException ||
            inner is EndpointSecurityException ||
            inner is TlsPinMismatchException ||
            inner is UntrustedSelfSignedCertException ||
            inner is RedirectBlockedException ||
            inner is FortuneSessionExpiredException ||
            inner is UnauthenticatedSessionException ||
            inner is IdempotencyPayloadConflictException ||
            inner is FortuneBusinessException) {
          return toUserFriendlyMessage(inner);
        }
      }
      final int? status = error.response?.statusCode;
      final String? respCt =
          error.response?.headers.value(Headers.contentTypeHeader);
      final bool isHtmlResp = looksLikeHtmlPayload(
        contentType: respCt,
        rawBody: error.response?.data,
      );
      if (error.type == DioExceptionType.badResponse) {
        if (status != null && status >= 500) {
          return serverTemporarilyUnavailableMessageZh;
        }
        if (isHtmlResp) {
          return htmlFrontendFallbackMessageZh;
        }
        if (status == 404 || status == 405) {
          return missingApiRouteMessageZh;
        }
      }
      if (isHtmlResp) {
        return htmlFrontendFallbackMessageZh;
      }
      if (error.type == DioExceptionType.badCertificate) {
        return '服务器安全证书校验未通过，请核对证书配置';
      }
      return unreachableServerMessageZh;
    }
    if (error is TimeoutException) {
      return unreachableServerMessageZh;
    }
    final String typeName = error.runtimeType.toString();
    if (typeName.contains('SocketException') ||
        typeName.contains('HandshakeException') ||
        typeName.contains('TlsException') ||
        typeName.contains('ClientException')) {
      return unreachableServerMessageZh;
    }
    return sanitizeRawMessage(error.toString());
  }

  /// 对任何文本做最终防倾泻兜底清洗（拦截 HTML 源码、底层异常类名与超长原始报文）。
  static String sanitizeRawMessage(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return unreachableServerMessageZh;
    }
    if (looksLikeHtmlPayload(rawBody: trimmed)) {
      return htmlFrontendFallbackMessageZh;
    }
    if (_rawTechNoiseSignature.hasMatch(trimmed)) {
      return unreachableServerMessageZh;
    }
    String cleaned = trimmed
        .replaceFirst(
          RegExp(r'^(StateError|ArgumentError|FormatException|Exception):\s*'),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.length > 160) {
      cleaned = '${cleaned.substring(0, 157)}…';
    }
    return cleaned.isEmpty ? unreachableServerMessageZh : cleaned;
  }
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
    String clientOriginId = '',
  })  : _sessionVault = activeSessionVault,
        _scopeReader = scopeReader,
        _outboxStore = outboxStore,
        _guard = endpointGuard,
        _sessionWriteMutex = sessionWriteMutex ?? AsyncMutex(),
        _apiPrefix = apiPrefix,
        _clientOriginId = clientOriginId.trim();

  static const String _extraBoundScopeKey = 'fortune.boundScopeSnapshot';
  static const String _extraBoundJwtKey = 'fortune.boundRequestJwt';

  final ActiveSessionVault _sessionVault;
  final SessionScopeReader _scopeReader;
  final ServerRevocationOutboxStore _outboxStore;
  final HttpsOnlyEndpointGuard _guard;
  final AsyncMutex _sessionWriteMutex;
  final String _apiPrefix;
  final String _clientOriginId;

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
    // 【工程约束 / 防误报】多服务器切换窗口期内，ActiveSessionVault 先于 ActiveScopeCubit 更新为目标新服务器 B，
    // 若旧服务器 A 的残留异步任务此时通过 A 专属 FortuneApiClient 发包，必须在 0 网络字节前本地短路拦截，
    // 严防把服务器 B 的 Bearer Token 串发至服务器 A 触发跨源 107 误驱逐新会话！
    if (_clientOriginId.isNotEmpty &&
        activeRecord.serverId.trim().toLowerCase() !=
            _clientOriginId.toLowerCase()) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: UnauthenticatedSessionException(
            '当前活跃会话已切换至其他服务器节点，已阻断跨源请求: ${options.uri.path}',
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
        final String expectedServerId =
            (boundScope?.serverId ?? _clientOriginId).trim().toLowerCase();
        final int? expectedUserId = boundScope?.userId;
        await _sessionWriteMutex.synchronized<void>(() async {
          final ActiveSessionRecord liveRecord = _sessionVault.currentRecord;
          final bool sameServer = expectedServerId.isEmpty ||
              liveRecord.serverId.trim().toLowerCase() == expectedServerId;
          final bool sameUser =
              expectedUserId == null || liveRecord.userId == expectedUserId;
          if (liveRecord.hasActiveJwt &&
              liveRecord.sessionEpoch == targetEpoch &&
              sameServer &&
              sameUser) {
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
        clientOriginId: origin.originId,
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
    Map<String, Object?>? queryParameters,
    String? clientRequestId,
  }) async {
    return await _requestJson(
      method: 'POST',
      pathOrUrl: pathOrUrl,
      queryParameters: queryParameters,
      body: body,
      clientRequestId: clientRequestId,
    );
  }

  Future<FortuneApiResponse<Object?>> putJson(
    String pathOrUrl, {
    Object? body,
    Map<String, Object?>? queryParameters,
    String? clientRequestId,
  }) async {
    return await _requestJson(
      method: 'PUT',
      pathOrUrl: pathOrUrl,
      queryParameters: queryParameters,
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

  /// 以原始二进制字节流（`ResponseType.bytes`）拉取服务端受保护文件（如标准导入模板 `.xlsx` 或可回导子集 `.xlsx`）。
  Future<FortuneRawBytesResponse> getBytes(
    String pathOrUrl, {
    Map<String, Object?>? queryParameters,
    String? clientRequestId,
  }) async {
    final String trimmedTarget = pathOrUrl.trim();
    if (trimmedTarget.contains('://')) {
      _tlsFactory.endpointGuard.parseAndValidateUrl(trimmedTarget);
    }

    try {
      final Response<List<int>> resp = await _dio.request<List<int>>(
        trimmedTarget,
        queryParameters: queryParameters,
        options: Options(
          method: 'GET',
          responseType: ResponseType.bytes,
          followRedirects: false,
          maxRedirects: 0,
          extra: <String, Object?>{
            IdempotencyHeaderInterceptor.extraClientRequestIdKey:
                ?clientRequestId,
          },
        ),
      );
      return _decodeRawBytesResponse(resp);
    } on DioException catch (e) {
      _unwrapAndThrowTypedSecurityOrBizException(e);
    }
  }

  /// 发送单文件分片 Multipart 请求并以原始二进制字节流（`ResponseType.bytes`）接收响应（专供 `POST /fortune/bill/{bookId}/import` `@RequestPart("file")` 双 `Content-Type` 分支路由，零 JSON 误解码崩解）。
  Future<FortuneRawBytesResponse> postSingleMultipartFileBytes(
    String pathOrUrl, {
    required String fieldName,
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    String? clientRequestId,
  }) async {
    final String trimmedTarget = pathOrUrl.trim();
    if (trimmedTarget.contains('://')) {
      _tlsFactory.endpointGuard.parseAndValidateUrl(trimmedTarget);
    }

    final FormData formData = FormData();
    formData.files.add(
      MapEntry<String, MultipartFile>(
        fieldName,
        MultipartFile.fromBytes(
          bytes,
          filename: fileName,
          contentType: DioMediaType.parse(mimeType),
        ),
      ),
    );

    try {
      final Response<List<int>> resp = await _dio.request<List<int>>(
        trimmedTarget,
        data: formData,
        options: Options(
          method: 'POST',
          responseType: ResponseType.bytes,
          followRedirects: false,
          maxRedirects: 0,
          extra: <String, Object?>{
            IdempotencyHeaderInterceptor.extraClientRequestIdKey:
                ?clientRequestId,
          },
        ),
      );
      return _decodeRawBytesResponse(resp);
    } on DioException catch (e) {
      _unwrapAndThrowTypedSecurityOrBizException(e);
    }
  }

  /// 发送单文件分片 Multipart 请求并按标准 `ResponseDTO` JSON 解码（专供 `POST /system/user/profile/avatar` 的 `avatarfile` 等接口）。
  Future<FortuneApiResponse<Object?>> postSingleMultipartFileJson(
    String pathOrUrl, {
    required String fieldName,
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    String? clientRequestId,
  }) async {
    final String trimmedTarget = pathOrUrl.trim();
    if (trimmedTarget.contains('://')) {
      _tlsFactory.endpointGuard.parseAndValidateUrl(trimmedTarget);
    }

    final FormData formData = FormData();
    formData.files.add(
      MapEntry<String, MultipartFile>(
        fieldName,
        MultipartFile.fromBytes(
          bytes,
          filename: fileName,
          contentType: DioMediaType.parse(mimeType),
        ),
      ),
    );

    try {
      final Response<String> resp = await _dio.request<String>(
        trimmedTarget,
        data: formData,
        options: Options(
          method: 'POST',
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

  FortuneRawBytesResponse _decodeRawBytesResponse(Response<List<int>> resp) {
    final int httpStatus = resp.statusCode ?? 0;
    if (httpStatus < 200 || httpStatus >= 300) {
      throw FortuneBusinessException(
        bizCode: -httpStatus,
        message: '二进制响应网关错误 (HTTP $httpStatus)',
      );
    }
    final List<int> rawList = resp.data ?? const <int>[];
    final Uint8List rawBytes =
        rawList is Uint8List ? rawList : Uint8List.fromList(rawList);
    return FortuneRawBytesResponse(
      httpStatus: httpStatus,
      bytes: rawBytes,
      contentType: resp.headers.value(Headers.contentTypeHeader) ?? '',
      contentDisposition: resp.headers.value('content-disposition'),
    );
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

    final String contentType =
        resp.headers.value(Headers.contentTypeHeader) ?? '';
    if (dto == null) {
      if (FortuneNetworkErrorSanitizer.looksLikeHtmlPayload(
        contentType: contentType,
        rawBody: resp.data,
      )) {
        if (httpStatus >= 500) {
          throw FortuneBusinessException(
            bizCode: -httpStatus,
            message: FortuneNetworkErrorSanitizer
                .serverTemporarilyUnavailableMessageZh,
          );
        }
        throw UnexpectedHtmlResponseException(httpStatus: httpStatus);
      }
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
    if (inner is UnexpectedHtmlResponseException) {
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
  if (rawData is List<int>) {
    // 仅在首个非空白字节严格为 `{` (`0x7B`) 时尝试 UTF-8 + JSON 解码；
    // 二进制 ZIP/XLSX (`0x50, 0x4B`) 或 OLE2 (`0xD0, 0xCF`) 在 O(1) 首字节即返回 null，绝不触发 UTF-8 误解码崩溃！
    if (!_startsWithJsonOpenBrace(rawData)) {
      return null;
    }
    try {
      final String utf8Text = utf8.decode(rawData, allowMalformed: false);
      return _tryDecodeJsonMapFromString(utf8Text);
    } on FormatException {
      return null;
    }
  }
  if (rawData is String) {
    return _tryDecodeJsonMapFromString(rawData);
  }
  return null;
}

bool _startsWithJsonOpenBrace(List<int> bytes) {
  if (bytes.isEmpty || bytes.length > 4 * 1024 * 1024) {
    return false;
  }
  int idx = 0;
  if (bytes.length >= 3 &&
      bytes[0] == 0xEF &&
      bytes[1] == 0xBB &&
      bytes[2] == 0xBF) {
    idx = 3;
  }
  while (idx < bytes.length) {
    final int b = bytes[idx];
    if (b == 0x20 || b == 0x09 || b == 0x0A || b == 0x0D) {
      idx += 1;
      continue;
    }
    return b == 0x7B;
  }
  return false;
}

Map<String, Object?>? _tryDecodeJsonMapFromString(String rawText) {
  final String trimmed = rawText.trim();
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

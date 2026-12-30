import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fortuneboot/core/network/https_only_endpoint_guard.dart';
import 'package:fortuneboot/core/telemetry/anonymous_install_id_store.dart';
import 'package:fortuneboot/core/version/app_release_version.dart';
import 'package:meta/meta.dart';

/// 生态遥测平台识别与基础环境字段归一化解析器（纯 Dart 标准库实现，零第三方依赖）。
@immutable
final class AnonymousTelemetryPlatform {
  const AnonymousTelemetryPlatform({this.operatingSystemOverride});

  static const Set<String> allowedPlatformCodes = <String>{
    'IOS',
    'ANDROID',
    'OHOS',
    'MACOS',
    'WINDOWS',
    'LINUX',
  };

  final String? operatingSystemOverride;

  String get platformCode =>
      resolve(operatingSystemOverride: operatingSystemOverride);

  /// 识别并归一化当前客户端平台标识（严格对齐 `FortuneBoot-Hub` 服务端枚举契约）。
  static String resolve({String? operatingSystemOverride}) {
    final String raw = (operatingSystemOverride != null &&
            operatingSystemOverride.trim().isNotEmpty)
        ? operatingSystemOverride.trim().toLowerCase()
        : (kIsWebRuntime ? 'linux' : Platform.operatingSystem.toLowerCase());
    return switch (raw) {
      'ios' => 'IOS',
      'android' => 'ANDROID',
      'ohos' || 'harmonyos' || 'openharmony' => 'OHOS',
      'macos' => 'MACOS',
      'windows' => 'WINDOWS',
      'linux' => 'LINUX',
      _ => 'LINUX',
    };
  }

  /// 清洗并截断 `Platform.operatingSystemVersion` 至 `maxLength`（默认 64）字符以内，且确保不截断 UTF-16 代理对。
  static String truncateOsVersion(
    String rawOsVersion, {
    int maxLength = 64,
  }) {
    final String singleLine = rawOsVersion
        .replaceAll(RegExp(r'[\r\n\t]+'), ' ')
        .trim();
    if (singleLine.length <= maxLength) {
      return singleLine;
    }
    int cutEnd = maxLength;
    if (cutEnd > 0) {
      final int lastCodeUnit = singleLine.codeUnitAt(cutEnd - 1);
      if (lastCodeUnit >= 0xD800 && lastCodeUnit <= 0xDBFF) {
        cutEnd -= 1;
      }
    }
    return singleLine.substring(0, cutEnd);
  }

  /// 归一化当前应用或操作系统语言标签（例如 `zh_CN`、`en_US`）。
  static String normalizeLocaleTag(String? rawLocale) {
    final String source = (rawLocale != null && rawLocale.trim().isNotEmpty)
        ? rawLocale.trim()
        : (kIsWebRuntime ? 'zh_CN' : Platform.localeName.trim());
    if (source.isEmpty) {
      return 'zh_CN';
    }
    final String withoutEncoding =
        source.split('.').first.split('@').first.trim();
    if (withoutEncoding.isEmpty) {
      return 'zh_CN';
    }
    final List<String> parts = withoutEncoding
        .replaceAll('-', '_')
        .split('_')
        .where((String s) => s.trim().isNotEmpty)
        .toList(growable: false);
    if (parts.isEmpty) {
      return 'zh_CN';
    }
    final String lang = parts.first.toLowerCase();
    if (lang == 'c' || lang == 'posix') {
      return 'zh_CN';
    }
    if (parts.length == 1) {
      return switch (lang) {
        'zh' => 'zh_CN',
        'en' => 'en_US',
        _ => lang,
      };
    }
    final String regionCandidate = parts.last;
    if (regionCandidate.length == 2 || regionCandidate.length == 3) {
      return '${lang}_${regionCandidate.toUpperCase()}';
    }
    return switch (lang) {
      'zh' => 'zh_CN',
      'en' => 'en_US',
      _ => lang,
    };
  }

  /// 计算按东八区（`UTC+8`）对齐的自然日字符串 `YYYY-MM-DD`。
  static String formatUtc8NaturalDay(DateTime instant) {
    final DateTime utc8 = instant.toUtc().add(const Duration(hours: 8));
    final String y = utc8.year.toString().padLeft(4, '0');
    final String m = utc8.month.toString().padLeft(2, '0');
    final String d = utc8.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

/// 主动匿名日活心跳 JSON 请求体模型（与 `FortuneBoot-Hub` `POST /hub-api/v1/telemetry/heartbeat` 100% 咬合）。
///
/// 【隐私红线】白名单固定 8 个匿名生态统计字段，绝对禁止混入私有服务器 `serverOrigin`、用户名、Token 或任何账务金额。
@immutable
final class AnonymousTelemetryHeartbeatPayload {
  const AnonymousTelemetryHeartbeatPayload({
    required this.installId,
    required this.platform,
    required this.appVersion,
    required this.buildNumber,
    required this.osVersion,
    required this.locale,
    required this.tzOffsetMinutes,
    this.nodeType = expectedNodeType,
  });

  static const String expectedNodeType = 'APP';

  static const Set<String> strictAllowedJsonKeys = <String>{
    'nodeType',
    'installId',
    'platform',
    'appVersion',
    'buildNumber',
    'osVersion',
    'locale',
    'tzOffsetMinutes',
  };

  final String nodeType;
  final String installId;
  final String platform;
  final String appVersion;
  final String buildNumber;
  final String osVersion;
  final String locale;
  final int tzOffsetMinutes;

  Map<String, Object> toJson() => <String, Object>{
        'nodeType': nodeType,
        'installId': installId,
        'platform': platform,
        'appVersion': appVersion,
        'buildNumber': buildNumber,
        'osVersion': osVersion,
        'locale': locale,
        'tzOffsetMinutes': tzOffsetMinutes,
      };
}

/// 纯 Dart 匿名日活心跳 HTTPS 传输层抽象（支持在单测/门禁测试中注入确定性传输桩）。
abstract interface class TelemetryTransport {
  Future<int> postHeartbeatJson({
    required Uri endpoint,
    required String jsonBody,
    required Duration timeout,
  });
}

/// 基于纯 Dart `dart:io` `HttpClient` 的零第三方依赖安全 HTTPS 心跳传输实现。
///
/// 【安全红线】
/// 1. 强制通过 `HttpsOnlyEndpointGuard`（默认 `allowDebugLoopbackHttp: false`）校验目标与 `307/308` 跳转地址，
///    一旦遭遇明文 `http://` 降级重定向、`301/302/303` 改写或云元数据 SSRF 立即零字节熔断；
/// 2. 物理清空 `cookies` 并显式剥离全部认证/私有服务器敏感请求头；
/// 3. 连接、发送、响应全链路总超时严格封顶 `<= 3` 秒，并在 `finally` 中强制销毁底层 Socket。
class DartIoTelemetryTransport implements TelemetryTransport {
  const DartIoTelemetryTransport({
    this.endpointGuard = const HttpsOnlyEndpointGuard(),
    this.httpClientFactory,
    this.userAgentVersion = AppReleaseVersion.defaultName,
    this.maxHttpsPostRedirects = 2,
  });

  static const Set<String> forbiddenOutboundHeaderNamesLower = <String>{
    'authorization',
    'cookie',
    'proxy-authorization',
    'x-access-token',
    'x-auth-token',
    'x-fortune-server',
    'x-user-id',
  };

  final HttpsOnlyEndpointGuard endpointGuard;
  final HttpClient Function()? httpClientFactory;
  final String userAgentVersion;
  final int maxHttpsPostRedirects;

  HttpClient _createClient(Duration connectionTimeout) {
    final HttpClient client =
        httpClientFactory != null ? httpClientFactory!() : HttpClient();
    client.connectionTimeout = connectionTimeout;
    client.idleTimeout = const Duration(seconds: 3);
    return client;
  }

  void _applyAnonymousPostHeaders(
    HttpClientRequest request, {
    required int contentByteLength,
  }) {
    request.followRedirects = false;
    request.persistentConnection = false;
    request.cookies.clear();
    for (final String forbidden in forbiddenOutboundHeaderNamesLower) {
      request.headers.removeAll(forbidden);
    }
    request.headers.set(
      HttpHeaders.contentTypeHeader,
      'application/json; charset=utf-8',
    );
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    request.headers.set(
      HttpHeaders.userAgentHeader,
      'FortuneBoot-App/$userAgentVersion',
    );
    request.contentLength = contentByteLength;
  }

  @override
  Future<int> postHeartbeatJson({
    required Uri endpoint,
    required String jsonBody,
    required Duration timeout,
  }) async {
    final Duration cappedTimeout = timeout > const Duration(seconds: 3)
        ? const Duration(seconds: 3)
        : timeout;
    final Uri initialSafeUri =
        endpointGuard.parseAndValidateUrl(endpoint.toString());
    final List<int> bodyBytes = utf8.encode(jsonBody);
    final HttpClient client = _createClient(cappedTimeout);
    try {
      return await _postFollowingSafeHttpsRedirects(
        client: client,
        initialUri: initialSafeUri,
        bodyBytes: bodyBytes,
        stepTimeout: cappedTimeout,
      ).timeout(cappedTimeout);
    } finally {
      client.close(force: true);
    }
  }

  Future<int> _postFollowingSafeHttpsRedirects({
    required HttpClient client,
    required Uri initialUri,
    required List<int> bodyBytes,
    required Duration stepTimeout,
  }) async {
    Uri currentUri = initialUri;
    for (int hop = 0; hop <= maxHttpsPostRedirects; hop++) {
      final HttpClientRequest request =
          await client.postUrl(currentUri).timeout(stepTimeout);
      _applyAnonymousPostHeaders(
        request,
        contentByteLength: bodyBytes.length,
      );
      request.add(bodyBytes);
      final HttpClientResponse response =
          await request.close().timeout(stepTimeout);
      final int code = response.statusCode;

      final bool isRedirect = code == HttpStatus.movedPermanently ||
          code == HttpStatus.found ||
          code == HttpStatus.seeOther ||
          code == HttpStatus.temporaryRedirect ||
          code == HttpStatus.permanentRedirect;
      if (!isRedirect) {
        await response.drain<void>().timeout(stepTimeout);
        return code;
      }

      final String? location =
          response.headers.value(HttpHeaders.locationHeader)?.trim();
      await response.drain<void>().timeout(stepTimeout);
      if (location == null || location.isEmpty) {
        throw const HttpException('Heartbeat redirect missing Location header');
      }
      final Uri resolvedNext = currentUri.resolve(location);
      // 严禁任何 http:// 明文降级或内网元数据跳转（校验失败立即抛 EndpointSecurityException 熔断）
      currentUri = endpointGuard.parseAndValidateUrl(resolvedNext.toString());
      if (code != HttpStatus.temporaryRedirect &&
          code != HttpStatus.permanentRedirect) {
        throw HttpException(
          'Disallowed non-POST-preserving redirect HTTP $code on heartbeat',
          uri: currentUri,
        );
      }
    }
    throw HttpException(
      'Exceeded maximum HTTPS heartbeat redirects ($maxHttpsPostRedirects)',
    );
  }
}

/// 匿名日活心跳触发来源枚举。
enum TelemetryTriggerReason {
  coldStart,
  foregroundResumed,
}

/// 单次匿名日活心跳调度裁决状态枚举。
enum TelemetryHeartbeatOutcomeStatus {
  /// 成功发出 `POST` 且收到服务端 HTTP `200` 回执。
  sentSucceeded,

  /// 同一 `UTC+8` 自然日内已成功上报且距上次成功未满 12 小时，命中内存节流。
  throttledSameDay,

  /// 当前已有在途心跳发送中，跳过并发重入。
  skippedInFlight,

  /// 处于 Flutter 测试进程且未显式注入自定义 `TelemetryTransport`，默认静默短路确保既有门禁零外网请求。
  skippedInTestWithoutTransport,

  /// 网络离线、DNS 失败、超时、HTTP 非 200 或 HTTPS 门禁阻断，已在 3 秒内静默吞没（0 弹窗、0 未捕获异常）。
  swallowedFailure,
}

/// 单次匿名日活心跳执行结果快照（仅供测试断言与内部无痕诊断，绝不触发任何 UI 提示）。
@immutable
final class TelemetryHeartbeatAttemptResult {
  const TelemetryHeartbeatAttemptResult({
    required this.status,
    required this.reason,
    this.httpStatusCode,
    this.payload,
  });

  final TelemetryHeartbeatOutcomeStatus status;
  final TelemetryTriggerReason reason;
  final int? httpStatusCode;
  final AnonymousTelemetryHeartbeatPayload? payload;

  bool get isSucceeded =>
      status == TelemetryHeartbeatOutcomeStatus.sentSucceeded;
}

/// 持久化随机匿名 UUID 日活心跳核心领域服务（`L4B` `lib/core/telemetry/` · 内置基础能力，不可关闭）。
///
/// 【核心契约】
/// - 目标端点：`POST https://fortuneboot.com/hub-api/v1/telemetry/heartbeat`（100% 强制 HTTPS，总超时 `<= 3s`）；
/// - 冷启动满 `2~3` 秒后异步触发一次（覆盖未登录引导页与已登录主界面全场景）；
/// - 前台恢复（`AppLifecycleState.resumed`）：跨 `UTC+8` 自然日、距上次成功 `>= 12` 小时、或上次发送失败时自动静默补发/重试；
/// - 同一 `UTC+8` 自然日内已获 HTTP `200` 成功回执且 `< 12` 小时，内存节流抑制高频重复请求；
/// - 一切异常在 `<= 3` 秒内静默吞没（`0` 弹窗、`0` Toast、`0` 阻塞主线程）。
class AnonymousTelemetryHeartbeatService {
  AnonymousTelemetryHeartbeatService({
    required this.installIdStore,
    TelemetryTransport? transport,
    this.endpointGuard = const HttpsOnlyEndpointGuard(),
    this.heartbeatUrl = defaultHeartbeatUrl,
    this.appVersion = AppReleaseVersion.name,
    this.buildNumber = AppReleaseVersion.build,
    String? operatingSystemOverride,
    String Function()? osVersionProvider,
    String Function()? localeProvider,
    DateTime Function()? clock,
    this.requestTimeout = defaultRequestTimeout,
    this.resumedRefreshInterval = defaultResumedRefreshInterval,
    bool? isTestEnvironmentOverride,
  })  : hasExplicitTransport = transport != null,
        _transport = transport ??
            DartIoTelemetryTransport(
              endpointGuard: endpointGuard,
              userAgentVersion: appVersion,
            ),
        _operatingSystemOverride = operatingSystemOverride,
        _osVersionProvider = osVersionProvider,
        _localeProvider = localeProvider,
        _clock = clock ?? DateTime.now,
        _isTestEnvironmentOverride = isTestEnvironmentOverride;

  static const String defaultHeartbeatUrl =
      'https://fortuneboot.com/hub-api/v1/telemetry/heartbeat';

  /// 单次心跳连接与请求总超时硬上限（`<= 3` 秒）。
  static const Duration maxAllowedRequestTimeout = Duration(seconds: 3);

  static const Duration defaultRequestTimeout = Duration(milliseconds: 2800);

  /// App 冷启动异步触发延迟（位于 `2~3` 秒窗口正中 `2.5s`）。
  static const Duration defaultColdStartDelay = Duration(milliseconds: 2500);

  /// 常驻后台切回前台时，距上次成功超过 12 小时自动静默补发阈值。
  static const Duration defaultResumedRefreshInterval = Duration(hours: 12);

  final AnonymousInstallIdStore installIdStore;
  final bool hasExplicitTransport;
  final TelemetryTransport _transport;
  final HttpsOnlyEndpointGuard endpointGuard;
  final String heartbeatUrl;
  final String appVersion;
  final String buildNumber;
  final String? _operatingSystemOverride;
  final String Function()? _osVersionProvider;
  final String Function()? _localeProvider;
  final DateTime Function() _clock;
  final Duration requestTimeout;
  final Duration resumedRefreshInterval;
  final bool? _isTestEnvironmentOverride;

  bool _isSending = false;
  String? _lastSuccessUtc8Date;
  DateTime? _lastSuccessInstant;

  String? get lastSuccessUtc8Date => _lastSuccessUtc8Date;
  DateTime? get lastSuccessInstant => _lastSuccessInstant;
  bool get isSending => _isSending;

  bool get _isInTestEnvironment {
    final bool? override = _isTestEnvironmentOverride;
    if (override != null) {
      return override;
    }
    if (kIsWebRuntime) {
      return false;
    }
    return Platform.environment.containsKey('FLUTTER_TEST');
  }

  /// 当前运行环境下是否允许实际发起心跳（生产环境恒为 `true`；`flutter test` 下须显式注入 `transport`）。
  bool get shouldScheduleAutomaticTriggers =>
      !_isInTestEnvironment || hasExplicitTransport;

  /// 构建当前时刻严格脱敏的 8 字段匿名心跳载荷。
  Future<AnonymousTelemetryHeartbeatPayload> buildPayload() async {
    final String installId = await installIdStore.getOrCreateInstallId();
    final DateTime now = _clock();
    final String rawOsVer = _osVersionProvider != null
        ? _osVersionProvider()
        : (kIsWebRuntime ? 'Web' : Platform.operatingSystemVersion);
    final String rawLocale =
        _localeProvider != null ? _localeProvider() : '';
    return AnonymousTelemetryHeartbeatPayload(
      installId: installId,
      platform: AnonymousTelemetryPlatform.resolve(
        operatingSystemOverride: _operatingSystemOverride,
      ),
      appVersion: appVersion,
      buildNumber: buildNumber,
      osVersion: AnonymousTelemetryPlatform.truncateOsVersion(rawOsVer),
      locale: AnonymousTelemetryPlatform.normalizeLocaleTag(rawLocale),
      tzOffsetMinutes: now.timeZoneOffset.inMinutes,
    );
  }

  /// App 冷启动异步心跳入口（未登录引导页与已登录主壳层均触发）。
  Future<TelemetryHeartbeatAttemptResult> triggerColdStart() {
    return triggerHeartbeat(reason: TelemetryTriggerReason.coldStart);
  }

  /// `AppLifecycleState.resumed` 前台唤醒心跳入口（跨 `UTC+8` 自然日、满 12 小时或前次失败时静默补发/重试）。
  Future<TelemetryHeartbeatAttemptResult> triggerOnForegroundResumed() {
    return triggerHeartbeat(reason: TelemetryTriggerReason.foregroundResumed);
  }

  /// 执行节流判定与 `<= 3s` 全静默容错 HTTPS `POST` 上报（任何场景下绝不向外抛出异常）。
  Future<TelemetryHeartbeatAttemptResult> triggerHeartbeat({
    required TelemetryTriggerReason reason,
  }) async {
    if (_isInTestEnvironment && !hasExplicitTransport) {
      return TelemetryHeartbeatAttemptResult(
        status: TelemetryHeartbeatOutcomeStatus.skippedInTestWithoutTransport,
        reason: reason,
      );
    }
    if (_isSending) {
      return TelemetryHeartbeatAttemptResult(
        status: TelemetryHeartbeatOutcomeStatus.skippedInFlight,
        reason: reason,
      );
    }

    final DateTime now = _clock();
    final String currentUtc8Day =
        AnonymousTelemetryPlatform.formatUtc8NaturalDay(now);
    final String? prevDay = _lastSuccessUtc8Date;
    final DateTime? prevInstant = _lastSuccessInstant;
    if (prevDay != null && prevInstant != null) {
      final bool crossedUtc8NaturalDay = prevDay != currentUtc8Day;
      final Duration elapsedSinceLastSuccess = now.difference(prevInstant);
      final bool exceededRefreshInterval =
          elapsedSinceLastSuccess >= resumedRefreshInterval;
      if (!crossedUtc8NaturalDay && !exceededRefreshInterval) {
        return TelemetryHeartbeatAttemptResult(
          status: TelemetryHeartbeatOutcomeStatus.throttledSameDay,
          reason: reason,
        );
      }
    }

    _isSending = true;
    AnonymousTelemetryHeartbeatPayload? builtPayload;
    try {
      final Duration effectiveTimeout =
          (requestTimeout <= Duration.zero ||
                  requestTimeout > maxAllowedRequestTimeout)
              ? maxAllowedRequestTimeout
              : requestTimeout;
      final Uri validatedEndpoint =
          endpointGuard.parseAndValidateUrl(heartbeatUrl);
      builtPayload = await buildPayload();
      final String encodedJson = jsonEncode(builtPayload.toJson());

      final int statusCode = await _transport
          .postHeartbeatJson(
            endpoint: validatedEndpoint,
            jsonBody: encodedJson,
            timeout: effectiveTimeout,
          )
          .timeout(effectiveTimeout);

      if (statusCode == HttpStatus.ok) {
        _lastSuccessUtc8Date = currentUtc8Day;
        _lastSuccessInstant = _clock();
        return TelemetryHeartbeatAttemptResult(
          status: TelemetryHeartbeatOutcomeStatus.sentSucceeded,
          reason: reason,
          httpStatusCode: statusCode,
          payload: builtPayload,
        );
      }
      return TelemetryHeartbeatAttemptResult(
        status: TelemetryHeartbeatOutcomeStatus.swallowedFailure,
        reason: reason,
        httpStatusCode: statusCode,
        payload: builtPayload,
      );
    } on Object {
      // 铁律：任何网络超时、离线、DNS 失败、TLS 异常或 HTTP 错误均在 <= 3s 内 100% 静默吞没！
      return TelemetryHeartbeatAttemptResult(
        status: TelemetryHeartbeatOutcomeStatus.swallowedFailure,
        reason: reason,
        payload: builtPayload,
      );
    } finally {
      _isSending = false;
    }
  }
}

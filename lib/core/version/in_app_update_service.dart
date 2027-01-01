import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:fortuneboot/core/network/https_only_endpoint_guard.dart';
import 'package:fortuneboot/core/platform/app_updater_port.dart';
import 'package:fortuneboot/core/storage/legacy_storage_migrator.dart';
import 'package:fortuneboot/core/telemetry/anonymous_install_id_store.dart';
import 'package:fortuneboot/core/telemetry/anonymous_telemetry_heartbeat_service.dart';
import 'package:fortuneboot/core/telemetry/telemetry_counter_accumulator.dart';
import 'package:fortuneboot/core/version/app_release_version.dart';
import 'package:fortuneboot/core/version/app_version_update_models.dart';
import 'package:fortuneboot/core/version/pure_dart_sha256.dart';

/// 流式二进制下载响应句柄（支持实时取消底层 Socket 连接，零内存堆积）。
final class AppUpdateByteStreamResponse {
  const AppUpdateByteStreamResponse({
    required this.stream,
    required this.abort,
    this.contentLength,
  });

  final Stream<List<int>> stream;
  final int? contentLength;
  final Future<void> Function() abort;
}

/// 纯 Dart 在线版本检查与流式 APK 下载 HTTP 传输抽象。
abstract interface class AppUpdateHttpTransport {
  Future<String> fetchJsonString(
    Uri uri, {
    required Duration timeout,
  });

  Future<AppUpdateByteStreamResponse> openApkDownloadStream(
    Uri uri, {
    required Duration connectTimeout,
  });
}

/// 基于纯 Dart `dart:io` `HttpClient` 的零第三方依赖安全传输实现。
///
/// 【隐私与安全红线】
/// 1. 每一跳请求（含 GitHub Releases CDN 302 跳转目标）均强制通过 `HttpsOnlyEndpointGuard` 校验，
///    一旦遇到 `http://` 明文降级或云元数据 SSRF 地址立即熔断，发首字节前零泄露；
/// 2. 严格清空 Cookie，绝不附带任何私有服务器地址、`Authorization` / `Bearer` Token 或用户身份字段；
/// 3. `UI-P12B` 通道 B 双保险联动：仅当请求目标主机精确匹配官方域名 `fortuneboot.com` 时，附带
///    `X-Fortune-Install-Id`、`X-Fortune-Platform`、`X-Fortune-Version` 三个轻量匿名头；向 GitHub API
///    或任何第三方 CDN 跳转目标请求时严格零附加，避免跨域或网关异常。
class DartIoAppUpdateHttpTransport implements AppUpdateHttpTransport {
  const DartIoAppUpdateHttpTransport({
    this.endpointGuard = const HttpsOnlyEndpointGuard(),
    this.httpClientFactory,
    this.userAgentVersion = AppReleaseVersion.defaultName,
    this.maxRedirects = 4,
    this.installIdStore,
    this.operatingSystemOverride,
    this.telemetryVersion,
  });

  static const String officialTelemetryHost = 'fortuneboot.com';
  static const String headerFortuneInstallId = 'X-Fortune-Install-Id';
  static const String headerFortunePlatform = 'X-Fortune-Platform';
  static const String headerFortuneVersion = 'X-Fortune-Version';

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
  final int maxRedirects;
  final AnonymousInstallIdStore? installIdStore;
  final String? operatingSystemOverride;
  final String? telemetryVersion;

  /// 严格校验目标 URI 主机是否为官方生态统计域名 `fortuneboot.com`（不含 `demo.fortuneboot.com` 或 GitHub）。
  static bool isOfficialTelemetryHost(Uri uri) {
    return HttpsOnlyEndpointGuard.stripBracketsAndLower(uri.host) ==
        officialTelemetryHost;
  }

  HttpClient _createClient(Duration connectionTimeout) {
    final HttpClient client =
        httpClientFactory != null ? httpClientFactory!() : HttpClient();
    client.connectionTimeout = connectionTimeout;
    client.idleTimeout = const Duration(seconds: 10);
    return client;
  }

  void _applyAnonymousHeaders(
    HttpClientRequest request, {
    required String acceptHeader,
  }) {
    request.followRedirects = false;
    request.persistentConnection = false;
    request.cookies.clear();
    for (final String forbidden in forbiddenOutboundHeaderNamesLower) {
      request.headers.removeAll(forbidden);
    }
    request.headers
      ..removeAll(headerFortuneInstallId)
      ..removeAll(headerFortunePlatform)
      ..removeAll(headerFortuneVersion);
    request.headers.set(HttpHeaders.acceptHeader, acceptHeader);
    request.headers.set(
      HttpHeaders.userAgentHeader,
      'FortuneBoot-App/$userAgentVersion',
    );
  }

  Future<void> _attachOfficialTelemetryHeadersIfEligible(
    HttpClientRequest request, {
    required Uri requestUri,
    required bool attachOfficialTelemetryHeaders,
  }) async {
    if (!attachOfficialTelemetryHeaders ||
        installIdStore == null ||
        !isOfficialTelemetryHost(requestUri)) {
      return;
    }
    try {
      final String installId = await installIdStore!.getOrCreateInstallId();
      request.headers.set(headerFortuneInstallId, installId);
      request.headers.set(
        headerFortunePlatform,
        AnonymousTelemetryPlatform.resolve(
          operatingSystemOverride: operatingSystemOverride,
        ),
      );
      request.headers.set(
        headerFortuneVersion,
        telemetryVersion ?? userAgentVersion,
      );
    } on Object {
      // 匿名遥测头读取异常绝不影响版本检查主流程
    }
  }

  Future<HttpClientResponse> _sendValidatedGetFollowingHttpsRedirects({
    required HttpClient client,
    required Uri initialUri,
    required String acceptHeader,
    required Duration stepTimeout,
    bool attachOfficialTelemetryHeaders = false,
  }) async {
    Uri currentUri = endpointGuard.parseAndValidateUrl(initialUri.toString());
    for (int hop = 0; hop <= maxRedirects; hop++) {
      final HttpClientRequest request =
          await client.getUrl(currentUri).timeout(stepTimeout);
      _applyAnonymousHeaders(request, acceptHeader: acceptHeader);
      await _attachOfficialTelemetryHeadersIfEligible(
        request,
        requestUri: currentUri,
        attachOfficialTelemetryHeaders: attachOfficialTelemetryHeaders,
      );
      final HttpClientResponse response =
          await request.close().timeout(stepTimeout);

      final int code = response.statusCode;
      final bool isRedirect = code == HttpStatus.movedPermanently ||
          code == HttpStatus.found ||
          code == HttpStatus.seeOther ||
          code == HttpStatus.temporaryRedirect ||
          code == HttpStatus.permanentRedirect;
      if (!isRedirect) {
        return response;
      }

      final String? location =
          response.headers.value(HttpHeaders.locationHeader)?.trim();
      await response.drain<void>().timeout(stepTimeout);
      if (location == null || location.isEmpty) {
        throw const HttpException('Redirect response missing Location header');
      }
      final Uri resolvedNext = currentUri.resolve(location);
      // 强制校验跳转目标仍为安全 HTTPS 端点（严防 302 降级至 http:// 或内网元数据）
      currentUri = endpointGuard.parseAndValidateUrl(resolvedNext.toString());
    }
    throw HttpException('Exceeded maximum HTTPS redirects ($maxRedirects)');
  }

  @override
  Future<String> fetchJsonString(
    Uri uri, {
    required Duration timeout,
  }) async {
    final Uri safeUri = endpointGuard.parseAndValidateUrl(uri.toString());
    final HttpClient client = _createClient(timeout);
    try {
      return await _fetchJsonWithClient(
        client: client,
        uri: safeUri,
        timeout: timeout,
      ).timeout(timeout);
    } finally {
      client.close(force: true);
    }
  }

  Future<String> _fetchJsonWithClient({
    required HttpClient client,
    required Uri uri,
    required Duration timeout,
  }) async {
    final HttpClientResponse response =
        await _sendValidatedGetFollowingHttpsRedirects(
      client: client,
      initialUri: uri,
      acceptHeader: 'application/vnd.github+json, application/json',
      stepTimeout: timeout,
      attachOfficialTelemetryHeaders: true,
    );
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>();
      throw HttpException(
        'Unexpected HTTP status ${response.statusCode}',
        uri: uri,
      );
    }
    return await utf8.decoder.bind(response).join();
  }

  @override
  Future<AppUpdateByteStreamResponse> openApkDownloadStream(
    Uri uri, {
    required Duration connectTimeout,
  }) async {
    final Uri safeUri = endpointGuard.parseAndValidateUrl(uri.toString());
    final HttpClient client = _createClient(connectTimeout);
    try {
      final HttpClientResponse response =
          await _sendValidatedGetFollowingHttpsRedirects(
        client: client,
        initialUri: safeUri,
        acceptHeader: 'application/octet-stream, */*',
        stepTimeout: connectTimeout,
      );
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        client.close(force: true);
        throw HttpException(
          'APK download failed with HTTP ${response.statusCode}',
          uri: safeUri,
        );
      }
      final int? contentLength =
          response.contentLength > 0 ? response.contentLength : null;
      bool closed = false;
      Future<void> closeClient() async {
        if (!closed) {
          closed = true;
          client.close(force: true);
        }
      }

      final StreamController<List<int>> controller =
          StreamController<List<int>>();
      StreamSubscription<List<int>>? sub;
      sub = response.listen(
        controller.add,
        onError: (Object error, StackTrace stackTrace) {
          if (!controller.isClosed) {
            controller.addError(error, stackTrace);
            unawaited(controller.close());
          }
          unawaited(closeClient());
        },
        onDone: () {
          if (!controller.isClosed) {
            unawaited(controller.close());
          }
          unawaited(closeClient());
        },
        cancelOnError: true,
      );
      controller.onCancel = () async {
        await sub?.cancel();
        await closeClient();
      };

      return AppUpdateByteStreamResponse(
        stream: controller.stream,
        contentLength: contentLength,
        abort: () async {
          await sub?.cancel();
          await closeClient();
          if (!controller.isClosed) {
            await controller.close();
          }
        },
      );
    } on Object {
      client.close(force: true);
      rethrow;
    }
  }
}

/// 双源高可用版本检查与静默节流领域服务。
///
/// - 主源：`https://fortuneboot.com/app-version.json`（5 秒超时，绑定 `AnonymousInstallIdStore` 时自动携带 `X-Fortune-*` 三项匿名头）；
/// - 兜底源：`https://api.github.com/repos/shuaichi/FortuneBoot-App/releases/latest`
///   （经核对 `git remote -v` 与 `docs/freeze/M0_CLIENT_HOST_FREEZE_MANIFEST.md` 真实仓库路径对齐，零附加自定义头）。
class InAppUpdateService {
  InAppUpdateService({
    AppUpdateHttpTransport? transport,
    LegacyPreferencesDriver? preferencesDriver,
    AnonymousInstallIdStore? installIdStore,
    String? operatingSystemOverride,
    this.endpointGuard = const HttpsOnlyEndpointGuard(),
    this.officialManifestUrl = defaultOfficialManifestUrl,
    this.githubReleasesLatestUrl = defaultGitHubReleasesLatestUrl,
    this.localVersion = AppReleaseVersion.name,
    this.primaryTimeout = defaultPrimaryTimeout,
    this.fallbackTimeout = defaultFallbackTimeout,
    this.snoozeDuration = defaultSnoozeDuration,
    DateTime Function()? clock,
  })  : _transport = transport ??
            DartIoAppUpdateHttpTransport(
              endpointGuard: endpointGuard,
              userAgentVersion: localVersion,
              installIdStore: installIdStore,
              operatingSystemOverride: operatingSystemOverride,
              telemetryVersion: localVersion,
            ),
        _preferences = preferencesDriver ?? InMemoryLegacyPreferencesDriver(),
        _clock = clock ?? DateTime.now;

  static const String defaultOfficialManifestUrl =
      'https://fortuneboot.com/app-version.json';

  /// 经核对仓内 `git remote -v` 与 `M0_CLIENT_HOST_FREEZE_MANIFEST.md` 的真实 GitHub `owner/repo`。
  static const String canonicalGitHubOwnerRepo = 'shuaichi/FortuneBoot-App';

  static const String defaultGitHubReleasesLatestUrl =
      'https://api.github.com/repos/$canonicalGitHubOwnerRepo/releases/latest';

  static const Duration defaultPrimaryTimeout = Duration(seconds: 5);
  static const Duration defaultFallbackTimeout = Duration(seconds: 8);
  static const Duration defaultSnoozeDuration = Duration(hours: 24);

  static const String prefKeySnoozedUntilEpochMs =
      'fortune.v3.app_updater.snoozed_until_epoch_ms';
  static const String prefKeySkippedVersion =
      'fortune.v3.app_updater.skipped_version';

  final AppUpdateHttpTransport _transport;
  final LegacyPreferencesDriver _preferences;
  final HttpsOnlyEndpointGuard endpointGuard;
  final String officialManifestUrl;
  final String githubReleasesLatestUrl;
  final String localVersion;
  final Duration primaryTimeout;
  final Duration fallbackTimeout;
  final Duration snoozeDuration;
  final DateTime Function() _clock;

  AppUpdateHttpTransport get transport => _transport;

  /// 执行双源在线版本检测（官网静态 JSON 优先 -> 异常/超时无感切换 GitHub Releases 兜底）。
  Future<AppUpdateCheckDecision> checkVersion({required bool manual}) async {
    final SemVerTriplet localSemVer =
        SemVerTriplet.tryParse(localVersion) ??
            SemVerTriplet.parse(AppReleaseVersion.defaultName);

    AppReleaseManifest? manifest;
    Object? primaryError;
    try {
      manifest = await _fetchOfficialManifest();
      TelemetryCounterAccumulator.record(
        TelemetryEventKeys.updateCheckPrimaryOk,
      );
    } on EndpointSecurityException {
      // 主源 URL 配置若被篡改为非 HTTPS 明文协议，直接阻断上报安全错误，绝不静默掩盖安全违规。
      rethrow;
    } on Object catch (e) {
      primaryError = e;
    }

    if (manifest == null) {
      try {
        manifest = await _fetchGitHubFallbackManifest();
        TelemetryCounterAccumulator.record(
          TelemetryEventKeys.updateCheckGithubFallback,
        );
      } on EndpointSecurityException {
        rethrow;
      } on Object catch (fallbackError) {
        TelemetryCounterAccumulator.record(
          TelemetryEventKeys.updateCheckFailed,
        );
        return AppUpdateCheckDecision(
          localVersion: localSemVer.canonical,
          hasUpdate: false,
          isForceUpdate: false,
          shouldPresentModal: false,
          errorMessage:
              'Primary(${primaryError ?? "failed"}) -> Fallback($fallbackError)',
        );
      }
    }

    final bool hasUpdate =
        manifest.latestSemVer.isStrictlyGreaterThan(localSemVer);
    final bool isForceUpdate = manifest.minRequiredSemVer != null &&
        localSemVer.isLessThan(manifest.minRequiredSemVer!);

    if (!hasUpdate) {
      return AppUpdateCheckDecision(
        localVersion: localSemVer.canonical,
        hasUpdate: false,
        isForceUpdate: false,
        shouldPresentModal: false,
        manifest: manifest,
      );
    }

    if (manual || isForceUpdate) {
      return AppUpdateCheckDecision(
        localVersion: localSemVer.canonical,
        hasUpdate: true,
        isForceUpdate: isForceUpdate,
        shouldPresentModal: true,
        manifest: manifest,
      );
    }

    final String? skippedVersion =
        (await _preferences.readString(prefKeySkippedVersion))?.trim();
    final bool suppressedBySkip = skippedVersion != null &&
        skippedVersion.isNotEmpty &&
        skippedVersion == manifest.latestVersion;

    final int? snoozedUntilMs =
        await _preferences.readInt(prefKeySnoozedUntilEpochMs);
    final int nowMs = _clock().millisecondsSinceEpoch;
    final bool suppressedBySnooze =
        snoozedUntilMs != null && nowMs < snoozedUntilMs;

    return AppUpdateCheckDecision(
      localVersion: localSemVer.canonical,
      hasUpdate: true,
      isForceUpdate: false,
      shouldPresentModal: !suppressedBySkip && !suppressedBySnooze,
      manifest: manifest,
      isSuppressedBySnooze: suppressedBySnooze,
      isSuppressedBySkipVersion: suppressedBySkip,
    );
  }

  /// 记录「稍后再说」（24 小时内静默启动检查不再自动弹窗）。
  Future<void> recordSnoozeFor24Hours() async {
    final int untilMs = _clock().add(snoozeDuration).millisecondsSinceEpoch;
    await _preferences.writeInt(prefKeySnoozedUntilEpochMs, untilMs);
  }

  /// 记录「跳过此版本」（对该目标版本号静默启动检查不再自动弹窗；手动点击检查始终绕过）。
  Future<void> recordSkippedVersion(String targetVersion) async {
    final SemVerTriplet? parsed = SemVerTriplet.tryParse(targetVersion);
    final String normalized = parsed?.canonical ?? targetVersion.trim();
    if (normalized.isEmpty) {
      return;
    }
    await _preferences.writeString(prefKeySkippedVersion, normalized);
  }

  Future<AppReleaseManifest> _fetchOfficialManifest() async {
    final Uri uri = endpointGuard.parseAndValidateUrl(officialManifestUrl);
    final String rawJson = await _transport.fetchJsonString(
      uri,
      timeout: primaryTimeout,
    );
    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! Map) {
      throw const FormatException('Official app-version.json root must be an object');
    }
    final Map<String, Object?> map = decoded.map<String, Object?>(
      (Object? k, Object? v) => MapEntry<String, Object?>('$k', v),
    );
    return AppReleaseManifest.fromOfficialJson(
      map,
      endpointGuard: endpointGuard,
    );
  }

  Future<AppReleaseManifest> _fetchGitHubFallbackManifest() async {
    final Uri uri = endpointGuard.parseAndValidateUrl(githubReleasesLatestUrl);
    final String rawJson = await _transport.fetchJsonString(
      uri,
      timeout: fallbackTimeout,
    );
    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! Map) {
      throw const FormatException('GitHub latest release JSON root must be an object');
    }
    final Map<String, Object?> map = decoded.map<String, Object?>(
      (Object? k, Object? v) => MapEntry<String, Object?>('$k', v),
    );
    return AppReleaseManifest.fromGitHubReleaseJson(
      map,
      endpointGuard: endpointGuard,
    );
  }
}

/// Android 应用内流式下载与 SHA-256 校验阶段状态枚举。
enum AppUpdateDownloadPhase {
  idle,
  downloading,
  verifyingSha256,
  readyToInstall,
  failed,
}

/// 应用内更新错误分类（供 UI 映射精准多语言文案）。
enum AppUpdateFailureKind {
  checkNetworkFailed,
  insecureEndpointBlocked,
  missingAndroidApkUrl,
  downloadIoFailed,
  sha256Mismatch,
  installLaunchFailed,
  externalStoreLaunchFailed,
}

/// 应用内版本检查、更新面板展示与三端升级闭环状态控制器（`L4B` 纯净 `ChangeNotifier`）。
class AppUpdateController extends ChangeNotifier {
  AppUpdateController({
    InAppUpdateService? service,
    AppUpdaterPort? updaterPort,
    String? operatingSystemOverride,
    Future<Directory> Function()? fallbackCacheDirectoryProvider,
    this.downloadConnectTimeout = const Duration(seconds: 15),
  })  : _service = service ?? InAppUpdateService(),
        _updaterPort = updaterPort ?? const MethodChannelAppUpdaterAdapter(),
        _operatingSystemOverride = operatingSystemOverride,
        _fallbackCacheDirectoryProvider = fallbackCacheDirectoryProvider;

  final InAppUpdateService _service;
  final AppUpdaterPort _updaterPort;
  final String? _operatingSystemOverride;
  final Future<Directory> Function()? _fallbackCacheDirectoryProvider;
  final Duration downloadConnectTimeout;

  bool _disposed = false;
  bool _isChecking = false;
  bool _isModalVisible = false;
  AppUpdateCheckDecision? _latestDecision;

  AppUpdateDownloadPhase _downloadPhase = AppUpdateDownloadPhase.idle;
  int _downloadedBytes = 0;
  int? _totalBytes;
  String? _verifiedApkPath;
  AppUpdateFailureKind? _failureKind;
  String? _failureDetail;

  int _activeDownloadToken = 0;
  AppUpdateByteStreamResponse? _activeStreamResponse;
  File? _activePartFile;

  String get localVersion => _service.localVersion;

  String get effectiveOperatingSystem {
    final String? override = _operatingSystemOverride;
    if (override != null && override.trim().isNotEmpty) {
      return override.trim().toLowerCase();
    }
    return kIsWeb ? 'web' : Platform.operatingSystem.toLowerCase();
  }

  bool get isAndroidPlatform => effectiveOperatingSystem == 'android';

  bool get isIosPlatform => effectiveOperatingSystem == 'ios';

  bool get isOhosPlatform => effectiveOperatingSystem == 'ohos';

  bool get isChecking => _isChecking;

  bool get isModalVisible => _isModalVisible;

  AppUpdateCheckDecision? get latestDecision => _latestDecision;

  AppReleaseManifest? get manifest => _latestDecision?.manifest;

  bool get hasUpdate => _latestDecision?.hasUpdate ?? false;

  bool get isForceUpdate => _latestDecision?.isForceUpdate ?? false;

  String? get availableVersion =>
      hasUpdate ? _latestDecision?.manifest?.latestVersion : null;

  AppUpdateDownloadPhase get downloadPhase => _downloadPhase;

  int get downloadedBytes => _downloadedBytes;

  int? get totalBytes => _totalBytes ?? manifest?.androidApkSizeBytes;

  double? get downloadProgress {
    final int? total = totalBytes;
    if (total == null || total <= 0) {
      return null;
    }
    final double ratio = _downloadedBytes / total;
    if (ratio < 0.0) {
      return 0.0;
    }
    if (ratio > 1.0) {
      return 1.0;
    }
    return ratio;
  }

  String? get verifiedApkPath => _verifiedApkPath;

  AppUpdateFailureKind? get failureKind => _failureKind;

  String? get failureDetail => _failureDetail;

  /// 执行版本检查（`manual: true` 绕过一切节流；`manual: false` 遵循 24h 稍后与跳过版本节流）。
  Future<AppUpdateCheckDecision> checkForUpdate({required bool manual}) async {
    if (_isChecking) {
      return _latestDecision ??
          AppUpdateCheckDecision(
            localVersion: localVersion,
            hasUpdate: false,
            isForceUpdate: false,
            shouldPresentModal: false,
          );
    }
    _isChecking = true;
    if (manual) {
      _failureKind = null;
      _failureDetail = null;
    }
    _notifySafely();

    try {
      final AppUpdateCheckDecision decision =
          await _service.checkVersion(manual: manual);
      final String? previousVersion = _latestDecision?.manifest?.latestVersion;
      _latestDecision = decision;
      if (decision.manifest?.latestVersion != previousVersion &&
          _downloadPhase != AppUpdateDownloadPhase.downloading) {
        _resetDownloadArtifactsState();
      }
      if (decision.shouldPresentModal && decision.hasUpdate) {
        _isModalVisible = true;
      }
      if (!decision.isSucceeded && manual) {
        _failureKind = AppUpdateFailureKind.checkNetworkFailed;
        _failureDetail = decision.errorMessage;
      }
      return decision;
    } on EndpointSecurityException catch (e) {
      _failureKind = AppUpdateFailureKind.insecureEndpointBlocked;
      _failureDetail = e.message;
      final AppUpdateCheckDecision blocked = AppUpdateCheckDecision(
        localVersion: localVersion,
        hasUpdate: false,
        isForceUpdate: false,
        shouldPresentModal: false,
        errorMessage: e.toString(),
      );
      _latestDecision = blocked;
      return blocked;
    } finally {
      _isChecking = false;
      _notifySafely();
    }
  }

  /// 主动打开更新面板（当已有检出新版本时）。
  void presentUpdateModal() {
    if (hasUpdate && manifest != null) {
      _isModalVisible = true;
      _notifySafely();
    }
  }

  /// 关闭更新面板（强制更新 `local < minRequiredVersion` 时硬禁用关闭！）。
  Future<void> closeUpdateModal() async {
    if (isForceUpdate) {
      return;
    }
    if (_downloadPhase == AppUpdateDownloadPhase.downloading) {
      await cancelDownload();
    }
    _isModalVisible = false;
    _notifySafely();
  }

  /// 用户点击「稍后再说」（24 小时内静默检查不重复弹窗；强制更新时禁用）。
  Future<void> snoozeFor24Hours() async {
    if (isForceUpdate) {
      return;
    }
    if (_downloadPhase == AppUpdateDownloadPhase.downloading) {
      await cancelDownload();
    }
    await _service.recordSnoozeFor24Hours();
    _isModalVisible = false;
    _notifySafely();
  }

  /// 用户点击「跳过此版本」（对该版本号不再自动弹窗；强制更新时禁用）。
  Future<void> skipAvailableVersion() async {
    if (isForceUpdate) {
      return;
    }
    final String? ver = availableVersion;
    if (ver == null || ver.isEmpty) {
      return;
    }
    if (_downloadPhase == AppUpdateDownloadPhase.downloading) {
      await cancelDownload();
    }
    await _service.recordSkippedVersion(ver);
    _isModalVisible = false;
    _notifySafely();
  }

  /// Android 应用内流式下载、纯 Dart SHA-256 完整性防篡改校验与自动拉起系统安装器闭环。
  Future<bool> startAndroidDownloadAndInstall() async {
    if (_downloadPhase == AppUpdateDownloadPhase.downloading ||
        _downloadPhase == AppUpdateDownloadPhase.verifyingSha256) {
      return false;
    }
    final AppReleaseManifest? targetManifest = manifest;
    final String rawApkUrl = (targetManifest?.androidApkUrl ?? '').trim();
    if (targetManifest == null || rawApkUrl.isEmpty) {
      _downloadPhase = AppUpdateDownloadPhase.failed;
      _failureKind = AppUpdateFailureKind.missingAndroidApkUrl;
      _notifySafely();
      return false;
    }

    late final Uri validatedApkUri;
    try {
      validatedApkUri = _service.endpointGuard.parseAndValidateUrl(rawApkUrl);
    } on EndpointSecurityException catch (e) {
      _downloadPhase = AppUpdateDownloadPhase.failed;
      _failureKind = AppUpdateFailureKind.insecureEndpointBlocked;
      _failureDetail = e.message;
      _notifySafely();
      return false;
    }

    final int token = ++_activeDownloadToken;
    _downloadPhase = AppUpdateDownloadPhase.downloading;
    _downloadedBytes = 0;
    _totalBytes = targetManifest.androidApkSizeBytes;
    _verifiedApkPath = null;
    _failureKind = null;
    _failureDetail = null;
    _notifySafely();

    final String fileName = MethodChannelAppUpdaterAdapter.sanitizeApkFileName(
      'fortuneboot-v${targetManifest.latestVersion}.apk',
    );
    String? targetApkPath =
        await _updaterPort.getApkDownloadCachePath(fileName);
    if (targetApkPath == null || targetApkPath.trim().isEmpty) {
      final Future<Directory> Function()? fallbackProvider =
          _fallbackCacheDirectoryProvider;
      if (fallbackProvider != null) {
        final Directory fallbackDir = await fallbackProvider();
        if (!await fallbackDir.exists()) {
          await fallbackDir.create(recursive: true);
        }
        targetApkPath =
            '${fallbackDir.path}${Platform.pathSeparator}$fileName';
      }
    }
    if (token != _activeDownloadToken || _disposed) {
      return false;
    }
    if (targetApkPath == null || targetApkPath.trim().isEmpty) {
      _downloadPhase = AppUpdateDownloadPhase.failed;
      _failureKind = AppUpdateFailureKind.downloadIoFailed;
      _notifySafely();
      return false;
    }

    final File finalApkFile = File(targetApkPath);
    final File partFile = File('$targetApkPath.part');
    _activePartFile = partFile;
    IOSink? fileSink;

    try {
      if (!await finalApkFile.parent.exists()) {
        await finalApkFile.parent.create(recursive: true);
      }
      if (await partFile.exists()) {
        await partFile.delete();
      }

      final AppUpdateByteStreamResponse streamResp =
          await _service.transport.openApkDownloadStream(
        validatedApkUri,
        connectTimeout: downloadConnectTimeout,
      );
      if (token != _activeDownloadToken || _disposed) {
        await streamResp.abort();
        await _deleteFileQuietly(partFile);
        return false;
      }
      _activeStreamResponse = streamResp;
      if (streamResp.contentLength != null && streamResp.contentLength! > 0) {
        _totalBytes = streamResp.contentLength;
        _notifySafely();
      }

      final IOSink activeSink = partFile.openWrite(mode: FileMode.writeOnly);
      fileSink = activeSink;
      await for (final List<int> chunk in streamResp.stream) {
        if (token != _activeDownloadToken || _disposed) {
          fileSink = null;
          await activeSink.close();
          await streamResp.abort();
          await _deleteFileQuietly(partFile);
          return false;
        }
        activeSink.add(chunk);
        _downloadedBytes += chunk.length;
        _notifySafely();
      }

      await activeSink.flush();
      fileSink = null;
      await activeSink.close();
      _activeStreamResponse = null;

      if (token != _activeDownloadToken || _disposed) {
        await _deleteFileQuietly(partFile);
        return false;
      }

      if (_downloadedBytes <= 0) {
        await _deleteFileQuietly(partFile);
        _downloadPhase = AppUpdateDownloadPhase.failed;
        _failureKind = AppUpdateFailureKind.downloadIoFailed;
        _notifySafely();
        return false;
      }

      // 纯 Dart 流式 SHA-256 完整性防篡改校验（若清单包含 64 位 androidApkSha256）
      final String? expectedSha256 = targetManifest.androidApkSha256;
      if (expectedSha256 != null && expectedSha256.isNotEmpty) {
        _downloadPhase = AppUpdateDownloadPhase.verifyingSha256;
        _notifySafely();

        final String actualSha256 = await PureDartSha256.hashFileHex(partFile);
        if (token != _activeDownloadToken || _disposed) {
          await _deleteFileQuietly(partFile);
          return false;
        }
        if (actualSha256.toLowerCase() != expectedSha256.toLowerCase()) {
          // 哈希不匹配：立即物理销毁临时安装包与目标 APK 并阻断安装！
          await _deleteFileQuietly(partFile);
          await _deleteFileQuietly(finalApkFile);
          _activePartFile = null;
          _verifiedApkPath = null;
          _downloadPhase = AppUpdateDownloadPhase.failed;
          _failureKind = AppUpdateFailureKind.sha256Mismatch;
          _failureDetail = 'expected=$expectedSha256 actual=$actualSha256';
          TelemetryCounterAccumulator.record(
            TelemetryEventKeys.updateApkSha256Mismatch,
          );
          _notifySafely();
          return false;
        }
      }

      if (await finalApkFile.exists()) {
        await finalApkFile.delete();
      }
      await partFile.rename(finalApkFile.path);
      _activePartFile = null;
      _verifiedApkPath = finalApkFile.path;
      _downloadPhase = AppUpdateDownloadPhase.readyToInstall;
      TelemetryCounterAccumulator.record(
        TelemetryEventKeys.updateApkDownloadOk,
      );
      _notifySafely();

      final bool installLaunched =
          await _updaterPort.installAndroidApk(finalApkFile.path);
      if (!installLaunched) {
        _failureKind = AppUpdateFailureKind.installLaunchFailed;
        _notifySafely();
      }
      return installLaunched;
    } on EndpointSecurityException catch (e) {
      await fileSink?.close();
      await _deleteFileQuietly(partFile);
      _activePartFile = null;
      _activeStreamResponse = null;
      if (token == _activeDownloadToken) {
        _downloadPhase = AppUpdateDownloadPhase.failed;
        _failureKind = AppUpdateFailureKind.insecureEndpointBlocked;
        _failureDetail = e.message;
        _notifySafely();
      }
      return false;
    } on Object catch (e) {
      await fileSink?.close();
      await _deleteFileQuietly(partFile);
      _activePartFile = null;
      _activeStreamResponse = null;
      if (token == _activeDownloadToken) {
        _downloadPhase = AppUpdateDownloadPhase.failed;
        _failureKind = AppUpdateFailureKind.downloadIoFailed;
        _failureDetail = '$e';
        _notifySafely();
      }
      return false;
    }
  }

  /// 取消正在进行的 APK 流式下载并清理残留 `.part` 临时文件。
  Future<void> cancelDownload() async {
    _activeDownloadToken += 1;
    final AppUpdateByteStreamResponse? activeResp = _activeStreamResponse;
    _activeStreamResponse = null;
    final File? partFile = _activePartFile;
    _activePartFile = null;

    if (activeResp != null) {
      await activeResp.abort();
    }
    if (partFile != null) {
      await _deleteFileQuietly(partFile);
    }
    _downloadPhase = AppUpdateDownloadPhase.idle;
    _downloadedBytes = 0;
    _failureKind = null;
    _failureDetail = null;
    _notifySafely();
  }

  /// 校验通过后再次拉起 Android 系统安装器（「重新拉起安装」按钮）。
  Future<bool> relaunchAndroidInstall() async {
    final String? path = _verifiedApkPath;
    if (path == null || path.isEmpty) {
      return false;
    }
    final File apkFile = File(path);
    if (!await apkFile.exists()) {
      _verifiedApkPath = null;
      _downloadPhase = AppUpdateDownloadPhase.idle;
      _notifySafely();
      return false;
    }
    final bool ok = await _updaterPort.installAndroidApk(path);
    if (!ok) {
      _failureKind = AppUpdateFailureKind.installLaunchFailed;
      _notifySafely();
    } else if (_failureKind == AppUpdateFailureKind.installLaunchFailed) {
      _failureKind = null;
      _notifySafely();
    }
    return ok;
  }

  /// iOS 一键跳转 App Store（支持 `itms-apps://` 原生直达，未填正式数字 ID 或协议不可用时优雅回退 `https://apps.apple.com` -> 官网下载页）。
  Future<bool> launchIosAppStoreOrFallback() async {
    final AppReleaseManifest? targetManifest = manifest;
    final String fallbackWeb =
        targetManifest?.fallbackWebDownloadUrl ??
            AppReleaseManifest.defaultOfficialWebUrl;
    final String rawIosUrl = (targetManifest?.iosAppStoreUrl ?? '').trim();
    final String effectiveIosUrl = _hasConfiguredRealIosStoreUrl(rawIosUrl)
        ? rawIosUrl
        : AppReleaseManifest.defaultIosAppStoreUrl;

    if (_hasConfiguredRealIosStoreUrl(effectiveIosUrl)) {
      final bool primaryOpened =
          await _updaterPort.openExternalStoreOrUrl(effectiveIosUrl);
      if (primaryOpened) {
        TelemetryCounterAccumulator.record(TelemetryEventKeys.updateStoreJump);
        _clearStoreFailure();
        return true;
      }

      // 若 itms-apps:// 在当前设备/模拟器无法打开，优雅回退至官方 https://apps.apple.com/cn/app/id6745729066 或同路径 HTTPS
      if (effectiveIosUrl.toLowerCase().startsWith('itms-apps://')) {
        final String httpsAppStoreUrl =
            effectiveIosUrl.toLowerCase().contains(
                      AppReleaseManifest.defaultIosAppStoreId,
                    )
                ? AppReleaseManifest.defaultIosAppStoreWebUrl
                : _convertItmsAppsToHttpsUrl(effectiveIosUrl);
        if (httpsAppStoreUrl.isNotEmpty) {
          final bool httpsOpened =
              await _updaterPort.openExternalStoreOrUrl(httpsAppStoreUrl);
          if (httpsOpened) {
            TelemetryCounterAccumulator.record(
              TelemetryEventKeys.updateStoreJump,
            );
            _clearStoreFailure();
            return true;
          }
        }
      }
    }

    final bool fallbackOpened =
        await _updaterPort.openExternalStoreOrUrl(fallbackWeb);
    if (!fallbackOpened) {
      _failureKind = AppUpdateFailureKind.externalStoreLaunchFailed;
      _notifySafely();
    } else {
      TelemetryCounterAccumulator.record(TelemetryEventKeys.updateStoreJump);
      _clearStoreFailure();
    }
    return fallbackOpened;
  }

  /// HarmonyOS / 桌面端通过系统浏览器或应用市场安全打开官方下载页。
  Future<bool> launchOfficialWebsiteDownload() async {
    final String url = manifest?.fallbackWebDownloadUrl ??
        AppReleaseManifest.defaultOfficialWebUrl;
    final bool opened = await _updaterPort.openExternalStoreOrUrl(url);
    if (!opened) {
      _failureKind = AppUpdateFailureKind.externalStoreLaunchFailed;
      _notifySafely();
    } else {
      TelemetryCounterAccumulator.record(TelemetryEventKeys.updateStoreJump);
      _clearStoreFailure();
    }
    return opened;
  }

  static bool _hasConfiguredRealIosStoreUrl(String rawIosUrl) {
    if (rawIosUrl.isEmpty) {
      return false;
    }
    if (!MethodChannelAppUpdaterAdapter.isAllowedExternalUpdaterUrl(
      rawIosUrl,
    )) {
      return false;
    }
    final String lower = rawIosUrl.toLowerCase();
    // 拦截示例模板中尚未替换为正式数字 ID 的 idXXXXXXXXXX 占位符
    if (RegExp('idx{3,}').hasMatch(lower)) {
      return false;
    }
    return lower.startsWith('itms-apps://') || lower.startsWith('https://');
  }

  static String _convertItmsAppsToHttpsUrl(String itmsAppsUrl) {
    final Uri? parsed = Uri.tryParse(itmsAppsUrl.trim());
    if (parsed == null || parsed.host.isEmpty) {
      return '';
    }
    final String normalizedHost =
        parsed.host.toLowerCase() == 'itunes.apple.com'
            ? 'apps.apple.com'
            : parsed.host;
    return parsed
        .replace(scheme: 'https', host: normalizedHost)
        .toString();
  }

  void _clearStoreFailure() {
    if (_failureKind == AppUpdateFailureKind.externalStoreLaunchFailed) {
      _failureKind = null;
      _notifySafely();
    }
  }

  void _resetDownloadArtifactsState() {
    _downloadPhase = AppUpdateDownloadPhase.idle;
    _downloadedBytes = 0;
    _totalBytes = manifest?.androidApkSizeBytes;
    _verifiedApkPath = null;
    _failureKind = null;
    _failureDetail = null;
  }

  static Future<void> _deleteFileQuietly(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } on Object {
      // 忽略临时文件删除竞态
    }
  }

  void _notifySafely() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _activeDownloadToken += 1;
    final AppUpdateByteStreamResponse? activeResp = _activeStreamResponse;
    _activeStreamResponse = null;
    if (activeResp != null) {
      unawaited(activeResp.abort());
    }
    super.dispose();
  }
}

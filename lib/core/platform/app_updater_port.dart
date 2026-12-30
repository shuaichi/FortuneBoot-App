import 'package:flutter/services.dart';

/// 三端零 Pub 插件依赖原生应用内更新与外部商店跳转统一通道名称。
const String kAppUpdaterChannelName = 'com.fortuneboot/app_updater';

/// `L4B` 三端零第三方依赖应用内更新原生桥接端口抽象。
///
/// - Android：定位私有缓存目录 `cacheDir/updates/<fileName>`，校验 `canRequestPackageInstalls()`，
///   未授权时引导跳转未知来源设置并在返回 App（`onResume`）后自动续接拉起只读 `content://` 系统安装器；
/// - iOS：白名单放行 `itms-apps://` 与 `https://`，调用 `UIApplication.shared.open` 直跳 App Store；
/// - HarmonyOS：白名单放行 `https://` 与 `store://`，安全拉起系统应用市场或浏览器；
/// - Desktop / 测试环境：捕获 `MissingPluginException` / `PlatformException` 优雅返回，绝不崩溃。
abstract interface class AppUpdaterPort {
  /// 获取 Android 应用私有缓存目录中的 APK 下载目标绝对路径（零外部存储权限）。
  Future<String?> getApkDownloadCachePath(String fileName);

  /// 拉起 Android 原生系统包安装器安装指定私有缓存路径下的 APK。
  Future<bool> installAndroidApk(String apkFilePath);

  /// 通过原生系统能力打开应用商店页或官方 HTTPS 下载页（严格限定白名单 scheme）。
  Future<bool> openExternalStoreOrUrl(String url);
}

/// 基于 `MethodChannel('com.fortuneboot/app_updater')` 的三端标准更新适配器。
class MethodChannelAppUpdaterAdapter implements AppUpdaterPort {
  const MethodChannelAppUpdaterAdapter({
    MethodChannel channel = const MethodChannel(kAppUpdaterChannelName),
  }) : _channel = channel;

  static const String methodGetApkDownloadCachePath = 'getApkDownloadCachePath';
  static const String methodInstallAndroidApk = 'installAndroidApk';
  static const String methodOpenExternalStoreOrUrl = 'openExternalStoreOrUrl';

  /// 允许通过原生通道外跳的严格协议白名单（100% 拒绝 `http://`、`file://`、`javascript:` 等）。
  static const Set<String> allowedExternalSchemes = <String>{
    'https',
    'itms-apps',
    'store',
  };

  final MethodChannel _channel;

  /// 净化 APK 缓存文件名，剔除一切路径穿越字符并强制 `.apk` 后缀。
  static String sanitizeApkFileName(String rawFileName) {
    final String stripped = rawFileName
        .trim()
        .replaceAll(RegExp(r'[/\\]+'), '_')
        .replaceAll('..', '_')
        .replaceAll(RegExp('[^a-zA-Z0-9._-]'), '_');
    if (stripped.isEmpty || stripped == '.apk') {
      return 'fortuneboot-update.apk';
    }
    return stripped.toLowerCase().endsWith('.apk')
        ? stripped
        : '$stripped.apk';
  }

  /// 校验外部商店或官方下载链接是否符合白名单协议与无凭据安全约束。
  static bool isAllowedExternalUpdaterUrl(String rawUrl) {
    final String trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      return false;
    }
    final Uri? uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.userInfo.isNotEmpty) {
      return false;
    }
    final String scheme = uri.scheme.trim().toLowerCase();
    if (!allowedExternalSchemes.contains(scheme)) {
      return false;
    }
    return uri.host.trim().isNotEmpty;
  }

  @override
  Future<String?> getApkDownloadCachePath(String fileName) async {
    final String safeFileName = sanitizeApkFileName(fileName);
    try {
      final Object? reply = await _channel.invokeMethod<Object?>(
        methodGetApkDownloadCachePath,
        <String, Object?>{'fileName': safeFileName},
      );
      if (reply is String) {
        final String trimmed = reply.trim();
        return trimmed.isEmpty ? null : trimmed;
      }
      if (reply is Map) {
        final String path = (reply['path'] ?? '').toString().trim();
        return path.isEmpty ? null : path;
      }
      return null;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } on Object {
      return null;
    }
  }

  @override
  Future<bool> installAndroidApk(String apkFilePath) async {
    final String cleanPath = apkFilePath.trim();
    if (cleanPath.isEmpty || !cleanPath.toLowerCase().endsWith('.apk')) {
      return false;
    }
    try {
      final Object? reply = await _channel.invokeMethod<Object?>(
        methodInstallAndroidApk,
        <String, Object?>{'apkFilePath': cleanPath},
      );
      if (reply is bool) {
        return reply;
      }
      if (reply is Map) {
        return reply['launched'] == true ||
            reply['pendingPermission'] == true ||
            reply['ok'] == true;
      }
      return false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> openExternalStoreOrUrl(String url) async {
    final String trimmed = url.trim();
    if (!isAllowedExternalUpdaterUrl(trimmed)) {
      return false;
    }
    try {
      final Object? reply = await _channel.invokeMethod<Object?>(
        methodOpenExternalStoreOrUrl,
        <String, Object?>{'url': trimmed},
      );
      if (reply is bool) {
        return reply;
      }
      if (reply is Map) {
        return reply['opened'] == true || reply['ok'] == true;
      }
      return false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on Object {
      return false;
    }
  }
}

import 'package:meta/meta.dart';

/// 应用发布版本元数据（与 `pubspec.yaml` / 上架版本对齐）。
///
/// DevEco 打包前运行 `scripts/set_ohos_version.ps1`（或 `./build.sh`）会同步刷新本文件；
/// 同时兼容 `--dart-define=FORTUNE_VERSION_NAME=...` 与 `--dart-define=FORTUNE_BUILD_NUMBER=...`。
/// 鸿蒙端无 `package_info_plus` 原生实现时，设置/关于面板以此作为权威版本回退。
@immutable
final class AppReleaseVersion {
  const AppReleaseVersion({
    this.versionName = name,
    this.buildNumber = build,
  });

  /// 默认版本号常量（versionName），对齐 `pubspec.yaml`。
  static const String defaultName = '1.6.1';

  /// 默认构建号常量（versionCode），对齐 `pubspec.yaml`。
  static const String defaultBuild = '2026101816';

  /// 版本号（versionName），例如 `1.6.1`。
  static const String name = String.fromEnvironment(
    'FORTUNE_VERSION_NAME',
    defaultValue: defaultName,
  );

  /// 构建号（versionCode），例如 `2026101816`。
  static const String build = String.fromEnvironment(
    'FORTUNE_BUILD_NUMBER',
    defaultValue: defaultBuild,
  );

  /// 关于面板标准展示文本：例如 `1.6.1（2026101816）`。
  static String get display =>
      const AppReleaseVersion().formattedDisplay;

  final String versionName;
  final String buildNumber;

  String get formattedDisplay {
    if (versionName.isEmpty) {
      return '';
    }
    if (buildNumber.isEmpty) {
      return versionName;
    }
    return '$versionName（$buildNumber）';
  }
}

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
  static const String defaultName = '2.0.2';

  /// 默认构建号常量（versionCode），对齐 `pubspec.yaml`。
  static const String defaultBuild = '2026122821';

  /// 版本号（versionName），例如 `2.0.2`。
  static const String name = String.fromEnvironment(
    'FORTUNE_VERSION_NAME',
    defaultValue: defaultName,
  );

  /// 构建号（versionCode），例如 `2026122821`。
  static const String build = String.fromEnvironment(
    'FORTUNE_BUILD_NUMBER',
    defaultValue: defaultBuild,
  );

  /// 关于面板标准展示文本：例如 `2.0.2（2026122821）`。
  static String get display =>
      const AppReleaseVersion().formattedDisplay;

  /// 按语言格式化的展示文本：`en` 使用半角括号 `2.0.2 (2026122821)`，`zh` 保持 `2.0.2（2026122821）`。
  static String displayForLocale(String languageCode) =>
      const AppReleaseVersion().formattedDisplayForLocale(languageCode);

  final String versionName;
  final String buildNumber;

  String get formattedDisplay => formattedDisplayForLocale('zh');

  String formattedDisplayForLocale(String languageCode) {
    if (versionName.isEmpty) {
      return '';
    }
    if (buildNumber.isEmpty) {
      return versionName;
    }
    final bool isEn = languageCode.trim().toLowerCase().startsWith('en');
    return isEn
        ? '$versionName ($buildNumber)'
        : '$versionName（$buildNumber）';
  }
}

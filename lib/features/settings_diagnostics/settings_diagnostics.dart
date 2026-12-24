import 'package:meta/meta.dart';

/// L2 业务特性模块：`settings_diagnostics`（个人偏好、双独立权限点系统日志与脱敏诊断包导出）。
///
/// 【工程约束 / 防误报】L2 仅允许依赖 L3/L4A/L4B，严禁横向 import 其他 `lib/features/*` 模块。
@immutable
final class SettingsDiagnosticsFeatureModule {
  const SettingsDiagnosticsFeatureModule._();

  static const String moduleId = 'settings_diagnostics';
  static const String defaultRoutePath = '/settings-diagnostics';
}

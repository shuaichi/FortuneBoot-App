import 'package:meta/meta.dart';

export 'application/diagnostics_logs_cubit.dart';
export 'data/audit_logs_models_and_service.dart';
export 'modals/log_detail_modal.dart';
export 'presentation/diagnostics_audit_center_view.dart';
export 'presentation/global_preferences_view.dart';

/// L2 业务特性模块：`settings_diagnostics`（个人偏好、双独立权限点系统日志与脱敏诊断包导出）。
///
/// 【工程约束 / 防误报】L2 仅允许依赖 L3/L4A/L4B，严禁横向 import 其他 `lib/features/*` 模块。
@immutable
final class SettingsDiagnosticsFeatureModule {
  const SettingsDiagnosticsFeatureModule._();

  static const String moduleId = 'settings_diagnostics';
  static const String defaultRoutePath = '/settings-diagnostics';
}

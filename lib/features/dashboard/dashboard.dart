import 'package:meta/meta.dart';

export 'application/dashboard_cubit.dart';
export 'data/dashboard_models_and_service.dart';
export 'presentation/dashboard_screen.dart';

/// L2 业务特性模块：`dashboard`（总览看板、互斥双待办胶囊与 7 卡双通道布局）。
///
/// 【工程约束 / 防误报】L2 仅允许依赖 L3/L4A/L4B，严禁横向 import 其他 `lib/features/*` 模块。
@immutable
final class DashboardFeatureModule {
  const DashboardFeatureModule._();

  static const String moduleId = 'dashboard';
  static const String defaultRoutePath = '/dashboard';
}

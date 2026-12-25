import 'package:meta/meta.dart';

export 'modals/calendar_day_drawer_modal.dart';
export 'modals/include_policy_modal.dart';

/// L2 业务特性模块：`stats_insights`（30 维统计洞察、收支日历三粒度条件必填与 9 卡布局）。
///
/// 【工程约束 / 防误报】L2 仅允许依赖 L3/L4A/L4B，严禁横向 import 其他 `lib/features/*` 模块。
@immutable
final class StatsInsightsFeatureModule {
  const StatsInsightsFeatureModule._();

  static const String moduleId = 'stats_insights';
  static const String defaultRoutePath = '/stats-insights';
}

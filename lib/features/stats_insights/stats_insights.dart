/// L2 业务特性模块：30 维统计洞察、9 卡双通道布局、收支日历与年度热力图、`#15 calendar_day_drawer` 与 `#16 include_policy`（闭合 `G-M5-03`）。
library;

import 'package:meta/meta.dart';

export 'application/stats_insights_cubit.dart';
export 'data/stats_card_catalog.dart';
export 'data/stats_insights_models_and_service.dart';
export 'modals/calendar_day_drawer_modal.dart';
export 'modals/include_policy_modal.dart';
export 'presentation/insights_charts_and_painters.dart';
export 'presentation/stats_insights_screen.dart';

@immutable
final class StatsInsightsFeatureModule {
  const StatsInsightsFeatureModule._();

  static const String moduleId = 'stats_insights';
  static const String defaultRoutePath = '/stats-insights';
}

import 'package:meta/meta.dart';

export 'application/recurring_bills_cubit.dart';
export 'data/recurring_bills_models_and_service.dart';
export 'domain/quartz_visual_cron_codec.dart';
export 'presentation/recurring_bills_screen.dart';

/// L2 业务特性模块：`recurring_bills`（四频可视化周期记账与单实例 `serverTimezone` 执行预览）。
///
/// 【工程约束 / 防误报】L2 仅允许依赖 L3/L4A/L4B，严禁横向 import 其他 `lib/features/*` 模块。
@immutable
final class RecurringBillsFeatureModule {
  const RecurringBillsFeatureModule._();

  static const String moduleId = 'recurring_bills';
  static const String defaultRoutePath = '/recurring-bills';
}

import 'package:meta/meta.dart';

export 'application/quick_add_cubit.dart';
export 'data/quick_add_draft_and_recovery_models.dart';
export 'data/quick_add_models_and_service.dart';
export 'presentation/global_unique_receipt_banner.dart';
export 'presentation/quick_add_draft_and_recovery_banners.dart';
export 'presentation/quick_add_workbench_sections.dart';

/// L2 业务特性模块：`quick_add`（五姿态极速记账抽屉/驻留工作台）。
///
/// 【工程约束 / 防误报】L2 仅允许依赖 L3/L4A/L4B，严禁横向 import 其他 `lib/features/*` 模块。
@immutable
final class QuickAddFeatureModule {
  const QuickAddFeatureModule._();

  static const String moduleId = 'quick_add';
  static const String defaultRoutePath = '/quick-add';
}

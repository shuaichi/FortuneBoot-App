import 'package:meta/meta.dart';

export 'application/dictionaries_cubit.dart';
export 'data/dictionaries_models_and_service.dart';
export 'modals/dictionaries_modals.dart';
export 'presentation/dictionaries_governance_view.dart';

/// L2 业务特性模块：`dictionaries`（根 `-1` 三级分类/标签树、商户、成员与父到子串行恢复回收站）。
///
/// 【工程约束 / 防误报】L2 仅允许依赖 L3/L4A/L4B，严禁横向 import 其他 `lib/features/*` 模块。
@immutable
final class DictionariesFeatureModule {
  const DictionariesFeatureModule._();

  static const String moduleId = 'dictionaries';
  static const String defaultRoutePath = '/dictionaries';
}

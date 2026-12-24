import 'package:meta/meta.dart';

export 'application/currencies_cubit.dart';
export 'data/currencies_models_and_service.dart';
export 'presentation/currencies_center_view.dart';

/// L2 业务特性模块：`currencies`（多币种全球参考汇率与 `*:*:*` 通配权限手动刷新）。
///
/// 【工程约束 / 防误报】L2 仅允许依赖 L3/L4A/L4B，严禁横向 import 其他 `lib/features/*` 模块。
@immutable
final class CurrenciesFeatureModule {
  const CurrenciesFeatureModule._();

  static const String moduleId = 'currencies';
  static const String defaultRoutePath = '/currencies';
}

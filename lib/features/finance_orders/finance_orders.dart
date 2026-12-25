import 'package:meta/meta.dart';

export 'application/finance_orders_cubit.dart';
export 'data/finance_orders_models_and_service.dart';
export 'presentation/finance_orders_screen.dart';

/// L2 业务特性模块：`finance_orders`（报销与借贷单据 V2、正交核对状态机与 11 行动作表）。
///
/// 【工程约束 / 防误报】L2 仅允许依赖 L3/L4A/L4B，严禁横向 import 其他 `lib/features/*` 模块。
@immutable
final class FinanceOrdersFeatureModule {
  const FinanceOrdersFeatureModule._();

  static const String moduleId = 'finance_orders';
  static const String defaultRoutePath = '/finance-orders';
}

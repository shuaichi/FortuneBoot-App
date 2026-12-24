import 'package:meta/meta.dart';

export 'application/accounts_cubit.dart';
export 'data/accounts_models_and_service.dart';
export 'modals/balance_adjust_modal.dart';
export 'presentation/accounts_center_view.dart';

/// L2 业务特性模块：`accounts`（四类资产负债账户、四向权限与空初值防误触余额校准）。
///
/// 【工程约束 / 防误报】L2 仅允许依赖 L3/L4A/L4B，严禁横向 import 其他 `lib/features/*` 模块。
@immutable
final class AccountsFeatureModule {
  const AccountsFeatureModule._();

  static const String moduleId = 'accounts';
  static const String defaultRoutePath = '/accounts';
}

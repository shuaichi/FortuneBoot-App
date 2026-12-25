import 'package:meta/meta.dart';

export 'application/goods_keeper_cubit.dart';
export 'data/goods_keeper_models_and_service.dart';
export 'modals/goods_lightbox_modal.dart';
export 'presentation/goods_keeper_screen.dart';

/// L2 业务特性模块：`goods_keeper`（归物折旧管理与 P3 原子使用次数递增）。
///
/// 【工程约束 / 防误报】L2 仅允许依赖 L3/L4A/L4B，严禁横向 import 其他 `lib/features/*` 模块。
@immutable
final class GoodsKeeperFeatureModule {
  const GoodsKeeperFeatureModule._();

  static const String moduleId = 'goods_keeper';
  static const String defaultRoutePath = '/goods-keeper';
}

import 'package:meta/meta.dart';

/// L2 业务特性模块：`groups_books`（财务分组、成员协作与按组独立账本治理）。
///
/// 【工程约束 / 防误报】L2 仅允许依赖 L3/L4A/L4B，严禁横向 import 其他 `lib/features/*` 模块。
@immutable
final class GroupsBooksFeatureModule {
  const GroupsBooksFeatureModule._();

  static const String moduleId = 'groups_books';
  static const String defaultRoutePath = '/groups-books';
}

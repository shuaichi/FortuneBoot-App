import 'package:fortuneboot/domain_shared/capabilities/bill_type_capability.dart';
import 'package:meta/meta.dart';

/// L2 业务特性模块：`quick_add`（极速记账台，开放 `1/2/3/5` 四类公开新建及五元组双槽草稿）。
///
/// 【工程约束 / 防误报】L2 仅允许依赖 L3/L4A/L4B，严禁横向 import 其他 `lib/features/*` 模块。
@immutable
final class QuickAddFeatureModule {
  const QuickAddFeatureModule._();

  static const String moduleId = 'quick_add';
  static const String defaultRoutePath = '/quick-add';

  static List<int> get supportedPublicCreateBillTypes => BillTypeCapability
      .publicCreatableCapabilities
      .map((BillTypeCapability c) => c.billType)
      .toList(growable: false);
}

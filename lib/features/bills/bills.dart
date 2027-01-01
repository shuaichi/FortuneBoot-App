import 'package:meta/meta.dart';

export 'application/bill_import_export_cubit.dart';
export 'application/bills_stream_cubit.dart';
export 'data/bill_import_export_models_and_service.dart';
export 'data/bills_models_and_service.dart';
export 'modals/imported_bills_modal.dart';
export 'presentation/bill_import_export_center_view.dart';
export 'presentation/bills_stream_screen.dart';
export 'presentation/fb_bill_refund_modal_sheet.dart';
export 'presentation/fb_tap_then_swipe_bill_row.dart';

/// L2 业务特性模块：`bills`（主流水 13 项筛选、双同向键集分页、双币种对账 CSV 与 View 5.2 导入导出中心）。
///
/// 【工程约束 / 防误报】L2 仅允许依赖 L3/L4A/L4B，严禁横向 import 其他 `lib/features/*` 模块。
@immutable
final class BillsFeatureModule {
  const BillsFeatureModule._();

  static const String moduleId = 'bills';
  static const String defaultRoutePath = '/bills';
}

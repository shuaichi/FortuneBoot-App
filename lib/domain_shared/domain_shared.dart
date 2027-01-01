/// L3 跨模块共享领域层统一导出入口（严格仅依赖 L4B `lib/core/`，零 L1/L2/L4A UI 依赖）。
library;

export 'attachments/multipart_attachment_reassembler.dart';
export 'auth/auth_models.dart';
export 'auth/user_profile_lifecycle_contracts.dart';
export 'bills/bill_stream_contracts.dart';
export 'capabilities/bill_type_capability.dart';
export 'capabilities/order_action_capability.dart';
export 'master_data/dictionaries_and_insights_contracts.dart';
export 'master_data/master_data_shared_contracts.dart';
export 'master_data/report_hierarchy_rollup_engine.dart';
export 'modals/business_modal_kind.dart';
export 'orders/finance_order_audit_and_reconciliation_contracts.dart';
export 'orders/finance_order_v2_contracts.dart';
export 'preferences/app_preferences_cubit.dart';
export 'quick_add/quick_add_shared_contracts.dart';
export 'rbac/orthogonal_rbac_authorizer.dart';
export 'rbac/rbac_capabilities.dart';
export 'receipt/receipt_owner_cubit.dart';
export 'scope/active_scope_cubit.dart';

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/money/decimal_money.dart';
import 'package:fortuneboot/domain_shared/capabilities/bill_type_capability.dart';
import 'package:meta/meta.dart';

/// 单据 V2 业务类型（服务端 Java Wire 类型为 `Integer type`: `1/2/3`）。
enum FinanceOrderType {
  reimbursement(1, '报销单'),
  loanOut(2, '借出债权单'),
  loanIn(3, '借入债务单');

  const FinanceOrderType(this.code, this.labelZh);
  final int code;
  final String labelZh;

  static FinanceOrderType fromWireCode(int code) {
    for (final FinanceOrderType value in FinanceOrderType.values) {
      if (value.code == code) {
        return value;
      }
    }
    throw ArgumentError.value(code, 'code', '未知单据类型（合法值 1/2/3）');
  }
}

/// 单据 V2 分录账务组件分类。
enum OrderComponentKind {
  principal('PRINCIPAL'),
  interest('INTEREST'),
  fee('FEE'),
  writeOff('WRITE_OFF');

  const OrderComponentKind(this.wireCode);
  final String wireCode;
}

/// 单据 V2 分录资金账户选择约束。
enum OrderAccountSelectionPolicy {
  /// 必选与单据同币种的资金账户。
  requiredSameCurrency,

  /// 差额核销 / 债务豁免无现金流，强制禁止选择资金账户（`accountId == null`）。
  forbidden,
}

/// 单据 V2 正交核对状态客户端只读硬锁判定器（对齐《卷 C-01 §1.1 #8》与《卷 C-02 M4 范围 2》）。
@immutable
class OrderReconciliationGuard {
  const OrderReconciliationGuard();

  static const String statusReady = 'READY';
  static const String statusReviewRequired = 'REVIEW_REQUIRED';

  /// 【工程约束 / 防误报】当 `reconciliationStatus == 'REVIEW_REQUIRED'`，
  /// 或 `reconciliationStatus == 'READY'` 但 `pendingAmount == null` 时，客户端必须强制覆写为只读硬锁，
  /// 兜底拦截一切分录新建、编辑与复制操作。
  bool isClientForceReadOnly({
    required String reconciliationStatus,
    required DecimalMoney? pendingAmount,
  }) {
    if (reconciliationStatus == statusReviewRequired) {
      return true;
    }
    if (reconciliationStatus == statusReady && pendingAmount == null) {
      return true;
    }
    return false;
  }
}

/// 单据 V2 显式动作能力 11 行富化映射表（严格 1:1 对齐《卷 C-01 §2.4》）。
@immutable
class OrderActionCapability extends Equatable {
  const OrderActionCapability({
    required this.actionCode,
    required this.applicableOrderTypes,
    required this.orderComponent,
    required this.mappedBillType,
    required this.labelZh,
    required this.accountPolicy,
    required this.categoryTreeDomain,
    required this.defaultInclude,
    required this.defaultConfirm,
    required this.isConfirmLockedTrue,
    required this.prefillsPendingAmount,
    required this.lockedWhenPendingNonPositive,
    required this.requiresSecondaryConfirmAndRemark,
  });

  final String actionCode;
  final Set<int> applicableOrderTypes;
  final OrderComponentKind orderComponent;
  final int mappedBillType;
  final String labelZh;
  final OrderAccountSelectionPolicy accountPolicy;
  final CategoryTreeDomain categoryTreeDomain;
  final bool defaultInclude;
  final bool defaultConfirm;
  final bool isConfirmLockedTrue;
  final bool prefillsPendingAmount;
  final bool lockedWhenPendingNonPositive;
  final bool requiresSecondaryConfirmAndRemark;

  bool get forbidsAccountSelection =>
      accountPolicy == OrderAccountSelectionPolicy.forbidden;

  /// 全量 11 行不可变权威映射表（含 `WRITE_OFF` 按单据类型 `1/2` 与 `3` 拆分的 2 行独立映射）。
  static const List<OrderActionCapability> allElevenRows =
      <OrderActionCapability>[
    OrderActionCapability(
      actionCode: 'ADVANCE',
      applicableOrderTypes: <int>{1},
      orderComponent: OrderComponentKind.principal,
      mappedBillType: 7,
      labelZh: '垫付支出',
      accountPolicy: OrderAccountSelectionPolicy.requiredSameCurrency,
      categoryTreeDomain: CategoryTreeDomain.expense,
      defaultInclude: false,
      defaultConfirm: true,
      isConfirmLockedTrue: false,
      prefillsPendingAmount: false,
      lockedWhenPendingNonPositive: false,
      requiresSecondaryConfirmAndRemark: false,
    ),
    OrderActionCapability(
      actionCode: 'REIMBURSE',
      applicableOrderTypes: <int>{1},
      orderComponent: OrderComponentKind.principal,
      mappedBillType: 8,
      labelZh: '报销回款',
      accountPolicy: OrderAccountSelectionPolicy.requiredSameCurrency,
      categoryTreeDomain: CategoryTreeDomain.income,
      defaultInclude: false,
      defaultConfirm: true,
      isConfirmLockedTrue: false,
      prefillsPendingAmount: true,
      lockedWhenPendingNonPositive: true,
      requiresSecondaryConfirmAndRemark: false,
    ),
    OrderActionCapability(
      actionCode: 'LOAN_OUT',
      applicableOrderTypes: <int>{2},
      orderComponent: OrderComponentKind.principal,
      mappedBillType: 9,
      labelZh: '借出本金',
      accountPolicy: OrderAccountSelectionPolicy.requiredSameCurrency,
      categoryTreeDomain: CategoryTreeDomain.expense,
      defaultInclude: false,
      defaultConfirm: true,
      isConfirmLockedTrue: false,
      prefillsPendingAmount: false,
      lockedWhenPendingNonPositive: false,
      requiresSecondaryConfirmAndRemark: false,
    ),
    OrderActionCapability(
      actionCode: 'LOAN_RECOVER',
      applicableOrderTypes: <int>{2},
      orderComponent: OrderComponentKind.principal,
      mappedBillType: 10,
      labelZh: '收回本金',
      accountPolicy: OrderAccountSelectionPolicy.requiredSameCurrency,
      categoryTreeDomain: CategoryTreeDomain.income,
      defaultInclude: false,
      defaultConfirm: true,
      isConfirmLockedTrue: false,
      prefillsPendingAmount: true,
      lockedWhenPendingNonPositive: true,
      requiresSecondaryConfirmAndRemark: false,
    ),
    OrderActionCapability(
      actionCode: 'LOAN_IN',
      applicableOrderTypes: <int>{3},
      orderComponent: OrderComponentKind.principal,
      mappedBillType: 11,
      labelZh: '借入本金',
      accountPolicy: OrderAccountSelectionPolicy.requiredSameCurrency,
      categoryTreeDomain: CategoryTreeDomain.income,
      defaultInclude: false,
      defaultConfirm: true,
      isConfirmLockedTrue: false,
      prefillsPendingAmount: false,
      lockedWhenPendingNonPositive: false,
      requiresSecondaryConfirmAndRemark: false,
    ),
    OrderActionCapability(
      actionCode: 'LOAN_REPAY',
      applicableOrderTypes: <int>{3},
      orderComponent: OrderComponentKind.principal,
      mappedBillType: 12,
      labelZh: '归还本金',
      accountPolicy: OrderAccountSelectionPolicy.requiredSameCurrency,
      categoryTreeDomain: CategoryTreeDomain.expense,
      defaultInclude: false,
      defaultConfirm: true,
      isConfirmLockedTrue: false,
      prefillsPendingAmount: true,
      lockedWhenPendingNonPositive: true,
      requiresSecondaryConfirmAndRemark: false,
    ),
    OrderActionCapability(
      actionCode: 'INTEREST_IN',
      applicableOrderTypes: <int>{2},
      orderComponent: OrderComponentKind.interest,
      mappedBillType: 2,
      labelZh: '利息收入',
      accountPolicy: OrderAccountSelectionPolicy.requiredSameCurrency,
      categoryTreeDomain: CategoryTreeDomain.income,
      defaultInclude: true,
      defaultConfirm: true,
      isConfirmLockedTrue: false,
      prefillsPendingAmount: false,
      lockedWhenPendingNonPositive: false,
      requiresSecondaryConfirmAndRemark: false,
    ),
    OrderActionCapability(
      actionCode: 'INTEREST_OUT',
      applicableOrderTypes: <int>{3},
      orderComponent: OrderComponentKind.interest,
      mappedBillType: 1,
      labelZh: '利息支出',
      accountPolicy: OrderAccountSelectionPolicy.requiredSameCurrency,
      categoryTreeDomain: CategoryTreeDomain.expense,
      defaultInclude: true,
      defaultConfirm: true,
      isConfirmLockedTrue: false,
      prefillsPendingAmount: false,
      lockedWhenPendingNonPositive: false,
      requiresSecondaryConfirmAndRemark: false,
    ),
    OrderActionCapability(
      actionCode: 'FEE',
      applicableOrderTypes: <int>{1, 2, 3},
      orderComponent: OrderComponentKind.fee,
      mappedBillType: 1,
      labelZh: '手续费用',
      accountPolicy: OrderAccountSelectionPolicy.requiredSameCurrency,
      categoryTreeDomain: CategoryTreeDomain.expense,
      defaultInclude: true,
      defaultConfirm: true,
      isConfirmLockedTrue: false,
      prefillsPendingAmount: false,
      lockedWhenPendingNonPositive: false,
      requiresSecondaryConfirmAndRemark: false,
    ),
    OrderActionCapability(
      actionCode: 'WRITE_OFF',
      applicableOrderTypes: <int>{1, 2},
      orderComponent: OrderComponentKind.writeOff,
      mappedBillType: 1,
      labelZh: '差额核销',
      accountPolicy: OrderAccountSelectionPolicy.forbidden,
      categoryTreeDomain: CategoryTreeDomain.expense,
      defaultInclude: true,
      defaultConfirm: true,
      isConfirmLockedTrue: true,
      prefillsPendingAmount: false,
      lockedWhenPendingNonPositive: false,
      requiresSecondaryConfirmAndRemark: true,
    ),
    OrderActionCapability(
      actionCode: 'WRITE_OFF',
      applicableOrderTypes: <int>{3},
      orderComponent: OrderComponentKind.writeOff,
      mappedBillType: 2,
      labelZh: '债务豁免',
      accountPolicy: OrderAccountSelectionPolicy.forbidden,
      categoryTreeDomain: CategoryTreeDomain.income,
      defaultInclude: true,
      defaultConfirm: true,
      isConfirmLockedTrue: true,
      prefillsPendingAmount: false,
      lockedWhenPendingNonPositive: false,
      requiresSecondaryConfirmAndRemark: true,
    ),
  ];

  /// 按 `(orderType, actionCode)` 精确查找对应动作富化契约。
  static OrderActionCapability? lookup({
    required int orderType,
    required String actionCode,
  }) {
    final String normalizedCode = actionCode.trim();
    for (final OrderActionCapability row in allElevenRows) {
      if (row.actionCode == normalizedCode &&
          row.applicableOrderTypes.contains(orderType)) {
        return row;
      }
    }
    return null;
  }

  /// 将服务端 `FinanceOrderDetailVo.allowedEntryActions`（Java `String[]`）富化为当前可用动作列表。
  static List<OrderActionCapability> enrichAllowedActions({
    required int orderType,
    required List<String> allowedEntryActions,
    required String reconciliationStatus,
    required DecimalMoney? pendingAmount,
  }) {
    const OrderReconciliationGuard guard = OrderReconciliationGuard();
    if (guard.isClientForceReadOnly(
      reconciliationStatus: reconciliationStatus,
      pendingAmount: pendingAmount,
    )) {
      return const <OrderActionCapability>[];
    }
    final bool isPendingNonPositive =
        pendingAmount == null || !pendingAmount.isPositive;
    final List<OrderActionCapability> enriched = <OrderActionCapability>[];
    for (final String wireCode in allowedEntryActions) {
      final OrderActionCapability? cap = lookup(
        orderType: orderType,
        actionCode: wireCode,
      );
      if (cap == null) {
        continue;
      }
      if (cap.lockedWhenPendingNonPositive && isPendingNonPositive) {
        continue;
      }
      enriched.add(cap);
    }
    return List<OrderActionCapability>.unmodifiable(enriched);
  }

  /// 单据分录“复制同款”白名单精确守卫（对齐《卷 C-02 G-M4-02》）。
  static OrderActionCapability? resolveCopyTargetStrict({
    required int orderType,
    required String sourceActionCode,
    required List<String> latestAllowedEntryActions,
    required String reconciliationStatus,
    required DecimalMoney? pendingAmount,
  }) {
    final List<OrderActionCapability> activeActions = enrichAllowedActions(
      orderType: orderType,
      allowedEntryActions: latestAllowedEntryActions,
      reconciliationStatus: reconciliationStatus,
      pendingAmount: pendingAmount,
    );
    for (final OrderActionCapability candidate in activeActions) {
      if (candidate.actionCode == sourceActionCode) {
        return candidate;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => <Object?>[
        actionCode,
        applicableOrderTypes,
        orderComponent,
        mappedBillType,
      ];
}

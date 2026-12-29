import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/capabilities/bill_type_capability.dart';
import 'package:meta/meta.dart';

/// 单据 V2 业务类型（服务端 Java Wire 类型为 `Integer type`: `1/2/3`）。
enum FinanceOrderType {
  reimbursement(1, '报销单', '报销单', 'Expense Claim', 'Expense Claim'),
  loanOut(2, '债权单', '债权单', 'Receivable Order', 'Receivable'),
  loanIn(3, '债务单', '债务单', 'Payable Order', 'Payable');

  const FinanceOrderType(
    this.code,
    this.labelZh,
    this.shortBadgeZh,
    this.labelEn,
    this.shortBadgeEn,
  );
  final int code;
  final String labelZh;
  final String shortBadgeZh;
  final String labelEn;
  final String shortBadgeEn;

  String labelForLocale(String languageCode) =>
      CompiledLocaleCatalog.t(languageCode, 'domain.order_type.$code');

  String shortBadgeForLocale(String languageCode) =>
      CompiledLocaleCatalog.t(languageCode, 'domain.order_type_short.$code');

  static FinanceOrderType fromWireCode(int code) {
    for (final FinanceOrderType value in FinanceOrderType.values) {
      if (value.code == code) {
        return value;
      }
    }
    throw ArgumentError.value(code, 'code', '未知单据类型（合法值 1/2/3）');
  }

  static FinanceOrderType? tryFromWireCode(int? code) {
    if (code == null) {
      return null;
    }
    for (final FinanceOrderType value in FinanceOrderType.values) {
      if (value.code == code) {
        return value;
      }
    }
    return null;
  }
}

/// 单据 V2 分录账务组件分类（严格对齐服务端 `FinanceOrderComponentEnum`）。
enum OrderComponentKind {
  principal('PRINCIPAL', '本金', 'Principal'),
  interest('INTEREST', '利息', 'Interest'),
  fee('FEE', '手续费', 'Fee'),
  writeOff('WRITE_OFF', '差额结清', 'Write-Off');

  const OrderComponentKind(this.wireCode, this.labelZh, this.labelEn);
  final String wireCode;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String languageCode) =>
      CompiledLocaleCatalog.t(languageCode, 'domain.order_component.$wireCode');

  static OrderComponentKind? tryFromWire(String? raw) {
    if (raw == null) {
      return null;
    }
    final String upper = raw.trim().toUpperCase();
    for (final OrderComponentKind item in values) {
      if (item.wireCode == upper) {
        return item;
      }
    }
    return null;
  }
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
    final String upper = reconciliationStatus.trim().toUpperCase();
    if (upper != statusReady) {
      return true;
    }
    if (pendingAmount == null) {
      return true;
    }
    return false;
  }
}

/// 工作台单据 `4 / 5 / 5` 显式动作胶囊富化描述项（供单据详情页渲染与禁用态灰锁提示）。
@immutable
class EnrichedOrderActionCapsuleDto extends Equatable {
  const EnrichedOrderActionCapsuleDto({
    required this.capability,
    required this.isAllowedByServerWhitelist,
    required this.isLockedByZeroPending,
    required this.isLockedByReadOnlyGuard,
    required this.disabledReasonZh,
  });

  final OrderActionCapability capability;
  final bool isAllowedByServerWhitelist;
  final bool isLockedByZeroPending;
  final bool isLockedByReadOnlyGuard;
  final String disabledReasonZh;

  String disabledReasonForLocale(String languageCode) {
    if (!languageCode.trim().toLowerCase().startsWith('en') ||
        disabledReasonZh.isEmpty) {
      return disabledReasonZh;
    }
    if (disabledReasonZh == '访客角色只读，无记账写权限') {
      return 'Read-only visitor role cannot record entries';
    }
    if (disabledReasonZh == '单据处于待核对只读保护态，请先核对确认') {
      return 'Order is locked pending review confirmation';
    }
    if (disabledReasonZh == '单据已归档关闭，不可新增单内分录') {
      return 'Archived order cannot accept new entries';
    }
    if (disabledReasonZh.startsWith('当前待结清余额为 0')) {
      return 'Pending balance is 0; principal settlement & write-off are locked';
    }
    if (disabledReasonZh == '草稿预立项阶段请先记首笔本金发生分录') {
      return 'Record the initial principal entry first while in draft';
    }
    if (disabledReasonZh.startsWith('当前单据状态不允许执行')) {
      return 'Action "${capability.labelEn}" is unavailable in current status';
    }
    return 'Read-only state';
  }

  bool get isEnabled =>
      isAllowedByServerWhitelist &&
      !isLockedByZeroPending &&
      !isLockedByReadOnlyGuard;

  @override
  List<Object?> get props => <Object?>[
        capability,
        isAllowedByServerWhitelist,
        isLockedByZeroPending,
        isLockedByReadOnlyGuard,
        disabledReasonZh,
      ];
}

/// 单据 V2 显式动作能力 11 行富化映射表（严格 1:1 对齐《卷 C-01 §2.4》与《卷 A-02 §5.1 #4~5》）。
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

  String get labelEn => switch (actionCode) {
        'ADVANCE' => 'Record Advance',
        'REIMBURSE' => 'Receive Payout',
        'LOAN_OUT' => 'Lend Principal',
        'LOAN_RECOVER' => 'Collect Repayment',
        'LOAN_IN' => 'Borrow Principal',
        'LOAN_REPAY' => 'Repay Principal',
        'INTEREST_IN' => 'Interest Income',
        'INTEREST_OUT' => 'Interest Expense',
        'FEE' => 'Service Fee',
        'WRITE_OFF' => applicableOrderTypes.contains(3)
            ? 'Debt Forgiveness'
            : 'Write-Off Balance',
        _ => actionCode,
      };

  String labelForLocale(String languageCode) {
    final String key = actionCode == 'WRITE_OFF'
        ? (applicableOrderTypes.contains(3)
            ? 'domain.order_action.WRITE_OFF_DEBT'
            : 'domain.order_action.WRITE_OFF_BALANCE')
        : 'domain.order_action.$actionCode';
    final String resolved = CompiledLocaleCatalog.t(languageCode, key);
    return resolved == key ? actionCode : resolved;
  }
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
  ///
  /// 【工程约束 / 防误报】
  /// - Type `1/2` 的 `WRITE_OFF` 走支出分类树（`mappedBillType=1`）；
  /// - Type `3` 借入债务单的 `WRITE_OFF`（债务豁免）走**收入分类树**（`mappedBillType=2`）；
  /// - 全部 `WRITE_OFF` 禁选账户（`accountId=null`）、强锁 `confirm=true`、必填原因写入 `remark`，
  ///   且与 `REIMBURSE / LOAN_RECOVER / LOAN_REPAY` 一并在 `pendingAmount <= 0` 时锁止（`lockedWhenPendingNonPositive: true`）。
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
      lockedWhenPendingNonPositive: true,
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
      lockedWhenPendingNonPositive: true,
      requiresSecondaryConfirmAndRemark: true,
    ),
  ];

  /// 极速记账台「款项性质」单行对称选择器展示的核心动作序列（报销单 2 项、债权单 3 项、债务单 3 项）。
  static List<OrderActionCapability> quickAddNatureActionsForOrderType(
    int orderType, {
    String? currentActionCode,
  }) {
    final List<String> baseCodes = switch (orderType) {
      1 => const <String>['ADVANCE', 'REIMBURSE'],
      2 => const <String>['LOAN_OUT', 'LOAN_RECOVER', 'INTEREST_IN'],
      3 => const <String>['LOAN_IN', 'LOAN_REPAY', 'INTEREST_OUT'],
      _ => const <String>[],
    };
    final List<OrderActionCapability> items = <OrderActionCapability>[];
    for (final String code in baseCodes) {
      final OrderActionCapability? cap = lookup(
        orderType: orderType,
        actionCode: code,
      );
      if (cap != null) {
        items.add(cap);
      }
    }
    if (currentActionCode != null && currentActionCode.trim().isNotEmpty) {
      final String upper = currentActionCode.trim().toUpperCase();
      if (!items.any((OrderActionCapability c) => c.actionCode == upper)) {
        final OrderActionCapability? extra = lookup(
          orderType: orderType,
          actionCode: upper,
        );
        if (extra != null) {
          items.add(extra);
        }
      }
    }
    return List<OrderActionCapability>.unmodifiable(items);
  }

  /// 各单据类型（`1 / 2 / 3`）对应的标准 `4 / 5 / 5` 动作顺序（严格对齐服务端 `FinanceOrderTypeEnum.usingEntryActions()`）。
  static List<OrderActionCapability> canonicalActionsForOrderType(
    int orderType,
  ) {
    final List<String> codes = switch (orderType) {
      1 => const <String>['ADVANCE', 'REIMBURSE', 'FEE', 'WRITE_OFF'],
      2 => const <String>[
          'LOAN_OUT',
          'LOAN_RECOVER',
          'INTEREST_IN',
          'FEE',
          'WRITE_OFF',
        ],
      3 => const <String>[
          'LOAN_IN',
          'LOAN_REPAY',
          'INTEREST_OUT',
          'FEE',
          'WRITE_OFF',
        ],
      _ => const <String>[],
    };
    final List<OrderActionCapability> result = <OrderActionCapability>[];
    for (final String code in codes) {
      final OrderActionCapability? cap = lookup(
        orderType: orderType,
        actionCode: code,
      );
      if (cap != null) {
        result.add(cap);
      }
    }
    return List<OrderActionCapability>.unmodifiable(result);
  }

  /// 按 `(orderType, actionCode)` 精确查找对应动作富化契约。
  static OrderActionCapability? lookup({
    required int orderType,
    required String actionCode,
  }) {
    final String normalizedCode = actionCode.trim().toUpperCase();
    for (final OrderActionCapability row in allElevenRows) {
      if (row.actionCode == normalizedCode &&
          row.applicableOrderTypes.contains(orderType)) {
        return row;
      }
    }
    return null;
  }

  /// 由存量单据分录 `(orderType, orderComponent, billType, accountId)` 逆向精确反查源动作码（对齐 `G-M4-02` 分录复制白名单校验）。
  ///
  /// - 当 `orderComponent` 存在（V2 标准分录）时，`14` 种 `(orderType, orderComponent, billType)` 组合 100% 唯一映射（精确区分借入单 `INTEREST_OUT` 与 `FEE`）；
  /// - 当 `orderComponent` 缺失（旧 `orderLedgerVersion == 0` 历史分录）时，仅对无歧义组合反推；若 `(orderType == 3, billType == 1, accountId != null)` 无法区分利息或手续费则返回 `null`（绝不盲猜）。
  static OrderActionCapability? reverseLookupFromEntry({
    required int orderType,
    required int billType,
    String? orderComponent,
    int? accountId,
  }) {
    final OrderComponentKind? parsedComp =
        OrderComponentKind.tryFromWire(orderComponent);
    if (parsedComp != null) {
      for (final OrderActionCapability row in allElevenRows) {
        if (row.applicableOrderTypes.contains(orderType) &&
            row.orderComponent == parsedComp &&
            row.mappedBillType == billType) {
          return row;
        }
      }
      return null;
    }

    // 旧历史分录无 orderComponent 时的确定性无歧义反推
    if (billType >= 7 && billType <= 12) {
      for (final OrderActionCapability row in allElevenRows) {
        if (row.applicableOrderTypes.contains(orderType) &&
            row.mappedBillType == billType) {
          return row;
        }
      }
      return null;
    }
    if (accountId == null) {
      final OrderActionCapability? wo = lookup(
        orderType: orderType,
        actionCode: 'WRITE_OFF',
      );
      if (wo != null && wo.mappedBillType == billType) {
        return wo;
      }
      return null;
    }
    if (orderType == 1 && billType == 1) {
      return lookup(orderType: 1, actionCode: 'FEE');
    }
    if (orderType == 2 && billType == 2) {
      return lookup(orderType: 2, actionCode: 'INTEREST_IN');
    }
    if (orderType == 2 && billType == 1) {
      return lookup(orderType: 2, actionCode: 'FEE');
    }
    return null;
  }

  /// 将服务端 `FinanceOrderDetailVo.allowedEntryActions`（Java `String[]`）富化为当前可执行动作列表。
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

  /// 为单据详情工作台生成完整的 `4 / 5 / 5` 动作胶囊栏状态（对齐《卷 C-01 §2.4》与《卷 A-02 §5.1 #4~5》）：
  /// - `status == 200 (USING) && reconciliationStatus == 'READY'` 且 `pendingAmount <= 0` 时，
  ///   本金结清与差额核销动作（`REIMBURSE / LOAN_RECOVER / LOAN_REPAY / WRITE_OFF`）呈 58 色不透明禁用灰锁止，
  ///   而利息（`INTEREST_IN / INTEREST_OUT`）与手续费（`FEE`）继续开放可记！
  static List<EnrichedOrderActionCapsuleDto> buildWorkbenchActionCapsules({
    required int orderType,
    required int orderStatus,
    required List<String> allowedEntryActions,
    required String reconciliationStatus,
    required DecimalMoney? pendingAmount,
    required bool hasBookActorWritePermission,
    String? serverReadOnlyReason,
  }) {
    const OrderReconciliationGuard guard = OrderReconciliationGuard();
    final bool forceReadOnlyByReconciliation = guard.isClientForceReadOnly(
      reconciliationStatus: reconciliationStatus,
      pendingAmount: pendingAmount,
    );
    final Set<String> normalizedAllowed = allowedEntryActions
        .map((String e) => e.trim().toUpperCase())
        .where((String e) => e.isNotEmpty)
        .toSet();
    final bool isZeroOrNegativePending =
        pendingAmount != null && !pendingAmount.isPositive;

    final List<OrderActionCapability> baseCaps =
        canonicalActionsForOrderType(orderType);
    final List<EnrichedOrderActionCapsuleDto> out =
        <EnrichedOrderActionCapsuleDto>[];

    for (final OrderActionCapability cap in baseCaps) {
      final bool inWhitelist = normalizedAllowed.contains(cap.actionCode);
      final bool lockedByZeroPending = orderStatus == 200 &&
          !forceReadOnlyByReconciliation &&
          isZeroOrNegativePending &&
          cap.lockedWhenPendingNonPositive;
      final bool lockedByReadOnly = !hasBookActorWritePermission ||
          orderStatus == 1000 ||
          forceReadOnlyByReconciliation;

      String reason = '';
      if (!hasBookActorWritePermission) {
        reason = '访客角色只读，无记账写权限';
      } else if (forceReadOnlyByReconciliation) {
        reason = (serverReadOnlyReason != null &&
                serverReadOnlyReason.trim().isNotEmpty)
            ? serverReadOnlyReason.trim()
            : '单据处于待核对只读保护态，请先核对确认';
      } else if (orderStatus == 1000) {
        reason = '单据已归档关闭，不可新增单内分录';
      } else if (lockedByZeroPending) {
        reason = '当前待结清余额为 0，本金结清与核销动作已锁止（利息与手续费仍可记）';
      } else if (!inWhitelist) {
        reason = orderStatus == 100
            ? '草稿预立项阶段请先记首笔本金发生分录'
            : '当前单据状态不允许执行「${cap.labelZh}」';
      }

      out.add(
        EnrichedOrderActionCapsuleDto(
          capability: cap,
          isAllowedByServerWhitelist: inWhitelist,
          isLockedByZeroPending: lockedByZeroPending,
          isLockedByReadOnlyGuard: lockedByReadOnly,
          disabledReasonZh: reason,
        ),
      );
    }
    return List<EnrichedOrderActionCapsuleDto>.unmodifiable(out);
  }

  /// 单据分录“复制同款”白名单精确守卫（对齐《卷 C-02 G-M4-02》：严禁静默回退 `allowedEntryActions.first`）。
  static OrderActionCapability? resolveCopyTargetStrict({
    required int orderType,
    required String sourceActionCode,
    required List<String> latestAllowedEntryActions,
    required String reconciliationStatus,
    required DecimalMoney? pendingAmount,
  }) {
    final String cleanCode = sourceActionCode.trim().toUpperCase();
    if (cleanCode.isEmpty) {
      return null;
    }
    final List<OrderActionCapability> activeActions = enrichAllowedActions(
      orderType: orderType,
      allowedEntryActions: latestAllowedEntryActions,
      reconciliationStatus: reconciliationStatus,
      pendingAmount: pendingAmount,
    );
    for (final OrderActionCapability candidate in activeActions) {
      if (candidate.actionCode == cleanCode) {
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

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:meta/meta.dart';

/// 流水关联分类树域（`1` 支出树 / `2` 收入树 / `none` 无分类）。
enum CategoryTreeDomain {
  none(null),
  expense(1),
  income(2);

  const CategoryTreeDomain(this.treeCode);
  final int? treeCode;
}

/// 流水写操作所属管线。
enum BillPipelineKind {
  /// 普通流水管线（`1/2/3/5`）。
  regularBill,

  /// 仅允许通过账户余额校准生成、仅支持删除回滚（`4`）。
  balanceAdjustOnly,

  /// 历史只读与删除（`6`）。
  readDeleteOnly,

  /// 报销与借贷单据 V2 专属分录管线（`7..12`）。
  financeOrderV2Entry,
}

/// 附加费 `extras` 携带策略（对齐《卷 C-01 §2.2》）。
enum ExtrasSupportPolicy {
  forbidden,
  expenseWithRequiredCategory,
  transferSameCurrencyDualOrCrossCurrencyOutNullCategory,
}

/// 客户端全基线统一集合与字段前置上界守卫（对齐《卷 C-01 §2.3》与 `M0-S6`）。
@immutable
class BillContractBounds {
  const BillContractBounds();

  /// 记账提交 4 类集合（分类对、标签、成员、附加费）单次上限：`100`。
  static const int maxSubmitCollectionSize = 100;

  /// 流水查询 5 类集合（`billTypes`、`categoryIds`、`tagIds`、`memberIds`、`billIds`）单批上限：`500`。
  static const int maxQueryCollectionSize = 500;

  /// 流水与余额校准标题最大字符长度：`50`。
  static const int maxTitleLength = 50;

  /// 余额校准备注最大字符长度：`512`。
  static const int maxAdjustRemarkLength = 512;

  /// `M0-S7` 幂等键 `requestId` 最大字符长度：`64`。
  static const int maxRequestIdLength = 64;

  ValidationFailure? validateSubmitCollectionSize(
    Iterable<Object?> items, {
    required String fieldName,
  }) {
    if (items.length > maxSubmitCollectionSize) {
      return ValidationFailure(
        '$fieldName 项数不能超过 $maxSubmitCollectionSize（当前 ${items.length}）',
      );
    }
    return null;
  }

  ValidationFailure? validateQueryCollectionSize(
    Iterable<Object?> items, {
    required String fieldName,
  }) {
    if (items.length > maxQueryCollectionSize) {
      return ValidationFailure(
        '$fieldName 查询集合项数不能超过 $maxQueryCollectionSize（当前 ${items.length}）',
      );
    }
    return null;
  }

  ValidationFailure? validateBalanceAdjustText({
    String? title,
    String? remark,
  }) {
    if (title != null && title.length > maxTitleLength) {
      return ValidationFailure(
        '调平标题长度不能超过 $maxTitleLength 字符（当前 ${title.length}）',
      );
    }
    if (remark != null && remark.length > maxAdjustRemarkLength) {
      return ValidationFailure(
        '调平备注长度不能超过 $maxAdjustRemarkLength 字符（当前 ${remark.length}）',
      );
    }
    return null;
  }
}

/// 十二类流水单一权威能力真值表（严格 1:1 对齐《卷 C-01 §2.2》）。
@immutable
class BillTypeCapability extends Equatable {
  const BillTypeCapability({
    required this.billType,
    required this.enumCode,
    required this.labelZh,
    required this.pipeline,
    required this.allowPublicCreate,
    required this.allowRegularEdit,
    required this.allowRegularCopy,
    required this.requiresOrderV2ForEditOrCopy,
    required this.allowNegativeAmount,
    required this.strictlyPositiveMax2Decimals,
    required this.preserveHistorical4DecimalsOnUnedited,
    required this.categoryTreeDomain,
    required this.requiresEmptyCategoryPair,
    required this.requiresDistinctTransferAccounts,
    required this.forbidsToAccount,
    required this.requiresSameCurrencyOrderAccount,
    required this.extrasPolicy,
    required this.defaultInclude,
    required this.countsInDailyOverviewWhenIncluded,
    required this.countsInFinanceProfitEndpoint,
    this.immutableBlockedBizCode,
  });

  factory BillTypeCapability.of(int billType) {
    final BillTypeCapability? found = registry[billType];
    if (found == null) {
      throw ArgumentError.value(
        billType,
        'billType',
        '不支持的账单类型',
      );
    }
    return found;
  }

  final int billType;
  final String enumCode;
  final String labelZh;

  String get labelEn => switch (billType) {
        1 => 'Expense',
        2 => 'Income',
        3 => 'Transfer',
        4 => 'Balance Adjust',
        5 => 'Investment Gain',
        6 => 'Investment Loss',
        7 => 'Claim Advance',
        8 => 'Reimbursement',
        9 => 'Loan Out',
        10 => 'Loan Repayment In',
        11 => 'Loan In',
        12 => 'Loan Repayment Out',
        13 => 'Refund',
        _ => 'Transaction',
      };

  String labelForLocale(String languageCode) => CompiledLocaleCatalog.t(
        languageCode,
        registry.containsKey(billType)
            ? 'domain.bill_type.$billType'
            : 'domain.bill_type.fallback',
      );
  final BillPipelineKind pipeline;
  final bool allowPublicCreate;
  final bool allowRegularEdit;
  final bool allowRegularCopy;
  final bool requiresOrderV2ForEditOrCopy;
  final bool allowNegativeAmount;
  final bool strictlyPositiveMax2Decimals;
  final bool preserveHistorical4DecimalsOnUnedited;
  final CategoryTreeDomain categoryTreeDomain;
  final bool requiresEmptyCategoryPair;
  final bool requiresDistinctTransferAccounts;
  final bool forbidsToAccount;
  final bool requiresSameCurrencyOrderAccount;
  final ExtrasSupportPolicy extrasPolicy;
  final bool defaultInclude;
  final bool countsInDailyOverviewWhenIncluded;
  final bool countsInFinanceProfitEndpoint;
  final int? immutableBlockedBizCode;

  /// 全量 12 类不可变权威注册表（`billType` `1..12`）。
  static const Map<int, BillTypeCapability> registry = <int, BillTypeCapability>{
    1: BillTypeCapability(
      billType: 1,
      enumCode: 'EXPENSE',
      labelZh: '普通支出',
      pipeline: BillPipelineKind.regularBill,
      allowPublicCreate: true,
      allowRegularEdit: true,
      allowRegularCopy: true,
      requiresOrderV2ForEditOrCopy: false,
      allowNegativeAmount: true,
      strictlyPositiveMax2Decimals: false,
      preserveHistorical4DecimalsOnUnedited: true,
      categoryTreeDomain: CategoryTreeDomain.expense,
      requiresEmptyCategoryPair: false,
      requiresDistinctTransferAccounts: false,
      forbidsToAccount: true,
      requiresSameCurrencyOrderAccount: false,
      extrasPolicy: ExtrasSupportPolicy.expenseWithRequiredCategory,
      defaultInclude: true,
      countsInDailyOverviewWhenIncluded: true,
      countsInFinanceProfitEndpoint: false,
    ),
    2: BillTypeCapability(
      billType: 2,
      enumCode: 'INCOME',
      labelZh: '普通收入',
      pipeline: BillPipelineKind.regularBill,
      allowPublicCreate: true,
      allowRegularEdit: true,
      allowRegularCopy: true,
      requiresOrderV2ForEditOrCopy: false,
      allowNegativeAmount: true,
      strictlyPositiveMax2Decimals: false,
      preserveHistorical4DecimalsOnUnedited: true,
      categoryTreeDomain: CategoryTreeDomain.income,
      requiresEmptyCategoryPair: false,
      requiresDistinctTransferAccounts: false,
      forbidsToAccount: true,
      requiresSameCurrencyOrderAccount: false,
      extrasPolicy: ExtrasSupportPolicy.forbidden,
      defaultInclude: true,
      countsInDailyOverviewWhenIncluded: true,
      countsInFinanceProfitEndpoint: false,
    ),
    3: BillTypeCapability(
      billType: 3,
      enumCode: 'TRANSFER',
      labelZh: '内部转账',
      pipeline: BillPipelineKind.regularBill,
      allowPublicCreate: true,
      allowRegularEdit: true,
      allowRegularCopy: true,
      requiresOrderV2ForEditOrCopy: false,
      allowNegativeAmount: true,
      strictlyPositiveMax2Decimals: false,
      preserveHistorical4DecimalsOnUnedited: true,
      categoryTreeDomain: CategoryTreeDomain.none,
      requiresEmptyCategoryPair: true,
      requiresDistinctTransferAccounts: true,
      forbidsToAccount: false,
      requiresSameCurrencyOrderAccount: false,
      extrasPolicy: ExtrasSupportPolicy
          .transferSameCurrencyDualOrCrossCurrencyOutNullCategory,
      defaultInclude: true,
      countsInDailyOverviewWhenIncluded: false,
      countsInFinanceProfitEndpoint: false,
    ),
    4: BillTypeCapability(
      billType: 4,
      enumCode: 'ADJUST',
      labelZh: '余额调整',
      pipeline: BillPipelineKind.balanceAdjustOnly,
      allowPublicCreate: false,
      allowRegularEdit: false,
      allowRegularCopy: false,
      requiresOrderV2ForEditOrCopy: false,
      allowNegativeAmount: true,
      strictlyPositiveMax2Decimals: false,
      preserveHistorical4DecimalsOnUnedited: true,
      categoryTreeDomain: CategoryTreeDomain.none,
      requiresEmptyCategoryPair: true,
      requiresDistinctTransferAccounts: false,
      forbidsToAccount: true,
      requiresSameCurrencyOrderAccount: false,
      extrasPolicy: ExtrasSupportPolicy.forbidden,
      defaultInclude: false,
      countsInDailyOverviewWhenIncluded: false,
      countsInFinanceProfitEndpoint: false,
      immutableBlockedBizCode: FortuneBizCodes.adjustBillImmutable,
    ),
    5: BillTypeCapability(
      billType: 5,
      enumCode: 'PROFIT',
      labelZh: '理财收益',
      pipeline: BillPipelineKind.regularBill,
      // 【工程约束 / 防误报】PROFIT(5) 在极速记账顶栏开放公开新建，且编辑/复制必须 1:1 保持 billType=5，绝不降级改写为普通收入 2。
      allowPublicCreate: true,
      allowRegularEdit: true,
      allowRegularCopy: true,
      requiresOrderV2ForEditOrCopy: false,
      allowNegativeAmount: true,
      strictlyPositiveMax2Decimals: false,
      preserveHistorical4DecimalsOnUnedited: true,
      categoryTreeDomain: CategoryTreeDomain.income,
      requiresEmptyCategoryPair: false,
      requiresDistinctTransferAccounts: false,
      forbidsToAccount: true,
      requiresSameCurrencyOrderAccount: false,
      extrasPolicy: ExtrasSupportPolicy.forbidden,
      defaultInclude: true,
      countsInDailyOverviewWhenIncluded: false,
      countsInFinanceProfitEndpoint: true,
    ),
    6: BillTypeCapability(
      billType: 6,
      enumCode: 'LOSS',
      labelZh: '理财亏损',
      pipeline: BillPipelineKind.readDeleteOnly,
      allowPublicCreate: false,
      allowRegularEdit: false,
      allowRegularCopy: false,
      requiresOrderV2ForEditOrCopy: false,
      allowNegativeAmount: false,
      strictlyPositiveMax2Decimals: false,
      preserveHistorical4DecimalsOnUnedited: true,
      categoryTreeDomain: CategoryTreeDomain.none,
      requiresEmptyCategoryPair: false,
      requiresDistinctTransferAccounts: false,
      forbidsToAccount: true,
      requiresSameCurrencyOrderAccount: false,
      extrasPolicy: ExtrasSupportPolicy.forbidden,
      defaultInclude: false,
      countsInDailyOverviewWhenIncluded: false,
      countsInFinanceProfitEndpoint: false,
    ),
    7: BillTypeCapability(
      billType: 7,
      enumCode: 'ADVANCE',
      labelZh: '报销垫付',
      pipeline: BillPipelineKind.financeOrderV2Entry,
      allowPublicCreate: false,
      allowRegularEdit: false,
      allowRegularCopy: false,
      requiresOrderV2ForEditOrCopy: true,
      allowNegativeAmount: false,
      strictlyPositiveMax2Decimals: true,
      preserveHistorical4DecimalsOnUnedited: false,
      categoryTreeDomain: CategoryTreeDomain.expense,
      requiresEmptyCategoryPair: false,
      requiresDistinctTransferAccounts: false,
      forbidsToAccount: true,
      requiresSameCurrencyOrderAccount: true,
      extrasPolicy: ExtrasSupportPolicy.forbidden,
      defaultInclude: false,
      countsInDailyOverviewWhenIncluded: false,
      countsInFinanceProfitEndpoint: false,
    ),
    8: BillTypeCapability(
      billType: 8,
      enumCode: 'REIMBURSE',
      labelZh: '报销回款',
      pipeline: BillPipelineKind.financeOrderV2Entry,
      allowPublicCreate: false,
      allowRegularEdit: false,
      allowRegularCopy: false,
      requiresOrderV2ForEditOrCopy: true,
      allowNegativeAmount: false,
      strictlyPositiveMax2Decimals: true,
      preserveHistorical4DecimalsOnUnedited: false,
      categoryTreeDomain: CategoryTreeDomain.income,
      requiresEmptyCategoryPair: false,
      requiresDistinctTransferAccounts: false,
      forbidsToAccount: true,
      requiresSameCurrencyOrderAccount: true,
      extrasPolicy: ExtrasSupportPolicy.forbidden,
      defaultInclude: false,
      countsInDailyOverviewWhenIncluded: false,
      countsInFinanceProfitEndpoint: false,
    ),
    9: BillTypeCapability(
      billType: 9,
      enumCode: 'LOAN_OUT',
      labelZh: '借出本金',
      pipeline: BillPipelineKind.financeOrderV2Entry,
      allowPublicCreate: false,
      allowRegularEdit: false,
      allowRegularCopy: false,
      requiresOrderV2ForEditOrCopy: true,
      allowNegativeAmount: false,
      strictlyPositiveMax2Decimals: true,
      preserveHistorical4DecimalsOnUnedited: false,
      categoryTreeDomain: CategoryTreeDomain.expense,
      requiresEmptyCategoryPair: false,
      requiresDistinctTransferAccounts: false,
      forbidsToAccount: true,
      requiresSameCurrencyOrderAccount: true,
      extrasPolicy: ExtrasSupportPolicy.forbidden,
      defaultInclude: false,
      countsInDailyOverviewWhenIncluded: false,
      countsInFinanceProfitEndpoint: false,
    ),
    10: BillTypeCapability(
      billType: 10,
      enumCode: 'LOAN_RECOVER',
      labelZh: '收回借出',
      pipeline: BillPipelineKind.financeOrderV2Entry,
      allowPublicCreate: false,
      allowRegularEdit: false,
      allowRegularCopy: false,
      requiresOrderV2ForEditOrCopy: true,
      allowNegativeAmount: false,
      strictlyPositiveMax2Decimals: true,
      preserveHistorical4DecimalsOnUnedited: false,
      categoryTreeDomain: CategoryTreeDomain.income,
      requiresEmptyCategoryPair: false,
      requiresDistinctTransferAccounts: false,
      forbidsToAccount: true,
      requiresSameCurrencyOrderAccount: true,
      extrasPolicy: ExtrasSupportPolicy.forbidden,
      defaultInclude: false,
      countsInDailyOverviewWhenIncluded: false,
      countsInFinanceProfitEndpoint: false,
    ),
    11: BillTypeCapability(
      billType: 11,
      enumCode: 'LOAN_IN',
      labelZh: '借入本金',
      pipeline: BillPipelineKind.financeOrderV2Entry,
      allowPublicCreate: false,
      allowRegularEdit: false,
      allowRegularCopy: false,
      requiresOrderV2ForEditOrCopy: true,
      allowNegativeAmount: false,
      strictlyPositiveMax2Decimals: true,
      preserveHistorical4DecimalsOnUnedited: false,
      categoryTreeDomain: CategoryTreeDomain.income,
      requiresEmptyCategoryPair: false,
      requiresDistinctTransferAccounts: false,
      forbidsToAccount: true,
      requiresSameCurrencyOrderAccount: true,
      extrasPolicy: ExtrasSupportPolicy.forbidden,
      defaultInclude: false,
      countsInDailyOverviewWhenIncluded: false,
      countsInFinanceProfitEndpoint: false,
    ),
    12: BillTypeCapability(
      billType: 12,
      enumCode: 'LOAN_REPAY',
      labelZh: '归还借入',
      pipeline: BillPipelineKind.financeOrderV2Entry,
      allowPublicCreate: false,
      allowRegularEdit: false,
      allowRegularCopy: false,
      requiresOrderV2ForEditOrCopy: true,
      allowNegativeAmount: false,
      strictlyPositiveMax2Decimals: true,
      preserveHistorical4DecimalsOnUnedited: false,
      categoryTreeDomain: CategoryTreeDomain.expense,
      requiresEmptyCategoryPair: false,
      requiresDistinctTransferAccounts: false,
      forbidsToAccount: true,
      requiresSameCurrencyOrderAccount: true,
      extrasPolicy: ExtrasSupportPolicy.forbidden,
      defaultInclude: false,
      countsInDailyOverviewWhenIncluded: false,
      countsInFinanceProfitEndpoint: false,
    ),
    13: BillTypeCapability(
      billType: 13,
      enumCode: 'REFUND',
      labelZh: '退款',
      pipeline: BillPipelineKind.regularBill,
      allowPublicCreate: false,
      allowRegularEdit: false,
      allowRegularCopy: false,
      requiresOrderV2ForEditOrCopy: false,
      allowNegativeAmount: false,
      strictlyPositiveMax2Decimals: true,
      preserveHistorical4DecimalsOnUnedited: true,
      categoryTreeDomain: CategoryTreeDomain.expense,
      requiresEmptyCategoryPair: false,
      requiresDistinctTransferAccounts: false,
      forbidsToAccount: true,
      requiresSameCurrencyOrderAccount: false,
      extrasPolicy: ExtrasSupportPolicy.forbidden,
      defaultInclude: true,
      countsInDailyOverviewWhenIncluded: true,
      countsInFinanceProfitEndpoint: false,
    ),
  };

  /// 极速记账公开新建开放的 4 类流水类型：`1` 支出、`2` 收入、`3` 转账、`5` 理财收益。
  static List<BillTypeCapability> get publicCreatableCapabilities => registry
      .values
      .where((BillTypeCapability cap) => cap.allowPublicCreate)
      .toList(growable: false);

  /// 判断特定流水记录是否允许编辑。
  bool canEditRecord({
    int? orderId,
    bool isParentOrderReadOnlyLocked = false,
  }) {
    if (requiresOrderV2ForEditOrCopy) {
      return orderId != null && !isParentOrderReadOnlyLocked;
    }
    if (!allowRegularEdit) {
      return false;
    }
    if (orderId != null && isParentOrderReadOnlyLocked) {
      return false;
    }
    return true;
  }

  /// 判断特定流水记录是否允许“复制同款”（复制时强制清空旧附件并 1:1 保持原 `billType`）。
  bool canCopyRecord({
    int? orderId,
    String? sourceActionCode,
    List<String>? latestAllowedEntryActions,
    bool isParentOrderReadOnlyLocked = false,
  }) {
    if (requiresOrderV2ForEditOrCopy || orderId != null) {
      if (orderId == null || isParentOrderReadOnlyLocked) {
        return false;
      }
      if (sourceActionCode == null ||
          sourceActionCode.isEmpty ||
          latestAllowedEntryActions == null) {
        return false;
      }
      return latestAllowedEntryActions.contains(sourceActionCode);
    }
    return allowRegularCopy;
  }

  /// 校验金额符号与小数精度契约。
  ValidationFailure? validateAmount(
    DecimalMoney amount, {
    required bool isAmountEdited,
  }) {
    if (amount.isZero) {
      return ValidationFailure('$labelZh 金额不能为 0');
    }
    if (strictlyPositiveMax2Decimals) {
      if (!amount.isPositive) {
        return ValidationFailure('$labelZh金额必须大于 0');
      }
      if (amount.scale > 2) {
        return ValidationFailure('$labelZh金额最多保留 2 位小数');
      }
      return null;
    }
    if (!allowNegativeAmount && amount.isNegative) {
      return ValidationFailure('$labelZh 不允许输入负数金额');
    }
    final int allowedMaxScale =
        (!isAmountEdited && preserveHistorical4DecimalsOnUnedited) ? 4 : 2;
    if (amount.scale > allowedMaxScale) {
      return ValidationFailure(
        '$labelZh 金额小数位不能超过 $allowedMaxScale 位（当前 ${amount.scale} 位）',
      );
    }
    return null;
  }

  @override
  List<Object?> get props => <Object?>[billType, enumCode];
}

/// 权威流水类型枚举（对齐服务端 v1.9.3 `BillTypeEnum`，新增 `refund(13)` 关联退款红字冲销）。
enum BillType {
  expense(1),
  income(2),
  transfer(3),
  adjust(4),
  financeProfit(5),
  orderLedgerPlaceholder(6),
  reimburseAdvance(7),
  reimburseSettle(8),
  loanOut(9),
  loanCollect(10),
  loanIn(11),
  loanRepay(12),
  refund(13);

  const BillType(this.code);
  final int code;

  BillTypeCapability get capability => BillTypeCapability.of(code);

  static BillType? tryFromCode(int? raw) {
    if (raw == null) return null;
    for (final BillType t in BillType.values) {
      if (t.code == raw) return t;
    }
    return null;
  }
}

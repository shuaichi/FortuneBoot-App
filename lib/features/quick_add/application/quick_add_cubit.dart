import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/components/masked_toast_overlay.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/quick_add/data/quick_add_models_and_service.dart';
import 'package:meta/meta.dart';

/// 15 键盲操数字键盘当前聚焦运算槽位（支持主金额、优惠、手续费、多分类拆分行与跨币种转入额无缝切换，含半折悬停态「主金额 / 改手续费」焦点条）。
enum QuickAddKeypadFocusSlot {
  mainAmount,
  discount,
  fee,
  splitRow,
  transferConvertedAmount,
}

/// 同会话同账本最近成功入账粘性记忆（不被未保存或已放弃的「复制同款」污染）。
@immutable
class QuickAddStickyMemory extends Equatable {
  const QuickAddStickyMemory({
    this.bookId = 0,
    this.categoryIdByBillType = const <int, int>{},
    this.categoryNameByBillType = const <int, String>{},
    this.accountIdByBillType = const <int, int>{},
    this.lastTransferTargetAccountId,
  });

  static const QuickAddStickyMemory empty = QuickAddStickyMemory();

  final int bookId;
  final Map<int, int> categoryIdByBillType;
  final Map<int, String> categoryNameByBillType;
  final Map<int, int> accountIdByBillType;
  final int? lastTransferTargetAccountId;

  QuickAddStickyMemory recordSuccess({
    required int targetBookId,
    required int billType,
    int? categoryId,
    String? categoryName,
    int? accountId,
    int? toAccountId,
  }) {
    final bool sameBook = bookId == targetBookId;
    final Map<int, int> nextCats = sameBook
        ? Map<int, int>.of(categoryIdByBillType)
        : <int, int>{};
    final Map<int, String> nextCatNames = sameBook
        ? Map<int, String>.of(categoryNameByBillType)
        : <int, String>{};
    final Map<int, int> nextAccs = sameBook
        ? Map<int, int>.of(accountIdByBillType)
        : <int, int>{};

    if (categoryId != null && categoryId > 0) {
      nextCats[billType] = categoryId;
      if (categoryName != null && categoryName.trim().isNotEmpty) {
        nextCatNames[billType] = categoryName.trim();
      }
    }
    if (accountId != null && accountId > 0) {
      nextAccs[billType] = accountId;
    }
    return QuickAddStickyMemory(
      bookId: targetBookId,
      categoryIdByBillType: Map<int, int>.unmodifiable(nextCats),
      categoryNameByBillType: Map<int, String>.unmodifiable(nextCatNames),
      accountIdByBillType: Map<int, int>.unmodifiable(nextAccs),
      lastTransferTargetAccountId:
          toAccountId ?? (sameBook ? lastTransferTargetAccountId : null),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        bookId,
        categoryIdByBillType,
        categoryNameByBillType,
        accountIdByBillType,
        lastTransferTargetAccountId,
      ];
}

/// 进入「复制同款」前拍存的纯净新建态缓冲快照（点击「放弃复制并新建」或未改动收起时 1:1 原子恢复，零草稿库污染）。
@immutable
class QuickAddPreCopyBuffer extends Equatable {
  const QuickAddPreCopyBuffer({
    required this.billType,
    required this.mainExpression,
    required this.remark,
    required this.customTitle,
    required this.hasExplicitCustomTitle,
    required this.isMultiSplitMode,
    required this.splitRows,
    required this.selectedPrimaryCategoryId,
    required this.selectedPrimaryCategoryName,
    required this.selectedAccountId,
    required this.selectedToAccountId,
    required this.selectedPayeeId,
    required this.selectedTagIds,
    required this.selectedMemberIds,
    required this.discountEnabled,
    required this.discountExpression,
    required this.discountCategoryId,
    required this.feeEnabled,
    required this.feeExpression,
    required this.feeCategoryId,
    required this.transferExtraAccountSide,
    required this.tradeTime,
  });

  final int billType;
  final String mainExpression;
  final String remark;
  final String customTitle;
  final bool hasExplicitCustomTitle;
  final bool isMultiSplitMode;
  final List<QuickAddSplitRowDraft> splitRows;
  final int? selectedPrimaryCategoryId;
  final String selectedPrimaryCategoryName;
  final int? selectedAccountId;
  final int? selectedToAccountId;
  final int? selectedPayeeId;
  final List<int> selectedTagIds;
  final List<int> selectedMemberIds;
  final bool discountEnabled;
  final String discountExpression;
  final int? discountCategoryId;
  final bool feeEnabled;
  final String feeExpression;
  final int? feeCategoryId;
  final int transferExtraAccountSide;
  final String tradeTime;

  @override
  List<Object?> get props => <Object?>[
        billType,
        mainExpression,
        remark,
        customTitle,
        hasExplicitCustomTitle,
        isMultiSplitMode,
        splitRows,
        selectedPrimaryCategoryId,
        selectedPrimaryCategoryName,
        selectedAccountId,
        selectedToAccountId,
        selectedPayeeId,
        selectedTagIds,
        selectedMemberIds,
        discountEnabled,
        discountExpression,
        discountCategoryId,
        feeEnabled,
        feeExpression,
        feeCategoryId,
        transferExtraAccountSide,
        tradeTime,
      ];
}

/// 极速记账台完整业务视图状态（对齐《卷 C-01 §8.1 UML 图 8A》与《卷 A-02 §5.1/§5.2》）。
@immutable
class QuickAddState extends Equatable {
  const QuickAddState({
    this.sessionMode = QuickAddSessionMode.cleanCreate,
    this.bookId = 0,
    this.groupId = 0,
    this.bookBaseCurrency = 'CNY',
    this.billType = 1,
    this.editingBillId,
    this.copySourceBillId,
    this.copySourceBillTitle = '',
    this.modifiedSinceCopy = false,
    this.preCopyBuffer,
    this.orderContext,
    this.orderAction,
    this.mainExpression = '',
    this.untouchedMainHistoricalAmount,
    this.isMainAmountTouched = true,
    this.isMultiSplitMode = false,
    this.splitRows = const <QuickAddSplitRowDraft>[],
    this.selectedPrimaryCategoryId,
    this.selectedPrimaryCategoryName = '',
    this.selectedAccountId,
    this.fallbackAccountName = '',
    this.fallbackAccountCurrency = '',
    this.selectedToAccountId,
    this.fallbackToAccountName = '',
    this.fallbackToAccountCurrency = '',
    this.transferConvertedAmountExpression = '',
    this.untouchedTransferConvertedAmount,
    this.isTransferConvertedAmountTouched = true,
    this.originalEditAccountId,
    this.originalEditToAccountId,
    this.selectedPayeeId,
    this.selectedTagIds = const <int>[],
    this.selectedMemberIds = const <int>[],
    this.discountEnabled = false,
    this.discountExpression = '',
    this.untouchedDiscountHistoricalAmount,
    this.isDiscountAmountTouched = true,
    this.discountCategoryId,
    this.discountRemark = '',
    this.feeEnabled = false,
    this.feeExpression = '',
    this.untouchedFeeHistoricalAmount,
    this.isFeeAmountTouched = true,
    this.feeCategoryId,
    this.feeRemark = '',
    this.transferExtraAccountSide = 1,
    this.extraExplicitItemsOverride,
    this.customTitle = '',
    this.hasExplicitCustomTitle = false,
    this.remark = '',
    this.tradeTime = '',
    this.confirm = true,
    this.include = true,
    this.existingAttachments = const <RetainedExistingAttachment>[],
    this.newAttachments = const <PickedAttachmentDescriptor>[],
    this.isLoadingAttachments = false,
    this.dictionaries = BookFilterDictionariesSnapshot.empty,
    this.accountsSnapshot = GroupQuickAddAccountsSnapshot.empty,
    this.accountsLoaded = false,
    this.isLoadingMetadata = false,
    this.fxReferenceRateToBook,
    this.keypadFocusSlot = QuickAddKeypadFocusSlot.mainAmount,
    this.focusedSplitRowIndex = 0,
    this.isSubmitting = false,
    this.inlineValidationError,
    this.stickyMemory = QuickAddStickyMemory.empty,
    this.inspectedReceiptDetailBill,
    this.isLoadingReceiptDetail = false,
    this.controllerSyncNonce = 0,
  });

  final QuickAddSessionMode sessionMode;
  final int bookId;
  final int groupId;
  final String bookBaseCurrency;

  /// `1..12` 对应 `BillTypeCapability`；公开新建顶栏严格开放 `1 / 2 / 3 / 5`。
  final int billType;
  final int? editingBillId;
  final int? copySourceBillId;
  final String copySourceBillTitle;
  final bool modifiedSinceCopy;
  final QuickAddPreCopyBuffer? preCopyBuffer;

  final FinanceOrderQuickAddContextDto? orderContext;
  final OrderActionCapability? orderAction;

  final String mainExpression;
  final DecimalMoney? untouchedMainHistoricalAmount;
  final bool isMainAmountTouched;

  final bool isMultiSplitMode;
  final List<QuickAddSplitRowDraft> splitRows;
  final int? selectedPrimaryCategoryId;
  final String selectedPrimaryCategoryName;

  final int? selectedAccountId;
  final String fallbackAccountName;
  final String fallbackAccountCurrency;

  final int? selectedToAccountId;
  final String fallbackToAccountName;
  final String fallbackToAccountCurrency;

  final String transferConvertedAmountExpression;
  final DecimalMoney? untouchedTransferConvertedAmount;
  final bool isTransferConvertedAmountTouched;
  final int? originalEditAccountId;
  final int? originalEditToAccountId;

  final int? selectedPayeeId;
  final List<int> selectedTagIds;
  final List<int> selectedMemberIds;

  final bool discountEnabled;
  final String discountExpression;
  final DecimalMoney? untouchedDiscountHistoricalAmount;
  final bool isDiscountAmountTouched;
  final int? discountCategoryId;
  final String discountRemark;

  final bool feeEnabled;
  final String feeExpression;
  final DecimalMoney? untouchedFeeHistoricalAmount;
  final bool isFeeAmountTouched;
  final int? feeCategoryId;
  final String feeRemark;

  /// 转账附加费承担侧：`1` 转出方多扣 / `2` 转入方少收（跨币种转账新建/复制/改额时强制锁定 `1`）。
  final int transferExtraAccountSide;

  /// 当从服务端载入或编程注入 `>= 3` 项精细 `extras` 时保留全量列表；常规 UI 交互由 `discount + fee` 组装。
  final List<QuickAddExtraItemDraft>? extraExplicitItemsOverride;

  final String customTitle;
  final bool hasExplicitCustomTitle;
  final String remark;
  final String tradeTime;
  final bool confirm;
  final bool include;

  final List<RetainedExistingAttachment> existingAttachments;
  final List<PickedAttachmentDescriptor> newAttachments;
  final bool isLoadingAttachments;

  final BookFilterDictionariesSnapshot dictionaries;
  final GroupQuickAddAccountsSnapshot accountsSnapshot;
  final bool accountsLoaded;
  final bool isLoadingMetadata;
  final Decimal? fxReferenceRateToBook;

  final QuickAddKeypadFocusSlot keypadFocusSlot;
  final int focusedSplitRowIndex;

  final bool isSubmitting;
  final String? inlineValidationError;
  final QuickAddStickyMemory stickyMemory;

  /// 点击唯一回执卡「查看此笔流水」命中 `confirm == false` 待确认单据分录时查询到的 `#billId` 详情快照。
  final FortuneBillDto? inspectedReceiptDetailBill;
  final bool isLoadingReceiptDetail;

  /// 仅当程序主动装填新会话（新建复位 / 载入编辑 / 载入复制 / 放弃复制 / 数字键盘按键）时递增，
  /// 驱动 `StableEditorHost` 单向同步控制器文本，绝不在用户键盘打字或 IME 组合期反向覆写选区！
  final int controllerSyncNonce;

  static const ExpressionAstEvaluator _evaluator = ExpressionAstEvaluator();

  BillTypeCapability get capability =>
      BillTypeCapability.registry[billType] ?? BillTypeCapability.of(1);

  bool get isCopyMode =>
      sessionMode == QuickAddSessionMode.copyPrefilledClean ||
      sessionMode == QuickAddSessionMode.copyPrefilledDirty;

  bool get isEditMode => sessionMode == QuickAddSessionMode.editExisting;

  bool get isOrderV2Mode =>
      capability.requiresOrderV2ForEditOrCopy || orderContext != null;

  bool get isWriteOffAction =>
      orderAction?.orderComponent == OrderComponentKind.writeOff;

  /// 当前分类树展示选项：支出向用支出树 `1`，收入与**理财收益 `PROFIT(5)`** 均用收入树 `2`，转账 `3` 无分类。
  List<FilterDictionaryOptionDto> get eligibleCategories {
    final CategoryTreeDomain domain =
        orderAction?.categoryTreeDomain ?? capability.categoryTreeDomain;
    if (domain == CategoryTreeDomain.none) {
      return const <FilterDictionaryOptionDto>[];
    }
    final CategoryTypeEnum targetType = domain == CategoryTreeDomain.income
        ? CategoryTypeEnum.income
        : CategoryTypeEnum.expense;
    return dictionaries.categories
        .where(
          (FilterDictionaryOptionDto c) =>
              c.enable && c.categoryType == targetType,
        )
        .toList(growable: false);
  }

  /// 按当前记账方向过滤启用标签列表（`canExpense / canIncome / canTransfer`）。
  List<FilterDictionaryOptionDto> get eligibleTags {
    return dictionaries.tags
        .where(
          (FilterDictionaryOptionDto t) =>
              t.supportsDirectionForBillType(billType),
        )
        .toList(growable: false);
  }

  /// 按当前记账方向过滤启用商户列表（转账无商户）。
  List<FilterDictionaryOptionDto> get eligiblePayees {
    if (billType == 3) {
      return const <FilterDictionaryOptionDto>[];
    }
    return dictionaries.payees
        .where(
          (FilterDictionaryOptionDto p) =>
              p.supportsDirectionForBillType(billType),
        )
        .toList(growable: false);
  }

  /// 当前启用成员列表。
  List<FilterDictionaryOptionDto> get eligibleMembers {
    return dictionaries.members
        .where((FilterDictionaryOptionDto m) => m.enable)
        .toList(growable: false);
  }

  List<EnabledAccountOptionDto> get eligiblePrimaryAccounts =>
      QuickAddAccountGuard.filterEligibleAccounts(
        snapshot: accountsSnapshot,
        billType: billType,
        orderContext: orderContext,
        orderAction: orderAction,
      );

  List<EnabledAccountOptionDto> get eligibleTransferTargetAccounts =>
      billType != 3
          ? const <EnabledAccountOptionDto>[]
          : QuickAddAccountGuard.filterEligibleAccounts(
              snapshot: accountsSnapshot,
              billType: 3,
              isTransferTarget: true,
            );

  AccountSlotDiagnostic get primaryAccountDiagnostic =>
      QuickAddAccountGuard.diagnoseBoundAccount(
        boundAccountId: selectedAccountId,
        fallbackAccountName: fallbackAccountName,
        fallbackCurrencyCode: fallbackAccountCurrency.isNotEmpty
            ? fallbackAccountCurrency
            : (orderContext?.currencyCode ?? bookBaseCurrency),
        snapshot: accountsSnapshot,
        accountsLoaded: accountsLoaded,
        billType: billType,
        orderContext: orderContext,
        orderAction: orderAction,
      );

  AccountSlotDiagnostic get transferTargetAccountDiagnostic => billType != 3
      ? AccountSlotDiagnostic.unbound
      : QuickAddAccountGuard.diagnoseBoundAccount(
          boundAccountId: selectedToAccountId,
          fallbackAccountName: fallbackToAccountName,
          fallbackCurrencyCode: fallbackToAccountCurrency.isNotEmpty
              ? fallbackToAccountCurrency
              : bookBaseCurrency,
          snapshot: accountsSnapshot,
          accountsLoaded: accountsLoaded,
          billType: 3,
          isTransferTarget: true,
        );

  /// 是否存在撤权/停用/移入回收站账户原位绯红硬锁，或 `WRITE_OFF` 未填必填原因，或正在单飞提交中。
  bool get isCommitHardDisabled {
    if (isSubmitting) {
      return true;
    }
    if (primaryAccountDiagnostic.isRevokedOrInvalidLocked) {
      return true;
    }
    if (billType == 3 &&
        transferTargetAccountDiagnostic.isRevokedOrInvalidLocked) {
      return true;
    }
    if (isWriteOffAction && remark.trim().isEmpty) {
      return true;
    }
    return false;
  }

  /// 当前保留的旧附件数 + 新选附件数。
  int get activeAttachmentCount {
    final int keptOld = existingAttachments
        .where((RetainedExistingAttachment a) => !a.markedForRemoval)
        .length;
    return keptOld + newAttachments.length;
  }

  /// 组装当前激活的 `extras` 草稿集合。
  List<QuickAddExtraItemDraft> get effectiveExtras {
    if (extraExplicitItemsOverride != null) {
      return extraExplicitItemsOverride!;
    }
    if (isOrderV2Mode ||
        capability.extrasPolicy == ExtrasSupportPolicy.forbidden) {
      return const <QuickAddExtraItemDraft>[];
    }
    final int? fallbackExpenseCatId = selectedPrimaryCategoryId ??
        (splitRows.isNotEmpty ? splitRows.first.categoryId : null);
    final int effectiveSide =
        (billType == 3 && !isCrossCurrencyTransferSideLocked)
            ? transferExtraAccountSide
            : 1;

    final List<QuickAddExtraItemDraft> list = <QuickAddExtraItemDraft>[];
    if (discountEnabled && discountExpression.trim().isNotEmpty) {
      list.add(
        QuickAddExtraItemDraft(
          extraType: 2,
          rawExpression: discountExpression,
          accountSide: effectiveSide,
          categoryId: billType == 3
              ? null
              : (discountCategoryId ?? fallbackExpenseCatId),
          remark: discountRemark,
          originalHistoricalAmount: untouchedDiscountHistoricalAmount,
          isAmountTouched: isDiscountAmountTouched,
        ),
      );
    }
    if (feeEnabled && feeExpression.trim().isNotEmpty) {
      list.add(
        QuickAddExtraItemDraft(
          extraType: 1,
          rawExpression: feeExpression,
          accountSide: effectiveSide,
          categoryId:
              billType == 3 ? null : (feeCategoryId ?? fallbackExpenseCatId),
          remark: feeRemark,
          originalHistoricalAmount: untouchedFeeHistoricalAmount,
          isAmountTouched: isFeeAmountTouched,
        ),
      );
    }
    return list;
  }

  bool get didChangeTransferMoneyOrAccountOnEdit {
    if (!isEditMode || billType != 3) {
      return false;
    }
    return isMainAmountTouched ||
        isTransferConvertedAmountTouched ||
        selectedAccountId != originalEditAccountId ||
        selectedToAccountId != originalEditToAccountId;
  }

  /// 跨币种转账在新建、复制或编辑改额/改账户时强制锁定 `accountSide = 1`（转出方多扣）。
  bool get isCrossCurrencyTransferSideLocked {
    if (billType != 3) {
      return true;
    }
    final String fromCurr = primaryAccountDiagnostic.currencyCode.isNotEmpty
        ? primaryAccountDiagnostic.currencyCode
        : bookBaseCurrency;
    final String toCurr =
        transferTargetAccountDiagnostic.currencyCode.isNotEmpty
            ? transferTargetAccountDiagnostic.currencyCode
            : fromCurr;
    if (fromCurr.toUpperCase() == toCurr.toUpperCase()) {
      return false;
    }
    if (!isEditMode) {
      return true;
    }
    return didChangeTransferMoneyOrAccountOnEdit;
  }

  /// 实时计算四模式 `toFixed(2)` 完整等式与双行外币参考汇率摘要。
  QuickAddEquationSummary get liveEquationSummary {
    final String acctCurr = (primaryAccountDiagnostic.currencyCode.isNotEmpty
            ? primaryAccountDiagnostic.currencyCode
            : (orderContext?.currencyCode ?? bookBaseCurrency))
        .trim()
        .toUpperCase();
    final String baseCurr = bookBaseCurrency.trim().toUpperCase();
    final String toCurr =
        (transferTargetAccountDiagnostic.currencyCode.isNotEmpty
                ? transferTargetAccountDiagnostic.currencyCode
                : acctCurr)
            .trim()
            .toUpperCase();

    DecimalMoney gross = DecimalMoney.zero;
    if (!capability.requiresEmptyCategoryPair && isMultiSplitMode) {
      for (final QuickAddSplitRowDraft row in splitRows) {
        final DecimalMoney? m = row.tryEvaluateMoney(_evaluator);
        if (m != null) {
          gross = gross + m;
        }
      }
    } else {
      if (isEditMode &&
          !isMainAmountTouched &&
          untouchedMainHistoricalAmount != null) {
        gross = untouchedMainHistoricalAmount!;
      } else {
        gross = _evaluator.evaluate(mainExpression).roundedMoney ??
            DecimalMoney.zero;
      }
    }

    DecimalMoney fromFee = DecimalMoney.zero;
    DecimalMoney fromDisc = DecimalMoney.zero;
    DecimalMoney toFee = DecimalMoney.zero;
    DecimalMoney toDisc = DecimalMoney.zero;
    for (final QuickAddExtraItemDraft ex in effectiveExtras) {
      final DecimalMoney m = ex.tryEvaluateMoney(_evaluator) ?? DecimalMoney.zero;
      if (!m.isPositive) {
        continue;
      }
      if (billType == 3 && ex.accountSide == 2 && !isCrossCurrencyTransferSideLocked) {
        if (ex.isFee) {
          toFee = toFee + m;
        } else {
          toDisc = toDisc + m;
        }
      } else {
        if (ex.isFee) {
          fromFee = fromFee + m;
        } else {
          fromDisc = fromDisc + m;
        }
      }
    }

    final DecimalMoney primaryNet = gross + fromFee - fromDisc;
    DecimalMoney? transferTargetNet;
    if (billType == 3) {
      DecimalMoney targetBase = gross;
      if (acctCurr != toCurr) {
        if (isEditMode &&
            !isTransferConvertedAmountTouched &&
            untouchedTransferConvertedAmount != null) {
          targetBase = untouchedTransferConvertedAmount!;
        } else if (transferConvertedAmountExpression.trim().isNotEmpty) {
          targetBase = _evaluator
                  .evaluate(transferConvertedAmountExpression)
                  .roundedMoney ??
              gross;
        }
      }
      transferTargetNet = targetBase - toFee + toDisc;
    }

    final bool crossAccount = !isWriteOffAction &&
        acctCurr.isNotEmpty &&
        baseCurr.isNotEmpty &&
        acctCurr != baseCurr;
    DecimalMoney? bookBaseEst;
    if (crossAccount && fxReferenceRateToBook != null) {
      bookBaseEst = primaryNet
          .multiply(fxReferenceRateToBook!)
          .roundHalfUp();
    }

    return QuickAddEquationSummary(
      billType: billType,
      accountCurrency: acctCurr.isEmpty ? 'CNY' : acctCurr,
      bookBaseCurrency: baseCurr.isEmpty ? 'CNY' : baseCurr,
      grossAmount: gross,
      discountTotal: fromDisc + toDisc,
      feeTotal: fromFee + toFee,
      primaryAccountNetSettlement: primaryNet,
      transferTargetNetSettlement: transferTargetNet,
      isCrossCurrencyAccount: crossAccount,
      isCrossCurrencyTransfer: billType == 3 && acctCurr != toCurr,
      fxReferenceRateToBook: fxReferenceRateToBook,
      estimatedBookBaseNetAmount: bookBaseEst,
    );
  }

  /// 当前 15 键盲操数字键盘正在驱动的算式原文与求值预览。
  (String, String) get activeKeypadEchoPair {
    final String expr = switch (keypadFocusSlot) {
      QuickAddKeypadFocusSlot.mainAmount => mainExpression,
      QuickAddKeypadFocusSlot.discount => discountExpression,
      QuickAddKeypadFocusSlot.fee => feeExpression,
      QuickAddKeypadFocusSlot.transferConvertedAmount =>
        transferConvertedAmountExpression,
      QuickAddKeypadFocusSlot.splitRow =>
        (focusedSplitRowIndex >= 0 && focusedSplitRowIndex < splitRows.length)
            ? splitRows[focusedSplitRowIndex].rawExpression
            : mainExpression,
    };
    final ExpressionEvalResult res = _evaluator.evaluate(expr);
    return (expr, res.fixed2OrNull ?? '0.00');
  }

  static const Object _unset = Object();

  QuickAddState copyWith({
    QuickAddSessionMode? sessionMode,
    int? bookId,
    int? groupId,
    String? bookBaseCurrency,
    int? billType,
    Object? editingBillId = _unset,
    Object? copySourceBillId = _unset,
    String? copySourceBillTitle,
    bool? modifiedSinceCopy,
    Object? preCopyBuffer = _unset,
    Object? orderContext = _unset,
    Object? orderAction = _unset,
    String? mainExpression,
    Object? untouchedMainHistoricalAmount = _unset,
    bool? isMainAmountTouched,
    bool? isMultiSplitMode,
    List<QuickAddSplitRowDraft>? splitRows,
    Object? selectedPrimaryCategoryId = _unset,
    String? selectedPrimaryCategoryName,
    Object? selectedAccountId = _unset,
    String? fallbackAccountName,
    String? fallbackAccountCurrency,
    Object? selectedToAccountId = _unset,
    String? fallbackToAccountName,
    String? fallbackToAccountCurrency,
    String? transferConvertedAmountExpression,
    Object? untouchedTransferConvertedAmount = _unset,
    bool? isTransferConvertedAmountTouched,
    Object? originalEditAccountId = _unset,
    Object? originalEditToAccountId = _unset,
    Object? selectedPayeeId = _unset,
    List<int>? selectedTagIds,
    List<int>? selectedMemberIds,
    bool? discountEnabled,
    String? discountExpression,
    Object? untouchedDiscountHistoricalAmount = _unset,
    bool? isDiscountAmountTouched,
    Object? discountCategoryId = _unset,
    String? discountRemark,
    bool? feeEnabled,
    String? feeExpression,
    Object? untouchedFeeHistoricalAmount = _unset,
    bool? isFeeAmountTouched,
    Object? feeCategoryId = _unset,
    String? feeRemark,
    int? transferExtraAccountSide,
    Object? extraExplicitItemsOverride = _unset,
    String? customTitle,
    bool? hasExplicitCustomTitle,
    String? remark,
    String? tradeTime,
    bool? confirm,
    bool? include,
    List<RetainedExistingAttachment>? existingAttachments,
    List<PickedAttachmentDescriptor>? newAttachments,
    bool? isLoadingAttachments,
    BookFilterDictionariesSnapshot? dictionaries,
    GroupQuickAddAccountsSnapshot? accountsSnapshot,
    bool? accountsLoaded,
    bool? isLoadingMetadata,
    Object? fxReferenceRateToBook = _unset,
    QuickAddKeypadFocusSlot? keypadFocusSlot,
    int? focusedSplitRowIndex,
    bool? isSubmitting,
    Object? inlineValidationError = _unset,
    QuickAddStickyMemory? stickyMemory,
    Object? inspectedReceiptDetailBill = _unset,
    bool? isLoadingReceiptDetail,
    int? controllerSyncNonce,
  }) {
    return QuickAddState(
      sessionMode: sessionMode ?? this.sessionMode,
      bookId: bookId ?? this.bookId,
      groupId: groupId ?? this.groupId,
      bookBaseCurrency: bookBaseCurrency ?? this.bookBaseCurrency,
      billType: billType ?? this.billType,
      editingBillId: identical(editingBillId, _unset)
          ? this.editingBillId
          : editingBillId as int?,
      copySourceBillId: identical(copySourceBillId, _unset)
          ? this.copySourceBillId
          : copySourceBillId as int?,
      copySourceBillTitle: copySourceBillTitle ?? this.copySourceBillTitle,
      modifiedSinceCopy: modifiedSinceCopy ?? this.modifiedSinceCopy,
      preCopyBuffer: identical(preCopyBuffer, _unset)
          ? this.preCopyBuffer
          : preCopyBuffer as QuickAddPreCopyBuffer?,
      orderContext: identical(orderContext, _unset)
          ? this.orderContext
          : orderContext as FinanceOrderQuickAddContextDto?,
      orderAction: identical(orderAction, _unset)
          ? this.orderAction
          : orderAction as OrderActionCapability?,
      mainExpression: mainExpression ?? this.mainExpression,
      untouchedMainHistoricalAmount:
          identical(untouchedMainHistoricalAmount, _unset)
              ? this.untouchedMainHistoricalAmount
              : untouchedMainHistoricalAmount as DecimalMoney?,
      isMainAmountTouched: isMainAmountTouched ?? this.isMainAmountTouched,
      isMultiSplitMode: isMultiSplitMode ?? this.isMultiSplitMode,
      splitRows: splitRows ?? this.splitRows,
      selectedPrimaryCategoryId: identical(selectedPrimaryCategoryId, _unset)
          ? this.selectedPrimaryCategoryId
          : selectedPrimaryCategoryId as int?,
      selectedPrimaryCategoryName:
          selectedPrimaryCategoryName ?? this.selectedPrimaryCategoryName,
      selectedAccountId: identical(selectedAccountId, _unset)
          ? this.selectedAccountId
          : selectedAccountId as int?,
      fallbackAccountName: fallbackAccountName ?? this.fallbackAccountName,
      fallbackAccountCurrency:
          fallbackAccountCurrency ?? this.fallbackAccountCurrency,
      selectedToAccountId: identical(selectedToAccountId, _unset)
          ? this.selectedToAccountId
          : selectedToAccountId as int?,
      fallbackToAccountName:
          fallbackToAccountName ?? this.fallbackToAccountName,
      fallbackToAccountCurrency:
          fallbackToAccountCurrency ?? this.fallbackToAccountCurrency,
      transferConvertedAmountExpression: transferConvertedAmountExpression ??
          this.transferConvertedAmountExpression,
      untouchedTransferConvertedAmount:
          identical(untouchedTransferConvertedAmount, _unset)
              ? this.untouchedTransferConvertedAmount
              : untouchedTransferConvertedAmount as DecimalMoney?,
      isTransferConvertedAmountTouched: isTransferConvertedAmountTouched ??
          this.isTransferConvertedAmountTouched,
      originalEditAccountId: identical(originalEditAccountId, _unset)
          ? this.originalEditAccountId
          : originalEditAccountId as int?,
      originalEditToAccountId: identical(originalEditToAccountId, _unset)
          ? this.originalEditToAccountId
          : originalEditToAccountId as int?,
      selectedPayeeId: identical(selectedPayeeId, _unset)
          ? this.selectedPayeeId
          : selectedPayeeId as int?,
      selectedTagIds: selectedTagIds ?? this.selectedTagIds,
      selectedMemberIds: selectedMemberIds ?? this.selectedMemberIds,
      discountEnabled: discountEnabled ?? this.discountEnabled,
      discountExpression: discountExpression ?? this.discountExpression,
      untouchedDiscountHistoricalAmount:
          identical(untouchedDiscountHistoricalAmount, _unset)
              ? this.untouchedDiscountHistoricalAmount
              : untouchedDiscountHistoricalAmount as DecimalMoney?,
      isDiscountAmountTouched:
          isDiscountAmountTouched ?? this.isDiscountAmountTouched,
      discountCategoryId: identical(discountCategoryId, _unset)
          ? this.discountCategoryId
          : discountCategoryId as int?,
      discountRemark: discountRemark ?? this.discountRemark,
      feeEnabled: feeEnabled ?? this.feeEnabled,
      feeExpression: feeExpression ?? this.feeExpression,
      untouchedFeeHistoricalAmount:
          identical(untouchedFeeHistoricalAmount, _unset)
              ? this.untouchedFeeHistoricalAmount
              : untouchedFeeHistoricalAmount as DecimalMoney?,
      isFeeAmountTouched: isFeeAmountTouched ?? this.isFeeAmountTouched,
      feeCategoryId: identical(feeCategoryId, _unset)
          ? this.feeCategoryId
          : feeCategoryId as int?,
      feeRemark: feeRemark ?? this.feeRemark,
      transferExtraAccountSide:
          transferExtraAccountSide ?? this.transferExtraAccountSide,
      extraExplicitItemsOverride: identical(extraExplicitItemsOverride, _unset)
          ? this.extraExplicitItemsOverride
          : extraExplicitItemsOverride as List<QuickAddExtraItemDraft>?,
      customTitle: customTitle ?? this.customTitle,
      hasExplicitCustomTitle:
          hasExplicitCustomTitle ?? this.hasExplicitCustomTitle,
      remark: remark ?? this.remark,
      tradeTime: tradeTime ?? this.tradeTime,
      confirm: confirm ?? this.confirm,
      include: include ?? this.include,
      existingAttachments: existingAttachments ?? this.existingAttachments,
      newAttachments: newAttachments ?? this.newAttachments,
      isLoadingAttachments: isLoadingAttachments ?? this.isLoadingAttachments,
      dictionaries: dictionaries ?? this.dictionaries,
      accountsSnapshot: accountsSnapshot ?? this.accountsSnapshot,
      accountsLoaded: accountsLoaded ?? this.accountsLoaded,
      isLoadingMetadata: isLoadingMetadata ?? this.isLoadingMetadata,
      fxReferenceRateToBook: identical(fxReferenceRateToBook, _unset)
          ? this.fxReferenceRateToBook
          : fxReferenceRateToBook as Decimal?,
      keypadFocusSlot: keypadFocusSlot ?? this.keypadFocusSlot,
      focusedSplitRowIndex: focusedSplitRowIndex ?? this.focusedSplitRowIndex,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      inlineValidationError: identical(inlineValidationError, _unset)
          ? this.inlineValidationError
          : inlineValidationError as String?,
      stickyMemory: stickyMemory ?? this.stickyMemory,
      inspectedReceiptDetailBill: identical(inspectedReceiptDetailBill, _unset)
          ? this.inspectedReceiptDetailBill
          : inspectedReceiptDetailBill as FortuneBillDto?,
      isLoadingReceiptDetail:
          isLoadingReceiptDetail ?? this.isLoadingReceiptDetail,
      controllerSyncNonce: controllerSyncNonce ?? this.controllerSyncNonce,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        sessionMode,
        bookId,
        groupId,
        bookBaseCurrency,
        billType,
        editingBillId,
        copySourceBillId,
        copySourceBillTitle,
        modifiedSinceCopy,
        preCopyBuffer,
        orderContext,
        orderAction,
        mainExpression,
        untouchedMainHistoricalAmount,
        isMainAmountTouched,
        isMultiSplitMode,
        splitRows,
        selectedPrimaryCategoryId,
        selectedPrimaryCategoryName,
        selectedAccountId,
        fallbackAccountName,
        fallbackAccountCurrency,
        selectedToAccountId,
        fallbackToAccountName,
        fallbackToAccountCurrency,
        transferConvertedAmountExpression,
        untouchedTransferConvertedAmount,
        isTransferConvertedAmountTouched,
        originalEditAccountId,
        originalEditToAccountId,
        selectedPayeeId,
        selectedTagIds,
        selectedMemberIds,
        discountEnabled,
        discountExpression,
        untouchedDiscountHistoricalAmount,
        isDiscountAmountTouched,
        discountCategoryId,
        discountRemark,
        feeEnabled,
        feeExpression,
        untouchedFeeHistoricalAmount,
        isFeeAmountTouched,
        feeCategoryId,
        feeRemark,
        transferExtraAccountSide,
        extraExplicitItemsOverride,
        customTitle,
        hasExplicitCustomTitle,
        remark,
        tradeTime,
        confirm,
        include,
        existingAttachments,
        newAttachments,
        isLoadingAttachments,
        dictionaries,
        accountsSnapshot,
        accountsLoaded,
        isLoadingMetadata,
        fxReferenceRateToBook,
        keypadFocusSlot,
        focusedSplitRowIndex,
        isSubmitting,
        inlineValidationError,
        stickyMemory,
        inspectedReceiptDetailBill,
        isLoadingReceiptDetail,
        controllerSyncNonce,
      ];
}

/// `L2` 极速记账台核心状态机（承载于根级常驻 `StableEditorHost`，闭合门禁 `G-M3-02`）。
class QuickAddCubit extends Cubit<QuickAddState> {
  QuickAddCubit({
    required this.apiService,
    required this.activeScopeCubit,
    required this.dictionariesLookupPort,
    required this.accountsLookupPort,
    this.fxRateLookupPort,
    this.filePickerPort,
    this.preferencesDriver,
    this.receiptOwnerCubit,
    this.coordinationCubit,
    this.toastController,
    this.utcNowProvider,
  }) : super(
          QuickAddState(
            bookId: activeScopeCubit.state.snapshot.bookId ?? 0,
            groupId: activeScopeCubit.state.snapshot.groupId ?? 0,
            bookBaseCurrency: activeScopeCubit.state.snapshot.baseCurrency,
            tradeTime: ServerClockFormatter.formatNowInServerTimezone(
              serverTimezone: activeScopeCubit.state.snapshot.serverTimezone,
              utcInstantOverride: utcNowProvider?.call(),
            ),
          ),
        ) {
    _scopeSubscription = activeScopeCubit.stream.listen(_onActiveScopeChanged);
    final RequestScopeSnapshot snap = activeScopeCubit.state.snapshot;
    if (snap.hasAuthenticatedSession && (snap.bookId ?? 0) > 0) {
      unawaited(refreshBookAndGroupMetadata());
    }
  }

  final QuickAddApiService apiService;
  final ActiveScopeCubit activeScopeCubit;
  final BookFilterDictionariesLookupPort dictionariesLookupPort;
  final GroupQuickAddAccountsLookupPort accountsLookupPort;
  final FxReferenceRateLookupPort? fxRateLookupPort;
  final FilePickerPort? filePickerPort;
  final LegacyPreferencesDriver? preferencesDriver;
  final ReceiptOwnerCubit? receiptOwnerCubit;
  final BillStreamCoordinationCubit? coordinationCubit;
  final MaskedToastController? toastController;
  final DateTime Function()? utcNowProvider;

  static const QuickAddCommandBuilder _commandBuilder =
      QuickAddCommandBuilder();
  static const BillAttachmentValidator _attachmentValidator =
      BillAttachmentValidator();

  final AsyncMutex _submitMutex = AsyncMutex();
  StreamSubscription<ActiveScopeState>? _scopeSubscription;
  int _splitRowSeed = 1;

  void _onActiveScopeChanged(ActiveScopeState nextScope) {
    final RequestScopeSnapshot snap = nextScope.snapshot;
    receiptOwnerCubit?.clearOnScopeChanged(snap);
    final int nextBookId = snap.bookId ?? 0;
    final int nextGroupId = snap.groupId ?? 0;
    if (nextBookId != state.bookId || nextGroupId != state.groupId) {
      final QuickAddStickyMemory keptSticky =
          state.stickyMemory.bookId == nextBookId
              ? state.stickyMemory
              : QuickAddStickyMemory.empty;
      emit(
        QuickAddState(
          bookId: nextBookId,
          groupId: nextGroupId,
          bookBaseCurrency: snap.baseCurrency,
          stickyMemory: keptSticky,
          tradeTime: _nowTradeTime(),
          controllerSyncNonce: state.controllerSyncNonce + 1,
        ),
      );
      if (snap.hasAuthenticatedSession && nextBookId > 0) {
        unawaited(refreshBookAndGroupMetadata());
      }
    }
  }

  String _nowTradeTime() {
    return ServerClockFormatter.formatNowInServerTimezone(
      serverTimezone: activeScopeCubit.state.snapshot.serverTimezone,
      utcInstantOverride: utcNowProvider?.call(),
    );
  }

  Future<bool> _readCopyUsesCurrentTimePreference() async {
    final LegacyPreferencesDriver? driver = preferencesDriver;
    if (driver == null) {
      return true;
    }
    final bool? direct = await driver.readBool(
      LegacyStorageKeys.v3BillingCopyUsesCurrentTime,
    );
    if (direct != null) {
      return direct;
    }
    final String? str = await driver.readString(
      LegacyStorageKeys.v3BillingCopyUsesCurrentTime,
    );
    if (str == 'false') {
      return false;
    }
    return true;
  }

  /// 预热/刷新当前账本四类字典与同分组账户快照（含指定存量 `inspectAccountIds` 的撤权/停用/回收站原位诊断）。
  Future<void> refreshBookAndGroupMetadata({
    Set<int> inspectAccountIds = const <int>{},
  }) async {
    final ActiveScopeState scopeState = activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    final int targetBookId = snap.bookId ?? state.bookId;
    final int targetGroupId = snap.groupId ?? state.groupId;
    if (!snap.hasAuthenticatedSession || targetBookId <= 0) {
      return;
    }
    final int expectedEpoch = snap.sessionEpoch;
    final int expectedRev = snap.scopeRevision;

    emit(
      state.copyWith(
        bookId: targetBookId,
        groupId: targetGroupId,
        bookBaseCurrency: snap.baseCurrency,
        isLoadingMetadata: true,
      ),
    );

    BookFilterDictionariesSnapshot loadedDicts = state.dictionaries;
    GroupQuickAddAccountsSnapshot loadedAccs = state.accountsSnapshot;
    bool didLoadAccs = state.accountsLoaded;

    try {
      loadedDicts = await dictionariesLookupPort.fetchBookFilterDictionaries(
        bookId: targetBookId,
        authorizer: scopeState.authorizer,
        targetGroupRole: scopeState.groupRole,
      );
    } on Object {
      // 保留既有字典缓存优雅降级
    }

    if (targetGroupId > 0) {
      try {
        loadedAccs = await accountsLookupPort.fetchQuickAddAccountsSnapshot(
          groupId: targetGroupId,
          authorizer: scopeState.authorizer,
          targetGroupRole: scopeState.groupRole,
          inspectAccountIds: inspectAccountIds,
        );
        didLoadAccs = true;
      } on Object {
        // 保留既有账户缓存
      }
    }

    if (!isClosed &&
        activeScopeCubit.isCurrentScopeGeneration(
          expectedEpoch: expectedEpoch,
          expectedRevision: expectedRev,
        )) {
      QuickAddState updated = state.copyWith(
        dictionaries: loadedDicts,
        accountsSnapshot: loadedAccs,
        accountsLoaded: didLoadAccs,
        isLoadingMetadata: false,
      );

      // 仅在纯净新建态且尚未手动选定分类/账户时自动补齐粘性默认值或首个合规项；
      // 编辑态与复制态严禁静默改写原绑定账户（确保撤权账户 100% 原位绯红保留！）。
      if (updated.sessionMode == QuickAddSessionMode.cleanCreate) {
        updated = _applyDefaultSelectionsForCleanCreate(updated);
      }
      emit(updated);
      await _refreshFxRateIfNeeded();
    }
  }

  QuickAddState _applyDefaultSelectionsForCleanCreate(QuickAddState target) {
    int? nextCatId = target.selectedPrimaryCategoryId;
    String nextCatName = target.selectedPrimaryCategoryName;
    if (!target.capability.requiresEmptyCategoryPair &&
        (nextCatId == null || nextCatId <= 0)) {
      final int? stickyCat =
          target.stickyMemory.categoryIdByBillType[target.billType];
      final List<FilterDictionaryOptionDto> cats = target.eligibleCategories;
      FilterDictionaryOptionDto? picked;
      if (stickyCat != null) {
        for (final FilterDictionaryOptionDto c in cats) {
          if (c.id == stickyCat) {
            picked = c;
            break;
          }
        }
      }
      picked ??= cats.firstWhere(
        (FilterDictionaryOptionDto c) => c.isLeaf,
        orElse: () => cats.isNotEmpty
            ? cats.first
            : const FilterDictionaryOptionDto(id: 0, name: ''),
      );
      if (picked.id > 0) {
        nextCatId = picked.id;
        nextCatName = picked.name;
      }
    }

    int? nextAccId = target.selectedAccountId;
    if (!target.isWriteOffAction && (nextAccId == null || nextAccId <= 0)) {
      final int? stickyAcc =
          target.stickyMemory.accountIdByBillType[target.billType];
      final List<EnabledAccountOptionDto> accs = target.eligiblePrimaryAccounts;
      EnabledAccountOptionDto? pickedAcc;
      if (stickyAcc != null) {
        for (final EnabledAccountOptionDto a in accs) {
          if (a.accountId == stickyAcc) {
            pickedAcc = a;
            break;
          }
        }
      }
      if (pickedAcc == null && accs.isNotEmpty) {
        pickedAcc = accs.first;
      }
      if (pickedAcc != null) {
        nextAccId = pickedAcc.accountId;
      }
    }

    int? nextToAccId = target.selectedToAccountId;
    if (target.billType == 3 && (nextToAccId == null || nextToAccId <= 0)) {
      final List<EnabledAccountOptionDto> toAccs =
          target.eligibleTransferTargetAccounts;
      for (final EnabledAccountOptionDto a in toAccs) {
        if (a.accountId != nextAccId) {
          nextToAccId = a.accountId;
          break;
        }
      }
    }

    return target.copyWith(
      selectedPrimaryCategoryId: nextCatId,
      selectedPrimaryCategoryName: nextCatName,
      selectedAccountId: nextAccId,
      selectedToAccountId: target.billType == 3 ? nextToAccId : null,
    );
  }

  Future<void> _refreshFxRateIfNeeded() async {
    final FxReferenceRateLookupPort? port = fxRateLookupPort;
    if (port == null || state.isWriteOffAction) {
      return;
    }
    final String acctCurr =
        state.primaryAccountDiagnostic.currencyCode.trim().toUpperCase();
    final String baseCurr = state.bookBaseCurrency.trim().toUpperCase();
    if (acctCurr.isEmpty || baseCurr.isEmpty || acctCurr == baseCurr) {
      if (state.fxReferenceRateToBook != null) {
        emit(state.copyWith(fxReferenceRateToBook: null));
      }
      return;
    }
    final Decimal? rate = await port.lookupReferenceRate(
      fromCurrency: acctCurr,
      toCurrency: baseCurr,
    );
    if (!isClosed) {
      emit(state.copyWith(fxReferenceRateToBook: rate));
    }
  }

  /// 处理来自协调总线的跨模块启动意图（`createNew / editExisting / copySameStyle`）。
  Future<bool> handleLaunchIntent(QuickAddLaunchIntent intent) async {
    switch (intent.kind) {
      case QuickAddLaunchKind.createNew:
        return await enterCleanCreate(
          billType: intent.initialBillType,
          orderContext: intent.orderContext,
          orderActionCode: intent.sourceActionCode,
        );
      case QuickAddLaunchKind.editExisting:
        if (intent.sourceBill == null) {
          _emitBlockedToast('缺少待编辑的源流水记录');
          return false;
        }
        return await enterEditExisting(
          intent.sourceBill!,
          orderContext: intent.orderContext,
          sourceActionCode: intent.sourceActionCode,
        );
      case QuickAddLaunchKind.copySameStyle:
        if (intent.sourceBill == null) {
          _emitBlockedToast('缺少待复制的源流水记录');
          return false;
        }
        return await enterCopySameStyle(
          intent.sourceBill!,
          orderContext: intent.orderContext,
          sourceActionCode: intent.sourceActionCode,
        );
    }
  }

  /// 切换或重置为纯净新建态（公开新建严格仅允许 `1 / 2 / 3 / 5`，`4 / 6 / 7..12` 无单据时前置 `0` 发包硬阻断）。
  Future<bool> enterCleanCreate({
    int billType = 1,
    FinanceOrderQuickAddContextDto? orderContext,
    String? orderActionCode,
  }) async {
    OrderActionCapability? resolvedOrderAction;
    int effectiveBillType = billType;
    if (orderContext != null && orderActionCode != null) {
      resolvedOrderAction = OrderActionCapability.lookup(
        orderType: orderContext.orderType,
        actionCode: orderActionCode,
      );
      if (resolvedOrderAction != null) {
        effectiveBillType = resolvedOrderAction.mappedBillType;
      }
    }

    final ValidationFailure? launchErr =
        QuickAddCommandBuilder.validateLaunchIntent(
      kind: QuickAddLaunchKind.createNew,
      billType: effectiveBillType,
      orderContext: orderContext,
      sourceActionCode: orderActionCode,
    );
    if (launchErr != null) {
      _emitBlockedToast(launchErr.message);
      return false;
    }

    final BillTypeCapability cap = BillTypeCapability.of(effectiveBillType);
    final bool defaultConfirm = resolvedOrderAction?.defaultConfirm ?? true;
    final bool defaultInclude =
        resolvedOrderAction?.defaultInclude ?? cap.defaultInclude;
    String prefilledExpr = '';
    if (resolvedOrderAction != null &&
        resolvedOrderAction.prefillsPendingAmount &&
        orderContext?.pendingAmount != null &&
        orderContext!.pendingAmount!.isPositive) {
      prefilledExpr = orderContext.pendingAmount!.toWireFixed2();
    }

    QuickAddState fresh = QuickAddState(
      bookId: orderContext?.bookId ??
          activeScopeCubit.state.snapshot.bookId ??
          state.bookId,
      groupId: activeScopeCubit.state.snapshot.groupId ?? state.groupId,
      bookBaseCurrency: activeScopeCubit.state.snapshot.baseCurrency,
      billType: effectiveBillType,
      orderContext: orderContext,
      orderAction: resolvedOrderAction,
      mainExpression: prefilledExpr,

      tradeTime: _nowTradeTime(),
      confirm: (resolvedOrderAction?.isConfirmLockedTrue ?? false) || defaultConfirm,
      include: defaultInclude,
      dictionaries: state.dictionaries,
      accountsSnapshot: state.accountsSnapshot,
      accountsLoaded: state.accountsLoaded,
      stickyMemory: state.stickyMemory,
      controllerSyncNonce: state.controllerSyncNonce + 1,
    );
    fresh = _applyDefaultSelectionsForCleanCreate(fresh);
    emit(fresh);
    await _refreshFxRateIfNeeded();
    return true;
  }

  /// 顶栏切换 4 类公开新建页签（`1 支出 / 2 收入 / 3 转账 / 5 收益`）。
  Future<bool> switchPublicBillTypeTab(int nextBillType) async {
    if (state.isEditMode) {
      _emitBlockedToast('编辑存量流水期间锁定流水类型，不可跨类改写');
      return false;
    }
    if (state.isOrderV2Mode) {
      _emitBlockedToast('单据分录模式下由单据动作决定流水类型');
      return false;
    }
    final BillTypeCapability? cap = BillTypeCapability.registry[nextBillType];
    if (cap == null || !cap.allowPublicCreate) {
      _emitBlockedToast(
        '${cap?.labelZh ?? "类型 $nextBillType"} 禁止在普通记账台新建',
      );
      return false;
    }
    if (state.billType == nextBillType) {
      return true;
    }

    final bool keepExtras =
        cap.extrasPolicy != ExtrasSupportPolicy.forbidden;
    QuickAddState switched = state.copyWith(
      sessionMode: state.isCopyMode
          ? QuickAddSessionMode.copyPrefilledDirty
          : state.sessionMode,
      modifiedSinceCopy: state.isCopyMode || state.modifiedSinceCopy,
      billType: nextBillType,
      isMultiSplitMode: nextBillType != 3 && state.isMultiSplitMode,
      selectedPrimaryCategoryId: null,
      selectedPrimaryCategoryName: '',
      selectedAccountId: null,
      fallbackAccountName: '',
      fallbackAccountCurrency: '',
      selectedToAccountId: null,
      fallbackToAccountName: '',
      fallbackToAccountCurrency: '',
      selectedPayeeId: nextBillType == 3 ? null : state.selectedPayeeId,
      selectedTagIds: const <int>[],
      discountEnabled: keepExtras && state.discountEnabled,
      discountCategoryId: null,
      feeEnabled: keepExtras && state.feeEnabled,
      feeCategoryId: null,
      extraExplicitItemsOverride: null,
      keypadFocusSlot: QuickAddKeypadFocusSlot.mainAmount,
      inlineValidationError: null,
    );
    switched = _applyDefaultSelectionsForCleanCreate(switched);
    emit(switched);
    await _refreshFxRateIfNeeded();
    return true;
  }

  /// 进入编辑存量流水态（`4/6` 与孤立 `7..12` 前置 `0` 发包硬拦截；`12.3456` 历史 4 位小数初始化 `isAmountTouched = false`；按需拉取 Base64 存量附件）。
  Future<bool> enterEditExisting(
    FortuneBillDto bill, {
    FinanceOrderQuickAddContextDto? orderContext,
    String? sourceActionCode,
  }) async {
    FinanceOrderQuickAddContextDto? resolvedOrderCtx = orderContext;
    if (bill.orderId != null &&
        resolvedOrderCtx == null &&
        apiService.hasActiveClient) {
      try {
        resolvedOrderCtx = await apiService.orderV2Port.fetchOrderDetail(
          bookId: bill.bookId,
          orderId: bill.orderId!,
          authorizer: activeScopeCubit.authorizer,
          targetGroupRole: activeScopeCubit.state.groupRole,
        );
      } on Object catch (e) {
        _emitBlockedToast('读取关联父单据 #${bill.orderId} 失败：$e');
        return false;
      }
    }

    OrderActionCapability? resolvedAction;
    if (resolvedOrderCtx != null) {
      final String inferredAction =
          sourceActionCode ?? _inferOrderActionCodeFromBill(bill);
      resolvedAction = OrderActionCapability.lookup(
        orderType: resolvedOrderCtx.orderType,
        actionCode: inferredAction,
      );
    }

    final ValidationFailure? launchErr =
        QuickAddCommandBuilder.validateLaunchIntent(
      kind: QuickAddLaunchKind.editExisting,
      billType: bill.billType,
      sourceBill: bill,
      orderContext: resolvedOrderCtx,
      sourceActionCode: resolvedAction?.actionCode ?? sourceActionCode,
    );
    if (launchErr != null) {
      _emitBlockedToast(launchErr.message);
      return false;
    }

    final bool multiSplit =
        bill.billType != 3 && bill.categoryAmountPair.length > 1;
    final DecimalMoney mainHistorical = (!multiSplit &&
            bill.billType != 3 &&
            bill.categoryAmountPair.isNotEmpty)
        ? bill.categoryAmountPair.first.amount
        : bill.amount;
    final String mainWire = mainHistorical.toWirePreservingHistoricalScale();

    final List<QuickAddSplitRowDraft> initialSplits = multiSplit
        ? <QuickAddSplitRowDraft>[
            for (int i = 0; i < bill.categoryAmountPair.length; i++)
              QuickAddSplitRowDraft(
                rowId: 'edit_split_${bill.billId}_$i',
                categoryId: bill.categoryAmountPair[i].categoryId,
                categoryName: bill.categoryAmountPair[i].categoryName,
                rawExpression: bill.categoryAmountPair[i].amount
                    .toWirePreservingHistoricalScale(),
                originalHistoricalAmount: bill.categoryAmountPair[i].amount,
                isAmountTouched: false,
              ),
          ]
        : const <QuickAddSplitRowDraft>[];

    final (
      bool discOn,
      String discExpr,
      DecimalMoney? discHist,
      int? discCat,
      String discRem,
      bool feeOn,
      String feeExpr,
      DecimalMoney? feeHist,
      int? feeCat,
      String feeRem,
      int transferSide,
      List<QuickAddExtraItemDraft>? explicitExtras,
    ) = _hydrateExtrasFromBill(bill, preserveUntouchedFlag: true);

    final String preservedTradeTime = bill.tradeTime.trim().isNotEmpty
        ? FortuneBillDto.normalizeTradeTimeString(bill.tradeTime)
        : _nowTradeTime();

    emit(
      state.copyWith(
        sessionMode: QuickAddSessionMode.editExisting,
        bookId: bill.bookId,
        billType: bill.billType,
        editingBillId: bill.billId,
        copySourceBillId: null,
        copySourceBillTitle: '',
        modifiedSinceCopy: false,
        preCopyBuffer: null,
        orderContext: resolvedOrderCtx,
        orderAction: resolvedAction,
        mainExpression: mainWire,
        untouchedMainHistoricalAmount: mainHistorical,
        isMainAmountTouched: false,
        isMultiSplitMode: multiSplit,
        splitRows: initialSplits,
        selectedPrimaryCategoryId: (!multiSplit &&
                bill.billType != 3 &&
                bill.categoryAmountPair.isNotEmpty)
            ? bill.categoryAmountPair.first.categoryId
            : null,
        selectedPrimaryCategoryName: (!multiSplit &&
                bill.billType != 3 &&
                bill.categoryAmountPair.isNotEmpty)
            ? bill.categoryAmountPair.first.categoryName
            : '',
        selectedAccountId: bill.accountId,
        fallbackAccountName: bill.accountName,
        fallbackAccountCurrency: bill.currencyCode,
        selectedToAccountId: bill.billType == 3 ? bill.toAccountId : null,
        fallbackToAccountName: bill.toAccountName,
        fallbackToAccountCurrency: bill.toCurrencyCode ?? '',
        transferConvertedAmountExpression: bill.convertedAmount == null
            ? ''
            : bill.convertedAmount!.toWirePreservingHistoricalScale(),
        untouchedTransferConvertedAmount: bill.convertedAmount,
        isTransferConvertedAmountTouched: false,
        originalEditAccountId: bill.accountId,
        originalEditToAccountId: bill.toAccountId,
        selectedPayeeId: bill.payeeId,
        selectedTagIds:
            bill.tagList.map((BillTagItemDto t) => t.tagId).toList(),
        selectedMemberIds:
            bill.memberList.map((BillMemberItemDto m) => m.memberId).toList(),
        discountEnabled: discOn,
        discountExpression: discExpr,
        untouchedDiscountHistoricalAmount: discHist,
        isDiscountAmountTouched: false,
        discountCategoryId: discCat,
        discountRemark: discRem,
        feeEnabled: feeOn,
        feeExpression: feeExpr,
        untouchedFeeHistoricalAmount: feeHist,
        isFeeAmountTouched: false,
        feeCategoryId: feeCat,
        feeRemark: feeRem,
        transferExtraAccountSide: transferSide,
        extraExplicitItemsOverride: explicitExtras,
        customTitle: bill.title,
        hasExplicitCustomTitle: false,
        remark: bill.remark,
        tradeTime: preservedTradeTime,
        confirm: (resolvedAction?.isConfirmLockedTrue ?? false) || bill.confirm,
        include: bill.include,
        existingAttachments: const <RetainedExistingAttachment>[],
        newAttachments: const <PickedAttachmentDescriptor>[],
        isLoadingAttachments: bill.hasFile,
        keypadFocusSlot: QuickAddKeypadFocusSlot.mainAmount,
        inlineValidationError: null,
        controllerSyncNonce: state.controllerSyncNonce + 1,
      ),
    );

    final Set<int> inspectIds = <int>{
      if (bill.accountId != null) bill.accountId!,
      if (bill.toAccountId != null) bill.toAccountId!,
    };
    await refreshBookAndGroupMetadata(inspectAccountIds: inspectIds);

    if (bill.hasFile && apiService.hasActiveClient) {
      try {
        final List<FortuneFileVo> files =
            await apiService.fetchExistingBillAttachments(
          billId: bill.billId,
          authorizer: activeScopeCubit.authorizer,
          targetGroupRole: activeScopeCubit.state.groupRole,
        );
        if (!isClosed &&
            state.isEditMode &&
            state.editingBillId == bill.billId) {
          emit(
            state.copyWith(
              existingAttachments: files
                  .map(
                    (FortuneFileVo f) => RetainedExistingAttachment(vo: f),
                  )
                  .toList(growable: false),
              isLoadingAttachments: false,
            ),
          );
        }
      } on Object catch (e) {
        if (!isClosed &&
            state.isEditMode &&
            state.editingBillId == bill.billId) {
          emit(
            state.copyWith(
              isLoadingAttachments: false,
              inlineValidationError: '读取存量票据附件失败：$e',
            ),
          );
        }
      }
    } else if (!isClosed && state.isLoadingAttachments) {
      emit(state.copyWith(isLoadingAttachments: false));
    }
    return true;
  }

  /// 进入「复制同款」态：
  /// 1. 拍存 `preCopyBuffer`（保持 `confirm=true, include=true` 纯净基线）；
  /// 2. 1:1 保持源 `billType`（含 `PROFIT = 5`）；
  /// 3. **100% 清空旧附件**（`existingAttachments = []`, `newAttachments = []`）；
  /// 4. 单据 V2 分录严格校验 `sourceActionCode` 在最新 `allowedEntryActions` 白名单内，缺失则 **0 发包硬阻断，严禁回退 `.first`**！
  Future<bool> enterCopySameStyle(
    FortuneBillDto sourceBill, {
    FinanceOrderQuickAddContextDto? orderContext,
    String? sourceActionCode,
  }) async {
    FinanceOrderQuickAddContextDto? resolvedOrderCtx = orderContext;
    if (sourceBill.orderId != null &&
        resolvedOrderCtx == null &&
        apiService.hasActiveClient) {
      try {
        resolvedOrderCtx = await apiService.orderV2Port.fetchOrderDetail(
          bookId: sourceBill.bookId,
          orderId: sourceBill.orderId!,
          authorizer: activeScopeCubit.authorizer,
          targetGroupRole: activeScopeCubit.state.groupRole,
        );
      } on Object catch (e) {
        _emitBlockedToast('读取关联父单据 #${sourceBill.orderId} 失败：$e');
        return false;
      }
    }

    final String candidateActionCode =
        sourceActionCode ?? _inferOrderActionCodeFromBill(sourceBill);

    final ValidationFailure? launchErr =
        QuickAddCommandBuilder.validateLaunchIntent(
      kind: QuickAddLaunchKind.copySameStyle,
      billType: sourceBill.billType,
      sourceBill: sourceBill,
      orderContext: resolvedOrderCtx,
      sourceActionCode: candidateActionCode,
    );
    if (launchErr != null) {
      _emitBlockedToast(launchErr.message);
      return false;
    }

    OrderActionCapability? resolvedAction;
    if (resolvedOrderCtx != null) {
      resolvedAction = OrderActionCapability.resolveCopyTargetStrict(
        orderType: resolvedOrderCtx.orderType,
        sourceActionCode: candidateActionCode,
        latestAllowedEntryActions: resolvedOrderCtx.allowedEntryActions,
        reconciliationStatus: resolvedOrderCtx.reconciliationStatus,
        pendingAmount: resolvedOrderCtx.pendingAmount,
      );
      if (resolvedAction == null) {
        _emitBlockedToast('源单据动作「$candidateActionCode」当前不可复制');
        return false;
      }
    }

    // 若当前已在复制态，沿用最初拍存的纯净 preCopyBuffer，杜绝链式复制覆盖干净基线！
    final QuickAddPreCopyBuffer savedCleanBuffer =
        state.preCopyBuffer ?? _captureCurrentCleanBufferSnapshot();

    final bool useNowTime = await _readCopyUsesCurrentTimePreference();
    final String copyTradeTime = useNowTime ||
            sourceBill.tradeTime.trim().isEmpty
        ? _nowTradeTime()
        : FortuneBillDto.normalizeTradeTimeString(sourceBill.tradeTime);

    final bool multiSplit =
        sourceBill.billType != 3 && sourceBill.categoryAmountPair.length > 1;
    final DecimalMoney mainAmt = (!multiSplit &&
            sourceBill.billType != 3 &&
            sourceBill.categoryAmountPair.isNotEmpty)
        ? sourceBill.categoryAmountPair.first.amount
        : sourceBill.amount;
    // 复制同款创建的是全新流水，金额收敛为标准 2 位小数输入（历史存量编辑才保留 4 位小数）
    final String copyMainExpr = mainAmt.toWireFixed2();

    final List<QuickAddSplitRowDraft> copySplits = multiSplit
        ? <QuickAddSplitRowDraft>[
            for (int i = 0; i < sourceBill.categoryAmountPair.length; i++)
              QuickAddSplitRowDraft(
                rowId: 'copy_split_${sourceBill.billId}_$i',
                categoryId: sourceBill.categoryAmountPair[i].categoryId,
                categoryName: sourceBill.categoryAmountPair[i].categoryName,
                rawExpression:
                    sourceBill.categoryAmountPair[i].amount.toWireFixed2(),
              ),
          ]
        : const <QuickAddSplitRowDraft>[];

    final (
      bool discOn,
      String discExpr,
      DecimalMoney? _,
      int? discCat,
      String discRem,
      bool feeOn,
      String feeExpr,
      DecimalMoney? _,
      int? feeCat,
      String feeRem,
      int rawTransferSide,
      List<QuickAddExtraItemDraft>? explicitExtras,
    ) = _hydrateExtrasFromBill(sourceBill, preserveUntouchedFlag: false);

    final bool isCrossTransfer = sourceBill.billType == 3 &&
        sourceBill.toCurrencyCode != null &&
        sourceBill.toCurrencyCode!.trim().isNotEmpty &&
        sourceBill.toCurrencyCode!.trim().toUpperCase() !=
            sourceBill.currencyCode.trim().toUpperCase();
    final int effectiveTransferSide = isCrossTransfer ? 1 : rawTransferSide;

    emit(
      state.copyWith(
        sessionMode: QuickAddSessionMode.copyPrefilledClean,
        bookId: sourceBill.bookId,
        billType: sourceBill.billType,
        editingBillId: null,
        copySourceBillId: sourceBill.billId,
        copySourceBillTitle: sourceBill.title,
        modifiedSinceCopy: false,
        preCopyBuffer: savedCleanBuffer,
        orderContext: resolvedOrderCtx,
        orderAction: resolvedAction,
        mainExpression: copyMainExpr,
        untouchedMainHistoricalAmount: null,
  
        isMultiSplitMode: multiSplit,
        splitRows: copySplits,
        selectedPrimaryCategoryId: (!multiSplit &&
                sourceBill.billType != 3 &&
                sourceBill.categoryAmountPair.isNotEmpty)
            ? sourceBill.categoryAmountPair.first.categoryId
            : null,
        selectedPrimaryCategoryName: (!multiSplit &&
                sourceBill.billType != 3 &&
                sourceBill.categoryAmountPair.isNotEmpty)
            ? sourceBill.categoryAmountPair.first.categoryName
            : '',
        selectedAccountId: resolvedAction?.forbidsAccountSelection == true
            ? null
            : sourceBill.accountId,
        fallbackAccountName: sourceBill.accountName,
        fallbackAccountCurrency: sourceBill.currencyCode,
        selectedToAccountId:
            sourceBill.billType == 3 ? sourceBill.toAccountId : null,
        fallbackToAccountName: sourceBill.toAccountName,
        fallbackToAccountCurrency: sourceBill.toCurrencyCode ?? '',
        transferConvertedAmountExpression: sourceBill.convertedAmount == null
            ? ''
            : sourceBill.convertedAmount!.toWireFixed2(),
        untouchedTransferConvertedAmount: null,
        isTransferConvertedAmountTouched: true,
        originalEditAccountId: null,
        originalEditToAccountId: null,
        selectedPayeeId: sourceBill.payeeId,
        selectedTagIds:
            sourceBill.tagList.map((BillTagItemDto t) => t.tagId).toList(),
        selectedMemberIds: sourceBill.memberList
            .map((BillMemberItemDto m) => m.memberId)
            .toList(),
        discountEnabled: discOn,
        discountExpression: discExpr,
        untouchedDiscountHistoricalAmount: null,
        isDiscountAmountTouched: true,
        discountCategoryId: discCat,
        discountRemark: discRem,
        feeEnabled: feeOn,
        feeExpression: feeExpr,
        untouchedFeeHistoricalAmount: null,
        isFeeAmountTouched: true,
        feeCategoryId: feeCat,
        feeRemark: feeRem,
        transferExtraAccountSide: effectiveTransferSide,
        extraExplicitItemsOverride: explicitExtras,
        customTitle: sourceBill.title,
        hasExplicitCustomTitle: false,
        remark: sourceBill.remark,
        tradeTime: copyTradeTime,
        confirm: (resolvedAction?.isConfirmLockedTrue ?? false) || sourceBill.confirm,
        include: sourceBill.include,
        // 【铁律】复制同款 100% 强制清空旧票据附件！
        existingAttachments: const <RetainedExistingAttachment>[],
        newAttachments: const <PickedAttachmentDescriptor>[],
        isLoadingAttachments: false,
        keypadFocusSlot: QuickAddKeypadFocusSlot.mainAmount,
        inlineValidationError: null,
        controllerSyncNonce: state.controllerSyncNonce + 1,
      ),
    );

    final Set<int> inspectIds = <int>{
      if (sourceBill.accountId != null) sourceBill.accountId!,
      if (sourceBill.toAccountId != null) sourceBill.toAccountId!,
    };
    await refreshBookAndGroupMetadata(inspectAccountIds: inspectIds);
    return true;
  }

  /// 全姿态常驻 `>= 44x44pt`「放弃复制并新建」出口：
  /// 1:1 原子恢复 `preCopyBuffer`（且 `confirm == true && include == true`），不触碰任何草稿持久化层。
  void discardCopyAndCreateNew() {
    final QuickAddPreCopyBuffer? buf = state.preCopyBuffer;
    if (buf == null) {
      unawaited(enterCleanCreate(billType: state.billType <= 5 ? state.billType : 1));
      return;
    }

    QuickAddState restored = QuickAddState(
      bookId: state.bookId,
      groupId: state.groupId,
      bookBaseCurrency: state.bookBaseCurrency,
      billType: buf.billType,
      mainExpression: buf.mainExpression,

      isMultiSplitMode: buf.isMultiSplitMode,
      splitRows: buf.splitRows,
      selectedPrimaryCategoryId: buf.selectedPrimaryCategoryId,
      selectedPrimaryCategoryName: buf.selectedPrimaryCategoryName,
      selectedAccountId: buf.selectedAccountId,
      selectedToAccountId: buf.selectedToAccountId,
      selectedPayeeId: buf.selectedPayeeId,
      selectedTagIds: buf.selectedTagIds,
      selectedMemberIds: buf.selectedMemberIds,
      discountEnabled: buf.discountEnabled,
      discountExpression: buf.discountExpression,
      discountCategoryId: buf.discountCategoryId,
      feeEnabled: buf.feeEnabled,
      feeExpression: buf.feeExpression,
      feeCategoryId: buf.feeCategoryId,
      transferExtraAccountSide: buf.transferExtraAccountSide,
      customTitle: buf.customTitle,
      hasExplicitCustomTitle: buf.hasExplicitCustomTitle,
      remark: buf.remark,
      tradeTime: buf.tradeTime.isNotEmpty ? buf.tradeTime : _nowTradeTime(),
      // 【铁律】放弃复制后使用默认构造 confirm=true, include=true，根绝待确认不计统计状态污染后续新建！
      dictionaries: state.dictionaries,
      accountsSnapshot: state.accountsSnapshot,
      accountsLoaded: state.accountsLoaded,
      stickyMemory: state.stickyMemory,
      controllerSyncNonce: state.controllerSyncNonce + 1,
    );
    restored = _applyDefaultSelectionsForCleanCreate(restored);
    emit(restored);
    unawaited(_refreshFxRateIfNeeded());
  }

  /// 抽屉收起回调：若当前处于未改动的 `CopyPrefilledClean`，自动原子恢复 `preCopyBuffer`。
  void onEditorHostCollapsed() {
    if (state.sessionMode == QuickAddSessionMode.copyPrefilledClean &&
        !state.modifiedSinceCopy) {
      discardCopyAndCreateNew();
    }
  }

  QuickAddPreCopyBuffer _captureCurrentCleanBufferSnapshot() {
    if (state.sessionMode == QuickAddSessionMode.cleanCreate &&
        !state.isOrderV2Mode) {
      return QuickAddPreCopyBuffer(
        billType: state.billType,
        mainExpression: state.mainExpression,
        remark: state.remark,
        customTitle: state.customTitle,
        hasExplicitCustomTitle: state.hasExplicitCustomTitle,
        isMultiSplitMode: state.isMultiSplitMode,
        splitRows: state.splitRows,
        selectedPrimaryCategoryId: state.selectedPrimaryCategoryId,
        selectedPrimaryCategoryName: state.selectedPrimaryCategoryName,
        selectedAccountId: state.selectedAccountId,
        selectedToAccountId: state.selectedToAccountId,
        selectedPayeeId: state.selectedPayeeId,
        selectedTagIds: state.selectedTagIds,
        selectedMemberIds: state.selectedMemberIds,
        discountEnabled: state.discountEnabled,
        discountExpression: state.discountExpression,
        discountCategoryId: state.discountCategoryId,
        feeEnabled: state.feeEnabled,
        feeExpression: state.feeExpression,
        feeCategoryId: state.feeCategoryId,
        transferExtraAccountSide: state.transferExtraAccountSide,
        tradeTime: state.tradeTime,
      );
    }
    return QuickAddPreCopyBuffer(
      billType: 1,
      mainExpression: '',
      remark: '',
      customTitle: '',
      hasExplicitCustomTitle: false,
      isMultiSplitMode: false,
      splitRows: const <QuickAddSplitRowDraft>[],
      selectedPrimaryCategoryId: state.stickyMemory.categoryIdByBillType[1],
      selectedPrimaryCategoryName:
          state.stickyMemory.categoryNameByBillType[1] ?? '',
      selectedAccountId: state.stickyMemory.accountIdByBillType[1],
      selectedToAccountId: state.stickyMemory.lastTransferTargetAccountId,
      selectedPayeeId: null,
      selectedTagIds: const <int>[],
      selectedMemberIds: const <int>[],
      discountEnabled: false,
      discountExpression: '',
      discountCategoryId: null,
      feeEnabled: false,
      feeExpression: '',
      feeCategoryId: null,
      transferExtraAccountSide: 1,
      tradeTime: _nowTradeTime(),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 表单字段实时同步与状态变更（零重写 TextEditingController 以保护 IME 组合态与光标选区）
  // ══════════════════════════════════════════════════════════════════════════

  QuickAddSessionMode get _nextSessionModeOnUserEdit =>
      state.sessionMode == QuickAddSessionMode.copyPrefilledClean
          ? QuickAddSessionMode.copyPrefilledDirty
          : state.sessionMode;

  bool get _nextModifiedSinceCopy => state.isCopyMode || state.modifiedSinceCopy;

  /// 用户直接编辑主金额输入框（不递增 `controllerSyncNonce`，100% 保护算式中段光标选区！）。
  void onUserEditedMainExpression(String nextText) {
    if (nextText == state.mainExpression) {
      return;
    }
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        mainExpression: nextText,
  
        inlineValidationError: null,
      ),
    );
  }

  /// 用户直接编辑备注输入框（不递增 `controllerSyncNonce`，100% 保护中文 IME `composing` 未上屏区间！）。
  void onUserEditedRemark(String nextText) {
    if (nextText == state.remark) {
      return;
    }
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        remark: nextText,
        inlineValidationError: null,
      ),
    );
  }

  void setCustomTitle(String nextTitle, {bool explicit = true}) {
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        customTitle: nextTitle,
        hasExplicitCustomTitle: explicit,
        inlineValidationError: null,
      ),
    );
  }

  void setTradeTime(String nextTradeTime) {
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        tradeTime: nextTradeTime,
        inlineValidationError: null,
      ),
    );
  }

  void selectPrimaryCategory(int categoryId, {String categoryName = ''}) {
    String resolvedName = categoryName.trim();
    if (resolvedName.isEmpty) {
      for (final FilterDictionaryOptionDto c in state.dictionaries.categories) {
        if (c.id == categoryId) {
          resolvedName = c.name;
          break;
        }
      }
    }
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        selectedPrimaryCategoryId: categoryId,
        selectedPrimaryCategoryName: resolvedName,
        inlineValidationError: null,
      ),
    );
  }

  Future<void> selectPrimaryAccount(int accountId) async {
    if (state.isWriteOffAction) {
      return;
    }
    final EnabledAccountOptionDto? found =
        state.accountsSnapshot.allKnownAccountsById[accountId];
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        selectedAccountId: accountId,
        fallbackAccountName: found?.accountName ?? '',
        fallbackAccountCurrency: found?.currencyCode ?? '',
        inlineValidationError: null,
      ),
    );
    await _refreshFxRateIfNeeded();
  }

  void selectTransferTargetAccount(int toAccountId) {
    if (state.billType != 3) {
      return;
    }
    final EnabledAccountOptionDto? found =
        state.accountsSnapshot.allKnownAccountsById[toAccountId];
    QuickAddState next = state.copyWith(
      sessionMode: _nextSessionModeOnUserEdit,
      modifiedSinceCopy: _nextModifiedSinceCopy,
      selectedToAccountId: toAccountId,
      fallbackToAccountName: found?.accountName ?? '',
      fallbackToAccountCurrency: found?.currencyCode ?? '',
      inlineValidationError: null,
    );
    if (next.isCrossCurrencyTransferSideLocked &&
        next.transferExtraAccountSide != 1) {
      next = next.copyWith(transferExtraAccountSide: 1);
    }
    emit(next);
  }

  void updateTransferConvertedAmountExpression(String expr) {
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        transferConvertedAmountExpression: expr,
        isTransferConvertedAmountTouched: true,
        inlineValidationError: null,
      ),
    );
  }

  void selectPayee(int? payeeId) {
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        selectedPayeeId: payeeId,
        inlineValidationError: null,
      ),
    );
  }

  void toggleTag(int tagId) {
    final List<int> next = List<int>.of(state.selectedTagIds);
    if (next.contains(tagId)) {
      next.remove(tagId);
    } else {
      next.add(tagId);
    }
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        selectedTagIds: List<int>.unmodifiable(next),
        inlineValidationError: null,
      ),
    );
  }

  void setTagIdList(List<int> tagIds) {
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        selectedTagIds: List<int>.unmodifiable(tagIds),
        inlineValidationError: null,
      ),
    );
  }

  void toggleMember(int memberId) {
    final List<int> next = List<int>.of(state.selectedMemberIds);
    if (next.contains(memberId)) {
      next.remove(memberId);
    } else {
      next.add(memberId);
    }
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        selectedMemberIds: List<int>.unmodifiable(next),
        inlineValidationError: null,
      ),
    );
  }

  void setMemberIdList(List<int> memberIds) {
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        selectedMemberIds: List<int>.unmodifiable(memberIds),
        inlineValidationError: null,
      ),
    );
  }

  void toggleConfirm() {
    if (state.orderAction?.isConfirmLockedTrue == true) {
      return;
    }
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        confirm: !state.confirm,
        inlineValidationError: null,
      ),
    );
  }

  void toggleInclude() {
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        include: !state.include,
        inlineValidationError: null,
      ),
    );
  }

  // ── 多分类拆分与附加费（优惠 / 手续费）交互 ──

  void toggleMultiSplitMode() {
    if (state.capability.requiresEmptyCategoryPair) {
      return;
    }
    final bool nextMulti = !state.isMultiSplitMode;
    if (nextMulti) {
      List<QuickAddSplitRowDraft> rows = state.splitRows;
      if (rows.isEmpty) {
        final List<FilterDictionaryOptionDto> cats = state.eligibleCategories;
        final int? firstCat = state.selectedPrimaryCategoryId ??
            (cats.isNotEmpty ? cats.first.id : null);
        final String firstName = state.selectedPrimaryCategoryName.isNotEmpty
            ? state.selectedPrimaryCategoryName
            : (cats.isNotEmpty ? cats.first.name : '');
        final FilterDictionaryOptionDto? secondOpt = cats.length > 1
            ? cats[1]
            : (cats.isNotEmpty ? cats.first : null);
        rows = <QuickAddSplitRowDraft>[
          QuickAddSplitRowDraft(
            rowId: 'split_${_splitRowSeed++}',
            categoryId: firstCat,
            categoryName: firstName,
            rawExpression: state.mainExpression,
            originalHistoricalAmount: state.untouchedMainHistoricalAmount,
            isAmountTouched: state.isMainAmountTouched,
          ),
          QuickAddSplitRowDraft(
            rowId: 'split_${_splitRowSeed++}',
            categoryId: secondOpt?.id,
            categoryName: secondOpt?.name ?? '',
          ),
        ];
      }
      emit(
        state.copyWith(
          sessionMode: _nextSessionModeOnUserEdit,
          modifiedSinceCopy: _nextModifiedSinceCopy,
          isMultiSplitMode: true,
          splitRows: List<QuickAddSplitRowDraft>.unmodifiable(rows),
          keypadFocusSlot: QuickAddKeypadFocusSlot.splitRow,
          focusedSplitRowIndex: 0,
          inlineValidationError: null,
        ),
      );
    } else {
      emit(
        state.copyWith(
          sessionMode: _nextSessionModeOnUserEdit,
          modifiedSinceCopy: _nextModifiedSinceCopy,
          isMultiSplitMode: false,
          keypadFocusSlot: QuickAddKeypadFocusSlot.mainAmount,
          inlineValidationError: null,
        ),
      );
    }
  }

  void addSplitRow({int? categoryId, String rawExpression = ''}) {
    final List<FilterDictionaryOptionDto> cats = state.eligibleCategories;
    final int? resolvedCat =
        categoryId ?? (cats.isNotEmpty ? cats.first.id : null);
    String resolvedName = '';
    for (final FilterDictionaryOptionDto c in cats) {
      if (c.id == resolvedCat) {
        resolvedName = c.name;
        break;
      }
    }
    final List<QuickAddSplitRowDraft> next = <QuickAddSplitRowDraft>[
      ...state.splitRows,
      QuickAddSplitRowDraft(
        rowId: 'split_${_splitRowSeed++}',
        categoryId: resolvedCat,
        categoryName: resolvedName,
        rawExpression: rawExpression,
      ),
    ];
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        isMultiSplitMode: true,
        splitRows: List<QuickAddSplitRowDraft>.unmodifiable(next),
        keypadFocusSlot: QuickAddKeypadFocusSlot.splitRow,
        focusedSplitRowIndex: next.length - 1,
        inlineValidationError: null,
      ),
    );
  }

  void setSplitRows(List<QuickAddSplitRowDraft> rows) {
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        isMultiSplitMode: true,
        splitRows: List<QuickAddSplitRowDraft>.unmodifiable(rows),
        inlineValidationError: null,
      ),
    );
  }

  void removeSplitRow(int index) {
    if (index < 0 || index >= state.splitRows.length || state.splitRows.length <= 1) {
      return;
    }
    final List<QuickAddSplitRowDraft> next =
        List<QuickAddSplitRowDraft>.of(state.splitRows)..removeAt(index);
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        splitRows: List<QuickAddSplitRowDraft>.unmodifiable(next),
        focusedSplitRowIndex: state.focusedSplitRowIndex.clamp(0, next.length - 1),
        inlineValidationError: null,
      ),
    );
  }

  void updateSplitRowCategory(int index, int categoryId, {String name = ''}) {
    if (index < 0 || index >= state.splitRows.length) {
      return;
    }
    String resolvedName = name.trim();
    if (resolvedName.isEmpty) {
      for (final FilterDictionaryOptionDto c in state.dictionaries.categories) {
        if (c.id == categoryId) {
          resolvedName = c.name;
          break;
        }
      }
    }
    final List<QuickAddSplitRowDraft> next =
        List<QuickAddSplitRowDraft>.of(state.splitRows);
    next[index] = next[index].copyWith(
      categoryId: categoryId,
      categoryName: resolvedName,
    );
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        splitRows: List<QuickAddSplitRowDraft>.unmodifiable(next),
        inlineValidationError: null,
      ),
    );
  }

  void updateSplitRowExpression(int index, String rawExpression) {
    if (index < 0 || index >= state.splitRows.length) {
      return;
    }
    final List<QuickAddSplitRowDraft> next =
        List<QuickAddSplitRowDraft>.of(state.splitRows);
    next[index] = next[index].copyWith(
      rawExpression: rawExpression,
      isAmountTouched: true,
    );
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        splitRows: List<QuickAddSplitRowDraft>.unmodifiable(next),
        inlineValidationError: null,
      ),
    );
  }

  void toggleDiscountChip() {
    if (state.isOrderV2Mode ||
        state.capability.extrasPolicy == ExtrasSupportPolicy.forbidden) {
      return;
    }
    final bool nextOn = !state.discountEnabled;
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        discountEnabled: nextOn,
        extraExplicitItemsOverride: null,
        keypadFocusSlot: nextOn
            ? QuickAddKeypadFocusSlot.discount
            : QuickAddKeypadFocusSlot.mainAmount,
        inlineValidationError: null,
      ),
    );
  }

  void setDiscountDraft({
    required String expression,
    int? categoryId,
    bool clearCategoryId = false,
    String? remark,
  }) {
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        discountEnabled: true,
        discountExpression: expression,
        isDiscountAmountTouched: true,
        discountCategoryId: clearCategoryId
            ? null
            : (categoryId ?? state.discountCategoryId),
        discountRemark: remark ?? state.discountRemark,
        extraExplicitItemsOverride: null,
        inlineValidationError: null,
      ),
    );
  }

  void toggleFeeChip() {
    if (state.isOrderV2Mode ||
        state.capability.extrasPolicy == ExtrasSupportPolicy.forbidden) {
      return;
    }
    final bool nextOn = !state.feeEnabled;
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        feeEnabled: nextOn,
        extraExplicitItemsOverride: null,
        keypadFocusSlot: nextOn
            ? QuickAddKeypadFocusSlot.fee
            : QuickAddKeypadFocusSlot.mainAmount,
        inlineValidationError: null,
      ),
    );
  }

  void setFeeDraft({
    required String expression,
    int? categoryId,
    bool clearCategoryId = false,
    String? remark,
  }) {
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        feeEnabled: true,
        feeExpression: expression,
        isFeeAmountTouched: true,
        feeCategoryId:
            clearCategoryId ? null : (categoryId ?? state.feeCategoryId),
        feeRemark: remark ?? state.feeRemark,
        extraExplicitItemsOverride: null,
        inlineValidationError: null,
      ),
    );
  }

  void setExplicitExtraItems(List<QuickAddExtraItemDraft> items) {
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        extraExplicitItemsOverride: List<QuickAddExtraItemDraft>.unmodifiable(
          items,
        ),
        inlineValidationError: null,
      ),
    );
  }

  /// 同币种转账切换 `1 转出方多扣` / `2 转入方少收`（跨币种转账自动硬锁定为 `1`）。
  void setTransferExtraAccountSide(int side) {
    if (state.billType != 3) {
      return;
    }
    if (side != 1 && side != 2) {
      return;
    }
    if (side == 2 && state.isCrossCurrencyTransferSideLocked) {
      _emitBlockedToast('跨币种转账手续费仅支持「转出方多扣」(accountSide=1)');
      return;
    }
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        transferExtraAccountSide: side,
        inlineValidationError: null,
      ),
    );
  }

  // ── 15 键盲操数字键盘焦点路由与按键执行 ──

  void setKeypadFocusSlot(
    QuickAddKeypadFocusSlot slot, {
    int splitRowIndex = 0,
  }) {
    emit(
      state.copyWith(
        keypadFocusSlot: slot,
        focusedSplitRowIndex: splitRowIndex,
      ),
    );
  }

  void handleNumericKeypadKey(String keyLabel, {required bool hideAmounts}) {
    if (hideAmounts) {
      return;
    }
    String mutateText(String cur) {
      if (keyLabel == '⌫') {
        return cur.isEmpty ? '' : cur.substring(0, cur.length - 1);
      }
      return '$cur$keyLabel';
    }

    switch (state.keypadFocusSlot) {
      case QuickAddKeypadFocusSlot.mainAmount:
        final String next = mutateText(state.mainExpression);
        emit(
          state.copyWith(
            sessionMode: _nextSessionModeOnUserEdit,
            modifiedSinceCopy: _nextModifiedSinceCopy,
            mainExpression: next,
      
            inlineValidationError: null,
            controllerSyncNonce: state.controllerSyncNonce + 1,
          ),
        );
      case QuickAddKeypadFocusSlot.discount:
        final String next = mutateText(state.discountExpression);
        emit(
          state.copyWith(
            sessionMode: _nextSessionModeOnUserEdit,
            modifiedSinceCopy: _nextModifiedSinceCopy,
            discountEnabled: true,
            discountExpression: next,
            isDiscountAmountTouched: true,
            extraExplicitItemsOverride: null,
            inlineValidationError: null,
            controllerSyncNonce: state.controllerSyncNonce + 1,
          ),
        );
      case QuickAddKeypadFocusSlot.fee:
        final String next = mutateText(state.feeExpression);
        emit(
          state.copyWith(
            sessionMode: _nextSessionModeOnUserEdit,
            modifiedSinceCopy: _nextModifiedSinceCopy,
            feeEnabled: true,
            feeExpression: next,
            isFeeAmountTouched: true,
            extraExplicitItemsOverride: null,
            inlineValidationError: null,
            controllerSyncNonce: state.controllerSyncNonce + 1,
          ),
        );
      case QuickAddKeypadFocusSlot.transferConvertedAmount:
        final String next = mutateText(state.transferConvertedAmountExpression);
        emit(
          state.copyWith(
            sessionMode: _nextSessionModeOnUserEdit,
            modifiedSinceCopy: _nextModifiedSinceCopy,
            transferConvertedAmountExpression: next,
            isTransferConvertedAmountTouched: true,
            inlineValidationError: null,
          ),
        );
      case QuickAddKeypadFocusSlot.splitRow:
        final int idx = state.focusedSplitRowIndex;
        if (idx >= 0 && idx < state.splitRows.length) {
          final String next = mutateText(state.splitRows[idx].rawExpression);
          updateSplitRowExpression(idx, next);
        }
    }
  }

  void handleEvaluateEquals({required bool hideAmounts}) {
    if (hideAmounts) {
      return;
    }
    const ExpressionAstEvaluator evaluator = ExpressionAstEvaluator();
    String? tryEvalFixed2(String expr) {
      final ExpressionEvalResult res = evaluator.evaluate(expr);
      if (res.isSuccess && res.roundedMoney != null && !res.isEmptyExpression) {
        return res.roundedMoney!.toWireFixed2();
      }
      return null;
    }

    switch (state.keypadFocusSlot) {
      case QuickAddKeypadFocusSlot.mainAmount:
        final String? fixed = tryEvalFixed2(state.mainExpression);
        if (fixed != null) {
          emit(
            state.copyWith(
              sessionMode: _nextSessionModeOnUserEdit,
              modifiedSinceCopy: _nextModifiedSinceCopy,
              mainExpression: fixed,
        
              controllerSyncNonce: state.controllerSyncNonce + 1,
            ),
          );
        }
      case QuickAddKeypadFocusSlot.discount:
        final String? fixed = tryEvalFixed2(state.discountExpression);
        if (fixed != null) {
          emit(
            state.copyWith(
              sessionMode: _nextSessionModeOnUserEdit,
              modifiedSinceCopy: _nextModifiedSinceCopy,
              discountExpression: fixed,
              isDiscountAmountTouched: true,
              controllerSyncNonce: state.controllerSyncNonce + 1,
            ),
          );
        }
      case QuickAddKeypadFocusSlot.fee:
        final String? fixed = tryEvalFixed2(state.feeExpression);
        if (fixed != null) {
          emit(
            state.copyWith(
              sessionMode: _nextSessionModeOnUserEdit,
              modifiedSinceCopy: _nextModifiedSinceCopy,
              feeExpression: fixed,
              isFeeAmountTouched: true,
              controllerSyncNonce: state.controllerSyncNonce + 1,
            ),
          );
        }
      case QuickAddKeypadFocusSlot.transferConvertedAmount:
        final String? fixed =
            tryEvalFixed2(state.transferConvertedAmountExpression);
        if (fixed != null) {
          updateTransferConvertedAmountExpression(fixed);
        }
      case QuickAddKeypadFocusSlot.splitRow:
        final int idx = state.focusedSplitRowIndex;
        if (idx >= 0 && idx < state.splitRows.length) {
          final String? fixed = tryEvalFixed2(
            state.splitRows[idx].rawExpression,
          );
          if (fixed != null) {
            updateSplitRowExpression(idx, fixed);
          }
        }
    }
  }

  // ── 票据附件选取、五重前置门禁校验与旧附件移除/撤销 ──

  Future<bool> pickAndAddAttachments() async {
    final FilePickerPort? picker = filePickerPort;
    if (picker == null) {
      _emitBlockedToast('当前环境未装配文件选取端口');
      return false;
    }
    final int remaining =
        AttachmentConstraints.maxAttachmentsPerOwner - state.activeAttachmentCount;
    if (remaining <= 0) {
      _emitBlockedToast(
        '单笔最多上传 ${AttachmentConstraints.maxAttachmentsPerOwner} 个票据附件',
      );
      return false;
    }
    final List<PickedAttachmentDescriptor> picked =
        await picker.pickReceiptAttachments(remainingQuota: remaining);
    if (picked.isEmpty) {
      return true;
    }
    return tryAddPickedAttachments(picked);
  }

  /// 向草稿追加新选附件并即时运行五重前置门禁（违例则整批拒绝并弹脱敏 Toast，不污染已选合法列表）。
  bool tryAddPickedAttachments(List<PickedAttachmentDescriptor> candidates) {
    final List<PickedAttachmentDescriptor> combinedNew =
        <PickedAttachmentDescriptor>[
          ...state.newAttachments,
          ...candidates,
        ];
    final ValidationFailure? err =
        _attachmentValidator.validateCombinedDescriptors(
      existingAttachments: state.existingAttachments,
      newAttachments: combinedNew,
    );
    if (err != null) {
      _emitBlockedToast(err.message);
      emit(state.copyWith(inlineValidationError: err.message));
      return false;
    }
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        newAttachments: List<PickedAttachmentDescriptor>.unmodifiable(
          combinedNew,
        ),
        inlineValidationError: null,
      ),
    );
    return true;
  }

  void removeNewlyPickedAttachmentAt(int index) {
    if (index < 0 || index >= state.newAttachments.length) {
      return;
    }
    final List<PickedAttachmentDescriptor> next =
        List<PickedAttachmentDescriptor>.of(state.newAttachments)
          ..removeAt(index);
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        newAttachments: List<PickedAttachmentDescriptor>.unmodifiable(next),
        inlineValidationError: null,
      ),
    );
  }

  void markExistingAttachmentRemoved(int fileId) {
    final List<RetainedExistingAttachment> next = state.existingAttachments
        .map(
          (RetainedExistingAttachment a) => a.vo.fileId == fileId
              ? a.copyWith(markedForRemoval: true)
              : a,
        )
        .toList(growable: false);
    emit(state.copyWith(existingAttachments: next, inlineValidationError: null));
  }

  void undoExistingAttachmentRemoval(int fileId) {
    final List<RetainedExistingAttachment> candidate = state.existingAttachments
        .map(
          (RetainedExistingAttachment a) => a.vo.fileId == fileId
              ? a.copyWith(markedForRemoval: false)
              : a,
        )
        .toList(growable: false);
    final ValidationFailure? err =
        _attachmentValidator.validateCombinedDescriptors(
      existingAttachments: candidate,
      newAttachments: state.newAttachments,
    );
    if (err != null) {
      _emitBlockedToast(err.message);
      return;
    }
    emit(
      state.copyWith(
        existingAttachments: candidate,
        inlineValidationError: null,
      ),
    );
  }

  // ── 单飞幂等提交与全局唯一 `#billId` 回执直达闭环 ──

  Future<QuickAddCommitOutcome?> submit({
    String? requestIdOverride,
    void Function(DecimalMoney)? unauthenticatedDemoFallback,
  }) {
    return _submitMutex.synchronized<QuickAddCommitOutcome?>(() async {
      final ActiveScopeState scopeState = activeScopeCubit.state;
      final RequestScopeSnapshot snap = scopeState.snapshot;

      // 1. 已认证态 RBAC 只读访客前置 0 包硬拦截
      if (snap.hasAuthenticatedSession &&
          !scopeState.bookPermission.canWriteBillsAndOrders) {
        const String msg = '当前账本为只读访客权限 (VISITOR)，禁止提交记账写操作';
        _emitBlockedToast(msg);
        emit(state.copyWith(inlineValidationError: msg));
        return null;
      }

      // 2. 未登录演示外壳（供 G-M1-02 / G-M1-05 无后端 UI 沙盒回归测试）：先跑金额非零校验，保证 0 元必弹受控脱敏 Toast！
      final bool isDemoSandbox =
          !snap.hasAuthenticatedSession && !apiService.hasActiveClient;
      if (isDemoSandbox) {
        const ExpressionAstEvaluator evaluator = ExpressionAstEvaluator();
        final ExpressionEvalResult eval = evaluator.evaluate(
          state.mainExpression,
        );
        if (!eval.isSuccess ||
            eval.isEmptyExpression ||
            eval.roundedMoney == null ||
            eval.roundedMoney!.isZero) {
          const String zeroMsg = '普通支出金额不能为 ¥0.00，请输入非零有效金额';
          _emitBlockedToast(zeroMsg);
          emit(state.copyWith(inlineValidationError: zeroMsg));
          return null;
        }
        if (unauthenticatedDemoFallback != null) {
          unauthenticatedDemoFallback(eval.roundedMoney!);
        } else {
          toastController?.show(
            '入账成功：¥ ${eval.roundedMoney!.toWireFixed2()}（参考汇率 1 USD = 7.2345 CNY）',
            severity: MaskedToastSeverity.success,
          );
        }
        return null;
      }

      final Map<int, CategoryTypeEnum> catTypes = <int, CategoryTypeEnum>{
        for (final FilterDictionaryOptionDto c in state.dictionaries.categories)
          if (c.categoryType != null) c.id: c.categoryType!,
      };
      CategoryTypeEnum? primaryCatType;
      if (state.selectedPrimaryCategoryId != null) {
        primaryCatType = catTypes[state.selectedPrimaryCategoryId!];
      }

      final int effectiveBookId =
          state.bookId > 0 ? state.bookId : (snap.bookId ?? 0);
      final String effectiveTradeTime =
          state.tradeTime.trim().isNotEmpty ? state.tradeTime : _nowTradeTime();

      late final ValidatedQuickAddSubmission validated;
      try {
        validated = _commandBuilder.buildValidatedSubmission(
          sessionMode: state.sessionMode,
          bookId: effectiveBookId,
          bookBaseCurrency: state.bookBaseCurrency,
          billType: state.billType,
          isMultiSplitMode: state.isMultiSplitMode,
          mainAmountExpression: state.mainExpression,
          untouchedMainHistoricalAmount: state.untouchedMainHistoricalAmount,
          isMainAmountTouched: state.isMainAmountTouched,
          selectedPrimaryCategoryId: state.selectedPrimaryCategoryId,
          selectedPrimaryCategoryName: state.selectedPrimaryCategoryName,
          selectedPrimaryCategoryType: primaryCatType,
          splitRows: state.splitRows,
          knownCategoryTypesById: catTypes,
          accountId: state.selectedAccountId,
          primaryAccountDiag: state.primaryAccountDiagnostic,
          toAccountId: state.selectedToAccountId,
          transferTargetAccountDiag: state.transferTargetAccountDiagnostic,
          transferConvertedAmountExpression:
              state.transferConvertedAmountExpression,
          untouchedTransferConvertedAmount:
              state.untouchedTransferConvertedAmount,
          isTransferConvertedAmountTouched:
              state.isTransferConvertedAmountTouched,
          didChangeTransferMoneyOrAccountOnEdit:
              state.didChangeTransferMoneyOrAccountOnEdit,
          payeeId: state.selectedPayeeId,
          tagIdList: state.selectedTagIds,
          memberIdList: state.selectedMemberIds,
          extras: state.effectiveExtras,
          customTitle: state.customTitle,
          hasExplicitCustomTitle: state.hasExplicitCustomTitle,
          remark: state.remark,
          tradeTime: effectiveTradeTime,
          confirm: state.confirm,
          include: state.include,
          existingAttachments: state.existingAttachments,
          newAttachments: state.newAttachments,
          existingBillId: state.editingBillId,
          orderContext: state.orderContext,
          orderAction: state.orderAction,
          requestIdOverride: requestIdOverride,
        );
      } on ValidationFailure catch (e) {
        _emitBlockedToast(e.message);
        emit(state.copyWith(inlineValidationError: e.message));
        return null;
      }

      emit(
        state.copyWith(
          isSubmitting: true,
          inlineValidationError: null,
        ),
      );

      try {
        final QuickAddCommitOutcome outcome =
            await apiService.executeValidatedSubmission(
          validated,
          authorizer: scopeState.authorizer,
          targetGroupRole: scopeState.groupRole,
        );

        final QuickAddStickyMemory updatedSticky =
            state.stickyMemory.recordSuccess(
          targetBookId: outcome.bookId,
          billType: outcome.billType,
          categoryId: state.selectedPrimaryCategoryId ??
              (state.splitRows.isNotEmpty
                  ? state.splitRows.first.categoryId
                  : null),
          categoryName: state.selectedPrimaryCategoryName,
          accountId: state.selectedAccountId,
          toAccountId: state.selectedToAccountId,
        );

        final String accountLabel = state.billType == 3
            ? '${state.primaryAccountDiagnostic.boundAccountName} → ${state.transferTargetAccountDiagnostic.boundAccountName}'
            : state.primaryAccountDiagnostic.boundAccountName;
        final String categoryLabel = state.billType == 3
            ? '内部转账'
            : (state.selectedPrimaryCategoryName.isNotEmpty
                  ? state.selectedPrimaryCategoryName
                  : outcome.title);

        receiptOwnerCubit?.claimReceipt(
          receiptId: outcome.requestId,
          channel: validated.isOrderV2Pipeline
              ? ReceiptSourceChannel.financeOrderV2
              : ReceiptSourceChannel.quickAdd,
          scopeSnapshot: snap,
          billId: outcome.billId,
          summaryCode:
              '${validated.isModifyExisting ? "MODIFY" : "ADD"}_${outcome.billType}_#${outcome.billId}',
          bookId: outcome.bookId,
          orderId: outcome.orderId,
          billType: outcome.billType,
          title: outcome.title,
          displayAmount: outcome.displayAmount,
          currencyCode: outcome.currencyCode,
          isConfirmed: outcome.isConfirmed,
          accountSummary: accountLabel,
          categorySummary: categoryLabel,
          tradeTime: outcome.tradeTime,
        );

        coordinationCubit?.notifyBillMutated(
          bookId: outcome.bookId,
          billId: outcome.billId,
          orderId: outcome.orderId,
          mutationAction: validated.isModifyExisting
              ? 'quick_add_modify'
              : 'quick_add_create',
        );

        final String sym = QuickAddEquationSummary.currencySymbolForIso(
          outcome.currencyCode,
        );
        final String actionVerb =
            validated.isModifyExisting ? '已保存修改' : '入账成功';
        toastController?.show(
          '$actionVerb #${outcome.billId} · ${outcome.title} $sym${outcome.displayAmount.abs().toWireFixed2()} ${outcome.currencyCode}',
          severity: MaskedToastSeverity.success,
        );

        // 入账成功后复位至干净新建态并保留最新粘性分类/账户
        final int nextCreateBillType =
            BillTypeCapability.of(outcome.billType).allowPublicCreate
                ? outcome.billType
                : 1;
        QuickAddState cleanNext = QuickAddState(
              bookId: outcome.bookId,
          groupId: state.groupId,
          bookBaseCurrency: state.bookBaseCurrency,
          billType: nextCreateBillType,
          tradeTime: _nowTradeTime(),
          dictionaries: state.dictionaries,
          accountsSnapshot: state.accountsSnapshot,
          accountsLoaded: state.accountsLoaded,
          stickyMemory: updatedSticky,
          controllerSyncNonce: state.controllerSyncNonce + 1,
        );
        cleanNext = _applyDefaultSelectionsForCleanCreate(cleanNext);
        emit(cleanNext);
        await _refreshFxRateIfNeeded();
        return outcome;
      } on IdempotencyPayloadConflictException catch (e) {
        final String msg = '幂等请求号冲突 (${e.bizCode})：${e.message}';
        _emitBlockedToast(msg, severity: MaskedToastSeverity.danger);
        emit(state.copyWith(isSubmitting: false, inlineValidationError: msg));
        return null;
      } on FortuneBusinessException catch (e) {
        _emitBlockedToast(e.message, severity: MaskedToastSeverity.danger);
        emit(
          state.copyWith(isSubmitting: false, inlineValidationError: e.message),
        );
        return null;
      } on Object catch (e) {
        final String msg = '提交失败：$e';
        _emitBlockedToast(msg, severity: MaskedToastSeverity.danger);
        emit(state.copyWith(isSubmitting: false, inlineValidationError: msg));
        return null;
      }
    });
  }

  /// 点击唯一入账回执卡「查看此笔流水」：
  /// - 普通流水或已确认单据分录：通知 `BillStreamCoordinationCubit` 按 `#billId` 高亮定位主流水并展开详情抽屉；
  /// - 待确认单据分录（`orderId != null && !isConfirmed`，受 `order_ledger_version=1` 过滤不在主流水内）：
  ///   调用 `GET /fortune/finance/order/v2/{bookId}/{orderId}/entries?billId={billId}&entryStatus=ALL&pageNum=1&pageSize=100` 直接展开单据分录 `#billId` 详情抽屉！
  Future<void> viewReceiptBillByExactId(ReceiptOwnerState receipt) async {
    final int? targetBillId = receipt.billId;
    final int targetBookId = receipt.bookId ?? state.bookId;
    if (targetBillId == null || targetBillId <= 0 || targetBookId <= 0) {
      return;
    }

    if (receipt.routesViaPendingOrderEntryEndpoint && receipt.orderId != null) {
      emit(state.copyWith(isLoadingReceiptDetail: true));
      try {
        final FortuneBillDto? entry =
            await apiService.orderV2Port.findOrderEntryByBillId(
          bookId: targetBookId,
          orderId: receipt.orderId!,
          billId: targetBillId,
          authorizer: activeScopeCubit.authorizer,
          targetGroupRole: activeScopeCubit.state.groupRole,
          fallbackCurrencyCode:
              receipt.currencyCode ?? state.bookBaseCurrency,
        );
        if (!isClosed) {
          emit(
            state.copyWith(
              isLoadingReceiptDetail: false,
              inspectedReceiptDetailBill: entry ??
                  FortuneBillDto(
                    billId: targetBillId,
                    bookId: targetBookId,
                    orderId: receipt.orderId,
                    title: receipt.title ?? '单据待确认分录 #$targetBillId',
                    tradeTime: receipt.tradeTime ?? _nowTradeTime(),
                    billType: receipt.billType ?? 7,
                    amount: receipt.displayAmount ?? DecimalMoney.zero,
                    currencyCode:
                        receipt.currencyCode ?? state.bookBaseCurrency,
                    confirm: false,
                  ),
            ),
          );
        }
      } on Object catch (e) {
        if (!isClosed) {
          emit(state.copyWith(isLoadingReceiptDetail: false));
          _emitBlockedToast('加载单据待确认分录 #$targetBillId 失败：$e');
        }
      }
      return;
    }

    coordinationCubit?.requestNavigateToBillStream(
      bookId: targetBookId,
      presetFilter: BillStreamFilterQuery.initial,
      focusBillId: targetBillId,
      openDetailSheet: true,
      sourceLabel: '入账回执 #$targetBillId',
    );
  }

  void closeInspectedReceiptDetail() {
    if (state.inspectedReceiptDetailBill != null) {
      emit(state.copyWith(inspectedReceiptDetailBill: null));
    }
  }

  void _emitBlockedToast(
    String rawMessage, {
    MaskedToastSeverity severity = MaskedToastSeverity.warning,
  }) {
    toastController?.show(rawMessage, severity: severity);
  }

  static String _inferOrderActionCodeFromBill(FortuneBillDto bill) {
    return switch (bill.billType) {
      7 => 'ADVANCE',
      8 => 'REIMBURSE',
      9 => 'LOAN_OUT',
      10 => 'LOAN_RECOVER',
      11 => 'LOAN_IN',
      12 => 'LOAN_REPAY',
      1 when bill.accountId == null => 'WRITE_OFF',
      2 when bill.accountId == null => 'WRITE_OFF',
      2 => 'INTEREST_IN',
      1 => 'FEE',
      _ => BillTypeCapability.registry[bill.billType]?.enumCode ?? '',
    };
  }

  static (
    bool,
    String,
    DecimalMoney?,
    int?,
    String,
    bool,
    String,
    DecimalMoney?,
    int?,
    String,
    int,
    List<QuickAddExtraItemDraft>?,
  ) _hydrateExtrasFromBill(
    FortuneBillDto bill, {
    required bool preserveUntouchedFlag,
  }) {
    if (bill.extras.isEmpty) {
      return (false, '', null, null, '', false, '', null, null, '', 1, null);
    }

    final List<BillExtraItemDto> discounts = bill.extras
        .where((BillExtraItemDto e) => e.isDiscount)
        .toList(growable: false);
    final List<BillExtraItemDto> fees = bill.extras
        .where((BillExtraItemDto e) => e.isFee)
        .toList(growable: false);

    final int side = bill.extras.first.accountSide == 2 ? 2 : 1;

    if (discounts.length <= 1 && fees.length <= 1) {
      final BillExtraItemDto? d = discounts.isNotEmpty ? discounts.first : null;
      final BillExtraItemDto? f = fees.isNotEmpty ? fees.first : null;
      return (
        d != null,
        d == null
            ? ''
            : (preserveUntouchedFlag
                  ? d.amount.toWirePreservingHistoricalScale()
                  : d.amount.toWireFixed2()),
        preserveUntouchedFlag ? d?.amount : null,
        d?.categoryId,
        d?.remark ?? '',
        f != null,
        f == null
            ? ''
            : (preserveUntouchedFlag
                  ? f.amount.toWirePreservingHistoricalScale()
                  : f.amount.toWireFixed2()),
        preserveUntouchedFlag ? f?.amount : null,
        f?.categoryId,
        f?.remark ?? '',
        side,
        null,
      );
    }

    final List<QuickAddExtraItemDraft> explicit = bill.extras
        .map(
          (BillExtraItemDto e) => QuickAddExtraItemDraft(
            extraId: e.extraId,
            extraType: e.extraType,
            rawExpression: preserveUntouchedFlag
                ? e.amount.toWirePreservingHistoricalScale()
                : e.amount.toWireFixed2(),
            accountSide: e.accountSide ?? 1,
            categoryId: e.categoryId,
            remark: e.remark,
            originalHistoricalAmount: preserveUntouchedFlag ? e.amount : null,
            isAmountTouched: !preserveUntouchedFlag,
          ),
        )
        .toList(growable: false);

    return (
      discounts.isNotEmpty,
      discounts.isNotEmpty ? discounts.first.amount.toWireFixed2() : '',
      null,
      discounts.isNotEmpty ? discounts.first.categoryId : null,
      '',
      fees.isNotEmpty,
      fees.isNotEmpty ? fees.first.amount.toWireFixed2() : '',
      null,
      fees.isNotEmpty ? fees.first.categoryId : null,
      '',
      side,
      explicit,
    );
  }

  @override
  Future<void> close() async {
    await _scopeSubscription?.cancel();
    await super.close();
  }
}

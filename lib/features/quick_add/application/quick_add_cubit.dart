import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/components/masked_toast_overlay.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/quick_add/data/quick_add_draft_and_recovery_models.dart';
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
    this.attachmentLoadError,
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
    this.inspectedReceiptOrderContext,
    this.isLoadingReceiptDetail = false,
    this.isConfirmingReceiptEntry = false,
    this.isOrderPickerExpanded = false,
    this.availableOrderOptions = const <FinanceOrderQuickAddContextDto>[],
    this.isLoadingOrderOptions = false,
    this.selectedBillId,
    this.companionFocus = QuickAddCompanionFocus.inspect,
    this.isVisitorDraftFrozen = false,
    this.draftLifecycleState = DraftSlotLifecycleState.slotEmpty,
    this.currentBookCreateDraft,
    this.currentBookEditDraft,
    this.allUserDrafts = const <EncryptedDraftRecord>[],
    this.restoredFromDraftSlotKey,
    this.homingPrecheckFailures = const <HomingPrecheckFailureItem>[],
    this.overwriteArbitration,
    this.previewingFrozenDraftSlot,
    this.lastCopiedFrozenDraftMemo,
    this.activePendingSubmission,
    this.pendingRecoveryStage = PendingRecoveryStage.none,
    this.pendingStatusMessage,
    this.requiresLegacyDuplicateRiskAck = false,
    this.lastReplayLifecycleHeader,
    this.replayLifecycleBannerMessage,
    this.activeOrderCasConflict,
    this.pendingConflictBizCode,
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
  final String? attachmentLoadError;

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

  /// 点击唯一回执卡「查看此笔流水」命中 `confirm == false` 待确认单据分录时查询到的 `#billId` 详情快照与父单据快照。
  final FortuneBillDto? inspectedReceiptDetailBill;
  final FinanceOrderQuickAddContextDto? inspectedReceiptOrderContext;
  final bool isLoadingReceiptDetail;
  final bool isConfirmingReceiptEntry;

  /// 未预绑单据打开记账台时的进行中单据选择器与原位快捷立项状态（`GET /{bookId}/options?billType=...&pageSize=50`）。
  final bool isOrderPickerExpanded;
  final List<FinanceOrderQuickAddContextDto> availableOrderOptions;
  final bool isLoadingOrderOptions;

  /// 冷启动宽屏空选驻留契约（《卷 A-02 §4.3 #1》）：初始强制 `selectedBillId == null` 且 `companionFocus == inspect`。
  final int? selectedBillId;
  final QuickAddCompanionFocus companionFocus;

  /// `G-M3-03` 五元组双槽加密草稿、访客只读冻结、不透明覆盖仲裁与四项归航预检状态。
  final bool isVisitorDraftFrozen;
  final DraftSlotLifecycleState draftLifecycleState;
  final EncryptedDraftRecord? currentBookCreateDraft;
  final EncryptedDraftRecord? currentBookEditDraft;
  final List<EncryptedDraftRecord> allUserDrafts;
  final DraftSlotKey? restoredFromDraftSlotKey;
  final List<HomingPrecheckFailureItem> homingPrecheckFailures;
  final QuickAddOverwriteArbitrationRequest? overwriteArbitration;
  final DraftSlotKey? previewingFrozenDraftSlot;
  final String? lastCopiedFrozenDraftMemo;

  /// `G-M3-04` 弱网超时未决提交持久化锁与 `X-Fortune-Bill-Lifecycle` 删后三态回执提示。
  final PendingSubmissionRecord? activePendingSubmission;
  final PendingRecoveryStage pendingRecoveryStage;
  final String? pendingStatusMessage;
  final bool requiresLegacyDuplicateRiskAck;
  final BillLifecycleHeader? lastReplayLifecycleHeader;
  final String? replayLifecycleBannerMessage;

  /// `G-M4-03` 单据 V2 `30011` 动态 `v{N} -> v{N+1}` 乐观锁差异复核快照与 `30016` 载荷冲突码。
  final FinanceOrderCasConflictCompareDto? activeOrderCasConflict;
  final int? pendingConflictBizCode;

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

  /// 是否存在归航预检失效绯红锁、弱网未决提交持久化锁、访客冻结、撤权账户原位硬锁或 `WRITE_OFF` 未填必填原因。
  bool get isCommitHardDisabled {
    if (isSubmitting) {
      return true;
    }
    if (homingPrecheckFailures.isNotEmpty) {
      return true;
    }
    if (activePendingSubmission != null || activeOrderCasConflict != null) {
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

  /// 【UI-P6A 规格 1.1】记账台主提交按钮（键盘右下角「完成入账」与收起态底栏「完成入账」）前置防呆就绪态：
  /// - 保持 [isCommitHardDisabled] 纯粹表达领域硬锁（兼容 G-M3-02 WRITE_OFF 等状态机断言）；
  /// - 当算式/金额求值结果 == 0（空态、零值或语法非法），或已加载会话下缺少必选账户/分类时返回 `false`，
  ///   使提交键呈现柔和低对比禁用视觉态，有效非零金额且必填项就绪后立即点亮为品牌蓝。
  bool isCommitReady({required bool hasAuthenticatedSession}) {
    if (isCommitHardDisabled) {
      return false;
    }
    // 【UI-P8 修复 4 数据安全门禁】服务端 `PUT /fortune/bill/modify` 会按 Multipart `files` 全量重建附件，
    // 编辑态在历史附件异步拉取未完成或拉取失败尚未重试成功前，硬禁用底部「保存修改」以防误清空原有票据。
    if (isEditMode && (isLoadingAttachments || attachmentLoadError != null)) {
      return false;
    }
    if (!capability.requiresEmptyCategoryPair && isMultiSplitMode) {
      if (splitRows.isEmpty) {
        return false;
      }
      DecimalMoney total = DecimalMoney.zero;
      for (final QuickAddSplitRowDraft row in splitRows) {
        final DecimalMoney? rowMoney = row.tryEvaluateMoney(_evaluator);
        if (rowMoney == null || !rowMoney.isPositive) {
          return false;
        }
        if ((hasAuthenticatedSession || dictionaries.categories.isNotEmpty) &&
            (row.categoryId == null || row.categoryId! <= 0)) {
          return false;
        }
        total = total + rowMoney;
      }
      if (total.isZero) {
        return false;
      }
    } else {
      final DecimalMoney? evaluatedMain;
      if (isEditMode &&
          !isMainAmountTouched &&
          untouchedMainHistoricalAmount != null) {
        evaluatedMain = untouchedMainHistoricalAmount;
      } else {
        final ExpressionEvalResult evalRes = _evaluator.evaluate(mainExpression);
        if (!evalRes.isSuccess) {
          return false;
        }
        evaluatedMain = evalRes.roundedMoney;
      }
      if (evaluatedMain == null || evaluatedMain.isZero) {
        return false;
      }
      if (!capability.requiresEmptyCategoryPair &&
          billType != 3 &&
          (hasAuthenticatedSession || dictionaries.categories.isNotEmpty) &&
          (selectedPrimaryCategoryId == null ||
              selectedPrimaryCategoryId! <= 0)) {
        return false;
      }
    }

    if (!isWriteOffAction && (hasAuthenticatedSession || accountsLoaded)) {
      if (selectedAccountId == null || selectedAccountId! <= 0) {
        return false;
      }
      if (billType == 3 &&
          (selectedToAccountId == null ||
              selectedToAccountId! <= 0 ||
              selectedToAccountId == selectedAccountId)) {
        return false;
      }
    }
    return true;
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
    Object? attachmentLoadError = _unset,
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
    Object? inspectedReceiptOrderContext = _unset,
    bool? isLoadingReceiptDetail,
    bool? isConfirmingReceiptEntry,
    bool? isOrderPickerExpanded,
    List<FinanceOrderQuickAddContextDto>? availableOrderOptions,
    bool? isLoadingOrderOptions,
    Object? selectedBillId = _unset,
    QuickAddCompanionFocus? companionFocus,
    bool? isVisitorDraftFrozen,
    DraftSlotLifecycleState? draftLifecycleState,
    Object? currentBookCreateDraft = _unset,
    Object? currentBookEditDraft = _unset,
    List<EncryptedDraftRecord>? allUserDrafts,
    Object? restoredFromDraftSlotKey = _unset,
    List<HomingPrecheckFailureItem>? homingPrecheckFailures,
    Object? overwriteArbitration = _unset,
    Object? previewingFrozenDraftSlot = _unset,
    Object? lastCopiedFrozenDraftMemo = _unset,
    Object? activePendingSubmission = _unset,
    PendingRecoveryStage? pendingRecoveryStage,
    Object? pendingStatusMessage = _unset,
    bool? requiresLegacyDuplicateRiskAck,
    Object? lastReplayLifecycleHeader = _unset,
    Object? replayLifecycleBannerMessage = _unset,
    Object? activeOrderCasConflict = _unset,
    Object? pendingConflictBizCode = _unset,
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
      attachmentLoadError: identical(attachmentLoadError, _unset)
          ? this.attachmentLoadError
          : attachmentLoadError as String?,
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
      inspectedReceiptOrderContext:
          identical(inspectedReceiptOrderContext, _unset)
              ? this.inspectedReceiptOrderContext
              : inspectedReceiptOrderContext as FinanceOrderQuickAddContextDto?,
      isLoadingReceiptDetail:
          isLoadingReceiptDetail ?? this.isLoadingReceiptDetail,
      isConfirmingReceiptEntry:
          isConfirmingReceiptEntry ?? this.isConfirmingReceiptEntry,
      isOrderPickerExpanded:
          isOrderPickerExpanded ?? this.isOrderPickerExpanded,
      availableOrderOptions:
          availableOrderOptions ?? this.availableOrderOptions,
      isLoadingOrderOptions:
          isLoadingOrderOptions ?? this.isLoadingOrderOptions,
      selectedBillId: identical(selectedBillId, _unset)
          ? this.selectedBillId
          : selectedBillId as int?,
      companionFocus: companionFocus ?? this.companionFocus,
      isVisitorDraftFrozen: isVisitorDraftFrozen ?? this.isVisitorDraftFrozen,
      draftLifecycleState: draftLifecycleState ?? this.draftLifecycleState,
      currentBookCreateDraft: identical(currentBookCreateDraft, _unset)
          ? this.currentBookCreateDraft
          : currentBookCreateDraft as EncryptedDraftRecord?,
      currentBookEditDraft: identical(currentBookEditDraft, _unset)
          ? this.currentBookEditDraft
          : currentBookEditDraft as EncryptedDraftRecord?,
      allUserDrafts: allUserDrafts ?? this.allUserDrafts,
      restoredFromDraftSlotKey: identical(restoredFromDraftSlotKey, _unset)
          ? this.restoredFromDraftSlotKey
          : restoredFromDraftSlotKey as DraftSlotKey?,
      homingPrecheckFailures:
          homingPrecheckFailures ?? this.homingPrecheckFailures,
      overwriteArbitration: identical(overwriteArbitration, _unset)
          ? this.overwriteArbitration
          : overwriteArbitration as QuickAddOverwriteArbitrationRequest?,
      previewingFrozenDraftSlot: identical(previewingFrozenDraftSlot, _unset)
          ? this.previewingFrozenDraftSlot
          : previewingFrozenDraftSlot as DraftSlotKey?,
      lastCopiedFrozenDraftMemo: identical(lastCopiedFrozenDraftMemo, _unset)
          ? this.lastCopiedFrozenDraftMemo
          : lastCopiedFrozenDraftMemo as String?,
      activePendingSubmission: identical(activePendingSubmission, _unset)
          ? this.activePendingSubmission
          : activePendingSubmission as PendingSubmissionRecord?,
      pendingRecoveryStage: pendingRecoveryStage ?? this.pendingRecoveryStage,
      pendingStatusMessage: identical(pendingStatusMessage, _unset)
          ? this.pendingStatusMessage
          : pendingStatusMessage as String?,
      requiresLegacyDuplicateRiskAck:
          requiresLegacyDuplicateRiskAck ?? this.requiresLegacyDuplicateRiskAck,
      lastReplayLifecycleHeader: identical(lastReplayLifecycleHeader, _unset)
          ? this.lastReplayLifecycleHeader
          : lastReplayLifecycleHeader as BillLifecycleHeader?,
      replayLifecycleBannerMessage:
          identical(replayLifecycleBannerMessage, _unset)
              ? this.replayLifecycleBannerMessage
              : replayLifecycleBannerMessage as String?,
      activeOrderCasConflict: identical(activeOrderCasConflict, _unset)
          ? this.activeOrderCasConflict
          : activeOrderCasConflict as FinanceOrderCasConflictCompareDto?,
      pendingConflictBizCode: identical(pendingConflictBizCode, _unset)
          ? this.pendingConflictBizCode
          : pendingConflictBizCode as int?,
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
        attachmentLoadError,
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
        inspectedReceiptOrderContext,
        isLoadingReceiptDetail,
        isConfirmingReceiptEntry,
        isOrderPickerExpanded,
        availableOrderOptions,
        isLoadingOrderOptions,
        selectedBillId,
        companionFocus,
        isVisitorDraftFrozen,
        draftLifecycleState,
        currentBookCreateDraft,
        currentBookEditDraft,
        allUserDrafts,
        restoredFromDraftSlotKey,
        homingPrecheckFailures,
        overwriteArbitration,
        previewingFrozenDraftSlot,
        lastCopiedFrozenDraftMemo,
        activePendingSubmission,
        pendingRecoveryStage,
        pendingStatusMessage,
        requiresLegacyDuplicateRiskAck,
        lastReplayLifecycleHeader,
        replayLifecycleBannerMessage,
        activeOrderCasConflict,
        pendingConflictBizCode,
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
    this.scopeGovernanceLookupPort,
    this.filePickerPort,
    this.preferencesDriver,
    this.secureVault,
    EncryptedDraftAndPendingStore? encryptedStore,
    this.receiptOwnerCubit,
    this.coordinationCubit,
    this.toastController,
    this.utcNowProvider,
    this.localWallClockUtcProvider,
    this.clockTrackerProvider,
    this.nodeBaselineProvider,
  })  : _encryptedStore = encryptedStore ??
            (preferencesDriver != null && secureVault != null
                ? EncryptedDraftAndPendingStore(
                    preferencesDriver: preferencesDriver,
                    keyringStore: DraftKeyringStore(secureVault: secureVault),
                  )
                : null),
        _lastObservedSessionEpoch =
            activeScopeCubit.state.snapshot.sessionEpoch,
        _lastObservedMasterDataMutationCounter =
            coordinationCubit?.state.masterDataMutationCounter ?? 0,
        super(
          QuickAddState(
            bookId: activeScopeCubit.state.snapshot.bookId ?? 0,
            groupId: activeScopeCubit.state.snapshot.groupId ?? 0,
            bookBaseCurrency: activeScopeCubit.state.snapshot.baseCurrency,
            isVisitorDraftFrozen:
                activeScopeCubit.state.groupRole == GroupRole.visitor,
            tradeTime: ServerClockFormatter.formatNowInServerTimezone(
              serverTimezone: activeScopeCubit.state.snapshot.serverTimezone,
              utcInstantOverride: utcNowProvider?.call(),
            ),
          ),
        ) {
    _scopeSubscription = activeScopeCubit.stream.listen(_onActiveScopeChanged);
    _coordSubscription =
        coordinationCubit?.stream.listen(_onCoordinationStateChanged);
    final RequestScopeSnapshot snap = activeScopeCubit.state.snapshot;
    if (snap.hasAuthenticatedSession && (snap.bookId ?? 0) > 0) {
      unawaited(refreshBookAndGroupMetadata());
      unawaited(reloadEncryptedDraftsAndPendingState());
    }
  }

  final QuickAddApiService apiService;

  /// 【工程约束 / 防误报】仅在已建立受认证 API 会话时开放普通流水手动关联单据选择器：
  /// 离线冷启动与纯壳层姿态测试下无法拉取 `/fortune/finance/order/v2/{bookId}/options`，
  /// 同时保证 `P01..P06` 跨姿态切换时底部辅助胶囊条行高与滚动偏移严格恒定（`G-M1-02`）。
  bool get canBindOrderInWorkbench => apiService.hasActiveClient;
  final ActiveScopeCubit activeScopeCubit;
  final BookFilterDictionariesLookupPort dictionariesLookupPort;
  final GroupQuickAddAccountsLookupPort accountsLookupPort;
  final FxReferenceRateLookupPort? fxRateLookupPort;
  final GroupBookScopeGovernanceLookupPort? scopeGovernanceLookupPort;
  final FilePickerPort? filePickerPort;
  final LegacyPreferencesDriver? preferencesDriver;
  final SecureVaultPort? secureVault;
  final EncryptedDraftAndPendingStore? _encryptedStore;
  final ReceiptOwnerCubit? receiptOwnerCubit;
  final BillStreamCoordinationCubit? coordinationCubit;
  final MaskedToastController? toastController;
  final DateTime Function()? utcNowProvider;
  final DateTime Function()? localWallClockUtcProvider;
  final TrustedServerClockTracker? Function()? clockTrackerProvider;
  final ServerNodeBaselineInfo? Function()? nodeBaselineProvider;

  EncryptedDraftAndPendingStore? get encryptedDraftAndPendingStore =>
      _encryptedStore;

  static const QuickAddCommandBuilder _commandBuilder =
      QuickAddCommandBuilder();
  static const BillAttachmentValidator _attachmentValidator =
      BillAttachmentValidator();
  static const DualPartPayloadHasher _dualHasher = DualPartPayloadHasher();
  static const QuickAddHomingPreflightEvaluator _homingEvaluator =
      QuickAddHomingPreflightEvaluator();

  final AsyncMutex _submitMutex = AsyncMutex();
  StreamSubscription<ActiveScopeState>? _scopeSubscription;
  StreamSubscription<BillStreamCoordinationState>? _coordSubscription;
  bool _suppressScopeResetDuringHoming = false;
  int _lastObservedSessionEpoch;
  int _lastObservedMasterDataMutationCounter;
  int _metadataRefreshSeq = 0;
  int _splitRowSeed = 1;

  void _onActiveScopeChanged(ActiveScopeState nextScope) {
    final RequestScopeSnapshot snap = nextScope.snapshot;
    receiptOwnerCubit?.clearOnScopeChanged(snap);
    final bool sessionChanged = !snap.hasAuthenticatedSession ||
        snap.sessionEpoch != _lastObservedSessionEpoch;
    _lastObservedSessionEpoch = snap.sessionEpoch;
    if (_suppressScopeResetDuringHoming) {
      return;
    }
    final int nextBookId = snap.bookId ?? 0;
    final int nextGroupId = snap.groupId ?? 0;
    final bool nextVisitor = nextScope.groupRole == GroupRole.visitor;
    if (sessionChanged ||
        nextBookId != state.bookId ||
        nextGroupId != state.groupId) {
      final QuickAddStickyMemory keptSticky =
          !sessionChanged && state.stickyMemory.bookId == nextBookId
              ? state.stickyMemory
              : QuickAddStickyMemory.empty;
      emit(
        QuickAddState(
          bookId: nextBookId,
          groupId: nextGroupId,
          bookBaseCurrency: snap.baseCurrency,
          isVisitorDraftFrozen: nextVisitor,
          stickyMemory: keptSticky,
          tradeTime: _nowTradeTime(),
          controllerSyncNonce: state.controllerSyncNonce + 1,
        ),
      );
      if (snap.hasAuthenticatedSession && nextBookId > 0) {
        unawaited(refreshBookAndGroupMetadata());
        unawaited(reloadEncryptedDraftsAndPendingState());
      }
      return;
    }
    if (nextVisitor != state.isVisitorDraftFrozen ||
        snap.baseCurrency != state.bookBaseCurrency) {
      final bool hasStoredDraft = state.currentBookCreateDraft != null ||
          state.currentBookEditDraft != null ||
          state.allUserDrafts.isNotEmpty;
      final DraftSlotLifecycleState nextDraftLife =
          nextVisitor != state.isVisitorDraftFrozen
              ? (nextVisitor
                  ? (hasStoredDraft
                      ? DraftSlotLifecycleState.visitorFrozenReadOnly
                      : DraftSlotLifecycleState.slotEmpty)
                  : (hasStoredDraft
                      ? DraftSlotLifecycleState.slotStoredActive
                      : DraftSlotLifecycleState.slotEmpty))
              : state.draftLifecycleState;
      emit(
        state.copyWith(
          bookBaseCurrency: snap.baseCurrency,
          isVisitorDraftFrozen: nextVisitor,
          draftLifecycleState: nextDraftLife,
          overwriteArbitration:
              nextVisitor ? null : state.overwriteArbitration,
        ),
      );
    }
    // 【工程约束 / 防误报】同 (sessionEpoch, groupId, bookId) 下的作用域广播：
    // 1. 切入 visitor 只读态时严禁发起后台元数据网络请求，严格保护 G-M3-03 冻结草稿与 G-M3-05 零发包门禁；
    // 2. 若初始会话阶段 groupRole 尚未水合（null -> owner/actor）或首轮拉取失败导致 !accountsLoaded，立即补拉元数据。
    if (snap.hasAuthenticatedSession &&
        nextBookId > 0 &&
        nextScope.groupRole != null &&
        !nextVisitor &&
        !state.accountsLoaded &&
        !state.isLoadingMetadata) {
      unawaited(refreshBookAndGroupMetadata());
    }
  }

  void _onCoordinationStateChanged(BillStreamCoordinationState coord) {
    if (coord.masterDataMutationCounter !=
        _lastObservedMasterDataMutationCounter) {
      _lastObservedMasterDataMutationCounter = coord.masterDataMutationCounter;
      final RequestScopeSnapshot snap = activeScopeCubit.state.snapshot;
      final int currentBookId = snap.bookId ?? state.bookId;
      final int currentGroupId = snap.groupId ?? state.groupId;
      final bool matchesGroup = coord.lastMasterDataGroupId == null ||
          coord.lastMasterDataGroupId == currentGroupId;
      final bool matchesBook = coord.lastMasterDataBookId == null ||
          coord.lastMasterDataBookId == currentBookId;
      if (snap.hasAuthenticatedSession &&
          activeScopeCubit.state.groupRole != GroupRole.visitor &&
          currentBookId > 0 &&
          matchesGroup &&
          matchesBook) {
        final Set<int> inspectIds = <int>{
          if (state.selectedAccountId != null && state.selectedAccountId! > 0)
            state.selectedAccountId!,
          if (state.selectedToAccountId != null &&
              state.selectedToAccountId! > 0)
            state.selectedToAccountId!,
        };
        unawaited(refreshBookAndGroupMetadata(inspectAccountIds: inspectIds));
      }
    }
    final WeakNetManualResolutionCommand? cmd =
        coord.pendingWeakNetResolutionCommand;
    if (cmd == null) {
      return;
    }
    coordinationCubit?.consumeWeakNetResolutionCommand(cmd.commandNonce);
    if (cmd.action ==
        WeakNetManualResolutionAction.confirmedRecordedClearOnly) {
      unawaited(confirmPendingRecordedAndClearOnly(slotKey: cmd.slotKey));
    } else {
      unawaited(
        confirmPendingUnrecordedAndUnlockForResubmit(
          legacyDuplicateRiskAcknowledged: cmd.legacyDuplicateRiskAcknowledged,
          slotKey: cmd.slotKey,
        ),
      );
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
  ///
  /// 【工程约束 / 防误报】
  /// 冷启动（`AppBootstrapCoordinator`）与登录水合期间，`GroupsBooksCubit.reloadAll()` 的
  /// `needsInitialSessionBroadcast` 会对**同一 `(sessionEpoch, groupId, bookId)`** 再次调用
  /// `switchActiveBookScope` 递增 `scopeRevision`（用于驱动 `AccountsCubit` / `DictionariesCubit` 首轮加载）。
  /// 因此完成态校验必须锚定 `(sessionEpoch, targetGroupId, targetBookId)` 业务作用域等价性与本机单调序号
  /// `_metadataRefreshSeq`，绝不能因同账本 `scopeRevision` 递增而静默丢弃已返回的账户与字典快照。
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
    final GroupRole? initialGroupRole = scopeState.groupRole;
    final int refreshSeq = ++_metadataRefreshSeq;

    emit(
      state.copyWith(
        bookId: targetBookId,
        groupId: targetGroupId,
        bookBaseCurrency: snap.baseCurrency,
        isLoadingMetadata: true,
      ),
    );

    BookFilterDictionariesSnapshot? fetchedDicts;
    GroupQuickAddAccountsSnapshot? fetchedAccs;

    try {
      fetchedDicts = await dictionariesLookupPort.fetchBookFilterDictionaries(
        bookId: targetBookId,
        authorizer: scopeState.authorizer,
        targetGroupRole: scopeState.groupRole,
      );
    } on Object {
      // 保留既有字典缓存优雅降级
    }

    if (targetGroupId > 0) {
      final ActiveScopeState currentScope = activeScopeCubit.state;
      final RequestScopeSnapshot currentSnap = currentScope.snapshot;
      final bool stillSameGroupInEpoch = currentSnap.hasAuthenticatedSession &&
          activeScopeCubit.isCurrentSessionEpoch(expectedEpoch) &&
          (currentSnap.groupId ?? 0) == targetGroupId;
      final ActiveScopeState effectiveAccScope =
          stillSameGroupInEpoch ? currentScope : scopeState;
      try {
        fetchedAccs = await accountsLookupPort.fetchQuickAddAccountsSnapshot(
          groupId: targetGroupId,
          authorizer: effectiveAccScope.authorizer,
          targetGroupRole: effectiveAccScope.groupRole,
          inspectAccountIds: inspectAccountIds,
        );
      } on Object {
        // 保留既有账户缓存
      }
    }
    final bool didLoadAccs = fetchedAccs != null;

    if (isClosed || refreshSeq != _metadataRefreshSeq) {
      return;
    }

    final ActiveScopeState latestScope = activeScopeCubit.state;
    final RequestScopeSnapshot latestSnap = latestScope.snapshot;
    final bool sameActiveBookScope = latestSnap.hasAuthenticatedSession &&
        activeScopeCubit.isCurrentSessionEpoch(expectedEpoch) &&
        (latestSnap.bookId ?? 0) == targetBookId &&
        (latestSnap.groupId ?? 0) == targetGroupId;

    if (!sameActiveBookScope) {
      if (state.isLoadingMetadata &&
          state.bookId == targetBookId &&
          state.groupId == targetGroupId) {
        emit(state.copyWith(isLoadingMetadata: false));
      }
      return;
    }

    // 若本次拉取启动时 groupRole 尚未水合（null 导致前置 RBAC 拦截），而完成时同作用域已水合为非访客角色，立即补拉一次。
    if (!didLoadAccs &&
        initialGroupRole == null &&
        latestScope.groupRole != null &&
        latestScope.groupRole != GroupRole.visitor) {
      await refreshBookAndGroupMetadata(inspectAccountIds: inspectAccountIds);
      return;
    }

    QuickAddState updated = state.copyWith(
      bookBaseCurrency: latestSnap.baseCurrency,
      dictionaries: fetchedDicts ?? state.dictionaries,
      accountsSnapshot: fetchedAccs ?? state.accountsSnapshot,
      accountsLoaded: didLoadAccs || state.accountsLoaded,
      isLoadingMetadata: false,
    );

    // 仅在纯净新建态且尚未落笔编辑/恢复草稿时自动对齐合规默认项；
    // 若用户在资产中心停用或关闭了当前未落笔表单的默认预选账户/分类，自动轮转至剩余首个合规项；
    // 已输入金额/备注、编辑态与复制态严禁静默改写原绑定账户（确保撤权账户 100% 原位绯红保留！）。
    if (updated.sessionMode == QuickAddSessionMode.cleanCreate &&
        updated.restoredFromDraftSlotKey == null &&
        updated.homingPrecheckFailures.isEmpty) {
      final bool isUntouchedCompose = updated.mainExpression.trim().isEmpty &&
          updated.remark.trim().isEmpty &&
          updated.customTitle.trim().isEmpty &&
          !updated.isMultiSplitMode;
      if (isUntouchedCompose) {
        final bool primaryAccIneligible = updated.selectedAccountId != null &&
            !updated.eligiblePrimaryAccounts.any(
              (EnabledAccountOptionDto a) =>
                  a.accountId == updated.selectedAccountId,
            );
        final bool targetAccIneligible = updated.billType == 3 &&
            updated.selectedToAccountId != null &&
            !updated.eligibleTransferTargetAccounts.any(
              (EnabledAccountOptionDto a) =>
                  a.accountId == updated.selectedToAccountId,
            );
        final bool primaryCatIneligible =
            !updated.capability.requiresEmptyCategoryPair &&
                updated.selectedPrimaryCategoryId != null &&
                !updated.eligibleCategories.any(
                  (FilterDictionaryOptionDto c) =>
                      c.id == updated.selectedPrimaryCategoryId,
                );
        if (primaryAccIneligible ||
            targetAccIneligible ||
            primaryCatIneligible) {
          updated = updated.copyWith(
            selectedAccountId:
                primaryAccIneligible ? null : updated.selectedAccountId,
            fallbackAccountName:
                primaryAccIneligible ? '' : updated.fallbackAccountName,
            fallbackAccountCurrency:
                primaryAccIneligible ? '' : updated.fallbackAccountCurrency,
            selectedToAccountId:
                targetAccIneligible ? null : updated.selectedToAccountId,
            fallbackToAccountName:
                targetAccIneligible ? '' : updated.fallbackToAccountName,
            fallbackToAccountCurrency:
                targetAccIneligible ? '' : updated.fallbackToAccountCurrency,
            selectedPrimaryCategoryId: primaryCatIneligible
                ? null
                : updated.selectedPrimaryCategoryId,
            selectedPrimaryCategoryName: primaryCatIneligible
                ? ''
                : updated.selectedPrimaryCategoryName,
          );
        }
      }
      updated = _applyDefaultSelectionsForCleanCreate(updated);
    }
    emit(updated);
    await _refreshFxRateIfNeeded();
  }

  /// 【UI-P6A 规格 1.1】记账台 0 账户直通新建资金账户成功后，刷新当前分组可用账户快照并将新账户自动选中回填至当前记账单。
  Future<void> reloadAccountsAndSelectCreated({
    required int createdAccountId,
    bool asTransferTarget = false,
  }) async {
    final ActiveScopeState scopeState = activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    final int targetGroupId = snap.groupId ?? state.groupId;
    GroupQuickAddAccountsSnapshot loadedAccs = state.accountsSnapshot;
    bool didLoadAccs = state.accountsLoaded;

    if (snap.hasAuthenticatedSession && targetGroupId > 0) {
      try {
        loadedAccs = await accountsLookupPort.fetchQuickAddAccountsSnapshot(
          groupId: targetGroupId,
          authorizer: scopeState.authorizer,
          targetGroupRole: scopeState.groupRole,
          inspectAccountIds: <int>{createdAccountId},
        );
        didLoadAccs = true;
      } on Object {
        // 保留既有缓存
      }
    }

    if (isClosed) {
      return;
    }

    int? nextPrimaryId = state.selectedAccountId;
    int? nextToId = state.selectedToAccountId;
    if (asTransferTarget && state.billType == 3) {
      nextToId = createdAccountId;
    } else {
      nextPrimaryId = createdAccountId;
      if (state.billType == 3 &&
          (nextToId == null || nextToId == createdAccountId)) {
        nextToId = null;
        for (final EnabledAccountOptionDto opt in loadedAccs.enabledAccounts) {
          if (opt.accountId != createdAccountId && opt.canTransferIn) {
            nextToId = opt.accountId;
            break;
          }
        }
      }
    }

    emit(
      state.copyWith(
        accountsSnapshot: loadedAccs,
        accountsLoaded: didLoadAccs,
        selectedAccountId: nextPrimaryId,
        fallbackAccountName: '',
        fallbackAccountCurrency: '',
        selectedToAccountId: state.billType == 3 ? nextToId : null,
        fallbackToAccountName:
            (asTransferTarget && state.billType == 3) ? '' : state.fallbackToAccountName,
        fallbackToAccountCurrency:
            (asTransferTarget && state.billType == 3) ? '' : state.fallbackToAccountCurrency,
        inlineValidationError: null,
      ),
    );
    await _refreshFxRateIfNeeded();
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
      if (state.isCopyMode || state.orderContext == null) {
        _emitBlockedToast('单据分录模式下由单据动作决定流水类型');
        return false;
      }
      if (nextBillType == 3) {
        // 切到「转账」主动解绑关联单据并进入普通转账新建态
        final String priorExpr = state.mainExpression;
        final String priorRem = state.remark;
        final String priorTitle = state.customTitle;
        final bool priorExplicitTitle = state.hasExplicitCustomTitle;
        final bool ok = await enterCleanCreate(billType: 3);
        if (ok &&
            (priorExpr.trim().isNotEmpty ||
                priorRem.trim().isNotEmpty ||
                priorExplicitTitle)) {
          emit(
            state.copyWith(
              mainExpression:
                  priorExpr.trim().isNotEmpty ? priorExpr : state.mainExpression,
              remark: priorRem.trim().isNotEmpty ? priorRem : state.remark,
              customTitle:
                  priorExplicitTitle ? priorTitle : state.customTitle,
              hasExplicitCustomTitle:
                  priorExplicitTitle || state.hasExplicitCustomTitle,
              controllerSyncNonce: state.controllerSyncNonce + 1,
            ),
          );
        }
        return ok;
      }
      if (nextBillType == 1 || nextBillType == 2) {
        final CategoryTreeDomain targetDomain = nextBillType == 2
            ? CategoryTreeDomain.income
            : CategoryTreeDomain.expense;
        if (state.capability.categoryTreeDomain == targetDomain) {
          return true;
        }
        final FinanceOrderQuickAddContextDto ord = state.orderContext!;
        final List<OrderActionCapability> activeActions =
            OrderActionCapability.enrichAllowedActions(
          orderType: ord.orderType,
          allowedEntryActions: ord.allowedEntryActions,
          reconciliationStatus: ord.reconciliationStatus,
          pendingAmount: ord.pendingAmount,
        );
        OrderActionCapability? matched;
        for (final OrderActionCapability cap in activeActions) {
          if (cap.categoryTreeDomain == targetDomain &&
              !cap.forbidsAccountSelection) {
            matched = cap;
            break;
          }
        }
        matched ??= activeActions
            .where((OrderActionCapability c) => c.categoryTreeDomain == targetDomain)
            .firstOrNull;
        if (matched == null) {
          _emitBlockedToast(
            CompiledLocaleCatalog.t(
              'zh_CN',
              'quick_add.order_action_locked_zero_pending',
            ),
          );
          return false;
        }
        return await switchBoundOrderEntryAction(matched.actionCode);
      }
      _emitBlockedToast('单据分录模式下不支持该流水类型');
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
      final String inferredAction = sourceActionCode ??
          _inferOrderActionCodeFromBill(
            bill,
            orderType: resolvedOrderCtx.orderType,
          );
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
        isLoadingAttachments: apiService.hasActiveClient && bill.billId > 0,
        attachmentLoadError: null,
        keypadFocusSlot: QuickAddKeypadFocusSlot.mainAmount,
        inlineValidationError: null,
        controllerSyncNonce: state.controllerSyncNonce + 1,
      ),
    );

    final Set<int> inspectIds = <int>{
      if (bill.accountId != null) bill.accountId!,
      if (bill.toAccountId != null) bill.toAccountId!,
    };
    final bool shouldFetchAttachments =
        apiService.hasActiveClient && bill.billId > 0;
    await Future.wait<void>(<Future<void>>[
      refreshBookAndGroupMetadata(inspectAccountIds: inspectIds),
      if (shouldFetchAttachments)
        _fetchAndHydrateEditAttachments(
          billId: bill.billId,
          declaredHasFile: bill.hasFile,
        ),
    ]);
    return true;
  }

  /// 【UI-P8 修复 4】统一从主流水列表、账单详情或单据分录拉起编辑态时可靠拉取
  /// `GET /fortune/bill/file/{billId}/getByBillId` 历史附件，并支持失败手动重试。
  Future<bool> retryLoadExistingAttachments() async {
    final int? targetBillId = state.editingBillId;
    if (!state.isEditMode || targetBillId == null || targetBillId <= 0) {
      return false;
    }
    if (!apiService.hasActiveClient) {
      emit(
        state.copyWith(
          isLoadingAttachments: false,
          attachmentLoadError: null,
        ),
      );
      return true;
    }
    emit(
      state.copyWith(
        isLoadingAttachments: true,
        attachmentLoadError: null,
        inlineValidationError: null,
      ),
    );
    return await _fetchAndHydrateEditAttachments(
      billId: targetBillId,
      declaredHasFile: true,
    );
  }

  Future<bool> _fetchAndHydrateEditAttachments({
    required int billId,
    required bool declaredHasFile,
  }) async {
    try {
      final List<FortuneFileVo> files =
          await apiService.fetchExistingBillAttachments(
        billId: billId,
        authorizer: activeScopeCubit.authorizer,
        targetGroupRole: activeScopeCubit.state.groupRole,
      );
      if (!isClosed && state.isEditMode && state.editingBillId == billId) {
        emit(
          state.copyWith(
            existingAttachments: files
                .map(
                  (FortuneFileVo f) => RetainedExistingAttachment(vo: f),
                )
                .toList(growable: false),
            isLoadingAttachments: false,
            attachmentLoadError: null,
          ),
        );
      }
      return true;
    } on Object catch (e) {
      // 仅针对离线测试桩未注册 `/fortune/bill/file/...` 返回 404 且源流水显式 `hasFile == false` 时视作无附件；
      // 任何真实服务端异常或 `hasFile == true` 均硬锁保存按钮并提示重试，严防覆盖清空存量票据。
      final String errStr = e.toString();
      if (!declaredHasFile && errStr.contains('404')) {
        if (!isClosed && state.isEditMode && state.editingBillId == billId) {
          emit(
            state.copyWith(
              existingAttachments: const <RetainedExistingAttachment>[],
              isLoadingAttachments: false,
              attachmentLoadError: null,
            ),
          );
        }
        return true;
      }
      if (!isClosed && state.isEditMode && state.editingBillId == billId) {
        final String errMsg = '读取存量票据附件失败：$e';
        emit(
          state.copyWith(
            isLoadingAttachments: false,
            attachmentLoadError: errMsg,
            inlineValidationError: errMsg,
          ),
        );
      }
      return false;
    }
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
    if (sourceBill.orderId != null && apiService.hasActiveClient) {
      try {
        resolvedOrderCtx = await apiService.orderV2Port.fetchOrderDetail(
          bookId: sourceBill.bookId,
          orderId: sourceBill.orderId!,
          authorizer: activeScopeCubit.authorizer,
          targetGroupRole: activeScopeCubit.state.groupRole,
        );
      } on Object catch (e) {
        if (resolvedOrderCtx == null) {
          _emitBlockedToast('读取关联父单据 #${sourceBill.orderId} 失败：$e');
          return false;
        }
      }
    }

    final String candidateActionCode = sourceActionCode ??
        _inferOrderActionCodeFromBill(
          sourceBill,
          orderType: resolvedOrderCtx?.orderType,
        );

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
        attachmentLoadError: null,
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

  /// 用户直接编辑账单标题输入框（不递增 `controllerSyncNonce`，100% 保护中文 IME `composing` 未上屏区间！）。
  ///
  /// 【工程约束 / 防误报】：
  /// - 键入非空字符（含纯空格）时置 `hasExplicitCustomTitle: true`，确保纯空格提交触发契约强校提示；
  /// - 用户退格或点按 `✕` 清空至 `''` 时自动复位 `hasExplicitCustomTitle: false`，使其在入账时顺滑回退至所选分类名或「内部转账」。
  void onUserEditedCustomTitle(String nextText) {
    final bool nextExplicit = nextText.isNotEmpty;
    if (nextText == state.customTitle &&
        nextExplicit == state.hasExplicitCustomTitle) {
      return;
    }
    emit(
      state.copyWith(
        sessionMode: _nextSessionModeOnUserEdit,
        modifiedSinceCopy: _nextModifiedSinceCopy,
        customTitle: nextText,
        hasExplicitCustomTitle: nextExplicit,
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
    QuickAddState next = state.copyWith(
      sessionMode: _nextSessionModeOnUserEdit,
      modifiedSinceCopy: _nextModifiedSinceCopy,
      companionFocus: QuickAddCompanionFocus.compose,
      selectedPrimaryCategoryId: categoryId,
      selectedPrimaryCategoryName: resolvedName,
      inlineValidationError: null,
    );
    next = _recheckHomingFailuresAfterUserFix(next);
    emit(next);
  }

  Future<void> selectPrimaryAccount(int accountId) async {
    if (state.isWriteOffAction) {
      return;
    }
    final EnabledAccountOptionDto? found =
        state.accountsSnapshot.allKnownAccountsById[accountId];
    QuickAddState next = state.copyWith(
      sessionMode: _nextSessionModeOnUserEdit,
      modifiedSinceCopy: _nextModifiedSinceCopy,
      companionFocus: QuickAddCompanionFocus.compose,
      selectedAccountId: accountId,
      fallbackAccountName: found?.accountName ?? '',
      fallbackAccountCurrency: found?.currencyCode ?? '',
      inlineValidationError: null,
    );
    next = _recheckHomingFailuresAfterUserFix(next);
    emit(next);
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
    next = _recheckHomingFailuresAfterUserFix(next);
    emit(next);
  }

  /// 一键互换转账模式下的转出账户与转入目标账户（同步重算跨币种侧锁与参考汇率）。
  void swapTransferAccounts() {
    if (state.billType != 3) {
      return;
    }
    final int? prevFrom = state.selectedAccountId;
    final String prevFromName = state.fallbackAccountName;
    final String prevFromCurr = state.fallbackAccountCurrency;
    final int? prevTo = state.selectedToAccountId;
    final String prevToName = state.fallbackToAccountName;
    final String prevToCurr = state.fallbackToAccountCurrency;

    QuickAddState next = state.copyWith(
      sessionMode: _nextSessionModeOnUserEdit,
      modifiedSinceCopy: _nextModifiedSinceCopy,
      selectedAccountId: prevTo,
      fallbackAccountName: prevToName,
      fallbackAccountCurrency: prevToCurr,
      selectedToAccountId: prevFrom,
      fallbackToAccountName: prevFromName,
      fallbackToAccountCurrency: prevFromCurr,
      inlineValidationError: null,
    );
    if (next.isCrossCurrencyTransferSideLocked &&
        next.transferExtraAccountSide != 1) {
      next = next.copyWith(transferExtraAccountSide: 1);
    }
    next = _recheckHomingFailuresAfterUserFix(next);
    emit(next);
    unawaited(_refreshFxRateIfNeeded());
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
    QuickAddState next = state.copyWith(
      sessionMode: _nextSessionModeOnUserEdit,
      modifiedSinceCopy: _nextModifiedSinceCopy,
      isMultiSplitMode: true,
      splitRows: List<QuickAddSplitRowDraft>.unmodifiable(rows),
      inlineValidationError: null,
    );
    next = _recheckHomingFailuresAfterUserFix(next);
    emit(next);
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
    QuickAddState updated = state.copyWith(
      sessionMode: _nextSessionModeOnUserEdit,
      modifiedSinceCopy: _nextModifiedSinceCopy,
      splitRows: List<QuickAddSplitRowDraft>.unmodifiable(next),
      inlineValidationError: null,
    );
    updated = _recheckHomingFailuresAfterUserFix(updated);
    emit(updated);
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
      _emitBlockedToast('跨币种转账手续费固定从转出账户扣除');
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
      if (expr.trim().isEmpty) {
        return null;
      }
      final ExpressionEvalResult res = evaluator.evaluate(expr);
      if (res.isEmptyExpression) {
        return '';
      }
      if (res.isSuccess && res.roundedMoney != null) {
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

  /// 从手机系统相册直接选取图片附件（`PHPickerViewController` / Android Image Picker / HarmonyOS `PhotoViewPicker`）。
  Future<bool> pickAndAddGalleryImages() async {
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
        await picker.pickImageFromGallery(maxImages: remaining);
    if (picked.isEmpty) {
      return true;
    }
    final bool added = tryAddPickedAttachments(picked);
    if (added) {
      TelemetryCounterAccumulator.record(
        TelemetryEventKeys.featureAttachmentGallery,
      );
    }
    return added;
  }

  /// 从本地文件管理器选取 PDF、电子发票或文档附件（`UIDocumentPicker` / Android SAF / HarmonyOS `DocumentViewPicker`）。
  Future<bool> pickAndAddDocumentFiles() async {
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
        await picker.pickDocumentFile(remainingQuota: remaining);
    if (picked.isEmpty) {
      return true;
    }
    final bool added = tryAddPickedAttachments(picked);
    if (added) {
      TelemetryCounterAccumulator.record(
        TelemetryEventKeys.featureAttachmentDocument,
      );
    }
    return added;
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
        const String msg = '当前为访客只读身份，无法提交记账';
        _emitBlockedToast(msg);
        emit(state.copyWith(inlineValidationError: msg));
        return null;
      }

      // 1B. G-M3-03 四项归航预检失效硬阻断（原位绯红未修复前发包数严格为 0！）
      if (state.homingPrecheckFailures.isNotEmpty) {
        final String msg = state.homingPrecheckFailures.first.reasonZh;
        _emitBlockedToast(msg, severity: MaskedToastSeverity.danger);
        emit(state.copyWith(inlineValidationError: msg));
        return null;
      }

      // 1C. G-M3-04 未决提交持久化锁互斥门禁：存在未决记录时严禁重复提交产生双记！
      if (state.activePendingSubmission != null) {
        const String msg = '当前账本存在弱网未决提交锁，请先执行恢复重放或在流水页完成两步人工核对';
        _emitBlockedToast(msg);
        emit(state.copyWith(inlineValidationError: msg));
        return null;
      }

      // 1D. UI-P8 修复 4：编辑态历史附件尚未加载完成或拉取失败未重试前严禁发包，杜绝 Multipart 全量重建意外清空存量票据！
      if (state.isEditMode && state.isLoadingAttachments) {
        const String msg = '正在加载原有附件，请稍候再保存修改';
        _emitBlockedToast(msg);
        return null;
      }
      if (state.isEditMode && state.attachmentLoadError != null) {
        const String msg = '原有票据附件尚未加载成功，请点击重试后再保存，以免丢失原有附件';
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
          replayLifecycleBannerMessage: null,
        ),
      );

      final int effectiveGroupId =
          state.groupId > 0 ? state.groupId : (snap.groupId ?? 1);
      final int effectiveUserId = snap.userId ?? 1;
      final String effectiveServerId =
          snap.serverId.trim().isNotEmpty ? snap.serverId.trim() : 'local_node';

      // Write-Ahead 持久化 PendingSubmissionRecord（发包前加密落盘并即时回读核验）
      final TrustedServerClockTracker? clock =
          clockTrackerProvider?.call() ?? apiService.activeClockTracker;
      final TrustedServerClockSnapshot? clockSnap = clock?.currentSnapshot();
      final int? localWallSec = localWallClockUtcProvider != null
          ? localWallClockUtcProvider!().toUtc().millisecondsSinceEpoch ~/ 1000
          : null;
      final DualPartPayloadDigest payloadDigest = _dualHasher.compute(
        dataJson: validated.dataJson,
        files: validated.multipartFiles,
      );
      final QuickAddDraftFormSnapshot formSnap =
          _captureFormSnapshotFromState(state);
      final PendingSubmissionRecord pendingRecord = PendingSubmissionRecord(
        slotKey: DraftSlotKey(
          serverId: effectiveServerId,
          userId: effectiveUserId,
          groupId: effectiveGroupId,
          bookId: effectiveBookId,
          slot: DraftSlotKind.pending,
        ),
        pipeline: validated.isOrderV2Pipeline
            ? PendingPipelineKind.orderV2Entry
            : PendingPipelineKind.normalBill,
        actionType: validated.isModifyExisting
            ? PendingActionType.modify
            : PendingActionType.add,
        editingBillId: validated.existingBillId,
        orderId: validated.orderId,
        expectedVersion: state.orderContext?.version,
        orderActionCode: state.orderAction?.actionCode,
        requestId: validated.requestId,
        digest: payloadDigest,
        dataJson: validated.dataJson,
        formStateJson: formSnap.toJson(),
        baseline: PendingPreSubmitBaseline(
          billType: validated.billType,
          accountId: state.isWriteOffAction ? null : state.selectedAccountId,
          toAccountId: state.billType == 3 ? state.selectedToAccountId : null,
          signedAmountText:
              validated.grossAmount.toWirePreservingHistoricalScale(),
          title: validated.title,
        ),
        firstAttemptServerEpochSec: clockSnap?.serverUtcEpochSeconds,
        firstAttemptLocalWallEpochSec: localWallSec,
        bootId: clockSnap?.bootId ?? clock?.bootId ?? 'boot_unanchored',
        firstAttemptMonotonicMs:
            clockSnap?.monotonicElapsedMs ?? clock?.currentMonotonicMs ?? 0,
        bookCurrency: state.bookBaseCurrency,
        replayFiles: validated.multipartFiles,
      );

      if (_encryptedStore != null && snap.hasAuthenticatedSession) {
        await _encryptedStore.savePendingSubmissionAndVerifyReadback(
          pendingRecord,
        );
      }

      final PendingWireAttemptResult wireResult =
          await apiService.attemptRawSubmissionWire(
        pipeline: pendingRecord.pipeline,
        actionType: pendingRecord.actionType,
        bookId: effectiveBookId,
        dataJson: validated.dataJson,
        files: validated.multipartFiles,
        requestId: validated.requestId,
        existingBillId: validated.existingBillId,
        orderId: validated.orderId,
        authorizer: scopeState.authorizer,
        targetGroupRole: scopeState.groupRole,
      );

      return await _applyPendingWireAttemptOutcome(
        record: pendingRecord,
        wireResult: wireResult,
        displayNetAmount: validated.primaryNetSettlement,
        currencyCode: validated.currencyCode,
        isConfirmed: validated.confirm,
        tradeTime: validated.tradeTime,
      );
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
        final Future<FortuneBillDto?> entryFuture =
            apiService.orderV2Port.findOrderEntryByBillId(
          bookId: targetBookId,
          orderId: receipt.orderId!,
          billId: targetBillId,
          authorizer: activeScopeCubit.authorizer,
          targetGroupRole: activeScopeCubit.state.groupRole,
          fallbackCurrencyCode:
              receipt.currencyCode ?? state.bookBaseCurrency,
        );
        final Future<FinanceOrderQuickAddContextDto?> detailFuture = apiService
            .orderV2Port
            .fetchOrderDetail(
              bookId: targetBookId,
              orderId: receipt.orderId!,
              authorizer: activeScopeCubit.authorizer,
              targetGroupRole: activeScopeCubit.state.groupRole,
            )
            .then<FinanceOrderQuickAddContextDto?>(
              (FinanceOrderQuickAddContextDto v) => v,
            )
            .catchError((Object _) => null);

        final FortuneBillDto? entry = await entryFuture;
        final FinanceOrderQuickAddContextDto? orderCtx = await detailFuture;

        if (!isClosed) {
          emit(
            state.copyWith(
              isLoadingReceiptDetail: false,
              inspectedReceiptOrderContext: orderCtx,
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
    if (state.inspectedReceiptDetailBill != null ||
        state.inspectedReceiptOrderContext != null) {
      emit(
        state.copyWith(
          inspectedReceiptDetailBill: null,
          inspectedReceiptOrderContext: null,
          isConfirmingReceiptEntry: false,
        ),
      );
    }
  }

  /// 在 P5 单据待确认分录回执详情弹窗中原位点击「确认入账」（`POST .../{bookId}/{orderId}/entries/{billId}/confirm`）。
  Future<bool> confirmInspectedReceiptOrderEntry() async {
    final FortuneBillDto? bill = state.inspectedReceiptDetailBill;
    final FinanceOrderQuickAddContextDto? orderCtx =
        state.inspectedReceiptOrderContext;
    if (bill == null ||
        bill.confirm ||
        bill.orderId == null ||
        orderCtx == null ||
        state.isConfirmingReceiptEntry) {
      return false;
    }
    emit(state.copyWith(isConfirmingReceiptEntry: true));
    try {
      final FinanceOrderMutationResultDto res =
          await apiService.orderV2Port.confirmOrderEntry(
        bookId: bill.bookId,
        orderId: bill.orderId!,
        billId: bill.billId,
        expectedVersion: orderCtx.version,
        requestId: UuidV4Generator.generate(),
        authorizer: activeScopeCubit.authorizer,
        targetGroupRole: activeScopeCubit.state.groupRole,
      );
      if (!isClosed) {
        final FinanceOrderQuickAddContextDto updatedCtx =
            FinanceOrderQuickAddContextDto(
          orderId: orderCtx.orderId,
          bookId: orderCtx.bookId,
          orderType: orderCtx.orderType,
          status: orderCtx.status,
          reconciliationStatus: orderCtx.reconciliationStatus,
          currencyCode: orderCtx.currencyCode,
          version: res.version,
          title: orderCtx.title,
          pendingAmount: orderCtx.pendingAmount,
          allowedEntryActions: orderCtx.allowedEntryActions,
        );
        emit(
          state.copyWith(
            isConfirmingReceiptEntry: false,
            inspectedReceiptDetailBill: bill.copyWith(confirm: true),
            inspectedReceiptOrderContext: updatedCtx,
            orderContext: state.orderContext?.orderId == orderCtx.orderId
                ? updatedCtx
                : state.orderContext,
          ),
        );
        coordinationCubit?.notifyBillMutated(
          bookId: bill.bookId,
          billId: bill.billId,
          orderId: bill.orderId,
          mutationAction: 'order_entry_confirm',
        );
        _emitBlockedToast(
          '单据分录 #${bill.billId} 已确认入账',
          severity: MaskedToastSeverity.success,
        );
      }
      return true;
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isConfirmingReceiptEntry: false));
        _emitBlockedToast('确认单据分录失败：$e', severity: MaskedToastSeverity.danger);
      }
      return false;
    }
  }

  /// 从 P5 单据回执详情弹窗一键穿透至单据详情工作台并高亮 `#billId`。
  void jumpToFinanceOrderWorkbenchFromReceipt() {
    final FortuneBillDto? bill = state.inspectedReceiptDetailBill;
    if (bill == null || bill.orderId == null) {
      return;
    }
    closeInspectedReceiptDetail();
    coordinationCubit?.requestNavigateToFinanceOrders(
      bookId: bill.bookId,
      focusOrderId: bill.orderId,
      focusEntryBillId: bill.billId,
      sourceLabel: '单据分录回执 #${bill.billId}',
    );
  }

  /// 展开或收起未预绑单据选择器，并在展开时查询 `GET /fortune/finance/order/v2/{bookId}/options?billType=...&pageSize=50`。
  Future<void> toggleUnboundOrderPicker({int orderEntryBillType = 7}) async {
    final bool nextExpanded = !state.isOrderPickerExpanded;
    emit(state.copyWith(isOrderPickerExpanded: nextExpanded));
    if (nextExpanded) {
      await loadSelectableOrderOptions(forBillType: orderEntryBillType);
    }
  }

  Future<void> loadSelectableOrderOptions({
    int forBillType = 7,
    String keyword = '',
  }) async {
    final int targetBookId =
        activeScopeCubit.currentScopeSnapshot.bookId ?? state.bookId;
    if (targetBookId <= 0 || !apiService.hasActiveClient) {
      return;
    }
    emit(state.copyWith(isLoadingOrderOptions: true));
    try {
      final List<FinanceOrderQuickAddContextDto> options =
          await apiService.orderV2Port.fetchOrderOptions(
        bookId: targetBookId,
        billType: forBillType,
        keyword: keyword,
        authorizer: activeScopeCubit.authorizer,
        targetGroupRole: activeScopeCubit.state.groupRole,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            availableOrderOptions: options,
            isLoadingOrderOptions: false,
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isLoadingOrderOptions: false));
        _emitBlockedToast('读取可选单据失败：$e');
      }
    }
  }

  /// 绑定从选择器选中的进行中/草稿单据并切换到其首个可用显式动作（或指定动作）；
  /// 若用户在改选单据前已输入草稿金额/备注，则在合法前提下自动保留不丢稿。
  Future<bool> bindSelectedOrderOption(
    FinanceOrderQuickAddContextDto selectedOrder, {
    String? preferredActionCode,
  }) async {
    final List<OrderActionCapability> activeActions =
        OrderActionCapability.enrichAllowedActions(
      orderType: selectedOrder.orderType,
      allowedEntryActions: selectedOrder.allowedEntryActions,
      reconciliationStatus: selectedOrder.reconciliationStatus,
      pendingAmount: selectedOrder.pendingAmount,
    );
    if (activeActions.isEmpty) {
      _emitBlockedToast('单据 #${selectedOrder.orderId} 当前无可用分录记账动作');
      return false;
    }
    OrderActionCapability chosen = activeActions.first;
    if (preferredActionCode != null) {
      for (final OrderActionCapability cap in activeActions) {
        if (cap.actionCode == preferredActionCode.trim().toUpperCase()) {
          chosen = cap;
          break;
        }
      }
    } else if (state.capability.categoryTreeDomain ==
        CategoryTreeDomain.income) {
      for (final OrderActionCapability cap in activeActions) {
        if (cap.categoryTreeDomain == CategoryTreeDomain.income &&
            !cap.forbidsAccountSelection) {
          chosen = cap;
          break;
        }
      }
    }
    final String priorMainExpr = state.mainExpression;
    final String priorRemark = state.remark;
    final String priorCustomTitle = state.customTitle;
    final bool priorHasExplicitTitle = state.hasExplicitCustomTitle;
    final int? priorPayeeId = state.selectedPayeeId;
    final List<int> priorTagIds = state.selectedTagIds;
    final List<int> priorMemberIds = state.selectedMemberIds;
    final List<PickedAttachmentDescriptor> priorNewAttachments =
        state.newAttachments;
    emit(state.copyWith(isOrderPickerExpanded: false));
    final bool entered = await enterCleanCreate(
      billType: chosen.mappedBillType,
      orderContext: selectedOrder,
      orderActionCode: chosen.actionCode,
    );
    if (entered &&
        (priorMainExpr.trim().isNotEmpty ||
            priorRemark.trim().isNotEmpty ||
            priorHasExplicitTitle ||
            priorPayeeId != null ||
            priorTagIds.isNotEmpty ||
            priorMemberIds.isNotEmpty ||
            priorNewAttachments.isNotEmpty)) {
      emit(
        state.copyWith(
          mainExpression: priorMainExpr.trim().isNotEmpty
              ? priorMainExpr
              : state.mainExpression,
          remark: priorRemark.trim().isNotEmpty ? priorRemark : state.remark,
          customTitle: priorHasExplicitTitle
              ? priorCustomTitle
              : state.customTitle,
          hasExplicitCustomTitle:
              priorHasExplicitTitle || state.hasExplicitCustomTitle,
          selectedPayeeId: priorPayeeId ?? state.selectedPayeeId,
          selectedTagIds:
              priorTagIds.isNotEmpty ? priorTagIds : state.selectedTagIds,
          selectedMemberIds: priorMemberIds.isNotEmpty
              ? priorMemberIds
              : state.selectedMemberIds,
          newAttachments: priorNewAttachments.isNotEmpty
              ? priorNewAttachments
              : state.newAttachments,
          controllerSyncNonce: state.controllerSyncNonce + 1,
        ),
      );
    }
    return entered;
  }

  /// 在已绑定关联单据状态下切换「款项性质」（自动联动顶栏支出/收入高亮与分类树方向，绝不丢失已关联单据与草稿内容）。
  Future<bool> switchBoundOrderEntryAction(String nextActionCode) async {
    final FinanceOrderQuickAddContextDto? ord = state.orderContext;
    if (ord == null || state.isEditMode || state.isCopyMode) {
      return false;
    }
    final String normalized = nextActionCode.trim().toUpperCase();
    if (state.orderAction?.actionCode == normalized) {
      return true;
    }
    final List<OrderActionCapability> activeActions =
        OrderActionCapability.enrichAllowedActions(
      orderType: ord.orderType,
      allowedEntryActions: ord.allowedEntryActions,
      reconciliationStatus: ord.reconciliationStatus,
      pendingAmount: ord.pendingAmount,
    );
    final bool isAllowed = activeActions.any(
      (OrderActionCapability c) => c.actionCode == normalized,
    );
    if (!isAllowed) {
      _emitBlockedToast(
        CompiledLocaleCatalog.t(
          'zh_CN',
          'quick_add.order_action_locked_zero_pending',
        ),
      );
      return false;
    }
    return await bindSelectedOrderOption(
      ord,
      preferredActionCode: normalized,
    );
  }

  /// 在极速记账台内原位快捷新建单据并立即绑定记首笔本金（严格禁止携带 `expectedVersion`，往来方仅限 `FortunePayee`！）。
  Future<bool> quickCreateAndBindOrder({
    required String title,
    required int orderType,
    required String counterpartyName,
    int? counterpartyId,
    String? dueDate,
    String? remark,
  }) async {
    final int targetBookId =
        activeScopeCubit.currentScopeSnapshot.bookId ?? state.bookId;
    if (targetBookId <= 0 || !apiService.hasActiveClient) {
      return false;
    }
    final Set<int>? payeeIds = state.dictionaries.payees.isNotEmpty
        ? state.dictionaries.payees
            .where((FilterDictionaryOptionDto p) => p.enable)
            .map((FilterDictionaryOptionDto p) => p.id)
            .toSet()
        : null;
    final FinanceOrderCreateCommandDto cmd = FinanceOrderCreateCommandDto(
      bookId: targetBookId,
      requestId: UuidV4Generator.generate(),
      title: title,
      type: orderType,
      counterpartyId: counterpartyId,
      counterpartyName: counterpartyName,
      dueDate: dueDate,
      remark: remark,
    );
    final ValidationFailure? err = cmd.validate(validEnabledPayeeIds: payeeIds);
    if (err != null) {
      _emitBlockedToast(err.message);
      return false;
    }
    try {
      final FinanceOrderQuickAddContextDto createdCtx =
          await apiService.orderV2Port.quickCreateOrder(
        command: cmd,
        authorizer: activeScopeCubit.authorizer,
        targetGroupRole: activeScopeCubit.state.groupRole,
        validEnabledPayeeIds: payeeIds,
      );
      return await bindSelectedOrderOption(createdCtx);
    } on Object catch (e) {
      _emitBlockedToast('快捷新建单据失败：$e', severity: MaskedToastSeverity.danger);
      return false;
    }
  }

  /// 解除极速记账台的单据上下文绑定，退回纯净普通支出新建态。
  Future<bool> clearOrderBindingToOrdinaryExpense() {
    emit(state.copyWith(isOrderPickerExpanded: false));
    return enterCleanCreate();
  }

  void _emitBlockedToast(
    String rawMessage, {
    MaskedToastSeverity severity = MaskedToastSeverity.warning,
  }) {
    toastController?.show(rawMessage, severity: severity);
  }

  static String _inferOrderActionCodeFromBill(
    FortuneBillDto bill, {
    int? orderType,
  }) {
    if (orderType != null) {
      final OrderActionCapability? exact =
          OrderActionCapability.reverseLookupFromEntry(
        orderType: orderType,
        orderComponent: bill.orderComponent,
        billType: bill.billType,
        accountId: bill.accountId,
      );
      if (exact != null) {
        return exact.actionCode;
      }
      return '';
    }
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

  // ══════════════════════════════════════════════════════════════════════════
  // G-M3-03 五元组双槽加密草稿箱、覆盖仲裁、访客只读冻结与跨账本四项归航预检
  // ══════════════════════════════════════════════════════════════════════════

  QuickAddDraftFormSnapshot _captureFormSnapshotFromState(QuickAddState s) {
    return QuickAddDraftFormSnapshot(
      isEditSlot: s.isEditMode,
      billType: s.billType,
      editingBillId: s.editingBillId,
      mainExpression: s.mainExpression,
      untouchedMainHistoricalAmount: s.untouchedMainHistoricalAmount,
      isMainAmountTouched: s.isMainAmountTouched,
      isMultiSplitMode: s.isMultiSplitMode,
      splitRows: s.splitRows,
      selectedPrimaryCategoryId: s.selectedPrimaryCategoryId,
      selectedPrimaryCategoryName: s.selectedPrimaryCategoryName,
      selectedAccountId: s.selectedAccountId,
      fallbackAccountName: s.primaryAccountDiagnostic.boundAccountName,
      fallbackAccountCurrency: s.primaryAccountDiagnostic.currencyCode,
      selectedToAccountId: s.selectedToAccountId,
      fallbackToAccountName: s.transferTargetAccountDiagnostic.boundAccountName,
      fallbackToAccountCurrency: s.transferTargetAccountDiagnostic.currencyCode,
      transferConvertedAmountExpression: s.transferConvertedAmountExpression,
      untouchedTransferConvertedAmount: s.untouchedTransferConvertedAmount,
      isTransferConvertedAmountTouched: s.isTransferConvertedAmountTouched,
      originalEditAccountId: s.originalEditAccountId,
      originalEditToAccountId: s.originalEditToAccountId,
      selectedPayeeId: s.selectedPayeeId,
      selectedTagIds: s.selectedTagIds,
      selectedMemberIds: s.selectedMemberIds,
      discountEnabled: s.discountEnabled,
      discountExpression: s.discountExpression,
      untouchedDiscountHistoricalAmount: s.untouchedDiscountHistoricalAmount,
      isDiscountAmountTouched: s.isDiscountAmountTouched,
      discountCategoryId: s.discountCategoryId,
      discountRemark: s.discountRemark,
      feeEnabled: s.feeEnabled,
      feeExpression: s.feeExpression,
      untouchedFeeHistoricalAmount: s.untouchedFeeHistoricalAmount,
      isFeeAmountTouched: s.isFeeAmountTouched,
      feeCategoryId: s.feeCategoryId,
      feeRemark: s.feeRemark,
      transferExtraAccountSide: s.transferExtraAccountSide,
      extraExplicitItemsOverride: s.extraExplicitItemsOverride,
      customTitle: s.customTitle,
      hasExplicitCustomTitle: s.hasExplicitCustomTitle,
      remark: s.remark,
      tradeTime: s.tradeTime,
      confirm: s.confirm,
      include: s.include,
      orderId: s.orderContext?.orderId,
      orderType: s.orderContext?.orderType,
      orderTitle: s.orderContext?.title ?? '',
      orderCurrencyCode: s.orderContext?.currencyCode ?? s.bookBaseCurrency,
      orderExpectedVersion: s.orderContext?.version,
      orderActionCode: s.orderAction?.actionCode,
      omittedAttachmentCount: s.activeAttachmentCount,
    );
  }

  /// 重新加载当前作用域与跨账本的加密双槽草稿及弱网未决提交锁状态。
  Future<void> reloadEncryptedDraftsAndPendingState() async {
    final EncryptedDraftAndPendingStore? store = _encryptedStore;
    final ActiveScopeState scopeState = activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    if (store == null ||
        !snap.hasAuthenticatedSession ||
        snap.userId == null ||
        snap.serverId.trim().isEmpty) {
      return;
    }

    final String serverId = snap.serverId.trim();
    final int userId = snap.userId!;
    final int groupId = snap.groupId ?? state.groupId;
    final int bookId = snap.bookId ?? state.bookId;
    final bool isVisitor = scopeState.groupRole == GroupRole.visitor;

    EncryptedDraftRecord? createRec;
    EncryptedDraftRecord? editRec;
    PendingSubmissionRecord? pendingRec;
    if (groupId > 0 && bookId > 0) {
      try {
        createRec = await store.readDraft(
          DraftSlotKey(
            serverId: serverId,
            userId: userId,
            groupId: groupId,
            bookId: bookId,
            slot: DraftSlotKind.create,
          ),
        );
      } on CipherAuthenticationFailedException {
        createRec = null;
      }
      try {
        editRec = await store.readDraft(
          DraftSlotKey(
            serverId: serverId,
            userId: userId,
            groupId: groupId,
            bookId: bookId,
            slot: DraftSlotKind.edit,
          ),
        );
      } on CipherAuthenticationFailedException {
        editRec = null;
      }
      try {
        pendingRec = await store.readPendingSubmission(
          serverId: serverId,
          userId: userId,
          groupId: groupId,
          bookId: bookId,
        );
      } on CipherAuthenticationFailedException {
        pendingRec = null;
      }
    }

    final List<EncryptedDraftRecord> allDrafts =
        await store.listAllDraftsForUser(serverId: serverId, userId: userId);
    final List<PendingSubmissionRecord> allPendings =
        await store.listAllPendingSubmissionsForUser(
      serverId: serverId,
      userId: userId,
    );

    final bool hasAnyDraft =
        createRec != null || editRec != null || allDrafts.isNotEmpty;
    DraftSlotLifecycleState nextLifecycle = state.draftLifecycleState;
    if (state.overwriteArbitration != null && !isVisitor) {
      nextLifecycle = DraftSlotLifecycleState.overwriteArbitration;
    } else if (state.homingPrecheckFailures.isNotEmpty && !isVisitor) {
      nextLifecycle = DraftSlotLifecycleState.restoredWithWarning;
    } else if (isVisitor && hasAnyDraft) {
      nextLifecycle = DraftSlotLifecycleState.visitorFrozenReadOnly;
    } else if (state.restoredFromDraftSlotKey != null && !isVisitor) {
      nextLifecycle = DraftSlotLifecycleState.restoredInEditor;
    } else if (hasAnyDraft) {
      nextLifecycle = DraftSlotLifecycleState.slotStoredActive;
    } else {
      nextLifecycle = DraftSlotLifecycleState.slotEmpty;
    }

    final PendingSubmissionRecord? effectivePending =
        pendingRec ?? (allPendings.isNotEmpty ? allPendings.first : null);
    final PendingRecoveryStage nextPendingStage = effectivePending == null
        ? (state.pendingRecoveryStage ==
                    PendingRecoveryStage.replayRejectedEditable ||
                state.pendingRecoveryStage ==
                    PendingRecoveryStage.lockClearedDone
            ? state.pendingRecoveryStage
            : PendingRecoveryStage.none)
        : (state.pendingRecoveryStage == PendingRecoveryStage.none ||
                state.pendingRecoveryStage == PendingRecoveryStage.lockClearedDone
            ? PendingRecoveryStage.persistedPendingLock
            : state.pendingRecoveryStage);

    final ServerNodeBaselineInfo effectiveBaseline =
        nodeBaselineProvider?.call() ??
            const ServerNodeBaselineInfo.modernFreeze();
    final bool effectiveRequiresRiskAck = effectivePending != null &&
        (state.requiresLegacyDuplicateRiskAck ||
            !effectiveBaseline.supportsM0S4KeysetAndBookRevision ||
            nextPendingStage == PendingRecoveryStage.legacyManualReconciliation);

    if (!isClosed) {
      emit(
        state.copyWith(
          isVisitorDraftFrozen: isVisitor,
          draftLifecycleState: nextLifecycle,
          currentBookCreateDraft: createRec,
          currentBookEditDraft: editRec,
          allUserDrafts: allDrafts,
          activePendingSubmission: pendingRec,
          pendingRecoveryStage: nextPendingStage,
          requiresLegacyDuplicateRiskAck: effectiveRequiresRiskAck,
        ),
      );
    }

    _publishPendingSummaryToCoordination(
      effectivePending,
      stage: nextPendingStage,
      requiresRiskAck: effectiveRequiresRiskAck,
      reasonZh: state.pendingStatusMessage ?? '',
    );
  }

  /// 将当前记账台脏数据暂存至五元组双槽草稿箱（`create` 或 `edit`）：
  /// - 物理隔离「复制同款」瞬态缓冲（复制态调用绝不写草稿箱！）；
  /// - 访客 `VISITOR(3)` 态 100% 硬阻断；
  /// - 若目标槽已存在旧草稿且内容有差异，自动转入不透明高对比 `OverwriteArbitration` 仲裁态！
  Future<bool> stashOrArbitrateCurrentDraft({
    String groupName = '',
    String bookName = '',
  }) async {
    final EncryptedDraftAndPendingStore? store = _encryptedStore;
    final ActiveScopeState scopeState = activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    if (store == null || !snap.hasAuthenticatedSession || snap.userId == null) {
      return false;
    }
    if (state.isCopyMode) {
      // 复制同款瞬态与草稿箱物理隔离，零草稿污染！
      return false;
    }
    if (scopeState.groupRole == GroupRole.visitor ||
        !scopeState.bookPermission.canWriteBillsAndOrders) {
      const String msg = '当前为访客只读身份，草稿箱已只读保护，无法保存或覆盖草稿';
      _emitBlockedToast(msg);
      emit(
        state.copyWith(
          isVisitorDraftFrozen: true,
          draftLifecycleState: DraftSlotLifecycleState.visitorFrozenReadOnly,
          inlineValidationError: msg,
        ),
      );
      return false;
    }

    final int targetGroupId =
        state.groupId > 0 ? state.groupId : (snap.groupId ?? 0);
    final int targetBookId =
        state.bookId > 0 ? state.bookId : (snap.bookId ?? 0);
    if (targetGroupId <= 0 || targetBookId <= 0) {
      return false;
    }

    final DraftSlotKind slotKind =
        state.isEditMode ? DraftSlotKind.edit : DraftSlotKind.create;
    final DraftSlotKey slotKey = DraftSlotKey(
      serverId: snap.serverId.trim(),
      userId: snap.userId!,
      groupId: targetGroupId,
      bookId: targetBookId,
      slot: slotKind,
    );
    final QuickAddDraftFormSnapshot candidateSnap =
        _captureFormSnapshotFromState(state);
    final EncryptedDraftRecord candidateRecord = EncryptedDraftRecord(
      slotKey: slotKey,
      formStateJson: candidateSnap.toJson(),
      groupName: groupName,
      bookName: bookName,
      bookCurrency: state.bookBaseCurrency,
      omittedAttachmentCount: state.activeAttachmentCount,
      savedAtText: _nowTradeTime(),
    );

    final EncryptedDraftRecord? existing = await store.readDraft(slotKey);
    if (existing != null) {
      final QuickAddDraftFormSnapshot prevSnap =
          QuickAddDraftFormSnapshot.fromJson(existing.formStateJson);
      if (prevSnap != candidateSnap) {
        emit(
          state.copyWith(
            draftLifecycleState: DraftSlotLifecycleState.overwriteArbitration,
            overwriteArbitration: QuickAddOverwriteArbitrationRequest(
              slotKey: slotKey,
              previousRecord: existing,
              previousSnapshot: prevSnap,
              candidateRecord: candidateRecord,
              candidateSnapshot: candidateSnap,
            ),
          ),
        );
        return false;
      }
    }

    await store.saveDraftAndVerifyReadback(candidateRecord);
    emit(
      state.copyWith(
        draftLifecycleState: DraftSlotLifecycleState.slotStoredActive,
        overwriteArbitration: null,
      ),
    );
    await reloadEncryptedDraftsAndPendingState();
    return true;
  }

  /// 同槽覆盖仲裁卡点击 `>= 44x44pt`「覆盖为当前草稿」。
  Future<bool> confirmOverwriteStoredDraft() async {
    final EncryptedDraftAndPendingStore? store = _encryptedStore;
    final QuickAddOverwriteArbitrationRequest? req = state.overwriteArbitration;
    if (store == null || req == null) {
      return false;
    }
    if (activeScopeCubit.state.groupRole == GroupRole.visitor ||
        !activeScopeCubit.state.bookPermission.canWriteBillsAndOrders) {
      const String msg = '只读访客角色禁止覆盖存量草稿';
      _emitBlockedToast(msg);
      return false;
    }
    await store.saveDraftAndVerifyReadback(req.candidateRecord);
    emit(
      state.copyWith(
        draftLifecycleState: DraftSlotLifecycleState.slotStoredActive,
        overwriteArbitration: null,
      ),
    );
    await reloadEncryptedDraftsAndPendingState();
    return true;
  }

  /// 同槽覆盖仲裁卡点击 `>= 44x44pt`「保留上一份草稿」。
  Future<bool> keepPreviousStoredDraft() async {
    if (state.overwriteArbitration == null) {
      return false;
    }
    if (activeScopeCubit.state.groupRole == GroupRole.visitor ||
        !activeScopeCubit.state.bookPermission.canWriteBillsAndOrders) {
      const String msg = '只读访客角色禁止变更草稿仲裁状态';
      _emitBlockedToast(msg);
      return false;
    }
    emit(
      state.copyWith(
        draftLifecycleState: DraftSlotLifecycleState.slotStoredActive,
        overwriteArbitration: null,
      ),
    );
    await reloadEncryptedDraftsAndPendingState();
    return true;
  }

  /// 手动放弃并物理清空指定五元组草稿槽（访客 `VISITOR(3)` 角色下硬阻断！）。
  Future<bool> discardStoredDraftSlot(DraftSlotKey slotKey) async {
    final EncryptedDraftAndPendingStore? store = _encryptedStore;
    if (store == null) {
      return false;
    }
    if (activeScopeCubit.state.groupRole == GroupRole.visitor ||
        !activeScopeCubit.state.bookPermission.canWriteBillsAndOrders) {
      const String msg = '当前为访客只读身份，草稿箱已只读保护，无法删除草稿';
      _emitBlockedToast(msg);
      emit(
        state.copyWith(
          isVisitorDraftFrozen: true,
          draftLifecycleState: DraftSlotLifecycleState.visitorFrozenReadOnly,
          inlineValidationError: msg,
        ),
      );
      return false;
    }
    await store.deleteDraft(slotKey);
    if (state.restoredFromDraftSlotKey == slotKey) {
      emit(
        state.copyWith(
          restoredFromDraftSlotKey: null,
          homingPrecheckFailures: const <HomingPrecheckFailureItem>[],
        ),
      );
    }
    await reloadEncryptedDraftsAndPendingState();
    return true;
  }

  /// 访客只读冻结态开放的只读动作 ①：切换「预览备忘」展开态。
  void togglePreviewFrozenDraftMemo(DraftSlotKey slotKey) {
    final DraftSlotKey? next =
        state.previewingFrozenDraftSlot == slotKey ? null : slotKey;
    emit(state.copyWith(previewingFrozenDraftSlot: next));
  }

  /// 访客只读冻结态开放的只读动作 ②：生成并记录脱敏「复制全部备忘」文本（遵守 `AmountMaskCubit`）。
  String? copyFrozenDraftMemoText(
    DraftSlotKey slotKey, {
    required AmountPrivacyMasker masker,
  }) {
    EncryptedDraftRecord? target;
    for (final EncryptedDraftRecord rec in state.allUserDrafts) {
      if (rec.slotKey == slotKey) {
        target = rec;
        break;
      }
    }
    if (target == null && state.currentBookCreateDraft?.slotKey == slotKey) {
      target = state.currentBookCreateDraft;
    }
    if (target == null && state.currentBookEditDraft?.slotKey == slotKey) {
      target = state.currentBookEditDraft;
    }
    if (target == null) {
      return null;
    }
    final QuickAddDraftFormSnapshot snap =
        QuickAddDraftFormSnapshot.fromJson(target.formStateJson);
    final String memo = snap.buildReadOnlyMemoText(
      masker,
      bookLabel: target.bookName.isNotEmpty
          ? target.bookName
          : '#${target.slotKey.bookId}',
    );
    emit(state.copyWith(lastCopiedFrozenDraftMemo: memo));
    _emitBlockedToast('已复制只读草稿备忘摘要', severity: MaskedToastSeverity.info);
    return memo;
  }

  /// 跨分组/跨账本自动归航并执行四项归航预检（`G-M3-03` 核心门禁！）：
  /// 1. 校验五元组 `AAD` 解密目标草稿；
  /// 2. 预查目标 `(G1, B1)` 角色与账本启用态：若已降级为 `VISITOR(3)`，立即锁定 `VisitorFrozenReadOnly` 并硬拦截；
  /// 3. 若当前处于 `(G2, B2)`，先调用 `ActiveScopeCubit.switchActiveBookScope` **原子切回 `(G1, B1)`**，绝不串账本留存分类/账户 ID！
  /// 4. 同步拉取 `(G1, B1)` 最新字典、账户及关联单据 V2 最新版本，执行四项归航预检：
  ///    - 四项全通过 -> `RestoredInEditor`（可正常提交，提交成功自动清槽）；
  ///    - 任一项失效 -> `RestoredWithWarning`（原位 58 色绯红标红全部失效原因并硬锁禁用提交，`0` 脏发包；重选修复后自动解锁）。
  Future<bool> restoreDraftWithHomingPrecheck(DraftSlotKey targetSlotKey) async {
    final EncryptedDraftAndPendingStore? store = _encryptedStore;
    final ActiveScopeState initialScope = activeScopeCubit.state;
    final RequestScopeSnapshot initialSnap = initialScope.snapshot;
    if (store == null || !initialSnap.hasAuthenticatedSession) {
      return false;
    }

    // 同分组已知处于 VISITOR(3) 时前置硬拦截
    if (initialSnap.groupId == targetSlotKey.groupId &&
        initialScope.groupRole == GroupRole.visitor) {
      const String msg = '当前为访客只读身份，草稿已只读保护，无法加载编辑';
      _emitBlockedToast(msg);
      emit(
        state.copyWith(
          isVisitorDraftFrozen: true,
          draftLifecycleState: DraftSlotLifecycleState.visitorFrozenReadOnly,
          inlineValidationError: msg,
        ),
      );
      return false;
    }

    final EncryptedDraftRecord? record = await store.readDraft(targetSlotKey);
    if (record == null) {
      _emitBlockedToast('目标草稿不存在或已被清理');
      return false;
    }
    final QuickAddDraftFormSnapshot draftSnap =
        QuickAddDraftFormSnapshot.fromJson(record.formStateJson);

    emit(
      state.copyWith(
        draftLifecycleState: DraftSlotLifecycleState.homingPrecheck,
      ),
    );

    // 查询目标 (G1, B1) 最新写权限与启用态
    final GroupRole? fallbackRole = initialSnap.groupId == targetSlotKey.groupId
        ? initialScope.groupRole
        : (initialScope.groupRole ?? GroupRole.owner);
    final String fallbackCurr = record.bookCurrency.isNotEmpty
        ? record.bookCurrency
        : initialSnap.baseCurrency;

    final GroupBookHomingGovernanceSnapshot governance =
        scopeGovernanceLookupPort != null
            ? await scopeGovernanceLookupPort!.inspectGroupBookScope(
                groupId: targetSlotKey.groupId,
                bookId: targetSlotKey.bookId,
                authorizer: initialScope.authorizer,
                fallbackGroupRole: fallbackRole,
                fallbackCurrency: fallbackCurr,
              )
            : GroupBookHomingGovernanceSnapshot(
                groupId: targetSlotKey.groupId,
                bookId: targetSlotKey.bookId,
                groupName: record.groupName,
                bookName: record.bookName,
                bookDefaultCurrency: fallbackCurr,
                groupRole: fallbackRole,
              );

    if (governance.isVisitorReadOnly) {
      const String msg = '您在当前分组已变为访客只读身份，原草稿已转为只读保护';
      _emitBlockedToast(msg);
      emit(
        state.copyWith(
          isVisitorDraftFrozen: true,
          draftLifecycleState: DraftSlotLifecycleState.visitorFrozenReadOnly,
          inlineValidationError: msg,
        ),
      );
      return false;
    }

    // Step 1：跨分组 / 跨账本自动归航（原子切回目标 (G1, B1)）
    final GroupRole effectiveTargetRole =
        governance.groupRole ?? GroupRole.owner;
    if (initialSnap.groupId != targetSlotKey.groupId ||
        initialSnap.bookId != targetSlotKey.bookId) {
      _suppressScopeResetDuringHoming = true;
      try {
        activeScopeCubit.switchActiveBookScope(
          groupId: targetSlotKey.groupId,
          groupRole: effectiveTargetRole,
          bookId: targetSlotKey.bookId,
          baseCurrency: governance.bookDefaultCurrency,
        );
      } finally {
        _suppressScopeResetDuringHoming = false;
      }
    }

    // Step 2：同步拉取目标账本最新分类/标签/商户/成员字典、分组账户快照（含待检账户）与关联单据最新详情
    final ActiveScopeState targetScope = activeScopeCubit.state;
    BookFilterDictionariesSnapshot targetDicts =
        BookFilterDictionariesSnapshot.empty;
    try {
      targetDicts = await dictionariesLookupPort.fetchBookFilterDictionaries(
        bookId: targetSlotKey.bookId,
        authorizer: targetScope.authorizer,
        targetGroupRole: effectiveTargetRole,
      );
    } on Object {
      targetDicts = state.bookId == targetSlotKey.bookId
          ? state.dictionaries
          : BookFilterDictionariesSnapshot.empty;
    }

    final Set<int> inspectAccIds = <int>{
      if (draftSnap.selectedAccountId != null) draftSnap.selectedAccountId!,
      if (draftSnap.selectedToAccountId != null) draftSnap.selectedToAccountId!,
    };
    GroupQuickAddAccountsSnapshot targetAccs =
        GroupQuickAddAccountsSnapshot.empty;
    bool didLoadAccs = false;
    try {
      targetAccs = await accountsLookupPort.fetchQuickAddAccountsSnapshot(
        groupId: targetSlotKey.groupId,
        authorizer: targetScope.authorizer,
        targetGroupRole: effectiveTargetRole,
        inspectAccountIds: inspectAccIds,
      );
      didLoadAccs = true;
    } on Object {
      if (state.groupId == targetSlotKey.groupId) {
        targetAccs = state.accountsSnapshot;
        didLoadAccs = state.accountsLoaded;
      }
    }

    FinanceOrderQuickAddContextDto? liveOrder;
    String? orderErr;
    OrderActionCapability? liveOrderAction;
    if (draftSnap.orderId != null) {
      if (apiService.hasActiveClient) {
        try {
          liveOrder = await apiService.orderV2Port.fetchOrderDetail(
            bookId: targetSlotKey.bookId,
            orderId: draftSnap.orderId!,
            authorizer: targetScope.authorizer,
            targetGroupRole: effectiveTargetRole,
          );
        } on Object catch (e) {
          orderErr = '$e';
        }
      } else {
        liveOrder = FinanceOrderQuickAddContextDto(
          orderId: draftSnap.orderId!,
          bookId: targetSlotKey.bookId,
          orderType: draftSnap.orderType ?? 1,
          status: 100,
          reconciliationStatus: 'READY',
          currencyCode: draftSnap.orderCurrencyCode,
          version: draftSnap.orderExpectedVersion ?? 1,
          title: draftSnap.orderTitle,
          pendingAmount: DecimalMoney.parse('100.00'),
          allowedEntryActions: <String>[
            if (draftSnap.orderActionCode != null) draftSnap.orderActionCode!,
          ],
        );
      }
      if (draftSnap.orderActionCode != null) {
        liveOrderAction = OrderActionCapability.lookup(
          orderType: liveOrder?.orderType ?? draftSnap.orderType ?? 1,
          actionCode: draftSnap.orderActionCode!,
        );
      }
    }

    // Step 3：执行四项归航预检裁决
    final QuickAddHomingPrecheckReport report = _homingEvaluator.evaluate(
      draft: draftSnap,
      governance: governance,
      dictionaries: targetDicts,
      accountsSnapshot: targetAccs,
      liveOrderContext: liveOrder,
      orderFetchError: orderErr,
    );

    final DraftSlotLifecycleState verdictState = report.passedAllFour
        ? DraftSlotLifecycleState.restoredInEditor
        : DraftSlotLifecycleState.restoredWithWarning;

    final QuickAddState hydrated = _buildStateFromDraftFormSnapshot(
      draftSnap: draftSnap,
      groupId: targetSlotKey.groupId,
      bookId: targetSlotKey.bookId,
      bookBaseCurrency: governance.bookDefaultCurrency,
      dictionaries: targetDicts,
      accountsSnapshot: targetAccs,
      accountsLoaded: didLoadAccs,
      liveOrderContext: report.refreshedOrderContext ?? liveOrder,
      liveOrderAction: liveOrderAction,
      restoredSlotKey: targetSlotKey,
      lifecycleState: verdictState,
      failures: report.failures,
    );

    emit(hydrated);
    await reloadEncryptedDraftsAndPendingState();
    await _refreshFxRateIfNeeded();

    if (!report.passedAllFour && report.failures.isNotEmpty) {
      _emitBlockedToast(
        '草稿归航预检发现 ${report.failures.length} 项失效配置：${report.failures.first.reasonZh}',
        severity: MaskedToastSeverity.danger,
      );
    }
    return report.passedAllFour;
  }

  QuickAddState _buildStateFromDraftFormSnapshot({
    required QuickAddDraftFormSnapshot draftSnap,
    required int groupId,
    required int bookId,
    required String bookBaseCurrency,
    required BookFilterDictionariesSnapshot dictionaries,
    required GroupQuickAddAccountsSnapshot accountsSnapshot,
    required bool accountsLoaded,
    required FinanceOrderQuickAddContextDto? liveOrderContext,
    required OrderActionCapability? liveOrderAction,
    required DraftSlotKey? restoredSlotKey,
    required DraftSlotLifecycleState lifecycleState,
    required List<HomingPrecheckFailureItem> failures,
  }) {
    return QuickAddState(
      sessionMode: draftSnap.isEditSlot
          ? QuickAddSessionMode.editExisting
          : QuickAddSessionMode.cleanCreate,
      bookId: bookId,
      groupId: groupId,
      bookBaseCurrency: bookBaseCurrency,
      billType: draftSnap.billType,
      editingBillId: draftSnap.editingBillId,
      selectedBillId: draftSnap.editingBillId,
      companionFocus: QuickAddCompanionFocus.compose,
      orderContext: liveOrderContext,
      orderAction: liveOrderAction,
      mainExpression: draftSnap.mainExpression,
      untouchedMainHistoricalAmount: draftSnap.untouchedMainHistoricalAmount,
      isMainAmountTouched: draftSnap.isMainAmountTouched,
      isMultiSplitMode: draftSnap.isMultiSplitMode,
      splitRows: draftSnap.splitRows,
      selectedPrimaryCategoryId: draftSnap.selectedPrimaryCategoryId,
      selectedPrimaryCategoryName: draftSnap.selectedPrimaryCategoryName,
      selectedAccountId: draftSnap.selectedAccountId,
      fallbackAccountName: draftSnap.fallbackAccountName,
      fallbackAccountCurrency: draftSnap.fallbackAccountCurrency,
      selectedToAccountId: draftSnap.selectedToAccountId,
      fallbackToAccountName: draftSnap.fallbackToAccountName,
      fallbackToAccountCurrency: draftSnap.fallbackToAccountCurrency,
      transferConvertedAmountExpression:
          draftSnap.transferConvertedAmountExpression,
      untouchedTransferConvertedAmount:
          draftSnap.untouchedTransferConvertedAmount,
      isTransferConvertedAmountTouched:
          draftSnap.isTransferConvertedAmountTouched,
      originalEditAccountId: draftSnap.originalEditAccountId,
      originalEditToAccountId: draftSnap.originalEditToAccountId,
      selectedPayeeId: draftSnap.selectedPayeeId,
      selectedTagIds: draftSnap.selectedTagIds,
      selectedMemberIds: draftSnap.selectedMemberIds,
      discountEnabled: draftSnap.discountEnabled,
      discountExpression: draftSnap.discountExpression,
      untouchedDiscountHistoricalAmount:
          draftSnap.untouchedDiscountHistoricalAmount,
      isDiscountAmountTouched: draftSnap.isDiscountAmountTouched,
      discountCategoryId: draftSnap.discountCategoryId,
      discountRemark: draftSnap.discountRemark,
      feeEnabled: draftSnap.feeEnabled,
      feeExpression: draftSnap.feeExpression,
      untouchedFeeHistoricalAmount: draftSnap.untouchedFeeHistoricalAmount,
      isFeeAmountTouched: draftSnap.isFeeAmountTouched,
      feeCategoryId: draftSnap.feeCategoryId,
      feeRemark: draftSnap.feeRemark,
      transferExtraAccountSide: draftSnap.transferExtraAccountSide,
      extraExplicitItemsOverride: draftSnap.extraExplicitItemsOverride,
      customTitle: draftSnap.customTitle,
      hasExplicitCustomTitle: draftSnap.hasExplicitCustomTitle,
      remark: draftSnap.remark,
      tradeTime:
          draftSnap.tradeTime.isNotEmpty ? draftSnap.tradeTime : _nowTradeTime(),
      confirm: draftSnap.confirm,
      include: draftSnap.include,
      dictionaries: dictionaries,
      accountsSnapshot: accountsSnapshot,
      accountsLoaded: accountsLoaded,
      stickyMemory: state.stickyMemory,
      currentBookCreateDraft: state.currentBookCreateDraft,
      currentBookEditDraft: state.currentBookEditDraft,
      allUserDrafts: state.allUserDrafts,
      restoredFromDraftSlotKey: restoredSlotKey,
      draftLifecycleState: lifecycleState,
      homingPrecheckFailures: failures,
      inlineValidationError:
          failures.isNotEmpty ? failures.first.reasonZh : null,
      controllerSyncNonce: state.controllerSyncNonce + 1,
    );
  }

  /// 用户在 `RestoredWithWarning` 态下重选有效分类或账户后，即时复跑本地归航校验：
  /// 一旦全部失效项均被修复，自动由 `RestoredWithWarning` 跃迁至 `RestoredInEditor` 并解除提交锁！
  QuickAddState _recheckHomingFailuresAfterUserFix(QuickAddState candidate) {
    if (candidate.homingPrecheckFailures.isEmpty) {
      return candidate;
    }
    final ActiveScopeState scopeState = activeScopeCubit.state;
    // 保留预检 ① 账本级停用/回收站错误（若有），重新评估分类 ②、账户 ③ 与单据 ④
    final List<HomingPrecheckFailureItem> retainedScopeFailures = candidate
        .homingPrecheckFailures
        .where(
          (HomingPrecheckFailureItem f) =>
              f.dimension == HomingPrecheckDimension.groupBookWriteOrActive,
        )
        .toList(growable: false);

    final GroupBookHomingGovernanceSnapshot gov =
        GroupBookHomingGovernanceSnapshot(
      groupId: candidate.groupId,
      bookId: candidate.bookId,
      bookDefaultCurrency: candidate.bookBaseCurrency,
      groupRole: scopeState.groupRole ?? GroupRole.owner,
    );
    final QuickAddHomingPrecheckReport rechecked = _homingEvaluator.evaluate(
      draft: _captureFormSnapshotFromState(candidate),
      governance: gov,
      dictionaries: candidate.dictionaries,
      accountsSnapshot: candidate.accountsSnapshot,
      liveOrderContext: candidate.orderContext,
    );
    final List<HomingPrecheckFailureItem> merged = <HomingPrecheckFailureItem>[
      ...retainedScopeFailures,
      for (final HomingPrecheckFailureItem item in rechecked.failures)
        if (item.dimension != HomingPrecheckDimension.groupBookWriteOrActive)
          item,
    ];
    return candidate.copyWith(
      homingPrecheckFailures:
          List<HomingPrecheckFailureItem>.unmodifiable(merged),
      draftLifecycleState: merged.isEmpty
          ? DraftSlotLifecycleState.restoredInEditor
          : DraftSlotLifecycleState.restoredWithWarning,
      inlineValidationError: merged.isEmpty ? null : merged.first.reasonZh,
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // G-M3-04 弱网超时未决提交锁、7 天防回拨重放、HTTP 200 失败码守卫与人工对账终态
  // ══════════════════════════════════════════════════════════════════════════

  Future<QuickAddCommitOutcome?> _applyPendingWireAttemptOutcome({
    required PendingSubmissionRecord record,
    required PendingWireAttemptResult wireResult,
    required DecimalMoney displayNetAmount,
    required String currencyCode,
    required bool isConfirmed,
    required String tradeTime,
  }) async {
    final EncryptedDraftAndPendingStore? store = _encryptedStore;
    final RequestScopeSnapshot snap = activeScopeCubit.state.snapshot;

    switch (wireResult.kind) {
      case PendingWireOutcomeKind.lockClearedDone:
        if (store != null && snap.hasAuthenticatedSession) {
          await store.clearPendingSubmission(
            serverId: record.slotKey.normalizedServerId,
            userId: record.slotKey.userId,
            groupId: record.slotKey.groupId,
            bookId: record.slotKey.bookId,
          );
          if (state.restoredFromDraftSlotKey != null) {
            await store.deleteDraft(state.restoredFromDraftSlotKey!);
          }
        }
        _publishPendingSummaryToCoordination(
          null,
          stage: PendingRecoveryStage.lockClearedDone,
          requiresRiskAck: false,
          reasonZh: '',
        );

        final int resolvedBillId =
            wireResult.billId ?? record.editingBillId ?? 0;
        final BillLifecycleHeader lifecycle = wireResult.billLifecycle;
        final QuickAddCommitOutcome outcome = QuickAddCommitOutcome(
          billId: resolvedBillId,
          bookId: record.slotKey.bookId,
          orderId: record.orderId,
          billType: record.baseline.billType,
          title: record.baseline.title,
          displayAmount: displayNetAmount,
          currencyCode: currencyCode,
          isConfirmed: isConfirmed,
          tradeTime: tradeTime,
          requestId: record.requestId,
          updatedOrderVersion: wireResult.updatedOrderVersion,
          idempotentReplayed: wireResult.idempotentReplayed,
          billLifecycle: lifecycle,
        );

        // X-Fortune-Bill-Lifecycle 删后回放三态分流
        if (lifecycle == BillLifecycleHeader.recycled ||
            lifecycle == BillLifecycleHeader.deleted) {
          final String lifecycleNotice =
              lifecycle == BillLifecycleHeader.recycled
                  ? '该笔请求早先已入账，且原账单目前位于回收站（未重复记账）'
                  : '该笔请求早先已入账，且原账单已被删除（未重复记账）';
          _emitBlockedToast(lifecycleNotice);
          final int nextCreateBillType =
              BillTypeCapability.of(outcome.billType).allowPublicCreate
                  ? outcome.billType
                  : 1;
          QuickAddState resetAfterLifecycle = QuickAddState(
            bookId: outcome.bookId,
            groupId: record.slotKey.groupId,
            bookBaseCurrency: state.bookBaseCurrency,
            billType: nextCreateBillType,
            tradeTime: _nowTradeTime(),
            dictionaries: state.dictionaries,
            accountsSnapshot: state.accountsSnapshot,
            accountsLoaded: state.accountsLoaded,
            stickyMemory: state.stickyMemory,
            pendingRecoveryStage: PendingRecoveryStage.lockClearedDone,
            lastReplayLifecycleHeader: lifecycle,
            replayLifecycleBannerMessage: lifecycleNotice,
            controllerSyncNonce: state.controllerSyncNonce + 1,
          );
          resetAfterLifecycle =
              _applyDefaultSelectionsForCleanCreate(resetAfterLifecycle);
          emit(resetAfterLifecycle);
          await reloadEncryptedDraftsAndPendingState();
          return outcome;
        }

        // ACTIVE（或空头）正常入账回执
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
          channel: record.pipeline == PendingPipelineKind.orderV2Entry
              ? ReceiptSourceChannel.financeOrderV2
              : ReceiptSourceChannel.quickAdd,
          scopeSnapshot: snap,
          billId: outcome.billId,
          summaryCode:
              '${record.actionType.wireCode}_${outcome.billType}_#${outcome.billId}',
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

        if (record.actionType != PendingActionType.modify) {
          switch (outcome.billType) {
            case 1:
              TelemetryCounterAccumulator.record(
                TelemetryEventKeys.billCreateExpense,
              );
            case 2:
            case 5:
              TelemetryCounterAccumulator.record(
                TelemetryEventKeys.billCreateIncome,
              );
            case 3:
              TelemetryCounterAccumulator.record(
                TelemetryEventKeys.billCreateTransfer,
              );
            case 13:
              TelemetryCounterAccumulator.record(
                TelemetryEventKeys.billCreateRefund,
              );
          }
          if (outcome.orderId != null) {
            TelemetryCounterAccumulator.record(
              TelemetryEventKeys.billOrderLinked,
            );
          }
        }
        coordinationCubit?.notifyBillMutated(
          bookId: outcome.bookId,
          billId: outcome.billId,
          orderId: outcome.orderId,
          mutationAction: record.actionType == PendingActionType.modify
              ? 'quick_add_modify'
              : 'quick_add_create',
        );

        if (receiptOwnerCubit == null) {
          final String sym = QuickAddEquationSummary.currencySymbolForIso(
            outcome.currencyCode,
          );
          final String actionVerb = record.actionType == PendingActionType.modify
              ? '已保存修改'
              : '入账成功';
          toastController?.show(
            '$actionVerb #${outcome.billId} · ${outcome.title} $sym${outcome.displayAmount.abs().toWireFixed2()} ${outcome.currencyCode}',
            severity: MaskedToastSeverity.success,
          );
        } else {
          // GlobalUniqueReceiptBanner 已承载唯一入账回执反馈，显式消隐残余 Toast 避免顶底双通知遮挡
          toastController?.dismiss();
        }

        final int nextCreateBillType =
            BillTypeCapability.of(outcome.billType).allowPublicCreate
                ? outcome.billType
                : 1;
        QuickAddState cleanNext = QuickAddState(
          bookId: outcome.bookId,
          groupId: record.slotKey.groupId,
          bookBaseCurrency: state.bookBaseCurrency,
          billType: nextCreateBillType,
          tradeTime: _nowTradeTime(),
          dictionaries: state.dictionaries,
          accountsSnapshot: state.accountsSnapshot,
          accountsLoaded: state.accountsLoaded,
          stickyMemory: updatedSticky,
          pendingRecoveryStage: PendingRecoveryStage.lockClearedDone,
          lastReplayLifecycleHeader: lifecycle,
          controllerSyncNonce: state.controllerSyncNonce + 1,
        );
        cleanNext = _applyDefaultSelectionsForCleanCreate(cleanNext);
        emit(cleanNext);
        await reloadEncryptedDraftsAndPendingState();
        await _refreshFxRateIfNeeded();
        return outcome;

      case PendingWireOutcomeKind.replayDeferredRetry:
        // 严禁清锁！保留 PendingSubmissionRecord 与原 requestId 不变
        _emitBlockedToast(wireResult.errorMessage);
        emit(
          state.copyWith(
            isSubmitting: false,
            activePendingSubmission: record,
            activeOrderCasConflict: null,
            pendingConflictBizCode: null,
            pendingRecoveryStage: PendingRecoveryStage.replayDeferredRetry,
            pendingStatusMessage: wireResult.errorMessage,
            inlineValidationError: wireResult.errorMessage,
          ),
        );
        _publishPendingSummaryToCoordination(
          record,
          stage: PendingRecoveryStage.replayDeferredRetry,
          requiresRiskAck: state.requiresLegacyDuplicateRiskAck,
          reasonZh: wireResult.errorMessage,
        );
        return null;

      case PendingWireOutcomeKind.replayConflictManual:
        // 28016 / 30016 载荷冲突：立即停止自动重放，保留锁进入人工冲突阻断视图（零成功回执！）
        _emitBlockedToast(
          wireResult.errorMessage,
          severity: MaskedToastSeverity.danger,
        );
        emit(
          state.copyWith(
            isSubmitting: false,
            activePendingSubmission: record,
            activeOrderCasConflict: null,
            pendingConflictBizCode: wireResult.bizCode,
            pendingRecoveryStage: PendingRecoveryStage.replayConflictManual,
            pendingStatusMessage: wireResult.errorMessage,
            inlineValidationError: wireResult.errorMessage,
          ),
        );
        _publishPendingSummaryToCoordination(
          record,
          stage: PendingRecoveryStage.replayConflictManual,
          requiresRiskAck: false,
          reasonZh: wireResult.errorMessage,
        );
        return null;

      case PendingWireOutcomeKind.orderCasConflict:
        // 30011 单据版本冲突：自动拉取远端最新 v{N+1} 单据快照并构建动态差异复核与三路安全出口
        _emitBlockedToast(
          wireResult.errorMessage,
          severity: MaskedToastSeverity.danger,
        );
        final FinanceOrderCasConflictCompareDto casCompare =
            await _buildOrderCasConflictCompareForRecord(record);
        emit(
          state.copyWith(
            isSubmitting: false,
            activePendingSubmission: record,
            activeOrderCasConflict: casCompare,
            pendingConflictBizCode: FortuneBizCodes.orderOptimisticLockConflict,
            pendingRecoveryStage: PendingRecoveryStage.orderCasArbitration,
            pendingStatusMessage: wireResult.errorMessage,
            inlineValidationError: wireResult.errorMessage,
          ),
        );
        _publishPendingSummaryToCoordination(
          record,
          stage: PendingRecoveryStage.orderCasArbitration,
          requiresRiskAck: false,
          reasonZh: wireResult.errorMessage,
        );
        return null;

      case PendingWireOutcomeKind.replayRejectedEditable:
        // 确定性预校验拒绝（103 / 101 / 403 / 停用实体）：服务端确定未入账 -> 销毁失效未决锁（零成功回执！），退回编辑器改稿换全新 requestId！
        if (store != null && snap.hasAuthenticatedSession) {
          await store.clearPendingSubmission(
            serverId: record.slotKey.normalizedServerId,
            userId: record.slotKey.userId,
            groupId: record.slotKey.groupId,
            bookId: record.slotKey.bookId,
          );
        }
        _publishPendingSummaryToCoordination(
          null,
          stage: PendingRecoveryStage.replayRejectedEditable,
          requiresRiskAck: false,
          reasonZh: wireResult.errorMessage,
        );
        final QuickAddDraftFormSnapshot rejectedForm =
            QuickAddDraftFormSnapshot.fromJson(record.formStateJson);
        final QuickAddState editableRestored = _buildStateFromDraftFormSnapshot(
          draftSnap: rejectedForm,
          groupId: record.slotKey.groupId,
          bookId: record.slotKey.bookId,
          bookBaseCurrency: record.bookCurrency,
          dictionaries: state.dictionaries,
          accountsSnapshot: state.accountsSnapshot,
          accountsLoaded: state.accountsLoaded,
          liveOrderContext: state.orderContext,
          liveOrderAction: state.orderAction,
          restoredSlotKey: state.restoredFromDraftSlotKey,
          lifecycleState: state.draftLifecycleState,
          failures: const <HomingPrecheckFailureItem>[],
        ).copyWith(
          isSubmitting: false,
          activePendingSubmission: null,
          pendingRecoveryStage: PendingRecoveryStage.replayRejectedEditable,
          pendingStatusMessage: wireResult.errorMessage,
          inlineValidationError: wireResult.errorMessage,
        );
        _emitBlockedToast(
          wireResult.errorMessage,
          severity: MaskedToastSeverity.danger,
        );
        emit(editableRestored);
        return null;
    }
  }

  /// 重连恢复仲裁入口（对齐《卷 C-01 §8.4 UML 图 8D》）：
  /// - 普通流水管线强制经 [IdempotentReplayLeaseEvaluator] 校验受认证服务端 `HTTP Date` + 单调时钟 `<= 7` 天无回拨租约；
  /// - 超 `7` 天（如第 91/92 天回拨本地时钟至第 6 天）、时钟回拨、缺可信授时或旧 `< 1.8.2` 节点 100% 阻断原键自动重放（`0` 写发包），转入 `LegacyManualReconciliation`！
  Future<PendingRecoveryStage> attemptPendingSubmissionRecovery({
    int? groupIdOverride,
    int? bookIdOverride,
  }) {
    return _submitMutex.synchronized<PendingRecoveryStage>(() async {
      final EncryptedDraftAndPendingStore? store = _encryptedStore;
      final ActiveScopeState scopeState = activeScopeCubit.state;
      final RequestScopeSnapshot snap = scopeState.snapshot;
      if (store == null || !snap.hasAuthenticatedSession || snap.userId == null) {
        return PendingRecoveryStage.none;
      }

      final int targetGroupId =
          groupIdOverride ?? (state.groupId > 0 ? state.groupId : (snap.groupId ?? 0));
      final int targetBookId =
          bookIdOverride ?? (state.bookId > 0 ? state.bookId : (snap.bookId ?? 0));
      if (targetGroupId <= 0 || targetBookId <= 0) {
        return PendingRecoveryStage.none;
      }

      final PendingSubmissionRecord? record = await store.readPendingSubmission(
        serverId: snap.serverId.trim(),
        userId: snap.userId!,
        groupId: targetGroupId,
        bookId: targetBookId,
      );
      if (record == null) {
        return PendingRecoveryStage.none;
      }

      // 已处于 28016 / 30016 人工冲突裁决态或 30011 CAS 差异复核态时严禁继续自动重放原键！
      if (state.pendingRecoveryStage ==
          PendingRecoveryStage.replayConflictManual) {
        return PendingRecoveryStage.replayConflictManual;
      }
      if (state.pendingRecoveryStage ==
              PendingRecoveryStage.orderCasArbitration &&
          state.activeOrderCasConflict != null) {
        return PendingRecoveryStage.orderCasArbitration;
      }

      final DecimalMoney grossMoney =
          DecimalMoney.tryParse(record.baseline.signedAmountText) ??
              DecimalMoney.zero;

      // 分支 A：单据 V2 写管线（持有服务端无 TTL 单据级幂等表，走 OrderV2Replay）
      if (record.pipeline == PendingPipelineKind.orderV2Entry) {
        emit(
          state.copyWith(
            isSubmitting: true,
            activePendingSubmission: record,
            pendingRecoveryStage: PendingRecoveryStage.orderV2Replay,
          ),
        );
        final PendingWireAttemptResult wire =
            await apiService.attemptRawSubmissionWire(
          pipeline: record.pipeline,
          actionType: record.actionType,
          bookId: record.slotKey.bookId,
          dataJson: record.dataJson,
          files: record.replayFiles,
          requestId: record.requestId,
          existingBillId: record.editingBillId,
          orderId: record.orderId,
          authorizer: scopeState.authorizer,
          targetGroupRole: scopeState.groupRole,
        );
        await _applyPendingWireAttemptOutcome(
          record: record,
          wireResult: wire,
          displayNetAmount: grossMoney,
          currencyCode: record.bookCurrency,
          isConfirmed: record.dataJson['confirm'] == true,
          tradeTime: record.dataJson['tradeTime']?.toString() ?? _nowTradeTime(),
        );
        return state.pendingRecoveryStage;
      }

      // 分支 B：普通流水管线 —— 重连仲裁前必发 1 次轻量受认证 HTTPS 只读请求同步实时服务端 HTTP Date（严禁复用断网前旧锚点）
      ServerNodeBaselineInfo? probedBaseline = nodeBaselineProvider?.call();
      bool syncedLiveServerDate = !apiService.hasActiveClient;
      if (apiService.hasActiveClient) {
        if (probedBaseline == null) {
          probedBaseline = await apiService.probeBaselineAndSyncTrustedClock();
          final TrustedServerClockTracker? afterProbe =
              clockTrackerProvider?.call() ?? apiService.activeClockTracker;
          syncedLiveServerDate =
              probedBaseline != null && (afterProbe?.isAnchored ?? false);
        }
        if (!syncedLiveServerDate) {
          try {
            await apiService.fetchRecentUnfilteredBills(
              bookId: record.slotKey.bookId,
              baseCurrency: record.bookCurrency,
              authorizer: scopeState.authorizer,
              targetGroupRole: scopeState.groupRole,
              pageSize: 1,
            );
            syncedLiveServerDate = true;
          } on Object {
            syncedLiveServerDate = false;
          }
        }
      }
      final TrustedServerClockTracker? clock =
          clockTrackerProvider?.call() ?? apiService.activeClockTracker;
      final TrustedServerClockSnapshot? latestClockSnap =
          syncedLiveServerDate ? clock?.currentSnapshot() : null;
      final int? currentLocalWallSec = localWallClockUtcProvider != null
          ? localWallClockUtcProvider!().toUtc().millisecondsSinceEpoch ~/ 1000
          : null;

      final ServerNodeBaselineInfo effectiveBaseline =
          probedBaseline ?? const ServerNodeBaselineInfo.modernFreeze();
      final bool supportsM0S7 =
          effectiveBaseline.supportsM0S4KeysetAndBookRevision;

      final IdempotentReplayLeaseDecision leaseDecision =
          IdempotentReplayLeaseEvaluator.evaluate(
        serverSupportsM0S7Idempotency: supportsM0S7,
        firstAttemptServerEpochSec: record.firstAttemptServerEpochSec,
        firstAttemptBootId: record.bootId,
        firstAttemptMonotonicMs: record.firstAttemptMonotonicMs,
        latestTrustedServerEpochSec: latestClockSnap?.serverUtcEpochSeconds,
        currentBootId: latestClockSnap?.bootId ?? clock?.bootId ?? '',
        currentMonotonicMs:
            latestClockSnap?.monotonicElapsedMs ?? clock?.currentMonotonicMs ?? 0,
        firstAttemptLocalWallEpochSec: record.firstAttemptLocalWallEpochSec,
        currentLocalWallEpochSec: currentLocalWallSec,
      );

      if (leaseDecision.allowAutoIdempotentReplay) {
        emit(
          state.copyWith(
            isSubmitting: true,
            activePendingSubmission: record,
            pendingRecoveryStage: PendingRecoveryStage.ordinaryIdempotentReplay,
          ),
        );
        final PendingWireAttemptResult wire =
            await apiService.attemptRawSubmissionWire(
          pipeline: record.pipeline,
          actionType: record.actionType,
          bookId: record.slotKey.bookId,
          dataJson: record.dataJson,
          files: record.replayFiles,
          requestId: record.requestId,
          existingBillId: record.editingBillId,
          orderId: record.orderId,
          authorizer: scopeState.authorizer,
          targetGroupRole: scopeState.groupRole,
        );
        await _applyPendingWireAttemptOutcome(
          record: record,
          wireResult: wire,
          displayNetAmount: grossMoney,
          currencyCode: record.bookCurrency,
          isConfirmed: record.dataJson['confirm'] == true,
          tradeTime: record.dataJson['tradeTime']?.toString() ?? _nowTradeTime(),
        );
        return state.pendingRecoveryStage;
      }

      // 分支 C：超出 7 天重放租约、时钟回拨、缺失可信 HTTP Date 或旧 < 1.8.2 无幂等节点
      // 100% 禁止自动发送原 requestId 重放写请求（0 写包）！定向回查原账本无筛选最新流水对比候选基线：
      int candidateCount = 0;
      FortuneBillDto? uniqueMatchedBill;
      if (apiService.hasActiveClient) {
        try {
          final BillPageResultDto? recentPage =
              await apiService.fetchRecentUnfilteredBills(
            bookId: record.slotKey.bookId,
            baseCurrency: record.bookCurrency,
            authorizer: scopeState.authorizer,
            targetGroupRole: scopeState.groupRole,
          );
          if (recentPage != null) {
            final Set<int> preKnown = record.baseline.knownTopBillIds.toSet();
            final List<FortuneBillDto> matches = recentPage.rows.where(
              (FortuneBillDto b) {
                if (preKnown.contains(b.billId)) {
                  return false;
                }
                return b.billType == record.baseline.billType &&
                    b.accountId == record.baseline.accountId &&
                    b.toAccountId == record.baseline.toAccountId &&
                    b.amount == grossMoney &&
                    b.title.trim() == record.baseline.title.trim();
              },
            ).toList(growable: false);
            candidateCount = matches.length;
            if (matches.length == 1) {
              uniqueMatchedBill = matches.single;
            }
          }
        } on Object {
          candidateCount = 0;
        }
      }

      if (uniqueMatchedBill != null &&
          record.actionType == PendingActionType.add) {
        await _applyPendingWireAttemptOutcome(
          record: record,
          wireResult: PendingWireAttemptResult(
            kind: PendingWireOutcomeKind.lockClearedDone,
            billId: uniqueMatchedBill.billId,
          ),
          displayNetAmount: grossMoney,
          currencyCode: record.bookCurrency,
          isConfirmed: uniqueMatchedBill.confirm,
          tradeTime: uniqueMatchedBill.tradeTime,
        );
        return PendingRecoveryStage.lockClearedDone;
      }

      // 命中 0 条或 >= 2 条候选：严禁用任何固定等待秒数假定远端已回滚自动解锁，持久驻留 LegacyManualReconciliation！
      final String leaseReasonZh = switch (leaseDecision.rejectReason) {
        ReplayLeaseRejectReason.legacyServerBelow182 =>
          '在账单列表中发现 $candidateCount 条高度相似的近期记录，为避免重复记账，请前往流水页人工核对',
        ReplayLeaseRejectReason.leaseExpiredOver7Days =>
          '该笔待确认记录距首次提交已超过 7 天，为避免重复记账已停止自动补交，请人工核对流水',
        ReplayLeaseRejectReason.serverClockRollbackDetected ||
        ReplayLeaseRejectReason.monotonicClockRollbackDetected ||
        ReplayLeaseRejectReason.localWallClockRollbackAnomaly =>
          '检测到时间校准变化，为避免重复记账已暂停自动补交，请先在流水页人工核对',
        _ => '暂未同步到服务器标准时间，为避免重复记账请先在流水页人工核对',
      };

      _emitBlockedToast(leaseReasonZh);
      emit(
        state.copyWith(
          isSubmitting: false,
          activePendingSubmission: record,
          pendingRecoveryStage: PendingRecoveryStage.legacyManualReconciliation,
          pendingStatusMessage: leaseReasonZh,
          requiresLegacyDuplicateRiskAck: true,
          inlineValidationError: leaseReasonZh,
        ),
      );
      _publishPendingSummaryToCoordination(
        record,
        stage: PendingRecoveryStage.legacyManualReconciliation,
        requiresRiskAck: true,
        reasonZh: leaseReasonZh,
        candidateMatchCount: candidateCount,
      );
      return PendingRecoveryStage.legacyManualReconciliation;
    });
  }

  /// 第二步人工核对终态出口 ①：「已看到入账·清理未决」（仅物理销毁未决锁，绝不重发请求）。
  Future<bool> confirmPendingRecordedAndClearOnly({
    DraftSlotKey? slotKey,
  }) async {
    final EncryptedDraftAndPendingStore? store = _encryptedStore;
    final DraftSlotKey? targetKey =
        slotKey ?? state.activePendingSubmission?.slotKey;
    if (store == null || targetKey == null) {
      return false;
    }
    await store.clearPendingSubmission(
      serverId: targetKey.normalizedServerId,
      userId: targetKey.userId,
      groupId: targetKey.groupId,
      bookId: targetKey.bookId,
    );
    emit(
      state.copyWith(
        activePendingSubmission: null,
        activeOrderCasConflict: null,
        pendingConflictBizCode: null,
        pendingRecoveryStage: PendingRecoveryStage.lockClearedDone,
        pendingStatusMessage: null,
        requiresLegacyDuplicateRiskAck: false,
        inlineValidationError: null,
      ),
    );
    _publishPendingSummaryToCoordination(
      null,
      stage: PendingRecoveryStage.lockClearedDone,
      requiresRiskAck: false,
      reasonZh: '',
    );
    return true;
  }

  /// 第二步人工核对终态出口 ②：「确认未入账·解锁提交」：
  /// - 在旧 `< 1.8.2` 无幂等节点或超 `7` 天租约（`requiresLegacyDuplicateRiskAck == true`）下，
  ///   未勾选风险知悉复选框前 **100% 硬阻断解锁**；
  /// - 勾选后物理清除旧未决锁并将原表单退回极速记账台，下次点击提交将签发**全新 UUIDv4 `requestId`**！
  Future<bool> confirmPendingUnrecordedAndUnlockForResubmit({
    required bool legacyDuplicateRiskAcknowledged,
    DraftSlotKey? slotKey,
  }) async {
    final EncryptedDraftAndPendingStore? store = _encryptedStore;
    final DraftSlotKey? targetKey =
        slotKey ?? state.activePendingSubmission?.slotKey;
    if (store == null || targetKey == null) {
      return false;
    }
    if (state.requiresLegacyDuplicateRiskAck &&
        !legacyDuplicateRiskAcknowledged) {
      const String msg =
          '请先勾选确认已核对流水列表且未入账';
      _emitBlockedToast(msg);
      emit(state.copyWith(inlineValidationError: msg));
      return false;
    }

    final PendingSubmissionRecord? record =
        state.activePendingSubmission ??
            await store.readPendingSubmission(
              serverId: targetKey.normalizedServerId,
              userId: targetKey.userId,
              groupId: targetKey.groupId,
              bookId: targetKey.bookId,
            );
    await store.clearPendingSubmission(
      serverId: targetKey.normalizedServerId,
      userId: targetKey.userId,
      groupId: targetKey.groupId,
      bookId: targetKey.bookId,
    );
    _publishPendingSummaryToCoordination(
      null,
      stage: PendingRecoveryStage.none,
      requiresRiskAck: false,
      reasonZh: '',
    );

    if (record != null) {
      final QuickAddDraftFormSnapshot snapForm =
          QuickAddDraftFormSnapshot.fromJson(record.formStateJson);
      final QuickAddState unlocked = _buildStateFromDraftFormSnapshot(
        draftSnap: snapForm,
        groupId: record.slotKey.groupId,
        bookId: record.slotKey.bookId,
        bookBaseCurrency: record.bookCurrency,
        dictionaries: state.dictionaries,
        accountsSnapshot: state.accountsSnapshot,
        accountsLoaded: state.accountsLoaded,
        liveOrderContext: state.orderContext,
        liveOrderAction: state.orderAction,
        restoredSlotKey: state.restoredFromDraftSlotKey,
        lifecycleState: state.draftLifecycleState,
        failures: const <HomingPrecheckFailureItem>[],
      ).copyWith(
        activePendingSubmission: null,
        pendingRecoveryStage: PendingRecoveryStage.none,
        pendingStatusMessage: null,
        requiresLegacyDuplicateRiskAck: false,
        inlineValidationError: null,
      );
      emit(unlocked);
    } else {
      emit(
        state.copyWith(
          activePendingSubmission: null,
          pendingRecoveryStage: PendingRecoveryStage.none,
          pendingStatusMessage: null,
          requiresLegacyDuplicateRiskAck: false,
          inlineValidationError: null,
        ),
      );
    }
    return true;
  }

  void dismissReplayLifecycleBanner() {
    if (state.replayLifecycleBannerMessage != null) {
      emit(state.copyWith(replayLifecycleBannerMessage: null));
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // G-M4-03 单据 V2 30011 动态 v{N} -> v{N+1} 乐观锁差异复核、全五姿态三路安全出口与 30016 冲突硬阻断
  // ══════════════════════════════════════════════════════════════════════════

  Future<FinanceOrderCasConflictCompareDto>
      _buildOrderCasConflictCompareForRecord(
    PendingSubmissionRecord record,
  ) async {
    final int targetBookId = record.slotKey.bookId;
    final int targetOrderId = record.orderId ?? state.orderContext?.orderId ?? 0;
    final int localExpectedVer =
        record.expectedVersion ?? state.orderContext?.version ?? 1;
    final FinanceOrderQuickAddContextDto? localCtx = state.orderContext;
    final String attemptedActionCode =
        (record.orderActionCode ?? state.orderAction?.actionCode ?? '')
            .trim()
            .toUpperCase();
    final String attemptedLabelZh = state.orderAction?.labelZh ??
        (record.actionType == PendingActionType.modify
            ? '修改单据分录'
            : '新增单据分录');
    final DecimalMoney? draftMoney =
        DecimalMoney.tryParse(record.baseline.signedAmountText);

    FinanceOrderQuickAddContextDto? remoteCtx;
    if (targetOrderId > 0 && apiService.hasActiveClient) {
      try {
        remoteCtx = await apiService.orderV2Port.fetchOrderDetail(
          bookId: targetBookId,
          orderId: targetOrderId,
          authorizer: activeScopeCubit.authorizer,
          targetGroupRole: activeScopeCubit.state.groupRole,
        );
      } on Object {
        remoteCtx = null;
      }
    }

    final FinanceOrderQuickAddContextDto effectiveRemote = remoteCtx ??
        FinanceOrderQuickAddContextDto(
          orderId: targetOrderId,
          bookId: targetBookId,
          orderType: localCtx?.orderType ?? 1,
          status: 1000,
          reconciliationStatus: localCtx?.reconciliationStatus ?? 'READY',
          currencyCode: localCtx?.currencyCode ?? record.bookCurrency,
          version: localExpectedVer + 1,
          title: localCtx?.title ?? '',
          pendingAmount: localCtx?.pendingAmount,
        );

    bool canResubmit = false;
    String blockedReason = '';

    if (remoteCtx == null) {
      canResubmit = false;
      blockedReason = '未能读取远端最新单据快照，刷新重提按钮已锁定，请点击查看最新单据详情核实';
    } else if (effectiveRemote.isClientForcedReadOnlyHardLock) {
      canResubmit = false;
      blockedReason = '远端单据当前处于待核对只读硬锁态，刷新重提按钮已锁定，请选择下方三路安全出口';
    } else if (effectiveRemote.status == 1000) {
      canResubmit = false;
      blockedReason = '关联单据已在其他设备归档关闭，无法继续记入该单据，请选择下方处理方式';
    } else if (record.actionType == PendingActionType.add) {
      final List<OrderActionCapability> remoteActive =
          OrderActionCapability.enrichAllowedActions(
        orderType: effectiveRemote.orderType,
        allowedEntryActions: effectiveRemote.allowedEntryActions,
        reconciliationStatus: effectiveRemote.reconciliationStatus,
        pendingAmount: effectiveRemote.pendingAmount,
      );
      OrderActionCapability? matchedCap;
      for (final OrderActionCapability cap in remoteActive) {
        if (cap.actionCode == attemptedActionCode) {
          matchedCap = cap;
          break;
        }
      }
      if (matchedCap == null) {
        canResubmit = false;
        blockedReason =
            '远端 v${effectiveRemote.version} 允许动作白名单已移除「${attemptedActionCode.isEmpty ? attemptedLabelZh : attemptedActionCode}」，刷新重提按钮已锁定，请选择下方三路安全出口';
      } else if (matchedCap.lockedWhenPendingNonPositive &&
          effectiveRemote.pendingAmount != null &&
          draftMoney != null &&
          draftMoney.compareTo(effectiveRemote.pendingAmount!) > 0) {
        canResubmit = false;
        blockedReason = '本地草稿金额已超出远端最新待结清余额，刷新重提按钮已锁定，请选择下方三路安全出口';
      } else {
        canResubmit = true;
      }
    } else {
      canResubmit = !effectiveRemote.isReadOnlyLocked;
      if (!canResubmit) {
        blockedReason = '远端单据已处于只读锁定态，刷新重提按钮已锁定，请选择下方三路安全出口';
      }
    }

    return FinanceOrderCasConflictCompareDto(
      orderId: targetOrderId,
      bookId: targetBookId,
      localExpectedVersion: localExpectedVer,
      localOrderContext: localCtx,
      remoteLatestContext: effectiveRemote,
      attemptedActionCode:
          attemptedActionCode.isEmpty ? null : attemptedActionCode,
      attemptedOperationLabelZh: attemptedLabelZh,
      draftAmount: draftMoney,
      draftTitle: record.baseline.title,
      draftRemark: record.dataJson['remark']?.toString(),
      canResubmitWithLatestVersion: canResubmit,
      resubmitBlockedReasonZh: blockedReason,
      isEntryCreateOrCopyDraft: record.actionType == PendingActionType.add,
    );
  }

  Future<PendingSubmissionRecord?> _clearActiveOrderConflictPendingLock() async {
    final EncryptedDraftAndPendingStore? store = _encryptedStore;
    final PendingSubmissionRecord? record = state.activePendingSubmission;
    final DraftSlotKey? targetKey = record?.slotKey;
    if (store != null && targetKey != null) {
      await store.clearPendingSubmission(
        serverId: targetKey.normalizedServerId,
        userId: targetKey.userId,
        groupId: targetKey.groupId,
        bookId: targetKey.bookId,
      );
    }
    _publishPendingSummaryToCoordination(
      null,
      stage: PendingRecoveryStage.none,
      requiresRiskAck: false,
      reasonZh: '',
    );
    return record;
  }

  /// `30011` 差异复核通过后点击 `>= 44x44pt`「刷新至 `v{N+1}` 并确认重提」：
  /// 1. 仅在远端仍允许该动作（`canResubmitWithLatestVersion == true`）时放行；
  /// 2. 清理已被服务端 `30011` 确定性拒绝的旧 `v{N}` 未决锁；
  /// 3. 将单据上下文更新至 `v{N+1}`（`expectedVersion = remote.version`）并签发**全新 UUIDv4 `requestId`** 提交！
  Future<QuickAddCommitOutcome?> confirmOrderCasRefreshAndResubmit() async {
    final FinanceOrderCasConflictCompareDto? cas = state.activeOrderCasConflict;
    if (cas == null || !cas.canResubmitWithLatestVersion) {
      if (cas != null && cas.resubmitBlockedReasonZh.isNotEmpty) {
        _emitBlockedToast(
          cas.resubmitBlockedReasonZh,
          severity: MaskedToastSeverity.danger,
        );
      }
      return null;
    }

    final PendingSubmissionRecord? record =
        await _clearActiveOrderConflictPendingLock();
    final OrderActionCapability? refreshedAction = cas.attemptedActionCode != null
        ? OrderActionCapability.lookup(
            orderType: cas.remoteLatestContext.orderType,
            actionCode: cas.attemptedActionCode!,
          )
        : state.orderAction;

    if (record != null) {
      final QuickAddDraftFormSnapshot snapForm =
          QuickAddDraftFormSnapshot.fromJson(record.formStateJson);
      final QuickAddState readyToResubmit = _buildStateFromDraftFormSnapshot(
        draftSnap: snapForm,
        groupId: record.slotKey.groupId,
        bookId: record.slotKey.bookId,
        bookBaseCurrency: record.bookCurrency,
        dictionaries: state.dictionaries,
        accountsSnapshot: state.accountsSnapshot,
        accountsLoaded: state.accountsLoaded,
        liveOrderContext: cas.remoteLatestContext,
        liveOrderAction: refreshedAction,
        restoredSlotKey: state.restoredFromDraftSlotKey,
        lifecycleState: state.draftLifecycleState,
        failures: const <HomingPrecheckFailureItem>[],
      ).copyWith(
        activePendingSubmission: null,
        activeOrderCasConflict: null,
        pendingConflictBizCode: null,
        pendingRecoveryStage: PendingRecoveryStage.none,
        pendingStatusMessage: null,
        inlineValidationError: null,
      );
      emit(readyToResubmit);
    } else {
      emit(
        state.copyWith(
          orderContext: cas.remoteLatestContext,
          orderAction: refreshedAction,
          activePendingSubmission: null,
          activeOrderCasConflict: null,
          pendingConflictBizCode: null,
          pendingRecoveryStage: PendingRecoveryStage.none,
          pendingStatusMessage: null,
          inlineValidationError: null,
        ),
      );
    }

    // 签发全新 UUIDv4 requestId 并携带 expectedVersion = v{N+1} 重提
    return await submit(requestIdOverride: UuidV4Generator.generate());
  }

  /// `30011` 全五姿态统一安全出口 ①：「查看最新单据详情 (`v{N+1}`)」
  /// - 清理已失效的 `v{N}` 冲突锁，重置记账台为干净普通支出新建态（解绑已归档/锁定的旧单据上下文）；
  /// - 在全部五种姿态下收起浮层/滑出面板并锁定跳转至同一 `orderId` 的最新 `v{N+1}` 单据详情页。
  Future<void> escapeOrderCasToViewLatestDetail() async {
    final FinanceOrderCasConflictCompareDto? cas = state.activeOrderCasConflict;
    if (cas == null) {
      return;
    }
    await _clearActiveOrderConflictPendingLock();
    QuickAddState cleanOrdinary = QuickAddState(
      bookId: cas.bookId,
      groupId: state.groupId,
      bookBaseCurrency: state.bookBaseCurrency,
      tradeTime: _nowTradeTime(),
      dictionaries: state.dictionaries,
      accountsSnapshot: state.accountsSnapshot,
      accountsLoaded: state.accountsLoaded,
      stickyMemory: state.stickyMemory,
      controllerSyncNonce: state.controllerSyncNonce + 1,
    );
    cleanOrdinary = _applyDefaultSelectionsForCleanCreate(cleanOrdinary);
    emit(cleanOrdinary);

    coordinationCubit?.requestNavigateToFinanceOrders(
      bookId: cas.bookId,
      focusOrderId: cas.orderId,
      collapseModalEditor: true,
      sourceLabel: '查看单据最新内容 #${cas.orderId}（第 ${cas.remoteVersion} 版）',
    );
  }

  /// `30011` 全五姿态统一安全出口 ②：「改选其他进行中单据」
  /// - 清理已失效的 `v{N}` 冲突锁，100% 保留当前草稿金额/备注/分类/账户，解绑原冲突单据并立即展开进行中单据选择器。
  Future<void> escapeOrderCasToSelectOtherOrder() async {
    final FinanceOrderCasConflictCompareDto? cas = state.activeOrderCasConflict;
    if (cas == null) {
      return;
    }
    final PendingSubmissionRecord? record =
        await _clearActiveOrderConflictPendingLock();
    final int targetOrderType = cas.remoteLatestContext.orderType;
    final int optionsBillType = switch (targetOrderType) {
      2 => 9,
      3 => 11,
      _ => 7,
    };

    QuickAddState nextState = state;
    if (record != null) {
      final QuickAddDraftFormSnapshot snapForm =
          QuickAddDraftFormSnapshot.fromJson(record.formStateJson);
      nextState = _buildStateFromDraftFormSnapshot(
        draftSnap: snapForm,
        groupId: record.slotKey.groupId,
        bookId: record.slotKey.bookId,
        bookBaseCurrency: record.bookCurrency,
        dictionaries: state.dictionaries,
        accountsSnapshot: state.accountsSnapshot,
        accountsLoaded: state.accountsLoaded,
        liveOrderContext: null,
        liveOrderAction: null,
        restoredSlotKey: state.restoredFromDraftSlotKey,
        lifecycleState: state.draftLifecycleState,
        failures: const <HomingPrecheckFailureItem>[],
      );
    }

    final int temporaryPublicBillType =
        (nextState.billType == 2 ||
                nextState.billType == 8 ||
                nextState.billType == 10 ||
                nextState.billType == 11)
            ? 2
            : 1;

    QuickAddState unboundReady = nextState.copyWith(
      sessionMode: QuickAddSessionMode.cleanCreate,
      editingBillId: null,
      copySourceBillId: null,
      orderContext: null,
      orderAction: null,
      billType: temporaryPublicBillType,
      isOrderPickerExpanded: true,
      activePendingSubmission: null,
      activeOrderCasConflict: null,
      pendingConflictBizCode: null,
      pendingRecoveryStage: PendingRecoveryStage.none,
      pendingStatusMessage: null,
      inlineValidationError: null,
      controllerSyncNonce: state.controllerSyncNonce + 1,
    );
    unboundReady = _applyDefaultSelectionsForCleanCreate(unboundReady);
    emit(unboundReady);
    await loadSelectableOrderOptions(forBillType: optionsBillType);
  }

  /// `30011` 全五姿态统一安全出口 ③：「转为普通流水草稿」
  /// - 针对新建/复制单据分录草稿：清理旧 `v{N}` 冲突锁，完整保留已填写的金额、分类、账户、成员、标签、时间、备注与新选附件，
  ///   剥离 `orderId / orderComponent / expectedVersion` 后转为当前账本普通收支草稿，零数据丢失！
  Future<bool> escapeOrderCasToOrdinaryBillDraft() async {
    final FinanceOrderCasConflictCompareDto? cas = state.activeOrderCasConflict;
    if (cas == null) {
      return false;
    }
    final PendingSubmissionRecord? record =
        await _clearActiveOrderConflictPendingLock();

    QuickAddState baseRestored = state;
    if (record != null) {
      final QuickAddDraftFormSnapshot snapForm =
          QuickAddDraftFormSnapshot.fromJson(record.formStateJson);
      baseRestored = _buildStateFromDraftFormSnapshot(
        draftSnap: snapForm,
        groupId: record.slotKey.groupId,
        bookId: record.slotKey.bookId,
        bookBaseCurrency: record.bookCurrency,
        dictionaries: state.dictionaries,
        accountsSnapshot: state.accountsSnapshot,
        accountsLoaded: state.accountsLoaded,
        liveOrderContext: null,
        liveOrderAction: null,
        restoredSlotKey: state.restoredFromDraftSlotKey,
        lifecycleState: state.draftLifecycleState,
        failures: const <HomingPrecheckFailureItem>[],
      );
    }

    final int mappedOrdinaryBillType =
        (baseRestored.billType == 2 ||
                baseRestored.billType == 8 ||
                baseRestored.billType == 10 ||
                baseRestored.billType == 11)
            ? 2
            : 1;

    QuickAddState converted = baseRestored.copyWith(
      sessionMode: QuickAddSessionMode.cleanCreate,
      billType: mappedOrdinaryBillType,
      editingBillId: null,
      copySourceBillId: null,
      copySourceBillTitle: '',
      modifiedSinceCopy: false,
      preCopyBuffer: null,
      orderContext: null,
      orderAction: null,
      isOrderPickerExpanded: false,
      activePendingSubmission: null,
      activeOrderCasConflict: null,
      pendingConflictBizCode: null,
      pendingRecoveryStage: PendingRecoveryStage.none,
      pendingStatusMessage: null,
      inlineValidationError: null,
      controllerSyncNonce: state.controllerSyncNonce + 1,
    );
    converted = _applyDefaultSelectionsForCleanCreate(converted);
    emit(converted);
    _emitBlockedToast(
      '已剥离单据绑定并转为当前账本普通${mappedOrdinaryBillType == 2 ? "收入" : "支出"}草稿',
      severity: MaskedToastSeverity.info,
    );
    return true;
  }

  /// `30016`（`ORDER_REQUEST_CONFLICT`）出口 ①：保持冲突保护锁不假装成功，跳转单据详情核实远端分录状态。
  void inspectOrderEntriesFor30016Conflict() {
    final PendingSubmissionRecord? rec = state.activePendingSubmission;
    final int targetBookId = rec?.slotKey.bookId ?? state.bookId;
    final int? targetOrderId = rec?.orderId ?? state.orderContext?.orderId;
    if (targetBookId <= 0) {
      return;
    }
    coordinationCubit?.requestNavigateToFinanceOrders(
      bookId: targetBookId,
      focusOrderId: targetOrderId,
      collapseModalEditor: true,
      sourceLabel: '查看单据最新明细',
    );
  }

  /// `30016`（`ORDER_REQUEST_CONFLICT`）出口 ②：确认未入账后销毁冲突旧锁并返回编辑器，下次提交签发全新 UUIDv4 `requestId`。
  Future<bool> unlock30016ConflictAndRotateNewRequestId() async {
    final PendingSubmissionRecord? record =
        await _clearActiveOrderConflictPendingLock();
    if (record != null) {
      final QuickAddDraftFormSnapshot snapForm =
          QuickAddDraftFormSnapshot.fromJson(record.formStateJson);
      FinanceOrderQuickAddContextDto? latestOrderCtx = state.orderContext;
      if (record.orderId != null && apiService.hasActiveClient) {
        try {
          latestOrderCtx = await apiService.orderV2Port.fetchOrderDetail(
            bookId: record.slotKey.bookId,
            orderId: record.orderId!,
            authorizer: activeScopeCubit.authorizer,
            targetGroupRole: activeScopeCubit.state.groupRole,
          );
        } on Object {
          latestOrderCtx = state.orderContext;
        }
      }
      final OrderActionCapability? latestAction =
          (latestOrderCtx != null && snapForm.orderActionCode != null)
              ? OrderActionCapability.lookup(
                  orderType: latestOrderCtx.orderType,
                  actionCode: snapForm.orderActionCode!,
                )
              : state.orderAction;
      final QuickAddState unlocked = _buildStateFromDraftFormSnapshot(
        draftSnap: snapForm,
        groupId: record.slotKey.groupId,
        bookId: record.slotKey.bookId,
        bookBaseCurrency: record.bookCurrency,
        dictionaries: state.dictionaries,
        accountsSnapshot: state.accountsSnapshot,
        accountsLoaded: state.accountsLoaded,
        liveOrderContext: latestOrderCtx,
        liveOrderAction: latestAction,
        restoredSlotKey: state.restoredFromDraftSlotKey,
        lifecycleState: state.draftLifecycleState,
        failures: const <HomingPrecheckFailureItem>[],
      ).copyWith(
        activePendingSubmission: null,
        activeOrderCasConflict: null,
        pendingConflictBizCode: null,
        pendingRecoveryStage: PendingRecoveryStage.none,
        pendingStatusMessage: null,
        inlineValidationError: null,
      );
      emit(unlocked);
      return true;
    }
    emit(
      state.copyWith(
        activePendingSubmission: null,
        activeOrderCasConflict: null,
        pendingConflictBizCode: null,
        pendingRecoveryStage: PendingRecoveryStage.none,
        pendingStatusMessage: null,
        inlineValidationError: null,
      ),
    );
    return true;
  }

  void _publishPendingSummaryToCoordination(
    PendingSubmissionRecord? record, {
    required PendingRecoveryStage stage,
    required bool requiresRiskAck,
    required String reasonZh,
    int? candidateMatchCount,
  }) {
    if (record == null) {
      coordinationCubit?.publishWeakNetPendingState(null);
      return;
    }
    final DecimalMoney amt =
        DecimalMoney.tryParse(record.baseline.signedAmountText) ??
            DecimalMoney.zero;
    coordinationCubit?.publishWeakNetPendingState(
      WeakNetPendingSummaryDto(
        slotKey: record.slotKey,
        requestId: record.requestId,
        stage: stage,
        billType: record.baseline.billType,
        title: record.baseline.title,
        signedAmount: amt,
        currencyCode: record.bookCurrency,
        requiresLegacyDuplicateRiskAck: requiresRiskAck,
        statusReasonZh: reasonZh,
        candidateMatchCount: candidateMatchCount,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _scopeSubscription?.cancel();
    await _coordSubscription?.cancel();
    await super.close();
  }
}

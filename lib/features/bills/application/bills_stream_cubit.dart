import 'dart:async';
import 'dart:typed_data';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/bills/data/bill_import_export_models_and_service.dart';
import 'package:fortuneboot/features/bills/data/bills_models_and_service.dart';
import 'package:meta/meta.dart';

/// 按日分组分段聚合模型（仅在 `orderColumn == BillSortColumn.tradeTime`「按日分组」模式下激活）。
@immutable
class BillDayGroupSection extends Equatable {
  BillDayGroupSection({
    required this.dateKey,
    required List<FortuneBillDto> bills,
    required this.dayInflowSubtotal,
    required this.dayOutflowSubtotal,
  }) : bills = List<FortuneBillDto>.unmodifiable(bills);

  final String dateKey;
  final List<FortuneBillDto> bills;
  final DecimalMoney dayInflowSubtotal;
  final DecimalMoney dayOutflowSubtotal;

  @override
  List<Object?> get props => <Object?>[
        dateKey,
        bills,
        dayInflowSubtotal,
        dayOutflowSubtotal,
      ];
}

/// 主流水时间轴与大额平铺分析台状态（闭合门禁 `G-M3-01`）。
@immutable
class BillsStreamState extends Equatable {
  BillsStreamState({
    this.isLoadingFirstPage = false,
    this.isLoadingMore = false,
    this.isOfflinePreview = false,
    BillStreamFilterQuery? filter,
    this.recycleBinMode = false,
    this.apiXray = false,
    this.isFilterPanelExpanded = false,
    List<FortuneBillDto> items = const <FortuneBillDto>[],
    Set<int> loadedBillIds = const <int>{},
    this.totalCount = 0,
    this.anchorBookRevision,
    this.activePaginationMode = BillPaginationMode.offset,
    this.currentOffsetPageNum = 1,
    this.nextCursorTradeTime,
    this.nextCursorAmount,
    this.nextCursorBillId,
    this.hasMorePages = false,
    this.usedLegacyMultiTypeMerge = false,
    this.fxQuarantinedCount = 0,
    this.timeQuarantinedCount = 0,
    this.conversionIncomplete = false,
    this.watermarkReanchoredBannerVisible = false,
    this.watermarkReanchorMessage,
    this.reanchorTriggerCount = 0,
    this.highlightedBillId,
    this.detailSheetBillId,
    this.pendingDeleteConfirmBillId,
    this.mutatingBillId,
    this.pageErrorMessage,
    this.validationOrActionError,
    BookFilterDictionariesSnapshot? dictionaries,
    List<EnabledAccountOptionDto> enabledAccounts =
        const <EnabledAccountOptionDto>[],
    this.baseCurrency = 'CNY',
    this.activeWeakNetPending,
    this.timeoutFlatVerifyMode = false,
    this.preVerifyFilterSnapshot,
    this.legacyDuplicateRiskAckChecked = false,
    this.isExportingDualCurrencyCsv = false,
    this.csvExportSuccessMessage,
    this.csvExportBlockedOrErrorMessage,
    this.lastCsvExportRowCount,
  })  : filter = filter ?? BillStreamFilterQuery.initial,
        items = List<FortuneBillDto>.unmodifiable(items),
        loadedBillIds = Set<int>.unmodifiable(loadedBillIds),
        dictionaries = dictionaries ?? BookFilterDictionariesSnapshot.empty,
        enabledAccounts =
            List<EnabledAccountOptionDto>.unmodifiable(enabledAccounts);

  final bool isLoadingFirstPage;
  final bool isLoadingMore;
  final bool isOfflinePreview;

  final BillStreamFilterQuery filter;

  /// `false` 为主流水列表，`true` 为物理分列的「流水回收站」视图。
  final bool recycleBinMode;

  /// `</> 接口 X-Ray` 契约显影开关。
  final bool apiXray;
  final bool isFilterPanelExpanded;

  final List<FortuneBillDto> items;
  final Set<int> loadedBillIds;
  final int totalCount;

  /// 首页记录的一致性快照账本水位号（`PageDTO.bookRevision`）。
  final int? anchorBookRevision;
  final BillPaginationMode activePaginationMode;
  final int currentOffsetPageNum;

  final String? nextCursorTradeTime;

  /// 无损十进制字符串金额游标（防 `double` 漂移）。
  final String? nextCursorAmount;
  final int? nextCursorBillId;

  final bool hasMorePages;
  final bool usedLegacyMultiTypeMerge;

  /// `M0-S5` 隔离元数据。
  final int fxQuarantinedCount;
  final int timeQuarantinedCount;
  final bool conversionIncomplete;

  /// `bookRevision` 水位漂移自动重锚提示状态。
  final bool watermarkReanchoredBannerVisible;
  final String? watermarkReanchorMessage;
  final int reanchorTriggerCount;

  /// `ReceiptOwnerCubit` 或总览穿透触发的 `#billId` 青绿高亮聚焦目标。
  final int? highlightedBillId;

  /// 入账回执卡按 `#billId` 直达或点击查看详情展开的目标流水 `billId`。
  final int? detailSheetBillId;

  /// 行级删除二次确认展开目标 `billId`。
  final int? pendingDeleteConfirmBillId;
  final int? mutatingBillId;

  final String? pageErrorMessage;
  final String? validationOrActionError;

  final BookFilterDictionariesSnapshot dictionaries;
  final List<EnabledAccountOptionDto> enabledAccounts;
  final String baseCurrency;

  /// `G-M3-04` 弱网超时未决提交摘要与两步严格分离的人工对账状态（《卷 A-02 §6.1》）。
  final WeakNetPendingSummaryDto? activeWeakNetPending;
  final bool timeoutFlatVerifyMode;
  final BillStreamPreVerifySnapshot? preVerifyFilterSnapshot;
  final bool legacyDuplicateRiskAckChecked;

  /// `G-M3-05` 本地双币种 `\uFEFF` UTF-8 BOM 防公式注入对账 CSV 导出状态。
  final bool isExportingDualCurrencyCsv;
  final String? csvExportSuccessMessage;
  final String? csvExportBlockedOrErrorMessage;
  final int? lastCsvExportRowCount;

  bool get isLargeAmountFlatMode =>
      filter.orderColumn == BillSortColumn.convertedAmount;

  bool get shouldShowFxQuarantineAmberBanner =>
      conversionIncomplete ||
      fxQuarantinedCount > 0 ||
      (isLargeAmountFlatMode &&
          activePaginationMode == BillPaginationMode.offset &&
          fxQuarantinedCount > 0);

  /// 按日分组分段列表（仅在 `orderColumn == tradeTime` 时生成；大额平铺模式收起按日分组头改为纯平铺）。
  List<BillDayGroupSection> get dayGroupedSections {
    if (isLargeAmountFlatMode || timeoutFlatVerifyMode || items.isEmpty) {
      return const <BillDayGroupSection>[];
    }
    final List<BillDayGroupSection> sections = <BillDayGroupSection>[];
    String? curDate;
    List<FortuneBillDto> bucket = <FortuneBillDto>[];
    DecimalMoney inflowSum = DecimalMoney.zero;
    DecimalMoney outflowSum = DecimalMoney.zero;

    void flushBucket() {
      if (curDate != null && bucket.isNotEmpty) {
        sections.add(
          BillDayGroupSection(
            dateKey: curDate,
            bills: bucket,
            dayInflowSubtotal: inflowSum,
            dayOutflowSubtotal: outflowSum,
          ),
        );
      }
    }

    for (final FortuneBillDto bill in items) {
      final String dk = bill.tradeDateKey;
      if (dk != curDate) {
        flushBucket();
        curDate = dk;
        bucket = <FortuneBillDto>[];
        inflowSum = DecimalMoney.zero;
        outflowSum = DecimalMoney.zero;
      }
      bucket.add(bill);
      if (bill.include) {
        final DecimalMoney? baseAmt = bill.resolveEffectiveBookConvertedAmount(
          bookBaseCurrency: baseCurrency,
        );
        if (baseAmt != null) {
          final SignedBillAccountingDisplay acc =
              bill.resolveAccountingDisplay(targetAmount: baseAmt);
          if (acc.flowDirection == AccountingFlowDirection.inflow) {
            inflowSum = inflowSum + acc.signedDisplayMoney.abs();
          } else if (acc.flowDirection == AccountingFlowDirection.outflow) {
            outflowSum = outflowSum + acc.signedDisplayMoney.abs();
          }
        }
      }
    }
    flushBucket();
    return sections;
  }

  BillsStreamState copyWith({
    bool? isLoadingFirstPage,
    bool? isLoadingMore,
    bool? isOfflinePreview,
    BillStreamFilterQuery? filter,
    bool? recycleBinMode,
    bool? apiXray,
    bool? isFilterPanelExpanded,
    List<FortuneBillDto>? items,
    Set<int>? loadedBillIds,
    int? totalCount,
    int? anchorBookRevision,
    bool clearAnchorBookRevision = false,
    BillPaginationMode? activePaginationMode,
    int? currentOffsetPageNum,
    String? nextCursorTradeTime,
    bool clearNextCursorTradeTime = false,
    String? nextCursorAmount,
    bool clearNextCursorAmount = false,
    int? nextCursorBillId,
    bool clearNextCursorBillId = false,
    bool? hasMorePages,
    bool? usedLegacyMultiTypeMerge,
    int? fxQuarantinedCount,
    int? timeQuarantinedCount,
    bool? conversionIncomplete,
    bool? watermarkReanchoredBannerVisible,
    String? watermarkReanchorMessage,
    bool clearWatermarkReanchorMessage = false,
    int? reanchorTriggerCount,
    int? highlightedBillId,
    bool clearHighlightedBillId = false,
    int? detailSheetBillId,
    bool clearDetailSheetBillId = false,
    int? pendingDeleteConfirmBillId,
    bool clearPendingDeleteConfirmBillId = false,
    int? mutatingBillId,
    bool clearMutatingBillId = false,
    String? pageErrorMessage,
    bool clearPageErrorMessage = false,
    String? validationOrActionError,
    bool clearValidationOrActionError = false,
    BookFilterDictionariesSnapshot? dictionaries,
    List<EnabledAccountOptionDto>? enabledAccounts,
    String? baseCurrency,
    WeakNetPendingSummaryDto? activeWeakNetPending,
    bool clearActiveWeakNetPending = false,
    bool? timeoutFlatVerifyMode,
    BillStreamPreVerifySnapshot? preVerifyFilterSnapshot,
    bool clearPreVerifyFilterSnapshot = false,
    bool? legacyDuplicateRiskAckChecked,
    bool? isExportingDualCurrencyCsv,
    String? csvExportSuccessMessage,
    bool clearCsvExportSuccessMessage = false,
    String? csvExportBlockedOrErrorMessage,
    bool clearCsvExportBlockedOrErrorMessage = false,
    int? lastCsvExportRowCount,
  }) {
    return BillsStreamState(
      isLoadingFirstPage: isLoadingFirstPage ?? this.isLoadingFirstPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isOfflinePreview: isOfflinePreview ?? this.isOfflinePreview,
      filter: filter ?? this.filter,
      recycleBinMode: recycleBinMode ?? this.recycleBinMode,
      apiXray: apiXray ?? this.apiXray,
      isFilterPanelExpanded:
          isFilterPanelExpanded ?? this.isFilterPanelExpanded,
      items: items ?? this.items,
      loadedBillIds: loadedBillIds ?? this.loadedBillIds,
      totalCount: totalCount ?? this.totalCount,
      anchorBookRevision: clearAnchorBookRevision
          ? null
          : (anchorBookRevision ?? this.anchorBookRevision),
      activePaginationMode: activePaginationMode ?? this.activePaginationMode,
      currentOffsetPageNum: currentOffsetPageNum ?? this.currentOffsetPageNum,
      nextCursorTradeTime: clearNextCursorTradeTime
          ? null
          : (nextCursorTradeTime ?? this.nextCursorTradeTime),
      nextCursorAmount: clearNextCursorAmount
          ? null
          : (nextCursorAmount ?? this.nextCursorAmount),
      nextCursorBillId: clearNextCursorBillId
          ? null
          : (nextCursorBillId ?? this.nextCursorBillId),
      hasMorePages: hasMorePages ?? this.hasMorePages,
      usedLegacyMultiTypeMerge:
          usedLegacyMultiTypeMerge ?? this.usedLegacyMultiTypeMerge,
      fxQuarantinedCount: fxQuarantinedCount ?? this.fxQuarantinedCount,
      timeQuarantinedCount: timeQuarantinedCount ?? this.timeQuarantinedCount,
      conversionIncomplete: conversionIncomplete ?? this.conversionIncomplete,
      watermarkReanchoredBannerVisible: watermarkReanchoredBannerVisible ??
          this.watermarkReanchoredBannerVisible,
      watermarkReanchorMessage: clearWatermarkReanchorMessage
          ? null
          : (watermarkReanchorMessage ?? this.watermarkReanchorMessage),
      reanchorTriggerCount: reanchorTriggerCount ?? this.reanchorTriggerCount,
      highlightedBillId: clearHighlightedBillId
          ? null
          : (highlightedBillId ?? this.highlightedBillId),
      detailSheetBillId: clearDetailSheetBillId
          ? null
          : (detailSheetBillId ?? this.detailSheetBillId),
      pendingDeleteConfirmBillId: clearPendingDeleteConfirmBillId
          ? null
          : (pendingDeleteConfirmBillId ?? this.pendingDeleteConfirmBillId),
      mutatingBillId:
          clearMutatingBillId ? null : (mutatingBillId ?? this.mutatingBillId),
      pageErrorMessage: clearPageErrorMessage
          ? null
          : (pageErrorMessage ?? this.pageErrorMessage),
      validationOrActionError: clearValidationOrActionError
          ? null
          : (validationOrActionError ?? this.validationOrActionError),
      dictionaries: dictionaries ?? this.dictionaries,
      enabledAccounts: enabledAccounts ?? this.enabledAccounts,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      activeWeakNetPending: clearActiveWeakNetPending
          ? null
          : (activeWeakNetPending ?? this.activeWeakNetPending),
      timeoutFlatVerifyMode:
          timeoutFlatVerifyMode ?? this.timeoutFlatVerifyMode,
      preVerifyFilterSnapshot: clearPreVerifyFilterSnapshot
          ? null
          : (preVerifyFilterSnapshot ?? this.preVerifyFilterSnapshot),
      legacyDuplicateRiskAckChecked:
          legacyDuplicateRiskAckChecked ?? this.legacyDuplicateRiskAckChecked,
      isExportingDualCurrencyCsv:
          isExportingDualCurrencyCsv ?? this.isExportingDualCurrencyCsv,
      csvExportSuccessMessage: clearCsvExportSuccessMessage
          ? null
          : (csvExportSuccessMessage ?? this.csvExportSuccessMessage),
      csvExportBlockedOrErrorMessage: clearCsvExportBlockedOrErrorMessage
          ? null
          : (csvExportBlockedOrErrorMessage ??
              this.csvExportBlockedOrErrorMessage),
      lastCsvExportRowCount:
          lastCsvExportRowCount ?? this.lastCsvExportRowCount,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isLoadingFirstPage,
        isLoadingMore,
        isOfflinePreview,
        filter,
        recycleBinMode,
        apiXray,
        isFilterPanelExpanded,
        items,
        loadedBillIds,
        totalCount,
        anchorBookRevision,
        activePaginationMode,
        currentOffsetPageNum,
        nextCursorTradeTime,
        nextCursorAmount,
        nextCursorBillId,
        hasMorePages,
        usedLegacyMultiTypeMerge,
        fxQuarantinedCount,
        timeQuarantinedCount,
        conversionIncomplete,
        watermarkReanchoredBannerVisible,
        watermarkReanchorMessage,
        reanchorTriggerCount,
        highlightedBillId,
        detailSheetBillId,
        pendingDeleteConfirmBillId,
        mutatingBillId,
        pageErrorMessage,
        validationOrActionError,
        dictionaries,
        enabledAccounts,
        baseCurrency,
        activeWeakNetPending,
        timeoutFlatVerifyMode,
        preVerifyFilterSnapshot,
        legacyDuplicateRiskAckChecked,
        isExportingDualCurrencyCsv,
        csvExportSuccessMessage,
        csvExportBlockedOrErrorMessage,
        lastCsvExportRowCount,
      ];
}

/// `L2` 主流水双同向键集游标分页、`bookRevision` 水位重锚与 13 项筛选引擎（闭合门禁 `G-M3-01`）。
class BillsStreamCubit extends Cubit<BillsStreamState> {
  BillsStreamCubit({
    required BillsApiService apiService,
    required ActiveScopeCubit activeScopeCubit,
    BookFilterDictionariesLookupPort? dictionariesLookupPort,
    GroupEnabledAccountsLookupPort? accountsLookupPort,
    ReceiptOwnerCubit? receiptOwnerCubit,
    BillStreamCoordinationCubit? coordinationCubit,
    BusinessModalHostCubit? modalHostCubit,
    BillImportExportApiService? importExportApiService,
    DocumentExportPort? documentExportPort,
    ServerNodeBaselineInfo Function()? nodeBaselineProvider,
    this.pageSize = 20,
    this.autoProbeMultiBillTypesWhenUnknown = false,
    bool autoLoadOnInit = true,
  })  : _apiService = apiService,
        _activeScopeCubit = activeScopeCubit,
        _dictionariesLookupPort = dictionariesLookupPort,
        _accountsLookupPort = accountsLookupPort,
        _receiptOwnerCubit = receiptOwnerCubit,
        _coordinationCubit = coordinationCubit,
        _modalHostCubit = modalHostCubit,
        _importExportApiService = importExportApiService ??
            BillImportExportApiService(
              apiClientProvider: apiService.apiClientProvider,
              billsApiService: apiService,
            ),
        _documentExportPort = documentExportPort,
        _nodeBaselineProvider = nodeBaselineProvider,
        super(BillsStreamState()) {
    _scopeSubscription = _activeScopeCubit.stream.listen(_onScopeChanged);
    _receiptSubscription =
        _receiptOwnerCubit?.stream.listen(_onReceiptStateChanged);
    _coordSubscription =
        _coordinationCubit?.stream.listen(_onCoordinationChanged);

    final ReceiptOwnerState? initialReceipt = _receiptOwnerCubit?.state;
    if (initialReceipt != null &&
        initialReceipt.hasActiveReceipt &&
        initialReceipt.billId != null) {
      emit(state.copyWith(highlightedBillId: initialReceipt.billId));
    }
    final WeakNetPendingSummaryDto? initialPending =
        _coordinationCubit?.state.activeWeakNetPending;
    if (initialPending != null) {
      emit(state.copyWith(activeWeakNetPending: initialPending));
    }

    if (autoLoadOnInit) {
      unawaited(initializeForCurrentBook());
    }
  }

  final BillsApiService _apiService;
  final ActiveScopeCubit _activeScopeCubit;
  final BookFilterDictionariesLookupPort? _dictionariesLookupPort;
  final GroupEnabledAccountsLookupPort? _accountsLookupPort;
  final ReceiptOwnerCubit? _receiptOwnerCubit;
  final BillStreamCoordinationCubit? _coordinationCubit;
  final BusinessModalHostCubit? _modalHostCubit;
  final BillImportExportApiService _importExportApiService;
  final DocumentExportPort? _documentExportPort;
  final ServerNodeBaselineInfo Function()? _nodeBaselineProvider;

  final int pageSize;
  final bool autoProbeMultiBillTypesWhenUnknown;

  static const int _maxReanchorPagesCap = 8;
  static const int _maxReanchorRetryPasses = 2;

  StreamSubscription<ActiveScopeState>? _scopeSubscription;
  StreamSubscription<ReceiptOwnerState>? _receiptSubscription;
  StreamSubscription<BillStreamCoordinationState>? _coordSubscription;

  int _lastObservedScopeRevision = -1;
  int _lastObservedBookMutationCounter = 0;
  bool _suppressScopeResetDuringWeakNetStep1 = false;
  LegacyMergedBillsSnapshot? _cachedLegacyMergedSnapshot;
  final Map<String, bool> _probedMultiBillTypesCache = <String, bool>{};
  final Map<int, List<FortuneFileVo>> _billFilesMemoryCache =
      <int, List<FortuneFileVo>>{};

  bool get hasConnectedApiClient => _apiService.hasConnectedClient;

  List<FortuneFileVo>? getCachedBillFiles(int billId) =>
      _billFilesMemoryCache[billId];

  void _onScopeChanged(ActiveScopeState nextScope) {
    final int rev = nextScope.snapshot.scopeRevision;
    if (rev == _lastObservedScopeRevision) {
      return;
    }
    _lastObservedScopeRevision = rev;
    _cachedLegacyMergedSnapshot = null;
    _billFilesMemoryCache.clear();
    if (_suppressScopeResetDuringWeakNetStep1) {
      return;
    }
    // 切换账本后重置旧账本游标、水位与高亮，保留尚未解决的跨账本弱网未决摘要
    emit(
      BillsStreamState(
        apiXray: state.apiXray,
        baseCurrency: nextScope.snapshot.baseCurrency,
        activeWeakNetPending: state.activeWeakNetPending,
      ),
    );
    unawaited(initializeForCurrentBook());
  }

  void _onReceiptStateChanged(ReceiptOwnerState receipt) {
    if (isClosed) {
      return;
    }
    if (!receipt.hasActiveReceipt || receipt.billId == null) {
      return;
    }
    final RequestScopeSnapshot snap = _activeScopeCubit.currentScopeSnapshot;
    if (snap.matchesGeneration(
      expectedEpoch: receipt.sessionEpoch,
      expectedRevision: receipt.scopeRevision,
    )) {
      emit(state.copyWith(highlightedBillId: receipt.billId));
    }
  }

  void _onCoordinationChanged(BillStreamCoordinationState coord) {
    if (isClosed) {
      return;
    }
    if (coord.activeWeakNetPending != state.activeWeakNetPending) {
      if (coord.activeWeakNetPending == null) {
        emit(
          state.copyWith(
            clearActiveWeakNetPending: true,
            timeoutFlatVerifyMode: false,
            legacyDuplicateRiskAckChecked: false,
          ),
        );
      } else {
        final bool changedPendingKey =
            state.activeWeakNetPending?.slotKey !=
                coord.activeWeakNetPending!.slotKey ||
            state.activeWeakNetPending?.requestId !=
                coord.activeWeakNetPending!.requestId;
        emit(
          state.copyWith(
            activeWeakNetPending: coord.activeWeakNetPending,
            timeoutFlatVerifyMode:
                !changedPendingKey && state.timeoutFlatVerifyMode,
            legacyDuplicateRiskAckChecked:
                !changedPendingKey && state.legacyDuplicateRiskAckChecked,
          ),
        );
      }
    }
    final int? activeBookId = _activeScopeCubit.currentScopeSnapshot.bookId;
    if (coord.bookMutationCounter != _lastObservedBookMutationCounter) {
      _lastObservedBookMutationCounter = coord.bookMutationCounter;
      if ((coord.lastMutationAction.startsWith('quick_add_') ||
              coord.lastMutationAction.startsWith('bill_import_')) &&
          (activeBookId == null || coord.lastMutatedBookId == activeBookId)) {
        _cachedLegacyMergedSnapshot = null;
        _billFilesMemoryCache.clear();
        unawaited(loadFirstPage());
      }
    }

    final BillStreamNavigationIntent? intent = coord.pendingNavigationIntent;
    if (intent == null) {
      return;
    }
    if (activeBookId != null && intent.bookId != activeBookId) {
      return;
    }
    _coordinationCubit?.consumeNavigationIntent(intent.intentNonce);
    _cachedLegacyMergedSnapshot = null;
    emit(
      state.copyWith(
        filter: intent.presetFilter,
        recycleBinMode: intent.openRecycleBin,
        highlightedBillId: intent.focusBillId,
        clearHighlightedBillId: intent.focusBillId == null,
        detailSheetBillId: intent.openDetailSheet ? intent.focusBillId : null,
        clearDetailSheetBillId: !intent.openDetailSheet,
        clearValidationOrActionError: true,
        clearPageErrorMessage: true,
      ),
    );
    unawaited(loadFirstPage());
  }

  /// 从主流水行发起「编辑流水」（`4/6` 与孤立 `7..12` 前置 0 包阻断）。
  void requestEditBillInQuickAdd(FortuneBillDto bill) {
    if (bill.billType == 4 ||
        bill.billType == 6 ||
        (bill.capability.requiresOrderV2ForEditOrCopy && bill.orderId == null)) {
      emit(
        state.copyWith(
          validationOrActionError:
              '${bill.capability.labelZh} 不支持在记账台编辑',
        ),
      );
      return;
    }
    _coordinationCubit?.requestOpenQuickAdd(
      kind: QuickAddLaunchKind.editExisting,
      bookId: bill.bookId,
      groupId: _activeScopeCubit.currentScopeSnapshot.groupId,
      initialBillType: bill.billType,
      sourceBill: bill,
    );
  }

  /// 从主流水行发起「复制同款」（`4/6` 与孤立 `7..12` 前置 0 包阻断）。
  void requestCopyBillInQuickAdd(FortuneBillDto bill) {
    if (bill.billType == 4 ||
        bill.billType == 6 ||
        (bill.capability.requiresOrderV2ForEditOrCopy && bill.orderId == null)) {
      emit(
        state.copyWith(
          validationOrActionError:
              '${bill.capability.labelZh} 不支持复制同款',
        ),
      );
      return;
    }
    _coordinationCubit?.requestOpenQuickAdd(
      kind: QuickAddLaunchKind.copySameStyle,
      bookId: bill.bookId,
      groupId: _activeScopeCubit.currentScopeSnapshot.groupId,
      initialBillType: bill.billType,
      sourceBill: bill,
    );
  }

  void closeFocusedBillDetailSheet() {
    if (state.detailSheetBillId != null) {
      emit(state.copyWith(clearDetailSheetBillId: true));
    }
  }

  /// 进入或切换账本时并行预热筛选字典与首页主流水。
  Future<void> initializeForCurrentBook() async {
    final BillStreamNavigationIntent? pendingIntent =
        _coordinationCubit?.state.pendingNavigationIntent;
    final int? activeBookId = _activeScopeCubit.currentScopeSnapshot.bookId;
    if (pendingIntent != null &&
        (activeBookId == null || pendingIntent.bookId == activeBookId)) {
      _coordinationCubit?.consumeNavigationIntent(pendingIntent.intentNonce);
      emit(
        state.copyWith(
          filter: pendingIntent.presetFilter,
          recycleBinMode: pendingIntent.openRecycleBin,
          highlightedBillId: pendingIntent.focusBillId,
          clearHighlightedBillId: pendingIntent.focusBillId == null,
        ),
      );
    }

    await Future.wait<void>(<Future<void>>[
      warmupFilterDictionaries(),
      loadFirstPage(),
    ]);
  }

  /// 并行预热当前账本筛选字典（分类树、标签树、启用商户、启用成员与同组启用资金账户）。
  Future<void> warmupFilterDictionaries() async {
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    final int? bookId = snap.bookId;
    if (!snap.hasAuthenticatedSession ||
        bookId == null ||
        bookId <= 0 ||
        !_apiService.hasConnectedClient) {
      return;
    }
    final int expectedEpoch = snap.sessionEpoch;
    final int expectedRevision = snap.scopeRevision;

    BookFilterDictionariesSnapshot? fetchedDicts;
    List<EnabledAccountOptionDto>? fetchedAccounts;

    await Future.wait<void>(<Future<void>>[
      () async {
        if (_dictionariesLookupPort == null) {
          return;
        }
        try {
          fetchedDicts =
              await _dictionariesLookupPort.fetchBookFilterDictionaries(
            bookId: bookId,
            authorizer: scopeState.authorizer,
            targetGroupRole: scopeState.groupRole,
          );
        } on Object {
          // 字典预热局部异常不阻断主流水主列表渲染
        }
      }(),
      () async {
        if (_accountsLookupPort == null ||
            snap.groupId == null ||
            snap.groupId! <= 0) {
          return;
        }
        try {
          fetchedAccounts =
              await _accountsLookupPort.fetchEnabledAccountsForGroup(
            groupId: snap.groupId!,
            authorizer: scopeState.authorizer,
            targetGroupRole: scopeState.groupRole,
          );
        } on Object {
          // 账户筛选项预热局部异常不阻断主流水主列表渲染
        }
      }(),
    ]);

    if (isClosed ||
        !_activeScopeCubit.isCurrentScopeGeneration(
          expectedEpoch: expectedEpoch,
          expectedRevision: expectedRevision,
        )) {
      return;
    }

    emit(
      state.copyWith(
        dictionaries: fetchedDicts ?? state.dictionaries,
        enabledAccounts: fetchedAccounts ?? state.enabledAccounts,
      ),
    );
  }

  // ── UI 控件开关与 13 项筛选 / 排序变更 ──

  void toggleApiXray() {
    emit(state.copyWith(apiXray: !state.apiXray));
  }

  void toggleFilterPanelExpanded() {
    emit(state.copyWith(isFilterPanelExpanded: !state.isFilterPanelExpanded));
  }

  Future<void> setRecycleBinViewMode(bool recycleBin) async {
    if (state.recycleBinMode == recycleBin) {
      return;
    }
    _cachedLegacyMergedSnapshot = null;
    emit(
      state.copyWith(
        recycleBinMode: recycleBin,
        clearPendingDeleteConfirmBillId: true,
        clearValidationOrActionError: true,
      ),
    );
    await loadFirstPage();
  }

  Future<void> applyFilterQuery(BillStreamFilterQuery nextFilter) async {
    final ValidationFailure? preflightErr = nextFilter.validateBeforeRequest();
    if (preflightErr != null) {
      // 501 项集合、非法日期或反序金额区间 100% 本地前置拦截（0 发包！）
      emit(state.copyWith(validationOrActionError: preflightErr.message));
      return;
    }
    _cachedLegacyMergedSnapshot = null;
    emit(
      state.copyWith(
        filter: nextFilter,
        clearValidationOrActionError: true,
        clearPageErrorMessage: true,
        clearWatermarkReanchorMessage: true,
        watermarkReanchoredBannerVisible: false,
      ),
    );
    await loadFirstPage();
  }

  Future<void> updateQuickSearchTitle(String keyword) async {
    await applyFilterQuery(state.filter.copyWith(title: keyword));
  }

  Future<void> clearAll13Filters({bool resetSortToDefault = false}) async {
    await applyFilterQuery(
      state.filter.clearAll13Filters(resetSortToDefault: resetSortToDefault),
    );
  }

  Future<void> switchSortColumn(BillSortColumn nextColumn) async {
    if (state.timeoutFlatVerifyMode) {
      // 第二步人工核对期间强制锁定「时间纯平铺 ↓ (核对中)」
      return;
    }
    if (state.filter.orderColumn == nextColumn) {
      return;
    }
    await applyFilterQuery(state.filter.copyWith(orderColumn: nextColumn));
  }

  Future<void> toggleSortDirection() async {
    if (state.timeoutFlatVerifyMode) {
      return;
    }
    final BillSortDirection nextDir =
        state.filter.orderDirection == BillSortDirection.descending
            ? BillSortDirection.ascending
            : BillSortDirection.descending;
    await applyFilterQuery(state.filter.copyWith(orderDirection: nextDir));
  }

  // ── G-M3-04 & 《卷 A-02 §6.1》两步严格状态分离的清 13 项筛选 + 时间纯平铺人工核对 ──

  /// 点击「执行第一步：切回原账本并清空全部 13 项筛选」：
  /// 1. 完整保存当前 13 项筛选与排序快照至 `preVerifyFilterSnapshot`；
  /// 2. 自动切回未决记录所属 `(groupId, bookId)`；
  /// 3. 一次性清空全部 13 项筛选条件，强制锁定 `tradeTime` + `descending` 并收起按日分组头进入纯时间平铺（`timeoutFlatVerifyMode = true`）。
  Future<void> executeWeakNetStep1ClearAll13FiltersAndFlatSort() async {
    final WeakNetPendingSummaryDto? pending = state.activeWeakNetPending;
    if (pending == null) {
      return;
    }
    final ActiveScopeState currentScope = _activeScopeCubit.state;
    final RequestScopeSnapshot snap = currentScope.snapshot;
    final BillStreamPreVerifySnapshot savedSnapshot =
        state.preVerifyFilterSnapshot ??
            BillStreamPreVerifySnapshot(
              filter: state.filter,
              recycleBinMode: state.recycleBinMode,
              groupId: snap.groupId,
              groupRole: currentScope.groupRole,
              bookId: snap.bookId,
              baseCurrency: snap.baseCurrency,
            );

    if (snap.groupId != pending.slotKey.groupId ||
        snap.bookId != pending.slotKey.bookId) {
      _suppressScopeResetDuringWeakNetStep1 = true;
      try {
        _activeScopeCubit.switchActiveBookScope(
          groupId: pending.slotKey.groupId,
          groupRole: currentScope.groupRole ?? GroupRole.owner,
          bookId: pending.slotKey.bookId,
          baseCurrency: pending.currencyCode,
        );
        _lastObservedScopeRevision =
            _activeScopeCubit.state.snapshot.scopeRevision;
      } finally {
        _suppressScopeResetDuringWeakNetStep1 = false;
      }
    }

    _cachedLegacyMergedSnapshot = null;
    emit(
      state.copyWith(
        filter: BillStreamFilterQuery.initial,
        recycleBinMode: false,
        baseCurrency: pending.currencyCode,
        timeoutFlatVerifyMode: true,
        preVerifyFilterSnapshot: savedSnapshot,
        legacyDuplicateRiskAckChecked: false,
        clearValidationOrActionError: true,
        clearPageErrorMessage: true,
      ),
    );

    await Future.wait<void>(<Future<void>>[
      warmupFilterDictionaries(),
      loadFirstPage(),
    ]);
  }

  void toggleWeakNetLegacyDuplicateRiskAck(bool checked) {
    emit(
      state.copyWith(
        legacyDuplicateRiskAckChecked: checked,
        clearValidationOrActionError: true,
      ),
    );
  }

  /// 第二步终态按钮 ①：「已看到入账·清理未决」（仅销毁未决锁不重发）。
  void confirmWeakNetSeenRecordedAndClear() {
    final WeakNetPendingSummaryDto? pending = state.activeWeakNetPending;
    if (pending == null) {
      return;
    }
    _coordinationCubit?.requestResolveWeakNetPending(
      slotKey: pending.slotKey,
      action: WeakNetManualResolutionAction.confirmedRecordedClearOnly,
    );
  }

  /// 第二步终态按钮 ②：「确认未入账·解锁提交」（旧无幂等节点或超 7 天租约必须先勾选风险知悉复选框！）。
  bool confirmWeakNetUnrecordedAndUnlockSubmit() {
    final WeakNetPendingSummaryDto? pending = state.activeWeakNetPending;
    if (pending == null) {
      return false;
    }
    if (pending.requiresLegacyDuplicateRiskAck &&
        !state.legacyDuplicateRiskAckChecked) {
      emit(
        state.copyWith(
          validationOrActionError:
              '请先勾选确认已核对流水列表且未入账',
        ),
      );
      return false;
    }
    _coordinationCubit?.requestResolveWeakNetPending(
      slotKey: pending.slotKey,
      action: WeakNetManualResolutionAction.confirmedUnrecordedUnlockResubmit,
      legacyDuplicateRiskAcknowledged: state.legacyDuplicateRiskAckChecked,
    );
    return true;
  }

  /// 人工核对完成后点击实心恢复条，从 `preVerifyFilterSnapshot` 1:1 无损恢复原 13 项筛选与排序快照。
  Future<void> restorePreVerifyFilterSnapshot() async {
    final BillStreamPreVerifySnapshot? snap = state.preVerifyFilterSnapshot;
    if (snap == null) {
      return;
    }
    final RequestScopeSnapshot cur = _activeScopeCubit.state.snapshot;
    if (snap.groupId != null &&
        snap.bookId != null &&
        (cur.groupId != snap.groupId || cur.bookId != snap.bookId)) {
      _suppressScopeResetDuringWeakNetStep1 = true;
      try {
        _activeScopeCubit.switchActiveBookScope(
          groupId: snap.groupId!,
          groupRole:
              snap.groupRole ?? _activeScopeCubit.state.groupRole ?? GroupRole.owner,
          bookId: snap.bookId,
          baseCurrency: snap.baseCurrency,
        );
        _lastObservedScopeRevision =
            _activeScopeCubit.state.snapshot.scopeRevision;
      } finally {
        _suppressScopeResetDuringWeakNetStep1 = false;
      }
    }

    _cachedLegacyMergedSnapshot = null;
    emit(
      state.copyWith(
        filter: snap.filter,
        recycleBinMode: snap.recycleBinMode,
        baseCurrency: snap.baseCurrency,
        timeoutFlatVerifyMode: false,
        clearPreVerifyFilterSnapshot: true,
        legacyDuplicateRiskAckChecked: false,
        clearValidationOrActionError: true,
      ),
    );
    await loadFirstPage();
  }

  void dismissPreVerifyFilterSnapshotBar() {
    if (state.preVerifyFilterSnapshot != null) {
      emit(state.copyWith(clearPreVerifyFilterSnapshot: true));
    }
  }

  void dismissWatermarkReanchorBanner() {
    emit(
      state.copyWith(
        watermarkReanchoredBannerVisible: false,
        clearWatermarkReanchorMessage: true,
      ),
    );
  }

  void clearValidationOrActionError() {
    emit(state.copyWith(clearValidationOrActionError: true));
  }

  void focusBillById(int? billId) {
    emit(
      state.copyWith(
        highlightedBillId: billId,
        clearHighlightedBillId: billId == null,
      ),
    );
  }

  /// 规格 6：点击回执定位条右侧 `✕`、3.5 秒自动消隐超时，或用户主动滑动列表/点击搜索框时，立即清除定位条与目标流水高亮。
  void dismissHighlightedBill() {
    if (state.highlightedBillId == null && state.detailSheetBillId == null) {
      return;
    }
    emit(
      state.copyWith(
        clearHighlightedBillId: true,
        clearDetailSheetBillId: true,
      ),
    );
  }

  /// 规格 1：从账单详情抽屉「关联报销/借贷单」整行直达对应单据详情页。
  void navigateToRelatedFinanceOrder(FortuneBillDto bill) {
    final int? orderId = bill.orderId;
    if (orderId == null || orderId <= 0) {
      return;
    }
    final int bookId =
        _activeScopeCubit.currentScopeSnapshot.bookId ?? bill.bookId;
    _coordinationCubit?.requestNavigateToFinanceOrders(
      bookId: bookId,
      focusOrderId: orderId,
      focusEntryBillId: bill.billId,
      sourceLabel: '账单详情关联单据穿透',
    );
  }

  /// 规格 2：打开账单详情抽屉时异步拉取 `GET /fortune/bill/file/{billId}/getByBillId`，支持缓存命中与失败轻量重试。
  Future<List<FortuneFileVo>> loadBillAttachmentFiles(
    int billId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _billFilesMemoryCache.containsKey(billId)) {
      return _billFilesMemoryCache[billId]!;
    }
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final List<FortuneFileVo> loaded = await _apiService.fetchBillFiles(
      billId: billId,
      authorizer: scopeState.authorizer,
      targetGroupRole: scopeState.groupRole,
    );
    final List<FortuneFileVo> immutable =
        List<FortuneFileVo>.unmodifiable(loaded);
    _billFilesMemoryCache[billId] = immutable;
    return immutable;
  }

  /// 规格 2：导出或系统分享账单非图片/PDF/压缩包/表格附件。
  Future<DocumentExportResult?> exportSingleBillAttachment(
    FortuneFileVo file,
    Uint8List bytes,
  ) async {
    final DocumentExportPort? port = _documentExportPort;
    if (port == null) {
      return null;
    }
    final ExportDocumentFormat fmt = switch (file.fileKind) {
      FortuneAttachmentFileKind.pdf => ExportDocumentFormat.pdfDocument,
      FortuneAttachmentFileKind.archive => ExportDocumentFormat.zipArchive,
      FortuneAttachmentFileKind.spreadsheet =>
        file.normalizedExtension == 'csv'
            ? ExportDocumentFormat.utf8BomCsv
            : ExportDocumentFormat.excelXlsx,
      FortuneAttachmentFileKind.document =>
        file.normalizedExtension == 'txt'
            ? ExportDocumentFormat.diagnosticLogTxt
            : ExportDocumentFormat.genericBinary,
      FortuneAttachmentFileKind.image ||
      FortuneAttachmentFileKind.genericFile =>
        ExportDocumentFormat.genericBinary,
    };
    return await port.exportOrShareDocument(
      DocumentExportRequest(
        suggestedFileName: file.originalName,
        format: fmt,
        bytes: bytes,
      ),
    );
  }

  // ── 首屏加载与双同向键集游标 / OFFSET + bookRevision 水位分页引擎 ──

  Future<bool> _resolveSupportsMultiBillTypesSqlIn({
    required RequestScopeSnapshot snap,
    required OrthogonalRbacAuthorizer authorizer,
    required GroupRole? groupRole,
  }) async {
    if (_nodeBaselineProvider != null) {
      return _nodeBaselineProvider().supportsMultiBillTypesSqlIn;
    }
    if (!autoProbeMultiBillTypesWhenUnknown) {
      return true;
    }
    final String cacheKey = snap.serverId;
    if (_probedMultiBillTypesCache.containsKey(cacheKey)) {
      return _probedMultiBillTypesCache[cacheKey]!;
    }
    final bool supported = await _apiService.probeMultiBillTypesSupport(
      bookId: snap.bookId!,
      authorizer: authorizer,
      targetGroupRole: groupRole,
    );
    _probedMultiBillTypesCache[cacheKey] = supported;
    return supported;
  }

  /// 首屏/重置刷新（第 1 页）：不传任何 `cursor*` 参数，记录首页 `anchorBookRevision` 与 `paginationMode`。
  Future<void> loadFirstPage({bool preserveReanchorBanner = false}) async {
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    _lastObservedScopeRevision = snap.scopeRevision;

    // 发包前再次执行 13 项筛选与 500 项集合前置门禁校验（违规 0 发包）
    final ValidationFailure? preflightErr =
        state.filter.validateBeforeRequest();
    if (preflightErr != null) {
      emit(
        state.copyWith(
          isLoadingFirstPage: false,
          validationOrActionError: preflightErr.message,
        ),
      );
      return;
    }

    if (!snap.hasAuthenticatedSession ||
        snap.bookId == null ||
        snap.bookId! <= 0 ||
        !_apiService.hasConnectedClient) {
      emit(
        state.copyWith(
          isLoadingFirstPage: false,
          isLoadingMore: false,
          isOfflinePreview: true,
          baseCurrency: snap.baseCurrency,
          clearPageErrorMessage: true,
        ),
      );
      return;
    }

    final int expectedEpoch = snap.sessionEpoch;
    final int expectedRevision = snap.scopeRevision;
    final int bookId = snap.bookId!;
    final String baseCurrency = snap.baseCurrency;
    final BillStreamFilterQuery requestFilter = state.filter;
    final bool requestRecycle = state.recycleBinMode;

    _cachedLegacyMergedSnapshot = null;

    emit(
      state.copyWith(
        isLoadingFirstPage: true,
        isLoadingMore: false,
        isOfflinePreview: false,
        baseCurrency: baseCurrency,
        clearPageErrorMessage: true,
        clearValidationOrActionError: true,
        clearPendingDeleteConfirmBillId: true,
        watermarkReanchoredBannerVisible:
            preserveReanchorBanner && state.watermarkReanchoredBannerVisible,
        clearWatermarkReanchorMessage: !preserveReanchorBanner,
      ),
    );

    try {
      final bool supportsMultiTypes = await _resolveSupportsMultiBillTypesSqlIn(
        snap: snap,
        authorizer: scopeState.authorizer,
        groupRole: scopeState.groupRole,
      );

      // 分支 A：旧 db214a9 节点且多选 >= 2 种 billTypes -> 分类型有界拉齐 (<=10,000) + 同向确定性归并切片
      if (!supportsMultiTypes && requestFilter.billTypes.length >= 2) {
        final LegacyMergedBillsSnapshot merged =
            await _apiService.fetchLegacyMultiBillTypesMergedDataset(
          bookId: bookId,
          recycleBin: requestRecycle,
          filter: requestFilter,
          baseCurrency: baseCurrency,
          authorizer: scopeState.authorizer,
          targetGroupRole: scopeState.groupRole,
        );
        if (isClosed ||
            !_activeScopeCubit.isCurrentScopeGeneration(
              expectedEpoch: expectedEpoch,
              expectedRevision: expectedRevision,
            )) {
          return;
        }
        _cachedLegacyMergedSnapshot = merged;
        final BillPageResultDto firstSlice = merged.slicePage(
          pageNum: 1,
          pageSize: pageSize,
        );
        final (List<FortuneBillDto> dedupRows, Set<int> seenIds) =
            _deduplicateRows(firstSlice.rows);
        emit(
          state.copyWith(
            isLoadingFirstPage: false,
            items: dedupRows,
            loadedBillIds: seenIds,
            totalCount: merged.total,
            clearAnchorBookRevision: true,
            activePaginationMode: BillPaginationMode.offset,
            currentOffsetPageNum: 1,
            clearNextCursorTradeTime: true,
            clearNextCursorAmount: true,
            clearNextCursorBillId: true,
            hasMorePages: dedupRows.length < merged.total,
            usedLegacyMultiTypeMerge: true,
            fxQuarantinedCount: 0,
            timeQuarantinedCount: 0,
            conversionIncomplete: false,
          ),
        );
        return;
      }

      // 分支 B：旧 db214a9 节点仅选 1 种 billType -> 单值 billType 直查
      late final BillPageResultDto page;
      if (!supportsMultiTypes && requestFilter.billTypes.length == 1) {
        page = await _apiService.fetchLegacySingleBillTypePage(
          bookId: bookId,
          recycleBin: requestRecycle,
          filter: requestFilter,
          singleBillType: requestFilter.billTypes.first,
          pageNum: 1,
          pageSize: pageSize,
          baseCurrency: baseCurrency,
          authorizer: scopeState.authorizer,
          targetGroupRole: scopeState.groupRole,
        );
      } else {
        // 主路径：v1.8.2-freeze / 839f0b2（第 1 页绝对不带任何 cursor* 参数！）
        page = await _apiService.fetchBillsPage(
          bookId: bookId,
          recycleBin: requestRecycle,
          filter: requestFilter,
          pageSize: pageSize,
          baseCurrency: baseCurrency,
          authorizer: scopeState.authorizer,
          targetGroupRole: scopeState.groupRole,
        );
      }

      // 切账本防串数硬门禁：迟到的旧账本响应 100% 丢弃
      if (isClosed ||
          !_activeScopeCubit.isCurrentScopeGeneration(
            expectedEpoch: expectedEpoch,
            expectedRevision: expectedRevision,
          )) {
        return;
      }

      final (List<FortuneBillDto> dedupRows, Set<int> seenIds) =
          _deduplicateRows(page.rows);
      final bool hasMore = _computeHasMorePages(
        page: page,
        orderColumn: requestFilter.orderColumn,
        accumulatedCount: dedupRows.length,
      );

      emit(
        state.copyWith(
          isLoadingFirstPage: false,
          items: dedupRows,
          loadedBillIds: seenIds,
          totalCount: page.total,
          anchorBookRevision: page.bookRevision,
          clearAnchorBookRevision: page.bookRevision == null,
          activePaginationMode: page.paginationMode,
          currentOffsetPageNum: 1,
          nextCursorTradeTime: page.nextCursorTradeTime,
          clearNextCursorTradeTime: page.nextCursorTradeTime == null,
          nextCursorAmount: page.nextCursorAmount,
          clearNextCursorAmount: page.nextCursorAmount == null,
          nextCursorBillId: page.nextCursorBillId,
          clearNextCursorBillId: page.nextCursorBillId == null,
          hasMorePages: hasMore,
          usedLegacyMultiTypeMerge: false,
          fxQuarantinedCount: page.fxQuarantinedCount,
          timeQuarantinedCount: page.timeQuarantinedCount,
          conversionIncomplete: page.conversionIncomplete,
        ),
      );
    } on ValidationFailure catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoadingFirstPage: false,
            validationOrActionError: e.message,
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed &&
          _activeScopeCubit.isCurrentScopeGeneration(
            expectedEpoch: expectedEpoch,
            expectedRevision: expectedRevision,
          )) {
        emit(
          state.copyWith(
            isLoadingFirstPage: false,
            pageErrorMessage: _formatError(e),
          ),
        );
      }
    }
  }

  /// 加载下一页（严格区分 `KEYSET` 双游标互斥 vs `OFFSET` 页码递增，并执行 `bookRevision` 水位突变重锚校验）。
  Future<void> loadNextPage() async {
    if (state.isLoadingFirstPage ||
        state.isLoadingMore ||
        !state.hasMorePages) {
      return;
    }

    // 旧 db214a9 本地已归并快照切片翻页
    if (_cachedLegacyMergedSnapshot != null) {
      final int nextPageNum = state.currentOffsetPageNum + 1;
      final BillPageResultDto slice = _cachedLegacyMergedSnapshot!.slicePage(
        pageNum: nextPageNum,
        pageSize: pageSize,
      );
      final (List<FortuneBillDto> mergedItems, Set<int> mergedIds) =
          _appendDeduplicated(
        existing: state.items,
        existingIds: state.loadedBillIds,
        incoming: slice.rows,
      );
      emit(
        state.copyWith(
          items: mergedItems,
          loadedBillIds: mergedIds,
          totalCount: _cachedLegacyMergedSnapshot!.total,
          currentOffsetPageNum: nextPageNum,
          hasMorePages:
              slice.rows.isNotEmpty && mergedItems.length < slice.total,
        ),
      );
      return;
    }

    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    final int? bookId = snap.bookId;
    if (!snap.hasAuthenticatedSession ||
        bookId == null ||
        bookId <= 0 ||
        !_apiService.hasConnectedClient) {
      return;
    }

    final int expectedEpoch = snap.sessionEpoch;
    final int expectedRevision = snap.scopeRevision;
    final String baseCurrency = snap.baseCurrency;
    final BillStreamFilterQuery activeFilter = state.filter;
    final bool activeRecycle = state.recycleBinMode;
    final BillPaginationMode mode = state.activePaginationMode;
    final int targetPageDepth = state.currentOffsetPageNum + 1;

    emit(
      state.copyWith(
        isLoadingMore: true,
        clearValidationOrActionError: true,
      ),
    );

    try {
      late final BillPageResultDto nextPage;

      if (mode == BillPaginationMode.keyset) {
        final int? cursorId = state.nextCursorBillId;
        if (cursorId == null) {
          emit(state.copyWith(isLoadingMore: false, hasMorePages: false));
          return;
        }
        if (activeFilter.orderColumn == BillSortColumn.tradeTime) {
          // 时间键集模式：严格仅传 cursorTradeTime + cursorBillId，绝对禁止携带 cursorAmount！
          nextPage = await _apiService.fetchBillsPage(
            bookId: bookId,
            recycleBin: activeRecycle,
            filter: activeFilter,
            pageSize: pageSize,
            baseCurrency: baseCurrency,
            authorizer: scopeState.authorizer,
            targetGroupRole: scopeState.groupRole,
            cursorTradeTime: state.nextCursorTradeTime,
            cursorBillId: cursorId,
          );
        } else {
          // 大额平铺键集模式：严格仅传 cursorAmount + cursorBillId，绝对禁止携带 cursorTradeTime！
          nextPage = await _apiService.fetchBillsPage(
            bookId: bookId,
            recycleBin: activeRecycle,
            filter: activeFilter,
            pageSize: pageSize,
            baseCurrency: baseCurrency,
            authorizer: scopeState.authorizer,
            targetGroupRole: scopeState.groupRole,
            cursorAmount: state.nextCursorAmount,
            cursorBillId: cursorId,
          );
        }
      } else {
        // OFFSET 降级模式：递增 pageNum，绝对禁止携带任何 cursor* 参数！
        final bool supportsMultiTypes =
            await _resolveSupportsMultiBillTypesSqlIn(
          snap: snap,
          authorizer: scopeState.authorizer,
          groupRole: scopeState.groupRole,
        );
        if (!supportsMultiTypes && activeFilter.billTypes.length == 1) {
          nextPage = await _apiService.fetchLegacySingleBillTypePage(
            bookId: bookId,
            recycleBin: activeRecycle,
            filter: activeFilter,
            singleBillType: activeFilter.billTypes.first,
            pageNum: targetPageDepth,
            pageSize: pageSize,
            baseCurrency: baseCurrency,
            authorizer: scopeState.authorizer,
            targetGroupRole: scopeState.groupRole,
          );
        } else {
          nextPage = await _apiService.fetchBillsPage(
            bookId: bookId,
            recycleBin: activeRecycle,
            filter: activeFilter,
            pageSize: pageSize,
            pageNum: targetPageDepth,
            baseCurrency: baseCurrency,
            authorizer: scopeState.authorizer,
            targetGroupRole: scopeState.groupRole,
          );
        }
      }

      if (isClosed ||
          !_activeScopeCubit.isCurrentScopeGeneration(
            expectedEpoch: expectedEpoch,
            expectedRevision: expectedRevision,
          )) {
        return;
      }

      // ── 核心门禁 G-M3-01：PageDTO.bookRevision 水位突变检测（含同 total 四大并发突变 100% 检出重锚！） ──
      final int? anchorRev = state.anchorBookRevision;
      final int? incomingRev = nextPage.bookRevision;
      if (anchorRev != null && incomingRev != null && incomingRev != anchorRev) {
        await _reanchorConsistentSnapshotFromPageOne(
          bookId: bookId,
          recycleBin: activeRecycle,
          filter: activeFilter,
          baseCurrency: baseCurrency,
          expectedEpoch: expectedEpoch,
          expectedRevision: expectedRevision,
          targetPagesToHydrate:
              targetPageDepth.clamp(1, _maxReanchorPagesCap),
          scopeState: scopeState,
        );
        return;
      }

      // ── 无水位漂移：保序 Set<int> loadedBillIds 去重追加 + 空尾页保真服务端真实 PageDTO.total ──
      final (List<FortuneBillDto> mergedItems, Set<int> mergedIds) =
          _appendDeduplicated(
        existing: state.items,
        existingIds: state.loadedBillIds,
        incoming: nextPage.rows,
      );

      final int preservedTotal = (nextPage.rows.isEmpty &&
              nextPage.total == 0 &&
              mergedItems.isNotEmpty)
          ? state.totalCount
          : nextPage.total;

      final bool hasMore = _computeHasMorePages(
        page: nextPage,
        orderColumn: activeFilter.orderColumn,
        accumulatedCount: mergedItems.length,
      );

      emit(
        state.copyWith(
          isLoadingMore: false,
          items: mergedItems,
          loadedBillIds: mergedIds,
          totalCount: preservedTotal,
          currentOffsetPageNum: targetPageDepth,
          nextCursorTradeTime: nextPage.nextCursorTradeTime,
          clearNextCursorTradeTime: nextPage.nextCursorTradeTime == null,
          nextCursorAmount: nextPage.nextCursorAmount,
          clearNextCursorAmount: nextPage.nextCursorAmount == null,
          nextCursorBillId: nextPage.nextCursorBillId,
          clearNextCursorBillId: nextPage.nextCursorBillId == null,
          hasMorePages: hasMore,
          fxQuarantinedCount: nextPage.fxQuarantinedCount > 0
              ? nextPage.fxQuarantinedCount
              : state.fxQuarantinedCount,
          timeQuarantinedCount: nextPage.timeQuarantinedCount > 0
              ? nextPage.timeQuarantinedCount
              : state.timeQuarantinedCount,
          conversionIncomplete:
              state.conversionIncomplete || nextPage.conversionIncomplete,
        ),
      );
    } on Object catch (e) {
      if (!isClosed &&
          _activeScopeCubit.isCurrentScopeGeneration(
            expectedEpoch: expectedEpoch,
            expectedRevision: expectedRevision,
          )) {
        emit(
          state.copyWith(
            isLoadingMore: false,
            validationOrActionError: _formatError(e),
          ),
        );
      }
    }
  }

  /// 当翻页中途检出 `bookRevision` 水位漂移（如 `10 -> 11`，即便一删一增或改额/改时间/补汇率保持 `total` 不变），
  /// 自动从第 1 页无感重锚拉取同一最新水位 `bookRevision` 的一致快照至当前浏览页深，彻底根绝 `OFFSET` 静默漏行与重复行！
  Future<void> _reanchorConsistentSnapshotFromPageOne({
    required int bookId,
    required bool recycleBin,
    required BillStreamFilterQuery filter,
    required String baseCurrency,
    required int expectedEpoch,
    required int expectedRevision,
    required int targetPagesToHydrate,
    required ActiveScopeState scopeState,
  }) async {
    for (int attempt = 0; attempt < _maxReanchorRetryPasses; attempt++) {
      final BillPageResultDto p1 = await _apiService.fetchBillsPage(
        bookId: bookId,
        recycleBin: recycleBin,
        filter: filter,
        pageSize: pageSize,
        baseCurrency: baseCurrency,
        authorizer: scopeState.authorizer,
        targetGroupRole: scopeState.groupRole,
      );

      if (isClosed ||
          !_activeScopeCubit.isCurrentScopeGeneration(
            expectedEpoch: expectedEpoch,
            expectedRevision: expectedRevision,
          )) {
        return;
      }

      final int? targetRevision = p1.bookRevision;
      final BillPaginationMode mode = p1.paginationMode;
      var (List<FortuneBillDto> accItems, Set<int> accIds) =
          _deduplicateRows(p1.rows);
      int latestTotal = p1.total;
      int hydratedPages = 1;
      String? curTimeCursor = p1.nextCursorTradeTime;
      String? curAmtCursor = p1.nextCursorAmount;
      int? curIdCursor = p1.nextCursorBillId;
      int fxCount = p1.fxQuarantinedCount;
      int timeCount = p1.timeQuarantinedCount;
      bool incomplete = p1.conversionIncomplete;
      bool hasMore = _computeHasMorePages(
        page: p1,
        orderColumn: filter.orderColumn,
        accumulatedCount: accItems.length,
      );
      bool midReanchorDriftedAgain = false;

      while (hasMore && hydratedPages < targetPagesToHydrate) {
        final int nextP = hydratedPages + 1;
        late final BillPageResultDto pNext;
        if (mode == BillPaginationMode.keyset) {
          if (curIdCursor == null) {
            hasMore = false;
            break;
          }
          pNext = await _apiService.fetchBillsPage(
            bookId: bookId,
            recycleBin: recycleBin,
            filter: filter,
            pageSize: pageSize,
            baseCurrency: baseCurrency,
            authorizer: scopeState.authorizer,
            targetGroupRole: scopeState.groupRole,
            cursorTradeTime: filter.orderColumn == BillSortColumn.tradeTime
                ? curTimeCursor
                : null,
            cursorAmount: filter.orderColumn == BillSortColumn.convertedAmount
                ? curAmtCursor
                : null,
            cursorBillId: curIdCursor,
          );
        } else {
          pNext = await _apiService.fetchBillsPage(
            bookId: bookId,
            recycleBin: recycleBin,
            filter: filter,
            pageSize: pageSize,
            pageNum: nextP,
            baseCurrency: baseCurrency,
            authorizer: scopeState.authorizer,
            targetGroupRole: scopeState.groupRole,
          );
        }

        if (isClosed ||
            !_activeScopeCubit.isCurrentScopeGeneration(
              expectedEpoch: expectedEpoch,
              expectedRevision: expectedRevision,
            )) {
          return;
        }

        if (targetRevision != null &&
            pNext.bookRevision != null &&
            pNext.bookRevision != targetRevision &&
            attempt + 1 < _maxReanchorRetryPasses) {
          midReanchorDriftedAgain = true;
          break;
        }

        (accItems, accIds) = _appendDeduplicated(
          existing: accItems,
          existingIds: accIds,
          incoming: pNext.rows,
        );
        if (!(pNext.rows.isEmpty && pNext.total == 0 && accItems.isNotEmpty)) {
          latestTotal = pNext.total;
        }
        hydratedPages = nextP;
        curTimeCursor = pNext.nextCursorTradeTime;
        curAmtCursor = pNext.nextCursorAmount;
        curIdCursor = pNext.nextCursorBillId;
        if (pNext.fxQuarantinedCount > 0) {
          fxCount = pNext.fxQuarantinedCount;
        }
        if (pNext.timeQuarantinedCount > 0) {
          timeCount = pNext.timeQuarantinedCount;
        }
        incomplete = incomplete || pNext.conversionIncomplete;
        hasMore = _computeHasMorePages(
          page: pNext,
          orderColumn: filter.orderColumn,
          accumulatedCount: accItems.length,
        );
      }

      if (midReanchorDriftedAgain) {
        continue;
      }

      emit(
        state.copyWith(
          isLoadingFirstPage: false,
          isLoadingMore: false,
          items: accItems,
          loadedBillIds: accIds,
          totalCount: latestTotal,
          anchorBookRevision: targetRevision,
          clearAnchorBookRevision: targetRevision == null,
          activePaginationMode: mode,
          currentOffsetPageNum: hydratedPages,
          nextCursorTradeTime: curTimeCursor,
          clearNextCursorTradeTime: curTimeCursor == null,
          nextCursorAmount: curAmtCursor,
          clearNextCursorAmount: curAmtCursor == null,
          nextCursorBillId: curIdCursor,
          clearNextCursorBillId: curIdCursor == null,
          hasMorePages: hasMore,
          fxQuarantinedCount: fxCount,
          timeQuarantinedCount: timeCount,
          conversionIncomplete: incomplete,
          watermarkReanchoredBannerVisible: true,
          watermarkReanchorMessage: '账本数据已更新，已同步最新列表',
          reanchorTriggerCount: state.reanchorTriggerCount + 1,
        ),
      );
      return;
    }
  }

  // ── 行级高频写操作（RBAC VISITOR=3 零发包门控 + 单据分录 version 联动 + 票据 #12 灯箱） ──

  void requestDeleteConfirmation(int billId) {
    if (!_activeScopeCubit.state.bookCapabilities.canWriteBillsAndOrders) {
      emit(
        state.copyWith(
          validationOrActionError: '当前访客只读角色无权删除账单流水',
        ),
      );
      return;
    }
    emit(state.copyWith(pendingDeleteConfirmBillId: billId));
  }

  void cancelDeleteConfirmation() {
    emit(state.copyWith(clearPendingDeleteConfirmBillId: true));
  }

  Future<void> toggleBillConfirm(FortuneBillDto bill) async {
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    if (!scopeState.bookCapabilities.canWriteBillsAndOrders) {
      // VISITOR=3 前置锁止：0 网络发包！
      emit(
        state.copyWith(
          validationOrActionError: '当前访客只读角色无权修改流水确认状态',
        ),
      );
      return;
    }
    final int bookId = scopeState.snapshot.bookId ?? bill.bookId;
    final bool nextConfirmed = !bill.confirm;
    emit(
      state.copyWith(
        mutatingBillId: bill.billId,
        clearValidationOrActionError: true,
      ),
    );
    try {
      await _apiService.setBillConfirmStatus(
        bookId: bookId,
        billId: bill.billId,
        billType: bill.billType,
        confirmed: nextConfirmed,
        authorizer: scopeState.authorizer,
        targetGroupRole: scopeState.groupRole,
      );
      if (isClosed) {
        return;
      }
      _coordinationCubit?.notifyBillMutated(
        bookId: bookId,
        billId: bill.billId,
        orderId: bill.orderId,
        mutationAction: nextConfirmed ? 'confirm' : 'unConfirm',
      );
      // 若当前筛选了 confirm（如待确认列表），重拉首页保持筛选结果一致；否则原地更新并刷新最新水位
      if (state.filter.confirm != null) {
        emit(state.copyWith(clearMutatingBillId: true));
        await loadFirstPage();
      } else {
        final List<FortuneBillDto> updated = state.items
            .map(
              (FortuneBillDto item) => item.billId == bill.billId
                  ? item.copyWith(confirm: nextConfirmed)
                  : item,
            )
            .toList(growable: false);
        emit(
          state.copyWith(
            items: updated,
            clearMutatingBillId: true,
            // 清空旧锚点水位使后续翻页或刷新对齐最新账本状态
            clearAnchorBookRevision: true,
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            clearMutatingBillId: true,
            validationOrActionError: _formatError(e),
          ),
        );
      }
    }
  }

  Future<void> toggleBillInclude(FortuneBillDto bill) async {
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    if (!scopeState.bookCapabilities.canWriteBillsAndOrders) {
      // VISITOR=3 前置锁止：0 网络发包！
      emit(
        state.copyWith(
          validationOrActionError: '当前访客只读角色无权修改流水计入统计状态',
        ),
      );
      return;
    }
    final int bookId = scopeState.snapshot.bookId ?? bill.bookId;
    final bool nextIncluded = !bill.include;
    emit(
      state.copyWith(
        mutatingBillId: bill.billId,
        clearValidationOrActionError: true,
      ),
    );
    try {
      await _apiService.setBillIncludeStatus(
        bookId: bookId,
        billId: bill.billId,
        billType: bill.billType,
        included: nextIncluded,
        authorizer: scopeState.authorizer,
        targetGroupRole: scopeState.groupRole,
      );
      if (isClosed) {
        return;
      }
      // 若 bill.orderId != null 属于单据分录，notifyBillMutated 同步广播 OrderVersionRefreshNotice 通知父单据刷新最新 version（对齐图 7C）
      _coordinationCubit?.notifyBillMutated(
        bookId: bookId,
        billId: bill.billId,
        orderId: bill.orderId,
        mutationAction: nextIncluded ? 'include' : 'exclude',
      );
      if (state.filter.include != null) {
        emit(state.copyWith(clearMutatingBillId: true));
        await loadFirstPage();
      } else {
        final List<FortuneBillDto> updated = state.items
            .map(
              (FortuneBillDto item) => item.billId == bill.billId
                  ? item.copyWith(include: nextIncluded)
                  : item,
            )
            .toList(growable: false);
        emit(
          state.copyWith(
            items: updated,
            clearMutatingBillId: true,
            clearAnchorBookRevision: true,
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            clearMutatingBillId: true,
            validationOrActionError: _formatError(e),
          ),
        );
      }
    }
  }

  Future<void> confirmAndRemoveBill(FortuneBillDto bill) async {
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    if (!scopeState.bookCapabilities.canWriteBillsAndOrders) {
      // VISITOR=3 前置锁止：0 网络发包！
      emit(
        state.copyWith(
          clearPendingDeleteConfirmBillId: true,
          validationOrActionError: '当前访客只读角色无权删除账单流水',
        ),
      );
      return;
    }
    final int bookId = scopeState.snapshot.bookId ?? bill.bookId;
    emit(
      state.copyWith(
        mutatingBillId: bill.billId,
        clearPendingDeleteConfirmBillId: true,
        clearValidationOrActionError: true,
      ),
    );
    try {
      await _apiService.removeBill(
        bookId: bookId,
        billId: bill.billId,
        authorizer: scopeState.authorizer,
        targetGroupRole: scopeState.groupRole,
      );
      if (isClosed) {
        return;
      }
      _coordinationCubit?.notifyBillMutated(
        bookId: bookId,
        billId: bill.billId,
        orderId: bill.orderId,
        mutationAction: 'remove',
      );
      emit(state.copyWith(clearMutatingBillId: true));
      await loadFirstPage();
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            clearMutatingBillId: true,
            validationOrActionError: _formatError(e),
          ),
        );
      }
    }
  }


  void dismissCsvExportFeedback() {
    emit(
      state.copyWith(
        clearCsvExportSuccessMessage: true,
        clearCsvExportBlockedOrErrorMessage: true,
      ),
    );
  }

  /// 导出当前 13 项筛选与 2 项排序下的双币种 `\uFEFF` UTF-8 BOM 防公式注入对账 CSV（`OWNER/ACTOR/VISITOR` 三角色全开放）：
  /// - Step 1：`pageSize=1` 预检 `total`，`total == 0` 温和提示零空文件导出，`total > 10,000` 100% 本地前置硬阻断（`0` 次 `pageSize=500` 拉取、`0` 次文件落盘）；
  /// - Step 2：`1 <= total <= 10,000` 以 `pageSize = 500` 分批拉齐并执行 `bookRevision` 水位一致性校验；
  /// - Step 3：按 21 列双币种与三金额列组装 `[0xEF, 0xBB, 0xBF]` UTF-8 BOM + `FormulaSafeCsvEncoder` 单引号公式转义 + RFC4180 `\r\n` 字节流，经 `DocumentExportPort` 导出。
  Future<DocumentExportResult?> exportCurrentFilteredDualCurrencyCsv() async {
    if (state.isExportingDualCurrencyCsv) {
      return null;
    }
    final ValidationFailure? preflightErr =
        state.filter.validateBeforeRequest();
    if (preflightErr != null) {
      emit(
        state.copyWith(
          csvExportBlockedOrErrorMessage: preflightErr.message,
          clearCsvExportSuccessMessage: true,
        ),
      );
      return null;
    }

    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    if (!snap.hasAuthenticatedSession ||
        snap.bookId == null ||
        snap.bookId! <= 0 ||
        !_apiService.hasConnectedClient) {
      emit(
        state.copyWith(
          csvExportBlockedOrErrorMessage: '当前尚未连接受认证账本节点，无法拉取对账数据',
          clearCsvExportSuccessMessage: true,
        ),
      );
      return null;
    }

    final int bookId = snap.bookId!;
    final String baseCurrency = snap.baseCurrency;
    final BillStreamFilterQuery exportFilter = state.filter;

    emit(
      state.copyWith(
        isExportingDualCurrencyCsv: true,
        clearCsvExportSuccessMessage: true,
        clearCsvExportBlockedOrErrorMessage: true,
      ),
    );

    try {
      final bool supportsMultiTypes = await _resolveSupportsMultiBillTypesSqlIn(
        snap: snap,
        authorizer: scopeState.authorizer,
        groupRole: scopeState.groupRole,
      );

      final DualCurrencyCsvDatasetFetchResult dataset =
          await _importExportApiService.fetchConsistentDatasetForDualCurrencyCsv(
        bookId: bookId,
        filter: exportFilter,
        baseCurrency: baseCurrency,
        authorizer: scopeState.authorizer,
        targetGroupRole: scopeState.groupRole,
        supportsMultiBillTypes: supportsMultiTypes,
      );

      if (isClosed) {
        return null;
      }

      switch (dataset.outcome) {
        case DualCurrencyCsvDatasetOutcome.emptyDataset:
          emit(
            state.copyWith(
              isExportingDualCurrencyCsv: false,
              lastCsvExportRowCount: 0,
              csvExportSuccessMessage:
                  dataset.guidanceMessage ?? '当前筛选条件下暂无可导出的账单流水。',
            ),
          );
          return null;

        case DualCurrencyCsvDatasetOutcome.rowLimitBlocked:
          emit(
            state.copyWith(
              isExportingDualCurrencyCsv: false,
              lastCsvExportRowCount: 0,
              csvExportBlockedOrErrorMessage: dataset.guidanceMessage ??
                  '当前筛选超过 10,000 笔对账导出硬上限，请缩小日期或分类筛选范围分段导出。',
            ),
          );
          return const DocumentExportResult(
            outcome: DocumentExportOutcome.rowLimitExceeded,
          );

        case DualCurrencyCsvDatasetOutcome.ready:
          const DualCurrencyBillCsvFormatter formatter =
              DualCurrencyBillCsvFormatter();
          final Uint8List csvBytes = formatter.encodeBillsToUtf8BomCsv(
            dataset.rows,
            bookBaseCurrency: baseCurrency,
            fallbackBookName: '账本#$bookId',
          );

          final DocumentExportPort? exportPort = _documentExportPort;
          if (exportPort == null) {
            emit(
              state.copyWith(
                isExportingDualCurrencyCsv: false,
                csvExportBlockedOrErrorMessage: '当前宿主尚未配置文档导出分享端口',
              ),
            );
            return null;
          }

          final DocumentExportResult exportRes =
              await exportPort.exportOrShareDocument(
            DocumentExportRequest(
              suggestedFileName: '好记主流水双币种对账_账本$bookId.csv',
              format: ExportDocumentFormat.utf8BomCsv,
              bytes: csvBytes,
            ),
          );

          if (isClosed) {
            return exportRes;
          }

          if (exportRes.isExported) {
            emit(
              state.copyWith(
                isExportingDualCurrencyCsv: false,
                lastCsvExportRowCount: dataset.rows.length,
                csvExportSuccessMessage:
                    '已导出 ${dataset.rows.length} 笔双币种对账 CSV。',
              ),
            );
          } else if (exportRes.outcome == DocumentExportOutcome.canceled) {
            emit(
              state.copyWith(
                isExportingDualCurrencyCsv: false,
              ),
            );
          } else {
            emit(
              state.copyWith(
                isExportingDualCurrencyCsv: false,
                csvExportBlockedOrErrorMessage:
                    exportRes.errorMessage ?? '导出对账 CSV 落盘失败，请重试',
              ),
            );
          }
          return exportRes;
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isExportingDualCurrencyCsv: false,
            csvExportBlockedOrErrorMessage: _formatError(e),
          ),
        );
      }
      return null;
    }
  }

  /// 点击票据徽章或详情抽屉内的缩略图/文件卡：唤起 `#12 goods_lightbox` 生产弹窗（支持预加载列表直开与系统导出）。
  void openBillAttachmentsLightbox(
    FortuneBillDto bill, {
    List<FortuneFileVo> initialFiles = const <FortuneFileVo>[],
    int initialIndex = 0,
  }) {
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final int bookId = scopeState.snapshot.bookId ?? bill.bookId;
    _modalHostCubit?.openModal(
      BusinessModalKind.goodsLightbox,
      payload: GoodsLightboxModalPayload(
        bookId: bookId,
        billId: bill.billId,
        subjectTitle: '${bill.title}（#${bill.billId}）票据附件',
        initialFiles: initialFiles,
        initialIndex: initialIndex,
        referenceAmount: bill.amount,
        currencyPrefix: bill.currencyCode,
        onLoadAttachmentFiles: initialFiles.isNotEmpty
            ? null
            : () => loadBillAttachmentFiles(bill.billId, forceRefresh: true),
        onExportPdfOrAttachment: _documentExportPort == null
            ? null
            : (FortuneFileVo file, Uint8List bytes) async {
                await exportSingleBillAttachment(file, bytes);
              },
      ),
    );
  }

  static bool _computeHasMorePages({
    required BillPageResultDto page,
    required BillSortColumn orderColumn,
    required int accumulatedCount,
  }) {
    if (page.rows.isEmpty) {
      return false;
    }
    if (page.paginationMode == BillPaginationMode.keyset) {
      if (page.nextCursorBillId == null) {
        return false;
      }
      return orderColumn == BillSortColumn.tradeTime
          ? (page.nextCursorTradeTime != null &&
              page.nextCursorTradeTime!.isNotEmpty)
          : (page.nextCursorAmount != null &&
              page.nextCursorAmount!.isNotEmpty);
    }
    return accumulatedCount < page.total;
  }

  static (List<FortuneBillDto>, Set<int>) _deduplicateRows(
    List<FortuneBillDto> rows,
  ) {
    final List<FortuneBillDto> out = <FortuneBillDto>[];
    final Set<int> seen = <int>{};
    for (final FortuneBillDto r in rows) {
      if (seen.add(r.billId)) {
        out.add(r);
      }
    }
    return (out, seen);
  }

  static (List<FortuneBillDto>, Set<int>) _appendDeduplicated({
    required List<FortuneBillDto> existing,
    required Set<int> existingIds,
    required List<FortuneBillDto> incoming,
  }) {
    final List<FortuneBillDto> out = List<FortuneBillDto>.of(existing);
    final Set<int> seen = Set<int>.of(existingIds);
    for (final FortuneBillDto r in incoming) {
      if (seen.add(r.billId)) {
        out.add(r);
      }
    }
    return (out, seen);
  }

  static String _formatError(Object error) {
    return switch (error) {
      final FortuneBusinessException ex =>
        '${ex.message} (code=${ex.bizCode})',
      final RbacPermissionDeniedException ex => ex.message,
      final ValidationFailure ex => ex.message,
      _ => FortuneNetworkErrorSanitizer.toUserFriendlyMessage(error),
    };
  }

  @override
  Future<void> close() async {
    await _scopeSubscription?.cancel();
    await _receiptSubscription?.cancel();
    await _coordSubscription?.cancel();
    await super.close();
  }

  /// 提交关联退款并在成功后广播 `notifyBillMutated` 驱动主流水、账户余额、总览与统计洞察全链路刷新。
  Future<int> submitLinkedRefund(
    BillRefundCreateCommand command, {
    String? upgradeHintMessage,
  }) async {
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final int createdId = await _apiService.submitBillRefund(
      command: command,
      authorizer: scopeState.authorizer,
      targetGroupRole: scopeState.groupRole,
      nodeBaseline: _nodeBaselineProvider?.call(),
      upgradeHintMessage: upgradeHintMessage ??
          '当前服务端版本低于 v1.9.3，请将服务端升级至 v1.9.3+ 以启用关联退款冲销',
    );
    TelemetryCounterAccumulator.record(TelemetryEventKeys.billCreateRefund);
    _coordinationCubit?.notifyBillMutated(
      bookId: command.bookId,
      billId: createdId > 0 ? createdId : command.refundOfBillId,
      mutationAction: 'bill_refund_created',
    );
    await loadFirstPage();
    return createdId;
  }

  /// 拉取原支出单关联的全部退款记录列表（供详情页双向穿透展示）。
  Future<List<FortuneBillDto>> fetchLinkedRefunds(int billId) async {
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final int bookId = scopeState.snapshot.bookId ?? 0;
    if (bookId <= 0 || billId <= 0 || !_apiService.hasConnectedClient) {
      return <FortuneBillDto>[
        for (final FortuneBillDto row in state.items)
          if (row.isRefundBill && row.refundOfBillId == billId) row,
      ];
    }
    final List<FortuneBillDto> remote = await _apiService.fetchBillRefunds(
      bookId: bookId,
      billId: billId,
      baseCurrency: scopeState.snapshot.baseCurrency,
      authorizer: scopeState.authorizer,
      targetGroupRole: scopeState.groupRole,
    );
    if (remote.isNotEmpty) {
      return remote;
    }
    return <FortuneBillDto>[
      for (final FortuneBillDto row in state.items)
        if (row.isRefundBill && row.refundOfBillId == billId) row,
    ];
  }

  /// 在当前已加载流水列表中按 `billId` 查找目标账单（供退款单与原支出单双向跳转详情）。
  FortuneBillDto? findLoadedBillById(int targetBillId) {
    for (final FortuneBillDto row in state.items) {
      if (row.billId == targetBillId) {
        return row;
      }
    }
    return null;
  }
}

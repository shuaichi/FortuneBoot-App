import 'dart:async';
import 'dart:typed_data';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/calendar/trusted_clock.dart';
import 'package:fortuneboot/core/contracts/request_scope_snapshot.dart';
import 'package:fortuneboot/core/errors/fortune_failure.dart';
import 'package:fortuneboot/core/money/decimal_money.dart';
import 'package:fortuneboot/core/network/fortune_api_client.dart';
import 'package:fortuneboot/core/platform/document_export_port.dart';
import 'package:fortuneboot/design_system/components/masked_toast_overlay.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/finance_orders/data/finance_orders_models_and_service.dart';
import 'package:meta/meta.dart';

/// 单据新建与编辑底部果味模态 Sheet 模式（供顶栏 `+` 与主舞台浮坞联动隐藏）。
enum FinanceOrderFormSheetMode {
  hidden,
  create,
  edit,
}

/// `L2` 报销与借贷单据 V2 工作台完整不可变状态（闭合门禁 `G-M4-01`、`G-M4-02` 与 `G-M4-03`）。
@immutable
class FinanceOrdersState extends Equatable {
  FinanceOrdersState({
    this.bookId,
    this.baseCurrency = 'CNY',
    this.serverTimezone = kDefaultServerTimezone,
    this.groupRole,
    this.summary,
    this.isLoadingSummary = false,
    this.filterQuery = FinanceOrderPageQueryDto.initial,
    List<FinanceOrderDetailDto> orders = const <FinanceOrderDetailDto>[],
    this.totalOrders = 0,
    this.hasMoreOrders = false,
    this.isLoadingOrders = false,
    this.isLoadingMoreOrders = false,
    this.selectedOrderId,
    this.selectedOrderDetail,
    this.isLoadingDetail = false,
    this.entryStatusFilter = FinanceOrderEntryStatusFilter.active,
    List<FinanceOrderEntryDto> entries = const <FinanceOrderEntryDto>[],
    this.totalEntries = 0,
    this.knownAllEntriesCount,
    this.highlightedEntryBillId,
    this.isLoadingEntries = false,
    List<FinanceOrderAuditItemDto> auditLogs =
        const <FinanceOrderAuditItemDto>[],
    this.auditPageNum = 1,
    this.totalAuditLogs = 0,
    this.hasMoreAuditLogs = false,
    this.isLoadingAudit = false,
    this.isLoadingMoreAudit = false,
    Set<int> expandedAuditRawJsonIds = const <int>{},
    this.isReconciliationWorkbenchOpen = false,
    List<FinanceOrderReconciliationItemDto> reconciliationItems =
        const <FinanceOrderReconciliationItemDto>[],
    this.reconciliationPageNum = 1,
    this.totalReconciliationItems = 0,
    this.hasMoreReconciliationItems = false,
    this.isLoadingReconciliation = false,
    this.isLoadingMoreReconciliation = false,
    List<FinanceOrderCounterpartyPayeeOptionDto> enabledPayees =
        const <FinanceOrderCounterpartyPayeeOptionDto>[],
    this.isLoadingPayees = false,
    this.activeCasConflict,
    this.activeRequestConflict30016,
    this.isSubmittingMutation = false,
    this.isExportingReconciliationCsv = false,
    this.errorBannerMessage,
    this.lastActionFeedbackMessage,
    this.orderFormSheetMode = FinanceOrderFormSheetMode.hidden,
    this.orderFormSheetRevision = 0,
  })  : orders = List<FinanceOrderDetailDto>.unmodifiable(orders),
        entries = List<FinanceOrderEntryDto>.unmodifiable(entries),
        auditLogs = List<FinanceOrderAuditItemDto>.unmodifiable(auditLogs),
        expandedAuditRawJsonIds = Set<int>.unmodifiable(expandedAuditRawJsonIds),
        reconciliationItems =
            List<FinanceOrderReconciliationItemDto>.unmodifiable(
          reconciliationItems,
        ),
        enabledPayees = List<FinanceOrderCounterpartyPayeeOptionDto>.unmodifiable(
          enabledPayees,
        );

  static final FinanceOrdersState initial = FinanceOrdersState();

  final int? bookId;
  final String baseCurrency;
  final String serverTimezone;
  final GroupRole? groupRole;

  final FinanceOrderV2SummaryDto? summary;
  final bool isLoadingSummary;

  final FinanceOrderPageQueryDto filterQuery;
  final List<FinanceOrderDetailDto> orders;
  final int totalOrders;
  final bool hasMoreOrders;
  final bool isLoadingOrders;
  final bool isLoadingMoreOrders;

  final int? selectedOrderId;
  final FinanceOrderDetailDto? selectedOrderDetail;
  final bool isLoadingDetail;

  final FinanceOrderEntryStatusFilter entryStatusFilter;
  final List<FinanceOrderEntryDto> entries;
  final int totalEntries;
  final int? knownAllEntriesCount;
  final int? highlightedEntryBillId;
  final bool isLoadingEntries;

  /// 页内分页 `PageDTO<FinanceOrderAuditVo>` 审计记录（不占用 16 类模态弹窗槽位）。
  final List<FinanceOrderAuditItemDto> auditLogs;
  final int auditPageNum;
  final int totalAuditLogs;
  final bool hasMoreAuditLogs;
  final bool isLoadingAudit;
  final bool isLoadingMoreAudit;
  final Set<int> expandedAuditRawJsonIds;

  /// 18 类异常历史单据与孤立流水核对工作台状态。
  final bool isReconciliationWorkbenchOpen;
  final List<FinanceOrderReconciliationItemDto> reconciliationItems;
  final int reconciliationPageNum;
  final int totalReconciliationItems;
  final bool hasMoreReconciliationItems;
  final bool isLoadingReconciliation;
  final bool isLoadingMoreReconciliation;

  /// 当前账本启用的往来商户选项（**严格仅含 `FortunePayee`，绝不含记账成员 `FortuneMember`！**）。
  final List<FinanceOrderCounterpartyPayeeOptionDto> enabledPayees;
  final bool isLoadingPayees;

  /// `30011` 动态 `v{N} -> v{N+1}` 乐观锁差异复核快照。
  final FinanceOrderCasConflictCompareDto? activeCasConflict;

  /// `30016` 同 `requestId` 异参冲突硬阻断快照。
  final FinanceOrderRequestConflict30016Dto? activeRequestConflict30016;

  final bool isSubmittingMutation;
  final bool isExportingReconciliationCsv;

  final String? errorBannerMessage;
  final String? lastActionFeedbackMessage;
  final FinanceOrderFormSheetMode orderFormSheetMode;
  final int orderFormSheetRevision;

  bool get isOrderFormSheetOpen =>
      orderFormSheetMode != FinanceOrderFormSheetMode.hidden;

  /// 当前角色是否具备单据写权限（`OWNER=1` 或 `ACTOR=2` 为 `true`；`VISITOR=3` 严格为 `false`）。
  bool get canWriteOrders {
    final GroupRole? role = groupRole;
    return role != null &&
        BookPermission.fromGroupRole(role).canWriteBillsAndOrders;
  }

  /// 导出核对报告 CSV 对全部三角色（含 `VISITOR=3`）常驻开放！
  bool get canExportReconciliationCsv =>
      (bookId ?? 0) > 0 &&
      GroupCapabilities.fromRole(groupRole).canReadAndExport;

  /// 当前选中单据是否已存在有效或已作废关联分录历史（一旦为 `true`，元数据编辑必须永久锁死往来对象！）。
  bool get selectedOrderHasEntryHistory =>
      selectedOrderDetail?.hasAnyEntryHistory(
        knownAllEntriesTotal: knownAllEntriesCount,
      ) ??
      false;

  /// 当前选中单据的 `4 / 5 / 5` 显式动作富化胶囊栏（经 `effectiveAllowedEntryActions` 客户端只读硬锁覆写）。
  List<EnrichedOrderActionCapsuleDto> get enrichedActionCapsules {
    final FinanceOrderDetailDto? detail = selectedOrderDetail;
    if (detail == null) {
      return const <EnrichedOrderActionCapsuleDto>[];
    }
    return OrderActionCapability.buildWorkbenchActionCapsules(
      orderType: detail.type,
      orderStatus: detail.status,
      allowedEntryActions: detail.effectiveAllowedEntryActions,
      reconciliationStatus: detail.reconciliationStatus,
      pendingAmount: detail.pendingAmountMoney,
      hasBookActorWritePermission: canWriteOrders,
      serverReadOnlyReason: detail.readOnlyReason,
    );
  }

  Set<int> get enabledPayeeIdSet => enabledPayees
      .map((FinanceOrderCounterpartyPayeeOptionDto p) => p.payeeId)
      .toSet();

  FinanceOrdersState copyWith({
    int? bookId,
    bool clearBookId = false,
    String? baseCurrency,
    String? serverTimezone,
    GroupRole? groupRole,
    bool clearGroupRole = false,
    FinanceOrderV2SummaryDto? summary,
    bool clearSummary = false,
    bool? isLoadingSummary,
    FinanceOrderPageQueryDto? filterQuery,
    List<FinanceOrderDetailDto>? orders,
    int? totalOrders,
    bool? hasMoreOrders,
    bool? isLoadingOrders,
    bool? isLoadingMoreOrders,
    int? selectedOrderId,
    bool clearSelectedOrder = false,
    FinanceOrderDetailDto? selectedOrderDetail,
    bool? isLoadingDetail,
    FinanceOrderEntryStatusFilter? entryStatusFilter,
    List<FinanceOrderEntryDto>? entries,
    int? totalEntries,
    int? knownAllEntriesCount,
    bool clearKnownAllEntriesCount = false,
    int? highlightedEntryBillId,
    bool clearHighlightedEntryBillId = false,
    bool? isLoadingEntries,
    List<FinanceOrderAuditItemDto>? auditLogs,
    int? auditPageNum,
    int? totalAuditLogs,
    bool? hasMoreAuditLogs,
    bool? isLoadingAudit,
    bool? isLoadingMoreAudit,
    Set<int>? expandedAuditRawJsonIds,
    bool? isReconciliationWorkbenchOpen,
    List<FinanceOrderReconciliationItemDto>? reconciliationItems,
    int? reconciliationPageNum,
    int? totalReconciliationItems,
    bool? hasMoreReconciliationItems,
    bool? isLoadingReconciliation,
    bool? isLoadingMoreReconciliation,
    List<FinanceOrderCounterpartyPayeeOptionDto>? enabledPayees,
    bool? isLoadingPayees,
    FinanceOrderCasConflictCompareDto? activeCasConflict,
    bool clearActiveCasConflict = false,
    FinanceOrderRequestConflict30016Dto? activeRequestConflict30016,
    bool clearActiveRequestConflict30016 = false,
    bool? isSubmittingMutation,
    bool? isExportingReconciliationCsv,
    String? errorBannerMessage,
    bool clearErrorBanner = false,
    String? lastActionFeedbackMessage,
    bool clearActionFeedback = false,
    FinanceOrderFormSheetMode? orderFormSheetMode,
    int? orderFormSheetRevision,
  }) {
    return FinanceOrdersState(
      bookId: clearBookId ? null : (bookId ?? this.bookId),
      baseCurrency: baseCurrency ?? this.baseCurrency,
      serverTimezone: serverTimezone ?? this.serverTimezone,
      groupRole: clearGroupRole ? null : (groupRole ?? this.groupRole),
      summary: clearSummary ? null : (summary ?? this.summary),
      isLoadingSummary: isLoadingSummary ?? this.isLoadingSummary,
      filterQuery: filterQuery ?? this.filterQuery,
      orders: orders ?? this.orders,
      totalOrders: totalOrders ?? this.totalOrders,
      hasMoreOrders: hasMoreOrders ?? this.hasMoreOrders,
      isLoadingOrders: isLoadingOrders ?? this.isLoadingOrders,
      isLoadingMoreOrders: isLoadingMoreOrders ?? this.isLoadingMoreOrders,
      selectedOrderId: clearSelectedOrder
          ? null
          : (selectedOrderId ?? this.selectedOrderId),
      selectedOrderDetail: clearSelectedOrder
          ? null
          : (selectedOrderDetail ?? this.selectedOrderDetail),
      isLoadingDetail: isLoadingDetail ?? this.isLoadingDetail,
      entryStatusFilter: entryStatusFilter ?? this.entryStatusFilter,
      entries: clearSelectedOrder
          ? const <FinanceOrderEntryDto>[]
          : (entries ?? this.entries),
      totalEntries: clearSelectedOrder ? 0 : (totalEntries ?? this.totalEntries),
      knownAllEntriesCount: (clearSelectedOrder || clearKnownAllEntriesCount)
          ? null
          : (knownAllEntriesCount ?? this.knownAllEntriesCount),
      highlightedEntryBillId:
          (clearSelectedOrder || clearHighlightedEntryBillId)
              ? null
              : (highlightedEntryBillId ?? this.highlightedEntryBillId),
      isLoadingEntries: isLoadingEntries ?? this.isLoadingEntries,
      auditLogs: clearSelectedOrder
          ? const <FinanceOrderAuditItemDto>[]
          : (auditLogs ?? this.auditLogs),
      auditPageNum:
          clearSelectedOrder ? 1 : (auditPageNum ?? this.auditPageNum),
      totalAuditLogs:
          clearSelectedOrder ? 0 : (totalAuditLogs ?? this.totalAuditLogs),
      hasMoreAuditLogs:
          !clearSelectedOrder && (hasMoreAuditLogs ?? this.hasMoreAuditLogs),
      isLoadingAudit: isLoadingAudit ?? this.isLoadingAudit,
      isLoadingMoreAudit: isLoadingMoreAudit ?? this.isLoadingMoreAudit,
      expandedAuditRawJsonIds: clearSelectedOrder
          ? const <int>{}
          : (expandedAuditRawJsonIds ?? this.expandedAuditRawJsonIds),
      isReconciliationWorkbenchOpen:
          isReconciliationWorkbenchOpen ?? this.isReconciliationWorkbenchOpen,
      reconciliationItems: reconciliationItems ?? this.reconciliationItems,
      reconciliationPageNum:
          reconciliationPageNum ?? this.reconciliationPageNum,
      totalReconciliationItems:
          totalReconciliationItems ?? this.totalReconciliationItems,
      hasMoreReconciliationItems:
          hasMoreReconciliationItems ?? this.hasMoreReconciliationItems,
      isLoadingReconciliation:
          isLoadingReconciliation ?? this.isLoadingReconciliation,
      isLoadingMoreReconciliation:
          isLoadingMoreReconciliation ?? this.isLoadingMoreReconciliation,
      enabledPayees: enabledPayees ?? this.enabledPayees,
      isLoadingPayees: isLoadingPayees ?? this.isLoadingPayees,
      activeCasConflict: (clearSelectedOrder || clearActiveCasConflict)
          ? null
          : (activeCasConflict ?? this.activeCasConflict),
      activeRequestConflict30016:
          (clearSelectedOrder || clearActiveRequestConflict30016)
              ? null
              : (activeRequestConflict30016 ?? this.activeRequestConflict30016),
      isSubmittingMutation: isSubmittingMutation ?? this.isSubmittingMutation,
      isExportingReconciliationCsv:
          isExportingReconciliationCsv ?? this.isExportingReconciliationCsv,
      errorBannerMessage: clearErrorBanner
          ? null
          : (errorBannerMessage ?? this.errorBannerMessage),
      lastActionFeedbackMessage: clearActionFeedback
          ? null
          : (lastActionFeedbackMessage ?? this.lastActionFeedbackMessage),
      orderFormSheetMode: orderFormSheetMode ?? this.orderFormSheetMode,
      orderFormSheetRevision:
          orderFormSheetRevision ?? this.orderFormSheetRevision,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        bookId,
        baseCurrency,
        serverTimezone,
        groupRole,
        summary,
        isLoadingSummary,
        filterQuery,
        orders,
        totalOrders,
        hasMoreOrders,
        isLoadingOrders,
        isLoadingMoreOrders,
        selectedOrderId,
        selectedOrderDetail,
        isLoadingDetail,
        entryStatusFilter,
        entries,
        totalEntries,
        knownAllEntriesCount,
        highlightedEntryBillId,
        isLoadingEntries,
        auditLogs,
        auditPageNum,
        totalAuditLogs,
        hasMoreAuditLogs,
        isLoadingAudit,
        isLoadingMoreAudit,
        expandedAuditRawJsonIds,
        isReconciliationWorkbenchOpen,
        reconciliationItems,
        reconciliationPageNum,
        totalReconciliationItems,
        hasMoreReconciliationItems,
        isLoadingReconciliation,
        isLoadingMoreReconciliation,
        enabledPayees,
        isLoadingPayees,
        activeCasConflict,
        activeRequestConflict30016,
        isSubmittingMutation,
        isExportingReconciliationCsv,
        errorBannerMessage,
        lastActionFeedbackMessage,
        orderFormSheetMode,
        orderFormSheetRevision,
      ];
}

typedef _CasResubmitRunner = Future<bool> Function(
  FinanceOrderDetailDto latestDetail,
  String freshRequestId,
);

/// `L2` 报销与借贷单据 V2 核心状态机（闭合门禁 `G-M4-01`、`G-M4-02` 与 `G-M4-03`）。
class FinanceOrdersCubit extends Cubit<FinanceOrdersState> {
  FinanceOrdersCubit({
    required FinanceOrdersApiService apiService,
    required ActiveScopeCubit activeScopeCubit,
    BillStreamCoordinationCubit? coordinationCubit,
    BusinessModalHostCubit? modalHostCubit,
    DocumentExportPort? documentExportPort,
    MaskedToastController? toastController,
    TrustedServerClockTracker? Function()? clockTrackerProvider,
    DateTime? trustedUtcNowOverride,
    DateTime Function()? fallbackUtcClock,
    String? simulatedDeviceTimezone,
    Duration keywordDebounceDuration = const Duration(milliseconds: 400),
  })  : _apiService = apiService,
        _activeScopeCubit = activeScopeCubit,
        _coordinationCubit = coordinationCubit,
        _modalHostCubit = modalHostCubit,
        _documentExportPort = documentExportPort,
        _toastController = toastController,
        _clockTrackerProvider = clockTrackerProvider,
        _trustedUtcNowOverride = trustedUtcNowOverride,
        _fallbackUtcClock = fallbackUtcClock,
        _simulatedDeviceTimezone = simulatedDeviceTimezone,
        _keywordDebounceDuration = keywordDebounceDuration,
        super(
          FinanceOrdersState(
            bookId: activeScopeCubit.state.snapshot.bookId,
            baseCurrency: activeScopeCubit.state.snapshot.baseCurrency,
            serverTimezone: activeScopeCubit.state.snapshot.serverTimezone,
            groupRole: activeScopeCubit.state.groupRole,
          ),
        ) {
    _lastObservedScope = activeScopeCubit.currentScopeSnapshot;
    _scopeSub = activeScopeCubit.stream.listen(_onActiveScopeChanged);
    _coordSub = coordinationCubit?.stream.listen(_onCoordinationChanged);
    // 若懒挂载前已有待消费的单据穿透意图（如从 QuickAdd CAS 三路逃生或总览待核对徽章跳转），立即微任务接管消费
    final FinanceOrdersNavigationIntent? initialPendingNav =
        coordinationCubit?.state.pendingFinanceOrdersIntent;
    if (initialPendingNav != null) {
      Future<void>.microtask(() {
        if (!isClosed && coordinationCubit != null) {
          _onCoordinationChanged(coordinationCubit.state);
        }
      });
    }
  }

  static const int _defaultSubPageSize = 20;

  final FinanceOrdersApiService _apiService;
  final ActiveScopeCubit _activeScopeCubit;
  final BillStreamCoordinationCubit? _coordinationCubit;
  final BusinessModalHostCubit? _modalHostCubit;
  final DocumentExportPort? _documentExportPort;
  final MaskedToastController? _toastController;
  final TrustedServerClockTracker? Function()? _clockTrackerProvider;
  final DateTime? _trustedUtcNowOverride;
  final DateTime Function()? _fallbackUtcClock;
  final String? _simulatedDeviceTimezone;
  final Duration _keywordDebounceDuration;

  late RequestScopeSnapshot _lastObservedScope;
  StreamSubscription<ActiveScopeState>? _scopeSub;
  StreamSubscription<BillStreamCoordinationState>? _coordSub;
  Timer? _keywordDebounceTimer;
  int _lastHandledOrderNoticeNonce = 0;
  int _lastHandledNavIntentNonce = 0;
  _CasResubmitRunner? _pendingCasResubmitRunner;

  /// 构建绑定当前受认证节点 `TrustedServerClockTracker` + `serverTimezone` 的单实例日期解析器（绝不读取手机本地时区！）。
  ServerTimezoneDateResolver get dateResolver {
    final String tz =
        _activeScopeCubit.currentScopeSnapshot.serverTimezone.trim().isNotEmpty
            ? _activeScopeCubit.currentScopeSnapshot.serverTimezone.trim()
            : state.serverTimezone;
    return ServerTimezoneDateResolver(
      serverTimezone: tz,
      clockTracker:
          _clockTrackerProvider?.call() ?? _apiService.activeClockTracker,
      trustedUtcNowOverride: _trustedUtcNowOverride,
      fallbackUtcClock: _fallbackUtcClock,
      simulatedDeviceTimezone: _simulatedDeviceTimezone,
    );
  }

  /// 当前单实例 `serverTimezone` 下的权威今日日期 `"yyyy-MM-dd"`。
  String get serverTodayYmd => dateResolver.resolveServerTodayYmd();

  void _onActiveScopeChanged(ActiveScopeState nextScope) {
    final RequestScopeSnapshot snap = nextScope.snapshot;
    final bool epochOrBookChanged =
        snap.sessionEpoch != _lastObservedScope.sessionEpoch ||
            snap.scopeRevision != _lastObservedScope.scopeRevision ||
            snap.bookId != _lastObservedScope.bookId;
    final bool roleOrTzChanged = nextScope.groupRole != state.groupRole ||
        snap.serverTimezone != state.serverTimezone;
    _lastObservedScope = snap;

    if (!snap.hasAuthenticatedSession || snap.bookId == null) {
      _keywordDebounceTimer?.cancel();
      _pendingCasResubmitRunner = null;
      emit(FinanceOrdersState.initial);
      return;
    }

    if (epochOrBookChanged) {
      _keywordDebounceTimer?.cancel();
      _pendingCasResubmitRunner = null;
      emit(
        FinanceOrdersState(
          bookId: snap.bookId,
          baseCurrency: snap.baseCurrency,
          serverTimezone: snap.serverTimezone,
          groupRole: nextScope.groupRole,
        ),
      );
      if (_apiService.hasActiveClient) {
        unawaited(loadWorkbench());
      }
      return;
    }

    if (roleOrTzChanged) {
      emit(
        state.copyWith(
          groupRole: nextScope.groupRole,
          baseCurrency: snap.baseCurrency,
          serverTimezone: snap.serverTimezone,
        ),
      );
    }
  }

  void _onCoordinationChanged(BillStreamCoordinationState coordState) {
    final FinanceOrdersNavigationIntent? nav =
        coordState.pendingFinanceOrdersIntent;
    if (nav != null && nav.intentNonce != _lastHandledNavIntentNonce) {
      final int? currentBook = _activeScopeCubit.currentScopeSnapshot.bookId;
      if (currentBook != null && nav.bookId == currentBook) {
        _lastHandledNavIntentNonce = nav.intentNonce;
        _coordinationCubit?.consumeFinanceOrdersIntent(nav.intentNonce);
        unawaited(_applyNavigationIntent(nav));
      }
    }

    final OrderVersionRefreshNotice? notice =
        coordState.latestOrderVersionNotice;
    if (notice != null && notice.noticeNonce != _lastHandledOrderNoticeNonce) {
      _lastHandledOrderNoticeNonce = notice.noticeNonce;
      final int? currentBook = _activeScopeCubit.currentScopeSnapshot.bookId;
      if (currentBook != null &&
          notice.bookId == currentBook &&
          _apiService.hasActiveClient) {
        unawaited(
          _refreshAfterExternalOrderMutation(targetOrderId: notice.orderId),
        );
      }
    }
  }

  Future<void> _applyNavigationIntent(FinanceOrdersNavigationIntent nav) async {
    final FinanceOrderPageQueryDto nextQuery = FinanceOrderPageQueryDto(
      type: nav.presetType,
      status: nav.presetStatus,
      settlementState: nav.presetSettlementState,
      pageSize: state.filterQuery.pageSize,
    );
    emit(
      state.copyWith(
        filterQuery: nextQuery,
        isReconciliationWorkbenchOpen: nav.openReconciliationWorkbench,
        clearActiveCasConflict: true,
        clearActiveRequestConflict30016: true,
        clearErrorBanner: true,
      ),
    );
    await loadWorkbench(
      focusOrderId: nav.focusOrderId,
      highlightEntryBillId: nav.focusEntryBillId,
    );
    if (nav.openReconciliationWorkbench) {
      await openReconciliationWorkbench();
    }
  }

  Future<void> _refreshAfterExternalOrderMutation({
    required int targetOrderId,
  }) async {
    await Future.wait<void>(<Future<void>>[
      _reloadSummaryOnly(),
      _reloadOrderPageOnly(pageNum: 1),
      if (state.selectedOrderId == targetOrderId)
        selectOrder(
          targetOrderId,
          entryFilter: state.entryStatusFilter,
          highlightEntryBillId: state.highlightedEntryBillId,
        ),
    ]);
  }

  /// 初次进入或手动下拉刷新单据工作台（并行拉取顶部汇总卡、单据分页列表与启用往来商户列表）。
  Future<void> loadWorkbench({
    int? focusOrderId,
    int? highlightEntryBillId,
  }) async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final int? targetBookId = boundScope.bookId;
    if (!boundScope.hasAuthenticatedSession ||
        targetBookId == null ||
        targetBookId <= 0 ||
        !_apiService.hasActiveClient) {
      return;
    }

    emit(
      state.copyWith(
        bookId: targetBookId,
        baseCurrency: boundScope.baseCurrency,
        serverTimezone: boundScope.serverTimezone,
        groupRole: scope.groupRole,
        isLoadingSummary: true,
        isLoadingOrders: true,
        isLoadingPayees: true,
        clearErrorBanner: true,
      ),
    );

    try {
      final Future<FinanceOrderV2SummaryDto> summaryFuture =
          _apiService.fetchSummary(
        bookId: targetBookId,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
        fallbackCurrencyCode: boundScope.baseCurrency,
      );
      final FinanceOrderPageQueryDto firstPageQuery =
          state.filterQuery.copyWith(
        pageNum: 1,
        pageSize: clampFinanceOrderV2PageSize(state.filterQuery.pageSize),
      );
      final Future<FinanceOrderPageDto<FinanceOrderDetailDto>> pageFuture =
          _apiService.fetchOrderPage(
        bookId: targetBookId,
        query: firstPageQuery,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      )..ignore();
      final Future<List<FinanceOrderCounterpartyPayeeOptionDto>> payeesFuture =
          _safeLoadEnabledPayees(
        bookId: targetBookId,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      );

      final FinanceOrderV2SummaryDto summary = await summaryFuture;
      final FinanceOrderPageDto<FinanceOrderDetailDto> page = await pageFuture;
      final List<FinanceOrderCounterpartyPayeeOptionDto> payees =
          await payeesFuture;

      if (isClosed || !_isScopeStillCurrent(boundScope)) {
        return;
      }

      emit(
        state.copyWith(
          summary: summary,
          isLoadingSummary: false,
          filterQuery: firstPageQuery,
          orders: page.rows,
          totalOrders: page.total,
          hasMoreOrders: page.rows.length < page.total,
          isLoadingOrders: false,
          enabledPayees: payees,
          isLoadingPayees: false,
        ),
      );

      final int? targetDetailId = focusOrderId ?? state.selectedOrderId;
      if (targetDetailId != null && targetDetailId > 0) {
        if (highlightEntryBillId != null && highlightEntryBillId > 0) {
          await locateOrderEntryDirectByBillId(
            orderId: targetDetailId,
            billId: highlightEntryBillId,
          );
        } else {
          await selectOrder(targetDetailId);
        }
      }
    } on Object catch (e) {
      if (isClosed || !_isScopeStillCurrent(boundScope)) {
        return;
      }
      final String msg = _formatError(e);
      emit(
        state.copyWith(
          isLoadingSummary: false,
          isLoadingOrders: false,
          isLoadingPayees: false,
          errorBannerMessage: msg,
        ),
      );
    }
  }

  /// 关键字搜索框变更：**严格 400ms 防抖**后触发 `GET /fortune/finance/order/v2/page`。
  void onKeywordChangedDebounced(String rawKeyword) {
    _keywordDebounceTimer?.cancel();
    emit(
      state.copyWith(
        filterQuery: state.filterQuery.copyWith(
          keyword: rawKeyword,
          pageNum: 1,
        ),
      ),
    );
    _keywordDebounceTimer = Timer(_keywordDebounceDuration, () {
      if (!isClosed && _apiService.hasActiveClient) {
        unawaited(_reloadOrderPageOnly(pageNum: 1));
      }
    });
  }

  Future<void> updateFilters({
    int? type,
    bool clearType = false,
    int? status,
    bool clearStatus = false,
    String? settlementState,
    bool clearSettlementState = false,
    bool? overdueOnly,
    String? keyword,
  }) async {
    _keywordDebounceTimer?.cancel();
    final FinanceOrderPageQueryDto next = state.filterQuery.copyWith(
      type: type,
      clearType: clearType,
      status: status,
      clearStatus: clearStatus,
      settlementState: settlementState,
      clearSettlementState: clearSettlementState,
      overdueOnly: overdueOnly,
      keyword: keyword,
      pageNum: 1,
      pageSize: clampFinanceOrderV2PageSize(state.filterQuery.pageSize),
    );
    emit(state.copyWith(filterQuery: next, clearErrorBanner: true));
    if (_apiService.hasActiveClient) {
      await _reloadOrderPageOnly(pageNum: 1);
    }
  }

  Future<void> resetAllFilters() async {
    _keywordDebounceTimer?.cancel();
    emit(
      state.copyWith(
        filterQuery: FinanceOrderPageQueryDto.initial,
        clearErrorBanner: true,
      ),
    );
    if (_apiService.hasActiveClient) {
      await _reloadOrderPageOnly(pageNum: 1);
    }
  }

  Future<void> loadMoreOrders() async {
    if (state.isLoadingOrders ||
        state.isLoadingMoreOrders ||
        !state.hasMoreOrders ||
        !_apiService.hasActiveClient) {
      return;
    }
    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final int? targetBookId = boundScope.bookId;
    if (targetBookId == null) {
      return;
    }

    final int nextPage = state.filterQuery.pageNum + 1;
    final FinanceOrderPageQueryDto nextQuery = state.filterQuery.copyWith(
      pageNum: nextPage,
      pageSize: clampFinanceOrderV2PageSize(state.filterQuery.pageSize),
    );
    emit(state.copyWith(isLoadingMoreOrders: true));
    try {
      final FinanceOrderPageDto<FinanceOrderDetailDto> page =
          await _apiService.fetchOrderPage(
        bookId: targetBookId,
        query: nextQuery,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      );
      if (isClosed || !_isScopeStillCurrent(boundScope)) {
        return;
      }
      final Set<int> seenIds =
          state.orders.map((FinanceOrderDetailDto o) => o.orderId).toSet();
      final List<FinanceOrderDetailDto> merged = <FinanceOrderDetailDto>[
        ...state.orders,
        for (final FinanceOrderDetailDto item in page.rows)
          if (seenIds.add(item.orderId)) item,
      ];
      emit(
        state.copyWith(
          filterQuery: nextQuery,
          orders: merged,
          totalOrders: page.total,
          hasMoreOrders: page.rows.isNotEmpty && merged.length < page.total,
          isLoadingMoreOrders: false,
        ),
      );
    } on Object catch (e) {
      if (!isClosed && _isScopeStillCurrent(boundScope)) {
        emit(state.copyWith(isLoadingMoreOrders: false));
        _showToast(_formatError(e), severity: MaskedToastSeverity.warning);
      }
    }
  }

  /// 选中单据并并行加载单据详情、关联分录列表（`ACTIVE | VOIDED | ALL`）及全部计数。
  Future<void> selectOrder(
    int orderId, {
    FinanceOrderEntryStatusFilter? entryFilter,
    int? highlightEntryBillId,
    bool keepConflictBanners = false,
  }) async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final int? targetBookId = boundScope.bookId;
    if (targetBookId == null || orderId <= 0 || !_apiService.hasActiveClient) {
      return;
    }

    if (!keepConflictBanners) {
      _pendingCasResubmitRunner = null;
    }
    final FinanceOrderEntryStatusFilter effectiveFilter =
        entryFilter ?? state.entryStatusFilter;
    emit(
      state.copyWith(
        selectedOrderId: orderId,
        isReconciliationWorkbenchOpen: false,
        entryStatusFilter: effectiveFilter,
        isLoadingDetail: true,
        isLoadingEntries: true,
        highlightedEntryBillId: highlightEntryBillId,
        clearHighlightedEntryBillId: highlightEntryBillId == null,
        clearActiveCasConflict: !keepConflictBanners,
        clearActiveRequestConflict30016: !keepConflictBanners,
        clearErrorBanner: true,
      ),
    );

    try {
      final Future<FinanceOrderDetailDto> detailFuture =
          _apiService.fetchDetail(
        bookId: targetBookId,
        orderId: orderId,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      );
      final Future<FinanceOrderPageDto<FinanceOrderEntryDto>> entriesFuture =
          _apiService.fetchEntriesPage(
        bookId: targetBookId,
        orderId: orderId,
        entryStatus: effectiveFilter,
        pageSize: kFinanceOrderV2MaxPageSize,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
        fallbackCurrencyCode: boundScope.baseCurrency,
      );
      final Future<int?> allCountFuture =
          effectiveFilter == FinanceOrderEntryStatusFilter.all
              ? entriesFuture.then(
                  (FinanceOrderPageDto<FinanceOrderEntryDto> p) => p.total,
                )
              : _safeFetchAllEntriesTotal(
                  bookId: targetBookId,
                  orderId: orderId,
                  authorizer: scope.authorizer,
                  targetGroupRole: scope.groupRole,
                );

      final FinanceOrderDetailDto detail = await detailFuture;
      final FinanceOrderPageDto<FinanceOrderEntryDto> entriesPage =
          await entriesFuture;
      final int? allTotal = await allCountFuture;

      if (isClosed || !_isScopeStillCurrent(boundScope)) {
        return;
      }

      emit(
        state.copyWith(
          selectedOrderId: detail.orderId,
          selectedOrderDetail: detail,
          isLoadingDetail: false,
          entryStatusFilter: effectiveFilter,
          entries: entriesPage.rows,
          totalEntries: entriesPage.total,
          knownAllEntriesCount: allTotal ?? entriesPage.total,
          isLoadingEntries: false,
          orders: _replaceOrderInList(state.orders, detail),
        ),
      );
    } on Object catch (e) {
      if (isClosed || !_isScopeStillCurrent(boundScope)) {
        return;
      }
      final String msg = _formatError(e);
      emit(
        state.copyWith(
          isLoadingDetail: false,
          isLoadingEntries: false,
          errorBannerMessage: msg,
        ),
      );
    }
  }

  /// 紧凑单栏姿态返回单据列表。
  void clearSelectedOrder() {
    _pendingCasResubmitRunner = null;
    emit(state.copyWith(clearSelectedOrder: true));
  }

  /// 切换单内分录状态筛选（`ACTIVE | VOIDED | ALL`）。
  Future<void> switchEntryStatusFilter(
    FinanceOrderEntryStatusFilter nextFilter,
  ) async {
    final int? orderId = state.selectedOrderId;
    if (orderId == null) {
      emit(state.copyWith(entryStatusFilter: nextFilter));
      return;
    }
    await selectOrder(orderId, entryFilter: nextFilter);
  }

  // ──────────────────────────────────────────────────────────────
  // 页内分页 FinanceOrderAuditVo 时间轴（不新增 BusinessModalKind，双态递归 hideAmounts 脱敏）
  // ──────────────────────────────────────────────────────────────

  Future<void> loadSelectedOrderAuditLogs({
    int pageSize = _defaultSubPageSize,
  }) async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final int? targetBookId = boundScope.bookId;
    final int? orderId = state.selectedOrderId;
    if (targetBookId == null || orderId == null || !_apiService.hasActiveClient) {
      return;
    }

    final int clampedSize = clampFinanceOrderV2PageSize(pageSize);
    emit(
      state.copyWith(
        isLoadingAudit: true,
        auditPageNum: 1,
        expandedAuditRawJsonIds: const <int>{},
      ),
    );
    try {
      final FinanceOrderPageDto<FinanceOrderAuditItemDto> page =
          await _apiService.fetchAuditPage(
        bookId: targetBookId,
        orderId: orderId,
        pageSize: clampedSize,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      );
      if (!isClosed && _isScopeStillCurrent(boundScope)) {
        emit(
          state.copyWith(
            auditLogs: page.rows,
            auditPageNum: 1,
            totalAuditLogs: page.total,
            hasMoreAuditLogs: page.rows.length < page.total,
            isLoadingAudit: false,
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed && _isScopeStillCurrent(boundScope)) {
        emit(state.copyWith(isLoadingAudit: false));
        _showToast(_formatError(e), severity: MaskedToastSeverity.warning);
      }
    }
  }

  Future<void> loadMoreSelectedOrderAuditLogs({
    int pageSize = _defaultSubPageSize,
  }) async {
    if (state.isLoadingAudit ||
        state.isLoadingMoreAudit ||
        !state.hasMoreAuditLogs ||
        !_apiService.hasActiveClient) {
      return;
    }
    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final int? targetBookId = boundScope.bookId;
    final int? orderId = state.selectedOrderId;
    if (targetBookId == null || orderId == null) {
      return;
    }

    final int nextPage = state.auditPageNum + 1;
    final int clampedSize = clampFinanceOrderV2PageSize(pageSize);
    emit(state.copyWith(isLoadingMoreAudit: true));
    try {
      final FinanceOrderPageDto<FinanceOrderAuditItemDto> page =
          await _apiService.fetchAuditPage(
        bookId: targetBookId,
        orderId: orderId,
        pageNum: nextPage,
        pageSize: clampedSize,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      );
      if (isClosed || !_isScopeStillCurrent(boundScope)) {
        return;
      }
      final Set<int> seen =
          state.auditLogs.map((FinanceOrderAuditItemDto a) => a.id).toSet();
      final List<FinanceOrderAuditItemDto> merged = <FinanceOrderAuditItemDto>[
        ...state.auditLogs,
        for (final FinanceOrderAuditItemDto item in page.rows)
          if (seen.add(item.id)) item,
      ];
      emit(
        state.copyWith(
          auditLogs: merged,
          auditPageNum: nextPage,
          totalAuditLogs: page.total,
          hasMoreAuditLogs: page.rows.isNotEmpty && merged.length < page.total,
          isLoadingMoreAudit: false,
        ),
      );
    } on Object catch (e) {
      if (!isClosed && _isScopeStillCurrent(boundScope)) {
        emit(state.copyWith(isLoadingMoreAudit: false));
        _showToast(_formatError(e), severity: MaskedToastSeverity.warning);
      }
    }
  }

  /// 切换单条审计记录的「折叠可读差异摘要」与「展开原始格式化 JSON」双视图状态。
  void toggleAuditRawJsonExpanded(int auditId) {
    final Set<int> next = Set<int>.of(state.expandedAuditRawJsonIds);
    if (!next.remove(auditId)) {
      next.add(auditId);
    }
    emit(state.copyWith(expandedAuditRawJsonIds: next));
  }

  // ──────────────────────────────────────────────────────────────
  // 18 类异常历史单据与孤立流水核对工作台（View 4.3）
  // ──────────────────────────────────────────────────────────────

  Future<void> openReconciliationWorkbench({
    int pageSize = 50,
  }) async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final int? targetBookId = boundScope.bookId;
    emit(
      state.copyWith(
        isReconciliationWorkbenchOpen: true,
        isLoadingReconciliation: _apiService.hasActiveClient && targetBookId != null,
        reconciliationPageNum: 1,
        clearErrorBanner: true,
      ),
    );
    if (targetBookId == null || !_apiService.hasActiveClient) {
      return;
    }

    try {
      final FinanceOrderPageDto<FinanceOrderReconciliationItemDto> page =
          await _apiService.fetchReconciliationPage(
        bookId: targetBookId,
        pageSize: clampFinanceOrderV2PageSize(pageSize),
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      );
      if (!isClosed && _isScopeStillCurrent(boundScope)) {
        emit(
          state.copyWith(
            reconciliationItems: page.rows,
            reconciliationPageNum: 1,
            totalReconciliationItems: page.total,
            hasMoreReconciliationItems: page.rows.length < page.total,
            isLoadingReconciliation: false,
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed && _isScopeStillCurrent(boundScope)) {
        emit(
          state.copyWith(
            isLoadingReconciliation: false,
            errorBannerMessage: _formatError(e),
          ),
        );
      }
    }
  }

  void closeReconciliationWorkbench() {
    emit(state.copyWith(isReconciliationWorkbenchOpen: false));
  }

  Future<void> loadMoreReconciliationItems({int pageSize = 50}) async {
    if (state.isLoadingReconciliation ||
        state.isLoadingMoreReconciliation ||
        !state.hasMoreReconciliationItems ||
        !_apiService.hasActiveClient) {
      return;
    }
    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final int? targetBookId = boundScope.bookId;
    if (targetBookId == null) {
      return;
    }

    final int nextPage = state.reconciliationPageNum + 1;
    emit(state.copyWith(isLoadingMoreReconciliation: true));
    try {
      final FinanceOrderPageDto<FinanceOrderReconciliationItemDto> page =
          await _apiService.fetchReconciliationPage(
        bookId: targetBookId,
        pageNum: nextPage,
        pageSize: clampFinanceOrderV2PageSize(pageSize),
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      );
      if (isClosed || !_isScopeStillCurrent(boundScope)) {
        return;
      }
      final List<FinanceOrderReconciliationItemDto> merged =
          <FinanceOrderReconciliationItemDto>[
        ...state.reconciliationItems,
        ...page.rows,
      ];
      emit(
        state.copyWith(
          reconciliationItems: merged,
          reconciliationPageNum: nextPage,
          totalReconciliationItems: page.total,
          hasMoreReconciliationItems:
              page.rows.isNotEmpty && merged.length < page.total,
          isLoadingMoreReconciliation: false,
        ),
      );
    } on Object catch (e) {
      if (!isClosed && _isScopeStillCurrent(boundScope)) {
        emit(state.copyWith(isLoadingMoreReconciliation: false));
        _showToast(_formatError(e), severity: MaskedToastSeverity.warning);
      }
    }
  }

  /// 在核对工作台内对指定单据级待核对项执行人工确认 `POST /fortune/finance/order/v2/{bookId}/{orderId}/reconciliation/confirm`。
  Future<bool> confirmReconciliationItemOrder(
    int orderId, {
    int? knownVersion,
    String? requestIdOverride,
  }) async {
    if (!state.canWriteOrders) {
      _showToast('访客角色仅具备只读权限，禁止执行核对确认', severity: MaskedToastSeverity.warning);
      return false;
    }
    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final int? targetBookId = boundScope.bookId;
    if (targetBookId == null || orderId <= 0 || !_apiService.hasActiveClient) {
      return false;
    }

    emit(state.copyWith(isSubmittingMutation: true, clearErrorBanner: true));
    int resolvedVersion = knownVersion ?? -1;
    FinanceOrderDetailDto? fetchedBefore;
    try {
      if (resolvedVersion < 0) {
        fetchedBefore = await _apiService.fetchDetail(
          bookId: targetBookId,
          orderId: orderId,
          authorizer: scope.authorizer,
          targetGroupRole: scope.groupRole,
        );
        resolvedVersion = fetchedBefore.version;
      }
      final String reqId = requestIdOverride ?? _apiService.nextRequestId();
      await _apiService.confirmReconciliation(
        bookId: targetBookId,
        orderId: orderId,
        expectedVersion: resolvedVersion,
        requestId: reqId,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      );
      if (isClosed || !_isScopeStillCurrent(boundScope)) {
        return false;
      }
      emit(
        state.copyWith(
          isSubmittingMutation: false,
          clearActiveCasConflict: true,
          clearActiveRequestConflict30016: true,
          lastActionFeedbackMessage: '单据 #$orderId 已完成人工核对确认',
        ),
      );
      _showToast('单据 #$orderId 核对已确认', severity: MaskedToastSeverity.success);
      await Future.wait<void>(<Future<void>>[
        openReconciliationWorkbench(),
        _reloadSummaryOnly(),
        _reloadOrderPageOnly(pageNum: 1),
        if (state.selectedOrderId == orderId) selectOrder(orderId),
      ]);
      return true;
    } on Object catch (e) {
      await _handleOrderMutationException(
        e,
        boundScope: boundScope,
        orderId: orderId,
        localExpectedVersion: resolvedVersion < 0 ? 0 : resolvedVersion,
        localOrderSnapshot: fetchedBefore,
        attemptedOperationLabelZh: '确认单据 #$orderId 核对无误',
        conflictedRequestId: requestIdOverride ?? '',
        canResubmitPredicate: (FinanceOrderDetailDto latest) =>
            latest.isClientForcedReadOnlyHardLock,
        resubmitBlockedReasonBuilder: (FinanceOrderDetailDto _) =>
            '远端单据已完成核对解锁，无需重复确认',
        resubmitRunner: (
          FinanceOrderDetailDto latest,
          String freshReqId,
        ) =>
            confirmReconciliationItemOrder(
              orderId,
              knownVersion: latest.version,
              requestIdOverride: freshReqId,
            ),
      );
      return false;
    }
  }

  /// 使用与服务端 `FinanceOrderReconciliationCsvWriter` 100% 逐字节一致的格式化器在本地生成 15 列 `\n` UTF-8 BOM CSV。
  Uint8List buildLocalReconciliationCsvBytes({
    List<FinanceOrderReconciliationItemDto>? customReports,
    DateTime? utcOverride,
  }) {
    final List<FinanceOrderReconciliationItemDto> items = customReports ??
        (state.reconciliationItems.isNotEmpty
            ? state.reconciliationItems
            : (state.selectedOrderDetail != null
                ? <FinanceOrderReconciliationItemDto>[
                    FinanceOrderReconciliationCsvFormatter
                        .snapshotItemFromOrderDetail(state.selectedOrderDetail!),
                  ]
                : <FinanceOrderReconciliationItemDto>[
                    for (final FinanceOrderDetailDto o in state.orders)
                      FinanceOrderReconciliationCsvFormatter
                          .snapshotItemFromOrderDetail(o),
                  ]));
    return FinanceOrderReconciliationCsvFormatter.encodeUtf8BomBytes(
      items,
      dateResolver: dateResolver,
      utcOverride: utcOverride,
    );
  }

  /// P5 待确认单据分录 `billId` 直达闭环（对齐《卷 A-02 §5.2 #2》与 `G-M4-02`）。
  Future<FinanceOrderEntryDto?> locateOrderEntryDirectByBillId({
    required int orderId,
    required int billId,
  }) async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final int? targetBookId = boundScope.bookId;
    if (targetBookId == null ||
        orderId <= 0 ||
        billId <= 0 ||
        !_apiService.hasActiveClient) {
      return null;
    }

    emit(
      state.copyWith(
        selectedOrderId: orderId,
        isReconciliationWorkbenchOpen: false,
        entryStatusFilter: FinanceOrderEntryStatusFilter.all,
        highlightedEntryBillId: billId,
        isLoadingDetail: true,
        isLoadingEntries: true,
        clearErrorBanner: true,
      ),
    );

    try {
      final Future<FinanceOrderDetailDto> detailFuture =
          _apiService.fetchDetail(
        bookId: targetBookId,
        orderId: orderId,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      );
      final Future<FinanceOrderPageDto<FinanceOrderEntryDto>> directFuture =
          _apiService.fetchEntriesPage(
        bookId: targetBookId,
        orderId: orderId,
        billId: billId,
        entryStatus: FinanceOrderEntryStatusFilter.all,
        pageSize: kFinanceOrderV2MaxPageSize,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
        fallbackCurrencyCode: boundScope.baseCurrency,
      );

      final FinanceOrderDetailDto detail = await detailFuture;
      final FinanceOrderPageDto<FinanceOrderEntryDto> directPage =
          await directFuture;

      if (isClosed || !_isScopeStillCurrent(boundScope)) {
        return null;
      }

      FinanceOrderEntryDto? matched;
      for (final FinanceOrderEntryDto item in directPage.rows) {
        if (item.billId == billId) {
          matched = item;
          break;
        }
      }

      emit(
        state.copyWith(
          selectedOrderId: detail.orderId,
          selectedOrderDetail: detail,
          isLoadingDetail: false,
          entryStatusFilter: FinanceOrderEntryStatusFilter.all,
          entries: directPage.rows,
          totalEntries: directPage.total,
          knownAllEntriesCount:
              directPage.total > 0 ? directPage.total : state.knownAllEntriesCount,
          highlightedEntryBillId: billId,
          isLoadingEntries: false,
          orders: _replaceOrderInList(state.orders, detail),
        ),
      );
      return matched;
    } on Object catch (e) {
      if (!isClosed && _isScopeStillCurrent(boundScope)) {
        emit(
          state.copyWith(
            isLoadingDetail: false,
            isLoadingEntries: false,
            errorBannerMessage: _formatError(e),
          ),
        );
      }
      return null;
    }
  }

  /// 导出单据历史核对 CSV 报告（`GET /fortune/finance/order/v2/{bookId}/reconciliation/export`，对全部三角色含 `VISITOR=3` 常驻开放！）。
  Future<DocumentExportResult?> exportReconciliationCsv() async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final int? targetBookId = boundScope.bookId;
    if (targetBookId == null || state.isExportingReconciliationCsv) {
      return null;
    }
    if (!state.canExportReconciliationCsv) {
      _showToast('当前会话无账本查看权限，无法导出核对报告', severity: MaskedToastSeverity.warning);
      return null;
    }

    emit(state.copyWith(isExportingReconciliationCsv: true));
    try {
      final Uint8List csvBytes = _apiService.hasActiveClient
          ? await _apiService.exportReconciliationCsvBytes(
              bookId: targetBookId,
              authorizer: scope.authorizer,
              targetGroupRole: scope.groupRole,
            )
          : buildLocalReconciliationCsvBytes();
      DocumentExportResult result = const DocumentExportResult(
        outcome: DocumentExportOutcome.exported,
      );
      if (_documentExportPort != null) {
        result = await _documentExportPort.exportOrShareDocument(
          DocumentExportRequest(
            suggestedFileName:
                'finance-order-reconciliation-book-$targetBookId.csv',
            format: ExportDocumentFormat.utf8BomCsv,
            bytes: csvBytes,
          ),
        );
      }
      if (!isClosed && _isScopeStillCurrent(boundScope)) {
        emit(
          state.copyWith(
            isExportingReconciliationCsv: false,
            lastActionFeedbackMessage: result.isExported
                ? '单据核对 CSV 报告已导出'
                : (result.errorMessage ?? '导出核对 CSV 已取消'),
          ),
        );
        if (result.isExported) {
          _showToast('单据核对 CSV 报告已成功导出', severity: MaskedToastSeverity.success);
        }
      }
      return result;
    } on Object catch (e) {
      if (!isClosed && _isScopeStillCurrent(boundScope)) {
        final String msg = _formatError(e);
        emit(
          state.copyWith(
            isExportingReconciliationCsv: false,
            errorBannerMessage: msg,
          ),
        );
        _showToast(msg, severity: MaskedToastSeverity.danger);
      }
      return null;
    }
  }

  /// 打开「新建单据」底部果味模态 Sheet（访客只读角色前置拦截并提示）。
  void openCreateOrderSheet() {
    if (!state.canWriteOrders) {
      createNewOrder(title: '', type: 1, counterpartyName: '');
      return;
    }
    emit(
      state.copyWith(
        isReconciliationWorkbenchOpen: false,
        orderFormSheetMode: FinanceOrderFormSheetMode.create,
        orderFormSheetRevision: state.orderFormSheetRevision + 1,
        clearErrorBanner: true,
      ),
    );
  }

  /// 打开「编辑单据」底部果味模态 Sheet（只读硬锁或无写权限时静默保护）。
  void openEditOrderSheet([FinanceOrderDetailDto? target]) {
    final FinanceOrderDetailDto? detail = target ?? state.selectedOrderDetail;
    if (detail == null ||
        !state.canWriteOrders ||
        detail.isClientForcedReadOnlyHardLock ||
        !detail.effectiveCanEdit) {
      return;
    }
    emit(
      state.copyWith(
        orderFormSheetMode: FinanceOrderFormSheetMode.edit,
        orderFormSheetRevision: state.orderFormSheetRevision + 1,
        clearErrorBanner: true,
      ),
    );
  }

  /// 关闭新建/编辑单据底部模态 Sheet。
  void closeOrderFormSheet() {
    if (state.orderFormSheetMode == FinanceOrderFormSheetMode.hidden) {
      return;
    }
    emit(state.copyWith(orderFormSheetMode: FinanceOrderFormSheetMode.hidden));
  }

  /// 新建单据 `POST /fortune/finance/order/v2/create`（`G-M4-01` 头号契约红线：4 必填前置强校、严禁携带 `expectedVersion`、往来方仅限 `FortunePayee`！）。
  Future<FinanceOrderDetailDto?> createNewOrder({
    required String title,
    required int type,
    required String counterpartyName,
    int? counterpartyId,
    String? dueDate,
    String? remark,
    String? requestIdOverride,
  }) async {
    if (!state.canWriteOrders) {
      _showToast('访客角色仅具备只读权限，禁止新建单据', severity: MaskedToastSeverity.warning);
      return null;
    }
    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final int? targetBookId = boundScope.bookId;
    if (targetBookId == null) {
      return null;
    }

    List<FinanceOrderCounterpartyPayeeOptionDto> payees = state.enabledPayees;
    if (counterpartyId != null &&
        payees.isEmpty &&
        _apiService.hasActiveClient) {
      payees = await _safeLoadEnabledPayees(
        bookId: targetBookId,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      );
      if (!isClosed) {
        emit(state.copyWith(enabledPayees: payees));
      }
    }

    final FinanceOrderCreateCommandDto cmd = FinanceOrderCreateCommandDto(
      bookId: targetBookId,
      requestId: requestIdOverride ?? _apiService.nextRequestId(),
      title: title,
      type: type,
      counterpartyId: counterpartyId,
      counterpartyName: counterpartyName,
      dueDate: dueDate,
      remark: remark,
    );

    final Set<int>? payeeWhitelist = payees.isNotEmpty
        ? payees
            .map((FinanceOrderCounterpartyPayeeOptionDto p) => p.payeeId)
            .toSet()
        : null;
    final ValidationFailure? preflightErr = cmd.validate(
      validEnabledPayeeIds: payeeWhitelist,
    );
    if (preflightErr != null) {
      _showToast(preflightErr.message, severity: MaskedToastSeverity.warning);
      return null;
    }

    emit(state.copyWith(isSubmittingMutation: true, clearErrorBanner: true));
    try {
      final FinanceOrderMutationDto mutation = await _apiService.createOrder(
        command: cmd,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
        validEnabledPayeeIds: payeeWhitelist,
      );
      if (isClosed || !_isScopeStillCurrent(boundScope)) {
        return null;
      }

      emit(
        state.copyWith(
          isSubmittingMutation: false,
          lastActionFeedbackMessage: '已创建草稿单据 #${mutation.orderId}',
          orderFormSheetMode: FinanceOrderFormSheetMode.hidden,
        ),
      );
      _showToast('单据已创建（草稿）', severity: MaskedToastSeverity.success);

      await Future.wait<void>(<Future<void>>[
        _reloadSummaryOnly(),
        _reloadOrderPageOnly(pageNum: 1),
        if (mutation.orderId > 0) selectOrder(mutation.orderId),
      ]);
      return state.selectedOrderDetail;
    } on Object catch (e) {
      if (!isClosed && _isScopeStillCurrent(boundScope)) {
        final String msg = _formatError(e);
        emit(
          state.copyWith(
            isSubmittingMutation: false,
            errorBannerMessage: msg,
          ),
        );
        _showToast(msg, severity: MaskedToastSeverity.danger);
      }
      return null;
    }
  }

  /// 修改当前单据元数据 `PUT /fortune/finance/order/v2/modify`（创建后永锁 `type`，有流水锁往来方，客户端只读硬锁前置 0 发包！）。
  Future<bool> modifySelectedOrderMetadata({
    required String title,
    required String counterpartyName,
    int? counterpartyId,
    int? attemptedTypeOverride,
    String? dueDate,
    String? remark,
    int? expectedVersionOverride,
    String? requestIdOverride,
    FinanceOrderDetailDto? baseOrderOverride,
  }) async {
    if (!state.canWriteOrders) {
      _showToast('访客角色仅具备只读权限，禁止编辑单据', severity: MaskedToastSeverity.warning);
      return false;
    }
    final FinanceOrderDetailDto? current =
        baseOrderOverride ?? state.selectedOrderDetail;
    if (current == null) {
      return false;
    }
    if (current.isClientForcedReadOnlyHardLock || !current.effectiveCanEdit) {
      _showToast(
        current.readOnlyReason ?? '当前单据处于待核对强制只读保护态，禁止修改元数据',
        severity: MaskedToastSeverity.warning,
      );
      return false;
    }
    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final String usedRequestId =
        requestIdOverride ?? _apiService.nextRequestId();
    final int usedExpectedVersion = expectedVersionOverride ?? current.version;

    final FinanceOrderMetadataModifyCommandDto cmd =
        FinanceOrderMetadataModifyCommandDto(
      orderId: current.orderId,
      bookId: current.bookId,
      requestId: usedRequestId,
      expectedVersion: usedExpectedVersion,
      title: title,
      type: attemptedTypeOverride ?? current.type,
      counterpartyId: counterpartyId,
      counterpartyName: counterpartyName,
      dueDate: dueDate,
      remark: remark,
    );

    final Set<int>? payeeWhitelist =
        state.enabledPayees.isNotEmpty ? state.enabledPayeeIdSet : null;
    final ValidationFailure? preflightErr = cmd.validateAgainstOriginal(
      originalOrder: current,
      hasEntryHistory: state.selectedOrderHasEntryHistory,
      validEnabledPayeeIds: payeeWhitelist,
    );
    if (preflightErr != null) {
      _showToast(preflightErr.message, severity: MaskedToastSeverity.warning);
      return false;
    }

    emit(
      state.copyWith(
        isSubmittingMutation: true,
        clearActiveCasConflict: true,
        clearActiveRequestConflict30016: true,
        clearErrorBanner: true,
      ),
    );
    try {
      await _apiService.modifyOrderMetadata(
        command: cmd,
        originalOrder: current,
        hasEntryHistory: state.selectedOrderHasEntryHistory,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
        validEnabledPayeeIds: payeeWhitelist,
      );
      if (isClosed || !_isScopeStillCurrent(boundScope)) {
        return false;
      }

      _pendingCasResubmitRunner = null;
      emit(
        state.copyWith(
          isSubmittingMutation: false,
          clearActiveCasConflict: true,
          clearActiveRequestConflict30016: true,
          lastActionFeedbackMessage: '单据元数据已更新',
        ),
      );
      _showToast('单据信息已保存', severity: MaskedToastSeverity.success);
      await Future.wait<void>(<Future<void>>[
        selectOrder(current.orderId),
        _reloadOrderPageOnly(pageNum: state.filterQuery.pageNum),
        _reloadSummaryOnly(),
      ]);
      return true;
    } on Object catch (e) {
      await _handleOrderMutationException(
        e,
        boundScope: boundScope,
        orderId: current.orderId,
        localExpectedVersion: usedExpectedVersion,
        localOrderSnapshot: current,
        attemptedOperationLabelZh: '修改单据元数据',
        draftTitle: title,
        draftDueDate: dueDate,
        draftRemark: remark,
        conflictedRequestId: usedRequestId,
        canResubmitPredicate: (FinanceOrderDetailDto latest) =>
            !latest.isClientForcedReadOnlyHardLock &&
            latest.effectiveCanEdit &&
            !latest.isClosedArchived,
        resubmitBlockedReasonBuilder: (FinanceOrderDetailDto latest) =>
            latest.isClosedArchived
                ? '该单据已归档关闭，如需修改请先重新开启单据'
                : '远端单据处于待核对强制只读硬锁态，禁止继续提交',
        resubmitRunner: (
          FinanceOrderDetailDto latest,
          String freshReqId,
        ) =>
            modifySelectedOrderMetadata(
              title: title,
              counterpartyName: latest.hasAnyEntryHistory(
                knownAllEntriesTotal: state.knownAllEntriesCount,
              )
                  ? latest.counterpartyName
                  : counterpartyName,
              counterpartyId: latest.hasAnyEntryHistory(
                knownAllEntriesTotal: state.knownAllEntriesCount,
              )
                  ? latest.counterpartyId
                  : counterpartyId,
              dueDate: dueDate,
              remark: remark,
              expectedVersionOverride: latest.version,
              requestIdOverride: freshReqId,
              baseOrderOverride: latest,
            ),
      );
      return false;
    }
  }

  /// 单据生命周期状态流转：`close (100/200 -> 1000)` / `reopen (1000 -> 100/200)` / `remove`（客户端只读硬锁时 100% 前置 0 发包！）。
  Future<bool> transitionSelectedOrder(
    FinanceOrderTransitionAction action, {
    int? expectedVersionOverride,
    String? requestIdOverride,
    FinanceOrderDetailDto? baseOrderOverride,
  }) async {
    if (!state.canWriteOrders) {
      _showToast('访客角色仅具备只读权限，禁止变更单据状态', severity: MaskedToastSeverity.warning);
      return false;
    }
    final FinanceOrderDetailDto? current =
        baseOrderOverride ?? state.selectedOrderDetail;
    if (current == null) {
      return false;
    }
    if (current.isClientForcedReadOnlyHardLock) {
      _showToast(
        current.readOnlyReason ?? '当前单据处于待核对强制只读保护态，请先核对确认',
        severity: MaskedToastSeverity.warning,
      );
      return false;
    }
    if (action == FinanceOrderTransitionAction.remove &&
        !current.effectiveCanDelete) {
      _showToast(
        '该单据已有关联记账明细或处于只读保护，不可删除',
        severity: MaskedToastSeverity.warning,
      );
      return false;
    }
    if (action == FinanceOrderTransitionAction.close &&
        !current.effectiveCanClose) {
      _showToast(
        current.readOnlyReason ?? '当前单据状态暂不允许关闭归档',
        severity: MaskedToastSeverity.warning,
      );
      return false;
    }
    if (action == FinanceOrderTransitionAction.reopen &&
        !current.effectiveCanReopen) {
      _showToast(
        current.readOnlyReason ?? '当前单据状态暂不允许重新开启',
        severity: MaskedToastSeverity.warning,
      );
      return false;
    }

    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final String usedRequestId =
        requestIdOverride ?? _apiService.nextRequestId();
    final int usedExpectedVersion = expectedVersionOverride ?? current.version;
    emit(
      state.copyWith(
        isSubmittingMutation: true,
        clearActiveCasConflict: true,
        clearActiveRequestConflict30016: true,
        clearErrorBanner: true,
      ),
    );

    try {
      await _apiService.transitionOrder(
        bookId: current.bookId,
        orderId: current.orderId,
        expectedVersion: usedExpectedVersion,
        action: action,
        currentCanDeleteFlag: current.effectiveCanDelete,
        requestId: usedRequestId,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      );
      if (isClosed || !_isScopeStillCurrent(boundScope)) {
        return false;
      }

      _pendingCasResubmitRunner = null;
      if (action == FinanceOrderTransitionAction.remove) {
        emit(
          state.copyWith(
            isSubmittingMutation: false,
            clearSelectedOrder: true,
            clearActiveCasConflict: true,
            clearActiveRequestConflict30016: true,
            orders: state.orders
                .where((FinanceOrderDetailDto o) => o.orderId != current.orderId)
                .toList(growable: false),
            lastActionFeedbackMessage: '空单据 #${current.orderId} 已删除',
          ),
        );
        _showToast('空单据已删除', severity: MaskedToastSeverity.success);
        await Future.wait<void>(<Future<void>>[
          _reloadSummaryOnly(),
          _reloadOrderPageOnly(pageNum: 1),
        ]);
        return true;
      }

      emit(
        state.copyWith(
          isSubmittingMutation: false,
          clearActiveCasConflict: true,
          clearActiveRequestConflict30016: true,
          lastActionFeedbackMessage: '单据 #${current.orderId} 已${action.labelZh}',
        ),
      );
      _showToast('单据已${action.labelZh}', severity: MaskedToastSeverity.success);
      await Future.wait<void>(<Future<void>>[
        selectOrder(current.orderId),
        _reloadSummaryOnly(),
        _reloadOrderPageOnly(pageNum: state.filterQuery.pageNum),
      ]);
      return true;
    } on Object catch (e) {
      await _handleOrderMutationException(
        e,
        boundScope: boundScope,
        orderId: current.orderId,
        localExpectedVersion: usedExpectedVersion,
        localOrderSnapshot: current,
        attemptedOperationLabelZh: action.labelZh,
        conflictedRequestId: usedRequestId,
        canResubmitPredicate: (FinanceOrderDetailDto latest) => switch (action) {
          FinanceOrderTransitionAction.close => latest.effectiveCanClose,
          FinanceOrderTransitionAction.reopen => latest.effectiveCanReopen,
          FinanceOrderTransitionAction.remove => latest.effectiveCanDelete,
        },
        resubmitBlockedReasonBuilder: (FinanceOrderDetailDto latest) =>
            latest.isClosedArchived
                ? '该单据已归档关闭，无需重复执行「${action.labelZh}」'
                : '远端单据最新状态不允许继续执行「${action.labelZh}」',
        resubmitRunner: (
          FinanceOrderDetailDto latest,
          String freshReqId,
        ) =>
            transitionSelectedOrder(
              action,
              expectedVersionOverride: latest.version,
              requestIdOverride: freshReqId,
              baseOrderOverride: latest,
            ),
      );
      return false;
    }
  }

  /// 人工确认历史待核对单据：`POST /fortune/finance/order/v2/{bookId}/{orderId}/reconciliation/confirm`
  /// （仅将 `reconciliationStatus` 置为 `'READY'` 并清空 `reconciliationNote`，保持整型生命周期 `status` `100/200/1000` 不变！）。
  Future<bool> confirmSelectedOrderReconciliation({
    int? expectedVersionOverride,
    String? requestIdOverride,
  }) async {
    if (!state.canWriteOrders) {
      _showToast('访客角色仅具备只读权限，禁止执行核对确认', severity: MaskedToastSeverity.warning);
      return false;
    }
    final FinanceOrderDetailDto? current = state.selectedOrderDetail;
    if (current == null) {
      return false;
    }

    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final String usedRequestId =
        requestIdOverride ?? _apiService.nextRequestId();
    final int usedExpectedVersion = expectedVersionOverride ?? current.version;
    emit(
      state.copyWith(
        isSubmittingMutation: true,
        clearActiveCasConflict: true,
        clearActiveRequestConflict30016: true,
        clearErrorBanner: true,
      ),
    );

    try {
      await _apiService.confirmReconciliation(
        bookId: current.bookId,
        orderId: current.orderId,
        expectedVersion: usedExpectedVersion,
        requestId: usedRequestId,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      );
      if (isClosed || !_isScopeStillCurrent(boundScope)) {
        return false;
      }

      _pendingCasResubmitRunner = null;
      emit(
        state.copyWith(
          isSubmittingMutation: false,
          clearActiveCasConflict: true,
          clearActiveRequestConflict30016: true,
          lastActionFeedbackMessage: '单据 #${current.orderId} 已完成人工核对确认，解除只读锁定',
        ),
      );
      _showToast('单据核对已确认，只读保护已解除', severity: MaskedToastSeverity.success);
      await Future.wait<void>(<Future<void>>[
        selectOrder(current.orderId),
        _reloadSummaryOnly(),
        _reloadOrderPageOnly(pageNum: state.filterQuery.pageNum),
      ]);
      return true;
    } on Object catch (e) {
      await _handleOrderMutationException(
        e,
        boundScope: boundScope,
        orderId: current.orderId,
        localExpectedVersion: usedExpectedVersion,
        localOrderSnapshot: current,
        attemptedOperationLabelZh: '确认单据核对无误',
        conflictedRequestId: usedRequestId,
        canResubmitPredicate: (FinanceOrderDetailDto latest) =>
            latest.isClientForcedReadOnlyHardLock,
        resubmitBlockedReasonBuilder: (FinanceOrderDetailDto _) =>
            '远端单据已完成核对解锁，无需重复确认',
        resubmitRunner: (
          FinanceOrderDetailDto latest,
          String freshReqId,
        ) =>
            confirmSelectedOrderReconciliation(
              expectedVersionOverride: latest.version,
              requestIdOverride: freshReqId,
            ),
      );
      return false;
    }
  }

  /// 单内分录生命周期状态动作：`confirm / unconfirm / void / restore`
  /// （客户端只读硬锁时 100% 前置 0 发包！必带 `requestId + expectedVersion`）。
  Future<bool> executeEntryLifecycleAction({
    required FinanceOrderEntryDto entry,
    required FinanceOrderEntryLifecycleAction action,
    int? expectedVersionOverride,
    String? requestIdOverride,
    FinanceOrderDetailDto? baseOrderOverride,
  }) async {
    if (!state.canWriteOrders) {
      _showToast('访客角色仅具备只读权限，禁止修改分录状态', severity: MaskedToastSeverity.warning);
      return false;
    }
    final FinanceOrderDetailDto? current =
        baseOrderOverride ?? state.selectedOrderDetail;
    if (current == null || current.orderId != entry.orderId) {
      return false;
    }
    if (current.isClientForcedReadOnlyHardLock || current.isClosedArchived) {
      _showToast(
        current.readOnlyReason ?? '当前单据已归档或处于待核对强制只读保护态，禁止修改分录状态',
        severity: MaskedToastSeverity.warning,
      );
      return false;
    }

    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final String usedRequestId =
        requestIdOverride ?? _apiService.nextRequestId();
    final int usedExpectedVersion = expectedVersionOverride ?? current.version;
    emit(
      state.copyWith(
        isSubmittingMutation: true,
        clearActiveCasConflict: true,
        clearActiveRequestConflict30016: true,
        clearErrorBanner: true,
      ),
    );

    try {
      final FinanceOrderMutationDto mutation =
          await _apiService.mutateEntryStatus(
        bookId: current.bookId,
        orderId: current.orderId,
        billId: entry.billId,
        expectedVersion: usedExpectedVersion,
        action: action,
        requestId: usedRequestId,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      );
      if (isClosed || !_isScopeStillCurrent(boundScope)) {
        return false;
      }

      _pendingCasResubmitRunner = null;
      emit(
        state.copyWith(
          isSubmittingMutation: false,
          selectedOrderDetail: current.copyWithVersion(mutation.version),
          clearActiveCasConflict: true,
          clearActiveRequestConflict30016: true,
          lastActionFeedbackMessage: '分录 #${entry.billId} 已${action.labelZh}',
        ),
      );
      _showToast('分录已${action.labelZh}', severity: MaskedToastSeverity.success);

      _coordinationCubit?.notifyBillMutated(
        bookId: current.bookId,
        billId: entry.billId,
        orderId: current.orderId,
        mutationAction: 'order_entry_${action.wirePathSegment}',
      );

      await Future.wait<void>(<Future<void>>[
        selectOrder(
          current.orderId,
          entryFilter: state.entryStatusFilter,
          highlightEntryBillId: state.highlightedEntryBillId,
        ),
        _reloadSummaryOnly(),
        _reloadOrderPageOnly(pageNum: state.filterQuery.pageNum),
      ]);
      return true;
    } on Object catch (e) {
      await _handleOrderMutationException(
        e,
        boundScope: boundScope,
        orderId: current.orderId,
        localExpectedVersion: usedExpectedVersion,
        localOrderSnapshot: current,
        attemptedOperationLabelZh: '${action.labelZh} (#${entry.billId})',
        draftAmount: entry.amountMoney,
        draftTitle: entry.title,
        conflictedRequestId: usedRequestId,
        canResubmitPredicate: (FinanceOrderDetailDto latest) =>
            !latest.isClientForcedReadOnlyHardLock && !latest.isClosedArchived,
        resubmitBlockedReasonBuilder: (FinanceOrderDetailDto latest) =>
            latest.isClosedArchived
                ? '该单据已归档关闭，无法修改单内明细状态'
                : '远端单据已进入待核对强制只读硬锁态，禁止变更分录状态',
        resubmitRunner: (
          FinanceOrderDetailDto latest,
          String freshReqId,
        ) =>
            executeEntryLifecycleAction(
              entry: entry,
              action: action,
              expectedVersionOverride: latest.version,
              requestIdOverride: freshReqId,
              baseOrderOverride: latest,
            ),
      );
      return false;
    }
  }

  /// 单内分录切换计入统计：`PATCH /fortune/bill/{bookId}/{billId}/include|exclude` + 强制重拉单据详情刷新 `version`。
  Future<bool> toggleEntryInclude(FinanceOrderEntryDto entry) async {
    if (!state.canWriteOrders) {
      _showToast('访客角色仅具备只读权限，禁止切换计入统计', severity: MaskedToastSeverity.warning);
      return false;
    }
    final FinanceOrderDetailDto? current = state.selectedOrderDetail;
    if (current == null || current.orderId != entry.orderId) {
      return false;
    }
    if (current.isClosedArchived || current.isClientForcedReadOnlyHardLock) {
      _showToast(
        current.readOnlyReason ?? '单据已归档或处于待核对强制只读保护态，禁止切换分录计入统计',
        severity: MaskedToastSeverity.warning,
      );
      return false;
    }

    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final bool targetInclude = !entry.include;
    emit(state.copyWith(isSubmittingMutation: true, clearErrorBanner: true));

    try {
      final FinanceOrderDetailDto refreshedDetail =
          await _apiService.toggleEntryIncludeAndRefreshDetail(
        bookId: current.bookId,
        orderId: current.orderId,
        billId: entry.billId,
        targetInclude: targetInclude,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      );
      if (isClosed || !_isScopeStillCurrent(boundScope)) {
        return false;
      }

      emit(
        state.copyWith(
          isSubmittingMutation: false,
          selectedOrderDetail: refreshedDetail,
          orders: _replaceOrderInList(state.orders, refreshedDetail),
          lastActionFeedbackMessage:
              targetInclude ? '分录已恢复计入统计' : '分录已设为不计入统计',
        ),
      );
      _showToast(
        targetInclude ? '已设为计入收支统计' : '已设为不计入收支统计',
      );

      _coordinationCubit?.notifyBillMutated(
        bookId: current.bookId,
        billId: entry.billId,
        orderId: current.orderId,
        mutationAction:
            targetInclude ? 'order_entry_include' : 'order_entry_exclude',
      );

      await selectOrder(
        current.orderId,
        entryFilter: state.entryStatusFilter,
        highlightEntryBillId: state.highlightedEntryBillId,
      );
      return true;
    } on Object catch (e) {
      await _handleOrderMutationException(
        e,
        boundScope: boundScope,
        orderId: current.orderId,
        localExpectedVersion: current.version,
        localOrderSnapshot: current,
        attemptedOperationLabelZh: '切换分录 #${entry.billId} 计入统计',
        conflictedRequestId: '',
        canResubmitPredicate: (FinanceOrderDetailDto _) => false,
        resubmitBlockedReasonBuilder: (FinanceOrderDetailDto _) =>
            '请先查看最新单据分录状态后再决定是否切换统计口径',
      );
      return false;
    }
  }

  // ──────────────────────────────────────────────────────────────
  // 30011 动态 v{N} -> v{N+1} 乐观锁复核与安全出口 & 30016 冲突硬阻断
  // ──────────────────────────────────────────────────────────────

  /// 点击 `30011` 差异复核卡上的「刷新至 `v{N+1}` 并确认重提」：刷新 `expectedVersion` 并签发全新 UUIDv4 `requestId` 安全重提。
  Future<bool> confirmCasRefreshAndResubmit() async {
    final FinanceOrderCasConflictCompareDto? cas = state.activeCasConflict;
    final _CasResubmitRunner? runner = _pendingCasResubmitRunner;
    final FinanceOrderDetailDto? latest = state.selectedOrderDetail;
    if (cas == null ||
        !cas.canResubmitWithLatestVersion ||
        runner == null ||
        latest == null) {
      return false;
    }
    final String freshReqId = _apiService.nextRequestId();
    return await runner(latest, freshReqId);
  }

  /// 安全出口 ①：「查看最新单据详情 (`v{N+1}`)」（跨全姿态锁定同一 `orderId` 刷新最新详情）。
  Future<void> escapeCasViewLatestOrderDetail() async {
    final int? targetOrderId =
        state.activeCasConflict?.orderId ?? state.selectedOrderId;
    _pendingCasResubmitRunner = null;
    emit(
      state.copyWith(
        clearActiveCasConflict: true,
        clearActiveRequestConflict30016: true,
        clearErrorBanner: true,
      ),
    );
    if (targetOrderId != null && targetOrderId > 0) {
      await selectOrder(targetOrderId);
    }
  }

  /// 安全出口 ②：「改选其他进行中单据」（清空当前冲突并返回进行中单据筛选列表）。
  Future<void> escapeCasSelectAnotherOrder() async {
    _pendingCasResubmitRunner = null;
    emit(
      state.copyWith(
        clearSelectedOrder: true,
        clearActiveCasConflict: true,
        clearActiveRequestConflict30016: true,
        clearErrorBanner: true,
        filterQuery: state.filterQuery.copyWith(status: 200, pageNum: 1),
      ),
    );
    await _reloadOrderPageOnly(pageNum: 1);
  }

  /// `30016` 幂等载荷冲突阻断出口 ①：刷新查阅单据分录列表核实远端实际入账状态。
  Future<void> inspectRemoteAfter30016Conflict() async {
    final int? targetOrderId =
        state.activeRequestConflict30016?.orderId ?? state.selectedOrderId;
    emit(
      state.copyWith(
        clearActiveRequestConflict30016: true,
        clearErrorBanner: true,
      ),
    );
    if (targetOrderId != null && targetOrderId > 0) {
      await selectOrder(targetOrderId);
    }
  }

  /// `30016` 幂等载荷冲突阻断出口 ②：清除冲突阻断标记，后续用户重新发起操作将签发全新 UUIDv4 `requestId`。
  void dismiss30016ConflictForNewRequest() {
    emit(
      state.copyWith(
        clearActiveRequestConflict30016: true,
        clearErrorBanner: true,
      ),
    );
  }

  /// 点击分录票据附件标识（`entry.hasFile == true`）唤起 `#12 goods_lightbox` 票据灯箱。
  void openEntryAttachmentsLightbox(FinanceOrderEntryDto entry) {
    if (!entry.hasFile) {
      return;
    }
    final ActiveScopeState scope = _activeScopeCubit.state;
    final int targetBookId = scope.snapshot.bookId ?? entry.bookId;
    _modalHostCubit?.openModal(
      BusinessModalKind.goodsLightbox,
      payload: GoodsLightboxModalPayload(
        bookId: targetBookId,
        billId: entry.billId,
        subjectTitle: '${entry.title}（单据分录 #${entry.billId}）票据附件',
        referenceAmount: entry.amountMoney,
        currencyPrefix: entry.currencyCode,
        onLoadAttachmentFiles: () => _apiService.fetchEntryAttachmentFiles(
          billId: entry.billId,
          authorizer: scope.authorizer,
          targetGroupRole: scope.groupRole,
        ),
      ),
    );
  }

  /// 点击单据详情工作台 `4 / 5 / 5` 动作胶囊：客户端强制只读硬锁时 100% 拦截（0 发包）。
  bool launchOrderActionQuickAdd(EnrichedOrderActionCapsuleDto capsule) {
    final FinanceOrderDetailDto? detail = state.selectedOrderDetail;
    if (detail == null) {
      return false;
    }
    if (detail.isClientForcedReadOnlyHardLock) {
      _showToast(
        detail.readOnlyReason ?? '单据处于待核对强制只读保护态，已禁止所有分录记账动作',
        severity: MaskedToastSeverity.warning,
      );
      return false;
    }
    if (!capsule.isEnabled) {
      _showToast(
        capsule.disabledReasonZh.isNotEmpty
            ? capsule.disabledReasonZh
            : '当前动作已锁止不可执行',
        severity: MaskedToastSeverity.warning,
      );
      return false;
    }
    final RequestScopeSnapshot snap = _activeScopeCubit.currentScopeSnapshot;
    _coordinationCubit?.requestOpenQuickAdd(
      kind: QuickAddLaunchKind.createNew,
      bookId: detail.bookId,
      groupId: snap.groupId,
      initialBillType: capsule.capability.mappedBillType,
      orderContext: detail.toQuickAddContext(),
      sourceActionCode: capsule.capability.actionCode,
    );
    return true;
  }

  /// `CLOSE (1000)` 归档态在全部五种姿态下点击「+ 新建记账」：彻底清空单据上下文拉起纯净普通支出 `QuickAdd`。
  bool launchCleanOrdinaryExpenseFromClosedOrder() {
    if (!state.canWriteOrders) {
      _showToast('访客角色仅具备只读权限，禁止新建记账', severity: MaskedToastSeverity.warning);
      return false;
    }
    final RequestScopeSnapshot snap = _activeScopeCubit.currentScopeSnapshot;
    final int? targetBookId = snap.bookId ?? state.selectedOrderDetail?.bookId;
    if (targetBookId == null || targetBookId <= 0) {
      return false;
    }
    _coordinationCubit?.requestOpenQuickAdd(
      kind: QuickAddLaunchKind.createNew,
      bookId: targetBookId,
      groupId: snap.groupId,
    );
    return true;
  }

  /// 点击单内分录「编辑」：客户端只读硬锁或 `orderLedgerVersion == 0` 均 100% 硬阻断（0 发包）！
  bool launchEditOrderEntry(FinanceOrderEntryDto entry) {
    if (!state.canWriteOrders) {
      _showToast('访客角色仅具备只读权限，禁止编辑分录', severity: MaskedToastSeverity.warning);
      return false;
    }
    final FinanceOrderDetailDto? detail = state.selectedOrderDetail;
    if (detail == null) {
      return false;
    }
    if (entry.isLegacyLedgerV0ReadOnly) {
      _showToast(
        entry.readOnlyReason ??
            '旧版历史单据明细仅供核对查阅，不支持直接编辑',
        severity: MaskedToastSeverity.warning,
      );
      return false;
    }
    if (detail.isClosedArchived ||
        detail.isClientForcedReadOnlyHardLock ||
        !entry.canEditInV2) {
      _showToast(
        entry.readOnlyReason ?? detail.readOnlyReason ?? '当前单据或分录处于只读状态，禁止编辑',
        severity: MaskedToastSeverity.warning,
      );
      return false;
    }

    final OrderActionCapability? sourceCap =
        OrderActionCapability.reverseLookupFromEntry(
      orderType: detail.type,
      orderComponent: entry.orderComponent,
      billType: entry.billType,
      accountId: entry.accountId,
    );
    if (sourceCap == null) {
      _showToast('无法识别该分录对应的单据动作组件，已阻止编辑', severity: MaskedToastSeverity.warning);
      return false;
    }

    final RequestScopeSnapshot snap = _activeScopeCubit.currentScopeSnapshot;
    _coordinationCubit?.requestOpenQuickAdd(
      kind: QuickAddLaunchKind.editExisting,
      bookId: detail.bookId,
      groupId: snap.groupId,
      initialBillType: entry.billType,
      sourceBill: entry.toFortuneBillDto(),
      orderContext: detail.toQuickAddContext(),
      sourceActionCode: sourceCap.actionCode,
    );
    return true;
  }

  /// 单据分录“复制同款”白名单精确匹配硬阻断（闭合 `G-M4-02` & `G-M4-03` 硬锁前置校验）。
  Future<bool> launchCopyOrderEntryStrict(FinanceOrderEntryDto entry) async {
    if (!state.canWriteOrders) {
      _showToast('访客角色仅具备只读权限，禁止复制分录', severity: MaskedToastSeverity.warning);
      return false;
    }
    final FinanceOrderDetailDto? currentLocal = state.selectedOrderDetail;
    if (currentLocal != null &&
        currentLocal.orderId == entry.orderId &&
        currentLocal.isClientForcedReadOnlyHardLock) {
      _showToast(
        currentLocal.readOnlyReason ?? '关联单据处于待核对强制只读保护态，禁止复制分录',
        severity: MaskedToastSeverity.warning,
      );
      return false;
    }

    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final int targetBookId = boundScope.bookId ?? entry.bookId;

    FinanceOrderDetailDto? latestDetail = state.selectedOrderDetail;
    if (_apiService.hasActiveClient) {
      try {
        latestDetail = await _apiService.fetchDetail(
          bookId: targetBookId,
          orderId: entry.orderId,
          authorizer: scope.authorizer,
          targetGroupRole: scope.groupRole,
        );
        if (!isClosed &&
            _isScopeStillCurrent(boundScope) &&
            state.selectedOrderId == latestDetail.orderId) {
          emit(
            state.copyWith(
              selectedOrderDetail: latestDetail,
              orders: _replaceOrderInList(state.orders, latestDetail),
            ),
          );
        }
      } on Object catch (e) {
        _showToast(
          '读取父单据最新动作白名单失败，已安全阻断复制：${_formatError(e)}',
          severity: MaskedToastSeverity.danger,
        );
        return false;
      }
    }

    if (latestDetail == null) {
      _showToast('缺少关联父单据上下文，禁止复制分录', severity: MaskedToastSeverity.warning);
      return false;
    }

    if (latestDetail.isClosedArchived ||
        latestDetail.isClientForcedReadOnlyHardLock) {
      _showToast(
        latestDetail.readOnlyReason ?? '关联单据已归档或处于待核对强制只读锁定态，禁止复制分录',
        severity: MaskedToastSeverity.warning,
      );
      return false;
    }

    final OrderActionCapability? sourceCap =
        OrderActionCapability.reverseLookupFromEntry(
      orderType: latestDetail.type,
      orderComponent: entry.orderComponent,
      billType: entry.billType,
      accountId: entry.accountId,
    );
    if (sourceCap == null) {
      _showToast(
        '历史分录缺少明确动作组件标识，无法安全校验动作白名单，已禁止复制',
        severity: MaskedToastSeverity.warning,
      );
      return false;
    }

    final OrderActionCapability? matchedTarget =
        OrderActionCapability.resolveCopyTargetStrict(
      orderType: latestDetail.type,
      sourceActionCode: sourceCap.actionCode,
      latestAllowedEntryActions: latestDetail.effectiveAllowedEntryActions,
      reconciliationStatus: latestDetail.reconciliationStatus,
      pendingAmount: latestDetail.pendingAmountMoney,
    );
    if (matchedTarget == null) {
      _showToast(
        '动作「${sourceCap.labelZh} (${sourceCap.actionCode})」当前不在单据最新允许动作白名单内或待结清余额已为 0，已硬阻断复制（严禁回退其他动作）',
        severity: MaskedToastSeverity.warning,
      );
      return false;
    }

    _coordinationCubit?.requestOpenQuickAdd(
      kind: QuickAddLaunchKind.copySameStyle,
      bookId: latestDetail.bookId,
      groupId: boundScope.groupId,
      initialBillType: matchedTarget.mappedBillType,
      sourceBill: entry.toFortuneBillDto().copyWith(hasFile: false),
      orderContext: latestDetail.toQuickAddContext(),
      sourceActionCode: matchedTarget.actionCode,
    );
    return true;
  }

  // ── 内部刷新与 30011 / 30016 仲裁辅助 ──

  Future<void> _reloadSummaryOnly() async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final int? targetBookId = boundScope.bookId;
    if (targetBookId == null || !_apiService.hasActiveClient) {
      return;
    }
    try {
      final FinanceOrderV2SummaryDto summary = await _apiService.fetchSummary(
        bookId: targetBookId,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
        fallbackCurrencyCode: boundScope.baseCurrency,
      );
      if (!isClosed && _isScopeStillCurrent(boundScope)) {
        emit(state.copyWith(summary: summary));
      }
    } on Object {
      // 局部汇总静默容错
    }
  }

  Future<void> _reloadOrderPageOnly({required int pageNum}) async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    final RequestScopeSnapshot boundScope = scope.snapshot;
    final int? targetBookId = boundScope.bookId;
    if (targetBookId == null || !_apiService.hasActiveClient) {
      return;
    }
    final FinanceOrderPageQueryDto targetQuery = state.filterQuery.copyWith(
      pageNum: pageNum < 1 ? 1 : pageNum,
      pageSize: clampFinanceOrderV2PageSize(state.filterQuery.pageSize),
    );
    emit(state.copyWith(isLoadingOrders: true, filterQuery: targetQuery));
    try {
      final FinanceOrderPageDto<FinanceOrderDetailDto> page =
          await _apiService.fetchOrderPage(
        bookId: targetBookId,
        query: targetQuery,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      );
      if (!isClosed && _isScopeStillCurrent(boundScope)) {
        emit(
          state.copyWith(
            orders: page.rows,
            totalOrders: page.total,
            hasMoreOrders: page.rows.length < page.total,
            isLoadingOrders: false,
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed && _isScopeStillCurrent(boundScope)) {
        emit(
          state.copyWith(
            isLoadingOrders: false,
            errorBannerMessage: _formatError(e),
          ),
        );
      }
    }
  }

  Future<List<FinanceOrderCounterpartyPayeeOptionDto>> _safeLoadEnabledPayees({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    required GroupRole? targetGroupRole,
  }) async {
    try {
      return await _apiService.fetchEnabledCounterpartyPayees(
        bookId: bookId,
        authorizer: authorizer,
        targetGroupRole: targetGroupRole,
      );
    } on Object {
      return state.enabledPayees;
    }
  }

  Future<int?> _safeFetchAllEntriesTotal({
    required int bookId,
    required int orderId,
    required OrthogonalRbacAuthorizer authorizer,
    required GroupRole? targetGroupRole,
  }) async {
    try {
      final FinanceOrderPageDto<FinanceOrderEntryDto> page =
          await _apiService.fetchEntriesPage(
        bookId: bookId,
        orderId: orderId,
        entryStatus: FinanceOrderEntryStatusFilter.all,
        pageSize: 1,
        authorizer: authorizer,
        targetGroupRole: targetGroupRole,
      );
      return page.total;
    } on Object {
      return null;
    }
  }

  Future<void> _handleOrderMutationException(
    Object error, {
    required RequestScopeSnapshot boundScope,
    required int orderId,
    required int localExpectedVersion,
    required FinanceOrderDetailDto? localOrderSnapshot,
    required String attemptedOperationLabelZh,
    required String conflictedRequestId,
    required bool Function(FinanceOrderDetailDto latest) canResubmitPredicate,
    required String Function(FinanceOrderDetailDto latest)
        resubmitBlockedReasonBuilder,
    _CasResubmitRunner? resubmitRunner,
    DecimalMoney? draftAmount,
    String? draftTitle,
    String? draftDueDate,
    String? draftRemark,
  }) async {
    if (isClosed || !_isScopeStillCurrent(boundScope)) {
      return;
    }
    final int? bizCode = switch (error) {
      final FortuneBusinessException be => be.bizCode,
      final IdempotencyPayloadConflictException ie => ie.bizCode,
      _ => null,
    };

    // 1. 30016 ORDER_REQUEST_CONFLICT 同键异参幂等冲突硬阻断（严禁自动重放、严禁伪装成功！）
    if (bizCode == FortuneBizCodes.orderIdempotentPayloadConflict) {
      _pendingCasResubmitRunner = null;
      final String msg = _formatError(error);
      final int targetBookId =
          boundScope.bookId ?? localOrderSnapshot?.bookId ?? 0;
      emit(
        state.copyWith(
          isSubmittingMutation: false,
          activeRequestConflict30016: FinanceOrderRequestConflict30016Dto(
            orderId: orderId,
            bookId: targetBookId,
            conflictedRequestId: conflictedRequestId,
            attemptedOperationLabelZh: attemptedOperationLabelZh,
            serverMessage: msg,
          ),
          errorBannerMessage: msg,
        ),
      );
      _showToast(msg, severity: MaskedToastSeverity.danger);
      return;
    }

    // 2. 30011 ORDER_VERSION_CONFLICT 动态 v{N} -> v{N+1} 乐观锁并发差异复核
    if (bizCode == FortuneBizCodes.orderOptimisticLockConflict) {
      final ActiveScopeState scope = _activeScopeCubit.state;
      final int targetBookId =
          boundScope.bookId ?? localOrderSnapshot?.bookId ?? 0;
      FinanceOrderDetailDto? remoteLatest;
      if (targetBookId > 0 && orderId > 0 && _apiService.hasActiveClient) {
        try {
          remoteLatest = await _apiService.fetchDetail(
            bookId: targetBookId,
            orderId: orderId,
            authorizer: scope.authorizer,
            targetGroupRole: scope.groupRole,
          );
        } on Object {
          remoteLatest = null;
        }
      }
      if (isClosed || !_isScopeStillCurrent(boundScope)) {
        return;
      }

      if (remoteLatest != null) {
        final bool allowResubmit =
            resubmitRunner != null && canResubmitPredicate(remoteLatest);
        _pendingCasResubmitRunner = allowResubmit ? resubmitRunner : null;
        final FinanceOrderCasConflictCompareDto casDto =
            FinanceOrderCasConflictCompareDto(
          orderId: orderId,
          bookId: targetBookId,
          localExpectedVersion: localExpectedVersion,
          localOrderContext: localOrderSnapshot?.toQuickAddContext(),
          remoteLatestContext: remoteLatest.toQuickAddContext(),
          attemptedOperationLabelZh: attemptedOperationLabelZh,
          draftAmount: draftAmount,
          draftTitle: draftTitle,
          draftDueDate: draftDueDate,
          draftRemark: draftRemark,
          canResubmitWithLatestVersion: allowResubmit,
          resubmitBlockedReasonZh:
              allowResubmit ? '' : resubmitBlockedReasonBuilder(remoteLatest),
          isEntryCreateOrCopyDraft: false,
        );
        emit(
          state.copyWith(
            isSubmittingMutation: false,
            selectedOrderId: remoteLatest.orderId,
            selectedOrderDetail: remoteLatest,
            orders: _replaceOrderInList(state.orders, remoteLatest),
            activeCasConflict: casDto,
            errorBannerMessage:
                '单据内容已被其他设备更新（第 $localExpectedVersion 版 → 第 ${remoteLatest.version} 版）',
          ),
        );
        _showToast(
          '单据版本已变更（v$localExpectedVersion → v${remoteLatest.version}），请复核差异',
          severity: MaskedToastSeverity.warning,
        );
        return;
      }
    }

    _pendingCasResubmitRunner = null;
    final String msg = _formatError(error);
    emit(
      state.copyWith(
        isSubmittingMutation: false,
        errorBannerMessage: msg,
      ),
    );
    _showToast(msg, severity: MaskedToastSeverity.danger);
  }

  bool _isScopeStillCurrent(RequestScopeSnapshot boundScope) {
    final RequestScopeSnapshot live = _activeScopeCubit.currentScopeSnapshot;
    return live.sessionEpoch == boundScope.sessionEpoch &&
        live.scopeRevision == boundScope.scopeRevision &&
        live.bookId == boundScope.bookId;
  }

  static List<FinanceOrderDetailDto> _replaceOrderInList(
    List<FinanceOrderDetailDto> currentList,
    FinanceOrderDetailDto updated,
  ) {
    bool found = false;
    final List<FinanceOrderDetailDto> next = <FinanceOrderDetailDto>[];
    for (final FinanceOrderDetailDto item in currentList) {
      if (item.orderId == updated.orderId) {
        next.add(updated);
        found = true;
      } else {
        next.add(item);
      }
    }
    return found ? next : currentList;
  }

  void _showToast(
    String message, {
    MaskedToastSeverity severity = MaskedToastSeverity.info,
  }) {
    _toastController?.show(message, severity: severity);
  }

  static String _formatError(Object error) {
    return switch (error) {
      final ValidationFailure vf => vf.message,
      final FortuneBusinessException be
          when be.bizCode == FortuneBizCodes.orderOptimisticLockConflict =>
        '单据已被其他设备更新，请核对最新内容后再操作',
      final FortuneBusinessException be
          when be.bizCode == FortuneBizCodes.orderIdempotentPayloadConflict =>
        '检测到重复提交保护：${be.message}',
      final FortuneBusinessException be => be.message,
      final IdempotencyPayloadConflictException ie =>
        '提交内容与上一次未完成请求不一致：${ie.message}',
      _ => FortuneNetworkErrorSanitizer.toUserFriendlyMessage(error),
    };
  }

  @override
  Future<void> close() async {
    _keywordDebounceTimer?.cancel();
    _pendingCasResubmitRunner = null;
    await _scopeSub?.cancel();
    await _coordSub?.cancel();
    await super.close();
  }
}

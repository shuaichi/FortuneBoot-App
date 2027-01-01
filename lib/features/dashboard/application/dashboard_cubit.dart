import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/dashboard/data/dashboard_models_and_service.dart';
import 'package:meta/meta.dart';

/// 总览工作台聚合状态（覆盖三接口互斥聚合、单模块局部重试与 7 卡双通道布局编辑）。
@immutable
class DashboardState extends Equatable {
  DashboardState({
    this.isInitialLoading = false,
    this.isOfflinePreview = false,
    this.isNetworkDisconnected = false,
    this.monthStartDay = 1,
    this.selectedBillingYear,
    this.selectedBillingMonth,
    this.periodWindow,
    DashboardOverviewDto? overview,
    this.overviewError,
    this.normalUnconfirmedCount = 0,
    this.normalUnconfirmedError,
    this.orderResolution,
    this.orderSummaryError,
    List<FortuneBillDto> recentBills = const <FortuneBillDto>[],
    this.recentBillsError,
    List<DashboardCategoryShareDto> categoryTop =
        const <DashboardCategoryShareDto>[],
    this.categoryTopError,
    DashboardLayoutConfig? layoutConfig,
    this.isEditingLayout = false,
    this.baseCurrency = 'CNY',
    BookFilterDictionariesSnapshot? dictionariesSnapshot,
  })  : overview = overview ?? DashboardOverviewDto(),
        recentBills = List<FortuneBillDto>.unmodifiable(recentBills),
        categoryTop = List<DashboardCategoryShareDto>.unmodifiable(categoryTop),
        layoutConfig = layoutConfig ?? DashboardCardCatalog.defaultConfig,
        dictionariesSnapshot =
            dictionariesSnapshot ?? BookFilterDictionariesSnapshot.empty;

  final bool isInitialLoading;
  final bool isOfflinePreview;
  final bool isNetworkDisconnected;
  final int monthStartDay;
  final int? selectedBillingYear;
  final int? selectedBillingMonth;
  final CustomBillingPeriodWindow? periodWindow;

  final DashboardOverviewDto overview;
  final String? overviewError;

  /// 日常待确认账单笔数唯一真值（绑定 `bill/getPage(confirm=false,recycleBin=false).total`）。
  final int normalUnconfirmedCount;
  final String? normalUnconfirmedError;

  /// 报销/借贷待确认双基线分级保真结果。
  final OrderPendingResolutionDto? orderResolution;
  final String? orderSummaryError;

  final List<FortuneBillDto> recentBills;
  final String? recentBillsError;

  final List<DashboardCategoryShareDto> categoryTop;
  final String? categoryTopError;

  final DashboardLayoutConfig layoutConfig;
  final bool isEditingLayout;
  final String baseCurrency;
  final BookFilterDictionariesSnapshot dictionariesSnapshot;

  int get readyOrderPendingCount => orderResolution?.displayPendingCount ?? 0;

  bool get supportsMutuallyExclusiveDeduplicatedTotal =>
      normalUnconfirmedError == null &&
      orderSummaryError == null &&
      (orderResolution?.supportsExactMutuallyExclusiveSum ?? true);

  /// 严格互斥去重合计（绝不混入 `DashboardVo.unconfirmedCount`）。
  int get mutuallyExclusivePendingTotal =>
      normalUnconfirmedCount + readyOrderPendingCount;

  DashboardState copyWith({
    bool? isInitialLoading,
    bool? isOfflinePreview,
    bool? isNetworkDisconnected,
    int? monthStartDay,
    int? selectedBillingYear,
    int? selectedBillingMonth,
    bool clearSelectedBillingPeriod = false,
    CustomBillingPeriodWindow? periodWindow,
    DashboardOverviewDto? overview,
    String? overviewError,
    bool clearOverviewError = false,
    int? normalUnconfirmedCount,
    String? normalUnconfirmedError,
    bool clearNormalUnconfirmedError = false,
    OrderPendingResolutionDto? orderResolution,
    bool clearOrderResolution = false,
    String? orderSummaryError,
    bool clearOrderSummaryError = false,
    List<FortuneBillDto>? recentBills,
    String? recentBillsError,
    bool clearRecentBillsError = false,
    List<DashboardCategoryShareDto>? categoryTop,
    String? categoryTopError,
    bool clearCategoryTopError = false,
    DashboardLayoutConfig? layoutConfig,
    bool? isEditingLayout,
    String? baseCurrency,
    BookFilterDictionariesSnapshot? dictionariesSnapshot,
  }) {
    return DashboardState(
      isInitialLoading: isInitialLoading ?? this.isInitialLoading,
      isOfflinePreview: isOfflinePreview ?? this.isOfflinePreview,
      isNetworkDisconnected:
          isNetworkDisconnected ?? this.isNetworkDisconnected,
      monthStartDay: monthStartDay ?? this.monthStartDay,
      selectedBillingYear: clearSelectedBillingPeriod
          ? null
          : (selectedBillingYear ?? this.selectedBillingYear),
      selectedBillingMonth: clearSelectedBillingPeriod
          ? null
          : (selectedBillingMonth ?? this.selectedBillingMonth),
      periodWindow: periodWindow ?? this.periodWindow,
      overview: overview ?? this.overview,
      overviewError:
          clearOverviewError ? null : (overviewError ?? this.overviewError),
      normalUnconfirmedCount:
          normalUnconfirmedCount ?? this.normalUnconfirmedCount,
      normalUnconfirmedError: clearNormalUnconfirmedError
          ? null
          : (normalUnconfirmedError ?? this.normalUnconfirmedError),
      orderResolution:
          clearOrderResolution ? null : (orderResolution ?? this.orderResolution),
      orderSummaryError: clearOrderSummaryError
          ? null
          : (orderSummaryError ?? this.orderSummaryError),
      recentBills: recentBills ?? this.recentBills,
      recentBillsError: clearRecentBillsError
          ? null
          : (recentBillsError ?? this.recentBillsError),
      categoryTop: categoryTop ?? this.categoryTop,
      categoryTopError: clearCategoryTopError
          ? null
          : (categoryTopError ?? this.categoryTopError),
      layoutConfig: layoutConfig ?? this.layoutConfig,
      isEditingLayout: isEditingLayout ?? this.isEditingLayout,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      dictionariesSnapshot: dictionariesSnapshot ?? this.dictionariesSnapshot,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isInitialLoading,
        isOfflinePreview,
        isNetworkDisconnected,
        monthStartDay,
        selectedBillingYear,
        selectedBillingMonth,
        periodWindow,
        overview,
        overviewError,
        normalUnconfirmedCount,
        normalUnconfirmedError,
        orderResolution,
        orderSummaryError,
        recentBills,
        recentBillsError,
        categoryTop,
        categoryTopError,
        layoutConfig,
        isEditingLayout,
        baseCurrency,
        dictionariesSnapshot,
      ];
}

/// `L2` 总览工作台状态机（并行三接口互斥聚合 + 局部模块重试 + 7 卡布局持久化 + 作用域防串数）。
class DashboardCubit extends Cubit<DashboardState>
    implements CardLayoutPreferencesResetPort, MonthStartDaySyncPort {
  DashboardCubit({
    required DashboardApiService apiService,
    required ActiveScopeCubit activeScopeCubit,
    DashboardPreferencesStore? preferencesStore,
    BookFilterDictionariesLookupPort? dictionariesLookupPort,
    BillStreamCoordinationCubit? coordinationCubit,
    BusinessModalHostCubit? modalHostCubit,
    ServerNodeBaselineInfo Function()? nodeBaselineProvider,
    (int year, int month, int day) Function()? serverLocalDateOverrideProvider,
    bool autoLoadOnInit = true,
  })  : _apiService = apiService,
        _activeScopeCubit = activeScopeCubit,
        _preferencesStore = preferencesStore ?? DashboardPreferencesStore(),
        _dictionariesLookupPort = dictionariesLookupPort,
        _coordinationCubit = coordinationCubit,
        _modalHostCubit = modalHostCubit,
        _nodeBaselineProvider =
            nodeBaselineProvider ?? (() => const ServerNodeBaselineInfo.modernFreeze()),
        _serverLocalDateOverrideProvider = serverLocalDateOverrideProvider,
        super(DashboardState()) {
    _scopeSubscription = _activeScopeCubit.stream.listen(_onScopeChanged);
    _coordSubscription =
        _coordinationCubit?.stream.listen(_onCoordinationSignal);
    if (autoLoadOnInit) {
      unawaited(initializeAndRefresh());
    }
  }

  final DashboardApiService _apiService;
  final ActiveScopeCubit _activeScopeCubit;
  final DashboardPreferencesStore _preferencesStore;
  final BookFilterDictionariesLookupPort? _dictionariesLookupPort;
  final BillStreamCoordinationCubit? _coordinationCubit;
  final BusinessModalHostCubit? _modalHostCubit;
  final ServerNodeBaselineInfo Function() _nodeBaselineProvider;
  final (int year, int month, int day) Function()?
      _serverLocalDateOverrideProvider;

  StreamSubscription<ActiveScopeState>? _scopeSubscription;
  StreamSubscription<BillStreamCoordinationState>? _coordSubscription;
  int _lastObservedScopeRevision = -1;
  int _lastObservedBookMutationCounter = 0;
  int _lastObservedMasterDataCounter = 0;
  int _loadedSessionEpoch = -1;
  int? _loadedGroupId;
  int? _loadedBookId;
  int? _dictionariesLoadedBookId;
  bool _hasLoadedCurrentBookOnce = false;

  void _onScopeChanged(ActiveScopeState nextScope) {
    final int rev = nextScope.snapshot.scopeRevision;
    if (rev == _lastObservedScopeRevision) {
      return;
    }
    _lastObservedScopeRevision = rev;
    unawaited(refreshAllParallel());
  }

  void _onCoordinationSignal(BillStreamCoordinationState signal) {
    if (signal.bookMutationCounter != _lastObservedBookMutationCounter) {
      _lastObservedBookMutationCounter = signal.bookMutationCounter;
      final int? currentBookId = _activeScopeCubit.state.snapshot.bookId;
      if (currentBookId != null &&
          signal.lastMutatedBookId == currentBookId) {
        unawaited(refreshAllParallel());
      }
    }
    if (signal.masterDataMutationCounter != _lastObservedMasterDataCounter) {
      _lastObservedMasterDataCounter = signal.masterDataMutationCounter;
      final int? currentBookId = _activeScopeCubit.state.snapshot.bookId;
      if (currentBookId != null &&
          (signal.lastMasterDataBookId == null ||
              signal.lastMasterDataBookId == currentBookId)) {
        _dictionariesLoadedBookId = null;
        unawaited(refreshAllParallel());
      }
    }
  }

  /// 初始化读取持久化 7 卡布局与 `monthStartDay`，并触发总览三接口并行聚合。
  Future<void> initializeAndRefresh() async {
    final DashboardLayoutConfig savedLayout =
        await _preferencesStore.readLayoutConfig();
    final int savedMonthStartDay =
        await _preferencesStore.readBillingMonthStartDay();
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        layoutConfig: savedLayout,
        monthStartDay: savedMonthStartDay,
      ),
    );
    await refreshAllParallel();
  }

  /// 解析当前服务端时区下的真实当前账期年月 `(year, month)`。
  (int year, int month) resolveCurrentActiveYearMonth({int? monthStartDay}) {
    return CustomBillingPeriodWindow.resolveCurrentBillingYearMonth(
      monthStartDay: monthStartDay ?? state.monthStartDay,
      serverTimezone: _activeScopeCubit.state.snapshot.serverTimezone,
      serverLocalDateOverride: _serverLocalDateOverrideProvider?.call(),
    );
  }

  /// 选择指定历史或当前账期月份（未来月份自动拒绝，选择当前月自动复位至实时账期）并并行重拉总览/预算/排行。
  Future<bool> selectBillingYearMonth({
    required int year,
    required int month,
  }) async {
    final int clampedMonth = month.clamp(1, 12);
    final (int curY, int curM) = resolveCurrentActiveYearMonth();
    if (year > curY || (year == curY && clampedMonth > curM)) {
      return false;
    }
    if (year == curY && clampedMonth == curM) {
      emit(state.copyWith(clearSelectedBillingPeriod: true));
    } else {
      emit(
        state.copyWith(
          selectedBillingYear: year,
          selectedBillingMonth: clampedMonth,
        ),
      );
    }
    await refreshAllParallel();
    return true;
  }

  /// 一键回到当前所属账期月份并重拉总览数据。
  Future<void> resetToCurrentBillingMonth() async {
    if (state.selectedBillingYear == null &&
        state.selectedBillingMonth == null) {
      return;
    }
    emit(state.copyWith(clearSelectedBillingPeriod: true));
    await refreshAllParallel();
  }

  /// 更新自定义月账期起始日（`1..31`）并持久化重拉看板。
  Future<void> updateBillingMonthStartDay(int nextStartDay) async {
    final int clamped = nextStartDay.clamp(1, 31);
    await _preferencesStore.writeBillingMonthStartDay(clamped);
    if (isClosed) {
      return;
    }
    emit(state.copyWith(monthStartDay: clamped));
    await refreshAllParallel();
  }

  /// 三接口（及近期流水/分类构成）全并行拉取：任一单接口失败仅记录模块级错误供原地重试，绝不拖垮已成功卡片。
  Future<void> refreshAllParallel() async {
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    _lastObservedScopeRevision = snap.scopeRevision;

    final int monthStart = await _preferencesStore.readBillingMonthStartDay();
    final (int curY, int curM) =
        CustomBillingPeriodWindow.resolveCurrentBillingYearMonth(
      monthStartDay: monthStart,
      serverTimezone: snap.serverTimezone,
      serverLocalDateOverride: _serverLocalDateOverrideProvider?.call(),
    );
    final int? selY = state.selectedBillingYear;
    final int? selM = state.selectedBillingMonth;
    final bool hasValidHistoricalSelection = selY != null &&
        selM != null &&
        (selY < curY || (selY == curY && selM < curM));
    final CustomBillingPeriodWindow window = hasValidHistoricalSelection
        ? CustomBillingPeriodWindow.computeForYearMonth(
            year: selY,
            month: selM,
            monthStartDay: monthStart,
            serverTimezone: snap.serverTimezone,
          )
        : CustomBillingPeriodWindow.compute(
            monthStartDay: monthStart,
            serverTimezone: snap.serverTimezone,
            serverLocalDateOverride: _serverLocalDateOverrideProvider?.call(),
          );

    if (!snap.hasAuthenticatedSession ||
        snap.bookId == null ||
        snap.bookId! <= 0 ||
        !_apiService.hasConnectedClient) {
      _hasLoadedCurrentBookOnce = false;
      _loadedSessionEpoch = -1;
      _loadedGroupId = null;
      _loadedBookId = null;
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          isInitialLoading: false,
          isOfflinePreview: true,
          isNetworkDisconnected: false,
          monthStartDay: monthStart,
          periodWindow: window,
          baseCurrency: snap.baseCurrency,
          clearOverviewError: true,
          clearNormalUnconfirmedError: true,
          clearOrderSummaryError: true,
          clearRecentBillsError: true,
          clearCategoryTopError: true,
        ),
      );
      return;
    }

    final int expectedEpoch = snap.sessionEpoch;
    final int expectedRevision = snap.scopeRevision;
    final int bookId = snap.bookId!;
    final int? groupId = snap.groupId;
    final String baseCurrency = snap.baseCurrency;
    final OrthogonalRbacAuthorizer authorizer = scopeState.authorizer;
    final GroupRole? groupRole = scopeState.groupRole;
    final ServerNodeBaselineInfo baseline = _nodeBaselineProvider();
    final bool isSameLoadedBook = _hasLoadedCurrentBookOnce &&
        _loadedSessionEpoch == expectedEpoch &&
        _loadedGroupId == groupId &&
        _loadedBookId == bookId;

    if (!isSameLoadedBook) {
      // 首次进入该账本或发生跨分组/跨账本/跨会话切换：展示骨架屏并立即清空上一账本残留数据，严防跨账本串数。
      _hasLoadedCurrentBookOnce = false;
      emit(
        state.copyWith(
          isInitialLoading: true,
          isOfflinePreview: false,
          isNetworkDisconnected: false,
          monthStartDay: monthStart,
          periodWindow: window,
          baseCurrency: baseCurrency,
          overview: DashboardOverviewDto(),
          normalUnconfirmedCount: 0,
          clearOrderResolution: true,
          recentBills: const <FortuneBillDto>[],
          categoryTop: const <DashboardCategoryShareDto>[],
          dictionariesSnapshot: BookFilterDictionariesSnapshot.empty,
          clearOverviewError: true,
          clearNormalUnconfirmedError: true,
          clearOrderSummaryError: true,
          clearRecentBillsError: true,
          clearCategoryTopError: true,
        ),
      );
    } else {
      // 同一已加载账本的原位刷新（下拉刷新、右上角刷新按钮、切月或账单变更通知）：保留在屏卡片静默更新，绝不闪回骨架屏。
      emit(
        state.copyWith(
          isInitialLoading: false,
          isOfflinePreview: false,
          isNetworkDisconnected: false,
          monthStartDay: monthStart,
          periodWindow: window,
          baseCurrency: baseCurrency,
          clearOverviewError: true,
          clearNormalUnconfirmedError: true,
          clearOrderSummaryError: true,
          clearRecentBillsError: true,
          clearCategoryTopError: true,
        ),
      );
    }

    DashboardOverviewDto? nextOverview;
    String? overviewErr;

    int? nextNormalUnconfirmed;
    String? normalUnconfirmedErr;

    OrderPendingResolutionDto? nextOrderRes;
    String? orderErr;

    List<FortuneBillDto>? nextRecentBills;
    String? recentErr;

    List<DashboardCategoryShareDto>? nextCategories;
    String? categoryErr;
    BookFilterDictionariesSnapshot? nextDicts;

    await Future.wait<void>(<Future<void>>[
      if (_dictionariesLookupPort != null &&
          _dictionariesLoadedBookId != bookId)
        () async {
          try {
            nextDicts =
                await _dictionariesLookupPort.fetchBookFilterDictionaries(
              bookId: bookId,
              authorizer: authorizer,
              targetGroupRole: groupRole,
            );
            _dictionariesLoadedBookId = bookId;
          } on Object {
            // 字典树仅用于分类构成上卷下钻增强，失败时安全降级为平铺视图
          }
        }(),
      () async {
        try {
          nextOverview = await _apiService.fetchDashboardOverview(
            bookId: bookId,
            groupId: groupId,
            periodWindow: window,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          );
        } on Object catch (e) {
          overviewErr = _formatError(e);
        }
      }(),
      () async {
        try {
          nextNormalUnconfirmed =
              await _apiService.fetchNormalUnconfirmedBillCount(
            bookId: bookId,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          );
        } on Object catch (e) {
          normalUnconfirmedErr = _formatError(e);
        }
      }(),
      () async {
        try {
          nextOrderRes =
              await _apiService.fetchOrderSummaryWithBaselineFidelity(
            bookId: bookId,
            nodeBaseline: baseline,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          );
        } on Object catch (e) {
          orderErr = _formatError(e);
        }
      }(),
      () async {
        try {
          nextRecentBills = await _apiService.fetchRecentFiveBills(
            bookId: bookId,
            baseCurrency: baseCurrency,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          );
        } on Object catch (e) {
          recentErr = _formatError(e);
        }
      }(),
      () async {
        try {
          nextCategories = await _apiService.fetchPeriodCategoryExpenseTop(
            bookId: bookId,
            periodWindow: window,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          );
        } on Object catch (e) {
          categoryErr = _formatError(e);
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

    final bool allCoreFailed = overviewErr != null &&
        normalUnconfirmedErr != null &&
        orderErr != null;
    if (!allCoreFailed) {
      _hasLoadedCurrentBookOnce = true;
      _loadedSessionEpoch = expectedEpoch;
      _loadedGroupId = groupId;
      _loadedBookId = bookId;
    }

    emit(
      state.copyWith(
        isInitialLoading: false,
        isOfflinePreview: false,
        isNetworkDisconnected: allCoreFailed,
        monthStartDay: monthStart,
        periodWindow: window,
        baseCurrency: baseCurrency,
        overview: nextOverview ?? state.overview,
        overviewError: overviewErr,
        clearOverviewError: overviewErr == null,
        normalUnconfirmedCount:
            nextNormalUnconfirmed ?? state.normalUnconfirmedCount,
        normalUnconfirmedError: normalUnconfirmedErr,
        clearNormalUnconfirmedError: normalUnconfirmedErr == null,
        orderResolution: nextOrderRes ?? state.orderResolution,
        orderSummaryError: orderErr,
        clearOrderSummaryError: orderErr == null,
        recentBills: nextRecentBills ?? state.recentBills,
        recentBillsError: recentErr,
        clearRecentBillsError: recentErr == null,
        categoryTop: nextCategories ?? state.categoryTop,
        categoryTopError: categoryErr,
        clearCategoryTopError: categoryErr == null,
        dictionariesSnapshot: nextDicts ?? state.dictionariesSnapshot,
      ),
    );
  }

  /// 模块级原地重试：仅重拉 `GET /fortune/include/dashboard`，保留其余已成功卡片。
  Future<void> retryOverviewSlice() async {
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    final int? bookId = snap.bookId;
    if (bookId == null || bookId <= 0 || !_apiService.hasConnectedClient) {
      return;
    }
    final int expectedEpoch = snap.sessionEpoch;
    final int expectedRevision = snap.scopeRevision;
    final CustomBillingPeriodWindow window = state.periodWindow ??
        CustomBillingPeriodWindow.compute(
          monthStartDay: state.monthStartDay,
          serverTimezone: snap.serverTimezone,
          serverLocalDateOverride: _serverLocalDateOverrideProvider?.call(),
        );
    try {
      final DashboardOverviewDto res = await _apiService.fetchDashboardOverview(
        bookId: bookId,
        groupId: snap.groupId,
        periodWindow: window,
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
      emit(
        state.copyWith(
          overview: res,
          clearOverviewError: true,
          isNetworkDisconnected: false,
        ),
      );
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(overviewError: _formatError(e)));
      }
    }
  }

  /// 模块级原地重试：仅重拉待确认双胶囊。
  Future<void> retryPendingCapsulesSlice() async {
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    final int? bookId = snap.bookId;
    if (bookId == null || bookId <= 0 || !_apiService.hasConnectedClient) {
      return;
    }
    final int expectedEpoch = snap.sessionEpoch;
    final int expectedRevision = snap.scopeRevision;
    final ServerNodeBaselineInfo baseline = _nodeBaselineProvider();

    int? normalCount;
    String? normalErr;
    OrderPendingResolutionDto? orderRes;
    String? orderErr;

    await Future.wait<void>(<Future<void>>[
      () async {
        try {
          normalCount = await _apiService.fetchNormalUnconfirmedBillCount(
            bookId: bookId,
            authorizer: scopeState.authorizer,
            targetGroupRole: scopeState.groupRole,
          );
        } on Object catch (e) {
          normalErr = _formatError(e);
        }
      }(),
      () async {
        try {
          orderRes = await _apiService.fetchOrderSummaryWithBaselineFidelity(
            bookId: bookId,
            nodeBaseline: baseline,
            authorizer: scopeState.authorizer,
            targetGroupRole: scopeState.groupRole,
          );
        } on Object catch (e) {
          orderErr = _formatError(e);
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
        normalUnconfirmedCount: normalCount ?? state.normalUnconfirmedCount,
        normalUnconfirmedError: normalErr,
        clearNormalUnconfirmedError: normalErr == null,
        orderResolution: orderRes ?? state.orderResolution,
        orderSummaryError: orderErr,
        clearOrderSummaryError: orderErr == null,
        isNetworkDisconnected: false,
      ),
    );
  }

  /// 模块级原地重试：仅重拉近期 5 笔流水或分类支出构成。
  Future<void> retryCompanionCardsSlice() async {
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    final int? bookId = snap.bookId;
    if (bookId == null || bookId <= 0 || !_apiService.hasConnectedClient) {
      return;
    }
    final int expectedEpoch = snap.sessionEpoch;
    final int expectedRevision = snap.scopeRevision;
    final CustomBillingPeriodWindow window = state.periodWindow ??
        CustomBillingPeriodWindow.compute(
          monthStartDay: state.monthStartDay,
          serverTimezone: snap.serverTimezone,
          serverLocalDateOverride: _serverLocalDateOverrideProvider?.call(),
        );

    List<FortuneBillDto>? nextRecent;
    String? recentErr;
    List<DashboardCategoryShareDto>? nextCats;
    String? catErr;

    await Future.wait<void>(<Future<void>>[
      () async {
        try {
          nextRecent = await _apiService.fetchRecentFiveBills(
            bookId: bookId,
            baseCurrency: snap.baseCurrency,
            authorizer: scopeState.authorizer,
            targetGroupRole: scopeState.groupRole,
          );
        } on Object catch (e) {
          recentErr = _formatError(e);
        }
      }(),
      () async {
        try {
          nextCats = await _apiService.fetchPeriodCategoryExpenseTop(
            bookId: bookId,
            periodWindow: window,
            authorizer: scopeState.authorizer,
            targetGroupRole: scopeState.groupRole,
          );
        } on Object catch (e) {
          catErr = _formatError(e);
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
        recentBills: nextRecent ?? state.recentBills,
        recentBillsError: recentErr,
        clearRecentBillsError: recentErr == null,
        categoryTop: nextCats ?? state.categoryTop,
        categoryTopError: catErr,
        clearCategoryTopError: catErr == null,
      ),
    );
  }

  // ── 7 卡双通道布局自定义操作（拖拽 + 上移/下移/显隐/恢复默认按钮） ──

  void toggleLayoutEditingMode() {
    emit(state.copyWith(isEditingLayout: !state.isEditingLayout));
  }

  Future<void> reorderVisibleCardByDrag(int oldIndex, int newIndex) async {
    final DashboardLayoutConfig next =
        state.layoutConfig.reorderVisibleCards(oldIndex, newIndex);
    await _persistAndEmitLayout(next);
  }

  Future<void> moveCardUp(DashboardCardId cardId) async {
    final DashboardLayoutConfig next =
        state.layoutConfig.moveVisibleCardUp(cardId);
    await _persistAndEmitLayout(next);
  }

  Future<void> moveCardDown(DashboardCardId cardId) async {
    final DashboardLayoutConfig next =
        state.layoutConfig.moveVisibleCardDown(cardId);
    await _persistAndEmitLayout(next);
  }

  Future<void> moveCardToHiddenTray(DashboardCardId cardId) async {
    final DashboardLayoutConfig next = state.layoutConfig.hideCard(cardId);
    await _persistAndEmitLayout(next);
  }

  Future<void> restoreCardFromHiddenTray(DashboardCardId cardId) async {
    final DashboardLayoutConfig next =
        state.layoutConfig.restoreHiddenCard(cardId);
    await _persistAndEmitLayout(next);
  }

  Future<void> resetLayoutToCanonicalDefault() async {
    await _persistAndEmitLayout(DashboardCardCatalog.defaultConfig);
  }

  @override
  Future<void> resetLayoutToDefault() => resetLayoutToCanonicalDefault();

  @override
  Future<void> onMonthStartDayChanged(int nextMonthStartDay) =>
      updateBillingMonthStartDay(nextMonthStartDay);

  Future<void> _persistAndEmitLayout(DashboardLayoutConfig next) async {
    emit(state.copyWith(layoutConfig: next));
    await _preferencesStore.writeLayoutConfig(next);
  }

  // ── 跨特性跳转与弹窗联动（通过 L3 协调器，严守 L2 零横向依赖） ──

  /// 点击右胶囊「报销/借贷待确认」：经 `L3 BillStreamCoordinationCubit` 穿透报销与借贷单据工作台。
  void penetrateToFinanceOrdersWorkbench() {
    final int bookId = _activeScopeCubit.state.snapshot.bookId ?? 1;
    _coordinationCubit?.requestNavigateToFinanceOrders(
      bookId: bookId,
      sourceLabel: '报销/借贷待确认',
    );
  }

  /// 点击总览核对异常告警条：一键穿透至单据核对工作台。
  void openOrderReconciliationWorkbench() {
    final int bookId = _activeScopeCubit.state.snapshot.bookId ?? 1;
    _coordinationCubit?.requestNavigateToFinanceOrders(
      bookId: bookId,
      openReconciliationWorkbench: true,
      sourceLabel: '总览账务核对提醒',
    );
  }

  /// 点击左胶囊「待确认账单」：携带 `{confirm: false}` 筛选意图穿透主流水列表。
  void penetrateToUnconfirmedNormalBills() {
    final int bookId = _activeScopeCubit.state.snapshot.bookId ?? 1;
    _coordinationCubit?.requestNavigateToBillStream(
      bookId: bookId,
      presetFilter: BillStreamFilterQuery(confirm: false),
      sourceLabel: '日常账单待确认',
    );
  }

  /// 点击近期流水行：携带 `focusBillId` 焦点意图穿透主流水列表并高亮定位。
  void penetrateToRecentBill(FortuneBillDto bill) {
    final int bookId = _activeScopeCubit.state.snapshot.bookId ?? bill.bookId;
    _coordinationCubit?.requestNavigateToBillStream(
      bookId: bookId,
      presetFilter: BillStreamFilterQuery.initial,
      focusBillId: bill.billId,
      sourceLabel: '近期入账流水',
    );
  }

  /// 点击快筛最低金额阈值跳转：携带 `{amountMin}` 穿透主流水列表。
  void penetrateWithMinAmountFilter(DecimalMoney minAmount) {
    final int bookId = _activeScopeCubit.state.snapshot.bookId ?? 1;
    _coordinationCubit?.requestNavigateToBillStream(
      bookId: bookId,
      presetFilter: BillStreamFilterQuery(amountMin: minAmount),
      sourceLabel: '最低金额快筛',
    );
  }

  /// 点击总览支出分类构成末级行：携带当前账期与分类 ID 列表穿透至主流水。
  void penetrateCategory({
    required String label,
    List<int> categoryIds = const <int>[],
  }) {
    final int? bookId = _activeScopeCubit.state.snapshot.bookId;
    if (bookId == null || bookId <= 0) {
      return;
    }
    TelemetryCounterAccumulator.record(TelemetryEventKeys.featureReportDrilldown);
    final CustomBillingPeriodWindow? win = state.periodWindow;
    _coordinationCubit?.requestNavigateToBillStream(
      bookId: bookId,
      presetFilter: BillStreamFilterQuery(
        tradeTimeStartTime: win?.startDate ?? '',
        tradeTimeEndTime: win?.endDate ?? '',
        billTypes: const <int>[1],
        categoryIds: categoryIds,
        title: categoryIds.isEmpty ? label : '',
      ),
      sourceLabel: '总览分类穿透 · $label',
    );
  }

  /// 唤起 `#16 include_policy` 服务端统计口径说明生产弹窗。
  Future<void> openIncludePolicyModal() async {
    final BusinessModalHostCubit? modalHost = _modalHostCubit;
    if (modalHost == null) {
      return;
    }
    if (!_apiService.hasConnectedClient) {
      modalHost.openModal(
        BusinessModalKind.includePolicy,
        payload: const IncludePolicyModalPayload(
          initialSnapshot: IncludePolicySnapshotDto.defaultContract,
        ),
      );
      return;
    }
    modalHost.openModal(
      BusinessModalKind.includePolicy,
      payload: const IncludePolicyModalPayload(
        initialSnapshot: IncludePolicySnapshotDto.defaultContract,
        initialLoading: true,
      ),
    );
    try {
      final IncludePolicySnapshotDto fresh =
          await _apiService.fetchIncludePolicySnapshot();
      if (modalHost.state.activeRequest?.kind !=
          BusinessModalKind.includePolicy) {
        return;
      }
      modalHost.openModal(
        BusinessModalKind.includePolicy,
        payload: IncludePolicyModalPayload(initialSnapshot: fresh),
      );
    } on Object {
      if (modalHost.state.activeRequest?.kind !=
          BusinessModalKind.includePolicy) {
        return;
      }
      modalHost.openModal(
        BusinessModalKind.includePolicy,
        payload: IncludePolicyModalPayload(
          initialSnapshot: IncludePolicySnapshotDto.defaultContract,
          onLoadPolicySnapshot: _apiService.fetchIncludePolicySnapshot,
        ),
      );
    }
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
    await _coordSubscription?.cancel();
    await super.close();
  }
}

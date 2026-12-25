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
  })  : overview = overview ?? DashboardOverviewDto(),
        recentBills = List<FortuneBillDto>.unmodifiable(recentBills),
        categoryTop = List<DashboardCategoryShareDto>.unmodifiable(categoryTop),
        layoutConfig = layoutConfig ?? DashboardCardCatalog.defaultConfig;

  final bool isInitialLoading;
  final bool isOfflinePreview;
  final bool isNetworkDisconnected;
  final int monthStartDay;
  final CustomBillingPeriodWindow? periodWindow;

  final DashboardOverviewDto overview;
  final String? overviewError;

  /// 左胶囊「普通待确认 (不含单)」唯一真值（绑定 `bill/getPage(confirm=false,recycleBin=false).total`）。
  final int normalUnconfirmedCount;
  final String? normalUnconfirmedError;

  /// 右胶囊「就绪单内待确认」双基线分级保真结果。
  final OrderPendingResolutionDto? orderResolution;
  final String? orderSummaryError;

  final List<FortuneBillDto> recentBills;
  final String? recentBillsError;

  final List<DashboardCategoryShareDto> categoryTop;
  final String? categoryTopError;

  final DashboardLayoutConfig layoutConfig;
  final bool isEditingLayout;
  final String baseCurrency;

  int get readyOrderPendingCount => orderResolution?.displayPendingCount ?? 0;

  bool get supportsMutuallyExclusiveDeduplicatedTotal =>
      normalUnconfirmedError == null &&
      orderSummaryError == null &&
      (orderResolution?.supportsExactMutuallyExclusiveSum ?? true);

  /// 严格互斥去重合计（普通待确认不含单 + 就绪单内待确认，绝不混入 `DashboardVo.unconfirmedCount`）。
  int get mutuallyExclusivePendingTotal =>
      normalUnconfirmedCount + readyOrderPendingCount;

  DashboardState copyWith({
    bool? isInitialLoading,
    bool? isOfflinePreview,
    bool? isNetworkDisconnected,
    int? monthStartDay,
    CustomBillingPeriodWindow? periodWindow,
    DashboardOverviewDto? overview,
    String? overviewError,
    bool clearOverviewError = false,
    int? normalUnconfirmedCount,
    String? normalUnconfirmedError,
    bool clearNormalUnconfirmedError = false,
    OrderPendingResolutionDto? orderResolution,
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
  }) {
    return DashboardState(
      isInitialLoading: isInitialLoading ?? this.isInitialLoading,
      isOfflinePreview: isOfflinePreview ?? this.isOfflinePreview,
      isNetworkDisconnected:
          isNetworkDisconnected ?? this.isNetworkDisconnected,
      monthStartDay: monthStartDay ?? this.monthStartDay,
      periodWindow: periodWindow ?? this.periodWindow,
      overview: overview ?? this.overview,
      overviewError:
          clearOverviewError ? null : (overviewError ?? this.overviewError),
      normalUnconfirmedCount:
          normalUnconfirmedCount ?? this.normalUnconfirmedCount,
      normalUnconfirmedError: clearNormalUnconfirmedError
          ? null
          : (normalUnconfirmedError ?? this.normalUnconfirmedError),
      orderResolution: orderResolution ?? this.orderResolution,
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
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isInitialLoading,
        isOfflinePreview,
        isNetworkDisconnected,
        monthStartDay,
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
      ];
}

/// `L2` 总览工作台状态机（并行三接口互斥聚合 + 局部模块重试 + 7 卡布局持久化 + 作用域防串数）。
class DashboardCubit extends Cubit<DashboardState>
    implements CardLayoutPreferencesResetPort, MonthStartDaySyncPort {
  DashboardCubit({
    required DashboardApiService apiService,
    required ActiveScopeCubit activeScopeCubit,
    DashboardPreferencesStore? preferencesStore,
    BillStreamCoordinationCubit? coordinationCubit,
    BusinessModalHostCubit? modalHostCubit,
    ServerNodeBaselineInfo Function()? nodeBaselineProvider,
    (int year, int month, int day) Function()? serverLocalDateOverrideProvider,
    bool autoLoadOnInit = true,
  })  : _apiService = apiService,
        _activeScopeCubit = activeScopeCubit,
        _preferencesStore = preferencesStore ?? DashboardPreferencesStore(),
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
  final BillStreamCoordinationCubit? _coordinationCubit;
  final BusinessModalHostCubit? _modalHostCubit;
  final ServerNodeBaselineInfo Function() _nodeBaselineProvider;
  final (int year, int month, int day) Function()?
      _serverLocalDateOverrideProvider;

  StreamSubscription<ActiveScopeState>? _scopeSubscription;
  StreamSubscription<BillStreamCoordinationState>? _coordSubscription;
  int _lastObservedScopeRevision = -1;
  int _lastObservedBookMutationCounter = 0;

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
    final CustomBillingPeriodWindow window = CustomBillingPeriodWindow.compute(
      monthStartDay: monthStart,
      serverTimezone: snap.serverTimezone,
      serverLocalDateOverride: _serverLocalDateOverrideProvider?.call(),
    );

    // 未登录 / 未选定账本 / 无连接客户端（如离线壳级预览测试）：优雅进入零报错离线就绪态
    if (!snap.hasAuthenticatedSession ||
        snap.bookId == null ||
        snap.bookId! <= 0 ||
        !_apiService.hasConnectedClient) {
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

    emit(
      state.copyWith(
        isInitialLoading: true,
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

    await Future.wait<void>(<Future<void>>[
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

    // 切账本防串数硬门禁：若请求途中作用域已切换，100% 丢弃旧账本晚到响应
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

  /// 模块级原地重试：仅重拉普通待确认与单据待确认双胶囊。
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

  /// 点击右胶囊「就绪单内待确认」：经 `L3 BillStreamCoordinationCubit` 穿透报销与借贷单据工作台（零 `L2 <-> L2` 横向导入）。
  void penetrateToFinanceOrdersWorkbench() {
    final int bookId = _activeScopeCubit.state.snapshot.bookId ?? 1;
    _coordinationCubit?.requestNavigateToFinanceOrders(
      bookId: bookId,
      sourceLabel: '就绪单内待确认',
    );
  }

  /// 点击总览核对异常告警条：一键穿透至单据 18 类异常码核对工作台（零 `L2 <-> L2` 横向导入）。
  void openOrderReconciliationWorkbench() {
    final int bookId = _activeScopeCubit.state.snapshot.bookId ?? 1;
    _coordinationCubit?.requestNavigateToFinanceOrders(
      bookId: bookId,
      openReconciliationWorkbench: true,
      sourceLabel: '总览账务核对提醒',
    );
  }

  /// 点击左胶囊「普通待确认 (不含单)」：携带 `{confirm: false}` 筛选意图穿透主流水列表。
  void penetrateToUnconfirmedNormalBills() {
    final int bookId = _activeScopeCubit.state.snapshot.bookId ?? 1;
    _coordinationCubit?.requestNavigateToBillStream(
      bookId: bookId,
      presetFilter: BillStreamFilterQuery(confirm: false),
      sourceLabel: '普通待确认 (不含单)',
    );
  }

  /// 点击近期流水行：携带 `#billId` 焦点意图穿透主流水列表并高亮定位。
  void penetrateToRecentBill(FortuneBillDto bill) {
    final int bookId = _activeScopeCubit.state.snapshot.bookId ?? bill.bookId;
    _coordinationCubit?.requestNavigateToBillStream(
      bookId: bookId,
      presetFilter: BillStreamFilterQuery.initial,
      focusBillId: bill.billId,
      sourceLabel: '近期入账流水 #${bill.billId}',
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

  /// 唤起 `#16 include_policy` 服务端统计口径说明生产弹窗（Cubit 层先行拉取，杜绝 Widget.initState 陷入 FakeAsync 阻塞）。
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
      _ => error.toString(),
    };
  }

  @override
  Future<void> close() async {
    await _scopeSubscription?.cancel();
    await _coordSubscription?.cancel();
    await super.close();
  }
}

import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/app/modals/business_modal_dispatcher.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
import 'package:fortuneboot/app/shell/stable_editor_host.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/auth_onboarding/auth_onboarding.dart';
import 'package:fortuneboot/features/bills/bills.dart';
import 'package:fortuneboot/features/currencies/currencies.dart';
import 'package:fortuneboot/features/dashboard/dashboard.dart';
import 'package:fortuneboot/features/dictionaries/dictionaries.dart';
import 'package:fortuneboot/features/finance_orders/finance_orders.dart';
import 'package:fortuneboot/features/goods_keeper/goods_keeper.dart';
import 'package:fortuneboot/features/groups_books/groups_books.dart';
import 'package:fortuneboot/features/quick_add/quick_add.dart';
import 'package:fortuneboot/features/recurring_bills/recurring_bills.dart';
import 'package:fortuneboot/features/settings_diagnostics/settings_diagnostics.dart';
import 'package:fortuneboot/features/stats_insights/stats_insights.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 主舞台内嵌二级子视图枚举（Views 2.1~2.3 分组账本治理、Views 3.1~3.4 四类字典与回收站治理、View 4.1 资金账户、View 5.3 全球汇率中心、View 6.3 审计日志与诊断中心）。
enum ShellSecondarySubView {
  none,
  userProfileCenter,
  globalPreferencesCenter,
  groupsBooksGovernance,
  dictionariesGovernance,
  accountsCenter,
  financeOrdersCenter,
  goodsKeeperCenter,
  recurringBillsCenter,
  currenciesCenter,
  billImportExportCenter,
  diagnosticsAuditCenter,
}

/// 五姿态六档自适应应用外壳（`AdaptivePostureShell` · 对齐《卷 A-02 §2.1》与《卷 C-01 §5 UML 图 4》）。
///
/// 【工程约束 / 防误报】
/// 采用**单顶层扁平 `Stack` 固定槽位架构**：
/// - `Slot 0`：主舞台背景与姿态专属导航（底部四槽 + 52pt 拇指球 / 左翼四槽 / 72pt 紧凑图标轨 / 214pt 账本树边栏 / 半折上半屏摘要）；
/// - `Slot 1`：物理折痕禁区视觉分隔层（仅在双折痕姿态渲染，零交互控件，确保 `24pt` 折痕禁区 `0px` 跨越）；
/// - `Slot 2`：抽屉遮罩层（仅在手机底部抽屉或平板双栏 `336pt` Slide-Over 打开时激活点击收起）；
/// - `Slot 3`：**唯一固定 `Positioned -> Offstage -> IgnorePointer -> StableEditorHost(GlobalKey)` 编辑槽位**！
///   在全部 6 组布局 Profile 间连续动态切换时，仅调整 `Positioned` 几何矩形，底层 `EditableTextState` 重建次数恒为 `0`！
/// - `Slot 4`：折痕安全自适应业务弹窗层（`HigAdaptiveModal` & 16 类 `BusinessModalDispatcher`）；
/// - `Slot 5`：受控全币种脱敏 Toast 层（`MaskedToastOverlay`）。
class AdaptivePostureShell extends StatefulWidget {
  const AdaptivePostureShell({
    super.key,
    this.editorRegistry,
    this.toastController,
    this.userProfileCubit,
    this.appPreferencesCubit,
    this.dashboardCubit,
    this.billsStreamCubit,
    this.quickAddCubit,
    this.groupsBooksCubit,
    this.accountsCubit,
    this.financeOrdersCubit,
    this.goodsKeeperCubit,
    this.recurringBillsCubit,
    this.dictionariesCubit,
    this.currenciesCubit,
    this.billImportExportCubit,
    this.statsInsightsCubit,
    this.diagnosticsLogsCubit,
    this.defaultPasswordChangePayload,
    this.onOpenHandshakeDetailModal,
    this.onSafeLogout,
    this.initialNavIndex = 0,
    this.initialEditorOpen = false,
    this.initialModalOpen = false,
    this.onNavigateIndex,
  });

  final EditorControllerRegistry? editorRegistry;
  final MaskedToastController? toastController;
  final UserProfileCubit? userProfileCubit;
  final AppPreferencesCubit? appPreferencesCubit;
  final DashboardCubit? dashboardCubit;
  final BillsStreamCubit? billsStreamCubit;
  final QuickAddCubit? quickAddCubit;
  final GroupsBooksCubit? groupsBooksCubit;
  final AccountsCubit? accountsCubit;
  final FinanceOrdersCubit? financeOrdersCubit;
  final GoodsKeeperCubit? goodsKeeperCubit;
  final RecurringBillsCubit? recurringBillsCubit;
  final DictionariesCubit? dictionariesCubit;
  final CurrenciesCubit? currenciesCubit;
  final BillImportExportCubit? billImportExportCubit;
  final StatsInsightsCubit? statsInsightsCubit;
  final DiagnosticsLogsCubit? diagnosticsLogsCubit;
  final PasswordChangeModalPayload? defaultPasswordChangePayload;
  final VoidCallback? onOpenHandshakeDetailModal;
  final VoidCallback? onSafeLogout;
  final int initialNavIndex;
  final bool initialEditorOpen;
  final bool initialModalOpen;
  final ValueChanged<int>? onNavigateIndex;

  @override
  State<AdaptivePostureShell> createState() => AdaptivePostureShellState();
}

class AdaptivePostureShellState extends State<AdaptivePostureShell> {
  static final DecimalMoney _demoNetWorth = DecimalMoney.parse('128450.60');
  static final DecimalMoney _demoPeriodInflow = DecimalMoney.parse('32000.00');
  static final DecimalMoney _demoPeriodOutflow = DecimalMoney.parse('-8640.25');
  static final Decimal _demoSavingsPercent = Decimal.parse('73.00');
  static final Decimal _demoForwardUsd = Decimal.parse('7.2345');
  static final Decimal _demoReverseUsd = Decimal.parse('0.1382');

  late final EditorControllerRegistry _internalRegistry;
  late final MaskedToastController _internalToastCtrl;
  late final TextEditingController _demoThresholdFilterCtrl;
  late final BalanceAdjustInputGuard _demoAdjustGuard;

  BillStreamCoordinationCubit? _ownedCoordinationCubit;
  DashboardCubit? _ownedDashboardCubit;
  BillsStreamCubit? _ownedBillsStreamCubit;
  QuickAddCubit? _ownedQuickAddCubit;
  GroupsBooksCubit? _ownedGroupsBooksCubit;
  AccountsCubit? _ownedAccountsCubit;
  FinanceOrdersCubit? _ownedFinanceOrdersCubit;
  GoodsKeeperCubit? _ownedGoodsKeeperCubit;
  RecurringBillsCubit? _ownedRecurringBillsCubit;
  DictionariesCubit? _ownedDictionariesCubit;
  CurrenciesCubit? _ownedCurrenciesCubit;
  BillImportExportCubit? _ownedBillImportExportCubit;
  StatsInsightsCubit? _ownedStatsInsightsCubit;
  DiagnosticsLogsCubit? _ownedDiagnosticsCubit;
  UserProfileCubit? _ownedUserProfileCubit;
  AppPreferencesCubit? _ownedAppPreferencesCubit;

  late int _selectedNavIndex;
  late bool _isModalEditorOpen;
  late bool _isAdaptiveDialogOpen;
  final bool _isSheetExpanded93 = false;
  ShellSecondarySubView _activeSubView = ShellSecondarySubView.none;
  int _assetsTabSegmentIndex = 0;

  EditorControllerRegistry get controllers =>
      widget.editorRegistry ?? _internalRegistry;

  MaskedToastController get toastController =>
      widget.toastController ?? _internalToastCtrl;

  BalanceAdjustInputGuard get demoAdjustGuard => _demoAdjustGuard;

  ShellSecondarySubView get activeSubView => _activeSubView;

  BusinessModalHostCubit? _tryReadModalHost(BuildContext context) {
    try {
      return context.read<BusinessModalHostCubit>();
    } on Object {
      return null;
    }
  }

  BillStreamCoordinationCubit _resolveCoordinationCubit(BuildContext context) {
    try {
      return context.read<BillStreamCoordinationCubit>();
    } on Object {
      return _ownedCoordinationCubit ??= BillStreamCoordinationCubit();
    }
  }

  ReceiptOwnerCubit? _tryReadReceiptOwner(BuildContext context) {
    try {
      return context.read<ReceiptOwnerCubit>();
    } on Object {
      return null;
    }
  }

  DashboardCubit _resolveDashboardCubit(BuildContext context) {
    if (widget.dashboardCubit != null) {
      return widget.dashboardCubit!;
    }
    try {
      return context.read<DashboardCubit>();
    } on Object {
      return _ownedDashboardCubit ??= DashboardCubit(
        apiService: DashboardApiService(apiClientProvider: () => null),
        activeScopeCubit: context.read<ActiveScopeCubit>(),
        coordinationCubit: _resolveCoordinationCubit(context),
        modalHostCubit: _tryReadModalHost(context),
      );
    }
  }

  BillsStreamCubit _resolveBillsStreamCubit(BuildContext context) {
    if (widget.billsStreamCubit != null) {
      return widget.billsStreamCubit!;
    }
    try {
      return context.read<BillsStreamCubit>();
    } on Object {
      return _ownedBillsStreamCubit ??= BillsStreamCubit(
        apiService: BillsApiService(apiClientProvider: () => null),
        activeScopeCubit: context.read<ActiveScopeCubit>(),
        dictionariesLookupPort:
            DictionariesApiService(apiClientProvider: () => null),
        accountsLookupPort: AccountsApiService(apiClientProvider: () => null),
        receiptOwnerCubit: _tryReadReceiptOwner(context),
        coordinationCubit: _resolveCoordinationCubit(context),
        modalHostCubit: _tryReadModalHost(context),
      );
    }
  }

  QuickAddCubit _resolveQuickAddCubit(BuildContext context) {
    if (widget.quickAddCubit != null) {
      return widget.quickAddCubit!;
    }
    try {
      return context.read<QuickAddCubit>();
    } on Object {
      return _ownedQuickAddCubit ??= QuickAddCubit(
        apiService: QuickAddApiService(apiClientProvider: () => null),
        activeScopeCubit: context.read<ActiveScopeCubit>(),
        dictionariesLookupPort:
            DictionariesApiService(apiClientProvider: () => null),
        accountsLookupPort: AccountsApiService(apiClientProvider: () => null),
        fxRateLookupPort: CurrenciesApiService(apiClientProvider: () => null),
        receiptOwnerCubit: _tryReadReceiptOwner(context),
        coordinationCubit: _resolveCoordinationCubit(context),
        toastController: toastController,
      );
    }
  }

  GroupsBooksCubit _resolveGroupsBooksCubit(BuildContext context) {
    if (widget.groupsBooksCubit != null) {
      return widget.groupsBooksCubit!;
    }
    try {
      return context.read<GroupsBooksCubit>();
    } on Object {
      final AccountsApiService fallbackAccountsSvc =
          AccountsApiService(apiClientProvider: () => null);
      return _ownedGroupsBooksCubit ??= GroupsBooksCubit(
        apiService: GroupsBooksApiService(apiClientProvider: () => null),
        activeScopeCubit: context.read<ActiveScopeCubit>(),
        accountsLookupPort: fallbackAccountsSvc,
        modalHostCubit: _tryReadModalHost(context),
      );
    }
  }

  AccountsCubit _resolveAccountsCubit(BuildContext context) {
    if (widget.accountsCubit != null) {
      return widget.accountsCubit!;
    }
    try {
      return context.read<AccountsCubit>();
    } on Object {
      return _ownedAccountsCubit ??= AccountsCubit(
        apiService: AccountsApiService(apiClientProvider: () => null),
        activeScopeCubit: context.read<ActiveScopeCubit>(),
        modalHostCubit: _tryReadModalHost(context),
      );
    }
  }

  FinanceOrdersCubit _resolveFinanceOrdersCubit(BuildContext context) {
    if (widget.financeOrdersCubit != null) {
      return widget.financeOrdersCubit!;
    }
    try {
      return context.read<FinanceOrdersCubit>();
    } on Object {
      return _ownedFinanceOrdersCubit ??= FinanceOrdersCubit(
        apiService: FinanceOrdersApiService(apiClientProvider: () => null),
        activeScopeCubit: context.read<ActiveScopeCubit>(),
        coordinationCubit: _resolveCoordinationCubit(context),
        modalHostCubit: _tryReadModalHost(context),
        toastController: toastController,
      );
    }
  }

  GoodsKeeperCubit _resolveGoodsKeeperCubit(BuildContext context) {
    if (widget.goodsKeeperCubit != null) {
      return widget.goodsKeeperCubit!;
    }
    try {
      return context.read<GoodsKeeperCubit>();
    } on Object {
      return _ownedGoodsKeeperCubit ??= GoodsKeeperCubit(
        apiService: GoodsKeeperApiService(apiClientProvider: () => null),
        activeScopeCubit: context.read<ActiveScopeCubit>(),
        dictionariesLookupPort:
            DictionariesApiService(apiClientProvider: () => null),
        modalHostCubit: _tryReadModalHost(context),
        toastController: toastController,
      );
    }
  }

  RecurringBillsCubit _resolveRecurringBillsCubit(BuildContext context) {
    if (widget.recurringBillsCubit != null) {
      return widget.recurringBillsCubit!;
    }
    try {
      return context.read<RecurringBillsCubit>();
    } on Object {
      return _ownedRecurringBillsCubit ??= RecurringBillsCubit(
        apiService: RecurringBillsApiService(apiClientProvider: () => null),
        activeScopeCubit: context.read<ActiveScopeCubit>(),
        dictionariesLookupPort:
            DictionariesApiService(apiClientProvider: () => null),
        accountsLookupPort: AccountsApiService(apiClientProvider: () => null),
        coordinationCubit: _resolveCoordinationCubit(context),
        toastController: toastController,
      );
    }
  }

  DictionariesCubit _resolveDictionariesCubit(BuildContext context) {
    if (widget.dictionariesCubit != null) {
      return widget.dictionariesCubit!;
    }
    try {
      return context.read<DictionariesCubit>();
    } on Object {
      return _ownedDictionariesCubit ??= DictionariesCubit(
        apiService: DictionariesApiService(apiClientProvider: () => null),
        activeScopeCubit: context.read<ActiveScopeCubit>(),
        modalHostCubit: _tryReadModalHost(context),
      );
    }
  }

  CurrenciesCubit _resolveCurrenciesCubit(BuildContext context) {
    if (widget.currenciesCubit != null) {
      return widget.currenciesCubit!;
    }
    return _ownedCurrenciesCubit ??= CurrenciesCubit(
      apiService: CurrenciesApiService(apiClientProvider: () => null),
      activeScopeCubit: context.read<ActiveScopeCubit>(),
    );
  }

  BillImportExportCubit _resolveBillImportExportCubit(BuildContext context) {
    if (widget.billImportExportCubit != null) {
      return widget.billImportExportCubit!;
    }
    try {
      return context.read<BillImportExportCubit>();
    } on Object {
      return _ownedBillImportExportCubit ??= BillImportExportCubit(
        apiService: BillImportExportApiService(apiClientProvider: () => null),
        activeScopeCubit: context.read<ActiveScopeCubit>(),
        importedBillsResolutionService: ImportedBillsResolutionService(
          apiClientProvider: () => null,
        ),
        modalHostCubit: _tryReadModalHost(context),
        coordinationCubit: _resolveCoordinationCubit(context),
      );
    }
  }

  StatsInsightsCubit _resolveStatsInsightsCubit(BuildContext context) {
    if (widget.statsInsightsCubit != null) {
      return widget.statsInsightsCubit!;
    }
    try {
      return context.read<StatsInsightsCubit>();
    } on Object {
      return _ownedStatsInsightsCubit ??= StatsInsightsCubit(
        apiService: StatsInsightsApiService(apiClientProvider: () => null),
        activeScopeCubit: context.read<ActiveScopeCubit>(),
        modalsApiService:
            StatsInsightsModalsApiService(apiClientProvider: () => null),
        orderSummaryLookupPort:
            FinanceOrdersApiService(apiClientProvider: () => null),
        accountsLookupPort: AccountsApiService(apiClientProvider: () => null),
        dictionariesLookupPort:
            DictionariesApiService(apiClientProvider: () => null),
        coordinationCubit: _resolveCoordinationCubit(context),
        modalHostCubit: _tryReadModalHost(context),
        toastController: toastController,
      );
    }
  }

  DiagnosticsLogsCubit _resolveDiagnosticsCubit(BuildContext context) {
    if (widget.diagnosticsLogsCubit != null) {
      return widget.diagnosticsLogsCubit!;
    }
    try {
      return context.read<DiagnosticsLogsCubit>();
    } on Object {
      return _ownedDiagnosticsCubit ??= DiagnosticsLogsCubit(
        apiService: AuditLogsApiService(apiClientProvider: () => null),
        activeScopeCubit: context.read<ActiveScopeCubit>(),
        ringLogger: SanitizedRingLogger(),
        modalHostCubit: _tryReadModalHost(context),
      );
    }
  }

  UserProfileCubit _resolveUserProfileCubit(BuildContext context) {
    if (widget.userProfileCubit != null) {
      return widget.userProfileCubit!;
    }
    try {
      return context.read<UserProfileCubit>();
    } on Object {
      final InMemorySecureVault fallbackVault = InMemorySecureVault();
      final ActiveScopeCubit scope = context.read<ActiveScopeCubit>();
      final SysProfileApiService fallbackSvc = SysProfileApiService(
        apiClientProvider: () => null,
        activeSessionVault: ActiveSessionVault(secureVault: fallbackVault),
        outboxStore: ServerRevocationOutboxStore(
          secureVault: fallbackVault,
          tlsClientFactory: TofuTlsHttpClientFactory(
            pinStore: TrustedCertFingerprintStore(secureVault: fallbackVault),
          ),
          clockTracker: TrustedServerClockTracker(
            monotonicMillisProvider: () => 0,
          ),
        ),
        activeScopeCubit: scope,
      );
      return _ownedUserProfileCubit ??= UserProfileCubit(
        profilePort: fallbackSvc,
        activeScopeCubit: scope,
        groupsPrecheckPort:
            GroupsBooksApiService(apiClientProvider: () => null),
        modalHostCubit: _tryReadModalHost(context),
        toastController: toastController,
      );
    }
  }

  AppPreferencesCubit _resolveAppPreferencesCubit(BuildContext context) {
    if (widget.appPreferencesCubit != null) {
      return widget.appPreferencesCubit!;
    }
    try {
      return context.read<AppPreferencesCubit>();
    } on Object {
      final DashboardCubit dash = _resolveDashboardCubit(context);
      final StatsInsightsCubit stats = _resolveStatsInsightsCubit(context);
      return _ownedAppPreferencesCubit ??= AppPreferencesCubit(
        amountMaskCubit: context.read<AmountMaskCubit>(),
        dashboardLayoutResetPort: dash,
        statsLayoutResetPort: stats,
        monthStartDaySyncListeners: <MonthStartDaySyncPort>[dash, stats],
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _internalRegistry = widget.editorRegistry ?? EditorControllerRegistry();
    _internalToastCtrl = widget.toastController ?? MaskedToastController();
    _demoThresholdFilterCtrl = TextEditingController(text: '500.00');
    _demoAdjustGuard = BalanceAdjustInputGuard()
      ..openForAccount(
        accountType: 1,
        accountId: 101,
        currentBookBalance: DecimalMoney.parse('3200.00'),
      );
    _selectedNavIndex = widget.initialNavIndex;
    _isModalEditorOpen = widget.initialEditorOpen;
    _isAdaptiveDialogOpen = widget.initialModalOpen;
  }

  @override
  void dispose() {
    if (widget.editorRegistry == null) {
      _internalRegistry.dispose();
    }
    if (widget.toastController == null) {
      _internalToastCtrl.dispose();
    }
    _ownedQuickAddCubit?.close();
    _ownedBillsStreamCubit?.close();
    _ownedDashboardCubit?.close();
    _ownedCoordinationCubit?.close();
    _ownedGroupsBooksCubit?.close();
    _ownedRecurringBillsCubit?.close();
    _ownedGoodsKeeperCubit?.close();
    _ownedFinanceOrdersCubit?.close();
    _ownedAccountsCubit?.close();
    _ownedDictionariesCubit?.close();
    _ownedCurrenciesCubit?.close();
    _ownedBillImportExportCubit?.close();
    _ownedStatsInsightsCubit?.close();
    _ownedDiagnosticsCubit?.close();
    _ownedUserProfileCubit?.close();
    _ownedAppPreferencesCubit?.close();
    _demoThresholdFilterCtrl.dispose();
    _demoAdjustGuard.dispose();
    super.dispose();
  }

  void openEditorSheet() {
    if (!_isModalEditorOpen) {
      setState(() => _isModalEditorOpen = true);
    }
  }

  void closeEditorSheet() {
    if (mounted) {
      _resolveQuickAddCubit(context).onEditorHostCollapsed();
    }
    if (_isModalEditorOpen) {
      setState(() => _isModalEditorOpen = false);
    }
  }

  void openAdaptiveModal() {
    if (!_isAdaptiveDialogOpen) {
      setState(() => _isAdaptiveDialogOpen = true);
    }
  }

  void closeAdaptiveModal() {
    if (_isAdaptiveDialogOpen) {
      setState(() => _isAdaptiveDialogOpen = false);
    }
  }

  void openBillImportExportCenter(BuildContext context) {
    final BillsStreamCubit billsCubit = _resolveBillsStreamCubit(context);
    final BillImportExportCubit ieCubit = _resolveBillImportExportCubit(context);
    ieCubit.syncExportFilter(billsCubit.state.filter);
    setState(() {
      _activeSubView = ShellSecondarySubView.billImportExportCenter;
    });
  }

  void showSecondarySubView(ShellSecondarySubView target) {
    setState(() {
      _activeSubView = _activeSubView == target
          ? ShellSecondarySubView.none
          : target;
    });
  }

  void openBusinessModal(
    BuildContext context,
    BusinessModalKind kind, {
    Object? payload,
  }) {
    context.read<BusinessModalHostCubit>().openModal(kind, payload: payload);
  }

  void _selectNav(int index) {
    setState(() {
      _selectedNavIndex = index;
      _activeSubView = ShellSecondarySubView.none;
    });
    widget.onNavigateIndex?.call(index);
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData mq = MediaQuery.of(context);
    final PostureMetrics posture = PostureMetrics.fromMediaQuery(mq);
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final AppLocalizations l10n = AppLocalizations.of(context);

    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    final bool editorVisible =
        posture.isEditorAlwaysResident || _isModalEditorOpen;
    final bool showEditorScrim =
        !posture.isEditorAlwaysResident && _isModalEditorOpen;

    final Rect editorRect = _computeEditorSlotRect(
      posture: posture,
      expandedScale: expandedScale,
    );

    final QuickAddCubit activeQuickAddCubit = _resolveQuickAddCubit(context);
    final BillStreamCoordinationCubit activeCoordCubit =
        _resolveCoordinationCubit(context);

    return BlocListener<BillStreamCoordinationCubit,
        BillStreamCoordinationState>(
      bloc: activeCoordCubit,
      listenWhen: (
        BillStreamCoordinationState prev,
        BillStreamCoordinationState curr,
      ) =>
          (curr.pendingNavigationIntent != null &&
              prev.pendingNavigationIntent?.intentNonce !=
                  curr.pendingNavigationIntent?.intentNonce) ||
          (curr.pendingFinanceOrdersIntent != null &&
              prev.pendingFinanceOrdersIntent?.intentNonce !=
                  curr.pendingFinanceOrdersIntent?.intentNonce) ||
          (curr.pendingQuickAddIntent != null &&
              prev.pendingQuickAddIntent?.intentNonce !=
                  curr.pendingQuickAddIntent?.intentNonce),
      listener: (BuildContext context, BillStreamCoordinationState coord) async {
        if (coord.pendingNavigationIntent != null) {
          if (_selectedNavIndex != 1 ||
              _activeSubView != ShellSecondarySubView.none) {
            _selectNav(1);
          }
        }
        if (coord.pendingFinanceOrdersIntent != null) {
          if (coord.pendingFinanceOrdersIntent!.collapseModalEditor &&
              _isModalEditorOpen) {
            closeEditorSheet();
          }
          // 确保 FinanceOrdersCubit 已初始化监听并切换到报销与借贷单据工作台
          _resolveFinanceOrdersCubit(context);
          if (_activeSubView != ShellSecondarySubView.financeOrdersCenter) {
            setState(() {
              _activeSubView = ShellSecondarySubView.financeOrdersCenter;
            });
          }
        }
        final QuickAddLaunchIntent? launchIntent = coord.pendingQuickAddIntent;
        if (launchIntent != null) {
          activeCoordCubit.consumeQuickAddIntent(launchIntent.intentNonce);
          final bool allowed =
              await activeQuickAddCubit.handleLaunchIntent(launchIntent);
          if (allowed && mounted) {
            openEditorSheet();
          }
        }
      },
      child: Scaffold(
        backgroundColor: surfaces.groupedCanvas,
        body: SizedBox.expand(
        child: Stack(
          key: const ValueKey<String>('adaptive_posture_root_stack'),
          fit: StackFit.expand,
          children: <Widget>[
            // Slot 0: 姿态自适应主舞台与导航区
            Positioned.fill(
              child: _buildPostureStageAndNavigation(
                context: context,
                posture: posture,
                semantic: semantic,
                surfaces: surfaces,
                l10n: l10n,
              ),
            ),

            // Slot 1: 24pt 物理折痕禁区只读视觉隔离带（零交互控件，0px 跨越）
            if (posture.hingeExclusionRect != null)
              Positioned.fromRect(
                key: const ValueKey<String>('physical_hinge_exclusion_band'),
                rect: posture.hingeExclusionRect!,
                child: IgnorePointer(
                  child: ColoredBox(color: surfaces.cardDivider),
                ),
              ),

            // Slot 2: 非驻留态抽屉/Slide-Over 背景遮罩（固定槽位防索引抖动）
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !showEditorScrim,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: closeEditorSheet,
                  child: ColoredBox(
                    color: HigColorTokens.oledCanvasDark.withValues(
                      alpha: showEditorScrim ? 0.36 : 0.0,
                    ),
                  ),
                ),
              ),
            ),

            // Slot 3: 根级唯一常驻 StableEditorHost 槽位（树深度与 GlobalKey 在全姿态恒定不变！）
            Positioned(
              key: const ValueKey<String>(
                'adaptive_shell_editor_positioned_slot',
              ),
              left: editorRect.left,
              top: editorRect.top,
              width: editorRect.width,
              height: editorRect.height,
              child: Offstage(
                offstage: !editorVisible,
                child: IgnorePointer(
                  ignoring: !editorVisible,
                  child: StableEditorHost(
                    key: controllers.stableEditorHostKey,
                    controllers: controllers,
                    posture: posture,
                    quickAddCubit: activeQuickAddCubit,
                    activeBookTitle: l10n.parentingDedicatedBook,
                    isExpandedSheet: _isSheetExpanded93,
                    showCollapseButton: !posture.isEditorAlwaysResident,
                    onCollapseRequested: closeEditorSheet,
                    onCommitSubmitted: (DecimalMoney amount) {
                      toastController.show(
                        '入账成功：¥ ${amount.toWireFixed2()}（参考汇率 1 USD = 7.2345 CNY）',
                        severity: MaskedToastSeverity.success,
                      );
                    },
                  ),
                ),
              ),
            ),

            // Slot 4A: 折痕安全内置演示弹窗（保留供 G-M1-02 / G-M1-05 回归校验）
            if (_isAdaptiveDialogOpen)
              HigAdaptiveModal(
                posture: posture,
                title: '汇率中心与余额校准',
                onClose: closeAdaptiveModal,
                child: _buildDemoModalBody(semantic, surfaces),
              ),

            // Slot 4B: 16 类专属业务模态弹窗统一调度层（16/16 严格 1:1 双射）
            if (!_isAdaptiveDialogOpen)
              BusinessModalDispatcher(
                posture: posture,
                defaultPasswordChangePayload:
                    widget.defaultPasswordChangePayload,
              ),

            // Slot 4C: 全局唯一高对比青绿入账回执卡（再记一笔 / 按 #billId 查看此笔流水）
            GlobalUniqueReceiptBanner(
              posture: posture,
              quickAddCubit: activeQuickAddCubit,
              onRecordAnotherRequested: openEditorSheet,
            ),

            // Slot 4D: 待确认单据分录 (confirm == false) 按 #billId 直达详情弹窗
            QuickAddPendingOrderReceiptDetailModal(
              posture: posture,
              quickAddCubit: activeQuickAddCubit,
            ),

            // Slot 5: 全局唯一受控脱敏 Toast 浮层
            MaskedToastOverlay(
              controller: toastController,
              posture: posture,
            ),
          ],
        ),
      ),
      ),
    );
  }

  Rect _computeEditorSlotRect({
    required PostureMetrics posture,
    required bool expandedScale,
  }) {
    final Size vp = posture.viewportSize;
    switch (posture.shellSlot) {
      case ShellPostureSlot.p01CompactPortrait:
        final double ratio =
            (_isSheetExpanded93 || expandedScale) ? 0.90 : 0.64;
        final double h = vp.height * ratio;
        return Rect.fromLTWH(0.0, vp.height - h, vp.width, h);

      case ShellPostureSlot.p02CompactLandscape:
        final double w = math.min(560.0, vp.width);
        final double left = (vp.width - w) / 2.0;
        final double h = vp.height * 0.92;
        return Rect.fromLTWH(left, vp.height - h, w, h);

      case ShellPostureSlot.p03FoldableHalfFold:
        return posture.secondaryPaneRect ??
            Rect.fromLTWH(0.0, vp.height * 0.52, vp.width, vp.height * 0.48);

      case ShellPostureSlot.p04FoldableDualScreen:
        return posture.secondaryPaneRect ??
            Rect.fromLTWH(vp.width * 0.52, 0.0, vp.width * 0.48, vp.height);

      case ShellPostureSlot.p05TabletDualColumn:
        final double w = math.min(336.0, vp.width);
        return Rect.fromLTWH(vp.width - w, 0.0, w, vp.height);

      case ShellPostureSlot.p06TabletThreeColumn:
        return posture.secondaryPaneRect ??
            Rect.fromLTWH(vp.width - 326.0, 0.0, 326.0, vp.height);
    }
  }

  Widget _buildPostureStageAndNavigation({
    required BuildContext context,
    required PostureMetrics posture,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required AppLocalizations l10n,
  }) {
    switch (posture.layoutProfile) {
      case LayoutProfile.phoneCompact:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: _buildActiveStageContent(
                context: context,
                semantic: semantic,
                surfaces: surfaces,
                l10n: l10n,
                showOpenEditorAction: true,
              ),
            ),
            _buildBottomFourSlotNavBar(
              semantic: semantic,
              surfaces: surfaces,
              l10n: l10n,
              includeCenterThumbFab: true,
            ),
          ],
        );

      case LayoutProfile.foldableTabletopHalfOpened:
        final Rect topHalf = posture.primaryPaneRect ??
            Rect.fromLTWH(
              0.0,
              0.0,
              posture.viewportSize.width,
              posture.viewportSize.height * 0.45,
            );
        return Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: topHalf.width,
            height: topHalf.height,
            child: (_selectedNavIndex == 0 &&
                    _activeSubView == ShellSecondarySubView.none)
                ? _buildHalfFoldTopSummaryPane(
                    context: context,
                    semantic: semantic,
                    surfaces: surfaces,
                    l10n: l10n,
                  )
                : _buildActiveStageContent(
                    context: context,
                    semantic: semantic,
                    surfaces: surfaces,
                    l10n: l10n,
                    showOpenEditorAction: false,
                  ),
          ),
        );

      case LayoutProfile.foldableDualScreen:
        final Rect leftWing = posture.primaryPaneRect ??
            Rect.fromLTWH(
              0.0,
              0.0,
              posture.viewportSize.width * 0.48,
              posture.viewportSize.height,
            );
        return Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: leftWing.width,
            height: leftWing.height,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: _buildActiveStageContent(
                    context: context,
                    semantic: semantic,
                    surfaces: surfaces,
                    l10n: l10n,
                    showOpenEditorAction: false,
                  ),
                ),
                _buildBottomFourSlotNavBar(
                  semantic: semantic,
                  surfaces: surfaces,
                  l10n: l10n,
                  includeCenterThumbFab: false,
                ),
              ],
            ),
          ),
        );

      case LayoutProfile.tabletDualPaneCompactRail:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              width: 72.0,
              child: _buildCompact72IconRail(
                semantic: semantic,
                surfaces: surfaces,
                l10n: l10n,
              ),
            ),
            Expanded(
              child: _buildActiveStageContent(
                context: context,
                semantic: semantic,
                surfaces: surfaces,
                l10n: l10n,
                showOpenEditorAction: true,
              ),
            ),
          ],
        );

      case LayoutProfile.tabletDualPaneExpandedTree:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              width: 214.0,
              child: _buildExpanded214LedgerTreeSidebar(
                semantic: semantic,
                surfaces: surfaces,
                l10n: l10n,
                showOpenEditorButton: true,
              ),
            ),
            Expanded(
              child: _buildActiveStageContent(
                context: context,
                semantic: semantic,
                surfaces: surfaces,
                l10n: l10n,
                showOpenEditorAction: true,
              ),
            ),
          ],
        );

      case LayoutProfile.tabletThreeColumnWorkspace:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              width: 214.0,
              child: _buildExpanded214LedgerTreeSidebar(
                semantic: semantic,
                surfaces: surfaces,
                l10n: l10n,
                showOpenEditorButton: false,
              ),
            ),
            const SizedBox(width: 16.0),
            Expanded(
              child: _buildActiveStageContent(
                context: context,
                semantic: semantic,
                surfaces: surfaces,
                l10n: l10n,
                showOpenEditorAction: false,
              ),
            ),
            const SizedBox(width: 16.0 + 326.0),
          ],
        );
    }
  }

  /// 二级子视图与资产分栏共享顶栏容器：
  /// 在 1.0x 常态下仅占自然内禀高度；在 `360×780 @ 3.0x` AX5 极限字阶或半折矮半屏下限制顶栏最高不超过可用高度 34% 并开启局部纵滚，
  /// 防止 14+ 个顶栏快捷胶囊折行撑爆外层 `Column` 引发底部 `RenderFlex overflow`。
  Widget _buildSubViewWithTopHeader({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required AppLocalizations l10n,
    required bool showOpenEditorAction,
    required Widget child,
  }) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double maxHeaderHeight = constraints.maxHeight.isFinite
            ? math.max(88.0, constraints.maxHeight * 0.34)
            : 260.0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeaderHeight),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 0.0),
                child: _buildTopScopeAndActionsWrap(
                  context: context,
                  semantic: semantic,
                  l10n: l10n,
                  showOpenEditorAction: showOpenEditorAction,
                ),
              ),
            ),
            Expanded(child: child),
          ],
        );
      },
    );
  }

  Widget _buildActiveStageContent({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required AppLocalizations l10n,
    required bool showOpenEditorAction,
  }) {
    switch (_activeSubView) {
      case ShellSecondarySubView.none:
        if (_selectedNavIndex == 0) {
          return DashboardScreen(
            cubit: _resolveDashboardCubit(context),
            topHeaderSlot: _buildTopScopeAndActionsWrap(
              context: context,
              semantic: semantic,
              l10n: l10n,
              showOpenEditorAction: showOpenEditorAction,
            ),
            onNavigateToBillsTab: () => _selectNav(1),
            onOpenQuickAddSheet: openEditorSheet,
          );
        }
        if (_selectedNavIndex == 1) {
          return BillsStreamScreen(
            cubit: _resolveBillsStreamCubit(context),
            topHeaderSlot: _buildTopScopeAndActionsWrap(
              context: context,
              semantic: semantic,
              l10n: l10n,
              showOpenEditorAction: showOpenEditorAction,
            ),
            onOpenQuickAddSheet: openEditorSheet,
            onOpenImportExportCenter: () =>
                openBillImportExportCenter(context),
            onOpenRecurringBillsCenter: () => showSecondarySubView(
              ShellSecondarySubView.recurringBillsCenter,
            ),
          );
        }
        if (_selectedNavIndex == 2) {
          return _buildSubViewWithTopHeader(
            context: context,
            semantic: semantic,
            l10n: l10n,
            showOpenEditorAction: showOpenEditorAction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 140.0),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16.0, 10.0, 16.0, 4.0),
                    child: Wrap(
                      spacing: 8.0,
                      runSpacing: 6.0,
                      children: <Widget>[
                        HigActionChip(
                          key: const ValueKey<String>('assets_tab_segment_accounts'),
                          label: '资金账户',
                          selected: _assetsTabSegmentIndex == 0,
                          onTap: () => setState(() => _assetsTabSegmentIndex = 0),
                        ),
                        HigActionChip(
                          key: const ValueKey<String>('assets_tab_segment_orders'),
                          label: '报销与借贷单据',
                          selected: _assetsTabSegmentIndex == 1,
                          semanticCard: semantic.orderIndigo,
                          onTap: () => setState(() => _assetsTabSegmentIndex = 1),
                        ),
                        HigActionChip(
                          key: const ValueKey<String>('assets_tab_segment_goods'),
                          label: '归物资产',
                          selected: _assetsTabSegmentIndex == 2,
                          onTap: () => setState(() => _assetsTabSegmentIndex = 2),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: switch (_assetsTabSegmentIndex) {
                    1 => BlocProvider<FinanceOrdersCubit>.value(
                        value: _resolveFinanceOrdersCubit(context),
                        child: const FinanceOrdersScreen(),
                      ),
                    2 => GoodsKeeperScreen(
                        cubit: _resolveGoodsKeeperCubit(context),
                      ),
                    _ => AccountsCenterView(
                        cubit: _resolveAccountsCubit(context),
                      ),
                  },
                ),
              ],
            ),
          );
        }
        if (_selectedNavIndex == 3) {
          return StatsInsightsScreen(
            cubit: _resolveStatsInsightsCubit(context),
            topHeaderSlot: _buildTopScopeAndActionsWrap(
              context: context,
              semantic: semantic,
              l10n: l10n,
              showOpenEditorAction: showOpenEditorAction,
            ),
          );
        }
        return _buildMainDashboardStage(
          context: context,
          semantic: semantic,
          surfaces: surfaces,
          l10n: l10n,
          showOpenEditorAction: showOpenEditorAction,
        );

      case ShellSecondarySubView.userProfileCenter:
        return _buildSubViewWithTopHeader(
          context: context,
          semantic: semantic,
          l10n: l10n,
          showOpenEditorAction: showOpenEditorAction,
          child: UserProfileDangerView(
            cubit: _resolveUserProfileCubit(context),
            onNavigateToGlobalPreferences: () => showSecondarySubView(
              ShellSecondarySubView.globalPreferencesCenter,
            ),
            onSafeLogout: widget.onSafeLogout,
          ),
        );

      case ShellSecondarySubView.globalPreferencesCenter:
        return _buildSubViewWithTopHeader(
          context: context,
          semantic: semantic,
          l10n: l10n,
          showOpenEditorAction: showOpenEditorAction,
          child: GlobalPreferencesView(
            cubit: _resolveAppPreferencesCubit(context),
            onOpenUserProfile: () => showSecondarySubView(
              ShellSecondarySubView.userProfileCenter,
            ),
            onOpenPasswordChangeModal: () => openBusinessModal(
              context,
              BusinessModalKind.pwdChange,
              payload: widget.defaultPasswordChangePayload,
            ),
            onOpenIncludePolicyModal: () =>
                _resolveStatsInsightsCubit(context).openIncludePolicyModal(),
            onOpenDiagnosticsAuditCenter: () => showSecondarySubView(
              ShellSecondarySubView.diagnosticsAuditCenter,
            ),
            onSafeLogout: widget.onSafeLogout,
          ),
        );

      case ShellSecondarySubView.groupsBooksGovernance:
        return _buildSubViewWithTopHeader(
          context: context,
          semantic: semantic,
          l10n: l10n,
          showOpenEditorAction: showOpenEditorAction,
          child: GroupsBooksGovernanceView(
            cubit: _resolveGroupsBooksCubit(context),
          ),
        );

      case ShellSecondarySubView.dictionariesGovernance:
        return _buildSubViewWithTopHeader(
          context: context,
          semantic: semantic,
          l10n: l10n,
          showOpenEditorAction: showOpenEditorAction,
          child: DictionariesGovernanceView(
            cubit: _resolveDictionariesCubit(context),
            onNavigateToBooksRecycleBin: () => setState(
              () => _activeSubView = ShellSecondarySubView.groupsBooksGovernance,
            ),
            onNavigateToAccountsRecycleBin: () => setState(
              () => _activeSubView = ShellSecondarySubView.accountsCenter,
            ),
          ),
        );

      case ShellSecondarySubView.accountsCenter:
        return _buildSubViewWithTopHeader(
          context: context,
          semantic: semantic,
          l10n: l10n,
          showOpenEditorAction: showOpenEditorAction,
          child: AccountsCenterView(
            cubit: _resolveAccountsCubit(context),
          ),
        );

      case ShellSecondarySubView.financeOrdersCenter:
        return _buildSubViewWithTopHeader(
          context: context,
          semantic: semantic,
          l10n: l10n,
          showOpenEditorAction: showOpenEditorAction,
          child: BlocProvider<FinanceOrdersCubit>.value(
            value: _resolveFinanceOrdersCubit(context),
            child: const FinanceOrdersScreen(),
          ),
        );

      case ShellSecondarySubView.goodsKeeperCenter:
        return _buildSubViewWithTopHeader(
          context: context,
          semantic: semantic,
          l10n: l10n,
          showOpenEditorAction: showOpenEditorAction,
          child: GoodsKeeperScreen(
            cubit: _resolveGoodsKeeperCubit(context),
          ),
        );

      case ShellSecondarySubView.recurringBillsCenter:
        return _buildSubViewWithTopHeader(
          context: context,
          semantic: semantic,
          l10n: l10n,
          showOpenEditorAction: showOpenEditorAction,
          child: RecurringBillsScreen(
            cubit: _resolveRecurringBillsCubit(context),
          ),
        );

      case ShellSecondarySubView.currenciesCenter:
        return _buildSubViewWithTopHeader(
          context: context,
          semantic: semantic,
          l10n: l10n,
          showOpenEditorAction: showOpenEditorAction,
          child: CurrenciesCenterView(
            cubit: _resolveCurrenciesCubit(context),
          ),
        );

      case ShellSecondarySubView.billImportExportCenter:
        return _buildSubViewWithTopHeader(
          context: context,
          semantic: semantic,
          l10n: l10n,
          showOpenEditorAction: showOpenEditorAction,
          child: BillImportExportCenterView(
            cubit: _resolveBillImportExportCubit(context),
            onBackToBillsStream: () => _selectNav(1),
          ),
        );

      case ShellSecondarySubView.diagnosticsAuditCenter:
        return _buildSubViewWithTopHeader(
          context: context,
          semantic: semantic,
          l10n: l10n,
          showOpenEditorAction: showOpenEditorAction,
          child: DiagnosticsAuditCenterView(
            cubit: _resolveDiagnosticsCubit(context),
            onOpenUserProfile: () => showSecondarySubView(
              ShellSecondarySubView.userProfileCenter,
            ),
            onOpenGlobalPreferences: () => showSecondarySubView(
              ShellSecondarySubView.globalPreferencesCenter,
            ),
            onOpenPasswordChangeModal: () => openBusinessModal(
              context,
              BusinessModalKind.pwdChange,
              payload: widget.defaultPasswordChangePayload,
            ),
            onOpenHandshakeDetailModal: widget.onOpenHandshakeDetailModal ??
                () => openBusinessModal(
                      context,
                      BusinessModalKind.handshakeDetail,
                    ),
            onOpenImportExportCenter: () =>
                openBillImportExportCenter(context),
            onOpenRecurringBillsCenter: () => showSecondarySubView(
              ShellSecondarySubView.recurringBillsCenter,
            ),
            onSafeLogout: widget.onSafeLogout,
          ),
        );
    }
  }

  List<(IconData, String)> _navItems(AppLocalizations l10n) =>
      <(IconData, String)>[
        (Icons.dashboard_outlined, l10n.navDashboard),
        (Icons.receipt_long_outlined, l10n.navBills),
        (Icons.account_balance_wallet_outlined, l10n.navAssets),
        (Icons.insights_outlined, l10n.navInsights),
      ];

  /// 手机底部 / 折叠屏左翼底部四槽导航栏（四槽均 `>= 48×48pt`，紧凑态中间含 `52×52pt` 拇指记账球）。
  Widget _buildBottomFourSlotNavBar({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required AppLocalizations l10n,
    required bool includeCenterThumbFab,
  }) {
    final List<(IconData, String)> items = _navItems(l10n);
    return DecoratedBox(
      key: const ValueKey<String>('shell_bottom_nav_bar'),
      decoration: BoxDecoration(
        color: surfaces.elevatedBarSurface,
        border: Border(top: BorderSide(color: surfaces.cardDivider)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
        child: Row(
          children: <Widget>[
            for (int i = 0; i < 2; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.0),
                  child: HigPrimaryNavItem(
                    key: ValueKey<String>('primary_nav_slot_$i'),
                    icon: items[i].$1,
                    label: items[i].$2,
                    selected: _selectedNavIndex == i,
                    onTap: () => _selectNav(i),
                  ),
                ),
              ),
            if (includeCenterThumbFab) ...<Widget>[
              const SizedBox(width: 4.0),
              HigThumbFab(
                key: const ValueKey<String>('shell_mobile_thumb_fab'),
                onTap: openEditorSheet,
              ),
              const SizedBox(width: 4.0),
            ],
            for (int i = 2; i < 4; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.0),
                  child: HigPrimaryNavItem(
                    key: ValueKey<String>('primary_nav_slot_$i'),
                    icon: items[i].$1,
                    label: items[i].$2,
                    selected: _selectedNavIndex == i,
                    onTap: () => _selectNav(i),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 平板窄分屏（`600~713pt`，如 `640×716pt`）`72pt` 紧凑图标轨（全部 7 钮均严格 `>= 48×48pt`）。
  Widget _buildCompact72IconRail({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required AppLocalizations l10n,
  }) {
    final List<(IconData, String)> items = _navItems(l10n);
    return DecoratedBox(
      key: const ValueKey<String>('shell_compact_72_rail'),
      decoration: BoxDecoration(
        color: surfaces.elevatedBarSurface,
        border: Border(right: BorderSide(color: surfaces.cardDivider)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
        child: Column(
          children: <Widget>[
            for (int i = 0; i < items.length; i++) ...<Widget>[
              HigPrimaryNavItem(
                key: ValueKey<String>('compact_rail_nav_$i'),
                icon: items[i].$1,
                label: items[i].$2,
                selected: _selectedNavIndex == i,
                compactIconOnly: true,
                onTap: () => _selectNav(i),
              ),
              const SizedBox(height: 8.0),
            ],
            HigIconButton(
              key: const ValueKey<String>('compact_rail_quick_add_btn'),
              icon: Icons.add,
              semanticsLabel: '打开记账抽屉',
              minDimension: HigTouchTargets.minBlindControlDimension,
              selected: _isModalEditorOpen,
              onPressed: openEditorSheet,
            ),
            const SizedBox(height: 8.0),
            BlocBuilder<AmountMaskCubit, AmountMaskState>(
              builder: (BuildContext context, AmountMaskState maskState) {
                return HigIconButton(
                  key: const ValueKey<String>('compact_rail_privacy_btn'),
                  icon: maskState.hideAmounts
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  semanticsLabel: maskState.hideAmounts ? '显示金额' : '隐藏金额',
                  minDimension: HigTouchTargets.minBlindControlDimension,
                  onPressed: () =>
                      context.read<AmountMaskCubit>().toggleHideAmounts(),
                );
              },
            ),
            const SizedBox(height: 8.0),
            HigIconButton(
              key: const ValueKey<String>('compact_rail_modal_btn'),
              icon: Icons.currency_exchange,
              semanticsLabel: '汇率与余额校准弹窗',
              minDimension: HigTouchTargets.minBlindControlDimension,
              onPressed: openAdaptiveModal,
            ),
          ],
        ),
      ),
    );
  }

  /// 平板宽双栏（`714~1055pt`）与全宽三栏（`>= 1056pt`）左侧 `214pt` 账本树边栏。
  Widget _buildExpanded214LedgerTreeSidebar({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required AppLocalizations l10n,
    required bool showOpenEditorButton,
  }) {
    final List<(IconData, String)> items = _navItems(l10n);
    return DecoratedBox(
      key: const ValueKey<String>('shell_expanded_214_sidebar'),
      decoration: BoxDecoration(
        color: surfaces.elevatedBarSurface,
        border: Border(right: BorderSide(color: surfaces.cardDivider)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            HigActionChip(
              key: const ValueKey<String>('sidebar_private_node_chip'),
              label: l10n.privateNodeConnection,
              semanticCard: semantic.systemSuccessTeal,
              onTap: openAdaptiveModal,
            ),
            const SizedBox(height: 8.0),
            HigActionChip(
              key: const ValueKey<String>('sidebar_active_book_chip'),
              label: l10n.parentingDedicatedBook,
              selected: true,
              onTap: openAdaptiveModal,
            ),
            const SizedBox(height: 12.0),
            for (int i = 0; i < items.length; i++) ...<Widget>[
              HigPrimaryNavItem(
                key: ValueKey<String>('sidebar_tree_nav_$i'),
                icon: items[i].$1,
                label: items[i].$2,
                selected: _selectedNavIndex == i,
                horizontalSidebarLayout: true,
                onTap: () => _selectNav(i),
              ),
              const SizedBox(height: 6.0),
            ],
            if (showOpenEditorButton) ...<Widget>[
              const SizedBox(height: 8.0),
              HigButton(
                key: const ValueKey<String>('sidebar_open_slide_over_btn'),
                label: '新建记账',
                isBlindHighFrequency: true,
                expandFullWidth: true,
                onPressed: openEditorSheet,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 横向半折悬停态上半屏：作用域、含费等式预览与双行外币折算摘要。
  Widget _buildHalfFoldTopSummaryPane({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required AppLocalizations l10n,
  }) {
    const HigTextStyles textStyles = HigTextStyles();
    return SingleChildScrollView(
      key: const ValueKey<String>('half_fold_top_summary_scroll'),
      padding: const EdgeInsets.all(14.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildTopScopeAndActionsWrap(
            context: context,
            semantic: semantic,
            l10n: l10n,
            showOpenEditorAction: false,
          ),
          const SizedBox(height: 10.0),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: surfaces.heroNavyGradientStops,
              ),
              borderRadius: BorderRadius.circular(18.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  BalancedCjkLabel(
                    l10n.parentingDedicatedBook,
                    style: textStyles.badgeMicroFloor(
                      color: HigColorTokens.cardPrimaryLight,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  SensitiveAmountText(
                    money: _demoNetWorth,
                    style: textStyles.heroNetWorthInteger(
                      color: HigColorTokens.cardPrimaryLight,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  SensitiveRateText.reference(
                    fromCurrency: 'USD',
                    toCurrency: 'CNY',
                    forwardRate: _demoForwardUsd,
                    style: const TextStyle(
                      fontSize: 12.0,
                      color: HigColorTokens.cardPrimaryLight,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopScopeAndActionsWrap({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required AppLocalizations l10n,
    required bool showOpenEditorAction,
  }) {
    return Wrap(
      spacing: 8.0,
      runSpacing: 8.0,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        HigActionChip(
          key: const ValueKey<String>('top_scope_book_chip'),
          label: l10n.parentingDedicatedBook,
          onTap: openAdaptiveModal,
        ),
        HigActionChip(
          key: const ValueKey<String>('top_private_node_chip'),
          label: l10n.privateNodeConnection,
          semanticCard: semantic.systemSuccessTeal,
          onTap: openAdaptiveModal,
        ),
        HigActionChip(
          key: const ValueKey<String>('top_pending_review_chip'),
          label: '待核对单据',
          semanticCard: semantic.pendingAmber,
          onTap: openAdaptiveModal,
        ),
        HigActionChip(
          key: const ValueKey<String>('top_open_groups_books_chip'),
          label: '分组账本',
          selected:
              _activeSubView == ShellSecondarySubView.groupsBooksGovernance,
          onTap: () => showSecondarySubView(
            ShellSecondarySubView.groupsBooksGovernance,
          ),
        ),
        HigActionChip(
          key: const ValueKey<String>('top_open_dictionaries_chip'),
          label: '分类字典',
          selected:
              _activeSubView == ShellSecondarySubView.dictionariesGovernance,
          onTap: () => showSecondarySubView(
            ShellSecondarySubView.dictionariesGovernance,
          ),
        ),
        HigActionChip(
          key: const ValueKey<String>('top_open_accounts_center_chip'),
          label: '资金账户',
          selected: _activeSubView == ShellSecondarySubView.accountsCenter ||
              (_activeSubView == ShellSecondarySubView.none &&
                  _selectedNavIndex == 2 &&
                  _assetsTabSegmentIndex == 0),
          onTap: () =>
              showSecondarySubView(ShellSecondarySubView.accountsCenter),
        ),
        HigActionChip(
          key: const ValueKey<String>('top_open_finance_orders_chip'),
          label: '报销借贷单据',
          selected: _activeSubView ==
                  ShellSecondarySubView.financeOrdersCenter ||
              (_activeSubView == ShellSecondarySubView.none &&
                  _selectedNavIndex == 2 &&
                  _assetsTabSegmentIndex == 1),
          semanticCard: semantic.orderIndigo,
          onTap: () =>
              showSecondarySubView(ShellSecondarySubView.financeOrdersCenter),
        ),
        HigActionChip(
          key: const ValueKey<String>('top_open_goods_keeper_chip'),
          label: '归物资产',
          selected: _activeSubView == ShellSecondarySubView.goodsKeeperCenter ||
              (_activeSubView == ShellSecondarySubView.none &&
                  _selectedNavIndex == 2 &&
                  _assetsTabSegmentIndex == 2),
          onTap: () =>
              showSecondarySubView(ShellSecondarySubView.goodsKeeperCenter),
        ),
        HigActionChip(
          key: const ValueKey<String>('top_open_recurring_bills_chip'),
          label: '周期记账',
          selected:
              _activeSubView == ShellSecondarySubView.recurringBillsCenter,
          onTap: () =>
              showSecondarySubView(ShellSecondarySubView.recurringBillsCenter),
        ),
        HigActionChip(
          key: const ValueKey<String>('top_open_currencies_center_chip'),
          label: '汇率中心',
          selected: _activeSubView == ShellSecondarySubView.currenciesCenter,
          onTap: () =>
              showSecondarySubView(ShellSecondarySubView.currenciesCenter),
        ),
        HigActionChip(
          key: const ValueKey<String>('top_open_import_export_center_chip'),
          label: '导入导出',
          selected:
              _activeSubView == ShellSecondarySubView.billImportExportCenter,
          onTap: () => showSecondarySubView(
            ShellSecondarySubView.billImportExportCenter,
          ),
        ),
        BlocBuilder<ActiveScopeCubit, ActiveScopeState>(
          builder: (BuildContext context, ActiveScopeState scopeState) {
            final UserDto? u = scopeState.currentUser?.userInfo;
            final String displayLabel = (u?.nickname.isNotEmpty == true)
                ? '个人资料 (${u!.nickname})'
                : '个人资料';
            return HigActionChip(
              key: const ValueKey<String>('top_open_user_profile_chip'),
              label: displayLabel,
              selected:
                  _activeSubView == ShellSecondarySubView.userProfileCenter,
              onTap: () => showSecondarySubView(
                ShellSecondarySubView.userProfileCenter,
              ),
            );
          },
        ),
        HigActionChip(
          key: const ValueKey<String>('top_open_global_preferences_chip'),
          label: '偏好设置',
          selected:
              _activeSubView == ShellSecondarySubView.globalPreferencesCenter,
          onTap: () => showSecondarySubView(
            ShellSecondarySubView.globalPreferencesCenter,
          ),
        ),
        HigActionChip(
          key: const ValueKey<String>('top_open_diagnostics_center_chip'),
          label: '审计诊断',
          selected:
              _activeSubView == ShellSecondarySubView.diagnosticsAuditCenter,
          onTap: () => showSecondarySubView(
            ShellSecondarySubView.diagnosticsAuditCenter,
          ),
        ),
        HigActionChip(
          key: const ValueKey<String>('top_open_pwd_change_chip'),
          label: '修改密码',
          onTap: () => openBusinessModal(
            context,
            BusinessModalKind.pwdChange,
            payload: widget.defaultPasswordChangePayload,
          ),
        ),
        BlocBuilder<AmountMaskCubit, AmountMaskState>(
          builder: (BuildContext context, AmountMaskState maskState) {
            return HigActionChip(
              key: const ValueKey<String>('top_toggle_hide_amounts_chip'),
              label: maskState.hideAmounts ? '显示金额' : '隐藏金额',
              selected: maskState.hideAmounts,
              onTap: () =>
                  context.read<AmountMaskCubit>().toggleHideAmounts(),
            );
          },
        ),
        if (showOpenEditorAction)
          HigButton(
            key: const ValueKey<String>('stage_open_editor_btn'),
            label: '新建记账',
            onPressed: openEditorSheet,
          ),
      ],
    );
  }

  /// 主舞台看板内容（覆盖净值主卡、收支、百分比、正反向汇率、比例条、热力图与筛选阈值 `SensitiveAmountField`）。
  Widget _buildMainDashboardStage({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required AppLocalizations l10n,
    required bool showOpenEditorAction,
  }) {
    const HigTextStyles textStyles = HigTextStyles();

    return SingleChildScrollView(
      key: const ValueKey<String>('main_dashboard_stage_scroll'),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildTopScopeAndActionsWrap(
            context: context,
            semantic: semantic,
            l10n: l10n,
            showOpenEditorAction: showOpenEditorAction,
          ),
          const SizedBox(height: 14.0),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: surfaces.heroNavyGradientStops,
              ),
              borderRadius: BorderRadius.circular(18.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  BalancedCjkLabel(
                    '当前分组净资产',
                    style: textStyles.bodyPrimary(
                      color: HigColorTokens.cardPrimaryLight,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  SensitiveAmountText(
                    key: const ValueKey<String>('hero_net_worth_amount'),
                    money: _demoNetWorth,
                    style: textStyles.heroNetWorthInteger(
                      color: HigColorTokens.cardPrimaryLight,
                    ),
                  ),
                  const SizedBox(height: 10.0),
                  Wrap(
                    spacing: 16.0,
                    runSpacing: 8.0,
                    children: <Widget>[
                      SensitiveAmountText(
                        money: _demoPeriodInflow,
                        forcePlusSign: true,
                        style: const TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w600,
                          color: HigColorTokens.cardPrimaryLight,
                        ),
                      ),
                      SensitiveAmountText(
                        money: _demoPeriodOutflow,
                        style: const TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w600,
                          color: HigColorTokens.cardPrimaryLight,
                        ),
                      ),
                      SensitivePercentageText(
                        percent: _demoSavingsPercent,
                        signed: true,
                        style: const TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w600,
                          color: HigColorTokens.cardPrimaryLight,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14.0),
          DecoratedBox(
            decoration: BoxDecoration(
              color: surfaces.cardPrimary,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: surfaces.cardDivider),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: BlocBuilder<AmountMaskCubit, AmountMaskState>(
                builder: (BuildContext context, AmountMaskState maskState) {
                  final double barShare = maskState.masker.neutralizeShareRatio(
                    0.72,
                    itemCount: 3,
                  );
                  final int heatBucket =
                      maskState.masker.neutralizeHeatmapIntensity(4);
                  final Color heatCellColor = heatBucket == 0
                      ? surfaces.insetSurface
                      : semantic.focusBlue.tintSurface;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      BalancedCjkLabel(
                        '全球参考汇率与筛选门禁',
                        style: textStyles.cardTitle(color: surfaces.primaryInk),
                      ),
                      const SizedBox(height: 8.0),
                      SensitiveRateText.forwardReverse(
                        key: const ValueKey<String>('fx_forward_reverse_text'),
                        forwardRate: _demoForwardUsd,
                        reverseRate: _demoReverseUsd,
                      ),
                      const SizedBox(height: 10.0),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6.0),
                        child: SizedBox(
                          height: 8.0,
                          child: ColoredBox(
                            color: surfaces.insetSurface,
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: barShare,
                              child: ColoredBox(
                                color: semantic.focusBlue.solidFill,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10.0),
                      Row(
                        children: <Widget>[
                          Container(
                            key: const ValueKey<String>('heatmap_sample_cell'),
                            width: 24.0,
                            height: 24.0,
                            decoration: BoxDecoration(
                              color: heatCellColor,
                              borderRadius: BorderRadius.circular(6.0),
                              border: Border.all(color: surfaces.cardDivider),
                            ),
                          ),
                          const SizedBox(width: 10.0),
                          Expanded(
                            child: BalancedCjkLabel(
                              '消费热力日历档位',
                              style: textStyles.bodyPrimary(
                                color: surfaces.mutedInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12.0),
                      SensitiveAmountField(
                        key: const ValueKey<String>(
                          'stage_filter_min_amount_field',
                        ),
                        controller: _demoThresholdFilterCtrl,
                        labelText: '最低筛选金额',
                        hintText: '输入最低金额',
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDemoModalBody(
    FortuneSemanticTheme semantic,
    FortuneSurfacePalette surfaces,
  ) {
    return ListenableBuilder(
      listenable: _demoAdjustGuard,
      builder: (BuildContext context, _) {
        return BlocBuilder<AmountMaskCubit, AmountMaskState>(
          builder: (BuildContext context, AmountMaskState maskState) {
            final bool canSubmit = _demoAdjustGuard.canSubmit(
              hideAmounts: maskState.hideAmounts,
            );
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SensitiveRateText.forwardReverse(
                  forwardRate: _demoForwardUsd,
                  reverseRate: _demoReverseUsd,
                ),
                const SizedBox(height: 12.0),
                SensitiveAmountField(
                  key: const ValueKey<String>('modal_balance_adjust_field'),
                  controller: _demoAdjustGuard.targetBalanceController,
                  labelText: '目标实盘余额',
                  hintText: '输入实盘余额',
                ),
                const SizedBox(height: 12.0),
                HigButton(
                  key: const ValueKey<String>(
                    'modal_balance_adjust_submit_btn',
                  ),
                  label: '确认余额校准',
                  expandFullWidth: true,
                  onPressed: canSubmit ? closeAdaptiveModal : null,
                ),
              ],
            );
          },
        );
      },
    );
  }
}

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/app/modals/business_modal_dispatcher.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
import 'package:fortuneboot/app/shell/hig_shell_chrome.dart';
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

/// 主舞台内嵌二级子视图枚举（统一由右上角头像「设置与账本管理中心」或侧边栏底栏进入）。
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
  passwordChangeCenter,
  diagnosticsAuditCenter,
}

/// 二级管理页面的来源浮层上下文标识（用于返回时无缝还原展开态的设置与账本管理中心 Sheet 及原滚动位置）。
enum ShellOriginModalKind {
  none,
  settingsHub,
}

/// 五姿态六档自适应应用外壳（`AdaptivePostureShell` · 1:1 复刻《卷 A》五姿态离线视觉交互原型）。
///
/// 【工程约束 / 防误报】
/// 采用**单顶层扁平 `Stack` 固定槽位架构**：
/// - `Slot 0`：主舞台背景与姿态专属导航（手机双体悬浮毛玻璃导航坞 + 52pt 记账球 / 双屏左翼悬浮四页签毛玻璃胶囊 / 72pt 紧凑图标轨 / 214pt Apple iPadOS 侧边栏 / 半折上半屏摘要）；
/// - `Slot 1`：物理折痕禁区视觉分隔层（仅在双折痕姿态渲染，零交互控件，确保 `24pt` 折痕禁区 `0px` 跨越）；
/// - `Slot 2`：抽屉遮罩层（仅在手机底部抽屉或平板双栏 `336pt` Slide-Over 打开时激活点击收起）；
/// - `Slot 3`：**唯一固定 `Positioned -> Offstage -> IgnorePointer -> StableEditorHost(GlobalKey)` 编辑槽位**！
///   在全部 6 组布局 Profile 间连续动态切换时，仅调整 `Positioned` 几何矩形，底层 `EditableTextState` 重建次数恒为 `0`！
/// - `Slot 4`：折痕安全自适应弹窗层（`HigAdaptiveModal` 账本快切/设置中心 & 16 类 `BusinessModalDispatcher`）；
/// - `Slot 5`：受控全币种脱敏 Toast 层（`MaskedToastOverlay`）。
class AdaptivePostureShell extends StatefulWidget {
  const AdaptivePostureShell({
    super.key,
    this.editorRegistry,
    this.toastController,
    this.appUpdateController,
    this.enableStartupUpdateAutoCheckInTests = false,
    this.multiSessionVaultStore,
    this.authOnboardingCubit,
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
  final AppUpdateController? appUpdateController;
  final bool enableStartupUpdateAutoCheckInTests;
  final MultiSessionVaultStore? multiSessionVaultStore;
  final AuthOnboardingCubit? authOnboardingCubit;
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
  AppUpdateController? _ownedAppUpdateController;
  AppUpdateController? _listeningAppUpdateController;
  StreamSubscription<ActiveScopeState>? _updateScopeSub;
  StreamSubscription<AppLockViewState>? _updateAppLockSub;
  Timer? _startupUpdateAutoCheckTimer;
  bool _hasCompletedSessionSilentUpdateCheck = false;

  final GlobalKey _primaryTabsPageViewKey =
      GlobalKey(debugLabel: 'shell_primary_tabs_page_view');
  late PageController _primaryPageController;
  bool _isProgrammaticPageJump = false;
  late int _selectedNavIndex;
  late bool _isModalEditorOpen;
  late bool _isAdaptiveDialogOpen;
  bool _isBookSwitcherOpen = false;
  bool _isSettingsHubOpen = false;
  bool _isAccountSwitcherOpen = false;
  bool _isQuickActionMenuOpen = false;
  bool _isThreeColumnRightCollapsed = false;
  final bool _isSheetExpanded93 = false;
  ShellSecondarySubView _activeSubView = ShellSecondarySubView.none;
  final List<ShellSecondarySubView> _subViewHistory =
      <ShellSecondarySubView>[];
  ShellOriginModalKind _subViewOriginModal = ShellOriginModalKind.none;
  double _savedSettingsHubScrollOffset = 0.0;
  ScrollController? _settingsHubScrollController;
  ScrollController? _previewSettingsHubScrollController;
  final GlobalKey<HigInteractiveCupertinoPopStackState>
      _interactivePopStackKey =
      GlobalKey<HigInteractiveCupertinoPopStackState>(
    debugLabel: 'shell_interactive_cupertino_pop_stack',
  );
  int _assetsTabSegmentIndex = 0;

  List<ShellSecondarySubView> get subViewHistory =>
      List<ShellSecondarySubView>.unmodifiable(_subViewHistory);

  ShellOriginModalKind get activeSubViewOriginModal => _subViewOriginModal;

  double get savedSettingsHubScrollOffset => _savedSettingsHubScrollOffset;

  bool get isSettingsHubOpen => _isSettingsHubOpen;

  EditorControllerRegistry get controllers =>
      widget.editorRegistry ?? _internalRegistry;

  MaskedToastController get toastController =>
      widget.toastController ?? _internalToastCtrl;

  AppUpdateController get appUpdateController =>
      widget.appUpdateController ??
      (_ownedAppUpdateController ??= AppUpdateController());

  BalanceAdjustInputGuard get demoAdjustGuard => _demoAdjustGuard;

  ShellSecondarySubView get activeSubView => _activeSubView;

  bool get isThreeColumnRightCollapsed => _isThreeColumnRightCollapsed;

  bool get isQuickActionMenuOpen => _isQuickActionMenuOpen;

  AuthOnboardingCubit? _tryResolveAuthOnboardingCubit(BuildContext context) {
    if (widget.authOnboardingCubit != null) {
      return widget.authOnboardingCubit;
    }
    try {
      return context.read<AuthOnboardingCubit>();
    } on Object {
      return null;
    }
  }

  static String _formatServerHostForAccountCard(String rawServerId) {
    final String clean = rawServerId.trim();
    if (clean.isEmpty) {
      return '';
    }
    if (clean.contains('://')) {
      final Uri? uri = Uri.tryParse(clean);
      if (uri != null && uri.host.isNotEmpty) {
        final bool defaultPort = !uri.hasPort ||
            (uri.scheme == 'https' && uri.port == 443) ||
            (uri.scheme == 'http' && uri.port == 80);
        return defaultPort ? uri.host : '${uri.host}:${uri.port}';
      }
    }
    if (clean.endsWith(':443')) {
      return clean.substring(0, clean.length - 4);
    }
    return clean;
  }

  BusinessModalHostCubit? _tryReadModalHost(BuildContext context) {
    try {
      return context.read<BusinessModalHostCubit>();
    } on Object {
      return null;
    }
  }

  AppLockController? _tryReadAppLock(BuildContext context) {
    try {
      return context.read<AppLockController>();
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
        coordinationCubit: _resolveCoordinationCubit(context),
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
        coordinationCubit: _resolveCoordinationCubit(context),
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
    _primaryPageController = PageController(
      initialPage: _selectedNavIndex.clamp(0, 3),
    );
    _isModalEditorOpen = widget.initialEditorOpen;
    _isAdaptiveDialogOpen = widget.initialModalOpen;
    _bindAppUpdateControllerListener();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _rebindStartupSilentUpdateWatchers();
  }

  @override
  void didUpdateWidget(covariant AdaptivePostureShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.appUpdateController, widget.appUpdateController)) {
      _bindAppUpdateControllerListener();
    }
    if (oldWidget.enableStartupUpdateAutoCheckInTests !=
        widget.enableStartupUpdateAutoCheckInTests) {
      _evaluateStartupSilentUpdateSchedule();
    }
  }

  void _bindAppUpdateControllerListener() {
    final AppUpdateController target = appUpdateController;
    if (identical(_listeningAppUpdateController, target)) {
      return;
    }
    _listeningAppUpdateController?.removeListener(_onAppUpdateControllerChanged);
    _listeningAppUpdateController = target;
    target.addListener(_onAppUpdateControllerChanged);
  }

  void _onAppUpdateControllerChanged() {
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  void _rebindStartupSilentUpdateWatchers() {
    _updateScopeSub?.cancel();
    _updateAppLockSub?.cancel();
    try {
      final ActiveScopeCubit scopeCubit = context.read<ActiveScopeCubit>();
      _updateScopeSub = scopeCubit.stream.listen((_) {
        _evaluateStartupSilentUpdateSchedule();
      });
    } on Object {
      _updateScopeSub = null;
    }
    final AppLockController? lockCtrl = _tryReadAppLock(context);
    if (lockCtrl != null) {
      _updateAppLockSub = lockCtrl.stream.listen((_) {
        _evaluateStartupSilentUpdateSchedule();
      });
    }
    _evaluateStartupSilentUpdateSchedule();
  }

  void _evaluateStartupSilentUpdateSchedule() {
    if (!mounted) {
      return;
    }
    final bool inFlutterTestBinding = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');
    if (inFlutterTestBinding && !widget.enableStartupUpdateAutoCheckInTests) {
      return;
    }

    bool isAuthenticated = false;
    try {
      isAuthenticated =
          context.read<ActiveScopeCubit>().state.snapshot.hasAuthenticatedSession;
    } on Object {
      isAuthenticated = false;
    }
    if (!isAuthenticated) {
      _startupUpdateAutoCheckTimer?.cancel();
      _startupUpdateAutoCheckTimer = null;
      _hasCompletedSessionSilentUpdateCheck = false;
      return;
    }

    final AppLockController? lockCtrl = _tryReadAppLock(context);
    final bool isUnlocked = lockCtrl == null || !lockCtrl.state.isLocked;
    if (!isUnlocked) {
      _startupUpdateAutoCheckTimer?.cancel();
      _startupUpdateAutoCheckTimer = null;
      return;
    }

    if (_hasCompletedSessionSilentUpdateCheck ||
        _startupUpdateAutoCheckTimer != null) {
      return;
    }

    _startupUpdateAutoCheckTimer = Timer(
      const Duration(seconds: 3),
      () async {
        _startupUpdateAutoCheckTimer = null;
        if (!mounted) {
          return;
        }
        bool stillAuthed = false;
        try {
          stillAuthed = context
              .read<ActiveScopeCubit>()
              .state
              .snapshot
              .hasAuthenticatedSession;
        } on Object {
          stillAuthed = false;
        }
        final AppLockController? currentLock = _tryReadAppLock(context);
        final bool stillUnlocked =
            currentLock == null || !currentLock.state.isLocked;
        if (!stillAuthed || !stillUnlocked) {
          return;
        }
        _hasCompletedSessionSilentUpdateCheck = true;
        final AppUpdateCheckDecision decision =
            await appUpdateController.checkForUpdate(manual: false);
        if (!mounted) {
          return;
        }
        if (decision.hasUpdate && decision.shouldPresentModal) {
          setState(() {
            _isQuickActionMenuOpen = false;
            _isBookSwitcherOpen = false;
            _isSettingsHubOpen = false;
            _isAccountSwitcherOpen = false;
          });
        }
      },
    );
  }

  /// 设置中心手动实时检查更新入口（永远绕过节流，已是最新版时 Toast 提示 v2.0.2，有新版立即拉起面板）。
  Future<void> triggerManualUpdateCheck(BuildContext context) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppUpdateCheckDecision decision =
        await appUpdateController.checkForUpdate(manual: true);
    if (!mounted) {
      return;
    }
    if (!decision.isSucceeded) {
      toastController.show(
        l10n.t('app.updater_check_failed_toast'),
        severity: MaskedToastSeverity.warning,
      );
      return;
    }
    if (!decision.hasUpdate) {
      toastController.show(
        l10n.t(
          'app.updater_already_latest_toast',
          <String, Object?>{'version': decision.localVersion},
        ),
        severity: MaskedToastSeverity.success,
      );
      return;
    }
    setState(() {
      _isSettingsHubOpen = false;
      _isBookSwitcherOpen = false;
      _isAccountSwitcherOpen = false;
      _isQuickActionMenuOpen = false;
    });
    appUpdateController.presentUpdateModal();
  }

  @override
  void dispose() {
    _startupUpdateAutoCheckTimer?.cancel();
    _startupUpdateAutoCheckTimer = null;
    _updateScopeSub?.cancel();
    _updateAppLockSub?.cancel();
    _listeningAppUpdateController?.removeListener(_onAppUpdateControllerChanged);
    _listeningAppUpdateController = null;
    _ownedAppUpdateController?.dispose();
    _settingsHubScrollController?.dispose();
    _settingsHubScrollController = null;
    _previewSettingsHubScrollController?.dispose();
    _previewSettingsHubScrollController = null;
    _primaryPageController.dispose();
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

  void _dismissActiveReceiptBanner() {
    if (!mounted) {
      return;
    }
    _tryReadReceiptOwner(context)?.dismiss();
  }

  void openEditorSheet() {
    _dismissActiveReceiptBanner();
    final State<StatefulWidget>? hostState =
        controllers.stableEditorHostKey.currentState;
    if (hostState is StableEditorHostState) {
      hostState.resetKeypadExpandedForSession();
    }
    if (mounted) {
      // 【工程约束 / 防误报】仅在已认证非访客且尚未完成账户快照加载（!accountsLoaded && !isLoadingMetadata）时触发自愈拉取：
      // 既能兜底冷启动弱网超时后的再次唤起，又严格保护 0 账户账本（accountsLoaded == true）与访客只读态（G-M3-05）零多余发包。
      final QuickAddCubit qa = _resolveQuickAddCubit(context);
      final RequestScopeSnapshot snap = qa.activeScopeCubit.state.snapshot;
      if (snap.hasAuthenticatedSession &&
          qa.activeScopeCubit.state.groupRole != GroupRole.visitor &&
          (snap.bookId ?? 0) > 0 &&
          !qa.state.accountsLoaded &&
          !qa.state.isLoadingMetadata) {
        unawaited(qa.refreshBookAndGroupMetadata());
      }
    }
    setState(() {
      _isQuickActionMenuOpen = false;
      _isModalEditorOpen = true;
    });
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
    _dismissActiveReceiptBanner();
    setState(() {
      _isQuickActionMenuOpen = false;
      _isBookSwitcherOpen = false;
      _isSettingsHubOpen = false;
      _isAccountSwitcherOpen = false;
      _isAdaptiveDialogOpen = true;
    });
  }

  void closeAdaptiveModal() {
    if (_isAdaptiveDialogOpen) {
      setState(() => _isAdaptiveDialogOpen = false);
    }
  }

  void openBookSwitcherSheet() {
    _dismissActiveReceiptBanner();
    setState(() {
      _isQuickActionMenuOpen = false;
      _isSettingsHubOpen = false;
      _isAccountSwitcherOpen = false;
      _isAdaptiveDialogOpen = false;
      _isBookSwitcherOpen = true;
    });
    if (mounted) {
      unawaited(_resolveGroupsBooksCubit(context).ensureSwitcherGroupsLoaded());
    }
  }

  void closeBookSwitcherSheet() {
    if (_isBookSwitcherOpen) {
      setState(() => _isBookSwitcherOpen = false);
    }
  }

  ScrollController _ensureActiveSettingsHubScrollController() {
    final ScrollController? existing = _settingsHubScrollController;
    if (existing != null) {
      return existing;
    }
    final ScrollController created = ScrollController(
      initialScrollOffset: _savedSettingsHubScrollOffset,
    );
    created.addListener(() {
      if (created.hasClients) {
        _savedSettingsHubScrollOffset = created.offset;
      }
    });
    _settingsHubScrollController = created;
    return created;
  }

  void _recreateSettingsHubScrollControllerAtSavedOffset() {
    _settingsHubScrollController?.dispose();
    final ScrollController created = ScrollController(
      initialScrollOffset: _savedSettingsHubScrollOffset,
    );
    created.addListener(() {
      if (created.hasClients) {
        _savedSettingsHubScrollOffset = created.offset;
      }
    });
    _settingsHubScrollController = created;
  }

  ScrollController _ensurePreviewSettingsHubScrollController() {
    final ScrollController? existing = _previewSettingsHubScrollController;
    if (existing != null) {
      if (existing.hasClients &&
          (existing.offset - _savedSettingsHubScrollOffset).abs() > 0.5) {
        existing.jumpTo(
          _savedSettingsHubScrollOffset.clamp(
            0.0,
            existing.position.maxScrollExtent,
          ),
        );
      }
      return existing;
    }
    final ScrollController created = ScrollController(
      initialScrollOffset: _savedSettingsHubScrollOffset,
    );
    _previewSettingsHubScrollController = created;
    return created;
  }

  void _captureSettingsHubOriginBeforePush() {
    if (_isSettingsHubOpen) {
      final ScrollController? ctrl = _settingsHubScrollController;
      if (ctrl != null && ctrl.hasClients) {
        _savedSettingsHubScrollOffset = ctrl.offset;
      }
      _subViewOriginModal = ShellOriginModalKind.settingsHub;
      _previewSettingsHubScrollController?.dispose();
      _previewSettingsHubScrollController = null;
    } else if (_activeSubView == ShellSecondarySubView.none) {
      _subViewOriginModal = ShellOriginModalKind.none;
    }
  }

  void _recordFeatureSubViewTelemetry(ShellSecondarySubView target) {
    switch (target) {
      case ShellSecondarySubView.financeOrdersCenter:
        TelemetryCounterAccumulator.record(
          TelemetryEventKeys.featureFinanceOrders,
        );
      case ShellSecondarySubView.goodsKeeperCenter:
        TelemetryCounterAccumulator.record(
          TelemetryEventKeys.featureGoodsKeeper,
        );
      case ShellSecondarySubView.recurringBillsCenter:
        TelemetryCounterAccumulator.record(
          TelemetryEventKeys.featureRecurringBills,
        );
      case ShellSecondarySubView.currenciesCenter:
        TelemetryCounterAccumulator.record(
          TelemetryEventKeys.featureFxCurrencies,
        );
      default:
        break;
    }
  }

  void openSettingsHubSheet({bool preserveScrollOffset = false}) {
    _dismissActiveReceiptBanner();
    if (!preserveScrollOffset) {
      _savedSettingsHubScrollOffset = 0.0;
    }
    _recreateSettingsHubScrollControllerAtSavedOffset();
    setState(() {
      _isQuickActionMenuOpen = false;
      _isBookSwitcherOpen = false;
      _isAccountSwitcherOpen = false;
      _isAdaptiveDialogOpen = false;
      _isSettingsHubOpen = true;
    });
  }

  void closeSettingsHubSheet() {
    if (_isSettingsHubOpen) {
      _savedSettingsHubScrollOffset = 0.0;
      _subViewOriginModal = ShellOriginModalKind.none;
      setState(() => _isSettingsHubOpen = false);
    }
  }

  void openAccountSwitcherSheet() {
    _dismissActiveReceiptBanner();
    setState(() {
      _isQuickActionMenuOpen = false;
      _isBookSwitcherOpen = false;
      _isSettingsHubOpen = false;
      _isAdaptiveDialogOpen = false;
      _isAccountSwitcherOpen = true;
    });
  }

  void closeAccountSwitcherSheet() {
    if (_isAccountSwitcherOpen) {
      setState(() => _isAccountSwitcherOpen = false);
    }
  }

  void toggleQuickActionMenu() {
    _dismissActiveReceiptBanner();
    setState(() {
      _isQuickActionMenuOpen = !_isQuickActionMenuOpen;
    });
  }

  void closeQuickActionMenu() {
    if (_isQuickActionMenuOpen) {
      setState(() => _isQuickActionMenuOpen = false);
    }
  }

  /// 【UI-P6A 规格 1.1】总览 0 账户新手引导卡与记账台 0 账户闭环直通统一新建回填入口。
  Future<void> _handleCreateFirstAccountFromStage(
    BuildContext context, {
    bool forTransferTarget = false,
  }) async {
    final AccountsCubit accCubit = _resolveAccountsCubit(context);
    final QuickAddCubit qaCubit = _resolveQuickAddCubit(context);
    final DashboardCubit dashCubit = _resolveDashboardCubit(context);
    final BillsStreamCubit billsCubit = _resolveBillsStreamCubit(context);
    final FortuneAccountVo? created =
        await AccountsCenterView.showCreateAccountModalSheet(
      context: context,
      cubit: accCubit,
    );
    if (!mounted || created == null) {
      return;
    }
    await qaCubit.reloadAccountsAndSelectCreated(
      createdAccountId: created.accountId,
      asTransferTarget: forTransferTarget,
    );
    unawaited(dashCubit.refreshAllParallel());
    unawaited(billsCubit.warmupFilterDictionaries());
  }

  void toggleThreeColumnRightPane() {
    setState(() {
      _isThreeColumnRightCollapsed = !_isThreeColumnRightCollapsed;
    });
  }

  void _applySubViewTransition(
    ShellSecondarySubView next, {
    required bool resetHistoryFromTopEntry,
  }) {
    if (next == ShellSecondarySubView.none || resetHistoryFromTopEntry) {
      _subViewHistory.clear();
    } else if (_activeSubView != ShellSecondarySubView.none &&
        _activeSubView != next) {
      if (_subViewHistory.isEmpty || _subViewHistory.last != _activeSubView) {
        _subViewHistory.add(_activeSubView);
      }
    }
    _activeSubView = next;
  }

  void _popSubViewOrReturnToMainStage() {
    _dismissActiveReceiptBanner();
    setState(() {
      if (_subViewHistory.isNotEmpty) {
        _activeSubView = _subViewHistory.removeLast();
      } else {
        _activeSubView = ShellSecondarySubView.none;
        if (_subViewOriginModal == ShellOriginModalKind.settingsHub) {
          _subViewOriginModal = ShellOriginModalKind.none;
          _recreateSettingsHubScrollControllerAtSavedOffset();
          _isQuickActionMenuOpen = false;
          _isBookSwitcherOpen = false;
          _isAccountSwitcherOpen = false;
          _isAdaptiveDialogOpen = false;
          _isSettingsHubOpen = true;
        }
      }
    });
  }

  bool _hasOpenInnerSubViewSheetOrWizard(BuildContext context) {
    final PostureMetrics posture =
        PostureMetrics.fromMediaQuery(MediaQuery.of(context));
    if (_activeSubView == ShellSecondarySubView.groupsBooksGovernance &&
        _resolveGroupsBooksCubit(context).handleSystemBack()) {
      return true;
    }
    if (_activeSubView == ShellSecondarySubView.accountsCenter) {
      final AccountsCubit acc = _resolveAccountsCubit(context);
      if (acc.state.editorMode != AccountEditorMode.hidden) {
        acc.closeAccountForm();
        return true;
      }
      if (acc.state.isRecycleBinOpen) {
        acc.toggleRecycleBinSection();
        return true;
      }
    }
    if (_activeSubView == ShellSecondarySubView.financeOrdersCenter) {
      final FinanceOrdersCubit foc = _resolveFinanceOrdersCubit(context);
      if (foc.state.isOrderFormSheetOpen) {
        foc.closeOrderFormSheet();
        return true;
      }
      if (foc.state.isReconciliationWorkbenchOpen) {
        foc.closeReconciliationWorkbench();
        return true;
      }
      if (posture.viewportSize.width < 840.0 &&
          foc.state.selectedOrderId != null) {
        foc.clearSelectedOrder();
        return true;
      }
    }
    if (_activeSubView == ShellSecondarySubView.goodsKeeperCenter) {
      final GoodsKeeperCubit gkc = _resolveGoodsKeeperCubit(context);
      if (gkc.state.form.isOpen) {
        gkc.closeForm();
        return true;
      }
    }
    if (_activeSubView == ShellSecondarySubView.recurringBillsCenter) {
      final RecurringBillsCubit rbc = _resolveRecurringBillsCubit(context);
      if (rbc.state.form.isOpen) {
        rbc.closeWizard();
        return true;
      }
      if (rbc.state.selectedLogRuleId != null) {
        rbc.closeLogsPanel();
        return true;
      }
    }
    return false;
  }

  void _handleTopBarSubViewBackTap() {
    if (!mounted) {
      return;
    }
    if (_hasOpenInnerSubViewSheetOrWizard(context)) {
      return;
    }
    final HigInteractiveCupertinoPopStackState? popStack =
        _interactivePopStackKey.currentState;
    if (popStack != null) {
      popStack.animatePopOut();
    } else {
      _popSubViewOrReturnToMainStage();
    }
  }

  void _handleSettingsHubConfirmedSafeLogout(BuildContext context) {
    setState(() {
      _isSettingsHubOpen = false;
      _isBookSwitcherOpen = false;
      _isQuickActionMenuOpen = false;
      _subViewHistory.clear();
      _activeSubView = ShellSecondarySubView.none;
    });
    if (widget.onSafeLogout != null) {
      widget.onSafeLogout!();
    } else {
      context.read<ActiveScopeCubit>().invalidateSessionEpoch(reason: 'USER_LOGOUT');
    }
  }

  void openBillImportExportCenter(BuildContext context) {
    _dismissActiveReceiptBanner();
    final BillsStreamCubit billsCubit = _resolveBillsStreamCubit(context);
    final BillImportExportCubit ieCubit = _resolveBillImportExportCubit(context);
    ieCubit.syncExportFilter(billsCubit.state.filter);
    final bool fromTopOverlay = _isSettingsHubOpen || _isBookSwitcherOpen;
    _captureSettingsHubOriginBeforePush();
    setState(() {
      _isSettingsHubOpen = false;
      _isBookSwitcherOpen = false;
      _applySubViewTransition(
        ShellSecondarySubView.billImportExportCenter,
        resetHistoryFromTopEntry:
            fromTopOverlay || _activeSubView == ShellSecondarySubView.none,
      );
    });
  }

  void showSecondarySubView(
    ShellSecondarySubView target, {
    bool forceResetHistory = false,
  }) {
    _dismissActiveReceiptBanner();
    final bool fromTopOverlay =
        forceResetHistory || _isSettingsHubOpen || _isBookSwitcherOpen;
    _captureSettingsHubOriginBeforePush();
    final ShellSecondarySubView next = (!fromTopOverlay &&
            _activeSubView == target &&
            _subViewHistory.isEmpty)
        ? ShellSecondarySubView.none
        : target;
    if (next != ShellSecondarySubView.none) {
      _recordFeatureSubViewTelemetry(next);
    } else {
      _subViewOriginModal = ShellOriginModalKind.none;
    }
    setState(() {
      _isSettingsHubOpen = false;
      _isBookSwitcherOpen = false;
      _isQuickActionMenuOpen = false;
      _applySubViewTransition(
        next,
        resetHistoryFromTopEntry:
            fromTopOverlay || _activeSubView == ShellSecondarySubView.none,
      );
    });
    if (next == ShellSecondarySubView.currenciesCenter && mounted) {
      unawaited(_resolveCurrenciesCubit(context).loadRates());
    }
  }

  void openBusinessModal(
    BuildContext context,
    BusinessModalKind kind, {
    Object? payload,
  }) {
    _dismissActiveReceiptBanner();
    setState(() {
      _isSettingsHubOpen = false;
      _isBookSwitcherOpen = false;
      _isQuickActionMenuOpen = false;
      _isAdaptiveDialogOpen = false;
    });
    context.read<BusinessModalHostCubit>().openModal(kind, payload: payload);
  }

  void _syncPrimaryPageControllerToIndex(int index) {
    if (_primaryPageController.positions.length != 1 ||
        !_primaryPageController.position.haveDimensions ||
        index < 0 ||
        index > 3) {
      return;
    }
    final double current =
        _primaryPageController.page ?? _selectedNavIndex.toDouble();
    if ((current - index).abs() < 0.001) {
      return;
    }
    _isProgrammaticPageJump = true;
    try {
      _primaryPageController.jumpToPage(index);
    } finally {
      _isProgrammaticPageJump = false;
    }
  }

  void _handlePrimaryPageSwiped(int nextIndex) {
    if (_isProgrammaticPageJump || nextIndex == _selectedNavIndex) {
      return;
    }
    TelemetryCounterAccumulator.record(
      TelemetryEventKeys.gestureTabPageSwipe,
    );
    _dismissActiveReceiptBanner();
    setState(() {
      _selectedNavIndex = nextIndex;
      _isQuickActionMenuOpen = false;
    });
    widget.onNavigateIndex?.call(nextIndex);
  }

  void _selectNav(int index) {
    _dismissActiveReceiptBanner();
    setState(() {
      _selectedNavIndex = index;
      _subViewHistory.clear();
      _activeSubView = ShellSecondarySubView.none;
      _subViewOriginModal = ShellOriginModalKind.none;
      _isQuickActionMenuOpen = false;
    });
    _syncPrimaryPageControllerToIndex(index);
    widget.onNavigateIndex?.call(index);
  }

  /// 【P0-3】自适应外壳确定性 LIFO 系统返回键与边缘滑动返回拦截：
  /// 单据分录回执详情 -> 16 类业务弹窗 -> 外壳面板 -> 快捷记账气泡 -> 非驻留记账抽屉（排除三栏右常驻面板）-> 子页内部编辑/详情 -> 二级子页退回主舞台。
  bool handleSystemBack() {
    if (!mounted) {
      return false;
    }
    final QuickAddCubit qa = _resolveQuickAddCubit(context);
    if (qa.state.inspectedReceiptDetailBill != null) {
      qa.closeInspectedReceiptDetail();
      return true;
    }
    final BusinessModalHostCubit? modalHost = _tryReadModalHost(context);
    if (modalHost != null && modalHost.state.isOpen) {
      modalHost.closeModal();
      return true;
    }
    if (appUpdateController.isModalVisible) {
      if (!appUpdateController.isForceUpdate) {
        unawaited(appUpdateController.closeUpdateModal());
      }
      return true;
    }
    if (_isAdaptiveDialogOpen) {
      closeAdaptiveModal();
      return true;
    }
    if (_isBookSwitcherOpen) {
      closeBookSwitcherSheet();
      return true;
    }
    if (_isAccountSwitcherOpen) {
      closeAccountSwitcherSheet();
      return true;
    }
    if (_isSettingsHubOpen) {
      closeSettingsHubSheet();
      return true;
    }
    if (_isQuickActionMenuOpen) {
      closeQuickActionMenu();
      return true;
    }
    final PostureMetrics posture =
        PostureMetrics.fromMediaQuery(MediaQuery.of(context));
    if (!posture.isEditorAlwaysResident && _isModalEditorOpen) {
      closeEditorSheet();
      return true;
    }

    if (_activeSubView == ShellSecondarySubView.none && _selectedNavIndex == 1) {
      final BillsStreamCubit bc = _resolveBillsStreamCubit(context);
      if (bc.state.isFilterPanelExpanded) {
        bc.toggleFilterPanelExpanded();
        return true;
      }
    }

    // 二级子页或资产三段页签内部的表单/详情回退
    if (_activeSubView == ShellSecondarySubView.groupsBooksGovernance &&
        _resolveGroupsBooksCubit(context).handleSystemBack()) {
      return true;
    }
    final bool onAccounts =
        _activeSubView == ShellSecondarySubView.accountsCenter ||
            (_activeSubView == ShellSecondarySubView.none &&
                _selectedNavIndex == 2 &&
                _assetsTabSegmentIndex == 0);
    if (onAccounts) {
      final AccountsCubit acc = _resolveAccountsCubit(context);
      if (acc.state.editorMode != AccountEditorMode.hidden) {
        acc.closeAccountForm();
        return true;
      }
      if (acc.state.isRecycleBinOpen) {
        acc.toggleRecycleBinSection();
        return true;
      }
    }
    final bool onOrders =
        _activeSubView == ShellSecondarySubView.financeOrdersCenter ||
            (_activeSubView == ShellSecondarySubView.none &&
                _selectedNavIndex == 2 &&
                _assetsTabSegmentIndex == 1);
    if (onOrders) {
      final FinanceOrdersCubit foc = _resolveFinanceOrdersCubit(context);
      if (foc.state.isOrderFormSheetOpen) {
        foc.closeOrderFormSheet();
        return true;
      }
      if (foc.state.isReconciliationWorkbenchOpen) {
        foc.closeReconciliationWorkbench();
        return true;
      }
      if (posture.viewportSize.width < 840.0 &&
          foc.state.selectedOrderId != null) {
        foc.clearSelectedOrder();
        return true;
      }
    }
    final bool onGoods =
        _activeSubView == ShellSecondarySubView.goodsKeeperCenter ||
            (_activeSubView == ShellSecondarySubView.none &&
                _selectedNavIndex == 2 &&
                _assetsTabSegmentIndex == 2);
    if (onGoods) {
      final GoodsKeeperCubit gkc = _resolveGoodsKeeperCubit(context);
      if (gkc.state.form.isOpen) {
        gkc.closeForm();
        return true;
      }
    }
    if (_activeSubView == ShellSecondarySubView.recurringBillsCenter) {
      final RecurringBillsCubit rbc = _resolveRecurringBillsCubit(context);
      if (rbc.state.form.isOpen) {
        rbc.closeWizard();
        return true;
      }
      if (rbc.state.selectedLogRuleId != null) {
        rbc.closeLogsPanel();
        return true;
      }
    }

    if (_activeSubView != ShellSecondarySubView.none) {
      _popSubViewOrReturnToMainStage();
      return true;
    }
    return false;
  }

  void _handleQuickAddOrbPrimaryTap({
    required BuildContext context,
    required bool isVisitorReadOnly,
    required PostureMetrics posture,
  }) {
    if (isVisitorReadOnly) {
      toastController.show(
        context.t('app.s_60eb53f8'),
      );
      return;
    }
    if (posture.layoutProfile == LayoutProfile.tabletThreeColumnWorkspace &&
        _isThreeColumnRightCollapsed) {
      setState(() => _isThreeColumnRightCollapsed = false);
      return;
    }
    openEditorSheet();
  }

  Future<void> _handleOrbQuickActionSelection(
    BuildContext context,
    QuickAddOrbShortcutAction action,
  ) async {
    closeQuickActionMenu();
    final QuickAddCubit qa = _resolveQuickAddCubit(context);
    switch (action) {
      case QuickAddOrbShortcutAction.expense:
        await qa.enterCleanCreate();
        if (mounted) {
          openEditorSheet();
        }
      case QuickAddOrbShortcutAction.income:
        await qa.enterCleanCreate(billType: 2);
        if (mounted) {
          openEditorSheet();
        }
      case QuickAddOrbShortcutAction.transfer:
        await qa.enterCleanCreate(billType: 3);
        if (mounted) {
          openEditorSheet();
        }
      case QuickAddOrbShortcutAction.orderEntry:
        await qa.enterCleanCreate();
        if (!qa.state.isOrderPickerExpanded) {
          await qa.toggleUnboundOrderPicker();
        }
        if (mounted) {
          openEditorSheet();
        }
      case QuickAddOrbShortcutAction.balanceAdjust:
        final AccountsCubit accCubit = _resolveAccountsCubit(context);
        if (accCubit.state.activeAccounts.isNotEmpty) {
          accCubit.openBalanceAdjustModal();
        } else {
          openAdaptiveModal();
        }
    }
  }

  String _resolveActiveGroupName(
    ActiveScopeState scopeState,
    GroupsBooksGovernanceState groupsState,
    AppLocalizations l10n,
  ) {
    final int? targetGroupId = scopeState.snapshot.groupId;
    if (targetGroupId != null && targetGroupId > 0) {
      for (final FortuneGroupDetailVo g in groupsState.groups) {
        if (g.groupId == targetGroupId && g.groupName.trim().isNotEmpty) {
          return g.groupName.trim();
        }
      }
    }
    final FortuneGroupDetailVo? grp = groupsState.selectedGroup;
    if (grp != null && grp.groupName.trim().isNotEmpty) {
      return grp.groupName.trim();
    }
    if (scopeState.activeGroupName.trim().isNotEmpty) {
      return scopeState.activeGroupName.trim();
    }
    return scopeState.snapshot.hasAuthenticatedSession
        ? l10n.loadingGroupPlaceholder
        : l10n.defaultGroupPlaceholder;
  }

  String _resolveActiveBookName(
    ActiveScopeState scopeState,
    GroupsBooksGovernanceState groupsState,
    AppLocalizations l10n,
  ) {
    final int? targetBookId = scopeState.snapshot.bookId;
    if (targetBookId != null && targetBookId > 0) {
      for (final FortuneBookDetailVo b in groupsState.activeBooks) {
        if (b.bookId == targetBookId && b.bookName.trim().isNotEmpty) {
          return b.bookName.trim();
        }
      }
      for (final FortuneBookDetailVo b in groupsState.enabledBooksInGroup) {
        if (b.bookId == targetBookId && b.bookName.trim().isNotEmpty) {
          return b.bookName.trim();
        }
      }
    }
    if (scopeState.activeBookName.trim().isNotEmpty) {
      return scopeState.activeBookName.trim();
    }
    final FortuneGroupDetailVo? grp = groupsState.selectedGroup;
    if (grp != null && grp.defaultBookName.trim().isNotEmpty) {
      return grp.defaultBookName.trim();
    }
    if (groupsState.activeBooks.isNotEmpty &&
        groupsState.activeBooks.first.bookName.trim().isNotEmpty) {
      return groupsState.activeBooks.first.bookName.trim();
    }
    return scopeState.snapshot.hasAuthenticatedSession
        ? l10n.loadingBookPlaceholder
        : l10n.parentingDedicatedBook;
  }

  String _resolveAvatarUrl(ActiveScopeState scopeState) {
    final String rawAvatar = scopeState.currentUser?.userInfo.avatar ?? '';
    return HttpsOnlyEndpointGuard.resolveAvatarUrl(
      rawAvatar: rawAvatar,
      serverBaseUrl: scopeState.snapshot.serverId,
      apiPathPrefix: scopeState.snapshot.apiPrefix,
    );
  }

  String _resolveAvatarInitial(
    ActiveScopeState scopeState,
    AppLocalizations l10n,
  ) {
    final UserDto? u = scopeState.currentUser?.userInfo;
    final String nick = u?.nickname.trim() ?? '';
    if (nick.isNotEmpty) {
      return String.fromCharCode(nick.runes.first).toUpperCase();
    }
    final String uname =
        (u?.username.trim().isNotEmpty == true ? u!.username : scopeState.username)
            .trim();
    if (uname.isNotEmpty) {
      return String.fromCharCode(uname.runes.first).toUpperCase();
    }
    return l10n.t('shell.avatar_initial_fallback');
  }

  String _resolveUserDisplayName(
    ActiveScopeState scopeState,
    AppLocalizations l10n,
  ) {
    final UserDto? u = scopeState.currentUser?.userInfo;
    final String nick = u?.nickname.trim() ?? '';
    if (nick.isNotEmpty) {
      return nick;
    }
    final String uname =
        (u?.username.trim().isNotEmpty == true ? u!.username : scopeState.username)
            .trim();
    return uname.isNotEmpty ? uname : l10n.t('shell.current_member_fallback');
  }

  String _resolveRoleSummaryLabel(GroupRole? role, AppLocalizations l10n) {
    final String key = switch (role) {
      GroupRole.owner || null => 'shell.role_badge.owner',
      GroupRole.actor => 'shell.role_badge.actor',
      GroupRole.visitor => 'shell.role_badge.visitor',
    };
    return l10n.t(key);
  }

  String _subViewTitle(ShellSecondarySubView subView, AppLocalizations l10n) {
    if (subView == ShellSecondarySubView.passwordChangeCenter) {
      return BusinessModalKind.pwdChange.titleForLocale(l10n.languageCode);
    }
    final String? key = switch (subView) {
      ShellSecondarySubView.none => null,
      ShellSecondarySubView.userProfileCenter => 'shell.subview.user_profile',
      ShellSecondarySubView.globalPreferencesCenter =>
        'shell.subview.global_preferences',
      ShellSecondarySubView.groupsBooksGovernance =>
        'shell.subview.groups_books',
      ShellSecondarySubView.dictionariesGovernance =>
        'shell.subview.dictionaries',
      ShellSecondarySubView.accountsCenter => 'shell.subview.accounts',
      ShellSecondarySubView.financeOrdersCenter =>
        'shell.subview.finance_orders',
      ShellSecondarySubView.goodsKeeperCenter => 'shell.subview.goods_keeper',
      ShellSecondarySubView.recurringBillsCenter =>
        'shell.subview.recurring_bills',
      ShellSecondarySubView.currenciesCenter => 'shell.subview.currencies',
      ShellSecondarySubView.billImportExportCenter =>
        'shell.subview.bill_import_export',
      ShellSecondarySubView.passwordChangeCenter => null,
      ShellSecondarySubView.diagnosticsAuditCenter =>
        'shell.subview.diagnostics_audit',
    };
    return key == null ? '' : l10n.t(key);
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

    final bool isResidentVisible =
        posture.layoutProfile == LayoutProfile.tabletThreeColumnWorkspace
            ? !_isThreeColumnRightCollapsed
            : posture.isEditorAlwaysResident;
    final bool editorVisible = isResidentVisible || _isModalEditorOpen;
    final bool showEditorScrim =
        !posture.isEditorAlwaysResident && _isModalEditorOpen;

    final double topSafeInset = HigSafeAreaMetrics.topInsetFrom(mq);
    final Rect editorRect = _computeEditorSlotRect(
      posture: posture,
      expandedScale: expandedScale,
      topSafeInset: topSafeInset,
    );

    final QuickAddCubit activeQuickAddCubit = _resolveQuickAddCubit(context);
    final BillStreamCoordinationCubit activeCoordCubit =
        _resolveCoordinationCubit(context);
    final GroupsBooksCubit activeGroupsBooksCubit =
        _resolveGroupsBooksCubit(context);


    final ActiveScopeState scopeState = context.watch<ActiveScopeCubit>().state;
    final GroupsBooksGovernanceState groupsState =
        activeGroupsBooksCubit.state;
    final String activeBookTitle = _resolveActiveBookName(
      scopeState,
      groupsState,
      l10n,
    );
    final bool isAppUpdateSheetOpen =
        appUpdateController.isModalVisible &&
        appUpdateController.manifest != null;
    final bool hasAnyShellSheetOpen = isAppUpdateSheetOpen ||
        _isAdaptiveDialogOpen ||
        _isBookSwitcherOpen ||
        _isSettingsHubOpen ||
        _isAccountSwitcherOpen;

    final BusinessModalHostCubit? activeModalHost = _tryReadModalHost(context);
    final Widget shellScaffold = BlocListener<BillStreamCoordinationCubit,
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
        listener:
            (BuildContext context, BillStreamCoordinationState coord) async {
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
            _resolveFinanceOrdersCubit(context);
            if (_selectedNavIndex != 2 ||
                _assetsTabSegmentIndex != 1 ||
                _activeSubView != ShellSecondarySubView.none) {
              setState(() {
                _subViewHistory.clear();
                _activeSubView = ShellSecondarySubView.none;
                _selectedNavIndex = 2;
                _assetsTabSegmentIndex = 1;
              });
              _syncPrimaryPageControllerToIndex(2);
            }
          }
          final QuickAddLaunchIntent? launchIntent =
              coord.pendingQuickAddIntent;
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
                // Slot 0: 姿态自适应主舞台与导航区（悬浮毛玻璃导航坞 / 折叠双屏左翼胶囊 / 72pt 图标导轨 / 214pt iPadOS 侧边栏）
                Positioned.fill(
                  child: _buildPostureStageAndNavigation(
                    context: context,
                    mq: mq,
                    posture: posture,
                    semantic: semantic,
                    surfaces: surfaces,
                    l10n: l10n,
                  ),
                ),

                // Slot 1: 24pt 物理折痕禁区只读视觉隔离带（零交互控件，0px 跨越）
                if (posture.hingeExclusionRect != null)
                  Positioned.fromRect(
                    key: const ValueKey<String>(
                      'physical_hinge_exclusion_band',
                    ),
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
                      child: HigDismissibleSheetSurface(
                        enabled:
                            editorVisible && !posture.isEditorAlwaysResident,
                        direction: posture.shellSlot ==
                                ShellPostureSlot.p05TabletDualColumn
                            ? HigSheetDismissDirection.right
                            : HigSheetDismissDirection.down,
                        nonHeaderNonScrollTopZoneMaxExtent:
                            posture.layoutProfile == LayoutProfile.phoneCompact
                                ? 220.0
                                : null,
                        onDismiss: closeEditorSheet,
                        child: StableEditorHost(
                        key: controllers.stableEditorHostKey,
                        controllers: controllers,
                        posture: posture,
                        quickAddCubit: activeQuickAddCubit,
                        activeBookTitle: activeBookTitle,
                        isExpandedSheet: _isSheetExpanded93,
                        showCollapseButton: !posture.isEditorAlwaysResident,
                        onCollapseRequested: closeEditorSheet,
                        onCreateFirstAccountRequested: ({
                          required bool forTransferTarget,
                        }) =>
                            _handleCreateFirstAccountFromStage(
                          context,
                          forTransferTarget: forTransferTarget,
                        ),
                        onCommitSubmitted: (DecimalMoney amount) {
                          toastController.show(
                            context.t('app.s_a78d1fd9', <String, Object?>{'p0': amount.toWireFixed2()}),
                            severity: MaskedToastSeverity.success,
                          );
                        },
                        ),
                      ),
                    ),
                  ),
                ),

                // Slot 4A: 折痕安全外壳面板（余额校准演示窗 / 分组与账本快切面板 / 头像设置管理中心）
                if (_isAdaptiveDialogOpen)
                  HigAdaptiveModal(
                    posture: posture,
                    title: context.t('app.s_a6352916'),
                    onClose: closeAdaptiveModal,
                    child: _buildDemoModalBody(semantic, surfaces),
                  )
                else if (_isBookSwitcherOpen)
                  BlocBuilder<GroupsBooksCubit, GroupsBooksGovernanceState>(
                    bloc: activeGroupsBooksCubit,
                    builder: (
                      BuildContext context,
                      GroupsBooksGovernanceState gbState,
                    ) {
                      return HigAdaptiveModal(
                        posture: posture,
                        title: context.t('app.s_b1a593d9'),
                        onClose: closeBookSwitcherSheet,
                        child: HigBookSwitcherModalBody(
                          groups: gbState.groups,
                          activeBooks: gbState.activeBooks,
                          booksByGroupId: gbState.booksByGroupId,
                          loadingGroupBookIds: gbState.loadingGroupBookIds,
                          switchingGroupId: gbState.switchingGroupId,
                          isLoadingGroups: gbState.isSwitcherLoadingGroups,
                          errorMessage: gbState.switcherErrorMessage,
                          onRetryLoadGroups: () => unawaited(
                            activeGroupsBooksCubit.ensureSwitcherGroupsLoaded(),
                          ),
                          onExpandGroupBooks: (FortuneGroupDetailVo g) =>
                              unawaited(
                            activeGroupsBooksCubit
                                .preloadBooksForGroup(g.groupId),
                          ),
                          activeGroupId: scopeState.snapshot.groupId ??
                              gbState.selectedGroupId,
                          activeBookId: scopeState.snapshot.bookId,
                          fallbackGroupName: _resolveActiveGroupName(
                            scopeState,
                            gbState,
                            l10n,
                          ),
                          fallbackBookName: _resolveActiveBookName(
                            scopeState,
                            gbState,
                            l10n,
                          ),
                          fallbackCurrency: scopeState.snapshot.baseCurrency,
                          fallbackRoleLabel: scopeState.groupRole
                                  ?.labelForLocale(context.languageCode) ??
                              context.t('app.s_f22d5ee6'),
                          onSelectGroup: (FortuneGroupDetailVo g) async {
                            final String failMsg = context.t('app.s_3fcc18eb');
                            final bool switched = await activeGroupsBooksCubit
                                .selectAndActivateGroup(g.groupId);
                            if (!mounted) {
                              return;
                            }
                            if (switched) {
                              closeBookSwitcherSheet();
                            } else {
                              toastController.show(
                                failMsg,
                                severity: MaskedToastSeverity.warning,
                              );
                            }
                          },
                          onSelectBook: (FortuneBookDetailVo b) {
                            activeGroupsBooksCubit
                                .activateBookInCurrentGroup(b);
                            closeBookSwitcherSheet();
                          },
                          onSelectBookInGroup: (
                            FortuneGroupDetailVo g,
                            FortuneBookDetailVo b,
                          ) async {
                            final String failMsg = context.t('app.s_5d491813');
                            final bool switched =
                                await activeGroupsBooksCubit.activateBookInGroup(
                              group: g,
                              book: b,
                            );
                            if (!mounted) {
                              return;
                            }
                            if (switched) {
                              closeBookSwitcherSheet();
                            } else {
                              toastController.show(
                                failMsg,
                                severity: MaskedToastSeverity.warning,
                              );
                            }
                          },
                          onOpenGroupsBooksGovernance: () =>
                              showSecondarySubView(
                            ShellSecondarySubView.groupsBooksGovernance,
                          ),
                        ),
                      );
                    },
                  )
                else if (_isSettingsHubOpen)
                  _buildSettingsHubModalOverlay(
                    posture: posture,
                    scopeState: scopeState,
                    scrollController:
                        _ensureActiveSettingsHubScrollController(),
                  )
                else if (_isAccountSwitcherOpen)
                  Builder(
                    builder: (BuildContext swCtx) {
                      final AuthOnboardingCubit? authCubit =
                          _tryResolveAuthOnboardingCubit(swCtx);
                      if (authCubit == null) {
                        return const SizedBox.shrink();
                      }
                      return BlocBuilder<AuthOnboardingCubit,
                          AuthOnboardingState>(
                        bloc: authCubit,
                        builder: (
                          BuildContext ctx2,
                          AuthOnboardingState authState,
                        ) {
                          List<MultiSessionEntry> entries =
                              authState.savedMultiSessions.isNotEmpty
                                  ? authState.savedMultiSessions
                                  : (widget.multiSessionVaultStore
                                          ?.cachedSessions ??
                                      const <MultiSessionEntry>[]);
                          if (entries.isEmpty &&
                              scopeState.snapshot.hasAuthenticatedSession) {
                            final String hostOnly =
                                _formatServerHostForAccountCard(
                              scopeState.snapshot.serverId,
                            );
                            final String fallbackOrigin = hostOnly.isEmpty
                                ? 'https://localhost'
                                : 'https://$hostOnly';
                            final int uid = scopeState.snapshot.userId ?? 1;
                            entries = <MultiSessionEntry>[
                              MultiSessionEntry(
                                profileId: MultiSessionEntry.buildProfileId(
                                  serverOriginUrl: fallbackOrigin,
                                  apiPathPrefix: scopeState.snapshot.apiPrefix,
                                  userId: uid,
                                ),
                                serverOrigin: fallbackOrigin,
                                serverId: scopeState.snapshot.serverId,
                                apiPathPrefix: scopeState.snapshot.apiPrefix,
                                userId: uid,
                                username: scopeState.username,
                                nickname: scopeState.currentUser?.userInfo
                                        .nickname ??
                                    '',
                                jwtToken: 'active',
                                jwtExpiresAtEpochSeconds: 0,
                                groupId: scopeState.snapshot.groupId,
                                groupName: scopeState.activeGroupName,
                                bookId: scopeState.snapshot.bookId,
                                bookName: scopeState.activeBookName,
                                baseCurrency: scopeState.snapshot.baseCurrency,
                                lastActiveAt: '',
                              ),
                            ];
                          }
                          return HigAdaptiveModal(
                            posture: posture,
                            title: ctx2.t('app.account_switcher_sheet_title'),
                            onClose: closeAccountSwitcherSheet,
                            child: HigMultiSessionSwitcherModalBody(
                              sessions: entries,
                              activeServerId: scopeState.snapshot.serverId,
                              activeUserId: scopeState.snapshot.userId,
                              onSelectSession: (MultiSessionEntry target) async {
                                final bool isAlreadyCurrent =
                                    target.serverId.trim().toLowerCase() ==
                                            scopeState.snapshot.serverId
                                                .trim()
                                                .toLowerCase() &&
                                        target.userId ==
                                            scopeState.snapshot.userId;
                                closeAccountSwitcherSheet();
                                if (isAlreadyCurrent) {
                                  return;
                                }
                                final String toastText = ctx2.t(
                                  'app.account_switcher_switched_toast',
                                  <String, Object?>{
                                    'p0': target.displayName,
                                    'p1': target.serverHostDisplay,
                                  },
                                );
                                final bool switched =
                                    await authCubit.switchActiveSession(target);
                                if (!mounted) {
                                  return;
                                }
                                if (switched) {
                                  setState(() {
                                    _subViewHistory.clear();
                                    _activeSubView = ShellSecondarySubView.none;
                                  });
                                  toastController.show(
                                    toastText,
                                    severity: MaskedToastSeverity.success,
                                  );
                                }
                              },
                              onRemoveInactiveSession:
                                  (MultiSessionEntry target) async {
                                final String removedMsg = ctx2.t(
                                  'app.account_switcher_removed_toast',
                                  <String, Object?>{
                                    'p0': target.displayName,
                                    'p1': target.serverHostDisplay,
                                  },
                                );
                                await authCubit
                                    .removeSavedInactiveSession(target);
                                if (mounted) {
                                  toastController.show(removedMsg);
                                }
                              },
                              onAddNewServerOrAccount: () {
                                closeAccountSwitcherSheet();
                                unawaited(
                                  authCubit.beginAddAdditionalAccountFlow(),
                                );
                              },
                            ),
                          );
                        },
                      );
                    },
                  ),

                if (isAppUpdateSheetOpen)
                  HigAppUpdateModalSheet(
                    posture: posture,
                    controller: appUpdateController,
                  ),

                // Slot 4B: 16 类专属业务模态弹窗统一调度层（16/16 严格 1:1 双射）
                if (!hasAnyShellSheetOpen)
                  BusinessModalDispatcher(
                    posture: posture,
                    defaultPasswordChangePayload:
                        widget.defaultPasswordChangePayload,
                  ),

                // Slot 4C: 全局唯一高对比青绿入账回执卡（再记一笔 / 查看此笔流水）
                GlobalUniqueReceiptBanner(
                  posture: posture,
                  quickAddCubit: activeQuickAddCubit,
                  onRecordAnotherRequested: openEditorSheet,
                ),

                // Slot 4D: 待确认单据分录直达详情弹窗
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
    if (activeModalHost == null) {
      return shellScaffold;
    }
    return BlocListener<BusinessModalHostCubit, BusinessModalHostState>(
      bloc: activeModalHost,
      listenWhen: (BusinessModalHostState prev, BusinessModalHostState curr) =>
          curr.isOpen && prev.activeRequest != curr.activeRequest,
      listener: (BuildContext context, BusinessModalHostState _) {
        _dismissActiveReceiptBanner();
      },
      child: shellScaffold,
    );
  }

  Rect _computeEditorSlotRect({
    required PostureMetrics posture,
    required bool expandedScale,
    required double topSafeInset,
  }) {
    final Size vp = posture.viewportSize;
    switch (posture.shellSlot) {
      case ShellPostureSlot.p01CompactPortrait:
        // 【UI-P2 重构 3.1 & UI-P8 修复 1】手机竖屏极速记账抽屉 90% 高屏视口，并硬限最高不超过
        // `screenHeight - topSafeInset - 10.0`，确保抽屉顶缘永远停在 iPhone 灵动岛下方。
        final double h = HigSafeAreaMetrics.cappedSheetHeight(
          viewportHeight: vp.height,
          topSafeInset: topSafeInset,
          desiredRatio: 0.90,
        );
        return Rect.fromLTWH(0.0, vp.height - h, vp.width, h);

      case ShellPostureSlot.p02CompactLandscape:
        final double w = math.min(560.0, vp.width);
        final double left = (vp.width - w) / 2.0;
        final double h = HigSafeAreaMetrics.cappedSheetHeight(
          viewportHeight: vp.height,
          topSafeInset: topSafeInset,
          desiredRatio: 0.92,
        );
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
    required MediaQueryData mq,
    required PostureMetrics posture,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required AppLocalizations l10n,
  }) {
    final AppPreferencesCubit prefsCubit = _resolveAppPreferencesCubit(context);
    final GroupsBooksCubit gbResolved = _resolveGroupsBooksCubit(context);
    final DashboardCubit dashResolved = _resolveDashboardCubit(context);
    final FinanceOrdersCubit ordersResolved = _resolveFinanceOrdersCubit(context);
    final BillsStreamCubit billsResolved = _resolveBillsStreamCubit(context);

    return BlocBuilder<ActiveScopeCubit, ActiveScopeState>(
      builder: (BuildContext context, ActiveScopeState scopeState) {
        return BlocBuilder<AppPreferencesCubit, AppPreferencesState>(
          bloc: prefsCubit,
          builder: (BuildContext context, AppPreferencesState prefsState) {
            return BlocBuilder<GroupsBooksCubit, GroupsBooksGovernanceState>(
              bloc: gbResolved,
              builder: (
                BuildContext context,
                GroupsBooksGovernanceState groupsState,
              ) {
                return BlocBuilder<DashboardCubit, DashboardState>(
                  bloc: dashResolved,
                  builder: (BuildContext context, DashboardState dashState) {
                    return BlocBuilder<FinanceOrdersCubit, FinanceOrdersState>(
                      bloc: ordersResolved,
                      builder: (
                        BuildContext context,
                        FinanceOrdersState ordState,
                      ) {
                        return BlocBuilder<BillsStreamCubit, BillsStreamState>(
                          bloc: billsResolved,
                          builder: (
                            BuildContext context,
                            BillsStreamState billsState,
                          ) {
                            return _buildAssetsModalSheetPresenceBuilder(
                              context: context,
                              ordState: ordState,
                              builder: (bool isAssetsModalSheetOpen) {

    final bool isVisitor = scopeState.groupRole == GroupRole.visitor;
    final int unconfirmedCount = dashState.normalUnconfirmedCount;
    final bool hasUnconfirmedBills = unconfirmedCount > 0;
    final bool hasPendingAssetReview =
        dashState.readyOrderPendingCount > 0 ||
            (ordState.summary?.reviewRequiredCount ?? 0) >
                0;
    final List<String> navLabels = <String>[
      l10n.navDashboard,
      l10n.navBills,
      l10n.navAssets,
      l10n.navInsights,
    ];
    final double topSafe = HigSafeAreaMetrics.topInsetFrom(mq);
    final double bottomSafe = HigSafeAreaMetrics.bottomInsetFrom(mq);
    final double dockBottomOffset = math.max(12.0, bottomSafe + 8.0);
    final bool showBottomFloatingDock =
        _activeSubView == ShellSecondarySubView.none &&
            !(_selectedNavIndex == 1 && billsState.isFilterPanelExpanded) &&
            !isAssetsModalSheetOpen;
    final Color topFrostedFill =
        surfaces.elevatedBarSurface.withValues(alpha: 0.88);

    final bool isPrimarySwipeBlockedByShell = _isAdaptiveDialogOpen ||
        _isBookSwitcherOpen ||
        _isSettingsHubOpen ||
        _isAccountSwitcherOpen ||
        _isQuickActionMenuOpen ||
        (!posture.isEditorAlwaysResident && _isModalEditorOpen) ||
        isAssetsModalSheetOpen ||
        (_selectedNavIndex == 1 && billsState.isFilterPanelExpanded);

    switch (posture.layoutProfile) {
      case LayoutProfile.phoneCompact:
        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Positioned.fill(
              child: _buildActiveStageContent(
                context: context,
                posture: posture,
                semantic: semantic,
                surfaces: surfaces,
                l10n: l10n,
                enablePrimaryTabPageView: true,
                isPrimarySwipeBlockedByShell: isPrimarySwipeBlockedByShell,
              ),
            ),
            if (topSafe > 0.0 && _activeSubView == ShellSecondarySubView.none)
              Positioned(
                top: 0.0,
                left: 0.0,
                right: 0.0,
                height: topSafe + 2.0,
                child: IgnorePointer(
                  child: ClipRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 24.0, sigmaY: 24.0),
                      child: DecoratedBox(
                        key: const ValueKey<String>(
                          'hig_main_stage_top_safe_frosted_bar',
                        ),
                        decoration: BoxDecoration(color: topFrostedFill),
                      ),
                    ),
                  ),
                ),
              ),
            // 【UI-P2 重构 1】底部四栏悬浮主导航胶囊与 52pt 记账球仅在四大一级主舞台根视图渲染；
            // 一旦进入任何带返回动作的二级子页（_activeSubView != none），立即自动收起以防遮挡底部列表与按钮。
            if (showBottomFloatingDock)
              Positioned(
                left: 0.0,
                right: 0.0,
                bottom: 0.0,
                height: dockBottomOffset + 74.0,
                child: IgnorePointer(
                  child: DecoratedBox(
                    key: const ValueKey<String>('shell_bottom_dock_backdrop_shield'),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const <double>[0.0, 0.42, 1.0],
                        colors: <Color>[
                          surfaces.groupedCanvas.withValues(alpha: 0.0),
                          surfaces.groupedCanvas.withValues(alpha: 0.92),
                          surfaces.groupedCanvas,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (showBottomFloatingDock)
              Positioned(
                left: 16.0,
                right: 16.0,
                bottom: dockBottomOffset,
                child: HigFloatingGlassDock(
                  selectedNavIndex: _selectedNavIndex,
                  onSelectNav: _selectNav,
                  hasUnconfirmedBills: hasUnconfirmedBills,
                  hasPendingAssetReview: hasPendingAssetReview,
                  includeActionOrb: true,
                  isVisitorReadOnly: isVisitor,
                  leftHandedMode: prefsState.leftHandedMode,
                  onOrbTap: () => _handleQuickAddOrbPrimaryTap(
                    context: context,
                    isVisitorReadOnly: isVisitor,
                    posture: posture,
                  ),
                  onOrbLongPressOrSecondaryTap: toggleQuickActionMenu,
                  navLabels: navLabels,
                ),
              ),
            if (_activeSubView == ShellSecondarySubView.none &&
                _isQuickActionMenuOpen &&
                !isVisitor)
              Positioned.fill(
                child: HigQuickActionMenuOverlay(
                  leftHandedMode: prefsState.leftHandedMode,
                  bottomOffset: dockBottomOffset + 62.0,
                  onDismiss: closeQuickActionMenu,
                  onSelectAction: (QuickAddOrbShortcutAction act) =>
                      _handleOrbQuickActionSelection(context, act),
                ),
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
                    posture: posture,
                    semantic: semantic,
                    surfaces: surfaces,
                    l10n: l10n,
                  )
                : _buildActiveStageContent(
                    context: context,
                    posture: posture,
                    semantic: semantic,
                    surfaces: surfaces,
                    l10n: l10n,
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
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                Positioned.fill(
                  child: _buildActiveStageContent(
                    context: context,
                    posture: posture,
                    semantic: semantic,
                    surfaces: surfaces,
                    l10n: l10n,
                    enablePrimaryTabPageView: true,
                    isPrimarySwipeBlockedByShell: isPrimarySwipeBlockedByShell,
                  ),
                ),
                if (showBottomFloatingDock)
                  Positioned(
                    left: 0.0,
                    right: 0.0,
                    bottom: 0.0,
                    height: dockBottomOffset + 74.0,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const <double>[0.0, 0.42, 1.0],
                            colors: <Color>[
                              surfaces.groupedCanvas.withValues(alpha: 0.0),
                              surfaces.groupedCanvas.withValues(alpha: 0.92),
                              surfaces.groupedCanvas,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (showBottomFloatingDock)
                  Positioned(
                    left: 12.0,
                    right: 12.0,
                    bottom: dockBottomOffset,
                    child: HigFloatingGlassDock(
                      selectedNavIndex: _selectedNavIndex,
                      onSelectNav: _selectNav,
                      hasUnconfirmedBills: hasUnconfirmedBills,
                      hasPendingAssetReview: hasPendingAssetReview,
                      includeActionOrb: false,
                      isVisitorReadOnly: isVisitor,
                      leftHandedMode: false,
                      onOrbTap: () {},
                      onOrbLongPressOrSecondaryTap: () {},
                      navLabels: navLabels,
                    ),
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
              child: HigCompact72IconRail(
                selectedNavIndex: _selectedNavIndex,
                isDiagnosticsNodeSelected: _activeSubView ==
                    ShellSecondarySubView.diagnosticsAuditCenter,
                hasUnconfirmedBills: hasUnconfirmedBills,
                hasPendingAssetReview: hasPendingAssetReview,
                onQuickAddTap: () => _handleQuickAddOrbPrimaryTap(
                  context: context,
                  isVisitorReadOnly: isVisitor,
                  posture: posture,
                ),
                onSelectPrimaryNav: _selectNav,
                onSelectNodeDiagnostics: () => showSecondarySubView(
                  ShellSecondarySubView.diagnosticsAuditCenter,
                ),
                onOpenBookSwitcher: openBookSwitcherSheet,
                navLabels: navLabels,
              ),
            ),
            Expanded(
              child: _buildActiveStageContent(
                context: context,
                posture: posture,
                semantic: semantic,
                surfaces: surfaces,
                l10n: l10n,
              ),
            ),
          ],
        );

      case LayoutProfile.tabletDualPaneExpandedTree:
        final GroupsBooksCubit gbCubit = _resolveGroupsBooksCubit(context);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              width: 214.0,
              child: HigIpad214Sidebar(
                selectedNavIndex: _selectedNavIndex,
                isServerConnectionSelected: _activeSubView ==
                    ShellSecondarySubView.diagnosticsAuditCenter,
                unconfirmedBillCount: unconfirmedCount,
                hasPendingAssetReview: hasPendingAssetReview,
                isVisitorReadOnly: isVisitor,
                groups: groupsState.groups,
                booksForSelectedGroup: groupsState.activeBooks,
                activeGroupId:
                    scopeState.snapshot.groupId ?? groupsState.selectedGroupId,
                activeBookId: scopeState.snapshot.bookId,
                fallbackGroupName: _resolveActiveGroupName(scopeState, groupsState, l10n),
                fallbackBookName: _resolveActiveBookName(
                  scopeState,
                  groupsState,
                  l10n,
                ),
                fallbackRoleLabel: scopeState.groupRole?.labelForLocale(context.languageCode) ?? context.t('app.s_f22d5ee6'),
                onQuickAddTap: () => _handleQuickAddOrbPrimaryTap(
                  context: context,
                  isVisitorReadOnly: isVisitor,
                  posture: posture,
                ),
                onSelectPrimaryNav: _selectNav,
                onSelectServerConnection: () => showSecondarySubView(
                  ShellSecondarySubView.diagnosticsAuditCenter,
                ),
                onSelectGroup: (FortuneGroupDetailVo g) =>
                    gbCubit.selectAndActivateGroup(g.groupId),
                onSelectBook: gbCubit.activateBookInCurrentGroup,
                onOpenRecurringBills: () => showSecondarySubView(
                  ShellSecondarySubView.recurringBillsCenter,
                ),
                onOpenIncludePolicy: () =>
                    _resolveStatsInsightsCubit(context).openIncludePolicyModal(),
                onOpenSettingsHub: openSettingsHubSheet,
              ),
            ),
            Expanded(
              child: _buildActiveStageContent(
                context: context,
                posture: posture,
                semantic: semantic,
                surfaces: surfaces,
                l10n: l10n,
              ),
            ),
          ],
        );

      case LayoutProfile.tabletThreeColumnWorkspace:
        final GroupsBooksCubit gbCubit = _resolveGroupsBooksCubit(context);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              width: 214.0,
              child: HigIpad214Sidebar(
                selectedNavIndex: _selectedNavIndex,
                isServerConnectionSelected: _activeSubView ==
                    ShellSecondarySubView.diagnosticsAuditCenter,
                unconfirmedBillCount: unconfirmedCount,
                hasPendingAssetReview: hasPendingAssetReview,
                isVisitorReadOnly: isVisitor,
                groups: groupsState.groups,
                booksForSelectedGroup: groupsState.activeBooks,
                activeGroupId:
                    scopeState.snapshot.groupId ?? groupsState.selectedGroupId,
                activeBookId: scopeState.snapshot.bookId,
                fallbackGroupName: _resolveActiveGroupName(scopeState, groupsState, l10n),
                fallbackBookName: _resolveActiveBookName(
                  scopeState,
                  groupsState,
                  l10n,
                ),
                fallbackRoleLabel: scopeState.groupRole?.labelForLocale(context.languageCode) ?? context.t('app.s_f22d5ee6'),
                onQuickAddTap: () => _handleQuickAddOrbPrimaryTap(
                  context: context,
                  isVisitorReadOnly: isVisitor,
                  posture: posture,
                ),
                onSelectPrimaryNav: _selectNav,
                onSelectServerConnection: () => showSecondarySubView(
                  ShellSecondarySubView.diagnosticsAuditCenter,
                ),
                onSelectGroup: (FortuneGroupDetailVo g) =>
                    gbCubit.selectAndActivateGroup(g.groupId),
                onSelectBook: gbCubit.activateBookInCurrentGroup,
                onOpenRecurringBills: () => showSecondarySubView(
                  ShellSecondarySubView.recurringBillsCenter,
                ),
                onOpenIncludePolicy: () =>
                    _resolveStatsInsightsCubit(context).openIncludePolicyModal(),
                onOpenSettingsHub: openSettingsHubSheet,
              ),
            ),
            const SizedBox(width: 16.0),
            Expanded(
              child: _buildActiveStageContent(
                context: context,
                posture: posture,
                semantic: semantic,
                surfaces: surfaces,
                l10n: l10n,
              ),
            ),
            if (!_isThreeColumnRightCollapsed)
              const SizedBox(width: 16.0 + 326.0),
          ],
        );
    }
                              },
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  /// 仅当处于「资产中心」Tab (`_selectedNavIndex == 2`) 时才按需订阅账户与归物表单状态以联动隐藏底部悬浮坞；
  /// 避免在离线冷启动或位于总览/账单页时提前实例化兜底 `GoodsKeeperCubit` 触发无鉴权网络加载。
  Widget _buildAssetsModalSheetPresenceBuilder({
    required BuildContext context,
    required FinanceOrdersState ordState,
    required Widget Function(bool isAssetsModalSheetOpen) builder,
  }) {
    if (_selectedNavIndex != 2) {
      return builder(false);
    }
    final AccountsCubit accResolved = _resolveAccountsCubit(context);
    final GoodsKeeperCubit goodsResolved = _resolveGoodsKeeperCubit(context);
    return BlocBuilder<AccountsCubit, AccountsCenterState>(
      bloc: accResolved,
      builder: (BuildContext context, AccountsCenterState accState) {
        return BlocBuilder<GoodsKeeperCubit, GoodsKeeperState>(
          bloc: goodsResolved,
          builder: (BuildContext context, GoodsKeeperState goodsState) {
            final bool isOpen =
                accState.editorMode != AccountEditorMode.hidden ||
                    ordState.isOrderFormSheetOpen ||
                    goodsState.form.isOpen;
            return builder(isOpen);
          },
        );
      },
    );
  }

  /// 构建主页面或二级子页共享的极简两行 `HigPageHeader`（二级子页自动收口为单层毛玻璃 Cupertino 导航栏）。
  Widget _buildMinimalHigHeader({
    required BuildContext context,
    required PostureMetrics posture,
    required AppLocalizations l10n,
    required String largeTitle,
    bool isSecondarySubView = false,
    Widget? subViewTrailingAction,
    Widget? insightsTrailingTools,
    double hostTopPadding = 12.0,
  }) {
    final bool has214Sidebar =
        posture.layoutProfile == LayoutProfile.tabletDualPaneExpandedTree ||
            posture.layoutProfile == LayoutProfile.tabletThreeColumnWorkspace;
    final bool isTabletTwoCol =
        posture.layoutProfile == LayoutProfile.tabletDualPaneCompactRail ||
            posture.layoutProfile == LayoutProfile.tabletDualPaneExpandedTree;
    final bool isTabletThreeCol =
        posture.layoutProfile == LayoutProfile.tabletThreeColumnWorkspace;

    return BlocBuilder<ActiveScopeCubit, ActiveScopeState>(
      builder: (BuildContext context, ActiveScopeState scopeState) {
        return BlocBuilder<AmountMaskCubit, AmountMaskState>(
          builder: (BuildContext context, AmountMaskState maskState) {
            return BlocBuilder<AppPreferencesCubit, AppPreferencesState>(
              bloc: _resolveAppPreferencesCubit(context),
              builder: (BuildContext context, AppPreferencesState prefsState) {
                return BlocBuilder<GroupsBooksCubit,
                    GroupsBooksGovernanceState>(
                  bloc: _resolveGroupsBooksCubit(context),
                  builder: (
                    BuildContext context,
                    GroupsBooksGovernanceState gbState,
                  ) {
                    return HigPageHeader(
                      largeTitle: largeTitle,
                      groupName: _resolveActiveGroupName(scopeState, gbState, l10n),
                      bookName: _resolveActiveBookName(
                        scopeState,
                        gbState,
                        l10n,
                      ),
                      groupRole: scopeState.groupRole,
                      monthStartDay: prefsState.monthStartDay,
                      baseCurrency: scopeState.snapshot.baseCurrency,
                      hideAmounts: maskState.hideAmounts,
                      avatarInitial: _resolveAvatarInitial(scopeState, l10n),
                      avatarUrl: _resolveAvatarUrl(scopeState),
                      hideBookPill: has214Sidebar,
                      onTapScopePill: openBookSwitcherSheet,
                      onToggleHideAmounts: () =>
                          context.read<AmountMaskCubit>().toggleHideAmounts(),
                      onTapAvatarSettings: openSettingsHubSheet,
                      showSlideOverButton: isTabletTwoCol,
                      onTapSlideOverButton: openEditorSheet,
                      showRightPaneCollapseToggle: isTabletThreeCol,
                      isRightPaneCollapsed: _isThreeColumnRightCollapsed,
                      onToggleRightPaneCollapse: toggleThreeColumnRightPane,
                      isSecondarySubView: isSecondarySubView,
                      onBackFromSubView: isSecondarySubView
                          ? _handleTopBarSubViewBackTap
                          : null,
                      subViewBackLabelOverride: (isSecondarySubView &&
                              _subViewHistory.isEmpty &&
                              _subViewOriginModal ==
                                  ShellOriginModalKind.settingsHub)
                          ? l10n.t('app.header_back_to_settings')
                          : null,
                      subViewBackSemanticsOverride: (isSecondarySubView &&
                              _subViewHistory.isEmpty &&
                              _subViewOriginModal ==
                                  ShellOriginModalKind.settingsHub)
                          ? l10n.t('app.header_back_to_settings_semantics')
                          : null,
                      subViewTrailingAction: subViewTrailingAction,
                      insightsTrailingTools: insightsTrailingTools,
                      hostTopPadding: hostTopPadding,
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  /// 构建锁屏与弹窗联动感知的布尔回调（锁屏或业务模态窗开启时自动禁用主 Tab 滑动与二级页手势返回）。
  Widget _buildGestureEnabledGuard({
    required BuildContext context,
    required bool blockedByShellOverlay,
    required Widget Function(bool gestureEnabled) builder,
  }) {
    final AppLockController? lockCtrl = _tryReadAppLock(context);
    final BusinessModalHostCubit? modalHost = _tryReadModalHost(context);

    Widget wrapModal(bool isAppLocked) {
      if (modalHost == null) {
        return builder(!isAppLocked && !blockedByShellOverlay);
      }
      return BlocBuilder<BusinessModalHostCubit, BusinessModalHostState>(
        bloc: modalHost,
        buildWhen: (BusinessModalHostState p, BusinessModalHostState c) =>
            p.isOpen != c.isOpen,
        builder: (BuildContext context, BusinessModalHostState mState) {
          return builder(
            !isAppLocked && !blockedByShellOverlay && !mState.isOpen,
          );
        },
      );
    }

    if (lockCtrl == null) {
      return wrapModal(false);
    }
    return BlocBuilder<AppLockController, AppLockViewState>(
      bloc: lockCtrl,
      buildWhen: (AppLockViewState p, AppLockViewState c) => p.isLocked != c.isLocked,
      builder: (BuildContext context, AppLockViewState lockState) {
        return wrapModal(lockState.isLocked);
      },
    );
  }

  /// 二级子视图与资产分栏共享顶栏容器（二级子视图直接贴顶渲染单层毛玻璃 Cupertino 导航顶栏，内置 3.0x 安全纵滚保护与右滑返回手势）。
  Widget _buildSubViewWithTopHeader({
    required BuildContext context,
    required PostureMetrics posture,
    required AppLocalizations l10n,
    required String largeTitle,
    required bool isSecondarySubView,
    required Widget child,
    Widget? subViewTrailingAction,
    Widget? insightsTrailingTools,
  }) {
    final Widget body = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double topSafe = HigSafeAreaMetrics.topInsetOf(context);
        final double maxHeaderHeight = constraints.maxHeight.isFinite
            ? math.max(
                96.0 + topSafe,
                constraints.maxHeight * 0.36 + topSafe,
              )
            : (240.0 + topSafe);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeaderHeight),
              child: SingleChildScrollView(
                padding: isSecondarySubView
                    ? EdgeInsets.zero
                    : const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 4.0),
                child: _buildMinimalHigHeader(
                  context: context,
                  posture: posture,
                  l10n: l10n,
                  largeTitle: largeTitle,
                  isSecondarySubView: isSecondarySubView,
                  subViewTrailingAction: subViewTrailingAction,
                  insightsTrailingTools: insightsTrailingTools,
                ),
              ),
            ),
            Expanded(child: child),
          ],
        );
      },
    );

    if (!isSecondarySubView) {
      return body;
    }

    final bool shellSheetBlocked = _isAdaptiveDialogOpen ||
        _isBookSwitcherOpen ||
        _isSettingsHubOpen ||
        _isAccountSwitcherOpen ||
        (!posture.isEditorAlwaysResident && _isModalEditorOpen);

    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final ActiveScopeState scopeState = context.read<ActiveScopeCubit>().state;

    return _buildGestureEnabledGuard(
      context: context,
      blockedByShellOverlay: shellSheetBlocked,
      builder: (bool gestureEnabled) {
        return HigInteractiveCupertinoPopStack(
          key: _interactivePopStackKey,
          enabled: gestureEnabled,
          onCommitPop: _popSubViewOrReturnToMainStage,
          underlayerBuilder: (BuildContext previewCtx) =>
              _buildInteractivePopUnderlayerPreview(
            context: previewCtx,
            posture: posture,
            semantic: semantic,
            surfaces: surfaces,
            l10n: l10n,
            scopeState: scopeState,
          ),
          child: body,
        );
      },
    );
  }

  Widget _buildSettingsHubModalOverlay({
    required PostureMetrics posture,
    required ActiveScopeState scopeState,
    required ScrollController scrollController,
  }) {
    return Builder(
      builder: (BuildContext hubCtx) {
        final AuthOnboardingCubit? authCubit =
            _tryResolveAuthOnboardingCubit(hubCtx);
        Widget buildHubModal(int sessionCount) => HigAdaptiveModal(
              posture: posture,
              title: hubCtx.t('app.s_8342c4bf'),
              bodyScrollController: scrollController,
              onClose: closeSettingsHubSheet,
              child: HigSettingsHubModalBody(
                userDisplayName: _resolveUserDisplayName(
                  scopeState,
                  AppLocalizations.of(hubCtx),
                ),
                roleSummaryLabel: _resolveRoleSummaryLabel(
                  scopeState.groupRole,
                  AppLocalizations.of(hubCtx),
                ),
                currentServerHostLabel: _formatServerHostForAccountCard(
                  scopeState.snapshot.serverId,
                ),
                activeSessionCount: sessionCount < 1 ? 1 : sessionCount,
                onTapAccountSwitcher:
                    authCubit == null ? null : openAccountSwitcherSheet,
                onOpenGroupsBooks: () => showSecondarySubView(
                  ShellSecondarySubView.groupsBooksGovernance,
                ),
                onOpenDictionaries: () => showSecondarySubView(
                  ShellSecondarySubView.dictionariesGovernance,
                ),
                onOpenCurrencies: () => showSecondarySubView(
                  ShellSecondarySubView.currenciesCenter,
                ),
                onOpenRecurringBills: () => showSecondarySubView(
                  ShellSecondarySubView.recurringBillsCenter,
                ),
                onOpenImportExport: () => openBillImportExportCenter(hubCtx),
                onOpenUserProfile: () => showSecondarySubView(
                  ShellSecondarySubView.userProfileCenter,
                ),
                onOpenGlobalPreferences: () => showSecondarySubView(
                  ShellSecondarySubView.globalPreferencesCenter,
                ),
                onOpenPasswordChange: () => showSecondarySubView(
                  ShellSecondarySubView.passwordChangeCenter,
                ),
                onOpenDiagnosticsAudit: () => showSecondarySubView(
                  ShellSecondarySubView.diagnosticsAuditCenter,
                ),
                currentClientVersionLabel: appUpdateController.localVersion,
                availableUpdateVersionLabel:
                    appUpdateController.availableVersion,
                isCheckingForUpdate: appUpdateController.isChecking,
                onCheckForUpdate: () => unawaited(
                  triggerManualUpdateCheck(hubCtx),
                ),
                onSafeLogout: () => _handleSettingsHubConfirmedSafeLogout(
                  hubCtx,
                ),
              ),
            );
        if (authCubit == null) {
          final int fallbackCount =
              widget.multiSessionVaultStore?.cachedSessions.length ?? 1;
          return buildHubModal(fallbackCount > 0 ? fallbackCount : 1);
        }
        return BlocBuilder<AuthOnboardingCubit, AuthOnboardingState>(
          bloc: authCubit,
          buildWhen: (AuthOnboardingState p, AuthOnboardingState c) =>
              p.savedMultiSessions != c.savedMultiSessions,
          builder: (BuildContext ctx2, AuthOnboardingState authState) {
            final int resolvedCount = authState.savedMultiSessions.isNotEmpty
                ? authState.savedMultiSessions.length
                : (widget.multiSessionVaultStore?.cachedSessions.length ?? 0);
            return buildHubModal(resolvedCount);
          },
        );
      },
    );
  }

  Widget _buildInteractivePopUnderlayerPreview({
    required BuildContext context,
    required PostureMetrics posture,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required AppLocalizations l10n,
    required ActiveScopeState scopeState,
  }) {
    final bool returningToSettingsHub = _subViewHistory.isEmpty &&
        _subViewOriginModal == ShellOriginModalKind.settingsHub;
    final Widget baseStage = ColoredBox(
      color: surfaces.groupedCanvas,
      child: _buildPrimaryTabPageByIndex(
        context: context,
        navIndex: _selectedNavIndex,
        posture: posture,
        semantic: semantic,
        surfaces: surfaces,
        l10n: l10n,
      ),
    );
    if (!returningToSettingsHub) {
      return baseStage;
    }
    return Stack(
      key: const ValueKey<String>('hig_pop_underlayer_settings_hub_preview'),
      fit: StackFit.expand,
      children: <Widget>[
        baseStage,
        _buildSettingsHubModalOverlay(
          posture: posture,
          scopeState: scopeState,
          scrollController: _ensurePreviewSettingsHubScrollController(),
        ),
      ],
    );
  }

  Widget _buildActiveStageContent({
    required BuildContext context,
    required PostureMetrics posture,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required AppLocalizations l10n,
    bool enablePrimaryTabPageView = false,
    bool isPrimarySwipeBlockedByShell = false,
  }) {
    switch (_activeSubView) {
      case ShellSecondarySubView.none:
        if (enablePrimaryTabPageView &&
            _selectedNavIndex >= 0 &&
            _selectedNavIndex <= 3) {
          if (!_primaryPageController.hasClients &&
              _primaryPageController.initialPage != _selectedNavIndex) {
            _primaryPageController.dispose();
            _primaryPageController = PageController(
              initialPage: _selectedNavIndex,
            );
          }
          return _buildGestureEnabledGuard(
            context: context,
            blockedByShellOverlay: isPrimarySwipeBlockedByShell,
            builder: (bool swipeEnabled) {
              return PageView.builder(
                key: _primaryTabsPageViewKey,
                controller: _primaryPageController,
                itemCount: 4,
                physics: swipeEnabled
                    ? const PageScrollPhysics()
                    : const NeverScrollableScrollPhysics(),
                onPageChanged: _handlePrimaryPageSwiped,
                itemBuilder: (BuildContext pageCtx, int tabIndex) {
                  return _PrimaryTabKeepAlivePage(
                    key: ValueKey<String>(
                      'shell_primary_tab_keepalive_$tabIndex',
                    ),
                    tabIndex: tabIndex,
                    pageController: _primaryPageController,
                    selectedIndexResolver: () => _selectedNavIndex,
                    child: _buildPrimaryTabPageByIndex(
                      context: pageCtx,
                      navIndex: tabIndex,
                      posture: posture,
                      semantic: semantic,
                      surfaces: surfaces,
                      l10n: l10n,
                    ),
                  );
                },
              );
            },
          );
        }
                return _buildPrimaryTabPageByIndex(
          context: context,
          navIndex: _selectedNavIndex,
          posture: posture,
          semantic: semantic,
          surfaces: surfaces,
          l10n: l10n,
        );

      case ShellSecondarySubView.userProfileCenter:
        return _buildSubViewWithTopHeader(
          context: context,
          posture: posture,
          l10n: l10n,
          largeTitle: _subViewTitle(_activeSubView, l10n),
          isSecondarySubView: true,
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
          posture: posture,
          l10n: l10n,
          largeTitle: _subViewTitle(_activeSubView, l10n),
          isSecondarySubView: true,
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
          posture: posture,
          l10n: l10n,
          largeTitle: _subViewTitle(_activeSubView, l10n),
          isSecondarySubView: true,
          child: GroupsBooksGovernanceView(
            cubit: _resolveGroupsBooksCubit(context),
          ),
        );

      case ShellSecondarySubView.dictionariesGovernance:
        return _buildSubViewWithTopHeader(
          context: context,
          posture: posture,
          l10n: l10n,
          largeTitle: _subViewTitle(_activeSubView, l10n),
          isSecondarySubView: true,
          child: DictionariesGovernanceView(
            cubit: _resolveDictionariesCubit(context),
            onNavigateToBooksRecycleBin: () => showSecondarySubView(
              ShellSecondarySubView.groupsBooksGovernance,
            ),
            onNavigateToAccountsRecycleBin: () => showSecondarySubView(
              ShellSecondarySubView.accountsCenter,
            ),
          ),
        );

      case ShellSecondarySubView.accountsCenter:
        final AccountsCubit accCubit = _resolveAccountsCubit(context);
        return _buildSubViewWithTopHeader(
          context: context,
          posture: posture,
          l10n: l10n,
          largeTitle: _subViewTitle(_activeSubView, l10n),
          isSecondarySubView: true,
          subViewTrailingAction: AccountsCenterView.buildTopBarActions(
            context: context,
            cubit: accCubit,
          ),
          child: AccountsCenterView(
            cubit: accCubit,
            showInlineTopActionBar: false,
          ),
        );

      case ShellSecondarySubView.financeOrdersCenter:
        final FinanceOrdersCubit ordSubCubit = _resolveFinanceOrdersCubit(
          context,
        );
        return _buildSubViewWithTopHeader(
          context: context,
          posture: posture,
          l10n: l10n,
          largeTitle: _subViewTitle(_activeSubView, l10n),
          isSecondarySubView: true,
          subViewTrailingAction: FinanceOrdersScreen.buildTopBarActions(
            context: context,
            cubit: ordSubCubit,
          ),
          child: BlocProvider<FinanceOrdersCubit>.value(
            value: ordSubCubit,
            child: const FinanceOrdersScreen(showInlineTopActionBar: false),
          ),
        );

      case ShellSecondarySubView.goodsKeeperCenter:
        final GoodsKeeperCubit goodsSubCubit = _resolveGoodsKeeperCubit(
          context,
        );
        return _buildSubViewWithTopHeader(
          context: context,
          posture: posture,
          l10n: l10n,
          largeTitle: _subViewTitle(_activeSubView, l10n),
          isSecondarySubView: true,
          subViewTrailingAction: GoodsKeeperScreen.buildTopBarActions(
            context: context,
            cubit: goodsSubCubit,
          ),
          child: GoodsKeeperScreen(
            cubit: goodsSubCubit,
            showInlineTopActionBar: false,
          ),
        );

      case ShellSecondarySubView.recurringBillsCenter:
        final RecurringBillsCubit recSubCubit = _resolveRecurringBillsCubit(
          context,
        );
        return _buildSubViewWithTopHeader(
          context: context,
          posture: posture,
          l10n: l10n,
          largeTitle: _subViewTitle(_activeSubView, l10n),
          isSecondarySubView: true,
          subViewTrailingAction: RecurringBillsScreen.buildTopBarActions(
            context: context,
            cubit: recSubCubit,
          ),
          child: RecurringBillsScreen(
            cubit: recSubCubit,
            showInlineTopActionBar: false,
          ),
        );

      case ShellSecondarySubView.currenciesCenter:
        final AccountsCenterState accState =
            _resolveAccountsCubit(context).state;
        final GroupsBooksGovernanceState gbState =
            _resolveGroupsBooksCubit(context).state;
        final Set<String> relatedFxCodes = <String>{
          for (final FortuneAccountVo a in accState.activeAccounts)
            a.currencyCode,
          for (final FortuneGroupDetailVo g in gbState.groups)
            g.defaultCurrency,
        };
        return _buildSubViewWithTopHeader(
          context: context,
          posture: posture,
          l10n: l10n,
          largeTitle: _subViewTitle(_activeSubView, l10n),
          isSecondarySubView: true,
          child: CurrenciesCenterView(
            cubit: _resolveCurrenciesCubit(context),
            relatedCurrencyCodes: relatedFxCodes,
          ),
        );

      case ShellSecondarySubView.billImportExportCenter:
        return _buildSubViewWithTopHeader(
          context: context,
          posture: posture,
          l10n: l10n,
          largeTitle: _subViewTitle(_activeSubView, l10n),
          isSecondarySubView: true,
          child: BillImportExportCenterView(
            cubit: _resolveBillImportExportCubit(context),
            onBackToBillsStream: () => _selectNav(1),
          ),
        );

      case ShellSecondarySubView.passwordChangeCenter:
        final PasswordChangeModalPayload effectivePwdPayload =
            widget.defaultPasswordChangePayload ??
                PasswordChangeModalPayload(
                  onSubmitPasswordChange: ({
                    required String oldPassword,
                    required String newPassword,
                  }) async {},
                  onPasswordChangedReloginRequired: () {},
                );
        return _buildSubViewWithTopHeader(
          context: context,
          posture: posture,
          l10n: l10n,
          largeTitle: _subViewTitle(_activeSubView, l10n),
          isSecondarySubView: true,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: PasswordChangeModal(payload: effectivePwdPayload),
          ),
        );

      case ShellSecondarySubView.diagnosticsAuditCenter:
        return _buildSubViewWithTopHeader(
          context: context,
          posture: posture,
          l10n: l10n,
          largeTitle: _subViewTitle(_activeSubView, l10n),
          isSecondarySubView: true,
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

  /// 横向半折悬停态上半屏：极简顶栏 + 账本净资产与双币种折算摘要。
  Widget _buildHalfFoldTopSummaryPane({
    required BuildContext context,
    required PostureMetrics posture,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required AppLocalizations l10n,
  }) {
    const HigTextStyles textStyles = HigTextStyles();
    return SingleChildScrollView(
      key: const ValueKey<String>('half_fold_top_summary_scroll'),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildMinimalHigHeader(
            context: context,
            posture: posture,
            l10n: l10n,
            largeTitle: l10n.navDashboard,
            hostTopPadding: 16.0,
          ),
          const SizedBox(height: 12.0),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: surfaces.heroNavyGradientStops,
              ),
              borderRadius: BorderRadius.circular(20.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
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
          const SizedBox(height: 12.0),
          DecoratedBox(
            decoration: BoxDecoration(
              color: surfaces.cardPrimary,
              borderRadius: BorderRadius.circular(20.0),
              border: Border.all(color: surfaces.cardDivider),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14.0),
              child: SensitiveAmountField(
                key: const ValueKey<String>('stage_filter_min_amount_field'),
                controller: _demoThresholdFilterCtrl,
                labelText: context.t('app.s_c194cca9'),
                hintText: context.t('app.s_b3452d27'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 兜底主舞台看板内容。
  Widget _buildMainDashboardStage({
    required BuildContext context,
    required PostureMetrics posture,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required AppLocalizations l10n,
  }) {
    const HigTextStyles textStyles = HigTextStyles();

    final double safeBottom = HigSafeAreaMetrics.bottomInsetOf(context);
    return SingleChildScrollView(
      key: const ValueKey<String>('main_dashboard_stage_scroll'),
      padding: EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 118.0 + safeBottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildMinimalHigHeader(
            context: context,
            posture: posture,
            l10n: l10n,
            largeTitle: l10n.navDashboard,
            hostTopPadding: 16.0,
          ),
          const SizedBox(height: 14.0),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: surfaces.heroNavyGradientStops,
              ),
              borderRadius: BorderRadius.circular(22.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  BalancedCjkLabel(
                    context.t('app.s_5b08f729'),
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
              borderRadius: BorderRadius.circular(20.0),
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
                        context.t('app.s_2baad4dc'),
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
                              context.t('app.s_27424064'),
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
                        labelText: context.t('app.s_c194cca9'),
                        hintText: context.t('app.s_b3452d27'),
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
                  labelText: context.t('app.s_82007d30'),
                  hintText: context.t('app.s_0ea645a1'),
                ),
                const SizedBox(height: 12.0),
                HigButton(
                  key: const ValueKey<String>(
                    'modal_balance_adjust_submit_btn',
                  ),
                  label: context.t('app.s_fc6c6f41'),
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
  Widget _buildPrimaryTabPageByIndex({
    required BuildContext context,
    required int navIndex,
    required PostureMetrics posture,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required AppLocalizations l10n,
  }) {
    if (navIndex == 0) {
      final AccountsCubit accCubit = _resolveAccountsCubit(context);
          final QuickAddCubit qaCubit = _resolveQuickAddCubit(context);
          return BlocBuilder<ActiveScopeCubit, ActiveScopeState>(
            builder: (BuildContext context, ActiveScopeState scopeState) {
              return BlocBuilder<AccountsCubit, AccountsCenterState>(
                bloc: accCubit,
                builder: (BuildContext context, AccountsCenterState accState) {
                  return BlocBuilder<QuickAddCubit, QuickAddState>(
                    bloc: qaCubit,
                    buildWhen: (QuickAddState p, QuickAddState c) =>
                        p.accountsLoaded != c.accountsLoaded ||
                        p.isLoadingMetadata != c.isLoadingMetadata ||
                        p.accountsSnapshot != c.accountsSnapshot ||
                        p.groupId != c.groupId,
                    builder: (BuildContext context, QuickAddState qaState) {
                      final int? scopeGroupId = scopeState.snapshot.groupId;
                      final bool hasAuthBook =
                          scopeState.snapshot.hasAuthenticatedSession &&
                              (scopeState.snapshot.bookId ?? 0) > 0 &&
                              scopeState
                                  .groupCapabilities.groupActorPermission;
                      final bool accCubitConfirmedEmpty =
                          scopeGroupId != null &&
                              accState.activeGroupId == scopeGroupId &&
                              !accState.isLoading &&
                              accState.activeAccounts.isEmpty;
                      final bool qaConfirmedEmpty = qaState.accountsLoaded &&
                          !qaState.isLoadingMetadata &&
                          (scopeGroupId == null ||
                              qaState.groupId == scopeGroupId) &&
                          qaState.accountsSnapshot.enabledAccounts.isEmpty &&
                          accState.activeAccounts.isEmpty;
                      final bool showZeroAccountGuide = hasAuthBook &&
                          (accCubitConfirmedEmpty || qaConfirmedEmpty);

                      return DashboardScreen(
                        cubit: _resolveDashboardCubit(context),
                        topHeaderSlot: _buildMinimalHigHeader(
                          context: context,
                          posture: posture,
                          l10n: l10n,
                          largeTitle: l10n.navDashboard,
                        ),
                        showZeroAccountOnboardingCard: showZeroAccountGuide,
                        onCreateFirstAccountTap: () =>
                            _handleCreateFirstAccountFromStage(context),
                        onNavigateToBillsTab: () => _selectNav(1),
                        onOpenQuickAddSheet: openEditorSheet,
                      );
                    },
                  );
                },
              );
            },
          );
        }
        if (navIndex == 1) {
          final BillsStreamCubit billsCubit = _resolveBillsStreamCubit(context);
          return BillsStreamScreen(
            cubit: billsCubit,
            showInlineTopMoreButton: false,
            topHeaderSlot: _buildMinimalHigHeader(
              context: context,
              posture: posture,
              l10n: l10n,
              largeTitle: l10n.navBills,
              insightsTrailingTools: BillsStreamScreen.buildTopMoreMenuButton(
                context: context,
                cubit: billsCubit,
                onOpenImportExportCenter: () =>
                    openBillImportExportCenter(context),
                onOpenRecurringBillsCenter: () => showSecondarySubView(
                  ShellSecondarySubView.recurringBillsCenter,
                ),
              ),
            ),
            onOpenQuickAddSheet: openEditorSheet,
            onOpenImportExportCenter: () =>
                openBillImportExportCenter(context),
            onOpenRecurringBillsCenter: () => showSecondarySubView(
              ShellSecondarySubView.recurringBillsCenter,
            ),
          );
        }
        if (navIndex == 2) {
          final AccountsCubit accCubit = _resolveAccountsCubit(context);
          final FinanceOrdersCubit ordCubit =
              _resolveFinanceOrdersCubit(context);
          final GoodsKeeperCubit goodsCubit =
              _resolveGoodsKeeperCubit(context);

          return _buildSubViewWithTopHeader(
            context: context,
            posture: posture,
            l10n: l10n,
            largeTitle: l10n.navAssets,
            isSecondarySubView: false,
            insightsTrailingTools: switch (_assetsTabSegmentIndex) {
              0 => AccountsCenterView.buildTopBarActions(
                  context: context,
                  cubit: accCubit,
                ),
              1 => FinanceOrdersScreen.buildTopBarActions(
                  context: context,
                  cubit: ordCubit,
                ),
              2 => GoodsKeeperScreen.buildTopBarActions(
                  context: context,
                  cubit: goodsCubit,
                ),
              _ => null,
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16.0, 6.0, 16.0, 6.0),
                  child: BlocBuilder<AccountsCubit, AccountsCenterState>(
                    bloc: accCubit,
                    builder: (
                      BuildContext context,
                      AccountsCenterState accState,
                    ) {
                      return BlocBuilder<FinanceOrdersCubit,
                          FinanceOrdersState>(
                        bloc: ordCubit,
                        builder: (
                          BuildContext context,
                          FinanceOrdersState ordState,
                        ) {
                          return BlocBuilder<GoodsKeeperCubit,
                              GoodsKeeperState>(
                            bloc: goodsCubit,
                            builder: (
                              BuildContext context,
                              GoodsKeeperState gState,
                            ) {
                              return HigSegmentedControl<int>(
                                key: const ValueKey<String>(
                                  'assets_tab_segmented_control',
                                ),
                                selectedValue: _assetsTabSegmentIndex,
                                onChanged: (int next) {
                                  _dismissActiveReceiptBanner();
                                  if (next == 1) {
                                    TelemetryCounterAccumulator.record(
                                      TelemetryEventKeys.featureFinanceOrders,
                                    );
                                  } else if (next == 2) {
                                    TelemetryCounterAccumulator.record(
                                      TelemetryEventKeys.featureGoodsKeeper,
                                    );
                                  }
                                  setState(() => _assetsTabSegmentIndex = next);
                                },
                                items: <HigSegmentItem<int>>[
                                  HigSegmentItem<int>(
                                    value: 0,
                                    label:
                                        context.t('app.s_bc399f24', <String, Object?>{'p0': accState.activeAccounts.length}),
                                    itemKey: const ValueKey<String>(
                                      'assets_tab_segment_accounts',
                                    ),
                                  ),
                                  HigSegmentItem<int>(
                                    value: 1,
                                    label:
                                        context.t('app.s_c7654a34', <String, Object?>{'p0': ordState.orders.length}),
                                    itemKey: const ValueKey<String>(
                                      'assets_tab_segment_orders',
                                    ),
                                  ),
                                  HigSegmentItem<int>(
                                    value: 2,
                                    label:
                                        context.t('app.s_810dcd88', <String, Object?>{'p0': gState.items.length}),
                                    itemKey: const ValueKey<String>(
                                      'assets_tab_segment_goods',
                                    ),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
                Expanded(
                  child: switch (_assetsTabSegmentIndex) {
                    1 => BlocProvider<FinanceOrdersCubit>.value(
                        value: ordCubit,
                        child: const FinanceOrdersScreen(
                          showInlineTopActionBar: false,
                        ),
                      ),
                    2 => GoodsKeeperScreen(
                        cubit: goodsCubit,
                        showInlineTopActionBar: false,
                      ),
                    _ => AccountsCenterView(
                        cubit: accCubit,
                        showInlineTopActionBar: false,
                      ),
                  },
                ),
              ],
            ),
          );
        }
        if (navIndex == 3) {
          final StatsInsightsCubit statsCubit =
              _resolveStatsInsightsCubit(context);
          return StatsInsightsScreen(
            cubit: statsCubit,
            topHeaderSlot: _buildMinimalHigHeader(
              context: context,
              posture: posture,
              l10n: l10n,
              largeTitle: l10n.navInsights,
            ),
          );
        }
        return _buildMainDashboardStage(
          context: context,
          posture: posture,
          semantic: semantic,
          surfaces: surfaces,
          l10n: l10n,
        );

  }
}

/// 底部主导航四页签状态保活容器（结合 `AutomaticKeepAliveClientMixin` 与静止态 `Offstage` 隔离，
/// 既保留已访问页签的滚动偏移与局部状态，又确保静止态仅当前活跃页签参与语义树与 `ValueKey` 命中测试）。
class _PrimaryTabKeepAlivePage extends StatefulWidget {
  const _PrimaryTabKeepAlivePage({
    required this.tabIndex,
    required this.pageController,
    required this.selectedIndexResolver,
    required this.child,
    super.key,
  });

  final int tabIndex;
  final PageController pageController;
  final int Function() selectedIndexResolver;
  final Widget child;

  @override
  State<_PrimaryTabKeepAlivePage> createState() =>
      _PrimaryTabKeepAlivePageState();
}

class _PrimaryTabKeepAlivePageState extends State<_PrimaryTabKeepAlivePage>
    with AutomaticKeepAliveClientMixin<_PrimaryTabKeepAlivePage> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListenableBuilder(
      listenable: widget.pageController,
      builder: (BuildContext context, Widget? keptChild) {
        final double currentPage = (widget.pageController.positions.length == 1 &&
                widget.pageController.position.haveDimensions)
            ? (widget.pageController.page ??
                widget.selectedIndexResolver().toDouble())
            : widget.selectedIndexResolver().toDouble();
        final bool isOnstage = (currentPage - widget.tabIndex).abs() < 0.995;
        return Offstage(
          offstage: !isOnstage,
          child: ExcludeSemantics(
            excluding: !isOnstage,
            child: keptChild,
          ),
        );
      },
      child: widget.child,
    );
  }
}

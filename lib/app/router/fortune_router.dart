import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/app/modals/business_modal_dispatcher.dart';
import 'package:fortuneboot/app/router/fortune_pin_deep_link_handler.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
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

/// L1 声明式路由状态对象（基于 Flutter SDK 原生 `RouterDelegate` + `RouteInformationParser`，零外部未缓存路由包）。
@immutable
class FortuneRoutePath extends Equatable {
  const FortuneRoutePath(this.location, {this.incomingPairingUri});

  static const FortuneRoutePath home =
      FortuneRoutePath(DashboardFeatureModule.defaultRoutePath);

  final Uri? incomingPairingUri;

  static const Set<String> registeredPaths = <String>{
    AuthOnboardingFeatureModule.defaultRoutePath,
    GroupsBooksFeatureModule.defaultRoutePath,
    DashboardFeatureModule.defaultRoutePath,
    QuickAddFeatureModule.defaultRoutePath,
    BillsFeatureModule.defaultRoutePath,
    AccountsFeatureModule.defaultRoutePath,
    FinanceOrdersFeatureModule.defaultRoutePath,
    GoodsKeeperFeatureModule.defaultRoutePath,
    RecurringBillsFeatureModule.defaultRoutePath,
    DictionariesFeatureModule.defaultRoutePath,
    CurrenciesFeatureModule.defaultRoutePath,
    StatsInsightsFeatureModule.defaultRoutePath,
    SettingsDiagnosticsFeatureModule.defaultRoutePath,
  };

  final String location;

  @override
  List<Object?> get props => <Object?>[location, incomingPairingUri];
}

class FortuneRouteInformationParser
    extends RouteInformationParser<FortuneRoutePath> {
  const FortuneRouteInformationParser();

  @override
  Future<FortuneRoutePath> parseRouteInformation(
    RouteInformation routeInformation,
  ) {
    final Uri uri = routeInformation.uri;
    if (FortunePinDeepLinkHandler.isPairingUri(uri)) {
      return SynchronousFuture<FortuneRoutePath>(
        FortuneRoutePath(
          DashboardFeatureModule.defaultRoutePath,
          incomingPairingUri: uri,
        ),
      );
    }
    final String rawPath = uri.path.trim();
    if (rawPath.isEmpty || rawPath == '/') {
      return SynchronousFuture<FortuneRoutePath>(FortuneRoutePath.home);
    }
    if (FortuneRoutePath.registeredPaths.contains(rawPath)) {
      return SynchronousFuture<FortuneRoutePath>(FortuneRoutePath(rawPath));
    }
    return SynchronousFuture<FortuneRoutePath>(FortuneRoutePath.home);
  }

  @override
  RouteInformation? restoreRouteInformation(FortuneRoutePath configuration) {
    return RouteInformation(uri: Uri.parse(configuration.location));
  }
}

class FortuneRouterDelegate extends RouterDelegate<FortuneRoutePath>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<FortuneRoutePath> {
  FortuneRouterDelegate({
    required EditorControllerRegistry editorRegistry,
    required MaskedToastController toastController,
    AppUpdateController? appUpdateController,
    bool enableStartupUpdateAutoCheckInTests = false,
    MultiSessionVaultStore? multiSessionVaultStore,
    FortuneRoutePath initialPath = FortuneRoutePath.home,
    int initialNavIndex = 0,
    bool initialEditorOpen = false,
    bool initialModalOpen = false,
    bool routeUnauthenticatedToOnboarding = false,
    AuthOnboardingCubit? authOnboardingCubit,
    UserProfileCubit? userProfileCubit,
    AppPreferencesCubit? appPreferencesCubit,
    DashboardCubit? dashboardCubit,
    BillsStreamCubit? billsStreamCubit,
    QuickAddCubit? quickAddCubit,
    GroupsBooksCubit? groupsBooksCubit,
    AccountsCubit? accountsCubit,
    FinanceOrdersCubit? financeOrdersCubit,
    GoodsKeeperCubit? goodsKeeperCubit,
    RecurringBillsCubit? recurringBillsCubit,
    DictionariesCubit? dictionariesCubit,
    CurrenciesCubit? currenciesCubit,
    BillImportExportCubit? billImportExportCubit,
    StatsInsightsCubit? statsInsightsCubit,
    DiagnosticsLogsCubit? diagnosticsLogsCubit,
    PasswordChangeModalPayload? defaultPasswordChangePayload,
    Future<void> Function(Uri uri)? onIncomingPairingUri,
  })  : _editorRegistry = editorRegistry,
        _onIncomingPairingUri = onIncomingPairingUri,
        _toastController = toastController,
        _appUpdateController = appUpdateController,
        _enableStartupUpdateAutoCheckInTests =
            enableStartupUpdateAutoCheckInTests,
        _multiSessionVaultStore = multiSessionVaultStore,
        _initialNavIndex = initialNavIndex,
        _initialEditorOpen = initialEditorOpen,
        _initialModalOpen = initialModalOpen,
        _routeUnauthenticatedToOnboarding = routeUnauthenticatedToOnboarding,
        _authOnboardingCubit = authOnboardingCubit,
        _userProfileCubit = userProfileCubit,
        _appPreferencesCubit = appPreferencesCubit,
        _dashboardCubit = dashboardCubit,
        _billsStreamCubit = billsStreamCubit,
        _quickAddCubit = quickAddCubit,
        _groupsBooksCubit = groupsBooksCubit,
        _accountsCubit = accountsCubit,
        _financeOrdersCubit = financeOrdersCubit,
        _goodsKeeperCubit = goodsKeeperCubit,
        _recurringBillsCubit = recurringBillsCubit,
        _dictionariesCubit = dictionariesCubit,
        _currenciesCubit = currenciesCubit,
        _billImportExportCubit = billImportExportCubit,
        _statsInsightsCubit = statsInsightsCubit,
        _diagnosticsLogsCubit = diagnosticsLogsCubit,
        _defaultPasswordChangePayload = defaultPasswordChangePayload,
        _currentPath = initialPath,
        navigatorKey = GlobalKey<NavigatorState>(),
        shellKey = GlobalKey<AdaptivePostureShellState>();

  EditorControllerRegistry _editorRegistry;
  MaskedToastController _toastController;
  AppUpdateController? _appUpdateController;
  bool _enableStartupUpdateAutoCheckInTests;
  MultiSessionVaultStore? _multiSessionVaultStore;
  int _initialNavIndex;
  bool _initialEditorOpen;
  bool _initialModalOpen;
  bool _routeUnauthenticatedToOnboarding;
  AuthOnboardingCubit? _authOnboardingCubit;
  UserProfileCubit? _userProfileCubit;
  AppPreferencesCubit? _appPreferencesCubit;
  DashboardCubit? _dashboardCubit;
  BillsStreamCubit? _billsStreamCubit;
  QuickAddCubit? _quickAddCubit;
  GroupsBooksCubit? _groupsBooksCubit;
  AccountsCubit? _accountsCubit;
  FinanceOrdersCubit? _financeOrdersCubit;
  GoodsKeeperCubit? _goodsKeeperCubit;
  RecurringBillsCubit? _recurringBillsCubit;
  DictionariesCubit? _dictionariesCubit;
  CurrenciesCubit? _currenciesCubit;
  BillImportExportCubit? _billImportExportCubit;
  StatsInsightsCubit? _statsInsightsCubit;
  DiagnosticsLogsCubit? _diagnosticsLogsCubit;
  PasswordChangeModalPayload? _defaultPasswordChangePayload;
  final Future<void> Function(Uri uri)? _onIncomingPairingUri;

  EditorControllerRegistry get editorRegistry => _editorRegistry;
  MaskedToastController get toastController => _toastController;
  bool get initialEditorOpen => _initialEditorOpen;
  bool get initialModalOpen => _initialModalOpen;

  @override
  final GlobalKey<NavigatorState> navigatorKey;

  final GlobalKey<AdaptivePostureShellState> shellKey;

  FortuneRoutePath _currentPath;

  @override
  FortuneRoutePath get currentConfiguration => _currentPath;

  /// 【P0-3】确定性 LIFO 系统返回键与边缘返回手势优先级链：
  /// 0. 应用锁屏激活期：仅允许自愿忘记密码态退回本地解锁，严禁穿透锁屏篡改底层舞台；
  /// 1. 顶层 `Navigator` `PopupRoute`（如可搜索选择器浮层 `FbSearchablePickerSheet`、流水 13 维筛选抽屉、行级操作菜单）；
  /// 2. `BusinessModalHostCubit` 活跃业务弹窗（16 类 `BusinessModalKind`）；
  /// 3. 已认证 `AdaptivePostureShell`（单据回执详情 -> 外壳面板/快捷菜单 -> 非驻留态 `StableEditorHost` 记账抽屉 -> 二级子页内部表单/详情 -> `ShellSecondarySubView` 返回一级主舞台）；
  /// 4. 未登录 `AuthOnboardingScreen` 非首步返回上一步（`register -> login -> serverConnection`）。
  @override
  Future<bool> popRoute() async {
    final NavigatorState? nav = navigatorKey.currentState;
    final BuildContext? navCtx = navigatorKey.currentContext;

    AppLockController? lockCtrl;
    BusinessModalHostCubit? modalHost;
    ActiveScopeCubit? scopeCubit;
    if (navCtx != null) {
      try {
        lockCtrl = navCtx.read<AppLockController>();
      } on Object {
        lockCtrl = null;
      }
      try {
        modalHost = navCtx.read<BusinessModalHostCubit>();
      } on Object {
        modalHost = null;
      }
      try {
        scopeCubit = navCtx.read<ActiveScopeCubit>();
      } on Object {
        scopeCubit = null;
      }
    }

    if (lockCtrl != null && lockCtrl.state.isLocked) {
      if (!lockCtrl.state.corruptedRecoveryRequired &&
          lockCtrl.state.userRequestedForgotRecovery &&
          lockCtrl.state.overlayMode == AppLockOverlayMode.onlineRecovery) {
        lockCtrl.cancelVoluntaryForgotRecovery();
      }
      return true;
    }

    // 1. 优先弹出最顶层 PopupRoute（选择器浮层 / 菜单 / 筛选抽屉），绝不误关底层抽屉或弹窗
    if (nav != null && nav.canPop()) {
      final bool poppedPopup = await nav.maybePop();
      if (poppedPopup) {
        return true;
      }
    }

    // 2. 活跃 16 类业务模态弹窗
    if (modalHost != null && modalHost.state.isOpen) {
      modalHost.closeModal();
      return true;
    }

    // 3. 若当前正处于「+ 登录其他服务器或新账号」免退登引导流，优先按引导页步骤回退或返回当前账本
    if (_authOnboardingCubit != null &&
        _authOnboardingCubit!.state.isAddingAdditionalAccount) {
      return _authOnboardingCubit!.handleSystemBack();
    }

    // 4. 已挂载的自适应外壳 LIFO（抽屉 -> 面板 -> 子页内表单/详情 -> 二级子页返回主舞台）
    final AdaptivePostureShellState? shell = shellKey.currentState;
    if (shell != null && shell.mounted) {
      return shell.handleSystemBack();
    }

    // 5. 未登录态引导步骤回退
    final bool isUnauthenticatedOnboarding = _routeUnauthenticatedToOnboarding &&
        !(scopeCubit?.state.snapshot.hasAuthenticatedSession ?? false) &&
        _authOnboardingCubit != null;
    if (isUnauthenticatedOnboarding) {
      return _authOnboardingCubit!.handleSystemBack();
    }

    return false;
  }

  void updateHostBindings({
    required EditorControllerRegistry editorRegistry,
    required MaskedToastController toastController,
    AppUpdateController? appUpdateController,
    bool enableStartupUpdateAutoCheckInTests = false,
    MultiSessionVaultStore? multiSessionVaultStore,
    required int initialNavIndex,
    required bool initialEditorOpen,
    required bool initialModalOpen,
    required bool routeUnauthenticatedToOnboarding,
    AuthOnboardingCubit? authOnboardingCubit,
    UserProfileCubit? userProfileCubit,
    AppPreferencesCubit? appPreferencesCubit,
    DashboardCubit? dashboardCubit,
    BillsStreamCubit? billsStreamCubit,
    QuickAddCubit? quickAddCubit,
    GroupsBooksCubit? groupsBooksCubit,
    AccountsCubit? accountsCubit,
    FinanceOrdersCubit? financeOrdersCubit,
    GoodsKeeperCubit? goodsKeeperCubit,
    RecurringBillsCubit? recurringBillsCubit,
    DictionariesCubit? dictionariesCubit,
    CurrenciesCubit? currenciesCubit,
    BillImportExportCubit? billImportExportCubit,
    StatsInsightsCubit? statsInsightsCubit,
    DiagnosticsLogsCubit? diagnosticsLogsCubit,
    PasswordChangeModalPayload? defaultPasswordChangePayload,
  }) {
    final bool changed = !identical(_editorRegistry, editorRegistry) ||
        !identical(_toastController, toastController) ||
        !identical(_appUpdateController, appUpdateController) ||
        _enableStartupUpdateAutoCheckInTests !=
            enableStartupUpdateAutoCheckInTests ||
        !identical(_multiSessionVaultStore, multiSessionVaultStore) ||
        _initialNavIndex != initialNavIndex ||
        _initialEditorOpen != initialEditorOpen ||
        _initialModalOpen != initialModalOpen ||
        _routeUnauthenticatedToOnboarding != routeUnauthenticatedToOnboarding ||
        !identical(_authOnboardingCubit, authOnboardingCubit) ||
        !identical(_userProfileCubit, userProfileCubit) ||
        !identical(_appPreferencesCubit, appPreferencesCubit) ||
        !identical(_dashboardCubit, dashboardCubit) ||
        !identical(_billsStreamCubit, billsStreamCubit) ||
        !identical(_quickAddCubit, quickAddCubit) ||
        !identical(_groupsBooksCubit, groupsBooksCubit) ||
        !identical(_accountsCubit, accountsCubit) ||
        !identical(_financeOrdersCubit, financeOrdersCubit) ||
        !identical(_goodsKeeperCubit, goodsKeeperCubit) ||
        !identical(_recurringBillsCubit, recurringBillsCubit) ||
        !identical(_dictionariesCubit, dictionariesCubit) ||
        !identical(_currenciesCubit, currenciesCubit) ||
        !identical(_billImportExportCubit, billImportExportCubit) ||
        !identical(_statsInsightsCubit, statsInsightsCubit) ||
        !identical(_diagnosticsLogsCubit, diagnosticsLogsCubit) ||
        _defaultPasswordChangePayload != defaultPasswordChangePayload;
    if (!changed) {
      return;
    }
    _editorRegistry = editorRegistry;
    _toastController = toastController;
    _appUpdateController = appUpdateController;
    _enableStartupUpdateAutoCheckInTests = enableStartupUpdateAutoCheckInTests;
    _multiSessionVaultStore = multiSessionVaultStore;
    _initialNavIndex = initialNavIndex;
    _initialEditorOpen = initialEditorOpen;
    _initialModalOpen = initialModalOpen;
    _routeUnauthenticatedToOnboarding = routeUnauthenticatedToOnboarding;
    _authOnboardingCubit = authOnboardingCubit;
    _userProfileCubit = userProfileCubit;
    _appPreferencesCubit = appPreferencesCubit;
    _dashboardCubit = dashboardCubit;
    _billsStreamCubit = billsStreamCubit;
    _quickAddCubit = quickAddCubit;
    _groupsBooksCubit = groupsBooksCubit;
    _accountsCubit = accountsCubit;
    _financeOrdersCubit = financeOrdersCubit;
    _goodsKeeperCubit = goodsKeeperCubit;
    _recurringBillsCubit = recurringBillsCubit;
    _dictionariesCubit = dictionariesCubit;
    _currenciesCubit = currenciesCubit;
    _billImportExportCubit = billImportExportCubit;
    _statsInsightsCubit = statsInsightsCubit;
    _diagnosticsLogsCubit = diagnosticsLogsCubit;
    _defaultPasswordChangePayload = defaultPasswordChangePayload;
    notifyListeners();
  }

  void navigateTo(FortuneRoutePath target) {
    if (_currentPath == target) {
      return;
    }
    _currentPath = target;
    notifyListeners();
  }

  @override
  Future<void> setNewRoutePath(FortuneRoutePath configuration) {
    final Uri? pairingUri = configuration.incomingPairingUri;
    final Future<void> Function(Uri uri)? handler = _onIncomingPairingUri;
    _currentPath = FortuneRoutePath(configuration.location);
    if (pairingUri != null && handler != null) {
      return handler(pairingUri);
    }
    return SynchronousFuture<void>(null);
  }

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: navigatorKey,
      pages: <Page<void>>[
        MaterialPage<void>(
          key: const ValueKey<String>('fortune_adaptive_shell_root_page'),
          child: BlocBuilder<ActiveScopeCubit, ActiveScopeState>(
            buildWhen: (ActiveScopeState prev, ActiveScopeState curr) =>
                prev.snapshot.hasAuthenticatedSession !=
                curr.snapshot.hasAuthenticatedSession,
            builder: (BuildContext context, ActiveScopeState scopeState) {
              Widget buildStage({required bool isAddingAdditionalAccount}) {
                final bool showAuthOnboarding = _authOnboardingCubit != null &&
                    ((_routeUnauthenticatedToOnboarding &&
                            !scopeState.snapshot.hasAuthenticatedSession) ||
                        isAddingAdditionalAccount);

                if (showAuthOnboarding) {
                  final PostureMetrics posture =
                      PostureMetrics.fromMediaQuery(MediaQuery.of(context));
                  // 【P0-1】为未登录态或「+ 登录其他服务器或新账号」顶层 Stack 显式提供透明 Material 宿主上下文，
                  // 彻底根绝 TOFU #1 handshake_detail 等覆盖弹窗缺少 Material 祖先引发的红屏崩溃与黄色双下划线。
                  return Material(
                    type: MaterialType.transparency,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        AuthOnboardingScreen(cubit: _authOnboardingCubit),
                        BusinessModalDispatcher(
                          posture: posture,
                          defaultPasswordChangePayload:
                              _defaultPasswordChangePayload,
                        ),
                        MaskedToastOverlay(
                          controller: _toastController,
                          posture: posture,
                        ),
                      ],
                    ),
                  );
                }

                return AdaptivePostureShell(
                  key: shellKey,
                  editorRegistry: _editorRegistry,
                  toastController: _toastController,
                  appUpdateController: _appUpdateController,
                  enableStartupUpdateAutoCheckInTests:
                      _enableStartupUpdateAutoCheckInTests,
                  multiSessionVaultStore: _multiSessionVaultStore,
                  authOnboardingCubit: _authOnboardingCubit,
                  userProfileCubit: _userProfileCubit,
                appPreferencesCubit: _appPreferencesCubit,
                dashboardCubit: _dashboardCubit,
                billsStreamCubit: _billsStreamCubit,
                quickAddCubit: _quickAddCubit,
                groupsBooksCubit: _groupsBooksCubit,
                accountsCubit: _accountsCubit,
                financeOrdersCubit: _financeOrdersCubit,
                goodsKeeperCubit: _goodsKeeperCubit,
                recurringBillsCubit: _recurringBillsCubit,
                dictionariesCubit: _dictionariesCubit,
                currenciesCubit: _currenciesCubit,
                billImportExportCubit: _billImportExportCubit,
                statsInsightsCubit: _statsInsightsCubit,
                diagnosticsLogsCubit: _diagnosticsLogsCubit,
                defaultPasswordChangePayload: _defaultPasswordChangePayload,
                onOpenHandshakeDetailModal:
                    _authOnboardingCubit?.openHandshakeDetailModal,
                onSafeLogout: _authOnboardingCubit == null
                    ? null
                    : () => _authOnboardingCubit!.performSafeLogout(),
                initialNavIndex: _initialNavIndex,
                initialEditorOpen: _initialEditorOpen,
                initialModalOpen: _initialModalOpen,
              );
              }
              if (_authOnboardingCubit == null) {
                return buildStage(isAddingAdditionalAccount: false);
              }
              return BlocBuilder<AuthOnboardingCubit, AuthOnboardingState>(
                bloc: _authOnboardingCubit,
                buildWhen: (
                  AuthOnboardingState prev,
                  AuthOnboardingState curr,
                ) =>
                    prev.isAddingAdditionalAccount !=
                    curr.isAddingAdditionalAccount,
                builder: (
                  BuildContext ctx2,
                  AuthOnboardingState authState,
                ) {
                  return buildStage(
                    isAddingAdditionalAccount:
                        authState.isAddingAdditionalAccount,
                  );
                },
              );
            },
          ),
        ),
      ],
      onDidRemovePage: (Page<Object?> page) {},
    );
  }
}

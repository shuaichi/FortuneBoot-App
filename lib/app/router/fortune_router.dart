import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/app/modals/business_modal_dispatcher.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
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
  const FortuneRoutePath(this.location);

  static const FortuneRoutePath home =
      FortuneRoutePath(DashboardFeatureModule.defaultRoutePath);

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
  List<Object?> get props => <Object?>[location];
}

class FortuneRouteInformationParser
    extends RouteInformationParser<FortuneRoutePath> {
  const FortuneRouteInformationParser();

  @override
  Future<FortuneRoutePath> parseRouteInformation(
    RouteInformation routeInformation,
  ) {
    final String rawPath = routeInformation.uri.path.trim();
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
  })  : _editorRegistry = editorRegistry,
        _toastController = toastController,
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
        navigatorKey = GlobalKey<NavigatorState>();

  EditorControllerRegistry _editorRegistry;
  MaskedToastController _toastController;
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

  EditorControllerRegistry get editorRegistry => _editorRegistry;
  MaskedToastController get toastController => _toastController;
  bool get initialEditorOpen => _initialEditorOpen;
  bool get initialModalOpen => _initialModalOpen;

  @override
  final GlobalKey<NavigatorState> navigatorKey;

  FortuneRoutePath _currentPath;

  @override
  FortuneRoutePath get currentConfiguration => _currentPath;

  void updateHostBindings({
    required EditorControllerRegistry editorRegistry,
    required MaskedToastController toastController,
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
    _currentPath = configuration;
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
              final bool showAuthOnboarding =
                  _routeUnauthenticatedToOnboarding &&
                  !scopeState.snapshot.hasAuthenticatedSession &&
                  _authOnboardingCubit != null;

              if (showAuthOnboarding) {
                final PostureMetrics posture =
                    PostureMetrics.fromMediaQuery(MediaQuery.of(context));
                return Stack(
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
                );
              }

              return AdaptivePostureShell(
                editorRegistry: _editorRegistry,
                toastController: _toastController,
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
            },
          ),
        ),
      ],
      onDidRemovePage: (Page<Object?> page) {},
    );
  }
}

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
import 'package:fortuneboot/design_system/design_system.dart';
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
    bool initialEditorOpen = false,
    bool initialModalOpen = false,
  })  : _editorRegistry = editorRegistry,
        _toastController = toastController,
        _initialEditorOpen = initialEditorOpen,
        _initialModalOpen = initialModalOpen,
        _currentPath = initialPath,
        navigatorKey = GlobalKey<NavigatorState>();

  EditorControllerRegistry _editorRegistry;
  MaskedToastController _toastController;
  bool _initialEditorOpen;
  bool _initialModalOpen;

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
    required bool initialEditorOpen,
    required bool initialModalOpen,
  }) {
    final bool changed = !identical(_editorRegistry, editorRegistry) ||
        !identical(_toastController, toastController) ||
        _initialEditorOpen != initialEditorOpen ||
        _initialModalOpen != initialModalOpen;
    if (!changed) {
      return;
    }
    _editorRegistry = editorRegistry;
    _toastController = toastController;
    _initialEditorOpen = initialEditorOpen;
    _initialModalOpen = initialModalOpen;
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
          // 保持单一稳定根 Page Key，避免切换四大一级页签时重建 AdaptivePostureShell 与 StableEditorHost
          key: const ValueKey<String>('fortune_adaptive_shell_root_page'),
          child: AdaptivePostureShell(
            editorRegistry: _editorRegistry,
            toastController: _toastController,
            initialEditorOpen: _initialEditorOpen,
            initialModalOpen: _initialModalOpen,
          ),
        ),
      ],
      onDidRemovePage: (Page<Object?> page) {},
    );
  }
}

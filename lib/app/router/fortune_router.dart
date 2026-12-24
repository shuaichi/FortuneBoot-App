import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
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
import 'package:fortuneboot/l10n/app_localizations.dart';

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
    FortuneRoutePath initialPath = FortuneRoutePath.home,
  })  : _currentPath = initialPath,
        navigatorKey = GlobalKey<NavigatorState>();

  @override
  final GlobalKey<NavigatorState> navigatorKey;

  FortuneRoutePath _currentPath;

  @override
  FortuneRoutePath get currentConfiguration => _currentPath;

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
          key: ValueKey<String>(_currentPath.location),
          child: FortuneBootstrapStageView(activeRoute: _currentPath),
        ),
      ],
      onDidRemovePage: (Page<Object?> page) {},
    );
  }
}

/// M1-P1 最小可引导五姿态自适应基座占位壳（全字阶开启平滑纵向滚动，确保 `3.0x` 零越界）。
class FortuneBootstrapStageView extends StatelessWidget {
  const FortuneBootstrapStageView({
    required this.activeRoute,
    super.key,
  });

  final FortuneRoutePath activeRoute;

  @override
  Widget build(BuildContext context) {
    const HigTextStyles textStyles = HigTextStyles();
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final PostureMetrics posture = PostureMetrics.fromMediaQuery(
      MediaQuery.of(context),
    );

    return Scaffold(
      backgroundColor: surfaces.groupedCanvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: surfaces.cardPrimary,
                  borderRadius: BorderRadius.circular(16.0),
                  border: Border.all(color: surfaces.cardDivider),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: semantic.systemSuccessTeal.tintSurface,
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10.0,
                            vertical: 6.0,
                          ),
                          child: BalancedCjkLabel(
                            l10n.authenticatedHttpsBadge,
                            style: textStyles.badgeMicroFloor(
                              color: semantic.systemSuccessTeal.foreground,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12.0),
                      BalancedCjkLabel(
                        l10n.shellStageHeadline,
                        style: textStyles.pageTitleH2(
                          color: surfaces.primaryInk,
                        ),
                      ),
                      const SizedBox(height: 8.0),
                      BalancedCjkLabel(
                        '${posture.layoutProfile.name} · ${activeRoute.location}',
                        style: textStyles.bodyPrimary(
                          color: surfaces.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

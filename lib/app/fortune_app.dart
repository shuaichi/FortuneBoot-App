import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:fortuneboot/app/bootstrap/app_bootstrap_coordinator.dart';
import 'package:fortuneboot/app/router/fortune_pin_deep_link_handler.dart';
import 'package:fortuneboot/app/router/fortune_router.dart';
import 'package:fortuneboot/app/security/hig_app_lock_overlay.dart';
import 'package:fortuneboot/app/security/privacy_blur_observer.dart';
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
import 'package:fortuneboot/l10n/app_localizations.dart';

/// `L1` 好记 v3.0 根级应用宿主组件
///
/// 【零断焦三层根级总装不变量】
/// 1. 最底层（恒定深度常驻索引 0）：已认证态渲染 `AdaptivePostureShell` + `StableEditorHost` + `MaskedToastOverlay`
///    （未登录且启用引导门控时自动呈现 `AuthOnboardingScreen` Views 1.1~1.3；锁屏或切后台时仅翻转 `ExcludeSemantics` 与 `IgnorePointer`，
///    绝不卸载重建底层 Widget 树，100% 保护正在输入的 `TextEditingController` 算式、IME 组合态与光标选区！）；
/// 2. 中间安全层：`HigAppLockOverlay`（`sigma=18` 毛玻璃锁盾，承载 `6~12` 位可变长 PIN、离线 `3x3` 九宫格转 PIN 与联机 RSA 恢复）；
/// 3. 最顶瞬态层：`PrivacyBlurObserver`（`inactive / hidden / paused` 同一帧即时挂载 `sigma=18` 高斯防窥盾）。
class FortuneApp extends StatefulWidget {
  const FortuneApp({
    super.key,
    this.themeMode = ThemeMode.system,
    this.financeColorMode = FinanceColorMode.modeA,
    this.brandTheme = FortuneBrandTheme.vibrantCoral,
    this.locale = const Locale('zh', 'CN'),
    this.scaleOverride,
    this.activeScopeCubit,
    this.receiptOwnerCubit,
    this.amountMaskCubit,
    this.modalHostCubit,
    this.billStreamCoordinationCubit,
    this.appLockController,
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
    this.editorRegistry,
    this.toastController,
    this.appUpdateController,
    this.enableStartupUpdateAutoCheckInTests = false,
    this.telemetryHeartbeatService,
    this.enableStartupTelemetryInTests = false,
    this.startupTelemetryDelay =
        AnonymousTelemetryHeartbeatService.defaultColdStartDelay,
    this.multiSessionVaultStore,
    this.legacyHttpUpgradeState,
    this.onForegroundResumedAsync,
    this.onBackgroundPausedAsync,
    this.onViewportTraitsObserved,
    this.routeUnauthenticatedToOnboarding = false,
    this.initialNavIndex = 0,
    this.initialEditorOpen = false,
    this.initialModalOpen = false,
  });

  /// 从 `AppBootstrapCoordinator.bootstrap()` 结果一键构建全栈根宿主（默认开启未登录 -> `auth_onboarding` 自动引导流）。
  factory FortuneApp.fromBootstrap(
    AppBootstrapResult bootstrap, {
    Key? key,
    HigTypographyScale? scaleOverride,
    bool routeUnauthenticatedToOnboarding = true,
    bool enableStartupTelemetryInTests = false,
    Duration startupTelemetryDelay =
        AnonymousTelemetryHeartbeatService.defaultColdStartDelay,
    int initialNavIndex = 0,
    bool initialEditorOpen = false,
    bool initialModalOpen = false,
  }) {
    final PasswordChangeModalPayload pwdPayload = PasswordChangeModalPayload(
      passwordRsaTransportSupported: bootstrap.authOnboardingCubit.state
          .stage1Report?.config.passwordRsaTransportSupported,
      onSubmitPasswordChange: ({
        required String oldPassword,
        required String newPassword,
      }) async {
        await bootstrap.sysProfileApiService.updatePasswordAndEvictSession(
          oldPassword: oldPassword,
          newPassword: newPassword,
        );
      },
      onPasswordChangedReloginRequired: () {
        bootstrap.modalHostCubit.closeModal();
        final String localeTag = bootstrap
            .appPreferencesCubit
            .state
            .localePreference
            .effectiveLocaleTag;
        bootstrap.toastController.show(
          CompiledLocaleCatalog.t(
            localeTag,
            'dynamic.password_updated_relogin',
          ),
          severity: MaskedToastSeverity.success,
        );
      },
    );

    return FortuneApp(
      key: key,
      themeMode: bootstrap.themeMode,
      financeColorMode: bootstrap.financeColorMode,
      brandTheme: bootstrap.brandTheme,
      locale: bootstrap.locale,
      scaleOverride: scaleOverride,
      activeScopeCubit: bootstrap.activeScopeCubit,
      receiptOwnerCubit: bootstrap.receiptOwnerCubit,
      amountMaskCubit: bootstrap.amountMaskCubit,
      modalHostCubit: bootstrap.modalHostCubit,
      billStreamCoordinationCubit: bootstrap.billStreamCoordinationCubit,
      appLockController: bootstrap.appLockController,
      authOnboardingCubit: bootstrap.authOnboardingCubit,
      userProfileCubit: bootstrap.userProfileCubit,
      appPreferencesCubit: bootstrap.appPreferencesCubit,
      dashboardCubit: bootstrap.dashboardCubit,
      billsStreamCubit: bootstrap.billsStreamCubit,
      quickAddCubit: bootstrap.quickAddCubit,
      groupsBooksCubit: bootstrap.groupsBooksCubit,
      accountsCubit: bootstrap.accountsCubit,
      financeOrdersCubit: bootstrap.financeOrdersCubit,
      goodsKeeperCubit: bootstrap.goodsKeeperCubit,
      recurringBillsCubit: bootstrap.recurringBillsCubit,
      dictionariesCubit: bootstrap.dictionariesCubit,
      currenciesCubit: bootstrap.currenciesCubit,
      billImportExportCubit: bootstrap.billImportExportCubit,
      statsInsightsCubit: bootstrap.statsInsightsCubit,
      diagnosticsLogsCubit: bootstrap.diagnosticsLogsCubit,
      defaultPasswordChangePayload: pwdPayload,
      editorRegistry: bootstrap.editorRegistry,
      toastController: bootstrap.toastController,
      appUpdateController: bootstrap.appUpdateController,
      telemetryHeartbeatService: bootstrap.telemetryHeartbeatService,
      enableStartupTelemetryInTests: enableStartupTelemetryInTests,
      startupTelemetryDelay: startupTelemetryDelay,
      multiSessionVaultStore: bootstrap.multiSessionVaultStore,
      legacyHttpUpgradeState: bootstrap.legacyHttpUpgradeState,
      onForegroundResumedAsync: bootstrap.onAppForegroundResumed,
      onBackgroundPausedAsync: bootstrap.onAppBackgroundPaused,
      onViewportTraitsObserved: (String postureCode, String fontBucket) {
        bootstrap
          ..latestViewportPostureProfile = postureCode
          ..latestViewportFontScaleBucket = fontBucket;
      },
      routeUnauthenticatedToOnboarding: routeUnauthenticatedToOnboarding,
      initialNavIndex: initialNavIndex,
      initialEditorOpen: initialEditorOpen,
      initialModalOpen: initialModalOpen,
    );
  }

  static ThemeMode _mapThemeMode(AppThemePreferenceMode mode) => switch (mode) {
        AppThemePreferenceMode.light => ThemeMode.light,
        AppThemePreferenceMode.dark => ThemeMode.dark,
        AppThemePreferenceMode.system => ThemeMode.system,
      };

  static FinanceColorMode _mapFinanceColorMode(ConvergedFinanceColorMode mode) =>
      switch (mode) {
        ConvergedFinanceColorMode.modeA => FinanceColorMode.modeA,
        ConvergedFinanceColorMode.modeB => FinanceColorMode.modeB,
        ConvergedFinanceColorMode.modeC => FinanceColorMode.modeC,
        ConvergedFinanceColorMode.modeD => FinanceColorMode.modeD,
      };

  static FortuneBrandTheme _mapBrandTheme(ConvergedBrandThemeId brandId) =>
      FortuneBrandTheme.fromConverged(brandId);

  static Locale resolveLocaleFromPreference(AppLocalePreference pref) {
    if (pref == AppLocalePreference.system || pref == AppLocalePreference.zh) {
      return const Locale('zh', 'CN');
    }
    if (pref == AppLocalePreference.en) {
      return const Locale('en');
    }
    final CompiledLocaleMeta? meta =
        CompiledLocaleCatalog.resolveLocaleMeta(pref.storageCode);
    if (meta != null) {
      return (meta.countryCode != null && meta.countryCode!.isNotEmpty)
          ? Locale(meta.languageCode, meta.countryCode)
          : Locale(meta.languageCode);
    }
    return const Locale('zh', 'CN');
  }

  static Locale _mapLocale(AppLocalePreference pref) =>
      resolveLocaleFromPreference(pref);

  final ThemeMode themeMode;
  final FinanceColorMode financeColorMode;
  final FortuneBrandTheme brandTheme;
  final Locale? locale;
  final HigTypographyScale? scaleOverride;
  final ActiveScopeCubit? activeScopeCubit;
  final ReceiptOwnerCubit? receiptOwnerCubit;
  final AmountMaskCubit? amountMaskCubit;
  final BusinessModalHostCubit? modalHostCubit;
  final BillStreamCoordinationCubit? billStreamCoordinationCubit;
  final AppLockController? appLockController;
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
  final EditorControllerRegistry? editorRegistry;
  final MaskedToastController? toastController;
  final AppUpdateController? appUpdateController;
  final bool enableStartupUpdateAutoCheckInTests;
  final AnonymousTelemetryHeartbeatService? telemetryHeartbeatService;
  final bool enableStartupTelemetryInTests;
  final Duration startupTelemetryDelay;
  final MultiSessionVaultStore? multiSessionVaultStore;
  final LegacyHttpUpgradeRequiredState? legacyHttpUpgradeState;
  final Future<void> Function()? onForegroundResumedAsync;
  final Future<void> Function()? onBackgroundPausedAsync;
  final void Function(String postureProfile, String fontScaleBucket)?
      onViewportTraitsObserved;
  final bool routeUnauthenticatedToOnboarding;
  final int initialNavIndex;
  final bool initialEditorOpen;
  final bool initialModalOpen;

  @override
  State<FortuneApp> createState() => _FortuneAppState();
}

class _FortuneAppState extends State<FortuneApp> with WidgetsBindingObserver {
  late final FortuneRouterDelegate _routerDelegate;
  late final FortuneRouteInformationParser _routeParser;
  ActiveScopeCubit? _ownedScopeCubit;
  ReceiptOwnerCubit? _ownedReceiptCubit;
  AmountMaskCubit? _ownedAmountMaskCubit;
  BusinessModalHostCubit? _ownedModalHostCubit;
  BillStreamCoordinationCubit? _ownedCoordinationCubit;
  AppLockController? _ownedAppLockController;
  EditorControllerRegistry? _ownedEditorRegistry;
  MaskedToastController? _ownedToastController;
  StreamSubscription<ActiveScopeState>? _scopeAnchorSyncSubscription;
  Timer? _startupTelemetryTimer;
  bool _hasTriggeredColdStartTelemetry = false;
  bool _upgradeBannerDismissed = false;
  String? _inFlightPairingUriText;

  ActiveScopeCubit get _effectiveScopeCubit =>
      widget.activeScopeCubit ?? (_ownedScopeCubit ??= ActiveScopeCubit());

  ReceiptOwnerCubit get _effectiveReceiptCubit =>
      widget.receiptOwnerCubit ?? (_ownedReceiptCubit ??= ReceiptOwnerCubit());

  AmountMaskCubit get _effectiveAmountMaskCubit =>
      widget.amountMaskCubit ?? (_ownedAmountMaskCubit ??= AmountMaskCubit());

  BusinessModalHostCubit get _effectiveModalHostCubit =>
      widget.modalHostCubit ??
      (_ownedModalHostCubit ??= BusinessModalHostCubit());

  BillStreamCoordinationCubit get _effectiveCoordinationCubit =>
      widget.billStreamCoordinationCubit ??
      (_ownedCoordinationCubit ??= BillStreamCoordinationCubit());

  AppLockController get _effectiveAppLockController =>
      widget.appLockController ??
      (_ownedAppLockController ??= AppLockController(
        secureVault: InMemorySecureVault(),
        legacyVerifierDriver: InMemoryLegacyVerifierDriver(),
      ));

  EditorControllerRegistry get _effectiveEditorRegistry =>
      widget.editorRegistry ??
      (_ownedEditorRegistry ??= EditorControllerRegistry());

  MaskedToastController get _effectiveToastController =>
      widget.toastController ??
      (_ownedToastController ??= MaskedToastController());

  bool get _effectiveRouteToOnboarding =>
      widget.routeUnauthenticatedToOnboarding ||
      widget.authOnboardingCubit != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _routerDelegate = FortuneRouterDelegate(
      editorRegistry: _effectiveEditorRegistry,
      toastController: _effectiveToastController,
      appUpdateController: widget.appUpdateController,
      enableStartupUpdateAutoCheckInTests:
          widget.enableStartupUpdateAutoCheckInTests,
      multiSessionVaultStore: widget.multiSessionVaultStore,
      initialNavIndex: widget.initialNavIndex,
      initialEditorOpen: widget.initialEditorOpen,
      initialModalOpen: widget.initialModalOpen,
      routeUnauthenticatedToOnboarding: _effectiveRouteToOnboarding,
      authOnboardingCubit: widget.authOnboardingCubit,
      userProfileCubit: widget.userProfileCubit,
      appPreferencesCubit: widget.appPreferencesCubit,
      dashboardCubit: widget.dashboardCubit,
      billsStreamCubit: widget.billsStreamCubit,
      quickAddCubit: widget.quickAddCubit,
      groupsBooksCubit: widget.groupsBooksCubit,
      accountsCubit: widget.accountsCubit,
      financeOrdersCubit: widget.financeOrdersCubit,
      goodsKeeperCubit: widget.goodsKeeperCubit,
      recurringBillsCubit: widget.recurringBillsCubit,
      dictionariesCubit: widget.dictionariesCubit,
      currenciesCubit: widget.currenciesCubit,
      billImportExportCubit: widget.billImportExportCubit,
      statsInsightsCubit: widget.statsInsightsCubit,
      diagnosticsLogsCubit: widget.diagnosticsLogsCubit,
      defaultPasswordChangePayload: widget.defaultPasswordChangePayload,
      onIncomingPairingUri: _dispatchIncomingPairingUri,
    );
    _routeParser = const FortuneRouteInformationParser();
    _bindScopeToAppLockAnchorSubscription(initialMount: true);
    _evaluateColdStartTelemetrySchedule();
  }

  /// 冷启动满 `2~3` 秒异步触发一次匿名日活心跳（覆盖未登录「连接好记服务器」引导页与已解锁主界面全场景）。
  void _evaluateColdStartTelemetrySchedule() {
    if (_hasTriggeredColdStartTelemetry || _startupTelemetryTimer != null) {
      return;
    }
    final AnonymousTelemetryHeartbeatService? service =
        widget.telemetryHeartbeatService;
    if (service == null) {
      return;
    }
    final bool inFlutterTestBinding = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');
    if (inFlutterTestBinding &&
        !widget.enableStartupTelemetryInTests &&
        !service.hasExplicitTransport) {
      return;
    }
    if (!service.shouldScheduleAutomaticTriggers &&
        !widget.enableStartupTelemetryInTests) {
      return;
    }
    _startupTelemetryTimer = Timer(
      widget.startupTelemetryDelay,
      () {
        _startupTelemetryTimer = null;
        if (!mounted) {
          return;
        }
        _hasTriggeredColdStartTelemetry = true;
        unawaited(service.triggerColdStart());
      },
    );
  }

  Future<void> _handleForegroundResumedAsync() async {
    final Future<void> Function()? hostHook = widget.onForegroundResumedAsync;
    if (hostHook != null) {
      await hostHook();
      return;
    }
    final AnonymousTelemetryHeartbeatService? telemetry =
        widget.telemetryHeartbeatService;
    if (telemetry != null) {
      await telemetry.triggerOnForegroundResumed();
    }
  }

  Future<void> _handleBackgroundPausedAsync() async {
    final Future<void> Function()? hostHook = widget.onBackgroundPausedAsync;
    if (hostHook != null) {
      await hostHook();
      return;
    }
    final AnonymousTelemetryHeartbeatService? telemetry =
        widget.telemetryHeartbeatService;
    if (telemetry != null) {
      await telemetry.triggerOnBackgroundPaused();
    }
  }

  void _bindScopeToAppLockAnchorSubscription({required bool initialMount}) {
    _scopeAnchorSyncSubscription?.cancel();
    final ActiveScopeCubit scopeCubit = _effectiveScopeCubit;
    // 初始挂载时仅在 ActiveScopeCubit 已处于认证态时正向同步，避免冲掉单测无 Scope 独立注入的预置锁锚点；
    // 后续任何会话状态跃迁（登录、注册自动登录、登出、107 失效、改密退登、换证、销户）均 100% 响应式同构同步。
    if (scopeCubit.state.snapshot.hasAuthenticatedSession || !initialMount) {
      _syncAppLockAnchorWithScopeState(scopeCubit.state);
    }
    _scopeAnchorSyncSubscription = scopeCubit.stream.listen(
      _syncAppLockAnchorWithScopeState,
    );
  }

  void _syncAppLockAnchorWithScopeState(ActiveScopeState scopeState) {
    final AppLockController lockCtrl = _effectiveAppLockController;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    if (!snap.hasAuthenticatedSession) {
      if (lockCtrl.state.lockedServerOrigin != null ||
          lockCtrl.state.lockedUsername.isNotEmpty ||
          lockCtrl.state.lockedUserId != null) {
        lockCtrl.bindLockedSessionAnchor(
          serverOrigin: null,
          username: '',
          userId: null,
        );
      }
      return;
    }
    final ServerOriginKey? resolvedOrigin =
        AppLockController.tryParseOriginFromServerId(
      serverId: snap.serverId,
      apiPrefix: snap.apiPrefix,
    );
    final String resolvedUsername = scopeState.username.trim().isNotEmpty
        ? scopeState.username.trim()
        : (scopeState.currentUser?.userInfo.username.trim() ?? '');
    if (resolvedOrigin != null) {
      lockCtrl.bindLockedSessionAnchor(
        serverOrigin: resolvedOrigin,
        username: resolvedUsername,
        userId: snap.userId,
      );
    }
  }

  @override
  void didUpdateWidget(covariant FortuneApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.legacyHttpUpgradeState != widget.legacyHttpUpgradeState) {
      _upgradeBannerDismissed = false;
    }
    if (!identical(oldWidget.activeScopeCubit, widget.activeScopeCubit) ||
        !identical(oldWidget.appLockController, widget.appLockController)) {
      _bindScopeToAppLockAnchorSubscription(initialMount: true);
    }
    final bool serviceReplaced = !identical(
      oldWidget.telemetryHeartbeatService,
      widget.telemetryHeartbeatService,
    );
    if (serviceReplaced) {
      _startupTelemetryTimer?.cancel();
      _startupTelemetryTimer = null;
      _hasTriggeredColdStartTelemetry = false;
    }
    if (serviceReplaced ||
        oldWidget.enableStartupTelemetryInTests !=
            widget.enableStartupTelemetryInTests) {
      _evaluateColdStartTelemetrySchedule();
    }
    _routerDelegate.updateHostBindings(
      editorRegistry: _effectiveEditorRegistry,
      toastController: _effectiveToastController,
      appUpdateController: widget.appUpdateController,
      enableStartupUpdateAutoCheckInTests:
          widget.enableStartupUpdateAutoCheckInTests,
      multiSessionVaultStore: widget.multiSessionVaultStore,
      initialNavIndex: widget.initialNavIndex,
      initialEditorOpen: widget.initialEditorOpen,
      initialModalOpen: widget.initialModalOpen,
      routeUnauthenticatedToOnboarding: _effectiveRouteToOnboarding,
      authOnboardingCubit: widget.authOnboardingCubit,
      userProfileCubit: widget.userProfileCubit,
      appPreferencesCubit: widget.appPreferencesCubit,
      dashboardCubit: widget.dashboardCubit,
      billsStreamCubit: widget.billsStreamCubit,
      quickAddCubit: widget.quickAddCubit,
      groupsBooksCubit: widget.groupsBooksCubit,
      accountsCubit: widget.accountsCubit,
      financeOrdersCubit: widget.financeOrdersCubit,
      goodsKeeperCubit: widget.goodsKeeperCubit,
      recurringBillsCubit: widget.recurringBillsCubit,
      dictionariesCubit: widget.dictionariesCubit,
      currenciesCubit: widget.currenciesCubit,
      billImportExportCubit: widget.billImportExportCubit,
      statsInsightsCubit: widget.statsInsightsCubit,
      diagnosticsLogsCubit: widget.diagnosticsLogsCubit,
      defaultPasswordChangePayload: widget.defaultPasswordChangePayload,
    );
  }

  Future<void> _dispatchIncomingPairingUri(Uri uri) async {
    final String raw = uri.toString();
    if (_inFlightPairingUriText == raw) {
      return;
    }
    _inFlightPairingUriText = raw;
    try {
      final BuildContext? navContext =
          _routerDelegate.navigatorKey.currentContext;
      await const FortunePinDeepLinkHandler().handleIncomingUri(
        uri: uri,
        appLockController: _effectiveAppLockController,
        activeScopeCubit: _effectiveScopeCubit,
        authOnboardingCubit: widget.authOnboardingCubit,
        toastController: _effectiveToastController,
        dialogContext: navContext,
      );
    } finally {
      _inFlightPairingUriText = null;
    }
  }

  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) async {
    final Uri uri = routeInformation.uri;
    if (FortunePinDeepLinkHandler.isPairingUri(uri)) {
      await _dispatchIncomingPairingUri(uri);
      return true;
    }
    return await super.didPushRouteInformation(routeInformation);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _startupTelemetryTimer?.cancel();
    _startupTelemetryTimer = null;
    _scopeAnchorSyncSubscription?.cancel();
    _routerDelegate.dispose();
    _ownedScopeCubit?.close();
    _ownedReceiptCubit?.close();
    _ownedAmountMaskCubit?.close();
    _ownedModalHostCubit?.close();
    _ownedCoordinationCubit?.close();
    _ownedAppLockController?.close();
    _ownedEditorRegistry?.dispose();
    _ownedToastController?.dispose();
    super.dispose();
  }

  Widget _buildMaterialRouterApp({
    required ThemeMode resolvedThemeMode,
    required FinanceColorMode resolvedColorMode,
    required FortuneBrandTheme resolvedBrandTheme,
    required Locale? resolvedLocale,
  }) {
    final ThemeData lightTheme = buildFortuneThemeData(
      brightness: Brightness.light,
      financeColorMode: resolvedColorMode,
      brandTheme: resolvedBrandTheme,
    );
    final ThemeData darkTheme = buildFortuneThemeData(
      brightness: Brightness.dark,
      financeColorMode: resolvedColorMode,
      brandTheme: resolvedBrandTheme,
    );
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (BuildContext ctx) =>
          AppLocalizations.of(ctx).appTitle,
      locale: resolvedLocale ?? const Locale('zh', 'CN'),
      themeMode: resolvedThemeMode,
      theme: lightTheme,
      darkTheme: darkTheme,
      routerDelegate: _routerDelegate,
      routeInformationParser: _routeParser,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (BuildContext context, Widget? child) {
        final MediaQueryData mq = MediaQuery.of(context);
        final HigTypographyScale effectiveScale = widget.scaleOverride ??
            HigTypographyScale.fromSystemScaler(mq.textScaler);
        if (widget.onViewportTraitsObserved != null) {
          final PostureMetrics pm = PostureMetrics.fromMediaQuery(mq);
          final String postureCode = switch (pm.layoutProfile) {
            LayoutProfile.phoneCompact =>
              mq.size.width > mq.size.height
                  ? 'PHONE_LANDSCAPE'
                  : 'PHONE_PORTRAIT',
            LayoutProfile.foldableDualScreen => 'FOLDABLE_UNFOLDED',
            LayoutProfile.foldableTabletopHalfOpened => 'FOLDABLE_HALF',
            LayoutProfile.tabletDualPaneCompactRail ||
            LayoutProfile.tabletDualPaneExpandedTree =>
              'TABLET_DUAL',
            LayoutProfile.tabletThreeColumnWorkspace => 'TABLET_TRIPLE',
          };
          widget.onViewportTraitsObserved!(
            postureCode,
            TelemetryTraitsSnapshot.bucketFontScale(effectiveScale.scaleFactor),
          );
        }

        return MediaQuery(
          data: mq.copyWith(textScaler: effectiveScale),
          child: PrivacyBlurObserver(
            appLockController: _effectiveAppLockController,
            onForegroundResumedAsync: _handleForegroundResumedAsync,
            onBackgroundPausedAsync: _handleBackgroundPausedAsync,
            child: BlocBuilder<AppLockController, AppLockViewState>(
              buildWhen: (AppLockViewState prev, AppLockViewState curr) =>
                  prev.isLocked != curr.isLocked,
              builder: (BuildContext context, AppLockViewState lockState) {
                return Stack(
                  key: const ValueKey<String>('fortune_root_security_stack'),
                  fit: StackFit.expand,
                  children: <Widget>[
                    // 【P1-SEC-01 安全修复 / 防误报】仅在 isLocked == true 硬锁定态下挂载 ExcludeFocus 阻断底层物理键盘与输入法通道（瞬态后台模糊不触发 isLocked，保留原焦点体验）。
                    ExcludeFocus(
                      excluding: lockState.isLocked,
                      child: ExcludeSemantics(
                        excluding: lockState.isLocked,
                        child: IgnorePointer(
                          ignoring: lockState.isLocked,
                          child: Stack(
                            fit: StackFit.expand,
                            children: <Widget>[
                              child ?? const SizedBox.shrink(),
                              _buildReactiveLegacyHttpUpgradeOverlay(mq),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Positioned.fill(
                      child: HigAppLockOverlay(),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildReactiveLegacyHttpUpgradeOverlay(MediaQueryData mq) {
    Widget resolveBanner({
      required ActiveScopeState scopeState,
      AuthOnboardingState? authState,
    }) {
      if (_upgradeBannerDismissed ||
          scopeState.snapshot.hasAuthenticatedSession) {
        return const SizedBox.shrink();
      }
      if (authState != null &&
          (authState.legacyHttpUpgradeBannerCleared ||
              authState.stage1Report != null)) {
        return const SizedBox.shrink();
      }
      final LegacyHttpUpgradeRequiredState? upgradeState =
          authState?.legacyHttpUpgradeBannerState ??
              widget.legacyHttpUpgradeState;
      if (upgradeState == null) {
        return const SizedBox.shrink();
      }
      return Positioned(
        left: 16.0,
        right: 16.0,
        top: HigSafeAreaMetrics.topInsetFrom(mq) > 0.0
            ? HigSafeAreaMetrics.topInsetFrom(mq) + 8.0
            : 16.0,
        child: MediaQuery.removePadding(
          context: context,
          removeTop: true,
          removeBottom: true,
          child: Material(
            type: MaterialType.transparency,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 520.0,
                ),
                child: LegacyHttpUpgradeBanner(
                  upgradeState: upgradeState,
                  onStartHttpsPinningTap: () {
                    setState(() => _upgradeBannerDismissed = true);
                    widget.authOnboardingCubit?.applyHttps8443QuickCorrection();
                  },
                  onDismissTap: () {
                    setState(() => _upgradeBannerDismissed = true);
                    final AuthOnboardingCubit? authCubit =
                        widget.authOnboardingCubit;
                    if (authCubit != null) {
                      unawaited(authCubit.dismissLegacyHttpUpgradeBanner());
                    }
                  },
                ),
              ),
            ),
          ),
        ),
      );
    }

    return BlocBuilder<ActiveScopeCubit, ActiveScopeState>(
      bloc: _effectiveScopeCubit,
      builder: (BuildContext ctx, ActiveScopeState scopeState) {
        final AuthOnboardingCubit? authCubit = widget.authOnboardingCubit;
        if (authCubit == null) {
          return resolveBanner(scopeState: scopeState);
        }
        return BlocBuilder<AuthOnboardingCubit, AuthOnboardingState>(
          bloc: authCubit,
          builder: (BuildContext ctx2, AuthOnboardingState authState) {
            return resolveBanner(
              scopeState: scopeState,
              authState: authState,
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<ActiveScopeCubit>.value(value: _effectiveScopeCubit),
        BlocProvider<ReceiptOwnerCubit>.value(value: _effectiveReceiptCubit),
        BlocProvider<AmountMaskCubit>.value(value: _effectiveAmountMaskCubit),
        BlocProvider<BusinessModalHostCubit>.value(
          value: _effectiveModalHostCubit,
        ),
        BlocProvider<BillStreamCoordinationCubit>.value(
          value: _effectiveCoordinationCubit,
        ),
        BlocProvider<AppLockController>.value(
          value: _effectiveAppLockController,
        ),
        if (widget.authOnboardingCubit != null)
          BlocProvider<AuthOnboardingCubit>.value(
            value: widget.authOnboardingCubit!,
          ),
        if (widget.userProfileCubit != null)
          BlocProvider<UserProfileCubit>.value(
            value: widget.userProfileCubit!,
          ),
        if (widget.appPreferencesCubit != null)
          BlocProvider<AppPreferencesCubit>.value(
            value: widget.appPreferencesCubit!,
          ),
        if (widget.dashboardCubit != null)
          BlocProvider<DashboardCubit>.value(value: widget.dashboardCubit!),
        if (widget.billsStreamCubit != null)
          BlocProvider<BillsStreamCubit>.value(value: widget.billsStreamCubit!),
        if (widget.quickAddCubit != null)
          BlocProvider<QuickAddCubit>.value(value: widget.quickAddCubit!),
        if (widget.groupsBooksCubit != null)
          BlocProvider<GroupsBooksCubit>.value(
            value: widget.groupsBooksCubit!,
          ),
        if (widget.accountsCubit != null)
          BlocProvider<AccountsCubit>.value(value: widget.accountsCubit!),
        if (widget.financeOrdersCubit != null)
          BlocProvider<FinanceOrdersCubit>.value(
            value: widget.financeOrdersCubit!,
          ),
        if (widget.goodsKeeperCubit != null)
          BlocProvider<GoodsKeeperCubit>.value(
            value: widget.goodsKeeperCubit!,
          ),
        if (widget.recurringBillsCubit != null)
          BlocProvider<RecurringBillsCubit>.value(
            value: widget.recurringBillsCubit!,
          ),
        if (widget.dictionariesCubit != null)
          BlocProvider<DictionariesCubit>.value(
            value: widget.dictionariesCubit!,
          ),
        if (widget.currenciesCubit != null)
          BlocProvider<CurrenciesCubit>.value(value: widget.currenciesCubit!),
        if (widget.statsInsightsCubit != null)
          BlocProvider<StatsInsightsCubit>.value(
            value: widget.statsInsightsCubit!,
          ),
        if (widget.diagnosticsLogsCubit != null)
          BlocProvider<DiagnosticsLogsCubit>.value(
            value: widget.diagnosticsLogsCubit!,
          ),
      ],
      child: widget.appPreferencesCubit == null
          ? _buildMaterialRouterApp(
              resolvedThemeMode: widget.themeMode,
              resolvedColorMode: widget.financeColorMode,
              resolvedBrandTheme: widget.brandTheme,
              resolvedLocale: widget.locale,
            )
          : BlocBuilder<AppPreferencesCubit, AppPreferencesState>(
              bloc: widget.appPreferencesCubit,
              builder: (BuildContext ctx, AppPreferencesState prefs) {
                return _buildMaterialRouterApp(
                  resolvedThemeMode: FortuneApp._mapThemeMode(prefs.themeMode),
                  resolvedColorMode:
                      FortuneApp._mapFinanceColorMode(prefs.financeColorMode),
                  resolvedBrandTheme:
                      FortuneApp._mapBrandTheme(prefs.brandTheme),
                  resolvedLocale:
                      FortuneApp._mapLocale(prefs.localePreference),
                );
              },
            ),
    );
  }
}

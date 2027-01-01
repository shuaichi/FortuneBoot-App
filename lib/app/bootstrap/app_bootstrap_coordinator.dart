import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/platform/platform_port_registry.dart';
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

/// `AppBootstrapCoordinator.bootstrap()` 产出的全栈运行时上下文句柄。
class AppBootstrapResult {
  AppBootstrapResult({
    required this.ports,
    required this.logger,
    required this.migrationReport,
    required this.recoveredPendingPinRotation,
    required this.themeMode,
    required this.financeColorMode,
    required this.locale,
    this.brandTheme = FortuneBrandTheme.vibrantCoral,
    required this.screenProtectionEnabled,
    required this.pinStore,
    required this.clockTracker,
    required this.tlsClientFactory,
    required this.activeSessionVault,
    required this.multiSessionVaultStore,
    required this.savedLoginCredentialVault,
    required this.anonymousInstallIdStore,
    required this.telemetryCounterAccumulator,
    required this.telemetryHeartbeatService,
    required this.outboxStore,
    required this.pinRotationCoordinator,
    required this.activeScopeCubit,
    required this.receiptOwnerCubit,
    required this.amountMaskCubit,
    required this.modalHostCubit,
    required this.billStreamCoordinationCubit,
    required this.dashboardCubit,
    required this.billsStreamCubit,
    required this.quickAddCubit,
    required this.appLockController,
    required this.authOnboardingApiService,
    required this.serverHistoryStore,
    required this.authOnboardingCubit,
    required this.sysProfileApiService,
    required this.userProfileCubit,
    required this.appPreferencesCubit,
    required this.groupsBooksCubit,
    required this.accountsCubit,
    required this.financeOrdersApiService,
    required this.financeOrdersCubit,
    required this.goodsKeeperApiService,
    required this.goodsKeeperCubit,
    required this.recurringBillsApiService,
    required this.recurringBillsCubit,
    required this.dictionariesCubit,
    required this.currenciesCubit,
    required this.billImportExportCubit,
    required this.diagnosticsLogsCubit,
    required this.goodsAttachmentsApiService,
    required this.importedBillsResolutionService,
    required this.statsInsightsModalsApiService,
    required this.statsInsightsApiService,
    required this.statsInsightsCubit,
    required this.editorRegistry,
    required this.toastController,
    required this.appUpdateController,
    required this.apiClientResolver,
    required Future<void> Function() foregroundResumeTask,
    this.activeApiClient,
    this.legacyHttpUpgradeState,
    this.initialOutboxFlushFuture,
    List<Timer> backgroundTimers = const <Timer>[],
  })  : _foregroundResumeTask = foregroundResumeTask,
        _backgroundTimers = backgroundTimers {
    _maskLogSyncSubscription = amountMaskCubit.stream.listen(
          (AmountMaskState next) {
        logger.maskAmountsOnIngest = next.hideAmounts;
      },
    );
  }

  final PlatformPortRegistry ports;
  final SanitizedRingLogger logger;
  final MigrationRunReport migrationReport;
  final bool recoveredPendingPinRotation;

  final ThemeMode themeMode;
  final FinanceColorMode financeColorMode;
  final FortuneBrandTheme brandTheme;
  final Locale? locale;
  final bool screenProtectionEnabled;

  final TrustedCertFingerprintStore pinStore;
  final TrustedServerClockTracker clockTracker;
  final TofuTlsHttpClientFactory tlsClientFactory;
  final ActiveSessionVault activeSessionVault;
  final MultiSessionVaultStore multiSessionVaultStore;
  final SavedLoginCredentialVault savedLoginCredentialVault;
  final AnonymousInstallIdStore anonymousInstallIdStore;
  final TelemetryCounterAccumulator telemetryCounterAccumulator;
  final AnonymousTelemetryHeartbeatService telemetryHeartbeatService;
  final ServerRevocationOutboxStore outboxStore;
  final CertPinRotationCoordinator pinRotationCoordinator;

  final ActiveScopeCubit activeScopeCubit;
  final ReceiptOwnerCubit receiptOwnerCubit;
  final AmountMaskCubit amountMaskCubit;
  final BusinessModalHostCubit modalHostCubit;
  final BillStreamCoordinationCubit billStreamCoordinationCubit;
  final DashboardCubit dashboardCubit;
  final BillsStreamCubit billsStreamCubit;
  final QuickAddCubit quickAddCubit;
  final AppLockController appLockController;
  final AuthOnboardingApiService authOnboardingApiService;
  final ServerHistoryStore serverHistoryStore;
  final AuthOnboardingCubit authOnboardingCubit;
  final SysProfileApiService sysProfileApiService;
  final UserProfileCubit userProfileCubit;
  final AppPreferencesCubit appPreferencesCubit;
  final GroupsBooksCubit groupsBooksCubit;
  final AccountsCubit accountsCubit;
  final FinanceOrdersApiService financeOrdersApiService;
  final FinanceOrdersCubit financeOrdersCubit;
  final GoodsKeeperApiService goodsKeeperApiService;
  final GoodsKeeperCubit goodsKeeperCubit;
  final RecurringBillsApiService recurringBillsApiService;
  final RecurringBillsCubit recurringBillsCubit;
  final DictionariesCubit dictionariesCubit;
  final CurrenciesCubit currenciesCubit;
  final BillImportExportCubit billImportExportCubit;
  final DiagnosticsLogsCubit diagnosticsLogsCubit;
  final GoodsAttachmentsApiService goodsAttachmentsApiService;
  final ImportedBillsResolutionService importedBillsResolutionService;
  final StatsInsightsModalsApiService statsInsightsModalsApiService;
  final StatsInsightsApiService statsInsightsApiService;
  final StatsInsightsCubit statsInsightsCubit;
  final EditorControllerRegistry editorRegistry;
  final MaskedToastController toastController;
  final AppUpdateController appUpdateController;

  final FortuneApiClient? activeApiClient;
  final FortuneApiClient? Function(ServerOriginKey origin) apiClientResolver;
  final LegacyHttpUpgradeRequiredState? legacyHttpUpgradeState;
  final Future<OutboxFlushSummary?>? initialOutboxFlushFuture;

  final Future<void> Function() _foregroundResumeTask;
  final List<Timer> _backgroundTimers;
  StreamSubscription<AmountMaskState>? _maskLogSyncSubscription;
  final List<FortuneApiClient> _createdClients = <FortuneApiClient>[];

  void registerOwnedApiClient(FortuneApiClient client) {
    if (!_createdClients.contains(client)) {
      _createdClients.add(client);
    }
  }

  /// `AppLifecycleState.resumed` 前台恢复异步补偿入口（单飞消化待注销旧票、鸿蒙墓碑重放与跨自然日匿名心跳补发）。
  Future<void> onAppForegroundResumed() => _foregroundResumeTask();

  /// `AppLifecycleState.paused` 退后台异步冲刷待上报增量遥测计数。
  Future<void> onAppBackgroundPaused() async {
    await telemetryHeartbeatService.triggerOnBackgroundPaused();
  }

  String latestViewportPostureProfile = 'PHONE_PORTRAIT';
  String latestViewportFontScaleBucket = '1.0x';

  Future<void> dispose() async {
    for (final Timer timer in _backgroundTimers) {
      timer.cancel();
    }
    await _maskLogSyncSubscription?.cancel();
    activeApiClient?.close(force: true);
    for (final FortuneApiClient c in _createdClients) {
      c.close(force: true);
    }
    appUpdateController.dispose();
    editorRegistry.dispose();
    toastController.dispose();
    await quickAddCubit.close();
    await billsStreamCubit.close();
    await dashboardCubit.close();
    await billStreamCoordinationCubit.close();
    await statsInsightsCubit.close();
    await diagnosticsLogsCubit.close();
    await billImportExportCubit.close();
    await currenciesCubit.close();
    await dictionariesCubit.close();
    await recurringBillsCubit.close();
    await goodsKeeperCubit.close();
    await financeOrdersCubit.close();
    await accountsCubit.close();
    await groupsBooksCubit.close();
    await userProfileCubit.close();
    await appPreferencesCubit.close();
    await authOnboardingCubit.close();
    await modalHostCubit.close();
    await appLockController.close();
    await amountMaskCubit.close();
    await receiptOwnerCubit.close();
    await activeScopeCubit.close();
    await multiSessionVaultStore.dispose();
    await activeSessionVault.dispose();
  }
}

/// `L1` 确定性单飞五步冷启动总装协调器（严格对齐《卷 C-01 §1.4.1.1 & §3.2 UML 图 2》）。
class AppBootstrapCoordinator {
  AppBootstrapCoordinator({
    required this.ports,
    SanitizedRingLogger? logger,
    MonotonicElapsedSource? monotonicSource,
    DnsLookupFn? dnsLookup,
    this.telemetryTransport,
    this.appUpdateTransport,
    this.operatingSystemOverride,
    this.telemetryClock,
    this.scheduleOhosCompensationTimers = false,
    this.allowDebugLoopbackHttp = false,
    this.autoHydrateScopeOnSession = true,
  })  : _logger = logger ?? SanitizedRingLogger(),
        _monotonic = monotonicSource ?? StopwatchMonotonicSource(),
        _dnsLookup = dnsLookup;

  final PlatformPortRegistry ports;
  final SanitizedRingLogger _logger;
  final MonotonicElapsedSource _monotonic;
  final DnsLookupFn? _dnsLookup;
  final TelemetryTransport? telemetryTransport;
  final AppUpdateHttpTransport? appUpdateTransport;
  final String? operatingSystemOverride;
  final DateTime Function()? telemetryClock;

  /// 生产环境可开启 `+200ms / +1s` 鸿蒙桌面卡片异步定时器补偿；测试默认关闭以免遗留未决 Timer。
  final bool scheduleOhosCompensationTimers;

  /// 是否允许本机回环明文 HTTP 联调（默认 `false` 保全 G-M1-04 / M1 零退化；`main.dart` 绑定非生产编译期常量，Release/Profile 恒为 `false`）。
  final bool allowDebugLoopbackHttp;

  /// 是否在冷启动恢复已认证会话或会话切换时自动拉取远端分组/账本真实作用域（生产与真水合测试保持 `true`；
  /// 离线 `FakeAsync` 引导单测无真实 Socket 排空循环，可显式关闭以避免后台连接定时器触发 `timersPending`）。
  final bool autoHydrateScopeOnSession;

  final AsyncMutex _bootMutex = AsyncMutex();
  final AsyncMutex _resumeFlushMutex = AsyncMutex();

  Future<AppBootstrapResult> bootstrap() {
    return _bootMutex.synchronized<AppBootstrapResult>(() async {
      final Stopwatch coldBootWatch = Stopwatch()..start();
      _logger.info('bootstrap', '开始执行好记 v2.0.3 五步确定性冷启动流水线');

      // ── Step 0: iOS 卸载重装钥匙串（Keychain）孤儿数据自动净化（严守 G-M1-03 53 键升级兼容边界） ──
      // 根因：iOS 卸载 App 会清空 SharedPreferences (NSUserDefaults)，但保留系统 Keychain (flutter_secure_storage)。
      // 精确判定：仅当 SharedPreferences 中既不存在 `fortune.v2.install_marker`，同时也不存在任何旧版 v1 历史迁移源键
      // 或存量 v2/v3 偏好键（即 SharedPreferences 完全空白 -> 100% 属于全新安装或卸载后重装）时，主动清空残留 Keychain！
      await _purgeOrphanedKeychainOnFreshInstallIfNeeded();

      // ── Step 1: 执行 53 键五阶段崩溃安全迁移（或 COMPLETED 封账后快速核验） ──
      final LegacyStorageMigrator migrator =
      ports.createLegacyStorageMigrator();
      final MigrationRunReport migrationReport =
      await migrator.migrateIfNeeded();
      await ports.legacyPreferencesDriver.writeBool(
        LegacyStorageKeys.v2InstallMarker,
        true,
      );
      _logger.info(
        'migration',
        'Step 1 迁移状态收敛完成: stage=${migrationReport.journal.stage.wireCode}, '
            'fastPath=${migrationReport.fastPathAlreadyCompleted}, '
            'corruptedLock=${migrationReport.journal.corruptedLockRecoveryRequired}, '
            'ohosCleared=${migrationReport.ohosPurgeResult.confirmedCleared}',
      );

      // ── Step 2: 换证跨存储事务崩溃自愈、持久化匿名安装 UUID 预热 & 鸿蒙卡片图 7F 墓碑补偿 ──
      final AnonymousInstallIdStore anonymousInstallIdStore =
          AnonymousInstallIdStore(secureVault: ports.secureVault);
      await anonymousInstallIdStore.getOrCreateInstallId();

      final TrustedCertFingerprintStore pinStore =
      TrustedCertFingerprintStore(secureVault: ports.secureVault);
      final TrustedServerClockTracker clockTracker = TrustedServerClockTracker(
        monotonicMillisProvider: () => _monotonic.elapsed.inMilliseconds,
      );
      final HttpsOnlyEndpointGuard endpointGuard = HttpsOnlyEndpointGuard(
        allowDebugLoopbackHttp: allowDebugLoopbackHttp,
      );
      final TofuTlsHttpClientFactory tlsClientFactory =
          TofuTlsHttpClientFactory(
        pinStore: pinStore,
        endpointGuard: endpointGuard,
        dnsLookup: _dnsLookup,
      );
      final MultiSessionVaultStore multiSessionVaultStore =
          MultiSessionVaultStore(secureVault: ports.secureVault);
      await multiSessionVaultStore.loadAllSessions();
      final SavedLoginCredentialVault savedLoginCredentialVault =
          SavedLoginCredentialVault(secureVault: ports.secureVault);
      final ActiveSessionVault activeSessionVault = ActiveSessionVault(
        secureVault: ports.secureVault,
        onJwtRotatedHook: (ActiveSessionRecord rotated) async {
          if (rotated.hasActiveJwt && (rotated.userId ?? 0) > 0) {
            await multiSessionVaultStore.updateRotatedJwt(
              serverId: rotated.serverId,
              userId: rotated.userId!,
              newJwtToken: rotated.jwtToken!,
              jwtExpiresAtEpochSeconds: rotated.jwtExpiresAtEpochSeconds,
            );
          }
        },
      );
      await activeSessionVault.loadFromVault();

      final ServerRevocationOutboxStore outboxStore =
      ServerRevocationOutboxStore(
        secureVault: ports.secureVault,
        tlsClientFactory: tlsClientFactory,
        clockTracker: clockTracker,
      );
      final AsyncMutex sharedSessionMutex = AsyncMutex();
      final CertPinRotationCoordinator pinRotationCoordinator =
      CertPinRotationCoordinator(
        secureVault: ports.secureVault,
        activeSessionVault: activeSessionVault,
        pinStore: pinStore,
        outboxStore: outboxStore,
        multiSessionVaultStore: multiSessionVaultStore,
        sessionWriteMutex: sharedSessionMutex,
      );

      final bool recoveredPendingPinRotation = await pinRotationCoordinator
          .recoverPendingRotationIfNeeded(flushOutboxAfterRecovery: false);
      if (recoveredPendingPinRotation) {
        _logger.security(
          'pin_rotation',
          'Step 2 冷启动完成未决换证事务崩溃自愈，已消除旧活跃票驻留风险',
        );
      }

      final List<Timer> scheduledTimers = <Timer>[];
      if (ports.ohosSnapshotBridge.isOhosPlatform &&
          (migrationReport.journal.ohosCompensationPending ||
              await ports.ohosSnapshotBridge.isClearRequired())) {
        await ports.ohosSnapshotBridge.purgeLegacyAndEnsureEmpty();
        if (scheduleOhosCompensationTimers) {
          scheduledTimers
            ..add(
              Timer(const Duration(milliseconds: 200), () {
                unawaited(ports.ohosSnapshotBridge.purgeLegacyAndEnsureEmpty());
              }),
            )
            ..add(
              Timer(const Duration(seconds: 1), () {
                unawaited(ports.ohosSnapshotBridge.purgeLegacyAndEnsureEmpty());
              }),
            );
        }
      }

      // ── Step 3: 水合已迁移用户偏好（hideAmounts、主题、9 角色色觉档位、语言、防截屏） ──
      final bool hideAmounts = await _readMigratedBool(
        LegacyStorageKeys.v3DashboardHideAmounts,
        fallback: false,
      );
      _logger.maskAmountsOnIngest = hideAmounts;
      final AmountMaskCubit amountMaskCubit = AmountMaskCubit(
        initialHideAmounts: hideAmounts,
      );

      final String? rawThemeMode = await ports.legacyPreferencesDriver
          .readString(LegacyStorageKeys.v3ThemeMode);
      final ThemeMode themeMode = switch (rawThemeMode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

      final String? rawColorMode = await ports.legacyPreferencesDriver
          .readString(LegacyStorageKeys.v3ColorMode);
      final FinanceColorMode financeColorMode = switch (
      ConvergedFinanceColorMode.fromStorageKey(rawColorMode)) {
        ConvergedFinanceColorMode.modeA => FinanceColorMode.modeA,
        ConvergedFinanceColorMode.modeB => FinanceColorMode.modeB,
        ConvergedFinanceColorMode.modeC => FinanceColorMode.modeC,
        ConvergedFinanceColorMode.modeD => FinanceColorMode.modeD,
      };

      final String? rawLocale = await ports.legacyPreferencesDriver
          .readString(LegacyStorageKeys.v3LocaleCode);
      final Locale resolvedLocale = FortuneApp.resolveLocaleFromPreference(
        AppLocalePreference.fromStorageCode(rawLocale),
      );

      final bool allowScreenCapture = await _readMigratedBool(
        LegacyStorageKeys.v3AllowScreenCapture,
        fallback: false,
      );
      final bool screenProtectionEnabled = !allowScreenCapture;
      await ports.screenProtection.setScreenCaptureBlocked(
        blocked: screenProtectionEnabled,
      );

      // ── Step 4: 水合会话与节点 URL（明文 http:// 零字节阻断引导 vs https:// 信道装配与吊销重放） ──
      final ActiveScopeCubit activeScopeCubit = ActiveScopeCubit(
        preferencesDriver: ports.legacyPreferencesDriver,
        sessionEpochSource: () => activeSessionVault.currentRecord.sessionEpoch,
      );
      activeSessionVault.externalEpochFloorSource =
          () => activeScopeCubit.state.snapshot.sessionEpoch;
      final ReceiptOwnerCubit receiptOwnerCubit = ReceiptOwnerCubit();
      final BusinessModalHostCubit modalHostCubit = BusinessModalHostCubit();

      final String? cachedUserInfoRaw = await ports.secureVault.read(
        namespace: VaultNamespace.activeSession,
        key: LegacyStorageKeys.v3CachedUserInfo,
      );
      final _CachedUserSummary userSummary =
      _CachedUserSummary.parse(cachedUserInfoRaw);

      final String? currentEndpointJson = await ports.legacyPreferencesDriver
          .readString(LegacyStorageKeys.v3CurrentServerEndpoint);
      final String? pendingHttpSessionRaw = await ports.secureVault.read(
        namespace: VaultNamespace.activeSession,
        key: LegacyStorageKeys.v3PendingHttpsUpgradeSession,
      );
      final String? stagedHttpsSessionRaw = await ports.secureVault.read(
        namespace: VaultNamespace.activeSession,
        key: LegacyStorageKeys.v3StagedHttpsSession,
      );

      LegacyHttpUpgradeRequiredState? legacyHttpUpgradeState;
      ServerOriginKey? activeServerOrigin;

      final _ParsedEndpointConfig endpointCfg = _ParsedEndpointConfig.parse(
        currentEndpointJson: currentEndpointJson,
        pendingHttpSessionRaw: pendingHttpSessionRaw,
        stagedHttpsSessionRaw: stagedHttpsSessionRaw,
        activeRecord: activeSessionVault.currentRecord,
        endpointGuard: endpointGuard,
      );

      if (endpointCfg.isLegacyPlainHttp) {
        // 【铁律】检出旧版 http:// 明文节点：绝不发出哪怕 1 字节探测请求，直接进入升级钉扎引导态！
        final String hostPart = endpointCfg.host.contains(':') &&
            !endpointCfg.host.startsWith('[')
            ? '[${endpointCfg.host}]'
            : endpointCfg.host;
        final String legacyUrl = endpointCfg.port.isEmpty
            ? 'http://$hostPart'
            : 'http://$hostPart:${endpointCfg.port}';
        final String suggestedHttpsUrl = 'https://$hostPart:8443';
        legacyHttpUpgradeState = LegacyHttpUpgradeRequiredState(
          legacyHttpUrl: legacyUrl,
          host: endpointCfg.host,
          legacyPort: endpointCfg.port,
          suggestedHttpsUrl: suggestedHttpsUrl,
          hasPendingJwt:
          pendingHttpSessionRaw != null && pendingHttpSessionRaw.isNotEmpty,
          cachedUsername: userSummary.username,
        );
        _logger.security(
          'https_guard',
          'Step 4 已零字节硬阻断历史明文 HTTP 节点 ($legacyUrl)，等待升级至 $suggestedHttpsUrl',
        );
      } else if (endpointCfg.host.isNotEmpty) {
        if (pendingHttpSessionRaw != null &&
            pendingHttpSessionRaw.trim().isNotEmpty) {
          await ports.secureVault.delete(
            namespace: VaultNamespace.activeSession,
            key: LegacyStorageKeys.v3PendingHttpsUpgradeSession,
          );
        }
        try {
          final int effectivePort = int.tryParse(endpointCfg.port) ??
              (endpointCfg.scheme == 'http' ? 80 : 443);
          activeServerOrigin = ServerOriginKey.fromHostPort(
            host: endpointCfg.host,
            port: effectivePort,
            apiPrefix: endpointCfg.apiPrefix,
            scheme: endpointCfg.scheme,
            endpointGuard: endpointGuard,
          );

          // 若阶段 4 迁移暂存了合法 https 会话且活跃槽尚空，提升至 ActiveSessionVault
          if (!activeSessionVault.currentRecord.hasActiveJwt &&
              endpointCfg.stagedJwt != null &&
              endpointCfg.stagedJwt!.isNotEmpty) {
            await activeSessionVault.establishSession(
              serverId: activeServerOrigin.originId,
              serverBaseUrl: activeServerOrigin.baseUri.toString(),
              userId: userSummary.userId ?? 0,
              jwtToken: endpointCfg.stagedJwt!,
              apiPrefix: activeServerOrigin.apiPrefix,
            );
            await ports.secureVault.delete(
              namespace: VaultNamespace.activeSession,
              key: LegacyStorageKeys.v3StagedHttpsSession,
            );
          }

          if (activeSessionVault.currentRecord.hasActiveJwt) {
            final ActiveSessionRecord rec = activeSessionVault.currentRecord;
            final int resolvedColdUserId =
                rec.userId ?? userSummary.userId ?? 0;
            final String? coldProfileId =
                (resolvedColdUserId > 0 && rec.jwtToken != null)
                    ? MultiSessionEntry.buildProfileId(
                        serverOriginUrl: activeServerOrigin.originUrl,
                        apiPathPrefix: rec.apiPrefix,
                        userId: resolvedColdUserId,
                      )
                    : null;
            final MultiSessionEntry? existingSavedProfile =
                coldProfileId == null
                    ? null
                    : multiSessionVaultStore.findByProfileId(coldProfileId);
            final CurrentLoginUserDto coldBootCurrentUser =
                userSummary.toCurrentLoginUser(
              rawJson: cachedUserInfoRaw,
              fallbackUserId: resolvedColdUserId,
              savedProfileFallback: existingSavedProfile,
            );
            final PersistedActiveScopeRecord? persistedScope =
                await ActiveScopeCubit.readPersistedScope(
              ports.legacyPreferencesDriver,
              serverId: rec.serverId,
              userId: resolvedColdUserId,
            );
            activeScopeCubit.establishAuthenticatedSession(
              serverId: rec.serverId,
              userId: resolvedColdUserId,
              username: coldBootCurrentUser.userInfo.username,
              currentUser: coldBootCurrentUser,
              apiPrefix: rec.apiPrefix,
              serverTimezone: rec.serverTimezone,
              roleKey: coldBootCurrentUser.roleKey,
              permissions: coldBootCurrentUser.permissions,
              groupId: persistedScope?.groupId,
              groupRole: persistedScope?.groupRole,
              bookId: persistedScope?.bookId,
              baseCurrency: persistedScope?.baseCurrency ?? 'CNY',
              activeGroupName: persistedScope?.groupName ?? '',
              activeBookName: persistedScope?.bookName ?? '',
            );
            if (coldProfileId != null && rec.jwtToken != null) {
              if (existingSavedProfile == null) {
                await multiSessionVaultStore.upsertSession(
                  MultiSessionEntry(
                    profileId: coldProfileId,
                    serverOrigin: activeServerOrigin.originUrl,
                    serverId: rec.serverId,
                    apiPathPrefix: rec.apiPrefix,
                    serverTimezone: rec.serverTimezone,
                    userId: resolvedColdUserId,
                    username: userSummary.username ?? '',
                    nickname: userSummary.nickname ?? '',
                    avatar: userSummary.avatar,
                    jwtToken: rec.jwtToken!,
                    jwtExpiresAtEpochSeconds: rec.jwtExpiresAtEpochSeconds ??
                        ActiveSessionVault.extractJwtExpOrConservativeFallback(
                          rec.jwtToken!,
                        ),
                    groupId: persistedScope?.groupId,
                    groupRoleCode: persistedScope?.groupRole.numericCode,
                    groupName: persistedScope?.groupName ?? '',
                    bookId: persistedScope?.bookId,
                    bookName: persistedScope?.bookName ?? '',
                    baseCurrency: persistedScope?.baseCurrency ?? 'CNY',
                    cachedUserInfoJson: cachedUserInfoRaw,
                    lastActiveAt: DateTime.now().toUtc().toIso8601String(),
                  ),
                );
              } else if (existingSavedProfile.jwtToken != rec.jwtToken) {
                await multiSessionVaultStore.updateRotatedJwt(
                  serverId: rec.serverId,
                  userId: resolvedColdUserId,
                  newJwtToken: rec.jwtToken!,
                  jwtExpiresAtEpochSeconds: rec.jwtExpiresAtEpochSeconds,
                );
              }
            }
          }
        } on EndpointSecurityException catch (e) {
          _logger.security(
            'https_guard',
            'Step 4 持久化节点未通过 HTTPS 安全门禁，已阻断建连: ${e.message}',
          );
          activeServerOrigin = null;
        }
      }

      final Map<String, FortuneApiClient> clientCache =
      <String, FortuneApiClient>{};
      FortuneApiClient resolveOrCreateClient(ServerOriginKey origin) {
        return clientCache.putIfAbsent('${origin.originId}${origin.apiPrefix}', () {
          return FortuneApiClient(
            origin: origin,
            tlsClientFactory: tlsClientFactory,
            activeSessionVault: activeSessionVault,
            outboxStore: outboxStore,
            clockTracker: clockTracker,
            scopeReader: activeScopeCubit,
            sessionWriteMutex: sharedSessionMutex,
          );
        });
      }

      final FortuneApiClient? activeApiClient = activeServerOrigin == null
          ? null
          : resolveOrCreateClient(activeServerOrigin);

      FortuneApiClient? resolveCurrentActiveClient() {
        final ActiveSessionRecord rec = activeSessionVault.currentRecord;
        if (rec.serverBaseUrl.trim().isNotEmpty) {
          try {
            final Uri uri = Uri.parse(rec.serverBaseUrl.trim());
            final ServerOriginKey key = ServerOriginKey.fromValidatedUri(
              uri,
              apiPrefix: rec.apiPrefix,
              endpointGuard: endpointGuard,
            );
            return resolveOrCreateClient(key);
          } on Object {
            return activeApiClient;
          }
        }
        return activeApiClient;
      }

      final ServerHistoryStore serverHistoryStore = ServerHistoryStore(
        preferencesDriver: ports.legacyPreferencesDriver,
        endpointGuard: endpointGuard,
      );
      final AuthOnboardingApiService authOnboardingApiService =
          AuthOnboardingApiService(
        apiClientResolver: resolveOrCreateClient,
        tlsClientFactory: tlsClientFactory,
        activeSessionVault: activeSessionVault,
        outboxStore: outboxStore,
        activeScopeCubit: activeScopeCubit,
        secureVault: ports.secureVault,
        multiSessionVaultStore: multiSessionVaultStore,
        savedLoginCredentialVault: savedLoginCredentialVault,
        ohosSnapshotBridge: ports.ohosSnapshotBridge,
        endpointGuard: endpointGuard,
        logger: _logger,
      );
      final AuthOnboardingCubit authOnboardingCubit = AuthOnboardingCubit(
        apiService: authOnboardingApiService,
        historyStore: serverHistoryStore,
        pinStore: pinStore,
        outboxStore: outboxStore,
        activeScopeCubit: activeScopeCubit,
        modalHostCubit: modalHostCubit,
        qrScannerPort: ports.qrScanner,
        filePickerPort: ports.filePicker,
        savedLoginCredentialVault: savedLoginCredentialVault,
        multiSessionVaultStore: multiSessionVaultStore,
        initialHttpUpgradeState: legacyHttpUpgradeState,
      );
      await authOnboardingCubit.loadLocalHistoryAndOutboxCount();

      // L1 依赖反转注入：AccountsApiService 实现 L3 GroupEnabledAccountsLookupPort 注入 GroupsBooksCubit（零 L2 横向导入）
      final AccountsApiService accountsApiService = AccountsApiService(
        apiClientProvider: resolveCurrentActiveClient,
      );
      final GroupsBooksApiService groupsBooksApiService = GroupsBooksApiService(
        apiClientProvider: resolveCurrentActiveClient,
      );
      final GroupsBooksCubit groupsBooksCubit = GroupsBooksCubit(
        apiService: groupsBooksApiService,
        activeScopeCubit: activeScopeCubit,
        accountsLookupPort: accountsApiService,
        preferencesDriver: ports.legacyPreferencesDriver,
        modalHostCubit: modalHostCubit,
        autoHydrateOnSession: autoHydrateScopeOnSession,
      );
      final BillStreamCoordinationCubit billStreamCoordinationCubit =
          BillStreamCoordinationCubit();
      final AccountsCubit accountsCubit = AccountsCubit(
        apiService: accountsApiService,
        activeScopeCubit: activeScopeCubit,
        modalHostCubit: modalHostCubit,
        coordinationCubit: billStreamCoordinationCubit,
        autoLoadOnInit: autoHydrateScopeOnSession,
      );
      final DictionariesApiService dictionariesApiService =
          DictionariesApiService(
        apiClientProvider: resolveCurrentActiveClient,
      );
      final DictionariesCubit dictionariesCubit = DictionariesCubit(
        apiService: dictionariesApiService,
        activeScopeCubit: activeScopeCubit,
        modalHostCubit: modalHostCubit,
        coordinationCubit: billStreamCoordinationCubit,
        autoLoadOnInit: autoHydrateScopeOnSession,
      );
      ServerNodeBaselineInfo resolveNodeBaseline() {
        final Stage1FourStepProbeReport? probe =
            authOnboardingCubit.state.stage1Report;
        if (probe == null) {
          return const ServerNodeBaselineInfo.modernFreeze();
        }
        return ServerNodeBaselineInfo.fromProbe(
          apiVersion: probe.apiVersion,
          registerEnabled: probe.config.registerEnabled,
          passwordRsaTransportSupported:
          probe.config.passwordRsaTransportSupported,
        );
      }

      final DashboardCubit dashboardCubit = DashboardCubit(
        apiService: DashboardApiService(
          apiClientProvider: resolveCurrentActiveClient,
        ),
        activeScopeCubit: activeScopeCubit,
        preferencesStore: DashboardPreferencesStore(
          preferencesDriver: ports.legacyPreferencesDriver,
        ),
        dictionariesLookupPort: dictionariesApiService,
        coordinationCubit: billStreamCoordinationCubit,
        modalHostCubit: modalHostCubit,
        nodeBaselineProvider: resolveNodeBaseline,
      );
      final BillsApiService billsApiService = BillsApiService(
        apiClientProvider: resolveCurrentActiveClient,
      );
      final BillImportExportApiService billImportExportApiService =
      BillImportExportApiService(
        apiClientProvider: resolveCurrentActiveClient,
        billsApiService: billsApiService,
      );
      final BillsStreamCubit billsStreamCubit = BillsStreamCubit(
        apiService: billsApiService,
        activeScopeCubit: activeScopeCubit,
        dictionariesLookupPort: dictionariesApiService,
        accountsLookupPort: accountsApiService,
        receiptOwnerCubit: receiptOwnerCubit,
        coordinationCubit: billStreamCoordinationCubit,
        modalHostCubit: modalHostCubit,
        importExportApiService: billImportExportApiService,
        documentExportPort: ports.documentExport,
        nodeBaselineProvider: resolveNodeBaseline,
        autoProbeMultiBillTypesWhenUnknown: true,
      );

      final CurrenciesApiService currenciesApiService = CurrenciesApiService(
        apiClientProvider: resolveCurrentActiveClient,
      );
      final CurrenciesCubit currenciesCubit = CurrenciesCubit(
        apiService: currenciesApiService,
        activeScopeCubit: activeScopeCubit,
      );
      final DiagnosticsLogsCubit diagnosticsLogsCubit = DiagnosticsLogsCubit(
        apiService: AuditLogsApiService(
          apiClientProvider: resolveCurrentActiveClient,
        ),
        activeScopeCubit: activeScopeCubit,
        ringLogger: _logger,
        documentExportPort: ports.documentExport,
        modalHostCubit: modalHostCubit,
      );

      final GoodsAttachmentsApiService goodsAttachmentsApiService =
      GoodsAttachmentsApiService(
        apiClientProvider: resolveCurrentActiveClient,
      );
      final ImportedBillsResolutionService importedBillsResolutionService =
      ImportedBillsResolutionService(
        apiClientProvider: resolveCurrentActiveClient,
      );
      final BillImportExportCubit billImportExportCubit =
      BillImportExportCubit(
        apiService: billImportExportApiService,
        activeScopeCubit: activeScopeCubit,
        importedBillsResolutionService: importedBillsResolutionService,
        documentExportPort: ports.documentExport,
        filePickerPort: ports.filePicker,
        modalHostCubit: modalHostCubit,
        coordinationCubit: billStreamCoordinationCubit,
        nodeBaselineProvider: resolveNodeBaseline,
      );
      final StatsInsightsModalsApiService statsInsightsModalsApiService =
      StatsInsightsModalsApiService(
        apiClientProvider: resolveCurrentActiveClient,
      );

      AppPreferencesCubit? latePrefsCubit;
      AppLockController? lateAppLockController;
      AppBootstrapResult? lateResultRef;
      final TelemetryCounterAccumulator telemetryCounterAccumulator =
          TelemetryCounterAccumulator(
        preferencesDriver: ports.legacyPreferencesDriver,
      );
      await telemetryCounterAccumulator.hydrateFromStorage();
      TelemetryCounterAccumulator.activeInstance = telemetryCounterAccumulator;

      final String? effectiveTelemetryOsOverride = operatingSystemOverride ??
          (ports.ohosSnapshotBridge.isOhosPlatform ? 'ohos' : null);
      final AnonymousTelemetryHeartbeatService telemetryHeartbeatService =
          AnonymousTelemetryHeartbeatService(
        installIdStore: anonymousInstallIdStore,
        counterAccumulator: telemetryCounterAccumulator,
        transport: telemetryTransport,
        operatingSystemOverride: effectiveTelemetryOsOverride,
        clock: telemetryClock,
        traitsProvider: (String normalizedLocale) {
          final RequestScopeSnapshot scopeSnap =
              activeScopeCubit.currentScopeSnapshot;
          final String serverRef = scopeSnap.serverId.trim().isNotEmpty
              ? scopeSnap.serverId
              : (authOnboardingCubit.state.connectedOrigin?.originUrl ?? '');
          final bool hasConn =
              scopeSnap.hasAuthenticatedSession || serverRef.trim().isNotEmpty;
          final String connState =
              TelemetryTraitsSnapshot.classifyConnectionState(
            hasActiveConnection: hasConn,
            rawServerUrlOrHost: serverRef,
          );
          String pairingMethod = telemetryCounterAccumulator.lastPairingMethod;
          if (pairingMethod == 'NONE' && hasConn) {
            final bool hasPinnedCert =
                (authOnboardingCubit.state.pinnedSha256Fingerprint ?? '')
                    .trim()
                    .isNotEmpty;
            pairingMethod = hasPinnedCert ? 'MANUAL_PIN' : 'PUBLIC_CA';
          }
          int sessionCount = multiSessionVaultStore.cachedSessions.length;
          final int authSaved =
              authOnboardingCubit.state.savedMultiSessions.length;
          if (authSaved > sessionCount) {
            sessionCount = authSaved;
          }
          if (sessionCount == 0 && scopeSnap.hasAuthenticatedSession) {
            sessionCount = 1;
          }
          final AppPreferencesState? pState = latePrefsCubit?.state;
          final String brandName =
              pState?.brandTheme.name ?? ConvergedBrandThemeId.vibrantCoral.name;
          final String brightnessCode = switch (pState?.themeMode) {
            AppThemePreferenceMode.light => 'LIGHT',
            AppThemePreferenceMode.dark => 'DARK',
            AppThemePreferenceMode.system || null => 'SYSTEM',
          };
          final String financeCode = switch (pState?.financeColorMode) {
            ConvergedFinanceColorMode.modeB => 'MODE_B',
            ConvergedFinanceColorMode.modeC => 'MODE_C',
            ConvergedFinanceColorMode.modeD => 'MODE_D',
            ConvergedFinanceColorMode.modeA || null => 'MODE_A',
          };
          final AppLockViewState? lockState = lateAppLockController?.state;
          final String lockMode = (lockState == null || !lockState.enabled)
              ? 'OFF'
              : (lockState.biometricEnabled ? 'BIOMETRIC' : 'PIN_OR_PATTERN');

          return TelemetryTraitsSnapshot(
            connectionState: connState,
            pairingMethod: pairingMethod,
            sessionCountBucket:
                TelemetryTraitsSnapshot.bucketSessionCount(sessionCount),
            brandTheme: brandName,
            themeBrightness: brightnessCode,
            financeColorMode: financeCode,
            postureProfile:
                lateResultRef?.latestViewportPostureProfile ?? 'PHONE_PORTRAIT',
            fontScaleBucket:
                lateResultRef?.latestViewportFontScaleBucket ?? '1.0x',
            appLocale: normalizedLocale,
            appLockMode: lockMode,
            amountMaskDefault:
                (pState?.defaultHideAmounts ?? false) ? 'ON' : 'OFF',
            leftHandedMode: (pState?.leftHandedMode ?? false) ? 'ON' : 'OFF',
          );
        },
        localeProvider: () {
          final AppLocalePreference? pref =
              latePrefsCubit?.state.localePreference;
          if (pref != null && pref != AppLocalePreference.system) {
            final Locale mapped = FortuneApp.resolveLocaleFromPreference(pref);
            final String cc = mapped.countryCode ?? '';
            return cc.isNotEmpty
                ? '${mapped.languageCode}_$cc'
                : AnonymousTelemetryPlatform.normalizeLocaleTag(
                    mapped.languageCode,
                  );
          }
          return AnonymousTelemetryPlatform.normalizeLocaleTag(null);
        },
      );

      Future<OutboxFlushSummary?> flushPendingRevocationsSafely() {
        return _resumeFlushMutex.synchronized<OutboxFlushSummary?>(() async {
          final List<ServerRevocationOutboxRecord> pending =
          await outboxStore.loadAllRecords();
          if (pending.isEmpty) {
            return null;
          }
          try {
            final OutboxFlushSummary summary = await outboxStore.flushOutbox();
            _logger.info(
              'revocation_outbox',
              '异步重放待注销旧票完成: processed=${summary.outcomesByDedupKey.length}, '
                  'remaining=${summary.remainingCount}',
            );
            return summary;
          } on Object catch (e) {
            _logger.warning('revocation_outbox', '重放待注销旧票暂态延后: $e');
            return null;
          }
        });
      }

      Future<void> onForegroundResumedTask() async {
        final Future<TelemetryHeartbeatAttemptResult> heartbeatFuture =
            telemetryHeartbeatService.triggerOnForegroundResumed();
        if (ports.ohosSnapshotBridge.isOhosPlatform &&
            await ports.ohosSnapshotBridge.isClearRequired()) {
          await ports.ohosSnapshotBridge.purgeLegacyAndEnsureEmpty();
        }
        await flushPendingRevocationsSafely();
        await heartbeatFuture;
      }

      Future<OutboxFlushSummary?>? initialOutboxFlushFuture;
      if (legacyHttpUpgradeState == null) {
        initialOutboxFlushFuture = flushPendingRevocationsSafely();
      }

      // ── Step 5: 首帧前水合应用锁与 CorruptedLockRecoveryRequired（确保未解锁前 0 帧裸露） ──
      final AppLockController appLockController = AppLockController(
        secureVault: ports.secureVault,
        legacyVerifierDriver: ports.legacyVerifierDriver,
        biometricPort: ports.biometric,
        activeSessionVault: activeSessionVault,
        apiClientResolver: resolveOrCreateClient,
        monotonicSource: _monotonic,
        logger: _logger,
        onCorruptedFlagClearedHook: () async {
          final MigrationJournalV1 current = await migrator.readJournal();
          if (current.corruptedLockRecoveryRequired) {
            final MigrationJournalV1 cleared = current.copyWith(
              corruptedLockRecoveryRequired: false,
              clearCorruptedLockReason: true,
            );
            await ports.secureVault.write(
              namespace: VaultNamespace.migrationJournal,
              key: LegacyStorageKeys.v3MigrationJournalKey,
              value: cleared.toJsonString(),
            );
          }
        },
        onUnauthenticatedResetHook: () async {
          activeScopeCubit.invalidateSessionEpoch(
            reason: 'unauthenticated_corrupted_lock_reset',
          );
          if (ports.ohosSnapshotBridge.isOhosPlatform) {
            await ports.ohosSnapshotBridge.purgeLegacyAndEnsureEmpty();
          }
        },
      );

      final bool hasAuthenticatedColdBootSession =
          activeSessionVault.currentRecord.hasActiveJwt;
      await appLockController.initializeOnColdBoot(
        lockedServerOrigin:
            hasAuthenticatedColdBootSession ? activeServerOrigin : null,
        lockedUsername: hasAuthenticatedColdBootSession
            ? (userSummary.username ?? '')
            : '',
        lockedUserId: hasAuthenticatedColdBootSession
            ? (activeSessionVault.currentRecord.userId ?? userSummary.userId)
            : null,
      );

      // 将 AppLockController 双向接入认证、个人资料与 TLS 换证协调器，实现全切点零滞后锚点同步
      lateAppLockController = appLockController;
      authOnboardingCubit.bindAppLockController(appLockController);
      pinRotationCoordinator
        ..appLockController = appLockController
        ..onReauthenticationRequired = (String _) async {
          activeScopeCubit.invalidateSessionEpoch(reason: 'CERT_PIN_ROTATED');
          appLockController.bindLockedSessionAnchor(
            serverOrigin: null,
            username: '',
            userId: null,
          );
        };

      final EditorControllerRegistry editorRegistry =
      EditorControllerRegistry();
      final MaskedToastController toastController = MaskedToastController();

      final FinanceOrdersApiService financeOrdersApiService =
          FinanceOrdersApiService(
        apiClientProvider: resolveCurrentActiveClient,
      );
      final FinanceOrdersCubit financeOrdersCubit = FinanceOrdersCubit(
        apiService: financeOrdersApiService,
        activeScopeCubit: activeScopeCubit,
        coordinationCubit: billStreamCoordinationCubit,
        modalHostCubit: modalHostCubit,
        documentExportPort: ports.documentExport,
        toastController: toastController,
      );

      final GoodsKeeperApiService goodsKeeperApiService = GoodsKeeperApiService(
        apiClientProvider: resolveCurrentActiveClient,
      );
      final GoodsKeeperCubit goodsKeeperCubit = GoodsKeeperCubit(
        apiService: goodsKeeperApiService,
        activeScopeCubit: activeScopeCubit,
        dictionariesLookupPort: dictionariesApiService,
        filePickerPort: ports.filePicker,
        documentExportPort: ports.documentExport,
        imageSavePort: ports.imageSave,
        modalHostCubit: modalHostCubit,
        toastController: toastController,
        nodeBaselineProvider: resolveNodeBaseline,
      );

      final RecurringBillsApiService recurringBillsApiService =
          RecurringBillsApiService(
        apiClientProvider: resolveCurrentActiveClient,
      );
      final RecurringBillsCubit recurringBillsCubit = RecurringBillsCubit(
        apiService: recurringBillsApiService,
        activeScopeCubit: activeScopeCubit,
        dictionariesLookupPort: dictionariesApiService,
        accountsLookupPort: accountsApiService,
        coordinationCubit: billStreamCoordinationCubit,
        toastController: toastController,
      );

      final StatsInsightsApiService statsInsightsApiService =
          StatsInsightsApiService(
        apiClientProvider: resolveCurrentActiveClient,
      );
      final StatsInsightsCubit statsInsightsCubit = StatsInsightsCubit(
        apiService: statsInsightsApiService,
        activeScopeCubit: activeScopeCubit,
        modalsApiService: statsInsightsModalsApiService,
        preferencesStore: StatsPreferencesStore(
          preferencesDriver: ports.legacyPreferencesDriver,
        ),
        orderSummaryLookupPort: financeOrdersApiService,
        accountsLookupPort: accountsApiService,
        dictionariesLookupPort: dictionariesApiService,
        documentExportPort: ports.documentExport,
        coordinationCubit: billStreamCoordinationCubit,
        modalHostCubit: modalHostCubit,
        toastController: toastController,
      );

      // 共享五元组 AES-256-GCM 双槽草稿主密钥环与持久化仓库（确保极速记账落盘与自助销户作用域粉碎 100% 同源）
      final DraftKeyringStore draftKeyringStore = DraftKeyringStore(
        secureVault: ports.secureVault,
      );
      final EncryptedDraftAndPendingStore encryptedDraftStore =
          EncryptedDraftAndPendingStore(
        preferencesDriver: ports.legacyPreferencesDriver,
        keyringStore: draftKeyringStore,
      );

      final QuickAddCubit quickAddCubit = QuickAddCubit(
        apiService: QuickAddApiService(
          apiClientProvider: resolveCurrentActiveClient,
          orderV2Port: financeOrdersApiService,
        ),
        activeScopeCubit: activeScopeCubit,
        dictionariesLookupPort: dictionariesApiService,
        accountsLookupPort: accountsApiService,
        fxRateLookupPort: currenciesApiService,
        scopeGovernanceLookupPort: groupsBooksApiService,
        filePickerPort: ports.filePicker,
        preferencesDriver: ports.legacyPreferencesDriver,
        secureVault: ports.secureVault,
        encryptedStore: encryptedDraftStore,
        receiptOwnerCubit: receiptOwnerCubit,
        coordinationCubit: billStreamCoordinationCubit,
        toastController: toastController,
        clockTrackerProvider: () => clockTracker,
        nodeBaselineProvider: resolveNodeBaseline,
      );

      final SysProfileApiService sysProfileApiService = SysProfileApiService(
        apiClientProvider: resolveCurrentActiveClient,
        activeSessionVault: activeSessionVault,
        outboxStore: outboxStore,
        activeScopeCubit: activeScopeCubit,
        appLockController: appLockController,
        draftAndPendingStore: encryptedDraftStore,
        draftKeyringStore: draftKeyringStore,
        secureVault: ports.secureVault,
        multiSessionVaultStore: multiSessionVaultStore,
        savedLoginCredentialVault: savedLoginCredentialVault,
        ohosSnapshotBridge: ports.ohosSnapshotBridge,
        endpointGuard: endpointGuard,
        passwordRsaTransportSupportedProvider: () =>
            authOnboardingCubit.state.stage1Report?.config
                .passwordRsaTransportSupported,
        cachedRsaPublicKeyProvider: () =>
            authOnboardingCubit.state.stage1Report?.rsaPublicKeyBase64,
        onReloginRequiredWithUsername: (String username) {
          authOnboardingCubit.routeToLoginAfterCredentialLifecycle(
            prefillUsername: username,
            notice: latePrefsCubit?.state.localePreference == AppLocalePreference.en
                ? 'Password updated. Please sign in again.'
                : '登录密码已更新，请使用新密码重新登录',
          );
        },
        onAccountDeletedRoutedToLogin: () {
          authOnboardingCubit.routeToLoginAfterCredentialLifecycle(
            notice: latePrefsCubit?.state.localePreference == AppLocalePreference.en
                ? 'Account deleted and local scoped data securely wiped.'
                : '当前账号已完成自助注销与本机作用域级数据粉碎',
          );
        },
        logger: _logger,
      );

      final UserProfileCubit userProfileCubit = UserProfileCubit(
        profilePort: sysProfileApiService,
        activeScopeCubit: activeScopeCubit,
        groupsPrecheckPort: groupsBooksApiService,
        filePickerPort: ports.filePicker,
        modalHostCubit: modalHostCubit,
        toastController: toastController,
        passwordRsaTransportSupportedProvider: () =>
            authOnboardingCubit.state.stage1Report?.config
                .passwordRsaTransportSupported,
      );

      final AppPreferencesStore appPreferencesStore = AppPreferencesStore(
        preferencesDriver: ports.legacyPreferencesDriver,
      );
      final AppPreferencesState initialPrefsState =
          await appPreferencesStore.loadInitialState();
      final AppPreferencesCubit appPreferencesCubit = latePrefsCubit = AppPreferencesCubit(
        store: appPreferencesStore,
        initialState: initialPrefsState,
        amountMaskCubit: amountMaskCubit,
        screenProtectionPort: ports.screenProtection,
        ohosSnapshotBridge: ports.ohosSnapshotBridge,
        dashboardLayoutResetPort: dashboardCubit,
        statsLayoutResetPort: statsInsightsCubit,
        monthStartDaySyncListeners: <MonthStartDaySyncPort>[
          dashboardCubit,
          statsInsightsCubit,
        ],
        serverDisplayConfigLoader: () => statsInsightsApiService
            .fetchDisplayConfig(authorizer: activeScopeCubit.state.authorizer),
      );

      final AppUpdateController appUpdateController = AppUpdateController(
        service: InAppUpdateService(
          transport: appUpdateTransport,
          preferencesDriver: ports.legacyPreferencesDriver,
          installIdStore: anonymousInstallIdStore,
          operatingSystemOverride: effectiveTelemetryOsOverride,
        ),
        updaterPort: ports.appUpdater,
        operatingSystemOverride: effectiveTelemetryOsOverride,
      );

      final AppBootstrapResult result = AppBootstrapResult(
        ports: ports,
        logger: _logger,
        migrationReport: migrationReport,
        recoveredPendingPinRotation: recoveredPendingPinRotation,
        themeMode: themeMode,
        financeColorMode: financeColorMode,
        brandTheme: FortuneBrandTheme.fromConverged(initialPrefsState.brandTheme),
        locale: resolvedLocale,
        screenProtectionEnabled: screenProtectionEnabled,
        pinStore: pinStore,
        clockTracker: clockTracker,
        tlsClientFactory: tlsClientFactory,
        activeSessionVault: activeSessionVault,
        multiSessionVaultStore: multiSessionVaultStore,
        savedLoginCredentialVault: savedLoginCredentialVault,
        anonymousInstallIdStore: anonymousInstallIdStore,
        telemetryCounterAccumulator: telemetryCounterAccumulator,
        telemetryHeartbeatService: telemetryHeartbeatService,
        outboxStore: outboxStore,
        pinRotationCoordinator: pinRotationCoordinator,
        activeScopeCubit: activeScopeCubit,
        receiptOwnerCubit: receiptOwnerCubit,
        amountMaskCubit: amountMaskCubit,
        modalHostCubit: modalHostCubit,
        billStreamCoordinationCubit: billStreamCoordinationCubit,
        dashboardCubit: dashboardCubit,
        billsStreamCubit: billsStreamCubit,
        quickAddCubit: quickAddCubit,
        appLockController: appLockController,
        authOnboardingApiService: authOnboardingApiService,
        serverHistoryStore: serverHistoryStore,
        authOnboardingCubit: authOnboardingCubit,
        sysProfileApiService: sysProfileApiService,
        userProfileCubit: userProfileCubit,
        appPreferencesCubit: appPreferencesCubit,
        groupsBooksCubit: groupsBooksCubit,
        accountsCubit: accountsCubit,
        financeOrdersApiService: financeOrdersApiService,
        financeOrdersCubit: financeOrdersCubit,
        goodsKeeperApiService: goodsKeeperApiService,
        goodsKeeperCubit: goodsKeeperCubit,
        recurringBillsApiService: recurringBillsApiService,
        recurringBillsCubit: recurringBillsCubit,
        dictionariesCubit: dictionariesCubit,
        currenciesCubit: currenciesCubit,
        billImportExportCubit: billImportExportCubit,
        diagnosticsLogsCubit: diagnosticsLogsCubit,
        goodsAttachmentsApiService: goodsAttachmentsApiService,
        importedBillsResolutionService: importedBillsResolutionService,
        statsInsightsModalsApiService: statsInsightsModalsApiService,
        statsInsightsApiService: statsInsightsApiService,
        statsInsightsCubit: statsInsightsCubit,
        editorRegistry: editorRegistry,
        toastController: toastController,
        appUpdateController: appUpdateController,
        activeApiClient: activeApiClient,
        apiClientResolver: resolveOrCreateClient,
        legacyHttpUpgradeState: legacyHttpUpgradeState,
        initialOutboxFlushFuture: initialOutboxFlushFuture,
        foregroundResumeTask: onForegroundResumedTask,
        backgroundTimers: scheduledTimers,
      );
      lateResultRef = result;
      for (final FortuneApiClient c in clientCache.values) {
        result.registerOwnedApiClient(c);
      }
      coldBootWatch.stop();
      await telemetryCounterAccumulator.increment(
        TelemetryEventKeys.bucketColdBootDurationMs(
          coldBootWatch.elapsedMilliseconds,
        ),
      );
      return result;
    });
  }

  Future<void> _purgeOrphanedKeychainOnFreshInstallIfNeeded() async {
    final LegacyPreferencesDriver prefs = ports.legacyPreferencesDriver;
    final bool? hasInstallMarker =
        await prefs.readBool(LegacyStorageKeys.v2InstallMarker);
    if (hasInstallMarker == true) {
      return;
    }

    for (final String legacyKey
        in LegacyStorageKeys.stage5SharedPrefsPurgeAll29Keys) {
      if (await prefs.containsKey(legacyKey)) {
        return;
      }
    }
    if (await prefs.containsKey(LegacyStorageKeys.calendarMonthStartDayAlias)) {
      return;
    }
    for (final String v3Key in LegacyStorageKeys.knownV3SharedPrefsProbeKeys) {
      if (await prefs.containsKey(v3Key)) {
        return;
      }
    }

    // SharedPreferences 完全空白：确证为全新安装或 iOS 卸载后重装，净化全部残留 Keychain 命名空间与旧锁校验串
    for (final VaultNamespace ns in VaultNamespace.values) {
      await ports.secureVault.clearNamespace(ns);
    }
    await ports.legacyVerifierDriver.purgeLegacyVerifier();
    await prefs.writeBool(LegacyStorageKeys.v2InstallMarker, true);
    _logger.security(
      'keychain_hygiene',
      'Step 0 检测到空白 SharedPreferences（全新安装或 iOS 卸载重装），已净化残留 Keychain 孤儿数据并写入 install_marker',
    );
  }

  Future<bool> _readMigratedBool(String key, {required bool fallback}) async {
    final bool? directBool = await ports.legacyPreferencesDriver.readBool(key);
    if (directBool != null) {
      return directBool;
    }
    final String? rawStr = await ports.legacyPreferencesDriver.readString(key);
    if (rawStr == 'true') {
      return true;
    }
    if (rawStr == 'false') {
      return false;
    }
    return fallback;
  }
}

class _CachedUserSummary {
  const _CachedUserSummary({
    this.userId,
    this.username,
    this.nickname,
    this.avatar,
    this.roleKey = '',
    this.permissions = const <String>{},
  });

  factory _CachedUserSummary.parse(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) {
      return const _CachedUserSummary();
    }
    try {
      final Object? decoded = jsonDecode(rawJson);
      if (decoded is! Map) {
        return const _CachedUserSummary();
      }
      final Object? nestedUser = decoded['userInfo'];
      final Map<Object?, Object?> infoMap =
      nestedUser is Map ? nestedUser : decoded;
      final Object? rawId = infoMap['userId'] ?? decoded['userId'];
      final int? uid = switch (rawId) {
        final int v => v,
        final num v => v.toInt(),
        final String s => int.tryParse(s.trim()),
        _ => null,
      };
      final String? uname = (infoMap['username'] ??
          infoMap['userName'] ??
          decoded['username'] ??
          decoded['userName'])
          ?.toString()
          .trim();
      final String? nick = (infoMap['nickname'] ??
              infoMap['nickName'] ??
              decoded['nickname'] ??
              decoded['nickName'])
          ?.toString()
          .trim();
      final String? av = (infoMap['avatar'] ?? decoded['avatar'])
          ?.toString()
          .trim();
      final String rKey = decoded['roleKey']?.toString().trim() ?? '';
      final Object? rawPerms = decoded['permissions'];
      final Set<String> perms = rawPerms is Iterable
          ? rawPerms
          .map((Object? e) => e?.toString().trim() ?? '')
          .where((String s) => s.isNotEmpty)
          .toSet()
          : const <String>{};
      return _CachedUserSummary(
        userId: uid,
        username: (uname != null && uname.isNotEmpty) ? uname : null,
        nickname: (nick != null && nick.isNotEmpty) ? nick : null,
        avatar: (av != null && av.isNotEmpty) ? av : null,
        roleKey: rKey,
        permissions: perms,
      );
    } on FormatException {
      return const _CachedUserSummary();
    }
  }

  final int? userId;
  final String? username;
  final String? nickname;
  final String? avatar;
  final String roleKey;
  final Set<String> permissions;

  /// 冷启动还原完整 `CurrentLoginUserDto`（完整保留 `nickname`、`avatar`、`roleKey` 与 `permissions`，消除顶栏头像首字母从昵称退化为账号名的跳变）。
  CurrentLoginUserDto toCurrentLoginUser({
    required String? rawJson,
    required int fallbackUserId,
    MultiSessionEntry? savedProfileFallback,
  }) {
    CurrentLoginUserDto? parsedDto;
    final String? candidateJson =
        (rawJson != null && rawJson.trim().isNotEmpty)
            ? rawJson
            : savedProfileFallback?.cachedUserInfoJson;
    if (candidateJson != null && candidateJson.trim().isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(candidateJson);
        if (decoded is Map) {
          parsedDto = CurrentLoginUserDto.fromJson(
            decoded.map<String, Object?>(
              (Object? k, Object? v) =>
                  MapEntry<String, Object?>(k.toString(), v),
            ),
          );
        }
      } on Object {
        parsedDto = null;
      }
    }

    final UserDto? baseInfo = parsedDto?.userInfo;
    final int resolvedId = (baseInfo != null && baseInfo.userId > 0)
        ? baseInfo.userId
        : (fallbackUserId > 0 ? fallbackUserId : (userId ?? 0));
    final String resolvedUsername =
        (baseInfo != null && baseInfo.username.isNotEmpty)
            ? baseInfo.username
            : (username ?? savedProfileFallback?.username ?? '');
    final String resolvedNickname =
        (baseInfo != null && baseInfo.nickname.isNotEmpty)
            ? baseInfo.nickname
            : (nickname ?? savedProfileFallback?.nickname ?? '');
    final String resolvedAvatar =
        (baseInfo != null && baseInfo.avatar.isNotEmpty)
            ? baseInfo.avatar
            : (avatar ?? savedProfileFallback?.avatar ?? '');
    final String resolvedRoleKey =
        (parsedDto != null && parsedDto.roleKey.isNotEmpty)
            ? parsedDto.roleKey
            : roleKey;
    final Set<String> resolvedPermissions =
        (parsedDto != null && parsedDto.permissions.isNotEmpty)
            ? parsedDto.permissions
            : permissions;

    return CurrentLoginUserDto(
      userInfo: UserDto(
        userId: resolvedId,
        roleId: baseInfo?.roleId,
        roleName: baseInfo?.roleName ?? '',
        username: resolvedUsername,
        nickname: resolvedNickname,
        userType: baseInfo?.userType ?? 0,
        email: baseInfo?.email ?? '',
        phoneNumber: baseInfo?.phoneNumber ?? '',
        sex: baseInfo?.sex ?? 0,
        avatar: resolvedAvatar,
        status: baseInfo?.status ?? 1,
        loginIp: baseInfo?.loginIp ?? '',
        remark: baseInfo?.remark ?? '',
      ),
      roleKey: resolvedRoleKey,
      permissions: resolvedPermissions,
    );
  }
}

class _ParsedEndpointConfig {
  const _ParsedEndpointConfig({
    required this.isLegacyPlainHttp,
    this.scheme = 'https',
    required this.host,
    required this.port,
    this.apiPrefix = '',
    this.stagedJwt,
  });

  factory _ParsedEndpointConfig.parse({
    required String? currentEndpointJson,
    required String? pendingHttpSessionRaw,
    required String? stagedHttpsSessionRaw,
    required ActiveSessionRecord activeRecord,
    HttpsOnlyEndpointGuard endpointGuard = const HttpsOnlyEndpointGuard(),
  }) {
    // 优先检查当前已建立的活跃 HTTPS 会话与暂存 HTTPS 会话；一旦用户已切入合法 HTTPS，绝不让历史 pendingHttpSession 反客为主！
    if (activeRecord.serverBaseUrl.trim().isNotEmpty) {
      final Uri? uri = Uri.tryParse(activeRecord.serverBaseUrl.trim());
      if (uri != null && uri.host.isNotEmpty) {
        final String scheme = uri.scheme.toLowerCase();
        if (scheme != 'https' &&
            !endpointGuard.isAllowedDebugLoopbackHttpUri(uri)) {
          return _ParsedEndpointConfig(
            isLegacyPlainHttp: true,
            host: uri.host,
            port: uri.hasPort ? '${uri.port}' : '',
          );
        }
        return _ParsedEndpointConfig(
          isLegacyPlainHttp: false,
          scheme: scheme,
          host: uri.host,
          port: uri.hasPort ? '${uri.port}' : (scheme == 'http' ? '80' : '443'),
          apiPrefix: activeRecord.apiPrefix,
          stagedJwt: activeRecord.jwtToken,
        );
      }
    }

    if (stagedHttpsSessionRaw != null &&
        stagedHttpsSessionRaw.trim().isNotEmpty) {
      final Map<String, Object?>? map = _tryMap(stagedHttpsSessionRaw);
      final String host = map?['host']?.toString().trim() ?? '';
      final String port = map?['port']?.toString().trim() ?? '';
      final String jwt = map?['jwt']?.toString().trim() ?? '';
      if (host.isNotEmpty) {
        return _ParsedEndpointConfig(
          isLegacyPlainHttp: false,
          host: host,
          port: port.isEmpty ? '443' : port,
          stagedJwt: jwt.isEmpty ? null : jwt,
        );
      }
    }

    if (currentEndpointJson != null && currentEndpointJson.trim().isNotEmpty) {
      final Map<String, Object?>? curMap = _tryMap(currentEndpointJson);
      final String curHost = curMap?['host']?.toString().trim() ?? '';
      final String curPort = curMap?['port']?.toString().trim() ?? '';
      final String curProto =
          (curMap?['protocol']?.toString() ?? 'https').trim().toLowerCase();
      final bool curNeedsUpgrade =
          curMap?['requiresHttpsUpgrade'] == true || curProto != 'https';
      if (curHost.isNotEmpty && !curNeedsUpgrade && curProto == 'https') {
        final String curPrefix = ServerOriginKey.normalizeApiPrefix(
          curMap?['apiPrefix']?.toString() ?? '',
        );
        return _ParsedEndpointConfig(
          isLegacyPlainHttp: false,
          host: curHost,
          port: curPort.isEmpty ? '443' : curPort,
          apiPrefix: curPrefix,
        );
      }
    }

    if (pendingHttpSessionRaw != null &&
        pendingHttpSessionRaw.trim().isNotEmpty) {
      final Map<String, Object?>? map = _tryMap(pendingHttpSessionRaw);
      final String host = map?['host']?.toString().trim() ?? '';
      final String port = map?['port']?.toString().trim() ?? '';
      if (host.isNotEmpty) {
        return _ParsedEndpointConfig(
          isLegacyPlainHttp: true,
          host: host,
          port: port,
        );
      }
    }

    if (currentEndpointJson != null && currentEndpointJson.trim().isNotEmpty) {
      final Map<String, Object?>? map = _tryMap(currentEndpointJson);
      final String host = map?['host']?.toString().trim() ?? '';
      final String port = map?['port']?.toString().trim() ?? '';
      final String proto =
      (map?['protocol']?.toString() ?? 'https').trim().toLowerCase();
      final Uri? probeUri = Uri.tryParse(
        '$proto://${host.contains(':') && !host.startsWith('[') ? '[$host]' : host}'
            '${port.isEmpty ? '' : ':$port'}',
      );
      final bool allowDebugHttp = probeUri != null &&
          endpointGuard.isAllowedDebugLoopbackHttpUri(probeUri);
      final bool needsUpgrade = map?['requiresHttpsUpgrade'] == true ||
          (proto == 'http' && !allowDebugHttp);
      final String prefix = ServerOriginKey.normalizeApiPrefix(
        map?['apiPrefix']?.toString() ?? '',
      );
      if (host.isNotEmpty) {
        return _ParsedEndpointConfig(
          isLegacyPlainHttp: needsUpgrade,
          scheme: proto == 'http' && allowDebugHttp ? 'http' : 'https',
          host: host,
          port: port,
          apiPrefix: prefix,
        );
      }
    }

    return const _ParsedEndpointConfig(
      isLegacyPlainHttp: false,
      host: '',
      port: '',
    );
  }

  final bool isLegacyPlainHttp;
  final String scheme;
  final String host;
  final String port;
  final String apiPrefix;
  final String? stagedJwt;

  static Map<String, Object?>? _tryMap(String raw) {
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map) {
        return decoded.map(
              (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
        );
      }
    } on FormatException {
      return null;
    }
    return null;
  }
}

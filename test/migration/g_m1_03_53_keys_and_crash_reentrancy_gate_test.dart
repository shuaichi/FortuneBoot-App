import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart' as fs;
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/platform/platform_port_registry.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/tokens/registered_hex_whitelist.dart';
import 'package:fortuneboot_ohos_security/fortuneboot_ohos_security.dart';

class _AlwaysPassBiometricStub implements BiometricPort {
  int authCallCount = 0;

  @override
  Future<BiometricCapabilitySnapshot> probeCapability() async {
    return const BiometricCapabilitySnapshot(
      isHardwareSupported: true,
      isEnrolled: true,
      availableModalities: <BiometricModality>{BiometricModality.fingerprint},
    );
  }

  @override
  Future<BiometricAuthOutcome> authenticateSingleFlight({
    required String localizedReason,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    authCallCount++;
    return BiometricAuthOutcome.authenticated;
  }
}

Map<String, Object?> _buildFull23LegacyOhosWidgetPrefs({
  String formIdsJson = '["1001","1002"]',
}) {
  return <String, Object?>{
    'formIds': formIdsJson,
    'subtitle': '家庭总账本',
    'hideAmounts': false,
    'updatedAt': '10:25',
    'bookId': 88,
    'monthTitle': '2026年12月',
    'weekdays': '["一","二","三","四","五","六","日"]',
    'cellsJson': '[{"day":24,"income":"32000.00","expense":"8640.25"}]',
    'monthIncomeText': '¥ 32,000.00',
    'monthExpenseText': '¥ 8,640.25',
    'netAssetsText': '¥ 128,450.60',
    'groupId': 7,
    'calendarYear': 2026,
    'calendarMonth': 12,
    'yearTitle': '2026年度收支',
    'yearCellsJson': '[{"month":12,"net":"23359.75"}]',
    'yearIncomeText': '¥ 380,000.00',
    'yearExpenseText': '¥ 112,400.00',
    'yearViewYear': 2026,
    'ordersPacked': '报销单#1024:1280.50',
    'orderSelections': '1024',
    'defaultOrderId': 1024,
    'formNames': '{"1001":"calendar_6x4","1002":"order_2x2"}',
  };
}

Map<String, Object?> _buildComplete29SharedPrefsDataset({
  required String protocol,
  String booksLastTab = 'groups',
  String preferredUnlock = 'face',
  bool biometricEnabled = true,
  String colorPreset = 'custom',
  Object? incomeArgb = 0xFF16A34A,
  Object? expenseArgb = 0xFFEF4444,
}) {
  const String sampleJwt =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.'
      'eyJ1c2VySWQiOjEwMSwic2NvcGUiOiJmb3J0dW5lIn0.'
      'dGVzdF9zaWduYXR1cmVfMTIzNDU2Nzg5MA';

  final List<Map<String, String>> history14 = <Map<String, String>>[
    for (int i = 1; i <= 14; i++)
      <String, String>{
        'protocol': i.isEven ? 'https' : 'http',
        'host': 'node$i.fortuneboot.local',
        'port': '${8080 + i}',
      },
  ];

  return <String, Object?>{
    // 域 1：7 项会话、节点历史与账本页签键
    LegacyStorageKeys.legacyUserToken: jsonEncode(<String, String>{
      'Cookie': 'authorized-token=%7B%22accessToken%22%3A%22legacy%22%7D',
      'Authorization': 'Bearer $sampleJwt',
    }),
    LegacyStorageKeys.legacyUserInfo: jsonEncode(<String, Object?>{
      'userId': 101,
      'username': 'chief_auditor',
      'defaultBookId': 88,
    }),
    LegacyStorageKeys.legacyBaseUrlProtocol: protocol,
    LegacyStorageKeys.legacyBaseUrlDomain: '192.168.1.8',
    LegacyStorageKeys.legacyBaseUrlPort: '8080',
    LegacyStorageKeys.legacyServerUrlHistory: jsonEncode(history14),
    LegacyStorageKeys.legacyBooksManageLastTab: booksLastTab,

    // 域 2：4 项 SharedPreferences 应用锁配置键
    LegacyStorageKeys.legacyAppLockEnabled: true,
    LegacyStorageKeys.legacyAppLockMethod: 'pin',
    LegacyStorageKeys.legacyAppLockBiometricEnabled: biometricEnabled,
    LegacyStorageKeys.legacyAppLockPreferredUnlock: preferredUnlock,

    // 域 3：8 项常规与卡片布局偏好键
    LegacyStorageKeys.legacyBillingMonthStartDay: 45, // 越界应夹逼为 31
    LegacyStorageKeys.legacyBillingCopyUsesCurrentTime: false,
    LegacyStorageKeys.legacyThemeMode: 'dark',
    LegacyStorageKeys.legacyLocaleCode: 'zh_CN',
    LegacyStorageKeys.legacyDashboardHideAmounts: true,
    LegacyStorageKeys.legacyDashboardLayout: jsonEncode(<String, Object?>{
      'order': <String>[
        'recentBills',
        'netWorth',
        'quickAdd',
        'monthExpense',
        'monthIncome',
        'trend',
        'categoryTop',
      ],
      'hidden': <String>['trend'],
    }),
    LegacyStorageKeys.legacyStatsLayout: jsonEncode(<String, Object?>{
      'order': <String>[
        'calendar',
        'overview',
        'trend',
        'insight',
        'dimensionPreview',
        'categoryShare',
        'tags',
        'payees',
        'moreReports',
      ],
      'hidden': <String>['tags', 'payees'],
    }),
    LegacyStorageKeys.legacyAllowScreenCapture: true,

    // 域 4：10 项财务与日历色彩偏好键
    LegacyStorageKeys.legacyFinanceColorsPreset: colorPreset,
    LegacyStorageKeys.legacyFinanceColorsIncome: incomeArgb,
    LegacyStorageKeys.legacyFinanceColorsExpense: expenseArgb,
    LegacyStorageKeys.legacyFinanceColorsTransfer: 0xFF7C3AED,
    LegacyStorageKeys.legacyFinanceColorsAdjust: 0xFFF59E0B,
    LegacyStorageKeys.legacyFinanceColorsAdvance: 0xFF16A34A,
    LegacyStorageKeys.legacyFinanceColorsReimburse: 0xFFEF4444,
    LegacyStorageKeys.legacyFinanceColorsHoliday: 0xFF7C3AED,
    LegacyStorageKeys.legacyFinanceColorsRest: 0xFF16A34A,
    LegacyStorageKeys.legacyFinanceColorsWork: 0xFFF59E0B,
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // 使用确定性低迭代编解码器加速单元测试，同时单独测试默认 120,000 次迭代向量兼容性
  const Pbkdf2AppLockCredentialCodec fastCodec = Pbkdf2AppLockCredentialCodec(
    iterations: 1000,
  );
  const List<int> fixedSalt16 = <int>[
    1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16,
  ];

  group('G-M1-03 (1) 53 键全量清点、20 键无损迁移、10 键 9 角色色彩收敛与 HTTP 会话隔离门禁', () {
    test('五大域旧键清单精确等于 7 + 5 + 8 + 10 + 23 = 53 项无重复键，PBKDF2 120,000 次默认参数校验通过', () async {
      expect(LegacyStorageKeys.domain1SessionAndNode7Keys, hasLength(7));
      expect(LegacyStorageKeys.domain2AppLock5Keys, hasLength(5));
      expect(LegacyStorageKeys.domain3RegularPreferences8Keys, hasLength(8));
      expect(LegacyStorageKeys.domain4FinanceColors10Keys, hasLength(10));
      expect(LegacyStorageKeys.domain5OhosDesktopWidget23Keys, hasLength(23));

      expect(LegacyStorageKeys.all53Keys, hasLength(53));
      expect(LegacyStorageKeys.all53Keys.toSet(), hasLength(53));
      expect(LegacyStorageKeys.lossless20SourceKeys, hasLength(20));
      expect(LegacyStorageKeys.stage5SharedPrefsLossless19Keys, hasLength(19));
      expect(LegacyStorageKeys.stage5SharedPrefsPurgeAll29Keys, hasLength(29));

      const Pbkdf2AppLockCredentialCodec prodCodec =
          Pbkdf2AppLockCredentialCodec();
      expect(
        prodCodec.iterations,
        equals(Pbkdf2AppLockCredentialCodec.defaultIterations),
      );
      final String prodVerifier = await prodCodec.createPinVerifier(
        '246810',
        deterministicSalt16: fixedSalt16,
      );
      expect(
        RegExp(r'^pin:[0-9a-f]{32}:[0-9a-f]{64}$').hasMatch(prodVerifier),
        isTrue,
      );
      expect(
        await prodCodec.verifyCredential(
          method: LegacyLockMethod.pin,
          rawCredential: '246810',
          storedVerifier: prodVerifier,
        ),
        isTrue,
      );
    });

    test('完整模拟 1.6.1+2026101816 存量账套升级（含鸿蒙 fallback: 前缀、HTTP 隔离槽、12 条历史截断与延迟删源）', () async {
      final String validPinVerifier = await fastCodec.createPinVerifier(
        '135790',
        deterministicSalt16: fixedSalt16,
      );
      final InMemoryLegacyPreferencesDriver prefs =
          InMemoryLegacyPreferencesDriver(
        initialValues: _buildComplete29SharedPrefsDataset(
          protocol: 'http',
        ),
      );
      final InMemoryLegacyVerifierDriver verifierDriver =
          InMemoryLegacyVerifierDriver(
        rawStoredVerifier: 'fallback:$validPinVerifier',
        isOhosSource: true,
      );
      final InMemorySecureVault vault = InMemorySecureVault();
      final InMemoryOhosWidgetNativeDriver ohosDriver =
          InMemoryOhosWidgetNativeDriver(
        initialLegacy23Prefs: _buildFull23LegacyOhosWidgetPrefs(),
      );
      final OhosDesktopSnapshotBridge ohosBridge = OhosDesktopSnapshotBridge(
        driver: ohosDriver,
        isOhosPlatformOverride: true,
      );

      final LegacyStorageMigrator migrator = LegacyStorageMigrator(
        preferencesDriver: prefs,
        legacyVerifierDriver: verifierDriver,
        secureVault: vault,
        ohosSnapshotBridge: ohosBridge,
      );

      final MigrationRunReport report = await migrator.migrateIfNeeded();
      expect(report.fastPathAlreadyCompleted, isFalse);
      expect(report.journal.stage, equals(MigrationStage.completed));
      expect(report.journal.corruptedLockRecoveryRequired, isFalse);
      expect(report.journal.ohosCompensationPending, isFalse);
      expect(report.ohosPurgeResult.confirmedCleared, isTrue);

      // 1. 核验鸿蒙 23 键与墓碑均清零
      expect(await ohosBridge.isClearRequired(), isFalse);
      for (final String k in kLegacyOhosWidget23Keys) {
        expect(ohosDriver.rawLegacyPrefs.containsKey(k), isFalse);
      }

      // 2. 核验阶段 5 后全部 29 项 SharedPreferences 源键已物理擦除，而第 20 键旧 verifier 仍保留待首次解锁后销毁
      for (final String legacyKey
          in LegacyStorageKeys.stage5SharedPrefsPurgeAll29Keys) {
        expect(
          await prefs.containsKey(legacyKey),
          isFalse,
          reason: '旧源键 $legacyKey 在阶段 5 后必须擦除为空',
        );
      }
      expect(await verifierDriver.hasLegacyVerifier(), isTrue);

      // 3. 核验阶段 2 应用锁 5 键无损迁入且剥离了 fallback: 前缀
      expect(
        await vault.read(
          namespace: VaultNamespace.appLockVerifier,
          key: LegacyStorageKeys.v3AppLockEnabled,
        ),
        equals('true'),
      );
      expect(
        await vault.read(
          namespace: VaultNamespace.appLockVerifier,
          key: LegacyStorageKeys.v3AppLockMethod,
        ),
        equals('pin'),
      );
      expect(
        await vault.read(
          namespace: VaultNamespace.appLockVerifier,
          key: LegacyStorageKeys.v3AppLockBiometricEnabled,
        ),
        equals('true'),
      );
      expect(
        await vault.read(
          namespace: VaultNamespace.appLockVerifier,
          key: LegacyStorageKeys.v3AppLockPreferredUnlock,
        ),
        equals('face'),
      );
      final String? migratedVerifier = await vault.read(
        namespace: VaultNamespace.appLockVerifier,
        key: LegacyStorageKeys.v3AppLockVerifier,
      );
      expect(migratedVerifier, equals(validPinVerifier));
      expect(migratedVerifier!.startsWith('fallback:'), isFalse);

      // 执行 v3 首次本地 PIN 解锁，确认解锁成功后旧源 verifier 自动延迟销毁
      final AppLockMigrationGateController lockGate =
          AppLockMigrationGateController(
        vault: vault,
        legacyVerifierDriver: verifierDriver,
        codec: fastCodec,
      );
      expect(
        await lockGate.tryUnlockWithPin('135790'),
        equals(OfflineUnlockDecision.unlocked),
      );
      expect(await verifierDriver.hasLegacyVerifier(), isFalse);

      // 4. 核验阶段 3 全部 8 项常规布局偏好 + 10 项色彩归档与 Mode B 收敛
      expect(
        await prefs.readInt(LegacyStorageKeys.v3BillingMonthStartDay),
        equals(31),
      );
      expect(
        await prefs.readBool(LegacyStorageKeys.v3BillingCopyUsesCurrentTime),
        isFalse,
      );
      expect(await prefs.readString(LegacyStorageKeys.v3ThemeMode), 'dark');
      expect(await prefs.readString(LegacyStorageKeys.v3LocaleCode), 'zh');
      expect(
        await prefs.readBool(LegacyStorageKeys.v3DashboardHideAmounts),
        isTrue,
      );
      expect(
        await prefs.readBool(LegacyStorageKeys.v3AllowScreenCapture),
        isTrue,
      );

      final Map<String, Object?> dashLayout = jsonDecode(
        (await prefs.readString(LegacyStorageKeys.v3DashboardLayout))!,
      ) as Map<String, Object?>;
      expect(
        (dashLayout['order']! as List<Object?>).first,
        equals('recentBills'),
      );
      expect(dashLayout['hidden'], equals(<String>['trend']));

      final Map<String, Object?> statsLayout = jsonDecode(
        (await prefs.readString(LegacyStorageKeys.v3StatsLayout))!,
      ) as Map<String, Object?>;
      expect((statsLayout['order']! as List<Object?>).first, 'calendar');
      expect(statsLayout['hidden'], equals(<String>['tags', 'payees']));

      expect(
        await prefs.readString(LegacyStorageKeys.v3ColorMode),
        equals('mode_b'),
      );
      expect(report.journal.archivedLegacyColors, hasLength(10));

      // 5. 核验阶段 4：旧 http:// 节点严禁进入活跃 HTTPS 槽，100% 隔离于 pending_https_upgrade_session，历史最多 12 条，books_manage_last_tab 精准保持 groups
      expect(
        await vault.read(
          namespace: VaultNamespace.activeSession,
          key: LegacyStorageKeys.v3StagedHttpsSession,
        ),
        isNull,
      );
      final String? pendingUpgradeJson = await vault.read(
        namespace: VaultNamespace.activeSession,
        key: LegacyStorageKeys.v3PendingHttpsUpgradeSession,
      );
      expect(pendingUpgradeJson, isNotNull);
      final Map<String, Object?> pendingUpgrade =
          jsonDecode(pendingUpgradeJson!) as Map<String, Object?>;
      expect(pendingUpgrade['requiresHttpsUpgrade'], isTrue);
      expect(pendingUpgrade['host'], equals('192.168.1.8'));
      expect(pendingUpgrade['port'], equals('8080'));
      expect((pendingUpgrade['jwt']! as String).split('.'), hasLength(3));

      final List<Object?> migratedHistory = jsonDecode(
        (await prefs.readString(LegacyStorageKeys.v3ServerUrlHistory))!,
      ) as List<Object?>;
      expect(migratedHistory, hasLength(12));
      final Map<String, Object?> firstHistory =
          migratedHistory.first! as Map<String, Object?>;
      expect(firstHistory['host'], equals('192.168.1.8'));
      expect(firstHistory['requiresHttpsUpgrade'], isTrue);

      expect(
        await prefs.readString(LegacyStorageKeys.v3BooksLastTab),
        equals('groups'),
      );

      // 二次冷启动直接命中 COMPLETED 快速幂等放行路径
      final MigrationRunReport secondRun = await migrator.migrateIfNeeded();
      expect(secondRun.fastPathAlreadyCompleted, isTrue);
      expect(secondRun.journal.stage, equals(MigrationStage.completed));
    });

    test('10 项色彩全分支（default / deuteranopia / protanopia / tritanopia / custom 四子分支与损坏 ARGB）及 9 角色亮暗 HEX 100% 吻合', () async {
      const LegacyColorConvergenceResolver resolver =
          LegacyColorConvergenceResolver();

      expect(
        resolver.converge(rawPreset: 'default'),
        equals(ConvergedFinanceColorMode.modeA),
      );
      expect(
        resolver.converge(rawPreset: 'deuteranopia'),
        equals(ConvergedFinanceColorMode.modeC),
      );
      expect(
        resolver.converge(rawPreset: 'protanopia'),
        equals(ConvergedFinanceColorMode.modeC),
      );
      expect(
        resolver.converge(rawPreset: 'tritanopia'),
        equals(ConvergedFinanceColorMode.modeD),
      );
      // custom 绿收红支 -> modeB
      expect(
        resolver.converge(
          rawPreset: 'custom',
          rawIncomeArgb: 0xFF15803D,
          rawExpenseArgb: 0xFFDC2626,
        ),
        equals(ConvergedFinanceColorMode.modeB),
      );
      // custom 蓝支 -> modeC
      expect(
        resolver.converge(
          rawPreset: 'custom',
          rawIncomeArgb: 0xFFF59E0B,
          rawExpenseArgb: 0xFF2563EB,
        ),
        equals(ConvergedFinanceColorMode.modeC),
      );
      // custom 蓝收 -> modeD
      expect(
        resolver.converge(
          rawPreset: 'custom',
          rawIncomeArgb: 0xFF1D4ED8,
          rawExpenseArgb: 0xFFBE123C,
        ),
        equals(ConvergedFinanceColorMode.modeD),
      );
      // custom 损坏非整型或缺失 -> 安全兜底 modeA
      expect(
        resolver.converge(
          rawPreset: 'custom',
          rawIncomeArgb: 'not_an_argb_int',
          rawExpenseArgb: 0xFF2563EB,
        ),
        equals(ConvergedFinanceColorMode.modeA),
      );
      expect(
        resolver.converge(rawPreset: 'unknown_preset'),
        equals(ConvergedFinanceColorMode.modeA),
      );

      // 校验 Mode A~D × Light/Dark 全部 9 角色 HEX 100% 属于 58 色白名单且精确对齐《卷 C-01:L43》
      for (final ConvergedFinanceColorMode mode
          in ConvergedFinanceColorMode.values) {
        for (final bool isDark in <bool>[false, true]) {
          final Map<LegacyColorRole, String> tokens =
              resolver.resolveNineRoleTokens(mode, isDark: isDark);
          expect(tokens.keys.toSet(), equals(LegacyColorRole.values.toSet()));
          for (final String hex in tokens.values) {
            expect(kRegisteredHexWhitelist.contains(hex), isTrue);
          }
          expect(
            tokens[LegacyColorRole.transfer],
            equals(isDark ? '#D08BFF' : '#7D2AE8'),
          );
          expect(
            tokens[LegacyColorRole.adjust],
            equals(isDark ? '#A1A1AA' : '#475569'),
          );
          expect(
            tokens[LegacyColorRole.advance],
            equals(isDark ? '#818CF8' : '#4338CA'),
          );
          expect(
            tokens[LegacyColorRole.reimburse],
            equals(isDark ? '#2DD4BF' : '#0F766E'),
          );
          expect(
            tokens[LegacyColorRole.rest],
            equals(isDark ? '#2DD4BF' : '#0F766E'),
          );
          expect(
            tokens[LegacyColorRole.work],
            equals(isDark ? '#FFB340' : '#9A5200'),
          );
          expect(
            tokens[LegacyColorRole.holiday],
            equals(tokens[LegacyColorRole.income]),
          );
        }
      }

      // 校验 HTTPS 节点进入活跃待探针槽、损坏布局 JSON 归档并回退默认 7/9 卡全显、preferred_unlock 缺省回退
      final InMemoryLegacyPreferencesDriver httpsPrefs =
          InMemoryLegacyPreferencesDriver(
        initialValues: <String, Object?>{
          ..._buildComplete29SharedPrefsDataset(
            protocol: 'https',
            booksLastTab: 'invalid_tab',
            preferredUnlock: 'invalid_pref',
          ),
          LegacyStorageKeys.legacyDashboardLayout: '{corrupted_json',
          LegacyStorageKeys.legacyStatsLayout: '[1,2,3]',
        },
      );
      final String validVerifier = await fastCodec.createPinVerifier(
        '654321',
        deterministicSalt16: fixedSalt16,
      );
      final InMemorySecureVault vault = InMemorySecureVault();
      final LegacyStorageMigrator migrator = LegacyStorageMigrator(
        preferencesDriver: httpsPrefs,
        legacyVerifierDriver: InMemoryLegacyVerifierDriver(
          rawStoredVerifier: validVerifier,
        ),
        secureVault: vault,
        ohosSnapshotBridge: OhosDesktopSnapshotBridge(
          isOhosPlatformOverride: false,
        ),
      );

      final MigrationRunReport report = await migrator.migrateIfNeeded();
      expect(
        await httpsPrefs.readString(LegacyStorageKeys.v3BooksLastTab),
        equals('books'),
      );
      expect(
        await vault.read(
          namespace: VaultNamespace.appLockVerifier,
          key: LegacyStorageKeys.v3AppLockPreferredUnlock,
        ),
        equals('fingerprint'),
      );
      expect(
        await vault.read(
          namespace: VaultNamespace.activeSession,
          key: LegacyStorageKeys.v3StagedHttpsSession,
        ),
        isNotNull,
      );
      expect(
        await vault.read(
          namespace: VaultNamespace.activeSession,
          key: LegacyStorageKeys.v3PendingHttpsUpgradeSession,
        ),
        isNull,
      );
      expect(
        report.journal.archivedCorruptedLayouts[
            LegacyStorageKeys.legacyDashboardLayout],
        equals('{corrupted_json'),
      );
      final Map<String, Object?> fallbackDash = jsonDecode(
        (await httpsPrefs.readString(LegacyStorageKeys.v3DashboardLayout))!,
      ) as Map<String, Object?>;
      expect(
        fallbackDash['order'],
        equals(LegacyStorageKeys.defaultDashboard7CardIds),
      );
      expect(fallbackDash['hidden'], isEmpty);
    });
  });

  group('G-M1-03 (2) 阶段 1~5 全写断点 SIGKILL 强杀故障注入与冷启动可重入收敛门禁', () {
    test('逐点遍历从第 1 次写操作至封账后半途删源的全部写切点（> 25 个切点）：每次强杀后冷启动重入 100% 无损收敛', () async {
      final String validVerifier = await fastCodec.createPinVerifier(
        '112233',
        deterministicSalt16: fixedSalt16,
      );

      // 先跑一次无故障基线统计总写盘步数
      final MigrationWriteFaultController probeCounter =
          MigrationWriteFaultController();
      final InMemoryLegacyPreferencesDriver baselinePrefs =
          InMemoryLegacyPreferencesDriver(
        initialValues: _buildComplete29SharedPrefsDataset(protocol: 'https'),
        onAfterMutation: (String k, Object? _) =>
            probeCounter.recordMutation('prefs:$k'),
      );
      final InMemorySecureVault baselineVault = InMemorySecureVault(
        onAfterMutation: (String k, String? _) =>
            probeCounter.recordMutation('vault:$k'),
      );
      final InMemoryOhosWidgetNativeDriver baselineOhosDriver =
          InMemoryOhosWidgetNativeDriver(
        initialLegacy23Prefs: _buildFull23LegacyOhosWidgetPrefs(),
        onAfterMutation: probeCounter.recordMutation,
      );

      await LegacyStorageMigrator(
        preferencesDriver: baselinePrefs,
        legacyVerifierDriver: InMemoryLegacyVerifierDriver(
          rawStoredVerifier: 'fallback:$validVerifier',
          isOhosSource: true,
        ),
        secureVault: baselineVault,
        ohosSnapshotBridge: OhosDesktopSnapshotBridge(
          driver: baselineOhosDriver,
          isOhosPlatformOverride: true,
        ),
      ).migrateIfNeeded();

      final int totalWrites = probeCounter.observedWrites;
      expect(totalWrites, greaterThanOrEqualTo(25));

      // 对每一个写操作切点 K = 1..totalWrites-1 逐一执行 SIGKILL 注入 + 全新实例冷启动重入校验！
      for (int cutPoint = 1; cutPoint < totalWrites; cutPoint++) {
        final MigrationWriteFaultController faultCtrl =
            MigrationWriteFaultController(crashAtWriteCount: cutPoint);

        final InMemoryLegacyPreferencesDriver prefs =
            InMemoryLegacyPreferencesDriver(
          initialValues: _buildComplete29SharedPrefsDataset(protocol: 'https'),
          onAfterMutation: (String k, Object? _) =>
              faultCtrl.recordMutation('prefs:$k'),
        );
        final InMemorySecureVault vault = InMemorySecureVault(
          onAfterMutation: (String k, String? _) =>
              faultCtrl.recordMutation('vault:$k'),
        );
        final InMemoryOhosWidgetNativeDriver ohosDriver =
            InMemoryOhosWidgetNativeDriver(
          initialLegacy23Prefs: _buildFull23LegacyOhosWidgetPrefs(),
          onAfterMutation: faultCtrl.recordMutation,
        );
        final InMemoryLegacyVerifierDriver verifierDriver =
            InMemoryLegacyVerifierDriver(
          rawStoredVerifier: 'fallback:$validVerifier',
          isOhosSource: true,
        );

        final LegacyStorageMigrator firstInstance = LegacyStorageMigrator(
          preferencesDriver: prefs,
          legacyVerifierDriver: verifierDriver,
          secureVault: vault,
          ohosSnapshotBridge: OhosDesktopSnapshotBridge(
            driver: ohosDriver,
            isOhosPlatformOverride: true,
          ),
        );

        await expectLater(
          firstInstance.migrateIfNeeded(),
          throwsA(isA<SimulatedSigkillCrash>()),
          reason: '写切点 #$cutPoint 应精确触发 SimulatedSigkillCrash',
        );

        // 解除故障断点，构造全新 Migrator 实例模拟进程被杀后的下次冷启动
        faultCtrl.resetCounter();
        final OhosDesktopSnapshotBridge resumedOhosBridge =
            OhosDesktopSnapshotBridge(
          driver: ohosDriver,
          isOhosPlatformOverride: true,
        );
        final LegacyStorageMigrator restartedInstance = LegacyStorageMigrator(
          preferencesDriver: prefs,
          legacyVerifierDriver: verifierDriver,
          secureVault: vault,
          ohosSnapshotBridge: resumedOhosBridge,
        );

        final MigrationRunReport recovered =
            await restartedInstance.migrateIfNeeded();
        expect(
          recovered.journal.stage,
          equals(MigrationStage.completed),
          reason: '切点 #$cutPoint 强杀重入后必须收敛至 COMPLETED',
        );
        expect(await resumedOhosBridge.isClearRequired(), isFalse);
        for (final String k in kLegacyOhosWidget23Keys) {
          expect(ohosDriver.rawLegacyPrefs.containsKey(k), isFalse);
        }
        for (final String legacyKey
            in LegacyStorageKeys.stage5SharedPrefsPurgeAll29Keys) {
          expect(
            await prefs.containsKey(legacyKey),
            isFalse,
            reason: '切点 #$cutPoint 重入后旧源键 $legacyKey 不得有任何明文残留',
          );
        }
        expect(
          await vault.read(
            namespace: VaultNamespace.appLockVerifier,
            key: LegacyStorageKeys.v3AppLockVerifier,
          ),
          equals(validVerifier),
          reason: '切点 #$cutPoint 重入后应用锁校验串零丢失',
        );
        expect(
          await prefs.readString(LegacyStorageKeys.v3ColorMode),
          equals('mode_b'),
        );
        expect(
          await prefs.readString(LegacyStorageKeys.v3BooksLastTab),
          equals('groups'),
        );
        expect(await verifierDriver.hasLegacyVerifier(), isTrue);
      }
    });
  });

  group('G-M1-03 (3) pin:0:A 等 5 类损坏 verifier 反向门禁测试（0 永久锁死、0 绕锁）', () {
    test('注入 pin:0:A、奇数 hex、大写 A-F、method 前缀错配、缺失/读取抛异常共 6 组坏样本：100% 硬阻断本地三通道且联机重置可恢复', () async {
      final String validPinForMismatch =
          'pin:${'a' * 32}:${'b' * 64}';
      final String newResetValidPinVerifier = await fastCodec.createPinVerifier(
        '864209',
        deterministicSalt16: fixedSalt16,
      );

      final List<(String caseName, String method, String? badVerifier, Object? readError)>
          corruptedCases =
          <(String, String, String?, Object?)>[
        ('1_pin_0_A', 'pin', 'pin:0:A', null),
        ('2_odd_length_hex', 'pin', 'pin:${'a' * 31}:${'b' * 64}', null),
        ('3_uppercase_hex', 'pin', 'pin:${'A' * 32}:${'b' * 64}', null),
        ('4_prefix_mismatch_pattern_vs_pin', 'pattern', validPinForMismatch, null),
        ('5a_missing_null_verifier', 'pin', null, null),
        (
          '5b_platform_exception_on_read',
          'pin',
          validPinForMismatch,
          PlatformException(
            code: 'keystore_corrupted',
            message: 'Key permanently invalidated',
          ),
        ),
      ];

      for (final (
            String caseName,
            String method,
            String? badVerifier,
            Object? readError,
          ) in corruptedCases) {
        final InMemoryLegacyPreferencesDriver prefs =
            InMemoryLegacyPreferencesDriver(
          initialValues: <String, Object?>{
            ..._buildComplete29SharedPrefsDataset(protocol: 'https'),
            LegacyStorageKeys.legacyAppLockEnabled: true,
            LegacyStorageKeys.legacyAppLockMethod: method,
            LegacyStorageKeys.legacyAppLockBiometricEnabled: true,
          },
        );
        final InMemoryLegacyVerifierDriver verifierDriver =
            InMemoryLegacyVerifierDriver(
          rawStoredVerifier: badVerifier,
          throwOnReadError: readError,
        );
        final InMemorySecureVault vault = InMemorySecureVault();
        final _AlwaysPassBiometricStub biometricStub =
            _AlwaysPassBiometricStub();

        final LegacyStorageMigrator migrator = LegacyStorageMigrator(
          preferencesDriver: prefs,
          legacyVerifierDriver: verifierDriver,
          secureVault: vault,
          ohosSnapshotBridge: OhosDesktopSnapshotBridge(
            isOhosPlatformOverride: false,
          ),
        );

        final MigrationRunReport report = await migrator.migrateIfNeeded();
        expect(
          report.journal.corruptedLockRecoveryRequired,
          isTrue,
          reason: '反例 [$caseName] 必须持久化标记 CorruptedLockRecoveryRequired = true',
        );
        expect(
          await vault.read(
            namespace: VaultNamespace.appLockVerifier,
            key: LegacyStorageKeys.v3AppLockCorruptedRecoveryRequired,
          ),
          equals('true'),
        );
        expect(
          await vault.read(
            namespace: VaultNamespace.appLockVerifier,
            key: LegacyStorageKeys.v3AppLockVerifier,
          ),
          isNull,
          reason: '反例 [$caseName] 严禁把损坏串写入 v3 活跃 verifier 槽位',
        );

        final AppLockMigrationGateController gate =
            AppLockMigrationGateController(
          vault: vault,
          legacyVerifierDriver: verifierDriver,
          biometricPort: biometricStub,
          codec: fastCodec,
          onOnlineResetClearedJournalHook: () async {
            final MigrationJournalV1 j = await migrator.readJournal();
            await vault.write(
              namespace: VaultNamespace.migrationJournal,
              key: LegacyStorageKeys.v3MigrationJournalKey,
              value: j
                  .copyWith(
                    corruptedLockRecoveryRequired: false,
                    clearCorruptedLockReason: true,
                  )
                  .toJsonString(),
            );
          },
        );

        final AppLockMigrationGateState gateState = await gate.loadState();
        expect(gateState.mustRouteToOnlinePasswordRecovery, isTrue);
        expect(gateState.allowsOfflineUnlock, isFalse);

        // 断言本地三条离线通道 100% 硬阻断拒绝（0 绕锁，且绝不调用系统生物识别弹窗）
        expect(
          await gate.tryUnlockWithPin('135790'),
          equals(OfflineUnlockDecision.blockedCorruptedRecoveryRequired),
          reason: '反例 [$caseName] 本地 PIN 必须 100% 硬阻断',
        );
        expect(
          await gate.tryUnlockWithPattern(const <int>[0, 1, 2, 5]),
          equals(OfflineUnlockDecision.blockedCorruptedRecoveryRequired),
          reason: '反例 [$caseName] 本地九宫格手势必须 100% 硬阻断',
        );
        expect(
          await gate.tryUnlockWithBiometric(),
          equals(OfflineUnlockDecision.blockedCorruptedRecoveryRequired),
          reason: '反例 [$caseName] 本地生物识别必须 100% 硬阻断',
        );
        expect(biometricStub.authCallCount, equals(0));

        // 模拟受认证 HTTPS 在线验密通过后重置合法新 PIN：解除硬隔离并销毁旧坏串（0 永久锁死）
        verifierDriver.throwOnReadError = null;
        await gate.completeOnlinePasswordReset(
          newValidPinVerifier: newResetValidPinVerifier,
        );

        final AppLockMigrationGateState recoveredState = await gate.loadState();
        expect(recoveredState.corruptedRecoveryRequired, isFalse);
        expect(recoveredState.allowsOfflineUnlock, isTrue);
        expect(await verifierDriver.hasLegacyVerifier(), isFalse);
        expect(
          await gate.tryUnlockWithPin('864209'),
          equals(OfflineUnlockDecision.unlocked),
          reason: '反例 [$caseName] 在线重置合法新 PIN 后必须可正常解锁',
        );
      }
    });
  });

  group('G-M1-03 (4) 鸿蒙桌面卡片图 7F 删前 pendingFormIdsSnapshot 与三重回读故障反例门禁', () {
    test('删 23 键后某卡 IPC 失败（另一卡返 16501001 已卸载）：pendingFormIdsSnapshot 绝不丢失、clearRequired 保持为 true 并拦截场景 A 推送，恢复后重入清零', () async {
      final InMemoryOhosWidgetNativeDriver ohosDriver =
          InMemoryOhosWidgetNativeDriver(
        initialLegacy23Prefs: _buildFull23LegacyOhosWidgetPrefs(
          formIdsJson: '["1001", "1002"]',
        ),
        hostActiveFormIds: const <String>['1002'],
      );
      // 1001 返回宿主卡片不存在码 16501001（视同已卸载）；1002 模拟 IPC 异常失败
      ohosDriver.scriptedIpcOutcomes['1001'] =
          OhosFormIpcOutcome.formNotExist16501001;
      ohosDriver.throwOnUpdateFormIds.add('1002');

      final OhosDesktopSnapshotBridge bridge = OhosDesktopSnapshotBridge(
        driver: ohosDriver,
        isOhosPlatformOverride: true,
      );

      final InMemoryLegacyPreferencesDriver prefs =
          InMemoryLegacyPreferencesDriver(
        initialValues: _buildComplete29SharedPrefsDataset(protocol: 'https'),
      );
      final String validVerifier = await fastCodec.createPinVerifier(
        '246810',
        deterministicSalt16: fixedSalt16,
      );
      final InMemorySecureVault vault = InMemorySecureVault();

      final LegacyStorageMigrator migrator = LegacyStorageMigrator(
        preferencesDriver: prefs,
        legacyVerifierDriver: InMemoryLegacyVerifierDriver(
          rawStoredVerifier: validVerifier,
        ),
        secureVault: vault,
        ohosSnapshotBridge: bridge,
      );

      final MigrationRunReport firstReport = await migrator.migrateIfNeeded();

      // 断言旧 23 键与 RdbStore 已物理删空，但删前采集的 pendingFormIdsSnapshot 精确保留 ['1002']，且 clearRequired 恒为 true！
      expect(firstReport.ohosPurgeResult.legacy23AllEmpty, isTrue);
      expect(firstReport.ohosPurgeResult.rdbThreeTablesEmpty, isTrue);
      expect(firstReport.ohosPurgeResult.confirmedCleared, isFalse);
      expect(firstReport.ohosPurgeResult.clearRequired, isTrue);
      expect(
        firstReport.ohosPurgeResult.pendingFormIdsSnapshot,
        equals(<String>['1002']),
      );
      expect(await bridge.isClearRequired(), isTrue);
      expect(firstReport.journal.ohosCompensationPending, isTrue);
      expect(
        firstReport.journal.pendingFormIdsSnapshot,
        equals(<String>['1002']),
      );

      // 此时尝试调用场景 A 推送新财务快照：100% 被 clearRequired 墓碑拦截拒绝，且重跑补偿也不会因旧 formIds 已空而丢掉 '1002'！
      final OhosSnapshotPushResult blockedPush =
          await bridge.pushDesensitizedSnapshot(<String, Object?>{
        'monthIncomeText': '¥ ••••',
      });
      expect(
        blockedPush.status,
        equals(OhosSnapshotPushStatus.blockedByClearRequiredTombstone),
      );
      expect(ohosDriver.latestDesensitizedSnapshot, isNull);
      expect(
        (await bridge.readPendingMeta()).pendingFormIds,
        equals(<String>['1002']),
      );
      expect(await bridge.isClearRequired(), isTrue);

      // 恢复 '1002' 的 IPC 通道后再次触发迁移器冷启动 / 前台补偿
      ohosDriver.throwOnUpdateFormIds.clear();
      final MigrationRunReport compensatedReport =
          await migrator.migrateIfNeeded();
      expect(compensatedReport.ohosPurgeResult.confirmedCleared, isTrue);
      expect(await bridge.isClearRequired(), isFalse);
      expect((await bridge.readPendingMeta()).pendingFormIds, isEmpty);
      expect(compensatedReport.journal.ohosCompensationPending, isFalse);
      expect(
        ohosDriver.deliveredFormPayloads['1002']?.single['state'],
        equals('loggedOutEmptyCard'),
      );

      // 墓碑解除后，场景 A 脱敏快照可正常写入推送
      final OhosSnapshotPushResult allowedPush =
          await bridge.pushDesensitizedSnapshot(<String, Object?>{
        'monthIncomeText': '¥ ••••',
      });
      expect(allowedPush.status, equals(OhosSnapshotPushStatus.pushedAllForms));
    });

    test('1.5s flock 获锁超时反例：获锁前已原子落盘 clearRequired = true 墓碑，退避恢复后三重回读自动解除', () async {
      final InMemoryOhosWidgetNativeDriver ohosDriver =
          InMemoryOhosWidgetNativeDriver(
        initialLegacy23Prefs: _buildFull23LegacyOhosWidgetPrefs(
          formIdsJson: '["2001"]',
        ),
      )..simulateFlockTimeout = true;

      final OhosDesktopSnapshotBridge bridge = OhosDesktopSnapshotBridge(
        driver: ohosDriver,
        isOhosPlatformOverride: true,
      );

      final OhosPurgeResult timeoutRes =
          await bridge.purgeLegacyAndEnsureEmpty();
      expect(timeoutRes.lockTimedOut, isTrue);
      expect(timeoutRes.confirmedCleared, isFalse);
      expect(timeoutRes.clearRequired, isTrue);
      expect(await bridge.isClearRequired(), isTrue);

      int retryCalls = 0;
      final OhosPurgeResult recovered = await bridge.runCompensationWithBackoff(
        delayFn: (Duration _) async {
          retryCalls++;
          ohosDriver.simulateFlockTimeout = false;
        },
      );
      expect(retryCalls, equals(1));
      expect(recovered.confirmedCleared, isTrue);
      expect(await bridge.isClearRequired(), isFalse);
    });
  });

  group('G-M1-03 (5) L1 六大三端平台端口真实运行时适配器与安全防降级校验', () {
    test('PlatformSecureVaultAdapter 与 PlatformLegacyVerifierDriver：鸿蒙 HUKS 严拒 fallback: 降级落盘，旧锁单层 fallback: 内存剥离', () async {
      final Map<String, String> fakeOhosStore = <String, String>{
        LegacyStorageKeys.legacyAppLockVerifier:
            'fallback:pin:${'1' * 32}:${'2' * 64}',
      };
      bool simulateDowngradeOnWrite = false;

      const MethodChannel ohosSecChannel =
          MethodChannel('fortuneboot/ohos_security');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(ohosSecChannel, (MethodCall call) async {
        final Map<Object?, Object?> args =
            (call.arguments as Map<Object?, Object?>?) ??
                const <Object?, Object?>{};
        switch (call.method) {
          case 'readSecret':
            return fakeOhosStore[args['key'].toString()];
          case 'writeSecret':
            final String k = args['key'].toString();
            final String v = args['value'].toString();
            fakeOhosStore[k] = simulateDowngradeOnWrite ? 'fallback:$v' : v;
            return null;
          case 'deleteSecret':
            fakeOhosStore.remove(args['key'].toString());
            return null;
          case 'isBiometricAvailable':
            return true;
          case 'isBiometricTypeAvailable':
            return true;
          case 'authenticateBiometrics':
            await Future<void>.delayed(const Duration(milliseconds: 30));
            return 'authenticated';
          case 'setScreenCaptureAllowed':
            return null;
          case 'saveImageToGallery':
            return true;
          case 'saveDocument':
            return 'saved';
          default:
            return null;
        }
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(ohosSecChannel, null);
      });

      final FortunebootOhosSecurity ohosSecurity =
          FortunebootOhosSecurity(channel: ohosSecChannel);

      // 1. 旧锁读取器剥离单层 fallback: 且不修改原存储，延迟销毁精确删源
      final PlatformLegacyVerifierDriver legacyDriver =
          PlatformLegacyVerifierDriver(
        ohosSecurity: ohosSecurity,
        operatingSystemOverride: 'ohos',
      );
      expect(
        await legacyDriver.readLegacyVerifier(),
        equals('pin:${'1' * 32}:${'2' * 64}'),
      );
      expect(
        fakeOhosStore[LegacyStorageKeys.legacyAppLockVerifier],
        startsWith('fallback:'),
      );

      // 2. v3 硬件金库命名空间隔离、禁止写入 fallback: 前缀、以及底层降级回读立即报错清理
      final PlatformSecureVaultAdapter vaultAdapter =
          PlatformSecureVaultAdapter(
        ohosSecurity: ohosSecurity,
        operatingSystemOverride: 'ohos',
      );
      expect(
        kLegacyCompatibleIosKeychainOptions.accessibility,
        equals(KeychainAccessibility.unlocked_this_device),
      );
      await expectLater(
        vaultAdapter.write(
          namespace: VaultNamespace.activeSession,
          key: 'jwt',
          value: 'fallback:plain_token',
        ),
        throwsArgumentError,
      );

      await vaultAdapter.write(
        namespace: VaultNamespace.activeSession,
        key: 'jwt',
        value: 'header.payload.sig',
      );
      await vaultAdapter.write(
        namespace: VaultNamespace.trustedCertPins,
        key: 'jwt',
        value: 'a' * 64,
      );
      expect(
        await vaultAdapter.read(
          namespace: VaultNamespace.activeSession,
          key: 'jwt',
        ),
        equals('header.payload.sig'),
      );
      expect(
        await vaultAdapter.read(
          namespace: VaultNamespace.trustedCertPins,
          key: 'jwt',
        ),
        equals('a' * 64),
      );

      await vaultAdapter.clearNamespace(VaultNamespace.activeSession);
      expect(
        await vaultAdapter.containsKey(
          namespace: VaultNamespace.activeSession,
          key: 'jwt',
        ),
        isFalse,
      );
      expect(
        await vaultAdapter.containsKey(
          namespace: VaultNamespace.trustedCertPins,
          key: 'jwt',
        ),
        isTrue,
      );

      simulateDowngradeOnWrite = true;
      await expectLater(
        vaultAdapter.write(
          namespace: VaultNamespace.appLockVerifier,
          key: 'verifier',
          value: 'pin:${'3' * 32}:${'4' * 64}',
        ),
        throwsStateError,
      );

      // 3. 单飞生物识别互斥防弹窗风暴
      final PlatformBiometricAdapter bioAdapter = PlatformBiometricAdapter(
        ohosSecurity: ohosSecurity,
        operatingSystemOverride: 'ohos',
      );
      final BiometricCapabilitySnapshot cap =
          await bioAdapter.probeCapability();
      expect(cap.canAuthenticate, isTrue);

      final Future<BiometricAuthOutcome> firstAuth =
          bioAdapter.authenticateSingleFlight(localizedReason: '解锁账本');
      final BiometricAuthOutcome concurrentSecond =
          await bioAdapter.authenticateSingleFlight(localizedReason: '重复请求');
      expect(concurrentSecond, equals(BiometricAuthOutcome.busyInFlight));
      expect(await firstAuth, equals(BiometricAuthOutcome.authenticated));

      // 4. 屏幕防截屏与后台 sigma=18 模糊状态流
      final PlatformScreenProtectionAdapter screenAdapter =
          PlatformScreenProtectionAdapter(
        ohosSecurity: ohosSecurity,
        operatingSystemOverride: 'ohos',
      );
      final List<ScreenPrivacyState> emittedStates = <ScreenPrivacyState>[];
      final StreamSubscription<ScreenPrivacyState> sub =
          screenAdapter.privacyStateChanges.listen(emittedStates.add);
      await screenAdapter.setScreenCaptureBlocked(blocked: true);
      await screenAdapter.setBackgroundPrivacyMaskActive(active: true);
      await Future<void>.delayed(Duration.zero);
      expect(screenAdapter.currentState.backgroundBlurActive, isTrue);
      expect(
        screenAdapter.currentState.blurSigma,
        equals(kPrivacyBackgroundBlurSigma),
      );
      expect(emittedStates, hasLength(2));
      await sub.cancel();
      await screenAdapter.dispose();

      // 5. 文件选取五重门禁、相册保存与 UTF-8 BOM 防公式注入 CSV 导出
      final PlatformFilePickerAdapter pickerAdapter = PlatformFilePickerAdapter(
        operatingSystemOverride: 'ohos',
        openMultipleFilesOverride: (List<fs.XTypeGroup> _) async => <fs.XFile>[
          fs.XFile.fromData(
            Uint8List.fromList(<int>[0x89, 0x50, 0x4E, 0x47]),
            name: 'receipt.png',
            path: '/tmp/receipt.png',
          ),
        ],
        openSingleFileOverride: (List<fs.XTypeGroup> _) async =>
            fs.XFile.fromData(
          Uint8List.fromList(<int>[1, 2, 3, 4]),
          name: 'import.xlsx',
          path: '/tmp/import.xlsx',
        ),
      );
      final List<PickedAttachmentDescriptor> pickedReceipts =
          await pickerAdapter.pickReceiptAttachments();
      expect(pickedReceipts, hasLength(1));
      expect(pickedReceipts.single.fileName, equals('receipt.png'));
      final PickedAttachmentDescriptor? pickedExcel =
          await pickerAdapter.pickImportExcelFile();
      expect(pickedExcel?.fileName, equals('import.xlsx'));

      final PlatformImageSaveAdapter imageSaveAdapter =
          PlatformImageSaveAdapter(
        ohosSecurity: ohosSecurity,
        operatingSystemOverride: 'ohos',
      );
      final ImageSaveResult imgRes = await imageSaveAdapter.savePngToGallery(
        pngBytes: Uint8List.fromList(<int>[1, 2, 3]),
        suggestedFileName: 'stats_share',
      );
      expect(imgRes.isSaved, isTrue);
      expect(imgRes.savedIdentifierOrUri, equals('stats_share.png'));

      final Directory tempExportDir =
          await Directory.systemTemp.createTemp('fortuneboot_m1_p3_export_');
      addTearDown(() => tempExportDir.delete(recursive: true));
      final PlatformDocumentExportAdapter docExportAdapter =
          PlatformDocumentExportAdapter(
        exportDirectoryProvider: () async => tempExportDir,
        operatingSystemOverride: 'android',
      );
      final DocumentExportResult csvRes =
          await docExportAdapter.exportSafeCsvRows(
        suggestedFileName: 'reconcile_202612',
        rows: const <List<String>>[
          <String>['交易备注', '金额'],
          <String>['=CMD|calc', '-128.50'],
        ],
      );
      expect(csvRes.isExported, isTrue);
      final Uint8List writtenBytes =
          await File(csvRes.targetUriOrPath!).readAsBytes();
      expect(
        writtenBytes.sublist(0, 3),
        equals(CsvExportGuard.utf8BomBytes),
      );
      final String csvText = utf8.decode(writtenBytes.sublist(3));
      expect(csvText.contains("'=CMD|calc"), isTrue);
      expect(csvText.contains("'-128.50"), isTrue);

      final PlatformPortRegistry registry = PlatformPortRegistry.createRuntime(
        operatingSystemOverride: 'android',
      );
      expect(registry.createLegacyStorageMigrator(), isA<LegacyStorageMigrator>());
    });
  });
}

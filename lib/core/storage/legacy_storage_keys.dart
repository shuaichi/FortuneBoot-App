import 'package:fortuneboot/core/platform/ohos_desktop_snapshot_bridge.dart';
import 'package:meta/meta.dart';

/// 四档收敛财务色觉模式（L4B 纯无 UI 值定义，1:1 对应 L4A `FinanceColorMode` 与《卷 C-01 §1.4.1 #4》）。
enum ConvergedFinanceColorMode {
  modeA('mode_a'),
  modeB('mode_b'),
  modeC('mode_c'),
  modeD('mode_d');

  const ConvergedFinanceColorMode(this.storageKey);

  final String storageKey;

  static ConvergedFinanceColorMode fromStorageKey(String? raw) {
    final String normalized = (raw ?? '').trim().toLowerCase();
    return switch (normalized) {
      'mode_a' || 'modea' || 'default' => ConvergedFinanceColorMode.modeA,
      'mode_b' || 'modeb' => ConvergedFinanceColorMode.modeB,
      'mode_c' || 'modec' || 'deuteranopia' || 'protanopia' =>
        ConvergedFinanceColorMode.modeC,
      'mode_d' || 'moded' || 'tritanopia' => ConvergedFinanceColorMode.modeD,
      _ => ConvergedFinanceColorMode.modeA,
    };
  }
}

/// 五套官方内置品牌主题枚举（L4B 纯无 UI 值定义，新装默认 `vibrantCoral`「好记多彩」对齐新版官网与 App 图标视觉体系）。
enum ConvergedBrandThemeId {
  vibrantCoral('vibrant_coral'),
  emeraldClassic('emerald_classic'),
  classicNavy('classic_navy'),
  xuanPaperInk('xuan_paper_ink'),
  obsidianGold('obsidian_gold');

  const ConvergedBrandThemeId(this.storageKey);

  final String storageKey;

  static ConvergedBrandThemeId fromStorageKey(String? raw) {
    final String normalized = (raw ?? '').trim().toLowerCase();
    return switch (normalized) {
      'emerald_classic' ||
      'emeraldclassic' ||
      'emerald' =>
        ConvergedBrandThemeId.emeraldClassic,
      'classic_navy' ||
      'classicnavy' ||
      'navy' ||
      'classic' =>
        ConvergedBrandThemeId.classicNavy,
      'xuan_paper_ink' ||
      'xuanpaperink' ||
      'xuan_paper' ||
      'xuan' ||
      'vermilion' =>
        ConvergedBrandThemeId.xuanPaperInk,
      'obsidian_gold' ||
      'obsidiangold' ||
      'obsidian' ||
      'black_gold' =>
        ConvergedBrandThemeId.obsidianGold,
      'vibrant_coral' ||
      'vibrantcoral' ||
      'coral' ||
      'default' ||
      _ =>
        ConvergedBrandThemeId.vibrantCoral,
    };
  }
}

/// 旧版 9 项财务与日历颜色角色枚举（对应 `fortune.preferences.financeColors.<role>`）。
enum LegacyColorRole {
  income,
  expense,
  transfer,
  adjust,
  advance,
  reimburse,
  holiday,
  rest,
  work,
}

/// 旧客户端（`App@23bd123` · `1.6.1+2026101816`）全量 53 项持久化键名与 v3 目标键权威字典。
abstract final class LegacyStorageKeys {
  const LegacyStorageKeys._();
  // ── 域 1：会话与节点配置（SharedPreferences · 7 键） ──
  static const String legacyUserToken = 'userToken';
  static const String legacyUserInfo = 'userInfo';
  static const String legacyBaseUrlProtocol = 'baseUrlProtocol';
  static const String legacyBaseUrlDomain = 'baseUrlDomain';
  static const String legacyBaseUrlPort = 'baseUrlPort';
  static const String legacyServerUrlHistory = 'serverUrlHistory';
  static const String legacyBooksManageLastTab = 'books_manage_last_tab';

  static const List<String> domain1SessionAndNode7Keys = <String>[
    legacyUserToken,
    legacyUserInfo,
    legacyBaseUrlProtocol,
    legacyBaseUrlDomain,
    legacyBaseUrlPort,
    legacyServerUrlHistory,
    legacyBooksManageLastTab,
  ];

  // ── 域 2：应用锁配置与双源校验串（4 SharedPreferences + 1 安全插件 = 5 键） ──
  static const String legacyAppLockEnabled = 'fortune.app_lock.enabled';
  static const String legacyAppLockMethod = 'fortune.app_lock.method';
  static const String legacyAppLockBiometricEnabled =
      'fortune.app_lock.biometric_enabled';
  static const String legacyAppLockPreferredUnlock =
      'fortune.app_lock.preferred_unlock';
  static const String legacyAppLockVerifier = 'fortune.app_lock.verifier';

  static const List<String> domain2AppLockSharedPrefs4Keys = <String>[
    legacyAppLockEnabled,
    legacyAppLockMethod,
    legacyAppLockBiometricEnabled,
    legacyAppLockPreferredUnlock,
  ];

  static const List<String> domain2AppLock5Keys = <String>[
    ...domain2AppLockSharedPrefs4Keys,
    legacyAppLockVerifier,
  ];

  // ── 域 3：常规与布局偏好（SharedPreferences · 8 键） ──
  static const String legacyBillingMonthStartDay =
      'fortune.preferences.billing.monthStartDay';
  /// View 6.4 账期日历月起始日兼容别名键（读写时与 `billing.monthStartDay` 及 `v3BillingMonthStartDay` 三键双向同步）。
  static const String calendarMonthStartDayAlias =
      'fortune.preferences.calendar.monthStartDay';
  static const String legacyBillingCopyUsesCurrentTime =
      'fortune.preferences.billing.copyUsesCurrentTime';
  static const String legacyThemeMode = 'fortune.preferences.theme.mode';
  static const String legacyLocaleCode = 'fortune.preferences.locale.code';
  static const String legacyDashboardHideAmounts =
      'fortune.preferences.dashboard.hideAmounts';
  static const String legacyDashboardLayout =
      'fortune.preferences.dashboard.layout';
  static const String legacyStatsLayout = 'fortune.preferences.stats.layout';
  static const String legacyAllowScreenCapture =
      'fortune.preferences.security.allowScreenCapture';

  static const List<String> domain3RegularPreferences8Keys = <String>[
    legacyBillingMonthStartDay,
    legacyBillingCopyUsesCurrentTime,
    legacyThemeMode,
    legacyLocaleCode,
    legacyDashboardHideAmounts,
    legacyDashboardLayout,
    legacyStatsLayout,
    legacyAllowScreenCapture,
  ];

  // ── 域 4：财务与日历色彩偏好（SharedPreferences · 10 键） ──
  static const String legacyFinanceColorsPreset =
      'fortune.preferences.financeColors.preset';
  static const String legacyFinanceColorsIncome =
      'fortune.preferences.financeColors.income';
  static const String legacyFinanceColorsExpense =
      'fortune.preferences.financeColors.expense';
  static const String legacyFinanceColorsTransfer =
      'fortune.preferences.financeColors.transfer';
  static const String legacyFinanceColorsAdjust =
      'fortune.preferences.financeColors.adjust';
  static const String legacyFinanceColorsAdvance =
      'fortune.preferences.financeColors.advance';
  static const String legacyFinanceColorsReimburse =
      'fortune.preferences.financeColors.reimburse';
  static const String legacyFinanceColorsHoliday =
      'fortune.preferences.financeColors.holiday';
  static const String legacyFinanceColorsRest =
      'fortune.preferences.financeColors.rest';
  static const String legacyFinanceColorsWork =
      'fortune.preferences.financeColors.work';

  static const List<String> domain4FinanceColors10Keys = <String>[
    legacyFinanceColorsPreset,
    legacyFinanceColorsIncome,
    legacyFinanceColorsExpense,
    legacyFinanceColorsTransfer,
    legacyFinanceColorsAdjust,
    legacyFinanceColorsAdvance,
    legacyFinanceColorsReimburse,
    legacyFinanceColorsHoliday,
    legacyFinanceColorsRest,
    legacyFinanceColorsWork,
  ];

  // ── 域 5：鸿蒙旧版桌面卡片明文存储（OHOS Preferences · 23 键） ──
  static const List<String> domain5OhosDesktopWidget23Keys =
      kLegacyOhosWidget23Keys;

  /// 全量 53 项旧持久化键（`7 + 5 + 8 + 10 + 23 = 53`）。
  static const List<String> all53Keys = <String>[
    ...domain1SessionAndNode7Keys,
    ...domain2AppLock5Keys,
    ...domain3RegularPreferences8Keys,
    ...domain4FinanceColors10Keys,
    ...domain5OhosDesktopWidget23Keys,
  ];

  /// 全部 20 项 1:1 逐值无损迁移源键（含延迟销毁的第 20 键 `fortune.app_lock.verifier`）。
  static const List<String> lossless20SourceKeys = <String>[
    ...domain1SessionAndNode7Keys,
    ...domain2AppLock5Keys,
    ...domain3RegularPreferences8Keys,
  ];

  /// 阶段 5 封账 `COMPLETED` 后允许在 `SharedPreferences` 中擦除的 19 项无损源键。
  static const List<String> stage5SharedPrefsLossless19Keys = <String>[
    ...domain1SessionAndNode7Keys,
    ...domain2AppLockSharedPrefs4Keys,
    ...domain3RegularPreferences8Keys,
  ];

  /// 阶段 5 封账 `COMPLETED` 后在 `SharedPreferences` 中擦除的全部 29 项旧源键（19 无损 + 10 归档色彩）。
  static const List<String> stage5SharedPrefsPurgeAll29Keys = <String>[
    ...stage5SharedPrefsLossless19Keys,
    ...domain4FinanceColors10Keys,
  ];

  // ── v2/v3 安装周期锚点与目标键名（持久化于 SecureVaultPort 与规范化偏好空间） ──
  /// iOS 卸载重装钥匙串孤儿数据判定标记（持久化于 `SharedPreferences`；卸载后随沙盒清空，用于识别孤儿 Keychain）。
  static const String v2InstallMarker = 'fortune.v2.install_marker';

  static const String v3MigrationJournalKey =
      'fortune.v3.migration.journal_v1';
  static const String v3MigrationStageMirrorPrefsKey =
      'fortune.v3.migration.stage_mirror';

  static const String v3AppLockEnabled = 'fortune.v3.app_lock.enabled';
  static const String v3AppLockMethod = 'fortune.v3.app_lock.method';
  static const String v3AppLockBiometricEnabled =
      'fortune.v3.app_lock.biometric_enabled';
  static const String v3AppLockPreferredUnlock =
      'fortune.v3.app_lock.preferred_unlock';
  static const String v3AppLockVerifier = 'fortune.v3.app_lock.verifier';
  static const String v3AppLockPinLength = 'fortune.v3.app_lock.pin_length';
  static const String v3AppLockGracePeriod = 'fortune.v3.app_lock.grace_period';
  static const String v3AppLockCorruptedRecoveryRequired =
      'fortune.v3.app_lock.corrupted_recovery_required';
  static const String v3AppLockCorruptedReason =
      'fortune.v3.app_lock.corrupted_reason';

  static const String v3BillingMonthStartDay =
      'fortune.v3.preferences.billing.monthStartDay';
  static const String v3BillingCopyUsesCurrentTime =
      'fortune.v3.preferences.billing.copyUsesCurrentTime';
  static const String v3ThemeMode = 'fortune.v3.preferences.theme.mode';
  static const String v3LocaleCode = 'fortune.v3.preferences.locale.code';
  static const String v3DashboardHideAmounts =
      'fortune.v3.preferences.dashboard.hideAmounts';
  static const String v3DashboardLayout =
      'fortune.v3.preferences.dashboard.layout';
  static const String v3StatsLayout = 'fortune.v3.preferences.stats.layout';
  static const String v3AllowScreenCapture =
      'fortune.v3.preferences.security.allowScreenCapture';
  static const String v3ColorMode = 'fortune.v3.preferences.colorMode';
  static const String v3BrandTheme = 'fortune.v3.preferences.theme.brand';

  static const String v3BooksLastTab = 'fortune.v3.books.last_tab';
  static const String v3ActiveBookScopePrefix =
      'fortune.v3.scope.active_book::';
  static const String v3StagedHttpsSession =
      'fortune.v3.session.staged_https_session';
  static const String v3PendingHttpsUpgradeSession =
      'fortune.v3.session.pending_https_upgrade_session';
  static const String v3CachedUserInfo = 'fortune.v3.session.user_info';
  static const String v3CurrentServerEndpoint =
      'fortune.v3.server.current_endpoint';
  static const String v3ServerUrlHistory = 'fortune.v3.server.url_history';

  /// 冷启动判定 `SharedPreferences` 是否存在任何 v2/v3 原地升级存量键的探针集合（防止无 `v2InstallMarker` 的存量 v2 升级误清 Keychain）。
  static const List<String> knownV3SharedPrefsProbeKeys = <String>[
    v3MigrationStageMirrorPrefsKey,
    v3CurrentServerEndpoint,
    v3ServerUrlHistory,
    v3AppLockEnabled,
    v3AppLockMethod,
    v3BillingMonthStartDay,
    v3ThemeMode,
    v3LocaleCode,
    v3DashboardHideAmounts,
    v3ColorMode,
    v3BrandTheme,
    v3BooksLastTab,
  ];

  /// 按 `(serverId, userId)` 隔离的当前活跃分组与账本上下文持久化键。
  static String activeBookScopeKey({
    required String serverId,
    required int userId,
  }) =>
      '$v3ActiveBookScopePrefix${serverId.trim().toLowerCase()}::$userId';

  /// 总览默认 7 卡全集（损坏 JSON 回退全显序列）。
  static const List<String> defaultDashboard7CardIds = <String>[
    'netWorth',
    'monthExpense',
    'monthIncome',
    'trend',
    'recentBills',
    'categoryTop',
    'quickAdd',
  ];

  /// 统计洞察默认 9 卡全集（损坏 JSON 回退全显序列）。
  static const List<String> defaultStats9CardIds = <String>[
    'overview',
    'calendar',
    'insight',
    'dimensionPreview',
    'trend',
    'categoryShare',
    'tags',
    'payees',
    'moreReports',
  ];
}

/// 10 项旧色彩偏好确定性 58 色白名单 9 角色双主题收敛器（严格对齐《卷 C-01 §1.4.1 第 4 行》）。
///
/// 【工程约束 / 防误报】本类中所有 `#RRGGBB` 令牌 100% 取自 `kRegisteredHexWhitelist` 58 色白名单，
/// 同时通过 `G-M1-01` 静态色彩白名单扫描与 `G-M1-03` 9 角色双主题精确映射校验。
@immutable
class LegacyColorConvergenceResolver {
  const LegacyColorConvergenceResolver();

  /// 将旧版 `preset` 字符串与 `.income` / `.expense` 32 位 ARGB 整数确定性收敛至 `Mode A~D`。
  ConvergedFinanceColorMode converge({
    String? rawPreset,
    Object? rawIncomeArgb,
    Object? rawExpenseArgb,
  }) {
    final String preset = (rawPreset ?? '').trim().toLowerCase();
    if (preset == 'default' || preset == 'mode_a') {
      return ConvergedFinanceColorMode.modeA;
    }
    if (preset == 'mode_b') {
      return ConvergedFinanceColorMode.modeB;
    }
    if (preset == 'deuteranopia' ||
        preset == 'protanopia' ||
        preset == 'mode_c') {
      return ConvergedFinanceColorMode.modeC;
    }
    if (preset == 'tritanopia' || preset == 'mode_d') {
      return ConvergedFinanceColorMode.modeD;
    }

    // 'custom' 或未识别预设：读取 .income 与 .expense 的 32 位 ARGB 主色相通道
    final int? inArgb = tryParse32BitArgb(rawIncomeArgb);
    final int? exArgb = tryParse32BitArgb(rawExpenseArgb);
    if (inArgb == null || exArgb == null) {
      return ConvergedFinanceColorMode.modeA;
    }

    final int inR = (inArgb >> 16) & 0xFF;
    final int inG = (inArgb >> 8) & 0xFF;
    final int inB = inArgb & 0xFF;

    final int exR = (exArgb >> 16) & 0xFF;
    final int exG = (exArgb >> 8) & 0xFF;
    final int exB = exArgb & 0xFF;

    // 收入绿占优 (G > R && G > B) 且 支出红占优 (R > G && R > B) -> Mode B (绿收红支)
    if (inG > inR && inG > inB && exR > exG && exR > exB) {
      return ConvergedFinanceColorMode.modeB;
    }
    // 支出蓝占优 (B > R && B > G) -> Mode C (琥珀收·蓝支)
    if (exB > exR && exB > exG) {
      return ConvergedFinanceColorMode.modeC;
    }
    // 收入蓝占优 (B > R && B > G) -> Mode D (蓝收·绯红支)
    if (inB > inR && inB > inG) {
      return ConvergedFinanceColorMode.modeD;
    }
    return ConvergedFinanceColorMode.modeA;
  }

  /// 解析合法 32 位有符号或无符号 ARGB 整数（`[-0x80000000, 0xFFFFFFFF]`），损坏或越界返回 `null`。
  static int? tryParse32BitArgb(Object? raw) {
    if (raw == null) {
      return null;
    }
    int? parsed;
    if (raw is int) {
      parsed = raw;
    } else if (raw is String) {
      final String trimmed = raw.trim();
      if (trimmed.isEmpty) {
        return null;
      }
      if (trimmed.startsWith('0x') || trimmed.startsWith('0X')) {
        parsed = int.tryParse(trimmed.substring(2), radix: 16);
      } else {
        parsed = int.tryParse(trimmed);
      }
    }
    if (parsed == null) {
      return null;
    }
    if (parsed < -0x80000000 || parsed > 0xFFFFFFFF) {
      return null;
    }
    return parsed & 0xFFFFFFFF;
  }

  /// 查询指定 `Mode A~D` 在亮/暗主题下全部 9 项业务颜色角色的注册白名单 6 位大写 HEX 令牌。
  Map<LegacyColorRole, String> resolveNineRoleTokens(
    ConvergedFinanceColorMode mode, {
    required bool isDark,
  }) {
    late final String incomeHex;
    late final String expenseHex;

    switch (mode) {
      case ConvergedFinanceColorMode.modeA:
        incomeHex = isDark ? '#FF6961' : '#C91F16';
        expenseHex = isDark ? '#34D364' : '#157330';
      case ConvergedFinanceColorMode.modeB:
        incomeHex = isDark ? '#34D364' : '#157330';
        expenseHex = isDark ? '#FF6961' : '#C91F16';
      case ConvergedFinanceColorMode.modeC:
        incomeHex = isDark ? '#FFB340' : '#9A5200';
        expenseHex = isDark ? '#60A5FA' : '#0059D6';
      case ConvergedFinanceColorMode.modeD:
        incomeHex = isDark ? '#60A5FA' : '#0059D6';
        expenseHex = isDark ? '#FCA5A5' : '#991B1B';
    }

    return <LegacyColorRole, String>{
      LegacyColorRole.income: incomeHex,
      LegacyColorRole.expense: expenseHex,
      LegacyColorRole.transfer: isDark ? '#D08BFF' : '#7D2AE8',
      LegacyColorRole.adjust: isDark ? '#A1A1AA' : '#475569',
      LegacyColorRole.advance: isDark ? '#818CF8' : '#4338CA',
      LegacyColorRole.reimburse: isDark ? '#2DD4BF' : '#0F766E',
      // .holiday 随当前 Mode 正向强调色（与 income 同色卡）
      LegacyColorRole.holiday: incomeHex,
      LegacyColorRole.rest: isDark ? '#2DD4BF' : '#0F766E',
      LegacyColorRole.work: isDark ? '#FFB340' : '#9A5200',
    };
  }
}

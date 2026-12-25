import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/orders/finance_order_v2_contracts.dart';
import 'package:meta/meta.dart';

/// `L3` 纯无 UI 依赖的外观主题偏好三态枚举（在 `L1/L2` 映射至 Flutter `ThemeMode`）。
enum AppThemePreferenceMode {
  system('system', '跟随系统'),
  light('light', '浅色模式'),
  dark('dark', 'OLED 纯黑暗色');

  const AppThemePreferenceMode(this.storageCode, this.labelZh);

  final String storageCode;
  final String labelZh;

  static AppThemePreferenceMode fromStorageCode(String? raw) {
    final String clean = (raw ?? '').trim().toLowerCase();
    return switch (clean) {
      'light' => AppThemePreferenceMode.light,
      'dark' => AppThemePreferenceMode.dark,
      _ => AppThemePreferenceMode.system,
    };
  }
}

/// `L3` 纯无 UI 依赖的多语言偏好枚举（在 `L1/L2` 映射至 `Locale?`）。
enum AppLocalePreference {
  zh('zh', '简体中文'),
  en('en', 'English'),
  system('system', '跟随系统');

  const AppLocalePreference(this.storageCode, this.labelZh);

  final String storageCode;
  final String labelZh;

  static AppLocalePreference fromStorageCode(String? raw) {
    final String clean = (raw ?? '').trim().toLowerCase();
    return switch (clean) {
      'en' || 'en_us' => AppLocalePreference.en,
      'system' => AppLocalePreference.system,
      _ => AppLocalePreference.zh,
    };
  }
}

/// `L3` 月账期起始日（`1..31`）变更跨特性联动端口（由 `DashboardCubit` 等实现，`L1` 注入全局偏好控制器，零 `L2` 横向导入）。
abstract interface class MonthStartDaySyncPort {
  Future<void> onMonthStartDayChanged(int nextMonthStartDay);
}

/// View 6.4 全局偏好设置不可变状态快照。
@immutable
class AppPreferencesState extends Equatable {
  const AppPreferencesState({
    this.monthStartDay = 1,
    this.themeMode = AppThemePreferenceMode.system,
    this.localePreference = AppLocalePreference.zh,
    this.financeColorMode = ConvergedFinanceColorMode.modeA,
    this.copyUsesCurrentTime = false,
    this.defaultHideAmounts = false,
    this.allowScreenCapture = false,
    this.serverDisplayConfigRaw = 'true',
    this.dashboardResetCount = 0,
    this.statsResetCount = 0,
    this.lastOhosPurgeResult,
    this.statusBannerMessage,
  });

  /// `1..31` 月账期起始日。
  final int monthStartDay;
  final AppThemePreferenceMode themeMode;
  final AppLocalePreference localePreference;
  final ConvergedFinanceColorMode financeColorMode;
  final bool copyUsesCurrentTime;
  final bool defaultHideAmounts;
  final bool allowScreenCapture;

  /// `GET /fortune/include/getDisplayConfig` 返回的 `sys.account.display` 原始字符串（`"true"` / `"false"`）。
  final String serverDisplayConfigRaw;

  final int dashboardResetCount;
  final int statsResetCount;
  final OhosPurgeResult? lastOhosPurgeResult;
  final String? statusBannerMessage;

  /// 选择 `29 / 30 / 31` 日时必须显式展示短月自动锚定月末说明（对齐《卷 B-02 §6.3 View 6.4》）。
  bool get requiresShortMonthAnchorNotice => monthStartDay >= 29;

  String get shortMonthAnchorNoticeZh =>
      '短月自动锚定当月最后一天，如平年 2 月锚定 28 日、闰年 29 日、小月 30 日';

  bool get screenCaptureBlocked => !allowScreenCapture;

  AppPreferencesState copyWith({
    int? monthStartDay,
    AppThemePreferenceMode? themeMode,
    AppLocalePreference? localePreference,
    ConvergedFinanceColorMode? financeColorMode,
    bool? copyUsesCurrentTime,
    bool? defaultHideAmounts,
    bool? allowScreenCapture,
    String? serverDisplayConfigRaw,
    int? dashboardResetCount,
    int? statsResetCount,
    OhosPurgeResult? lastOhosPurgeResult,
    String? statusBannerMessage,
    bool clearStatusBanner = false,
  }) {
    return AppPreferencesState(
      monthStartDay: monthStartDay ?? this.monthStartDay,
      themeMode: themeMode ?? this.themeMode,
      localePreference: localePreference ?? this.localePreference,
      financeColorMode: financeColorMode ?? this.financeColorMode,
      copyUsesCurrentTime: copyUsesCurrentTime ?? this.copyUsesCurrentTime,
      defaultHideAmounts: defaultHideAmounts ?? this.defaultHideAmounts,
      allowScreenCapture: allowScreenCapture ?? this.allowScreenCapture,
      serverDisplayConfigRaw:
          serverDisplayConfigRaw ?? this.serverDisplayConfigRaw,
      dashboardResetCount: dashboardResetCount ?? this.dashboardResetCount,
      statsResetCount: statsResetCount ?? this.statsResetCount,
      lastOhosPurgeResult: lastOhosPurgeResult ?? this.lastOhosPurgeResult,
      statusBannerMessage: clearStatusBanner
          ? null
          : (statusBannerMessage ?? this.statusBannerMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        monthStartDay,
        themeMode,
        localePreference,
        financeColorMode,
        copyUsesCurrentTime,
        defaultHideAmounts,
        allowScreenCapture,
        serverDisplayConfigRaw,
        dashboardResetCount,
        statsResetCount,
        lastOhosPurgeResult,
        statusBannerMessage,
      ];
}

/// View 6.4 全局偏好双向持久化仓储（同步写入标准 `fortune.preferences.*` 键与 `fortune.v3.preferences.*` 镜像键）。
class AppPreferencesStore {
  AppPreferencesStore({
    LegacyPreferencesDriver? preferencesDriver,
  }) : _driver = preferencesDriver ?? InMemoryLegacyPreferencesDriver();

  final LegacyPreferencesDriver _driver;

  Future<AppPreferencesState> loadInitialState() async {
    final int startDay = await readMonthStartDay();
    final String? rawTheme = await _readFirstNonEmptyString(<String>[
      LegacyStorageKeys.legacyThemeMode,
      LegacyStorageKeys.v3ThemeMode,
    ]);
    final String? rawLocale = await _readFirstNonEmptyString(<String>[
      LegacyStorageKeys.legacyLocaleCode,
      LegacyStorageKeys.v3LocaleCode,
    ]);
    final String? rawColor = await _readFirstNonEmptyString(<String>[
      LegacyStorageKeys.legacyFinanceColorsPreset,
      LegacyStorageKeys.v3ColorMode,
    ]);
    final bool copyCurr = await _readFirstBool(
      <String>[
        LegacyStorageKeys.legacyBillingCopyUsesCurrentTime,
        LegacyStorageKeys.v3BillingCopyUsesCurrentTime,
      ],
      fallback: false,
    );
    final bool hideAmounts = await _readFirstBool(
      <String>[
        LegacyStorageKeys.legacyDashboardHideAmounts,
        LegacyStorageKeys.v3DashboardHideAmounts,
      ],
      fallback: false,
    );
    final bool allowCapture = await _readFirstBool(
      <String>[
        LegacyStorageKeys.legacyAllowScreenCapture,
        LegacyStorageKeys.v3AllowScreenCapture,
      ],
      fallback: false,
    );

    return AppPreferencesState(
      monthStartDay: startDay,
      themeMode: AppThemePreferenceMode.fromStorageCode(rawTheme),
      localePreference: AppLocalePreference.fromStorageCode(rawLocale),
      financeColorMode: ConvergedFinanceColorMode.fromStorageKey(rawColor),
      copyUsesCurrentTime: copyCurr,
      defaultHideAmounts: hideAmounts,
      allowScreenCapture: allowCapture,
    );
  }

  Future<int> readMonthStartDay() async {
    for (final String key in <String>[
      LegacyStorageKeys.calendarMonthStartDayAlias,
      LegacyStorageKeys.legacyBillingMonthStartDay,
      LegacyStorageKeys.v3BillingMonthStartDay,
    ]) {
      final int? direct = await _driver.readInt(key);
      if (direct != null) {
        return direct.clamp(1, 31);
      }
      final String? str = await _driver.readString(key);
      if (str != null) {
        final int? parsed = int.tryParse(str.trim());
        if (parsed != null) {
          return parsed.clamp(1, 31);
        }
      }
    }
    return 1;
  }

  Future<void> writeMonthStartDay(int day) async {
    final int clamped = day.clamp(1, 31);
    await _driver.writeInt(LegacyStorageKeys.calendarMonthStartDayAlias, clamped);
    await _driver.writeInt(LegacyStorageKeys.legacyBillingMonthStartDay, clamped);
    await _driver.writeInt(LegacyStorageKeys.v3BillingMonthStartDay, clamped);
  }

  Future<void> writeThemeMode(AppThemePreferenceMode mode) async {
    await _driver.writeString(LegacyStorageKeys.legacyThemeMode, mode.storageCode);
    await _driver.writeString(LegacyStorageKeys.v3ThemeMode, mode.storageCode);
  }

  Future<void> writeLocalePreference(AppLocalePreference locale) async {
    await _driver.writeString(
      LegacyStorageKeys.legacyLocaleCode,
      locale.storageCode,
    );
    await _driver.writeString(
      LegacyStorageKeys.v3LocaleCode,
      locale.storageCode,
    );
  }

  Future<void> writeFinanceColorMode(ConvergedFinanceColorMode mode) async {
    await _driver.writeString(
      LegacyStorageKeys.legacyFinanceColorsPreset,
      mode.storageKey,
    );
    await _driver.writeString(LegacyStorageKeys.v3ColorMode, mode.storageKey);
  }

  Future<void> writeCopyUsesCurrentTime(bool enabled) async {
    await _driver.writeBool(
      LegacyStorageKeys.legacyBillingCopyUsesCurrentTime,
      enabled,
    );
    await _driver.writeBool(
      LegacyStorageKeys.v3BillingCopyUsesCurrentTime,
      enabled,
    );
  }

  Future<void> writeDefaultHideAmounts(bool hide) async {
    await _driver.writeBool(
      LegacyStorageKeys.legacyDashboardHideAmounts,
      hide,
    );
    await _driver.writeBool(LegacyStorageKeys.v3DashboardHideAmounts, hide);
  }

  Future<void> writeAllowScreenCapture(bool allow) async {
    await _driver.writeBool(
      LegacyStorageKeys.legacyAllowScreenCapture,
      allow,
    );
    await _driver.writeBool(LegacyStorageKeys.v3AllowScreenCapture, allow);
  }

  Future<String?> _readFirstNonEmptyString(List<String> keys) async {
    for (final String key in keys) {
      final String? val = await _driver.readString(key);
      if (val != null && val.trim().isNotEmpty) {
        return val.trim();
      }
    }
    return null;
  }

  Future<bool> _readFirstBool(
    List<String> keys, {
    required bool fallback,
  }) async {
    for (final String key in keys) {
      final bool? direct = await _driver.readBool(key);
      if (direct != null) {
        return direct;
      }
      final String? str = await _driver.readString(key);
      if (str != null) {
        final String clean = str.trim().toLowerCase();
        if (clean == 'true' || clean == '1') {
          return true;
        }
        if (clean == 'false' || clean == '0') {
          return false;
        }
      }
    }
    return fallback;
  }
}

/// View 6.4 全局偏好设置实时联动控制器（`L3` 共享 Cubit，严守零 `L2` 横向依赖与零 `Flutter UI` 包引用）。
class AppPreferencesCubit extends Cubit<AppPreferencesState> {
  AppPreferencesCubit({
    AppPreferencesStore? store,
    AppPreferencesState? initialState,
    AmountMaskCubit? amountMaskCubit,
    ScreenProtectionPort? screenProtectionPort,
    OhosDesktopSnapshotBridge? ohosSnapshotBridge,
    CardLayoutPreferencesResetPort? dashboardLayoutResetPort,
    CardLayoutPreferencesResetPort? statsLayoutResetPort,
    List<MonthStartDaySyncPort> monthStartDaySyncListeners =
        const <MonthStartDaySyncPort>[],
    Future<String> Function()? serverDisplayConfigLoader,
  })  : _store = store ?? AppPreferencesStore(),
        _amountMaskCubit = amountMaskCubit,
        _screenProtectionPort = screenProtectionPort,
        _ohosSnapshotBridge = ohosSnapshotBridge,
        _dashboardResetPort = dashboardLayoutResetPort,
        _statsResetPort = statsLayoutResetPort,
        _monthStartDayListeners =
            List<MonthStartDaySyncPort>.of(monthStartDaySyncListeners),
        _serverDisplayConfigLoader = serverDisplayConfigLoader,
        super(initialState ?? const AppPreferencesState());

  final AppPreferencesStore _store;
  final AmountMaskCubit? _amountMaskCubit;
  final ScreenProtectionPort? _screenProtectionPort;
  final OhosDesktopSnapshotBridge? _ohosSnapshotBridge;
  CardLayoutPreferencesResetPort? _dashboardResetPort;
  CardLayoutPreferencesResetPort? _statsResetPort;
  final List<MonthStartDaySyncPort> _monthStartDayListeners;
  Future<String> Function()? _serverDisplayConfigLoader;

  void bindLateCollaborators({
    CardLayoutPreferencesResetPort? dashboardLayoutResetPort,
    CardLayoutPreferencesResetPort? statsLayoutResetPort,
    List<MonthStartDaySyncPort> monthStartDaySyncListeners =
        const <MonthStartDaySyncPort>[],
    Future<String> Function()? serverDisplayConfigLoader,
  }) {
    if (dashboardLayoutResetPort != null) {
      _dashboardResetPort = dashboardLayoutResetPort;
    }
    if (statsLayoutResetPort != null) {
      _statsResetPort = statsLayoutResetPort;
    }
    for (final MonthStartDaySyncPort listener in monthStartDaySyncListeners) {
      if (!_monthStartDayListeners.contains(listener)) {
        _monthStartDayListeners.add(listener);
      }
    }
    if (serverDisplayConfigLoader != null) {
      _serverDisplayConfigLoader = serverDisplayConfigLoader;
    }
  }

  Future<void> hydrateFromStore() async {
    final AppPreferencesState loaded = await _store.loadInitialState();
    if (!isClosed) {
      emit(loaded);
    }
  }

  /// 同步 `GET /fortune/include/getDisplayConfig` 服务端默认金额显隐原始配置（`"true"` / `"false"`）。
  Future<void> refreshServerDisplayConfig() async {
    final Future<String> Function()? loader = _serverDisplayConfigLoader;
    if (loader == null) {
      return;
    }
    try {
      final String raw = (await loader()).trim().toLowerCase();
      if (!isClosed && (raw == 'true' || raw == 'false')) {
        emit(state.copyWith(serverDisplayConfigRaw: raw));
      }
    } on Object {
      // 离线或未选账本时保留既有默认值
    }
  }

  /// 设置 `1..31` 账期月起始日并实时联动总览/统计账期窗口。
  Future<void> setMonthStartDay(int day) async {
    final int clamped = day.clamp(1, 31);
    await _store.writeMonthStartDay(clamped);
    if (!isClosed) {
      emit(
        state.copyWith(
          monthStartDay: clamped,
          statusBannerMessage: clamped >= 29
              ? '已将账期起始日设为每月 $clamped 日（${state.shortMonthAnchorNoticeZh}）'
              : '已将账期起始日设为每月 $clamped 日',
        ),
      );
    }
    for (final MonthStartDaySyncPort listener in _monthStartDayListeners) {
      await listener.onMonthStartDayChanged(clamped);
    }
  }

  Future<void> setThemeMode(AppThemePreferenceMode mode) async {
    await _store.writeThemeMode(mode);
    if (!isClosed) {
      emit(
        state.copyWith(
          themeMode: mode,
          statusBannerMessage: '外观主题已切换为「${mode.labelZh}」',
        ),
      );
    }
  }

  Future<void> setLocalePreference(AppLocalePreference locale) async {
    await _store.writeLocalePreference(locale);
    if (!isClosed) {
      emit(
        state.copyWith(
          localePreference: locale,
          statusBannerMessage: '界面语言已切换为「${locale.labelZh}」',
        ),
      );
    }
  }

  Future<void> setFinanceColorMode(ConvergedFinanceColorMode mode) async {
    await _store.writeFinanceColorMode(mode);
    if (!isClosed) {
      emit(
        state.copyWith(
          financeColorMode: mode,
          statusBannerMessage: '财务语义色已实时切换至 ${mode.storageKey.toUpperCase()}',
        ),
      );
    }
  }

  Future<void> setCopyUsesCurrentTime(bool enabled) async {
    await _store.writeCopyUsesCurrentTime(enabled);
    if (!isClosed) {
      emit(
        state.copyWith(
          copyUsesCurrentTime: enabled,
          statusBannerMessage:
              enabled ? '复制流水将默认采用当前实例时间' : '复制流水将保留原流水历史交易时间',
        ),
      );
    }
  }

  Future<void> setDefaultHideAmounts(bool hide) async {
    await _store.writeDefaultHideAmounts(hide);
    _amountMaskCubit?.setHideAmounts(hide);
    if (!isClosed) {
      emit(
        state.copyWith(
          defaultHideAmounts: hide,
          statusBannerMessage: hide ? '已开启全局金额默认隐藏掩码' : '已关闭全局金额默认隐藏掩码',
        ),
      );
    }
  }

  Future<void> setAllowScreenCapture(bool allow) async {
    await _store.writeAllowScreenCapture(allow);
    await _screenProtectionPort?.setScreenCaptureBlocked(blocked: !allow);
    if (!isClosed) {
      emit(
        state.copyWith(
          allowScreenCapture: allow,
          statusBannerMessage:
              allow ? '已允许系统截屏与录屏' : '已开启系统级防截屏/录屏与后台高斯防窥保护',
        ),
      );
    }
  }

  /// 一键重置总览 7 卡默认布局（`fortune.preferences.dashboard.layout`，恢复 `quickAdd` 默认收纳于隐藏托盘）。
  Future<void> resetDashboard7CardLayout() async {
    await _dashboardResetPort?.resetLayoutToDefault();
    if (!isClosed) {
      emit(
        state.copyWith(
          dashboardResetCount: state.dashboardResetCount + 1,
          statusBannerMessage: '总览 7 卡布局已恢复出厂默认（极速记账卡默认收纳于隐藏托盘）',
        ),
      );
    }
  }

  /// 一键重置洞察 9 卡默认布局（`fortune.preferences.stats.layout`，保持 `moreReports` 归一化置底）。
  Future<void> resetStats9CardLayout() async {
    await _statsResetPort?.resetLayoutToDefault();
    if (!isClosed) {
      emit(
        state.copyWith(
          statsResetCount: state.statsResetCount + 1,
          statusBannerMessage: '统计洞察 9 卡布局已恢复出厂默认（更多深度报表恒定置底）',
        ),
      );
    }
  }

  /// 手动触发鸿蒙桌面卡片图 7F 场景 C 墓碑清扫并刷新脱敏空卡。
  Future<OhosPurgeResult> purgeOhosDesktopWidgetsManually() async {
    final OhosDesktopSnapshotBridge? bridge = _ohosSnapshotBridge;
    if (bridge == null) {
      return OhosPurgeResult.skippedNonOhos;
    }
    final OhosPurgeResult res = await bridge.purgeLegacyAndEnsureEmpty();
    if (!isClosed) {
      emit(
        state.copyWith(
          lastOhosPurgeResult: res,
          statusBannerMessage: res.confirmedCleared
              ? '鸿蒙桌面卡片已执行图 7F 三重回读刷空确认（0 明文残留）'
              : '鸿蒙桌面卡片已置位 clearRequired=true 墓碑锁定脱敏空态，后台持续补偿重试中',
        ),
      );
    }
    return res;
  }
}

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/orders/finance_order_v2_contracts.dart';
import 'package:meta/meta.dart';

/// `L3` 纯无 UI 依赖的外观主题偏好三态枚举（在 `L1/L2` 映射至 Flutter `ThemeMode`）。
enum AppThemePreferenceMode {
  system('system', '跟随系统', 'System'),
  light('light', '浅色模式', 'Light'),
  dark('dark', 'OLED 纯黑暗色', 'OLED Dark');

  const AppThemePreferenceMode(this.storageCode, this.labelZh, this.labelEn);

  final String storageCode;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String languageCode) =>
      CompiledLocaleCatalog.t(languageCode, 'domain.theme.$storageCode');

  static AppThemePreferenceMode fromStorageCode(String? raw) {
    final String clean = (raw ?? '').trim().toLowerCase();
    return switch (clean) {
      'light' => AppThemePreferenceMode.light,
      'dark' => AppThemePreferenceMode.dark,
      _ => AppThemePreferenceMode.system,
    };
  }
}

/// `L3` 纯无 UI 依赖的可扩展多语言偏好值对象（动态读取 `CompiledLocaleCatalog.supportedLocaleMetas`，零业务代码扩容新语言）。
@immutable
class AppLocalePreference extends Equatable {
  factory AppLocalePreference.fromStorageCode(String? raw) {
    final String clean = (raw ?? '').trim().replaceAll('-', '_');
    final String lower = clean.toLowerCase();
    if (lower == 'system') {
      return AppLocalePreference.system;
    }
    if (lower == 'en' || lower == 'en_us') {
      return AppLocalePreference.en;
    }
    if (lower.isEmpty || lower == 'zh' || lower == 'zh_cn') {
      return AppLocalePreference.zh;
    }
    final CompiledLocaleMeta? matched =
        CompiledLocaleCatalog.resolveLocaleMeta(clean);
    if (matched != null) {
      final String prefCode = matched.preferenceCode;
      if (prefCode == 'zh') return AppLocalePreference.zh;
      if (prefCode == 'en') return AppLocalePreference.en;
      return AppLocalePreference._(prefCode);
    }
    return AppLocalePreference.zh;
  }

  const AppLocalePreference._(this.storageCode);

  static const AppLocalePreference zh = AppLocalePreference._('zh');
  static const AppLocalePreference en = AppLocalePreference._('en');
  static const AppLocalePreference system = AppLocalePreference._('system');

  final String storageCode;

  static List<AppLocalePreference> get values => <AppLocalePreference>[
        for (final CompiledLocaleMeta meta
            in CompiledLocaleCatalog.supportedLocaleMetas)
          AppLocalePreference.fromStorageCode(meta.preferenceCode),
        system,
      ];

  String get effectiveLocaleTag {
    if (storageCode == 'system') {
      return CompiledLocaleCatalog.fallbackLocaleTag;
    }
    return CompiledLocaleCatalog.resolveLocaleMeta(storageCode)?.localeTag ??
        CompiledLocaleCatalog.fallbackLocaleTag;
  }

  String get labelZh => labelForLocale('zh_CN');

  String get labelEn => labelForLocale('en_US');

  String labelForLocale(String languageCode) {
    if (storageCode == 'system') {
      return CompiledLocaleCatalog.t(languageCode, 'domain.locale.system');
    }
    return CompiledLocaleCatalog.resolveLocaleMeta(storageCode)?.nativeName ??
        storageCode;
  }

  @override
  List<Object?> get props => <Object?>[storageCode];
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
    this.brandTheme = ConvergedBrandThemeId.vibrantCoral,
    this.customThemePack,
    this.localePreference = AppLocalePreference.zh,
    this.financeColorMode = ConvergedFinanceColorMode.modeA,
    this.copyUsesCurrentTime = false,
    this.defaultHideAmounts = false,
    this.allowScreenCapture = false,
    this.leftHandedMode = false,
    this.serverDisplayConfigRaw = 'true',
    this.dashboardResetCount = 0,
    this.statsResetCount = 0,
    this.lastOhosPurgeResult,
    this.statusBannerMessage,
  });

  /// `1..31` 月账期起始日。
  final int monthStartDay;
  final AppThemePreferenceMode themeMode;

  /// 官方三套内置品牌主题偏好（新装默认 `vibrantCoral`「好记多彩」对齐新版官网与 App 图标风格）。
  final ConvergedBrandThemeId brandTheme;

  /// 二期声明式 `.fbtheme.json` 自定义主题包预留状态槽位（非空时优先于 [brandTheme] 生效，切换到任一官方主题时自动清空回归官方预设）。
  final FortuneThemePackSpec? customThemePack;

  final AppLocalePreference localePreference;
  final ConvergedFinanceColorMode financeColorMode;
  final bool copyUsesCurrentTime;
  final bool defaultHideAmounts;
  final bool allowScreenCapture;

  /// 左手持握偏好：开启后手机悬浮导航坞将 `+` 极速记账圆球置于左侧、四页签胶囊置于右侧。
  final bool leftHandedMode;

  /// 服务端返回的默认金额显隐原始配置字符串（`"true"` / `"false"`）。
  final String serverDisplayConfigRaw;

  final int dashboardResetCount;
  final int statsResetCount;
  final OhosPurgeResult? lastOhosPurgeResult;
  final String? statusBannerMessage;

  /// 选择 `29 / 30 / 31` 日时必须显式展示短月自动锚定月末说明（对齐《卷 B-02 §6.3 View 6.4》）。
  bool get requiresShortMonthAnchorNotice => monthStartDay >= 29;

  String get shortMonthAnchorNoticeZh =>
      '短月自动锚定当月最后一天，如平年 2 月锚定 28 日、闰年 29 日、小月 30 日';

  String get shortMonthAnchorNoticeEn =>
      'Shorter months snap to the last day of the month (e.g. Feb 28/29 or 30th).';

  String shortMonthAnchorNoticeForLocale(String languageCode) =>
      CompiledLocaleCatalog.t(
        languageCode,
        'domain.prefs.short_month_anchor_notice',
      );

  bool get screenCaptureBlocked => !allowScreenCapture;

  AppPreferencesState copyWith({
    int? monthStartDay,
    AppThemePreferenceMode? themeMode,
    ConvergedBrandThemeId? brandTheme,
    FortuneThemePackSpec? customThemePack,
    bool clearCustomThemePack = false,
    AppLocalePreference? localePreference,
    ConvergedFinanceColorMode? financeColorMode,
    bool? copyUsesCurrentTime,
    bool? defaultHideAmounts,
    bool? allowScreenCapture,
    bool? leftHandedMode,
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
      brandTheme: brandTheme ?? this.brandTheme,
      customThemePack: clearCustomThemePack
          ? null
          : (customThemePack ?? this.customThemePack),
      localePreference: localePreference ?? this.localePreference,
      financeColorMode: financeColorMode ?? this.financeColorMode,
      copyUsesCurrentTime: copyUsesCurrentTime ?? this.copyUsesCurrentTime,
      defaultHideAmounts: defaultHideAmounts ?? this.defaultHideAmounts,
      allowScreenCapture: allowScreenCapture ?? this.allowScreenCapture,
      leftHandedMode: leftHandedMode ?? this.leftHandedMode,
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
        brandTheme,
        customThemePack?.id,
        customThemePack?.toJsonString(pretty: false),
        localePreference,
        financeColorMode,
        copyUsesCurrentTime,
        defaultHideAmounts,
        allowScreenCapture,
        leftHandedMode,
        serverDisplayConfigRaw,
        dashboardResetCount,
        statsResetCount,
        lastOhosPurgeResult,
        statusBannerMessage,
      ];
}

/// View 6.4 全局偏好双向持久化仓储（同步写入标准偏好键与 v3 镜像键）。
class AppPreferencesStore {
  AppPreferencesStore({
    LegacyPreferencesDriver? preferencesDriver,
  }) : _driver = preferencesDriver ?? InMemoryLegacyPreferencesDriver();

  static const String v3LeftHandedModeKey =
      'fortune.v3.preferences.ergonomics.leftHanded';

  final LegacyPreferencesDriver _driver;

  Future<AppPreferencesState> loadInitialState() async {
    final int startDay = await readMonthStartDay();
    final String? rawTheme = await _readFirstNonEmptyString(<String>[
      LegacyStorageKeys.legacyThemeMode,
      LegacyStorageKeys.v3ThemeMode,
    ]);
    final String? rawBrandTheme = await _readFirstNonEmptyString(const <String>[
      LegacyStorageKeys.v3BrandTheme,
    ]);
    final String? rawCustomThemeJson =
        await _readFirstNonEmptyString(const <String>[
      LegacyStorageKeys.v3CustomThemePackJson,
    ]);
    final FortuneThemePackSpec? parsedCustomPack = rawCustomThemeJson == null
        ? null
        : FortuneThemePackSpec.parseAndValidateJson(rawCustomThemeJson).pack;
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
    final bool leftHanded = await _readFirstBool(
      const <String>[v3LeftHandedModeKey],
      fallback: false,
    );

    return AppPreferencesState(
      monthStartDay: startDay,
      themeMode: AppThemePreferenceMode.fromStorageCode(rawTheme),
      brandTheme: ConvergedBrandThemeId.fromStorageKey(rawBrandTheme),
      customThemePack: parsedCustomPack,
      localePreference: AppLocalePreference.fromStorageCode(rawLocale),
      financeColorMode: ConvergedFinanceColorMode.fromStorageKey(rawColor),
      copyUsesCurrentTime: copyCurr,
      defaultHideAmounts: hideAmounts,
      allowScreenCapture: allowCapture,
      leftHandedMode: leftHanded,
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

  Future<void> writeBrandTheme(ConvergedBrandThemeId brandTheme) async {
    await _driver.writeString(
      LegacyStorageKeys.v3BrandTheme,
      brandTheme.storageKey,
    );
  }

  Future<void> writeCustomThemePack(FortuneThemePackSpec? pack) async {
    if (pack == null) {
      await _driver.remove(LegacyStorageKeys.v3CustomThemePackJson);
      return;
    }
    await _driver.writeString(
      LegacyStorageKeys.v3CustomThemePackJson,
      pack.toJsonString(pretty: false),
    );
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

  Future<void> writeLeftHandedMode(bool leftHanded) async {
    await _driver.writeBool(v3LeftHandedModeKey, leftHanded);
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

  /// 同步 `GET /fortune/include/getDisplayConfig` 服务端默认金额显隐配置（`"true"` / `"false"`）。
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
          statusBannerMessage: state.localePreference == AppLocalePreference.en
              ? (clamped >= 29
                  ? 'Billing cycle start set to day $clamped (${state.shortMonthAnchorNoticeEn})'
                  : 'Billing cycle start set to day $clamped of each month')
              : (clamped >= 29
                  ? '已将账期起始日设为每月 $clamped 日（${state.shortMonthAnchorNoticeZh}）'
                  : '已将账期起始日设为每月 $clamped 日'),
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
          statusBannerMessage: state.localePreference == AppLocalePreference.en
              ? 'Appearance switched to ${mode.labelEn}'
              : '外观主题已切换为「${mode.labelZh}」',
        ),
      );
    }
  }

  Future<void> setBrandTheme(ConvergedBrandThemeId brandTheme) async {
    await _store.writeBrandTheme(brandTheme);
    await _store.writeCustomThemePack(null);
    if (!isClosed) {
      final String localeTag = state.localePreference.effectiveLocaleTag;
      final String themeName = CompiledLocaleCatalog.t(
        localeTag,
        'domain.brand_theme.${brandTheme.storageKey}',
      );
      emit(
        state.copyWith(
          brandTheme: brandTheme,
          clearCustomThemePack: true,
          statusBannerMessage: CompiledLocaleCatalog.t(
            localeTag,
            'domain.prefs.brand_theme_switched',
            <String, Object?>{'name': themeName},
          ),
        ),
      );
    }
  }

  /// 二期 `.fbtheme.json` 主题插件安装预留入口：经 WCAG 2.1 AA（`>= 4.50:1`）校验通过后即时持久化并应用全站令牌。
  Future<FortuneThemePackValidationResult> applyCustomThemePackJson(
    String rawJson,
  ) async {
    final FortuneThemePackValidationResult validation =
        FortuneThemePackSpec.parseAndValidateJson(rawJson);
    if (!validation.isValid || validation.pack == null) {
      return validation;
    }
    final FortuneThemePackSpec pack = validation.pack!;
    await _store.writeCustomThemePack(pack);
    if (!isClosed) {
      final bool isEn = state.localePreference == AppLocalePreference.en;
      final String displayName = isEn ? pack.nameEn : pack.nameZh;
      emit(
        state.copyWith(
          customThemePack: pack,
          statusBannerMessage: CompiledLocaleCatalog.t(
            state.localePreference.effectiveLocaleTag,
            'domain.prefs.brand_theme_switched',
            <String, Object?>{'name': displayName},
          ),
        ),
      );
    }
    return validation;
  }

  Future<void> setLocalePreference(AppLocalePreference locale) async {
    await _store.writeLocalePreference(locale);
    if (!isClosed) {
      emit(
        state.copyWith(
          localePreference: locale,
          statusBannerMessage: CompiledLocaleCatalog.t(
            locale.effectiveLocaleTag,
            'domain.prefs.locale_switched',
            <String, Object?>{
              'name': locale.labelForLocale(locale.effectiveLocaleTag),
            },
          ),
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
          statusBannerMessage: state.localePreference == AppLocalePreference.en
              ? switch (mode) {
                  ConvergedFinanceColorMode.modeA =>
                    'Color scheme set to Red In / Green Out',
                  ConvergedFinanceColorMode.modeB =>
                    'Color scheme set to Green In / Red Out',
                  ConvergedFinanceColorMode.modeC =>
                    'Color scheme set to Red-Green Safe',
                  ConvergedFinanceColorMode.modeD =>
                    'Color scheme set to Blue-Yellow Safe',
                }
              : switch (mode) {
                  ConvergedFinanceColorMode.modeA => '收支配色方案已切换为「红收绿支」',
                  ConvergedFinanceColorMode.modeB => '收支配色方案已切换为「绿收红支」',
                  ConvergedFinanceColorMode.modeC => '收支配色方案已切换为「红绿色觉友好」',
                  ConvergedFinanceColorMode.modeD => '收支配色方案已切换为「蓝黄色觉友好」',
                },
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
          statusBannerMessage: state.localePreference == AppLocalePreference.en
              ? (enabled
                  ? 'Duplicated bills now use current time'
                  : 'Duplicated bills now keep original time')
              : (enabled ? '复制流水将默认使用当前时间' : '复制流水将保留原流水交易时间'),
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
          statusBannerMessage: state.localePreference == AppLocalePreference.en
              ? (hide
                  ? 'Default amount privacy masking enabled'
                  : 'Default amount privacy masking disabled')
              : (hide ? '已开启金额默认隐藏保护' : '已关闭金额默认隐藏保护'),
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
          statusBannerMessage: state.localePreference == AppLocalePreference.en
              ? (allow
                  ? 'Screen capture & recording allowed'
                  : 'Screen capture blocked & background privacy blur enabled')
              : (allow ? '已允许系统截屏与录屏' : '已开启系统级防截屏与后台模糊防窥保护'),
        ),
      );
    }
  }

  Future<void> setLeftHandedMode(bool leftHanded) async {
    await _store.writeLeftHandedMode(leftHanded);
    if (!isClosed) {
      emit(
        state.copyWith(
          leftHandedMode: leftHanded,
          statusBannerMessage: state.localePreference == AppLocalePreference.en
              ? (leftHanded
                  ? 'Left-handed mode enabled (Quick Record on left)'
                  : 'Restored default right-handed dock layout')
              : (leftHanded ? '已开启左手持握模式，记账按钮已移至左侧' : '已恢复右手持握默认布局'),
        ),
      );
    }
  }

  /// 一键重置总览默认卡片布局。
  Future<void> resetDashboard7CardLayout() async {
    await _dashboardResetPort?.resetLayoutToDefault();
    if (!isClosed) {
      emit(
        state.copyWith(
          dashboardResetCount: state.dashboardResetCount + 1,
          statusBannerMessage: state.localePreference == AppLocalePreference.en
              ? 'Overview card layout restored to default'
              : '总览卡片布局已恢复默认（快捷记账入口默认收纳）',
        ),
      );
    }
  }

  /// 一键重置洞察默认卡片布局。
  Future<void> resetStats9CardLayout() async {
    await _statsResetPort?.resetLayoutToDefault();
    if (!isClosed) {
      emit(
        state.copyWith(
          statsResetCount: state.statsResetCount + 1,
          statusBannerMessage: state.localePreference == AppLocalePreference.en
              ? 'Insights card layout restored to default'
              : '洞察卡片布局已恢复默认（扩展报表保持置底）',
        ),
      );
    }
  }

  /// 手动清理鸿蒙桌面卡片缓存并刷新为空状态。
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
          statusBannerMessage: state.localePreference == AppLocalePreference.en
              ? (res.confirmedCleared
                  ? 'Desktop widget cache cleared with zero plaintext residue'
                  : 'Desktop widgets switched to privacy-safe empty state')
              : (res.confirmedCleared
                  ? '鸿蒙桌面卡片缓存已全部清空（无明文残留）'
                  : '鸿蒙桌面卡片已切换为隐私保护空状态，后台将继续完成同步清理'),
        ),
      );
    }
    return res;
  }
}

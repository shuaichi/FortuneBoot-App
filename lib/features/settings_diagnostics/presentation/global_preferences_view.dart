import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// View 6.4 全局偏好设置、隐私安全中心、四档 58 色觉语义切换与 7 卡/9 卡双看板重置工作台
/// （`UI-P5` Apple Settings 无框超椭圆分组白卡岛 + `28×28` 彩底图标徽章 + `56pt` 缩进 `0.5pt` 细线 + 原生 `CupertinoSwitch` 升级）。
///
/// 【工程约束 / 防误报】
/// 1. 严守五层单向依赖铁律：`lib/features/settings_diagnostics/` 不含任何跨 `L2` 横向 `import`；
/// 2. 月账期起始日采用紧凑 `FbPickerSummaryRow` + 底部 `1..31` 分行面板选择，消灭 31 枚药丸平铺墙；
///    选择 `29 / 30 / 31` 作为月账期起始日时，原位高亮展示短月自动锚定月末提示；
/// 3. 100% 采用 `kRegisteredHexWhitelist` 58 色语义令牌（零 `Colors.*`、零野生 HEX），
///    全部交互控件触控热区均严格 `>= 44×44pt`，适配 6 组硬件姿态 Profile × `1.0x~3.0x` 零溢出。
class GlobalPreferencesView extends StatefulWidget {
  const GlobalPreferencesView({
    required this.cubit,
    super.key,
    this.appLockController,
    this.onOpenUserProfile,
    this.onOpenPasswordChangeModal,
    this.onOpenIncludePolicyModal,
    this.onOpenDiagnosticsAuditCenter,
    this.onSafeLogout,
  });

  final AppPreferencesCubit cubit;
  final AppLockController? appLockController;
  final VoidCallback? onOpenUserProfile;
  final VoidCallback? onOpenPasswordChangeModal;
  final VoidCallback? onOpenIncludePolicyModal;
  final VoidCallback? onOpenDiagnosticsAuditCenter;
  final VoidCallback? onSafeLogout;

  @override
  State<GlobalPreferencesView> createState() => _GlobalPreferencesViewState();
}

class _GlobalPreferencesViewState extends State<GlobalPreferencesView> {
  late final TextEditingController _currentPinCtrl;
  late final TextEditingController _newPinCtrl;
  late final TextEditingController _confirmPinCtrl;
  bool _showAppLockPinEditor = false;

  @override
  void initState() {
    super.initState();
    _currentPinCtrl = TextEditingController();
    _newPinCtrl = TextEditingController();
    _confirmPinCtrl = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.cubit.refreshServerDisplayConfig();
      }
    });
  }

  @override
  void dispose() {
    _currentPinCtrl
      ..clear()
      ..dispose();
    _newPinCtrl
      ..clear()
      ..dispose();
    _confirmPinCtrl
      ..clear()
      ..dispose();
    super.dispose();
  }

  AppLockController? _resolveAppLockController(BuildContext context) {
    if (widget.appLockController != null) {
      return widget.appLockController;
    }
    try {
      return context.read<AppLockController>();
    } on Object {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    const HigTextStyles textStyles = HigTextStyles();
    final AppLockController? lockCtrl = _resolveAppLockController(context);
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    return BlocBuilder<ActiveScopeCubit, ActiveScopeState>(
      builder: (BuildContext context, ActiveScopeState scopeState) {
        return BlocBuilder<AppPreferencesCubit, AppPreferencesState>(
          bloc: widget.cubit,
          builder: (BuildContext context, AppPreferencesState prefs) {
            return SingleChildScrollView(
              key: const ValueKey<String>('view_6_4_global_preferences_scroll'),
              padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 28.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (prefs.statusBannerMessage != null &&
                      prefs.statusBannerMessage!.trim().isNotEmpty) ...<Widget>[
                    DecoratedBox(
                      key: const ValueKey<String>('global_prefs_status_banner'),
                      decoration: ShapeDecoration(
                        color: semantic.systemSuccessTeal.tintSurface,
                        shape: ContinuousRectangleBorder(
                          borderRadius: BorderRadius.circular(20.0),
                          side: BorderSide(
                            color: semantic.systemSuccessTeal.foreground
                                .withValues(alpha: 0.45),
                          ),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Text(
                          prefs.statusBannerMessage!,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: semantic.systemSuccessTeal.foreground,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12.0),
                  ],

                  _buildBillingAndMonthStartDayCard(
                    context: context,
                    prefs: prefs,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                    expandedScale: expandedScale,
                  ),
                  const SizedBox(height: 14.0),
                  _buildThemeLocaleAndFinanceColorCard(
                    prefs: prefs,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                  const SizedBox(height: 14.0),
                  _buildPrivacyAndAppLockCard(
                    prefs: prefs,
                    lockCtrl: lockCtrl,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                    expandedScale: expandedScale,
                  ),
                  const SizedBox(height: 14.0),
                  _buildDualCardLayoutResetCard(
                    prefs: prefs,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                  const SizedBox(height: 14.0),
                  _buildOhosDiagnosticsAndCreditsCard(
                    prefs: prefs,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCupertinoPreferenceSwitchRow({
    required Key rowKey,
    required IconData icon,
    required HigBadgeTone tone,
    required String title,
    required String subtitle,
    required bool value,
    required VoidCallback onToggle,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
    Color? activeTrackColor,
  }) {
    final Widget cupertinoSwitch = HigCupertinoSwitch(
      value: value,
      activeTrackColor: activeTrackColor ?? semantic.focusBlue.solidFill,
      onChanged: (_) => onToggle(),
    );

    return HigCupertinoPressableRow(
      rowKey: rowKey,
      minHeight: 52.0,
      selected: value,
      semanticsLabel: context.t('accounts.s_61904a8a', <String, Object?>{'p0': title, 'p1': value ? "已开启" : "已关闭", 'p2': value ? "On" : "Off"}),
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16.0, 8.0, 12.0, 8.0),
        child: expandedScale
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      HigSquircleIconBadge(icon: icon, tone: tone),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: BalancedCjkLabel(
                          title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: surfaces.primaryInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3.0),
                  Padding(
                    padding: const EdgeInsets.only(left: 40.0),
                    child: BalancedCjkLabel(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: surfaces.mutedInk,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: cupertinoSwitch,
                  ),
                ],
              )
            : Row(
                children: <Widget>[
                  HigSquircleIconBadge(icon: icon, tone: tone),
                  const SizedBox(width: 12.0),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        BalancedCjkLabel(
                          title,
                          style: TextStyle(
                            fontSize: 14.0,
                            fontWeight: FontWeight.w500,
                            color: surfaces.primaryInk,
                          ),
                        ),
                        const SizedBox(height: 2.0),
                        BalancedCjkLabel(
                          subtitle,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: surfaces.mutedInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  cupertinoSwitch,
                ],
              ),
      ),
    );
  }



  Widget _buildBillingAndMonthStartDayCard({
    required BuildContext context,
    required AppPreferencesState prefs,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required bool expandedScale,
  }) {
    return HigGroupedSectionCard(
      key: const ValueKey<String>('prefs_billing_month_start_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BalancedCjkLabel(
                  context.t('settings_diagnostics.s_1f5f2dce'),
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                const SizedBox(height: 4.0),
                Text(
                  context.t('settings_diagnostics.s_132ead17'),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: surfaces.secondaryInk,
                  ),
                ),
                const SizedBox(height: 10.0),
                FbPickerSummaryRow(
                  key: const ValueKey<String>('month_start_day_picker_trigger'),
                  leadingIcon: Icons.calendar_month_rounded,
                  label: context.t('settings_diagnostics.s_77db6d29'),
                  summaryText: context.t('recurring_bills.s_d19257af', <String, Object?>{'p0': prefs.monthStartDay}),
                  onTap: () => _openMonthStartDayPickerSheet(
                    context: context,
                    currentDay: prefs.monthStartDay,
                    surfaces: surfaces,
                    semantic: semantic,
                  ),
                ),
                if (prefs.requiresShortMonthAnchorNotice) ...<Widget>[
                  const SizedBox(height: 10.0),
                  DecoratedBox(
                    key: const ValueKey<String>(
                      'month_start_day_short_month_notice',
                    ),
                    decoration: ShapeDecoration(
                      color: semantic.pendingAmber.tintSurface,
                      shape: ContinuousRectangleBorder(
                        borderRadius: BorderRadius.circular(18.0),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Text(
                        prefs.shortMonthAnchorNoticeForLocale(context.languageCode),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: semantic.pendingAmber.foreground,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const HigInsetHairline(),
          _buildCupertinoPreferenceSwitchRow(
            rowKey: const ValueKey<String>(
              'pref_toggle_copy_uses_current_time',
            ),
            icon: Icons.schedule_send_rounded,
            tone: HigBadgeTone.orderIndigo,
            title: context.t('settings_diagnostics.s_54c072a3'),
            subtitle: prefs.copyUsesCurrentTime
                ? context.t('settings_diagnostics.s_834a76ae')
                : context.t('settings_diagnostics.s_6484c46b'),
            value: prefs.copyUsesCurrentTime,
            onToggle: () => widget.cubit.setCopyUsesCurrentTime(
              !prefs.copyUsesCurrentTime,
            ),
            semantic: semantic,
            surfaces: surfaces,
            expandedScale: expandedScale,
          ),
        ],
      ),
    );
  }

  Future<void> _openMonthStartDayPickerSheet({
    required BuildContext context,
    required int currentDay,
    required FortuneSurfacePalette surfaces,
    required FortuneSemanticTheme semantic,
  }) async {
    final int? picked = await showFbAdaptivePickerOverlay<int>(
      context: context,
      mobileHeightFactor: 0.72,
      builder: (BuildContext sheetContext) {
        final List<List<int>> rowsOfSix = <List<int>>[];
        for (int start = 1; start <= 31; start += 6) {
          final List<int> row = <int>[];
          for (int d = start; d < start + 6 && d <= 31; d++) {
            row.add(d);
          }
          rowsOfSix.add(row);
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            HigVibrancySheetHeader(
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: BalancedCjkLabel(
                      sheetContext.t('settings_diagnostics.s_5b416898'),
                      style: TextStyle(
                        fontSize: 16.0,
                        fontWeight: FontWeight.w700,
                        color: surfaces.primaryInk,
                      ),
                    ),
                  ),
                  HigSheetCloseButton(
                    buttonKey:
                        const ValueKey<String>('month_start_day_sheet_close'),
                    semanticsLabel: sheetContext.t('settings_diagnostics.s_f1a41775'),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                key: const ValueKey<String>('month_start_day_31_grid'),
                padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 24.0),
                child: HigGroupedSectionCard(
                  child: Padding(
                    padding: const EdgeInsets.all(14.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        for (final List<int> row in rowsOfSix)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: Wrap(
                              spacing: 8.0,
                              runSpacing: 8.0,
                              children: <Widget>[
                                for (final int day in row)
                                  HigActionChip(
                                    key: ValueKey<String>(
                                      'month_start_day_chip_$day',
                                    ),
                                    label: sheetContext.t('settings_diagnostics.s_bd293f69', <String, Object?>{'p0': day}),
                                    selected: currentDay == day,
                                    semanticCard: semantic.focusBlue,
                                    onTap: () =>
                                        Navigator.of(sheetContext).pop(day),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    if (picked != null && mounted) {
      await widget.cubit.setMonthStartDay(picked);
    }
  }

  Widget _buildThemeLocaleAndFinanceColorCard({
    required AppPreferencesState prefs,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    return HigGroupedSectionCard(
      key: const ValueKey<String>('prefs_theme_locale_color_card'),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              context.t('settings_diagnostics.s_7c502cd9'),
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 10.0),
            Text(
              context.t('settings_diagnostics.brand_theme_section_label'),
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 6.0),
            _buildOfficialBrandThemeSelector(
              prefs: prefs,
              semantic: semantic,
              surfaces: surfaces,
            ),
            const SizedBox(height: 12.0),
            Text(
              context.t('settings_diagnostics.s_1fc1803b'),
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 6.0),
            HigSegmentedControl<AppThemePreferenceMode>(
              key: const ValueKey<String>('pref_theme_segmented_control'),
              selectedValue: prefs.themeMode,
              onChanged: widget.cubit.setThemeMode,
              items: <HigSegmentItem<AppThemePreferenceMode>>[
                for (final AppThemePreferenceMode mode
                    in AppThemePreferenceMode.values)
                  HigSegmentItem<AppThemePreferenceMode>(
                    value: mode,
                    itemKey: ValueKey<String>('pref_theme_${mode.storageCode}'),
                    label: mode.labelForLocale(context.languageCode),
                  ),
              ],
            ),
            const SizedBox(height: 12.0),
            Text(
              context.t('settings_diagnostics.s_eb9d79ae'),
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 6.0),
            HigSegmentedControl<String>(
              key: const ValueKey<String>('pref_locale_segmented_control'),
              selectedValue: prefs.localePreference.storageCode,
              onChanged: (String code) => widget.cubit.setLocalePreference(
                AppLocalePreference.fromStorageCode(code),
              ),
              items: <HigSegmentItem<String>>[
                for (final CompiledLocaleMeta meta
                    in CompiledLocaleCatalog.supportedLocaleMetas)
                  HigSegmentItem<String>(
                    value: meta.preferenceCode,
                    itemKey: ValueKey<String>('pref_locale_${meta.preferenceCode}'),
                    label: meta.nativeName,
                  ),
                HigSegmentItem<String>(
                  value: AppLocalePreference.system.storageCode,
                  itemKey: const ValueKey<String>('pref_locale_system'),
                  label: context.t('settings_diagnostics.s_1f436457'),
                ),
              ],
            ),
            const SizedBox(height: 12.0),
            Text(
              context.t('settings_diagnostics.s_ea9d1fd6'),
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 6.0),
            HigSegmentedControl<bool>(
              key: const ValueKey<String>('pref_handedness_segmented_control'),
              selectedValue: prefs.leftHandedMode,
              onChanged: widget.cubit.setLeftHandedMode,
              items: <HigSegmentItem<bool>>[
                HigSegmentItem<bool>(
                  value: false,
                  itemKey: const ValueKey<String>('pref_handedness_right'),
                  label: context.t('settings_diagnostics.s_767fcf12'),
                ),
                HigSegmentItem<bool>(
                  value: true,
                  itemKey: const ValueKey<String>('pref_handedness_left'),
                  label: context.t('settings_diagnostics.s_a1205c55'),
                ),
              ],
            ),
            const SizedBox(height: 12.0),
            Text(
              context.t('settings_diagnostics.s_7873dc58'),
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 8.0),
            Builder(
              builder: (BuildContext context) {
                final TextScaler scaler = MediaQuery.textScalerOf(context);
                final bool isExpandedColorScale = scaler is HigTypographyScale
                    ? scaler.isExpandedAccessibilityLayout
                    : (scaler.scale(10.0) / 10.0) >= 1.35;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    DecoratedBox(
                      key: const ValueKey<String>(
                        'pref_finance_color_grouped_list',
                      ),
              decoration: BoxDecoration(
                color: surfaces.insetSurface,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(color: surfaces.cardDivider),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildAlignedFinanceColorOptionRow(
                    rowKeyName: 'pref_finance_color_modeA',
                    mode: ConvergedFinanceColorMode.modeA,
                    label: context.t('settings_diagnostics.s_4e3aa32e'),
                    selected: prefs.financeColorMode ==
                        ConvergedFinanceColorMode.modeA,
                    semantic: semantic,
                    surfaces: surfaces,
                    expandedScale: isExpandedColorScale,
                  ),
                  const HigInsetHairline(indent: 42.0),
                  _buildAlignedFinanceColorOptionRow(
                    rowKeyName: 'pref_finance_color_modeB',
                    mode: ConvergedFinanceColorMode.modeB,
                    label: context.t('settings_diagnostics.s_0eff22e1'),
                    selected: prefs.financeColorMode ==
                        ConvergedFinanceColorMode.modeB,
                    semantic: semantic,
                    surfaces: surfaces,
                    expandedScale: isExpandedColorScale,
                  ),
                  const HigInsetHairline(indent: 42.0),
                  _buildAlignedFinanceColorOptionRow(
                    rowKeyName: 'pref_finance_color_modeC',
                    mode: ConvergedFinanceColorMode.modeC,
                    label: context.t('settings_diagnostics.s_fc183820'),
                    selected: prefs.financeColorMode ==
                        ConvergedFinanceColorMode.modeC,
                    semantic: semantic,
                    surfaces: surfaces,
                    expandedScale: isExpandedColorScale,
                  ),
                  const HigInsetHairline(indent: 42.0),
                  _buildAlignedFinanceColorOptionRow(
                    rowKeyName: 'pref_finance_color_modeD',
                    mode: ConvergedFinanceColorMode.modeD,
                    label: context.t('settings_diagnostics.s_449799a2'),
                    selected: prefs.financeColorMode ==
                        ConvergedFinanceColorMode.modeD,
                    semantic: semantic,
                    surfaces: surfaces,
                    expandedScale: isExpandedColorScale,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10.0),
            if (isExpandedColorScale)
              Column(
                key: const ValueKey<String>(
                  'finance_color_live_preview_strip',
                ),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildSemanticPreviewBadge(
                    keyName: 'preview_income_badge',
                    label: context.t('settings_diagnostics.s_59ba2f12'),
                    card: semantic.positiveInflow,
                  ),
                  const SizedBox(height: 8.0),
                  _buildSemanticPreviewBadge(
                    keyName: 'preview_expense_badge',
                    label: context.t('settings_diagnostics.s_903eec0c'),
                    card: semantic.negativeOutflow,
                  ),
                ],
              )
            else
              IntrinsicHeight(
                key: const ValueKey<String>(
                  'finance_color_live_preview_strip',
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(
                      child: _buildSemanticPreviewBadge(
                        keyName: 'preview_income_badge',
                        label: context.t('settings_diagnostics.s_59ba2f12'),
                        card: semantic.positiveInflow,
                      ),
                    ),
                    const SizedBox(width: 8.0),
                    Expanded(
                      child: _buildSemanticPreviewBadge(
                        keyName: 'preview_expense_badge',
                        label: context.t('settings_diagnostics.s_903eec0c'),
                        card: semantic.negativeOutflow,
                      ),
                    ),
                  ],
                ),
              ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOfficialBrandThemeSelector({
    required AppPreferencesState prefs,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool stackVertically = expandedScale ||
            (constraints.maxWidth.isFinite && constraints.maxWidth < 310.0);

        Widget buildThemeCard(FortuneBrandTheme option) {
          final ConvergedBrandThemeId converged = option.toConverged();
          final bool selected =
              prefs.customThemePack == null && prefs.brandTheme == converged;
          final FortuneSemanticTheme previewTheme =
              FortuneSemanticTheme.resolve(
            brightness: semantic.brightness,
            financeColorMode: semantic.financeColorMode,
            brandTheme: option,
          );
          final String title = option.labelForLocale(context.languageCode);
          final String desc = option.descriptionForLocale(context.languageCode);

          final Widget swatchOrb = SizedBox(
            width: 28.0,
            height: 28.0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: option.previewHeroGradientStops,
                ),
                border: Border.all(
                  color: option.previewCanvasSwatchLight,
                  width: 2.0,
                ),
              ),
              child: selected
                  ? const Center(
                      child: Icon(
                        Icons.check_rounded,
                        size: 15.0,
                        color: HigColorTokens.cardPrimaryLight,
                      ),
                    )
                  : null,
            ),
          );

          return DecoratedBox(
            decoration: BoxDecoration(
              color: selected
                  ? previewTheme.focusBlue.tintSurface
                  : surfaces.insetSurface,
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(
                color: selected
                    ? previewTheme.focusBlue.foreground
                    : surfaces.cardDivider,
                width: selected ? 1.35 : 1.0,
              ),
            ),
            child: HigCupertinoPressableRow(
              rowKey: ValueKey<String>('pref_brand_theme_${option.storageKey}'),
              minHeight: 54.0,
              selected: selected,
              borderRadius: BorderRadius.circular(14.0),
              semanticsLabel: '$title, $desc',
              onTap: () => widget.cubit.setBrandTheme(converged),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: stackVertically ? 12.0 : 8.0,
                  vertical: 9.0,
                ),
                child: stackVertically
                    ? Row(
                        children: <Widget>[
                          swatchOrb,
                          const SizedBox(width: 10.0),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                BalancedCjkLabel(
                                  title,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected
                                        ? previewTheme.focusBlue.foreground
                                        : surfaces.primaryInk,
                                  ),
                                ),
                                const SizedBox(height: 2.0),
                                BalancedCjkLabel(
                                  desc,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: surfaces.mutedInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          swatchOrb,
                          const SizedBox(height: 6.0),
                          BalancedCjkLabel(
                            title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                              color: selected
                                  ? previewTheme.focusBlue.foreground
                                  : surfaces.primaryInk,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          );
        }

        if (stackVertically) {
          return Column(
            key: const ValueKey<String>('pref_brand_theme_selector'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < FortuneBrandTheme.values.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: 8.0),
                buildThemeCard(FortuneBrandTheme.values[i]),
              ],
            ],
          );
        }

        return IntrinsicHeight(
          key: const ValueKey<String>('pref_brand_theme_selector'),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < FortuneBrandTheme.values.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 8.0),
                Expanded(child: buildThemeCard(FortuneBrandTheme.values[i])),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildAlignedFinanceColorOptionRow({
    required String rowKeyName,
    required ConvergedFinanceColorMode mode,
    required String label,
    required bool selected,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
  }) {
    final FortuneSemanticTheme modeTheme = FortuneSemanticTheme.resolve(
      brightness: semantic.brightness,
      financeColorMode: FinanceColorMode.fromConverged(mode),
      brandTheme: semantic.brandTheme,
      customThemePack: semantic.customThemePack,
    );
    final String inflowSample =
        context.t('settings_diagnostics.color_sample_inflow');
    final String outflowSample =
        context.t('settings_diagnostics.color_sample_outflow');

    Widget buildFixedTabularPill(SemanticColorCard card, String text) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: card.tintSurface,
          borderRadius: BorderRadius.circular(9.0),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 66.0, minHeight: 28.0),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  text,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w700,
                    color: card.foreground,
                    fontFeatures: HigTextStyles.tabularFigureFeatures,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return HigCupertinoPressableRow(
      rowKey: ValueKey<String>(rowKeyName),
      minHeight: 52.0,
      selected: selected,
      semanticsLabel: label,
      onTap: () => widget.cubit.setFinanceColorMode(mode),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
        child: expandedScale
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 20.0,
                        color: selected
                            ? semantic.focusBlue.foreground
                            : surfaces.mutedInk,
                      ),
                      const SizedBox(width: 10.0),
                      Expanded(
                        child: BalancedCjkLabel(
                          label,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected
                                ? semantic.focusBlue.foreground
                                : surfaces.primaryInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8.0),
                  Padding(
                    padding: const EdgeInsets.only(left: 30.0),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: buildFixedTabularPill(
                            modeTheme.positiveInflow,
                            inflowSample,
                          ),
                        ),
                        const SizedBox(width: 8.0),
                        Expanded(
                          child: buildFixedTabularPill(
                            modeTheme.negativeOutflow,
                            outflowSample,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : Row(
                children: <Widget>[
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 20.0,
                    color: selected
                        ? semantic.focusBlue.foreground
                        : surfaces.mutedInk,
                  ),
                  const SizedBox(width: 10.0),
                  Expanded(
                    child: BalancedCjkLabel(
                      label,
                      maxLines: 2,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected
                            ? semantic.focusBlue.foreground
                            : surfaces.primaryInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  buildFixedTabularPill(modeTheme.positiveInflow, inflowSample),
                  const SizedBox(width: 6.0),
                  buildFixedTabularPill(
                    modeTheme.negativeOutflow,
                    outflowSample,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildSemanticPreviewBadge({
    required String keyName,
    required String label,
    required SemanticColorCard card,
  }) {
    return DecoratedBox(
      key: ValueKey<String>(keyName),
      decoration: ShapeDecoration(
        color: card.tintSurface,
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(18.0),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
        child: Center(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.0,
              fontWeight: FontWeight.w700,
              color: card.foreground,
              fontFeatures: HigTextStyles.tabularFigureFeatures,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPrivacyAndAppLockCard({
    required AppPreferencesState prefs,
    required AppLockController? lockCtrl,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required bool expandedScale,
  }) {
    return HigGroupedSectionCard(
      key: const ValueKey<String>('prefs_privacy_and_applock_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BalancedCjkLabel(
                  context.t('settings_diagnostics.s_05b55ec0'),
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                const SizedBox(height: 4.0),
                Text(
                  context.t('settings_diagnostics.s_0919fe63'),
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.secondaryInk,
                  ),
                ),
              ],
            ),
          ),
          const HigInsetHairline(),
          _buildCupertinoPreferenceSwitchRow(
            rowKey: const ValueKey<String>(
              'pref_toggle_default_hide_amounts',
            ),
            icon: Icons.visibility_off_rounded,
            tone: HigBadgeTone.focusBlue,
            title: context.t('settings_diagnostics.s_9e89137d'),
            subtitle: prefs.defaultHideAmounts
                ? context.t('settings_diagnostics.s_6cbb10d8')
                : context.t('settings_diagnostics.s_bc7497c1'),
            value: prefs.defaultHideAmounts,
            onToggle: () => widget.cubit.setDefaultHideAmounts(
              !prefs.defaultHideAmounts,
            ),
            semantic: semantic,
            surfaces: surfaces,
            expandedScale: expandedScale,
          ),
          const HigInsetHairline(),
          _buildCupertinoPreferenceSwitchRow(
            rowKey: const ValueKey<String>(
              'pref_toggle_allow_screen_capture',
            ),
            icon: Icons.screenshot_monitor_rounded,
            tone: HigBadgeTone.successTeal,
            title: context.t('settings_diagnostics.s_168eca44'),
            subtitle: prefs.allowScreenCapture
                ? context.t('settings_diagnostics.s_603bb24f')
                : context.t('settings_diagnostics.s_f8297134'),
            value: prefs.allowScreenCapture,
            activeTrackColor: semantic.pendingAmber.solidFill,
            onToggle: () => widget.cubit.setAllowScreenCapture(
              !prefs.allowScreenCapture,
            ),
            semantic: semantic,
            surfaces: surfaces,
            expandedScale: expandedScale,
          ),
          if (widget.onOpenIncludePolicyModal != null) ...<Widget>[
            const HigInsetHairline(),
            HigCupertinoPressableRow(
              rowKey: const ValueKey<String>(
                'pref_open_include_policy_modal_btn',
              ),
              minHeight: 49.0,
              semanticsLabel: context.t('settings_diagnostics.s_827cc32f'),
              onTap: widget.onOpenIncludePolicyModal,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16.0, 10.0, 14.0, 10.0),
                child: Row(
                  children: <Widget>[
                    const HigSquircleIconBadge(
                      icon: Icons.rule_rounded,
                      tone: HigBadgeTone.orderIndigo,
                    ),
                    const SizedBox(width: 12.0),
                    Expanded(
                      child: BalancedCjkLabel(
                        context.t('settings_diagnostics.s_827cc32f'),
                        style: TextStyle(
                          fontSize: 14.0,
                          fontWeight: FontWeight.w500,
                          color: surfaces.primaryInk,
                        ),
                      ),
                    ),
                    const HigCupertinoChevron(),
                  ],
                ),
              ),
            ),
          ],
          if (lockCtrl != null) ...<Widget>[
            const HigInsetHairline(),
            Padding(
              padding: const EdgeInsets.all(14.0),
              child: BlocBuilder<AppLockController, AppLockViewState>(
                bloc: lockCtrl,
                builder: (BuildContext context, AppLockViewState lockState) {
                  return DecoratedBox(
                    decoration: ShapeDecoration(
                      color: surfaces.insetSurface,
                      shape: ContinuousRectangleBorder(
                        borderRadius: BorderRadius.circular(20.0),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            lockState.enabled
                                ? context.t('settings_diagnostics.s_d7db548a', <String, Object?>{'p0': lockState.knownPinLength ?? 6})
                                : context.t('settings_diagnostics.s_7675213c'),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: surfaces.primaryInk,
                            ),
                          ),
                          if (lockState.errorMessage != null) ...<Widget>[
                            const SizedBox(height: 6.0),
                            Text(
                              lockState.errorMessage!,
                              style: TextStyle(
                                fontSize: 12.0,
                                fontWeight: FontWeight.w600,
                                color: semantic.dangerCrimson.foreground,
                              ),
                            ),
                          ],
                          if (lockState.statusNotice != null) ...<Widget>[
                            const SizedBox(height: 6.0),
                            Text(
                              lockState.statusNotice!,
                              style: TextStyle(
                                fontSize: 12.0,
                                fontWeight: FontWeight.w600,
                                color: semantic.systemSuccessTeal.foreground,
                              ),
                            ),
                          ],
                          const SizedBox(height: 10.0),
                          Wrap(
                            spacing: 8.0,
                            runSpacing: 8.0,
                            children: <Widget>[
                              HigActionChip(
                                key: const ValueKey<String>(
                                  'pref_toggle_applock_editor_btn',
                                ),
                                label: lockState.enabled
                                    ? (_showAppLockPinEditor
                                        ? context.t('settings_diagnostics.s_d09f7ddc')
                                        : context.t('settings_diagnostics.s_fefe955a'))
                                    : (_showAppLockPinEditor
                                        ? context.t('settings_diagnostics.s_d09f7ddc')
                                        : context.t('settings_diagnostics.s_fc30f80a')),
                                selected: _showAppLockPinEditor,
                                onTap: () => setState(() {
                                  _showAppLockPinEditor =
                                      !_showAppLockPinEditor;
                                }),
                              ),
                              if (lockState.enabled)
                                HigActionChip(
                                  key: const ValueKey<String>(
                                    'pref_toggle_biometric_unlock',
                                  ),
                                  label: lockState.biometricEnabled
                                      ? context.t('settings_diagnostics.s_699aa04d')
                                      : context.t('settings_diagnostics.s_1cb0201f'),
                                  selected: lockState.biometricEnabled,
                                  onTap: () =>
                                      lockCtrl.setBiometricUnlockEnabled(
                                    !lockState.biometricEnabled,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10.0),
                          Text(
                            context.t('settings_diagnostics.s_aa52412d'),
                            style: TextStyle(
                              fontSize: 12.0,
                              color: surfaces.secondaryInk,
                            ),
                          ),
                          const SizedBox(height: 6.0),
                          HigSegmentedControl<AppLockGracePeriod>(
                            key: const ValueKey<String>(
                              'pref_grace_segmented_control',
                            ),
                            selectedValue: lockState.gracePeriod,
                            onChanged: lockCtrl.setGracePeriod,
                            items: <HigSegmentItem<AppLockGracePeriod>>[
                              HigSegmentItem<AppLockGracePeriod>(
                                value: AppLockGracePeriod.immediate,
                                itemKey: const ValueKey<String>(
                                  'pref_grace_immediate',
                                ),
                                label: context.t('settings_diagnostics.s_5606a955'),
                              ),
                              HigSegmentItem<AppLockGracePeriod>(
                                value: AppLockGracePeriod.oneMinute,
                                itemKey: const ValueKey<String>('pref_grace_1m'),
                                label: context.t('settings_diagnostics.s_9ac0868a'),
                              ),
                              HigSegmentItem<AppLockGracePeriod>(
                                value: AppLockGracePeriod.fiveMinutes,
                                itemKey: const ValueKey<String>('pref_grace_5m'),
                                label: context.t('settings_diagnostics.s_57a04a03'),
                              ),
                            ],
                          ),
                          if (_showAppLockPinEditor) ...<Widget>[
                            const SizedBox(height: 12.0),
                            if (lockState.enabled) ...<Widget>[
                              _buildPinTextField(
                                fieldKey: 'pref_applock_current_pin_input',
                                controller: _currentPinCtrl,
                                label: context.t('settings_diagnostics.s_0163c9c3'),
                                surfaces: surfaces,
                              ),
                              const SizedBox(height: 8.0),
                            ],
                            _buildPinTextField(
                              fieldKey: 'pref_applock_new_pin_input',
                              controller: _newPinCtrl,
                              label: context.t('settings_diagnostics.s_614664d3'),
                              surfaces: surfaces,
                            ),
                            const SizedBox(height: 8.0),
                            _buildPinTextField(
                              fieldKey: 'pref_applock_confirm_pin_input',
                              controller: _confirmPinCtrl,
                              label: context.t('settings_diagnostics.s_31d2e3a9'),
                              surfaces: surfaces,
                            ),
                            const SizedBox(height: 10.0),
                            Wrap(
                              spacing: 8.0,
                              runSpacing: 8.0,
                              children: <Widget>[
                                HigButton(
                                  key: const ValueKey<String>(
                                    'pref_applock_save_pin_btn',
                                  ),
                                  label: lockState.enabled
                                      ? context.t('settings_diagnostics.s_b2c83b1d')
                                      : context.t('settings_diagnostics.s_c97917b4'),
                                  onPressed: () async {
                                    final bool ok =
                                        await lockCtrl.configurePinFromSettings(
                                      currentPin: _currentPinCtrl.text,
                                      newPin: _newPinCtrl.text,
                                      confirmPin: _confirmPinCtrl.text,
                                    );
                                    if (ok && mounted) {
                                      setState(() {
                                        _currentPinCtrl.clear();
                                        _newPinCtrl.clear();
                                        _confirmPinCtrl.clear();
                                        _showAppLockPinEditor = false;
                                      });
                                    }
                                  },
                                ),
                                if (lockState.enabled)
                                  HigActionChip(
                                    key: const ValueKey<String>(
                                      'pref_applock_disable_btn',
                                    ),
                                    label: context.t('settings_diagnostics.s_b4d03de0'),
                                    semanticCard: semantic.dangerCrimson,
                                    onTap: () async {
                                      final bool ok = await lockCtrl
                                          .disableAppLockFromSettings(
                                        currentPin: _currentPinCtrl.text,
                                      );
                                      if (ok && mounted) {
                                        setState(() {
                                          _currentPinCtrl.clear();
                                          _newPinCtrl.clear();
                                          _confirmPinCtrl.clear();
                                          _showAppLockPinEditor = false;
                                        });
                                      }
                                    },
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPinTextField({
    required String fieldKey,
    required TextEditingController controller,
    required String label,
    required FortuneSurfacePalette surfaces,
  }) {
    return HigCupertinoTextFieldRow(
      textFieldKey: ValueKey<String>(fieldKey),
      controller: controller,
      label: label,
      hintText: context.t('settings_diagnostics.s_4d84d38b'),
      obscureText: true,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: TextInputType.number,
      wrapInGroupedCard: true,
    );
  }

  Widget _buildDualCardLayoutResetCard({
    required AppPreferencesState prefs,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    return HigGroupedSectionCard(
      key: const ValueKey<String>('prefs_dual_layout_reset_card'),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              context.t('settings_diagnostics.s_16b28f7a'),
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 6.0),
            Text(
              context.t('settings_diagnostics.s_39e4b749'),
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 12.0),
            Wrap(
              spacing: 10.0,
              runSpacing: 10.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('reset_dashboard_7_cards_btn'),
                  label: context.t('settings_diagnostics.s_cfd8595b'),
                  semanticCard: semantic.focusBlue,
                  onTap: () => widget.cubit.resetDashboard7CardLayout(),
                ),
                HigActionChip(
                  key: const ValueKey<String>('reset_stats_9_cards_btn'),
                  label: context.t('settings_diagnostics.s_ff80f26a'),
                  semanticCard: semantic.orderIndigo,
                  onTap: () => widget.cubit.resetStats9CardLayout(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOhosDiagnosticsAndCreditsCard({
    required AppPreferencesState prefs,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    return HigGroupedSectionCard(
      key: const ValueKey<String>('prefs_ohos_diagnostics_credits_card'),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              context.t('settings_diagnostics.s_67e83bcc'),
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 10.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('manual_ohos_widget_wipe_btn'),
                  label: context.t('settings_diagnostics.s_b0a14f67'),
                  onTap: () => widget.cubit.purgeOhosDesktopWidgetsManually(),
                ),

              ],
            ),
            const SizedBox(height: 14.0),
            DecoratedBox(
              key: const ValueKey<String>('open_source_credits_card'),
              decoration: ShapeDecoration(
                color: surfaces.insetSurface,
                shape: ContinuousRectangleBorder(
                  borderRadius: BorderRadius.circular(20.0),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      context.t('settings_diagnostics.s_2a9987f8'),
                      style: TextStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w700,
                        color: surfaces.primaryInk,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      context.t('settings_diagnostics.s_c48faab4', <String, Object?>{'p0': AppReleaseVersion.display, 'p1': AppReleaseVersion.displayForLocale(context.languageCode)}),
                      key: const ValueKey<String>(
                        'about_app_release_version_text',
                      ),
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color: surfaces.secondaryInk,
                      ),
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      context.t('settings_diagnostics.s_b9aacf20'),
                      style: TextStyle(
                        fontSize: 12.0,
                        color: surfaces.secondaryInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

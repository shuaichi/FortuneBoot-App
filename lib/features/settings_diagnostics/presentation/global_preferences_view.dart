import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';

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
                  _buildIdentityShortcutCard(
                    scopeState: scopeState,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                  const SizedBox(height: 14.0),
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
      semanticsLabel: '$title：${value ? "已开启" : "已关闭"}',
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

  Widget _buildIdentityShortcutCard({
    required ActiveScopeState scopeState,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    final UserDto? user = scopeState.currentUser?.userInfo;
    final String displayUsername = user?.username.isNotEmpty == true
        ? user!.username
        : (scopeState.username.isEmpty ? '已登录用户' : scopeState.username);
    final String displayNickname =
        user?.nickname.isNotEmpty == true ? user!.nickname : displayUsername;
    final String roleLabel = user?.roleName.isNotEmpty == true
        ? user!.roleName
        : (scopeState.roleKey.isEmpty ? '普通成员' : scopeState.roleKey);
    final String avatarInitial = displayNickname.characters.isEmpty
        ? '好'
        : displayNickname.characters.first.toUpperCase();

    return HigGroupedSectionCard(
      key: const ValueKey<String>('prefs_identity_shortcut_card'),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 12.0,
              runSpacing: 10.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Container(
                  width: 48.0,
                  height: 48.0,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: semantic.focusBlue.tintSurface,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    avatarInitial,
                    style: TextStyle(
                      fontSize: 18.0,
                      fontWeight: FontWeight.w700,
                      color: semantic.focusBlue.foreground,
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      BalancedCjkLabel(
                        '$displayNickname (@$displayUsername)',
                        style: textStyles.cardTitle(color: surfaces.primaryInk),
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        '角色：$roleLabel · 本位币：${scopeState.snapshot.baseCurrency} · 时区：${scopeState.snapshot.serverTimezone}',
                        style: TextStyle(
                          fontSize: 12.0,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                if (widget.onOpenUserProfile != null)
                  HigActionChip(
                    key: const ValueKey<String>(
                      'prefs_open_user_profile_view_btn',
                    ),
                    label: '个人资料与账号安全',
                    semanticCard: semantic.focusBlue,
                    onTap: widget.onOpenUserProfile,
                  ),
                if (widget.onOpenPasswordChangeModal != null)
                  HigActionChip(
                    key: const ValueKey<String>('prefs_open_pwd_change_btn'),
                    label: '修改登录密码',
                    onTap: widget.onOpenPasswordChangeModal,
                  ),
                if (widget.onSafeLogout != null)
                  HigActionChip(
                    key: const ValueKey<String>('prefs_safe_logout_btn'),
                    label: '安全退出登录',
                    semanticCard: semantic.dangerCrimson,
                    onTap: widget.onSafeLogout,
                  ),
              ],
            ),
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
                  '账期起始日与复制记账偏好',
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                const SizedBox(height: 4.0),
                Text(
                  '切换后总览与统计报表同步按新账期统计',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: surfaces.secondaryInk,
                  ),
                ),
                const SizedBox(height: 10.0),
                FbPickerSummaryRow(
                  key: const ValueKey<String>('month_start_day_picker_trigger'),
                  leadingIcon: Icons.calendar_month_rounded,
                  label: '每月账期起始日',
                  summaryText: '每月 ${prefs.monthStartDay} 日',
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
                        prefs.shortMonthAnchorNoticeZh,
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
            title: '复制流水时采用当前时间',
            subtitle: prefs.copyUsesCurrentTime
                ? '已开启：复制同款默认填入此刻时间'
                : '已关闭：复制同款保留原历史交易时间',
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
                      '选择每月账期起始日',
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
                    semanticsLabel: '关闭账期起始日选择',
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
                                    label: '$day日',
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
              '外观主题、语言、单手持握与收支配色',
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 10.0),
            Text(
              '外观模式',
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
                    label: mode.labelZh,
                  ),
              ],
            ),
            const SizedBox(height: 12.0),
            Text(
              '界面语言',
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 6.0),
            HigSegmentedControl<AppLocalePreference>(
              key: const ValueKey<String>('pref_locale_segmented_control'),
              selectedValue: prefs.localePreference,
              onChanged: widget.cubit.setLocalePreference,
              items: <HigSegmentItem<AppLocalePreference>>[
                for (final AppLocalePreference loc in AppLocalePreference.values)
                  HigSegmentItem<AppLocalePreference>(
                    value: loc,
                    itemKey: ValueKey<String>('pref_locale_${loc.storageCode}'),
                    label: loc.labelZh,
                  ),
              ],
            ),
            const SizedBox(height: 12.0),
            Text(
              '手机单手持握习惯（记账主按钮位置）',
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 6.0),
            HigSegmentedControl<bool>(
              key: const ValueKey<String>('pref_handedness_segmented_control'),
              selectedValue: prefs.leftHandedMode,
              onChanged: widget.cubit.setLeftHandedMode,
              items: const <HigSegmentItem<bool>>[
                HigSegmentItem<bool>(
                  value: false,
                  itemKey: ValueKey<String>('pref_handedness_right'),
                  label: '右手默认（靠右）',
                ),
                HigSegmentItem<bool>(
                  value: true,
                  itemKey: ValueKey<String>('pref_handedness_left'),
                  label: '左手持握（靠左）',
                ),
              ],
            ),
            const SizedBox(height: 12.0),
            Text(
              '收支配色方案（包含色觉友好高对比配色）',
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 6.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('pref_finance_color_modeA'),
                  label: '红收绿支（默认）',
                  selected:
                      prefs.financeColorMode == ConvergedFinanceColorMode.modeA,
                  onTap: () => widget.cubit.setFinanceColorMode(
                    ConvergedFinanceColorMode.modeA,
                  ),
                ),
                HigActionChip(
                  key: const ValueKey<String>('pref_finance_color_modeB'),
                  label: '绿收红支（国际惯例）',
                  selected:
                      prefs.financeColorMode == ConvergedFinanceColorMode.modeB,
                  onTap: () => widget.cubit.setFinanceColorMode(
                    ConvergedFinanceColorMode.modeB,
                  ),
                ),
                HigActionChip(
                  key: const ValueKey<String>('pref_finance_color_modeC'),
                  label: '琥珀收·蓝支（色觉友好）',
                  selected:
                      prefs.financeColorMode == ConvergedFinanceColorMode.modeC,
                  onTap: () => widget.cubit.setFinanceColorMode(
                    ConvergedFinanceColorMode.modeC,
                  ),
                ),
                HigActionChip(
                  key: const ValueKey<String>('pref_finance_color_modeD'),
                  label: '蓝收·绯红支（高对比）',
                  selected:
                      prefs.financeColorMode == ConvergedFinanceColorMode.modeD,
                  onTap: () => widget.cubit.setFinanceColorMode(
                    ConvergedFinanceColorMode.modeD,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10.0),
            Wrap(
              key: const ValueKey<String>('finance_color_live_preview_strip'),
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                _buildSemanticPreviewBadge(
                  keyName: 'preview_income_badge',
                  label: '收入示例 +¥1,280.00',
                  card: semantic.positiveInflow,
                ),
                _buildSemanticPreviewBadge(
                  keyName: 'preview_expense_badge',
                  label: '支出示例 -¥360.00',
                  card: semantic.negativeOutflow,
                ),
              ],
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
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.0,
            fontWeight: FontWeight.w700,
            color: card.foreground,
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
                  '金额隐私、屏幕保护与本机应用锁',
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                const SizedBox(height: 4.0),
                Text(
                  '应用锁密码仅保存在当前设备，修改登录密码或切换账号不会影响本机解锁设置。',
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
            title: '启动时默认隐藏金额',
            subtitle: prefs.defaultHideAmounts
                ? '已开启：冷启动自动开启防窥星号遮蔽'
                : '已关闭：启动时默认显示真实金额',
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
            title: '允许截屏与录屏',
            subtitle: prefs.allowScreenCapture
                ? '已开启：允许系统截屏与多任务预览'
                : '已关闭：限制截屏并启用后台高斯模糊保护',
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
              semanticsLabel: '查看统计口径说明',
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
                        '查看统计口径说明',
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
                                ? '本机应用锁：已开启（${lockState.knownPinLength ?? 6} 位数字密码）'
                                : '本机应用锁：未开启（支持 6~12 位数字密码）',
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
                                        ? '收起密码设置'
                                        : '修改或关闭应用锁')
                                    : (_showAppLockPinEditor
                                        ? '收起密码设置'
                                        : '开启本机应用锁'),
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
                                      ? '生物识别辅助解锁：已启用'
                                      : '生物识别辅助解锁：已关闭',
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
                            '切入后台自动锁定时间',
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
                            items: const <HigSegmentItem<AppLockGracePeriod>>[
                              HigSegmentItem<AppLockGracePeriod>(
                                value: AppLockGracePeriod.immediate,
                                itemKey: ValueKey<String>(
                                  'pref_grace_immediate',
                                ),
                                label: '立即锁定',
                              ),
                              HigSegmentItem<AppLockGracePeriod>(
                                value: AppLockGracePeriod.oneMinute,
                                itemKey: ValueKey<String>('pref_grace_1m'),
                                label: '1 分钟后',
                              ),
                              HigSegmentItem<AppLockGracePeriod>(
                                value: AppLockGracePeriod.fiveMinutes,
                                itemKey: ValueKey<String>('pref_grace_5m'),
                                label: '5 分钟后',
                              ),
                            ],
                          ),
                          if (_showAppLockPinEditor) ...<Widget>[
                            const SizedBox(height: 12.0),
                            if (lockState.enabled) ...<Widget>[
                              _buildPinTextField(
                                fieldKey: 'pref_applock_current_pin_input',
                                controller: _currentPinCtrl,
                                label: '当前 PIN 码（6~12 位数字）',
                                surfaces: surfaces,
                              ),
                              const SizedBox(height: 8.0),
                            ],
                            _buildPinTextField(
                              fieldKey: 'pref_applock_new_pin_input',
                              controller: _newPinCtrl,
                              label: '新 PIN 码（6~12 位纯数字）',
                              surfaces: surfaces,
                            ),
                            const SizedBox(height: 8.0),
                            _buildPinTextField(
                              fieldKey: 'pref_applock_confirm_pin_input',
                              controller: _confirmPinCtrl,
                              label: '确认新 PIN 码',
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
                                      ? '确认更新 PIN 码'
                                      : '确认启用应用锁',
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
                                    label: '验证当前 PIN 并关闭应用锁',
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
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: HigTouchTargets.minInteractiveDimension,
      ),
      child: TextField(
        key: ValueKey<String>(fieldKey),
        controller: controller,
        obscureText: true,
        keyboardType: TextInputType.number,
        style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(fontSize: 12.5, color: surfaces.secondaryInk),
          filled: true,
          fillColor: surfaces.cardPrimary,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12.0,
            vertical: 12.0,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide(color: surfaces.primaryInk),
          ),
        ),
      ),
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
              '看板自定义卡片布局一键恢复默认',
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 6.0),
            Text(
              '可分别将「总览」与「洞察」页面的卡片排列顺序恢复为初始默认状态。',
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 12.0),
            Wrap(
              spacing: 10.0,
              runSpacing: 10.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('reset_dashboard_7_cards_btn'),
                  label: '恢复总览默认布局',
                  semanticCard: semantic.focusBlue,
                  onTap: () => widget.cubit.resetDashboard7CardLayout(),
                ),
                HigActionChip(
                  key: const ValueKey<String>('reset_stats_9_cards_btn'),
                  label: '恢复洞察默认布局',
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
              '桌面小组件清理、本机诊断与关于好记',
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 10.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('manual_ohos_widget_wipe_btn'),
                  label: '清空桌面小组件缓存',
                  onTap: () => widget.cubit.purgeOhosDesktopWidgetsManually(),
                ),
                if (widget.onOpenDiagnosticsAuditCenter != null)
                  HigActionChip(
                    key: const ValueKey<String>(
                      'open_diagnostics_audit_from_prefs_btn',
                    ),
                    label: '审计日志与本机诊断记录',
                    semanticCard: semantic.systemSuccessTeal,
                    onTap: widget.onOpenDiagnosticsAuditCenter,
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
                      '好记（FortuneBoot）v3.0 开源自托管记账客户端',
                      style: TextStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w700,
                        color: surfaces.primaryInk,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      '当前发布版本：${AppReleaseVersion.display}',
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
                      '专注个人与家庭隐私安全的自托管多账本记账工具 · 感谢开源社区项目支持。',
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

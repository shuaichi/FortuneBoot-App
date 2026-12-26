import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';

/// View 6.4 全局偏好设置、隐私安全中心、四档 58 色觉语义切换与 7 卡/9 卡双看板重置工作台
/// （严格对齐《卷 B-02 §6.3 View 6.4》与门禁 `G-M5-04 / G-M5-05`）。
///
/// 【工程约束 / 防误报】
/// 1. 严守五层单向依赖铁律：`lib/features/settings_diagnostics/` 不含任何跨 `L2` 横向 `import`；
///    重置总览 7 卡布局、重置洞察 9 卡布局及同步 `1..31` 月账期起始日一律通过 `L3` `AppPreferencesCubit`
///    持有的 `CardLayoutPreferencesResetPort` 与 `MonthStartDaySyncPort` 抽象端口完成；
/// 2. 选择 `29 / 30 / 31` 作为月账期起始日时，原位显式高亮展示短月自动锚定月末契约提示；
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

    return BlocBuilder<ActiveScopeCubit, ActiveScopeState>(
      builder: (BuildContext context, ActiveScopeState scopeState) {
        return BlocBuilder<AppPreferencesCubit, AppPreferencesState>(
          bloc: widget.cubit,
          builder: (BuildContext context, AppPreferencesState prefs) {
            return SingleChildScrollView(
              key: const ValueKey<String>('view_6_4_global_preferences_scroll'),
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // 0. 操作反馈状态横幅（58 色安全提示）
                  if (prefs.statusBannerMessage != null &&
                      prefs.statusBannerMessage!.trim().isNotEmpty) ...<Widget>[
                    DecoratedBox(
                      key: const ValueKey<String>('global_prefs_status_banner'),
                      decoration: BoxDecoration(
                        color: semantic.systemSuccessTeal.tintSurface,
                        borderRadius: BorderRadius.circular(12.0),
                        border: Border.all(
                          color: semantic.systemSuccessTeal.foreground,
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

                  // 1. 顶部账号身份概览与 View 1.4 个人资料直通卡
                  _buildIdentityShortcutCard(
                    scopeState: scopeState,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                  const SizedBox(height: 14.0),

                  // 2. 账期起始日（1..31 完整选择器 + 29/30/31 短月锚定说明）与复制时间偏好
                  _buildBillingAndMonthStartDayCard(
                    prefs: prefs,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                  const SizedBox(height: 14.0),

                  // 3. 外观主题、多语言与四档 58 色 WCAG AA 财务语义色实时切换卡
                  _buildThemeLocaleAndFinanceColorCard(
                    prefs: prefs,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                  const SizedBox(height: 14.0),

                  // 4. 隐私与安全中心（金额掩码、防截屏防窥盾、6~12 位设备级应用锁 PIN / 生物识别 / 宽限期）
                  _buildPrivacyAndAppLockCard(
                    prefs: prefs,
                    lockCtrl: lockCtrl,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                  const SizedBox(height: 14.0),

                  // 5. 总览 7 卡与统计洞察 9 卡独立一键重置中心
                  _buildDualCardLayoutResetCard(
                    prefs: prefs,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                  const SizedBox(height: 14.0),

                  // 6. 鸿蒙桌面卡片图 7F 脱敏治理、500 条脱敏日志导出入口与开源致谢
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

    return DecoratedBox(
      key: const ValueKey<String>('prefs_identity_shortcut_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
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
                    border: Border.all(color: semantic.focusBlue.foreground),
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
                        '角色：$roleLabel · 账本本位币：${scopeState.snapshot.baseCurrency} · 服务端时区：${scopeState.snapshot.serverTimezone}',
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
    required AppPreferencesState prefs,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('prefs_billing_month_start_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              '自定义账期起始日（1~31 日）与复制记账策略',
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 6.0),
            Text(
              '当前账期起始日：每月 ${prefs.monthStartDay} 日（实时联动总览 7 卡与统计洞察 9 卡账期窗口）',
              style: TextStyle(fontSize: 12.5, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 10.0),
            Wrap(
              key: const ValueKey<String>('month_start_day_31_grid'),
              spacing: 6.0,
              runSpacing: 6.0,
              children: <Widget>[
                for (int day = 1; day <= 31; day++)
                  HigActionChip(
                    key: ValueKey<String>('month_start_day_chip_$day'),
                    label: '$day日',
                    selected: prefs.monthStartDay == day,
                    onTap: () => widget.cubit.setMonthStartDay(day),
                  ),
              ],
            ),
            if (prefs.requiresShortMonthAnchorNotice) ...<Widget>[
              const SizedBox(height: 10.0),
              DecoratedBox(
                key: const ValueKey<String>(
                  'month_start_day_short_month_notice',
                ),
                decoration: BoxDecoration(
                  color: semantic.pendingAmber.tintSurface,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: semantic.pendingAmber.foreground),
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
            const SizedBox(height: 14.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>(
                    'pref_toggle_copy_uses_current_time',
                  ),
                  label: prefs.copyUsesCurrentTime
                      ? '复制流水时间：采用当前时间 (已开启)'
                      : '复制流水时间：保留原历史交易时间',
                  selected: prefs.copyUsesCurrentTime,
                  onTap: () => widget.cubit.setCopyUsesCurrentTime(
                    !prefs.copyUsesCurrentTime,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeLocaleAndFinanceColorCard({
    required AppPreferencesState prefs,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('prefs_theme_locale_color_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              '外观主题、界面语言与 58 色四档色觉财务语义色',
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 10.0),
            Text(
              '外观模式（支持 OLED 纯黑零眩光暗色）',
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 6.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                for (final AppThemePreferenceMode mode
                    in AppThemePreferenceMode.values)
                  HigActionChip(
                    key: ValueKey<String>('pref_theme_${mode.storageCode}'),
                    label: mode.labelZh,
                    selected: prefs.themeMode == mode,
                    onTap: () => widget.cubit.setThemeMode(mode),
                  ),
              ],
            ),
            const SizedBox(height: 12.0),
            Text(
              '界面语言偏好',
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 6.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                for (final AppLocalePreference loc in AppLocalePreference.values)
                  HigActionChip(
                    key: ValueKey<String>('pref_locale_${loc.storageCode}'),
                    label: loc.labelZh,
                    selected: prefs.localePreference == loc,
                    onTap: () => widget.cubit.setLocalePreference(loc),
                  ),
              ],
            ),
            const SizedBox(height: 12.0),
            Text(
              'WCAG AA 58 色四档财务收支语义色（点击即刻全局生效）',
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 6.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('pref_finance_color_modeA'),
                  label: 'Mode A 红收绿支 (东亚默认)',
                  selected:
                      prefs.financeColorMode == ConvergedFinanceColorMode.modeA,
                  onTap: () => widget.cubit.setFinanceColorMode(
                    ConvergedFinanceColorMode.modeA,
                  ),
                ),
                HigActionChip(
                  key: const ValueKey<String>('pref_finance_color_modeB'),
                  label: 'Mode B 绿收红支 (国际通用)',
                  selected:
                      prefs.financeColorMode == ConvergedFinanceColorMode.modeB,
                  onTap: () => widget.cubit.setFinanceColorMode(
                    ConvergedFinanceColorMode.modeB,
                  ),
                ),
                HigActionChip(
                  key: const ValueKey<String>('pref_finance_color_modeC'),
                  label: 'Mode C 琥珀收·蓝支 (色觉无障碍)',
                  selected:
                      prefs.financeColorMode == ConvergedFinanceColorMode.modeC,
                  onTap: () => widget.cubit.setFinanceColorMode(
                    ConvergedFinanceColorMode.modeC,
                  ),
                ),
                HigActionChip(
                  key: const ValueKey<String>('pref_finance_color_modeD'),
                  label: 'Mode D 蓝收·绯红支 (色觉高对比)',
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
                  label: '收入流入语义色 +¥1,280.00',
                  card: semantic.positiveInflow,
                ),
                _buildSemanticPreviewBadge(
                  keyName: 'preview_expense_badge',
                  label: '支出流出语义色 -¥360.00',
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
      decoration: BoxDecoration(
        color: card.tintSurface,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: card.foreground),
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
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('prefs_privacy_and_applock_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              '隐私掩码、系统防截屏与设备级应用锁中心',
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 6.0),
            Text(
              '服务端默认显隐策略 (sys.account.display)：${prefs.serverDisplayConfigRaw} · '
              '应用锁 PIN 属本机硬件安全属性，改密与注销账号均不会误删设备锁。',
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 10.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>(
                    'pref_toggle_default_hide_amounts',
                  ),
                  label: prefs.defaultHideAmounts
                      ? '默认隐藏全部金额与图表比例 (已开启)'
                      : '默认显示明文金额 (点击开启全介质掩码)',
                  selected: prefs.defaultHideAmounts,
                  onTap: () => widget.cubit.setDefaultHideAmounts(
                    !prefs.defaultHideAmounts,
                  ),
                ),
                HigActionChip(
                  key: const ValueKey<String>(
                    'pref_toggle_allow_screen_capture',
                  ),
                  label: prefs.allowScreenCapture
                      ? '允许系统截屏/录屏 (已放行)'
                      : '禁止截屏/录屏 + 后台高斯防窥盾 (保护中)',
                  selected: !prefs.allowScreenCapture,
                  semanticCard: prefs.allowScreenCapture
                      ? semantic.pendingAmber
                      : semantic.systemSuccessTeal,
                  onTap: () => widget.cubit.setAllowScreenCapture(
                    !prefs.allowScreenCapture,
                  ),
                ),
                if (widget.onOpenIncludePolicyModal != null)
                  HigActionChip(
                    key: const ValueKey<String>(
                      'pref_open_include_policy_modal_btn',
                    ),
                    label: '查看服务端统计口径 (#16)',
                    onTap: widget.onOpenIncludePolicyModal,
                  ),
              ],
            ),
            if (lockCtrl != null) ...<Widget>[
              const SizedBox(height: 14.0),
              BlocBuilder<AppLockController, AppLockViewState>(
                bloc: lockCtrl,
                builder: (BuildContext context, AppLockViewState lockState) {
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      color: surfaces.insetSurface,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(color: surfaces.cardDivider),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            lockState.enabled
                                ? '设备级应用锁状态：已启用 (${lockState.knownPinLength ?? 6} 位数字 PIN)'
                                : '设备级应用锁状态：未启用（支持 6~12 位可变长数字 PIN）',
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
                                        ? '收起 PIN 修改面板'
                                        : '修改或关闭 PIN 应用锁')
                                    : (_showAppLockPinEditor
                                        ? '收起 PIN 设置面板'
                                        : '启用 6~12 位 PIN 应用锁'),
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
                                  onTap: () => lockCtrl.setBiometricUnlockEnabled(
                                    !lockState.biometricEnabled,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10.0),
                          Text(
                            '切入后台重锁宽限期（单调时钟免疫墙钟回拨）',
                            style: TextStyle(
                              fontSize: 12.0,
                              color: surfaces.secondaryInk,
                            ),
                          ),
                          const SizedBox(height: 6.0),
                          Wrap(
                            spacing: 8.0,
                            runSpacing: 8.0,
                            children: <Widget>[
                              HigActionChip(
                                key: const ValueKey<String>(
                                  'pref_grace_immediate',
                                ),
                                label: '立即锁定 (0m)',
                                selected: lockState.gracePeriod ==
                                    AppLockGracePeriod.immediate,
                                onTap: () => lockCtrl.setGracePeriod(
                                  AppLockGracePeriod.immediate,
                                ),
                              ),
                              HigActionChip(
                                key: const ValueKey<String>('pref_grace_1m'),
                                label: '1 分钟宽限 (1m)',
                                selected: lockState.gracePeriod ==
                                    AppLockGracePeriod.oneMinute,
                                onTap: () => lockCtrl.setGracePeriod(
                                  AppLockGracePeriod.oneMinute,
                                ),
                              ),
                              HigActionChip(
                                key: const ValueKey<String>('pref_grace_5m'),
                                label: '5 分钟宽限 (5m)',
                                selected: lockState.gracePeriod ==
                                    AppLockGracePeriod.fiveMinutes,
                                onTap: () => lockCtrl.setGracePeriod(
                                  AppLockGracePeriod.fiveMinutes,
                                ),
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
            ],
          ],
        ),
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
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.0),
            borderSide: BorderSide(color: surfaces.cardDivider),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.0),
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
    return DecoratedBox(
      key: const ValueKey<String>('prefs_dual_layout_reset_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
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
              '独立恢复总览主舞台 7 卡布局（极速记账卡默认归入隐藏托盘）与统计洞察主舞台 9 卡布局（更多深度报表恒定置底）。',
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 12.0),
            Wrap(
              spacing: 10.0,
              runSpacing: 10.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('reset_dashboard_7_cards_btn'),
                  label: '重置总览 7 卡默认布局',
                  semanticCard: semantic.focusBlue,
                  onTap: () => widget.cubit.resetDashboard7CardLayout(),
                ),
                HigActionChip(
                  key: const ValueKey<String>('reset_stats_9_cards_btn'),
                  label: '重置统计洞察 9 卡默认布局',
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
    return DecoratedBox(
      key: const ValueKey<String>('prefs_ohos_diagnostics_credits_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              '跨进程卡片安全治理、本机脱敏诊断与开源致谢',
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 10.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('manual_ohos_widget_wipe_btn'),
                  label: '刷空鸿蒙桌面卡片缓存 (图 7F)',
                  onTap: () => widget.cubit.purgeOhosDesktopWidgetsManually(),
                ),
                if (widget.onOpenDiagnosticsAuditCenter != null)
                  HigActionChip(
                    key: const ValueKey<String>(
                      'open_diagnostics_audit_from_prefs_btn',
                    ),
                    label: '审计日志与 500 条脱敏诊断包导出 (View 6.3)',
                    semanticCard: semantic.systemSuccessTeal,
                    onTap: widget.onOpenDiagnosticsAuditCenter,
                  ),
              ],
            ),
            const SizedBox(height: 14.0),
            DecoratedBox(
              key: const ValueKey<String>('open_source_credits_card'),
              decoration: BoxDecoration(
                color: surfaces.insetSurface,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: surfaces.cardDivider),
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
                      '五层单向洁净架构 · TOFU SHA-256 证书钉扎 · 58 色 WCAG AA 四档色觉语义系统 · '
                      'HarmonyOS NEXT EL2 RdbStore 三表隔离 · 开源许可与致谢：Flutter / Bloc / Decimal / PointyCastle / Dio。',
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

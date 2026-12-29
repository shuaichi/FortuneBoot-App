import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// `L1` 应用锁顶层全屏毛玻璃覆层（`HigAppLockOverlay` · 对齐《卷 B-02 §3.4》与《卷 C-01 §4.4 图 3》）。
///
/// 承载三大解锁与恢复通道：
/// 1. `6~12` 位可变长数字 PIN 解锁（支持迁移态未知位数静默核验，零前缀失败惩罚，全部 12+1 键 `>= 48x48pt`）；
/// 2. 旧版 `method == pattern` 一次性纯离线 `3x3` 九宫格核验并原地强制升级为 `6~12` 位数字 PIN（全程 0 网络请求）；
/// 3. `CorruptedLockRecoveryRequired` 或主动「忘记 PIN / 忘记手势」只读锁定 `serverOrigin + username` 联机 RSA `/login` 恢复。
///
/// 【工程约束 / 防误报】因本覆层挂载于 `MaterialApp.router(builder:)` 顶层安全栈（位于业务 `Navigator` 之上），
/// 锁定态内部自带独立 `Overlay` 宿主，确保联机恢复密码/验证码 `TextField` 的 `EditableText` 选区浮层在全平台零异常工作。
class HigAppLockOverlay extends StatelessWidget {
  const HigAppLockOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<AppLockController, AppLockViewState, bool>(
      selector: (AppLockViewState state) => state.isLocked,
      builder: (BuildContext context, bool isLocked) {
        if (!isLocked) {
          return const SizedBox.shrink();
        }
        return const _LockedOverlayHost();
      },
    );
  }
}

class _LockedOverlayHost extends StatefulWidget {
  const _LockedOverlayHost();

  @override
  State<_LockedOverlayHost> createState() => _LockedOverlayHostState();
}

class _LockedOverlayHostState extends State<_LockedOverlayHost> {
  late final FocusScopeNode _lockFocusScopeNode;
  late final FocusNode _lockSentinelFocusNode;
  late final OverlayEntry _overlayEntry;

  @override
  void initState() {
    super.initState();
    // 【P1-SEC-01】底层业务树已被 ExcludeFocus(excluding: true) 禁用焦点请求（其 enclosingScope.canRequestFocus == false，
    // 直接调用 primaryFocus.unfocus() 会因 scope 不可聚焦而空转）；通过锁盾独立 FocusScope + 哨兵 FocusNode 主动接管 primaryFocus，
    // 同一帧强制剥夺底层 EditableText 的 primaryFocus 并关闭系统软键盘/物理键盘输入通道。
    _lockFocusScopeNode = FocusScopeNode(debugLabel: 'HigAppLockFocusScope');
    _lockSentinelFocusNode = FocusNode(debugLabel: 'HigAppLockFocusSentinel');
    _overlayEntry = OverlayEntry(
      builder: (BuildContext _) => _LockedOverlayContent(
        sentinelFocusNode: _lockSentinelFocusNode,
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final AppLockViewState s = context.read<AppLockController>().state;
      if (s.isLocked && s.overlayMode != AppLockOverlayMode.onlineRecovery) {
        _lockSentinelFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _overlayEntry
      ..remove()
      ..dispose();
    _lockSentinelFocusNode.dispose();
    _lockFocusScopeNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FocusScope(
      node: _lockFocusScopeNode,
      child: Focus(
        focusNode: _lockSentinelFocusNode,
        autofocus: true,
        child: Overlay(
          initialEntries: <OverlayEntry>[_overlayEntry],
        ),
      ),
    );
  }
}

class _LockedOverlayContent extends StatefulWidget {
  const _LockedOverlayContent({
    required this.sentinelFocusNode,
  });

  final FocusNode sentinelFocusNode;

  @override
  State<_LockedOverlayContent> createState() => _LockedOverlayContentState();
}

class _LockedOverlayContentState extends State<_LockedOverlayContent> {
  late final TextEditingController _passwordCtrl;
  late final TextEditingController _captchaCtrl;

  @override
  void initState() {
    super.initState();
    _passwordCtrl = TextEditingController();
    _captchaCtrl = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final AppLockController ctrl = context.read<AppLockController>();
      if (ctrl.state.isLocked &&
          ctrl.state.overlayMode != AppLockOverlayMode.onlineRecovery) {
        widget.sentinelFocusNode.requestFocus();
      }
      if (!ctrl.state.hasLockedOnlineSession) {
        ctrl.hydrateSessionAnchorFromVaultIfNeeded(forceReloadFromVault: true);
      }
    });
  }

  @override
  void dispose() {
    _passwordCtrl.clear();
    _captchaCtrl.clear();
    _passwordCtrl.dispose();
    _captchaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AppLockController, AppLockViewState>(
      listenWhen: (AppLockViewState prev, AppLockViewState curr) =>
          prev.isLocked != curr.isLocked ||
          prev.overlayMode != curr.overlayMode ||
          prev.onlineRecoveryStage != curr.onlineRecoveryStage,
      listener: (BuildContext context, AppLockViewState state) {
        if (state.isLocked &&
            state.overlayMode != AppLockOverlayMode.onlineRecovery) {
          widget.sentinelFocusNode.requestFocus();
        }
        if (!state.isLocked ||
            state.onlineRecoveryStage ==
                OnlineRecoveryStage.setNewPinAfterOnlineAuth) {
          if (state.isLocked) {
            widget.sentinelFocusNode.requestFocus();
          } else {
            FocusManager.instance.primaryFocus?.unfocus();
          }
          _passwordCtrl.clear();
          _captchaCtrl.clear();
        }
        if (state.isLocked &&
            state.overlayMode == AppLockOverlayMode.onlineRecovery &&
            !state.hasLockedOnlineSession) {
          context
              .read<AppLockController>()
              .hydrateSessionAnchorFromVaultIfNeeded(
                forceReloadFromVault: true,
              );
        }
      },
      builder: (BuildContext context, AppLockViewState state) {
        if (!state.isLocked) {
          return const SizedBox.shrink();
        }

        final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
        final FortuneSurfacePalette surfaces = semantic.surfaces;
        final AppLockController controller = context.read<AppLockController>();

        return Semantics(
          key: const ValueKey<String>('hig_app_lock_overlay_root'),
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          label: context.t('app.s_a6fda7a8'),
          child: HigFrostedSecurityBackdrop(
            backdropFilterKey:
                const ValueKey<String>('hig_app_lock_backdrop_filter'),
            scrimAlpha: 0.90,
            child: Material(
              type: MaterialType.transparency,
              child: Builder(
                builder: (BuildContext context) {
                  final MediaQueryData mq = MediaQuery.of(context);
                  return Padding(
                    padding: EdgeInsets.fromLTRB(
                      HigSafeAreaMetrics.leftInsetFrom(mq),
                      HigSafeAreaMetrics.topInsetFrom(mq),
                      HigSafeAreaMetrics.rightInsetFrom(mq),
                      HigSafeAreaMetrics.bottomInsetFrom(mq),
                    ),
                    child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20.0,
                      vertical: 16.0,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400.0),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: surfaces.cardPrimary,
                          borderRadius: BorderRadius.circular(20.0),
                          border: Border.all(color: surfaces.cardDivider),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: _buildModeContent(
                            context: context,
                            state: state,
                            controller: controller,
                            semantic: semantic,
                            surfaces: surfaces,
                          ),
                        ),
                      ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildModeContent({
    required BuildContext context,
    required AppLockViewState state,
    required AppLockController controller,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    switch (state.overlayMode) {
      case AppLockOverlayMode.unlocked:
        return const SizedBox.shrink();
      case AppLockOverlayMode.pinUnlock:
        return _buildPinUnlockSection(
          context: context,
          state: state,
          controller: controller,
          semantic: semantic,
          surfaces: surfaces,
        );
      case AppLockOverlayMode.legacyPatternVerify:
        return _buildLegacyPatternSection(
          context: context,
          state: state,
          controller: controller,
          semantic: semantic,
          surfaces: surfaces,
        );
      case AppLockOverlayMode.patternUpgradePinSetup:
        return _buildNewPinSetupSection(
          context: context,
          title: state.pinSetupStep == NewPinSetupStep.enterFirstPin
              ? context.t('app.s_a5ae4b55')
              : context.t('app.s_9a9ccb59'),
          subtitle: context.t('app.s_653a2393'),
          state: state,
          controller: controller,
          semantic: semantic,
          surfaces: surfaces,
        );
      case AppLockOverlayMode.onlineRecovery:
        if (state.onlineRecoveryStage ==
            OnlineRecoveryStage.setNewPinAfterOnlineAuth) {
          return _buildNewPinSetupSection(
            context: context,
            title: state.pinSetupStep == NewPinSetupStep.enterFirstPin
                ? context.t('app.s_abfbad50')
                : context.t('app.s_659786a4'),
            subtitle: context.t('app.s_cb9f8a1f'),
            state: state,
            controller: controller,
            semantic: semantic,
            surfaces: surfaces,
          );
        }
        return _buildOnlineRecoveryPasswordSection(
          context: context,
          state: state,
          controller: controller,
          semantic: semantic,
          surfaces: surfaces,
        );
    }
  }

  Widget _buildHeader({
    required IconData icon,
    required String title,
    required String subtitle,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    String? errorMessage,
    String? statusNotice,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            color: semantic.focusBlue.tintSurface,
            shape: BoxShape.circle,
          ),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Icon(
              icon,
              size: 26.0,
              color: semantic.focusBlue.foreground,
            ),
          ),
        ),
        const SizedBox(height: 12.0),
        BalancedCjkLabel(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18.0,
            fontWeight: FontWeight.w700,
            color: surfaces.primaryInk,
          ),
        ),
        const SizedBox(height: 6.0),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.0,
            height: 1.35,
            color: surfaces.secondaryInk,
          ),
        ),
        if (statusNotice != null && statusNotice.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10.0),
          DecoratedBox(
            decoration: BoxDecoration(
              color: semantic.focusBlue.tintSurface,
              borderRadius: BorderRadius.circular(10.0),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 10.0,
                vertical: 8.0,
              ),
              child: Text(
                statusNotice,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: semantic.focusBlue.foreground,
                ),
              ),
            ),
          ),
        ],
        if (errorMessage != null && errorMessage.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10.0),
          Semantics(
            liveRegion: true,
            child: DecoratedBox(
              key: const ValueKey<String>('applock_error_banner'),
              decoration: BoxDecoration(
                color: semantic.dangerCrimson.tintSurface,
                borderRadius: BorderRadius.circular(10.0),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10.0,
                  vertical: 8.0,
                ),
                child: Text(
                  errorMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    color: semantic.dangerCrimson.foreground,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPinUnlockSection({
    required BuildContext context,
    required AppLockViewState state,
    required AppLockController controller,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildHeader(
          icon: Icons.lock_rounded,
          title: context.t('app.s_5b4776a8'),
          subtitle: context.t('app.s_ada536d3'),
          semantic: semantic,
          surfaces: surfaces,
          errorMessage: state.errorMessage,
          statusNotice: state.statusNotice,
        ),
        const SizedBox(height: 18.0),
        HigVariablePinKeypad(
          enteredLength: state.pinBuffer.length,
          expectedPinLength: state.knownPinLength,
          biometricEnabled: state.canTriggerBiometric,
          enabled: !state.isInCooldown && !state.isBusy,
          onDigitTap: (String d) => controller.appendPinDigit(d),
          onBackspaceTap: controller.backspacePinDigit,
          onConfirmTap: controller.submitPinExplicitly,
          onBiometricTap: () => controller.unlockWithBiometric(),
        ),
        const SizedBox(height: 10.0),
        _buildForgotRecoveryLinkButton(
          label: context.t('app.s_e292089c'),
          onTap: controller.enterForgotCredentialOnlineRecovery,
          surfaces: surfaces,
          semantic: semantic,
        ),
      ],
    );
  }

  Widget _buildLegacyPatternSection({
    required BuildContext context,
    required AppLockViewState state,
    required AppLockController controller,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildHeader(
          icon: Icons.gesture_rounded,
          title: context.t('app.s_e7d5471c'),
          subtitle: context.t('app.s_96c81000'),
          semantic: semantic,
          surfaces: surfaces,
          errorMessage: state.errorMessage,
          statusNotice: state.statusNotice,
        ),
        const SizedBox(height: 16.0),
        HigOfflinePatternGrid(
          enabled: !state.isInCooldown && !state.isBusy,
          hasError: state.errorMessage != null,
          onPatternCompleted: (PatternPathResolution res) {
            controller.submitLegacyPatternResolution(res);
          },
        ),
        const SizedBox(height: 10.0),
        _buildForgotRecoveryLinkButton(
          label: context.t('app.s_6cb08a92'),
          onTap: controller.enterForgotCredentialOnlineRecovery,
          surfaces: surfaces,
          semantic: semantic,
        ),
      ],
    );
  }

  Widget _buildNewPinSetupSection({
    required BuildContext context,
    required String title,
    required String subtitle,
    required AppLockViewState state,
    required AppLockController controller,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final bool isFirstStep =
        state.pinSetupStep == NewPinSetupStep.enterFirstPin;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildHeader(
          icon: Icons.shield_outlined,
          title: title,
          subtitle: subtitle,
          semantic: semantic,
          surfaces: surfaces,
          errorMessage: state.errorMessage,
          statusNotice: state.statusNotice,
        ),
        const SizedBox(height: 18.0),
        HigVariablePinKeypad(
          enteredLength: state.setupCurrentPinBuffer.length,
          expectedPinLength:
              isFirstStep ? null : state.setupFirstPinDraft.length,
          showBiometricSlot: false,
          enabled: !state.isBusy,
          confirmLabel: isFirstStep ? context.t('app.s_e1b89a1f') : context.t('app.s_ddc6349e'),
          onDigitTap: controller.appendSetupPinDigit,
          onBackspaceTap: controller.backspaceSetupPinDigit,
          onConfirmTap: () => controller.advanceOrCommitSetupPin(),
        ),
      ],
    );
  }

  Widget _buildOnlineRecoveryPasswordSection({
    required BuildContext context,
    required AppLockViewState state,
    required AppLockController controller,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return Column(
      key: const ValueKey<String>('applock_online_recovery_panel'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildHeader(
          icon: Icons.verified_user_outlined,
          title: state.corruptedRecoveryRequired
              ? context.t('app.s_0cbed5b2')
              : context.t('app.s_f247cef6'),
          subtitle: context.t('app.s_bc0bf7ac'),
          semantic: semantic,
          surfaces: surfaces,
          errorMessage: state.errorMessage,
          statusNotice: state.statusNotice,
        ),
        const SizedBox(height: 16.0),
        if (state.hasLockedOnlineSession) ...<Widget>[
          // 只读锁定服务端节点（严禁开放 URL 编辑框防伪造服务端绕过！）
          _ReadOnlyLockedAnchorRow(
            boxKey: const ValueKey<String>('applock_locked_server_origin'),
            label: context.t('app.s_a790d8b0'),
            value: state.lockedServerDisplayUrl,
            surfaces: surfaces,
          ),
          const SizedBox(height: 8.0),
          // 只读锁定账号用户名（严禁开放用户名切换防跨号绕过！）
          _ReadOnlyLockedAnchorRow(
            boxKey: const ValueKey<String>('applock_locked_username'),
            label: context.t('app.s_8df338d0'),
            value: state.lockedUsername,
            surfaces: surfaces,
          ),
          const SizedBox(height: 12.0),
          DecoratedBox(
            decoration: BoxDecoration(
              color: surfaces.insetSurface,
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(
                color: surfaces.cardDivider,
                width: HigCupertinoMetrics.hairlineThickness,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: TextField(
                key: const ValueKey<String>('applock_recovery_password_field'),
                controller: _passwordCtrl,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                enabled: !state.isBusy,
                style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
                decoration: InputDecoration(
                  labelText: context.t('app.s_9e16765d'),
                  hintMaxLines: 2,
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          if (state.isCaptchaRequired) ...<Widget>[
            const SizedBox(height: 10.0),
            DecoratedBox(
              decoration: BoxDecoration(
                color: surfaces.insetSurface,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(
                  color: surfaces.cardDivider,
                  width: HigCupertinoMetrics.hairlineThickness,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: TextField(
                  key: const ValueKey<String>('applock_recovery_captcha_field'),
                  controller: _captchaCtrl,
                  autocorrect: false,
                  enableSuggestions: false,
                  enabled: !state.isBusy,
                  style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
                  decoration: InputDecoration(
                    labelText: context.t('app.s_72957f6b'),
                    hintText: context.t('app.s_560d2629'),
                    hintMaxLines: 2,
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8.0),
            Wrap(
              spacing: 10.0,
              runSpacing: 8.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                FbCaptchaImageBox(
                  key: const ValueKey<String>(
                    'applock_recovery_captcha_preview_box',
                  ),
                  rawImagePayload: state.captchaImageBase64,
                  isEmptyState: state.captchaImageBase64.trim().isEmpty,
                  emptyLabel: state.isBusy ? context.t('app.s_658b9491') : context.t('app.s_46975cc5'),
                  onTapRefresh: state.isBusy
                      ? null
                      : () => controller.prepareOnlineRecoveryConfig(
                            forceRefreshCaptcha: true,
                          ),
                ),
                HigButton(
                  key: const ValueKey<String>(
                    'applock_recovery_captcha_refresh_btn',
                  ),
                  label: context.t('app.s_449e403d'),
                  variant: HigButtonVariant.secondary,
                  onPressed: state.isBusy
                      ? null
                      : () => controller.prepareOnlineRecoveryConfig(
                            forceRefreshCaptcha: true,
                          ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14.0),
          HigTouchTarget(
            key: const ValueKey<String>('applock_recovery_verify_btn'),
            minWidth: HigTouchTargets.minBlindControlDimension,
            minHeight: HigTouchTargets.minBlindControlDimension,
            semanticsLabel: context.t('app.s_1c0c2522'),
            onTap: state.isBusy
                ? null
                : () {
                    controller.verifyOnlineAccountPassword(
                      plainPassword: _passwordCtrl.text,
                      captchaCode: _captchaCtrl.text,
                    );
                  },
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: state.isBusy
                    ? surfaces.disabledContainer
                    : semantic.focusBlue.solidFill,
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 12.0,
                ),
                child: Center(
                  child: BalancedCjkLabel(
                    state.isBusy ? context.t('app.s_0e8e92e9') : context.t('app.s_1c0c2522'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                      color: state.isBusy
                          ? surfaces.disabledForeground
                          : semantic.focusBlue.onSolidForeground,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (!state.corruptedRecoveryRequired &&
              state.userRequestedForgotRecovery) ...<Widget>[
            const SizedBox(height: 8.0),
            _buildForgotRecoveryLinkButton(
              keyId: 'applock_cancel_voluntary_recovery_btn',
              label: context.t('app.s_d18303f9'),
              onTap: controller.cancelVoluntaryForgotRecovery,
              surfaces: surfaces,
              semantic: semantic,
            ),
          ],
        ] else ...<Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              color: semantic.pendingAmber.tintSurface,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Text(
                context.t('app.s_56a28cf4'),
                style: TextStyle(
                  fontSize: 12.0,
                  height: 1.4,
                  color: semantic.pendingAmber.foreground,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14.0),
          HigTouchTarget(
            key: const ValueKey<String>('applock_recovery_evict_reset_btn'),
            minWidth: HigTouchTargets.minBlindControlDimension,
            minHeight: HigTouchTargets.minBlindControlDimension,
            semanticsLabel: context.t('app.s_418de08e'),
            onTap: state.isBusy
                ? null
                : controller
                    .evictUnauthenticatedLocalStateAndResetToOnboarding,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: semantic.dangerCrimson.solidFill,
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 12.0,
                ),
                child: Center(
                  child: BalancedCjkLabel(
                    context.t('app.s_418de08e'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                      color: semantic.dangerCrimson.onSolidForeground,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildForgotRecoveryLinkButton({
    required String label,
    required VoidCallback onTap,
    required FortuneSurfacePalette surfaces,
    required FortuneSemanticTheme semantic,
    String keyId = 'applock_forgot_credential_btn',
  }) {
    return HigTouchTarget(
      key: ValueKey<String>(keyId),
      minWidth: HigTouchTargets.minBlindControlDimension,
      minHeight: HigTouchTargets.minBlindControlDimension,
      semanticsLabel: label,
      onTap: onTap,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
          child: BalancedCjkLabel(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.0,
              fontWeight: FontWeight.w600,
              color: semantic.focusBlue.foreground,
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadOnlyLockedAnchorRow extends StatelessWidget {
  const _ReadOnlyLockedAnchorRow({
    required this.boxKey,
    required this.label,
    required this.value,
    required this.surfaces,
  });

  final Key boxKey;
  final String label;
  final String value;
  final FortuneSurfacePalette surfaces;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: boxKey,
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              style: TextStyle(
                fontSize: 11.0,
                fontWeight: FontWeight.w600,
                color: surfaces.mutedInk,
              ),
            ),
            const SizedBox(height: 2.0),
            Text(
              value,
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

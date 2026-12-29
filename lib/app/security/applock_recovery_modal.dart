import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 专属业务弹窗 `#3 applock_recovery`（绑定 `BusinessModalKind.applockRecovery` · 对齐《卷 B-02 §3.4 & §6.4 #3》）：
/// - 只读锁定当前活跃会话 `serverOrigin + username`（严禁开放 URL 或账号编辑框防伪造服务端绕过）；
/// - 每次打开密码与条件验证码输入框默认置空；
/// - 复用受认证 HTTPS + RSA `POST /login`（含 `ConfigDTO.isCaptchaOn` 条件图形验证码与纯 Dart SVG 绘制）联机核验身份；
/// - 验密通过后原地引导重设 `6~12` 位可变长数字本地 PIN，仅覆盖 `fortune.v3.app_lock.verifier`。
class AppLockRecoveryModal extends StatefulWidget {
  const AppLockRecoveryModal({
    super.key,
    this.onRecoveryCompleted,
  });

  final VoidCallback? onRecoveryCompleted;

  @override
  State<AppLockRecoveryModal> createState() => _AppLockRecoveryModalState();
}

class _AppLockRecoveryModalState extends State<AppLockRecoveryModal> {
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
      if (ctrl.state.isCaptchaRequired &&
          ctrl.state.captchaImageBase64.trim().isNotEmpty) {
        return;
      }
      ctrl.prepareModalOrOverlayOnlineRecovery();
    });
  }

  @override
  void dispose() {
    _passwordCtrl
      ..clear()
      ..dispose();
    _captchaCtrl
      ..clear()
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final AppLockController controller = context.read<AppLockController>();

    return BlocConsumer<AppLockController, AppLockViewState>(
      listenWhen: (AppLockViewState prev, AppLockViewState curr) =>
          (prev.isLocked && !curr.isLocked) ||
          prev.onlineRecoveryStage != curr.onlineRecoveryStage,
      listener: (BuildContext context, AppLockViewState state) {
        if (state.onlineRecoveryStage ==
            OnlineRecoveryStage.setNewPinAfterOnlineAuth) {
          _passwordCtrl.clear();
          _captchaCtrl.clear();
        }
        if (!state.isLocked) {
          widget.onRecoveryCompleted?.call();
        }
      },
      builder: (BuildContext context, AppLockViewState state) {
        if (state.onlineRecoveryStage ==
            OnlineRecoveryStage.setNewPinAfterOnlineAuth) {
          final bool isFirstStep =
              state.pinSetupStep == NewPinSetupStep.enterFirstPin;
          return Column(
            key: const ValueKey<String>('modal_applock_recovery_pin_setup'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                isFirstStep
                    ? context.t('app.s_f6ac93de')
                    : context.t('app.s_9bf2e868'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w600,
                  color: surfaces.primaryInk,
                ),
              ),
              if (state.errorMessage != null) ...<Widget>[
                const SizedBox(height: 8.0),
                Text(
                  state.errorMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    color: semantic.dangerCrimson.foreground,
                  ),
                ),
              ],
              const SizedBox(height: 14.0),
              HigVariablePinKeypad(
                enteredLength: state.setupCurrentPinBuffer.length,
                expectedPinLength:
                    isFirstStep ? null : state.setupFirstPinDraft.length,
                showBiometricSlot: false,
                enabled: !state.isBusy,
                confirmLabel: isFirstStep ? context.t('app.s_cc2a2617') : context.t('app.s_38e64811'),
                onDigitTap: controller.appendSetupPinDigit,
                onBackspaceTap: controller.backspaceSetupPinDigit,
                onConfirmTap: controller.advanceOrCommitSetupPin,
              ),
            ],
          );
        }

        return Column(
          key: const ValueKey<String>('modal_applock_recovery_root'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              context.t('app.s_70b50773'),
              style: TextStyle(
                fontSize: 12.0,
                height: 1.35,
                color: surfaces.secondaryInk,
              ),
            ),
            const SizedBox(height: 12.0),
            DecoratedBox(
              key: const ValueKey<String>('modal_applock_locked_origin_box'),
              decoration: BoxDecoration(
                color: surfaces.insetSurface,
                borderRadius: BorderRadius.circular(10.0),
                border: Border.all(color: surfaces.cardDivider),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      context.t('app.s_5c504c0e'),
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w600,
                        color: surfaces.mutedInk,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      state.lockedServerDisplayUrl.isEmpty
                          ? context.t('app.s_2999a613')
                          : state.lockedServerDisplayUrl,
                      style: TextStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w700,
                        color: surfaces.primaryInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8.0),
            DecoratedBox(
              key: const ValueKey<String>('modal_applock_locked_username_box'),
              decoration: BoxDecoration(
                color: surfaces.insetSurface,
                borderRadius: BorderRadius.circular(10.0),
                border: Border.all(color: surfaces.cardDivider),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      context.t('app.s_409045c8'),
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w600,
                        color: surfaces.mutedInk,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      state.lockedUsername.isEmpty
                          ? context.t('app.s_e6b5c9cc')
                          : state.lockedUsername,
                      style: TextStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w700,
                        color: surfaces.primaryInk,
                      ),
                    ),
                  ],
                ),
              ),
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
                  key: const ValueKey<String>('modal_applock_password_field'),
                  controller: _passwordCtrl,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  enabled: !state.isBusy,
                  style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
                  decoration: InputDecoration(
                    labelText: context.t('app.s_9e16765d'),
                    hintText: context.t('app.s_82b213a2'),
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
                    key: const ValueKey<String>('modal_applock_captcha_field'),
                    controller: _captchaCtrl,
                    autocorrect: false,
                    enableSuggestions: false,
                    enabled: !state.isBusy,
                    style:
                        TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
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
                      'modal_applock_captcha_preview_box',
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
                      'modal_applock_captcha_refresh_btn',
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
            if (state.errorMessage != null) ...<Widget>[
              const SizedBox(height: 8.0),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: semantic.dangerCrimson.tintSurface,
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    state.errorMessage!,
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: semantic.dangerCrimson.foreground,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14.0),
            HigButton(
              key: const ValueKey<String>('modal_applock_verify_btn'),
              label: state.isBusy ? context.t('app.s_33b0468d') : context.t('app.s_d3e19a34'),
              isBlindHighFrequency: true,
              expandFullWidth: true,
              onPressed: (!state.hasLockedOnlineSession || state.isBusy)
                  ? null
                  : () => controller.verifyOnlineAccountPassword(
                        plainPassword: _passwordCtrl.text,
                        captchaCode: _captchaCtrl.text,
                        allowFromRecoveryModal: true,
                      ),
            ),
          ],
        );
      },
    );
  }
}

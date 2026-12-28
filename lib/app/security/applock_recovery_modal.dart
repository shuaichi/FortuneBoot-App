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
                    ? context.tr('身份验证通过，请设置 6~12 位纯数字新解锁密码', 'Identity verified. Set a new 6–12 digit PIN.')
                    : context.tr('请再次输入相同的数字密码完成确认', 'Re-enter the same PIN to confirm.'),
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
                confirmLabel: isFirstStep ? context.tr('下一步确认', 'Next') : context.tr('保存新密码', 'Save PIN'),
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
              context.tr('已锁定当前连接的服务器与账号，验证登录密码后即可重设本机 6~12 位解锁密码。', 'Locked to your active server and account. Verify your account password to reset your 6–12 digit app PIN.'),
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
                      context.tr('当前服务器（只读）', 'Active Server (Read-Only)'),
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w600,
                        color: surfaces.mutedInk,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      state.lockedServerDisplayUrl.isEmpty
                          ? context.tr('未绑定活跃服务器', 'No active server bound')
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
                      context.tr('当前登录账号（只读）', 'Active Account (Read-Only)'),
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w600,
                        color: surfaces.mutedInk,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      state.lockedUsername.isEmpty
                          ? context.tr('未绑定活跃账号', 'No active account bound')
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
                    labelText: context.tr('当前账号登录密码', 'Account Password'),
                    hintText: context.tr('请输入登录密码验证身份', 'Enter account password to verify'),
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
                      labelText: context.tr('图形验证码', 'Security Code'),
                      hintText: context.tr('输入下方图形验证码', 'Enter code shown below'),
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
                    emptyLabel: state.isBusy ? context.tr('加载验证码…', 'Loading…') : context.tr('点击获取验证码', 'Tap for code'),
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
                    label: context.tr('换一张', 'Refresh'),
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
              label: state.isBusy ? context.tr('正在验证身份…', 'Verifying…') : context.tr('验证登录密码', 'Verify Password'),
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

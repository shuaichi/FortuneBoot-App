import 'package:flutter/material.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 专属业务弹窗 `#2 pwd_change`（修改登录密码弹窗 · `G-M2-02` 重点红线！对齐《卷 B-02 §3.3 & §6.4 #2》）：
///
/// 【工程约束 / 防误报】
/// 1. **强制零预填与空框禁提**：每次挂载打开弹窗时，`oldPassword`、`newPassword`（`6~50` 位）、`confirmPassword`
///    三个 `TextEditingController` 在 `initState()` 中 **100% 全新初始化为空串 `""`**，严禁任何预填、示例伪口令或上次输入残留！
/// 2. **不透明禁用灰硬锁禁提**：三框任一为空、新密码长度不在 `6..50`、新旧密码相同、或两次新密码不一致时，
///    主提交按钮 `onPressed == null`（由 `HigButton` 渲染 58 色白名单不透明禁用灰：亮 `#475569/#E2E8F0`、暗 `#A1A1AA/#27272A`），
///    且 `_handleSubmit` 方法入口具备二次前置硬拦截！
/// 3. **M0-S2 双基线传输与改密后会话清理**：委托 `onSubmitPasswordChange`（连接 `AuthOnboardingApiService.changeLoginPasswordAndEvictSession`）
///    调用 `PUT /system/user/profile/password`，成功后立即 `sessionEpoch++` 清空活跃 JWT、触发鸿蒙卡片墓碑清零，
///    **100% 保留设备级 `fortune.v3.app_lock.verifier` 本地 PIN 锁**并退回登录页。
class PasswordChangeModal extends StatefulWidget {
  const PasswordChangeModal({
    required this.payload,
    super.key,
  });

  final PasswordChangeModalPayload payload;

  @override
  State<PasswordChangeModal> createState() => _PasswordChangeModalState();
}

class _PasswordChangeModalState extends State<PasswordChangeModal> {
  late final TextEditingController _oldPasswordCtrl;
  late final TextEditingController _newPasswordCtrl;
  late final TextEditingController _confirmPasswordCtrl;

  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // 100% 全新空串初始化，零预填、零跨打开周期残留
    _oldPasswordCtrl = TextEditingController()..addListener(_onInputChanged);
    _newPasswordCtrl = TextEditingController()..addListener(_onInputChanged);
    _confirmPasswordCtrl = TextEditingController()..addListener(_onInputChanged);
  }

  void _onInputChanged() {
    if (mounted) {
      setState(() {
        _errorMessage = null;
      });
    }
  }

  @override
  void dispose() {
    _oldPasswordCtrl
      ..removeListener(_onInputChanged)
      ..clear()
      ..dispose();
    _newPasswordCtrl
      ..removeListener(_onInputChanged)
      ..clear()
      ..dispose();
    _confirmPasswordCtrl
      ..removeListener(_onInputChanged)
      ..clear()
      ..dispose();
    super.dispose();
  }

  bool get _canSubmit {
    if (_isSubmitting) {
      return false;
    }
    final String oldPwd = _oldPasswordCtrl.text;
    final String newPwd = _newPasswordCtrl.text;
    final String confirmPwd = _confirmPasswordCtrl.text;
    if (oldPwd.trim().isEmpty || newPwd.isEmpty || confirmPwd.isEmpty) {
      return false;
    }
    if (newPwd.length < 6 || newPwd.length > 50) {
      return false;
    }
    if (newPwd == oldPwd) {
      return false;
    }
    return newPwd == confirmPwd;
  }

  String? _validationHint(BuildContext context) {
    final String oldPwd = _oldPasswordCtrl.text;
    final String newPwd = _newPasswordCtrl.text;
    final String confirmPwd = _confirmPasswordCtrl.text;
    if (oldPwd.isEmpty && newPwd.isEmpty && confirmPwd.isEmpty) {
      return context.tr(
        '请输入原密码与 6~50 位新密码；修改成功后需使用新密码重新登录（本机应用锁设置保持不变）',
        'Enter your current password and a 6–50 character new password. You will need to sign in again (local App Lock stays unchanged).',
      );
    }
    if (newPwd.isNotEmpty && (newPwd.length < 6 || newPwd.length > 50)) {
      return context.tr(
        '新密码长度需在 6~50 个字符之间（当前 ${newPwd.length} 位）',
        'New password must be 6–50 characters (currently ${newPwd.length}).',
      );
    }
    if (newPwd.isNotEmpty && oldPwd.isNotEmpty && newPwd == oldPwd) {
      return context.tr(
        '新密码不能与原密码相同',
        'New password must differ from current password.',
      );
    }
    if (confirmPwd.isNotEmpty && newPwd != confirmPwd) {
      return context.tr(
        '两次输入的新密码不一致',
        'New passwords do not match.',
      );
    }
    return null;
  }

  Future<void> _handleSubmit() async {
    if (!_canSubmit) {
      return;
    }
    final Future<void> Function({
      required String oldPassword,
      required String newPassword,
    })? submitter = widget.payload.onSubmitPasswordChange;
    if (submitter == null) {
      setState(
        () => _errorMessage = context.tr(
          '当前尚未连接服务器，请重新连接后再试',
          'Not connected to server. Please reconnect and try again.',
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await submitter(
        oldPassword: _oldPasswordCtrl.text,
        newPassword: _newPasswordCtrl.text,
      );
      if (!mounted) {
        return;
      }
      _oldPasswordCtrl.clear();
      _newPasswordCtrl.clear();
      _confirmPasswordCtrl.clear();
      setState(() => _isSubmitting = false);
      widget.payload.onPasswordChangedReloginRequired?.call();
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool rsaDualEncrypted =
        widget.payload.passwordRsaTransportSupported == true;
    final String? hint = _validationHint(context);

    return Column(
      key: const ValueKey<String>('modal_pwd_change_root'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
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
              rsaDualEncrypted
                  ? context.tr(
                      '安全保护：全程采用 HTTPS 与非对称双重加密传输密码',
                      'Security: End-to-end HTTPS + RSA dual-encrypted password transport',
                    )
                  : context.tr(
                      '安全保护：全程采用 HTTPS 加密通道安全传输密码',
                      'Security: Password protected via encrypted HTTPS transport',
                    ),
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: semantic.focusBlue.foreground,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12.0),
        HigGroupedSectionCard(
          backgroundColor: surfaces.insetSurface,
          squircleRadius: 20.0,
          child: Column(
            children: <Widget>[
              HigCupertinoTextFieldRow(
                textFieldKey:
                    const ValueKey<String>('pwd_change_old_password_field'),
                controller: _oldPasswordCtrl,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                enabled: !_isSubmitting,
                label: context.tr('原密码', 'Current'),
                hintText: context.tr('输入当前正在使用的登录密码', 'Enter current password'),
              ),
              const HigInsetHairline(
                indent: HigCupertinoMetrics.plainRowHairlineIndent,
              ),
              HigCupertinoTextFieldRow(
                textFieldKey:
                    const ValueKey<String>('pwd_change_new_password_field'),
                controller: _newPasswordCtrl,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                enabled: !_isSubmitting,
                label: context.tr('新密码', 'New'),
                hintText: context.tr('输入 6~50 位新登录密码', '6–50 characters'),
              ),
              const HigInsetHairline(
                indent: HigCupertinoMetrics.plainRowHairlineIndent,
              ),
              HigCupertinoTextFieldRow(
                textFieldKey: const ValueKey<String>(
                  'pwd_change_confirm_password_field',
                ),
                controller: _confirmPasswordCtrl,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                enabled: !_isSubmitting,
                label: context.tr('确认密码', 'Confirm'),
                hintText: context.tr('再次输入相同的新登录密码', 'Re-enter new password'),
              ),
            ],
          ),
        ),
        if (hint != null) ...<Widget>[
          const SizedBox(height: 8.0),
          Text(
            hint,
            style: TextStyle(
              fontSize: 12.0,
              height: 1.35,
              color: surfaces.mutedInk,
            ),
          ),
        ],
        if (_errorMessage != null) ...<Widget>[
          const SizedBox(height: 8.0),
          DecoratedBox(
            key: const ValueKey<String>('pwd_change_error_banner'),
            decoration: BoxDecoration(
              color: semantic.dangerCrimson.tintSurface,
              borderRadius: BorderRadius.circular(10.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                context.trMsg(_errorMessage!),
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
          key: const ValueKey<String>('pwd_change_submit_btn'),
          label: _isSubmitting
              ? context.tr('正在提交修改', 'Updating Password…')
              : context.tr('确认修改密码并重新登录', 'Update Password & Sign In Again'),
          isBlindHighFrequency: true,
          expandFullWidth: true,
          onPressed: _canSubmit ? _handleSubmit : null,
        ),
      ],
    );
  }
}

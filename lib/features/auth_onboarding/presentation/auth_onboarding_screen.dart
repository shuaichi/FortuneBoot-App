import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/auth_onboarding/application/auth_onboarding_cubit.dart';
import 'package:fortuneboot/features/auth_onboarding/data/auth_onboarding_api_service.dart';
import 'package:fortuneboot/features/auth_onboarding/data/server_history_store.dart';

/// Views 1.1 ~ 1.3 头尾认证与自助注册引导总舞台（自适应手机竖横屏、折叠双屏/半折与平板三栏，3.0x 零溢出）。
class AuthOnboardingScreen extends StatefulWidget {
  const AuthOnboardingScreen({
    super.key,
    this.cubit,
  });

  final AuthOnboardingCubit? cubit;

  @override
  State<AuthOnboardingScreen> createState() => _AuthOnboardingScreenState();
}

class _AuthOnboardingScreenState extends State<AuthOnboardingScreen> {
  late final TextEditingController _urlCtrl;
  late final TextEditingController _prefixCtrl;

  late final TextEditingController _loginUserCtrl;
  late final TextEditingController _loginPwdCtrl;
  late final TextEditingController _loginCaptchaCtrl;

  late final TextEditingController _regUserCtrl;
  late final TextEditingController _regNickCtrl;
  late final TextEditingController _regPwdCtrl;
  late final TextEditingController _regConfirmPwdCtrl;
  late final TextEditingController _regPhoneCtrl;
  late final TextEditingController _regEmailCtrl;
  late final TextEditingController _regCaptchaCtrl;

  late final FocusNode _regUserFocusNode;
  Timer? _usernameCheckDebounce;
  int _selectedSex = 0;

  AuthOnboardingCubit _resolveCubit(BuildContext context) =>
      widget.cubit ?? context.read<AuthOnboardingCubit>();

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController();
    _prefixCtrl = TextEditingController();
    _loginUserCtrl = TextEditingController();
    _loginPwdCtrl = TextEditingController();
    _loginCaptchaCtrl = TextEditingController();
    _regUserCtrl = TextEditingController();
    _regNickCtrl = TextEditingController();
    _regPwdCtrl = TextEditingController();
    _regConfirmPwdCtrl = TextEditingController();
    _regPhoneCtrl = TextEditingController();
    _regEmailCtrl = TextEditingController();
    _regCaptchaCtrl = TextEditingController();
    _regUserFocusNode = FocusNode()..addListener(_onRegUsernameFocusChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AuthOnboardingState s = _resolveCubit(context).state;
    if (_urlCtrl.text.isEmpty && s.endpointUrlInput.isNotEmpty) {
      _urlCtrl.text = s.endpointUrlInput;
    }
    if (_prefixCtrl.text.isEmpty && s.apiPrefixInput.isNotEmpty) {
      _prefixCtrl.text = s.apiPrefixInput;
    }
    if (_loginUserCtrl.text.isEmpty && s.prefilledLoginUsername.isNotEmpty) {
      _loginUserCtrl.text = s.prefilledLoginUsername;
    }
  }

  void _onRegUsernameFocusChanged() {
    if (!_regUserFocusNode.hasFocus) {
      final String candidate = _regUserCtrl.text.trim();
      if (candidate.isNotEmpty && mounted) {
        _resolveCubit(context).checkRegisterUsernameRepeat(candidate);
      }
    }
  }

  void _scheduleUsernameRepeatCheck(String raw) {
    _usernameCheckDebounce?.cancel();
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return;
    }
    _usernameCheckDebounce = Timer(
      const Duration(milliseconds: 400),
      () {
        if (mounted) {
          _resolveCubit(context).checkRegisterUsernameRepeat(trimmed);
        }
      },
    );
  }

  @override
  void dispose() {
    _usernameCheckDebounce?.cancel();
    _regUserFocusNode
      ..removeListener(_onRegUsernameFocusChanged)
      ..dispose();
    _urlCtrl.dispose();
    _prefixCtrl.dispose();
    _loginPwdCtrl
      ..clear()
      ..dispose();
    _loginUserCtrl.dispose();
    _loginCaptchaCtrl.dispose();
    _regPwdCtrl
      ..clear()
      ..dispose();
    _regConfirmPwdCtrl
      ..clear()
      ..dispose();
    _regUserCtrl.dispose();
    _regNickCtrl.dispose();
    _regPhoneCtrl.dispose();
    _regEmailCtrl.dispose();
    _regCaptchaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AuthOnboardingCubit cubit = _resolveCubit(context);
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    const HigTextStyles textStyles = HigTextStyles();

    return BlocConsumer<AuthOnboardingCubit, AuthOnboardingState>(
      bloc: cubit,
      listenWhen: (AuthOnboardingState prev, AuthOnboardingState curr) =>
          prev.endpointUrlInput != curr.endpointUrlInput ||
          prev.apiPrefixInput != curr.apiPrefixInput ||
          prev.prefilledLoginUsername != curr.prefilledLoginUsername ||
          prev.viewStep != curr.viewStep,
      listener: (BuildContext context, AuthOnboardingState state) {
        if (_urlCtrl.text != state.endpointUrlInput) {
          _urlCtrl.text = state.endpointUrlInput;
        }
        if (_prefixCtrl.text != state.apiPrefixInput) {
          _prefixCtrl.text = state.apiPrefixInput;
        }
        if (state.prefilledLoginUsername.isNotEmpty &&
            _loginUserCtrl.text != state.prefilledLoginUsername) {
          _loginUserCtrl.text = state.prefilledLoginUsername;
        }
        if (state.viewStep == AuthOnboardingViewStep.login) {
          _loginCaptchaCtrl.clear();
        }
      },
      builder: (BuildContext context, AuthOnboardingState state) {
        return Scaffold(
          key: const ValueKey<String>('auth_onboarding_screen_root'),
          backgroundColor: surfaces.groupedCanvas,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520.0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: surfaces.cardPrimary,
                      borderRadius: BorderRadius.circular(20.0),
                      border: Border.all(color: surfaces.cardDivider),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _buildStepHeader(
                            state: state,
                            cubit: cubit,
                            semantic: semantic,
                            surfaces: surfaces,
                            textStyles: textStyles,
                          ),
                          if (state.statusNotice != null &&
                              state.statusNotice!.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 12.0),
                            DecoratedBox(
                              key: const ValueKey<String>('auth_status_banner'),
                              decoration: BoxDecoration(
                                color: semantic.systemSuccessTeal.tintSurface,
                                borderRadius: BorderRadius.circular(12.0),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(10.0),
                                child: Text(
                                  state.statusNotice!,
                                  style: TextStyle(
                                    fontSize: 12.0,
                                    fontWeight: FontWeight.w600,
                                    color:
                                        semantic.systemSuccessTeal.foreground,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          if (state.errorMessage != null &&
                              state.errorMessage!.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 12.0),
                            DecoratedBox(
                              key: const ValueKey<String>('auth_error_banner'),
                              decoration: BoxDecoration(
                                color: semantic.dangerCrimson.tintSurface,
                                borderRadius: BorderRadius.circular(12.0),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(10.0),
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
                          const SizedBox(height: 16.0),
                          switch (state.viewStep) {
                            AuthOnboardingViewStep.serverConnection =>
                              _buildView11ServerConnection(
                                state: state,
                                cubit: cubit,
                                semantic: semantic,
                                surfaces: surfaces,
                              ),
                            AuthOnboardingViewStep.login =>
                              _buildView12RsaLogin(
                                state: state,
                                cubit: cubit,
                                semantic: semantic,
                                surfaces: surfaces,
                              ),
                            AuthOnboardingViewStep.register =>
                              _buildView13SelfRegister(
                                state: state,
                                cubit: cubit,
                                semantic: semantic,
                                surfaces: surfaces,
                              ),
                          },
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStepHeader({
    required AuthOnboardingState state,
    required AuthOnboardingCubit cubit,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    final String stepTitle = switch (state.viewStep) {
      AuthOnboardingViewStep.serverConnection => '自托管受认证 HTTPS 节点连接',
      AuthOnboardingViewStep.login => '好记账号安全登录',
      AuthOnboardingViewStep.register => '自助注册与默认账本初始化',
    };
    final String stepSubtitle = switch (state.viewStep) {
      AuthOnboardingViewStep.serverConnection =>
        '全场景强制 AUTHENTICATED_HTTPS · 256-bit 证书指纹钉扎与四步匿名探针',
      AuthOnboardingViewStep.login =>
        'RSA PKCS#1 口令加密传输 · 条件图形验证码与单飞会话建立',
      AuthOnboardingViewStep.register =>
        '6 态注册状态机 · M0-S2 双基线口令保护与 5.25s 6 拍默认组退避轮询',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        BalancedCjkLabel(
          stepTitle,
          style: textStyles.cardTitle(color: surfaces.primaryInk),
        ),
        const SizedBox(height: 4.0),
        Text(
          stepSubtitle,
          style: TextStyle(
            fontSize: 12.0,
            height: 1.35,
            color: surfaces.secondaryInk,
          ),
        ),
        const SizedBox(height: 12.0),
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          children: <Widget>[
            HigActionChip(
              key: const ValueKey<String>('auth_tab_server_chip'),
              label: '1. 节点探针',
              selected:
                  state.viewStep == AuthOnboardingViewStep.serverConnection,
              onTap: cubit.navigateToServerConnection,
            ),
            HigActionChip(
              key: const ValueKey<String>('auth_tab_login_chip'),
              label: '2. 账号登录',
              selected: state.viewStep == AuthOnboardingViewStep.login,
              onTap: state.stage1Report == null
                  ? null
                  : () => cubit.navigateToLogin(),
            ),
            HigActionChip(
              key: const ValueKey<String>('auth_tab_register_chip'),
              label: '3. 自助注册',
              selected: state.viewStep == AuthOnboardingViewStep.register,
              onTap:
                  state.stage1Report == null ? null : cubit.navigateToRegister,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildView11ServerConnection({
    required AuthOnboardingState state,
    required AuthOnboardingCubit cubit,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final PlainHttpCorrectionSuggestion? suggestion = state.plainHttpSuggestion;

    return Column(
      key: const ValueKey<String>('view_1_1_server_connection'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          key: const ValueKey<String>('auth_endpoint_url_field'),
          controller: _urlCtrl,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (String val) =>
              cubit.updateEndpointInput(val, apiPrefix: _prefixCtrl.text),
          style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
          decoration: InputDecoration(
            labelText: '自托管实例 HTTPS 地址',
            hintText: '例如 https://192.168.1.10:8443',
            hintMaxLines: 2,
            filled: true,
            fillColor: surfaces.insetSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: surfaces.inputBorder),
            ),
          ),
        ),
        const SizedBox(height: 10.0),
        TextField(
          key: const ValueKey<String>('auth_api_prefix_field'),
          controller: _prefixCtrl,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (String val) =>
              cubit.updateEndpointInput(_urlCtrl.text, apiPrefix: val),
          style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
          decoration: InputDecoration(
            labelText: 'API 路由前缀（留空自动探测根路径与 /prod-api）',
            hintText: '留空自动识别，或填 /prod-api',
            hintMaxLines: 2,
            filled: true,
            fillColor: surfaces.insetSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: surfaces.inputBorder),
            ),
          ),
        ),
        if (suggestion != null) ...<Widget>[
          const SizedBox(height: 12.0),
          DecoratedBox(
            key: const ValueKey<String>('auth_plain_http_intercept_card'),
            decoration: BoxDecoration(
              color: semantic.pendingAmber.tintSurface,
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(color: semantic.pendingAmber.foreground),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'HttpsOnlyEndpointGuard 已在发首包前零字节阻断明文 HTTP 地址：${suggestion.offendingHttpInput}',
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: semantic.pendingAmber.foreground,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  HigButton(
                    key: const ValueKey<String>('auth_switch_to_https_8443_btn'),
                    label: '一键切换为 ${suggestion.suggestedHttps8443Url}',
                    expandFullWidth: true,
                    onPressed: cubit.applyHttps8443QuickCorrection,
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 14.0),
        HigButton(
          key: const ValueKey<String>('auth_probe_connect_btn'),
          label: state.isProbingServer ? '正在执行四步安全探针' : '连接并执行四步探针',
          isBlindHighFrequency: true,
          expandFullWidth: true,
          onPressed: state.isProbingServer
              ? null
              : () => cubit.connectAndProbeServer(
                    overrideUrl: _urlCtrl.text,
                    overrideApiPrefix: _prefixCtrl.text,
                  ),
        ),
        const SizedBox(height: 8.0),
        HigButton(
          key: const ValueKey<String>('auth_open_handshake_modal_btn'),
          label: '查看探针与 256-bit 钉扎诊断 (#1)',
          variant: HigButtonVariant.secondary,
          expandFullWidth: true,
          onPressed: cubit.openHandshakeDetailModal,
        ),
        if (state.historyNodes.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16.0),
          Text(
            '历史受认证 HTTPS 节点 (${state.historyNodes.length})',
            style: TextStyle(
              fontSize: 12.0,
              fontWeight: FontWeight.w700,
              color: surfaces.mutedInk,
            ),
          ),
          const SizedBox(height: 8.0),
          for (final SavedHttpsServerNode node in state.historyNodes) ...<Widget>[
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: HigActionChip(
                key: ValueKey<String>('history_node_${node.originId}'),
                label:
                    '${node.baseUrl}${node.apiPrefix} (v${node.apiVersion})',
                semanticCard: semantic.systemSuccessTeal,
                onTap: () => cubit.connectAndProbeServer(
                  overrideUrl: node.baseUrl,
                  overrideApiPrefix: node.apiPrefix,
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildView12RsaLogin({
    required AuthOnboardingState state,
    required AuthOnboardingCubit cubit,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final Stage1FourStepProbeReport? report = state.stage1Report;

    return Column(
      key: const ValueKey<String>('view_1_2_rsa_login'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (report != null)
          DecoratedBox(
            decoration: BoxDecoration(
              color: semantic.systemSuccessTeal.tintSurface,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10.0),
              child: Text(
                '当前受认证节点：${report.resolvedOrigin.baseUri} · API v${report.apiVersion} · 时区 ${report.config.serverTimezone}',
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: semantic.systemSuccessTeal.foreground,
                ),
              ),
            ),
          ),
        const SizedBox(height: 12.0),
        TextField(
          key: const ValueKey<String>('auth_login_username_field'),
          controller: _loginUserCtrl,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !state.isLoggingIn,
          onChanged: (_) => setState(() {}),
          style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
          decoration: InputDecoration(
            labelText: '登录用户名',
            hintText: '请输入账号用户名',
            hintMaxLines: 2,
            filled: true,
            fillColor: surfaces.insetSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: surfaces.inputBorder),
            ),
          ),
        ),
        const SizedBox(height: 10.0),
        TextField(
          key: const ValueKey<String>('auth_login_password_field'),
          controller: _loginPwdCtrl,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !state.isLoggingIn,
          onChanged: (_) => setState(() {}),
          style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
          decoration: InputDecoration(
            labelText: '登录密码（RSA PKCS#1 加密传输）',
            hintText: '请输入账号密码',
            hintMaxLines: 2,
            filled: true,
            fillColor: surfaces.insetSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: surfaces.inputBorder),
            ),
          ),
        ),
        if (state.isCaptchaRequired) ...<Widget>[
          const SizedBox(height: 10.0),
          _buildConditionalCaptchaSection(
            fieldKey: const ValueKey<String>('auth_login_captcha_field'),
            refreshBtnKey: const ValueKey<String>('auth_captcha_refresh_btn'),
            controller: _loginCaptchaCtrl,
            state: state,
            cubit: cubit,
            semantic: semantic,
            surfaces: surfaces,
          ),
        ],
        const SizedBox(height: 14.0),
        HigButton(
          key: const ValueKey<String>('auth_login_submit_btn'),
          label: state.isLoggingIn ? '正在执行 RSA 安全登录' : '安全登录',
          isBlindHighFrequency: true,
          expandFullWidth: true,
          onPressed: (_canSubmitLogin(state))
              ? () => cubit.submitRsaLogin(
                    username: _loginUserCtrl.text,
                    plainPassword: _loginPwdCtrl.text,
                    captchaCode: _loginCaptchaCtrl.text,
                  )
              : null,
        ),
        const SizedBox(height: 10.0),
        if (report?.config.isRegistrationExplicitlyClosed ?? false)
          DecoratedBox(
            key: const ValueKey<String>('login_register_closed_notice'),
            decoration: BoxDecoration(
              color: surfaces.disabledContainer,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10.0),
              child: Text(
                '当前实例已关闭自助注册 (registerEnabled = false)',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: surfaces.disabledForeground,
                ),
              ),
            ),
          )
        else
          HigButton(
            key: const ValueKey<String>('auth_goto_register_btn'),
            label: '自助注册新账号',
            variant: HigButtonVariant.secondary,
            expandFullWidth: true,
            onPressed: cubit.navigateToRegister,
          ),
      ],
    );
  }

  bool _canSubmitLogin(AuthOnboardingState state) {
    if (state.isLoggingIn) {
      return false;
    }
    if (_loginUserCtrl.text.trim().isEmpty ||
        _loginPwdCtrl.text.trim().isEmpty) {
      return false;
    }
    if (state.isCaptchaRequired && _loginCaptchaCtrl.text.trim().isEmpty) {
      return false;
    }
    return true;
  }

  Widget _buildView13SelfRegister({
    required AuthOnboardingState state,
    required AuthOnboardingCubit cubit,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    switch (state.registrationPhase) {
      case RegistrationFsmPhase.regClosed:
        return DecoratedBox(
          key: const ValueKey<String>('reg_state_reg_closed_card'),
          decoration: BoxDecoration(
            color: surfaces.disabledContainer,
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(color: surfaces.cardDivider),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BalancedCjkLabel(
                  '当前实例已关闭自助注册 (reg_closed)',
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.disabledForeground,
                  ),
                ),
                const SizedBox(height: 8.0),
                Text(
                  '服务端管理员已关闭公开注册通道（registerEnabled=false 或 COMMON_UNSUPPORTED_OPERATION），请联系实例管理员分配账号。',
                  style: TextStyle(
                    fontSize: 12.0,
                    height: 1.4,
                    color: surfaces.secondaryInk,
                  ),
                ),
                const SizedBox(height: 12.0),
                HigButton(
                  key: const ValueKey<String>('reg_closed_back_to_login_btn'),
                  label: '返回账号登录',
                  expandFullWidth: true,
                  onPressed: () => cubit.navigateToLogin(),
                ),
              ],
            ),
          ),
        );

      case RegistrationFsmPhase.autologinFail:
        return DecoratedBox(
          key: const ValueKey<String>('reg_state_autologin_fail_card'),
          decoration: BoxDecoration(
            color: semantic.pendingAmber.tintSurface,
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(color: semantic.pendingAmber.foreground),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BalancedCjkLabel(
                  '账号已创建 · 需前往登录页完成验证 (autologin_fail)',
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.pendingAmber.foreground,
                  ),
                ),
                const SizedBox(height: 8.0),
                Text(
                  '账号 "${state.lastRegisteredUsername}" 已在服务端注册成功，静默自动登录未完成，请点击下方按钮携带该用户名返回登录页。',
                  style: TextStyle(
                    fontSize: 12.0,
                    height: 1.4,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 12.0),
                HigButton(
                  key: const ValueKey<String>('reg_autologin_fail_back_btn'),
                  label: '携带账号返回登录页',
                  expandFullWidth: true,
                  onPressed: () => cubit.navigateToLogin(
                    prefillUsername: state.lastRegisteredUsername,
                    refreshNewCaptcha: true,
                  ),
                ),
              ],
            ),
          ),
        );

      case RegistrationFsmPhase.poll1:
      case RegistrationFsmPhase.poll2:
        return DecoratedBox(
          key: const ValueKey<String>('reg_state_polling_card'),
          decoration: BoxDecoration(
            color: semantic.focusBlue.tintSurface,
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(color: semantic.focusBlue.foreground),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BalancedCjkLabel(
                  '正在初始化默认财务分组 (${state.registrationPhase.wireCode})',
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.focusBlue.foreground,
                  ),
                ),
                const SizedBox(height: 8.0),
                Text(
                  '退避轮询进度：第 ${state.currentPollBeat} / 6 拍（累计上限 5.25 秒）',
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 12.0),
                HigButton(
                  key: const ValueKey<String>('reg_poll_cancel_to_login_btn'),
                  label: '取消并带账号回登录',
                  variant: HigButtonVariant.secondary,
                  expandFullWidth: true,
                  onPressed: cubit.cancelPollingAndReturnToLogin,
                ),
              ],
            ),
          ),
        );

      case RegistrationFsmPhase.pollReady:
        return DecoratedBox(
          key: const ValueKey<String>('reg_state_poll_ready_card'),
          decoration: BoxDecoration(
            color: semantic.systemSuccessTeal.tintSurface,
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(color: semantic.systemSuccessTeal.foreground),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BalancedCjkLabel(
                  '默认账本初始化就绪 (poll_ready)',
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.systemSuccessTeal.foreground,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  '已绑定默认分组：${state.hydratedBootstrap?.activeGroup.groupName ?? ""}',
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.primaryInk,
                  ),
                ),
              ],
            ),
          ),
        );

      case RegistrationFsmPhase.pollTimeout:
        return DecoratedBox(
          key: const ValueKey<String>('reg_state_poll_timeout_card'),
          decoration: BoxDecoration(
            color: semantic.pendingAmber.tintSurface,
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(color: semantic.pendingAmber.foreground),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BalancedCjkLabel(
                  '默认账本初始化轮询超时 (poll_timeout)',
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.pendingAmber.foreground,
                  ),
                ),
                const SizedBox(height: 8.0),
                Text(
                  '已完成 6 拍累计 5.25 秒退避轮询，服务端默认组仍在异步创建中。点击下方主按钮仅重新轮询默认分组（绝不重发注册请求）。',
                  style: TextStyle(
                    fontSize: 12.0,
                    height: 1.4,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 12.0),
                HigButton(
                  key: const ValueKey<String>('reg_poll_retry_btn'),
                  label: '手动重试默认账本轮询',
                  isBlindHighFrequency: true,
                  expandFullWidth: true,
                  onPressed: cubit.retryDefaultGroupPollingOnly,
                ),
                const SizedBox(height: 8.0),
                HigButton(
                  key: const ValueKey<String>('reg_poll_cancel_to_login_btn'),
                  label: '取消并带账号回登录',
                  variant: HigButtonVariant.secondary,
                  expandFullWidth: true,
                  onPressed: cubit.cancelPollingAndReturnToLogin,
                ),
              ],
            ),
          ),
        );

      case RegistrationFsmPhase.formEditing:
      case RegistrationFsmPhase.submitting:
        return _buildRegisterFormFields(
          state: state,
          cubit: cubit,
          semantic: semantic,
          surfaces: surfaces,
        );
    }
  }

  Widget _buildRegisterFormFields({
    required AuthOnboardingState state,
    required AuthOnboardingCubit cubit,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final bool isSubmitting =
        state.registrationPhase == RegistrationFsmPhase.submitting;

    return Column(
      key: const ValueKey<String>('view_1_3_register_form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          key: const ValueKey<String>('reg_username_field'),
          controller: _regUserCtrl,
          focusNode: _regUserFocusNode,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !isSubmitting,
          onChanged: _scheduleUsernameRepeatCheck,
          style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
          decoration: InputDecoration(
            labelText: '用户名（必填 · 自动实时查重）',
            hintText: '输入唯一登录用户名',
            hintMaxLines: 2,
            filled: true,
            fillColor: surfaces.insetSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: surfaces.inputBorder),
            ),
          ),
        ),
        if (state.checkedUsername != null &&
            state.checkedUsername == _regUserCtrl.text.trim()) ...<Widget>[
          const SizedBox(height: 4.0),
          Text(
            state.isUsernameRepeated
                ? '用户名 "${state.checkedUsername}" 已被占用'
                : '用户名 "${state.checkedUsername}" 可用',
            key: const ValueKey<String>('reg_username_repeat_hint'),
            style: TextStyle(
              fontSize: 12.0,
              fontWeight: FontWeight.w600,
              color: state.isUsernameRepeated
                  ? semantic.dangerCrimson.foreground
                  : semantic.systemSuccessTeal.foreground,
            ),
          ),
        ],
        const SizedBox(height: 10.0),
        TextField(
          key: const ValueKey<String>('reg_nickname_field'),
          controller: _regNickCtrl,
          enabled: !isSubmitting,
          style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
          decoration: InputDecoration(
            labelText: '昵称（必填，<= 32 字）',
            hintText: '输入显示昵称',
            hintMaxLines: 2,
            filled: true,
            fillColor: surfaces.insetSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: surfaces.inputBorder),
            ),
          ),
        ),
        const SizedBox(height: 10.0),
        Text(
          '注册角色 (roleId)',
          style: TextStyle(
            fontSize: 12.0,
            fontWeight: FontWeight.w600,
            color: surfaces.mutedInk,
          ),
        ),
        const SizedBox(height: 6.0),
        Wrap(
          key: const ValueKey<String>('reg_role_selector_wrap'),
          spacing: 8.0,
          runSpacing: 8.0,
          children: state.allowRegisterRoles.isEmpty
              ? <Widget>[
                  Text(
                    '暂无可选角色或正在加载角色选项',
                    style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                  ),
                ]
              : state.allowRegisterRoles
                  .map(
                    (RoleDto r) => HigActionChip(
                      key: ValueKey<String>('reg_role_chip_${r.roleId}'),
                      label: r.roleName.isEmpty ? '角色 ${r.roleId}' : r.roleName,
                      selected: state.selectedRegisterRoleId == r.roleId,
                      onTap: isSubmitting
                          ? null
                          : () => cubit.selectRegisterRole(r.roleId),
                    ),
                  )
                  .toList(growable: false),
        ),
        const SizedBox(height: 10.0),
        TextField(
          key: const ValueKey<String>('reg_password_field'),
          controller: _regPwdCtrl,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !isSubmitting,
          style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
          decoration: InputDecoration(
            labelText: '登录密码（6~50 位）',
            hintText: '输入 6~50 位密码',
            hintMaxLines: 2,
            filled: true,
            fillColor: surfaces.insetSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: surfaces.inputBorder),
            ),
          ),
        ),
        const SizedBox(height: 10.0),
        TextField(
          key: const ValueKey<String>('reg_confirm_password_field'),
          controller: _regConfirmPwdCtrl,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !isSubmitting,
          style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
          decoration: InputDecoration(
            labelText: '确认登录密码',
            hintText: '再次输入相同密码',
            hintMaxLines: 2,
            filled: true,
            fillColor: surfaces.insetSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: surfaces.inputBorder),
            ),
          ),
        ),
        const SizedBox(height: 10.0),
        TextField(
          key: const ValueKey<String>('reg_phone_field'),
          controller: _regPhoneCtrl,
          keyboardType: TextInputType.phone,
          enabled: !isSubmitting,
          style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
          decoration: InputDecoration(
            labelText: '手机号码（选填，<= 18 位）',
            hintText: '选填手机号',
            hintMaxLines: 2,
            filled: true,
            fillColor: surfaces.insetSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: surfaces.inputBorder),
            ),
          ),
        ),
        const SizedBox(height: 10.0),
        TextField(
          key: const ValueKey<String>('reg_email_field'),
          controller: _regEmailCtrl,
          keyboardType: TextInputType.emailAddress,
          enabled: !isSubmitting,
          style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
          decoration: InputDecoration(
            labelText: '电子邮箱（选填，<= 128 字）',
            hintText: '选填邮箱，例如 user@example.com',
            hintMaxLines: 2,
            filled: true,
            fillColor: surfaces.insetSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: surfaces.inputBorder),
            ),
          ),
        ),
        const SizedBox(height: 10.0),
        Text(
          '性别（选填）',
          style: TextStyle(
            fontSize: 12.0,
            fontWeight: FontWeight.w600,
            color: surfaces.mutedInk,
          ),
        ),
        const SizedBox(height: 6.0),
        Wrap(
          key: const ValueKey<String>('reg_sex_selector_wrap'),
          spacing: 8.0,
          runSpacing: 8.0,
          children: <(int, String)>[(0, '未指定'), (1, '男'), (2, '女')]
              .map(
                ((int, String) item) => HigActionChip(
                  key: ValueKey<String>('reg_sex_chip_${item.$1}'),
                  label: item.$2,
                  selected: _selectedSex == item.$1,
                  onTap: isSubmitting
                      ? null
                      : () => setState(() => _selectedSex = item.$1),
                ),
              )
              .toList(growable: false),
        ),
        if (state.isCaptchaRequired) ...<Widget>[
          const SizedBox(height: 10.0),
          _buildConditionalCaptchaSection(
            fieldKey: const ValueKey<String>('reg_captcha_field'),
            refreshBtnKey: const ValueKey<String>('reg_captcha_refresh_btn'),
            controller: _regCaptchaCtrl,
            state: state,
            cubit: cubit,
            semantic: semantic,
            surfaces: surfaces,
          ),
        ],
        const SizedBox(height: 14.0),
        HigButton(
          key: const ValueKey<String>('reg_submit_btn'),
          label: isSubmitting ? '正在提交注册' : '提交注册',
          isBlindHighFrequency: true,
          expandFullWidth: true,
          onPressed: (isSubmitting || state.isUsernameRepeated)
              ? null
              : () => cubit.submitSelfRegistration(
                    username: _regUserCtrl.text,
                    nickname: _regNickCtrl.text,
                    roleId: state.selectedRegisterRoleId,
                    plainPassword: _regPwdCtrl.text,
                    confirmPassword: _regConfirmPwdCtrl.text,
                    phoneNumber: _regPhoneCtrl.text,
                    email: _regEmailCtrl.text,
                    sex: _selectedSex,
                    captchaCode: _regCaptchaCtrl.text,
                  ),
        ),
      ],
    );
  }

  Widget _buildConditionalCaptchaSection({
    required Key fieldKey,
    required Key refreshBtnKey,
    required TextEditingController controller,
    required AuthOnboardingState state,
    required AuthOnboardingCubit cubit,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final Uint8List? decodedBytes = state.captcha?.tryDecodeImageBytes();
    final bool canRenderRaster =
        CaptchaDto.isSupportedRasterImageBytes(decodedBytes);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          key: fieldKey,
          controller: controller,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => setState(() {}),
          style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
          decoration: InputDecoration(
            labelText: '图形验证码（单次核销）',
            hintText: '输入下方图形验证码',
            hintMaxLines: 2,
            filled: true,
            fillColor: surfaces.insetSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: surfaces.inputBorder),
            ),
          ),
        ),
        const SizedBox(height: 8.0),
        Wrap(
          spacing: 10.0,
          runSpacing: 8.0,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            DecoratedBox(
              key: const ValueKey<String>('auth_captcha_preview_box'),
              decoration: BoxDecoration(
                color: surfaces.insetSurface,
                borderRadius: BorderRadius.circular(10.0),
                border: Border.all(color: surfaces.cardDivider),
              ),
              child: SizedBox(
                width: 132.0,
                height: 44.0,
                child: canRenderRaster
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(9.0),
                        child: Image.memory(
                          decodedBytes!,
                          fit: BoxFit.contain,
                        ),
                      )
                    : Center(
                        child: Text(
                          state.captcha == null
                              ? '待拉取验证码'
                              : '验证码已就绪 (${state.captcha!.captchaCodeKey})',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.0,
                            fontWeight: FontWeight.w600,
                            color: surfaces.secondaryInk,
                          ),
                        ),
                      ),
              ),
            ),
            HigButton(
              key: refreshBtnKey,
              label: state.isCaptchaInCooldown
                  ? '冷却 ${state.captchaCooldownSeconds}s'
                  : (state.isLoadingCaptcha ? '刷新中' : '刷新验证码'),
              variant: HigButtonVariant.secondary,
              onPressed: (state.isCaptchaInCooldown || state.isLoadingCaptcha)
                  ? null
                  : cubit.refreshCaptcha,
            ),
          ],
        ),
      ],
    );
  }
}

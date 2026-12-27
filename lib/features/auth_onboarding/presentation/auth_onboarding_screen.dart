import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/auth_onboarding/application/auth_onboarding_cubit.dart';
import 'package:fortuneboot/features/auth_onboarding/data/auth_onboarding_api_service.dart';
import 'package:fortuneboot/features/auth_onboarding/data/server_history_store.dart';

/// Views 1.1 ~ 1.3 首次服务器连接、账号登录与自助注册果味单页流（`UI-P6A` 重塑：拆分三段混排滑轨、全面无框分组输入、3.0x 零溢出）。
///
/// 【工程约束 / 防误报】
/// - 未完成服务器连接探测前，首屏仅展示纯粹的「连接好记服务器」单页，不混排未激活的登录/注册滑轨；
/// - 握手通过后平滑进入「账号登录」视图（右上提供轻量「切换服务器」，主按钮下方提供文字链「还没有账号？立即注册」，注册页底部提供「已有账号？返回登录」）；
/// - 全量输入框采用 `HigGroupedSectionCard` + `HigCupertinoTextFieldRow` 无框固定标签布局，零 `OutlineInputBorder`、零浮动标签叠印重影。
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

  bool _isRedundantConnectedNotice(AuthOnboardingState state) {
    final String? notice = state.statusNotice;
    if (notice == null || notice.isEmpty) {
      return false;
    }
    if (state.viewStep != AuthOnboardingViewStep.login ||
        state.stage1Report == null) {
      return false;
    }
    return notice.startsWith('服务器连接成功');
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
        final bool showTopStatusBanner = state.statusNotice != null &&
            state.statusNotice!.isNotEmpty &&
            !_isRedundantConnectedNotice(state);

        return Scaffold(
          key: const ValueKey<String>('auth_onboarding_screen_root'),
          backgroundColor: surfaces.groupedCanvas,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 24.0,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _buildStageHeader(
                        state: state,
                        cubit: cubit,
                        semantic: semantic,
                        surfaces: surfaces,
                        textStyles: textStyles,
                      ),
                      if (showTopStatusBanner) ...<Widget>[
                        const SizedBox(height: 12.0),
                        DecoratedBox(
                          key: const ValueKey<String>('auth_status_banner'),
                          decoration: BoxDecoration(
                            color: semantic.systemSuccessTeal.tintSurface,
                            borderRadius: BorderRadius.circular(14.0),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Text(
                              state.statusNotice!,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: semantic.systemSuccessTeal.foreground,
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
                            borderRadius: BorderRadius.circular(14.0),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Text(
                              state.errorMessage!,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: semantic.dangerCrimson.foreground,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18.0),
                      switch (state.viewStep) {
                        AuthOnboardingViewStep.serverConnection =>
                          _buildView11ServerConnection(
                            state: state,
                            cubit: cubit,
                            semantic: semantic,
                            surfaces: surfaces,
                          ),
                        AuthOnboardingViewStep.login => _buildView12RsaLogin(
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
        );
      },
    );
  }

  Widget _buildStageHeader({
    required AuthOnboardingState state,
    required AuthOnboardingCubit cubit,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    final String stepTitle = switch (state.viewStep) {
      AuthOnboardingViewStep.serverConnection => '连接好记服务器',
      AuthOnboardingViewStep.login => '账号登录',
      AuthOnboardingViewStep.register => '注册新账号',
    };
    final String stepSubtitle = switch (state.viewStep) {
      AuthOnboardingViewStep.serverConnection =>
        '输入您的私有服务器 HTTPS 地址，开启加密账本同步',
      AuthOnboardingViewStep.login => '密码全程加密传输，保护个人与家庭账本隐私',
      AuthOnboardingViewStep.register => '创建账号后将自动为您准备好默认分组与账本',
    };
    final bool canSwitchServer =
        state.viewStep != AuthOnboardingViewStep.serverConnection;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12.0,
          runSpacing: 6.0,
          children: <Widget>[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                HigSquircleIconBadge(
                  icon: switch (state.viewStep) {
                    AuthOnboardingViewStep.serverConnection =>
                      Icons.dns_rounded,
                    AuthOnboardingViewStep.login => Icons.lock_outline_rounded,
                    AuthOnboardingViewStep.register =>
                      Icons.person_add_alt_1_rounded,
                  },
                  dimension: 34.0,
                  iconSize: 19.0,
                ),
                const SizedBox(width: 10.0),
                Flexible(
                  child: BalancedCjkLabel(
                    stepTitle,
                    style: textStyles.pageTitleH2(color: surfaces.headlineInk),
                  ),
                ),
              ],
            ),
            if (canSwitchServer)
              HigTouchTarget(
                key: const ValueKey<String>('auth_switch_server_btn'),
                semanticsLabel: '切换服务器',
                onTap: cubit.navigateToServerConnection,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.0,
                    vertical: 8.0,
                  ),
                  child: BalancedCjkLabel(
                    '切换服务器',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: semantic.focusBlue.foreground,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6.0),
        Text(
          stepSubtitle,
          style: TextStyle(
            fontSize: 13.0,
            height: 1.38,
            color: surfaces.secondaryInk,
          ),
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
        HigGroupedSectionCard(
          child: Column(
            children: <Widget>[
              HigCupertinoTextFieldRow(
                textFieldKey:
                    const ValueKey<String>('auth_endpoint_url_field'),
                controller: _urlCtrl,
                label: '服务器地址',
                hintText: 'https://192.168.1.10:8443',
                keyboardType: TextInputType.url,
                autocorrect: false,
                enableSuggestions: false,
                onChanged: (String val) =>
                    cubit.updateEndpointInput(val, apiPrefix: _prefixCtrl.text),
              ),
              const HigInsetHairline(
                indent: HigCupertinoMetrics.plainRowHairlineIndent,
              ),
              HigCupertinoTextFieldRow(
                textFieldKey: const ValueKey<String>('auth_api_prefix_field'),
                controller: _prefixCtrl,
                label: '路径前缀',
                hintText: '选填，留空自动识别',
                autocorrect: false,
                enableSuggestions: false,
                onChanged: (String val) =>
                    cubit.updateEndpointInput(_urlCtrl.text, apiPrefix: val),
              ),
            ],
          ),
        ),
        if (suggestion != null) ...<Widget>[
          const SizedBox(height: 12.0),
          DecoratedBox(
            key: const ValueKey<String>('auth_plain_http_intercept_card'),
            decoration: BoxDecoration(
              color: semantic.pendingAmber.tintSurface,
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(color: semantic.pendingAmber.foreground),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    '为保护账本数据安全，已阻止未加密的 HTTP 地址：${suggestion.offendingHttpInput}',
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
        const SizedBox(height: 16.0),
        HigButton(
          key: const ValueKey<String>('auth_probe_connect_btn'),
          label: state.isProbingServer ? '正在连接并检测服务器…' : '连接服务器',
          isBlindHighFrequency: true,
          expandFullWidth: true,
          onPressed: state.isProbingServer
              ? null
              : () => cubit.connectAndProbeServer(
                    overrideUrl: _urlCtrl.text,
                    overrideApiPrefix: _prefixCtrl.text,
                  ),
        ),
        const SizedBox(height: 6.0),
        Center(
          child: HigTouchTarget(
            key: const ValueKey<String>('auth_open_handshake_modal_btn'),
            semanticsLabel: '首次连接安全确认',
            onTap: cubit.openHandshakeDetailModal,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 10.0,
              ),
              child: BalancedCjkLabel(
                '使用自签名证书？查看连接安全确认 ›',
                style: TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w600,
                  color: semantic.focusBlue.foreground,
                ),
              ),
            ),
          ),
        ),
        if (state.historyNodes.isNotEmpty) ...<Widget>[
          const HigGroupedSectionHeader('最近连接的服务器'),
          HigGroupedSectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0; i < state.historyNodes.length; i++) ...<Widget>[
                  if (i > 0)
                    const HigInsetHairline(
                      indent: HigCupertinoMetrics.plainRowHairlineIndent,
                    ),
                  HigCupertinoPressableRow(
                    rowKey: ValueKey<String>(
                      'history_node_${state.historyNodes[i].originId}',
                    ),
                    semanticsLabel:
                        '${state.historyNodes[i].baseUrl}${state.historyNodes[i].apiPrefix}',
                    onTap: () => cubit.connectAndProbeServer(
                      overrideUrl: state.historyNodes[i].baseUrl,
                      overrideApiPrefix: state.historyNodes[i].apiPrefix,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14.0,
                        vertical: 12.0,
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.history_rounded,
                            size: 18.0,
                            color: semantic.systemSuccessTeal.foreground,
                          ),
                          const SizedBox(width: 10.0),
                          Expanded(
                            child: Text(
                              '${state.historyNodes[i].baseUrl}${state.historyNodes[i].apiPrefix} (v${state.historyNodes[i].apiVersion})',
                              style: TextStyle(
                                fontSize: 13.0,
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
              ],
            ),
          ),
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
    final bool isRegClosed =
        report?.config.isRegistrationExplicitlyClosed ?? false;

    return Column(
      key: const ValueKey<String>('view_1_2_rsa_login'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (report != null) ...<Widget>[
          DecoratedBox(
            key: const ValueKey<String>('auth_connected_server_capsule'),
            decoration: BoxDecoration(
              color: semantic.systemSuccessTeal.tintSurface,
              borderRadius: BorderRadius.circular(14.0),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 10.0,
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.verified_user_outlined,
                    size: 16.0,
                    color: semantic.systemSuccessTeal.foreground,
                  ),
                  const SizedBox(width: 8.0),
                  Expanded(
                    child: Text(
                      '已连接 ${report.resolvedOrigin.baseUri}（v${report.apiVersion}）',
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color: semantic.systemSuccessTeal.foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14.0),
        ],
        HigGroupedSectionCard(
          child: Column(
            children: <Widget>[
              HigCupertinoTextFieldRow(
                textFieldKey:
                    const ValueKey<String>('auth_login_username_field'),
                controller: _loginUserCtrl,
                label: '用户名',
                hintText: '请输入账号用户名',
                autocorrect: false,
                enableSuggestions: false,
                enabled: !state.isLoggingIn,
                onChanged: (_) => setState(() {}),
              ),
              const HigInsetHairline(
                indent: HigCupertinoMetrics.plainRowHairlineIndent,
              ),
              HigCupertinoTextFieldRow(
                textFieldKey:
                    const ValueKey<String>('auth_login_password_field'),
                controller: _loginPwdCtrl,
                label: '登录密码',
                hintText: '请输入账号密码',
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                enabled: !state.isLoggingIn,
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
        ),
        if (state.isCaptchaRequired) ...<Widget>[
          const SizedBox(height: 12.0),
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
        const SizedBox(height: 16.0),
        HigButton(
          key: const ValueKey<String>('auth_login_submit_btn'),
          label: state.isLoggingIn ? '正在登录…' : '登录',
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
        if (isRegClosed)
          DecoratedBox(
            key: const ValueKey<String>('login_register_closed_notice'),
            decoration: BoxDecoration(
              color: surfaces.disabledContainer,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10.0),
              child: Text(
                '当前服务器未开放公开注册，请联系管理员开通账号',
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
          Center(
            child: HigTouchTarget(
              key: const ValueKey<String>('auth_go_register_link'),
              semanticsLabel: '还没有账号？立即注册',
              onTap: state.isLoggingIn ? null : cubit.navigateToRegister,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 10.0,
                ),
                child: BalancedCjkLabel(
                  '还没有账号？立即注册',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: semantic.focusBlue.foreground,
                  ),
                ),
              ),
            ),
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
        return HigGroupedSectionCard(
          key: const ValueKey<String>('reg_state_reg_closed_card'),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BalancedCjkLabel(
                  '当前服务器未开放公开注册',
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.disabledForeground,
                  ),
                ),
                const SizedBox(height: 8.0),
                Text(
                  '管理员已关闭公开注册入口，请联系服务器管理员为您创建账号。',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: surfaces.secondaryInk,
                  ),
                ),
                const SizedBox(height: 14.0),
                HigButton(
                  key: const ValueKey<String>('reg_closed_back_to_login_btn'),
                  label: '已有账号？返回登录',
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
                  '账号已创建，请前往登录页登录',
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.pendingAmber.foreground,
                  ),
                ),
                const SizedBox(height: 8.0),
                Text(
                  '账号 "${state.lastRegisteredUsername}" 已注册成功，请点击下方按钮返回登录页完成首次登录。',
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
                  '正在为您准备默认分组与账本…',
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.focusBlue.foreground,
                  ),
                ),
                const SizedBox(height: 8.0),
                Text(
                  '正在同步账本空间（第 ${state.currentPollBeat} / 6 次检查）…',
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
                  '默认账本已准备就绪',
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
                  '默认账本仍在准备中',
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.pendingAmber.foreground,
                  ),
                ),
                const SizedBox(height: 8.0),
                Text(
                  '服务器仍在为您准备默认分组与账本。点击下方按钮可再次检查进度，不会重复提交注册。',
                  style: TextStyle(
                    fontSize: 12.0,
                    height: 1.4,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 12.0),
                HigButton(
                  key: const ValueKey<String>('reg_poll_retry_btn'),
                  label: '重新检查准备进度',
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
    // 当服务端仅开放唯一 1 个注册角色时，已在 Cubit 默认选中，直接隐藏冗余单选栏；>= 2 个角色时正常展示。
    final bool showRoleSelector = state.allowRegisterRoles.length != 1;
    final int? effectiveRoleId = state.selectedRegisterRoleId ??
        (state.allowRegisterRoles.isNotEmpty
            ? state.allowRegisterRoles.first.roleId
            : null);

    return Column(
      key: const ValueKey<String>('view_1_3_register_form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        HigGroupedSectionCard(
          child: Column(
            children: <Widget>[
              HigCupertinoTextFieldRow(
                textFieldKey: const ValueKey<String>('reg_username_field'),
                controller: _regUserCtrl,
                focusNode: _regUserFocusNode,
                label: '用户名',
                hintText: '必填，用于登录',
                autocorrect: false,
                enableSuggestions: false,
                enabled: !isSubmitting,
                onChanged: _scheduleUsernameRepeatCheck,
              ),
              const HigInsetHairline(
                indent: HigCupertinoMetrics.plainRowHairlineIndent,
              ),
              HigCupertinoTextFieldRow(
                textFieldKey: const ValueKey<String>('reg_nickname_field'),
                controller: _regNickCtrl,
                label: '显示昵称',
                hintText: '必填，账本内展示名称',
                enabled: !isSubmitting,
              ),
              const HigInsetHairline(
                indent: HigCupertinoMetrics.plainRowHairlineIndent,
              ),
              HigCupertinoTextFieldRow(
                textFieldKey: const ValueKey<String>('reg_password_field'),
                controller: _regPwdCtrl,
                label: '登录密码',
                hintText: '请输入 6~50 位密码',
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                enabled: !isSubmitting,
              ),
              const HigInsetHairline(
                indent: HigCupertinoMetrics.plainRowHairlineIndent,
              ),
              HigCupertinoTextFieldRow(
                textFieldKey:
                    const ValueKey<String>('reg_confirm_password_field'),
                controller: _regConfirmPwdCtrl,
                label: '确认密码',
                hintText: '请再次输入相同密码',
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                enabled: !isSubmitting,
              ),
            ],
          ),
        ),
        if (state.checkedUsername != null &&
            state.checkedUsername == _regUserCtrl.text.trim()) ...<Widget>[
          const SizedBox(height: 6.0),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6.0),
            child: Text(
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
          ),
        ],
        if (showRoleSelector) ...<Widget>[
          const HigGroupedSectionHeader('账号类型'),
          if (state.allowRegisterRoles.length <= 6)
            Wrap(
              key: const ValueKey<String>('reg_role_selector_wrap'),
              spacing: 8.0,
              runSpacing: 8.0,
              children: state.allowRegisterRoles.isEmpty
                  ? <Widget>[
                      Text(
                        '正在加载账号类型…',
                        style: TextStyle(
                          fontSize: 12.0,
                          color: surfaces.mutedInk,
                        ),
                      ),
                    ]
                  : state.allowRegisterRoles
                      .map(
                        (RoleDto r) => HigActionChip(
                          key: ValueKey<String>('reg_role_chip_${r.roleId}'),
                          label: _friendlyRoleDisplayName(r.roleName),
                          selected: effectiveRoleId == r.roleId,
                          onTap: isSubmitting
                              ? null
                              : () => cubit.selectRegisterRole(r.roleId),
                        ),
                      )
                      .toList(growable: false),
            )
          else
            FbPickerSummaryRow(
              key: const ValueKey<String>('reg_role_picker_row'),
              leadingIcon: Icons.badge_outlined,
              label: '账号类型',
              summaryText: () {
                for (final RoleDto r in state.allowRegisterRoles) {
                  if (r.roleId == effectiveRoleId) {
                    return _friendlyRoleDisplayName(r.roleName);
                  }
                }
                return '请选择账号类型';
              }(),
              isPlaceholder: effectiveRoleId == null,
              enabled: !isSubmitting,
              onTap: isSubmitting
                  ? null
                  : () async {
                      final Set<int>? picked =
                          await FbSearchablePickerSheet.show<int>(
                        context: context,
                        title: '选择账号类型',
                        searchHint: '搜索类型名称',
                        options: <FbPickerOption<int>>[
                          for (final RoleDto r in state.allowRegisterRoles)
                            FbPickerOption<int>(
                              value: r.roleId,
                              label: _friendlyRoleDisplayName(r.roleName),
                              searchKeywords: <String>[r.roleName],
                              optionKey:
                                  ValueKey<String>('reg_role_chip_${r.roleId}'),
                            ),
                        ],
                        initialSelected: effectiveRoleId == null
                            ? const <int>{}
                            : <int>{effectiveRoleId},
                      );
                      if (picked != null && picked.isNotEmpty) {
                        cubit.selectRegisterRole(picked.first);
                      }
                    },
            ),
        ],
        const HigGroupedSectionHeader('选填联系资料'),
        HigGroupedSectionCard(
          child: Column(
            children: <Widget>[
              HigCupertinoTextFieldRow(
                textFieldKey: const ValueKey<String>('reg_phone_field'),
                controller: _regPhoneCtrl,
                label: '手机号码',
                hintText: '选填',
                keyboardType: TextInputType.phone,
                enabled: !isSubmitting,
              ),
              const HigInsetHairline(
                indent: HigCupertinoMetrics.plainRowHairlineIndent,
              ),
              HigCupertinoTextFieldRow(
                textFieldKey: const ValueKey<String>('reg_email_field'),
                controller: _regEmailCtrl,
                label: '电子邮箱',
                hintText: '选填，如 user@example.com',
                keyboardType: TextInputType.emailAddress,
                enabled: !isSubmitting,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12.0),
        HigSegmentedControl<int>(
          key: const ValueKey<String>('reg_sex_selector_wrap'),
          selectedValue: _selectedSex,
          onChanged: (int val) {
            if (!isSubmitting) {
              setState(() => _selectedSex = val);
            }
          },
          items: <(int, String)>[(0, '性别：保密'), (1, '男'), (2, '女')]
              .map(
                ((int, String) item) => HigSegmentItem<int>(
                  value: item.$1,
                  itemKey: ValueKey<String>('reg_sex_chip_${item.$1}'),
                  label: item.$2,
                  enabled: !isSubmitting,
                ),
              )
              .toList(growable: false),
        ),
        if (state.isCaptchaRequired) ...<Widget>[
          const SizedBox(height: 12.0),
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
        const SizedBox(height: 16.0),
        HigButton(
          key: const ValueKey<String>('reg_submit_btn'),
          label: isSubmitting ? '正在提交注册…' : '创建账号',
          isBlindHighFrequency: true,
          expandFullWidth: true,
          onPressed: (isSubmitting || state.isUsernameRepeated)
              ? null
              : () => cubit.submitSelfRegistration(
                    username: _regUserCtrl.text,
                    nickname: _regNickCtrl.text,
                    roleId: effectiveRoleId,
                    plainPassword: _regPwdCtrl.text,
                    confirmPassword: _regConfirmPwdCtrl.text,
                    phoneNumber: _regPhoneCtrl.text,
                    email: _regEmailCtrl.text,
                    sex: _selectedSex,
                    captchaCode: _regCaptchaCtrl.text,
                  ),
        ),
        const SizedBox(height: 8.0),
        Center(
          child: HigTouchTarget(
            key: const ValueKey<String>('auth_back_to_login_link'),
            semanticsLabel: '已有账号？返回登录',
            onTap: isSubmitting ? null : () => cubit.navigateToLogin(),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 10.0,
              ),
              child: BalancedCjkLabel(
                '已有账号？返回登录',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: semantic.focusBlue.foreground,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  static String _friendlyRoleDisplayName(String raw) {
    final String clean = raw.trim();
    if (clean.isEmpty || clean == '普通角色' || clean.toLowerCase() == 'common') {
      return '标准成员';
    }
    return clean;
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
    final bool canRefresh =
        !state.isCaptchaInCooldown && !state.isLoadingCaptcha;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        HigGroupedSectionCard(
          child: HigCupertinoTextFieldRow(
            textFieldKey: fieldKey,
            controller: controller,
            label: '验证码',
            hintText: '请输入下方图形验证码',
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(height: 8.0),
        Wrap(
          spacing: 10.0,
          runSpacing: 8.0,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            FbCaptchaImageBox(
              key: const ValueKey<String>('auth_captcha_preview_box'),
              rawImagePayload: state.captcha?.captchaCodeImg ?? '',
              isEmptyState:
                  (state.captcha?.captchaCodeImg ?? '').trim().isEmpty,
              emptyLabel: state.isLoadingCaptcha ? '加载验证码…' : '点击获取验证码',
              onTapRefresh: canRefresh ? cubit.refreshCaptcha : null,
            ),
            HigButton(
              key: refreshBtnKey,
              label: state.isCaptchaInCooldown
                  ? '冷却 ${state.captchaCooldownSeconds}s'
                  : (state.isLoadingCaptcha ? '刷新中…' : '换一张'),
              variant: HigButtonVariant.secondary,
              onPressed: canRefresh ? cubit.refreshCaptcha : null,
            ),
          ],
        ),
      ],
    );
  }
}

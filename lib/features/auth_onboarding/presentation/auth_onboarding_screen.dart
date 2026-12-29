import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/auth_onboarding/application/auth_onboarding_cubit.dart';
import 'package:fortuneboot/features/auth_onboarding/data/auth_onboarding_api_service.dart';
import 'package:fortuneboot/features/auth_onboarding/data/server_history_store.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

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
  bool _obscureLoginPassword = true;
  int _lastAppliedCredentialRevision = -1;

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
    if (_lastAppliedCredentialRevision != s.savedCredentialRevision) {
      _lastAppliedCredentialRevision = s.savedCredentialRevision;
      _loginUserCtrl.text = s.prefilledLoginUsername;
      _loginPwdCtrl.text = s.prefilledLoginPassword;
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
          prev.prefilledLoginPassword != curr.prefilledLoginPassword ||
          prev.savedCredentialRevision != curr.savedCredentialRevision ||
          prev.viewStep != curr.viewStep,
      listener: (BuildContext context, AuthOnboardingState state) {
        if (_urlCtrl.text != state.endpointUrlInput) {
          _urlCtrl.text = state.endpointUrlInput;
        }
        if (_prefixCtrl.text != state.apiPrefixInput) {
          _prefixCtrl.text = state.apiPrefixInput;
        }
        if (_lastAppliedCredentialRevision != state.savedCredentialRevision) {
          _lastAppliedCredentialRevision = state.savedCredentialRevision;
          if (_loginUserCtrl.text != state.prefilledLoginUsername) {
            _loginUserCtrl.text = state.prefilledLoginUsername;
          }
          if (_loginPwdCtrl.text != state.prefilledLoginPassword) {
            _loginPwdCtrl.text = state.prefilledLoginPassword;
          }
          setState(() {});
        } else if (state.prefilledLoginUsername.isNotEmpty &&
            _loginUserCtrl.text != state.prefilledLoginUsername) {
          _loginUserCtrl.text = state.prefilledLoginUsername;
          setState(() {});
        }
        if (state.viewStep == AuthOnboardingViewStep.login) {
          _loginCaptchaCtrl.clear();
        }
      },
      builder: (BuildContext context, AuthOnboardingState state) {
        final bool showTopStatusBanner = state.statusNotice != null &&
            state.statusNotice!.isNotEmpty &&
            !_isRedundantConnectedNotice(state);
        final MediaQueryData mq = MediaQuery.of(context);

        return Scaffold(
          key: const ValueKey<String>('auth_onboarding_screen_root'),
          backgroundColor: surfaces.groupedCanvas,
          body: Padding(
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
                  vertical: 24.0,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (state.isAddingAdditionalAccount) ...<Widget>[
                        Align(
                          alignment: Alignment.centerLeft,
                          child: HigTouchTarget(
                            key: const ValueKey<String>(
                              'auth_return_to_active_book_btn',
                            ),
                            semanticsLabel: context.t(
                              'auth_onboarding.return_to_active_book_btn',
                            ),
                            onTap: cubit.cancelAddAdditionalAccountFlow,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4.0,
                                vertical: 8.0,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    Icons.chevron_left_rounded,
                                    size: 22.0,
                                    color: semantic.focusBlue.foreground,
                                  ),
                                  const SizedBox(width: 2.0),
                                  BalancedCjkLabel(
                                    context.t(
                                      'auth_onboarding.return_to_active_book_btn',
                                    ),
                                    style: TextStyle(
                                      fontSize: 15.0,
                                      fontWeight: FontWeight.w600,
                                      color: semantic.focusBlue.foreground,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6.0),
                        DecoratedBox(
                          key: const ValueKey<String>('auth_adding_account_banner'),
                          decoration: BoxDecoration(
                            color: semantic.focusBlue.tintSurface,
                            borderRadius: BorderRadius.circular(12.0),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12.0,
                              vertical: 9.0,
                            ),
                            child: Text(
                              context.t('auth_onboarding.adding_account_banner'),
                              style: TextStyle(
                                fontSize: 12.0,
                                height: 1.35,
                                color: semantic.focusBlue.foreground,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12.0),
                      ],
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
                              context.trMsg(state.statusNotice!),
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
                              context.trMsg(state.errorMessage!),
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
      AuthOnboardingViewStep.serverConnection =>
        context.t('auth_onboarding.s_77e6dc33'),
      AuthOnboardingViewStep.login => context.t('auth_onboarding.s_c29fe806'),
      AuthOnboardingViewStep.register => context.t('auth_onboarding.s_d8ad34f0'),
    };
    final String stepSubtitle = switch (state.viewStep) {
      AuthOnboardingViewStep.serverConnection => context.t('auth_onboarding.s_c2d57fbc'),
      AuthOnboardingViewStep.login => context.t('auth_onboarding.s_287e5693'),
      AuthOnboardingViewStep.register => context.t('auth_onboarding.s_a4163dad'),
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
                semanticsLabel: context.t('auth_onboarding.s_7d9f6847'),
                onTap: cubit.navigateToServerConnection,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.0,
                    vertical: 8.0,
                  ),
                  child: BalancedCjkLabel(
                    context.t('auth_onboarding.s_7d9f6847'),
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
                label: context.t('auth_onboarding.s_3a1eeed3'),
                hintText: AuthOnboardingCubit.officialDemoServerUrl,
                keyboardType: TextInputType.url,
                autocorrect: false,
                enableSuggestions: false,
                trailing: HigTouchTarget(
                  key: const ValueKey<String>('auth_endpoint_qr_scan_icon_btn'),
                  semanticsLabel:
                      context.t('auth_onboarding.qr_scan_icon_tooltip'),
                  onTap: (state.isProbingServer || state.isScanningQr)
                      ? null
                      : () => unawaited(cubit.scanAndPairServerFromQr()),
                  child: Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 20.0,
                    color: semantic.focusBlue.foreground,
                  ),
                ),
                onChanged: (String val) =>
                    cubit.updateEndpointInput(val, apiPrefix: _prefixCtrl.text),
              ),
              const HigInsetHairline(
                indent: HigCupertinoMetrics.plainRowHairlineIndent,
              ),
              HigCupertinoTextFieldRow(
                textFieldKey: const ValueKey<String>('auth_api_prefix_field'),
                controller: _prefixCtrl,
                label: context.t('auth_onboarding.s_d021e046'),
                hintText: context.t('auth_onboarding.s_2260a86b'),
                autocorrect: false,
                enableSuggestions: false,
                onChanged: (String val) =>
                    cubit.updateEndpointInput(_urlCtrl.text, apiPrefix: val),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10.0),
        HigGroupedSectionCard(
          squircleRadius: 14.0,
          child: HigCupertinoPressableRow(
            rowKey: const ValueKey<String>('auth_connect_official_demo_btn'),
            semanticsLabel: context.t('auth_onboarding.s_59b57cff'),
            onTap: state.isProbingServer
                ? null
                : () {
                    _urlCtrl.text = AuthOnboardingCubit.officialDemoServerUrl;
                    _prefixCtrl.text = '';
                    unawaited(cubit.connectOfficialDemoServer());
                  },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14.0,
                vertical: 11.0,
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.explore_outlined,
                    size: 18.0,
                    color: semantic.focusBlue.foreground,
                  ),
                  const SizedBox(width: 8.0),
                  Expanded(
                    child: Text(
                      context.t('auth_onboarding.s_1793d38d'),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: semantic.focusBlue.foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
                    context.t('auth_onboarding.s_72220086', <String, Object?>{'p0': suggestion.offendingHttpInput}),
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: semantic.pendingAmber.foreground,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  HigButton(
                    key: const ValueKey<String>('auth_switch_to_https_8443_btn'),
                    label: context.t('auth_onboarding.s_a3dfc9de', <String, Object?>{'p0': suggestion.suggestedHttps8443Url}),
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
          label: state.isProbingServer
              ? context.t('auth_onboarding.s_585a060e')
              : context.t('auth_onboarding.s_341be784'),
          isBlindHighFrequency: true,
          expandFullWidth: true,
          onPressed: (state.isProbingServer || state.isScanningQr)
              ? null
              : () => cubit.connectAndProbeServer(
                    overrideUrl: _urlCtrl.text,
                    overrideApiPrefix: _prefixCtrl.text,
                  ),
        ),
        const SizedBox(height: 10.0),
        HigButton(
          key: const ValueKey<String>('auth_qr_pair_server_btn'),
          label: context.t('auth_onboarding.qr_scan_pair_server_btn'),
          leadingIcon: Icons.qr_code_scanner_rounded,
          variant: HigButtonVariant.secondary,
          expandFullWidth: true,
          onPressed: (state.isProbingServer || state.isScanningQr)
              ? null
              : () => unawaited(cubit.scanAndPairServerFromQr()),
        ),
        if (state.showQrImageFallbackAction) ...<Widget>[
          const SizedBox(height: 8.0),
          HigButton(
            key: const ValueKey<String>('auth_qr_pick_image_fallback_btn'),
            label: context.t('auth_onboarding.qr_scan_pick_image_fallback_btn'),
            leadingIcon: Icons.photo_library_outlined,
            variant: HigButtonVariant.secondary,
            expandFullWidth: true,
            onPressed: (state.isProbingServer || state.isScanningQr)
                ? null
                : () => unawaited(cubit.pickQrImageAndPairServer()),
          ),
        ],
        const SizedBox(height: 6.0),
        Center(
          child: HigTouchTarget(
            key: const ValueKey<String>('auth_open_handshake_modal_btn'),
            semanticsLabel: context.t('auth_onboarding.s_0055425a'),
            onTap: cubit.openHandshakeDetailModal,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 10.0,
              ),
              child: BalancedCjkLabel(
                context.t('auth_onboarding.s_e5aa9f35'),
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
          HigGroupedSectionHeader(
            context.t('auth_onboarding.s_5beace51'),
          ),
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
                      context.t('auth_onboarding.s_a2080e7a', <String, Object?>{'p0': report.resolvedOrigin.baseUri, 'p1': report.apiVersion}),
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
        AutofillGroup(
          child: HigGroupedSectionCard(
            child: Column(
              children: <Widget>[
                HigCupertinoTextFieldRow(
                  textFieldKey:
                      const ValueKey<String>('auth_login_username_field'),
                  controller: _loginUserCtrl,
                  label: context.t('auth_onboarding.s_a95b352e'),
                  hintText: context.t('auth_onboarding.s_e0841594'),
                  autofillHints: const <String>[AutofillHints.username],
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
                  label: context.t('auth_onboarding.s_d723ac38'),
                  hintText: context.t('auth_onboarding.s_cb237e41'),
                  obscureText: _obscureLoginPassword,
                  autofillHints: const <String>[AutofillHints.password],
                  autocorrect: false,
                  enableSuggestions: false,
                  enabled: !state.isLoggingIn,
                  trailing: HigTouchTarget(
                    key: const ValueKey<String>(
                      'auth_login_password_visibility_btn',
                    ),
                    semanticsLabel: _obscureLoginPassword
                        ? context.t('auth_onboarding.login_password_show_tooltip')
                        : context.t('auth_onboarding.login_password_hide_tooltip'),
                    onTap: state.isLoggingIn
                        ? null
                        : () => setState(
                              () => _obscureLoginPassword = !_obscureLoginPassword,
                            ),
                    child: Icon(
                      _obscureLoginPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20.0,
                      color: surfaces.secondaryInk,
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const HigInsetHairline(
                  indent: HigCupertinoMetrics.plainRowHairlineIndent,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14.0,
                    vertical: 6.0,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: BalancedCjkLabel(
                          context.t(
                            'auth_onboarding.login_remember_credentials_label',
                          ),
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: surfaces.primaryInk,
                          ),
                        ),
                      ),
                      HigCupertinoSwitch(
                        key: const ValueKey<String>(
                          'auth_remember_credentials_switch',
                        ),
                        value: state.rememberLoginCredentials,
                        semanticsLabel: context.t(
                          'auth_onboarding.login_remember_credentials_label',
                        ),
                        onChanged: state.isLoggingIn
                            ? null
                            : (bool next) => unawaited(
                                  cubit.setRememberLoginCredentials(next),
                                ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
          label: state.isLoggingIn
              ? context.t('auth_onboarding.s_e1909e2d')
              : context.t('auth_onboarding.s_9e3c57c0'),
          isBlindHighFrequency: true,
          expandFullWidth: true,
          onPressed: (_canSubmitLogin(state))
              ? () async {
                  final bool ok = await cubit.submitRsaLogin(
                    username: _loginUserCtrl.text,
                    plainPassword: _loginPwdCtrl.text,
                    captchaCode: _loginCaptchaCtrl.text,
                    rememberCredentials: state.rememberLoginCredentials,
                  );
                  if (ok) {
                    TextInput.finishAutofillContext();
                  }
                }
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
                context.t('auth_onboarding.s_de27295c'),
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
              semanticsLabel: context.t('auth_onboarding.s_b83717e1'),
              onTap: state.isLoggingIn ? null : cubit.navigateToRegister,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 10.0,
                ),
                child: BalancedCjkLabel(
                  context.t('auth_onboarding.s_b83717e1'),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: semantic.focusBlue.foreground,
                  ),
                ),
              ),
            ),
          ),
        if (!state.isAddingAdditionalAccount &&
            state.savedMultiSessions.isNotEmpty) ...<Widget>[
          HigGroupedSectionHeader(
            context.t('auth_onboarding.quick_switch_saved_sessions_header'),
          ),
          HigGroupedSectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0;
                    i < state.savedMultiSessions.length;
                    i++) ...<Widget>[
                  if (i > 0)
                    const HigInsetHairline(
                      indent: HigCupertinoMetrics.plainRowHairlineIndent,
                    ),
                  HigCupertinoPressableRow(
                    rowKey: ValueKey<String>(
                      'login_quick_switch_session_${state.savedMultiSessions[i].profileId}',
                    ),
                    semanticsLabel:
                        '${state.savedMultiSessions[i].displayName} · ${state.savedMultiSessions[i].serverHostDisplay}',
                    onTap: state.isLoggingIn
                        ? null
                        : () => unawaited(
                              cubit.switchActiveSession(
                                state.savedMultiSessions[i],
                              ),
                            ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14.0,
                        vertical: 11.0,
                      ),
                      child: Row(
                        children: <Widget>[
                          const HigSquircleIconBadge(
                            icon: Icons.switch_account_rounded,
                          ),
                          const SizedBox(width: 10.0),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                BalancedCjkLabel(
                                  '${state.savedMultiSessions[i].displayName} · ${state.savedMultiSessions[i].serverHostDisplay}',
                                  style: TextStyle(
                                    fontSize: 13.0,
                                    fontWeight: FontWeight.w600,
                                    color: surfaces.primaryInk,
                                  ),
                                ),
                                if (state.savedMultiSessions[i]
                                        .groupName
                                        .isNotEmpty ||
                                    state.savedMultiSessions[i]
                                        .bookName
                                        .isNotEmpty)
                                  Text(
                                    '${state.savedMultiSessions[i].groupName}${state.savedMultiSessions[i].bookName.isNotEmpty ? " · ${state.savedMultiSessions[i].bookName}" : ""}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: surfaces.mutedInk,
                                    ),
                                  ),
                              ],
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
                  context.t('auth_onboarding.s_115cbf6e'),
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.disabledForeground,
                  ),
                ),
                const SizedBox(height: 8.0),
                Text(
                  context.t('auth_onboarding.s_3dbfff36'),
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: surfaces.secondaryInk,
                  ),
                ),
                const SizedBox(height: 14.0),
                HigButton(
                  key: const ValueKey<String>('reg_closed_back_to_login_btn'),
                  label: context.t('auth_onboarding.s_3b73fa57'),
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
                  context.t('auth_onboarding.s_d8a9d5b4'),
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.pendingAmber.foreground,
                  ),
                ),
                const SizedBox(height: 8.0),
                Text(
                  context.t('auth_onboarding.s_bf02624e', <String, Object?>{'p0': state.lastRegisteredUsername}),
                  style: TextStyle(
                    fontSize: 12.0,
                    height: 1.4,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 12.0),
                HigButton(
                  key: const ValueKey<String>('reg_autologin_fail_back_btn'),
                  label: context.t('auth_onboarding.s_f88ef610'),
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
                  context.t('auth_onboarding.s_e2948224'),
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.focusBlue.foreground,
                  ),
                ),
                const SizedBox(height: 8.0),
                Text(
                  context.t('auth_onboarding.s_7fd25fed', <String, Object?>{'p0': state.currentPollBeat}),
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 12.0),
                HigButton(
                  key: const ValueKey<String>('reg_poll_cancel_to_login_btn'),
                  label: context.t('auth_onboarding.s_089b16d7'),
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
                  context.t('auth_onboarding.s_82f26c2b'),
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.systemSuccessTeal.foreground,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  context.t('auth_onboarding.s_1eedcb2d', <String, Object?>{'p0': state.hydratedBootstrap?.activeGroup.groupName ?? ""}),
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
                  context.t('auth_onboarding.s_db144859'),
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.pendingAmber.foreground,
                  ),
                ),
                const SizedBox(height: 8.0),
                Text(
                  context.t('auth_onboarding.s_0f8f756b'),
                  style: TextStyle(
                    fontSize: 12.0,
                    height: 1.4,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 12.0),
                HigButton(
                  key: const ValueKey<String>('reg_poll_retry_btn'),
                  label: context.t('auth_onboarding.s_ade95c30'),
                  isBlindHighFrequency: true,
                  expandFullWidth: true,
                  onPressed: cubit.retryDefaultGroupPollingOnly,
                ),
                const SizedBox(height: 8.0),
                HigButton(
                  key: const ValueKey<String>('reg_poll_cancel_to_login_btn'),
                  label: context.t('auth_onboarding.s_089b16d7'),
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
                label: context.t('auth_onboarding.s_a95b352e'),
                hintText: context.t('auth_onboarding.s_4a57f501'),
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
                label: context.t('auth_onboarding.s_67efe55a'),
                hintText: context.t('auth_onboarding.s_aa6890a5'),
                enabled: !isSubmitting,
              ),
              const HigInsetHairline(
                indent: HigCupertinoMetrics.plainRowHairlineIndent,
              ),
              HigCupertinoTextFieldRow(
                textFieldKey: const ValueKey<String>('reg_password_field'),
                controller: _regPwdCtrl,
                label: context.t('auth_onboarding.s_d723ac38'),
                hintText: context.t('auth_onboarding.s_a9308091'),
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
                label: context.t('auth_onboarding.s_743df402'),
                hintText: context.t('auth_onboarding.s_c14381ee'),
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
                  ? context.t('auth_onboarding.s_617a36ee', <String, Object?>{'p0': state.checkedUsername})
                  : context.t('auth_onboarding.s_5e9a3252', <String, Object?>{'p0': state.checkedUsername}),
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
          HigGroupedSectionHeader(
            context.t('auth_onboarding.s_f24d7360'),
          ),
          if (state.allowRegisterRoles.length <= 6)
            Wrap(
              key: const ValueKey<String>('reg_role_selector_wrap'),
              spacing: 8.0,
              runSpacing: 8.0,
              children: state.allowRegisterRoles.isEmpty
                  ? <Widget>[
                      Text(
                        context.t('auth_onboarding.s_0f880273'),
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
                          label: _friendlyRoleDisplayName(context, r.roleName),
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
              label: context.t('auth_onboarding.s_f24d7360'),
              summaryText: () {
                for (final RoleDto r in state.allowRegisterRoles) {
                  if (r.roleId == effectiveRoleId) {
                    return _friendlyRoleDisplayName(context, r.roleName);
                  }
                }
                return context.t('auth_onboarding.s_7ccb0c8b');
              }(),
              isPlaceholder: effectiveRoleId == null,
              enabled: !isSubmitting,
              onTap: isSubmitting
                  ? null
                  : () async {
                      final Set<int>? picked =
                          await FbSearchablePickerSheet.show<int>(
                        context: context,
                        title: context.t('auth_onboarding.s_039af962'),
                        searchHint: context.t('auth_onboarding.s_edebd584'),
                        options: <FbPickerOption<int>>[
                          for (final RoleDto r in state.allowRegisterRoles)
                            FbPickerOption<int>(
                              value: r.roleId,
                              label: _friendlyRoleDisplayName(context, r.roleName),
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
        HigGroupedSectionHeader(
          context.t('auth_onboarding.s_21d4638c'),
        ),
        HigGroupedSectionCard(
          child: Column(
            children: <Widget>[
              HigCupertinoTextFieldRow(
                textFieldKey: const ValueKey<String>('reg_phone_field'),
                controller: _regPhoneCtrl,
                label: context.t('auth_onboarding.s_80011afc'),
                hintText: context.t('auth_onboarding.s_00a972f2'),
                keyboardType: TextInputType.phone,
                enabled: !isSubmitting,
              ),
              const HigInsetHairline(
                indent: HigCupertinoMetrics.plainRowHairlineIndent,
              ),
              HigCupertinoTextFieldRow(
                textFieldKey: const ValueKey<String>('reg_email_field'),
                controller: _regEmailCtrl,
                label: context.t('auth_onboarding.s_8ca52ad1'),
                hintText: context.t('auth_onboarding.s_3fd5d051'),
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
          items: <(int, String)>[
            (0, context.t('auth_onboarding.s_8e04a097')),
            (1, context.t('auth_onboarding.s_293be409')),
            (2, context.t('auth_onboarding.s_24691320')),
          ]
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
          label: isSubmitting
              ? context.t('auth_onboarding.s_b54f2ac2')
              : context.t('auth_onboarding.s_a8c869d0'),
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
            semanticsLabel: context.t('auth_onboarding.s_8b9e986e'),
            onTap: isSubmitting ? null : () => cubit.navigateToLogin(),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 10.0,
              ),
              child: BalancedCjkLabel(
                context.t('auth_onboarding.s_8b9e986e'),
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

  static String _friendlyRoleDisplayName(BuildContext context, String raw) {
    final String clean = raw.trim();
    if (clean.isEmpty || clean == '普通角色' || clean.toLowerCase() == 'common') {
      return context.t('auth_onboarding.s_c329161a');
    }
    if (clean.toLowerCase() == 'admin' || clean == '管理员' || clean == '系统管理员') {
      return context.isEn ? 'Administrator' : clean;
    }
    return context.trMsg(clean);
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
            label: context.t('auth_onboarding.s_c87478a4'),
            hintText: context.t('auth_onboarding.s_d9b4f66d'),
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
              emptyLabel: state.isLoadingCaptcha
                  ? context.t('auth_onboarding.s_1275c858')
                  : context.t('auth_onboarding.s_b2b441cf'),
              onTapRefresh: canRefresh ? cubit.refreshCaptcha : null,
            ),
            HigButton(
              key: refreshBtnKey,
              label: state.isCaptchaInCooldown
                  ? context.t('auth_onboarding.s_a9579ac4', <String, Object?>{'p0': state.captchaCooldownSeconds})
                  : (state.isLoadingCaptcha
                      ? context.t('auth_onboarding.s_85a24304')
                      : context.t('app.s_449e403d')),
              variant: HigButtonVariant.secondary,
              onPressed: canRefresh ? cubit.refreshCaptcha : null,
            ),
          ],
        ),
      ],
    );
  }
}

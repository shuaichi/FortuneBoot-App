import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/auth_onboarding/data/auth_onboarding_api_service.dart';
import 'package:fortuneboot/features/auth_onboarding/data/server_history_store.dart';
import 'package:fortuneboot/features/auth_onboarding/legacy_http_upgrade_banner.dart';
import 'package:meta/meta.dart';

/// 认证引导三视图枚举（Views 1.1 ~ 1.3）。
enum AuthOnboardingViewStep {
  /// View 1.1 自托管实例连接与四步探针。
  serverConnection,

  /// View 1.2 RSA 登录与条件图形验证码。
  login,

  /// View 1.3 自助注册 6 态有限状态机。
  register,
}

/// View 1.3 自助注册 6 态有限状态机（严格对齐《卷 B-02 §3.2》）。
enum RegistrationFsmPhase {
  formEditing('form_editing'),
  submitting('submitting'),
  poll1('poll_1'),
  poll2('poll_2'),
  pollReady('poll_ready'),
  pollTimeout('poll_timeout'),
  regClosed('reg_closed'),
  autologinFail('autologin_fail');

  const RegistrationFsmPhase(this.wireCode);

  final String wireCode;

  bool get isPolling =>
      this == RegistrationFsmPhase.poll1 || this == RegistrationFsmPhase.poll2;
}

typedef TimerFactory = Timer Function(Duration duration, void Function() callback);

@immutable
class AuthOnboardingState extends Equatable {
  const AuthOnboardingState({
    this.viewStep = AuthOnboardingViewStep.serverConnection,
    this.endpointUrlInput = '',
    this.apiPrefixInput = '',
    this.plainHttpSuggestion,
    this.historyNodes = const <SavedHttpsServerNode>[],
    this.isProbingServer = false,
    this.connectedOrigin,
    this.stage0PendingPinProbe,
    this.pinnedSha256Fingerprint,
    this.stage1Report,
    this.apiVersionProbeStatus = HandshakeProbeStepStatus.idle,
    this.configProbeStatus = HandshakeProbeStepStatus.idle,
    this.icpProbeStatus = HandshakeProbeStepStatus.idle,
    this.rsaKeyProbeStatus = HandshakeProbeStepStatus.idle,
    this.pendingRevocationCount = 0,
    this.captcha,
    this.isLoadingCaptcha = false,
    this.captchaCooldownSeconds = 0,
    this.prefilledLoginUsername = '',
    this.isLoggingIn = false,
    this.allowRegisterRoles = const <RoleDto>[],
    this.selectedRegisterRoleId,
    this.isCheckingUsernameRepeat = false,
    this.isUsernameRepeated = false,
    this.checkedUsername,
    this.registrationPhase = RegistrationFsmPhase.formEditing,
    this.currentPollBeat = 0,
    this.lastRegisteredUsername = '',
    this.hydratedBootstrap,
    this.legacyHttpUpgradeBannerState,
    this.legacyHttpUpgradeBannerCleared = false,
    this.statusNotice,
    this.errorMessage,
  });

  final AuthOnboardingViewStep viewStep;
  final String endpointUrlInput;
  final String apiPrefixInput;
  final PlainHttpCorrectionSuggestion? plainHttpSuggestion;
  final List<SavedHttpsServerNode> historyNodes;
  final bool isProbingServer;
  final ServerOriginKey? connectedOrigin;
  final Stage0TlsProbeResult? stage0PendingPinProbe;
  final String? pinnedSha256Fingerprint;
  final Stage1FourStepProbeReport? stage1Report;
  final HandshakeProbeStepStatus apiVersionProbeStatus;
  final HandshakeProbeStepStatus configProbeStatus;
  final HandshakeProbeStepStatus icpProbeStatus;
  final HandshakeProbeStepStatus rsaKeyProbeStatus;
  final int pendingRevocationCount;

  final CaptchaDto? captcha;
  final bool isLoadingCaptcha;
  final int captchaCooldownSeconds;
  final String prefilledLoginUsername;
  final bool isLoggingIn;

  final List<RoleDto> allowRegisterRoles;
  final int? selectedRegisterRoleId;
  final bool isCheckingUsernameRepeat;
  final bool isUsernameRepeated;
  final String? checkedUsername;
  final RegistrationFsmPhase registrationPhase;
  final int currentPollBeat;
  final String lastRegisteredUsername;
  final DefaultGroupBootstrapSnapshot? hydratedBootstrap;
  final LegacyHttpUpgradeRequiredState? legacyHttpUpgradeBannerState;
  final bool legacyHttpUpgradeBannerCleared;

  final String? statusNotice;
  final String? errorMessage;

  bool get isCaptchaRequired => stage1Report?.config.isCaptchaOn ?? false;

  bool get isCaptchaInCooldown => captchaCooldownSeconds > 0;

  bool get isRegistrationClosed =>
      registrationPhase == RegistrationFsmPhase.regClosed ||
          (stage1Report?.config.isRegistrationExplicitlyClosed ?? false);

  AuthOnboardingState copyWith({
    AuthOnboardingViewStep? viewStep,
    String? endpointUrlInput,
    String? apiPrefixInput,
    PlainHttpCorrectionSuggestion? plainHttpSuggestion,
    bool clearPlainHttpSuggestion = false,
    List<SavedHttpsServerNode>? historyNodes,
    bool? isProbingServer,
    ServerOriginKey? connectedOrigin,
    bool clearConnectedOrigin = false,
    Stage0TlsProbeResult? stage0PendingPinProbe,
    bool clearStage0Probe = false,
    String? pinnedSha256Fingerprint,
    bool clearPinnedFingerprint = false,
    Stage1FourStepProbeReport? stage1Report,
    bool clearStage1Report = false,
    HandshakeProbeStepStatus? apiVersionProbeStatus,
    HandshakeProbeStepStatus? configProbeStatus,
    HandshakeProbeStepStatus? icpProbeStatus,
    HandshakeProbeStepStatus? rsaKeyProbeStatus,
    int? pendingRevocationCount,
    CaptchaDto? captcha,
    bool clearCaptcha = false,
    bool? isLoadingCaptcha,
    int? captchaCooldownSeconds,
    String? prefilledLoginUsername,
    bool? isLoggingIn,
    List<RoleDto>? allowRegisterRoles,
    int? selectedRegisterRoleId,
    bool clearSelectedRoleId = false,
    bool? isCheckingUsernameRepeat,
    bool? isUsernameRepeated,
    String? checkedUsername,
    bool clearCheckedUsername = false,
    RegistrationFsmPhase? registrationPhase,
    int? currentPollBeat,
    String? lastRegisteredUsername,
    DefaultGroupBootstrapSnapshot? hydratedBootstrap,
    bool clearHydratedBootstrap = false,
    LegacyHttpUpgradeRequiredState? legacyHttpUpgradeBannerState,
    bool clearLegacyHttpUpgradeBanner = false,
    bool? legacyHttpUpgradeBannerCleared,
    String? statusNotice,
    bool clearStatusNotice = false,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return AuthOnboardingState(
      viewStep: viewStep ?? this.viewStep,
      endpointUrlInput: endpointUrlInput ?? this.endpointUrlInput,
      apiPrefixInput: apiPrefixInput ?? this.apiPrefixInput,
      plainHttpSuggestion: clearPlainHttpSuggestion
          ? null
          : (plainHttpSuggestion ?? this.plainHttpSuggestion),
      historyNodes: historyNodes ?? this.historyNodes,
      isProbingServer: isProbingServer ?? this.isProbingServer,
      connectedOrigin: clearConnectedOrigin
          ? null
          : (connectedOrigin ?? this.connectedOrigin),
      stage0PendingPinProbe: clearStage0Probe
          ? null
          : (stage0PendingPinProbe ?? this.stage0PendingPinProbe),
      pinnedSha256Fingerprint: clearPinnedFingerprint
          ? null
          : (pinnedSha256Fingerprint ?? this.pinnedSha256Fingerprint),
      stage1Report:
      clearStage1Report ? null : (stage1Report ?? this.stage1Report),
      apiVersionProbeStatus:
      apiVersionProbeStatus ?? this.apiVersionProbeStatus,
      configProbeStatus: configProbeStatus ?? this.configProbeStatus,
      icpProbeStatus: icpProbeStatus ?? this.icpProbeStatus,
      rsaKeyProbeStatus: rsaKeyProbeStatus ?? this.rsaKeyProbeStatus,
      pendingRevocationCount:
      pendingRevocationCount ?? this.pendingRevocationCount,
      captcha: clearCaptcha ? null : (captcha ?? this.captcha),
      isLoadingCaptcha: isLoadingCaptcha ?? this.isLoadingCaptcha,
      captchaCooldownSeconds:
      captchaCooldownSeconds ?? this.captchaCooldownSeconds,
      prefilledLoginUsername:
      prefilledLoginUsername ?? this.prefilledLoginUsername,
      isLoggingIn: isLoggingIn ?? this.isLoggingIn,
      allowRegisterRoles: allowRegisterRoles ?? this.allowRegisterRoles,
      selectedRegisterRoleId: clearSelectedRoleId
          ? null
          : (selectedRegisterRoleId ?? this.selectedRegisterRoleId),
      isCheckingUsernameRepeat:
      isCheckingUsernameRepeat ?? this.isCheckingUsernameRepeat,
      isUsernameRepeated: isUsernameRepeated ?? this.isUsernameRepeated,
      checkedUsername: clearCheckedUsername
          ? null
          : (checkedUsername ?? this.checkedUsername),
      registrationPhase: registrationPhase ?? this.registrationPhase,
      currentPollBeat: currentPollBeat ?? this.currentPollBeat,
      lastRegisteredUsername:
      lastRegisteredUsername ?? this.lastRegisteredUsername,
      hydratedBootstrap: clearHydratedBootstrap
          ? null
          : (hydratedBootstrap ?? this.hydratedBootstrap),
      legacyHttpUpgradeBannerState: clearLegacyHttpUpgradeBanner
          ? null
          : (legacyHttpUpgradeBannerState ?? this.legacyHttpUpgradeBannerState),
      legacyHttpUpgradeBannerCleared: clearLegacyHttpUpgradeBanner ||
          (legacyHttpUpgradeBannerCleared ??
              this.legacyHttpUpgradeBannerCleared),
      statusNotice:
      clearStatusNotice ? null : (statusNotice ?? this.statusNotice),
      errorMessage:
      clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    viewStep,
    endpointUrlInput,
    apiPrefixInput,
    plainHttpSuggestion,
    historyNodes,
    isProbingServer,
    connectedOrigin,
    stage0PendingPinProbe,
    pinnedSha256Fingerprint,
    stage1Report,
    apiVersionProbeStatus,
    configProbeStatus,
    icpProbeStatus,
    rsaKeyProbeStatus,
    pendingRevocationCount,
    captcha,
    isLoadingCaptcha,
    captchaCooldownSeconds,
    prefilledLoginUsername,
    isLoggingIn,
    allowRegisterRoles,
    selectedRegisterRoleId,
    isCheckingUsernameRepeat,
    isUsernameRepeated,
    checkedUsername,
    registrationPhase,
    currentPollBeat,
    lastRegisteredUsername,
    hydratedBootstrap,
    legacyHttpUpgradeBannerState,
    legacyHttpUpgradeBannerCleared,
    statusNotice,
    errorMessage,
  ];
}

/// 头尾认证引导全闭环控制器（Views 1.1 ~ 1.3：四步探针、RSA 登录、8s 限流退避与 6 态注册 5.25s 默认组轮询）。
class AuthOnboardingCubit extends Cubit<AuthOnboardingState> {
  AuthOnboardingCubit({
    required AuthOnboardingApiService apiService,
    required ServerHistoryStore historyStore,
    required TrustedCertFingerprintStore pinStore,
    required ServerRevocationOutboxStore outboxStore,
    required ActiveScopeCubit activeScopeCubit,
    AppLockController? appLockController,
    BusinessModalHostCubit? modalHostCubit,
    LegacyHttpUpgradeRequiredState? initialHttpUpgradeState,
    TimerFactory? timerFactory,
  })  : _apiService = apiService,
        _historyStore = historyStore,
        _pinStore = pinStore,
        _outboxStore = outboxStore,
        _activeScopeCubit = activeScopeCubit,
        _appLockController = appLockController,
        _modalHostCubit = modalHostCubit,
        _timerFactory = timerFactory ?? Timer.new,
        super(
        AuthOnboardingState(
          endpointUrlInput: initialHttpUpgradeState?.legacyHttpUrl ?? '',
          plainHttpSuggestion: initialHttpUpgradeState == null
              ? null
              : PlainHttpCorrectionSuggestion(
            offendingHttpInput: initialHttpUpgradeState.legacyHttpUrl,
            suggestedHttps8443Url:
            initialHttpUpgradeState.suggestedHttpsUrl,
            extractedApiPrefix: '',
          ),
          prefilledLoginUsername:
          initialHttpUpgradeState?.cachedUsername ?? '',
          legacyHttpUpgradeBannerState: initialHttpUpgradeState,
        ),
      );

  /// 官方公共演示站 HTTPS 地址（支持前缀留空自动发现 `/prod-api`）。
  static const String officialDemoServerUrl = 'https://demo.fortuneboot.com';

  /// 服务器地址为空直接点击连接时的温和引导提示（中文主文案，`AppLocalizations` 映射英文）。
  static const String emptyEndpointGuidanceMessageZh =
      '请输入服务器地址，或连接官方演示站 https://demo.fortuneboot.com';

  /// 冻结 6 拍默认组退避间隔（累计 `0 + 250 + 500 + 1000 + 1500 + 2000 = 5,250ms = 5.25s`）。
  static const List<Duration> frozenSixBeatPollSchedule = <Duration>[
    Duration.zero,
    Duration(milliseconds: 250),
    Duration(milliseconds: 500),
    Duration(milliseconds: 1000),
    Duration(milliseconds: 1500),
    Duration(milliseconds: 2000),
  ];

  static final RegExp _emailFormatRegex =
  RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final AuthOnboardingApiService _apiService;
  final ServerHistoryStore _historyStore;
  final TrustedCertFingerprintStore _pinStore;
  final ServerRevocationOutboxStore _outboxStore;
  final ActiveScopeCubit _activeScopeCubit;
  AppLockController? _appLockController;
  final BusinessModalHostCubit? _modalHostCubit;

  /// 绑定顶层 `AppLockController`，确保登录、注册自动登录、退登及凭证生命周期变更时实时同步会话锚点。
  void bindAppLockController(AppLockController? controller) {
    _appLockController = controller;
    _apiService.appLockController = controller;
  }
  final TimerFactory _timerFactory;

  Timer? _captchaCooldownTimer;
  Timer? _activePollTimer;
  Completer<bool>? _activePollWaitCompleter;
  int _pollGeneration = 0;

  /// 初始化加载本地已保存的受认证 `https://` 历史节点与待补发 `/logout` 队列计数（全程 0 网络发包！）。
  Future<void> loadLocalHistoryAndOutboxCount() async {
    final List<SavedHttpsServerNode> history =
    await _historyStore.loadVerifiedHttpsNodes();
    final List<ServerRevocationOutboxRecord> outbox =
    await _outboxStore.loadAllRecords();
    if (isClosed) {
      return;
    }
    String nextUrl = state.endpointUrlInput;
    String nextPrefix = state.apiPrefixInput;
    if (nextUrl.isEmpty && history.isNotEmpty) {
      nextUrl = history.first.baseUrl;
      nextPrefix = history.first.apiPrefix;
    }
    emit(
      state.copyWith(
        historyNodes: history,
        endpointUrlInput: nextUrl,
        apiPrefixInput: nextPrefix,
        pendingRevocationCount: outbox.length,
      ),
    );
  }

  void updateEndpointInput(String rawUrl, {String? apiPrefix}) {
    final PlainHttpCorrectionSuggestion? suggestion =
    ServerHistoryStore.detectPlainHttpUpgradeSuggestion(rawUrl, endpointGuard: _apiService.endpointGuard);
    emit(
      state.copyWith(
        endpointUrlInput: rawUrl,
        apiPrefixInput: apiPrefix ?? state.apiPrefixInput,
        plainHttpSuggestion: suggestion,
        clearPlainHttpSuggestion: suggestion == null,
        clearErrorMessage: true,
      ),
    );
  }

  /// 一键将 `http://<host>...` 纠正切换为 `https://<host>:8443`。
  void applyHttps8443QuickCorrection() {
    final PlainHttpCorrectionSuggestion? suggestion =
        state.plainHttpSuggestion ??
            ServerHistoryStore.detectPlainHttpUpgradeSuggestion(
              state.endpointUrlInput,
              endpointGuard: _apiService.endpointGuard,
            );
    if (suggestion == null) {
      return;
    }
    final Uri? parsed = Uri.tryParse(suggestion.suggestedHttps8443Url);
    final String cleanBase = parsed == null
        ? suggestion.suggestedHttps8443Url
        : 'https://${parsed.authority}';
    emit(
      state.copyWith(
        endpointUrlInput: cleanBase,
        apiPrefixInput: suggestion.extractedApiPrefix.isNotEmpty
            ? suggestion.extractedApiPrefix
            : state.apiPrefixInput,
        clearPlainHttpSuggestion: true,
        clearLegacyHttpUpgradeBanner: true,
        clearErrorMessage: true,
        statusNotice: '已切换为 HTTPS 安全地址（8443 端口），请点击连接测试并核验证书指纹',
      ),
    );
    unawaited(dismissLegacyHttpUpgradeBanner());
  }

  /// 用户点击右上角 `✕` 手动关闭/永久忽略旧版非加密 HTTP 升级横幅。
  Future<void> dismissLegacyHttpUpgradeBanner() async {
    if (!isClosed) {
      emit(state.copyWith(clearLegacyHttpUpgradeBanner: true));
    }
    await _apiService.clearLegacyPendingHttpUpgradeNotice();
    await _historyStore.clearLegacyHttpUpgradeFlagIfPresent();
  }

  /// 一键填入官方演示站 `https://demo.fortuneboot.com`（留空路径前缀自动识别 `/prod-api`）并立即发起连接。
  /// 解析并应用 `fortuneboot-pin://pair?url=<https_url>&fp=<64hex>` 配对链接（支持扫码唤起与输入框直粘）。
  ///
  /// 前置执行 Stage 0 零 HTTP 字节 TLS 证书提取与 64 位 SHA-256 指纹预钉扎核验，
  /// 核验通过后自动探测 `/prod-api` 前缀并一步直达账号登录页（绝不闪现 TOFU 手动核对弹窗）。
  Future<bool> applyPairingDeepLink(String rawDeepLink) async {
    final ParsedTlsPinPairingCode parsed;
    try {
      parsed = const TlsPinOutOfBandParser().parse(rawDeepLink);
    } on InvalidTlsPinFormatException catch (e) {
      emit(
        state.copyWith(
          clearPlainHttpSuggestion: true,
          errorMessage: e.message,
          clearStatusNotice: true,
        ),
      );
      return false;
    }
    final String? resolvedUrl = parsed.resolvedHttpsUrl;
    if (resolvedUrl == null || resolvedUrl.isEmpty) {
      emit(
        state.copyWith(
          clearPlainHttpSuggestion: true,
          errorMessage: '配对二维码缺少有效服务器地址，请手动填写 HTTPS 地址后粘贴指纹',
          clearStatusNotice: true,
        ),
      );
      return false;
    }

    final String explicitPrefix = (parsed.prefix ?? '').trim();
    final ServerOriginKey candidateOrigin;
    try {
      candidateOrigin = _apiService.validateAndNormalizeOrigin(
        resolvedUrl,
        explicitApiPrefix: explicitPrefix,
      );
    } on EndpointSecurityException catch (e) {
      emit(
        state.copyWith(
          endpointUrlInput: resolvedUrl,
          apiPrefixInput: explicitPrefix,
          clearPlainHttpSuggestion: true,
          errorMessage: e.message,
          clearStatusNotice: true,
        ),
      );
      return false;
    }

    try {
      final Stage0TlsProbeResult stage0 =
          await _apiService.probeStage0SelfSignedCert(candidateOrigin);
      final PinnedCertRecord pinned = await _apiService.verifyAndCommit64HexPin(
        stage0Probe: stage0,
        userOutOfBandInput: parsed.sha256Fingerprint,
      );
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          endpointUrlInput: candidateOrigin.originUrl,
          apiPrefixInput: candidateOrigin.apiPrefix,
          connectedOrigin: candidateOrigin,
          pinnedSha256Fingerprint: pinned.sha256Fingerprint,
          clearStage0Probe: true,
          clearPlainHttpSuggestion: true,
          clearErrorMessage: true,
        ),
      );
      _modalHostCubit?.closeModal();
    } on TlsPinMismatchException catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isProbingServer: false,
            endpointUrlInput: candidateOrigin.originUrl,
            apiPrefixInput: candidateOrigin.apiPrefix,
            errorMessage:
                '服务器 TLS 证书指纹与配对二维码不一致，已中断连接以保护账号安全（${e.originId}）',
            clearStatusNotice: true,
          ),
        );
      }
      return false;
    } on InvalidTlsPinFormatException catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isProbingServer: false,
            errorMessage: e.message,
            clearStatusNotice: true,
          ),
        );
      }
      return false;
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isProbingServer: false,
            endpointUrlInput: candidateOrigin.originUrl,
            apiPrefixInput: candidateOrigin.apiPrefix,
            errorMessage: FortuneNetworkErrorSanitizer.toUserFriendlyMessage(e),
            clearStatusNotice: true,
          ),
        );
      }
      return false;
    }

    await connectAndProbeServer(
      overrideUrl: candidateOrigin.originUrl,
      overrideApiPrefix: candidateOrigin.apiPrefix,
    );
    return state.viewStep == AuthOnboardingViewStep.login &&
        state.errorMessage == null;
  }

  Future<void> connectOfficialDemoServer() async {
    emit(
      state.copyWith(
        endpointUrlInput: officialDemoServerUrl,
        apiPrefixInput: '',
        clearPlainHttpSuggestion: true,
        clearErrorMessage: true,
      ),
    );
    await connectAndProbeServer(
      overrideUrl: officialDemoServerUrl,
      overrideApiPrefix: '',
    );
  }

  /// View 1.1 连接并探测节点：
  /// 1. `HttpsOnlyEndpointGuard` 零字节静态拦截一切 `http://` 与云元数据地址；
  /// 2. 未钉扎自签节点自动走 Stage 0（0 HTTP 字节）提取证书 64-hex 指纹并唤起 `#1 handshake_detail` 弹窗；
  /// 3. 已授信通道执行 Stage 1 四步探针，成功后持久化至 `ServerHistoryStore` 并进入 View 1.2 登录态。
  Future<void> connectAndProbeServer({
    String? overrideUrl,
    String? overrideApiPrefix,
  }) async {
    final String rawUrl = (overrideUrl ?? state.endpointUrlInput).trim();
    final String rawPrefix =
    (overrideApiPrefix ?? state.apiPrefixInput).trim();
    if (rawUrl.isEmpty) {
      emit(
        state.copyWith(
          endpointUrlInput: '',
          apiPrefixInput: rawPrefix,
          clearPlainHttpSuggestion: true,
          errorMessage: emptyEndpointGuidanceMessageZh,
          clearStatusNotice: true,
        ),
      );
      return;
    }
    if (rawUrl.toLowerCase().startsWith('${TlsPinOutOfBandParser.pairingScheme}://')) {
      await applyPairingDeepLink(rawUrl);
      return;
    }
    final PlainHttpCorrectionSuggestion? httpSuggestion =
    ServerHistoryStore.detectPlainHttpUpgradeSuggestion(rawUrl, endpointGuard: _apiService.endpointGuard);

    ServerOriginKey candidateOrigin;
    try {
      candidateOrigin = _apiService.validateAndNormalizeOrigin(
        rawUrl,
        explicitApiPrefix: rawPrefix,
      );
    } on EndpointSecurityException catch (e) {
      emit(
        state.copyWith(
          endpointUrlInput: rawUrl,
          apiPrefixInput: rawPrefix,
          plainHttpSuggestion: httpSuggestion,
          clearPlainHttpSuggestion: httpSuggestion == null,
          errorMessage: e.message,
          clearStatusNotice: true,
        ),
      );
      return;
    }

    final PinnedCertRecord? existingPin =
    await _pinStore.readPin(candidateOrigin);
    final List<ServerRevocationOutboxRecord> outbox =
    await _outboxStore.loadAllRecords();

    emit(
      state.copyWith(
        endpointUrlInput: candidateOrigin.originUrl,
        apiPrefixInput: candidateOrigin.apiPrefix,
        clearPlainHttpSuggestion: true,
        isProbingServer: true,
        connectedOrigin: candidateOrigin,
        pinnedSha256Fingerprint: existingPin?.sha256Fingerprint,
        clearPinnedFingerprint: existingPin == null,
        pendingRevocationCount: outbox.length,
        clearErrorMessage: true,
        clearStatusNotice: true,
      ),
    );

    try {
      final Stage1FourStepProbeReport report =
      await _apiService.runStage1FourStepProbes(
        candidateOrigin,
        allowAutoProdApiFallback: rawPrefix.isEmpty,
        onStepProgress: ({
          required HandshakeProbeStepStatus apiVersion,
          required HandshakeProbeStepStatus config,
          required HandshakeProbeStepStatus icp,
          required HandshakeProbeStepStatus rsaKey,
        }) {
          if (!isClosed) {
            emit(
              state.copyWith(
                apiVersionProbeStatus: apiVersion,
                configProbeStatus: config,
                icpProbeStatus: icp,
                rsaKeyProbeStatus: rsaKey,
              ),
            );
          }
        },
      );

      final List<SavedHttpsServerNode> updatedHistory =
      await _historyStore.upsertVerifiedNode(
        SavedHttpsServerNode(
          originId: report.resolvedOrigin.originId,
          baseUrl:
          report.resolvedOrigin.originUrl,
          apiPrefix: report.resolvedOrigin.apiPrefix,
          apiVersion: report.apiVersion,
          serverTimezone: report.config.serverTimezone,
          isCaptchaOn: report.config.isCaptchaOn,
          registerEnabled: report.config.registerEnabled,
          passwordRsaTransportSupported:
          report.config.passwordRsaTransportSupported,
          icpRecordText: report.icpRecordText,
          lastConnectedAtUtcIso: DateTime.now().toUtc().toIso8601String(),
        ),
      );

      if (isClosed) {
        return;
      }

      final RegistrationFsmPhase initialRegPhase =
      report.config.isRegistrationExplicitlyClosed
          ? RegistrationFsmPhase.regClosed
          : RegistrationFsmPhase.formEditing;

      emit(
        state.copyWith(
          isProbingServer: false,
          connectedOrigin: report.resolvedOrigin,
          apiPrefixInput: report.resolvedOrigin.apiPrefix,
          stage1Report: report,
          historyNodes: updatedHistory,
          viewStep: AuthOnboardingViewStep.login,
          registrationPhase: initialRegPhase,
          clearStage0Probe: true,
          clearLegacyHttpUpgradeBanner:
              report.resolvedOrigin.scheme.toLowerCase() == 'https',
          clearErrorMessage: true,
          statusNotice:
          '服务器连接成功（版本 v${report.apiVersion} · 时区 ${report.config.serverTimezone}）',
        ),
      );

      if (report.config.isCaptchaOn) {
        await refreshCaptcha(forceIgnoreCooldown: true);
      }
    } on UntrustedSelfSignedCertException {
      // 未钉扎自签节点：执行 Stage 0（0 HTTP 字节）提取证书指纹并打开 #1 handshake_detail 弹窗
      try {
        final Stage0TlsProbeResult stage0 =
        await _apiService.probeStage0SelfSignedCert(candidateOrigin);
        if (isClosed) {
          return;
        }
        emit(
          state.copyWith(
            isProbingServer: false,
            stage0PendingPinProbe: stage0,
            apiVersionProbeStatus: HandshakeProbeStepStatus.idle,
            configProbeStatus: HandshakeProbeStepStatus.idle,
            icpProbeStatus: HandshakeProbeStepStatus.idle,
            rsaKeyProbeStatus: HandshakeProbeStepStatus.idle,
            statusNotice:
            '检测到首次连接的自签 TLS 证书（尾码 ${stage0.readOnlyOob8Suffix}），请核对并粘贴完整 64 位 SHA-256 指纹完成信任绑定',
          ),
        );
        openHandshakeDetailModal();
      } on Object catch (probeErr) {
        if (!isClosed) {
          emit(
            state.copyWith(
              isProbingServer: false,
              errorMessage: FortuneNetworkErrorSanitizer.toUserFriendlyMessage(
                probeErr,
              ),
            ),
          );
        }
      }
    } on TlsPinMismatchException catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isProbingServer: false,
            errorMessage:
            '服务器 TLS 证书指纹与已信任记录不一致，已中断连接以保护账号安全（${e.originId}）',
          ),
        );
        openHandshakeDetailModal();
      }
    } on IncompatibleServerVersionException catch (e) {
      if (!isClosed) {
        final String safeVerMsg =
            ServerApiVersionChecker.isValidSemverFormat(e.detectedVersion)
                ? e.message
                : FortuneNetworkErrorSanitizer.htmlFrontendFallbackMessageZh;
        emit(
          state.copyWith(
            isProbingServer: false,
            errorMessage: safeVerMsg,
          ),
        );
      }
    } on UnexpectedHtmlResponseException catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isProbingServer: false,
            errorMessage: e.message,
          ),
        );
      }
    } on EndpointSecurityException catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isProbingServer: false,
            errorMessage: e.message,
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isProbingServer: false,
            errorMessage: FortuneNetworkErrorSanitizer.toUserFriendlyMessage(e),
          ),
        );
      }
    }
  }

  /// 在 `#1 handshake_detail` 中提交完整 64-hex 指纹或 `fortuneboot-pin://` 配对码，成功后自动继续 Stage 1 四步探针。
  Future<void> commitOutOfBandPinAndRunStage1(String rawUserInput) async {
    final Stage0TlsProbeResult? stage0 = state.stage0PendingPinProbe;
    if (stage0 == null) {
      if (rawUserInput
          .trim()
          .toLowerCase()
          .startsWith('${TlsPinOutOfBandParser.pairingScheme}://')) {
        _modalHostCubit?.closeModal();
        final bool ok = await applyPairingDeepLink(rawUserInput);
        if (!ok && state.errorMessage != null) {
          throw InvalidTlsPinFormatException(state.errorMessage!);
        }
        return;
      }
      throw const InvalidTlsPinFormatException('请先发起一次服务器连接，获取待核对的证书信息');
    }
    final PinnedCertRecord pinned = await _apiService.verifyAndCommit64HexPin(
      stage0Probe: stage0,
      userOutOfBandInput: rawUserInput,
    );
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        pinnedSha256Fingerprint: pinned.sha256Fingerprint,
        clearStage0Probe: true,
        clearErrorMessage: true,
        statusNotice: '证书指纹核对通过并已保存信任，正在检测服务器环境…',
      ),
    );
    _modalHostCubit?.closeModal();
    await connectAndProbeServer(
      overrideUrl:
      stage0.origin.originUrl,
      overrideApiPrefix: stage0.origin.apiPrefix,
    );
  }

  /// 唤起 `#1 handshake_detail` 模态诊断弹窗。
  void openHandshakeDetailModal() {
    final BusinessModalHostCubit? host = _modalHostCubit;
    if (host == null) {
      return;
    }
    final PlainHttpCorrectionSuggestion? httpBlock = state.plainHttpSuggestion;
    host.openModal(
      BusinessModalKind.handshakeDetail,
      payload: HandshakeDetailModalPayload(
        rawEndpointUrl: state.endpointUrlInput,
        apiPrefix: state.apiPrefixInput,
        guardPassed: httpBlock == null,
        guardBlockReasonCode: httpBlock == null
            ? null
            : EndpointBlockReason.blockedPlaintextHttp.securityCode,
        guardMessage: httpBlock == null
            ? 'HTTPS 安全加密地址校验通过'
            : '为保障财务数据安全，已阻止不安全的明文 HTTP 连接',
        origin: state.connectedOrigin,
        stage0Probe: state.stage0PendingPinProbe,
        pinnedSha256Fingerprint: state.pinnedSha256Fingerprint,
        stage1Snapshot: state.stage1Report?.toCoreSnapshot(),
        apiVersionProbeStatus: state.apiVersionProbeStatus,
        configProbeStatus: state.configProbeStatus,
        icpProbeStatus: state.icpProbeStatus,
        rsaKeyProbeStatus: state.rsaKeyProbeStatus,
        pendingRevocationCount: state.pendingRevocationCount,
        onCommit64HexPin: commitOutOfBandPinAndRunStage1,
        onFlushRevocationOutbox: () async {
          final OutboxFlushSummary summary = await _outboxStore.flushOutbox();
          if (!isClosed) {
            emit(
              state.copyWith(pendingRevocationCount: summary.remainingCount),
            );
          }
          return summary.remainingCount;
        },
      ),
    );
  }

  /// 系统物理返回键 / 边缘滑动返回 LIFO 处理（`register -> login -> serverConnection`）。
  bool handleSystemBack() {
    switch (state.viewStep) {
      case AuthOnboardingViewStep.register:
        if (state.registrationPhase.isPolling) {
          unawaited(cancelPollingAndReturnToLogin());
        } else if (state.stage1Report != null) {
          unawaited(navigateToLogin());
        } else {
          navigateToServerConnection();
        }
        return true;
      case AuthOnboardingViewStep.login:
        navigateToServerConnection();
        return true;
      case AuthOnboardingViewStep.serverConnection:
        return false;
    }
  }

  /// 切换至 View 1.1 节点选择页。
  void navigateToServerConnection() {
    _cancelActivePolling();
    emit(
      state.copyWith(
        viewStep: AuthOnboardingViewStep.serverConnection,
        clearErrorMessage: true,
      ),
    );
  }

  /// 切换至 View 1.2 登录页（可选携带预填用户名并在开启验证码时自动刷新新码）。
  Future<void> navigateToLogin({
    String? prefillUsername,
    bool refreshNewCaptcha = false,
    String? statusNotice,
  }) async {
    _cancelActivePolling();
    emit(
      state.copyWith(
        viewStep: AuthOnboardingViewStep.login,
        prefilledLoginUsername:
        prefillUsername ?? state.prefilledLoginUsername,
        clearErrorMessage: true,
        statusNotice: statusNotice,
        clearStatusNotice: statusNotice == null,
      ),
    );
    if (refreshNewCaptcha && state.isCaptchaRequired) {
      await refreshCaptcha(forceIgnoreCooldown: true);
    }
  }

  /// 切换至 View 1.3 自助注册页（自动按 `registerEnabled` 门控并拉取 `GET /getAllowRegisterRoles`）。
  Future<void> navigateToRegister() async {
    _cancelActivePolling();
    final Stage1FourStepProbeReport? report = state.stage1Report;
    final ServerOriginKey? origin = state.connectedOrigin;
    if (report == null || origin == null) {
      emit(
        state.copyWith(
          errorMessage: '请先完成服务器连接检测',
        ),
      );
      return;
    }

    final RegistrationFsmPhase targetPhase =
    report.config.isRegistrationExplicitlyClosed
        ? RegistrationFsmPhase.regClosed
        : RegistrationFsmPhase.formEditing;

    emit(
      state.copyWith(
        viewStep: AuthOnboardingViewStep.register,
        registrationPhase: targetPhase,
        currentPollBeat: 0,
        clearErrorMessage: true,
        clearStatusNotice: true,
      ),
    );

    if (targetPhase == RegistrationFsmPhase.regClosed) {
      return;
    }

    try {
      final List<RoleDto> roles =
      await _apiService.fetchAllowRegisterRoles(origin);
      if (!isClosed) {
        emit(
          state.copyWith(
            allowRegisterRoles: roles,
            selectedRegisterRoleId: state.selectedRegisterRoleId ??
                (roles.isNotEmpty ? roles.first.roleId : null),
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            errorMessage: FortuneNetworkErrorSanitizer.toUserFriendlyMessage(e),
          ),
        );
      }
    }

    if (report.config.isCaptchaOn && state.captcha == null) {
      await refreshCaptcha(forceIgnoreCooldown: true);
    }
  }

  void selectRegisterRole(int roleId) {
    emit(state.copyWith(selectedRegisterRoleId: roleId));
  }

  /// 拉取图形验证码；命中 `429` 或业务限流码 `102` 时立即启动 **`8 秒` 原位倒计时退避**。
  Future<void> refreshCaptcha({bool forceIgnoreCooldown = false}) async {
    final ServerOriginKey? origin = state.connectedOrigin;
    if (origin == null) {
      return;
    }
    if (!forceIgnoreCooldown && state.isCaptchaInCooldown) {
      return;
    }

    emit(state.copyWith(isLoadingCaptcha: true, clearErrorMessage: true));
    try {
      final CaptchaDto dto = await _apiService.fetchCaptcha(origin);
      if (!isClosed) {
        emit(
          state.copyWith(
            captcha: dto,
            isLoadingCaptcha: false,
          ),
        );
      }
    } on CaptchaRateLimitedException catch (e) {
      if (!isClosed) {
        _startCaptchaEightSecondCooldown(e.cooldownDuration.inSeconds);
        emit(
          state.copyWith(
            isLoadingCaptcha: false,
            captchaCooldownSeconds: e.cooldownDuration.inSeconds,
            errorMessage: '图形验证码刷新触发限流，请等待 ${e.cooldownDuration.inSeconds} 秒后重试',
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoadingCaptcha: false,
            errorMessage: FortuneNetworkErrorSanitizer.toUserFriendlyMessage(e),
          ),
        );
      }
    }
  }

  void _startCaptchaEightSecondCooldown(int initialSeconds) {
    _captchaCooldownTimer?.cancel();
    int remaining = initialSeconds <= 0 ? 8 : initialSeconds;

    void scheduleNextTick() {
      _captchaCooldownTimer = _timerFactory(
        const Duration(seconds: 1),
            () {
          if (isClosed) {
            return;
          }
          remaining -= 1;
          if (remaining <= 0) {
            _captchaCooldownTimer = null;
            emit(
              state.copyWith(
                captchaCooldownSeconds: 0,
                clearErrorMessage: true,
              ),
            );
          } else {
            emit(state.copyWith(captchaCooldownSeconds: remaining));
            scheduleNextTick();
          }
        },
      );
    }

    scheduleNextTick();
  }

  /// View 1.2 提交 RSA 登录并在成功后水合默认组/账本作用域。
  Future<bool> submitRsaLogin({
    required String username,
    required String plainPassword,
    String captchaCode = '',
  }) async {
    final ServerOriginKey? origin = state.connectedOrigin;
    final Stage1FourStepProbeReport? report = state.stage1Report;
    if (origin == null || report == null) {
      emit(state.copyWith(errorMessage: '请先连接服务器后再登录'));
      return false;
    }

    final String cleanUser = username.trim();
    if (cleanUser.isEmpty || plainPassword.trim().isEmpty) {
      emit(state.copyWith(errorMessage: '用户名与登录密码不能为空白'));
      return false;
    }
    if (report.config.isCaptchaOn && captchaCode.trim().isEmpty) {
      emit(state.copyWith(errorMessage: '请输入图形验证码'));
      return false;
    }

    emit(
      state.copyWith(
        isLoggingIn: true,
        clearErrorMessage: true,
        clearStatusNotice: true,
      ),
    );

    try {
      final TokenDto loginToken = await _apiService.loginAndEstablishSession(
        origin: origin,
        username: cleanUser,
        plainPassword: plainPassword,
        rsaPublicKeyBase64: report.rsaPublicKeyBase64,
        isCaptchaOn: report.config.isCaptchaOn,
        serverTimezone: report.config.serverTimezone,
        captchaCode: captchaCode.trim(),
        captchaCodeKey: state.captcha?.captchaCodeKey ?? '',
      );
      _appLockController?.bindLockedSessionAnchor(
        serverOrigin: origin,
        username: loginToken.currentUser.userInfo.username,
        userId: loginToken.currentUser.userInfo.userId,
      );

      // 登录成功后优先按持久化的活跃分组/账本探测并水合 ActiveScopeCubit（失效时回退服务端默认组/账本）
      try {
        final RequestScopeSnapshot establishedSnap =
            _activeScopeCubit.currentScopeSnapshot;
        final DefaultGroupBootstrapSnapshot? bootstrap =
            await _apiService.probeDefaultGroupOnce(
          origin,
          preferredGroupId: establishedSnap.groupId,
          preferredBookId: establishedSnap.bookId,
        );
        if (bootstrap != null) {
          _hydrateActiveBookScope(bootstrap);
          if (!isClosed) {
            emit(
              state.copyWith(
                isLoggingIn: false,
                hydratedBootstrap: bootstrap,
                clearLegacyHttpUpgradeBanner: true,
              ),
            );
          }
          return true;
        }
      } on Object {
        // 默认组为空时交由后续分组引导页承载，已建立会话不受影响
      }

      if (!isClosed) {
        emit(
          state.copyWith(
            isLoggingIn: false,
            clearLegacyHttpUpgradeBanner: true,
          ),
        );
      }
      return true;
    } on FortuneBusinessException catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoggingIn: false,
            errorMessage: e.message,
          ),
        );
        if (report.config.isCaptchaOn) {
          await refreshCaptcha();
        }
      }
      return false;
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoggingIn: false,
            errorMessage: FortuneNetworkErrorSanitizer.toUserFriendlyMessage(e),
          ),
        );
      }
      return false;
    }
  }

  /// View 1.3 注册用户名失焦/防抖唯一性预检（`POST /{userName}/checkRepeat`）。
  Future<bool> checkRegisterUsernameRepeat(String rawUsername) async {
    final ServerOriginKey? origin = state.connectedOrigin;
    final String clean = rawUsername.trim();
    if (origin == null || clean.isEmpty) {
      return false;
    }
    emit(state.copyWith(isCheckingUsernameRepeat: true));
    try {
      final bool repeated = await _apiService.checkUsernameRepeated(
        origin: origin,
        username: clean,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            isCheckingUsernameRepeat: false,
            isUsernameRepeated: repeated,
            checkedUsername: clean,
            errorMessage: repeated ? '用户名 "$clean" 已被注册占用' : null,
            clearErrorMessage: !repeated,
          ),
        );
      }
      return repeated;
    } on Object {
      if (!isClosed) {
        emit(state.copyWith(isCheckingUsernameRepeat: false));
      }
      return false;
    }
  }

  /// 校验注册表单输入；返回 `null` 代表合法，否则返回具体校验错误文案。
  static String? validateRegistrationInputs({
    required String username,
    required String nickname,
    required int? roleId,
    required String password,
    required String confirmPassword,
    required bool isCaptchaOn,
    String phoneNumber = '',
    String email = '',
    String captchaCode = '',
  }) {
    if (username.trim().isEmpty) {
      return '请输入注册用户名';
    }
    if (nickname.trim().isEmpty) {
      return '请输入用户昵称';
    }
    if (nickname.trim().runes.length > 32) {
      return '用户昵称长度不能超过 32 个字符';
    }
    if (roleId == null || roleId <= 0) {
      return '请选择注册角色';
    }
    if (password.length < 6 || password.length > 50) {
      return '登录密码长度必须为 6~50 位';
    }
    if (password != confirmPassword) {
      return '两次输入的密码不一致';
    }
    final String cleanPhone = phoneNumber.trim();
    if (cleanPhone.length > 18) {
      return '手机号码长度不能超过 18 位';
    }
    final String cleanEmail = email.trim();
    if (cleanEmail.isNotEmpty) {
      if (cleanEmail.length > 128) {
        return '电子邮箱长度不能超过 128 个字符';
      }
      if (!_emailFormatRegex.hasMatch(cleanEmail)) {
        return '电子邮箱格式不正确';
      }
    }
    if (isCaptchaOn && captchaCode.trim().isEmpty) {
      return '请输入图形验证码';
    }
    return null;
  }

  /// View 1.3 提交自助注册并驱动双分支衔接与 `5.25s` 6 拍默认组轮询（严格对齐《卷 B-02 §3.2》）。
  Future<void> submitSelfRegistration({
    required String username,
    required String nickname,
    required int? roleId,
    required String plainPassword,
    required String confirmPassword,
    String phoneNumber = '',
    String email = '',
    int sex = 0,
    String captchaCode = '',
  }) async {
    final ServerOriginKey? origin = state.connectedOrigin;
    final Stage1FourStepProbeReport? report = state.stage1Report;
    if (origin == null || report == null) {
      emit(state.copyWith(errorMessage: '请先连接服务器后再注册'));
      return;
    }

    if (state.isRegistrationClosed) {
      emit(
        state.copyWith(
          registrationPhase: RegistrationFsmPhase.regClosed,
          errorMessage: '当前服务器未开放自助注册，请联系管理员开通账号',
        ),
      );
      return;
    }

    final String? validationError = validateRegistrationInputs(
      username: username,
      nickname: nickname,
      roleId: roleId,
      password: plainPassword,
      confirmPassword: confirmPassword,
      isCaptchaOn: report.config.isCaptchaOn,
      phoneNumber: phoneNumber,
      email: email,
      captchaCode: captchaCode,
    );
    if (validationError != null) {
      emit(state.copyWith(errorMessage: validationError));
      return;
    }

    final String cleanUsername = username.trim();
    emit(
      state.copyWith(
        registrationPhase: RegistrationFsmPhase.submitting,
        lastRegisteredUsername: cleanUsername,
        clearErrorMessage: true,
        clearStatusNotice: true,
      ),
    );

    try {
      await _apiService.submitRegistration(
        origin: origin,
        command: RegisterAccountSubmitCommand(
          username: cleanUsername,
          nickname: nickname.trim(),
          roleId: roleId!,
          plainPassword: plainPassword,
          phoneNumber: phoneNumber.trim(),
          email: email.trim(),
          sex: sex,
          captchaCode: captchaCode.trim(),
          captchaCodeKey: state.captcha?.captchaCodeKey ?? '',
        ),
        isCaptchaOn: report.config.isCaptchaOn,
        rsaPublicKeyBase64: report.rsaPublicKeyBase64,
        passwordRsaTransportSupported:
        report.config.passwordRsaTransportSupported,
      );
    } on FortuneBusinessException catch (e) {
      if (isClosed) {
        return;
      }
      // 旧版 db214a9 节点 registerEnabled == null 时，若提交返回 10002 或 COMMON_UNSUPPORTED_OPERATION 立即固化为 reg_closed！
      final bool isUnsupportedClosed =
          e.bizCode == FortuneBizCodes.registerDisabled ||
              e.message.toUpperCase().contains('COMMON_UNSUPPORTED_OPERATION') ||
              e.message.contains('关闭注册') ||
              e.message.contains('不支持注册');
      if (isUnsupportedClosed) {
        emit(
          state.copyWith(
            registrationPhase: RegistrationFsmPhase.regClosed,
            errorMessage: e.message,
          ),
        );
        return;
      }
      emit(
        state.copyWith(
          registrationPhase: RegistrationFsmPhase.formEditing,
          errorMessage: e.message,
        ),
      );
      if (report.config.isCaptchaOn) {
        await refreshCaptcha();
      }
      return;
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            registrationPhase: RegistrationFsmPhase.formEditing,
            errorMessage: FortuneNetworkErrorSanitizer.toUserFriendlyMessage(e),
          ),
        );
      }
      return;
    }

    if (isClosed) {
      return;
    }

    // ── 分支 A（isCaptchaOn == true）：验证码 getAndDelete 单次核销，绝对禁止发起静默 /login！ ──
    if (report.config.isCaptchaOn) {
      emit(
        state.copyWith(
          registrationPhase: RegistrationFsmPhase.formEditing,
          viewStep: AuthOnboardingViewStep.login,
          prefilledLoginUsername: cleanUsername,
          clearErrorMessage: true,
          statusNotice: '账号 "$cleanUsername" 注册成功！请输入新刷新的图形验证码完成登录',
        ),
      );
      await refreshCaptcha(forceIgnoreCooldown: true);
      return;
    }

    // ── 分支 B（isCaptchaOn == false）：静默执行 RSA POST /login，随后启动 6 拍 5.25s 默认组轮询 ──
    try {
      final TokenDto autoLoginToken =
          await _apiService.loginAndEstablishSession(
        origin: origin,
        username: cleanUsername,
        plainPassword: plainPassword,
        rsaPublicKeyBase64: report.rsaPublicKeyBase64,
        isCaptchaOn: false,
        serverTimezone: report.config.serverTimezone,
      );
      _appLockController?.bindLockedSessionAnchor(
        serverOrigin: origin,
        username: autoLoginToken.currentUser.userInfo.username,
        userId: autoLoginToken.currentUser.userInfo.userId,
      );
    } on Object catch (loginErr) {
      if (!isClosed) {
        final String cleanReason =
            FortuneNetworkErrorSanitizer.toUserFriendlyMessage(loginErr);
        emit(
          state.copyWith(
            registrationPhase: RegistrationFsmPhase.autologinFail,
            prefilledLoginUsername: cleanUsername,
            errorMessage: '账号已注册成功，但自动登录未完成，请携带账号返回登录页 ($cleanReason)',
          ),
        );
      }
      return;
    }

    await _runSixBeatDefaultGroupPolling(origin: origin);
  }

  /// `poll_timeout` 态点击「手动重试默认账本轮询」主按钮：
  /// **铁律：仅重新跑 6 拍 `getDefaultGroupId` + `getEnableList` 轮询，绝对禁止重发 `POST /register`！**
  Future<void> retryDefaultGroupPollingOnly() async {
    final ServerOriginKey? origin = state.connectedOrigin;
    if (origin == null) {
      return;
    }
    await _runSixBeatDefaultGroupPolling(origin: origin);
  }

  /// `poll_timeout` / 轮询中点击「取消并带账号回登录」按钮：
  /// **立即销毁在途定时器句柄并递增取消代次，严禁后台迟到响应触发幽灵二次跳转！**
  Future<void> cancelPollingAndReturnToLogin() async {
    final String carriedUsername = state.lastRegisteredUsername.isNotEmpty
        ? state.lastRegisteredUsername
        : state.prefilledLoginUsername;
    _cancelActivePolling();
    emit(
      state.copyWith(
        registrationPhase: RegistrationFsmPhase.formEditing,
        currentPollBeat: 0,
        viewStep: AuthOnboardingViewStep.login,
        prefilledLoginUsername: carriedUsername,
        clearErrorMessage: true,
        statusNotice: carriedUsername.isEmpty
            ? null
            : '已取消默认账本轮询，可使用账号 "$carriedUsername" 重新登录',
      ),
    );
  }

  Future<void> _runSixBeatDefaultGroupPolling({
    required ServerOriginKey origin,
  }) async {
    _cancelActivePolling();
    final int myGeneration = ++_pollGeneration;

    for (int i = 0; i < frozenSixBeatPollSchedule.length; i++) {
      if (isClosed || _pollGeneration != myGeneration) {
        return;
      }

      final Duration delay = frozenSixBeatPollSchedule[i];
      if (delay > Duration.zero) {
        final bool timerCompletedNormally = await _waitCancellableDelay(
          delay: delay,
          expectedGeneration: myGeneration,
        );
        if (!timerCompletedNormally ||
            isClosed ||
            _pollGeneration != myGeneration) {
          return;
        }
      }

      final int beatNumber = i + 1;
      final RegistrationFsmPhase beatPhase = beatNumber <= 3
          ? RegistrationFsmPhase.poll1
          : RegistrationFsmPhase.poll2;
      emit(
        state.copyWith(
          registrationPhase: beatPhase,
          currentPollBeat: beatNumber,
          clearErrorMessage: true,
        ),
      );

      DefaultGroupBootstrapSnapshot? snapshot;
      try {
        snapshot = await _apiService.probeDefaultGroupOnce(origin);
      } on Object {
        snapshot = null;
      }

      // 网络 await 返回后二次复核取消代次，封堵迟到幽灵跳转！
      if (isClosed || _pollGeneration != myGeneration) {
        return;
      }

      if (snapshot != null) {
        _hydrateActiveBookScope(snapshot);
        emit(
          state.copyWith(
            registrationPhase: RegistrationFsmPhase.pollReady,
            currentPollBeat: beatNumber,
            hydratedBootstrap: snapshot,
            clearErrorMessage: true,
            statusNotice: '默认账本准备就绪（${snapshot.activeGroup.groupName}）',
          ),
        );
        return;
      }
    }

    if (!isClosed && _pollGeneration == myGeneration) {
      emit(
        state.copyWith(
          registrationPhase: RegistrationFsmPhase.pollTimeout,
          currentPollBeat: frozenSixBeatPollSchedule.length,
          errorMessage: '默认账本仍在准备中，您可以点击重新检查，或直接返回登录页登录',
        ),
      );
    }
  }

  Future<bool> _waitCancellableDelay({
    required Duration delay,
    required int expectedGeneration,
  }) {
    final Completer<bool> completer = Completer<bool>();
    _activePollWaitCompleter = completer;
    _activePollTimer = _timerFactory(delay, () {
      _activePollTimer = null;
      if (identical(_activePollWaitCompleter, completer)) {
        _activePollWaitCompleter = null;
      }
      if (!completer.isCompleted) {
        completer.complete(_pollGeneration == expectedGeneration && !isClosed);
      }
    });
    return completer.future;
  }

  void _cancelActivePolling() {
    _pollGeneration += 1;
    _activePollTimer?.cancel();
    _activePollTimer = null;
    final Completer<bool>? pending = _activePollWaitCompleter;
    _activePollWaitCompleter = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete(false);
    }
  }

  void _hydrateActiveBookScope(DefaultGroupBootstrapSnapshot bootstrap) {
    if (!_activeScopeCubit.currentScopeSnapshot.hasAuthenticatedSession) {
      return;
    }
    _activeScopeCubit.switchActiveBookScope(
      groupId: bootstrap.activeGroup.groupId,
      groupRole: bootstrap.effectiveGroupRole,
      bookId: bootstrap.effectiveBookId,
      baseCurrency: bootstrap.effectiveBaseCurrency,
      groupName: bootstrap.effectiveGroupName,
      bookName: bootstrap.effectiveBookName,
    );
  }

  /// 主动安全登出并退回 View 1.2 登录页。
  Future<void> performSafeLogout() async {
    _cancelActivePolling();
    await _apiService.logoutSafely(explicitOrigin: state.connectedOrigin);
    _appLockController?.bindLockedSessionAnchor(
      serverOrigin: null,
      username: '',
      userId: null,
    );
    final List<ServerRevocationOutboxRecord> outbox =
    await _outboxStore.loadAllRecords();
    if (!isClosed) {
      emit(
        state.copyWith(
          viewStep: state.connectedOrigin == null
              ? AuthOnboardingViewStep.serverConnection
              : AuthOnboardingViewStep.login,
          pendingRevocationCount: outbox.length,
          clearHydratedBootstrap: true,
          statusNotice: '已安全退出登录，本机应用锁设置已保留',
        ),
      );
    }
  }

  /// 改密成功或账号自助注销完成后退回 View 1.2 登录页（改密携带当前用户名引导用新密码重新登录，注销则清空用户名）。
  void routeToLoginAfterCredentialLifecycle({
    String prefillUsername = '',
    String? notice,
  }) {
    _cancelActivePolling();
    _appLockController?.bindLockedSessionAnchor(
      serverOrigin: null,
      username: '',
      userId: null,
    );
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        viewStep: state.connectedOrigin == null && state.historyNodes.isEmpty
            ? AuthOnboardingViewStep.serverConnection
            : AuthOnboardingViewStep.login,
        prefilledLoginUsername: prefillUsername.trim(),
        clearHydratedBootstrap: true,
        clearErrorMessage: true,
        statusNotice: notice,
      ),
    );
  }

  @override
  Future<void> close() {
    _cancelActivePolling();
    _captchaCooldownTimer?.cancel();
    _captchaCooldownTimer = null;
    return super.close();
  }
}

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/auth_onboarding/data/server_history_store.dart';
import 'package:meta/meta.dart';

/// 图形验证码命中 `10次/10s` 限流（HTTP `429` 或业务码 `102`）退避异常。
class CaptchaRateLimitedException implements Exception {
  const CaptchaRateLimitedException({
    required this.message,
    this.cooldownDuration = defaultCooldownDuration,
  });

  static const Duration defaultCooldownDuration = Duration(seconds: 8);

  final String message;
  final Duration cooldownDuration;

  @override
  String toString() => 'CaptchaRateLimitedException: $message';
}

/// 服务端版本低于最低要求 `1.8.1` 阻断异常。
class IncompatibleServerVersionException implements Exception {
  const IncompatibleServerVersionException({
    required this.detectedVersion,
    required this.message,
  });

  final String detectedVersion;
  final String message;

  @override
  String toString() =>
      'IncompatibleServerVersionException($detectedVersion): $message';
}

/// Stage 1 四步匿名探针完整执行快照（含逐项状态与完整 `ServerBootstrapConfigDto`）。
@immutable
class Stage1FourStepProbeReport extends Equatable {
  const Stage1FourStepProbeReport({
    required this.resolvedOrigin,
    required this.apiVersion,
    required this.config,
    required this.icpRecordText,
    required this.rsaPublicKeyBase64,
    this.apiVersionStatus = HandshakeProbeStepStatus.succeeded,
    this.configStatus = HandshakeProbeStepStatus.succeeded,
    this.icpStatus = HandshakeProbeStepStatus.succeeded,
    this.rsaKeyStatus = HandshakeProbeStepStatus.succeeded,
  });

  final ServerOriginKey resolvedOrigin;
  final String apiVersion;
  final ServerBootstrapConfigDto config;
  final String icpRecordText;
  final String rsaPublicKeyBase64;
  final HandshakeProbeStepStatus apiVersionStatus;
  final HandshakeProbeStepStatus configStatus;
  final HandshakeProbeStepStatus icpStatus;
  final HandshakeProbeStepStatus rsaKeyStatus;

  Stage1BootstrapConfigSnapshot toCoreSnapshot() =>
      Stage1BootstrapConfigSnapshot(
        apiVersion: apiVersion,
        isCaptchaOn: config.isCaptchaOn,
        registerEnabled: config.registerEnabled != false,
        passwordRsaTransportSupported: config.passwordRsaTransportSupported,
        serverTimezone: config.serverTimezone,
        icpRecordText: icpRecordText,
        rsaPublicKeyBase64: rsaPublicKeyBase64,
      );

  @override
  List<Object?> get props => <Object?>[
        resolvedOrigin,
        apiVersion,
        config,
        icpRecordText,
        rsaPublicKeyBase64,
        apiVersionStatus,
        configStatus,
        icpStatus,
        rsaKeyStatus,
      ];
}

/// 默认分组与账本引导水合快照（供登录或注册 `5.25s` 轮询消费）。
@immutable
class DefaultGroupBootstrapSnapshot extends Equatable {
  const DefaultGroupBootstrapSnapshot({
    required this.defaultGroupId,
    required this.activeGroup,
    required this.enabledGroups,
    this.activeBook,
    this.enabledBooks = const <FortuneBookSummaryDto>[],
  });

  final int defaultGroupId;
  final FortuneGroupSummaryDto activeGroup;
  final List<FortuneGroupSummaryDto> enabledGroups;
  final FortuneBookSummaryDto? activeBook;
  final List<FortuneBookSummaryDto> enabledBooks;

  GroupRole get effectiveGroupRole =>
      activeGroup.roleType ?? GroupRole.owner;

  int? get effectiveBookId =>
      activeBook?.bookId ?? activeGroup.defaultBookId;

  String get effectiveBaseCurrency =>
      activeBook?.defaultCurrency ?? activeGroup.defaultCurrency;

  String get effectiveGroupName => activeGroup.groupName.trim();

  String get effectiveBookName {
    final String fromBook = activeBook?.bookName.trim() ?? '';
    if (fromBook.isNotEmpty) {
      return fromBook;
    }
    return activeGroup.defaultBookName.trim();
  }

  @override
  List<Object?> get props => <Object?>[
        defaultGroupId,
        activeGroup,
        enabledGroups,
        activeBook,
        enabledBooks,
      ];
}

/// 自助注册表单提交指令（完整覆盖 `RegisterCommand` 与独立可选 `phoneNumber / email / sex`）。
@immutable
class RegisterAccountSubmitCommand extends Equatable {
  const RegisterAccountSubmitCommand({
    required this.username,
    required this.nickname,
    required this.roleId,
    required this.plainPassword,
    this.phoneNumber = '',
    this.email = '',
    this.sex = 0,
    this.captchaCode = '',
    this.captchaCodeKey = '',
  });

  final String username;
  final String nickname;
  final int roleId;
  final String plainPassword;
  final String phoneNumber;
  final String email;
  final int sex;
  final String captchaCode;
  final String captchaCodeKey;

  @override
  List<Object?> get props => <Object?>[
        username,
        nickname,
        roleId,
        plainPassword,
        phoneNumber,
        email,
        sex,
        captchaCode,
        captchaCodeKey,
      ];
}

/// 认证引导、注册轮询、双基线改密与安全登出数据服务（Views 1.1 ~ 1.3 & Modal #1/#2）。
class AuthOnboardingApiService {
  AuthOnboardingApiService({
    required this.apiClientResolver,
    required this.tlsClientFactory,
    required this.activeSessionVault,
    required this.outboxStore,
    required this.activeScopeCubit,
    this.appLockController,
    this.secureVault,
    MultiSessionVaultStore? multiSessionVaultStore,
    SavedLoginCredentialVault? savedLoginCredentialVault,
    this.ohosSnapshotBridge,
    this.rsaEncryptor = const RsaPasswordEncryptor(),
    this.endpointGuard = const HttpsOnlyEndpointGuard(),
    this.logger,
  })  : multiSessionVaultStore = multiSessionVaultStore ??
            (secureVault == null
                ? null
                : MultiSessionVaultStore(secureVault: secureVault)),
        savedLoginCredentialVault = savedLoginCredentialVault ??
            (secureVault == null
                ? null
                : SavedLoginCredentialVault(secureVault: secureVault));

  final FortuneApiClient Function(ServerOriginKey origin) apiClientResolver;
  final TofuTlsHttpClientFactory tlsClientFactory;
  final ActiveSessionVault activeSessionVault;
  final ServerRevocationOutboxStore outboxStore;
  final ActiveScopeCubit activeScopeCubit;
  AppLockController? appLockController;
  final SecureVaultPort? secureVault;
  final MultiSessionVaultStore? multiSessionVaultStore;
  final SavedLoginCredentialVault? savedLoginCredentialVault;
  final OhosDesktopSnapshotBridge? ohosSnapshotBridge;
  final RsaPasswordEncryptor rsaEncryptor;
  final HttpsOnlyEndpointGuard endpointGuard;
  final SanitizedRingLogger? logger;

  /// 解析并校验用户输入的节点 URL 与可选 `apiPrefix`（一切 `http://` 与云元数据地址在此零字节硬阻断）。
  ServerOriginKey validateAndNormalizeOrigin(
    String rawUrl, {
    String explicitApiPrefix = '',
  }) {
    final Uri validated = endpointGuard.parseAndValidateUrl(rawUrl);
    final String derivedPrefix = explicitApiPrefix.trim().isNotEmpty
        ? ServerOriginKey.normalizeApiPrefix(explicitApiPrefix)
        : ServerOriginKey.normalizeApiPrefix(validated.path);
    return ServerOriginKey.fromValidatedUri(
      validated,
      apiPrefix: derivedPrefix,
      endpointGuard: endpointGuard,
    );
  }

  /// Stage 0 零业务字节纯 TLS 握手提取自签 X.509 证书 64-hex 指纹。
  Future<Stage0TlsProbeResult> probeStage0SelfSignedCert(
    ServerOriginKey origin,
  ) {
    return tlsClientFactory.probeStage0Certificate(
      origin.baseUri,
      apiPrefix: origin.apiPrefix,
    );
  }

  /// 核验用户粘贴的完整 64-hex 指纹或 `fortuneboot-pin://` 配对链接并落盘钉扎（硬拒 8 位短码）。
  Future<PinnedCertRecord> verifyAndCommit64HexPin({
    required Stage0TlsProbeResult stage0Probe,
    required String userOutOfBandInput,
  }) {
    return tlsClientFactory.verifyOutOfBandAndCommitInitialPin(
      stage0Probe: stage0Probe,
      userOutOfBandInput: userOutOfBandInput,
    );
  }

  /// 清理 Keychain 中残留的旧版 `http://` 待升级会话提示记录。
  Future<void> clearLegacyPendingHttpUpgradeNotice() async {
    await secureVault?.delete(
      namespace: VaultNamespace.activeSession,
      key: LegacyStorageKeys.v3PendingHttpsUpgradeSession,
    );
  }

  /// Stage 1 四步匿名探针（留空路径前缀且 TLS 已受信任后，遇到 Nginx SPA HTML 或 404/405 自动依次探测 `'' -> '/prod-api' -> '/api'`，强校版本 `>= 1.8.1`）。
  ///
  /// 【G-M1-04 安全红线 / 防误报】若首个连接抛出 `UntrustedSelfSignedCertException`、`TlsPinMismatchException` 或
  /// `EndpointSecurityException`，必须零重试立即向上抛出进入 Stage 0 纯 TLS 指纹提取，绝不在未钉扎自签通道发送业务 HTTP 字节。
  Future<Stage1FourStepProbeReport> runStage1FourStepProbes(
    ServerOriginKey initialOrigin, {
    bool allowAutoProdApiFallback = true,
    void Function({
      required HandshakeProbeStepStatus apiVersion,
      required HandshakeProbeStepStatus config,
      required HandshakeProbeStepStatus icp,
      required HandshakeProbeStepStatus rsaKey,
    })? onStepProgress,
  }) async {
    final bool canTryAutoPrefixes =
        allowAutoProdApiFallback && initialOrigin.apiPrefix.isEmpty;
    final List<String> candidatePrefixes = canTryAutoPrefixes
        ? const <String>['', '/prod-api', '/api']
        : <String>[initialOrigin.apiPrefix];

    bool sawHtmlFrontendResponse = false;
    Object? lastFallbackableError;

    for (int i = 0; i < candidatePrefixes.length; i++) {
      final String prefix = candidatePrefixes[i];
      final ServerOriginKey candidateOrigin = i == 0
          ? initialOrigin
          : ServerOriginKey.fromHostPort(
              host: initialOrigin.normalizedHost,
              port: initialOrigin.effectivePort,
              apiPrefix: prefix,
              scheme: initialOrigin.scheme,
              endpointGuard: endpointGuard,
            );
      try {
        final Stage1FourStepProbeReport report = await _runProbesOnSingleOrigin(
          candidateOrigin,
          onStepProgress: onStepProgress,
        );
        if (report.resolvedOrigin.scheme.toLowerCase() == 'https') {
          await clearLegacyPendingHttpUpgradeNotice();
        }
        return report;
      } on UntrustedSelfSignedCertException {
        rethrow;
      } on TlsPinMismatchException {
        rethrow;
      } on EndpointSecurityException {
        rethrow;
      } on IncompatibleServerVersionException {
        rethrow;
      } on UnexpectedHtmlResponseException catch (e) {
        sawHtmlFrontendResponse = true;
        lastFallbackableError = e;
        if (!canTryAutoPrefixes) {
          rethrow;
        }
      } on FortuneBusinessException catch (e) {
        final bool eligibleForPrefixFallback = canTryAutoPrefixes &&
            (e.bizCode == 404 ||
                e.bizCode == 405 ||
                e.bizCode == -404 ||
                e.bizCode == -405 ||
                e.bizCode == FortuneBizCodes.notFound);
        if (!eligibleForPrefixFallback) {
          rethrow;
        }
        lastFallbackableError = e;
      } on DioException catch (e) {
        final int? status = e.response?.statusCode;
        final String? respCt =
            e.response?.headers.value(Headers.contentTypeHeader);
        final bool isHtmlResp =
            FortuneNetworkErrorSanitizer.looksLikeHtmlPayload(
          contentType: respCt,
          rawBody: e.response?.data,
        );
        if (isHtmlResp) {
          sawHtmlFrontendResponse = true;
        }
        final bool eligibleForPrefixFallback = canTryAutoPrefixes &&
            (status == 404 || status == 405 || (isHtmlResp && (status ?? 0) < 500));
        if (!eligibleForPrefixFallback) {
          if (isHtmlResp && (status == null || status < 500)) {
            throw UnexpectedHtmlResponseException(httpStatus: status ?? 200);
          }
          rethrow;
        }
        lastFallbackableError = e;
      }
    }

    if (sawHtmlFrontendResponse) {
      throw const UnexpectedHtmlResponseException();
    }
    if (lastFallbackableError != null) {
      Error.throwWithStackTrace(lastFallbackableError, StackTrace.current);
    }
    throw const UnexpectedHtmlResponseException();
  }

  Future<Stage1FourStepProbeReport> _runProbesOnSingleOrigin(
    ServerOriginKey origin, {
    void Function({
      required HandshakeProbeStepStatus apiVersion,
      required HandshakeProbeStepStatus config,
      required HandshakeProbeStepStatus icp,
      required HandshakeProbeStepStatus rsaKey,
    })? onStepProgress,
  }) async {
    final FortuneApiClient client = apiClientResolver(origin);

    onStepProgress?.call(
      apiVersion: HandshakeProbeStepStatus.running,
      config: HandshakeProbeStepStatus.idle,
      icp: HandshakeProbeStepStatus.idle,
      rsaKey: HandshakeProbeStepStatus.idle,
    );
    final FortuneApiResponse<Object?> verResp =
        await client.getJson('/getApiVersion');
    if (FortuneNetworkErrorSanitizer.looksLikeHtmlPayload(
      rawBody: verResp.data,
    )) {
      onStepProgress?.call(
        apiVersion: HandshakeProbeStepStatus.failed,
        config: HandshakeProbeStepStatus.idle,
        icp: HandshakeProbeStepStatus.idle,
        rsaKey: HandshakeProbeStepStatus.idle,
      );
      throw const UnexpectedHtmlResponseException();
    }
    final String apiVersion = _extractScalarString(verResp.data);
    if (!ServerApiVersionChecker.isValidSemverFormat(apiVersion)) {
      onStepProgress?.call(
        apiVersion: HandshakeProbeStepStatus.failed,
        config: HandshakeProbeStepStatus.idle,
        icp: HandshakeProbeStepStatus.idle,
        rsaKey: HandshakeProbeStepStatus.idle,
      );
      throw const UnexpectedHtmlResponseException();
    }
    if (!ServerApiVersionChecker.isAtLeast181(apiVersion)) {
      onStepProgress?.call(
        apiVersion: HandshakeProbeStepStatus.failed,
        config: HandshakeProbeStepStatus.idle,
        icp: HandshakeProbeStepStatus.idle,
        rsaKey: HandshakeProbeStepStatus.idle,
      );
      throw IncompatibleServerVersionException(
        detectedVersion: apiVersion,
        message: '服务器版本 ($apiVersion) 低于最低要求 1.8.1，请联系管理员升级服务器',
      );
    }

    onStepProgress?.call(
      apiVersion: HandshakeProbeStepStatus.succeeded,
      config: HandshakeProbeStepStatus.running,
      icp: HandshakeProbeStepStatus.idle,
      rsaKey: HandshakeProbeStepStatus.idle,
    );
    final FortuneApiResponse<Object?> cfgResp =
        await client.getJson('/getConfig');
    if (FortuneNetworkErrorSanitizer.looksLikeHtmlPayload(
          rawBody: cfgResp.data,
        ) ||
        cfgResp.data is! Map) {
      onStepProgress?.call(
        apiVersion: HandshakeProbeStepStatus.succeeded,
        config: HandshakeProbeStepStatus.failed,
        icp: HandshakeProbeStepStatus.idle,
        rsaKey: HandshakeProbeStepStatus.idle,
      );
      throw const UnexpectedHtmlResponseException();
    }
    final Map<String, Object?> cfgMap = _asJsonMap(cfgResp.data);
    final ServerBootstrapConfigDto configDto =
        ServerBootstrapConfigDto.fromJson(cfgMap);

    onStepProgress?.call(
      apiVersion: HandshakeProbeStepStatus.succeeded,
      config: HandshakeProbeStepStatus.succeeded,
      icp: HandshakeProbeStepStatus.running,
      rsaKey: HandshakeProbeStepStatus.idle,
    );
    final FortuneApiResponse<Object?> icpResp = await client.getJson('/getIcp');
    if (FortuneNetworkErrorSanitizer.looksLikeHtmlPayload(
      rawBody: icpResp.data,
    )) {
      onStepProgress?.call(
        apiVersion: HandshakeProbeStepStatus.succeeded,
        config: HandshakeProbeStepStatus.succeeded,
        icp: HandshakeProbeStepStatus.failed,
        rsaKey: HandshakeProbeStepStatus.idle,
      );
      throw const UnexpectedHtmlResponseException();
    }
    final String icpText = _extractScalarString(icpResp.data);

    onStepProgress?.call(
      apiVersion: HandshakeProbeStepStatus.succeeded,
      config: HandshakeProbeStepStatus.succeeded,
      icp: HandshakeProbeStepStatus.succeeded,
      rsaKey: HandshakeProbeStepStatus.running,
    );
    final FortuneApiResponse<Object?> rsaResp =
        await client.getJson('/getRsaPublicKey');
    if (FortuneNetworkErrorSanitizer.looksLikeHtmlPayload(
      rawBody: rsaResp.data,
    )) {
      onStepProgress?.call(
        apiVersion: HandshakeProbeStepStatus.succeeded,
        config: HandshakeProbeStepStatus.succeeded,
        icp: HandshakeProbeStepStatus.succeeded,
        rsaKey: HandshakeProbeStepStatus.failed,
      );
      throw const UnexpectedHtmlResponseException();
    }
    final String rsaPub = _extractScalarString(rsaResp.data);
    if (rsaPub.isEmpty) {
      onStepProgress?.call(
        apiVersion: HandshakeProbeStepStatus.succeeded,
        config: HandshakeProbeStepStatus.succeeded,
        icp: HandshakeProbeStepStatus.succeeded,
        rsaKey: HandshakeProbeStepStatus.failed,
      );
      throw StateError('服务器未返回有效的登录加密公钥，请检查服务器配置');
    }

    onStepProgress?.call(
      apiVersion: HandshakeProbeStepStatus.succeeded,
      config: HandshakeProbeStepStatus.succeeded,
      icp: HandshakeProbeStepStatus.succeeded,
      rsaKey: HandshakeProbeStepStatus.succeeded,
    );

    return Stage1FourStepProbeReport(
      resolvedOrigin: origin,
      apiVersion: apiVersion,
      config: configDto,
      icpRecordText: icpText,
      rsaPublicKeyBase64: rsaPub,
    );
  }

  /// 拉取图形验证码（`GET /captchaImage`）；命中 `429` 或业务码 `102` 统一转化为 `CaptchaRateLimitedException`。
  Future<CaptchaDto> fetchCaptcha(ServerOriginKey origin) async {
    final FortuneApiClient client = apiClientResolver(origin);
    try {
      final FortuneApiResponse<Object?> resp =
          await client.getJson('/captchaImage');
      if (resp.httpStatus == 429 || resp.code == FortuneBizCodes.rateLimited) {
        throw CaptchaRateLimitedException(message: resp.message);
      }
      return CaptchaDto.fromJson(_asJsonMap(resp.data));
    } on FortuneBusinessException catch (e) {
      if (e.bizCode == FortuneBizCodes.rateLimited || e.bizCode == -429) {
        throw CaptchaRateLimitedException(message: e.message);
      }
      rethrow;
    } on DioException catch (e) {
      if (e.response?.statusCode == 429) {
        throw const CaptchaRateLimitedException(
          message: '图形验证码请求过于频繁，请冷却 8 秒后重试',
        );
      }
      rethrow;
    }
  }

  /// RSA PKCS#1 v1.5 口令加密登录（`POST /login`），成功后原子写入 `ActiveSessionVault` 并更新 `ActiveScopeCubit`。
  Future<TokenDto> loginAndEstablishSession({
    required ServerOriginKey origin,
    required String username,
    required String plainPassword,
    required String rsaPublicKeyBase64,
    required bool isCaptchaOn,
    String serverTimezone = kDefaultServerTimezone,
    String apiVersion = '',
    String captchaCode = '',
    String captchaCodeKey = '',
  }) async {
    final String cleanUser = username.trim();
    if (cleanUser.isEmpty || plainPassword.trim().isEmpty) {
      throw ArgumentError('登录用户名与口令均不能为空白');
    }
    if (isCaptchaOn &&
        (captchaCode.trim().isEmpty || captchaCodeKey.trim().isEmpty)) {
      throw ArgumentError('服务端已启用图形验证码，请输入图形验证码后登录');
    }

    final PasswordTransportPayload encrypted =
        rsaEncryptor.buildPasswordTransportPayload(
      operation: PasswordTransportOperation.login,
      plainPassword: plainPassword,
      rsaPublicKeyBase64: rsaPublicKeyBase64,
    );

    final Map<String, Object?> payload = <String, Object?>{
      'username': cleanUser,
      'password': encrypted.passwordFieldValue,
      if (isCaptchaOn) ...<String, Object?>{
        'captchaCode': captchaCode.trim(),
        'captchaCodeKey': captchaCodeKey.trim(),
      },
    };

    final FortuneApiClient client = apiClientResolver(origin);
    final FortuneApiResponse<Object?> resp =
        await client.postJson('/login', body: payload);
    final TokenDto tokenDto = TokenDto.fromJson(_asJsonMap(resp.data));
    if (tokenDto.token.isEmpty) {
      throw const FortuneBusinessException(
        bizCode: -1,
        message: '登录响应未携带有效会话令牌',
      );
    }

    final int loggedInUserId = tokenDto.currentUser.userInfo.userId;
    final PersistedActiveScopeRecord? persistedScope =
        await activeScopeCubit.readPersistedScopeForAccount(
      serverId: origin.originId,
      userId: loggedInUserId,
    );

    await _syncCurrentActiveScopeToMultiSessionIfPresent();
    final ActiveSessionRecord establishedRecord =
        await activeSessionVault.establishSession(
      serverId: origin.originId,
      serverBaseUrl: origin.originUrl,
      userId: loggedInUserId,
      jwtToken: tokenDto.token,
      apiPrefix: origin.apiPrefix,
      serverTimezone: serverTimezone,
    );
    await secureVault?.write(
      namespace: VaultNamespace.activeSession,
      key: LegacyStorageKeys.v3CachedUserInfo,
      value: tokenDto.currentUser.toJsonString(),
    );
    if (origin.scheme.toLowerCase() == 'https') {
      await clearLegacyPendingHttpUpgradeNotice();
    }

    // 【工程约束 / 防误报】必须先完成 `MultiSessionVaultStore.upsertSession` 落盘，再向 `ActiveScopeCubit` 广播新会话！
    // 否则 `AuthOnboardingCubit._scopeSyncSub` 监听到 `hasAuthenticatedSession = true` 后立即并发触发 `updateScopeSnapshot`，
    // 不仅在旧会话已存在时产生读写竞争，还可能在最新 JWT 尚未入仓前用旧条目快照回写。
    if (multiSessionVaultStore != null) {
      await multiSessionVaultStore!.upsertSession(
        MultiSessionEntry(
          profileId: MultiSessionEntry.buildProfileId(
            serverOriginUrl: origin.originUrl,
            apiPathPrefix: origin.apiPrefix,
            userId: loggedInUserId,
          ),
          serverOrigin: origin.originUrl,
          serverId: origin.originId,
          apiPathPrefix: origin.apiPrefix,
          apiVersion: apiVersion,
          serverTimezone: serverTimezone,
          userId: loggedInUserId,
          username: tokenDto.currentUser.userInfo.username,
          nickname: tokenDto.currentUser.userInfo.nickname,
          avatar: tokenDto.currentUser.userInfo.avatar,
          jwtToken: tokenDto.token,
          jwtExpiresAtEpochSeconds:
              establishedRecord.jwtExpiresAtEpochSeconds ??
                  ActiveSessionVault.extractJwtExpOrConservativeFallback(
                    tokenDto.token,
                  ),
          groupId: persistedScope?.groupId,
          groupRoleCode: persistedScope?.groupRole.numericCode,
          groupName: persistedScope?.groupName ?? '',
          bookId: persistedScope?.bookId,
          bookName: persistedScope?.bookName ?? '',
          baseCurrency: persistedScope?.baseCurrency ?? 'CNY',
          cachedUserInfoJson: tokenDto.currentUser.toJsonString(),
          lastActiveAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );
    }

    activeScopeCubit.establishAuthenticatedSession(
      serverId: origin.originId,
      userId: loggedInUserId,
      username: tokenDto.currentUser.userInfo.username,
      currentUser: tokenDto.currentUser,
      apiPrefix: origin.apiPrefix,
      serverTimezone: serverTimezone,
      roleKey: tokenDto.currentUser.roleKey,
      permissions: tokenDto.currentUser.permissions,
      groupId: persistedScope?.groupId,
      groupRole: persistedScope?.groupRole,
      bookId: persistedScope?.bookId,
      baseCurrency: persistedScope?.baseCurrency ?? 'CNY',
      activeGroupName: persistedScope?.groupName ?? '',
      activeBookName: persistedScope?.bookName ?? '',
    );
    appLockController?.bindLockedSessionAnchor(
      serverOrigin: origin,
      username: tokenDto.currentUser.userInfo.username,
      userId: loggedInUserId,
    );

    logger?.info(
      'auth_login',
      '账号 ${tokenDto.currentUser.userInfo.username} 在节点 ${origin.originId} 建立受认证会话',
    );
    return tokenDto;
  }

  /// 注册用户名实时唯一性预检（`POST /{userName}/checkRepeat`；服务端返回 `true` 代表已重复占用）。
  Future<bool> checkUsernameRepeated({
    required ServerOriginKey origin,
    required String username,
  }) async {
    final String clean = username.trim();
    if (clean.isEmpty) {
      return false;
    }
    final FortuneApiClient client = apiClientResolver(origin);
    final String encodedUser = Uri.encodeComponent(clean);
    final FortuneApiResponse<Object?> resp =
        await client.postJson('/$encodedUser/checkRepeat');
    if (resp.data is bool) {
      return resp.data! as bool;
    }
    final String text = resp.data?.toString().trim().toLowerCase() ?? '';
    return text == 'true';
  }

  /// 拉取自助注册动态多角色列表（`GET /getAllowRegisterRoles` -> `List<RoleDto>`）。
  Future<List<RoleDto>> fetchAllowRegisterRoles(ServerOriginKey origin) async {
    final FortuneApiClient client = apiClientResolver(origin);
    final FortuneApiResponse<Object?> resp =
        await client.getJson('/getAllowRegisterRoles');
    final Object? rawList = resp.data;
    if (rawList is! Iterable) {
      return const <RoleDto>[];
    }
    final List<RoleDto> roles = <RoleDto>[];
    for (final Object? item in rawList) {
      if (item is Map) {
        roles.add(
          RoleDto.fromJson(
            item.map(
              (Object? k, Object? v) =>
                  MapEntry<String, Object?>(k.toString(), v),
            ),
          ),
        );
      }
    }
    return List<RoleDto>.unmodifiable(roles);
  }

  /// 提交自助注册（`POST /register` · 严格按 `M0-S2 passwordRsaTransportSupported` 能力位分流）。
  Future<void> submitRegistration({
    required ServerOriginKey origin,
    required RegisterAccountSubmitCommand command,
    required bool isCaptchaOn,
    required String? rsaPublicKeyBase64,
    required bool? passwordRsaTransportSupported,
  }) async {
    final PasswordTransportPayload passwordPayload =
        rsaEncryptor.buildPasswordTransportPayload(
      operation: PasswordTransportOperation.register,
      plainPassword: command.plainPassword,
      rsaPublicKeyBase64: rsaPublicKeyBase64,
      passwordRsaTransportSupported: passwordRsaTransportSupported,
    );

    final Map<String, Object?> body = <String, Object?>{
      'username': command.username.trim(),
      'nickname': command.nickname.trim(),
      'roleId': command.roleId,
      'password': passwordPayload.passwordFieldValue,
      'phoneNumber': command.phoneNumber.trim(),
      'email': command.email.trim(),
      'sex': command.sex,
      ...passwordPayload.toAdaptiveFlagFields(),
      if (isCaptchaOn) ...<String, Object?>{
        'captchaCode': command.captchaCode.trim(),
        'captchaCodeKey': command.captchaCodeKey.trim(),
      },
    };

    final FortuneApiClient client = apiClientResolver(origin);
    await client.postJson('/register', body: body);
  }

  /// 单拍探测当前登录账号的默认分组与启用分组列表（`GET /fortune/group/getDefaultGroupId` + `GET /fortune/group/getEnableList`）。
  /// 若服务端异步建组尚未落库完成，返回 `null` 由上层 `5.25s` 6 拍状态机继续退避轮询。
  Future<DefaultGroupBootstrapSnapshot?> probeDefaultGroupOnce(
    ServerOriginKey origin, {
    int? preferredGroupId,
    int? preferredBookId,
  }) async {
    final FortuneApiClient client = apiClientResolver(origin);
    final FortuneApiResponse<Object?> defaultIdResp =
        await client.getJson('/fortune/group/getDefaultGroupId');
    final int? defaultGroupId = _tryParsePositiveInt(defaultIdResp.data);
    if (defaultGroupId == null) {
      return null;
    }

    final FortuneApiResponse<Object?> listResp =
        await client.getJson('/fortune/group/getEnableList');
    final List<FortuneGroupSummaryDto> groups =
        _decodeGroupSummaryList(listResp.data);
    if (groups.isEmpty) {
      return null;
    }

    FortuneGroupSummaryDto? matched;
    if (preferredGroupId != null && preferredGroupId > 0) {
      for (final FortuneGroupSummaryDto g in groups) {
        if (g.groupId == preferredGroupId) {
          matched = g;
          break;
        }
      }
    }
    if (matched == null) {
      for (final FortuneGroupSummaryDto g in groups) {
        if (g.groupId == defaultGroupId) {
          matched = g;
          break;
        }
      }
    }
    final FortuneGroupSummaryDto activeGroup = matched ?? groups.first;

    List<FortuneBookSummaryDto> books = const <FortuneBookSummaryDto>[];
    try {
      final FortuneApiResponse<Object?> booksResp = await client.getJson(
        '/fortune/book/base/${activeGroup.groupId}/getEnableList',
      );
      books = _decodeBookSummaryList(booksResp.data);
    } on Object {
      books = const <FortuneBookSummaryDto>[];
    }

    FortuneBookSummaryDto? activeBook;
    if (preferredBookId != null &&
        preferredBookId > 0 &&
        activeGroup.groupId == preferredGroupId) {
      for (final FortuneBookSummaryDto b in books) {
        if (b.bookId == preferredBookId) {
          activeBook = b;
          break;
        }
      }
    }
    if (activeBook == null && activeGroup.defaultBookId != null) {
      for (final FortuneBookSummaryDto b in books) {
        if (b.bookId == activeGroup.defaultBookId) {
          activeBook = b;
          break;
        }
      }
    }
    activeBook ??= books.isNotEmpty ? books.first : null;

    return DefaultGroupBootstrapSnapshot(
      defaultGroupId: defaultGroupId,
      activeGroup: activeGroup,
      enabledGroups: groups,
      activeBook: activeBook,
      enabledBooks: books,
    );
  }

  /// 修改当前登录账号密码（`PUT /system/user/profile/password`）：
  /// 1. 严格按 `M0-S2 passwordRsaTransportSupported` 能力位分流加密 `oldPassword` 与 `newPassword`；
  /// 2. 改密成功后立即执行 `ActiveSessionVault.evictActiveSessionAndBumpEpoch()`（`sessionEpoch++`，`jwtToken == null`）；
  /// 3. 同步触发鸿蒙桌面卡片图 7F 墓碑清零，且 **100% 保留设备级 `fortune.v3.app_lock.verifier` 本地 PIN 锁**！
  Future<void> changeLoginPasswordAndEvictSession({
    required ServerOriginKey origin,
    required String oldPassword,
    required String newPassword,
    required String? rsaPublicKeyBase64,
    required bool? passwordRsaTransportSupported,
  }) async {
    if (oldPassword.trim().isEmpty) {
      throw ArgumentError('原密码不能为空');
    }
    if (newPassword.length < 6 || newPassword.length > 50) {
      throw ArgumentError('新密码长度必须处于 6~50 位之间');
    }
    if (newPassword == oldPassword) {
      throw ArgumentError('新密码不能与原密码相同');
    }

    final PasswordTransportPayload oldPayload =
        rsaEncryptor.buildPasswordTransportPayload(
      operation: PasswordTransportOperation.changePassword,
      plainPassword: oldPassword,
      rsaPublicKeyBase64: rsaPublicKeyBase64,
      passwordRsaTransportSupported: passwordRsaTransportSupported,
    );
    final PasswordTransportPayload newPayload =
        rsaEncryptor.buildPasswordTransportPayload(
      operation: PasswordTransportOperation.changePassword,
      plainPassword: newPassword,
      rsaPublicKeyBase64: rsaPublicKeyBase64,
      passwordRsaTransportSupported: passwordRsaTransportSupported,
    );

    final Map<String, Object?> body = <String, Object?>{
      'oldPassword': oldPayload.passwordFieldValue,
      'newPassword': newPayload.passwordFieldValue,
      ...newPayload.toAdaptiveFlagFields(),
    };

    final FortuneApiClient client = apiClientResolver(origin);
    await client.putJson('/system/user/profile/password', body: body);

    final int? pwdUserId = activeSessionVault.currentRecord.userId ??
        activeScopeCubit.state.snapshot.userId;
    final String pwdUsername = activeScopeCubit.state.username;
    if (multiSessionVaultStore != null && pwdUserId != null && pwdUserId > 0) {
      await multiSessionVaultStore!.purgeForUserScopeAndVerifyEmpty(
        serverOriginId: origin.originId,
        userId: pwdUserId,
        username: pwdUsername,
      );
    }
    if (savedLoginCredentialVault != null && pwdUsername.trim().isNotEmpty) {
      await savedLoginCredentialVault!.purgeForUserScopeAndVerifyEmpty(
        serverOriginId: origin.originId,
        username: pwdUsername,
      );
    }
    await activeSessionVault.evictActiveSessionAndBumpEpoch();
    await secureVault?.delete(
      namespace: VaultNamespace.activeSession,
      key: LegacyStorageKeys.v3CachedUserInfo,
    );
    activeScopeCubit.invalidateSessionEpoch(
      reason: 'PASSWORD_CHANGED_RELOGIN_REQUIRED',
    );
    appLockController?.bindLockedSessionAnchor(
      serverOrigin: null,
      username: '',
      userId: null,
    );
    if (ohosSnapshotBridge != null) {
      await ohosSnapshotBridge!.purgeLegacyAndEnsureEmpty();
    }
    logger?.security(
      'pwd_change',
      '登录密码修改成功：已递增 sessionEpoch 清空活跃 JWT 并保留本机应用锁 verifier',
    );
  }

  /// 安全主动退出登录（`POST /logout` + `ServerRevocationOutboxStore` 离线防丢队列 + 鸿蒙卡片墓碑清零 + 保留本机 PIN）。
  Future<void> logoutSafely({ServerOriginKey? explicitOrigin}) async {
    final ActiveSessionRecord currentRec = activeSessionVault.currentRecord;
    ServerOriginKey? resolvedOrigin;
    if (currentRec.serverBaseUrl.trim().isNotEmpty) {
      try {
        resolvedOrigin = validateAndNormalizeOrigin(
          currentRec.serverBaseUrl,
          explicitApiPrefix: currentRec.apiPrefix,
        );
      } on Object {
        resolvedOrigin = null;
      }
    }
    resolvedOrigin ??= explicitOrigin;

    final int? logoutUserId =
        currentRec.userId ?? activeScopeCubit.state.snapshot.userId;
    if (currentRec.hasActiveJwt && resolvedOrigin != null) {
      await outboxStore.enqueueDeduplicatedAndVerifyReadback(
        serverOriginKey: resolvedOrigin.originId,
        logoutUrl: resolvedOrigin.logoutUrl,
        oldJwt: currentRec.jwtToken!,
        jwtExpEpochSeconds: currentRec.jwtExpiresAtEpochSeconds ??
            ActiveSessionVault.extractJwtExpOrConservativeFallback(
              currentRec.jwtToken!,
            ),
        userId: logoutUserId,
      );
    }
    if (multiSessionVaultStore != null && logoutUserId != null && logoutUserId > 0) {
      final String targetOriginId = resolvedOrigin?.originId ?? currentRec.serverId;
      if (targetOriginId.isNotEmpty) {
        await multiSessionVaultStore!.purgeForUserScopeAndVerifyEmpty(
          serverOriginId: targetOriginId,
          userId: logoutUserId,
        );
      }
    }

    await activeSessionVault.evictActiveSessionAndBumpEpoch();
    await secureVault?.delete(
      namespace: VaultNamespace.activeSession,
      key: LegacyStorageKeys.v3CachedUserInfo,
    );
    activeScopeCubit.invalidateSessionEpoch(reason: 'USER_INITIATED_LOGOUT');
    appLockController?.bindLockedSessionAnchor(
      serverOrigin: null,
      username: '',
      userId: null,
    );
    if (ohosSnapshotBridge != null) {
      await ohosSnapshotBridge!.purgeLegacyAndEnsureEmpty();
    }

    try {
      await outboxStore.flushOutbox();
    } on Object catch (e) {
      logger?.warning(
        'auth_logout',
        '主动登出时在线 POST /logout 暂未可达，旧票已安全留存于 ServerRevocationOutboxStore 待联网补发: $e',
      );
    }
  }

  /// 将当前活跃账本作用域同步回 `MultiSessionVaultStore`，保证切走后再切回能精准恢复上次浏览的分组与账本。
  Future<void> _syncCurrentActiveScopeToMultiSessionIfPresent() async {
    if (multiSessionVaultStore == null) {
      return;
    }
    final ActiveSessionRecord curRec = activeSessionVault.currentRecord;
    final ActiveScopeState scopeState = activeScopeCubit.state;
    final int? curUid = curRec.userId ?? scopeState.snapshot.userId;
    if (!curRec.hasActiveJwt || curUid == null || curUid <= 0) {
      return;
    }
    await multiSessionVaultStore!.updateScopeSnapshot(
      serverId: curRec.serverId,
      userId: curUid,
      groupId: scopeState.snapshot.groupId,
      groupRoleCode: scopeState.groupRole?.numericCode,
      groupName: scopeState.activeGroupName,
      bookId: scopeState.snapshot.bookId,
      bookName: scopeState.activeBookName,
      baseCurrency: scopeState.snapshot.baseCurrency,
    );
  }

  /// 多服务器 / 多账号无感免密秒切：
  /// **铁律：切换 != 退出！绝不对原会话调用 `/logout`，原会话 Token 完好保留在 `MultiSessionVaultStore` 中；**
  /// 原子切换 `ActiveSessionVault`、`ActiveScopeCubit` 与 `AppLockController` 锚点。
  Future<ServerOriginKey> activateSavedMultiSession(
    MultiSessionEntry target,
  ) async {
    await _syncCurrentActiveScopeToMultiSessionIfPresent();
    final ServerOriginKey targetOrigin = validateAndNormalizeOrigin(
      target.serverOrigin,
      explicitApiPrefix: target.apiPathPrefix,
    );

    await activeSessionVault.establishSession(
      serverId: targetOrigin.originId,
      serverBaseUrl: targetOrigin.originUrl,
      userId: target.userId,
      jwtToken: target.jwtToken,
      apiPrefix: targetOrigin.apiPrefix,
      serverTimezone: target.serverTimezone,
    );

    CurrentLoginUserDto? restoredUser;
    if (target.cachedUserInfoJson != null &&
        target.cachedUserInfoJson!.trim().isNotEmpty) {
      try {
        restoredUser = CurrentLoginUserDto.fromJson(
          _asJsonMap(target.cachedUserInfoJson),
        );
      } on Object {
        restoredUser = null;
      }
      await secureVault?.write(
        namespace: VaultNamespace.activeSession,
        key: LegacyStorageKeys.v3CachedUserInfo,
        value: target.cachedUserInfoJson!,
      );
    } else {
      restoredUser = CurrentLoginUserDto(
        userInfo: UserDto(
          userId: target.userId,
          username: target.username,
          nickname: target.nickname,
          avatar: target.avatar ?? '',
        ),
        roleKey: '',
        permissions: const <String>{},
      );
      await secureVault?.write(
        namespace: VaultNamespace.activeSession,
        key: LegacyStorageKeys.v3CachedUserInfo,
        value: restoredUser.toJsonString(),
      );
    }

    final PersistedActiveScopeRecord? persistedScope =
        await activeScopeCubit.readPersistedScopeForAccount(
      serverId: targetOrigin.originId,
      userId: target.userId,
    );

    final int? effectiveGroupId = target.groupId ?? persistedScope?.groupId;
    final GroupRole? effectiveRole =
        GroupRole.tryParseWire(target.groupRoleCode) ??
            persistedScope?.groupRole;
    final int? effectiveBookId = target.bookId ?? persistedScope?.bookId;
    final String effectiveGroupName = target.groupName.trim().isNotEmpty
        ? target.groupName.trim()
        : (persistedScope?.groupName ?? '');
    final String effectiveBookName = target.bookName.trim().isNotEmpty
        ? target.bookName.trim()
        : (persistedScope?.bookName ?? '');
    final String effectiveCurrency = target.baseCurrency.trim().isNotEmpty
        ? target.baseCurrency.trim()
        : (persistedScope?.baseCurrency ?? 'CNY');

    if (multiSessionVaultStore != null) {
      await multiSessionVaultStore!.upsertSession(
        target.copyWith(
          groupId: effectiveGroupId,
          groupRoleCode: effectiveRole?.numericCode,
          groupName: effectiveGroupName,
          bookId: effectiveBookId,
          bookName: effectiveBookName,
          baseCurrency: effectiveCurrency,
          lastActiveAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );
    }

    activeScopeCubit.establishAuthenticatedSession(
      serverId: targetOrigin.originId,
      userId: target.userId,
      username: target.username,
      currentUser: restoredUser,
      apiPrefix: targetOrigin.apiPrefix,
      serverTimezone: target.serverTimezone,
      roleKey: restoredUser?.roleKey ?? '',
      permissions: restoredUser?.permissions ?? const <String>{},
      groupId: effectiveGroupId,
      groupRole: effectiveRole,
      bookId: effectiveBookId,
      baseCurrency: effectiveCurrency,
      activeGroupName: effectiveGroupName,
      activeBookName: effectiveBookName,
    );
    appLockController?.bindLockedSessionAnchor(
      serverOrigin: targetOrigin,
      username: target.username,
      userId: target.userId,
    );
    return targetOrigin;
  }

  /// 在切换抽屉中显式移除某个非当前活跃会话：从 `MultiSessionVaultStore` 删除并送入 `ServerRevocationOutboxStore` 吊销其 Token。
  Future<void> removeInactiveSavedSession(MultiSessionEntry target) async {
    await multiSessionVaultStore?.removeSession(target.profileId);
    try {
      final ServerOriginKey targetOrigin = validateAndNormalizeOrigin(
        target.serverOrigin,
        explicitApiPrefix: target.apiPathPrefix,
      );
      if (target.jwtToken.trim().isNotEmpty) {
        await outboxStore.enqueueDeduplicatedAndVerifyReadback(
          serverOriginKey: targetOrigin.originId,
          logoutUrl: targetOrigin.logoutUrl,
          oldJwt: target.jwtToken,
          jwtExpEpochSeconds: target.jwtExpiresAtEpochSeconds,
          userId: target.userId,
        );
        await outboxStore.flushOutbox(
          filterServerOriginKey: targetOrigin.originId,
        );
      }
    } on Object catch (e) {
      logger?.warning(
        'multi_session_remove',
        '移除非当前会话时在线 /logout 暂未可达，已保留在 ServerRevocationOutboxStore 待补发: $e',
      );
    }
  }

  static String _extractScalarString(Object? raw) {
    if (raw == null) {
      return '';
    }
    if (raw is String) {
      return raw.trim();
    }
    if (raw is Map) {
      final Object? nested =
          raw['version'] ?? raw['apiVersion'] ?? raw['icp'] ?? raw['key'];
      return nested?.toString().trim() ?? jsonEncode(raw);
    }
    return raw.toString().trim();
  }

  static Map<String, Object?> _asJsonMap(Object? raw) {
    if (raw is Map) {
      return raw.map(
        (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
      );
    }
    if (raw is String && raw.trim().startsWith('{')) {
      try {
        final Object? decoded = jsonDecode(raw.trim());
        if (decoded is Map) {
          return decoded.map(
            (Object? k, Object? v) =>
                MapEntry<String, Object?>(k.toString(), v),
          );
        }
      } on FormatException {
        return const <String, Object?>{};
      }
    }
    return const <String, Object?>{};
  }

  static int? _tryParsePositiveInt(Object? raw) {
    final int? parsed = switch (raw) {
      final int v => v,
      final num v => v.toInt(),
      final String s => int.tryParse(s.trim()),
      _ => null,
    };
    if (parsed == null || parsed <= 0) {
      return null;
    }
    return parsed;
  }

  static List<FortuneGroupSummaryDto> _decodeGroupSummaryList(Object? raw) {
    if (raw is! Iterable) {
      return const <FortuneGroupSummaryDto>[];
    }
    final List<FortuneGroupSummaryDto> out = <FortuneGroupSummaryDto>[];
    for (final Object? item in raw) {
      if (item is Map) {
        final FortuneGroupSummaryDto dto = FortuneGroupSummaryDto.fromJson(
          item.map(
            (Object? k, Object? v) =>
                MapEntry<String, Object?>(k.toString(), v),
          ),
        );
        if (dto.groupId > 0) {
          out.add(dto);
        }
      }
    }
    return out;
  }

  static List<FortuneBookSummaryDto> _decodeBookSummaryList(Object? raw) {
    if (raw is! Iterable) {
      return const <FortuneBookSummaryDto>[];
    }
    final List<FortuneBookSummaryDto> out = <FortuneBookSummaryDto>[];
    for (final Object? item in raw) {
      if (item is Map) {
        final FortuneBookSummaryDto dto = FortuneBookSummaryDto.fromJson(
          item.map(
            (Object? k, Object? v) =>
                MapEntry<String, Object?>(k.toString(), v),
          ),
        );
        if (dto.bookId > 0) {
          out.add(dto);
        }
      }
    }
    return out;
  }
}

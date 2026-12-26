import 'dart:convert';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/network/async_mutex.dart';
import 'package:fortuneboot/core/network/fortune_api_client.dart';
import 'package:fortuneboot/core/network/https_only_endpoint_guard.dart';
import 'package:fortuneboot/core/platform/biometric_port.dart';
import 'package:fortuneboot/core/platform/secure_vault_port.dart';
import 'package:fortuneboot/core/security/active_session_vault.dart';
import 'package:fortuneboot/core/security/app_lock_verifier_format.dart';
import 'package:fortuneboot/core/security/rsa_password_encryptor.dart';
import 'package:fortuneboot/core/storage/app_lock_migration_gate.dart';
import 'package:fortuneboot/core/storage/legacy_storage_keys.dart';
import 'package:fortuneboot/core/storage/sanitized_ring_logger.dart';
import 'package:meta/meta.dart';

/// 可注入单调递增时钟源接口（严格免疫系统墙钟 `DateTime.now()` 回拨/前拨篡改）。
abstract interface class MonotonicElapsedSource {
  Duration get elapsed;
}

/// 基于 Dart `Stopwatch` 的生产级单调递增时钟实现。
class StopwatchMonotonicSource implements MonotonicElapsedSource {
  StopwatchMonotonicSource() : _stopwatch = Stopwatch()..start();

  final Stopwatch _stopwatch;

  @override
  Duration get elapsed => _stopwatch.elapsed;
}

/// 供单测与集成测试确定性推进流逝时间的受控单调时钟桩。
class ControllableMonotonicSource implements MonotonicElapsedSource {
  ControllableMonotonicSource({Duration initial = Duration.zero})
      : _elapsed = initial;

  Duration _elapsed;

  @override
  Duration get elapsed => _elapsed;

  void advance(Duration delta) {
    if (delta.isNegative) {
      throw ArgumentError.value(delta, 'delta', '单调时钟严禁负向回退');
    }
    _elapsed += delta;
  }
}

/// 切入后台重锁宽限期三档枚举（对齐《卷 B-02 §3.4》：`0m / 1m / 5m`）。
enum AppLockGracePeriod {
  immediate('immediate', Duration.zero),
  oneMinute('1m', Duration(minutes: 1)),
  fiveMinutes('5m', Duration(minutes: 5));

  const AppLockGracePeriod(this.storageCode, this.duration);

  final String storageCode;
  final Duration duration;

  static AppLockGracePeriod fromStorageCode(String? raw) {
    for (final AppLockGracePeriod item in values) {
      if (item.storageCode == raw) {
        return item;
      }
    }
    return AppLockGracePeriod.immediate;
  }
}

/// 应用锁顶层视图状态模式。
enum AppLockOverlayMode {
  /// 未开启应用锁或已完成合法解锁。
  unlocked,

  /// 通道一：`6~12` 位可变长数字 PIN 解锁（支持迁移未知长度静默核验）。
  pinUnlock,

  /// 通道二（阶段 A）：旧版 `method == pattern` 一次性纯离线 `3x3` 九宫格核验。
  legacyPatternVerify,

  /// 通道二（阶段 B）：旧手势离线核验通过后强制原地升级为 `6~12` 位数字 PIN。
  patternUpgradePinSetup,

  /// 通道三：`CorruptedLockRecoveryRequired` 或「忘记 PIN / 手势」只读锁节点联机 RSA 恢复。
  onlineRecovery,
}

/// 联机身份恢复子阶段。
enum OnlineRecoveryStage {
  /// 第一步：只读锁定 `serverOrigin + username`，输入登录口令（及条件图形验证码）走 `POST /login` RSA 验密。
  verifyAccountPassword,

  /// 第二步：联机身份核验一致后，设置并二次确认全新的 `6~12` 位数字 PIN。
  setNewPinAfterOnlineAuth,
}

/// 新设 / 升级 `6~12` 位数字 PIN 二次确认步骤。
enum NewPinSetupStep {
  enterFirstPin,
  confirmSecondPin,
}

/// `AppLockController` 不可变视图状态快照（`L4B` 纯领域状态，零 UI 耦合）。
@immutable
class AppLockViewState extends Equatable {
  const AppLockViewState({
    this.initialized = false,
    this.enabled = false,
    this.isLocked = false,
    this.corruptedRecoveryRequired = false,
    this.corruptedReason,
    this.userRequestedForgotRecovery = false,
    this.method = LegacyLockMethod.pin,
    this.biometricEnabled = false,
    this.preferredUnlock = 'pin',
    this.gracePeriod = AppLockGracePeriod.immediate,
    this.knownPinLength,
    this.overlayMode = AppLockOverlayMode.unlocked,
    this.onlineRecoveryStage = OnlineRecoveryStage.verifyAccountPassword,
    this.pinSetupStep = NewPinSetupStep.enterFirstPin,
    this.pinBuffer = '',
    this.setupFirstPinDraft = '',
    this.setupCurrentPinBuffer = '',
    this.failedAttempts = 0,
    this.cooldownRemainingSeconds = 0,
    this.isBusy = false,
    this.isBiometricAuthenticating = false,
    this.lockedServerOrigin,
    this.lockedServerDisplayUrl = '',
    this.lockedUsername = '',
    this.lockedUserId,
    this.isCaptchaRequired = false,
    this.captchaCodeKey = '',
    this.captchaImageBase64 = '',
    this.errorMessage,
    this.statusNotice,
  });

  final bool initialized;
  final bool enabled;
  final bool isLocked;
  final bool corruptedRecoveryRequired;
  final String? corruptedReason;
  final bool userRequestedForgotRecovery;
  final LegacyLockMethod method;
  final bool biometricEnabled;
  final String preferredUnlock;
  final AppLockGracePeriod gracePeriod;
  final int? knownPinLength;
  final AppLockOverlayMode overlayMode;
  final OnlineRecoveryStage onlineRecoveryStage;
  final NewPinSetupStep pinSetupStep;
  final String pinBuffer;
  final String setupFirstPinDraft;
  final String setupCurrentPinBuffer;
  final int failedAttempts;
  final int cooldownRemainingSeconds;
  final bool isBusy;
  final bool isBiometricAuthenticating;
  final ServerOriginKey? lockedServerOrigin;
  final String lockedServerDisplayUrl;
  final String lockedUsername;
  final int? lockedUserId;
  final bool isCaptchaRequired;
  final String captchaCodeKey;
  final String captchaImageBase64;
  final String? errorMessage;
  final String? statusNotice;

  bool get isInCooldown => cooldownRemainingSeconds > 0;

  bool get hasLockedOnlineSession =>
      lockedServerOrigin != null && lockedUsername.trim().isNotEmpty;

  /// 是否允许调用本地生物识别（`corruptedRecoveryRequired` 或主动联机恢复或冷却期内 100% 硬阻断）。
  bool get canTriggerBiometric =>
      enabled &&
      isLocked &&
      biometricEnabled &&
      !corruptedRecoveryRequired &&
      overlayMode != AppLockOverlayMode.onlineRecovery &&
      overlayMode != AppLockOverlayMode.patternUpgradePinSetup &&
      !isInCooldown &&
      !isBusy &&
      !isBiometricAuthenticating;

  AppLockViewState copyWith({
    bool? initialized,
    bool? enabled,
    bool? isLocked,
    bool? corruptedRecoveryRequired,
    String? corruptedReason,
    bool clearCorruptedReason = false,
    bool? userRequestedForgotRecovery,
    LegacyLockMethod? method,
    bool? biometricEnabled,
    String? preferredUnlock,
    AppLockGracePeriod? gracePeriod,
    int? knownPinLength,
    bool clearKnownPinLength = false,
    AppLockOverlayMode? overlayMode,
    OnlineRecoveryStage? onlineRecoveryStage,
    NewPinSetupStep? pinSetupStep,
    String? pinBuffer,
    String? setupFirstPinDraft,
    String? setupCurrentPinBuffer,
    int? failedAttempts,
    int? cooldownRemainingSeconds,
    bool? isBusy,
    bool? isBiometricAuthenticating,
    ServerOriginKey? lockedServerOrigin,
    bool clearLockedServerOrigin = false,
    String? lockedServerDisplayUrl,
    String? lockedUsername,
    int? lockedUserId,
    bool clearLockedUserId = false,
    bool? isCaptchaRequired,
    String? captchaCodeKey,
    String? captchaImageBase64,
    String? errorMessage,
    bool clearError = false,
    String? statusNotice,
    bool clearNotice = false,
  }) {
    return AppLockViewState(
      initialized: initialized ?? this.initialized,
      enabled: enabled ?? this.enabled,
      isLocked: isLocked ?? this.isLocked,
      corruptedRecoveryRequired:
          corruptedRecoveryRequired ?? this.corruptedRecoveryRequired,
      corruptedReason: clearCorruptedReason
          ? null
          : (corruptedReason ?? this.corruptedReason),
      userRequestedForgotRecovery:
          userRequestedForgotRecovery ?? this.userRequestedForgotRecovery,
      method: method ?? this.method,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      preferredUnlock: preferredUnlock ?? this.preferredUnlock,
      gracePeriod: gracePeriod ?? this.gracePeriod,
      knownPinLength:
          clearKnownPinLength ? null : (knownPinLength ?? this.knownPinLength),
      overlayMode: overlayMode ?? this.overlayMode,
      onlineRecoveryStage: onlineRecoveryStage ?? this.onlineRecoveryStage,
      pinSetupStep: pinSetupStep ?? this.pinSetupStep,
      pinBuffer: pinBuffer ?? this.pinBuffer,
      setupFirstPinDraft: setupFirstPinDraft ?? this.setupFirstPinDraft,
      setupCurrentPinBuffer:
          setupCurrentPinBuffer ?? this.setupCurrentPinBuffer,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      cooldownRemainingSeconds:
          cooldownRemainingSeconds ?? this.cooldownRemainingSeconds,
      isBusy: isBusy ?? this.isBusy,
      isBiometricAuthenticating:
          isBiometricAuthenticating ?? this.isBiometricAuthenticating,
      lockedServerOrigin: clearLockedServerOrigin
          ? null
          : (lockedServerOrigin ?? this.lockedServerOrigin),
      lockedServerDisplayUrl:
          lockedServerDisplayUrl ?? this.lockedServerDisplayUrl,
      lockedUsername: lockedUsername ?? this.lockedUsername,
      lockedUserId:
          clearLockedUserId ? null : (lockedUserId ?? this.lockedUserId),
      isCaptchaRequired: isCaptchaRequired ?? this.isCaptchaRequired,
      captchaCodeKey: captchaCodeKey ?? this.captchaCodeKey,
      captchaImageBase64: captchaImageBase64 ?? this.captchaImageBase64,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      statusNotice: clearNotice ? null : (statusNotice ?? this.statusNotice),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        initialized,
        enabled,
        isLocked,
        corruptedRecoveryRequired,
        corruptedReason,
        userRequestedForgotRecovery,
        method,
        biometricEnabled,
        preferredUnlock,
        gracePeriod,
        knownPinLength,
        overlayMode,
        onlineRecoveryStage,
        pinSetupStep,
        pinBuffer,
        setupFirstPinDraft,
        setupCurrentPinBuffer,
        failedAttempts,
        cooldownRemainingSeconds,
        isBusy,
        isBiometricAuthenticating,
        lockedServerOrigin,
        lockedServerDisplayUrl,
        lockedUsername,
        lockedUserId,
        isCaptchaRequired,
        captchaCodeKey,
        captchaImageBase64,
        errorMessage,
        statusNotice,
      ];
}

/// 好记 v3.0 应用锁三通道解锁、单调时钟宽限防绕过与只读锁节点联机恢复状态机
/// （严格对齐《卷 B-02 §3.4》《卷 C-01 §1.4.1.1 / §3.2 UML 图 2》）。
class AppLockController extends Cubit<AppLockViewState> {
  AppLockController({
    required SecureVaultPort secureVault,
    required LegacyVerifierDriver legacyVerifierDriver,
    BiometricPort? biometricPort,
    ActiveSessionVault? activeSessionVault,
    FortuneApiClient? Function(ServerOriginKey origin)? apiClientResolver,
    RsaPasswordEncryptor rsaEncryptor = const RsaPasswordEncryptor(),
    Pbkdf2AppLockCredentialCodec credentialCodec =
        const Pbkdf2AppLockCredentialCodec(),
    MonotonicElapsedSource? monotonicSource,
    SanitizedRingLogger? logger,
    Future<void> Function()? onCorruptedFlagClearedHook,
    Future<void> Function()? onUnauthenticatedResetHook,
    this.maxAttemptsBeforeCooldown = 5,
    this.cooldownDuration = const Duration(seconds: 30),
  })  : _vault = secureVault,
        _legacyVerifierDriver = legacyVerifierDriver,
        _biometricPort = biometricPort,
        _activeSessionVault = activeSessionVault,
        _apiClientResolver = apiClientResolver,
        _rsaEncryptor = rsaEncryptor,
        _codec = credentialCodec,
        _monotonic = monotonicSource ?? StopwatchMonotonicSource(),
        _logger = logger,
        _onCorruptedFlagClearedHook = onCorruptedFlagClearedHook,
        _onUnauthenticatedResetHook = onUnauthenticatedResetHook,
        super(const AppLockViewState());

  static const int minPinLength = 6;
  static const int maxPinLength = 12;
  static final RegExp _singleDigitRegex = RegExp(r'^\d$');

  final SecureVaultPort _vault;
  final LegacyVerifierDriver _legacyVerifierDriver;
  final BiometricPort? _biometricPort;
  final ActiveSessionVault? _activeSessionVault;
  final FortuneApiClient? Function(ServerOriginKey origin)? _apiClientResolver;
  final RsaPasswordEncryptor _rsaEncryptor;
  final Pbkdf2AppLockCredentialCodec _codec;
  final MonotonicElapsedSource _monotonic;
  final SanitizedRingLogger? _logger;
  final Future<void> Function()? _onCorruptedFlagClearedHook;
  final Future<void> Function()? _onUnauthenticatedResetHook;
  final int maxAttemptsBeforeCooldown;
  final Duration cooldownDuration;

  final AsyncMutex _inputMutex = AsyncMutex();

  Duration? _backgroundEnteredAtMonotonic;
  Duration? _cooldownUntilMonotonic;
  bool _biometricLifecycleInterrupted = false;
  bool _skipNextResumeLockAfterBiometric = false;
  bool _onlineConfigLoaded = false;

  /// 更新锁屏联机恢复只读绑定的活跃会话锚点（严禁从锁屏 UI 用户输入覆盖！）。
  void bindLockedSessionAnchor({
    required ServerOriginKey? serverOrigin,
    required String username,
    required int? userId,
  }) {
    final String nextDisplayUrl =
        serverOrigin == null ? '' : serverOrigin.baseUri.toString();
    final String nextUsername = username.trim();
    if (state.lockedServerOrigin != serverOrigin) {
      _onlineConfigLoaded = false;
    }
    if (state.lockedServerOrigin == serverOrigin &&
        state.lockedServerDisplayUrl == nextDisplayUrl &&
        state.lockedUsername == nextUsername &&
        state.lockedUserId == userId) {
      return;
    }
    emit(
      state.copyWith(
        lockedServerOrigin: serverOrigin,
        clearLockedServerOrigin: serverOrigin == null,
        lockedServerDisplayUrl: nextDisplayUrl,
        lockedUsername: nextUsername,
        lockedUserId: userId,
        clearLockedUserId: userId == null,
      ),
    );
  }

  /// 从 `ActiveSessionRecord.serverId` 或完整 URL 安全解析 `ServerOriginKey`。
  static ServerOriginKey? tryParseOriginFromServerId({
    required String serverId,
    String apiPrefix = '',
  }) {
    final String clean = serverId.trim();
    if (clean.isEmpty) {
      return null;
    }
    final String candidateUrl =
        clean.contains('://') ? clean : 'https://$clean';
    final Uri? uri = Uri.tryParse(candidateUrl);
    if (uri == null || uri.host.isEmpty) {
      return null;
    }
    final String scheme =
        uri.scheme.isEmpty ? 'https' : uri.scheme.toLowerCase();
    final HttpsOnlyEndpointGuard guard = HttpsOnlyEndpointGuard(
      allowDebugLoopbackHttp: scheme == 'http',
    );
    try {
      return ServerOriginKey.fromHostPort(
        host: uri.host,
        port: uri.hasPort ? uri.port : (scheme == 'http' ? 80 : 443),
        apiPrefix: apiPrefix,
        scheme: scheme,
        endpointGuard: guard,
      );
    } on EndpointSecurityException {
      return null;
    }
  }

  /// 实时回读底层 `ActiveSessionVault` / `SecureVaultPort`：
  /// 若内存会话锚点为空但保险箱内实存非空活跃 `jwtToken`（如未登录冷启动后运行期新登录了账号），
  /// 自动以底层活跃会话补齐只读节点与用户名锚点，彻底消除运行期新登录后的联机恢复死锁。
  Future<bool> hydrateSessionAnchorFromVaultIfNeeded({
    bool forceReloadFromVault = false,
  }) async {
    if (!forceReloadFromVault && state.hasLockedOnlineSession) {
      return true;
    }
    final ({
      ActiveSessionRecord record,
      ServerOriginKey? origin,
      String username,
      int? userId,
    }) live = await _readLiveActiveSessionFromVault();
    if (!live.record.hasActiveJwt) {
      return state.hasLockedOnlineSession;
    }
    if (live.origin != null &&
        (live.username.isNotEmpty || !state.hasLockedOnlineSession)) {
      bindLockedSessionAnchor(
        serverOrigin: live.origin,
        username: live.username,
        userId: live.userId,
      );
    }
    return state.hasLockedOnlineSession;
  }

  /// `#3 applock_recovery` 弹窗与 `HigAppLockOverlay` 联机恢复统一预备入口：
  /// 先按需从 `ActiveSessionVault` 回读水合活跃会话锚点，再准备受认证节点验证码配置。
  Future<void> prepareModalOrOverlayOnlineRecovery() async {
    if (!state.hasLockedOnlineSession) {
      await hydrateSessionAnchorFromVaultIfNeeded(forceReloadFromVault: true);
    }
    if (state.isLocked) {
      if (state.overlayMode != AppLockOverlayMode.onlineRecovery) {
        await enterForgotCredentialOnlineRecovery();
      }
      return;
    }
    emit(
      state.copyWith(
        onlineRecoveryStage: OnlineRecoveryStage.verifyAccountPassword,
        clearError: true,
        clearNotice: true,
      ),
    );
    await prepareOnlineRecoveryConfig();
  }

  /// 冷启动水合应用锁配置与 `CorruptedLockRecoveryRequired` 硬隔离门禁（首帧挂载前完成）。
  Future<void> initializeOnColdBoot({
    ServerOriginKey? lockedServerOrigin,
    String lockedUsername = '',
    int? lockedUserId,
  }) async {
    final String? enabledRaw = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockEnabled,
    );
    final String? corruptedRaw = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockCorruptedRecoveryRequired,
    );
    String? corruptedReason = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockCorruptedReason,
    );
    final String? methodRaw = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockMethod,
    );
    final String? bioRaw = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockBiometricEnabled,
    );
    final String? preferredRaw = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockPreferredUnlock,
    );
    final String? graceRaw = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockGracePeriod,
    );
    final String? pinLenRaw = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockPinLength,
    );
    final String? storedVerifier = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockVerifier,
    );

    bool corrupted = corruptedRaw == 'true';
    final bool enabled = enabledRaw == 'true' || corrupted;
    final LegacyLockMethod? parsedMethod = switch (methodRaw) {
      'pin' => LegacyLockMethod.pin,
      'pattern' => LegacyLockMethod.pattern,
      _ => null,
    };

    // Fail-closed 二次复核：若 enabled == true 但 verifier 缺失或损坏，立即升级为 CorruptedLockRecoveryRequired
    if (enabled && !corrupted) {
      const AppLockVerifierFormat inspector = AppLockVerifierFormat();
      if (parsedMethod == null) {
        corrupted = true;
        corruptedReason = '应用锁类型缺失或非法';
      } else {
        final VerifierInspectionResult check = inspector.inspect(
          rawVerifier: storedVerifier,
          expectedMethod: parsedMethod,
        );
        if (!check.isValid) {
          corrupted = true;
          corruptedReason = check.failureReason ?? 'verifier 校验串损坏';
        }
      }
      if (corrupted) {
        await _persistVaultEntryWithReadback(
          LegacyStorageKeys.v3AppLockCorruptedRecoveryRequired,
          'true',
        );
        if (corruptedReason != null) {
          await _persistVaultEntryWithReadback(
            LegacyStorageKeys.v3AppLockCorruptedReason,
            corruptedReason,
          );
        }
      }
    }

    final int? parsedPinLen = int.tryParse(pinLenRaw ?? '');
    final int? validPinLen = (parsedPinLen != null &&
            parsedPinLen >= minPinLength &&
            parsedPinLen <= maxPinLength)
        ? parsedPinLen
        : null;
    final AppLockGracePeriod grace =
        AppLockGracePeriod.fromStorageCode(graceRaw);
    final LegacyLockMethod effectiveMethod =
        parsedMethod ?? LegacyLockMethod.pin;

    final AppLockOverlayMode initialMode;
    if (!enabled) {
      initialMode = AppLockOverlayMode.unlocked;
    } else if (corrupted) {
      initialMode = AppLockOverlayMode.onlineRecovery;
    } else if (effectiveMethod == LegacyLockMethod.pattern) {
      initialMode = AppLockOverlayMode.legacyPatternVerify;
    } else {
      initialMode = AppLockOverlayMode.pinUnlock;
    }

    _onlineConfigLoaded = false;
    emit(
      AppLockViewState(
        initialized: true,
        enabled: enabled,
        isLocked: enabled,
        corruptedRecoveryRequired: corrupted,
        corruptedReason: corruptedReason,
        method: effectiveMethod,
        biometricEnabled: bioRaw == 'true',
        preferredUnlock: preferredRaw ?? effectiveMethod.wirePrefix,
        gracePeriod: grace,
        knownPinLength: validPinLen,
        overlayMode: initialMode,
        lockedServerOrigin: lockedServerOrigin,
        lockedServerDisplayUrl: lockedServerOrigin == null
            ? ''
            : lockedServerOrigin.baseUri.toString(),
        lockedUsername: lockedUsername.trim(),
        lockedUserId: lockedUserId,
      ),
    );

    _logger?.security(
      'app_lock',
      '冷启动应用锁门禁水合完成: enabled=$enabled, locked=$enabled, '
          'mode=${initialMode.name}, corrupted=$corrupted, '
          'knownPinLen=${validPinLen ?? "unknown"}',
    );
  }

  /// 修改并持久化三档后台重锁宽限期（`0m / 1m / 5m`）。
  Future<void> setGracePeriod(AppLockGracePeriod next) async {
    await _persistVaultEntryWithReadback(
      LegacyStorageKeys.v3AppLockGracePeriod,
      next.storageCode,
    );
    emit(state.copyWith(gracePeriod: next));
  }

  /// View 6.4 隐私与安全中心：切换本地生物识别辅助解锁开关并落盘回读。
  Future<void> setBiometricUnlockEnabled(bool enabled) async {
    final String nextPreferred = enabled ? 'biometric' : 'pin';
    await _persistVaultEntryWithReadback(
      LegacyStorageKeys.v3AppLockBiometricEnabled,
      '$enabled',
    );
    await _persistVaultEntryWithReadback(
      LegacyStorageKeys.v3AppLockPreferredUnlock,
      nextPreferred,
    );
    emit(
      state.copyWith(
        biometricEnabled: enabled,
        preferredUnlock: nextPreferred,
      ),
    );
  }

  /// View 6.4 隐私与安全中心：在已解锁状态下首次启用或修改 `6~12` 位可变长数字 PIN。
  Future<bool> configurePinFromSettings({
    String? currentPin,
    required String newPin,
    required String confirmPin,
  }) async {
    if (state.isLocked || state.corruptedRecoveryRequired) {
      emit(state.copyWith(errorMessage: '请先解锁应用锁后再修改 PIN 码'));
      return false;
    }
    if (!Pbkdf2AppLockCredentialCodec.isValidPinFormat(newPin)) {
      emit(state.copyWith(errorMessage: '新 PIN 码必须为 6~12 位纯数字'));
      return false;
    }
    if (newPin != confirmPin) {
      emit(state.copyWith(errorMessage: '两次输入的新 PIN 码不一致'));
      return false;
    }
    if (state.enabled) {
      final String candidateOld = (currentPin ?? '').trim();
      if (!Pbkdf2AppLockCredentialCodec.isValidPinFormat(candidateOld)) {
        emit(state.copyWith(errorMessage: '请输入当前正在使用的 6~12 位 PIN 码'));
        return false;
      }
      final String? storedVerifier = await _vault.read(
        namespace: VaultNamespace.appLockVerifier,
        key: LegacyStorageKeys.v3AppLockVerifier,
      );
      if (storedVerifier == null ||
          !await _codec.verifyCredential(
            method: LegacyLockMethod.pin,
            rawCredential: candidateOld,
            storedVerifier: storedVerifier,
          )) {
        emit(state.copyWith(errorMessage: '当前 PIN 码校验未通过'));
        return false;
      }
    }

    final String newVerifier = await _codec.createPinVerifier(newPin);
    final String nextPreferred = state.biometricEnabled ? 'biometric' : 'pin';
    await _persistVaultEntryWithReadback(
      LegacyStorageKeys.v3AppLockEnabled,
      'true',
    );
    await _persistVaultEntryWithReadback(
      LegacyStorageKeys.v3AppLockMethod,
      'pin',
    );
    await _persistVaultEntryWithReadback(
      LegacyStorageKeys.v3AppLockPreferredUnlock,
      nextPreferred,
    );
    await _persistVaultEntryWithReadback(
      LegacyStorageKeys.v3AppLockVerifier,
      newVerifier,
    );
    await _persistVaultEntryWithReadback(
      LegacyStorageKeys.v3AppLockPinLength,
      '${newPin.length}',
    );
    emit(
      state.copyWith(
        enabled: true,
        isLocked: false,
        method: LegacyLockMethod.pin,
        preferredUnlock: nextPreferred,
        knownPinLength: newPin.length,
        clearError: true,
        statusNotice: '已保存 ${newPin.length} 位应用锁 PIN 码',
      ),
    );
    return true;
  }

  /// View 6.4 隐私与安全中心：验证当前 PIN 后关闭设备级应用锁。
  Future<bool> disableAppLockFromSettings({required String currentPin}) async {
    if (!state.enabled) {
      return true;
    }
    if (state.isLocked || state.corruptedRecoveryRequired) {
      emit(state.copyWith(errorMessage: '锁定状态下不可直接关闭应用锁'));
      return false;
    }
    final String candidate = currentPin.trim();
    final String? storedVerifier = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockVerifier,
    );
    if (storedVerifier == null ||
        !await _codec.verifyCredential(
          method: LegacyLockMethod.pin,
          rawCredential: candidate,
          storedVerifier: storedVerifier,
        )) {
      emit(state.copyWith(errorMessage: '当前 PIN 码不正确，无法关闭应用锁'));
      return false;
    }
    await _persistVaultEntryWithReadback(
      LegacyStorageKeys.v3AppLockEnabled,
      'false',
    );
    await _vault.delete(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockVerifier,
    );
    await _vault.delete(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockPinLength,
    );
    emit(
      state.copyWith(
        enabled: false,
        isLocked: false,
        biometricEnabled: false,
        clearKnownPinLength: true,
        overlayMode: AppLockOverlayMode.unlocked,
        clearError: true,
        statusNotice: '已关闭设备级应用锁',
      ),
    );
    return true;
  }

  /// 应用切入 `inactive / hidden / paused` 后台生命周期钩子（同步执行，零帧延迟）。
  void onAppBackgrounded() {
    if (state.isBiometricAuthenticating) {
      _biometricLifecycleInterrupted = true;
      return;
    }
    _skipNextResumeLockAfterBiometric = false;
    if (!state.enabled && !state.corruptedRecoveryRequired) {
      return;
    }
    // 【工程约束 / 防误报】仅记录单调递增时钟流逝锚点，严禁读取 DateTime.now() 墙钟！
    _backgroundEnteredAtMonotonic ??= _monotonic.elapsed;
    if (state.corruptedRecoveryRequired ||
        state.gracePeriod == AppLockGracePeriod.immediate) {
      _engageLockSynchronously();
    }
  }

  /// 应用恢复至 `resumed` 前台生命周期钩子（在卸载高斯防窥盾**之前**同步裁决重锁，确保 0 帧裸露）。
  void onAppForegrounded() {
    if (state.isBiometricAuthenticating) {
      return;
    }
    if (_skipNextResumeLockAfterBiometric) {
      _skipNextResumeLockAfterBiometric = false;
      _backgroundEnteredAtMonotonic = null;
      return;
    }
    if (!state.enabled && !state.corruptedRecoveryRequired) {
      _backgroundEnteredAtMonotonic = null;
      return;
    }
    if (state.corruptedRecoveryRequired) {
      _backgroundEnteredAtMonotonic = null;
      _engageLockSynchronously();
      return;
    }
    final Duration? enteredAt = _backgroundEnteredAtMonotonic;
    _backgroundEnteredAtMonotonic = null;
    if (enteredAt == null) {
      return;
    }
    final Duration awayMonotonic = _monotonic.elapsed - enteredAt;
    if (awayMonotonic >= state.gracePeriod.duration) {
      _engageLockSynchronously();
    }
  }

  void lockImmediately() {
    if (state.enabled || state.corruptedRecoveryRequired) {
      _engageLockSynchronously();
    }
  }

  void _engageLockSynchronously() {
    if (state.isLocked) {
      return;
    }
    // 若内存锚点为空而 ActiveSessionVault 同步镜像存在活跃 JWT，切后台上锁瞬间先行同步补齐节点锚点
    if (!state.hasLockedOnlineSession) {
      final ActiveSessionRecord? mirrorRec = _activeSessionVault?.currentRecord;
      if (mirrorRec != null && mirrorRec.hasActiveJwt) {
        final ServerOriginKey? mirrorOrigin =
            _tryParseOriginFromSessionRecord(mirrorRec);
        if (mirrorOrigin != null) {
          bindLockedSessionAnchor(
            serverOrigin: mirrorOrigin,
            username: state.lockedUsername,
            userId: mirrorRec.userId ?? state.lockedUserId,
          );
        }
      }
    }
    final AppLockOverlayMode targetMode;
    if (state.corruptedRecoveryRequired) {
      targetMode = AppLockOverlayMode.onlineRecovery;
    } else if (state.method == LegacyLockMethod.pattern) {
      targetMode = AppLockOverlayMode.legacyPatternVerify;
    } else {
      targetMode = AppLockOverlayMode.pinUnlock;
    }
    emit(
      state.copyWith(
        isLocked: true,
        overlayMode: targetMode,
        pinBuffer: '',
        setupFirstPinDraft: '',
        setupCurrentPinBuffer: '',
        pinSetupStep: NewPinSetupStep.enterFirstPin,
        clearError: true,
        clearNotice: true,
      ),
    );
    _logger?.security(
      'app_lock',
      '应用锁已置为锁定态: mode=${targetMode.name}, grace=${state.gracePeriod.storageCode}',
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 通道一：6~12 位可变长数字 PIN 输入、静默核验（6..11 位零误锁）与显式确认
  // ══════════════════════════════════════════════════════════════════════════

  /// 在 12 键 PIN 键盘按下 1 位数字（`0~9`）。
  Future<OfflineUnlockDecision?> appendPinDigit(String digit) {
    return _inputMutex.synchronized<OfflineUnlockDecision?>(() async {
      if (state.corruptedRecoveryRequired) {
        return OfflineUnlockDecision.blockedCorruptedRecoveryRequired;
      }
      if (!state.isLocked || state.overlayMode != AppLockOverlayMode.pinUnlock) {
        return null;
      }
      if (_refreshCooldownIfActive()) {
        return OfflineUnlockDecision.invalidCredential;
      }
      if (!_singleDigitRegex.hasMatch(digit)) {
        return null;
      }
      if (state.pinBuffer.length >= maxPinLength) {
        return null;
      }

      final String nextBuffer = '${state.pinBuffer}$digit';
      emit(
        state.copyWith(
          pinBuffer: nextBuffer,
          clearError: true,
          clearNotice: true,
        ),
      );

      final int? knownLen = state.knownPinLength;
      if (knownLen != null) {
        if (nextBuffer.length < knownLen) {
          return null;
        }
        return await _verifyPinAndTransition(
          candidatePin: nextBuffer,
          countFailureOnMismatch: true,
        );
      }

      // 迁移未知长度态（knownPinLength == null）：
      // 1..5 位：仅缓冲；
      // 6..11 位：静默 PBKDF2 核验——命中即解锁并缓存位数；未命中绝不计失败、绝不清缓冲！
      // 第 12 位：达到最大合法位数，未命中计为 1 次真实失败并清空缓冲。
      if (nextBuffer.length < minPinLength) {
        return null;
      }
      final bool isMax12thDigit = nextBuffer.length >= maxPinLength;
      return await _verifyPinAndTransition(
        candidatePin: nextBuffer,
        countFailureOnMismatch: isMax12thDigit,
      );
    });
  }

  /// 退格删除 1 位 PIN 输入。
  void backspacePinDigit() {
    if (!state.isLocked ||
        state.overlayMode != AppLockOverlayMode.pinUnlock ||
        state.pinBuffer.isEmpty) {
      return;
    }
    emit(
      state.copyWith(
        pinBuffer: state.pinBuffer.substring(0, state.pinBuffer.length - 1),
        clearError: true,
      ),
    );
  }

  /// 清空当前已输入 PIN 缓冲。
  void clearPinBuffer() {
    if (!state.isLocked || state.pinBuffer.isEmpty) {
      return;
    }
    emit(state.copyWith(pinBuffer: '', clearError: true));
  }

  /// 用户显式点击 `>= 48x48pt`【确认解锁】按钮。
  Future<OfflineUnlockDecision> submitPinExplicitly() {
    return _inputMutex.synchronized<OfflineUnlockDecision>(() async {
      if (state.corruptedRecoveryRequired) {
        return OfflineUnlockDecision.blockedCorruptedRecoveryRequired;
      }
      if (!state.enabled || !state.isLocked) {
        return OfflineUnlockDecision.lockDisabled;
      }
      if (state.overlayMode != AppLockOverlayMode.pinUnlock) {
        return OfflineUnlockDecision.invalidCredential;
      }
      if (_refreshCooldownIfActive()) {
        return OfflineUnlockDecision.invalidCredential;
      }
      final String candidate = state.pinBuffer;
      if (!Pbkdf2AppLockCredentialCodec.isValidPinFormat(candidate)) {
        emit(
          state.copyWith(
            errorMessage: '请输入 6~12 位数字 PIN 码',
          ),
        );
        return OfflineUnlockDecision.invalidCredential;
      }
      return await _verifyPinAndTransition(
        candidatePin: candidate,
        countFailureOnMismatch: true,
      );
    });
  }

  Future<OfflineUnlockDecision> _verifyPinAndTransition({
    required String candidatePin,
    required bool countFailureOnMismatch,
  }) async {
    final String? storedVerifier = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockVerifier,
    );
    const AppLockVerifierFormat inspector = AppLockVerifierFormat();
    final VerifierInspectionResult check = inspector.inspect(
      rawVerifier: storedVerifier,
      expectedMethod: LegacyLockMethod.pin,
    );
    if (!check.isValid) {
      await _escalateToCorruptedRecovery(
        check.failureReason ?? 'PIN 校验子格式损坏',
      );
      return OfflineUnlockDecision.blockedCorruptedRecoveryRequired;
    }

    final bool matched = await _codec.verifyCredential(
      method: LegacyLockMethod.pin,
      rawCredential: candidatePin,
      storedVerifier: storedVerifier!,
    );

    if (matched) {
      final int matchedLength = candidatePin.length;
      if (state.knownPinLength != matchedLength) {
        await _persistVaultEntryWithReadback(
          LegacyStorageKeys.v3AppLockPinLength,
          '$matchedLength',
        );
      }
      await _legacyVerifierDriver.purgeLegacyVerifier();
      _cooldownUntilMonotonic = null;
      emit(
        state.copyWith(
          isLocked: false,
          overlayMode: AppLockOverlayMode.unlocked,
          knownPinLength: matchedLength,
          pinBuffer: '',
          failedAttempts: 0,
          cooldownRemainingSeconds: 0,
          userRequestedForgotRecovery: false,
          clearError: true,
          clearNotice: true,
        ),
      );
      _logger?.security(
        'app_lock',
        'PIN 解锁通过并完成旧 verifier 延迟清扫 (pinLength=$matchedLength)',
      );
      return OfflineUnlockDecision.unlocked;
    }

    if (!countFailureOnMismatch) {
      // 【铁律】6..11 位静默核验未命中：0 失败计数、0 冷却、保留当前 pinBuffer 继续输入下一位！
      return OfflineUnlockDecision.invalidCredential;
    }

    _recordFailedOfflineAttempt(invalidMessage: 'PIN 码不正确，请重新输入');
    return OfflineUnlockDecision.invalidCredential;
  }

  /// 单飞唤起本地生物识别（`CorruptedLockRecoveryRequired` 或冷却期内 100% 硬阻断）。
  Future<OfflineUnlockDecision> unlockWithBiometric({
    String localizedReason = '验证身份以解锁好记',
  }) async {
    if (state.corruptedRecoveryRequired) {
      return OfflineUnlockDecision.blockedCorruptedRecoveryRequired;
    }
    if (!state.enabled || !state.isLocked) {
      return OfflineUnlockDecision.lockDisabled;
    }
    if (_refreshCooldownIfActive()) {
      return OfflineUnlockDecision.biometricNotAllowedOrFailed;
    }
    if (!state.biometricEnabled ||
        _biometricPort == null ||
        state.overlayMode == AppLockOverlayMode.onlineRecovery ||
        state.overlayMode == AppLockOverlayMode.patternUpgradePinSetup) {
      emit(
        state.copyWith(
          statusNotice: '当前未启用生物识别，请使用数字 PIN 解锁',
        ),
      );
      return OfflineUnlockDecision.biometricNotAllowedOrFailed;
    }

    final String? storedVerifier = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockVerifier,
    );
    const AppLockVerifierFormat inspector = AppLockVerifierFormat();
    if (!inspector
        .inspect(rawVerifier: storedVerifier, expectedMethod: state.method)
        .isValid) {
      await _escalateToCorruptedRecovery('生物识别前置校验检出损坏 verifier');
      return OfflineUnlockDecision.blockedCorruptedRecoveryRequired;
    }

    _biometricLifecycleInterrupted = false;
    emit(
      state.copyWith(
        isBiometricAuthenticating: true,
        clearError: true,
        clearNotice: true,
      ),
    );
    final BiometricAuthOutcome outcome = await _biometricPort
        .authenticateSingleFlight(localizedReason: localizedReason);

    if (outcome == BiometricAuthOutcome.authenticated) {
      if (_biometricLifecycleInterrupted) {
        _skipNextResumeLockAfterBiometric = true;
      }
      _biometricLifecycleInterrupted = false;
      await _legacyVerifierDriver.purgeLegacyVerifier();
      _cooldownUntilMonotonic = null;

      // 若旧版 method == pattern 用户通过生物识别通过核验，同样引导或允许直接进入（此处按离线放行）
      emit(
        state.copyWith(
          isLocked: false,
          isBiometricAuthenticating: false,
          overlayMode: AppLockOverlayMode.unlocked,
          pinBuffer: '',
          failedAttempts: 0,
          cooldownRemainingSeconds: 0,
          clearError: true,
          clearNotice: true,
        ),
      );
      _logger?.security('app_lock', '生物识别单飞解锁成功');
      return OfflineUnlockDecision.unlocked;
    }

    _biometricLifecycleInterrupted = false;
    emit(
      state.copyWith(
        isBiometricAuthenticating: false,
        errorMessage: outcome == BiometricAuthOutcome.canceledByUser
            ? null
            : '生物识别未通过，请输入数字 PIN 解锁',
      ),
    );
    return OfflineUnlockDecision.biometricNotAllowedOrFailed;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 通道二：旧版 method == pattern 一次性纯离线 3x3 九宫格核验 -> 强制升级 6~12 位 PIN
  // ══════════════════════════════════════════════════════════════════════════

  /// 提交用户划出的 `3x3` 九宫格序列（支持直接传入点列表 `0..8`）。
  Future<bool> submitLegacyPatternPoints(List<int> directPoints) {
    return submitLegacyPatternResolution(
      LegacyPatternPathResolver.fromDirectSequence(directPoints),
    );
  }

  /// 按 `traditionalCanonicalCsv` / `directCsv` 双编码纯离线校验旧版九宫格手势（0 网络请求）。
  /// 核验成功后**不直接放行进主舞台**，原地切换至 `patternUpgradePinSetup` 强制设置 6~12 位新 PIN！
  Future<bool> submitLegacyPatternResolution(
    PatternPathResolution resolution,
  ) {
    return _inputMutex.synchronized<bool>(() async {
      if (state.corruptedRecoveryRequired ||
          !state.isLocked ||
          state.overlayMode != AppLockOverlayMode.legacyPatternVerify) {
        return false;
      }
      if (_refreshCooldownIfActive()) {
        return false;
      }
      if (!Pbkdf2AppLockCredentialCodec.isValidPatternPoints(
        resolution.traditionalCanonicalPath,
      )) {
        emit(state.copyWith(errorMessage: '请至少连接 4 个不重复的九宫格节点'));
        return false;
      }

      final String? storedVerifier = await _vault.read(
        namespace: VaultNamespace.appLockVerifier,
        key: LegacyStorageKeys.v3AppLockVerifier,
      );
      const AppLockVerifierFormat inspector = AppLockVerifierFormat();
      final VerifierInspectionResult check = inspector.inspect(
        rawVerifier: storedVerifier,
        expectedMethod: LegacyLockMethod.pattern,
      );
      if (!check.isValid) {
        await _escalateToCorruptedRecovery(
          check.failureReason ?? '九宫格 verifier 损坏',
        );
        return false;
      }

      final bool matched = await _codec.verifyPatternResolution(
        resolution: resolution,
        storedVerifier: storedVerifier!,
      );
      if (!matched) {
        _recordFailedOfflineAttempt(invalidMessage: '手势图案不正确，请重试');
        return false;
      }

      _cooldownUntilMonotonic = null;
      emit(
        state.copyWith(
          overlayMode: AppLockOverlayMode.patternUpgradePinSetup,
          pinSetupStep: NewPinSetupStep.enterFirstPin,
          setupFirstPinDraft: '',
          setupCurrentPinBuffer: '',
          failedAttempts: 0,
          cooldownRemainingSeconds: 0,
          clearError: true,
          statusNotice: '旧手势已离线验证通过，请升级设置 6~12 位新数字 PIN',
        ),
      );
      _logger?.security(
        'app_lock',
        '旧版九宫格手势离线验证通过，已进入 6~12 位数字 PIN 强制升级步骤',
      );
      return true;
    });
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 新设 / 升级 / 联机恢复后的 6~12 位 PIN 录入与二次确认（支持 12 键盲操键盘与直接提交）
  // ══════════════════════════════════════════════════════════════════════════

  void appendSetupPinDigit(String digit) {
    final bool inSetup =
        state.overlayMode == AppLockOverlayMode.patternUpgradePinSetup ||
            state.onlineRecoveryStage ==
                OnlineRecoveryStage.setNewPinAfterOnlineAuth;
    if (!inSetup ||
        !_singleDigitRegex.hasMatch(digit) ||
        state.setupCurrentPinBuffer.length >= maxPinLength) {
      return;
    }
    emit(
      state.copyWith(
        setupCurrentPinBuffer: '${state.setupCurrentPinBuffer}$digit',
        clearError: true,
      ),
    );
  }

  void backspaceSetupPinDigit() {
    if (state.setupCurrentPinBuffer.isEmpty) {
      return;
    }
    emit(
      state.copyWith(
        setupCurrentPinBuffer: state.setupCurrentPinBuffer.substring(
          0,
          state.setupCurrentPinBuffer.length - 1,
        ),
        clearError: true,
      ),
    );
  }

  /// 在新 PIN 设置键盘点击【下一步 / 确认新 PIN】按钮。
  Future<bool> advanceOrCommitSetupPin() async {
    final String current = state.setupCurrentPinBuffer;
    if (!Pbkdf2AppLockCredentialCodec.isValidPinFormat(current)) {
      emit(state.copyWith(errorMessage: '新 PIN 必须为 6~12 位纯数字'));
      return false;
    }
    if (state.pinSetupStep == NewPinSetupStep.enterFirstPin) {
      emit(
        state.copyWith(
          pinSetupStep: NewPinSetupStep.confirmSecondPin,
          setupFirstPinDraft: current,
          setupCurrentPinBuffer: '',
          clearError: true,
          statusNotice: '请再次输入相同的数字 PIN 以确认',
        ),
      );
      return false;
    }
    return await commitNewPinAfterVerification(
      newPin: state.setupFirstPinDraft,
      confirmPin: current,
    );
  }

  /// 完成二次确认后将新 `6~12` 位数字 PIN 原子写入 `fortune.v3.app_lock.verifier`、
  /// 回读 + 本地验密确认后清除 `CorruptedLockRecoveryRequired` 并销毁旧源 `fortune.app_lock.verifier`。
  Future<bool> commitNewPinAfterVerification({
    required String newPin,
    required String confirmPin,
  }) async {
    final bool allowedContext =
        state.overlayMode == AppLockOverlayMode.patternUpgradePinSetup ||
            state.onlineRecoveryStage ==
                OnlineRecoveryStage.setNewPinAfterOnlineAuth;
    if (!allowedContext) {
      return false;
    }
    if (!Pbkdf2AppLockCredentialCodec.isValidPinFormat(newPin)) {
      emit(state.copyWith(errorMessage: '新 PIN 必须为 6~12 位纯数字'));
      return false;
    }
    if (newPin != confirmPin) {
      emit(
        state.copyWith(
          pinSetupStep: NewPinSetupStep.enterFirstPin,
          setupFirstPinDraft: '',
          setupCurrentPinBuffer: '',
          errorMessage: '两次输入的 PIN 不一致，请重新设置',
        ),
      );
      return false;
    }

    emit(state.copyWith(isBusy: true, clearError: true));
    try {
      final String newVerifier = await _codec.createPinVerifier(newPin);
      final String nextPreferred = state.preferredUnlock == 'pattern'
          ? 'pin'
          : (state.biometricEnabled ? state.preferredUnlock : 'pin');

      final Map<String, String> targetEntries = <String, String>{
        LegacyStorageKeys.v3AppLockEnabled: 'true',
        LegacyStorageKeys.v3AppLockMethod: 'pin',
        LegacyStorageKeys.v3AppLockBiometricEnabled:
            '${state.biometricEnabled}',
        LegacyStorageKeys.v3AppLockPreferredUnlock: nextPreferred,
        LegacyStorageKeys.v3AppLockVerifier: newVerifier,
        LegacyStorageKeys.v3AppLockPinLength: '${newPin.length}',
        LegacyStorageKeys.v3AppLockCorruptedRecoveryRequired: 'false',
      };

      for (final MapEntry<String, String> entry in targetEntries.entries) {
        await _persistVaultEntryWithReadback(entry.key, entry.value);
      }
      await _vault.delete(
        namespace: VaultNamespace.appLockVerifier,
        key: LegacyStorageKeys.v3AppLockCorruptedReason,
      );

      // 强制本地回读后做一次真实 PBKDF2 验密自检，确保新锁 100% 可正常解锁后才清除坏锁标志与旧源键！
      final String? readbackVerifier = await _vault.read(
        namespace: VaultNamespace.appLockVerifier,
        key: LegacyStorageKeys.v3AppLockVerifier,
      );
      if (readbackVerifier == null ||
          !await _codec.verifyCredential(
            method: LegacyLockMethod.pin,
            rawCredential: newPin,
            storedVerifier: readbackVerifier,
          )) {
        throw StateError('新 PIN 落盘回读本地验密自检未通过');
      }

      await _onCorruptedFlagClearedHook?.call();
      await _legacyVerifierDriver.purgeLegacyVerifier();
      _cooldownUntilMonotonic = null;

      emit(
        state.copyWith(
          isBusy: false,
          enabled: true,
          isLocked: false,
          corruptedRecoveryRequired: false,
          clearCorruptedReason: true,
          userRequestedForgotRecovery: false,
          method: LegacyLockMethod.pin,
          preferredUnlock: nextPreferred,
          knownPinLength: newPin.length,
          overlayMode: AppLockOverlayMode.unlocked,
          onlineRecoveryStage: OnlineRecoveryStage.verifyAccountPassword,
          pinSetupStep: NewPinSetupStep.enterFirstPin,
          pinBuffer: '',
          setupFirstPinDraft: '',
          setupCurrentPinBuffer: '',
          failedAttempts: 0,
          cooldownRemainingSeconds: 0,
          clearError: true,
          clearNotice: true,
        ),
      );
      _logger?.security(
        'app_lock',
        '新 6~12 位数字 PIN 已落盘回读并完成本地验密确认，旧源 verifier 已擦除 (pinLength=${newPin.length})',
      );
      return true;
    } on Object catch (e) {
      emit(
        state.copyWith(
          isBusy: false,
          errorMessage: '保存新 PIN 失败: $e',
        ),
      );
      return false;
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 通道三：CorruptedLockRecoveryRequired 与「忘记 PIN / 忘记手势」只读锁节点联机恢复
  // ══════════════════════════════════════════════════════════════════════════

  /// 用户在 PIN 或九宫格界面主动点击「忘记 PIN / 忘记旧手势，联机验证恢复」。
  Future<void> enterForgotCredentialOnlineRecovery() async {
    if (!state.isLocked) {
      return;
    }
    if (!state.hasLockedOnlineSession) {
      await hydrateSessionAnchorFromVaultIfNeeded(forceReloadFromVault: true);
    }
    emit(
      state.copyWith(
        userRequestedForgotRecovery: true,
        overlayMode: AppLockOverlayMode.onlineRecovery,
        onlineRecoveryStage: OnlineRecoveryStage.verifyAccountPassword,
        pinBuffer: '',
        clearError: true,
        clearNotice: true,
      ),
    );
    await prepareOnlineRecoveryConfig();
  }

  /// 仅当**非** `CorruptedLockRecoveryRequired`（用户主动点击忘记）时允许返回本地解锁面板；
  /// 当 `CorruptedLockRecoveryRequired == true` 时 100% 禁止退出联机恢复页！
  void cancelVoluntaryForgotRecovery() {
    if (state.corruptedRecoveryRequired ||
        !state.userRequestedForgotRecovery ||
        state.overlayMode != AppLockOverlayMode.onlineRecovery) {
      return;
    }
    final AppLockOverlayMode fallbackMode =
        state.method == LegacyLockMethod.pattern
            ? AppLockOverlayMode.legacyPatternVerify
            : AppLockOverlayMode.pinUnlock;
    emit(
      state.copyWith(
        userRequestedForgotRecovery: false,
        overlayMode: fallbackMode,
        onlineRecoveryStage: OnlineRecoveryStage.verifyAccountPassword,
        clearError: true,
        clearNotice: true,
      ),
    );
  }

  /// 在只读锁定的受认证 HTTPS 节点上预检 `GET /getConfig` 与条件 `GET /captchaImage`。
  Future<void> prepareOnlineRecoveryConfig({bool forceRefreshCaptcha = false}) async {
    final ServerOriginKey? lockedOrigin = state.lockedServerOrigin;
    if (lockedOrigin == null || _apiClientResolver == null) {
      return;
    }
    final FortuneApiClient? client = _apiClientResolver(lockedOrigin);
    if (client == null) {
      return;
    }
    try {
      final FortuneApiResponse<Object?> cfgResp =
          await client.getJson('/getConfig');
      final Object? cfgData = cfgResp.data;
      final bool captchaOn =
          cfgData is Map && cfgData['isCaptchaOn'] == true;
      _onlineConfigLoaded = true;
      if (!captchaOn) {
        emit(
          state.copyWith(
            isCaptchaRequired: false,
            captchaCodeKey: '',
            captchaImageBase64: '',
          ),
        );
        return;
      }
      if (forceRefreshCaptcha || state.captchaCodeKey.isEmpty) {
        final FortuneApiResponse<Object?> capResp =
            await client.getJson('/captchaImage');
        final Object? capData = capResp.data;
        if (capData is Map) {
          emit(
            state.copyWith(
              isCaptchaRequired: true,
              captchaCodeKey: capData['captchaCodeKey']?.toString() ?? '',
              captchaImageBase64: capData['captchaCodeImg']?.toString() ?? '',
            ),
          );
        }
      }
    } on Object catch (e) {
      _logger?.warning('app_lock_recovery', '拉取联机恢复配置失败: $e');
    }
  }

  /// 在只读锁定的 `lockedServerOrigin` + `lockedUsername` 上执行受认证 HTTPS + RSA `POST /login` 验密。
  ///
  /// 【防伪造服务端绕锁红线】本方法**不接受任何外部传入的 `serverUrl` 或 `username`**，
  /// 100% 强制使用本地活跃会话锚定的 `state.lockedServerOrigin` 与 `state.lockedUsername`！
  Future<bool> verifyOnlineAccountPassword({
    required String plainPassword,
    String captchaCode = '',
    bool allowFromRecoveryModal = false,
  }) async {
    if (state.overlayMode != AppLockOverlayMode.onlineRecovery &&
        !allowFromRecoveryModal) {
      return false;
    }
    if (!state.hasLockedOnlineSession) {
      await hydrateSessionAnchorFromVaultIfNeeded(forceReloadFromVault: true);
    }
    final ServerOriginKey? lockedOrigin = state.lockedServerOrigin;
    final String lockedUser = state.lockedUsername.trim();
    if (lockedOrigin == null || lockedUser.isEmpty || _apiClientResolver == null) {
      emit(
        state.copyWith(
          errorMessage: '本地不存在已认证的活跃节点会话，请使用清空本地会话重新登录',
        ),
      );
      return false;
    }
    if (plainPassword.trim().isEmpty) {
      emit(state.copyWith(errorMessage: '请输入当前账号的登录密码'));
      return false;
    }

    // 【防跨账号串写硬防线 1（验密发包前）】强制实时回读 ActiveSessionVault：
    // 若保险箱内存在活跃会话，断言本次联机恢复目标 (serverOrigin, username/userId) 必须与当前活跃会话严格一致！
    final ({
      ActiveSessionRecord record,
      ServerOriginKey? origin,
      String username,
      int? userId,
    }) preflightLive = await _readLiveActiveSessionFromVault();
    if (preflightLive.record.hasActiveJwt &&
        !_matchesActiveVaultIdentity(
          live: preflightLive,
          targetOrigin: lockedOrigin,
          targetUsername: lockedUser,
          targetUserId: state.lockedUserId,
        )) {
      _logger?.security(
        'app_lock_recovery',
        '拦截跨账号联机恢复尝试：锁定锚点 (${lockedOrigin.originId}, $lockedUser) 与 ActiveSessionVault 当前活跃会话不一致',
      );
      emit(
        state.copyWith(
          isBusy: false,
          errorMessage: '恢复目标账号与本机当前活跃会话不一致，已阻断越权解锁',
        ),
      );
      return false;
    }

    final FortuneApiClient? client = _apiClientResolver(lockedOrigin);
    if (client == null) {
      emit(state.copyWith(errorMessage: '受认证 HTTPS 客户端尚未就绪'));
      return false;
    }

    emit(state.copyWith(isBusy: true, clearError: true));
    try {
      if (!_onlineConfigLoaded) {
        await prepareOnlineRecoveryConfig();
      }
      if (state.isCaptchaRequired && captchaCode.trim().isEmpty) {
        emit(
          state.copyWith(
            isBusy: false,
            errorMessage: '当前实例已开启图形验证码，请输入验证码',
          ),
        );
        return false;
      }

      // 1. 拉取服务端 2048-bit RSA 公钥并执行 PKCS#1 v1.5 口令加密
      final FortuneApiResponse<Object?> rsaResp =
          await client.getJson('/getRsaPublicKey');
      final String rsaPubKey = rsaResp.data?.toString().trim() ?? '';
      if (rsaPubKey.isEmpty) {
        emit(
          state.copyWith(
            isBusy: false,
            errorMessage: '服务端未返回有效 RSA 公钥',
          ),
        );
        return false;
      }

      final String encryptedPassword = _rsaEncryptor
          .buildPasswordTransportPayload(
            operation: PasswordTransportOperation.corruptedLockOnlineRecovery,
            plainPassword: plainPassword,
            rsaPublicKeyBase64: rsaPubKey,
          )
          .passwordFieldValue;

      // 2. 调用 POST /login（严格携带只读锁定的 lockedUser）
      final Map<String, Object?> loginPayload = <String, Object?>{
        'username': lockedUser,
        'password': encryptedPassword,
        'captchaCode': state.isCaptchaRequired ? captchaCode.trim() : '',
        'captchaCodeKey': state.isCaptchaRequired ? state.captchaCodeKey : '',
      };
      final FortuneApiResponse<Object?> loginResp = await client.postJson(
        '/login',
        body: loginPayload,
      );

      final Object? rawData = loginResp.data;
      if (loginResp.code != 0 || rawData is! Map) {
        if (state.isCaptchaRequired) {
          await prepareOnlineRecoveryConfig(forceRefreshCaptcha: true);
        }
        emit(
          state.copyWith(
            isBusy: false,
            errorMessage: loginResp.message.isEmpty
                ? '登录密码核验未通过'
                : loginResp.message,
          ),
        );
        return false;
      }

      final String freshJwt = rawData['token']?.toString().trim() ?? '';
      if (freshJwt.isEmpty) {
        emit(
          state.copyWith(
            isBusy: false,
            errorMessage: '服务端未返回有效会话令牌',
          ),
        );
        return false;
      }

      // 3. 核验返回的账号身份与本地锁定身份一致，防止跨库错位绕锁
      final ({int? userId, String? username}) identity =
          _extractLoginUserIdentity(rawData['currentUser']);
      if (identity.username != null &&
          identity.username!.trim().isNotEmpty &&
          identity.username!.trim().toLowerCase() !=
              lockedUser.toLowerCase()) {
        emit(
          state.copyWith(
            isBusy: false,
            errorMessage: '服务端返回账号与本地锁定账号不一致，已拒绝解锁',
          ),
        );
        return false;
      }
      if (state.lockedUserId != null &&
          state.lockedUserId! > 0 &&
          identity.userId != null &&
          identity.userId! > 0 &&
          identity.userId != state.lockedUserId) {
        emit(
          state.copyWith(
            isBusy: false,
            errorMessage: '服务端返回用户 ID 与本地锁定会话不一致，已拒绝解锁',
          ),
        );
        return false;
      }

      // 4. 【防跨账号串写硬防线 2（写入新 JWT / 解锁前）】再次强制回读 ActiveSessionVault：
      // 断言当前活跃会话与本次验密目标及返回身份严格同构；若不一致，立即硬阻断解锁且绝不覆写 ActiveSessionVault！
      final ({
        ActiveSessionRecord record,
        ServerOriginKey? origin,
        String username,
        int? userId,
      }) postAuthLive = await _readLiveActiveSessionFromVault();
      if (postAuthLive.record.hasActiveJwt) {
        final int? verifiedUid =
            (identity.userId != null && identity.userId! > 0)
                ? identity.userId
                : state.lockedUserId;
        final String verifiedUname =
            (identity.username != null && identity.username!.trim().isNotEmpty)
                ? identity.username!.trim()
                : lockedUser;
        if (!_matchesActiveVaultIdentity(
          live: postAuthLive,
          targetOrigin: lockedOrigin,
          targetUsername: verifiedUname,
          targetUserId: verifiedUid,
        )) {
          _logger?.security(
            'app_lock_recovery',
            '拦截验密后跨账号串写：返回身份 (${lockedOrigin.originId}, $verifiedUname, uid=$verifiedUid) 与 ActiveSessionVault 活跃会话不一致',
          );
          emit(
            state.copyWith(
              isBusy: false,
              errorMessage: '联机核验身份与当前活跃会话不匹配，已阻断覆写与解锁',
            ),
          );
          return false;
        }
      }

      // 5. 原子刷新 ActiveSessionVault 令牌，切换至重设 6~12 位新数字 PIN 阶段
      final ActiveSessionVault? sessionVault = _activeSessionVault;
      if (sessionVault != null) {
        final int resolvedUserId =
            identity.userId ?? postAuthLive.userId ?? state.lockedUserId ?? 0;
        await sessionVault.establishSession(
          serverId: lockedOrigin.originId,
          serverBaseUrl: lockedOrigin.baseUri.toString(),
          userId: resolvedUserId,
          jwtToken: freshJwt,
          apiPrefix: lockedOrigin.apiPrefix,
          serverTimezone: sessionVault.currentRecord.serverTimezone,
        );
        if (rawData['currentUser'] is Map) {
          await _vault.write(
            namespace: VaultNamespace.activeSession,
            key: LegacyStorageKeys.v3CachedUserInfo,
            value: jsonEncode(rawData['currentUser']),
          );
        }
      }

      emit(
        state.copyWith(
          isBusy: false,
          onlineRecoveryStage: OnlineRecoveryStage.setNewPinAfterOnlineAuth,
          pinSetupStep: NewPinSetupStep.enterFirstPin,
          setupFirstPinDraft: '',
          setupCurrentPinBuffer: '',
          clearError: true,
          statusNotice: '联机身份验证通过，请设置 6~12 位全新数字 PIN',
        ),
      );
      _logger?.security(
        'app_lock_recovery',
        '联机 RSA POST /login 身份核验通过 (origin=${lockedOrigin.originId}, user=$lockedUser)',
      );
      return true;
    } on Object catch (e) {
      if (state.isCaptchaRequired) {
        await prepareOnlineRecoveryConfig(forceRefreshCaptcha: true);
      }
      _logger?.warning('app_lock_recovery', '联机恢复请求异常: $e');
      emit(
        state.copyWith(
          isBusy: false,
          errorMessage: '联机密码核验失败: $e',
        ),
      );
      return false;
    }
  }

  /// 当本地根本不存在已登录活跃会话时提供的安全重置出口：
  /// 先彻底驱逐本地残余会话与鸿蒙卡片缓存，再解除坏锁回到全新登录引导态。
  ///
  /// 【底层存储回读硬防线】入口处强制实时回读 `ActiveSessionVault`：
  /// 若保险箱内实存非空活跃 `jwtToken`（说明并非未登录态，如未登录冷启动后运行期新登录了账号），
  /// 严禁无密抹除 `v3AppLockEnabled / v3AppLockVerifier` 或静默丢弃活跃 JWT！
  /// 立即以回读到的活跃会话自动补齐 `bindLockedSessionAnchor` 并拒绝无密重置（引导进入联机口令核验通道）。
  Future<void> evictUnauthenticatedLocalStateAndResetToOnboarding() async {
    final ({
      ActiveSessionRecord record,
      ServerOriginKey? origin,
      String username,
      int? userId,
    }) live = await _readLiveActiveSessionFromVault();
    if (live.record.hasActiveJwt) {
      if (live.origin != null) {
        bindLockedSessionAnchor(
          serverOrigin: live.origin,
          username: live.username,
          userId: live.userId,
        );
      }
      _logger?.security(
        'app_lock_recovery',
        'ActiveSessionVault 回读守卫拦截无密重置：保险箱内存在活跃会话 (${live.record.serverId}, uid=${live.userId})',
      );
      emit(
        state.copyWith(
          isBusy: false,
          overlayMode: state.isLocked
              ? AppLockOverlayMode.onlineRecovery
              : state.overlayMode,
          onlineRecoveryStage: OnlineRecoveryStage.verifyAccountPassword,
          errorMessage: '检测到本机存在活跃已登录会话，禁止无密重置应用锁，请通过联机密码核验恢复',
        ),
      );
      await prepareOnlineRecoveryConfig();
      return;
    }
    if (state.hasLockedOnlineSession) {
      // 若存在已登录会话锚点，严禁通过未登录出口绕过联机验密！
      return;
    }
    emit(state.copyWith(isBusy: true, clearError: true));
    await _activeSessionVault?.evictActiveSessionAndBumpEpoch();
    await _onUnauthenticatedResetHook?.call();

    await _persistVaultEntryWithReadback(
      LegacyStorageKeys.v3AppLockEnabled,
      'false',
    );
    await _persistVaultEntryWithReadback(
      LegacyStorageKeys.v3AppLockCorruptedRecoveryRequired,
      'false',
    );
    await _vault.delete(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockVerifier,
    );
    await _vault.delete(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockCorruptedReason,
    );
    await _onCorruptedFlagClearedHook?.call();
    await _legacyVerifierDriver.purgeLegacyVerifier();

    emit(
      state.copyWith(
        isBusy: false,
        enabled: false,
        isLocked: false,
        corruptedRecoveryRequired: false,
        clearCorruptedReason: true,
        userRequestedForgotRecovery: false,
        overlayMode: AppLockOverlayMode.unlocked,
        clearError: true,
      ),
    );
    _logger?.security(
      'app_lock_recovery',
      '无活跃会话坏锁安全重置：已驱逐本地会话并清理应用锁回退至登录引导',
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 内部辅助：单调冷却退避、坏锁升级与逐字节回读落盘
  // ══════════════════════════════════════════════════════════════════════════

  bool _refreshCooldownIfActive() {
    final Duration? until = _cooldownUntilMonotonic;
    if (until == null) {
      if (state.cooldownRemainingSeconds != 0) {
        emit(state.copyWith(cooldownRemainingSeconds: 0));
      }
      return false;
    }
    final Duration now = _monotonic.elapsed;
    if (now >= until) {
      _cooldownUntilMonotonic = null;
      emit(state.copyWith(cooldownRemainingSeconds: 0, clearError: true));
      return false;
    }
    final int remainingSec =
        ((until - now).inMilliseconds / 1000.0).ceil().clamp(1, 3600);
    emit(
      state.copyWith(
        cooldownRemainingSeconds: remainingSec,
        errorMessage: '尝试次数过多，请等待 $remainingSec 秒后再试',
      ),
    );
    return true;
  }

  void _recordFailedOfflineAttempt({required String invalidMessage}) {
    final int nextFailures = state.failedAttempts + 1;
    if (nextFailures >= maxAttemptsBeforeCooldown) {
      _cooldownUntilMonotonic = _monotonic.elapsed + cooldownDuration;
      final int sec = cooldownDuration.inSeconds;
      emit(
        state.copyWith(
          pinBuffer: '',
          failedAttempts: nextFailures,
          cooldownRemainingSeconds: sec,
          errorMessage: '连续失败 $nextFailures 次，已锁定冷却 $sec 秒',
        ),
      );
      _logger?.security(
        'app_lock',
        '离线解锁连续失败 $nextFailures 次，触发单调时钟冷却 ${sec}s',
      );
      return;
    }
    emit(
      state.copyWith(
        pinBuffer: '',
        failedAttempts: nextFailures,
        cooldownRemainingSeconds: 0,
        errorMessage: '$invalidMessage（已失败 $nextFailures/$maxAttemptsBeforeCooldown 次）',
      ),
    );
  }

  Future<void> _escalateToCorruptedRecovery(String reason) async {
    if (!state.hasLockedOnlineSession) {
      await hydrateSessionAnchorFromVaultIfNeeded(forceReloadFromVault: true);
    }
    await _persistVaultEntryWithReadback(
      LegacyStorageKeys.v3AppLockCorruptedRecoveryRequired,
      'true',
    );
    await _persistVaultEntryWithReadback(
      LegacyStorageKeys.v3AppLockCorruptedReason,
      reason,
    );
    emit(
      state.copyWith(
        enabled: true,
        isLocked: true,
        corruptedRecoveryRequired: true,
        corruptedReason: reason,
        overlayMode: AppLockOverlayMode.onlineRecovery,
        onlineRecoveryStage: OnlineRecoveryStage.verifyAccountPassword,
        pinBuffer: '',
        errorMessage: '本地应用锁凭证异常，请通过联机登录密码核验重设 PIN',
      ),
    );
    _logger?.security('app_lock', '检出损坏 verifier，已升级至联机恢复硬隔离态: $reason');
  }

  Future<void> _persistVaultEntryWithReadback(String key, String value) async {
    await _vault.write(
      namespace: VaultNamespace.appLockVerifier,
      key: key,
      value: value,
    );
    final String? readback = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: key,
    );
    if (readback != value) {
      throw StateError('SecureVault 应用锁键值回读校验失败: $key');
    }
  }

  Future<({
    ActiveSessionRecord record,
    ServerOriginKey? origin,
    String username,
    int? userId,
  })> _readLiveActiveSessionFromVault() async {
    ActiveSessionRecord rec = ActiveSessionRecord.initialEmpty;
    if (_activeSessionVault != null) {
      rec = await _activeSessionVault.loadFromVault();
    } else {
      final String? rawRec = await _vault.read(
        namespace: VaultNamespace.activeSession,
        key: ActiveSessionVault.storageKey,
      );
      if (rawRec != null && rawRec.trim().isNotEmpty) {
        try {
          rec = ActiveSessionRecord.fromJsonString(rawRec);
        } on FormatException {
          rec = ActiveSessionRecord.initialEmpty;
        }
      }
    }
    if (!rec.hasActiveJwt) {
      return (record: rec, origin: null, username: '', userId: null);
    }

    final String? rawCachedUser = await _vault.read(
      namespace: VaultNamespace.activeSession,
      key: LegacyStorageKeys.v3CachedUserInfo,
    );
    ({int? userId, String? username}) cachedIdentity =
        (userId: null, username: null);
    if (rawCachedUser != null && rawCachedUser.trim().isNotEmpty) {
      try {
        cachedIdentity = _extractLoginUserIdentity(jsonDecode(rawCachedUser));
      } on FormatException {
        cachedIdentity = (userId: null, username: null);
      }
    }

    final ServerOriginKey? resolvedOrigin =
        _tryParseOriginFromSessionRecord(rec);
    final int? resolvedUserId = rec.userId ?? cachedIdentity.userId;
    String resolvedUsername = cachedIdentity.username?.trim() ?? '';
    if (resolvedUsername.isEmpty &&
        state.lockedUsername.trim().isNotEmpty &&
        resolvedOrigin != null &&
        state.lockedServerOrigin?.originId == resolvedOrigin.originId &&
        (state.lockedUserId == null ||
            resolvedUserId == null ||
            state.lockedUserId == resolvedUserId)) {
      resolvedUsername = state.lockedUsername.trim();
    }

    return (
      record: rec,
      origin: resolvedOrigin,
      username: resolvedUsername,
      userId: resolvedUserId,
    );
  }

  static ServerOriginKey? _tryParseOriginFromSessionRecord(
    ActiveSessionRecord rec,
  ) {
    final String rawBase = rec.serverBaseUrl.trim();
    if (rawBase.isNotEmpty) {
      final ServerOriginKey? fromBase = tryParseOriginFromServerId(
        serverId: rawBase,
        apiPrefix: rec.apiPrefix,
      );
      if (fromBase != null) {
        return fromBase;
      }
    }
    return tryParseOriginFromServerId(
      serverId: rec.serverId,
      apiPrefix: rec.apiPrefix,
    );
  }

  static bool _matchesActiveVaultIdentity({
    required ({
      ActiveSessionRecord record,
      ServerOriginKey? origin,
      String username,
      int? userId,
    }) live,
    required ServerOriginKey targetOrigin,
    required String targetUsername,
    required int? targetUserId,
  }) {
    final String liveOriginId =
        (live.origin?.originId ?? live.record.serverId).trim();
    if (liveOriginId != targetOrigin.originId.trim()) {
      return false;
    }
    if (live.userId != null &&
        live.userId! > 0 &&
        targetUserId != null &&
        targetUserId > 0 &&
        live.userId != targetUserId) {
      return false;
    }
    if (live.username.trim().isNotEmpty &&
        live.username.trim().toLowerCase() !=
            targetUsername.trim().toLowerCase()) {
      return false;
    }
    return true;
  }

  static ({int? userId, String? username}) _extractLoginUserIdentity(
    Object? currentUserNode,
  ) {
    if (currentUserNode is! Map) {
      return (userId: null, username: null);
    }
    final Object? nestedInfo = currentUserNode['userInfo'];
    final Map<Object?, Object?> target =
        nestedInfo is Map ? nestedInfo : currentUserNode;
    final Object? rawId = target['userId'] ?? currentUserNode['userId'];
    final int? parsedId = switch (rawId) {
      final int v => v,
      final num v => v.toInt(),
      final String s => int.tryParse(s.trim()),
      _ => null,
    };
    final String? parsedUsername = (target['username'] ??
            target['userName'] ??
            currentUserNode['username'] ??
            currentUserNode['userName'])
        ?.toString()
        .trim();
    return (userId: parsedId, username: parsedUsername);
  }
}

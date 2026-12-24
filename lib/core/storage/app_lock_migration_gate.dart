import 'dart:math' as math;

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/platform/biometric_port.dart';
import 'package:fortuneboot/core/platform/secure_vault_port.dart';
import 'package:fortuneboot/core/security/app_lock_verifier_format.dart';
import 'package:fortuneboot/core/storage/legacy_storage_keys.dart';
import 'package:meta/meta.dart';

/// 双源旧应用锁 `fortune.app_lock.verifier` 读取与延迟销毁窄驱动接口。
abstract interface class LegacyVerifierDriver {
  /// 读取旧容器中的 `fortune.app_lock.verifier`（鸿蒙在内存中自动剥离单层 `'fallback:'` 历史前缀）。
  Future<String?> readLegacyVerifier();

  /// 判断旧安全容器中是否仍保留原始 `fortune.app_lock.verifier`。
  Future<bool> hasLegacyVerifier();

  /// 仅在 v3 首次解锁成功或在线验密重置成功后物理删除旧源 `fortune.app_lock.verifier`。
  Future<void> purgeLegacyVerifier();

  /// 剥离鸿蒙旧 `FortunebootOhosSecurityPlugin.ets:314-348` 最多单层 `'fallback:'` 降级前缀。
  static String? stripSingleOhosFallbackPrefix(String? rawValue) {
    if (rawValue == null) {
      return null;
    }
    const String prefix = 'fallback:';
    if (rawValue.startsWith(prefix)) {
      return rawValue.substring(prefix.length);
    }
    return rawValue;
  }
}

/// 纯内存双源旧 `verifier` 驱动桩（支持模拟读取抛异常、鸿蒙 `fallback:` 前缀与延迟销毁核验）。
class InMemoryLegacyVerifierDriver implements LegacyVerifierDriver {
  InMemoryLegacyVerifierDriver({
    this.rawStoredVerifier,
    this.isOhosSource = false,
    this.throwOnReadError,
  });

  String? rawStoredVerifier;
  final bool isOhosSource;
  Object? throwOnReadError;

  @override
  Future<String?> readLegacyVerifier() async {
    if (throwOnReadError != null) {
      // 模拟底层 Keychain/Keystore/HUKS 读取抛出 PlatformException 等异常
      throw throwOnReadError!;
    }
    if (isOhosSource) {
      return LegacyVerifierDriver.stripSingleOhosFallbackPrefix(
        rawStoredVerifier,
      );
    }
    return rawStoredVerifier;
  }

  @override
  Future<bool> hasLegacyVerifier() async => rawStoredVerifier != null;

  @override
  Future<void> purgeLegacyVerifier() async {
    rawStoredVerifier = null;
  }
}

/// 120,000 次 PBKDF2-HMAC-SHA256 应用锁凭证编解码器（100% 二进制兼容旧版 `23bd123` `AppLockVerifier`）。
class Pbkdf2AppLockCredentialCodec {
  const Pbkdf2AppLockCredentialCodec({
    this.iterations = defaultIterations,
    this.pausePeriod = Duration.zero,
  });

  static const int defaultIterations = 120000;
  static const int saltByteLength = 16;
  static const int digestByteLength = 32;

  static final RegExp _pin6To12Regex = RegExp(r'^\d{6,12}$');

  final int iterations;

  /// 【工程约束 / 防误报】默认设为 `Duration.zero` 以在单次微任务内完成 120,000 次 HMAC-SHA256（实测约 15ms），
  /// 既保持与标准 PBKDF2 100% 字节级一致的派生输出，又消除 `Timer(1ms)` 分片让步在受控时钟/生命周期切换下的悬挂窗口。
  final Duration pausePeriod;

  static bool isValidPinFormat(String pin) => _pin6To12Regex.hasMatch(pin);

  static bool isValidPatternPoints(List<int> points) {
    if (points.length < 4 || points.length > 9) {
      return false;
    }
    final Set<int> unique = <int>{};
    for (final int p in points) {
      if (p < 0 || p > 8 || !unique.add(p)) {
        return false;
      }
    }
    return true;
  }

  /// 对齐旧版 `23bd123` `PatternPathResolution.traditionalCanonicalCsv / directCsv` 逗号分隔格式。
  static String encodePatternPoints(List<int> points) => points.join(',');

  Future<String> createPinVerifier(
    String pin, {
    List<int>? deterministicSalt16,
  }) {
    if (!isValidPinFormat(pin)) {
      throw ArgumentError.value(pin, 'pin', 'PIN 必须为 6~12 位纯数字');
    }
    return _deriveVerifier(
      method: LegacyLockMethod.pin,
      rawCredential: pin,
      deterministicSalt16: deterministicSalt16,
    );
  }

  Future<String> createPatternVerifier(
    List<int> points, {
    List<int>? deterministicSalt16,
  }) {
    if (!isValidPatternPoints(points)) {
      throw ArgumentError.value(points, 'points', '手势必须为 4~9 个不重复九宫格点(0..8)');
    }
    return _deriveVerifier(
      method: LegacyLockMethod.pattern,
      rawCredential: encodePatternPoints(points),
      deterministicSalt16: deterministicSalt16,
    );
  }

  Future<bool> verifyCredential({
    required LegacyLockMethod method,
    required String rawCredential,
    required String storedVerifier,
  }) async {
    const AppLockVerifierFormat inspector = AppLockVerifierFormat();
    final VerifierInspectionResult check = inspector.inspect(
      rawVerifier: storedVerifier,
      expectedMethod: method,
    );
    if (!check.isValid) {
      return false;
    }
    final List<int> saltBytes = _decodeLowerHex(check.saltHex32!);
    final List<int> expectedBytes = _decodeLowerHex(check.digestHex64!);

    final Pbkdf2 pbkdf2 = DartPbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: digestByteLength * 8,
      pausePeriod: pausePeriod,
    );
    final SecretKey derived = await pbkdf2.deriveKey(
      secretKey: SecretKeyData(
        _legacyCompatibleSecretInput(method, rawCredential).codeUnits,
      ),
      nonce: saltBytes,
    );
    final List<int> actualBytes = await derived.extractBytes();
    return _constantTimeEquals(actualBytes, expectedBytes);
  }

  /// 兼容旧版 `23bd123` 双路径九宫格编码（依次核验 `traditionalCanonicalCsv` 与 `directCsv`）。
  Future<bool> verifyPatternResolution({
    required PatternPathResolution resolution,
    required String storedVerifier,
  }) async {
    if (isValidPatternPoints(resolution.traditionalCanonicalPath)) {
      final bool matchedCanonical = await verifyCredential(
        method: LegacyLockMethod.pattern,
        rawCredential: resolution.traditionalCanonicalCsv,
        storedVerifier: storedVerifier,
      );
      if (matchedCanonical) {
        return true;
      }
    }
    if (resolution.directCsv != resolution.traditionalCanonicalCsv &&
        isValidPatternPoints(resolution.directPath)) {
      final bool matchedDirect = await verifyCredential(
        method: LegacyLockMethod.pattern,
        rawCredential: resolution.directCsv,
        storedVerifier: storedVerifier,
      );
      if (matchedDirect) {
        return true;
      }
    }
    return false;
  }

  Future<String> _deriveVerifier({
    required LegacyLockMethod method,
    required String rawCredential,
    List<int>? deterministicSalt16,
  }) async {
    final List<int> saltBytes;
    if (deterministicSalt16 != null) {
      if (deterministicSalt16.length != saltByteLength) {
        throw ArgumentError('盐长度必须精确为 16 字节');
      }
      saltBytes = List<int>.of(deterministicSalt16);
    } else {
      final math.Random rng = math.Random.secure();
      saltBytes = List<int>.generate(
        saltByteLength,
        (_) => rng.nextInt(256),
        growable: false,
      );
    }

    final Pbkdf2 pbkdf2 = DartPbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: digestByteLength * 8,
      pausePeriod: pausePeriod,
    );
    final SecretKey derived = await pbkdf2.deriveKey(
      secretKey: SecretKeyData(
        _legacyCompatibleSecretInput(method, rawCredential).codeUnits,
      ),
      nonce: saltBytes,
    );
    final List<int> hashBytes = await derived.extractBytes();
    return '${method.wirePrefix}:${_encodeLowerHex(saltBytes)}:${_encodeLowerHex(hashBytes)}';
  }

  /// 【工程约束 / 防误报】严格对齐旧版 `23bd123` `app_lock_stores.dart:345`
  /// `static String _encode(AppLockMethod method, String value) => '$method:$value';`
  /// 旧版枚举 `toString()` 产出的派生盐前缀为 `'AppLockMethod.pin:<value>'` / `'AppLockMethod.pattern:<value>'`，
  /// 保持字节级一致确保旧版存量用户升级后输入原 PIN / 手势 100% 一次解锁通过。
  static String _legacyCompatibleSecretInput(
    LegacyLockMethod method,
    String value,
  ) =>
      'AppLockMethod.${method.wirePrefix}:$value';

  static String _encodeLowerHex(List<int> bytes) => bytes
      .map((int b) => (b & 0xFF).toRadixString(16).padLeft(2, '0'))
      .join();

  static List<int> _decodeLowerHex(String hex) => <int>[
        for (int i = 0; i < hex.length; i += 2)
          int.parse(hex.substring(i, i + 2), radix: 16),
      ];

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    int diff = a.length ^ b.length;
    final int len = a.length < b.length ? a.length : b.length;
    for (int i = 0; i < len; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}

/// 离线应用锁解锁裁决枚举。
enum OfflineUnlockDecision {
  /// 凭证合法且校验通过，放行进入主界面。
  unlocked,

  /// 应用锁未开启，直接放行。
  lockDisabled,

  /// 凭证错误（PIN / 手势不匹配）。
  invalidCredential,

  /// 生物识别未启用或认证未通过。
  biometricNotAllowedOrFailed,

  /// 命中 `CorruptedLockRecoveryRequired == true` 硬隔离态：
  /// 本地 PIN、手势、生物识别三条离线通道 100% 硬阻断，唯一允许联机 HTTPS 验密重置！
  blockedCorruptedRecoveryRequired,
}

/// 阶段 2 迁移后应用锁门禁状态快照。
@immutable
class AppLockMigrationGateState extends Equatable {
  const AppLockMigrationGateState({
    required this.enabled,
    required this.corruptedRecoveryRequired,
    this.method,
    this.biometricEnabled = false,
    this.preferredUnlock,
    this.corruptedReason,
  });

  final bool enabled;
  final bool corruptedRecoveryRequired;
  final LegacyLockMethod? method;
  final bool biometricEnabled;
  final String? preferredUnlock;
  final String? corruptedReason;

  /// 是否允许任何离线解锁通道（PIN / 手势 / 生物识别）。
  bool get allowsOfflineUnlock => enabled && !corruptedRecoveryRequired;

  /// 是否必须强制路由至受认证 HTTPS 在线验密恢复页。
  bool get mustRouteToOnlinePasswordRecovery =>
      enabled && corruptedRecoveryRequired;

  @override
  List<Object?> get props => <Object?>[
        enabled,
        corruptedRecoveryRequired,
        method,
        biometricEnabled,
        preferredUnlock,
        corruptedReason,
      ];
}

/// 应用锁迁移后离线解锁硬阻断与在线重置恢复裁决控制器（闭合 `G-M1-03` `pin:0:A` 反例门禁）。
class AppLockMigrationGateController {
  AppLockMigrationGateController({
    required SecureVaultPort vault,
    required LegacyVerifierDriver legacyVerifierDriver,
    BiometricPort? biometricPort,
    Pbkdf2AppLockCredentialCodec codec = const Pbkdf2AppLockCredentialCodec(),
    Future<void> Function()? onOnlineResetClearedJournalHook,
  })  : _vault = vault,
        _legacyVerifierDriver = legacyVerifierDriver,
        _biometricPort = biometricPort,
        _codec = codec,
        _onOnlineResetClearedJournalHook = onOnlineResetClearedJournalHook;

  final SecureVaultPort _vault;
  final LegacyVerifierDriver _legacyVerifierDriver;
  final BiometricPort? _biometricPort;
  final Pbkdf2AppLockCredentialCodec _codec;
  final Future<void> Function()? _onOnlineResetClearedJournalHook;

  Future<AppLockMigrationGateState> loadState() async {
    final String? enabledRaw = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockEnabled,
    );
    final String? corruptedRaw = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockCorruptedRecoveryRequired,
    );
    final String? reasonRaw = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockCorruptedReason,
    );
    final bool corrupted = corruptedRaw == 'true';
    final bool enabled = enabledRaw == 'true' || corrupted;
    if (!enabled) {
      return const AppLockMigrationGateState(
        enabled: false,
        corruptedRecoveryRequired: false,
      );
    }

    final String? methodRaw = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockMethod,
    );
    final LegacyLockMethod? method = switch (methodRaw) {
      'pin' => LegacyLockMethod.pin,
      'pattern' => LegacyLockMethod.pattern,
      _ => null,
    };
    final bool bioEnabled = (await _vault.read(
          namespace: VaultNamespace.appLockVerifier,
          key: LegacyStorageKeys.v3AppLockBiometricEnabled,
        )) ==
        'true';
    final String? preferred = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockPreferredUnlock,
    );

    return AppLockMigrationGateState(
      enabled: true,
      corruptedRecoveryRequired: corrupted,
      method: method,
      biometricEnabled: bioEnabled,
      preferredUnlock: preferred,
      corruptedReason: reasonRaw,
    );
  }

  /// 离线通道 1：本地 PIN 码解锁（`corruptedRecoveryRequired == true` 时 100% 硬阻断）。
  Future<OfflineUnlockDecision> tryUnlockWithPin(String pin) async {
    final AppLockMigrationGateState state = await loadState();
    if (state.corruptedRecoveryRequired) {
      return OfflineUnlockDecision.blockedCorruptedRecoveryRequired;
    }
    if (!state.enabled) {
      return OfflineUnlockDecision.lockDisabled;
    }
    if (state.method != LegacyLockMethod.pin) {
      return OfflineUnlockDecision.invalidCredential;
    }
    final String? storedVerifier = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockVerifier,
    );
    if (storedVerifier == null) {
      return OfflineUnlockDecision.blockedCorruptedRecoveryRequired;
    }
    final bool matched = await _codec.verifyCredential(
      method: LegacyLockMethod.pin,
      rawCredential: pin,
      storedVerifier: storedVerifier,
    );
    if (!matched) {
      return OfflineUnlockDecision.invalidCredential;
    }
    await confirmFirstV3UnlockAndPurgeLegacyVerifier();
    return OfflineUnlockDecision.unlocked;
  }

  /// 离线通道 2：本地九宫格手势解锁（`corruptedRecoveryRequired == true` 时 100% 硬阻断）。
  Future<OfflineUnlockDecision> tryUnlockWithPattern(List<int> points) async {
    final AppLockMigrationGateState state = await loadState();
    if (state.corruptedRecoveryRequired) {
      return OfflineUnlockDecision.blockedCorruptedRecoveryRequired;
    }
    if (!state.enabled) {
      return OfflineUnlockDecision.lockDisabled;
    }
    if (state.method != LegacyLockMethod.pattern ||
        !Pbkdf2AppLockCredentialCodec.isValidPatternPoints(points)) {
      return OfflineUnlockDecision.invalidCredential;
    }
    final String? storedVerifier = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockVerifier,
    );
    if (storedVerifier == null) {
      return OfflineUnlockDecision.blockedCorruptedRecoveryRequired;
    }
    final PatternPathResolution resolution =
        LegacyPatternPathResolver.fromDirectSequence(points);
    final bool matched = await _codec.verifyPatternResolution(
      resolution: resolution,
      storedVerifier: storedVerifier,
    );
    if (!matched) {
      return OfflineUnlockDecision.invalidCredential;
    }
    await confirmFirstV3UnlockAndPurgeLegacyVerifier();
    return OfflineUnlockDecision.unlocked;
  }

  /// 离线通道 3：本地生物识别解锁（`corruptedRecoveryRequired == true` 时 100% 硬阻断，绝不调起生物识别放行）。
  Future<OfflineUnlockDecision> tryUnlockWithBiometric({
    String localizedReason = '验证身份以解锁好记',
  }) async {
    final AppLockMigrationGateState state = await loadState();
    if (state.corruptedRecoveryRequired) {
      return OfflineUnlockDecision.blockedCorruptedRecoveryRequired;
    }
    if (!state.enabled) {
      return OfflineUnlockDecision.lockDisabled;
    }
    final String? storedVerifier = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockVerifier,
    );
    const AppLockVerifierFormat format = AppLockVerifierFormat();
    if (state.method == null ||
        !format
            .inspect(rawVerifier: storedVerifier, expectedMethod: state.method!)
            .isValid) {
      return OfflineUnlockDecision.blockedCorruptedRecoveryRequired;
    }
    if (!state.biometricEnabled || _biometricPort == null) {
      return OfflineUnlockDecision.biometricNotAllowedOrFailed;
    }
    final BiometricAuthOutcome outcome = await _biometricPort
        .authenticateSingleFlight(localizedReason: localizedReason);
    if (outcome != BiometricAuthOutcome.authenticated) {
      return OfflineUnlockDecision.biometricNotAllowedOrFailed;
    }
    await confirmFirstV3UnlockAndPurgeLegacyVerifier();
    return OfflineUnlockDecision.unlocked;
  }

  /// 用户在 v3 完成首次合法解锁后，执行第 20 项源键 `fortune.app_lock.verifier` 的延迟物理销毁。
  Future<void> confirmFirstV3UnlockAndPurgeLegacyVerifier() async {
    await _legacyVerifierDriver.purgeLegacyVerifier();
  }

  /// 联机受认证 HTTPS `POST /login` 验密通过后，写入新合法 6~12 位 PIN 校验串并解除 `CorruptedLockRecoveryRequired`。
  Future<void> completeOnlinePasswordReset({
    required String newValidPinVerifier,
  }) async {
    const AppLockVerifierFormat inspector = AppLockVerifierFormat();
    final VerifierInspectionResult check = inspector.inspect(
      rawVerifier: newValidPinVerifier,
      expectedMethod: LegacyLockMethod.pin,
    );
    if (!check.isValid) {
      throw ArgumentError.value(
        newValidPinVerifier,
        'newValidPinVerifier',
        '在线恢复重置必须提供合法 pin:<32位小写hex>:<64位小写hex> 校验串 (${check.failureReason})',
      );
    }

    final Map<String, String> targetEntries = <String, String>{
      LegacyStorageKeys.v3AppLockEnabled: 'true',
      LegacyStorageKeys.v3AppLockMethod: 'pin',
      LegacyStorageKeys.v3AppLockBiometricEnabled: 'false',
      LegacyStorageKeys.v3AppLockPreferredUnlock: 'pin',
      LegacyStorageKeys.v3AppLockVerifier: newValidPinVerifier,
      LegacyStorageKeys.v3AppLockCorruptedRecoveryRequired: 'false',
    };

    for (final MapEntry<String, String> entry in targetEntries.entries) {
      await _vault.write(
        namespace: VaultNamespace.appLockVerifier,
        key: entry.key,
        value: entry.value,
      );
    }
    await _vault.delete(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockCorruptedReason,
    );

    // 逐键回读核验 100% 一致后才销毁旧容器损坏串
    for (final MapEntry<String, String> entry in targetEntries.entries) {
      final String? readback = await _vault.read(
        namespace: VaultNamespace.appLockVerifier,
        key: entry.key,
      );
      if (readback != entry.value) {
        throw StateError('在线重置应用锁回读校验失败: ${entry.key}');
      }
    }

    await _onOnlineResetClearedJournalHook?.call();
    await _legacyVerifierDriver.purgeLegacyVerifier();
  }
}

/// 旧版 `3x3` 九宫格手势双路径解析结果（对齐 `App@23bd123` `pattern_path_resolver.dart`）。
@immutable
class PatternPathResolution extends Equatable {
  PatternPathResolution({
    required List<int> directPath,
    required List<int> traditionalCanonicalPath,
  })  : directPath = List<int>.unmodifiable(directPath),
        traditionalCanonicalPath =
            List<int>.unmodifiable(traditionalCanonicalPath);

  final List<int> directPath;
  final List<int> traditionalCanonicalPath;

  String get directCsv => directPath.join(',');
  String get traditionalCanonicalCsv => traditionalCanonicalPath.join(',');

  @override
  List<Object?> get props => <Object?>[directPath, traditionalCanonicalPath];
}

/// 纯离线 `3x3` 九宫格手势中点自动补齐与双编码解析器（零 UI 依赖，100% 兼容 `App@23bd123`）。
@immutable
class LegacyPatternPathResolver {
  const LegacyPatternPathResolver();

  PatternPathResolution resolveStep({
    required List<int> selectedPath,
    required int endpoint,
  }) =>
      resolve(selectedPath: selectedPath, endpoint: endpoint);

  static PatternPathResolution resolve({
    required List<int> selectedPath,
    required int endpoint,
  }) {
    final List<int> nextDirect = List<int>.of(selectedPath);
    if (_isValidNode(endpoint) && !nextDirect.contains(endpoint)) {
      nextDirect.add(endpoint);
    }
    return PatternPathResolution(
      directPath: nextDirect,
      traditionalCanonicalPath: _buildTraditionalCanonicalPath(nextDirect),
    );
  }

  static PatternPathResolution fromDirectSequence(List<int> rawSequence) {
    final List<int> cleanDirect = <int>[];
    for (final int node in rawSequence) {
      if (_isValidNode(node) && !cleanDirect.contains(node)) {
        cleanDirect.add(node);
      }
    }
    return PatternPathResolution(
      directPath: cleanDirect,
      traditionalCanonicalPath: _buildTraditionalCanonicalPath(cleanDirect),
    );
  }

  static List<int> _buildTraditionalCanonicalPath(List<int> directPath) {
    final List<int> canonical = <int>[];
    for (final int endpoint in directPath) {
      if (!_isValidNode(endpoint) || canonical.contains(endpoint)) {
        continue;
      }
      if (canonical.isNotEmpty) {
        final int? midpoint = _midpointBetween(canonical.last, endpoint);
        if (midpoint != null && !canonical.contains(midpoint)) {
          canonical.add(midpoint);
        }
      }
      canonical.add(endpoint);
    }
    return canonical;
  }

  static int? _midpointBetween(int start, int end) {
    if (!_isValidNode(start) || !_isValidNode(end)) {
      return null;
    }
    final int startRow = start ~/ 3;
    final int startCol = start % 3;
    final int endRow = end ~/ 3;
    final int endCol = end % 3;
    final int rowDelta = (endRow - startRow).abs();
    final int colDelta = (endCol - startCol).abs();
    final bool hasMid = (rowDelta == 2 && (colDelta == 0 || colDelta == 2)) ||
        (colDelta == 2 && rowDelta == 0);
    if (!hasMid) {
      return null;
    }
    return ((startRow + endRow) ~/ 2) * 3 + ((startCol + endCol) ~/ 2);
  }

  static bool _isValidNode(int node) => node >= 0 && node <= 8;
}

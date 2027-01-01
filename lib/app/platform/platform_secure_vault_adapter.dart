import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:fortuneboot/core/network/async_mutex.dart';
import 'package:fortuneboot/core/platform/secure_vault_port.dart';
import 'package:fortuneboot/core/storage/app_lock_migration_gate.dart';
import 'package:fortuneboot/core/storage/legacy_storage_keys.dart';
import 'package:fortuneboot/core/storage/legacy_storage_migrator.dart';
import 'package:fortuneboot_ohos_security/fortuneboot_ohos_security.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// iOS Keychain 存量兼容容器锚定参数（严格对齐旧版 `23bd123` `SecureAppLockSecretStore`）。
const IOSOptions kLegacyCompatibleIosKeychainOptions = IOSOptions(
  accessibility: KeychainAccessibility.unlocked_this_device,
);

/// L1 三端硬件安全金库适配器（Android Keystore / iOS Keychain `unlocked_this_device` / HarmonyOS HUKS）。
///
/// 【工程约束 / 防误报】
/// 1. 显式锁定 `flutter_secure_storage` `10.3.4` 与 `KeychainAccessibility.unlocked_this_device`，防止存量 iOS 升级丢锁；
/// 2. 鸿蒙端走 `FortunebootOhosSecurity` 硬件 HUKS 通道，写入前后强校严禁带 `'fallback:'` 明文降级前缀，并在写后立即回读核验；
/// 3. 7 大 `VaultNamespace` 均通过 `${namespace.storagePrefix}::$key` 物理前缀隔离，配合命名空间键清单支持精确 `clearNamespace`；
/// 4. 通过 `_ioMutex` (`AsyncMutex`) 将原生平台通道读写与 `__namespace_keys_manifest_v1` 键清单维护封装为单一串行原子区，
///    防止移动端高并发 PlatformChannel 调用出现原生 Keychain / Keystore / HUKS 交错与清单撕裂。
class PlatformSecureVaultAdapter implements SecureVaultPort {
  PlatformSecureVaultAdapter({
    FlutterSecureStorage? secureStorage,
    FortunebootOhosSecurity? ohosSecurity,
    String? operatingSystemOverride,
  })  : _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              iOptions: kLegacyCompatibleIosKeychainOptions,
            ),
        _ohosSecurity = ohosSecurity ?? FortunebootOhosSecurity(),
        _operatingSystemOverride = operatingSystemOverride;

  static const String _manifestSubKey = '__namespace_keys_manifest_v1';
  static const String _forbiddenOhosFallbackPrefix = 'fallback:';

  final FlutterSecureStorage _secureStorage;
  final FortunebootOhosSecurity _ohosSecurity;
  final String? _operatingSystemOverride;
  final AsyncMutex _ioMutex = AsyncMutex();

  bool get _isOhos {
    if (_operatingSystemOverride != null) {
      return _operatingSystemOverride == 'ohos';
    }
    return !kIsWeb && Platform.operatingSystem == 'ohos';
  }

  @override
  Future<String?> read({
    required VaultNamespace namespace,
    required String key,
  }) {
    return _ioMutex.synchronized(
      () => _readUnlocked(namespace: namespace, key: key),
    );
  }

  Future<String?> _readUnlocked({
    required VaultNamespace namespace,
    required String key,
  }) async {
    final String qualified = namespace.qualifyKey(key);
    if (_isOhos) {
      final String? raw = await _ohosSecurity.readSecret(qualified);
      if (raw != null && raw.startsWith(_forbiddenOhosFallbackPrefix)) {
        throw StateError(
          '鸿蒙 v3 安全金库检测到禁止的明文降级前缀 ($_forbiddenOhosFallbackPrefix): $qualified',
        );
      }
      return raw;
    }
    return await _secureStorage.read(key: qualified);
  }

  @override
  Future<void> write({
    required VaultNamespace namespace,
    required String key,
    required String value,
  }) async {
    if (value.startsWith(_forbiddenOhosFallbackPrefix)) {
      throw ArgumentError.value(
        value,
        'value',
        'v3 硬件金库严禁写入带 fallback: 降级前缀的秘密值',
      );
    }
    await _ioMutex.synchronized(() async {
      final String qualified = namespace.qualifyKey(key);
      if (_isOhos) {
        await _ohosSecurity.writeSecret(key: qualified, value: value);
        final String? verify = await _ohosSecurity.readSecret(qualified);
        if (verify == null ||
            verify.startsWith(_forbiddenOhosFallbackPrefix) ||
            verify != value) {
          await _ohosSecurity.deleteSecret(qualified);
          throw StateError(
            '鸿蒙 HUKS 硬件金库写入回读校验失败或遭遇禁止降级: $qualified',
          );
        }
      } else {
        await _secureStorage.write(key: qualified, value: value);
      }
      if (key != _manifestSubKey) {
        await _trackKeyInManifest(namespace, key, add: true);
      }
    });
  }

  @override
  Future<void> delete({
    required VaultNamespace namespace,
    required String key,
  }) {
    return _ioMutex.synchronized(() async {
      final String qualified = namespace.qualifyKey(key);
      if (_isOhos) {
        await _ohosSecurity.deleteSecret(qualified);
      } else {
        await _secureStorage.delete(key: qualified);
      }
      if (key != _manifestSubKey) {
        await _trackKeyInManifest(namespace, key, add: false);
      }
    });
  }

  @override
  Future<bool> containsKey({
    required VaultNamespace namespace,
    required String key,
  }) async {
    final String? val = await read(namespace: namespace, key: key);
    return val != null;
  }

  @override
  Future<void> clearNamespace(VaultNamespace namespace) {
    return _ioMutex.synchronized(() async {
      final Set<String> tracked = await _readManifestKeys(namespace);
      for (final String key in tracked) {
        final String qualified = namespace.qualifyKey(key);
        if (_isOhos) {
          await _ohosSecurity.deleteSecret(qualified);
        } else {
          await _secureStorage.delete(key: qualified);
        }
      }
      if (!_isOhos) {
        final Map<String, String> allEntries = await _secureStorage.readAll();
        final String prefix = '${namespace.storagePrefix}::';
        for (final String rawKey in allEntries.keys) {
          if (rawKey.startsWith(prefix)) {
            await _secureStorage.delete(key: rawKey);
          }
        }
      }
      final String manifestQualified = namespace.qualifyKey(_manifestSubKey);
      if (_isOhos) {
        await _ohosSecurity.deleteSecret(manifestQualified);
      } else {
        await _secureStorage.delete(key: manifestQualified);
      }
    });
  }

  Future<Set<String>> _readManifestKeys(VaultNamespace namespace) async {
    final String manifestQualified = namespace.qualifyKey(_manifestSubKey);
    final String? raw = _isOhos
        ? await _ohosSecurity.readSecret(manifestQualified)
        : await _secureStorage.read(key: manifestQualified);
    if (raw == null || raw.isEmpty) {
      return <String>{};
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((Object? e) => e.toString()).toSet();
      }
    } on FormatException {
      // 忽略损坏索引清单
    }
    return <String>{};
  }

  Future<void> _trackKeyInManifest(
    VaultNamespace namespace,
    String key, {
    required bool add,
  }) async {
    final Set<String> keys = await _readManifestKeys(namespace);
    final bool changed = add ? keys.add(key) : keys.remove(key);
    if (!changed) {
      return;
    }
    final String manifestQualified = namespace.qualifyKey(_manifestSubKey);
    final String encoded = jsonEncode(keys.toList(growable: false));
    if (_isOhos) {
      await _ohosSecurity.writeSecret(key: manifestQualified, value: encoded);
    } else {
      await _secureStorage.write(key: manifestQualified, value: encoded);
    }
  }
}

/// L1 双源旧应用锁 `fortune.app_lock.verifier` 读取与延迟销毁真实适配器。
///
/// - Android / iOS：读取 `FlutterSecureStorage(unlocked_this_device)` 原键 `'fortune.app_lock.verifier'`；
/// - HarmonyOS：读取 `FortunebootOhosSecurity.readSecret('fortune.app_lock.verifier')`，
///   若存在旧设备历史 `'fallback:'` 前缀，仅在内存中剥离单层前缀后交由阶段 2 四重强校，绝不回写带前缀值。
class PlatformLegacyVerifierDriver implements LegacyVerifierDriver {
  PlatformLegacyVerifierDriver({
    FlutterSecureStorage? secureStorage,
    FortunebootOhosSecurity? ohosSecurity,
    String? operatingSystemOverride,
  })  : _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              iOptions: kLegacyCompatibleIosKeychainOptions,
            ),
        _ohosSecurity = ohosSecurity ?? FortunebootOhosSecurity(),
        _operatingSystemOverride = operatingSystemOverride;

  final FlutterSecureStorage _secureStorage;
  final FortunebootOhosSecurity _ohosSecurity;
  final String? _operatingSystemOverride;

  bool get _isOhos {
    if (_operatingSystemOverride != null) {
      return _operatingSystemOverride == 'ohos';
    }
    return !kIsWeb && Platform.operatingSystem == 'ohos';
  }

  @override
  Future<String?> readLegacyVerifier() async {
    if (_isOhos) {
      final String? raw = await _ohosSecurity.readSecret(
        LegacyStorageKeys.legacyAppLockVerifier,
      );
      return LegacyVerifierDriver.stripSingleOhosFallbackPrefix(raw);
    }
    return await _secureStorage.read(key: LegacyStorageKeys.legacyAppLockVerifier);
  }

  @override
  Future<bool> hasLegacyVerifier() async {
    if (_isOhos) {
      final String? raw = await _ohosSecurity.readSecret(
        LegacyStorageKeys.legacyAppLockVerifier,
      );
      return raw != null && raw.isNotEmpty;
    }
    return await _secureStorage.containsKey(
      key: LegacyStorageKeys.legacyAppLockVerifier,
    );
  }

  @override
  Future<void> purgeLegacyVerifier() async {
    if (_isOhos) {
      await _ohosSecurity.deleteSecret(LegacyStorageKeys.legacyAppLockVerifier);
      return;
    }
    await _secureStorage.delete(key: LegacyStorageKeys.legacyAppLockVerifier);
  }
}

/// L1 基于 `SharedPreferences` 的生产级偏好键值驱动（对接 `LegacyStorageMigrator`）。
class SharedPreferencesLegacyDriver implements LegacyPreferencesDriver {
  SharedPreferencesLegacyDriver({SharedPreferences? instance})
      : _cached = instance;

  SharedPreferences? _cached;

  Future<SharedPreferences> get _prefs async =>
      _cached ??= await SharedPreferences.getInstance();

  @override
  Future<Object?> readRaw(String key) async => (await _prefs).get(key);

  @override
  Future<String?> readString(String key) async {
    final Object? v = (await _prefs).get(key);
    return v is String ? v : null;
  }

  @override
  Future<int?> readInt(String key) async {
    final Object? v = (await _prefs).get(key);
    return v is int ? v : null;
  }

  @override
  Future<bool?> readBool(String key) async {
    final Object? v = (await _prefs).get(key);
    return v is bool ? v : null;
  }

  @override
  Future<void> writeString(String key, String value) async {
    final bool ok = await (await _prefs).setString(key, value);
    if (!ok) {
      throw StateError('SharedPreferences.setString 失败: $key');
    }
  }

  @override
  Future<void> writeInt(String key, int value) async {
    final bool ok = await (await _prefs).setInt(key, value);
    if (!ok) {
      throw StateError('SharedPreferences.setInt 失败: $key');
    }
  }

  @override
  Future<void> writeBool(String key, bool value) async {
    final bool ok = await (await _prefs).setBool(key, value);
    if (!ok) {
      throw StateError('SharedPreferences.setBool 失败: $key');
    }
  }

  @override
  Future<void> remove(String key) async {
    await (await _prefs).remove(key);
  }

  @override
  Future<bool> containsKey(String key) async => (await _prefs).containsKey(key);
}

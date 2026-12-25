import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fortuneboot/core/crypto/aes_256_gcm_cipher.dart';
import 'package:fortuneboot/core/platform/secure_vault_port.dart';

/// 硬件安全金库密钥读写或即时回读不一致异常。
class DraftKeyringCorruptionException implements Exception {
  const DraftKeyringCorruptionException(this.message);

  final String message;

  @override
  String toString() => 'DraftKeyringCorruptionException: $message';
}

/// 基于 `SecureVaultPort`（`VaultNamespace.draftKeyring`）的作用域主密钥环（对齐《卷 C-01 §7.5 图 7E / §8.2 图 8B》）。
///
/// - 按规范化 `(serverOriginKey, userId)` 隔离存储 32 字节（256-bit）`AES-256-GCM` 对称主密钥 DEK；
/// - 首次生成写入硬件金库时**强制执行即时回读与逐字节恒等比对**；
/// - 提供 [destroyKeysForUserScope] 供 M5 自助销户一键物理销毁该作用域 DEK，使残留密文瞬间密码学不可逆作废。
class DraftKeyringStore {
  DraftKeyringStore({
    required SecureVaultPort secureVault,
    math.Random? random,
  })  : _secureVault = secureVault,
        _random = random ?? math.Random.secure();

  final SecureVaultPort _secureVault;
  final math.Random _random;

  static String scopeVaultKey({
    required String serverOriginKey,
    required int userId,
  }) {
    final String cleanOrigin = serverOriginKey.trim();
    if (cleanOrigin.isEmpty || userId <= 0) {
      throw ArgumentError('DraftKeyringStore 需要非空 serverOriginKey 与正整数 userId');
    }
    return 'dek_v1::$cleanOrigin::$userId';
  }

  /// 读取或首次生成 `(serverOriginKey, userId)` 专属 32 字节 DEK，首次落盘强制回读比对。
  Future<Uint8List> getOrCreateMasterDek({
    required String serverOriginKey,
    required int userId,
  }) async {
    final String vaultKey = scopeVaultKey(
      serverOriginKey: serverOriginKey,
      userId: userId,
    );
    final String? existingBase64 = await _secureVault.read(
      namespace: VaultNamespace.draftKeyring,
      key: vaultKey,
    );
    if (existingBase64 != null && existingBase64.trim().isNotEmpty) {
      final Uint8List? decoded = _tryDecode32Bytes(existingBase64);
      if (decoded != null) {
        return decoded;
      }
      throw const DraftKeyringCorruptionException(
        '硬件金库中已存在的草稿主密钥长度或 Base64 损坏（非 32 字节）',
      );
    }

    final Uint8List generated = Uint8List(Aes256GcmCipher.keyLengthBytes);
    for (int i = 0; i < generated.length; i++) {
      generated[i] = _random.nextInt(256);
    }
    final String encoded = base64Encode(generated);
    await _secureVault.write(
      namespace: VaultNamespace.draftKeyring,
      key: vaultKey,
      value: encoded,
    );

    final String? readBack = await _secureVault.read(
      namespace: VaultNamespace.draftKeyring,
      key: vaultKey,
    );
    final Uint8List? readBackBytes =
        readBack == null ? null : _tryDecode32Bytes(readBack);
    if (readBack != encoded ||
        readBackBytes == null ||
        !_bytesConstantTimeEquals(generated, readBackBytes)) {
      throw const DraftKeyringCorruptionException(
        '草稿主密钥写入 SecureVaultPort 后即时回读核验不一致，已阻断明文加密落盘',
      );
    }
    return generated;
  }

  /// 判断指定 `(serverOriginKey, userId)` 是否存在有效主密钥。
  Future<bool> hasMasterDek({
    required String serverOriginKey,
    required int userId,
  }) async {
    final String vaultKey = scopeVaultKey(
      serverOriginKey: serverOriginKey,
      userId: userId,
    );
    final String? existing = await _secureVault.read(
      namespace: VaultNamespace.draftKeyring,
      key: vaultKey,
    );
    return existing != null && _tryDecode32Bytes(existing) != null;
  }

  /// 物理销毁指定 `(serverOriginKey, userId)` 的对称主密钥并强制回读确认全空（密码学粉碎）。
  Future<void> destroyKeysForUserScope({
    required String serverOriginKey,
    required int userId,
  }) async {
    final String vaultKey = scopeVaultKey(
      serverOriginKey: serverOriginKey,
      userId: userId,
    );
    await _secureVault.delete(
      namespace: VaultNamespace.draftKeyring,
      key: vaultKey,
    );
    final String? verifyAfterDelete = await _secureVault.read(
      namespace: VaultNamespace.draftKeyring,
      key: vaultKey,
    );
    if (verifyAfterDelete != null) {
      throw const DraftKeyringCorruptionException(
        '草稿主密钥销毁后回读仍非空，物理擦除校验未通过',
      );
    }
  }

  static Uint8List? _tryDecode32Bytes(String rawBase64) {
    try {
      final Uint8List decoded = Uint8List.fromList(
        base64Decode(rawBase64.trim()),
      );
      if (decoded.length != Aes256GcmCipher.keyLengthBytes) {
        return null;
      }
      return decoded;
    } on Object {
      return null;
    }
  }

  static bool _bytesConstantTimeEquals(Uint8List a, Uint8List b) {
    if (a.length != b.length) {
      return false;
    }
    int diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:meta/meta.dart';
import 'package:pointycastle/export.dart';

/// `AES-256-GCM` 认证解密或 `AAD` 五元组校验失败异常（对齐《卷 C-01 §8.2 图 8B》与门禁 `G-M3-03`）。
class CipherAuthenticationFailedException implements Exception {
  const CipherAuthenticationFailedException(this.message);

  final String message;

  @override
  String toString() => 'CipherAuthenticationFailedException: $message';
}

/// 纯 Dart `AES-256-GCM` 静态认证加密引擎（基于已锁定依赖 `pointycastle: ^3.9.1` 的 `GCMBlockCipher(AESEngine())`）。
///
/// 【工程约束 / 防误报】
/// 1. 零新增第三方依赖：直接复用 `pubspec.yaml` 既有 `pointycastle`；
/// 2. 密钥长度固定 `32` 字节（`256-bit`），每次加密均由 `Random.secure()` 生成全新 `12` 字节（`96-bit`）随机 IV，
///    认证标签固定 `128-bit`（`16` 字节）；
/// 3. **五元组 `AAD` 强绑定**：调用方必须将该槽位的不可变五元组键 UTF-8 字节
///    （如 `serverId::userId::groupId::bookId::create` 或 `...::pending`）作为 `aad` 传入；
///    任何密文、IV、Tag 比特篡改或跨用户/跨账本/跨槽位拷贝密文导致的 `AAD` 失配，
///    均在 `GCMBlockCipher.doFinal` 阶段触发 MAC 校验失败并转化为 [CipherAuthenticationFailedException]。
@immutable
final class Aes256GcmCipher {
  const Aes256GcmCipher();

  static const int keyLengthBytes = 32;
  static const int ivLengthBytes = 12;
  static const int macSizeBits = 128;
  static const int macSizeBytes = 16;
  static const int envelopeVersion = 1;
  static const String algorithmId = 'AES-256-GCM';

  static final math.Random _secureRandom = math.Random.secure();

  /// 加密 UTF-8 明文并输出自描述无明文 JSON 密文信封（`{"v":1,"alg":"AES-256-GCM","iv":"...","ct":"..."}`）。
  String encryptUtf8({
    required Uint8List key32,
    required String plaintext,
    required Uint8List aad,
    math.Random? random,
  }) {
    final Uint8List plainBytes = Uint8List.fromList(utf8.encode(plaintext));
    final ({Uint8List iv, Uint8List cipherAndTag}) sealed = encryptBytes(
      key32: key32,
      plaintextBytes: plainBytes,
      aad: aad,
      random: random,
    );
    return jsonEncode(<String, Object?>{
      'v': envelopeVersion,
      'alg': algorithmId,
      'iv': base64Encode(sealed.iv),
      'ct': base64Encode(sealed.cipherAndTag),
    });
  }

  /// 校验五元组 `AAD` 与 `128-bit` GCM 认证标签并解密还原 UTF-8 明文。
  String decryptUtf8({
    required Uint8List key32,
    required String envelopeJson,
    required Uint8List aad,
  }) {
    final Map<String, Object?> map;
    try {
      final Object? decoded = jsonDecode(envelopeJson);
      if (decoded is! Map) {
        throw const CipherAuthenticationFailedException('密文信封格式非法（非 JSON 对象）');
      }
      map = decoded.map(
        (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
      );
    } on CipherAuthenticationFailedException {
      rethrow;
    } on Object {
      throw const CipherAuthenticationFailedException('密文信封 JSON 解析失败');
    }

    if (map['v'] != envelopeVersion || map['alg'] != algorithmId) {
      throw const CipherAuthenticationFailedException('密文信封算法或版本不受信任');
    }
    final String? rawIv = map['iv'] is String ? map['iv']! as String : null;
    final String? rawCt = map['ct'] is String ? map['ct']! as String : null;
    if (rawIv == null || rawCt == null || rawIv.isEmpty || rawCt.isEmpty) {
      throw const CipherAuthenticationFailedException('密文信封缺少 IV 或密文载荷');
    }

    final Uint8List ivBytes;
    final Uint8List cipherAndTag;
    try {
      ivBytes = Uint8List.fromList(base64Decode(rawIv));
      cipherAndTag = Uint8List.fromList(base64Decode(rawCt));
    } on Object {
      throw const CipherAuthenticationFailedException('密文信封 Base64 解码失败');
    }

    final Uint8List plainBytes = decryptBytes(
      key32: key32,
      iv12: ivBytes,
      cipherAndTag: cipherAndTag,
      aad: aad,
    );
    try {
      return utf8.decode(plainBytes);
    } on Object {
      throw const CipherAuthenticationFailedException('解密后 UTF-8 字节序列损坏');
    }
  }

  /// 底层二进制 `AES-256-GCM` 认证加密。
  ({Uint8List iv, Uint8List cipherAndTag}) encryptBytes({
    required Uint8List key32,
    required Uint8List plaintextBytes,
    required Uint8List aad,
    math.Random? random,
  }) {
    _requireKey32(key32);
    if (aad.isEmpty) {
      throw ArgumentError.value(aad, 'aad', '五元组 AAD 严禁为空字节');
    }
    final math.Random rng = random ?? _secureRandom;
    final Uint8List iv = Uint8List(ivLengthBytes);
    for (int i = 0; i < ivLengthBytes; i++) {
      iv[i] = rng.nextInt(256);
    }

    final GCMBlockCipher gcm = GCMBlockCipher(AESEngine())
      ..init(
        true,
        AEADParameters<KeyParameter>(
          KeyParameter(key32),
          macSizeBits,
          iv,
          aad,
        ),
      );
    final Uint8List cipherAndTag = gcm.process(plaintextBytes);
    return (iv: iv, cipherAndTag: cipherAndTag);
  }

  /// 底层二进制 `AES-256-GCM` 认证解密（失配或篡改一律抛 [CipherAuthenticationFailedException]）。
  Uint8List decryptBytes({
    required Uint8List key32,
    required Uint8List iv12,
    required Uint8List cipherAndTag,
    required Uint8List aad,
  }) {
    _requireKey32(key32);
    if (iv12.length != ivLengthBytes) {
      throw const CipherAuthenticationFailedException('AES-256-GCM IV 长度必须为 12 字节');
    }
    if (cipherAndTag.length < macSizeBytes) {
      throw const CipherAuthenticationFailedException('AES-256-GCM 密文长度低于 16 字节认证标签下限');
    }
    if (aad.isEmpty) {
      throw const CipherAuthenticationFailedException('AES-256-GCM 解密缺少五元组 AAD');
    }

    try {
      final GCMBlockCipher gcm = GCMBlockCipher(AESEngine())
        ..init(
          false,
          AEADParameters<KeyParameter>(
            KeyParameter(key32),
            macSizeBits,
            iv12,
            aad,
          ),
        );
      return gcm.process(cipherAndTag);
    } on InvalidCipherTextException {
      throw const CipherAuthenticationFailedException(
        'AES-256-GCM 认证标签或五元组 AAD 校验失败（密文被篡改或跨账本/跨槽位挪用）',
      );
    } on Object catch (e) {
      throw CipherAuthenticationFailedException('AES-256-GCM 解密拒绝: $e');
    }
  }

  static void _requireKey32(Uint8List key32) {
    if (key32.length != keyLengthBytes) {
      throw ArgumentError.value(
        key32.length,
        'key32.length',
        'AES-256-GCM 对称主密钥长度必须严格为 32 字节 (256-bit)',
      );
    }
  }
}

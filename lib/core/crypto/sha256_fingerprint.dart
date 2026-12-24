import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:meta/meta.dart';

/// 256-bit X.509 DER 证书完整 64 位十六进制 SHA-256 指纹校验器（对齐《卷 C-01 §1.3》与 `M0-S8`）。
///
/// 【工程约束 / 防误报】客户端严格禁止仅凭末尾 8 位（32-bit `TLS-OOB-8`）短码独立授予自签证书信任，
/// 必须完成完整 64 位十六进制（32 字节 / 256-bit）摘要比对以确保第二原像抗性；末 8 位仅作粘贴后只读视觉复核。
@immutable
class Sha256Fingerprint {
  const Sha256Fingerprint();

  static final RegExp _full64HexPattern = RegExp(r'^[0-9a-f]{64}$');

  /// 判断输入在剥离分隔符后是否为合法完整 64 位十六进制 SHA-256 指纹（8 位短码恒返回 `false`）。
  static bool isValid64Hex(String rawInput) =>
      const Sha256Fingerprint().normalizeAndValidateFull64Hex(rawInput) != null;

  /// 计算原始字节（如 `cert.der`）的 64 位小写十六进制 SHA-256 摘要。
  String computeLowerHex(Uint8List derBytes) {
    return crypto.sha256.convert(derBytes).toString().toLowerCase();
  }

  /// 清洗分隔符（冒号、空格、连字符）并校验是否为合法的完整 64 位十六进制 SHA-256 指纹。
  /// 若输入仅为 8 位短码或长度/字符非法，严格返回 `null`。
  String? normalizeAndValidateFull64Hex(String rawInput) {
    final String stripped = rawInput
        .trim()
        .replaceAll(':', '')
        .replaceAll('-', '')
        .replaceAll(' ', '')
        .toLowerCase();
    if (!_full64HexPattern.hasMatch(stripped)) {
      return null;
    }
    return stripped;
  }

  /// 从已通过完整 64 位校验的指纹中提取末尾 8 位大写只读视觉复核尾码（`TLS-OOB-8`）。
  String extractReadOnlyOob8Suffix(String validatedFull64Hex) {
    final String? normalized = normalizeAndValidateFull64Hex(
      validatedFull64Hex,
    );
    if (normalized == null) {
      throw ArgumentError.value(
        validatedFull64Hex,
        'validatedFull64Hex',
        '必须提供合法的完整 64 位十六进制 SHA-256 指纹，禁止对短码直接提取',
      );
    }
    return normalized.substring(56).toUpperCase();
  }
}

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

enum LegacyLockMethod {
  pin('pin'),
  pattern('pattern');

  const LegacyLockMethod(this.wirePrefix);
  final String wirePrefix;
}

/// 应用锁 `verifier` 严格格式校验结果（对齐《卷 C-02 M1 范围 3 & G-M1-03》）。
///
/// 【工程约束 / 防误报】合法 `verifier` 必须满足 `<method>:<32位小写hex盐>:<64位小写hex摘要>` 且 `method` 前缀与当前锁类型一致；
/// 任何损坏样本（如 `pin:0:A`、奇数长度、大写十六进制、前缀错配或空缺）必须标记为 `isCorruptedRecoveryRequired = true`，
/// 硬阻断本地 PIN/手势/生物识别绕过并强制路由至联机验密恢复页（零永久锁死、零空锁绕过）。
@immutable
class VerifierInspectionResult extends Equatable {
  const VerifierInspectionResult._({
    required this.isValid,
    this.method,
    this.saltHex32,
    this.digestHex64,
    this.failureReason,
  });

  const VerifierInspectionResult.valid({
    required LegacyLockMethod method,
    required String saltHex32,
    required String digestHex64,
  }) : this._(
          isValid: true,
          method: method,
          saltHex32: saltHex32,
          digestHex64: digestHex64,
        );

  const VerifierInspectionResult.corrupted(String reason)
      : this._(isValid: false, failureReason: reason);

  final bool isValid;
  final LegacyLockMethod? method;
  final String? saltHex32;
  final String? digestHex64;
  final String? failureReason;

  bool get isCorruptedRecoveryRequired => !isValid;

  @override
  List<Object?> get props => <Object?>[
        isValid,
        method,
        saltHex32,
        digestHex64,
        failureReason,
      ];
}

@immutable
class AppLockVerifierFormat {
  const AppLockVerifierFormat();

  static final RegExp _lowerHex32 = RegExp(r'^[0-9a-f]{32}$');
  static final RegExp _lowerHex64 = RegExp(r'^[0-9a-f]{64}$');

  VerifierInspectionResult inspect({
    required String? rawVerifier,
    required LegacyLockMethod expectedMethod,
  }) {
    if (rawVerifier == null || rawVerifier.isEmpty) {
      return const VerifierInspectionResult.corrupted('缺失 verifier 校验串');
    }
    final List<String> parts = rawVerifier.split(':');
    if (parts.length != 3) {
      return const VerifierInspectionResult.corrupted('verifier 段数非 3 段');
    }
    final String prefix = parts[0];
    final String salt = parts[1];
    final String digest = parts[2];
    if (prefix != expectedMethod.wirePrefix) {
      return VerifierInspectionResult.corrupted(
        'verifier 前缀 "$prefix" 与期望锁模式 "${expectedMethod.wirePrefix}" 不一致',
      );
    }
    if (!_lowerHex32.hasMatch(salt)) {
      return const VerifierInspectionResult.corrupted(
        'salt 必须为严格 32 位小写十六进制字符串',
      );
    }
    if (!_lowerHex64.hasMatch(digest)) {
      return const VerifierInspectionResult.corrupted(
        'digest 必须为严格 64 位小写十六进制字符串',
      );
    }
    return VerifierInspectionResult.valid(
      method: expectedMethod,
      saltHex32: salt,
      digestHex64: digest,
    );
  }
}

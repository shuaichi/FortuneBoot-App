import 'package:encrypt/encrypt.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:pointycastle/asymmetric/api.dart' show RSAPrivateKey, RSAPublicKey;

/// 口令网络传输场景分类（严格对齐《卷 C-01 §1.3 #2 & UML 图 5 / 图 7A》与服务端 `M0-S2`）。
enum PasswordTransportOperation {
  /// `POST /login`：恒在受认证 HTTPS 隧道内叠加 RSA PKCS#1 v1.5 加密。
  login,

  /// 损坏应用锁 `CorruptedLockRecoveryRequired` 在线验密恢复：恒叠加 RSA PKCS#1 v1.5 加密。
  corruptedLockOnlineRecovery,

  /// `DELETE /system/user/profile` 自助注销账号验密：恒叠加 RSA PKCS#1 v1.5 加密。
  accountSelfDeletion,

  /// `POST /register` 自助注册：按 `M0-S2` `passwordRsaTransportSupported` 自适应分流。
  register,

  /// `PUT /system/user/profile/password` 修改密码：按 `M0-S2` `passwordRsaTransportSupported` 自适应分流。
  changePassword,
}

/// 封装后的口令传输载荷（含密文/兼容受认证 TLS 载荷与 `rsaEncrypted` 协议标记位）。
@immutable
class PasswordTransportPayload extends Equatable {
  const PasswordTransportPayload({
    required this.passwordFieldValue,
    required this.rsaEncrypted,
  });

  /// 写入请求报文 `password`（或 `oldPassword`/`newPassword`）字段的字符串值。
  final String passwordFieldValue;

  /// 是否已执行客户端 RSA PKCS#1 v1.5 加密。
  final bool rsaEncrypted;

  /// 生成注册/改密请求需附加的 `M0-S2` 协议标志字段（旧服务端兼容直传时不注入 `rsaEncrypted: true` 防锁号）。
  Map<String, Object?> toAdaptiveFlagFields() => rsaEncrypted
      ? const <String, Object?>{'rsaEncrypted': true}
      : const <String, Object?>{};

  @override
  List<Object?> get props => <Object?>[passwordFieldValue, rsaEncrypted];
}

/// RSA PKCS#1 v1.5 密码传输加密器（对齐旧版 `rsa_util.dart` 与服务端 `M0-S2` 双基线兼容契约）。
@immutable
class RsaPasswordEncryptor {
  const RsaPasswordEncryptor();

  /// 将服务端 `GET /getRsaPublicKey` 返回的裸 Base64 X.509 公钥按 RFC 64 字符换行包装为标准 PEM。
  static String formatPublicKeyPem(String rawBase64OrPem) {
    final String trimmed = rawBase64OrPem.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(rawBase64OrPem, 'rawBase64OrPem', 'RSA 公钥不能为空');
    }
    if (trimmed.startsWith('-----BEGIN ')) {
      return trimmed;
    }
    final String compactBase64 = trimmed.replaceAll(RegExp(r'\s+'), '');
    final StringBuffer sb = StringBuffer('-----BEGIN PUBLIC KEY-----\n');
    for (int i = 0; i < compactBase64.length; i += 64) {
      final int end =
          (i + 64) > compactBase64.length ? compactBase64.length : (i + 64);
      sb.writeln(compactBase64.substring(i, end));
    }
    sb.write('-----END PUBLIC KEY-----');
    return sb.toString();
  }

  /// 使用服务端 RSA 公钥执行 **PKCS#1 v1.5** 加密并返回 Base64 密文。
  String encryptPkcs1Base64({
    required String rawBase64OrPemPublicKey,
    required String plainPassword,
  }) {
    if (plainPassword.isEmpty) {
      throw ArgumentError.value(plainPassword, 'plainPassword', '待加密口令不能为空');
    }
    final String pem = formatPublicKeyPem(rawBase64OrPemPublicKey);
    final Object parsedKey = RSAKeyParser().parse(pem);
    if (parsedKey is! RSAPublicKey) {
      throw const FormatException('解析到的 PEM 密钥不是有效的 RSAPublicKey');
    }
    final Encrypter encrypter = Encrypter(
      RSA(
        publicKey: parsedKey,
      ),
    );
    return encrypter.encrypt(plainPassword).base64;
  }

  /// 使用配对 RSA 私钥（PKCS#1 v1.5）解密 Base64 密文（供门禁单测做无损双向加解密闭环验证）。
  String decryptPkcs1Base64ForVerification({
    required String privateKeyPem,
    required String base64CipherText,
  }) {
    final Object parsedKey = RSAKeyParser().parse(privateKeyPem.trim());
    if (parsedKey is! RSAPrivateKey) {
      throw const FormatException('解析到的 PEM 密钥不是有效的 RSAPrivateKey');
    }
    final Encrypter decrypter = Encrypter(
      RSA(
        privateKey: parsedKey,
      ),
    );
    return decrypter.decrypt64(base64CipherText);
  }

  /// 按具体接口场景与 Stage 1 `/getConfig` 探测到的 `passwordRsaTransportSupported` 构建安全传输载荷：
  /// - `login` / `corruptedLockOnlineRecovery` / `accountSelfDeletion`：**恒启用 RSA PKCS#1 v1.5 加密**；
  /// - `register` / `changePassword`：仅在 `passwordRsaTransportSupported == true` 时输出密文 + `rsaEncrypted: true`，
  ///   当旧服务端返回 `false` 或 `null` 时走已验证的 `AUTHENTICATED_HTTPS` 传输且不置 `rsaEncrypted: true`，杜绝旧节点锁号。
  PasswordTransportPayload buildPasswordTransportPayload({
    required PasswordTransportOperation operation,
    required String plainPassword,
    required String? rsaPublicKeyBase64,
    bool? passwordRsaTransportSupported,
  }) {
    final bool mustEncrypt;
    switch (operation) {
      case PasswordTransportOperation.login:
      case PasswordTransportOperation.corruptedLockOnlineRecovery:
      case PasswordTransportOperation.accountSelfDeletion:
        mustEncrypt = true;
      case PasswordTransportOperation.register:
      case PasswordTransportOperation.changePassword:
        mustEncrypt = passwordRsaTransportSupported == true;
    }

    if (!mustEncrypt) {
      return PasswordTransportPayload(
        passwordFieldValue: plainPassword,
        rsaEncrypted: false,
      );
    }

    if (rsaPublicKeyBase64 == null || rsaPublicKeyBase64.trim().isEmpty) {
      throw StateError(
        '操作 ${operation.name} 要求 RSA 口令加密，但服务端 RSA 公钥尚未就绪',
      );
    }

    final String cipherBase64 = encryptPkcs1Base64(
      rawBase64OrPemPublicKey: rsaPublicKeyBase64,
      plainPassword: plainPassword,
    );
    return PasswordTransportPayload(
      passwordFieldValue: cipherBase64,
      rsaEncrypted: true,
    );
  }
}

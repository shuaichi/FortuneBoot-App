/// L4B 硬件安全金库物理隔离命名空间（严格对齐《卷 C-01 §4.1》）。
enum VaultNamespace {
  /// 活跃认证会话（`ActiveSessionVault`：JWT 与服务端用户作用域）。
  activeSession('fortune.v3.vault.active_session'),

  /// 换证重钉扎或登出失败隔离待注销队列（`ServerRevocationOutboxRecord`）。
  revocationOutbox('fortune.v3.vault.revocation_outbox'),

  /// 自签 TLS 证书 256-bit 完整 64 位十六进制 `SHA-256(cert.der)` 钉扎库。
  trustedCertPins('fortune.v3.vault.trusted_cert_pins'),

  /// 五元组双槽加密草稿箱 AES-256-GCM 主密钥。
  draftAesKey('fortune.v3.vault.draft_aes_key'),

  /// 设备级可变长 PIN / 手势 PBKDF2-HMAC-SHA256 校验串（`fortune.v3.app_lock.verifier`）。
  appLockVerifier('fortune.v3.vault.app_lock_verifier'),

  /// 设备首次安装随机盐与迁移状态日志锚点（`device_install_nonce`）。
  deviceInstallNonce('fortune.v3.vault.device_install_nonce');

  const VaultNamespace(this.storagePrefix);

  final String storagePrefix;

  String qualifyKey(String key) => '$storagePrefix::$key';
}

/// 三端硬件安全存储端口抽象（Android Keystore / iOS Keychain / HarmonyOS HUKS）。
///
/// 【工程约束 / 防误报】L4B 仅声明纯抽象端口，严禁在此直接 import `packages/*_ohos`；
/// 三端适配器与内存测试桩在 M1-P3 通过依赖倒置实现。
abstract interface class SecureVaultPort {
  Future<String?> read({
    required VaultNamespace namespace,
    required String key,
  });

  Future<void> write({
    required VaultNamespace namespace,
    required String key,
    required String value,
  });

  Future<void> delete({
    required VaultNamespace namespace,
    required String key,
  });

  Future<bool> containsKey({
    required VaultNamespace namespace,
    required String key,
  });

  Future<void> clearNamespace(VaultNamespace namespace);
}

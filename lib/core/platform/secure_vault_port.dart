import 'package:meta/meta.dart';

/// 存储写操作拦截钩子签名（用于确定性故障注入如模拟第 K 次写盘后遭遇 `SIGKILL`）。
typedef VaultWriteHook = void Function(String qualifiedKey, String? value);

/// L4B 硬件安全金库物理隔离命名空间（严格对齐《卷 C-01 §4.1》与 `UI-P10` / `UI-P12B` 扩展）。
enum VaultNamespace {
  /// 活跃认证会话（`ActiveSessionVault`：JWT 与服务端用户作用域）。
  activeSession('fortune.v3.vault.active_session'),

  /// 换证重钉扎或登出失败隔离待注销队列（`ServerRevocationOutboxRecord`）。
  revocationOutbox('fortune.v3.vault.revocation_outbox'),

  /// 自签 TLS 证书 256-bit 完整 64 位十六进制 `SHA-256(cert.der)` 钉扎库。
  trustedCertPins('fortune.v3.vault.trusted_cert_pins'),

  /// 五元组双槽加密草稿箱 AES-256-GCM 主密钥。
  draftAesKey('fortune.v3.vault.draft_aes_key'),

  /// 设备级可变长 PIN / 手势 PBKDF2-HMAC-SHA256 校验串（`fortune.v3.app_lock.*`）。
  appLockVerifier('fortune.v3.vault.app_lock_verifier'),

  /// 五阶段可重入崩溃安全迁移状态日志（`fortune.v3.migration.journal_v1`）。
  migrationJournal('fortune.v3.vault.migration_journal'),

  /// 设备首次安装随机盐与安装周期锚点（`device_install_nonce`）。
  deviceInstallNonce('fortune.v3.vault.device_install_nonce'),

  /// `UI-P10` 按服务器地址物理隔离的硬件加密「记住账号与密码」凭证库（`SavedLoginCredentialVault`）。
  savedLoginCredentials('fortune.v3.vault.saved_login_credentials'),

  /// `UI-P10` 多服务器 / 多账号保留活跃登录态加密保管仓（`MultiSessionVaultStore`）。
  multiSessionVault('fortune.v3.vault.multi_session_vault'),

  /// `UI-P12B` 设备级持久化随机匿名安装诊断标识（`AnonymousInstallIdStore` · RFC 4122 UUID v4）。
  telemetryInstallId('fortune.v3.vault.telemetry_install_id');

  const VaultNamespace(this.storagePrefix);

  /// 语义同义静态别名（与 `revocationOutbox` 指向同一物理隔离命名空间）。
  static const VaultNamespace serverRevocationOutbox = revocationOutbox;

  /// 五元组双槽加密草稿箱与未决提交主密钥环语义别名（与 `draftAesKey` 指向同一物理隔离命名空间）。
  static const VaultNamespace draftKeyring = draftAesKey;

  final String storagePrefix;

  String qualifyKey(String key) => '$storagePrefix::$key';
}

/// 三端硬件安全存储端口抽象（Android Keystore / iOS Keychain / HarmonyOS HUKS）。
///
/// 【工程约束 / 防误报】L4B 仅声明纯抽象端口与纯内存测试桩，严禁在此直接 import `packages/*_ohos`；
/// 具体三端插件绑定统一在 `L1 (lib/app/platform/)` 通过依赖倒置实现。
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

/// 纯内存物理命名空间隔离安全金库桩（供离线单测与阶段 `SIGKILL` 强杀重入测试共享底层状态）。
class InMemorySecureVault implements SecureVaultPort {
  InMemorySecureVault({
    Map<String, String>? backingStore,
    this.onAfterMutation,
  }) : _store = backingStore ?? <String, String>{};

  final Map<String, String> _store;

  /// 每次完成底层键值落盘或删除后触发（模拟进程写盘刚落盘即被 `SIGKILL` 强杀）。
  VaultWriteHook? onAfterMutation;

  @visibleForTesting
  Map<String, String> get rawBackingStore => _store;

  @override
  Future<String?> read({
    required VaultNamespace namespace,
    required String key,
  }) async {
    return _store[namespace.qualifyKey(key)];
  }

  @override
  Future<void> write({
    required VaultNamespace namespace,
    required String key,
    required String value,
  }) async {
    final String qualified = namespace.qualifyKey(key);
    _store[qualified] = value;
    onAfterMutation?.call(qualified, value);
  }

  @override
  Future<void> delete({
    required VaultNamespace namespace,
    required String key,
  }) async {
    final String qualified = namespace.qualifyKey(key);
    _store.remove(qualified);
    onAfterMutation?.call(qualified, null);
  }

  @override
  Future<bool> containsKey({
    required VaultNamespace namespace,
    required String key,
  }) async {
    return _store.containsKey(namespace.qualifyKey(key));
  }

  @override
  Future<void> clearNamespace(VaultNamespace namespace) async {
    final String prefix = '${namespace.storagePrefix}::';
    final List<String> targets = _store.keys
        .where((String k) => k.startsWith(prefix))
        .toList(growable: false);
    for (final String k in targets) {
      _store.remove(k);
      onAfterMutation?.call(k, null);
    }
  }
}

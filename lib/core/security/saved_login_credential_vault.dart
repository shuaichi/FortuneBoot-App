import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/network/https_only_endpoint_guard.dart';
import 'package:fortuneboot/core/platform/secure_vault_port.dart';
import 'package:meta/meta.dart';

/// 按规范化服务器标识（`<serverOrigin><apiPathPrefix>`）隔离的硬件加密记住账号密码记录。
///
/// 【工程约束 / 防误报】：
/// 1. 仅持久化于 `SecureVaultPort` (`VaultNamespace.savedLoginCredentials`) 硬件安全金库，
///    绝不写入明文 `SharedPreferences` 或环形诊断日志；
/// 2. 当用户将「记住账号与密码」开关关闭时，立即物理擦除 `encryptedOrVaultPassword` 并回读校验零密码残留；
/// 3. 联动 `G-M5-04` 自助永久注销账号时，按 `(serverOriginId, username)` 物理销毁全部记录并回读确认 `0` 残留。
@immutable
class SavedLoginCredentialRecord extends Equatable {
  const SavedLoginCredentialRecord({
    required this.serverScopeKey,
    required this.serverOriginId,
    required this.username,
    required this.encryptedOrVaultPassword,
    required this.rememberPassword,
    required this.updatedAt,
  });

  factory SavedLoginCredentialRecord.fromJsonMap(Map<Object?, Object?> map) {
    return SavedLoginCredentialRecord(
      serverScopeKey: map['serverScopeKey']?.toString() ?? '',
      serverOriginId: map['serverOriginId']?.toString() ?? '',
      username: map['username']?.toString() ?? '',
      encryptedOrVaultPassword:
          map['encryptedOrVaultPassword']?.toString() ?? '',
      rememberPassword: map['rememberPassword'] == true,
      updatedAt: map['updatedAt']?.toString() ?? '',
    );
  }

  /// 规范化服务器作用域主键：`<serverOrigin><apiPathPrefix>`（如 `https://home.fortuneboot.com:46084/prod-api`）。
  final String serverScopeKey;

  /// 规范化服务器主机端口标识（`ServerOriginKey.originId`，如 `home.fortuneboot.com:46084`）。
  final String serverOriginId;

  final String username;

  /// 仅存储于硬件安全金库（Keychain / Keystore / HUKS）中的密码字段；当 `rememberPassword == false` 时强制为空串。
  final String encryptedOrVaultPassword;

  final bool rememberPassword;

  /// UTC ISO-8601 更新时间戳。
  final String updatedAt;

  bool get hasSavedPassword =>
      rememberPassword &&
      username.trim().isNotEmpty &&
      encryptedOrVaultPassword.isNotEmpty;

  Map<String, Object?> toJsonMap() => <String, Object?>{
        'serverScopeKey': serverScopeKey,
        'serverOriginId': serverOriginId,
        'username': username,
        'encryptedOrVaultPassword':
            rememberPassword ? encryptedOrVaultPassword : '',
        'rememberPassword': rememberPassword,
        'updatedAt': updatedAt,
      };

  @override
  List<Object?> get props => <Object?>[
        serverScopeKey,
        serverOriginId,
        username,
        encryptedOrVaultPassword,
        rememberPassword,
        updatedAt,
      ];
}

/// 按服务器地址严格隔离的「记住账号与密码」硬件安全保管仓（`VaultNamespace.savedLoginCredentials`）。
class SavedLoginCredentialVault {
  SavedLoginCredentialVault({
    required SecureVaultPort secureVault,
  }) : _vault = secureVault;

  static const String storageKey = 'fortune.v3.saved_login_credentials.map_v1';

  final SecureVaultPort _vault;

  /// 生成规范化 `<serverOrigin><apiPathPrefix>` 隔离键。
  static String canonicalServerScopeKey({
    required String serverOriginUrl,
    String apiPathPrefix = '',
  }) {
    String cleanOrigin = serverOriginUrl.trim();
    while (cleanOrigin.endsWith('/')) {
      cleanOrigin = cleanOrigin.substring(0, cleanOrigin.length - 1);
    }
    try {
      final Uri uri = Uri.parse(cleanOrigin);
      if (uri.hasScheme && uri.host.isNotEmpty) {
        final String scheme = uri.scheme.toLowerCase();
        final String host = uri.host.toLowerCase();
        final bool includePort = uri.hasPort &&
            !((scheme == 'https' && uri.port == 443) ||
                (scheme == 'http' && uri.port == 80));
        cleanOrigin =
            includePort ? '$scheme://$host:${uri.port}' : '$scheme://$host';
      }
    } on FormatException {
      // 保留去除尾部斜杠的原始字符串作为兜底键
    }

    String cleanPrefix = apiPathPrefix.trim();
    while (cleanPrefix.endsWith('/')) {
      cleanPrefix = cleanPrefix.substring(0, cleanPrefix.length - 1);
    }
    if (cleanPrefix.isNotEmpty && !cleanPrefix.startsWith('/')) {
      cleanPrefix = '/$cleanPrefix';
    }
    return '$cleanOrigin$cleanPrefix';
  }

  /// 解析规范化 `originId`（如 `demo.fortuneboot.com:443`）。
  static String resolveOriginId(String serverOriginUrl) {
    try {
      final Uri u = const HttpsOnlyEndpointGuard().parseAndValidateUrl(serverOriginUrl);
      return ServerOriginKey.fromValidatedUri(u).originId;
    } on Object {
      final Uri? uri = Uri.tryParse(serverOriginUrl.trim());
      if (uri != null && uri.host.isNotEmpty) {
        final int port =
            uri.hasPort ? uri.port : (uri.scheme == 'http' ? 80 : 443);
        return '${uri.host.toLowerCase()}:$port';
      }
      return serverOriginUrl.trim().toLowerCase();
    }
  }

  /// 读取指定服务器的已保存登录凭证（无记录时返回 `null`）。
  Future<SavedLoginCredentialRecord?> readForServer({
    required String serverOriginUrl,
    String apiPathPrefix = '',
  }) async {
    final String scopeKey = canonicalServerScopeKey(
      serverOriginUrl: serverOriginUrl,
      apiPathPrefix: apiPathPrefix,
    );
    if (scopeKey.isEmpty) {
      return null;
    }
    final Map<String, SavedLoginCredentialRecord> all = await _loadAllMap();
    final SavedLoginCredentialRecord? exact = all[scopeKey];
    if (exact != null) {
      return exact;
    }
    // 兼容连接前尚未探测出 `/prod-api` 与探测后带 `/prod-api` 但同一 `originId` 的单站点平滑回填：
    final String targetOriginId = resolveOriginId(serverOriginUrl);
    for (final SavedLoginCredentialRecord item in all.values) {
      if (item.serverOriginId == targetOriginId) {
        return item;
      }
    }
    return null;
  }

  /// 登录成功后按「记住账号与密码」开关状态保存或立即物理擦除该服务器密码。
  Future<void> saveOnLoginSuccess({
    required String serverOriginUrl,
    required String apiPathPrefix,
    required String username,
    required String password,
    required bool rememberPassword,
    DateTime? nowUtc,
  }) async {
    final String scopeKey = canonicalServerScopeKey(
      serverOriginUrl: serverOriginUrl,
      apiPathPrefix: apiPathPrefix,
    );
    if (scopeKey.isEmpty) {
      return;
    }
    final String originId = resolveOriginId(serverOriginUrl);
    final Map<String, SavedLoginCredentialRecord> all = await _loadAllMap();
    // 清理同 originId 但旧前缀（如空前缀升级为 /prod-api）遗留槽位，避免冗余记录
    all.removeWhere(
      (String k, SavedLoginCredentialRecord v) =>
          k != scopeKey && v.serverOriginId == originId,
    );

    if (!rememberPassword) {
      // 关闭记住密码：彻底从硬件金库抹除该服务器的已存密码记录！
      all.remove(scopeKey);
      await _writeAllMapAndVerify(
        all,
        forbiddenPlaintextPassword: password,
      );
      return;
    }

    final String cleanUser = username.trim();
    if (cleanUser.isEmpty || password.isEmpty) {
      return;
    }
    final String timestamp = (nowUtc ?? DateTime.now().toUtc()).toIso8601String();
    all[scopeKey] = SavedLoginCredentialRecord(
      serverScopeKey: scopeKey,
      serverOriginId: originId,
      username: cleanUser,
      encryptedOrVaultPassword: password,
      rememberPassword: true,
      updatedAt: timestamp,
    );
    await _writeAllMapAndVerify(all);
  }

  /// 当用户在登录页主动将「记住账号与密码」开关切为关闭（`false`）时，立即从 `SecureVault` 物理擦除该服务器已存密码。
  Future<void> wipeSavedPasswordForServer({
    required String serverOriginUrl,
    String apiPathPrefix = '',
  }) async {
    final String scopeKey = canonicalServerScopeKey(
      serverOriginUrl: serverOriginUrl,
      apiPathPrefix: apiPathPrefix,
    );
    final String originId = resolveOriginId(serverOriginUrl);
    final Map<String, SavedLoginCredentialRecord> all = await _loadAllMap();
    final int beforeLen = all.length;
    all.removeWhere(
      (String key, SavedLoginCredentialRecord record) =>
          key == scopeKey || record.serverOriginId == originId,
    );
    if (all.length != beforeLen || all.isEmpty) {
      await _writeAllMapAndVerify(all);
    }
  }

  /// `G-M5-04` 自助永久注销账号联动：物理销毁指定 `(serverOriginId, username)` 的全部记住密码密文记录并校验 `0` 残留。
  Future<int> purgeForUserScopeAndVerifyEmpty({
    required String serverOriginId,
    required String username,
  }) async {
    final String cleanOrigin = serverOriginId.trim().toLowerCase();
    final String cleanUsername = username.trim();
    final Map<String, SavedLoginCredentialRecord> all = await _loadAllMap();
    all.removeWhere((String _, SavedLoginCredentialRecord record) {
      final bool originMatches =
          record.serverOriginId.trim().toLowerCase() == cleanOrigin;
      final bool userMatches = cleanUsername.isEmpty ||
          record.username.trim().toLowerCase() == cleanUsername.toLowerCase();
      return originMatches && userMatches;
    });
    await _writeAllMapAndVerify(all);
    return await countRemainingForUserScope(
      serverOriginId: serverOriginId,
      username: username,
    );
  }

  /// 统计指定 `(serverOriginId, username)` 在金库中残留的凭证条数（供 `G-M5-04` 擦除报告审计）。
  Future<int> countRemainingForUserScope({
    required String serverOriginId,
    required String username,
  }) async {
    final String cleanOrigin = serverOriginId.trim().toLowerCase();
    final String cleanUsername = username.trim().toLowerCase();
    final Map<String, SavedLoginCredentialRecord> all = await _loadAllMap();
    int count = 0;
    for (final SavedLoginCredentialRecord record in all.values) {
      final bool originMatches =
          record.serverOriginId.trim().toLowerCase() == cleanOrigin;
      final bool userMatches = cleanUsername.isEmpty ||
          record.username.trim().toLowerCase() == cleanUsername;
      if (originMatches && userMatches) {
        count += 1;
      }
    }
    return count;
  }

  Future<Map<String, SavedLoginCredentialRecord>> _loadAllMap() async {
    final String? raw = await _vault.read(
      namespace: VaultNamespace.savedLoginCredentials,
      key: storageKey,
    );
    if (raw == null || raw.trim().isEmpty) {
      return <String, SavedLoginCredentialRecord>{};
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return <String, SavedLoginCredentialRecord>{};
      }
      final Map<String, SavedLoginCredentialRecord> result =
          <String, SavedLoginCredentialRecord>{};
      decoded.forEach((Object? key, Object? value) {
        final String k = key?.toString() ?? '';
        if (k.isNotEmpty && value is Map) {
          result[k] = SavedLoginCredentialRecord.fromJsonMap(value);
        }
      });
      return result;
    } on FormatException {
      return <String, SavedLoginCredentialRecord>{};
    }
  }

  Future<void> _writeAllMapAndVerify(
    Map<String, SavedLoginCredentialRecord> records, {
    String? forbiddenPlaintextPassword,
  }) async {
    if (records.isEmpty) {
      await _vault.delete(
        namespace: VaultNamespace.savedLoginCredentials,
        key: storageKey,
      );
      final String? readback = await _vault.read(
        namespace: VaultNamespace.savedLoginCredentials,
        key: storageKey,
      );
      if (readback != null && readback.trim().isNotEmpty) {
        throw StateError('SavedLoginCredentialVault 清空后回读仍非空');
      }
      return;
    }

    final Map<String, Object?> serializable = <String, Object?>{};
    final List<String> sortedKeys = records.keys.toList()..sort();
    for (final String key in sortedKeys) {
      serializable[key] = records[key]!.toJsonMap();
    }
    final String encoded = jsonEncode(serializable);
    await _vault.write(
      namespace: VaultNamespace.savedLoginCredentials,
      key: storageKey,
      value: encoded,
    );
    final String? readback = await _vault.read(
      namespace: VaultNamespace.savedLoginCredentials,
      key: storageKey,
    );
    if (readback != encoded) {
      throw StateError('SavedLoginCredentialVault 落盘逐字节回读校验失败');
    }
    if (forbiddenPlaintextPassword != null &&
        forbiddenPlaintextPassword.isNotEmpty &&
        readback!.contains(forbiddenPlaintextPassword)) {
      throw StateError('SavedLoginCredentialVault 擦除密码后回读仍检出残留密码串');
    }
  }
}

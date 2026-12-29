import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';

/// `SysProfileRest`（`/system/user/profile`）全量 5 端点数据服务与作用域级密码学粉碎协调器（闭合门禁 `G-M5-04`）。
///
/// 【工程约束 / 防误报】
/// 1. `PUT /system/user/profile` 严格对齐 `UserModel.loadUpdateProfileCommand` 全量覆写契约，客户端必须完整回传
///    `nickname (<=32) / phoneNumber (<=18) / email (<=128) / sex (0|1|2)` 四字段，严禁漏传未改字段导致被置 `null`；
/// 2. `POST /system/user/profile/avatar` Multipart 表单文件字段名必须精确为 `"avatarfile"`（前置硬拦空字节流）；
/// 3. `PUT /system/user/profile/password` 唯一按 `M0-S2 ConfigDTO.passwordRsaTransportSupported` 显式能力位双基线分流：
///    - `true`（`v1.8.2-freeze`）：在受认证 HTTPS 隧道内拉取 `/getRsaPublicKey`，对 `oldPassword` 与 `newPassword`
///      均执行 RSA PKCS#1 加密并提交 `{"oldPassword": "<rsaOld>", "newPassword": "<rsaNew>", "rsaEncrypted": true}`；
///    - `!= true`（`db214a9` 或原样 `839f0b2`）：在受认证钉扎 HTTPS 隧道内直传标准口令并显式携带 `{"rsaEncrypted": false}`，
///      彻底杜绝向不支持改密 RSA 解密的旧节点发送 344 位密文导致账号永久锁死！
/// 4. `DELETE /system/user/profile` 客户端仅对确定性内置超管（`userId == 1 || username == 'admin' || roleKey == 'admin'`）
///    前置隐藏/锁止，自定义超管角色交由服务端 `UserModel.checkSelfDeletionAllowed()` 返回 `USER_ADMIN_CAN_NOT_BE_DELETE` 权威裁决；
///    且全基线（含 `db214a9 / 839f0b2 / v1.8.2-freeze`）恒走 `/getRsaPublicKey` PKCS#1 加密提交 `{"password": "<rsaCiphertext>"}`，
///    成功后物理粉碎当前 `(serverId, userId)` 作用域内 JWT、待注销槽、对称主密钥与全部五元组加密草稿/未决锁并逐项回读确证残留为 `0`，
///    同时 100% 保留设备级 `fortune.v3.app_lock.verifier`、节点历史及另一账号 `(serverId2, userId2)` 隔离资产！
class SysProfileApiService implements UserProfileLifecyclePort {
  SysProfileApiService({
    required this.apiClientProvider,
    required this.activeSessionVault,
    required this.outboxStore,
    required this.activeScopeCubit,
    this.appLockController,
    this.draftAndPendingStore,
    this.draftKeyringStore,
    this.secureVault,
    MultiSessionVaultStore? multiSessionVaultStore,
    SavedLoginCredentialVault? savedLoginCredentialVault,
    this.ohosSnapshotBridge,
    this.rsaEncryptor = const RsaPasswordEncryptor(),
    this.endpointGuard = const HttpsOnlyEndpointGuard(),
    this.passwordRsaTransportSupportedProvider,
    this.cachedRsaPublicKeyProvider,
    this.onReloginRequiredWithUsername,
    this.onAccountDeletedRoutedToLogin,
    this.logger,
  })  : multiSessionVaultStore = multiSessionVaultStore ??
            (secureVault == null
                ? null
                : MultiSessionVaultStore(secureVault: secureVault)),
        savedLoginCredentialVault = savedLoginCredentialVault ??
            (secureVault == null
                ? null
                : SavedLoginCredentialVault(secureVault: secureVault));

  final FortuneApiClient? Function() apiClientProvider;
  final ActiveSessionVault activeSessionVault;
  final ServerRevocationOutboxStore outboxStore;
  final ActiveScopeCubit activeScopeCubit;
  final AppLockController? appLockController;
  final EncryptedDraftAndPendingStore? draftAndPendingStore;
  final DraftKeyringStore? draftKeyringStore;
  final SecureVaultPort? secureVault;
  final MultiSessionVaultStore? multiSessionVaultStore;
  final SavedLoginCredentialVault? savedLoginCredentialVault;
  final OhosDesktopSnapshotBridge? ohosSnapshotBridge;
  final RsaPasswordEncryptor rsaEncryptor;
  final HttpsOnlyEndpointGuard endpointGuard;
  final bool? Function()? passwordRsaTransportSupportedProvider;
  final String? Function()? cachedRsaPublicKeyProvider;
  final void Function(String username)? onReloginRequiredWithUsername;
  final void Function()? onAccountDeletedRoutedToLogin;
  final SanitizedRingLogger? logger;

  FortuneApiClient _requireAuthenticatedHttpsClient() {
    final FortuneApiClient? client = apiClientProvider();
    if (client == null) {
      throw const ValidationFailure('请先连接服务器后再操作');
    }
    // 二次强校当前连接节点必须满足 AUTHENTICATED_HTTPS 传输门禁（非调试白名单的一切明文 http:// 前置硬阻断）
    endpointGuard.parseAndValidateUrl(client.origin.originUrl);
    return client;
  }

  /// [1/5] `GET /system/user/profile` -> `ResponseDTO<UserProfileDTO(UserDTO user, String roleName)>`。
  @override
  Future<UserProfileDetailDto> fetchUserProfile() async {
    final FortuneApiClient client = _requireAuthenticatedHttpsClient();
    final FortuneApiResponse<Object?> resp =
        await client.getJson('/system/user/profile');
    final UserProfileDetailDto detail =
        UserProfileDetailDto.fromJson(_asMap(resp.data));
    activeScopeCubit.syncUserProfileDetail(detail);
    await _persistUpdatedCachedUserInfo();
    return detail;
  }

  /// [2/5] `PUT /system/user/profile`（四字段完整回传防 `null` 覆盖）。
  @override
  Future<UserProfileDetailDto> updateUserProfile(
    UpdateUserProfileCommandDto command,
  ) async {
    // 前置强校 nickname<=32、phoneNumber<=18、email<=128+格式、sex∈{0,1,2}，违例 0 发包！
    final Map<String, Object?> fullBody = command.toFullFourFieldWireJson();
    final FortuneApiClient client = _requireAuthenticatedHttpsClient();
    final FortuneApiResponse<Object?> resp = await client.putJson(
      '/system/user/profile',
      body: fullBody,
    );

    UserProfileDetailDto updated;
    final Map<String, Object?> respMap = _asMap(resp.data);
    if (respMap.isNotEmpty &&
        (respMap.containsKey('user') ||
            respMap.containsKey('userId') ||
            respMap.containsKey('username'))) {
      updated = UserProfileDetailDto.fromJson(respMap);
    } else {
      final UserDto? cur = activeScopeCubit.state.currentUser?.userInfo;
      updated = UserProfileDetailDto(
        userId: cur?.userId ?? activeScopeCubit.state.snapshot.userId ?? 0,
        roleId: cur?.roleId,
        roleName: cur?.roleName ?? '',
        username: cur?.username ?? activeScopeCubit.state.username,
        nickname: command.nickname.trim(),
        phoneNumber: command.phoneNumber.trim(),
        email: command.email.trim(),
        sex: command.sex,
        avatar: cur?.avatar ?? '',
        loginIp: cur?.loginIp ?? '',
        remark: cur?.remark ?? '',
      );
    }

    activeScopeCubit.syncUserProfileDetail(updated);
    await _persistUpdatedCachedUserInfo();
    logger?.info('sys_profile', '个人资料四字段完整更新成功');
    return updated;
  }

  /// [3/5] `POST /system/user/profile/avatar`（Multipart 表单字段名精确为 `"avatarfile"`，兼容 `10次/300s` 限流提示）。
  @override
  Future<String> uploadAvatar({
    required String fileName,
    required Uint8List fileBytes,
    String mimeType = 'image/png',
  }) async {
    if (fileBytes.isEmpty) {
      throw const ValidationFailure('头像文件字节不能为空，请重新选择图片');
    }
    final String cleanFileName =
        fileName.trim().isEmpty ? 'avatar.png' : fileName.trim();
    final FortuneApiClient client = _requireAuthenticatedHttpsClient();

    try {
      final FortuneApiResponse<Object?> resp =
          await client.postSingleMultipartFileJson(
        '/system/user/profile/avatar',
        fieldName: 'avatarfile',
        bytes: fileBytes,
        fileName: cleanFileName,
        mimeType: mimeType,
      );
      final String imgUrl = _extractAvatarImgUrl(resp.data);
      if (imgUrl.isEmpty) {
        throw const FortuneBusinessException(
          bizCode: -1,
          message: '头像上传未返回有效图片地址，请重试',
        );
      }
      activeScopeCubit.syncUserAvatarUrl(imgUrl);
      await _persistUpdatedCachedUserInfo();
      logger?.info('sys_profile', '头像上传更新成功');
      return imgUrl;
    } on FortuneBusinessException catch (e) {
      if (e.bizCode == FortuneBizCodes.rateLimited || e.bizCode == -429) {
        throw FortuneBusinessException(
          bizCode: e.bizCode,
          message: '头像上传过于频繁（限流 10次/300秒），请稍后再试',
        );
      }
      rethrow;
    } on DioException catch (e) {
      if (e.response?.statusCode == 429) {
        throw const FortuneBusinessException(
          bizCode: FortuneBizCodes.rateLimited,
          message: '头像上传过于频繁（限流 10次/300秒），请稍后再试',
        );
      }
      rethrow;
    }
  }

  /// [4/5] `PUT /system/user/profile/password`（`M0-S2 passwordRsaTransportSupported` 双基线零锁号改密 + 会话驱逐重登）。
  @override
  Future<void> updatePasswordAndEvictSession({
    required String oldPassword,
    required String newPassword,
  }) async {
    if (oldPassword.trim().isEmpty) {
      throw const ValidationFailure('原密码不能为空');
    }
    if (newPassword.length < 6 || newPassword.length > 50) {
      throw ValidationFailure(
        '新密码长度必须严格在 6~50 个字符之间（当前 ${newPassword.length} 位）',
      );
    }
    if (newPassword == oldPassword) {
      throw const ValidationFailure(
        '新密码不能与原密码相同',
      );
    }

    final FortuneApiClient client = _requireAuthenticatedHttpsClient();
    final String currentUsername = activeScopeCubit.state.username.isNotEmpty
        ? activeScopeCubit.state.username
        : (activeScopeCubit.state.currentUser?.userInfo.username ?? '');

    final bool rsaSupported =
        await _resolvePasswordRsaTransportSupported(client);
    String? rsaPublicKey;
    if (rsaSupported) {
      rsaPublicKey = await _resolveRsaPublicKey(client);
    }

    final PasswordTransportPayload oldPayload =
        rsaEncryptor.buildPasswordTransportPayload(
      operation: PasswordTransportOperation.changePassword,
      plainPassword: oldPassword,
      rsaPublicKeyBase64: rsaPublicKey,
      passwordRsaTransportSupported: rsaSupported,
    );
    final PasswordTransportPayload newPayload =
        rsaEncryptor.buildPasswordTransportPayload(
      operation: PasswordTransportOperation.changePassword,
      plainPassword: newPassword,
      rsaPublicKeyBase64: rsaPublicKey,
      passwordRsaTransportSupported: rsaSupported,
    );

    // 显式携带 rsaEncrypted 布尔位：v1.8.2-freeze 为 true（双密文），db214a9 / 839f0b2 为 false（钉扎 TLS 直传零锁号）
    final Map<String, Object?> body = <String, Object?>{
      'oldPassword': oldPayload.passwordFieldValue,
      'newPassword': newPayload.passwordFieldValue,
      'rsaEncrypted': newPayload.rsaEncrypted,
    };

    try {
      await client.putJson('/system/user/profile/password', body: body);
    } on FortuneBusinessException catch (e) {
      if (e.bizCode == FortuneBizCodes.rateLimited || e.bizCode == -429) {
        throw FortuneBusinessException(
          bizCode: e.bizCode,
          message: '密码修改请求过于频繁（限流 10次/300秒），请稍后再试',
        );
      }
      rethrow;
    }

    // 改密成功闭环：sessionEpoch++、清空当前活跃 JWT 与多会话旧票/旧记住密码、保留设备级 PIN fortune.v3.app_lock.verifier、触发鸿蒙图 7F 场景 C
    final ActiveSessionRecord preEvictRec = activeSessionVault.currentRecord;
    final int preEvictUserId = preEvictRec.userId ??
        activeScopeCubit.state.snapshot.userId ??
        activeScopeCubit.state.currentUser?.userInfo.userId ??
        0;
    if (multiSessionVaultStore != null && preEvictUserId > 0) {
      await multiSessionVaultStore!.purgeForUserScopeAndVerifyEmpty(
        serverOriginId: client.origin.originId,
        userId: preEvictUserId,
        username: currentUsername,
      );
    }
    if (savedLoginCredentialVault != null) {
      await savedLoginCredentialVault!.purgeForUserScopeAndVerifyEmpty(
        serverOriginId: client.origin.originId,
        username: currentUsername,
      );
    }
    await activeSessionVault.evictActiveSessionAndBumpEpoch();
    await secureVault?.delete(
      namespace: VaultNamespace.activeSession,
      key: LegacyStorageKeys.v3CachedUserInfo,
    );
    activeScopeCubit.invalidateSessionEpoch(
      reason: 'PASSWORD_CHANGED_RELOGIN_REQUIRED',
    );
    appLockController?.bindLockedSessionAnchor(
      serverOrigin: null,
      username: '',
      userId: null,
    );
    if (ohosSnapshotBridge != null) {
      await ohosSnapshotBridge!.purgeLegacyAndEnsureEmpty();
    }
    logger?.security(
      'pwd_change',
      '登录密码修改完成 (rsaEncrypted=${newPayload.rsaEncrypted})：已递增 sessionEpoch 清空活跃 JWT 并保留设备级应用锁 PIN',
    );
    onReloginRequiredWithUsername?.call(currentUsername);
  }

  /// [5/5] `DELETE /system/user/profile`（全基线恒走 RSA PKCS#1 验密 + `(serverId, userId)` 作用域密码学粉碎与回读零残留）。
  @override
  Future<ScopedAccountWipeVerificationReport>
      selfDeleteAccountWithRsaAndShredScope({
    required String plainPassword,
  }) async {
    final OrthogonalRbacAuthorizer authorizer = activeScopeCubit.authorizer;
    if (authorizer.isBuiltInSuperAdmin) {
      throw const RbacPermissionDeniedException(
        requiredPermission: 'non_built_in_super_admin',
        message: '系统管理员账号受保护，不支持自助注销',
      );
    }
    if (plainPassword.trim().isEmpty) {
      throw const ValidationFailure('请输入当前登录密码以确认永久注销账号');
    }

    final FortuneApiClient client = _requireAuthenticatedHttpsClient();
    final ActiveSessionRecord preDeleteSession =
        activeSessionVault.currentRecord;
    final String targetServerId = preDeleteSession.serverId.trim().isNotEmpty
        ? preDeleteSession.serverId.trim()
        : client.origin.originId;
    final int targetUserId = preDeleteSession.userId ??
        activeScopeCubit.state.snapshot.userId ??
        activeScopeCubit.state.currentUser?.userInfo.userId ??
        0;
    final String? retiringJwt = preDeleteSession.jwtToken;
    final String targetUsername = activeScopeCubit.state.username.trim().isNotEmpty
        ? activeScopeCubit.state.username.trim()
        : (activeScopeCubit.state.currentUser?.userInfo.username.trim() ?? '');

    // 全基线（含 db214a9 / 839f0b2 / v1.8.2-freeze）统一拉取 /getRsaPublicKey 执行 PKCS#1 加密
    final String rsaPublicKey = await _resolveRsaPublicKey(client);
    final PasswordTransportPayload encryptedPwd =
        rsaEncryptor.buildPasswordTransportPayload(
      operation: PasswordTransportOperation.accountSelfDeletion,
      plainPassword: plainPassword,
      rsaPublicKeyBase64: rsaPublicKey,
    );

    try {
      await client.deleteJson(
        '/system/user/profile',
        body: <String, Object?>{
          'password': encryptedPwd.passwordFieldValue,
        },
      );
    } on FortuneBusinessException catch (e) {
      if (e.bizCode == FortuneBizCodes.rateLimited || e.bizCode == -429) {
        throw FortuneBusinessException(
          bizCode: e.bizCode,
          message: '账号注销操作触发安全限流（10次/3600秒），请稍后再试',
        );
      }
      rethrow;
    }

    // ── 收到 HTTP 200 & code == 0：执行作用域级密码学粉碎与逐项回读零残留核验 ──
    // 1. 立即递增 sessionEpoch++ 并物理擦除当前活跃 JWT 与缓存用户资料
    final ActiveSessionRecord evictedRec =
        await activeSessionVault.evictActiveSessionAndBumpEpoch();
    final int nextEpoch = evictedRec.sessionEpoch;
    activeScopeCubit.invalidateSessionEpoch(reason: 'ACCOUNT_SELF_DELETED');
    await secureVault?.delete(
      namespace: VaultNamespace.activeSession,
      key: LegacyStorageKeys.v3CachedUserInfo,
    );
    appLockController?.bindLockedSessionAnchor(
      serverOrigin: null,
      username: '',
      userId: null,
    );

    // 2. 物理擦除 ServerRevocationOutboxStore 中属于当前 (serverId, userId) 作用域的待注销记录
    await outboxStore.purgeRecordsForUserScopeAndVerifyReadback(
      serverOriginKey: targetServerId,
      userId: targetUserId > 0 ? targetUserId : null,
      matchingJwts: <String>[?retiringJwt],
    );

    // 3. 物理擦除 EncryptedDraftAndPendingStore 中 (serverId, userId, *, *, *) 全部五元组草稿、未决锁及 DraftKeyringStore 对称主密钥 DEK
    if (targetUserId > 0) {
      if (draftAndPendingStore != null) {
        await draftAndPendingStore!.wipeAllForUserScope(
          serverId: targetServerId,
          userId: targetUserId,
        );
      } else if (draftKeyringStore != null) {
        await draftKeyringStore!.destroyKeysForUserScope(
          serverOriginKey: targetServerId,
          userId: targetUserId,
        );
      }
    }

    // 3b. 物理擦除 MultiSessionVaultStore 与 SavedLoginCredentialVault 中当前 (serverId, userId/username) 全部密文记录（G-M5-04）
    if (multiSessionVaultStore != null) {
      await multiSessionVaultStore!.purgeForUserScopeAndVerifyEmpty(
        serverOriginId: targetServerId,
        userId: targetUserId,
        username: targetUsername,
      );
    }
    if (savedLoginCredentialVault != null) {
      await savedLoginCredentialVault!.purgeForUserScopeAndVerifyEmpty(
        serverOriginId: targetServerId,
        username: targetUsername,
      );
    }

    // 4. 触发鸿蒙桌面卡片图 7F 场景 C（先落盘 clearRequired = true 墓碑再清扫 23 键与 EL2 RdbStore）
    final OhosPurgeResult ohosResult = ohosSnapshotBridge != null
        ? await ohosSnapshotBridge!.purgeLegacyAndEnsureEmpty()
        : OhosPurgeResult.skippedNonOhos;

    // 5. 逐项回读核验：断言当前 (serverId, userId) 作用域的 JWT、待注销槽、加密草稿、未决锁与 DEK 残留严格为 0！
    final int activeJwtRemaining =
        activeSessionVault.currentRecord.hasActiveJwt ? 1 : 0;
    final int outboxRemaining = await outboxStore.countRecordsForUserScope(
      serverOriginKey: targetServerId,
      userId: targetUserId > 0 ? targetUserId : null,
      matchingJwts: <String>[?retiringJwt],
    );
    final int draftsRemaining = (targetUserId > 0 && draftAndPendingStore != null)
        ? (await draftAndPendingStore!.listAllDraftsForUser(
            serverId: targetServerId,
            userId: targetUserId,
          ))
            .length
        : 0;
    final int pendingRemaining =
        (targetUserId > 0 && draftAndPendingStore != null)
            ? (await draftAndPendingStore!.listAllPendingSubmissionsForUser(
                serverId: targetServerId,
                userId: targetUserId,
              ))
                .length
            : 0;
    final bool hasDek = targetUserId > 0 &&
        draftKeyringStore != null &&
        await draftKeyringStore!.hasMasterDek(
          serverOriginKey: targetServerId,
          userId: targetUserId,
        );

    final int multiSessionRemaining = multiSessionVaultStore != null
        ? await multiSessionVaultStore!.countRemainingForUserScope(
            serverOriginId: targetServerId,
            userId: targetUserId,
            username: targetUsername,
          )
        : 0;
    final int savedCredsRemaining = savedLoginCredentialVault != null
        ? await savedLoginCredentialVault!.countRemainingForUserScope(
            serverOriginId: targetServerId,
            username: targetUsername,
          )
        : 0;

    final String? preservedPinVerifier = await secureVault?.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockVerifier,
    );

    final ScopedAccountWipeVerificationReport report =
        ScopedAccountWipeVerificationReport(
      wipedServerId: targetServerId,
      wipedUserId: targetUserId,
      newSessionEpoch: nextEpoch,
      activeJwtRemainingCount: activeJwtRemaining,
      outboxRemainingCountForScope: outboxRemaining,
      encryptedDraftsRemainingCountForScope: draftsRemaining,
      pendingSubmissionsRemainingCountForScope: pendingRemaining,
      hasMasterDekForScope: hasDek,
      deviceAppLockVerifierPreserved:
          preservedPinVerifier != null && preservedPinVerifier.isNotEmpty,
      ohosPurgeResult: ohosResult,
      multiSessionRemainingCountForScope: multiSessionRemaining,
      savedCredentialsRemainingCountForScope: savedCredsRemaining,
    );

    if (!report.isZeroResidualVerified) {
      throw StateError(
        '账号自助注销作用域密码学粉碎回读校验未归零: '
        'jwt=$activeJwtRemaining, outbox=$outboxRemaining, '
        'drafts=$draftsRemaining, pending=$pendingRemaining, '
        'multiSession=$multiSessionRemaining, savedCreds=$savedCredsRemaining, hasDek=$hasDek',
      );
    }

    logger?.security(
      'account_self_delete',
      '账号自助注销完成：已验证当前作用域 ($targetServerId, userId=$targetUserId) 密文资产 0 残留且设备级 PIN 完好保留',
    );
    onAccountDeletedRoutedToLogin?.call();
    return report;
  }

  Future<bool> _resolvePasswordRsaTransportSupported(
    FortuneApiClient client,
  ) async {
    final bool? cached = passwordRsaTransportSupportedProvider?.call();
    if (cached != null) {
      return cached;
    }
    final FortuneApiResponse<Object?> cfgResp =
        await client.getJson('/getConfig');
    final ServerBootstrapConfigDto cfg =
        ServerBootstrapConfigDto.fromJson(_asMap(cfgResp.data));
    return cfg.passwordRsaTransportSupported == true;
  }

  Future<String> _resolveRsaPublicKey(FortuneApiClient client) async {
    final String? cached = cachedRsaPublicKeyProvider?.call()?.trim();
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }
    final FortuneApiResponse<Object?> resp =
        await client.getJson('/getRsaPublicKey');
    final String pub = _extractScalarString(resp.data);
    if (pub.isEmpty) {
      throw StateError('/getRsaPublicKey 返回空公钥，拒绝执行口令加密传输');
    }
    return pub;
  }

  Future<void> _persistUpdatedCachedUserInfo() async {
    final CurrentLoginUserDto? cur = activeScopeCubit.state.currentUser;
    if (cur == null) {
      return;
    }
    final String encoded = cur.toJsonString();
    if (secureVault != null) {
      await secureVault!.write(
        namespace: VaultNamespace.activeSession,
        key: LegacyStorageKeys.v3CachedUserInfo,
        value: encoded,
      );
    }
    final String activeServerId = activeSessionVault.currentRecord.serverId.isNotEmpty
        ? activeSessionVault.currentRecord.serverId
        : activeScopeCubit.state.snapshot.serverId;
    if (multiSessionVaultStore != null &&
        activeServerId.isNotEmpty &&
        cur.userInfo.userId > 0) {
      await multiSessionVaultStore!.updateUserProfileSnapshot(
        serverId: activeServerId,
        userId: cur.userInfo.userId,
        username: cur.userInfo.username,
        nickname: cur.userInfo.nickname,
        avatar: cur.userInfo.avatar,
        cachedUserInfoJson: encoded,
      );
    }
  }

  static String _extractAvatarImgUrl(Object? data) {
    if (data == null) {
      return '';
    }
    if (data is String) {
      return data.trim();
    }
    final Map<String, Object?> map = _asMap(data);
    final Object? candidate =
        map['imgUrl'] ?? map['avatar'] ?? map['url'] ?? map['fileName'];
    return candidate?.toString().trim() ?? '';
  }

  static String _extractScalarString(Object? raw) {
    if (raw == null) {
      return '';
    }
    if (raw is String) {
      return raw.trim();
    }
    if (raw is Map) {
      final Object? nested = raw['key'] ?? raw['publicKey'] ?? raw['data'];
      return nested?.toString().trim() ?? '';
    }
    return raw.toString().trim();
  }

  static Map<String, Object?> _asMap(Object? raw) {
    if (raw is Map) {
      return raw.map(
        (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
      );
    }
    if (raw is String && raw.trim().startsWith('{')) {
      try {
        final Object? decoded = jsonDecode(raw.trim());
        if (decoded is Map) {
          return decoded.map(
            (Object? k, Object? v) =>
                MapEntry<String, Object?>(k.toString(), v),
          );
        }
      } on FormatException {
        return const <String, Object?>{};
      }
    }
    return const <String, Object?>{};
  }
}

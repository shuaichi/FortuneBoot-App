import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/errors/fortune_failure.dart';
import 'package:fortuneboot/core/platform/ohos_desktop_snapshot_bridge.dart';
import 'package:fortuneboot/domain_shared/rbac/orthogonal_rbac_authorizer.dart';
import 'package:fortuneboot/domain_shared/rbac/rbac_capabilities.dart';
import 'package:meta/meta.dart';

/// 服务端 `GET /system/user/profile` 返回的完整个人资料快照（对齐 `ResponseDTO<UserProfileDTO(UserDTO user, String roleName)>`）。
@immutable
class UserProfileDetailDto extends Equatable {
  const UserProfileDetailDto({
    required this.userId,
    required this.username,
    this.roleId,
    this.roleName = '',
    this.nickname = '',
    this.email = '',
    this.phoneNumber = '',
    this.sex = 0,
    this.avatar = '',
    this.loginIp = '',
    this.loginDate = '',
    this.createTime = '',
    this.remark = '',
  });

  factory UserProfileDetailDto.fromJson(Map<String, Object?> json) {
    final Object? rawUser = json['user'] ?? json['userInfo'];
    final Map<String, Object?> userMap = rawUser is Map
        ? rawUser.map(
            (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
          )
        : json;
    final String topRoleName = json['roleName']?.toString().trim() ?? '';
    final String nestedRoleName = userMap['roleName']?.toString().trim() ?? '';
    return UserProfileDetailDto(
      userId: _parseProfileInt(userMap['userId'] ?? json['userId']) ?? 0,
      roleId: _parseProfileInt(userMap['roleId'] ?? json['roleId']),
      roleName: topRoleName.isNotEmpty ? topRoleName : nestedRoleName,
      username:
          (userMap['username'] ?? userMap['userName'])?.toString().trim() ?? '',
      nickname:
          (userMap['nickname'] ?? userMap['nickName'])?.toString().trim() ?? '',
      email: userMap['email']?.toString().trim() ?? '',
      phoneNumber: (userMap['phoneNumber'] ?? userMap['phonenumber'])
              ?.toString()
              .trim() ??
          '',
      sex: (_parseProfileInt(userMap['sex']) ?? 0).clamp(0, 2),
      avatar: userMap['avatar']?.toString().trim() ?? '',
      loginIp: userMap['loginIp']?.toString().trim() ?? '',
      loginDate:
          (userMap['loginDate'] ?? json['loginDate'])?.toString().trim() ?? '',
      createTime:
          (userMap['createTime'] ?? json['createTime'])?.toString().trim() ??
              '',
      remark: userMap['remark']?.toString().trim() ?? '',
    );
  }

  final int userId;
  final int? roleId;
  final String roleName;
  final String username;
  final String nickname;
  final String email;
  final String phoneNumber;

  /// `0` 未知/保密 · `1` 男 · `2` 女（对齐服务端 `BasicEnum / SexEnum`）。
  final int sex;
  final String avatar;
  final String loginIp;
  final String loginDate;
  final String createTime;
  final String remark;

  String get displayName => nickname.isNotEmpty ? nickname : username;

  String get sexLabelZh => switch (sex) {
        1 => '男',
        2 => '女',
        _ => '保密',
      };

  String get sexLabelEn => switch (sex) {
        1 => 'Male',
        2 => 'Female',
        _ => 'Not Set',
      };

  String sexLabelForLocale(String languageCode) =>
      languageCode.trim().toLowerCase().startsWith('en')
          ? sexLabelEn
          : sexLabelZh;

  UserProfileDetailDto copyWith({
    String? roleName,
    String? nickname,
    String? email,
    String? phoneNumber,
    int? sex,
    String? avatar,
  }) {
    return UserProfileDetailDto(
      userId: userId,
      username: username,
      roleId: roleId,
      roleName: roleName ?? this.roleName,
      nickname: nickname ?? this.nickname,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      sex: sex ?? this.sex,
      avatar: avatar ?? this.avatar,
      loginIp: loginIp,
      loginDate: loginDate,
      createTime: createTime,
      remark: remark,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        userId,
        roleId,
        roleName,
        username,
        nickname,
        email,
        phoneNumber,
        sex,
        avatar,
        loginIp,
        loginDate,
        createTime,
        remark,
      ];
}

/// `PUT /system/user/profile` 四字段完整回传指令（对齐 `UpdateProfileCommand` 与 `UserModel.loadUpdateProfileCommand`）。
///
/// 【工程约束 / 防误报】
/// 服务端 `UserModel.loadUpdateProfileCommand(command)` 会无条件以请求体中的 `sex / nickname / phoneNumber / email`
/// 四字段全量覆盖实体属性。因此客户端**必须完整回传全部四字段**（未修改字段原样回传既有快照值，严禁漏传导致被置 `null`）！
@immutable
class UpdateUserProfileCommandDto extends Equatable {
  const UpdateUserProfileCommandDto({
    required this.nickname,
    required this.phoneNumber,
    required this.email,
    required this.sex,
  });

  /// 基于既有资料快照合并局部修改，保证未改字段 100% 带原值完整回传。
  factory UpdateUserProfileCommandDto.mergeFromExisting({
    required UserProfileDetailDto existing,
    String? nickname,
    String? phoneNumber,
    String? email,
    int? sex,
  }) {
    return UpdateUserProfileCommandDto(
      nickname: (nickname ?? existing.nickname).trim(),
      phoneNumber: (phoneNumber ?? existing.phoneNumber).trim(),
      email: (email ?? existing.email).trim(),
      sex: sex ?? existing.sex,
    );
  }

  static const int maxNicknameLength = 32;
  static const int maxPhoneLength = 18;
  static const int maxEmailLength = 128;

  static final RegExp _emailFormatRegex = RegExp(
    r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
  );

  final String nickname;
  final String phoneNumber;
  final String email;
  final int sex;

  /// 客户端前置硬校验（违例抛出 [ValidationFailure]，确保 0 字节无效网络包发出）。
  void validateOrThrow() {
    final String cleanNick = nickname.trim();
    if (cleanNick.isEmpty) {
      throw const ValidationFailure('用户昵称不能为空');
    }
    if (cleanNick.runes.length > maxNicknameLength) {
      throw ValidationFailure(
        '用户昵称长度不能超过 $maxNicknameLength 个字符（当前 ${cleanNick.runes.length} 字）',
      );
    }
    final String cleanPhone = phoneNumber.trim();
    if (cleanPhone.runes.length > maxPhoneLength) {
      throw ValidationFailure(
        '手机号码长度不能超过 $maxPhoneLength 个字符（当前 ${cleanPhone.runes.length} 字）',
      );
    }
    final String cleanEmail = email.trim();
    if (cleanEmail.runes.length > maxEmailLength) {
      throw ValidationFailure(
        '电子邮箱长度不能超过 $maxEmailLength 个字符（当前 ${cleanEmail.runes.length} 字）',
      );
    }
    if (cleanEmail.isNotEmpty && !_emailFormatRegex.hasMatch(cleanEmail)) {
      throw const ValidationFailure('请输入合法的电子邮箱格式');
    }
    if (sex < 0 || sex > 2) {
      throw const ValidationFailure('性别取值非法（仅支持 0 保密 / 1 男 / 2 女）');
    }
  }

  Map<String, Object?> toFullFourFieldWireJson() {
    validateOrThrow();
    return <String, Object?>{
      'nickname': nickname.trim(),
      'phoneNumber': phoneNumber.trim(),
      'email': email.trim(),
      'sex': sex,
    };
  }

  @override
  List<Object?> get props => <Object?>[nickname, phoneNumber, email, sex];
}

/// 账号自助注销前逐组实时三分支处置分类（严格对齐 `UserApplicationService.cleanupUserGroups:170-214`）。
enum GroupDeletionDispositionBranch {
  /// 分支 ①：单人独有分组（`members.length == 1 && members.first == self`）——级联软删该分组及旗下全部资产。
  branch1SoleGroupCascadeDelete,

  /// 分支 ②：多人共享组且本人为唯一 `OWNER`——共享组保留，按 `members.filter(!self).findFirst()` 自动顺位继承 `OWNER`。
  branch2UniqueOwnerTransferToFirstSuccessor,

  /// 分支 ③：存在其他 `OWNER` 的共享组，或本人为 `ACTOR / VISITOR`——共享组保留，仅移除本人成员关系。
  branch3SharedGroupRemoveSelfOnly,
}

/// 跨特性轻量分组成员快照（供注销三分支预检解算使用，零 `L2` 横向耦合）。
@immutable
class GroupDeletionMemberSnapshot extends Equatable {
  const GroupDeletionMemberSnapshot({
    required this.relationId,
    this.userId,
    this.username = '',
    this.nickname = '',
    this.roleType,
  });

  final int relationId;
  final int? userId;
  final String username;
  final String nickname;
  final GroupRole? roleType;

  String get displayName =>
      nickname.trim().isNotEmpty ? nickname.trim() : username.trim();

  bool matchesUser({required int currentUserId, required String currentUsername}) {
    if (currentUserId > 0 && userId != null && userId == currentUserId) {
      return true;
    }
    final String cleanTarget = currentUsername.trim().toLowerCase();
    if (cleanTarget.isNotEmpty &&
        username.trim().toLowerCase() == cleanTarget) {
      return true;
    }
    return false;
  }

  @override
  List<Object?> get props =>
      <Object?>[relationId, userId, username, nickname, roleType];
}

/// 单个分组在账号注销时的实时预检结果项。
@immutable
class GroupSelfDeletionImpactItem extends Equatable {
  const GroupSelfDeletionImpactItem({
    required this.groupId,
    required this.groupName,
    required this.branch,
    required this.memberCount,
    required this.selfRole,
    required this.dispositionSummaryZh,
    this.successorDisplayName,
    this.successorUsername,
  });

  final int groupId;
  final String groupName;
  final GroupDeletionDispositionBranch branch;
  final int memberCount;
  final GroupRole selfRole;
  final String dispositionSummaryZh;

  String dispositionSummaryForLocale(String languageCode) {
    if (!languageCode.trim().toLowerCase().startsWith('en')) {
      return dispositionSummaryZh;
    }
    return switch (branch) {
      GroupDeletionDispositionBranch.branch1SoleGroupCascadeDelete =>
        'Personal Group · Permanently deletes this group and all its books, accounts, bills, orders, items, and recurring rules',
      GroupDeletionDispositionBranch
            .branch2UniqueOwnerTransferToFirstSuccessor =>
        'Shared Group Kept · Admin role transfers automatically to ${(successorDisplayName ?? "").trim().isNotEmpty ? successorDisplayName!.trim() : "the first member"}',
      GroupDeletionDispositionBranch.branch3SharedGroupRemoveSelfOnly =>
        'Shared Group Kept · Only removes your membership without affecting other members or books',
    };
  }
  final String? successorDisplayName;
  final String? successorUsername;

  @override
  List<Object?> get props => <Object?>[
        groupId,
        groupName,
        branch,
        memberCount,
        selfRole,
        dispositionSummaryZh,
        successorDisplayName,
        successorUsername,
      ];
}

/// 确定性逐组三分支注销影响解算器（100% 对齐 `UserApplicationService.cleanupUserGroups:170-214`）。
final class GroupSelfDeletionPrecheckResolver {
  const GroupSelfDeletionPrecheckResolver();

  GroupSelfDeletionImpactItem resolve({
    required int groupId,
    required String groupName,
    required GroupRole? fallbackGroupRole,
    required List<GroupDeletionMemberSnapshot> members,
    required int currentUserId,
    required String currentUsername,
  }) =>
      evaluateSingleGroup(
        groupId: groupId,
        groupName: groupName,
        fallbackGroupRole: fallbackGroupRole,
        members: members,
        currentUserId: currentUserId,
        currentUsername: currentUsername,
      );

  static GroupSelfDeletionImpactItem evaluateSingleGroup({
    required int groupId,
    required String groupName,
    required GroupRole? fallbackGroupRole,
    required List<GroupDeletionMemberSnapshot> members,
    required int currentUserId,
    required String currentUsername,
  }) {
    GroupDeletionMemberSnapshot? selfMember;
    final List<GroupDeletionMemberSnapshot> otherMembers =
        <GroupDeletionMemberSnapshot>[];

    for (final GroupDeletionMemberSnapshot m in members) {
      if (selfMember == null &&
          m.matchesUser(
            currentUserId: currentUserId,
            currentUsername: currentUsername,
          )) {
        selfMember = m;
      } else {
        otherMembers.add(m);
      }
    }

    final GroupRole effectiveSelfRole =
        selfMember?.roleType ?? fallbackGroupRole ?? GroupRole.visitor;
    final int totalMembers =
        members.isEmpty ? 1 : (selfMember == null ? members.length + 1 : members.length);

    // 分支 ①：单人独有组（members.length == 1 && members.first == currentUser）
    if (otherMembers.isEmpty) {
      return GroupSelfDeletionImpactItem(
        groupId: groupId,
        groupName: groupName,
        branch: GroupDeletionDispositionBranch.branch1SoleGroupCascadeDelete,
        memberCount: 1,
        selfRole: effectiveSelfRole,
        dispositionSummaryZh:
            '独有分组 · 注销后将一并清理本分组及旗下全部账本、账户、流水、单据、归物与周期规则',
      );
    }

    final bool hasOtherOwner = otherMembers.any(
      (GroupDeletionMemberSnapshot m) => m.roleType == GroupRole.owner,
    );

    // 分支 ②：本人为唯一 OWNER 的多人共享组 -> members.filter(!self).findFirst() 顺位继任
    if (effectiveSelfRole == GroupRole.owner && !hasOtherOwner) {
      final GroupDeletionMemberSnapshot successor = otherMembers.first;
      final String successorLabel = successor.displayName.isNotEmpty
          ? (successor.nickname.trim().isNotEmpty &&
                  successor.username.trim().isNotEmpty &&
                  successor.nickname.trim() != successor.username.trim()
              ? '${successor.nickname.trim()} (${successor.username.trim()})'
              : successor.displayName)
          : '首位顺位成员';
      return GroupSelfDeletionImpactItem(
        groupId: groupId,
        groupName: groupName,
        branch: GroupDeletionDispositionBranch
            .branch2UniqueOwnerTransferToFirstSuccessor,
        memberCount: totalMembers,
        selfRole: effectiveSelfRole,
        successorDisplayName: successor.displayName,
        successorUsername: successor.username,
        dispositionSummaryZh:
            '共享分组保留 · 管理员权限将自动移交予首位顺位成员：$successorLabel',
      );
    }

    // 分支 ③：存在其他 OWNER，或本人仅为 ACTOR / VISITOR
    return GroupSelfDeletionImpactItem(
      groupId: groupId,
      groupName: groupName,
      branch: GroupDeletionDispositionBranch.branch3SharedGroupRemoveSelfOnly,
      memberCount: totalMembers,
      selfRole: effectiveSelfRole,
      dispositionSummaryZh:
          '共享分组保留 · 仅移除您本人的成员关系，不影响组内其他成员与账本数据',
    );
  }
}

/// `G-M5-04` 账号自助注销后本地 `(serverId, userId)` 作用域密码学粉碎与逐项回读核验报告。
@immutable
class ScopedAccountWipeVerificationReport extends Equatable {
  const ScopedAccountWipeVerificationReport({
    required this.wipedServerId,
    required this.wipedUserId,
    required this.newSessionEpoch,
    required this.activeJwtRemainingCount,
    required this.outboxRemainingCountForScope,
    required this.encryptedDraftsRemainingCountForScope,
    required this.pendingSubmissionsRemainingCountForScope,
    required this.hasMasterDekForScope,
    required this.deviceAppLockVerifierPreserved,
    required this.ohosPurgeResult,
    this.multiSessionRemainingCountForScope = 0,
    this.savedCredentialsRemainingCountForScope = 0,
  });

  final String wipedServerId;
  final int wipedUserId;
  final int newSessionEpoch;
  final int activeJwtRemainingCount;
  final int outboxRemainingCountForScope;
  final int encryptedDraftsRemainingCountForScope;
  final int pendingSubmissionsRemainingCountForScope;
  final bool hasMasterDekForScope;
  final bool deviceAppLockVerifierPreserved;
  final OhosPurgeResult ohosPurgeResult;
  final int multiSessionRemainingCountForScope;
  final int savedCredentialsRemainingCountForScope;

  /// 是否严格满足 `G-M5-04` 当前作用域零残留断言。
  bool get isZeroResidualVerified =>
      activeJwtRemainingCount == 0 &&
      outboxRemainingCountForScope == 0 &&
      encryptedDraftsRemainingCountForScope == 0 &&
      pendingSubmissionsRemainingCountForScope == 0 &&
      multiSessionRemainingCountForScope == 0 &&
      savedCredentialsRemainingCountForScope == 0 &&
      !hasMasterDekForScope;

  @override
  List<Object?> get props => <Object?>[
        wipedServerId,
        wipedUserId,
        newSessionEpoch,
        activeJwtRemainingCount,
        outboxRemainingCountForScope,
        encryptedDraftsRemainingCountForScope,
        pendingSubmissionsRemainingCountForScope,
        hasMasterDekForScope,
        deviceAppLockVerifierPreserved,
        ohosPurgeResult,
        multiSessionRemainingCountForScope,
        savedCredentialsRemainingCountForScope,
      ];
}

/// `L3` 跨特性读取当前用户全部分组及成员列表以执行注销三分支实时预检的只读端口
/// （由 `L2 groups_books` 实现，`L1 app` 注入 View 1.4 / `settings_diagnostics`，零 `L2` 横向 `import`）。
abstract interface class UserGroupsDeletionPrecheckPort {
  Future<List<GroupSelfDeletionImpactItem>> inspectUserGroupsForSelfDeletion({
    required int currentUserId,
    required String currentUsername,
    required OrthogonalRbacAuthorizer authorizer,
  });
}

/// `L3` `SysProfileRest` 全量 5 端点个人资料、双基线改密与非内置超管 RSA 自助注销生命周期端口。
abstract interface class UserProfileLifecyclePort {
  /// [1/5] `GET /system/user/profile`
  Future<UserProfileDetailDto> fetchUserProfile();

  /// [2/5] `PUT /system/user/profile`（四字段全量回传防 `null` 覆盖）
  Future<UserProfileDetailDto> updateUserProfile(
    UpdateUserProfileCommandDto command,
  );

  /// [3/5] `POST /system/user/profile/avatar`（Multipart 表单字段名精确为 `"avatarfile"`）
  Future<String> uploadAvatar({
    required String fileName,
    required Uint8List fileBytes,
    String mimeType = 'image/png',
  });

  /// [4/5] `PUT /system/user/profile/password`（`M0-S2 passwordRsaTransportSupported` 双基线零锁号分流 + `sessionEpoch++` 驱逐重登）
  Future<void> updatePasswordAndEvictSession({
    required String oldPassword,
    required String newPassword,
  });

  /// [5/5] `DELETE /system/user/profile`（全基线恒走 RSA PKCS#1 验密 + `(serverId, userId)` 作用域密码学粉碎与回读零残留）
  Future<ScopedAccountWipeVerificationReport> selfDeleteAccountWithRsaAndShredScope({
    required String plainPassword,
  });
}

int? _parseProfileInt(Object? raw) {
  if (raw == null) {
    return null;
  }
  if (raw is int) {
    return raw;
  }
  if (raw is num) {
    return raw.toInt();
  }
  return int.tryParse(raw.toString().trim());
}

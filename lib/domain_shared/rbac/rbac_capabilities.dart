import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// 分组三级业务角色（对齐服务端 `OWNER(1)` / `ACTOR(2)` / `VISITOR(3)` 与 Compat P2 `roleType: "1"/"2"/"3"`）。
enum GroupRole {
  owner(1, '1', '管理员'),
  actor(2, '2', '协作者'),
  visitor(3, '3', '访客');

  const GroupRole(this.numericCode, this.wireCode, this.labelZh);

  final int numericCode;
  final String wireCode;
  final String labelZh;

  bool get isAtLeastActor => this == GroupRole.owner || this == GroupRole.actor;

  bool get isOwner => this == GroupRole.owner;

  static GroupRole? tryParseWire(Object? raw) {
    if (raw == null) {
      return null;
    }
    final String text = raw.toString().trim();
    for (final GroupRole role in GroupRole.values) {
      if (role.wireCode == text) {
        return role;
      }
    }
    return null;
  }
}

/// 分组级权限矩阵（严格按目标分组角色判定，与系统级超管权限正交解耦）。
@immutable
class GroupCapabilities extends Equatable {
  const GroupCapabilities({
    required this.role,
    required this.canReadAndExport,
    required this.canSetDefaultGroup,
    required this.canManageGroupAccountsAndDictionaries,
    required this.canRenameOrToggleGroup,
    required this.canInviteOrRemoveMember,
    required this.canDeleteGroup,
  });

  factory GroupCapabilities.fromRole(GroupRole? role) {
    if (role == null) {
      return unauthenticated;
    }
    final bool actorPlus = role.isAtLeastActor;
    final bool ownerOnly = role.isOwner;
    return GroupCapabilities(
      role: role,
      canReadAndExport: true,
      canSetDefaultGroup: actorPlus,
      canManageGroupAccountsAndDictionaries: actorPlus,
      canRenameOrToggleGroup: ownerOnly,
      canInviteOrRemoveMember: ownerOnly,
      canDeleteGroup: ownerOnly,
    );
  }

  static const GroupCapabilities unauthenticated = GroupCapabilities(
    role: null,
    canReadAndExport: false,
    canSetDefaultGroup: false,
    canManageGroupAccountsAndDictionaries: false,
    canRenameOrToggleGroup: false,
    canInviteOrRemoveMember: false,
    canDeleteGroup: false,
  );

  final GroupRole? role;
  final bool canReadAndExport;
  final bool canSetDefaultGroup;
  final bool canManageGroupAccountsAndDictionaries;
  final bool canRenameOrToggleGroup;
  final bool canInviteOrRemoveMember;
  final bool canDeleteGroup;

  /// 双基线（`db214a9` 与 `839f0b2/v1.8.2-freeze`）编辑分组时统一只读锁定默认币种（对齐 `BUG-01`）。
  bool get isDefaultCurrencyLockedOnEdit => true;

  @override
  List<Object?> get props => <Object?>[
        role,
        canReadAndExport,
        canSetDefaultGroup,
        canManageGroupAccountsAndDictionaries,
        canRenameOrToggleGroup,
        canInviteOrRemoveMember,
        canDeleteGroup,
      ];
}

/// 账本级权限枚举与能力矩阵（对齐 `@fortune.bookVisitorPermission / bookActorPermission / groupOwner`）。
enum BookPermissionLevel {
  none,
  visitor,
  actor,
  owner,
}

@immutable
class BookPermission extends Equatable {
  const BookPermission({
    required this.level,
    required this.canReadBook,
    required this.canWriteBillsAndOrders,
    required this.canAdjustAccountBalance,
    required this.canCreateOrEditBook,
    required this.canMoveOrRestoreBookRecycle,
    required this.canSetDefaultBook,
    required this.canToggleBookEnable,
    required this.canHardDeleteBook,
  });

  factory BookPermission.fromGroupRole(GroupRole? role) {
    switch (role) {
      case null:
        return none;
      case GroupRole.visitor:
        return const BookPermission(
          level: BookPermissionLevel.visitor,
          canReadBook: true,
          canWriteBillsAndOrders: false,
          canAdjustAccountBalance: false,
          canCreateOrEditBook: false,
          canMoveOrRestoreBookRecycle: false,
          canSetDefaultBook: false,
          canToggleBookEnable: false,
          canHardDeleteBook: false,
        );
      case GroupRole.actor:
        return const BookPermission(
          level: BookPermissionLevel.actor,
          canReadBook: true,
          canWriteBillsAndOrders: true,
          // PATCH /fortune/account/balanceAdjust 按 @fortune.bookActorPermission(#adjustCommand.getBookId()) 门控。
          canAdjustAccountBalance: true,
          canCreateOrEditBook: true,
          canMoveOrRestoreBookRecycle: true,
          canSetDefaultBook: false,
          canToggleBookEnable: false,
          canHardDeleteBook: false,
        );
      case GroupRole.owner:
        return const BookPermission(
          level: BookPermissionLevel.owner,
          canReadBook: true,
          canWriteBillsAndOrders: true,
          canAdjustAccountBalance: true,
          canCreateOrEditBook: true,
          canMoveOrRestoreBookRecycle: true,
          canSetDefaultBook: true,
          canToggleBookEnable: true,
          canHardDeleteBook: true,
        );
    }
  }

  static const BookPermission none = BookPermission(
    level: BookPermissionLevel.none,
    canReadBook: false,
    canWriteBillsAndOrders: false,
    canAdjustAccountBalance: false,
    canCreateOrEditBook: false,
    canMoveOrRestoreBookRecycle: false,
    canSetDefaultBook: false,
    canToggleBookEnable: false,
    canHardDeleteBook: false,
  );

  final BookPermissionLevel level;
  final bool canReadBook;
  final bool canWriteBillsAndOrders;
  final bool canAdjustAccountBalance;
  final bool canCreateOrEditBook;
  final bool canMoveOrRestoreBookRecycle;
  final bool canSetDefaultBook;
  final bool canToggleBookEnable;
  final bool canHardDeleteBook;

  @override
  List<Object?> get props => <Object?>[
        level,
        canReadBook,
        canWriteBillsAndOrders,
        canAdjustAccountBalance,
        canCreateOrEditBook,
        canMoveOrRestoreBookRecycle,
        canSetDefaultBook,
        canToggleBookEnable,
        canHardDeleteBook,
      ];
}

/// 系统级运维与账号能力矩阵（对齐《卷 C-01 §2.3 & 图 6》）。
///
/// 【工程约束 / 防误报】
/// 1. 服务端 `CurrentLoginUserDTO` 无 `isAdmin` 布尔字段，内置超管严格按 `userId == 1 || roleKey == 'admin'` 判定并前置隐藏自助注销；
/// 2. 登录日志（`monitor:logininfor:list`）与操作日志（`monitor:operlog:list`）为两个互相独立的权限点，严禁合并为单一布尔开关！
@immutable
class SystemCapabilities extends Equatable {
  const SystemCapabilities({
    required this.userId,
    required this.roleKey,
    required this.permissions,
  });

  static const String wildcardPermission = '*:*:*';
  static const String loginLogPermission = 'monitor:logininfor:list';
  static const String operLogPermission = 'monitor:operlog:list';

  static const SystemCapabilities unauthenticated = SystemCapabilities(
    userId: null,
    roleKey: '',
    permissions: <String>{},
  );

  final int? userId;
  final String roleKey;
  final Set<String> permissions;

  bool get isAuthenticated => userId != null;

  bool get isBuiltInSuperAdmin =>
      userId == 1 || roleKey.trim().toLowerCase() == 'admin';

  bool get hasWildcardPermission => permissions.contains(wildcardPermission);

  /// 手动刷新全局汇率（`POST /fortune/currency/refresh`）要求 `*:*:*` 通配权限。
  bool get canRefreshCurrencyRates => hasWildcardPermission;

  /// 登录日志页签（`SysLogsRest.java:47`）独立鉴权。
  bool get canReadLoginLogs =>
      hasWildcardPermission || permissions.contains(loginLogPermission);

  /// 操作日志页签（`SysLogsRest.java:73`）独立鉴权。
  bool get canReadOperLogs =>
      hasWildcardPermission || permissions.contains(operLogPermission);

  /// 只要具备任一日志权限点即可从设置页看见日志入口，但未获授权的另一标签页仍独立锁定。
  bool get hasAnyAuditLogAccess => canReadLoginLogs || canReadOperLogs;

  /// 仅允许已登录且非内置超管的普通用户发起 RSA 验密自助注销。
  bool get canSelfDeleteAccount => isAuthenticated && !isBuiltInSuperAdmin;

  @override
  List<Object?> get props => <Object?>[userId, roleKey, permissions];
}

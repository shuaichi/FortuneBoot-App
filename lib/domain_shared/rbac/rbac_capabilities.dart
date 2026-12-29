import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:meta/meta.dart';

/// 客户端前置正交 RBAC 硬拦截异常（在发出任何网络字节前阻断越权写/读操作）。
class RbacPermissionDeniedException implements Exception {
  const RbacPermissionDeniedException({
    required this.requiredPermission,
    required this.message,
    this.currentGroupRole,
    this.currentSystemRoleKey,
  });

  final String requiredPermission;
  final String message;
  final GroupRole? currentGroupRole;
  final String? currentSystemRoleKey;

  @override
  String toString() =>
      'RbacPermissionDeniedException(required=$requiredPermission, '
      'groupRole=${currentGroupRole?.name}, roleKey=$currentSystemRoleKey): $message';
}

/// 分组三级业务角色（对齐服务端 `OWNER(1)` / `ACTOR(2)` / `VISITOR(3)` 与 Compat P2 `roleType: "1"/"2"/"3"`）。
enum GroupRole {
  owner(1, '1', '管理员', 'Admin'),
  actor(2, '2', '协作者', 'Member'),
  visitor(3, '3', '访客', 'Viewer');

  const GroupRole(this.numericCode, this.wireCode, this.labelZh, this.labelEn);

  final int numericCode;
  final String wireCode;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String languageCode) =>
      CompiledLocaleCatalog.t(languageCode, 'domain.group_role.$name');

  bool get isAtLeastActor => this == GroupRole.owner || this == GroupRole.actor;

  bool get isOwner => this == GroupRole.owner;

  /// 统一解码服务端 `roleType`（`1/2/3`、`OWNER/ACTOR/VISITOR`）及 `FortuneGroupService`
  /// 仅填充 `roleTypeDesc`（`管理员/协作者/访客` 或英文描述）而未回填 `roleType` 的序列化形态。
  static GroupRole? tryParseWire(Object? raw) {
    if (raw == null) {
      return null;
    }
    if (raw is GroupRole) {
      return raw;
    }
    final String text = raw.toString().trim().toUpperCase();
    return switch (text) {
      '1' || 'OWNER' || 'ADMIN' || '管理员' || '拥有者' => GroupRole.owner,
      '2' || 'ACTOR' || 'MEMBER' || '协作者' || '操作者' || '成员' => GroupRole.actor,
      '3' || 'VISITOR' || 'VIEWER' || 'GUEST' || '访客' || '只读' || '只读访客' =>
        GroupRole.visitor,
      _ => null,
    };
  }
}

/// 与服务端 `RoleTypeEnum` / `GroupRoleType` 术语对齐的类型别名。
typedef GroupRoleType = GroupRole;

/// 分组级权限矩阵（严格按目标分组角色判定，与系统级超管 `*:*:*` 权限 100% 正交解耦，零跨组特权）。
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

  /// `@fortune.groupVisitorPermission`：`owner / actor / visitor` 均为 `true`（未加入该组为 `false`）。
  bool get groupVisitorPermission => canReadAndExport;

  /// `@fortune.groupActorPermission`：仅 `owner / actor` 为 `true`，`visitor` 为 `false`。
  bool get groupActorPermission => canManageGroupAccountsAndDictionaries;

  /// `@fortune.groupOwnerPermission`：**唯独 `owner(1)` 为 `true`**，`actor(2)` 与 `visitor(3)` 即便持系统 `*:*:*` 也严格为 `false`。
  bool get groupOwnerPermission =>
      canRenameOrToggleGroup && canInviteOrRemoveMember && canDeleteGroup;

  bool get canReadGroupAndMembers => canReadAndExport;

  bool get canSetPersonalDefaultGroup => canSetDefaultGroup;

  bool get canCreateOrModifyBooks => canManageGroupAccountsAndDictionaries;

  bool get canModifyOrToggleOrDeleteGroup =>
      canRenameOrToggleGroup && canDeleteGroup;

  bool get canInviteOrRemoveGroupMember => canInviteOrRemoveMember;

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

  bool get bookVisitorPermission => canReadBook;

  bool get bookActorPermission => canWriteBillsAndOrders;

  /// `@fortune.bookOwnerPermission`（设默认账本、启停账本、回收站彻底删除账本）：仅分组 `OWNER(1)` 为 `true`。
  bool get bookOwnerPermission =>
      canSetDefaultBook && canToggleBookEnable && canHardDeleteBook;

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

/// 对齐《卷 C-01 §6.2 UML 图 6》的 `BookCapabilities` 值对象（继承所属分组 `GroupRole`）。
@immutable
class BookCapabilities extends Equatable {
  const BookCapabilities({
    required this.role,
    required this.canReadBook,
    required this.canWriteBillsAndOrders,
    required this.canAdjustAccountBalance,
    required this.canManageDictionariesAndRecycleBin,
    required this.canManageRecurringAndImports,
    required this.canCreateOrEditBook,
    required this.canMoveOrRestoreBookRecycle,
    required this.canSetDefaultBook,
    required this.canToggleBookEnable,
    required this.canHardDeleteBook,
  });

  factory BookCapabilities.fromRole(GroupRole? role) {
    final BookPermission perm = BookPermission.fromGroupRole(role);
    return BookCapabilities(
      role: role,
      canReadBook: perm.canReadBook,
      canWriteBillsAndOrders: perm.canWriteBillsAndOrders,
      canAdjustAccountBalance: perm.canAdjustAccountBalance,
      canManageDictionariesAndRecycleBin: perm.canWriteBillsAndOrders,
      canManageRecurringAndImports: perm.canWriteBillsAndOrders,
      canCreateOrEditBook: perm.canCreateOrEditBook,
      canMoveOrRestoreBookRecycle: perm.canMoveOrRestoreBookRecycle,
      canSetDefaultBook: perm.canSetDefaultBook,
      canToggleBookEnable: perm.canToggleBookEnable,
      canHardDeleteBook: perm.canHardDeleteBook,
    );
  }

  static const BookCapabilities unauthenticated = BookCapabilities(
    role: null,
    canReadBook: false,
    canWriteBillsAndOrders: false,
    canAdjustAccountBalance: false,
    canManageDictionariesAndRecycleBin: false,
    canManageRecurringAndImports: false,
    canCreateOrEditBook: false,
    canMoveOrRestoreBookRecycle: false,
    canSetDefaultBook: false,
    canToggleBookEnable: false,
    canHardDeleteBook: false,
  );

  final GroupRole? role;
  final bool canReadBook;
  final bool canWriteBillsAndOrders;
  final bool canAdjustAccountBalance;
  final bool canManageDictionariesAndRecycleBin;
  final bool canManageRecurringAndImports;
  final bool canCreateOrEditBook;
  final bool canMoveOrRestoreBookRecycle;
  final bool canSetDefaultBook;
  final bool canToggleBookEnable;
  final bool canHardDeleteBook;

  /// `@fortune.bookVisitorPermission`：`owner / actor / visitor` 均为 `true`。
  bool get bookVisitorPermission => canReadBook;

  /// `@fortune.bookActorPermission`（记账、单据、余额校准、四类字典 CRUD 与回收站、周期、导入）：仅 `owner / actor` 为 `true`，`visitor` 严格只读。
  bool get bookActorPermission => canWriteBillsAndOrders;

  /// `@fortune.bookOwnerPermission`（设默认账本、启停账本、回收站彻底删除账本）：仅分组 `OWNER(1)` 为 `true`。
  bool get bookOwnerPermission =>
      canSetDefaultBook && canToggleBookEnable && canHardDeleteBook;

  @override
  List<Object?> get props => <Object?>[
        role,
        canReadBook,
        canWriteBillsAndOrders,
        canAdjustAccountBalance,
        canManageDictionariesAndRecycleBin,
        canManageRecurringAndImports,
        canCreateOrEditBook,
        canMoveOrRestoreBookRecycle,
        canSetDefaultBook,
        canToggleBookEnable,
        canHardDeleteBook,
      ];
}

/// 系统级运维与账号能力矩阵（对齐《卷 C-01 §2.3 & 图 6》与服务端 `UserModel.java` / `MenuPermissionService.java`）。
///
/// 【工程约束 / 防误报】
/// 1. 内置超管严格按 `userId == 1 || username.toLowerCase() == 'admin' || roleKey.toLowerCase() == 'admin'` 判定并前置禁用自助注销；
///    拥有 `*:*:*` 的自定义非内置超管角色（如 `userId == 99, roleKey == 'custom_ops'`）`isBuiltInSuperAdmin == false`；
/// 2. 登录日志（`monitor:logininfor:list`）与操作日志（`monitor:operlog:list`）为两个互相独立的权限点，严禁合并为单一布尔开关！
@immutable
class SystemCapabilities extends Equatable {
  const SystemCapabilities({
    required this.userId,
    required this.roleKey,
    required this.permissions,
    this.username = '',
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
  final String username;
  final String roleKey;
  final Set<String> permissions;

  bool get isAuthenticated => userId != null;

  bool get isBuiltInSuperAdmin =>
      userId == 1 ||
      username.trim().toLowerCase() == 'admin' ||
      roleKey.trim().toLowerCase() == 'admin';

  bool get hasWildcardPermission => permissions.contains(wildcardPermission);

  /// 手动刷新全局汇率（`POST /fortune/currency/refresh`）要求 `*:*:*` 通配权限。
  bool get canRefreshCurrencyRates => hasWildcardPermission;

  /// 登录日志页签（`SysLogsRest.java:47`）独立鉴权。
  bool get canReadLoginLogs =>
      hasWildcardPermission || permissions.contains(loginLogPermission);

  /// 操作日志页签（`SysLogsRest.java:73`）独立鉴权。
  bool get canReadOperLogs =>
      hasWildcardPermission || permissions.contains(operLogPermission);

  bool get canReadOperationLogs => canReadOperLogs;

  /// 只要具备任一日志权限点即可从设置页看见审计日志入口，但未获授权的另一标签页仍独立锁定。
  bool get hasAnyAuditLogAccess => canReadLoginLogs || canReadOperLogs;

  /// 仅允许已登录且非内置超管的用户发起 RSA 验密自助注销。
  bool get canSelfDeleteAccount => isAuthenticated && !isBuiltInSuperAdmin;

  @override
  List<Object?> get props => <Object?>[userId, username, roleKey, permissions];
}

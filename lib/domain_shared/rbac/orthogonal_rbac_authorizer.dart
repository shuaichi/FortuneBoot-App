import 'package:equatable/equatable.dart';
import 'package:fortuneboot/domain_shared/auth/auth_models.dart';
import 'package:fortuneboot/domain_shared/rbac/rbac_capabilities.dart';
import 'package:meta/meta.dart';

/// 四级正交 RBAC 权限裁决器（严格对齐服务端 `MenuPermissionService.java`、`FortunePermissionService.java` 与《卷 B-02 §2.1》）。
///
/// 【工程约束 / 防误报】
/// - **系统权限维（仅依据 `CurrentLoginUserDto`）**：裁决内置超管、通配符 `*:*:*`、汇率全局刷新与登录/操作双独立日志权限点；
/// - **分组与账本角色维（仅依据目标分组 `GroupRoleType`：`owner=1 / actor=2 / visitor=3`）**：
///   `FortunePermissionService.java` 的 `@fortune.groupOwnerPermission`、`@fortune.groupActorPermission`、
///   `@fortune.groupVisitorPermission` 与 `@fortune.bookActorPermission` 仅查询 `fortune_user_group_relation.role_type`，
///   **绝不认可系统 `*:*:*` 或 `isBuiltInSuperAdmin` 跨组越权**！
@immutable
class OrthogonalRbacAuthorizer extends Equatable {
  const OrthogonalRbacAuthorizer({
    required this.currentUser,
    required this.activeGroupRole,
  });

  factory OrthogonalRbacAuthorizer.fromRawContext({
    required int? userId,
    String username = '',
    String roleKey = '',
    Set<String> permissions = const <String>{},
    GroupRole? activeGroupRole,
  }) {
    if (userId == null) {
      return unauthenticated;
    }
    return OrthogonalRbacAuthorizer(
      currentUser: CurrentLoginUserDto(
        userInfo: UserDto(userId: userId, username: username),
        roleKey: roleKey,
        permissions: permissions,
      ),
      activeGroupRole: activeGroupRole,
    );
  }

  static const OrthogonalRbacAuthorizer unauthenticated =
      OrthogonalRbacAuthorizer(
    currentUser: null,
    activeGroupRole: null,
  );

  final CurrentLoginUserDto? currentUser;
  final GroupRole? activeGroupRole;

  bool get isAuthenticated => currentUser != null;

  // ── 1. 系统权限维（仅依据 CurrentLoginUserDto，与分组 OWNER/ACTOR/VISITOR 无关） ──

  SystemCapabilities get systemCapabilities =>
      currentUser?.toSystemCapabilities() ?? SystemCapabilities.unauthenticated;

  bool get isBuiltInSuperAdmin => currentUser?.isBuiltInSuperAdmin ?? false;

  bool get hasWildcardSystemPermission =>
      currentUser?.hasWildcardPermission ?? false;

  bool get canRefreshGlobalCurrencyRates =>
      currentUser?.canRefreshGlobalCurrencyRates ?? false;

  bool get canReadLoginLogs => currentUser?.canReadLoginLogs ?? false;

  bool get canReadOperationLogs => currentUser?.canReadOperationLogs ?? false;

  bool get canSelfDeleteAccount => isAuthenticated && !isBuiltInSuperAdmin;

  // ── 2. 分组与账本角色维（严格按分组 GroupRoleType 裁决，严禁 *:*:* 跨组越权） ──

  /// 任意已认证登录用户均可新建属于自己的财务分组（新建后自动成为该新组 `OWNER`）。
  bool get canCreateOwnGroup => isAuthenticated;

  GroupCapabilities get groupCapabilities =>
      isAuthenticated
          ? GroupCapabilities.fromRole(activeGroupRole)
          : GroupCapabilities.unauthenticated;

  BookCapabilities get bookCapabilities =>
      isAuthenticated
          ? BookCapabilities.fromRole(activeGroupRole)
          : BookCapabilities.unauthenticated;

  GroupCapabilities capabilitiesForGroup(GroupRole? roleInTargetGroup) =>
      isAuthenticated
          ? GroupCapabilities.fromRole(roleInTargetGroup)
          : GroupCapabilities.unauthenticated;

  BookCapabilities capabilitiesForBook(GroupRole? roleInBookGroup) =>
      isAuthenticated
          ? BookCapabilities.fromRole(roleInBookGroup)
          : BookCapabilities.unauthenticated;

  // ── 3. 业务方法前置零发包硬拦截守卫 ──

  void requireCanRefreshGlobalCurrencyRates() {
    if (!canRefreshGlobalCurrencyRates) {
      throw RbacPermissionDeniedException(
        requiredPermission: SystemCapabilities.wildcardPermission,
        currentGroupRole: activeGroupRole,
        currentSystemRoleKey: currentUser?.roleKey,
        message: '手动刷新全局汇率需要系统管理员 (*:*:*) 权限，分组管理员无法越权执行',
      );
    }
  }

  void requireCanReadLoginLogs() {
    if (!canReadLoginLogs) {
      throw RbacPermissionDeniedException(
        requiredPermission: SystemCapabilities.loginLogPermission,
        currentGroupRole: activeGroupRole,
        currentSystemRoleKey: currentUser?.roleKey,
        message: '当前账号缺少登录审计日志查询权限 (monitor:logininfor:list)',
      );
    }
  }

  void requireCanReadOperationLogs() {
    if (!canReadOperationLogs) {
      throw RbacPermissionDeniedException(
        requiredPermission: SystemCapabilities.operLogPermission,
        currentGroupRole: activeGroupRole,
        currentSystemRoleKey: currentUser?.roleKey,
        message: '当前账号缺少操作审计日志查询权限 (monitor:operlog:list)',
      );
    }
  }

  void requireGroupOwner({GroupRole? targetGroupRole}) {
    final GroupRole? effectiveRole = targetGroupRole ?? activeGroupRole;
    final GroupCapabilities caps = capabilitiesForGroup(effectiveRole);
    if (!caps.groupOwnerPermission) {
      throw RbacPermissionDeniedException(
        requiredPermission: 'fortune:group:owner(1)',
        currentGroupRole: effectiveRole,
        currentSystemRoleKey: currentUser?.roleKey,
        message: '该分组治理操作仅限本组管理员 (OWNER=1) 执行，系统 *:*:* 权限不可跨组越权',
      );
    }
  }

  void requireGroupActor({GroupRole? targetGroupRole}) {
    final GroupRole? effectiveRole = targetGroupRole ?? activeGroupRole;
    final GroupCapabilities caps = capabilitiesForGroup(effectiveRole);
    if (!caps.groupActorPermission) {
      throw RbacPermissionDeniedException(
        requiredPermission: 'fortune:group:actor(1|2)',
        currentGroupRole: effectiveRole,
        currentSystemRoleKey: currentUser?.roleKey,
        message: '当前分组访客 (VISITOR=3) 或非本组成员无权执行分组写操作',
      );
    }
  }

  void requireGroupVisitor({GroupRole? targetGroupRole}) {
    final GroupRole? effectiveRole = targetGroupRole ?? activeGroupRole;
    final GroupCapabilities caps = capabilitiesForGroup(effectiveRole);
    if (!caps.groupVisitorPermission) {
      throw RbacPermissionDeniedException(
        requiredPermission: 'fortune:group:visitor(1|2|3)',
        currentGroupRole: effectiveRole,
        currentSystemRoleKey: currentUser?.roleKey,
        message: '未加入该财务分组，禁止跨组读取分组数据',
      );
    }
  }

  void requireBookVisitor({GroupRole? targetGroupRole}) {
    final GroupRole? effectiveRole = targetGroupRole ?? activeGroupRole;
    final BookCapabilities caps = capabilitiesForBook(effectiveRole);
    if (!caps.bookVisitorPermission) {
      throw RbacPermissionDeniedException(
        requiredPermission: 'fortune:book:visitor(1|2|3)',
        currentGroupRole: effectiveRole,
        currentSystemRoleKey: currentUser?.roleKey,
        message: '未加入所属财务分组，禁止读取该账本字典、流水或统计数据',
      );
    }
  }

  void requireBookActor({GroupRole? targetGroupRole}) {
    final GroupRole? effectiveRole = targetGroupRole ?? activeGroupRole;
    final BookCapabilities caps = capabilitiesForBook(effectiveRole);
    if (!caps.bookActorPermission) {
      throw RbacPermissionDeniedException(
        requiredPermission: 'fortune:book:actor(1|2)',
        currentGroupRole: effectiveRole,
        currentSystemRoleKey: currentUser?.roleKey,
        message: '访客角色 (VISITOR=3) 严格只读，禁止执行记账、字典或余额校准写操作',
      );
    }
  }

  void requireBookOwner({GroupRole? targetGroupRole}) {
    final GroupRole? effectiveRole = targetGroupRole ?? activeGroupRole;
    final BookCapabilities caps = capabilitiesForBook(effectiveRole);
    if (!caps.bookOwnerPermission) {
      throw RbacPermissionDeniedException(
        requiredPermission: 'fortune:book:owner(1)',
        currentGroupRole: effectiveRole,
        currentSystemRoleKey: currentUser?.roleKey,
        message: '设为默认账本、启停账本及彻底删除账本仅限本组管理员 (OWNER=1) 执行',
      );
    }
  }

  @override
  List<Object?> get props => <Object?>[currentUser, activeGroupRole];
}

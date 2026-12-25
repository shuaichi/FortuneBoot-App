import 'package:bloc/bloc.dart';
import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/contracts/request_scope_snapshot.dart';
import 'package:fortuneboot/core/contracts/session_scope_reader.dart';
import 'package:fortuneboot/domain_shared/auth/auth_models.dart';
import 'package:fortuneboot/domain_shared/auth/user_profile_lifecycle_contracts.dart';
import 'package:fortuneboot/domain_shared/rbac/orthogonal_rbac_authorizer.dart';
import 'package:fortuneboot/domain_shared/rbac/rbac_capabilities.dart';
import 'package:meta/meta.dart';

/// 活跃会话与账本作用域不可变聚合状态（对齐《卷 C-01 §4.2 & 图 4/图 5/图 6》）。
@immutable
class ActiveScopeState extends Equatable {
  const ActiveScopeState({
    required this.snapshot,
    required this.groupRole,
    required this.roleKey,
    required this.permissions,
    this.username = '',
    this.currentUser,
    this.lastSessionExpiredReason,
  });

  static const ActiveScopeState initial = ActiveScopeState(
    snapshot: RequestScopeSnapshot.unauthenticated,
    groupRole: null,
    roleKey: '',
    permissions: <String>{},
  );

  final RequestScopeSnapshot snapshot;
  final GroupRole? groupRole;
  final String roleKey;
  final Set<String> permissions;
  final String username;
  final CurrentLoginUserDto? currentUser;
  final String? lastSessionExpiredReason;

  OrthogonalRbacAuthorizer get authorizer {
    if (currentUser != null) {
      return OrthogonalRbacAuthorizer(
        currentUser: currentUser,
        activeGroupRole: groupRole,
      );
    }
    return OrthogonalRbacAuthorizer.fromRawContext(
      userId: snapshot.userId,
      username: username,
      roleKey: roleKey,
      permissions: permissions,
      activeGroupRole: groupRole,
    );
  }

  GroupCapabilities get groupCapabilities => authorizer.groupCapabilities;

  BookCapabilities get bookCapabilities => authorizer.bookCapabilities;

  BookPermission get bookPermission => BookPermission.fromGroupRole(groupRole);

  SystemCapabilities get systemCapabilities => authorizer.systemCapabilities;

  ActiveScopeState copyWith({
    RequestScopeSnapshot? snapshot,
    GroupRole? groupRole,
    bool clearGroupRole = false,
    String? roleKey,
    Set<String>? permissions,
    String? username,
    CurrentLoginUserDto? currentUser,
    bool clearCurrentUser = false,
    String? lastSessionExpiredReason,
    bool clearExpiredReason = false,
  }) {
    return ActiveScopeState(
      snapshot: snapshot ?? this.snapshot,
      groupRole: clearGroupRole ? null : (groupRole ?? this.groupRole),
      roleKey: roleKey ?? this.roleKey,
      permissions: permissions ?? this.permissions,
      username: username ?? this.username,
      currentUser: clearCurrentUser ? null : (currentUser ?? this.currentUser),
      lastSessionExpiredReason: clearExpiredReason
          ? null
          : (lastSessionExpiredReason ?? this.lastSessionExpiredReason),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        snapshot,
        groupRole,
        roleKey,
        permissions,
        username,
        currentUser,
        lastSessionExpiredReason,
      ];
}

/// 全局活跃会话与账本作用域状态机（实现 L4B `SessionScopeReader` 窄接口）。
///
/// 【工程约束 / 防误报】
/// - `sessionEpoch` 在登录、登出、换号、改密重登或换证重钉扎时单调自增，防止跨会话旧响应回写；
/// - `scopeRevision` 在切换分组或切换账本时单调自增并立即取消上一账本在途 `CancelToken`，根绝切账本分页串数。
class ActiveScopeCubit extends Cubit<ActiveScopeState>
    implements SessionScopeReader {
  ActiveScopeCubit({ActiveScopeState? initialState})
      : _activeScopeCancelToken = CancelToken(),
        super(initialState ?? ActiveScopeState.initial);

  CancelToken _activeScopeCancelToken;
  String? _lastRotatedJwtPreview;

  CancelToken get activeScopeCancelToken => _activeScopeCancelToken;

  /// 最近一次单飞滑动换票回调记录（仅供上层诊断或测试核对，不替代 `SecureVaultPort` 硬件存储）。
  String? get lastRotatedJwtPreview => _lastRotatedJwtPreview;

  OrthogonalRbacAuthorizer get authorizer => state.authorizer;

  @override
  RequestScopeSnapshot get currentScopeSnapshot => state.snapshot;

  @override
  Stream<RequestScopeSnapshot> get scopeSnapshots =>
      stream.map((ActiveScopeState s) => s.snapshot).distinct();

  @override
  bool isCurrentSessionEpoch(int expectedEpoch) =>
      state.snapshot.sessionEpoch == expectedEpoch;

  @override
  bool isCurrentScopeGeneration({
    required int expectedEpoch,
    required int expectedRevision,
  }) {
    return state.snapshot.matchesGeneration(
      expectedEpoch: expectedEpoch,
      expectedRevision: expectedRevision,
    );
  }

  /// 登录或解锁核验成功后建立全新会话代次（`sessionEpoch + 1`、`scopeRevision + 1`）。
  void establishAuthenticatedSession({
    required String serverId,
    required int userId,
    String username = '',
    CurrentLoginUserDto? currentUser,
    String apiPrefix = '',
    String serverTimezone = kDefaultServerTimezone,
    String roleKey = '',
    Set<String> permissions = const <String>{},
    int? groupId,
    GroupRole? groupRole,
    int? bookId,
    String baseCurrency = 'CNY',
  }) {
    _rotateCancelToken('session_established');
    final int nextEpoch = state.snapshot.sessionEpoch + 1;
    final int nextRevision = state.snapshot.scopeRevision + 1;
    final CurrentLoginUserDto resolvedUser = currentUser ??
        CurrentLoginUserDto(
          userInfo: UserDto(userId: userId, username: username),
          roleKey: roleKey,
          permissions: permissions,
        );
    emit(
      ActiveScopeState(
        snapshot: RequestScopeSnapshot(
          serverId: serverId,
          apiPrefix: apiPrefix,
          serverTimezone: serverTimezone,
          userId: resolvedUser.userInfo.userId,
          sessionEpoch: nextEpoch,
          scopeRevision: nextRevision,
          groupId: groupId,
          bookId: bookId,
          baseCurrency: baseCurrency,
        ),
        groupRole: groupRole,
        roleKey: resolvedUser.roleKey,
        permissions: resolvedUser.permissions,
        username: resolvedUser.userInfo.username,
        currentUser: resolvedUser,
      ),
    );
  }

  /// 同步刷新当前会话的 `CurrentLoginUserDto`（如 `/getLoginUserInfo` 核验后水合完整权限点），保持 `sessionEpoch` 不变。
  void updateAuthenticatedUserProfile(CurrentLoginUserDto currentUser) {
    if (!state.snapshot.hasAuthenticatedSession) {
      return;
    }
    emit(
      state.copyWith(
        snapshot: state.snapshot.copyWith(userId: currentUser.userInfo.userId),
        roleKey: currentUser.roleKey,
        permissions: currentUser.permissions,
        username: currentUser.userInfo.username,
        currentUser: currentUser,
      ),
    );
  }

  /// View 1.4 `GET/PUT /system/user/profile` 成功后原位合并最新资料快照（完整保留既有 `roleKey` 与 `permissions`）。
  void syncUserProfileDetail(UserProfileDetailDto detail) {
    if (!state.snapshot.hasAuthenticatedSession) {
      return;
    }
    final UserDto? prevUser = state.currentUser?.userInfo;
    final UserDto nextUser = UserDto(
      userId: detail.userId > 0
          ? detail.userId
          : (prevUser?.userId ?? state.snapshot.userId ?? 0),
      roleId: detail.roleId ?? prevUser?.roleId,
      roleName: detail.roleName.isNotEmpty
          ? detail.roleName
          : (prevUser?.roleName ?? ''),
      username: detail.username.isNotEmpty
          ? detail.username
          : (prevUser?.username ?? state.username),
      nickname: detail.nickname,
      userType: prevUser?.userType ?? 0,
      email: detail.email,
      phoneNumber: detail.phoneNumber,
      sex: detail.sex,
      avatar: detail.avatar.isNotEmpty
          ? detail.avatar
          : (prevUser?.avatar ?? ''),
      status: prevUser?.status ?? 1,
      loginIp: detail.loginIp.isNotEmpty
          ? detail.loginIp
          : (prevUser?.loginIp ?? ''),
      remark: detail.remark.isNotEmpty
          ? detail.remark
          : (prevUser?.remark ?? ''),
    );
    updateAuthenticatedUserProfile(
      CurrentLoginUserDto(
        userInfo: nextUser,
        roleKey: state.roleKey,
        permissions: state.permissions,
      ),
    );
  }

  /// View 1.4 `POST /system/user/profile/avatar` 成功后即时更新当前活跃用户头像 URL。
  void syncUserAvatarUrl(String imgUrl) {
    if (!state.snapshot.hasAuthenticatedSession) {
      return;
    }
    final UserDto prevUser = state.currentUser?.userInfo ??
        UserDto(
          userId: state.snapshot.userId ?? 0,
          username: state.username,
        );
    final UserDto nextUser = UserDto(
      userId: prevUser.userId,
      roleId: prevUser.roleId,
      roleName: prevUser.roleName,
      username: prevUser.username,
      nickname: prevUser.nickname,
      userType: prevUser.userType,
      email: prevUser.email,
      phoneNumber: prevUser.phoneNumber,
      sex: prevUser.sex,
      avatar: imgUrl.trim(),
      status: prevUser.status,
      loginIp: prevUser.loginIp,
      remark: prevUser.remark,
    );
    updateAuthenticatedUserProfile(
      CurrentLoginUserDto(
        userInfo: nextUser,
        roleKey: state.roleKey,
        permissions: state.permissions,
      ),
    );
  }

  /// 切换当前活跃分组与账本：保持 `sessionEpoch` 不变，原子递增 `scopeRevision + 1` 并取消旧作用域在途请求。
  void switchActiveBookScope({
    required int groupId,
    required GroupRole groupRole,
    int? bookId,
    required String baseCurrency,
  }) {
    _rotateCancelToken('book_scope_switched');
    final int nextRevision = state.snapshot.scopeRevision + 1;
    emit(
      state.copyWith(
        snapshot: state.snapshot.copyWith(
          scopeRevision: nextRevision,
          groupId: groupId,
          bookId: bookId,
          clearBookId: bookId == null,
          baseCurrency: baseCurrency,
        ),
        groupRole: groupRole,
        clearExpiredReason: true,
      ),
    );
  }

  /// 主动登出、改密失效或换证重钉扎时立即递增 `sessionEpoch` 并清空活跃作用域。
  void invalidateSessionEpoch({String? reason}) {
    _rotateCancelToken(reason ?? 'session_invalidated');
    _lastRotatedJwtPreview = null;
    final int nextEpoch = state.snapshot.sessionEpoch + 1;
    final int nextRevision = state.snapshot.scopeRevision + 1;
    emit(
      ActiveScopeState(
        snapshot: RequestScopeSnapshot(
          serverId: state.snapshot.serverId,
          apiPrefix: state.snapshot.apiPrefix,
          serverTimezone: state.snapshot.serverTimezone,
          sessionEpoch: nextEpoch,
          scopeRevision: nextRevision,
        ),
        groupRole: null,
        roleKey: '',
        permissions: const <String>{},
        lastSessionExpiredReason: reason,
      ),
    );
  }

  @override
  Future<void> onSlidingTokenRotated({
    required String serverId,
    required int userId,
    required int observedSessionEpoch,
    required String newJwt,
  }) async {
    if (!isCurrentSessionEpoch(observedSessionEpoch)) {
      return;
    }
    if (state.snapshot.serverId != serverId ||
        state.snapshot.userId != userId) {
      return;
    }
    _lastRotatedJwtPreview =
        newJwt.isEmpty ? null : 'rotated_epoch_$observedSessionEpoch';
  }

  @override
  Future<void> onUnauthorizedSessionExpired({
    required int observedSessionEpoch,
    String? reason,
  }) async {
    // 三级 CAS 防护：若属于上一代旧会话的晚到 107 响应，绝不误杀当前新登录会话。
    if (!isCurrentSessionEpoch(observedSessionEpoch)) {
      return;
    }
    if (!state.snapshot.hasAuthenticatedSession) {
      return;
    }
    invalidateSessionEpoch(reason: reason ?? 'INVALID_TOKEN_107');
  }

  void _rotateCancelToken(String reason) {
    if (!_activeScopeCancelToken.isCancelled) {
      _activeScopeCancelToken.cancel(reason);
    }
    _activeScopeCancelToken = CancelToken();
  }

  @override
  Future<void> close() {
    if (!_activeScopeCancelToken.isCancelled) {
      _activeScopeCancelToken.cancel('cubit_closed');
    }
    return super.close();
  }
}

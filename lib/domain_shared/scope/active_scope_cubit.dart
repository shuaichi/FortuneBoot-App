import 'dart:async';
import 'dart:convert';

import 'package:bloc/bloc.dart';
import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/contracts/request_scope_snapshot.dart';
import 'package:fortuneboot/core/contracts/session_scope_reader.dart';
import 'package:fortuneboot/core/storage/legacy_storage_keys.dart';
import 'package:fortuneboot/core/storage/legacy_storage_migrator.dart';
import 'package:fortuneboot/domain_shared/auth/auth_models.dart';
import 'package:fortuneboot/domain_shared/auth/user_profile_lifecycle_contracts.dart';
import 'package:fortuneboot/domain_shared/rbac/orthogonal_rbac_authorizer.dart';
import 'package:fortuneboot/domain_shared/rbac/rbac_capabilities.dart';
import 'package:meta/meta.dart';

/// 按 `(serverId, userId)` 隔离持久化的活跃分组与账本上下文快照（`P0-4`）。
@immutable
class PersistedActiveScopeRecord extends Equatable {
  const PersistedActiveScopeRecord({
    required this.groupId,
    required this.groupRole,
    this.bookId,
    this.baseCurrency = 'CNY',
    this.groupName = '',
    this.bookName = '',
  });

  factory PersistedActiveScopeRecord.fromJson(Map<String, Object?> json) {
    final Object? rawGroupId = json['groupId'];
    final int groupId = switch (rawGroupId) {
      final int v => v,
      final num v => v.toInt(),
      final String s => int.tryParse(s.trim()) ?? 0,
      _ => 0,
    };
    final Object? rawBookId = json['bookId'];
    final int? bookId = switch (rawBookId) {
      final int v => v > 0 ? v : null,
      final num v => v.toInt() > 0 ? v.toInt() : null,
      final String s => (int.tryParse(s.trim()) ?? 0) > 0
          ? int.tryParse(s.trim())
          : null,
      _ => null,
    };
    final GroupRole groupRole =
        GroupRole.tryParseWire(json['groupRole']) ?? GroupRole.owner;
    final String currency =
        json['baseCurrency']?.toString().trim().toUpperCase() ?? '';
    return PersistedActiveScopeRecord(
      groupId: groupId,
      groupRole: groupRole,
      bookId: bookId,
      baseCurrency: currency.isEmpty ? 'CNY' : currency,
      groupName: json['groupName']?.toString().trim() ?? '',
      bookName: json['bookName']?.toString().trim() ?? '',
    );
  }

  static PersistedActiveScopeRecord? tryParseJsonString(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) {
      return null;
    }
    try {
      final Object? decoded = jsonDecode(rawJson);
      if (decoded is! Map) {
        return null;
      }
      final PersistedActiveScopeRecord rec =
          PersistedActiveScopeRecord.fromJson(
        decoded.map(
          (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
        ),
      );
      return rec.groupId > 0 ? rec : null;
    } on FormatException {
      return null;
    }
  }

  final int groupId;
  final GroupRole groupRole;
  final int? bookId;
  final String baseCurrency;
  final String groupName;
  final String bookName;

  String toJsonString() => jsonEncode(<String, Object?>{
        'groupId': groupId,
        'groupRole': groupRole.numericCode,
        'bookId': bookId,
        'baseCurrency': baseCurrency,
        'groupName': groupName,
        'bookName': bookName,
      });

  @override
  List<Object?> get props => <Object?>[
        groupId,
        groupRole,
        bookId,
        baseCurrency,
        groupName,
        bookName,
      ];
}

/// 活跃会话与账本作用域不可变聚合状态（对齐《卷 C-01 §4.2 & 图 4/图 5/图 6》）。
@immutable
class ActiveScopeState extends Equatable {
  const ActiveScopeState({
    required this.snapshot,
    required this.groupRole,
    required this.roleKey,
    required this.permissions,
    this.username = '',
    this.activeGroupName = '',
    this.activeBookName = '',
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
  final String activeGroupName;
  final String activeBookName;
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
    String? activeGroupName,
    String? activeBookName,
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
      activeGroupName: activeGroupName ?? this.activeGroupName,
      activeBookName: activeBookName ?? this.activeBookName,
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
        activeGroupName,
        activeBookName,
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
  ActiveScopeCubit({
    ActiveScopeState? initialState,
    LegacyPreferencesDriver? preferencesDriver,
    int Function()? sessionEpochSource,
  })  : _preferencesDriver = preferencesDriver,
        _sessionEpochSource = sessionEpochSource,
        _activeScopeCancelToken = CancelToken(),
        super(initialState ?? ActiveScopeState.initial);

  final LegacyPreferencesDriver? _preferencesDriver;
  final int Function()? _sessionEpochSource;
  CancelToken _activeScopeCancelToken;
  String? _lastRotatedJwtPreview;

  CancelToken get activeScopeCancelToken => _activeScopeCancelToken;

  /// 最近一次单飞滑动换票回调记录（仅供上层诊断或测试核对，不替代 `SecureVaultPort` 硬件存储）。
  String? get lastRotatedJwtPreview => _lastRotatedJwtPreview;

  OrthogonalRbacAuthorizer get authorizer => state.authorizer;

  static Future<PersistedActiveScopeRecord?> readPersistedScope(
    LegacyPreferencesDriver? prefs, {
    required String serverId,
    required int userId,
  }) async {
    if (prefs == null || serverId.trim().isEmpty || userId <= 0) {
      return null;
    }
    final String key = LegacyStorageKeys.activeBookScopeKey(
      serverId: serverId,
      userId: userId,
    );
    final String? raw = await prefs.readString(key);
    return PersistedActiveScopeRecord.tryParseJsonString(raw);
  }

  Future<PersistedActiveScopeRecord?> readPersistedScopeForAccount({
    required String serverId,
    required int userId,
  }) =>
      readPersistedScope(
        _preferencesDriver,
        serverId: serverId,
        userId: userId,
      );

  void _persistCurrentScopeIfEligible(ActiveScopeState target) {
    final LegacyPreferencesDriver? prefs = _preferencesDriver;
    final RequestScopeSnapshot snap = target.snapshot;
    final int? uid = snap.userId;
    final int? gid = snap.groupId;
    final GroupRole? role = target.groupRole;
    if (prefs == null ||
        !snap.hasAuthenticatedSession ||
        uid == null ||
        uid <= 0 ||
        gid == null ||
        gid <= 0 ||
        role == null) {
      return;
    }
    final PersistedActiveScopeRecord rec = PersistedActiveScopeRecord(
      groupId: gid,
      groupRole: role,
      bookId: snap.bookId,
      baseCurrency: snap.baseCurrency,
      groupName: target.activeGroupName,
      bookName: target.activeBookName,
    );
    final String key = LegacyStorageKeys.activeBookScopeKey(
      serverId: snap.serverId,
      userId: uid,
    );
    unawaited(prefs.writeString(key, rec.toJsonString()));
  }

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
    String activeGroupName = '',
    String activeBookName = '',
  }) {
    _rotateCancelToken('session_established');
    // 【工程约束 / 防误报】ActiveSessionVault 将 sessionEpoch 持久化于 Keychain（冷启动可能已达 30+），
    // 而 ActiveScopeCubit 为内存态（初始 0）。若不与 ActiveSessionVault 当前代次对齐，会导致：
    // 1. 冷启动后单飞滑动续期 liveScope.sessionEpoch == boundScope.sessionEpoch 恒为 false，换发的新 Token 无法回写多会话仓；
    // 2. 切换服务器遇到服务端 107 token异常 时 onUnauthorizedSessionExpired(observedSessionEpoch) CAS 失配被静默丢弃，卡死在僵尸总览页。
    final int vaultEpoch = _sessionEpochSource?.call() ?? 0;
    final int nextEpoch = vaultEpoch > state.snapshot.sessionEpoch
        ? vaultEpoch
        : (state.snapshot.sessionEpoch + 1);
    final int nextRevision = state.snapshot.scopeRevision + 1;
    final CurrentLoginUserDto resolvedUser = currentUser ??
        CurrentLoginUserDto(
          userInfo: UserDto(userId: userId, username: username),
          roleKey: roleKey,
          permissions: permissions,
        );
    final ActiveScopeState nextState = ActiveScopeState(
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
      activeGroupName: activeGroupName.trim(),
      activeBookName: activeBookName.trim(),
      currentUser: resolvedUser,
    );
    emit(nextState);
    _persistCurrentScopeIfEligible(nextState);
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

  /// 仅刷新当前活跃分组/账本的展示名称（不递增 `scopeRevision`、不中断在途请求），并落盘更新持久化快照。
  void syncActiveScopeDisplayNames({
    String? groupName,
    String? bookName,
  }) {
    if (!state.snapshot.hasAuthenticatedSession) {
      return;
    }
    final String nextGroupName =
        groupName != null ? groupName.trim() : state.activeGroupName;
    final String nextBookName =
        bookName != null ? bookName.trim() : state.activeBookName;
    if (nextGroupName == state.activeGroupName &&
        nextBookName == state.activeBookName) {
      return;
    }
    final ActiveScopeState nextState = state.copyWith(
      activeGroupName: nextGroupName,
      activeBookName: nextBookName,
    );
    emit(nextState);
    _persistCurrentScopeIfEligible(nextState);
  }

  /// 水合或对齐当前活跃分组与账本：
  /// - 若 `(groupId, bookId, baseCurrency, groupRole)` 与当前已生效作用域完全一致，仅无损刷新展示名称并落盘，
  ///   绝不旋转 `CancelToken` 或递增 `scopeRevision`（根绝冷启动/登录后同账本二次闪回骨架屏重拉）；
  /// - 若任一业务作用域维度发生变化，则委托 `switchActiveBookScope` 原子递增 `scopeRevision + 1` 并取消旧账本在途请求。
  bool syncHydratedBookScope({
    required int groupId,
    required GroupRole groupRole,
    int? bookId,
    required String baseCurrency,
    String? groupName,
    String? bookName,
  }) {
    if (!state.snapshot.hasAuthenticatedSession) {
      return false;
    }
    final RequestScopeSnapshot snap = state.snapshot;
    if (snap.groupId == groupId &&
        snap.bookId == bookId &&
        snap.baseCurrency == baseCurrency &&
        state.groupRole == groupRole) {
      syncActiveScopeDisplayNames(
        groupName: groupName,
        bookName: bookName,
      );
      return false;
    }
    switchActiveBookScope(
      groupId: groupId,
      groupRole: groupRole,
      bookId: bookId,
      baseCurrency: baseCurrency,
      groupName: groupName,
      bookName: bookName,
    );
    return true;
  }

  /// 切换当前活跃分组与账本：保持 `sessionEpoch` 不变，原子递增 `scopeRevision + 1` 并取消旧作用域在途请求。
  void switchActiveBookScope({
    required int groupId,
    required GroupRole groupRole,
    int? bookId,
    required String baseCurrency,
    String? groupName,
    String? bookName,
  }) {
    _rotateCancelToken('book_scope_switched');
    final int nextRevision = state.snapshot.scopeRevision + 1;
    final bool sameGroup = state.snapshot.groupId == groupId;
    final bool sameBook = state.snapshot.bookId == bookId;
    final String resolvedGroupName = groupName != null
        ? groupName.trim()
        : (sameGroup ? state.activeGroupName : '');
    final String resolvedBookName = bookName != null
        ? bookName.trim()
        : (sameBook ? state.activeBookName : '');
    final ActiveScopeState nextState = state.copyWith(
      snapshot: state.snapshot.copyWith(
        scopeRevision: nextRevision,
        groupId: groupId,
        bookId: bookId,
        clearBookId: bookId == null,
        baseCurrency: baseCurrency,
      ),
      groupRole: groupRole,
      activeGroupName: resolvedGroupName,
      activeBookName: resolvedBookName,
      clearExpiredReason: true,
    );
    emit(nextState);
    _persistCurrentScopeIfEligible(nextState);
  }

  /// 主动登出、改密失效或换证重钉扎时立即递增 `sessionEpoch` 并清空活跃作用域。
  void invalidateSessionEpoch({String? reason}) {
    _rotateCancelToken(reason ?? 'session_invalidated');
    _lastRotatedJwtPreview = null;
    final int vaultEpoch = _sessionEpochSource?.call() ?? 0;
    final int nextEpoch = vaultEpoch > state.snapshot.sessionEpoch
        ? vaultEpoch
        : (state.snapshot.sessionEpoch + 1);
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

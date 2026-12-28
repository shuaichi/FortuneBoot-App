import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/groups_books/data/groups_books_models_and_service.dart';
import 'package:meta/meta.dart';

/// 分组与账本治理页签枚举（持久化映射 `v3BooksLastTab` / `books_manage_last_tab`）。
enum GroupsBooksManageTab {
  /// View 2.1 财务分组治理。
  groups('groups'),

  /// View 2.2 分组成员协作与邀请。
  members('members'),

  /// View 2.3 正常账本列表（`recycleBin: false`）。
  books('books'),

  /// View 2.3 账本回收站列表（`recycleBin: true`）。
  booksRecycleBin('books_recycle');

  const GroupsBooksManageTab(this.storageCode);

  final String storageCode;

  static GroupsBooksManageTab fromStorageCode(String? raw) {
    return switch (raw?.trim()) {
      'groups' => GroupsBooksManageTab.groups,
      'members' => GroupsBooksManageTab.members,
      'books_recycle' || 'recycle' => GroupsBooksManageTab.booksRecycleBin,
      _ => GroupsBooksManageTab.books,
    };
  }
}

@immutable
class GroupsBooksGovernanceState extends Equatable {
  const GroupsBooksGovernanceState({
    this.activeTab = GroupsBooksManageTab.books,
    this.isLoading = false,
    this.isMutating = false,
    this.groups = const <FortuneGroupDetailVo>[],
    this.personalDefaultGroupId,
    this.selectedGroupId,
    this.members = const <FortuneGroupMemberVo>[],
    this.roleTypeOptions = GroupRoleOptionDto.defaultThreeRoles,
    this.activeBooks = const <FortuneBookDetailVo>[],
    this.recycledBooks = const <FortuneBookDetailVo>[],
    this.enabledBooksInGroup = const <FortuneBookDetailVo>[],
    this.booksByGroupId = const <int, List<FortuneBookDetailVo>>{},
    this.loadingGroupBookIds = const <int>{},
    this.switchingGroupId,
    this.isSwitcherLoadingGroups = false,
    this.switcherErrorMessage,
    this.enabledAccountsInGroup = const <EnabledAccountOptionDto>[],
    this.currencyTemplates = const <SelectOptionDto>[],
    this.bookTemplates = const <SelectOptionDto>[],
    this.editingBook,
    this.crossMemberDefaultGroupWarning,
    this.statusNotice,
    this.errorMessage,
  });

  final GroupsBooksManageTab activeTab;
  final bool isLoading;
  final bool isMutating;
  final List<FortuneGroupDetailVo> groups;
  final int? personalDefaultGroupId;
  final int? selectedGroupId;
  final List<FortuneGroupMemberVo> members;
  final List<GroupRoleOptionDto> roleTypeOptions;
  final List<FortuneBookDetailVo> activeBooks;
  final List<FortuneBookDetailVo> recycledBooks;
  final List<FortuneBookDetailVo> enabledBooksInGroup;

  /// 按 `groupId` 缓存的各分组账本列表（供顶栏「分组·账本」快切面板跨分组展开与一键点选具体账本）。
  final Map<int, List<FortuneBookDetailVo>> booksByGroupId;
  final Set<int> loadingGroupBookIds;
  final int? switchingGroupId;
  final bool isSwitcherLoadingGroups;
  final String? switcherErrorMessage;

  final List<EnabledAccountOptionDto> enabledAccountsInGroup;
  final List<SelectOptionDto> currencyTemplates;
  final List<SelectOptionDto> bookTemplates;

  /// 当前正在页内编辑四向默认账户的账本快照（`PUT /fortune/book/base/modify`）。
  final FortuneBookDetailVo? editingBook;

  /// 服务端返回 `21006 GROUP_CANNOT_DISABLE_DEFAULT_GROUP` 时的跨成员默认组占用告警横幅。
  final String? crossMemberDefaultGroupWarning;
  final String? statusNotice;
  final String? errorMessage;

  FortuneGroupDetailVo? get selectedGroup {
    final int? gid = selectedGroupId;
    if (gid == null) {
      return groups.isNotEmpty ? groups.first : null;
    }
    for (final FortuneGroupDetailVo g in groups) {
      if (g.groupId == gid) {
        return g;
      }
    }
    return groups.isNotEmpty ? groups.first : null;
  }

  /// 当前用户在目标选中分组内的真实角色（按目标组独立裁决 RBAC，绝不混用全局 `*:*:*`）。
  GroupRole? get selectedGroupRole => selectedGroup?.roleType;

  GroupsBooksGovernanceState copyWith({
    GroupsBooksManageTab? activeTab,
    bool? isLoading,
    bool? isMutating,
    List<FortuneGroupDetailVo>? groups,
    int? personalDefaultGroupId,
    bool clearPersonalDefaultGroupId = false,
    int? selectedGroupId,
    bool clearSelectedGroupId = false,
    List<FortuneGroupMemberVo>? members,
    List<GroupRoleOptionDto>? roleTypeOptions,
    List<FortuneBookDetailVo>? activeBooks,
    List<FortuneBookDetailVo>? recycledBooks,
    List<FortuneBookDetailVo>? enabledBooksInGroup,
    Map<int, List<FortuneBookDetailVo>>? booksByGroupId,
    Set<int>? loadingGroupBookIds,
    int? switchingGroupId,
    bool clearSwitchingGroupId = false,
    bool? isSwitcherLoadingGroups,
    String? switcherErrorMessage,
    bool clearSwitcherErrorMessage = false,
    List<EnabledAccountOptionDto>? enabledAccountsInGroup,
    List<SelectOptionDto>? currencyTemplates,
    List<SelectOptionDto>? bookTemplates,
    FortuneBookDetailVo? editingBook,
    bool clearEditingBook = false,
    String? crossMemberDefaultGroupWarning,
    bool clearCrossMemberWarning = false,
    String? statusNotice,
    bool clearStatusNotice = false,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return GroupsBooksGovernanceState(
      activeTab: activeTab ?? this.activeTab,
      isLoading: isLoading ?? this.isLoading,
      isMutating: isMutating ?? this.isMutating,
      groups: groups ?? this.groups,
      personalDefaultGroupId: clearPersonalDefaultGroupId
          ? null
          : (personalDefaultGroupId ?? this.personalDefaultGroupId),
      selectedGroupId: clearSelectedGroupId
          ? null
          : (selectedGroupId ?? this.selectedGroupId),
      members: members ?? this.members,
      roleTypeOptions: roleTypeOptions ?? this.roleTypeOptions,
      activeBooks: activeBooks ?? this.activeBooks,
      recycledBooks: recycledBooks ?? this.recycledBooks,
      enabledBooksInGroup: enabledBooksInGroup ?? this.enabledBooksInGroup,
      booksByGroupId: booksByGroupId ?? this.booksByGroupId,
      loadingGroupBookIds: loadingGroupBookIds ?? this.loadingGroupBookIds,
      switchingGroupId: clearSwitchingGroupId
          ? null
          : (switchingGroupId ?? this.switchingGroupId),
      isSwitcherLoadingGroups:
          isSwitcherLoadingGroups ?? this.isSwitcherLoadingGroups,
      switcherErrorMessage: clearSwitcherErrorMessage
          ? null
          : (switcherErrorMessage ?? this.switcherErrorMessage),
      enabledAccountsInGroup:
          enabledAccountsInGroup ?? this.enabledAccountsInGroup,
      currencyTemplates: currencyTemplates ?? this.currencyTemplates,
      bookTemplates: bookTemplates ?? this.bookTemplates,
      editingBook: clearEditingBook ? null : (editingBook ?? this.editingBook),
      crossMemberDefaultGroupWarning: clearCrossMemberWarning
          ? null
          : (crossMemberDefaultGroupWarning ??
              this.crossMemberDefaultGroupWarning),
      statusNotice:
          clearStatusNotice ? null : (statusNotice ?? this.statusNotice),
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        activeTab,
        isLoading,
        isMutating,
        groups,
        personalDefaultGroupId,
        selectedGroupId,
        members,
        roleTypeOptions,
        activeBooks,
        recycledBooks,
        enabledBooksInGroup,
        booksByGroupId,
        loadingGroupBookIds,
        switchingGroupId,
        isSwitcherLoadingGroups,
        switcherErrorMessage,
        enabledAccountsInGroup,
        currencyTemplates,
        bookTemplates,
        editingBook,
        crossMemberDefaultGroupWarning,
        statusNotice,
        errorMessage,
      ];
}

/// 分组治理（Views 2.1~2.2）与账本治理（View 2.3）统一状态控制器。
class GroupsBooksCubit extends Cubit<GroupsBooksGovernanceState> {
  GroupsBooksCubit({
    required GroupsBooksApiService apiService,
    required ActiveScopeCubit activeScopeCubit,
    this.accountsLookupPort,
    this.preferencesDriver,
    this.modalHostCubit,
    this.autoHydrateOnSession = false,
  })  : _apiService = apiService,
        _activeScopeCubit = activeScopeCubit,
        super(const GroupsBooksGovernanceState()) {
    if (autoHydrateOnSession) {
      _lastHydratedSessionEpoch =
          _activeScopeCubit.currentScopeSnapshot.hasAuthenticatedSession
              ? _activeScopeCubit.currentScopeSnapshot.sessionEpoch
              : -1;
      _scopeSessionSub = _activeScopeCubit.stream.listen(_onScopeSessionChanged);
      if (_activeScopeCubit.currentScopeSnapshot.hasAuthenticatedSession) {
        unawaited(initialize());
      }
    }
  }

  final GroupsBooksApiService _apiService;
  final ActiveScopeCubit _activeScopeCubit;
  final GroupEnabledAccountsLookupPort? accountsLookupPort;
  final LegacyPreferencesDriver? preferencesDriver;
  final BusinessModalHostCubit? modalHostCubit;
  final bool autoHydrateOnSession;
  StreamSubscription<ActiveScopeState>? _scopeSessionSub;
  int _lastHydratedSessionEpoch = -1;
  int _lastBroadcastedSessionEpoch = -1;

  void _onScopeSessionChanged(ActiveScopeState nextScope) {
    if (!nextScope.snapshot.hasAuthenticatedSession) {
      _lastHydratedSessionEpoch = -1;
      _lastBroadcastedSessionEpoch = -1;
      if (!isClosed) {
        emit(const GroupsBooksGovernanceState());
      }
      return;
    }
    final int epoch = nextScope.snapshot.sessionEpoch;
    if (epoch != _lastHydratedSessionEpoch) {
      _lastHydratedSessionEpoch = epoch;
      unawaited(reloadAll());
    }
  }

  /// 系统返回键拦截：若当前正处于页内账本编辑态，先退出页内编辑回到账本列表。
  bool handleSystemBack() {
    if (state.editingBook != null) {
      cancelEditingBook();
      return true;
    }
    return false;
  }

  @override
  Future<void> close() async {
    await _scopeSessionSub?.cancel();
    await super.close();
  }

  OrthogonalRbacAuthorizer get authorizer => _activeScopeCubit.authorizer;

  GroupCapabilities get selectedGroupCapabilities =>
      authorizer.capabilitiesForGroup(state.selectedGroupRole);

  BookCapabilities get selectedBookCapabilities =>
      authorizer.capabilitiesForBook(state.selectedGroupRole);

  /// 初始化恢复 `books_manage_last_tab` 页签记忆并拉取分组、默认组与当前组账本列表。
  Future<void> initialize() async {
    String? savedTab;
    final LegacyPreferencesDriver? prefs = preferencesDriver;
    if (prefs != null) {
      savedTab = await prefs.readString(LegacyStorageKeys.v3BooksLastTab) ??
          await prefs.readString(LegacyStorageKeys.legacyBooksManageLastTab);
    }
    if (!isClosed && savedTab != null) {
      emit(
        state.copyWith(
          activeTab: GroupsBooksManageTab.fromStorageCode(savedTab),
        ),
      );
    }
    await reloadAll();
  }

  /// 切换页签并同步持久化至 `fortune.v3.books.last_tab` 与 `books_manage_last_tab`。
  Future<void> selectTab(GroupsBooksManageTab nextTab) async {
    emit(
      state.copyWith(
        activeTab: nextTab,
        clearErrorMessage: true,
        clearStatusNotice: true,
      ),
    );
    final LegacyPreferencesDriver? prefs = preferencesDriver;
    if (prefs != null) {
      await prefs.writeString(
        LegacyStorageKeys.v3BooksLastTab,
        nextTab.storageCode,
      );
      await prefs.writeString(
        LegacyStorageKeys.legacyBooksManageLastTab,
        nextTab.storageCode,
      );
    }
    final FortuneGroupDetailVo? group = state.selectedGroup;
    if (group == null) {
      return;
    }
    if (nextTab == GroupsBooksManageTab.members) {
      await loadMembersForGroup(group.groupId, groupRole: group.roleType);
    } else if (nextTab == GroupsBooksManageTab.books) {
      await loadBooksForGroup(
        group.groupId,
        groupRole: group.roleType,
        includeRecycleBin: false,
      );
    } else if (nextTab == GroupsBooksManageTab.booksRecycleBin) {
      await loadBooksForGroup(
        group.groupId,
        groupRole: group.roleType,
      );
    }
  }

  /// 全量加载分组分页、启用分组角色合并、个人默认分组 ID 与当前选中分组下的账本/成员数据。
  Future<void> reloadAll({int? preferSelectGroupId}) async {
    if (!authorizer.isAuthenticated) {
      return;
    }
    emit(
      state.copyWith(
        isLoading: true,
        clearErrorMessage: true,
      ),
    );

    try {
      final List<FortuneGroupDetailVo> enabledList =
          await _apiService.getEnabledGroups();
      final Map<int, FortuneGroupDetailVo> enabledById =
          <int, FortuneGroupDetailVo>{
        for (final FortuneGroupDetailVo g in enabledList) g.groupId: g,
      };

      List<FortuneGroupDetailVo> mergedGroups;
      try {
        final MasterDataPageDto<FortuneGroupDetailVo> page =
            await _apiService.getGroupPage();
        mergedGroups = page.rows.isEmpty
            ? enabledList
            : page.rows
                .map(
                  (FortuneGroupDetailVo row) =>
                      row.withFallbackRoleFrom(enabledById[row.groupId]),
                )
                .toList(growable: false);
      } on Object {
        mergedGroups = enabledList;
      }

      int? defaultGroupId;
      try {
        defaultGroupId = await _apiService.getDefaultGroupId();
      } on Object {
        defaultGroupId = null;
      }

      final int? scopeGroupId =
          _activeScopeCubit.currentScopeSnapshot.groupId;
      final int? targetGroupId = preferSelectGroupId ??
          scopeGroupId ??
          state.selectedGroupId ??
          defaultGroupId ??
          (mergedGroups.isNotEmpty ? mergedGroups.first.groupId : null);

      FortuneGroupDetailVo? activeGroup;
      if (targetGroupId != null) {
        for (final FortuneGroupDetailVo g in mergedGroups) {
          if (g.groupId == targetGroupId) {
            activeGroup = g;
            break;
          }
        }
      }
      activeGroup ??= mergedGroups.isNotEmpty ? mergedGroups.first : null;

      if (isClosed) {
        return;
      }

      emit(
        state.copyWith(
          isLoading: false,
          groups: mergedGroups,
          personalDefaultGroupId: defaultGroupId,
          clearPersonalDefaultGroupId: defaultGroupId == null,
          selectedGroupId: activeGroup?.groupId,
          clearSelectedGroupId: activeGroup == null,
        ),
      );

      if (activeGroup != null) {
        await _loadGroupScopedChildren(
          activeGroup,
          syncToActiveScope: true,
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: '加载分组与账本数据失败: $e',
          ),
        );
      }
    }
  }

  /// 【UI-P8 修复 2】打开顶栏「分组·账本」切换面板时自动拉取 `/fortune/group/getEnableList` 全量启用分组，
  /// 绝不仅依赖冷启动单组缓存，并确保当前活跃分组的启用账本已就绪。
  Future<void> ensureSwitcherGroupsLoaded() async {
    if (!authorizer.isAuthenticated || !_apiService.hasActiveClient) {
      return;
    }
    if (state.isSwitcherLoadingGroups) {
      return;
    }
    emit(
      state.copyWith(
        isSwitcherLoadingGroups: true,
        clearSwitcherErrorMessage: true,
      ),
    );
    try {
      final List<FortuneGroupDetailVo> enabledList =
          await _apiService.getEnabledGroups();
      final Map<int, FortuneGroupDetailVo> enabledById =
          <int, FortuneGroupDetailVo>{
        for (final FortuneGroupDetailVo g in enabledList) g.groupId: g,
      };

      // 合并治理页可能已加载的停用分组，同时确保服务端最新启用分组全量入列。
      final List<FortuneGroupDetailVo> merged = <FortuneGroupDetailVo>[];
      final Set<int> seenIds = <int>{};
      for (final FortuneGroupDetailVo existing in state.groups) {
        final FortuneGroupDetailVo? fresh = enabledById[existing.groupId];
        if (fresh != null) {
          merged.add(fresh.withFallbackRoleFrom(existing));
        } else {
          merged.add(existing);
        }
        seenIds.add(existing.groupId);
      }
      for (final FortuneGroupDetailVo g in enabledList) {
        if (seenIds.add(g.groupId)) {
          merged.add(g);
        }
      }

      final int? activeGid = _activeScopeCubit.currentScopeSnapshot.groupId ??
          state.selectedGroupId ??
          (merged.isNotEmpty ? merged.first.groupId : null);

      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          isSwitcherLoadingGroups: false,
          groups: merged,
          selectedGroupId: state.selectedGroupId ?? activeGid,
        ),
      );

      if (activeGid != null &&
          (state.booksByGroupId[activeGid]?.isEmpty ?? true)) {
        await preloadBooksForGroup(activeGid);
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isSwitcherLoadingGroups: false,
            switcherErrorMessage: '加载启用分组列表失败: $e',
          ),
        );
      }
    }
  }

  /// 按需预拉取任意分组的启用账本列表（`GET /fortune/book/base/{groupId}/getEnableList`），
  /// 支持在顶栏切换面板中展开非当前分组并直接点选该分组下任意具体账本。
  Future<List<FortuneBookDetailVo>> preloadBooksForGroup(
    int groupId, {
    bool forceRefresh = false,
  }) async {
    final List<FortuneBookDetailVo>? cached = state.booksByGroupId[groupId];
    if (!forceRefresh && cached != null && cached.isNotEmpty) {
      return cached;
    }
    if (!authorizer.isAuthenticated || !_apiService.hasActiveClient) {
      return cached ?? const <FortuneBookDetailVo>[];
    }

    FortuneGroupDetailVo? group;
    for (final FortuneGroupDetailVo g in state.groups) {
      if (g.groupId == groupId) {
        group = g;
        break;
      }
    }
    final GroupRole effectiveRole = await _resolveEffectiveGroupRole(group);

    if (!isClosed) {
      emit(
        state.copyWith(
          loadingGroupBookIds: <int>{...state.loadingGroupBookIds, groupId},
          clearSwitcherErrorMessage: true,
        ),
      );
    }

    try {
      final List<FortuneBookDetailVo> books = await _apiService.getEnabledBooks(
        groupId,
        authorizer: authorizer,
        targetGroupRole: effectiveRole,
      );
      if (!isClosed) {
        final Set<int> nextLoading = Set<int>.of(state.loadingGroupBookIds)
          ..remove(groupId);
        final Map<int, List<FortuneBookDetailVo>> nextMap =
            <int, List<FortuneBookDetailVo>>{
          ...state.booksByGroupId,
          groupId: books,
        };
        final bool isCurrentSelected = state.selectedGroupId == groupId;
        emit(
          state.copyWith(
            loadingGroupBookIds: nextLoading,
            booksByGroupId: nextMap,
            activeBooks: isCurrentSelected && state.activeBooks.isEmpty
                ? books
                : null,
            enabledBooksInGroup: isCurrentSelected ? books : null,
          ),
        );
      }
      return books;
    } on Object catch (e) {
      if (!isClosed) {
        final Set<int> nextLoading = Set<int>.of(state.loadingGroupBookIds)
          ..remove(groupId);
        emit(
          state.copyWith(
            loadingGroupBookIds: nextLoading,
            switcherErrorMessage: '加载分组账本列表失败: $e',
          ),
        );
      }
      return cached ?? const <FortuneBookDetailVo>[];
    }
  }

  /// 解析当前登录用户在目标分组内的有效角色：
  /// 1. 优先取 `group.roleType`（已兼容 `roleType` + `roleTypeDesc`）；
  /// 2. 若仍缺失且客户端在线，尝试从 `/fortune/group/{groupId}/getGroupUser` 匹配当前登录用户；
  /// 3. 兜底降级为最小权限 `GroupRole.visitor`（只读，绝不越权提权），同时杜绝点击切换分组静默假死。
  Future<GroupRole> _resolveEffectiveGroupRole(
    FortuneGroupDetailVo? group,
  ) async {
    if (group?.roleType != null) {
      return group!.roleType!;
    }
    final RequestScopeSnapshot snap = _activeScopeCubit.currentScopeSnapshot;
    if (group != null &&
        _apiService.hasActiveClient &&
        authorizer.isAuthenticated) {
      try {
        final List<FortuneGroupMemberVo> members =
            await _apiService.getGroupUsers(
          group.groupId,
          authorizer: authorizer,
          targetGroupRole: GroupRole.visitor,
        );
        for (final FortuneGroupMemberVo m in members) {
          if (m.roleType != null &&
              m.isCurrentLoginUser(
                currentUserId: snap.userId,
                currentUsername: _activeScopeCubit.state.username,
              )) {
            return m.roleType!;
          }
        }
      } on Object {
        // 忽略成员查询异常，走下方安全最小权限回退。
      }
    }
    if (group != null && snap.groupId == group.groupId) {
      return _activeScopeCubit.state.groupRole ?? GroupRole.visitor;
    }
    return GroupRole.visitor;
  }

  /// 切换当前活跃分组并同步至全局 `ActiveScopeCubit`（驱动 `scopeRevision++` 与全仓业务数据重刷）。
  Future<bool> selectAndActivateGroup(int groupId) async {
    FortuneGroupDetailVo? matched;
    for (final FortuneGroupDetailVo g in state.groups) {
      if (g.groupId == groupId) {
        matched = g;
        break;
      }
    }
    if (matched == null && _apiService.hasActiveClient) {
      await ensureSwitcherGroupsLoaded();
      for (final FortuneGroupDetailVo g in state.groups) {
        if (g.groupId == groupId) {
          matched = g;
          break;
        }
      }
    }
    if (matched == null) {
      return false;
    }
    emit(
      state.copyWith(
        selectedGroupId: groupId,
        switchingGroupId: groupId,
        clearEditingBook: true,
        clearCrossMemberWarning: true,
        clearErrorMessage: true,
        clearSwitcherErrorMessage: true,
      ),
    );
    final bool ok = await _loadGroupScopedChildren(
      matched,
      syncToActiveScope: true,
    );
    if (!isClosed) {
      emit(state.copyWith(clearSwitchingGroupId: true));
    }
    return ok;
  }

  /// 在当前分组内快速切换活跃账本并同步 `ActiveScopeCubit`。
  void activateBookInCurrentGroup(FortuneBookDetailVo book) {
    FortuneGroupDetailVo? group;
    for (final FortuneGroupDetailVo g in state.groups) {
      if (g.groupId == book.groupId) {
        group = g;
        break;
      }
    }
    group ??= state.selectedGroup;
    final GroupRole effectiveRole =
        group?.roleType ?? _activeScopeCubit.state.groupRole ?? GroupRole.visitor;
    _activeScopeCubit.switchActiveBookScope(
      groupId: book.groupId,
      groupRole: effectiveRole,
      bookId: book.bookId,
      baseCurrency: book.defaultCurrency,
      groupName: group?.groupName,
      bookName: book.bookName,
    );
    emit(
      state.copyWith(
        selectedGroupId: book.groupId,
        statusNotice: '已切换当前账本至「${book.bookName}」(${book.defaultCurrency})',
        clearErrorMessage: true,
        clearSwitcherErrorMessage: true,
      ),
    );
  }

  /// 在切换面板中直接点选任意分组（含非当前分组）下的具体账本，一键完成跨组+指定账本切换。
  Future<bool> activateBookInGroup({
    required FortuneGroupDetailVo group,
    required FortuneBookDetailVo book,
  }) async {
    final int? currentGroupId =
        _activeScopeCubit.currentScopeSnapshot.groupId ?? state.selectedGroupId;
    if (currentGroupId == group.groupId) {
      activateBookInCurrentGroup(book);
      return true;
    }
    emit(
      state.copyWith(
        selectedGroupId: group.groupId,
        switchingGroupId: group.groupId,
        clearEditingBook: true,
        clearCrossMemberWarning: true,
        clearErrorMessage: true,
        clearSwitcherErrorMessage: true,
      ),
    );
    final bool ok = await _loadGroupScopedChildren(
      group,
      syncToActiveScope: true,
      preferBookId: book.bookId,
    );
    if (!isClosed) {
      emit(state.copyWith(clearSwitchingGroupId: true));
    }
    return ok;
  }

  Future<bool> _loadGroupScopedChildren(
    FortuneGroupDetailVo group, {
    required bool syncToActiveScope,
    int? preferBookId,
  }) async {
    final GroupRole role = await _resolveEffectiveGroupRole(group);
    if (group.roleType == null && !isClosed) {
      final List<FortuneGroupDetailVo> patchedGroups = state.groups
          .map(
            (FortuneGroupDetailVo g) => g.groupId == group.groupId
                ? FortuneGroupDetailVo(
                    groupId: g.groupId,
                    groupName: g.groupName,
                    defaultCurrency: g.defaultCurrency,
                    roleType: role,
                    roleTypeDesc:
                        g.roleTypeDesc.isNotEmpty ? g.roleTypeDesc : role.labelZh,
                    enable: g.enable,
                    defaultBookId: g.defaultBookId,
                    defaultBookName: g.defaultBookName,
                    remark: g.remark,
                  )
                : g,
          )
          .toList(growable: false);
      emit(state.copyWith(groups: patchedGroups));
    }

    final bool booksOk = await loadBooksForGroup(
      group.groupId,
      groupRole: role,
    );
    if (!booksOk && _apiService.hasActiveClient) {
      return false;
    }
    await loadMembersForGroup(group.groupId, groupRole: role);
    await loadEnabledAccountsForGroup(group.groupId, groupRole: role);

    if (syncToActiveScope &&
        _activeScopeCubit.currentScopeSnapshot.hasAuthenticatedSession) {
      final RequestScopeSnapshot currSnap =
          _activeScopeCubit.currentScopeSnapshot;
      final int? sameGroupCurrentBookId =
          currSnap.groupId == group.groupId ? currSnap.bookId : null;
      FortuneBookDetailVo? resolvedBook;
      if (preferBookId != null) {
        for (final FortuneBookDetailVo b in state.enabledBooksInGroup) {
          if (b.bookId == preferBookId) {
            resolvedBook = b;
            break;
          }
        }
      }
      if (resolvedBook == null && sameGroupCurrentBookId != null) {
        for (final FortuneBookDetailVo b in state.enabledBooksInGroup) {
          if (b.bookId == sameGroupCurrentBookId) {
            resolvedBook = b;
            break;
          }
        }
      }
      if (resolvedBook == null && group.defaultBookId != null) {
        for (final FortuneBookDetailVo b in state.enabledBooksInGroup) {
          if (b.bookId == group.defaultBookId) {
            resolvedBook = b;
            break;
          }
        }
      }
      resolvedBook ??= state.enabledBooksInGroup.isNotEmpty
          ? state.enabledBooksInGroup.first
          : null;

      final int? targetBookId =
          resolvedBook?.bookId ?? preferBookId ?? group.defaultBookId;
      final String targetCurrency =
          resolvedBook?.defaultCurrency ?? group.defaultCurrency;
      final String targetBookName =
          resolvedBook?.bookName ?? group.defaultBookName;
      final bool needsInitialSessionBroadcast =
          _lastBroadcastedSessionEpoch != currSnap.sessionEpoch;
      _lastBroadcastedSessionEpoch = currSnap.sessionEpoch;
      if (!needsInitialSessionBroadcast &&
          currSnap.groupId == group.groupId &&
          currSnap.bookId == targetBookId &&
          currSnap.baseCurrency == targetCurrency &&
          _activeScopeCubit.state.groupRole == role) {
        _activeScopeCubit.syncActiveScopeDisplayNames(
          groupName: group.groupName,
          bookName: targetBookName,
        );
      } else {
        _activeScopeCubit.switchActiveBookScope(
          groupId: group.groupId,
          groupRole: role,
          bookId: targetBookId,
          baseCurrency: targetCurrency,
          groupName: group.groupName,
          bookName: targetBookName,
        );
      }
    }
    return true;
  }

  Future<bool> loadBooksForGroup(
    int groupId, {
    required GroupRole? groupRole,
    bool includeRecycleBin = true,
  }) async {
    if (!authorizer.capabilitiesForGroup(groupRole).groupVisitorPermission) {
      return false;
    }
    List<FortuneBookDetailVo>? enabledList;
    List<FortuneBookDetailVo>? normalRows;
    Object? lastErr;

    try {
      enabledList = await _apiService.getEnabledBooks(
        groupId,
        authorizer: authorizer,
        targetGroupRole: groupRole,
      );
    } on Object catch (e) {
      lastErr = e;
    }

    try {
      final MasterDataPageDto<FortuneBookDetailVo> normalPage =
          await _apiService.getBookPage(
        groupId: groupId,
        recycleBin: false,
        authorizer: authorizer,
        targetGroupRole: groupRole,
      );
      normalRows = normalPage.rows;
    } on Object catch (e) {
      lastErr ??= e;
    }

    if (enabledList == null && normalRows == null) {
      if (!isClosed) {
        final String errText = '加载账本列表失败: $lastErr';
        emit(
          state.copyWith(
            errorMessage: errText,
            switcherErrorMessage: errText,
          ),
        );
      }
      return false;
    }

    final List<FortuneBookDetailVo> resolvedNormal =
        (normalRows != null && normalRows.isNotEmpty)
            ? normalRows
            : (enabledList ?? const <FortuneBookDetailVo>[]);
    final List<FortuneBookDetailVo> resolvedEnabled =
        (enabledList != null && enabledList.isNotEmpty)
            ? enabledList
            : resolvedNormal
                .where((FortuneBookDetailVo b) => b.enable && !b.recycleBin)
                .toList(growable: false);

    List<FortuneBookDetailVo> recycleRows = state.recycledBooks;
    if (includeRecycleBin ||
        state.activeTab == GroupsBooksManageTab.booksRecycleBin) {
      try {
        final MasterDataPageDto<FortuneBookDetailVo> recyclePage =
            await _apiService.getBookPage(
          groupId: groupId,
          recycleBin: true,
          authorizer: authorizer,
          targetGroupRole: groupRole,
        );
        recycleRows = recyclePage.rows;
      } on Object {
        // 回收站辅助列表失败不阻断正常账本加载与分组切换。
      }
    }

    if (!isClosed) {
      emit(
        state.copyWith(
          activeBooks: resolvedNormal,
          enabledBooksInGroup: resolvedEnabled,
          booksByGroupId: <int, List<FortuneBookDetailVo>>{
            ...state.booksByGroupId,
            groupId: resolvedNormal.isNotEmpty ? resolvedNormal : resolvedEnabled,
          },
          recycledBooks: recycleRows,
          clearSwitcherErrorMessage: true,
        ),
      );
    }
    return true;
  }

  Future<void> loadMembersForGroup(
    int groupId, {
    required GroupRole? groupRole,
  }) async {
    if (!authorizer.capabilitiesForGroup(groupRole).groupVisitorPermission) {
      return;
    }
    try {
      final List<FortuneGroupMemberVo> members = await _apiService.getGroupUsers(
        groupId,
        authorizer: authorizer,
        targetGroupRole: groupRole,
      );
      List<GroupRoleOptionDto> roleOptions = state.roleTypeOptions;
      try {
        roleOptions = await _apiService.getRoleTypes();
      } on Object {
        roleOptions = GroupRoleOptionDto.defaultThreeRoles;
      }
      if (!isClosed) {
        emit(
          state.copyWith(
            members: members,
            roleTypeOptions: roleOptions,
          ),
        );
      }
    } on Object {
      // 成员辅助查询失败不阻塞主列表
    }
  }

  Future<List<EnabledAccountOptionDto>> loadEnabledAccountsForGroup(
    int groupId, {
    required GroupRole? groupRole,
  }) async {
    final GroupEnabledAccountsLookupPort? port = accountsLookupPort;
    if (port == null) {
      return state.enabledAccountsInGroup;
    }
    try {
      final List<EnabledAccountOptionDto> accounts =
          await port.fetchEnabledAccountsForGroup(
        groupId: groupId,
        authorizer: authorizer,
        targetGroupRole: groupRole,
      );
      if (!isClosed) {
        emit(state.copyWith(enabledAccountsInGroup: accounts));
      }
      return accounts;
    } on Object {
      return state.enabledAccountsInGroup;
    }
  }

  Future<(List<SelectOptionDto>, List<SelectOptionDto>)>
      ensureCurrencyAndBookTemplatesLoaded() async {
    List<SelectOptionDto> currencies = state.currencyTemplates;
    List<SelectOptionDto> templates = state.bookTemplates;
    if (currencies.isEmpty) {
      currencies = await _apiService.getCurrencyTemplates();
    }
    if (templates.isEmpty) {
      templates = await _apiService.getBookTemplates();
    }
    if (!isClosed) {
      emit(
        state.copyWith(
          currencyTemplates: currencies,
          bookTemplates: templates,
        ),
      );
    }
    return (currencies, templates);
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 分组写操作与 #4 / #5 / #6 / #7 弹窗编排
  // ══════════════════════════════════════════════════════════════════════════

  /// 打开 `#4 group_create` 新建分组弹窗（对所有已认证用户开放，含当前组 `VISITOR=3`）。
  void openCreateGroupModal() {
    final BusinessModalHostCubit? host = modalHostCubit;
    if (host == null || !authorizer.canCreateOwnGroup) {
      return;
    }
    host.openModal(
      BusinessModalKind.groupCreate,
      payload: GroupCreateModalPayload(
        currencyOptions: state.currencyTemplates,
        bookTemplateOptions: state.bookTemplates,
        onLoadOptions: ensureCurrencyAndBookTemplatesLoaded,
        onLoadTemplateRemark: _apiService.getBookTemplateRemarkById,
        onSubmitCreateGroup: ({
          required String groupName,
          required String defaultCurrency,
          required int? bookTemplate,
          required bool enable,
          required String remark,
        }) async {
          await createNewGroup(
            groupName: groupName,
            defaultCurrency: defaultCurrency,
            bookTemplate: bookTemplate,
            enable: enable,
            remark: remark,
          );
        },
        onCompleted: host.closeModal,
      ),
    );
  }

  /// 执行 `POST /fortune/group/add` 新建分组，并在成功后自动切换至新组（用户成为新组 `OWNER`）及其自动生成的默认账本。
  Future<void> createNewGroup({
    required String groupName,
    required String defaultCurrency,
    int? bookTemplate,
    bool enable = true,
    String remark = '',
  }) async {
    final Set<int> existingIds =
        state.groups.map((FortuneGroupDetailVo g) => g.groupId).toSet();
    emit(state.copyWith(isMutating: true, clearErrorMessage: true));
    try {
      final int? createdGroupId = await _apiService.addGroup(
        FortuneGroupAddCommand(
          groupName: groupName,
          defaultCurrency: defaultCurrency,
          bookTemplate: bookTemplate,
          enable: enable,
          remark: remark,
        ),
        authorizer: authorizer,
        currencyTemplates: state.currencyTemplates,
      );

      final List<FortuneGroupDetailVo> refreshedEnabled =
          await _apiService.getEnabledGroups();
      int? targetNewId = createdGroupId;
      if (targetNewId == null) {
        for (final FortuneGroupDetailVo g in refreshedEnabled) {
          if (!existingIds.contains(g.groupId)) {
            targetNewId = g.groupId;
            break;
          }
        }
        targetNewId ??= refreshedEnabled.isNotEmpty
            ? refreshedEnabled.last.groupId
            : null;
      }

      await reloadAll(preferSelectGroupId: targetNewId);
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            statusNotice: '财务分组「${groupName.trim()}」创建成功，您已成为该分组管理员',
          ),
        );
      }
    } on Object {
      if (!isClosed) {
        emit(state.copyWith(isMutating: false));
      }
      rethrow;
    }
  }

  /// 打开 `#5 group_modify` 编辑分组弹窗（仅本组 `OWNER=1` 可用，前置 RBAC 硬拦）。
  void openModifyGroupModal(FortuneGroupDetailVo group) {
    authorizer.requireGroupOwner(targetGroupRole: group.roleType);
    final BusinessModalHostCubit? host = modalHostCubit;
    if (host == null) {
      return;
    }
    final List<FortuneBookSummaryDto> candidateBooks = state.enabledBooksInGroup
        .where((FortuneBookDetailVo b) => b.groupId == group.groupId)
        .map((FortuneBookDetailVo b) => b.toSummaryDto())
        .toList(growable: false);

    host.openModal(
      BusinessModalKind.groupModify,
      payload: GroupModifyModalPayload(
        groupId: group.groupId,
        initialGroupName: group.groupName,
        lockedDefaultCurrency: group.defaultCurrency,
        initialDefaultBookId: group.defaultBookId,
        initialEnable: group.enable,
        initialRemark: group.remark,
        enabledBooksInGroup: candidateBooks,
        isPersonalDefaultGroup:
            state.personalDefaultGroupId == group.groupId,
        targetGroupRole: group.roleType,
        onSubmitModifyGroup: ({
          required int groupId,
          required String groupName,
          required String defaultCurrency,
          required int? defaultBookId,
          required bool enable,
          required String remark,
        }) async {
          await modifyExistingGroup(
            command: FortuneGroupModifyCommand(
              groupId: groupId,
              groupName: groupName,
              defaultCurrency: group.defaultCurrency,
              defaultBookId: defaultBookId,
              enable: enable,
              remark: remark,
            ),
            targetGroupRole: group.roleType,
          );
        },
        onCompleted: host.closeModal,
      ),
    );
  }

  Future<void> modifyExistingGroup({
    required FortuneGroupModifyCommand command,
    required GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupOwner(targetGroupRole: targetGroupRole);
    emit(
      state.copyWith(
        isMutating: true,
        clearErrorMessage: true,
        clearCrossMemberWarning: true,
      ),
    );
    try {
      await _apiService.modifyGroup(
        command,
        authorizer: authorizer,
        targetGroupRole: targetGroupRole,
      );
      await reloadAll(preferSelectGroupId: command.groupId);
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            statusNotice: '分组「${command.groupName.trim()}」配置已保存',
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        if (GroupsBooksApiService.isCrossMemberDefaultGroupError(e)) {
          emit(
            state.copyWith(
              isMutating: false,
              crossMemberDefaultGroupWarning:
                  _format21006DefaultGroupWarning(e),
            ),
          );
        } else {
          emit(state.copyWith(isMutating: false, errorMessage: '$e'));
        }
      }
      rethrow;
    }
  }

  /// 设为个人默认分组 `PATCH /fortune/group/{groupId}/setDefaultGroup`（`groupActorPermission`）。
  Future<void> setPersonalDefaultGroup(FortuneGroupDetailVo group) async {
    authorizer.requireGroupActor(targetGroupRole: group.roleType);
    emit(state.copyWith(isMutating: true, clearErrorMessage: true));
    try {
      await _apiService.setDefaultGroup(
        group.groupId,
        authorizer: authorizer,
        targetGroupRole: group.roleType,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            personalDefaultGroupId: group.groupId,
            statusNotice: '已将「${group.groupName}」设为您的个人默认分组',
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isMutating: false, errorMessage: '$e'));
      }
      rethrow;
    }
  }

  /// 启用或停用分组（`PATCH /{groupId}/enable`、`/disable`，显式捕获 `21006` 保留原分组并展示跨成员提示）。
  Future<void> toggleGroupEnable(
    FortuneGroupDetailVo group, {
    required bool nextEnable,
  }) async {
    authorizer.requireGroupOwner(targetGroupRole: group.roleType);
    emit(
      state.copyWith(
        isMutating: true,
        clearErrorMessage: true,
        clearCrossMemberWarning: true,
      ),
    );
    try {
      if (nextEnable) {
        await _apiService.enableGroup(
          group.groupId,
          authorizer: authorizer,
          targetGroupRole: group.roleType,
        );
      } else {
        await _apiService.disableGroup(
          group.groupId,
          authorizer: authorizer,
          targetGroupRole: group.roleType,
          personalDefaultGroupId: state.personalDefaultGroupId,
        );
      }
      await reloadAll(preferSelectGroupId: group.groupId);
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            statusNotice:
                '分组「${group.groupName}」已${nextEnable ? "启用" : "停用"}',
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        if (GroupsBooksApiService.isCrossMemberDefaultGroupError(e)) {
          emit(
            state.copyWith(
              isMutating: false,
              crossMemberDefaultGroupWarning:
                  _format21006DefaultGroupWarning(e),
            ),
          );
          return;
        }
        emit(state.copyWith(isMutating: false, errorMessage: '$e'));
      }
    }
  }

  /// 打开 `#6 group_delete_confirm` 高危二次确认弹窗（仅本组 `OWNER=1` 可用）。
  void openDeleteGroupConfirmModal(FortuneGroupDetailVo group) {
    authorizer.requireGroupOwner(targetGroupRole: group.roleType);
    final BusinessModalHostCubit? host = modalHostCubit;
    if (host == null) {
      return;
    }
    host.openModal(
      BusinessModalKind.groupDeleteConfirm,
      payload: GroupDeleteConfirmModalPayload(
        groupId: group.groupId,
        groupName: group.groupName,
        isPersonalDefaultGroup:
            state.personalDefaultGroupId == group.groupId,
        targetGroupRole: group.roleType,
        onConfirmDeleteGroup: (int groupId) async {
          await deleteGroupConfirmed(group);
        },
        onCompleted: host.closeModal,
      ),
    );
  }

  Future<void> deleteGroupConfirmed(FortuneGroupDetailVo group) async {
    authorizer.requireGroupOwner(targetGroupRole: group.roleType);
    emit(
      state.copyWith(
        isMutating: true,
        clearErrorMessage: true,
        clearCrossMemberWarning: true,
      ),
    );
    try {
      await _apiService.removeGroup(
        group.groupId,
        authorizer: authorizer,
        targetGroupRole: group.roleType,
        personalDefaultGroupId: state.personalDefaultGroupId,
      );
      await reloadAll();
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            statusNotice: '已删除财务分组「${group.groupName}」',
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        if (GroupsBooksApiService.isCrossMemberDefaultGroupError(e)) {
          emit(
            state.copyWith(
              isMutating: false,
              crossMemberDefaultGroupWarning:
                  _format21006DefaultGroupWarning(e),
            ),
          );
        } else {
          emit(state.copyWith(isMutating: false, errorMessage: '$e'));
        }
      }
      rethrow;
    }
  }

  /// View 2.2 邀请成员加入当前分组（`POST /fortune/group/inviteUser`，仅本组 `OWNER=1`）。
  Future<void> inviteMemberToSelectedGroup({
    required String username,
    required int roleType,
  }) async {
    final FortuneGroupDetailVo? group = state.selectedGroup;
    if (group == null) {
      return;
    }
    authorizer.requireGroupOwner(targetGroupRole: group.roleType);
    emit(state.copyWith(isMutating: true, clearErrorMessage: true));
    try {
      await _apiService.inviteGroupUser(
        groupId: group.groupId,
        username: username,
        roleType: roleType,
        authorizer: authorizer,
        targetGroupRole: group.roleType,
      );
      await loadMembersForGroup(group.groupId, groupRole: group.roleType);
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            statusNotice: '已成功邀请账号「${username.trim()}」加入分组',
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        final String msg = GroupsBooksApiService.isRateLimitError(e)
            ? '邀请操作过于频繁（限流 15 次/60 秒），请稍后再试'
            : '$e';
        emit(state.copyWith(isMutating: false, errorMessage: msg));
      }
      rethrow;
    }
  }

  /// 点击移除任意非本人成员时，统一唤起 `#7 member_remove_fallback` 确认弹窗（绝不臆造缺失的 `defaultGroup` 分支）。
  void openRemoveMemberFallbackModal(FortuneGroupMemberVo member) {
    final FortuneGroupDetailVo? group = state.selectedGroup;
    if (group == null) {
      return;
    }
    authorizer.requireGroupOwner(targetGroupRole: group.roleType);
    final bool isSelf = member.isCurrentLoginUser(
      currentUserId: _activeScopeCubit.currentScopeSnapshot.userId,
      currentUsername: _activeScopeCubit.state.username,
    );
    if (isSelf) {
      emit(
        state.copyWith(
          errorMessage: '禁止在分组成员列表中移除当前登录用户本人',
        ),
      );
      return;
    }
    final BusinessModalHostCubit? host = modalHostCubit;
    if (host == null) {
      return;
    }
    host.openModal(
      BusinessModalKind.memberRemoveFallback,
      payload: MemberRemoveFallbackModalPayload(
        groupId: group.groupId,
        groupName: group.groupName,
        userGroupRelationId: member.userGroupRelationId,
        memberUsername: member.username,
        memberDisplayName: member.displayName,
        memberRole: member.roleType,
        isSelfMember: isSelf,
        targetGroupRole: group.roleType,
        onConfirmRemoveMember: (int relationId) async {
          await removeMemberConfirmed(member);
        },
        onCompleted: host.closeModal,
      ),
    );
  }

  Future<void> removeMemberConfirmed(FortuneGroupMemberVo member) async {
    final FortuneGroupDetailVo? group = state.selectedGroup;
    if (group == null) {
      return;
    }
    authorizer.requireGroupOwner(targetGroupRole: group.roleType);
    final bool isSelf = member.isCurrentLoginUser(
      currentUserId: _activeScopeCubit.currentScopeSnapshot.userId,
      currentUsername: _activeScopeCubit.state.username,
    );
    emit(state.copyWith(isMutating: true, clearErrorMessage: true));
    try {
      await _apiService.removeGroupUser(
        userGroupRelationId: member.userGroupRelationId,
        isSelfMember: isSelf,
        authorizer: authorizer,
        targetGroupRole: group.roleType,
      );
      await loadMembersForGroup(group.groupId, groupRole: group.roleType);
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            statusNotice:
                '已移除成员「${member.displayName}」，若本组是其默认分组将自动切换至其他可用分组',
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isMutating: false, errorMessage: '$e'));
      }
      rethrow;
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 账本治理与 #8 book_create / 四向默认户完整保真编辑
  // ══════════════════════════════════════════════════════════════════════════

  /// 打开 `#8 book_create` 新建账本弹窗（`groupActorPermission`：`OWNER` 与 `ACTOR` 可用，`VISITOR` 硬拦）。
  void openCreateBookModal() {
    final FortuneGroupDetailVo? group = state.selectedGroup;
    if (group == null) {
      return;
    }
    authorizer.requireGroupActor(targetGroupRole: group.roleType);
    final BusinessModalHostCubit? host = modalHostCubit;
    if (host == null) {
      return;
    }
    host.openModal(
      BusinessModalKind.bookCreate,
      payload: BookCreateModalPayload(
        groupId: group.groupId,
        inheritedGroupCurrency: group.defaultCurrency,
        targetGroupRole: group.roleType,
        currencyOptions: state.currencyTemplates,
        bookTemplateOptions: state.bookTemplates,
        enabledAccounts: state.enabledAccountsInGroup,
        onLoadOptions: () async {
          final (List<SelectOptionDto> currs, List<SelectOptionDto> tmpls) =
              await ensureCurrencyAndBookTemplatesLoaded();
          final List<EnabledAccountOptionDto> accs =
              await loadEnabledAccountsForGroup(
            group.groupId,
            groupRole: group.roleType,
          );
          return (currs, tmpls, accs);
        },
        onLoadTemplateRemark: _apiService.getBookTemplateRemarkById,
        onSubmitCreateBook: ({
          required int groupId,
          required String bookName,
          required String defaultCurrency,
          required int? bookTemplate,
          required int? defaultExpenseAccountId,
          required int? defaultIncomeAccountId,
          required int? defaultTransferOutAccountId,
          required int? defaultTransferInAccountId,
          required int? sort,
          required String remark,
        }) async {
          await createNewBook(
            FortuneBookAddCommand(
              groupId: groupId,
              bookName: bookName,
              defaultCurrency: defaultCurrency,
              bookTemplate: bookTemplate,
              defaultExpenseAccountId: defaultExpenseAccountId,
              defaultIncomeAccountId: defaultIncomeAccountId,
              defaultTransferOutAccountId: defaultTransferOutAccountId,
              defaultTransferInAccountId: defaultTransferInAccountId,
              sort: sort,
              remark: remark,
            ),
          );
        },
        onCompleted: host.closeModal,
      ),
    );
  }

  Future<void> createNewBook(FortuneBookAddCommand command) async {
    final FortuneGroupDetailVo? group = state.selectedGroup;
    final GroupRole? role = group?.roleType;
    authorizer.requireGroupActor(targetGroupRole: role);
    emit(state.copyWith(isMutating: true, clearErrorMessage: true));
    try {
      await _apiService.addBook(
        command,
        authorizer: authorizer,
        targetGroupRole: role,
        currencyTemplates: state.currencyTemplates,
      );
      await loadBooksForGroup(
        command.groupId,
        groupRole: role,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            statusNotice: '账本「${command.bookName.trim()}」创建成功（已默认启用）',
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isMutating: false, errorMessage: '$e'));
      }
      rethrow;
    }
  }

  /// 进入页内账本编辑工作区（动态拉取账本详情与同分组已启用账户列表，确保四向默认户 100% 保真水合）。
  Future<void> startEditingBook(FortuneBookDetailVo book) async {
    final FortuneGroupDetailVo? group = state.selectedGroup;
    final GroupRole? role = group?.roleType;
    authorizer.requireBookActor(targetGroupRole: role);
    emit(
      state.copyWith(
        editingBook: book,
        clearErrorMessage: true,
        clearStatusNotice: true,
      ),
    );
    await loadEnabledAccountsForGroup(book.groupId, groupRole: role);
    try {
      final FortuneBookDetailVo? fresh = await _apiService.getBookById(
        book.bookId,
        authorizer: authorizer,
        targetGroupRole: role,
      );
      if (fresh != null && !isClosed && state.editingBook?.bookId == book.bookId) {
        emit(
          state.copyWith(
            editingBook: fresh.copyWith(
              hasBillsOrOrders:
                  fresh.hasBillsOrOrders || book.hasBillsOrOrders,
            ),
          ),
        );
      }
    } on Object {
      // 保留列表态已有完整快照继续编辑
    }
  }

  void cancelEditingBook() {
    emit(state.copyWith(clearEditingBook: true));
  }

  /// 提交账本编辑（`PUT /fortune/book/base/modify`：100% 完整回传四向默认户与全部字段！）。
  Future<void> saveBookModification(FortuneBookModifyCommand command) async {
    final FortuneGroupDetailVo? group = state.selectedGroup;
    final GroupRole? role = group?.roleType;
    final FortuneBookDetailVo? original = state.editingBook;
    authorizer.requireBookActor(targetGroupRole: role);
    emit(state.copyWith(isMutating: true, clearErrorMessage: true));
    try {
      await _apiService.modifyBook(
        command,
        authorizer: authorizer,
        targetGroupRole: role,
        lockDefaultCurrency: original?.hasBillsOrOrders ?? false,
        originalDefaultCurrency: original?.defaultCurrency,
      );
      await loadBooksForGroup(
        command.groupId,
        groupRole: role,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            clearEditingBook: true,
            statusNotice: '账本「${command.bookName.trim()}」及四向默认账户绑定已保存',
          ),
        );
      }
    } on FortuneBusinessException catch (e) {
      if (!isClosed) {
        final bool currencyImmutable =
            e.message.contains('币种') || e.message.toUpperCase().contains('CURRENCY');
        emit(
          state.copyWith(
            isMutating: false,
            editingBook: currencyImmutable && original != null
                ? original.copyWith(hasBillsOrOrders: true)
                : original,
            errorMessage: e.message,
          ),
        );
      }
      rethrow;
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isMutating: false, errorMessage: '$e'));
      }
      rethrow;
    }
  }

  /// 移入账本回收站（`PATCH /fortune/book/base/{bookId}/moveToRecycleBin`，`bookActorPermission`）。
  Future<void> moveBookToRecycleBin(FortuneBookDetailVo book) async {
    final FortuneGroupDetailVo? group = state.selectedGroup;
    final GroupRole? role = group?.roleType;
    authorizer.requireBookActor(targetGroupRole: role);
    emit(state.copyWith(isMutating: true, clearErrorMessage: true));
    try {
      await _apiService.moveBookToRecycleBin(
        book.bookId,
        authorizer: authorizer,
        targetGroupRole: role,
        groupDefaultBookId: group?.defaultBookId,
      );
      await loadBooksForGroup(
        book.groupId,
        groupRole: role,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            statusNotice: '账本「${book.bookName}」已移入账本回收站',
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isMutating: false, errorMessage: '$e'));
      }
      rethrow;
    }
  }

  /// 从账本回收站恢复（`PATCH /fortune/book/base/{bookId}/putBack`，`bookActorPermission`）。
  Future<void> restoreBookFromRecycleBin(FortuneBookDetailVo book) async {
    final FortuneGroupDetailVo? group = state.selectedGroup;
    final GroupRole? role = group?.roleType;
    authorizer.requireBookActor(targetGroupRole: role);
    emit(state.copyWith(isMutating: true, clearErrorMessage: true));
    try {
      await _apiService.putBackBook(
        book.bookId,
        authorizer: authorizer,
        targetGroupRole: role,
      );
      await loadBooksForGroup(
        book.groupId,
        groupRole: role,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            statusNotice: '账本「${book.bookName}」已从回收站恢复',
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isMutating: false, errorMessage: '$e'));
      }
      rethrow;
    }
  }

  /// 设为本组默认账本（`PATCH /fortune/book/base/{bookId}/setDefaultBook`，**仅 `OWNER=1` `bookOwnerPermission`**！）。
  Future<void> setGroupDefaultBook(FortuneBookDetailVo book) async {
    final FortuneGroupDetailVo? group = state.selectedGroup;
    final GroupRole? role = group?.roleType;
    authorizer.requireBookOwner(targetGroupRole: role);
    emit(state.copyWith(isMutating: true, clearErrorMessage: true));
    try {
      await _apiService.setDefaultBook(
        book.bookId,
        authorizer: authorizer,
        targetGroupRole: role,
      );
      await reloadAll(preferSelectGroupId: book.groupId);
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            statusNotice: '已将「${book.bookName}」设为本分组默认账本',
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isMutating: false, errorMessage: '$e'));
      }
      rethrow;
    }
  }

  /// 启用或停用账本（`PATCH /fortune/book/base/{bookId}/enable|disable`，**仅 `OWNER=1` `bookOwnerPermission`**！）。
  Future<void> toggleBookEnable(
    FortuneBookDetailVo book, {
    required bool nextEnable,
  }) async {
    final FortuneGroupDetailVo? group = state.selectedGroup;
    final GroupRole? role = group?.roleType;
    authorizer.requireBookOwner(targetGroupRole: role);
    emit(state.copyWith(isMutating: true, clearErrorMessage: true));
    try {
      if (nextEnable) {
        await _apiService.enableBook(
          book.bookId,
          authorizer: authorizer,
          targetGroupRole: role,
        );
      } else {
        await _apiService.disableBook(
          book.bookId,
          authorizer: authorizer,
          targetGroupRole: role,
          groupDefaultBookId: group?.defaultBookId,
        );
      }
      await loadBooksForGroup(
        book.groupId,
        groupRole: role,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            statusNotice: '账本「${book.bookName}」已${nextEnable ? "启用" : "停用"}',
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isMutating: false, errorMessage: '$e'));
      }
      rethrow;
    }
  }

  /// 从账本回收站彻底删除账本（`DELETE /fortune/book/base/{bookId}/remove`，**仅 `OWNER=1` `bookOwnerPermission`**！）。
  Future<void> hardDeleteBookFromRecycleBin(FortuneBookDetailVo book) async {
    final FortuneGroupDetailVo? group = state.selectedGroup;
    final GroupRole? role = group?.roleType;
    authorizer.requireBookOwner(targetGroupRole: role);
    emit(state.copyWith(isMutating: true, clearErrorMessage: true));
    try {
      await _apiService.removeBookPermanently(
        book.bookId,
        authorizer: authorizer,
        targetGroupRole: role,
      );
      await loadBooksForGroup(
        book.groupId,
        groupRole: role,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            statusNotice: '账本「${book.bookName}」已从回收站彻底删除',
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isMutating: false, errorMessage: '$e'));
      }
      rethrow;
    }
  }

  static String _format21006DefaultGroupWarning(Object error) {
    final String serverDetail = error is FortuneBusinessException
        ? error.message
        : error.toString();
    return '该分组仍被成员设为默认分组，暂不可停用或删除：$serverDetail。请先通知相关成员切换个人默认分组后再试。';
  }
}

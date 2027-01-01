import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/dictionaries/data/dictionaries_models_and_service.dart';
import 'package:meta/meta.dart';

/// 四类字典与回收站顶层页签枚举。
enum DictionariesCenterTab {
  categories('分类', 'Categories'),
  tags('标签', 'Tags'),
  payees('交易对象', 'Payees'),
  members('成员', 'Members'),
  recycleBin('回收站', 'Trash');

  const DictionariesCenterTab(this.labelZh, this.labelEn);

  final String labelZh;
  final String labelEn;

  String labelForLocale(String languageCode) =>
      CompiledLocaleCatalog.t(languageCode, 'enum.dict_tab.$name');
}

@immutable
class DictionariesState extends Equatable {
  const DictionariesState({
    this.activeTab = DictionariesCenterTab.categories,
    this.activeCategoryType = CategoryTypeEnum.expense,
    this.activeRecycleDomain = MasterRecycleBinDomain.categories,
    this.searchQuery = '',
    this.collapsedCategoryIds = const <int>{},
    this.collapsedTagIds = const <int>{},
    this.activeCategoriesFlat = const <FortuneCategoryVo>[],
    this.activeTagsFlat = const <FortuneTagVo>[],
    this.activePayees = const <FortunePayeeVo>[],
    this.activeMembers = const <FortuneMemberVo>[],
    this.recycledCategoryEntries = const <RecycledTreeEntryVo>[],
    this.recycledTagEntries = const <RecycledTreeEntryVo>[],
    this.recycledPayees = const <FortunePayeeVo>[],
    this.recycledMembers = const <FortuneMemberVo>[],
    this.isLoading = false,
    this.isMutating = false,
    this.lastSerialPutBackReport,
    this.feedbackMessage,
    this.isErrorFeedback = false,
  });

  final DictionariesCenterTab activeTab;
  final CategoryTypeEnum activeCategoryType;
  final MasterRecycleBinDomain activeRecycleDomain;
  final String searchQuery;
  final Set<int> collapsedCategoryIds;
  final Set<int> collapsedTagIds;

  final List<FortuneCategoryVo> activeCategoriesFlat;
  final List<FortuneTagVo> activeTagsFlat;
  final List<FortunePayeeVo> activePayees;
  final List<FortuneMemberVo> activeMembers;

  final List<RecycledTreeEntryVo> recycledCategoryEntries;
  final List<RecycledTreeEntryVo> recycledTagEntries;
  final List<FortunePayeeVo> recycledPayees;
  final List<FortuneMemberVo> recycledMembers;

  final bool isLoading;
  final bool isMutating;
  final SerialPutBackReport? lastSerialPutBackReport;
  final String? feedbackMessage;
  final bool isErrorFeedback;

  List<DictionaryTreeNode<FortuneCategoryVo>> get currentCategoryForest =>
      DictionaryHierarchyEngine.buildForest<FortuneCategoryVo>(
        activeCategoriesFlat,
        categoryTypeFilter: activeCategoryType,
      );

  List<DictionaryTreeRenderRow<FortuneCategoryVo>> get visibleCategoryRows =>
      DictionaryHierarchyEngine.flattenForDisplay<FortuneCategoryVo>(
        forest: currentCategoryForest,
        collapsedNodeIds: collapsedCategoryIds,
        searchQuery: searchQuery,
      );

  List<DictionaryTreeNode<FortuneTagVo>> get currentTagForest =>
      DictionaryHierarchyEngine.buildForest<FortuneTagVo>(activeTagsFlat);

  List<DictionaryTreeRenderRow<FortuneTagVo>> get visibleTagRows =>
      DictionaryHierarchyEngine.flattenForDisplay<FortuneTagVo>(
        forest: currentTagForest,
        collapsedNodeIds: collapsedTagIds,
        searchQuery: searchQuery,
      );

  bool get hasCollapsedCurrentCategoryNodes {
    bool check(DictionaryTreeNode<FortuneCategoryVo> n) {
      if (!n.hasChildren) {
        return false;
      }
      if (collapsedCategoryIds.contains(n.nodeId)) {
        return true;
      }
      return n.children.any(check);
    }
    return currentCategoryForest.any(check);
  }

  bool get hasCollapsedTagNodes {
    bool check(DictionaryTreeNode<FortuneTagVo> n) {
      if (!n.hasChildren) {
        return false;
      }
      if (collapsedTagIds.contains(n.nodeId)) {
        return true;
      }
      return n.children.any(check);
    }
    return currentTagForest.any(check);
  }

  List<FortunePayeeVo> get visiblePayees {
    final String q = searchQuery.trim().toLowerCase();
    if (q.isEmpty) {
      return activePayees;
    }
    return activePayees
        .where(
          (FortunePayeeVo p) =>
              p.payeeName.toLowerCase().contains(q) ||
              p.remark.toLowerCase().contains(q),
        )
        .toList(growable: false);
  }

  List<FortuneMemberVo> get visibleMembers {
    final String q = searchQuery.trim().toLowerCase();
    if (q.isEmpty) {
      return activeMembers;
    }
    return activeMembers
        .where(
          (FortuneMemberVo m) =>
              m.memberName.toLowerCase().contains(q) ||
              m.remark.toLowerCase().contains(q),
        )
        .toList(growable: false);
  }

  int get totalBookScopedRecycledCount =>
      recycledCategoryEntries.length +
      recycledTagEntries.length +
      recycledPayees.length +
      recycledMembers.length;

  DictionariesState copyWith({
    DictionariesCenterTab? activeTab,
    CategoryTypeEnum? activeCategoryType,
    MasterRecycleBinDomain? activeRecycleDomain,
    String? searchQuery,
    Set<int>? collapsedCategoryIds,
    Set<int>? collapsedTagIds,
    List<FortuneCategoryVo>? activeCategoriesFlat,
    List<FortuneTagVo>? activeTagsFlat,
    List<FortunePayeeVo>? activePayees,
    List<FortuneMemberVo>? activeMembers,
    List<RecycledTreeEntryVo>? recycledCategoryEntries,
    List<RecycledTreeEntryVo>? recycledTagEntries,
    List<FortunePayeeVo>? recycledPayees,
    List<FortuneMemberVo>? recycledMembers,
    bool? isLoading,
    bool? isMutating,
    SerialPutBackReport? lastSerialPutBackReport,
    bool clearSerialReport = false,
    String? feedbackMessage,
    bool clearFeedback = false,
    bool? isErrorFeedback,
  }) {
    return DictionariesState(
      activeTab: activeTab ?? this.activeTab,
      activeCategoryType: activeCategoryType ?? this.activeCategoryType,
      activeRecycleDomain: activeRecycleDomain ?? this.activeRecycleDomain,
      searchQuery: searchQuery ?? this.searchQuery,
      collapsedCategoryIds: collapsedCategoryIds ?? this.collapsedCategoryIds,
      collapsedTagIds: collapsedTagIds ?? this.collapsedTagIds,
      activeCategoriesFlat: activeCategoriesFlat ?? this.activeCategoriesFlat,
      activeTagsFlat: activeTagsFlat ?? this.activeTagsFlat,
      activePayees: activePayees ?? this.activePayees,
      activeMembers: activeMembers ?? this.activeMembers,
      recycledCategoryEntries:
          recycledCategoryEntries ?? this.recycledCategoryEntries,
      recycledTagEntries: recycledTagEntries ?? this.recycledTagEntries,
      recycledPayees: recycledPayees ?? this.recycledPayees,
      recycledMembers: recycledMembers ?? this.recycledMembers,
      isLoading: isLoading ?? this.isLoading,
      isMutating: isMutating ?? this.isMutating,
      lastSerialPutBackReport: clearSerialReport
          ? null
          : (lastSerialPutBackReport ?? this.lastSerialPutBackReport),
      feedbackMessage:
          clearFeedback ? null : (feedbackMessage ?? this.feedbackMessage),
      isErrorFeedback: isErrorFeedback ?? this.isErrorFeedback,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        activeTab,
        activeCategoryType,
        activeRecycleDomain,
        searchQuery,
        collapsedCategoryIds,
        collapsedTagIds,
        activeCategoriesFlat,
        activeTagsFlat,
        activePayees,
        activeMembers,
        recycledCategoryEntries,
        recycledTagEntries,
        recycledPayees,
        recycledMembers,
        isLoading,
        isMutating,
        lastSerialPutBackReport,
        feedbackMessage,
        isErrorFeedback,
      ];
}

/// `L2` 分类、标签、商户、成员与父→子串行回收站状态控制器（Views 3.1 ~ 3.4）。
class DictionariesCubit extends Cubit<DictionariesState> {
  DictionariesCubit({
    required DictionariesApiService apiService,
    required ActiveScopeCubit activeScopeCubit,
    BusinessModalHostCubit? modalHostCubit,
    BillStreamCoordinationCubit? coordinationCubit,
    bool autoLoadOnInit = false,
  })  : _apiService = apiService,
        _activeScopeCubit = activeScopeCubit,
        _modalHostCubit = modalHostCubit,
        _coordinationCubit = coordinationCubit,
        super(const DictionariesState()) {
    _scopeSubscription = _activeScopeCubit.stream.listen(_onActiveScopeChanged);
    if (autoLoadOnInit) {
      _onActiveScopeChanged(_activeScopeCubit.state);
    }
  }

  final DictionariesApiService _apiService;
  final ActiveScopeCubit _activeScopeCubit;
  final BusinessModalHostCubit? _modalHostCubit;
  final BillStreamCoordinationCubit? _coordinationCubit;
  StreamSubscription<ActiveScopeState>? _scopeSubscription;

  int? _lastLoadedBookId;
  int _lastObservedEpoch = -1;
  int _lastObservedRevision = -1;

  OrthogonalRbacAuthorizer get _authorizer => _activeScopeCubit.authorizer;
  int? get activeBookId => _activeScopeCubit.state.snapshot.bookId;
  GroupRole? get activeGroupRole => _activeScopeCubit.state.groupRole;
  bool get canWriteDictionaries =>
      _activeScopeCubit.state.bookCapabilities.bookActorPermission;

  void _onActiveScopeChanged(ActiveScopeState scopeState) {
    final RequestScopeSnapshot snap = scopeState.snapshot;
    if (!snap.hasAuthenticatedSession ||
        snap.bookId == null ||
        snap.bookId! <= 0) {
      _lastLoadedBookId = null;
      emit(const DictionariesState());
      return;
    }
    if (!scopeState.bookCapabilities.bookVisitorPermission) {
      return;
    }
    if (snap.bookId != _lastLoadedBookId ||
        snap.sessionEpoch != _lastObservedEpoch ||
        snap.scopeRevision != _lastObservedRevision) {
      _lastLoadedBookId = snap.bookId;
      _lastObservedEpoch = snap.sessionEpoch;
      _lastObservedRevision = snap.scopeRevision;
      unawaited(loadAllForActiveBook());
    }
  }

  void selectTab(DictionariesCenterTab tab) {
    emit(state.copyWith(activeTab: tab, clearFeedback: true));
  }

  void selectCategoryType(CategoryTypeEnum type) {
    emit(state.copyWith(activeCategoryType: type));
  }

  void selectRecycleDomain(MasterRecycleBinDomain domain) {
    emit(state.copyWith(activeRecycleDomain: domain, clearFeedback: true));
  }

  void updateSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query));
  }

  void toggleNodeExpanded({
    required DictionaryDomainKind domain,
    required int nodeId,
  }) {
    if (domain == DictionaryDomainKind.category) {
      final Set<int> next = Set<int>.from(state.collapsedCategoryIds);
      if (!next.remove(nodeId)) {
        next.add(nodeId);
      }
      emit(state.copyWith(collapsedCategoryIds: next));
    } else if (domain == DictionaryDomainKind.tag) {
      final Set<int> next = Set<int>.from(state.collapsedTagIds);
      if (!next.remove(nodeId)) {
        next.add(nodeId);
      }
      emit(state.copyWith(collapsedTagIds: next));
    }
  }

  static Set<int> collectAllCategoryParentIds(List<FortuneCategoryVo> flat) {
    final Set<int> parentIds = <int>{};
    void collect(DictionaryTreeNode<FortuneCategoryVo> n) {
      if (n.hasChildren) {
        parentIds.add(n.nodeId);
        for (final DictionaryTreeNode<FortuneCategoryVo> c in n.children) {
          collect(c);
        }
      }
    }
    for (final CategoryTypeEnum type in CategoryTypeEnum.values) {
      final List<DictionaryTreeNode<FortuneCategoryVo>> forest =
          DictionaryHierarchyEngine.buildForest<FortuneCategoryVo>(
        flat,
        categoryTypeFilter: type,
      );
      for (final DictionaryTreeNode<FortuneCategoryVo> r in forest) {
        collect(r);
      }
    }
    return parentIds;
  }

  static Set<int> collectAllTagParentIds(List<FortuneTagVo> flat) {
    final Set<int> parentIds = <int>{};
    void collect(DictionaryTreeNode<FortuneTagVo> n) {
      if (n.hasChildren) {
        parentIds.add(n.nodeId);
        for (final DictionaryTreeNode<FortuneTagVo> c in n.children) {
          collect(c);
        }
      }
    }
    for (final DictionaryTreeNode<FortuneTagVo> r
        in DictionaryHierarchyEngine.buildForest<FortuneTagVo>(flat)) {
      collect(r);
    }
    return parentIds;
  }

  /// 一键展开或折叠当前树形页签下的全部有子节点条目。
  void toggleExpandOrCollapseAll(DictionaryDomainKind domain) {
    if (domain == DictionaryDomainKind.category) {
      final Set<int> currentTabParents = <int>{};
      void collectParents(DictionaryTreeNode<FortuneCategoryVo> n) {
        if (n.hasChildren) {
          currentTabParents.add(n.nodeId);
          for (final DictionaryTreeNode<FortuneCategoryVo> c in n.children) {
            collectParents(c);
          }
        }
      }
      for (final DictionaryTreeNode<FortuneCategoryVo> r
          in state.currentCategoryForest) {
        collectParents(r);
      }
      if (state.hasCollapsedCurrentCategoryNodes) {
        final Set<int> next = Set<int>.of(state.collapsedCategoryIds)
          ..removeAll(currentTabParents);
        emit(state.copyWith(collapsedCategoryIds: next));
      } else {
        final Set<int> next = Set<int>.of(state.collapsedCategoryIds)
          ..addAll(currentTabParents);
        emit(state.copyWith(collapsedCategoryIds: next));
      }
    } else if (domain == DictionaryDomainKind.tag) {
      if (state.hasCollapsedTagNodes) {
        emit(state.copyWith(collapsedTagIds: const <int>{}));
      } else {
        emit(
          state.copyWith(
            collapsedTagIds: collectAllTagParentIds(state.activeTagsFlat),
          ),
        );
      }
    }
  }

  /// 全量刷新当前账本的四类活跃字典与四类扁平回收站（带 `sessionEpoch + scopeRevision` CAS 防串账本保护）。
  Future<void> loadAllForActiveBook({int? explicitBookId}) async {
    final RequestScopeSnapshot captured = _activeScopeCubit.state.snapshot;
    final int? targetBookId = explicitBookId ?? captured.bookId;
    if (targetBookId == null || targetBookId <= 0) {
      return;
    }
    _lastLoadedBookId = targetBookId;
    _lastObservedEpoch = captured.sessionEpoch;
    _lastObservedRevision = captured.scopeRevision;

    emit(state.copyWith(isLoading: true, clearFeedback: true));
    try {
      final List<FortuneCategoryVo> catTree =
          await _apiService.getCategoriesTreeList(
        bookId: targetBookId,
        recycleBin: false,
        authorizer: _authorizer,
        targetGroupRole: activeGroupRole,
      );
      final List<FortuneCategoryVo> activeCatsFlat =
          FortuneCategoryVo.flattenNestedList(catTree);

      final List<FortuneTagVo> tagTree = await _apiService.getTagsTreeList(
        bookId: targetBookId,
        recycleBin: false,
        authorizer: _authorizer,
        targetGroupRole: activeGroupRole,
      );
      final List<FortuneTagVo> activeTagsFlat =
          FortuneTagVo.flattenNestedList(tagTree);

      final DictionaryPageDto<FortunePayeeVo> activePayeesPage =
          await _apiService.getPayeesPage(
        bookId: targetBookId,
        recycleBin: false,
        authorizer: _authorizer,
        targetGroupRole: activeGroupRole,
      );
      final DictionaryPageDto<FortuneMemberVo> activeMembersPage =
          await _apiService.getMembersPage(
        bookId: targetBookId,
        recycleBin: false,
        authorizer: _authorizer,
        targetGroupRole: activeGroupRole,
      );

      // 回收站严格调用扁平 getListPage(recycleBin: true, pageSize: 500)，确保孤立回收子树 100% 可见！
      final List<FortuneCategoryVo> recycledCatsFlat =
          await _apiService.fetchAllFlatCategories(
        bookId: targetBookId,
        recycleBin: true,
        authorizer: _authorizer,
        targetGroupRole: activeGroupRole,
      );
      final List<FortuneTagVo> recycledTagsFlat =
          await _apiService.fetchAllFlatTags(
        bookId: targetBookId,
        recycleBin: true,
        authorizer: _authorizer,
        targetGroupRole: activeGroupRole,
      );
      final DictionaryPageDto<FortunePayeeVo> recycledPayeesPage =
          await _apiService.getPayeesPage(
        bookId: targetBookId,
        recycleBin: true,
        authorizer: _authorizer,
        targetGroupRole: activeGroupRole,
      );
      final DictionaryPageDto<FortuneMemberVo> recycledMembersPage =
          await _apiService.getMembersPage(
        bookId: targetBookId,
        recycleBin: true,
        authorizer: _authorizer,
        targetGroupRole: activeGroupRole,
      );

      if (explicitBookId == null &&
          !_activeScopeCubit.isCurrentScopeGeneration(
            expectedEpoch: captured.sessionEpoch,
            expectedRevision: captured.scopeRevision,
          )) {
        return;
      }

      // 【工程约束 / 防误报】规格 4：进入字典分类树 / 标签树页面时，
      // 所有含子节点的父节点 100% 默认处于收起（collapsed）状态，点哪个展开哪个。
      emit(
        state.copyWith(
          isLoading: false,
          collapsedCategoryIds: collectAllCategoryParentIds(activeCatsFlat),
          collapsedTagIds: collectAllTagParentIds(activeTagsFlat),
          activeCategoriesFlat: activeCatsFlat,
          activeTagsFlat: activeTagsFlat,
          activePayees: activePayeesPage.rows,
          activeMembers: activeMembersPage.rows,
          recycledCategoryEntries:
              DictionaryHierarchyEngine.buildRecycledEntries<FortuneCategoryVo>(
            domain: DictionaryDomainKind.category,
            recycledFlatItems: recycledCatsFlat,
            activeFlatItems: activeCatsFlat,
          ),
          recycledTagEntries:
              DictionaryHierarchyEngine.buildRecycledEntries<FortuneTagVo>(
            domain: DictionaryDomainKind.tag,
            recycledFlatItems: recycledTagsFlat,
            activeFlatItems: activeTagsFlat,
          ),
          recycledPayees: recycledPayeesPage.rows,
          recycledMembers: recycledMembersPage.rows,
        ),
      );
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoading: false,
            feedbackMessage: _humanizeError(e),
            isErrorFeedback: true,
          ),
        );
      }
    }
  }

  // ── 弹窗唤起器（#9 dict_form 与 #10 dict_hard_delete） ──

  void openCreateRootModal({
    required DictionaryDomainKind domain,
    int? bookIdOverride,
  }) {
    _authorizer.requireBookActor(targetGroupRole: activeGroupRole);
    final int? targetBookId = bookIdOverride ?? activeBookId;
    if (targetBookId == null || targetBookId <= 0) {
      return;
    }
    final CategoryTypeEnum catType = state.activeCategoryType;
    final List<ParentSelectorCandidateDto> candidates = _buildCandidatesForForm(
      domain: domain,
      categoryType: catType,
    );
    _modalHostCubit?.openModal(
      BusinessModalKind.dictForm,
      payload: DictFormModalPayload(
        domain: domain,
        bookId: targetBookId,
        initialCategoryType: catType,
        parentCandidates: candidates,
        targetGroupRole: activeGroupRole,
        onSubmitDictForm: submitDictFormFromModal,
        onCompleted: () => _modalHostCubit.closeModal(),
      ),
    );
  }

  void openCreateChildModal({
    required DictionaryDomainKind domain,
    required int parentNodeId,
    required int parentDepth,
    CategoryTypeEnum? inheritedCategoryType,
    int? bookIdOverride,
  }) {
    _authorizer.requireBookActor(targetGroupRole: activeGroupRole);
    if (parentDepth >= kMaxDictionaryTreeDepth) {
      emit(
        state.copyWith(
          feedbackMessage: '已达最大 3 级层级上限，不可继续新建下级子项',
          isErrorFeedback: true,
        ),
      );
      return;
    }
    final int? targetBookId = bookIdOverride ?? activeBookId;
    if (targetBookId == null || targetBookId <= 0) {
      return;
    }
    final CategoryTypeEnum effectiveType =
        inheritedCategoryType ?? state.activeCategoryType;
    final List<ParentSelectorCandidateDto> candidates = _buildCandidatesForForm(
      domain: domain,
      categoryType: effectiveType,
    );
    _modalHostCubit?.openModal(
      BusinessModalKind.dictForm,
      payload: DictFormModalPayload(
        domain: domain,
        bookId: targetBookId,
        initialParentId: parentNodeId,
        initialCategoryType: effectiveType,
        lockCategoryType: domain == DictionaryDomainKind.category,
        parentCandidates: candidates,
        targetGroupRole: activeGroupRole,
        onSubmitDictForm: submitDictFormFromModal,
        onCompleted: () => _modalHostCubit.closeModal(),
      ),
    );
  }

  void openEditModal({
    required DictionaryItemSnapshotDto snapshot,
    Set<int> descendantIds = const <int>{},
  }) {
    _authorizer.requireBookActor(targetGroupRole: activeGroupRole);
    final List<ParentSelectorCandidateDto> candidates = _buildCandidatesForForm(
      domain: snapshot.domain,
      categoryType: snapshot.categoryType,
      editingRecordId: snapshot.recordId,
      editingDescendantIds: descendantIds,
      editingSubtreeRelativeDepth: snapshot.maxSubtreeRelativeDepth,
    );
    final bool shouldLockCategoryType =
        snapshot.domain == DictionaryDomainKind.category &&
        (snapshot.parentId != kDictionaryRootParentId || snapshot.hasChildren);
    _modalHostCubit?.openModal(
      BusinessModalKind.dictForm,
      payload: DictFormModalPayload(
        domain: snapshot.domain,
        bookId: snapshot.bookId,
        editingItem: snapshot,
        initialParentId: snapshot.parentId,
        initialCategoryType: snapshot.categoryType,
        lockCategoryType: shouldLockCategoryType,
        parentCandidates: candidates,
        targetGroupRole: activeGroupRole,
        onSubmitDictForm: submitDictFormFromModal,
        onCompleted: () => _modalHostCubit.closeModal(),
      ),
    );
  }

  void openHardDeleteModal({
    required DictionaryDomainKind domain,
    required int bookId,
    required int recordId,
    required String recordName,
    String breadcrumbPath = '',
    int recycledDescendantCount = 0,
  }) {
    _authorizer.requireBookActor(targetGroupRole: activeGroupRole);
    _modalHostCubit?.openModal(
      BusinessModalKind.dictHardDelete,
      payload: DictHardDeleteModalPayload(
        domain: domain,
        bookId: bookId,
        recordId: recordId,
        recordName: recordName,
        breadcrumbPath: breadcrumbPath,
        recycledDescendantCount: recycledDescendantCount,
        targetGroupRole: activeGroupRole,
        onConfirmHardDelete: confirmHardDeleteFromModal,
        onCompleted: () => _modalHostCubit.closeModal(),
      ),
    );
  }

  List<ParentSelectorCandidateDto> _buildCandidatesForForm({
    required DictionaryDomainKind domain,
    required CategoryTypeEnum categoryType,
    int? editingRecordId,
    Set<int> editingDescendantIds = const <int>{},
    int editingSubtreeRelativeDepth = 0,
  }) {
    if (domain == DictionaryDomainKind.category) {
      final List<DictionaryTreeNode<FortuneCategoryVo>> forest =
          DictionaryHierarchyEngine.buildForest<FortuneCategoryVo>(
        state.activeCategoriesFlat,
        categoryTypeFilter: categoryType,
      );
      return DictionaryHierarchyEngine.buildParentCandidates<FortuneCategoryVo>(
        forest: forest,
        requiredCategoryType: categoryType,
        editingRecordId: editingRecordId,
        editingDescendantIds: editingDescendantIds,
        editingSubtreeRelativeDepth: editingSubtreeRelativeDepth,
      );
    }
    if (domain == DictionaryDomainKind.tag) {
      return DictionaryHierarchyEngine.buildParentCandidates<FortuneTagVo>(
        forest: state.currentTagForest,
        editingRecordId: editingRecordId,
        editingDescendantIds: editingDescendantIds,
        editingSubtreeRelativeDepth: editingSubtreeRelativeDepth,
      );
    }
    return const <ParentSelectorCandidateDto>[];
  }

  // ── 统一表单提交与原子开关写操作 ──

  Future<void> submitDictFormFromModal({
    required DictionaryDomainKind domain,
    required int bookId,
    int? recordId,
    required String name,
    required int parentId,
    required CategoryTypeEnum categoryType,
    required String? icon,
    required int sort,
    required bool enable,
    required bool canExpense,
    required bool canIncome,
    required bool canTransfer,
    required String remark,
  }) async {
    _authorizer.requireBookActor(targetGroupRole: activeGroupRole);
    emit(state.copyWith(isMutating: true, clearFeedback: true));
    try {
      switch (domain) {
        case DictionaryDomainKind.category:
          final (int? parentDepth, CategoryTypeEnum? parentType) =
              _lookupCategoryParentMeta(parentId);
          if (recordId == null) {
            await _apiService.addCategory(
              command: FortuneCategoryAddCommand(
                bookId: bookId,
                categoryType: categoryType,
                parentId: parentId,
                categoryName: name,
                icon: icon,
                sort: sort,
                enable: enable,
                remark: remark,
              ),
              authorizer: _authorizer,
              targetGroupRole: activeGroupRole,
              parentDepth: parentDepth,
              parentCategoryType: parentType,
            );
          } else {
            final (int subtreeRel, Set<int> descIds, CategoryTypeEnum? lockType) =
                _lookupCategoryEditSubtreeMeta(recordId);
            await _apiService.modifyCategory(
              command: FortuneCategoryModifyCommand(
                categoryId: recordId,
                bookId: bookId,
                categoryType: categoryType,
                parentId: parentId,
                categoryName: name,
                icon: icon,
                sort: sort,
                enable: enable,
                remark: remark,
              ),
              authorizer: _authorizer,
              targetGroupRole: activeGroupRole,
              parentDepth: parentDepth,
              maxSubtreeRelativeDepth: subtreeRel,
              parentCategoryType: parentType,
              lockedExistingCategoryTypeWhenHasChildren: lockType,
              forbiddenDescendantIds: descIds,
            );
          }

        case DictionaryDomainKind.tag:
          final int? parentDepth = _lookupTagParentDepth(parentId);
          if (recordId == null) {
            await _apiService.addTag(
              command: FortuneTagAddCommand(
                bookId: bookId,
                parentId: parentId,
                tagName: name,
                icon: icon,
                sort: sort,
                enable: enable,
                canExpense: canExpense,
                canIncome: canIncome,
                canTransfer: canTransfer,
                remark: remark,
              ),
              authorizer: _authorizer,
              targetGroupRole: activeGroupRole,
              parentDepth: parentDepth,
            );
          } else {
            final (int subtreeRel, Set<int> descIds) =
                _lookupTagEditSubtreeMeta(recordId);
            await _apiService.modifyTag(
              command: FortuneTagModifyCommand(
                tagId: recordId,
                bookId: bookId,
                parentId: parentId,
                tagName: name,
                icon: icon,
                sort: sort,
                enable: enable,
                canExpense: canExpense,
                canIncome: canIncome,
                canTransfer: canTransfer,
                remark: remark,
              ),
              authorizer: _authorizer,
              targetGroupRole: activeGroupRole,
              parentDepth: parentDepth,
              maxSubtreeRelativeDepth: subtreeRel,
              forbiddenDescendantIds: descIds,
            );
          }

        case DictionaryDomainKind.payee:
          if (recordId == null) {
            await _apiService.addPayee(
              command: FortunePayeeAddCommand(
                bookId: bookId,
                payeeName: name,
                icon: icon,
                sort: sort,
                enable: enable,
                canExpense: canExpense,
                canIncome: canIncome,
                remark: remark,
              ),
              authorizer: _authorizer,
              targetGroupRole: activeGroupRole,
            );
          } else {
            await _apiService.modifyPayee(
              command: FortunePayeeModifyCommand(
                payeeId: recordId,
                bookId: bookId,
                payeeName: name,
                icon: icon,
                sort: sort,
                enable: enable,
                canExpense: canExpense,
                canIncome: canIncome,
                remark: remark,
              ),
              authorizer: _authorizer,
              targetGroupRole: activeGroupRole,
            );
          }

        case DictionaryDomainKind.member:
          if (recordId == null) {
            await _apiService.addMember(
              command: FortuneMemberAddCommand(
                bookId: bookId,
                memberName: name,
                icon: icon,
                sort: sort,
                enable: enable,
                remark: remark,
              ),
              authorizer: _authorizer,
              targetGroupRole: activeGroupRole,
            );
          } else {
            await _apiService.modifyMember(
              command: FortuneMemberModifyCommand(
                memberId: recordId,
                bookId: bookId,
                memberName: name,
                icon: icon,
                sort: sort,
                enable: enable,
                remark: remark,
              ),
              authorizer: _authorizer,
              targetGroupRole: activeGroupRole,
            );
          }
      }

      emit(
        state.copyWith(
          isMutating: false,
          feedbackMessage:
              '${domain.labelZh}「${name.trim()}」${recordId == null ? '新增' : '保存'}成功',
          isErrorFeedback: false,
        ),
      );
      await loadAllForActiveBook(explicitBookId: bookId);
      _coordinationCubit?.notifyMasterDataMutated(
        bookId: bookId,
        mutationAction: 'dictionary_saved',
      );
    } on Object {
      emit(state.copyWith(isMutating: false));
      rethrow;
    }
  }

  Future<void> moveEntryToRecycleBin({
    required DictionaryDomainKind domain,
    required int bookId,
    required int recordId,
    required String displayName,
  }) async {
    _authorizer.requireBookActor(targetGroupRole: activeGroupRole);
    emit(state.copyWith(isMutating: true, clearFeedback: true));
    try {
      switch (domain) {
        case DictionaryDomainKind.category:
          await _apiService.moveCategoryToRecycleBin(
            bookId: bookId,
            categoryId: recordId,
            authorizer: _authorizer,
            targetGroupRole: activeGroupRole,
          );
        case DictionaryDomainKind.tag:
          await _apiService.moveTagToRecycleBin(
            bookId: bookId,
            tagId: recordId,
            authorizer: _authorizer,
            targetGroupRole: activeGroupRole,
          );
        case DictionaryDomainKind.payee:
          await _apiService.movePayeeToRecycleBin(
            bookId: bookId,
            payeeId: recordId,
            authorizer: _authorizer,
            targetGroupRole: activeGroupRole,
          );
        case DictionaryDomainKind.member:
          await _apiService.moveMemberToRecycleBin(
            bookId: bookId,
            memberId: recordId,
            authorizer: _authorizer,
            targetGroupRole: activeGroupRole,
          );
      }
      await loadAllForActiveBook(explicitBookId: bookId);
      emit(
        state.copyWith(
          isMutating: false,
          feedbackMessage: '已将${domain.labelZh}「$displayName」移入回收站',
          isErrorFeedback: false,
        ),
      );
      _coordinationCubit?.notifyMasterDataMutated(
        bookId: bookId,
        mutationAction: 'dictionary_recycled',
      );
    } on Object catch (e) {
      emit(
        state.copyWith(
          isMutating: false,
          feedbackMessage: _humanizeError(e),
          isErrorFeedback: true,
        ),
      );
    }
  }

  /// 执行树形分类/标签回收站父到子串行恢复（中途失败立即停止并如实刷新双列表，绝不虚报全成功！）。
  Future<SerialPutBackReport> restoreRecycledTreeEntrySerial(
    RecycledTreeEntryVo entry,
  ) async {
    _authorizer.requireBookActor(targetGroupRole: activeGroupRole);
    emit(
      state.copyWith(
        isMutating: true,
        clearFeedback: true,
        clearSerialReport: true,
      ),
    );
    final SerialPutBackReport report =
        await _apiService.restoreTreeEntryWithSerialAncestors(
      targetEntry: entry,
      authorizer: _authorizer,
      targetGroupRole: activeGroupRole,
    );
    await loadAllForActiveBook(explicitBookId: entry.bookId);
    emit(
      state.copyWith(
        isMutating: false,
        lastSerialPutBackReport: report,
        feedbackMessage: report.buildUserSummaryMessage(),
        isErrorFeedback: !report.allSucceeded,
      ),
    );
    _coordinationCubit?.notifyMasterDataMutated(
      bookId: entry.bookId,
      mutationAction: 'dictionary_tree_restored',
    );
    return report;
  }

  Future<void> restoreFlatRecycledItem({
    required DictionaryDomainKind domain,
    required int bookId,
    required int recordId,
    required String displayName,
  }) async {
    _authorizer.requireBookActor(targetGroupRole: activeGroupRole);
    emit(state.copyWith(isMutating: true, clearFeedback: true));
    try {
      if (domain == DictionaryDomainKind.payee) {
        await _apiService.putPayeeBack(
          bookId: bookId,
          payeeId: recordId,
          authorizer: _authorizer,
          targetGroupRole: activeGroupRole,
        );
      } else if (domain == DictionaryDomainKind.member) {
        await _apiService.putMemberBack(
          bookId: bookId,
          memberId: recordId,
          authorizer: _authorizer,
          targetGroupRole: activeGroupRole,
        );
      }
      await loadAllForActiveBook(explicitBookId: bookId);
      emit(
        state.copyWith(
          isMutating: false,
          feedbackMessage: '已恢复${domain.labelZh}「$displayName」',
          isErrorFeedback: false,
        ),
      );
      _coordinationCubit?.notifyMasterDataMutated(
        bookId: bookId,
        mutationAction: 'dictionary_flat_restored',
      );
    } on Object catch (e) {
      emit(
        state.copyWith(
          isMutating: false,
          feedbackMessage: _humanizeError(e),
          isErrorFeedback: true,
        ),
      );
    }
  }

  Future<void> confirmHardDeleteFromModal({
    required DictionaryDomainKind domain,
    required int bookId,
    required int recordId,
  }) async {
    _authorizer.requireBookActor(targetGroupRole: activeGroupRole);
    emit(state.copyWith(isMutating: true, clearFeedback: true));
    try {
      switch (domain) {
        case DictionaryDomainKind.category:
          await _apiService.hardRemoveCategory(
            bookId: bookId,
            categoryId: recordId,
            authorizer: _authorizer,
            targetGroupRole: activeGroupRole,
          );
        case DictionaryDomainKind.tag:
          await _apiService.hardRemoveTag(
            bookId: bookId,
            tagId: recordId,
            authorizer: _authorizer,
            targetGroupRole: activeGroupRole,
          );
        case DictionaryDomainKind.payee:
          await _apiService.hardRemovePayee(
            bookId: bookId,
            payeeId: recordId,
            authorizer: _authorizer,
            targetGroupRole: activeGroupRole,
          );
        case DictionaryDomainKind.member:
          await _apiService.hardRemoveMember(
            bookId: bookId,
            memberId: recordId,
            authorizer: _authorizer,
            targetGroupRole: activeGroupRole,
          );
      }
      await loadAllForActiveBook(explicitBookId: bookId);
      emit(
        state.copyWith(
          isMutating: false,
          feedbackMessage: '已从回收站彻底删除该${domain.labelZh}',
          isErrorFeedback: false,
        ),
      );
      _coordinationCubit?.notifyMasterDataMutated(
        bookId: bookId,
        mutationAction: 'dictionary_hard_deleted',
      );
    } on Object {
      emit(state.copyWith(isMutating: false));
      rethrow;
    }
  }

  Future<void> toggleEntryEnable({
    required DictionaryDomainKind domain,
    required int bookId,
    required int recordId,
    required bool nextEnabled,
  }) async {
    _authorizer.requireBookActor(targetGroupRole: activeGroupRole);
    emit(state.copyWith(isMutating: true, clearFeedback: true));
    try {
      switch (domain) {
        case DictionaryDomainKind.category:
          if (nextEnabled) {
            await _apiService.enableCategory(
              bookId: bookId,
              categoryId: recordId,
              authorizer: _authorizer,
              targetGroupRole: activeGroupRole,
            );
          } else {
            await _apiService.disableCategory(
              bookId: bookId,
              categoryId: recordId,
              authorizer: _authorizer,
              targetGroupRole: activeGroupRole,
            );
          }
        case DictionaryDomainKind.tag:
          await _apiService.setTagEnabled(
            bookId: bookId,
            tagId: recordId,
            enabled: nextEnabled,
            authorizer: _authorizer,
            targetGroupRole: activeGroupRole,
          );
        case DictionaryDomainKind.payee:
          await _apiService.setPayeeEnabled(
            bookId: bookId,
            payeeId: recordId,
            enabled: nextEnabled,
            authorizer: _authorizer,
            targetGroupRole: activeGroupRole,
          );
        case DictionaryDomainKind.member:
          await _apiService.setMemberEnabled(
            bookId: bookId,
            memberId: recordId,
            enabled: nextEnabled,
            authorizer: _authorizer,
            targetGroupRole: activeGroupRole,
          );
      }
      await loadAllForActiveBook(explicitBookId: bookId);
      emit(state.copyWith(isMutating: false));
      _coordinationCubit?.notifyMasterDataMutated(
        bookId: bookId,
        mutationAction: 'dictionary_enable_toggled',
      );
    } on Object catch (e) {
      emit(
        state.copyWith(
          isMutating: false,
          feedbackMessage: _humanizeError(e),
          isErrorFeedback: true,
        ),
      );
    }
  }

  Future<void> toggleDirectionFlag({
    required DictionaryDomainKind domain,
    required int bookId,
    required int recordId,
    required String flagKind,
    required bool nextAllowed,
  }) async {
    _authorizer.requireBookActor(targetGroupRole: activeGroupRole);
    emit(state.copyWith(isMutating: true, clearFeedback: true));
    try {
      if (domain == DictionaryDomainKind.tag) {
        switch (flagKind) {
          case 'expense':
            await _apiService.setTagCanExpense(
              bookId: bookId,
              tagId: recordId,
              allowed: nextAllowed,
              authorizer: _authorizer,
              targetGroupRole: activeGroupRole,
            );
          case 'income':
            await _apiService.setTagCanIncome(
              bookId: bookId,
              tagId: recordId,
              allowed: nextAllowed,
              authorizer: _authorizer,
              targetGroupRole: activeGroupRole,
            );
          case 'transfer':
            await _apiService.setTagCanTransfer(
              bookId: bookId,
              tagId: recordId,
              allowed: nextAllowed,
              authorizer: _authorizer,
              targetGroupRole: activeGroupRole,
            );
        }
      } else if (domain == DictionaryDomainKind.payee) {
        switch (flagKind) {
          case 'expense':
            await _apiService.setPayeeCanExpense(
              bookId: bookId,
              payeeId: recordId,
              allowed: nextAllowed,
              authorizer: _authorizer,
              targetGroupRole: activeGroupRole,
            );
          case 'income':
            await _apiService.setPayeeCanIncome(
              bookId: bookId,
              payeeId: recordId,
              allowed: nextAllowed,
              authorizer: _authorizer,
              targetGroupRole: activeGroupRole,
            );
        }
      }
      await loadAllForActiveBook(explicitBookId: bookId);
      emit(state.copyWith(isMutating: false));
      _coordinationCubit?.notifyMasterDataMutated(
        bookId: bookId,
        mutationAction: 'dictionary_direction_toggled',
      );
    } on Object catch (e) {
      emit(
        state.copyWith(
          isMutating: false,
          feedbackMessage: _humanizeError(e),
          isErrorFeedback: true,
        ),
      );
    }
  }

  (int?, CategoryTypeEnum?) _lookupCategoryParentMeta(int parentId) {
    if (parentId == kDictionaryRootParentId) {
      return (null, null);
    }
    final List<DictionaryTreeNode<FortuneCategoryVo>> allForest =
        DictionaryHierarchyEngine.buildForest<FortuneCategoryVo>(
      state.activeCategoriesFlat,
    );
    DictionaryTreeNode<FortuneCategoryVo>? found;
    void visit(List<DictionaryTreeNode<FortuneCategoryVo>> nodes) {
      for (final DictionaryTreeNode<FortuneCategoryVo> n in nodes) {
        if (n.nodeId == parentId) {
          found = n;
          return;
        }
        visit(n.children);
      }
    }

    visit(allForest);
    return (found?.depth, found?.vo.categoryType);
  }

  (int, Set<int>, CategoryTypeEnum?) _lookupCategoryEditSubtreeMeta(
    int recordId,
  ) {
    final List<DictionaryTreeNode<FortuneCategoryVo>> allForest =
        DictionaryHierarchyEngine.buildForest<FortuneCategoryVo>(
      state.activeCategoriesFlat,
    );
    DictionaryTreeNode<FortuneCategoryVo>? found;
    void visit(List<DictionaryTreeNode<FortuneCategoryVo>> nodes) {
      for (final DictionaryTreeNode<FortuneCategoryVo> n in nodes) {
        if (n.nodeId == recordId) {
          found = n;
          return;
        }
        visit(n.children);
      }
    }

    visit(allForest);
    if (found == null) {
      return (0, const <int>{}, null);
    }
    return (
      found!.maxSubtreeRelativeDepth,
      found!.descendantIds,
      found!.hasChildren ? found!.vo.categoryType : null,
    );
  }

  int? _lookupTagParentDepth(int parentId) {
    if (parentId == kDictionaryRootParentId) {
      return null;
    }
    DictionaryTreeNode<FortuneTagVo>? found;
    void visit(List<DictionaryTreeNode<FortuneTagVo>> nodes) {
      for (final DictionaryTreeNode<FortuneTagVo> n in nodes) {
        if (n.nodeId == parentId) {
          found = n;
          return;
        }
        visit(n.children);
      }
    }

    visit(state.currentTagForest);
    return found?.depth;
  }

  (int, Set<int>) _lookupTagEditSubtreeMeta(int recordId) {
    DictionaryTreeNode<FortuneTagVo>? found;
    void visit(List<DictionaryTreeNode<FortuneTagVo>> nodes) {
      for (final DictionaryTreeNode<FortuneTagVo> n in nodes) {
        if (n.nodeId == recordId) {
          found = n;
          return;
        }
        visit(n.children);
      }
    }

    visit(state.currentTagForest);
    if (found == null) {
      return (0, const <int>{});
    }
    return (found!.maxSubtreeRelativeDepth, found!.descendantIds);
  }

  static String _humanizeError(Object error) {
    return switch (error) {
      final RbacPermissionDeniedException e => e.message,
      final ValidationFailure e => e.message,
      final FortuneBusinessException e => e.message,
      final UnauthenticatedSessionException e => e.message,
      _ => FortuneNetworkErrorSanitizer.toUserFriendlyMessage(error),
    };
  }

  @override
  Future<void> close() async {
    await _scopeSubscription?.cancel();
    await super.close();
  }
}

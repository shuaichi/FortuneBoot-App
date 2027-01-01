import 'dart:async';
import 'dart:typed_data';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/components/masked_toast_overlay.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/goods_keeper/data/goods_keeper_models_and_service.dart';
import 'package:meta/meta.dart';

/// 旧 `db214a9` 节点不支持 P3 原子递增时的标准引导文案（对齐《卷 A-02 §4.1 #3》与《卷 C-01 §7.4 图 7D》）。
const String kLegacyGoodsAtomicIncrementUnsupportedGuideZh =
    '当前旧版服务端不支持原子 +1，为防并发覆盖附件与次数，请升级服务端或进入详情页核对总次数后保存';

/// 归物新建/编辑表单草稿状态。
@immutable
class GoodsKeeperFormDraft extends Equatable {
  const GoodsKeeperFormDraft({
    this.isOpen = false,
    this.isModify = false,
    this.editingGoodsKeeperId,
    this.goodsName = '',
    this.categoryId,
    this.tagId,
    this.priceText = '',
    this.purchaseDate = '',
    this.warrantyDate = '',
    this.useByTimes = false,
    this.usageNumText = '0',
    this.status = GoodsKeeperStatusEnum.active,
    this.retiredDate = '',
    this.soldPriceText = '',
    this.remark = '',
    this.isLoadingAttachments = false,
    this.existingAttachments = const <ManagedExistingAttachment>[],
    this.newAttachments = const <PickedAttachmentDescriptor>[],
    this.validationError,
  });

  static const GoodsKeeperFormDraft closed = GoodsKeeperFormDraft();

  final bool isOpen;
  final bool isModify;
  final int? editingGoodsKeeperId;
  final String goodsName;
  final int? categoryId;
  final int? tagId;
  final String priceText;
  final String purchaseDate;
  final String warrantyDate;
  final bool useByTimes;
  final String usageNumText;
  final GoodsKeeperStatusEnum status;
  final String retiredDate;
  final String soldPriceText;
  final String remark;
  final bool isLoadingAttachments;
  final List<ManagedExistingAttachment> existingAttachments;
  final List<PickedAttachmentDescriptor> newAttachments;
  final String? validationError;

  bool get hasPendingRemovedExistingAttachments => existingAttachments.any(
        (ManagedExistingAttachment e) => e.markedForRemoval,
      );

  int get retainedExistingCount => existingAttachments
      .where((ManagedExistingAttachment e) => !e.markedForRemoval)
      .length;

  int get totalEffectiveAttachmentCount =>
      retainedExistingCount + newAttachments.length;

  GoodsKeeperFormDraft copyWith({
    bool? isOpen,
    bool? isModify,
    int? editingGoodsKeeperId,
    bool clearEditingId = false,
    String? goodsName,
    int? categoryId,
    bool clearCategoryId = false,
    int? tagId,
    bool clearTagId = false,
    String? priceText,
    String? purchaseDate,
    String? warrantyDate,
    bool? useByTimes,
    String? usageNumText,
    GoodsKeeperStatusEnum? status,
    String? retiredDate,
    String? soldPriceText,
    String? remark,
    bool? isLoadingAttachments,
    List<ManagedExistingAttachment>? existingAttachments,
    List<PickedAttachmentDescriptor>? newAttachments,
    String? validationError,
    bool clearValidationError = false,
  }) {
    return GoodsKeeperFormDraft(
      isOpen: isOpen ?? this.isOpen,
      isModify: isModify ?? this.isModify,
      editingGoodsKeeperId: clearEditingId
          ? null
          : (editingGoodsKeeperId ?? this.editingGoodsKeeperId),
      goodsName: goodsName ?? this.goodsName,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      tagId: clearTagId ? null : (tagId ?? this.tagId),
      priceText: priceText ?? this.priceText,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      warrantyDate: warrantyDate ?? this.warrantyDate,
      useByTimes: useByTimes ?? this.useByTimes,
      usageNumText: usageNumText ?? this.usageNumText,
      status: status ?? this.status,
      retiredDate: retiredDate ?? this.retiredDate,
      soldPriceText: soldPriceText ?? this.soldPriceText,
      remark: remark ?? this.remark,
      isLoadingAttachments: isLoadingAttachments ?? this.isLoadingAttachments,
      existingAttachments: existingAttachments ?? this.existingAttachments,
      newAttachments: newAttachments ?? this.newAttachments,
      validationError:
          clearValidationError ? null : (validationError ?? this.validationError),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isOpen,
        isModify,
        editingGoodsKeeperId,
        goodsName,
        categoryId,
        tagId,
        priceText,
        purchaseDate,
        warrantyDate,
        useByTimes,
        usageNumText,
        status,
        retiredDate,
        soldPriceText,
        remark,
        isLoadingAttachments,
        existingAttachments,
        newAttachments,
        validationError,
      ];
}

/// 归物工作台完整状态。
@immutable
class GoodsKeeperState extends Equatable {
  GoodsKeeperState({
    this.isLoading = false,
    this.isSubmitting = false,
    FortuneGoodsKeeperStatisticsVo? statistics,
    List<FortuneGoodsKeeperVo> items = const <FortuneGoodsKeeperVo>[],
    this.totalCount = 0,
    this.pageNum = 1,
    this.pageSize = 20,
    this.searchKeyword = '',
    this.statusFilter,
    this.categoryIdFilter,
    this.tagIdFilter,
    List<FilterDictionaryOptionDto> expenseCategories =
        const <FilterDictionaryOptionDto>[],
    List<FilterDictionaryOptionDto> enabledTags =
        const <FilterDictionaryOptionDto>[],
    Set<int> incrementingKeeperIds = const <int>{},
    this.atomicIncrementSupported = true,
    this.pendingDeleteConfirmKeeperId,
    this.form = GoodsKeeperFormDraft.closed,
    this.bannerMessage,
    this.isBannerError = false,
  })  : statistics = statistics ?? FortuneGoodsKeeperStatisticsVo.zero,
        items = List<FortuneGoodsKeeperVo>.unmodifiable(items),
        expenseCategories =
            List<FilterDictionaryOptionDto>.unmodifiable(expenseCategories),
        enabledTags = List<FilterDictionaryOptionDto>.unmodifiable(enabledTags),
        incrementingKeeperIds = Set<int>.unmodifiable(incrementingKeeperIds);

  final bool isLoading;
  final bool isSubmitting;
  final FortuneGoodsKeeperStatisticsVo statistics;
  final List<FortuneGoodsKeeperVo> items;
  final int totalCount;
  final int pageNum;
  final int pageSize;
  final String searchKeyword;
  final GoodsKeeperStatusEnum? statusFilter;
  final int? categoryIdFilter;
  final int? tagIdFilter;
  final List<FilterDictionaryOptionDto> expenseCategories;
  final List<FilterDictionaryOptionDto> enabledTags;
  final Set<int> incrementingKeeperIds;

  /// 当前连接节点是否支持 Compat P3 `PATCH /incrementUsage` 原子递增（旧 `db214a9` 恒为 `false`）。
  final bool atomicIncrementSupported;

  final int? pendingDeleteConfirmKeeperId;
  final GoodsKeeperFormDraft form;
  final String? bannerMessage;
  final bool isBannerError;

  bool get hasActiveLocalFilter =>
      statusFilter != null || categoryIdFilter != null || tagIdFilter != null;

  bool get hasMoreServerPages =>
      !hasActiveLocalFilter && items.length < totalCount;

  GoodsKeeperState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    FortuneGoodsKeeperStatisticsVo? statistics,
    List<FortuneGoodsKeeperVo>? items,
    int? totalCount,
    int? pageNum,
    int? pageSize,
    String? searchKeyword,
    GoodsKeeperStatusEnum? statusFilter,
    bool clearStatusFilter = false,
    int? categoryIdFilter,
    bool clearCategoryIdFilter = false,
    int? tagIdFilter,
    bool clearTagIdFilter = false,
    List<FilterDictionaryOptionDto>? expenseCategories,
    List<FilterDictionaryOptionDto>? enabledTags,
    Set<int>? incrementingKeeperIds,
    bool? atomicIncrementSupported,
    int? pendingDeleteConfirmKeeperId,
    bool clearPendingDeleteConfirm = false,
    GoodsKeeperFormDraft? form,
    String? bannerMessage,
    bool clearBannerMessage = false,
    bool? isBannerError,
  }) {
    return GoodsKeeperState(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      statistics: statistics ?? this.statistics,
      items: items ?? this.items,
      totalCount: totalCount ?? this.totalCount,
      pageNum: pageNum ?? this.pageNum,
      pageSize: pageSize ?? this.pageSize,
      searchKeyword: searchKeyword ?? this.searchKeyword,
      statusFilter:
          clearStatusFilter ? null : (statusFilter ?? this.statusFilter),
      categoryIdFilter: clearCategoryIdFilter
          ? null
          : (categoryIdFilter ?? this.categoryIdFilter),
      tagIdFilter: clearTagIdFilter ? null : (tagIdFilter ?? this.tagIdFilter),
      expenseCategories: expenseCategories ?? this.expenseCategories,
      enabledTags: enabledTags ?? this.enabledTags,
      incrementingKeeperIds:
          incrementingKeeperIds ?? this.incrementingKeeperIds,
      atomicIncrementSupported:
          atomicIncrementSupported ?? this.atomicIncrementSupported,
      pendingDeleteConfirmKeeperId: clearPendingDeleteConfirm
          ? null
          : (pendingDeleteConfirmKeeperId ?? this.pendingDeleteConfirmKeeperId),
      form: form ?? this.form,
      bannerMessage:
          clearBannerMessage ? null : (bannerMessage ?? this.bannerMessage),
      isBannerError: isBannerError ?? this.isBannerError,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isLoading,
        isSubmitting,
        statistics,
        items,
        totalCount,
        pageNum,
        pageSize,
        searchKeyword,
        statusFilter,
        categoryIdFilter,
        tagIdFilter,
        expenseCategories,
        enabledTags,
        incrementingKeeperIds,
        atomicIncrementSupported,
        pendingDeleteConfirmKeeperId,
        form,
        bannerMessage,
        isBannerError,
      ];
}

/// `L2` 归物与折旧资产管理状态协调器（View 4.4 · 闭合门禁 `G-M5-01`）。
class GoodsKeeperCubit extends Cubit<GoodsKeeperState> {
  GoodsKeeperCubit({
    required GoodsKeeperApiService apiService,
    required ActiveScopeCubit activeScopeCubit,
    BookFilterDictionariesLookupPort? dictionariesLookupPort,
    FilePickerPort? filePickerPort,
    DocumentExportPort? documentExportPort,
    ImageSavePort? imageSavePort,
    BusinessModalHostCubit? modalHostCubit,
    MaskedToastController? toastController,
    ServerNodeBaselineInfo Function()? nodeBaselineProvider,
    DateTime Function()? utcNowProvider,
  })  : _apiService = apiService,
        _activeScopeCubit = activeScopeCubit,
        _dictionariesLookupPort = dictionariesLookupPort,
        _filePickerPort = filePickerPort,
        _documentExportPort = documentExportPort,
        _imageSavePort = imageSavePort,
        _modalHostCubit = modalHostCubit,
        _toastController = toastController,
        _nodeBaselineProvider =
            nodeBaselineProvider ?? ServerNodeBaselineInfo.modernFreeze,
        _utcNowProvider = utcNowProvider ?? (() => DateTime.now().toUtc()),
        super(
          GoodsKeeperState(
            atomicIncrementSupported: (nodeBaselineProvider ??
                    ServerNodeBaselineInfo.modernFreeze)()
                .supportsGoodsAtomicUsageIncrement,
          ),
        ) {
    _scopeSub = _activeScopeCubit.stream.listen(_onScopeChanged);
  }

  final GoodsKeeperApiService _apiService;
  final ActiveScopeCubit _activeScopeCubit;
  final BookFilterDictionariesLookupPort? _dictionariesLookupPort;
  final FilePickerPort? _filePickerPort;
  final DocumentExportPort? _documentExportPort;
  final ImageSavePort? _imageSavePort;
  final BusinessModalHostCubit? _modalHostCubit;
  final MaskedToastController? _toastController;
  final ServerNodeBaselineInfo Function() _nodeBaselineProvider;
  final DateTime Function() _utcNowProvider;

  static const MultipartAttachmentReassembler _reassembler =
      MultipartAttachmentReassembler();

  /// 按 `goodsKeeperId` 键控的单飞串行队列（并发连点时有序逐笔原子提交，0 丢数、0 触碰附件表）。
  final Map<int, AsyncMutex> _incrementMutexByKeeperId = <int, AsyncMutex>{};
  final Map<int, int> _pendingIncrementDepthByKeeperId = <int, int>{};

  /// 已由 HTTP `404/405` 或业务码 `104` 动态探明不支持 Compat P3 的服务端 `serverId` 集合。
  final Set<String> _dynamicallyDisabledAtomicServerIds = <String>{};

  StreamSubscription<ActiveScopeState>? _scopeSub;
  Timer? _searchDebounceTimer;
  int? _lastLoadedBookId;
  int _lastLoadedScopeRevision = -1;

  bool get isVisitorReadOnly =>
      _activeScopeCubit.state.groupRole == GroupRole.visitor;

  String get currentServerTodayYmd {
    final String tz = _activeScopeCubit.state.snapshot.serverTimezone;
    final String formatted = ServerClockFormatter.formatNowInServerTimezone(
      serverTimezone: tz,
      utcInstantOverride: _utcNowProvider(),
    );
    return formatted.substring(0, 10);
  }

  String get currentCurrencyPrefix => resolveGoodsCurrencyPrefix(
        _activeScopeCubit.state.snapshot.baseCurrency,
      );

  bool _computeEffectiveAtomicSupport() {
    final ServerNodeBaselineInfo baseline = _nodeBaselineProvider();
    if (!baseline.supportsGoodsAtomicUsageIncrement) {
      return false;
    }
    final String serverId = _activeScopeCubit.state.snapshot.serverId.trim();
    if (serverId.isNotEmpty &&
        _dynamicallyDisabledAtomicServerIds.contains(serverId)) {
      return false;
    }
    if (_dynamicallyDisabledAtomicServerIds.contains('__active_default__')) {
      return false;
    }
    return true;
  }

  /// 当外层节点探测基线切换（例如测试/重连切换至旧 `db214a9` 节点）时主动同步能力位。
  void syncNodeBaselineCapability() {
    final bool supported = _computeEffectiveAtomicSupport();
    if (state.atomicIncrementSupported != supported) {
      emit(
        state.copyWith(
          atomicIncrementSupported: supported,
          bannerMessage:
              supported ? null : kLegacyGoodsAtomicIncrementUnsupportedGuideZh,
          clearBannerMessage: supported,
          isBannerError: !supported,
        ),
      );
    }
  }

  void _onScopeChanged(ActiveScopeState nextScope) {
    final int? bookId = nextScope.snapshot.bookId;
    final int rev = nextScope.snapshot.scopeRevision;
    final bool supported = _computeEffectiveAtomicSupport();
    if (bookId == null || bookId <= 0) {
      _lastLoadedBookId = null;
      _lastLoadedScopeRevision = rev;
      emit(
        GoodsKeeperState(
          atomicIncrementSupported: supported,
        ),
      );
      return;
    }
    if (_lastLoadedBookId != bookId || _lastLoadedScopeRevision != rev) {
      _lastLoadedBookId = bookId;
      _lastLoadedScopeRevision = rev;
      unawaited(loadWorkspace(resetForm: true));
    }
  }

  /// 加载顶部独立统计、归物列表与当前账本支出分类/标签字典。
  Future<void> loadWorkspace({bool resetForm = false}) async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    final int? bookId = scope.snapshot.bookId;
    final bool supported = _computeEffectiveAtomicSupport();
    if (bookId == null || bookId <= 0) {
      emit(
        state.copyWith(
          isLoading: false,
          atomicIncrementSupported: supported,
        ),
      );
      return;
    }

    _lastLoadedBookId = bookId;
    _lastLoadedScopeRevision = scope.snapshot.scopeRevision;
    emit(
      state.copyWith(
        isLoading: true,
        atomicIncrementSupported: supported,
        form: resetForm ? GoodsKeeperFormDraft.closed : state.form,
        clearPendingDeleteConfirm: true,
        clearBannerMessage: true,
      ),
    );

    final OrthogonalRbacAuthorizer authorizer = scope.authorizer;
    final GroupRole? role = scope.groupRole;

    try {
      // 并行预热字典（若注入了 L3 BookFilterDictionariesLookupPort）
      List<FilterDictionaryOptionDto> expenseCats = state.expenseCategories;
      List<FilterDictionaryOptionDto> tags = state.enabledTags;
      if (_dictionariesLookupPort != null) {
        try {
          final BookFilterDictionariesSnapshot dictSnap =
              await _dictionariesLookupPort.fetchBookFilterDictionaries(
            bookId: bookId,
            authorizer: authorizer,
            targetGroupRole: role,
          );
          expenseCats = dictSnap.categories
              .where(
                (FilterDictionaryOptionDto c) =>
                    c.enable &&
                    (c.categoryType == null ||
                        c.categoryType == CategoryTypeEnum.expense),
              )
              .toList(growable: false);
          tags = dictSnap.tags
              .where((FilterDictionaryOptionDto t) => t.enable)
              .toList(growable: false);
        } on Object {
          // 字典预热降级不阻断主列表与顶部统计渲染
        }
      }

      final Future<FortuneGoodsKeeperStatisticsVo> statsFuture =
          _apiService.getGoodsKeeperStatistics(
        bookId: bookId,
        authorizer: authorizer,
        targetGroupRole: role,
      )..ignore();

      List<FortuneGoodsKeeperVo> resolvedItems;
      int resolvedTotal;

      if (state.hasActiveLocalFilter) {
        final List<FortuneGoodsKeeperVo> allFetched =
            await _apiService.fetchAllItemsForLocalFilter(
          bookId: bookId,
          authorizer: authorizer,
          targetGroupRole: role,
          goodsNameKeyword: state.searchKeyword,
        );
        resolvedItems = _applyLocalFilters(allFetched);
        resolvedTotal = resolvedItems.length;
      } else {
        final GoodsKeeperPageDto page = await _apiService.getPage(
          bookId: bookId,
          authorizer: authorizer,
          targetGroupRole: role,
          pageSize: state.pageSize,
          goodsNameKeyword: state.searchKeyword,
        );
        resolvedItems = page.rows;
        resolvedTotal = page.total;
      }

      final FortuneGoodsKeeperStatisticsVo stats = await statsFuture;
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          isLoading: false,
          statistics: stats,
          items: resolvedItems,
          totalCount: resolvedTotal,
          pageNum: 1,
          expenseCategories: expenseCats,
          enabledTags: tags,
          atomicIncrementSupported: _computeEffectiveAtomicSupport(),
        ),
      );
    } on Object catch (e) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          isLoading: false,
          atomicIncrementSupported: _computeEffectiveAtomicSupport(),
          bannerMessage: _formatError(e, fallback: '加载归物资产列表失败'),
          isBannerError: true,
        ),
      );
    }
  }

  /// 加载下一页（未开启本地全量筛选时生效）。
  Future<void> loadNextPage() async {
    if (state.isLoading || !state.hasMoreServerPages) {
      return;
    }
    final ActiveScopeState scope = _activeScopeCubit.state;
    final int? bookId = scope.snapshot.bookId;
    if (bookId == null || bookId <= 0) {
      return;
    }
    final int nextPage = state.pageNum + 1;
    emit(state.copyWith(isLoading: true));
    try {
      final GoodsKeeperPageDto page = await _apiService.getPage(
        bookId: bookId,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
        pageNum: nextPage,
        pageSize: state.pageSize,
        goodsNameKeyword: state.searchKeyword,
      );
      if (isClosed) {
        return;
      }
      final Set<int> existingIds =
          state.items.map((FortuneGoodsKeeperVo e) => e.goodsKeeperId).toSet();
      final List<FortuneGoodsKeeperVo> merged = <FortuneGoodsKeeperVo>[
        ...state.items,
        ...page.rows.where(
          (FortuneGoodsKeeperVo r) => !existingIds.contains(r.goodsKeeperId),
        ),
      ];
      emit(
        state.copyWith(
          isLoading: false,
          items: merged,
          totalCount: page.total,
          pageNum: nextPage,
        ),
      );
    } on Object catch (e) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          isLoading: false,
          bannerMessage: _formatError(e, fallback: '加载更多归物失败'),
          isBannerError: true,
        ),
      );
    }
  }

  List<FortuneGoodsKeeperVo> _applyLocalFilters(
    List<FortuneGoodsKeeperVo> source,
  ) {
    return source.where((FortuneGoodsKeeperVo item) {
      if (state.statusFilter != null && item.status != state.statusFilter) {
        return false;
      }
      if (state.categoryIdFilter != null &&
          item.categoryId != state.categoryIdFilter) {
        return false;
      }
      if (state.tagIdFilter != null && item.tagId != state.tagIdFilter) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  /// 输入名称关键字（320ms 防抖自动触发检索）。
  void updateSearchKeywordDebounced(String keyword) {
    emit(state.copyWith(searchKeyword: keyword));
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = Timer(const Duration(milliseconds: 320), () {
      if (!isClosed) {
        unawaited(loadWorkspace());
      }
    });
  }

  /// 立即应用关键字检索。
  Future<void> applySearchKeyword(String keyword) async {
    _searchDebounceTimer?.cancel();
    emit(state.copyWith(searchKeyword: keyword));
    await loadWorkspace();
  }

  /// 切换本地状态/分类/标签多维筛选（开启任一筛选后自动走 `pageSize = 500` 循环拉齐 `total` 本地精准过滤）。
  Future<void> updateLocalFilters({
    GoodsKeeperStatusEnum? statusFilter,
    bool clearStatusFilter = false,
    int? categoryIdFilter,
    bool clearCategoryIdFilter = false,
    int? tagIdFilter,
    bool clearTagIdFilter = false,
  }) async {
    emit(
      state.copyWith(
        statusFilter: statusFilter,
        clearStatusFilter: clearStatusFilter,
        categoryIdFilter: categoryIdFilter,
        clearCategoryIdFilter: clearCategoryIdFilter,
        tagIdFilter: tagIdFilter,
        clearTagIdFilter: clearTagIdFilter,
      ),
    );
    await loadWorkspace();
  }

  Future<void> clearAllFilters() async {
    _searchDebounceTimer?.cancel();
    emit(
      state.copyWith(
        searchKeyword: '',
        clearStatusFilter: true,
        clearCategoryIdFilter: true,
        clearTagIdFilter: true,
      ),
    );
    await loadWorkspace();
  }

  // ── 双基线在役按次归物 `+1 次使用` 原子递增（闭合 `G-M5-01` 头号门禁） ──

  /// 执行在役按次物品 `+1 次使用`：
  /// - `VISITOR=3`：前置硬拦，**0 网络发包**；
  /// - 旧 `db214a9` 节点（或已固化不支持 P3）：前置硬拦，**0 网络发包（绝对禁止回退拼接非原子 `GET + PUT /modify`）**；
  /// - `v1.8.2-freeze` / `>= 839f0b2`：按 `goodsKeeperId` 键控的 `AsyncMutex` 串行队列有序执行 `PATCH /incrementUsage`，
  ///   即使并发快速触发 5 次，也精确发出 5 次原子 `PATCH` 并无损收敛至最新 `usageNum` 与 `dailyAverageCost`！
  Future<FortuneGoodsKeeperUsageIncrementVo?> incrementUsage(
    int goodsKeeperId,
  ) async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    if (scope.groupRole == GroupRole.visitor) {
      emit(
        state.copyWith(
          bannerMessage: '访客只读角色禁止执行归物 +1 次使用操作',
          isBannerError: true,
        ),
      );
      return null;
    }

    if (!_computeEffectiveAtomicSupport()) {
      emit(
        state.copyWith(
          atomicIncrementSupported: false,
          bannerMessage: kLegacyGoodsAtomicIncrementUnsupportedGuideZh,
          isBannerError: true,
        ),
      );
      return null;
    }

    final int? bookId = scope.snapshot.bookId;
    if (bookId == null || bookId <= 0 || goodsKeeperId <= 0) {
      return null;
    }

    _pendingIncrementDepthByKeeperId[goodsKeeperId] =
        (_pendingIncrementDepthByKeeperId[goodsKeeperId] ?? 0) + 1;
    emit(
      state.copyWith(
        incrementingKeeperIds: <int>{
          ...state.incrementingKeeperIds,
          goodsKeeperId,
        },
      ),
    );

    final AsyncMutex itemMutex =
        _incrementMutexByKeeperId.putIfAbsent(goodsKeeperId, AsyncMutex.new);

    try {
      return await itemMutex
          .synchronized<FortuneGoodsKeeperUsageIncrementVo?>(() async {
        // 进入互斥锁后二次复核：若前序请求刚刚探明该节点是旧 db214a9 (404/405/104)，后续排队请求立即 0 发包短路！
        if (!_computeEffectiveAtomicSupport()) {
          if (!isClosed) {
            emit(
              state.copyWith(
                atomicIncrementSupported: false,
                bannerMessage: kLegacyGoodsAtomicIncrementUnsupportedGuideZh,
                isBannerError: true,
              ),
            );
          }
          return null;
        }

        try {
          final FortuneGoodsKeeperUsageIncrementVo incrementVo =
              await _apiService.incrementUsage(
            bookId: bookId,
            goodsKeeperId: goodsKeeperId,
            authorizer: scope.authorizer,
            targetGroupRole: scope.groupRole,
                      );

          if (isClosed) {
            return incrementVo;
          }

          String itemTitle = '#$goodsKeeperId';
          final List<FortuneGoodsKeeperVo> updatedItems =
              state.items.map((FortuneGoodsKeeperVo item) {
            if (item.goodsKeeperId == goodsKeeperId) {
              itemTitle = item.goodsName;
              return item.applyAtomicUsageIncrement(incrementVo);
            }
            return item;
          }).toList(growable: false);

          // 同步刷新顶部四项统计汇总（不触碰任何附件接口与 PUT /modify）
          FortuneGoodsKeeperStatisticsVo latestStats = state.statistics;
          try {
            latestStats = await _apiService.getGoodsKeeperStatistics(
              bookId: bookId,
              authorizer: scope.authorizer,
              targetGroupRole: scope.groupRole,
            );
          } on Object {
            // 统计刷新暂态失败时保留卡片精确原子累加结果
          }

          if (!isClosed) {
            final String prefix = currentCurrencyPrefix;
            final String toastMsg =
                '「$itemTitle」已原子 +1 次使用（累计 ${incrementVo.usageNum} 次，次均 $prefix ${incrementVo.dailyAverageCost.toWireFixed2()}）';
            _toastController?.show(
              toastMsg,
              severity: MaskedToastSeverity.success,
            );
            emit(
              state.copyWith(
                items: updatedItems,
                statistics: latestStats,
                clearBannerMessage: true,
                isBannerError: false,
              ),
            );
          }
          return incrementVo;
        } on LegacyGoodsAtomicIncrementUnsupportedException catch (legacyEx) {
          final String serverId = scope.snapshot.serverId.trim();
          _dynamicallyDisabledAtomicServerIds.add(
            serverId.isEmpty ? '__active_default__' : serverId,
          );
          if (!isClosed) {
            _toastController?.show(
              legacyEx.message,
              severity: MaskedToastSeverity.warning,
            );
            emit(
              state.copyWith(
                atomicIncrementSupported: false,
                bannerMessage: legacyEx.message,
                isBannerError: true,
              ),
            );
          }
          return null;
        } on Object catch (e) {
          if (!isClosed) {
            emit(
              state.copyWith(
                bannerMessage: _formatError(e, fallback: '归物原子 +1 次使用失败'),
                isBannerError: true,
              ),
            );
          }
          return null;
        }
      });
    } finally {
      final int remaining =
          (_pendingIncrementDepthByKeeperId[goodsKeeperId] ?? 1) - 1;
      if (remaining <= 0) {
        _pendingIncrementDepthByKeeperId.remove(goodsKeeperId);
        if (!isClosed) {
          final Set<int> nextBusy = Set<int>.of(state.incrementingKeeperIds)
            ..remove(goodsKeeperId);
          emit(state.copyWith(incrementingKeeperIds: nextBusy));
        }
      } else {
        _pendingIncrementDepthByKeeperId[goodsKeeperId] = remaining;
      }
    }
  }

  // ── 新建 / 编辑全态表单与 Base64 附件整组替换 ──

  void openCreateForm() {
    if (isVisitorReadOnly) {
      emit(
        state.copyWith(
          bannerMessage: '访客只读角色禁止添加物品',
          isBannerError: true,
        ),
      );
      return;
    }
    final int? defaultCatId = state.expenseCategories.isNotEmpty
        ? state.expenseCategories.first.id
        : null;
    emit(
      state.copyWith(
        form: GoodsKeeperFormDraft(
          isOpen: true,
                    categoryId: defaultCatId,
          purchaseDate: currentServerTodayYmd,
                  ),
        clearBannerMessage: true,
      ),
    );
  }

  Future<void> openEditForm(FortuneGoodsKeeperVo item) async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    final int bookId = item.bookId > 0
        ? item.bookId
        : (scope.snapshot.bookId ?? 0);

    emit(
      state.copyWith(
        form: GoodsKeeperFormDraft(
          isOpen: true,
          isModify: true,
          editingGoodsKeeperId: item.goodsKeeperId,
          goodsName: item.goodsName,
          categoryId: item.categoryId > 0 ? item.categoryId : null,
          tagId: item.tagId,
          priceText: item.price.toWireFixed2(),
          purchaseDate: item.purchaseDate,
          warrantyDate: item.warrantyDate ?? '',
          useByTimes: item.useByTimes,
          usageNumText: '${item.usageNum}',
          status: item.status,
          retiredDate: item.retiredDate ?? '',
          soldPriceText: (item.status.allowsSoldPrice && item.soldPrice != null)
              ? item.soldPrice!.toWireFixed2()
              : '',
          remark: item.remark,
          isLoadingAttachments: item.hasFile,
        ),
        clearBannerMessage: true,
      ),
    );

    if (item.hasFile && bookId > 0 && item.goodsKeeperId > 0) {
      try {
        final List<FortuneFileVo> remoteFiles =
            await _apiService.getGoodsKeeperFiles(
          bookId: bookId,
          keeperId: item.goodsKeeperId,
          authorizer: scope.authorizer,
          targetGroupRole: scope.groupRole,
        );
        if (isClosed ||
            !state.form.isOpen ||
            state.form.editingGoodsKeeperId != item.goodsKeeperId) {
          return;
        }
        emit(
          state.copyWith(
            form: state.form.copyWith(
              isLoadingAttachments: false,
              existingAttachments: remoteFiles
                  .map((FortuneFileVo f) => ManagedExistingAttachment(vo: f))
                  .toList(growable: false),
            ),
          ),
        );
      } on Object catch (e) {
        if (isClosed) {
          return;
        }
        emit(
          state.copyWith(
            form: state.form.copyWith(
              isLoadingAttachments: false,
              validationError: _formatError(e, fallback: '加载存量归物附件失败'),
            ),
          ),
        );
      }
    }
  }

  void closeForm() {
    emit(state.copyWith(form: GoodsKeeperFormDraft.closed));
  }

  void updateFormFields({
    String? goodsName,
    int? categoryId,
    int? tagId,
    bool clearTagId = false,
    String? priceText,
    String? purchaseDate,
    String? warrantyDate,
    bool? useByTimes,
    String? usageNumText,
    GoodsKeeperStatusEnum? status,
    String? retiredDate,
    String? soldPriceText,
    String? remark,
  }) {
    final GoodsKeeperStatusEnum nextStatus = status ?? state.form.status;
    // 切换到在役(1)或已退役(2)时，自动清空草稿中的 soldPriceText，结合服务端序列化置 null 双保险！
    final String effectiveSoldPriceText = nextStatus.allowsSoldPrice
        ? (soldPriceText ?? state.form.soldPriceText)
        : '';
    final String effectiveRetiredDate = nextStatus.requiresRetiredDate
        ? (retiredDate ?? state.form.retiredDate)
        : '';

    emit(
      state.copyWith(
        form: state.form.copyWith(
          goodsName: goodsName,
          categoryId: categoryId,
          tagId: tagId,
          clearTagId: clearTagId,
          priceText: priceText,
          purchaseDate: purchaseDate,
          warrantyDate: warrantyDate,
          useByTimes: useByTimes,
          usageNumText: usageNumText,
          status: nextStatus,
          retiredDate: effectiveRetiredDate,
          soldPriceText: effectiveSoldPriceText,
          remark: remark,
          clearValidationError: true,
        ),
      ),
    );
  }

  // ── 存量 Base64 附件移除二次确认、未保存前一键撤销恢复与新选附件 ──

  void requestRemoveExistingAttachment(int fileId) {
    if (isVisitorReadOnly) {
      return;
    }
    final List<ManagedExistingAttachment> updated = state
        .form.existingAttachments
        .map(
          (ManagedExistingAttachment item) => item.vo.fileId == fileId
              ? item.copyWith(pendingRemovalConfirm: true)
              : item,
        )
        .toList(growable: false);
    emit(state.copyWith(form: state.form.copyWith(existingAttachments: updated)));
  }

  void cancelRemoveExistingAttachmentPrompt(int fileId) {
    final List<ManagedExistingAttachment> updated = state
        .form.existingAttachments
        .map(
          (ManagedExistingAttachment item) => item.vo.fileId == fileId
              ? item.copyWith(pendingRemovalConfirm: false)
              : item,
        )
        .toList(growable: false);
    emit(state.copyWith(form: state.form.copyWith(existingAttachments: updated)));
  }

  void confirmRemoveExistingAttachment(int fileId) {
    if (isVisitorReadOnly) {
      return;
    }
    final List<ManagedExistingAttachment> updated = state
        .form.existingAttachments
        .map(
          (ManagedExistingAttachment item) => item.vo.fileId == fileId
              ? item.copyWith(
                  pendingRemovalConfirm: false,
                  markedForRemoval: true,
                )
              : item,
        )
        .toList(growable: false);
    emit(
      state.copyWith(
        form: state.form.copyWith(
          existingAttachments: updated,
          clearValidationError: true,
        ),
      ),
    );
  }

  void undoRemoveExistingAttachment(int fileId) {
    final List<ManagedExistingAttachment> updated = state
        .form.existingAttachments
        .map(
          (ManagedExistingAttachment item) => item.vo.fileId == fileId
              ? item.copyWith(
                  pendingRemovalConfirm: false,
                  markedForRemoval: false,
                )
              : item,
        )
        .toList(growable: false);
    emit(
      state.copyWith(
        form: state.form.copyWith(
          existingAttachments: updated,
          clearValidationError: true,
        ),
      ),
    );
  }

  void undoAllPendingAttachmentRemovals() {
    final List<ManagedExistingAttachment> restored = state
        .form.existingAttachments
        .map(
          (ManagedExistingAttachment item) => item.copyWith(
            pendingRemovalConfirm: false,
            markedForRemoval: false,
          ),
        )
        .toList(growable: false);
    emit(
      state.copyWith(
        form: state.form.copyWith(
          existingAttachments: restored,
          clearValidationError: true,
        ),
      ),
    );
  }

  Future<void> pickNewAttachmentsFromPlatform() async {
    if (isVisitorReadOnly || _filePickerPort == null) {
      return;
    }
    final int remaining = AttachmentConstraints.maxAttachmentsPerOwner -
        state.form.totalEffectiveAttachmentCount;
    if (remaining <= 0) {
      emit(
        state.copyWith(
          form: state.form.copyWith(
            validationError:
                '单个归物最多绑定 ${AttachmentConstraints.maxAttachmentsPerOwner} 件附件',
          ),
        ),
      );
      return;
    }
    final List<PickedAttachmentDescriptor> picked =
        await _filePickerPort.pickReceiptAttachments(remainingQuota: remaining);
    if (picked.isNotEmpty) {
      addNewAttachments(picked);
    }
  }

  /// 从手机系统相册直接选取归物照片或截图。
  Future<void> pickNewGalleryImagesFromPlatform() async {
    if (isVisitorReadOnly || _filePickerPort == null) {
      return;
    }
    final int remaining = AttachmentConstraints.maxAttachmentsPerOwner -
        state.form.totalEffectiveAttachmentCount;
    if (remaining <= 0) {
      emit(
        state.copyWith(
          form: state.form.copyWith(
            validationError:
                '单个归物最多绑定 ${AttachmentConstraints.maxAttachmentsPerOwner} 件附件',
          ),
        ),
      );
      return;
    }
    final List<PickedAttachmentDescriptor> picked =
        await _filePickerPort.pickImageFromGallery(maxImages: remaining);
    if (picked.isNotEmpty) {
      TelemetryCounterAccumulator.record(
        TelemetryEventKeys.featureAttachmentGallery,
      );
    }
    if (picked.isNotEmpty) {
      addNewAttachments(picked);
    }
  }

  /// 从本地文件管理器选取 PDF 保修卡、电子发票或文档附件。
  Future<void> pickNewDocumentFilesFromPlatform() async {
    if (isVisitorReadOnly || _filePickerPort == null) {
      return;
    }
    final int remaining = AttachmentConstraints.maxAttachmentsPerOwner -
        state.form.totalEffectiveAttachmentCount;
    if (remaining <= 0) {
      emit(
        state.copyWith(
          form: state.form.copyWith(
            validationError:
                '单个归物最多绑定 ${AttachmentConstraints.maxAttachmentsPerOwner} 件附件',
          ),
        ),
      );
      return;
    }
    final List<PickedAttachmentDescriptor> picked =
        await _filePickerPort.pickDocumentFile(remainingQuota: remaining);
    if (picked.isNotEmpty) {
      TelemetryCounterAccumulator.record(
        TelemetryEventKeys.featureAttachmentDocument,
      );
    }
    if (picked.isNotEmpty) {
      addNewAttachments(picked);
    }
  }

  void addNewAttachments(List<PickedAttachmentDescriptor> incoming) {
    if (isVisitorReadOnly || incoming.isEmpty) {
      return;
    }
    final List<PickedAttachmentDescriptor> candidate =
        <PickedAttachmentDescriptor>[
      ...state.form.newAttachments,
      ...incoming,
    ];
    final ValidationFailure? err = _reassembler.validateCombined(
      existingAttachments: state.form.existingAttachments,
      newAttachments: candidate,
    );
    if (err != null) {
      emit(
        state.copyWith(
          form: state.form.copyWith(validationError: err.message),
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        form: state.form.copyWith(
          newAttachments: candidate,
          clearValidationError: true,
        ),
      ),
    );
  }

  void removeNewAttachmentAt(int index) {
    if (index < 0 || index >= state.form.newAttachments.length) {
      return;
    }
    final List<PickedAttachmentDescriptor> updated =
        List<PickedAttachmentDescriptor>.of(state.form.newAttachments)
          ..removeAt(index);
    emit(
      state.copyWith(
        form: state.form.copyWith(
          newAttachments: updated,
          clearValidationError: true,
        ),
      ),
    );
  }

  /// 通过 `BusinessModalHostCubit` 唤起 `#12 goods_lightbox` 全屏翻页缩放灯箱（16/16 弹窗双射复用）。
  void openGoodsLightboxForCard(
    FortuneGoodsKeeperVo item, {
    int initialIndex = 0,
  }) {
    final ActiveScopeState scope = _activeScopeCubit.state;
    final int bookId =
        item.bookId > 0 ? item.bookId : (scope.snapshot.bookId ?? 0);
    _modalHostCubit?.openModal(
      BusinessModalKind.goodsLightbox,
      payload: GoodsLightboxModalPayload(
        bookId: bookId,
        goodsKeeperId: item.goodsKeeperId,
        subjectTitle: item.goodsName,
        referenceAmount: item.price,
        currencyPrefix: currentCurrencyPrefix,
        initialIndex: initialIndex,
        onLoadAttachmentFiles: () => _apiService.getGoodsKeeperFiles(
          bookId: bookId,
          keeperId: item.goodsKeeperId,
          authorizer: scope.authorizer,
          targetGroupRole: scope.groupRole,
        ),
        onExportPdfOrAttachment: _buildPdfExportHandler(),
        onSaveDecodedImage: _buildImageSaveHandler(),
      ),
    );
  }

  /// 在编辑表单内点击附件直接唤起 `#12 goods_lightbox` 预览当前保留旧图与新选本地图。
  void openGoodsLightboxFromForm({int initialIndex = 0}) {
    final GoodsKeeperFormDraft form = state.form;
    final List<FortuneFileVo> previewFiles = <FortuneFileVo>[
      for (final ManagedExistingAttachment item in form.existingAttachments)
        if (!item.markedForRemoval) item.vo,
      for (int i = 0; i < form.newAttachments.length; i++)
        FortuneFileVo(
          fileId: -(i + 1),
          contentType: form.newAttachments[i].mimeType ?? 'image/png',
          fileDataBase64:
              _encodeBase64Bytes(form.newAttachments[i].bytes),
          sizeBytes: form.newAttachments[i].sizeBytes,
          originalName: form.newAttachments[i].fileName,
          goodsKeeperId: form.editingGoodsKeeperId,
        ),
    ];
    final DecimalMoney? refPrice = DecimalMoney.tryParse(form.priceText.trim());
    _modalHostCubit?.openModal(
      BusinessModalKind.goodsLightbox,
      payload: GoodsLightboxModalPayload(
        bookId: _activeScopeCubit.state.snapshot.bookId,
        goodsKeeperId: form.editingGoodsKeeperId,
        subjectTitle:
            form.goodsName.trim().isEmpty ? '归物凭证预览' : form.goodsName.trim(),
        referenceAmount: refPrice,
        currencyPrefix: currentCurrencyPrefix,
        initialFiles: previewFiles,
        initialIndex: initialIndex,
        onExportPdfOrAttachment: _buildPdfExportHandler(),
        onSaveDecodedImage: _buildImageSaveHandler(),
      ),
    );
  }

  Future<void> Function(FortuneFileVo, Uint8List)? _buildPdfExportHandler() {
    final DocumentExportPort? port = _documentExportPort;
    if (port == null) {
      return null;
    }
    return (FortuneFileVo file, Uint8List bytes) async {
      await port.exportOrShareDocument(
        DocumentExportRequest(
          suggestedFileName: file.originalName,
          format: ExportDocumentFormat.diagnosticLogTxt,
          bytes: bytes,
        ),
      );
    };
  }

  Future<void> Function(FortuneFileVo, Uint8List)? _buildImageSaveHandler() {
    final ImageSavePort? port = _imageSavePort;
    if (port == null) {
      return null;
    }
    return (FortuneFileVo file, Uint8List bytes) async {
      await port.savePngToGallery(
        pngBytes: bytes,
        suggestedFileName: file.originalName,
      );
    };
  }

  static String _encodeBase64Bytes(Uint8List bytes) {
    return UriData.fromBytes(bytes).contentText;
  }

  /// 提交新建（`POST /add`）或全量编辑（`PUT /modify`）。
  /// 任何校验错误 100% 本地前置阻断（`0` 网络请求）并在表单原位标红提示。
  Future<bool> submitForm() async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    if (scope.groupRole == GroupRole.visitor) {
      emit(
        state.copyWith(
          form: state.form.copyWith(
            validationError: '访客只读角色禁止新增或修改归物档案',
          ),
        ),
      );
      return false;
    }

    final int? bookId = scope.snapshot.bookId;
    if (bookId == null || bookId <= 0) {
      emit(
        state.copyWith(
          form: state.form.copyWith(validationError: '请先选择有效账本'),
        ),
      );
      return false;
    }

    final GoodsKeeperFormDraft form = state.form;
    final GoodsKeeperUpsertCommand command = GoodsKeeperUpsertCommand(
      goodsKeeperId: form.isModify ? form.editingGoodsKeeperId : null,
      bookId: bookId,
      goodsName: form.goodsName,
      categoryId: form.categoryId,
      tagId: form.tagId,
      priceText: form.priceText,
      purchaseDate: form.purchaseDate,
      warrantyDate: form.warrantyDate,
      useByTimes: form.useByTimes,
      usageNumText: form.usageNumText,
      status: form.status,
      retiredDate: form.retiredDate,
      soldPriceText: form.soldPriceText,
      remark: form.remark,
    );

    // 本地前置预校验（确保任何字段或附件违规时 0 网络请求发出！）
    try {
      command.validateAndToWireJson(isModify: form.isModify);
      _reassembler.reassembleOrThrow(
        existingAttachments: form.existingAttachments,
        newAttachments: form.newAttachments,
      );
    } on ValidationFailure catch (v) {
      emit(
        state.copyWith(
          form: state.form.copyWith(validationError: v.message),
        ),
      );
      return false;
    }

    emit(
      state.copyWith(
        isSubmitting: true,
        form: state.form.copyWith(clearValidationError: true),
      ),
    );

    try {
      if (form.isModify) {
        await _apiService.modifyGoodsKeeper(
          command: command,
          authorizer: scope.authorizer,
          targetGroupRole: scope.groupRole,
          existingAttachments: form.existingAttachments,
          newAttachments: form.newAttachments,
        );
      } else {
        await _apiService.addGoodsKeeper(
          command: command,
          authorizer: scope.authorizer,
          targetGroupRole: scope.groupRole,
          newAttachments: form.newAttachments,
        );
      }

      if (isClosed) {
        return true;
      }

      final String okMsg = form.isModify
          ? '归物档案「${form.goodsName.trim()}」已全量保存'
          : '归物档案「${form.goodsName.trim()}」已创建';
      _toastController?.show(okMsg, severity: MaskedToastSeverity.success);
      emit(
        state.copyWith(
          isSubmitting: false,
          form: GoodsKeeperFormDraft.closed,
          bannerMessage: okMsg,
          isBannerError: false,
        ),
      );
      await loadWorkspace();
      return true;
    } on Object catch (e) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isSubmitting: false,
          form: state.form.copyWith(
            validationError: _formatError(e, fallback: '保存归物档案失败'),
          ),
        ),
      );
      return false;
    }
  }

  // ── 绯红二次确认删除归物（`DELETE /fortune/goods/keeper/{bookId}/{keeperId}/remove`） ──

  void requestDeleteConfirm(int keeperId) {
    if (isVisitorReadOnly) {
      return;
    }
    emit(state.copyWith(pendingDeleteConfirmKeeperId: keeperId));
  }

  void cancelDeleteConfirm() {
    emit(state.copyWith(clearPendingDeleteConfirm: true));
  }

  Future<bool> confirmDeleteGoodsKeeper(int keeperId) async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    if (scope.groupRole == GroupRole.visitor) {
      emit(
        state.copyWith(
          clearPendingDeleteConfirm: true,
          bannerMessage: '访客只读角色禁止删除归物档案',
          isBannerError: true,
        ),
      );
      return false;
    }
    final int? bookId = scope.snapshot.bookId;
    if (bookId == null || bookId <= 0 || keeperId <= 0) {
      return false;
    }

    emit(
      state.copyWith(
        isSubmitting: true,
        clearPendingDeleteConfirm: true,
      ),
    );

    try {
      await _apiService.removeGoodsKeeper(
        bookId: bookId,
        keeperId: keeperId,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      );
      if (isClosed) {
        return true;
      }
      _toastController?.show(
        '归物档案 #$keeperId 已删除',
      );
      emit(state.copyWith(isSubmitting: false));
      await loadWorkspace();
      return true;
    } on Object catch (e) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isSubmitting: false,
          bannerMessage: _formatError(e, fallback: '删除归物档案失败'),
          isBannerError: true,
        ),
      );
      return false;
    }
  }

  static String _formatError(Object error, {required String fallback}) {
    return switch (error) {
      final ValidationFailure vf => vf.message,
      final RbacPermissionDeniedException rbac => rbac.message,
      final FortuneBusinessException biz =>
        '${biz.message} (code=${biz.bizCode})',
      final LegacyGoodsAtomicIncrementUnsupportedException leg => leg.message,
      _ => '$fallback：$error',
    };
  }

  @override
  Future<void> close() {
    _searchDebounceTimer?.cancel();
    _scopeSub?.cancel();
    return super.close();
  }
}

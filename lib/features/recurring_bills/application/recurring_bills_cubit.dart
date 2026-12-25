import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/components/masked_toast_overlay.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/recurring_bills/data/recurring_bills_models_and_service.dart';
import 'package:fortuneboot/features/recurring_bills/domain/quartz_visual_cron_codec.dart';
import 'package:meta/meta.dart';

/// 周期记账向导表单草稿状态（支持新建、可视化四频编辑、以及复杂自定义 Cron 只读保护态）。
@immutable
class RecurringRuleFormDraft extends Equatable {
  RecurringRuleFormDraft({
    this.isOpen = false,
    this.isModify = false,
    this.editingRuleId,
    this.isComplexCronReadOnly = false,
    this.originalNextExecutionTime,
    this.ruleName = '',
    VisualCronSpec? visualSpec,
    String? cronExpression,
    this.enable = true,
    this.startDate = '',
    this.endDate = '',
    this.maxExecutionsText = '',
    this.recoveryStrategy = 2,
    this.maxRecoveryCountText = '3',
    this.ruleRemark = '',
    this.billType = 1,
    this.billTitle = '',
    this.billAmountText = '',
    this.accountId,
    this.toAccountId,
    this.primaryCategoryId,
    List<RecurringCategoryPairItem> extraSplitPairs =
        const <RecurringCategoryPairItem>[],
    this.payeeId,
    List<int> tagIdList = const <int>[],
    List<int> memberIdList = const <int>[],
    List<RecurringExtraItem> extras = const <RecurringExtraItem>[],
    this.confirm = true,
    this.include = true,
    this.billRemark = '',
    this.preservedConvertedAmount,
    this.preservedCurrencyCode,
    this.preservedToCurrencyCode,
    this.cronOnlineCheckMessage,
    this.isCronCheckSuccess = false,
    this.validationError,
  })  : visualSpec = visualSpec ?? VisualCronSpec(),
        cronExpression =
            cronExpression ?? (visualSpec ?? VisualCronSpec()).toQuartzCron(),
        extraSplitPairs =
            List<RecurringCategoryPairItem>.unmodifiable(extraSplitPairs),
        tagIdList = List<int>.unmodifiable(tagIdList),
        memberIdList = List<int>.unmodifiable(memberIdList),
        extras = List<RecurringExtraItem>.unmodifiable(extras);

  static final RecurringRuleFormDraft closed = RecurringRuleFormDraft();

  final bool isOpen;
  final bool isModify;
  final int? editingRuleId;

  /// 当既有规则 `QuartzVisualCronCodec.tryParse(cron) == null` 时锁定为 `true`：
  /// 隐藏四频编辑控件，展示「自定义周期规则 · 暂不支持可视化修改」，并从 Widget 树彻底移除「保存重复规则」按钮！
  final bool isComplexCronReadOnly;
  final String? originalNextExecutionTime;

  final String ruleName;
  final VisualCronSpec visualSpec;
  final String cronExpression;
  final bool enable;
  final String startDate;
  final String endDate;
  final String maxExecutionsText;
  final int? recoveryStrategy;
  final String maxRecoveryCountText;
  final String ruleRemark;

  // 内嵌账单模板字段
  final int billType;
  final String billTitle;
  final String billAmountText;
  final int? accountId;
  final int? toAccountId;
  final int? primaryCategoryId;
  final List<RecurringCategoryPairItem> extraSplitPairs;
  final int? payeeId;
  final List<int> tagIdList;
  final List<int> memberIdList;
  final List<RecurringExtraItem> extras;
  final bool confirm;
  final bool include;
  final String billRemark;
  final DecimalMoney? preservedConvertedAmount;
  final String? preservedCurrencyCode;
  final String? preservedToCurrencyCode;

  final String? cronOnlineCheckMessage;
  final bool isCronCheckSuccess;
  final String? validationError;

  bool get isTransferTemplate => billType == 3;

  RecurringRuleFormDraft copyWith({
    bool? isOpen,
    bool? isModify,
    int? editingRuleId,
    bool? isComplexCronReadOnly,
    String? originalNextExecutionTime,
    String? ruleName,
    VisualCronSpec? visualSpec,
    String? cronExpression,
    bool? enable,
    String? startDate,
    String? endDate,
    String? maxExecutionsText,
    int? recoveryStrategy,
    bool clearRecoveryStrategy = false,
    String? maxRecoveryCountText,
    String? ruleRemark,
    int? billType,
    String? billTitle,
    String? billAmountText,
    int? accountId,
    bool clearAccountId = false,
    int? toAccountId,
    bool clearToAccountId = false,
    int? primaryCategoryId,
    bool clearPrimaryCategoryId = false,
    List<RecurringCategoryPairItem>? extraSplitPairs,
    int? payeeId,
    bool clearPayeeId = false,
    List<int>? tagIdList,
    List<int>? memberIdList,
    List<RecurringExtraItem>? extras,
    bool? confirm,
    bool? include,
    String? billRemark,
    DecimalMoney? preservedConvertedAmount,
    String? preservedCurrencyCode,
    String? preservedToCurrencyCode,
    String? cronOnlineCheckMessage,
    bool clearCronOnlineCheck = false,
    bool? isCronCheckSuccess,
    String? validationError,
    bool clearValidationError = false,
  }) {
    return RecurringRuleFormDraft(
      isOpen: isOpen ?? this.isOpen,
      isModify: isModify ?? this.isModify,
      editingRuleId: editingRuleId ?? this.editingRuleId,
      isComplexCronReadOnly:
          isComplexCronReadOnly ?? this.isComplexCronReadOnly,
      originalNextExecutionTime:
          originalNextExecutionTime ?? this.originalNextExecutionTime,
      ruleName: ruleName ?? this.ruleName,
      visualSpec: visualSpec ?? this.visualSpec,
      cronExpression: cronExpression ?? this.cronExpression,
      enable: enable ?? this.enable,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      maxExecutionsText: maxExecutionsText ?? this.maxExecutionsText,
      recoveryStrategy: clearRecoveryStrategy
          ? null
          : (recoveryStrategy ?? this.recoveryStrategy),
      maxRecoveryCountText: maxRecoveryCountText ?? this.maxRecoveryCountText,
      ruleRemark: ruleRemark ?? this.ruleRemark,
      billType: billType ?? this.billType,
      billTitle: billTitle ?? this.billTitle,
      billAmountText: billAmountText ?? this.billAmountText,
      accountId: clearAccountId ? null : (accountId ?? this.accountId),
      toAccountId: clearToAccountId ? null : (toAccountId ?? this.toAccountId),
      primaryCategoryId: clearPrimaryCategoryId
          ? null
          : (primaryCategoryId ?? this.primaryCategoryId),
      extraSplitPairs: extraSplitPairs ?? this.extraSplitPairs,
      payeeId: clearPayeeId ? null : (payeeId ?? this.payeeId),
      tagIdList: tagIdList ?? this.tagIdList,
      memberIdList: memberIdList ?? this.memberIdList,
      extras: extras ?? this.extras,
      confirm: confirm ?? this.confirm,
      include: include ?? this.include,
      billRemark: billRemark ?? this.billRemark,
      preservedConvertedAmount:
          preservedConvertedAmount ?? this.preservedConvertedAmount,
      preservedCurrencyCode:
          preservedCurrencyCode ?? this.preservedCurrencyCode,
      preservedToCurrencyCode:
          preservedToCurrencyCode ?? this.preservedToCurrencyCode,
      cronOnlineCheckMessage: clearCronOnlineCheck
          ? null
          : (cronOnlineCheckMessage ?? this.cronOnlineCheckMessage),
      isCronCheckSuccess: !clearCronOnlineCheck &&
          (isCronCheckSuccess ?? this.isCronCheckSuccess),
      validationError:
          clearValidationError ? null : (validationError ?? this.validationError),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isOpen,
        isModify,
        editingRuleId,
        isComplexCronReadOnly,
        originalNextExecutionTime,
        ruleName,
        visualSpec,
        cronExpression,
        enable,
        startDate,
        endDate,
        maxExecutionsText,
        recoveryStrategy,
        maxRecoveryCountText,
        ruleRemark,
        billType,
        billTitle,
        billAmountText,
        accountId,
        toAccountId,
        primaryCategoryId,
        extraSplitPairs,
        payeeId,
        tagIdList,
        memberIdList,
        extras,
        confirm,
        include,
        billRemark,
        preservedConvertedAmount,
        preservedCurrencyCode,
        preservedToCurrencyCode,
        cronOnlineCheckMessage,
        isCronCheckSuccess,
        validationError,
      ];
}

/// 周期重复自动记账工作台完整状态。
@immutable
class RecurringBillsState extends Equatable {
  RecurringBillsState({
    this.isLoading = false,
    this.isSubmitting = false,
    this.isLoadingLogs = false,
    List<FortuneRecurringBillRuleVo> rules =
        const <FortuneRecurringBillRuleVo>[],
    this.totalRulesCount = 0,
    this.searchKeyword = '',
    this.enableFilter,
    List<SelectOptionDto> recoveryStrategyOptions = const <SelectOptionDto>[],
    List<EnabledAccountOptionDto> enabledAccounts =
        const <EnabledAccountOptionDto>[],
    List<FilterDictionaryOptionDto> categories =
        const <FilterDictionaryOptionDto>[],
    List<FilterDictionaryOptionDto> tags = const <FilterDictionaryOptionDto>[],
    List<FilterDictionaryOptionDto> payees =
        const <FilterDictionaryOptionDto>[],
    List<FilterDictionaryOptionDto> members =
        const <FilterDictionaryOptionDto>[],
    this.selectedLogRuleId,
    this.selectedLogRuleName = '',
    List<FortuneRecurringBillLogVo> activeRuleLogs =
        const <FortuneRecurringBillLogVo>[],
    this.pendingDeleteConfirmRuleId,
    RecurringRuleFormDraft? form,
    this.bannerMessage,
    this.isBannerError = false,
  })  : rules = List<FortuneRecurringBillRuleVo>.unmodifiable(rules),
        recoveryStrategyOptions =
            List<SelectOptionDto>.unmodifiable(recoveryStrategyOptions),
        enabledAccounts =
            List<EnabledAccountOptionDto>.unmodifiable(enabledAccounts),
        categories = List<FilterDictionaryOptionDto>.unmodifiable(categories),
        tags = List<FilterDictionaryOptionDto>.unmodifiable(tags),
        payees = List<FilterDictionaryOptionDto>.unmodifiable(payees),
        members = List<FilterDictionaryOptionDto>.unmodifiable(members),
        activeRuleLogs =
            List<FortuneRecurringBillLogVo>.unmodifiable(activeRuleLogs),
        form = form ?? RecurringRuleFormDraft.closed;

  final bool isLoading;
  final bool isSubmitting;
  final bool isLoadingLogs;
  final List<FortuneRecurringBillRuleVo> rules;

  /// 当前账本已保存周期规则总数（用于新建规则 `< 100` 配额前置硬拦截）。
  final int totalRulesCount;

  final String searchKeyword;
  final bool? enableFilter;
  final List<SelectOptionDto> recoveryStrategyOptions;
  final List<EnabledAccountOptionDto> enabledAccounts;
  final List<FilterDictionaryOptionDto> categories;
  final List<FilterDictionaryOptionDto> tags;
  final List<FilterDictionaryOptionDto> payees;
  final List<FilterDictionaryOptionDto> members;

  final int? selectedLogRuleId;
  final String selectedLogRuleName;
  final List<FortuneRecurringBillLogVo> activeRuleLogs;
  final int? pendingDeleteConfirmRuleId;
  final RecurringRuleFormDraft form;
  final String? bannerMessage;
  final bool isBannerError;

  bool get isBookQuotaExhausted => totalRulesCount >= kMaxRecurringRulesPerBook;

  List<FilterDictionaryOptionDto> categoriesForBillType(int billType) {
    final CategoryTypeEnum target = (billType == 2 || billType == 5)
        ? CategoryTypeEnum.income
        : CategoryTypeEnum.expense;
    return categories
        .where(
          (FilterDictionaryOptionDto c) =>
              c.enable && (c.categoryType == null || c.categoryType == target),
        )
        .toList(growable: false);
  }

  List<EnabledAccountOptionDto> eligiblePrimaryAccounts(int billType) {
    return enabledAccounts
        .where(
          (EnabledAccountOptionDto a) =>
              a.supportsQuickAddDirection(billType),
        )
        .toList(growable: false);
  }

  List<EnabledAccountOptionDto> eligibleTransferTargetAccounts() {
    return enabledAccounts
        .where(
          (EnabledAccountOptionDto a) => a.supportsQuickAddDirection(
            3,
            isTransferTarget: true,
          ),
        )
        .toList(growable: false);
  }

  RecurringBillsState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    bool? isLoadingLogs,
    List<FortuneRecurringBillRuleVo>? rules,
    int? totalRulesCount,
    String? searchKeyword,
    bool? enableFilter,
    bool clearEnableFilter = false,
    List<SelectOptionDto>? recoveryStrategyOptions,
    List<EnabledAccountOptionDto>? enabledAccounts,
    List<FilterDictionaryOptionDto>? categories,
    List<FilterDictionaryOptionDto>? tags,
    List<FilterDictionaryOptionDto>? payees,
    List<FilterDictionaryOptionDto>? members,
    int? selectedLogRuleId,
    bool clearSelectedLogRule = false,
    String? selectedLogRuleName,
    List<FortuneRecurringBillLogVo>? activeRuleLogs,
    int? pendingDeleteConfirmRuleId,
    bool clearPendingDeleteConfirm = false,
    RecurringRuleFormDraft? form,
    String? bannerMessage,
    bool clearBannerMessage = false,
    bool? isBannerError,
  }) {
    return RecurringBillsState(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isLoadingLogs: isLoadingLogs ?? this.isLoadingLogs,
      rules: rules ?? this.rules,
      totalRulesCount: totalRulesCount ?? this.totalRulesCount,
      searchKeyword: searchKeyword ?? this.searchKeyword,
      enableFilter:
          clearEnableFilter ? null : (enableFilter ?? this.enableFilter),
      recoveryStrategyOptions:
          recoveryStrategyOptions ?? this.recoveryStrategyOptions,
      enabledAccounts: enabledAccounts ?? this.enabledAccounts,
      categories: categories ?? this.categories,
      tags: tags ?? this.tags,
      payees: payees ?? this.payees,
      members: members ?? this.members,
      selectedLogRuleId: clearSelectedLogRule
          ? null
          : (selectedLogRuleId ?? this.selectedLogRuleId),
      selectedLogRuleName: clearSelectedLogRule
          ? ''
          : (selectedLogRuleName ?? this.selectedLogRuleName),
      activeRuleLogs: clearSelectedLogRule
          ? const <FortuneRecurringBillLogVo>[]
          : (activeRuleLogs ?? this.activeRuleLogs),
      pendingDeleteConfirmRuleId: clearPendingDeleteConfirm
          ? null
          : (pendingDeleteConfirmRuleId ?? this.pendingDeleteConfirmRuleId),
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
        isLoadingLogs,
        rules,
        totalRulesCount,
        searchKeyword,
        enableFilter,
        recoveryStrategyOptions,
        enabledAccounts,
        categories,
        tags,
        payees,
        members,
        selectedLogRuleId,
        selectedLogRuleName,
        activeRuleLogs,
        pendingDeleteConfirmRuleId,
        form,
        bannerMessage,
        isBannerError,
      ];
}

/// `L2` 周期重复自动记账状态协调器（View 5.1 · 闭合门禁 `G-M5-02`）。
class RecurringBillsCubit extends Cubit<RecurringBillsState> {
  RecurringBillsCubit({
    required RecurringBillsApiService apiService,
    required ActiveScopeCubit activeScopeCubit,
    BookFilterDictionariesLookupPort? dictionariesLookupPort,
    GroupEnabledAccountsLookupPort? accountsLookupPort,
    BillStreamCoordinationCubit? coordinationCubit,
    MaskedToastController? toastController,
    DateTime Function()? utcNowProvider,
  })  : _apiService = apiService,
        _activeScopeCubit = activeScopeCubit,
        _dictionariesLookupPort = dictionariesLookupPort,
        _accountsLookupPort = accountsLookupPort,
        _coordinationCubit = coordinationCubit,
        _toastController = toastController,
        _utcNowProvider = utcNowProvider ?? (() => DateTime.now().toUtc()),
        super(RecurringBillsState()) {
    _scopeSub = _activeScopeCubit.stream.listen(_onScopeChanged);
  }

  final RecurringBillsApiService _apiService;
  final ActiveScopeCubit _activeScopeCubit;
  final BookFilterDictionariesLookupPort? _dictionariesLookupPort;
  final GroupEnabledAccountsLookupPort? _accountsLookupPort;
  final BillStreamCoordinationCubit? _coordinationCubit;
  final MaskedToastController? _toastController;
  final DateTime Function() _utcNowProvider;

  StreamSubscription<ActiveScopeState>? _scopeSub;
  Timer? _searchDebounceTimer;
  int? _lastLoadedBookId;
  int _lastLoadedScopeRevision = -1;

  bool get isVisitorReadOnly =>
      _activeScopeCubit.state.groupRole == GroupRole.visitor;

  String get currentServerTimezone =>
      _activeScopeCubit.state.snapshot.serverTimezone;

  String get currentServerTodayYmd {
    final String formatted = ServerClockFormatter.formatNowInServerTimezone(
      serverTimezone: currentServerTimezone,
      utcInstantOverride: _utcNowProvider(),
    );
    return formatted.substring(0, 10);
  }

  String get currentCurrencyPrefix => resolveRecurringCurrencyPrefix(
        _activeScopeCubit.state.snapshot.baseCurrency,
      );

  /// 按当前单实例 `serverTimezone` 推算当前向导 Cron 未来 4 次预计执行时间（短月/闰年精确对齐）。
  List<String> previewCurrentFormNextExecutions({int count = 4}) {
    return QuartzVisualCronCodec.previewNextFireTimes(
      state.form.cronExpression,
      serverTimezone: currentServerTimezone,
      referenceUtc: _utcNowProvider(),
      count: count,
    );
  }

  void _onScopeChanged(ActiveScopeState nextScope) {
    final int? bookId = nextScope.snapshot.bookId;
    final int rev = nextScope.snapshot.scopeRevision;
    if (bookId == null || bookId <= 0) {
      _lastLoadedBookId = null;
      _lastLoadedScopeRevision = rev;
      emit(RecurringBillsState());
      return;
    }
    if (_lastLoadedBookId != bookId || _lastLoadedScopeRevision != rev) {
      _lastLoadedBookId = bookId;
      _lastLoadedScopeRevision = rev;
      unawaited(loadWorkspace(resetForm: true));
    }
  }

  /// 加载当前账本周期规则列表（含无筛选配额总数）、停机恢复补偿策略选项及字典/启用账户。
  Future<void> loadWorkspace({bool resetForm = false}) async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    final int? bookId = scope.snapshot.bookId;
    final int? groupId = scope.snapshot.groupId;
    if (bookId == null || bookId <= 0) {
      emit(state.copyWith(isLoading: false));
      return;
    }

    _lastLoadedBookId = bookId;
    _lastLoadedScopeRevision = scope.snapshot.scopeRevision;
    emit(
      state.copyWith(
        isLoading: true,
        form: resetForm ? RecurringRuleFormDraft.closed : state.form,
        clearPendingDeleteConfirm: true,
        clearBannerMessage: true,
      ),
    );

    final OrthogonalRbacAuthorizer authorizer = scope.authorizer;
    final GroupRole? role = scope.groupRole;

    try {
      List<FilterDictionaryOptionDto> cats = state.categories;
      List<FilterDictionaryOptionDto> tags = state.tags;
      List<FilterDictionaryOptionDto> payees = state.payees;
      List<FilterDictionaryOptionDto> members = state.members;
      if (_dictionariesLookupPort != null) {
        try {
          final BookFilterDictionariesSnapshot dictSnap =
              await _dictionariesLookupPort.fetchBookFilterDictionaries(
            bookId: bookId,
            authorizer: authorizer,
            targetGroupRole: role,
          );
          cats = dictSnap.categories;
          tags = dictSnap.tags;
          payees = dictSnap.payees;
          members = dictSnap.members;
        } on Object {
          // 字典降级不阻塞主列表
        }
      }

      List<EnabledAccountOptionDto> accounts = state.enabledAccounts;
      if (_accountsLookupPort != null && groupId != null && groupId > 0) {
        try {
          accounts = await _accountsLookupPort.fetchEnabledAccountsForGroup(
            groupId: groupId,
            authorizer: authorizer,
            targetGroupRole: role,
          );
        } on Object {
          // 账户列表降级不阻塞主列表
        }
      }

      List<SelectOptionDto> strategies = state.recoveryStrategyOptions;
      try {
        final List<SelectOptionDto> fetchedStrategies =
            await _apiService.getRecoveryStrategy(
          authorizer: authorizer,
          targetGroupRole: role,
        );
        if (fetchedStrategies.isNotEmpty) {
          strategies = fetchedStrategies;
        }
      } on Object {
        // 旧节点或离线桩未挂载时使用标准 1/2/3 默认三策略枚举
      }

      final RecurringBillRulePageDto page = await _apiService.getRulePage(
        bookId: bookId,
        authorizer: authorizer,
        targetGroupRole: role,
        ruleNameKeyword: state.searchKeyword,
        enableFilter: state.enableFilter,
      );

      // 若存在筛选条件，额外取一次无筛选总数以确保单账本 100 条配额计数绝对精准
      int trueBookTotal = page.total;
      if (state.searchKeyword.trim().isNotEmpty || state.enableFilter != null) {
        try {
          final RecurringBillRulePageDto quotaProbe =
              await _apiService.getRulePage(
            bookId: bookId,
            authorizer: authorizer,
            targetGroupRole: role,
            pageSize: 1,
          );
          trueBookTotal = quotaProbe.total;
        } on Object {
          trueBookTotal = page.total;
        }
      }

      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          isLoading: false,
          rules: page.rows,
          totalRulesCount: trueBookTotal,
          recoveryStrategyOptions: strategies,
          enabledAccounts: accounts,
          categories: cats,
          tags: tags,
          payees: payees,
          members: members,
        ),
      );
    } on Object catch (e) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          isLoading: false,
          bannerMessage: _formatError(e, fallback: '加载周期记账规则列表失败'),
          isBannerError: true,
        ),
      );
    }
  }

  void updateSearchKeywordDebounced(String keyword) {
    emit(state.copyWith(searchKeyword: keyword));
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = Timer(const Duration(milliseconds: 320), () {
      if (!isClosed) {
        unawaited(loadWorkspace());
      }
    });
  }

  Future<void> applyFilters({
    String? searchKeyword,
    bool? enableFilter,
    bool clearEnableFilter = false,
  }) async {
    _searchDebounceTimer?.cancel();
    emit(
      state.copyWith(
        searchKeyword: searchKeyword ?? state.searchKeyword,
        enableFilter: enableFilter,
        clearEnableFilter: clearEnableFilter,
      ),
    );
    await loadWorkspace();
  }

  // ── 打开新建 / 编辑向导（含 100 条配额守卫与复杂自定义 Cron 只读保护） ──

  void openCreateRuleWizard() {
    if (isVisitorReadOnly) {
      emit(
        state.copyWith(
          bannerMessage: '访客只读角色禁止新建周期记账规则',
          isBannerError: true,
        ),
      );
      return;
    }

    final List<EnabledAccountOptionDto> expAccs =
        state.eligiblePrimaryAccounts(1);
    final List<FilterDictionaryOptionDto> expCats =
        state.categoriesForBillType(1);
    final VisualCronSpec defaultSpec = VisualCronSpec();

    emit(
      state.copyWith(
        form: RecurringRuleFormDraft(
          isOpen: true,
          visualSpec: defaultSpec,
          cronExpression: defaultSpec.toQuartzCron(),
          startDate: currentServerTodayYmd,
          accountId: expAccs.isNotEmpty ? expAccs.first.accountId : null,
          primaryCategoryId: expCats.isNotEmpty ? expCats.first.id : null,
          validationError: state.isBookQuotaExhausted
              ? '单个账本最多允许创建 $kMaxRecurringRulesPerBook 条周期记账规则（当前已达 ${state.totalRulesCount}/$kMaxRecurringRulesPerBook 条上限）'
              : null,
        ),
        clearBannerMessage: true,
      ),
    );
  }

  /// 打开编辑或查看一条既有规则：
  /// - 若 `QuartzVisualCronCodec.tryParse(rule.cronExpression) == null`，立即锁定 `isComplexCronReadOnly = true`；
  /// - 若可无损映射为四频模型，则完整预填全部可空字段与 `billRequest` 模板详情。
  void openEditRuleWizard(FortuneRecurringBillRuleVo rule) {
    final VisualCronSpec? parsedSpec = rule.parsedVisualCron;
    final bool complexLocked = parsedSpec == null;
    final RecurringBillTemplateDto tpl = rule.billRequest;

    final int? firstCatId = tpl.categoryAmountPair.isNotEmpty
        ? tpl.categoryAmountPair.first.categoryId
        : null;
    final List<RecurringCategoryPairItem> extraPairs =
        tpl.categoryAmountPair.length > 1
            ? tpl.categoryAmountPair.sublist(1)
            : const <RecurringCategoryPairItem>[];

    emit(
      state.copyWith(
        form: RecurringRuleFormDraft(
          isOpen: true,
          isModify: true,
          editingRuleId: rule.ruleId,
          isComplexCronReadOnly: complexLocked,
          originalNextExecutionTime: rule.nextExecutionTime,
          ruleName: rule.ruleName,
          visualSpec: parsedSpec ?? VisualCronSpec(),
          cronExpression: rule.cronExpression,
          enable: rule.enable,
          startDate: rule.startDate ?? '',
          endDate: rule.endDate ?? '',
          maxExecutionsText:
              rule.maxExecutions == null ? '' : '${rule.maxExecutions}',
          recoveryStrategy: rule.recoveryStrategy,
          maxRecoveryCountText:
              rule.maxRecoveryCount == null ? '' : '${rule.maxRecoveryCount}',
          ruleRemark: rule.remark,
          billType: tpl.billType,
          billTitle: tpl.title,
          billAmountText: tpl.amount.isZero ? '' : tpl.amount.toWireFixed2(),
          accountId: tpl.accountId,
          toAccountId: tpl.toAccountId,
          primaryCategoryId: firstCatId,
          extraSplitPairs: extraPairs,
          payeeId: tpl.payeeId,
          tagIdList: tpl.tagIdList,
          memberIdList: tpl.memberIdList,
          extras: tpl.extras,
          confirm: tpl.confirm,
          include: tpl.include,
          billRemark: tpl.remark,
          preservedConvertedAmount: tpl.convertedAmount,
          preservedCurrencyCode: tpl.currencyCode,
          preservedToCurrencyCode: tpl.toCurrencyCode,
        ),
        clearBannerMessage: true,
      ),
    );
  }

  void closeWizard() {
    emit(state.copyWith(form: RecurringRuleFormDraft.closed));
  }

  // ── 四频可视化 Cron 构建器交互操作 ──

  void selectVisualFrequency(VisualCronFrequency frequency) {
    if (state.form.isComplexCronReadOnly || isVisitorReadOnly) {
      return;
    }
    final VisualCronSpec next = state.form.visualSpec.copyWith(
      frequency: frequency,
    );
    emit(
      state.copyWith(
        form: state.form.copyWith(
          visualSpec: next,
          cronExpression: next.toQuartzCron(),
          clearCronOnlineCheck: true,
          clearValidationError: true,
        ),
      ),
    );
  }

  void setVisualHour(int hour) {
    if (state.form.isComplexCronReadOnly || isVisitorReadOnly) {
      return;
    }
    final int clamped = ((hour % 24) + 24) % 24;
    final VisualCronSpec next = state.form.visualSpec.copyWith(hour: clamped);
    emit(
      state.copyWith(
        form: state.form.copyWith(
          visualSpec: next,
          cronExpression: next.toQuartzCron(),
          clearCronOnlineCheck: true,
          clearValidationError: true,
        ),
      ),
    );
  }

  void setVisualMinute(int minute) {
    if (state.form.isComplexCronReadOnly || isVisitorReadOnly) {
      return;
    }
    final int clamped = ((minute % 60) + 60) % 60;
    final VisualCronSpec next = state.form.visualSpec.copyWith(minute: clamped);
    emit(
      state.copyWith(
        form: state.form.copyWith(
          visualSpec: next,
          cronExpression: next.toQuartzCron(),
          clearCronOnlineCheck: true,
          clearValidationError: true,
        ),
      ),
    );
  }

  /// 切换每周多选星期（**状态机强制保底至少选中 1 天，点击最后 1 个已选星期不会变为空集！**）。
  void toggleVisualWeekday(QuartzWeekday weekday) {
    if (state.form.isComplexCronReadOnly || isVisitorReadOnly) {
      return;
    }
    final VisualCronSpec next = state.form.visualSpec.toggleWeekday(weekday);
    emit(
      state.copyWith(
        form: state.form.copyWith(
          visualSpec: next,
          cronExpression: next.toQuartzCron(),
          clearCronOnlineCheck: true,
          clearValidationError: true,
        ),
      ),
    );
  }

  void setVisualMonthlyMode({
    int? dayOfMonth,
    bool? isLastDayOfMonth,
  }) {
    if (state.form.isComplexCronReadOnly || isVisitorReadOnly) {
      return;
    }
    final VisualCronSpec next = state.form.visualSpec.copyWith(
      frequency: VisualCronFrequency.monthly,
      dayOfMonth: dayOfMonth,
      isLastDayOfMonth: isLastDayOfMonth,
    );
    emit(
      state.copyWith(
        form: state.form.copyWith(
          visualSpec: next,
          cronExpression: next.toQuartzCron(),
          clearCronOnlineCheck: true,
          clearValidationError: true,
        ),
      ),
    );
  }

  void setVisualYearlyMonthAndDay({
    int? month,
    int? dayOfMonth,
  }) {
    if (state.form.isComplexCronReadOnly || isVisitorReadOnly) {
      return;
    }
    final VisualCronSpec next = state.form.visualSpec.copyWith(
      frequency: VisualCronFrequency.yearly,
      month: month,
      dayOfMonth: dayOfMonth,
    );
    emit(
      state.copyWith(
        form: state.form.copyWith(
          visualSpec: next,
          cronExpression: next.toQuartzCron(),
          clearCronOnlineCheck: true,
          clearValidationError: true,
        ),
      ),
    );
  }

  /// 设置或注入待校验的原始 `cronExpression`（若可无损解析则同步更新四频状态；提交前统一受 `<= 100` 字符与 `>= 1h` 前置守卫拦截）。
  void setRawCronExpression(String rawCron) {
    if (state.form.isComplexCronReadOnly || isVisitorReadOnly) {
      return;
    }
    final VisualCronSpec? parsed = QuartzVisualCronCodec.tryParse(rawCron);
    emit(
      state.copyWith(
        form: state.form.copyWith(
          visualSpec: parsed,
          cronExpression: rawCron,
          clearCronOnlineCheck: true,
          clearValidationError: true,
        ),
      ),
    );
  }

  /// 联动 `POST /fortune/recurring/bill/checkCronExpression`（Query 参数 `cronExpression`）在线复核。
  Future<bool> verifyCronExpressionOnline() async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    final ValidationFailure? preflightErr =
        QuartzVisualCronCodec.validateCronPreflight(
      state.form.cronExpression,
      serverTimezone: currentServerTimezone,
      referenceUtc: _utcNowProvider(),
    );
    if (preflightErr != null) {
      emit(
        state.copyWith(
          form: state.form.copyWith(
            cronOnlineCheckMessage: preflightErr.message,
            isCronCheckSuccess: false,
            validationError: preflightErr.message,
          ),
        ),
      );
      return false;
    }

    try {
      final bool ok = await _apiService.checkCronExpression(
        cronExpression: state.form.cronExpression,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
        serverTimezone: currentServerTimezone,
        referenceUtc: _utcNowProvider(),
      );
      if (isClosed) {
        return ok;
      }
      final String msg = ok
          ? '服务端 Cron 校验通过（间隔 >= 1 小时，时区 $currentServerTimezone）'
          : '服务端判定 Cron 表达式无效';
      emit(
        state.copyWith(
          form: state.form.copyWith(
            cronOnlineCheckMessage: msg,
            isCronCheckSuccess: ok,
            validationError: ok ? null : msg,
            clearValidationError: ok,
          ),
        ),
      );
      return ok;
    } on Object catch (e) {
      if (isClosed) {
        return false;
      }
      final String errMsg = _formatError(e, fallback: 'Cron 在线校验失败');
      emit(
        state.copyWith(
          form: state.form.copyWith(
            cronOnlineCheckMessage: errMsg,
            isCronCheckSuccess: false,
            validationError: errMsg,
          ),
        ),
      );
      return false;
    }
  }

  // ── 规则与模板常规字段更新 ──

  void updateRuleAndTemplateFields({
    String? ruleName,
    bool? enable,
    String? startDate,
    String? endDate,
    String? maxExecutionsText,
    int? recoveryStrategy,
    bool clearRecoveryStrategy = false,
    String? maxRecoveryCountText,
    String? ruleRemark,
    int? billType,
    String? billTitle,
    String? billAmountText,
    int? accountId,
    int? toAccountId,
    bool clearToAccountId = false,
    int? primaryCategoryId,
    bool clearPrimaryCategoryId = false,
    int? payeeId,
    bool clearPayeeId = false,
    bool? confirm,
    bool? include,
    String? billRemark,
  }) {
    if (state.form.isComplexCronReadOnly || isVisitorReadOnly) {
      return;
    }
    final int nextBillType = billType ?? state.form.billType;
    final bool switchedType =
        billType != null && billType != state.form.billType;

    int? nextPrimaryCat = primaryCategoryId ?? state.form.primaryCategoryId;
    int? nextToAcc = toAccountId ?? state.form.toAccountId;
    List<RecurringExtraItem> nextExtras = state.form.extras;

    if (switchedType) {
      if (nextBillType == 3) {
        nextPrimaryCat = null;
        final List<EnabledAccountOptionDto> targets =
            state.eligibleTransferTargetAccounts();
        for (final EnabledAccountOptionDto acc in targets) {
          if (acc.accountId != (accountId ?? state.form.accountId)) {
            nextToAcc ??= acc.accountId;
            break;
          }
        }
      } else {
        nextToAcc = null;
        final List<FilterDictionaryOptionDto> cats =
            state.categoriesForBillType(nextBillType);
        final bool catStillValid =
            cats.any((FilterDictionaryOptionDto c) => c.id == nextPrimaryCat);
        if (!catStillValid) {
          nextPrimaryCat = cats.isNotEmpty ? cats.first.id : null;
        }
        if (nextBillType == 2 || nextBillType == 5) {
          nextExtras = const <RecurringExtraItem>[];
        }
      }
    }

    emit(
      state.copyWith(
        form: state.form.copyWith(
          ruleName: ruleName,
          enable: enable,
          startDate: startDate,
          endDate: endDate,
          maxExecutionsText: maxExecutionsText,
          recoveryStrategy: recoveryStrategy,
          clearRecoveryStrategy: clearRecoveryStrategy,
          maxRecoveryCountText: maxRecoveryCountText,
          ruleRemark: ruleRemark,
          billType: nextBillType,
          billTitle: billTitle,
          billAmountText: billAmountText,
          accountId: accountId,
          toAccountId: nextToAcc,
          clearToAccountId: clearToAccountId || nextBillType != 3,
          primaryCategoryId: nextPrimaryCat,
          clearPrimaryCategoryId: clearPrimaryCategoryId || nextBillType == 3,
          extraSplitPairs: nextBillType == 3
              ? const <RecurringCategoryPairItem>[]
              : null,
          payeeId: payeeId,
          clearPayeeId: clearPayeeId || nextBillType == 3,
          extras: nextExtras,
          confirm: confirm,
          include: include,
          billRemark: billRemark,
          clearValidationError: true,
        ),
      ),
    );
  }

  void toggleTemplateTag(int tagId) {
    if (state.form.isComplexCronReadOnly || isVisitorReadOnly || tagId <= 0) {
      return;
    }
    final List<int> next = List<int>.of(state.form.tagIdList);
    if (next.contains(tagId)) {
      next.remove(tagId);
    } else {
      next.add(tagId);
    }
    emit(
      state.copyWith(
        form: state.form.copyWith(
          tagIdList: next,
          clearValidationError: true,
        ),
      ),
    );
  }

  void toggleTemplateMember(int memberId) {
    if (state.form.isComplexCronReadOnly ||
        isVisitorReadOnly ||
        memberId <= 0) {
      return;
    }
    final List<int> next = List<int>.of(state.form.memberIdList);
    if (next.contains(memberId)) {
      next.remove(memberId);
    } else {
      next.add(memberId);
    }
    emit(
      state.copyWith(
        form: state.form.copyWith(
          memberIdList: next,
          clearValidationError: true,
        ),
      ),
    );
  }

  /// 提交保存周期规则（新建 `POST /addRule` 或编辑 `PUT /modifyRule`）：
  /// - 复杂自定义 Cron 只读态：硬阻断 `0` 发包；
  /// - `VISITOR=3`：硬阻断 `0` 发包；
  /// - 新建且 `totalRulesCount >= 100`：硬阻断第 101 条（`0` 发包）；编辑既有规则不受 100 条上限阻断；
  /// - 空白、`101` 字符或 `< 1h` 高频 Cron：硬阻断 `0` 发包；
  /// - 转账态 `billRequest.categoryAmountPair` 恒为 `[]`！
  Future<bool> submitRuleForm() async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    if (scope.groupRole == GroupRole.visitor) {
      emit(
        state.copyWith(
          form: state.form.copyWith(
            validationError: '访客只读角色禁止新建或修改周期记账规则',
          ),
        ),
      );
      return false;
    }

    final RecurringRuleFormDraft form = state.form;
    if (form.isComplexCronReadOnly) {
      emit(
        state.copyWith(
          form: form.copyWith(
            validationError: '$kComplexCronReadOnlyBannerTitleZh（禁止覆盖保存）',
          ),
        ),
      );
      return false;
    }

    final int? bookId = scope.snapshot.bookId;
    if (bookId == null || bookId <= 0) {
      emit(
        state.copyWith(
          form: form.copyWith(validationError: '请先选择有效账本'),
        ),
      );
      return false;
    }

    final String rawAmtStr = form.billAmountText.trim();
    final DecimalMoney? parsedAmount =
        rawAmtStr.isEmpty ? null : DecimalMoney.tryParse(rawAmtStr);
    if (parsedAmount == null || parsedAmount.isZero) {
      emit(
        state.copyWith(
          form: form.copyWith(
            validationError: '请输入有效的非零周期模板金额',
          ),
        ),
      );
      return false;
    }

    int? parsedMaxExec;
    if (form.maxExecutionsText.trim().isNotEmpty) {
      parsedMaxExec = int.tryParse(form.maxExecutionsText.trim());
      if (parsedMaxExec == null || parsedMaxExec <= 0) {
        emit(
          state.copyWith(
            form: form.copyWith(validationError: '最大执行次数须为正整数或留空'),
          ),
        );
        return false;
      }
    }

    int? parsedMaxRecCount;
    if (form.maxRecoveryCountText.trim().isNotEmpty) {
      parsedMaxRecCount = int.tryParse(form.maxRecoveryCountText.trim());
      if (parsedMaxRecCount == null || parsedMaxRecCount <= 0) {
        emit(
          state.copyWith(
            form: form.copyWith(validationError: '最多补偿次数须为正整数'),
          ),
        );
        return false;
      }
    }

    final List<RecurringCategoryPairItem> builtPairs;
    if (form.isTransferTemplate) {
      builtPairs = const <RecurringCategoryPairItem>[];
    } else if (form.extraSplitPairs.isNotEmpty) {
      DecimalMoney extraSum = DecimalMoney.zero;
      for (final RecurringCategoryPairItem ep in form.extraSplitPairs) {
        extraSum = extraSum + ep.amount;
      }
      final DecimalMoney primaryAmt = parsedAmount - extraSum;
      builtPairs = <RecurringCategoryPairItem>[
        if (form.primaryCategoryId != null && form.primaryCategoryId! > 0)
          RecurringCategoryPairItem(
            categoryId: form.primaryCategoryId!,
            amount: primaryAmt.isZero ? parsedAmount : primaryAmt,
          ),
        ...form.extraSplitPairs,
      ];
    } else {
      builtPairs = (form.primaryCategoryId != null &&
              form.primaryCategoryId! > 0)
          ? <RecurringCategoryPairItem>[
              RecurringCategoryPairItem(
                categoryId: form.primaryCategoryId!,
                amount: parsedAmount,
              ),
            ]
          : const <RecurringCategoryPairItem>[];
    }

    final RecurringBillTemplateDto template = RecurringBillTemplateDto(
      bookId: bookId,
      title: form.billTitle,
      billType: form.billType,
      amount: parsedAmount,
      accountId: form.accountId,
      toAccountId: form.isTransferTemplate ? form.toAccountId : null,
      payeeId: form.isTransferTemplate ? null : form.payeeId,
      convertedAmount: form.preservedConvertedAmount,
      currencyCode: form.preservedCurrencyCode,
      toCurrencyCode: form.preservedToCurrencyCode,
      categoryAmountPair: builtPairs,
      tagIdList: form.tagIdList,
      memberIdList: form.memberIdList,
      extras: form.extras,
      confirm: form.confirm,
      include: form.include,
      remark: form.billRemark,
    );

    final RecurringRuleUpsertCommand command = RecurringRuleUpsertCommand(
      ruleId: form.isModify ? form.editingRuleId : null,
      bookId: bookId,
      ruleName: form.ruleName,
      cronExpression: form.cronExpression,
      enable: form.enable,
      billTemplate: template,
      startDate: form.startDate,
      endDate: form.endDate,
      maxExecutions: parsedMaxExec,
      recoveryStrategy: form.recoveryStrategy,
      maxRecoveryCount: parsedMaxRecCount,
      remark: form.ruleRemark,
      serverTimezone: currentServerTimezone,
    );

    // 本地前置强校验（确保 101 条规则、101 字符 Cron、高频 Cron 等反例 100% 0 发包拦截！）
    try {
      command.validateAndToWireJson(
        isModify: form.isModify,
        currentBookRuleTotal: state.totalRulesCount,
        isComplexReadOnlyLocked: form.isComplexCronReadOnly,
        referenceUtc: _utcNowProvider(),
      );
    } on ValidationFailure catch (vf) {
      emit(
        state.copyWith(
          form: form.copyWith(validationError: vf.message),
        ),
      );
      return false;
    }

    emit(
      state.copyWith(
        isSubmitting: true,
        form: form.copyWith(clearValidationError: true),
      ),
    );

    try {
      if (form.isModify) {
        await _apiService.modifyRule(
          command: command,
          currentBookRuleTotal: state.totalRulesCount,
          authorizer: scope.authorizer,
          targetGroupRole: scope.groupRole,
          isComplexReadOnlyLocked: form.isComplexCronReadOnly,
          referenceUtc: _utcNowProvider(),
        );
      } else {
        await _apiService.addRule(
          command: command,
          currentBookRuleTotal: state.totalRulesCount,
          authorizer: scope.authorizer,
          targetGroupRole: scope.groupRole,
          referenceUtc: _utcNowProvider(),
        );
      }

      if (isClosed) {
        return true;
      }

      final String okMsg = form.isModify
          ? '周期规则「${form.ruleName.trim()}」已更新保存'
          : '周期规则「${form.ruleName.trim()}」已新建生效';
      _toastController?.show(okMsg, severity: MaskedToastSeverity.success);
      emit(
        state.copyWith(
          isSubmitting: false,
          form: RecurringRuleFormDraft.closed,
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
            validationError: _formatError(e, fallback: '保存周期记账规则失败'),
          ),
        ),
      );
      return false;
    }
  }

  // ── 规则启停、二次确认删除与非分页三状态执行日志 ──

  Future<bool> toggleRuleEnabled(FortuneRecurringBillRuleVo rule) async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    if (scope.groupRole == GroupRole.visitor) {
      emit(
        state.copyWith(
          bannerMessage: '访客只读角色禁止启停周期记账规则',
          isBannerError: true,
        ),
      );
      return false;
    }
    final int bookId =
        rule.bookId > 0 ? rule.bookId : (scope.snapshot.bookId ?? 0);
    if (bookId <= 0 || rule.ruleId <= 0) {
      return false;
    }

    final bool nextEnable = !rule.enable;
    try {
      if (nextEnable) {
        await _apiService.enableRule(
          bookId: bookId,
          ruleId: rule.ruleId,
          authorizer: scope.authorizer,
          targetGroupRole: scope.groupRole,
        );
      } else {
        await _apiService.disableRule(
          bookId: bookId,
          ruleId: rule.ruleId,
          authorizer: scope.authorizer,
          targetGroupRole: scope.groupRole,
        );
      }
      if (isClosed) {
        return true;
      }
      final List<FortuneRecurringBillRuleVo> updated = state.rules
          .map(
            (FortuneRecurringBillRuleVo r) =>
                r.ruleId == rule.ruleId ? r.copyWith(enable: nextEnable) : r,
          )
          .toList(growable: false);
      final String msg = nextEnable
          ? '已启用周期规则「${rule.ruleName}」'
          : '已停用周期规则「${rule.ruleName}」';
      _toastController?.show(msg, severity: MaskedToastSeverity.success);
      emit(
        state.copyWith(
          rules: updated,
          bannerMessage: msg,
          isBannerError: false,
        ),
      );
      return true;
    } on Object catch (e) {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          bannerMessage: _formatError(e, fallback: '切换周期规则启停状态失败'),
          isBannerError: true,
        ),
      );
      return false;
    }
  }

  void requestDeleteRuleConfirm(int ruleId) {
    if (isVisitorReadOnly) {
      return;
    }
    emit(state.copyWith(pendingDeleteConfirmRuleId: ruleId));
  }

  void cancelDeleteRuleConfirm() {
    emit(state.copyWith(clearPendingDeleteConfirm: true));
  }

  Future<bool> confirmDeleteRule(int ruleId) async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    if (scope.groupRole == GroupRole.visitor) {
      emit(
        state.copyWith(
          clearPendingDeleteConfirm: true,
          bannerMessage: '访客只读角色禁止删除周期记账规则',
          isBannerError: true,
        ),
      );
      return false;
    }
    final int? bookId = scope.snapshot.bookId;
    if (bookId == null || bookId <= 0 || ruleId <= 0) {
      return false;
    }

    emit(
      state.copyWith(
        isSubmitting: true,
        clearPendingDeleteConfirm: true,
      ),
    );

    try {
      await _apiService.removeRule(
        bookId: bookId,
        ruleId: ruleId,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      );
      if (isClosed) {
        return true;
      }
      _toastController?.show('周期规则 #$ruleId 已删除');
      emit(
        state.copyWith(
          isSubmitting: false,
          clearSelectedLogRule: state.selectedLogRuleId == ruleId,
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
          bannerMessage: _formatError(e, fallback: '删除周期记账规则失败'),
          isBannerError: true,
        ),
      );
      return false;
    }
  }

  /// 加载指定规则的历史执行日志（非分页 `List<FortuneRecurringBillLogVo>`，三角色含 `VISITOR` 均可读）。
  Future<void> openLogsForRule(FortuneRecurringBillRuleVo rule) async {
    final ActiveScopeState scope = _activeScopeCubit.state;
    final int bookId =
        rule.bookId > 0 ? rule.bookId : (scope.snapshot.bookId ?? 0);
    if (bookId <= 0 || rule.ruleId <= 0) {
      return;
    }

    emit(
      state.copyWith(
        isLoadingLogs: true,
        selectedLogRuleId: rule.ruleId,
        selectedLogRuleName: rule.ruleName,
        activeRuleLogs: const <FortuneRecurringBillLogVo>[],
      ),
    );

    try {
      final List<FortuneRecurringBillLogVo> logs =
          await _apiService.getLogByRuleId(
        bookId: bookId,
        ruleId: rule.ruleId,
        authorizer: scope.authorizer,
        targetGroupRole: scope.groupRole,
      );
      if (isClosed || state.selectedLogRuleId != rule.ruleId) {
        return;
      }
      emit(
        state.copyWith(
          isLoadingLogs: false,
          activeRuleLogs: logs,
        ),
      );
    } on Object catch (e) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          isLoadingLogs: false,
          bannerMessage: _formatError(e, fallback: '读取周期执行日志失败'),
          isBannerError: true,
        ),
      );
    }
  }

  void closeLogsPanel() {
    emit(state.copyWith(clearSelectedLogRule: true));
  }

  /// 点击日志中的入账 `#billId` 经 `L3 BillStreamCoordinationCubit` 穿透定位主流水（零 `L2 <-> L2` 横向导入）。
  void penetrateToLoggedBill(int billId) {
    final int? bookId = _activeScopeCubit.state.snapshot.bookId;
    if (bookId == null || bookId <= 0 || billId <= 0) {
      return;
    }
    _coordinationCubit?.requestNavigateToBillStream(
      bookId: bookId,
      presetFilter: BillStreamFilterQuery(),
      focusBillId: billId,
      openDetailSheet: true,
      sourceLabel: '周期执行日志穿透 #$billId',
    );
  }

  static String _formatError(Object error, {required String fallback}) {
    return switch (error) {
      final ValidationFailure vf => vf.message,
      final RbacPermissionDeniedException rbac => rbac.message,
      final FortuneBusinessException biz =>
        '${biz.message} (code=${biz.bizCode})',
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

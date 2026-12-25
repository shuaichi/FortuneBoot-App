import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/bills/application/bills_stream_cubit.dart';

/// `L2` 主流水时间轴与大额平铺分析台（13 项 `>= 44×44pt` 筛选控件映射 17 参数 + `apiXray` + 双同向键集分页 + `#billId` 青绿聚焦）。
class BillsStreamScreen extends StatefulWidget {
  const BillsStreamScreen({
    required this.cubit,
    super.key,
    this.topHeaderSlot,
    this.onOpenQuickAddSheet,
    this.onOpenImportExportCenter,
    this.onOpenRecurringBillsCenter,
  });

  final BillsStreamCubit cubit;
  final Widget? topHeaderSlot;
  final VoidCallback? onOpenQuickAddSheet;
  final VoidCallback? onOpenImportExportCenter;
  final VoidCallback? onOpenRecurringBillsCenter;

  @override
  State<BillsStreamScreen> createState() => _BillsStreamScreenState();
}

class _BillsStreamScreenState extends State<BillsStreamScreen> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _rowGlobalKeys = <int, GlobalKey>{};

  late final TextEditingController _quickTitleController;
  late final TextEditingController _drawerTitleController;
  late final TextEditingController _drawerRemarkController;
  late final TextEditingController _startDateController;
  late final TextEditingController _endDateController;
  late final TextEditingController _amountMinController;
  late final TextEditingController _amountMaxController;
  late final TextEditingController _orderIdController;

  int? _draftAccountId;
  Set<int> _draftBillTypes = <int>{};
  Set<int> _draftCategoryIds = <int>{};
  Set<int> _draftTagIds = <int>{};
  Set<int> _draftMemberIds = <int>{};
  int? _draftPayeeId;
  bool? _draftConfirm;
  bool? _draftInclude;
  bool? _draftFileInclude;

  BillStreamFilterQuery? _lastSyncedFilter;

  @override
  void initState() {
    super.initState();
    _quickTitleController = TextEditingController();
    _drawerTitleController = TextEditingController();
    _drawerRemarkController = TextEditingController();
    _startDateController = TextEditingController();
    _endDateController = TextEditingController();
    _amountMinController = TextEditingController();
    _amountMaxController = TextEditingController();
    _orderIdController = TextEditingController();
    _syncDraftFromQuery(widget.cubit.state.filter);
    _scrollController.addListener(_onScrollNotification);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScrollNotification)
      ..dispose();
    _quickTitleController.dispose();
    _drawerTitleController.dispose();
    _drawerRemarkController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _amountMinController.dispose();
    _amountMaxController.dispose();
    _orderIdController.dispose();
    super.dispose();
  }

  void _onScrollNotification() {
    if (!_scrollController.hasClients) {
      return;
    }
    final ScrollPosition pos = _scrollController.position;
    if (pos.maxScrollExtent > 0 &&
        pos.pixels >= pos.maxScrollExtent - 160.0) {
      widget.cubit.loadNextPage();
    }
  }

  void _syncDraftFromQuery(BillStreamFilterQuery q, {bool force = false}) {
    if (!force && _lastSyncedFilter == q) {
      return;
    }
    _lastSyncedFilter = q;
    _quickTitleController.text = q.title;
    _drawerTitleController.text = q.title;
    _drawerRemarkController.text = q.remark;
    _startDateController.text = q.tradeTimeStartTime ?? '';
    _endDateController.text = q.tradeTimeEndTime ?? '';
    _amountMinController.text = q.amountMin == null
        ? ''
        : q.amountMin!.toWirePreservingHistoricalScale();
    _amountMaxController.text = q.amountMax == null
        ? ''
        : q.amountMax!.toWirePreservingHistoricalScale();
    _orderIdController.text = q.orderId == null ? '' : '${q.orderId}';
    _draftAccountId = q.accountId;
    _draftBillTypes = Set<int>.of(q.billTypes);
    _draftCategoryIds = Set<int>.of(q.categoryIds);
    _draftTagIds = Set<int>.of(q.tagIds);
    _draftMemberIds = Set<int>.of(q.memberIds);
    _draftPayeeId = q.payeeId;
    _draftConfirm = q.confirm;
    _draftInclude = q.include;
    _draftFileInclude = q.fileInclude;
  }

  Future<void> _submitDraft13Filters() async {
    final String rawOrderId = _orderIdController.text.trim();
    int? parsedOrderId;
    if (rawOrderId.isNotEmpty) {
      parsedOrderId = int.tryParse(rawOrderId) ?? -1;
    }

    final String rawMin = _amountMinController.text.trim();
    final String rawMax = _amountMaxController.text.trim();
    DecimalMoney? parsedMin;
    DecimalMoney? parsedMax;
    if (rawMin.isNotEmpty) {
      parsedMin = DecimalMoney.tryParse(rawMin);
      if (parsedMin == null) {
        ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
        return;
      }
    }
    if (rawMax.isNotEmpty) {
      parsedMax = DecimalMoney.tryParse(rawMax);
      if (parsedMax == null) {
        return;
      }
    }

    final BillStreamFilterQuery built = BillStreamFilterQuery(
      tradeTimeStartTime: _startDateController.text.trim().isEmpty
          ? null
          : _startDateController.text.trim(),
      tradeTimeEndTime: _endDateController.text.trim().isEmpty
          ? null
          : _endDateController.text.trim(),
      amountMin: parsedMin,
      amountMax: parsedMax,
      accountId: _draftAccountId,
      billTypes: _draftBillTypes.toList(),
      categoryIds: _draftCategoryIds.toList(),
      tagIds: _draftTagIds.toList(),
      memberIds: _draftMemberIds.toList(),
      payeeId: _draftPayeeId,
      title: _drawerTitleController.text.trim(),
      remark: _drawerRemarkController.text.trim(),
      confirm: _draftConfirm,
      include: _draftInclude,
      orderId: parsedOrderId,
      fileInclude: _draftFileInclude,
      orderColumn: widget.cubit.state.filter.orderColumn,
      orderDirection: widget.cubit.state.filter.orderDirection,
    );
    _quickTitleController.text = built.title;
    await widget.cubit.applyFilterQuery(built);
  }

  void _scrollToHighlightedBill(int billId) {
    final BuildContext? targetCtx = _rowGlobalKeys[billId]?.currentContext;
    if (targetCtx != null) {
      Scrollable.ensureVisible(
        targetCtx,
        duration: const Duration(milliseconds: 240),
        alignment: 0.2,
      );
    }
  }

  String _currencyPrefixFor(String code) {
    return switch (code.trim().toUpperCase()) {
      'CNY' || 'RMB' => '¥',
      'USD' => r'$',
      'EUR' => '€',
      'GBP' => '£',
      'HKD' => r'HK$',
      'TWD' => r'NT$',
      'SGD' => r'S$',
      'JPY' => 'JPY',
      final String other => other.isEmpty ? '¥' : other,
    };
  }

  GlobalKey _keyForBillRow(int billId) =>
      _rowGlobalKeys.putIfAbsent(billId, GlobalKey.new);

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return BlocProvider<BillsStreamCubit>.value(
      value: widget.cubit,
      child: BlocConsumer<BillsStreamCubit, BillsStreamState>(
        listenWhen: (BillsStreamState prev, BillsStreamState curr) =>
            prev.filter != curr.filter ||
            (!prev.isFilterPanelExpanded && curr.isFilterPanelExpanded) ||
            prev.highlightedBillId != curr.highlightedBillId,
        listener: (BuildContext context, BillsStreamState state) {
          _syncDraftFromQuery(
            state.filter,
            force: state.isFilterPanelExpanded,
          );
          if (state.highlightedBillId != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && state.highlightedBillId != null) {
                _scrollToHighlightedBill(state.highlightedBillId!);
              }
            });
          }
        },
        builder: (BuildContext context, BillsStreamState state) {
          final ActiveScopeState scopeState =
              context.watch<ActiveScopeCubit>().state;
          final bool canMutate = scopeState.bookCapabilities.canWriteBillsAndOrders;

          return SingleChildScrollView(
            key: const ValueKey<String>('bills_stream_stage_scroll'),
            controller: _scrollController,
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (widget.topHeaderSlot != null) ...<Widget>[
                  widget.topHeaderSlot!,
                  const SizedBox(height: 12.0),
                ],
                if (state.activeWeakNetPending != null) ...<Widget>[
                  _buildWeakNetTwoStepReconciliationBanner(
                    context: context,
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                  ),
                  const SizedBox(height: 12.0),
                ] else if (state.preVerifyFilterSnapshot != null) ...<Widget>[
                  _buildPreVerifyFilterSnapshotRestoreBar(
                    state: state,
                    surfaces: surfaces,
                  ),
                  const SizedBox(height: 12.0),
                ],
                _buildQuickSearchAndControlsHeader(
                  context: context,
                  state: state,
                  semantic: semantic,
                  surfaces: surfaces,
                ),
                const SizedBox(height: 12.0),

                if (state.isFilterPanelExpanded) ...<Widget>[
                  _build13FiltersDrawerPanel(
                    context: context,
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                  ),
                  const SizedBox(height: 12.0),
                ],

                if (state.csvExportBlockedOrErrorMessage != null) ...<Widget>[
                  _buildBannerCard(
                    key: const ValueKey<String>(
                      'bills_csv_export_blocked_banner',
                    ),
                    card: semantic.dangerCrimson,
                    text: state.csvExportBlockedOrErrorMessage!,
                    actionLabel: '知道了',
                    onAction: () => widget.cubit.dismissCsvExportFeedback(),
                  ),
                  const SizedBox(height: 10.0),
                ],

                if (state.csvExportSuccessMessage != null) ...<Widget>[
                  _buildBannerCard(
                    key: const ValueKey<String>(
                      'bills_csv_export_success_banner',
                    ),
                    card: semantic.systemSuccessTeal,
                    text: state.csvExportSuccessMessage!,
                    actionLabel: '收起',
                    onAction: () => widget.cubit.dismissCsvExportFeedback(),
                  ),
                  const SizedBox(height: 10.0),
                ],

                if (state.validationOrActionError != null) ...<Widget>[
                  _buildBannerCard(
                    key: const ValueKey<String>('bills_validation_error_banner'),
                    card: semantic.dangerCrimson,
                    text: state.validationOrActionError!,
                    actionLabel: '知道了',
                    onAction: () =>
                        widget.cubit.clearValidationOrActionError(),
                  ),
                  const SizedBox(height: 10.0),
                ],

                if (state.shouldShowFxQuarantineAmberBanner) ...<Widget>[
                  _buildBannerCard(
                    key: const ValueKey<String>(
                      'bills_fx_quarantine_amber_banner',
                    ),
                    card: semantic.pendingAmber,
                    text: state.fxQuarantinedCount > 0
                        ? '汇率隔离合规提示：当前账本存在 ${state.fxQuarantinedCount} 笔未配置汇率的外币历史流水未混入本币聚合，补齐汇率后自动恢复键集极速游标。'
                        : '汇率隔离合规提示：当前账本存在未配置汇率的外币历史流水未混入本币聚合，补齐汇率后自动恢复键集极速游标。',
                  ),
                  const SizedBox(height: 10.0),
                ],

                if (state.watermarkReanchoredBannerVisible) ...<Widget>[
                  _buildBannerCard(
                    key: const ValueKey<String>(
                      'bills_watermark_reanchored_banner',
                    ),
                    card: semantic.systemSuccessTeal,
                    text: state.watermarkReanchorMessage ??
                        '账本数据已更新，已同步最新列表',
                    actionLabel: '收起',
                    onAction: () =>
                        widget.cubit.dismissWatermarkReanchorBanner(),
                  ),
                  const SizedBox(height: 10.0),
                ],

                if (state.highlightedBillId != null) ...<Widget>[
                  _buildBannerCard(
                    key: const ValueKey<String>('bills_receipt_locate_banner'),
                    card: semantic.systemSuccessTeal,
                    text: '入账回执定位：已锁定目标流水 #${state.highlightedBillId}',
                    actionLabel: '定位至 #${state.highlightedBillId}',
                    onAction: () =>
                        _scrollToHighlightedBill(state.highlightedBillId!),
                  ),
                  const SizedBox(height: 10.0),
                ],

                if (state.isLoadingFirstPage)
                  const HigDecoupledPulseSkeleton(
                    key: ValueKey<String>('bills_loading_skeleton'),
                    statusLabel: '正在读取账本一致性流水快照...',
                    placeholderBarCount: 4,
                  )
                else if (state.pageErrorMessage != null)
                  HigModuleInlineRetryCard(
                    key: const ValueKey<String>('bills_page_error_retry_card'),
                    title: '加载账单流水失败',
                    message: state.pageErrorMessage!,
                    onRetry: () => widget.cubit.loadFirstPage(),
                  )
                else if (state.items.isEmpty)
                  HigModuleEmptyStateCard(
                    key: const ValueKey<String>('bills_empty_state_card'),
                    title: state.recycleBinMode
                        ? '流水回收站为空'
                        : (state.filter.hasAnyActiveFilter
                            ? '当前筛选条件下暂无匹配流水'
                            : '当前账本暂无流水记录'),
                    subtitle: state.filter.hasAnyActiveFilter
                        ? '可一键清空全部 13 项筛选条件查看全账本记录'
                        : '点击新建记账即可录入第一笔账单',
                    actionLabel: state.filter.hasAnyActiveFilter
                        ? '清空全部 13 项筛选'
                        : null,
                    onAction: state.filter.hasAnyActiveFilter
                        ? () => widget.cubit.clearAll13Filters()
                        : null,
                  )
                else if (state.timeoutFlatVerifyMode)
                  _buildTimeoutFlatVerifyList(
                    context: context,
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                    canMutate: canMutate,
                  )
                else if (state.isLargeAmountFlatMode)
                  _buildLargeAmountFlatList(
                    context: context,
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                    canMutate: canMutate,
                  )
                else
                  _buildDayGroupedTimeline(
                    context: context,
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                    canMutate: canMutate,
                  ),

                if (state.hasMorePages && !state.isLoadingFirstPage) ...<Widget>[
                  const SizedBox(height: 12.0),
                  HigButton(
                    key: const ValueKey<String>('bills_load_next_page_btn'),
                    label: state.isLoadingMore ? '正在加载下一页...' : '加载更多流水',
                    variant: HigButtonVariant.secondary,
                    expandFullWidth: true,
                    onPressed: state.isLoadingMore
                        ? null
                        : () => widget.cubit.loadNextPage(),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildQuickSearchAndControlsHeader({
    required BuildContext context,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final bool xray = state.apiXray;
    final int activeFilters = state.filter.activeFilterControlCount;
    final String titleHint =
        xray ? '搜索标题关键字 (⑨ title)' : '搜索账单标题关键字';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 120.0,
                      minHeight: HigTouchTargets.minInteractiveDimension,
                    ),
                    child: TextField(
                      key: const ValueKey<String>(
                        'bills_quick_title_search_field',
                      ),
                      controller: _quickTitleController,
                      onSubmitted: (String v) {
                        _drawerTitleController.text = v.trim();
                        widget.cubit.updateQuickSearchTitle(v);
                      },
                      style: TextStyle(
                        fontSize: 14.0,
                        color: surfaces.primaryInk,
                      ),
                      decoration: InputDecoration(
                        labelText: xray ? '标题关键字 [title]' : '标题搜索',
                        hintText: titleHint,
                        hintMaxLines: 2,
                        filled: true,
                        fillColor: surfaces.insetSurface,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12.0,
                          vertical: 10.0,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.0),
                          borderSide: BorderSide(color: surfaces.inputBorder),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8.0),
                HigIconButton(
                  key: const ValueKey<String>('bills_quick_title_search_btn'),
                  icon: Icons.search_outlined,
                  semanticsLabel: '按标题搜索流水',
                  onPressed: () {
                    final String text = _quickTitleController.text.trim();
                    _drawerTitleController.text = text;
                    widget.cubit.updateQuickSearchTitle(text);
                  },
                ),
              ],
            ),
            const SizedBox(height: 10.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                if (state.timeoutFlatVerifyMode)
                  HigActionChip(
                    key: const ValueKey<String>(
                      'bills_sort_locked_flat_verify_pill',
                    ),
                    label: '排序: 时间纯平铺 ↓ (核对中)',
                    selected: true,
                    semanticCard: semantic.pendingAmber,
                  )
                else ...<Widget>[
                  HigActionChip(
                    key: const ValueKey<String>('bills_sort_trade_time_chip'),
                    label: xray
                        ? '按日分组 (orderColumn=tradeTime)'
                        : '按日分组',
                    selected:
                        state.filter.orderColumn == BillSortColumn.tradeTime,
                    onTap: () =>
                        widget.cubit.switchSortColumn(BillSortColumn.tradeTime),
                  ),
                  HigActionChip(
                    key: const ValueKey<String>(
                      'bills_sort_converted_amount_chip',
                    ),
                    label: xray
                        ? '大额平铺 (orderColumn=convertedAmount)'
                        : '大额平铺',
                    selected: state.filter.orderColumn ==
                        BillSortColumn.convertedAmount,
                    onTap: () => widget.cubit
                        .switchSortColumn(BillSortColumn.convertedAmount),
                  ),
                  HigActionChip(
                    key: const ValueKey<String>('bills_sort_direction_chip'),
                    label: xray
                        ? '${state.filter.orderDirection.labelZh} (orderDirection=${state.filter.orderDirection.wireName})'
                        : state.filter.orderDirection.labelZh,
                    onTap: () => widget.cubit.toggleSortDirection(),
                  ),
                ],
                HigActionChip(
                  key: const ValueKey<String>('bills_toggle_13_filters_chip'),
                  label: activeFilters > 0
                      ? '全部 13 项筛选 ($activeFilters)'
                      : '全部 13 项筛选',
                  selected: state.isFilterPanelExpanded || activeFilters > 0,
                  leadingIcon: Icons.filter_list_outlined,
                  onTap: () => widget.cubit.toggleFilterPanelExpanded(),
                ),
                if (activeFilters > 0)
                  HigActionChip(
                    key: const ValueKey<String>(
                      'bills_clear_all_13_filters_chip',
                    ),
                    label: '清空全部筛选',
                    semanticCard: semantic.pendingAmber,
                    onTap: () => widget.cubit.clearAll13Filters(),
                  ),
                HigActionChip(
                  key: const ValueKey<String>('bills_toggle_api_xray_chip'),
                  label: '</> 接口 X-Ray',
                  selected: state.apiXray,
                  semanticCard: semantic.orderIndigo,
                  onTap: () => widget.cubit.toggleApiXray(),
                ),
                Semantics(
                  button: true,
                  enabled: !state.isExportingDualCurrencyCsv,
                  label: '导出当前筛选主流水双币种对账 CSV',
                  excludeSemantics: true,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: HigTouchTargets.minInteractiveDimension,
                      minHeight: HigTouchTargets.minInteractiveDimension,
                    ),
                    child: Material(
                      color: semantic.systemSuccessTeal.tintSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                        side: BorderSide(
                          color: semantic.systemSuccessTeal.foreground,
                        ),
                      ),
                      child: InkWell(
                        key: const ValueKey<String>(
                          'bills_export_dual_currency_csv_btn',
                        ),
                        borderRadius: BorderRadius.circular(12.0),
                        onTap: state.isExportingDualCurrencyCsv
                            ? null
                            : () => widget.cubit
                                .exportCurrentFilteredDualCurrencyCsv(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12.0,
                            vertical: 10.0,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.download_outlined,
                                size: 16.0,
                                color: semantic.systemSuccessTeal.foreground,
                              ),
                              const SizedBox(width: 6.0),
                              Flexible(
                                child: Text(
                                  state.isExportingDualCurrencyCsv
                                      ? '正在导出 CSV...'
                                      : '导出对账 CSV',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.0,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        semantic.systemSuccessTeal.foreground,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.onOpenImportExportCenter != null)
                  HigActionChip(
                    key: const ValueKey<String>(
                      'bills_open_import_export_center_chip',
                    ),
                    label: '导入导出中心',
                    leadingIcon: Icons.import_export_outlined,
                    onTap: widget.onOpenImportExportCenter,
                  ),
                if (widget.onOpenRecurringBillsCenter != null)
                  HigActionChip(
                    key: const ValueKey<String>(
                      'bills_open_recurring_bills_center_chip',
                    ),
                    label: '周期自动记账',
                    leadingIcon: Icons.autorenew_outlined,
                    onTap: widget.onOpenRecurringBillsCenter,
                  ),
                HigActionChip(
                  key: const ValueKey<String>(
                    'bills_toggle_recycle_bin_view_chip',
                  ),
                  label: state.recycleBinMode
                      ? (xray ? '流水回收站 (recycleBin=true)' : '返回主流水')
                      : (xray ? '主流水 (recycleBin=false)' : '流水回收站'),
                  selected: state.recycleBinMode,
                  onTap: () =>
                      widget.cubit.setRecycleBinViewMode(!state.recycleBinMode),
                ),
              ],
            ),
            const SizedBox(height: 8.0),
            Text(
              xray
                  ? '共 ${state.totalCount} 笔 · paginationMode=${state.activePaginationMode.wireCode} · bookRevision=${state.anchorBookRevision ?? "-"}'
                  : '共 ${state.totalCount} 笔${state.recycleBinMode ? "（流水回收站视图）" : ""}',
              key: const ValueKey<String>('bills_total_count_badge'),
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: surfaces.mutedInk,
                fontFeatures: HigTextStyles.tabularFigureFeatures,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 全部 13 项 `>= 44×44pt` 筛选控件抽屉面板（完整覆盖 15 个查询字段 + 2 个排序字段 = 17 参数）。
  Widget _build13FiltersDrawerPanel({
    required BuildContext context,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final bool xray = state.apiXray;
    final String prefix = _currencyPrefixFor(state.baseCurrency);

    return DecoratedBox(
      key: const ValueKey<String>('bills_13_filters_drawer_panel'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              xray
                  ? '全部 13 项精确筛选（FortuneBillQuery 17 参数 X-Ray）'
                  : '全部 13 项精确筛选',
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 12.0),

            // ① 起止交易日期 (tradeTimeStartTime / tradeTimeEndTime)
            _buildFilterSectionLabel(
              surfaces: surfaces,
              normal: '① 起止交易日期',
              xray: '① 起止交易日期 [tradeTimeStartTime / tradeTimeEndTime]',
              isXray: xray,
            ),
            const SizedBox(height: 6.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                SizedBox(
                  width: 200.0,
                  child: _buildPlainTextField(
                    key: const ValueKey<String>('bills_filter_1_start_date'),
                    controller: _startDateController,
                    label: xray
                        ? '起始日期 [tradeTimeStartTime]'
                        : '起始日期 (yyyy-MM-dd)',
                    hint: '如 2026-01-01',
                    surfaces: surfaces,
                  ),
                ),
                SizedBox(
                  width: 200.0,
                  child: _buildPlainTextField(
                    key: const ValueKey<String>('bills_filter_1_end_date'),
                    controller: _endDateController,
                    label: xray
                        ? '结束日期 [tradeTimeEndTime]'
                        : '结束日期 (yyyy-MM-dd)',
                    hint: '如 2026-12-31',
                    surfaces: surfaces,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12.0),

            // ② 账单原币金额区间 (amountMin / amountMax，接入 SensitiveAmountField 支持负数筛退款)
            _buildFilterSectionLabel(
              surfaces: surfaces,
              normal: '② 账单原币金额区间（支持负数筛退款）',
              xray: '② 原币金额区间 [amountMin / amountMax]',
              isXray: xray,
            ),
            const SizedBox(height: 6.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                SizedBox(
                  width: 200.0,
                  child: SensitiveAmountField(
                    key: const ValueKey<String>('bills_filter_2_amount_min'),
                    controller: _amountMinController,
                    currencyPrefix: prefix,
                    labelText: xray ? '最小金额 [amountMin]' : '最小原币金额',
                    hintText: '支持负数如 -500.00',
                  ),
                ),
                SizedBox(
                  width: 200.0,
                  child: SensitiveAmountField(
                    key: const ValueKey<String>('bills_filter_2_amount_max'),
                    controller: _amountMaxController,
                    currencyPrefix: prefix,
                    labelText: xray ? '最大金额 [amountMax]' : '最大原币金额',
                    hintText: '输入上限金额',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12.0),

            // ③ 资金账户 (accountId)
            _buildFilterSectionLabel(
              surfaces: surfaces,
              normal: '③ 资金账户',
              xray: '③ 资金账户 [accountId]',
              isXray: xray,
            ),
            const SizedBox(height: 6.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('bills_filter_3_account_all'),
                  label: xray ? '全部账户 (accountId=null)' : '全部账户',
                  selected: _draftAccountId == null,
                  onTap: () => setState(() => _draftAccountId = null),
                ),
                for (final EnabledAccountOptionDto acc
                    in state.enabledAccounts)
                  HigActionChip(
                    key: ValueKey<String>(
                      'bills_filter_3_account_${acc.accountId}',
                    ),
                    label: xray
                        ? '${acc.accountName} (#${acc.accountId} · ${acc.currencyCode})'
                        : '${acc.accountName} (${acc.currencyCode})',
                    selected: _draftAccountId == acc.accountId,
                    onTap: () => setState(() {
                      _draftAccountId = _draftAccountId == acc.accountId
                          ? null
                          : acc.accountId;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12.0),

            // ④ 流水类型多选 (billTypes 覆盖全 12 类枚举 1..12)
            _buildFilterSectionLabel(
              surfaces: surfaces,
              normal: '④ 流水类型多选（全 12 类）',
              xray: '④ 流水类型多选 [billTypes ∈ 1..12]',
              isXray: xray,
            ),
            const SizedBox(height: 6.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                for (final BillTypeCapability cap
                    in BillTypeCapability.registry.values)
                  HigActionChip(
                    key: ValueKey<String>(
                      'bills_filter_4_bill_type_${cap.billType}',
                    ),
                    label: xray
                        ? '${cap.labelZh} (${cap.billType}:${cap.enumCode})'
                        : cap.labelZh,
                    selected: _draftBillTypes.contains(cap.billType),
                    onTap: () => setState(() {
                      if (_draftBillTypes.contains(cap.billType)) {
                        _draftBillTypes.remove(cap.billType);
                      } else {
                        _draftBillTypes.add(cap.billType);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12.0),

            // ⑤ 分类 ID 集合 (categoryIds)
            _buildFilterSectionLabel(
              surfaces: surfaces,
              normal: '⑤ 收支分类多选',
              xray: '⑤ 分类 ID 集合 [categoryIds <= 500]',
              isXray: xray,
            ),
            const SizedBox(height: 6.0),
            _buildMultiDictionaryChips(
              keyPrefix: 'bills_filter_5_category',
              options: state.dictionaries.categories,
              selectedSet: _draftCategoryIds,
              emptyHint: '当前账本暂无分类选项',
              xray: xray,
              surfaces: surfaces,
              onToggle: (int id) => setState(() {
                if (_draftCategoryIds.contains(id)) {
                  _draftCategoryIds.remove(id);
                } else {
                  _draftCategoryIds.add(id);
                }
              }),
            ),
            const SizedBox(height: 12.0),

            // ⑥ 标签 ID 集合 (tagIds)
            _buildFilterSectionLabel(
              surfaces: surfaces,
              normal: '⑥ 交易标签多选',
              xray: '⑥ 标签 ID 集合 [tagIds <= 500]',
              isXray: xray,
            ),
            const SizedBox(height: 6.0),
            _buildMultiDictionaryChips(
              keyPrefix: 'bills_filter_6_tag',
              options: state.dictionaries.tags,
              selectedSet: _draftTagIds,
              emptyHint: '当前账本暂无标签选项',
              xray: xray,
              prefixHash: true,
              surfaces: surfaces,
              onToggle: (int id) => setState(() {
                if (_draftTagIds.contains(id)) {
                  _draftTagIds.remove(id);
                } else {
                  _draftTagIds.add(id);
                }
              }),
            ),
            const SizedBox(height: 12.0),

            // ⑦ 记账成员 ID 集合 (memberIds)
            _buildFilterSectionLabel(
              surfaces: surfaces,
              normal: '⑦ 记账成员多选',
              xray: '⑦ 记账成员 ID 集合 [memberIds <= 500]',
              isXray: xray,
            ),
            const SizedBox(height: 6.0),
            _buildMultiDictionaryChips(
              keyPrefix: 'bills_filter_7_member',
              options: state.dictionaries.members,
              selectedSet: _draftMemberIds,
              emptyHint: '当前账本暂无预设成员',
              xray: xray,
              surfaces: surfaces,
              onToggle: (int id) => setState(() {
                if (_draftMemberIds.contains(id)) {
                  _draftMemberIds.remove(id);
                } else {
                  _draftMemberIds.add(id);
                }
              }),
            ),
            const SizedBox(height: 12.0),

            // ⑧ 交易对象商户 (payeeId)
            _buildFilterSectionLabel(
              surfaces: surfaces,
              normal: '⑧ 交易对象商户',
              xray: '⑧ 交易对象商户 [payeeId]',
              isXray: xray,
            ),
            const SizedBox(height: 6.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('bills_filter_8_payee_all'),
                  label: xray ? '全部商户 (payeeId=null)' : '全部商户',
                  selected: _draftPayeeId == null,
                  onTap: () => setState(() => _draftPayeeId = null),
                ),
                for (final FilterDictionaryOptionDto payee
                    in state.dictionaries.payees)
                  HigActionChip(
                    key: ValueKey<String>('bills_filter_8_payee_${payee.id}'),
                    label:
                        xray ? '${payee.name} (#${payee.id})' : payee.name,
                    selected: _draftPayeeId == payee.id,
                    onTap: () => setState(() {
                      _draftPayeeId =
                          _draftPayeeId == payee.id ? null : payee.id;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12.0),

            // ⑨ 标题关键字 (title) & ⑩ 独立备注关键字 (remark) —— 严格物理分离！
            _buildFilterSectionLabel(
              surfaces: surfaces,
              normal: '⑨ 标题关键字 & ⑩ 独立备注关键字',
              xray: '⑨ [title] & ⑩ [remark]（物理分离检索）',
              isXray: xray,
            ),
            const SizedBox(height: 6.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                SizedBox(
                  width: 220.0,
                  child: _buildPlainTextField(
                    key: const ValueKey<String>('bills_filter_9_title'),
                    controller: _drawerTitleController,
                    label: xray ? '⑨ 标题关键字 [title]' : '⑨ 标题关键字',
                    hint: '仅匹配账单标题',
                    surfaces: surfaces,
                  ),
                ),
                SizedBox(
                  width: 220.0,
                  child: _buildPlainTextField(
                    key: const ValueKey<String>('bills_filter_10_remark'),
                    controller: _drawerRemarkController,
                    label: xray ? '⑩ 备注关键字 [remark]' : '⑩ 独立备注关键字',
                    hint: '仅匹配账单备注',
                    surfaces: surfaces,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12.0),

            // ⑪ 确认状态 (confirm)
            _buildFilterSectionLabel(
              surfaces: surfaces,
              normal: '⑪ 确认状态',
              xray: '⑪ 确认状态 [confirm]',
              isXray: xray,
            ),
            const SizedBox(height: 6.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('bills_filter_11_confirm_all'),
                  label: xray ? '全部 (confirm=null)' : '全部状态',
                  selected: _draftConfirm == null,
                  onTap: () => setState(() => _draftConfirm = null),
                ),
                HigActionChip(
                  key: const ValueKey<String>('bills_filter_11_confirm_true'),
                  label: xray ? '已确认 (confirm=true)' : '已确认',
                  selected: _draftConfirm == true,
                  onTap: () => setState(() => _draftConfirm = true),
                ),
                HigActionChip(
                  key: const ValueKey<String>('bills_filter_11_confirm_false'),
                  label: xray ? '待确认 (confirm=false)' : '待确认',
                  selected: _draftConfirm == false,
                  onTap: () => setState(() => _draftConfirm = false),
                ),
              ],
            ),
            const SizedBox(height: 12.0),

            // ⑫ 计入统计状态 (include)
            _buildFilterSectionLabel(
              surfaces: surfaces,
              normal: '⑫ 计入统计状态',
              xray: '⑫ 计入统计状态 [include]',
              isXray: xray,
            ),
            const SizedBox(height: 6.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('bills_filter_12_include_all'),
                  label: xray ? '全部 (include=null)' : '全部口径',
                  selected: _draftInclude == null,
                  onTap: () => setState(() => _draftInclude = null),
                ),
                HigActionChip(
                  key: const ValueKey<String>('bills_filter_12_include_true'),
                  label: xray ? '计入统计 (include=true)' : '计入统计',
                  selected: _draftInclude == true,
                  onTap: () => setState(() => _draftInclude = true),
                ),
                HigActionChip(
                  key: const ValueKey<String>('bills_filter_12_include_false'),
                  label: xray ? '不计入 (include=false)' : '不计入统计',
                  selected: _draftInclude == false,
                  onTap: () => setState(() => _draftInclude = false),
                ),
              ],
            ),
            const SizedBox(height: 12.0),

            // ⑬ 关联单据 ID (orderId) 及可选票据附件过滤 (fileInclude)
            _buildFilterSectionLabel(
              surfaces: surfaces,
              normal: '⑬ 关联报销/借贷单据与票据附件',
              xray: '⑬ 关联单据 [orderId] & 票据 [fileInclude]',
              isXray: xray,
            ),
            const SizedBox(height: 6.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                SizedBox(
                  width: 200.0,
                  child: _buildPlainTextField(
                    key: const ValueKey<String>('bills_filter_13_order_id'),
                    controller: _orderIdController,
                    label: xray ? '⑬ 单据 ID [orderId]' : '⑬ 关联单据 ID',
                    hint: '输入单据数字编号',
                    keyboardType: TextInputType.number,
                    surfaces: surfaces,
                  ),
                ),
                HigActionChip(
                  key: const ValueKey<String>('bills_filter_13_has_file_chip'),
                  label: xray
                      ? '仅含票据 (fileInclude=true)'
                      : '仅看含票据附件',
                  selected: _draftFileInclude == true,
                  onTap: () => setState(() {
                    _draftFileInclude = _draftFileInclude == true ? null : true;
                  }),
                ),
              ],
            ),
            const SizedBox(height: 14.0),

            Wrap(
              spacing: 10.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigButton(
                  key: const ValueKey<String>('bills_apply_13_filters_btn'),
                  label: '应用全部筛选',
                  leadingIcon: Icons.check_outlined,
                  onPressed: _submitDraft13Filters,
                ),
                HigButton(
                  key: const ValueKey<String>(
                    'bills_drawer_reset_13_filters_btn',
                  ),
                  label: '重置 13 项条件',
                  variant: HigButtonVariant.secondary,
                  onPressed: () async {
                    await widget.cubit.clearAll13Filters();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 按日分组时间轴渲染（`orderColumn == BillSortColumn.tradeTime`）。
  Widget _buildDayGroupedTimeline({
    required BuildContext context,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool canMutate,
  }) {
    final List<BillDayGroupSection> sections = state.dayGroupedSections;
    final String basePrefix = _currencyPrefixFor(state.baseCurrency);

    return Column(
      key: const ValueKey<String>('bills_day_grouped_timeline'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final BillDayGroupSection sec in sections) ...<Widget>[
          DecoratedBox(
            key: ValueKey<String>('bills_day_header_${sec.dateKey}'),
            decoration: BoxDecoration(
              color: surfaces.insetSurface,
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(color: surfaces.cardDivider),
            ),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12.0,
                runSpacing: 4.0,
                children: <Widget>[
                  Text(
                    sec.dateKey,
                    style: TextStyle(
                      fontSize: 13.0,
                      fontWeight: FontWeight.w700,
                      color: surfaces.primaryInk,
                      fontFeatures: HigTextStyles.tabularFigureFeatures,
                    ),
                  ),
                  Wrap(
                    spacing: 10.0,
                    runSpacing: 4.0,
                    children: <Widget>[
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            '日收 ',
                            style: TextStyle(
                              fontSize: 12.0,
                              color: surfaces.mutedInk,
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SensitiveAmountText(
                              money: sec.dayInflowSubtotal,
                              currencyPrefix: basePrefix,
                              tone: AmountSemanticTone.positiveInflow,
                              style: const TextStyle(fontSize: 12.0),
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            '日支 ',
                            style: TextStyle(
                              fontSize: 12.0,
                              color: surfaces.mutedInk,
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SensitiveAmountText(
                              money: sec.dayOutflowSubtotal,
                              currencyPrefix: basePrefix,
                              tone: AmountSemanticTone.negativeOutflow,
                              style: const TextStyle(fontSize: 12.0),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8.0),
          for (final FortuneBillDto bill in sec.bills) ...<Widget>[
            _buildBillRowCard(
              context: context,
              bill: bill,
              state: state,
              semantic: semantic,
              surfaces: surfaces,
              canMutate: canMutate,
              isFlatAmountMode: false,
            ),
            const SizedBox(height: 8.0),
          ],
          const SizedBox(height: 6.0),
        ],
      ],
    );
  }

  /// 弱网超时两步严格状态分离的人工核对横幅（对齐《卷 A-02 §6.1》与门禁 `G-M3-04`）：
  /// - `timeoutFlatVerifyMode == false`：严格渲染不透明琥珀卡（`#FFFBEB / #241A08`）「第一步待执行：检测到弱网超时未决提交（当前流水筛选尚未清空）」，绝不提前出现“已清空全部 13 项筛选”文案！
  /// - `timeoutFlatVerifyMode == true`：切换渲染「第二步人工核对：已清空全部 13 项筛选（含金额区间）并按最新交易时间纯平铺」与双 `>= 44x44pt` 终态出口。
  Widget _buildWeakNetTwoStepReconciliationBanner({
    required BuildContext context,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final WeakNetPendingSummaryDto pending = state.activeWeakNetPending!;
    final String prefix = _currencyPrefixFor(pending.currencyCode);

    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final String maskedAmt = maskState.masker.formatMoney(
          pending.signedAmount,
          currencyPrefix: prefix,
          spaceAfterPrefix: false,
        );

        if (!state.timeoutFlatVerifyMode) {
          // ── 第一步（筛选未清待执行态）：亮 #FFFBEB / 暗 #241A08 琥珀卡 ──
          return DecoratedBox(
            key: const ValueKey<String>('weaknet_step1_pending_amber_banner'),
            decoration: BoxDecoration(
              color: semantic.pendingAmber.tintSurface,
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(
                color: semantic.pendingAmber.foreground,
                width: 1.5,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  BalancedCjkLabel(
                    '第一步待执行：检测到弱网超时未决提交（当前流水筛选尚未清空）',
                    style: TextStyle(
                      fontSize: 13.0,
                      fontWeight: FontWeight.w700,
                      color: semantic.pendingAmber.foreground,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  Text(
                    '待核对记录：${pending.title} · $maskedAmt ${pending.currencyCode}（账本 #${pending.slotKey.bookId}）',
                    style: TextStyle(
                      fontSize: 12.0,
                      color: surfaces.primaryInk,
                    ),
                  ),
                  const SizedBox(height: 10.0),
                  HigButton(
                    key: const ValueKey<String>(
                      'weaknet_step1_execute_clear_13_filters_btn',
                    ),
                    label: '执行第一步：切回原账本并清空全部 13 项筛选',
                    expandFullWidth: true,
                    onPressed: () => widget.cubit
                        .executeWeakNetStep1ClearAll13FiltersAndFlatSort(),
                  ),
                ],
              ),
            ),
          );
        }

        // ── 第二步（已清筛选时间纯平铺核对态） ──
        final bool unlockEnabled = !pending.requiresLegacyDuplicateRiskAck ||
            state.legacyDuplicateRiskAckChecked;

        return DecoratedBox(
          key: const ValueKey<String>('weaknet_step2_flat_reconcile_banner'),
          decoration: BoxDecoration(
            color: semantic.pendingAmber.tintSurface,
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(
              color: semantic.pendingAmber.foreground,
              width: 1.5,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BalancedCjkLabel(
                  '第二步人工核对：已清空全部 13 项筛选（含金额区间）并按最新交易时间纯平铺',
                  style: TextStyle(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.pendingAmber.foreground,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  '请在下方时间纯平铺列表中核对「${pending.title} · $maskedAmt ${pending.currencyCode}」是否已实际入账。',
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.primaryInk,
                  ),
                ),
                if (pending.requiresLegacyDuplicateRiskAck) ...<Widget>[
                  const SizedBox(height: 8.0),
                  InkWell(
                    key: const ValueKey<String>(
                      'weaknet_legacy_risk_ack_checkbox',
                    ),
                    borderRadius: BorderRadius.circular(10.0),
                    onTap: () => widget.cubit
                        .toggleWeakNetLegacyDuplicateRiskAck(
                      !state.legacyDuplicateRiskAckChecked,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: HigTouchTargets.minInteractiveDimension,
                        minHeight: HigTouchTargets.minInteractiveDimension,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6.0,
                          vertical: 6.0,
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              state.legacyDuplicateRiskAckChecked
                                  ? Icons.check_box
                                  : Icons.check_box_outline_blank,
                              color: semantic.pendingAmber.foreground,
                              size: 22.0,
                            ),
                            const SizedBox(width: 8.0),
                            Expanded(
                              child: Text(
                                '我已人工核对服务端流水确认未入账，知悉旧版无幂等可能产生重复记账风险',
                                style: TextStyle(
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w600,
                                  color: surfaces.primaryInk,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10.0),
                Wrap(
                  spacing: 10.0,
                  runSpacing: 8.0,
                  children: <Widget>[
                    HigButton(
                      key: const ValueKey<String>(
                        'weaknet_step2_confirm_recorded_clear_btn',
                      ),
                      label: '已看到入账·清理未决',
                      onPressed: () =>
                          widget.cubit.confirmWeakNetSeenRecordedAndClear(),
                    ),
                    HigButton(
                      key: const ValueKey<String>(
                        'weaknet_step2_confirm_unrecorded_unlock_btn',
                      ),
                      label: '确认未入账·解锁提交',
                      variant: HigButtonVariant.danger,
                      onPressed: unlockEnabled
                          ? () => widget.cubit
                              .confirmWeakNetUnrecordedAndUnlockSubmit()
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 核对完成后高对比实心恢复条（`>= 6.85:1`），支持一键从 `preVerifyFilterSnapshot` 恢复原 13 项筛选快照。
  Widget _buildPreVerifyFilterSnapshotRestoreBar({
    required BillsStreamState state,
    required FortuneSurfacePalette surfaces,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('weaknet_restore_filters_bar'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: surfaces.inputBorder, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Wrap(
          spacing: 10.0,
          runSpacing: 8.0,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              '弱网人工对账已完成，可一键还原核对前的 13 项筛选与排序条件',
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            Wrap(
              spacing: 8.0,
              runSpacing: 6.0,
              children: <Widget>[
                HigButton(
                  key: const ValueKey<String>(
                    'weaknet_restore_pre_verify_filters_btn',
                  ),
                  label: '恢复原 13 项筛选快照',
                  onPressed: () =>
                      widget.cubit.restorePreVerifyFilterSnapshot(),
                ),
                HigButton(
                  key: const ValueKey<String>(
                    'weaknet_dismiss_restore_filters_btn',
                  ),
                  label: '保持当前无筛选',
                  variant: HigButtonVariant.secondary,
                  onPressed: () =>
                      widget.cubit.dismissPreVerifyFilterSnapshotBar(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 弱网第二步时间纯平铺核对列表（收起全部按日分组头，按 `tradeTime DESC` 严格平铺）。
  Widget _buildTimeoutFlatVerifyList({
    required BuildContext context,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool canMutate,
  }) {
    return Column(
      key: const ValueKey<String>('bills_timeout_flat_verify_list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final FortuneBillDto bill in state.items) ...<Widget>[
          _buildBillRowCard(
            context: context,
            bill: bill,
            state: state,
            semantic: semantic,
            surfaces: surfaces,
            canMutate: canMutate,
            isFlatAmountMode: false,
          ),
          const SizedBox(height: 8.0),
        ],
      ],
    );
  }

    /// 大额平铺分析列表（`orderColumn == BillSortColumn.convertedAmount`：收起按日分组头，每行主金额显式绑定 `bookConvertedAmount` 保证视觉严格单调！）。
  Widget _buildLargeAmountFlatList({
    required BuildContext context,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool canMutate,
  }) {
    return Column(
      key: const ValueKey<String>('bills_flat_amount_list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final FortuneBillDto bill in state.items) ...<Widget>[
          _buildBillRowCard(
            context: context,
            bill: bill,
            state: state,
            semantic: semantic,
            surfaces: surfaces,
            canMutate: canMutate,
            isFlatAmountMode: true,
          ),
          const SizedBox(height: 8.0),
        ],
      ],
    );
  }

  Widget _buildBillRowCard({
    required BuildContext context,
    required FortuneBillDto bill,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool canMutate,
    required bool isFlatAmountMode,
  }) {
    final bool isHighlighted = state.highlightedBillId == bill.billId;
    final bool isAdjustImmutable = bill.billType == 4;
    final bool isPendingDeleteConfirm =
        state.pendingDeleteConfirmBillId == bill.billId;
    final bool isMutating = state.mutatingBillId == bill.billId;

    final String baseCurr = state.baseCurrency;
    final String basePrefix = _currencyPrefixFor(baseCurr);
    final String origPrefix = _currencyPrefixFor(bill.currencyCode);
    final DecimalMoney? effectiveBookConverted =
        bill.resolveEffectiveBookConvertedAmount(bookBaseCurrency: baseCurr);

    // 在「大额平铺」模式下，主金额严格取自账本本位币折算额 bookConvertedAmount（保证与 (book_converted_amount, bill_id) 全序游标 100% 视觉单调一致！）
    final DecimalMoney primaryMoneyRaw = isFlatAmountMode
        ? (effectiveBookConverted ?? bill.amount)
        : bill.amount;
    final String primaryPrefix = isFlatAmountMode ? basePrefix : origPrefix;

    final SignedBillAccountingDisplay accounting =
        bill.resolveAccountingDisplay(targetAmount: primaryMoneyRaw);

    final AmountSemanticTone primaryTone = switch (accounting.flowDirection) {
      AccountingFlowDirection.inflow => AmountSemanticTone.positiveInflow,
      AccountingFlowDirection.outflow => AmountSemanticTone.negativeOutflow,
      AccountingFlowDirection.transfer => AmountSemanticTone.transfer,
      AccountingFlowDirection.neutral => AmountSemanticTone.neutral,
    };

    // #billId 入账回执高亮：严格使用 58 色青绿语义底（亮 #F0FDFA / #0F766E，暗 #082421 / #2DD4BF）
    final Color cardBg = isHighlighted
        ? semantic.systemSuccessTeal.tintSurface
        : surfaces.cardPrimary;
    final Color cardBorder = isHighlighted
        ? semantic.systemSuccessTeal.foreground
        : surfaces.cardDivider;

    return KeyedSubtree(
      key: _keyForBillRow(bill.billId),
      child: DecoratedBox(
        key: ValueKey<String>('bill_row_card_${bill.billId}'),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(
            color: cardBorder,
            width: isHighlighted ? 2.0 : 1.0,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (isHighlighted) ...<Widget>[
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8.0,
                  runSpacing: 4.0,
                  children: <Widget>[
                    Text(
                      state.detailSheetBillId == bill.billId
                          ? '✓ 入账回执直达详情 #${bill.billId}'
                          : '✓ 回执定位焦点 #${bill.billId}',
                      key: ValueKey<String>(
                        'bill_row_highlighted_${bill.billId}',
                      ),
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w700,
                        color: semantic.systemSuccessTeal.foreground,
                      ),
                    ),
                    if (state.detailSheetBillId == bill.billId)
                      HigActionChip(
                        key: ValueKey<String>(
                          'bill_detail_sheet_close_${bill.billId}',
                        ),
                        label: '收起详情',
                        semanticCard: semantic.systemSuccessTeal,
                        onTap: widget.cubit.closeFocusedBillDetailSheet,
                      ),
                  ],
                ),
                const SizedBox(height: 6.0),
              ],
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10.0,
                runSpacing: 6.0,
                children: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        state.apiXray
                            ? '${bill.title} (#${bill.billId} · billType=${bill.billType})'
                            : bill.title,
                        style: TextStyle(
                          fontSize: 15.0,
                          fontWeight: FontWeight.w700,
                          color: surfaces.primaryInk,
                        ),
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        '${bill.capability.labelZh} · ${bill.displayCategorySummary} · 成员：${bill.displayMemberNames}',
                        key: ValueKey<String>(
                          'bill_meta_line_${bill.billId}',
                        ),
                        style: TextStyle(
                          fontSize: 12.0,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      if (isFlatAmountMode)
                        Wrap(
                          alignment: WrapAlignment.end,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              '本位币 ',
                              style: TextStyle(
                                fontSize: 11.0,
                                fontWeight: FontWeight.w600,
                                color: surfaces.mutedInk,
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: SensitiveAmountText(
                                key: ValueKey<String>(
                                  'bill_primary_book_amount_${bill.billId}',
                                ),
                                money: effectiveBookConverted ?? bill.amount,
                                currencyPrefix: basePrefix,
                                tone: primaryTone,
                                style: const TextStyle(
                                  fontSize: 17.0,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        )
                      else
                        Wrap(
                          alignment: WrapAlignment.end,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            if (accounting.semanticPrefix.isNotEmpty)
                              Text(
                                '${accounting.semanticPrefix} ',
                                key: ValueKey<String>(
                                  'bill_accounting_prefix_${bill.billId}',
                                ),
                                style: TextStyle(
                                  fontSize: 13.0,
                                  fontWeight: FontWeight.w700,
                                  color: surfaces.secondaryInk,
                                ),
                              ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: SensitiveAmountText(
                                key: ValueKey<String>(
                                  'bill_primary_orig_amount_${bill.billId}',
                                ),
                                money: accounting.signedDisplayMoney,
                                currencyPrefix: primaryPrefix,
                                forcePlusSign: accounting.forcePlusSign,
                                tone: primaryTone,
                                style: const TextStyle(
                                  fontSize: 16.0,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),

                      // 副行跨币种流向：全部通过 SensitiveAmountText 渲染，确保 hideAmounts 100% 零原值泄漏！
                      if (bill.hasCrossCurrencyDetail(
                        bookBaseCurrency: baseCurr,
                      )) ...<Widget>[
                        const SizedBox(height: 3.0),
                        Wrap(
                          key: ValueKey<String>(
                            'bill_secondary_cross_currency_${bill.billId}',
                          ),
                          spacing: 4.0,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              '原币',
                              style: TextStyle(
                                fontSize: 11.0,
                                color: surfaces.mutedInk,
                              ),
                            ),
                            SensitiveAmountText(
                              money: bill.amount,
                              currencyPrefix: bill.currencyCode,
                              style: TextStyle(
                                fontSize: 11.0,
                                color: surfaces.mutedInk,
                              ),
                            ),
                            if (bill.convertedAmount != null &&
                                (bill.toCurrencyCode ?? '').isNotEmpty) ...<Widget>[
                              Text(
                                '→',
                                style: TextStyle(
                                  fontSize: 11.0,
                                  color: surfaces.mutedInk,
                                ),
                              ),
                              SensitiveAmountText(
                                money: bill.convertedAmount!,
                                currencyPrefix: bill.toCurrencyCode!,
                                style: TextStyle(
                                  fontSize: 11.0,
                                  color: surfaces.mutedInk,
                                ),
                              ),
                            ] else if (!isFlatAmountMode &&
                                effectiveBookConverted != null) ...<Widget>[
                              Text(
                                '≈ 本币',
                                style: TextStyle(
                                  fontSize: 11.0,
                                  color: surfaces.mutedInk,
                                ),
                              ),
                              SensitiveAmountText(
                                money: effectiveBookConverted,
                                currencyPrefix: basePrefix,
                                style: TextStyle(
                                  fontSize: 11.0,
                                  color: surfaces.mutedInk,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6.0),
              Wrap(
                spacing: 10.0,
                runSpacing: 4.0,
                children: <Widget>[
                  Text(
                    bill.tradeTime,
                    style: TextStyle(
                      fontSize: 11.0,
                      color: surfaces.mutedInk,
                      fontFeatures: HigTextStyles.tabularFigureFeatures,
                    ),
                  ),
                  if (bill.accountName.isNotEmpty)
                    Text(
                      bill.billType == 3 && bill.toAccountName.isNotEmpty
                          ? '${bill.accountName} → ${bill.toAccountName}'
                          : bill.accountName,
                      style: TextStyle(
                        fontSize: 11.0,
                        color: surfaces.mutedInk,
                      ),
                    ),
                  if (bill.payeeName.isNotEmpty)
                    Text(
                      '商户：${bill.payeeName}',
                      style: TextStyle(
                        fontSize: 11.0,
                        color: surfaces.mutedInk,
                      ),
                    ),
                  if (bill.orderId != null)
                    Text(
                      '关联单据 #${bill.orderId}',
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w600,
                        color: semantic.orderIndigo.foreground,
                      ),
                    ),
                  for (final BillTagItemDto tag in bill.tagList)
                    Text(
                      '#${tag.tagName}',
                      style: TextStyle(
                        fontSize: 11.0,
                        color: semantic.focusBlue.foreground,
                      ),
                    ),
                ],
              ),

              if (bill.extras.isNotEmpty) ...<Widget>[
                const SizedBox(height: 6.0),
                Wrap(
                  spacing: 10.0,
                  runSpacing: 4.0,
                  children: <Widget>[
                    for (final BillExtraItemDto ex in bill.extras)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            '${ex.extraTypeLabelZh} ',
                            style: TextStyle(
                              fontSize: 11.0,
                              color: surfaces.mutedInk,
                            ),
                          ),
                          SensitiveAmountText(
                            money: ex.amount,
                            currencyPrefix: origPrefix,
                            style: TextStyle(
                              fontSize: 11.0,
                              color: surfaces.secondaryInk,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],

              if (bill.remark.isNotEmpty) ...<Widget>[
                const SizedBox(height: 4.0),
                Text(
                  '备注：${bill.remark}',
                  style: TextStyle(
                    fontSize: 11.0,
                    color: surfaces.mutedInk,
                  ),
                ),
              ],

              const SizedBox(height: 10.0),
              // 行级高频动作条（全部 >= 44x44pt，VISITOR=3 灰态禁用且 0 发包，ADJUST=4 隐藏确认/计入开关）
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  if (!isAdjustImmutable) ...<Widget>[
                    HigButton(
                      key: ValueKey<String>(
                        'bill_action_confirm_${bill.billId}',
                      ),
                      label: bill.confirm ? '已确认' : '确认入账',
                      variant: bill.confirm
                          ? HigButtonVariant.secondary
                          : HigButtonVariant.primary,
                      onPressed: (!canMutate || isMutating)
                          ? null
                          : () => widget.cubit.toggleBillConfirm(bill),
                    ),
                    HigButton(
                      key: ValueKey<String>(
                        'bill_action_include_${bill.billId}',
                      ),
                      label: bill.include ? '计入统计' : '不计统计',
                      variant: HigButtonVariant.secondary,
                      onPressed: (!canMutate || isMutating)
                          ? null
                          : () => widget.cubit.toggleBillInclude(bill),
                    ),
                  ],
                  if (!state.recycleBinMode &&
                      bill.billType != 4 &&
                      bill.billType != 6 &&
                      !(bill.capability.requiresOrderV2ForEditOrCopy &&
                          bill.orderId == null)) ...<Widget>[
                    HigButton(
                      key: ValueKey<String>(
                        'bill_action_edit_${bill.billId}',
                      ),
                      label: '编辑',
                      variant: HigButtonVariant.secondary,
                      onPressed: (!canMutate || isMutating)
                          ? null
                          : () {
                              widget.cubit.requestEditBillInQuickAdd(bill);
                              widget.onOpenQuickAddSheet?.call();
                            },
                    ),
                    HigButton(
                      key: ValueKey<String>(
                        'bill_action_copy_${bill.billId}',
                      ),
                      label: '复制同款',
                      variant: HigButtonVariant.secondary,
                      onPressed: (!canMutate || isMutating)
                          ? null
                          : () {
                              widget.cubit.requestCopyBillInQuickAdd(bill);
                              widget.onOpenQuickAddSheet?.call();
                            },
                    ),
                  ],
                  if (bill.hasFile)
                    HigActionChip(
                      key: ValueKey<String>(
                        'bill_action_attachments_${bill.billId}',
                      ),
                      label: '票据附件',
                      leadingIcon: Icons.attachment_outlined,
                      semanticCard: semantic.focusBlue,
                      onTap: () =>
                          widget.cubit.openBillAttachmentsLightbox(bill),
                    ),
                  if (!isPendingDeleteConfirm)
                    HigButton(
                      key: ValueKey<String>(
                        'bill_action_delete_request_${bill.billId}',
                      ),
                      label: '删除',
                      variant: HigButtonVariant.secondary,
                      onPressed: (!canMutate || isMutating)
                          ? null
                          : () =>
                              widget.cubit.requestDeleteConfirmation(bill.billId),
                    )
                  else ...<Widget>[
                    HigButton(
                      key: ValueKey<String>(
                        'bill_action_delete_confirm_${bill.billId}',
                      ),
                      label: '确认删除',
                      variant: HigButtonVariant.danger,
                      onPressed: (!canMutate || isMutating)
                          ? null
                          : () => widget.cubit.confirmAndRemoveBill(bill),
                    ),
                    HigButton(
                      key: ValueKey<String>(
                        'bill_action_delete_cancel_${bill.billId}',
                      ),
                      label: '取消',
                      variant: HigButtonVariant.secondary,
                      onPressed: () =>
                          widget.cubit.cancelDeleteConfirmation(),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterSectionLabel({
    required FortuneSurfacePalette surfaces,
    required String normal,
    required String xray,
    required bool isXray,
  }) {
    return Text(
      isXray ? xray : normal,
      style: TextStyle(
        fontSize: 12.0,
        fontWeight: FontWeight.w700,
        color: surfaces.secondaryInk,
      ),
    );
  }

  Widget _buildPlainTextField({
    required Key key,
    required TextEditingController controller,
    required String label,
    required String hint,
    required FortuneSurfacePalette surfaces,
    TextInputType? keyboardType,
  }) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: 120.0,
        minHeight: HigTouchTargets.minInteractiveDimension,
      ),
      child: TextField(
        key: key,
        controller: controller,
        keyboardType: keyboardType,
        style: TextStyle(fontSize: 13.0, color: surfaces.primaryInk),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          hintMaxLines: 2,
          filled: true,
          fillColor: surfaces.insetSurface,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide(color: surfaces.inputBorder),
          ),
        ),
      ),
    );
  }

  Widget _buildMultiDictionaryChips({
    required String keyPrefix,
    required List<FilterDictionaryOptionDto> options,
    required Set<int> selectedSet,
    required String emptyHint,
    required bool xray,
    required FortuneSurfacePalette surfaces,
    required ValueChanged<int> onToggle,
    bool prefixHash = false,
  }) {
    if (options.isEmpty) {
      return Text(
        emptyHint,
        style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
      );
    }
    return Wrap(
      spacing: 8.0,
      runSpacing: 8.0,
      children: <Widget>[
        for (final FilterDictionaryOptionDto opt in options)
          HigActionChip(
            key: ValueKey<String>('${keyPrefix}_${opt.id}'),
            label: xray
                ? '${prefixHash ? "#" : ""}${opt.displayLabel} (#${opt.id})'
                : '${prefixHash ? "#" : ""}${opt.displayLabel}',
            selected: selectedSet.contains(opt.id),
            onTap: () => onToggle(opt.id),
          ),
      ],
    );
  }

  Widget _buildBannerCard({
    required Key key,
    required SemanticColorCard card,
    required String text,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return DecoratedBox(
      key: key,
      decoration: BoxDecoration(
        color: card.tintSurface,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: card.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10.0,
          runSpacing: 8.0,
          children: <Widget>[
            Text(
              text,
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: card.foreground,
              ),
            ),
            if (actionLabel != null && onAction != null)
              HigActionChip(
                label: actionLabel,
                semanticCard: card,
                onTap: onAction,
              ),
          ],
        ),
      ),
    );
  }
}

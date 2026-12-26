import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/bills/application/bills_stream_cubit.dart';

/// `L2` 主流水时间轴与大额平铺分析台（13 项 `>= 44×44pt` 筛选控件映射 17 参数 + 双同向键集分页 + `#billId` 青绿聚焦）。
///
/// 【UI-P2 重构不变量 / 防误报】
/// 筛选抽屉内全部高基数集合（账户、12 类流水类型、三级收支分类、三级交易标签、记账成员、交易对象）
/// 统一采用 `FbPickerSummaryRow` 按需唤起 `FbSearchablePickerSheet` / `FbHierarchicalPickerSheet`，
/// 17 个查询与排序参数契约 100% 保持不变，彻底消灭抽屉内平铺百枚药丸墙。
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
    if (mounted &&
        widget.cubit.state.validationOrActionError == null &&
        widget.cubit.state.isFilterPanelExpanded) {
      widget.cubit.toggleFilterPanelExpanded();
    }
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
    final String clean = FbCurrencyDisplayHelper.extractCleanIsoCode(code);
    return switch (clean) {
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
          final bool canMutate =
              scopeState.bookCapabilities.canWriteBillsAndOrders;

          final double textScale =
              MediaQuery.textScalerOf(context).scale(10.0) / 10.0;
          final double bottomDockSafePad =
              118.0 + (textScale > 1.0 ? (textScale - 1.0) * 56.0 : 0.0);

          final Widget streamScroll = SingleChildScrollView(
            key: const ValueKey<String>('bills_stream_stage_scroll'),
            controller: _scrollController,
            padding:
                EdgeInsets.fromLTRB(16.0, 16.0, 16.0, bottomDockSafePad),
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
                        ? '汇率提示：当前账本有 ${state.fxQuarantinedCount} 笔未配置汇率的外币历史流水暂未计入本位币汇总，在汇率中心补齐后将自动更新。'
                        : '汇率提示：当前账本有未配置汇率的外币历史流水暂未计入本位币汇总，在汇率中心补齐后将自动更新。',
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
                    text: '入账回执定位：已定位到目标流水',
                    actionLabel: '滚动至此笔',
                    onAction: () =>
                        _scrollToHighlightedBill(state.highlightedBillId!),
                  ),
                  const SizedBox(height: 10.0),
                ],

                if (state.isLoadingFirstPage)
                  const HigDecoupledPulseSkeleton(
                    key: ValueKey<String>('bills_loading_skeleton'),
                    statusLabel: '正在加载账单流水...',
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
                        ? '可清空筛选条件查看全账本记录'
                        : '点击新建记账即可录入第一笔账单',
                    actionLabel:
                        state.filter.hasAnyActiveFilter ? '清空全部筛选' : null,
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

          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              streamScroll,
              if (state.isFilterPanelExpanded)
                Positioned.fill(
                  child: _build13FiltersModalDrawerOverlay(
                    context: context,
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                  ),
                ),
            ],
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
    final int activeFilters = state.filter.activeFilterControlCount;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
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
                        labelText: '标题搜索',
                        hintText: '搜索账单标题关键字',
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
                const SizedBox(width: 8.0),
                HigActionChip(
                  key: const ValueKey<String>('bills_toggle_13_filters_chip'),
                  label: activeFilters > 0 ? '筛选 ($activeFilters)' : '筛选',
                  selected: state.isFilterPanelExpanded || activeFilters > 0,
                  leadingIcon: Icons.tune_rounded,
                  onTap: () => widget.cubit.toggleFilterPanelExpanded(),
                ),
              ],
            ),
            const SizedBox(height: 10.0),
            if (state.timeoutFlatVerifyMode)
              HigActionChip(
                key: const ValueKey<String>(
                  'bills_sort_locked_flat_verify_pill',
                ),
                label: '排序：最新交易时间（核对中）',
                selected: true,
                semanticCard: semantic.pendingAmber,
              )
            else
              HigSegmentedControl<BillSortColumn>(
                key: const ValueKey<String>('bills_sort_segmented_control'),
                selectedValue: state.filter.orderColumn,
                onChanged: widget.cubit.switchSortColumn,
                items: const <HigSegmentItem<BillSortColumn>>[
                  HigSegmentItem<BillSortColumn>(
                    value: BillSortColumn.tradeTime,
                    label: '按日分组',
                    itemKey: ValueKey<String>('bills_sort_trade_time_chip'),
                  ),
                  HigSegmentItem<BillSortColumn>(
                    value: BillSortColumn.convertedAmount,
                    label: '大额平铺',
                    itemKey: ValueKey<String>(
                      'bills_sort_converted_amount_chip',
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 10.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  '共 ${state.totalCount} 笔${state.recycleBinMode ? "（回收站）" : ""}',
                  key: const ValueKey<String>('bills_total_count_badge'),
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    color: surfaces.mutedInk,
                    fontFeatures: HigTextStyles.tabularFigureFeatures,
                  ),
                ),
                Wrap(
                  spacing: 6.0,
                  runSpacing: 6.0,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    if (!state.timeoutFlatVerifyMode)
                      HigActionChip(
                        key: const ValueKey<String>(
                          'bills_sort_direction_chip',
                        ),
                        label: state.filter.orderDirection.labelZh,
                        onTap: () => widget.cubit.toggleSortDirection(),
                      ),
                    HigActionChip(
                      key: const ValueKey<String>(
                        'bills_toggle_recycle_bin_view_chip',
                      ),
                      label: state.recycleBinMode ? '返回主流水' : '回收站',
                      selected: state.recycleBinMode,
                      onTap: () => widget.cubit
                          .setRecycleBinViewMode(!state.recycleBinMode),
                    ),
                    Semantics(
                      button: true,
                      enabled: !state.isExportingDualCurrencyCsv,
                      excludeSemantics: true,
                      label: '导出当前筛选流水双币种对账 CSV',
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
                                    color:
                                        semantic.systemSuccessTeal.foreground,
                                  ),
                                  const SizedBox(width: 6.0),
                                  BalancedCjkLabel(
                                    state.isExportingDualCurrencyCsv
                                        ? '正在导出...'
                                        : '导出对账 CSV',
                                    style: TextStyle(
                                      fontSize: 12.0,
                                      fontWeight: FontWeight.w600,
                                      height: 1.25,
                                      color:
                                          semantic.systemSuccessTeal.foreground,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (activeFilters > 0) ...<Widget>[
              const SizedBox(height: 8.0),
              Wrap(
                spacing: 8.0,
                runSpacing: 6.0,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    '已启用 $activeFilters 项筛选条件',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: semantic.focusBlue.foreground,
                    ),
                  ),
                  HigActionChip(
                    key: const ValueKey<String>(
                      'bills_clear_all_13_filters_chip',
                    ),
                    label: '清除筛选',
                    semanticCard: semantic.pendingAmber,
                    onTap: () => widget.cubit.clearAll13Filters(),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 独立全高模态筛选抽屉（遮罩 + 顶部固定标题关闭栏 + 中间独立滚动 13 维筛选器 + 底部常驻粘性「重置 / 应用筛选」栏）。
  Widget _build13FiltersModalDrawerOverlay({
    required BuildContext context,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final String prefix = _currencyPrefixFor(state.baseCurrency);
    final int draftCount = _countDraftActiveFilters();

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.cubit.toggleFilterPanelExpanded,
          child: ColoredBox(
            color: HigColorTokens.oledCanvasDark.withValues(alpha: 0.42),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680.0),
            child: FractionallySizedBox(
              heightFactor: 0.90,
              child: Material(
                key: const ValueKey<String>('bills_13_filters_drawer_panel'),
                color: surfaces.sheetNeutral,
                shape: RoundedRectangleBorder(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24.0),
                  ),
                  side: BorderSide(color: surfaces.cardDivider),
                ),
                clipBehavior: Clip.antiAlias,
                child: SafeArea(
                  top: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16.0, 12.0, 12.0, 10.0),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: BalancedCjkLabel(
                                draftCount > 0
                                    ? '筛选流水（已选 $draftCount 项）'
                                    : '筛选流水',
                                style: TextStyle(
                                  fontSize: 16.0,
                                  fontWeight: FontWeight.w700,
                                  color: surfaces.primaryInk,
                                ),
                              ),
                            ),
                            HigActionChip(
                              key: const ValueKey<String>(
                                'bills_drawer_header_reset_chip',
                              ),
                              label: '清空',
                              onTap: () async {
                                await widget.cubit.clearAll13Filters();
                              },
                            ),
                            const SizedBox(width: 6.0),
                            HigTouchTarget(
                              key: const ValueKey<String>(
                                'bills_close_13_filters_btn',
                              ),
                              semanticsLabel: '关闭筛选面板',
                              onTap: widget.cubit.toggleFilterPanelExpanded,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: surfaces.insetSurface,
                                  borderRadius: BorderRadius.circular(12.0),
                                ),
                                child: SizedBox(
                                  width: 36.0,
                                  height: 36.0,
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 18.0,
                                    color: surfaces.primaryInk,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1.0, color: surfaces.cardDivider),
                      Expanded(
                        child: SingleChildScrollView(
                          key: const ValueKey<String>(
                            'bills_13_filters_drawer_scroll',
                          ),
                          padding: const EdgeInsets.fromLTRB(
                            16.0,
                            12.0,
                            16.0,
                            16.0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[

            _buildFilterSectionLabel(surfaces: surfaces, normal: '起止交易日期'),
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
                    label: '起始日期',
                    hint: '如 2026-01-01',
                    surfaces: surfaces,
                  ),
                ),
                SizedBox(
                  width: 200.0,
                  child: _buildPlainTextField(
                    key: const ValueKey<String>('bills_filter_1_end_date'),
                    controller: _endDateController,
                    label: '结束日期',
                    hint: '如 2026-12-31',
                    surfaces: surfaces,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12.0),

            _buildFilterSectionLabel(
              surfaces: surfaces,
              normal: '金额区间（支持负数筛退款）',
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
                    labelText: '最小原币金额',
                    hintText: '支持负数如 -500.00',
                  ),
                ),
                SizedBox(
                  width: 200.0,
                  child: SensitiveAmountField(
                    key: const ValueKey<String>('bills_filter_2_amount_max'),
                    controller: _amountMaxController,
                    currencyPrefix: prefix,
                    labelText: '最大原币金额',
                    hintText: '输入上限金额',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12.0),

            FbPickerSummaryRow(
              key: const ValueKey<String>('bills_filter_3_account_picker'),
              leadingIcon: Icons.account_balance_wallet_outlined,
              label: '资金账户',
              summaryText: _resolveDraftAccountSummary(state.enabledAccounts),
              isPlaceholder: _draftAccountId == null,
              onTap: () => _openFilterAccountSheet(context, state),
            ),
            const SizedBox(height: 8.0),
            FbPickerSummaryRow(
              key: const ValueKey<String>('bills_filter_4_bill_types_picker'),
              leadingIcon: Icons.swap_vert_rounded,
              label: '流水类型',
              summaryText: _resolveDraftBillTypesSummary(),
              isPlaceholder: _draftBillTypes.isEmpty,
              onTap: () => _openFilterBillTypesSheet(context),
            ),
            const SizedBox(height: 8.0),
            FbPickerSummaryRow(
              key: const ValueKey<String>('bills_filter_5_category_picker'),
              leadingIcon: Icons.category_outlined,
              label: '收支分类',
              summaryText: _resolveMultiDictSummary(
                options: state.dictionaries.categories,
                selectedIds: _draftCategoryIds,
                allLabel: '全部分类',
              ),
              isPlaceholder: _draftCategoryIds.isEmpty,
              onTap: () => _openFilterHierarchySheet(
                context: context,
                title: '筛选收支分类',
                searchHint: '搜索分类名称或上级路径',
                options: state.dictionaries.categories,
                selectedIds: _draftCategoryIds,
                keyPrefix: 'bills_filter_5_category',
                onApplied: (Set<int> next) => setState(() {
                  _draftCategoryIds
                    ..clear()
                    ..addAll(next);
                }),
              ),
            ),
            const SizedBox(height: 8.0),
            FbPickerSummaryRow(
              key: const ValueKey<String>('bills_filter_6_tag_picker'),
              leadingIcon: Icons.sell_outlined,
              label: '交易标签',
              summaryText: _resolveMultiDictSummary(
                options: state.dictionaries.tags,
                selectedIds: _draftTagIds,
                allLabel: '全部标签',
                prefixHash: true,
              ),
              isPlaceholder: _draftTagIds.isEmpty,
              onTap: () => _openFilterHierarchySheet(
                context: context,
                title: '筛选交易标签',
                searchHint: '搜索标签名称',
                options: state.dictionaries.tags,
                selectedIds: _draftTagIds,
                keyPrefix: 'bills_filter_6_tag',
                onApplied: (Set<int> next) => setState(() {
                  _draftTagIds
                    ..clear()
                    ..addAll(next);
                }),
              ),
            ),
            const SizedBox(height: 8.0),
            FbPickerSummaryRow(
              key: const ValueKey<String>('bills_filter_7_member_picker'),
              leadingIcon: Icons.people_outline_rounded,
              label: '记账成员',
              summaryText: _resolveMultiDictSummary(
                options: state.dictionaries.members,
                selectedIds: _draftMemberIds,
                allLabel: '全部成员',
              ),
              isPlaceholder: _draftMemberIds.isEmpty,
              onTap: () => _openFilterMembersSheet(context, state),
            ),
            const SizedBox(height: 8.0),
            FbPickerSummaryRow(
              key: const ValueKey<String>('bills_filter_8_payee_picker'),
              leadingIcon: Icons.storefront_outlined,
              label: '交易对象',
              summaryText: _resolveDraftPayeeSummary(state.dictionaries.payees),
              isPlaceholder: _draftPayeeId == null,
              onTap: () => _openFilterPayeeSheet(context, state),
            ),
            const SizedBox(height: 12.0),

            _buildFilterSectionLabel(
              surfaces: surfaces,
              normal: '标题与备注关键字',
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
                    label: '标题关键字',
                    hint: '仅匹配账单标题',
                    surfaces: surfaces,
                  ),
                ),
                SizedBox(
                  width: 220.0,
                  child: _buildPlainTextField(
                    key: const ValueKey<String>('bills_filter_10_remark'),
                    controller: _drawerRemarkController,
                    label: '备注关键字',
                    hint: '仅匹配账单备注',
                    surfaces: surfaces,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12.0),

            _buildFilterSectionLabel(surfaces: surfaces, normal: '确认状态'),
            const SizedBox(height: 6.0),
            HigSegmentedControl<bool?>(
              selectedValue: _draftConfirm,
              onChanged: (bool? v) => setState(() => _draftConfirm = v),
              items: const <HigSegmentItem<bool?>>[
                HigSegmentItem<bool?>(
                  value: null,
                  label: '全部状态',
                  itemKey: ValueKey<String>('bills_filter_11_confirm_all'),
                ),
                HigSegmentItem<bool?>(
                  value: true,
                  label: '已确认',
                  itemKey: ValueKey<String>('bills_filter_11_confirm_true'),
                ),
                HigSegmentItem<bool?>(
                  value: false,
                  label: '待确认',
                  itemKey: ValueKey<String>('bills_filter_11_confirm_false'),
                ),
              ],
            ),
            const SizedBox(height: 12.0),

            _buildFilterSectionLabel(surfaces: surfaces, normal: '统计状态'),
            const SizedBox(height: 6.0),
            HigSegmentedControl<bool?>(
              selectedValue: _draftInclude,
              onChanged: (bool? v) => setState(() => _draftInclude = v),
              items: const <HigSegmentItem<bool?>>[
                HigSegmentItem<bool?>(
                  value: null,
                  label: '全部口径',
                  itemKey: ValueKey<String>('bills_filter_12_include_all'),
                ),
                HigSegmentItem<bool?>(
                  value: true,
                  label: '计入统计',
                  itemKey: ValueKey<String>('bills_filter_12_include_true'),
                ),
                HigSegmentItem<bool?>(
                  value: false,
                  label: '不计入统计',
                  itemKey: ValueKey<String>('bills_filter_12_include_false'),
                ),
              ],
            ),
            const SizedBox(height: 12.0),

            _buildFilterSectionLabel(
              surfaces: surfaces,
              normal: '关联报销/借贷单据与附件',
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
                    label: '关联单据编号',
                    hint: '输入单据数字编号',
                    keyboardType: TextInputType.number,
                    surfaces: surfaces,
                  ),
                ),
                HigActionChip(
                  key: const ValueKey<String>('bills_filter_13_has_file_chip'),
                  label: '仅看含票据附件',
                  selected: _draftFileInclude == true,
                  onTap: () => setState(() {
                    _draftFileInclude = _draftFileInclude == true ? null : true;
                  }),
                ),
              ],
            ),
                            ],
                          ),
                        ),
                      ),
                      Divider(height: 1.0, color: surfaces.cardDivider),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16.0, 10.0, 16.0, 12.0),
                        child: Wrap(
                          spacing: 10.0,
                          runSpacing: 8.0,
                          alignment: WrapAlignment.end,
                          children: <Widget>[
                            HigButton(
                              key: const ValueKey<String>(
                                'bills_drawer_reset_13_filters_btn',
                              ),
                              label: '重置',
                              variant: HigButtonVariant.secondary,
                              onPressed: () async {
                                await widget.cubit.clearAll13Filters();
                              },
                            ),
                            HigButton(
                              key: const ValueKey<String>(
                                'bills_apply_13_filters_btn',
                              ),
                              label: '应用筛选',
                              leadingIcon: Icons.check_outlined,
                              onPressed: _submitDraft13Filters,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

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

  /// 弱网超时两步严格状态分离的人工核对横幅（对齐门禁 `G-M3-04`）。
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
          return DecoratedBox(
            key: const ValueKey<String>('weaknet_step1_pending_amber_banner'),
            decoration: BoxDecoration(
              color: semantic.pendingAmber.tintSurface,
              borderRadius: BorderRadius.circular(20.0),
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
                    '待核对记录：${pending.title} · $maskedAmt ${pending.currencyCode}',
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

        final bool unlockEnabled = !pending.requiresLegacyDuplicateRiskAck ||
            state.legacyDuplicateRiskAckChecked;

        return DecoratedBox(
          key: const ValueKey<String>('weaknet_step2_flat_reconcile_banner'),
          decoration: BoxDecoration(
            color: semantic.pendingAmber.tintSurface,
            borderRadius: BorderRadius.circular(20.0),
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
                                '我已核对最新流水列表确认该笔未入账，继续重新提交',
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

  Widget _buildPreVerifyFilterSnapshotRestoreBar({
    required BillsStreamState state,
    required FortuneSurfacePalette surfaces,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('weaknet_restore_filters_bar'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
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
              '人工核对已完成，可一键还原核对前的筛选与排序条件',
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
                  label: '恢复原筛选条件',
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

  static String _formatCompactBillClock(String rawTradeTime) {
    final String clean = rawTradeTime.trim();
    final RegExpMatch? m = RegExp(r'(\d{2}:\d{2})').firstMatch(clean);
    if (m != null) {
      return m.group(1)!;
    }
    return clean;
  }

  Future<void> _showBillRowActionSheet({
    required BuildContext context,
    required FortuneBillDto bill,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool canMutate,
    required bool isMutating,
    required bool isAdjustImmutable,
    required String origPrefix,
  }) async {
    final bool canEditOrCopy = !state.recycleBinMode &&
        bill.billType != 4 &&
        bill.billType != 6 &&
        !(bill.capability.requiresOrderV2ForEditOrCopy && bill.orderId == null);

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: surfaces.sheetNeutral,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22.0)),
      ),
      builder: (BuildContext sheetContext) {
        return Material(
          color: surfaces.sheetNeutral,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22.0)),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 18.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    bill.title,
                    style: TextStyle(
                      fontSize: 16.0,
                      fontWeight: FontWeight.w700,
                      color: surfaces.primaryInk,
                    ),
                  ),
                  const SizedBox(height: 4.0),
                  Text(
                    <String>[
                      bill.tradeTime,
                      bill.capability.labelZh,
                      bill.displayCategorySummary,
                      if (bill.accountName.isNotEmpty &&
                          bill.billType == 3 &&
                          bill.toAccountName.isNotEmpty)
                        '${bill.accountName} → ${bill.toAccountName}'
                      else if (bill.accountName.isNotEmpty)
                        bill.accountName,
                      if (bill.payeeName.isNotEmpty) bill.payeeName,
                      '成员：${bill.displayMemberNames}',
                    ].join(' · '),
                    style: TextStyle(
                      fontSize: 12.0,
                      color: surfaces.secondaryInk,
                    ),
                  ),
                  if (bill.tagList.isNotEmpty || bill.orderId != null) ...<
                      Widget>[
                    const SizedBox(height: 6.0),
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 4.0,
                      children: <Widget>[
                        if (bill.orderId != null)
                          Text(
                            '关联报销/借贷单据',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: semantic.orderIndigo.foreground,
                            ),
                          ),
                        for (final BillTagItemDto tag in bill.tagList.take(8))
                          Text(
                            '#${tag.tagName}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: semantic.focusBlue.foreground,
                            ),
                          ),
                      ],
                    ),
                  ],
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
                                  fontSize: 11.5,
                                  color: surfaces.mutedInk,
                                ),
                              ),
                              SensitiveAmountText(
                                money: ex.amount,
                                currencyPrefix: origPrefix,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: surfaces.secondaryInk,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                  if (bill.remark.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 6.0),
                    Text(
                      '备注：${bill.remark}',
                      style: TextStyle(
                        fontSize: 12.0,
                        color: surfaces.mutedInk,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14.0),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: <Widget>[
                      if (canEditOrCopy) ...<Widget>[
                        HigButton(
                          key: ValueKey<String>(
                            'bill_action_edit_${bill.billId}',
                          ),
                          label: '编辑',
                          variant: HigButtonVariant.secondary,
                          onPressed: (!canMutate || isMutating)
                              ? null
                              : () {
                                  Navigator.of(sheetContext).pop();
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
                                  Navigator.of(sheetContext).pop();
                                  widget.cubit.requestCopyBillInQuickAdd(bill);
                                  widget.onOpenQuickAddSheet?.call();
                                },
                        ),
                      ],
                      if (!isAdjustImmutable) ...<Widget>[
                        HigButton(
                          key: ValueKey<String>(
                            'bill_action_include_${bill.billId}',
                          ),
                          label: bill.include ? '设为不计统计' : '设为计入统计',
                          variant: HigButtonVariant.secondary,
                          onPressed: (!canMutate || isMutating)
                              ? null
                              : () {
                                  Navigator.of(sheetContext).pop();
                                  widget.cubit.toggleBillInclude(bill);
                                },
                        ),
                        if (bill.confirm)
                          HigButton(
                            key: ValueKey<String>(
                              'bill_action_confirm_${bill.billId}',
                            ),
                            label: '设为待确认',
                            variant: HigButtonVariant.secondary,
                            onPressed: (!canMutate || isMutating)
                                ? null
                                : () {
                                    Navigator.of(sheetContext).pop();
                                    widget.cubit.toggleBillConfirm(bill);
                                  },
                          ),
                      ],
                      if (bill.hasFile)
                        HigButton(
                          key: ValueKey<String>(
                            'bill_sheet_attachments_${bill.billId}',
                          ),
                          label: '查看票据附件',
                          variant: HigButtonVariant.secondary,
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            widget.cubit.openBillAttachmentsLightbox(bill);
                          },
                        ),
                      HigButton(
                        key: ValueKey<String>(
                          'bill_action_delete_request_${bill.billId}',
                        ),
                        label: '删除',
                        variant: HigButtonVariant.danger,
                        onPressed: (!canMutate || isMutating)
                            ? null
                            : () {
                                Navigator.of(sheetContext).pop();
                                widget.cubit
                                    .requestDeleteConfirmation(bill.billId);
                              },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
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

    final Color cardBg = isHighlighted
        ? semantic.systemSuccessTeal.tintSurface
        : surfaces.cardPrimary;
    final Color cardBorder = isHighlighted
        ? semantic.systemSuccessTeal.foreground
        : surfaces.cardDivider;

    final SemanticColorCard directionAccent = switch (accounting.flowDirection) {
      AccountingFlowDirection.inflow => semantic.positiveInflow,
      AccountingFlowDirection.outflow => semantic.negativeOutflow,
      AccountingFlowDirection.transfer => semantic.transferPurple,
      AccountingFlowDirection.neutral => semantic.neutralGraphite,
    };
    final IconData leadingIcon = switch (bill.billType) {
      2 || 5 => Icons.south_west_rounded,
      3 => Icons.swap_horiz_rounded,
      4 => Icons.tune_rounded,
      _ => Icons.north_east_rounded,
    };
    final String accountShort = bill.accountName.isEmpty
        ? ''
        : (bill.billType == 3 && bill.toAccountName.isNotEmpty
            ? '${bill.accountName}→${bill.toAccountName}'
            : bill.accountName);
    final String compactClock = isFlatAmountMode
        ? bill.tradeTime
        : _formatCompactBillClock(bill.tradeTime);

    void openSheet() {
      _showBillRowActionSheet(
        context: context,
        bill: bill,
        state: state,
        semantic: semantic,
        surfaces: surfaces,
        canMutate: canMutate,
        isMutating: isMutating,
        isAdjustImmutable: isAdjustImmutable,
        origPrefix: origPrefix,
      );
    }

    return KeyedSubtree(
      key: _keyForBillRow(bill.billId),
      child: DecoratedBox(
        key: ValueKey<String>('bill_row_card_${bill.billId}'),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(
            color: cardBorder,
            width: isHighlighted ? 1.8 : 1.0,
          ),
        ),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: openSheet,
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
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
                            ? '✓ 入账回执直达详情'
                            : '✓ 已定位此笔流水',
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
                  const SizedBox(height: 4.0),
                ],
                Builder(
                  builder: (BuildContext context) {
                    final TextScaler scaler = MediaQuery.textScalerOf(context);
                    final bool isExpandedScale = scaler is HigTypographyScale
                        ? scaler.isExpandedAccessibilityLayout
                        : (scaler.scale(10.0) / 10.0) >= 1.35;

                    final Widget leadingBadge = Container(
                      width: 34.0,
                      height: 34.0,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: directionAccent.tintSurface,
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                      child: Icon(
                        leadingIcon,
                        size: 17.0,
                        color: directionAccent.foreground,
                      ),
                    );

                    final Widget titleAndMeta = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Wrap(
                          spacing: 6.0,
                          runSpacing: 2.0,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              bill.title,
                              maxLines: isExpandedScale ? 2 : 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: surfaces.primaryInk,
                              ),
                            ),
                            if (!bill.include)
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: surfaces.insetSurface,
                                  borderRadius: BorderRadius.circular(6.0),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5.0,
                                    vertical: 1.5,
                                  ),
                                  child: Text(
                                    '不计统计',
                                    style: TextStyle(
                                      fontSize: 10.0,
                                      fontWeight: FontWeight.w600,
                                      color: surfaces.mutedInk,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2.5),
                        Text(
                          <String>[
                            compactClock,
                            bill.displayCategorySummary,
                            if (accountShort.isNotEmpty) accountShort,
                            if (bill.payeeName.isNotEmpty) bill.payeeName,
                            '成员：${bill.displayMemberNames}',
                          ].join(' · '),
                          key: ValueKey<String>(
                            'bill_meta_line_${bill.billId}',
                          ),
                          maxLines: isExpandedScale ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: surfaces.secondaryInk,
                            fontFeatures: HigTextStyles.tabularFigureFeatures,
                          ),
                        ),
                      ],
                    );

                    final Widget amountColumn = Column(
                      crossAxisAlignment: isExpandedScale
                          ? CrossAxisAlignment.start
                          : CrossAxisAlignment.end,
                      children: <Widget>[
                        if (isFlatAmountMode)
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: isExpandedScale
                                ? Alignment.centerLeft
                                : Alignment.centerRight,
                            child: SensitiveAmountText(
                              key: ValueKey<String>(
                                'bill_primary_book_amount_${bill.billId}',
                              ),
                              money: effectiveBookConverted ?? bill.amount,
                              currencyPrefix: basePrefix,
                              tone: primaryTone,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        else
                          Wrap(
                            spacing: 2.0,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              if (accounting.semanticPrefix.isNotEmpty)
                                Text(
                                  '${accounting.semanticPrefix} ',
                                  key: ValueKey<String>(
                                    'bill_accounting_prefix_${bill.billId}',
                                  ),
                                  style: TextStyle(
                                    fontSize: 12.0,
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
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        if (bill.hasCrossCurrencyDetail(
                          bookBaseCurrency: baseCurr,
                        )) ...<Widget>[
                          const SizedBox(height: 2.0),
                          Wrap(
                            key: ValueKey<String>(
                              'bill_secondary_cross_currency_${bill.billId}',
                            ),
                            spacing: 4.0,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              SensitiveAmountText(
                                money: bill.amount,
                                currencyPrefix: bill.currencyCode,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: surfaces.mutedInk,
                                ),
                              ),
                              if (bill.convertedAmount != null &&
                                  (bill.toCurrencyCode ?? '')
                                      .isNotEmpty) ...<Widget>[
                                Text(
                                  '→',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: surfaces.mutedInk,
                                  ),
                                ),
                                SensitiveAmountText(
                                  money: bill.convertedAmount!,
                                  currencyPrefix: bill.toCurrencyCode!,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: surfaces.mutedInk,
                                  ),
                                ),
                              ] else if (!isFlatAmountMode &&
                                  effectiveBookConverted != null) ...<Widget>[
                                Text(
                                  '≈',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: surfaces.mutedInk,
                                  ),
                                ),
                                SensitiveAmountText(
                                  money: effectiveBookConverted,
                                  currencyPrefix: basePrefix,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: surfaces.mutedInk,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ],
                    );

                    final Widget? confirmAction =
                        (!isAdjustImmutable && !bill.confirm)
                            ? HigActionChip(
                                key: ValueKey<String>(
                                  'bill_action_confirm_${bill.billId}',
                                ),
                                label: '确认',
                                semanticCard: semantic.pendingAmber,
                                onTap: (!canMutate || isMutating)
                                    ? null
                                    : () => widget.cubit.toggleBillConfirm(bill),
                              )
                            : null;

                    final Widget? attachmentAction = bill.hasFile
                        ? HigTouchTarget(
                            key: ValueKey<String>(
                              'bill_action_attachments_${bill.billId}',
                            ),
                            semanticsLabel: '查看票据附件',
                            onTap: () =>
                                widget.cubit.openBillAttachmentsLightbox(bill),
                            child: SizedBox(
                              width: 32.0,
                              height: 32.0,
                              child: Icon(
                                Icons.attachment_outlined,
                                size: 17.0,
                                color: semantic.focusBlue.foreground,
                              ),
                            ),
                          )
                        : null;

                    final Widget moreAction = HigTouchTarget(
                      key: ValueKey<String>(
                        'bill_action_more_${bill.billId}',
                      ),
                      semanticsLabel: '更多流水操作 ${bill.title}',
                      onTap: openSheet,
                      child: SizedBox(
                        width: 32.0,
                        height: 32.0,
                        child: Icon(
                          Icons.more_horiz_rounded,
                          size: 18.0,
                          color: surfaces.mutedInk,
                        ),
                      ),
                    );

                    if (!isExpandedScale) {
                      return Row(
                        children: <Widget>[
                          leadingBadge,
                          const SizedBox(width: 10.0),
                          Expanded(child: titleAndMeta),
                          const SizedBox(width: 8.0),
                          amountColumn,
                          if (confirmAction != null) ...<Widget>[
                            const SizedBox(width: 6.0),
                            confirmAction,
                          ],
                          if (attachmentAction != null) ...<Widget>[
                            const SizedBox(width: 4.0),
                            attachmentAction,
                          ],
                          const SizedBox(width: 2.0),
                          moreAction,
                        ],
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            leadingBadge,
                            const SizedBox(width: 10.0),
                            Expanded(child: titleAndMeta),
                            moreAction,
                          ],
                        ),
                        const SizedBox(height: 6.0),
                        Wrap(
                          spacing: 8.0,
                          runSpacing: 6.0,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            amountColumn,
                            Wrap(
                              spacing: 6.0,
                              runSpacing: 4.0,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                ?confirmAction,
                                ?attachmentAction,
                              ],
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
                if (isPendingDeleteConfirm) ...<Widget>[
                  const SizedBox(height: 8.0),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    alignment: WrapAlignment.end,
                    children: <Widget>[
                      HigButton(
                        key: ValueKey<String>(
                          'bill_action_delete_cancel_${bill.billId}',
                        ),
                        label: '取消',
                        variant: HigButtonVariant.secondary,
                        onPressed: widget.cubit.cancelDeleteConfirmation,
                      ),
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
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterSectionLabel({
    required FortuneSurfacePalette surfaces,
    required String normal,
  }) {
    return Text(
      normal,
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

  int _countDraftActiveFilters() {
    int c = 0;
    if (_startDateController.text.trim().isNotEmpty ||
        _endDateController.text.trim().isNotEmpty) {
      c++;
    }
    if (_amountMinController.text.trim().isNotEmpty ||
        _amountMaxController.text.trim().isNotEmpty) {
      c++;
    }
    if (_draftAccountId != null) c++;
    if (_draftBillTypes.isNotEmpty) c++;
    if (_draftCategoryIds.isNotEmpty) c++;
    if (_draftTagIds.isNotEmpty) c++;
    if (_draftMemberIds.isNotEmpty) c++;
    if (_draftPayeeId != null) c++;
    if (_drawerTitleController.text.trim().isNotEmpty) c++;
    if (_drawerRemarkController.text.trim().isNotEmpty) c++;
    if (_draftConfirm != null) c++;
    if (_draftInclude != null) c++;
    if (_orderIdController.text.trim().isNotEmpty ||
        _draftFileInclude == true) {
      c++;
    }
    return c;
  }

  String _resolveDraftAccountSummary(List<EnabledAccountOptionDto> accounts) {
    if (_draftAccountId == null) {
      return '全部账户';
    }
    for (final EnabledAccountOptionDto acc in accounts) {
      if (acc.accountId == _draftAccountId) {
        final String iso =
            FbCurrencyDisplayHelper.extractCleanIsoCode(acc.currencyCode);
        return '${acc.accountName} ($iso)';
      }
    }
    return '已选账户';
  }

  String _resolveDraftBillTypesSummary() {
    if (_draftBillTypes.isEmpty) {
      return '全部类型';
    }
    final List<String> names = <String>[];
    for (final int bt in _draftBillTypes) {
      final BillTypeCapability? cap = BillTypeCapability.registry[bt];
      if (cap != null) {
        names.add(cap.labelZh);
      }
    }
    if (names.length <= 2) {
      return names.join('、');
    }
    return '${names.first} 等 ${names.length} 类';
  }

  String _resolveMultiDictSummary({
    required List<FilterDictionaryOptionDto> options,
    required Set<int> selectedIds,
    required String allLabel,
    bool prefixHash = false,
  }) {
    if (selectedIds.isEmpty) {
      return allLabel;
    }
    final List<String> names = <String>[];
    for (final FilterDictionaryOptionDto opt in options) {
      if (selectedIds.contains(opt.id)) {
        names.add('${prefixHash ? "#" : ""}${opt.name}');
      }
    }
    if (names.isEmpty) {
      return '已选 ${selectedIds.length} 项';
    }
    if (names.length <= 2) {
      return names.join('、');
    }
    return '${names.first} 等 ${names.length} 项';
  }

  String _resolveDraftPayeeSummary(List<FilterDictionaryOptionDto> payees) {
    if (_draftPayeeId == null) {
      return '全部交易对象';
    }
    for (final FilterDictionaryOptionDto p in payees) {
      if (p.id == _draftPayeeId) {
        return p.name;
      }
    }
    return '已选交易对象';
  }

  List<FbTreePickerNode<int>> _buildDictTreeNodes({
    required List<FilterDictionaryOptionDto> options,
    required String keyPrefix,
  }) {
    final Map<int, FilterDictionaryOptionDto> byId =
        <int, FilterDictionaryOptionDto>{
      for (final FilterDictionaryOptionDto item in options) item.id: item,
    };
    final Map<int, List<FilterDictionaryOptionDto>> childrenByParent =
        <int, List<FilterDictionaryOptionDto>>{};
    final List<FilterDictionaryOptionDto> roots = <FilterDictionaryOptionDto>[];
    for (final FilterDictionaryOptionDto item in options) {
      if (item.parentId <= 0 || !byId.containsKey(item.parentId)) {
        roots.add(item);
      } else {
        (childrenByParent[item.parentId] ??= <FilterDictionaryOptionDto>[])
            .add(item);
      }
    }
    FbTreePickerNode<int> mapNode(FilterDictionaryOptionDto item, int depth) {
      final List<FilterDictionaryOptionDto> kids =
          childrenByParent[item.id] ?? const <FilterDictionaryOptionDto>[];
      return FbTreePickerNode<int>(
        value: item.id,
        label: item.name,
        nodeKey: ValueKey<String>('${keyPrefix}_${item.id}'),
        searchKeywords: <String>[item.name, item.breadcrumbPath],
        children: depth >= 3
            ? const <FbTreePickerNode<int>>[]
            : <FbTreePickerNode<int>>[
                for (final FilterDictionaryOptionDto child in kids)
                  mapNode(child, depth + 1),
              ],
      );
    }

    return <FbTreePickerNode<int>>[
      for (final FilterDictionaryOptionDto root in roots) mapNode(root, 1),
    ];
  }

  Future<void> _openFilterAccountSheet(
    BuildContext context,
    BillsStreamState state,
  ) async {
    final List<FbPickerOption<int>> options = <FbPickerOption<int>>[
      const FbPickerOption<int>(
        value: 0,
        label: '全部账户',
        subtitle: '不限资金账户',
        optionKey: ValueKey<String>('bills_filter_3_account_all'),
      ),
      for (final EnabledAccountOptionDto acc in state.enabledAccounts)
        FbPickerOption<int>(
          value: acc.accountId,
          label: acc.accountName,
          subtitle: FbCurrencyDisplayHelper.formatDisplayLabel(
            rawCode: acc.currencyCode,
          ),
          searchKeywords: <String>[
            acc.accountName,
            ...FbCurrencyDisplayHelper.buildSearchKeywords(
              rawCode: acc.currencyCode,
            ),
          ],
          optionKey: ValueKey<String>(
            'bills_filter_3_account_${acc.accountId}',
          ),
        ),
    ];
    final Set<int>? picked = await FbSearchablePickerSheet.show<int>(
      context: context,
      title: '选择筛选账户',
      searchHint: '搜索账户名称或币种',
      options: options,
      initialSelected: <int>{_draftAccountId ?? 0},
    );
    if (picked == null || !mounted) {
      return;
    }
    final int val = picked.isEmpty ? 0 : picked.first;
    setState(() {
      _draftAccountId = val <= 0 ? null : val;
    });
  }

  Future<void> _openFilterBillTypesSheet(BuildContext context) async {
    final List<FbPickerOption<int>> options = <FbPickerOption<int>>[
      for (final BillTypeCapability cap in BillTypeCapability.registry.values)
        FbPickerOption<int>(
          value: cap.billType,
          label: cap.labelZh,
          searchKeywords: <String>[cap.labelZh],
          optionKey: ValueKey<String>(
            'bills_filter_4_bill_type_${cap.billType}',
          ),
        ),
    ];
    final Set<int>? picked = await FbSearchablePickerSheet.show<int>(
      context: context,
      title: '选择流水类型',
      searchHint: '搜索流水类型名称',
      options: options,
      initialSelected: Set<int>.of(_draftBillTypes),
      multiSelect: true,
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _draftBillTypes
        ..clear()
        ..addAll(picked);
    });
  }

  Future<void> _openFilterHierarchySheet({
    required BuildContext context,
    required String title,
    required String searchHint,
    required List<FilterDictionaryOptionDto> options,
    required Set<int> selectedIds,
    required String keyPrefix,
    required ValueChanged<Set<int>> onApplied,
  }) async {
    final Set<int>? picked = await FbHierarchicalPickerSheet.show<int>(
      context: context,
      title: title,
      searchHint: searchHint,
      roots: _buildDictTreeNodes(options: options, keyPrefix: keyPrefix),
      initialSelected: Set<int>.of(selectedIds),
      multiSelect: true,
    );
    if (picked == null || !mounted) {
      return;
    }
    onApplied(picked);
  }

  Future<void> _openFilterMembersSheet(
    BuildContext context,
    BillsStreamState state,
  ) async {
    final List<FbPickerOption<int>> options = <FbPickerOption<int>>[
      for (final FilterDictionaryOptionDto m in state.dictionaries.members)
        FbPickerOption<int>(
          value: m.id,
          label: m.name,
          searchKeywords: <String>[m.name],
          optionKey: ValueKey<String>('bills_filter_7_member_${m.id}'),
        ),
    ];
    final Set<int>? picked = await FbSearchablePickerSheet.show<int>(
      context: context,
      title: '选择记账成员',
      searchHint: '搜索成员名称',
      options: options,
      initialSelected: Set<int>.of(_draftMemberIds),
      multiSelect: true,
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _draftMemberIds
        ..clear()
        ..addAll(picked);
    });
  }

  Future<void> _openFilterPayeeSheet(
    BuildContext context,
    BillsStreamState state,
  ) async {
    final List<FbPickerOption<int>> options = <FbPickerOption<int>>[
      const FbPickerOption<int>(
        value: 0,
        label: '全部交易对象',
        optionKey: ValueKey<String>('bills_filter_8_payee_all'),
      ),
      for (final FilterDictionaryOptionDto p in state.dictionaries.payees)
        FbPickerOption<int>(
          value: p.id,
          label: p.name,
          searchKeywords: <String>[p.name],
          optionKey: ValueKey<String>('bills_filter_8_payee_${p.id}'),
        ),
    ];
    final Set<int>? picked = await FbSearchablePickerSheet.show<int>(
      context: context,
      title: '选择交易对象',
      searchHint: '搜索商户或往来方名称',
      options: options,
      initialSelected: <int>{_draftPayeeId ?? 0},
    );
    if (picked == null || !mounted) {
      return;
    }
    final int val = picked.isEmpty ? 0 : picked.first;
    setState(() {
      _draftPayeeId = val <= 0 ? null : val;
    });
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
        borderRadius: BorderRadius.circular(20.0),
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

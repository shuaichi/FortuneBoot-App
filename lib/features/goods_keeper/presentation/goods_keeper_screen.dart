import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/goods_keeper/application/goods_keeper_cubit.dart';
import 'package:fortuneboot/features/goods_keeper/data/goods_keeper_models_and_service.dart';

/// `L2` View 4.4 归物与折旧资产管理全姿态工作台（严格对齐《卷 A-02 §4.1 #3》《卷 B-02 §5 第三段》与门禁 `G-M5-01`）。
class GoodsKeeperScreen extends StatefulWidget {
  const GoodsKeeperScreen({
    required this.cubit,
    super.key,
  });

  final GoodsKeeperCubit cubit;

  @override
  State<GoodsKeeperScreen> createState() => _GoodsKeeperScreenState();
}

class _GoodsKeeperScreenState extends State<GoodsKeeperScreen> {
  late final TextEditingController _searchCtrl;
  late final TextEditingController _goodsNameCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _purchaseDateCtrl;
  late final TextEditingController _warrantyDateCtrl;
  late final TextEditingController _usageNumCtrl;
  late final TextEditingController _retiredDateCtrl;
  late final TextEditingController _soldPriceCtrl;
  late final TextEditingController _remarkCtrl;

  bool _lastFormOpen = false;
  bool _lastFormModify = false;
  int? _lastEditingId;
  GoodsKeeperStatusEnum _lastStatus = GoodsKeeperStatusEnum.active;

  @override
  void initState() {
    super.initState();
    final GoodsKeeperState initial = widget.cubit.state;
    _searchCtrl = TextEditingController(text: initial.searchKeyword);
    _goodsNameCtrl = TextEditingController();
    _priceCtrl = TextEditingController();
    _purchaseDateCtrl = TextEditingController();
    _warrantyDateCtrl = TextEditingController();
    _usageNumCtrl = TextEditingController(text: '0');
    _retiredDateCtrl = TextEditingController();
    _soldPriceCtrl = TextEditingController();
    _remarkCtrl = TextEditingController();
    _syncControllersWithForm(initial.form, force: true);

    if (initial.items.isEmpty && !initial.isLoading) {
      widget.cubit.loadWorkspace();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _goodsNameCtrl.dispose();
    _priceCtrl.dispose();
    _purchaseDateCtrl.dispose();
    _warrantyDateCtrl.dispose();
    _usageNumCtrl.dispose();
    _retiredDateCtrl.dispose();
    _soldPriceCtrl.dispose();
    _remarkCtrl.dispose();
    super.dispose();
  }

  void _syncControllersWithForm(
    GoodsKeeperFormDraft form, {
    bool force = false,
  }) {
    final bool sessionChanged = force ||
        form.isOpen != _lastFormOpen ||
        form.isModify != _lastFormModify ||
        form.editingGoodsKeeperId != _lastEditingId;

    if (sessionChanged) {
      _lastFormOpen = form.isOpen;
      _lastFormModify = form.isModify;
      _lastEditingId = form.editingGoodsKeeperId;
      _lastStatus = form.status;

      _goodsNameCtrl.text = form.goodsName;
      _priceCtrl.text = form.priceText;
      _purchaseDateCtrl.text = form.purchaseDate;
      _warrantyDateCtrl.text = form.warrantyDate;
      _usageNumCtrl.text = form.usageNumText;
      _retiredDateCtrl.text = form.retiredDate;
      _soldPriceCtrl.text = form.status.allowsSoldPrice ? form.soldPriceText : '';
      _remarkCtrl.text = form.remark;
      return;
    }

    if (form.status != _lastStatus) {
      _lastStatus = form.status;
      if (!form.status.allowsSoldPrice && _soldPriceCtrl.text.isNotEmpty) {
        _soldPriceCtrl.clear();
      }
      if (!form.status.requiresRetiredDate &&
          _retiredDateCtrl.text.isNotEmpty) {
        _retiredDateCtrl.clear();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    const HigTextStyles textStyles = HigTextStyles();
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    return BlocBuilder<ActiveScopeCubit, ActiveScopeState>(
      builder: (BuildContext context, ActiveScopeState scopeState) {
        final bool isVisitor = scopeState.groupRole == GroupRole.visitor;
        final String currencyPrefix = resolveGoodsCurrencyPrefix(
          scopeState.snapshot.baseCurrency,
        );

        return BlocConsumer<GoodsKeeperCubit, GoodsKeeperState>(
          bloc: widget.cubit,
          listener: (BuildContext context, GoodsKeeperState state) {
            _syncControllersWithForm(state.form);
          },
          builder: (BuildContext context, GoodsKeeperState state) {
            return LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool useSideBySide = !expandedScale &&
                    state.form.isOpen &&
                    constraints.maxWidth >= 780.0;

                if (useSideBySide) {
                  return Row(
                    key: const ValueKey<String>('goods_keeper_dual_pane_root'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Expanded(
                        flex: 11,
                        child: SingleChildScrollView(
                          key: const ValueKey<String>(
                            'goods_keeper_left_list_scroll',
                          ),
                          padding:
                              const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 112.0),
                          child: _buildListColumnContent(
                            context: context,
                            state: state,
                            semantic: semantic,
                            surfaces: surfaces,
                            textStyles: textStyles,
                            isVisitor: isVisitor,
                            currencyPrefix: currencyPrefix,
                          ),
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border(
                            left: BorderSide(color: surfaces.cardDivider),
                          ),
                        ),
                        child: SizedBox(
                          width: (constraints.maxWidth * 0.46)
                              .clamp(340.0, 460.0),
                          child: SingleChildScrollView(
                            key: const ValueKey<String>(
                              'goods_keeper_right_form_scroll',
                            ),
                            padding: const EdgeInsets.all(16.0),
                            child: _buildFormCard(
                              context: context,
                              state: state,
                              semantic: semantic,
                              surfaces: surfaces,
                              textStyles: textStyles,
                              isVisitor: isVisitor,
                              currencyPrefix: currencyPrefix,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }

                final double scaleFactor = scaler.scale(10.0) / 10.0;
                final double bottomDockSafePad =
                    118.0 + (scaleFactor > 1.0 ? (scaleFactor - 1.0) * 56.0 : 0.0);
                return SingleChildScrollView(
                  key: const ValueKey<String>('goods_keeper_single_scroll'),
                  padding:
                      EdgeInsets.fromLTRB(16.0, 16.0, 16.0, bottomDockSafePad),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (state.form.isOpen) ...<Widget>[
                        _buildFormCard(
                          context: context,
                          state: state,
                          semantic: semantic,
                          surfaces: surfaces,
                          textStyles: textStyles,
                          isVisitor: isVisitor,
                          currencyPrefix: currencyPrefix,
                        ),
                        const SizedBox(height: 16.0),
                      ],
                      _buildListColumnContent(
                        context: context,
                        state: state,
                        semantic: semantic,
                        surfaces: surfaces,
                        textStyles: textStyles,
                        isVisitor: isVisitor,
                        currencyPrefix: currencyPrefix,
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildListColumnContent({
    required BuildContext context,
    required GoodsKeeperState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required bool isVisitor,
    required String currencyPrefix,
  }) {
    final String serverToday = widget.cubit.currentServerTodayYmd;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildTopHeaderAndStatisticsCard(
          state: state,
          semantic: semantic,
          surfaces: surfaces,
          textStyles: textStyles,
          isVisitor: isVisitor,
          currencyPrefix: currencyPrefix,
        ),
        if (state.bannerMessage != null &&
            state.bannerMessage!.trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: 12.0),
          _buildStatusBanner(
            message: state.bannerMessage!,
            isError: state.isBannerError,
            semantic: semantic,
          ),
        ],
        const SizedBox(height: 12.0),
        _buildSearchAndLocalFilterCard(
          context: context,
          state: state,
          semantic: semantic,
          surfaces: surfaces,
          textStyles: textStyles,
        ),
        const SizedBox(height: 12.0),
        if (state.isLoading && state.items.isEmpty)
          _buildLoadingPlaceholder(surfaces)
        else if (state.items.isEmpty)
          _buildEmptyStateCard(surfaces, isVisitor: isVisitor)
        else ...<Widget>[
          for (final FortuneGoodsKeeperVo item in state.items) ...<Widget>[
            _buildGoodsItemCard(
              context: context,
              item: item,
              state: state,
              semantic: semantic,
              surfaces: surfaces,
              textStyles: textStyles,
              isVisitor: isVisitor,
              currencyPrefix: currencyPrefix,
              serverToday: serverToday,
            ),
            const SizedBox(height: 12.0),
          ],
          if (state.hasMoreServerPages)
            HigButton(
              key: const ValueKey<String>('goods_load_more_btn'),
              label: state.isLoading ? '正在加载更多归物...' : '加载更多归物',
              variant: HigButtonVariant.secondary,
              expandFullWidth: true,
              onPressed: state.isLoading ? null : widget.cubit.loadNextPage,
            ),
        ],
      ],
    );
  }

  Widget _buildTopHeaderAndStatisticsCard({
    required GoodsKeeperState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required bool isVisitor,
    required String currencyPrefix,
  }) {
    final FortuneGoodsKeeperStatisticsVo stats = state.statistics;
    return DecoratedBox(
      key: const ValueKey<String>('goods_keeper_statistics_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 10.0,
              runSpacing: 8.0,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                BalancedCjkLabel(
                  '归物资产与折旧管理',
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 8.0,
                  children: <Widget>[
                    HigButton(
                      key: const ValueKey<String>('goods_refresh_btn'),
                      label: '刷新汇总',
                      variant: HigButtonVariant.secondary,
                      onPressed: state.isLoading
                          ? null
                          : () => widget.cubit.loadWorkspace(),
                    ),
                    HigButton(
                      key: const ValueKey<String>('goods_open_create_btn'),
                      label: isVisitor ? '访客只读不可新建' : '新建归物',
                      onPressed: isVisitor ? null : widget.cubit.openCreateForm,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12.0),
            Wrap(
              spacing: 12.0,
              runSpacing: 10.0,
              children: <Widget>[
                _buildStatMetricTile(
                  tileKey: 'goods_stat_tile_all_price',
                  amountKey: 'goods_stat_all_price',
                  label: '全部物品总成本',
                  money: stats.allPrice,
                  currencyPrefix: currencyPrefix,
                  surfaces: surfaces,
                ),
                _buildStatMetricTile(
                  tileKey: 'goods_stat_tile_all_daily',
                  amountKey: 'goods_stat_all_daily_price',
                  label: '全部物品日均成本',
                  money: stats.allDailyPrice,
                  currencyPrefix: currencyPrefix,
                  surfaces: surfaces,
                  tone: AmountSemanticTone.orderIndigo,
                ),
                _buildStatMetricTile(
                  tileKey: 'goods_stat_tile_active_price',
                  amountKey: 'goods_stat_active_price',
                  label: '在役物品总成本',
                  money: stats.activePrice,
                  currencyPrefix: currencyPrefix,
                  surfaces: surfaces,
                ),
                _buildStatMetricTile(
                  tileKey: 'goods_stat_tile_active_daily',
                  amountKey: 'goods_stat_active_daily_price',
                  label: '在役物品日均成本',
                  money: stats.activeDailyPrice,
                  currencyPrefix: currencyPrefix,
                  surfaces: surfaces,
                  tone: AmountSemanticTone.positiveInflow,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatMetricTile({
    required String tileKey,
    required String amountKey,
    required String label,
    required DecimalMoney money,
    required String currencyPrefix,
    required FortuneSurfacePalette surfaces,
    AmountSemanticTone tone = AmountSemanticTone.neutral,
  }) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 136.0),
      child: DecoratedBox(
        key: ValueKey<String>(tileKey),
        decoration: BoxDecoration(
          color: surfaces.insetSurface,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: surfaces.cardDivider),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              BalancedCjkLabel(
                label,
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: surfaces.mutedInk,
                ),
              ),
              const SizedBox(height: 4.0),
              SensitiveAmountText(
                key: ValueKey<String>(amountKey),
                money: money,
                currencyPrefix: currencyPrefix,
                tone: tone,
                style: const TextStyle(
                  fontSize: 15.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchAndLocalFilterCard({
    required BuildContext context,
    required GoodsKeeperState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('goods_filter_card'),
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
            _buildHigTextField(
              fieldKey: 'goods_search_keyword_field',
              controller: _searchCtrl,
              labelText: '按物品名称搜索',
              hintText: '输入物品名称关键字',
              surfaces: surfaces,
              semantic: semantic,
              onChanged: widget.cubit.updateSearchKeywordDebounced,
              onSubmitted: widget.cubit.applySearchKeyword,
            ),
            const SizedBox(height: 10.0),
            HigSegmentedControl<GoodsKeeperStatusEnum?>(
              selectedValue: state.statusFilter,
              onChanged: (GoodsKeeperStatusEnum? next) {
                if (next == null) {
                  widget.cubit.updateLocalFilters(clearStatusFilter: true);
                } else {
                  widget.cubit.updateLocalFilters(statusFilter: next);
                }
              },
              items: <HigSegmentItem<GoodsKeeperStatusEnum?>>[
                const HigSegmentItem<GoodsKeeperStatusEnum?>(
                  value: null,
                  label: '全部状态',
                  itemKey: ValueKey<String>('goods_filter_status_all'),
                ),
                for (final GoodsKeeperStatusEnum st
                    in GoodsKeeperStatusEnum.values)
                  HigSegmentItem<GoodsKeeperStatusEnum?>(
                    value: st,
                    label: st.labelZh,
                    itemKey: ValueKey<String>('goods_filter_status_${st.code}'),
                  ),
              ],
            ),
            if (state.hasActiveLocalFilter ||
                state.searchKeyword.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 8.0),
              Align(
                alignment: Alignment.centerLeft,
                child: HigActionChip(
                  key: const ValueKey<String>('goods_filter_clear_all_chip'),
                  label: '重置筛选',
                  semanticCard: semantic.pendingAmber,
                  onTap: () {
                    _searchCtrl.clear();
                    widget.cubit.clearAllFilters();
                  },
                ),
              ),
            ],
            if (state.expenseCategories.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8.0),
              FbPickerSummaryRow(
                key: const ValueKey<String>('goods_filter_category_picker'),
                leadingIcon: Icons.category_outlined,
                label: '筛选分类',
                summaryText: _resolveGoodsDictName(
                  state.expenseCategories,
                  state.categoryIdFilter,
                  fallback: '全部分类',
                ),
                isPlaceholder: state.categoryIdFilter == null,
                onTap: () => _openGoodsSingleDictPicker(
                  context: context,
                  title: '按分类筛选物品',
                  searchHint: '搜索分类名称',
                  allLabel: '全部分类',
                  options: state.expenseCategories,
                  currentId: state.categoryIdFilter,
                  keyPrefix: 'goods_filter_cat',
                  onPicked: (int? id) {
                    if (id == null) {
                      widget.cubit.updateLocalFilters(
                        clearCategoryIdFilter: true,
                      );
                    } else {
                      widget.cubit.updateLocalFilters(categoryIdFilter: id);
                    }
                  },
                ),
              ),
            ],
            if (state.enabledTags.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8.0),
              FbPickerSummaryRow(
                key: const ValueKey<String>('goods_filter_tag_picker'),
                leadingIcon: Icons.sell_outlined,
                label: '筛选标签',
                summaryText: _resolveGoodsDictName(
                  state.enabledTags,
                  state.tagIdFilter,
                  fallback: '全部标签',
                  prefixHash: true,
                ),
                isPlaceholder: state.tagIdFilter == null,
                onTap: () => _openGoodsSingleDictPicker(
                  context: context,
                  title: '按标签筛选物品',
                  searchHint: '搜索标签名称',
                  allLabel: '全部标签',
                  options: state.enabledTags,
                  currentId: state.tagIdFilter,
                  keyPrefix: 'goods_filter_tag',
                  onPicked: (int? id) {
                    if (id == null) {
                      widget.cubit.updateLocalFilters(clearTagIdFilter: true);
                    } else {
                      widget.cubit.updateLocalFilters(tagIdFilter: id);
                    }
                  },
                ),
              ),
            ],
            if (state.hasActiveLocalFilter) ...<Widget>[
              const SizedBox(height: 8.0),
              Text(
                '当前共筛选出 ${state.items.length} 件物品',
                style: TextStyle(
                  fontSize: 12.0,
                  color: surfaces.mutedInk,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _resolveGoodsDictName(
    List<FilterDictionaryOptionDto> options,
    int? targetId, {
    required String fallback,
    bool prefixHash = false,
  }) {
    if (targetId == null) {
      return fallback;
    }
    for (final FilterDictionaryOptionDto opt in options) {
      if (opt.id == targetId) {
        return '${prefixHash ? "#" : ""}${opt.displayLabel}';
      }
    }
    return fallback;
  }

  Future<void> _openGoodsSingleDictPicker({
    required BuildContext context,
    required String title,
    required String searchHint,
    required String allLabel,
    required List<FilterDictionaryOptionDto> options,
    required int? currentId,
    required String keyPrefix,
    required ValueChanged<int?> onPicked,
  }) async {
    final List<FbPickerOption<int>> pickerOptions = <FbPickerOption<int>>[
      FbPickerOption<int>(
        value: 0,
        label: allLabel,
        optionKey: ValueKey<String>('${keyPrefix}_all'),
      ),
      for (final FilterDictionaryOptionDto opt in options)
        FbPickerOption<int>(
          value: opt.id,
          label: opt.displayLabel,
          searchKeywords: <String>[opt.name, opt.breadcrumbPath],
          optionKey: ValueKey<String>('${keyPrefix}_${opt.id}'),
        ),
    ];
    final Set<int>? picked = await FbSearchablePickerSheet.show<int>(
      context: context,
      title: title,
      searchHint: searchHint,
      options: pickerOptions,
      initialSelected: <int>{currentId ?? 0},
    );
    if (picked == null || !mounted) {
      return;
    }
    final int val = picked.isEmpty ? 0 : picked.first;
    onPicked(val <= 0 ? null : val);
  }

  Future<void> _openGoodsFormCategoryTreePicker({
    required BuildContext context,
    required List<FilterDictionaryOptionDto> categories,
    required int? currentId,
  }) async {
    final Map<int, FilterDictionaryOptionDto> byId =
        <int, FilterDictionaryOptionDto>{
      for (final FilterDictionaryOptionDto item in categories) item.id: item,
    };
    final Map<int, List<FilterDictionaryOptionDto>> childrenByParent =
        <int, List<FilterDictionaryOptionDto>>{};
    final List<FilterDictionaryOptionDto> roots = <FilterDictionaryOptionDto>[];
    for (final FilterDictionaryOptionDto item in categories) {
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
        nodeKey: ValueKey<String>('goods_form_cat_chip_${item.id}'),
        searchKeywords: <String>[item.name, item.breadcrumbPath],
        children: depth >= 3
            ? const <FbTreePickerNode<int>>[]
            : <FbTreePickerNode<int>>[
                for (final FilterDictionaryOptionDto child in kids)
                  mapNode(child, depth + 1),
              ],
      );
    }

    final Set<int>? picked = await FbHierarchicalPickerSheet.show<int>(
      context: context,
      title: '选择所属分类',
      searchHint: '搜索分类名称或层级路径',
      roots: <FbTreePickerNode<int>>[
        for (final FilterDictionaryOptionDto root in roots) mapNode(root, 1),
      ],
      initialSelected: currentId == null ? const <int>{} : <int>{currentId},
      useSplitFirstLevelRail: roots.length >= 2,
    );
    if (picked == null || picked.isEmpty || !mounted) {
      return;
    }
    widget.cubit.updateFormFields(categoryId: picked.first);
  }

  Future<void> _showGoodsItemActionSheet({
    required BuildContext context,
    required FortuneGoodsKeeperVo item,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool isVisitor,
    required String currencyPrefix,
  }) async {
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
                    item.goodsName,
                    style: TextStyle(
                      fontSize: 16.0,
                      fontWeight: FontWeight.w700,
                      color: surfaces.primaryInk,
                    ),
                  ),
                  if (item.remark.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4.0),
                    Text(
                      item.remark,
                      style: TextStyle(
                        fontSize: 12.0,
                        color: surfaces.secondaryInk,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14.0),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: <Widget>[
                      if (item.hasFile)
                        HigButton(
                          key: ValueKey<String>(
                            'goods_card_lightbox_btn_${item.goodsKeeperId}',
                          ),
                          label: '查看照片票据',
                          variant: HigButtonVariant.secondary,
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            widget.cubit.openGoodsLightboxForCard(item);
                          },
                        ),
                      HigButton(
                        key: ValueKey<String>(
                          'goods_card_edit_btn_${item.goodsKeeperId}',
                        ),
                        label: isVisitor ? '查看详情' : '编辑归物',
                        variant: HigButtonVariant.secondary,
                        onPressed: isVisitor
                            ? null
                            : () {
                                Navigator.of(sheetContext).pop();
                                widget.cubit.openEditForm(item);
                              },
                      ),
                      HigButton(
                        key: ValueKey<String>(
                          'goods_card_delete_btn_${item.goodsKeeperId}',
                        ),
                        label: '删除归物',
                        variant: HigButtonVariant.danger,
                        onPressed: isVisitor
                            ? null
                            : () {
                                Navigator.of(sheetContext).pop();
                                widget.cubit
                                    .requestDeleteConfirm(item.goodsKeeperId);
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

  Widget _buildGoodsItemCard({
    required BuildContext context,
    required FortuneGoodsKeeperVo item,
    required GoodsKeeperState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required bool isVisitor,
    required String currencyPrefix,
    required String serverToday,
  }) {
    final bool isPendingDelete =
        state.pendingDeleteConfirmKeeperId == item.goodsKeeperId;
    final bool canTriggerAtomicIncrement =
        !isVisitor && state.atomicIncrementSupported;
    final bool hasWarranty =
        item.warrantyDate != null && item.warrantyDate!.trim().isNotEmpty;
    final bool warrantyExpired =
        hasWarranty && item.isWarrantyExpired(serverTodayDate: serverToday);

    final SemanticColorCard statusCard = switch (item.status) {
      GoodsKeeperStatusEnum.active => semantic.systemSuccessTeal,
      GoodsKeeperStatusEnum.retired => semantic.neutralGraphite,
      GoodsKeeperStatusEnum.sold => semantic.orderIndigo,
    };

    void openSheet() {
      _showGoodsItemActionSheet(
        context: context,
        item: item,
        semantic: semantic,
        surfaces: surfaces,
        isVisitor: isVisitor,
        currencyPrefix: currencyPrefix,
      );
    }

    return DecoratedBox(
      key: ValueKey<String>('goods_item_card_${item.goodsKeeperId}'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: openSheet,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 11.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Builder(
                builder: (BuildContext context) {
                  final TextScaler scaler = MediaQuery.textScalerOf(context);
                  final bool isExpandedScale = scaler is HigTypographyScale
                      ? scaler.isExpandedAccessibilityLayout
                      : (scaler.scale(10.0) / 10.0) >= 1.35;

                  final Widget titleAndBadges = Wrap(
                    spacing: 6.0,
                    runSpacing: 4.0,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      BalancedCjkLabel(
                        item.goodsName,
                        style: textStyles.cardTitle(color: surfaces.primaryInk),
                      ),
                      _buildBadgeChip(
                        label: item.status.labelZh,
                        card: statusCard,
                      ),
                      if (item.categoryName.isNotEmpty)
                        _buildBadgeChip(
                          label: item.categoryName,
                          card: semantic.focusBlue,
                        ),
                      if (hasWarranty)
                        _buildBadgeChip(
                          label: warrantyExpired ? '已过保' : '在保',
                          card: warrantyExpired
                              ? semantic.pendingAmber
                              : semantic.systemSuccessTeal,
                        ),
                    ],
                  );

                  final Widget avgCostWidget = FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: _buildInlineMoneyRow(
                      label: item.useByTimes ? '次均' : '日均',
                      money: item.dailyAverageCost,
                      currencyPrefix: currencyPrefix,
                      surfaces: surfaces,
                      tone: AmountSemanticTone.orderIndigo,
                      moneyKey: 'goods_card_avg_cost_${item.goodsKeeperId}',
                    ),
                  );

                  final Widget moreBtn = HigTouchTarget(
                    key: ValueKey<String>(
                      'goods_card_more_btn_${item.goodsKeeperId}',
                    ),
                    semanticsLabel: '更多归物操作 ${item.goodsName}',
                    onTap: openSheet,
                    child: SizedBox(
                      width: 34.0,
                      height: 34.0,
                      child: Icon(
                        Icons.more_horiz_rounded,
                        size: 19.0,
                        color: surfaces.mutedInk,
                      ),
                    ),
                  );

                  final Widget costAndMetaColumn = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 12.0,
                        runSpacing: 4.0,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          if (isExpandedScale) avgCostWidget,
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: _buildInlineMoneyRow(
                              label: '购入',
                              money: item.price,
                              currencyPrefix: currencyPrefix,
                              surfaces: surfaces,
                              moneyKey: 'goods_card_price_${item.goodsKeeperId}',
                            ),
                          ),
                          if (item.status == GoodsKeeperStatusEnum.sold &&
                              item.soldPrice != null) ...<Widget>[
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: _buildInlineMoneyRow(
                                label: '回血',
                                money: item.soldPrice!,
                                currencyPrefix: currencyPrefix,
                                surfaces: surfaces,
                                tone: AmountSemanticTone.positiveInflow,
                                moneyKey:
                                    'goods_card_sold_price_${item.goodsKeeperId}',
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: _buildInlineMoneyRow(
                                label: '净成本',
                                money: item.netCost,
                                currencyPrefix: currencyPrefix,
                                surfaces: surfaces,
                                moneyKey:
                                    'goods_card_net_cost_${item.goodsKeeperId}',
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        '${item.purchaseDate}'
                        ' · ${item.useByTimes ? "累计 ${item.usageNum} 次" : "持有 ${item.holdingTime} 天"}'
                        '${item.retiredDate != null ? " · ${item.retiredDate}" : ""}',
                        key: ValueKey<String>(
                          'goods_card_meta_${item.goodsKeeperId}',
                        ),
                        maxLines: isExpandedScale ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                    ],
                  );

                  final Widget? incrementBtn = item.isActiveUseByTimes
                      ? HigButton(
                          key: ValueKey<String>(
                            'goods_card_increment_btn_${item.goodsKeeperId}',
                          ),
                          label: '+1 次',
                          onPressed: canTriggerAtomicIncrement
                              ? () =>
                                  widget.cubit.incrementUsage(item.goodsKeeperId)
                              : null,
                        )
                      : null;

                  if (!isExpandedScale) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(child: titleAndBadges),
                            const SizedBox(width: 8.0),
                            avgCostWidget,
                            const SizedBox(width: 2.0),
                            moreBtn,
                          ],
                        ),
                        const SizedBox(height: 6.0),
                        Row(
                          children: <Widget>[
                            Expanded(child: costAndMetaColumn),
                            if (incrementBtn != null) ...<Widget>[
                              const SizedBox(width: 8.0),
                              incrementBtn,
                            ],
                          ],
                        ),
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
                          Expanded(child: titleAndBadges),
                          const SizedBox(width: 4.0),
                          moreBtn,
                        ],
                      ),
                      const SizedBox(height: 6.0),
                      costAndMetaColumn,
                      if (incrementBtn != null) ...<Widget>[
                        const SizedBox(height: 8.0),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: incrementBtn,
                        ),
                      ],
                    ],
                  );
                },
              ),
            if (item.isActiveUseByTimes && !state.atomicIncrementSupported) ...<
                Widget>[
              const SizedBox(height: 10.0),
              DecoratedBox(
                key: ValueKey<String>(
                  'goods_card_legacy_increment_guide_${item.goodsKeeperId}',
                ),
                decoration: BoxDecoration(
                  color: semantic.pendingAmber.tintSurface,
                  borderRadius: BorderRadius.circular(10.0),
                  border: Border.all(color: semantic.pendingAmber.foreground),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Text(
                    kLegacyGoodsAtomicIncrementUnsupportedGuideZh,
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: semantic.pendingAmber.foreground,
                    ),
                  ),
                ),
              ),
            ],
            if (isPendingDelete) ...<Widget>[
              const SizedBox(height: 10.0),
              DecoratedBox(
                key: ValueKey<String>(
                  'goods_card_delete_confirm_box_${item.goodsKeeperId}',
                ),
                decoration: BoxDecoration(
                  color: semantic.dangerCrimson.tintSurface,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: semantic.dangerCrimson.foreground),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '确认彻底删除归物「${item.goodsName}」及其关联凭证附件？此操作不可撤销。',
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w700,
                          color: semantic.dangerCrimson.foreground,
                        ),
                      ),
                      const SizedBox(height: 8.0),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 8.0,
                        children: <Widget>[
                          HigButton(
                            key: ValueKey<String>(
                              'goods_card_confirm_delete_btn_${item.goodsKeeperId}',
                            ),
                            label: '确认删除',
                            variant: HigButtonVariant.danger,
                            onPressed: state.isSubmitting
                                ? null
                                : () => widget.cubit.confirmDeleteGoodsKeeper(
                                      item.goodsKeeperId,
                                    ),
                          ),
                          HigButton(
                            key: ValueKey<String>(
                              'goods_card_cancel_delete_btn_${item.goodsKeeperId}',
                            ),
                            label: '取消',
                            variant: HigButtonVariant.secondary,
                            onPressed: widget.cubit.cancelDeleteConfirm,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormCard({
    required BuildContext context,
    required GoodsKeeperState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required bool isVisitor,
    required String currencyPrefix,
  }) {
    final GoodsKeeperFormDraft form = state.form;
    final DecimalMoney previewPrice =
        DecimalMoney.tryParse(form.priceText.trim()) ?? DecimalMoney.zero;
    final DecimalMoney? previewSold = form.status.allowsSoldPrice
        ? DecimalMoney.tryParse(form.soldPriceText.trim())
        : null;
    final int previewUsage = int.tryParse(form.usageNumText.trim()) ?? 0;
    final int previewHoldDays = _estimateHoldDays(
      purchaseYmd: form.purchaseDate,
      endYmd: form.status.requiresRetiredDate && form.retiredDate.isNotEmpty
          ? form.retiredDate
          : widget.cubit.currentServerTodayYmd,
    );
    final DecimalMoney previewNetCost =
        (form.status == GoodsKeeperStatusEnum.sold && previewSold != null)
            ? (previewPrice - previewSold)
            : previewPrice;
    final DecimalMoney previewDailyAvg =
        FortuneGoodsKeeperVo.computeRealtimeAverageCost(
      price: previewPrice,
      status: form.status,
      soldPrice: previewSold,
      useByTimes: false,
      usageNum: previewUsage,
      holdingDays: previewHoldDays,
    );
    final DecimalMoney previewPerUseAvg =
        FortuneGoodsKeeperVo.computeRealtimeAverageCost(
      price: previewPrice,
      status: form.status,
      soldPrice: previewSold,
      useByTimes: true,
      usageNum: previewUsage,
      holdingDays: previewHoldDays,
    );

    return DecoratedBox(
      key: const ValueKey<String>('goods_keeper_form_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: semantic.focusBlue.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 10.0,
              runSpacing: 8.0,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                BalancedCjkLabel(
                  form.isModify ? '编辑归物信息' : '新建归物档案',
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                HigButton(
                  key: const ValueKey<String>('goods_form_close_btn'),
                  label: '收起表单',
                  variant: HigButtonVariant.secondary,
                  onPressed: widget.cubit.closeForm,
                ),
              ],
            ),

            if (form.validationError != null &&
                form.validationError!.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 12.0),
              DecoratedBox(
                key: const ValueKey<String>('goods_form_validation_error_banner'),
                decoration: BoxDecoration(
                  color: semantic.dangerCrimson.tintSurface,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: semantic.dangerCrimson.foreground),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Text(
                    form.validationError!,
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w700,
                      color: semantic.dangerCrimson.foreground,
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12.0),
            BalancedCjkLabel(
              '物品状态',
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: surfaces.secondaryInk,
              ),
            ),
            const SizedBox(height: 6.0),
            HigSegmentedControl<GoodsKeeperStatusEnum>(
              selectedValue: form.status,
              onChanged: (GoodsKeeperStatusEnum st) {
                if (!isVisitor) {
                  widget.cubit.updateFormFields(status: st);
                }
              },
              items: <HigSegmentItem<GoodsKeeperStatusEnum>>[
                for (final GoodsKeeperStatusEnum st
                    in GoodsKeeperStatusEnum.values)
                  HigSegmentItem<GoodsKeeperStatusEnum>(
                    value: st,
                    label: st.labelZh,
                    enabled: !isVisitor,
                    itemKey: ValueKey<String>('goods_status_btn_${st.code}'),
                  ),
              ],
            ),

            const SizedBox(height: 12.0),
            _buildHigTextField(
              fieldKey: 'goods_form_name_field',
              controller: _goodsNameCtrl,
              labelText: '物品名称（必填）',
              hintText: '例如：MacBook Pro 14 / 专业滑雪板',
              enabled: !isVisitor,
              surfaces: surfaces,
              semantic: semantic,
              onChanged: (String val) =>
                  widget.cubit.updateFormFields(goodsName: val),
            ),

            const SizedBox(height: 12.0),
            if (state.expenseCategories.isEmpty)
              Text(
                form.categoryId != null
                    ? '已关联支出分类'
                    : '当前账本暂无可用支出分类，请先在分类管理中创建',
                style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
              )
            else
              FbPickerSummaryRow(
                key: const ValueKey<String>('goods_form_category_picker'),
                leadingIcon: Icons.category_outlined,
                label: '所属分类',
                summaryText: _resolveGoodsDictName(
                  state.expenseCategories,
                  form.categoryId,
                  fallback: '请选择支出分类',
                ),
                isPlaceholder: form.categoryId == null,
                enabled: !isVisitor,
                onTap: isVisitor
                    ? null
                    : () => _openGoodsFormCategoryTreePicker(
                          context: context,
                          categories: state.expenseCategories,
                          currentId: form.categoryId,
                        ),
              ),

            if (state.enabledTags.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10.0),
              FbPickerSummaryRow(
                key: const ValueKey<String>('goods_form_tag_picker'),
                leadingIcon: Icons.sell_outlined,
                label: '关联标签',
                summaryText: _resolveGoodsDictName(
                  state.enabledTags,
                  form.tagId,
                  fallback: '不关联标签（可选）',
                  prefixHash: true,
                ),
                isPlaceholder: form.tagId == null,
                enabled: !isVisitor,
                onTap: isVisitor
                    ? null
                    : () => _openGoodsSingleDictPicker(
                          context: context,
                          title: '选择关联标签',
                          searchHint: '搜索标签名称',
                          allLabel: '不关联标签',
                          options: state.enabledTags,
                          currentId: form.tagId,
                          keyPrefix: 'goods_form_tag_chip',
                          onPicked: (int? id) {
                            if (id == null) {
                              widget.cubit.updateFormFields(clearTagId: true);
                            } else {
                              widget.cubit.updateFormFields(tagId: id);
                            }
                          },
                        ),
              ),
            ],

            const SizedBox(height: 12.0),
            SensitiveAmountField(
              key: const ValueKey<String>('goods_form_price_field'),
              controller: _priceCtrl,
              currencyPrefix: currencyPrefix,
              labelText: '购入价格（必填）',
              hintText: '0.00',
              enabled: !isVisitor,
              onChanged: (String val) =>
                  widget.cubit.updateFormFields(priceText: val),
            ),

            const SizedBox(height: 12.0),
            _buildHigTextField(
              fieldKey: 'goods_form_purchase_date_field',
              controller: _purchaseDateCtrl,
              labelText: '购买日期（必填）',
              hintText: '2026-06-15',
              enabled: !isVisitor,
              surfaces: surfaces,
              semantic: semantic,
              onChanged: (String val) =>
                  widget.cubit.updateFormFields(purchaseDate: val),
            ),

            const SizedBox(height: 12.0),
            _buildHigTextField(
              fieldKey: 'goods_form_warranty_date_field',
              controller: _warrantyDateCtrl,
              labelText: '保修到期日（选填）',
              hintText: '留空代表无保修期限',
              enabled: !isVisitor,
              surfaces: surfaces,
              semantic: semantic,
              onChanged: (String val) =>
                  widget.cubit.updateFormFields(warrantyDate: val),
            ),

            const SizedBox(height: 12.0),
            Wrap(
              spacing: 10.0,
              runSpacing: 8.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('goods_form_use_by_times_toggle'),
                  label: form.useByTimes ? '按次折算：已开启' : '按次折算：未开启',
                  selected: form.useByTimes,
                  onTap: isVisitor
                      ? null
                      : () => widget.cubit.updateFormFields(
                            useByTimes: !form.useByTimes,
                          ),
                ),
              ],
            ),

            if (form.useByTimes) ...<Widget>[
              const SizedBox(height: 10.0),
              _buildHigTextField(
                fieldKey: 'goods_form_usage_num_field',
                controller: _usageNumCtrl,
                labelText: '初始/累计使用次数',
                hintText: '0',
                enabled: !isVisitor,
                keyboardType: TextInputType.number,
                surfaces: surfaces,
                semantic: semantic,
                onChanged: (String val) =>
                    widget.cubit.updateFormFields(usageNumText: val),
              ),
            ],

            if (form.status.requiresRetiredDate) ...<Widget>[
              const SizedBox(height: 12.0),
              DecoratedBox(
                key: ValueKey<String>(
                  'goods_form_non_active_section_${form.status.code}',
                ),
                decoration: BoxDecoration(
                  color: semantic.pendingAmber.tintSurface,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: semantic.pendingAmber.foreground),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _buildHigTextField(
                        fieldKey: 'goods_form_retired_date_field',
                        controller: _retiredDateCtrl,
                        labelText: form.status == GoodsKeeperStatusEnum.retired
                            ? '退役日期（必填，不早于购买日）'
                            : '出售日期（必填，不早于购买日）',
                        hintText: '2026-10-01',
                        enabled: !isVisitor,
                        surfaces: surfaces,
                        semantic: semantic,
                        onChanged: (String val) =>
                            widget.cubit.updateFormFields(retiredDate: val),
                      ),
                      if (form.status == GoodsKeeperStatusEnum.retired) ...<
                          Widget>[
                        const SizedBox(height: 8.0),
                        Text(
                          '已退役状态无需填写二手出售价格；若有二手回血金额，请切换为「已出售」状态填写。',
                          key: const ValueKey<String>(
                            'goods_form_retired_sold_price_hidden_note',
                          ),
                          style: TextStyle(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w600,
                            color: semantic.pendingAmber.foreground,
                          ),
                        ),
                      ],
                      if (form.status.allowsSoldPrice) ...<Widget>[
                        const SizedBox(height: 10.0),
                        SensitiveAmountField(
                          key: const ValueKey<String>(
                            'goods_form_sold_price_field',
                          ),
                          controller: _soldPriceCtrl,
                          currencyPrefix: currencyPrefix,
                          labelText: '二手出售价格（选填）',
                          hintText: '0.00',
                          enabled: !isVisitor,
                          onChanged: (String val) =>
                              widget.cubit.updateFormFields(soldPriceText: val),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12.0),
            _buildHigTextField(
              fieldKey: 'goods_form_remark_field',
              controller: _remarkCtrl,
              labelText: '归物备注（选填）',
              hintText: '记录序列号、渠道或退役残值说明',
              enabled: !isVisitor,
              surfaces: surfaces,
              semantic: semantic,
              onChanged: (String val) =>
                  widget.cubit.updateFormFields(remark: val),
            ),

            const SizedBox(height: 12.0),
            DecoratedBox(
              key: const ValueKey<String>(
                'goods_form_depreciation_preview_card',
              ),
              decoration: BoxDecoration(
                color: semantic.systemSuccessTeal.tintSurface,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(
                  color: semantic.systemSuccessTeal.foreground,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Wrap(
                  spacing: 14.0,
                  runSpacing: 8.0,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    _buildInlineMoneyRow(
                      label: '实时净成本',
                      money: previewNetCost,
                      currencyPrefix: currencyPrefix,
                      surfaces: surfaces,
                      moneyKey: 'goods_preview_net_cost',
                    ),
                    _buildInlineMoneyRow(
                      label: '预计日均成本',
                      money: previewDailyAvg,
                      currencyPrefix: currencyPrefix,
                      surfaces: surfaces,
                      tone: AmountSemanticTone.orderIndigo,
                      moneyKey: 'goods_preview_daily_avg',
                    ),
                    if (form.useByTimes)
                      _buildInlineMoneyRow(
                        label: '预计次均成本',
                        money: previewPerUseAvg,
                        currencyPrefix: currencyPrefix,
                        surfaces: surfaces,
                        tone: AmountSemanticTone.positiveInflow,
                        moneyKey: 'goods_preview_per_use_avg',
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14.0),
            _buildAttachmentsEditorSection(
              form: form,
              semantic: semantic,
              surfaces: surfaces,
              isVisitor: isVisitor,
            ),

            const SizedBox(height: 16.0),
            HigButton(
              key: const ValueKey<String>('goods_form_submit_btn'),
              label: isVisitor
                  ? '访客只读不可保存'
                  : (form.isModify ? '保存修改' : '保存归物'),
              expandFullWidth: true,
              onPressed: (isVisitor || state.isSubmitting)
                  ? null
                  : widget.cubit.submitForm,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentsEditorSection({
    required GoodsKeeperFormDraft form,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool isVisitor,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('goods_form_attachments_section'),
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                BalancedCjkLabel(
                  '照片与票据附件（${form.totalEffectiveAttachmentCount}/${AttachmentConstraints.maxAttachmentsPerOwner}）',
                  style: TextStyle(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 8.0,
                  children: <Widget>[
                    if (form.hasPendingRemovedExistingAttachments)
                      HigButton(
                        key: const ValueKey<String>(
                          'goods_undo_all_removed_attachments_btn',
                        ),
                        label: '撤销待移除项',
                        variant: HigButtonVariant.secondary,
                        onPressed: isVisitor
                            ? null
                            : widget.cubit.undoAllPendingAttachmentRemovals,
                      ),
                    HigButton(
                      key: const ValueKey<String>('goods_pick_attachments_btn'),
                      label: '添加照片票据',
                      variant: HigButtonVariant.secondary,
                      onPressed: isVisitor
                          ? null
                          : widget.cubit.pickNewAttachmentsFromPlatform,
                    ),
                  ],
                ),
              ],
            ),
            if (form.isLoadingAttachments) ...<Widget>[
              const SizedBox(height: 8.0),
              Text(
                '正在加载已绑定的照片与票据...',
                style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
              ),
            ],
            if (form.existingAttachments.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10.0),
              for (int idx = 0;
                  idx < form.existingAttachments.length;
                  idx++) ...<Widget>[
                _buildExistingAttachmentRow(
                  attachment: form.existingAttachments[idx],
                  index: idx,
                  semantic: semantic,
                  surfaces: surfaces,
                  isVisitor: isVisitor,
                ),
                const SizedBox(height: 8.0),
              ],
            ],
            if (form.newAttachments.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6.0),
              for (int idx = 0;
                  idx < form.newAttachments.length;
                  idx++) ...<Widget>[
                _buildNewAttachmentRow(
                  picked: form.newAttachments[idx],
                  index: idx,
                  retainedOffset: form.retainedExistingCount,
                  semantic: semantic,
                  surfaces: surfaces,
                  isVisitor: isVisitor,
                ),
                const SizedBox(height: 8.0),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildExistingAttachmentRow({
    required ManagedExistingAttachment attachment,
    required int index,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool isVisitor,
  }) {
    final FortuneFileVo vo = attachment.vo;
    return DecoratedBox(
      key: ValueKey<String>('goods_existing_file_row_${vo.fileId}'),
      decoration: BoxDecoration(
        color: attachment.markedForRemoval
            ? semantic.pendingAmber.tintSurface
            : surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(
          color: attachment.markedForRemoval
              ? semantic.pendingAmber.foreground
              : surfaces.cardDivider,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              '${vo.originalName} (${vo.formattedSizeText})'
              '${attachment.markedForRemoval ? " · 已标记待移除（保存前可撤销）" : ""}',
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: attachment.markedForRemoval
                    ? semantic.pendingAmber.foreground
                    : surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 8.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                if (!attachment.markedForRemoval)
                  HigButton(
                    key: ValueKey<String>(
                      'goods_existing_file_preview_btn_${vo.fileId}',
                    ),
                    label: '预览',
                    variant: HigButtonVariant.secondary,
                    onPressed: widget.cubit.openGoodsLightboxFromForm,
                  ),
                if (attachment.markedForRemoval)
                  HigButton(
                    key: ValueKey<String>(
                      'goods_existing_file_undo_btn_${vo.fileId}',
                    ),
                    label: '撤销移除',
                    variant: HigButtonVariant.secondary,
                    onPressed: isVisitor
                        ? null
                        : () =>
                            widget.cubit.undoRemoveExistingAttachment(vo.fileId),
                  )
                else if (attachment.pendingRemovalConfirm) ...<Widget>[
                  HigButton(
                    key: ValueKey<String>(
                      'goods_existing_file_confirm_remove_btn_${vo.fileId}',
                    ),
                    label: '确认移除',
                    variant: HigButtonVariant.danger,
                    onPressed: isVisitor
                        ? null
                        : () => widget.cubit
                            .confirmRemoveExistingAttachment(vo.fileId),
                  ),
                  HigButton(
                    key: ValueKey<String>(
                      'goods_existing_file_cancel_remove_btn_${vo.fileId}',
                    ),
                    label: '取消',
                    variant: HigButtonVariant.secondary,
                    onPressed: () => widget.cubit
                        .cancelRemoveExistingAttachmentPrompt(vo.fileId),
                  ),
                ] else
                  HigButton(
                    key: ValueKey<String>(
                      'goods_existing_file_remove_btn_${vo.fileId}',
                    ),
                    label: '移除',
                    variant: HigButtonVariant.danger,
                    onPressed: isVisitor
                        ? null
                        : () => widget.cubit
                            .requestRemoveExistingAttachment(vo.fileId),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNewAttachmentRow({
    required PickedAttachmentDescriptor picked,
    required int index,
    required int retainedOffset,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool isVisitor,
  }) {
    return DecoratedBox(
      key: ValueKey<String>('goods_new_file_row_$index'),
      decoration: BoxDecoration(
        color: semantic.systemSuccessTeal.tintSurface,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: semantic.systemSuccessTeal.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              '新增待传：${picked.fileName} (${picked.sizeBytes} B)',
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: semantic.systemSuccessTeal.foreground,
              ),
            ),
            const SizedBox(height: 8.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigButton(
                  key: ValueKey<String>('goods_new_file_preview_btn_$index'),
                  label: '预览',
                  variant: HigButtonVariant.secondary,
                  onPressed: () => widget.cubit.openGoodsLightboxFromForm(
                    initialIndex: retainedOffset + index,
                  ),
                ),
                HigButton(
                  key: ValueKey<String>('goods_new_file_remove_btn_$index'),
                  label: '移除',
                  variant: HigButtonVariant.danger,
                  onPressed: isVisitor
                      ? null
                      : () => widget.cubit.removeNewAttachmentAt(index),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInlineMoneyRow({
    required String label,
    required DecimalMoney money,
    required String currencyPrefix,
    required FortuneSurfacePalette surfaces,
    required String moneyKey,
    AmountSemanticTone tone = AmountSemanticTone.neutral,
  }) {
    return Wrap(
      spacing: 6.0,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text(
          '$label:',
          style: TextStyle(
            fontSize: 12.0,
            fontWeight: FontWeight.w600,
            color: surfaces.mutedInk,
          ),
        ),
        SensitiveAmountText(
          key: ValueKey<String>(moneyKey),
          money: money,
          currencyPrefix: currencyPrefix,
          tone: tone,
          style: const TextStyle(
            fontSize: 13.0,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildBadgeChip({
    required String label,
    required SemanticColorCard card,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: card.tintSurface,
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: card.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.0,
            fontWeight: FontWeight.w700,
            color: card.foreground,
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBanner({
    required String message,
    required bool isError,
    required FortuneSemanticTheme semantic,
  }) {
    final SemanticColorCard card =
        isError ? semantic.dangerCrimson : semantic.systemSuccessTeal;
    return DecoratedBox(
      key: const ValueKey<String>('goods_keeper_status_banner'),
      decoration: BoxDecoration(
        color: card.tintSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: card.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Text(
          message,
          style: TextStyle(
            fontSize: 12.0,
            fontWeight: FontWeight.w600,
            color: card.foreground,
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingPlaceholder(FortuneSurfacePalette surfaces) {
    return DecoratedBox(
      key: const ValueKey<String>('goods_keeper_loading_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Text(
          '正在同步归物资产与折旧汇总...',
          style: TextStyle(fontSize: 13.0, color: surfaces.mutedInk),
        ),
      ),
    );
  }

  Widget _buildEmptyStateCard(
    FortuneSurfacePalette surfaces, {
    required bool isVisitor,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('goods_keeper_empty_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '当前筛选条件下暂无归物资产记录。',
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w600,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 8.0),
            Text(
              isVisitor
                  ? '当前分组为访客只读角色，可浏览统计与筛选归物记录。'
                  : '点击右上角「新建归物」录入数码家电、运动装备或长效资产并追踪日均/按次折旧。',
              style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHigTextField({
    required String fieldKey,
    required TextEditingController controller,
    required String labelText,
    required String hintText,
    required FortuneSurfacePalette surfaces,
    required FortuneSemanticTheme semantic,
    bool enabled = true,
    TextInputType? keyboardType,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
  }) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: HigTouchTargets.minInteractiveDimension,
        minHeight: HigTouchTargets.minInteractiveDimension,
      ),
      child: TextField(
        key: ValueKey<String>(fieldKey),
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        style: TextStyle(
          fontSize: 13.0,
          fontWeight: FontWeight.w600,
          color: surfaces.primaryInk,
        ),
        decoration: InputDecoration(
          labelText: labelText,
          labelStyle: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
          hintText: hintText,
          hintMaxLines: 2,
          hintStyle: TextStyle(fontSize: 12.0, color: surfaces.placeholderInk),
          filled: true,
          fillColor: surfaces.insetSurface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12.0,
            vertical: 12.0,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide(color: surfaces.inputBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide(
              color: semantic.focusBlue.foreground,
              width: 1.5,
            ),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide(color: surfaces.cardDivider),
          ),
        ),
      ),
    );
  }

  static int _estimateHoldDays({
    required String purchaseYmd,
    required String endYmd,
  }) {
    if (!GoodsKeeperUpsertCommand.isValidCalendarYmd(purchaseYmd) ||
        !GoodsKeeperUpsertCommand.isValidCalendarYmd(endYmd)) {
      return 1;
    }
    final DateTime? start = DateTime.tryParse(purchaseYmd.trim());
    final DateTime? end = DateTime.tryParse(endYmd.trim());
    if (start == null || end == null) {
      return 1;
    }
    final int diff = end.difference(start).inDays + 1;
    return diff < 1 ? 1 : diff;
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/goods_keeper/application/goods_keeper_cubit.dart';
import 'package:fortuneboot/features/goods_keeper/data/goods_keeper_models_and_service.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// `L2` View 4.4 归物与折旧资产管理全姿态工作台（严格对齐《卷 A-02 §4.1 #3》《卷 B-02 §5 第三段》与门禁 `G-M5-01`）。
class GoodsKeeperScreen extends StatefulWidget {
  const GoodsKeeperScreen({
    required this.cubit,
    super.key,
    this.showInlineTopActionBar = true,
  });

  final GoodsKeeperCubit cubit;
  final bool showInlineTopActionBar;

  /// 顶栏右上角高频 `+`（添加物品）与刷新操作组。
  static Widget buildTopBarActions({
    required BuildContext context,
    required GoodsKeeperCubit cubit,
  }) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    return BlocBuilder<ActiveScopeCubit, ActiveScopeState>(
      builder: (BuildContext context, ActiveScopeState scopeState) {
        final bool isVisitor = scopeState.groupRole == GroupRole.visitor;
        return BlocBuilder<GoodsKeeperCubit, GoodsKeeperState>(
          bloc: cubit,
          builder: (BuildContext ctx, GoodsKeeperState state) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                HigTouchTarget(
                  key: const ValueKey<String>('goods_top_refresh_btn'),
                  semanticsLabel: ctx.t('goods_keeper.s_049c0932'),
                  onTap: state.isLoading ? null : () => cubit.loadWorkspace(),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: surfaces.insetSurface,
                      borderRadius: BorderRadius.circular(18.0),
                    ),
                    child: SizedBox(
                      width: 34.0,
                      height: 34.0,
                      child: Icon(
                        Icons.refresh_rounded,
                        size: 18.5,
                        color: surfaces.primaryInk,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4.0),
                HigTouchTarget(
                  key: const ValueKey<String>('goods_top_create_icon_btn'),
                  semanticsLabel: isVisitor ? ctx.t('goods_keeper.s_601a81ad') : ctx.t('goods_keeper.s_e6f1a3b2'),
                  onTap: isVisitor ? null : cubit.openCreateForm,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: isVisitor
                          ? surfaces.disabledContainer
                          : semantic.focusBlue.tintSurface,
                      borderRadius: BorderRadius.circular(18.0),
                    ),
                    child: SizedBox(
                      width: 34.0,
                      height: 34.0,
                      child: Icon(
                        Icons.add_rounded,
                        size: 20.0,
                        color: isVisitor
                            ? surfaces.disabledForeground
                            : semantic.focusBlue.foreground,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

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
            final double scaleFactor = scaler.scale(10.0) / 10.0;
            final double bottomDockSafePad =
                116.0 + (scaleFactor > 1.0 ? (scaleFactor - 1.0) * 56.0 : 0.0);
            final Widget listScroll = SingleChildScrollView(
              key: const ValueKey<String>('goods_keeper_single_scroll'),
              padding: EdgeInsets.fromLTRB(16.0, 12.0, 16.0, bottomDockSafePad),
              child: _buildListColumnContent(
                context: context,
                state: state,
                semantic: semantic,
                surfaces: surfaces,
                textStyles: textStyles,
                isVisitor: isVisitor,
                currencyPrefix: currencyPrefix,
              ),
            );

            return PopScope<Object?>(
              canPop: !state.form.isOpen,
              onPopInvokedWithResult: (bool didPop, Object? _) {
                if (!didPop && state.form.isOpen) {
                  widget.cubit.closeForm();
                }
              },
              child: ColoredBox(
                color: surfaces.groupedCanvas,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    listScroll,
                    if (state.form.isOpen)
                      Positioned.fill(
                        child: _buildGoodsFormModalSheetOverlay(
                          context: context,
                          state: state,
                          semantic: semantic,
                          surfaces: surfaces,
                          textStyles: textStyles,
                          isVisitor: isVisitor,
                          currencyPrefix: currencyPrefix,
                        ),
                      ),
                  ],
                ),
              ),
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
            message: context.trMsg(state.bannerMessage!),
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
              label: state.isLoading ? context.t('goods_keeper.s_6091fb8f') : context.t('goods_keeper.s_88a41463'),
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
                  context.t('goods_keeper.s_04739274'),
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 8.0,
                  children: <Widget>[
                    HigButton(
                      key: const ValueKey<String>('goods_refresh_btn'),
                      label: context.t('goods_keeper.s_0eb623a1'),
                      variant: HigButtonVariant.secondary,
                      onPressed: state.isLoading
                          ? null
                          : () => widget.cubit.loadWorkspace(),
                    ),
                    HigButton(
                      key: const ValueKey<String>('goods_open_create_btn'),
                      label: isVisitor ? context.t('goods_keeper.s_a9d288d1') : context.t('goods_keeper.s_e6f1a3b2'),
                      onPressed: isVisitor ? null : widget.cubit.openCreateForm,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12.0),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double scale =
                    MediaQuery.textScalerOf(context).scale(10.0) / 10.0;
                final List<Widget> tiles = <Widget>[
                  _buildStatMetricTile(
                    tileKey: 'goods_stat_tile_all_price',
                    amountKey: 'goods_stat_all_price',
                    label: context.t('goods_keeper.s_645a22ee'),
                    money: stats.allPrice,
                    currencyPrefix: currencyPrefix,
                    surfaces: surfaces,
                  ),
                  _buildStatMetricTile(
                    tileKey: 'goods_stat_tile_all_daily',
                    amountKey: 'goods_stat_all_daily_price',
                    label: context.t('goods_keeper.s_746df8a0'),
                    money: stats.allDailyPrice,
                    currencyPrefix: currencyPrefix,
                    surfaces: surfaces,
                    tone: AmountSemanticTone.orderIndigo,
                  ),
                  _buildStatMetricTile(
                    tileKey: 'goods_stat_tile_active_price',
                    amountKey: 'goods_stat_active_price',
                    label: context.t('goods_keeper.s_0617fd0e'),
                    money: stats.activePrice,
                    currencyPrefix: currencyPrefix,
                    surfaces: surfaces,
                  ),
                  _buildStatMetricTile(
                    tileKey: 'goods_stat_tile_active_daily',
                    amountKey: 'goods_stat_active_daily_price',
                    label: context.t('goods_keeper.s_dddcf8de'),
                    money: stats.activeDailyPrice,
                    currencyPrefix: currencyPrefix,
                    surfaces: surfaces,
                    tone: AmountSemanticTone.positiveInflow,
                  ),
                ];
                if (scale >= 2.0 || constraints.maxWidth < 250.0) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (int i = 0; i < tiles.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(height: 10.0),
                        tiles[i],
                      ],
                    ],
                  );
                }
                if (constraints.maxWidth >= 680.0 && scale < 1.35) {
                  return Row(
                    children: <Widget>[
                      for (int i = 0; i < tiles.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(width: 10.0),
                        Expanded(child: tiles[i]),
                      ],
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(child: tiles[0]),
                        const SizedBox(width: 10.0),
                        Expanded(child: tiles[1]),
                      ],
                    ),
                    const SizedBox(height: 10.0),
                    Row(
                      children: <Widget>[
                        Expanded(child: tiles[2]),
                        const SizedBox(width: 10.0),
                        Expanded(child: tiles[3]),
                      ],
                    ),
                  ],
                );
              },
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
    return DecoratedBox(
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
            HigCupertinoSearchField(
              textFieldKey:
                  const ValueKey<String>('goods_search_keyword_field'),
              controller: _searchCtrl,
              hintText: context.t('goods_keeper.s_6bffa0fd'),
              onChanged: widget.cubit.updateSearchKeywordDebounced,
              onSubmitted: widget.cubit.applySearchKeyword,
              onClear: () => widget.cubit.applySearchKeyword(''),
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
                HigSegmentItem<GoodsKeeperStatusEnum?>(
                  value: null,
                  label: context.t('bills.s_2d884d6a'),
                  itemKey: const ValueKey<String>('goods_filter_status_all'),
                ),
                for (final GoodsKeeperStatusEnum st
                    in GoodsKeeperStatusEnum.values)
                  HigSegmentItem<GoodsKeeperStatusEnum?>(
                    value: st,
                    label: st.labelForLocale(context.languageCode),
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
                  label: context.t('finance_orders.s_34294eff'),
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
                label: context.t('goods_keeper.s_b8319186'),
                summaryText: _resolveGoodsDictName(
                  state.expenseCategories,
                  state.categoryIdFilter,
                  fallback: context.t('bills.s_8712db55'),
                ),
                isPlaceholder: state.categoryIdFilter == null,
                onTap: () => _openGoodsSingleDictPicker(
                  context: context,
                  title: context.t('goods_keeper.s_6ad1e707'),
                  searchHint: context.t('goods_keeper.s_71b48765'),
                  allLabel: context.t('bills.s_8712db55'),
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
                label: context.t('goods_keeper.s_9fd10ffb'),
                summaryText: _resolveGoodsDictName(
                  state.enabledTags,
                  state.tagIdFilter,
                  fallback: context.t('bills.s_dd049cfb'),
                  prefixHash: true,
                ),
                isPlaceholder: state.tagIdFilter == null,
                onTap: () => _openGoodsSingleDictPicker(
                  context: context,
                  title: context.t('goods_keeper.s_b33b6a11'),
                  searchHint: context.t('bills.s_4c33da52'),
                  allLabel: context.t('bills.s_dd049cfb'),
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
                context.t('goods_keeper.s_b60c5048', <String, Object?>{'p0': state.items.length}),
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
      title: context.t('goods_keeper.s_3ff7d52b'),
      searchHint: context.t('goods_keeper.s_8171b4a7'),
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
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: false,
      elevation: 0.0,
      backgroundColor: HigColorTokens.oledCanvasDark.withValues(alpha: 0.0),
      builder: (BuildContext sheetContext) {
        final double scale =
            MediaQuery.textScalerOf(sheetContext).scale(10.0) / 10.0;
        final bool stackButtons = scale >= 1.85;

        Widget buildActionTile({
          required Key tileKey,
          required IconData icon,
          required String label,
          required SemanticColorCard card,
          required bool enabled,
          required VoidCallback onTap,
        }) {
          final Color bg =
              enabled ? card.tintSurface : surfaces.disabledContainer;
          final Color fg =
              enabled ? card.foreground : surfaces.disabledForeground;
          return HigCupertinoPressableRow(
            rowKey: tileKey,
            minHeight: 50.0,
            borderRadius: BorderRadius.circular(16.0),
            semanticsLabel: label,
            onTap: enabled ? onTap : null,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(
                  color: enabled
                      ? fg.withValues(alpha: 0.22)
                      : surfaces.cardDivider,
                  width: HigCupertinoMetrics.hairlineThickness,
                ),
              ),
              child: SizedBox(
                height: 50.0,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(icon, size: 18.0, color: fg),
                      const SizedBox(width: 7.0),
                      Flexible(
                        child: BalancedCjkLabel(
                          label,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        final Widget? lightboxTile = item.hasFile
            ? buildActionTile(
                tileKey: ValueKey<String>(
                  'goods_card_lightbox_btn_${item.goodsKeeperId}',
                ),
                icon: Icons.photo_library_outlined,
                label: sheetContext.t('goods_keeper.s_9c29489c'),
                card: semantic.focusBlue,
                enabled: true,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  widget.cubit.openGoodsLightboxForCard(item);
                },
              )
            : null;

        final Widget editTile = buildActionTile(
          tileKey: ValueKey<String>(
            'goods_card_edit_btn_${item.goodsKeeperId}',
          ),
          icon: Icons.edit_outlined,
          label: isVisitor
              ? sheetContext.t('goods_keeper.s_eee83620')
              : sheetContext.t('goods_keeper.s_5bc418c5'),
          card: semantic.systemSuccessTeal,
          enabled: !isVisitor,
          onTap: () {
            Navigator.of(sheetContext).pop();
            widget.cubit.openEditForm(item);
          },
        );

        final Widget deleteTile = buildActionTile(
          tileKey: ValueKey<String>(
            'goods_card_delete_btn_${item.goodsKeeperId}',
          ),
          icon: Icons.delete_outline_rounded,
          label: sheetContext.t('goods_keeper.s_db3bef45'),
          card: semantic.dangerCrimson,
          enabled: !isVisitor,
          onTap: () {
            Navigator.of(sheetContext).pop();
            widget.cubit.requestDeleteConfirm(item.goodsKeeperId);
          },
        );

        return HigDismissibleSheetSurface(
          animateExitBeforeDismiss: false,
          onDismiss: () => Navigator.of(sheetContext).pop(),
          child: Material(
            color: surfaces.groupedCanvas,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24.0)),
            clipBehavior: Clip.antiAlias,
            child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 18.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  HigVibrancySheetHeader(
                    child: Row(
                      children: <Widget>[
                        const SizedBox(width: 44.0, height: 44.0),
                        Expanded(
                          child: Center(
                            child: BalancedCjkLabel(
                              sheetContext.t('goods_keeper.s_342dfaa0'),
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 16.0,
                                fontWeight: FontWeight.w700,
                                color: surfaces.primaryInk,
                              ),
                            ),
                          ),
                        ),
                        HigSheetCloseButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 0.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        HigGroupedSectionCard(
                          squircleRadius: 18.0,
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                                                  children: <Widget>[
                                BalancedCjkLabel(
                                  item.goodsName,
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 17.0,
                                    fontWeight: FontWeight.w700,
                                    color: surfaces.primaryInk,
                                  ),
                                ),
                                const SizedBox(height: 8.0),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: SensitiveAmountText(
                                    money: item.price,
                                    currencyPrefix: currencyPrefix,
                                    style: const TextStyle(
                                      fontSize: 26.0,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (item.remark.trim().isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 6.0),
                                  Text(
                                    item.remark.trim(),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: surfaces.secondaryInk,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14.0),
                        if (lightboxTile != null) ...<Widget>[
                          if (stackButtons) ...<Widget>[
                            lightboxTile,
                            const SizedBox(height: 10.0),
                            editTile,
                          ] else
                            Row(
                              children: <Widget>[
                                Expanded(child: lightboxTile),
                                const SizedBox(width: 10.0),
                                Expanded(child: editTile),
                              ],
                            ),
                        ] else
                          editTile,
                        const SizedBox(height: 10.0),
                        deleteTile,
                      ],
                    ),
                  ),
                ],
              ),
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
                        label: item.status.labelForLocale(context.languageCode),
                        card: statusCard,
                      ),
                      if (item.categoryName.isNotEmpty)
                        _buildBadgeChip(
                          label: item.categoryName,
                          card: semantic.focusBlue,
                        ),
                      if (hasWarranty)
                        _buildBadgeChip(
                          label: warrantyExpired ? context.t('goods_keeper.s_5c8a509b') : context.t('goods_keeper.s_ca44b5fd'),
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
                      label: item.useByTimes ? context.t('goods_keeper.s_9b19518c') : context.t('goods_keeper.s_acb983c9'),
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
                    semanticsLabel: context.t('goods_keeper.s_8cf3b234', <String, Object?>{'p0': item.goodsName}),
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
                              label: context.t('goods_keeper.s_953f061c'),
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
                                label: context.t('goods_keeper.s_db727449'),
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
                                label: context.t('goods_keeper.s_d346955f'),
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
                        ' · ${item.useByTimes ? context.t('goods_keeper.s_e3fc3f7b', <String, Object?>{'p0': item.usageNum}) : context.t('goods_keeper.s_9cf8e7e3', <String, Object?>{'p0': item.holdingTime})}'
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
                          label: context.t('goods_keeper.s_e6b8279b'),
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
                    context.trMsg(kLegacyGoodsAtomicIncrementUnsupportedGuideZh),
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
                        context.t('goods_keeper.s_04748627', <String, Object?>{'p0': item.goodsName}),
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
                            label: context.t('bills.s_0ad952f3'),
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
                            label: context.t('app.s_d94a8eaf'),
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

  Widget _buildGoodsFormModalSheetOverlay({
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

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.cubit.closeForm,
          child: ColoredBox(
            color: HigColorTokens.oledCanvasDark.withValues(alpha: 0.42),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: HigDismissibleSheetSurface(
            enabled: !state.isSubmitting,
            onDismiss: widget.cubit.closeForm,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680.0),
              child: FractionallySizedBox(
                heightFactor: 0.90,
                child: Material(
                  key: const ValueKey<String>('goods_keeper_form_card'),
                color: surfaces.groupedCanvas,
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
                      HigVibrancySheetHeader(
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: BalancedCjkLabel(
                                form.isModify ? context.t('goods_keeper.s_5bc418c5') : context.t('goods_keeper.s_e6f1a3b2'),
                                style: textStyles.cardTitle(
                                  color: surfaces.primaryInk,
                                ),
                              ),
                            ),
                            HigSheetCloseButton(
                              buttonKey: const ValueKey<String>(
                                'goods_form_close_btn',
                              ),
                              semanticsLabel: context.t('goods_keeper.s_0594137c'),
                              onPressed: widget.cubit.closeForm,
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(
                            16.0,
                            12.0,
                            16.0,
                            20.0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              if (form.validationError != null &&
                                  form.validationError!.trim().isNotEmpty) ...<
                                Widget
                              >[
                                DecoratedBox(
                                  key: const ValueKey<String>(
                                    'goods_form_validation_error_banner',
                                  ),
                                  decoration: BoxDecoration(
                                    color: semantic.dangerCrimson.tintSurface,
                                    borderRadius: BorderRadius.circular(12.0),
                                    border: Border.all(
                                      color: semantic.dangerCrimson.foreground,
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12.0),
                                    child: Text(
                                      context.trMsg(form.validationError!),
                                      style: TextStyle(
                                        fontSize: 12.0,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            semantic.dangerCrimson.foreground,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10.0),
                              ],

                              HigGroupedSectionHeader(
                                context.t('goods_keeper.s_4c66a998'),
                                padding: const EdgeInsets.fromLTRB(
                                  4.0,
                                  2.0,
                                  4.0,
                                  6.0,
                                ),
                              ),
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
                                      label: st.labelForLocale(context.languageCode),
                                      enabled: !isVisitor,
                                      itemKey: ValueKey<String>(
                                        'goods_status_btn_${st.code}',
                                      ),
                                    ),
                                ],
                              ),

                              HigGroupedSectionHeader(context.t('finance_orders.s_a35fb190')),
                              HigGroupedSectionCard(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    HigCupertinoTextFieldRow(
                                      textFieldKey: const ValueKey<String>(
                                        'goods_form_name_field',
                                      ),
                                      controller: _goodsNameCtrl,
                                      label: context.t('goods_keeper.s_71251515'),
                                      hintText: context.t('goods_keeper.s_0fa9899f'),
                                      enabled: !isVisitor,
                                      onChanged: (String val) => widget.cubit
                                          .updateFormFields(goodsName: val),
                                    ),
                                    const HigInsetHairline(
                                      indent: HigCupertinoMetrics
                                          .plainRowHairlineIndent,
                                    ),
                                    SensitiveAmountField(
                                      key: const ValueKey<String>(
                                        'goods_form_price_field',
                                      ),
                                      controller: _priceCtrl,
                                      currencyPrefix: currencyPrefix,
                                      labelText: context.t('goods_keeper.s_9b21fb46'),
                                      hintText: '0.00',
                                      enabled: !isVisitor,
                                      embeddedInGroupedCard: true,
                                      onChanged: (String val) => widget.cubit
                                          .updateFormFields(priceText: val),
                                    ),
                                    const HigInsetHairline(
                                      indent: HigCupertinoMetrics
                                          .plainRowHairlineIndent,
                                    ),
                                    HigCupertinoTextFieldRow(
                                      textFieldKey: const ValueKey<String>(
                                        'goods_form_purchase_date_field',
                                      ),
                                      controller: _purchaseDateCtrl,
                                      label: context.t('goods_keeper.s_81f963d4'),
                                      hintText: context.t('goods_keeper.s_7b04c7d6'),
                                      enabled: !isVisitor,
                                      onChanged: (String val) => widget.cubit
                                          .updateFormFields(purchaseDate: val),
                                    ),
                                    const HigInsetHairline(
                                      indent: HigCupertinoMetrics
                                          .plainRowHairlineIndent,
                                    ),
                                    HigCupertinoTextFieldRow(
                                      textFieldKey: const ValueKey<String>(
                                        'goods_form_warranty_date_field',
                                      ),
                                      controller: _warrantyDateCtrl,
                                      label: context.t('goods_keeper.s_1df06099'),
                                      hintText: context.t('goods_keeper.s_6fe39c60'),
                                      enabled: !isVisitor,
                                      onChanged: (String val) => widget.cubit
                                          .updateFormFields(warrantyDate: val),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 10.0),
                              if (state.expenseCategories.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4.0,
                                  ),
                                  child: Text(
                                    form.categoryId != null
                                        ? context.t('goods_keeper.s_968938fc')
                                        : context.t('goods_keeper.s_4c5b56ea'),
                                    style: TextStyle(
                                      fontSize: 12.0,
                                      color: surfaces.mutedInk,
                                    ),
                                  ),
                                )
                              else
                                FbPickerSummaryRow(
                                  key: const ValueKey<String>(
                                    'goods_form_category_picker',
                                  ),
                                  leadingIcon: Icons.category_outlined,
                                  label: context.t('goods_keeper.s_426ce217'),
                                  summaryText: _resolveGoodsDictName(
                                    state.expenseCategories,
                                    form.categoryId,
                                    fallback: context.t('goods_keeper.s_9233790f'),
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
                                const SizedBox(height: 8.0),
                                FbPickerSummaryRow(
                                  key: const ValueKey<String>(
                                    'goods_form_tag_picker',
                                  ),
                                  leadingIcon: Icons.sell_outlined,
                                  label: context.t('goods_keeper.s_eb005661'),
                                  summaryText: _resolveGoodsDictName(
                                    state.enabledTags,
                                    form.tagId,
                                    fallback: context.t('goods_keeper.s_a979993f'),
                                    prefixHash: true,
                                  ),
                                  isPlaceholder: form.tagId == null,
                                  enabled: !isVisitor,
                                  onTap: isVisitor
                                      ? null
                                      : () => _openGoodsSingleDictPicker(
                                            context: context,
                                            title: context.t('goods_keeper.s_fbba51a9'),
                                            searchHint: context.t('bills.s_4c33da52'),
                                            allLabel: context.t('goods_keeper.s_27ee3445'),
                                            options: state.enabledTags,
                                            currentId: form.tagId,
                                            keyPrefix: 'goods_form_tag_chip',
                                            onPicked: (int? id) {
                                              if (id == null) {
                                                widget.cubit.updateFormFields(
                                                  clearTagId: true,
                                                );
                                              } else {
                                                widget.cubit.updateFormFields(
                                                  tagId: id,
                                                );
                                              }
                                            },
                                          ),
                                ),
                              ],

                              HigGroupedSectionHeader(context.t('goods_keeper.s_f2e8252e')),
                              HigGroupedSectionCard(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14.0,
                                        vertical: 8.0,
                                      ),
                                      child: Row(
                                        children: <Widget>[
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: <Widget>[
                                                BalancedCjkLabel(
                                                  context.t('goods_keeper.s_af1087d7'),
                                                  style: TextStyle(
                                                    fontSize: 14.0,
                                                    fontWeight: FontWeight.w500,
                                                    color: surfaces.primaryInk,
                                                  ),
                                                ),
                                                const SizedBox(height: 2.0),
                                                Text(
                                                  context.t('goods_keeper.s_00fac76b'),
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    color: surfaces.mutedInk,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8.0),
                                          HigCupertinoSwitch(
                                            switchKey: const ValueKey<String>(
                                              'goods_form_use_by_times_toggle',
                                            ),
                                            value: form.useByTimes,
                                            semanticsLabel: context.t('goods_keeper.s_af1087d7'),
                                            onChanged: isVisitor
                                                ? null
                                                : (bool next) => widget.cubit
                                                    .updateFormFields(
                                                      useByTimes: next,
                                                    ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (form.useByTimes) ...<Widget>[
                                      const HigInsetHairline(
                                        indent: HigCupertinoMetrics
                                            .plainRowHairlineIndent,
                                      ),
                                      HigCupertinoTextFieldRow(
                                        textFieldKey: const ValueKey<String>(
                                          'goods_form_usage_num_field',
                                        ),
                                        controller: _usageNumCtrl,
                                        label: context.t('goods_keeper.s_23199726'),
                                        hintText: '0',
                                        enabled: !isVisitor,
                                        keyboardType: TextInputType.number,
                                        onChanged: (String val) => widget.cubit
                                            .updateFormFields(
                                              usageNumText: val,
                                            ),
                                      ),
                                    ],
                                    const HigInsetHairline(
                                      indent: HigCupertinoMetrics
                                          .plainRowHairlineIndent,
                                    ),
                                    HigCupertinoTextFieldRow(
                                      textFieldKey: const ValueKey<String>(
                                        'goods_form_remark_field',
                                      ),
                                      controller: _remarkCtrl,
                                      label: context.t('accounts.s_5ca9b662'),
                                      hintText: context.t('goods_keeper.s_5a490ce3'),
                                      enabled: !isVisitor,
                                      onChanged: (String val) => widget.cubit
                                          .updateFormFields(remark: val),
                                    ),
                                  ],
                                ),
                              ),

                              if (form.status.requiresRetiredDate) ...<Widget>[
                                HigGroupedSectionHeader(context.t('goods_keeper.s_2380b0c0')),
                                HigGroupedSectionCard(
                                  key: ValueKey<String>(
                                    'goods_form_non_active_section_${form.status.code}',
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: <Widget>[
                                      HigCupertinoTextFieldRow(
                                        textFieldKey: const ValueKey<String>(
                                          'goods_form_retired_date_field',
                                        ),
                                        controller: _retiredDateCtrl,
                                        label: form.status ==
                                                GoodsKeeperStatusEnum.retired
                                            ? context.t('goods_keeper.s_0506816a')
                                            : context.t('goods_keeper.s_f58c7ba9'),
                                        hintText: context.t('goods_keeper.s_8533dfb7'),
                                        enabled: !isVisitor,
                                        onChanged: (String val) => widget.cubit
                                            .updateFormFields(retiredDate: val),
                                      ),
                                      if (form.status ==
                                          GoodsKeeperStatusEnum.retired) ...<
                                        Widget
                                      >[
                                        const HigInsetHairline(
                                          indent: HigCupertinoMetrics
                                              .plainRowHairlineIndent,
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.all(12.0),
                                          child: Text(
                                            context.t('goods_keeper.s_48225537'),
                                            key: const ValueKey<String>(
                                              'goods_form_retired_sold_price_hidden_note',
                                            ),
                                            style: TextStyle(
                                              fontSize: 12.0,
                                              fontWeight: FontWeight.w500,
                                              color: semantic
                                                  .pendingAmber.foreground,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (form.status.allowsSoldPrice) ...<
                                        Widget
                                      >[
                                        const HigInsetHairline(
                                          indent: HigCupertinoMetrics
                                              .plainRowHairlineIndent,
                                        ),
                                        SensitiveAmountField(
                                          key: const ValueKey<String>(
                                            'goods_form_sold_price_field',
                                          ),
                                          controller: _soldPriceCtrl,
                                          currencyPrefix: currencyPrefix,
                                          labelText: context.t('goods_keeper.s_31f1b4c9'),
                                          hintText: '0.00',
                                          enabled: !isVisitor,
                                          embeddedInGroupedCard: true,
                                          onChanged: (String val) =>
                                              widget.cubit.updateFormFields(
                                                soldPriceText: val,
                                              ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],

                              const SizedBox(height: 12.0),
                              DecoratedBox(
                                key: const ValueKey<String>(
                                  'goods_form_depreciation_preview_card',
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      semantic.systemSuccessTeal.tintSurface,
                                  borderRadius: BorderRadius.circular(14.0),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: Wrap(
                                    spacing: 14.0,
                                    runSpacing: 8.0,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: <Widget>[
                                      _buildInlineMoneyRow(
                                        label: context.t('goods_keeper.s_b3b3cd00'),
                                        money: previewNetCost,
                                        currencyPrefix: currencyPrefix,
                                        surfaces: surfaces,
                                        moneyKey: 'goods_preview_net_cost',
                                      ),
                                      _buildInlineMoneyRow(
                                        label: context.t('goods_keeper.s_5c102947'),
                                        money: previewDailyAvg,
                                        currencyPrefix: currencyPrefix,
                                        surfaces: surfaces,
                                        tone: AmountSemanticTone.orderIndigo,
                                        moneyKey: 'goods_preview_daily_avg',
                                      ),
                                      if (form.useByTimes)
                                        _buildInlineMoneyRow(
                                          label: context.t('goods_keeper.s_6cd7c741'),
                                          money: previewPerUseAvg,
                                          currencyPrefix: currencyPrefix,
                                          surfaces: surfaces,
                                          tone:
                                              AmountSemanticTone.positiveInflow,
                                          moneyKey: 'goods_preview_per_use_avg',
                                        ),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 12.0),
                              _buildAttachmentsEditorSection(
                                form: form,
                                semantic: semantic,
                                surfaces: surfaces,
                                isVisitor: isVisitor,
                              ),
                            ],
                          ),
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: surfaces.cardPrimary,
                          border: Border(
                            top: BorderSide(
                              color: surfaces.cardDivider,
                              width: HigCupertinoMetrics.hairlineThickness,
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            16.0,
                            10.0,
                            16.0,
                            12.0,
                          ),
                          child: HigButton(
                            key: const ValueKey<String>(
                              'goods_form_submit_btn',
                            ),
                            label: isVisitor
                                ? context.t('goods_keeper.s_476747c8')
                                : (form.isModify ? context.t('finance_orders.s_ff97607d') : context.t('goods_keeper.s_92afa59a')),
                            isBlindHighFrequency: true,
                            expandFullWidth: true,
                            onPressed: (isVisitor || state.isSubmitting)
                                ? null
                                : widget.cubit.submitForm,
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
        ),
      ],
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
                  context.t('goods_keeper.s_670dd3ba', <String, Object?>{'p0': form.totalEffectiveAttachmentCount, 'p1': AttachmentConstraints.maxAttachmentsPerOwner}),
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
                        label: context.t('goods_keeper.s_811b3181'),
                        variant: HigButtonVariant.secondary,
                        onPressed: isVisitor
                            ? null
                            : widget.cubit.undoAllPendingAttachmentRemovals,
                      ),
                    HigButton(
                      key: const ValueKey<String>('goods_pick_attachments_btn'),
                      label: context.t('goods_keeper.s_f0c12fd3'),
                      variant: HigButtonVariant.secondary,
                      onPressed: isVisitor
                          ? null
                          : () => _openGoodsAttachmentSourceSheet(context),
                    ),
                  ],
                ),
              ],
            ),
            if (form.isLoadingAttachments) ...<Widget>[
              const SizedBox(height: 8.0),
              Text(
                context.t('goods_keeper.s_c7c47788'),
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

  Future<void> _openGoodsAttachmentSourceSheet(BuildContext context) async {
    final HigAttachmentSourceChoice? choice =
        await HigAttachmentSourceSheet.show(
      context: context,
      title: context.t('media_picker.sheet_title'),
      galleryTitle: context.t('media_picker.pick_from_gallery'),
      gallerySubtitle: context.t('media_picker.pick_from_gallery_sub'),
      documentTitle: context.t('media_picker.pick_from_documents'),
      documentSubtitle: context.t('media_picker.pick_from_documents_sub'),
      cancelLabel: context.t('media_picker.cancel'),
    );
    if (choice == HigAttachmentSourceChoice.galleryImages) {
      await widget.cubit.pickNewGalleryImagesFromPlatform();
    } else if (choice == HigAttachmentSourceChoice.localDocuments) {
      await widget.cubit.pickNewDocumentFilesFromPlatform();
    }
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
              '${attachment.markedForRemoval ? context.t('goods_keeper.s_c38aef1d') : ""}',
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
                    label: context.t('goods_keeper.s_6d82087b'),
                    variant: HigButtonVariant.secondary,
                    onPressed: widget.cubit.openGoodsLightboxFromForm,
                  ),
                if (attachment.markedForRemoval)
                  HigButton(
                    key: ValueKey<String>(
                      'goods_existing_file_undo_btn_${vo.fileId}',
                    ),
                    label: context.t('goods_keeper.s_930fe982'),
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
                    label: context.t('goods_keeper.s_6c2bf501'),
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
                    label: context.t('app.s_d94a8eaf'),
                    variant: HigButtonVariant.secondary,
                    onPressed: () => widget.cubit
                        .cancelRemoveExistingAttachmentPrompt(vo.fileId),
                  ),
                ] else
                  HigButton(
                    key: ValueKey<String>(
                      'goods_existing_file_remove_btn_${vo.fileId}',
                    ),
                    label: context.t('goods_keeper.s_1498adee'),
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
              context.t('goods_keeper.s_84f7a4cd', <String, Object?>{'p0': picked.fileName, 'p1': picked.sizeBytes}),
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
                  label: context.t('goods_keeper.s_6d82087b'),
                  variant: HigButtonVariant.secondary,
                  onPressed: () => widget.cubit.openGoodsLightboxFromForm(
                    initialIndex: retainedOffset + index,
                  ),
                ),
                HigButton(
                  key: ValueKey<String>('goods_new_file_remove_btn_$index'),
                  label: context.t('goods_keeper.s_1498adee'),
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
          context.t('goods_keeper.s_1fe38fbe'),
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
              context.t('goods_keeper.s_771d1380'),
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w600,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 8.0),
            Text(
              isVisitor
                  ? context.t('goods_keeper.s_0ebe37e5')
                  : context.t('goods_keeper.s_5cc5d6b9'),
              style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
            ),
          ],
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

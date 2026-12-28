import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/dictionaries/application/dictionaries_cubit.dart';
import 'package:fortuneboot/features/dictionaries/data/dictionaries_models_and_service.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 分类、标签、交易对象、账本成员与回收站高密度消费级列表视图（`UI-P2` 深度瘦身重构）。
///
/// 【工程约束 / 防误报】
/// 1. 彻底移除顶部冗余工程横幅卡，改为紧凑工具栏图标刷新 + 下拉刷新；
/// 2. 分类树与标签树采用 `52~60pt` 高密度可折叠树列表行（`0pt / 20pt / 40pt` 缩进 + `2px` 树形导轨线），
///    常态隐藏冗余路径文本与「已启用」绿牌，一屏可清晰浏览 9~11 项，点击行直接打开编辑弹窗，右侧仅保留 `+`（新增子项）与 `⋯`（更多操作）；
/// 3. `2.0x / 3.0x` 大字阶下自动收窄每级缩进至 `8pt` 并弹性换行，确保 `360pt~390pt` 窄屏零横向溢出、零单字竖排；
/// 4. `VISITOR=3` 只读角色下全部写入口呈现 58 色不透明禁用灰且不绑定写回调，前置零发包。
class DictionariesGovernanceView extends StatefulWidget {
  const DictionariesGovernanceView({
    required this.cubit,
    super.key,
    this.onNavigateToBooksRecycleBin,
    this.onNavigateToAccountsRecycleBin,
  });

  final DictionariesCubit cubit;
  final VoidCallback? onNavigateToBooksRecycleBin;
  final VoidCallback? onNavigateToAccountsRecycleBin;

  @override
  State<DictionariesGovernanceView> createState() =>
      _DictionariesGovernanceViewState();
}

class _DictionariesGovernanceViewState
    extends State<DictionariesGovernanceView> {
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: widget.cubit.state.searchQuery);
    final DictionariesState initial = widget.cubit.state;
    if (widget.cubit.activeBookId != null &&
        initial.activeCategoriesFlat.isEmpty &&
        initial.recycledCategoryEntries.isEmpty &&
        initial.activeTagsFlat.isEmpty &&
        initial.recycledTagEntries.isEmpty &&
        initial.activePayees.isEmpty &&
        initial.activeMembers.isEmpty &&
        !initial.isLoading) {
      widget.cubit.loadAllForActiveBook();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openTreeNodeActionSheet<T extends TreeStructuredDictionaryVo>({
    required BuildContext context,
    required DictionaryDomainKind domain,
    required DictionaryTreeNode<T> node,
    required bool canWrite,
  }) async {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    await showFbAdaptivePickerOverlay<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 20.0),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: BalancedCjkLabel(
                        node.vo.displayName,
                        style: TextStyle(
                          fontSize: 16.0,
                          fontWeight: FontWeight.w700,
                          color: surfaces.primaryInk,
                        ),
                      ),
                    ),
                    HigIconButton(
                      icon: Icons.close,
                      semanticsLabel: sheetCtx.tr('关闭操作菜单', 'Close menu'),
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                    ),
                  ],
                ),
                if (node.breadcrumbPath.contains(' / ')) ...<Widget>[
                  const SizedBox(height: 4.0),
                  Text(
                    node.breadcrumbPath,
                    style: TextStyle(
                      fontSize: 12.0,
                      color: surfaces.mutedInk,
                    ),
                  ),
                ],
                const SizedBox(height: 12.0),
                if (domain == DictionaryDomainKind.tag) ...<Widget>[
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: <Widget>[
                      HigActionChip(
                        key: ValueKey<String>(
                          'tag_${node.nodeId}_expense_switch',
                        ),
                        label: sheetCtx.tr('可用于支出', 'Allow Expense'),
                        selected: node.vo.canExpense,
                        onTap: canWrite
                            ? () {
                                Navigator.of(sheetCtx).pop();
                                widget.cubit.toggleDirectionFlag(
                                  domain: DictionaryDomainKind.tag,
                                  bookId: node.vo.bookId,
                                  recordId: node.nodeId,
                                  flagKind: 'expense',
                                  nextAllowed: !node.vo.canExpense,
                                );
                              }
                            : null,
                      ),
                      HigActionChip(
                        key: ValueKey<String>(
                          'tag_${node.nodeId}_income_switch',
                        ),
                        label: sheetCtx.tr('可用于收入', 'Allow Income'),
                        selected: node.vo.canIncome,
                        onTap: canWrite
                            ? () {
                                Navigator.of(sheetCtx).pop();
                                widget.cubit.toggleDirectionFlag(
                                  domain: DictionaryDomainKind.tag,
                                  bookId: node.vo.bookId,
                                  recordId: node.nodeId,
                                  flagKind: 'income',
                                  nextAllowed: !node.vo.canIncome,
                                );
                              }
                            : null,
                      ),
                      HigActionChip(
                        key: ValueKey<String>(
                          'tag_${node.nodeId}_transfer_switch',
                        ),
                        label: sheetCtx.tr('可用于转账', 'Allow Transfer'),
                        selected: node.vo.canTransfer,
                        onTap: canWrite
                            ? () {
                                Navigator.of(sheetCtx).pop();
                                widget.cubit.toggleDirectionFlag(
                                  domain: DictionaryDomainKind.tag,
                                  bookId: node.vo.bookId,
                                  recordId: node.nodeId,
                                  flagKind: 'transfer',
                                  nextAllowed: !node.vo.canTransfer,
                                );
                              }
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12.0),
                ],
                HigButton(
                  key: ValueKey<String>(
                    'tree_edit_${domain.name}_${node.nodeId}',
                  ),
                  label: sheetCtx.tr('编辑', 'Edit'),
                  variant: HigButtonVariant.secondary,
                  expandFullWidth: true,
                  onPressed: canWrite
                      ? () {
                          Navigator.of(sheetCtx).pop();
                          widget.cubit.openEditModal(
                            snapshot: node.toSnapshotDto(domain),
                            descendantIds: node.descendantIds,
                          );
                        }
                      : null,
                ),
                if (node.canAddChild) ...<Widget>[
                  const SizedBox(height: 8.0),
                  HigButton(
                    label: sheetCtx.tr('新增子项', 'Add Sub-Item'),
                    variant: HigButtonVariant.secondary,
                    expandFullWidth: true,
                    onPressed: canWrite
                        ? () {
                            Navigator.of(sheetCtx).pop();
                            widget.cubit.openCreateChildModal(
                              domain: domain,
                              parentNodeId: node.nodeId,
                              parentDepth: node.depth,
                              inheritedCategoryType:
                                  node.vo.effectiveCategoryType,
                              bookIdOverride: node.vo.bookId,
                            );
                          }
                        : null,
                  ),
                ],
                const SizedBox(height: 8.0),
                HigButton(
                  key: ValueKey<String>(
                    'tree_toggle_enable_${domain.name}_${node.nodeId}',
                  ),
                  label: node.vo.enable
                      ? sheetCtx.tr('停用', 'Disable')
                      : sheetCtx.tr('启用', 'Enable'),
                  variant: HigButtonVariant.secondary,
                  expandFullWidth: true,
                  onPressed: canWrite
                      ? () {
                          Navigator.of(sheetCtx).pop();
                          widget.cubit.toggleEntryEnable(
                            domain: domain,
                            bookId: node.vo.bookId,
                            recordId: node.nodeId,
                            nextEnabled: !node.vo.enable,
                          );
                        }
                      : null,
                ),
                const SizedBox(height: 8.0),
                HigButton(
                  key: ValueKey<String>(
                    'tree_recycle_${domain.name}_${node.nodeId}',
                  ),
                  label: sheetCtx.tr('移入回收站', 'Move to Trash'),
                  variant: HigButtonVariant.danger,
                  expandFullWidth: true,
                  onPressed: canWrite
                      ? () {
                          Navigator.of(sheetCtx).pop();
                          widget.cubit.moveEntryToRecycleBin(
                            domain: domain,
                            bookId: node.vo.bookId,
                            recordId: node.nodeId,
                            displayName: node.vo.displayName,
                          );
                        }
                      : null,
                ),
                const SizedBox(height: 4.0),
                Text(
                  sheetCtx.tr(
                    '移入回收站后随时可恢复，不影响历史流水记录。',
                    'Items in Trash can be restored anytime without affecting historical bills.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.0,
                    color: semantic.surfaces.mutedInk,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openFlatItemActionSheet({
    required BuildContext context,
    required DictionaryDomainKind domain,
    required int bookId,
    required int recordId,
    required String displayName,
    required bool enabled,
    required DictionaryItemSnapshotDto snapshot,
    required bool canWrite,
    bool? canExpense,
    bool? canIncome,
  }) async {
    final FortuneSurfacePalette surfaces =
        FortuneSemanticTheme.of(context).surfaces;
    final String prefix =
        domain == DictionaryDomainKind.payee ? 'payee' : 'member';

    await showFbAdaptivePickerOverlay<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 20.0),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: BalancedCjkLabel(
                        displayName,
                        style: TextStyle(
                          fontSize: 16.0,
                          fontWeight: FontWeight.w700,
                          color: surfaces.primaryInk,
                        ),
                      ),
                    ),
                    HigIconButton(
                      icon: Icons.close,
                      semanticsLabel: sheetCtx.tr('关闭操作菜单', 'Close menu'),
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 12.0),
                if (domain == DictionaryDomainKind.payee &&
                    canExpense != null &&
                    canIncome != null) ...<Widget>[
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: <Widget>[
                      HigActionChip(
                        key: ValueKey<String>(
                          'payee_${recordId}_expense_switch',
                        ),
                        label: sheetCtx.tr('可用于支出', 'Allow Expense'),
                        selected: canExpense,
                        onTap: canWrite
                            ? () {
                                Navigator.of(sheetCtx).pop();
                                widget.cubit.toggleDirectionFlag(
                                  domain: DictionaryDomainKind.payee,
                                  bookId: bookId,
                                  recordId: recordId,
                                  flagKind: 'expense',
                                  nextAllowed: !canExpense,
                                );
                              }
                            : null,
                      ),
                      HigActionChip(
                        key: ValueKey<String>(
                          'payee_${recordId}_income_switch',
                        ),
                        label: sheetCtx.tr('可用于收入', 'Allow Income'),
                        selected: canIncome,
                        onTap: canWrite
                            ? () {
                                Navigator.of(sheetCtx).pop();
                                widget.cubit.toggleDirectionFlag(
                                  domain: DictionaryDomainKind.payee,
                                  bookId: bookId,
                                  recordId: recordId,
                                  flagKind: 'income',
                                  nextAllowed: !canIncome,
                                );
                              }
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12.0),
                ],
                HigButton(
                  key: ValueKey<String>('${prefix}_edit_$recordId'),
                  label: sheetCtx.tr('编辑', 'Edit'),
                  variant: HigButtonVariant.secondary,
                  expandFullWidth: true,
                  onPressed: canWrite
                      ? () {
                          Navigator.of(sheetCtx).pop();
                          widget.cubit.openEditModal(snapshot: snapshot);
                        }
                      : null,
                ),
                const SizedBox(height: 8.0),
                HigButton(
                  key: ValueKey<String>('${prefix}_toggle_enable_$recordId'),
                  label: enabled
                      ? sheetCtx.tr('停用', 'Disable')
                      : sheetCtx.tr('启用', 'Enable'),
                  variant: HigButtonVariant.secondary,
                  expandFullWidth: true,
                  onPressed: canWrite
                      ? () {
                          Navigator.of(sheetCtx).pop();
                          widget.cubit.toggleEntryEnable(
                            domain: domain,
                            bookId: bookId,
                            recordId: recordId,
                            nextEnabled: !enabled,
                          );
                        }
                      : null,
                ),
                const SizedBox(height: 8.0),
                HigButton(
                  key: ValueKey<String>('${prefix}_recycle_$recordId'),
                  label: sheetCtx.tr('移入回收站', 'Move to Trash'),
                  variant: HigButtonVariant.danger,
                  expandFullWidth: true,
                  onPressed: canWrite
                      ? () {
                          Navigator.of(sheetCtx).pop();
                          widget.cubit.moveEntryToRecycleBin(
                            domain: domain,
                            bookId: bookId,
                            recordId: recordId,
                            displayName: displayName,
                          );
                        }
                      : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final double scaleFactor = scaler.scale(10.0) / 10.0;
    final bool compactIndentForLargeScale = scaleFactor >= 1.8;

    return BlocProvider<DictionariesCubit>.value(
      value: widget.cubit,
      child: BlocBuilder<ActiveScopeCubit, ActiveScopeState>(
        builder: (BuildContext context, ActiveScopeState scopeState) {
          final int? activeBookId = scopeState.snapshot.bookId;
          final bool canWrite =
              scopeState.bookCapabilities.bookActorPermission;

          return BlocBuilder<DictionariesCubit, DictionariesState>(
            builder: (BuildContext context, DictionariesState state) {
              return RefreshIndicator(
                onRefresh: () => widget.cubit.loadAllForActiveBook(),
                child: SingleChildScrollView(
                  key: const ValueKey<String>('dictionaries_governance_scroll'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 28.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _buildTopDomainTabs(
                        state: state,
                        semantic: semantic,
                      ),
                      if (!canWrite) ...<Widget>[
                        const SizedBox(height: 8.0),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: surfaces.insetSurface,
                            borderRadius: BorderRadius.circular(10.0),
                            border: Border.all(color: surfaces.cardDivider),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12.0,
                              vertical: 7.0,
                            ),
                            child: Text(
                              context.tr(
                                '当前为访客只读模式，仅供浏览分类、标签与成员。',
                                'Viewer read-only mode: browse categories, tags, payees, and members.',
                              ),
                              style: TextStyle(
                                fontSize: 12.0,
                                color: surfaces.secondaryInk,
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (state.feedbackMessage != null) ...<Widget>[
                        const SizedBox(height: 8.0),
                        _buildFeedbackBanner(
                          message: state.feedbackMessage!,
                          isError: state.isErrorFeedback,
                          semantic: semantic,
                        ),
                      ],
                      if (state.activeTab !=
                          DictionariesCenterTab.recycleBin) ...<Widget>[
                        const SizedBox(height: 10.0),
                        _buildCompactToolbar(
                          state: state,
                          canWrite: canWrite && activeBookId != null,
                          activeBookId: activeBookId,
                          semantic: semantic,
                          surfaces: surfaces,
                          expandedScale: compactIndentForLargeScale,
                        ),
                      ],
                      const SizedBox(height: 10.0),
                      switch (state.activeTab) {
                        DictionariesCenterTab.categories =>
                          _buildCategoriesTreeSection(
                            context: context,
                            state: state,
                            canWrite: canWrite,
                            compactIndent: compactIndentForLargeScale,
                            semantic: semantic,
                            surfaces: surfaces,
                          ),
                        DictionariesCenterTab.tags => _buildTagsTreeSection(
                            context: context,
                            state: state,
                            canWrite: canWrite,
                            compactIndent: compactIndentForLargeScale,
                            semantic: semantic,
                            surfaces: surfaces,
                          ),
                        DictionariesCenterTab.payees => _buildPayeesFlatSection(
                            context: context,
                            state: state,
                            canWrite: canWrite,
                            compactIndent: compactIndentForLargeScale,
                            semantic: semantic,
                            surfaces: surfaces,
                          ),
                        DictionariesCenterTab.members =>
                          _buildMembersFlatSection(
                            context: context,
                            state: state,
                            canWrite: canWrite,
                            compactIndent: compactIndentForLargeScale,
                            semantic: semantic,
                            surfaces: surfaces,
                          ),
                        DictionariesCenterTab.recycleBin =>
                          _buildUnifiedSixRecycleBinsSection(
                            state: state,
                            canWrite: canWrite,
                            semantic: semantic,
                            surfaces: surfaces,
                          ),
                      },
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildTopDomainTabs({
    required DictionariesState state,
    required FortuneSemanticTheme semantic,
  }) {
    return HigSegmentedControl<DictionariesCenterTab>(
      selectedValue: state.activeTab,
      onChanged: widget.cubit.selectTab,
      items: <HigSegmentItem<DictionariesCenterTab>>[
        for (final DictionariesCenterTab tab in DictionariesCenterTab.values)
          HigSegmentItem<DictionariesCenterTab>(
            value: tab,
            label: tab == DictionariesCenterTab.recycleBin &&
                    state.totalBookScopedRecycledCount > 0
                ? '${tab.labelForLocale(context.languageCode)} (${state.totalBookScopedRecycledCount})'
                : tab.labelForLocale(context.languageCode),
            itemKey: ValueKey<String>('dict_center_tab_${tab.name}'),
          ),
      ],
    );
  }

  Widget _buildFeedbackBanner({
    required String message,
    required bool isError,
    required FortuneSemanticTheme semantic,
  }) {
    final SemanticColorCard tone =
        isError ? semantic.dangerCrimson : semantic.systemSuccessTeal;
    return DecoratedBox(
      key: const ValueKey<String>('dict_feedback_banner'),
      decoration: BoxDecoration(
        color: tone.tintSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: tone.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Text(
          message,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: tone.foreground,
          ),
        ),
      ),
    );
  }

  Widget _buildCompactToolbar({
    required DictionariesState state,
    required bool canWrite,
    required int? activeBookId,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
  }) {
    final DictionaryDomainKind domain = switch (state.activeTab) {
      DictionariesCenterTab.categories => DictionaryDomainKind.category,
      DictionariesCenterTab.tags => DictionaryDomainKind.tag,
      DictionariesCenterTab.payees => DictionaryDomainKind.payee,
      DictionariesCenterTab.members => DictionaryDomainKind.member,
      DictionariesCenterTab.recycleBin => DictionaryDomainKind.category,
    };

    final String shortSearchLabel = switch (domain) {
      DictionaryDomainKind.category =>
        context.tr('搜索分类...', 'Search categories…'),
      DictionaryDomainKind.tag => context.tr('搜索标签...', 'Search tags…'),
      DictionaryDomainKind.payee =>
        context.tr('搜索交易对象...', 'Search payees…'),
      DictionaryDomainKind.member =>
        context.tr('搜索成员...', 'Search members…'),
    };

    final bool hasCollapsedNodes = domain == DictionaryDomainKind.category
        ? state.hasCollapsedCurrentCategoryNodes
        : state.hasCollapsedTagNodes;

    final Widget searchBox = HigCupertinoSearchField(
      textFieldKey: const ValueKey<String>('dict_search_field'),
      controller: _searchCtrl,
      hintText: shortSearchLabel,
      onChanged: widget.cubit.updateSearchQuery,
      onClear: () => widget.cubit.updateSearchQuery(''),
    );

    final List<Widget> trailingActions = <Widget>[
      if (domain.isTreeStructured)
        HigIconButton(
          key: const ValueKey<String>('dict_toggle_expand_all_btn'),
          icon: hasCollapsedNodes ? Icons.unfold_more : Icons.unfold_less,
          semanticsLabel: hasCollapsedNodes
              ? context.tr('全部展开', 'Expand all')
              : context.tr('全部折叠', 'Collapse all'),
          onPressed: () => widget.cubit.toggleExpandOrCollapseAll(domain),
        ),
      HigButton(
        key: ValueKey<String>('dict_create_root_${domain.name}_btn'),
        label: context.tr('+ 新建', '+ New'),
        onPressed: canWrite
            ? () => widget.cubit.openCreateRootModal(
                  domain: domain,
                  bookIdOverride: activeBookId,
                )
            : null,
      ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (expandedScale) ...<Widget>[
          searchBox,
          const SizedBox(height: 8.0),
          Wrap(
            spacing: 8.0,
            runSpacing: 8.0,
            children: trailingActions,
          ),
        ] else
          Row(
            children: <Widget>[
              Expanded(child: searchBox),
              for (final Widget action in trailingActions) ...<Widget>[
                const SizedBox(width: 6.0),
                action,
              ],
            ],
          ),
        if (domain == DictionaryDomainKind.category) ...<Widget>[
          const SizedBox(height: 8.0),
          Wrap(
            spacing: 8.0,
            runSpacing: 6.0,
            children: <Widget>[
              for (final CategoryTypeEnum ct in CategoryTypeEnum.values)
                HigActionChip(
                  key: ValueKey<String>('dict_cat_type_tab_${ct.code}'),
                  label: ct.labelForLocale(context.languageCode),
                  selected: state.activeCategoryType == ct,
                  onTap: () => widget.cubit.selectCategoryType(ct),
                ),
            ],
          ),
        ],
      ],
    );
  }

  // ── View 3.1：收支分类高密度三级树（52~60pt/行） ──

  Widget _buildCategoriesTreeSection({
    required BuildContext context,
    required DictionariesState state,
    required bool canWrite,
    required bool compactIndent,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final List<DictionaryTreeRenderRow<FortuneCategoryVo>> rows =
        state.visibleCategoryRows;
    if (rows.isEmpty) {
      return _buildEmptyCard(
        title: context.tr(
          '暂无${state.activeCategoryType.labelZh}',
          'No ${state.activeCategoryType.labelEn}',
        ),
        subtitle: context.tr(
          '点击右上角「+ 新建」即可创建常用收支分类。',
          'Tap "+ New" at top right to create categories.',
        ),
        surfaces: surfaces,
      );
    }

    final SemanticColorCard accent =
        state.activeCategoryType == CategoryTypeEnum.expense
            ? semantic.negativeOutflow
            : semantic.positiveInflow;
    final bool isSearching = state.searchQuery.trim().isNotEmpty;

    return Column(
      key: const ValueKey<String>('dict_category_tree_list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final DictionaryTreeRenderRow<FortuneCategoryVo> row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 4.0),
            child: _buildCompactTreeRow<FortuneCategoryVo>(
              context: context,
              domain: DictionaryDomainKind.category,
              row: row,
              accentCard: accent,
              canWrite: canWrite,
              compactIndent: compactIndent,
              showSearchBreadcrumb: isSearching,
              directionMicroTag: null,
              semantic: semantic,
              surfaces: surfaces,
            ),
          ),
      ],
    );
  }

  // ── View 3.2：交易标签高密度三级树（52~60pt/行） ──

  Widget _buildTagsTreeSection({
    required BuildContext context,
    required DictionariesState state,
    required bool canWrite,
    required bool compactIndent,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final List<DictionaryTreeRenderRow<FortuneTagVo>> rows =
        state.visibleTagRows;
    if (rows.isEmpty) {
      return _buildEmptyCard(
        title: context.tr('暂无标签', 'No Tags'),
        subtitle: context.tr(
          '点击右上角「+ 新建」添加日常记账标签，支持多级分组管理。',
          'Tap "+ New" at top right to add hierarchical tags.',
        ),
        surfaces: surfaces,
      );
    }

    final bool isSearching = state.searchQuery.trim().isNotEmpty;

    return Column(
      key: const ValueKey<String>('dict_tag_tree_list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final DictionaryTreeRenderRow<FortuneTagVo> row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 4.0),
            child: _buildCompactTreeRow<FortuneTagVo>(
              context: context,
              domain: DictionaryDomainKind.tag,
              row: row,
              accentCard: semantic.transferPurple,
              canWrite: canWrite,
              compactIndent: compactIndent,
              showSearchBreadcrumb: isSearching,
              directionMicroTag: _formatTagDirectionMicroTag(row.node.vo, english: context.isEn),
              semantic: semantic,
              surfaces: surfaces,
            ),
          ),
      ],
    );
  }

  String? _formatTagDirectionMicroTag(FortuneTagVo vo, {bool english = false}) {
    if (vo.canExpense && vo.canIncome && vo.canTransfer) {
      return null;
    }
    if (english) {
      final List<String> dirsEn = <String>[
        if (vo.canExpense) 'Exp',
        if (vo.canIncome) 'Inc',
        if (vo.canTransfer) 'Xfer',
      ];
      return dirsEn.isEmpty ? 'Blocked' : '${dirsEn.join("·")} only';
    }
    final List<String> dirs = <String>[
      if (vo.canExpense) '支',
      if (vo.canIncome) '收',
      if (vo.canTransfer) '转',
    ];
    return dirs.isEmpty ? '已禁记账' : '仅${dirs.join('·')}';
  }

  /// 高密度 52~60pt 三级树节点行（0pt / 20pt / 40pt 缩进 + 2px 树形导轨线，零紫框巨卡）。
  Widget _buildCompactTreeRow<T extends TreeStructuredDictionaryVo>({
    required BuildContext context,
    required DictionaryDomainKind domain,
    required DictionaryTreeRenderRow<T> row,
    required SemanticColorCard accentCard,
    required bool canWrite,
    required bool compactIndent,
    required bool showSearchBreadcrumb,
    required String? directionMicroTag,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final DictionaryTreeNode<T> node = row.node;
    final int depth = node.depth;
    final bool isRoot = depth == 1;
    final double perLevelIndent = compactIndent ? 8.0 : 20.0;
    final double leftIndent = (depth - 1) * perLevelIndent;

    final Widget expandOrLeafSlot = node.hasChildren
        ? HigTouchTarget(
            key: ValueKey<String>(
              'tree_toggle_expand_${domain.name}_${node.nodeId}',
            ),
            semanticsLabel: row.isExpanded
                ? context.tr('收起 ${node.vo.displayName}', 'Collapse ${node.vo.displayName}')
                : context.tr('展开 ${node.vo.displayName}', 'Expand ${node.vo.displayName}'),
            onTap: () => widget.cubit.toggleNodeExpanded(
              domain: domain,
              nodeId: node.nodeId,
            ),
            child: Center(
              child: HigCupertinoChevron(
                expanded: row.isExpanded,
                size: 15.5,
                color: surfaces.secondaryInk,
              ),
            ),
          )
        : SizedBox(
            width: 32.0,
            height: 44.0,
            child: Center(
              child: Icon(
                domain == DictionaryDomainKind.category
                    ? Icons.category_outlined
                    : Icons.sell_outlined,
                size: 15.0,
                color: node.vo.enable
                    ? accentCard.foreground
                    : surfaces.mutedInk,
              ),
            ),
          );

    final Widget nameAndMeta = HigTouchTarget(
      semanticsLabel: context.tr('编辑 ${node.vo.displayName}', 'Edit ${node.vo.displayName}'),
      onTap: canWrite
          ? () => widget.cubit.openEditModal(
                snapshot: node.toSnapshotDto(domain),
                descendantIds: node.descendantIds,
              )
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Wrap(
              spacing: 6.0,
              runSpacing: 4.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                BalancedCjkLabel(
                  node.vo.displayName,
                  style: TextStyle(
                    fontSize: isRoot ? 14.5 : 14.0,
                    fontWeight: isRoot ? FontWeight.w700 : FontWeight.w600,
                    color: node.vo.enable
                        ? surfaces.primaryInk
                        : surfaces.mutedInk,
                  ),
                ),
                if (node.hasChildren)
                  DecoratedBox(
                    key: ValueKey<String>(
                      'tree_child_count_badge_${domain.name}_${node.nodeId}',
                    ),
                    decoration: BoxDecoration(
                      color: surfaces.insetSurface,
                      borderRadius: BorderRadius.circular(999.0),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6.5,
                        vertical: 1.5,
                      ),
                      child: Text(
                        context.tr(
                          '${node.children.length} 项',
                          '${node.children.length} ${node.children.length == 1 ? "item" : "items"}',
                        ),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: surfaces.secondaryInk,
                          fontFeatures: HigTextStyles.tabularFigureFeatures,
                        ),
                      ),
                    ),
                  ),
                if (!node.vo.enable)
                  _buildSubtleMicroBadge(
                    text: context.tr('已停用', 'Disabled'),
                    card: semantic.neutralGraphite,
                  ),
                if (directionMicroTag != null)
                  _buildSubtleMicroBadge(
                    text: directionMicroTag,
                    card: semantic.editingSlate,
                  ),
              ],
            ),
            if (showSearchBreadcrumb && node.breadcrumbPath.contains(' / '))
              Padding(
                padding: const EdgeInsets.only(top: 2.0),
                child: Text(
                  node.breadcrumbPath,
                  key: ValueKey<String>(
                    'tree_breadcrumb_${domain.name}_${node.nodeId}',
                  ),
                  style: TextStyle(
                    fontSize: 11.0,
                    color: surfaces.mutedInk,
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    final List<Widget> actionIcons = <Widget>[
      if (node.canAddChild)
        HigIconButton(
          key: ValueKey<String>(
            'tree_add_child_${domain.name}_${node.nodeId}',
          ),
          icon: Icons.add,
          semanticsLabel: context.tr('新增子项', 'Add Sub-Item'),
          onPressed: canWrite
              ? () => widget.cubit.openCreateChildModal(
                    domain: domain,
                    parentNodeId: node.nodeId,
                    parentDepth: node.depth,
                    inheritedCategoryType: node.vo.effectiveCategoryType,
                    bookIdOverride: node.vo.bookId,
                  )
              : null,
        ),
      HigIconButton(
        key: ValueKey<String>(
          'tree_more_${domain.name}_${node.nodeId}',
        ),
        icon: Icons.more_horiz,
        semanticsLabel: context.tr('更多操作', 'More actions'),
        onPressed: () => _openTreeNodeActionSheet<T>(
          context: context,
          domain: domain,
          node: node,
          canWrite: canWrite,
        ),
      ),
    ];

    final Widget nodeCard = DecoratedBox(
      key: ValueKey<String>(
        'tree_node_card_${domain.name}_${node.nodeId}',
      ),
      decoration: BoxDecoration(
        color: isRoot ? surfaces.cardPrimary : surfaces.subtleRowSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
        child: compactIndent
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      expandOrLeafSlot,
                      const SizedBox(width: 4.0),
                      Expanded(child: nameAndMeta),
                    ],
                  ),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 6.0,
                    runSpacing: 6.0,
                    children: actionIcons,
                  ),
                ],
              )
            : Row(
                children: <Widget>[
                  expandOrLeafSlot,
                  const SizedBox(width: 4.0),
                  Expanded(child: nameAndMeta),
                  for (final Widget btn in actionIcons) ...<Widget>[
                    const SizedBox(width: 4.0),
                    btn,
                  ],
                ],
              ),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(left: leftIndent),
      child: isRoot
          ? nodeCard
          : DecoratedBox(
              // 【工程约束 / 防误报】子层级 2px 纵向导轨采用左边框容器渲染，严禁使用 IntrinsicHeight 包裹含 LayoutBuilder 的 BalancedCjkLabel 组件。
              key: ValueKey<String>(
                'tree_guide_rail_${domain.name}_${node.nodeId}',
              ),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: surfaces.inputBorder,
                    width: 2.0,
                  ),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: nodeCard,
              ),
            ),
    );
  }

  // ── View 3.3：交易对象（商户）56~60pt 高密度单行列表 ──

  Widget _buildPayeesFlatSection({
    required BuildContext context,
    required DictionariesState state,
    required bool canWrite,
    required bool compactIndent,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final List<FortunePayeeVo> list = state.visiblePayees;
    if (list.isEmpty) {
      return _buildEmptyCard(
        title: context.tr('暂无交易对象', 'No Payees'),
        subtitle: context.tr(
          '记录常用商家或往来对象，方便记账时快速关联。',
          'Save frequent merchants or counterparties for quick linking.',
        ),
        surfaces: surfaces,
      );
    }

    return Column(
      key: const ValueKey<String>('dict_payee_list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final FortunePayeeVo payee in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 6.0),
            child: DecoratedBox(
              key: ValueKey<String>('payee_card_${payee.payeeId}'),
              decoration: BoxDecoration(
                color: surfaces.cardPrimary,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: surfaces.cardDivider),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 6.0,
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.storefront_outlined,
                      size: 18.0,
                      color: payee.enable
                          ? surfaces.secondaryInk
                          : surfaces.mutedInk,
                    ),
                    const SizedBox(width: 10.0),
                    Expanded(
                      child: HigTouchTarget(
                                          semanticsLabel: context.tr(
                                            '编辑 ${payee.payeeName}',
                                            'Edit ${payee.payeeName}',
                                          ),
                        onTap: canWrite
                            ? () => widget.cubit.openEditModal(
                                  snapshot: payee.toSnapshotDto(),
                                )
                            : null,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Wrap(
                            spacing: 6.0,
                            runSpacing: 4.0,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              BalancedCjkLabel(
                                payee.payeeName,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: payee.enable
                                      ? surfaces.primaryInk
                                      : surfaces.mutedInk,
                                ),
                              ),
                              if (!payee.enable)
                                _buildSubtleMicroBadge(
                                  text: context.tr('已停用', 'Disabled'),
                                  card: semantic.neutralGraphite,
                                ),
                              if (!payee.canExpense || !payee.canIncome)
                                _buildSubtleMicroBadge(
                                  text: (!payee.canExpense && !payee.canIncome)
                                      ? context.tr('已禁记账', 'Blocked')
                                      : (payee.canExpense
                                          ? context.tr('仅支出', 'Expense only')
                                          : context.tr('仅收入', 'Income only')),
                                  card: semantic.editingSlate,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6.0),
                    HigIconButton(
                      key: ValueKey<String>('payee_more_${payee.payeeId}'),
                      icon: Icons.more_horiz,
                      semanticsLabel: context.tr('更多操作', 'More actions'),
                      onPressed: () => _openFlatItemActionSheet(
                        context: context,
                        domain: DictionaryDomainKind.payee,
                        bookId: payee.bookId,
                        recordId: payee.payeeId,
                        displayName: payee.payeeName,
                        enabled: payee.enable,
                        snapshot: payee.toSnapshotDto(),
                        canWrite: canWrite,
                        canExpense: payee.canExpense,
                        canIncome: payee.canIncome,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ── View 3.4：账本成员 56~60pt 高密度单行列表 + 「未指定」提示 ──

  Widget _buildMembersFlatSection({
    required BuildContext context,
    required DictionariesState state,
    required bool canWrite,
    required bool compactIndent,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final List<FortuneMemberVo> list = state.visibleMembers;

    return Column(
      key: const ValueKey<String>('dict_member_list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DecoratedBox(
          key: const ValueKey<String>('member_unassigned_contract_banner'),
          decoration: BoxDecoration(
            color: semantic.focusBlue.tintSurface,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: semantic.focusBlue.foreground),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Text(
              context.tr(
                '未指定成员的账单流水，在明细列表、导入记录与统计报表中将统一归入「$kUnassignedMemberLabelZh」。',
                'Entries without an assigned member are grouped under "$kUnassignedMemberLabelEn" across Ledger, imports, and Insights.',
              ),
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: semantic.focusBlue.foreground,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10.0),
        if (list.isEmpty)
          _buildEmptyCard(
            title: context.tr('暂无账本成员', 'No Members'),
            subtitle: context.tr(
              '未绑定成员的账单自动归入「$kUnassignedMemberLabelZh」。',
              'Unassigned bills are automatically grouped under "$kUnassignedMemberLabelEn".',
            ),
            surfaces: surfaces,
          )
        else
          for (final FortuneMemberVo member in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 6.0),
              child: DecoratedBox(
                key: ValueKey<String>('member_card_${member.memberId}'),
                decoration: BoxDecoration(
                  color: surfaces.cardPrimary,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: surfaces.cardDivider),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12.0,
                    vertical: 6.0,
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.person_outline,
                        size: 18.0,
                        color: member.enable
                            ? surfaces.secondaryInk
                            : surfaces.mutedInk,
                      ),
                      const SizedBox(width: 10.0),
                      Expanded(
                        child: HigTouchTarget(
                                              semanticsLabel: context.tr(
                                                '编辑 ${member.memberName}',
                                                'Edit ${member.memberName}',
                                              ),
                          onTap: canWrite
                              ? () => widget.cubit.openEditModal(
                                    snapshot: member.toSnapshotDto(),
                                  )
                              : null,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Wrap(
                              spacing: 6.0,
                              runSpacing: 4.0,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                BalancedCjkLabel(
                                  member.memberName,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: member.enable
                                        ? surfaces.primaryInk
                                        : surfaces.mutedInk,
                                  ),
                                ),
                                if (!member.enable)
                                  _buildSubtleMicroBadge(
                                    text: context.tr('已停用', 'Disabled'),
                                    card: semantic.neutralGraphite,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6.0),
                      HigIconButton(
                        key: ValueKey<String>('member_more_${member.memberId}'),
                        icon: Icons.more_horiz,
                        semanticsLabel: context.tr('更多操作', 'More actions'),
                        onPressed: () => _openFlatItemActionSheet(
                          context: context,
                          domain: DictionaryDomainKind.member,
                          bookId: member.bookId,
                          recordId: member.memberId,
                          displayName: member.memberName,
                          enabled: member.enable,
                          snapshot: member.toSnapshotDto(),
                          canWrite: canWrite,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }

  // ── UI-P6A 规格 6.1：单页分组白卡聚合回收站（取消二级 6 子页签胶囊，空组自动隐藏，100% 保持 G-M2-04 父->子串行恢复） ──

  Widget _buildUnifiedSixRecycleBinsSection({
    required DictionariesState state,
    required bool canWrite,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final bool hasCategories = state.recycledCategoryEntries.isNotEmpty;
    final bool hasTags = state.recycledTagEntries.isNotEmpty;
    final bool hasPayees = state.recycledPayees.isNotEmpty;
    final bool hasMembers = state.recycledMembers.isNotEmpty;

    if (!hasCategories && !hasTags && !hasPayees && !hasMembers) {
      return HigGroupedSectionCard(
        key: const ValueKey<String>('dict_unified_recycle_hub'),
        child: Padding(
          key: const ValueKey<String>('dict_recycle_all_empty_card'),
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 28.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const HigSquircleIconBadge(
                icon: Icons.check_circle_outline_rounded,
                tone: HigBadgeTone.successTeal,
                dimension: 40.0,
                iconSize: 22.0,
                squircleRadius: 12.0,
              ),
              const SizedBox(height: 12.0),
              BalancedCjkLabel(
                context.tr('当前账本回收站为空', 'Trash Is Empty'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15.0,
                  fontWeight: FontWeight.w700,
                  color: surfaces.primaryInk,
                ),
              ),
              const SizedBox(height: 6.0),
              Text(
                context.tr(
                  '移入回收站的分类、标签、交易对象与成员不会影响历史流水，随时可在此恢复。',
                  'Trashed categories, tags, payees, and members do not affect historical bills and can be restored anytime.',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: surfaces.mutedInk),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      key: const ValueKey<String>('dict_unified_recycle_hub'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (hasCategories) ...<Widget>[
          HigGroupedSectionHeader(
            context.tr(
              '已删分类 (${state.recycledCategoryEntries.length})',
              'Trashed Categories (${state.recycledCategoryEntries.length})',
            ),
          ),
          _buildTreeRecycleGroupedCard(
            groupKey: const ValueKey<String>('dict_recycle_group_categories'),
            entries: state.recycledCategoryEntries,
            canWrite: canWrite,
            semantic: semantic,
            surfaces: surfaces,
          ),
          const SizedBox(height: 14.0),
        ],
        if (hasTags) ...<Widget>[
          HigGroupedSectionHeader(
            context.tr(
              '已删标签 (${state.recycledTagEntries.length})',
              'Trashed Tags (${state.recycledTagEntries.length})',
            ),
          ),
          _buildTreeRecycleGroupedCard(
            groupKey: const ValueKey<String>('dict_recycle_group_tags'),
            entries: state.recycledTagEntries,
            canWrite: canWrite,
            semantic: semantic,
            surfaces: surfaces,
          ),
          const SizedBox(height: 14.0),
        ],
        if (hasPayees) ...<Widget>[
          HigGroupedSectionHeader(
            context.tr(
              '已删交易对象 (${state.recycledPayees.length})',
              'Trashed Payees (${state.recycledPayees.length})',
            ),
          ),
          HigGroupedSectionCard(
            key: const ValueKey<String>('dict_recycle_group_payees'),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0; i < state.recycledPayees.length; i++) ...<Widget>[
                  if (i > 0) const HigInsetHairline(indent: 16.0),
                  _buildFlatRecycleRow(
                    domain: DictionaryDomainKind.payee,
                    bookId: state.recycledPayees[i].bookId,
                    recordId: state.recycledPayees[i].payeeId,
                    name: state.recycledPayees[i].payeeName,
                    canWrite: canWrite,
                    surfaces: surfaces,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14.0),
        ],
        if (hasMembers) ...<Widget>[
          HigGroupedSectionHeader(
            context.tr(
              '已删成员 (${state.recycledMembers.length})',
              'Trashed Members (${state.recycledMembers.length})',
            ),
          ),
          HigGroupedSectionCard(
            key: const ValueKey<String>('dict_recycle_group_members'),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0; i < state.recycledMembers.length; i++) ...<Widget>[
                  if (i > 0) const HigInsetHairline(indent: 16.0),
                  _buildFlatRecycleRow(
                    domain: DictionaryDomainKind.member,
                    bookId: state.recycledMembers[i].bookId,
                    recordId: state.recycledMembers[i].memberId,
                    name: state.recycledMembers[i].memberName,
                    canWrite: canWrite,
                    surfaces: surfaces,
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTreeRecycleGroupedCard({
    required Key groupKey,
    required List<RecycledTreeEntryVo> entries,
    required bool canWrite,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return HigGroupedSectionCard(
      key: groupKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < entries.length; i++) ...<Widget>[
            if (i > 0) const HigInsetHairline(indent: 16.0),
            Builder(
              builder: (BuildContext context) {
                final RecycledTreeEntryVo entry = entries[i];
                return Padding(
                  key: ValueKey<String>(
                    'recycled_tree_card_${entry.domain.name}_${entry.recordId}',
                  ),
                  padding: const EdgeInsets.all(14.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 6.0,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            entry.name,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: surfaces.primaryInk,
                            ),
                          ),
                          if (entry.serialRestoreTotalCount > 1)
                            _buildSubtleMicroBadge(
                              text: context.tr(
                                '含上级共恢复 ${entry.serialRestoreTotalCount} 级',
                                'Restores ${entry.serialRestoreTotalCount} levels incl. parents',
                              ),
                              card: semantic.focusBlue,
                            ),
                        ],
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        context.trMsg(entry.breadcrumbPath),
                        style: TextStyle(
                          fontSize: 12.0,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                      const SizedBox(height: 10.0),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 8.0,
                        children: <Widget>[
                          HigButton(
                            key: ValueKey<String>(
                              'recycle_serial_restore_${entry.domain.name}_${entry.recordId}',
                            ),
                            label: entry.serialRestoreTotalCount > 1
                                ? context.tr(
                                    '连同上级一起恢复 (${entry.serialRestoreTotalCount})',
                                    'Restore Chain (${entry.serialRestoreTotalCount})',
                                  )
                                : context.tr('恢复', 'Restore'),
                            onPressed: canWrite
                                ? () => widget.cubit
                                    .restoreRecycledTreeEntrySerial(entry)
                                : null,
                          ),
                          HigButton(
                            key: ValueKey<String>(
                              'recycle_hard_delete_${entry.domain.name}_${entry.recordId}',
                            ),
                            label: context.tr('彻底删除', 'Delete Permanently'),
                            variant: HigButtonVariant.danger,
                            onPressed: canWrite
                                ? () => widget.cubit.openHardDeleteModal(
                                      domain: entry.domain,
                                      bookId: entry.bookId,
                                      recordId: entry.recordId,
                                      recordName: entry.name,
                                      breadcrumbPath: entry.breadcrumbPath,
                                      recycledDescendantCount:
                                          entry.recycledDescendantIds.length,
                                    )
                                : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFlatRecycleRow({
    required DictionaryDomainKind domain,
    required int bookId,
    required int recordId,
    required String name,
    required bool canWrite,
    required FortuneSurfacePalette surfaces,
  }) {
    return Padding(
      key: ValueKey<String>('recycled_flat_card_${domain.name}_$recordId'),
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
      child: Wrap(
        spacing: 10.0,
        runSpacing: 8.0,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Text(
            name,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: surfaces.primaryInk,
            ),
          ),
          Wrap(
            spacing: 8.0,
            runSpacing: 8.0,
            children: <Widget>[
              HigButton(
                key: ValueKey<String>(
                  'recycle_flat_restore_${domain.name}_$recordId',
                ),
                label: context.tr('恢复', 'Restore'),
                variant: HigButtonVariant.secondary,
                onPressed: canWrite
                    ? () => widget.cubit.restoreFlatRecycledItem(
                          domain: domain,
                          bookId: bookId,
                          recordId: recordId,
                          displayName: name,
                        )
                    : null,
              ),
              HigButton(
                key: ValueKey<String>(
                  'recycle_hard_delete_${domain.name}_$recordId',
                ),
                label: context.tr('彻底删除', 'Delete Permanently'),
                variant: HigButtonVariant.danger,
                onPressed: canWrite
                    ? () => widget.cubit.openHardDeleteModal(
                          domain: domain,
                          bookId: bookId,
                          recordId: recordId,
                          recordName: name,
                        )
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCard({
    required String title,
    required String subtitle,
    required FortuneSurfacePalette surfaces,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            BalancedCjkLabel(
              title,
              style: TextStyle(
                fontSize: 15.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              subtitle,
              style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubtleMicroBadge({
    required String text,
    required SemanticColorCard card,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: card.tintSurface,
        borderRadius: BorderRadius.circular(6.0),
        border: Border.all(color: card.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 1.5),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: card.foreground,
          ),
        ),
      ),
    );
  }
}

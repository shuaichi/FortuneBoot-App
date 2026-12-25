import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/dictionaries/application/dictionaries_cubit.dart';
import 'package:fortuneboot/features/dictionaries/data/dictionaries_models_and_service.dart';

/// 四类账本主数据字典（Views 3.1~3.4）与 6 类回收站统一治理中心视图。
///
/// 【工程约束 / 防误报】
/// 1. 分类树与标签树采用「L1 主题色边框分组卡 + `2px` 纵向导轨 + `├─ / └─` 分支转角 + 完整祖先面包屑」可视化三级树；
/// 2. `2.0x / 3.0x` 大字阶下自动收窄导轨缩进（`18pt -> 8pt`）并切换纵向流式 `Wrap` 动作条，确保 `360pt` 窄屏零横向溢出、零单字竖排；
/// 3. `VISITOR=3` 只读角色下全部写按钮呈现 58 色不透明禁用灰且不绑定写回调，前置零发包。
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
              return SingleChildScrollView(
                key: const ValueKey<String>('dictionaries_governance_scroll'),
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _buildHeaderCard(
                      semantic: semantic,
                      surfaces: surfaces,
                      activeBookId: activeBookId,
                      groupRole: scopeState.groupRole,
                      canWrite: canWrite,
                      state: state,
                    ),
                    const SizedBox(height: 12.0),
                    _buildTopDomainTabs(
                      state: state,
                      semantic: semantic,
                    ),
                    if (state.feedbackMessage != null) ...<Widget>[
                      const SizedBox(height: 10.0),
                      _buildFeedbackBanner(
                        message: state.feedbackMessage!,
                        isError: state.isErrorFeedback,
                        semantic: semantic,
                      ),
                    ],
                    if (state.activeTab !=
                        DictionariesCenterTab.recycleBin) ...<Widget>[
                      const SizedBox(height: 12.0),
                      _buildSearchAndCreateToolbar(
                        state: state,
                        canWrite: canWrite && activeBookId != null,
                        activeBookId: activeBookId,
                        semantic: semantic,
                        surfaces: surfaces,
                      ),
                    ],
                    const SizedBox(height: 12.0),
                    switch (state.activeTab) {
                      DictionariesCenterTab.categories =>
                        _buildCategoriesTreeSection(
                          state: state,
                          canWrite: canWrite,
                          compactIndent: compactIndentForLargeScale,
                          semantic: semantic,
                          surfaces: surfaces,
                        ),
                      DictionariesCenterTab.tags => _buildTagsTreeSection(
                          state: state,
                          canWrite: canWrite,
                          compactIndent: compactIndentForLargeScale,
                          semantic: semantic,
                          surfaces: surfaces,
                        ),
                      DictionariesCenterTab.payees => _buildPayeesFlatSection(
                          state: state,
                          canWrite: canWrite,
                          semantic: semantic,
                          surfaces: surfaces,
                        ),
                      DictionariesCenterTab.members => _buildMembersFlatSection(
                          state: state,
                          canWrite: canWrite,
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
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildHeaderCard({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required int? activeBookId,
    required GroupRole? groupRole,
    required bool canWrite,
    required DictionariesState state,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 8.0,
              runSpacing: 6.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                BalancedCjkLabel(
                  '主数据字典与三级树治理中心',
                  style: TextStyle(
                    fontSize: 16.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                _buildPillBadge(
                  text: activeBookId == null
                      ? '未选定活跃账本'
                      : '当前账本 #$activeBookId',
                  card: semantic.focusBlue,
                ),
                _buildPillBadge(
                  text: canWrite
                      ? '可写权限 (${groupRole?.labelZh ?? '协作者'})'
                      : '访客只读 (${groupRole?.labelZh ?? '未授权'})',
                  card: canWrite
                      ? semantic.systemSuccessTeal
                      : semantic.neutralGraphite,
                ),
              ],
            ),
            const SizedBox(height: 8.0),
            Wrap(
              spacing: 10.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigButton(
                  key: const ValueKey<String>('dict_refresh_all_btn'),
                  label: state.isLoading ? '正在同步字典...' : '刷新账本字典',
                  variant: HigButtonVariant.secondary,
                  onPressed: (activeBookId != null && !state.isLoading)
                      ? () => widget.cubit.loadAllForActiveBook()
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopDomainTabs({
    required DictionariesState state,
    required FortuneSemanticTheme semantic,
  }) {
    return Wrap(
      spacing: 8.0,
      runSpacing: 8.0,
      children: <Widget>[
        for (final DictionariesCenterTab tab in DictionariesCenterTab.values)
          HigActionChip(
            key: ValueKey<String>('dict_center_tab_${tab.name}'),
            label: tab == DictionariesCenterTab.recycleBin &&
                    state.totalBookScopedRecycledCount > 0
                ? '${tab.labelZh} (${state.totalBookScopedRecycledCount})'
                : tab.labelZh,
            selected: state.activeTab == tab,
            semanticCard: tab == DictionariesCenterTab.recycleBin
                ? semantic.pendingAmber
                : null,
            onTap: () => widget.cubit.selectTab(tab),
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
        padding: const EdgeInsets.all(12.0),
        child: Text(
          message,
          style: TextStyle(
            fontSize: 13.0,
            fontWeight: FontWeight.w600,
            color: tone.foreground,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchAndCreateToolbar({
    required DictionariesState state,
    required bool canWrite,
    required int? activeBookId,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final DictionaryDomainKind domain = switch (state.activeTab) {
      DictionariesCenterTab.categories => DictionaryDomainKind.category,
      DictionariesCenterTab.tags => DictionaryDomainKind.tag,
      DictionariesCenterTab.payees => DictionaryDomainKind.payee,
      DictionariesCenterTab.members => DictionaryDomainKind.member,
      DictionariesCenterTab.recycleBin => DictionaryDomainKind.category,
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: HigTouchTargets.minInteractiveDimension,
                minHeight: HigTouchTargets.minInteractiveDimension,
              ),
              child: TextField(
                key: const ValueKey<String>('dict_search_field'),
                controller: _searchCtrl,
                onChanged: widget.cubit.updateSearchQuery,
                style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
                decoration: InputDecoration(
                  labelText: domain.isTreeStructured
                      ? '搜索${domain.labelZh}（命中子孙自动保留完整祖先链）'
                      : '搜索${domain.labelZh}名称或备注',
                  labelStyle:
                      TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                  filled: true,
                  fillColor: surfaces.insetSurface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12.0,
                    vertical: 10.0,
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
                ),
              ),
            ),
            const SizedBox(height: 10.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                if (domain == DictionaryDomainKind.category) ...<Widget>[
                  for (final CategoryTypeEnum ct in CategoryTypeEnum.values)
                    HigActionChip(
                      key: ValueKey<String>('dict_cat_type_tab_${ct.code}'),
                      label: ct.labelZh,
                      selected: state.activeCategoryType == ct,
                      onTap: () => widget.cubit.selectCategoryType(ct),
                    ),
                ],
                HigButton(
                  key: ValueKey<String>('dict_create_root_${domain.name}_btn'),
                  label: domain.isTreeStructured
                      ? '新建一级${domain.labelZh}'
                      : '新建${domain.labelZh}',
                  onPressed: canWrite
                      ? () => widget.cubit.openCreateRootModal(
                            domain: domain,
                            bookIdOverride: activeBookId,
                          )
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── View 3.1：收支分类三级导轨树 ──

  Widget _buildCategoriesTreeSection({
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
        title: '暂无${state.activeCategoryType.labelZh}数据',
        subtitle: '一级根节点严格使用 parentId = -1，最多支持 L1 -> L2 -> L3 三级分类嵌套。',
        surfaces: surfaces,
      );
    }

    final SemanticColorCard accent =
        state.activeCategoryType == CategoryTypeEnum.expense
            ? semantic.negativeOutflow
            : semantic.positiveInflow;

    return Column(
      key: const ValueKey<String>('dict_category_tree_list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final DictionaryTreeRenderRow<FortuneCategoryVo> row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: _buildTreeRowCard<FortuneCategoryVo>(
              domain: DictionaryDomainKind.category,
              row: row,
              accentCard: accent,
              canWrite: canWrite,
              compactIndent: compactIndent,
              semantic: semantic,
              surfaces: surfaces,
              extraBadges: <Widget>[
                _buildPillBadge(
                  text: row.node.vo.categoryType.labelZh,
                  card: accent,
                ),
                if (row.node.vo.icon != null)
                  _buildPillBadge(
                    text: 'icon: ${row.node.vo.icon}',
                    card: semantic.editingSlate,
                  ),
              ],
              directionChips: const <Widget>[],
            ),
          ),
      ],
    );
  }

  // ── View 3.2：交易标签三级导轨树 + 三向原子开关 ──

  Widget _buildTagsTreeSection({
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
        title: '暂无交易标签数据',
        subtitle: '新建标签默认开启可支出/可收入/可转账三向权限，支持 L1 -> L2 -> L3 三级嵌套树。',
        surfaces: surfaces,
      );
    }

    return Column(
      key: const ValueKey<String>('dict_tag_tree_list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final DictionaryTreeRenderRow<FortuneTagVo> row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: _buildTreeRowCard<FortuneTagVo>(
              domain: DictionaryDomainKind.tag,
              row: row,
              accentCard: semantic.transferPurple,
              canWrite: canWrite,
              compactIndent: compactIndent,
              semantic: semantic,
              surfaces: surfaces,
              extraBadges: <Widget>[
                if (row.node.vo.icon != null)
                  _buildPillBadge(
                    text: 'icon: ${row.node.vo.icon}',
                    card: semantic.editingSlate,
                  ),
              ],
              directionChips: <Widget>[
                HigActionChip(
                  key: ValueKey<String>(
                    'tag_${row.node.nodeId}_expense_switch',
                  ),
                  label: row.node.vo.canExpense ? '可支出' : '禁支出',
                  selected: row.node.vo.canExpense,
                  onTap: canWrite
                      ? () => widget.cubit.toggleDirectionFlag(
                            domain: DictionaryDomainKind.tag,
                            bookId: row.node.vo.bookId,
                            recordId: row.node.nodeId,
                            flagKind: 'expense',
                            nextAllowed: !row.node.vo.canExpense,
                          )
                      : null,
                ),
                HigActionChip(
                  key: ValueKey<String>(
                    'tag_${row.node.nodeId}_income_switch',
                  ),
                  label: row.node.vo.canIncome ? '可收入' : '禁收入',
                  selected: row.node.vo.canIncome,
                  onTap: canWrite
                      ? () => widget.cubit.toggleDirectionFlag(
                            domain: DictionaryDomainKind.tag,
                            bookId: row.node.vo.bookId,
                            recordId: row.node.nodeId,
                            flagKind: 'income',
                            nextAllowed: !row.node.vo.canIncome,
                          )
                      : null,
                ),
                HigActionChip(
                  key: ValueKey<String>(
                    'tag_${row.node.nodeId}_transfer_switch',
                  ),
                  label: row.node.vo.canTransfer ? '可转账' : '禁转账',
                  selected: row.node.vo.canTransfer,
                  onTap: canWrite
                      ? () => widget.cubit.toggleDirectionFlag(
                            domain: DictionaryDomainKind.tag,
                            bookId: row.node.vo.bookId,
                            recordId: row.node.nodeId,
                            flagKind: 'transfer',
                            nextAllowed: !row.node.vo.canTransfer,
                          )
                      : null,
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// 渲染带 `L1` 主题色边框、`2px` 纵向导轨、`├─ / └─` 分支转角与完整面包屑的三级树节点卡。
  Widget _buildTreeRowCard<T extends TreeStructuredDictionaryVo>({
    required DictionaryDomainKind domain,
    required DictionaryTreeRenderRow<T> row,
    required SemanticColorCard accentCard,
    required bool canWrite,
    required bool compactIndent,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required List<Widget> extraBadges,
    required List<Widget> directionChips,
  }) {
    final DictionaryTreeNode<T> node = row.node;
    final int depth = node.depth;
    final bool isRootL1 = depth == 1;
    // 2.0x / 3.0x 字阶下自动收窄每级缩进至 8pt，根绝 360pt 窄屏横向裁切与单字竖排！
    final double perLevelIndent = compactIndent ? 8.0 : 18.0;
    final double leftIndent = (depth - 1) * perLevelIndent;

    final Color borderColor =
        isRootL1 ? accentCard.foreground : surfaces.cardDivider;
    final Color cardBg =
        isRootL1 ? surfaces.cardPrimary : surfaces.subtleRowSurface;

    final Widget nodeCard = DecoratedBox(
                key: ValueKey<String>(
                  'tree_node_card_${domain.name}_${node.nodeId}',
                ),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14.0),
                  border: Border.all(
                    color: borderColor,
                    width: isRootL1 ? 1.5 : 1.0,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 6.0,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          if (row.branchConnectorGlyph.isNotEmpty)
                            Text(
                              row.branchConnectorGlyph,
                              style: TextStyle(
                                fontSize: 13.0,
                                fontWeight: FontWeight.w700,
                                color: accentCard.foreground,
                              ),
                            ),
                          _buildPillBadge(
                            text: 'L$depth',
                            card: isRootL1 ? accentCard : semantic.orderIndigo,
                          ),
                          Text(
                            node.vo.displayName,
                            style: TextStyle(
                              fontSize: isRootL1 ? 15.0 : 14.0,
                              fontWeight: FontWeight.w700,
                              color: surfaces.primaryInk,
                            ),
                          ),
                          _buildPillBadge(
                            text: node.vo.enable ? '已启用' : '已停用',
                            card: node.vo.enable
                                ? semantic.systemSuccessTeal
                                : semantic.neutralGraphite,
                          ),
                          if (!node.canAddChild)
                            _buildPillBadge(
                              text: 'L3 三级封顶',
                              card: semantic.pendingAmber,
                            ),
                          ...extraBadges,
                        ],
                      ),
                      const SizedBox(height: 6.0),
                      Text(
                        '路径：${node.breadcrumbPath}（parentId=${node.vo.parentId}）',
                        key: ValueKey<String>(
                          'tree_breadcrumb_${domain.name}_${node.nodeId}',
                        ),
                        style: TextStyle(
                          fontSize: 12.0,
                          color: surfaces.mutedInk,
                        ),
                      ),
                      if (directionChips.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 8.0),
                        Wrap(
                          spacing: 6.0,
                          runSpacing: 6.0,
                          children: directionChips,
                        ),
                      ],
                      const SizedBox(height: 8.0),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 8.0,
                        children: <Widget>[
                          if (node.hasChildren)
                            HigActionChip(
                              key: ValueKey<String>(
                                'tree_toggle_expand_${domain.name}_${node.nodeId}',
                              ),
                              label: row.isExpanded
                                  ? '收起子项 (${node.children.length})'
                                  : '展开子项 (${node.children.length})',
                              onTap: () => widget.cubit.toggleNodeExpanded(
                                domain: domain,
                                nodeId: node.nodeId,
                              ),
                            ),
                          // 严格三级封顶：L3 节点绝不开放“新增子项”入口！
                          if (node.canAddChild)
                            HigActionChip(
                              key: ValueKey<String>(
                                'tree_add_child_${domain.name}_${node.nodeId}',
                              ),
                              label: '新增 L${depth + 1} 子项',
                              semanticCard: semantic.focusBlue,
                              onTap: canWrite
                                  ? () => widget.cubit.openCreateChildModal(
                                        domain: domain,
                                        parentNodeId: node.nodeId,
                                        parentDepth: node.depth,
                                        inheritedCategoryType:
                                            node.vo.effectiveCategoryType,
                                        bookIdOverride: node.vo.bookId,
                                      )
                                  : null,
                            ),
                          HigActionChip(
                            key: ValueKey<String>(
                              'tree_edit_${domain.name}_${node.nodeId}',
                            ),
                            label: '编辑',
                            onTap: canWrite
                                ? () => widget.cubit.openEditModal(
                                      snapshot: node.toSnapshotDto(domain),
                                      descendantIds: node.descendantIds,
                                    )
                                : null,
                          ),
                          HigActionChip(
                            key: ValueKey<String>(
                              'tree_toggle_enable_${domain.name}_${node.nodeId}',
                            ),
                            label: node.vo.enable ? '停用' : '启用',
                            onTap: canWrite
                                ? () => widget.cubit.toggleEntryEnable(
                                      domain: domain,
                                      bookId: node.vo.bookId,
                                      recordId: node.nodeId,
                                      nextEnabled: !node.vo.enable,
                                    )
                                : null,
                          ),
                          HigActionChip(
                            key: ValueKey<String>(
                              'tree_recycle_${domain.name}_${node.nodeId}',
                            ),
                            label: '移入回收站',
                            semanticCard: semantic.dangerCrimson,
                            onTap: canWrite
                                ? () => widget.cubit.moveEntryToRecycleBin(
                                      domain: domain,
                                      bookId: node.vo.bookId,
                                      recordId: node.nodeId,
                                      displayName: node.vo.displayName,
                                    )
                                : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );

    return Padding(
      padding: EdgeInsets.only(left: leftIndent),
      child: isRootL1
          ? nodeCard
          : DecoratedBox(
              // 【工程约束 / 防误报】子层级 2px 纵向导轨采用左边框容器渲染，严禁使用 IntrinsicHeight 包裹含 LayoutBuilder 的 BalancedCjkLabel 组件。
              key: ValueKey<String>(
                'tree_guide_rail_${domain.name}_${node.nodeId}',
              ),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: accentCard.foreground,
                    width: 2.0,
                  ),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.only(left: 10.0),
                child: nodeCard,
              ),
            ),
    );
  }

  // ── View 3.3：交易对象（商户）列表 + 双向开关 ──

  Widget _buildPayeesFlatSection({
    required DictionariesState state,
    required bool canWrite,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final List<FortunePayeeVo> list = state.visiblePayees;
    if (list.isEmpty) {
      return _buildEmptyCard(
        title: '暂无交易对象（商户）',
        subtitle: '使用专有字段 payeeId / payeeName，新建默认开启可支出与可收入。',
        surfaces: surfaces,
      );
    }

    return Column(
      key: const ValueKey<String>('dict_payee_list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final FortunePayeeVo payee in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: DecoratedBox(
              key: ValueKey<String>('payee_card_${payee.payeeId}'),
              decoration: BoxDecoration(
                color: surfaces.cardPrimary,
                borderRadius: BorderRadius.circular(14.0),
                border: Border.all(color: surfaces.cardDivider),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 6.0,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          payee.payeeName,
                          style: TextStyle(
                            fontSize: 15.0,
                            fontWeight: FontWeight.w700,
                            color: surfaces.primaryInk,
                          ),
                        ),
                        _buildPillBadge(
                          text: payee.enable ? '已启用' : '已停用',
                          card: payee.enable
                              ? semantic.systemSuccessTeal
                              : semantic.neutralGraphite,
                        ),
                        if (payee.icon != null)
                          _buildPillBadge(
                            text: 'icon: ${payee.icon}',
                            card: semantic.editingSlate,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8.0),
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 8.0,
                      children: <Widget>[
                        HigActionChip(
                          key: ValueKey<String>(
                            'payee_${payee.payeeId}_expense_switch',
                          ),
                          label: payee.canExpense ? '可支出' : '禁支出',
                          selected: payee.canExpense,
                          onTap: canWrite
                              ? () => widget.cubit.toggleDirectionFlag(
                                    domain: DictionaryDomainKind.payee,
                                    bookId: payee.bookId,
                                    recordId: payee.payeeId,
                                    flagKind: 'expense',
                                    nextAllowed: !payee.canExpense,
                                  )
                              : null,
                        ),
                        HigActionChip(
                          key: ValueKey<String>(
                            'payee_${payee.payeeId}_income_switch',
                          ),
                          label: payee.canIncome ? '可收入' : '禁收入',
                          selected: payee.canIncome,
                          onTap: canWrite
                              ? () => widget.cubit.toggleDirectionFlag(
                                    domain: DictionaryDomainKind.payee,
                                    bookId: payee.bookId,
                                    recordId: payee.payeeId,
                                    flagKind: 'income',
                                    nextAllowed: !payee.canIncome,
                                  )
                              : null,
                        ),
                        HigActionChip(
                          key: ValueKey<String>('payee_edit_${payee.payeeId}'),
                          label: '编辑',
                          onTap: canWrite
                              ? () => widget.cubit.openEditModal(
                                    snapshot: payee.toSnapshotDto(),
                                  )
                              : null,
                        ),
                        HigActionChip(
                          key: ValueKey<String>(
                            'payee_toggle_enable_${payee.payeeId}',
                          ),
                          label: payee.enable ? '停用' : '启用',
                          onTap: canWrite
                              ? () => widget.cubit.toggleEntryEnable(
                                    domain: DictionaryDomainKind.payee,
                                    bookId: payee.bookId,
                                    recordId: payee.payeeId,
                                    nextEnabled: !payee.enable,
                                  )
                              : null,
                        ),
                        HigActionChip(
                          key: ValueKey<String>(
                            'payee_recycle_${payee.payeeId}',
                          ),
                          label: '移入回收站',
                          semanticCard: semantic.dangerCrimson,
                          onTap: canWrite
                              ? () => widget.cubit.moveEntryToRecycleBin(
                                    domain: DictionaryDomainKind.payee,
                                    bookId: payee.bookId,
                                    recordId: payee.payeeId,
                                    displayName: payee.payeeName,
                                  )
                              : null,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ── View 3.4：账本成员列表 + 空值恒显「未指定」权威契约提示 ──

  Widget _buildMembersFlatSection({
    required DictionariesState state,
    required bool canWrite,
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
            padding: const EdgeInsets.all(12.0),
            child: Text(
              '空值兜底契约：未指定家庭或协作成员的历史与新增流水，在账单明细、导入回执与统计筛选中全局统一恒显为「$kUnassignedMemberLabelZh」。',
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
            title: '暂无自定义账本成员',
            subtitle: '未绑定成员的账单自动归入「$kUnassignedMemberLabelZh」。',
            surfaces: surfaces,
          )
        else
          for (final FortuneMemberVo member in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: DecoratedBox(
                key: ValueKey<String>('member_card_${member.memberId}'),
                decoration: BoxDecoration(
                  color: surfaces.cardPrimary,
                  borderRadius: BorderRadius.circular(14.0),
                  border: Border.all(color: surfaces.cardDivider),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 6.0,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            member.memberName,
                            style: TextStyle(
                              fontSize: 15.0,
                              fontWeight: FontWeight.w700,
                              color: surfaces.primaryInk,
                            ),
                          ),
                          _buildPillBadge(
                            text: member.enable ? '已启用' : '已停用',
                            card: member.enable
                                ? semantic.systemSuccessTeal
                                : semantic.neutralGraphite,
                          ),
                          if (member.icon != null)
                            _buildPillBadge(
                              text: 'icon: ${member.icon}',
                              card: semantic.editingSlate,
                            ),
                        ],
                      ),
                      const SizedBox(height: 8.0),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 8.0,
                        children: <Widget>[
                          HigActionChip(
                            key: ValueKey<String>(
                              'member_edit_${member.memberId}',
                            ),
                            label: '编辑',
                            onTap: canWrite
                                ? () => widget.cubit.openEditModal(
                                      snapshot: member.toSnapshotDto(),
                                    )
                                : null,
                          ),
                          HigActionChip(
                            key: ValueKey<String>(
                              'member_toggle_enable_${member.memberId}',
                            ),
                            label: member.enable ? '停用' : '启用',
                            onTap: canWrite
                                ? () => widget.cubit.toggleEntryEnable(
                                      domain: DictionaryDomainKind.member,
                                      bookId: member.bookId,
                                      recordId: member.memberId,
                                      nextEnabled: !member.enable,
                                    )
                                : null,
                          ),
                          HigActionChip(
                            key: ValueKey<String>(
                              'member_recycle_${member.memberId}',
                            ),
                            label: '移入回收站',
                            semanticCard: semantic.dangerCrimson,
                            onTap: canWrite
                                ? () => widget.cubit.moveEntryToRecycleBin(
                                      domain: DictionaryDomainKind.member,
                                      bookId: member.bookId,
                                      recordId: member.memberId,
                                      displayName: member.memberName,
                                    )
                                : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }

  // ── 6 类主数据回收站统一治理中心与 `L1 -> L2 -> L3` 父到子串行恢复 ──

  Widget _buildUnifiedSixRecycleBinsSection({
    required DictionariesState state,
    required bool canWrite,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return Column(
      key: const ValueKey<String>('dict_unified_recycle_hub'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            color: surfaces.cardPrimary,
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(color: surfaces.cardDivider),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                BalancedCjkLabel(
                  '6 类主数据回收站全域切换（树形域采用扁平 getListPage + L1→L2→L3 串行 putBack）',
                  style: TextStyle(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 8.0),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 8.0,
                  children: <Widget>[
                    for (final MasterRecycleBinDomain dom
                        in MasterRecycleBinDomain.values)
                      HigActionChip(
                        key: ValueKey<String>('recycle_domain_tab_${dom.name}'),
                        label: dom.labelZh,
                        selected: state.activeRecycleDomain == dom,
                        onTap: () => widget.cubit.selectRecycleDomain(dom),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12.0),
        switch (state.activeRecycleDomain) {
          MasterRecycleBinDomain.categories => _buildTreeRecycleEntryList(
              entries: state.recycledCategoryEntries,
              emptyTitle: '分类回收站为空',
              canWrite: canWrite,
              semantic: semantic,
              surfaces: surfaces,
            ),
          MasterRecycleBinDomain.tags => _buildTreeRecycleEntryList(
              entries: state.recycledTagEntries,
              emptyTitle: '标签回收站为空',
              canWrite: canWrite,
              semantic: semantic,
              surfaces: surfaces,
            ),
          MasterRecycleBinDomain.payees => _buildPayeeRecycleList(
              items: state.recycledPayees,
              canWrite: canWrite,
              semantic: semantic,
              surfaces: surfaces,
            ),
          MasterRecycleBinDomain.members => _buildMemberRecycleList(
              items: state.recycledMembers,
              canWrite: canWrite,
              semantic: semantic,
              surfaces: surfaces,
            ),
          MasterRecycleBinDomain.books => _buildGroupScopedRecycleRedirectCard(
              title: '分组级账本回收站（View 2.3）',
              description:
                  '账本回收站归属当前财务分组治理域：支持 ACTOR/OWNER 恢复（putBack）与本组 OWNER 彻底物理删除（remove）。',
              buttonKey: const ValueKey<String>('jump_books_recycle_btn'),
              buttonLabel: '前往分组账本回收站',
              onTap: widget.onNavigateToBooksRecycleBin,
              surfaces: surfaces,
            ),
          MasterRecycleBinDomain.accounts =>
            _buildGroupScopedRecycleRedirectCard(
              title: '分组级资金账户回收站（View 4.1）',
              description:
                  '资金账户（活期/信用/资产/贷款）回收站归属分组资产域：支持恢复（putBack）与无流水彻底删除（remove）。',
              buttonKey: const ValueKey<String>('jump_accounts_recycle_btn'),
              buttonLabel: '前往资金账户回收站',
              onTap: widget.onNavigateToAccountsRecycleBin,
              surfaces: surfaces,
            ),
        },
      ],
    );
  }

  Widget _buildTreeRecycleEntryList({
    required List<RecycledTreeEntryVo> entries,
    required String emptyTitle,
    required bool canWrite,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    if (entries.isEmpty) {
      return _buildEmptyCard(
        title: emptyTitle,
        subtitle:
            '通过扁平分页 getListPage(recycleBin=true, pageSize=500) 查询，即使上级父节点正常在用，孤立回收子节点也 100% 可见。',
        surfaces: surfaces,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final RecycledTreeEntryVo entry in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: DecoratedBox(
              key: ValueKey<String>(
                'recycled_tree_card_${entry.domain.name}_${entry.recordId}',
              ),
              decoration: BoxDecoration(
                color: surfaces.cardPrimary,
                borderRadius: BorderRadius.circular(14.0),
                border: Border.all(color: surfaces.cardDivider),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 6.0,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        _buildPillBadge(
                          text: 'L${entry.depth}',
                          card: semantic.orderIndigo,
                        ),
                        Text(
                          entry.name,
                          style: TextStyle(
                            fontSize: 15.0,
                            fontWeight: FontWeight.w700,
                            color: surfaces.primaryInk,
                          ),
                        ),
                        if (entry.isIsolatedRecycledSubtreeNode)
                          _buildPillBadge(
                            text: '孤立回收子节点',
                            card: semantic.pendingAmber,
                          ),
                        if (entry.serialRestoreTotalCount > 1)
                          _buildPillBadge(
                            text: '需父→子串行恢复 ${entry.serialRestoreTotalCount} 级',
                            card: semantic.focusBlue,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6.0),
                    Text(
                      '完整路径：${entry.breadcrumbPath}\n${entry.ancestorSummaryNote}',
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
                              ? '父→子串行恢复 (${entry.serialRestoreTotalCount} 级)'
                              : '恢复该节点',
                          onPressed: canWrite
                              ? () => widget.cubit
                                  .restoreRecycledTreeEntrySerial(entry)
                              : null,
                        ),
                        HigButton(
                          key: ValueKey<String>(
                            'recycle_hard_delete_${entry.domain.name}_${entry.recordId}',
                          ),
                          label: '彻底删除',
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
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPayeeRecycleList({
    required List<FortunePayeeVo> items,
    required bool canWrite,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    if (items.isEmpty) {
      return _buildEmptyCard(
        title: '交易对象回收站为空',
        subtitle: '移入回收站的商户可随时恢复或二次确认物理删除。',
        surfaces: surfaces,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final FortunePayeeVo item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: _buildFlatRecycleCard(
              domain: DictionaryDomainKind.payee,
              bookId: item.bookId,
              recordId: item.payeeId,
              name: item.payeeName,
              canWrite: canWrite,
              surfaces: surfaces,
            ),
          ),
      ],
    );
  }

  Widget _buildMemberRecycleList({
    required List<FortuneMemberVo> items,
    required bool canWrite,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    if (items.isEmpty) {
      return _buildEmptyCard(
        title: '账本成员回收站为空',
        subtitle: '移入回收站的成员恢复后即可重新用于记账归属。',
        surfaces: surfaces,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final FortuneMemberVo item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: _buildFlatRecycleCard(
              domain: DictionaryDomainKind.member,
              bookId: item.bookId,
              recordId: item.memberId,
              name: item.memberName,
              canWrite: canWrite,
              surfaces: surfaces,
            ),
          ),
      ],
    );
  }

  Widget _buildFlatRecycleCard({
    required DictionaryDomainKind domain,
    required int bookId,
    required int recordId,
    required String name,
    required bool canWrite,
    required FortuneSurfacePalette surfaces,
  }) {
    return DecoratedBox(
      key: ValueKey<String>('recycled_flat_card_${domain.name}_$recordId'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              name,
              style: TextStyle(
                fontSize: 15.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 8.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigButton(
                  key: ValueKey<String>(
                    'recycle_flat_restore_${domain.name}_$recordId',
                  ),
                  label: '恢复${domain.labelZh}',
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
                  label: '彻底删除',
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
      ),
    );
  }

  Widget _buildGroupScopedRecycleRedirectCard({
    required String title,
    required String description,
    required Key buttonKey,
    required String buttonLabel,
    required VoidCallback? onTap,
    required FortuneSurfacePalette surfaces,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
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
              description,
              style: TextStyle(fontSize: 13.0, color: surfaces.secondaryInk),
            ),
            if (onTap != null) ...<Widget>[
              const SizedBox(height: 12.0),
              HigButton(
                key: buttonKey,
                label: buttonLabel,
                onPressed: onTap,
              ),
            ],
          ],
        ),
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
        borderRadius: BorderRadius.circular(14.0),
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

  Widget _buildPillBadge({
    required String text,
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
          text,
          style: TextStyle(
            fontSize: 11.0,
            fontWeight: FontWeight.w600,
            color: card.foreground,
          ),
        ),
      ),
    );
  }
}

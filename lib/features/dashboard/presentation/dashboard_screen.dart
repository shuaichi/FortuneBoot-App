import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/dashboard/application/dashboard_cubit.dart';
import 'package:fortuneboot/features/dashboard/data/dashboard_models_and_service.dart';

/// `L2` 高频核心总览工作台（三接口并行互斥去重聚合 + `monthStartDay` 自定义账期 + 7 卡拖拽与按钮双通道布局自定义）。
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.cubit,
    super.key,
    this.topHeaderSlot,
    this.onNavigateToBillsTab,
    this.onOpenQuickAddSheet,
  });

  final DashboardCubit cubit;
  final Widget? topHeaderSlot;
  final VoidCallback? onNavigateToBillsTab;
  final VoidCallback? onOpenQuickAddSheet;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final TextEditingController _quickThresholdController;

  @override
  void initState() {
    super.initState();
    _quickThresholdController = TextEditingController(text: '500.00');
  }

  @override
  void dispose() {
    _quickThresholdController.dispose();
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    const HigTextStyles textStyles = HigTextStyles();
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    return BlocProvider<DashboardCubit>.value(
      value: widget.cubit,
      child: BlocBuilder<DashboardCubit, DashboardState>(
        builder: (BuildContext context, DashboardState state) {
          final String prefix = _currencyPrefixFor(state.baseCurrency);

          return SingleChildScrollView(
            key: const ValueKey<String>('main_dashboard_stage_scroll'),
            padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 108.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (widget.topHeaderSlot != null) ...<Widget>[
                  widget.topHeaderSlot!,
                  const SizedBox(height: 12.0),
                ],
                _buildToolbarAndPeriodBar(
                  context: context,
                  state: state,
                  semantic: semantic,
                  surfaces: surfaces,
                ),
                const SizedBox(height: 12.0),

                if (state.isInitialLoading) ...<Widget>[
                  const HigDecoupledPulseSkeleton(
                    key: ValueKey<String>('dashboard_loading_skeleton'),
                    statusLabel: '正在并行同步总览净资产与待办快照...',
                    placeholderBarCount: 4,
                  ),
                ] else if (state.isNetworkDisconnected) ...<Widget>[
                  HigModuleInlineRetryCard(
                    key: const ValueKey<String>(
                      'dashboard_network_disconnected_card',
                    ),
                    title: '总览工作台暂未连通服务端',
                    message: state.overviewError ?? '请检查服务器网络连接后重试',
                    retryLabel: '重新同步总览',
                    isNetworkDisconnected: true,
                    onRetry: () => widget.cubit.refreshAllParallel(),
                  ),
                ] else ...<Widget>[
                  if (state.overview.conversionIncomplete ||
                      state.overview.fxQuarantinedCount > 0) ...<Widget>[
                    _buildFxQuarantineBanner(
                      state: state,
                      semantic: semantic,
                      surfaces: surfaces,
                    ),
                    const SizedBox(height: 12.0),
                  ],
                  _buildMutuallyExclusivePendingCapsules(
                    context: context,
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                    expandedScale: expandedScale,
                  ),
                  const SizedBox(height: 12.0),
                  if (state.isEditingLayout)
                    _buildDualChannelLayoutEditor(
                      context: context,
                      state: state,
                      semantic: semantic,
                      surfaces: surfaces,
                      textStyles: textStyles,
                      expandedScale: expandedScale,
                    )
                  else
                    ..._buildOrderedVisibleCards(
                      context: context,
                      state: state,
                      semantic: semantic,
                      surfaces: surfaces,
                      textStyles: textStyles,
                      currencyPrefix: prefix,
                      expandedScale: expandedScale,
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildToolbarAndPeriodBar({
    required BuildContext context,
    required DashboardState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final CustomBillingPeriodWindow? win = state.periodWindow;
    final String periodBadge = win == null
        ? '自然月账期（每月 1 日起）'
        : (win.usesCustomPeriodType3
            ? '自定义账期（${win.monthStartDay} 日起）：${win.startDate} ~ ${win.endDate}'
            : '自然月账期：${win.startDate} ~ ${win.endDate}');

    return Wrap(
      spacing: 8.0,
      runSpacing: 8.0,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        DecoratedBox(
          key: const ValueKey<String>('dashboard_billing_period_badge'),
          decoration: BoxDecoration(
            color: surfaces.cardPrimary,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: surfaces.cardDivider),
          ),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
            child: Text(
              periodBadge,
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: surfaces.secondaryInk,
              ),
            ),
          ),
        ),
        HigActionChip(
          key: const ValueKey<String>('dashboard_open_include_policy_btn'),
          label: '统计口径',
          leadingIcon: Icons.policy_outlined,
          onTap: () => widget.cubit.openIncludePolicyModal(),
        ),
        HigActionChip(
          key: const ValueKey<String>('dashboard_toggle_layout_edit_btn'),
          label: state.isEditingLayout ? '完成布局编辑' : '编辑看板布局',
          leadingIcon: state.isEditingLayout
              ? Icons.check_circle_outline
              : Icons.tune_outlined,
          selected: state.isEditingLayout,
          onTap: () => widget.cubit.toggleLayoutEditingMode(),
        ),
        HigIconButton(
          key: const ValueKey<String>('dashboard_refresh_all_btn'),
          icon: Icons.refresh_outlined,
          semanticsLabel: '刷新总览看板',
          onPressed: () => widget.cubit.refreshAllParallel(),
        ),
      ],
    );
  }

  Widget _buildFxQuarantineBanner({
    required DashboardState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final int count = state.overview.fxQuarantinedCount;
    return DecoratedBox(
      key: const ValueKey<String>('dashboard_fx_quarantine_banner'),
      decoration: BoxDecoration(
        color: semantic.pendingAmber.tintSurface,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: semantic.pendingAmber.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Text(
          count > 0
              ? '汇率折算提示：当前账本存在 $count 笔未配置汇率的外币历史流水，已安全隔离未混入本位币汇总。'
              : '汇率折算提示：当前账本存在未配置汇率的外币历史流水，已安全隔离未混入本位币汇总。',
          style: TextStyle(
            fontSize: 12.0,
            fontWeight: FontWeight.w600,
            color: semantic.pendingAmber.foreground,
          ),
        ),
      ),
    );
  }

  /// 左胶囊「普通待确认 (不含单)」+ 右胶囊「就绪单内待确认」严格互斥双胶囊与核对/遗留告警徽章。
  Widget _buildMutuallyExclusivePendingCapsules({
    required BuildContext context,
    required DashboardState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
  }) {
    if (state.normalUnconfirmedError != null ||
        state.orderSummaryError != null) {
      return HigModuleInlineRetryCard(
        key: const ValueKey<String>('dashboard_pending_capsules_retry_card'),
        title: '待确认双胶囊局部加载失败',
        message:
            state.normalUnconfirmedError ?? state.orderSummaryError ?? '请重试',
        onRetry: () => widget.cubit.retryPendingCapsulesSlice(),
      );
    }

    final OrderPendingResolutionDto? orderRes = state.orderResolution;
    final String rightTitle = orderRes?.capsuleTitleZh ?? '就绪单内待确认';
    final int leftCount = state.normalUnconfirmedCount;
    final int rightCount = state.readyOrderPendingCount;
    final FinanceOrderSummaryDto? summary = orderRes?.summary;

    final Widget leftCapsule = HigTouchTarget(
      key: const ValueKey<String>('dashboard_left_normal_unconfirmed_capsule'),
      semanticsLabel: '普通待确认不含单 $leftCount 笔，点击穿透主流水',
      onTap: () {
        widget.cubit.penetrateToUnconfirmedNormalBills();
        widget.onNavigateToBillsTab?.call();
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: surfaces.cardPrimary,
          borderRadius: BorderRadius.circular(20.0),
          border: Border.all(
            color: leftCount > 0
                ? semantic.pendingAmber.foreground
                : surfaces.cardDivider,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              BalancedCjkLabel(
                '普通待确认 (不含单)',
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: surfaces.secondaryInk,
                ),
              ),
              const SizedBox(height: 4.0),
              Text(
                '$leftCount',
                key: const ValueKey<String>(
                  'dashboard_left_normal_unconfirmed_count',
                ),
                style: TextStyle(
                  fontSize: 20.0,
                  fontWeight: FontWeight.w700,
                  color: leftCount > 0
                      ? semantic.pendingAmber.foreground
                      : surfaces.primaryInk,
                  fontFeatures: HigTextStyles.tabularFigureFeatures,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final Widget rightCapsule = HigTouchTarget(
      key: const ValueKey<String>('dashboard_right_order_pending_capsule'),
      semanticsLabel: '$rightTitle $rightCount 笔，点击进入报销与借贷单据工作台',
      onTap: () => widget.cubit.penetrateToFinanceOrdersWorkbench(),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: surfaces.cardPrimary,
          borderRadius: BorderRadius.circular(20.0),
          border: Border.all(
            color: rightCount > 0
                ? semantic.orderIndigo.foreground
                : surfaces.cardDivider,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              BalancedCjkLabel(
                rightTitle,
                key: const ValueKey<String>(
                  'dashboard_right_order_pending_label',
                ),
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: surfaces.secondaryInk,
                ),
              ),
              const SizedBox(height: 4.0),
              Text(
                '$rightCount',
                key: const ValueKey<String>(
                  'dashboard_right_order_pending_count',
                ),
                style: TextStyle(
                  fontSize: 20.0,
                  fontWeight: FontWeight.w700,
                  color: rightCount > 0
                      ? semantic.orderIndigo.foreground
                      : surfaces.primaryInk,
                  fontFeatures: HigTextStyles.tabularFigureFeatures,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (expandedScale) ...<Widget>[
          leftCapsule,
          const SizedBox(height: 8.0),
          rightCapsule,
        ] else
          Row(
            children: <Widget>[
              Expanded(child: leftCapsule),
              const SizedBox(width: 10.0),
              Expanded(child: rightCapsule),
            ],
          ),
        const SizedBox(height: 8.0),
        DecoratedBox(
          key: const ValueKey<String>('dashboard_pending_dedup_summary_bar'),
          decoration: BoxDecoration(
            color: surfaces.insetSurface,
            borderRadius: BorderRadius.circular(10.0),
            border: Border.all(color: surfaces.cardDivider),
          ),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            child: Text(
              state.supportsMutuallyExclusiveDeduplicatedTotal
                  ? '互斥待办去重合计：${state.mutuallyExclusivePendingTotal} 笔（普通待确认 $leftCount + 就绪单待确认 $rightCount）'
                  : '旧版节点总单数超过 100 笔，单据待确认按旧节点未分账口径独立展示，不作跨源去重合并',
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: surfaces.mutedInk,
              ),
            ),
          ),
        ),
        if (summary != null && summary.hasReconciliationOrOrphanWarning) ...<Widget>[
          const SizedBox(height: 8.0),
          HigTouchTarget(
            key: const ValueKey<String>(
              'dashboard_reconciliation_orphan_warning_badge',
            ),
            semanticsLabel:
                '账务核对提醒：待核对单据 ${summary.reviewRequiredCount} 份，孤立历史遗留流水 ${summary.orphanLegacyBillCount} 笔，点击打开账务核对工作台',
            onTap: () => widget.cubit.openOrderReconciliationWorkbench(),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: semantic.pendingAmber.tintSurface,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: semantic.pendingAmber.foreground),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Text(
                  '账务核对提醒：待核对单据 ${summary.reviewRequiredCount} 份 · '
                  '孤立历史遗留流水 ${summary.orphanLegacyBillCount} 笔（点击核对）',
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.pendingAmber.foreground,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// 7 卡双通道自定义布局面板（同时提供 `ReorderableListView` 拖拽手柄与无障碍 `>= 44×44pt` 上下移/显隐/恢复按钮）。
  Widget _buildDualChannelLayoutEditor({
    required BuildContext context,
    required DashboardState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required bool expandedScale,
  }) {
    final List<DashboardCardId> visible = state.layoutConfig.visibleCards;
    final List<DashboardCardId> hidden = state.layoutConfig.hiddenCards;

    return DecoratedBox(
      key: const ValueKey<String>('dashboard_layout_editor_panel'),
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
            Wrap(
              spacing: 10.0,
              runSpacing: 8.0,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                BalancedCjkLabel(
                  '总览 7 卡布局管理（拖拽手柄或点按上下移）',
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                HigButton(
                  key: const ValueKey<String>(
                    'dashboard_layout_reset_default_btn',
                  ),
                  label: '恢复默认 7 卡布局',
                  variant: HigButtonVariant.secondary,
                  onPressed: () =>
                      widget.cubit.resetLayoutToCanonicalDefault(),
                ),
              ],
            ),
            const SizedBox(height: 12.0),
            ReorderableListView.builder(
              key: const ValueKey<String>(
                'dashboard_visible_cards_reorderable_list',
              ),
              shrinkWrap: true,
              buildDefaultDragHandles: false,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: visible.length,
              onReorderItem: (int oldIdx, int newIdx) {
                widget.cubit.reorderVisibleCardByDrag(oldIdx, newIdx);
              },
              itemBuilder: (BuildContext context, int index) {
                final DashboardCardId cardId = visible[index];
                final bool canMoveUp = index > 0;
                final bool canMoveDown = index < visible.length - 1;
                final bool canHide = visible.length > 1;

                return Padding(
                  key: ValueKey<String>(
                    'dashboard_editor_visible_row_${cardId.wireId}',
                  ),
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: surfaces.insetSurface,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(color: surfaces.cardDivider),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(10.0),
                      child: Wrap(
                        spacing: 8.0,
                        runSpacing: 8.0,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          ReorderableDragStartListener(
                            index: index,
                            child: HigTouchTarget(
                              key: ValueKey<String>(
                                'dashboard_card_drag_handle_${cardId.wireId}',
                              ),
                              semanticsLabel: '拖拽移动 ${cardId.titleZh}',
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: surfaces.cardPrimary,
                                  borderRadius: BorderRadius.circular(10.0),
                                  border:
                                      Border.all(color: surfaces.cardDivider),
                                ),
                                child: Align(
                                  widthFactor: 1.0,
                                  heightFactor: 1.0,
                                  child: Icon(
                                    Icons.drag_indicator,
                                    size: 20.0,
                                    color: surfaces.mutedInk,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          BalancedCjkLabel(
                            '${index + 1}. ${cardId.titleZh}',
                            style: TextStyle(
                              fontSize: 13.0,
                              fontWeight: FontWeight.w600,
                              color: surfaces.primaryInk,
                            ),
                          ),
                          HigIconButton(
                            key: ValueKey<String>(
                              'dashboard_card_move_up_${cardId.wireId}',
                            ),
                            icon: Icons.arrow_upward_outlined,
                            semanticsLabel: '上移 ${cardId.titleZh}',
                            onPressed: canMoveUp
                                ? () => widget.cubit.moveCardUp(cardId)
                                : null,
                          ),
                          HigIconButton(
                            key: ValueKey<String>(
                              'dashboard_card_move_down_${cardId.wireId}',
                            ),
                            icon: Icons.arrow_downward_outlined,
                            semanticsLabel: '下移 ${cardId.titleZh}',
                            onPressed: canMoveDown
                                ? () => widget.cubit.moveCardDown(cardId)
                                : null,
                          ),
                          HigActionChip(
                            key: ValueKey<String>(
                              'dashboard_card_hide_${cardId.wireId}',
                            ),
                            label: '移入隐藏托盘',
                            onTap: canHide
                                ? () =>
                                    widget.cubit.moveCardToHiddenTray(cardId)
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12.0),
            BalancedCjkLabel(
              '隐藏卡片托盘（${hidden.length}）',
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w700,
                color: surfaces.secondaryInk,
              ),
            ),
            const SizedBox(height: 8.0),
            if (hidden.isEmpty)
              Text(
                '当前全部 7 张总览卡片均已展示在看板中',
                style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
              )
            else
              for (final DashboardCardId hiddenId in hidden) ...<Widget>[
                DecoratedBox(
                  key: ValueKey<String>(
                    'dashboard_hidden_tray_item_${hiddenId.wireId}',
                  ),
                  decoration: BoxDecoration(
                    color: surfaces.subtleRowSurface,
                    borderRadius: BorderRadius.circular(12.0),
                    border: Border.all(color: surfaces.cardDivider),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Wrap(
                      spacing: 10.0,
                      runSpacing: 8.0,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        BalancedCjkLabel(
                          hiddenId.titleZh,
                          style: TextStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w600,
                            color: surfaces.mutedInk,
                          ),
                        ),
                        HigActionChip(
                          key: ValueKey<String>(
                            'dashboard_card_restore_${hiddenId.wireId}',
                          ),
                          label: '放回看板',
                          semanticCard: semantic.systemSuccessTeal,
                          onTap: () => widget.cubit
                              .restoreCardFromHiddenTray(hiddenId),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8.0),
              ],
          ],
        ),
      ),
    );
  }

  List<Widget> _buildOrderedVisibleCards({
    required BuildContext context,
    required DashboardState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required String currencyPrefix,
    required bool expandedScale,
  }) {
    final List<Widget> widgets = <Widget>[];
    final List<DashboardCardId> visible = state.layoutConfig.visibleCards;
    for (int i = 0; i < visible.length; i++) {
      if (i > 0) {
        widgets.add(const SizedBox(height: 12.0));
      }
      widgets.add(
        _buildSingleDashboardCard(
          context: context,
          cardId: visible[i],
          state: state,
          semantic: semantic,
          surfaces: surfaces,
          textStyles: textStyles,
          currencyPrefix: currencyPrefix,
          expandedScale: expandedScale,
        ),
      );
    }
    return widgets;
  }

  Widget _buildSingleDashboardCard({
    required BuildContext context,
    required DashboardCardId cardId,
    required DashboardState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required String currencyPrefix,
    required bool expandedScale,
  }) {
    if (state.overviewError != null &&
        (cardId == DashboardCardId.netWorth ||
            cardId == DashboardCardId.monthExpense ||
            cardId == DashboardCardId.monthIncome ||
            cardId == DashboardCardId.trend)) {
      return HigModuleInlineRetryCard(
        key: ValueKey<String>('dashboard_card_error_${cardId.wireId}'),
        title: '${cardId.titleZh} 加载失败',
        message: state.overviewError!,
        onRetry: () => widget.cubit.retryOverviewSlice(),
      );
    }

    switch (cardId) {
      case DashboardCardId.netWorth:
        return _buildNetWorthHeroCard(
          state: state,
          surfaces: surfaces,
          textStyles: textStyles,
          currencyPrefix: currencyPrefix,
        );

      case DashboardCardId.monthExpense:
        return _buildMonthMetricCard(
          key: const ValueKey<String>('dashboard_card_monthExpense'),
          title: '本账期支出',
          amount: state.overview.period.expense,
          tone: AmountSemanticTone.negativeOutflow,
          ringRate: state.overview.ringExpenseRate,
          secondarySummaryLabel: '日均支出 / 单笔最高',
          secondaryAmountA: state.overview.avgDailyExpense,
          secondaryAmountB: state.overview.maxSingleExpense,
          surfaces: surfaces,
          textStyles: textStyles,
          currencyPrefix: currencyPrefix,
        );

      case DashboardCardId.monthIncome:
        return _buildMonthMetricCard(
          key: const ValueKey<String>('dashboard_card_monthIncome'),
          title: '本账期收入',
          amount: state.overview.period.income,
          tone: AmountSemanticTone.positiveInflow,
          ringRate: state.overview.ringIncomeRate,
          secondarySummaryLabel: '本账期结余',
          secondaryAmountA: state.overview.period.surplus,
          surfaces: surfaces,
          textStyles: textStyles,
          currencyPrefix: currencyPrefix,
          forcePlusSignOnPrimary: true,
        );

      case DashboardCardId.trend:
        return _buildRecentTrendCard(
          state: state,
          semantic: semantic,
          surfaces: surfaces,
          textStyles: textStyles,
          currencyPrefix: currencyPrefix,
        );

      case DashboardCardId.recentBills:
        return _buildRecentBillsAndThresholdCard(
          context: context,
          state: state,
          semantic: semantic,
          surfaces: surfaces,
          textStyles: textStyles,
          currencyPrefix: currencyPrefix,
        );

      case DashboardCardId.categoryTop:
        return _buildCategoryTopCard(
          state: state,
          semantic: semantic,
          surfaces: surfaces,
          textStyles: textStyles,
          currencyPrefix: currencyPrefix,
        );

      case DashboardCardId.quickAdd:
        return _buildQuickAddEntryCard(
          surfaces: surfaces,
          textStyles: textStyles,
        );
    }
  }

  /// 第 1 卡 `netWorth`：分组净资产黑曜深海渐变主卡（严格使用 58 色白名单 `heroNavyGradientStops`）。
  Widget _buildNetWorthHeroCard({
    required DashboardState state,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required String currencyPrefix,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('dashboard_card_netWorth'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: surfaces.heroNavyGradientStops,
        ),
        borderRadius: BorderRadius.circular(22.0),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            BalancedCjkLabel(
              '当前分组净资产',
              style: textStyles.bodyPrimary(
                color: HigColorTokens.cardPrimaryLight,
              ),
            ),
            const SizedBox(height: 6.0),
            SensitiveAmountText(
              key: const ValueKey<String>('hero_net_worth_amount'),
              money: state.overview.netAssets,
              currencyPrefix: currencyPrefix,
              style: textStyles.heroNetWorthInteger(
                color: HigColorTokens.cardPrimaryLight,
              ),
            ),
            const SizedBox(height: 10.0),
            Wrap(
              spacing: 16.0,
              runSpacing: 8.0,
              children: <Widget>[
                Wrap(
                  spacing: 4.0,
                  runSpacing: 2.0,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    const Text(
                      '总资产',
                      style: TextStyle(
                        fontSize: 12.0,
                        color: HigColorTokens.cardPrimaryLight,
                      ),
                    ),
                    SensitiveAmountText(
                      key: const ValueKey<String>('hero_total_assets_amount'),
                      money: state.overview.totalAssets,
                      currencyPrefix: currencyPrefix,
                      style: const TextStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w600,
                        color: HigColorTokens.cardPrimaryLight,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 4.0,
                  runSpacing: 2.0,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    const Text(
                      '总负债',
                      style: TextStyle(
                        fontSize: 12.0,
                        color: HigColorTokens.cardPrimaryLight,
                      ),
                    ),
                    SensitiveAmountText(
                      key: const ValueKey<String>(
                        'hero_total_liabilities_amount',
                      ),
                      money: state.overview.totalLiabilities,
                      currencyPrefix: currencyPrefix,
                      style: const TextStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w600,
                        color: HigColorTokens.cardPrimaryLight,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthMetricCard({
    required Key key,
    required String title,
    required DecimalMoney amount,
    required AmountSemanticTone tone,
    required Decimal? ringRate,
    required String secondarySummaryLabel,
    required DecimalMoney secondaryAmountA,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required String currencyPrefix,
    DecimalMoney? secondaryAmountB,
    bool forcePlusSignOnPrimary = false,
  }) {
    return DecoratedBox(
      key: key,
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 10.0,
              runSpacing: 6.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                BalancedCjkLabel(
                  title,
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                if (ringRate != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        '环比 ',
                        style: TextStyle(
                          fontSize: 12.0,
                          color: surfaces.mutedInk,
                        ),
                      ),
                      SensitivePercentageText(
                        percent: ringRate,
                        signed: true,
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 8.0),
            SensitiveAmountText(
              money: amount,
              currencyPrefix: currencyPrefix,
              tone: tone,
              forcePlusSign: forcePlusSignOnPrimary,
              style: const TextStyle(
                fontSize: 20.0,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 4.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  secondarySummaryLabel,
                  style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                ),
                SensitiveAmountText(
                  money: secondaryAmountA,
                  currencyPrefix: currencyPrefix,
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    color: surfaces.secondaryInk,
                  ),
                ),
                if (secondaryAmountB != null) ...<Widget>[
                  Text(
                    '/',
                    style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                  ),
                  SensitiveAmountText(
                    money: secondaryAmountB,
                    currencyPrefix: currencyPrefix,
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: surfaces.secondaryInk,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 第 4 卡 `trend`：近期趋势快览（开启 `hideAmounts` 时趋势柱经 `neutralizeShareRatio` 等宽中性化）。
  Widget _buildRecentTrendCard({
    required DashboardState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required String currencyPrefix,
  }) {
    final List<DashboardTrendPointDto> points = state.overview.recentTrend;
    Decimal maxAbs = Decimal.zero;
    for (final DashboardTrendPointDto p in points) {
      final Decimal absVal = p.value.value.abs();
      if (absVal > maxAbs) {
        maxAbs = absVal;
      }
    }

    return DecoratedBox(
      key: const ValueKey<String>('dashboard_card_trend'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: BlocBuilder<AmountMaskCubit, AmountMaskState>(
          builder: (BuildContext context, AmountMaskState maskState) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BalancedCjkLabel(
                  '近期趋势快览',
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                const SizedBox(height: 10.0),
                if (points.isEmpty)
                  Text(
                    '当前账期暂无趋势采样点',
                    style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                  )
                else
                  for (final DashboardTrendPointDto pt in points) ...<Widget>[
                    Builder(
                      builder: (BuildContext context) {
                        final double rawRatio = maxAbs == Decimal.zero
                            ? 0.0
                            : ((double.tryParse(pt.value.value.abs().toString()) ??
                                        0.0) /
                                    (double.tryParse(maxAbs.toString()) ?? 1.0))
                                .clamp(0.0, 1.0);
                        final double barRatio =
                            maskState.masker.neutralizeShareRatio(
                          rawRatio,
                          itemCount: points.length,
                          equalShareWhenHidden: true,
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                spacing: 8.0,
                                runSpacing: 4.0,
                                children: <Widget>[
                                  Text(
                                    pt.name,
                                    style: TextStyle(
                                      fontSize: 12.0,
                                      color: surfaces.secondaryInk,
                                    ),
                                  ),
                                  SensitiveAmountText(
                                    money: pt.value,
                                    currencyPrefix: currencyPrefix,
                                    style: const TextStyle(fontSize: 12.0),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4.0),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(5.0),
                                child: SizedBox(
                                  height: 8.0,
                                  child: ColoredBox(
                                    color: surfaces.insetSurface,
                                    child: FractionallySizedBox(
                                      alignment: Alignment.centerLeft,
                                      widthFactor: barRatio,
                                      child: ColoredBox(
                                        color: semantic.focusBlue.solidFill,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }

  /// 第 5 卡 `recentBills`：近期 5 笔入账流水快览 + 最低金额快筛框（`stage_filter_min_amount_field`）。
  Widget _buildRecentBillsAndThresholdCard({
    required BuildContext context,
    required DashboardState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required String currencyPrefix,
  }) {
    if (state.recentBillsError != null) {
      return HigModuleInlineRetryCard(
        key: const ValueKey<String>('dashboard_card_error_recentBills'),
        title: '近期入账流水加载失败',
        message: state.recentBillsError!,
        onRetry: () => widget.cubit.retryCompanionCardsSlice(),
      );
    }

    return DecoratedBox(
      key: const ValueKey<String>('dashboard_card_recentBills'),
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
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                BalancedCjkLabel(
                  '近期入账流水',
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                HigActionChip(
                  key: const ValueKey<String>('dashboard_view_all_bills_chip'),
                  label: '查看全部流水',
                  onTap: () => widget.onNavigateToBillsTab?.call(),
                ),
              ],
            ),
            const SizedBox(height: 10.0),
            if (state.recentBills.isEmpty)
              Text(
                '当前账本暂无近期入账记录',
                style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
              )
            else
              for (final FortuneBillDto bill in state.recentBills) ...<Widget>[
                Builder(
                  builder: (BuildContext context) {
                    final SignedBillAccountingDisplay acc =
                        bill.resolveAccountingDisplay();
                    final AmountSemanticTone tone = switch (acc.flowDirection) {
                      AccountingFlowDirection.inflow =>
                        AmountSemanticTone.positiveInflow,
                      AccountingFlowDirection.outflow =>
                        AmountSemanticTone.negativeOutflow,
                      AccountingFlowDirection.transfer =>
                        AmountSemanticTone.transfer,
                      AccountingFlowDirection.neutral =>
                        AmountSemanticTone.neutral,
                    };
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: HigTouchTarget(
                        key: ValueKey<String>(
                          'dashboard_recent_bill_${bill.billId}',
                        ),
                        onTap: () {
                          widget.cubit.penetrateToRecentBill(bill);
                          widget.onNavigateToBillsTab?.call();
                        },
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: surfaces.subtleRowSurface,
                            borderRadius: BorderRadius.circular(12.0),
                            border: Border.all(color: surfaces.cardDivider),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(10.0),
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8.0,
                              runSpacing: 4.0,
                              children: <Widget>[
                                Text(
                                  '${bill.title} · ${bill.displayMemberNames}',
                                  style: TextStyle(
                                    fontSize: 13.0,
                                    fontWeight: FontWeight.w600,
                                    color: surfaces.primaryInk,
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    if (acc.semanticPrefix.isNotEmpty) ...<Widget>[
                                      Text(
                                        '${acc.semanticPrefix} ',
                                        style: TextStyle(
                                          fontSize: 12.0,
                                          fontWeight: FontWeight.w700,
                                          color: surfaces.secondaryInk,
                                        ),
                                      ),
                                    ],
                                    SensitiveAmountText(
                                      money: acc.signedDisplayMoney,
                                      currencyPrefix:
                                          _currencyPrefixFor(bill.currencyCode),
                                      forcePlusSign: acc.forcePlusSign,
                                      tone: tone,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            const SizedBox(height: 10.0),
            SensitiveAmountField(
              key: const ValueKey<String>('stage_filter_min_amount_field'),
              controller: _quickThresholdController,
              currencyPrefix: currencyPrefix,
              labelText: '最低筛选金额',
              hintText: '输入最低金额快筛流水',
            ),
            const SizedBox(height: 8.0),
            Align(
              alignment: Alignment.centerLeft,
              child: HigActionChip(
                key: const ValueKey<String>(
                  'dashboard_apply_min_threshold_chip',
                ),
                label: '按最低金额穿透流水',
                onTap: () {
                  final DecimalMoney? parsed =
                      DecimalMoney.tryParse(_quickThresholdController.text);
                  if (parsed != null) {
                    widget.cubit.penetrateWithMinAmountFilter(parsed);
                  }
                  widget.onNavigateToBillsTab?.call();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 第 6 卡 `categoryTop`：本账期支出分类构成 Top 快览（百分比 `••%` 遮蔽 + 比例条 `neutralizeShareRatio`）。
  Widget _buildCategoryTopCard({
    required DashboardState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required String currencyPrefix,
  }) {
    if (state.categoryTopError != null) {
      return HigModuleInlineRetryCard(
        key: const ValueKey<String>('dashboard_card_error_categoryTop'),
        title: '本账期支出构成加载失败',
        message: state.categoryTopError!,
        onRetry: () => widget.cubit.retryCompanionCardsSlice(),
      );
    }

    final List<DashboardCategoryShareDto> shares = state.categoryTop;

    return DecoratedBox(
      key: const ValueKey<String>('dashboard_card_categoryTop'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: BlocBuilder<AmountMaskCubit, AmountMaskState>(
          builder: (BuildContext context, AmountMaskState maskState) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BalancedCjkLabel(
                  '本账期支出构成',
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                const SizedBox(height: 10.0),
                if (shares.isEmpty)
                  Text(
                    '本账期暂无计入统计的支出分类明细',
                    style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                  )
                else
                  for (final DashboardCategoryShareDto item
                      in shares) ...<Widget>[
                    Builder(
                      builder: (BuildContext context) {
                        final double barShare =
                            maskState.masker.neutralizeShareRatio(
                          item.normalizedRatio,
                          itemCount: shares.length,
                          equalShareWhenHidden: true,
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                spacing: 8.0,
                                runSpacing: 4.0,
                                children: <Widget>[
                                  Text(
                                    item.name,
                                    style: TextStyle(
                                      fontSize: 13.0,
                                      fontWeight: FontWeight.w600,
                                      color: surfaces.primaryInk,
                                    ),
                                  ),
                                  Wrap(
                                    spacing: 8.0,
                                    children: <Widget>[
                                      SensitiveAmountText(
                                        money: item.value,
                                        currencyPrefix: currencyPrefix,
                                        style: const TextStyle(fontSize: 13.0),
                                      ),
                                      SensitivePercentageText(
                                        percent: item.percent,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4.0),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(5.0),
                                child: SizedBox(
                                  height: 8.0,
                                  child: ColoredBox(
                                    color: surfaces.insetSurface,
                                    child: FractionallySizedBox(
                                      alignment: Alignment.centerLeft,
                                      widthFactor: barShare,
                                      child: ColoredBox(
                                        color: semantic
                                            .negativeOutflow.foreground,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }

  /// 第 7 卡 `quickAdd`：快捷记账入口卡（默认位于隐藏托盘 `defaultHidden = {'quickAdd'}`，放回后渲染）。
  Widget _buildQuickAddEntryCard({
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('dashboard_card_quickAdd'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            BalancedCjkLabel(
              '快捷记账入口卡',
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 8.0),
            Text(
              '一键唤起极速记账工作台，支持支出、收入、转账与理财收益。',
              style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
            ),
            const SizedBox(height: 10.0),
            HigButton(
              key: const ValueKey<String>('dashboard_quick_add_card_open_btn'),
              label: '立即记一笔',
              leadingIcon: Icons.add_circle_outline,
              onPressed: widget.onOpenQuickAddSheet,
            ),
          ],
        ),
      ),
    );
  }
}

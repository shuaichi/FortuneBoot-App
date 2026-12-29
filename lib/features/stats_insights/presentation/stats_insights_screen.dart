import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/stats_insights/application/stats_insights_cubit.dart';
import 'package:fortuneboot/features/stats_insights/data/stats_card_catalog.dart';
import 'package:fortuneboot/features/stats_insights/data/stats_insights_models_and_service.dart';
import 'package:fortuneboot/features/stats_insights/presentation/insights_charts_and_painters.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 统计洞察主舞台（9 卡双通道布局）+ View 6.1（收支日历与年度热力图）+ View 6.2（全维深度洞察）统一表现层。
class StatsInsightsScreen extends StatelessWidget {
  const StatsInsightsScreen({
    required this.cubit,
    this.topHeaderSlot,
    super.key,
  });

  final StatsInsightsCubit cubit;
  final Widget? topHeaderSlot;

  Future<void> _openTrendAccountPicker({
    required BuildContext context,
    required List<EnabledAccountOptionDto> accounts,
    required int? selectedId,
  }) async {
    final List<FbPickerOption<int>> options = <FbPickerOption<int>>[
      for (final EnabledAccountOptionDto acct in accounts)
        FbPickerOption<int>(
          value: acct.accountId,
          label: acct.accountName,
          subtitle: FbCurrencyDisplayHelper.formatDisplayLabel(
            rawWireCode: acct.currencyCode,
            languageCode: context.languageCode,
          ),
          searchKeywords: FbCurrencyDisplayHelper.buildSearchKeywords(
            rawWireCode: acct.currencyCode,
            rawLabel: acct.accountName,
          ),
          leadingIcon: Icons.account_balance_wallet_outlined,
          leadingWidget: FbAccountBrandAvatar(
            icon: acct.icon,
            accountName: acct.accountName,
            cardNo: acct.cardNo,
            accountTypeCode: acct.accountType.code,
            dimension: 30.0,
            squircleRadius: 8.0,
          ),
        ),
    ];

    final Set<int>? picked = await FbSearchablePickerSheet.show<int>(
      context: context,
      title: context.tr('选择查看走势的账户', 'Select Account for Balance Trend'),
      searchHint: context.tr('搜索账户名称或币种', 'Search account or currency'),
      options: options,
      initialSelected: selectedId == null ? const <int>{} : <int>{selectedId},
      optionKeyBuilder: (int id) => ValueKey<String>('account_trend_select_$id'),
    );

    if (picked != null && picked.isNotEmpty) {
      await cubit.selectAccountForBalanceTrend(accountId: picked.first);
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    return BlocProvider<StatsInsightsCubit>.value(
      value: cubit,
      child: BlocBuilder<StatsInsightsCubit, StatsInsightsState>(
        bloc: cubit,
        builder: (BuildContext context, StatsInsightsState state) {
          if (state.activeTab == InsightsSubViewTab.mainStage &&
              state.isLayoutEditing) {
            return _buildLayoutEditingListView(
              context: context,
              state: state,
              semantic: semantic,
              surfaces: surfaces,
            );
          }

          final double scaleFactor = scaler.scale(10.0) / 10.0;
          final MediaQueryData mq = MediaQuery.of(context);
          final double safeTop = HigSafeAreaMetrics.topInsetFrom(mq);
          final double safeBottom = HigSafeAreaMetrics.bottomInsetFrom(mq);
          final double topScrollPad =
              (topHeaderSlot == null && safeTop > 0.0) ? safeTop + 6.0 : 12.0;
          final double bottomDockSafePad = 118.0 +
              safeBottom +
              (scaleFactor > 1.0 ? (scaleFactor - 1.0) * 58.0 : 0.0);
          return RefreshIndicator(
            onRefresh: cubit.refreshAllInsights,
            child: ListView(
              key: const ValueKey<String>('stats_insights_scroll_root'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16.0,
                topScrollPad,
                16.0,
                bottomDockSafePad,
              ),
            children: <Widget>[
              if (topHeaderSlot != null) ...<Widget>[
                topHeaderSlot!,
                const SizedBox(height: 12.0),
              ],
              _buildTopControlHeader(
                context: context,
                state: state,
                semantic: semantic,
                surfaces: surfaces,
              ),
              const SizedBox(height: 12.0),
              switch (state.activeTab) {
                InsightsSubViewTab.mainStage => _buildMain9CardsStage(
                    context: context,
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                  ),
                InsightsSubViewTab.calendarAndHeatmap =>
                  _buildView61CalendarAndHeatmap(
                    context: context,
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                    expandedScale: expandedScale,
                  ),
                InsightsSubViewTab.deepReports => _buildView62DeepInsights(
                    context: context,
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                  ),
              },
            ],
          ),
        );
        },
      ),
    );
  }

  // ===========================================================================
  // 顶栏控制条：三视图切换、收支方向、多 Sheet 导出（三角色全开放）、#16 口径说明与卡片布局入口
  // ===========================================================================

  Widget _buildTopControlHeader({
    required BuildContext context,
    required StatsInsightsState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            HigSegmentedControl<InsightsSubViewTab>(
              key: const ValueKey<String>('insights_subtab_segmented_control'),
              selectedValue: state.activeTab,
              onChanged: cubit.switchSubViewTab,
              items: <HigSegmentItem<InsightsSubViewTab>>[
                HigSegmentItem<InsightsSubViewTab>(
                  value: InsightsSubViewTab.mainStage,
                  label: InsightsSubViewTab.mainStage.labelForLocale(context.languageCode),
                  itemKey: const ValueKey<String>('insights_subtab_main'),
                ),
                HigSegmentItem<InsightsSubViewTab>(
                  value: InsightsSubViewTab.calendarAndHeatmap,
                  label: InsightsSubViewTab.calendarAndHeatmap.labelForLocale(context.languageCode),
                  itemKey: const ValueKey<String>('insights_subtab_calendar'),
                ),
                HigSegmentItem<InsightsSubViewTab>(
                  value: InsightsSubViewTab.deepReports,
                  label: InsightsSubViewTab.deepReports.labelForLocale(context.languageCode),
                  itemKey: const ValueKey<String>('insights_subtab_deep'),
                ),
              ],
            ),
            const SizedBox(height: 10.0),
            // 【工程约束 / 防误报】P2-UI-02：收紧方向分段宽度并将 (i) 口径说明按钮与辅助动作
            // 紧凑收束在同一控制行，彻底消除 390pt 窄屏下 (i) 按钮孤零零掉到第三行的碎片排版；
            // 同时严守 GET /fortune/include/exportReport 面向三角色全开放 >= 44x44pt 热区。
            Wrap(
              spacing: 6.0,
              runSpacing: 6.0,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 122.0),
                      child: HigSegmentedControl<int>(
                        selectedValue: state.isIncomeDirection ? 2 : 1,
                        onChanged: cubit.switchDirectionBillType,
                        items: <HigSegmentItem<int>>[
                          HigSegmentItem<int>(
                            value: 1,
                            label: context.tr('支出', 'Expense'),
                            itemKey: const ValueKey<String>(
                              'insights_dir_expense_btn',
                            ),
                          ),
                          HigSegmentItem<int>(
                            value: 2,
                            label: context.tr('收入', 'Income'),
                            itemKey: const ValueKey<String>(
                              'insights_dir_income_btn',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 2.0),
                    HigIconButton(
                      key: const ValueKey<String>(
                        'insights_open_include_policy_btn',
                      ),
                      icon: Icons.info_outline_rounded,
                      semanticsLabel: context.tr('统计口径说明', 'Statistics Rules'),
                      onPressed: cubit.openIncludePolicyModal,
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6.0,
                  runSpacing: 6.0,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    HigActionChip(
                      key: const ValueKey<String>('insights_export_report_btn'),
                      label: state.isExportingReport ? context.tr('导出中...', 'Exporting...') : context.tr('导出', 'Export'),
                      leadingIcon: Icons.download_outlined,
                      semanticCard: semantic.systemSuccessTeal,
                      onTap: state.isExportingReport
                          ? null
                          : () => cubit.exportMultiSheetReport(),
                    ),
                    if (state.activeTab == InsightsSubViewTab.mainStage)
                      HigActionChip(
                        key: const ValueKey<String>(
                          'insights_toggle_layout_edit_btn',
                        ),
                        label: state.isLayoutEditing ? context.tr('完成', 'Done') : context.tr('布局', 'Layout'),
                        leadingIcon: Icons.dashboard_customize_outlined,
                        selected: state.isLayoutEditing,
                        onTap: cubit.toggleLayoutEditing,
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6.0),
            Text(
              context.tr('统计区间：${state.startDate} ~ ${state.endDate} · 本位币 ${FbCurrencyDisplayHelper.cleanCurrencyCode(state.baseCurrency)}', 'Period: ${state.startDate} ~ ${state.endDate} · Base ${FbCurrencyDisplayHelper.cleanCurrencyCode(state.baseCurrency)}'),
              style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
            ),
            if (state.lastExportStatusMessage != null) ...<Widget>[
              const SizedBox(height: 6.0),
              Text(
                state.lastExportStatusMessage!,
                key: const ValueKey<String>('insights_export_status_banner'),
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: semantic.focusBlue.foreground,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 主舞台：9 卡双通道（长按拖拽 + >=44x44pt 上移/下移/显隐按钮，moreReports 恒定置底）
  // ===========================================================================

  Widget _buildLayoutEditingListView({
    required BuildContext context,
    required StatsInsightsState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final List<StatsCardId> visible = state.layoutConfig.visibleCards;
    final List<StatsCardId> hidden = state.layoutConfig.hiddenCards;
    final MediaQueryData mq = MediaQuery.of(context);
    final double safeTop = HigSafeAreaMetrics.topInsetFrom(mq);
    final double safeBottom = HigSafeAreaMetrics.bottomInsetFrom(mq);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(
            16.0,
            safeTop > 0.0 ? safeTop + 6.0 : 12.0,
            16.0,
            8.0,
          ),
          child: HigGroupedSectionCard(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  BalancedCjkLabel(
                    context.tr('洞察卡片显示与顺序', 'Insights Card Layout'),
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                      color: surfaces.primaryInk,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: <Widget>[
                      HigActionChip(
                        key: const ValueKey<String>(
                          'insights_reset_layout_btn',
                        ),
                        label: context.tr('恢复默认布局', 'Reset Default'),
                        leadingIcon: Icons.restore_rounded,
                        onTap: cubit.resetLayoutToDefault,
                      ),
                      HigActionChip(
                        key: const ValueKey<String>(
                          'insights_finish_layout_edit_btn',
                        ),
                        label: context.tr('完成布局编辑', 'Done'),
                        selected: true,
                        onTap: cubit.toggleLayoutEditing,
                      ),
                    ],
                  ),
                  if (hidden.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10.0),
                    Text(
                      context.tr('已隐藏卡片（开启开关恢复显示）：', 'Hidden Cards (toggle on to show):'),
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color: surfaces.secondaryInk,
                      ),
                    ),
                    const SizedBox(height: 6.0),
                    for (final StatsCardId hId in hidden)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6.0),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: surfaces.subtleRowSurface,
                            borderRadius: BorderRadius.circular(12.0),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8.0,
                              vertical: 2.0,
                            ),
                            child: Row(
                              children: <Widget>[
                                HigCupertinoSwitch(
                                  switchKey: ValueKey<String>(
                                    'stats_card_restore_${hId.wireId}',
                                  ),
                                  value: false,
                                  semanticsLabel: context.tr('显示 ${hId.titleZh}', 'Show ${hId.titleEn}'),
                                  onChanged: (_) => cubit.restoreHiddenCard(hId),
                                ),
                                const SizedBox(width: 8.0),
                                Expanded(
                                  child: Text(
                                    hId.titleForLocale(context.languageCode),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.0,
                                      fontWeight: FontWeight.w500,
                                      color: surfaces.mutedInk,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: ReorderableListView.builder(
            key: const ValueKey<String>('stats_layout_reorderable_list'),
            buildDefaultDragHandles: false,
            padding: EdgeInsets.fromLTRB(
              16.0,
              4.0,
              16.0,
              118.0 + safeBottom,
            ),
            itemCount: visible.length,
            onReorderItem: cubit.reorderVisibleCards,
            itemBuilder: (BuildContext context, int index) {
              final StatsCardId cardId = visible[index];
              final bool pinned = cardId.isPinnedBottomAnchor;
              return Padding(
                key: ValueKey<String>('stats_edit_item_${cardId.wireId}'),
                padding: const EdgeInsets.only(bottom: 8.0),
                child: HigGroupedSectionCard(
                  squircleRadius: 16.0,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8.0,
                      vertical: 4.0,
                    ),
                    child: Row(
                      children: <Widget>[
                        HigCupertinoSwitch(
                          switchKey: pinned
                              ? null
                              : ValueKey<String>(
                                  'stats_card_hide_${cardId.wireId}',
                                ),
                          value: true,
                          semanticsLabel: pinned
                              ? context.tr('${cardId.titleZh} 固定置底', '${cardId.titleEn} pinned to bottom')
                              : context.tr('隐藏 ${cardId.titleZh}', 'Hide ${cardId.titleEn}'),
                          onChanged:
                              pinned ? null : (_) => cubit.hideCard(cardId),
                        ),
                        const SizedBox(width: 6.0),
                        Expanded(
                          child: Text(
                            cardId.titleForLocale(context.languageCode),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: surfaces.primaryInk,
                            ),
                          ),
                        ),
                        if (pinned)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                            child: Text(
                              context.tr('固定置底', 'Pinned'),
                              key: const ValueKey<String>(
                                'stats_more_reports_pinned_badge',
                              ),
                              style: TextStyle(
                                fontSize: 12.0,
                                fontWeight: FontWeight.w700,
                                color: semantic.orderIndigo.foreground,
                              ),
                            ),
                          )
                        else ...<Widget>[
                          HigIconButton(
                            key: ValueKey<String>(
                              'stats_card_up_${cardId.wireId}',
                            ),
                            icon: Icons.arrow_upward_rounded,
                            semanticsLabel: context.tr('上移 ${cardId.titleZh}', 'Move up ${cardId.titleEn}'),
                            onPressed: state.layoutConfig.canMoveCardUp(cardId)
                                ? () => cubit.moveCardUp(cardId)
                                : null,
                          ),
                          HigIconButton(
                            key: ValueKey<String>(
                              'stats_card_down_${cardId.wireId}',
                            ),
                            icon: Icons.arrow_downward_rounded,
                            semanticsLabel: context.tr('下移 ${cardId.titleZh}', 'Move down ${cardId.titleEn}'),
                            onPressed:
                                state.layoutConfig.canMoveCardDown(cardId)
                                    ? () => cubit.moveCardDown(cardId)
                                    : null,
                          ),
                          ReorderableDragStartListener(
                            index: index,
                            child: HigTouchTarget(
                              semanticsLabel: context.tr('拖拽排序 ${cardId.titleZh}', 'Reorder ${cardId.titleEn}'),
                              child: Center(
                                child: Icon(
                                  Icons.drag_handle_rounded,
                                  size: 20.0,
                                  color: surfaces.mutedInk,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMain9CardsStage({
    required BuildContext context,
    required StatsInsightsState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final List<StatsCardId> visible = state.layoutConfig.visibleCards;
    return Column(
      key: const ValueKey<String>('stats_main_9cards_column'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final StatsCardId cardId in visible)
          Padding(
            key: ValueKey<String>('stats_card_${cardId.wireId}'),
            padding: const EdgeInsets.only(bottom: 12.0),
            child: _buildSingleStatsCard(
              context: context,
              cardId: cardId,
              state: state,
              semantic: semantic,
              surfaces: surfaces,
            ),
          ),
      ],
    );
  }

  Widget _buildSingleStatsCard({
    required BuildContext context,
    required StatsCardId cardId,
    required StatsInsightsState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final List<Color> palette = resolveInsights58ChartPalette(semantic);
    final String sym = state.currencySymbol;

    switch (cardId) {
      case StatsCardId.overview:
        return _buildCardShell(
          surfaces: surfaces,
          title: StatsCardId.overview.titleForLocale(context.languageCode),
          subtitle: context.tr('当前账期总收入、总支出、净结余与结余率', 'Total income, expense, net surplus, and savings rate'),
          phase: state.overviewPhase,
          errorMessage: state.overviewError,
          onRetry: cubit.refreshAllInsights,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildEqualMetricGrid(
                tiles: <Widget>[
                  _buildMetricTile(
                    label: context.tr('当期总收入', 'Total Income'),
                    money: state.billStatistics.income,
                    prefix: sym,
                    accentColor: semantic.positiveInflow.foreground,
                    surfaces: surfaces,
                  ),
                  _buildMetricTile(
                    label: context.tr('当期总支出', 'Total Expense'),
                    money: state.billStatistics.expense,
                    prefix: sym,
                    accentColor: semantic.negativeOutflow.foreground,
                    surfaces: surfaces,
                  ),
                  _buildMetricTile(
                    label: context.tr('当期净结余', 'Net Surplus'),
                    money: state.billStatistics.surplus,
                    prefix: sym,
                    accentColor: semantic.focusBlue.foreground,
                    surfaces: surfaces,
                  ),
                ],
              ),
              if (state.billStatistics.savingsRatePercent != null) ...<Widget>[
                const SizedBox(height: 8.0),
                Wrap(
                  spacing: 6.0,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      context.tr('当期结余率：', 'Savings Rate: '),
                      style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                    ),
                    SensitivePercentageText(
                      percent: state.billStatistics.savingsRatePercent!,
                      style: TextStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w700,
                        color: semantic.systemSuccessTeal.foreground,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );

      case StatsCardId.calendar:
        return _buildCardShell(
          surfaces: surfaces,
          title: StatsCardId.calendar.titleForLocale(context.languageCode),
          subtitle:
              context.tr('${state.calendarYear} 年 ${state.calendarMonth} 月收支日历与年度消费热力图', '${state.calendarYear}-${state.calendarMonth.toString().padLeft(2, "0")} calendar & annual spending heatmap'),
          phase: state.calendarPhase,
          errorMessage: state.calendarError,
          onRetry: cubit.refreshAllInsights,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PanoramicAnnualHeatmapStrip(
                gridSpec: state.heatmapGridSpec,
                activeSemanticCard: state.isIncomeDirection
                    ? semantic.positiveInflow
                    : semantic.negativeOutflow,
                currencyPrefix: sym,
                onSelectDateTap: cubit.openCalendarDayDrawer,
              ),
              const SizedBox(height: 10.0),
              Align(
                alignment: Alignment.centerLeft,
                child: HigActionChip(
                  key: const ValueKey<String>('stats_card_open_view61_btn'),
                  label: context.tr('打开完整收支日历与年度热力图', 'Open Full Calendar & Heatmap'),
                  leadingIcon: Icons.calendar_month_outlined,
                  onTap: () => cubit.switchSubViewTab(
                    InsightsSubViewTab.calendarAndHeatmap,
                  ),
                ),
              ),
            ],
          ),
        );

      case StatsCardId.insight:
        return _buildCardShell(
          surfaces: surfaces,
          title: StatsCardId.insight.titleForLocale(context.languageCode),
          subtitle: context.tr('应收应付借贷与进行中报销单据汇总', 'Receivables, payables, and active expense claims'),
          phase: state.deepInsightsPhase,
          errorMessage: state.deepInsightsError,
          onRetry: cubit.refreshAllInsights,
          child: _buildDualSourceBoardContent(
            state: state,
            semantic: semantic,
            surfaces: surfaces,
            compact: true,
          ),
        );

      case StatsCardId.dimensionPreview:
        return _buildCardShell(
          surfaces: surfaces,
          title: context.tr('收支构成排行', 'Breakdown Ranking'),
          subtitle: context.tr('切换维度查看单一 100% 构成占比（点击条目查看对应流水）', 'Switch dimension to view 100% share breakdown (tap item to view entries)'),
          phase: state.deepInsightsPhase,
          errorMessage: state.deepInsightsError,
          onRetry: cubit.refreshAllInsights,
          child: _InsightsSingleDimensionPreviewCard(
            state: state,
            cubit: cubit,
            palette: palette,
            currencyPrefix: sym,
          ),
        );

      case StatsCardId.trend:
        return _buildCardShell(
          surfaces: surfaces,
          title: StatsCardId.trend.titleForLocale(context.languageCode),
          subtitle: context.tr('按近 7 天、近 30 天、近 12 个月或历年查看收支走势', 'View cash flow trends over 7 days, 30 days, 12 months, or years'),
          phase: state.overviewPhase,
          errorMessage: state.overviewError,
          onRetry: cubit.refreshAllInsights,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              HigSegmentedControl<int>(
                selectedValue: state.trendTimeGranularity,
                onChanged: cubit.switchTrendGranularity,
                items: <HigSegmentItem<int>>[
                  HigSegmentItem<int>(
                    value: 1,
                    label: context.tr('近7天', '7D'),
                    itemKey: const ValueKey<String>('trend_granularity_chip_1'),
                  ),
                  HigSegmentItem<int>(
                    value: 2,
                    label: context.tr('近30天', '30D'),
                    itemKey: const ValueKey<String>('trend_granularity_chip_2'),
                  ),
                  HigSegmentItem<int>(
                    value: 3,
                    label: context.tr('近12月', '12M'),
                    itemKey: const ValueKey<String>('trend_granularity_chip_3'),
                  ),
                  HigSegmentItem<int>(
                    value: 4,
                    label: context.tr('按年', 'Yearly'),
                    itemKey: const ValueKey<String>('trend_granularity_chip_4'),
                  ),
                ],
              ),
              const SizedBox(height: 10.0),
              InsightsLineTrendChart(
                title: context.tr('收支双线走势', 'Income & Expense Trend'),
                primarySeries: state.expenseTrends,
                primaryLabel: context.tr('支出趋势', 'Expense'),
                primaryColor: semantic.negativeOutflow.foreground,
                secondarySeries: state.incomeTrends,
                secondaryLabel: context.tr('收入趋势', 'Income'),
                secondaryColor: semantic.positiveInflow.foreground,
                currencyPrefix: sym,
              ),
            ],
          ),
        );

      case StatsCardId.categoryShare:
        final List<FortunePieItemDto> cats = state.activeCategories;
        return _buildCardShell(
          surfaces: surfaces,
          title: StatsCardId.categoryShare.titleForLocale(context.languageCode),
          subtitle: state.isIncomeDirection ? context.tr('收入分类占比与排行', 'Income share & ranking by category') : context.tr('支出分类占比与排行', 'Expense share & ranking by category'),
          phase: state.overviewPhase,
          errorMessage: state.overviewError,
          onRetry: cubit.refreshAllInsights,
          child: cats.isEmpty
              ? HigModuleEmptyStateCard(
                  title: context.tr('当前账期暂无分类统计数据', 'No Category Data in Period'),
                  subtitle: context.tr('调整统计账期或新增入账流水后自动汇总', 'Adjust the period or record new entries to see totals'),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Center(
                      child: InsightsDonutChart(
                        title: context.tr('分类占比饼图', 'Category Share'),
                        slices: <DonutSliceSpec>[
                          for (int i = 0; i < cats.length; i++)
                            DonutSliceSpec(
                              label: cats[i].name,
                              rawRatio:
                                  (cats[i].percent.toDouble() / 100.0).clamp(
                                0.0,
                                1.0,
                              ),
                              color: palette[i % palette.length],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10.0),
                    for (int i = 0; i < cats.length; i++)
                      InsightsPenetrationBarRow(
                        rowKey: ValueKey<String>('category_rank_row_$i'),
                        label: cats[i].name,
                        amount: cats[i].value,
                        percent: cats[i].percent,
                        rawRatio:
                            (cats[i].percent.toDouble() / 100.0).clamp(0.0, 1.0),
                        accentColor: palette[i % palette.length],
                        currencyPrefix: sym,
                        onPenetrateTap: () => cubit.penetrateCategory(
                          cats[i],
                          isIncome: state.isIncomeDirection,
                        ),
                      ),
                  ],
                ),
        );

      case StatsCardId.tags:
        final List<FortuneBarItemDto> tags = state.activeTags;
        final DecimalMoney maxTag = tags.fold<DecimalMoney>(
          DecimalMoney.zero,
          (DecimalMoney m, FortuneBarItemDto e) =>
              e.value.abs().compareTo(m) > 0 ? e.value.abs() : m,
        );
        return _buildCardShell(
          surfaces: surfaces,
          title: StatsCardId.tags.titleForLocale(context.languageCode),
          subtitle: state.isIncomeDirection ? context.tr('收入标签排行', 'Income ranking by tag') : context.tr('支出标签排行', 'Expense ranking by tag'),
          phase: state.overviewPhase,
          errorMessage: state.overviewError,
          onRetry: cubit.refreshAllInsights,
          child: tags.isEmpty
              ? HigModuleEmptyStateCard(
                  title: context.tr('当前账期暂无交易标签统计', 'No Tag Data in Period'),
                  subtitle: context.tr('调整统计账期或新增入账流水后自动汇总', 'Adjust the period or record new entries to see totals'),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (int i = 0; i < tags.length; i++)
                      InsightsPenetrationBarRow(
                        rowKey: ValueKey<String>('tag_rank_row_$i'),
                        label: tags[i].name,
                        amount: tags[i].value,
                        rawRatio: maxTag.isZero
                            ? 0.0
                            : (tags[i].value.abs().value.toDouble() /
                                maxTag.value.toDouble()),
                        accentColor: palette[(i + 2) % palette.length],
                        currencyPrefix: sym,
                        onPenetrateTap: () => cubit.penetrateTag(
                          tags[i],
                          isIncome: state.isIncomeDirection,
                        ),
                      ),
                  ],
                ),
        );

      case StatsCardId.payees:
        final List<FortunePieItemDto> payees = state.activePayees;
        return _buildCardShell(
          surfaces: surfaces,
          title: StatsCardId.payees.titleForLocale(context.languageCode),
          subtitle: state.isIncomeDirection ? context.tr('收入交易对象占比排行', 'Income ranking by payee') : context.tr('支出交易对象占比排行', 'Expense ranking by payee'),
          phase: state.overviewPhase,
          errorMessage: state.overviewError,
          onRetry: cubit.refreshAllInsights,
          child: payees.isEmpty
              ? HigModuleEmptyStateCard(
                  title: context.tr('当前账期暂无交易对象统计', 'No Payee Data in Period'),
                  subtitle: context.tr('调整统计账期或新增入账流水后自动汇总', 'Adjust the period or record new entries to see totals'),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (int i = 0; i < payees.length; i++)
                      InsightsPenetrationBarRow(
                        rowKey: ValueKey<String>('payee_rank_row_$i'),
                        label: payees[i].name,
                        amount: payees[i].value,
                        percent: payees[i].percent,
                        rawRatio: (payees[i].percent.toDouble() / 100.0)
                            .clamp(0.0, 1.0),
                        accentColor: palette[(i + 4) % palette.length],
                        currencyPrefix: sym,
                        onPenetrateTap: () => cubit.penetratePayee(
                          payees[i],
                          isIncome: state.isIncomeDirection,
                        ),
                      ),
                  ],
                ),
        );

      case StatsCardId.moreReports:
        return DecoratedBox(
          decoration: BoxDecoration(
            color: surfaces.cardPrimary,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: semantic.orderIndigo.foreground),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BalancedCjkLabel(
                  context.tr('更多深度洞察报表', 'More Deep Reports'),
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  context.tr('查看完整收支日历、年度消费热力图、期间同比环比、借贷与报销汇总、净资产走势及信用卡额度使用率。', 'Explore full cash flow calendars, 365-day spending heatmaps, period comparisons, loan & claim summaries, net worth trends, and credit utilization.'),
                  style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                ),
                const SizedBox(height: 10.0),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 8.0,
                  children: <Widget>[
                    HigActionChip(
                      key: const ValueKey<String>(
                        'more_reports_goto_view61_btn',
                      ),
                      label: context.tr('查看收支日历与年度热力图', 'Calendar & Annual Heatmap'),
                      leadingIcon: Icons.calendar_today_outlined,
                      onTap: () => cubit.switchSubViewTab(
                        InsightsSubViewTab.calendarAndHeatmap,
                      ),
                    ),
                    HigActionChip(
                      key: const ValueKey<String>(
                        'more_reports_goto_view62_btn',
                      ),
                      label: context.tr('查看净值走势与借贷分析', 'Net Worth & Loans Analysis'),
                      leadingIcon: Icons.analytics_outlined,
                      semanticCard: semantic.orderIndigo,
                      onTap: () => cubit.switchSubViewTab(
                        InsightsSubViewTab.deepReports,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
    }
  }

  // ===========================================================================
  // View 6.1：三粒度收支日历与年度热力图
  // ===========================================================================

  /// 7 列月历窄单元格单日收支金额紧凑格式化（防 `26,50` / `0.00` 上下断行，且 `hideAmounts` 严格 `••••` 零泄漏）。
  static String formatCompactCalendarCellAmount(
    DecimalMoney money, {
    required bool isIncome,
    required bool hideAmounts,
    bool english = false,
  }) {
    if (hideAmounts) {
      return AmountPrivacyMasker.maskedToken;
    }
    final Decimal absVal = money.abs().value;
    final String sign = isIncome ? '+' : '−';
    final Decimal tenThousand = Decimal.fromInt(10000);
    final Decimal oneThousand = Decimal.fromInt(1000);

    if (absVal >= tenThousand) {
      final Decimal wan = DecimalMoney(absVal)
          .divideHalfUp(tenThousand)
          .value;
      String raw = wan.toStringAsFixed(2);
      while (raw.contains('.') && (raw.endsWith('0') || raw.endsWith('.'))) {
        raw = raw.substring(0, raw.length - 1);
      }
      if (english) {
        final Decimal kVal = DecimalMoney(absVal).divideHalfUp(oneThousand).value;
        String kRaw = kVal.toStringAsFixed(1);
        while (kRaw.contains('.') && (kRaw.endsWith('0') || kRaw.endsWith('.'))) {
          kRaw = kRaw.substring(0, kRaw.length - 1);
        }
        return '$sign${kRaw}k';
      }
      return '$sign$raw万';
    }
    if (absVal >= oneThousand) {
      final String intStr = DecimalMoney(absVal)
          .roundHalfUp(scale: 0)
          .value
          .toBigInt()
          .toString();
      return '$sign$intStr';
    }
    String small = DecimalMoney(absVal)
        .roundHalfUp(scale: 1)
        .value
        .toStringAsFixed(1);
    if (small.endsWith('.0')) {
      small = small.substring(0, small.length - 2);
    }
    return '$sign$small';
  }

  Widget _buildCenteredPeriodSwitchBar({
    required Key prevKey,
    required String prevSemantics,
    required VoidCallback? onPrev,
    required String centerTitle,
    required Key nextKey,
    required String nextSemantics,
    required VoidCallback? onNext,
    required FortuneSurfacePalette surfaces,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            HigTouchTarget(
              key: prevKey,
              semanticsLabel: prevSemantics,
              onTap: onPrev,
              child: Icon(
                Icons.chevron_left_rounded,
                size: 22.0,
                color: onPrev != null
                    ? surfaces.primaryInk
                    : surfaces.disabledForeground,
              ),
            ),
            Expanded(
              child: Center(
                child: Text(
                  centerTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                    fontFeatures: HigTextStyles.tabularFigureFeatures,
                  ),
                ),
              ),
            ),
            HigTouchTarget(
              key: nextKey,
              semanticsLabel: nextSemantics,
              onTap: onNext,
              child: Icon(
                Icons.chevron_right_rounded,
                size: 22.0,
                color: onNext != null
                    ? surfaces.primaryInk
                    : surfaces.disabledForeground,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildView61CalendarAndHeatmap({
    required BuildContext context,
    required StatsInsightsState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
  }) {
    final String sym = state.currencySymbol;
    final AmountMaskState maskState = context.watch<AmountMaskCubit>().state;
    final SemanticColorCard heatCard = state.heatmapBillType == 2
        ? semantic.positiveInflow
        : semantic.negativeOutflow;

    return Column(
      key: const ValueKey<String>('view_6_1_calendar_heatmap_root'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // ── 模块 A：三粒度收支日历（直点格子查看当日流水，零底部重复药丸阵） ──
        HigGroupedSectionCard(
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BalancedCjkLabel(
                  context.tr('收支日历', 'Cash Flow Calendar'),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 10.0),
                HigSegmentedControl<int>(
                  selectedValue: state.calendarGranularity,
                  onChanged: (int nextG) {
                    if (nextG == 1) {
                      cubit.queryIncomeExpenseCalendar(
                        granularity: 1,
                        year: state.calendarYear,
                        month: state.calendarMonth,
                      );
                    } else if (nextG == 2) {
                      cubit.queryIncomeExpenseCalendar(
                        granularity: 2,
                        year: state.calendarYear,
                      );
                    } else {
                      cubit.queryIncomeExpenseCalendar(
                        granularity: 3,
                        startYear: state.calendarStartYear,
                        endYear: state.calendarEndYear,
                      );
                    }
                  },
                  items: <HigSegmentItem<int>>[
                    HigSegmentItem<int>(
                      value: 1,
                      label: context.tr('按日月历', 'Daily'),
                      itemKey: const ValueKey<String>('calendar_granularity_1_btn'),
                    ),
                    HigSegmentItem<int>(
                      value: 2,
                      label: context.tr('按月汇总', 'Monthly'),
                      itemKey: const ValueKey<String>('calendar_granularity_2_btn'),
                    ),
                    HigSegmentItem<int>(
                      value: 3,
                      label: context.tr('按年汇总', 'Yearly'),
                      itemKey: const ValueKey<String>('calendar_granularity_3_btn'),
                    ),
                  ],
                ),
                const SizedBox(height: 10.0),
                _buildCalendarPeriodControls(state, surfaces),
                if (state.calendarValidationError != null) ...<Widget>[
                  const SizedBox(height: 8.0),
                  DecoratedBox(
                    key: const ValueKey<String>(
                      'calendar_validation_error_banner',
                    ),
                    decoration: BoxDecoration(
                      color: semantic.dangerCrimson.tintSurface,
                      borderRadius: BorderRadius.circular(10.0),
                      border: Border.all(
                        color: semantic.dangerCrimson.foreground,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(10.0),
                      child: Text(
                        state.calendarValidationError!,
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w600,
                          color: semantic.dangerCrimson.foreground,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10.0),
                if (state.calendarPhase == ModuleLoadPhase.loadingSkeleton)
                  HigDecoupledPulseSkeleton(statusLabel: context.tr('正在同步统计洞察数据...', 'Syncing insights...'))
                else if (state.calendarPhase == ModuleLoadPhase.partialError)
                  HigModuleInlineRetryCard(
                    title: context.tr('收支日历加载失败', 'Failed to Load Calendar'),
                    message: context.trMsg(state.calendarError ?? '收支日历加载失败'),
                    onRetry: () => cubit.queryIncomeExpenseCalendar(
                      granularity: state.calendarGranularity,
                    ),
                  )
                else if (state.calendarGranularity == 1)
                  _buildMonthlyNx7CalendarView(
                    state: state,
                    maskState: maskState,
                    semantic: semantic,
                    surfaces: surfaces,
                    currencyPrefix: sym,
                    expandedScale: expandedScale,
                  )
                else
                  _buildAggregatedMonthOrYearList(
                    items: state.calendarData.items,
                    semantic: semantic,
                    surfaces: surfaces,
                    currencyPrefix: sym,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14.0),

        // ── 模块 B：年度真 365/366 天热力图（禁传 startDate/endDate，直点色块查看当日流水） ──
        HigGroupedSectionCard(
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: BalancedCjkLabel(
                        context.tr('年度消费热力图', '365-Day Spending Heatmap'),
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: surfaces.primaryInk,
                        ),
                      ),
                    ),
                    Text(
                      context.tr('点击色块查看当日流水', 'Tap a day to view entries'),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: surfaces.mutedInk,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10.0),
                _buildCenteredPeriodSwitchBar(
                  prevKey: const ValueKey<String>('heatmap_prev_year_btn'),
                  prevSemantics: context.tr('查看 ${state.heatmapYear - 1} 年热力图', 'View ${state.heatmapYear - 1} heatmap'),
                  onPrev: () => cubit.queryAnnualHeatmap(
                    year: state.heatmapYear - 1,
                  ),
                  centerTitle: context.tr('${state.heatmapYear}年', '${state.heatmapYear}'),
                  nextKey: const ValueKey<String>('heatmap_next_year_btn'),
                  nextSemantics: context.tr('查看 ${state.heatmapYear + 1} 年热力图', 'View ${state.heatmapYear + 1} heatmap'),
                  onNext: () => cubit.queryAnnualHeatmap(
                    year: state.heatmapYear + 1,
                  ),
                  surfaces: surfaces,
                ),
                const SizedBox(height: 10.0),
                PanoramicAnnualHeatmapStrip(
                  gridSpec: state.heatmapGridSpec,
                  activeSemanticCard: heatCard,
                  currencyPrefix: sym,
                  onSelectDateTap: cubit.openCalendarDayDrawer,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCalendarPeriodControls(
    StatsInsightsState state,
    FortuneSurfacePalette surfaces,
  ) {
    return Builder(builder: (BuildContext context) {
    if (state.calendarGranularity == 1) {
      return _buildCenteredPeriodSwitchBar(
        prevKey: const ValueKey<String>('calendar_prev_month_btn'),
        prevSemantics: context.tr('上个月', 'Previous Month'),
        onPrev: () {
          final int nextM =
              state.calendarMonth == 1 ? 12 : state.calendarMonth - 1;
          final int nextY = state.calendarMonth == 1
              ? state.calendarYear - 1
              : state.calendarYear;
          cubit.queryIncomeExpenseCalendar(
            granularity: 1,
            year: nextY,
            month: nextM,
          );
        },
        centerTitle: context.tr('${state.calendarYear}年${state.calendarMonth}月', '${state.calendarYear}-${state.calendarMonth.toString().padLeft(2, "0")}'),
        nextKey: const ValueKey<String>('calendar_next_month_btn'),
        nextSemantics: context.tr('下个月', 'Next Month'),
        onNext: () {
          final int nextM =
              state.calendarMonth == 12 ? 1 : state.calendarMonth + 1;
          final int nextY = state.calendarMonth == 12
              ? state.calendarYear + 1
              : state.calendarYear;
          cubit.queryIncomeExpenseCalendar(
            granularity: 1,
            year: nextY,
            month: nextM,
          );
        },
        surfaces: surfaces,
      );
    }

    if (state.calendarGranularity == 2) {
      return _buildCenteredPeriodSwitchBar(
        prevKey: const ValueKey<String>('calendar_prev_year_btn'),
        prevSemantics: context.tr('上一年', 'Previous Year'),
        onPrev: () => cubit.queryIncomeExpenseCalendar(
          granularity: 2,
          year: state.calendarYear - 1,
        ),
        centerTitle: context.tr('${state.calendarYear}年', '${state.calendarYear}'),
        nextKey: const ValueKey<String>('calendar_next_year_btn'),
        nextSemantics: context.tr('下一年', 'Next Year'),
        onNext: () => cubit.queryIncomeExpenseCalendar(
          granularity: 2,
          year: state.calendarYear + 1,
        ),
        surfaces: surfaces,
      );
    }

    return _buildCenteredPeriodSwitchBar(
      prevKey: const ValueKey<String>('calendar_start_year_minus_btn'),
      prevSemantics: context.tr('起始年减一年', 'Start Year -1'),
      onPrev: () => cubit.queryIncomeExpenseCalendar(
        granularity: 3,
        startYear: state.calendarStartYear - 1,
        endYear: state.calendarEndYear,
      ),
      centerTitle: context.tr('${state.calendarStartYear}年 ~ ${state.calendarEndYear}年', '${state.calendarStartYear} ~ ${state.calendarEndYear}'),
      nextKey: const ValueKey<String>('calendar_end_year_plus_btn'),
      nextSemantics: context.tr('结束年加一年', 'End Year +1'),
      onNext: () => cubit.queryIncomeExpenseCalendar(
        granularity: 3,
        startYear: state.calendarStartYear,
        endYear: state.calendarEndYear + 1,
      ),
      surfaces: surfaces,
    );
    });
  }

  Widget _buildMonthlyNx7CalendarView({
    required StatsInsightsState state,
    required AmountMaskState maskState,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required String currencyPrefix,
    required bool expandedScale,
  }) {
    return Builder(builder: (BuildContext context) {
    final MonthlyCalendarGridSpec grid = state.monthlyGridSpec;
    final List<String> weekHeaders = context.isEn ? const <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'] : const <String>['一', '二', '三', '四', '五', '六', '日'];

    if (expandedScale) {
      final List<MonthlyCalendarCellSpec> realDays = <MonthlyCalendarCellSpec>[
        for (final MonthlyCalendarCellSpec cell in grid.cells)
          if (!cell.isPlaceholder && cell.isoDateText != null) cell,
      ];
      return Column(
        key: const ValueKey<String>('calendar_monthly_nx7_grid'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int rowStart = 0; rowStart < realDays.length; rowStart += 6) ...<
              Widget>[
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                for (int idx = rowStart;
                    idx < rowStart + 6 && idx < realDays.length;
                    idx++)
                  _buildTappableMonthlyDayCard(
                    cell: realDays[idx],
                    semantic: semantic,
                    surfaces: surfaces,
                    currencyPrefix: currencyPrefix,
                  ),
              ],
            ),
            if (rowStart + 6 < realDays.length) const SizedBox(height: 8.0),
          ],
        ],
      );
    }

    return Column(
      key: const ValueKey<String>('calendar_monthly_nx7_grid'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            for (final String w in weekHeaders)
              Expanded(
                child: Center(
                  child: Text(
                    w,
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w700,
                      color: surfaces.mutedInk,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6.0),
        for (int row = 0; row < grid.rowCount; row++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4.0),
            child: Row(
              children: <Widget>[
                for (int col = 0; col < 7; col++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1.5),
                      child: _buildSevenColumnGridCell(
                        cell: grid.cells[row * 7 + col],
                        maskState: maskState,
                        semantic: semantic,
                        surfaces: surfaces,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
    });
  }

  Widget _buildSevenColumnGridCell({
    required MonthlyCalendarCellSpec cell,
    required AmountMaskState maskState,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return Builder(builder: (BuildContext context) {
    if (cell.isPlaceholder || cell.isoDateText == null) {
      return ExcludeSemantics(
        child: SizedBox(
          key: ValueKey<String>('calendar_placeholder_slot_${cell.slotIndex}'),
          height: 52.0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: surfaces.insetSurface,
              borderRadius: BorderRadius.circular(8.0),
            ),
          ),
        ),
      );
    }

    final bool hasExpense = !cell.expense.isZero;
    final bool hasIncome = !cell.income.isZero;
    final bool showCellMoney = hasExpense || hasIncome;
    final bool isIncomeCell = !hasExpense && hasIncome;
    final DecimalMoney cellMoney = hasExpense ? cell.expense : cell.income;
    final String compactMoneyText = showCellMoney
        ? formatCompactCalendarCellAmount(
            cellMoney,
            isIncome: isIncomeCell,
            hideAmounts: maskState.hideAmounts,
            english: context.isEn,
          )
        : '';

    // 【工程约束 / 防误报】P2-PRIV-01：当 hideAmounts == true 时，日历格底色与脱敏占位符文字色
    // 100% 退回中性灰（surfaces.subtleRowSurface / surfaces.mutedInk），消除红绿极性侧信道泄漏。
    return Material(
      color: (!maskState.hideAmounts && cell.hasActivity)
          ? semantic.focusBlue.tintSurface
          : surfaces.subtleRowSurface,
      borderRadius: BorderRadius.circular(8.0),
      child: InkWell(
        key: ValueKey<String>('calendar_day_cell_${cell.isoDateText}'),
        borderRadius: BorderRadius.circular(8.0),
        onTap: () => cubit.openCalendarDayDrawer(cell.isoDateText!),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44.0, minHeight: 52.0),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2.5, vertical: 4.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  '${cell.dayOfMonth}',
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                    fontFeatures: HigTextStyles.tabularFigureFeatures,
                  ),
                ),
                if (showCellMoney) ...<Widget>[
                  const SizedBox(height: 2.0),
                  Semantics(
                    label: maskState.hideAmounts
                        ? (context.isEn ? AmountPrivacyMasker.hiddenSemanticsEn : AmountPrivacyMasker.hiddenSemanticsZh)
                        : compactMoneyText,
                    excludeSemantics: true,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        compactMoneyText,
                        key: ValueKey<String>(
                          'calendar_cell_amount_${cell.isoDateText}',
                        ),
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.clip,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: maskState.hideAmounts
                              ? surfaces.mutedInk
                              : (isIncomeCell
                                  ? semantic.positiveInflow.foreground
                                  : semantic.negativeOutflow.foreground),
                          fontFeatures: HigTextStyles.tabularFigureFeatures,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    });
  }

  Widget _buildTappableMonthlyDayCard({
    required MonthlyCalendarCellSpec cell,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required String currencyPrefix,
  }) {
    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        return Material(
          color: (!maskState.hideAmounts && cell.hasActivity)
              ? semantic.focusBlue.tintSurface
              : surfaces.subtleRowSurface,
      borderRadius: BorderRadius.circular(10.0),
      child: InkWell(
        key: ValueKey<String>('calendar_day_cell_${cell.isoDateText}'),
        borderRadius: BorderRadius.circular(10.0),
        onTap: () => cubit.openCalendarDayDrawer(cell.isoDateText!),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 96.0, minHeight: 52.0),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  context.tr('${cell.dayOfMonth}日', '${cell.dayOfMonth}'),
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                if (!cell.expense.isZero)
                  SensitiveAmountText(
                    money: cell.expense,
                    currencyPrefix: currencyPrefix,
                    style: TextStyle(
                      fontSize: 11.0,
                      color: maskState.hideAmounts
                          ? surfaces.mutedInk
                          : semantic.negativeOutflow.foreground,
                    ),
                  ),
                if (!cell.income.isZero)
                  SensitiveAmountText(
                    money: cell.income,
                    currencyPrefix: currencyPrefix,
                    style: TextStyle(
                      fontSize: 11.0,
                      color: maskState.hideAmounts
                          ? surfaces.mutedInk
                          : semantic.positiveInflow.foreground,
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

  Widget _buildAggregatedMonthOrYearList({
    required List<IncomeExpenseCalendarItemDto> items,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required String currencyPrefix,
  }) {
    return Builder(builder: (BuildContext context) {
    if (items.isEmpty) {
      return HigModuleEmptyStateCard(
        title: context.tr('所选时间区间暂无收支日历汇总记录', 'No Calendar Summary in Range'),
        subtitle: context.tr('调整统计账期或新增入账流水后自动汇总', 'Adjust the period or record new entries to see totals'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final IncomeExpenseCalendarItemDto item in items)
          Padding(
            key: ValueKey<String>('calendar_agg_item_${item.period}'),
            padding: const EdgeInsets.only(bottom: 8.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: surfaces.subtleRowSurface,
                borderRadius: BorderRadius.circular(10.0),
                border: Border.all(color: surfaces.cardDivider),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 10.0,
                  runSpacing: 6.0,
                  children: <Widget>[
                    Text(
                      item.period,
                      style: TextStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w700,
                        color: surfaces.primaryInk,
                      ),
                    ),
                    Wrap(
                      spacing: 12.0,
                      runSpacing: 4.0,
                      children: <Widget>[
                        SensitiveAmountText(
                          money: item.income,
                          currencyPrefix: currencyPrefix,
                          forcePlusSign: true,
                          style: TextStyle(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w600,
                            color: semantic.positiveInflow.foreground,
                          ),
                        ),
                        SensitiveAmountText(
                          money: item.expense,
                          currencyPrefix: currencyPrefix,
                          style: TextStyle(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w600,
                            color: semantic.negativeOutflow.foreground,
                          ),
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
    });
  }

  // ===========================================================================
  // View 6.2：全量多维深度洞察、借贷与单据汇总、分组净值走势、单户走势、信用卡概览与理财收益
  // ===========================================================================

  Widget _buildView62DeepInsights({
    required BuildContext context,
    required StatsInsightsState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final List<Color> palette = resolveInsights58ChartPalette(semantic);
    final String sym = state.currencySymbol;
    final AmountMaskState maskState = context.watch<AmountMaskCubit>().state;

    EnabledAccountOptionDto? selectedTrendAccount;
    for (final EnabledAccountOptionDto acct in state.groupAccounts) {
      if (acct.accountId == state.selectedTrendAccountId) {
        selectedTrendAccount = acct;
        break;
      }
    }

    return Column(
      key: const ValueKey<String>('view_6_2_deep_insights_root'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // 1. 八维深度排行榜与期间对比工作台
        _buildCardShell(
          surfaces: surfaces,
          title: context.tr('多维收支排行与期间对比', 'Multi-Dimension Rankings & Comparison'),
          subtitle: context.tr('点击任意条目即可查看对应流水明细', 'Tap any row to drill down into matching entries'),
          phase: state.deepInsightsPhase,
          errorMessage: state.deepInsightsError,
          onRetry: cubit.refreshAllInsights,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: <Widget>[
                  for (final InsightsRankingDimension dim
                      in InsightsRankingDimension.values)
                    HigActionChip(
                      key: ValueKey<String>('deep_dim_chip_${dim.name}'),
                      label: dim.labelForLocale(context.languageCode),
                      selected: state.activeDimension == dim,
                      onTap: () => cubit.switchRankingDimension(dim),
                    ),
                ],
              ),
              const SizedBox(height: 10.0),
              _buildActiveDimensionWorkbench(
                state: state,
                palette: palette,
                semantic: semantic,
                surfaces: surfaces,
                currencyPrefix: sym,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12.0),

        // 2. 借贷总览与单据汇总看板
        _buildCardShell(
          surfaces: surfaces,
          title: context.tr('借贷与报销汇总', 'Loans & Expense Claims'),
          subtitle: context.tr('汇总待收回借款、待偿还欠款、待报销金额及逾期提醒', 'Track receivables, payables, pending claims, and overdue alerts'),
          phase: state.deepInsightsPhase,
          errorMessage: state.deepInsightsError,
          onRetry: cubit.refreshAllInsights,
          child: _buildDualSourceBoardContent(
            state: state,
            semantic: semantic,
            surfaces: surfaces,
            compact: false,
          ),
        ),
        const SizedBox(height: 12.0),

        // 3. 分组资产负债净值、四类账户结构与净资产走势
        _buildCardShell(
          surfaces: surfaces,
          title: context.tr('资产负债净值与历史走势', 'Net Worth & Historical Trend'),
          subtitle: context.tr('基于每日余额快照（近 12 个月 / 近 5 年）与账户类型分布', 'Daily balance snapshots (12 months / 5 years) & account breakdown'),
          phase: state.assetsPhase,
          errorMessage: state.assetsError,
          onRetry: cubit.refreshAllInsights,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildEqualMetricGrid(
                tiles: <Widget>[
                  _buildMetricTile(
                    label: context.tr('总资产', 'Total Assets'),
                    money: state.groupAssetsLiabilities.totalAssets,
                    prefix: sym,
                    accentColor: semantic.positiveInflow.foreground,
                    surfaces: surfaces,
                  ),
                  _buildMetricTile(
                    label: context.tr('总负债', 'Total Liabilities'),
                    money: state.groupAssetsLiabilities.totalLiabilities,
                    prefix: sym,
                    accentColor: semantic.negativeOutflow.foreground,
                    surfaces: surfaces,
                  ),
                  _buildMetricTile(
                    label: context.tr('净资产', 'Net Worth'),
                    money: state.groupAssetsLiabilities.netAssets,
                    prefix: sym,
                    accentColor: semantic.focusBlue.foreground,
                    surfaces: surfaces,
                  ),
                ],
              ),
              const SizedBox(height: 10.0),
              Wrap(
                spacing: 16.0,
                runSpacing: 14.0,
                alignment: WrapAlignment.spaceEvenly,
                children: <Widget>[
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      BalancedCjkLabel(
                        context.tr('资产构成', 'Asset Breakdown'),
                        key: const ValueKey<String>(
                          'insights_assets_donut_heading',
                        ),
                        style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w700,
                          color: surfaces.primaryInk,
                        ),
                      ),
                      const SizedBox(height: 6.0),
                      InsightsDonutChart(
                        title: context.tr('资产构成', 'Asset Breakdown'),
                        size: 120.0,
                        slices: <DonutSliceSpec>[
                          for (int i = 0;
                              i < state.groupTotalAssetsPie.length;
                              i++)
                            DonutSliceSpec(
                              label: state.groupTotalAssetsPie[i].name,
                              rawRatio: (state.groupTotalAssetsPie[i].percent
                                          .toDouble() /
                                      100.0)
                                  .clamp(0.0, 1.0),
                              color: palette[i % palette.length],
                            ),
                        ],
                      ),
                    ],
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      BalancedCjkLabel(
                        context.tr('负债构成', 'Liability Breakdown'),
                        key: const ValueKey<String>(
                          'insights_liabilities_donut_heading',
                        ),
                        style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w700,
                          color: surfaces.primaryInk,
                        ),
                      ),
                      const SizedBox(height: 6.0),
                      InsightsDonutChart(
                        title: context.tr('负债构成', 'Liability Breakdown'),
                        size: 120.0,
                        slices: <DonutSliceSpec>[
                          for (int i = 0;
                              i < state.groupTotalLiabilitiesPie.length;
                              i++)
                            DonutSliceSpec(
                              label: state.groupTotalLiabilitiesPie[i].name,
                              rawRatio: (state
                                          .groupTotalLiabilitiesPie[i]
                                          .percent
                                          .toDouble() /
                                      100.0)
                                  .clamp(0.0, 1.0),
                              color: palette[(i + 3) % palette.length],
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              if (state.assetsByAccountType.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12.0),
                Padding(
                  key: const ValueKey<String>(
                    'insights_assets_breakdown_header_row',
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10.0,
                    vertical: 4.0,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8.0,
                    runSpacing: 4.0,
                    children: <Widget>[
                      Text(
                        context.tr('账户类型', 'Account Type'),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: surfaces.mutedInk,
                        ),
                      ),
                      Wrap(
                        spacing: 16.0,
                        children: <Widget>[
                          Text(
                            context.tr('资产', 'Assets'),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: semantic.positiveInflow.foreground,
                            ),
                          ),
                          Text(
                            context.tr('负债', 'Liabilities'),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: semantic.negativeOutflow.foreground,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                for (final AccountTypeAssetsItemDto item
                    in state.assetsByAccountType)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6.0),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: surfaces.subtleRowSurface,
                        borderRadius: BorderRadius.circular(10.0),
                        border: Border.all(color: surfaces.cardDivider),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(10.0),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 8.0,
                          runSpacing: 4.0,
                          children: <Widget>[
                            Text(
                              context.tr('${item.accountTypeName} (${item.accountCount}户)', '${context.trMsg(item.accountTypeName)} (${item.accountCount})'),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: surfaces.primaryInk,
                              ),
                            ),
                            Wrap(
                              spacing: 10.0,
                              children: <Widget>[
                                SensitiveAmountText(
                                  money: item.assets,
                                  currencyPrefix: sym,
                                  style: TextStyle(
                                    fontSize: 12.0,
                                    color: semantic.positiveInflow.foreground,
                                  ),
                                ),
                                SensitiveAmountText(
                                  money: item.liabilities,
                                  currencyPrefix: sym,
                                  style: TextStyle(
                                    fontSize: 12.0,
                                    color: semantic.negativeOutflow.foreground,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 10.0),
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: <Widget>[
                  HigActionChip(
                    key: const ValueKey<String>('net_assets_period_3_btn'),
                    label: context.tr('近 12 个月', 'Last 12 Months'),
                    selected: state.netAssetsPeriodType == 3,
                    onTap: () => cubit.switchNetAssetsPeriodType(3),
                  ),
                  HigActionChip(
                    key: const ValueKey<String>('net_assets_period_4_btn'),
                    label: context.tr('近 5 年', 'Last 5 Years'),
                    selected: state.netAssetsPeriodType == 4,
                    onTap: () => cubit.switchNetAssetsPeriodType(4),
                  ),
                ],
              ),
              const SizedBox(height: 8.0),
              InsightsLineTrendChart(
                title: context.tr('净资产历史走势', 'Net Worth Trend'),
                primarySeries: state.netAssetsTrend,
                primaryLabel: context.tr('净资产', 'Net Worth'),
                primaryColor: semantic.focusBlue.foreground,
                currencyPrefix: sym,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12.0),

        // 4. 单账户历史余额走势（#28 空账户短路零发包；多账户采用 FbPickerSummaryRow 可搜索选择器！）
        DecoratedBox(
          key: const ValueKey<String>('account_balance_trend_card'),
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
                BalancedCjkLabel(
                  context.tr('单账户余额走势', 'Single-Account Balance Trend'),
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 8.0),
                if (state.groupAccounts.isEmpty)
                  HigModuleEmptyStateCard(
                    key: const ValueKey<String>('account_trend_empty_accounts_card'),
                    title: context.tr('当前分组暂无资金账户', 'No Accounts in Group'),
                    subtitle: context.tr('新建或启用资金账户后即可查看单户余额历史曲线', 'Create or enable an account to view its historical balance curve'),
                  )
                else ...<Widget>[
                  FbPickerSummaryRow(
                    rowKey: const ValueKey<String>('account_trend_picker_row'),
                    leadingIcon: Icons.account_balance_wallet_outlined,
                    leadingWidget: selectedTrendAccount == null
                        ? null
                        : FbAccountBrandAvatar(
                            icon: selectedTrendAccount.icon,
                            accountName: selectedTrendAccount.accountName,
                            cardNo: selectedTrendAccount.cardNo,
                            accountTypeCode:
                                selectedTrendAccount.accountType.code,
                          ),
                    label: context.tr('资金账户', 'Account'),
                    summaryText: selectedTrendAccount != null
                        ? '${selectedTrendAccount.accountName} · ${FbCurrencyDisplayHelper.formatLocalizedNameOnly(selectedTrendAccount.currencyCode, languageCode: context.languageCode)}'
                        : context.tr('请选择账户', 'Select account'),
                    isPlaceholder: selectedTrendAccount == null,
                    isHighlighted: selectedTrendAccount != null,
                    onTap: () => _openTrendAccountPicker(
                      context: context,
                      accounts: state.groupAccounts,
                      selectedId: state.selectedTrendAccountId,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: <Widget>[
                      HigActionChip(
                        key: const ValueKey<String>(
                          'account_trend_period_3_btn',
                        ),
                        label: context.tr('近12月', '12M'),
                        selected: state.accountTrendPeriodType == 3,
                        onTap: () => cubit.selectAccountForBalanceTrend(
                          periodType: 3,
                        ),
                      ),
                      HigActionChip(
                        key: const ValueKey<String>(
                          'account_trend_period_4_btn',
                        ),
                        label: context.tr('近5年', '5Y'),
                        selected: state.accountTrendPeriodType == 4,
                        onTap: () => cubit.selectAccountForBalanceTrend(
                          periodType: 4,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10.0),
                  if (state.accountTrendPhase ==
                      ModuleLoadPhase.loadingSkeleton)
                    HigDecoupledPulseSkeleton(
                      statusLabel: context.tr('正在同步统计洞察数据...', 'Syncing insights...'),
                      placeholderBarCount: 2,
                    )
                  else if (state.accountTrendPhase ==
                      ModuleLoadPhase.partialError)
                    HigModuleInlineRetryCard(
                      title: context.tr('单户走势加载失败', 'Failed to Load Account Trend'),
                      message: context.trMsg(state.accountTrendError ?? '单户余额走势加载失败'),
                      onRetry: () => cubit.selectAccountForBalanceTrend(),
                    )
                  else
                    InsightsLineTrendChart(
                      title: context.tr('单账户余额走势', 'Account Balance Trend'),
                      primarySeries: state.accountBalanceTrend,
                      primaryLabel: context.tr('账户余额', 'Balance'),
                      primaryColor: semantic.orderIndigo.foreground,
                      currencyPrefix: sym,
                    ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12.0),

        // 5. 信用卡额度与使用率概览（#26 getCreditCardOverview）
        _buildCardShell(
          surfaces: surfaces,
          title: context.tr('信用卡额度与使用率概览', 'Credit Card Utilization'),
          subtitle: context.tr('信用卡总额度、待还金额、可用额度与额度使用率', 'Total credit limit, used balance, available credit, and utilization'),
          phase: state.assetsPhase,
          errorMessage: state.assetsError,
          onRetry: cubit.refreshAllInsights,
          child: state.creditCardOverviews.isEmpty
              ? HigModuleEmptyStateCard(
                  title: context.tr('当前分组暂无信用账户', 'No Credit Accounts in Group'),
                  subtitle: context.tr('调整统计账期或新增入账流水后自动汇总', 'Add a credit card account to track credit limits and utilization'),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (final CreditCardOverviewItemDto cc
                        in state.creditCardOverviews)
                      Padding(
                        key: ValueKey<String>(
                          'credit_card_overview_${cc.accountId}',
                        ),
                        padding: const EdgeInsets.only(bottom: 10.0),
                        child: _buildCreditCardTile(
                          cc: cc,
                          maskState: maskState,
                          semantic: semantic,
                          surfaces: surfaces,
                          currencyPrefix: sym,
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12.0),

        // 6. 理财收益专项统计卡（#20 getFinanceProfit —— 显式声明按单据创建日期统计！）
        DecoratedBox(
          key: const ValueKey<String>('finance_profit_card_root'),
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
                BalancedCjkLabel(
                  context.tr('理财收益统计', 'Investment Returns'),
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 4.0),
                Text(
                  context.tr('统计说明：按单据创建日期统计（而非单笔交易发生日期）', 'Note: Aggregated by entry creation date rather than trade date'),
                  key: const ValueKey<String>(
                    'finance_profit_submit_time_subtitle',
                  ),
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    color: semantic.pendingAmber.foreground,
                  ),
                ),
                const SizedBox(height: 10.0),
                if (state.deepInsightsPhase == ModuleLoadPhase.loadingSkeleton)
                  HigDecoupledPulseSkeleton(
                    statusLabel: context.tr('正在同步统计洞察数据...', 'Syncing insights...'),
                    placeholderBarCount: 2,
                  )
                else if (state.financeProfits.isEmpty)
                  HigModuleEmptyStateCard(
                    title: context.tr('当前日期区间内暂无理财收益记录', 'No Investment Returns in Range'),
                    subtitle: context.tr('调整统计账期或新增入账流水后自动汇总', 'Adjust the period or record new entries to see totals'),
                  )
                else
                  for (final FinanceProfitItemDto fp in state.financeProfits)
                    Padding(
                      key: ValueKey<String>('finance_profit_row_${fp.orderId}'),
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: surfaces.subtleRowSurface,
                          borderRadius: BorderRadius.circular(10.0),
                          border: Border.all(color: surfaces.cardDivider),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(10.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                spacing: 8.0,
                                runSpacing: 4.0,
                                children: <Widget>[
                                  Text(
                                    fp.title,
                                    style: TextStyle(
                                      fontSize: 13.0,
                                      fontWeight: FontWeight.w700,
                                      color: surfaces.primaryInk,
                                    ),
                                  ),
                                  Wrap(
                                    spacing: 8.0,
                                    children: <Widget>[
                                      SensitiveAmountText(
                                        money: fp.profit,
                                        currencyPrefix: sym,
                                        forcePlusSign: fp.profit.isPositive,
                                        style: TextStyle(
                                          fontSize: 13.0,
                                          fontWeight: FontWeight.w700,
                                          color: fp.profit.isNegative
                                              ? semantic
                                                  .negativeOutflow.foreground
                                              : semantic
                                                  .positiveInflow.foreground,
                                        ),
                                      ),
                                      SensitivePercentageText(
                                        percent: fp.profitRate,
                                        signed: true,
                                        style: TextStyle(
                                          fontSize: 12.0,
                                          fontWeight: FontWeight.w600,
                                          color: surfaces.mutedInk,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4.0),
                              _buildEqualMetricGrid(
                                tiles: <Widget>[
                                  _buildMetricTile(
                                    label: context.tr('投入本金', 'Principal'),
                                    money: fp.outAmount,
                                    prefix: sym,
                                    accentColor: surfaces.secondaryInk,
                                    surfaces: surfaces,
                                  ),
                                  _buildMetricTile(
                                    label: context.tr('回收金额', 'Returned'),
                                    money: fp.inAmount,
                                    prefix: sym,
                                    accentColor: surfaces.secondaryInk,
                                    surfaces: surfaces,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveDimensionWorkbench({
    required StatsInsightsState state,
    required List<Color> palette,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required String currencyPrefix,
  }) {
    return Builder(builder: (BuildContext context) {
    switch (state.activeDimension) {
      case InsightsRankingDimension.category:
        final List<FortunePieItemDto> list = state.activeCategories;
        if (list.isEmpty) {
          return HigModuleEmptyStateCard(
            title: context.tr('暂无分类排行数据', 'No Category Rankings'),
            subtitle: context.tr('调整统计账期或新增入账流水后自动汇总', 'Adjust the period or record new entries to see totals'),
          );
        }
        return Column(
          children: <Widget>[
            for (int i = 0; i < list.length; i++)
              InsightsPenetrationBarRow(
                rowKey: ValueKey<String>('deep_category_row_$i'),
                label: list[i].name,
                amount: list[i].value,
                percent: list[i].percent,
                rawRatio:
                    (list[i].percent.toDouble() / 100.0).clamp(0.0, 1.0),
                accentColor: palette[i % palette.length],
                currencyPrefix: currencyPrefix,
                onPenetrateTap: () => cubit.penetrateCategory(
                  list[i],
                  isIncome: state.isIncomeDirection,
                ),
              ),
          ],
        );

      case InsightsRankingDimension.tag:
        final List<FortuneBarItemDto> list = state.activeTags;
        if (list.isEmpty) {
          return HigModuleEmptyStateCard(
            title: context.tr('暂无标签排行数据', 'No Tag Rankings'),
            subtitle: context.tr('调整统计账期或新增入账流水后自动汇总', 'Adjust the period or record new entries to see totals'),
          );
        }
        final DecimalMoney maxV = list.fold<DecimalMoney>(
          DecimalMoney.zero,
          (DecimalMoney m, FortuneBarItemDto e) =>
              e.value.abs().compareTo(m) > 0 ? e.value.abs() : m,
        );
        return Column(
          children: <Widget>[
            for (int i = 0; i < list.length; i++)
              InsightsPenetrationBarRow(
                rowKey: ValueKey<String>('deep_tag_row_$i'),
                label: list[i].name,
                amount: list[i].value,
                rawRatio: maxV.isZero
                    ? 0.0
                    : (list[i].value.abs().value.toDouble() /
                        maxV.value.toDouble()),
                accentColor: palette[(i + 1) % palette.length],
                currencyPrefix: currencyPrefix,
                onPenetrateTap: () => cubit.penetrateTag(
                  list[i],
                  isIncome: state.isIncomeDirection,
                ),
              ),
          ],
        );

      case InsightsRankingDimension.payee:
        final List<FortunePieItemDto> list = state.activePayees;
        if (list.isEmpty) {
          return HigModuleEmptyStateCard(
            title: context.tr('暂无交易对象排行数据', 'No Payee Rankings'),
            subtitle: context.tr('调整统计账期或新增入账流水后自动汇总', 'Adjust the period or record new entries to see totals'),
          );
        }
        return Column(
          children: <Widget>[
            for (int i = 0; i < list.length; i++)
              InsightsPenetrationBarRow(
                rowKey: ValueKey<String>('deep_payee_row_$i'),
                label: list[i].name,
                amount: list[i].value,
                percent: list[i].percent,
                rawRatio:
                    (list[i].percent.toDouble() / 100.0).clamp(0.0, 1.0),
                accentColor: palette[(i + 2) % palette.length],
                currencyPrefix: currencyPrefix,
                onPenetrateTap: () => cubit.penetratePayee(
                  list[i],
                  isIncome: state.isIncomeDirection,
                ),
              ),
          ],
        );

      case InsightsRankingDimension.member:
        final List<FortuneBarItemDto> list = state.memberInclude;
        if (list.isEmpty) {
          return HigModuleEmptyStateCard(
            title: context.tr('暂无成员统计数据', 'No Member Data'),
            subtitle: context.tr('调整统计账期或新增入账流水后自动汇总', 'Adjust the period or record new entries to see totals'),
          );
        }
        final DecimalMoney maxV = list.fold<DecimalMoney>(
          DecimalMoney.zero,
          (DecimalMoney m, FortuneBarItemDto e) =>
              e.value.abs().compareTo(m) > 0 ? e.value.abs() : m,
        );
        return Column(
          children: <Widget>[
            for (int i = 0; i < list.length; i++)
              InsightsPenetrationBarRow(
                rowKey: ValueKey<String>('deep_member_row_$i'),
                label: list[i].name,
                amount: list[i].value,
                rawRatio: maxV.isZero
                    ? 0.0
                    : (list[i].value.abs().value.toDouble() /
                        maxV.value.toDouble()),
                accentColor: palette[(i + 3) % palette.length],
                currencyPrefix: currencyPrefix,
                onPenetrateTap: () => cubit.penetrateMember(list[i]),
              ),
          ],
        );

      case InsightsRankingDimension.account:
        final List<AccountIncludeItemDto> list = state.accountInclude;
        if (list.isEmpty) {
          return HigModuleEmptyStateCard(
            title: context.tr('暂无账户贡献统计数据', 'No Account Data'),
            subtitle: context.tr('调整统计账期或新增入账流水后自动汇总', 'Adjust the period or record new entries to see totals'),
          );
        }
        return Column(
          children: <Widget>[
            for (int i = 0; i < list.length; i++)
              InsightsPenetrationBarRow(
                rowKey: ValueKey<String>(
                  'deep_account_row_${list[i].accountId}',
                ),
                label: list[i].accountName,
                amount: list[i].amount,
                percent: list[i].percent,
                rawRatio:
                    (list[i].percent.toDouble() / 100.0).clamp(0.0, 1.0),
                accentColor: palette[(i + 4) % palette.length],
                currencyPrefix: currencyPrefix,
                onPenetrateTap: () => cubit.penetrateAccount(list[i]),
              ),
          ],
        );

      case InsightsRankingDimension.billType:
        final List<BillTypeDistributionItemDto> list =
            state.billTypeDistribution;
        if (list.isEmpty) {
          return HigModuleEmptyStateCard(
            title: context.tr('暂无账单类型分布数据', 'No Bill Type Data'),
            subtitle: context.tr('调整统计账期或新增入账流水后自动汇总', 'Adjust the period or record new entries to see totals'),
          );
        }
        return Column(
          children: <Widget>[
            for (int i = 0; i < list.length; i++)
              InsightsPenetrationBarRow(
                rowKey:
                    ValueKey<String>('deep_billtype_row_${list[i].billType}'),
                label: list[i].name,
                amount: list[i].value,
                percent: list[i].percent,
                rawRatio:
                    (list[i].percent.toDouble() / 100.0).clamp(0.0, 1.0),
                accentColor: palette[(i + 5) % palette.length],
                currencyPrefix: currencyPrefix,
                onPenetrateTap: () => cubit.penetrateBillType(list[i]),
              ),
          ],
        );

      case InsightsRankingDimension.billRank:
        final List<FortuneBarItemDto> list = state.billRank;
        if (list.isEmpty) {
          return HigModuleEmptyStateCard(
            title: context.tr('暂无大额单笔排行数据', 'No Top Single Bills'),
            subtitle: context.tr('调整统计账期或新增入账流水后自动汇总', 'Adjust the period or record new entries to see totals'),
          );
        }
        final DecimalMoney maxV = list.fold<DecimalMoney>(
          DecimalMoney.zero,
          (DecimalMoney m, FortuneBarItemDto e) =>
              e.value.abs().compareTo(m) > 0 ? e.value.abs() : m,
        );
        return Column(
          children: <Widget>[
            for (int i = 0; i < list.length; i++)
              InsightsPenetrationBarRow(
                rowKey: ValueKey<String>('deep_billrank_row_$i'),
                label: context.tr('第 ${i + 1} 名 · ${list[i].name}', '#${i + 1} · ${list[i].name}'),
                amount: list[i].value,
                rawRatio: maxV.isZero
                    ? 0.0
                    : (list[i].value.abs().value.toDouble() /
                        maxV.value.toDouble()),
                accentColor: semantic.pendingAmber.foreground,
                currencyPrefix: currencyPrefix,
                onPenetrateTap: () => cubit.penetrateBillRankItem(list[i]),
              ),
          ],
        );

      case InsightsRankingDimension.periodCompare:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('compare_type_month_btn'),
                  label: context.tr('按月对比', 'Monthly Compare'),
                  selected: state.compareType == 1,
                  onTap: () => cubit.switchCompareType(1),
                ),
                HigActionChip(
                  key: const ValueKey<String>('compare_type_year_btn'),
                  label: context.tr('按年对比', 'Yearly Compare'),
                  selected: state.compareType == 2,
                  onTap: () => cubit.switchCompareType(2),
                ),
              ],
            ),
            const SizedBox(height: 10.0),
            if (state.billCompare.isEmpty)
              HigModuleEmptyStateCard(
                title: context.tr('暂无多期间对比数据', 'No Multi-Period Comparison Data'),
                subtitle: context.tr('调整统计账期或新增入账流水后自动汇总', 'Adjust the period or record new entries to see totals'),
              )
            else
              for (final BillCompareItemDto cmp in state.billCompare)
                Padding(
                  key: ValueKey<String>('bill_compare_row_${cmp.name}'),
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: surfaces.subtleRowSurface,
                      borderRadius: BorderRadius.circular(10.0),
                      border: Border.all(color: surfaces.cardDivider),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(10.0),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 10.0,
                        runSpacing: 6.0,
                        children: <Widget>[
                          Text(
                            cmp.name,
                            style: TextStyle(
                              fontSize: 13.0,
                              fontWeight: FontWeight.w700,
                              color: surfaces.primaryInk,
                            ),
                          ),
                          Wrap(
                            spacing: 12.0,
                            runSpacing: 4.0,
                            children: <Widget>[
                              SensitiveAmountText(
                                money: cmp.income,
                                currencyPrefix: currencyPrefix,
                                forcePlusSign: true,
                                style: TextStyle(
                                  fontSize: 12.0,
                                  color: semantic.positiveInflow.foreground,
                                ),
                              ),
                              SensitiveAmountText(
                                money: cmp.expense,
                                currencyPrefix: currencyPrefix,
                                style: TextStyle(
                                  fontSize: 12.0,
                                  color: semantic.negativeOutflow.foreground,
                                ),
                              ),
                              SensitiveAmountText(
                                money: cmp.surplus,
                                currencyPrefix: currencyPrefix,
                                style: TextStyle(
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w700,
                                  color: semantic.focusBlue.foreground,
                                ),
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
    });
  }

  Widget _buildDualSourceBoardContent({
    required StatsInsightsState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool compact,
  }) {
    return Builder(builder: (BuildContext context) {
    final String sym = state.currencySymbol;
    final LoanOverviewDto loan = state.loanOverview;
    final FinanceOrderV2SummaryDto? ord = state.orderV2Summary;

    return Column(
      key: compact
          ? const ValueKey<String>('main_card_dual_source_board')
          : const ValueKey<String>('dual_source_loan_order_board'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildEqualMetricGrid(
          tiles: <Widget>[
            _buildMetricTile(
              label: context.tr('应收借出 (${loan.receivableCount}笔)', 'Receivable (${loan.receivableCount})'),
              money: loan.totalReceivable,
              prefix: sym,
              accentColor: semantic.positiveInflow.foreground,
              surfaces: surfaces,
            ),
            _buildMetricTile(
              label: context.tr('应付借入 (${loan.payableCount}笔)', 'Payable (${loan.payableCount})'),
              money: loan.totalPayable,
              prefix: sym,
              accentColor: semantic.negativeOutflow.foreground,
              surfaces: surfaces,
            ),
            if (ord != null)
              _buildMetricTile(
                label: context.tr('待报销单据 (${ord.reimbursementCount}单)', 'Pending Claims (${ord.reimbursementCount})'),
                money: ord.reimbursementMoney,
                prefix: sym,
                accentColor: semantic.orderIndigo.foreground,
                surfaces: surfaces,
              ),
          ],
        ),
        if (ord != null) ...<Widget>[
          const SizedBox(height: 8.0),
          _buildEqualMetricGrid(
            tiles: <Widget>[
              _buildMetricTile(
                label: context.tr('逾期应收', 'Overdue Recv.'),
                money: ord.overdueReceivableMoney,
                prefix: sym,
                accentColor: semantic.dangerCrimson.foreground,
                surfaces: surfaces,
              ),
              _buildMetricTile(
                label: context.tr('逾期应付', 'Overdue Pay.'),
                money: ord.overduePayableMoney,
                prefix: sym,
                accentColor: semantic.dangerCrimson.foreground,
                surfaces: surfaces,
              ),
              _buildMetricTile(
                label: context.tr('逾期待报销', 'Overdue Claims'),
                money: ord.overdueReimbursementMoney,
                prefix: sym,
                accentColor: semantic.dangerCrimson.foreground,
                surfaces: surfaces,
              ),
            ],
          ),
        ],
        if (state.hasDualSourceGovernanceWarning) ...<Widget>[
          const SizedBox(height: 8.0),
          DecoratedBox(
            decoration: BoxDecoration(
              color: semantic.pendingAmber.tintSurface,
              borderRadius: BorderRadius.circular(10.0),
              border: Border.all(color: semantic.pendingAmber.foreground),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10.0),
              child: Text(
                context.tr('历史单据核对提示：待核对单据 ${loan.reviewRequiredCount > 0 ? loan.reviewRequiredCount : (ord?.reviewRequiredCount ?? 0)} 单 · 待关联历史流水 ${loan.orphanLegacyBillCount > 0 ? loan.orphanLegacyBillCount : (ord?.orphanLegacyBillCount ?? 0)} 笔', 'Reconciliation Notice: ${loan.reviewRequiredCount > 0 ? loan.reviewRequiredCount : (ord?.reviewRequiredCount ?? 0)} orders need review · ${loan.orphanLegacyBillCount > 0 ? loan.orphanLegacyBillCount : (ord?.orphanLegacyBillCount ?? 0)} unlinked legacy entries'),
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: semantic.pendingAmber.foreground,
                ),
              ),
            ),
          ),
        ],
        if (!compact && loan.topReceivables.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10.0),
          Text(
            context.tr('应收往来方排行：', 'Top Receivable Counterparties:'),
            style: TextStyle(
              fontSize: 12.0,
              fontWeight: FontWeight.w700,
              color: surfaces.secondaryInk,
            ),
          ),
          const SizedBox(height: 6.0),
          for (final LoanDetailItemDto top in loan.topReceivables)
            Padding(
              padding: const EdgeInsets.only(bottom: 6.0),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8.0,
                children: <Widget>[
                  Text(
                    top.payeeName,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: surfaces.primaryInk,
                    ),
                  ),
                  SensitiveAmountText(
                    money: top.amount,
                    currencyPrefix: sym,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: surfaces.primaryInk,
                    ),
                  ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 8.0),
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          children: <Widget>[
            HigActionChip(
              key: ValueKey<String>(
                compact
                    ? 'main_dual_source_goto_orders_btn'
                    : 'deep_dual_source_goto_orders_btn',
              ),
              label: context.tr('前往报销与借贷单据', 'Open Claims & Loans'),
              leadingIcon: Icons.receipt_long_outlined,
              semanticCard: semantic.orderIndigo,
              onTap: () => cubit.navigateToDualSourceOrders(
                openReconciliationWorkbench:
                    state.hasDualSourceGovernanceWarning,
              ),
            ),
          ],
        ),
      ],
    );
    });
  }

  Widget _buildCreditCardTile({
    required CreditCardOverviewItemDto cc,
    required AmountMaskState maskState,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required String currencyPrefix,
  }) {
    return Builder(builder: (BuildContext context) {
    final BankIconDescriptor? bankDesc = BankIconCatalog.findByIconKey(
          cc.icon,
        ) ??
        BankIconCatalog.inferFromNameOrCardNo(accountName: cc.accountName);
    final double barRatio =
        maskState.masker.neutralizeShareRatio(cc.normalizedUsageRatio);
    final bool highUsage = cc.usageRate >= Decimal.fromInt(80);
    final Color barColor = highUsage
        ? semantic.dangerCrimson.foreground
        : semantic.focusBlue.foreground;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: surfaces.subtleRowSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8.0,
              runSpacing: 4.0,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    FbAccountBrandAvatar(
                      icon: cc.icon,
                      accountName: cc.accountName,
                      accountTypeCode: 2,
                      dimension: 26.0,
                    ),
                    const SizedBox(width: 8.0),
                    Flexible(
                      child: Text(
                        bankDesc != null &&
                                !cc.accountName.contains(bankDesc.shortLabelZh) &&
                                    !cc.accountName.toUpperCase().contains(bankDesc.shortLabelEn.toUpperCase())
                            ? '${bankDesc.shortLabelForLocale(context.languageCode)} · ${cc.accountName}'
                            : cc.accountName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w700,
                          color: surfaces.primaryInk,
                        ),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6.0,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      context.tr('使用率', 'Utilization'),
                      style: TextStyle(fontSize: 11.5, color: surfaces.mutedInk),
                    ),
                    SensitivePercentageText(
                      percent: cc.usageRate,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: maskState.hideAmounts
                            ? surfaces.mutedInk
                            : barColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6.0),
            _buildEqualMetricGrid(
              tiles: <Widget>[
                _buildMetricTile(
                  label: context.tr('已用', 'Used'),
                  money: cc.usedAmount,
                  prefix: currencyPrefix,
                  accentColor: semantic.negativeOutflow.foreground,
                  surfaces: surfaces,
                ),
                _buildMetricTile(
                  label: context.tr('可用', 'Available'),
                  money: cc.available,
                  prefix: currencyPrefix,
                  accentColor: semantic.positiveInflow.foreground,
                  surfaces: surfaces,
                ),
                _buildMetricTile(
                  label: context.tr('额度', 'Limit'),
                  money: cc.creditLimit,
                  prefix: currencyPrefix,
                  accentColor: surfaces.secondaryInk,
                  surfaces: surfaces,
                ),
              ],
            ),
            const SizedBox(height: 8.0),
            ClipRRect(
              borderRadius: BorderRadius.circular(4.0),
              child: SizedBox(
                height: 6.0,
                child: ColoredBox(
                  color: surfaces.insetSurface,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: barRatio,
                      child: ColoredBox(color: barColor),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    });
  }

  Widget _buildCardShell({
    required FortuneSurfacePalette surfaces,
    required String title,
    required String subtitle,
    required ModuleLoadPhase phase,
    required String? errorMessage,
    required VoidCallback onRetry,
    required Widget child,
  }) {
    return Builder(builder: (BuildContext context) {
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
            BalancedCjkLabel(
              title,
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 3.0),
            Text(
              subtitle,
              style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
            ),
            const SizedBox(height: 10.0),
            if (phase == ModuleLoadPhase.loadingSkeleton)
              HigDecoupledPulseSkeleton(statusLabel: context.tr('正在同步统计洞察数据...', 'Syncing insights...'))
            else if (phase == ModuleLoadPhase.partialError)
              HigModuleInlineRetryCard(
                title: context.tr('统计卡片加载失败', 'Failed to Load Card'),
                message: context.trMsg(errorMessage ?? '卡片数据加载失败'),
                onRetry: onRetry,
              )
            else
              child,
          ],
        ),
      ),
    );
    });
  }

  Widget _buildEqualMetricGrid({required List<Widget> tiles}) {
    if (tiles.isEmpty) {
      return const SizedBox.shrink();
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double scale =
            MediaQuery.textScalerOf(context).scale(10.0) / 10.0;
        final bool stackAsHorizontalPairRows =
            scale >= 1.75 || constraints.maxWidth < 250.0;
        if (stackAsHorizontalPairRows || tiles.length == 1) {
          return _MetricGridRowModeScope(
            useFullWidthLabelRightAmountRow: stackAsHorizontalPairRows,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0; i < tiles.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(height: 8.0),
                  tiles[i],
                ],
              ],
            ),
          );
        }
        return _MetricGridRowModeScope(
          useFullWidthLabelRightAmountRow: false,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (int i = 0; i < tiles.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 10.0),
                Expanded(child: tiles[i]),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildMetricTile({
    required String label,
    required DecimalMoney money,
    required String prefix,
    required Color accentColor,
    required FortuneSurfacePalette surfaces,
  }) {
    return Builder(
      builder: (BuildContext context) {
        final bool useLabelRightRow =
            _MetricGridRowModeScope.of(context);
        final Widget scaledSingleLineAmount = FittedBox(
          fit: BoxFit.scaleDown,
          alignment:
              useLabelRightRow ? Alignment.centerRight : Alignment.centerLeft,
          child: SensitiveAmountText(
            money: money,
            currencyPrefix: prefix,
            style: TextStyle(
              fontSize: 15.0,
              fontWeight: FontWeight.w700,
              color: accentColor,
            ),
          ),
        );

        if (useLabelRightRow) {
          return Row(
            children: <Widget>[
              Flexible(
                flex: 4,
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                ),
              ),
              const SizedBox(width: 10.0),
              Expanded(
                flex: 6,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: scaledSingleLineAmount,
                ),
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, color: surfaces.mutedInk),
            ),
            const SizedBox(height: 2.0),
            scaledSingleLineAmount,
          ],
        );
      },
    );
  }
}

/// 洞察主页单一维度构成排行卡（严禁将账户占比与分类占比混排在同一无分隔列表，每次仅展示当前所选维度的 100% 占比排行）。
class _InsightsSingleDimensionPreviewCard extends StatefulWidget {
  const _InsightsSingleDimensionPreviewCard({
    required this.state,
    required this.cubit,
    required this.palette,
    required this.currencyPrefix,
  });

  final StatsInsightsState state;
  final StatsInsightsCubit cubit;
  final List<Color> palette;
  final String currencyPrefix;

  @override
  State<_InsightsSingleDimensionPreviewCard> createState() =>
      _InsightsSingleDimensionPreviewCardState();
}

class _InsightsSingleDimensionPreviewCardState
    extends State<_InsightsSingleDimensionPreviewCard> {
  int _selectedDim = 0; // 0: 按分类, 1: 按账户, 2: 按标签, 3: 按对象

  @override
  Widget build(BuildContext context) {
    final StatsInsightsState state = widget.state;
    final List<Color> palette = widget.palette;
    final String sym = widget.currencyPrefix;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        HigSegmentedControl<int>(
          key: const ValueKey<String>('insights_preview_dim_segmented_bar'),
          selectedValue: _selectedDim,
          onChanged: (int next) => setState(() => _selectedDim = next),
          items: <HigSegmentItem<int>>[
            HigSegmentItem<int>(
              value: 0,
              label: context.tr('按分类', 'By Category'),
              itemKey: const ValueKey<String>('insights_preview_dim_category'),
            ),
            HigSegmentItem<int>(
              value: 1,
              label: context.tr('按账户', 'By Account'),
              itemKey: const ValueKey<String>('insights_preview_dim_account'),
            ),
            HigSegmentItem<int>(
              value: 2,
              label: context.tr('按标签', 'By Tag'),
              itemKey: const ValueKey<String>('insights_preview_dim_tag'),
            ),
            HigSegmentItem<int>(
              value: 3,
              label: context.tr('按对象', 'By Payee'),
              itemKey: const ValueKey<String>('insights_preview_dim_payee'),
            ),
          ],
        ),
        const SizedBox(height: 10.0),
        _buildSingleDimensionList(state: state, palette: palette, sym: sym),
      ],
    );
  }

  Widget _buildSingleDimensionList({
    required StatsInsightsState state,
    required List<Color> palette,
    required String sym,
  }) {
    switch (_selectedDim) {
      case 0:
        final List<FortunePieItemDto> cats = state.activeCategories;
        if (cats.isEmpty) {
          return HigModuleEmptyStateCard(
            title: context.tr('当前账期暂无分类占比记录', 'No Category Breakdown'),
            subtitle: context.tr('调整统计账期或新增入账流水后自动汇总', 'Adjust the period or record new entries to see totals'),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < cats.take(5).length; i++)
              InsightsPenetrationBarRow(
                rowKey: ValueKey<String>('preview_category_row_$i'),
                label: cats[i].name,
                amount: cats[i].value,
                percent: cats[i].percent,
                rawRatio: (cats[i].percent.toDouble() / 100.0).clamp(0.0, 1.0),
                accentColor: palette[i % palette.length],
                currencyPrefix: sym,
                onPenetrateTap: () => widget.cubit.penetrateCategory(
                  cats[i],
                  isIncome: state.isIncomeDirection,
                ),
              ),
          ],
        );
      case 1:
        final List<AccountIncludeItemDto> accts = state.accountInclude;
        if (accts.isEmpty) {
          return HigModuleEmptyStateCard(
            title: context.tr('当前账期暂无账户占比记录', 'No Account Breakdown'),
            subtitle: context.tr('调整统计账期或新增入账流水后自动汇总', 'Adjust the period or record new entries to see totals'),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < accts.take(5).length; i++)
              InsightsPenetrationBarRow(
                rowKey: ValueKey<String>(
                  'preview_account_row_${accts[i].accountId}',
                ),
                label: accts[i].accountName,
                amount: accts[i].amount,
                percent: accts[i].percent,
                rawRatio: (accts[i].percent.toDouble() / 100.0).clamp(0.0, 1.0),
                accentColor: palette[i % palette.length],
                currencyPrefix: sym,
                onPenetrateTap: () => widget.cubit.penetrateAccount(accts[i]),
              ),
          ],
        );
      case 2:
        final List<FortuneBarItemDto> tags = state.activeTags;
        if (tags.isEmpty) {
          return HigModuleEmptyStateCard(
            title: context.tr('当前账期暂无标签排行记录', 'No Tag Breakdown'),
            subtitle: context.tr('调整统计账期或新增入账流水后自动汇总', 'Adjust the period or record new entries to see totals'),
          );
        }
        final DecimalMoney sumTag = tags.fold<DecimalMoney>(
          DecimalMoney.zero,
          (DecimalMoney s, FortuneBarItemDto e) => s + e.value.abs(),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < tags.take(5).length; i++)
              InsightsPenetrationBarRow(
                rowKey: ValueKey<String>('preview_tag_row_$i'),
                label: tags[i].name,
                amount: tags[i].value,
                percent: sumTag.isZero
                    ? Decimal.zero
                    : DecimalMoney(
                        tags[i].value.abs().value * Decimal.fromInt(100),
                      ).divideHalfUp(sumTag.value).value,
                rawRatio: sumTag.isZero
                    ? 0.0
                    : (tags[i].value.abs().value.toDouble() /
                          sumTag.value.toDouble())
                          .clamp(0.0, 1.0),
                accentColor: palette[i % palette.length],
                currencyPrefix: sym,
                onPenetrateTap: () => widget.cubit.penetrateTag(
                  tags[i],
                  isIncome: state.isIncomeDirection,
                ),
              ),
          ],
        );
      default:
        final List<FortunePieItemDto> payees = state.activePayees;
        if (payees.isEmpty) {
          return HigModuleEmptyStateCard(
            title: context.tr('当前账期暂无交易对象占比记录', 'No Payee Breakdown'),
            subtitle: context.tr('调整统计账期或新增入账流水后自动汇总', 'Adjust the period or record new entries to see totals'),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < payees.take(5).length; i++)
              InsightsPenetrationBarRow(
                rowKey: ValueKey<String>('preview_payee_row_$i'),
                label: payees[i].name,
                amount: payees[i].value,
                percent: payees[i].percent,
                rawRatio:
                    (payees[i].percent.toDouble() / 100.0).clamp(0.0, 1.0),
                accentColor: palette[i % palette.length],
                currencyPrefix: sym,
                onPenetrateTap: () => widget.cubit.penetratePayee(
                  payees[i],
                  isIncome: state.isIncomeDirection,
                ),
              ),
          ],
        );
    }
  }
}

class _MetricGridRowModeScope extends InheritedWidget {
  const _MetricGridRowModeScope({
    required this.useFullWidthLabelRightAmountRow,
    required super.child,
  });

  final bool useFullWidthLabelRightAmountRow;

  static bool of(BuildContext context) {
    final _MetricGridRowModeScope? scope =
        context.dependOnInheritedWidgetOfExactType<_MetricGridRowModeScope>();
    return scope?.useFullWidthLabelRightAmountRow ?? false;
  }

  @override
  bool updateShouldNotify(_MetricGridRowModeScope oldWidget) =>
      oldWidget.useFullWidthLabelRightAmountRow !=
      useFullWidthLabelRightAmountRow;
}

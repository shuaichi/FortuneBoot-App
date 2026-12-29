import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/dashboard/application/dashboard_cubit.dart';
import 'package:fortuneboot/features/dashboard/data/dashboard_models_and_service.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// `L2` 消费级理财总览工作台（三接口并行互斥去重聚合 + `monthStartDay` 自定义账期 + 7 卡双通道布局自定义）。
///
/// 【UI-P2 重构不变量 / 防误报】
/// 1. 顶部收窄为单行紧凑账期胶囊（文字与矢量下拉箭头分离，彻底杜绝缺字豆腐块）+ 右侧轻量图标按钮（统计口径、看板布局），支持列表原生下拉刷新；
/// 2. 首张可见卡片（默认即黑曜深海渐变净资产主卡 `dashboard_card_netWorth`）始终作为首屏第一视觉焦点置顶，内嵌本账期收入/支出/结余快览；
/// 3. 待确认提示条（`_buildMutuallyExclusivePendingCapsules`）严格保持 `DashboardCubit` 三接口互斥去重契约；
///    当待确认笔数均为 `0` 且无对账告警时自动返回 `SizedBox.shrink()`（`0px` 高度），绝不展示 `0` 计数占位卡或 `不含单 / 就绪单 / 互斥待办去重合计` 工程黑话。
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.cubit,
    super.key,
    this.topHeaderSlot,
    this.onNavigateToBillsTab,
    this.onOpenQuickAddSheet,
    this.showZeroAccountOnboardingCard = false,
    this.onCreateFirstAccountTap,
  });

  final DashboardCubit cubit;
  final Widget? topHeaderSlot;
  final VoidCallback? onNavigateToBillsTab;
  final VoidCallback? onOpenQuickAddSheet;
  final bool showZeroAccountOnboardingCard;
  final VoidCallback? onCreateFirstAccountTap;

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

  String _formatCompactPeriodLabel(
    BuildContext context,
    CustomBillingPeriodWindow? win,
  ) {
    if (win == null || win.startDate.length < 7) {
      return context.tr('本月账期', 'This Period');
    }
    if (!win.usesCustomPeriodType3) {
      final String year = win.startDate.substring(0, 4);
      final int month = int.tryParse(win.startDate.substring(5, 7)) ?? 1;
      if (context.isEn) {
        const List<String> months = <String>[
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
        ];
        return '${months[(month - 1).clamp(0, 11)]} $year';
      }
      return '$year年$month月';
    }
    String shortMd(String ymd) {
      if (ymd.length >= 10) {
        return '${ymd.substring(5, 7)}.${ymd.substring(8, 10)}';
      }
      return ymd;
    }

    return '${shortMd(win.startDate)} - ${shortMd(win.endDate)}';
  }

  bool _hasVisiblePendingOrWarning(DashboardState state) {
    if (state.normalUnconfirmedError != null ||
        state.orderSummaryError != null) {
      return true;
    }
    if (state.normalUnconfirmedCount > 0 || state.readyOrderPendingCount > 0) {
      return true;
    }
    final FinanceOrderSummaryDto? summary = state.orderResolution?.summary;
    return summary != null && summary.hasReconciliationOrOrphanWarning;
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
          final bool showPendingStrip = _hasVisiblePendingOrWarning(state);

          final double scaleFactor = scaler.scale(10.0) / 10.0;
          final MediaQueryData mq = MediaQuery.of(context);
          final double safeTop = HigSafeAreaMetrics.topInsetFrom(mq);
          final double safeBottom = HigSafeAreaMetrics.bottomInsetFrom(mq);
          final double topScrollPad =
              (widget.topHeaderSlot == null && safeTop > 0.0)
                  ? safeTop + 6.0
                  : 12.0;
          final double bottomDockSafePad = 118.0 +
              safeBottom +
              (scaleFactor > 1.0 ? (scaleFactor - 1.0) * 58.0 : 0.0);
          return RefreshIndicator(
            onRefresh: () => widget.cubit.refreshAllParallel(),
            child: SingleChildScrollView(
              key: const ValueKey<String>('main_dashboard_stage_scroll'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16.0,
                topScrollPad,
                16.0,
                bottomDockSafePad,
              ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (widget.topHeaderSlot != null) ...<Widget>[
                  widget.topHeaderSlot!,
                  const SizedBox(height: 10.0),
                ],
                _buildToolbarAndPeriodBar(
                  context: context,
                  state: state,
                  semantic: semantic,
                  surfaces: surfaces,
                  expandedScale: expandedScale,
                ),
                const SizedBox(height: 10.0),

                if (state.isInitialLoading) ...<Widget>[
                  HigDecoupledPulseSkeleton(
                    key: const ValueKey<String>('dashboard_loading_skeleton'),
                    statusLabel: context.tr(
                      '正在同步总览资产与账期数据...',
                      'Syncing overview assets and period data…',
                    ),
                    placeholderBarCount: 4,
                  ),
                ] else if (state.isNetworkDisconnected) ...<Widget>[
                  HigModuleInlineRetryCard(
                    key: const ValueKey<String>(
                      'dashboard_network_disconnected_card',
                    ),
                    title: context.tr('总览暂未连接至服务器', 'Overview Disconnected'),
                    message: context.trMsg(
                      state.overviewError ?? '请检查网络连接后重试',
                    ),
                    retryLabel: context.tr('重新同步', 'Sync Again'),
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
                    const SizedBox(height: 10.0),
                  ],
                  if (state.isEditingLayout) ...<Widget>[
                    if (showPendingStrip) ...<Widget>[
                      _buildMutuallyExclusivePendingCapsules(
                        context: context,
                        state: state,
                        semantic: semantic,
                        surfaces: surfaces,
                        expandedScale: expandedScale,
                      ),
                      const SizedBox(height: 10.0),
                    ],
                    _buildDualChannelLayoutEditor(
                      context: context,
                      state: state,
                      semantic: semantic,
                      surfaces: surfaces,
                      textStyles: textStyles,
                      expandedScale: expandedScale,
                    ),
                  ] else
                    ..._buildHeroFirstOrderedCards(
                      context: context,
                      state: state,
                      semantic: semantic,
                      surfaces: surfaces,
                      textStyles: textStyles,
                      currencyPrefix: prefix,
                      expandedScale: expandedScale,
                      showPendingStrip: showPendingStrip,
                    ),
                ],
              ],
            ),
          ),
        );
        },
      ),
    );
  }

  /// 单行紧凑账期胶囊 + 右侧轻量图标操作栏。
  Widget _buildToolbarAndPeriodBar({
    required BuildContext context,
    required DashboardState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
  }) {
    final String periodLabel =
        _formatCompactPeriodLabel(context, state.periodWindow);

    final Widget periodPill = HigTouchTarget(
      key: const ValueKey<String>('dashboard_billing_period_badge'),
      semanticsLabel: context.tr(
        '当前统计账期 $periodLabel，点击查看统计口径',
        'Current billing period $periodLabel, tap for accounting rules',
      ),
      onTap: () => widget.cubit.openIncludePolicyModal(),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: surfaces.cardPrimary,
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(color: surfaces.cardDivider),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 9.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.calendar_today_outlined,
                size: 14.0,
                color: semantic.focusBlue.foreground,
              ),
              const SizedBox(width: 6.0),
              Flexible(
                child: Text(
                  periodLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                    fontFeatures: HigTextStyles.tabularFigureFeatures,
                  ),
                ),
              ),
              const SizedBox(width: 4.0),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16.0,
                color: surfaces.mutedInk,
              ),
            ],
          ),
        ),
      ),
    );

    final List<Widget> rightControls = <Widget>[
      HigIconButton(
        key: const ValueKey<String>('dashboard_open_include_policy_btn'),
        icon: Icons.info_outline_rounded,
        semanticsLabel: context.tr('统计口径说明', 'Accounting Rules'),
        onPressed: () => widget.cubit.openIncludePolicyModal(),
      ),
      if (state.isEditingLayout)
        HigActionChip(
          key: const ValueKey<String>('dashboard_toggle_layout_edit_btn'),
          label: context.tr('完成布局', 'Done'),
          leadingIcon: Icons.check_circle_outline,
          selected: true,
          onTap: () => widget.cubit.toggleLayoutEditingMode(),
        )
      else
        HigIconButton(
          key: const ValueKey<String>('dashboard_toggle_layout_edit_btn'),
          icon: Icons.dashboard_customize_outlined,
          semanticsLabel: context.tr('看板布局', 'Customize Layout'),
          onPressed: () => widget.cubit.toggleLayoutEditingMode(),
        ),
      HigIconButton(
        key: const ValueKey<String>('dashboard_refresh_all_btn'),
        icon: Icons.refresh_outlined,
        semanticsLabel: context.tr('刷新总览看板', 'Refresh Overview'),
        onPressed: () => widget.cubit.refreshAllParallel(),
      ),
    ];

    if (expandedScale) {
      return Wrap(
        spacing: 6.0,
        runSpacing: 6.0,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          periodPill,
          ...rightControls,
        ],
      );
    }

    return Row(
      children: <Widget>[
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: periodPill,
          ),
        ),
        for (int i = 0; i < rightControls.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: 4.0),
          rightControls[i],
        ],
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
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: semantic.pendingAmber.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Text(
          count > 0
              ? context.tr(
                  '汇率提示：当前账本有 $count 笔未配置汇率的外币流水，暂未折算计入本位币汇总。',
                  'FX Notice: $count foreign-currency entries lack an exchange rate and are excluded from base-currency totals.',
                )
              : context.tr(
                  '汇率提示：当前账本存在未配置汇率的外币流水，暂未折算计入本位币汇总。',
                  'FX Notice: Some foreign-currency entries lack an exchange rate and are excluded from base-currency totals.',
                ),
          style: TextStyle(
            fontSize: 12.0,
            fontWeight: FontWeight.w600,
            color: semantic.pendingAmber.foreground,
          ),
        ),
      ),
    );
  }

  /// 消费级待确认智能提醒胶囊条：
  /// - 底层 100% 保持 `DashboardCubit` 三接口互斥去重契约；
  /// - 当待确认笔数为 `0` 且无异常时返回 `SizedBox.shrink()`（`0px` 高度）；
  /// - 仅在 `> 0` 时渲染单行紧凑琥珀/靛蓝提醒胶囊，彻底消灭 `不含单` / `就绪单` / `互斥待办去重合计` 黑话。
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
        title: context.tr('待确认提醒加载失败', 'Failed to Load Pending Alerts'),
        message: context.trMsg(
          state.normalUnconfirmedError ?? state.orderSummaryError ?? '请重试',
        ),
        onRetry: () => widget.cubit.retryPendingCapsulesSlice(),
      );
    }

    final OrderPendingResolutionDto? orderRes = state.orderResolution;
    final int leftCount = state.normalUnconfirmedCount;
    final int rightCount = state.readyOrderPendingCount;
    final FinanceOrderSummaryDto? summary = orderRes?.summary;
    final bool hasWarning =
        summary != null && summary.hasReconciliationOrOrphanWarning;

    if (leftCount <= 0 && rightCount <= 0 && !hasWarning) {
      return const SizedBox.shrink();
    }

    final String rightTitle =
        orderRes?.capsuleTitleForLocale(context.languageCode) ??
            context.tr('报销/借贷待确认', 'Pending Claims/Loans');

    Widget? leftCapsule;
    if (leftCount > 0) {
      leftCapsule = HigTouchTarget(
        key: const ValueKey<String>('dashboard_left_normal_unconfirmed_capsule'),
        semanticsLabel: context.tr(
          '有 $leftCount 笔账单待确认，点击前往核对',
          '$leftCount unconfirmed bills, tap to review',
        ),
        onTap: () {
          widget.cubit.penetrateToUnconfirmedNormalBills();
          widget.onNavigateToBillsTab?.call();
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: semantic.pendingAmber.tintSurface,
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(color: semantic.pendingAmber.foreground),
          ),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.notifications_active_outlined,
                  size: 16.0,
                  color: semantic.pendingAmber.foreground,
                ),
                const SizedBox(width: 8.0),
                Expanded(
                  child: Wrap(
                    spacing: 4.0,
                    runSpacing: 2.0,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        context.tr('待确认账单', 'Unconfirmed Bills'),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: surfaces.primaryInk,
                        ),
                      ),
                      Text(
                        '$leftCount',
                        key: const ValueKey<String>(
                          'dashboard_left_normal_unconfirmed_count',
                        ),
                        style: TextStyle(
                          fontSize: 14.0,
                          fontWeight: FontWeight.w800,
                          color: semantic.pendingAmber.foreground,
                          fontFeatures: HigTextStyles.tabularFigureFeatures,
                        ),
                      ),
                      Text(
                        context.tr('笔 · 去核对', '· Review'),
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w600,
                          color: semantic.pendingAmber.foreground,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18.0,
                  color: semantic.pendingAmber.foreground,
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget? rightCapsule;
    if (rightCount > 0) {
      rightCapsule = HigTouchTarget(
        key: const ValueKey<String>('dashboard_right_order_pending_capsule'),
        semanticsLabel: context.tr(
          '有 $rightCount 笔$rightTitle，点击去处理',
          '$rightCount $rightTitle, tap to handle',
        ),
        onTap: () => widget.cubit.penetrateToFinanceOrdersWorkbench(),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: semantic.orderIndigo.tintSurface,
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(color: semantic.orderIndigo.foreground),
          ),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.receipt_long_outlined,
                  size: 16.0,
                  color: semantic.orderIndigo.foreground,
                ),
                const SizedBox(width: 8.0),
                Expanded(
                  child: Wrap(
                    spacing: 4.0,
                    runSpacing: 2.0,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      BalancedCjkLabel(
                        rightTitle,
                        key: const ValueKey<String>(
                          'dashboard_right_order_pending_label',
                        ),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: surfaces.primaryInk,
                        ),
                      ),
                      Text(
                        '$rightCount',
                        key: const ValueKey<String>(
                          'dashboard_right_order_pending_count',
                        ),
                        style: TextStyle(
                          fontSize: 14.0,
                          fontWeight: FontWeight.w800,
                          color: semantic.orderIndigo.foreground,
                          fontFeatures: HigTextStyles.tabularFigureFeatures,
                        ),
                      ),
                      Text(
                        context.tr('笔 · 去处理', '· Handle'),
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w600,
                          color: semantic.orderIndigo.foreground,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18.0,
                  color: semantic.orderIndigo.foreground,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      key: const ValueKey<String>('dashboard_pending_reminder_strip'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (leftCapsule != null && rightCapsule != null)
          if (expandedScale) ...<Widget>[
            leftCapsule,
            const SizedBox(height: 8.0),
            rightCapsule,
          ] else
            Row(
              children: <Widget>[
                Expanded(child: leftCapsule),
                const SizedBox(width: 8.0),
                Expanded(child: rightCapsule),
              ],
            )
        else ...<Widget>[
          ?leftCapsule,
          ?rightCapsule,
        ],
        if (hasWarning) ...<Widget>[
          if (leftCapsule != null || rightCapsule != null)
            const SizedBox(height: 8.0),
          HigTouchTarget(
            key: const ValueKey<String>(
              'dashboard_reconciliation_orphan_warning_badge',
            ),
            semanticsLabel: context.tr(
              '账务核对提醒：待核对单据 ${summary.reviewRequiredCount} 份，历史待归属流水 ${summary.orphanLegacyBillCount} 笔，点击核对',
              'Reconciliation notice: ${summary.reviewRequiredCount} orders awaiting review, ${summary.orphanLegacyBillCount} unassigned legacy bills',
            ),
            onTap: () => widget.cubit.openOrderReconciliationWorkbench(),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: semantic.pendingAmber.tintSurface,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: semantic.pendingAmber.foreground),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        context.tr(
                          '账务核对提醒：${summary.reviewRequiredCount} 份单据待核对 · ${summary.orphanLegacyBillCount} 笔历史流水待归属',
                          'Reconciliation: ${summary.reviewRequiredCount} order(s) to review · ${summary.orphanLegacyBillCount} legacy bill(s) unassigned',
                        ),
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w600,
                          color: semantic.pendingAmber.foreground,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18.0,
                      color: semantic.pendingAmber.foreground,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// 首张可见卡片（默认即深海净资产主卡 `netWorth`）置顶，紧跟非空待确认提示胶囊条，再按序渲染其余可见卡片。
  List<Widget> _buildHeroFirstOrderedCards({
    required BuildContext context,
    required DashboardState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required String currencyPrefix,
    required bool expandedScale,
    required bool showPendingStrip,
  }) {
    final List<Widget> widgets = <Widget>[];
    final List<DashboardCardId> visible = state.layoutConfig.visibleCards;
    if (visible.isEmpty) {
      if (widget.showZeroAccountOnboardingCard) {
        widgets.add(
          _buildZeroAccountOnboardingCard(
            semantic: semantic,
            surfaces: surfaces,
          ),
        );
      }
      if (showPendingStrip) {
        if (widgets.isNotEmpty) {
          widgets.add(const SizedBox(height: 10.0));
        }
        widgets.add(
          _buildMutuallyExclusivePendingCapsules(
            context: context,
            state: state,
            semantic: semantic,
            surfaces: surfaces,
            expandedScale: expandedScale,
          ),
        );
      }
      return widgets;
    }

    final bool hasNetWorthVisible = visible.contains(DashboardCardId.netWorth);
    bool insertedZeroAccountGuide = false;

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
      if (widget.showZeroAccountOnboardingCard &&
          !insertedZeroAccountGuide &&
          (visible[i] == DashboardCardId.netWorth ||
              (!hasNetWorthVisible && i == 0))) {
        insertedZeroAccountGuide = true;
        widgets.add(const SizedBox(height: 12.0));
        widgets.add(
          _buildZeroAccountOnboardingCard(
            semantic: semantic,
            surfaces: surfaces,
          ),
        );
      }
      if (i == 0 && showPendingStrip) {
        widgets.add(const SizedBox(height: 10.0));
        widgets.add(
          _buildMutuallyExclusivePendingCapsules(
            context: context,
            state: state,
            semantic: semantic,
            surfaces: surfaces,
            expandedScale: expandedScale,
          ),
        );
      }
    }
    return widgets;
  }

  /// 0 账户冷启动新手引导白卡（置于净资产主卡紧下方，直通新建资金账户模态 Sheet）。
  Widget _buildZeroAccountOnboardingCard({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return HigGroupedSectionCard(
      key: const ValueKey<String>('dashboard_zero_account_onboarding_card'),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const HigSquircleIconBadge(
                  icon: Icons.account_balance_wallet_rounded,
                  dimension: 36.0,
                  iconSize: 20.0,
                  squircleRadius: 11.0,
                ),
                const SizedBox(width: 12.0),
                Expanded(
                  child: BalancedCjkLabel(
                    context.tr(
                      '开启第一笔账单：请先添加一个常用资金账户（如微信、支付宝或储蓄卡）',
                      'Record your first entry: Add a frequently used account first (e.g. Checking, Card, or Wallet)',
                    ),
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                      color: surfaces.primaryInk,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14.0),
            HigButton(
              key: const ValueKey<String>('dashboard_create_first_account_btn'),
              label: context.tr('+ 添加首个资金账户', '+ Add First Account'),
              expandFullWidth: true,
              onPressed: widget.onCreateFirstAccountTap,
            ),
          ],
        ),
      ),
    );
  }

  /// 7 卡双通道自定义布局面板（UI-P6A 规格 6.2 单行果味 Widget 编辑行：左侧 CupertinoSwitch + 单行标题 + 右侧上下移与 ≡ 拖拽手柄）。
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

    return HigGroupedSectionCard(
      key: const ValueKey<String>('dashboard_layout_editor_panel'),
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
                  context.tr('总览卡片显示与顺序', 'Overview Cards & Order'),
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                HigButton(
                  key: const ValueKey<String>(
                    'dashboard_layout_reset_default_btn',
                  ),
                  label: context.tr('恢复默认布局', 'Reset Default'),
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
                final String cardTitle =
                    cardId.titleForLocale(context.languageCode);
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
                      borderRadius: BorderRadius.circular(14.0),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 4.0,
                      ),
                      child: Row(
                        children: <Widget>[
                          HigCupertinoSwitch(
                            switchKey: ValueKey<String>(
                              'dashboard_card_hide_${cardId.wireId}',
                            ),
                            value: true,
                            semanticsLabel:
                                '${context.tr("隐藏", "Hide")} $cardTitle',
                            onChanged: canHide
                                ? (_) =>
                                    widget.cubit.moveCardToHiddenTray(cardId)
                                : null,
                          ),
                          const SizedBox(width: 6.0),
                          Expanded(
                            child: Text(
                              cardTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: surfaces.primaryInk,
                              ),
                            ),
                          ),
                          HigIconButton(
                            key: ValueKey<String>(
                              'dashboard_card_move_up_${cardId.wireId}',
                            ),
                            icon: Icons.arrow_upward_rounded,
                            semanticsLabel:
                                '${context.tr("上移", "Move up")} $cardTitle',
                            onPressed: canMoveUp
                                ? () => widget.cubit.moveCardUp(cardId)
                                : null,
                          ),
                          HigIconButton(
                            key: ValueKey<String>(
                              'dashboard_card_move_down_${cardId.wireId}',
                            ),
                            icon: Icons.arrow_downward_rounded,
                            semanticsLabel:
                                '${context.tr("下移", "Move down")} $cardTitle',
                            onPressed: canMoveDown
                                ? () => widget.cubit.moveCardDown(cardId)
                                : null,
                          ),
                          ReorderableDragStartListener(
                            index: index,
                            child: HigTouchTarget(
                              key: ValueKey<String>(
                                'dashboard_card_drag_handle_${cardId.wireId}',
                              ),
                              semanticsLabel:
                                  '${context.tr("拖拽移动", "Drag to reorder")} $cardTitle',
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
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10.0),
            BalancedCjkLabel(
              context.tr('已隐藏卡片（${hidden.length}）', 'Hidden Cards (${hidden.length})'),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: surfaces.secondaryInk,
              ),
            ),
            const SizedBox(height: 8.0),
            if (hidden.isEmpty)
              Text(
                context.tr('当前全部卡片均已显示在首页', 'All cards are currently visible on Overview'),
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
                    borderRadius: BorderRadius.circular(14.0),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8.0,
                      vertical: 4.0,
                    ),
                    child: Row(
                      children: <Widget>[
                        HigCupertinoSwitch(
                          switchKey: ValueKey<String>(
                            'dashboard_card_restore_${hiddenId.wireId}',
                          ),
                          value: false,
                          semanticsLabel:
                              '${context.tr("显示", "Show")} ${hiddenId.titleForLocale(context.languageCode)}',
                          onChanged: (_) => widget.cubit
                              .restoreCardFromHiddenTray(hiddenId),
                        ),
                        const SizedBox(width: 8.0),
                        Expanded(
                          child: Text(
                            hiddenId.titleForLocale(context.languageCode),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: surfaces.mutedInk,
                            ),
                          ),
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
        title: context.tr(
          '${cardId.titleZh} 加载失败',
          'Failed to load ${cardId.titleEn}',
        ),
        message: context.trMsg(state.overviewError!),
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
          title: context.tr('本账期支出', 'Period Expense'),
          amount: state.overview.period.expense,
          tone: AmountSemanticTone.negativeOutflow,
          ringRate: state.overview.ringExpenseRate,
          secondarySummaryLabel:
              context.tr('日均支出 / 单笔最高', 'Daily Avg / Max Single'),
          secondaryAmountA: state.overview.avgDailyExpense,
          secondaryAmountB: state.overview.maxSingleExpense,
          surfaces: surfaces,
          textStyles: textStyles,
          currencyPrefix: currencyPrefix,
        );

      case DashboardCardId.monthIncome:
        return _buildMonthMetricCard(
          key: const ValueKey<String>('dashboard_card_monthIncome'),
          title: context.tr('本账期收入', 'Period Income'),
          amount: state.overview.period.income,
          tone: AmountSemanticTone.positiveInflow,
          ringRate: state.overview.ringIncomeRate,
          secondarySummaryLabel: context.tr('本账期结余', 'Period Surplus'),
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

  /// 第 1 卡 `netWorth`：黑曜深海渐变净资产主卡（严格使用 58 色白名单 `heroNavyGradientStops`，首屏第一视觉焦点）。
  Widget _buildNetWorthHeroCard({
    required DashboardState state,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required String currencyPrefix,
  }) {
    final Color dividerColor = surfaces.heroNavyGradientStops.length > 1
        ? surfaces.heroNavyGradientStops[1]
        : surfaces.heroNavyGradientStops.first;

    return DecoratedBox(
      key: const ValueKey<String>('dashboard_card_netWorth'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: surfaces.heroNavyGradientStops,
        ),
        borderRadius: BorderRadius.circular(22.0),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            BalancedCjkLabel(
              context.tr('当前分组净资产', 'Group Net Worth'),
              style: textStyles.bodyPrimary(
                color: HigColorTokens.cardPrimaryLight,
              ),
            ),
            const SizedBox(height: 6.0),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: SensitiveAmountText(
                key: const ValueKey<String>('hero_net_worth_amount'),
                money: state.overview.netAssets,
                currencyPrefix: currencyPrefix,
                style: textStyles.heroNetWorthInteger(
                  color: HigColorTokens.cardPrimaryLight,
                ),
              ),
            ),
            const SizedBox(height: 12.0),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double scale =
                    MediaQuery.textScalerOf(context).scale(10.0) / 10.0;
                final bool stackSingle =
                    scale >= 1.75 || constraints.maxWidth < 230.0;
                final Widget a = _buildHeroMetricPair(
                  label: context.tr('总资产', 'Total Assets'),
                  amountKey: const ValueKey<String>('hero_total_assets_amount'),
                  money: state.overview.totalAssets,
                  currencyPrefix: currencyPrefix,
                );
                final Widget b = _buildHeroMetricPair(
                  label: context.tr('总负债', 'Total Liabilities'),
                  amountKey: const ValueKey<String>(
                    'hero_total_liabilities_amount',
                  ),
                  money: state.overview.totalLiabilities,
                  currencyPrefix: currencyPrefix,
                );
                if (stackSingle) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[a, const SizedBox(height: 6.0), b],
                  );
                }
                return Row(
                  children: <Widget>[
                    Expanded(child: a),
                    const SizedBox(width: 12.0),
                    Expanded(child: b),
                  ],
                );
              },
            ),
            const SizedBox(height: 12.0),
            SizedBox(
              height: 1.0,
              width: double.infinity,
              child: ColoredBox(color: dividerColor),
            ),
            const SizedBox(height: 10.0),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double scale =
                    MediaQuery.textScalerOf(context).scale(10.0) / 10.0;
                final bool stackSingle =
                    scale >= 1.65 || constraints.maxWidth < 280.0;
                final Widget inc = _buildHeroMetricPair(
                  label: context.tr('本期收入', 'Income'),
                  money: state.overview.period.income,
                  currencyPrefix: currencyPrefix,
                );
                final Widget exp = _buildHeroMetricPair(
                  label: context.tr('本期支出', 'Expense'),
                  money: state.overview.period.expense,
                  currencyPrefix: currencyPrefix,
                );
                final Widget sur = _buildHeroMetricPair(
                  label: context.tr('本期结余', 'Surplus'),
                  money: state.overview.period.surplus,
                  currencyPrefix: currencyPrefix,
                );
                if (stackSingle) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      inc,
                      const SizedBox(height: 6.0),
                      exp,
                      const SizedBox(height: 6.0),
                      sur,
                    ],
                  );
                }
                return Row(
                  children: <Widget>[
                    Expanded(child: inc),
                    const SizedBox(width: 8.0),
                    Expanded(child: exp),
                    const SizedBox(width: 8.0),
                    Expanded(child: sur),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroMetricPair({
    required String label,
    required DecimalMoney money,
    required String currencyPrefix,
    Key? amountKey,
  }) {
    return Wrap(
      spacing: 4.0,
      runSpacing: 2.0,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.0,
            color: HigColorTokens.cardPrimaryLight,
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: SensitiveAmountText(
            key: amountKey,
            money: money,
            currencyPrefix: currencyPrefix,
            style: const TextStyle(
              fontSize: 13.0,
              fontWeight: FontWeight.w600,
              color: HigColorTokens.cardPrimaryLight,
            ),
          ),
        ),
      ],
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
                        context.tr('环比 ', 'vs Prev '),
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
                  context.tr('近期趋势快览', 'Recent Trend'),
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                const SizedBox(height: 10.0),
                if (points.isEmpty)
                  Text(
                    context.tr('当前账期暂无趋势记录', 'No trend data for this period'),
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
        title: context.tr('近期流水加载失败', 'Failed to Load Recent Entries'),
        message: context.trMsg(state.recentBillsError!),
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
                  context.tr('近期入账流水', 'Recent Entries'),
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                HigActionChip(
                  key: const ValueKey<String>('dashboard_view_all_bills_chip'),
                  label: context.tr('查看全部流水', 'View All'),
                  onTap: () => widget.onNavigateToBillsTab?.call(),
                ),
              ],
            ),
            const SizedBox(height: 10.0),
            if (state.recentBills.isEmpty)
              Text(
                context.tr('当前账本暂无近期入账记录', 'No recent entries in this ledger'),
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
                                Builder(
                                  builder: (BuildContext context) {
                                    final String rawMem =
                                        bill.displayMemberNames.trim();
                                    final bool hasExplicitMember =
                                        rawMem.isNotEmpty &&
                                            rawMem != '未指定' &&
                                            rawMem != '成员：未指定';
                                    final String rowTitle = hasExplicitMember
                                        ? '${bill.title} · $rawMem'
                                        : bill.title;
                                    return Text(
                                      rowTitle,
                                      style: TextStyle(
                                        fontSize: 13.0,
                                        fontWeight: FontWeight.w600,
                                        color: surfaces.primaryInk,
                                      ),
                                    );
                                  },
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
              labelText: context.tr('大额流水快捷筛选', 'Large Entry Quick Filter'),
              hintText: context.tr('输入最低金额查看大额流水', 'Min amount filter'),
            ),
            const SizedBox(height: 8.0),
            Align(
              alignment: Alignment.centerLeft,
              child: HigActionChip(
                key: const ValueKey<String>(
                  'dashboard_apply_min_threshold_chip',
                ),
                label: context.tr('查看大额流水', 'Filter Large Entries'),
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
        title: context.tr('本账期支出构成加载失败', 'Failed to Load Top Categories'),
        message: context.trMsg(state.categoryTopError!),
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
                  context.tr('本账期支出构成', 'Top Expense Categories'),
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                const SizedBox(height: 10.0),
                if (shares.isEmpty)
                  Text(
                    context.tr('本账期暂无支出分类记录', 'No expense categories recorded this period'),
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
                                    item.name == '未分类'
                                        ? context.tr('未分类', 'Uncategorized')
                                        : item.name,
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
              context.tr('快捷记账', 'Quick Record'),
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 8.0),
            Text(
              context.tr(
                '一键打开极速记账台，支持支出、收入、转账与理财收益。',
                'Open the Quick Record studio for expenses, income, transfers, and investment returns.',
              ),
              style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
            ),
            const SizedBox(height: 10.0),
            HigButton(
              key: const ValueKey<String>('dashboard_quick_add_card_open_btn'),
              label: context.tr('立即记一笔', 'Record Now'),
              leadingIcon: Icons.add_circle_outline,
              onPressed: widget.onOpenQuickAddSheet,
            ),
          ],
        ),
      ),
    );
  }
}

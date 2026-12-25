import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/money/decimal_money.dart';
import 'package:fortuneboot/core/security/amount_mask_cubit.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/finance_orders/application/finance_orders_cubit.dart';
import 'package:fortuneboot/features/finance_orders/data/finance_orders_models_and_service.dart';

enum _InlineSubPanelMode {
  none,
  createOrder,
  editMetadata,
  confirmDeleteEmptyOrder,
  confirmCloseOrder,
  confirmVoidEntry,
  auditTimeline,
}

/// `L2` 报销与借贷单据 V2 五姿态六档布局自适应主舞台工作台（View 4.2，闭合门禁 `G-M4-01` 与 `G-M4-02`）。
///
/// 【工程约束 / 防误报】
/// 1. 全量色彩 100% 取自 `FortuneSemanticTheme` 58 色注册白名单（0 `Colors.*`、0 野生十六进制）；
/// 2. 顶部汇总卡、列表待结清额、详情 10 项十进制指标卡与分录金额全部经 `SensitiveAmountText` / `AmountMaskCubit` 渲染，
///    开启 `hideAmounts` 时视觉与无障碍 `Semantics` 树零明文数字泄露；指标为 `null` 时显示 `— 待核对`；
/// 3. `CLOSE (1000)` 归档态在全部五种硬件姿态（手机、横向半折、双屏展开、平板双栏 `640pt/768pt`、平板三栏）下显式渲染
///    `>= 44x44pt`「+ 新建记账」按钮，点击彻底清空单据上下文并拉起纯净普通支出 `QuickAdd`；
/// 4. 新建/编辑元数据、空单软删 58 色绯红二次确认与审计时间线均采用舱内折痕安全内联面板承载，在双屏与半折姿态下恒 `0px` 跨折痕且 `360pt × 3.0x` 零像素溢出。
class FinanceOrdersScreen extends StatefulWidget {
  const FinanceOrdersScreen({
    super.key,
    this.autoLoadOnMount = true,
  });

  final bool autoLoadOnMount;

  @override
  State<FinanceOrdersScreen> createState() => _FinanceOrdersScreenState();
}

class _FinanceOrdersScreenState extends State<FinanceOrdersScreen> {
  final TextEditingController _keywordController = TextEditingController();
  final TextEditingController _formTitleController = TextEditingController();
  final TextEditingController _formCounterpartyNameController =
      TextEditingController();
  final TextEditingController _formDueDateController = TextEditingController();
  final TextEditingController _formRemarkController = TextEditingController();

  _InlineSubPanelMode _subPanelMode = _InlineSubPanelMode.none;
  int _formSelectedType = 1;
  int? _formSelectedPayeeId;
  FinanceOrderEntryDto? _pendingVoidEntry;

  @override
  void initState() {
    super.initState();
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
    _keywordController.text = cubit.state.filterQuery.keyword;
    if (widget.autoLoadOnMount &&
        cubit.state.orders.isEmpty &&
        cubit.state.summary == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          cubit.loadWorkbench();
        }
      });
    }
  }

  @override
  void dispose() {
    _keywordController.dispose();
    _formTitleController.dispose();
    _formCounterpartyNameController.dispose();
    _formDueDateController.dispose();
    _formRemarkController.dispose();
    super.dispose();
  }

  void _openCreateOrderPanel() {
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
    if (!cubit.state.canWriteOrders) {
      // VISITOR=3 硬拦截（调用 cubit 输出受控脱敏提示，0 弹窗、0 请求）
      cubit.createNewOrder(title: '', type: 1, counterpartyName: '');
      return;
    }
    setState(() {
      _formSelectedType = 1;
      _formSelectedPayeeId = null;
      _formTitleController.clear();
      _formCounterpartyNameController.clear();
      _formDueDateController.clear();
      _formRemarkController.clear();
      _subPanelMode = _InlineSubPanelMode.createOrder;
    });
  }

  void _openEditMetadataPanel(FinanceOrderDetailDto detail) {
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
    if (!cubit.state.canWriteOrders || !detail.canEdit) {
      return;
    }
    setState(() {
      _formSelectedType = detail.type;
      _formSelectedPayeeId = detail.counterpartyId;
      _formTitleController.text = detail.title;
      _formCounterpartyNameController.text = detail.counterpartyName;
      _formDueDateController.text = detail.dueDate ?? '';
      _formRemarkController.text = detail.remark ?? '';
      _subPanelMode = _InlineSubPanelMode.editMetadata;
    });
  }

  void _closeSubPanel() {
    setState(() {
      _subPanelMode = _InlineSubPanelMode.none;
      _pendingVoidEntry = null;
    });
  }

  Future<void> _submitCreateOrder() async {
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
    final FinanceOrderDetailDto? created = await cubit.createNewOrder(
      title: _formTitleController.text,
      type: _formSelectedType,
      counterpartyId: _formSelectedPayeeId,
      counterpartyName: _formCounterpartyNameController.text,
      dueDate: _formDueDateController.text,
      remark: _formRemarkController.text,
    );
    if (mounted && created != null) {
      _closeSubPanel();
    }
  }

  Future<void> _submitEditMetadata() async {
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
    final FinanceOrderDetailDto? detail = cubit.state.selectedOrderDetail;
    if (detail == null) {
      return;
    }
    final bool ok = await cubit.modifySelectedOrderMetadata(
      title: _formTitleController.text,
      counterpartyId: _formSelectedPayeeId,
      counterpartyName: _formCounterpartyNameController.text,
      dueDate: _formDueDateController.text,
      remark: _formRemarkController.text,
    );
    if (mounted && ok) {
      _closeSubPanel();
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final PostureMetrics posture =
        PostureMetrics.fromMediaQuery(MediaQuery.of(context));

    return BlocBuilder<FinanceOrdersCubit, FinanceOrdersState>(
      builder: (BuildContext context, FinanceOrdersState state) {
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool useSideBySideMasterDetail =
                (posture.layoutProfile ==
                            LayoutProfile.tabletDualPaneCompactRail ||
                        posture.layoutProfile ==
                            LayoutProfile.tabletDualPaneExpandedTree ||
                        posture.layoutProfile ==
                            LayoutProfile.tabletThreeColumnWorkspace) &&
                    constraints.maxWidth >= 520.0;

            return ColoredBox(
              color: surfaces.groupedCanvas,
              child: useSideBySideMasterDetail
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Expanded(
                          flex: 4,
                          child: _buildMasterListPane(
                            context,
                            state: state,
                            semantic: semantic,
                            isSideBySide: true,
                          ),
                        ),
                        Container(
                          width: 1.0,
                          color: surfaces.cardDivider,
                        ),
                        Expanded(
                          flex: 6,
                          child: _buildDetailOrSubPanelPane(
                            context,
                            state: state,
                            semantic: semantic,
                            showBackToListButton: false,
                          ),
                        ),
                      ],
                    )
                  : (_subPanelMode == _InlineSubPanelMode.createOrder
                      ? _buildOrderFormPanel(
                          context,
                          state: state,
                          semantic: semantic,
                          isEditMode: false,
                        )
                      : (state.selectedOrderId != null
                          ? _buildDetailOrSubPanelPane(
                              context,
                              state: state,
                              semantic: semantic,
                              showBackToListButton: true,
                            )
                          : _buildMasterListPane(
                              context,
                              state: state,
                              semantic: semantic,
                              isSideBySide: false,
                            ))),
            );
          },
        );
      },
    );
  }

  // ──────────────────────────────────────────────────────────────
  // 左栏 / 单栏列表视图：汇总卡 + 导出核对 CSV / 新建单据 + 400ms 防抖筛选栏 + 单据卡片流
  // ──────────────────────────────────────────────────────────────

  Widget _buildMasterListPane(
    BuildContext context, {
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
    required bool isSideBySide,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    return ListView(
      key: const ValueKey<String>('finance_orders_master_list'),
      padding: const EdgeInsets.all(14.0),
      children: <Widget>[
        _buildTopHeaderActions(context, state: state, semantic: semantic),
        const SizedBox(height: 12.0),
        if (state.errorBannerMessage != null &&
            state.errorBannerMessage!.trim().isNotEmpty) ...<Widget>[
          _buildStatusBanner(
            semantic: semantic,
            card: semantic.dangerCrimson,
            text: state.errorBannerMessage!,
          ),
          const SizedBox(height: 12.0),
        ],
        _buildSummaryOverviewCard(context, state: state, semantic: semantic),
        const SizedBox(height: 12.0),
        _buildSearchAndFilterCard(context, state: state, semantic: semantic),
        const SizedBox(height: 12.0),
        if (state.isLoadingOrders && state.orders.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20.0),
            child: HigDecoupledPulseSkeleton(statusLabel: '正在加载单据列表…', enableLivePulse: false),
          )
        else if (state.orders.isEmpty)
          Container(
            padding: const EdgeInsets.all(20.0),
            decoration: BoxDecoration(
              color: surfaces.cardPrimary,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: surfaces.cardDivider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '暂无匹配的报销或借贷单据',
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  state.canWriteOrders
                      ? '点击右上角「+ 新建单据」立项报销单、借出债权单或借入债务单。'
                      : '当前为访客只读视角，您仍可随时点击「导出核对 CSV」核对账本单据报告。',
                  style: TextStyle(
                    fontSize: 13.0,
                    color: surfaces.secondaryInk,
                  ),
                ),
              ],
            ),
          )
        else ...<Widget>[
          for (final FinanceOrderDetailDto order in state.orders) ...<Widget>[
            _buildOrderListCard(
              context,
              order: order,
              isSelected: isSideBySide && state.selectedOrderId == order.orderId,
              semantic: semantic,
            ),
            const SizedBox(height: 10.0),
          ],
          if (state.hasMoreOrders)
            Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: HigButton(
                key: const ValueKey<String>('finance_orders_load_more_btn'),
                label: state.isLoadingMoreOrders ? '加载更多单据中…' : '加载更多单据',
                variant: HigButtonVariant.secondary,
                expandFullWidth: true,
                onPressed: state.isLoadingMoreOrders
                    ? null
                    : () => context.read<FinanceOrdersCubit>().loadMoreOrders(),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildTopHeaderActions(
    BuildContext context, {
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    return Wrap(
      spacing: 8.0,
      runSpacing: 8.0,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text(
          '报销与借贷单据',
          style: TextStyle(
            fontSize: 18.0,
            fontWeight: FontWeight.w700,
            color: surfaces.headlineInk,
          ),
        ),
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          children: <Widget>[
            // 三角色（含 VISITOR=3）全开放常驻 >= 44x44pt「导出核对 CSV」
            HigButton(
              key: const ValueKey<String>('finance_orders_export_csv_btn'),
              label: state.isExportingReconciliationCsv
                  ? '导出中…'
                  : '导出核对 CSV',
              variant: HigButtonVariant.secondary,
              onPressed: (!state.canExportReconciliationCsv ||
                      state.isExportingReconciliationCsv)
                  ? null
                  : () => context
                      .read<FinanceOrdersCubit>()
                      .exportReconciliationCsv(),
            ),
            // 「+ 新建单据」：VISITOR=3 渲染 58 色不透明禁用灰并硬拦截！
            _buildRoleGatedCreateOrderButton(
              context,
              state: state,
              semantic: semantic,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRoleGatedCreateOrderButton(
    BuildContext context, {
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool canWrite = state.canWriteOrders;
    final Color bg =
        canWrite ? semantic.orderIndigo.solidFill : surfaces.disabledContainer;
    final Color fg = canWrite
        ? semantic.orderIndigo.onSolidForeground
        : surfaces.disabledForeground;

    return HigTouchTarget(
      key: const ValueKey<String>('finance_orders_create_btn'),
      semanticsLabel: canWrite ? '新建单据' : '新建单据（访客角色已禁用）',
      onTap: _openCreateOrderPanel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
          child: Center(
            widthFactor: 1.0,
            child: BalancedCjkLabel(
              '+ 新建单据',
              maxLines: 2,
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryOverviewCard(
    BuildContext context, {
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final FinanceOrderV2SummaryDto summary = state.summary ??
        FinanceOrderV2SummaryDto(currencyCode: state.baseCurrency);
    final String curr = summary.currencyCode;

    return Container(
      key: const ValueKey<String>('finance_orders_summary_card'),
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8.0,
            runSpacing: 6.0,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              _buildPillBadge(
                label: '单据台账汇总 ($curr)',
                fg: semantic.orderIndigo.foreground,
                bg: semantic.orderIndigo.tintSurface,
              ),
              if (summary.pendingEntryCount > 0)
                _buildPillBadge(
                  label: '待确认分录 ${summary.pendingEntryCount} 笔',
                  fg: semantic.pendingAmber.foreground,
                  bg: semantic.pendingAmber.tintSurface,
                ),
              if (summary.reviewRequiredCount > 0)
                _buildPillBadge(
                  label: '待核对单据 ${summary.reviewRequiredCount} 单',
                  fg: semantic.dangerCrimson.foreground,
                  bg: semantic.dangerCrimson.tintSurface,
                ),
              if (summary.orphanLegacyBillCount > 0)
                _buildPillBadge(
                  label: '孤立历史流水 ${summary.orphanLegacyBillCount} 笔',
                  fg: semantic.neutralGraphite.foreground,
                  bg: semantic.neutralGraphite.tintSurface,
                ),
            ],
          ),
          const SizedBox(height: 12.0),
          Wrap(
            spacing: 12.0,
            runSpacing: 10.0,
            children: <Widget>[
              _buildSummaryMetricTile(
                label: '待报销 (${summary.reimbursementCount}单)',
                money: summary.reimbursementMoney,
                overdueMoney: summary.overdueReimbursementMoney,
                currencyCode: curr,
                tone: AmountSemanticTone.orderIndigo,
                semantic: semantic,
              ),
              _buildSummaryMetricTile(
                label: '待收回债权 (${summary.receivableCount}单)',
                money: summary.receivableMoney,
                overdueMoney: summary.overdueReceivableMoney,
                currencyCode: curr,
                tone: AmountSemanticTone.positiveInflow,
                semantic: semantic,
              ),
              _buildSummaryMetricTile(
                label: '待归还债务 (${summary.payableCount}单)',
                money: summary.payableMoney,
                overdueMoney: summary.overduePayableMoney,
                currencyCode: curr,
                tone: AmountSemanticTone.negativeOutflow,
                semantic: semantic,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryMetricTile({
    required String label,
    required DecimalMoney money,
    required DecimalMoney overdueMoney,
    required String currencyCode,
    required AmountSemanticTone tone,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    return Container(
      constraints: const BoxConstraints(minWidth: 132.0),
      padding: const EdgeInsets.all(10.0),
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(
              fontSize: 12.0,
              fontWeight: FontWeight.w500,
              color: surfaces.mutedInk,
            ),
          ),
          const SizedBox(height: 4.0),
          SensitiveAmountText(
            money: money,
            currencyPrefix: currencyCode,
            tone: tone,
            style: const TextStyle(fontSize: 15.0, fontWeight: FontWeight.w700),
          ),
          if (overdueMoney.isPositive) ...<Widget>[
            const SizedBox(height: 4.0),
            Wrap(
              spacing: 4.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  '逾期',
                  style: TextStyle(
                    fontSize: 11.0,
                    fontWeight: FontWeight.w600,
                    color: semantic.dangerCrimson.foreground,
                  ),
                ),
                SensitiveAmountText(
                  money: overdueMoney,
                  currencyPrefix: currencyCode,
                  tone: AmountSemanticTone.dangerCrimson,
                  style: const TextStyle(
                    fontSize: 11.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchAndFilterCard(
    BuildContext context, {
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final FinanceOrderPageQueryDto q = state.filterQuery;
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();

    return Container(
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: HigTouchTargets.minInteractiveDimension,
            ),
            child: TextField(
              key: const ValueKey<String>('finance_orders_keyword_input'),
              controller: _keywordController,
              onChanged: cubit.onKeywordChangedDebounced,
              style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
              decoration: InputDecoration(
                hintText: '搜索单据标题或往来方（400ms 防抖）',
                hintStyle: TextStyle(
                  fontSize: 13.0,
                  color: surfaces.placeholderInk,
                ),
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
          // 单据类型筛选
          Wrap(
            spacing: 6.0,
            runSpacing: 6.0,
            children: <Widget>[
              _buildFilterChip(
                keyName: 'filter_type_all',
                label: '全部类型',
                selected: q.type == null,
                semantic: semantic,
                onTap: () => cubit.updateFilters(clearType: true),
              ),
              for (final FinanceOrderType t in FinanceOrderType.values)
                _buildFilterChip(
                  keyName: 'filter_type_${t.code}',
                  label: t.labelZh,
                  selected: q.type == t.code,
                  semantic: semantic,
                  onTap: () => cubit.updateFilters(type: t.code),
                ),
            ],
          ),
          const SizedBox(height: 8.0),
          // 生命周期状态 + 结算进度 + 逾期筛选
          Wrap(
            spacing: 6.0,
            runSpacing: 6.0,
            children: <Widget>[
              _buildFilterChip(
                keyName: 'filter_status_all',
                label: '全部状态',
                selected: q.status == null,
                semantic: semantic,
                onTap: () => cubit.updateFilters(clearStatus: true),
              ),
              for (final FinanceOrderLifecycleStatus s
                  in FinanceOrderLifecycleStatus.values)
                _buildFilterChip(
                  keyName: 'filter_status_${s.wireCode}',
                  label: s.labelZh,
                  selected: q.status == s.wireCode,
                  semantic: semantic,
                  onTap: () => cubit.updateFilters(status: s.wireCode),
                ),
              _buildFilterChip(
                keyName: 'filter_overdue_only',
                label: '仅看逾期',
                selected: q.overdueOnly,
                semantic: semantic,
                onTap: () => cubit.updateFilters(overdueOnly: !q.overdueOnly),
              ),
              for (final FinanceOrderSettlementState st
                  in FinanceOrderSettlementState.values)
                _buildFilterChip(
                  keyName: 'filter_settlement_${st.wireCode}',
                  label: st.labelZh,
                  selected: q.settlementState == st.wireCode,
                  semantic: semantic,
                  onTap: () => cubit.updateFilters(
                    settlementState:
                        q.settlementState == st.wireCode ? null : st.wireCode,
                    clearSettlementState: q.settlementState == st.wireCode,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrderListCard(
    BuildContext context, {
    required FinanceOrderDetailDto order,
    required bool isSelected,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final SemanticColorCard statusCard = _resolveLifecycleCard(order, semantic);

    return HigTouchTarget(
      key: ValueKey<String>('finance_order_item_${order.orderId}'),
      onTap: () {
        _closeSubPanel();
        context.read<FinanceOrdersCubit>().selectOrder(order.orderId);
      },
      child: Container(
        padding: const EdgeInsets.all(14.0),
        decoration: BoxDecoration(
          color: isSelected ? surfaces.selectedRowSurface : surfaces.cardPrimary,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: isSelected
                ? semantic.focusBlue.foreground
                : surfaces.cardDivider,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 8.0,
              runSpacing: 6.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                _buildPillBadge(
                  label: order.displayTypeLabel,
                  fg: semantic.orderIndigo.foreground,
                  bg: semantic.orderIndigo.tintSurface,
                ),
                _buildPillBadge(
                  label: order.displayStatusLabel,
                  fg: statusCard.foreground,
                  bg: statusCard.tintSurface,
                ),
                _buildPillBadge(
                  label: order.displaySettlementLabel,
                  fg: order.isReviewRequired
                      ? semantic.dangerCrimson.foreground
                      : semantic.neutralGraphite.foreground,
                  bg: order.isReviewRequired
                      ? semantic.dangerCrimson.tintSurface
                      : semantic.neutralGraphite.tintSurface,
                ),
                if (order.overdue)
                  _buildPillBadge(
                    label: '已逾期',
                    fg: semantic.dangerCrimson.foreground,
                    bg: semantic.dangerCrimson.tintSurface,
                  ),
                if (order.pendingEntryCount > 0)
                  _buildPillBadge(
                    label: '待确认 ${order.pendingEntryCount}',
                    fg: semantic.pendingAmber.foreground,
                    bg: semantic.pendingAmber.tintSurface,
                  ),
              ],
            ),
            const SizedBox(height: 8.0),
            Text(
              order.title,
              style: TextStyle(
                fontSize: 15.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 4.0),
            Text(
              '往来对象：${order.counterpartyName} · 单号 #${order.orderId} · v${order.version}',
              style: TextStyle(
                fontSize: 12.0,
                color: surfaces.secondaryInk,
              ),
            ),
            const SizedBox(height: 8.0),
            Wrap(
              spacing: 12.0,
              runSpacing: 6.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '待结清：',
                      style: TextStyle(
                        fontSize: 12.0,
                        color: surfaces.mutedInk,
                      ),
                    ),
                    _buildNullableMetricAmount(
                      money: order.pendingAmountMoney,
                      currencyCode: order.currencyCode,
                      tone: AmountSemanticTone.orderIndigo,
                      semantic: semantic,
                    ),
                  ],
                ),
                if (order.dueDate != null && order.dueDate!.isNotEmpty)
                  Text(
                    '到期日 ${order.dueDate}',
                    style: TextStyle(
                      fontSize: 12.0,
                      color: order.overdue
                          ? semantic.dangerCrimson.foreground
                          : surfaces.mutedInk,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────
  // 右栏 / 单栏详情工作台与折痕安全内联子面板路由
  // ──────────────────────────────────────────────────────────────

  Widget _buildDetailOrSubPanelPane(
    BuildContext context, {
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
    required bool showBackToListButton,
  }) {
    if (_subPanelMode == _InlineSubPanelMode.createOrder) {
      return _buildOrderFormPanel(
        context,
        state: state,
        semantic: semantic,
        isEditMode: false,
      );
    }
    if (_subPanelMode == _InlineSubPanelMode.editMetadata &&
        state.selectedOrderDetail != null) {
      return _buildOrderFormPanel(
        context,
        state: state,
        semantic: semantic,
        isEditMode: true,
      );
    }
    if (_subPanelMode == _InlineSubPanelMode.confirmDeleteEmptyOrder &&
        state.selectedOrderDetail != null) {
      return _buildCrimsonSecondaryConfirmPanel(
        context,
        semantic: semantic,
        title: '确认软删空单据 #${state.selectedOrderDetail!.orderId}？',
        description:
            '仅无任何流水历史（canDelete=true）的空单据允许软删除。删除后该单据将从活动单据列表中移除，操作将记入单据审计日志。',
        confirmKey: 'finance_order_confirm_remove_submit_btn',
        confirmLabel: '确认删除空单据',
        onConfirm: () async {
          final bool ok = await context
              .read<FinanceOrdersCubit>()
              .transitionSelectedOrder(FinanceOrderTransitionAction.remove);
          if (mounted && ok) {
            _closeSubPanel();
          }
        },
      );
    }
    if (_subPanelMode == _InlineSubPanelMode.confirmCloseOrder &&
        state.selectedOrderDetail != null) {
      return _buildCrimsonSecondaryConfirmPanel(
        context,
        semantic: semantic,
        title: '确认关闭归档单据 #${state.selectedOrderDetail!.orderId}？',
        description:
            '归档后单据将进入 CLOSE (1000) 只读状态，停止记入新的单内分录；如有需要后续仍可重新开启。',
        confirmKey: 'finance_order_confirm_close_submit_btn',
        confirmLabel: '确认关闭归档',
        isDanger: false,
        onConfirm: () async {
          final bool ok = await context
              .read<FinanceOrdersCubit>()
              .transitionSelectedOrder(FinanceOrderTransitionAction.close);
          if (mounted && ok) {
            _closeSubPanel();
          }
        },
      );
    }
    if (_subPanelMode == _InlineSubPanelMode.confirmVoidEntry &&
        _pendingVoidEntry != null) {
      final FinanceOrderEntryDto target = _pendingVoidEntry!;
      return _buildCrimsonSecondaryConfirmPanel(
        context,
        semantic: semantic,
        title: '确认作废单据分录 #${target.billId}？',
        description:
            '作废后分录「${target.title}」将移入已作废分录列表并回滚关联资金账户余额与单据待结清本金。',
        confirmKey: 'order_entry_confirm_void_submit_btn',
        confirmLabel: '确认作废分录',
        onConfirm: () async {
          final bool ok = await context
              .read<FinanceOrdersCubit>()
              .executeEntryLifecycleAction(
                entry: target,
                action: FinanceOrderEntryLifecycleAction.voidEntry,
              );
          if (mounted && ok) {
            _closeSubPanel();
          }
        },
      );
    }
    if (_subPanelMode == _InlineSubPanelMode.auditTimeline &&
        state.selectedOrderDetail != null) {
      return _buildAuditTimelinePanel(
        context,
        state: state,
        semantic: semantic,
      );
    }

    final FinanceOrderDetailDto? detail = state.selectedOrderDetail;
    if (detail == null) {
      if (state.isLoadingDetail) {
        return const Padding(
          padding: EdgeInsets.all(20.0),
          child: HigDecoupledPulseSkeleton(statusLabel: '正在加载单据详情…', placeholderBarCount: 4, enableLivePulse: false),
        );
      }
      final FortuneSurfacePalette surfaces = semantic.surfaces;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(
            '请从左侧列表选择一张单据查看 10 项十进制指标与分录工作台，或点击「+ 新建单据」立项。',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.0,
              color: surfaces.mutedInk,
            ),
          ),
        ),
      );
    }

    return _buildOrderDetailWorkbench(
      context,
      detail: detail,
      state: state,
      semantic: semantic,
      showBackToListButton: showBackToListButton,
    );
  }

  // ──────────────────────────────────────────────────────────────
  // 单据详情工作台：10 项十进制指标卡 + 4/5/5 胶囊 + CLOSE(1000)「+ 新建记账」+ 分录全生命周期
  // ──────────────────────────────────────────────────────────────

  Widget _buildOrderDetailWorkbench(
    BuildContext context, {
    required FinanceOrderDetailDto detail,
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
    required bool showBackToListButton,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
    final SemanticColorCard statusCard = _resolveLifecycleCard(detail, semantic);

    return ListView(
      key: ValueKey<String>('finance_order_detail_pane_${detail.orderId}'),
      padding: const EdgeInsets.all(14.0),
      children: <Widget>[
        if (showBackToListButton) ...<Widget>[
          Align(
            alignment: Alignment.centerLeft,
            child: HigButton(
              key: const ValueKey<String>('finance_order_back_to_list_btn'),
              label: '← 返回单据列表',
              variant: HigButtonVariant.secondary,
              onPressed: () {
                _closeSubPanel();
                cubit.clearSelectedOrder();
              },
            ),
          ),
          const SizedBox(height: 10.0),
        ],
        // 1. 头部元数据与状态流转栏
        Container(
          padding: const EdgeInsets.all(14.0),
          decoration: BoxDecoration(
            color: surfaces.cardPrimary,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: surfaces.cardDivider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: 8.0,
                runSpacing: 6.0,
                children: <Widget>[
                  _buildPillBadge(
                    label: detail.displayTypeLabel,
                    fg: semantic.orderIndigo.foreground,
                    bg: semantic.orderIndigo.tintSurface,
                  ),
                  _buildPillBadge(
                    label: '${detail.displayStatusLabel} (${detail.status})',
                    fg: statusCard.foreground,
                    bg: statusCard.tintSurface,
                  ),
                  _buildPillBadge(
                    label: detail.displaySettlementLabel,
                    fg: detail.isReviewRequired
                        ? semantic.dangerCrimson.foreground
                        : semantic.neutralGraphite.foreground,
                    bg: detail.isReviewRequired
                        ? semantic.dangerCrimson.tintSurface
                        : semantic.neutralGraphite.tintSurface,
                  ),
                  _buildPillBadge(
                    label: '乐观锁 v${detail.version}',
                    fg: semantic.editingSlate.foreground,
                    bg: semantic.editingSlate.tintSurface,
                  ),
                  if (detail.overdue)
                    _buildPillBadge(
                      label: '已逾期',
                      fg: semantic.dangerCrimson.foreground,
                      bg: semantic.dangerCrimson.tintSurface,
                    ),
                ],
              ),
              const SizedBox(height: 10.0),
              Text(
                detail.title,
                style: TextStyle(
                  fontSize: 18.0,
                  fontWeight: FontWeight.w700,
                  color: surfaces.headlineInk,
                ),
              ),
              const SizedBox(height: 6.0),
              Text(
                '单号 #${detail.orderId} · 往来对象：${detail.counterpartyName} · 币种：${detail.currencyCode}',
                style: TextStyle(
                  fontSize: 13.0,
                  color: surfaces.secondaryInk,
                ),
              ),
              if (detail.dueDate != null || detail.submitTime != null) ...<Widget>[
                const SizedBox(height: 4.0),
                Text(
                  <String>[
                    if (detail.dueDate != null) '到期日：${detail.dueDate}',
                    if (detail.submitTime != null) '立项：${detail.submitTime}',
                    if (detail.closeTime != null) '归档：${detail.closeTime}',
                  ].join(' · '),
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.mutedInk,
                  ),
                ),
              ],
              if (detail.remark != null && detail.remark!.isNotEmpty) ...<Widget>[
                const SizedBox(height: 6.0),
                Text(
                  '备注：${detail.remark}',
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.secondaryInk,
                  ),
                ),
              ],
              const SizedBox(height: 12.0),
              // 元数据编辑 / 生命周期流转 / 审计按钮栏（全部 >= 44x44pt）
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: <Widget>[
                  if (detail.canEdit)
                    HigButton(
                      key: const ValueKey<String>(
                        'finance_order_edit_metadata_btn',
                      ),
                      label: '编辑单据信息',
                      variant: HigButtonVariant.secondary,
                      onPressed: state.canWriteOrders
                          ? () => _openEditMetadataPanel(detail)
                          : null,
                    ),
                  if (detail.canClose)
                    HigButton(
                      key: const ValueKey<String>('finance_order_close_btn'),
                      label: '关闭归档',
                      variant: HigButtonVariant.secondary,
                      onPressed: state.canWriteOrders
                          ? () => setState(() {
                                _subPanelMode =
                                    _InlineSubPanelMode.confirmCloseOrder;
                              })
                          : null,
                    ),
                  if (detail.canReopen)
                    HigButton(
                      key: const ValueKey<String>('finance_order_reopen_btn'),
                      label: '重新开启',
                      onPressed: (!state.canWriteOrders ||
                              state.isSubmittingMutation)
                          ? null
                          : () => cubit.transitionSelectedOrder(
                                FinanceOrderTransitionAction.reopen,
                              ),
                    ),
                  // 严格仅当 canDelete == true 时显示空单软删入口，且走 58 色绯红二次确认！
                  if (detail.canDelete)
                    HigButton(
                      key: const ValueKey<String>('finance_order_remove_btn'),
                      label: '删除空单据',
                      variant: HigButtonVariant.danger,
                      onPressed: state.canWriteOrders
                          ? () => setState(() {
                                _subPanelMode =
                                    _InlineSubPanelMode.confirmDeleteEmptyOrder;
                              })
                          : null,
                    ),
                  HigButton(
                    key: const ValueKey<String>('finance_order_audit_btn'),
                    label: '操作审计',
                    variant: HigButtonVariant.secondary,
                    onPressed: () {
                      setState(() {
                        _subPanelMode = _InlineSubPanelMode.auditTimeline;
                      });
                      cubit.loadSelectedOrderAuditLogs();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),

        // 2. 正交历史核对 REVIEW_REQUIRED 人工确认解锁横幅
        if (detail.reconciliationStatus == 'REVIEW_REQUIRED' ||
            detail.isReviewRequired) ...<Widget>[
          const SizedBox(height: 12.0),
          Container(
            key: const ValueKey<String>('finance_order_review_required_banner'),
            padding: const EdgeInsets.all(14.0),
            decoration: BoxDecoration(
              color: semantic.pendingAmber.tintSurface,
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(color: semantic.pendingAmber.foreground),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '历史单据待人工核对（当前强制只读保护）',
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.pendingAmber.foreground,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  detail.reconciliationNote ??
                      detail.readOnlyReason ??
                      '该单据含历史迁移流水或待核对差额，确认无误后将解除只读保护（保持原生命周期状态不变）。',
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.primaryInk,
                  ),
                ),
                if (state.canWriteOrders &&
                    detail.reconciliationStatus ==
                        'REVIEW_REQUIRED') ...<Widget>[
                  const SizedBox(height: 10.0),
                  HigButton(
                    key: const ValueKey<String>(
                      'finance_order_reconciliation_confirm_btn',
                    ),
                    label: '确认核对无误 · 解除只读',
                    onPressed: state.isSubmittingMutation
                        ? null
                        : () => cubit.confirmSelectedOrderReconciliation(),
                  ),
                ],
              ],
            ),
          ),
        ],

        const SizedBox(height: 12.0),

        // 3. 10 项无损十进制金额指标卡（hideAmounts 全走 AmountMaskCubit，null 显示「— 待核对」）
        _buildTenMetricsGridCard(
          detail: detail,
          semantic: semantic,
        ),

        const SizedBox(height: 12.0),

        // 4. 显式 4/5/5 动作胶囊栏 或 CLOSE (1000) 归档态全姿态「+ 新建记账」纯净入口
        _buildActionCapsulesOrClosedQuickAddCard(
          context,
          detail: detail,
          state: state,
          semantic: semantic,
        ),

        const SizedBox(height: 12.0),

        // 5. 单内关联分录列表（ACTIVE | VOIDED | ALL）与分录级动作
        _buildOrderEntriesSectionCard(
          context,
          detail: detail,
          state: state,
          semantic: semantic,
        ),
      ],
    );
  }

  Widget _buildTenMetricsGridCard({
    required FinanceOrderDetailDto detail,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final String curr = detail.currencyCode;
    final List<(String, DecimalMoney?, AmountSemanticTone)> tenMetrics =
        <(String, DecimalMoney?, AmountSemanticTone)>[
      ('待结清余额', detail.pendingAmountMoney, AmountSemanticTone.orderIndigo),
      ('本金发生额', detail.issuedAmountMoney, AmountSemanticTone.neutral),
      ('本金已结清', detail.settledAmountMoney, AmountSemanticTone.positiveInflow),
      ('核销调整额', detail.adjustedAmountMoney, AmountSemanticTone.pendingAmber),
      ('累计流出', detail.outAmountMoney, AmountSemanticTone.negativeOutflow),
      ('累计流入', detail.inAmountMoney, AmountSemanticTone.positiveInflow),
      ('利息收入', detail.interestIncomeMoney, AmountSemanticTone.positiveInflow),
      ('利息支出', detail.interestExpenseMoney, AmountSemanticTone.negativeOutflow),
      ('手续费用', detail.feeAmountMoney, AmountSemanticTone.negativeOutflow),
      ('净成本/收益', detail.netCostOrIncomeMoney, AmountSemanticTone.neutral),
    ];

    return Container(
      key: const ValueKey<String>('finance_order_ten_metrics_card'),
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '单据十维资金核对指标 ($curr)',
            style: TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.w700,
              color: surfaces.primaryInk,
            ),
          ),
          const SizedBox(height: 10.0),
          Wrap(
            spacing: 10.0,
            runSpacing: 10.0,
            children: <Widget>[
              for (final (String label, DecimalMoney? val, AmountSemanticTone t)
                  in tenMetrics)
                Container(
                  constraints: const BoxConstraints(minWidth: 126.0),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10.0,
                    vertical: 8.0,
                  ),
                  decoration: BoxDecoration(
                    color: surfaces.insetSurface,
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: surfaces.mutedInk,
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      _buildNullableMetricAmount(
                        money: val,
                        currencyCode: curr,
                        tone: t,
                        semantic: semantic,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNullableMetricAmount({
    required DecimalMoney? money,
    required String currencyCode,
    required AmountSemanticTone tone,
    required FortuneSemanticTheme semantic,
  }) {
    if (money == null) {
      return BlocBuilder<AmountMaskCubit, AmountMaskState>(
        builder: (BuildContext context, AmountMaskState maskState) {
          final String text =
              maskState.hideAmounts ? '$currencyCode ••••' : '— 待核对';
          return Semantics(
            label: maskState.masker.formatSemanticsLabel(visibleLabel: text),
            excludeSemantics: true,
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: semantic.pendingAmber.foreground,
              ),
            ),
          );
        },
      );
    }
    return SensitiveAmountText(
      money: money,
      currencyPrefix: currencyCode,
      tone: tone,
      style: const TextStyle(fontSize: 14.0, fontWeight: FontWeight.w700),
    );
  }

  Widget _buildActionCapsulesOrClosedQuickAddCard(
    BuildContext context, {
    required FinanceOrderDetailDto detail,
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();

    // CLOSE (1000) 归档态：在全部五种硬件姿态下显式渲染 >= 44x44pt「+ 新建记账」按钮，
    // 点击彻底清空单据上下文并拉起纯净普通支出 QuickAdd！
    if (detail.isClosedArchived) {
      return Container(
        key: const ValueKey<String>('finance_order_closed_action_card'),
        padding: const EdgeInsets.all(14.0),
        decoration: BoxDecoration(
          color: surfaces.cardPrimary,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(color: surfaces.cardDivider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '单据已归档关闭（CLOSE = 1000）',
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              '当前单据已归档锁定不再新增单内分录。如需记录日常收支，可点击下方按钮打开不绑定任何单据的纯净普通记账台。',
              style: TextStyle(
                fontSize: 12.5,
                color: surfaces.secondaryInk,
              ),
            ),
            const SizedBox(height: 12.0),
            HigButton(
              key: const ValueKey<String>(
                'finance_order_closed_clean_quick_add_btn',
              ),
              label: '+ 新建记账',
              onPressed: state.canWriteOrders
                  ? cubit.launchCleanOrdinaryExpenseFromClosedOrder
                  : null,
            ),
          ],
        ),
      );
    }

    final List<EnrichedOrderActionCapsuleDto> capsules =
        state.enrichedActionCapsules;

    return Container(
      key: const ValueKey<String>('finance_order_action_capsules_card'),
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '单据记账动作（${detail.displayTypeLabel}）',
            style: TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.w700,
              color: surfaces.primaryInk,
            ),
          ),
          const SizedBox(height: 10.0),
          Wrap(
            spacing: 8.0,
            runSpacing: 8.0,
            children: <Widget>[
              for (final EnrichedOrderActionCapsuleDto capsule in capsules)
                _buildSingleActionCapsule(
                  context,
                  capsule: capsule,
                  semantic: semantic,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSingleActionCapsule(
    BuildContext context, {
    required EnrichedOrderActionCapsuleDto capsule,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final OrderActionCapability cap = capsule.capability;
    final bool enabled = capsule.isEnabled;

    // 禁用态（含 pendingAmount <= 0 时的 REIMBURSE / LOAN_RECOVER / LOAN_REPAY / WRITE_OFF）
    // 严格渲染为 58 色不透明禁用灰（disabledContainer + disabledForeground）！
    final Color bg = enabled
        ? (cap.orderComponent == OrderComponentKind.writeOff
            ? semantic.pendingAmber.tintSurface
            : semantic.orderIndigo.tintSurface)
        : surfaces.disabledContainer;
    final Color fg = enabled
        ? (cap.orderComponent == OrderComponentKind.writeOff
            ? semantic.pendingAmber.foreground
            : semantic.orderIndigo.foreground)
        : surfaces.disabledForeground;

    return HigTouchTarget(
      key: ValueKey<String>('order_action_capsule_${cap.actionCode}'),
      semanticsLabel: enabled
          ? '${cap.labelZh}（可记账）'
          : '${cap.labelZh}（已锁止：${capsule.disabledReasonZh}）',
      onTap: () =>
          context.read<FinanceOrdersCubit>().launchOrderActionQuickAdd(capsule),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(
            color: enabled ? fg : surfaces.cardDivider,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
          child: Center(
            widthFactor: 1.0,
            child: BalancedCjkLabel(
              cap.labelZh,
              maxLines: 2,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOrderEntriesSectionCard(
    BuildContext context, {
    required FinanceOrderDetailDto detail,
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();

    return Container(
      key: const ValueKey<String>('finance_order_entries_section'),
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8.0,
            runSpacing: 8.0,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                '单内关联分录（共 ${state.totalEntries} 笔）',
                style: TextStyle(
                  fontSize: 14.0,
                  fontWeight: FontWeight.w700,
                  color: surfaces.primaryInk,
                ),
              ),
              Wrap(
                spacing: 6.0,
                runSpacing: 6.0,
                children: <Widget>[
                  for (final FinanceOrderEntryStatusFilter f
                      in FinanceOrderEntryStatusFilter.values)
                    _buildFilterChip(
                      keyName: 'entry_status_filter_${f.wireCode}',
                      label: f.labelZh,
                      selected: state.entryStatusFilter == f,
                      semantic: semantic,
                      onTap: () => cubit.switchEntryStatusFilter(f),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12.0),
          if (state.isLoadingEntries && state.entries.isEmpty)
            const HigDecoupledPulseSkeleton(statusLabel: '正在加载单内分录…', placeholderBarCount: 2, enableLivePulse: false)
          else if (state.entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0),
              child: Text(
                '当前筛选下暂无关联分录流水。',
                style: TextStyle(fontSize: 13.0, color: surfaces.mutedInk),
              ),
            )
          else
            for (final FinanceOrderEntryDto entry in state.entries) ...<Widget>[
              _buildSingleEntryCard(
                context,
                detail: detail,
                entry: entry,
                isHighlighted: state.highlightedEntryBillId == entry.billId,
                canWriteOrders: state.canWriteOrders,
                isBusy: state.isSubmittingMutation,
                semantic: semantic,
              ),
              const SizedBox(height: 10.0),
            ],
        ],
      ),
    );
  }

  Widget _buildSingleEntryCard(
    BuildContext context, {
    required FinanceOrderDetailDto detail,
    required FinanceOrderEntryDto entry,
    required bool isHighlighted,
    required bool canWriteOrders,
    required bool isBusy,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
    final SignedBillAccountingDisplay accounting =
        entry.toFortuneBillDto().resolveAccountingDisplay();
    final AmountSemanticTone amountTone = switch (accounting.flowDirection) {
      AccountingFlowDirection.inflow => AmountSemanticTone.positiveInflow,
      AccountingFlowDirection.outflow => AmountSemanticTone.negativeOutflow,
      AccountingFlowDirection.transfer => AmountSemanticTone.transfer,
      AccountingFlowDirection.neutral => AmountSemanticTone.neutral,
    };

    final bool editEnabled = canWriteOrders &&
        !detail.isClosedArchived &&
        !detail.isReviewRequired &&
        entry.canEditInV2;

    return Container(
      key: ValueKey<String>('order_entry_card_${entry.billId}'),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color:
            isHighlighted ? surfaces.selectedRowSurface : surfaces.insetSurface,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(
          color: isHighlighted
              ? semantic.focusBlue.foreground
              : surfaces.cardDivider,
          width: isHighlighted ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 6.0,
            runSpacing: 6.0,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              _buildPillBadge(
                label: entry.displayComponentLabel,
                fg: semantic.orderIndigo.foreground,
                bg: semantic.orderIndigo.tintSurface,
              ),
              _buildPillBadge(
                label:
                    BillTypeCapability.registry[entry.billType]?.labelZh ?? '流水',
                fg: semantic.neutralGraphite.foreground,
                bg: semantic.neutralGraphite.tintSurface,
              ),
              if (!entry.confirm)
                _buildPillBadge(
                  label: '待确认入账',
                  fg: semantic.pendingAmber.foreground,
                  bg: semantic.pendingAmber.tintSurface,
                ),
              if (!entry.include)
                _buildPillBadge(
                  label: '不计入统计',
                  fg: semantic.editingSlate.foreground,
                  bg: semantic.editingSlate.tintSurface,
                ),
              if (entry.recycleBin)
                _buildPillBadge(
                  label: '已作废',
                  fg: semantic.dangerCrimson.foreground,
                  bg: semantic.dangerCrimson.tintSurface,
                ),
              if (isHighlighted)
                _buildPillBadge(
                  label: '已定位 #${entry.billId}',
                  fg: semantic.focusBlue.foreground,
                  bg: semantic.focusBlue.tintSurface,
                ),
            ],
          ),
          const SizedBox(height: 8.0),
          Wrap(
            spacing: 10.0,
            runSpacing: 6.0,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                '${entry.title}（#${entry.billId}）',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: surfaces.primaryInk,
                ),
              ),
              Wrap(
                spacing: 4.0,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  if (accounting.semanticPrefix.isNotEmpty)
                    Text(
                      accounting.semanticPrefix,
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color: surfaces.secondaryInk,
                      ),
                    ),
                  SensitiveAmountText(
                    money: accounting.signedDisplayMoney,
                    currencyPrefix: entry.currencyCode,
                    forcePlusSign: accounting.forcePlusSign,
                    tone: amountTone,
                    style: const TextStyle(
                      fontSize: 15.0,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4.0),
          Text(
            '${entry.tradeTime} · ${entry.accountId == null ? "无资金账户（核销/豁免）" : (entry.accountName.isEmpty ? "账户 #${entry.accountId}" : entry.accountName)}',
            style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
          ),
          if (entry.remark != null && entry.remark!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4.0),
            Text(
              '备注：${entry.remark}',
              style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
            ),
          ],
          const SizedBox(height: 10.0),
          // 分录级 >= 44x44pt 操作按钮栏
          Wrap(
            spacing: 6.0,
            runSpacing: 6.0,
            children: <Widget>[
              if (entry.hasFile)
                HigButton(
                  key: ValueKey<String>(
                    'order_entry_files_btn_${entry.billId}',
                  ),
                  label: '查看票据',
                  variant: HigButtonVariant.secondary,
                  onPressed: () => cubit.openEntryAttachmentsLightbox(entry),
                ),
              if (!entry.recycleBin && (!entry.confirm || entry.canConfirm))
                HigButton(
                  key: ValueKey<String>(
                    'order_entry_confirm_btn_${entry.billId}',
                  ),
                  label: '确认入账',
                  onPressed: (!canWriteOrders || isBusy)
                      ? null
                      : () => cubit.executeEntryLifecycleAction(
                            entry: entry,
                            action: FinanceOrderEntryLifecycleAction.confirm,
                          ),
                ),
              if (!entry.recycleBin && entry.confirm && entry.canUnconfirm)
                HigButton(
                  key: ValueKey<String>(
                    'order_entry_unconfirm_btn_${entry.billId}',
                  ),
                  label: '撤销确认',
                  variant: HigButtonVariant.secondary,
                  onPressed: (!canWriteOrders || isBusy)
                      ? null
                      : () => cubit.executeEntryLifecycleAction(
                            entry: entry,
                            action: FinanceOrderEntryLifecycleAction.unconfirm,
                          ),
                ),
              if (!entry.recycleBin)
                HigButton(
                  key: ValueKey<String>(
                    'order_entry_include_btn_${entry.billId}',
                  ),
                  label: entry.include ? '设为不计统计' : '恢复计入统计',
                  variant: HigButtonVariant.secondary,
                  onPressed: (!canWriteOrders ||
                          isBusy ||
                          detail.isClosedArchived ||
                          detail.isReviewRequired)
                      ? null
                      : () => cubit.toggleEntryInclude(entry),
                ),
              // 编辑按钮：orderLedgerVersion == 0 呈 58 色禁用灰并点击给出只读提示
              _buildEntrySmallActionCapsule(
                keyName: 'order_entry_edit_btn_${entry.billId}',
                label: entry.isLegacyLedgerV0ReadOnly ? '编辑(旧V0禁改)' : '编辑',
                enabled: editEnabled && !isBusy,
                semantic: semantic,
                onTap: () => cubit.launchEditOrderEntry(entry),
              ),
              // 复制同款按钮：实时重拉父单据 allowedEntryActions 白名单精确匹配，缺失 100% 硬阻断！
              _buildEntrySmallActionCapsule(
                keyName: 'order_entry_copy_btn_${entry.billId}',
                label: '复制同款',
                enabled: canWriteOrders &&
                    !isBusy &&
                    !detail.isClosedArchived &&
                    !detail.isReviewRequired,
                semantic: semantic,
                onTap: () => cubit.launchCopyOrderEntryStrict(entry),
              ),
              if (!entry.recycleBin && entry.canVoid)
                HigButton(
                  key: ValueKey<String>('order_entry_void_btn_${entry.billId}'),
                  label: '作废',
                  variant: HigButtonVariant.danger,
                  onPressed: (!canWriteOrders || isBusy)
                      ? null
                      : () => setState(() {
                            _pendingVoidEntry = entry;
                            _subPanelMode =
                                _InlineSubPanelMode.confirmVoidEntry;
                          }),
                ),
              if (entry.recycleBin && entry.canRestore)
                HigButton(
                  key: ValueKey<String>(
                    'order_entry_restore_btn_${entry.billId}',
                  ),
                  label: '恢复分录',
                  onPressed: (!canWriteOrders || isBusy)
                      ? null
                      : () => cubit.executeEntryLifecycleAction(
                            entry: entry,
                            action: FinanceOrderEntryLifecycleAction.restore,
                          ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────
  // 折痕安全内联子面板 1：新建单据 / 编辑单据元数据（严格仅绑定 FortunePayee，锁 type，有流水历史锁往来方）
  // ──────────────────────────────────────────────────────────────

  Widget _buildOrderFormPanel(
    BuildContext context, {
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
    required bool isEditMode,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool lockType = isEditMode;
    final bool lockCounterparty =
        isEditMode && state.selectedOrderHasEntryHistory;

    return ListView(
      key: ValueKey<String>(
        isEditMode ? 'finance_order_edit_panel' : 'finance_order_create_panel',
      ),
      padding: const EdgeInsets.all(16.0),
      children: <Widget>[
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              isEditMode
                  ? '编辑单据信息 #${state.selectedOrderDetail?.orderId ?? ""}'
                  : '新建报销或借贷单据',
              style: TextStyle(
                fontSize: 17.0,
                fontWeight: FontWeight.w700,
                color: surfaces.headlineInk,
              ),
            ),
            HigButton(
              key: const ValueKey<String>('finance_order_form_cancel_btn'),
              label: '取消返回',
              variant: HigButtonVariant.secondary,
              onPressed: _closeSubPanel,
            ),
          ],
        ),
        const SizedBox(height: 14.0),
        Container(
          padding: const EdgeInsets.all(14.0),
          decoration: BoxDecoration(
            color: surfaces.cardPrimary,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: surfaces.cardDivider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                lockType ? '单据业务类型（创建后永久锁定不可修改）' : '单据业务类型（必选）',
                style: TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w600,
                  color: surfaces.secondaryInk,
                ),
              ),
              const SizedBox(height: 8.0),
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: <Widget>[
                  for (final FinanceOrderType t in FinanceOrderType.values)
                    _buildFilterChip(
                      keyName: 'order_form_type_${t.code}',
                      label: t.labelZh,
                      selected: _formSelectedType == t.code,
                      enabled: !lockType,
                      semantic: semantic,
                      onTap: lockType
                          ? null
                          : () => setState(() {
                                _formSelectedType = t.code;
                              }),
                    ),
                ],
              ),
              const SizedBox(height: 14.0),
              _buildLabeledTextField(
                keyName: 'order_form_title_input',
                label: '单据标题（必填，1~50 字）',
                hint: '例如：上海差旅报销 / 借给王明周转',
                controller: _formTitleController,
                enabled: true,
                semantic: semantic,
              ),
              const SizedBox(height: 14.0),
              Text(
                lockCounterparty
                    ? '往来对象（已有有效或作废流水历史，往来方已锁定不可修改）'
                    : '往来对象（仅绑定启用商户 FortunePayee，或手输新往来方名称）',
                style: TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w600,
                  color: lockCounterparty
                      ? semantic.pendingAmber.foreground
                      : surfaces.secondaryInk,
                ),
              ),
              const SizedBox(height: 8.0),
              if (state.enabledPayees.isNotEmpty) ...<Widget>[
                Wrap(
                  spacing: 6.0,
                  runSpacing: 6.0,
                  children: <Widget>[
                    for (final FinanceOrderCounterpartyPayeeOptionDto payee
                        in state.enabledPayees)
                      _buildFilterChip(
                        keyName: 'order_form_payee_chip_${payee.payeeId}',
                        label: payee.payeeName,
                        selected: _formSelectedPayeeId == payee.payeeId,
                        enabled: !lockCounterparty,
                        semantic: semantic,
                        onTap: lockCounterparty
                            ? null
                            : () => setState(() {
                                  if (_formSelectedPayeeId == payee.payeeId) {
                                    _formSelectedPayeeId = null;
                                  } else {
                                    _formSelectedPayeeId = payee.payeeId;
                                    _formCounterpartyNameController.text =
                                        payee.payeeName;
                                  }
                                }),
                      ),
                  ],
                ),
                const SizedBox(height: 8.0),
              ],
              _buildLabeledTextField(
                keyName: 'order_form_counterparty_input',
                label: _formSelectedPayeeId != null
                    ? '已绑定商户 #$_formSelectedPayeeId（修改文字将转为自定义新往来方）'
                    : '往来对象名称（必填，1~64 字）',
                hint: '输入往来公司、客户或债权债务对象名称',
                controller: _formCounterpartyNameController,
                enabled: !lockCounterparty,
                semantic: semantic,
                onChanged: (String typed) {
                  // 手输自定义往来方名称时若偏离已选商户名，自动置 counterpartyId = null
                  if (_formSelectedPayeeId != null) {
                    FinanceOrderCounterpartyPayeeOptionDto? bound;
                    for (final FinanceOrderCounterpartyPayeeOptionDto p
                        in state.enabledPayees) {
                      if (p.payeeId == _formSelectedPayeeId) {
                        bound = p;
                        break;
                      }
                    }
                    if (bound == null || bound.payeeName != typed.trim()) {
                      setState(() {
                        _formSelectedPayeeId = null;
                      });
                    }
                  }
                },
              ),
              const SizedBox(height: 14.0),
              _buildLabeledTextField(
                keyName: 'order_form_due_date_input',
                label: '预计结清/到期日（选填，格式 yyyy-MM-dd）',
                hint: '2026-12-31',
                controller: _formDueDateController,
                enabled: true,
                semantic: semantic,
              ),
              const SizedBox(height: 14.0),
              _buildLabeledTextField(
                keyName: 'order_form_remark_input',
                label: '单据备注（选填，<= 512 字）',
                hint: '补充合同编号、报销事由或还款约定',
                controller: _formRemarkController,
                enabled: true,
                maxLines: 3,
                semantic: semantic,
              ),
              const SizedBox(height: 16.0),
              HigButton(
                key: const ValueKey<String>('finance_order_form_submit_btn'),
                label: state.isSubmittingMutation
                    ? '提交中…'
                    : (isEditMode ? '保存元数据修改' : '确认立项（草稿）'),
                expandFullWidth: true,
                onPressed: state.isSubmittingMutation
                    ? null
                    : (isEditMode ? _submitEditMetadata : _submitCreateOrder),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ──────────────────────────────────────────────────────────────
  // 折痕安全内联子面板 2：58 色绯红高危二次确认面板（空单软删 / 归档 / 分录作废）
  // ──────────────────────────────────────────────────────────────

  Widget _buildCrimsonSecondaryConfirmPanel(
    BuildContext context, {
    required FortuneSemanticTheme semantic,
    required String title,
    required String description,
    required String confirmKey,
    required String confirmLabel,
    required Future<void> Function() onConfirm,
    bool isDanger = true,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final SemanticColorCard accent =
        isDanger ? semantic.dangerCrimson : semantic.orderIndigo;

    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: surfaces.cardPrimary,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: accent.foreground, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _buildPillBadge(
                label: isDanger ? '高危不可逆操作二次确认' : '状态流转确认',
                fg: accent.foreground,
                bg: accent.tintSurface,
              ),
              const SizedBox(height: 10.0),
              Text(
                title,
                style: TextStyle(
                  fontSize: 17.0,
                  fontWeight: FontWeight.w700,
                  color: surfaces.headlineInk,
                ),
              ),
              const SizedBox(height: 8.0),
              Text(
                description,
                style: TextStyle(
                  fontSize: 13.5,
                  color: surfaces.secondaryInk,
                ),
              ),
              const SizedBox(height: 16.0),
              Wrap(
                spacing: 10.0,
                runSpacing: 10.0,
                children: <Widget>[
                  HigButton(
                    key: const ValueKey<String>(
                      'finance_order_secondary_cancel_btn',
                    ),
                    label: '取消返回',
                    variant: HigButtonVariant.secondary,
                    onPressed: _closeSubPanel,
                  ),
                  HigButton(
                    key: ValueKey<String>(confirmKey),
                    label: confirmLabel,
                    variant: isDanger
                        ? HigButtonVariant.danger
                        : HigButtonVariant.primary,
                    onPressed: onConfirm,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ──────────────────────────────────────────────────────────────
  // 折痕安全内联子面板 3：单据操作审计时间线
  // ──────────────────────────────────────────────────────────────

  Widget _buildAuditTimelinePanel(
    BuildContext context, {
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    return ListView(
      key: const ValueKey<String>('finance_order_audit_panel'),
      padding: const EdgeInsets.all(16.0),
      children: <Widget>[
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              '单据操作审计时间线 #${state.selectedOrderDetail?.orderId ?? ""}',
              style: TextStyle(
                fontSize: 17.0,
                fontWeight: FontWeight.w700,
                color: surfaces.headlineInk,
              ),
            ),
            HigButton(
              key: const ValueKey<String>('finance_order_audit_back_btn'),
              label: '返回单据详情',
              variant: HigButtonVariant.secondary,
              onPressed: _closeSubPanel,
            ),
          ],
        ),
        const SizedBox(height: 12.0),
        if (state.isLoadingAudit)
          const HigDecoupledPulseSkeleton(statusLabel: '正在加载审计记录…', enableLivePulse: false)
        else if (state.auditLogs.isEmpty)
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: surfaces.cardPrimary,
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(color: surfaces.cardDivider),
            ),
            child: Text(
              '暂无审计记录。',
              style: TextStyle(fontSize: 13.0, color: surfaces.mutedInk),
            ),
          )
        else
          for (final FinanceOrderAuditItemDto log in state.auditLogs) ...<Widget>[
            Container(
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: surfaces.cardPrimary,
                borderRadius: BorderRadius.circular(14.0),
                border: Border.all(color: surfaces.cardDivider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 4.0,
                    children: <Widget>[
                      _buildPillBadge(
                        label: log.action,
                        fg: semantic.orderIndigo.foreground,
                        bg: semantic.orderIndigo.tintSurface,
                      ),
                      if (log.billId != null)
                        _buildPillBadge(
                          label: '分录 #${log.billId}',
                          fg: semantic.neutralGraphite.foreground,
                          bg: semantic.neutralGraphite.tintSurface,
                        ),
                    ],
                  ),
                  const SizedBox(height: 6.0),
                  Text(
                    '时间：${log.createTime} · 操作人 ID：${log.creatorId ?? "—"}',
                    style: TextStyle(
                      fontSize: 12.0,
                      color: surfaces.secondaryInk,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8.0),
          ],
      ],
    );
  }

  // ── 通用原子视觉构件 ──

  Widget _buildStatusBanner({
    required FortuneSemanticTheme semantic,
    required SemanticColorCard card,
    required String text,
  }) {
    return Container(
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: card.tintSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: card.foreground),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13.0,
          fontWeight: FontWeight.w600,
          color: card.foreground,
        ),
      ),
    );
  }

  Widget _buildPillBadge({
    required String label,
    required Color fg,
    required Color bg,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: fg,
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String keyName,
    required String label,
    required bool selected,
    required FortuneSemanticTheme semantic,
    VoidCallback? onTap,
    bool enabled = true,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final Color bg = !enabled
        ? surfaces.disabledContainer
        : (selected
            ? semantic.focusBlue.tintSurface
            : surfaces.insetSurface);
    final Color fg = !enabled
        ? surfaces.disabledForeground
        : (selected ? semantic.focusBlue.foreground : surfaces.secondaryInk);

    return HigTouchTarget(
      key: ValueKey<String>(keyName),
      selected: selected,
      onTap: enabled ? onTap : null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10.0),
          border: Border.all(
            color: (enabled && selected)
                ? semantic.focusBlue.foreground
                : surfaces.cardDivider,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
          child: Center(
            widthFactor: 1.0,
            child: BalancedCjkLabel(
              label,
              maxLines: 2,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: fg,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEntrySmallActionCapsule({
    required String keyName,
    required String label,
    required bool enabled,
    required FortuneSemanticTheme semantic,
    required VoidCallback onTap,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final Color bg = enabled ? surfaces.cardPrimary : surfaces.disabledContainer;
    final Color fg =
        enabled ? semantic.focusBlue.foreground : surfaces.disabledForeground;

    return HigTouchTarget(
      key: ValueKey<String>(keyName),
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10.0),
          border: Border.all(
            color: enabled ? surfaces.inputBorder : surfaces.cardDivider,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 9.0),
          child: Center(
            widthFactor: 1.0,
            child: BalancedCjkLabel(
              label,
              maxLines: 2,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabeledTextField({
    required String keyName,
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool enabled,
    required FortuneSemanticTheme semantic,
    int maxLines = 1,
    ValueChanged<String>? onChanged,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: surfaces.secondaryInk,
          ),
        ),
        const SizedBox(height: 6.0),
        ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: HigTouchTargets.minInteractiveDimension,
          ),
          child: TextField(
            key: ValueKey<String>(keyName),
            controller: controller,
            enabled: enabled,
            readOnly: !enabled,
            maxLines: maxLines,
            onChanged: onChanged,
            style: TextStyle(
              fontSize: 14.0,
              color: enabled ? surfaces.primaryInk : surfaces.disabledForeground,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                fontSize: 13.0,
                color: surfaces.placeholderInk,
              ),
              filled: true,
              fillColor:
                  enabled ? surfaces.insetSurface : surfaces.disabledContainer,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 11.0,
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
        ),
      ],
    );
  }

  static SemanticColorCard _resolveLifecycleCard(
    FinanceOrderDetailDto order,
    FortuneSemanticTheme semantic,
  ) {
    if (order.status == 1000) {
      return semantic.neutralGraphite;
    }
    if (order.status == 200) {
      return semantic.systemSuccessTeal;
    }
    return semantic.pendingAmber;
  }
}

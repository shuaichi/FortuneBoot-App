import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/money/decimal_money.dart';
import 'package:fortuneboot/core/security/amount_mask_cubit.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/finance_orders/application/finance_orders_cubit.dart';
import 'package:fortuneboot/features/finance_orders/data/finance_orders_models_and_service.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

enum _InlineSubPanelMode {
  none,
  confirmDeleteEmptyOrder,
  confirmCloseOrder,
  confirmVoidEntry,
  auditTimeline,
}

/// `L2` 报销与借贷单据 V2 五姿态六档布局自适应主舞台工作台（Views 4.2 ~ 4.3，闭合门禁 `G-M4-01`、`G-M4-02`、`G-M4-03` 与 `UI-P2`）。
///
/// 【工程约束 / 防误报】
/// 1. 全量色彩 100% 取自 `FortuneSemanticTheme` 58 色注册白名单（0 `Colors.*`、0 野生十六进制）；
/// 2. 顶部汇总卡、列表待结清额、详情 10 项十进制指标卡、分录金额、核对工作台 5 金额与 `30011` CAS 差异卡全部经
///    `SensitiveAmountText` / `AmountMaskCubit` 渲染；页内分页 `FinanceOrderAuditVo` 在折叠摘要与展开原始 JSON 双态下
///    统一经 `FinanceOrderAuditJsonRedactor` 递归脱敏（不扩增 `BusinessModalKind` 16 项枚举）；
/// 3. 客户端显式覆写正交核对只读保护（`reconciliationStatus != 'READY'` 或 `pendingAmount == null`）：
///    屏蔽全部可点击分录记账胶囊、元数据编辑、归档/重开/删除与分录写按钮，仅留 `OWNER/ACTOR`「确认核对无误」与三角色常驻「导出核对 CSV」；
/// 4. 逾期判定与到期日选择器今日基准 100% 服从单实例 `ServerTimezoneDateResolver`（`TrustedServerClockTracker + serverTimezone`），绝不读取手机本地时区；
/// 5. 单据表单内的常用商户选择收拢为 `FbPickerSummaryRow` + `FbSearchablePickerSheet`，消灭多商户药丸墙。
class FinanceOrdersScreen extends StatefulWidget {
  const FinanceOrdersScreen({
    super.key,
    this.autoLoadOnMount = true,
    this.showInlineTopActionBar = true,
  });

  final bool autoLoadOnMount;

  /// 独立测试挂载时默认渲染紧凑顶栏动作区；在 `AdaptivePostureShell` 顶栏已承载动作时设为 `false`。
  final bool showInlineTopActionBar;

  /// 顶栏右上角高频 `+`（新建单据）与 `⋯`（待核对单据台 / 导出核对明细 CSV）操作组。
  static Widget buildTopBarActions({
    required BuildContext context,
    required FinanceOrdersCubit cubit,
  }) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    return BlocBuilder<FinanceOrdersCubit, FinanceOrdersState>(
      bloc: cubit,
      builder: (BuildContext ctx, FinanceOrdersState state) {
        final bool canWrite = state.canWriteOrders;
        final int issueCount = (state.summary?.reviewRequiredCount ?? 0) +
            (state.summary?.orphanLegacyBillCount ?? 0);

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            HigTouchTarget(
              key: const ValueKey<String>('finance_orders_create_btn'),
              semanticsLabel: canWrite ? ctx.tr('新建单据', 'New Order') : ctx.tr('新建单据（访客角色已禁用）', 'New Order (Read-Only)'),
              onTap: cubit.openCreateOrderSheet,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: canWrite
                      ? semantic.focusBlue.tintSurface
                      : surfaces.disabledContainer,
                  borderRadius: BorderRadius.circular(18.0),
                ),
                child: SizedBox(
                  width: 34.0,
                  height: 34.0,
                  child: Icon(
                    Icons.add_rounded,
                    size: 20.0,
                    color: canWrite
                        ? semantic.focusBlue.foreground
                        : surfaces.disabledForeground,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4.0),
            HigTouchTarget(
              key: const ValueKey<String>('finance_orders_top_more_menu_btn'),
              semanticsLabel: issueCount > 0
                  ? ctx.tr('单据更多操作（待核对 $issueCount 项）', 'More Order Actions ($issueCount pending review)')
                  : ctx.tr('单据更多操作', 'More Order Actions'),
              onTap: () => _showOrdersMoreActionsSheet(ctx, cubit),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: <Widget>[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: surfaces.insetSurface,
                      borderRadius: BorderRadius.circular(18.0),
                    ),
                    child: SizedBox(
                      width: 34.0,
                      height: 34.0,
                      child: Icon(
                        Icons.more_horiz_rounded,
                        size: 19.0,
                        color: surfaces.primaryInk,
                      ),
                    ),
                  ),
                  if (issueCount > 0)
                    Positioned(
                      right: -1.0,
                      top: -1.0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: semantic.dangerCrimson.solidFill,
                          borderRadius: BorderRadius.circular(999.0),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4.5,
                            vertical: 1.0,
                          ),
                          child: Text(
                            '$issueCount',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: semantic.dangerCrimson.onSolidForeground,
                              fontFeatures: HigTextStyles.tabularFigureFeatures,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  static Future<void> _showOrdersMoreActionsSheet(
    BuildContext context,
    FinanceOrdersCubit cubit,
  ) async {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    await showFbAdaptivePickerOverlay<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return BlocBuilder<FinanceOrdersCubit, FinanceOrdersState>(
          bloc: cubit,
          builder: (BuildContext ctx, FinanceOrdersState state) {
            final int issueCount = (state.summary?.reviewRequiredCount ?? 0) +
                (state.summary?.orphanLegacyBillCount ?? 0);
            final bool canExport =
                state.canExportReconciliationCsv &&
                !state.isExportingReconciliationCsv;

            return Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: BalancedCjkLabel(
                          sheetCtx.tr('单据更多操作', 'Order Tools'),
                          style: TextStyle(
                            fontSize: 16.0,
                            fontWeight: FontWeight.w700,
                            color: surfaces.primaryInk,
                          ),
                        ),
                      ),
                      HigSheetCloseButton(
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12.0),
                  HigGroupedSectionCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        HigCupertinoPressableRow(
                          rowKey: const ValueKey<String>(
                            'finance_orders_open_recon_workbench_btn',
                          ),
                          semanticsLabel: issueCount > 0
                              ? sheetCtx.tr('待核对单据台（$issueCount 项待核对）', 'Reconciliation Desk ($issueCount pending)')
                              : sheetCtx.tr('待核对单据台', 'Reconciliation Desk'),
                          onTap: () {
                            Navigator.of(sheetCtx).pop();
                            cubit.openReconciliationWorkbench();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                              vertical: 12.0,
                            ),
                            child: Row(
                              children: <Widget>[
                                HigSquircleIconBadge(
                                  icon: Icons.fact_check_outlined,
                                  customCard: issueCount > 0
                                      ? semantic.dangerCrimson
                                      : semantic.orderIndigo,
                                ),
                                const SizedBox(width: 12.0),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      BalancedCjkLabel(
                                        issueCount > 0
                                            ? sheetCtx.tr('待核对单据台 ($issueCount)', 'Reconciliation Desk ($issueCount)')
                                            : sheetCtx.tr('待核对单据台', 'Reconciliation Desk'),
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          color: surfaces.primaryInk,
                                        ),
                                      ),
                                      const SizedBox(height: 2.0),
                                      Text(
                                        sheetCtx.tr('核实历史迁移差异或未关联单据流水', 'Verify historical variances or unlinked entries'),
                                        style: TextStyle(
                                          fontSize: 12.0,
                                          color: surfaces.secondaryInk,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18.0,
                                  color: surfaces.mutedInk,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const HigInsetHairline(),
                        HigCupertinoPressableRow(
                          rowKey: const ValueKey<String>(
                            'finance_orders_export_csv_btn',
                          ),
                          semanticsLabel: sheetCtx.tr('导出核对明细 (CSV)', 'Export Reconciliation CSV'),
                          onTap: canExport
                              ? () {
                                  Navigator.of(sheetCtx).pop();
                                  cubit.exportReconciliationCsv();
                                }
                              : null,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                              vertical: 12.0,
                            ),
                            child: Row(
                              children: <Widget>[
                                HigSquircleIconBadge(
                                  icon: Icons.ios_share_rounded,
                                  customCard: semantic.systemSuccessTeal,
                                ),
                                const SizedBox(width: 12.0),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      BalancedCjkLabel(
                                        state.isExportingReconciliationCsv
                                            ? sheetCtx.tr('正在导出核对明细…', 'Exporting Reconciliation CSV…')
                                            : sheetCtx.tr('导出核对明细 (CSV)', 'Export Reconciliation CSV'),
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          color: canExport
                                              ? surfaces.primaryInk
                                              : surfaces.disabledForeground,
                                        ),
                                      ),
                                      const SizedBox(height: 2.0),
                                      Text(
                                        sheetCtx.tr('生成 UTF-8 对账明细表格用于留档复核', 'Generate UTF-8 reconciliation table for audit'),
                                        style: TextStyle(
                                          fontSize: 12.0,
                                          color: surfaces.secondaryInk,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18.0,
                                  color: surfaces.mutedInk,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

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

  int _hydratedSheetRevision = -1;

  void _syncSheetControllersFromState(FinanceOrdersState state) {
    if (_hydratedSheetRevision == state.orderFormSheetRevision) {
      return;
    }
    _hydratedSheetRevision = state.orderFormSheetRevision;
    if (state.orderFormSheetMode == FinanceOrderFormSheetMode.create) {
      _formSelectedType = state.filterQuery.type ?? 1;
      _formSelectedPayeeId = null;
      _formTitleController.clear();
      _formCounterpartyNameController.clear();
      _formDueDateController.clear();
      _formRemarkController.clear();
    } else if (state.orderFormSheetMode == FinanceOrderFormSheetMode.edit &&
        state.selectedOrderDetail != null) {
      final FinanceOrderDetailDto detail = state.selectedOrderDetail!;
      _formSelectedType = detail.type;
      _formSelectedPayeeId = detail.counterpartyId;
      _formTitleController.text = detail.title;
      _formCounterpartyNameController.text = detail.counterpartyName;
      _formDueDateController.text = detail.dueDate ?? '';
      _formRemarkController.text = detail.remark ?? '';
    }
  }

  void _openEditMetadataPanel(FinanceOrderDetailDto detail) {
    context.read<FinanceOrdersCubit>().openEditOrderSheet(detail);
  }

  void _closeSubPanel() {
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
    if (cubit.state.isOrderFormSheetOpen) {
      cubit.closeOrderFormSheet();
    }
    setState(() {
      _subPanelMode = _InlineSubPanelMode.none;
      _pendingVoidEntry = null;
    });
  }

  Future<void> _openFormPayeePicker({
    required BuildContext context,
    required List<FinanceOrderCounterpartyPayeeOptionDto> enabledPayees,
  }) async {
    const int clearSentinel = -1;
    final List<FbPickerOption<int>> options = <FbPickerOption<int>>[
      FbPickerOption<int>(
        value: clearSentinel,
        label: context.tr('自定义输入新往来方', 'Enter Custom Counterparty'),
        subtitle: context.tr('不关联已有常用商户', 'Do not link an existing saved payee'),
        leadingIcon: Icons.edit_note_rounded,
      ),
      for (final FinanceOrderCounterpartyPayeeOptionDto p in enabledPayees)
        FbPickerOption<int>(
          value: p.payeeId,
          label: p.payeeName,
          searchKeywords: <String>[p.payeeName],
          leadingIcon: Icons.storefront_outlined,
        ),
    ];

    final Set<int>? picked = await FbSearchablePickerSheet.show<int>(
      context: context,
      title: context.tr('选择常用商户或往来方', 'Select Counterparty'),
      searchHint: context.tr('搜索商户名称', 'Search counterparties'),
      options: options,
      initialSelected: <int>{_formSelectedPayeeId ?? clearSentinel},
      optionKeyBuilder: (int id) => id == clearSentinel
          ? const ValueKey<String>('order_form_payee_clear_chip')
          : ValueKey<String>('order_form_payee_chip_$id'),
    );

    if (picked != null && picked.isNotEmpty && mounted) {
      final int id = picked.first;
      setState(() {
        if (id == clearSentinel) {
          _formSelectedPayeeId = null;
        } else {
          _formSelectedPayeeId = id;
          for (final FinanceOrderCounterpartyPayeeOptionDto p
              in enabledPayees) {
            if (p.payeeId == id) {
              _formCounterpartyNameController.text = p.payeeName;
              break;
            }
          }
        }
      });
    }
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

    return BlocConsumer<FinanceOrdersCubit, FinanceOrdersState>(
      listenWhen: (FinanceOrdersState prev, FinanceOrdersState curr) =>
          prev.orderFormSheetRevision != curr.orderFormSheetRevision ||
          prev.orderFormSheetMode != curr.orderFormSheetMode,
      listener: (BuildContext context, FinanceOrdersState state) {
        setState(() {
          _syncSheetControllersFromState(state);
        });
      },
      builder: (BuildContext context, FinanceOrdersState state) {
        _syncSheetControllersFromState(state);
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

            final Widget stageBody = useSideBySideMasterDetail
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
                        child: state.isReconciliationWorkbenchOpen
                            ? _buildReconciliationWorkbenchPanel(
                                context,
                                state: state,
                                semantic: semantic,
                              )
                            : _buildDetailOrSubPanelPane(
                                context,
                                state: state,
                                semantic: semantic,
                                showBackToListButton: false,
                              ),
                      ),
                    ],
                  )
                : (state.isReconciliationWorkbenchOpen
                    ? _buildReconciliationWorkbenchPanel(
                        context,
                        state: state,
                        semantic: semantic,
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
                          )));

            return PopScope<Object?>(
              canPop: !state.isOrderFormSheetOpen,
              onPopInvokedWithResult: (bool didPop, Object? _) {
                if (!didPop && state.isOrderFormSheetOpen) {
                  context.read<FinanceOrdersCubit>().closeOrderFormSheet();
                }
              },
              child: ColoredBox(
                color: surfaces.groupedCanvas,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    stageBody,
                    if (state.isOrderFormSheetOpen)
                      Positioned.fill(
                        child: _buildOrderFormModalSheetOverlay(
                          context,
                          state: state,
                          semantic: semantic,
                          isEditMode:
                              state.orderFormSheetMode ==
                              FinanceOrderFormSheetMode.edit,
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

  // ──────────────────────────────────────────────────────────────
  // 左栏 / 单栏列表视图：汇总卡 + 异常核对台 / 导出核对 CSV / 新建单据 + 400ms 防抖筛选栏 + 单据卡片流
  // ──────────────────────────────────────────────────────────────

  Widget _buildMasterListPane(
    BuildContext context, {
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
    required bool isSideBySide,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final double textScale =
        MediaQuery.textScalerOf(context).scale(10.0) / 10.0;
    final double bottomDockSafePad =
        112.0 + (textScale > 1.0 ? (textScale - 1.0) * 56.0 : 0.0);
    return ListView(
      key: const ValueKey<String>('finance_orders_master_list'),
      padding: EdgeInsets.fromLTRB(16.0, 8.0, 16.0, bottomDockSafePad),
      children: <Widget>[
        if (widget.showInlineTopActionBar) ...<Widget>[
          _buildTopHeaderActions(context, state: state, semantic: semantic),
          const SizedBox(height: 8.0),
        ],
        if (state.errorBannerMessage != null &&
            state.errorBannerMessage!.trim().isNotEmpty) ...<Widget>[
          _buildStatusBanner(
            semantic: semantic,
            card: semantic.dangerCrimson,
            text: state.errorBannerMessage!,
          ),
          const SizedBox(height: 8.0),
        ],
        _buildSummaryOverviewCard(context, state: state, semantic: semantic),
        const SizedBox(height: 8.0),
        _buildSearchAndFilterSection(context, state: state, semantic: semantic),
        const SizedBox(height: 10.0),
        if (state.isLoadingOrders && state.orders.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20.0),
            child: HigDecoupledPulseSkeleton(
              statusLabel: context.tr('正在加载单据列表…', 'Loading orders…'),
              enableLivePulse: false,
            ),
          )
        else if (state.orders.isEmpty)
          HigGroupedSectionCard(
            child: Padding(
              padding: const EdgeInsets.all(18.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    context.tr('暂无匹配的报销或借贷单据', 'No Matching Claims or Loans'),
                    style: TextStyle(
                      fontSize: 15.0,
                      fontWeight: FontWeight.w700,
                      color: surfaces.primaryInk,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  Text(
                    state.canWriteOrders
                        ? context.tr('点击右上角「+」新建报销、借出（别人欠我）或借入（我欠别人）单据。', 'Tap "+" at top right to create an Expense Claim, Lent, or Borrowed order.')
                        : context.tr('当前为访客只读角色，您仍可点击右上角「⋯」打开待核对单据台或导出核对明细 (CSV)。', 'Read-only viewer: Tap "⋯" at top right to inspect or export reconciliation details.'),
                    style: TextStyle(
                      fontSize: 13.0,
                      color: surfaces.secondaryInk,
                    ),
                  ),
                ],
              ),
            ),
          )
        else ...<Widget>[
          for (final FinanceOrderDetailDto order in state.orders) ...<Widget>[
            _buildOrderListCard(
              context,
              order: order,
              isSelected:
                  isSideBySide && state.selectedOrderId == order.orderId,
              semantic: semantic,
            ),
            const SizedBox(height: 8.0),
          ],
          if (state.hasMoreOrders)
            Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: HigButton(
                key: const ValueKey<String>('finance_orders_load_more_btn'),
                label: state.isLoadingMoreOrders ? context.tr('加载更多单据中…', 'Loading more…') : context.tr('加载更多单据', 'Load More'),
                variant: HigButtonVariant.secondary,
                expandFullWidth: true,
                onPressed: state.isLoadingMoreOrders
                    ? null
                    : () =>
                        context.read<FinanceOrdersCubit>().loadMoreOrders(),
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
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
    return Row(
      children: <Widget>[
        Expanded(
          child: BalancedCjkLabel(
            context.tr('报销与借贷', 'Claims & Loans'),
            maxLines: 1,
            style: TextStyle(
              fontSize: 17.0,
              fontWeight: FontWeight.w700,
              color: surfaces.headlineInk,
            ),
          ),
        ),
        FinanceOrdersScreen.buildTopBarActions(
          context: context,
          cubit: cubit,
        ),
      ],
    );
  }

  Widget _buildSummaryOverviewCard(
    BuildContext context, {
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
    final FinanceOrderV2SummaryDto summary = state.summary ??
        FinanceOrderV2SummaryDto(currencyCode: state.baseCurrency);
    final String curr = FbCurrencyDisplayHelper.cleanCurrencyCode(
      summary.currencyCode,
    );
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;
    final bool hasReconShortcuts =
        summary.reviewRequiredCount > 0 || summary.orphanLegacyBillCount > 0;

    final List<Widget> tiles = <Widget>[
      _buildSummaryMetricTile(
        label: context.tr('待报销 (${summary.reimbursementCount})', 'Claims (${summary.reimbursementCount})'),
        money: summary.reimbursementMoney,
        overdueMoney: summary.overdueReimbursementMoney,
        currencyCode: curr,
        tone: AmountSemanticTone.orderIndigo,
        semantic: semantic,
      ),
      _buildSummaryMetricTile(
        label: context.tr('借出待收 (${summary.receivableCount})', 'Receivable (${summary.receivableCount})'),
        money: summary.receivableMoney,
        overdueMoney: summary.overdueReceivableMoney,
        currencyCode: curr,
        tone: AmountSemanticTone.positiveInflow,
        semantic: semantic,
      ),
      _buildSummaryMetricTile(
        label: context.tr('借入待还 (${summary.payableCount})', 'Payable (${summary.payableCount})'),
        money: summary.payableMoney,
        overdueMoney: summary.overduePayableMoney,
        currencyCode: curr,
        tone: AmountSemanticTone.negativeOutflow,
        semantic: semantic,
      ),
    ];

    return HigGroupedSectionCard(
      key: const ValueKey<String>('finance_orders_summary_card'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (expandedScale)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  tiles[0],
                  const SizedBox(height: 6.0),
                  tiles[1],
                  const SizedBox(height: 6.0),
                  tiles[2],
                ],
              )
            else
              Row(
                children: <Widget>[
                  Expanded(child: tiles[0]),
                  Container(
                    width: HigCupertinoMetrics.hairlineThickness,
                    height: 36.0,
                    margin: const EdgeInsets.symmetric(horizontal: 8.0),
                    color: surfaces.cardDivider,
                  ),
                  Expanded(child: tiles[1]),
                  Container(
                    width: HigCupertinoMetrics.hairlineThickness,
                    height: 36.0,
                    margin: const EdgeInsets.symmetric(horizontal: 8.0),
                    color: surfaces.cardDivider,
                  ),
                  Expanded(child: tiles[2]),
                ],
              ),
            if (hasReconShortcuts) ...<Widget>[
              const SizedBox(height: 8.0),
              Wrap(
                spacing: 8.0,
                runSpacing: 6.0,
                children: <Widget>[
                  if (summary.reviewRequiredCount > 0)
                    HigActionChip(
                      key: const ValueKey<String>(
                        'summary_review_required_jump_chip',
                      ),
                      label: context.tr('待核对单据 ${summary.reviewRequiredCount} 单', '${summary.reviewRequiredCount} Orders Need Review'),
                      semanticCard: semantic.dangerCrimson,
                      onTap: () {
                        _closeSubPanel();
                        cubit.openReconciliationWorkbench();
                      },
                    ),
                  if (summary.orphanLegacyBillCount > 0)
                    HigActionChip(
                      key: const ValueKey<String>(
                        'summary_orphan_bills_jump_chip',
                      ),
                      label: context.tr('待关联历史流水 ${summary.orphanLegacyBillCount} 笔', '${summary.orphanLegacyBillCount} Unlinked Legacy Entries'),
                      semanticCard: semantic.pendingAmber,
                      onTap: () {
                        _closeSubPanel();
                        cubit.openReconciliationWorkbench();
                      },
                    ),
                ],
              ),
            ],
          ],
        ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: surfaces.mutedInk,
          ),
        ),
        const SizedBox(height: 2.0),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: SensitiveAmountText(
            money: money,
            currencyPrefix: _symbolForCurrency(currencyCode),
            tone: tone,
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
          ),
        ),
        if (overdueMoney.isPositive) ...<Widget>[
          const SizedBox(height: 2.0),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  context.tr('逾期 ', 'Overdue '),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: semantic.dangerCrimson.foreground,
                  ),
                ),
                SensitiveAmountText(
                  money: overdueMoney,
                  currencyPrefix: _symbolForCurrency(currencyCode),
                  tone: AmountSemanticTone.dangerCrimson,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  int _countAdvancedOrderFilters(FinanceOrderPageQueryDto q) {
    int count = 0;
    if (q.overdueOnly) {
      count++;
    }
    if (q.status != null && q.status != 200) {
      count++;
    }
    if (q.settlementState != null && q.settlementState != 'SETTLED') {
      count++;
    }
    return count;
  }

  String _resolveCoreStatusSegment(FinanceOrderPageQueryDto q) {
    if (q.settlementState == 'SETTLED') {
      return 'settled';
    }
    if (q.status == 200 && q.settlementState == null) {
      return 'using';
    }
    return 'all';
  }

  Future<void> _showAdvancedOrderFilterSheet(
    BuildContext context,
    FinanceOrdersCubit cubit,
  ) async {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    await showFbAdaptivePickerOverlay<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return BlocBuilder<FinanceOrdersCubit, FinanceOrdersState>(
          bloc: cubit,
          builder: (BuildContext ctx, FinanceOrdersState state) {
            final FinanceOrderPageQueryDto q = state.filterQuery;
            return Material(
              key: const ValueKey<String>('finance_orders_filter_modal_sheet'),
              color: surfaces.groupedCanvas,
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    HigVibrancySheetHeader(
                      child: Row(
                        children: <Widget>[
                          HigTouchTarget(
                            key: const ValueKey<String>(
                              'finance_orders_reset_advanced_filters_btn',
                            ),
                            semanticsLabel: sheetCtx.tr('重置筛选', 'Reset Filters'),
                            onTap: () => cubit.updateFilters(
                              clearStatus: true,
                              clearSettlementState: true,
                              overdueOnly: false,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6.0,
                              ),
                              child: Center(
                                widthFactor: 1.0,
                                child: Text(
                                  sheetCtx.tr('重置', 'Reset'),
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w500,
                                    color: semantic.focusBlue.foreground,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: BalancedCjkLabel(
                                sheetCtx.tr('筛选单据', 'Filter Orders'),
                                style: TextStyle(
                                  fontSize: 16.0,
                                  fontWeight: FontWeight.w700,
                                  color: surfaces.primaryInk,
                                ),
                              ),
                            ),
                          ),
                          HigSheetCloseButton(
                            onPressed: () => Navigator.of(sheetCtx).pop(),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          16.0,
                          10.0,
                          16.0,
                          20.0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            HigGroupedSectionHeader(
                              sheetCtx.tr('单据阶段', 'Order Lifecycle'),
                              padding: const EdgeInsets.fromLTRB(4.0, 2.0, 4.0, 6.0),
                            ),
                            HigGroupedSectionCard(
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Wrap(
                                  spacing: 8.0,
                                  runSpacing: 8.0,
                                  children: <Widget>[
                                    _buildFilterChip(
                                      keyName: 'filter_status_all',
                                      label: sheetCtx.tr('全部阶段', 'All Stages'),
                                      selected: q.status == null,
                                      semantic: semantic,
                                      onTap: () =>
                                          cubit.updateFilters(clearStatus: true),
                                    ),
                                    for (final FinanceOrderLifecycleStatus st
                                        in FinanceOrderLifecycleStatus.values)
                                      _buildFilterChip(
                                        keyName: 'filter_status_${st.wireCode}',
                                        label: st.labelForLocale(sheetCtx.languageCode),
                                        selected: q.status == st.wireCode,
                                        semantic: semantic,
                                        onTap: () => cubit.updateFilters(
                                          status: st.wireCode,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            HigGroupedSectionHeader(sheetCtx.tr('结算进度', 'Settlement Progress')),
                            HigGroupedSectionCard(
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Wrap(
                                  spacing: 8.0,
                                  runSpacing: 8.0,
                                  children: <Widget>[
                                    for (final FinanceOrderSettlementState st
                                        in FinanceOrderSettlementState.values)
                                      _buildFilterChip(
                                        keyName:
                                            'filter_settlement_${st.wireCode}',
                                        label: st.labelForLocale(sheetCtx.languageCode),
                                        selected:
                                            q.settlementState == st.wireCode,
                                        semantic: semantic,
                                        onTap: () => cubit.updateFilters(
                                          settlementState:
                                              q.settlementState == st.wireCode
                                                  ? null
                                                  : st.wireCode,
                                          clearSettlementState:
                                              q.settlementState == st.wireCode,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            HigGroupedSectionHeader(sheetCtx.tr('到期提醒', 'Due Alerts')),
                            HigGroupedSectionCard(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16.0,
                                  vertical: 8.0,
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: BalancedCjkLabel(
                                        sheetCtx.tr('仅看已逾期单据', 'Overdue Orders Only'),
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w500,
                                          color: surfaces.primaryInk,
                                        ),
                                      ),
                                    ),
                                    HigCupertinoSwitch(
                                      switchKey: const ValueKey<String>(
                                        'filter_overdue_only',
                                      ),
                                      value: q.overdueOnly,
                                      semanticsLabel: sheetCtx.tr('仅看已逾期单据', 'Overdue Orders Only'),
                                      onChanged: (bool next) =>
                                          cubit.updateFilters(
                                            overdueOnly: next,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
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

  Widget _buildSearchAndFilterSection(
    BuildContext context, {
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final FinanceOrderPageQueryDto q = state.filterQuery;
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
    final int advCount = _countAdvancedOrderFilters(q);
    final String coreStatus = _resolveCoreStatusSegment(q);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: HigCupertinoSearchField(
                textFieldKey:
                    const ValueKey<String>('finance_orders_keyword_input'),
                controller: _keywordController,
                hintText: context.tr('搜索单据标题或往来对象', 'Search order title or counterparty...'),
                onChanged: cubit.onKeywordChangedDebounced,
                onClear: () => cubit.onKeywordChangedDebounced(''),
              ),
            ),
            const SizedBox(width: 8.0),
            HigTouchTarget(
              key: const ValueKey<String>('finance_orders_filter_funnel_btn'),
              semanticsLabel:
                  advCount > 0 ? context.tr('高级筛选（已启用 $advCount 项）', 'Filters ($advCount active)') : context.tr('高级筛选', 'Filters'),
              onTap: () => _showAdvancedOrderFilterSheet(context, cubit),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: <Widget>[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: advCount > 0
                          ? semantic.focusBlue.tintSurface
                          : surfaces.cardPrimary,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(
                        color: advCount > 0
                            ? semantic.focusBlue.foreground.withValues(
                                alpha: 0.45,
                              )
                            : surfaces.cardDivider,
                        width: HigCupertinoMetrics.hairlineThickness,
                      ),
                    ),
                    child: SizedBox(
                      width: 38.0,
                      height: 36.0,
                      child: Icon(
                        Icons.filter_alt_outlined,
                        size: 18.5,
                        color: advCount > 0
                            ? semantic.focusBlue.foreground
                            : surfaces.secondaryInk,
                      ),
                    ),
                  ),
                  if (advCount > 0)
                    Positioned(
                      right: -2.0,
                      top: -2.0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: semantic.focusBlue.solidFill,
                          borderRadius: BorderRadius.circular(999.0),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5.0,
                            vertical: 1.0,
                          ),
                          child: Text(
                            '$advCount',
                            style: TextStyle(
                              fontSize: 10.0,
                              fontWeight: FontWeight.w700,
                              color: semantic.focusBlue.onSolidForeground,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8.0),
        HigSegmentedControl<int?>(
          key: const ValueKey<String>('finance_orders_type_segmented_bar'),
          selectedValue: q.type,
          onChanged: (int? nextType) {
            if (nextType == null) {
              cubit.updateFilters(clearType: true);
            } else {
              cubit.updateFilters(type: nextType);
            }
          },
          items: <HigSegmentItem<int?>>[
            HigSegmentItem<int?>(
              value: null,
              label: context.tr('全部', 'All'),
              itemKey: const ValueKey<String>('filter_type_all'),
            ),
            for (final FinanceOrderType t in FinanceOrderType.values)
              HigSegmentItem<int?>(
                value: t.code,
                label: t.labelForLocale(context.languageCode),
                itemKey: ValueKey<String>('filter_type_${t.code}'),
              ),
          ],
        ),
        const SizedBox(height: 6.0),
        HigSegmentedControl<String>(
          key: const ValueKey<String>(
            'finance_orders_core_status_segmented_bar',
          ),
          selectedValue: coreStatus,
          onChanged: (String mode) {
            switch (mode) {
              case 'using':
                cubit.updateFilters(status: 200, clearSettlementState: true);
              case 'settled':
                cubit.updateFilters(
                  clearStatus: true,
                  settlementState: 'SETTLED',
                );
              default:
                cubit.updateFilters(
                  clearStatus: true,
                  clearSettlementState: true,
                );
            }
          },
          items: <HigSegmentItem<String>>[
            HigSegmentItem<String>(
              value: 'using',
              label: context.tr('进行中', 'In Progress'),
              itemKey: const ValueKey<String>('core_status_using'),
            ),
            HigSegmentItem<String>(
              value: 'settled',
              label: context.tr('已结清', 'Settled'),
              itemKey: const ValueKey<String>('core_status_settled'),
            ),
            HigSegmentItem<String>(
              value: 'all',
              label: context.tr('全部', 'All'),
              itemKey: const ValueKey<String>('core_status_all'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOrderListCard(
    BuildContext context, {
    required FinanceOrderDetailDto order,
    required bool isSelected,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
    final ServerTimezoneDateResolver resolver = cubit.dateResolver;
    final bool isOverdueServerTz = order.isOverdueInServerTimezone(resolver);
    final int overdueDays = order.overdueDaysInServerTimezone(resolver);
    final SemanticColorCard statusCard = _resolveLifecycleCard(order, semantic);

    return HigGroupedSectionCard(
      backgroundColor:
          isSelected ? surfaces.selectedRowSurface : surfaces.cardPrimary,
      child: HigCupertinoPressableRow(
        rowKey: ValueKey<String>('finance_order_item_${order.orderId}'),
        onTap: () {
          _closeSubPanel();
          cubit.selectOrder(order.orderId);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 11.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Wrap(
                      spacing: 6.0,
                      runSpacing: 4.0,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        _buildPillBadge(
                          label: order.displayTypeShortBadgeLabel,
                          fg: semantic.orderIndigo.foreground,
                          bg: semantic.orderIndigo.tintSurface,
                        ),
                        _buildPillBadge(
                          label: order.displayStatusLabel,
                          fg: statusCard.foreground,
                          bg: statusCard.tintSurface,
                        ),
                        _buildPillBadge(
                          label: order.isClientForcedReadOnlyHardLock
                              ? context.tr('待核对只读', 'Review Read-Only')
                              : order.displaySettlementLabelForLocale(context.languageCode),
                          fg: order.isClientForcedReadOnlyHardLock
                              ? semantic.dangerCrimson.foreground
                              : semantic.neutralGraphite.foreground,
                          bg: order.isClientForcedReadOnlyHardLock
                              ? semantic.dangerCrimson.tintSurface
                              : semantic.neutralGraphite.tintSurface,
                        ),
                        if (isOverdueServerTz)
                          _buildPillBadge(
                            keyName:
                                'order_list_overdue_badge_${order.orderId}',
                            label:
                                overdueDays > 0 ? context.tr('逾期 $overdueDays 天', '$overdueDays d Overdue') : context.tr('已逾期', 'Overdue'),
                            fg: semantic.dangerCrimson.foreground,
                            bg: semantic.dangerCrimson.tintSurface,
                          ),
                        if (order.pendingEntryCount > 0)
                          _buildPillBadge(
                            label: context.tr('待确认 ${order.pendingEntryCount}', '${order.pendingEntryCount} Pending'),
                            fg: semantic.pendingAmber.foreground,
                            bg: semantic.pendingAmber.tintSurface,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  _buildNullableMetricAmount(
                    money: order.pendingAmountMoney,
                    currencyCode: order.currencyCode,
                    tone: AmountSemanticTone.orderIndigo,
                    semantic: semantic,
                  ),
                ],
              ),
              const SizedBox(height: 6.0),
              Text(
                order.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: surfaces.primaryInk,
                ),
              ),
              const SizedBox(height: 3.0),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      order.counterpartyName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.0,
                        color: surfaces.secondaryInk,
                      ),
                    ),
                  ),
                  if (order.dueDate != null && order.dueDate!.isNotEmpty) ...<
                    Widget
                  >[
                    const SizedBox(width: 8.0),
                    Text(
                      context.tr('到期 ${order.dueDate}', 'Due ${order.dueDate}'),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isOverdueServerTz
                            ? semantic.dangerCrimson.foreground
                            : surfaces.mutedInk,
                        fontFeatures: HigTextStyles.tabularFigureFeatures,
                      ),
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

  // ──────────────────────────────────────────────────────────────
  // 右栏 / 单栏详情工作台与折痕安全内联子面板路由
  // ──────────────────────────────────────────────────────────────

  Widget _buildDetailOrSubPanelPane(
    BuildContext context, {
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
    required bool showBackToListButton,
  }) {
    if (_subPanelMode == _InlineSubPanelMode.confirmDeleteEmptyOrder &&
        state.selectedOrderDetail != null) {
      return _buildCrimsonSecondaryConfirmPanel(
        context,
        semantic: semantic,
        title: context.tr('确认删除单据「${state.selectedOrderDetail!.title}」？', 'Delete order "${state.selectedOrderDetail!.title}"?'),
        description:
            context.tr('仅尚未添加任何记账明细的单据支持直接删除。删除后将从列表中移除。', 'Only empty orders with no linked entries can be deleted.'),
        confirmKey: 'finance_order_confirm_remove_submit_btn',
        confirmLabel: context.tr('确认删除', 'Delete'),
        onConfirm: () async {
          final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
          final bool ok = await cubit.transitionSelectedOrder(
            FinanceOrderTransitionAction.remove,
          );
          if (mounted && (ok || cubit.state.activeCasConflict != null)) {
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
        title: context.tr('确认关闭归档单据「${state.selectedOrderDetail!.title}」？', 'Archive order "${state.selectedOrderDetail!.title}"?'),
        description:
            context.tr('归档后单据将转为只读归档状态，停止新增单内明细；后续如需补充仍可重新开启。', 'Archived orders become read-only and stop accepting new entries. You can reopen the order later if needed.'),
        confirmKey: 'finance_order_confirm_close_submit_btn',
        confirmLabel: context.tr('确认关闭归档', 'Archive Order'),
        isDanger: false,
        onConfirm: () async {
          final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
          final bool ok = await cubit.transitionSelectedOrder(
            FinanceOrderTransitionAction.close,
          );
          if (mounted && (ok || cubit.state.activeCasConflict != null)) {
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
        title: context.tr('确认作废单据明细「${target.title}」？', 'Void entry "${target.title}"?'),
        description:
            context.tr('作废后明细「${target.title}」将移入已作废列表并自动退回关联账户余额与单据待结清本金。', 'Voiding "${target.title}" moves it to voided entries and reverses its effect on account and order balances.'),
        confirmKey: 'order_entry_confirm_void_submit_btn',
        confirmLabel: context.tr('确认作废分录', 'Void Entry'),
        onConfirm: () async {
          final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
          final bool ok = await cubit.executeEntryLifecycleAction(
            entry: target,
            action: FinanceOrderEntryLifecycleAction.voidEntry,
          );
          if (mounted && (ok || cubit.state.activeCasConflict != null)) {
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
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: HigDecoupledPulseSkeleton(
            statusLabel: context.tr('正在加载单据详情…', 'Loading order details…'),
            placeholderBarCount: 4,
            enableLivePulse: false,
          ),
        );
      }
      final FortuneSurfacePalette surfaces = semantic.surfaces;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(
            context.tr('请从左侧列表选择一张单据查看资金汇总与关联明细，或点击右上角「+」新建单据。', 'Select an order on the left to inspect its summary and entries, or tap "+" to create one.'),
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
  // 单据详情工作台：30011/30016 仲裁卡 + 只读保护覆写 + 常驻导出核对 CSV + 10 维指标 + 分录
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
    final ServerTimezoneDateResolver resolver = cubit.dateResolver;
    final bool isHardLocked = detail.isClientForcedReadOnlyHardLock;
    final bool isOverdueServerTz = detail.isOverdueInServerTimezone(resolver);
    final int overdueDays = detail.overdueDaysInServerTimezone(resolver);
    final String? dueCountdownLabel =
        detail.dueStatusLabelInServerTimezone(resolver);
    final SemanticColorCard statusCard =
        _resolveLifecycleCard(detail, semantic);

    return ListView(
      key: ValueKey<String>('finance_order_detail_pane_${detail.orderId}'),
      padding: const EdgeInsets.all(14.0),
      children: <Widget>[
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            if (showBackToListButton)
              HigButton(
                key: const ValueKey<String>('finance_order_back_to_list_btn'),
                label: context.tr('← 返回单据列表', '← Back to Orders'),
                variant: HigButtonVariant.secondary,
                onPressed: () {
                  _closeSubPanel();
                  cubit.clearSelectedOrder();
                },
              ),
            HigButton(
              key: const ValueKey<String>(
                'finance_order_detail_export_csv_btn',
              ),
              label: state.isExportingReconciliationCsv
                  ? context.tr('导出中…', 'Exporting…')
                  : context.tr('导出核对 CSV', 'Export Audit CSV'),
              variant: HigButtonVariant.secondary,
              onPressed: (!state.canExportReconciliationCsv ||
                      state.isExportingReconciliationCsv)
                  ? null
                  : () => cubit.exportReconciliationCsv(),
            ),
          ],
        ),
        const SizedBox(height: 10.0),

        if (state.activeCasConflict != null) ...<Widget>[
          _buildInlineCasDiffReviewCard(
            context,
            cas: state.activeCasConflict!,
            state: state,
            semantic: semantic,
          ),
          const SizedBox(height: 12.0),
        ],

        if (state.activeRequestConflict30016 != null) ...<Widget>[
          _buildInline30016ConflictCard(
            context,
            conflict: state.activeRequestConflict30016!,
            semantic: semantic,
          ),
          const SizedBox(height: 12.0),
        ],

        Container(
          padding: const EdgeInsets.all(14.0),
          decoration: BoxDecoration(
            color: surfaces.cardPrimary,
            borderRadius: BorderRadius.circular(20.0),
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
                    label: detail.displayStatusLabel,
                    fg: statusCard.foreground,
                    bg: statusCard.tintSurface,
                  ),
                  _buildPillBadge(
                    label: isHardLocked
                        ? context.tr('待核对只读', 'Review Read-Only')
                        : detail.displaySettlementLabelForLocale(context.languageCode),
                    fg: isHardLocked
                        ? semantic.dangerCrimson.foreground
                        : semantic.neutralGraphite.foreground,
                    bg: isHardLocked
                        ? semantic.dangerCrimson.tintSurface
                        : semantic.neutralGraphite.tintSurface,
                  ),
                  if (isOverdueServerTz)
                    _buildPillBadge(
                      keyName: 'finance_order_detail_overdue_badge',
                      label:
                          overdueDays > 0 ? context.tr('已逾期 $overdueDays 天', '$overdueDays d Overdue') : context.tr('已逾期', 'Overdue'),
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
                context.tr('往来对象：${detail.counterpartyName} · 币种：${FbCurrencyDisplayHelper.cleanCurrencyCode(detail.currencyCode)}', 'Counterparty: ${detail.counterpartyName} · Currency: ${FbCurrencyDisplayHelper.cleanCurrencyCode(detail.currencyCode)}'),
                style: TextStyle(
                  fontSize: 13.0,
                  color: surfaces.secondaryInk,
                ),
              ),
              if (detail.dueDate != null || detail.submitTime != null) ...<
                Widget
              >[
                const SizedBox(height: 4.0),
                Text(
                  <String>[
                    if (detail.dueDate != null)
                      context.tr('到期日：${detail.dueDate}${dueCountdownLabel != null ? " ($dueCountdownLabel)" : ""}', 'Due: ${detail.dueDate}${dueCountdownLabel != null ? " (${context.trMsg(dueCountdownLabel)})" : ""}'),
                    if (detail.submitTime != null) context.tr('创建：${detail.submitTime}', 'Created: ${detail.submitTime}'),
                    if (detail.closeTime != null) context.tr('归档：${detail.closeTime}', 'Archived: ${detail.closeTime}'),
                  ].join(' · '),
                  style: TextStyle(
                    fontSize: 12.0,
                    color: isOverdueServerTz
                        ? semantic.dangerCrimson.foreground
                        : surfaces.mutedInk,
                  ),
                ),
              ],
              if (detail.remark != null &&
                  detail.remark!.isNotEmpty) ...<Widget>[
                const SizedBox(height: 6.0),
                Text(
                  context.tr('备注：${detail.remark}', 'Notes: ${detail.remark}'),
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.secondaryInk,
                  ),
                ),
              ],
              const SizedBox(height: 12.0),
              LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final double scale =
                      MediaQuery.textScalerOf(context).scale(10.0) / 10.0;
                  final List<Widget> orderHeaderButtons = <Widget>[
                    if (detail.effectiveCanEdit && state.canWriteOrders)
                      HigButton(
                        key: const ValueKey<String>(
                          'finance_order_edit_metadata_btn',
                        ),
                        label: context.tr('编辑单据信息', 'Edit Info'),
                        variant: HigButtonVariant.secondary,
                        expandFullWidth: true,
                        onPressed: () => _openEditMetadataPanel(detail),
                      ),
                    if (detail.effectiveCanClose && state.canWriteOrders)
                      HigButton(
                        key: const ValueKey<String>('finance_order_close_btn'),
                        label: context.tr('关闭归档', 'Archive'),
                        variant: HigButtonVariant.secondary,
                        expandFullWidth: true,
                        onPressed: () => setState(() {
                          _subPanelMode = _InlineSubPanelMode.confirmCloseOrder;
                        }),
                      ),
                    if (detail.effectiveCanReopen && state.canWriteOrders)
                      HigButton(
                        key: const ValueKey<String>('finance_order_reopen_btn'),
                        label: context.tr('重新开启', 'Reopen'),
                        expandFullWidth: true,
                        onPressed: state.isSubmittingMutation
                            ? null
                            : () => cubit.transitionSelectedOrder(
                                  FinanceOrderTransitionAction.reopen,
                                ),
                      ),
                    if (detail.effectiveCanDelete && state.canWriteOrders)
                      HigButton(
                        key: const ValueKey<String>('finance_order_remove_btn'),
                        label: context.tr('删除单据', 'Delete'),
                        variant: HigButtonVariant.danger,
                        expandFullWidth: true,
                        onPressed: () => setState(() {
                          _subPanelMode =
                              _InlineSubPanelMode.confirmDeleteEmptyOrder;
                        }),
                      ),
                    HigButton(
                      key: const ValueKey<String>('finance_order_audit_btn'),
                      label: context.tr('变更记录', 'Audit Log'),
                      variant: HigButtonVariant.secondary,
                      expandFullWidth: true,
                      onPressed: () {
                        setState(() {
                          _subPanelMode = _InlineSubPanelMode.auditTimeline;
                        });
                        cubit.loadSelectedOrderAuditLogs();
                      },
                    ),
                  ];
                  return _buildEqualColumnChunkedRows(
                    items: orderHeaderButtons,
                    columns: (scale >= 2.0 || constraints.maxWidth < 260.0)
                        ? 1
                        : (constraints.maxWidth >= 560.0 &&
                                orderHeaderButtons.length >= 3 &&
                                scale < 1.35)
                            ? 3
                            : 2,
                    gap: 8.0,
                  );
                },
              ),
            ],
          ),
        ),

        if (isHardLocked) ...<Widget>[
          const SizedBox(height: 12.0),
          Container(
            key: const ValueKey<String>('finance_order_review_required_banner'),
            padding: const EdgeInsets.all(14.0),
            decoration: BoxDecoration(
              color: semantic.pendingAmber.tintSurface,
              borderRadius: BorderRadius.circular(20.0),
              border: Border.all(color: semantic.pendingAmber.foreground),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  context.tr('账目待核对 · 已暂时开启只读保护', 'Reconciliation Required · Read-Only Lock Active'),
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.pendingAmber.foreground,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  context.trMsg(detail.reconciliationNote ?? detail.readOnlyReason ?? context.tr('该单据存在待核对的历史账目差异，目前已暂停编辑以保护账目准确。请先导出对账表格核实，或确认核对无误后再继续记账。', 'This order has historical variances awaiting review. Editing is paused until you verify via CSV or confirm reconciliation.')),
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 10.0),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 8.0,
                  children: <Widget>[
                    if (state.canWriteOrders)
                      HigButton(
                        key: const ValueKey<String>(
                          'finance_order_reconciliation_confirm_btn',
                        ),
                        label: context.tr('确认核对无误 · 解除只读', 'Confirm Verified · Unlock'),
                        onPressed: state.isSubmittingMutation
                            ? null
                            : () => cubit.confirmSelectedOrderReconciliation(),
                      ),
                    HigButton(
                      key: const ValueKey<String>(
                        'finance_order_banner_export_csv_btn',
                      ),
                      label: context.tr('导出核对 CSV', 'Export Audit CSV'),
                      variant: HigButtonVariant.secondary,
                      onPressed: (!state.canExportReconciliationCsv ||
                              state.isExportingReconciliationCsv)
                          ? null
                          : () => cubit.exportReconciliationCsv(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 12.0),

        _buildTenMetricsGridCard(
          detail: detail,
          semantic: semantic,
        ),

        const SizedBox(height: 12.0),

        _buildActionCapsulesOrClosedQuickAddCard(
          context,
          detail: detail,
          state: state,
          semantic: semantic,
        ),

        const SizedBox(height: 12.0),

        _buildOrderEntriesSectionCard(
          context,
          detail: detail,
          state: state,
          semantic: semantic,
        ),
      ],
    );
  }

  Widget _buildInlineCasDiffReviewCard(
    BuildContext context, {
    required FinanceOrderCasConflictCompareDto cas,
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
    final bool canResubmit =
        cas.canResubmitWithLatestVersion && !state.isSubmittingMutation;

    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final List<String> diffLines =
            cas.buildMaskedComparisonLines(maskState.masker);
        return Container(
          key: const ValueKey<String>('finance_orders_cas_diff_review_card'),
          padding: const EdgeInsets.all(14.0),
          decoration: BoxDecoration(
            color: semantic.dangerCrimson.tintSurface,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(
              color: semantic.dangerCrimson.foreground,
              width: 1.5,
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
                    label: context.tr('单据已被其他设备更新 · ${cas.versionTransitionBadge}', 'Updated Elsewhere · ${cas.versionTransitionBadge}'),
                    fg: semantic.dangerCrimson.foreground,
                    bg: surfaces.cardPrimary,
                  ),
                ],
              ),
              const SizedBox(height: 8.0),
              Text(
                context.tr('当前单据已在其他设备更新（${cas.versionTransitionBadge}），请核对最新内容后再决定是否继续提交：', 'This order was updated on another device (${cas.versionTransitionBadge}). Review the latest changes before resubmitting:'),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: semantic.dangerCrimson.foreground,
                ),
              ),
              const SizedBox(height: 8.0),
              for (final String line in diffLines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4.0),
                  child: Semantics(
                    label: maskState.masker
                        .formatSemanticsLabel(visibleLabel: line),
                    excludeSemantics: true,
                    child: Text(
                      '• $line',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: surfaces.primaryInk,
                      ),
                    ),
                  ),
                ),
              if (!cas.canResubmitWithLatestVersion &&
                  cas.resubmitBlockedReasonZh.isNotEmpty) ...<Widget>[
                const SizedBox(height: 6.0),
                Text(
                  '! ${context.trMsg(cas.resubmitBlockedReasonZh)}',
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.pendingAmber.foreground,
                  ),
                ),
              ],
              const SizedBox(height: 10.0),
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: <Widget>[
                  _buildOpaqueLockableActionButton(
                    keyName: 'finance_orders_cas_resubmit_btn',
                    label: context.tr('刷新至最新版并确认重提', 'Sync Latest & Resubmit'),
                    enabled: canResubmit,
                    semantic: semantic,
                    onTap: () => cubit.confirmCasRefreshAndResubmit(),
                  ),
                  HigButton(
                    key: const ValueKey<String>(
                      'finance_orders_cas_view_latest_btn',
                    ),
                    label: context.tr('查看最新单据详情', 'View Latest Order'),
                    variant: HigButtonVariant.secondary,
                    onPressed: () => cubit.escapeCasViewLatestOrderDetail(),
                  ),
                  HigButton(
                    key: const ValueKey<String>(
                      'finance_orders_cas_switch_order_btn',
                    ),
                    label: context.tr('改选其他进行中单据', 'Switch Active Order'),
                    variant: HigButtonVariant.secondary,
                    onPressed: () => cubit.escapeCasSelectAnotherOrder(),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInline30016ConflictCard(
    BuildContext context, {
    required FinanceOrderRequestConflict30016Dto conflict,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
    return Container(
      key: const ValueKey<String>('finance_orders_conflict_30016_card'),
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: semantic.dangerCrimson.tintSurface,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(
          color: semantic.dangerCrimson.foreground,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            context.tr('重复提交保护 · 已暂停自动重试', 'Duplicate Protection · Auto-Retry Paused'),
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: semantic.dangerCrimson.foreground,
            ),
          ),
          const SizedBox(height: 6.0),
          Text(
            context.tr('刚才提交的「${conflict.attemptedOperationLabelZh}」在网络波动期间内容发生变动。为避免重复记账，系统已暂停自动重试，请先刷新核实单据最新明细或重新编辑提交。', 'Your submission (${context.trMsg(conflict.attemptedOperationLabelZh)}) changed during a network fluctuation. Auto-retry was paused to prevent duplicate entries.'),
            style: TextStyle(fontSize: 12.5, color: surfaces.primaryInk),
          ),
          const SizedBox(height: 10.0),
          Wrap(
            spacing: 8.0,
            runSpacing: 8.0,
            children: <Widget>[
              HigButton(
                key: const ValueKey<String>(
                  'finance_orders_30016_inspect_btn',
                ),
                label: context.tr('刷新核实最新单据与明细', 'Refresh & Inspect Latest'),
                onPressed: () => cubit.inspectRemoteAfter30016Conflict(),
              ),
              HigButton(
                key: const ValueKey<String>(
                  'finance_orders_30016_rotate_req_btn',
                ),
                label: context.tr('返回重新编辑提交', 'Edit & Submit Again'),
                variant: HigButtonVariant.secondary,
                onPressed: cubit.dismiss30016ConflictForNewRequest,
              ),
            ],
          ),
        ],
      ),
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
      (context.tr('待结清余额', 'Pending Balance'), detail.pendingAmountMoney, AmountSemanticTone.orderIndigo),
      (context.tr('本金发生额', 'Principal Issued'), detail.issuedAmountMoney, AmountSemanticTone.neutral),
      (context.tr('本金已结清', 'Principal Settled'), detail.settledAmountMoney, AmountSemanticTone.positiveInflow),
      (context.tr('核销调整额', 'Write-Off / Adj.'), detail.adjustedAmountMoney, AmountSemanticTone.pendingAmber),
      (context.tr('累计流出', 'Total Outflow'), detail.outAmountMoney, AmountSemanticTone.negativeOutflow),
      (context.tr('累计流入', 'Total Inflow'), detail.inAmountMoney, AmountSemanticTone.positiveInflow),
      (context.tr('利息收入', 'Interest Earned'), detail.interestIncomeMoney, AmountSemanticTone.positiveInflow),
      (context.tr('利息支出', 'Interest Paid'), detail.interestExpenseMoney, AmountSemanticTone.negativeOutflow),
      (context.tr('手续费用', 'Fees'), detail.feeAmountMoney, AmountSemanticTone.negativeOutflow),
      (context.tr('净成本/收益', 'Net Cost / Gain'), detail.netCostOrIncomeMoney, AmountSemanticTone.neutral),
    ];

    return Container(
      key: const ValueKey<String>('finance_order_ten_metrics_card'),
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            context.tr(
              '单据资金明细汇总 · ${FbCurrencyDisplayHelper.formatLocalizedNameOnly(curr, languageCode: context.languageCode)}',
              'Financial Summary · ${FbCurrencyDisplayHelper.formatLocalizedNameOnly(curr, languageCode: context.languageCode)}',
            ),
            style: TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.w700,
              color: surfaces.primaryInk,
            ),
          ),
          const SizedBox(height: 10.0),
          // 【工程约束 / 防误报】规格 7：单据资金明细汇总 10 项指标采用 100% 满宽等宽网格
          // （手机 2 列等宽、平板宽屏 5 列等宽、>=2.0x 超大字阶 1 列满宽），彻底消灭右侧 1/3 空白残缺半边卡。
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double scale =
                  MediaQuery.textScalerOf(context).scale(10.0) / 10.0;
              final int cols = (scale >= 2.0 || constraints.maxWidth < 250.0)
                  ? 1
                  : (constraints.maxWidth >= 680.0 && scale < 1.35)
                      ? 5
                      : 2;
              final List<Widget> metricCells = <Widget>[
                for (final (
                  String label,
                  DecimalMoney? val,
                  AmountSemanticTone t,
                ) in tenMetrics)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12.0,
                      vertical: 10.0,
                    ),
                    decoration: BoxDecoration(
                      color: surfaces.insetSurface,
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        BalancedCjkLabel(
                          label,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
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
              ];
              return _buildEqualColumnChunkedRows(
                items: metricCells,
                columns: cols,
                gap: 10.0,
              );
            },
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
    final String sym =
        FbCurrencyDisplayHelper.resolveCurrencySymbol(currencyCode);
    if (money == null) {
      return BlocBuilder<AmountMaskCubit, AmountMaskState>(
        builder: (BuildContext context, AmountMaskState maskState) {
          final String text =
              maskState.hideAmounts ? '$sym ••••' : context.tr('— 待核对', '— Needs Review');
          return Semantics(
            label: maskState.masker.formatSemanticsLabel(visibleLabel: text),
            excludeSemantics: true,
            child: Text(
              text,
              maxLines: 1,
              softWrap: false,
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
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: SensitiveAmountText(
        money: money,
        currencyPrefix: sym,
        tone: tone,
        style: const TextStyle(fontSize: 14.0, fontWeight: FontWeight.w700),
      ),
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

    if (detail.isClientForcedReadOnlyHardLock) {
      return Container(
        key: const ValueKey<String>('finance_order_hard_lock_actions_shield'),
        padding: const EdgeInsets.all(14.0),
        decoration: BoxDecoration(
          color: surfaces.cardPrimary,
          borderRadius: BorderRadius.circular(20.0),
          border: Border.all(color: surfaces.cardDivider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              context.tr('记账操作已暂停', 'Entry Actions Paused'),
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: surfaces.disabledForeground,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              context.tr('当前单据需先完成账务核对，核对无误后即可继续新增、编辑或复制单内明细。', 'Complete reconciliation check first to resume adding, editing, or duplicating entries.'),
              style: TextStyle(
                fontSize: 12.5,
                color: surfaces.secondaryInk,
              ),
            ),
          ],
        ),
      );
    }

    if (detail.isClosedArchived) {
      return Container(
        key: const ValueKey<String>('finance_order_closed_action_card'),
        padding: const EdgeInsets.all(14.0),
        decoration: BoxDecoration(
          color: surfaces.cardPrimary,
          borderRadius: BorderRadius.circular(20.0),
          border: Border.all(color: surfaces.cardDivider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              context.tr('单据已归档关闭', 'Order Archived'),
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              context.tr('当前单据已归档，不再新增单内明细。如需记录日常收支，可点击下方按钮打开普通记账台。', 'This order is archived and closed to new entries. Use Quick Record below for regular bills.'),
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
              label: context.tr('+ 新建记账', '+ Quick Record'),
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
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            context.tr('记账操作', 'Record Actions'),
            style: TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.w700,
              color: surfaces.primaryInk,
            ),
          ),
          const SizedBox(height: 10.0),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double scale =
                  MediaQuery.textScalerOf(context).scale(10.0) / 10.0;
              final int cols = (scale >= 2.0 || constraints.maxWidth < 250.0)
                  ? 1
                  : 2;
              final List<Widget> actionTiles = <Widget>[
                for (final EnrichedOrderActionCapsuleDto capsule in capsules)
                  _buildSingleActionCapsule(
                    context,
                    capsule: capsule,
                    semantic: semantic,
                  ),
              ];
              return _buildEqualColumnChunkedRows(
                items: actionTiles,
                columns: cols,
                gap: 10.0,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEqualColumnChunkedRows({
    required List<Widget> items,
    required int columns,
    required double gap,
  }) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }
    if (columns <= 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < items.length; i++) ...<Widget>[
            if (i > 0) SizedBox(height: gap),
            items[i],
          ],
        ],
      );
    }
    final List<Widget> rows = <Widget>[];
    for (int start = 0; start < items.length; start += columns) {
      final int end =
          (start + columns < items.length) ? start + columns : items.length;
      final List<Widget> slice = items.sublist(start, end);
      if (rows.isNotEmpty) {
        rows.add(SizedBox(height: gap));
      }
      // 当末行仅剩 1 个动作（如 5 项动作的第 5 项「差额核销」）且为 2 列网格时，
      // 让末项横跨全宽（100% 满宽对称），避免右侧悬空；若为 >2 列（如 5 列指标网格整除 10 项）则补齐等宽占位。
      if (columns == 2 && slice.length == 1) {
        rows.add(slice.first);
      } else {
        rows.add(
          Row(
            children: <Widget>[
              for (int j = 0; j < columns; j++) ...<Widget>[
                if (j > 0) SizedBox(width: gap),
                Expanded(
                  child: j < slice.length
                      ? slice[j]
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        );
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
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
          ? context.tr('${cap.labelZh}（可记账）', '${cap.labelForLocale(context.languageCode)} (Available)')
          : context.tr('${cap.labelZh}（暂不可用：${capsule.disabledReasonZh}）', '${cap.labelForLocale(context.languageCode)} (Unavailable: ${context.trMsg(capsule.disabledReasonZh)})'),
      onTap: () =>
          context.read<FinanceOrdersCubit>().launchOrderActionQuickAdd(capsule),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48.0),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(
              color: enabled
                  ? fg.withValues(alpha: 0.28)
                  : surfaces.cardDivider,
              width: HigCupertinoMetrics.hairlineThickness,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
            child: Center(
              child: BalancedCjkLabel(
                cap.labelForLocale(context.languageCode),
                maxLines: 2,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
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
        borderRadius: BorderRadius.circular(20.0),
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
                context.tr('单内关联明细（共 ${state.totalEntries} 笔）', 'Linked Entries (${state.totalEntries})'),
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
                      label: f.labelForLocale(context.languageCode),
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
            HigDecoupledPulseSkeleton(
              statusLabel: context.tr('正在加载单内明细…', 'Loading linked entries…'),
              placeholderBarCount: 2,
              enableLivePulse: false,
            )
          else if (state.entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0),
              child: Text(
                context.tr('当前筛选下暂无关联记账明细。', 'No linked entries match the current filter.'),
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
    final bool isHardLocked = detail.isClientForcedReadOnlyHardLock;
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
        !isHardLocked &&
        entry.canEditInV2;

    return Container(
      key: ValueKey<String>('order_entry_card_${entry.billId}'),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color:
            isHighlighted ? surfaces.selectedRowSurface : surfaces.insetSurface,
        borderRadius: BorderRadius.circular(20.0),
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
                    BillTypeCapability.registry[entry.billType]?.labelForLocale(context.languageCode) ?? context.tr('流水', 'Entry'),
                fg: semantic.neutralGraphite.foreground,
                bg: semantic.neutralGraphite.tintSurface,
              ),
              if (!entry.confirm)
                _buildPillBadge(
                  label: context.tr('待确认入账', 'Unconfirmed'),
                  fg: semantic.pendingAmber.foreground,
                  bg: semantic.pendingAmber.tintSurface,
                ),
              if (!entry.include)
                _buildPillBadge(
                  label: context.tr('不计入统计', 'Excluded'),
                  fg: semantic.editingSlate.foreground,
                  bg: semantic.editingSlate.tintSurface,
                ),
              if (entry.recycleBin)
                _buildPillBadge(
                  label: context.tr('已作废', 'Voided'),
                  fg: semantic.dangerCrimson.foreground,
                  bg: semantic.dangerCrimson.tintSurface,
                ),
              if (isHighlighted)
                _buildPillBadge(
                  label: context.tr('当前定位明细', 'Located Entry'),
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
                entry.title,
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
            '${entry.tradeTime} · ${entry.accountId == null ? context.tr("无资金账户（核销/豁免）", "No Cash Account (Write-Off)") : (entry.accountName.isEmpty ? context.tr("已选资金账户", "Linked Account") : entry.accountName)}',
            style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
          ),
          if (entry.remark != null && entry.remark!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4.0),
            Text(
              context.tr('备注：${entry.remark}', 'Notes: ${entry.remark}'),
              style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
            ),
          ],
          if (entry.hasFile || !isHardLocked) ...<Widget>[
            const SizedBox(height: 10.0),
            Wrap(
              spacing: 6.0,
              runSpacing: 6.0,
              children: <Widget>[
                if (entry.hasFile)
                  HigButton(
                    key: ValueKey<String>(
                      'order_entry_files_btn_${entry.billId}',
                    ),
                    label: context.tr('查看票据', 'Receipts'),
                    variant: HigButtonVariant.secondary,
                    onPressed: () => cubit.openEntryAttachmentsLightbox(entry),
                  ),
                if (!isHardLocked) ...<Widget>[
                  if (!entry.recycleBin && (!entry.confirm || entry.canConfirm))
                    HigButton(
                      key: ValueKey<String>(
                        'order_entry_confirm_btn_${entry.billId}',
                      ),
                      label: context.tr('确认入账', 'Confirm'),
                      onPressed: (!canWriteOrders ||
                              isBusy ||
                              detail.isClosedArchived)
                          ? null
                          : () => cubit.executeEntryLifecycleAction(
                                entry: entry,
                                action:
                                    FinanceOrderEntryLifecycleAction.confirm,
                              ),
                    ),
                  if (!entry.recycleBin && entry.confirm && entry.canUnconfirm)
                    HigButton(
                      key: ValueKey<String>(
                        'order_entry_unconfirm_btn_${entry.billId}',
                      ),
                      label: context.tr('撤销确认', 'Unconfirm'),
                      variant: HigButtonVariant.secondary,
                      onPressed: (!canWriteOrders ||
                              isBusy ||
                              detail.isClosedArchived)
                          ? null
                          : () => cubit.executeEntryLifecycleAction(
                                entry: entry,
                                action:
                                    FinanceOrderEntryLifecycleAction.unconfirm,
                              ),
                    ),
                  if (!entry.recycleBin)
                    HigButton(
                      key: ValueKey<String>(
                        'order_entry_include_btn_${entry.billId}',
                      ),
                      label: entry.include ? context.tr('设为不计统计', 'Exclude Stats') : context.tr('恢复计入统计', 'Include Stats'),
                      variant: HigButtonVariant.secondary,
                      onPressed: (!canWriteOrders ||
                              isBusy ||
                              detail.isClosedArchived)
                          ? null
                          : () => cubit.toggleEntryInclude(entry),
                    ),
                  _buildEntrySmallActionCapsule(
                    keyName: 'order_entry_edit_btn_${entry.billId}',
                    label: entry.isLegacyLedgerV0ReadOnly ? context.tr('编辑(历史流水只读)', 'Edit (Legacy Read-Only)') : context.tr('编辑', 'Edit'),
                    enabled: editEnabled && !isBusy,
                    semantic: semantic,
                    onTap: () => cubit.launchEditOrderEntry(entry),
                  ),
                  _buildEntrySmallActionCapsule(
                    keyName: 'order_entry_copy_btn_${entry.billId}',
                    label: context.tr('复制同款', 'Duplicate'),
                    enabled: canWriteOrders &&
                        !isBusy &&
                        !detail.isClosedArchived,
                    semantic: semantic,
                    onTap: () => cubit.launchCopyOrderEntryStrict(entry),
                  ),
                  if (!entry.recycleBin && entry.canVoid)
                    HigButton(
                      key: ValueKey<String>(
                        'order_entry_void_btn_${entry.billId}',
                      ),
                      label: context.tr('作废', 'Void'),
                      variant: HigButtonVariant.danger,
                      onPressed: (!canWriteOrders ||
                              isBusy ||
                              detail.isClosedArchived)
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
                      label: context.tr('恢复分录', 'Restore'),
                      onPressed: (!canWriteOrders ||
                              isBusy ||
                              detail.isClosedArchived)
                          ? null
                          : () => cubit.executeEntryLifecycleAction(
                                entry: entry,
                                action:
                                    FinanceOrderEntryLifecycleAction.restore,
                              ),
                    ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────
  // 底部果味模态 Sheet：新建单据 / 编辑单据元数据（无框分组行 + 安全区吸底主按钮）
  // ──────────────────────────────────────────────────────────────

  Future<void> _pickOrderDueDate(
    BuildContext context, {
    required String serverToday,
  }) async {
    final FortuneSurfacePalette surfaces =
        FortuneSemanticTheme.of(context).surfaces;
    final DateTime initial = DateTime.tryParse(_formDueDateController.text.trim()) ??
        DateTime.tryParse(serverToday) ??
        DateTime(2026, 12, 27);
    DateTime tempPicked = initial;

    await showFbAdaptivePickerOverlay<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              HigVibrancySheetHeader(
                child: Row(
                  children: <Widget>[
                    HigTouchTarget(
                      semanticsLabel: sheetCtx.tr('清空到期日', 'Clear Due Date'),
                      onTap: () {
                        setState(() => _formDueDateController.clear());
                        Navigator.of(sheetCtx).pop();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6.0),
                        child: Center(
                          widthFactor: 1.0,
                          child: Text(
                            sheetCtx.tr('清空', 'Clear'),
                            style: TextStyle(
                              fontSize: 14.5,
                              color: surfaces.secondaryInk,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: BalancedCjkLabel(
                          sheetCtx.tr('选择预计结清日期', 'Select Expected Due Date'),
                          style: TextStyle(
                            fontSize: 16.0,
                            fontWeight: FontWeight.w700,
                            color: surfaces.primaryInk,
                          ),
                        ),
                      ),
                    ),
                    HigTouchTarget(
                      semanticsLabel: sheetCtx.tr('确认日期', 'Confirm Date'),
                      onTap: () {
                        final String y =
                            tempPicked.year.toString().padLeft(4, '0');
                        final String m =
                            tempPicked.month.toString().padLeft(2, '0');
                        final String d =
                            tempPicked.day.toString().padLeft(2, '0');
                        setState(() => _formDueDateController.text = '$y-$m-$d');
                        Navigator.of(sheetCtx).pop();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6.0),
                        child: Center(
                          widthFactor: 1.0,
                          child: Text(
                            sheetCtx.tr('确定', 'Done'),
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: FortuneSemanticTheme.of(
                                sheetCtx,
                              ).focusBlue.foreground,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 210.0,
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.date,
                  initialDateTime: initial,
                  minimumYear: 2000,
                  maximumYear: 2100,
                  onDateTimeChanged: (DateTime next) {
                    tempPicked = next;
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOrderFormModalSheetOverlay(
    BuildContext context, {
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
    required bool isEditMode,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
    final String serverToday = cubit.serverTodayYmd;
    final bool lockType = isEditMode;
    final bool lockCounterparty =
        isEditMode && state.selectedOrderHasEntryHistory;
    final FinanceOrderType activeTypeEnum =
        FinanceOrderType.tryFromWireCode(_formSelectedType) ??
        FinanceOrderType.reimbursement;

    FinanceOrderCounterpartyPayeeOptionDto? selectedPayee;
    for (final FinanceOrderCounterpartyPayeeOptionDto p in state.enabledPayees) {
      if (p.payeeId == _formSelectedPayeeId) {
        selectedPayee = p;
        break;
      }
    }

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: cubit.closeOrderFormSheet,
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
                key: ValueKey<String>(
                  isEditMode
                      ? 'finance_order_edit_panel'
                      : 'finance_order_create_panel',
                ),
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
                                isEditMode ? context.tr('编辑单据', 'Edit Order') : context.tr('新建单据', 'New Order'),
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                  color: surfaces.primaryInk,
                                ),
                              ),
                            ),
                            HigSheetCloseButton(
                              buttonKey: const ValueKey<String>(
                                'finance_order_form_cancel_btn',
                              ),
                              semanticsLabel: context.tr('取消并关闭表单', 'Cancel and Close'),
                              onPressed: cubit.closeOrderFormSheet,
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
                              HigGroupedSectionHeader(
                                lockType ? context.tr('单据类型（创建后不可更改）', 'Order Type (Immutable)') : context.tr('单据类型', 'Order Type'),
                                padding: const EdgeInsets.fromLTRB(
                                  4.0,
                                  2.0,
                                  4.0,
                                  6.0,
                                ),
                              ),
                              HigSegmentedControl<int>(
                                selectedValue: _formSelectedType,
                                onChanged: (int code) {
                                  if (!lockType) {
                                    setState(() => _formSelectedType = code);
                                  }
                                },
                                items: <HigSegmentItem<int>>[
                                  for (final FinanceOrderType t
                                      in FinanceOrderType.values)
                                    HigSegmentItem<int>(
                                      value: t.code,
                                      label: t.labelForLocale(context.languageCode),
                                      enabled: !lockType,
                                      itemKey: ValueKey<String>(
                                        'order_form_type_${t.code}',
                                      ),
                                    ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  12.0,
                                  6.0,
                                  12.0,
                                  4.0,
                                ),
                                child: Text(
                                  switch (activeTypeEnum) {
                                    FinanceOrderType.reimbursement =>
                                      context.tr('适用于垫付差旅、办公采购等后续需报销回款的费用', 'Track out-of-pocket travel or work expenses awaiting reimbursement.'),
                                    FinanceOrderType.loanOut =>
                                      context.tr('借出（别人欠我）：记录借给朋友或他人的待收回款项', 'Lent (Owed to You): Track money lent to others awaiting repayment.'),
                                    FinanceOrderType.loanIn =>
                                      context.tr('借入（我欠别人）：记录向他人借入、后续需归还的款项', 'Borrowed (You Owe): Track money borrowed from others to repay later.'),
                                  },
                                  style: TextStyle(
                                    fontSize: 12.0,
                                    color: surfaces.mutedInk,
                                  ),
                                ),
                              ),
                              HigGroupedSectionHeader(context.tr('基本信息', 'Basic Info')),
                              HigGroupedSectionCard(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    HigCupertinoTextFieldRow(
                                      textFieldKey: const ValueKey<String>(
                                        'order_form_title_input',
                                      ),
                                      label: context.tr('单据标题', 'Order Title'),
                                      hintText: context.tr('如 上海差旅报销 / 借给王明周转', 'e.g. NYC Trip Claim / Loan to Alex'),
                                      controller: _formTitleController,
                                    ),
                                    if (state.enabledPayees.isNotEmpty) ...<
                                      Widget
                                    >[
                                      const HigInsetHairline(
                                        indent: HigCupertinoMetrics
                                            .plainRowHairlineIndent,
                                      ),
                                      FbPickerSummaryRow(
                                        rowKey: const ValueKey<String>(
                                          'order_form_payee_picker_row',
                                        ),
                                        leadingIcon: Icons.storefront_outlined,
                                        label: context.tr('常用往来方', 'Saved Payee'),
                                        summaryText:
                                            selectedPayee?.payeeName ??
                                            context.tr('从常用对象中选择', 'Choose from saved payees'),
                                        isPlaceholder: selectedPayee == null,
                                        isHighlighted: selectedPayee != null,
                                        enabled: !lockCounterparty,
                                        onTap: () => _openFormPayeePicker(
                                          context: context,
                                          enabledPayees: state.enabledPayees,
                                        ),
                                      ),
                                    ],
                                    const HigInsetHairline(
                                      indent: HigCupertinoMetrics
                                          .plainRowHairlineIndent,
                                    ),
                                    HigCupertinoTextFieldRow(
                                      textFieldKey: const ValueKey<String>(
                                        'order_form_counterparty_input',
                                      ),
                                      label: context.tr('往来对象', 'Counterparty'),
                                      hintText: lockCounterparty
                                          ? context.tr('已有记账明细，不可更改', 'Locked once entries exist')
                                          : context.tr('公司、同事或借还款人姓名', 'Company, colleague, or person'),
                                      controller:
                                          _formCounterpartyNameController,
                                      enabled: !lockCounterparty,
                                      readOnly: lockCounterparty,
                                      onChanged: (String typed) {
                                        if (_formSelectedPayeeId != null) {
                                          FinanceOrderCounterpartyPayeeOptionDto?
                                              bound;
                                          for (final FinanceOrderCounterpartyPayeeOptionDto p
                                              in state.enabledPayees) {
                                            if (p.payeeId ==
                                                _formSelectedPayeeId) {
                                              bound = p;
                                              break;
                                            }
                                          }
                                          if (bound == null ||
                                              bound.payeeName != typed.trim()) {
                                            setState(() {
                                              _formSelectedPayeeId = null;
                                            });
                                          }
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              HigGroupedSectionHeader(context.tr('预计结清与备注（选填）', 'Due Date & Notes (Optional)')),
                              HigGroupedSectionCard(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    HigCupertinoTextFieldRow(
                                      textFieldKey: const ValueKey<String>(
                                        'order_form_due_date_input',
                                      ),
                                      label: context.tr('预计结清日', 'Expected Due Date'),
                                      hintText: context.tr('选填，如 $serverToday', 'Optional, e.g. $serverToday'),
                                      controller: _formDueDateController,
                                      trailing: HigTouchTarget(
                                        key: const ValueKey<String>(
                                          'order_form_due_date_picker_btn',
                                        ),
                                        semanticsLabel: context.tr('打开日期选择器', 'Open Date Picker'),
                                        onTap: () => _pickOrderDueDate(
                                          context,
                                          serverToday: serverToday,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4.0,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              Icon(
                                                Icons.calendar_today_outlined,
                                                size: 15.0,
                                                color:
                                                    semantic.focusBlue.foreground,
                                              ),
                                              Icon(
                                                Icons.chevron_right_rounded,
                                                size: 18.0,
                                                color: surfaces.mutedInk,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const HigInsetHairline(
                                      indent: HigCupertinoMetrics
                                          .plainRowHairlineIndent,
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16.0,
                                        8.0,
                                        16.0,
                                        8.0,
                                      ),
                                      child: Wrap(
                                        spacing: 8.0,
                                        runSpacing: 6.0,
                                        children: <Widget>[
                                          _buildFilterChip(
                                            keyName:
                                                'order_form_due_preset_today',
                                            label: context.tr('今天 ($serverToday)', 'Today ($serverToday)'),
                                            selected: _formDueDateController
                                                    .text
                                                    .trim() ==
                                                serverToday,
                                            semantic: semantic,
                                            onTap: () => setState(() {
                                              _formDueDateController.text =
                                                  serverToday;
                                            }),
                                          ),
                                          _buildFilterChip(
                                            keyName:
                                                'order_form_due_preset_plus7',
                                            label: context.tr('+7 天', '+7 Days'),
                                            selected: _formDueDateController
                                                    .text
                                                    .trim() ==
                                                ServerTimezoneDateResolver
                                                    .addDaysToYmd(
                                                  serverToday,
                                                  7,
                                                ),
                                            semantic: semantic,
                                            onTap: () => setState(() {
                                              _formDueDateController.text =
                                                  ServerTimezoneDateResolver
                                                      .addDaysToYmd(
                                                serverToday,
                                                7,
                                              );
                                            }),
                                          ),
                                          _buildFilterChip(
                                            keyName:
                                                'order_form_due_preset_plus30',
                                            label: context.tr('+30 天', '+30 Days'),
                                            selected: _formDueDateController
                                                    .text
                                                    .trim() ==
                                                ServerTimezoneDateResolver
                                                    .addDaysToYmd(
                                                  serverToday,
                                                  30,
                                                ),
                                            semantic: semantic,
                                            onTap: () => setState(() {
                                              _formDueDateController.text =
                                                  ServerTimezoneDateResolver
                                                      .addDaysToYmd(
                                                serverToday,
                                                30,
                                              );
                                            }),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const HigInsetHairline(
                                      indent: HigCupertinoMetrics
                                          .plainRowHairlineIndent,
                                    ),
                                    HigCupertinoTextFieldRow(
                                      textFieldKey: const ValueKey<String>(
                                        'order_form_remark_input',
                                      ),
                                      label: context.tr('备注说明', 'Notes'),
                                      hintText: context.tr('选填，补充报销事由或还款约定', 'Optional reimbursement or repayment terms'),
                                      controller: _formRemarkController,
                                      maxLines: 2,
                                    ),
                                  ],
                                ),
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
                              'finance_order_form_submit_btn',
                            ),
                            label: state.isSubmittingMutation
                                ? context.tr('正在保存…', 'Saving…')
                                : (isEditMode ? context.tr('保存修改', 'Save Changes') : context.tr('创建单据', 'Create Order')),
                            isBlindHighFrequency: true,
                            expandFullWidth: true,
                            onPressed: state.isSubmittingMutation
                                ? null
                                : (isEditMode
                                    ? _submitEditMetadata
                                    : _submitCreateOrder),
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
      ],
    );
  }

  // ──────────────────────────────────────────────────────────────
  // 折痕安全内联子面板 2：58 色绯红高危二次确认面板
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
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: accent.foreground, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _buildPillBadge(
                label: isDanger ? context.tr('删除或作废确认', 'Confirm Action') : context.tr('归档状态确认', 'Confirm Archive'),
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
                    label: context.tr('取消返回', 'Cancel'),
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
  // 折痕安全内联子面板 3：页内分页 FinanceOrderAuditVo 时间轴（折叠摘要 / 展开 JSON 双态递归脱敏）
  // ──────────────────────────────────────────────────────────────

  Widget _buildAuditTimelinePanel(
    BuildContext context, {
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
    final String currencyCode =
        state.selectedOrderDetail?.currencyCode ?? state.baseCurrency;
    final String sym = _symbolForCurrency(currencyCode);

    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final bool hideAmounts = maskState.hideAmounts;
        final AmountPrivacyMasker masker = maskState.masker;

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
                  context.tr('单据变更记录（共 ${state.totalAuditLogs} 条）', 'Audit History (${state.totalAuditLogs})'),
                  style: TextStyle(
                    fontSize: 17.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.headlineInk,
                  ),
                ),
                HigButton(
                  key: const ValueKey<String>('finance_order_audit_back_btn'),
                  label: context.tr('返回单据详情', 'Back to Order'),
                  variant: HigButtonVariant.secondary,
                  onPressed: _closeSubPanel,
                ),
              ],
            ),
            const SizedBox(height: 12.0),
            if (state.isLoadingAudit && state.auditLogs.isEmpty)
              HigDecoupledPulseSkeleton(
                statusLabel: context.tr('正在加载变更记录…', 'Loading audit history…'),
                enableLivePulse: false,
              )
            else if (state.auditLogs.isEmpty)
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: surfaces.cardPrimary,
                  borderRadius: BorderRadius.circular(20.0),
                  border: Border.all(color: surfaces.cardDivider),
                ),
                child: Text(
                  context.tr('暂无变更记录。', 'No audit records yet.'),
                  style: TextStyle(fontSize: 13.0, color: surfaces.mutedInk),
                ),
              )
            else ...<Widget>[
              for (final FinanceOrderAuditItemDto log in state.auditLogs) ...<
                Widget
              >[
                _buildSingleAuditLogCard(
                  log: log,
                  isRawJsonExpanded:
                      state.expandedAuditRawJsonIds.contains(log.id),
                  hideAmounts: hideAmounts,
                  masker: masker,
                  currencySymbol: sym,
                  semantic: semantic,
                  onToggleRawJson: () => cubit.toggleAuditRawJsonExpanded(log.id),
                ),
                const SizedBox(height: 10.0),
              ],
              if (state.hasMoreAuditLogs)
                HigButton(
                  key: const ValueKey<String>(
                    'finance_order_audit_load_more_btn',
                  ),
                  label:
                      state.isLoadingMoreAudit ? context.tr('加载更多记录中…', 'Loading more…') : context.tr('加载更多记录', 'Load More'),
                  variant: HigButtonVariant.secondary,
                  expandFullWidth: true,
                  onPressed: state.isLoadingMoreAudit
                      ? null
                      : () => cubit.loadMoreSelectedOrderAuditLogs(),
                ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildSingleAuditLogCard({
    required FinanceOrderAuditItemDto log,
    required bool isRawJsonExpanded,
    required bool hideAmounts,
    required AmountPrivacyMasker masker,
    required String currencySymbol,
    required FortuneSemanticTheme semantic,
    required VoidCallback onToggleRawJson,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final FinanceOrderAuditActionDescriptor desc =
        FinanceOrderAuditActionCatalog.describe(
      rawAction: log.action,
      billId: log.billId,
    );
    final List<String> summaryLines =
        FinanceOrderAuditJsonRedactor.buildReadableSnapshotDiffLines(
      beforeJson: log.beforeJson,
      afterJson: log.afterJson,
      hideAmounts: hideAmounts,
      currencySymbol: currencySymbol,
    );
    final String safeBeforeJson = FinanceOrderAuditJsonRedactor.redactIfHidden(
      log.beforeJson,
      hideAmounts: hideAmounts,
      currencySymbol: currencySymbol,
    );
    final String safeAfterJson = FinanceOrderAuditJsonRedactor.redactIfHidden(
      log.afterJson,
      hideAmounts: hideAmounts,
      currencySymbol: currencySymbol,
    );

    return Container(
      key: ValueKey<String>('finance_order_audit_item_${log.id}'),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8.0,
            runSpacing: 6.0,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Wrap(
                spacing: 6.0,
                runSpacing: 4.0,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  _buildPillBadge(
                    label: desc.labelForLocale(context.languageCode),
                    fg: desc.isEntryAction
                        ? semantic.focusBlue.foreground
                        : semantic.orderIndigo.foreground,
                    bg: desc.isEntryAction
                        ? semantic.focusBlue.tintSurface
                        : semantic.orderIndigo.tintSurface,
                  ),
                  _buildPillBadge(
                    label: context.trMsg(desc.categoryLabelZh),
                    fg: semantic.editingSlate.foreground,
                    bg: semantic.editingSlate.tintSurface,
                  ),
                  if (log.billId != null)
                    _buildPillBadge(
                      label: context.tr('关联单内明细', 'Linked Entry'),
                      fg: semantic.neutralGraphite.foreground,
                      bg: semantic.neutralGraphite.tintSurface,
                    ),
                ],
              ),
              HigActionChip(
                key: ValueKey<String>('audit_toggle_raw_json_btn_${log.id}'),
                label: isRawJsonExpanded ? context.tr('收起详细快照', 'Hide Snapshot') : context.tr('查看变更前后快照', 'View Snapshot'),
                selected: isRawJsonExpanded,
                semanticCard: semantic.focusBlue,
                onTap: onToggleRawJson,
              ),
            ],
          ),
          const SizedBox(height: 6.0),
          Text(
            context.tr('时间：${log.createTime}', 'Time: ${log.createTime}'),
            style: TextStyle(
              fontSize: 12.0,
              color: surfaces.secondaryInk,
            ),
          ),
          const SizedBox(height: 8.0),
          if (!isRawJsonExpanded)
            Container(
              key: ValueKey<String>('audit_collapsed_summary_${log.id}'),
              width: double.infinity,
              padding: const EdgeInsets.all(10.0),
              decoration: BoxDecoration(
                color: surfaces.insetSurface,
                borderRadius: BorderRadius.circular(10.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (final String line in summaryLines)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3.0),
                      child: Semantics(
                        label: masker.formatSemanticsLabel(visibleLabel: line),
                        excludeSemantics: true,
                        child: Text(
                          '• $line',
                          softWrap: true,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: surfaces.primaryInk,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            )
          else
            Container(
              key: ValueKey<String>('audit_expanded_raw_json_${log.id}'),
              width: double.infinity,
              padding: const EdgeInsets.all(10.0),
              decoration: BoxDecoration(
                color: surfaces.insetSurface,
                borderRadius: BorderRadius.circular(10.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    context.tr('变更前内容：', 'Before:'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: surfaces.mutedInk,
                    ),
                  ),
                  const SizedBox(height: 4.0),
                  Semantics(
                    label: masker.formatSemanticsLabel(
                      visibleLabel: safeBeforeJson,
                    ),
                    excludeSemantics: true,
                    child: Text(
                      safeBeforeJson,
                      key: ValueKey<String>('audit_before_json_text_${log.id}'),
                      softWrap: true,
                      style: TextStyle(
                        fontSize: 12.0,
                        color: surfaces.primaryInk,
                        fontFeatures: HigTextStyles.tabularFigureFeatures,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                    context.tr('变更后内容：', 'After:'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: surfaces.mutedInk,
                    ),
                  ),
                  const SizedBox(height: 4.0),
                  Semantics(
                    label: masker.formatSemanticsLabel(
                      visibleLabel: safeAfterJson,
                    ),
                    excludeSemantics: true,
                    child: Text(
                      safeAfterJson,
                      key: ValueKey<String>('audit_after_json_text_${log.id}'),
                      softWrap: true,
                      style: TextStyle(
                        fontSize: 12.0,
                        color: surfaces.primaryInk,
                        fontFeatures: HigTextStyles.tabularFigureFeatures,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────
  // 折痕安全内联子面板 4：历史单据与孤立流水核对工作台（View 4.3）
  // ──────────────────────────────────────────────────────────────

  Widget _buildReconciliationWorkbenchPanel(
    BuildContext context, {
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();

    return ListView(
      key: const ValueKey<String>(
        'finance_orders_reconciliation_workbench_panel',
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
              context.tr('历史单据与流水核对台（共 ${state.totalReconciliationItems} 项）', 'Reconciliation Desk (${state.totalReconciliationItems})'),
              style: TextStyle(
                fontSize: 17.0,
                fontWeight: FontWeight.w700,
                color: surfaces.headlineInk,
              ),
            ),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigButton(
                  key: const ValueKey<String>(
                    'finance_order_recon_export_csv_btn',
                  ),
                  label: state.isExportingReconciliationCsv
                      ? context.tr('导出中…', 'Exporting…')
                      : context.tr('导出核对 CSV', 'Export Audit CSV'),
                  variant: HigButtonVariant.secondary,
                  onPressed: (!state.canExportReconciliationCsv ||
                          state.isExportingReconciliationCsv)
                      ? null
                      : () => cubit.exportReconciliationCsv(),
                ),
                HigButton(
                  key: const ValueKey<String>('finance_order_recon_back_btn'),
                  label: context.tr('返回单据列表', 'Back to Orders'),
                  variant: HigButtonVariant.secondary,
                  onPressed: cubit.closeReconciliationWorkbench,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12.0),
        if (state.isLoadingReconciliation && state.reconciliationItems.isEmpty)
          HigDecoupledPulseSkeleton(
            statusLabel: context.tr('正在扫描历史单据与流水核对报告…', 'Scanning reconciliation report…'),
            enableLivePulse: false,
          )
        else if (state.reconciliationItems.isEmpty)
          Container(
            padding: const EdgeInsets.all(18.0),
            decoration: BoxDecoration(
              color: surfaces.cardPrimary,
              borderRadius: BorderRadius.circular(20.0),
              border: Border.all(color: surfaces.cardDivider),
            ),
            child: Text(
              context.tr('当前账本全部单据与关联流水账实一致，无待核对历史差异。', 'All orders and linked entries are consistent. No reconciliation issues found.'),
              style: TextStyle(fontSize: 13.5, color: surfaces.secondaryInk),
            ),
          )
        else ...<Widget>[
          for (int i = 0; i < state.reconciliationItems.length; i++) ...<Widget>[
            _buildSingleReconciliationReportCard(
              context,
              index: i,
              item: state.reconciliationItems[i],
              state: state,
              semantic: semantic,
            ),
            const SizedBox(height: 10.0),
          ],
          if (state.hasMoreReconciliationItems)
            HigButton(
              key: const ValueKey<String>('finance_order_recon_load_more_btn'),
              label: state.isLoadingMoreReconciliation
                  ? context.tr('加载更多核对项中…', 'Loading more…')
                  : context.tr('加载更多核对项', 'Load More'),
              variant: HigButtonVariant.secondary,
              expandFullWidth: true,
              onPressed: state.isLoadingMoreReconciliation
                  ? null
                  : () => cubit.loadMoreReconciliationItems(),
            ),
        ],
      ],
    );
  }

  Widget _buildSingleReconciliationReportCard(
    BuildContext context, {
    required int index,
    required FinanceOrderReconciliationItemDto item,
    required FinanceOrdersState state,
    required FortuneSemanticTheme semantic,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final FinanceOrdersCubit cubit = context.read<FinanceOrdersCubit>();
    final String curr = item.primaryCurrencyCode;
    final List<(String, DecimalMoney?)> fiveAmounts = <(String, DecimalMoney?)>[
      (context.tr('原出账金额', 'Original Outflow'), item.originalOutMoney),
      (context.tr('原入账金额', 'Original Inflow'), item.originalInMoney),
      (context.tr('候选发生额', 'Candidate Issued'), item.candidateIssuedMoney),
      (context.tr('候选已结清', 'Candidate Settled'), item.candidateSettledMoney),
      (context.tr('候选待结清', 'Candidate Pending'), item.candidatePendingMoney),
    ];

    return Container(
      key: ValueKey<String>(
        'recon_report_card_${item.orderId ?? "orphan"}_${item.billId ?? index}',
      ),
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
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
                label: item.isOrphanBillReport ? context.tr('未关联单据历史流水', 'Unlinked Legacy Entry') : context.tr('待核对单据', 'Order Needs Review'),
                fg: item.isOrphanBillReport
                    ? semantic.dangerCrimson.foreground
                    : semantic.pendingAmber.foreground,
                bg: item.isOrphanBillReport
                    ? semantic.dangerCrimson.tintSurface
                    : semantic.pendingAmber.tintSurface,
              ),
              _buildPillBadge(
                label: item.cashEffectKnown ? context.tr('资金变动已明确', 'Cash Flow Verified') : context.tr('资金变动待核实', 'Cash Flow Pending'),
                fg: item.cashEffectKnown
                    ? semantic.systemSuccessTeal.foreground
                    : semantic.editingSlate.foreground,
                bg: item.cashEffectKnown
                    ? semantic.systemSuccessTeal.tintSurface
                    : semantic.editingSlate.tintSurface,
              ),
              if (item.currencyCodes.isNotEmpty)
                _buildPillBadge(
                  label:
                      context.tr('币种 ${item.currencyCodes.map<String>(FbCurrencyDisplayHelper.cleanCurrencyCode).join(" / ")}', 'Currency ${item.currencyCodes.map<String>(FbCurrencyDisplayHelper.cleanCurrencyCode).join(" / ")}'),
                  fg: semantic.orderIndigo.foreground,
                  bg: semantic.orderIndigo.tintSurface,
                ),
              if (item.accountIds.isNotEmpty)
                _buildPillBadge(
                  label: context.tr('涉及 ${item.accountIds.length} 个资金账户', '${item.accountIds.length} Accounts'),
                  fg: semantic.neutralGraphite.foreground,
                  bg: semantic.neutralGraphite.tintSurface,
                ),
            ],
          ),
          const SizedBox(height: 10.0),
          for (final String code in item.issueCodes)
            Padding(
              padding: const EdgeInsets.only(bottom: 6.0),
              child: Container(
                padding: const EdgeInsets.all(8.0),
                decoration: BoxDecoration(
                  color: semantic.pendingAmber.tintSurface,
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      FinanceOrderReconciliationIssue.displayTitleForCode(code),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: semantic.pendingAmber.foreground,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      FinanceOrderReconciliationIssue.displayGuidanceForCode(
                        code,
                      ),
                      style: TextStyle(
                        fontSize: 12.0,
                        color: surfaces.primaryInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8.0),
          Wrap(
            spacing: 10.0,
            runSpacing: 8.0,
            children: <Widget>[
              for (final (String label, DecimalMoney? val) in fiveAmounts)
                Container(
                  constraints: const BoxConstraints(minWidth: 112.0),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.0,
                    vertical: 6.0,
                  ),
                  decoration: BoxDecoration(
                    color: surfaces.insetSurface,
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 11.0,
                          color: surfaces.mutedInk,
                        ),
                      ),
                      const SizedBox(height: 2.0),
                      _buildNullableMetricAmount(
                        money: val,
                        currencyCode: curr,
                        tone: AmountSemanticTone.orderIndigo,
                        semantic: semantic,
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (item.note != null && item.note!.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 8.0),
            Text(
              context.tr('核对说明：${item.note}', 'Note: ${context.trMsg(item.note!)}'),
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
          ],
          if (item.canConfirmOrderReconciliation) ...<Widget>[
            const SizedBox(height: 10.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                if (state.canWriteOrders)
                  HigButton(
                    key: ValueKey<String>(
                      'recon_workbench_confirm_order_btn_${item.orderId}',
                    ),
                    label: context.tr('确认核对无误', 'Confirm Verified'),
                    onPressed: state.isSubmittingMutation
                        ? null
                        : () => cubit.confirmReconciliationItemOrder(
                              item.orderId!,
                              knownVersion: item.version,
                            ),
                  ),
                HigButton(
                  key: ValueKey<String>(
                    'recon_workbench_open_order_btn_${item.orderId}',
                  ),
                  label: context.tr('查看单据详情', 'View Order'),
                  variant: HigButtonVariant.secondary,
                  onPressed: () => cubit.selectOrder(item.orderId!),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ── 通用原子视觉构件（100% 58 色注册白名单） ──

  Widget _buildOpaqueLockableActionButton({
    required String keyName,
    required String label,
    required bool enabled,
    required FortuneSemanticTheme semantic,
    required VoidCallback onTap,
  }) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final Color bg =
        enabled ? semantic.focusBlue.solidFill : surfaces.disabledContainer;
    final Color fg = enabled
        ? semantic.focusBlue.onSolidForeground
        : surfaces.disabledForeground;

    return HigTouchTarget(
      key: ValueKey<String>(keyName),
      semanticsLabel: enabled ? label : '$label (Locked)',
      onTap: enabled ? onTap : null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(
            color: enabled ? semantic.focusBlue.solidFill : surfaces.cardDivider,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
          child: Center(
            widthFactor: 1.0,
            child: BalancedCjkLabel(
              label,
              maxLines: 2,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ),
      ),
    );
  }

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
    String? keyName,
  }) {
    return DecoratedBox(
      key: keyName != null ? ValueKey<String>(keyName) : null,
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
        : (selected ? semantic.focusBlue.tintSurface : surfaces.insetSurface);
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

  static String _symbolForCurrency(String rawIso) {
    return switch (rawIso.trim().toUpperCase()) {
      'CNY' || 'RMB' || 'JPY' => '¥',
      'USD' => r'$',
      'EUR' => '€',
      'GBP' => '£',
      'HKD' => r'HK$',
      'TWD' => r'NT$',
      'SGD' => r'S$',
      final String other => FbCurrencyDisplayHelper.cleanCurrencyCode(other),
    };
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

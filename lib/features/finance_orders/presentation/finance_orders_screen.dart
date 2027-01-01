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
              semanticsLabel: canWrite ? ctx.t('finance_orders.s_0f501ca4') : ctx.t('finance_orders.s_5564dc1a'),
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
                  ? ctx.t('finance_orders.s_ea67c21c', <String, Object?>{'p0': issueCount})
                  : ctx.t('finance_orders.s_a7d85440'),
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
                          sheetCtx.t('finance_orders.s_f773c18e'),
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
                              ? sheetCtx.t('finance_orders.s_d4a60d90', <String, Object?>{'p0': issueCount})
                              : sheetCtx.t('finance_orders.s_06397ba0'),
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
                                            ? sheetCtx.t('finance_orders.s_bf907293', <String, Object?>{'p0': issueCount})
                                            : sheetCtx.t('finance_orders.s_06397ba0'),
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          color: surfaces.primaryInk,
                                        ),
                                      ),
                                      const SizedBox(height: 2.0),
                                      Text(
                                        sheetCtx.t('finance_orders.s_52cc2046'),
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
                          semanticsLabel: sheetCtx.t('finance_orders.s_738f9875'),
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
                                            ? sheetCtx.t('finance_orders.s_ecdc37ca')
                                            : sheetCtx.t('finance_orders.s_738f9875'),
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
                                        sheetCtx.t('finance_orders.s_283d9a9d'),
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
        label: context.t('finance_orders.s_f23179ff'),
        subtitle: context.t('finance_orders.s_6e6322e6'),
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
      title: context.t('finance_orders.s_4ab4125c'),
      searchHint: context.t('finance_orders.s_b6565e41'),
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
              statusLabel: context.t('finance_orders.s_6f2b9ef7'),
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
                    context.t('finance_orders.s_e14d5563'),
                    style: TextStyle(
                      fontSize: 15.0,
                      fontWeight: FontWeight.w700,
                      color: surfaces.primaryInk,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  Text(
                    state.canWriteOrders
                        ? context.t('finance_orders.s_c23a3faa')
                        : context.t('finance_orders.s_2758ea85'),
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
                label: state.isLoadingMoreOrders ? context.t('finance_orders.s_f236cd03') : context.t('finance_orders.s_7e02f0c9'),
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
            context.t('finance_orders.s_11284d93'),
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
        label: context.t('finance_orders.s_85c3c23b', <String, Object?>{'p0': summary.reimbursementCount}),
        money: summary.reimbursementMoney,
        overdueMoney: summary.overdueReimbursementMoney,
        currencyCode: curr,
        tone: AmountSemanticTone.orderIndigo,
        semantic: semantic,
      ),
      _buildSummaryMetricTile(
        label: context.t('finance_orders.s_5fa54c25', <String, Object?>{'p0': summary.receivableCount}),
        money: summary.receivableMoney,
        overdueMoney: summary.overdueReceivableMoney,
        currencyCode: curr,
        tone: AmountSemanticTone.positiveInflow,
        semantic: semantic,
      ),
      _buildSummaryMetricTile(
        label: context.t('finance_orders.s_661c2e23', <String, Object?>{'p0': summary.payableCount}),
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
                      label: context.t('finance_orders.s_61a84669', <String, Object?>{'p0': summary.reviewRequiredCount}),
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
                      label: context.t('finance_orders.s_1497a318', <String, Object?>{'p0': summary.orphanLegacyBillCount}),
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
                  context.t('finance_orders.s_fdc335df'),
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
                            semanticsLabel: sheetCtx.t('finance_orders.s_34294eff'),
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
                                  sheetCtx.t('bills.s_deea90f0'),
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
                                sheetCtx.t('finance_orders.s_d6939a38'),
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
                              sheetCtx.t('finance_orders.s_fe375870'),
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
                                      label: sheetCtx.t('finance_orders.s_3d612796'),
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
                            HigGroupedSectionHeader(sheetCtx.t('finance_orders.s_65b075fa')),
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
                            HigGroupedSectionHeader(sheetCtx.t('finance_orders.s_747b0fc6')),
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
                                        sheetCtx.t('finance_orders.s_98d3d9e2'),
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
                                      semanticsLabel: sheetCtx.t('finance_orders.s_98d3d9e2'),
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
                hintText: context.t('finance_orders.s_0c0767b2'),
                onChanged: cubit.onKeywordChangedDebounced,
                onClear: () => cubit.onKeywordChangedDebounced(''),
              ),
            ),
            const SizedBox(width: 8.0),
            HigTouchTarget(
              key: const ValueKey<String>('finance_orders_filter_funnel_btn'),
              semanticsLabel:
                  advCount > 0 ? context.t('finance_orders.s_0f25ed6a', <String, Object?>{'p0': advCount}) : context.t('finance_orders.s_dcdc9252'),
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
              label: context.t('bills.s_bafb97cd'),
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
              label: context.t('finance_orders.s_901876e8'),
              itemKey: const ValueKey<String>('core_status_using'),
            ),
            HigSegmentItem<String>(
              value: 'settled',
              label: context.t('finance_orders.s_248e2581'),
              itemKey: const ValueKey<String>('core_status_settled'),
            ),
            HigSegmentItem<String>(
              value: 'all',
              label: context.t('bills.s_bafb97cd'),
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
                              ? context.t('finance_orders.s_5394b541')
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
                                overdueDays > 0 ? context.t('finance_orders.s_c7a6852e', <String, Object?>{'p0': overdueDays}) : context.t('finance_orders.s_48a2ac2f'),
                            fg: semantic.dangerCrimson.foreground,
                            bg: semantic.dangerCrimson.tintSurface,
                          ),
                        if (order.pendingEntryCount > 0)
                          _buildPillBadge(
                            label: context.t('finance_orders.s_fb99c0a3', <String, Object?>{'p0': order.pendingEntryCount}),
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
                      context.t('finance_orders.s_50667848', <String, Object?>{'p0': order.dueDate}),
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
        title: context.t('finance_orders.s_60594a96', <String, Object?>{'p0': state.selectedOrderDetail!.title}),
        description:
            context.t('finance_orders.s_d65b3b29'),
        confirmKey: 'finance_order_confirm_remove_submit_btn',
        confirmLabel: context.t('bills.s_0ad952f3'),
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
        title: context.t('finance_orders.s_a8585778', <String, Object?>{'p0': state.selectedOrderDetail!.title}),
        description:
            context.t('finance_orders.s_a3e9a414'),
        confirmKey: 'finance_order_confirm_close_submit_btn',
        confirmLabel: context.t('finance_orders.s_3fb928d0'),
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
        title: context.t('finance_orders.s_2392c017', <String, Object?>{'p0': target.title}),
        description:
            context.t('finance_orders.s_019dd058', <String, Object?>{'p0': target.title}),
        confirmKey: 'order_entry_confirm_void_submit_btn',
        confirmLabel: context.t('finance_orders.s_42188230'),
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
            statusLabel: context.t('finance_orders.s_a610d7d9'),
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
            context.t('finance_orders.s_6f66eaf1'),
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
                label: context.t('finance_orders.s_4aacf595'),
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
                  ? context.t('finance_orders.s_8eedf8ae')
                  : context.t('finance_orders.s_a48e29ee'),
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
                        ? context.t('finance_orders.s_5394b541')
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
                          overdueDays > 0 ? context.t('finance_orders.s_08d1121b', <String, Object?>{'p0': overdueDays}) : context.t('finance_orders.s_48a2ac2f'),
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
                context.t('finance_orders.s_08ccf294', <String, Object?>{'p0': detail.counterpartyName, 'p1': FbCurrencyDisplayHelper.cleanCurrencyCode(detail.currencyCode)}),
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
                      context.t('finance_orders.s_1f7e77bf', <String, Object?>{'p0': detail.dueDate, 'p1': dueCountdownLabel != null ? " ($dueCountdownLabel)" : "", 'p2': dueCountdownLabel != null ? " (${context.trMsg(dueCountdownLabel)})" : ""}),
                    if (detail.submitTime != null) context.t('finance_orders.s_d3a46efa', <String, Object?>{'p0': detail.submitTime}),
                    if (detail.closeTime != null) context.t('finance_orders.s_b3f40dda', <String, Object?>{'p0': detail.closeTime}),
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
                  context.t('finance_orders.s_f2d9f0eb', <String, Object?>{'p0': detail.remark}),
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
                        label: context.t('finance_orders.s_7047fc2c'),
                        variant: HigButtonVariant.secondary,
                        expandFullWidth: true,
                        onPressed: () => _openEditMetadataPanel(detail),
                      ),
                    if (detail.effectiveCanClose && state.canWriteOrders)
                      HigButton(
                        key: const ValueKey<String>('finance_order_close_btn'),
                        label: context.t('finance_orders.s_278bd515'),
                        variant: HigButtonVariant.secondary,
                        expandFullWidth: true,
                        onPressed: () => setState(() {
                          _subPanelMode = _InlineSubPanelMode.confirmCloseOrder;
                        }),
                      ),
                    if (detail.effectiveCanReopen && state.canWriteOrders)
                      HigButton(
                        key: const ValueKey<String>('finance_order_reopen_btn'),
                        label: context.t('finance_orders.s_44a6aa72'),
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
                        label: context.t('finance_orders.s_aeca8ce1'),
                        variant: HigButtonVariant.danger,
                        expandFullWidth: true,
                        onPressed: () => setState(() {
                          _subPanelMode =
                              _InlineSubPanelMode.confirmDeleteEmptyOrder;
                        }),
                      ),
                    HigButton(
                      key: const ValueKey<String>('finance_order_audit_btn'),
                      label: context.t('finance_orders.s_10abcd6c'),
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
                  context.t('finance_orders.s_cd7efe29'),
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.pendingAmber.foreground,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  context.trMsg(detail.reconciliationNote ?? detail.readOnlyReason ?? context.t('finance_orders.s_3363f590')),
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
                        label: context.t('finance_orders.s_eebf0f4e'),
                        onPressed: state.isSubmittingMutation
                            ? null
                            : () => cubit.confirmSelectedOrderReconciliation(),
                      ),
                    HigButton(
                      key: const ValueKey<String>(
                        'finance_order_banner_export_csv_btn',
                      ),
                      label: context.t('finance_orders.s_a48e29ee'),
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
                    label: context.t('finance_orders.s_5387643f', <String, Object?>{'p0': cas.versionTransitionBadge}),
                    fg: semantic.dangerCrimson.foreground,
                    bg: surfaces.cardPrimary,
                  ),
                ],
              ),
              const SizedBox(height: 8.0),
              Text(
                context.t('finance_orders.s_20fad9dd', <String, Object?>{'p0': cas.versionTransitionBadge}),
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
                    label: context.t('finance_orders.s_d7719208'),
                    enabled: canResubmit,
                    semantic: semantic,
                    onTap: () => cubit.confirmCasRefreshAndResubmit(),
                  ),
                  HigButton(
                    key: const ValueKey<String>(
                      'finance_orders_cas_view_latest_btn',
                    ),
                    label: context.t('finance_orders.s_ea4da9af'),
                    variant: HigButtonVariant.secondary,
                    onPressed: () => cubit.escapeCasViewLatestOrderDetail(),
                  ),
                  HigButton(
                    key: const ValueKey<String>(
                      'finance_orders_cas_switch_order_btn',
                    ),
                    label: context.t('finance_orders.s_04d15006'),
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
            context.t('finance_orders.s_5ecbc71c'),
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: semantic.dangerCrimson.foreground,
            ),
          ),
          const SizedBox(height: 6.0),
          Text(
            context.t('finance_orders.s_321fdbf0', <String, Object?>{'p0': conflict.attemptedOperationLabelZh, 'p1': context.trMsg(conflict.attemptedOperationLabelZh)}),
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
                label: context.t('finance_orders.s_6fb4edfa'),
                onPressed: () => cubit.inspectRemoteAfter30016Conflict(),
              ),
              HigButton(
                key: const ValueKey<String>(
                  'finance_orders_30016_rotate_req_btn',
                ),
                label: context.t('finance_orders.s_dbde68b4'),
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
      (context.t('finance_orders.s_3137d4d9'), detail.pendingAmountMoney, AmountSemanticTone.orderIndigo),
      (context.t('finance_orders.s_6a94d712'), detail.issuedAmountMoney, AmountSemanticTone.neutral),
      (context.t('finance_orders.s_35ebeed5'), detail.settledAmountMoney, AmountSemanticTone.positiveInflow),
      (context.t('finance_orders.s_60768510'), detail.adjustedAmountMoney, AmountSemanticTone.pendingAmber),
      (context.t('finance_orders.s_dd5be739'), detail.outAmountMoney, AmountSemanticTone.negativeOutflow),
      (context.t('finance_orders.s_fd0a24db'), detail.inAmountMoney, AmountSemanticTone.positiveInflow),
      (context.t('finance_orders.s_e838aaa2'), detail.interestIncomeMoney, AmountSemanticTone.positiveInflow),
      (context.t('finance_orders.s_ea5d1b65'), detail.interestExpenseMoney, AmountSemanticTone.negativeOutflow),
      (context.t('finance_orders.s_bd629154'), detail.feeAmountMoney, AmountSemanticTone.negativeOutflow),
      (context.t('finance_orders.s_59bfac2b'), detail.netCostOrIncomeMoney, AmountSemanticTone.neutral),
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
            context.t('finance_orders.s_2e64efac', <String, Object?>{'p0': FbCurrencyDisplayHelper.formatLocalizedNameOnly(curr, languageCode: context.languageCode)}),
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
              maskState.hideAmounts ? '$sym ••••' : context.t('finance_orders.s_7317fffa');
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
              context.t('finance_orders.s_5a568625'),
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: surfaces.disabledForeground,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              context.t('finance_orders.s_65fdce18'),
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
              context.t('finance_orders.s_8d82c77c'),
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              context.t('finance_orders.s_af2a306f'),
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
              label: context.t('finance_orders.s_ed15d0db'),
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
            context.t('finance_orders.s_98690ecd'),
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
          ? context.t('finance_orders.s_d5cdfad1', <String, Object?>{'p0': cap.labelZh, 'p1': cap.labelForLocale(context.languageCode)})
          : context.t('finance_orders.s_0f7f8f5c', <String, Object?>{'p0': cap.labelZh, 'p1': capsule.disabledReasonZh, 'p2': cap.labelForLocale(context.languageCode), 'p3': context.trMsg(capsule.disabledReasonZh)}),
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
                context.t('finance_orders.s_cb01e22c', <String, Object?>{'p0': state.totalEntries}),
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
              statusLabel: context.t('finance_orders.s_38bc3b40'),
              placeholderBarCount: 2,
              enableLivePulse: false,
            )
          else if (state.entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0),
              child: Text(
                context.t('finance_orders.s_3acad04e'),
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
                    BillTypeCapability.registry[entry.billType]?.labelForLocale(context.languageCode) ?? context.t('finance_orders.s_e9587b42'),
                fg: semantic.neutralGraphite.foreground,
                bg: semantic.neutralGraphite.tintSurface,
              ),
              if (!entry.confirm)
                _buildPillBadge(
                  label: context.t('bills.s_f73e7303'),
                  fg: semantic.pendingAmber.foreground,
                  bg: semantic.pendingAmber.tintSurface,
                ),
              if (!entry.include)
                _buildPillBadge(
                  label: context.t('bills.s_09018b06'),
                  fg: semantic.editingSlate.foreground,
                  bg: semantic.editingSlate.tintSurface,
                ),
              if (entry.recycleBin)
                _buildPillBadge(
                  label: context.t('finance_orders.s_499c60c9'),
                  fg: semantic.dangerCrimson.foreground,
                  bg: semantic.dangerCrimson.tintSurface,
                ),
              if (isHighlighted)
                _buildPillBadge(
                  label: context.t('finance_orders.s_c25ae172'),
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
            '${entry.tradeTime} · ${entry.accountId == null ? context.t('finance_orders.s_c3c5d96e') : (entry.accountName.isEmpty ? context.t('finance_orders.s_f7143de2') : entry.accountName)}',
            style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
          ),
          if (entry.remark != null && entry.remark!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4.0),
            Text(
              context.t('finance_orders.s_f2d9f0eb', <String, Object?>{'p0': entry.remark}),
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
                    label: context.t('finance_orders.s_d901b407'),
                    variant: HigButtonVariant.secondary,
                    onPressed: () => cubit.openEntryAttachmentsLightbox(entry),
                  ),
                if (!isHardLocked) ...<Widget>[
                  if (!entry.recycleBin && (!entry.confirm || entry.canConfirm))
                    HigButton(
                      key: ValueKey<String>(
                        'order_entry_confirm_btn_${entry.billId}',
                      ),
                      label: context.t('bills.s_ef6af249'),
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
                      label: context.t('finance_orders.s_d27ddd7e'),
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
                      label: entry.include ? context.t('finance_orders.s_92c70343') : context.t('finance_orders.s_76b5f478'),
                      variant: HigButtonVariant.secondary,
                      onPressed: (!canWriteOrders ||
                              isBusy ||
                              detail.isClosedArchived)
                          ? null
                          : () => cubit.toggleEntryInclude(entry),
                    ),
                  _buildEntrySmallActionCapsule(
                    keyName: 'order_entry_edit_btn_${entry.billId}',
                    label: entry.isLegacyLedgerV0ReadOnly ? context.t('finance_orders.s_a61f06b0') : context.t('bills.s_ed035142'),
                    enabled: editEnabled && !isBusy,
                    semantic: semantic,
                    onTap: () => cubit.launchEditOrderEntry(entry),
                  ),
                  _buildEntrySmallActionCapsule(
                    keyName: 'order_entry_copy_btn_${entry.billId}',
                    label: context.t('bills.s_5cfbf83b'),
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
                      label: context.t('finance_orders.s_65c4fd6f'),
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
                      label: context.t('finance_orders.s_cf4b9570'),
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
                      semanticsLabel: sheetCtx.t('finance_orders.s_e431c201'),
                      onTap: () {
                        setState(() => _formDueDateController.clear());
                        Navigator.of(sheetCtx).pop();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6.0),
                        child: Center(
                          widthFactor: 1.0,
                          child: Text(
                            sheetCtx.t('design_system.s_c69ad09e'),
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
                          sheetCtx.t('finance_orders.s_e52cad66'),
                          style: TextStyle(
                            fontSize: 16.0,
                            fontWeight: FontWeight.w700,
                            color: surfaces.primaryInk,
                          ),
                        ),
                      ),
                    ),
                    HigTouchTarget(
                      semanticsLabel: sheetCtx.t('bills.s_1ad8ce05'),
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
                            sheetCtx.t('bills.s_1450d985'),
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
          child: HigDismissibleSheetSurface(
            enabled: !state.isSubmittingMutation,
            onDismiss: cubit.closeOrderFormSheet,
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
                                isEditMode ? context.t('finance_orders.s_d402dd42') : context.t('finance_orders.s_0f501ca4'),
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
                              semanticsLabel: context.t('finance_orders.s_15aa427d'),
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
                                lockType ? context.t('finance_orders.s_29445629') : context.t('finance_orders.s_79a11d2a'),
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
                                      context.t('finance_orders.s_ad21d2c4'),
                                    FinanceOrderType.loanOut =>
                                      context.t('finance_orders.s_c957be18'),
                                    FinanceOrderType.loanIn =>
                                      context.t('finance_orders.s_f9a4127c'),
                                  },
                                  style: TextStyle(
                                    fontSize: 12.0,
                                    color: surfaces.mutedInk,
                                  ),
                                ),
                              ),
                              HigGroupedSectionHeader(context.t('finance_orders.s_a35fb190')),
                              HigGroupedSectionCard(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    HigCupertinoTextFieldRow(
                                      textFieldKey: const ValueKey<String>(
                                        'order_form_title_input',
                                      ),
                                      label: context.t('finance_orders.s_1ed953df'),
                                      hintText: context.t('finance_orders.s_4bfd6512'),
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
                                        label: context.t('finance_orders.s_7f897279'),
                                        summaryText:
                                            selectedPayee?.payeeName ??
                                            context.t('finance_orders.s_618e9736'),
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
                                      label: context.t('finance_orders.s_dd4be1ae'),
                                      hintText: lockCounterparty
                                          ? context.t('finance_orders.s_8741f609')
                                          : context.t('finance_orders.s_2c7cf502'),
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
                              HigGroupedSectionHeader(context.t('finance_orders.s_b8da8e0d')),
                              HigGroupedSectionCard(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    HigCupertinoTextFieldRow(
                                      textFieldKey: const ValueKey<String>(
                                        'order_form_due_date_input',
                                      ),
                                      label: context.t('finance_orders.s_dc6cdba0'),
                                      hintText: context.t('finance_orders.s_ad575d9b', <String, Object?>{'p0': serverToday}),
                                      controller: _formDueDateController,
                                      trailing: HigTouchTarget(
                                        key: const ValueKey<String>(
                                          'order_form_due_date_picker_btn',
                                        ),
                                        semanticsLabel: context.t('finance_orders.s_2448d9cc'),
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
                                            label: context.t('finance_orders.s_e7caed4a', <String, Object?>{'p0': serverToday}),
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
                                            label: context.t('finance_orders.s_0a649f81'),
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
                                            label: context.t('finance_orders.s_27ca9279'),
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
                                      label: context.t('accounts.s_5ca9b662'),
                                      hintText: context.t('finance_orders.s_92e32b6e'),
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
                                ? context.t('finance_orders.s_706f1b9d')
                                : (isEditMode ? context.t('finance_orders.s_ff97607d') : context.t('finance_orders.s_cf9542ed')),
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
                label: isDanger ? context.t('finance_orders.s_7c1fd32d') : context.t('finance_orders.s_3009207e'),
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
                    label: context.t('finance_orders.s_69cacb61'),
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
                  context.t('finance_orders.s_64d6fd5e', <String, Object?>{'p0': state.totalAuditLogs}),
                  style: TextStyle(
                    fontSize: 17.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.headlineInk,
                  ),
                ),
                HigButton(
                  key: const ValueKey<String>('finance_order_audit_back_btn'),
                  label: context.t('finance_orders.s_1615a932'),
                  variant: HigButtonVariant.secondary,
                  onPressed: _closeSubPanel,
                ),
              ],
            ),
            const SizedBox(height: 12.0),
            if (state.isLoadingAudit && state.auditLogs.isEmpty)
              HigDecoupledPulseSkeleton(
                statusLabel: context.t('finance_orders.s_cfe0e411'),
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
                  context.t('finance_orders.s_fc76e7a5'),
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
                      state.isLoadingMoreAudit ? context.t('finance_orders.s_c85b16a0') : context.t('finance_orders.s_e6644718'),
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
                      label: context.t('finance_orders.s_aa0c5056'),
                      fg: semantic.neutralGraphite.foreground,
                      bg: semantic.neutralGraphite.tintSurface,
                    ),
                ],
              ),
              HigActionChip(
                key: ValueKey<String>('audit_toggle_raw_json_btn_${log.id}'),
                label: isRawJsonExpanded ? context.t('finance_orders.s_28f16989') : context.t('finance_orders.s_90ff1833'),
                selected: isRawJsonExpanded,
                semanticCard: semantic.focusBlue,
                onTap: onToggleRawJson,
              ),
            ],
          ),
          const SizedBox(height: 6.0),
          Text(
            context.t('finance_orders.s_4268973b', <String, Object?>{'p0': log.createTime}),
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
                    context.t('finance_orders.s_17c440bd'),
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
                    context.t('finance_orders.s_34110ecb'),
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
              context.t('finance_orders.s_e5fb800c', <String, Object?>{'p0': state.totalReconciliationItems}),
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
                      ? context.t('finance_orders.s_8eedf8ae')
                      : context.t('finance_orders.s_a48e29ee'),
                  variant: HigButtonVariant.secondary,
                  onPressed: (!state.canExportReconciliationCsv ||
                          state.isExportingReconciliationCsv)
                      ? null
                      : () => cubit.exportReconciliationCsv(),
                ),
                HigButton(
                  key: const ValueKey<String>('finance_order_recon_back_btn'),
                  label: context.t('finance_orders.s_a609e7a0'),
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
            statusLabel: context.t('finance_orders.s_d9913c35'),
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
              context.t('finance_orders.s_0d0b66f6'),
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
                  ? context.t('finance_orders.s_57d00130')
                  : context.t('finance_orders.s_b89f6358'),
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
      (context.t('finance_orders.s_47b2fa5e'), item.originalOutMoney),
      (context.t('finance_orders.s_5b28abc4'), item.originalInMoney),
      (context.t('finance_orders.s_c7cd44b4'), item.candidateIssuedMoney),
      (context.t('finance_orders.s_55463556'), item.candidateSettledMoney),
      (context.t('finance_orders.s_a2f3fc61'), item.candidatePendingMoney),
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
                label: item.isOrphanBillReport ? context.t('finance_orders.s_270097a9') : context.t('finance_orders.s_645f9748'),
                fg: item.isOrphanBillReport
                    ? semantic.dangerCrimson.foreground
                    : semantic.pendingAmber.foreground,
                bg: item.isOrphanBillReport
                    ? semantic.dangerCrimson.tintSurface
                    : semantic.pendingAmber.tintSurface,
              ),
              _buildPillBadge(
                label: item.cashEffectKnown ? context.t('finance_orders.s_a6a45f80') : context.t('finance_orders.s_bd91dd89'),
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
                      context.t('finance_orders.s_3513039c', <String, Object?>{'p0': item.currencyCodes.map<String>(FbCurrencyDisplayHelper.cleanCurrencyCode).join(" / ")}),
                  fg: semantic.orderIndigo.foreground,
                  bg: semantic.orderIndigo.tintSurface,
                ),
              if (item.accountIds.isNotEmpty)
                _buildPillBadge(
                  label: context.t('finance_orders.s_5af93bbd', <String, Object?>{'p0': item.accountIds.length}),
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
              context.t('finance_orders.s_90eb3fda', <String, Object?>{'p0': item.note, 'p1': context.trMsg(item.note!)}),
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
                    label: context.t('finance_orders.s_876eda20'),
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
                  label: context.t('finance_orders.s_fcbe961e'),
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

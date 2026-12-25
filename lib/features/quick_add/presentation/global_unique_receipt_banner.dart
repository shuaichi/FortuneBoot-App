import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/quick_add/application/quick_add_cubit.dart';
import 'package:fortuneboot/features/quick_add/data/quick_add_models_and_service.dart';

/// 全局唯一入账回执高对比青绿卡片浮层（严格对齐《卷 A-02 §5.2》与《卷 C-01 图 7C》）。
///
/// 【工程约束 / 防误报】
/// 1. 色彩严格取自 58 色注册白名单：
///    - 亮色模式：`#FFFFFF`（`HigColorTokens.cardPrimaryLight`）主底 + `#0F766E`（`HigColorTokens.successTealLight`）边框与主青绿；
///    - 暗色模式：`#082421`（`HigColorTokens.tealTintDark`）深青绿底 + `#2DD4BF`（`HigColorTokens.successTealDark`）边框与主青绿；
/// 2. 折痕安全定位：双屏纵向折痕锚定左/主屏底部，半折横向折痕锚定上半屏底部，`0px` 跨越 `24pt` 物理折痕禁区；
/// 3. 右上角独立 `>= 44x44pt` `×` 关闭热区 + 底部双等宽（`>= 1.35x` 自动纵向平铺防孤字）`>= 44x44pt` 按钮：
///    `再记一笔` 与 `查看此笔流水`（按服务端精确主键 `#billId` 直达，绝不依赖列表首条猜测）。
class GlobalUniqueReceiptBanner extends StatelessWidget {
  const GlobalUniqueReceiptBanner({
    required this.posture,
    required this.quickAddCubit,
    required this.onRecordAnotherRequested,
    super.key,
  });

  final PostureMetrics posture;
  final QuickAddCubit quickAddCubit;
  final VoidCallback onRecordAnotherRequested;

  @override
  Widget build(BuildContext context) {
    double left = 16.0;
    double right = 16.0;
    double bottom = posture.layoutProfile == LayoutProfile.phoneCompact
        ? 84.0
        : 20.0;

    if (posture.layoutProfile == LayoutProfile.foldableDualScreen &&
        posture.primaryPaneRect != null) {
      left = posture.primaryPaneRect!.left + 16.0;
      right =
          posture.viewportSize.width - posture.primaryPaneRect!.right + 16.0;
      bottom = 84.0;
    } else if (posture.layoutProfile ==
            LayoutProfile.foldableTabletopHalfOpened &&
        posture.primaryPaneRect != null) {
      bottom =
          posture.viewportSize.height - posture.primaryPaneRect!.bottom + 12.0;
    }

    return Positioned(
      key: const ValueKey<String>('global_unique_receipt_positioned'),
      left: left,
      right: right,
      bottom: bottom,
      child: BlocBuilder<ReceiptOwnerCubit, ReceiptOwnerState>(
        builder: (BuildContext context, ReceiptOwnerState receipt) {
          if (!receipt.hasActiveReceipt || receipt.billId == null) {
            return const IgnorePointer(child: SizedBox.shrink());
          }

          final FortuneSemanticTheme semantic =
              FortuneSemanticTheme.of(context);
          final FortuneSurfacePalette surfaces = semantic.surfaces;
          final bool isDark = semantic.brightness == Brightness.dark;
          final Color cardBg = isDark
              ? HigColorTokens.tealTintDark
              : HigColorTokens.cardPrimaryLight;
          final Color accentTeal = isDark
              ? HigColorTokens.successTealDark
              : HigColorTokens.successTealLight;

          final TextScaler scaler = MediaQuery.textScalerOf(context);
          final bool expandedScale = scaler is HigTypographyScale
              ? scaler.isExpandedAccessibilityLayout
              : (scaler.scale(10.0) / 10.0) >= 1.35;

          final String currencyIso =
              (receipt.currencyCode ?? 'CNY').trim().toUpperCase();
          final String currencySymbol =
              QuickAddEquationSummary.currencySymbolForIso(currencyIso);
          final int billType = receipt.billType ?? 1;
          final String typeLabel =
              BillTypeCapability.registry[billType]?.labelZh ?? '流水';
          final String titleText = (receipt.title ?? '').trim().isNotEmpty
              ? receipt.title!.trim()
              : typeLabel;

          return Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480.0),
              child: DecoratedBox(
                key: ValueKey<String>(
                  'global_unique_receipt_card_${receipt.billId}',
                ),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(16.0),
                  border: Border.all(color: accentTeal, width: 1.5),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '✓ 已入账 #${receipt.billId} · $typeLabel${receipt.isConfirmed ? "" : " (待确认)"}',
                                  key: const ValueKey<String>(
                                    'receipt_banner_header_text',
                                  ),
                                  style: TextStyle(
                                    fontSize: 13.0,
                                    fontWeight: FontWeight.w700,
                                    color: accentTeal,
                                    fontFeatures:
                                        HigTextStyles.tabularFigureFeatures,
                                  ),
                                ),
                                const SizedBox(height: 4.0),
                                Wrap(
                                  spacing: 8.0,
                                  runSpacing: 4.0,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: <Widget>[
                                    Text(
                                      titleText,
                                      style: TextStyle(
                                        fontSize: 14.0,
                                        fontWeight: FontWeight.w700,
                                        color: surfaces.primaryInk,
                                      ),
                                    ),
                                    if (receipt.displayAmount != null)
                                      SensitiveAmountText(
                                        key: const ValueKey<String>(
                                          'receipt_banner_sensitive_amount',
                                        ),
                                        money: receipt.displayAmount!,
                                        currencyPrefix: currencySymbol,
                                        style: TextStyle(
                                          fontSize: 14.0,
                                          fontWeight: FontWeight.w700,
                                          color: accentTeal,
                                        ),
                                      ),
                                    Text(
                                      currencyIso,
                                      style: TextStyle(
                                        fontSize: 12.0,
                                        fontWeight: FontWeight.w600,
                                        color: surfaces.secondaryInk,
                                      ),
                                    ),
                                  ],
                                ),
                                if ((receipt.accountSummary ?? '')
                                    .trim()
                                    .isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 2.0),
                                  Text(
                                    receipt.accountSummary!,
                                    style: TextStyle(
                                      fontSize: 12.0,
                                      color: surfaces.secondaryInk,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 8.0),
                          HigIconButton(
                            key: const ValueKey<String>(
                              'receipt_banner_close_btn',
                            ),
                            icon: Icons.close,
                            semanticsLabel: '关闭入账回执',
                            foregroundColor: accentTeal,
                            backgroundColor: cardBg,
                            onPressed: () =>
                                context.read<ReceiptOwnerCubit>().dismiss(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10.0),
                      if (!expandedScale)
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: HigButton(
                                key: const ValueKey<String>(
                                  'receipt_action_record_another',
                                ),
                                label: '再记一笔',
                                variant: HigButtonVariant.secondary,
                                expandFullWidth: true,
                                onPressed: () {
                                  context.read<ReceiptOwnerCubit>().dismiss();
                                  onRecordAnotherRequested();
                                },
                              ),
                            ),
                            const SizedBox(width: 10.0),
                            Expanded(
                              child: HigButton(
                                key: const ValueKey<String>(
                                  'receipt_action_view_bill',
                                ),
                                label: '查看此笔流水',
                                expandFullWidth: true,
                                onPressed: () {
                                  context.read<ReceiptOwnerCubit>().dismiss();
                                  quickAddCubit.viewReceiptBillByExactId(
                                    receipt,
                                  );
                                },
                              ),
                            ),
                          ],
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            HigButton(
                              key: const ValueKey<String>(
                                'receipt_action_record_another',
                              ),
                              label: '再记一笔',
                              variant: HigButtonVariant.secondary,
                              expandFullWidth: true,
                              onPressed: () {
                                context.read<ReceiptOwnerCubit>().dismiss();
                                onRecordAnotherRequested();
                              },
                            ),
                            const SizedBox(height: 8.0),
                            HigButton(
                              key: const ValueKey<String>(
                                'receipt_action_view_bill',
                              ),
                              label: '查看此笔流水',
                              expandFullWidth: true,
                              onPressed: () {
                                context.read<ReceiptOwnerCubit>().dismiss();
                                quickAddCubit.viewReceiptBillByExactId(
                                  receipt,
                                );
                              },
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
    );
  }
}

/// 待确认报销/借贷单据分录（`confirm == false && orderId != null`）按 `#billId` 直达的专属详情抽屉。
class QuickAddPendingOrderReceiptDetailModal extends StatelessWidget {
  const QuickAddPendingOrderReceiptDetailModal({
    required this.posture,
    required this.quickAddCubit,
    super.key,
  });

  final PostureMetrics posture;
  final QuickAddCubit quickAddCubit;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QuickAddCubit, QuickAddState>(
      bloc: quickAddCubit,
      buildWhen: (QuickAddState p, QuickAddState c) =>
          p.inspectedReceiptDetailBill != c.inspectedReceiptDetailBill ||
          p.inspectedReceiptOrderContext != c.inspectedReceiptOrderContext ||
          p.isConfirmingReceiptEntry != c.isConfirmingReceiptEntry,
      builder: (BuildContext context, QuickAddState state) {
        final FortuneBillDto? bill = state.inspectedReceiptDetailBill;
        if (bill == null) {
          return const IgnorePointer(child: SizedBox.shrink());
        }
        final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
        final FortuneSurfacePalette surfaces = semantic.surfaces;
        final String sym = QuickAddEquationSummary.currencySymbolForIso(
          bill.currencyCode,
        );

        return HigAdaptiveModal(
          posture: posture,
          title: '单据分录回执详情 #${bill.billId}',
          onClose: quickAddCubit.closeInspectedReceiptDetail,
          child: Column(
            key: ValueKey<String>(
              'pending_order_receipt_detail_modal_${bill.billId}',
            ),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              DecoratedBox(
                decoration: BoxDecoration(
                  color: semantic.orderIndigo.tintSurface,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: semantic.orderIndigo.foreground),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '关联单据 #${bill.orderId ?? "-"} · 分录 #${bill.billId}',
                        style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w700,
                          color: semantic.orderIndigo.foreground,
                        ),
                      ),
                      const SizedBox(height: 6.0),
                      Text(
                        '${bill.title}（${bill.capability.labelZh}）',
                        style: TextStyle(
                          fontSize: 15.0,
                          fontWeight: FontWeight.w700,
                          color: surfaces.primaryInk,
                        ),
                      ),
                      const SizedBox(height: 6.0),
                      SensitiveAmountText(
                        money: bill.amount,
                        currencyPrefix: sym,
                        style: TextStyle(
                          fontSize: 18.0,
                          fontWeight: FontWeight.w700,
                          color: surfaces.primaryInk,
                        ),
                      ),
                      const SizedBox(height: 6.0),
                      Text(
                        '状态：${bill.confirm ? "已确认入账" : "待确认分录"} · ${bill.include ? "计入统计" : "不计统计"}',
                        style: TextStyle(
                          fontSize: 12.0,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        '交易时间：${bill.tradeTime}',
                        style: TextStyle(
                          fontSize: 12.0,
                          color: surfaces.mutedInk,
                          fontFeatures: HigTextStyles.tabularFigureFeatures,
                        ),
                      ),
                      if (bill.remark.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 4.0),
                        Text(
                          '备注：${bill.remark}',
                          style: TextStyle(
                            fontSize: 12.0,
                            color: surfaces.secondaryInk,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12.0),
              if (!bill.confirm && state.inspectedReceiptOrderContext != null) ...<Widget>[
                HigButton(
                  key: const ValueKey<String>(
                    'pending_order_receipt_confirm_btn',
                  ),
                  label: state.isConfirmingReceiptEntry ? '确认中…' : '原位确认入账',
                  expandFullWidth: true,
                  onPressed: state.isConfirmingReceiptEntry
                      ? null
                      : () => quickAddCubit.confirmInspectedReceiptOrderEntry(),
                ),
                const SizedBox(height: 8.0),
              ],
              if (bill.orderId != null) ...<Widget>[
                HigButton(
                  key: const ValueKey<String>(
                    'pending_order_receipt_open_workbench_btn',
                  ),
                  label: '前往单据工作台定位',
                  variant: HigButtonVariant.secondary,
                  expandFullWidth: true,
                  onPressed: quickAddCubit.jumpToFinanceOrderWorkbenchFromReceipt,
                ),
                const SizedBox(height: 8.0),
              ],
              HigButton(
                key: const ValueKey<String>(
                  'pending_order_receipt_detail_close_btn',
                ),
                label: '关闭详情',
                variant: HigButtonVariant.secondary,
                expandFullWidth: true,
                onPressed: quickAddCubit.closeInspectedReceiptDetail,
              ),
            ],
          ),
        );
      },
    );
  }
}

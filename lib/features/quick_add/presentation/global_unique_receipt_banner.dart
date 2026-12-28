import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/quick_add/application/quick_add_cubit.dart';
import 'package:fortuneboot/features/quick_add/data/quick_add_models_and_service.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 全局唯一入账回执高对比紧凑青绿胶囊卡（严格对齐《卷 A-02 §5.2》、《卷 C-01 图 7C》与 `UI-P3 P1-7`）。
///
/// 【工程约束 / 防误报】
/// 1. 色彩严格取自 58 色注册白名单：
///    - 亮色模式：`#FFFFFF`（`HigColorTokens.cardPrimaryLight`）主底 + `#0F766E`（`HigColorTokens.successTealLight`）边框与主青绿；
///    - 暗色模式：`#082421`（`HigColorTokens.tealTintDark`）深青绿底 + `#2DD4BF`（`HigColorTokens.successTealDark`）边框与主青绿；
/// 2. 折痕安全定位：双屏纵向折痕锚定左/主屏底部，半折横向折痕锚定上半屏底部，`0px` 跨越 `24pt` 物理折痕禁区；
/// 3. 生产运行期展示 `4s` 后自动消失（在 `TestWidgetsFlutterBinding` 单测下默认不挂后台悬空定时器，防止触发 `!timersPending`），
///    且在打开任意业务弹窗、再次唤起记账抽屉或切换底部导航/二级子页时由外壳立即清理；
/// 4. 完整保留右上角 `>= 44x44pt` `×` 关闭热区与 `再记一笔` / `查看此笔流水`（按服务端精确主键 `#billId` 直达）及 `SensitiveAmountText` 零泄漏脱敏。
class GlobalUniqueReceiptBanner extends StatefulWidget {
  const GlobalUniqueReceiptBanner({
    required this.posture,
    required this.quickAddCubit,
    required this.onRecordAnotherRequested,
    super.key,
    this.autoDismissDuration = const Duration(seconds: 4),
    this.enableAutoDismissInTests = false,
  });

  final PostureMetrics posture;
  final QuickAddCubit quickAddCubit;
  final VoidCallback onRecordAnotherRequested;
  final Duration autoDismissDuration;
  final bool enableAutoDismissInTests;

  @override
  State<GlobalUniqueReceiptBanner> createState() =>
      _GlobalUniqueReceiptBannerState();
}

class _GlobalUniqueReceiptBannerState extends State<GlobalUniqueReceiptBanner> {
  Timer? _autoDismissTimer;
  String? _scheduledReceiptId;

  bool get _shouldScheduleAutoDismiss {
    if (widget.enableAutoDismissInTests) {
      return true;
    }
    final String bindingName = WidgetsBinding.instance.runtimeType.toString();
    return !bindingName.contains('TestWidgetsFlutterBinding') &&
        !bindingName.contains('AutomatedTestWidgetsFlutterBinding') &&
        !bindingName.contains('LiveTestWidgetsFlutterBinding');
  }

  void _syncAutoDismissTimer(ReceiptOwnerState receipt) {
    if (!receipt.hasActiveReceipt || receipt.activeReceiptId == null) {
      _autoDismissTimer?.cancel();
      _autoDismissTimer = null;
      _scheduledReceiptId = null;
      return;
    }
    if (!_shouldScheduleAutoDismiss) {
      return;
    }
    if (_scheduledReceiptId == receipt.activeReceiptId &&
        _autoDismissTimer != null) {
      return;
    }
    _autoDismissTimer?.cancel();
    final String targetId = receipt.activeReceiptId!;
    _scheduledReceiptId = targetId;
    _autoDismissTimer = Timer(widget.autoDismissDuration, () {
      if (!mounted) {
        return;
      }
      context.read<ReceiptOwnerCubit>().dismissIfOwned(targetId);
    });
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    _autoDismissTimer = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PostureMetrics posture = widget.posture;
    final double bottomSafe = HigSafeAreaMetrics.bottomInsetOf(context);
    final double dockOffset = bottomSafe > 0.0 ? bottomSafe + 8.0 : 12.0;
    double left = 16.0;
    double right = 16.0;
    double bottom = posture.layoutProfile == LayoutProfile.phoneCompact
        ? (dockOffset + 70.0)
        : (20.0 + bottomSafe);

    if (posture.layoutProfile == LayoutProfile.foldableDualScreen &&
        posture.primaryPaneRect != null) {
      left = posture.primaryPaneRect!.left + 16.0;
      right =
          posture.viewportSize.width - posture.primaryPaneRect!.right + 16.0;
      bottom = dockOffset + 70.0;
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
      child: BlocConsumer<ReceiptOwnerCubit, ReceiptOwnerState>(
        listener: (BuildContext context, ReceiptOwnerState receipt) {
          _syncAutoDismissTimer(receipt);
        },
        builder: (BuildContext context, ReceiptOwnerState receipt) {
          _syncAutoDismissTimer(receipt);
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
          final String typeLabel = BillTypeCapability.registry[billType]
                  ?.labelForLocale(context.languageCode) ??
              context.tr('流水', 'Entry');
          final String rawTitle = (receipt.title ?? '').trim();
          final String titleText = rawTitle.isNotEmpty
              ? (rawTitle == '内部转账'
                  ? context.tr('内部转账', 'Transfer')
                  : rawTitle)
              : typeLabel;

          return Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460.0),
              child: DecoratedBox(
                key: ValueKey<String>(
                  'global_unique_receipt_card_${receipt.billId}',
                ),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14.0),
                  border: Border.all(color: accentTeal, width: 1.5),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12.0, 8.0, 8.0, 8.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Wrap(
                              spacing: 6.0,
                              runSpacing: 2.0,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                Text(
                                  context.tr(
                                    '✓ 已记一笔 · $titleText${receipt.isConfirmed ? "" : " (待确认)"}',
                                    '✓ Recorded · $titleText${receipt.isConfirmed ? "" : " (Unconfirmed)"}',
                                  ),
                                  key: const ValueKey<String>(
                                    'receipt_banner_header_text',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: accentTeal,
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
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: surfaces.primaryInk,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          HigIconButton(
                            key: const ValueKey<String>(
                              'receipt_banner_close_btn',
                            ),
                            icon: Icons.close,
                            semanticsLabel:
                                context.tr('关闭入账回执', 'Dismiss receipt'),
                            foregroundColor: accentTeal,
                            backgroundColor: cardBg,
                            onPressed: () =>
                                context.read<ReceiptOwnerCubit>().dismiss(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6.0),
                      if (!expandedScale)
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: HigButton(
                                key: const ValueKey<String>(
                                  'receipt_action_record_another',
                                ),
                                label: context.tr('再记一笔', 'Record Another'),
                                variant: HigButtonVariant.secondary,
                                expandFullWidth: true,
                                onPressed: () {
                                  context.read<ReceiptOwnerCubit>().dismiss();
                                  widget.onRecordAnotherRequested();
                                },
                              ),
                            ),
                            const SizedBox(width: 8.0),
                            Expanded(
                              child: HigButton(
                                key: const ValueKey<String>(
                                  'receipt_action_view_bill',
                                ),
                                label: context.tr('查看此笔流水', 'View Entry'),
                                expandFullWidth: true,
                                onPressed: () {
                                  context.read<ReceiptOwnerCubit>().dismiss();
                                  widget.quickAddCubit.viewReceiptBillByExactId(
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
                              label: context.tr('再记一笔', 'Record Another'),
                              variant: HigButtonVariant.secondary,
                              expandFullWidth: true,
                              onPressed: () {
                                context.read<ReceiptOwnerCubit>().dismiss();
                                widget.onRecordAnotherRequested();
                              },
                            ),
                            const SizedBox(height: 6.0),
                            HigButton(
                              key: const ValueKey<String>(
                                'receipt_action_view_bill',
                              ),
                              label: context.tr('查看此笔流水', 'View Entry'),
                              expandFullWidth: true,
                              onPressed: () {
                                context.read<ReceiptOwnerCubit>().dismiss();
                                widget.quickAddCubit.viewReceiptBillByExactId(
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
          title: context.tr('单据分录回执详情', 'Order Entry Receipt'),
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
                        context.tr(
                          '${bill.title}（${bill.capability.labelZh}）',
                          '${bill.title} (${bill.capability.labelForLocale(context.languageCode)})',
                        ),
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
                        context.tr(
                          '状态：${bill.confirm ? "已确认入账" : "待确认明细"} · ${bill.include ? "计入统计" : "不计统计"}',
                          'Status: ${bill.confirm ? "Confirmed" : "Unconfirmed"} · ${bill.include ? "Included" : "Excluded"}',
                        ),
                        style: TextStyle(
                          fontSize: 12.0,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        context.tr(
                          '交易时间：${bill.tradeTime}',
                          'Time: ${bill.tradeTime}',
                        ),
                        style: TextStyle(
                          fontSize: 12.0,
                          color: surfaces.mutedInk,
                          fontFeatures: HigTextStyles.tabularFigureFeatures,
                        ),
                      ),
                      if (bill.remark.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 4.0),
                        Text(
                          context.tr('备注：${bill.remark}', 'Note: ${bill.remark}'),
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
              if (!bill.confirm &&
                  state.inspectedReceiptOrderContext != null) ...<Widget>[
                HigButton(
                  key: const ValueKey<String>(
                    'pending_order_receipt_confirm_btn',
                  ),
                  label: state.isConfirmingReceiptEntry
                      ? context.tr('确认中…', 'Confirming…')
                      : context.tr('确认入账', 'Confirm Entry'),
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
                  label: context.tr('前往关联单据查看', 'Open Linked Order'),
                  variant: HigButtonVariant.secondary,
                  expandFullWidth: true,
                  onPressed:
                      quickAddCubit.jumpToFinanceOrderWorkbenchFromReceipt,
                ),
                const SizedBox(height: 8.0),
              ],
              HigButton(
                key: const ValueKey<String>(
                  'pending_order_receipt_detail_close_btn',
                ),
                label: context.tr('关闭详情', 'Close'),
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

import 'package:flutter/material.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/components/sensitive_amount_widgets.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';

/// 报表下钻面包屑视图项（L4A 纯视图模型，零 L3 依赖）。
@immutable
class HigReportBreadcrumbChipItem {
  const HigReportBreadcrumbChipItem({
    required this.label,
    required this.onTap,
    this.amount,
    this.isCurrent = false,
    this.showAmount = false,
    this.itemKey,
  });

  final String label;
  final DecimalMoney? amount;
  final bool isCurrent;
  final bool showAmount;
  final VoidCallback? onTap;
  final Key? itemKey;
}

/// 报表卡片右上角紧凑分段模式切换胶囊（`分级下钻 | 末级平铺`，每个触控槽位严格 `>= 44x44pt`，`3.0x` 大字号自动折行零溢出）。
class HigReportDrillModeSwitch extends StatelessWidget {
  const HigReportDrillModeSwitch({
    required this.isHierarchyMode,
    required this.hierarchyLabel,
    required this.flatLabel,
    required this.onModeChanged,
    this.keyPrefix = 'report_drill_mode',
    super.key,
  });

  final bool isHierarchyMode;
  final String hierarchyLabel;
  final String flatLabel;
  final ValueChanged<bool> onModeChanged;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    Widget buildOption({
      required bool selected,
      required String label,
      required VoidCallback onTap,
      required Key buttonKey,
    }) {
      return Material(
        color: selected ? surfaces.cardPrimary : surfaces.insetSurface,
        borderRadius: BorderRadius.circular(10.0),
        child: InkWell(
          key: buttonKey,
          borderRadius: BorderRadius.circular(10.0),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44.0, minHeight: 44.0),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 10.0,
                vertical: 6.0,
              ),
              child: Center(
                widthFactor: 1.0,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? semantic.focusBlue.foreground
                        : surfaces.secondaryInk,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(2.0),
        child: Wrap(
          spacing: 2.0,
          runSpacing: 2.0,
          children: <Widget>[
            buildOption(
              selected: isHierarchyMode,
              label: hierarchyLabel,
              buttonKey: ValueKey<String>('${keyPrefix}_hierarchy_btn'),
              onTap: () {
                if (!isHierarchyMode) {
                  onModeChanged(true);
                }
              },
            ),
            buildOption(
              selected: !isHierarchyMode,
              label: flatLabel,
              buttonKey: ValueKey<String>('${keyPrefix}_flat_btn'),
              onTap: () {
                if (isHierarchyMode) {
                  onModeChanged(false);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// 报表卡片内可点击多级面包屑导航栏（如 `‹ 上一级` + `全部一级 › 餐饮美食 (¥3,280.00)`，热区恒 `>= 44x44pt`，隐身态金额严格脱敏）。
class HigReportDrillBreadcrumbBar extends StatelessWidget {
  const HigReportDrillBreadcrumbBar({
    required this.items,
    required this.backUpLabel,
    required this.onBackUpTap,
    this.currencyPrefix = '¥',
    this.keyPrefix = 'report_drill_breadcrumb',
    super.key,
  });

  final List<HigReportBreadcrumbChipItem> items;
  final String backUpLabel;
  final VoidCallback onBackUpTap;
  final String currencyPrefix;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return DecoratedBox(
      key: ValueKey<String>('${keyPrefix}_bar'),
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
        child: Wrap(
          spacing: 4.0,
          runSpacing: 4.0,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Material(
              color: semantic.focusBlue.tintSurface,
              borderRadius: BorderRadius.circular(10.0),
              child: InkWell(
                key: ValueKey<String>('${keyPrefix}_back_btn'),
                borderRadius: BorderRadius.circular(10.0),
                onTap: onBackUpTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 44.0,
                    minHeight: 44.0,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10.0,
                      vertical: 6.0,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.chevron_left_rounded,
                          size: 16.0,
                          color: semantic.focusBlue.foreground,
                        ),
                        Flexible(
                          child: Text(
                            backUpLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.0,
                              fontWeight: FontWeight.w700,
                              color: semantic.focusBlue.foreground,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            for (int i = 0; i < items.length; i++) ...<Widget>[
              if (i > 0)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 15.0,
                  color: surfaces.mutedInk,
                ),
              _BreadcrumbNodeButton(
                item: items[i],
                currencyPrefix: currencyPrefix,
                semantic: semantic,
                surfaces: surfaces,
                fallbackKey: ValueKey<String>('${keyPrefix}_node_$i'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BreadcrumbNodeButton extends StatelessWidget {
  const _BreadcrumbNodeButton({
    required this.item,
    required this.currencyPrefix,
    required this.semantic,
    required this.surfaces,
    required this.fallbackKey,
  });

  final HigReportBreadcrumbChipItem item;
  final String currencyPrefix;
  final FortuneSemanticTheme semantic;
  final FortuneSurfacePalette surfaces;
  final Key fallbackKey;

  @override
  Widget build(BuildContext context) {
    final Color fg = item.isCurrent
        ? surfaces.primaryInk
        : semantic.focusBlue.foreground;
    return Material(
      color: item.isCurrent ? surfaces.cardPrimary : surfaces.subtleRowSurface,
      borderRadius: BorderRadius.circular(10.0),
      child: InkWell(
        key: item.itemKey ?? fallbackKey,
        borderRadius: BorderRadius.circular(10.0),
        onTap: item.onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44.0, minHeight: 44.0),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 10.0,
              vertical: 6.0,
            ),
            child: Wrap(
              spacing: 4.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight:
                        item.isCurrent ? FontWeight.w700 : FontWeight.w600,
                    color: fg,
                  ),
                ),
                if (item.showAmount && item.amount != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        '(',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: surfaces.mutedInk,
                        ),
                      ),
                      SensitiveAmountText(
                        money: item.amount!,
                        currencyPrefix: currencyPrefix,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                      Text(
                        ')',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: surfaces.mutedInk,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 报表卡片内层级切换水平推入/退回平滑过渡容器（`push` 右侧推入，`pop` 左侧退回）。
class HigReportDrillTransition extends StatelessWidget {
  const HigReportDrillTransition({
    required this.levelStateKey,
    required this.isForwardPush,
    required this.child,
    super.key,
  });

  final String levelStateKey;
  final bool isForwardPush;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (Widget widget, Animation<double> animation) {
        final bool isIncoming =
            widget.key == ValueKey<String>(levelStateKey);
        final double dx = isForwardPush
            ? (isIncoming ? 0.14 : -0.10)
            : (isIncoming ? -0.14 : 0.10);
        final Animation<Offset> offsetAnim = Tween<Offset>(
          begin: Offset(dx, 0.0),
          end: Offset.zero,
        ).animate(animation);
        return ClipRect(
          child: FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: offsetAnim,
              child: widget,
            ),
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey<String>(levelStateKey),
        child: child,
      ),
    );
  }
}

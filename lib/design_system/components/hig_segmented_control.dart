import 'package:flutter/widgets.dart';
import 'package:fortuneboot/design_system/components/hig_touch_targets.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/tokens/registered_hex_whitelist.dart';
import 'package:fortuneboot/design_system/typography/balanced_cjk_label.dart';
import 'package:fortuneboot/design_system/typography/hig_typography_scale.dart';

/// 单个 iOS 滑动分段控件条目定义（100% 遵循 58 色白名单与 `>= 44×44pt` 触控热区）。
@immutable
class HigSegmentItem<T> {
  const HigSegmentItem({
    required this.value,
    required this.label,
    this.itemKey,
    this.leadingIcon,
    this.enabled = true,
    this.semanticsLabel,
  });

  final T value;
  final String label;
  final Key? itemKey;
  final IconData? leadingIcon;
  final bool enabled;
  final String? semanticsLabel;
}

/// Apple HIG 统一圆角凹槽分段滑轨控件（复刻卷 A `rounded-[12px]` 底轨 + `rounded-[9px]` 选中滑块）。
///
/// - 亮色底轨：`#E2E8F0`（`HigColorTokens.cardDividerLight`），选中滑块：`#FFFFFF`（`HigColorTokens.cardPrimaryLight`）配微阴影；
/// - 暗色底轨：`#1C1C1E`（`HigColorTokens.cardPrimaryDark`），选中滑块：`#2C2C2E`（`HigColorTokens.insetSecondaryDark`）配细描边；
/// - 大字号（`>= 2.0x`）或极窄容器下自动平滑切换为纵向等宽分段，消除截断、溢出与末行孤字。
class HigSegmentedControl<T> extends StatelessWidget {
  const HigSegmentedControl({
    required this.items,
    required this.selectedValue,
    required this.onChanged,
    super.key,
    this.forceVerticalAtExpanded135x = false,
  }) : assert(items.length >= 2, 'HigSegmentedControl 至少需要 2 个分段项');

  final List<HigSegmentItem<T>> items;
  final T selectedValue;
  final ValueChanged<T> onChanged;
  final bool forceVerticalAtExpanded135x;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool isDark = semantic.brightness == Brightness.dark;

    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final double scaleFactor = scaler is HigTypographyScale
        ? scaler.scaleFactor
        : (scaler.scale(10.0) / 10.0);
    final bool stackForScale = forceVerticalAtExpanded135x
        ? scaleFactor >= HigTypographyScale.expandedLayoutThreshold
        : scaleFactor >= HigTypographyScale.largeScaleAnchor;

    final Color trackBg = isDark
        ? HigColorTokens.cardPrimaryDark
        : HigColorTokens.cardDividerLight;
    final Color trackBorder = isDark
        ? HigColorTokens.cardPrimaryLight.withValues(alpha: 0.12)
        : HigColorTokens.inputSlateLight.withValues(alpha: 0.70);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // 常态 1.0x 手机单栏可用宽度约 328~358pt：每项保证 >= 76pt 即可水平等分排布；
        // >= 2.0x 大字号或极窄分栏（单段不足 76pt * scaleFactor）时自动切换为纵向等宽分段。
        final double minPerSegmentWidth = 76.0 * scaleFactor;
        final bool tooNarrowForRow = constraints.maxWidth.isFinite &&
            constraints.maxWidth < (items.length * minPerSegmentWidth + 12.0);
        final bool useVerticalLayout = stackForScale || tooNarrowForRow;

        return DecoratedBox(
          decoration: BoxDecoration(
            color: trackBg,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: trackBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.all(4.0),
            child: useVerticalLayout
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (int i = 0; i < items.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(height: 4.0),
                        _buildSegmentThumb(
                          item: items[i],
                          isSelected: items[i].value == selectedValue,
                          isDark: isDark,
                          surfaces: surfaces,
                        ),
                      ],
                    ],
                  )
                : Row(
                    children: <Widget>[
                      for (int i = 0; i < items.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(width: 4.0),
                        Expanded(
                          child: _buildSegmentThumb(
                            item: items[i],
                            isSelected: items[i].value == selectedValue,
                            isDark: isDark,
                            surfaces: surfaces,
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _buildSegmentThumb({
    required HigSegmentItem<T> item,
    required bool isSelected,
    required bool isDark,
    required FortuneSurfacePalette surfaces,
  }) {
    final Color thumbBg = !isSelected
        ? HigColorTokens.transparent
        : (isDark
            ? HigColorTokens.insetSecondaryDark
            : HigColorTokens.cardPrimaryLight);
    final Color fg = !item.enabled
        ? surfaces.disabledForeground
        : (isSelected ? surfaces.primaryInk : surfaces.mutedInk);

    return HigTouchTarget(
      key: item.itemKey,
      selected: isSelected,
      semanticsLabel: item.semanticsLabel ?? item.label,
      onTap: item.enabled ? () => onChanged(item.value) : null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: thumbBg,
          borderRadius: BorderRadius.circular(9.0),
          border: isSelected && isDark
              ? Border.all(
                  color:
                      HigColorTokens.cardPrimaryLight.withValues(alpha: 0.14),
                )
              : null,
          boxShadow: isSelected && !isDark
              ? <BoxShadow>[
                  BoxShadow(
                    color:
                        HigColorTokens.oledCanvasDark.withValues(alpha: 0.08),
                    blurRadius: 4.0,
                    offset: const Offset(0.0, 1.0),
                  ),
                ]
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 8.0),
          child: Center(
            child: item.leadingIcon == null
                ? BalancedCjkLabel(
                    item.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w600,
                      height: 1.25,
                      color: fg,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(item.leadingIcon, size: 15.0, color: fg),
                      const SizedBox(width: 5.0),
                      Flexible(
                        child: BalancedCjkLabel(
                          item.label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.0,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w600,
                            height: 1.25,
                            color: fg,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

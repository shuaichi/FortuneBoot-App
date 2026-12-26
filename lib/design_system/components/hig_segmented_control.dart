import 'package:flutter/widgets.dart';
import 'package:fortuneboot/design_system/components/hig_touch_targets.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/tokens/registered_hex_whitelist.dart';
import 'package:fortuneboot/design_system/typography/balanced_cjk_label.dart';
import 'package:fortuneboot/design_system/typography/hig_typography_scale.dart';

/// 分段控件单项定义。
@immutable
class HigSegmentItem<T> {
  const HigSegmentItem({
    required this.value,
    required this.label,
    this.leadingIcon,
    this.enabled = true,
    this.semanticsLabel,
    this.itemKey,
  });

  final T value;
  final String label;
  final IconData? leadingIcon;
  final bool enabled;
  final String? semanticsLabel;
  final Key? itemKey;
}

/// 仿 iOS / macOS `UISegmentedControl` 高密度分段切换器（对齐《卷 A-02 §2.3》与 `UI-P3` 单行高密度规范）：
/// - 常态字号（`scaleFactor < 1.75`）下：4 项（如平板右栏记账模式）与 5 项（如手机端字典管理 Tab）严格保持单行水平排布（高度 `<= 52pt`）；
///   宽度充裕时水平等分排布，超窄容器下自动切换为单行横向可滚动滑轨，彻底杜绝 `1.0x` 下竖叠成 4~5 层“汉堡高塔”；
/// - `>= 1.75x ~ 3.0x` 大字号无障碍缩放（或显式开启 `forceVerticalAtExpanded135x` 且 `>= 1.35x`）下自动切换为纵向等宽堆叠，保障 0 溢出。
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
        : scaleFactor >= 1.75;

    final Color trackBg = isDark
        ? HigColorTokens.cardPrimaryDark
        : HigColorTokens.cardDividerLight;
    final Color trackBorder = isDark
        ? HigColorTokens.cardPrimaryLight.withValues(alpha: 0.12)
        : HigColorTokens.inputSlateLight.withValues(alpha: 0.70);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double availW = constraints.maxWidth.isFinite
            ? constraints.maxWidth - 8.0 - (items.length - 1) * 4.0
            : 9999.0;
        final double perSlotW = availW / items.length;
        // 仅在大字号（>=1.75x）时纵向堆叠；常态字号若单槽 >= 46pt 直接等分单行，若 < 46pt 采用单行横向滚动滑轨
        final bool useVerticalLayout = stackForScale;
        final bool useHorizontalScrollRail =
            !useVerticalLayout && perSlotW < 46.0;
        final bool compactPadding = perSlotW < 72.0;

        Widget content;
        if (useVerticalLayout) {
          content = Column(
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
                  compactPadding: false,
                ),
              ],
            ],
          );
        } else if (useHorizontalScrollRail) {
          content = SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (int i = 0; i < items.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 4.0),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 56.0),
                    child: _buildSegmentThumb(
                      item: items[i],
                      isSelected: items[i].value == selectedValue,
                      isDark: isDark,
                      surfaces: surfaces,
                      compactPadding: true,
                    ),
                  ),
                ],
              ],
            ),
          );
        } else {
          content = Row(
            children: <Widget>[
              for (int i = 0; i < items.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 4.0),
                Expanded(
                  child: _buildSegmentThumb(
                    item: items[i],
                    isSelected: items[i].value == selectedValue,
                    isDark: isDark,
                    surfaces: surfaces,
                    compactPadding: compactPadding,
                  ),
                ),
              ],
            ],
          );
        }

        return DecoratedBox(
          decoration: BoxDecoration(
            color: trackBg,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: trackBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.all(4.0),
            child: content,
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
    required bool compactPadding,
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
          padding: EdgeInsets.symmetric(
            horizontal: compactPadding ? 3.0 : 6.0,
            vertical: 8.0,
          ),
          child: Center(
            child: item.leadingIcon == null
                ? BalancedCjkLabel(
                    item.label,
                    textAlign: TextAlign.center,
                    maxLines: compactPadding ? 1 : null,
                    style: TextStyle(
                      fontSize: compactPadding ? 11.5 : 12.0,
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
                      const SizedBox(width: 4.0),
                      Flexible(
                        child: BalancedCjkLabel(
                          item.label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: compactPadding ? 11.5 : 12.0,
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

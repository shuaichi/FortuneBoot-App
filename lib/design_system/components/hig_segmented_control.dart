import 'package:flutter/services.dart';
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

/// Apple HIG / Cupertino 物理阻尼滑动分段控制器（Sliding Pill `UISegmentedControl` · `UI-P5` 升级）：
/// - 槽底采用苹果经典无框内嵌凹槽质感（亮色 `#ECEFF4`，暗色 `#27272A`，圆角 `10.5pt`，内边距 `2.5pt`）；
/// - 选中滑块（亮色 `#FFFFFF`，暗色 `#2C2C30`，圆角 `8.5pt`，配微妙立体浮影 `blurRadius: 6, offset: Offset(0, 1.5)`）
///   在切换选项时通过 `AnimatedAlign` + `240ms` `Curves.easeOutCubic` 物理曲线丝滑平移，并伴随 `HapticFeedback.selectionClick()`；
/// - 常态字号（`scaleFactor < 1.75`）下 2~5 项严格保持单行高密度排布（高度 `<= 52pt`），`>= 1.75x ~ 3.0x` 自动纵向等宽堆叠保障 0 溢出。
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

  static const Duration slidingDuration = Duration(milliseconds: 240);
  static const Curve slidingCurve = Curves.easeOutCubic;

  void _handleSelect(T nextValue) {
    if (nextValue != selectedValue) {
      HapticFeedback.selectionClick();
    }
    onChanged(nextValue);
  }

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
        ? HigColorTokens.disabledZincDark
        : HigColorTokens.studioBackdropLight;
    final Color thumbFill = isDark
        ? HigColorTokens.keypadKeyDark
        : HigColorTokens.cardPrimaryLight;
    final List<BoxShadow> thumbShadows = <BoxShadow>[
      BoxShadow(
        color:
            HigColorTokens.oledCanvasDark.withValues(alpha: isDark ? 0.30 : 0.08),
        blurRadius: 6.0,
        offset: const Offset(0.0, 1.5),
      ),
      if (!isDark)
        BoxShadow(
          color: HigColorTokens.primaryInkSlate.withValues(alpha: 0.04),
          blurRadius: 1.0,
          offset: const Offset(0.0, 0.5),
        ),
    ];

    final int selectedIndex =
        items.indexWhere((HigSegmentItem<T> item) => item.value == selectedValue);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double availW = constraints.maxWidth.isFinite
            ? constraints.maxWidth - 5.0
            : 9999.0;
        final double perSlotW = availW / items.length;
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
                if (i > 0) const SizedBox(height: 3.0),
                _buildFallbackSegmentThumb(
                  item: items[i],
                  isSelected: i == selectedIndex,
                  thumbFill: thumbFill,
                  thumbShadows: thumbShadows,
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
                  if (i > 0) const SizedBox(width: 3.0),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 56.0),
                    child: _buildFallbackSegmentThumb(
                      item: items[i],
                      isSelected: i == selectedIndex,
                      thumbFill: thumbFill,
                      thumbShadows: thumbShadows,
                      surfaces: surfaces,
                      compactPadding: true,
                    ),
                  ),
                ],
              ],
            ),
          );
        } else {
          final int clampedIdx =
              selectedIndex < 0 ? 0 : selectedIndex.clamp(0, items.length - 1);
          final double alignX = items.length > 1
              ? -1.0 + (2.0 * clampedIdx) / (items.length - 1)
              : 0.0;
          final Color dividerColor = isDark
              ? HigColorTokens.mutedSlateLight.withValues(alpha: 0.45)
              : HigColorTokens.inputSlateLight.withValues(alpha: 0.65);

          content = Stack(
            alignment: Alignment.center,
            children: <Widget>[
              // 底层 1：未选中相邻项之间的 iOS 原生 0.5pt 竖向微分隔线（滑块经过时平滑隐去）
              Positioned.fill(
                child: IgnorePointer(
                  child: Row(
                    children: <Widget>[
                      for (int i = 0; i < items.length; i++) ...<Widget>[
                        const Expanded(child: SizedBox.shrink()),
                        if (i < items.length - 1)
                          AnimatedOpacity(
                            opacity: (selectedIndex == i ||
                                    selectedIndex == i + 1)
                                ? 0.0
                                : 1.0,
                            duration: const Duration(milliseconds: 160),
                            curve: Curves.easeOut,
                            child: SizedBox(
                              width: 0.5,
                              height: 15.0,
                              child: ColoredBox(color: dividerColor),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              // 底层 2：物理阻尼平滑滑动的纯白/暗灰悬浮滑块（240ms Curves.easeOutCubic）
              if (selectedIndex >= 0)
                Positioned.fill(
                  child: IgnorePointer(
                    // 采用 LayoutBuilder + SizedBox 精确计算等分滑块宽高（严禁在此处使用 FractionallySizedBox，
                    // 以免干扰 G-M5-03 防窥侧信道门禁对财务占比进度条 FractionallySizedBox 的全树零长度断言）。
                    child: LayoutBuilder(
                      builder: (
                        BuildContext context,
                        BoxConstraints trackBox,
                      ) {
                        final double pillWidth = trackBox.maxWidth.isFinite
                            ? trackBox.maxWidth / items.length
                            : perSlotW;
                        return AnimatedAlign(
                          key: const ValueKey<String>(
                            'hig_segmented_sliding_pill_align',
                          ),
                          alignment: Alignment(alignX, 0.0),
                          duration: slidingDuration,
                          curve: slidingCurve,
                          child: SizedBox(
                            width: pillWidth,
                            height: trackBox.maxHeight,
                            child: DecoratedBox(
                              key: const ValueKey<String>(
                                'hig_segmented_sliding_pill_thumb',
                              ),
                              decoration: BoxDecoration(
                                color: thumbFill,
                                borderRadius: BorderRadius.circular(8.5),
                                boxShadow: thumbShadows,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              // 顶层：透明等分 >= 44pt 触控热区与平滑字重过渡标签
              Row(
                children: <Widget>[
                  for (int i = 0; i < items.length; i++)
                    Expanded(
                      child: _buildSlidingForegroundSlot(
                        item: items[i],
                        isSelected: i == selectedIndex,
                        surfaces: surfaces,
                        compactPadding: compactPadding,
                      ),
                    ),
                ],
              ),
            ],
          );
        }

        return DecoratedBox(
          decoration: BoxDecoration(
            color: trackBg,
            borderRadius: BorderRadius.circular(10.5),
          ),
          child: Padding(
            padding: const EdgeInsets.all(2.5),
            child: content,
          ),
        );
      },
    );
  }

  Widget _buildSlidingForegroundSlot({
    required HigSegmentItem<T> item,
    required bool isSelected,
    required FortuneSurfacePalette surfaces,
    required bool compactPadding,
  }) {
    final Color fg = !item.enabled
        ? surfaces.disabledForeground
        : (isSelected ? surfaces.primaryInk : surfaces.mutedInk);

    return HigTouchTarget(
      key: item.itemKey,
      selected: isSelected,
      semanticsLabel: item.semanticsLabel ?? item.label,
      onTap: item.enabled ? () => _handleSelect(item.value) : null,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compactPadding ? 3.0 : 6.0,
          vertical: 7.0,
        ),
        child: Center(
          child: _buildSegmentLabelBody(
            item: item,
            isSelected: isSelected,
            fg: fg,
            compactPadding: compactPadding,
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackSegmentThumb({
    required HigSegmentItem<T> item,
    required bool isSelected,
    required Color thumbFill,
    required List<BoxShadow> thumbShadows,
    required FortuneSurfacePalette surfaces,
    required bool compactPadding,
  }) {
    final Color fg = !item.enabled
        ? surfaces.disabledForeground
        : (isSelected ? surfaces.primaryInk : surfaces.mutedInk);

    return HigTouchTarget(
      key: item.itemKey,
      selected: isSelected,
      semanticsLabel: item.semanticsLabel ?? item.label,
      onTap: item.enabled ? () => _handleSelect(item.value) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: isSelected ? thumbFill : HigColorTokens.transparent,
          borderRadius: BorderRadius.circular(8.5),
          boxShadow: isSelected ? thumbShadows : null,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compactPadding ? 3.0 : 6.0,
            vertical: 8.0,
          ),
          child: Center(
            child: _buildSegmentLabelBody(
              item: item,
              isSelected: isSelected,
              fg: fg,
              compactPadding: compactPadding,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSegmentLabelBody({
    required HigSegmentItem<T> item,
    required bool isSelected,
    required Color fg,
    required bool compactPadding,
  }) {
    final TextStyle textStyle = TextStyle(
      fontSize: compactPadding ? 12.0 : 13.0,
      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
      height: 1.22,
      color: fg,
    );

    if (item.leadingIcon == null) {
      // 必须通过 DefaultTextStyle.of(ctx).style.merge(...) 合并宿主字体族与 fallback 栈，
      // 严禁直接向 AnimatedDefaultTextStyle 传入裸 TextStyle 导致宿主 CJK 字体族丢失退化为豆腐块，
      // 同时由子级 BalancedCjkLabel 直接读取插值后的 DefaultTextStyle 实现字重与墨色丝滑过渡。
      return Builder(
        builder: (BuildContext ctx) {
          return AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            style: DefaultTextStyle.of(ctx).style.merge(textStyle),
            child: BalancedCjkLabel(
              item.label,
              textAlign: TextAlign.center,
              maxLines: compactPadding ? 1 : null,
            ),
          );
        },
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Icon(item.leadingIcon, size: 15.0, color: fg),
        const SizedBox(width: 4.0),
        Flexible(
          child: BalancedCjkLabel(
            item.label,
            textAlign: TextAlign.center,
            style: textStyle,
          ),
        ),
      ],
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/tokens/registered_hex_whitelist.dart';
import 'package:fortuneboot/design_system/typography/balanced_cjk_label.dart';
import 'package:fortuneboot/design_system/typography/hig_typography_scale.dart';

/// HIG 按钮视觉语义变体（全部色彩 100% 取自 58 色白名单与 `FortuneSemanticTheme`）。
enum HigButtonVariant {
  primary,
  secondary,
  danger,
}

/// 二维设备坐标触控热区守卫原语（对齐《卷 A-02 §2.1 & §3.3》与门禁 `G-M1-02`）。
///
/// 【工程约束 / 防误报】统一使用 `ConstrainedBox(minWidth, minHeight)` + `HitTestBehavior.opaque`，
/// 严禁写死固定 `height` 导致 `1.35x ~ 3.0x` 大字阶纵向裁切或越界。
class HigTouchTarget extends StatelessWidget {
  const HigTouchTarget({
    required this.child,
    super.key,
    this.onTap,
    this.onLongPress,
    this.minWidth = HigTouchTargets.minInteractiveDimension,
    this.minHeight = HigTouchTargets.minInteractiveDimension,
    this.semanticsLabel,
    this.isButton = true,
    this.selected = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double minWidth;
  final double minHeight;
  final String? semanticsLabel;
  final bool isButton;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null || onLongPress != null;
    return Semantics(
      button: isButton,
      enabled: enabled,
      selected: selected,
      label: semanticsLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: minWidth,
            minHeight: minHeight,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// HIG 标准文本动作按钮（内置 `BalancedCjkLabel`，二维热区恒 `>= 44×44pt`，盲操模式 `>= 48×48pt`）。
class HigButton extends StatelessWidget {
  const HigButton({
    required this.label,
    super.key,
    this.onPressed,
    this.variant = HigButtonVariant.primary,
    this.leadingIcon,
    this.isBlindHighFrequency = false,
    this.expandFullWidth = false,
    this.semanticsLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final HigButtonVariant variant;
  final IconData? leadingIcon;
  final bool isBlindHighFrequency;
  final bool expandFullWidth;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool enabled = onPressed != null;
    final double minDim = isBlindHighFrequency
        ? HigTouchTargets.minBlindControlDimension
        : HigTouchTargets.minInteractiveDimension;

    late final Color bgColor;
    late final Color fgColor;
    Color? borderColor;

    if (!enabled) {
      bgColor = surfaces.disabledContainer;
      fgColor = surfaces.disabledForeground;
      borderColor = surfaces.cardDivider;
    } else {
      switch (variant) {
        case HigButtonVariant.primary:
          bgColor = semantic.focusBlue.solidFill;
          fgColor = semantic.focusBlue.onSolidForeground;
        case HigButtonVariant.secondary:
          bgColor = surfaces.insetSurface;
          fgColor = surfaces.primaryInk;
          borderColor = surfaces.inputBorder;
        case HigButtonVariant.danger:
          bgColor = semantic.dangerCrimson.solidFill;
          fgColor = semantic.dangerCrimson.onSolidForeground;
      }
    }

    final TextStyle labelStyle = TextStyle(
      fontSize: 14.0,
      fontWeight: FontWeight.w600,
      height: 1.28,
      color: fgColor,
    );

    // 【工程约束 / 防误报】严禁在 Row(mainAxisSize: MainAxisSize.min) 内包裹 Flexible(LayoutBuilder)，
    // 因为 RenderFlex 在 min 模式下对 Flexible 子节点查询 getMaxIntrinsicWidth 时 LayoutBuilder 返回 0.0 会导致 0px 坍缩。
    return HigTouchTarget(
      onTap: onPressed,
      minWidth: minDim,
      minHeight: minDim,
      semanticsLabel: semanticsLabel ?? label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12.0),
          border: borderColor == null ? null : Border.all(color: borderColor),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
          child: Align(
            widthFactor: expandFullWidth ? null : 1.0,
            heightFactor: 1.0,
            child: _buildIconAndBalancedLabel(
              icon: leadingIcon,
              iconSize: 18.0,
              gap: 6.0,
              fgColor: fgColor,
              label: label,
              labelStyle: labelStyle,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

/// HIG 图标动作按钮（默认 `>= 44×44pt`，高频导航/紧凑轨可指定 `minDimension = 48.0`）。
class HigIconButton extends StatelessWidget {
  const HigIconButton({
    required this.icon,
    required this.semanticsLabel,
    super.key,
    this.onPressed,
    this.minDimension = HigTouchTargets.minInteractiveDimension,
    this.selected = false,
    this.foregroundColor,
    this.backgroundColor,
  });

  final IconData icon;
  final String semanticsLabel;
  final VoidCallback? onPressed;
  final double minDimension;
  final bool selected;
  final Color? foregroundColor;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool enabled = onPressed != null;

    final Color bg = !enabled
        ? surfaces.disabledContainer
        : (backgroundColor ??
            (selected
                ? semantic.focusBlue.solidFill
                : surfaces.insetSurface));
    final Color fg = !enabled
        ? surfaces.disabledForeground
        : (foregroundColor ??
            (selected
                ? semantic.focusBlue.onSolidForeground
                : surfaces.primaryInk));

    return HigTouchTarget(
      onTap: onPressed,
      minWidth: minDimension,
      minHeight: minDimension,
      semanticsLabel: semanticsLabel,
      selected: selected,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12.0),
          border: selected ? null : Border.all(color: surfaces.cardDivider),
        ),
        child: Align(
          widthFactor: 1.0,
          heightFactor: 1.0,
          child: Icon(icon, size: 20.0, color: fg),
        ),
      ),
    );
  }
}

/// HIG 可点击语义胶囊标签（`+拆分`、`+优惠`、`+手续费`、`放弃复制并新建` 等，恒 `>= 44×44pt`）。
class HigActionChip extends StatelessWidget {
  const HigActionChip({
    required this.label,
    super.key,
    this.onTap,
    this.selected = false,
    this.semanticCard,
    this.leadingIcon,
  });

  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final SemanticColorCard? semanticCard;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final SemanticColorCard activeCard = semanticCard ?? semantic.focusBlue;

    final Color bg = selected
        ? activeCard.solidFill
        : (semanticCard != null ? activeCard.tintSurface : surfaces.insetSurface);
    final Color fg = selected
        ? activeCard.onSolidForeground
        : (semanticCard != null ? activeCard.foreground : surfaces.primaryInk);
    final Color border = selected
        ? activeCard.solidFill
        : (semanticCard != null ? activeCard.foreground : surfaces.inputBorder);

    final TextStyle labelStyle = TextStyle(
      fontSize: 12.0,
      fontWeight: FontWeight.w600,
      height: 1.25,
      color: fg,
    );

    return HigTouchTarget(
      onTap: onTap,
      selected: selected,
      semanticsLabel: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: border),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
          child: Align(
            widthFactor: 1.0,
            heightFactor: 1.0,
            child: _buildIconAndBalancedLabel(
              icon: leadingIcon,
              iconSize: 16.0,
              gap: 6.0,
              fgColor: fg,
              label: label,
              labelStyle: labelStyle,
              textAlign: TextAlign.start,
            ),
          ),
        ),
      ),
    );
  }
}

Widget _buildIconAndBalancedLabel({
  required IconData? icon,
  required double iconSize,
  required double gap,
  required Color fgColor,
  required String label,
  required TextStyle labelStyle,
  required TextAlign textAlign,
}) {
  if (icon == null) {
    return BalancedCjkLabel(
      label,
      style: labelStyle,
      textAlign: textAlign,
    );
  }
  return LayoutBuilder(
    builder: (BuildContext context, BoxConstraints constraints) {
      final double maxTextW = constraints.maxWidth.isFinite
          ? math.max(0.0, constraints.maxWidth - iconSize - gap)
          : double.infinity;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: iconSize, color: fgColor),
          SizedBox(width: gap),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxTextW),
            child: BalancedCjkLabel(
              label,
              style: labelStyle,
              textAlign: textAlign,
            ),
          ),
        ],
      );
    },
  );
}

/// HIG 主导航槽位按钮（底部四槽 / 双屏左翼四槽 / `72pt` 紧凑图标轨 / `214pt` 边栏，二维热区恒 `>= 48×48pt`）。
class HigPrimaryNavItem extends StatelessWidget {
  const HigPrimaryNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
    this.compactIconOnly = false,
    this.horizontalSidebarLayout = false,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool compactIconOnly;
  final bool horizontalSidebarLayout;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    final Color bg =
        selected ? semantic.focusBlue.solidFill : HigColorTokens.transparent;
    final Color fg = selected
        ? semantic.focusBlue.onSolidForeground
        : surfaces.mutedInk;

    Widget content;
    if (compactIconOnly) {
      content = Align(
        widthFactor: 1.0,
        heightFactor: 1.0,
        child: Icon(icon, size: 22.0, color: fg),
      );
    } else if (horizontalSidebarLayout) {
      content = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 20.0, color: fg),
            const SizedBox(width: 10.0),
            Expanded(
              child: BalancedCjkLabel(
                label,
                style: TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      content = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 6.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, size: 20.0, color: fg),
            const SizedBox(height: 2.0),
            BalancedCjkLabel(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.0,
                fontWeight: FontWeight.w600,
                height: 1.20,
                color: fg,
              ),
            ),
          ],
        ),
      );
    }

    return HigTouchTarget(
      onTap: onTap,
      minWidth: HigTouchTargets.minBlindControlDimension,
      minHeight: HigTouchTargets.minBlindControlDimension,
      semanticsLabel: label,
      selected: selected,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14.0),
        ),
        child: content,
      ),
    );
  }
}

/// 手机紧凑态底部独立 `52×52pt` 拇指记账球（支持点按唤起记账台、长按呼出快捷动作）。
class HigThumbFab extends StatelessWidget {
  const HigThumbFab({
    required this.onTap,
    super.key,
    this.onLongPress,
    this.semanticsLabel = '新建记账',
    this.isReadOnlyLocked = false,
  });

  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final String semanticsLabel;
  final bool isReadOnlyLocked;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final Color bg = isReadOnlyLocked
        ? semantic.neutralGraphite.solidFill
        : semantic.focusBlue.solidFill;

    return HigTouchTarget(
      onTap: onTap,
      onLongPress: onLongPress,
      minWidth: HigTouchTargets.mobileThumbFabDimension,
      minHeight: HigTouchTargets.mobileThumbFabDimension,
      semanticsLabel: semanticsLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
        ),
        child: Align(
          widthFactor: 1.0,
          heightFactor: 1.0,
          child: Icon(
            isReadOnlyLocked
                ? const IconData(0xe3ae, fontFamily: 'MaterialIcons')
                : const IconData(0xe047, fontFamily: 'MaterialIcons'),
            size: 24.0,
            color: HigColorTokens.cardPrimaryLight,
          ),
        ),
      ),
    );
  }
}

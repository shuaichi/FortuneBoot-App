import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/tokens/registered_hex_whitelist.dart';
import 'package:fortuneboot/design_system/typography/balanced_cjk_label.dart';
import 'package:fortuneboot/design_system/typography/hig_typography_scale.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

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
    this.onSecondaryTap,
    this.minWidth = HigTouchTargets.minInteractiveDimension,
    this.minHeight = HigTouchTargets.minInteractiveDimension,
    this.semanticsLabel,
    this.isButton = true,
    this.selected = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onSecondaryTap;
  final double minWidth;
  final double minHeight;
  final String? semanticsLabel;
  final bool isButton;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final bool enabled =
        onTap != null || onLongPress != null || onSecondaryTap != null;
    return Semantics(
      button: isButton,
      enabled: enabled,
      selected: selected,
      label: semanticsLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        onSecondaryTap: onSecondaryTap,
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

/// HIG 图标动作按钮（默认 `>= 44×44pt`，高频导航/紧凑轨可指定 `minDimension = 48.0`，顶栏圆钮可指定 `circular = true`）。
class HigIconButton extends StatelessWidget {
  const HigIconButton({
    required this.icon,
    required this.semanticsLabel,
    super.key,
    this.onPressed,
    this.minDimension = HigTouchTargets.minInteractiveDimension,
    this.selected = false,
    this.circular = false,
    this.foregroundColor,
    this.backgroundColor,
    this.borderColor,
  });

  final IconData icon;
  final String semanticsLabel;
  final VoidCallback? onPressed;
  final double minDimension;
  final bool selected;
  final bool circular;
  final Color? foregroundColor;
  final Color? backgroundColor;
  final Color? borderColor;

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
    final Color resolvedBorder = borderColor ?? surfaces.cardDivider;

    return HigTouchTarget(
      onTap: onPressed,
      minWidth: minDimension,
      minHeight: minDimension,
      semanticsLabel: semanticsLabel,
      selected: selected,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          shape: circular ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circular ? null : BorderRadius.circular(12.0),
          border: selected ? null : Border.all(color: resolvedBorder),
        ),
        child: Align(
          widthFactor: 1.0,
          heightFactor: 1.0,
          child: Icon(icon, size: 19.0, color: fg),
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

/// HIG 主导航槽位按钮（底部悬浮毛玻璃胶囊四槽 / 双屏左翼胶囊四槽 / `72pt` 紧凑图标轨 / `214pt` iPadOS 侧边栏，二维热区恒 `>= 48×48pt`）。
class HigPrimaryNavItem extends StatelessWidget {
  const HigPrimaryNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
    this.compactIconOnly = false,
    this.showCompactLabelAtStandardScale = false,
    this.horizontalSidebarLayout = false,
    this.capsulePillShape = false,
    this.showPendingAmberDot = false,
    this.amberDotKey,
    this.badgeText,
    this.badgeKey,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool compactIconOnly;
  final bool showCompactLabelAtStandardScale;
  final bool horizontalSidebarLayout;
  final bool capsulePillShape;
  final bool showPendingAmberDot;
  final Key? amberDotKey;
  final String? badgeText;
  final Key? badgeKey;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    final Color bg =
        selected ? semantic.focusBlue.solidFill : HigColorTokens.transparent;
    final Color fg = selected
        ? semantic.focusBlue.onSolidForeground
        : surfaces.mutedInk;

    Widget content;
    if (compactIconOnly) {
      // 【工程约束 / 防误报】72pt 窄导轨单钮内宽为 48pt：常态字阶下展示图标 + 2 字短标签对齐卷 A L5511；
      // 在 >= 1.35x~3.0x 无障碍大字阶下自动隐藏窄标签仅保留图标与 Semantics 标签，避免 48pt < 30pt*1.8 触发单字竖排。
      final bool renderShortLabel =
          showCompactLabelAtStandardScale && !expandedScale;
      content = Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(icon, size: renderShortLabel ? 18.0 : 22.0, color: fg),
                if (renderShortLabel) ...<Widget>[
                  const SizedBox(height: 2.0),
                  BalancedCjkLabel(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.0,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                      color: fg,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (showPendingAmberDot)
            Positioned(
              top: 6.0,
              right: 8.0,
              child: _buildAmberDot(semantic, amberDotKey),
            ),
        ],
      );
    } else if (horizontalSidebarLayout) {
      final bool hasBadge = badgeText != null && badgeText!.trim().isNotEmpty;
      final Widget? badgeWidget = hasBadge
          ? DecoratedBox(
              key: badgeKey,
              decoration: BoxDecoration(
                color: selected
                    ? semantic.focusBlue.onSolidForeground
                    : surfaces.cardPrimary,
                borderRadius: BorderRadius.circular(999.0),
                border: selected
                    ? null
                    : Border.all(color: semantic.pendingAmber.foreground),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7.0, vertical: 2.0),
                child: Text(
                  badgeText!,
                  style: TextStyle(
                    fontSize: 10.0,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    color: selected
                        ? semantic.focusBlue.solidFill
                        : semantic.pendingAmber.foreground,
                    fontFeatures: HigTextStyles.tabularFigureFeatures,
                  ),
                ),
              ),
            )
          : null;

      content = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 9.0),
        child: expandedScale && badgeWidget != null
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(icon, size: 18.0, color: fg),
                      const SizedBox(width: 8.0),
                      Expanded(
                        child: BalancedCjkLabel(
                          label,
                          style: TextStyle(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                            color: fg,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4.0),
                  badgeWidget,
                ],
              )
            : Row(
                children: <Widget>[
                  Icon(icon, size: 18.0, color: fg),
                  const SizedBox(width: 8.0),
                  Expanded(
                    child: BalancedCjkLabel(
                      label,
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                        color: fg,
                      ),
                    ),
                  ),
                  if (badgeWidget != null) ...<Widget>[
                    const SizedBox(width: 6.0),
                    badgeWidget,
                  ],
                ],
              ),
      );
    } else {
      content = Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Center(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: expandedScale ? 0.0 : 2.0,
                vertical: 6.0,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(icon, size: 18.5, color: fg),
                  const SizedBox(height: 2.0),
                  BalancedCjkLabel(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.0,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w600,
                      height: 1.18,
                      color: fg,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (showPendingAmberDot)
            Positioned(
              top: 6.0,
              right: 10.0,
              child: _buildAmberDot(semantic, amberDotKey),
            ),
        ],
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
          borderRadius: BorderRadius.circular(
            capsulePillShape ? 999.0 : 12.0,
          ),
          boxShadow: selected && capsulePillShape
              ? <BoxShadow>[
                  BoxShadow(
                    color:
                        HigColorTokens.oledCanvasDark.withValues(alpha: 0.14),
                    blurRadius: 6.0,
                    offset: const Offset(0.0, 2.0),
                  ),
                ]
              : null,
        ),
        child: content,
      ),
    );
  }

  Widget _buildAmberDot(FortuneSemanticTheme semantic, Key? dotKey) {
    return SizedBox(
      key: dotKey,
      width: 6.0,
      height: 6.0,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: semantic.pendingAmber.foreground,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

/// 手机紧凑态底部独立 `52×52pt` 极速记账圆球（Action Orb，复刻卷 A `renderFloatingDock` L5643-5656）。
///
/// - 管理员/协作者态：`52×52pt` 正圆实心 `#0059D6` 悬浮主按钮（中心粗线条 `+`、柔和投影与细内高光环），
///   单击直接唤起极速记账台，**长按 `420ms` 或鼠标右键**唤起五维快捷记账气泡菜单；
/// - 访客只读态（`isReadOnlyLocked == true`）：替换为 `52pt` 高的毛玻璃锁形胶囊 `只读`（点击轻提示只读说明）。
class HigThumbFab extends StatefulWidget {
  const HigThumbFab({
    required this.onTap,
    super.key,
    this.onLongPress,
    this.onSecondaryTap,
    this.semanticsLabel = '极速记账',
    this.isReadOnlyLocked = false,
    this.longPressDuration = const Duration(milliseconds: 420),
  });

  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onSecondaryTap;
  final String semanticsLabel;
  final bool isReadOnlyLocked;
  final Duration longPressDuration;

  @override
  State<HigThumbFab> createState() => _HigThumbFabState();
}

class _HigThumbFabState extends State<HigThumbFab> {
  Timer? _holdTimer;
  bool _holdTriggered = false;

  @override
  void dispose() {
    _cancelHoldTimer();
    super.dispose();
  }

  void _cancelHoldTimer() {
    _holdTimer?.cancel();
    _holdTimer = null;
  }

  void _onPointerDown(PointerDownEvent event) {
    _cancelHoldTimer();
    _holdTriggered = false;
    // 鼠标右键按下（buttons == 2）直接交由 onSecondaryTap 处理
    if (event.buttons == 2) {
      return;
    }
    final VoidCallback? longAction = widget.onLongPress;
    if (longAction == null || widget.isReadOnlyLocked) {
      return;
    }
    _holdTimer = Timer(widget.longPressDuration, () {
      if (!mounted) {
        return;
      }
      _holdTriggered = true;
      longAction();
    });
  }

  void _onPointerUpOrCancel() {
    _cancelHoldTimer();
  }

  void _handleTap() {
    final bool alreadyTriggered = _holdTriggered;
    _holdTriggered = false;
    _cancelHoldTimer();
    if (!alreadyTriggered) {
      widget.onTap();
    }
  }

  void _handleStandardLongPress() {
    if (_holdTriggered) {
      return;
    }
    _cancelHoldTimer();
    _holdTriggered = true;
    widget.onLongPress?.call();
  }

  void _handleSecondaryTap() {
    _cancelHoldTimer();
    _holdTriggered = false;
    (widget.onSecondaryTap ?? widget.onLongPress ?? widget.onTap).call();
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool isDark = semantic.brightness == Brightness.dark;

    if (widget.isReadOnlyLocked) {
      final Color glassFill = isDark
          ? surfaces.cardPrimary.withValues(alpha: 0.93)
          : surfaces.sheetNeutral.withValues(alpha: 0.93);
      final Color glassBorder = isDark
          ? HigColorTokens.cardPrimaryLight.withValues(alpha: 0.15)
          : HigColorTokens.mutedSlateLight.withValues(alpha: 0.26);
      final Color readonlyFg = isDark
          ? HigColorTokens.inputSlateLight
          : HigColorTokens.mutedSlateLight;

      return HigTouchTarget(
        onTap: widget.onTap,
        minWidth: HigTouchTargets.mobileThumbFabDimension,
        minHeight: HigTouchTargets.mobileThumbFabDimension,
        semanticsLabel: context.t('design_system.s_a4fe139c'),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999.0),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24.0, sigmaY: 24.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: glassFill,
                borderRadius: BorderRadius.circular(999.0),
                border: Border.all(color: glassBorder),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: HigColorTokens.oledCanvasDark
                        .withValues(alpha: isDark ? 0.56 : 0.14),
                    blurRadius: 18.0,
                    offset: const Offset(0.0, 6.0),
                  ),
                ],
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 16.0,
                      color: readonlyFg,
                    ),
                    const SizedBox(width: 4.0),
                    BalancedCjkLabel(
                      context.t('app.s_203d4193'),
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: readonlyFg,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Listener(
      onPointerDown: _onPointerDown,
      onPointerUp: (_) => _onPointerUpOrCancel(),
      onPointerCancel: (_) => _onPointerUpOrCancel(),
      child: HigTouchTarget(
        onTap: _handleTap,
        onLongPress:
            widget.onLongPress == null ? null : _handleStandardLongPress,
        onSecondaryTap: _handleSecondaryTap,
        minWidth: HigTouchTargets.mobileThumbFabDimension,
        minHeight: HigTouchTargets.mobileThumbFabDimension,
        semanticsLabel: (context.isEn && widget.semanticsLabel == '极速记账')
            ? 'Quick Record'
            : widget.semanticsLabel,
        child: SizedBox(
          width: HigTouchTargets.mobileThumbFabDimension,
          height: HigTouchTargets.mobileThumbFabDimension,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: semantic.focusBlue.solidFill,
              shape: BoxShape.circle,
              border: Border.all(
                color: semantic.focusBlue.onSolidForeground
                    .withValues(alpha: 0.25),
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: (surfaces.heroNavyGradientStops.length > 1
                          ? surfaces.heroNavyGradientStops[1]
                          : semantic.focusBlue.effectivePressedSolidFill)
                      .withValues(alpha: 0.35),
                  blurRadius: 16.0,
                  offset: const Offset(0.0, 6.0),
                ),
              ],
            ),
            child: Center(
              child: Icon(
                Icons.add_rounded,
                size: 26.0,
                color: semantic.focusBlue.onSolidForeground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

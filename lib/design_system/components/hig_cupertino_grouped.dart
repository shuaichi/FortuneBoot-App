import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:fortuneboot/design_system/components/hig_touch_targets.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/tokens/registered_hex_whitelist.dart';
import 'package:fortuneboot/design_system/typography/balanced_cjk_label.dart';
import 'package:fortuneboot/design_system/typography/hig_typography_scale.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// Apple HIG / Cupertino 分组卡片圆角与分割线缩进常量（`UI-P5` / `UI-P6A` 光学质感标准）。
abstract final class HigCupertinoMetrics {
  /// `ContinuousRectangleBorder` 超椭圆半径 `28pt`（光学等效 iOS 17/18 原生 `~16.5pt` 连续曲率平滑圆角）。
  static const double groupedSectionSquircleRadius = 28.0;

  /// 左侧 `28×28pt` 超椭圆彩底图标徽章尺寸。
  static const double iconBadgeDimension = 28.0;

  /// 左侧图标徽章连续超椭圆圆角半径。
  static const double iconBadgeSquircleRadius = 14.0;

  /// 带 `28×28pt` 前置图标徽章行的分割线标准左缩进（`16pt` 左边距 + `28pt` 徽章 + `12pt` 间距 = `56pt`）。
  static const double badgedRowHairlineIndent = 56.0;

  /// 无前置图标纯文本行的分割线标准左缩进（`16pt`）。
  static const double plainRowHairlineIndent = 16.0;

  /// 苹果原生 `0.5pt` 物理发丝分割线高度。
  static const double hairlineThickness = 0.5;
}

/// iOS 灵动岛（`59~62pt`）与底部 Home 指示条（`34pt`）真实安全区度量工具。
///
/// 【工程约束 / 防误报】外层 `Scaffold` 或局部包装器可能消费清零 `MediaQuery.padding.top`，
/// 统一取 `math.max(padding, viewPadding)` 确保物理灵动岛与底部横条在任何嵌套层级下零遮挡；
/// 当无安全区内边距（`top == 0` / `bottom == 0`）时保持 0 额外偏移，100% 兼容存量无头几何门禁。
final class HigSafeAreaMetrics {
  const HigSafeAreaMetrics({
    this.minSheetTopClearance = defaultSheetTopClearance,
  });

  /// 高屏底部模态抽屉距顶部灵动岛/状态栏的最小安全留白间距（`10.0pt`）。
  static const double defaultSheetTopClearance = 10.0;

  final double minSheetTopClearance;

  static double topInsetFrom(MediaQueryData mq) =>
      math.max(mq.padding.top, mq.viewPadding.top);

  static double bottomInsetFrom(MediaQueryData mq) =>
      math.max(mq.padding.bottom, mq.viewPadding.bottom);

  static double leftInsetFrom(MediaQueryData mq) =>
      math.max(mq.padding.left, mq.viewPadding.left);

  static double rightInsetFrom(MediaQueryData mq) =>
      math.max(mq.padding.right, mq.viewPadding.right);

  static double topInsetOf(BuildContext context) =>
      topInsetFrom(MediaQuery.of(context));

  static double bottomInsetOf(BuildContext context) =>
      bottomInsetFrom(MediaQuery.of(context));

  /// 限制高屏底部抽屉最大像素高度不超过 `viewportHeight - topSafeInset - minTopClearance`，
  /// 确保抽屉顶缘永远停留在 iPhone 灵动岛与状态栏下方。
  static double cappedSheetHeight({
    required double viewportHeight,
    required double topSafeInset,
    required double desiredRatio,
    double minTopClearance = 10.0,
    double minSheetHeight = 220.0,
  }) {
    final double rawHeight = viewportHeight * desiredRatio;
    if (topSafeInset <= 0.0) {
      return rawHeight;
    }
    final double maxAllowed =
        math.max(minSheetHeight, viewportHeight - topSafeInset - minTopClearance);
    return math.min(rawHeight, maxAllowed);
  }

  /// 计算适用于 `FractionallySizedBox(heightFactor: ...)` 的防撞灵动岛安全比例上限。
  static double cappedSheetHeightFactor({
    required MediaQueryData mq,
    required double desiredFactor,
    double minTopClearance = 10.0,
  }) {
    final double h = mq.size.height;
    final double topSafe = topInsetFrom(mq);
    if (h <= 0.0 || topSafe <= 0.0) {
      return desiredFactor;
    }
    final double maxFactor =
        ((h - topSafe - minTopClearance) / h).clamp(0.45, 0.96);
    return math.min(desiredFactor, maxFactor);
  }
}

/// 预设 6 组符合 58 色白名单与双主题 WCAG `>= 4.94:1` 对比度的超椭圆图标徽章配色语义槽。
enum HigBadgeTone {
  focusBlue,
  successTeal,
  orderIndigo,
  pendingAmber,
  transferPurple,
  neutralSlate,
  positiveInflow,
  negativeOutflow,
  dangerCrimson,
}

/// Apple Settings / iCost 风格 `28×28pt`（或自定义尺寸如账单行 `36×36pt`）连续超椭圆彩底图标徽章。
class HigSquircleIconBadge extends StatelessWidget {
  const HigSquircleIconBadge({
    required this.icon,
    super.key,
    this.tone = HigBadgeTone.focusBlue,
    this.customCard,
    this.dimension = HigCupertinoMetrics.iconBadgeDimension,
    this.iconSize = 16.5,
    this.squircleRadius,
  });

  final IconData icon;
  final HigBadgeTone tone;
  final SemanticColorCard? customCard;
  final double dimension;
  final double iconSize;
  final double? squircleRadius;

  SemanticColorCard _resolveCard(FortuneSemanticTheme semantic) {
    if (customCard != null) {
      return customCard!;
    }
    return switch (tone) {
      HigBadgeTone.focusBlue => semantic.focusBlue,
      HigBadgeTone.successTeal => semantic.systemSuccessTeal,
      HigBadgeTone.orderIndigo => semantic.orderIndigo,
      HigBadgeTone.pendingAmber => semantic.pendingAmber,
      HigBadgeTone.transferPurple => semantic.transferPurple,
      HigBadgeTone.neutralSlate => semantic.neutralGraphite,
      HigBadgeTone.positiveInflow => semantic.positiveInflow,
      HigBadgeTone.negativeOutflow => semantic.negativeOutflow,
      HigBadgeTone.dangerCrimson => semantic.dangerCrimson,
    };
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final SemanticColorCard card = _resolveCard(semantic);
    final double effectiveRadius = squircleRadius ?? (dimension * 0.5);

    return SizedBox(
      width: dimension,
      height: dimension,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: card.tintSurface,
          shape: ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(effectiveRadius),
          ),
        ),
        child: Center(
          child: Icon(
            icon,
            size: iconSize,
            color: card.foreground,
          ),
        ),
      ),
    );
  }
}

/// Apple Inset Grouped 无框超椭圆纯白分组卡片岛（`Surface Contrast over Wireframes`）。
///
/// - 亮色模式：纯白 `#FFFFFF` 悬浮于 `#F2F2F7` 分组浅灰画布上，**零实线外框**，配 `#0F172A` `4%` 弥散鹅卵石环境浮影；
/// - 暗色模式：`#1C1C1E` 卡片主表面，配 `#1E232B` `0.5pt` 微内高光细边；
/// - 内置连续超椭圆裁切，确保首尾行点按高亮与超椭圆曲率严丝合缝。
class HigGroupedSectionCard extends StatelessWidget {
  const HigGroupedSectionCard({
    required this.child,
    super.key,
    this.squircleRadius = HigCupertinoMetrics.groupedSectionSquircleRadius,
    this.backgroundColor,
  });

  final Widget child;
  final double squircleRadius;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool isDark = semantic.brightness == Brightness.dark;

    final ShapeBorder squircleShape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(squircleRadius),
      side: isDark
          ? const BorderSide(
              color: HigColorTokens.borderSubtleDark,
              width: HigCupertinoMetrics.hairlineThickness,
            )
          : BorderSide.none,
    );

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: backgroundColor ?? surfaces.cardPrimary,
        shape: squircleShape,
        shadows: isDark
            ? null
            : <BoxShadow>[
                BoxShadow(
                  color:
                      HigColorTokens.primaryInkSlate.withValues(alpha: 0.04),
                  blurRadius: 12.0,
                  offset: const Offset(0.0, 2.0),
                ),
              ],
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: squircleShape),
        child: child,
      ),
    );
  }
}

/// 苹果原生左侧缩进式 `0.5pt` 极细分割线（默认左缩进 `56pt` 与标题文字左边缘严格对齐，绝不横穿左侧色块图标下方）。
class HigInsetHairline extends StatelessWidget {
  const HigInsetHairline({
    super.key,
    this.indent = HigCupertinoMetrics.badgedRowHairlineIndent,
    this.endIndent = 0.0,
  });

  final double indent;
  final double endIndent;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final bool isDark = semantic.brightness == Brightness.dark;
    final Color lineColor = isDark
        ? semantic.surfaces.insetSurface
        : semantic.surfaces.cardDivider;

    return Padding(
      padding: EdgeInsets.only(left: indent, right: endIndent),
      child: ColoredBox(
        color: lineColor,
        child: const SizedBox(
          height: HigCupertinoMetrics.hairlineThickness,
          width: double.infinity,
        ),
      ),
    );
  }
}

/// SF-Symbols 风格精绘 `15pt` 纤细矢量右尖角 `›`（支持平滑 `AnimatedRotation` 旋转展开为向下尖角）。
class HigCupertinoChevron extends StatelessWidget {
  const HigCupertinoChevron({
    super.key,
    this.expanded = false,
    this.size = 15.0,
    this.color,
  });

  final bool expanded;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final bool isDark = semantic.brightness == Brightness.dark;
    final Color resolvedColor = color ??
        (isDark
            ? HigColorTokens.captionCoolGrayDark
            : HigColorTokens.mutedSlateLight);

    return AnimatedRotation(
      turns: expanded ? 0.25 : 0.0,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _SfChevronPainter(color: resolvedColor),
        ),
      ),
    );
  }
}

class _SfChevronPainter extends CustomPainter {
  const _SfChevronPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final double cx = size.width * 0.50;
    final double cy = size.height * 0.50;
    final double arm = size.shortestSide * 0.26;

    final Path path = Path()
      ..moveTo(cx - arm * 0.55, cy - arm)
      ..lineTo(cx + arm * 0.55, cy)
      ..lineTo(cx - arm * 0.55, cy + arm);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SfChevronPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// iOS 原生列表行温润点按高亮包装器（彻底消灭生硬 Android 圆形扩散灰水波纹）。
///
/// - 手指按下瞬间平滑过渡为 `#F1F5F9`（暗色 `#2C2C2E`）并触发 `HapticFeedback.selectionClick()`；
/// - 松手或取消后 `180ms` `Curves.easeOutCubic` 温润淡出回卡片底色（零无限动画，100% 兼容 `pumpAndSettle`）。
class HigCupertinoPressableRow extends StatefulWidget {
  const HigCupertinoPressableRow({
    required this.child,
    super.key,
    this.rowKey,
    this.onTap,
    this.minWidth = HigTouchTargets.minInteractiveDimension,
    this.minHeight = HigTouchTargets.minInteractiveDimension,
    this.semanticsLabel,
    this.selected = false,
    this.borderRadius,
    this.restingColor = HigColorTokens.transparent,
  });

  final Widget child;
  final Key? rowKey;
  final VoidCallback? onTap;
  final double minWidth;
  final double minHeight;
  final String? semanticsLabel;
  final bool selected;
  final BorderRadius? borderRadius;
  final Color restingColor;

  @override
  State<HigCupertinoPressableRow> createState() =>
      _HigCupertinoPressableRowState();
}

class _HigCupertinoPressableRowState extends State<HigCupertinoPressableRow> {
  bool _isPressed = false;

  void _setPressed(bool next) {
    if (_isPressed == next || !mounted) {
      return;
    }
    setState(() => _isPressed = next);
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final bool interactive = widget.onTap != null;

    final Color pressedHighlight = semantic.surfaces.insetSurface;

    return Listener(
      onPointerDown: interactive
          ? (_) {
              _setPressed(true);
              HapticFeedback.selectionClick();
            }
          : null,
      onPointerUp: interactive ? (_) => _setPressed(false) : null,
      onPointerCancel: interactive ? (_) => _setPressed(false) : null,
      child: HigTouchTarget(
        key: widget.rowKey,
        minWidth: widget.minWidth,
        minHeight: widget.minHeight,
        selected: widget.selected,
        semanticsLabel: (context.isEn && widget.semanticsLabel == '关闭面板')
            ? 'Close'
            : widget.semanticsLabel,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: Duration(milliseconds: _isPressed ? 35 : 180),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: (_isPressed && interactive)
                ? pressedHighlight
                : widget.restingColor,
            borderRadius: widget.borderRadius,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// 满足 `>= 44×44pt` 无障碍热区门禁的苹果原生物理滑动开关 `CupertinoSwitch` 封装。
class HigCupertinoSwitch extends StatelessWidget {
  const HigCupertinoSwitch({
    required this.value,
    required this.onChanged,
    super.key,
    this.switchKey,
    this.activeTrackColor,
    this.semanticsLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Key? switchKey;
  final Color? activeTrackColor;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final bool isDark = semantic.brightness == Brightness.dark;
    final bool enabled = onChanged != null;

    final Color resolvedActive =
        activeTrackColor ?? semantic.focusBlue.solidFill;
    final Color resolvedInactive = isDark
        ? semantic.surfaces.insetSurface
        : semantic.surfaces.cardDivider;

    return GestureDetector(
      key: switchKey,
      behavior: HitTestBehavior.opaque,
      onTap: enabled
          ? () {
              HapticFeedback.selectionClick();
              onChanged!(!value);
            }
          : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: HigTouchTargets.minInteractiveDimension,
          minHeight: HigTouchTargets.minInteractiveDimension,
        ),
        child: Center(
          child: CupertinoSwitch(
            value: value,
            activeTrackColor: enabled
                ? resolvedActive
                : semantic.surfaces.disabledContainer,
            inactiveTrackColor: resolvedInactive,
            thumbColor: HigColorTokens.cardPrimaryLight,
            onChanged: enabled
                ? (bool next) {
                    HapticFeedback.selectionClick();
                    onChanged!(next);
                  }
                : null,
          ),
        ),
      ),
    );
  }
}

/// Apple HIG Sheet 物理跟手退出方向（底部抽屉向下拖拽收起；平板右侧 Slide-Over 向右拖拽收起）。
enum HigSheetDismissDirection {
  down,
  right,
}

class _HigSheetDragScope extends InheritedWidget {
  const _HigSheetDragScope({
    required this.markHeaderPointer,
    required super.child,
  });

  final ValueChanged<int> markHeaderPointer;

  static _HigSheetDragScope? maybeOf(BuildContext context) {
    return context
        .getElementForInheritedWidgetOfExactType<_HigSheetDragScope>()
        ?.widget as _HigSheetDragScope?;
  }

  @override
  bool updateShouldNotify(covariant _HigSheetDragScope oldWidget) => false;
}

/// 标记自定义 Sheet 顶栏为优先拖拽把手区（即便下方列表未滚回顶部，按住顶栏下滑也可即时跟手收起）。
class HigSheetDragHeaderRegion extends StatelessWidget {
  const HigSheetDragHeaderRegion({
    required this.child,
    super.key,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (PointerDownEvent event) {
        _HigSheetDragScope.maybeOf(context)?.markHeaderPointer(event.pointer);
      },
      child: child,
    );
  }
}

/// Apple HIG 统一跟手滑动关闭容器（`UISheetPresentationController` 物理对齐）：
///
/// 【工程约束 / 防误报】
/// 1. 顶栏抓手直拖：凡落点位于 `HigVibrancySheetHeader`、`HigSheetGrabber` 或 `HigSheetDragHeaderRegion` 内，
///    无论内容列表滚动至何处（或下方为 `CupertinoDatePicker` 滚轮），下滑均 `1:1` 跟手位移并过阈值关闭；
/// 2. 列表置顶连贯下拉：当内部 `SingleChildScrollView` / `ListView` 已处于顶部（`pixels <= 2.0`）时继续向下拉动，
///    在越过 `19pt`（高于 `Scrollable` `kTouchSlop = 18pt` 以先行采集 `ScrollNotification`）后无缝接管为整卡跟手下移，
///    并钳制内部 `BouncingScrollPhysics` 负向回弹以消除双倍位移；若起始时列表处于中途（`pixels > 2.0`）或位于
///    `FixedExtentMetrics` 滚轮选择器内，则锁定交由内部滚动消费，严防滚回顶部或拨动日期滚轮时误关面板；
/// 3. 节点恒定与零残留计时器：常驻宿主持有（如 `StableEditorHost`）切换 `enabled: false` 时即时归零偏移与动画，
///    保持子树结构与 `GlobalKey` 恒定不变（严守 `G-M1-02` 零断焦契约）。
class HigDismissibleSheetSurface extends StatefulWidget {
  const HigDismissibleSheetSurface({
    required this.onDismiss,
    required this.child,
    super.key,
    this.enabled = true,
    this.direction = HigSheetDismissDirection.down,
    this.scrollController,
    this.animateExitBeforeDismiss = true,
    this.nonHeaderNonScrollTopZoneMaxExtent,
  });

  final VoidCallback onDismiss;
  final Widget child;
  final bool enabled;
  final HigSheetDismissDirection direction;
  final ScrollController? scrollController;
  final bool animateExitBeforeDismiss;

  /// 可选：当非顶栏且未触发任何内部 `ScrollNotification` 时（如带底部固定数字键盘的极速记账台），
  /// 限制仅距面板顶缘该高度内的非滚动区域允许直接起拖，防止底部高频盲操数字键滑手误关记账台。
  final double? nonHeaderNonScrollTopZoneMaxExtent;

  @override
  State<HigDismissibleSheetSurface> createState() =>
      _HigDismissibleSheetSurfaceState();
}

class _HigDismissibleSheetSurfaceState extends State<HigDismissibleSheetSurface>
    with SingleTickerProviderStateMixin {
  static const double _kHeaderDragSlop = 8.0;
  static const double _kBodyDragSlop = 19.0;
  static const double _kFlingVelocityThreshold = 620.0;

  late final AnimationController _settleController;
  Animation<double>? _offsetAnimation;
  bool _animatingToDismiss = false;

  double _dragOffset = 0.0;
  int? _activePointer;
  int? _lastHeaderPointer;
  Offset _pointerStartGlobal = Offset.zero;
  Offset _pointerStartLocal = Offset.zero;
  Offset _lastPointerGlobal = Offset.zero;
  VelocityTracker? _velocityTracker;

  bool _touchedHeader = false;
  bool _observedVerticalScroll = false;
  bool _gestureLockedOut = false;
  bool _isDraggingSheet = false;
  bool _isClampingInnerScroll = false;
  ScrollPosition? _activeScrollPosition;

  @override
  void initState() {
    super.initState();
    _settleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
    )
      ..addListener(_onAnimationTick)
      ..addStatusListener(_onAnimationStatus);
  }

  @override
  void didUpdateWidget(covariant HigDismissibleSheetSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled &&
        (oldWidget.enabled || _dragOffset != 0.0 || _settleController.isAnimating)) {
      _resetImmediate();
    }
  }

  @override
  void dispose() {
    _settleController
      ..removeListener(_onAnimationTick)
      ..removeStatusListener(_onAnimationStatus)
      ..dispose();
    super.dispose();
  }

  void _markHeaderPointer(int pointer) {
    _lastHeaderPointer = pointer;
    if (_activePointer == pointer) {
      _touchedHeader = true;
    }
  }

  void _resetImmediate() {
    _settleController.stop();
    _offsetAnimation = null;
    _animatingToDismiss = false;
    _activePointer = null;
    _velocityTracker = null;
    _touchedHeader = false;
    _observedVerticalScroll = false;
    _gestureLockedOut = false;
    _isDraggingSheet = false;
    _activeScrollPosition = null;
    if (_dragOffset != 0.0 && mounted) {
      setState(() {
        _dragOffset = 0.0;
      });
    } else {
      _dragOffset = 0.0;
    }
  }

  void _onAnimationTick() {
    final Animation<double>? anim = _offsetAnimation;
    if (anim == null || !mounted) {
      return;
    }
    setState(() {
      _dragOffset = anim.value;
    });
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) {
      return;
    }
    final bool shouldDismiss = _animatingToDismiss;
    _animatingToDismiss = false;
    _offsetAnimation = null;
    setState(() {
      _dragOffset = 0.0;
    });
    if (shouldDismiss) {
      widget.onDismiss();
    }
  }

  double _resolvePanelMainExtent() {
    final RenderObject? ro = context.findRenderObject();
    if (ro is RenderBox && ro.hasSize) {
      return widget.direction == HigSheetDismissDirection.down
          ? (ro.size.height > 1.0 ? ro.size.height : 480.0)
          : (ro.size.width > 1.0 ? ro.size.width : 336.0);
    }
    return widget.direction == HigSheetDismissDirection.down ? 480.0 : 336.0;
  }

  bool _isExplicitControllerScrolledDown() {
    final ScrollController? ctrl = widget.scrollController;
    if (ctrl == null || !ctrl.hasClients) {
      return false;
    }
    for (final ScrollPosition pos in ctrl.positions) {
      if (pos.pixels > 2.0) {
        return true;
      }
    }
    return false;
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (!widget.enabled || _animatingToDismiss) {
      return;
    }
    if (_activePointer != null) {
      return;
    }
    if (_settleController.isAnimating) {
      _settleController.stop();
      _offsetAnimation = null;
    }
    _activePointer = event.pointer;
    _pointerStartGlobal = event.position;
    _pointerStartLocal = event.localPosition;
    _lastPointerGlobal = event.position;
    _touchedHeader = _lastHeaderPointer == event.pointer;
    _observedVerticalScroll = false;
    _isDraggingSheet = _dragOffset > 0.5;
    _activeScrollPosition = null;
    _gestureLockedOut =
        !_touchedHeader && !_isDraggingSheet && _isExplicitControllerScrolledDown();
    if (!_touchedHeader && !_isDraggingSheet && !_gestureLockedOut) {
      _inspectTouchedScrollablesAtPointerDown(event);
    }
    _velocityTracker = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
  }

  /// 【工程约束 / 防误报】在 `PointerDownEvent` 落点时刻同步预检命中路径上的滚轮视口（`RenderListWheelViewport`）
  /// 与可见纵向 `ScrollableState` 当前偏移量：彻底消除首帧快速滑动在 `GestureArena` 尚未派发
  /// `ScrollStartNotification` 前误触发面板下拉关闭，同时确保 `CupertinoDatePicker` 滚轮在任意边界拨动零误关。
  void _inspectTouchedScrollablesAtPointerDown(PointerDownEvent event) {
    if (widget.direction != HigSheetDismissDirection.down) {
      return;
    }
    final RenderObject? rootRender = context.findRenderObject();
    final Set<RenderObject> hitObjects = <RenderObject>{};
    if (rootRender is RenderBox && rootRender.hasSize) {
      final BoxHitTestResult hitResult = BoxHitTestResult();
      rootRender.hitTest(hitResult, position: event.localPosition);
      for (final HitTestEntry<HitTestTarget> entry in hitResult.path) {
        final HitTestTarget target = entry.target;
        if (target is RenderListWheelViewport) {
          _gestureLockedOut = true;
          return;
        }
        if (target is RenderObject) {
          hitObjects.add(target);
        }
      }
    }

    void visit(Element element) {
      if (_gestureLockedOut) {
        return;
      }
      final Widget w = element.widget;
      if (w is Offstage && w.offstage) {
        return;
      }
      if (w is IgnorePointer && w.ignoring) {
        return;
      }
      if (element is StatefulElement && element.state is ScrollableState) {
        final ScrollableState scrollable = element.state as ScrollableState;
        final RenderObject? ro = element.renderObject;
        final bool containsTouch = ro != null &&
            (hitObjects.contains(ro) ||
                (ro is RenderBox &&
                    ro.attached &&
                    ro.hasSize &&
                    ro.size.contains(ro.globalToLocal(event.position))));
        if (containsTouch && scrollable.position.axis == Axis.vertical) {
          if (scrollable.widget.physics is FixedExtentScrollPhysics) {
            _gestureLockedOut = true;
            return;
          }
          if (scrollable.widget.physics is NeverScrollableScrollPhysics ||
              scrollable.position.physics is NeverScrollableScrollPhysics) {
            element.visitChildren(visit);
            return;
          }
          _observedVerticalScroll = true;
          _activeScrollPosition ??= scrollable.position;
          if (scrollable.position.pixels > 2.0) {
            _gestureLockedOut = true;
            return;
          }
        }
      }
      element.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (!widget.enabled ||
        event.pointer != _activePointer ||
        _animatingToDismiss ||
        _gestureLockedOut) {
      return;
    }
    _velocityTracker?.addPosition(event.timeStamp, event.position);
    final Offset totalDelta = event.position - _pointerStartGlobal;
    final Offset stepDelta = event.position - _lastPointerGlobal;
    _lastPointerGlobal = event.position;

    final bool isDownMode = widget.direction == HigSheetDismissDirection.down;
    final double primaryTotal = isDownMode ? totalDelta.dy : totalDelta.dx;
    final double crossTotal =
        (isDownMode ? totalDelta.dx : totalDelta.dy).abs();
    final double primaryStep = isDownMode ? stepDelta.dy : stepDelta.dx;
    final double slop = _touchedHeader ? _kHeaderDragSlop : _kBodyDragSlop;

    if (!_isDraggingSheet) {
      // 横向滑动优先锁定放行（如分段控件、横滑芯片）
      if (crossTotal > _kHeaderDragSlop && crossTotal >= primaryTotal.abs()) {
        _gestureLockedOut = true;
        return;
      }
      // 非顶栏区域向上推（即向下浏览列表内容）时整段手势放行给内部滚动视图
      if (!_touchedHeader && primaryTotal < -_kHeaderDragSlop) {
        _gestureLockedOut = true;
        return;
      }
      if (primaryTotal < slop) {
        return;
      }
      if (primaryTotal <= crossTotal * 1.15) {
        _gestureLockedOut = true;
        return;
      }
      if (isDownMode &&
          !_touchedHeader &&
          !_observedVerticalScroll &&
          widget.nonHeaderNonScrollTopZoneMaxExtent != null &&
          _pointerStartLocal.dy > widget.nonHeaderNonScrollTopZoneMaxExtent!) {
        _gestureLockedOut = true;
        return;
      }
      _isDraggingSheet = true;
      final double maxExtent = _resolvePanelMainExtent();
      final double initialOffset = (primaryTotal - slop).clamp(0.0, maxExtent);
      _clampInnerScrollToTopIfNeeded();
      setState(() {
        _dragOffset = initialOffset;
      });
      return;
    }

    final double maxExtent = _resolvePanelMainExtent();
    final double nextOffset = (_dragOffset + primaryStep).clamp(0.0, maxExtent);
    _clampInnerScrollToTopIfNeeded();
    if (nextOffset != _dragOffset) {
      setState(() {
        _dragOffset = nextOffset;
      });
    }
  }

  void _clampInnerScrollToTopIfNeeded() {
    if (!_isDraggingSheet ||
        _isClampingInnerScroll ||
        widget.direction != HigSheetDismissDirection.down) {
      return;
    }
    final ScrollPosition? pos = _activeScrollPosition;
    if (pos != null &&
        pos.hasPixels &&
        pos.pixels != 0.0 &&
        pos.minScrollExtent <= 0.0 &&
        pos.maxScrollExtent >= 0.0) {
      _isClampingInnerScroll = true;
      try {
        pos.jumpTo(0.0);
      } finally {
        _isClampingInnerScroll = false;
      }
    }
  }

  void _handlePointerUp(PointerUpEvent event) {
    if (event.pointer != _activePointer) {
      return;
    }
    _velocityTracker?.addPosition(event.timeStamp, event.position);
    final Velocity velocity =
        _velocityTracker?.getVelocity() ?? Velocity.zero;
    final bool isDownMode = widget.direction == HigSheetDismissDirection.down;
    final double primaryVelocity = isDownMode
        ? velocity.pixelsPerSecond.dy
        : velocity.pixelsPerSecond.dx;

    final bool wasDragging = _isDraggingSheet;
    _activePointer = null;
    _lastHeaderPointer = null;
    _velocityTracker = null;
    _touchedHeader = false;
    _observedVerticalScroll = false;
    _gestureLockedOut = false;
    _isDraggingSheet = false;
    _activeScrollPosition = null;

    if (!widget.enabled || !wasDragging || _dragOffset <= 0.5) {
      if (_dragOffset != 0.0 && mounted) {
        setState(() {
          _dragOffset = 0.0;
        });
      }
      return;
    }

    final double panelExtent = _resolvePanelMainExtent();
    final double distanceThreshold =
        math.min(108.0, math.max(56.0, panelExtent * 0.20));
    final bool shouldDismiss = _dragOffset >= distanceThreshold ||
        (_dragOffset >= 24.0 && primaryVelocity >= _kFlingVelocityThreshold);

    if (shouldDismiss) {
      if (!widget.animateExitBeforeDismiss) {
        widget.onDismiss();
        return;
      }
      _animatingToDismiss = true;
      _settleController.duration = const Duration(milliseconds: 140);
      _offsetAnimation = Tween<double>(
        begin: _dragOffset,
        end: panelExtent,
      ).animate(
        CurvedAnimation(
          parent: _settleController,
          curve: Curves.easeInCubic,
        ),
      );
      _settleController.forward(from: 0.0);
    } else {
      _animatingToDismiss = false;
      _settleController.duration = const Duration(milliseconds: 170);
      _offsetAnimation = Tween<double>(
        begin: _dragOffset,
        end: 0.0,
      ).animate(
        CurvedAnimation(
          parent: _settleController,
          curve: Curves.easeOutCubic,
        ),
      );
      _settleController.forward(from: 0.0);
    }
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    if (event.pointer != _activePointer) {
      return;
    }
    _activePointer = null;
    _lastHeaderPointer = null;
    _velocityTracker = null;
    _touchedHeader = false;
    _observedVerticalScroll = false;
    _gestureLockedOut = false;
    _isDraggingSheet = false;
    _activeScrollPosition = null;
    if (_dragOffset > 0.5 && mounted) {
      _animatingToDismiss = false;
      _settleController.duration = const Duration(milliseconds: 150);
      _offsetAnimation = Tween<double>(
        begin: _dragOffset,
        end: 0.0,
      ).animate(
        CurvedAnimation(
          parent: _settleController,
          curve: Curves.easeOutCubic,
        ),
      );
      _settleController.forward(from: 0.0);
    }
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (!widget.enabled ||
        _activePointer == null ||
        _isClampingInnerScroll ||
        widget.direction != HigSheetDismissDirection.down) {
      return false;
    }
    if (notification.metrics.axis != Axis.vertical) {
      return false;
    }
    // 日期/时间滚轮选择器（CupertinoDatePicker / CupertinoPicker）内拨动滚轮绝不误触发关闭面板
    if (notification.metrics is FixedExtentMetrics) {
      if (!_touchedHeader && !_isDraggingSheet) {
        _gestureLockedOut = true;
      }
      return false;
    }
    _observedVerticalScroll = true;
    final BuildContext? scrollCtx = notification.context;
    if (scrollCtx != null) {
      _activeScrollPosition ??= Scrollable.maybeOf(scrollCtx)?.position;
    }
    if (!_touchedHeader && !_isDraggingSheet && notification.metrics.pixels > 2.0) {
      _gestureLockedOut = true;
      return false;
    }
    if (_isDraggingSheet) {
      _clampInnerScrollToTopIfNeeded();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final Offset translateOffset = !widget.enabled || _dragOffset == 0.0
        ? Offset.zero
        : (widget.direction == HigSheetDismissDirection.down
            ? Offset(0.0, _dragOffset)
            : Offset(_dragOffset, 0.0));

    return _HigSheetDragScope(
      markHeaderPointer: _markHeaderPointer,
      child: NotificationListener<ScrollNotification>(
        onNotification: _handleScrollNotification,
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _handlePointerDown,
          onPointerMove: _handlePointerMove,
          onPointerUp: _handlePointerUp,
          onPointerCancel: _handlePointerCancel,
          child: Transform.translate(
            offset: translateOffset,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Apple Sheet 顶缘标准 `36×5pt` 圆角胶囊拖拽指示条（亮色 `#CBD5E1`，暗色 `#475569`）。
class HigSheetGrabber extends StatelessWidget {
  const HigSheetGrabber({super.key});

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final bool isDark = semantic.brightness == Brightness.dark;
    return HigSheetDragHeaderRegion(
      child: Center(
        child: SizedBox(
          width: 36.0,
          height: 5.0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isDark
                  ? HigColorTokens.mutedSlateLight
                  : semantic.surfaces.inputBorder,
              borderRadius: BorderRadius.circular(999.0),
            ),
          ),
        ),
      ),
    );
  }
}

/// iOS 原生 Sheet 标志性的 `30×30pt` 浅灰实心圆形 `✕` 关闭按钮（外扩透明触控热区至 `44×44pt`）。
class HigSheetCloseButton extends StatefulWidget {
  const HigSheetCloseButton({
    required this.onPressed,
    super.key,
    this.buttonKey,
    this.semanticsLabel = '关闭面板',
  });

  final VoidCallback? onPressed;
  final Key? buttonKey;
  final String semanticsLabel;

  @override
  State<HigSheetCloseButton> createState() => _HigSheetCloseButtonState();
}

class _HigSheetCloseButtonState extends State<HigSheetCloseButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final bool isDark = semantic.brightness == Brightness.dark;

    final Color circleBg = isDark
        ? (_pressed
            ? semantic.surfaces.disabledContainer
            : semantic.surfaces.insetSurface)
        : (_pressed
            ? semantic.surfaces.inputBorder
            : semantic.surfaces.cardDivider);
    final Color iconFg = isDark
        ? HigColorTokens.captionCoolGrayDark
        : HigColorTokens.mutedSlateLight;

    return Listener(
      onPointerDown: widget.onPressed != null
          ? (_) {
              setState(() => _pressed = true);
              HapticFeedback.selectionClick();
            }
          : null,
      onPointerUp: (_) {
        if (mounted && _pressed) {
          setState(() => _pressed = false);
        }
      },
      onPointerCancel: (_) {
        if (mounted && _pressed) {
          setState(() => _pressed = false);
        }
      },
      child: HigTouchTarget(
        key: widget.buttonKey,
        semanticsLabel: widget.semanticsLabel,
        onTap: widget.onPressed,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOutCubic,
            width: 30.0,
            height: 30.0,
            decoration: BoxDecoration(
              color: circleBg,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                Icons.close_rounded,
                size: 17.5,
                color: iconFg,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Apple Sheet 磨砂毛玻璃漫射顶栏（`BackdropFilter sigma=24` + `92%` `#F9F9FB` / `#141416` + 顶缘胶囊抓手 + `0.5pt` 底边）。
class HigVibrancySheetHeader extends StatelessWidget {
  const HigVibrancySheetHeader({
    required this.child,
    super.key,
    this.showGrabber = true,
    this.showBottomHairline = true,
    this.padding = const EdgeInsets.fromLTRB(16.0, 6.0, 10.0, 10.0),
  });

  final Widget child;
  final bool showGrabber;
  final bool showBottomHairline;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);

    final Color glassFill =
        semantic.surfaces.elevatedBarSurface.withValues(alpha: 0.92);
    final Color bottomHairlineColor = semantic.surfaces.cardDivider;

    return HigSheetDragHeaderRegion(
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24.0, sigmaY: 24.0),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: glassFill,
            border: showBottomHairline
                ? Border(
                    bottom: BorderSide(
                      color: bottomHairlineColor,
                      width: HigCupertinoMetrics.hairlineThickness,
                    ),
                  )
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (showGrabber)
                const Padding(
                  padding: EdgeInsets.only(top: 8.0, bottom: 2.0),
                  child: HigSheetGrabber(),
                ),
              Padding(
                padding: padding,
                child: child,
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

/// Apple HIG 无框纯白分组输入行（`HigCupertinoTextFieldRow` · `UI-P6A` L4A 核心基座）。
///
/// 【工程约束 / 防误报】
/// - 彻底废除 Material `OutlineInputBorder` 1px 粗黑框与 `labelText` / `floatingLabelBehavior` 上浮重影，
///   采用「左侧固定语义标签 + 右侧 `InputBorder.none` 清晰文本输入与 `hintText` 占位符」；
/// - `textFieldKey` 直接绑定至底层 `TextField`，保证存量 `tester.widget<TextField>(find.byKey(...))` 与 `tester.enterText(...)` 100% 无损兼容；
/// - `hintMaxLines: 2` 且在 `>= 1.35x` 无障碍大字阶（或超窄侧栏）下自动切换为上下两行纵排，确保 `360pt × 3.0x` 下 `TextField` 宽度恒 `>= 120pt`、零截断零溢出。
class HigCupertinoTextFieldRow extends StatelessWidget {
  const HigCupertinoTextFieldRow({
    required this.controller,
    required this.label,
    super.key,
    this.textFieldKey,
    this.hintText,
    this.focusNode,
    this.enabled = true,
    this.readOnly = false,
    this.obscureText = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.autofillHints,
    this.keyboardType = TextInputType.text,
    this.textInputAction,
    this.maxLines = 1,
    this.minLines,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.trailing,
    this.wrapInGroupedCard = false,
    this.useInsetBackground = false,
    this.labelMinWidth = 76.0,
    this.labelMaxWidth = 116.0,
    this.textStyle,
    this.padding = const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
  });

  final TextEditingController controller;
  final String label;
  final Key? textFieldKey;
  final String? hintText;
  final FocusNode? focusNode;
  final bool enabled;
  final bool readOnly;
  final bool obscureText;
  final bool autocorrect;
  final bool enableSuggestions;
  final Iterable<String>? autofillHints;
  final TextInputType keyboardType;
  final TextInputAction? textInputAction;
  final int? maxLines;
  final int? minLines;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? trailing;
  final bool wrapInGroupedCard;
  final bool useInsetBackground;
  final double labelMinWidth;
  final double labelMaxWidth;
  final TextStyle? textStyle;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    final Widget labelWidget = BalancedCjkLabel(
      label,
      style: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        color: enabled ? surfaces.primaryInk : surfaces.mutedInk,
      ),
    );

    final Widget borderlessField = ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: 120.0,
        minHeight: HigTouchTargets.minInteractiveDimension,
      ),
      child: Center(
        child: TextField(
          key: textFieldKey,
          controller: controller,
          focusNode: focusNode,
          enabled: enabled,
          readOnly: readOnly,
          obscureText: obscureText,
          autocorrect: autocorrect,
          enableSuggestions: enableSuggestions,
          autofillHints: autofillHints,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          maxLines: obscureText ? 1 : maxLines,
          minLines: obscureText ? 1 : minLines,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: TextStyle(
            fontSize: 14.0,
            fontWeight: FontWeight.w400,
            color: enabled ? surfaces.primaryInk : surfaces.mutedInk,
          ).merge(textStyle),
          decoration: InputDecoration(
            hintText: hintText,
            hintMaxLines: 2,
            hintStyle: TextStyle(
              fontSize: 13.5,
              color: surfaces.placeholderInk,
            ),
            isDense: true,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            errorBorder: InputBorder.none,
            focusedErrorBorder: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 10.0),
          ),
        ),
      ),
    );

    final Widget rowBody = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool stackVertically = expandedScale ||
            (maxLines != null && maxLines! > 1) ||
            (constraints.maxWidth.isFinite && constraints.maxWidth < 252.0);
        if (stackVertically) {
          return Padding(
            padding: padding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (label.trim().isNotEmpty) ...<Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0, bottom: 2.0),
                    child: labelWidget,
                  ),
                ],
                Row(
                  children: <Widget>[
                    Expanded(child: borderlessField),
                    if (trailing != null) ...<Widget>[
                      const SizedBox(width: 6.0),
                      trailing!,
                    ],
                  ],
                ),
              ],
            ),
          );
        }

        return Padding(
          padding: padding,
          child: Row(
            children: <Widget>[
              if (label.trim().isNotEmpty) ...<Widget>[
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: labelMinWidth,
                    maxWidth: labelMaxWidth,
                  ),
                  child: labelWidget,
                ),
                const SizedBox(width: 12.0),
              ],
              Expanded(child: borderlessField),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: 6.0),
                trailing!,
              ],
            ],
          ),
        );
      },
    );

    if (wrapInGroupedCard) {
      return HigGroupedSectionCard(
        squircleRadius: 22.0,
        backgroundColor: useInsetBackground ? surfaces.insetSurface : null,
        child: rowBody,
      );
    }

    if (useInsetBackground) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: surfaces.insetSurface,
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: rowBody,
      );
    }

    return rowBody;
  }
}

/// iOS 原生 `UISearchTextField` 无外描边内嵌胶囊搜索条（`38~40pt` 高度，圆角 `11pt`，填充 `#F1F5F9` / 暗色 `#2C2C2E`，内置放大镜与实心圆底 `⊗` 一键清除钮）。
class HigCupertinoSearchField extends StatelessWidget {
  const HigCupertinoSearchField({
    required this.controller,
    required this.hintText,
    required this.onChanged,
    super.key,
    this.textFieldKey,
    this.clearButtonKey,
    this.onClear,
    this.onSubmitted,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final Key? textFieldKey;
  final Key? clearButtonKey;
  final VoidCallback? onClear;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    final Color capsuleFill = surfaces.insetSurface;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: capsuleFill,
        borderRadius: BorderRadius.circular(11.0),
      ),
      child: Row(
        children: <Widget>[
          const SizedBox(width: 11.0),
          Icon(
            Icons.search_rounded,
            size: 18.0,
            color: surfaces.mutedInk,
          ),
          const SizedBox(width: 7.0),
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: 120.0,
                minHeight: 39.0,
              ),
              child: Center(
                child: TextField(
                  key: textFieldKey,
                  controller: controller,
                  enabled: enabled,
                  onChanged: onChanged,
                  onSubmitted: onSubmitted,
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w400,
                    color: surfaces.primaryInk,
                  ),
                  decoration: InputDecoration(
                    hintText: (context.isEn && (hintText == '搜索...' || hintText == '搜索'))
                        ? 'Search...'
                        : hintText,
                    hintMaxLines: 2,
                    hintStyle: TextStyle(
                      fontSize: 14.0,
                      color: surfaces.placeholderInk,
                    ),
                    isDense: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 10.0,
                    ),
                  ),
                ),
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder:
                (BuildContext context, TextEditingValue val, Widget? child) {
              if (val.text.isEmpty || !enabled) {
                return const SizedBox(width: 11.0);
              }
              return HigTouchTarget(
                key: clearButtonKey,
                semanticsLabel: context.t('design_system.s_5423e348'),
                onTap: () {
                  HapticFeedback.selectionClick();
                  if (onClear != null) {
                    onClear!();
                  } else {
                    controller.clear();
                    onChanged('');
                  }
                },
                child: Center(
                  child: Icon(
                    Icons.cancel_rounded,
                    size: 17.5,
                    color: surfaces.mutedInk,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// 分组小标题（iOS Inset Grouped Section Header 排版规范）。
class HigGroupedSectionHeader extends StatelessWidget {
  const HigGroupedSectionHeader(
    this.title, {
    super.key,
    this.padding = const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 6.0),
  });

  final String title;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final FortuneSurfacePalette surfaces =
        FortuneSemanticTheme.of(context).surfaces;
    return Padding(
      padding: padding,
      child: BalancedCjkLabel(
        title,
        style: TextStyle(
          fontSize: 12.0,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
          color: surfaces.mutedInk,
        ),
      ),
    );
  }
}

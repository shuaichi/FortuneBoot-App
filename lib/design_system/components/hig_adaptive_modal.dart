import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:fortuneboot/design_system/components/hig_touch_targets.dart';
import 'package:fortuneboot/design_system/layout/posture_metrics.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/tokens/registered_hex_whitelist.dart';
import 'package:fortuneboot/design_system/typography/balanced_cjk_label.dart';
import 'package:fortuneboot/design_system/typography/hig_typography_scale.dart';

enum HigTabletDualModalStyle {
  /// 平板双栏右侧 `336pt` 滑出式覆盖抽屉（对左栏与主舞台同加遮罩）。
  slideOver336,

  /// 居中模态对话框（默认 `360pt`，二级业务弹窗可配置 `480pt`）。
  centeredDialog360,
}

/// 折痕安全五姿态自适应浮层容器（对齐《卷 A-02 §2.1》与《卷 B-02 §6.4》）。
///
/// - `foldableDualScreen` 纵向折痕双屏：严格锚定于**右翼单侧容器**，宽度 `<= 360pt`，`0px` 跨越中轴 `24pt` 折痕；
/// - `foldableTabletopHalfOpened` 横向半折悬停：严格锚定于**上半屏**，宽度 `<= 460pt` 且高度 `<= 41%` 屏高，`0px` 跨越横折痕；
/// - `tabletDualPane*` 平板双栏（`640pt / 768pt`）：支持右侧 `336pt` Slide-Over 覆盖抽屉或居中 `360pt / 480pt` 弹窗；
/// - `tabletThreeColumnWorkspace` 平板三栏（`>= 1056pt`）：居中 `360pt / 480pt` 模态框；
/// - `phoneCompact` 手机紧凑态：底部自适应抽屉（全屏灯箱模式覆盖安全视口）；
/// - 内部统一包裹 `SingleChildScrollView`，确保 `3.0x` 大字阶下 0 越界。
class HigAdaptiveModal extends StatelessWidget {
  const HigAdaptiveModal({
    required this.posture,
    required this.title,
    required this.child,
    required this.onClose,
    super.key,
    this.tabletDualStyle = HigTabletDualModalStyle.centeredDialog360,
    this.wideDialogMaxWidth = 360.0,
    this.fullScreenLightbox = false,
  });

  final PostureMetrics posture;
  final String title;
  final Widget child;
  final VoidCallback onClose;
  final HigTabletDualModalStyle tabletDualStyle;
  final double wideDialogMaxWidth;
  final bool fullScreenLightbox;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final Size viewport = posture.viewportSize;
    final Color scrimColor =
        HigColorTokens.oledCanvasDark.withValues(alpha: 0.42);

    late final Rect hostBounds;
    late final Alignment alignment;
    late final BoxConstraints modalConstraints;
    late final BorderRadius borderRadius;

    switch (posture.layoutProfile) {
      case LayoutProfile.foldableDualScreen:
        final Rect rightWing =
            posture.secondaryPaneRect ?? (Offset.zero & viewport);
        hostBounds = rightWing;
        alignment = Alignment.center;
        final double w =
            math.min(360.0, math.max(240.0, rightWing.width - 24.0));
        modalConstraints = BoxConstraints(
          maxWidth: w,
          maxHeight: math.max(200.0, rightWing.height - 32.0),
        );
        borderRadius = BorderRadius.circular(18.0);

      case LayoutProfile.foldableTabletopHalfOpened:
        final Rect topHalf =
            posture.primaryPaneRect ?? (Offset.zero & viewport);
        hostBounds = topHalf;
        alignment = Alignment.center;
        final double w = math.min(460.0, math.max(240.0, topHalf.width - 24.0));
        final double maxH = math.min(
          viewport.height * 0.41,
          math.max(140.0, topHalf.height - 16.0),
        );
        modalConstraints = BoxConstraints(
          maxWidth: w,
          maxHeight: maxH,
        );
        borderRadius = BorderRadius.circular(18.0);

      case LayoutProfile.tabletDualPaneCompactRail:
      case LayoutProfile.tabletDualPaneExpandedTree:
        hostBounds = Offset.zero & viewport;
        if (fullScreenLightbox) {
          alignment = Alignment.center;
          modalConstraints = BoxConstraints.tightFor(
            width: viewport.width,
            height: viewport.height,
          );
          borderRadius = BorderRadius.zero;
        } else if (tabletDualStyle == HigTabletDualModalStyle.slideOver336) {
          alignment = Alignment.centerRight;
          modalConstraints = BoxConstraints.tightFor(
            width: math.min(336.0, viewport.width),
            height: viewport.height,
          );
          borderRadius = const BorderRadius.horizontal(
            left: Radius.circular(18.0),
          );
        } else {
          alignment = Alignment.center;
          modalConstraints = BoxConstraints(
            maxWidth: math.min(wideDialogMaxWidth, viewport.width - 32.0),
            maxHeight: math.max(200.0, viewport.height - 48.0),
          );
          borderRadius = BorderRadius.circular(18.0);
        }

      case LayoutProfile.tabletThreeColumnWorkspace:
        hostBounds = Offset.zero & viewport;
        if (fullScreenLightbox) {
          alignment = Alignment.center;
          modalConstraints = BoxConstraints.tightFor(
            width: viewport.width,
            height: viewport.height,
          );
          borderRadius = BorderRadius.zero;
        } else {
          alignment = Alignment.center;
          modalConstraints = BoxConstraints(
            maxWidth: math.min(wideDialogMaxWidth, viewport.width - 48.0),
            maxHeight: math.max(200.0, viewport.height - 48.0),
          );
          borderRadius = BorderRadius.circular(18.0);
        }

      case LayoutProfile.phoneCompact:
        hostBounds = Offset.zero & viewport;
        if (fullScreenLightbox) {
          alignment = Alignment.center;
          modalConstraints = BoxConstraints.tightFor(
            width: viewport.width,
            height: viewport.height,
          );
          borderRadius = BorderRadius.zero;
        } else {
          alignment = Alignment.bottomCenter;
          modalConstraints = BoxConstraints(
            minWidth: viewport.width,
            maxWidth: viewport.width,
            maxHeight: viewport.height * 0.85,
          );
          borderRadius = const BorderRadius.vertical(
            top: Radius.circular(20.0),
          );
        }
    }

    const HigTextStyles textStyles = HigTextStyles();

    return Positioned.fromRect(
      rect: hostBounds,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onClose,
              child: ColoredBox(color: scrimColor),
            ),
          ),
          Align(
            alignment: alignment,
            child: ConstrainedBox(
              key: const ValueKey<String>('hig_adaptive_modal_card'),
              constraints: modalConstraints,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: surfaces.sheetNeutral,
                  borderRadius: borderRadius,
                  border: Border.all(color: surfaces.cardDivider),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: BalancedCjkLabel(
                              title,
                              style: textStyles.cardTitle(
                                color: surfaces.primaryInk,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8.0),
                          HigIconButton(
                            key: const ValueKey<String>(
                              'hig_adaptive_modal_close_btn',
                            ),
                            icon: const IconData(
                              0xe16a,
                              fontFamily: 'MaterialIcons',
                            ),
                            semanticsLabel: '关闭弹窗',
                            onPressed: onClose,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12.0),
                      child,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

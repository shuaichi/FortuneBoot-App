import 'dart:math' as math;

import 'package:flutter/material.dart';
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
/// 【UI-P3 关键加固】
/// 1. 弹窗卡片根容器显式包裹 `Material(color: surfaces.sheetNeutral, ...)`，确保未登录引导态等任何宿主下
///    全部 16 类业务弹窗均具备合法 `Material` 祖先，彻底根治 `TextField` 红屏与黄双下划线；
/// 2. 顶部「标题 + `>= 44×44pt` `[×]` 关闭按钮」固定在 `Column` 顶栏，仅中间内容区包裹在
///    `Flexible(child: SingleChildScrollView(...))` 内，确保长表单滚到底部时关闭钮永远常驻可见。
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
            maxHeight: viewport.height * 0.86,
          );
          borderRadius = const BorderRadius.vertical(
            top: Radius.circular(20.0),
          );
        }
    }

    const HigTextStyles textStyles = HigTextStyles();
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final double scaleFactor = scaler is HigTypographyScale
        ? scaler.scaleFactor
        : (scaler.scale(10.0) / 10.0);
    // 在极端半折小高 + >=2.0x 大字号组合下允许整体滚动兜底防顶栏撑满；常规与手机/平板态一律固定顶栏！
    final bool ultraTightHalfFold =
        posture.layoutProfile == LayoutProfile.foldableTabletopHalfOpened &&
            scaleFactor >= 2.0;

    final Widget headerRow = Row(
      children: <Widget>[
        Expanded(
          child: BalancedCjkLabel(
            title,
            maxLines: scaleFactor >= 2.0 ? 3 : 2,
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
          icon: Icons.close_rounded,
          semanticsLabel: '关闭弹窗',
          onPressed: onClose,
        ),
      ],
    );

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
              child: Material(
                color: surfaces.sheetNeutral,
                shape: RoundedRectangleBorder(
                  borderRadius: borderRadius,
                  side: BorderSide(color: surfaces.cardDivider),
                ),
                clipBehavior: Clip.antiAlias,
                child: ultraTightHalfFold
                    ? SingleChildScrollView(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            headerRow,
                            const SizedBox(height: 12.0),
                            child,
                          ],
                        ),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              16.0,
                              14.0,
                              16.0,
                              10.0,
                            ),
                            child: headerRow,
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: surfaces.cardDivider),
                              ),
                            ),
                            child: const SizedBox(height: 0.0, width: double.infinity),
                          ),
                          Flexible(
                            child: SingleChildScrollView(
                              key: const ValueKey<String>(
                                'hig_adaptive_modal_body_scroll',
                              ),
                              padding: const EdgeInsets.fromLTRB(
                                16.0,
                                12.0,
                                16.0,
                                16.0,
                              ),
                              child: child,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

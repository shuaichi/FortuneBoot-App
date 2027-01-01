import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:fortuneboot/design_system/components/hig_cupertino_grouped.dart';
import 'package:fortuneboot/design_system/layout/posture_metrics.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/tokens/registered_hex_whitelist.dart';
import 'package:fortuneboot/design_system/typography/balanced_cjk_label.dart';
import 'package:fortuneboot/design_system/typography/hig_typography_scale.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

enum HigTabletDualModalStyle {
  /// 平板双栏右侧 `336pt` 滑出式覆盖抽屉（对左栏与主舞台同加遮罩）。
  slideOver336,

  /// 居中模态对话框（默认 `360pt`，二级业务弹窗可配置 `480pt`）。
  centeredDialog360,
}

/// 折痕安全五姿态自适应 Apple HIG 毛玻璃浮层容器（`UI-P5` Cupertino 光学质感升级）。
///
/// - 根容器显式包裹 `Material`，保障未登录引导态等任何宿主下全部业务弹窗均具备合法 `Material` 祖先；
/// - `dismissible = false` 时隐藏右上角关闭按钮并禁用遮罩点击关闭（供重大安全强制版本升级锁定使用）。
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
    this.dismissible = true,
    this.bodyScrollController,
  });

  final PostureMetrics posture;
  final String title;
  final Widget child;
  final VoidCallback onClose;
  final HigTabletDualModalStyle tabletDualStyle;
  final double wideDialogMaxWidth;
  final bool fullScreenLightbox;
  final bool dismissible;
  final ScrollController? bodyScrollController;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool isDark = semantic.brightness == Brightness.dark;
    final MediaQueryData mq = MediaQuery.of(context);
    final double topSafeInset = HigSafeAreaMetrics.topInsetFrom(mq);
    final double bottomSafeInset = HigSafeAreaMetrics.bottomInsetFrom(mq);
    final Size viewport = posture.viewportSize;
    final Color scrimColor =
        HigColorTokens.oledCanvasDark.withValues(alpha: 0.42);
    final Color modalCanvasColor = isDark
        ? surfaces.sheetNeutral
        : surfaces.groupedCanvas;

    late final Rect hostBounds;
    late final Alignment alignment;
    late final BoxConstraints modalConstraints;
    late final BorderRadius borderRadius;
    bool isBottomSheet = false;
    bool isSlideOverRight = false;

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
        borderRadius = BorderRadius.circular(24.0);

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
        borderRadius = BorderRadius.circular(22.0);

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
          isSlideOverRight = true;
          alignment = Alignment.centerRight;
          modalConstraints = BoxConstraints.tightFor(
            width: math.min(336.0, viewport.width),
            height: viewport.height,
          );
          borderRadius = const BorderRadius.horizontal(
            left: Radius.circular(24.0),
          );
        } else {
          alignment = Alignment.center;
          modalConstraints = BoxConstraints(
            maxWidth: math.min(wideDialogMaxWidth, viewport.width - 32.0),
            maxHeight: math.max(200.0, viewport.height - 48.0),
          );
          borderRadius = BorderRadius.circular(24.0);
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
          borderRadius = BorderRadius.circular(24.0);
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
          isBottomSheet = true;
          alignment = Alignment.bottomCenter;
          modalConstraints = BoxConstraints(
            minWidth: viewport.width,
            maxWidth: viewport.width,
            maxHeight: HigSafeAreaMetrics.cappedSheetHeight(
              viewportHeight: viewport.height,
              topSafeInset: topSafeInset,
              desiredRatio: 0.88,
            ),
          );
          borderRadius = const BorderRadius.vertical(
            top: Radius.circular(26.0),
          );
        }
    }

    const HigTextStyles textStyles = HigTextStyles();
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final double scaleFactor = scaler is HigTypographyScale
        ? scaler.scaleFactor
        : (scaler.scale(10.0) / 10.0);
    // 在极端半折小高 + >=2.0x 大字号组合下允许整体滚动兜底防顶栏撑满；常规与手机/平板态一律固定毛玻璃顶栏！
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
        if (dismissible) ...<Widget>[
          const SizedBox(width: 6.0),
          HigSheetCloseButton(
            buttonKey: const ValueKey<String>(
              'hig_adaptive_modal_close_btn',
            ),
            semanticsLabel: context.t('design_system.s_dc958319'),
            onPressed: onClose,
          ),
        ],
      ],
    );

    final ShapeBorder modalShape = RoundedRectangleBorder(
      borderRadius: borderRadius,
      side: isDark
          ? const BorderSide(
              color: HigColorTokens.borderSubtleDark,
              width: HigCupertinoMetrics.hairlineThickness,
            )
          : BorderSide.none,
    );

    return Positioned.fromRect(
      rect: hostBounds,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: dismissible ? onClose : null,
              child: ColoredBox(color: scrimColor),
            ),
          ),
          Align(
            alignment: alignment,
            child: HigDismissibleSheetSurface(
              enabled:
                  dismissible && !fullScreenLightbox && (isBottomSheet || isSlideOverRight),
              direction: isSlideOverRight
                  ? HigSheetDismissDirection.right
                  : HigSheetDismissDirection.down,
              scrollController: bodyScrollController,
              onDismiss: onClose,
              child: ConstrainedBox(
                key: const ValueKey<String>('hig_adaptive_modal_card'),
              constraints: modalConstraints,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  shape: modalShape,
                  shadows: fullScreenLightbox
                      ? null
                      : <BoxShadow>[
                          BoxShadow(
                            color: HigColorTokens.oledCanvasDark
                                .withValues(alpha: isDark ? 0.50 : 0.14),
                            blurRadius: 28.0,
                            offset: const Offset(0.0, 8.0),
                          ),
                        ],
                ),
                child: Material(
                  color: modalCanvasColor,
                  shape: modalShape,
                  clipBehavior: Clip.antiAlias,
                  child: ultraTightHalfFold
                      ? SingleChildScrollView(
                          controller: bodyScrollController,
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
                            HigVibrancySheetHeader(
                              showGrabber:
                                  dismissible && isBottomSheet && !fullScreenLightbox,
                              padding: EdgeInsets.fromLTRB(
                                18.0,
                                (isBottomSheet ? 4.0 : 10.0) +
                                    (fullScreenLightbox ? topSafeInset : 0.0),
                                10.0,
                                8.0,
                              ),
                              child: headerRow,
                            ),
                            Flexible(
                              child: SingleChildScrollView(
                                key: const ValueKey<String>(
                                  'hig_adaptive_modal_body_scroll',
                                ),
                                controller: bodyScrollController,
                                padding: EdgeInsets.fromLTRB(
                                  16.0,
                                  14.0,
                                  16.0,
                                  20.0 +
                                      ((isBottomSheet || fullScreenLightbox)
                                          ? bottomSafeInset
                                          : 0.0),
                                ),
                                child: child,
                              ),
                            ),
                          ],
                        ),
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

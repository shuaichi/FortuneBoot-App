import 'dart:math' as math;
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';

/// 物理折痕最小强制隔离禁区宽度/高度：`24pt`（对齐《卷 A-02 §2.1》）。
const double kFoldableHingeExclusionExtent = 24.0;

/// 五类硬件物理姿态（对齐《卷 A-02 §2.1》）。
enum HardwarePosture {
  phoneHandheld,
  foldableBookDualWing,
  foldableTabletopHalfOpened,
  tabletDualPane,
  tabletLandscapeFullWorkspace,
}

/// 六组确定性 UI 布局 Profile（对齐《卷 C-02 M1 范围 2》）。
enum LayoutProfile {
  phoneCompact,
  foldableDualScreen,
  foldableTabletopHalfOpened,
  tabletDualPaneCompactRail,
  tabletDualPaneExpandedTree,
  tabletThreeColumnWorkspace,
}

/// 外壳层 `P01~P06` 姿态槽位枚举（细分手机竖屏 `P01` 与手机横屏 `P02`，对齐 `AdaptivePostureShell` 六档契约）。
enum ShellPostureSlot {
  /// P01: 手机竖屏紧凑态（如 `390×844`）。
  p01CompactPortrait,

  /// P02: 手机横屏紧凑单栏态（如 `932×430`，`shortestSide < 500` 锁单栏整舱滚动）。
  p02CompactLandscape,

  /// P03: 书本式横向半折桌面悬停态（上半屏摘要 + `24pt` 横折痕 + 下半屏双手触控舱）。
  p03FoldableHalfFold,

  /// P04: 书本式纵向折痕双屏展开态（左翼主舞台 + `24pt` 纵折痕 + 右翼整屏常驻工作台）。
  p04FoldableDualScreen,

  /// P05: 平板双栏态（`600~713pt` 渲染 `72pt` 紧凑图标轨，`714~1055pt` 渲染 `214pt` 账本树 + 右侧 `336pt` Slide-Over）。
  p05TabletDualColumn,

  /// P06: 平板全宽三栏工作台（`>= 1056pt`：`214pt` 左树 + `16pt` + `>= 484pt` 主舞台 + `16pt` + `326pt` 常驻工作台）。
  p06TabletThreeColumn,
}

/// 三维硬件姿态唯一算术解析结果（`PhysicalHinge × ShortestSide × WindowWidth` 零重叠矩阵）。
@immutable
class PostureMetrics extends Equatable {
  const PostureMetrics({
    required this.viewportSize,
    required this.hardwarePosture,
    required this.layoutProfile,
    required this.navigationRailWidth,
    required this.columnGap,
    required this.rightWorkbenchWidth,
    required this.secondaryModalWidth,
    this.hingeExclusionRect,
    this.primaryPaneRect,
    this.secondaryPaneRect,
  });

  factory PostureMetrics.fromMediaQuery(MediaQueryData mediaQuery) {
    return PostureMetrics.resolve(
      viewportSize: mediaQuery.size,
      displayFeatures: mediaQuery.displayFeatures,
    );
  }

  /// 核心纯函数姿态判定工厂（严格执行「先物理折痕 -> 再 `shortestSide < 500` 手机横屏锁 -> 再唯一宽度区间」）。
  factory PostureMetrics.resolve({
    required Size viewportSize,
    List<DisplayFeature> displayFeatures = const <DisplayFeature>[],
  }) {
    final DisplayFeature? activeHinge = _findActiveHingeOrFold(
      viewportSize: viewportSize,
      features: displayFeatures,
    );

    if (activeHinge != null) {
      final Rect rawBounds = activeHinge.bounds;
      final bool isHorizontalCrease = rawBounds.width > rawBounds.height;

      if (isHorizontalCrease &&
          activeHinge.state == DisplayFeatureState.postureHalfOpened) {
        final double centerY = rawBounds.center.dy;
        final double exclusionHeight = math.max(
          rawBounds.height,
          kFoldableHingeExclusionExtent,
        );
        final double topEdge = (centerY - exclusionHeight / 2.0)
            .clamp(0.0, viewportSize.height);
        final double bottomEdge = (centerY + exclusionHeight / 2.0)
            .clamp(topEdge, viewportSize.height);
        final Rect hingeRect = Rect.fromLTRB(
          0.0,
          topEdge,
          viewportSize.width,
          bottomEdge,
        );
        return PostureMetrics(
          viewportSize: viewportSize,
          hardwarePosture: HardwarePosture.foldableTabletopHalfOpened,
          layoutProfile: LayoutProfile.foldableTabletopHalfOpened,
          navigationRailWidth: 0.0,
          columnGap: 0.0,
          rightWorkbenchWidth: viewportSize.width,
          secondaryModalWidth: math.min(460.0, viewportSize.width),
          hingeExclusionRect: hingeRect,
          primaryPaneRect: Rect.fromLTRB(0.0, 0.0, viewportSize.width, topEdge),
          secondaryPaneRect: Rect.fromLTRB(
            0.0,
            bottomEdge,
            viewportSize.width,
            viewportSize.height,
          ),
        );
      }

      if (!isHorizontalCrease) {
        final double centerX = rawBounds.center.dx;
        final double exclusionWidth = math.max(
          rawBounds.width,
          kFoldableHingeExclusionExtent,
        );
        final double leftEdge =
            (centerX - exclusionWidth / 2.0).clamp(0.0, viewportSize.width);
        final double rightEdge = (centerX + exclusionWidth / 2.0)
            .clamp(leftEdge, viewportSize.width);
        final Rect hingeRect = Rect.fromLTRB(
          leftEdge,
          0.0,
          rightEdge,
          viewportSize.height,
        );
        final Rect leftWing = Rect.fromLTRB(
          0.0,
          0.0,
          leftEdge,
          viewportSize.height,
        );
        final Rect rightWing = Rect.fromLTRB(
          rightEdge,
          0.0,
          viewportSize.width,
          viewportSize.height,
        );
        return PostureMetrics(
          viewportSize: viewportSize,
          hardwarePosture: HardwarePosture.foldableBookDualWing,
          layoutProfile: LayoutProfile.foldableDualScreen,
          navigationRailWidth: 0.0,
          columnGap: 0.0,
          rightWorkbenchWidth: rightWing.width,
          secondaryModalWidth: math.min(360.0, rightWing.width),
          hingeExclusionRect: hingeRect,
          primaryPaneRect: leftWing,
          secondaryPaneRect: rightWing,
        );
      }
    }

    final double width = viewportSize.width;
    final double shortestSide = viewportSize.shortestSide;

    if (width < 600.0 || shortestSide < 500.0) {
      return PostureMetrics(
        viewportSize: viewportSize,
        hardwarePosture: HardwarePosture.phoneHandheld,
        layoutProfile: LayoutProfile.phoneCompact,
        navigationRailWidth: 0.0,
        columnGap: 0.0,
        rightWorkbenchWidth: width,
        secondaryModalWidth: math.min(360.0, width),
        primaryPaneRect: Offset.zero & viewportSize,
      );
    }

    if (width < 714.0) {
      const double railW = 72.0;
      return PostureMetrics(
        viewportSize: viewportSize,
        hardwarePosture: HardwarePosture.tabletDualPane,
        layoutProfile: LayoutProfile.tabletDualPaneCompactRail,
        navigationRailWidth: railW,
        columnGap: 0.0,
        rightWorkbenchWidth: 336.0,
        secondaryModalWidth: 360.0,
        primaryPaneRect: Rect.fromLTWH(
          railW,
          0.0,
          width - railW,
          viewportSize.height,
        ),
      );
    }

    if (width < 1056.0) {
      const double treeW = 214.0;
      return PostureMetrics(
        viewportSize: viewportSize,
        hardwarePosture: HardwarePosture.tabletDualPane,
        layoutProfile: LayoutProfile.tabletDualPaneExpandedTree,
        navigationRailWidth: treeW,
        columnGap: 0.0,
        rightWorkbenchWidth: 336.0,
        secondaryModalWidth: 360.0,
        primaryPaneRect: Rect.fromLTWH(
          treeW,
          0.0,
          width - treeW,
          viewportSize.height,
        ),
      );
    }

    const double leftTreeW = 214.0;
    const double gap = 16.0;
    const double rightBenchW = 326.0;
    final double centerWidth = width - leftTreeW - rightBenchW - gap * 2.0;
    return PostureMetrics(
      viewportSize: viewportSize,
      hardwarePosture: HardwarePosture.tabletLandscapeFullWorkspace,
      layoutProfile: LayoutProfile.tabletThreeColumnWorkspace,
      navigationRailWidth: leftTreeW,
      columnGap: gap,
      rightWorkbenchWidth: rightBenchW,
      secondaryModalWidth: 360.0,
      primaryPaneRect: Rect.fromLTWH(
        leftTreeW + gap,
        0.0,
        centerWidth,
        viewportSize.height,
      ),
      secondaryPaneRect: Rect.fromLTWH(
        width - rightBenchW,
        0.0,
        rightBenchW,
        viewportSize.height,
      ),
    );
  }

  final Size viewportSize;
  final HardwarePosture hardwarePosture;
  final LayoutProfile layoutProfile;
  final double navigationRailWidth;
  final double columnGap;
  final double rightWorkbenchWidth;
  final double secondaryModalWidth;
  final Rect? hingeExclusionRect;
  final Rect? primaryPaneRect;
  final Rect? secondaryPaneRect;

  bool get hasPhysicalHingeExclusion => hingeExclusionRect != null;

  bool get isCompactLandscape =>
      layoutProfile == LayoutProfile.phoneCompact &&
      viewportSize.width > viewportSize.height;

  ShellPostureSlot get shellSlot {
    switch (layoutProfile) {
      case LayoutProfile.phoneCompact:
        return isCompactLandscape
            ? ShellPostureSlot.p02CompactLandscape
            : ShellPostureSlot.p01CompactPortrait;
      case LayoutProfile.foldableTabletopHalfOpened:
        return ShellPostureSlot.p03FoldableHalfFold;
      case LayoutProfile.foldableDualScreen:
        return ShellPostureSlot.p04FoldableDualScreen;
      case LayoutProfile.tabletDualPaneCompactRail:
      case LayoutProfile.tabletDualPaneExpandedTree:
        return ShellPostureSlot.p05TabletDualColumn;
      case LayoutProfile.tabletThreeColumnWorkspace:
        return ShellPostureSlot.p06TabletThreeColumn;
    }
  }

  bool get hasPersistentRightWorkbench =>
      layoutProfile == LayoutProfile.foldableDualScreen ||
      layoutProfile == LayoutProfile.tabletThreeColumnWorkspace;

  /// 编辑宿主在该姿态下是否常驻展开（双屏右翼、三栏右工作台、半折下半屏恒常驻）。
  bool get isEditorAlwaysResident =>
      hasPersistentRightWorkbench ||
      layoutProfile == LayoutProfile.foldableTabletopHalfOpened;

  bool isOverlayFreeFromHingeCrossing(Rect overlayRect) {
    final Rect? hinge = hingeExclusionRect;
    if (hinge == null) {
      return true;
    }
    final Rect intersection = overlayRect.intersect(hinge);
    return intersection.width <= 0.0 || intersection.height <= 0.0;
  }

  static DisplayFeature? _findActiveHingeOrFold({
    required Size viewportSize,
    required List<DisplayFeature> features,
  }) {
    for (final DisplayFeature f in features) {
      final bool isFoldOrHinge = f.type == DisplayFeatureType.hinge ||
          f.type == DisplayFeatureType.fold;
      if (!isFoldOrHinge) {
        continue;
      }
      final Rect b = f.bounds;
      final bool spansVertically = b.height >= viewportSize.height * 0.8 &&
          b.center.dx > 48.0 &&
          b.center.dx < viewportSize.width - 48.0;
      final bool spansHorizontally = b.width >= viewportSize.width * 0.8 &&
          b.center.dy > 48.0 &&
          b.center.dy < viewportSize.height - 48.0;

      if (spansHorizontally &&
          f.state == DisplayFeatureState.postureHalfOpened) {
        return f;
      }
      if (spansVertically &&
          (f.state == DisplayFeatureState.postureFlat ||
              f.state == DisplayFeatureState.postureHalfOpened ||
              b.width > 0.0)) {
        return f;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => <Object?>[
        viewportSize,
        hardwarePosture,
        layoutProfile,
        navigationRailWidth,
        columnGap,
        rightWorkbenchWidth,
        secondaryModalWidth,
        hingeExclusionRect,
        primaryPaneRect,
        secondaryPaneRect,
      ];
}

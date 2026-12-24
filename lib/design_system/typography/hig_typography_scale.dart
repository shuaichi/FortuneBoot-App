import 'package:equatable/equatable.dart';
import 'package:flutter/painting.dart';
import 'package:meta/meta.dart';

/// HIG 触控热区全局硬底线常量（对齐《卷 A-02 §2.1 & §3.3》）。
abstract final class HigTouchTargets {
  /// 所有可见交互控件二维最小尺寸：`44 × 44 pt`。
  static const double minInteractiveDimension = 44.0;

  /// 高频盲操键盘与主导航槽二维最小尺寸：`48 × 48 pt`。
  static const double minBlindControlDimension = 48.0;

  /// 手机底部独立拇指记账球尺寸：`52 × 52 pt`。
  static const double mobileThumbFabDimension = 52.0;
}

/// 非线性 HIG AX5 动态字阶缩放器（实现 Flutter 原生 `TextScaler`，严格对齐《卷 A-02 §3.3》与《卷 A-05》第 229~265 行）。
class HigTypographyScale extends Equatable implements TextScaler {
  const HigTypographyScale(double rawScaleFactor)
      : scaleFactor = rawScaleFactor < minScaleFactor
            ? minScaleFactor
            : (rawScaleFactor > maxScaleFactor
                ? maxScaleFactor
                : rawScaleFactor);

  factory HigTypographyScale.fromSystemScaler(TextScaler systemScaler) {
    final double effective = systemScaler.scale(10.0) / 10.0;
    return HigTypographyScale(effective);
  }

  static const double minScaleFactor = 1.0;
  static const double expandedLayoutThreshold = 1.35;
  static const double largeScaleAnchor = 2.0;
  static const double maxScaleFactor = 3.0;

  /// HIG 内屏全局最小字号底线（严禁 `< 10pt`）。
  static const double minBodyFloorPt = 10.0;

  /// 财务金额角分最小字号底线（严禁 `< 11pt`）。
  static const double minCentsFloorPt = 11.0;

  static const HigTypographyScale standard1x = HigTypographyScale(1.0);
  static const HigTypographyScale large135x = HigTypographyScale(1.35);
  static const HigTypographyScale ax2x = HigTypographyScale(2.0);
  static const HigTypographyScale ax3x = HigTypographyScale(3.0);

  static const List<_FontAnchorRow> _anchorTable = <_FontAnchorRow>[
    _FontAnchorRow(10.0, 10.0, 13.5, 19.0, 24.0),
    _FontAnchorRow(11.0, 11.0, 14.8, 21.0, 26.0),
    _FontAnchorRow(12.0, 12.0, 16.2, 23.0, 28.0),
    _FontAnchorRow(13.0, 13.0, 17.6, 25.0, 31.0),
    _FontAnchorRow(14.0, 14.0, 19.0, 26.0, 32.0),
    _FontAnchorRow(15.0, 15.0, 20.2, 28.0, 33.5),
    _FontAnchorRow(16.0, 16.0, 21.6, 30.0, 35.0),
    _FontAnchorRow(18.0, 18.0, 24.5, 34.0, 42.0),
    _FontAnchorRow(20.0, 20.0, 27.0, 38.0, 46.0),
    _FontAnchorRow(22.0, 22.0, 29.5, 41.0, 49.0),
    _FontAnchorRow(24.0, 24.0, 32.0, 44.0, 52.0),
    _FontAnchorRow(28.0, 28.0, 36.0, 48.0, 56.0),
  ];

  final double scaleFactor;

  bool get isExpandedAccessibilityLayout =>
      scaleFactor >= expandedLayoutThreshold;

  @override
  @Deprecated('Use scale(fontSize) instead for nonlinear HIG AX5 scaling.')
  double get textScaleFactor => scaleFactor;

  @override
  double scale(double fontSize) {
    final double clampedBase =
        fontSize < minBodyFloorPt ? minBodyFloorPt : fontSize;
    return _evaluateCurve(clampedBase, scaleFactor);
  }

  double scaleFinancialCents(double baseCentsFontSize) {
    final double clampedCents =
        baseCentsFontSize < minCentsFloorPt ? minCentsFloorPt : baseCentsFontSize;
    return scale(clampedCents);
  }

  @override
  TextScaler clamp({
    double minScaleFactor = 1.0,
    double maxScaleFactor = 3.0,
  }) {
    final double low = minScaleFactor < HigTypographyScale.minScaleFactor
        ? HigTypographyScale.minScaleFactor
        : minScaleFactor;
    final double high = maxScaleFactor > HigTypographyScale.maxScaleFactor
        ? HigTypographyScale.maxScaleFactor
        : maxScaleFactor;
    return HigTypographyScale(scaleFactor.clamp(low, high));
  }

  static double _evaluateCurve(double basePt, double factor) {
    if (basePt <= _anchorTable.first.basePt) {
      return _interpolateAcrossScale(_anchorTable.first, factor);
    }
    if (basePt >= _anchorTable.last.basePt) {
      final double topAtScale =
          _interpolateAcrossScale(_anchorTable.last, factor);
      if (basePt == _anchorTable.last.basePt) {
        return topAtScale;
      }
      final double topMultiplier = topAtScale / _anchorTable.last.basePt;
      return basePt * topMultiplier;
    }

    for (int i = 0; i < _anchorTable.length - 1; i++) {
      final _FontAnchorRow lower = _anchorTable[i];
      final _FontAnchorRow upper = _anchorTable[i + 1];
      if (basePt >= lower.basePt && basePt <= upper.basePt) {
        final double t =
            (basePt - lower.basePt) / (upper.basePt - lower.basePt);
        final double vLow = _interpolateAcrossScale(lower, factor);
        final double vHigh = _interpolateAcrossScale(upper, factor);
        return vLow + (vHigh - vLow) * t;
      }
    }
    return basePt * factor;
  }

  static double _interpolateAcrossScale(_FontAnchorRow row, double factor) {
    if (factor <= 1.0) {
      return row.at1x;
    }
    if (factor <= 1.35) {
      final double t = (factor - 1.0) / (1.35 - 1.0);
      return row.at1x + (row.at135x - row.at1x) * t;
    }
    if (factor <= 2.0) {
      final double t = (factor - 1.35) / (2.0 - 1.35);
      return row.at135x + (row.at2x - row.at135x) * t;
    }
    final double clamped = factor > 3.0 ? 3.0 : factor;
    final double t = (clamped - 2.0) / (3.0 - 2.0);
    return row.at2x + (row.at3x - row.at2x) * t;
  }

  @override
  List<Object?> get props => <Object?>[scaleFactor];
}

class _FontAnchorRow {
  const _FontAnchorRow(
    this.basePt,
    this.at1x,
    this.at135x,
    this.at2x,
    this.at3x,
  );

  final double basePt;
  final double at1x;
  final double at135x;
  final double at2x;
  final double at3x;
}

/// 等宽表格数字与标准字阶排版样式构建器（强制 100% 不透明与 `tabularFigures`）。
@immutable
class HigTextStyles {
  const HigTextStyles();

  static const List<FontFeature> tabularFigureFeatures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  TextStyle heroNetWorthInteger({required Color color}) => TextStyle(
        fontSize: 28.0,
        fontWeight: FontWeight.w700,
        height: 1.18,
        color: color,
        fontFeatures: tabularFigureFeatures,
      );

  TextStyle pageTitleH2({required Color color}) => TextStyle(
        fontSize: 22.0,
        fontWeight: FontWeight.w700,
        height: 1.24,
        color: color,
      );

  TextStyle sectionTitle({required Color color}) => TextStyle(
        fontSize: 18.0,
        fontWeight: FontWeight.w600,
        height: 1.28,
        color: color,
      );

  TextStyle cardTitle({required Color color}) => TextStyle(
        fontSize: 16.0,
        fontWeight: FontWeight.w600,
        height: 1.32,
        color: color,
      );

  TextStyle listMoneyInteger({required Color color}) => TextStyle(
        fontSize: 15.0,
        fontWeight: FontWeight.w600,
        height: 1.28,
        color: color,
        fontFeatures: tabularFigureFeatures,
      );

  TextStyle listMoneyCents({required Color color}) => TextStyle(
        fontSize: 11.0,
        fontWeight: FontWeight.w600,
        height: 1.28,
        color: color,
        fontFeatures: tabularFigureFeatures,
      );

  TextStyle bodyPrimary({required Color color}) => TextStyle(
        fontSize: 14.0,
        fontWeight: FontWeight.w400,
        height: 1.40,
        color: color,
      );

  TextStyle badgeMicroFloor({required Color color}) => TextStyle(
        fontSize: 10.0,
        fontWeight: FontWeight.w600,
        height: 1.25,
        color: color,
      );
}

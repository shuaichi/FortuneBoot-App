import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/features/stats_insights/data/stats_card_catalog.dart';
import 'package:fortuneboot/features/stats_insights/data/stats_insights_models_and_service.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 从 `FortuneSemanticTheme` 十张已注册语义色卡提取图表调色板（100% 源自 58 色白名单，自动适配 Mode A~D × 亮暗双主题）。
List<Color> resolveInsights58ChartPalette(FortuneSemanticTheme semantic) {
  return <Color>[
    semantic.focusBlue.foreground,
    semantic.orderIndigo.foreground,
    semantic.systemSuccessTeal.foreground,
    semantic.pendingAmber.foreground,
    semantic.transferPurple.foreground,
    semantic.positiveInflow.foreground,
    semantic.negativeOutflow.foreground,
    semantic.editingSlate.foreground,
  ];
}

/// 饼图切片视图入参。
@immutable
class DonutSliceSpec {
  const DonutSliceSpec({
    required this.label,
    required this.rawRatio,
    required this.color,
  });

  final String label;
  final double rawRatio;
  final Color color;
}

/// 纯 Flutter `CustomPainter` 环形饼图组件（零第三方依赖，开启 `hideAmounts` 时强制均分扇区 `1/N` 消除视觉比例侧信道泄漏）。
class InsightsDonutChart extends StatelessWidget {
  const InsightsDonutChart({
    required this.title,
    required this.slices,
    this.size = 136.0,
    this.onSliceTap,
    super.key,
  });

  final String title;
  final List<DonutSliceSpec> slices;
  final double size;
  final ValueChanged<int>? onSliceTap;

  /// 计算经 `AmountPrivacyMasker` 脱敏后的扇区绘制权重（红字退款冲销净额 `<= 0` 自动钳制为 `0.0`，开启 `hideAmounts` 时强制均分 `1/N`）。
  static List<double> resolveEffectiveSliceRatios({
    required List<DonutSliceSpec> slices,
    required AmountPrivacyMasker masker,
  }) {
    if (slices.isEmpty) {
      return const <double>[];
    }
    return slices
        .map((DonutSliceSpec s) {
          final double safeRaw =
              s.rawRatio.isFinite ? s.rawRatio.clamp(0.0, 1.0) : 0.0;
          return masker.neutralizeShareRatio(
            safeRaw,
            itemCount: slices.length,
            equalShareWhenHidden: true,
          );
        })
        .toList(growable: false);
  }

  /// 极坐标命中检测：根据环形图局部点击坐标定位命中的扇区下标（未命中圆环或无正扇区时返回 `null`）。
  static int? resolveTappedSliceIndex({
    required Offset localPosition,
    required Size size,
    required List<double> effectiveRatios,
  }) {
    if (effectiveRatios.isEmpty) {
      return null;
    }
    final double sum =
        effectiveRatios.fold<double>(0.0, (double a, double b) => a + b);
    if (sum <= 0.000001) {
      return null;
    }
    final Offset center = Offset(size.width / 2.0, size.height / 2.0);
    final double dx = localPosition.dx - center.dx;
    final double dy = localPosition.dy - center.dy;
    final double dist = math.sqrt(dx * dx + dy * dy);
    final double outerRadius = math.min(size.width, size.height) / 2.0 + 6.0;
    final double innerHole =
        math.max(0.0, math.min(size.width, size.height) / 2.0 - 34.0);
    if (dist < innerHole || dist > outerRadius) {
      return null;
    }
    double angle = math.atan2(dy, dx) - (-math.pi / 2.0);
    while (angle < 0.0) {
      angle += math.pi * 2.0;
    }
    while (angle >= math.pi * 2.0) {
      angle -= math.pi * 2.0;
    }
    double cursor = 0.0;
    int? lastPositiveIdx;
    for (int i = 0; i < effectiveRatios.length; i++) {
      final double r = effectiveRatios[i];
      if (r <= 0.0) {
        continue;
      }
      lastPositiveIdx = i;
      final double sweep = (r / sum) * math.pi * 2.0;
      if (angle >= cursor && angle < cursor + sweep) {
        return i;
      }
      cursor += sweep;
    }
    return lastPositiveIdx;
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final AmountMaskState maskState = context.watch<AmountMaskCubit>().state;
    final AmountPrivacyMasker masker = maskState.masker;
    final bool hideAmounts = maskState.hideAmounts;

    final List<double> effectiveRatios = resolveEffectiveSliceRatios(
      slices: slices,
      masker: masker,
    );

    final String semanticsSummary = slices.isEmpty
        ? context.t('stats_insights.s_79e9dcd2', <String, Object?>{'p0': title})
        : (hideAmounts
            ? context.t('stats_insights.s_634884f9', <String, Object?>{'p0': title, 'p1': slices.length})
            : context.t('stats_insights.s_ad328b4d', <String, Object?>{'p0': title, 'p1': slices.length}));

    Widget chartBox = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _InsightsDonutPainter(
          slices: slices,
          effectiveRatios: effectiveRatios,
          hideAmounts: hideAmounts,
          neutralTrackColor: surfaces.subtleRowSurface,
          neutralHiddenPalette: <Color>[
            surfaces.disabledContainer,
            surfaces.cardDivider,
          ],
          dividerColor: surfaces.cardPrimary,
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(22.0),
            child: Text(
              hideAmounts ? context.t('stats_insights.s_9974ee4b') : context.t('stats_insights.s_217ed7c4', <String, Object?>{'p0': slices.length}),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.0,
                fontWeight: FontWeight.w700,
                color: surfaces.mutedInk,
              ),
            ),
          ),
        ),
      ),
    );

    if (onSliceTap != null && slices.isNotEmpty) {
      chartBox = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (TapUpDetails details) {
          final int? hitIndex = resolveTappedSliceIndex(
            localPosition: details.localPosition,
            size: Size(size, size),
            effectiveRatios: effectiveRatios,
          );
          if (hitIndex != null) {
            onSliceTap!(hitIndex);
          }
        },
        child: chartBox,
      );
    }

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: semanticsSummary,
      child: chartBox,
    );
  }
}

class _InsightsDonutPainter extends CustomPainter {
  const _InsightsDonutPainter({
    required this.slices,
    required this.effectiveRatios,
    required this.hideAmounts,
    required this.neutralTrackColor,
    required this.neutralHiddenPalette,
    required this.dividerColor,
  });

  final List<DonutSliceSpec> slices;
  final List<double> effectiveRatios;
  final bool hideAmounts;
  final Color neutralTrackColor;
  final List<Color> neutralHiddenPalette;
  final Color dividerColor;

  /// 暴露有效绘制权重供 `G-M5-03` 侧信道安全测试直接审计。
  List<double> get debugEffectiveRatios => effectiveRatios;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2.0, size.height / 2.0);
    final double radius = math.min(size.width, size.height) / 2.0 - 10.0;
    if (radius <= 4.0) {
      return;
    }
    final Rect arcRect = Rect.fromCircle(center: center, radius: radius);
    final Paint ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18.0
      ..strokeCap = StrokeCap.butt;

    if (slices.isEmpty || effectiveRatios.isEmpty) {
      ringPaint.color = neutralTrackColor;
      canvas.drawArc(arcRect, 0.0, math.pi * 2.0, false, ringPaint);
      return;
    }

    final double sum =
        effectiveRatios.fold<double>(0.0, (double a, double b) => a + b);
    if (sum <= 0.000001) {
      ringPaint.color = neutralTrackColor;
      canvas.drawArc(arcRect, 0.0, math.pi * 2.0, false, ringPaint);
      return;
    }

    double startAngle = -math.pi / 2.0;
    for (int i = 0; i < slices.length; i++) {
      final double sweep = (effectiveRatios[i] / sum) * math.pi * 2.0;
      if (sweep <= 0.0) {
        continue;
      }
      ringPaint.color = hideAmounts
          ? neutralHiddenPalette[i % neutralHiddenPalette.length]
          : slices[i].color;
      canvas.drawArc(arcRect, startAngle, sweep, false, ringPaint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _InsightsDonutPainter oldDelegate) {
    return oldDelegate.hideAmounts != hideAmounts ||
        oldDelegate.slices != slices ||
        oldDelegate.effectiveRatios != effectiveRatios;
  }
}

/// 纯 Flutter `CustomPainter` 折线趋势图（支持单线或收支双线；`hideAmounts` 开启时强制拉平为中性水平基准线且隐藏纵轴极值数字）。
class InsightsLineTrendChart extends StatelessWidget {
  const InsightsLineTrendChart({
    required this.title,
    required this.primarySeries,
    required this.primaryLabel,
    required this.primaryColor,
    this.secondarySeries = const <FortuneLinePointDto>[],
    this.secondaryLabel,
    this.secondaryColor,
    this.currencyPrefix = '¥',
    this.height = 148.0,
    super.key,
  });

  final String title;
  final List<FortuneLinePointDto> primarySeries;
  final String primaryLabel;
  final Color primaryColor;
  final List<FortuneLinePointDto> secondarySeries;
  final String? secondaryLabel;
  final Color? secondaryColor;
  final String currencyPrefix;
  final double height;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool hideAmounts = context.watch<AmountMaskCubit>().state.hideAmounts;

    DecimalMoney maxVal = DecimalMoney.zero;
    DecimalMoney minVal = DecimalMoney.zero;
    bool seeded = false;
    for (final FortuneLinePointDto p in <FortuneLinePointDto>[
      ...primarySeries,
      ...secondarySeries,
    ]) {
      if (!seeded) {
        maxVal = p.value;
        minVal = p.value;
        seeded = true;
      } else {
        if (p.value.compareTo(maxVal) > 0) {
          maxVal = p.value;
        }
        if (p.value.compareTo(minVal) < 0) {
          minVal = p.value;
        }
      }
    }

    final int pointCount =
        math.max(primarySeries.length, secondarySeries.length);
    final String firstTick = primarySeries.isNotEmpty
        ? primarySeries.first.name
        : (secondarySeries.isNotEmpty ? secondarySeries.first.name : '');
    final String lastTick = primarySeries.isNotEmpty
        ? primarySeries.last.name
        : (secondarySeries.isNotEmpty ? secondarySeries.last.name : '');

    return Semantics(
      container: true,
      label: hideAmounts
          ? context.t('stats_insights.s_f56c00bf', <String, Object?>{'p0': title, 'p1': pointCount})
          : context.t('stats_insights.s_6dc0a6ac', <String, Object?>{'p0': title, 'p1': pointCount}),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 12.0,
            runSpacing: 6.0,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Wrap(
                spacing: 10.0,
                runSpacing: 4.0,
                children: <Widget>[
                  _buildSeriesLegendDot(
                    label: primaryLabel,
                    color: hideAmounts ? surfaces.mutedInk : primaryColor,
                    surfaces: surfaces,
                  ),
                  if (secondaryLabel != null && secondaryColor != null)
                    _buildSeriesLegendDot(
                      label: secondaryLabel!,
                      color: hideAmounts ? surfaces.secondaryInk : secondaryColor!,
                      surfaces: surfaces,
                    ),
                ],
              ),
              if (seeded)
                Wrap(
                  spacing: 6.0,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      context.t('stats_insights.s_ed0c52f0'),
                      style: TextStyle(fontSize: 11.0, color: surfaces.mutedInk),
                    ),
                    SensitiveAmountText(
                      money: maxVal,
                      currencyPrefix: currencyPrefix,
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w600,
                        color: surfaces.secondaryInk,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8.0),
          ExcludeSemantics(
            child: SizedBox(
              height: height,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: surfaces.subtleRowSurface,
                  borderRadius: BorderRadius.circular(10.0),
                  border: Border.all(color: surfaces.cardDivider),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: CustomPaint(
                    painter: _InsightsLineTrendPainter(
                      primaryValues: primarySeries
                          .map((FortuneLinePointDto e) => e.value.value.toDouble())
                          .toList(growable: false),
                      secondaryValues: secondarySeries
                          .map((FortuneLinePointDto e) => e.value.value.toDouble())
                          .toList(growable: false),
                      hideAmounts: hideAmounts,
                      primaryColor:
                          hideAmounts ? surfaces.mutedInk : primaryColor,
                      secondaryColor: hideAmounts
                          ? surfaces.disabledForeground
                          : (secondaryColor ?? primaryColor),
                      gridLineColor: surfaces.cardDivider,
                      minValue: minVal.value.toDouble(),
                      maxValue: maxVal.value.toDouble(),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (firstTick.isNotEmpty || lastTick.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4.0),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8.0,
              children: <Widget>[
                Text(
                  firstTick,
                  style: TextStyle(fontSize: 11.0, color: surfaces.mutedInk),
                ),
                if (lastTick != firstTick)
                  Text(
                    lastTick,
                    style: TextStyle(fontSize: 11.0, color: surfaces.mutedInk),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSeriesLegendDot({
    required String label,
    required Color color,
    required FortuneSurfacePalette surfaces,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          width: 10.0,
          height: 10.0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: 5.0),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.0,
            fontWeight: FontWeight.w600,
            color: surfaces.secondaryInk,
          ),
        ),
      ],
    );
  }
}

class _InsightsLineTrendPainter extends CustomPainter {
  const _InsightsLineTrendPainter({
    required this.primaryValues,
    required this.secondaryValues,
    required this.hideAmounts,
    required this.primaryColor,
    required this.secondaryColor,
    required this.gridLineColor,
    required this.minValue,
    required this.maxValue,
  });

  final List<double> primaryValues;
  final List<double> secondaryValues;
  final bool hideAmounts;
  final Color primaryColor;
  final Color secondaryColor;
  final Color gridLineColor;
  final double minValue;
  final double maxValue;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint gridPaint = Paint()
      ..color = gridLineColor
      ..strokeWidth = 1.0;

    for (int i = 0; i <= 2; i++) {
      final double y = size.height * (i / 2.0);
      canvas.drawLine(Offset(0.0, y), Offset(size.width, y), gridPaint);
    }

    _drawSeries(
      canvas: canvas,
      size: size,
      values: primaryValues,
      color: primaryColor,
      hiddenYRatio: 0.48,
    );
    if (secondaryValues.isNotEmpty) {
      _drawSeries(
        canvas: canvas,
        size: size,
        values: secondaryValues,
        color: secondaryColor,
        hiddenYRatio: 0.56,
      );
    }
  }

  void _drawSeries({
    required Canvas canvas,
    required Size size,
    required List<double> values,
    required Color color,
    required double hiddenYRatio,
  }) {
    if (values.isEmpty) {
      return;
    }
    final Paint linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final Paint dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final double span = maxValue - minValue;
    final Path path = Path();
    for (int i = 0; i < values.length; i++) {
      final double x = values.length == 1
          ? size.width / 2.0
          : (i / (values.length - 1)) * size.width;
      final double y = hideAmounts
          ? (size.height * hiddenYRatio)
          : (span.abs() < 0.000001
              ? size.height * 0.5
              : size.height -
                  ((values[i] - minValue) / span).clamp(0.0, 1.0) *
                      (size.height - 8.0) -
                  4.0);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 3.0, dotPaint);
    }
    if (values.length > 1) {
      canvas.drawPath(path, linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _InsightsLineTrendPainter oldDelegate) {
    return oldDelegate.hideAmounts != hideAmounts ||
        oldDelegate.primaryValues != primaryValues ||
        oldDelegate.secondaryValues != secondaryValues;
  }
}

/// `>= 44×44pt` 无障碍可交互排行榜穿透行（支持分类、标签、交易对象、成员、账户、账单类型与大额单笔一键穿透主流水）。
///
/// 【工程约束 / 防误报】
/// 1. 开启 `hideAmounts` 时：金额遮蔽为 `¥ ••••`，百分比遮蔽为 `••%`，进度条宽度经 `neutralizeShareRatio` 强制归零（`0.0`），杜绝通过条长反推金额大小；
/// 2. 在 `360pt × 3.0x` 大字号无障碍缩放态下自动折行排布，保证 `0` `RenderFlex` 横向溢出且触控热区恒 `>= 48pt`。
class InsightsPenetrationBarRow extends StatelessWidget {
  const InsightsPenetrationBarRow({
    required this.label,
    required this.amount,
    required this.rawRatio,
    required this.accentColor,
    this.percent,
    this.subtitle,
    this.childCountBadgeText,
    this.currencyPrefix = '¥',
    this.onPenetrateTap,
    this.rowKey,
    super.key,
  });

  final String label;
  final DecimalMoney amount;
  final Decimal? percent;
  final double rawRatio;
  final Color accentColor;
  final String? subtitle;
  final String? childCountBadgeText;
  final String currencyPrefix;
  final VoidCallback? onPenetrateTap;
  final Key? rowKey;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final AmountMaskState maskState = context.watch<AmountMaskCubit>().state;
    final double effectiveBarRatio =
        maskState.masker.neutralizeShareRatio(rawRatio);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Material(
        color: surfaces.subtleRowSurface,
        borderRadius: BorderRadius.circular(12.0),
        child: InkWell(
          key: rowKey,
          borderRadius: BorderRadius.circular(12.0),
          onTap: onPenetrateTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: 48.0,
              minHeight: 48.0,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: surfaces.cardDivider),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 10.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8.0,
                      runSpacing: 4.0,
                      children: <Widget>[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            SizedBox(
                              width: 10.0,
                              height: 10.0,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: maskState.hideAmounts
                                      ? surfaces.disabledForeground
                                      : accentColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8.0),
                            Flexible(
                              child: Text(
                                label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.0,
                                  fontWeight: FontWeight.w700,
                                  color: surfaces.primaryInk,
                                ),
                              ),
                            ),
                            if (childCountBadgeText != null &&
                                childCountBadgeText!.trim().isNotEmpty) ...<Widget>[
                              const SizedBox(width: 6.0),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: semantic.focusBlue.tintSurface,
                                  borderRadius: BorderRadius.circular(8.0),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6.0,
                                    vertical: 2.0,
                                  ),
                                  child: Text(
                                    childCountBadgeText!,
                                    style: TextStyle(
                                      fontSize: 11.0,
                                      fontWeight: FontWeight.w600,
                                      color: semantic.focusBlue.foreground,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Wrap(
                          spacing: 6.0,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            SensitiveAmountText(
                              money: amount,
                              currencyPrefix: currencyPrefix,
                              style: TextStyle(
                                fontSize: 13.0,
                                fontWeight: FontWeight.w700,
                                color: surfaces.primaryInk,
                              ),
                            ),
                            if (percent != null)
                              SensitivePercentageText(
                                percent: percent!,
                                style: TextStyle(
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w600,
                                  color: surfaces.mutedInk,
                                ),
                              ),
                            if (onPenetrateTap != null)
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18.0,
                                color: surfaces.mutedInk,
                              ),
                          ],
                        ),
                      ],
                    ),
                    if (subtitle != null && subtitle!.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 3.0),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 11.0,
                          color: surfaces.mutedInk,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6.0),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4.0),
                      child: SizedBox(
                        height: 6.0,
                        child: ColoredBox(
                          color: surfaces.insetSurface,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: effectiveBarRatio,
                              child: ColoredBox(color: accentColor),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// View 6.1 顶部 `53×7` / `54×7` 年度真 365/366 天热力全景像素条与 5 阶脱敏图例（对齐《卷 B-02 §6.1》与门禁 `G-M5-03`）。
///
/// 【工程约束 / 防误报】
/// 1. 顶部 `53×7 / 54×7` 像素网格尺寸小于 `44×44pt`，必须严格包裹 `ExcludeSemantics` 且不绑任何微型 `GestureDetector`，
///    所有无障碍键盘/读屏与触控点选统一由下方 `>= 44×44pt` 日级热力网格承接；
/// 2. 开启 `hideAmounts` 时：全部 `365/366` 格经 `masker.neutralizeHeatmapIntensity` 统一归零为同一中性底色，
///    且下方图例隐藏所有阶梯阈值金额（不暴露最大日消费额或四分位区间）！
class PanoramicAnnualHeatmapStrip extends StatelessWidget {
  const PanoramicAnnualHeatmapStrip({
    required this.gridSpec,
    required this.activeSemanticCard,
    this.currencyPrefix = '¥',
    this.selectedIsoDate,
    this.onSelectDateTap,
    super.key,
  });

  final AnnualIsoHeatmapGridSpec gridSpec;
  final SemanticColorCard activeSemanticCard;
  final String currencyPrefix;
  final String? selectedIsoDate;
  final ValueChanged<String>? onSelectDateTap;

  /// 将全景热力图内点按坐标解析为对应的年度有效日期 `YYYY-MM-DD`。
  String? resolveTappedIsoDate({
    required Offset localPosition,
    required Size outerBoxSize,
  }) {
    const double pad = 8.0;
    final double innerW = math.max(1.0, outerBoxSize.width - pad * 2.0);
    final double innerH = math.max(1.0, outerBoxSize.height - pad * 2.0);
    final double dx = localPosition.dx - pad;
    final double dy = localPosition.dy - pad;
    if (dx < -4.0 || dy < -4.0 || dx > innerW + 4.0 || dy > innerH + 4.0) {
      return null;
    }
    final int cols = math.max(1, gridSpec.weekColumns);
    const int rows = 7;
    const double gap = 1.4;
    final double cellW = math.max(1.5, (innerW - (cols - 1) * gap) / cols);
    final double cellH = math.max(1.5, (innerH - (rows - 1) * gap) / rows);
    final int col = (dx / (cellW + gap)).floor().clamp(0, cols - 1);
    final int row = (dy / (cellH + gap)).floor().clamp(0, rows - 1);
    for (final AnnualHeatmapSlotSpec slot in gridSpec.slots) {
      if (!slot.isPaddingSlot &&
          slot.weekColumnIndex == col &&
          slot.weekdayRowIndex == row &&
          slot.isoDateText != null) {
        return slot.isoDateText;
      }
    }
    return null;
  }

  static Color resolveBucketColor({
    required int effectiveBucket,
    required SemanticColorCard activeCard,
    required FortuneSurfacePalette surfaces,
  }) {
    return switch (effectiveBucket) {
      0 => surfaces.subtleRowSurface,
      1 => activeCard.tintSurface,
      2 => activeCard.foreground.withValues(alpha: 0.34),
      3 => activeCard.foreground.withValues(alpha: 0.64),
      _ => activeCard.foreground,
    };
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final AmountMaskState maskState = context.watch<AmountMaskCubit>().state;
    final AmountPrivacyMasker masker = maskState.masker;
    final bool hideAmounts = maskState.hideAmounts;

    final List<Color> bucketPalette = List<Color>.generate(
      5,
      (int b) => resolveBucketColor(
        effectiveBucket: masker.neutralizeHeatmapIntensity(b),
        activeCard: activeSemanticCard,
        surfaces: surfaces,
      ),
      growable: false,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ExcludeSemantics(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double boxW = constraints.maxWidth.isFinite
                  ? constraints.maxWidth
                  : 320.0;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: onSelectDateTap == null
                    ? null
                    : (TapUpDetails details) {
                        final String? iso = resolveTappedIsoDate(
                          localPosition: details.localPosition,
                          outerBoxSize: Size(boxW, 86.0),
                        );
                        if (iso != null) {
                          onSelectDateTap!(iso);
                        }
                      },
                child: SizedBox(
                  key: const ValueKey<String>('heatmap_panoramic_strip'),
                  height: 86.0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: surfaces.insetSurface,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(color: surfaces.cardDivider),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: CustomPaint(
                        painter: _AnnualHeatmapPanoramicPainter(
                          gridSpec: gridSpec,
                          masker: masker,
                          bucketPalette: bucketPalette,
                          paddingSlotColor: surfaces.cardPrimary,
                          selectedIsoDate: selectedIsoDate,
                          selectedStrokeColor: semantic.focusBlue.foreground,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8.0),
        Wrap(
          key: const ValueKey<String>('heatmap_intensity_legend'),
          spacing: 8.0,
          runSpacing: 6.0,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              context.t('stats_insights.s_0b616bac', <String, Object?>{'p0': gridSpec.year, 'p1': gridSpec.daysInYear}),
              style: TextStyle(
                fontSize: 11.0,
                fontWeight: FontWeight.w600,
                color: surfaces.secondaryInk,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  context.t('stats_insights.s_1638d14b'),
                  style: TextStyle(fontSize: 11.0, color: surfaces.mutedInk),
                ),
                const SizedBox(width: 4.0),
                for (int b = 0; b <= 4; b++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2.0),
                    child: SizedBox(
                      key: ValueKey<String>('heatmap_legend_swatch_$b'),
                      width: 12.0,
                      height: 12.0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: bucketPalette[b],
                          borderRadius: BorderRadius.circular(3.0),
                          border: Border.all(color: surfaces.cardDivider),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(width: 4.0),
                Text(
                  context.t('stats_insights.s_29b75591'),
                  style: TextStyle(fontSize: 11.0, color: surfaces.mutedInk),
                ),
              ],
            ),
            if (hideAmounts)
              Text(
                context.t('stats_insights.s_ab56c5c1', <String, Object?>{'p0': currencyPrefix, 'p1': AmountPrivacyMasker.maskedToken}),
                key: const ValueKey<String>('heatmap_legend_threshold_label'),
                style: TextStyle(fontSize: 11.0, color: surfaces.mutedInk),
              )
            else
              Wrap(
                key: const ValueKey<String>('heatmap_legend_threshold_label'),
                spacing: 4.0,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    context.t('stats_insights.s_0e2ec920'),
                    style: TextStyle(fontSize: 11.0, color: surfaces.mutedInk),
                  ),
                  SensitiveAmountText(
                    money: gridSpec.maxDailyAmount,
                    currencyPrefix: currencyPrefix,
                    style: TextStyle(
                      fontSize: 11.0,
                      fontWeight: FontWeight.w600,
                      color: surfaces.secondaryInk,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class _AnnualHeatmapPanoramicPainter extends CustomPainter {
  const _AnnualHeatmapPanoramicPainter({
    required this.gridSpec,
    required this.masker,
    required this.bucketPalette,
    required this.paddingSlotColor,
    this.selectedIsoDate,
    this.selectedStrokeColor,
  });

  final AnnualIsoHeatmapGridSpec gridSpec;
  final AmountPrivacyMasker masker;
  final List<Color> bucketPalette;
  final Color paddingSlotColor;
  final String? selectedIsoDate;
  final Color? selectedStrokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final int cols = math.max(1, gridSpec.weekColumns);
    const int rows = 7;
    const double gap = 1.4;
    final double cellW = math.max(1.5, (size.width - (cols - 1) * gap) / cols);
    final double cellH = math.max(1.5, (size.height - (rows - 1) * gap) / rows);
    final Paint cellPaint = Paint()..style = PaintingStyle.fill;

    for (final AnnualHeatmapSlotSpec slot in gridSpec.slots) {
      if (slot.isPaddingSlot) {
        continue;
      }
      final int effBucket =
          masker.neutralizeHeatmapIntensity(slot.rawIntensityBucket);
      cellPaint.color = bucketPalette[effBucket.clamp(0, 4)];
      final double left = slot.weekColumnIndex * (cellW + gap);
      final double top = slot.weekdayRowIndex * (cellH + gap);
      final RRect rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, cellW, cellH),
        const Radius.circular(1.5),
      );
      canvas.drawRRect(rrect, cellPaint);
      if (selectedIsoDate != null &&
          slot.isoDateText == selectedIsoDate &&
          selectedStrokeColor != null) {
        final Paint ringPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = selectedStrokeColor!;
        canvas.drawRRect(rrect.inflate(0.6), ringPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AnnualHeatmapPanoramicPainter oldDelegate) {
    return oldDelegate.gridSpec != gridSpec ||
        oldDelegate.masker != masker ||
        oldDelegate.bucketPalette != bucketPalette ||
        oldDelegate.selectedIsoDate != selectedIsoDate;
  }
}

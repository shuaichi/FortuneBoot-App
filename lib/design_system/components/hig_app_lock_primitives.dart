import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:fortuneboot/core/storage/app_lock_migration_gate.dart';
import 'package:fortuneboot/design_system/components/hig_touch_targets.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/typography/balanced_cjk_label.dart';
import 'package:fortuneboot/design_system/typography/hig_typography_scale.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// `σ = 18` 全屏高斯毛玻璃安全防窥底板原语（对齐《卷 B-02 §3.4》与《卷 C-01 §4.4 图 3》）。
///
/// 【工程约束 / 防误报】所有前景与遮罩底色 100% 派生自 `FortuneSemanticTheme` 58 色注册白名单令牌，
/// 严禁引入 `Colors.*` 或未注册 HEX。
class HigFrostedSecurityBackdrop extends StatelessWidget {
  const HigFrostedSecurityBackdrop({
    required this.child,
    super.key,
    this.backdropFilterKey,
    this.sigma = requiredBlurSigma,
    this.scrimAlpha = 0.88,
  });

  static const double requiredBlurSigma = 18.0;

  final Widget child;
  final Key? backdropFilterKey;
  final double sigma;
  final double scrimAlpha;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return ClipRect(
      child: BackdropFilter(
        key: backdropFilterKey,
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: surfaces.groupedCanvas.withValues(alpha: scrimAlpha),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// 12 键 `>= 48x48pt` `6~12` 位可变长 PIN 盲操键盘 + 显式确认键（共 12 + 1 枚合规触控键）。
class HigVariablePinKeypad extends StatelessWidget {
  const HigVariablePinKeypad({
    required this.enteredLength,
    required this.onDigitTap,
    required this.onBackspaceTap,
    required this.onConfirmTap,
    super.key,
    this.expectedPinLength,
    this.showBiometricSlot = true,
    this.biometricEnabled = false,
    this.onBiometricTap,
    this.confirmLabel = '确认解锁',
    this.enabled = true,
  });

  static const List<List<String>> _digitRows = <List<String>>[
    <String>['1', '2', '3'],
    <String>['4', '5', '6'],
    <String>['7', '8', '9'],
  ];

  final int enteredLength;
  final int? expectedPinLength;
  final ValueChanged<String> onDigitTap;
  final VoidCallback onBackspaceTap;
  final VoidCallback onConfirmTap;
  final bool showBiometricSlot;
  final bool biometricEnabled;
  final VoidCallback? onBiometricTap;
  final String confirmLabel;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool isEn = context.isEn;
    final String resolvedConfirmLabel = (isEn && confirmLabel == '确认解锁')
        ? 'Unlock'
        : confirmLabel;
    final int dotSlots = expectedPinLength ??
        (enteredLength > 6 ? enteredLength.clamp(6, 12) : 6);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // PIN 掩码圆点进度指示条（零明文回显）
        Semantics(
          label: context.tr('已输入 $enteredLength 位 PIN', '$enteredLength PIN digits entered'),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 10.0,
            runSpacing: 8.0,
            children: List<Widget>.generate(dotSlots, (int idx) {
              final bool filled = idx < enteredLength;
              return Container(
                width: 12.0,
                height: 12.0,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: filled
                      ? semantic.focusBlue.solidFill
                      : surfaces.insetSurface,
                  border: Border.all(
                    color: filled
                        ? semantic.focusBlue.solidFill
                        : surfaces.inputBorder,
                    width: 1.5,
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 16.0),
        for (final List<String> row in _digitRows) ...<Widget>[
          Row(
            children: <Widget>[
              for (int i = 0; i < row.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 8.0),
                Expanded(
                  child: _PinPadKeyButton(
                    keyId: 'applock_pin_key_${row[i]}',
                    label: row[i],
                    semanticsLabel: context.tr('PIN 数字 ${row[i]}', 'PIN digit ${row[i]}'),
                    onTap: enabled ? () => onDigitTap(row[i]) : null,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8.0),
        ],
        // 第 4 行：生物识别键（第 10 键）、数字 0（第 11 键）、退格键（第 12 键）
        Row(
          children: <Widget>[
            Expanded(
              child: showBiometricSlot
                  ? _PinPadIconButton(
                      keyId: 'applock_pin_key_biometric',
                      icon: Icons.fingerprint_rounded,
                      semanticsLabel: biometricEnabled
                          ? context.tr('生物识别解锁', 'Biometric unlock')
                          : context.tr('生物识别未启用', 'Biometrics disabled'),
                      highlighted: biometricEnabled,
                      onTap: enabled ? onBiometricTap : null,
                    )
                  : _PinPadIconButton(
                      keyId: 'applock_pin_key_biometric',
                      icon: Icons.lock_outline_rounded,
                      semanticsLabel: context.tr('新设 PIN 模式禁用生物识别', 'Biometrics disabled during PIN setup'),
                      highlighted: false,
                      onTap: null,
                    ),
            ),
            const SizedBox(width: 8.0),
            Expanded(
              child: _PinPadKeyButton(
                keyId: 'applock_pin_key_0',
                label: '0',
                semanticsLabel: context.tr('PIN 数字 0', 'PIN digit 0'),
                onTap: enabled ? () => onDigitTap('0') : null,
              ),
            ),
            const SizedBox(width: 8.0),
            Expanded(
              child: _PinPadKeyButton(
                keyId: 'applock_pin_key_backspace',
                label: '⌫',
                semanticsLabel: context.tr('删除上一位 PIN', 'Delete previous PIN digit'),
                onTap: enabled ? onBackspaceTap : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10.0),
        // 显式第 13 键：>= 48x48pt【确认解锁 / 确认新 PIN】
        HigTouchTarget(
          key: const ValueKey<String>('applock_pin_key_confirm'),
          minWidth: HigTouchTargets.minBlindControlDimension,
          minHeight: HigTouchTargets.minBlindControlDimension,
          semanticsLabel: resolvedConfirmLabel,
          onTap: enabled ? onConfirmTap : null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: enabled
                  ? semantic.focusBlue.solidFill
                  : surfaces.disabledContainer,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 10.0,
              ),
              child: Center(
                child: BalancedCjkLabel(
                  resolvedConfirmLabel,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: enabled
                        ? semantic.focusBlue.onSolidForeground
                        : surfaces.disabledForeground,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PinPadKeyButton extends StatelessWidget {
  const _PinPadKeyButton({
    required this.keyId,
    required this.label,
    required this.semanticsLabel,
    required this.onTap,
  });

  final String keyId;
  final String label;
  final String semanticsLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool active = onTap != null;

    return HigTouchTarget(
      key: ValueKey<String>(keyId),
      minWidth: HigTouchTargets.minBlindControlDimension,
      minHeight: HigTouchTargets.minBlindControlDimension,
      semanticsLabel: semanticsLabel,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: active ? surfaces.keypadKeySurface : surfaces.disabledContainer,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: surfaces.cardDivider),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10.0),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 18.0,
                fontWeight: FontWeight.w700,
                color: active ? surfaces.primaryInk : surfaces.disabledForeground,
                fontFeatures: HigTextStyles.tabularFigureFeatures,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinPadIconButton extends StatelessWidget {
  const _PinPadIconButton({
    required this.keyId,
    required this.icon,
    required this.semanticsLabel,
    required this.highlighted,
    required this.onTap,
  });

  final String keyId;
  final IconData icon;
  final String semanticsLabel;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return HigTouchTarget(
      key: ValueKey<String>(keyId),
      minWidth: HigTouchTargets.minBlindControlDimension,
      minHeight: HigTouchTargets.minBlindControlDimension,
      semanticsLabel: semanticsLabel,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: highlighted
              ? semantic.focusBlue.tintSurface
              : surfaces.insetSurface,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: surfaces.cardDivider),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10.0),
          child: Center(
            child: Icon(
              icon,
              size: 22.0,
              color: highlighted
                  ? semantic.focusBlue.foreground
                  : surfaces.mutedInk,
            ),
          ),
        ),
      ),
    );
  }
}

/// 旧版 `method == pattern` 一次性纯离线 `3x3` 九宫格解锁画布（9 个独立节点均 `>= 48x48pt`）。
///
/// 同时支持连续滑动手势（`onPanStart / onPanUpdate / onPanEnd`）与无障碍/键盘逐点点选 +【验证手势】提交。
class HigOfflinePatternGrid extends StatefulWidget {
  const HigOfflinePatternGrid({
    required this.onPatternCompleted,
    super.key,
    this.enabled = true,
    this.hasError = false,
  });

  final ValueChanged<PatternPathResolution> onPatternCompleted;
  final bool enabled;
  final bool hasError;

  @override
  State<HigOfflinePatternGrid> createState() => _HigOfflinePatternGridState();
}

class _HigOfflinePatternGridState extends State<HigOfflinePatternGrid> {
  List<int> _directPath = const <int>[];
  List<int> _canonicalPath = const <int>[];
  Offset? _dragPosition;

  void _appendNode(int node) {
    if (!widget.enabled || _canonicalPath.contains(node)) {
      return;
    }
    final PatternPathResolution next = LegacyPatternPathResolver.resolve(
      selectedPath: _directPath,
      endpoint: node,
    );
    setState(() {
      _directPath = next.directPath;
      _canonicalPath = next.traditionalCanonicalPath;
    });
  }

  void _resetSelection() {
    setState(() {
      _directPath = const <int>[];
      _canonicalPath = const <int>[];
      _dragPosition = null;
    });
  }

  void _submitCurrentPath() {
    if (!widget.enabled) {
      return;
    }
    if (_canonicalPath.length >= 4) {
      final PatternPathResolution res = PatternPathResolution(
        directPath: _directPath,
        traditionalCanonicalPath: _canonicalPath,
      );
      _resetSelection();
      widget.onPatternCompleted(res);
      return;
    }
    setState(() => _dragPosition = null);
  }

  void _hitTestAt(Offset localOffset, double side) {
    final double cell = side / 3.0;
    for (int node = 0; node < 9; node++) {
      final Offset center = _nodeCenter(node, side);
      if ((localOffset - center).distance <= cell * 0.34) {
        _appendNode(node);
        break;
      }
    }
  }

  static Offset _nodeCenter(int node, double side) {
    final double cell = side / 3.0;
    return Offset(cell * ((node % 3) + 0.5), cell * ((node ~/ 3) + 0.5));
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final Color activeColor = widget.hasError
        ? semantic.dangerCrimson.foreground
        : semantic.focusBlue.foreground;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: 216.0,
              maxWidth: 252.0,
              minHeight: 216.0,
              maxHeight: 252.0,
            ),
            child: AspectRatio(
              aspectRatio: 1.0,
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final double side = constraints.maxWidth;
                  final double cell = side / 3.0;
                  return GestureDetector(
                    key: const ValueKey<String>('applock_pattern_canvas'),
                    behavior: HitTestBehavior.opaque,
                    onPanStart: widget.enabled
                        ? (DragStartDetails d) {
                            _resetSelection();
                            _hitTestAt(d.localPosition, side);
                          }
                        : null,
                    onPanUpdate: widget.enabled
                        ? (DragUpdateDetails d) {
                            setState(() => _dragPosition = d.localPosition);
                            _hitTestAt(d.localPosition, side);
                          }
                        : null,
                    onPanEnd: widget.enabled ? (_) => _submitCurrentPath() : null,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: surfaces.insetSurface,
                        borderRadius: BorderRadius.circular(16.0),
                        border: Border.all(color: surfaces.cardDivider),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          CustomPaint(
                            painter: _HigPatternPathPainter(
                              canonicalPath: _canonicalPath,
                              dragPosition: _dragPosition,
                              activeColor: activeColor,
                              idleBorderColor: surfaces.inputBorder,
                              nodeFillColor: surfaces.cardPrimary,
                            ),
                          ),
                          for (int node = 0; node < 9; node++)
                            Positioned(
                              left: (node % 3) * cell + (cell - 48.0) / 2.0,
                              top: (node ~/ 3) * cell + (cell - 48.0) / 2.0,
                              width: 48.0,
                              height: 48.0,
                              child: HigTouchTarget(
                                key: ValueKey<String>(
                                  'applock_pattern_node_$node',
                                ),
                                minWidth:
                                    HigTouchTargets.minBlindControlDimension,
                                minHeight:
                                    HigTouchTargets.minBlindControlDimension,
                                semanticsLabel: context.isEn
                                    ? 'Pattern node row ${node ~/ 3 + 1} col ${node % 3 + 1}${_canonicalPath.contains(node) ? " selected" : ""}'
                                    : '九宫格节点 ${node ~/ 3 + 1} 行 ${node % 3 + 1} 列${_canonicalPath.contains(node) ? " 已选中" : ""}',
                                onTap: widget.enabled
                                    ? () => _appendNode(node)
                                    : null,
                                child: const SizedBox.expand(),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 10.0),
        Row(
          children: <Widget>[
            Expanded(
              child: HigTouchTarget(
                key: const ValueKey<String>('applock_pattern_clear_btn'),
                minWidth: HigTouchTargets.minBlindControlDimension,
                minHeight: HigTouchTargets.minBlindControlDimension,
                semanticsLabel: context.tr('重绘手势', 'Clear Pattern'),
                onTap: widget.enabled ? _resetSelection : null,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: surfaces.keypadKeySurface,
                    borderRadius: BorderRadius.circular(12.0),
                    border: Border.all(color: surfaces.cardDivider),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10.0,
                      vertical: 10.0,
                    ),
                    child: Center(
                      child: BalancedCjkLabel(
                        context.tr('重绘手势', 'Clear Pattern'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w600,
                          color: surfaces.primaryInk,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8.0),
            Expanded(
              child: HigTouchTarget(
                key: const ValueKey<String>('applock_pattern_submit_btn'),
                minWidth: HigTouchTargets.minBlindControlDimension,
                minHeight: HigTouchTargets.minBlindControlDimension,
                semanticsLabel: context.tr('验证旧手势', 'Verify Pattern'),
                onTap: (widget.enabled && _canonicalPath.length >= 4)
                    ? _submitCurrentPath
                    : null,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: (widget.enabled && _canonicalPath.length >= 4)
                        ? semantic.focusBlue.solidFill
                        : surfaces.disabledContainer,
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10.0,
                      vertical: 10.0,
                    ),
                    child: Center(
                      child: BalancedCjkLabel(
                        context.tr('验证旧手势', 'Verify Pattern'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w700,
                          color: (widget.enabled && _canonicalPath.length >= 4)
                              ? semantic.focusBlue.onSolidForeground
                              : surfaces.disabledForeground,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HigPatternPathPainter extends CustomPainter {
  const _HigPatternPathPainter({
    required this.canonicalPath,
    required this.dragPosition,
    required this.activeColor,
    required this.idleBorderColor,
    required this.nodeFillColor,
  });

  final List<int> canonicalPath;
  final Offset? dragPosition;
  final Color activeColor;
  final Color idleBorderColor;
  final Color nodeFillColor;

  static Offset _center(int node, double side) {
    final double cell = side / 3.0;
    return Offset(cell * ((node % 3) + 0.5), cell * ((node ~/ 3) + 0.5));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double side = size.width;
    final Paint linePaint = Paint()
      ..color = activeColor
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    if (canonicalPath.length >= 2) {
      final Path p = Path();
      final Offset first = _center(canonicalPath.first, side);
      p.moveTo(first.dx, first.dy);
      for (int i = 1; i < canonicalPath.length; i++) {
        final Offset pt = _center(canonicalPath[i], side);
        p.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(p, linePaint);
    }
    if (canonicalPath.isNotEmpty && dragPosition != null) {
      canvas.drawLine(
        _center(canonicalPath.last, side),
        dragPosition!,
        linePaint,
      );
    }

    for (int node = 0; node < 9; node++) {
      final Offset c = _center(node, side);
      final bool selected = canonicalPath.contains(node);
      canvas.drawCircle(
        c,
        14.0,
        Paint()
          ..color = nodeFillColor
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        c,
        14.0,
        Paint()
          ..color = selected ? activeColor : idleBorderColor
          ..strokeWidth = 2.0
          ..style = PaintingStyle.stroke,
      );
      if (selected) {
        canvas.drawCircle(
          c,
          6.0,
          Paint()
            ..color = activeColor
            ..style = PaintingStyle.fill,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HigPatternPathPainter oldDelegate) {
    return oldDelegate.canonicalPath != canonicalPath ||
        oldDelegate.dragPosition != dragPosition ||
        oldDelegate.activeColor != activeColor;
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fortuneboot/core/money/decimal_money.dart';
import 'package:fortuneboot/design_system/components/hig_touch_targets.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/tokens/registered_hex_whitelist.dart';
import 'package:fortuneboot/design_system/typography/balanced_cjk_label.dart';
import 'package:fortuneboot/design_system/typography/hig_typography_scale.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// Apple Pay / iCost 悬浮立体键帽 4 列极速记账数字键盘（`UI-P5` 光学材质与 `90ms` 物理按压回弹升级）。
///
/// - 托盘与键帽分离层次：外层温润微凹浅灰蓝托盘（亮色 `#ECEFF4`，暗色 `#141416`）；
/// - 数字键（`0~9`、`.`）：**零描边悬浮纯白超椭圆键帽**（亮色 `#FFFFFF`，暗色 `#2C2C30` `surface.keypadKeyDark`），
///   配苹果原生键盘标志性 `1.5pt` 微立体落影（`offset: Offset(0, 1.5), blurRadius: 1.5`），`22pt` `FontWeight.w500` 居中排版；
/// - 运算符与功能键（`+`、`−`、`⌫`）：低饱和柔和次级键帽底（亮色 `#E2E8F0`，暗色 `#27272A`）；
/// - 主动作键（`=` / `完成入账` / `保存修改`）：饱满品牌蓝 `#0059D6`（暗色 `#0A60DB`）立体胶囊键帽；
/// - 物理按压回弹：按下瞬间 `90ms` `scale(0.95)` 微缩回弹 + 瞬时底色微加深 + `HapticFeedback.lightImpact()`
///   （零无限动画，且严格保持 `HigNumericKeypad` 内部精确 16 枚 `>= 48×48pt` `HigTouchTarget` 盲操热区）。
class HigNumericKeypad extends StatelessWidget {
  const HigNumericKeypad({
    required this.expressionPreview,
    required this.evaluatedPreview,
    required this.onKeyTap,
    required this.onEvaluateTap,
    required this.onCommitTap,
    super.key,
    this.onCollapseTap,
    this.commitLabel = '完成入账',
    this.commitEnabled = true,
  });

  static const String keyBackspace = '⌫';
  static const String keyPlus = '+';
  static const String keyMinus = kUnicodeTrueMinus;
  static const String keyDot = '.';
  static const String keyEquals = '=';

  static const List<List<String>> _topThreeRows = <List<String>>[
    <String>['7', '8', '9', keyBackspace],
    <String>['4', '5', '6', keyPlus],
    <String>['1', '2', '3', keyMinus],
  ];

  final String expressionPreview;
  final String evaluatedPreview;
  final ValueChanged<String> onKeyTap;
  final VoidCallback onEvaluateTap;
  final VoidCallback? onCommitTap;
  final VoidCallback? onCollapseTap;
  final String commitLabel;
  final bool commitEnabled;

  /// 判断当前表达式是否包含尚未求值归并的四则运算符（排除已求值的纯单笔负数退款如 `-25.00`）。
  static bool hasPendingOperator(String rawExpression) {
    final String trimmed = rawExpression.trim();
    if (trimmed.isEmpty) {
      return false;
    }
    if (trimmed.startsWith('+')) {
      return true;
    }
    final bool hasLeadingMinus = trimmed.startsWith('-') ||
        trimmed.startsWith(kUnicodeTrueMinus) ||
        trimmed.startsWith('\uFF0D');
    if (hasLeadingMinus && trimmed.length == 1) {
      return true;
    }
    final String tail = hasLeadingMinus ? trimmed.substring(1) : trimmed;
    return tail.contains('+') ||
        tail.contains('-') ||
        tail.contains(kUnicodeTrueMinus) ||
        tail.contains('\uFF0D') ||
        tail.contains('*') ||
        tail.contains('\u00D7') ||
        tail.contains('/') ||
        tail.contains('\u00F7');
  }

  static bool _isSecondaryOperatorOrFunctionKey(String label) {
    return label == keyBackspace || label == keyPlus || label == keyMinus;
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool isDark = semantic.brightness == Brightness.dark;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    final bool isEn = context.isEn;
    final bool pendingEval = hasPendingOperator(expressionPreview);
    final String resolvedCommitLabel = isEn
        ? switch (commitLabel) {
            '完成入账' || '保存修改' || '保存' => 'Save',
            _ => commitLabel,
          }
        : commitLabel;
    final String primaryBtnLabel = pendingEval ? keyEquals : resolvedCommitLabel;
    final VoidCallback? primaryBtnAction = pendingEval
        ? onEvaluateTap
        : (commitEnabled ? onCommitTap : null);

    final Color trayBg = isDark
        ? HigColorTokens.elevatedBarDark
        : HigColorTokens.studioBackdropLight;

    return DecoratedBox(
      key: const ValueKey<String>('hig_numeric_keypad_tray'),
      decoration: ShapeDecoration(
        color: trayBg,
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(28.0),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8.0, 2.0, 8.0, 8.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // 键盘顶缘极轻量居右无框「收起键盘 ⌄」把手（第 1 枚 >= 48×48pt 盲操热区）
            Align(
              alignment: Alignment.centerRight,
              child: HigTouchTarget(
                key: const ValueKey<String>('quick_add_collapse_keypad_btn'),
                minWidth: HigTouchTargets.minBlindControlDimension,
                minHeight: HigTouchTargets.minBlindControlDimension,
                semanticsLabel: context.t('design_system.s_70e2593e'),
                onTap: onCollapseTap == null
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        onCollapseTap!();
                      },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      BalancedCjkLabel(
                        context.t('design_system.s_f8a515fe'),
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w500,
                          color: surfaces.mutedInk,
                        ),
                      ),
                      const SizedBox(width: 2.0),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 17.5,
                        color: surfaces.mutedInk,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            for (final List<String> rowKeys in _topThreeRows) ...<Widget>[
              Row(
                children: <Widget>[
                  for (int i = 0; i < rowKeys.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(width: 7.0),
                    Expanded(
                      child: _SpringKeycapCellButton(
                        keyId: 'keypad_key_${rowKeys[i]}',
                        label: rowKeys[i],
                        isSecondaryKey:
                            _isSecondaryOperatorOrFunctionKey(rowKeys[i]),
                        expandedScale: expandedScale,
                        semanticsLabel: rowKeys[i] == keyBackspace
                            ? context.t('design_system.s_2043a9db')
                            : context.t('design_system.s_85f25dfc', <String, Object?>{'p0': rowKeys[i]}),
                        onTap: () => onKeyTap(rowKeys[i]),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 7.0),
            ],
            if (!expandedScale)
              Row(
                children: <Widget>[
                  Expanded(
                    child: _SpringKeycapCellButton(
                      keyId: 'keypad_key_.',
                      label: keyDot,
                      isSecondaryKey: false,
                      expandedScale: false,
                      semanticsLabel: context.t('design_system.s_ce026b76'),
                      onTap: () => onKeyTap(keyDot),
                    ),
                  ),
                  const SizedBox(width: 7.0),
                  Expanded(
                    flex: 2,
                    child: _SpringKeycapCellButton(
                      keyId: 'keypad_key_0',
                      label: '0',
                      isSecondaryKey: false,
                      expandedScale: false,
                      semanticsLabel: context.t('design_system.s_1ff6a216'),
                      onTap: () => onKeyTap('0'),
                    ),
                  ),
                  const SizedBox(width: 7.0),
                  Expanded(
                    child: _SpringCommitKeycapButton(
                      label: primaryBtnLabel,
                      isEqualsMode: pendingEval,
                      onTap: primaryBtnAction,
                      semantic: semantic,
                    ),
                  ),
                ],
              )
            else ...<Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: _SpringKeycapCellButton(
                      keyId: 'keypad_key_.',
                      label: keyDot,
                      isSecondaryKey: false,
                      expandedScale: true,
                      semanticsLabel: context.t('design_system.s_ce026b76'),
                      onTap: () => onKeyTap(keyDot),
                    ),
                  ),
                  const SizedBox(width: 7.0),
                  Expanded(
                    flex: 3,
                    child: _SpringKeycapCellButton(
                      keyId: 'keypad_key_0',
                      label: '0',
                      isSecondaryKey: false,
                      expandedScale: true,
                      semanticsLabel: context.t('design_system.s_1ff6a216'),
                      onTap: () => onKeyTap('0'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7.0),
              _SpringCommitKeycapButton(
                label: primaryBtnLabel,
                isEqualsMode: pendingEval,
                onTap: primaryBtnAction,
                semantic: semantic,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SpringKeycapCellButton extends StatefulWidget {
  const _SpringKeycapCellButton({
    required this.keyId,
    required this.label,
    required this.isSecondaryKey,
    required this.expandedScale,
    required this.semanticsLabel,
    required this.onTap,
  });

  final String keyId;
  final String label;
  final bool isSecondaryKey;
  final bool expandedScale;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  State<_SpringKeycapCellButton> createState() =>
      _SpringKeycapCellButtonState();
}

class _SpringKeycapCellButtonState extends State<_SpringKeycapCellButton> {
  bool _pressed = false;

  void _setPressed(bool next) {
    if (_pressed == next || !mounted) {
      return;
    }
    setState(() => _pressed = next);
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool isDark = semantic.brightness == Brightness.dark;

    // 严格对齐 58 色白名单：
    // - 数字键：亮色 #FFFFFF (cardPrimaryLight)，暗色 #2C2C30 (keypadKeyDark)
    // - 运算符与退格键：亮色 #E2E8F0 (cardDividerLight)，暗色 #27272A (disabledZincDark)
    final Color restingFill = widget.isSecondaryKey
        ? (isDark
            ? HigColorTokens.disabledZincDark
            : HigColorTokens.cardDividerLight)
        : (isDark
            ? HigColorTokens.keypadKeyDark
            : HigColorTokens.cardPrimaryLight);

    final Color pressedFill = widget.isSecondaryKey
        ? (isDark
            ? HigColorTokens.cardPrimaryDark
            : HigColorTokens.inputSlateLight)
        : (isDark
            ? HigColorTokens.insetSecondaryDark
            : HigColorTokens.insetSlateLight);

    final double digitFontSize = widget.expandedScale ? 19.0 : 22.0;

    return Listener(
      onPointerDown: (_) {
        _setPressed(true);
        HapticFeedback.lightImpact();
      },
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: HigTouchTarget(
        key: ValueKey<String>(widget.keyId),
        onTap: widget.onTap,
        minWidth: HigTouchTargets.minBlindControlDimension,
        minHeight: HigTouchTargets.minBlindControlDimension,
        semanticsLabel: widget.semanticsLabel,
        child: AnimatedScale(
          scale: _pressed ? 0.95 : 1.0,
          duration: const Duration(milliseconds: 90),
          curve: Curves.easeOutCubic,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: _pressed ? pressedFill : restingFill,
              shape: ContinuousRectangleBorder(
                borderRadius: BorderRadius.circular(20.0),
              ),
              shadows: <BoxShadow>[
                BoxShadow(
                  color: HigColorTokens.primaryInkSlate.withValues(
                    alpha: isDark ? 0.42 : 0.13,
                  ),
                  offset: Offset(0.0, _pressed ? 0.5 : 1.5),
                  blurRadius: 1.5,
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 8.0,
                vertical: 9.0,
              ),
              child: Center(
                child: widget.label == HigNumericKeypad.keyBackspace
                    ? Icon(
                        Icons.backspace_outlined,
                        size: 21.0,
                        color: surfaces.primaryInk,
                      )
                    : Text(
                        widget.label,
                        style: TextStyle(
                          fontSize: digitFontSize,
                          fontWeight: FontWeight.w500,
                          height: 1.12,
                          color: surfaces.primaryInk,
                          fontFeatures: HigTextStyles.tabularFigureFeatures,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpringCommitKeycapButton extends StatefulWidget {
  const _SpringCommitKeycapButton({
    required this.label,
    required this.isEqualsMode,
    required this.onTap,
    required this.semantic,
  });

  final String label;
  final bool isEqualsMode;
  final VoidCallback? onTap;
  final FortuneSemanticTheme semantic;

  @override
  State<_SpringCommitKeycapButton> createState() =>
      _SpringCommitKeycapButtonState();
}

class _SpringCommitKeycapButtonState extends State<_SpringCommitKeycapButton> {
  bool _pressed = false;

  void _setPressed(bool next) {
    if (_pressed == next || !mounted) {
      return;
    }
    setState(() => _pressed = next);
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = widget.semantic;
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool isDark = semantic.brightness == Brightness.dark;
    final bool enabled = widget.onTap != null;

    final Color restingBg =
        enabled ? semantic.focusBlue.solidFill : surfaces.disabledContainer;
    final Color pressedBg = enabled
        ? (isDark ? HigColorTokens.focusBlueLight : HigColorTokens.navyStop5Light)
        : surfaces.disabledContainer;
    final Color fg = enabled
        ? semantic.focusBlue.onSolidForeground
        : surfaces.disabledForeground;

    return Listener(
      onPointerDown: enabled
          ? (_) {
              _setPressed(true);
              HapticFeedback.lightImpact();
            }
          : null,
      onPointerUp: enabled ? (_) => _setPressed(false) : null,
      onPointerCancel: enabled ? (_) => _setPressed(false) : null,
      child: HigTouchTarget(
        key: const ValueKey<String>('keypad_key_commit'),
        onTap: widget.onTap,
        minWidth: HigTouchTargets.minBlindControlDimension,
        minHeight: HigTouchTargets.minBlindControlDimension,
        semanticsLabel: widget.isEqualsMode ? context.t('design_system.s_b72059cf') : widget.label,
        child: AnimatedScale(
          scale: (_pressed && enabled) ? 0.95 : 1.0,
          duration: const Duration(milliseconds: 90),
          curve: Curves.easeOutCubic,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: (_pressed && enabled) ? pressedBg : restingBg,
              shape: ContinuousRectangleBorder(
                borderRadius: BorderRadius.circular(20.0),
              ),
              shadows: enabled
                  ? <BoxShadow>[
                      BoxShadow(
                        color: HigColorTokens.navyStop3.withValues(
                          alpha: isDark ? 0.42 : 0.24,
                        ),
                        offset: Offset(0.0, _pressed ? 0.5 : 1.5),
                        blurRadius: 3.0,
                      ),
                    ]
                  : null,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 8.0,
                vertical: 9.0,
              ),
              child: Center(
                child: widget.isEqualsMode
                    ? Text(
                        widget.label,
                        style: TextStyle(
                          fontSize: 22.0,
                          fontWeight: FontWeight.w600,
                          height: 1.12,
                          color: fg,
                          fontFeatures: HigTextStyles.tabularFigureFeatures,
                        ),
                      )
                    : BalancedCjkLabel(
                        widget.label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          height: 1.18,
                          color: fg,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

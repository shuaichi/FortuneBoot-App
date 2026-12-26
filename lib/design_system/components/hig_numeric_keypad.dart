import 'package:flutter/material.dart';
import 'package:fortuneboot/core/money/decimal_money.dart';
import 'package:fortuneboot/design_system/components/hig_touch_targets.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/typography/balanced_cjk_label.dart';
import 'package:fortuneboot/design_system/typography/hig_typography_scale.dart';

/// 一体化现代 4 列极速记账数字键盘（`UI-P4` 彻底移除顶部重复 `0.00 [=]` 灰框，释放 `60pt+` 表单空间）。
///
/// - 键盘顶缘右侧提供极轻量无框 `收起键盘 ⌄` 把手（`>= 48×48pt`）；
/// - 4 列盲操网格包含 `7,8,9,⌫`、`4,5,6,+`、`1,2,3,−`、`. / 0 / 动态主动作键`（连同顶缘收起把手共 16 枚 `>= 48×48pt` 盲操热区，严格对齐 `G-M1-02`）；
/// - 右下角主动作键智能联动算式状态：当表达式含未求值的运算符（如 `36+12`）时动态显示为 `=`，点击求值并归并至顶部唯一大金额主舞台；
///   当表达式已求值或为纯数字时显示品牌主色 `完成入账`（或编辑态 `保存修改`）；
/// - 在 `>= 1.35x ~ 3.0x` 无障碍大字阶下，主动作键自动跨满 4 列整行，杜绝窄列单字竖排与末行孤字。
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

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    final bool pendingEval = hasPendingOperator(expressionPreview);
    final String primaryBtnLabel = pendingEval ? keyEquals : commitLabel;
    final VoidCallback? primaryBtnAction = pendingEval
        ? onEvaluateTap
        : (commitEnabled ? onCommitTap : null);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // 键盘顶缘极轻量居右无框「收起键盘 ⌄」把手（>= 48×48pt 热区，零灰框占位）
        Align(
          alignment: Alignment.centerRight,
          child: HigTouchTarget(
            key: const ValueKey<String>('quick_add_collapse_keypad_btn'),
            minWidth: HigTouchTargets.minBlindControlDimension,
            minHeight: HigTouchTargets.minBlindControlDimension,
            semanticsLabel: '收起数字键盘',
            onTap: onCollapseTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6.0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  BalancedCjkLabel(
                    '收起键盘',
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w500,
                      color: surfaces.mutedInk,
                    ),
                  ),
                  const SizedBox(width: 2.0),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 17.0,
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
                if (i > 0) const SizedBox(width: 6.0),
                Expanded(
                  child: _KeypadCellButton(
                    keyId: 'keypad_key_${rowKeys[i]}',
                    label: rowKeys[i],
                    semanticsLabel: rowKeys[i] == keyBackspace
                        ? '退格删除'
                        : '按键 ${rowKeys[i]}',
                    onTap: () => onKeyTap(rowKeys[i]),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6.0),
        ],
        if (!expandedScale)
          Row(
            children: <Widget>[
              Expanded(
                child: _KeypadCellButton(
                  keyId: 'keypad_key_.',
                  label: keyDot,
                  semanticsLabel: '小数点',
                  onTap: () => onKeyTap(keyDot),
                ),
              ),
              const SizedBox(width: 6.0),
              Expanded(
                flex: 2,
                child: _KeypadCellButton(
                  keyId: 'keypad_key_0',
                  label: '0',
                  semanticsLabel: '按键 0',
                  onTap: () => onKeyTap('0'),
                ),
              ),
              const SizedBox(width: 6.0),
              Expanded(
                child: _CommitKeypadButton(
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
                child: _KeypadCellButton(
                  keyId: 'keypad_key_.',
                  label: keyDot,
                  semanticsLabel: '小数点',
                  onTap: () => onKeyTap(keyDot),
                ),
              ),
              const SizedBox(width: 6.0),
              Expanded(
                flex: 3,
                child: _KeypadCellButton(
                  keyId: 'keypad_key_0',
                  label: '0',
                  semanticsLabel: '按键 0',
                  onTap: () => onKeyTap('0'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6.0),
          _CommitKeypadButton(
            label: primaryBtnLabel,
            isEqualsMode: pendingEval,
            onTap: primaryBtnAction,
            semantic: semantic,
          ),
        ],
      ],
    );
  }
}

class _KeypadCellButton extends StatelessWidget {
  const _KeypadCellButton({
    required this.keyId,
    required this.label,
    required this.semanticsLabel,
    required this.onTap,
  });

  final String keyId;
  final String label;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return HigTouchTarget(
      key: ValueKey<String>(keyId),
      onTap: onTap,
      minWidth: HigTouchTargets.minBlindControlDimension,
      minHeight: HigTouchTargets.minBlindControlDimension,
      semanticsLabel: semanticsLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: surfaces.keypadKeySurface,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: surfaces.cardDivider),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10.0),
          child: Center(
            child: label == HigNumericKeypad.keyBackspace
                ? Icon(
                    Icons.backspace_outlined,
                    size: 20.0,
                    color: surfaces.primaryInk,
                  )
                : Text(
                    label,
                    style: TextStyle(
                      fontSize: 17.0,
                      fontWeight: FontWeight.w600,
                      color: surfaces.primaryInk,
                      fontFeatures: HigTextStyles.tabularFigureFeatures,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _CommitKeypadButton extends StatelessWidget {
  const _CommitKeypadButton({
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
  Widget build(BuildContext context) {
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool enabled = onTap != null;
    final Color bg =
        enabled ? semantic.focusBlue.solidFill : surfaces.disabledContainer;
    final Color fg = enabled
        ? semantic.focusBlue.onSolidForeground
        : surfaces.disabledForeground;

    return HigTouchTarget(
      key: const ValueKey<String>('keypad_key_commit'),
      onTap: onTap,
      minWidth: HigTouchTargets.minBlindControlDimension,
      minHeight: HigTouchTargets.minBlindControlDimension,
      semanticsLabel: isEqualsMode ? '求值等于' : label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10.0),
          child: Center(
            child: isEqualsMode
                ? Text(
                    label,
                    style: TextStyle(
                      fontSize: 20.0,
                      fontWeight: FontWeight.w700,
                      color: fg,
                      fontFeatures: HigTextStyles.tabularFigureFeatures,
                    ),
                  )
                : BalancedCjkLabel(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.0,
                      fontWeight: FontWeight.w700,
                      height: 1.20,
                      color: fg,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

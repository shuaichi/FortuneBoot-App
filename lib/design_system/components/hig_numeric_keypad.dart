import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/money/decimal_money.dart';
import 'package:fortuneboot/core/security/amount_mask_cubit.dart';
import 'package:fortuneboot/design_system/components/hig_touch_targets.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/typography/balanced_cjk_label.dart';
import 'package:fortuneboot/design_system/typography/hig_typography_scale.dart';

/// 15 键极速记账盲操键盘（对齐《卷 A-02 §1.1/§2.1》与《卷 A-05》第 4815~4822 行）。
///
/// - 顶部算式同步结果回显轨配备独立 `=` 求值键（`>= 48×48pt`）；
/// - 下方 4 列盲操网格包含 `7,8,9,⌫`、`4,5,6,+`、`1,2,3,−`、`. / 0 / 完成入账`（共 15 枚网格键 + 独立 `=` 键），
///   每一枚按键二维热区恒 `>= 48×48pt`；
/// - 在 `>= 1.35x`（含 `3.0x`）无障碍大字阶下，`完成入账` 自动跨满 4 列整行，彻底杜绝窄列单字竖排与末行孤字。
class HigNumericKeypad extends StatelessWidget {
  const HigNumericKeypad({
    required this.expressionPreview,
    required this.evaluatedPreview,
    required this.onKeyTap,
    required this.onEvaluateTap,
    required this.onCommitTap,
    super.key,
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
  final String commitLabel;
  final bool commitEnabled;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final String rawEcho = expressionPreview.trim().isEmpty
            ? '0.00'
            : '$expressionPreview = $evaluatedPreview';
        final String displayEcho = maskState.hideAmounts
            ? maskState.masker.formatUnsignedField(rawEcho)
            : rawEcho;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // 顶部紧凑等式回显条 + 独立 48×48pt `=` 求值键
            DecoratedBox(
              decoration: BoxDecoration(
                color: surfaces.insetSurface,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: surfaces.cardDivider),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10.0,
                  vertical: 6.0,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Semantics(
                        label: maskState.masker.formatSemanticsLabel(
                          visibleLabel: '当前算式 $rawEcho',
                        ),
                        excludeSemantics: true,
                        child: Text(
                          displayEcho,
                          style: TextStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w700,
                            color: surfaces.primaryInk,
                            fontFeatures: HigTextStyles.tabularFigureFeatures,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8.0),
                    _KeypadCellButton(
                      keyId: 'keypad_key_equals',
                      label: keyEquals,
                      semanticsLabel: '求值等于',
                      isPrimaryAction: true,
                      onTap: onEvaluateTap,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6.0),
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
                      label: commitLabel,
                      onTap: commitEnabled ? onCommitTap : null,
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
                label: commitLabel,
                onTap: commitEnabled ? onCommitTap : null,
                semantic: semantic,
              ),
            ],
          ],
        );
      },
    );
  }
}

class _KeypadCellButton extends StatelessWidget {
  const _KeypadCellButton({
    required this.keyId,
    required this.label,
    required this.semanticsLabel,
    required this.onTap,
    this.isPrimaryAction = false,
  });

  final String keyId;
  final String label;
  final String semanticsLabel;
  final VoidCallback onTap;
  final bool isPrimaryAction;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final Color bg = isPrimaryAction
        ? semantic.focusBlue.solidFill
        : surfaces.keypadKeySurface;
    final Color fg = isPrimaryAction
        ? semantic.focusBlue.onSolidForeground
        : surfaces.primaryInk;

    return HigTouchTarget(
      key: ValueKey<String>(keyId),
      onTap: onTap,
      minWidth: HigTouchTargets.minBlindControlDimension,
      minHeight: HigTouchTargets.minBlindControlDimension,
      semanticsLabel: semanticsLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12.0),
          border: isPrimaryAction
              ? null
              : Border.all(color: surfaces.cardDivider),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15.0,
                fontWeight: FontWeight.w700,
                color: fg,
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
    required this.onTap,
    required this.semantic,
  });

  final String label;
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
      semanticsLabel: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
          child: Center(
            child: BalancedCjkLabel(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.0,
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

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/money/decimal_money.dart';
import 'package:fortuneboot/core/security/amount_mask_cubit.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/typography/hig_typography_scale.dart';

/// 金额文本语义着色角色。
enum AmountSemanticTone {
  neutral,
  positiveInflow,
  negativeOutflow,
  transfer,
  orderIndigo,
  pendingAmber,
  dangerCrimson,
}

/// 响应式金额展示组件（统一经 `AmountMaskCubit` 输出视觉掩码与无障碍脱敏语义标签）。
class SensitiveAmountText extends StatelessWidget {
  const SensitiveAmountText({
    required this.money,
    super.key,
    this.currencyPrefix = '¥',
    this.forcePlusSign = false,
    this.spaceAfterPrefix = true,
    this.tone = AmountSemanticTone.neutral,
    this.style,
    this.textAlign,
  });

  final DecimalMoney money;
  final String currencyPrefix;
  final bool forcePlusSign;
  final bool spaceAfterPrefix;
  final AmountSemanticTone tone;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final Color resolvedColor = _resolveColor(semantic, tone);

    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final String formatted = maskState.masker.formatMoney(
          money,
          currencyPrefix: currencyPrefix,
          forcePlusSign: forcePlusSign,
          spaceAfterPrefix: spaceAfterPrefix,
        );
        final String semanticsLabel = maskState.masker.formatSemanticsLabel(
          visibleLabel: formatted,
        );
        final TextStyle effectiveStyle = TextStyle(
          fontSize: 15.0,
          fontWeight: FontWeight.w600,
          color: resolvedColor,
          fontFeatures: HigTextStyles.tabularFigureFeatures,
        ).merge(style);

        return Semantics(
          label: semanticsLabel,
          excludeSemantics: true,
          child: Text(
            formatted,
            style: effectiveStyle,
            textAlign: textAlign,
          ),
        );
      },
    );
  }

  static Color _resolveColor(
    FortuneSemanticTheme semantic,
    AmountSemanticTone tone,
  ) {
    switch (tone) {
      case AmountSemanticTone.neutral:
        return semantic.surfaces.primaryInk;
      case AmountSemanticTone.positiveInflow:
        return semantic.positiveInflow.foreground;
      case AmountSemanticTone.negativeOutflow:
        return semantic.negativeOutflow.foreground;
      case AmountSemanticTone.transfer:
        return semantic.transferPurple.foreground;
      case AmountSemanticTone.orderIndigo:
        return semantic.orderIndigo.foreground;
      case AmountSemanticTone.pendingAmber:
        return semantic.pendingAmber.foreground;
      case AmountSemanticTone.dangerCrimson:
        return semantic.dangerCrimson.foreground;
    }
  }
}

/// 响应式跨币种参考汇率 / 汇率中心正反向比值展示组件。
class SensitiveRateText extends StatelessWidget {
  const SensitiveRateText.reference({
    required this.fromCurrency,
    required this.toCurrency,
    required this.forwardRate,
    super.key,
    this.labeled = false,
    this.style,
  })  : reverseRate = null,
        _isForwardReverse = false;

  const SensitiveRateText.forwardReverse({
    required this.forwardRate,
    required Decimal this.reverseRate,
    super.key,
    this.style,
  })  : fromCurrency = '',
        toCurrency = '',
        labeled = false,
        _isForwardReverse = true;

  final String fromCurrency;
  final String toCurrency;
  final Decimal forwardRate;
  final Decimal? reverseRate;
  final bool labeled;
  final TextStyle? style;
  final bool _isForwardReverse;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final String formatted = _isForwardReverse
            ? maskState.masker.formatForwardReverseRate(
                forwardRate: forwardRate,
                reverseRate: reverseRate!,
              )
            : maskState.masker.formatReferenceRate(
                fromCurrency: fromCurrency,
                toCurrency: toCurrency,
                rate: forwardRate,
                labeled: labeled,
              );
        return Semantics(
          label: maskState.masker.formatSemanticsLabel(visibleLabel: formatted),
          excludeSemantics: true,
          child: Text(
            formatted,
            style: TextStyle(
              fontSize: 12.0,
              fontWeight: FontWeight.w500,
              color: semantic.surfaces.mutedInk,
              fontFeatures: HigTextStyles.tabularFigureFeatures,
            ).merge(style),
          ),
        );
      },
    );
  }
}

/// 响应式财务派生百分比展示组件（隐藏态统一输出 `••%`）。
class SensitivePercentageText extends StatelessWidget {
  const SensitivePercentageText({
    required this.percent,
    super.key,
    this.signed = false,
    this.fractionDigits = 2,
    this.style,
  });

  final Decimal percent;
  final bool signed;
  final int fractionDigits;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final String formatted = maskState.masker.formatPercentage(
          percent,
          signed: signed,
          fractionDigits: fractionDigits,
        );
        return Semantics(
          label: maskState.masker.formatSemanticsLabel(visibleLabel: formatted),
          excludeSemantics: true,
          child: Text(
            formatted,
            style: TextStyle(
              fontSize: 12.0,
              fontWeight: FontWeight.w600,
              color: semantic.surfaces.secondaryInk,
              fontFeatures: HigTextStyles.tabularFigureFeatures,
            ).merge(style),
          ),
        );
      },
    );
  }
}

/// 隐私安全金额/利率输入框（筛选最低/最高金额阈值、期初余额、信用卡额度、贷款 `apr`、归物单价、周期模板与余额校准目标框）。
///
/// 【工程约束 / 防误报】当 `hideAmounts == true` 时，严禁仅开启 `obscureText` 导致底层
/// `EditableText.controller.value.text` 仍驻留真实明文数字与位数长度！
/// 本组件在隐藏态下自动切换绑定独立的受控只读 `_maskedController`（`.value.text` 恒为 `<prefix> ••••` 或 `••%`）
/// 并强制 `readOnly: true`；关闭隐藏后立即无损切回真实业务 `controller`。
class SensitiveAmountField extends StatefulWidget {
  const SensitiveAmountField({
    required this.controller,
    super.key,
    this.currencyPrefix = '¥',
    this.isPercentageField = false,
    this.labelText,
    this.hintText,
    this.focusNode,
    this.enabled = true,
    this.onChanged,
  });

  final TextEditingController controller;
  final String currencyPrefix;
  final bool isPercentageField;
  final String? labelText;
  final String? hintText;
  final FocusNode? focusNode;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  @override
  State<SensitiveAmountField> createState() => _SensitiveAmountFieldState();
}

class _SensitiveAmountFieldState extends State<SensitiveAmountField> {
  late final TextEditingController _maskedReadOnlyController;

  @override
  void initState() {
    super.initState();
    _maskedReadOnlyController = TextEditingController();
    widget.controller.addListener(_syncMaskedText);
    _syncMaskedText();
  }

  @override
  void didUpdateWidget(covariant SensitiveAmountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller.removeListener(_syncMaskedText);
      widget.controller.addListener(_syncMaskedText);
    }
    _syncMaskedText();
  }

  String _computeMaskedDisplay() {
    if (widget.isPercentageField) {
      return AmountPrivacyMasker.maskedPercentageToken;
    }
    final String cleanPrefix = widget.currencyPrefix.trim();
    return cleanPrefix.isEmpty
        ? AmountPrivacyMasker.maskedToken
        : '$cleanPrefix ${AmountPrivacyMasker.maskedToken}';
  }

  void _syncMaskedText() {
    final String maskedDisplay = _computeMaskedDisplay();
    final String target =
        widget.controller.text.trim().isEmpty ? '' : maskedDisplay;
    if (_maskedReadOnlyController.text != target) {
      _maskedReadOnlyController.value = TextEditingValue(text: target);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncMaskedText);
    _maskedReadOnlyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final bool hidden = maskState.hideAmounts;
        if (hidden) {
          _syncMaskedText();
        }
        final String maskedPlaceholder = _computeMaskedDisplay();
        final String effectiveHint =
            hidden ? maskedPlaceholder : (widget.hintText ?? '0.00');

        final Widget textField = ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: HigTouchTargets.minInteractiveDimension,
            minHeight: HigTouchTargets.minInteractiveDimension,
          ),
          child: TextField(
            controller: hidden ? _maskedReadOnlyController : widget.controller,
            focusNode: hidden ? null : widget.focusNode,
            readOnly: hidden || !widget.enabled,
            enabled: widget.enabled,
            onChanged: hidden ? null : widget.onChanged,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            style: TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.w600,
              color: surfaces.primaryInk,
              fontFeatures: HigTextStyles.tabularFigureFeatures,
            ),
            decoration: InputDecoration(
              labelText: widget.labelText,
              labelStyle: TextStyle(
                fontSize: 12.0,
                color: surfaces.mutedInk,
              ),
              hintText: effectiveHint,
              hintMaxLines: 2,
              hintStyle: TextStyle(
                fontSize: 13.0,
                color: surfaces.placeholderInk,
              ),
              filled: true,
              fillColor: surfaces.insetSurface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 12.0,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.0),
                borderSide: BorderSide(color: surfaces.inputBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.0),
                borderSide: BorderSide(
                  color: semantic.focusBlue.foreground,
                  width: 1.5,
                ),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.0),
                borderSide: BorderSide(color: surfaces.cardDivider),
              ),
            ),
          ),
        );

        if (!hidden) {
          return textField;
        }
        return Semantics(
          label: '${widget.labelText ?? ''} ${AmountPrivacyMasker.hiddenSemanticsZh}'
              .trim(),
          excludeSemantics: true,
          child: textField,
        );
      },
    );
  }
}

/// 账户余额校准空初值状态守卫（对齐《卷 A-02 §5.6 #3》与《卷 B-02 §6.5 #4》）。
///
/// 初次打开校准面板、切换账户类型或切换目标账户时，强制将目标实盘余额输入框置空 `""` 并禁用提交按钮；
/// 仅当 `hideAmounts == false`、解析出合法十进制目标余额且与当前账面余额差额非 `0` 时 `canSubmit` 才为 `true`。
class BalanceAdjustInputGuard extends ChangeNotifier {
  BalanceAdjustInputGuard() {
    targetBalanceController.addListener(notifyListeners);
  }

  final TextEditingController targetBalanceController = TextEditingController();

  int? _accountType;
  int? _accountId;
  DecimalMoney _currentBookBalance = DecimalMoney.zero;

  int? get accountType => _accountType;
  int? get accountId => _accountId;
  DecimalMoney get currentBookBalance => _currentBookBalance;

  /// 初次打开余额校准弹窗：强制清空输入框。
  void openForAccount({
    required int accountType,
    required int accountId,
    required DecimalMoney currentBookBalance,
  }) {
    _accountType = accountType;
    _accountId = accountId;
    _currentBookBalance = currentBookBalance;
    targetBalanceController.clear();
    notifyListeners();
  }

  /// 切换账户类型：清空已选账户并强制清空输入框。
  void switchAccountType(int nextAccountType) {
    _accountType = nextAccountType;
    _accountId = null;
    _currentBookBalance = DecimalMoney.zero;
    targetBalanceController.clear();
    notifyListeners();
  }

  /// 下拉切换目标账户：更新账面余额并强制清空输入框（防前户残值误提交）。
  void switchTargetAccount({
    required int accountId,
    required DecimalMoney currentBookBalance,
  }) {
    _accountId = accountId;
    _currentBookBalance = currentBookBalance;
    targetBalanceController.clear();
    notifyListeners();
  }

  DecimalMoney? get parsedTargetBalance =>
      DecimalMoney.tryParse(targetBalanceController.text);

  DecimalMoney? get computedDelta {
    final DecimalMoney? target = parsedTargetBalance;
    if (target == null) {
      return null;
    }
    return target - _currentBookBalance;
  }

  bool canSubmit({required bool hideAmounts}) {
    if (hideAmounts || _accountId == null) {
      return false;
    }
    if (targetBalanceController.text.trim().isEmpty) {
      return false;
    }
    final DecimalMoney? delta = computedDelta;
    return delta != null && !delta.isZero;
  }

  @override
  void dispose() {
    targetBalanceController
      ..removeListener(notifyListeners)
      ..dispose();
    super.dispose();
  }
}

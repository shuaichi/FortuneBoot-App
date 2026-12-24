import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
import 'package:fortuneboot/core/money/decimal_money.dart';
import 'package:fortuneboot/core/money/expression_ast_evaluator.dart';
import 'package:fortuneboot/core/security/amount_mask_cubit.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 根级唯一常驻极速记账编辑宿主（`StableEditorHost` · 对齐《卷 C-01 §5 UML 图 4》与门禁 `G-M1-02`）。
///
/// 【工程约束 / 防误报】
/// 1. 整个组件树内部从根容器到算式/备注两处 `TextField` 的 Widget 层级深度在全部 6 组布局 Profile
///    与 `1.0x ~ 3.0x` 全字阶下保持 100% 恒定（仅切换外层/内层 `ScrollPhysics` 与 `maxHeight` 约束），
///    绝不因竖屏 `64%` 上滚下固与横屏/大字阶整舱滚动切换而触发 `EditableTextState` 卸载重建；
/// 2. 开启 `AmountMaskCubit.hideAmounts == true` 时，主算式输入槽自动切换绑定只读掩码控制器 `••••`，
///    关闭隐藏后无损切回 `controllers.amountCtrl`。
class StableEditorHost extends StatefulWidget {
  const StableEditorHost({
    required this.controllers,
    required this.posture,
    super.key,
    this.activeBookTitle = '育儿专项账本',
    this.isCopyMode = true,
    this.isExpandedSheet = false,
    this.showCollapseButton = false,
    this.onCollapseRequested,
    this.onDiscardCopyRequested,
    this.onCommitSubmitted,
  });

  final EditorControllerRegistry controllers;
  final PostureMetrics posture;
  final String activeBookTitle;
  final bool isCopyMode;
  final bool isExpandedSheet;
  final bool showCollapseButton;
  final VoidCallback? onCollapseRequested;
  final VoidCallback? onDiscardCopyRequested;
  final ValueChanged<DecimalMoney>? onCommitSubmitted;

  @override
  State<StableEditorHost> createState() => StableEditorHostState();
}

class StableEditorHostState extends State<StableEditorHost> {
  static const ExpressionAstEvaluator _evaluator = ExpressionAstEvaluator();
  static final Decimal _demoUsdRate = Decimal.parse('7.2345');

  late final TextEditingController _maskedAmountReadOnlyCtrl;
  int _selectedBillType = 1; // 1 支出 / 2 收入 / 3 转账 / 5 收益
  bool _splitEnabled = false;
  bool _discountEnabled = false;
  bool _feeEnabled = false;

  @override
  void initState() {
    super.initState();
    _maskedAmountReadOnlyCtrl =
        TextEditingController(text: AmountPrivacyMasker.maskedToken);
    widget.controllers.amountCtrl.addListener(_onAmountChanged);
  }

  @override
  void didUpdateWidget(covariant StableEditorHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controllers, widget.controllers)) {
      oldWidget.controllers.amountCtrl.removeListener(_onAmountChanged);
      widget.controllers.amountCtrl.addListener(_onAmountChanged);
    }
  }

  void _onAmountChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    widget.controllers.amountCtrl.removeListener(_onAmountChanged);
    _maskedAmountReadOnlyCtrl.dispose();
    super.dispose();
  }

  ExpressionEvalResult get _evalResult =>
      _evaluator.evaluate(widget.controllers.amountCtrl.text);

  String get _evaluatedFixed2 => _evalResult.fixed2OrNull ?? '0.00';

  void _handleKeypadKey(String keyLabel) {
    final bool hidden = context.read<AmountMaskCubit>().hideAmounts;
    if (hidden) {
      return;
    }
    final TextEditingController ctrl = widget.controllers.amountCtrl;
    final String current = ctrl.text;
    if (keyLabel == HigNumericKeypad.keyBackspace) {
      if (current.isEmpty) {
        return;
      }
      final String next = current.substring(0, current.length - 1);
      ctrl.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
      return;
    }
    final String next = '$current$keyLabel';
    ctrl.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  void _handleEvaluateEquals() {
    final bool hidden = context.read<AmountMaskCubit>().hideAmounts;
    if (hidden) {
      return;
    }
    final ExpressionEvalResult res = _evalResult;
    if (res.isSuccess && res.roundedMoney != null && !res.isEmptyExpression) {
      final String fixed = res.roundedMoney!.toWireFixed2();
      widget.controllers.amountCtrl.value = TextEditingValue(
        text: fixed,
        selection: TextSelection.collapsed(offset: fixed.length),
      );
    }
  }

  void _handleCommit() {
    final ExpressionEvalResult res = _evalResult;
    final DecimalMoney money = res.roundedMoney ?? DecimalMoney.zero;
    widget.onCommitSubmitted?.call(money);
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final AppLocalizations l10n = AppLocalizations.of(context);
    const HigTextStyles textStyles = HigTextStyles();

    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    return DecoratedBox(
      key: const ValueKey<String>('stable_editor_host_surface'),
      decoration: BoxDecoration(
        color: surfaces.sheetNeutral,
        borderRadius: widget.posture.isEditorAlwaysResident
            ? BorderRadius.zero
            : const BorderRadius.vertical(top: Radius.circular(20.0)),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) {
          // 仅在手机竖屏 1.0x 64% 紧凑档启用「上舱独立可滚 + 下舱 15 键键盘固定锚定免首滚」；
          // 932×430 横屏、93% 展开档、半折悬停 >=1.35x 及全姿态 >=1.35x~3.0x 自动切为整舱纵向平滑滚动。
          final bool useSplitDockedKeypad = !expandedScale &&
              widget.posture.shellSlot == ShellPostureSlot.p01CompactPortrait &&
              !widget.isExpandedSheet &&
              box.maxHeight.isFinite &&
              box.maxHeight >= 460.0;

          final double upperFormMaxHeight = useSplitDockedKeypad
              ? math.max(120.0, box.maxHeight - 310.0)
              : double.infinity;

          return SingleChildScrollView(
            key: const ValueKey<String>('stable_editor_outer_scroll'),
            controller: widget.controllers.wholePaneScrollCtrl,
            physics: useSplitDockedKeypad
                ? const NeverScrollableScrollPhysics()
                : const ClampingScrollPhysics(),
            padding: const EdgeInsets.all(12.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: upperFormMaxHeight),
                  child: SingleChildScrollView(
                    key: const ValueKey<String>('stable_editor_form_scroll'),
                    controller: widget.controllers.formScrollCtrl,
                    physics: useSplitDockedKeypad
                        ? const ClampingScrollPhysics()
                        : const NeverScrollableScrollPhysics(),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _buildHeaderBar(
                          l10n: l10n,
                          semantic: semantic,
                          surfaces: surfaces,
                          textStyles: textStyles,
                        ),
                        const SizedBox(height: 8.0),
                        _buildPublicBillTypeTabs(semantic),
                        const SizedBox(height: 8.0),
                        _buildAmountAndFxInputSection(
                          semantic: semantic,
                          surfaces: surfaces,
                        ),
                        const SizedBox(height: 8.0),
                        _buildNoteField(
                          semantic: semantic,
                          surfaces: surfaces,
                        ),
                        const SizedBox(height: 8.0),
                        _buildExtraActionChips(
                          l10n: l10n,
                          semantic: semantic,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8.0),
                HigNumericKeypad(
                  expressionPreview: widget.controllers.amountCtrl.text,
                  evaluatedPreview: _evaluatedFixed2,
                  onKeyTap: _handleKeypadKey,
                  onEvaluateTap: _handleEvaluateEquals,
                  onCommitTap: _handleCommit,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeaderBar({
    required AppLocalizations l10n,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    return Wrap(
      spacing: 8.0,
      runSpacing: 8.0,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: <Widget>[
        BalancedCjkLabel(
          '${l10n.quickAddTodayWorkbench} · ${widget.activeBookTitle}',
          style: textStyles.cardTitle(color: surfaces.primaryInk),
        ),
        if (widget.showCollapseButton)
          HigIconButton(
            key: const ValueKey<String>('stable_editor_collapse_btn'),
            icon: Icons.keyboard_arrow_down,
            semanticsLabel: '收起记账台',
            minDimension: HigTouchTargets.minBlindControlDimension,
            onPressed: widget.onCollapseRequested,
          ),
      ],
    );
  }

  Widget _buildPublicBillTypeTabs(FortuneSemanticTheme semantic) {
    const List<(int, String)> tabs = <(int, String)>[
      (1, '支出'),
      (2, '收入'),
      (3, '转账'),
      (5, '收益'),
    ];
    return Wrap(
      spacing: 6.0,
      runSpacing: 6.0,
      children: <Widget>[
        for (final (int code, String title) in tabs)
          HigActionChip(
            key: ValueKey<String>('editor_bill_type_$code'),
            label: title,
            selected: _selectedBillType == code,
            semanticCard: code == 3 ? semantic.transferPurple : semantic.focusBlue,
            onTap: () => setState(() => _selectedBillType = code),
          ),
      ],
    );
  }

  Widget _buildAmountAndFxInputSection({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final bool hidden = maskState.hideAmounts;
        if (hidden) {
          final String target =
              widget.controllers.amountCtrl.text.trim().isEmpty
                  ? ''
                  : AmountPrivacyMasker.maskedToken;
          if (_maskedAmountReadOnlyCtrl.text != target) {
            _maskedAmountReadOnlyCtrl.value = TextEditingValue(text: target);
          }
        }

        final Widget amountInput = ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: HigTouchTargets.minInteractiveDimension,
            minHeight: HigTouchTargets.minInteractiveDimension,
          ),
          child: TextField(
            key: const ValueKey<String>('stable_editor_amount_textfield'),
            controller: hidden
                ? _maskedAmountReadOnlyCtrl
                : widget.controllers.amountCtrl,
            focusNode: widget.controllers.amountFocusNode,
            readOnly: hidden,
            keyboardType: TextInputType.text,
            style: TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.w700,
              color: surfaces.primaryInk,
              fontFeatures: HigTextStyles.tabularFigureFeatures,
            ),
            decoration: InputDecoration(
              hintText: hidden ? AmountPrivacyMasker.maskedToken : '输入金额或算式',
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
            ),
          ),
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (hidden)
              Semantics(
                label: AmountPrivacyMasker.hiddenSemanticsZh,
                excludeSemantics: true,
                child: amountInput,
              )
            else
              amountInput,
            const SizedBox(height: 6.0),
            SensitiveRateText.reference(
              fromCurrency: 'USD',
              toCurrency: 'CNY',
              forwardRate: _demoUsdRate,
            ),
          ],
        );
      },
    );
  }

  Widget _buildNoteField({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: HigTouchTargets.minInteractiveDimension,
        minHeight: HigTouchTargets.minInteractiveDimension,
      ),
      child: TextField(
        key: const ValueKey<String>('stable_editor_note_textfield'),
        controller: widget.controllers.noteCtrl,
        focusNode: widget.controllers.noteFocusNode,
        keyboardType: TextInputType.text,
        style: TextStyle(
          fontSize: 14.0,
          color: surfaces.primaryInk,
        ),
        decoration: InputDecoration(
          hintText: '添加备注',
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
        ),
      ),
    );
  }

  Widget _buildExtraActionChips({
    required AppLocalizations l10n,
    required FortuneSemanticTheme semantic,
  }) {
    return Wrap(
      spacing: 8.0,
      runSpacing: 8.0,
      children: <Widget>[
        if (_selectedBillType != 3)
          HigActionChip(
            key: const ValueKey<String>('editor_chip_split'),
            label: '多分类拆分',
            selected: _splitEnabled,
            onTap: () => setState(() => _splitEnabled = !_splitEnabled),
          ),
        if (_selectedBillType == 1) ...<Widget>[
          HigActionChip(
            key: const ValueKey<String>('editor_chip_discount'),
            label: '添加优惠',
            selected: _discountEnabled,
            onTap: () => setState(() => _discountEnabled = !_discountEnabled),
          ),
          HigActionChip(
            key: const ValueKey<String>('editor_chip_fee'),
            label: '附加手续费',
            selected: _feeEnabled,
            onTap: () => setState(() => _feeEnabled = !_feeEnabled),
          ),
        ],
        if (widget.isCopyMode)
          HigActionChip(
            key: const ValueKey<String>('editor_chip_discard_copy'),
            label: l10n.discardCopyAndCreateNew,
            semanticCard: semantic.pendingAmber,
            onTap: widget.onDiscardCopyRequested ?? () {},
          ),
      ],
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/currencies/currencies.dart';
import 'package:fortuneboot/features/dictionaries/dictionaries.dart';
import 'package:fortuneboot/features/quick_add/quick_add.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 根级唯一常驻极速记账编辑宿主（`StableEditorHost` · 对齐《卷 C-01 §5 UML 图 4 / §8.1 图 8A》与门禁 `G-M1-02` & `G-M3-02`）。
///
/// 【工程约束 / 防误报】
/// 1. 整个组件树内部从根容器 `DecoratedBox(key: ValueKey('stable_editor_host_surface'))`
///    到算式框 `TextField(key: ValueKey('stable_editor_amount_textfield'))` 与备注框
///    `TextField(key: ValueKey('stable_editor_note_textfield'))` 的 Widget 层级深度在全部 6 组布局 Profile
///    与 `1.0x ~ 3.0x` 全字阶下保持 **100% 恒定**（仅切换外层/内层 `ScrollPhysics` 与 `maxHeight` 约束），
///    绝不因竖屏 `64%` 上滚下固与横屏/大字阶整舱滚动切换而触发 `EditableTextState` 卸载重建；
/// 2. 控制器同步采用 `controllerSyncNonce` 单向脉冲机制：用户键盘输入算式或中文备注处于 IME 未上屏 `composing` 组合期时，
///    仅向 `QuickAddCubit` 同步字符串快照而绝不反向重写 `TextEditingValue`，确保光标选区与 `composing` `0` 丢失；
/// 3. 开启 `AmountMaskCubit.hideAmounts == true` 时，主算式输入槽自动切换绑定只读掩码控制器 `••••`，
///    关闭隐藏后无损切回 `controllers.amountCtrl`。
class StableEditorHost extends StatefulWidget {
  const StableEditorHost({
    required this.controllers,
    required this.posture,
    super.key,
    this.quickAddCubit,
    this.activeBookTitle = '育儿专项账本',
    this.isCopyMode = false,
    this.isExpandedSheet = false,
    this.showCollapseButton = false,
    this.onCollapseRequested,
    this.onDiscardCopyRequested,
    this.onCommitSubmitted,
  });

  final EditorControllerRegistry controllers;
  final PostureMetrics posture;
  final QuickAddCubit? quickAddCubit;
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
  late final TextEditingController _maskedAmountReadOnlyCtrl;
  ActiveScopeCubit? _fallbackOwnedScopeCubit;
  QuickAddCubit? _fallbackOwnedQuickAddCubit;
  bool _isApplyingProgrammaticSync = false;

  QuickAddCubit get quickAddCubit =>
      widget.quickAddCubit ?? _ensureFallbackQuickAddCubit();

  QuickAddCubit _ensureFallbackQuickAddCubit() {
    if (_fallbackOwnedQuickAddCubit != null) {
      return _fallbackOwnedQuickAddCubit!;
    }
    ActiveScopeCubit scopeCubit;
    try {
      scopeCubit = context.read<ActiveScopeCubit>();
    } on Object {
      scopeCubit = _fallbackOwnedScopeCubit ??= ActiveScopeCubit();
    }
    ReceiptOwnerCubit? receiptCubit;
    try {
      receiptCubit = context.read<ReceiptOwnerCubit>();
    } on Object {
      receiptCubit = null;
    }
    BillStreamCoordinationCubit? coordCubit;
    try {
      coordCubit = context.read<BillStreamCoordinationCubit>();
    } on Object {
      coordCubit = null;
    }

    _fallbackOwnedQuickAddCubit = QuickAddCubit(
      apiService: QuickAddApiService(apiClientProvider: () => null),
      activeScopeCubit: scopeCubit,
      dictionariesLookupPort:
          DictionariesApiService(apiClientProvider: () => null),
      accountsLookupPort: AccountsApiService(apiClientProvider: () => null),
      fxRateLookupPort: CurrenciesApiService(apiClientProvider: () => null),
      receiptOwnerCubit: receiptCubit,
      coordinationCubit: coordCubit,
    );
    return _fallbackOwnedQuickAddCubit!;
  }

  @override
  void initState() {
    super.initState();
    _maskedAmountReadOnlyCtrl =
        TextEditingController(text: AmountPrivacyMasker.maskedToken);
    _attachControllerListeners(widget.controllers);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final QuickAddCubit cubit = quickAddCubit;
      if (widget.controllers.amountCtrl.text.isNotEmpty &&
          cubit.state.mainExpression.isEmpty) {
        cubit.onUserEditedMainExpression(widget.controllers.amountCtrl.text);
      } else if (cubit.state.mainExpression.isNotEmpty &&
          widget.controllers.amountCtrl.text != cubit.state.mainExpression) {
        _syncControllersFromState(cubit.state);
      }
      if (widget.controllers.noteCtrl.text.isNotEmpty &&
          cubit.state.remark.isEmpty) {
        cubit.onUserEditedRemark(widget.controllers.noteCtrl.text);
      } else if (cubit.state.remark.isNotEmpty &&
          widget.controllers.noteCtrl.text != cubit.state.remark) {
        _syncControllersFromState(cubit.state);
      }
    });
  }

  @override
  void didUpdateWidget(covariant StableEditorHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controllers, widget.controllers)) {
      _detachControllerListeners(oldWidget.controllers);
      _attachControllerListeners(widget.controllers);
    }
  }

  void _attachControllerListeners(EditorControllerRegistry reg) {
    reg.amountCtrl.addListener(_onAmountCtrlChanged);
    reg.noteCtrl.addListener(_onNoteCtrlChanged);
  }

  void _detachControllerListeners(EditorControllerRegistry reg) {
    reg.amountCtrl.removeListener(_onAmountCtrlChanged);
    reg.noteCtrl.removeListener(_onNoteCtrlChanged);
  }

  void _onAmountCtrlChanged() {
    if (_isApplyingProgrammaticSync || !mounted) {
      return;
    }
    quickAddCubit.onUserEditedMainExpression(widget.controllers.amountCtrl.text);
  }

  void _onNoteCtrlChanged() {
    if (_isApplyingProgrammaticSync || !mounted) {
      return;
    }
    quickAddCubit.onUserEditedRemark(widget.controllers.noteCtrl.text);
  }

  void _syncControllersFromState(QuickAddState state) {
    _isApplyingProgrammaticSync = true;
    try {
      if (widget.controllers.amountCtrl.text != state.mainExpression) {
        widget.controllers.amountCtrl.value = TextEditingValue(
          text: state.mainExpression,
          selection:
              TextSelection.collapsed(offset: state.mainExpression.length),
        );
      }
      if (widget.controllers.noteCtrl.text != state.remark) {
        widget.controllers.noteCtrl.value = TextEditingValue(
          text: state.remark,
          selection: TextSelection.collapsed(offset: state.remark.length),
        );
      }
      if (widget.controllers.discountCtrl.text != state.discountExpression) {
        widget.controllers.discountCtrl.value = TextEditingValue(
          text: state.discountExpression,
          selection:
              TextSelection.collapsed(offset: state.discountExpression.length),
        );
      }
      if (widget.controllers.feeCtrl.text != state.feeExpression) {
        widget.controllers.feeCtrl.value = TextEditingValue(
          text: state.feeExpression,
          selection:
              TextSelection.collapsed(offset: state.feeExpression.length),
        );
      }
    } finally {
      _isApplyingProgrammaticSync = false;
    }
  }

  @override
  void dispose() {
    _detachControllerListeners(widget.controllers);
    _maskedAmountReadOnlyCtrl.dispose();
    _fallbackOwnedQuickAddCubit?.close();
    _fallbackOwnedScopeCubit?.close();
    super.dispose();
  }

  void _handleKeypadKey(String keyLabel) {
    final bool hidden = context.read<AmountMaskCubit>().hideAmounts;
    quickAddCubit.handleNumericKeypadKey(keyLabel, hideAmounts: hidden);
  }

  void _handleEvaluateEquals() {
    final bool hidden = context.read<AmountMaskCubit>().hideAmounts;
    quickAddCubit.handleEvaluateEquals(hideAmounts: hidden);
  }

  void _handleCommit() {
    quickAddCubit.submit(
      unauthenticatedDemoFallback: widget.onCommitSubmitted,
    );
  }

  void _handleCollapseTap() {
    quickAddCubit.onEditorHostCollapsed();
    widget.onCollapseRequested?.call();
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final AppLocalizations l10n = AppLocalizations.of(context);
    const HigTextStyles textStyles = HigTextStyles();
    final QuickAddCubit cubit = quickAddCubit;

    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    return BlocListener<QuickAddCubit, QuickAddState>(
      bloc: cubit,
      listenWhen: (QuickAddState prev, QuickAddState curr) =>
          prev.controllerSyncNonce != curr.controllerSyncNonce,
      listener: (BuildContext context, QuickAddState state) {
        _syncControllersFromState(state);
      },
      child: DecoratedBox(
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
                widget.posture.shellSlot ==
                    ShellPostureSlot.p01CompactPortrait &&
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
                            cubit: cubit,
                            l10n: l10n,
                            semantic: semantic,
                            surfaces: surfaces,
                            textStyles: textStyles,
                          ),
                          BlocBuilder<QuickAddCubit, QuickAddState>(
                            bloc: cubit,
                            builder: (BuildContext context, QuickAddState s) {
                              final bool hasSessionBanner = s.isCopyMode ||
                                  s.isEditMode ||
                                  s.isOrderV2Mode;
                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: QuickAddDraftAndRecoveryPanel(
                                      state: s,
                                      cubit: cubit,
                                    ),
                                  ),
                                  if (hasSessionBanner)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8.0),
                                      child: QuickAddSessionModeBanner(
                                        state: s,
                                        cubit: cubit,
                                        onDiscardCopyFallback:
                                            widget.onDiscardCopyRequested,
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 8.0),
                          BlocBuilder<QuickAddCubit, QuickAddState>(
                            bloc: cubit,
                            buildWhen: (QuickAddState p, QuickAddState c) =>
                                p.billType != c.billType ||
                                p.sessionMode != c.sessionMode ||
                                p.orderContext != c.orderContext,
                            builder: (BuildContext context, QuickAddState s) {
                              return _buildPublicBillTypeTabs(
                                cubit: cubit,
                                state: s,
                                semantic: semantic,
                              );
                            },
                          ),
                          const SizedBox(height: 8.0),
                          // 【零断焦铁律】算式输入框与备注输入框在表单 Column 内的节点深度恒定不变！
                          _buildAmountAndFxInputSection(
                            cubit: cubit,
                            semantic: semantic,
                            surfaces: surfaces,
                          ),
                          const SizedBox(height: 8.0),
                          _buildNoteField(
                            cubit: cubit,
                            semantic: semantic,
                            surfaces: surfaces,
                          ),
                          const SizedBox(height: 8.0),
                          BlocBuilder<QuickAddCubit, QuickAddState>(
                            bloc: cubit,
                            builder: (BuildContext context, QuickAddState s) {
                              return QuickAddStructuredFormSections(
                                state: s,
                                cubit: cubit,
                                onDiscardCopyFallback:
                                    widget.onDiscardCopyRequested,
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  BlocBuilder<QuickAddCubit, QuickAddState>(
                    bloc: cubit,
                    builder: (BuildContext context, QuickAddState s) {
                      final (String rawExpr, String evalPreview) =
                          s.activeKeypadEchoPair;
                      final String commitBtnLabel = s.isEditMode
                          ? '保存修改'
                          : (s.isSubmitting ? '提交中' : '完成入账');
                      return HigNumericKeypad(
                        expressionPreview: rawExpr,
                        evaluatedPreview: evalPreview,
                        commitLabel: commitBtnLabel,
                        commitEnabled: !s.isCommitHardDisabled,
                        onKeyTap: _handleKeypadKey,
                        onEvaluateTap: _handleEvaluateEquals,
                        onCommitTap: _handleCommit,
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeaderBar({
    required QuickAddCubit cubit,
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
            onPressed: _handleCollapseTap,
          ),
      ],
    );
  }

  Widget _buildPublicBillTypeTabs({
    required QuickAddCubit cubit,
    required QuickAddState state,
    required FortuneSemanticTheme semantic,
  }) {
    // 公开新建严格开放 4 类：1 支出 / 2 收入 / 3 转账 / 5 收益（理财收益 PROFIT=5 独立一级入口）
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
            selected: state.billType == code,
            semanticCard:
                code == 3 ? semantic.transferPurple : semantic.focusBlue,
            onTap: () => cubit.switchPublicBillTypeTab(code),
          ),
      ],
    );
  }

  Widget _buildAmountAndFxInputSection({
    required QuickAddCubit cubit,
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
            onTap: () {
              if (cubit.state.keypadFocusSlot !=
                  QuickAddKeypadFocusSlot.mainAmount) {
                cubit.setKeypadFocusSlot(QuickAddKeypadFocusSlot.mainAmount);
              }
            },
            style: TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.w700,
              color: surfaces.primaryInk,
              fontFeatures: HigTextStyles.tabularFigureFeatures,
            ),
            decoration: InputDecoration(
              hintText: hidden
                  ? AmountPrivacyMasker.maskedToken
                  : '输入金额或算式（支持负数冲正）',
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
            BlocBuilder<QuickAddCubit, QuickAddState>(
              bloc: cubit,
              builder: (BuildContext context, QuickAddState s) {
                return QuickAddLiveEquationAndFxPanel(
                  state: s,
                  cubit: cubit,
                  posture: widget.posture,
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildNoteField({
    required QuickAddCubit cubit,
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
          hintText: '添加备注（核销分录必填原因，最多 512 字）',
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
}

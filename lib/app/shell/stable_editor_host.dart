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

/// 根级唯一常驻极速记账编辑宿主（`StableEditorHost` · 对齐《卷 C-01 §5 UML 图 4 / §8.1 图 8A》、门禁 `G-M1-02`、`G-M3-02` 与 `UI-P4`）。
///
/// 【工程约束 / 防误报】
/// 1. 从根容器 `DecoratedBox(key: ValueKey('stable_editor_host_surface'))` 到唯一金额主舞台输入框
///    `TextField(key: ValueKey('stable_editor_amount_textfield'))` 的祖先层级恒定不变，且内联于第一组核心白卡第 4 行的备注输入框
///    `TextField(key: ValueKey('stable_editor_note_textfield'))` 由宿主级唯一 `GlobalKey` 锚定，
///    确保在全部 6 组布局 Profile、`1.0x ~ 3.0x` 全字阶、分栏模式切换与数字键盘展开/收起交互态下
///    `EditableTextState` 重建次数恒为 `0`（`G-M1-02`）；
/// 2. 控制器同步采用 `controllerSyncNonce` 单向脉冲机制，中文 IME 未上屏 `composing` 组合期与算式中段选区 `0` 丢失；
/// 3. 顶栏采用极简无框 `×` + 静默 12pt 账本副标题 + 无框 `暂存` + 纯粹对称三态分段 `[支出 | 收入 | 转账]`
///    （领域层 `BillType.profit(5)` / `loss(6)` 完整保留，编辑历史理财收益时展示只读标题）；
/// 4. 全屏唯一大字号金额主舞台 + 一体化 4 列动态算式键盘（含运算符时右下角显示 `=`，纯数字/求值后显示 `完成入账`）。
class StableEditorHost extends StatefulWidget {
  const StableEditorHost({
    required this.controllers,
    required this.posture,
    super.key,
    this.quickAddCubit,
    this.activeBookTitle = '默认账本',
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
  static const ExpressionAstEvaluator _heroEvaluator = ExpressionAstEvaluator();

  final GlobalKey _noteFieldSubtreeKey =
      GlobalKey(debugLabel: 'StableEditorInlineNoteSubtreeKey');
  late final TextEditingController _maskedAmountReadOnlyCtrl;
  ActiveScopeCubit? _fallbackOwnedScopeCubit;
  QuickAddCubit? _fallbackOwnedQuickAddCubit;
  bool _isApplyingProgrammaticSync = false;
  bool _isKeypadExpanded = true;

  /// 当前底部数字键盘是否处于展开态（供门禁与外壳读取）。
  bool get isKeypadExpanded => _isKeypadExpanded;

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
    reg.noteFocusNode.addListener(_onNoteFocusChanged);
  }

  void _detachControllerListeners(EditorControllerRegistry reg) {
    reg.amountCtrl.removeListener(_onAmountCtrlChanged);
    reg.noteCtrl.removeListener(_onNoteCtrlChanged);
    reg.noteFocusNode.removeListener(_onNoteFocusChanged);
  }

  void _onNoteFocusChanged() {
    if (!mounted) {
      return;
    }
    if (widget.controllers.noteFocusNode.hasFocus && _isKeypadExpanded) {
      setState(() => _isKeypadExpanded = false);
    }
  }

  /// 当从关闭态重新唤起记账抽屉（新建或编辑）时，释放上一轮残留备注焦点并恢复默认展开数字键盘待输金额。
  void resetKeypadExpandedForSession() {
    if (!mounted) {
      return;
    }
    if (widget.controllers.noteFocusNode.hasFocus) {
      widget.controllers.noteFocusNode.unfocus();
    }
    if (!_isKeypadExpanded) {
      setState(() => _isKeypadExpanded = true);
    }
  }

  /// 当重新唤起记账抽屉且当前没有活跃的备注文本焦点时，恢复默认展开数字键盘待输金额（不打断既有 IME 焦点）。
  void expandKeypadIfNoTextFocus() {
    if (!mounted || widget.controllers.noteFocusNode.hasFocus) {
      return;
    }
    if (!_isKeypadExpanded) {
      setState(() => _isKeypadExpanded = true);
    }
  }

  /// 用户点击顶部金额主舞台或算式聚焦槽位时，收起文本输入焦点并恢复展开底部数字键盘。
  void expandKeypadForAmountInput([QuickAddKeypadFocusSlot? targetSlot]) {
    if (widget.controllers.noteFocusNode.hasFocus) {
      widget.controllers.noteFocusNode.unfocus();
    }
    if (targetSlot != null &&
        quickAddCubit.state.keypadFocusSlot != targetSlot) {
      quickAddCubit.setKeypadFocusSlot(targetSlot);
    }
    if (mounted && !_isKeypadExpanded) {
      setState(() => _isKeypadExpanded = true);
    }
  }

  /// 用户点选分类/账户/标签/日期/商户/成员等非金额控件、纵向拖拽表单或点击「收起键盘 ⌄」时立即收起数字键盘。
  void collapseKeypad() {
    if (mounted && _isKeypadExpanded) {
      setState(() => _isKeypadExpanded = false);
    }
  }

  void _onAmountCtrlChanged() {
    if (_isApplyingProgrammaticSync || !mounted) {
      return;
    }
    quickAddCubit
        .onUserEditedMainExpression(widget.controllers.amountCtrl.text);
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

  Future<void> _handleCommit() async {
    final bool hasAuthenticatedSession =
        QuickAddLiveEquationAndFxPanel.activeScopeCubitHasSession(context);
    final QuickAddCommitOutcome? outcome = await quickAddCubit.submit(
      unauthenticatedDemoFallback: widget.onCommitSubmitted,
    );
    if (!mounted) {
      return;
    }
    final bool demoSucceeded = !hasAuthenticatedSession &&
        widget.onCommitSubmitted != null &&
        quickAddCubit.state.inlineValidationError == null;
    if (outcome != null || demoSucceeded) {
      if (widget.controllers.noteFocusNode.hasFocus) {
        widget.controllers.noteFocusNode.unfocus();
      }
      if (!widget.posture.isEditorAlwaysResident) {
        widget.onCollapseRequested?.call();
      } else if (!_isKeypadExpanded) {
        setState(() => _isKeypadExpanded = true);
      }
    }
  }

  Future<void> _handleRecordAnother() async {
    final bool hasAuthenticatedSession =
        QuickAddLiveEquationAndFxPanel.activeScopeCubitHasSession(context);
    final QuickAddCommitOutcome? outcome = await quickAddCubit.submit(
      unauthenticatedDemoFallback: widget.onCommitSubmitted,
    );
    if (!mounted) {
      return;
    }
    final bool demoSucceeded = !hasAuthenticatedSession &&
        widget.onCommitSubmitted != null &&
        quickAddCubit.state.inlineValidationError == null;
    if (outcome != null || demoSucceeded) {
      if (widget.controllers.noteFocusNode.hasFocus) {
        widget.controllers.noteFocusNode.unfocus();
      }
      if (!_isKeypadExpanded) {
        setState(() => _isKeypadExpanded = true);
      }
    }
  }

  void _handleCollapseTap() {
    quickAddCubit.onEditorHostCollapsed();
    widget.onCollapseRequested?.call();
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final QuickAddCubit cubit = quickAddCubit;

    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;
    final double bottomSystemKeyboardInset =
        MediaQuery.viewInsetsOf(context).bottom;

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
            return BlocBuilder<QuickAddCubit, QuickAddState>(
              bloc: cubit,
              buildWhen: (QuickAddState p, QuickAddState c) =>
                  p.mainExpression != c.mainExpression ||
                  p.keypadFocusSlot != c.keypadFocusSlot ||
                  p.discountEnabled != c.discountEnabled ||
                  p.discountExpression != c.discountExpression ||
                  p.feeEnabled != c.feeEnabled ||
                  p.feeExpression != c.feeExpression ||
                  p.selectedAccountId != c.selectedAccountId ||
                  p.bookBaseCurrency != c.bookBaseCurrency ||
                  p.billType != c.billType,
              builder: (BuildContext context, QuickAddState snap) {
                final QuickAddEquationSummary eq = snap.liveEquationSummary;
                final bool hasMainFormula =
                    HigNumericKeypad.hasPendingOperator(snap.mainExpression);
                final bool isEditingNonMainSlot =
                    snap.keypadFocusSlot != QuickAddKeypadFocusSlot.mainAmount;
                final bool hasNonZeroExtras =
                    !eq.discountTotal.isZero || !eq.feeTotal.isZero;
                final bool isHalfFold = widget.posture.layoutProfile ==
                    LayoutProfile.foldableTabletopHalfOpened;
                final bool supportsExtras = !snap.isOrderV2Mode &&
                    snap.capability.extrasPolicy !=
                        ExtrasSupportPolicy.forbidden;
                final bool hasFxBox = eq.isCrossCurrencyAccount;

                final double estimatedPinnedTopHeight = 196.0 +
                    (hasMainFormula ? 28.0 : 0.0) +
                    (isEditingNonMainSlot ? 24.0 : 0.0) +
                    (hasNonZeroExtras ? 26.0 : 0.0) +
                    ((isHalfFold && supportsExtras) ? 52.0 : 0.0) +
                    (hasFxBox ? 60.0 : 0.0);

                final double estimatedBottomHeight = _isKeypadExpanded
                    ? 272.0
                    : (bottomSystemKeyboardInset > 100.0 ? 8.0 : 66.0);

                final bool usePinnedTopAndBottom = !expandedScale &&
                    box.maxHeight.isFinite &&
                    box.maxHeight >=
                        (estimatedPinnedTopHeight +
                            estimatedBottomHeight +
                            120.0);

                final double middleFormMaxHeight = usePinnedTopAndBottom
                    ? math.max(
                        108.0,
                        box.maxHeight -
                            40.0 -
                            estimatedPinnedTopHeight -
                            estimatedBottomHeight,
                      )
                    : double.infinity;

                return SingleChildScrollView(
                  key: const ValueKey<String>('stable_editor_outer_scroll'),
                  controller: widget.controllers.wholePaneScrollCtrl,
                  physics: usePinnedTopAndBottom
                      ? const NeverScrollableScrollPhysics()
                      : const ClampingScrollPhysics(),
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      // ── 顶部常驻锁定区（极简无框顶栏 + 纯粹三态模式滑轨 + 唯一大字号金额主舞台） ──
                      Column(
                        key: const ValueKey<String>(
                          'stable_editor_pinned_top_zone',
                        ),
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          if (!widget.posture.isEditorAlwaysResident)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4.0),
                              child: Center(
                                child: Container(
                                  width: 36.0,
                                  height: 4.0,
                                  decoration: BoxDecoration(
                                    color: surfaces.inputBorder,
                                    borderRadius: BorderRadius.circular(999.0),
                                  ),
                                ),
                              ),
                            ),
                          _buildHeaderBar(
                            cubit: cubit,
                            surfaces: surfaces,
                          ),
                          const SizedBox(height: 6.0),
                          BlocBuilder<QuickAddCubit, QuickAddState>(
                            bloc: cubit,
                            buildWhen: (QuickAddState p, QuickAddState c) =>
                                p.billType != c.billType ||
                                p.sessionMode != c.sessionMode ||
                                p.orderContext != c.orderContext ||
                                p.orderAction != c.orderAction,
                            builder: (BuildContext context, QuickAddState s) {
                              return _buildPublicBillTypeTabs(
                                cubit: cubit,
                                state: s,
                                surfaces: surfaces,
                              );
                            },
                          ),
                          const SizedBox(height: 8.0),
                          // 【零断焦铁律】算式输入框恒定锚定于唯一金额主舞台内此节点路径！
                          _buildHeroAmountStageAndFxSection(
                            cubit: cubit,
                            semantic: semantic,
                            surfaces: surfaces,
                            expandedScale: expandedScale,
                          ),
                        ],
                      ),

                      const SizedBox(height: 8.0),

                      // ── 中部独立滚动分组白卡表单区（仅用户真实手指纵向拖拽时自动收起数字键盘） ──
                      ConstrainedBox(
                        constraints:
                            BoxConstraints(maxHeight: middleFormMaxHeight),
                        child: NotificationListener<ScrollNotification>(
                          onNotification: (ScrollNotification notification) {
                            if (_isKeypadExpanded &&
                                notification.metrics.axis == Axis.vertical &&
                                notification is ScrollUpdateNotification &&
                                notification.dragDetails != null &&
                                (notification.scrollDelta ?? 0.0) > 2.0) {
                              collapseKeypad();
                            }
                            return false;
                          },
                          child: SingleChildScrollView(
                            key: const ValueKey<String>(
                              'stable_editor_form_scroll',
                            ),
                            controller: widget.controllers.formScrollCtrl,
                            physics: usePinnedTopAndBottom
                                ? const ClampingScrollPhysics()
                                : const NeverScrollableScrollPhysics(),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: (usePinnedTopAndBottom &&
                                        middleFormMaxHeight.isFinite)
                                    ? middleFormMaxHeight + 16.0
                                    : 0.0,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  BlocBuilder<QuickAddCubit, QuickAddState>(
                                    bloc: cubit,
                                    builder: (
                                      BuildContext context,
                                      QuickAddState s,
                                    ) {
                                      final bool hasSessionBanner =
                                          s.isCopyMode ||
                                              s.isEditMode ||
                                              s.isOrderV2Mode;
                                      return Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: <Widget>[
                                          QuickAddDraftAndRecoveryPanel(
                                            state: s,
                                            cubit: cubit,
                                          ),
                                          if (hasSessionBanner)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                bottom: 8.0,
                                              ),
                                              child: QuickAddSessionModeBanner(
                                                state: s,
                                                cubit: cubit,
                                                onDiscardCopyFallback: widget
                                                    .onDiscardCopyRequested,
                                              ),
                                            ),
                                        ],
                                      );
                                    },
                                  ),
                                  BlocBuilder<QuickAddCubit, QuickAddState>(
                                    bloc: cubit,
                                    builder: (
                                      BuildContext context,
                                      QuickAddState s,
                                    ) {
                                      return QuickAddStructuredFormSections(
                                        state: s,
                                        cubit: cubit,
                                        inlineNoteField: _buildInlineNoteField(
                                          cubit: cubit,
                                          surfaces: surfaces,
                                        ),
                                        onDiscardCopyFallback:
                                            widget.onDiscardCopyRequested,
                                        onNonAmountControlInteract:
                                            collapseKeypad,
                                        onAmountSlotInteract: () {
                                          if (widget.controllers.noteFocusNode
                                              .hasFocus) {
                                            widget.controllers.noteFocusNode
                                                .unfocus();
                                          }
                                          if (!_isKeypadExpanded) {
                                            setState(
                                              () => _isKeypadExpanded = true,
                                            );
                                          }
                                        },
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 8.0),

                      // ── 底部一体化 4 列算式数字键盘 vs 56pt 紧凑常驻双按钮底栏 ──
                      BlocBuilder<QuickAddCubit, QuickAddState>(
                        bloc: cubit,
                        builder: (BuildContext context, QuickAddState s) {
                          final (String rawExpr, String evalPreview) =
                              s.activeKeypadEchoPair;
                          final String commitBtnLabel = s.isEditMode
                              ? '保存修改'
                              : (s.isSubmitting ? '提交中' : '完成入账');

                          if (_isKeypadExpanded) {
                            return HigNumericKeypad(
                              expressionPreview: rawExpr,
                              evaluatedPreview: evalPreview,
                              commitLabel: commitBtnLabel,
                              commitEnabled: !s.isCommitHardDisabled,
                              onKeyTap: _handleKeypadKey,
                              onEvaluateTap: _handleEvaluateEquals,
                              onCommitTap: _handleCommit,
                              onCollapseTap: collapseKeypad,
                            );
                          }

                          if (bottomSystemKeyboardInset > 100.0) {
                            return const SizedBox.shrink();
                          }

                          return _buildCollapsedStickyActionBar(
                            state: s,
                            commitBtnLabel: commitBtnLabel,
                            surfaces: surfaces,
                            expandedScale: expandedScale,
                          );
                        },
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildCollapsedStickyActionBar({
    required QuickAddState state,
    required String commitBtnLabel,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
  }) {
    final bool canCommit = !state.isCommitHardDisabled;
    final bool showRecordAnother = !state.isEditMode;

    return ConstrainedBox(
      key: const ValueKey<String>('quick_add_collapsed_sticky_action_bar'),
      constraints: const BoxConstraints(minHeight: 56.0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: surfaces.cardPrimary,
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(color: surfaces.cardDivider),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
          child: (!showRecordAnother || expandedScale)
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (showRecordAnother) ...<Widget>[
                      HigButton(
                        key: const ValueKey<String>(
                          'quick_add_record_another_btn',
                        ),
                        label: '再记一笔',
                        variant: HigButtonVariant.secondary,
                        isBlindHighFrequency: true,
                        expandFullWidth: true,
                        onPressed: canCommit ? _handleRecordAnother : null,
                      ),
                      const SizedBox(height: 6.0),
                    ],
                    HigButton(
                      key: const ValueKey<String>(
                        'quick_add_collapsed_commit_btn',
                      ),
                      label: commitBtnLabel,
                      isBlindHighFrequency: true,
                      expandFullWidth: true,
                      onPressed: canCommit ? _handleCommit : null,
                    ),
                  ],
                )
              : Row(
                  children: <Widget>[
                    Expanded(
                      flex: 2,
                      child: HigButton(
                        key: const ValueKey<String>(
                          'quick_add_record_another_btn',
                        ),
                        label: '再记一笔',
                        variant: HigButtonVariant.secondary,
                        isBlindHighFrequency: true,
                        expandFullWidth: true,
                        onPressed: canCommit ? _handleRecordAnother : null,
                      ),
                    ),
                    const SizedBox(width: 10.0),
                    Expanded(
                      flex: 3,
                      child: HigButton(
                        key: const ValueKey<String>(
                          'quick_add_collapsed_commit_btn',
                        ),
                        label: commitBtnLabel,
                        isBlindHighFrequency: true,
                        expandFullWidth: true,
                        onPressed: canCommit ? _handleCommit : null,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  /// 极简去框化顶栏：左侧无框轻图标 `×`（`>= 44×44pt`）、中部安静 12pt 账本副标题、右侧无框轻量 `暂存` 文字按钮（`>= 44×44pt`）。
  Widget _buildHeaderBar({
    required QuickAddCubit cubit,
    required FortuneSurfacePalette surfaces,
  }) {
    final bool hasEncryptedStore = cubit.encryptedDraftAndPendingStore != null;

    return BlocBuilder<QuickAddCubit, QuickAddState>(
      bloc: cubit,
      buildWhen: (QuickAddState p, QuickAddState c) =>
          p.isVisitorDraftFrozen != c.isVisitorDraftFrozen ||
          p.sessionMode != c.sessionMode,
      builder: (BuildContext context, QuickAddState s) {
        final bool canStashDraft =
            hasEncryptedStore && !s.isVisitorDraftFrozen && !s.isCopyMode;

        return Row(
          children: <Widget>[
            if (widget.showCollapseButton)
              HigTouchTarget(
                key: const ValueKey<String>('stable_editor_collapse_btn'),
                semanticsLabel: '收起记账台',
                onTap: _handleCollapseTap,
                child: Center(
                  child: Icon(
                    Icons.close_rounded,
                    size: 22.0,
                    color: surfaces.secondaryInk,
                  ),
                ),
              )
            else if (canStashDraft)
              const SizedBox(
                width: HigTouchTargets.minInteractiveDimension,
                height: HigTouchTargets.minInteractiveDimension,
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6.0),
                child: BalancedCjkLabel(
                  widget.activeBookTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w500,
                    color: surfaces.mutedInk,
                  ),
                ),
              ),
            ),
            if (canStashDraft)
              HigTouchTarget(
                key: const ValueKey<String>('quick_add_stash_draft_btn'),
                semanticsLabel: '暂存草稿',
                onTap: cubit.stashOrArbitrateCurrentDraft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Center(
                    child: BalancedCjkLabel(
                      '暂存',
                      style: TextStyle(
                        fontSize: 14.0,
                        fontWeight: FontWeight.w600,
                        color: surfaces.secondaryInk,
                      ),
                    ),
                  ),
                ),
              )
            else if (widget.showCollapseButton)
              const SizedBox(
                width: HigTouchTargets.minInteractiveDimension,
                height: HigTouchTargets.minInteractiveDimension,
              ),
          ],
        );
      },
    );
  }

  /// 纯粹对称三态模式滑轨 `[支出 | 收入 | 转账]`（移除新建顶栏未启用的「收益」Tab；编辑/复制历史 `type=5` 等类型时展示只读标题）。
  Widget _buildPublicBillTypeTabs({
    required QuickAddCubit cubit,
    required QuickAddState state,
    required FortuneSurfacePalette surfaces,
  }) {
    final bool isStandardPublicThreeTab =
        state.billType == 1 || state.billType == 2 || state.billType == 3;
    if (!state.isEditMode && !state.isOrderV2Mode && isStandardPublicThreeTab) {
      const List<(int, String)> tabs = <(int, String)>[
        (1, '支出'),
        (2, '收入'),
        (3, '转账'),
      ];
      return HigSegmentedControl<int>(
        key: const ValueKey<String>('editor_bill_type_segmented_control'),
        selectedValue: state.billType,
        onChanged: cubit.switchPublicBillTypeTab,
        items: <HigSegmentItem<int>>[
          for (final (int code, String title) in tabs)
            HigSegmentItem<int>(
              value: code,
              label: title,
              itemKey: ValueKey<String>('editor_bill_type_$code'),
            ),
        ],
      );
    }

    final String readOnlyModeTitle = state.isEditMode
        ? '编辑${state.capability.labelZh}'
        : (state.isCopyMode
            ? '复制${state.capability.labelZh}'
            : (state.orderAction?.labelZh ?? state.capability.labelZh));

    return DecoratedBox(
      key: const ValueKey<String>('editor_bill_type_readonly_title'),
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(10.0),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
        child: Center(
          child: BalancedCjkLabel(
            readOnlyModeTitle,
            style: TextStyle(
              fontSize: 13.0,
              fontWeight: FontWeight.w600,
              color: surfaces.secondaryInk,
            ),
          ),
        ),
      ),
    );
  }

  /// 全屏唯一大字号金额主舞台（Hero Amount Stage）+ 按需渐进净额摘要与外币折算。
  Widget _buildHeroAmountStageAndFxSection({
    required QuickAddCubit cubit,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
  }) {
    return BlocBuilder<QuickAddCubit, QuickAddState>(
      bloc: cubit,
      builder: (BuildContext context, QuickAddState s) {
        return BlocBuilder<AmountMaskCubit, AmountMaskState>(
          builder: (BuildContext context, AmountMaskState maskState) {
            final bool hidden = maskState.hideAmounts;
            final AmountPrivacyMasker masker = maskState.masker;
            if (hidden) {
              final String target =
                  widget.controllers.amountCtrl.text.trim().isEmpty
                      ? ''
                      : AmountPrivacyMasker.maskedToken;
              if (_maskedAmountReadOnlyCtrl.text != target) {
                _maskedAmountReadOnlyCtrl.value =
                    TextEditingValue(text: target);
              }
            }

            final String currencySymbol = resolveQuickAddCurrencySymbol(
              s.liveEquationSummary.accountCurrency,
            );
            final bool hasMainFormula =
                HigNumericKeypad.hasPendingOperator(s.mainExpression);
            final String mainEvaluatedText = _heroEvaluator
                    .evaluate(s.mainExpression)
                    .fixed2OrNull ??
                '0.00';

            final bool isEditingNonMainSlot =
                s.keypadFocusSlot != QuickAddKeypadFocusSlot.mainAmount;
            final String? activeFocusHint = switch (s.keypadFocusSlot) {
              QuickAddKeypadFocusSlot.mainAmount => null,
              QuickAddKeypadFocusSlot.discount => '正在输入优惠金额',
              QuickAddKeypadFocusSlot.fee => '正在输入手续费',
              QuickAddKeypadFocusSlot.splitRow =>
                '正在输入拆分明细 ${s.focusedSplitRowIndex + 1} 金额',
              QuickAddKeypadFocusSlot.transferConvertedAmount =>
                '正在输入转入折算额',
            };
            final (String activeSlotExpr, String activeSlotEval) =
                s.activeKeypadEchoPair;

            final double heroFontSize = expandedScale ? 22.0 : 34.0;
            final TextStyle activeAmountInputStyle = hasMainFormula
                ? TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: surfaces.secondaryInk,
                    fontFeatures: HigTextStyles.tabularFigureFeatures,
                  )
                : TextStyle(
                    fontSize: heroFontSize,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    color: surfaces.primaryInk,
                    fontFeatures: HigTextStyles.tabularFigureFeatures,
                  );

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => expandKeypadForAmountInput(
                    QuickAddKeypadFocusSlot.mainAmount,
                  ),
                  child: DecoratedBox(
                    key: const ValueKey<String>('quick_add_hero_amount_stage'),
                    decoration: BoxDecoration(
                      color: surfaces.cardPrimary,
                      borderRadius: BorderRadius.circular(16.0),
                      border: Border.all(color: surfaces.cardDivider),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 10.0,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          if (isEditingNonMainSlot && activeFocusHint != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4.0),
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: BalancedCjkLabel(
                                      activeFocusHint,
                                      style: TextStyle(
                                        fontSize: 12.0,
                                        fontWeight: FontWeight.w500,
                                        color: semantic.focusBlue.foreground,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    hidden
                                        ? AmountPrivacyMasker.maskedToken
                                        : (activeSlotExpr.trim().isEmpty
                                            ? '0.00'
                                            : (HigNumericKeypad
                                                    .hasPendingOperator(
                                              activeSlotExpr,
                                            )
                                                ? '$activeSlotExpr = $activeSlotEval'
                                                : activeSlotExpr)),
                                    style: TextStyle(
                                      fontSize: 12.0,
                                      fontWeight: FontWeight.w600,
                                      color: semantic.focusBlue.foreground,
                                      fontFeatures:
                                          HigTextStyles.tabularFigureFeatures,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Row(
                            children: <Widget>[
                              ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 56.0),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    currencySymbol,
                                    style: TextStyle(
                                      fontSize: expandedScale ? 18.0 : 22.0,
                                      fontWeight: FontWeight.w600,
                                      color: surfaces.secondaryInk,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8.0),
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: <Widget>[
                                    // 恒定索引 0：永不随算式态/防窥态/姿态增删移位，100% 保护 EditableTextState 零重建！
                                    Semantics(
                                      label: hidden
                                          ? AmountPrivacyMasker
                                              .hiddenSemanticsZh
                                          : null,
                                      excludeSemantics: hidden,
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minWidth: 120.0,
                                          minHeight: HigTouchTargets
                                              .minBlindControlDimension,
                                        ),
                                        child: TextField(
                                          key: const ValueKey<String>(
                                            'stable_editor_amount_textfield',
                                          ),
                                          controller: hidden
                                              ? _maskedAmountReadOnlyCtrl
                                              : widget.controllers.amountCtrl,
                                          focusNode:
                                              widget.controllers.amountFocusNode,
                                          readOnly: hidden,
                                          keyboardType: TextInputType.text,
                                          textAlign: TextAlign.end,
                                          onTap: () =>
                                              expandKeypadForAmountInput(
                                            QuickAddKeypadFocusSlot.mainAmount,
                                          ),
                                          style: activeAmountInputStyle,
                                          decoration: InputDecoration(
                                            hintText: hidden
                                                ? AmountPrivacyMasker
                                                    .maskedToken
                                                : '0.00',
                                            hintMaxLines: 2,
                                            hintStyle: TextStyle(
                                              fontSize: heroFontSize,
                                              fontWeight: FontWeight.w700,
                                              height: 1.15,
                                              color: surfaces.placeholderInk,
                                              fontFeatures: HigTextStyles
                                                  .tabularFigureFeatures,
                                            ),
                                            isDense: true,
                                            border: InputBorder.none,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                              vertical:
                                                  hasMainFormula ? 2.0 : 6.0,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (hasMainFormula)
                                      Semantics(
                                        label: masker.formatSemanticsLabel(
                                          visibleLabel:
                                              '实时计算结果 $mainEvaluatedText',
                                        ),
                                        excludeSemantics: true,
                                        child: Text(
                                          hidden
                                              ? AmountPrivacyMasker.maskedToken
                                              : mainEvaluatedText,
                                          key: const ValueKey<String>(
                                            'quick_add_hero_evaluated_amount',
                                          ),
                                          textAlign: TextAlign.end,
                                          style: TextStyle(
                                            fontSize: heroFontSize,
                                            fontWeight: FontWeight.w700,
                                            height: 1.15,
                                            color: surfaces.primaryInk,
                                            fontFeatures: HigTextStyles
                                                .tabularFigureFeatures,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                QuickAddLiveEquationAndFxPanel(
                  state: s,
                  cubit: cubit,
                  posture: widget.posture,
                  onTapEquationOrFocusSlot: expandKeypadForAmountInput,
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// 内联于第一组核心白卡第 4 行的无框备注输入框（由宿主级 `GlobalKey` 锚定保障全姿态零断焦）。
  Widget _buildInlineNoteField({
    required QuickAddCubit cubit,
    required FortuneSurfacePalette surfaces,
  }) {
    return KeyedSubtree(
      key: _noteFieldSubtreeKey,
      child: BlocBuilder<QuickAddCubit, QuickAddState>(
        bloc: cubit,
        buildWhen: (QuickAddState p, QuickAddState c) =>
            p.orderAction != c.orderAction,
        builder: (BuildContext context, QuickAddState s) {
          return ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: 120.0,
              minHeight: HigTouchTargets.minInteractiveDimension,
            ),
            child: TextField(
              key: const ValueKey<String>('stable_editor_note_textfield'),
              controller: widget.controllers.noteCtrl,
              focusNode: widget.controllers.noteFocusNode,
              keyboardType: TextInputType.text,
              onTap: collapseKeypad,
              style: TextStyle(
                fontSize: 14.0,
                color: surfaces.primaryInk,
              ),
              decoration: InputDecoration(
                hintText: s.isWriteOffAction
                    ? '请填写核销或债务豁免原因（必填）'
                    : '添加备注...',
                hintMaxLines: 2,
                hintStyle: TextStyle(
                  fontSize: 13.5,
                  color: surfaces.placeholderInk,
                ),
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12.0),
              ),
            ),
          );
        },
      ),
    );
  }
}

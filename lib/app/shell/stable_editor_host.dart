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

/// 根级唯一常驻极速记账编辑宿主（`StableEditorHost` · 对齐《卷 C-01 §5 UML 图 4 / §8.1 图 8A》、门禁 `G-M1-02`、`G-M3-02`、`UI-P2` 与 `UI-P3`）。
///
/// 【工程约束 / 防误报】
/// 1. 整个组件树内部从根容器 `DecoratedBox(key: ValueKey('stable_editor_host_surface'))`
///    到算式框 `TextField(key: ValueKey('stable_editor_amount_textfield'))`（锚定于顶部常驻区）与备注框
///    `TextField(key: ValueKey('stable_editor_note_textfield'))`（锚定于中部可滚动表单区）的 Widget 层级路径在全部 6 组布局 Profile、
///    `1.0x ~ 3.0x` 全字阶以及数字键盘展开/收起两种交互态下保持 **100% 恒定**，
///    确保 `EditableTextState` 重建次数恒为 `0`（`G-M1-02`）；
/// 2. 控制器同步采用 `controllerSyncNonce` 单向脉冲机制：用户键盘输入算式或中文备注处于 IME 未上屏 `composing` 组合期时，
///    仅向 `QuickAddCubit` 同步字符串快照而绝不反向重写 `TextEditingValue`，确保光标选区与 `composing` `0` 丢失；
/// 3. 智能数字键盘退让状态机（`_isKeypadExpanded`）：
///    - 初次打开、编辑唤起或点击「再记一笔」时恢复展开数字键盘；主动点击顶部金额/算式栏及附加费算式槽时展开数字键盘（并自动释放文本焦点，杜绝双键盘叠罗汉）；
///    - 点击「完成入账 / 保存修改」成功后，非驻留抽屉（手机/双栏 Slide-Over）自动收起，三栏常驻工作台重置键盘就绪下一笔；
///    - 点击中部表单任意非金额控件、聚焦备注等文本框、用户在纵向轴真实拖拽滚动中部表单（`Axis.vertical && dragDetails != null`）
///      或点击「收起键盘 ▾」时立即收起数字键盘，并在底部露出 `56pt` 紧凑常驻提交栏（「再记一笔」+「完成入账 / 保存修改」，按钮高度均 `>= 48pt`）；
///    - 「收起键盘 ▾」把手严格独立于 `HigNumericKeypad` 外部渲染，确保 `HigNumericKeypad` 内部恒保持精确 16 枚 `HigTouchTarget`（`G-M1-02`）。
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
  late final TextEditingController _maskedAmountReadOnlyCtrl;
  ActiveScopeCubit? _fallbackOwnedScopeCubit;
  QuickAddCubit? _fallbackOwnedQuickAddCubit;
  bool _isApplyingProgrammaticSync = false;
  bool _isKeypadExpanded = true;

  /// 当前底部数字键盘是否处于展开态（供 `UI-P2` / `UI-P3` 门禁与外壳读取）。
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

  /// 用户点击顶部金额框/等式栏或算式聚焦槽位时，收起文本输入焦点并恢复展开底部数字键盘。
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

  /// 用户点选分类/账户/标签/日期/商户/成员等非金额控件、向下滚动表单或点击「收起键盘 ▾」时立即收起数字键盘。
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

  /// 【P1-7】点击「完成入账 / 保存修改」：成功后非驻留态抽屉自动收起，三栏常驻工作台重置键盘准备下一笔。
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

  /// 【P1-7】点击「再记一笔」：提交当前流水后保持记账抽屉打开，清空金额/备注并自动重新展开数字键盘。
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
    final AppLocalizations l10n = AppLocalizations.of(context);
    const HigTextStyles textStyles = HigTextStyles();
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
            final bool usePinnedTopAndBottom = !expandedScale &&
                box.maxHeight.isFinite &&
                box.maxHeight >= 540.0;

            final QuickAddState snap = cubit.state;
            final bool hasFocusBar = !snap.isOrderV2Mode &&
                snap.capability.extrasPolicy != ExtrasSupportPolicy.forbidden &&
                (snap.discountEnabled || snap.feeEnabled);
            final bool hasFxBox =
                snap.liveEquationSummary.isCrossCurrencyAccount ||
                    (!snap.accountsLoaded &&
                        !QuickAddLiveEquationAndFxPanel
                            .activeScopeCubitHasSession(context));
            final double estimatedPinnedTopHeight = 204.0 +
                (hasFocusBar ? 48.0 : 0.0) +
                (hasFxBox ? 48.0 : 0.0);
            final double estimatedBottomHeight = _isKeypadExpanded
                ? 334.0
                : (bottomSystemKeyboardInset > 100.0 ? 8.0 : 66.0);

            final double middleFormMaxHeight = usePinnedTopAndBottom
                ? math.max(
                    124.0,
                    box.maxHeight -
                        24.0 -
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
                  // ── 顶部常驻锁定区（拖拽指示条 + 标题/暂存/关闭 + 四模式滑轨 + 实时金额与等式栏） ──
                  Column(
                    key: const ValueKey<String>('stable_editor_pinned_top_zone'),
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (!widget.posture.isEditorAlwaysResident)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6.0),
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
                        l10n: l10n,
                        semantic: semantic,
                        surfaces: surfaces,
                        textStyles: textStyles,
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
                      // 【零断焦铁律】算式输入框恒定锚定于此节点路径！
                      _buildAmountAndFxInputSection(
                        cubit: cubit,
                        semantic: semantic,
                        surfaces: surfaces,
                      ),
                    ],
                  ),

                  const SizedBox(height: 8.0),

                  // ── 中部独立滚动表单区（仅用户真实手指纵向拖拽下滑浏览更多字段时自动收起数字键盘） ──
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: middleFormMaxHeight),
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
                        key: const ValueKey<String>('stable_editor_form_scroll'),
                        controller: widget.controllers.formScrollCtrl,
                        physics: usePinnedTopAndBottom
                            ? const ClampingScrollPhysics()
                            : const NeverScrollableScrollPhysics(),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            BlocBuilder<QuickAddCubit, QuickAddState>(
                              bloc: cubit,
                              builder: (BuildContext context, QuickAddState s) {
                                final bool hasSessionBanner = s.isCopyMode ||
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
                                        padding:
                                            const EdgeInsets.only(bottom: 8.0),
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
                            BlocBuilder<QuickAddCubit, QuickAddState>(
                              bloc: cubit,
                              builder: (BuildContext context, QuickAddState s) {
                                return QuickAddStructuredFormSections(
                                  state: s,
                                  cubit: cubit,
                                  onDiscardCopyFallback:
                                      widget.onDiscardCopyRequested,
                                  onNonAmountControlInteract: collapseKeypad,
                                  onAmountSlotInteract: () {
                                    if (widget
                                        .controllers.noteFocusNode.hasFocus) {
                                      widget.controllers.noteFocusNode
                                          .unfocus();
                                    }
                                    if (!_isKeypadExpanded) {
                                      setState(() => _isKeypadExpanded = true);
                                    }
                                  },
                                );
                              },
                            ),
                            const SizedBox(height: 8.0),
                            // 【零断焦铁律】备注输入框恒定锚定于此节点路径！
                            _buildNoteField(
                              cubit: cubit,
                              semantic: semantic,
                              surfaces: surfaces,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8.0),

                  // ── 底部算式数字键盘 vs 56pt 紧凑常驻提交栏 ──
                  BlocBuilder<QuickAddCubit, QuickAddState>(
                    bloc: cubit,
                    builder: (BuildContext context, QuickAddState s) {
                      final (String rawExpr, String evalPreview) =
                          s.activeKeypadEchoPair;
                      final String commitBtnLabel = s.isEditMode
                          ? '保存修改'
                          : (s.isSubmitting ? '提交中' : '完成入账');

                      if (_isKeypadExpanded) {
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Align(
                              alignment: Alignment.centerRight,
                              child: HigTouchTarget(
                                key: const ValueKey<String>(
                                  'quick_add_collapse_keypad_btn',
                                ),
                                semanticsLabel: '收起数字键盘',
                                onTap: collapseKeypad,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: surfaces.insetSurface,
                                    borderRadius: BorderRadius.circular(10.0),
                                    border: Border.all(
                                      color: surfaces.cardDivider,
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10.0,
                                      vertical: 6.0,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        BalancedCjkLabel(
                                          '收起键盘',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: surfaces.secondaryInk,
                                          ),
                                        ),
                                        const SizedBox(width: 2.0),
                                        Icon(
                                          Icons.keyboard_arrow_down,
                                          size: 16.0,
                                          color: surfaces.secondaryInk,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4.0),
                            HigNumericKeypad(
                              expressionPreview: rawExpr,
                              evaluatedPreview: evalPreview,
                              commitLabel: commitBtnLabel,
                              commitEnabled: !s.isCommitHardDisabled,
                              onKeyTap: _handleKeypadKey,
                              onEvaluateTap: _handleEvaluateEquals,
                              onCommitTap: _handleCommit,
                            ),
                          ],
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

  Widget _buildHeaderBar({
    required QuickAddCubit cubit,
    required AppLocalizations l10n,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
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

        return Wrap(
          spacing: 8.0,
          runSpacing: 6.0,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: <Widget>[
            BalancedCjkLabel(
              '${l10n.quickAddTodayWorkbench} · ${widget.activeBookTitle}',
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (canStashDraft)
                  HigActionChip(
                    key: const ValueKey<String>('quick_add_stash_draft_btn'),
                    label: '暂存',
                    semanticCard: semantic.focusBlue,
                    onTap: () => cubit.stashOrArbitrateCurrentDraft(),
                  ),
                if (canStashDraft && widget.showCollapseButton)
                  const SizedBox(width: 6.0),
                if (widget.showCollapseButton)
                  HigIconButton(
                    key: const ValueKey<String>('stable_editor_collapse_btn'),
                    icon: Icons.close,
                    semanticsLabel: '收起记账台',
                    minDimension: HigTouchTargets.minBlindControlDimension,
                    onPressed: _handleCollapseTap,
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildPublicBillTypeTabs({
    required QuickAddCubit cubit,
    required QuickAddState state,
    required FortuneSemanticTheme semantic,
  }) {
    const List<(int, String)> tabs = <(int, String)>[
      (1, '支出'),
      (2, '收入'),
      (3, '转账'),
      (5, '收益'),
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
            minHeight: HigTouchTargets.minBlindControlDimension,
          ),
          child: TextField(
            key: const ValueKey<String>('stable_editor_amount_textfield'),
            controller: hidden
                ? _maskedAmountReadOnlyCtrl
                : widget.controllers.amountCtrl,
            focusNode: widget.controllers.amountFocusNode,
            readOnly: hidden,
            keyboardType: TextInputType.text,
            onTap: () => expandKeypadForAmountInput(
              QuickAddKeypadFocusSlot.mainAmount,
            ),
            style: TextStyle(
              fontSize: 18.0,
              fontWeight: FontWeight.w700,
              color: surfaces.primaryInk,
              fontFeatures: HigTextStyles.tabularFigureFeatures,
            ),
            decoration: InputDecoration(
              hintText: hidden
                  ? AmountPrivacyMasker.maskedToken
                  : '输入金额或算式（如 36+12）',
              hintMaxLines: 2,
              hintStyle: TextStyle(
                fontSize: 13.0,
                color: surfaces.placeholderInk,
              ),
              filled: true,
              fillColor: surfaces.cardPrimary,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 12.0,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.0),
                borderSide: BorderSide(
                  color: _isKeypadExpanded
                      ? semantic.focusBlue.foreground
                      : surfaces.inputBorder,
                ),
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
                  onTapEquationOrFocusSlot: expandKeypadForAmountInput,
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
    return BlocBuilder<QuickAddCubit, QuickAddState>(
      bloc: cubit,
      buildWhen: (QuickAddState p, QuickAddState c) =>
          p.orderAction != c.orderAction,
      builder: (BuildContext context, QuickAddState s) {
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
                fontSize: 13.0,
                color: surfaces.placeholderInk,
              ),
              filled: true,
              fillColor: surfaces.insetSurface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 11.0,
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
      },
    );
  }
}

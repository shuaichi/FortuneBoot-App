import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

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

/// 根级唯一常驻极速记账编辑宿主（`StableEditorHost` · `UI-P5` Apple HIG / Cupertino 光学质感与物理动效全面升级）。
///
/// 【工程约束 / 防误报】
/// 1. 从根容器 `DecoratedBox(key: ValueKey('stable_editor_host_surface'))` 到唯一金额主舞台输入框
///    `TextField(key: ValueKey('stable_editor_amount_textfield'))` 的祖先层级在全部 6 组布局 Profile 下恒定不变，
///    且内联于第一组核心白卡第 4 行的备注输入框 `TextField(key: ValueKey('stable_editor_note_textfield'))` 由宿主级唯一 `GlobalKey` 锚定，
///    确保在全姿态、`1.0x ~ 3.0x` 全字阶、分栏模式切换与数字键盘展开/收起交互态下 `EditableTextState` 重建次数恒为 `0`；
/// 2. 抽屉/工作台画布统一采用 Apple 系统分组浅灰底（亮色 `#F2F2F7`，暗色 `#000000` / `#121214`），使无框 `#FFFFFF`/`#1C1C1E` 超椭圆白卡自然浮起；
/// 3. 顶栏采用 `BackdropFilter(sigma=24)` + `92%` `#F9F9FB`/`#141416` 毛玻璃漫射层 + `36×5pt` 胶囊抓手 + 右上角 `30×30pt` 实心灰圆 `✕`（`44×44pt` 热区）；
/// 4. 雕塑感 Hero 金额主舞台（`39pt` `FontWeight.w700` `letterSpacing: -1.0` 等宽对齐 + 方向语义微标 + 静态受控焦点竖标，零无限 `repeat()` 动画卡死风险）。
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
    this.onCreateFirstAccountRequested,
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
  final Future<void> Function({required bool forTransferTarget})?
      onCreateFirstAccountRequested;

  @override
  State<StableEditorHost> createState() => StableEditorHostState();
}

class StableEditorHostState extends State<StableEditorHost> {
  static const ExpressionAstEvaluator _heroEvaluator = ExpressionAstEvaluator();

  final GlobalKey _titleFieldSubtreeKey =
      GlobalKey(debugLabel: 'StableEditorInlineTitleSubtreeKey');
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
      if (widget.controllers.titleCtrl.text.isNotEmpty &&
          cubit.state.customTitle.isEmpty) {
        cubit.onUserEditedCustomTitle(widget.controllers.titleCtrl.text);
      } else if (cubit.state.customTitle.isNotEmpty &&
          widget.controllers.titleCtrl.text != cubit.state.customTitle) {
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
    reg.titleCtrl.addListener(_onTitleCtrlChanged);
    reg.noteCtrl.addListener(_onNoteCtrlChanged);
    reg.titleFocusNode.addListener(_onInlineTextFocusChanged);
    reg.noteFocusNode.addListener(_onInlineTextFocusChanged);
  }

  void _detachControllerListeners(EditorControllerRegistry reg) {
    reg.amountCtrl.removeListener(_onAmountCtrlChanged);
    reg.titleCtrl.removeListener(_onTitleCtrlChanged);
    reg.noteCtrl.removeListener(_onNoteCtrlChanged);
    reg.titleFocusNode.removeListener(_onInlineTextFocusChanged);
    reg.noteFocusNode.removeListener(_onInlineTextFocusChanged);
  }

  bool get _hasInlineTextFocus =>
      widget.controllers.titleFocusNode.hasFocus ||
      widget.controllers.noteFocusNode.hasFocus;

  void _unfocusInlineTextFields() {
    if (widget.controllers.titleFocusNode.hasFocus) {
      widget.controllers.titleFocusNode.unfocus();
    }
    if (widget.controllers.noteFocusNode.hasFocus) {
      widget.controllers.noteFocusNode.unfocus();
    }
  }

  void _onInlineTextFocusChanged() {
    if (!mounted) {
      return;
    }
    if (_hasInlineTextFocus && _isKeypadExpanded) {
      setState(() => _isKeypadExpanded = false);
    }
  }

  /// 当从关闭态重新唤起记账抽屉（新建或编辑）时，释放上一轮残留标题/备注焦点并恢复默认展开数字键盘待输金额。
  void resetKeypadExpandedForSession() {
    if (!mounted) {
      return;
    }
    _unfocusInlineTextFields();
    if (!_isKeypadExpanded) {
      setState(() => _isKeypadExpanded = true);
    }
  }

  /// 当重新唤起记账抽屉且当前没有活跃的标题/备注文本焦点时，恢复默认展开数字键盘待输金额（不打断既有 IME 焦点）。
  void expandKeypadIfNoTextFocus() {
    if (!mounted || _hasInlineTextFocus) {
      return;
    }
    if (!_isKeypadExpanded) {
      setState(() => _isKeypadExpanded = true);
    }
  }

  /// 用户点击顶部金额主舞台或算式聚焦槽位时，收起文本输入焦点并恢复展开底部数字键盘。
  void expandKeypadForAmountInput([QuickAddKeypadFocusSlot? targetSlot]) {
    _unfocusInlineTextFields();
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

  void _onTitleCtrlChanged() {
    if (_isApplyingProgrammaticSync || !mounted) {
      return;
    }
    quickAddCubit.onUserEditedCustomTitle(widget.controllers.titleCtrl.text);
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
      if (widget.controllers.titleCtrl.text != state.customTitle) {
        widget.controllers.titleCtrl.value = TextEditingValue(
          text: state.customTitle,
          selection: TextSelection.collapsed(offset: state.customTitle.length),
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
      _unfocusInlineTextFields();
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
      _unfocusInlineTextFields();
      if (!_isKeypadExpanded) {
        setState(() => _isKeypadExpanded = true);
      }
    }
  }

  void _handleCollapseTap() {
    quickAddCubit.onEditorHostCollapsed();
    widget.onCollapseRequested?.call();
  }

  SemanticColorCard _resolveDirectionAccentCard(
    FortuneSemanticTheme semantic,
    QuickAddState s,
  ) {
    if (s.billType == 3) {
      return semantic.transferPurple;
    }
    if (s.billType == 2 || s.billType == 5) {
      return semantic.positiveInflow;
    }
    if (s.billType == 1) {
      return semantic.negativeOutflow;
    }
    if (s.capability.categoryTreeDomain == CategoryTreeDomain.income) {
      return semantic.positiveInflow;
    }
    if (s.isOrderV2Mode) {
      return semantic.orderIndigo;
    }
    return semantic.negativeOutflow;
  }

  String _resolveDirectionBadgeCaption(BuildContext context, QuickAddState s) {
    if (context.isEn) {
      return switch (s.billType) {
        1 => 'EXP',
        2 => 'INC',
        3 => 'XFER',
        5 => 'GAIN',
        _ => s.orderAction?.labelEn ?? s.capability.labelEn,
      };
    }
    return switch (s.billType) {
      1 => '支出',
      2 => '收入',
      3 => '转账',
      5 => '收益',
      _ => s.orderAction?.labelZh ?? s.capability.labelZh,
    };
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool isDark = semantic.brightness == Brightness.dark;
    final QuickAddCubit cubit = quickAddCubit;

    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;
    final MediaQueryData mq = MediaQuery.of(context);
    final double bottomSystemKeyboardInset = mq.viewInsets.bottom;
    final double topSafeInset = widget.posture.isEditorAlwaysResident
        ? HigSafeAreaMetrics.topInsetFrom(mq)
        : 0.0;
    final double bottomSafeInset = bottomSystemKeyboardInset > 100.0
        ? 0.0
        : HigSafeAreaMetrics.bottomInsetFrom(mq);

    // 响应式分组画布底色：跟随当前激活主题 surfaces.groupedCanvas（暗色抽屉态采用 surfaces.sheetNeutral）
    final Color studioCanvasBg = isDark
        ? (widget.posture.isEditorAlwaysResident
            ? surfaces.groupedCanvas
            : surfaces.sheetNeutral)
        : surfaces.groupedCanvas;

    final BorderRadius hostRadius = widget.posture.isEditorAlwaysResident
        ? BorderRadius.zero
        : const BorderRadius.vertical(top: Radius.circular(26.0));

    final Color headerGlassFill =
        surfaces.elevatedBarSurface.withValues(alpha: 0.92);
    final Color headerBottomLine = surfaces.cardDivider;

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
          color: studioCanvasBg,
          borderRadius: hostRadius,
          border: widget.posture.isEditorAlwaysResident
              ? Border(
                  left: BorderSide(
                    color: surfaces.cardDivider,
                    width: HigCupertinoMetrics.hairlineThickness,
                  ),
                )
              : (isDark
                  ? Border.all(
                      color: HigColorTokens.borderSubtleDark,
                      width: HigCupertinoMetrics.hairlineThickness,
                    )
                  : null),
          boxShadow: widget.posture.isEditorAlwaysResident
              ? null
              : <BoxShadow>[
                  BoxShadow(
                    color: HigColorTokens.oledCanvasDark
                        .withValues(alpha: isDark ? 0.50 : 0.14),
                    blurRadius: 28.0,
                    offset: const Offset(0.0, -4.0),
                  ),
                ],
        ),
        // 【零断焦铁律】无条件保留 ClipRRect 节点，确保全 6 组布局 Profile 下树深度完全一致！
        child: ClipRRect(
          borderRadius: hostRadius,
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
                    p.billType != c.billType ||
                    p.orderContext != c.orderContext ||
                    p.orderAction != c.orderAction,
                builder: (BuildContext context, QuickAddState snap) {
                  final QuickAddEquationSummary eq = snap.liveEquationSummary;
                  final bool hasMainFormula =
                      HigNumericKeypad.hasPendingOperator(snap.mainExpression);
                  final bool isEditingNonMainSlot = snap.keypadFocusSlot !=
                      QuickAddKeypadFocusSlot.mainAmount;
                  final bool hasNonZeroExtras =
                      !eq.discountTotal.isZero || !eq.feeTotal.isZero;
                  final bool isHalfFold = widget.posture.layoutProfile ==
                      LayoutProfile.foldableTabletopHalfOpened;
                  final bool supportsExtras = !snap.isOrderV2Mode &&
                      snap.capability.extrasPolicy !=
                          ExtrasSupportPolicy.forbidden;
                  final bool hasFxBox = eq.isCrossCurrencyAccount;

                  final double estimatedPinnedTopHeight = 208.0 +
                      topSafeInset +
                      (hasMainFormula ? 30.0 : 0.0) +
                      (isEditingNonMainSlot ? 24.0 : 0.0) +
                      (hasNonZeroExtras ? 26.0 : 0.0) +
                      ((isHalfFold && supportsExtras) ? 52.0 : 0.0) +
                      (hasFxBox ? 60.0 : 0.0);

                  final double estimatedBottomHeight = (_isKeypadExpanded
                          ? 282.0
                          : (bottomSystemKeyboardInset > 100.0 ? 8.0 : 68.0)) +
                      bottomSafeInset;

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
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        // ── 顶部常驻锁定区（磨砂毛玻璃漫射顶栏 + 物理阻尼分段栏 + 雕塑感 Hero 金额舞台） ──
                        Column(
                          key: const ValueKey<String>(
                            'stable_editor_pinned_top_zone',
                          ),
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            ClipRect(
                              child: BackdropFilter(
                                filter: ImageFilter.blur(
                                  sigmaX: 24.0,
                                  sigmaY: 24.0,
                                ),
                                child: DecoratedBox(
                                  key: const ValueKey<String>(
                                    'quick_add_vibrancy_sheet_header',
                                  ),
                                  decoration: BoxDecoration(
                                    color: headerGlassFill,
                                    border: Border(
                                      bottom: BorderSide(
                                        color: headerBottomLine,
                                        width:
                                            HigCupertinoMetrics.hairlineThickness,
                                      ),
                                    ),
                                  ),
                                  child: Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      12.0,
                                      (widget.posture.isEditorAlwaysResident
                                              ? 8.0
                                              : 6.0) +
                                          topSafeInset,
                                      12.0,
                                      10.0,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: <Widget>[
                                        if (!widget
                                            .posture.isEditorAlwaysResident)
                                          const Padding(
                                            padding: EdgeInsets.only(
                                              top: 2.0,
                                              bottom: 4.0,
                                            ),
                                            child: HigSheetGrabber(),
                                          ),
                                        _buildHeaderBar(
                                          cubit: cubit,
                                          semantic: semantic,
                                          surfaces: surfaces,
                                        ),
                                        const SizedBox(height: 6.0),
                                        BlocBuilder<QuickAddCubit,
                                            QuickAddState>(
                                          bloc: cubit,
                                          buildWhen: (
                                            QuickAddState p,
                                            QuickAddState c,
                                          ) =>
                                              p.billType != c.billType ||
                                              p.sessionMode != c.sessionMode ||
                                              p.orderContext !=
                                                  c.orderContext ||
                                              p.orderAction != c.orderAction,
                                          builder: (
                                            BuildContext context,
                                            QuickAddState s,
                                          ) {
                                            return _buildPublicBillTypeTabs(
                                              context: context,
                                              cubit: cubit,
                                              state: s,
                                              surfaces: surfaces,
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10.0),
                            // 【零断焦铁律】算式输入框恒定锚定于唯一金额主舞台内此节点路径！
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12.0),
                              child: _buildHeroAmountStageAndFxSection(
                                cubit: cubit,
                                semantic: semantic,
                                surfaces: surfaces,
                                isDark: isDark,
                                expandedScale: expandedScale,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 10.0),

                        // ── 中部独立滚动分组白卡表单区（仅用户真实手指纵向拖拽时自动收起数字键盘） ──
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12.0),
                          child: ConstrainedBox(
                            constraints:
                                BoxConstraints(maxHeight: middleFormMaxHeight),
                            child: NotificationListener<ScrollNotification>(
                              onNotification:
                                  (ScrollNotification notification) {
                                if (_isKeypadExpanded &&
                                    notification.metrics.axis ==
                                        Axis.vertical &&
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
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
                                                  padding:
                                                      const EdgeInsets.only(
                                                    bottom: 10.0,
                                                  ),
                                                  child:
                                                      QuickAddSessionModeBanner(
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
                                            inlineTitleField:
                                                _buildInlineTitleField(
                                              cubit: cubit,
                                              surfaces: surfaces,
                                            ),
                                            inlineNoteField:
                                                _buildInlineNoteField(
                                              cubit: cubit,
                                              surfaces: surfaces,
                                            ),
                                            onDiscardCopyFallback:
                                                widget.onDiscardCopyRequested,
                                            onNonAmountControlInteract:
                                                collapseKeypad,
                                            onCreateFirstAccountRequested: widget
                                                .onCreateFirstAccountRequested,
                                            onAmountSlotInteract: () {
                                              _unfocusInlineTextFields();
                                              if (!_isKeypadExpanded) {
                                                setState(
                                                  () =>
                                                      _isKeypadExpanded = true,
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
                        ),

                        const SizedBox(height: 10.0),

                        // ── 底部悬浮立体键帽数字键盘 vs 56pt 无框超椭圆双按钮底栏（220ms 丝滑阻尼过渡，零死锁） ──
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            10.0,
                            0.0,
                            10.0,
                            10.0 + bottomSafeInset,
                          ),
                          child: BlocBuilder<QuickAddCubit, QuickAddState>(
                            bloc: cubit,
                            builder: (BuildContext context, QuickAddState s) {
                              final (String rawExpr, String evalPreview) =
                                  s.activeKeypadEchoPair;
                              final String commitBtnLabel = s.isEditMode
                                  ? context.t('app.s_8c343773')
                                  : (s.isSubmitting
                                      ? context.t('app.s_aad31f38')
                                      : context.t('app.s_590a774c'));
                              final bool hasAuthSession =
                                  QuickAddLiveEquationAndFxPanel
                                      .activeScopeCubitHasSession(context);
                              final bool commitReady = s.isCommitReady(
                                hasAuthenticatedSession: hasAuthSession,
                              );

                              Widget bottomChild;
                              if (_isKeypadExpanded) {
                                bottomChild = HigNumericKeypad(
                                  key: const ValueKey<String>(
                                    'quick_add_expanded_keypad_dock',
                                  ),
                                  expressionPreview: rawExpr,
                                  evaluatedPreview: evalPreview,
                                  commitLabel: commitBtnLabel,
                                  commitEnabled: commitReady,
                                  onKeyTap: _handleKeypadKey,
                                  onEvaluateTap: _handleEvaluateEquals,
                                  onCommitTap: _handleCommit,
                                  onCollapseTap: collapseKeypad,
                                );
                              } else if (bottomSystemKeyboardInset > 100.0) {
                                bottomChild = const SizedBox.shrink(
                                  key: ValueKey<String>(
                                    'quick_add_ime_hidden_dock',
                                  ),
                                );
                              } else {
                                bottomChild = _buildCollapsedStickyActionBar(
                                  context: context,
                                  state: s,
                                  commitBtnLabel: commitBtnLabel,
                                  commitReady: commitReady,
                                  expandedScale: expandedScale,
                                );
                              }

                              // 仅对入场节点施加 220ms 物理阻尼高度与微淡入过渡，退场节点单帧立即卸载：
                              // 既消除 0ms 生硬跳变，又确保下滑收起键盘首帧不存在双套热区叠加或旧键盘残留。
                              return ClipRect(
                                child: AnimatedSize(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutQuart,
                                  alignment: Alignment.topCenter,
                                  child: TweenAnimationBuilder<double>(
                                    key: bottomChild.key,
                                    tween: Tween<double>(begin: 0.92, end: 1.0),
                                    duration: const Duration(milliseconds: 200),
                                    curve: Curves.easeOutCubic,
                                    builder: (
                                      BuildContext context,
                                      double progress,
                                      Widget? child,
                                    ) {
                                      return Opacity(
                                        opacity: progress.clamp(0.0, 1.0),
                                        child: child,
                                      );
                                    },
                                    child: bottomChild,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCollapsedStickyActionBar({
    required BuildContext context,
    required QuickAddState state,
    required String commitBtnLabel,
    required bool commitReady,
    required bool expandedScale,
  }) {
    final bool canCommit = commitReady;
    final bool showRecordAnother = !state.isEditMode;

    return ConstrainedBox(
      key: const ValueKey<String>('quick_add_collapsed_sticky_action_bar'),
      constraints: const BoxConstraints(minHeight: 56.0),
      child: HigGroupedSectionCard(
        squircleRadius: 24.0,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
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
                        label: context.t('app.s_642e9960'),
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
                        label: context.t('app.s_642e9960'),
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

  /// Apple Sheet 顶栏：左侧轻量果味 `暂存` 文字动作（`>= 44×44pt`）、居中静默账本名、右上角标志性 `30×30pt` 实心灰圆 `✕` 按钮（`44×44pt` 热区）。
  Widget _buildHeaderBar({
    required QuickAddCubit cubit,
    required FortuneSemanticTheme semantic,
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
            if (canStashDraft)
              HigTouchTarget(
                key: const ValueKey<String>('quick_add_stash_draft_btn'),
                semanticsLabel: context.t('app.s_1c26faf6'),
                onTap: cubit.stashOrArbitrateCurrentDraft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Center(
                    child: BalancedCjkLabel(
                      context.t('app.s_ee029b11'),
                      style: TextStyle(
                        fontSize: 14.0,
                        fontWeight: FontWeight.w600,
                        color: semantic.focusBlue.foreground,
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
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6.0),
                child: BalancedCjkLabel(
                  (context.isEn && widget.activeBookTitle == '默认账本') ? 'Default Ledger' : widget.activeBookTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: surfaces.secondaryInk,
                  ),
                ),
              ),
            ),
            if (widget.showCollapseButton)
              HigSheetCloseButton(
                buttonKey: const ValueKey<String>('stable_editor_collapse_btn'),
                semanticsLabel: context.t('app.s_d880d64c'),
                onPressed: _handleCollapseTap,
              )
            else if (canStashDraft)
              const SizedBox(
                width: HigTouchTargets.minInteractiveDimension,
                height: HigTouchTargets.minInteractiveDimension,
              ),
          ],
        );
      },
    );
  }

  /// 纯粹对称三态物理滑动分段栏 `[支出 | 收入 | 转账]`（编辑/复制历史 `type=5` 等类型时展示只读标题）。
  Widget _buildPublicBillTypeTabs({
    required BuildContext context,
    required QuickAddCubit cubit,
    required QuickAddState state,
    required FortuneSurfacePalette surfaces,
  }) {
    final bool isStandardPublicThreeTab =
        state.billType == 1 || state.billType == 2 || state.billType == 3;
    final bool isInteractiveOrderCreate =
        state.isOrderV2Mode && !state.isEditMode && !state.isCopyMode;
    if ((!state.isEditMode && !state.isOrderV2Mode && isStandardPublicThreeTab) ||
        isInteractiveOrderCreate) {
      final int highlightedTab = isInteractiveOrderCreate
          ? (state.capability.categoryTreeDomain == CategoryTreeDomain.income
              ? 2
              : 1)
          : state.billType;
      final List<(int, String)> tabs = <(int, String)>[
        (1, context.t('app.s_7f7836cc')),
        (2, context.t('app.s_a91f1db5')),
        (3, context.t('app.s_fa9ef08e')),
      ];
      return HigSegmentedControl<int>(
        key: const ValueKey<String>('editor_bill_type_segmented_control'),
        selectedValue: highlightedTab,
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

    final String capLabel = state.capability.labelForLocale(context.languageCode);
    final String readOnlyModeTitle = state.isEditMode
        ? context.t('app.s_db1a8264', <String, Object?>{'p0': state.capability.labelZh, 'p1': capLabel})
        : (state.isCopyMode
            ? context.t('app.s_d2ebf98c', <String, Object?>{'p0': state.capability.labelZh, 'p1': capLabel})
            : (state.orderAction?.labelForLocale(context.languageCode) ?? capLabel));

    return DecoratedBox(
      key: const ValueKey<String>('editor_bill_type_readonly_title'),
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(10.5),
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

  /// 雕塑感 Hero 金额主舞台（SF Pro Display `39pt` `w700` `-1.0` 紧凑字距 + 等宽数字 + 方向语义微标 + 受控无死锁焦点光标条）。
  Widget _buildHeroAmountStageAndFxSection({
    required QuickAddCubit cubit,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool isDark,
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
            final SemanticColorCard directionCard =
                _resolveDirectionAccentCard(semantic, s);
            final String directionCaption = _resolveDirectionBadgeCaption(context, s);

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
              QuickAddKeypadFocusSlot.discount =>
                context.t('app.s_27c6b462'),
              QuickAddKeypadFocusSlot.fee =>
                context.t('app.s_e5b4a016'),
              QuickAddKeypadFocusSlot.splitRow => context.t('app.s_299042fc', <String, Object?>{'p0': s.focusedSplitRowIndex + 1}),
              QuickAddKeypadFocusSlot.transferConvertedAmount =>
                context.t('app.s_f04edc2e'),
            };
            final (String activeSlotExpr, String activeSlotEval) =
                s.activeKeypadEchoPair;

            final bool showMainAmountCursorBar = _isKeypadExpanded &&
                !isEditingNonMainSlot &&
                !hidden;

            final double heroFontSize = expandedScale ? 23.0 : 39.0;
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
                    letterSpacing: -1.0,
                    height: 1.12,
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
                    decoration: ShapeDecoration(
                      color: surfaces.cardPrimary,
                      shape: ContinuousRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          HigCupertinoMetrics.groupedSectionSquircleRadius,
                        ),
                        side: isDark
                            ? const BorderSide(
                                color: HigColorTokens.borderSubtleDark,
                                width: HigCupertinoMetrics.hairlineThickness,
                              )
                            : BorderSide.none,
                      ),
                      shadows: isDark
                          ? null
                          : <BoxShadow>[
                              BoxShadow(
                                color: HigColorTokens.primaryInkSlate
                                    .withValues(alpha: 0.045),
                                blurRadius: 14.0,
                                offset: const Offset(0.0, 2.5),
                              ),
                            ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 12.0,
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
                                    const BoxConstraints(maxWidth: 64.0),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Container(
                                        width: 4.0,
                                        height: expandedScale ? 18.0 : 22.0,
                                        decoration: BoxDecoration(
                                          color: directionCard.foreground,
                                          borderRadius:
                                              BorderRadius.circular(999.0),
                                        ),
                                      ),
                                      const SizedBox(width: 7.0),
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          if (!expandedScale)
                                            Text(
                                              directionCaption,
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w600,
                                                height: 1.1,
                                                color: directionCard.foreground,
                                              ),
                                            ),
                                          Text(
                                            currencySymbol,
                                            style: TextStyle(
                                              fontSize:
                                                  expandedScale ? 18.0 : 22.0,
                                              fontWeight: FontWeight.w600,
                                              height: 1.15,
                                              color: directionCard.foreground,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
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
                                          ? (context.isEn
                                              ? AmountPrivacyMasker
                                                  .hiddenSemanticsEn
                                              : AmountPrivacyMasker
                                                  .hiddenSemanticsZh)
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
                                              letterSpacing: -1.0,
                                              height: 1.12,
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
                                                  hasMainFormula ? 2.0 : 4.0,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (hasMainFormula)
                                      Semantics(
                                        label: masker.formatSemanticsLabel(
                                          visibleLabel: context.t('app.s_6791e70d', <String, Object?>{'p0': mainEvaluatedText}),
                                          english: context.isEn,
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
                                            letterSpacing: -1.0,
                                            height: 1.12,
                                            color: surfaces.primaryInk,
                                            fontFeatures: HigTextStyles
                                                .tabularFigureFeatures,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 4.0),
                              // 受控静态焦点竖标（有限 180ms 过渡，严禁无限 repeat() 导致 pumpAndSettle 卡死）
                              AnimatedOpacity(
                                opacity: showMainAmountCursorBar ? 1.0 : 0.0,
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOut,
                                child: SizedBox(
                                  key: const ValueKey<String>(
                                    'quick_add_hero_active_cursor_bar',
                                  ),
                                  width: 2.5,
                                  height: expandedScale ? 22.0 : 34.0,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: semantic.focusBlue.solidFill,
                                      borderRadius:
                                          BorderRadius.circular(999.0),
                                    ),
                                  ),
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

  /// 内联于第一组核心白卡的账单标题输入框（由宿主级 `GlobalKey` 锚定保障全姿态零断焦；留空默认回退至分类名或内部转账）。
  Widget _buildInlineTitleField({
    required QuickAddCubit cubit,
    required FortuneSurfacePalette surfaces,
  }) {
    return Row(
      children: <Widget>[
        Expanded(
          child: KeyedSubtree(
            key: _titleFieldSubtreeKey,
            child: BlocBuilder<QuickAddCubit, QuickAddState>(
              bloc: cubit,
              buildWhen: (QuickAddState p, QuickAddState c) =>
                  p.billType != c.billType ||
                  p.isVisitorDraftFrozen != c.isVisitorDraftFrozen,
              builder: (BuildContext context, QuickAddState s) {
                return ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 120.0,
                    minHeight: HigTouchTargets.minInteractiveDimension,
                  ),
                  child: TextField(
                    key: const ValueKey<String>('stable_editor_title_textfield'),
                    controller: widget.controllers.titleCtrl,
                    focusNode: widget.controllers.titleFocusNode,
                    readOnly: s.isVisitorDraftFrozen,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.next,
                    onTap: collapseKeypad,
                    style: TextStyle(
                      fontSize: 14.0,
                      color: surfaces.primaryInk,
                    ),
                    decoration: InputDecoration(
                      hintText: s.billType == 3
                          ? context.t('app.quick_add_title_hint_transfer')
                          : context.t('app.quick_add_title_hint_category'),
                      hintMaxLines: 2,
                      hintStyle: TextStyle(
                        fontSize: 13.5,
                        color: surfaces.placeholderInk,
                      ),
                      isDense: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 12.0),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: widget.controllers.titleCtrl,
          builder: (BuildContext context, TextEditingValue val, Widget? _) {
            if (val.text.isEmpty) {
              return const SizedBox.shrink();
            }
            return HigTouchTarget(
              key: const ValueKey<String>('quick_add_clear_title_btn'),
              semanticsLabel: context.t('app.quick_add_title_clear_semantics'),
              onTap: () {
                if (!cubit.state.isVisitorDraftFrozen) {
                  widget.controllers.titleCtrl.clear();
                }
              },
              child: Center(
                child: Icon(
                  Icons.cancel_rounded,
                  size: 17.0,
                  color: surfaces.placeholderInk,
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  /// 内联于第一组核心白卡的无框备注输入框（由宿主级 `GlobalKey` 锚定保障全姿态零断焦）。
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
                    ? context.t('app.s_d67b0642')
                    : context.t('app.s_48d0bd6f'),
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

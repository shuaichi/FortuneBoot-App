import 'dart:typed_data';

import 'package:flutter/cupertino.dart' show CupertinoActivityIndicator;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/quick_add/application/quick_add_cubit.dart';
import 'package:fortuneboot/features/quick_add/data/quick_add_models_and_service.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 根据 ISO 币种代码解析极简货币符号（供唯一金额主舞台与渐进净额摘要复用）。
String resolveQuickAddCurrencySymbol(String rawCurrencyCode) {
  final String iso =
      FbCurrencyDisplayHelper.extractCleanIsoCode(rawCurrencyCode)
          .trim()
          .toUpperCase();
  return switch (iso) {
    '' || 'CNY' || 'RMB' => '¥',
    'USD' => r'$',
    'EUR' => '€',
    'GBP' => '£',
    'HKD' => r'HK$',
    'TWD' => r'NT$',
    'SGD' => r'S$',
    'JPY' => 'JP¥',
    _ => iso,
  };
}

/// 极速记账台顶部温和会话提示条（无框超椭圆纯白卡片岛，复制同款 `>= 44×44pt`「放弃复制并新建」出口、编辑态 `#billId` 提示与已关联单据解绑入口）。
class QuickAddSessionModeBanner extends StatelessWidget {
  const QuickAddSessionModeBanner({
    required this.state,
    required this.cubit,
    super.key,
    this.onDiscardCopyFallback,
  });

  final QuickAddState state;
  final QuickAddCubit cubit;
  final VoidCallback? onDiscardCopyFallback;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    if (state.isCopyMode) {
      return _buildCleanBannerCard(
        bannerKey: const ValueKey<String>('quick_add_copy_mode_banner'),
        surfaces: surfaces,
        expandedScale: expandedScale,
        icon: Icons.copy_rounded,
        tone: HigBadgeTone.focusBlue,
        message: context.tr(
          '复制自流水 #${state.copySourceBillId ?? "-"} · 旧附件已清空${state.modifiedSinceCopy ? "（已修改）" : ""}',
          'Copied from #${state.copySourceBillId ?? "-"} · Attachments cleared${state.modifiedSinceCopy ? " (Edited)" : ""}',
        ),
        actionKey: const ValueKey<String>('quick_add_header_discard_copy_btn'),
        actionLabel: l10n.discardCopyAndCreateNew,
        accentColor: semantic.focusBlue.foreground,
        onActionTap: () {
          cubit.discardCopyAndCreateNew();
          onDiscardCopyFallback?.call();
        },
      );
    }

    if (state.isEditMode) {
      return _buildCleanBannerCard(
        bannerKey: const ValueKey<String>('quick_add_edit_mode_banner'),
        surfaces: surfaces,
        expandedScale: expandedScale,
        icon: Icons.edit_rounded,
        tone: HigBadgeTone.focusBlue,
        message: context.tr(
          '正在编辑流水 #${state.editingBillId} · ${state.capability.labelZh}',
          'Editing #${state.editingBillId} · ${state.capability.labelForLocale(context.languageCode)}',
        ),
        actionKey: const ValueKey<String>('quick_add_cancel_edit_btn'),
        actionLabel: context.tr('退出编辑', 'Exit Edit'),
        accentColor: semantic.focusBlue.foreground,
        onActionTap: () => cubit.enterCleanCreate(
          billType: state.capability.allowPublicCreate ? state.billType : 1,
        ),
      );
    }

    if (state.isOrderV2Mode && state.orderContext != null) {
      return _buildCleanBannerCard(
        bannerKey: const ValueKey<String>('quick_add_order_v2_banner'),
        surfaces: surfaces,
        expandedScale: expandedScale,
        icon: Icons.receipt_long_rounded,
        tone: HigBadgeTone.orderIndigo,
        message: context.tr(
          '已关联单据 #${state.orderContext!.orderId} · ${state.orderAction?.labelZh ?? state.capability.labelZh}',
          'Linked Order #${state.orderContext!.orderId} · ${state.orderAction?.labelForLocale(context.languageCode) ?? state.capability.labelForLocale(context.languageCode)}',
        ),
        actionKey: (!state.isEditMode && !state.isCopyMode)
            ? const ValueKey<String>('quick_add_unbind_order_btn')
            : null,
        actionLabel: (!state.isEditMode && !state.isCopyMode)
            ? context.tr('解除关联', 'Unlink')
            : null,
        accentColor: semantic.focusBlue.foreground,
        onActionTap: (!state.isEditMode && !state.isCopyMode)
            ? cubit.clearOrderBindingToOrdinaryExpense
            : null,
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildCleanBannerCard({
    required Key bannerKey,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
    required IconData icon,
    required HigBadgeTone tone,
    required String message,
    required Color accentColor,
    Key? actionKey,
    String? actionLabel,
    VoidCallback? onActionTap,
  }) {
    final Widget? actionButton =
        (actionLabel != null && onActionTap != null)
            ? HigCupertinoPressableRow(
                rowKey: actionKey,
                semanticsLabel: actionLabel,
                borderRadius: BorderRadius.circular(10.0),
                onTap: onActionTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10.0,
                    vertical: 6.0,
                  ),
                  child: Center(
                    child: BalancedCjkLabel(
                      actionLabel,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: accentColor,
                      ),
                    ),
                  ),
                ),
              )
            : null;

    return HigGroupedSectionCard(
      key: bannerKey,
      squircleRadius: 22.0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
        child: expandedScale
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 6.0),
                    child: Row(
                      children: <Widget>[
                        HigSquircleIconBadge(icon: icon, tone: tone),
                        const SizedBox(width: 10.0),
                        Expanded(
                          child: BalancedCjkLabel(
                            message,
                            style: TextStyle(
                              fontSize: 12.0,
                              fontWeight: FontWeight.w500,
                              color: surfaces.secondaryInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (actionButton != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: actionButton,
                    ),
                ],
              )
            : Row(
                children: <Widget>[
                  HigSquircleIconBadge(icon: icon, tone: tone),
                  const SizedBox(width: 10.0),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6.0),
                      child: BalancedCjkLabel(
                        message,
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w500,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                    ),
                  ),
                  ?actionButton,
                ],
              ),
      ),
    );
  }
}

/// 按需渐进净额摘要、外币账户双行无截断折算与半折悬停态分段条（`0` 值绝对静音 `0px`）。
class QuickAddLiveEquationAndFxPanel extends StatelessWidget {
  const QuickAddLiveEquationAndFxPanel({
    required this.state,
    required this.cubit,
    required this.posture,
    super.key,
    this.onTapEquationOrFocusSlot,
  });

  final QuickAddState state;
  final QuickAddCubit cubit;
  final PostureMetrics posture;
  final ValueChanged<QuickAddKeypadFocusSlot?>? onTapEquationOrFocusSlot;

  static String formatConciseNonZeroExtrasSummary({
    required QuickAddEquationSummary eq,
    required AmountPrivacyMasker masker,
    String languageCode = 'zh',
  }) {
    final bool isEn = languageCode.toLowerCase().startsWith('en');
    final String sym = resolveQuickAddCurrencySymbol(eq.accountCurrency);
    String fmt(DecimalMoney m) =>
        masker.formatMoney(m, currencyPrefix: sym);

    if (isEn) {
      final List<String> partsEn = <String>[
        'Gross ${fmt(eq.grossAmount)}',
        if (!eq.discountTotal.isZero) 'Discount -${fmt(eq.discountTotal)}',
        if (!eq.feeTotal.isZero) 'Fee +${fmt(eq.feeTotal)}',
        switch (eq.billType) {
          2 || 5 => 'Net In ${fmt(eq.primaryAccountNetSettlement)}',
          _ => 'Net ${fmt(eq.primaryAccountNetSettlement)}',
        },
      ];
      return partsEn.join(' · ');
    }
    final List<String> parts = <String>[
      '原价 ${fmt(eq.grossAmount)}',
      if (!eq.discountTotal.isZero) '优惠 -${fmt(eq.discountTotal)}',
      if (!eq.feeTotal.isZero) '手续费 +${fmt(eq.feeTotal)}',
      switch (eq.billType) {
        2 || 5 => '实收 ${fmt(eq.primaryAccountNetSettlement)}',
        3 => '实扣 ${fmt(eq.primaryAccountNetSettlement)}',
        _ => '实扣 ${fmt(eq.primaryAccountNetSettlement)}',
      },
    ];
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final QuickAddEquationSummary eq = state.liveEquationSummary;
    final bool supportsExtras = !state.isOrderV2Mode &&
        state.capability.extrasPolicy != ExtrasSupportPolicy.forbidden;
    final bool isHalfFold =
        posture.layoutProfile == LayoutProfile.foldableTabletopHalfOpened;
    final bool hasNonZeroExtras =
        !eq.discountTotal.isZero || !eq.feeTotal.isZero;

    final bool isOfflineUnauthDemo =
        !state.accountsLoaded && !activeScopeCubitHasSession(context);
    if (!isHalfFold &&
        !hasNonZeroExtras &&
        !eq.isCrossCurrencyAccount &&
        !isOfflineUnauthDemo) {
      return const SizedBox.shrink();
    }

    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final AmountPrivacyMasker masker = maskState.masker;

        final QuickAddKeypadFocusSlot selectedFocus =
            (state.keypadFocusSlot == QuickAddKeypadFocusSlot.discount &&
                    state.billType == 1)
                ? QuickAddKeypadFocusSlot.discount
                : (state.keypadFocusSlot == QuickAddKeypadFocusSlot.fee
                    ? QuickAddKeypadFocusSlot.fee
                    : QuickAddKeypadFocusSlot.mainAmount);

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // 半折悬停态保留物理滑动分段焦点切换器
            if (isHalfFold && supportsExtras) ...<Widget>[
              const SizedBox(height: 8.0),
              HigSegmentedControl<QuickAddKeypadFocusSlot>(
                key: const ValueKey<String>('quick_add_keypad_focus_switcher'),
                selectedValue: selectedFocus,
                onChanged: (QuickAddKeypadFocusSlot nextSlot) {
                  if (nextSlot == QuickAddKeypadFocusSlot.discount &&
                      !state.discountEnabled) {
                    cubit.toggleDiscountChip();
                  } else if (nextSlot == QuickAddKeypadFocusSlot.fee &&
                      !state.feeEnabled) {
                    cubit.toggleFeeChip();
                  } else {
                    cubit.setKeypadFocusSlot(nextSlot);
                  }
                  onTapEquationOrFocusSlot?.call(nextSlot);
                },
                items: <HigSegmentItem<QuickAddKeypadFocusSlot>>[
                  HigSegmentItem<QuickAddKeypadFocusSlot>(
                    value: QuickAddKeypadFocusSlot.mainAmount,
                    label: context.tr('主金额', 'Amount'),
                    itemKey: const ValueKey<String>('quick_add_focus_main_amount'),
                  ),
                  if (state.billType == 1)
                    HigSegmentItem<QuickAddKeypadFocusSlot>(
                      value: QuickAddKeypadFocusSlot.discount,
                      label: context.tr('优惠', 'Discount'),
                      itemKey: const ValueKey<String>('quick_add_focus_discount'),
                    ),
                  HigSegmentItem<QuickAddKeypadFocusSlot>(
                    value: QuickAddKeypadFocusSlot.fee,
                    label: context.tr('手续费', 'Fee'),
                    itemKey: const ValueKey<String>('quick_add_focus_fee'),
                  ),
                ],
              ),
            ],

            // 仅当设置了非零优惠或非零手续费时才渐进展示清爽 12pt 净额摘要（0 值绝对静音 0px）
            if (hasNonZeroExtras) ...<Widget>[
              const SizedBox(height: 6.0),
              Builder(
                builder: (BuildContext context) {
                  final String summaryLine = formatConciseNonZeroExtrasSummary(
                    eq: eq,
                    masker: masker,
                    languageCode: context.languageCode,
                  );
                  return Semantics(
                    label: masker.formatSemanticsLabel(
                      visibleLabel: summaryLine,
                      english: context.isEn,
                    ),
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTapEquationOrFocusSlot?.call(null),
                      child: Padding(
                        key: const ValueKey<String>(
                          'quick_add_live_equation_bar',
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6.0,
                          vertical: 2.0,
                        ),
                        child: Text(
                          summaryLine,
                          textAlign: TextAlign.end,
                          softWrap: true,
                          style: TextStyle(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w500,
                            color: surfaces.secondaryInk,
                            fontFeatures: HigTextStyles.tabularFigureFeatures,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],

            // 外币账户双行无截断折算与实时参考汇率展示（无框超椭圆纯白卡片岛，隐藏态全遮蔽）
            if (eq.isCrossCurrencyAccount) ...<Widget>[
              const SizedBox(height: 8.0),
              Semantics(
                label: masker.formatSemanticsLabel(
                  visibleLabel:
                      '${eq.formatForeignPrimaryLine(masker)}${context.tr("，", ", ")}${eq.formatForeignSecondaryLine(masker, languageCode: context.languageCode)}',
                  english: context.isEn,
                ),
                excludeSemantics: true,
                child: HigGroupedSectionCard(
                  key: const ValueKey<String>('quick_add_fx_dual_line_box'),
                  squircleRadius: 22.0,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14.0,
                      vertical: 9.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          eq.formatForeignPrimaryLine(masker),
                          key: const ValueKey<String>('quick_add_fx_line_1'),
                          softWrap: true,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: surfaces.primaryInk,
                            fontFeatures: HigTextStyles.tabularFigureFeatures,
                          ),
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          eq.formatForeignSecondaryLine(
                            masker,
                            languageCode: context.languageCode,
                          ),
                          key: const ValueKey<String>('quick_add_fx_line_2'),
                          softWrap: true,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: surfaces.mutedInk,
                            fontFeatures: HigTextStyles.tabularFigureFeatures,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ] else if (isOfflineUnauthDemo && maskState.hideAmounts) ...<Widget>[
              const SizedBox(height: 4.0),
              SensitiveRateText.reference(
                fromCurrency: 'USD',
                toCurrency: 'CNY',
                forwardRate: eq.fxReferenceRateToBook ??
                    DecimalMoney.parse('7.2345').value,
              ),
            ],
          ],
        );
      },
    );
  }

  static bool activeScopeCubitHasSession(BuildContext context) {
    try {
      return context
          .read<ActiveScopeCubit>()
          .state
          .snapshot
          .hasAuthenticatedSession;
    } on Object {
      return false;
    }
  }
}

/// 极速记账台纯正 Apple HIG / Cupertino 无框超椭圆分组白卡岛布局（`UI-P5` 光学质感与物理阻尼动效升级）：
/// - 核心 4 行鹅卵石白卡岛 + 渐进折叠「更多选项」白卡岛，悬浮于 `#F2F2F7` / `#121214` 系统分组浅灰画布之上；
/// - 每一行前置 `28×28pt` 连续超椭圆圆角色块图标徽章，行间采用严格左缩进 `56pt` 的 `0.5pt` 极细线（绝不横穿色块图标下方）；
/// - 开关统一升级为苹果原生 `CupertinoSwitch`（`>= 44×44pt` 热区），展开/收起全链路接入 `230~240ms` `Curves.easeOutQuart` 平滑阻尼动画。
class QuickAddStructuredFormSections extends StatefulWidget {
  const QuickAddStructuredFormSections({
    required this.state,
    required this.cubit,
    required this.inlineNoteField,
    super.key,
    this.onDiscardCopyFallback,
    this.onNonAmountControlInteract,
    this.onAmountSlotInteract,
    this.onCreateFirstAccountRequested,
  });

  final QuickAddState state;
  final QuickAddCubit cubit;

  /// 由 `StableEditorHost` 通过恒定 `GlobalKey` 注入的无框内联备注输入框（保障全姿态零断焦）。
  final Widget inlineNoteField;
  final VoidCallback? onDiscardCopyFallback;
  final VoidCallback? onNonAmountControlInteract;
  final VoidCallback? onAmountSlotInteract;

  /// 记账台 0 账户闭环直通回调：点击「+ 创建首个资金账户 ›」直接弹出新建账户模态 Sheet 并回填。
  final Future<void> Function({required bool forTransferTarget})?
      onCreateFirstAccountRequested;

  /// 将扁平/带 `parentId` 的分类或标签列表还原为三级树节点列表供 `FbHierarchicalPickerSheet` 渲染。
  static List<FbTreePickerNode<int>> buildDictionaryTreeNodes(
    List<FilterDictionaryOptionDto> flatItems,
  ) {
    if (flatItems.isEmpty) {
      return const <FbTreePickerNode<int>>[];
    }
    final Map<int, FilterDictionaryOptionDto> byId =
        <int, FilterDictionaryOptionDto>{
      for (final FilterDictionaryOptionDto item in flatItems) item.id: item,
    };
    final Map<int, List<FilterDictionaryOptionDto>> childrenByParent =
        <int, List<FilterDictionaryOptionDto>>{};
    final List<FilterDictionaryOptionDto> roots = <FilterDictionaryOptionDto>[];

    for (final FilterDictionaryOptionDto item in flatItems) {
      if (item.parentId <= 0 || !byId.containsKey(item.parentId)) {
        roots.add(item);
      } else {
        (childrenByParent[item.parentId] ??= <FilterDictionaryOptionDto>[])
            .add(item);
      }
    }

    FbTreePickerNode<int> mapNode(FilterDictionaryOptionDto dto, int guard) {
      final List<FilterDictionaryOptionDto> rawChildren = guard >= 3
          ? const <FilterDictionaryOptionDto>[]
          : (childrenByParent[dto.id] ?? const <FilterDictionaryOptionDto>[]);
      return FbTreePickerNode<int>(
        value: dto.id,
        label: dto.name,
        searchKeywords: <String>[
          if (dto.breadcrumbPath.isNotEmpty) dto.breadcrumbPath,
        ],
        children: rawChildren
            .map((FilterDictionaryOptionDto c) => mapNode(c, guard + 1))
            .toList(growable: false),
      );
    }

    return roots
        .map((FilterDictionaryOptionDto r) => mapNode(r, 1))
        .toList(growable: false);
  }

  /// 解析指定分类 ID 在字典树中的完整 `一级 / 二级 / 三级` 路径名称。
  static String formatCategoryHierarchyPath({
    required List<FilterDictionaryOptionDto> categories,
    required int? categoryId,
    String fallbackName = '',
  }) {
    if (categoryId == null || categoryId <= 0) {
      return fallbackName.trim();
    }
    final Map<int, FilterDictionaryOptionDto> byId =
        <int, FilterDictionaryOptionDto>{
      for (final FilterDictionaryOptionDto item in categories) item.id: item,
    };
    final FilterDictionaryOptionDto? leaf = byId[categoryId];
    if (leaf == null) {
      return fallbackName.trim();
    }
    final List<String> segments = <String>[];
    FilterDictionaryOptionDto? cursor = leaf;
    int depthGuard = 0;
    while (cursor != null && depthGuard < 3) {
      segments.insert(0, cursor.name);
      final int pid = cursor.parentId;
      cursor = (pid > 0 && pid != cursor.id) ? byId[pid] : null;
      depthGuard += 1;
    }
    return segments.join(' / ');
  }

  @override
  State<QuickAddStructuredFormSections> createState() =>
      _QuickAddStructuredFormSectionsState();
}

class _QuickAddStructuredFormSectionsState
    extends State<QuickAddStructuredFormSections> {
  bool _isMoreOptionsExpanded = false;
  bool _isExtrasSectionExpanded = false;
  int? _lastAutoCheckedEditBillId;

  QuickAddState get state => widget.state;
  QuickAddCubit get cubit => widget.cubit;

  @override
  void initState() {
    super.initState();
    _syncAutoExpandForEditSession();
  }

  @override
  void didUpdateWidget(covariant QuickAddStructuredFormSections oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.editingBillId != widget.state.editingBillId ||
        oldWidget.state.sessionMode != widget.state.sessionMode) {
      _syncAutoExpandForEditSession();
    }
    if ((widget.state.discountEnabled || widget.state.feeEnabled) &&
        !(oldWidget.state.discountEnabled || oldWidget.state.feeEnabled)) {
      _isExtrasSectionExpanded = true;
    }
  }

  void _syncAutoExpandForEditSession() {
    if (state.isEditMode && state.editingBillId != _lastAutoCheckedEditBillId) {
      _lastAutoCheckedEditBillId = state.editingBillId;
      if (_hasNonDefaultAdvancedOptions(state)) {
        _isMoreOptionsExpanded = true;
      }
      if (state.discountEnabled || state.feeEnabled) {
        _isExtrasSectionExpanded = true;
      }
    } else if (state.sessionMode == QuickAddSessionMode.cleanCreate &&
        _lastAutoCheckedEditBillId != null) {
      _lastAutoCheckedEditBillId = null;
      if (!_hasNonDefaultAdvancedOptions(state)) {
        _isMoreOptionsExpanded = false;
        _isExtrasSectionExpanded = false;
      }
    }
  }

  static bool _hasNonDefaultAdvancedOptions(QuickAddState s) {
    return s.selectedTagIds.isNotEmpty ||
        s.selectedPayeeId != null ||
        s.selectedMemberIds.isNotEmpty ||
        s.discountEnabled ||
        s.discountExpression.trim().isNotEmpty ||
        s.feeEnabled ||
        s.feeExpression.trim().isNotEmpty ||
        s.isMultiSplitMode ||
        s.orderContext != null ||
        !s.confirm ||
        !s.include;
  }

  Future<void> _openCategoryTreePicker(BuildContext context) async {
    widget.onNonAmountControlInteract?.call();
    final List<FbTreePickerNode<int>> roots =
        QuickAddStructuredFormSections.buildDictionaryTreeNodes(
      state.eligibleCategories,
    );
    final String pickerTitle =
        state.capability.categoryTreeDomain == CategoryTreeDomain.income
            ? context.tr('选择收入分类', 'Select Income Category')
            : context.tr('选择支出分类', 'Select Expense Category');
    final int? pickedId = await FbHierarchicalPickerSheet.showSingle<int>(
      context: context,
      title: pickerTitle,
      roots: roots,
      useSplitRootRail: true,
      initialSelectedValue: state.selectedPrimaryCategoryId,
      emptyResultText: context.tr('未找到匹配的分类', 'No matching categories'),
    );
    if (pickedId != null) {
      cubit.selectPrimaryCategory(pickedId);
    }
  }

  Future<void> _openExtraCategoryPicker({
    required BuildContext context,
    required bool isDiscount,
  }) async {
    widget.onNonAmountControlInteract?.call();
    final List<FbTreePickerNode<int>> roots =
        QuickAddStructuredFormSections.buildDictionaryTreeNodes(
      state.eligibleCategories,
    );
    final int? currentId =
        isDiscount ? state.discountCategoryId : state.feeCategoryId;
    final int? pickedId = await FbHierarchicalPickerSheet.showSingle<int>(
      context: context,
      title: isDiscount
          ? context.tr('选择优惠关联分类', 'Select Discount Category')
          : context.tr('选择手续费关联分类', 'Select Fee Category'),
      roots: roots,
      useSplitRootRail: true,
      initialSelectedValue: currentId ?? state.selectedPrimaryCategoryId,
      emptyResultText: context.tr('未找到匹配的分类', 'No matching categories'),
    );
    if (pickedId != null) {
      if (isDiscount) {
        cubit.setDiscountDraft(
          expression: state.discountExpression,
          categoryId: pickedId,
        );
      } else {
        cubit.setFeeDraft(
          expression: state.feeExpression,
          categoryId: pickedId,
        );
      }
    }
  }

  Future<void> _openAccountPickerSheet({
    required BuildContext context,
    required String title,
    required List<EnabledAccountOptionDto> options,
    required int? selectedAccountId,
    required ValueChanged<int> onSelected,
  }) async {
    widget.onNonAmountControlInteract?.call();
    if (options.isEmpty) {
      return;
    }
    final bool hideAmounts = context.read<AmountMaskCubit>().hideAmounts;
    final AmountPrivacyMasker masker =
        AmountPrivacyMasker(hideAmounts: hideAmounts);

    final List<EnabledAccountOptionDto> sorted =
        List<EnabledAccountOptionDto>.of(options)
          ..sort((EnabledAccountOptionDto a, EnabledAccountOptionDto b) {
            final int typeCmp =
                a.accountType.code.compareTo(b.accountType.code);
            if (typeCmp != 0) {
              return typeCmp;
            }
            return a.accountId.compareTo(b.accountId);
          });

    final List<FbPickerOption<int>> pickerOptions = sorted
        .map((EnabledAccountOptionDto acc) {
          final String lang = context.languageCode;
          final String currDisplay = FbCurrencyDisplayHelper.formatDisplayLabel(
            rawCode: acc.currencyCode,
            languageCode: lang,
          );
          final String cleanIso =
              FbCurrencyDisplayHelper.extractCleanIsoCode(acc.currencyCode);
          final String balanceShown = hideAmounts
              ? AmountPrivacyMasker.maskedToken
              : '$cleanIso ${acc.balance.toWireFixed2()}';
          return FbPickerOption<int>(
            value: acc.accountId,
            label: acc.accountName,
            groupLabel: acc.accountType.labelForLocale(lang),
            trailingBadgeText: cleanIso,
            leadingIcon: Icons.account_balance_wallet_rounded,
            leadingWidget: FbAccountBrandAvatar(
              icon: acc.icon,
              accountName: acc.accountName,
              cardNo: acc.cardNo,
              accountTypeCode: acc.accountType.code,
              dimension: 30.0,
              squircleRadius: 8.0,
            ),
            subtitleWidget: SensitiveAmountText(
              money: acc.balance,
              currencyPrefix: cleanIso,
              style: const TextStyle(
                fontSize: 11.5,
                fontFeatures: HigTextStyles.tabularFigureFeatures,
              ),
            ),
            searchKeywords: <String>[
              acc.accountType.labelZh,
              acc.accountType.labelEn,
              currDisplay,
              ...FbCurrencyDisplayHelper.buildSearchKeywords(
                rawCode: acc.currencyCode,
              ),
            ],
            semanticsLabel: masker.formatSemanticsLabel(
              visibleLabel: context.tr(
                '${acc.accountName}，余额 $balanceShown',
                '${acc.accountName}, balance $balanceShown',
              ),
              english: context.isEn,
            ),
          );
        })
        .toList(growable: false);

    final FbPickerOption<int>? picked =
        await FbSearchablePickerSheet.showSingle<int>(
      context: context,
      title: title,
      options: pickerOptions,
      initialSelectedValue: selectedAccountId,
      searchHintText:
          context.tr('搜索账户名称、分组或币种...', 'Search account, type, or currency…'),
      emptyResultText:
          context.tr('未找到匹配的资金账户', 'No matching accounts'),
    );
    if (picked != null) {
      onSelected(picked.value);
    }
  }

  Future<void> _openTagsMultiPicker(BuildContext context) async {
    widget.onNonAmountControlInteract?.call();
    final List<FbTreePickerNode<int>> roots =
        QuickAddStructuredFormSections.buildDictionaryTreeNodes(
      state.eligibleTags,
    );
    final Set<int>? picked = await FbHierarchicalPickerSheet.showMulti<int>(
      context: context,
      title: context.tr('选择标签（可多选）', 'Select Tags'),
      roots: roots,
      initialSelectedValues: state.selectedTagIds.toSet(),
      searchHintText:
          context.tr('搜索标签名称或上级路径...', 'Search tag name or path…'),
      emptyResultText: context.tr('未找到匹配的标签', 'No matching tags'),
    );
    if (picked != null) {
      cubit.setTagIdList(picked.toList(growable: false));
    }
  }

  Future<void> _openPayeeSinglePicker(BuildContext context) async {
    widget.onNonAmountControlInteract?.call();
    final List<FbPickerOption<int>> options = state.eligiblePayees
        .map(
          (FilterDictionaryOptionDto p) => FbPickerOption<int>(
            value: p.id,
            label: p.name,
            leadingIcon: Icons.storefront_rounded,
          ),
        )
        .toList(growable: false);
    final FbPickerOption<int>? picked =
        await FbSearchablePickerSheet.showSingle<int>(
      context: context,
      title: context.tr('选择交易对象', 'Select Payee'),
      options: options,
      initialSelectedValue: state.selectedPayeeId,
      allowClear: true,
      clearLabel: context.tr('不指定交易对象', 'No Payee'),
      onCleared: () => cubit.selectPayee(null),
      searchHintText:
          context.tr('搜索商户或往来对象名称...', 'Search merchant or counterparty…'),
      emptyResultText: context.tr('未找到匹配的交易对象', 'No matching payees'),
    );
    if (picked != null) {
      cubit.selectPayee(picked.value);
    }
  }

  Future<void> _openMembersMultiPicker(BuildContext context) async {
    widget.onNonAmountControlInteract?.call();
    final List<FbPickerOption<int>> options = state.eligibleMembers
        .map(
          (FilterDictionaryOptionDto m) => FbPickerOption<int>(
            value: m.id,
            label: m.name,
            leadingIcon: Icons.person_rounded,
          ),
        )
        .toList(growable: false);
    final Set<int>? picked = await FbSearchablePickerSheet.showMulti<int>(
      context: context,
      title: context.tr('选择账本成员（可多选）', 'Select Members'),
      options: options,
      initialSelectedValues: state.selectedMemberIds.toSet(),
      searchHintText: context.tr('搜索成员名称...', 'Search member name…'),
      emptyResultText: context.tr('未找到匹配的账本成员', 'No matching members'),
    );
    if (picked != null) {
      cubit.setMemberIdList(picked.toList(growable: false));
    }
  }

  Future<void> _openOrderBindingBottomSheet(BuildContext context) async {
    widget.onNonAmountControlInteract?.call();
    final int initialOrderType = state.orderContext?.orderType ?? 1;
    final int initialBillType = switch (initialOrderType) {
      2 => 9,
      3 => 11,
      _ => 7,
    };
    if (cubit.canBindOrderInWorkbench && !state.isLoadingOrderOptions) {
      await cubit.loadSelectableOrderOptions(forBillType: initialBillType);
    }
    if (!context.mounted) {
      return;
    }
    await showFbAdaptivePickerOverlay<void>(
      context: context,
      builder: (BuildContext sheetContext) => _QuickAddOrderBindingSheet(
        cubit: cubit,
      ),
    );
  }

  Future<void> _openTradeTimeQuickSheet(BuildContext context) async {
    widget.onNonAmountControlInteract?.call();
    final DateTime base = _tryParseTradeTime(state.tradeTime) ?? DateTime.now();
    String fmt(DateTime dt) {
      String p2(int n) => n.toString().padLeft(2, '0');
      return '${dt.year}-${p2(dt.month)}-${p2(dt.day)} ${p2(dt.hour)}:${p2(dt.minute)}:${p2(dt.second)}';
    }

    final DateTime now = DateTime.now();
    final DateTime yesterday = base.subtract(const Duration(days: 1));
    final DateTime twoDaysAgo = base.subtract(const Duration(days: 2));

    final String quickGroup = context.tr('快捷时间', 'Quick Presets');
    final String nowFmt = _formatCompactTradeTime(fmt(now), english: context.isEn);
    final String yestFmt =
        _formatCompactTradeTime(fmt(yesterday), english: context.isEn);
    final String twoAgoFmt =
        _formatCompactTradeTime(fmt(twoDaysAgo), english: context.isEn);
    final List<FbPickerOption<String>> presets = <FbPickerOption<String>>[
      FbPickerOption<String>(
        value: fmt(now),
        label: context.tr('当前时间（$nowFmt）', 'Now ($nowFmt)'),
        groupLabel: quickGroup,
        leadingIcon: Icons.access_time_filled_rounded,
      ),
      FbPickerOption<String>(
        value: fmt(yesterday),
        label: context.tr('昨天同一时刻（$yestFmt）', 'Yesterday ($yestFmt)'),
        groupLabel: quickGroup,
        leadingIcon: Icons.history_rounded,
      ),
      FbPickerOption<String>(
        value: fmt(twoDaysAgo),
        label: context.tr('前天同一时刻（$twoAgoFmt）', '2 Days Ago ($twoAgoFmt)'),
        groupLabel: quickGroup,
        leadingIcon: Icons.history_rounded,
      ),
      FbPickerOption<String>(
        value: '__PICK_CUSTOM_DATE__',
        label: context.tr('自定义日期与时间…', 'Custom Date & Time…'),
        groupLabel: context.tr('精确选择', 'Custom'),
        leadingIcon: Icons.calendar_month_rounded,
      ),
    ];

    final FbPickerOption<String>? chosen =
        await FbSearchablePickerSheet.showSingle<String>(
      context: context,
      title: context.tr('选择记账时间', 'Select Date & Time'),
      options: presets,
      searchHintText: context.tr('搜索快捷日期...', 'Search date presets…'),
    );
    if (chosen == null) {
      return;
    }
    if (chosen.value != '__PICK_CUSTOM_DATE__') {
      cubit.setTradeTime(chosen.value);
      return;
    }
    if (!context.mounted) {
      return;
    }
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (pickedDate == null || !context.mounted) {
      return;
    }
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    final DateTime merged = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime?.hour ?? base.hour,
      pickedTime?.minute ?? base.minute,
      base.second,
    );
    cubit.setTradeTime(fmt(merged));
  }

  static DateTime? _tryParseTradeTime(String raw) {
    final String normalized = raw.trim().replaceFirst(' ', 'T');
    return DateTime.tryParse(normalized);
  }

  static String _formatCompactTradeTime(String raw, {bool english = false}) {
    final String t = raw.trim();
    final DateTime? dt = _tryParseTradeTime(t);
    final String todayWord = english ? 'Today' : '今天';
    if (dt != null) {
      final DateTime now = DateTime.now();
      String p2(int n) => n.toString().padLeft(2, '0');
      final String hhmm = '${p2(dt.hour)}:${p2(dt.minute)}';
      if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
        return '$todayWord $hhmm';
      }
      return '${p2(dt.month)}-${p2(dt.day)} $hhmm';
    }
    if (t.length >= 16) {
      return t.substring(5, 16);
    }
    return t.isEmpty ? todayWord : t;
  }

  Widget? _buildSelectedAccountAvatar({
    required List<EnabledAccountOptionDto> options,
    required int? selectedId,
    required AccountSlotDiagnostic diag,
    required IconData fallbackIcon,
    HigBadgeTone fallbackTone = HigBadgeTone.focusBlue,
  }) {
    if (selectedId == null) {
      return null;
    }
    for (final EnabledAccountOptionDto acc in options) {
      if (acc.accountId == selectedId) {
        return FbAccountBrandAvatar(
          icon: acc.icon,
          accountName: acc.accountName,
          cardNo: acc.cardNo,
          accountTypeCode: acc.accountType.code,
          fallbackIcon: fallbackIcon,
          fallbackTone: fallbackTone,
        );
      }
    }
    if (diag.boundAccountName.trim().isNotEmpty) {
      return FbAccountBrandAvatar(
        accountName: diag.boundAccountName,
        fallbackIcon: fallbackIcon,
        fallbackTone: fallbackTone,
      );
    }
    return null;
  }

  String _formatAccountSummary({
    required BuildContext context,
    required List<EnabledAccountOptionDto> options,
    required int? selectedId,
    required AccountSlotDiagnostic diag,
    required String emptyHint,
  }) {
    if (selectedId != null) {
      for (final EnabledAccountOptionDto acc in options) {
        if (acc.accountId == selectedId) {
          final String iso =
              FbCurrencyDisplayHelper.extractCleanIsoCode(acc.currencyCode);
          return iso.isEmpty || iso.toUpperCase() == 'CNY'
              ? acc.accountName
              : '${acc.accountName} · $iso';
        }
      }
      if (diag.boundAccountName.trim().isNotEmpty) {
        final String iso =
            FbCurrencyDisplayHelper.extractCleanIsoCode(diag.currencyCode);
        return iso.isEmpty || iso.toUpperCase() == 'CNY'
            ? diag.boundAccountName
            : '${diag.boundAccountName} · $iso';
      }
    }
    if (options.isEmpty) {
      return emptyHint;
    }
    return context.tr('请选择账户', 'Select account');
  }

  String _formatTagsRowValue(
    BuildContext context, {
    bool compactForOverview = false,
  }) {
    if (state.selectedTagIds.isEmpty) {
      return context.tr('未选择', 'None');
    }
    String firstName = '';
    for (final FilterDictionaryOptionDto t in state.dictionaries.tags) {
      if (t.id == state.selectedTagIds.first) {
        firstName = t.name;
        break;
      }
    }
    final int n = state.selectedTagIds.length;
    if (n == 1) {
      return firstName.isEmpty
          ? context.tr('已选 1 项', '1 selected')
          : '#$firstName';
    }
    if (compactForOverview) {
      return firstName.isEmpty
          ? context.tr('标签$n项', '$n tags')
          : context.tr('#$firstName 等$n项', '#$firstName +${n - 1}');
    }
    return firstName.isEmpty
        ? context.tr('已选 $n 项', '$n selected')
        : context.tr('#$firstName 等 $n 项', '#$firstName +${n - 1}');
  }

  String _formatPayeeRowValue(BuildContext context) {
    if (state.selectedPayeeId == null) {
      return context.tr('未指定', 'None');
    }
    for (final FilterDictionaryOptionDto p in state.dictionaries.payees) {
      if (p.id == state.selectedPayeeId) {
        return p.name;
      }
    }
    return context.tr('已指定', 'Selected');
  }

  String _formatMembersRowValue(BuildContext context) {
    if (state.selectedMemberIds.isEmpty) {
      return context.tr('未指定', 'None');
    }
    String firstName = '';
    for (final FilterDictionaryOptionDto m in state.dictionaries.members) {
      if (m.id == state.selectedMemberIds.first) {
        firstName = m.name;
        break;
      }
    }
    final int n = state.selectedMemberIds.length;
    if (n == 1) {
      return firstName.isEmpty
          ? context.tr('已选 1 人', '1 member')
          : firstName;
    }
    return firstName.isEmpty
        ? context.tr('已选 $n 人', '$n members')
        : context.tr('$firstName 等 $n 人', '$firstName +${n - 1}');
  }

  String _formatExtrasRowValue(
    BuildContext context,
    AmountPrivacyMasker masker,
  ) {
    final QuickAddEquationSummary eq = state.liveEquationSummary;
    final String sym = resolveQuickAddCurrencySymbol(eq.accountCurrency);
    final List<String> segments = <String>[];
    if (state.discountEnabled || !eq.discountTotal.isZero) {
      final String val =
          masker.formatMoney(eq.discountTotal, currencyPrefix: sym);
      segments.add('${context.tr("优惠", "Discount")} $val');
    }
    if (state.feeEnabled || !eq.feeTotal.isZero) {
      final String val = masker.formatMoney(eq.feeTotal, currencyPrefix: sym);
      segments.add('${context.tr("手续费", "Fee")} $val');
    }
    return segments.isEmpty ? context.tr('无', 'None') : segments.join(' / ');
  }

  String _formatOrderRowValue(BuildContext context) {
    final FinanceOrderQuickAddContextDto? ord = state.orderContext;
    if (ord == null) {
      return context.tr('不关联', 'None');
    }
    final String title = ord.title.trim().isEmpty
        ? context.tr('单据 #${ord.orderId}', 'Order #${ord.orderId}')
        : '${ord.title.trim()} (#${ord.orderId})';
    return title;
  }

  String _formatCollapsedMoreOptionsOverview(
    BuildContext context,
    AmountPrivacyMasker masker,
  ) {
    final String defaultOverview =
        context.tr('标签 · 商户 · 优惠 · 拆分', 'Tags · Payee · Discount · Split');
    if (!_hasNonDefaultAdvancedOptions(state)) {
      return defaultOverview;
    }
    final List<String> modified = <String>[];
    if (state.selectedTagIds.isNotEmpty) {
      modified.add(_formatTagsRowValue(context, compactForOverview: true));
    }
    if (state.selectedPayeeId != null) {
      modified.add(_formatPayeeRowValue(context));
    }
    if (state.selectedMemberIds.isNotEmpty) {
      modified.add(_formatMembersRowValue(context));
    }
    if (state.discountEnabled ||
        !state.liveEquationSummary.discountTotal.isZero ||
        state.feeEnabled ||
        !state.liveEquationSummary.feeTotal.isZero) {
      modified.add(_formatExtrasRowValue(context, masker));
    }
    if (state.isMultiSplitMode) {
      modified.add(context.tr('多分类拆分', 'Split Categories'));
    }
    if (state.orderContext != null) {
      modified.add(_formatOrderRowValue(context));
    }
    if (!state.confirm) {
      modified.add(context.tr('待确认', 'Unconfirmed'));
    }
    if (!state.include) {
      modified.add(context.tr('不计入统计', 'Excluded'));
    }
    return modified.isEmpty ? defaultOverview : modified.join(' · ');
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

    final AccountSlotDiagnostic primaryDiag = state.primaryAccountDiagnostic;
    final AccountSlotDiagnostic toDiag = state.transferTargetAccountDiagnostic;
    final bool supportsExtras = !state.isOrderV2Mode &&
        state.capability.extrasPolicy != ExtrasSupportPolicy.forbidden;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // ── 归航预检或撤权账户绯红原位安全警示卡（仅在命中失效绑定时展示，保护 G-M3-02/03 门禁） ──
        for (final HomingPrecheckFailureItem catFail
            in state.homingPrecheckFailures.where(
          (HomingPrecheckFailureItem f) =>
              f.dimension == HomingPrecheckDimension.categoryValidity,
        )) ...<Widget>[
          _buildRevokedCrimsonLockCard(
            key: const ValueKey<String>('quick_add_revoked_category_card'),
            semantic: semantic,
            accountName: state.selectedPrimaryCategoryName.isNotEmpty
                ? state.selectedPrimaryCategoryName
                : context.tr('原选失效分类', 'Invalid Category'),
            warningMessage: '! ${context.trMsg(catFail.reasonZh)}',
          ),
          const SizedBox(height: 8.0),
        ],
        if (!state.isWriteOffAction &&
            primaryDiag.isRevokedOrInvalidLocked) ...<Widget>[
          _buildRevokedCrimsonLockCard(
            key: const ValueKey<String>(
              'quick_add_revoked_primary_account_card',
            ),
            semantic: semantic,
            accountName: primaryDiag.boundAccountName,
            warningMessage: context.trMsg(
              primaryDiag.crimsonWarningMessage ??
                  (state.billType == 3
                      ? '! 原选账户权限已变更，请重新选择转出账户'
                      : '! 原选账户权限已撤销，请手动改选其他账户'),
            ),
          ),
          const SizedBox(height: 8.0),
        ],
        if (state.billType == 3 && toDiag.isRevokedOrInvalidLocked) ...<Widget>[
          _buildRevokedCrimsonLockCard(
            key: const ValueKey<String>('quick_add_revoked_to_account_card'),
            semantic: semantic,
            accountName: toDiag.boundAccountName,
            warningMessage: context.trMsg(
              toDiag.crimsonWarningMessage ??
                  '! 原选转入账户权限已变更，请重新选择转入账户',
            ),
          ),
          const SizedBox(height: 8.0),
        ],

        // ════════════════════════════════════════════════════════════════════
        // 第一组：核心记账无框超椭圆分组白卡岛（Core Island —— 28×28 彩底图标徽章 + 56pt 缩进 0.5pt 细线）
        // ════════════════════════════════════════════════════════════════════
        HigGroupedSectionCard(
          key: const ValueKey<String>('quick_add_core_grouped_card'),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _buildCoreCardRows(
              context: context,
              semantic: semantic,
              surfaces: surfaces,
              isDark: isDark,
              expandedScale: expandedScale,
              primaryDiag: primaryDiag,
              toDiag: toDiag,
            ),
          ),
        ),

        const SizedBox(height: 12.0),

        // ════════════════════════════════════════════════════════════════════
        // 第二组：渐进式「更多选项」无框超椭圆分组白卡岛（240ms Curves.easeOutQuart 丝滑展开 + CupertinoSwitch）
        // ════════════════════════════════════════════════════════════════════
        BlocBuilder<AmountMaskCubit, AmountMaskState>(
          builder: (BuildContext context, AmountMaskState maskState) {
            final AmountPrivacyMasker masker = maskState.masker;
            final bool hasModifiedAdvanced =
                _hasNonDefaultAdvancedOptions(state);
            final String overviewText =
                _formatCollapsedMoreOptionsOverview(context, masker);

            return HigGroupedSectionCard(
              key: const ValueKey<String>('quick_add_advanced_grouped_card'),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildGroupedDisclosureRow(
                    rowKey: const ValueKey<String>(
                      'quick_add_more_options_tile',
                    ),
                    surfaces: surfaces,
                    expandedScale: expandedScale,
                    icon: Icons.tune_rounded,
                    badgeTone: hasModifiedAdvanced
                        ? HigBadgeTone.focusBlue
                        : HigBadgeTone.neutralSlate,
                    label: context.tr('更多选项', 'More Options'),
                    valueText: overviewText,
                    isPlaceholder: !hasModifiedAdvanced,
                    isEmphasizedValue: hasModifiedAdvanced,
                    chevronExpanded: _isMoreOptionsExpanded,
                    semanticsLabel: masker.formatSemanticsLabel(
                      visibleLabel:
                          '${context.tr("更多选项", "More Options")}${context.tr("，", ", ")}$overviewText',
                      english: context.isEn,
                    ),
                    onTap: () {
                      widget.onNonAmountControlInteract?.call();
                      setState(
                        () => _isMoreOptionsExpanded = !_isMoreOptionsExpanded,
                      );
                    },
                  ),
                  ClipRect(
                    child: AnimatedSize(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutQuart,
                      alignment: Alignment.topCenter,
                      child: !_isMoreOptionsExpanded
                          ? const SizedBox.shrink()
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: _buildExpandedMoreOptionsRows(
                                context: context,
                                semantic: semantic,
                                surfaces: surfaces,
                                isDark: isDark,
                                expandedScale: expandedScale,
                                supportsExtras: supportsExtras,
                                masker: masker,
                                hideAmounts: maskState.hideAmounts,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),

        // ── 前置校验内联提示条（全量经 AmountPrivacyMasker 脱敏防泄露） ──
        if (state.inlineValidationError != null &&
            state.inlineValidationError!.trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: 8.0),
          BlocBuilder<AmountMaskCubit, AmountMaskState>(
            builder: (BuildContext context, AmountMaskState maskState) {
              final String safeErr = maskState.masker.maskToastMessage(
                context.trMsg(state.inlineValidationError!),
              );
              return DecoratedBox(
                key: const ValueKey<String>('quick_add_inline_error_banner'),
                decoration: ShapeDecoration(
                  color: semantic.dangerCrimson.tintSurface,
                  shape: ContinuousRectangleBorder(
                    borderRadius: BorderRadius.circular(20.0),
                    side: BorderSide(
                      color: semantic.dangerCrimson.foreground
                          .withValues(alpha: 0.45),
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(11.0),
                  child: Text(
                    safeErr,
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: semantic.dangerCrimson.foreground,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  List<Widget> _buildCoreCardRows({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool isDark,
    required bool expandedScale,
    required AccountSlotDiagnostic primaryDiag,
    required AccountSlotDiagnostic toDiag,
  }) {
    final List<Widget> children = <Widget>[];

    void addHairline() {
      if (children.isNotEmpty) {
        children.add(const HigInsetHairline());
      }
    }

    // 1. 分类行（支出/收入/非空分类模式，支持 240ms 平滑切换多分类拆分）或 转账双账户区
    if (state.billType == 3) {
      children.add(
        Column(
          key: const ValueKey<String>('quick_add_transfer_dual_account_card'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Builder(
              builder: (BuildContext context) {
                final bool canDirectCreateSource =
                    state.eligiblePrimaryAccounts.isEmpty &&
                        !primaryDiag.isRevokedOrInvalidLocked &&
                        state.selectedAccountId == null &&
                        !state.isVisitorDraftFrozen &&
                        widget.onCreateFirstAccountRequested != null;
                return _buildGroupedDisclosureRow(
                  rowKey: const ValueKey<String>(
                    'quick_add_primary_account_picker_row',
                  ),
                  surfaces: surfaces,
                  expandedScale: expandedScale,
                  icon: Icons.arrow_upward_rounded,
                  leadingWidget: _buildSelectedAccountAvatar(
                    options: state.eligiblePrimaryAccounts,
                    selectedId: state.selectedAccountId,
                    diag: primaryDiag,
                    fallbackIcon: Icons.arrow_upward_rounded,
                  ),
                  label: context.tr('转出账户', 'From Account'),
                  valueText: canDirectCreateSource
                      ? context.tr('+ 创建首个资金账户', '+ Create First Account')
                      : _formatAccountSummary(
                          context: context,
                          options: state.eligiblePrimaryAccounts,
                          selectedId: state.selectedAccountId,
                          diag: primaryDiag,
                          emptyHint:
                              context.tr('暂无可用转出账户', 'No source accounts'),
                        ),
                  isPlaceholder:
                      !canDirectCreateSource && state.selectedAccountId == null,
                  isEmphasizedValue: canDirectCreateSource,
                  customValueColor: canDirectCreateSource
                      ? semantic.focusBlue.foreground
                      : null,
                  onTap: canDirectCreateSource
                      ? () {
                          widget.onNonAmountControlInteract?.call();
                          widget.onCreateFirstAccountRequested!(
                            forTransferTarget: false,
                          );
                        }
                      : (state.eligiblePrimaryAccounts.isEmpty
                          ? () => widget.onNonAmountControlInteract?.call()
                          : () => _openAccountPickerSheet(
                                context: context,
                                title: context.tr('选择转出账户', 'Select Source Account'),
                                options: state.eligiblePrimaryAccounts,
                                selectedAccountId: state.selectedAccountId,
                                onSelected: (int id) =>
                                    cubit.selectPrimaryAccount(id),
                              )),
                );
              },
            ),
            // 56pt 缩进 0.5pt 极细线配精致圆润互换方向按钮 `⇅`（>= 44×44pt 热区）
            Padding(
              padding: const EdgeInsets.only(
                left: HigCupertinoMetrics.badgedRowHairlineIndent,
                right: 10.0,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: ColoredBox(
                      color: isDark
                          ? HigColorTokens.insetSecondaryDark
                          : HigColorTokens.cardDividerLight,
                      child: const SizedBox(
                        height: HigCupertinoMetrics.hairlineThickness,
                      ),
                    ),
                  ),
                  HigCupertinoPressableRow(
                    rowKey: const ValueKey<String>(
                      'quick_add_swap_transfer_accounts_btn',
                    ),
                    semanticsLabel:
                        context.tr('互换转出与转入账户', 'Swap source and target accounts'),
                    borderRadius: BorderRadius.circular(999.0),
                    onTap: () {
                      widget.onNonAmountControlInteract?.call();
                      cubit.swapTransferAccounts();
                    },
                    child: Center(
                      child: SizedBox(
                        width: 28.0,
                        height: 28.0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: surfaces.insetSurface,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Icon(
                              Icons.swap_vert_rounded,
                              size: 17.5,
                              color: semantic.focusBlue.foreground,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Builder(
              builder: (BuildContext context) {
                final bool canDirectCreateTarget =
                    state.eligibleTransferTargetAccounts.isEmpty &&
                        !toDiag.isRevokedOrInvalidLocked &&
                        state.selectedToAccountId == null &&
                        !state.isVisitorDraftFrozen &&
                        widget.onCreateFirstAccountRequested != null;
                return _buildGroupedDisclosureRow(
                  rowKey: const ValueKey<String>(
                    'quick_add_target_account_picker_row',
                  ),
                  surfaces: surfaces,
                  expandedScale: expandedScale,
                  icon: Icons.arrow_downward_rounded,
                  badgeTone: HigBadgeTone.transferPurple,
                  leadingWidget: _buildSelectedAccountAvatar(
                    options: state.eligibleTransferTargetAccounts,
                    selectedId: state.selectedToAccountId,
                    diag: toDiag,
                    fallbackIcon: Icons.arrow_downward_rounded,
                    fallbackTone: HigBadgeTone.transferPurple,
                  ),
                  label: context.tr('转入账户', 'To Account'),
                  valueText: canDirectCreateTarget
                      ? context.tr('+ 创建首个资金账户', '+ Create First Account')
                      : _formatAccountSummary(
                          context: context,
                          options: state.eligibleTransferTargetAccounts,
                          selectedId: state.selectedToAccountId,
                          diag: toDiag,
                          emptyHint:
                              context.tr('暂无可用转入账户', 'No target accounts'),
                        ),
                  isPlaceholder: !canDirectCreateTarget &&
                      state.selectedToAccountId == null,
                  isEmphasizedValue: canDirectCreateTarget,
                  customValueColor: canDirectCreateTarget
                      ? semantic.focusBlue.foreground
                      : null,
                  onTap: canDirectCreateTarget
                      ? () {
                          widget.onNonAmountControlInteract?.call();
                          widget.onCreateFirstAccountRequested!(
                            forTransferTarget: true,
                          );
                        }
                      : (state.eligibleTransferTargetAccounts.isEmpty
                          ? () => widget.onNonAmountControlInteract?.call()
                          : () => _openAccountPickerSheet(
                                context: context,
                                title: context.tr('选择转入账户', 'Select Target Account'),
                                options: state.eligibleTransferTargetAccounts,
                                selectedAccountId: state.selectedToAccountId,
                                onSelected: cubit.selectTransferTargetAccount,
                              )),
                );
              },
            ),
            if (state.liveEquationSummary.isCrossCurrencyTransfer) ...<Widget>[
              const HigInsetHairline(),
              _buildInlineAmountSlotRow(
                rowKey: const ValueKey<String>(
                  'quick_add_transfer_converted_slot',
                ),
                icon: Icons.currency_exchange_rounded,
                badgeTone: HigBadgeTone.orderIndigo,
                label: context.tr(
                  '转入折算额 (${FbCurrencyDisplayHelper.extractCleanIsoCode(toDiag.currencyCode.isEmpty ? state.bookBaseCurrency : toDiag.currencyCode)})',
                  'Converted In (${FbCurrencyDisplayHelper.extractCleanIsoCode(toDiag.currencyCode.isEmpty ? state.bookBaseCurrency : toDiag.currencyCode)})',
                ),
                rawExpression: state.transferConvertedAmountExpression,
                isFocused: state.keypadFocusSlot ==
                    QuickAddKeypadFocusSlot.transferConvertedAmount,
                semantic: semantic,
                surfaces: surfaces,
                expandedScale: expandedScale,
                onTap: () {
                  cubit.setKeypadFocusSlot(
                    QuickAddKeypadFocusSlot.transferConvertedAmount,
                  );
                  widget.onAmountSlotInteract?.call();
                },
              ),
            ],
          ],
        ),
      );
    } else {
      if (!state.capability.requiresEmptyCategoryPair) {
        final String catPath =
            QuickAddStructuredFormSections.formatCategoryHierarchyPath(
          categories: state.dictionaries.categories,
          categoryId: state.selectedPrimaryCategoryId,
          fallbackName: state.selectedPrimaryCategoryName,
        );
        children.add(
          ClipRect(
            child: AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutQuart,
              alignment: Alignment.topCenter,
              child: !state.isMultiSplitMode
                  ? _buildGroupedDisclosureRow(
                      rowKey: const ValueKey<String>('quick_add_category_row'),
                      surfaces: surfaces,
                      expandedScale: expandedScale,
                      icon: Icons.grid_view_rounded,
                      label: context.tr('分类', 'Category'),
                      valueText: catPath.isEmpty
                          ? context.tr('请选择分类', 'Select category')
                          : catPath,
                      isPlaceholder: catPath.isEmpty,
                      onTap: () => _openCategoryTreePicker(context),
                    )
                  : _buildInlineMultiSplitRows(
                      context: context,
                      semantic: semantic,
                      surfaces: surfaces,
                      isDark: isDark,
                      expandedScale: expandedScale,
                    ),
            ),
          ),
        );
      }

      // 2. 账户行
      addHairline();
      if (state.isWriteOffAction) {
        children.add(
          Padding(
            key: const ValueKey<String>('quick_add_write_off_no_account_hint'),
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 11.0,
            ),
            child: Row(
              children: <Widget>[
                const HigSquircleIconBadge(
                  icon: Icons.info_outline_rounded,
                  tone: HigBadgeTone.neutralSlate,
                ),
                const SizedBox(width: 12.0),
                Expanded(
                  child: BalancedCjkLabel(
                    context.tr(
                      '差额核销不产生实际收付款，无需选择账户',
                      'Write-off generates no cash flow; no account needed',
                    ),
                    style: TextStyle(
                      fontSize: 13.0,
                      color: surfaces.secondaryInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        final bool canDirectCreatePrimary =
            state.eligiblePrimaryAccounts.isEmpty &&
                !primaryDiag.isRevokedOrInvalidLocked &&
                state.selectedAccountId == null &&
                !state.isVisitorDraftFrozen &&
                widget.onCreateFirstAccountRequested != null;
        children.add(
          _buildGroupedDisclosureRow(
            rowKey: const ValueKey<String>(
              'quick_add_primary_account_picker_row',
            ),
            surfaces: surfaces,
            expandedScale: expandedScale,
            icon: Icons.account_balance_wallet_rounded,
            badgeTone: HigBadgeTone.successTeal,
            leadingWidget: _buildSelectedAccountAvatar(
              options: state.eligiblePrimaryAccounts,
              selectedId: state.selectedAccountId,
              diag: primaryDiag,
              fallbackIcon: Icons.account_balance_wallet_rounded,
              fallbackTone: HigBadgeTone.successTeal,
            ),
            label: context.tr('账户', 'Account'),
            valueText: canDirectCreatePrimary
                ? context.tr('+ 创建首个资金账户', '+ Create First Account')
                : _formatAccountSummary(
                    context: context,
                    options: state.eligiblePrimaryAccounts,
                    selectedId: state.selectedAccountId,
                    diag: primaryDiag,
                    emptyHint: primaryDiag.isRevokedOrInvalidLocked
                        ? context.tr('暂无可选替代账户', 'No alternative accounts')
                        : context.tr('暂无可用账户', 'No available accounts'),
                  ),
            isPlaceholder:
                !canDirectCreatePrimary && state.selectedAccountId == null,
            isEmphasizedValue: canDirectCreatePrimary,
            customValueColor:
                canDirectCreatePrimary ? semantic.focusBlue.foreground : null,
            onTap: canDirectCreatePrimary
                ? () {
                    widget.onNonAmountControlInteract?.call();
                    widget.onCreateFirstAccountRequested!(
                      forTransferTarget: false,
                    );
                  }
                : (state.eligiblePrimaryAccounts.isEmpty
                    ? () => widget.onNonAmountControlInteract?.call()
                    : () => _openAccountPickerSheet(
                          context: context,
                          title: context.tr('选择资金账户', 'Select Account'),
                          options: state.eligiblePrimaryAccounts,
                          selectedAccountId: state.selectedAccountId,
                          onSelected: (int id) =>
                              cubit.selectPrimaryAccount(id),
                        )),
          ),
        );
      }
    }

    // 3. 日期时间行
    addHairline();
    children.add(
      _buildGroupedDisclosureRow(
        rowKey: const ValueKey<String>('quick_add_date_time_row'),
        surfaces: surfaces,
        expandedScale: expandedScale,
        icon: Icons.schedule_rounded,
        badgeTone: HigBadgeTone.orderIndigo,
        label: context.tr('时间', 'Time'),
        valueText:
            _formatCompactTradeTime(state.tradeTime, english: context.isEn),
        isPlaceholder: false,
        onTap: () => _openTradeTimeQuickSheet(context),
      ),
    );

    // 4. 备注与票据行（28×28 超椭圆图标徽章 + 无框内联备注输入 + 行尾安静回形针 `📎` 图标按钮）
    addHairline();
    children.add(
      Padding(
        padding: const EdgeInsets.only(left: 16.0, right: 6.0),
        child: Row(
          children: <Widget>[
            const HigSquircleIconBadge(
              icon: Icons.edit_note_rounded,
              tone: HigBadgeTone.neutralSlate,
            ),
            const SizedBox(width: 12.0),
            Expanded(child: widget.inlineNoteField),
            const SizedBox(width: 4.0),
            _buildAttachmentClipButton(
              context: context,
              semantic: semantic,
              surfaces: surfaces,
            ),
          ],
        ),
      ),
    );

    // 5. 票据附件区（异步加载提示 / 失败重试 / 76x76 圆角缩略图灯箱横轨 / Apple Files 文档卡片）
    if (state.isLoadingAttachments ||
        state.attachmentLoadError != null ||
        state.existingAttachments.isNotEmpty ||
        state.newAttachments.isNotEmpty) {
      addHairline();
      children.add(
        _buildMonochromeAttachmentsList(
          context: context,
          semantic: semantic,
          surfaces: surfaces,
        ),
      );
    }

    return children;
  }

  Widget _buildAttachmentClipButton({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final int count = state.activeAttachmentCount;
    return HigCupertinoPressableRow(
      rowKey: const ValueKey<String>('quick_add_pick_attachment_btn'),
      semanticsLabel: count > 0
          ? context.tr(
              '管理票据附件（已选 $count 个）',
              'Manage attachments ($count selected)',
            )
          : context.tr('上传票据附件', 'Attach receipt'),
      borderRadius: BorderRadius.circular(12.0),
      onTap: () {
        widget.onNonAmountControlInteract?.call();
        cubit.pickAndAddAttachments();
      },
      child: Center(
        child: Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(6.0),
              child: Icon(
                Icons.attach_file_rounded,
                size: 20.0,
                color: count > 0
                    ? semantic.focusBlue.foreground
                    : surfaces.secondaryInk,
              ),
            ),
            if (count > 0)
              Positioned(
                right: 0.0,
                top: 0.0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: semantic.focusBlue.solidFill,
                    borderRadius: BorderRadius.circular(999.0),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4.5,
                      vertical: 1.0,
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 10.0,
                        fontWeight: FontWeight.w700,
                        color: semantic.focusBlue.onSolidForeground,
                        fontFeatures: HigTextStyles.tabularFigureFeatures,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildExpandedMoreOptionsRows({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool isDark,
    required bool expandedScale,
    required bool supportsExtras,
    required AmountPrivacyMasker masker,
    required bool hideAmounts,
  }) {
    final List<Widget> rows = <Widget>[];

    void addRow(Widget row) {
      rows
        ..add(const HigInsetHairline())
        ..add(row);
    }

    // 1. 标签行
    addRow(
      _buildGroupedDisclosureRow(
        rowKey: const ValueKey<String>('quick_add_tags_row'),
        surfaces: surfaces,
        expandedScale: expandedScale,
        icon: Icons.sell_rounded,
        badgeTone: HigBadgeTone.pendingAmber,
        label: context.tr('标签', 'Tags'),
        valueText: _formatTagsRowValue(context),
        isPlaceholder: state.selectedTagIds.isEmpty,
        onTap: () => _openTagsMultiPicker(context),
      ),
    );

    // 2. 交易对象行（非转账）
    if (state.billType != 3) {
      addRow(
        _buildGroupedDisclosureRow(
          rowKey: const ValueKey<String>('quick_add_payee_row'),
          surfaces: surfaces,
          expandedScale: expandedScale,
          icon: Icons.storefront_rounded,
          label: context.tr('交易对象', 'Payee'),
          valueText: _formatPayeeRowValue(context),
          isPlaceholder: state.selectedPayeeId == null,
          onTap: () => _openPayeeSinglePicker(context),
        ),
      );
    }

    // 3. 成员行
    addRow(
      _buildGroupedDisclosureRow(
        rowKey: const ValueKey<String>('quick_add_members_row'),
        surfaces: surfaces,
        expandedScale: expandedScale,
        icon: Icons.people_alt_rounded,
        badgeTone: HigBadgeTone.neutralSlate,
        label: context.tr('成员', 'Members'),
        valueText: _formatMembersRowValue(context),
        isPlaceholder: state.selectedMemberIds.isEmpty,
        onTap: () => _openMembersMultiPicker(context),
      ),
    );

    // 4. 优惠与手续费行（230ms Curves.easeOutQuart 平滑展开内联面板）
    if (supportsExtras) {
      final String extrasSummary = _formatExtrasRowValue(context, masker);
      final String noneText = context.tr('无', 'None');
      final String extrasLabel = context.tr('优惠与手续费', 'Discount & Fee');
      final bool showInlineExtras =
          _isExtrasSectionExpanded || state.discountEnabled || state.feeEnabled;
      addRow(
        _buildGroupedDisclosureRow(
          rowKey: const ValueKey<String>('quick_add_extras_row'),
          surfaces: surfaces,
          expandedScale: expandedScale,
          icon: Icons.local_offer_rounded,
          badgeTone: HigBadgeTone.pendingAmber,
          label: extrasLabel,
          valueText: extrasSummary,
          isPlaceholder: extrasSummary == noneText,
          chevronExpanded: showInlineExtras,
          semanticsLabel: masker.formatSemanticsLabel(
            visibleLabel:
                '$extrasLabel${context.tr("，", ", ")}$extrasSummary',
            english: context.isEn,
          ),
          onTap: () {
            setState(() => _isExtrasSectionExpanded = !showInlineExtras);
          },
        ),
      );

      rows.add(
        ClipRect(
          child: AnimatedSize(
            duration: const Duration(milliseconds: 230),
            curve: Curves.easeOutQuart,
            alignment: Alignment.topCenter,
            child: !showInlineExtras
                ? const SizedBox.shrink()
                : _buildInlineMonochromeExtrasPanel(
                    context: context,
                    semantic: semantic,
                    surfaces: surfaces,
                    isDark: isDark,
                    expandedScale: expandedScale,
                    hideAmounts: hideAmounts,
                  ),
          ),
        ),
      );
    }

    // 5. 多分类拆分 CupertinoSwitch 开关行（仅普通支出/收入展示）
    if (!state.capability.requiresEmptyCategoryPair && !state.isOrderV2Mode) {
      addRow(
        _buildGroupedSwitchRow(
          rowKey: const ValueKey<String>('quick_add_split_switch_row'),
          switchKey: const ValueKey<String>('editor_chip_split'),
          semantic: semantic,
          surfaces: surfaces,
          expandedScale: expandedScale,
          icon: Icons.call_split_rounded,
          badgeTone: HigBadgeTone.transferPurple,
          label: context.tr('多分类拆分', 'Split Categories'),
          value: state.isMultiSplitMode,
          activeTrackColor: semantic.focusBlue.solidFill,
          onToggle: () {
            widget.onNonAmountControlInteract?.call();
            cubit.toggleMultiSplitMode();
          },
        ),
      );
    }

    // 6. 关联报销 / 借贷单行（点击弹出干净毛玻璃底部面板）
    if (!state.isEditMode && !state.isCopyMode) {
      addRow(
        _buildGroupedDisclosureRow(
          rowKey: const ValueKey<String>('quick_add_bind_order_row'),
          surfaces: surfaces,
          expandedScale: expandedScale,
          icon: Icons.receipt_long_rounded,
          badgeTone: HigBadgeTone.orderIndigo,
          label: context.tr('关联报销 / 借贷单', 'Link Claim / Loan Order'),
          valueText: _formatOrderRowValue(context),
          isPlaceholder: state.orderContext == null,
          onTap: () => _openOrderBindingBottomSheet(context),
        ),
      );
    }

    // 7. 已确认 CupertinoSwitch 开关行
    final bool confirmLocked = state.orderAction?.isConfirmLockedTrue == true;
    addRow(
      _buildGroupedSwitchRow(
        rowKey: const ValueKey<String>('quick_add_confirm_switch_row'),
        switchKey: const ValueKey<String>('quick_add_chip_confirm'),
        semantic: semantic,
        surfaces: surfaces,
        expandedScale: expandedScale,
        icon: Icons.verified_rounded,
        badgeTone: HigBadgeTone.successTeal,
        label: context.tr('已确认', 'Confirmed'),
        value: state.confirm,
        enabled: !confirmLocked,
        activeTrackColor: semantic.systemSuccessTeal.solidFill,
        onToggle: () {
          widget.onNonAmountControlInteract?.call();
          cubit.toggleConfirm();
        },
      ),
    );

    // 8. 计入统计 CupertinoSwitch 开关行
    addRow(
      _buildGroupedSwitchRow(
        rowKey: const ValueKey<String>('quick_add_include_switch_row'),
        switchKey: const ValueKey<String>('quick_add_chip_include'),
        semantic: semantic,
        surfaces: surfaces,
        expandedScale: expandedScale,
        icon: Icons.pie_chart_rounded,
        badgeTone: HigBadgeTone.focusBlue,
        label: context.tr('计入统计', 'Include in Stats'),
        value: state.include,
        activeTrackColor: semantic.focusBlue.solidFill,
        onToggle: () {
          widget.onNonAmountControlInteract?.call();
          cubit.toggleInclude();
        },
      ),
    );

    return rows;
  }

  Widget _buildInlineMonochromeExtrasPanel({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool isDark,
    required bool expandedScale,
    required bool hideAmounts,
  }) {
    final QuickAddKeypadFocusSlot activeSlot =
        (state.keypadFocusSlot == QuickAddKeypadFocusSlot.discount &&
                state.billType == 1)
            ? QuickAddKeypadFocusSlot.discount
            : (state.keypadFocusSlot == QuickAddKeypadFocusSlot.fee
                ? QuickAddKeypadFocusSlot.fee
                : QuickAddKeypadFocusSlot.mainAmount);

    final String fallbackCatPath =
        QuickAddStructuredFormSections.formatCategoryHierarchyPath(
      categories: state.dictionaries.categories,
      categoryId: state.selectedPrimaryCategoryId,
      fallbackName: state.selectedPrimaryCategoryName,
    );

    final String discountCatText = state.discountCategoryId != null
        ? QuickAddStructuredFormSections.formatCategoryHierarchyPath(
            categories: state.dictionaries.categories,
            categoryId: state.discountCategoryId,
          )
        : (fallbackCatPath.isEmpty
            ? context.tr('跟随主分类', 'Follow Primary Category')
            : context.tr('跟随主分类 ($fallbackCatPath)', 'Follow Primary ($fallbackCatPath)'));

    final String feeCatText = state.feeCategoryId != null
        ? QuickAddStructuredFormSections.formatCategoryHierarchyPath(
            categories: state.dictionaries.categories,
            categoryId: state.feeCategoryId,
          )
        : (fallbackCatPath.isEmpty
            ? context.tr('跟随主分类', 'Follow Primary Category')
            : context.tr('跟随主分类 ($fallbackCatPath)', 'Follow Primary ($fallbackCatPath)'));

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark
            ? HigColorTokens.insetSecondaryDark.withValues(alpha: 0.45)
            : HigColorTokens.subtleRowLight,
        border: Border(
          top: BorderSide(
            color: isDark
                ? HigColorTokens.insetSecondaryDark
                : HigColorTokens.cardDividerLight,
            width: HigCupertinoMetrics.hairlineThickness,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 10.0, 16.0, 8.0),
            child: HigSegmentedControl<QuickAddKeypadFocusSlot>(
              key: const ValueKey<String>('quick_add_extras_focus_segmented'),
              selectedValue: activeSlot,
              onChanged: (QuickAddKeypadFocusSlot slot) {
                if (slot == QuickAddKeypadFocusSlot.discount) {
                  if (!state.discountEnabled) {
                    cubit.toggleDiscountChip();
                  } else {
                    cubit.setKeypadFocusSlot(QuickAddKeypadFocusSlot.discount);
                  }
                } else if (slot == QuickAddKeypadFocusSlot.fee) {
                  if (!state.feeEnabled) {
                    cubit.toggleFeeChip();
                  } else {
                    cubit.setKeypadFocusSlot(QuickAddKeypadFocusSlot.fee);
                  }
                } else {
                  cubit.setKeypadFocusSlot(QuickAddKeypadFocusSlot.mainAmount);
                }
                widget.onAmountSlotInteract?.call();
              },
              items: <HigSegmentItem<QuickAddKeypadFocusSlot>>[
                HigSegmentItem<QuickAddKeypadFocusSlot>(
                  value: QuickAddKeypadFocusSlot.mainAmount,
                  label: context.tr('主金额', 'Amount'),
                ),
                if (state.billType == 1)
                  HigSegmentItem<QuickAddKeypadFocusSlot>(
                    value: QuickAddKeypadFocusSlot.discount,
                    label: context.tr('优惠', 'Discount'),
                    itemKey: const ValueKey<String>('editor_chip_discount'),
                  ),
                HigSegmentItem<QuickAddKeypadFocusSlot>(
                  value: QuickAddKeypadFocusSlot.fee,
                  label: context.tr('手续费', 'Fee'),
                  itemKey: const ValueKey<String>('editor_chip_fee'),
                ),
              ],
            ),
          ),
          if (state.billType == 3 &&
              state.feeEnabled &&
              !state.isCrossCurrencyTransferSideLocked)
            Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 8.0),
              child: HigSegmentedControl<int>(
                key: const ValueKey<String>('quick_add_transfer_side_toggle'),
                selectedValue: state.transferExtraAccountSide,
                onChanged: (int side) {
                  widget.onNonAmountControlInteract?.call();
                  cubit.setTransferExtraAccountSide(side);
                },
                items: <HigSegmentItem<int>>[
                  HigSegmentItem<int>(
                    value: 1,
                    label: context.tr('转出方多扣', 'Charge Sender'),
                    itemKey: const ValueKey<String>('quick_add_transfer_side_1'),
                  ),
                  HigSegmentItem<int>(
                    value: 2,
                    label: context.tr('转入方少收', 'Deduct Recipient'),
                    itemKey: const ValueKey<String>('quick_add_transfer_side_2'),
                  ),
                ],
              ),
            ),
          if (state.billType == 1 &&
              (state.discountEnabled ||
                  activeSlot == QuickAddKeypadFocusSlot.discount)) ...<Widget>[
            const HigInsetHairline(),
            _buildInlineAmountSlotRow(
              rowKey: const ValueKey<String>('quick_add_discount_slot_tile'),
              label: context.tr('优惠金额', 'Discount Amount'),
              rawExpression: state.discountExpression,
              isFocused:
                  state.keypadFocusSlot == QuickAddKeypadFocusSlot.discount,
              semantic: semantic,
              surfaces: surfaces,
              expandedScale: expandedScale,
              onClear: state.discountEnabled
                  ? () {
                      cubit
                        ..setDiscountDraft(expression: '')
                        ..toggleDiscountChip();
                    }
                  : null,
              onTap: () {
                if (!state.discountEnabled) {
                  cubit.toggleDiscountChip();
                } else {
                  cubit.setKeypadFocusSlot(QuickAddKeypadFocusSlot.discount);
                }
                widget.onAmountSlotInteract?.call();
              },
            ),
            if (state.eligibleCategories.isNotEmpty) ...<Widget>[
              const HigInsetHairline(),
              _buildGroupedDisclosureRow(
                rowKey: const ValueKey<String>(
                  'quick_add_discount_category_row',
                ),
                surfaces: surfaces,
                expandedScale: expandedScale,
                label: context.tr('优惠归属分类', 'Discount Category'),
                valueText: discountCatText,
                isPlaceholder: state.discountCategoryId == null,
                onTap: () => _openExtraCategoryPicker(
                  context: context,
                  isDiscount: true,
                ),
              ),
            ],
          ],
          if (state.feeEnabled ||
              activeSlot == QuickAddKeypadFocusSlot.fee) ...<Widget>[
            const HigInsetHairline(),
            _buildInlineAmountSlotRow(
              rowKey: const ValueKey<String>('quick_add_fee_slot_tile'),
              label: context.tr('手续费金额', 'Fee Amount'),
              rawExpression: state.feeExpression,
              isFocused: state.keypadFocusSlot == QuickAddKeypadFocusSlot.fee,
              semantic: semantic,
              surfaces: surfaces,
              expandedScale: expandedScale,
              onClear: state.feeEnabled
                  ? () {
                      cubit
                        ..setFeeDraft(expression: '')
                        ..toggleFeeChip();
                    }
                  : null,
              onTap: () {
                if (!state.feeEnabled) {
                  cubit.toggleFeeChip();
                } else {
                  cubit.setKeypadFocusSlot(QuickAddKeypadFocusSlot.fee);
                }
                widget.onAmountSlotInteract?.call();
              },
            ),
            if (state.billType != 3 &&
                state.eligibleCategories.isNotEmpty) ...<Widget>[
              const HigInsetHairline(),
              _buildGroupedDisclosureRow(
                rowKey: const ValueKey<String>('quick_add_fee_category_row'),
                surfaces: surfaces,
                expandedScale: expandedScale,
                label: context.tr('手续费归属分类', 'Fee Category'),
                valueText: feeCatText,
                isPlaceholder: state.feeCategoryId == null,
                onTap: () => _openExtraCategoryPicker(
                  context: context,
                  isDiscount: false,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildInlineMultiSplitRows({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool isDark,
    required bool expandedScale,
  }) {
    final List<FbTreePickerNode<int>> treeRoots =
        QuickAddStructuredFormSections.buildDictionaryTreeNodes(
      state.eligibleCategories,
    );

    return Column(
      key: const ValueKey<String>('quick_add_multi_split_editor'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < state.splitRows.length; i++) ...<Widget>[
          if (i > 0) const HigInsetHairline(),
          Builder(
            builder: (BuildContext context) {
              final QuickAddSplitRowDraft row = state.splitRows[i];
              final bool rowFocused =
                  state.keypadFocusSlot == QuickAddKeypadFocusSlot.splitRow &&
                      state.focusedSplitRowIndex == i;
              final String catPath =
                  QuickAddStructuredFormSections.formatCategoryHierarchyPath(
                categories: state.dictionaries.categories,
                categoryId: row.categoryId,
                fallbackName: row.categoryName,
              );

              return BlocBuilder<AmountMaskCubit, AmountMaskState>(
                builder: (BuildContext context, AmountMaskState maskState) {
                  final String shownAmount = row.rawExpression.trim().isEmpty
                      ? '0.00'
                      : (maskState.hideAmounts
                          ? AmountPrivacyMasker.maskedToken
                          : row.rawExpression);

                  if (expandedScale) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 8.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              const HigSquircleIconBadge(
                                icon: Icons.call_split_rounded,
                                tone: HigBadgeTone.transferPurple,
                              ),
                              const SizedBox(width: 12.0),
                              Expanded(
                                child: HigCupertinoPressableRow(
                                  rowKey: ValueKey<String>(
                                    'quick_add_split_${i}_cat_picker',
                                  ),
                                  semanticsLabel: context.tr(
                                    '拆分明细 ${i + 1} 分类：${catPath.isEmpty ? "选择分类" : catPath}',
                                    'Split ${i + 1} category: ${catPath.isEmpty ? "Select category" : catPath}',
                                  ),
                                  onTap: () async {
                                    widget.onNonAmountControlInteract?.call();
                                    final int? picked =
                                        await FbHierarchicalPickerSheet
                                            .showSingle<int>(
                                      context: context,
                                      title: context.tr(
                                        '选择拆分明细 ${i + 1} 分类',
                                        'Select Split ${i + 1} Category',
                                      ),
                                      roots: treeRoots,
                                      useSplitRootRail: true,
                                      initialSelectedValue: row.categoryId,
                                    );
                                    if (picked != null) {
                                      cubit.updateSplitRowCategory(i, picked);
                                    }
                                  },
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: BalancedCjkLabel(
                                      context.tr(
                                        '拆分 ${i + 1}：${catPath.isEmpty ? "选择分类 ›" : "$catPath ›"}',
                                        'Split ${i + 1}: ${catPath.isEmpty ? "Select category ›" : "$catPath ›"}',
                                      ),
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w500,
                                        color: catPath.isEmpty
                                            ? surfaces.placeholderInk
                                            : surfaces.primaryInk,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (state.splitRows.length > 1)
                                HigTouchTarget(
                                  key: ValueKey<String>(
                                    'quick_add_split_remove_$i',
                                  ),
                                  semanticsLabel: context.tr(
                                    '移除拆分明细 ${i + 1}',
                                    'Remove split ${i + 1}',
                                  ),
                                  onTap: () {
                                    widget.onNonAmountControlInteract?.call();
                                    cubit.removeSplitRow(i);
                                  },
                                  child: Center(
                                    child: Icon(
                                      Icons.remove_circle_outline_rounded,
                                      size: 18.5,
                                      color: surfaces.mutedInk,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          HigTouchTarget(
                            key: ValueKey<String>(
                              'quick_add_split_amount_slot_$i',
                            ),
                            semanticsLabel:
                                maskState.masker.formatSemanticsLabel(
                              visibleLabel: context.tr(
                                '拆分明细 ${i + 1} 金额 $shownAmount',
                                'Split ${i + 1} amount $shownAmount',
                              ),
                              english: context.isEn,
                            ),
                            onTap: () {
                              cubit.setKeypadFocusSlot(
                                QuickAddKeypadFocusSlot.splitRow,
                                splitRowIndex: i,
                              );
                              widget.onAmountSlotInteract?.call();
                            },
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                shownAmount,
                                style: TextStyle(
                                  fontSize: 15.0,
                                  fontWeight: FontWeight.w700,
                                  color: rowFocused
                                      ? semantic.focusBlue.foreground
                                      : (row.rawExpression.trim().isEmpty
                                          ? surfaces.placeholderInk
                                          : surfaces.primaryInk),
                                  fontFeatures:
                                      HigTextStyles.tabularFigureFeatures,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return Padding(
                    padding: const EdgeInsets.only(left: 16.0, right: 8.0),
                    child: Row(
                      children: <Widget>[
                        const HigSquircleIconBadge(
                          icon: Icons.call_split_rounded,
                          tone: HigBadgeTone.transferPurple,
                        ),
                        const SizedBox(width: 12.0),
                        Expanded(
                          flex: 6,
                          child: HigCupertinoPressableRow(
                            rowKey: ValueKey<String>(
                              'quick_add_split_${i}_cat_picker',
                            ),
                            minHeight: 48.0,
                            semanticsLabel: context.tr(
                              '拆分明细 ${i + 1} 分类：${catPath.isEmpty ? "选择分类" : catPath}',
                              'Split ${i + 1} category: ${catPath.isEmpty ? "Select category" : catPath}',
                            ),
                            onTap: () async {
                              widget.onNonAmountControlInteract?.call();
                              final int? picked =
                                  await FbHierarchicalPickerSheet
                                      .showSingle<int>(
                                context: context,
                                title: context.tr(
                                  '选择拆分明细 ${i + 1} 分类',
                                  'Select Split ${i + 1} Category',
                                ),
                                roots: treeRoots,
                                useSplitRootRail: true,
                                initialSelectedValue: row.categoryId,
                              );
                              if (picked != null) {
                                cubit.updateSplitRowCategory(i, picked);
                              }
                            },
                            child: Row(
                              children: <Widget>[
                                Flexible(
                                  child: BalancedCjkLabel(
                                    catPath.isEmpty
                                        ? context.tr('选择分类', 'Select category')
                                        : catPath,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: catPath.isEmpty
                                          ? surfaces.placeholderInk
                                          : surfaces.primaryInk,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4.0),
                                const HigCupertinoChevron(),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          width: HigCupertinoMetrics.hairlineThickness,
                          height: 22.0,
                          color: isDark
                              ? HigColorTokens.insetSecondaryDark
                              : HigColorTokens.cardDividerLight,
                        ),
                        Expanded(
                          flex: 4,
                          child: HigCupertinoPressableRow(
                            rowKey: ValueKey<String>(
                              'quick_add_split_amount_slot_$i',
                            ),
                            minHeight: 48.0,
                            semanticsLabel:
                                maskState.masker.formatSemanticsLabel(
                              visibleLabel: context.tr(
                                '拆分明细 ${i + 1} 金额 $shownAmount',
                                'Split ${i + 1} amount $shownAmount',
                              ),
                              english: context.isEn,
                            ),
                            onTap: () {
                              cubit.setKeypadFocusSlot(
                                QuickAddKeypadFocusSlot.splitRow,
                                splitRowIndex: i,
                              );
                              widget.onAmountSlotInteract?.call();
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8.0,
                              ),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  shownAmount,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: rowFocused
                                        ? semantic.focusBlue.foreground
                                        : (row.rawExpression.trim().isEmpty
                                            ? surfaces.placeholderInk
                                            : surfaces.primaryInk),
                                    fontFeatures:
                                        HigTextStyles.tabularFigureFeatures,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (state.splitRows.length > 1)
                          HigTouchTarget(
                            key: ValueKey<String>('quick_add_split_remove_$i'),
                            semanticsLabel: context.tr(
                              '移除拆分明细 ${i + 1}',
                              'Remove split ${i + 1}',
                            ),
                            onTap: () {
                              widget.onNonAmountControlInteract?.call();
                              cubit.removeSplitRow(i);
                            },
                            child: Center(
                              child: Icon(
                                Icons.remove_circle_outline_rounded,
                                size: 18.5,
                                color: surfaces.mutedInk,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
        const HigInsetHairline(),
        HigCupertinoPressableRow(
          rowKey: const ValueKey<String>('quick_add_add_split_row_btn'),
          minHeight: 46.0,
          semanticsLabel: context.tr('添加拆分项', 'Add Split Row'),
          onTap: cubit.addSplitRow,
          child: Padding(
            padding: const EdgeInsets.only(
              left: HigCupertinoMetrics.badgedRowHairlineIndent,
              right: 16.0,
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.add_circle_outline_rounded,
                  size: 17.5,
                  color: semantic.focusBlue.foreground,
                ),
                const SizedBox(width: 6.0),
                BalancedCjkLabel(
                  context.tr('添加拆分项', 'Add Split Row'),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: semantic.focusBlue.foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInlineAmountSlotRow({
    required Key rowKey,
    required String label,
    required String rawExpression,
    required bool isFocused,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
    required VoidCallback onTap,
    IconData? icon,
    HigBadgeTone badgeTone = HigBadgeTone.neutralSlate,
    VoidCallback? onClear,
  }) {
    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final bool isEmpty = rawExpression.trim().isEmpty;
        final String shownValue = isEmpty
            ? '0.00'
            : (maskState.hideAmounts
                ? AmountPrivacyMasker.maskedToken
                : rawExpression);

        return Row(
          children: <Widget>[
            Expanded(
              child: HigCupertinoPressableRow(
                rowKey: rowKey,
                minHeight: 48.0,
                semanticsLabel: maskState.masker.formatSemanticsLabel(
                  visibleLabel: '$label $shownValue',
                  english: context.isEn,
                ),
                onTap: onTap,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    icon != null
                        ? 16.0
                        : HigCupertinoMetrics.badgedRowHairlineIndent,
                    11.0,
                    onClear != null ? 4.0 : 16.0,
                    11.0,
                  ),
                  child: expandedScale
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                if (icon != null) ...<Widget>[
                                  HigSquircleIconBadge(
                                    icon: icon,
                                    tone: badgeTone,
                                  ),
                                  const SizedBox(width: 12.0),
                                ],
                                Expanded(
                                  child: BalancedCjkLabel(
                                    label,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: isFocused
                                          ? semantic.focusBlue.foreground
                                          : surfaces.secondaryInk,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2.0),
                            Text(
                              shownValue,
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: isFocused
                                    ? semantic.focusBlue.foreground
                                    : (isEmpty
                                        ? surfaces.placeholderInk
                                        : surfaces.primaryInk),
                                fontFeatures:
                                    HigTextStyles.tabularFigureFeatures,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          children: <Widget>[
                            if (icon != null) ...<Widget>[
                              HigSquircleIconBadge(
                                icon: icon,
                                tone: badgeTone,
                              ),
                              const SizedBox(width: 12.0),
                            ],
                            Expanded(
                              child: BalancedCjkLabel(
                                label,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  color: isFocused
                                      ? semantic.focusBlue.foreground
                                      : surfaces.primaryInk,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8.0),
                            Text(
                              shownValue,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: isFocused
                                    ? semantic.focusBlue.foreground
                                    : (isEmpty
                                        ? surfaces.placeholderInk
                                        : surfaces.primaryInk),
                                fontFeatures:
                                    HigTextStyles.tabularFigureFeatures,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
            if (onClear != null)
              HigTouchTarget(
                semanticsLabel: context.tr('清除$label', 'Clear $label'),
                onTap: onClear,
                child: Center(
                  child: Icon(
                    Icons.cancel_rounded,
                    size: 17.5,
                    color: surfaces.mutedInk,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildGroupedDisclosureRow({
    required Key rowKey,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
    required String label,
    required String valueText,
    required bool isPlaceholder,
    required VoidCallback onTap,
    IconData? icon,
    Widget? leadingWidget,
    HigBadgeTone badgeTone = HigBadgeTone.focusBlue,
    bool chevronExpanded = false,
    bool isEmphasizedValue = false,
    Color? customValueColor,
    String? semanticsLabel,
  }) {
    final Color valueColor = customValueColor ??
        (isPlaceholder
            ? surfaces.placeholderInk
            : (isEmphasizedValue ? surfaces.primaryInk : surfaces.secondaryInk));
    final bool hasLeading = leadingWidget != null || icon != null;

    return HigCupertinoPressableRow(
      rowKey: rowKey,
      minHeight: 49.0,
      semanticsLabel: semanticsLabel ?? '$label：$valueText',
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          hasLeading
              ? 16.0
              : HigCupertinoMetrics.badgedRowHairlineIndent,
          10.0,
          14.0,
          10.0,
        ),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool stackVertically = expandedScale ||
                (constraints.maxWidth.isFinite && constraints.maxWidth < 230.0);

            if (stackVertically) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      if (leadingWidget != null) ...<Widget>[
                        leadingWidget,
                        const SizedBox(width: 12.0),
                      ] else if (icon != null) ...<Widget>[
                        HigSquircleIconBadge(icon: icon, tone: badgeTone),
                        const SizedBox(width: 12.0),
                      ],
                      Expanded(
                        child: BalancedCjkLabel(
                          label,
                          style: TextStyle(
                            fontSize: 14.0,
                            fontWeight: FontWeight.w500,
                            color: surfaces.primaryInk,
                          ),
                        ),
                      ),
                      HigCupertinoChevron(expanded: chevronExpanded),
                    ],
                  ),
                  const SizedBox(height: 3.0),
                  BalancedCjkLabel(
                    valueText,
                    style: TextStyle(
                      fontSize: 13.0,
                      fontWeight: (isPlaceholder && !isEmphasizedValue)
                          ? FontWeight.w400
                          : FontWeight.w500,
                      color: valueColor,
                    ),
                  ),
                ],
              );
            }

            return Row(
              children: <Widget>[
                if (leadingWidget != null) ...<Widget>[
                  leadingWidget,
                  const SizedBox(width: 12.0),
                ] else if (icon != null) ...<Widget>[
                  HigSquircleIconBadge(icon: icon, tone: badgeTone),
                  const SizedBox(width: 12.0),
                ],
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth.isFinite
                        ? constraints.maxWidth * 0.50
                        : 180.0,
                  ),
                  child: BalancedCjkLabel(
                    label,
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w500,
                      color: surfaces.primaryInk,
                    ),
                  ),
                ),
                const SizedBox(width: 8.0),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: BalancedCjkLabel(
                      valueText,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: isPlaceholder
                            ? FontWeight.w400
                            : (isEmphasizedValue
                                ? FontWeight.w600
                                : FontWeight.w500),
                        color: valueColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6.0),
                HigCupertinoChevron(expanded: chevronExpanded),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildGroupedSwitchRow({
    required Key rowKey,
    required Key switchKey,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
    required IconData icon,
    required HigBadgeTone badgeTone,
    required String label,
    required bool value,
    required VoidCallback onToggle,
    Color? activeTrackColor,
    bool enabled = true,
  }) {
    final Widget switchControl = HigCupertinoSwitch(
      switchKey: switchKey,
      value: value,
      activeTrackColor: activeTrackColor ?? semantic.focusBlue.solidFill,
      onChanged: enabled ? (_) => onToggle() : null,
    );

    return HigCupertinoPressableRow(
      rowKey: rowKey,
      minHeight: 49.0,
      selected: value,
      semanticsLabel: context.tr(
        '$label：${value ? "已开启" : "已关闭"}',
        '$label: ${value ? "On" : "Off"}',
      ),
      onTap: enabled ? onToggle : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16.0, 5.0, 12.0, 5.0),
        child: expandedScale
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      HigSquircleIconBadge(icon: icon, tone: badgeTone),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: BalancedCjkLabel(
                          label,
                          style: TextStyle(
                            fontSize: 14.0,
                            fontWeight: FontWeight.w500,
                            color: enabled
                                ? surfaces.primaryInk
                                : surfaces.mutedInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: switchControl,
                  ),
                ],
              )
            : Row(
                children: <Widget>[
                  HigSquircleIconBadge(icon: icon, tone: badgeTone),
                  const SizedBox(width: 12.0),
                  Expanded(
                    child: BalancedCjkLabel(
                      label,
                      style: TextStyle(
                        fontSize: 14.0,
                        fontWeight: FontWeight.w500,
                        color:
                            enabled ? surfaces.primaryInk : surfaces.mutedInk,
                      ),
                    ),
                  ),
                  switchControl,
                ],
              ),
      ),
    );
  }

  static const Set<String> _kArchiveExts = <String>{
    'zip',
    'rar',
    '7z',
    'tar',
    'gz',
  };

  static const Set<String> _kSpreadsheetExts = <String>{
    'xlsx',
    'xls',
    'csv',
  };

  static const Set<String> _kDocumentExts = <String>{
    'docx',
    'doc',
    'txt',
    'rtf',
    'md',
  };

  static String _extractNormalizedExt(String fileName, String? mimeType) {
    final int dotIdx = fileName.lastIndexOf('.');
    if (dotIdx >= 0 && dotIdx < fileName.length - 1) {
      return fileName.substring(dotIdx + 1).trim().toLowerCase();
    }
    final String lowerMime = (mimeType ?? '').toLowerCase();
    if (lowerMime.contains('application/pdf') || lowerMime.endsWith('/pdf')) {
      return 'pdf';
    }
    return '';
  }

  static FortuneAttachmentFileKind _classifyPickedAttachmentKind(
    PickedAttachmentDescriptor picked,
  ) {
    final String lowerMime =
        (picked.mimeType ?? '').trim().toLowerCase().split(';').first.trim();
    final String ext = _extractNormalizedExt(picked.fileName, picked.mimeType);
    if (ext == 'pdf' ||
        lowerMime.contains('application/pdf') ||
        lowerMime.endsWith('/pdf')) {
      return FortuneAttachmentFileKind.pdf;
    }
    if (lowerMime.startsWith('image/') ||
        FortuneFileVo.rasterImageExtensions.contains(ext) ||
        (ext.isEmpty &&
            (lowerMime.isEmpty || lowerMime == 'application/octet-stream') &&
            FortuneFileVo.hasRasterImageMagicBytes(picked.bytes))) {
      return FortuneAttachmentFileKind.image;
    }
    if (_kArchiveExts.contains(ext) ||
        lowerMime.contains('zip') ||
        lowerMime.contains('rar') ||
        lowerMime.contains('7z') ||
        lowerMime.contains('compressed')) {
      return FortuneAttachmentFileKind.archive;
    }
    if (_kSpreadsheetExts.contains(ext) ||
        lowerMime.contains('spreadsheet') ||
        lowerMime.contains('excel') ||
        lowerMime.contains('csv')) {
      return FortuneAttachmentFileKind.spreadsheet;
    }
    if (_kDocumentExts.contains(ext) ||
        lowerMime.contains('word') ||
        lowerMime.startsWith('text/')) {
      return FortuneAttachmentFileKind.document;
    }
    return FortuneAttachmentFileKind.genericFile;
  }

  static String _badgeShortCodeForPicked(
    PickedAttachmentDescriptor picked,
    FortuneAttachmentFileKind kind,
  ) {
    final String ext =
        _extractNormalizedExt(picked.fileName, picked.mimeType).toUpperCase();
    return switch (kind) {
      FortuneAttachmentFileKind.image => ext.isEmpty ? 'IMG' : ext,
      FortuneAttachmentFileKind.pdf => 'PDF',
      FortuneAttachmentFileKind.archive =>
        (ext == 'RAR' || ext == '7Z') ? ext : 'ZIP',
      FortuneAttachmentFileKind.spreadsheet => ext == 'CSV' ? 'CSV' : 'XLS',
      FortuneAttachmentFileKind.document => ext == 'TXT' ? 'TXT' : 'DOC',
      FortuneAttachmentFileKind.genericFile =>
        (ext.isNotEmpty && ext.length <= 4) ? ext : 'FILE',
    };
  }

  /// 将冗长的系统临时文件名（如 `image_picker_CAF84482-9910-4E2A.jpg`）清洗为单行中间省略的干净展示名。
  static String _middleEllipsizeCleanFileName(
    String rawName, {
    int maxChars = 26,
  }) {
    final String trimmed = rawName.trim().isEmpty ? 'attachment' : rawName.trim();
    if (trimmed.length <= maxChars) {
      return trimmed;
    }
    final int dotIdx = trimmed.lastIndexOf('.');
    if (dotIdx > 0 && trimmed.length - dotIdx <= 7) {
      final String stem = trimmed.substring(0, dotIdx);
      final String extWithDot = trimmed.substring(dotIdx);
      final int budget = maxChars - extWithDot.length - 1;
      if (budget >= 8) {
        final int headLen = (budget * 0.6).round();
        final int tailLen = budget - headLen;
        return '${stem.substring(0, headLen)}…${stem.substring(stem.length - tailLen)}$extWithDot';
      }
    }
    final int half = (maxChars - 1) ~/ 2;
    return '${trimmed.substring(0, half)}…${trimmed.substring(trimmed.length - half)}';
  }

  SemanticColorCard _resolveAttachmentBadgeCard(
    FortuneAttachmentFileKind kind,
    FortuneSemanticTheme semantic,
  ) {
    return switch (kind) {
      FortuneAttachmentFileKind.pdf => semantic.dangerCrimson,
      FortuneAttachmentFileKind.archive => semantic.orderIndigo,
      FortuneAttachmentFileKind.spreadsheet => semantic.systemSuccessTeal,
      FortuneAttachmentFileKind.document ||
      FortuneAttachmentFileKind.image ||
      FortuneAttachmentFileKind.genericFile =>
        semantic.focusBlue,
    };
  }

  Widget _buildMonochromeAttachmentsList({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final List<_QuickAddAttachmentEntryVm> imageItems =
        <_QuickAddAttachmentEntryVm>[];
    final List<_QuickAddAttachmentEntryVm> nonImageItems =
        <_QuickAddAttachmentEntryVm>[];
    final List<RetainedExistingAttachment> pendingRemovalItems =
        <RetainedExistingAttachment>[];

    for (final RetainedExistingAttachment existing
        in state.existingAttachments) {
      if (existing.markedForRemoval) {
        pendingRemovalItems.add(existing);
        continue;
      }
      final FortuneFileVo vo = existing.vo;
      final FortuneAttachmentFileKind kind = vo.fileKind;
      final _QuickAddAttachmentEntryVm vm = _QuickAddAttachmentEntryVm(
        idTag: 'existing_${vo.fileId}',
        fileName: vo.originalName,
        formattedSize: vo.formattedSizeText,
        kind: kind,
        badgeShortCode: vo.badgeShortCode,
        bytes: vo.tryDecodeBytes(),
        previewKey: ValueKey<String>(
          kind == FortuneAttachmentFileKind.image
              ? 'quick_add_image_thumb_existing_${vo.fileId}'
              : 'quick_add_file_card_existing_${vo.fileId}',
        ),
        removeKey: ValueKey<String>(
          'quick_add_remove_existing_file_${vo.fileId}',
        ),
        removeSemantics: context.tr(
          '移除附件 ${vo.originalName}',
          'Remove attachment ${vo.originalName}',
        ),
        onRemove: () {
          widget.onNonAmountControlInteract?.call();
          cubit.markExistingAttachmentRemoved(vo.fileId);
        },
      );
      if (kind == FortuneAttachmentFileKind.image) {
        imageItems.add(vm);
      } else {
        nonImageItems.add(vm);
      }
    }

    for (int i = 0; i < state.newAttachments.length; i++) {
      final PickedAttachmentDescriptor picked = state.newAttachments[i];
      final FortuneAttachmentFileKind kind =
          _classifyPickedAttachmentKind(picked);
      final _QuickAddAttachmentEntryVm vm = _QuickAddAttachmentEntryVm(
        idTag: 'new_$i',
        fileName: picked.fileName,
        formattedSize: FortuneFileVo.formatByteCount(picked.sizeBytes),
        kind: kind,
        badgeShortCode: _badgeShortCodeForPicked(picked, kind),
        bytes: picked.bytes,
        previewKey: ValueKey<String>(
          kind == FortuneAttachmentFileKind.image
              ? 'quick_add_image_thumb_new_$i'
              : 'quick_add_file_card_new_$i',
        ),
        removeKey: ValueKey<String>('quick_add_remove_new_file_$i'),
        removeSemantics: context.tr(
          '移除新增附件 ${picked.fileName}',
          'Remove new attachment ${picked.fileName}',
        ),
        onRemove: () {
          widget.onNonAmountControlInteract?.call();
          cubit.removeNewlyPickedAttachmentAt(i);
        },
      );
      if (kind == FortuneAttachmentFileKind.image) {
        imageItems.add(vm);
      } else {
        nonImageItems.add(vm);
      }
    }

    return Padding(
      key: const ValueKey<String>('quick_add_attachments_list_card'),
      padding: const EdgeInsets.fromLTRB(16.0, 10.0, 14.0, 12.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (state.isLoadingAttachments)
            DecoratedBox(
              key: const ValueKey<String>('quick_add_attachments_loading_bar'),
              decoration: BoxDecoration(
                color: surfaces.subtleRowSurface,
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 11.0,
                ),
                child: Row(
                  children: <Widget>[
                    const CupertinoActivityIndicator(radius: 8.5),
                    const SizedBox(width: 9.0),
                    Expanded(
                      child: Text(
                        context.tr('正在加载原有附件...', 'Loading attachments...'),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (state.attachmentLoadError != null)
            DecoratedBox(
              key: const ValueKey<String>('quick_add_attachments_error_bar'),
              decoration: BoxDecoration(
                color: semantic.pendingAmber.tintSurface,
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 9.0,
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8.0,
                  runSpacing: 6.0,
                  children: <Widget>[
                    Text(
                      context.tr(
                        '原有附件加载失败，请重试后再保存',
                        'Failed to load attachments. Retry before saving.',
                      ),
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color: semantic.pendingAmber.foreground,
                      ),
                    ),
                    HigActionChip(
                      key: const ValueKey<String>(
                        'quick_add_attachments_retry_btn',
                      ),
                      label: context.tr('重试', 'Retry'),
                      semanticCard: semantic.pendingAmber,
                      onTap: () {
                        widget.onNonAmountControlInteract?.call();
                        cubit.retryLoadExistingAttachments();
                      },
                    ),
                  ],
                ),
              ),
            ),
          if ((state.isLoadingAttachments ||
                  state.attachmentLoadError != null) &&
              (imageItems.isNotEmpty ||
                  nonImageItems.isNotEmpty ||
                  pendingRemovalItems.isNotEmpty))
            const SizedBox(height: 10.0),
          if (imageItems.isNotEmpty)
            Wrap(
              key: const ValueKey<String>('quick_add_image_thumbnails_rail'),
              spacing: 10.0,
              runSpacing: 10.0,
              children: <Widget>[
                for (int imgIdx = 0; imgIdx < imageItems.length; imgIdx++)
                  _buildQuickAddImageThumbnailTile(
                    context: context,
                    item: imageItems[imgIdx],
                    allImages: imageItems,
                    indexInImages: imgIdx,
                    surfaces: surfaces,
                  ),
              ],
            ),
          if (imageItems.isNotEmpty && nonImageItems.isNotEmpty)
            const SizedBox(height: 10.0),
          for (int fi = 0; fi < nonImageItems.length; fi++) ...<Widget>[
            if (fi > 0) const SizedBox(height: 8.0),
            _buildQuickAddAppleFilesCardRow(
              context: context,
              item: nonImageItems[fi],
              semantic: semantic,
              surfaces: surfaces,
            ),
          ],
          if (pendingRemovalItems.isNotEmpty) ...<Widget>[
            if (imageItems.isNotEmpty || nonImageItems.isNotEmpty)
              const SizedBox(height: 8.0),
            for (int ri = 0;
                ri < pendingRemovalItems.length;
                ri++) ...<Widget>[
              if (ri > 0) const SizedBox(height: 4.0),
              _buildPendingRemovalUndoRow(
                context: context,
                existing: pendingRemovalItems[ri],
                semantic: semantic,
                surfaces: surfaces,
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildQuickAddImageThumbnailTile({
    required BuildContext context,
    required _QuickAddAttachmentEntryVm item,
    required List<_QuickAddAttachmentEntryVm> allImages,
    required int indexInImages,
    required FortuneSurfacePalette surfaces,
  }) {
    final Uint8List? bytes = item.bytes;
    return SizedBox(
      width: 76.0,
      height: 76.0,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned.fill(
            child: GestureDetector(
              key: item.previewKey,
              onTap: () {
                widget.onNonAmountControlInteract?.call();
                _showQuickAddImageLightboxDialog(
                  context: context,
                  imageItems: allImages,
                  initialIndex: indexInImages,
                );
              },
              child: Semantics(
                button: true,
                label: context.tr(
                  '查看票据大图 ${item.fileName}',
                  'Preview receipt image ${item.fileName}',
                ),
                child: Container(
                  width: 76.0,
                  height: 76.0,
                  decoration: BoxDecoration(
                    color: surfaces.insetSurface,
                    borderRadius: BorderRadius.circular(12.0),
                    border: Border.all(
                      color: surfaces.cardDivider,
                      width: HigCupertinoMetrics.hairlineThickness,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: bytes == null || bytes.isEmpty
                      ? _buildQuickAddThumbFallback(item, surfaces)
                      : Image.memory(
                          bytes,
                          width: 76.0,
                          height: 76.0,
                          fit: BoxFit.cover,
                          errorBuilder: (
                            BuildContext ctx,
                            Object err,
                            StackTrace? st,
                          ) =>
                              _buildQuickAddThumbFallback(item, surfaces),
                        ),
                ),
              ),
            ),
          ),
          Positioned(
            top: -4.0,
            right: -4.0,
            child: GestureDetector(
              key: item.removeKey,
              behavior: HitTestBehavior.opaque,
              onTap: item.onRemove,
              child: Semantics(
                button: true,
                label: item.removeSemantics,
                child: SizedBox(
                  width: 32.0,
                  height: 32.0,
                  child: Align(
                    alignment: Alignment.topRight,
                    child: Container(
                      width: 22.0,
                      height: 22.0,
                      decoration: BoxDecoration(
                        color: HigColorTokens.oledCanvasDark
                            .withValues(alpha: 0.76),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: HigColorTokens.cardPrimaryLight
                              .withValues(alpha: 0.88),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.close_rounded,
                        size: 13.5,
                        color: HigColorTokens.cardPrimaryLight,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAddThumbFallback(
    _QuickAddAttachmentEntryVm item,
    FortuneSurfacePalette surfaces,
  ) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.broken_image_outlined,
            size: 18.0,
            color: surfaces.mutedInk,
          ),
          const SizedBox(height: 2.0),
          Text(
            item.badgeShortCode,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: surfaces.mutedInk,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAddAppleFilesCardRow({
    required BuildContext context,
    required _QuickAddAttachmentEntryVm item,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final SemanticColorCard badgeCard = _resolveAttachmentBadgeCard(
      item.kind,
      semantic,
    );
    final String cleanDisplayName =
        _middleEllipsizeCleanFileName(item.fileName);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: surfaces.subtleRowSurface,
        borderRadius: BorderRadius.circular(13.0),
        border: Border.all(
          color: surfaces.cardDivider,
          width: HigCupertinoMetrics.hairlineThickness,
        ),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: HigCupertinoPressableRow(
              rowKey: item.previewKey,
              minHeight: 52.0,
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(13.0),
              ),
              semanticsLabel: context.tr(
                '文件附件 ${item.fileName}，大小 ${item.formattedSize}，点击查看详情',
                'File attachment ${item.fileName}, size ${item.formattedSize}, tap to preview',
              ),
              onTap: () {
                widget.onNonAmountControlInteract?.call();
                _showQuickAddFileInspectorDialog(
                  context: context,
                  item: item,
                );
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(11.0, 8.0, 6.0, 8.0),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 36.0,
                      height: 36.0,
                      decoration: BoxDecoration(
                        color: badgeCard.tintSurface,
                        borderRadius: BorderRadius.circular(9.5),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        item.badgeShortCode,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: badgeCard.foreground,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10.0),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            cleanDisplayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.0,
                              fontWeight: FontWeight.w600,
                              color: surfaces.primaryInk,
                            ),
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            item.formattedSize,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: surfaces.mutedInk,
                              fontFeatures:
                                  HigTextStyles.tabularFigureFeatures,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          HigTouchTarget(
            key: item.removeKey,
            semanticsLabel: item.removeSemantics,
            onTap: item.onRemove,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10.0),
              child: Icon(
                Icons.cancel_rounded,
                size: 18.0,
                color: surfaces.mutedInk,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingRemovalUndoRow({
    required BuildContext context,
    required RetainedExistingAttachment existing,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final String cleanName =
        _middleEllipsizeCleanFileName(existing.vo.originalName, maxChars: 22);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: surfaces.subtleRowSurface,
        borderRadius: BorderRadius.circular(10.0),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12.0, 4.0, 6.0, 4.0),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                context.tr(
                  '待移除：$cleanName',
                  'Pending removal: $cleanName',
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.0,
                  color: surfaces.mutedInk,
                ),
              ),
            ),
            HigTouchTarget(
              key: ValueKey<String>(
                'quick_add_undo_existing_file_${existing.vo.fileId}',
              ),
              semanticsLabel: context.tr(
                '撤销移除 ${existing.vo.originalName}',
                'Undo removal ${existing.vo.originalName}',
              ),
              onTap: () =>
                  cubit.undoExistingAttachmentRemoval(existing.vo.fileId),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Text(
                  context.tr('撤销', 'Undo'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: semantic.focusBlue.foreground,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showQuickAddImageLightboxDialog({
    required BuildContext context,
    required List<_QuickAddAttachmentEntryVm> imageItems,
    required int initialIndex,
  }) async {
    if (imageItems.isEmpty) {
      return;
    }
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: context.tr('关闭票据预览', 'Close Preview'),
      barrierColor: HigColorTokens.oledCanvasDark.withValues(alpha: 0.92),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (
        BuildContext dialogCtx,
        Animation<double> anim,
        Animation<double> secondaryAnim,
      ) {
        return _QuickAddImageLightboxDialog(
          imageItems: imageItems,
          initialIndex: initialIndex.clamp(0, imageItems.length - 1),
        );
      },
    );
  }

  Future<void> _showQuickAddFileInspectorDialog({
    required BuildContext context,
    required _QuickAddAttachmentEntryVm item,
  }) async {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final SemanticColorCard badgeCard = _resolveAttachmentBadgeCard(
      item.kind,
      semantic,
    );

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogCtx) {
        return Dialog(
          key: const ValueKey<String>('quick_add_file_preview_dialog'),
          backgroundColor: surfaces.cardPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22.0),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360.0),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 52.0,
                      height: 52.0,
                      decoration: BoxDecoration(
                        color: badgeCard.tintSurface,
                        borderRadius: BorderRadius.circular(14.0),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        item.badgeShortCode,
                        style: TextStyle(
                          fontSize: 14.0,
                          fontWeight: FontWeight.w800,
                          color: badgeCard.foreground,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14.0),
                  BalancedCjkLabel(
                    item.fileName,
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: surfaces.primaryInk,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  Text(
                    '${item.badgeShortCode} · ${item.formattedSize}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: surfaces.mutedInk,
                      fontFeatures: HigTextStyles.tabularFigureFeatures,
                    ),
                  ),
                  const SizedBox(height: 18.0),
                  HigButton(
                    key: const ValueKey<String>(
                      'quick_add_file_preview_close_btn',
                    ),
                    label: dialogCtx.tr('关闭', 'Close'),
                    variant: HigButtonVariant.secondary,
                    expandFullWidth: true,
                    onPressed: () => Navigator.of(dialogCtx).pop(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRevokedCrimsonLockCard({
    required Key key,
    required FortuneSemanticTheme semantic,
    required String accountName,
    required String warningMessage,
  }) {
    return DecoratedBox(
      key: key,
      decoration: ShapeDecoration(
        color: semantic.dangerCrimson.tintSurface,
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(22.0),
          side: BorderSide(
            color: semantic.dangerCrimson.foreground,
            width: 1.2,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              context.tr('已锁定原绑定项：$accountName', 'Invalid binding locked: $accountName'),
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w700,
                color: semantic.dangerCrimson.foreground,
              ),
            ),
            const SizedBox(height: 3.0),
            Text(
              warningMessage,
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: semantic.dangerCrimson.foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 关联报销 / 借贷单据 Apple HIG 毛玻璃底部选择与快捷新建面板（零空心圆圈 `○`、零厚重线框）。
class _QuickAddOrderBindingSheet extends StatefulWidget {
  const _QuickAddOrderBindingSheet({required this.cubit});

  final QuickAddCubit cubit;

  @override
  State<_QuickAddOrderBindingSheet> createState() =>
      _QuickAddOrderBindingSheetState();
}

class _QuickAddOrderBindingSheetState
    extends State<_QuickAddOrderBindingSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _quickTitleCtrl = TextEditingController();
  final TextEditingController _quickCounterpartyCtrl = TextEditingController();
  late int _selectedOrderType;
  int? _selectedPayeeId;
  bool _showQuickCreate = false;

  @override
  void initState() {
    super.initState();
    _selectedOrderType = widget.cubit.state.orderContext?.orderType ?? 1;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _quickTitleCtrl.dispose();
    _quickCounterpartyCtrl.dispose();
    super.dispose();
  }

  int _defaultBillTypeForOrderType(int type) => switch (type) {
        2 => 9,
        3 => 11,
        _ => 7,
      };

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    const HigTextStyles textStyles = HigTextStyles();

    return BlocBuilder<QuickAddCubit, QuickAddState>(
      bloc: widget.cubit,
      builder: (BuildContext context, QuickAddState state) {
        final List<FilterDictionaryOptionDto> enabledPayees = state
            .dictionaries.payees
            .where((FilterDictionaryOptionDto p) => p.enable)
            .toList(growable: false);

        String selectedPayeeLabel =
            context.tr('从已有交易对象中选择', 'Select from existing payees');
        if (_selectedPayeeId != null) {
          for (final FilterDictionaryOptionDto p in enabledPayees) {
            if (p.id == _selectedPayeeId) {
              selectedPayeeLabel = p.name;
              break;
            }
          }
        }

        final String q = _searchCtrl.text.trim().toLowerCase();
        final List<FinanceOrderQuickAddContextDto> filteredOrders = state
            .availableOrderOptions
            .where((FinanceOrderQuickAddContextDto opt) {
              if (opt.orderType != _selectedOrderType) {
                return false;
              }
              if (q.isEmpty) {
                return true;
              }
              return opt.title.toLowerCase().contains(q) ||
                  opt.counterpartyName.toLowerCase().contains(q) ||
                  '${opt.orderId}'.contains(q);
            })
            .toList(growable: false);

        return Column(
          key: const ValueKey<String>('quick_add_order_binding_sheet'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // 磨砂毛玻璃顶栏 + 36×5pt 胶囊抓手 + 30×30pt 圆形 ✕ + 物理滑动分段栏 + UISearchTextField
            HigVibrancySheetHeader(
              padding: const EdgeInsets.fromLTRB(16.0, 4.0, 10.0, 12.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: BalancedCjkLabel(
                          context.tr('关联报销 / 借贷单', 'Link Claim / Loan Order'),
                          style:
                              textStyles.cardTitle(color: surfaces.primaryInk),
                        ),
                      ),
                      HigSheetCloseButton(
                        buttonKey: const ValueKey<String>(
                          'quick_add_order_sheet_close',
                        ),
                        semanticsLabel:
                            context.tr('关闭单据面板', 'Close order sheet'),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8.0),
                  Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: HigSegmentedControl<int>(
                      selectedValue: _selectedOrderType,
                      onChanged: (int code) {
                        setState(() => _selectedOrderType = code);
                        if (widget.cubit.canBindOrderInWorkbench) {
                          widget.cubit.loadSelectableOrderOptions(
                            forBillType: _defaultBillTypeForOrderType(code),
                          );
                        }
                      },
                      items: <HigSegmentItem<int>>[
                        for (final FinanceOrderType t
                            in FinanceOrderType.values)
                          HigSegmentItem<int>(
                            value: t.code,
                            label: t.labelForLocale(context.languageCode),
                            itemKey: ValueKey<String>(
                              'quick_add_order_opt_type_${t.code}',
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (!_showQuickCreate) ...<Widget>[
                    const SizedBox(height: 8.0),
                    Padding(
                      padding: const EdgeInsets.only(right: 6.0),
                      child: HigCupertinoSearchField(
                        textFieldKey: const ValueKey<String>(
                          'quick_add_order_search_field',
                        ),
                        controller: _searchCtrl,
                        hintText:
                            context.tr('搜索单据标题或编号...', 'Search order title or ID…'),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // `+ 新建单据` / `返回单据列表` 无框纯白分组卡
                    HigGroupedSectionCard(
                      child: HigCupertinoPressableRow(
                        rowKey: const ValueKey<String>(
                          'quick_add_toggle_quick_create_order_btn',
                        ),
                        minHeight: 48.0,
                        semanticsLabel: _showQuickCreate
                            ? context.tr('返回选择已有单据', 'Back to existing orders')
                            : context.tr('新建单据', 'New Order'),
                        onTap: () =>
                            setState(() => _showQuickCreate = !_showQuickCreate),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Row(
                            children: <Widget>[
                              HigSquircleIconBadge(
                                icon: _showQuickCreate
                                    ? Icons.arrow_back_ios_new_rounded
                                    : Icons.add_rounded,
                              ),
                              const SizedBox(width: 12.0),
                              Expanded(
                                child: BalancedCjkLabel(
                                  _showQuickCreate
                                      ? context.tr('返回选择已有单据', 'Back to Existing Orders')
                                      : context.tr('+ 新建单据', '+ New Order'),
                                  style: TextStyle(
                                    fontSize: 14.0,
                                    fontWeight: FontWeight.w600,
                                    color: semantic.focusBlue.foreground,
                                  ),
                                ),
                              ),
                              const HigCupertinoChevron(),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12.0),

                    if (state.orderContext != null && !_showQuickCreate) ...<
                        Widget>[
                      HigGroupedSectionCard(
                        child: HigCupertinoPressableRow(
                          rowKey: const ValueKey<String>(
                            'quick_add_sheet_unbind_order_row',
                          ),
                          minHeight: 48.0,
                          semanticsLabel: context.tr('不关联单据', 'Unlink order'),
                          onTap: () {
                            widget.cubit.clearOrderBindingToOrdinaryExpense();
                            Navigator.of(context).pop();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: BalancedCjkLabel(
                                context.tr('不关联单据（解除当前关联）', 'No Order (Unlink Current)'),
                                style: TextStyle(
                                  fontSize: 14.0,
                                  fontWeight: FontWeight.w500,
                                  color: surfaces.secondaryInk,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12.0),
                    ],

                    if (!_showQuickCreate) ...<Widget>[
                      if (state.isLoadingOrderOptions)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20.0),
                          child: Center(
                            child: Text(
                              context.tr('正在加载进行中单据…', 'Loading active orders…'),
                              style: TextStyle(
                                fontSize: 13.0,
                                color: surfaces.mutedInk,
                              ),
                            ),
                          ),
                        )
                      else if (filteredOrders.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20.0),
                          child: Center(
                            child: BalancedCjkLabel(
                              context.tr(
                                '当前分类暂无可关联单据，可点击上方「+ 新建单据」',
                                'No active orders in this category. Tap "+ New Order" above.',
                              ),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.0,
                                color: surfaces.mutedInk,
                              ),
                            ),
                          ),
                        )
                      else
                        HigGroupedSectionCard(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              for (int i = 0;
                                  i < filteredOrders.length;
                                  i++) ...<Widget>[
                                if (i > 0) const HigInsetHairline(),
                                Builder(
                                  builder: (BuildContext context) {
                                    final FinanceOrderQuickAddContextDto opt =
                                        filteredOrders[i];
                                    final bool isBound =
                                        state.orderContext?.orderId ==
                                            opt.orderId;
                                    final String titleText =
                                        opt.title.trim().isEmpty
                                            ? context.tr('单据 #${opt.orderId}', 'Order #${opt.orderId}')
                                            : '${opt.title.trim()} (#${opt.orderId})';
                                    return HigCupertinoPressableRow(
                                      rowKey: ValueKey<String>(
                                        'quick_add_select_order_opt_${opt.orderId}',
                                      ),
                                      minHeight: 49.0,
                                      selected: isBound,
                                      semanticsLabel: titleText,
                                      onTap: () async {
                                        final bool bound = await widget.cubit
                                            .bindSelectedOrderOption(opt);
                                        if (bound && context.mounted) {
                                          Navigator.of(context).pop();
                                        }
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16.0,
                                          vertical: 11.0,
                                        ),
                                        child: Row(
                                          children: <Widget>[
                                            const HigSquircleIconBadge(
                                              icon: Icons.receipt_long_rounded,
                                              tone: HigBadgeTone.orderIndigo,
                                            ),
                                            const SizedBox(width: 12.0),
                                            Expanded(
                                              child: BalancedCjkLabel(
                                                titleText,
                                                style: TextStyle(
                                                  fontSize: 14.0,
                                                  fontWeight: isBound
                                                      ? FontWeight.w600
                                                      : FontWeight.w500,
                                                  color: isBound
                                                      ? semantic
                                                          .focusBlue.foreground
                                                      : surfaces.primaryInk,
                                                ),
                                              ),
                                            ),
                                            if (isBound)
                                              Icon(
                                                Icons.check_rounded,
                                                size: 20.0,
                                                color: semantic
                                                    .focusBlue.foreground,
                                              ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                    ] else ...<Widget>[
                      HigGroupedSectionCard(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            HigCupertinoTextFieldRow(
                              textFieldKey: const ValueKey<String>(
                                'quick_add_order_create_title',
                              ),
                              label: context.tr('单据标题', 'Title'),
                              controller: _quickTitleCtrl,
                              hintText: context.tr('例如：杭州出差报销', 'e.g. Business Trip Claim'),
                            ),
                            if (enabledPayees.isNotEmpty) ...<Widget>[
                              const HigInsetHairline(indent: 16.0),
                              Padding(
                                padding: const EdgeInsets.all(10.0),
                                child: FbPickerSummaryRow(
                                  key: const ValueKey<String>(
                                    'quick_add_order_create_payee_picker',
                                  ),
                                  leadingIcon: Icons.storefront_rounded,
                                  label: context.tr('已有对象', 'Existing Payee'),
                                  placeholder: _selectedPayeeId == null,
                                  summaryText: selectedPayeeLabel,
                                  onTap: () async {
                                    final FbPickerOption<
                                            FilterDictionaryOptionDto>? picked =
                                        await FbSearchablePickerSheet.showSingle<
                                            FilterDictionaryOptionDto>(
                                      context: context,
                                      title: context.tr('选择往来对象', 'Select Counterparty'),
                                      options: enabledPayees
                                          .map(
                                            (FilterDictionaryOptionDto p) =>
                                                FbPickerOption<
                                                    FilterDictionaryOptionDto>(
                                              value: p,
                                              label: p.name,
                                              leadingIcon:
                                                  Icons.storefront_rounded,
                                            ),
                                          )
                                          .toList(growable: false),
                                      searchHintText:
                                          context.tr('搜索对象名称...', 'Search counterparty…'),
                                    );
                                    if (picked != null) {
                                      setState(() {
                                        _selectedPayeeId = picked.value.id;
                                        _quickCounterpartyCtrl.text =
                                            picked.value.name;
                                      });
                                    }
                                  },
                                ),
                              ),
                            ],
                            const HigInsetHairline(indent: 16.0),
                            HigCupertinoTextFieldRow(
                              textFieldKey: const ValueKey<String>(
                                'quick_add_order_create_counterparty',
                              ),
                              label: context.tr('往来对象', 'Counterparty'),
                              controller: _quickCounterpartyCtrl,
                              hintText: context.tr('商户或往来对象名称', 'Merchant or person name'),
                              onChanged: (_) {
                                if (_selectedPayeeId != null) {
                                  setState(() => _selectedPayeeId = null);
                                }
                              },
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                14.0,
                                8.0,
                                14.0,
                                14.0,
                              ),
                              child: HigButton(
                                key: const ValueKey<String>(
                                  'quick_add_order_create_submit_btn',
                                ),
                                label: context.tr('立即创建并关联', 'Create & Link'),
                                expandFullWidth: true,
                                onPressed: () async {
                                  await widget.cubit.quickCreateAndBindOrder(
                                    title: _quickTitleCtrl.text,
                                    orderType: _selectedOrderType,
                                    counterpartyId: _selectedPayeeId,
                                    counterpartyName:
                                        _quickCounterpartyCtrl.text,
                                  );
                                  if (context.mounted &&
                                      widget.cubit.state.orderContext != null) {
                                    Navigator.of(context).pop();
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _QuickAddAttachmentEntryVm {
  const _QuickAddAttachmentEntryVm({
    required this.idTag,
    required this.fileName,
    required this.formattedSize,
    required this.kind,
    required this.badgeShortCode,
    required this.bytes,
    required this.previewKey,
    required this.removeKey,
    required this.removeSemantics,
    required this.onRemove,
  });

  final String idTag;
  final String fileName;
  final String formattedSize;
  final FortuneAttachmentFileKind kind;
  final String badgeShortCode;
  final Uint8List? bytes;
  final Key previewKey;
  final Key removeKey;
  final String removeSemantics;
  final VoidCallback onRemove;
}

class _QuickAddImageLightboxDialog extends StatefulWidget {
  const _QuickAddImageLightboxDialog({
    required this.imageItems,
    required this.initialIndex,
  });

  final List<_QuickAddAttachmentEntryVm> imageItems;
  final int initialIndex;

  @override
  State<_QuickAddImageLightboxDialog> createState() =>
      _QuickAddImageLightboxDialogState();
}

class _QuickAddImageLightboxDialogState
    extends State<_QuickAddImageLightboxDialog> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int next) {
    if (next < 0 || next >= widget.imageItems.length) {
      return;
    }
    setState(() => _currentIndex = next);
    _pageController.animateToPage(
      next,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData mq = MediaQuery.of(context);
    final double topSafe = HigSafeAreaMetrics.topInsetFrom(mq);
    final double bottomSafe = HigSafeAreaMetrics.bottomInsetFrom(mq);
    final _QuickAddAttachmentEntryVm current =
        widget.imageItems[_currentIndex];
    final int total = widget.imageItems.length;

    return Material(
      key: const ValueKey<String>('quick_add_image_lightbox_dialog'),
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          PageView.builder(
            key: const ValueKey<String>('quick_add_lightbox_page_view'),
            controller: _pageController,
            itemCount: total,
            onPageChanged: (int idx) => setState(() => _currentIndex = idx),
            itemBuilder: (BuildContext context, int pageIdx) {
              final _QuickAddAttachmentEntryVm entry =
                  widget.imageItems[pageIdx];
              final Uint8List? bytes = entry.bytes;
              return InteractiveViewer(
                key: ValueKey<String>(
                  'quick_add_lightbox_interactive_viewer_$pageIdx',
                ),
                minScale: 1.0,
                maxScale: 4.0,
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      12.0,
                      topSafe + 60.0,
                      12.0,
                      bottomSafe + 72.0,
                    ),
                    child: bytes == null || bytes.isEmpty
                        ? const Icon(
                            Icons.broken_image_outlined,
                            size: 48.0,
                            color: HigColorTokens.cardPrimaryLight,
                          )
                        : Image.memory(
                            bytes,
                            fit: BoxFit.contain,
                            errorBuilder: (
                              BuildContext ctx,
                              Object err,
                              StackTrace? st,
                            ) =>
                                const Icon(
                              Icons.broken_image_outlined,
                              size: 48.0,
                              color: HigColorTokens.cardPrimaryLight,
                            ),
                          ),
                  ),
                ),
              );
            },
          ),
          Positioned(
            top: topSafe + 8.0,
            left: 16.0,
            right: 16.0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: HigColorTokens.elevatedBarDark
                        .withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(999.0),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12.0,
                      vertical: 6.0,
                    ),
                    child: Text(
                      '${_currentIndex + 1} / $total',
                      key: const ValueKey<String>(
                        'quick_add_lightbox_page_indicator',
                      ),
                      style: const TextStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w700,
                        color: HigColorTokens.cardPrimaryLight,
                        fontFeatures: HigTextStyles.tabularFigureFeatures,
                      ),
                    ),
                  ),
                ),
                HigTouchTarget(
                  key: const ValueKey<String>('quick_add_lightbox_close_btn'),
                  semanticsLabel: context.tr('关闭预览', 'Close Preview'),
                  onTap: () => Navigator.of(context).pop(),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: HigColorTokens.elevatedBarDark
                          .withValues(alpha: 0.84),
                      shape: BoxShape.circle,
                    ),
                    child: const SizedBox(
                      width: 36.0,
                      height: 36.0,
                      child: Center(
                        child: Icon(
                          Icons.close_rounded,
                          size: 20.0,
                          color: HigColorTokens.cardPrimaryLight,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: bottomSafe + 14.0,
            left: 16.0,
            right: 16.0,
            child: Row(
              children: <Widget>[
                if (total > 1)
                  HigTouchTarget(
                    key: const ValueKey<String>('quick_add_lightbox_prev_btn'),
                    semanticsLabel: context.tr('上一张', 'Previous'),
                    onTap: _currentIndex > 0
                        ? () => _goToPage(_currentIndex - 1)
                        : null,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: HigColorTokens.elevatedBarDark.withValues(
                          alpha: _currentIndex > 0 ? 0.82 : 0.35,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const SizedBox(
                        width: 36.0,
                        height: 36.0,
                        child: Center(
                          child: Icon(
                            Icons.chevron_left_rounded,
                            size: 22.0,
                            color: HigColorTokens.cardPrimaryLight,
                          ),
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          _QuickAddStructuredFormSectionsState
                              ._middleEllipsizeCleanFileName(
                            current.fileName,
                            maxChars: 30,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w600,
                            color: HigColorTokens.cardPrimaryLight,
                          ),
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          current.formattedSize,
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: HigColorTokens.cardPrimaryLight
                                .withValues(alpha: 0.78),
                            fontFeatures: HigTextStyles.tabularFigureFeatures,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (total > 1)
                  HigTouchTarget(
                    key: const ValueKey<String>('quick_add_lightbox_next_btn'),
                    semanticsLabel: context.tr('下一张', 'Next'),
                    onTap: _currentIndex < total - 1
                        ? () => _goToPage(_currentIndex + 1)
                        : null,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: HigColorTokens.elevatedBarDark.withValues(
                          alpha: _currentIndex < total - 1 ? 0.82 : 0.35,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const SizedBox(
                        width: 36.0,
                        height: 36.0,
                        child: Center(
                          child: Icon(
                            Icons.chevron_right_rounded,
                            size: 22.0,
                            color: HigColorTokens.cardPrimaryLight,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

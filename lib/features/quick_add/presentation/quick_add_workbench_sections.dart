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
        message:
            '复制自流水 #${state.copySourceBillId ?? "-"} · 旧附件已清空${state.modifiedSinceCopy ? "（已修改）" : ""}',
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
        message: '正在编辑流水 #${state.editingBillId} · ${state.capability.labelZh}',
        actionKey: const ValueKey<String>('quick_add_cancel_edit_btn'),
        actionLabel: '退出编辑',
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
        message:
            '已关联单据 #${state.orderContext!.orderId} · ${state.orderAction?.labelZh ?? state.capability.labelZh}',
        actionKey: (!state.isEditMode && !state.isCopyMode)
            ? const ValueKey<String>('quick_add_unbind_order_btn')
            : null,
        actionLabel: (!state.isEditMode && !state.isCopyMode) ? '解除关联' : null,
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
  }) {
    final String sym = resolveQuickAddCurrencySymbol(eq.accountCurrency);
    String fmt(DecimalMoney m) =>
        masker.formatMoney(m, currencyPrefix: sym);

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
                  const HigSegmentItem<QuickAddKeypadFocusSlot>(
                    value: QuickAddKeypadFocusSlot.mainAmount,
                    label: '主金额',
                    itemKey: ValueKey<String>('quick_add_focus_main_amount'),
                  ),
                  if (state.billType == 1)
                    const HigSegmentItem<QuickAddKeypadFocusSlot>(
                      value: QuickAddKeypadFocusSlot.discount,
                      label: '优惠',
                      itemKey: ValueKey<String>('quick_add_focus_discount'),
                    ),
                  const HigSegmentItem<QuickAddKeypadFocusSlot>(
                    value: QuickAddKeypadFocusSlot.fee,
                    label: '手续费',
                    itemKey: ValueKey<String>('quick_add_focus_fee'),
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
                  );
                  return Semantics(
                    label: masker.formatSemanticsLabel(
                      visibleLabel: summaryLine,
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
                      '${eq.formatForeignPrimaryLine(masker)}，${eq.formatForeignSecondaryLine(masker)}',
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
                          eq.formatForeignSecondaryLine(masker),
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
            ? '选择收入分类'
            : '选择支出分类';
    final int? pickedId = await FbHierarchicalPickerSheet.showSingle<int>(
      context: context,
      title: pickerTitle,
      roots: roots,
      useSplitRootRail: true,
      initialSelectedValue: state.selectedPrimaryCategoryId,
      emptyResultText: '未找到匹配的分类',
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
      title: isDiscount ? '选择优惠关联分类' : '选择手续费关联分类',
      roots: roots,
      useSplitRootRail: true,
      initialSelectedValue: currentId ?? state.selectedPrimaryCategoryId,
      emptyResultText: '未找到匹配的分类',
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
          final String currDisplay = FbCurrencyDisplayHelper.formatDisplayLabel(
            rawCode: acc.currencyCode,
          );
          final String cleanIso =
              FbCurrencyDisplayHelper.extractCleanIsoCode(acc.currencyCode);
          final String balanceShown = hideAmounts
              ? AmountPrivacyMasker.maskedToken
              : '$cleanIso ${acc.balance.toWireFixed2()}';
          return FbPickerOption<int>(
            value: acc.accountId,
            label: acc.accountName,
            groupLabel: acc.accountType.labelZh,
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
              currDisplay,
              ...FbCurrencyDisplayHelper.buildSearchKeywords(
                rawCode: acc.currencyCode,
              ),
            ],
            semanticsLabel: masker.formatSemanticsLabel(
              visibleLabel: '${acc.accountName}，余额 $balanceShown',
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
      searchHintText: '搜索账户名称、分组或币种...',
      emptyResultText: '未找到匹配的资金账户',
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
      title: '选择标签（可多选）',
      roots: roots,
      initialSelectedValues: state.selectedTagIds.toSet(),
      searchHintText: '搜索标签名称或上级路径...',
      emptyResultText: '未找到匹配的标签',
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
      title: '选择交易对象',
      options: options,
      initialSelectedValue: state.selectedPayeeId,
      allowClear: true,
      clearLabel: '不指定交易对象',
      onCleared: () => cubit.selectPayee(null),
      searchHintText: '搜索商户或往来对象名称...',
      emptyResultText: '未找到匹配的交易对象',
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
      title: '选择账本成员（可多选）',
      options: options,
      initialSelectedValues: state.selectedMemberIds.toSet(),
      searchHintText: '搜索成员名称...',
      emptyResultText: '未找到匹配的账本成员',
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

    final List<FbPickerOption<String>> presets = <FbPickerOption<String>>[
      FbPickerOption<String>(
        value: fmt(now),
        label: '当前时间（${_formatCompactTradeTime(fmt(now))}）',
        groupLabel: '快捷时间',
        leadingIcon: Icons.access_time_filled_rounded,
      ),
      FbPickerOption<String>(
        value: fmt(yesterday),
        label: '昨天同一时刻（${_formatCompactTradeTime(fmt(yesterday))}）',
        groupLabel: '快捷时间',
        leadingIcon: Icons.history_rounded,
      ),
      FbPickerOption<String>(
        value: fmt(twoDaysAgo),
        label: '前天同一时刻（${_formatCompactTradeTime(fmt(twoDaysAgo))}）',
        groupLabel: '快捷时间',
        leadingIcon: Icons.history_rounded,
      ),
      const FbPickerOption<String>(
        value: '__PICK_CUSTOM_DATE__',
        label: '自定义日期与时间…',
        groupLabel: '精确选择',
        leadingIcon: Icons.calendar_month_rounded,
      ),
    ];

    final FbPickerOption<String>? chosen =
        await FbSearchablePickerSheet.showSingle<String>(
      context: context,
      title: '选择记账时间',
      options: presets,
      searchHintText: '搜索快捷日期...',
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

  static String _formatCompactTradeTime(String raw) {
    final String t = raw.trim();
    final DateTime? dt = _tryParseTradeTime(t);
    if (dt != null) {
      final DateTime now = DateTime.now();
      String p2(int n) => n.toString().padLeft(2, '0');
      final String hhmm = '${p2(dt.hour)}:${p2(dt.minute)}';
      if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
        return '今天 $hhmm';
      }
      return '${p2(dt.month)}-${p2(dt.day)} $hhmm';
    }
    if (t.length >= 16) {
      return t.substring(5, 16);
    }
    return t.isEmpty ? '今天' : t;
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
    return '请选择账户';
  }

  String _formatTagsRowValue({bool compactForOverview = false}) {
    if (state.selectedTagIds.isEmpty) {
      return '未选择';
    }
    String firstName = '';
    for (final FilterDictionaryOptionDto t in state.dictionaries.tags) {
      if (t.id == state.selectedTagIds.first) {
        firstName = t.name;
        break;
      }
    }
    if (state.selectedTagIds.length == 1) {
      return firstName.isEmpty ? '已选 1 项' : '#$firstName';
    }
    if (compactForOverview) {
      return firstName.isEmpty
          ? '标签${state.selectedTagIds.length}项'
          : '#$firstName 等${state.selectedTagIds.length}项';
    }
    return firstName.isEmpty
        ? '已选 ${state.selectedTagIds.length} 项'
        : '#$firstName 等 ${state.selectedTagIds.length} 项';
  }

  String _formatPayeeRowValue() {
    if (state.selectedPayeeId == null) {
      return '未指定';
    }
    for (final FilterDictionaryOptionDto p in state.dictionaries.payees) {
      if (p.id == state.selectedPayeeId) {
        return p.name;
      }
    }
    return '已指定';
  }

  String _formatMembersRowValue() {
    if (state.selectedMemberIds.isEmpty) {
      return '未指定';
    }
    String firstName = '';
    for (final FilterDictionaryOptionDto m in state.dictionaries.members) {
      if (m.id == state.selectedMemberIds.first) {
        firstName = m.name;
        break;
      }
    }
    if (state.selectedMemberIds.length == 1) {
      return firstName.isEmpty ? '已选 1 人' : firstName;
    }
    return firstName.isEmpty
        ? '已选 ${state.selectedMemberIds.length} 人'
        : '$firstName 等 ${state.selectedMemberIds.length} 人';
  }

  String _formatExtrasRowValue(AmountPrivacyMasker masker) {
    final QuickAddEquationSummary eq = state.liveEquationSummary;
    final String sym = resolveQuickAddCurrencySymbol(eq.accountCurrency);
    final List<String> segments = <String>[];
    if (state.discountEnabled || !eq.discountTotal.isZero) {
      final String val =
          masker.formatMoney(eq.discountTotal, currencyPrefix: sym);
      segments.add('优惠 $val');
    }
    if (state.feeEnabled || !eq.feeTotal.isZero) {
      final String val = masker.formatMoney(eq.feeTotal, currencyPrefix: sym);
      segments.add('手续费 $val');
    }
    return segments.isEmpty ? '无' : segments.join(' / ');
  }

  String _formatOrderRowValue() {
    final FinanceOrderQuickAddContextDto? ord = state.orderContext;
    if (ord == null) {
      return '不关联';
    }
    final String title = ord.title.trim().isEmpty
        ? '单据 #${ord.orderId}'
        : '${ord.title.trim()} (#${ord.orderId})';
    return title;
  }

  String _formatCollapsedMoreOptionsOverview(AmountPrivacyMasker masker) {
    if (!_hasNonDefaultAdvancedOptions(state)) {
      return '标签 · 商户 · 优惠 · 拆分';
    }
    final List<String> modified = <String>[];
    if (state.selectedTagIds.isNotEmpty) {
      modified.add(_formatTagsRowValue(compactForOverview: true));
    }
    if (state.selectedPayeeId != null) {
      modified.add(_formatPayeeRowValue());
    }
    if (state.selectedMemberIds.isNotEmpty) {
      modified.add(_formatMembersRowValue());
    }
    if (state.discountEnabled ||
        !state.liveEquationSummary.discountTotal.isZero ||
        state.feeEnabled ||
        !state.liveEquationSummary.feeTotal.isZero) {
      modified.add(_formatExtrasRowValue(masker));
    }
    if (state.isMultiSplitMode) {
      modified.add('多分类拆分');
    }
    if (state.orderContext != null) {
      modified.add(_formatOrderRowValue());
    }
    if (!state.confirm) {
      modified.add('待确认');
    }
    if (!state.include) {
      modified.add('不计入统计');
    }
    return modified.isEmpty ? '标签 · 商户 · 优惠 · 拆分' : modified.join(' · ');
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
                : '原选失效分类',
            warningMessage: '! ${catFail.reasonZh}',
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
            warningMessage: primaryDiag.crimsonWarningMessage ??
                (state.billType == 3
                    ? '! 原选账户权限已变更，请重新选择转出账户'
                    : '! 原选账户权限已撤销，请手动改选其他账户'),
          ),
          const SizedBox(height: 8.0),
        ],
        if (state.billType == 3 && toDiag.isRevokedOrInvalidLocked) ...<Widget>[
          _buildRevokedCrimsonLockCard(
            key: const ValueKey<String>('quick_add_revoked_to_account_card'),
            semantic: semantic,
            accountName: toDiag.boundAccountName,
            warningMessage: toDiag.crimsonWarningMessage ??
                '! 原选转入账户权限已变更，请重新选择转入账户',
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
                _formatCollapsedMoreOptionsOverview(masker);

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
                    label: '更多选项',
                    valueText: overviewText,
                    isPlaceholder: !hasModifiedAdvanced,
                    isEmphasizedValue: hasModifiedAdvanced,
                    chevronExpanded: _isMoreOptionsExpanded,
                    semanticsLabel: masker.formatSemanticsLabel(
                      visibleLabel: '更多选项，$overviewText',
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
                state.inlineValidationError!,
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
                  label: '转出账户',
                  valueText: canDirectCreateSource
                      ? '+ 创建首个资金账户'
                      : _formatAccountSummary(
                          options: state.eligiblePrimaryAccounts,
                          selectedId: state.selectedAccountId,
                          diag: primaryDiag,
                          emptyHint: '暂无可用转出账户',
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
                                title: '选择转出账户',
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
                    semanticsLabel: '互换转出与转入账户',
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
                  label: '转入账户',
                  valueText: canDirectCreateTarget
                      ? '+ 创建首个资金账户'
                      : _formatAccountSummary(
                          options: state.eligibleTransferTargetAccounts,
                          selectedId: state.selectedToAccountId,
                          diag: toDiag,
                          emptyHint: '暂无可用转入账户',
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
                                title: '选择转入账户',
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
                label:
                    '转入折算额 (${FbCurrencyDisplayHelper.extractCleanIsoCode(toDiag.currencyCode.isEmpty ? state.bookBaseCurrency : toDiag.currencyCode)})',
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
                      label: '分类',
                      valueText: catPath.isEmpty ? '请选择分类' : catPath,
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
                    '差额核销不产生实际收付款，无需选择账户',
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
            label: '账户',
            valueText: canDirectCreatePrimary
                ? '+ 创建首个资金账户'
                : _formatAccountSummary(
                    options: state.eligiblePrimaryAccounts,
                    selectedId: state.selectedAccountId,
                    diag: primaryDiag,
                    emptyHint: primaryDiag.isRevokedOrInvalidLocked
                        ? '暂无可选替代账户'
                        : '暂无可用账户',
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
                          title: '选择资金账户',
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
        label: '时间',
        valueText: _formatCompactTradeTime(state.tradeTime),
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
              semantic: semantic,
              surfaces: surfaces,
            ),
          ],
        ),
      ),
    );

    // 已选附件清单（56pt 缩进极细线行）
    if (state.existingAttachments.isNotEmpty ||
        state.newAttachments.isNotEmpty) {
      addHairline();
      children.add(
        _buildMonochromeAttachmentsList(
          semantic: semantic,
          surfaces: surfaces,
        ),
      );
    }

    return children;
  }

  Widget _buildAttachmentClipButton({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final int count = state.activeAttachmentCount;
    return HigCupertinoPressableRow(
      rowKey: const ValueKey<String>('quick_add_pick_attachment_btn'),
      semanticsLabel: count > 0 ? '管理票据附件（已选 $count 个）' : '上传票据附件',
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
        label: '标签',
        valueText: _formatTagsRowValue(),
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
          label: '交易对象',
          valueText: _formatPayeeRowValue(),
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
        label: '成员',
        valueText: _formatMembersRowValue(),
        isPlaceholder: state.selectedMemberIds.isEmpty,
        onTap: () => _openMembersMultiPicker(context),
      ),
    );

    // 4. 优惠与手续费行（230ms Curves.easeOutQuart 平滑展开内联面板）
    if (supportsExtras) {
      final String extrasSummary = _formatExtrasRowValue(masker);
      final bool showInlineExtras =
          _isExtrasSectionExpanded || state.discountEnabled || state.feeEnabled;
      addRow(
        _buildGroupedDisclosureRow(
          rowKey: const ValueKey<String>('quick_add_extras_row'),
          surfaces: surfaces,
          expandedScale: expandedScale,
          icon: Icons.local_offer_rounded,
          badgeTone: HigBadgeTone.pendingAmber,
          label: '优惠与手续费',
          valueText: extrasSummary,
          isPlaceholder: extrasSummary == '无',
          chevronExpanded: showInlineExtras,
          semanticsLabel: masker.formatSemanticsLabel(
            visibleLabel: '优惠与手续费，$extrasSummary',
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
          label: '多分类拆分',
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
          label: '关联报销 / 借贷单',
          valueText: _formatOrderRowValue(),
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
        label: '已确认',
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
        label: '计入统计',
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
        : (fallbackCatPath.isEmpty ? '跟随主分类' : '跟随主分类 ($fallbackCatPath)');

    final String feeCatText = state.feeCategoryId != null
        ? QuickAddStructuredFormSections.formatCategoryHierarchyPath(
            categories: state.dictionaries.categories,
            categoryId: state.feeCategoryId,
          )
        : (fallbackCatPath.isEmpty ? '跟随主分类' : '跟随主分类 ($fallbackCatPath)');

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
                const HigSegmentItem<QuickAddKeypadFocusSlot>(
                  value: QuickAddKeypadFocusSlot.mainAmount,
                  label: '主金额',
                ),
                if (state.billType == 1)
                  const HigSegmentItem<QuickAddKeypadFocusSlot>(
                    value: QuickAddKeypadFocusSlot.discount,
                    label: '优惠',
                    itemKey: ValueKey<String>('editor_chip_discount'),
                  ),
                const HigSegmentItem<QuickAddKeypadFocusSlot>(
                  value: QuickAddKeypadFocusSlot.fee,
                  label: '手续费',
                  itemKey: ValueKey<String>('editor_chip_fee'),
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
                items: const <HigSegmentItem<int>>[
                  HigSegmentItem<int>(
                    value: 1,
                    label: '转出方多扣',
                    itemKey: ValueKey<String>('quick_add_transfer_side_1'),
                  ),
                  HigSegmentItem<int>(
                    value: 2,
                    label: '转入方少收',
                    itemKey: ValueKey<String>('quick_add_transfer_side_2'),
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
              label: '优惠金额',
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
                label: '优惠归属分类',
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
              label: '手续费金额',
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
                label: '手续费归属分类',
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
                                  semanticsLabel:
                                      '拆分明细 ${i + 1} 分类：${catPath.isEmpty ? "选择分类" : catPath}',
                                  onTap: () async {
                                    widget.onNonAmountControlInteract?.call();
                                    final int? picked =
                                        await FbHierarchicalPickerSheet
                                            .showSingle<int>(
                                      context: context,
                                      title: '选择拆分明细 ${i + 1} 分类',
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
                                      '拆分 ${i + 1}：${catPath.isEmpty ? "选择分类 ›" : "$catPath ›"}',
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
                                  semanticsLabel: '移除拆分明细 ${i + 1}',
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
                              visibleLabel: '拆分明细 ${i + 1} 金额 $shownAmount',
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
                            semanticsLabel:
                                '拆分明细 ${i + 1} 分类：${catPath.isEmpty ? "选择分类" : catPath}',
                            onTap: () async {
                              widget.onNonAmountControlInteract?.call();
                              final int? picked =
                                  await FbHierarchicalPickerSheet
                                      .showSingle<int>(
                                context: context,
                                title: '选择拆分明细 ${i + 1} 分类',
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
                                    catPath.isEmpty ? '选择分类' : catPath,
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
                              visibleLabel: '拆分明细 ${i + 1} 金额 $shownAmount',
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
                            semanticsLabel: '移除拆分明细 ${i + 1}',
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
          semanticsLabel: '添加拆分项',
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
                  '添加拆分项',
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
                semanticsLabel: '清除$label',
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
      semanticsLabel: '$label：${value ? "已开启" : "已关闭"}',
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

  Widget _buildMonochromeAttachmentsList({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return Column(
      key: const ValueKey<String>('quick_add_attachments_list_card'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int idx = 0; idx < state.existingAttachments.length; idx++) ...<
            Widget>[
          if (idx > 0) const HigInsetHairline(),
          Builder(
            builder: (BuildContext context) {
              final RetainedExistingAttachment existing =
                  state.existingAttachments[idx];
              return Padding(
                padding: const EdgeInsets.fromLTRB(
                  HigCupertinoMetrics.badgedRowHairlineIndent,
                  4.0,
                  8.0,
                  4.0,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: BalancedCjkLabel(
                        existing.markedForRemoval
                            ? '待移除：${existing.vo.originalName}'
                            : '${existing.vo.originalName} (${existing.vo.formattedSizeText})',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: existing.markedForRemoval
                              ? surfaces.mutedInk
                              : surfaces.secondaryInk,
                        ),
                      ),
                    ),
                    if (!existing.markedForRemoval)
                      HigTouchTarget(
                        key: ValueKey<String>(
                          'quick_add_remove_existing_file_${existing.vo.fileId}',
                        ),
                        semanticsLabel: '移除附件 ${existing.vo.originalName}',
                        onTap: () => cubit.markExistingAttachmentRemoved(
                          existing.vo.fileId,
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8.0,
                            ),
                            child: Text(
                              '移除',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: surfaces.secondaryInk,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      HigTouchTarget(
                        key: ValueKey<String>(
                          'quick_add_undo_existing_file_${existing.vo.fileId}',
                        ),
                        semanticsLabel: '撤销移除 ${existing.vo.originalName}',
                        onTap: () => cubit.undoExistingAttachmentRemoval(
                          existing.vo.fileId,
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8.0,
                            ),
                            child: Text(
                              '撤销',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: semantic.focusBlue.foreground,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
        for (int i = 0; i < state.newAttachments.length; i++) ...<Widget>[
          if (state.existingAttachments.isNotEmpty || i > 0)
            const HigInsetHairline(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              HigCupertinoMetrics.badgedRowHairlineIndent,
              4.0,
              8.0,
              4.0,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: BalancedCjkLabel(
                    '${state.newAttachments[i].fileName} (${FortuneFileVo.formatByteCount(state.newAttachments[i].sizeBytes)})',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: surfaces.secondaryInk,
                    ),
                  ),
                ),
                HigTouchTarget(
                  key: ValueKey<String>('quick_add_remove_new_file_$i'),
                  semanticsLabel: '移除新增附件 ${state.newAttachments[i].fileName}',
                  onTap: () => cubit.removeNewlyPickedAttachmentAt(i),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: Icon(
                        Icons.cancel_rounded,
                        size: 17.5,
                        color: surfaces.mutedInk,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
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
              '已锁定原绑定项：$accountName',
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

        String selectedPayeeLabel = '从已有交易对象中选择';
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
                          '关联报销 / 借贷单',
                          style:
                              textStyles.cardTitle(color: surfaces.primaryInk),
                        ),
                      ),
                      HigSheetCloseButton(
                        buttonKey: const ValueKey<String>(
                          'quick_add_order_sheet_close',
                        ),
                        semanticsLabel: '关闭单据面板',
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
                            label: t.labelZh,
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
                        hintText: '搜索单据标题或编号...',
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
                        semanticsLabel:
                            _showQuickCreate ? '返回选择已有单据' : '新建单据',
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
                                  _showQuickCreate ? '返回选择已有单据' : '+ 新建单据',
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
                          semanticsLabel: '不关联单据',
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
                                '不关联单据（解除当前关联）',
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
                              '正在加载进行中单据…',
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
                              '当前分类暂无可关联单据，可点击上方「+ 新建单据」',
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
                                            ? '单据 #${opt.orderId}'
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
                              label: '单据标题',
                              controller: _quickTitleCtrl,
                              hintText: '例如：杭州出差报销',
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
                                  label: '已有对象',
                                  placeholder: _selectedPayeeId == null,
                                  summaryText: selectedPayeeLabel,
                                  onTap: () async {
                                    final FbPickerOption<
                                            FilterDictionaryOptionDto>? picked =
                                        await FbSearchablePickerSheet.showSingle<
                                            FilterDictionaryOptionDto>(
                                      context: context,
                                      title: '选择往来对象',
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
                                      searchHintText: '搜索对象名称...',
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
                              label: '往来对象',
                              controller: _quickCounterpartyCtrl,
                              hintText: '商户或往来对象名称',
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
                                label: '立即创建并关联',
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

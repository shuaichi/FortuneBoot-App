import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/quick_add/application/quick_add_cubit.dart';
import 'package:fortuneboot/features/quick_add/data/quick_add_models_and_service.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 极速记账台顶部会话横幅（复制同款常驻 `>= 44x44pt`「放弃复制并新建」出口、编辑态 `#billId` 锁定横幅与单据关联提示）。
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
    final AppLocalizations l10n = AppLocalizations.of(context);

    if (state.isCopyMode) {
      return DecoratedBox(
        key: const ValueKey<String>('quick_add_copy_mode_banner'),
        decoration: BoxDecoration(
          color: semantic.pendingAmber.tintSurface,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: semantic.pendingAmber.foreground),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
          child: Wrap(
            spacing: 8.0,
            runSpacing: 6.0,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                '复制自流水 #${state.copySourceBillId ?? "-"} · 旧附件已清空${state.modifiedSinceCopy ? "（已修改）" : ""}',
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: semantic.pendingAmber.foreground,
                ),
              ),
              HigActionChip(
                key: const ValueKey<String>(
                  'quick_add_header_discard_copy_btn',
                ),
                label: l10n.discardCopyAndCreateNew,
                semanticCard: semantic.pendingAmber,
                onTap: () {
                  cubit.discardCopyAndCreateNew();
                  onDiscardCopyFallback?.call();
                },
              ),
            ],
          ),
        ),
      );
    }

    if (state.isEditMode) {
      return DecoratedBox(
        key: const ValueKey<String>('quick_add_edit_mode_banner'),
        decoration: BoxDecoration(
          color: semantic.editingSlate.tintSurface,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: semantic.editingSlate.foreground),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
          child: Wrap(
            spacing: 8.0,
            runSpacing: 6.0,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                '编辑流水 #${state.editingBillId} · ${state.capability.labelZh}',
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: semantic.editingSlate.foreground,
                ),
              ),
              HigActionChip(
                key: const ValueKey<String>('quick_add_cancel_edit_btn'),
                label: '退出编辑',
                semanticCard: semantic.editingSlate,
                onTap: () => cubit.enterCleanCreate(
                  billType: state.capability.allowPublicCreate
                      ? state.billType
                      : 1,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (state.isOrderV2Mode && state.orderContext != null) {
      return DecoratedBox(
        key: const ValueKey<String>('quick_add_order_v2_banner'),
        decoration: BoxDecoration(
          color: semantic.orderIndigo.tintSurface,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: semantic.orderIndigo.foreground),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
          child: Wrap(
            spacing: 8.0,
            runSpacing: 6.0,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                '关联单据 #${state.orderContext!.orderId} · ${state.orderAction?.labelZh ?? state.capability.labelZh}',
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: semantic.orderIndigo.foreground,
                ),
              ),
              if (!state.isEditMode && !state.isCopyMode)
                HigActionChip(
                  key: const ValueKey<String>('quick_add_unbind_order_btn'),
                  label: '解除关联',
                  semanticCard: semantic.orderIndigo,
                  onTap: cubit.clearOrderBindingToOrdinaryExpense,
                ),
            ],
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

/// 四模式实时 `toFixed(2)` 含费完整等式、外币账户双行无截断折算与半折悬停态「主金额 / 改优惠 / 改手续费」焦点切换条。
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

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final QuickAddEquationSummary eq = state.liveEquationSummary;
    final bool supportsExtras = !state.isOrderV2Mode &&
        state.capability.extrasPolicy != ExtrasSupportPolicy.forbidden;
    final bool isHalfFold =
        posture.layoutProfile == LayoutProfile.foldableTabletopHalfOpened;

    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final AmountPrivacyMasker masker = maskState.masker;
        final String equationText = eq.formatEquationLine(
          masker,
          transferTargetCurrency:
              state.transferTargetAccountDiagnostic.currencyCode,
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // 半折悬停态（或已开启优惠/手续费时）显式提供 >= 44x44pt 键盘目标焦点切换器（对齐《卷 A-02 §5.1》）
            if (supportsExtras &&
                (isHalfFold || state.discountEnabled || state.feeEnabled)) ...<
                Widget>[
              Wrap(
                key: const ValueKey<String>('quick_add_keypad_focus_switcher'),
                spacing: 6.0,
                runSpacing: 6.0,
                children: <Widget>[
                  HigActionChip(
                    key: const ValueKey<String>('quick_add_focus_main_amount'),
                    label: '主金额',
                    selected: state.keypadFocusSlot ==
                        QuickAddKeypadFocusSlot.mainAmount,
                    semanticCard: semantic.focusBlue,
                    onTap: () {
                      cubit.setKeypadFocusSlot(
                        QuickAddKeypadFocusSlot.mainAmount,
                      );
                      onTapEquationOrFocusSlot
                          ?.call(QuickAddKeypadFocusSlot.mainAmount);
                    },
                  ),
                  if (state.billType == 1)
                    HigActionChip(
                      key: const ValueKey<String>('quick_add_focus_discount'),
                      label: '改优惠',
                      selected: state.keypadFocusSlot ==
                          QuickAddKeypadFocusSlot.discount,
                      semanticCard: semantic.positiveInflow,
                      onTap: () {
                        if (!state.discountEnabled) {
                          cubit.toggleDiscountChip();
                        } else {
                          cubit.setKeypadFocusSlot(
                            QuickAddKeypadFocusSlot.discount,
                          );
                        }
                        onTapEquationOrFocusSlot
                            ?.call(QuickAddKeypadFocusSlot.discount);
                      },
                    ),
                  HigActionChip(
                    key: const ValueKey<String>('quick_add_focus_fee'),
                    label: '改手续费',
                    selected:
                        state.keypadFocusSlot == QuickAddKeypadFocusSlot.fee,
                    semanticCard: semantic.pendingAmber,
                    onTap: () {
                      if (!state.feeEnabled) {
                        cubit.toggleFeeChip();
                      } else {
                        cubit.setKeypadFocusSlot(QuickAddKeypadFocusSlot.fee);
                      }
                      onTapEquationOrFocusSlot
                          ?.call(QuickAddKeypadFocusSlot.fee);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6.0),
            ],

            // 四模式实时 toFixed(2) 完整等式回显条（点击亦可恢复展开数字键盘）
            Semantics(
              label: masker.formatSemanticsLabel(visibleLabel: equationText),
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTapEquationOrFocusSlot?.call(null),
                child: DecoratedBox(
                  key: const ValueKey<String>('quick_add_live_equation_bar'),
                  decoration: BoxDecoration(
                    color: surfaces.subtleRowSurface,
                    borderRadius: BorderRadius.circular(10.0),
                    border: Border.all(color: surfaces.cardDivider),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10.0,
                      vertical: 7.0,
                    ),
                    child: Text(
                      equationText,
                      softWrap: true,
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color: surfaces.secondaryInk,
                        fontFeatures: HigTextStyles.tabularFigureFeatures,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // 外币账户双行无截断折算与实时参考汇率展示（隐藏态金额与汇率双双遮蔽为 ••••）
            if (eq.isCrossCurrencyAccount) ...<Widget>[
              const SizedBox(height: 6.0),
              Semantics(
                label: masker.formatSemanticsLabel(
                  visibleLabel:
                      '${eq.formatForeignPrimaryLine(masker)}，${eq.formatForeignSecondaryLine(masker)}',
                ),
                excludeSemantics: true,
                child: DecoratedBox(
                  key: const ValueKey<String>('quick_add_fx_dual_line_box'),
                  decoration: BoxDecoration(
                    color: semantic.focusBlue.tintSurface,
                    borderRadius: BorderRadius.circular(10.0),
                    border: Border.all(color: semantic.focusBlue.foreground),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10.0,
                      vertical: 8.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          eq.formatForeignPrimaryLine(masker),
                          key: const ValueKey<String>('quick_add_fx_line_1'),
                          softWrap: true,
                          style: TextStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w700,
                            color: semantic.focusBlue.foreground,
                            fontFeatures: HigTextStyles.tabularFigureFeatures,
                          ),
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          eq.formatForeignSecondaryLine(masker),
                          key: const ValueKey<String>('quick_add_fx_line_2'),
                          softWrap: true,
                          style: TextStyle(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w600,
                            color: surfaces.secondaryInk,
                            fontFeatures: HigTextStyles.tabularFigureFeatures,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ] else if (!state.accountsLoaded &&
                !activeScopeCubitHasSession(context)) ...<Widget>[
              const SizedBox(height: 6.0),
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

/// 极速记账台渐进式披露表单区（`UI-P2` 消灭药丸墙：高频快捷分类 + 三级树分类面板、紧凑可搜索账户面板、转账一键互换、紧凑二级属性胶囊栏）。
class QuickAddStructuredFormSections extends StatelessWidget {
  const QuickAddStructuredFormSections({
    required this.state,
    required this.cubit,
    super.key,
    this.onDiscardCopyFallback,
    this.onNonAmountControlInteract,
    this.onAmountSlotInteract,
  });

  final QuickAddState state;
  final QuickAddCubit cubit;
  final VoidCallback? onDiscardCopyFallback;
  final VoidCallback? onNonAmountControlInteract;
  final VoidCallback? onAmountSlotInteract;

  static const int _maxQuickCategories = 6;

  /// 将扁平/带 `parentId` 的 `FilterDictionaryOptionDto` 列表还原为三级树节点列表供 `FbHierarchicalPickerSheet` 渲染。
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

  List<FilterDictionaryOptionDto> _resolveQuickCategories(
    List<FilterDictionaryOptionDto> eligible,
  ) {
    if (eligible.length <= _maxQuickCategories) {
      return eligible;
    }
    final List<FilterDictionaryOptionDto> quick =
        <FilterDictionaryOptionDto>[];
    final Set<int> pickedIds = <int>{};

    // 1. 始终优先包含当前已选分类
    if (state.selectedPrimaryCategoryId != null) {
      for (final FilterDictionaryOptionDto c in eligible) {
        if (c.id == state.selectedPrimaryCategoryId && pickedIds.add(c.id)) {
          quick.add(c);
          break;
        }
      }
    }

    // 2. 包含同账本粘性记忆最近用过的分类
    final int? stickyCatId =
        state.stickyMemory.categoryIdByBillType[state.billType];
    if (stickyCatId != null && quick.length < _maxQuickCategories) {
      for (final FilterDictionaryOptionDto c in eligible) {
        if (c.id == stickyCatId && pickedIds.add(c.id)) {
          quick.add(c);
          break;
        }
      }
    }

    // 3. 优先挑选一级常用分类或前序高频分类补齐至 6 项
    for (final FilterDictionaryOptionDto c in eligible) {
      if (quick.length >= _maxQuickCategories) {
        break;
      }
      if ((c.depth <= 1 || c.parentId <= 0) && pickedIds.add(c.id)) {
        quick.add(c);
      }
    }
    for (final FilterDictionaryOptionDto c in eligible) {
      if (quick.length >= _maxQuickCategories) {
        break;
      }
      if (pickedIds.add(c.id)) {
        quick.add(c);
      }
    }
    return quick;
  }

  Future<void> _openCategoryTreePicker(BuildContext context) async {
    onNonAmountControlInteract?.call();
    final List<FbTreePickerNode<int>> roots =
        buildDictionaryTreeNodes(state.eligibleCategories);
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
      searchHintText: '搜索分类名称或上级路径...',
      emptyResultText: '未找到匹配的分类',
    );
    if (pickedId != null) {
      cubit.selectPrimaryCategory(pickedId);
    }
  }

  Future<void> _openAccountPickerSheet({
    required BuildContext context,
    required String title,
    required List<EnabledAccountOptionDto> options,
    required int? selectedAccountId,
    required ValueChanged<int> onSelected,
  }) async {
    onNonAmountControlInteract?.call();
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
    onNonAmountControlInteract?.call();
    final List<FbTreePickerNode<int>> roots =
        buildDictionaryTreeNodes(state.eligibleTags);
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
    onNonAmountControlInteract?.call();
    final List<FbPickerOption<int>> options = state.eligiblePayees
        .map(
          (FilterDictionaryOptionDto p) => FbPickerOption<int>(
            value: p.id,
            label: p.name,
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
      clearLabel: '不关联交易对象',
      onCleared: () => cubit.selectPayee(null),
      searchHintText: '搜索商户或往来对象名称...',
      emptyResultText: '未找到匹配的交易对象',
    );
    if (picked != null) {
      cubit.selectPayee(picked.value);
    }
  }

  Future<void> _openMembersMultiPicker(BuildContext context) async {
    onNonAmountControlInteract?.call();
    final List<FbPickerOption<int>> options = state.eligibleMembers
        .map(
          (FilterDictionaryOptionDto m) => FbPickerOption<int>(
            value: m.id,
            label: m.name,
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

  Future<void> _openTradeTimeQuickSheet(BuildContext context) async {
    onNonAmountControlInteract?.call();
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
      ),
      FbPickerOption<String>(
        value: fmt(yesterday),
        label: '昨天同一时刻（${_formatCompactTradeTime(fmt(yesterday))}）',
        groupLabel: '快捷时间',
      ),
      FbPickerOption<String>(
        value: fmt(twoDaysAgo),
        label: '前天同一时刻（${_formatCompactTradeTime(fmt(twoDaysAgo))}）',
        groupLabel: '快捷时间',
      ),
      const FbPickerOption<String>(
        value: '__PICK_CUSTOM_DATE__',
        label: '自定义日期与时间…',
        groupLabel: '精确选择',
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
    if (t.length >= 16) {
      // YYYY-MM-DD HH:mm:ss -> MM-DD HH:mm
      return t.substring(5, 16);
    }
    return t.isEmpty ? '今天' : t;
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
          return '${acc.accountName} · $iso';
        }
      }
      if (diag.boundAccountName.trim().isNotEmpty) {
        final String iso =
            FbCurrencyDisplayHelper.extractCleanIsoCode(diag.currencyCode);
        return iso.isEmpty
            ? diag.boundAccountName
            : '${diag.boundAccountName} · $iso';
      }
    }
    if (options.isEmpty) {
      return emptyHint;
    }
    return '请选择账户';
  }

  String _formatTagsTriggerLabel() {
    if (state.selectedTagIds.isEmpty) {
      return '# 标签';
    }
    String firstName = '';
    for (final FilterDictionaryOptionDto t in state.dictionaries.tags) {
      if (t.id == state.selectedTagIds.first) {
        firstName = t.name;
        break;
      }
    }
    if (state.selectedTagIds.length == 1) {
      return firstName.isEmpty ? '# 已选 1 项' : '#$firstName';
    }
    return firstName.isEmpty
        ? '# 已选 ${state.selectedTagIds.length} 项'
        : '#$firstName +${state.selectedTagIds.length - 1}';
  }

  String _formatPayeeTriggerLabel() {
    if (state.selectedPayeeId == null) {
      return '交易对象';
    }
    for (final FilterDictionaryOptionDto p in state.dictionaries.payees) {
      if (p.id == state.selectedPayeeId) {
        return p.name;
      }
    }
    return '已选对象';
  }

  String _formatMembersTriggerLabel() {
    if (state.selectedMemberIds.isEmpty) {
      return '成员';
    }
    if (state.selectedMemberIds.length == 1) {
      for (final FilterDictionaryOptionDto m in state.dictionaries.members) {
        if (m.id == state.selectedMemberIds.first) {
          return m.name;
        }
      }
    }
    return '成员 (${state.selectedMemberIds.length})';
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final AppLocalizations l10n = AppLocalizations.of(context);

    final AccountSlotDiagnostic primaryDiag = state.primaryAccountDiagnostic;
    final AccountSlotDiagnostic toDiag = state.transferTargetAccountDiagnostic;
    final bool supportsExtras = !state.isOrderV2Mode &&
        state.capability.extrasPolicy != ExtrasSupportPolicy.forbidden;

    final List<FilterDictionaryOptionDto> quickCategories =
        _resolveQuickCategories(state.eligibleCategories);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // ── 1. 收支分类：高频快捷胶囊（上限 6 枚）+「全部分类 ▾」可搜索三级树面板 ──
        if (!state.capability.requiresEmptyCategoryPair &&
            (state.eligibleCategories.isNotEmpty ||
                state.homingPrecheckFailures.any(
                  (HomingPrecheckFailureItem f) =>
                      f.dimension == HomingPrecheckDimension.categoryValidity,
                ))) ...<Widget>[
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
            const SizedBox(height: 6.0),
          ],
          if (!state.isMultiSplitMode)
            Wrap(
              key: const ValueKey<String>('quick_add_category_chips_wrap'),
              spacing: 6.0,
              runSpacing: 6.0,
              children: <Widget>[
                for (final FilterDictionaryOptionDto cat in quickCategories)
                  HigActionChip(
                    key: ValueKey<String>('quick_add_category_${cat.id}'),
                    label: cat.name,
                    selected: state.selectedPrimaryCategoryId == cat.id,
                    semanticCard: semantic.focusBlue,
                    onTap: () {
                      onNonAmountControlInteract?.call();
                      cubit.selectPrimaryCategory(
                        cat.id,
                        categoryName: cat.name,
                      );
                    },
                  ),
                FbQuickTriggerChip(
                  key: const ValueKey<String>(
                    'quick_add_open_category_picker_btn',
                  ),
                  label: '全部分类',
                  leadingIcon: Icons.grid_view_rounded,
                  active: state.selectedPrimaryCategoryId != null &&
                      !quickCategories.any(
                        (FilterDictionaryOptionDto c) =>
                            c.id == state.selectedPrimaryCategoryId,
                      ),
                  onTap: () => _openCategoryTreePicker(context),
                ),
              ],
            )
          else
            _buildMultiSplitEditor(
              context: context,
              semantic: semantic,
              surfaces: surfaces,
            ),
          const SizedBox(height: 8.0),
        ],

        // ── 2. 资金账户（常规单行可搜索面板 vs 转账紧凑双账户 + 一键互换卡，严格保留撤权绯红锁） ──
        if (state.isWriteOffAction) ...<Widget>[
          DecoratedBox(
            key: const ValueKey<String>('quick_add_write_off_no_account_hint'),
            decoration: BoxDecoration(
              color: semantic.orderIndigo.tintSurface,
              borderRadius: BorderRadius.circular(10.0),
              border: Border.all(color: semantic.orderIndigo.foreground),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10.0),
              child: Text(
                '差额核销与债务豁免不产生实际收付款：无需选择资金账户，请在下方备注填写原因。',
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: semantic.orderIndigo.foreground,
                ),
              ),
            ),
          ),
        ] else if (state.billType == 3) ...<Widget>[
          if (primaryDiag.isRevokedOrInvalidLocked) ...<Widget>[
            _buildRevokedCrimsonLockCard(
              key: const ValueKey<String>(
                'quick_add_revoked_primary_account_card',
              ),
              semantic: semantic,
              accountName: primaryDiag.boundAccountName,
              warningMessage: primaryDiag.crimsonWarningMessage ??
                  '! 原选账户权限已变更，请重新选择转出账户',
            ),
            const SizedBox(height: 6.0),
          ],
          if (toDiag.isRevokedOrInvalidLocked) ...<Widget>[
            _buildRevokedCrimsonLockCard(
              key: const ValueKey<String>('quick_add_revoked_to_account_card'),
              semantic: semantic,
              accountName: toDiag.boundAccountName,
              warningMessage: toDiag.crimsonWarningMessage ??
                  '! 原选转入账户权限已变更，请重新选择转入账户',
            ),
            const SizedBox(height: 6.0),
          ],
          DecoratedBox(
            key: const ValueKey<String>('quick_add_transfer_dual_account_card'),
            decoration: BoxDecoration(
              color: surfaces.cardPrimary,
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(color: surfaces.cardDivider),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  FbPickerSummaryRow(
                    key: const ValueKey<String>(
                      'quick_add_primary_account_picker_row',
                    ),
                    label: '转出账户',
                    leadingIcon: Icons.call_made_rounded,
                    placeholder: state.selectedAccountId == null,
                    summaryText: _formatAccountSummary(
                      options: state.eligiblePrimaryAccounts,
                      selectedId: state.selectedAccountId,
                      diag: primaryDiag,
                      emptyHint: '暂无可用转出账户',
                    ),
                    onTap: state.eligiblePrimaryAccounts.isEmpty
                        ? () => onNonAmountControlInteract?.call()
                        : () => _openAccountPickerSheet(
                              context: context,
                              title: '选择转出账户',
                              options: state.eligiblePrimaryAccounts,
                              selectedAccountId: state.selectedAccountId,
                              onSelected: (int id) =>
                                  cubit.selectPrimaryAccount(id),
                            ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        HigIconButton(
                          key: const ValueKey<String>(
                            'quick_add_swap_transfer_accounts_btn',
                          ),
                          icon: Icons.swap_vert,
                          semanticsLabel: '互换转出与转入账户',
                          onPressed: () {
                            onNonAmountControlInteract?.call();
                            cubit.swapTransferAccounts();
                          },
                        ),
                      ],
                    ),
                  ),
                  FbPickerSummaryRow(
                    key: const ValueKey<String>(
                      'quick_add_target_account_picker_row',
                    ),
                    label: '转入账户',
                    leadingIcon: Icons.call_received_rounded,
                    placeholder: state.selectedToAccountId == null,
                    summaryText: _formatAccountSummary(
                      options: state.eligibleTransferTargetAccounts,
                      selectedId: state.selectedToAccountId,
                      diag: toDiag,
                      emptyHint: '暂无可用转入账户',
                    ),
                    onTap: state.eligibleTransferTargetAccounts.isEmpty
                        ? () => onNonAmountControlInteract?.call()
                        : () => _openAccountPickerSheet(
                              context: context,
                              title: '选择转入账户',
                              options: state.eligibleTransferTargetAccounts,
                              selectedAccountId: state.selectedToAccountId,
                              onSelected: cubit.selectTransferTargetAccount,
                            ),
                  ),
                  if (state.liveEquationSummary.isCrossCurrencyTransfer) ...<
                      Widget>[
                    const SizedBox(height: 8.0),
                    _buildKeypadBoundSlotTile(
                      context: context,
                      key: const ValueKey<String>(
                        'quick_add_transfer_converted_slot',
                      ),
                      label:
                          '跨币种转入到账额 (${FbCurrencyDisplayHelper.extractCleanIsoCode(toDiag.currencyCode.isEmpty ? state.bookBaseCurrency : toDiag.currencyCode)})',
                      rawExpression: state.transferConvertedAmountExpression,
                      isFocused: state.keypadFocusSlot ==
                          QuickAddKeypadFocusSlot.transferConvertedAmount,
                      semantic: semantic,
                      surfaces: surfaces,
                      onTap: () {
                        cubit.setKeypadFocusSlot(
                          QuickAddKeypadFocusSlot.transferConvertedAmount,
                        );
                        onAmountSlotInteract?.call();
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ] else ...<Widget>[
          if (primaryDiag.isRevokedOrInvalidLocked) ...<Widget>[
            _buildRevokedCrimsonLockCard(
              key: const ValueKey<String>(
                'quick_add_revoked_primary_account_card',
              ),
              semantic: semantic,
              accountName: primaryDiag.boundAccountName,
              warningMessage: primaryDiag.crimsonWarningMessage ??
                  '! 原选账户权限已撤销，请手动改选其他账户',
            ),
            const SizedBox(height: 6.0),
          ],
          FbPickerSummaryRow(
            key: const ValueKey<String>(
              'quick_add_primary_account_picker_row',
            ),
            label: '资金账户',
            leadingIcon: Icons.account_balance_wallet_outlined,
            placeholder: state.selectedAccountId == null,
            summaryText: _formatAccountSummary(
              options: state.eligiblePrimaryAccounts,
              selectedId: state.selectedAccountId,
              diag: primaryDiag,
              emptyHint: primaryDiag.isRevokedOrInvalidLocked
                  ? '暂无符合权限的可选替代账户'
                  : '暂无可用资金账户',
            ),
            onTap: state.eligiblePrimaryAccounts.isEmpty
                ? () => onNonAmountControlInteract?.call()
                : () => _openAccountPickerSheet(
                      context: context,
                      title: '选择资金账户',
                      options: state.eligiblePrimaryAccounts,
                      selectedAccountId: state.selectedAccountId,
                      onSelected: (int id) => cubit.selectPrimaryAccount(id),
                    ),
          ),
        ],

        // ── 3. 二级属性紧凑快捷触发栏（日期时间 | # 标签 | 交易对象 | 成员，零平铺标签墙） ──
        const SizedBox(height: 8.0),
        Wrap(
          key: const ValueKey<String>('quick_add_secondary_triggers_wrap'),
          spacing: 6.0,
          runSpacing: 6.0,
          children: <Widget>[
            FbQuickTriggerChip(
              key: const ValueKey<String>('quick_add_date_time_chip'),
              label: _formatCompactTradeTime(state.tradeTime),
              leadingIcon: Icons.schedule_rounded,
              onTap: () => _openTradeTimeQuickSheet(context),
            ),
            if (state.eligibleTags.isNotEmpty || state.selectedTagIds.isNotEmpty)
              FbQuickTriggerChip(
                key: const ValueKey<String>('quick_add_tags_picker_chip'),
                label: _formatTagsTriggerLabel(),
                active: state.selectedTagIds.isNotEmpty,
                semanticCard: semantic.focusBlue,
                onTap: () => _openTagsMultiPicker(context),
              ),
            if (state.billType != 3 &&
                (state.eligiblePayees.isNotEmpty ||
                    state.selectedPayeeId != null))
              FbQuickTriggerChip(
                key: const ValueKey<String>('quick_add_payee_picker_chip'),
                label: _formatPayeeTriggerLabel(),
                leadingIcon: Icons.storefront_outlined,
                active: state.selectedPayeeId != null,
                semanticCard: semantic.neutralGraphite,
                onTap: () => _openPayeeSinglePicker(context),
              ),
            if (state.eligibleMembers.isNotEmpty ||
                state.selectedMemberIds.isNotEmpty)
              FbQuickTriggerChip(
                key: const ValueKey<String>('quick_add_members_picker_chip'),
                label: _formatMembersTriggerLabel(),
                leadingIcon: Icons.people_outline,
                active: state.selectedMemberIds.isNotEmpty,
                semanticCard: semantic.orderIndigo,
                onTap: () => _openMembersMultiPicker(context),
              ),
          ],
        ),

        // ── 4. 附加费（优惠 / 手续费）算式槽与转账双侧切换开关 ──
        if (supportsExtras &&
            (state.discountEnabled || state.feeEnabled)) ...<Widget>[
          const SizedBox(height: 8.0),
          if (state.billType == 3) ...<Widget>[
            Wrap(
              key: const ValueKey<String>('quick_add_transfer_side_toggle'),
              spacing: 8.0,
              runSpacing: 6.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('quick_add_transfer_side_1'),
                  label: '转出方多扣',
                  selected: state.transferExtraAccountSide == 1 ||
                      state.isCrossCurrencyTransferSideLocked,
                  semanticCard: semantic.transferPurple,
                  onTap: () {
                    onNonAmountControlInteract?.call();
                    cubit.setTransferExtraAccountSide(1);
                  },
                ),
                if (!state.isCrossCurrencyTransferSideLocked)
                  HigActionChip(
                    key: const ValueKey<String>('quick_add_transfer_side_2'),
                    label: '转入方少收',
                    selected: state.transferExtraAccountSide == 2,
                    semanticCard: semantic.transferPurple,
                    onTap: () {
                      onNonAmountControlInteract?.call();
                      cubit.setTransferExtraAccountSide(2);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 6.0),
          ],
          if (state.discountEnabled && state.billType == 1) ...<Widget>[
            _buildKeypadBoundSlotTile(
              context: context,
              key: const ValueKey<String>('quick_add_discount_slot_tile'),
              label: '优惠减免金额（点击输入）',
              rawExpression: state.discountExpression,
              isFocused:
                  state.keypadFocusSlot == QuickAddKeypadFocusSlot.discount,
              semantic: semantic,
              surfaces: surfaces,
              onTap: () {
                cubit.setKeypadFocusSlot(QuickAddKeypadFocusSlot.discount);
                onAmountSlotInteract?.call();
              },
            ),
            const SizedBox(height: 6.0),
          ],
          if (state.feeEnabled) ...<Widget>[
            _buildKeypadBoundSlotTile(
              context: context,
              key: const ValueKey<String>('quick_add_fee_slot_tile'),
              label: '附加手续费金额（点击输入）',
              rawExpression: state.feeExpression,
              isFocused: state.keypadFocusSlot == QuickAddKeypadFocusSlot.fee,
              semantic: semantic,
              surfaces: surfaces,
              onTap: () {
                cubit.setKeypadFocusSlot(QuickAddKeypadFocusSlot.fee);
                onAmountSlotInteract?.call();
              },
            ),
          ],
        ],

        // ── 5. 高频功能操作开关与附件入口（保留 G-M1-02 / G-M1-05 既有键名契约，上限 <= 8 枚） ──
        const SizedBox(height: 8.0),
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          children: <Widget>[
            if (!state.capability.requiresEmptyCategoryPair)
              HigActionChip(
                key: const ValueKey<String>('editor_chip_split'),
                label: '多分类拆分',
                selected: state.isMultiSplitMode,
                onTap: () {
                  onNonAmountControlInteract?.call();
                  cubit.toggleMultiSplitMode();
                },
              ),
            if (supportsExtras && state.billType == 1)
              HigActionChip(
                key: const ValueKey<String>('editor_chip_discount'),
                label: '优惠',
                selected: state.discountEnabled,
                onTap: () {
                  onNonAmountControlInteract?.call();
                  cubit.toggleDiscountChip();
                },
              ),
            if (supportsExtras)
              HigActionChip(
                key: const ValueKey<String>('editor_chip_fee'),
                label: '手续费',
                selected: state.feeEnabled,
                onTap: () {
                  onNonAmountControlInteract?.call();
                  cubit.toggleFeeChip();
                },
              ),
            HigActionChip(
              key: const ValueKey<String>('quick_add_chip_confirm'),
              label: state.confirm ? '已确认' : '待确认',
              selected: state.confirm,
              semanticCard: state.confirm
                  ? semantic.systemSuccessTeal
                  : semantic.pendingAmber,
              onTap: () {
                onNonAmountControlInteract?.call();
                cubit.toggleConfirm();
              },
            ),
            HigActionChip(
              key: const ValueKey<String>('quick_add_chip_include'),
              label: state.include ? '计入统计' : '不计统计',
              selected: state.include,
              semanticCard: semantic.focusBlue,
              onTap: () {
                onNonAmountControlInteract?.call();
                cubit.toggleInclude();
              },
            ),
            HigActionChip(
              key: const ValueKey<String>('quick_add_pick_attachment_btn'),
              label: state.activeAttachmentCount > 0
                  ? '票据 (${state.activeAttachmentCount})'
                  : '上传票据',
              leadingIcon: Icons.attach_file,
              selected: state.activeAttachmentCount > 0,
              semanticCard: semantic.focusBlue,
              onTap: () {
                onNonAmountControlInteract?.call();
                cubit.pickAndAddAttachments();
              },
            ),
            if (!state.isEditMode &&
                !state.isCopyMode &&
                state.orderContext == null &&
                cubit.canBindOrderInWorkbench)
              HigActionChip(
                key: const ValueKey<String>('quick_add_bind_order_chip'),
                label: '关联单据',
                selected: state.isOrderPickerExpanded,
                semanticCard: semantic.orderIndigo,
                onTap: () {
                  onNonAmountControlInteract?.call();
                  cubit.toggleUnboundOrderPicker();
                },
              ),
            if (state.isCopyMode)
              HigActionChip(
                key: const ValueKey<String>('editor_chip_discard_copy'),
                label: l10n.discardCopyAndCreateNew,
                semanticCard: semantic.pendingAmber,
                onTap: () {
                  onNonAmountControlInteract?.call();
                  cubit.discardCopyAndCreateNew();
                  onDiscardCopyFallback?.call();
                },
              ),
          ],
        ),

        // ── 5B. 未预绑单据选择器（GET /{bookId}/options?billType=...&pageSize=50） ──
        if (state.isOrderPickerExpanded && state.orderContext == null) ...<
            Widget>[
          const SizedBox(height: 8.0),
          _QuickAddInlineOrderPickerCard(
            state: state,
            cubit: cubit,
            onNonAmountInteract: onNonAmountControlInteract,
          ),
        ],

        // ── 6. 存量票据附件（移除 / 撤销移除）与新选本地附件清单 ──
        if (state.existingAttachments.isNotEmpty ||
            state.newAttachments.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8.0),
          _buildAttachmentsList(semantic: semantic, surfaces: surfaces),
        ],

        // ── 7. 前置校验内联提示条（全量经 AmountPrivacyMasker 脱敏防泄露） ──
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
                decoration: BoxDecoration(
                  color: semantic.dangerCrimson.tintSurface,
                  borderRadius: BorderRadius.circular(10.0),
                  border: Border.all(color: semantic.dangerCrimson.foreground),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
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

  Widget _buildRevokedCrimsonLockCard({
    required Key key,
    required FortuneSemanticTheme semantic,
    required String accountName,
    required String warningMessage,
  }) {
    return DecoratedBox(
      key: key,
      decoration: BoxDecoration(
        color: semantic.dangerCrimson.tintSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(
          color: semantic.dangerCrimson.foreground,
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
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

  Widget _buildMultiSplitEditor({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final List<FbTreePickerNode<int>> treeRoots =
        buildDictionaryTreeNodes(state.eligibleCategories);

    return Column(
      key: const ValueKey<String>('quick_add_multi_split_editor'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < state.splitRows.length; i++) ...<Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              color: surfaces.insetSurface,
              borderRadius: BorderRadius.circular(10.0),
              border: Border.all(
                color: (state.keypadFocusSlot ==
                            QuickAddKeypadFocusSlot.splitRow &&
                        state.focusedSplitRowIndex == i)
                    ? semantic.focusBlue.foreground
                    : surfaces.cardDivider,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Wrap(
                    spacing: 6.0,
                    runSpacing: 6.0,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        '拆分项 ${i + 1}',
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w700,
                          color: surfaces.primaryInk,
                        ),
                      ),
                      if (state.splitRows.length > 1)
                        HigActionChip(
                          key: ValueKey<String>('quick_add_split_remove_$i'),
                          label: '移除',
                          semanticCard: semantic.dangerCrimson,
                          onTap: () {
                            onNonAmountControlInteract?.call();
                            cubit.removeSplitRow(i);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 6.0),
                  FbPickerSummaryRow(
                    key: ValueKey<String>('quick_add_split_${i}_cat_picker'),
                    label: '分类',
                    placeholder: state.splitRows[i].categoryName.isEmpty,
                    summaryText: state.splitRows[i].categoryName.isEmpty
                        ? '请选择分类'
                        : state.splitRows[i].categoryName,
                    onTap: () async {
                      onNonAmountControlInteract?.call();
                      final int? picked =
                          await FbHierarchicalPickerSheet.showSingle<int>(
                        context: context,
                        title: '选择第 ${i + 1} 项拆分分类',
                        roots: treeRoots,
                        useSplitRootRail: true,
                        initialSelectedValue: state.splitRows[i].categoryId,
                      );
                      if (picked != null) {
                        cubit.updateSplitRowCategory(i, picked);
                      }
                    },
                  ),
                  const SizedBox(height: 6.0),
                  _buildKeypadBoundSlotTile(
                    context: context,
                    key: ValueKey<String>('quick_add_split_amount_slot_$i'),
                    label: '第 ${i + 1} 项金额',
                    rawExpression: state.splitRows[i].rawExpression,
                    isFocused: state.keypadFocusSlot ==
                            QuickAddKeypadFocusSlot.splitRow &&
                        state.focusedSplitRowIndex == i,
                    semantic: semantic,
                    surfaces: surfaces,
                    onTap: () {
                      cubit.setKeypadFocusSlot(
                        QuickAddKeypadFocusSlot.splitRow,
                        splitRowIndex: i,
                      );
                      onAmountSlotInteract?.call();
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6.0),
        ],
        HigActionChip(
          key: const ValueKey<String>('quick_add_add_split_row_btn'),
          label: '新增拆分项',
          leadingIcon: Icons.add,
          semanticCard: semantic.focusBlue,
          onTap: cubit.addSplitRow,
        ),
      ],
    );
  }

  Widget _buildKeypadBoundSlotTile({
    required BuildContext context,
    required Key key,
    required String label,
    required String rawExpression,
    required bool isFocused,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required VoidCallback onTap,
  }) {
    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final String shownValue = rawExpression.trim().isEmpty
            ? '0.00'
            : (maskState.hideAmounts
                ? AmountPrivacyMasker.maskedToken
                : rawExpression);

        return HigTouchTarget(
          key: key,
          semanticsLabel: maskState.masker.formatSemanticsLabel(
            visibleLabel: '$label $shownValue',
          ),
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isFocused
                  ? semantic.focusBlue.tintSurface
                  : surfaces.cardPrimary,
              borderRadius: BorderRadius.circular(10.0),
              border: Border.all(
                color: isFocused
                    ? semantic.focusBlue.foreground
                    : surfaces.inputBorder,
                width: isFocused ? 1.5 : 1.0,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 10.0,
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8.0,
                runSpacing: 4.0,
                children: <Widget>[
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: isFocused
                          ? semantic.focusBlue.foreground
                          : surfaces.secondaryInk,
                    ),
                  ),
                  Text(
                    shownValue,
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                      color: surfaces.primaryInk,
                      fontFeatures: HigTextStyles.tabularFigureFeatures,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAttachmentsList({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('quick_add_attachments_list_card'),
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final RetainedExistingAttachment existing
                in state.existingAttachments)
              Padding(
                padding: const EdgeInsets.only(bottom: 6.0),
                child: Wrap(
                  spacing: 8.0,
                  runSpacing: 4.0,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      existing.markedForRemoval
                          ? '待移除旧附件：${existing.vo.originalName}'
                          : '保留旧附件：${existing.vo.originalName} (${existing.vo.formattedSizeText})',
                      style: TextStyle(
                        fontSize: 12.0,
                        color: existing.markedForRemoval
                            ? semantic.dangerCrimson.foreground
                            : surfaces.primaryInk,
                      ),
                    ),
                    if (!existing.markedForRemoval)
                      HigActionChip(
                        key: ValueKey<String>(
                          'quick_add_remove_existing_file_${existing.vo.fileId}',
                        ),
                        label: '移除附件',
                        semanticCard: semantic.dangerCrimson,
                        onTap: () => cubit.markExistingAttachmentRemoved(
                          existing.vo.fileId,
                        ),
                      )
                    else
                      HigActionChip(
                        key: ValueKey<String>(
                          'quick_add_undo_existing_file_${existing.vo.fileId}',
                        ),
                        label: '撤销移除',
                        semanticCard: semantic.focusBlue,
                        onTap: () => cubit.undoExistingAttachmentRemoval(
                          existing.vo.fileId,
                        ),
                      ),
                  ],
                ),
              ),
            for (int i = 0; i < state.newAttachments.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6.0),
                child: Wrap(
                  spacing: 8.0,
                  runSpacing: 4.0,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      '新增附件：${state.newAttachments[i].fileName} (${state.newAttachments[i].sizeBytes} B)',
                      style: TextStyle(
                        fontSize: 12.0,
                        color: surfaces.primaryInk,
                      ),
                    ),
                    HigActionChip(
                      key: ValueKey<String>('quick_add_remove_new_file_$i'),
                      label: '移除新增',
                      semanticCard: semantic.dangerCrimson,
                      onTap: () => cubit.removeNewlyPickedAttachmentAt(i),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuickAddInlineOrderPickerCard extends StatefulWidget {
  const _QuickAddInlineOrderPickerCard({
    required this.state,
    required this.cubit,
    this.onNonAmountInteract,
  });

  final QuickAddState state;
  final QuickAddCubit cubit;
  final VoidCallback? onNonAmountInteract;

  @override
  State<_QuickAddInlineOrderPickerCard> createState() =>
      _QuickAddInlineOrderPickerCardState();
}

class _QuickAddInlineOrderPickerCardState
    extends State<_QuickAddInlineOrderPickerCard> {
  final TextEditingController _quickTitleCtrl = TextEditingController();
  final TextEditingController _quickCounterpartyCtrl = TextEditingController();
  int _selectedOrderType = 1;
  int? _selectedPayeeId;
  bool _showQuickCreate = false;

  @override
  void dispose() {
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
    final List<FilterDictionaryOptionDto> enabledPayees = widget
        .state.dictionaries.payees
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

    return DecoratedBox(
      key: const ValueKey<String>('quick_add_inline_order_picker_card'),
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: semantic.orderIndigo.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 6.0,
              runSpacing: 6.0,
              children: <Widget>[
                for (final FinanceOrderType t in FinanceOrderType.values)
                  HigActionChip(
                    key: ValueKey<String>('quick_add_order_opt_type_${t.code}'),
                    label: t.labelZh,
                    selected: _selectedOrderType == t.code,
                    semanticCard: semantic.orderIndigo,
                    onTap: () {
                      widget.onNonAmountInteract?.call();
                      setState(() => _selectedOrderType = t.code);
                      widget.cubit.loadSelectableOrderOptions(
                        forBillType: _defaultBillTypeForOrderType(t.code),
                      );
                    },
                  ),
                HigActionChip(
                  key: const ValueKey<String>(
                    'quick_add_toggle_quick_create_order_btn',
                  ),
                  label: _showQuickCreate ? '选择已有单据' : '+ 新建单据',
                  selected: _showQuickCreate,
                  semanticCard: semantic.focusBlue,
                  onTap: () {
                    widget.onNonAmountInteract?.call();
                    setState(() => _showQuickCreate = !_showQuickCreate);
                  },
                ),
              ],
            ),
            const SizedBox(height: 8.0),
            if (!_showQuickCreate) ...<Widget>[
              if (widget.state.isLoadingOrderOptions)
                Text(
                  '正在加载进行中单据…',
                  style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                )
              else if (widget.state.availableOrderOptions.isEmpty)
                Text(
                  '当前类型暂无可关联单据，可点击上方「+ 新建单据」。',
                  style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                )
              else if (widget.state.availableOrderOptions.length <= 6)
                Wrap(
                  spacing: 6.0,
                  runSpacing: 6.0,
                  children: <Widget>[
                    for (final FinanceOrderQuickAddContextDto opt
                        in widget.state.availableOrderOptions)
                      HigActionChip(
                        key: ValueKey<String>(
                          'quick_add_select_order_opt_${opt.orderId}',
                        ),
                        label:
                            '${opt.title.isEmpty ? "单据" : opt.title} (#${opt.orderId})',
                        semanticCard: semantic.orderIndigo,
                        onTap: () {
                          widget.onNonAmountInteract?.call();
                          widget.cubit.bindSelectedOrderOption(opt);
                        },
                      ),
                  ],
                )
              else
                FbPickerSummaryRow(
                  key: const ValueKey<String>('quick_add_order_picker_row'),
                  label: '选择单据',
                  placeholder: true,
                  summaryText:
                      '共 ${widget.state.availableOrderOptions.length} 份可关联单据',
                  onTap: () async {
                    widget.onNonAmountInteract?.call();
                    final FbPickerOption<FinanceOrderQuickAddContextDto>?
                        picked = await FbSearchablePickerSheet.showSingle<
                            FinanceOrderQuickAddContextDto>(
                      context: context,
                      title: '选择要关联的单据',
                      options: widget.state.availableOrderOptions
                          .map(
                            (FinanceOrderQuickAddContextDto opt) =>
                                FbPickerOption<FinanceOrderQuickAddContextDto>(
                              value: opt,
                              label: opt.title.isEmpty
                                  ? '单据 #${opt.orderId}'
                                  : opt.title,
                              trailingBadgeText: '#${opt.orderId}',
                            ),
                          )
                          .toList(growable: false),
                      searchHintText: '搜索单据标题或编号...',
                    );
                    if (picked != null) {
                      await widget.cubit.bindSelectedOrderOption(picked.value);
                    }
                  },
                ),
            ] else ...<Widget>[
              TextField(
                key: const ValueKey<String>('quick_add_order_create_title'),
                controller: _quickTitleCtrl,
                onTap: () => widget.onNonAmountInteract?.call(),
                style: TextStyle(fontSize: 13.0, color: surfaces.primaryInk),
                decoration: InputDecoration(
                  hintText: '请输入单据标题（例如：杭州出差报销）',
                  hintMaxLines: 2,
                  hintStyle: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.placeholderInk,
                  ),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8.0),
              if (enabledPayees.isNotEmpty) ...<Widget>[
                FbPickerSummaryRow(
                  key: const ValueKey<String>(
                    'quick_add_order_create_payee_picker',
                  ),
                  label: '已有对象',
                  placeholder: _selectedPayeeId == null,
                  summaryText: selectedPayeeLabel,
                  onTap: () async {
                    widget.onNonAmountInteract?.call();
                    final FbPickerOption<FilterDictionaryOptionDto>? picked =
                        await FbSearchablePickerSheet.showSingle<
                            FilterDictionaryOptionDto>(
                      context: context,
                      title: '选择往来对象',
                      options: enabledPayees
                          .map(
                            (FilterDictionaryOptionDto p) =>
                                FbPickerOption<FilterDictionaryOptionDto>(
                              value: p,
                              label: p.name,
                            ),
                          )
                          .toList(growable: false),
                      searchHintText: '搜索对象名称...',
                    );
                    if (picked != null) {
                      setState(() {
                        _selectedPayeeId = picked.value.id;
                        _quickCounterpartyCtrl.text = picked.value.name;
                      });
                    }
                  },
                ),
                const SizedBox(height: 6.0),
              ],
              TextField(
                key: const ValueKey<String>(
                  'quick_add_order_create_counterparty',
                ),
                controller: _quickCounterpartyCtrl,
                onTap: () => widget.onNonAmountInteract?.call(),
                onChanged: (_) {
                  if (_selectedPayeeId != null) {
                    setState(() => _selectedPayeeId = null);
                  }
                },
                style: TextStyle(fontSize: 13.0, color: surfaces.primaryInk),
                decoration: InputDecoration(
                  hintText: '请输入商户或往来对象名称',
                  hintMaxLines: 2,
                  hintStyle: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.placeholderInk,
                  ),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8.0),
              HigButton(
                key: const ValueKey<String>(
                  'quick_add_order_create_submit_btn',
                ),
                label: '立即创建并关联',
                onPressed: () => widget.cubit.quickCreateAndBindOrder(
                  title: _quickTitleCtrl.text,
                  orderType: _selectedOrderType,
                  counterpartyId: _selectedPayeeId,
                  counterpartyName: _quickCounterpartyCtrl.text,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

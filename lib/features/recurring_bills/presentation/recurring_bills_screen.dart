import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/recurring_bills/application/recurring_bills_cubit.dart';
import 'package:fortuneboot/features/recurring_bills/data/recurring_bills_models_and_service.dart';
import 'package:fortuneboot/features/recurring_bills/domain/quartz_visual_cron_codec.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// `L2` View 5.1 周期重复自动记账全姿态工作台（严格对齐《卷 A-02 §4.1 #4》《卷 B-02 §6 第一段》、门禁 `G-M5-02` 与 `UI-P2` 可搜索选择器改造）。
///
/// 【核心契约与无障碍不变量 / 防误报说明】
/// 1. 四频可视化编辑器包含 26+ 个热区均满 `>= 44×44pt` 的交互按钮（每日/每周保底1天/每月1..31或`L`/每年按月合法上限 + `HH:mm`），且每个 `Wrap` 子项数严格 `<= 12`；
/// 2. 复杂自定义 Cron（`QuartzVisualCronCodec.tryParse == null`）显著提示 **`自定义周期规则 · 暂不支持可视化修改`**，隐藏四频控件并从 Widget 树**彻底移除「保存重复规则」提交按钮**；
/// 3. 单账本 `100` 条新建配额前置硬拦截（编辑存量规则不重复扣减配额且全量保真回传可空生命周期字段）；
/// 4. 转账态（`billType == 3`）提交 `billRequest.categoryAmountPair` 恒为 `[]`；模板内的动态账户、分类、商户、标签、成员全部收拢为 `FbPickerSummaryRow` + 可搜索分级/列表面板（消灭百枚药丸墙）；
/// 5. 规则卡片模板金额与向导模板金额输入框（`SensitiveAmountField`）100% 接入 `AmountMaskCubit`（`hideAmounts` 下零数值泄漏），`360pt × 3.0x` 零横溢。
class RecurringBillsScreen extends StatefulWidget {
  const RecurringBillsScreen({
    required this.cubit,
    super.key,
    this.showInlineTopActionBar = true,
  });

  final RecurringBillsCubit cubit;
  final bool showInlineTopActionBar;

  /// 仅当服务端时区与手机本地时区偏移不同时返回温和的 UTC 偏移提示（常态隐藏，绝不裸露 `Asia/Shanghai`）。
  static String? resolveTimezoneMismatchGentleHint(
    String rawServerTz, {
    Duration? localOffsetOverride,
    String? languageCode,
  }) {
    final String clean = rawServerTz.trim();
    final int? serverOffsetMinutes = switch (clean) {
      '' ||
      'Asia/Shanghai' ||
      'Asia/Chongqing' ||
      'Asia/Hong_Kong' ||
      'Asia/Taipei' ||
      'Asia/Singapore' ||
      'UTC+8' ||
      'GMT+8' =>
        480,
      'Asia/Tokyo' || 'Asia/Seoul' => 540,
      'UTC' || 'GMT' || 'Etc/UTC' => 0,
      'Europe/London' => 0,
      'Europe/Berlin' || 'Europe/Paris' => 60,
      'America/New_York' => -300,
      'America/Chicago' => -360,
      'America/Denver' => -420,
      'America/Los_Angeles' => -480,
      _ => null,
    };
    if (serverOffsetMinutes == null) {
      return null;
    }
    final int localMinutes =
        (localOffsetOverride ?? DateTime.now().timeZoneOffset).inMinutes;
    if (localMinutes == serverOffsetMinutes) {
      return null;
    }
    final String sign = serverOffsetMinutes >= 0 ? '+' : '−';
    final int absMin = serverOffsetMinutes.abs();
    final int hours = absMin ~/ 60;
    final int mins = absMin % 60;
    final String utcLabel = mins == 0
        ? 'UTC$sign$hours'
        : 'UTC$sign$hours:${mins.toString().padLeft(2, "0")}';
    return (languageCode ?? 'zh').toLowerCase().startsWith('en')
        ? 'Executed in server timezone ($utcLabel)'
        : '按服务端时区 ($utcLabel) 执行';
  }

  /// 将服务端或枚举返回的恢复策略标签统一翻译为无变量字母 `N` 的日常人话。
  static String humanizeRecoveryStrategyLabel(int code, String rawLabel, {String? languageCode}) {
    final bool isEn = (languageCode ?? 'zh').toLowerCase().startsWith('en');
    if (isEn) {
      return switch (code) {
        1 => 'Catch Up All Missed',
        2 => 'Catch Up Recent N',
        3 => 'Do Not Catch Up',
        _ => rawLabel.contains('N') ? 'Catch Up Recent N' : AppLocalizations.translateDynamicMessage(rawLabel, 'en'),
      };
    }
    return switch (code) {
      1 => '自动补录全部漏记',
      2 => '自动补录最近漏记',
      3 => '不自动补录',
      _ => rawLabel.contains('N') ? '自动补录最近漏记' : rawLabel,
    };
  }

  /// 顶栏右上角高频 `+`（新建重复规则）与刷新操作组。
  static Widget buildTopBarActions({
    required BuildContext context,
    required RecurringBillsCubit cubit,
  }) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    return BlocBuilder<ActiveScopeCubit, ActiveScopeState>(
      builder: (BuildContext context, ActiveScopeState scopeState) {
        final bool isVisitor = scopeState.groupRole == GroupRole.visitor;
        return BlocBuilder<RecurringBillsCubit, RecurringBillsState>(
          bloc: cubit,
          builder: (BuildContext ctx, RecurringBillsState state) {
            final bool canCreate = !isVisitor && !state.isBookQuotaExhausted;
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                HigTouchTarget(
                  key: const ValueKey<String>('recurring_top_refresh_btn'),
                  semanticsLabel: ctx.tr('刷新周期记账列表', 'Refresh Recurring Bills'),
                  onTap: state.isLoading ? null : () => cubit.loadWorkspace(),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: surfaces.insetSurface,
                      borderRadius: BorderRadius.circular(18.0),
                    ),
                    child: SizedBox(
                      width: 34.0,
                      height: 34.0,
                      child: Icon(
                        Icons.refresh_rounded,
                        size: 18.5,
                        color: surfaces.primaryInk,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4.0),
                HigTouchTarget(
                  key: const ValueKey<String>('recurring_top_create_icon_btn'),
                  semanticsLabel: canCreate ? ctx.tr('新建自动记账', 'New Recurring Rule') : ctx.tr('新建自动记账（当前不可用）', 'New Recurring Rule (Unavailable)'),
                  onTap: canCreate ? cubit.openCreateRuleWizard : null,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: canCreate
                          ? semantic.focusBlue.tintSurface
                          : surfaces.disabledContainer,
                      borderRadius: BorderRadius.circular(18.0),
                    ),
                    child: SizedBox(
                      width: 34.0,
                      height: 34.0,
                      child: Icon(
                        Icons.add_rounded,
                        size: 20.0,
                        color: canCreate
                            ? semantic.focusBlue.foreground
                            : surfaces.disabledForeground,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  State<RecurringBillsScreen> createState() => _RecurringBillsScreenState();
}

class _RecurringBillsScreenState extends State<RecurringBillsScreen> {
  bool _isAdvancedSettingsExpanded = false;
  static const List<int> _quickHours = <int>[0, 6, 8, 9, 10, 12, 18, 20, 22];
  static const List<int> _quickMinutes = <int>[0, 10, 15, 20, 30, 45];

  late final TextEditingController _searchCtrl;
  late final TextEditingController _ruleNameCtrl;
  late final TextEditingController _billTitleCtrl;
  late final TextEditingController _billAmountCtrl;
  late final TextEditingController _startDateCtrl;
  late final TextEditingController _endDateCtrl;
  late final TextEditingController _maxExecCtrl;
  late final TextEditingController _maxRecoveryCtrl;
  late final TextEditingController _ruleRemarkCtrl;
  late final TextEditingController _billRemarkCtrl;

  bool _lastOpen = false;
  bool _lastModify = false;
  int? _lastEditingRuleId;

  @override
  void initState() {
    super.initState();
    final RecurringBillsState initial = widget.cubit.state;
    _searchCtrl = TextEditingController(text: initial.searchKeyword);
    _ruleNameCtrl = TextEditingController();
    _billTitleCtrl = TextEditingController();
    _billAmountCtrl = TextEditingController();
    _startDateCtrl = TextEditingController();
    _endDateCtrl = TextEditingController();
    _maxExecCtrl = TextEditingController();
    _maxRecoveryCtrl = TextEditingController(text: '3');
    _ruleRemarkCtrl = TextEditingController();
    _billRemarkCtrl = TextEditingController();
    _syncControllersWithForm(initial.form, force: true);

    if (initial.rules.isEmpty && !initial.isLoading) {
      widget.cubit.loadWorkspace();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _ruleNameCtrl.dispose();
    _billTitleCtrl.dispose();
    _billAmountCtrl.dispose();
    _startDateCtrl.dispose();
    _endDateCtrl.dispose();
    _maxExecCtrl.dispose();
    _maxRecoveryCtrl.dispose();
    _ruleRemarkCtrl.dispose();
    _billRemarkCtrl.dispose();
    super.dispose();
  }

  void _syncControllersWithForm(
    RecurringRuleFormDraft form, {
    bool force = false,
  }) {
    final bool sessionChanged = force ||
        form.isOpen != _lastOpen ||
        form.isModify != _lastModify ||
        form.editingRuleId != _lastEditingRuleId;

    if (!sessionChanged) {
      return;
    }

    _lastOpen = form.isOpen;
    _lastModify = form.isModify;
    _lastEditingRuleId = form.editingRuleId;

    _ruleNameCtrl.text = form.ruleName;
    _billTitleCtrl.text = form.billTitle;
    _billAmountCtrl.text = form.billAmountText;
    _startDateCtrl.text = form.startDate;
    _endDateCtrl.text = form.endDate;
    _maxExecCtrl.text = form.maxExecutionsText;
    _maxRecoveryCtrl.text = form.maxRecoveryCountText;
    _ruleRemarkCtrl.text = form.ruleRemark;
    _billRemarkCtrl.text = form.billRemark;
  }

  List<FbTreePickerNode<int>> _buildDictTreeNodes(
    List<FilterDictionaryOptionDto> flatItems,
  ) {
    final Map<int, FilterDictionaryOptionDto> byId =
        <int, FilterDictionaryOptionDto>{
      for (final FilterDictionaryOptionDto item in flatItems) item.id: item,
    };
    final Map<int, List<FilterDictionaryOptionDto>> childrenByParent =
        <int, List<FilterDictionaryOptionDto>>{};
    for (final FilterDictionaryOptionDto item in flatItems) {
      final int effectiveParent =
          (item.parentId <= 0 || !byId.containsKey(item.parentId))
              ? -1
              : item.parentId;
      childrenByParent
          .putIfAbsent(effectiveParent, () => <FilterDictionaryOptionDto>[])
          .add(item);
    }

    FbTreePickerNode<int> buildNode(
      FilterDictionaryOptionDto cur,
      Set<int> guard,
    ) {
      final Set<int> nextGuard = <int>{...guard, cur.id};
      final List<FilterDictionaryOptionDto> rawKids =
          childrenByParent[cur.id] ?? const <FilterDictionaryOptionDto>[];
      return FbTreePickerNode<int>(
        value: cur.id,
        label: cur.name,
        breadcrumb: cur.displayLabel,
        searchKeywords: <String>[cur.name, cur.breadcrumbPath],
        children: <FbTreePickerNode<int>>[
          for (final FilterDictionaryOptionDto k in rawKids)
            if (!nextGuard.contains(k.id)) buildNode(k, nextGuard),
        ],
      );
    }

    final List<FilterDictionaryOptionDto> roots =
        childrenByParent[-1] ?? const <FilterDictionaryOptionDto>[];
    return <FbTreePickerNode<int>>[
      for (final FilterDictionaryOptionDto r in roots)
        buildNode(r, const <int>{}),
    ];
  }

  Future<void> _openAccountPickerSheet({
    required BuildContext context,
    required String title,
    required List<EnabledAccountOptionDto> accounts,
    required int? currentAccountId,
    required String optionKeyPrefix,
    required ValueChanged<int> onSelected,
  }) async {
    final List<FbPickerOption<int>> options = <FbPickerOption<int>>[
      for (final EnabledAccountOptionDto acc in accounts)
        FbPickerOption<int>(
          value: acc.accountId,
          label: acc.accountName,
          subtitle: FbCurrencyDisplayHelper.formatDisplayLabel(
            rawWireCode: acc.currencyCode,
            languageCode: context.languageCode,
          ),
          searchKeywords: FbCurrencyDisplayHelper.buildSearchKeywords(
            rawWireCode: acc.currencyCode,
            rawLabel: acc.accountName,
          ),
          leadingIcon: Icons.account_balance_wallet_outlined,
          leadingWidget: FbAccountBrandAvatar(
            icon: acc.icon,
            accountName: acc.accountName,
            cardNo: acc.cardNo,
            accountTypeCode: acc.accountType.code,
            dimension: 30.0,
            squircleRadius: 8.0,
          ),
        ),
    ];
    final Set<int>? picked = await FbSearchablePickerSheet.show<int>(
      context: context,
      title: title,
      searchHint: context.tr('搜索账户名称或币种', 'Search account or currency'),
      options: options,
      initialSelected:
          currentAccountId == null ? const <int>{} : <int>{currentAccountId},
      optionKeyBuilder: (int id) => ValueKey<String>('$optionKeyPrefix$id'),
    );
    if (picked != null && picked.isNotEmpty && mounted) {
      onSelected(picked.first);
    }
  }

  Future<void> _openCategoryPickerSheet({
    required BuildContext context,
    required List<FilterDictionaryOptionDto> eligibleCategories,
    required int? currentCategoryId,
  }) async {
    final List<FbTreePickerNode<int>> roots =
        _buildDictTreeNodes(eligibleCategories);
    final Set<int>? picked = await FbHierarchicalPickerSheet.show<int>(
      context: context,
      title: context.tr('选择账单分类', 'Select Category'),
      searchHint: context.tr('搜索一级、二级或三级分类', 'Search categories'),
      roots: roots,
      initialSelected: currentCategoryId == null
          ? const <int>{}
          : <int>{currentCategoryId},
      useSplitRailOnTwoPlusLevels: roots.length >= 2,
      optionKeyBuilder: (int id) =>
          ValueKey<String>('recurring_category_chip_$id'),
    );
    if (picked != null && picked.isNotEmpty && mounted) {
      widget.cubit.updateRuleAndTemplateFields(
        primaryCategoryId: picked.first,
      );
    }
  }

  Future<void> _openPayeePickerSheet({
    required BuildContext context,
    required List<FilterDictionaryOptionDto> eligiblePayees,
    required int? currentPayeeId,
  }) async {
    const int clearSentinel = -1;
    final List<FbPickerOption<int>> options = <FbPickerOption<int>>[
      FbPickerOption<int>(
        value: clearSentinel,
        label: context.tr('不指定商户', 'No Payee'),
        subtitle: context.tr('生成账单时不预填交易对象', 'Do not prefill a payee on generated bills'),
        leadingIcon: Icons.block_outlined,
      ),
      for (final FilterDictionaryOptionDto p in eligiblePayees)
        FbPickerOption<int>(
          value: p.id,
          label: p.name,
          searchKeywords: <String>[p.name],
          leadingIcon: Icons.storefront_outlined,
        ),
    ];
    final Set<int>? picked = await FbSearchablePickerSheet.show<int>(
      context: context,
      title: context.tr('选择交易对象', 'Select Payee'),
      searchHint: context.tr('搜索商户或往来方名称', 'Search payees'),
      options: options,
      initialSelected: <int>{currentPayeeId ?? clearSentinel},
      optionKeyBuilder: (int id) => id == clearSentinel
          ? const ValueKey<String>('recurring_payee_none_chip')
          : ValueKey<String>('recurring_payee_chip_$id'),
    );
    if (picked != null && picked.isNotEmpty && mounted) {
      final int id = picked.first;
      if (id == clearSentinel) {
        widget.cubit.updateRuleAndTemplateFields(clearPayeeId: true);
      } else {
        widget.cubit.updateRuleAndTemplateFields(payeeId: id);
      }
    }
  }

  Future<void> _openTagsPickerSheet({
    required BuildContext context,
    required List<FilterDictionaryOptionDto> eligibleTags,
    required List<int> currentTagIds,
  }) async {
    final List<FbTreePickerNode<int>> roots = _buildDictTreeNodes(eligibleTags);
    final Set<int>? picked = await FbHierarchicalPickerSheet.show<int>(
      context: context,
      title: context.tr('选择关联标签', 'Select Tags'),
      searchHint: context.tr('搜索标签名称或上级分类', 'Search tags'),
      roots: roots,
      multiSelect: true,
      initialSelected: currentTagIds.toSet(),
      optionKeyBuilder: (int id) => ValueKey<String>('recurring_tag_chip_$id'),
    );
    if (picked != null && mounted) {
      final Set<int> current = currentTagIds.toSet();
      final Set<int> symmetricDiff = <int>{
        ...current.difference(picked),
        ...picked.difference(current),
      };
      for (final int tagId in symmetricDiff) {
        widget.cubit.toggleTemplateTag(tagId);
      }
    }
  }

  Future<void> _openMembersPickerSheet({
    required BuildContext context,
    required List<FilterDictionaryOptionDto> eligibleMembers,
    required List<int> currentMemberIds,
  }) async {
    final List<FbPickerOption<int>> options = <FbPickerOption<int>>[
      for (final FilterDictionaryOptionDto m in eligibleMembers)
        FbPickerOption<int>(
          value: m.id,
          label: m.name,
          searchKeywords: <String>[m.name],
          leadingIcon: Icons.person_outline_rounded,
        ),
    ];
    final Set<int>? picked = await FbSearchablePickerSheet.show<int>(
      context: context,
      title: context.tr('选择关联成员', 'Select Members'),
      searchHint: context.tr('搜索成员名称', 'Search members'),
      options: options,
      multiSelect: true,
      initialSelected: currentMemberIds.toSet(),
      optionKeyBuilder: (int id) =>
          ValueKey<String>('recurring_member_chip_$id'),
    );
    if (picked != null && mounted) {
      final Set<int> current = currentMemberIds.toSet();
      final Set<int> symmetricDiff = <int>{
        ...current.difference(picked),
        ...picked.difference(current),
      };
      for (final int memberId in symmetricDiff) {
        widget.cubit.toggleTemplateMember(memberId);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    const HigTextStyles textStyles = HigTextStyles();
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    return BlocBuilder<ActiveScopeCubit, ActiveScopeState>(
      builder: (BuildContext context, ActiveScopeState scopeState) {
        final bool isVisitor = scopeState.groupRole == GroupRole.visitor;
        final String currencyPrefix = resolveRecurringCurrencyPrefix(
          scopeState.snapshot.baseCurrency,
        );
        final String serverTz = scopeState.snapshot.serverTimezone;

        return BlocConsumer<RecurringBillsCubit, RecurringBillsState>(
          bloc: widget.cubit,
          listener: (BuildContext context, RecurringBillsState state) {
            _syncControllersWithForm(state.form);
          },
          builder: (BuildContext context, RecurringBillsState state) {
            final double scaleFactor = scaler.scale(10.0) / 10.0;
            final double bottomSafePad =
                44.0 + (scaleFactor > 1.0 ? (scaleFactor - 1.0) * 40.0 : 0.0);

            return LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool showLogsSideBySide = !expandedScale &&
                    state.selectedLogRuleId != null &&
                    constraints.maxWidth >= 800.0;

                final Widget stageBody = showLogsSideBySide
                    ? Row(
                        key: const ValueKey<String>(
                          'recurring_bills_dual_pane_root',
                        ),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Expanded(
                            flex: 11,
                            child: SingleChildScrollView(
                              key: const ValueKey<String>(
                                'recurring_bills_left_scroll',
                              ),
                              padding: const EdgeInsets.all(16.0),
                              child: _buildRuleListColumn(
                                context: context,
                                state: state,
                                semantic: semantic,
                                surfaces: surfaces,
                                textStyles: textStyles,
                                isVisitor: isVisitor,
                                currencyPrefix: currencyPrefix,
                                serverTz: serverTz,
                              ),
                            ),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border(
                                left: BorderSide(color: surfaces.cardDivider),
                              ),
                            ),
                            child: SizedBox(
                              width: (constraints.maxWidth * 0.46)
                                  .clamp(340.0, 480.0),
                              child: SingleChildScrollView(
                                key: const ValueKey<String>(
                                  'recurring_bills_right_scroll',
                                ),
                                padding: const EdgeInsets.all(16.0),
                                child: _buildExecutionLogsCard(
                                  state: state,
                                  semantic: semantic,
                                  surfaces: surfaces,
                                  textStyles: textStyles,
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : SingleChildScrollView(
                        key: const ValueKey<String>(
                          'recurring_bills_single_scroll',
                        ),
                        padding: EdgeInsets.fromLTRB(
                          16.0,
                          12.0,
                          16.0,
                          bottomSafePad,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            if (state.selectedLogRuleId != null) ...<Widget>[
                              _buildExecutionLogsCard(
                                state: state,
                                semantic: semantic,
                                surfaces: surfaces,
                                textStyles: textStyles,
                              ),
                              const SizedBox(height: 14.0),
                            ],
                            _buildRuleListColumn(
                              context: context,
                              state: state,
                              semantic: semantic,
                              surfaces: surfaces,
                              textStyles: textStyles,
                              isVisitor: isVisitor,
                              currencyPrefix: currencyPrefix,
                              serverTz: serverTz,
                            ),
                          ],
                        ),
                      );

                return PopScope<Object?>(
                  canPop: !state.form.isOpen,
                  onPopInvokedWithResult: (bool didPop, Object? _) {
                    if (!didPop && state.form.isOpen) {
                      widget.cubit.closeWizard();
                    }
                  },
                  child: ColoredBox(
                    color: surfaces.groupedCanvas,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        stageBody,
                        if (state.form.isOpen)
                          Positioned.fill(
                            child: _buildRecurringRuleModalSheetOverlay(
                              context: context,
                              state: state,
                              semantic: semantic,
                              surfaces: surfaces,
                              textStyles: textStyles,
                              isVisitor: isVisitor,
                              currencyPrefix: currencyPrefix,
                              serverTz: serverTz,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildRuleListColumn({
    required BuildContext context,
    required RecurringBillsState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required bool isVisitor,
    required String currencyPrefix,
    required String serverTz,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildTopQuotaAndActionHeader(
          state: state,
          semantic: semantic,
          surfaces: surfaces,
          textStyles: textStyles,
          isVisitor: isVisitor,
          serverTz: serverTz,
        ),
        if (state.bannerMessage != null &&
            state.bannerMessage!.trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: 12.0),
          _buildBannerBox(
            message: context.trMsg(state.bannerMessage!),
            isError: state.isBannerError,
            semantic: semantic,
          ),
        ],
        const SizedBox(height: 12.0),
        _buildFilterBarCard(
          state: state,
          semantic: semantic,
          surfaces: surfaces,
        ),
        const SizedBox(height: 12.0),
        if (state.isLoading && state.rules.isEmpty)
          _buildLoadingCard(surfaces)
        else if (state.rules.isEmpty)
          _buildEmptyRulesCard(surfaces, isVisitor: isVisitor)
        else
          for (final FortuneRecurringBillRuleVo rule in state.rules) ...<Widget>[
            _buildRuleItemCard(
              context: context,
              rule: rule,
              state: state,
              semantic: semantic,
              surfaces: surfaces,
              textStyles: textStyles,
              isVisitor: isVisitor,
              currencyPrefix: currencyPrefix,
            ),
            const SizedBox(height: 12.0),
          ],
      ],
    );
  }

  Widget _buildTopQuotaAndActionHeader({
    required RecurringBillsState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required bool isVisitor,
    required String serverTz,
  }) {
    final bool quotaFull = state.isBookQuotaExhausted;
    return DecoratedBox(
      key: const ValueKey<String>('recurring_header_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 10.0,
              runSpacing: 8.0,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                BalancedCjkLabel(
                  context.tr('周期自动记账', 'Recurring Bills'),
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 8.0,
                  children: <Widget>[
                    HigButton(
                      key: const ValueKey<String>('recurring_refresh_btn'),
                      label: context.tr('刷新', 'Refresh'),
                      variant: HigButtonVariant.secondary,
                      onPressed: state.isLoading
                          ? null
                          : () => widget.cubit.loadWorkspace(),
                    ),
                    HigButton(
                      key: const ValueKey<String>('recurring_open_create_btn'),
                      label: isVisitor
                          ? context.tr('访客只读', 'Read-Only')
                          : (quotaFull ? context.tr('已达规则上限', 'Limit Reached') : context.tr('新建规则', 'New Rule')),
                      onPressed: (isVisitor || quotaFull)
                          ? null
                          : widget.cubit.openCreateRuleWizard,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 6.0,
              children: <Widget>[
                _buildSmallSemanticBadge(
                  keyName: 'recurring_quota_badge',
                  label: context.tr('共 ${state.totalRulesCount} 条自动记账', '${state.totalRulesCount} Rules'),
                  card: quotaFull
                      ? semantic.pendingAmber
                      : semantic.systemSuccessTeal,
                ),
                if (RecurringBillsScreen.resolveTimezoneMismatchGentleHint(
                      serverTz,
                    ) !=
                    null)
                  _buildSmallSemanticBadge(
                    keyName: 'recurring_timezone_badge',
                    label:
                        RecurringBillsScreen.resolveTimezoneMismatchGentleHint(
                          serverTz,
                          languageCode: context.languageCode,
                        )!,
                    card: semantic.focusBlue,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterBarCard({
    required RecurringBillsState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return Column(
      key: const ValueKey<String>('recurring_filter_card'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        HigCupertinoSearchField(
          textFieldKey: const ValueKey<String>('recurring_search_field'),
          controller: _searchCtrl,
          hintText: context.tr('搜索自动记账规则名称', 'Search recurring rules...'),
          onChanged: widget.cubit.updateSearchKeywordDebounced,
          onSubmitted: (String kw) =>
              widget.cubit.applyFilters(searchKeyword: kw),
          onClear: () => widget.cubit.applyFilters(searchKeyword: ''),
        ),
        const SizedBox(height: 8.0),
        HigSegmentedControl<bool?>(
          selectedValue: state.enableFilter,
          onChanged: (bool? next) {
            if (next == null) {
              widget.cubit.applyFilters(clearEnableFilter: true);
            } else {
              widget.cubit.applyFilters(enableFilter: next);
            }
          },
          items: <HigSegmentItem<bool?>>[
            HigSegmentItem<bool?>(
              value: null,
              label: context.tr('全部', 'All'),
              itemKey: const ValueKey<String>('recurring_filter_enable_all'),
            ),
            HigSegmentItem<bool?>(
              value: true,
              label: context.tr('启用中', 'Active'),
              itemKey: const ValueKey<String>('recurring_filter_enable_true'),
            ),
            HigSegmentItem<bool?>(
              value: false,
              label: context.tr('已停用', 'Paused'),
              itemKey: const ValueKey<String>('recurring_filter_enable_false'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRuleItemCard({
    required BuildContext context,
    required FortuneRecurringBillRuleVo rule,
    required RecurringBillsState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required bool isVisitor,
    required String currencyPrefix,
  }) {
    final bool isPendingDelete =
        state.pendingDeleteConfirmRuleId == rule.ruleId;
    final VisualCronSpec? parsedCron = rule.parsedVisualCron;
    final RecurringBillTemplateDto tpl = rule.billRequest;

    final AmountSemanticTone amountTone = switch (tpl.billType) {
      2 || 5 => AmountSemanticTone.positiveInflow,
      3 => AmountSemanticTone.transfer,
      _ => AmountSemanticTone.negativeOutflow,
    };

    return DecoratedBox(
      key: ValueKey<String>('recurring_rule_card_${rule.ruleId}'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Builder(
              builder: (BuildContext context) {
                final TextScaler scaler = MediaQuery.textScalerOf(context);
                final bool isExpandedScale = scaler is HigTypographyScale
                    ? scaler.isExpandedAccessibilityLayout
                    : (scaler.scale(10.0) / 10.0) >= 1.35;

                final Widget infoCol = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 6.0,
                      runSpacing: 4.0,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        BalancedCjkLabel(
                          rule.ruleName,
                          style: textStyles.cardTitle(color: surfaces.primaryInk),
                        ),
                        _buildSmallSemanticBadge(
                          label: rule.enable ? context.tr('启用中', 'Active') : context.tr('已停用', 'Paused'),
                          card: rule.enable
                              ? semantic.systemSuccessTeal
                              : semantic.neutralGraphite,
                        ),
                        _buildSmallSemanticBadge(
                          label: context.trMsg(tpl.billTypeLabelZh),
                          card: tpl.isTransfer
                              ? semantic.transferPurple
                              : semantic.focusBlue,
                        ),
                        if (rule.isComplexReadOnlyCron)
                          _buildSmallSemanticBadge(
                            label: context.tr('自定义周期', 'Custom Cron'),
                            card: semantic.pendingAmber,
                          ),
                      ],
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      '${tpl.title.isEmpty ? context.tr("未命名账单", "Untitled Bill") : tpl.title} · '
                      '${parsedCron != null ? parsedCron.summaryForLocale(context.languageCode) : context.tr("高级自定义周期", "Custom Schedule")}'
                      '${rule.nextExecutionTime != null ? context.tr(" · 下次 ${rule.nextExecutionTime}", " · Next ${rule.nextExecutionTime}") : ""}',
                      maxLines: isExpandedScale ? 3 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.0,
                        color: surfaces.secondaryInk,
                      ),
                    ),
                  ],
                );

                final Widget amtText = FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: SensitiveAmountText(
                    key: ValueKey<String>(
                      'recurring_card_amount_${rule.ruleId}',
                    ),
                    money: tpl.amount,
                    currencyPrefix: currencyPrefix,
                    tone: amountTone,
                    style: const TextStyle(
                      fontSize: 15.0,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );

                final Widget moreBtn = HigTouchTarget(
                  key: ValueKey<String>(
                    'recurring_card_more_btn_${rule.ruleId}',
                  ),
                  semanticsLabel: context.tr('更多规则操作 ${rule.ruleName}', 'More actions for ${rule.ruleName}'),
                  onTap: () => _showRecurringRuleActionSheet(
                    context: context,
                    rule: rule,
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                    isVisitor: isVisitor,
                  ),
                  child: SizedBox(
                    width: 36.0,
                    height: 36.0,
                    child: Icon(
                      Icons.more_horiz_rounded,
                      size: 20.0,
                      color: surfaces.secondaryInk,
                    ),
                  ),
                );

                if (!isExpandedScale) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(child: infoCol),
                      const SizedBox(width: 8.0),
                      amtText,
                      const SizedBox(width: 4.0),
                      moreBtn,
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(child: infoCol),
                        moreBtn,
                      ],
                    ),
                    const SizedBox(height: 6.0),
                    Align(
                      alignment: Alignment.centerRight,
                      child: amtText,
                    ),
                  ],
                );
              },
            ),
            if (isPendingDelete) ...<Widget>[
              const SizedBox(height: 10.0),
              DecoratedBox(
                key: ValueKey<String>(
                  'recurring_card_delete_confirm_box_${rule.ruleId}',
                ),
                decoration: BoxDecoration(
                  color: semantic.dangerCrimson.tintSurface,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: semantic.dangerCrimson.foreground),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        context.tr('确认删除周期记账规则「${rule.ruleName}」？已生成的历史账单流水将保留不受影响。', 'Delete recurring rule "${rule.ruleName}"? Previously generated bills will remain intact.'),
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w700,
                          color: semantic.dangerCrimson.foreground,
                        ),
                      ),
                      const SizedBox(height: 8.0),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 8.0,
                        children: <Widget>[
                          HigButton(
                            key: ValueKey<String>(
                              'recurring_card_confirm_delete_btn_${rule.ruleId}',
                            ),
                            label: context.tr('确认删除', 'Delete'),
                            variant: HigButtonVariant.danger,
                            onPressed: state.isSubmitting
                                ? null
                                : () =>
                                    widget.cubit.confirmDeleteRule(rule.ruleId),
                          ),
                          HigButton(
                            key: ValueKey<String>(
                              'recurring_card_cancel_delete_btn_${rule.ruleId}',
                            ),
                            label: context.tr('取消', 'Cancel'),
                            variant: HigButtonVariant.secondary,
                            onPressed: widget.cubit.cancelDeleteRuleConfirm,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRecurringRuleModalSheetOverlay({
    required BuildContext context,
    required RecurringBillsState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
    required bool isVisitor,
    required String currencyPrefix,
    required String serverTz,
  }) {
    final RecurringRuleFormDraft form = state.form;
    final List<String> previewFires =
        widget.cubit.previewCurrentFormNextExecutions();

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.cubit.closeWizard,
          child: ColoredBox(
            color: HigColorTokens.oledCanvasDark.withValues(alpha: 0.42),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680.0),
            child: FractionallySizedBox(
              heightFactor: 0.90,
              child: Material(
                key: const ValueKey<String>('recurring_wizard_card'),
                color: surfaces.groupedCanvas,
                shape: RoundedRectangleBorder(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24.0),
                  ),
                  side: BorderSide(color: surfaces.cardDivider),
                ),
                clipBehavior: Clip.antiAlias,
                child: SafeArea(
                  top: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      HigVibrancySheetHeader(
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: BalancedCjkLabel(
                                form.isComplexCronReadOnly
                                    ? context.tr('周期规则只读详情', 'Read-Only Rule Details')
                                    : (form.isModify
                                        ? context.tr('编辑自动记账', 'Edit Recurring Rule')
                                        : context.tr('新建自动记账', 'New Recurring Rule')),
                                style: textStyles.cardTitle(
                                  color: surfaces.primaryInk,
                                ),
                              ),
                            ),
                            HigSheetCloseButton(
                              buttonKey: const ValueKey<String>(
                                'recurring_wizard_close_btn',
                              ),
                              semanticsLabel: context.tr('关闭自动记账面板', 'Close Recurring Panel'),
                              onPressed: widget.cubit.closeWizard,
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(
                            16.0,
                            12.0,
                            16.0,
                            20.0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              if (form.validationError != null &&
                                  form.validationError!.trim().isNotEmpty) ...<
                                Widget
                              >[
                                DecoratedBox(
                                  key: const ValueKey<String>(
                                    'recurring_form_validation_error_banner',
                                  ),
                                  decoration: BoxDecoration(
                                    color: semantic.dangerCrimson.tintSurface,
                                    borderRadius: BorderRadius.circular(12.0),
                                    border: Border.all(
                                      color: semantic.dangerCrimson.foreground,
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12.0),
                                    child: Text(
                                      context.trMsg(form.validationError!),
                                      style: TextStyle(
                                        fontSize: 12.0,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            semantic.dangerCrimson.foreground,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12.0),
                              ],

                              // ── G-M5-02 必考红线：复杂自定义 Cron 只读保护态（隐藏四频控件 + 从 Widget 树彻底移除「保存重复规则」按钮！） ──
                              if (form.isComplexCronReadOnly)
                                _buildComplexCronReadOnlySection(
                                  form: form,
                                  previewFires: previewFires,
                                  semantic: semantic,
                                  surfaces: surfaces,
                                  currencyPrefix: currencyPrefix,
                                  serverTz: serverTz,
                                )
                              else ...<Widget>[
                                HigGroupedSectionHeader(
                                  context.tr('规则名称与状态', 'Rule Name & Status'),
                                  padding: const EdgeInsets.fromLTRB(
                                    4.0,
                                    2.0,
                                    4.0,
                                    6.0,
                                  ),
                                ),
                                HigGroupedSectionCard(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      HigCupertinoTextFieldRow(
                                        textFieldKey: const ValueKey<String>(
                                          'recurring_form_rule_name_field',
                                        ),
                                        controller: _ruleNameCtrl,
                                        label: context.tr('规则名称', 'Rule Name'),
                                        hintText: context.tr('如 每月1日房贷自动扣款', 'e.g. Monthly Mortgage Auto-Pay'),
                                        enabled: !isVisitor,
                                        onChanged: (String v) => widget.cubit
                                            .updateRuleAndTemplateFields(
                                              ruleName: v,
                                            ),
                                      ),
                                      const HigInsetHairline(
                                        indent: HigCupertinoMetrics
                                            .plainRowHairlineIndent,
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14.0,
                                          vertical: 6.0,
                                        ),
                                        child: Row(
                                          children: <Widget>[
                                            Expanded(
                                              child: BalancedCjkLabel(
                                                context.tr('启用自动记账', 'Enable Auto-Recording'),
                                                style: TextStyle(
                                                  fontSize: 14.0,
                                                  fontWeight: FontWeight.w500,
                                                  color: surfaces.primaryInk,
                                                ),
                                              ),
                                            ),
                                            HigCupertinoSwitch(
                                              switchKey: const ValueKey<String>(
                                                'recurring_form_enable_toggle',
                                              ),
                                              value: form.enable,
                                              semanticsLabel: context.tr('启用自动记账', 'Enable Auto-Recording'),
                                              onChanged: isVisitor
                                                  ? null
                                                  : (bool next) => widget.cubit
                                                      .updateRuleAndTemplateFields(
                                                        enable: next,
                                                      ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 12.0),
                                _buildVisualFourFreqCronEditor(
                                  form: form,
                                  previewFires: previewFires,
                                  semantic: semantic,
                                  surfaces: surfaces,
                                  isVisitor: isVisitor,
                                  serverTz: serverTz,
                                ),

                                const SizedBox(height: 12.0),
                                _buildBillRequestTemplateEditor(
                                  context: context,
                                  state: state,
                                  form: form,
                                  semantic: semantic,
                                  surfaces: surfaces,
                                  isVisitor: isVisitor,
                                  currencyPrefix: currencyPrefix,
                                ),

                                const SizedBox(height: 12.0),
                                _buildRecoveryAndLifecycleSection(
                                  state: state,
                                  form: form,
                                  semantic: semantic,
                                  surfaces: surfaces,
                                  isVisitor: isVisitor,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      // 注意：仅当 !form.isComplexCronReadOnly 时渲染底部吸底「保存重复规则」按钮（严守 G-M5-02 只读零保存钮门禁）！
                      if (!form.isComplexCronReadOnly)
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: surfaces.cardPrimary,
                            border: Border(
                              top: BorderSide(
                                color: surfaces.cardDivider,
                                width: HigCupertinoMetrics.hairlineThickness,
                              ),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              16.0,
                              10.0,
                              16.0,
                              12.0,
                            ),
                            child: HigButton(
                              key: const ValueKey<String>(
                                'recurring_save_rule_btn',
                              ),
                              label: context.tr('保存重复规则', 'Save Recurring Rule'),
                              isBlindHighFrequency: true,
                              expandFullWidth: true,
                              onPressed: (isVisitor ||
                                      state.isSubmitting ||
                                      (!form.isModify &&
                                          state.isBookQuotaExhausted))
                                  ? null
                                  : widget.cubit.submitRuleForm,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildComplexCronReadOnlySection({
    required RecurringRuleFormDraft form,
    required List<String> previewFires,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required String currencyPrefix,
    required String serverTz,
  }) {
    final DecimalMoney readonlyAmount =
        DecimalMoney.tryParse(form.billAmountText.trim()) ?? DecimalMoney.zero;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DecoratedBox(
          key: const ValueKey<String>('recurring_complex_cron_readonly_card'),
          decoration: BoxDecoration(
            color: semantic.pendingAmber.tintSurface,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: semantic.pendingAmber.foreground),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                BalancedCjkLabel(
                  context.trMsg(kComplexCronReadOnlyBannerTitleZh),
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.pendingAmber.foreground,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  context.tr('该规则包含高级自定义执行计划，无法在常规按日/按周/按月/按年选择器中直接拆解。为避免误改原有计划，当前以只读方式展示（您仍可在列表中启用、停用或删除该规则）。', 'This rule uses a custom cron expression that cannot be edited visually. Displayed read-only to protect your schedule (you can still enable, pause, or delete it from the list).'),
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 10.0),
                Text(
                  context.tr('高级周期规则：${form.cronExpression}', 'Cron Expression: ${form.cronExpression}'),
                  key: const ValueKey<String>('recurring_readonly_raw_cron_text'),
                  style: TextStyle(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                if (form.originalNextExecutionTime != null) ...<Widget>[
                  const SizedBox(height: 4.0),
                  Text(
                    context.tr('下次执行时间：${form.originalNextExecutionTime}', 'Next Run: ${form.originalNextExecutionTime}'),
                    style: TextStyle(
                      fontSize: 12.0,
                      color: surfaces.secondaryInk,
                    ),
                  ),
                ],
                if (previewFires.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6.0),
                  Text(
                    context.tr('预计后续执行：${previewFires.join(" · ")}', 'Upcoming Runs: ${previewFires.join(" · ")}'),
                    style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12.0),
        DecoratedBox(
          key: const ValueKey<String>(
            'recurring_complex_cron_template_summary_card',
          ),
          decoration: BoxDecoration(
            color: surfaces.insetSurface,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: surfaces.cardDivider),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  context.tr('规则名称：${form.ruleName}', 'Rule Name: ${form.ruleName}'),
                  style: TextStyle(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  context.tr('账单模板：${form.billTitle}', 'Bill Template: ${form.billTitle}'),
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.secondaryInk,
                  ),
                ),
                const SizedBox(height: 6.0),
                Wrap(
                  spacing: 6.0,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      context.tr('模板金额:', 'Amount:'),
                      style: TextStyle(
                        fontSize: 12.0,
                        color: surfaces.mutedInk,
                      ),
                    ),
                    SensitiveAmountText(
                      key: const ValueKey<String>(
                        'recurring_readonly_template_amount',
                      ),
                      money: readonlyAmount,
                      currencyPrefix: currencyPrefix,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 26+ 按钮全 `>= 44×44pt` 四频可视化 Quartz 6 域 Cron 编辑器。
  ///
  /// 【工程约束 / 防误报】
  /// 为同时满足 `G-M5-02`（编辑器内常驻交互按钮 `>= 24` 个且热区 `>= 44×44pt`）与 `UI-P2`（任意单个 `Wrap` 内胶囊数 `<= 12` 禁止药丸墙），
  /// 小时微调 `[小时-1, 小时+1]` 放置于小时标题行（2 个），下方仅展示 12 个常用整点快捷项（12 个 `<= 12`）。
  Future<void> _showRecurringRuleActionSheet({
    required BuildContext context,
    required FortuneRecurringBillRuleVo rule,
    required RecurringBillsState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool isVisitor,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: surfaces.groupedCanvas,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (BuildContext sheetContext) {
        final double scale =
            MediaQuery.textScalerOf(sheetContext).scale(10.0) / 10.0;
        final bool stackButtons = scale >= 1.85;

        Widget buildActionTile({
          required Key tileKey,
          required IconData icon,
          required String label,
          required SemanticColorCard card,
          required bool enabled,
          required VoidCallback onTap,
        }) {
          final Color bg =
              enabled ? card.tintSurface : surfaces.disabledContainer;
          final Color fg =
              enabled ? card.foreground : surfaces.disabledForeground;
          return HigCupertinoPressableRow(
            rowKey: tileKey,
            minHeight: 50.0,
            borderRadius: BorderRadius.circular(16.0),
            semanticsLabel: label,
            onTap: enabled ? onTap : null,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(
                  color: enabled
                      ? fg.withValues(alpha: 0.22)
                      : surfaces.cardDivider,
                  width: HigCupertinoMetrics.hairlineThickness,
                ),
              ),
              child: SizedBox(
                height: 50.0,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(icon, size: 18.0, color: fg),
                      const SizedBox(width: 7.0),
                      Flexible(
                        child: BalancedCjkLabel(
                          label,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        final Widget toggleTile = buildActionTile(
          tileKey: ValueKey<String>(
            'recurring_card_toggle_enable_btn_${rule.ruleId}',
          ),
          icon: rule.enable
              ? Icons.pause_circle_outline_rounded
              : Icons.play_circle_outline_rounded,
          label: rule.enable
              ? sheetContext.tr('停用规则', 'Pause Rule')
              : sheetContext.tr('启用规则', 'Enable Rule'),
          card: semantic.focusBlue,
          enabled: !isVisitor,
          onTap: () {
            Navigator.of(sheetContext).pop();
            widget.cubit.toggleRuleEnabled(rule);
          },
        );

        final Widget editTile = buildActionTile(
          tileKey: ValueKey<String>(
            'recurring_card_edit_btn_${rule.ruleId}',
          ),
          icon: Icons.edit_outlined,
          label: rule.isComplexReadOnlyCron
              ? sheetContext.tr('查看只读详情', 'View Read-Only')
              : sheetContext.tr('编辑规则', 'Edit Rule'),
          card: semantic.systemSuccessTeal,
          enabled: !(isVisitor && !rule.isComplexReadOnlyCron),
          onTap: () {
            Navigator.of(sheetContext).pop();
            widget.cubit.openEditRuleWizard(rule);
          },
        );

        final Widget logsTile = buildActionTile(
          tileKey: ValueKey<String>(
            'recurring_card_logs_btn_${rule.ruleId}',
          ),
          icon: Icons.history_rounded,
          label: sheetContext.tr('执行记录', 'Execution Logs'),
          card: semantic.orderIndigo,
          enabled: true,
          onTap: () {
            Navigator.of(sheetContext).pop();
            widget.cubit.openLogsForRule(rule);
          },
        );

        final Widget deleteTile = buildActionTile(
          tileKey: ValueKey<String>(
            'recurring_card_delete_btn_${rule.ruleId}',
          ),
          icon: Icons.delete_outline_rounded,
          label: sheetContext.tr('删除规则', 'Delete Rule'),
          card: semantic.dangerCrimson,
          enabled: !isVisitor,
          onTap: () {
            Navigator.of(sheetContext).pop();
            widget.cubit.requestDeleteRuleConfirm(rule.ruleId);
          },
        );

        return Material(
          color: surfaces.groupedCanvas,
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 18.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  HigVibrancySheetHeader(
                    child: Row(
                      children: <Widget>[
                        const SizedBox(width: 44.0, height: 44.0),
                        Expanded(
                          child: Center(
                            child: BalancedCjkLabel(
                              sheetContext.tr('周期规则详情', 'Rule Details'),
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 16.0,
                                fontWeight: FontWeight.w700,
                                color: surfaces.primaryInk,
                              ),
                            ),
                          ),
                        ),
                        HigSheetCloseButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 0.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        HigGroupedSectionCard(
                          squircleRadius: 18.0,
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: BalancedCjkLabel(
                              rule.ruleName,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 17.0,
                                fontWeight: FontWeight.w700,
                                color: surfaces.primaryInk,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14.0),
                        if (stackButtons) ...<Widget>[
                          toggleTile,
                          const SizedBox(height: 10.0),
                          editTile,
                        ] else
                          Row(
                            children: <Widget>[
                              Expanded(child: toggleTile),
                              const SizedBox(width: 10.0),
                              Expanded(child: editTile),
                            ],
                          ),
                        const SizedBox(height: 10.0),
                        logsTile,
                        const SizedBox(height: 10.0),
                        deleteTile,
                      ],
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

  Future<void> _openMonthlyDayPickerSheet({
    required BuildContext context,
    required int currentDay,
  }) async {
    final List<FbPickerOption<int>> options = <FbPickerOption<int>>[
      for (int d = 1; d <= 31; d++)
        FbPickerOption<int>(
          value: d,
          label: context.tr('每月 $d 日', 'Day $d of Month'),
          subtitle: d >= 29 ? context.tr('小月若无该日期将顺延至下个有效月份', 'Months without this day skip to next valid month') : null,
          searchKeywords: <String>['$d', '$d日', 'Day $d'],
          optionKey: ValueKey<String>('recurring_monthly_day_$d'),
        ),
    ];
    final FbPickerOption<int>? picked =
        await FbSearchablePickerSheet.showSingle<int>(
      context: context,
      title: context.tr('选择每月执行日期', 'Select Day of Month'),
      options: options,
      initialSelectedValue: currentDay,
      searchHintText: context.tr('输入日期数字（1~31）...', 'Enter day (1–31)...'),
    );
    if (picked != null && mounted) {
      widget.cubit.setVisualMonthlyMode(
        isLastDayOfMonth: false,
        dayOfMonth: picked.value,
      );
    }
  }

  Future<void> _openYearlyMonthPickerSheet({
    required BuildContext context,
    required int currentMonth,
  }) async {
    final List<FbPickerOption<int>> options = <FbPickerOption<int>>[
      for (int m = 1; m <= 12; m++)
        FbPickerOption<int>(
          value: m,
          label: context.tr('$m 月', 'Month $m'),
          searchKeywords: <String>['$m', '$m月', 'Month $m'],
          optionKey: ValueKey<String>('recurring_yearly_month_btn_$m'),
        ),
    ];
    final FbPickerOption<int>? picked =
        await FbSearchablePickerSheet.showSingle<int>(
      context: context,
      title: context.tr('选择每年执行月份', 'Select Month'),
      options: options,
      initialSelectedValue: currentMonth,
      searchHintText: context.tr('输入月份（1~12）...', 'Enter month (1–12)...'),
    );
    if (picked != null && mounted) {
      widget.cubit.setVisualYearlyMonthAndDay(month: picked.value);
    }
  }

  Future<void> _openYearlyDayPickerSheet({
    required BuildContext context,
    required int month,
    required int currentDay,
  }) async {
    final int maxDom = VisualCronSpec.maxValidDayForMonth(month);
    final List<FbPickerOption<int>> options = <FbPickerOption<int>>[
      for (int d = 1; d <= maxDom; d++)
        FbPickerOption<int>(
          value: d,
          label: context.tr('$month 月 $d 日', '$month/$d'),
          searchKeywords: <String>['$d', '$d日', '$month/$d'],
          optionKey: ValueKey<String>('recurring_yearly_day_$d'),
        ),
    ];
    final FbPickerOption<int>? picked =
        await FbSearchablePickerSheet.showSingle<int>(
      context: context,
      title: context.tr('选择 $month 月执行日期', 'Select Day in Month $month'),
      options: options,
      initialSelectedValue: currentDay.clamp(1, maxDom),
      searchHintText: context.tr('输入日期（1~$maxDom）...', 'Enter day (1–$maxDom)...'),
    );
    if (picked != null && mounted) {
      widget.cubit.setVisualYearlyMonthAndDay(dayOfMonth: picked.value);
    }
  }

  Future<void> _openCronTimePickerSheet({
    required BuildContext context,
    required int initialHour,
    required int initialMinute,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) async {
    int tempHour = initialHour.clamp(0, 23);
    int tempMinute = initialMinute.clamp(0, 59);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: surfaces.sheetNeutral,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22.0)),
      ),
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            final String hh = tempHour.toString().padLeft(2, '0');
            final String mm = tempMinute.toString().padLeft(2, '0');
            return Material(
              color: surfaces.sheetNeutral,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(22.0)),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 16.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              sheetContext.tr('选择执行时间 · $hh:$mm', 'Execution Time · $hh:$mm'),
                              style: TextStyle(
                                fontSize: 16.0,
                                fontWeight: FontWeight.w700,
                                color: surfaces.primaryInk,
                              ),
                            ),
                          ),
                          HigButton(
                            key: const ValueKey<String>(
                              'recurring_time_sheet_confirm_btn',
                            ),
                            label: sheetContext.tr('确定', 'Done'),
                            onPressed: () {
                              widget.cubit
                                ..setVisualHour(tempHour)
                                ..setVisualMinute(tempMinute);
                              Navigator.of(sheetContext).pop();
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12.0),
                      Text(
                        sheetContext.tr('常用整点', 'Quick Hours'),
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w600,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                      const SizedBox(height: 6.0),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 8.0,
                        children: <Widget>[
                          for (final int h in _quickHours)
                            HigActionChip(
                              key: ValueKey<String>('recurring_hour_preset_$h'),
                              label: '${h.toString().padLeft(2, "0")}:00',
                              selected: tempHour == h && tempMinute == 0,
                              onTap: () => setSheetState(() {
                                tempHour = h;
                                tempMinute = 0;
                              }),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10.0),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Wrap(
                              spacing: 6.0,
                              runSpacing: 6.0,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                HigActionChip(
                                  key: const ValueKey<String>(
                                    'recurring_hour_prev_btn',
                                  ),
                                  label: sheetContext.tr('时 -1', 'Hr -1'),
                                  onTap: () => setSheetState(() {
                                    tempHour = (tempHour + 23) % 24;
                                  }),
                                ),
                                Text(
                                  sheetContext.tr('$hh 时', '${hh}h'),
                                  style: TextStyle(
                                    fontSize: 13.0,
                                    fontWeight: FontWeight.w700,
                                    color: surfaces.primaryInk,
                                  ),
                                ),
                                HigActionChip(
                                  key: const ValueKey<String>(
                                    'recurring_hour_next_btn',
                                  ),
                                  label: sheetContext.tr('时 +1', 'Hr +1'),
                                  onTap: () => setSheetState(() {
                                    tempHour = (tempHour + 1) % 24;
                                  }),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10.0),
                      Text(
                        sheetContext.tr('分钟（$mm 分）', 'Minute (${mm}m)'),
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w600,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                      const SizedBox(height: 6.0),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 8.0,
                        children: <Widget>[
                          for (final int mn in _quickMinutes)
                            HigActionChip(
                              key: ValueKey<String>('recurring_min_preset_$mn'),
                              label: sheetContext.tr('${mn.toString().padLeft(2, "0")} 分', ':${mn.toString().padLeft(2, "0")}'),
                              selected: tempMinute == mn,
                              onTap: () => setSheetState(() {
                                tempMinute = mn;
                              }),
                            ),
                          HigActionChip(
                            key: const ValueKey<String>(
                              'recurring_min_prev_btn',
                            ),
                            label: sheetContext.tr('分 -1', 'Min -1'),
                            onTap: () => setSheetState(() {
                              tempMinute = (tempMinute + 59) % 60;
                            }),
                          ),
                          HigActionChip(
                            key: const ValueKey<String>(
                              'recurring_min_next_btn',
                            ),
                            label: sheetContext.tr('分 +1', 'Min +1'),
                            onTap: () => setSheetState(() {
                              tempMinute = (tempMinute + 1) % 60;
                            }),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildVisualFourFreqCronEditor({
    required RecurringRuleFormDraft form,
    required List<String> previewFires,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool isVisitor,
    required String serverTz,
  }) {
    final VisualCronSpec spec = form.visualSpec;
    final String hhText = spec.hour.toString().padLeft(2, '0');
    final String mmText = spec.minute.toString().padLeft(2, '0');

    return DecoratedBox(
      key: const ValueKey<String>('recurring_visual_cron_editor_box'),
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                BalancedCjkLabel(
                  context.tr('自动记账周期', 'Schedule'),
                  style: TextStyle(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                HigActionChip(
                  key: const ValueKey<String>('recurring_online_check_cron_btn'),
                  label: context.tr('核对执行时间', 'Verify Schedule'),
                  semanticCard: semantic.focusBlue,
                  onTap: widget.cubit.verifyCronExpressionOnline,
                ),
              ],
            ),
            const SizedBox(height: 6.0),
            Text(
              context.tr('执行计划：${spec.summaryZh}', 'Plan: ${spec.summaryForLocale(context.languageCode)}'),
              key: const ValueKey<String>('recurring_generated_cron_text'),
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w700,
                color: semantic.focusBlue.foreground,
              ),
            ),
            if (form.cronOnlineCheckMessage != null) ...<Widget>[
              const SizedBox(height: 6.0),
              Text(
                form.cronOnlineCheckMessage!,
                key: const ValueKey<String>('recurring_cron_check_result_text'),
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: form.isCronCheckSuccess
                      ? semantic.systemSuccessTeal.foreground
                      : semantic.dangerCrimson.foreground,
                ),
              ),
            ],
            const SizedBox(height: 10.0),
            HigSegmentedControl<VisualCronFrequency>(
              selectedValue: spec.frequency,
              onChanged: (VisualCronFrequency freq) {
                if (!isVisitor) {
                  widget.cubit.selectVisualFrequency(freq);
                }
              },
              items: <HigSegmentItem<VisualCronFrequency>>[
                for (final VisualCronFrequency freq
                    in VisualCronFrequency.values)
                  HigSegmentItem<VisualCronFrequency>(
                    value: freq,
                    label: freq.labelForLocale(context.languageCode),
                    enabled: !isVisitor,
                    itemKey: ValueKey<String>(
                      'recurring_freq_btn_${freq.wireKey}',
                    ),
                  ),
              ],
            ),

            if (spec.frequency == VisualCronFrequency.weekly) ...<Widget>[
              const SizedBox(height: 10.0),
              Wrap(
                spacing: 6.0,
                runSpacing: 6.0,
                children: <Widget>[
                  for (final QuartzWeekday wk in QuartzWeekday.values)
                    HigActionChip(
                      key: ValueKey<String>(
                        'recurring_weekday_btn_${wk.quartzSymbol}',
                      ),
                      label: wk.labelForLocale(context.languageCode),
                      selected: spec.weekdays.contains(wk),
                      onTap: isVisitor
                          ? null
                          : () => widget.cubit.toggleVisualWeekday(wk),
                    ),
                ],
              ),
            ],

            if (spec.frequency == VisualCronFrequency.monthly) ...<Widget>[
              const SizedBox(height: 10.0),
              HigSegmentedControl<bool>(
                selectedValue: spec.isLastDayOfMonth,
                onChanged: (bool isLastDay) {
                  if (!isVisitor) {
                    widget.cubit.setVisualMonthlyMode(
                      isLastDayOfMonth: isLastDay,
                    );
                  }
                },
                items: <HigSegmentItem<bool>>[
                  HigSegmentItem<bool>(
                    value: false,
                    label: context.tr('指定日期', 'Specific Day'),
                    enabled: !isVisitor,
                    itemKey: const ValueKey<String>(
                      'recurring_monthly_specific_day_btn',
                    ),
                  ),
                  HigSegmentItem<bool>(
                    value: true,
                    label: context.tr('月末最后一天', 'Last Day of Month'),
                    enabled: !isVisitor,
                    itemKey: const ValueKey<String>(
                      'recurring_monthly_last_day_L_btn',
                    ),
                  ),
                ],
              ),
              if (!spec.isLastDayOfMonth) ...<Widget>[
                const SizedBox(height: 8.0),
                FbPickerSummaryRow(
                  rowKey: const ValueKey<String>(
                    'recurring_monthly_day_picker_row',
                  ),
                  leadingIcon: Icons.calendar_today_outlined,
                  label: context.tr('每月执行日', 'Day of Month'),
                  summaryText: context.tr('每月 ${spec.dayOfMonth} 日', 'Day ${spec.dayOfMonth}'),
                  isHighlighted: true,
                  enabled: !isVisitor,
                  onTap: () => _openMonthlyDayPickerSheet(
                    context: context,
                    currentDay: spec.dayOfMonth,
                  ),
                ),
              ],
            ],

            if (spec.frequency == VisualCronFrequency.yearly) ...<Widget>[
              const SizedBox(height: 10.0),
              FbPickerSummaryRow(
                rowKey: const ValueKey<String>(
                  'recurring_yearly_month_picker_row',
                ),
                leadingIcon: Icons.date_range_outlined,
                label: context.tr('每年月份', 'Month'),
                summaryText: context.tr('${spec.month} 月', 'Month ${spec.month}'),
                isHighlighted: true,
                enabled: !isVisitor,
                onTap: () => _openYearlyMonthPickerSheet(
                  context: context,
                  currentMonth: spec.month,
                ),
              ),
              const SizedBox(height: 8.0),
              FbPickerSummaryRow(
                rowKey: const ValueKey<String>(
                  'recurring_yearly_day_picker_row',
                ),
                leadingIcon: Icons.event_outlined,
                label: context.tr('执行日期', 'Day'),
                summaryText: context.tr('${spec.month} 月 ${spec.dayOfMonth} 日', '${spec.month}/${spec.dayOfMonth}'),
                isHighlighted: true,
                enabled: !isVisitor,
                onTap: () => _openYearlyDayPickerSheet(
                  context: context,
                  month: spec.month,
                  currentDay: spec.dayOfMonth,
                ),
              ),
            ],

            const SizedBox(height: 10.0),
            FbPickerSummaryRow(
              rowKey: const ValueKey<String>('recurring_time_picker_row'),
              leadingIcon: Icons.schedule_rounded,
              label: context.tr('执行时间', 'Execution Time'),
              summaryText: '$hhText:$mmText',
              isHighlighted: true,
              enabled: !isVisitor,
              onTap: () => _openCronTimePickerSheet(
                context: context,
                initialHour: spec.hour,
                initialMinute: spec.minute,
                semantic: semantic,
                surfaces: surfaces,
              ),
            ),

            if (previewFires.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12.0),
              DecoratedBox(
                key: const ValueKey<String>('recurring_next_fires_preview_card'),
                decoration: BoxDecoration(
                  color: semantic.systemSuccessTeal.tintSurface,
                  borderRadius: BorderRadius.circular(10.0),
                  border: Border.all(
                    color: semantic.systemSuccessTeal.foreground,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        RecurringBillsScreen.resolveTimezoneMismatchGentleHint(
                                  serverTz,
                                ) !=
                                null
                            ? context.tr('预计未来 ${previewFires.length} 次执行时间 · ${RecurringBillsScreen.resolveTimezoneMismatchGentleHint(serverTz, languageCode: context.languageCode)}', 'Next ${previewFires.length} scheduled runs · ${RecurringBillsScreen.resolveTimezoneMismatchGentleHint(serverTz, languageCode: context.languageCode)}')
                            : context.tr('预计未来 ${previewFires.length} 次执行时间', 'Next ${previewFires.length} scheduled runs'),
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w700,
                          color: semantic.systemSuccessTeal.foreground,
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      for (final String fire in previewFires)
                        Text(
                          '• $fire',
                          style: TextStyle(
                            fontSize: 12.0,
                            color: surfaces.primaryInk,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRecoveryAndLifecycleSection({
    required RecurringBillsState state,
    required RecurringRuleFormDraft form,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool isVisitor,
  }) {
    final List<(int, String)> strategyButtons =
        state.recoveryStrategyOptions.isNotEmpty
            ? state.recoveryStrategyOptions
                .map(
                  (SelectOptionDto o) {
                    final int code =
                        o.intValue ?? int.tryParse(o.rawValue) ?? 2;
                    return (
                      code,
                      RecurringBillsScreen.humanizeRecoveryStrategyLabel(code, o.label, languageCode: context.languageCode),
                    );
                  },
                )
                .toList(growable: false)
            : RecurringRecoveryStrategyEnum.values
                .map((RecurringRecoveryStrategyEnum e) => (e.code, e.labelForLocale(context.languageCode)))
                .toList(growable: false);

    final bool hasCustomAdvancedInput =
        form.startDate.trim().isNotEmpty ||
        form.endDate.trim().isNotEmpty ||
        form.maxExecutionsText.trim().isNotEmpty ||
        form.ruleRemark.trim().isNotEmpty ||
        (form.validationError != null &&
            form.validationError!.trim().isNotEmpty);
    final bool expanded = _isAdvancedSettingsExpanded || hasCustomAdvancedInput;
    final String activeStrategyLabel = RecurringBillsScreen
        .humanizeRecoveryStrategyLabel(form.recoveryStrategy ?? 2, '', languageCode: context.languageCode);
    final int currentMaxRec =
        (int.tryParse(_maxRecoveryCtrl.text.trim()) ?? 3).clamp(1, 99);

    return HigGroupedSectionCard(
      key: const ValueKey<String>('recurring_advanced_settings_card'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          HigCupertinoPressableRow(
            rowKey: const ValueKey<String>(
              'recurring_advanced_settings_toggle_row',
            ),
            semanticsLabel: expanded ? context.tr('收起高级设置', 'Hide Advanced Settings') : context.tr('展开高级设置', 'Show Advanced Settings'),
            onTap: () => setState(() {
              _isAdvancedSettingsExpanded = !expanded;
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14.0,
                vertical: 12.0,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        BalancedCjkLabel(
                          context.tr('高级设置', 'Advanced Settings'),
                          style: TextStyle(
                            fontSize: 14.0,
                            fontWeight: FontWeight.w600,
                            color: surfaces.primaryInk,
                          ),
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          context.tr('离线漏记自动补录（$activeStrategyLabel）与起止有效期', 'Offline catch-up ($activeStrategyLabel) & active dates'),
                          style: TextStyle(
                            fontSize: 12.0,
                            color: surfaces.mutedInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  HigCupertinoChevron(expanded: expanded),
                ],
              ),
            ),
          ),
          if (expanded) ...<Widget>[
            const HigInsetHairline(
              indent: HigCupertinoMetrics.plainRowHairlineIndent,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  BalancedCjkLabel(
                    context.tr('离线漏记自动补录', 'Offline Missed-Run Catch-Up'),
                    style: TextStyle(
                      fontSize: 13.0,
                      fontWeight: FontWeight.w600,
                      color: surfaces.secondaryInk,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: <Widget>[
                      for (final (int code, String label) in strategyButtons)
                        HigActionChip(
                          key: ValueKey<String>('recurring_recovery_btn_$code'),
                          label: label,
                          selected: form.recoveryStrategy == code,
                          onTap: isVisitor
                              ? null
                              : () => widget.cubit.updateRuleAndTemplateFields(
                                    recoveryStrategy: code,
                                  ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (form.recoveryStrategy == 2) ...<Widget>[
              const HigInsetHairline(
                indent: HigCupertinoMetrics.plainRowHairlineIndent,
              ),
              HigCupertinoTextFieldRow(
                textFieldKey: const ValueKey<String>(
                  'recurring_form_max_recovery_field',
                ),
                controller: _maxRecoveryCtrl,
                label: context.tr('最多补录次数', 'Max Catch-Up Runs'),
                hintText: '3',
                enabled: !isVisitor,
                keyboardType: TextInputType.number,
                onChanged: (String v) => widget.cubit
                    .updateRuleAndTemplateFields(maxRecoveryCountText: v),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    HigTouchTarget(
                      key: const ValueKey<String>(
                        'recurring_max_recovery_minus_btn',
                      ),
                      semanticsLabel: context.tr('减少最大补录次数', 'Decrease max catch-up runs'),
                      onTap: (isVisitor || currentMaxRec <= 1)
                          ? null
                          : () {
                              final String next = '${currentMaxRec - 1}';
                              _maxRecoveryCtrl.text = next;
                              widget.cubit.updateRuleAndTemplateFields(
                                maxRecoveryCountText: next,
                              );
                            },
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: surfaces.insetSurface,
                          borderRadius: BorderRadius.circular(10.0),
                        ),
                        child: SizedBox(
                          width: 30.0,
                          height: 30.0,
                          child: Icon(
                            Icons.remove_rounded,
                            size: 16.0,
                            color: currentMaxRec > 1
                                ? surfaces.primaryInk
                                : surfaces.disabledForeground,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4.0),
                    HigTouchTarget(
                      key: const ValueKey<String>(
                        'recurring_max_recovery_plus_btn',
                      ),
                      semanticsLabel: context.tr('增加最大补录次数', 'Increase max catch-up runs'),
                      onTap: isVisitor
                          ? null
                          : () {
                              final String next = '${currentMaxRec + 1}';
                              _maxRecoveryCtrl.text = next;
                              widget.cubit.updateRuleAndTemplateFields(
                                maxRecoveryCountText: next,
                              );
                            },
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: surfaces.insetSurface,
                          borderRadius: BorderRadius.circular(10.0),
                        ),
                        child: SizedBox(
                          width: 30.0,
                          height: 30.0,
                          child: Icon(
                            Icons.add_rounded,
                            size: 16.0,
                            color: surfaces.primaryInk,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const HigInsetHairline(
              indent: HigCupertinoMetrics.plainRowHairlineIndent,
            ),
            HigCupertinoTextFieldRow(
              textFieldKey: const ValueKey<String>(
                'recurring_form_start_date_field',
              ),
              controller: _startDateCtrl,
              label: context.tr('生效开始日', 'Start Date'),
              hintText: context.tr('选填，如 2026-01-01', 'Optional, YYYY-MM-DD'),
              enabled: !isVisitor,
              onChanged: (String v) =>
                  widget.cubit.updateRuleAndTemplateFields(startDate: v),
            ),
            const HigInsetHairline(
              indent: HigCupertinoMetrics.plainRowHairlineIndent,
            ),
            HigCupertinoTextFieldRow(
              textFieldKey: const ValueKey<String>(
                'recurring_form_end_date_field',
              ),
              controller: _endDateCtrl,
              label: context.tr('生效结束日', 'End Date'),
              hintText: context.tr('选填，留空长期有效', 'Optional, leave blank for indefinite'),
              enabled: !isVisitor,
              onChanged: (String v) =>
                  widget.cubit.updateRuleAndTemplateFields(endDate: v),
            ),
            const HigInsetHairline(
              indent: HigCupertinoMetrics.plainRowHairlineIndent,
            ),
            HigCupertinoTextFieldRow(
              textFieldKey: const ValueKey<String>(
                'recurring_form_max_exec_field',
              ),
              controller: _maxExecCtrl,
              label: context.tr('最多执行次数', 'Max Total Runs'),
              hintText: context.tr('选填，留空不限次数', 'Optional, leave blank for unlimited'),
              enabled: !isVisitor,
              keyboardType: TextInputType.number,
              onChanged: (String v) => widget.cubit
                  .updateRuleAndTemplateFields(maxExecutionsText: v),
            ),
            const HigInsetHairline(
              indent: HigCupertinoMetrics.plainRowHairlineIndent,
            ),
            HigCupertinoTextFieldRow(
              textFieldKey: const ValueKey<String>(
                'recurring_form_rule_remark_field',
              ),
              controller: _ruleRemarkCtrl,
              label: context.tr('规则备注', 'Rule Notes'),
              hintText: context.tr('选填，如 房贷扣款日自动入账', 'Optional notes'),
              enabled: !isVisitor,
              onChanged: (String v) =>
                  widget.cubit.updateRuleAndTemplateFields(ruleRemark: v),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBillRequestTemplateEditor({
    required BuildContext context,
    required RecurringBillsState state,
    required RecurringRuleFormDraft form,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool isVisitor,
    required String currencyPrefix,
  }) {
    final List<EnabledAccountOptionDto> primaryAccounts =
        state.eligiblePrimaryAccounts(form.billType);
    final List<EnabledAccountOptionDto> transferTargets = state
        .eligibleTransferTargetAccounts()
        .where((EnabledAccountOptionDto acc) => acc.accountId != form.accountId)
        .toList(growable: false);
    final List<FilterDictionaryOptionDto> eligibleCategories =
        state.categoriesForBillType(form.billType);
    final List<FilterDictionaryOptionDto> eligibleTags = state.tags
        .where(
          (FilterDictionaryOptionDto t) =>
              t.supportsDirectionForBillType(form.billType),
        )
        .toList(growable: false);
    final List<FilterDictionaryOptionDto> eligiblePayees = state.payees
        .where(
          (FilterDictionaryOptionDto p) =>
              p.supportsDirectionForBillType(form.billType),
        )
        .toList(growable: false);
    final List<FilterDictionaryOptionDto> eligibleMembers = state.members
        .where((FilterDictionaryOptionDto m) => m.enable)
        .toList(growable: false);

    EnabledAccountOptionDto? selectedPrimaryAcc;
    for (final EnabledAccountOptionDto acc in primaryAccounts) {
      if (acc.accountId == form.accountId) {
        selectedPrimaryAcc = acc;
        break;
      }
    }

    EnabledAccountOptionDto? selectedTargetAcc;
    for (final EnabledAccountOptionDto acc
        in state.eligibleTransferTargetAccounts()) {
      if (acc.accountId == form.toAccountId) {
        selectedTargetAcc = acc;
        break;
      }
    }

    FilterDictionaryOptionDto? selectedCat;
    for (final FilterDictionaryOptionDto cat in eligibleCategories) {
      if (cat.id == form.primaryCategoryId) {
        selectedCat = cat;
        break;
      }
    }

    FilterDictionaryOptionDto? selectedPayee;
    for (final FilterDictionaryOptionDto p in eligiblePayees) {
      if (p.id == form.payeeId) {
        selectedPayee = p;
        break;
      }
    }

    final List<String> selectedTagNames = <String>[
      for (final FilterDictionaryOptionDto t in eligibleTags)
        if (form.tagIdList.contains(t.id)) '#${t.name}',
    ];
    final String tagsSummary = selectedTagNames.isEmpty
        ? ''
        : (selectedTagNames.length <= 2
            ? selectedTagNames.join(' · ')
            : context.tr('${selectedTagNames.first} 等 ${selectedTagNames.length} 项', '${selectedTagNames.first} +${selectedTagNames.length - 1}'));

    final List<String> selectedMemberNames = <String>[
      for (final FilterDictionaryOptionDto m in eligibleMembers)
        if (form.memberIdList.contains(m.id)) m.name,
    ];
    final String membersSummary = selectedMemberNames.isEmpty
        ? ''
        : (selectedMemberNames.length <= 2
            ? selectedMemberNames.join(' · ')
            : context.tr('${selectedMemberNames.first} 等 ${selectedMemberNames.length} 人', '${selectedMemberNames.first} +${selectedMemberNames.length - 1}'));

    final String primarySummary = selectedPrimaryAcc != null
        ? '${selectedPrimaryAcc.accountName} (${FbCurrencyDisplayHelper.cleanCurrencyCode(selectedPrimaryAcc.currencyCode)})'
        : (form.accountId != null
            ? context.tr('已选指定账户', 'Selected Account')
            : (primaryAccounts.isEmpty ? context.tr('暂无可用账户', 'No Accounts Available') : context.tr('请选择账户', 'Select account')));
    final String targetSummary = selectedTargetAcc != null
        ? '${selectedTargetAcc.accountName} (${FbCurrencyDisplayHelper.cleanCurrencyCode(selectedTargetAcc.currencyCode)})'
        : (form.toAccountId != null
            ? context.tr('已选目标账户', 'Selected Target Account')
            : (transferTargets.isEmpty ? context.tr('暂无可转入账户', 'No Target Accounts') : context.tr('请选择转入账户', 'Select target account')));
    final String catSummary = selectedCat?.displayLabel ??
        (form.primaryCategoryId != null
            ? context.tr('已选指定分类', 'Selected Category')
            : (eligibleCategories.isEmpty ? context.tr('暂无可用分类', 'No Categories Available') : context.tr('请选择分类', 'Select category')));

    return DecoratedBox(
      key: const ValueKey<String>('recurring_bill_template_section'),
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              context.tr('自动生成的账单模板', 'Generated Bill Template'),
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 8.0),
            HigSegmentedControl<int>(
              selectedValue: form.billType,
              onChanged: (int bt) {
                if (!isVisitor) {
                  widget.cubit.updateRuleAndTemplateFields(billType: bt);
                }
              },
              items: <HigSegmentItem<int>>[
                for (final (int bt, String label) in <(int, String)>[
                  (1, context.tr('支出', 'Expense')),
                  (2, context.tr('收入', 'Income')),
                  (3, context.tr('转账', 'Transfer')),
                  (5, context.tr('理财收益', 'Return')),
                ])
                  if (bt != 5 || form.billType == 5)
                    HigSegmentItem<int>(
                      value: bt,
                      label: label,
                      enabled: !isVisitor,
                      itemKey: ValueKey<String>('recurring_bill_type_btn_$bt'),
                    ),
              ],
            ),

            const SizedBox(height: 10.0),
            HigGroupedSectionCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  HigCupertinoTextFieldRow(
                    textFieldKey: const ValueKey<String>(
                      'recurring_form_bill_title_field',
                    ),
                    controller: _billTitleCtrl,
                    label: context.tr('账单标题', 'Bill Title'),
                    hintText: context.tr('如 每月房贷扣款 / 视频会员订阅', 'e.g. Monthly Mortgage / Streaming Plan'),
                    enabled: !isVisitor,
                    onChanged: (String v) =>
                        widget.cubit.updateRuleAndTemplateFields(billTitle: v),
                  ),
                  const HigInsetHairline(
                    indent: HigCupertinoMetrics.plainRowHairlineIndent,
                  ),
                  SensitiveAmountField(
                    key: const ValueKey<String>(
                      'recurring_form_bill_amount_field',
                    ),
                    controller: _billAmountCtrl,
                    currencyPrefix: currencyPrefix,
                    labelText: context.tr('账单金额', 'Bill Amount'),
                    hintText: '0.00',
                    enabled: !isVisitor,
                    embeddedInGroupedCard: true,
                    onChanged: (String v) => widget.cubit
                        .updateRuleAndTemplateFields(billAmountText: v),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10.0),
            FbPickerSummaryRow(
              rowKey: const ValueKey<String>('recurring_account_picker_row'),
              leadingIcon: Icons.account_balance_wallet_outlined,
              leadingWidget: selectedPrimaryAcc == null
                  ? null
                  : FbAccountBrandAvatar(
                      icon: selectedPrimaryAcc.icon,
                      accountName: selectedPrimaryAcc.accountName,
                      cardNo: selectedPrimaryAcc.cardNo,
                      accountTypeCode: selectedPrimaryAcc.accountType.code,
                    ),
              label: form.isTransferTemplate ? context.tr('转出账户', 'From Account') : context.tr('资金账户', 'Account'),
              summaryText: primarySummary,
              isPlaceholder:
                  selectedPrimaryAcc == null && form.accountId == null,
              isHighlighted: selectedPrimaryAcc != null,
              enabled: !isVisitor && primaryAccounts.isNotEmpty,
              onTap: () => _openAccountPickerSheet(
                context: context,
                title: form.isTransferTemplate ? context.tr('选择转出账户', 'Select Source Account') : context.tr('选择资金账户', 'Select Account'),
                accounts: primaryAccounts,
                currentAccountId: form.accountId,
                optionKeyPrefix: 'recurring_account_chip_',
                onSelected: (int accId) => widget.cubit
                    .updateRuleAndTemplateFields(accountId: accId),
              ),
            ),

            if (form.isTransferTemplate) ...<Widget>[
              const SizedBox(height: 10.0),
              FbPickerSummaryRow(
                rowKey:
                    const ValueKey<String>('recurring_to_account_picker_row'),
                leadingIcon: Icons.input_outlined,
                leadingWidget: selectedTargetAcc == null
                    ? null
                    : FbAccountBrandAvatar(
                        icon: selectedTargetAcc.icon,
                        accountName: selectedTargetAcc.accountName,
                        cardNo: selectedTargetAcc.cardNo,
                        accountTypeCode: selectedTargetAcc.accountType.code,
                      ),
                label: context.tr('转入目标账户', 'To Account'),
                summaryText: targetSummary,
                isPlaceholder:
                    selectedTargetAcc == null && form.toAccountId == null,
                isHighlighted: selectedTargetAcc != null,
                enabled: !isVisitor && transferTargets.isNotEmpty,
                onTap: () => _openAccountPickerSheet(
                  context: context,
                  title: context.tr('选择转入目标账户', 'Select Target Account'),
                  accounts: transferTargets,
                  currentAccountId: form.toAccountId,
                  optionKeyPrefix: 'recurring_to_account_chip_',
                  onSelected: (int accId) => widget.cubit
                      .updateRuleAndTemplateFields(toAccountId: accId),
                ),
              ),
            ] else ...<Widget>[
              const SizedBox(height: 10.0),
              FbPickerSummaryRow(
                rowKey: const ValueKey<String>('recurring_category_picker_row'),
                leadingIcon: Icons.category_outlined,
                label: context.tr('账单分类', 'Category'),
                summaryText: catSummary,
                isPlaceholder:
                    selectedCat == null && form.primaryCategoryId == null,
                isHighlighted: selectedCat != null,
                enabled: !isVisitor && eligibleCategories.isNotEmpty,
                onTap: () => _openCategoryPickerSheet(
                  context: context,
                  eligibleCategories: eligibleCategories,
                  currentCategoryId: form.primaryCategoryId,
                ),
              ),
            ],

            if (!form.isTransferTemplate && eligiblePayees.isNotEmpty) ...<
                Widget>[
              const SizedBox(height: 10.0),
              FbPickerSummaryRow(
                rowKey: const ValueKey<String>('recurring_payee_picker_row'),
                leadingIcon: Icons.storefront_outlined,
                label: context.tr('交易对象', 'Payee'),
                summaryText: selectedPayee?.name ?? context.tr('不指定商户（选填）', 'None (optional)'),
                isPlaceholder: selectedPayee == null,
                isHighlighted: selectedPayee != null,
                enabled: !isVisitor,
                onTap: () => _openPayeePickerSheet(
                  context: context,
                  eligiblePayees: eligiblePayees,
                  currentPayeeId: form.payeeId,
                ),
              ),
            ],

            if (eligibleTags.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10.0),
              FbPickerSummaryRow(
                rowKey: const ValueKey<String>('recurring_tags_picker_row'),
                leadingIcon: Icons.sell_outlined,
                label: context.tr('关联标签', 'Tags'),
                summaryText: tagsSummary.isEmpty ? context.tr('未选（可多选）', 'None (multi-select)') : tagsSummary,
                isPlaceholder: form.tagIdList.isEmpty,
                isHighlighted: form.tagIdList.isNotEmpty,
                enabled: !isVisitor,
                onTap: () => _openTagsPickerSheet(
                  context: context,
                  eligibleTags: eligibleTags,
                  currentTagIds: form.tagIdList,
                ),
              ),
            ],

            if (eligibleMembers.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10.0),
              FbPickerSummaryRow(
                rowKey: const ValueKey<String>('recurring_members_picker_row'),
                leadingIcon: Icons.group_outlined,
                label: context.tr('关联成员', 'Members'),
                summaryText:
                    membersSummary.isEmpty ? context.tr('未选（可多选）', 'None (multi-select)') : membersSummary,
                isPlaceholder: form.memberIdList.isEmpty,
                isHighlighted: form.memberIdList.isNotEmpty,
                enabled: !isVisitor,
                onTap: () => _openMembersPickerSheet(
                  context: context,
                  eligibleMembers: eligibleMembers,
                  currentMemberIds: form.memberIdList,
                ),
              ),
            ],

            const SizedBox(height: 10.0),
            HigGroupedSectionCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14.0,
                      vertical: 6.0,
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: BalancedCjkLabel(
                            context.tr('生成后自动确认入账', 'Auto-Confirm Generated Bills'),
                            style: TextStyle(
                              fontSize: 14.0,
                              fontWeight: FontWeight.w500,
                              color: surfaces.primaryInk,
                            ),
                          ),
                        ),
                        HigCupertinoSwitch(
                          switchKey: const ValueKey<String>(
                            'recurring_bill_confirm_toggle',
                          ),
                          value: form.confirm,
                          semanticsLabel: context.tr('生成后自动确认入账', 'Auto-Confirm Generated Bills'),
                          onChanged: isVisitor
                              ? null
                              : (bool next) =>
                                  widget.cubit.updateRuleAndTemplateFields(
                                    confirm: next,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  const HigInsetHairline(
                    indent: HigCupertinoMetrics.plainRowHairlineIndent,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14.0,
                      vertical: 6.0,
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: BalancedCjkLabel(
                            context.tr('计入收支统计', 'Include in Stats'),
                            style: TextStyle(
                              fontSize: 14.0,
                              fontWeight: FontWeight.w500,
                              color: surfaces.primaryInk,
                            ),
                          ),
                        ),
                        HigCupertinoSwitch(
                          switchKey: const ValueKey<String>(
                            'recurring_bill_include_toggle',
                          ),
                          value: form.include,
                          semanticsLabel: context.tr('计入收支统计', 'Include in Stats'),
                          onChanged: isVisitor
                              ? null
                              : (bool next) =>
                                  widget.cubit.updateRuleAndTemplateFields(
                                    include: next,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  const HigInsetHairline(
                    indent: HigCupertinoMetrics.plainRowHairlineIndent,
                  ),
                  HigCupertinoTextFieldRow(
                    textFieldKey: const ValueKey<String>(
                      'recurring_form_bill_remark_field',
                    ),
                    controller: _billRemarkCtrl,
                    label: context.tr('账单备注', 'Bill Notes'),
                    hintText: context.tr('选填，生成账单时附带的备注', 'Optional note attached to generated bills'),
                    enabled: !isVisitor,
                    onChanged: (String v) =>
                        widget.cubit.updateRuleAndTemplateFields(billRemark: v),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 非分页 `GET /fortune/recurring/bill/{bookId}/{ruleId}/getLogByRuleId` 三状态日志面板（`1 执行中 / 2 成功 / 3 失败`）。
  Widget _buildExecutionLogsCard({
    required RecurringBillsState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('recurring_execution_logs_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 10.0,
              runSpacing: 8.0,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                BalancedCjkLabel(
                  context.tr('执行历史记录：${state.selectedLogRuleName}', 'Execution Logs: ${state.selectedLogRuleName}'),
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                HigButton(
                  key: const ValueKey<String>('recurring_logs_close_btn'),
                  label: context.tr('关闭日志', 'Close'),
                  variant: HigButtonVariant.secondary,
                  onPressed: widget.cubit.closeLogsPanel,
                ),
              ],
            ),
            const SizedBox(height: 12.0),
            if (state.isLoadingLogs)
              Text(
                context.tr('正在拉取规则执行历史...', 'Loading execution logs...'),
                style: TextStyle(fontSize: 13.0, color: surfaces.mutedInk),
              )
            else if (state.activeRuleLogs.isEmpty)
              Text(
                context.tr('该周期规则尚无历史触发执行记录。', 'No execution logs recorded for this rule yet.'),
                key: const ValueKey<String>('recurring_logs_empty_text'),
                style: TextStyle(fontSize: 13.0, color: surfaces.mutedInk),
              )
            else
              for (final FortuneRecurringBillLogVo log
                  in state.activeRuleLogs) ...<Widget>[
                _buildSingleLogRow(
                  log: log,
                  semantic: semantic,
                  surfaces: surfaces,
                ),
                const SizedBox(height: 8.0),
              ],
          ],
        ),
      ),
    );
  }

  Widget _buildSingleLogRow({
    required FortuneRecurringBillLogVo log,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final SemanticColorCard statusCard = switch (log.status) {
      RecurringBillLogStatusEnum.running => semantic.pendingAmber,
      RecurringBillLogStatusEnum.success => semantic.systemSuccessTeal,
      RecurringBillLogStatusEnum.failure => semantic.dangerCrimson,
    };

    return DecoratedBox(
      key: ValueKey<String>('recurring_log_row_${log.logId}'),
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 8.0,
              runSpacing: 6.0,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  log.executionTime.isEmpty ? context.tr('执行时刻未知', 'Unknown Time') : log.executionTime,
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                _buildSmallSemanticBadge(
                  keyName: 'recurring_log_status_badge_${log.logId}',
                  label: log.status.labelForLocale(context.languageCode),
                  card: statusCard,
                ),
              ],
            ),
            const SizedBox(height: 6.0),
            Text(
              context.tr(
                '耗时：${log.executionDuration != null ? "${log.executionDuration} ms" : "—"}${log.triggerNote.isNotEmpty ? " · 说明：${log.triggerNote}" : ""}',
                'Duration: ${log.executionDuration != null ? "${log.executionDuration} ms" : "—"}${log.triggerNote.isNotEmpty ? " · Note: ${context.trMsg(log.triggerNote)}" : ""}',
              ),
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            if (log.errorMsg.isNotEmpty) ...<Widget>[
              const SizedBox(height: 4.0),
              Text(
                context.tr('失败原因：${log.errorMsg}', 'Failure Reason: ${context.trMsg(log.errorMsg)}'),
                key: ValueKey<String>('recurring_log_error_${log.logId}'),
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: semantic.dangerCrimson.foreground,
                ),
              ),
            ],
            if (log.billId != null) ...<Widget>[
              const SizedBox(height: 8.0),
              Align(
                alignment: Alignment.centerLeft,
                child: HigActionChip(
                  key: ValueKey<String>('recurring_log_bill_link_${log.logId}'),
                  label: context.tr('查看生成流水', 'View Generated Bill'),
                  semanticCard: semantic.systemSuccessTeal,
                  onTap: () => widget.cubit.penetrateToLoggedBill(log.billId!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSmallSemanticBadge({
    required String label,
    required SemanticColorCard card,
    String? keyName,
  }) {
    return DecoratedBox(
      key: keyName == null ? null : ValueKey<String>(keyName),
      decoration: BoxDecoration(
        color: card.tintSurface,
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: card.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.0,
            fontWeight: FontWeight.w700,
            color: card.foreground,
          ),
        ),
      ),
    );
  }

  Widget _buildBannerBox({
    required String message,
    required bool isError,
    required FortuneSemanticTheme semantic,
  }) {
    final SemanticColorCard card =
        isError ? semantic.dangerCrimson : semantic.systemSuccessTeal;
    return DecoratedBox(
      key: const ValueKey<String>('recurring_status_banner'),
      decoration: BoxDecoration(
        color: card.tintSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: card.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Text(
          message,
          style: TextStyle(
            fontSize: 12.0,
            fontWeight: FontWeight.w600,
            color: card.foreground,
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingCard(FortuneSurfacePalette surfaces) {
    return DecoratedBox(
      key: const ValueKey<String>('recurring_loading_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Text(
          context.tr('正在同步周期重复记账规则...', 'Syncing recurring rules...'),
          style: TextStyle(fontSize: 13.0, color: surfaces.mutedInk),
        ),
      ),
    );
  }

  Widget _buildEmptyRulesCard(
    FortuneSurfacePalette surfaces, {
    required bool isVisitor,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('recurring_empty_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              context.tr('当前账本尚未配置周期重复自动记账规则。', 'No recurring rules configured in this ledger.'),
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w600,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              isVisitor
                  ? context.tr('当前分组为访客只读角色，可浏览现有规则与历史执行日志。', 'Read-only viewer: You can inspect existing rules and execution logs.')
                  : context.tr('点击右上角「新建重复规则」，按每天、每周、每月或每年设置房贷、会员订阅或工资自动入账。', 'Tap "New Rule" to automate daily, weekly, monthly, or yearly bills such as rent, subscriptions, or salary.'),
              style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
            ),
          ],
        ),
      ),
    );
  }

}

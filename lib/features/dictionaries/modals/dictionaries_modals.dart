import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 专属业务弹窗 `#9 dict_form`（分类、标签、交易对象与账本成员新建/编辑表单 · 对齐《卷 B-02 §4.2 & §6.4 #9》与 `UI-P2`）。
///
/// 【工程约束 / 防误报】
/// 1. 顶级根节点提交给后端的 `parentId` 恒为 `-1`（`kDictionaryRootParentId`），绝不传 `0` 或 `null`；
///    但面向用户的展示文案统一采用自然语义「无（作为一级分类）」/「无（作为一级标签）」，彻底屏蔽 `(-1)` 与 `L1/L2` 黑话；
/// 2. 父节点选择器采用按需展开的 `FbHierarchicalPickerSheet`，仅收录满足 `depth + 1 + subtreeRelDepth <= 3` 的同类型一/二级节点，根绝产生第 4 级；
/// 3. 编辑模式全量预载并原样回传 `icon / sort / enable / remark / parentId / categoryType / 方向布尔值`，
///    确保仅修改名称绝不会将已配置的 `icon` 覆盖清空为 `null`；
/// 4. 每次唤起随 `openNonce` 创建全新空白控制器（新建态 100% 零历史残值；名称空白时提交按钮硬禁用）。
class DictFormModal extends StatefulWidget {
  const DictFormModal({
    required this.payload,
    super.key,
  });

  final DictFormModalPayload payload;

  /// 根据当前载荷动态生成自然中文弹窗标题（如「新建支出分类」「编辑标签」「新建交易对象」）。
  static String resolveNaturalModalTitle(
    DictFormModalPayload payload, {
    String languageCode = 'zh',
  }) {
    final bool isEn = languageCode.trim().toLowerCase().startsWith('en');
    final bool isEdit = payload.isEditMode;
    if (isEn) {
      final String action = isEdit ? 'Edit' : 'New';
      return switch (payload.domain) {
        DictionaryDomainKind.category =>
          '$action ${(payload.editingItem?.categoryType ?? payload.initialCategoryType) == CategoryTypeEnum.income ? "Income Category" : "Expense Category"}',
        DictionaryDomainKind.tag => '$action Tag',
        DictionaryDomainKind.payee => '$action Payee',
        DictionaryDomainKind.member => '$action Member',
      };
    }
    final String action = isEdit ? '编辑' : '新建';
    return switch (payload.domain) {
      DictionaryDomainKind.category =>
        '$action${(payload.editingItem?.categoryType ?? payload.initialCategoryType).labelZh}',
      DictionaryDomainKind.tag => '$action标签',
      DictionaryDomainKind.payee => '$action交易对象',
      DictionaryDomainKind.member => '$action成员',
    };
  }

  @override
  State<DictFormModal> createState() => _DictFormModalState();
}

class _DictFormModalState extends State<DictFormModal> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _iconCtrl;
  late final TextEditingController _sortCtrl;
  late final TextEditingController _remarkCtrl;

  late int _selectedParentId;
  late CategoryTypeEnum _selectedCategoryType;
  late bool _enable;
  late bool _canExpense;
  late bool _canIncome;
  late bool _canTransfer;
  bool _showAdvancedFields = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final DictionaryItemSnapshotDto? editing = widget.payload.editingItem;
    _nameCtrl = TextEditingController(text: editing?.name ?? '')
      ..addListener(_onFieldChanged);
    _iconCtrl = TextEditingController(text: editing?.icon ?? '')
      ..addListener(_onFieldChanged);
    _sortCtrl = TextEditingController(text: '${editing?.sort ?? 0}')
      ..addListener(_onFieldChanged);
    _remarkCtrl = TextEditingController(text: editing?.remark ?? '')
      ..addListener(_onFieldChanged);

    _selectedParentId = widget.payload.domain.isTreeStructured
        ? (editing?.parentId ?? widget.payload.initialParentId)
        : kDictionaryRootParentId;
    if (_selectedParentId == 0) {
      _selectedParentId = kDictionaryRootParentId;
    }

    _selectedCategoryType =
        editing?.categoryType ?? widget.payload.initialCategoryType;
    final ParentSelectorCandidateDto? selectedParent =
        _findParentCandidate(_selectedParentId);
    if (widget.payload.domain == DictionaryDomainKind.category &&
        selectedParent?.categoryType != null) {
      _selectedCategoryType = selectedParent!.categoryType!;
    }

    _enable = editing?.enable ?? true;
    _canExpense = editing?.canExpense ?? true;
    _canIncome = editing?.canIncome ?? true;
    _canTransfer = editing?.canTransfer ?? true;
    _showAdvancedFields = (editing?.remark.trim().isNotEmpty ?? false) ||
        ((editing?.sort ?? 0) != 0);
  }

  void _onFieldChanged() {
    if (mounted) {
      setState(() => _errorMessage = null);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _iconCtrl.dispose();
    _sortCtrl.dispose();
    _remarkCtrl.dispose();
    super.dispose();
  }

  String _shortNoun(BuildContext context) => switch (widget.payload.domain) {
        DictionaryDomainKind.category => context.tr('分类', 'Category'),
        DictionaryDomainKind.tag => context.tr('标签', 'Tag'),
        DictionaryDomainKind.payee => context.tr('交易对象', 'Payee'),
        DictionaryDomainKind.member => context.tr('成员', 'Member'),
      };

  String _rootParentSummaryLabel(BuildContext context) =>
      widget.payload.domain == DictionaryDomainKind.category
          ? context.tr('无（作为一级分类）', 'None (Top-Level Category)')
          : context.tr('无（作为一级标签）', 'None (Top-Level Tag)');

  ParentSelectorCandidateDto? _findParentCandidate(int parentId) {
    if (parentId == kDictionaryRootParentId) {
      return null;
    }
    for (final ParentSelectorCandidateDto c
        in widget.payload.parentCandidates) {
      if (c.nodeId == parentId) {
        return c;
      }
    }
    return null;
  }

  bool get _isCategoryTypeLocked {
    if (widget.payload.domain != DictionaryDomainKind.category) {
      return true;
    }
    if (widget.payload.lockCategoryType) {
      return true;
    }
    if (_selectedParentId != kDictionaryRootParentId) {
      return true;
    }
    if (widget.payload.editingItem?.hasChildren == true) {
      return true;
    }
    return false;
  }

  List<FbTreePickerNode<int>> _buildParentTreeNodes(
    List<ParentSelectorCandidateDto> candidates,
  ) {
    if (candidates.isEmpty) {
      return const <FbTreePickerNode<int>>[];
    }
    final Map<int, ParentSelectorCandidateDto> byId =
        <int, ParentSelectorCandidateDto>{
      for (final ParentSelectorCandidateDto c in candidates) c.nodeId: c,
    };
    final Map<int, List<ParentSelectorCandidateDto>> childrenByParent =
        <int, List<ParentSelectorCandidateDto>>{};
    final List<ParentSelectorCandidateDto> roots =
        <ParentSelectorCandidateDto>[];

    for (final ParentSelectorCandidateDto c in candidates) {
      if (c.parentId <= 0 || !byId.containsKey(c.parentId)) {
        roots.add(c);
      } else {
        (childrenByParent[c.parentId] ??= <ParentSelectorCandidateDto>[]).add(c);
      }
    }

    FbTreePickerNode<int> mapNode(ParentSelectorCandidateDto dto) {
      final List<ParentSelectorCandidateDto> childDtos =
          childrenByParent[dto.nodeId] ?? const <ParentSelectorCandidateDto>[];
      return FbTreePickerNode<int>(
        value: dto.nodeId,
        label: dto.name,
        nodeKey: ValueKey<String>('dict_form_parent_chip_${dto.nodeId}'),
        searchKeywords: <String>[
          if (dto.breadcrumbPath.isNotEmpty) dto.breadcrumbPath,
        ],
        children: childDtos.map(mapNode).toList(growable: false),
      );
    }

    return roots.map(mapNode).toList(growable: false);
  }

  Future<void> _openParentPickerSheet(
    BuildContext context,
    List<ParentSelectorCandidateDto> filteredCandidates,
  ) async {
    final DictionaryDomainKind domain = widget.payload.domain;
    final int? pickedParentId = await FbHierarchicalPickerSheet.showSingle<int>(
      context: context,
      title: context.tr(
        '选择所属上级${_shortNoun(context)}',
        'Select Parent ${_shortNoun(context)}',
      ),
      roots: _buildParentTreeNodes(filteredCandidates),
      initialSelectedValue: _selectedParentId,
      rootSentinelOption: FbPickerOption<int>(
        value: kDictionaryRootParentId,
        label: _rootParentSummaryLabel(context),
        optionKey: const ValueKey<String>('dict_form_parent_root_chip'),
      ),
      searchHintText: context.tr(
        '搜索上级${_shortNoun(context)}名称...',
        'Search parent ${_shortNoun(context).toLowerCase()}…',
      ),
      emptyResultText: context.tr(
        '暂无可选上级${_shortNoun(context)}',
        'No available parent ${_shortNoun(context).toLowerCase()}',
      ),
    );
    if (pickedParentId == null || !mounted) {
      return;
    }
    setState(() {
      _selectedParentId = pickedParentId;
      if (domain == DictionaryDomainKind.category &&
          pickedParentId != kDictionaryRootParentId) {
        final ParentSelectorCandidateDto? cand =
            _findParentCandidate(pickedParentId);
        if (cand?.categoryType != null) {
          _selectedCategoryType = cand!.categoryType!;
        }
      }
    });
  }

  Future<void> _handleSubmit(OrthogonalRbacAuthorizer authorizer) async {
    try {
      authorizer.requireBookActor(
        targetGroupRole: widget.payload.targetGroupRole,
      );
    } on RbacPermissionDeniedException catch (e) {
      setState(() => _errorMessage = e.message);
      return;
    }

    final String cleanName = _nameCtrl.text.trim();
    final String noun = _shortNoun(context);
    if (cleanName.isEmpty) {
      setState(
        () => _errorMessage =
            context.tr('请输入$noun名称', 'Please enter a ${noun.toLowerCase()} name'),
      );
      return;
    }
    if (cleanName.runes.length > 50) {
      setState(
        () => _errorMessage =
            context.tr('$noun名称请控制在 50 个字以内', '$noun name must be <= 50 characters'),
      );
      return;
    }
    final String? normalizedIcon;
    try {
      normalizedIcon = BankIconCatalog.validateAndNormalizeOptionalIcon(
        _iconCtrl.text,
      );
    } on ValidationFailure catch (e) {
      setState(() => _errorMessage = e.message);
      return;
    }

    final String cleanRemark = _remarkCtrl.text.trim();
    if (cleanRemark.runes.length > 512) {
      setState(
        () => _errorMessage = context.tr(
          '备注内容过长，请精简后再试',
          'Note is too long (max 512 characters).',
        ),
      );
      return;
    }
    final int parsedSort = int.tryParse(_sortCtrl.text.trim()) ??
        (widget.payload.editingItem?.sort ?? 0);

    final int effectiveParentId = widget.payload.domain.isTreeStructured
        ? (_selectedParentId <= 0
            ? kDictionaryRootParentId
            : _selectedParentId)
        : kDictionaryRootParentId;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final Future<void> Function({
        required DictionaryDomainKind domain,
        required int bookId,
        int? recordId,
        required String name,
        required int parentId,
        required CategoryTypeEnum categoryType,
        required String? icon,
        required int sort,
        required bool enable,
        required bool canExpense,
        required bool canIncome,
        required bool canTransfer,
        required String remark,
      })? submitFn = widget.payload.onSubmitDictForm;

      if (submitFn != null) {
        await submitFn(
          domain: widget.payload.domain,
          bookId: widget.payload.bookId,
          recordId: widget.payload.editingItem?.recordId,
          name: cleanName,
          parentId: effectiveParentId,
          categoryType: _selectedCategoryType,
          icon: normalizedIcon,
          sort: parsedSort,
          enable: _enable,
          canExpense: _canExpense,
          canIncome: _canIncome,
          canTransfer: _canTransfer,
          remark: cleanRemark,
        );
      }
      if (!mounted) {
        return;
      }
      setState(() => _isSubmitting = false);
      widget.payload.onCompleted?.call();
    } on Object catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSubmitting = false;
        _errorMessage = switch (e) {
          final RbacPermissionDeniedException ex => ex.message,
          final ValidationFailure ex => ex.message,
          final FortuneBusinessException ex => ex.message,
          _ => e.toString(),
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final ActiveScopeState scopeState = context.watch<ActiveScopeCubit>().state;
    final OrthogonalRbacAuthorizer authorizer = scopeState.authorizer;
    final bool hasActorPerm = authorizer
        .capabilitiesForBook(
          widget.payload.targetGroupRole ?? scopeState.groupRole,
        )
        .bookActorPermission;

    final DictionaryDomainKind domain = widget.payload.domain;
    final bool nameNonEmpty = _nameCtrl.text.trim().isNotEmpty;
    final bool canSubmit = hasActorPerm && nameNonEmpty && !_isSubmitting;

    final List<ParentSelectorCandidateDto> filteredCandidates =
        domain == DictionaryDomainKind.category
            ? widget.payload.parentCandidates
                .where(
                  (ParentSelectorCandidateDto c) =>
                      c.categoryType == null ||
                      c.categoryType == _selectedCategoryType,
                )
                .toList(growable: false)
            : widget.payload.parentCandidates;

    final ParentSelectorCandidateDto? selectedParent =
        _findParentCandidate(_selectedParentId);
    final String parentSummaryText =
        _selectedParentId == kDictionaryRootParentId
            ? _rootParentSummaryLabel(context)
            : (selectedParent?.breadcrumbPath ??
                context.tr('已选上级', 'Parent Selected'));

    return DecoratedBox(
      key: const ValueKey<String>('modal_dict_form_root'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (!hasActorPerm)
              Padding(
                padding: const EdgeInsets.only(bottom: 10.0),
                child: Text(
                  context.tr(
                    '当前为访客只读模式，无法新增或修改${_shortNoun(context)}',
                    'Read-only viewer mode: cannot create or edit ${_shortNoun(context).toLowerCase()}',
                  ),
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    color: surfaces.mutedInk,
                  ),
                ),
              ),

            if (_errorMessage != null) ...<Widget>[
              DecoratedBox(
                key: const ValueKey<String>('dict_form_error_banner'),
                decoration: BoxDecoration(
                  color: semantic.dangerCrimson.tintSurface,
                  borderRadius: BorderRadius.circular(10.0),
                  border: Border.all(color: semantic.dangerCrimson.foreground),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Text(
                    context.trMsg(_errorMessage!),
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: semantic.dangerCrimson.foreground,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10.0),
            ],

            // 第一行：名称无框分组输入卡（聚焦核心操作，零协议字段名、零 OutlineInputBorder 与浮动重影）
            HigGroupedSectionCard(
              child: _buildLabeledTextField(
                key: const ValueKey<String>('dict_form_name_field'),
                controller: _nameCtrl,
                enabled: hasActorPerm,
                labelText:
                    context.tr('${_shortNoun(context)}名称', '${_shortNoun(context)} Name'),
                hintText: context.tr(
                  '请输入${_shortNoun(context)}名称',
                  'Enter ${_shortNoun(context).toLowerCase()} name',
                ),
                surfaces: surfaces,
                semantic: semantic,
              ),
            ),

            // 分类收支类型切换（仅未锁定时开放）
            if (domain == DictionaryDomainKind.category &&
                !_isCategoryTypeLocked) ...<Widget>[
              const SizedBox(height: 10.0),
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: <Widget>[
                  for (final CategoryTypeEnum ct in CategoryTypeEnum.values)
                    HigActionChip(
                      key: ValueKey<String>(
                        'dict_form_category_type_${ct.code}',
                      ),
                      label: ct.labelForLocale(context.languageCode),
                      selected: _selectedCategoryType == ct,
                      onTap: !hasActorPerm
                          ? null
                          : () {
                              setState(() {
                                _selectedCategoryType = ct;
                                if (_findParentCandidate(_selectedParentId)
                                        ?.categoryType !=
                                    ct) {
                                  _selectedParentId = kDictionaryRootParentId;
                                }
                              });
                            },
                    ),
                ],
              ),
            ],

            // 第二行（树形分类 / 标签）：紧凑单行「所属上级」按需展开选择器
            if (domain.isTreeStructured) ...<Widget>[
              const SizedBox(height: 10.0),
              FbPickerSummaryRow(
                key: const ValueKey<String>('dict_form_parent_picker_row'),
                label: context.tr('所属上级', 'Parent'),
                leadingIcon: Icons.account_tree_outlined,
                summaryText: parentSummaryText,
                onTap: hasActorPerm
                    ? () => _openParentPickerSheet(context, filteredCandidates)
                    : null,
              ),
            ],

            // 第三行：交易方向与启用状态紧凑胶囊开关
            const SizedBox(height: 10.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                if (domain.supportsExpenseSwitch)
                  HigActionChip(
                    key: const ValueKey<String>('dict_form_can_expense_toggle'),
                    label: context.tr('可用于支出', 'Allow Expense'),
                    selected: _canExpense,
                    onTap: hasActorPerm
                        ? () => setState(() => _canExpense = !_canExpense)
                        : null,
                  ),
                if (domain.supportsIncomeSwitch)
                  HigActionChip(
                    key: const ValueKey<String>('dict_form_can_income_toggle'),
                    label: context.tr('可用于收入', 'Allow Income'),
                    selected: _canIncome,
                    onTap: hasActorPerm
                        ? () => setState(() => _canIncome = !_canIncome)
                        : null,
                  ),
                if (domain.supportsTransferSwitch)
                  HigActionChip(
                    key: const ValueKey<String>(
                      'dict_form_can_transfer_toggle',
                    ),
                    label: context.tr('可用于转账', 'Allow Transfer'),
                    selected: _canTransfer,
                    onTap: hasActorPerm
                        ? () => setState(() => _canTransfer = !_canTransfer)
                        : null,
                  ),
                HigActionChip(
                  key: const ValueKey<String>('dict_form_enable_toggle'),
                  label: _enable
                      ? context.tr('启用中', 'Active')
                      : context.tr('已停用', 'Disabled'),
                  selected: _enable,
                  semanticCard: _enable
                      ? semantic.systemSuccessTeal
                      : semantic.neutralGraphite,
                  onTap: hasActorPerm
                      ? () => setState(() => _enable = !_enable)
                      : null,
                ),
                FbQuickTriggerChip(
                  key: const ValueKey<String>('dict_form_toggle_more_btn'),
                  label: _showAdvancedFields
                      ? context.tr('收起更多选项', 'Hide Options')
                      : context.tr('图标、排序与备注', 'Icon, Sort & Note'),
                  active: _showAdvancedFields,
                  onTap: () => setState(
                    () => _showAdvancedFields = !_showAdvancedFields,
                  ),
                ),
              ],
            ),

            if (_showAdvancedFields) ...<Widget>[
              const SizedBox(height: 10.0),
              Wrap(
                spacing: 6.0,
                runSpacing: 6.0,
                children: <Widget>[
                  for (final (String iconKey, String shortZh)
                      in DictionaryIconPresetCatalog.presets.take(6))
                    HigActionChip(
                      key: ValueKey<String>('dict_form_icon_preset_$iconKey'),
                      label: context.trMsg(shortZh),
                      selected: _iconCtrl.text.trim() == iconKey,
                      onTap: hasActorPerm
                          ? () => setState(() => _iconCtrl.text = iconKey)
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 8.0),
              HigGroupedSectionCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _buildLabeledTextField(
                      key: const ValueKey<String>('dict_form_icon_field'),
                      controller: _iconCtrl,
                      enabled: hasActorPerm,
                      labelText: context.tr('图标代号', 'Icon Key'),
                      hintText: context.tr('可点选上方预设图标', 'Tap a preset icon above'),
                      surfaces: surfaces,
                      semantic: semantic,
                    ),
                    const HigInsetHairline(indent: 16.0),
                    _buildLabeledTextField(
                      key: const ValueKey<String>('dict_form_sort_field'),
                      controller: _sortCtrl,
                      enabled: hasActorPerm,
                      keyboardType: TextInputType.number,
                      labelText: context.tr('排序序号', 'Sort Order'),
                      hintText: context.tr('数字越小越靠前，默认为 0', 'Smaller comes first, default 0'),
                      surfaces: surfaces,
                      semantic: semantic,
                    ),
                    const HigInsetHairline(indent: 16.0),
                    _buildLabeledTextField(
                      key: const ValueKey<String>('dict_form_remark_field'),
                      controller: _remarkCtrl,
                      enabled: hasActorPerm,
                      maxLines: 2,
                      labelText: context.tr('备注说明', 'Note'),
                      hintText: context.tr('选填', 'Optional'),
                      surfaces: surfaces,
                      semantic: semantic,
                    ),
                  ],
                ),
              ),
            ],

            if (domain == DictionaryDomainKind.member) ...<Widget>[
              const SizedBox(height: 10.0),
              Text(
                context.tr(
                  '未指定成员的账单流水，在列表与统计中统一显示为「$kUnassignedMemberLabelZh」。',
                  'Bills without a member assigned are grouped under "$kUnassignedMemberLabelEn" in lists and insights.',
                ),
                style: TextStyle(
                  fontSize: 12.0,
                  color: surfaces.mutedInk,
                ),
              ),
            ],

            const SizedBox(height: 14.0),
            HigButton(
              key: const ValueKey<String>('dict_form_submit_btn'),
              label: _isSubmitting
                  ? context.tr('保存中...', 'Saving…')
                  : context.tr('保存', 'Save'),
              isBlindHighFrequency: true,
              expandFullWidth: true,
              onPressed: canSubmit ? () => _handleSubmit(authorizer) : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabeledTextField({
    required Key key,
    required TextEditingController controller,
    required bool enabled,
    required String labelText,
    required String hintText,
    required FortuneSurfacePalette surfaces,
    required FortuneSemanticTheme semantic,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return HigCupertinoTextFieldRow(
      textFieldKey: key,
      label: labelText,
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      maxLines: maxLines,
      hintText: hintText,
    );
  }
}

/// 专属业务弹窗 `#10 dict_hard_delete`（回收站彻底删除高危二次确认 · 对齐《卷 B-02 §4.2 & §6.4 #10》）。
class DictHardDeleteModal extends StatefulWidget {
  const DictHardDeleteModal({
    required this.payload,
    super.key,
  });

  final DictHardDeleteModalPayload payload;

  @override
  State<DictHardDeleteModal> createState() => _DictHardDeleteModalState();
}

class _DictHardDeleteModalState extends State<DictHardDeleteModal> {
  bool _isDeleting = false;
  String? _errorMessage;

  Future<void> _handleConfirm(OrthogonalRbacAuthorizer authorizer) async {
    try {
      authorizer.requireBookActor(
        targetGroupRole: widget.payload.targetGroupRole,
      );
    } on RbacPermissionDeniedException catch (e) {
      setState(() => _errorMessage = e.message);
      return;
    }

    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });

    try {
      final Future<void> Function({
        required DictionaryDomainKind domain,
        required int bookId,
        required int recordId,
      })? deleteFn = widget.payload.onConfirmHardDelete;
      if (deleteFn != null) {
        await deleteFn(
          domain: widget.payload.domain,
          bookId: widget.payload.bookId,
          recordId: widget.payload.recordId,
        );
      }
      if (!mounted) {
        return;
      }
      setState(() => _isDeleting = false);
      widget.payload.onCompleted?.call();
    } on Object catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isDeleting = false;
        _errorMessage = switch (e) {
          final RbacPermissionDeniedException ex => ex.message,
          final FortuneBusinessException ex => '无法删除：${ex.message}',
          _ => e.toString(),
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final ActiveScopeState scopeState = context.watch<ActiveScopeCubit>().state;
    final OrthogonalRbacAuthorizer authorizer = scopeState.authorizer;
    final bool hasActorPerm = authorizer
        .capabilitiesForBook(
          widget.payload.targetGroupRole ?? scopeState.groupRole,
        )
        .bookActorPermission;

    final DictionaryDomainKind domain = widget.payload.domain;
    final String targetDisplay =
        widget.payload.breadcrumbPath.trim().isNotEmpty
            ? widget.payload.breadcrumbPath.trim()
            : widget.payload.recordName;

    return DecoratedBox(
      key: const ValueKey<String>('modal_dict_hard_delete_root'),
      decoration: BoxDecoration(
        color: semantic.dangerCrimson.tintSurface,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: semantic.dangerCrimson.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              context.tr(
                '确认彻底删除${domain.labelZh}「${widget.payload.recordName}」？',
                'Permanently delete ${domain.labelEn.toLowerCase()} "${widget.payload.recordName}"?',
              ),
              style: TextStyle(
                fontSize: 15.0,
                fontWeight: FontWeight.w700,
                color: semantic.dangerCrimson.foreground,
              ),
            ),
            const SizedBox(height: 8.0),
            Text(
              context.tr(
                '将永久删除：$targetDisplay（删除后不可恢复）',
                'Will be permanently deleted: $targetDisplay (cannot be undone)',
              ),
              style: TextStyle(
                fontSize: 12.0,
                color: surfaces.primaryInk,
              ),
            ),
            if (widget.payload.recycledDescendantCount > 0) ...<Widget>[
              const SizedBox(height: 8.0),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: semantic.pendingAmber.tintSurface,
                  borderRadius: BorderRadius.circular(10.0),
                  border: Border.all(color: semantic.pendingAmber.foreground),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Text(
                    context.tr(
                      '同时影响：该节点下仍有 ${widget.payload.recycledDescendantCount} 个回收站子项，删除后无法恢复。',
                      'Also affects ${widget.payload.recycledDescendantCount} trashed sub-item(s) under this node.',
                    ),
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: semantic.pendingAmber.foreground,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8.0),
            Text(
              context.tr(
                '安全保护：若该${domain.labelZh}已被历史账单、周期记账或物品记录关联，系统将自动阻止删除以保护历史账目完整。',
                'Safety guard: Deletion will be blocked automatically if referenced by historical bills, recurring rules, or items.',
              ),
              style: TextStyle(
                fontSize: 12.0,
                color: surfaces.secondaryInk,
              ),
            ),
            if (_errorMessage != null) ...<Widget>[
              const SizedBox(height: 10.0),
              Text(
                context.trMsg(_errorMessage!),
                key: const ValueKey<String>('dict_hard_delete_error_text'),
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w700,
                  color: semantic.dangerCrimson.foreground,
                ),
              ),
            ],
            const SizedBox(height: 14.0),
            Wrap(
              spacing: 10.0,
              runSpacing: 10.0,
              children: <Widget>[
                HigButton(
                  key: const ValueKey<String>('dict_hard_delete_cancel_btn'),
                  label: context.tr('保留在回收站', 'Keep in Trash'),
                  variant: HigButtonVariant.secondary,
                  onPressed: _isDeleting ? null : widget.payload.onCompleted,
                ),
                HigButton(
                  key: const ValueKey<String>('dict_hard_delete_confirm_btn'),
                  label: _isDeleting
                      ? context.tr('正在删除...', 'Deleting…')
                      : context.tr('彻底删除', 'Delete Permanently'),
                  variant: HigButtonVariant.danger,
                  onPressed: (hasActorPerm && !_isDeleting)
                      ? () => _handleConfirm(authorizer)
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

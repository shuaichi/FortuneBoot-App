import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';

/// 专属业务弹窗 `#9 dict_form`（四类主数据字典新增与全量合并回传编辑 · 对齐《卷 B-02 §4.2 & §6.4 #9》）。
///
/// 【工程约束 / 防误报】
/// 1. 顶级根节点 `parentId` 恒为 `-1`（`kDictionaryRootParentId`），绝不传 `0` 或 `null`；
/// 2. 父节点选择器仅展示同类型且满足 `depth + 1 + subtreeRelDepth <= 3` 的 `L1 / L2` 节点，根绝产生第 4 级；
/// 3. 编辑模式全量预载并原样回传 `icon (<=64) / sort / enable / remark (<=512) / parentId / categoryType / 方向布尔值`，
///    确保仅修改名称绝不会将已配置的 `icon` 覆盖清空为 `null`；
/// 4. 每次唤起随 `openNonce` 创建全新空白控制器（新建态 100% 零历史残值；名称空白时提交按钮硬禁用）。
class DictFormModal extends StatefulWidget {
  const DictFormModal({
    required this.payload,
    super.key,
  });

  final DictFormModalPayload payload;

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

  String _computeLiveBreadcrumbPreview() {
    final String typedName = _nameCtrl.text.trim().isEmpty
        ? '（待输入${widget.payload.domain.labelZh}名称）'
        : _nameCtrl.text.trim();
    if (!widget.payload.domain.isTreeStructured ||
        _selectedParentId == kDictionaryRootParentId) {
      return typedName;
    }
    final ParentSelectorCandidateDto? parent =
        _findParentCandidate(_selectedParentId);
    if (parent == null) {
      return '上级 #$_selectedParentId / $typedName';
    }
    return '${parent.breadcrumbPath} / $typedName';
  }

  int _computeTargetLevel() {
    if (!widget.payload.domain.isTreeStructured ||
        _selectedParentId == kDictionaryRootParentId) {
      return 1;
    }
    final ParentSelectorCandidateDto? parent =
        _findParentCandidate(_selectedParentId);
    return ((parent?.depth ?? 1) + 1).clamp(1, kMaxDictionaryTreeDepth);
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
    if (cleanName.isEmpty) {
      setState(() => _errorMessage = '${widget.payload.domain.labelZh}名称不能为空');
      return;
    }
    if (cleanName.runes.length > 50) {
      setState(
        () => _errorMessage = '${widget.payload.domain.labelZh}名称长度不能超过 50 个字符',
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
      setState(() => _errorMessage = '备注长度不能超过 512 个字符');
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
          final FortuneBusinessException ex =>
            '${ex.message} (code=${ex.bizCode})',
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
    final bool isEdit = widget.payload.isEditMode;
    final bool nameNonEmpty = _nameCtrl.text.trim().isNotEmpty;
    final bool canSubmit = hasActorPerm && nameNonEmpty && !_isSubmitting;

    final List<ParentSelectorCandidateDto> filteredCandidates = domain ==
            DictionaryDomainKind.category
        ? widget.payload.parentCandidates
            .where(
              (ParentSelectorCandidateDto c) =>
                  c.categoryType == null ||
                  c.categoryType == _selectedCategoryType,
            )
            .toList(growable: false)
        : widget.payload.parentCandidates;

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
            // 顶部领域与模式徽标
            Wrap(
              spacing: 8.0,
              runSpacing: 6.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                _buildSemanticBadge(
                  label:
                      '${domain.viewCode} · ${isEdit ? '编辑' : '新建'}${domain.labelZh}',
                  card: semantic.focusBlue,
                ),
                if (domain.isTreeStructured)
                  _buildSemanticBadge(
                    label:
                        '目标层级 L${_computeTargetLevel()} · parentId=$_selectedParentId',
                    card: semantic.orderIndigo,
                  ),
                if (!hasActorPerm)
                  _buildSemanticBadge(
                    label: '访客只读 (VISITOR=3)',
                    card: semantic.neutralGraphite,
                  ),
              ],
            ),

            if (_errorMessage != null) ...<Widget>[
              const SizedBox(height: 10.0),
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
                    _errorMessage!,
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: semantic.dangerCrimson.foreground,
                    ),
                  ),
                ),
              ),
            ],

            // View 3.1 分类类型选择器（父子一致性锁定）
            if (domain == DictionaryDomainKind.category) ...<Widget>[
              const SizedBox(height: 12.0),
              BalancedCjkLabel(
                _isCategoryTypeLocked
                    ? '分类收支方向（受父子层级一致性只读锁定）'
                    : '分类收支方向',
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
                  for (final CategoryTypeEnum ct in CategoryTypeEnum.values)
                    HigActionChip(
                      key: ValueKey<String>(
                        'dict_form_category_type_${ct.code}',
                      ),
                      label: ct.labelZh,
                      selected: _selectedCategoryType == ct,
                      onTap: (_isCategoryTypeLocked || !hasActorPerm)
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

            // 树形字典（分类 / 标签）上级父节点选择与完整祖先面包屑实时预览
            if (domain.isTreeStructured) ...<Widget>[
              const SizedBox(height: 12.0),
              BalancedCjkLabel(
                '上级父节点（仅开放 L1/L2，严格封顶 3 级）',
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
                  HigActionChip(
                    key: const ValueKey<String>('dict_form_parent_root_chip'),
                    label: '顶级根节点 (-1)',
                    selected: _selectedParentId == kDictionaryRootParentId,
                    onTap: hasActorPerm
                        ? () {
                            setState(() {
                              _selectedParentId = kDictionaryRootParentId;
                            });
                          }
                        : null,
                  ),
                  for (final ParentSelectorCandidateDto cand
                      in filteredCandidates)
                    HigActionChip(
                      key: ValueKey<String>(
                        'dict_form_parent_chip_${cand.nodeId}',
                      ),
                      label: 'L${cand.depth} ${cand.breadcrumbPath}',
                      selected: _selectedParentId == cand.nodeId,
                      onTap: hasActorPerm
                          ? () {
                              setState(() {
                                _selectedParentId = cand.nodeId;
                                if (domain == DictionaryDomainKind.category &&
                                    cand.categoryType != null) {
                                  _selectedCategoryType = cand.categoryType!;
                                }
                              });
                            }
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 8.0),
              DecoratedBox(
                key: const ValueKey<String>('dict_form_breadcrumb_preview'),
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
                  child: Text(
                    '完整路径预览：${_computeLiveBreadcrumbPreview()}',
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: semantic.focusBlue.foreground,
                    ),
                  ),
                ),
              ),
            ],

            // 专有名称输入框（<= 50 字符）
            const SizedBox(height: 12.0),
            _buildLabeledTextField(
              key: const ValueKey<String>('dict_form_name_field'),
              controller: _nameCtrl,
              enabled: hasActorPerm,
              labelText: '${domain.labelZh}名称（${domain.nameJsonKey}，必填 <= 50 字）',
              hintText: '输入${domain.labelZh}名称',
              surfaces: surfaces,
              semantic: semantic,
            ),

            // 图标键输入框与预设（编辑时 100% 保留既有 icon <= 64）
            const SizedBox(height: 12.0),
            _buildLabeledTextField(
              key: const ValueKey<String>('dict_form_icon_field'),
              controller: _iconCtrl,
              enabled: hasActorPerm,
              labelText: '图标键名（icon <= 64 字，编辑时原样保留）',
              hintText: '例如 mdi:food-fork-drink 或 alipay',
              surfaces: surfaces,
              semantic: semantic,
            ),
            const SizedBox(height: 8.0),
            Wrap(
              spacing: 6.0,
              runSpacing: 6.0,
              children: <Widget>[
                for (final (String iconKey, String shortZh)
                    in DictionaryIconPresetCatalog.presets.take(5))
                  HigActionChip(
                    key: ValueKey<String>('dict_form_icon_preset_$iconKey'),
                    label: shortZh,
                    selected: _iconCtrl.text.trim() == iconKey,
                    onTap: hasActorPerm
                        ? () => setState(() => _iconCtrl.text = iconKey)
                        : null,
                  ),
              ],
            ),

            // 交易方向权限与启用状态胶囊开关
            const SizedBox(height: 12.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('dict_form_enable_toggle'),
                  label: _enable ? '状态：已启用' : '状态：已停用',
                  selected: _enable,
                  semanticCard: _enable
                      ? semantic.systemSuccessTeal
                      : semantic.neutralGraphite,
                  onTap: hasActorPerm
                      ? () => setState(() => _enable = !_enable)
                      : null,
                ),
                if (domain.supportsExpenseSwitch)
                  HigActionChip(
                    key: const ValueKey<String>('dict_form_can_expense_toggle'),
                    label: _canExpense ? '可支出：开启' : '可支出：关闭',
                    selected: _canExpense,
                    onTap: hasActorPerm
                        ? () => setState(() => _canExpense = !_canExpense)
                        : null,
                  ),
                if (domain.supportsIncomeSwitch)
                  HigActionChip(
                    key: const ValueKey<String>('dict_form_can_income_toggle'),
                    label: _canIncome ? '可收入：开启' : '可收入：关闭',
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
                    label: _canTransfer ? '可转账：开启' : '可转账：关闭',
                    selected: _canTransfer,
                    onTap: hasActorPerm
                        ? () => setState(() => _canTransfer = !_canTransfer)
                        : null,
                  ),
              ],
            ),

            // 排序权重与备注（<= 512）
            const SizedBox(height: 12.0),
            _buildLabeledTextField(
              key: const ValueKey<String>('dict_form_sort_field'),
              controller: _sortCtrl,
              enabled: hasActorPerm,
              keyboardType: TextInputType.number,
              labelText: '排序权重（sort）',
              hintText: '0',
              surfaces: surfaces,
              semantic: semantic,
            ),
            const SizedBox(height: 10.0),
            _buildLabeledTextField(
              key: const ValueKey<String>('dict_form_remark_field'),
              controller: _remarkCtrl,
              enabled: hasActorPerm,
              maxLines: 2,
              labelText: '备注说明（选填 <= 512 字）',
              hintText: '输入备注',
              surfaces: surfaces,
              semantic: semantic,
            ),

            if (domain == DictionaryDomainKind.member) ...<Widget>[
              const SizedBox(height: 10.0),
              Text(
                '契约说明：未绑定成员的流水全局统一恒显为「$kUnassignedMemberLabelZh」。',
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
                  ? '正在提交...'
                  : (isEdit ? '保存${domain.labelZh}修改' : '确认新建${domain.labelZh}'),
              expandFullWidth: true,
              onPressed: canSubmit ? () => _handleSubmit(authorizer) : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSemanticBadge({
    required String label,
    required SemanticColorCard card,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: card.tintSurface,
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: card.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.0,
            fontWeight: FontWeight.w600,
            color: card.foreground,
          ),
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
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: HigTouchTargets.minInteractiveDimension,
        minHeight: HigTouchTargets.minInteractiveDimension,
      ),
      child: TextField(
        key: key,
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        maxLines: maxLines,
        style: TextStyle(
          fontSize: 14.0,
          color: surfaces.primaryInk,
        ),
        decoration: InputDecoration(
          labelText: labelText,
          labelStyle: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
          hintText: hintText,
          hintStyle: TextStyle(fontSize: 13.0, color: surfaces.placeholderInk),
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
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide(color: surfaces.cardDivider),
          ),
        ),
      ),
    );
  }
}

/// 专属业务弹窗 `#10 dict_hard_delete`（四类主数据字典回收站彻底物理删除高危二次确认 · 对齐《卷 B-02 §4.2 & §6.4 #10》）。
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
          final FortuneBusinessException ex =>
            '服务端引用保护拦截：${ex.message} (code=${ex.bizCode})',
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
    final String targetDisplay = widget.payload.breadcrumbPath.trim().isNotEmpty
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
              '确认彻底删除${domain.labelZh}「${widget.payload.recordName}」？',
              style: TextStyle(
                fontSize: 15.0,
                fontWeight: FontWeight.w700,
                color: semantic.dangerCrimson.foreground,
              ),
            ),
            const SizedBox(height: 8.0),
            Text(
              '目标路径：$targetDisplay（#${widget.payload.recordId}）\n'
              '调用端点：DELETE /fortune/${domain.wireSegment}/${widget.payload.bookId}/${widget.payload.recordId}/remove',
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
                    '级联影响提示：该节点下仍有 ${widget.payload.recycledDescendantCount} 个回收站子孙项，物理删除后不可逆转。',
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
              '历史引用保护：若该${domain.labelZh}已被历史账单、周期记账模板或归物条目关联引用，服务端将自动拒绝物理删除以保护账务完整性。',
              style: TextStyle(
                fontSize: 12.0,
                color: surfaces.secondaryInk,
              ),
            ),
            if (_errorMessage != null) ...<Widget>[
              const SizedBox(height: 10.0),
              Text(
                _errorMessage!,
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
                  label: '保留在回收站',
                  variant: HigButtonVariant.secondary,
                  onPressed:
                      _isDeleting ? null : widget.payload.onCompleted,
                ),
                HigButton(
                  key: const ValueKey<String>('dict_hard_delete_confirm_btn'),
                  label: _isDeleting ? '正在彻底删除...' : '彻底物理删除',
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

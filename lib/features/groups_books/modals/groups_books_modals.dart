import 'package:flutter/material.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';

const List<SelectOptionDto> _kFallbackCurrencyOptions = <SelectOptionDto>[
  SelectOptionDto(rawValue: '1', label: 'CNY', intValue: 1),
  SelectOptionDto(rawValue: '2', label: 'USD', intValue: 2),
  SelectOptionDto(rawValue: '3', label: 'EUR', intValue: 3),
  SelectOptionDto(rawValue: '4', label: 'HKD', intValue: 4),
  SelectOptionDto(rawValue: '5', label: 'JPY', intValue: 5),
  SelectOptionDto(rawValue: '6', label: 'SGD', intValue: 6),
];

Future<SelectOptionDto?> _showSearchableCurrencyTemplatePicker({
  required BuildContext context,
  required String title,
  required List<SelectOptionDto> allCurrencies,
  required String selectedWireCode,
}) async {
  final List<SelectOptionDto> sorted =
      FbCurrencyDisplayHelper.sortOptionsCommonFirst<SelectOptionDto>(
    options: allCurrencies,
    wireCodeOf: (SelectOptionDto opt) => opt.currencyCode,
  );
  final List<FbPickerOption<SelectOptionDto>> pickerOptions = sorted
      .map(
        (SelectOptionDto opt) => FbPickerOption<SelectOptionDto>(
          value: opt,
          label: FbCurrencyDisplayHelper.formatDisplayLabel(
            rawCode: opt.currencyCode,
            rawLabel: opt.label,
          ),
          groupLabel: FbCurrencyDisplayHelper.isCommonCurrency(opt.currencyCode)
              ? '常用币种'
              : '更多币种',
          trailingBadgeText:
              FbCurrencyDisplayHelper.extractCleanIsoCode(opt.currencyCode),
          searchKeywords: FbCurrencyDisplayHelper.buildSearchKeywords(
            rawCode: opt.currencyCode,
            rawLabel: opt.label,
          ),
        ),
      )
      .toList(growable: false);

  SelectOptionDto? initialMatch;
  for (final SelectOptionDto opt in sorted) {
    if (opt.currencyCode == selectedWireCode) {
      initialMatch = opt;
      break;
    }
  }

  final FbPickerOption<SelectOptionDto>? picked =
      await FbSearchablePickerSheet.showSingle<SelectOptionDto>(
    context: context,
    title: title,
    options: pickerOptions,
    initialSelectedValue: initialMatch,
    searchHintText: '搜索货币代码或中文名（如 CNY、美元、印尼盾）...',
    emptyResultText: '未找到匹配的币种',
  );
  return picked?.value;
}

/// 专属业务弹窗 `#4 group_create`（新建财务分组 · 对全部已登录用户开放，对齐《卷 B-02 §4.1 & §6.4 #4》与 `UI-P2`）。
///
/// 【工程约束 / 防误报】
/// - `defaultCurrency` 严格取 `/getCurrencyTemplate` 的原始 `SelectOptionDto.currencyCode`（绝不误传数字 `value`，亦不篡改原始编码串）；
/// - 新建顶层分组无上级币种上下文，默认值通过 `FbCurrencyDisplayHelper.resolveSmartDefaultWireCode` 固定优先选中 `CNY`，彻底消灭默认选中 `AED` 且不受其他外币分组干扰；
/// - `bookTemplate` 严格取 `/getBookTemplate` 的整型 `SelectOptionDto.intValue`（`value`）。
class GroupCreateModal extends StatefulWidget {
  const GroupCreateModal({
    required this.payload,
    super.key,
  });

  final GroupCreateModalPayload payload;

  @override
  State<GroupCreateModal> createState() => _GroupCreateModalState();
}

class _GroupCreateModalState extends State<GroupCreateModal> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _remarkCtrl;

  List<SelectOptionDto> _currencies = const <SelectOptionDto>[];
  List<SelectOptionDto> _templates = const <SelectOptionDto>[];
  String _selectedCurrencyCode = 'CNY';
  bool _userManuallyPickedCurrency = false;
  int? _selectedTemplateId;
  String? _templateRemark;
  bool _enable = true;
  bool _isLoadingOptions = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController()..addListener(_onTextChanged);
    _remarkCtrl = TextEditingController()..addListener(_onTextChanged);
    _currencies = widget.payload.currencyOptions.isNotEmpty
        ? widget.payload.currencyOptions
        : _kFallbackCurrencyOptions;
    _templates = widget.payload.bookTemplateOptions;
    _selectedCurrencyCode =
        FbCurrencyDisplayHelper.resolveSmartDefaultWireCode(
      availableWireCodes: _currencies
          .map((SelectOptionDto c) => c.currencyCode)
          .toList(growable: false),
    );
    _selectedTemplateId =
        _templates.isNotEmpty ? _templates.first.intValue : null;
    _templateRemark = widget.payload.initialTemplateRemark;
    _loadRemoteOptionsIfProvided();
  }

  void _onTextChanged() {
    if (mounted) {
      setState(() => _errorMessage = null);
    }
  }

  Future<void> _loadRemoteOptionsIfProvided() async {
    final Future<(List<SelectOptionDto>, List<SelectOptionDto>)> Function()?
        loader = widget.payload.onLoadOptions;
    if (loader == null) {
      return;
    }
    setState(() => _isLoadingOptions = true);
    try {
      final (List<SelectOptionDto> currs, List<SelectOptionDto> tmpls) =
          await loader();
      if (!mounted) {
        return;
      }
      final List<SelectOptionDto> effectiveCurrs =
          currs.isNotEmpty ? currs : _currencies;
      final List<String> wireCodes = effectiveCurrs
          .map((SelectOptionDto c) => c.currencyCode)
          .toList(growable: false);
      final bool hasExistingCurr = wireCodes.contains(_selectedCurrencyCode);
      final int? nextTemplateId = _selectedTemplateId ??
          (tmpls.isNotEmpty ? tmpls.first.intValue : null);
      setState(() {
        _isLoadingOptions = false;
        _currencies = effectiveCurrs;
        _templates = tmpls;
        if (!_userManuallyPickedCurrency || !hasExistingCurr) {
          // 新建分组无上级币种上下文，固定优先默认选中 CNY（不读取其他活跃外币组）。
          _selectedCurrencyCode =
              FbCurrencyDisplayHelper.resolveSmartDefaultWireCode(
            availableWireCodes: wireCodes,
          );
        }
        _selectedTemplateId = nextTemplateId;
      });
      if (nextTemplateId != null) {
        await _loadTemplateRemark(nextTemplateId);
      }
    } on Object {
      if (mounted) {
        setState(() => _isLoadingOptions = false);
      }
    }
  }

  Future<void> _loadTemplateRemark(int templateId) async {
    final Future<String?> Function(int)? fn =
        widget.payload.onLoadTemplateRemark;
    if (fn == null) {
      return;
    }
    try {
      final String? remark = await fn(templateId);
      if (mounted && _selectedTemplateId == templateId) {
        setState(() => _templateRemark = remark);
      }
    } on Object {
      // 模板备注为可选说明，不阻塞创建
    }
  }

  @override
  void dispose() {
    _nameCtrl
      ..removeListener(_onTextChanged)
      ..dispose();
    _remarkCtrl
      ..removeListener(_onTextChanged)
      ..dispose();
    super.dispose();
  }

  bool get _canSubmit {
    if (_isSubmitting) {
      return false;
    }
    final String cleanName = _nameCtrl.text.trim();
    if (cleanName.isEmpty || cleanName.runes.length > 50) {
      return false;
    }
    if (_remarkCtrl.text.trim().runes.length > 512) {
      return false;
    }
    return _selectedCurrencyCode.trim().isNotEmpty;
  }

  Future<void> _handleSubmit() async {
    if (!_canSubmit) {
      return;
    }
    final Future<void> Function({
      required String groupName,
      required String defaultCurrency,
      required int? bookTemplate,
      required bool enable,
      required String remark,
    })? submitter = widget.payload.onSubmitCreateGroup;
    if (submitter == null) {
      widget.payload.onCompleted?.call();
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final String validatedCode = SelectOptionDto.requireValidCurrencyCode(
        _selectedCurrencyCode,
        templates: _currencies,
      );
      await submitter(
        groupName: _nameCtrl.text.trim(),
        defaultCurrency: validatedCode,
        bookTemplate: _selectedTemplateId,
        enable: _enable,
        remark: _remarkCtrl.text.trim(),
      );
      if (mounted) {
        setState(() => _isSubmitting = false);
        widget.payload.onCompleted?.call();
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = _readableError(e);
        });
      }
    }
  }

  String _resolveSelectedTemplateLabel() {
    for (final SelectOptionDto opt in _templates) {
      if (opt.intValue == _selectedTemplateId) {
        return opt.label;
      }
    }
    return _templates.isEmpty ? '默认分类模板' : _templates.first.label;
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final List<SelectOptionDto> quickCurrencies =
        FbCurrencyDisplayHelper.pickTopQuickOptions<SelectOptionDto>(
      allOptions: _currencies,
      wireCodeOf: (SelectOptionDto opt) => opt.currencyCode,
    );

    return Column(
      key: const ValueKey<String>('modal_group_create_root'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          '创建独立财务分组后，您将自动成为该分组管理员。',
          style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
        ),
        const SizedBox(height: 12.0),
        TextField(
          key: const ValueKey<String>('group_create_name_field'),
          controller: _nameCtrl,
          enabled: !_isSubmitting,
          style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
          decoration: InputDecoration(
            labelText: '分组名称',
            hintText: '例如：家庭账本、个人日常',
            hintMaxLines: 2,
            filled: true,
            fillColor: surfaces.insetSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: surfaces.inputBorder),
            ),
          ),
        ),
        const SizedBox(height: 12.0),
        FbPickerSummaryRow(
          key: const ValueKey<String>('group_create_currency_picker_row'),
          label: '默认币种',
          leadingIcon: Icons.currency_exchange,
          summaryText: FbCurrencyDisplayHelper.formatDisplayLabel(
            rawCode: _selectedCurrencyCode,
          ),
          onTap: _isSubmitting
              ? null
              : () async {
                  final SelectOptionDto? picked =
                      await _showSearchableCurrencyTemplatePicker(
                    context: context,
                    title: '选择分组默认币种（创建后不可更改）',
                    allCurrencies: _currencies,
                    selectedWireCode: _selectedCurrencyCode,
                  );
                  if (picked != null && mounted) {
                    setState(() {
                      _userManuallyPickedCurrency = true;
                      _selectedCurrencyCode = picked.currencyCode;
                    });
                  }
                },
        ),
        if (quickCurrencies.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8.0),
          Wrap(
            key: const ValueKey<String>('group_create_currency_wrap'),
            spacing: 6.0,
            runSpacing: 6.0,
            children: quickCurrencies.map((SelectOptionDto opt) {
              final String code = opt.currencyCode;
              return HigActionChip(
                key: ValueKey<String>('group_create_currency_chip_$code'),
                label: FbCurrencyDisplayHelper.formatQuickChipLabel(
                  rawCode: code,
                  rawLabel: opt.label,
                ),
                selected: _selectedCurrencyCode == code,
                onTap: _isSubmitting
                    ? null
                    : () => setState(() {
                          _userManuallyPickedCurrency = true;
                          _selectedCurrencyCode = code;
                        }),
              );
            }).toList(growable: false),
          ),
        ],
        if (_templates.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12.0),
          FbPickerSummaryRow(
            key: const ValueKey<String>('group_create_template_picker_row'),
            label: '初始账本模板',
            leadingIcon: Icons.auto_stories_outlined,
            summaryText: _resolveSelectedTemplateLabel(),
            onTap: _isSubmitting
                ? null
                : () async {
                    final List<FbPickerOption<SelectOptionDto>> tmplOpts =
                        _templates
                            .where((SelectOptionDto o) => o.intValue != null)
                            .map(
                              (SelectOptionDto o) =>
                                  FbPickerOption<SelectOptionDto>(
                                value: o,
                                label: o.label,
                                optionKey: ValueKey<String>(
                                  'group_create_template_chip_${o.intValue}',
                                ),
                              ),
                            )
                            .toList(growable: false);
                    SelectOptionDto? currentTmpl;
                    for (final SelectOptionDto o in _templates) {
                      if (o.intValue == _selectedTemplateId) {
                        currentTmpl = o;
                        break;
                      }
                    }
                    final FbPickerOption<SelectOptionDto>? picked =
                        await FbSearchablePickerSheet.showSingle<
                            SelectOptionDto>(
                      context: context,
                      title: '选择初始账本模板',
                      options: tmplOpts,
                      initialSelectedValue: currentTmpl,
                      searchHintText: '搜索模板名称...',
                    );
                    if (picked != null &&
                        picked.value.intValue != null &&
                        mounted) {
                      final int tid = picked.value.intValue!;
                      setState(() => _selectedTemplateId = tid);
                      await _loadTemplateRemark(tid);
                    }
                  },
          ),
        ],
        if (_templateRemark != null && _templateRemark!.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8.0),
          DecoratedBox(
            key: const ValueKey<String>('group_create_template_remark_box'),
            decoration: BoxDecoration(
              color: semantic.focusBlue.tintSurface,
              borderRadius: BorderRadius.circular(10.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                '模板说明：$_templateRemark',
                style: TextStyle(
                  fontSize: 12.0,
                  color: semantic.focusBlue.foreground,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12.0),
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            HigActionChip(
              key: const ValueKey<String>('group_create_enable_toggle_chip'),
              label: _enable ? '状态：默认启用' : '状态：创建后停用',
              selected: _enable,
              onTap: _isSubmitting
                  ? null
                  : () => setState(() => _enable = !_enable),
            ),
            if (_isLoadingOptions)
              Text(
                '正在加载币种与模板...',
                style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
              ),
          ],
        ),
        const SizedBox(height: 12.0),
        TextField(
          key: const ValueKey<String>('group_create_remark_field'),
          controller: _remarkCtrl,
          enabled: !_isSubmitting,
          maxLines: 2,
          style: TextStyle(fontSize: 13.0, color: surfaces.primaryInk),
          decoration: InputDecoration(
            labelText: '分组备注（选填）',
            hintText: '补充分组用途说明',
            hintMaxLines: 2,
            filled: true,
            fillColor: surfaces.insetSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: surfaces.inputBorder),
            ),
          ),
        ),
        if (_errorMessage != null) ...<Widget>[
          const SizedBox(height: 8.0),
          _ModalErrorBanner(
            bannerKey: const ValueKey<String>('group_create_error_banner'),
            message: _errorMessage!,
            semantic: semantic,
          ),
        ],
        const SizedBox(height: 14.0),
        HigButton(
          key: const ValueKey<String>('group_create_submit_btn'),
          label: _isSubmitting ? '正在创建...' : '创建分组',
          isBlindHighFrequency: true,
          expandFullWidth: true,
          onPressed: _canSubmit ? _handleSubmit : null,
        ),
      ],
    );
  }
}

/// 专属业务弹窗 `#5 group_modify`（编辑财务分组 · `G-M2-03` 双基线只读锁定并原样回传 `defaultCurrency` 红线！）。
class GroupModifyModal extends StatefulWidget {
  const GroupModifyModal({
    required this.payload,
    super.key,
  });

  final GroupModifyModalPayload payload;

  @override
  State<GroupModifyModal> createState() => _GroupModifyModalState();
}

class _GroupModifyModalState extends State<GroupModifyModal> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _remarkCtrl;
  int? _selectedDefaultBookId;
  late bool _enable;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.payload.initialGroupName)
      ..addListener(_onTextChanged);
    _remarkCtrl = TextEditingController(text: widget.payload.initialRemark)
      ..addListener(_onTextChanged);
    _selectedDefaultBookId = widget.payload.initialDefaultBookId;
    _enable = widget.payload.initialEnable;
  }

  void _onTextChanged() {
    if (mounted) {
      setState(() => _errorMessage = null);
    }
  }

  @override
  void dispose() {
    _nameCtrl
      ..removeListener(_onTextChanged)
      ..dispose();
    _remarkCtrl
      ..removeListener(_onTextChanged)
      ..dispose();
    super.dispose();
  }

  bool get _isOwnerAllowed =>
      widget.payload.targetGroupRole == GroupRole.owner;

  bool get _canSubmit {
    if (_isSubmitting || !_isOwnerAllowed) {
      return false;
    }
    final String cleanName = _nameCtrl.text.trim();
    if (cleanName.isEmpty || cleanName.runes.length > 50) {
      return false;
    }
    if (_remarkCtrl.text.trim().runes.length > 512) {
      return false;
    }
    return widget.payload.lockedDefaultCurrency.trim().isNotEmpty;
  }

  Future<void> _handleSubmit() async {
    if (!_canSubmit) {
      return;
    }
    final Future<void> Function({
      required int groupId,
      required String groupName,
      required String defaultCurrency,
      required int? defaultBookId,
      required bool enable,
      required String remark,
    })? submitter = widget.payload.onSubmitModifyGroup;
    if (submitter == null) {
      widget.payload.onCompleted?.call();
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await submitter(
        groupId: widget.payload.groupId,
        groupName: _nameCtrl.text.trim(),
        // 原样回传只读锁定的非空 defaultCurrency！
        defaultCurrency: widget.payload.lockedDefaultCurrency,
        defaultBookId: _selectedDefaultBookId,
        enable: _enable,
        remark: _remarkCtrl.text.trim(),
      );
      if (mounted) {
        setState(() => _isSubmitting = false);
        widget.payload.onCompleted?.call();
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = _readableError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final List<FortuneBookSummaryDto> enabledBooks = widget
        .payload.enabledBooksInGroup
        .where((FortuneBookSummaryDto b) => b.enable)
        .toList(growable: false);

    String selectedBookSummary = '请选择默认账本';
    for (final FortuneBookSummaryDto b in enabledBooks) {
      if (b.bookId == _selectedDefaultBookId) {
        selectedBookSummary =
            '${b.bookName} · ${FbCurrencyDisplayHelper.extractCleanIsoCode(b.defaultCurrency)}';
        break;
      }
    }

    final String cleanLockedIso = FbCurrencyDisplayHelper.extractCleanIsoCode(
      widget.payload.lockedDefaultCurrency,
    );

    return Column(
      key: const ValueKey<String>('modal_group_modify_root'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // 只读锁定的 defaultCurrency 徽章卡片（严禁提供可编辑币种选择器！）
        DecoratedBox(
          key: const ValueKey<String>('group_modify_locked_currency_box'),
          decoration: BoxDecoration(
            color: surfaces.disabledContainer,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: surfaces.cardDivider),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '默认币种（只读锁定）：$cleanLockedIso',
                  key: const ValueKey<String>(
                    'group_modify_locked_currency_value',
                  ),
                  style: TextStyle(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.disabledForeground,
                  ),
                ),
                const SizedBox(height: 4.0),
                Text(
                  '分组创建后默认本位币保持固定，以确保净资产汇总口径一致。',
                  style: TextStyle(
                    fontSize: 11.0,
                    color: surfaces.secondaryInk,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12.0),
        TextField(
          key: const ValueKey<String>('group_modify_name_field'),
          controller: _nameCtrl,
          enabled: !_isSubmitting && _isOwnerAllowed,
          style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
          decoration: InputDecoration(
            labelText: '分组名称',
            hintText: '输入财务分组名称',
            hintMaxLines: 2,
            filled: true,
            fillColor: surfaces.insetSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: surfaces.inputBorder),
            ),
          ),
        ),
        if (enabledBooks.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12.0),
          FbPickerSummaryRow(
            key: const ValueKey<String>('group_modify_default_book_picker_row'),
            label: '本组默认账本',
            leadingIcon: Icons.book_outlined,
            placeholder: _selectedDefaultBookId == null,
            summaryText: selectedBookSummary,
            onTap: (_isSubmitting || !_isOwnerAllowed)
                ? null
                : () async {
                    final FbPickerOption<int>? picked =
                        await FbSearchablePickerSheet.showSingle<int>(
                      context: context,
                      title: '选择本组默认账本',
                      initialSelectedValue: _selectedDefaultBookId,
                      options: enabledBooks
                          .map(
                            (FortuneBookSummaryDto b) => FbPickerOption<int>(
                              value: b.bookId,
                              label: b.bookName,
                              trailingBadgeText:
                                  FbCurrencyDisplayHelper.extractCleanIsoCode(
                                b.defaultCurrency,
                              ),
                              optionKey: ValueKey<String>(
                                'group_modify_book_chip_${b.bookId}',
                              ),
                            ),
                          )
                          .toList(growable: false),
                      searchHintText: '搜索账本名称...',
                    );
                    if (picked != null && mounted) {
                      setState(() => _selectedDefaultBookId = picked.value);
                    }
                  },
          ),
        ],
        const SizedBox(height: 12.0),
        HigActionChip(
          key: const ValueKey<String>('group_modify_enable_chip'),
          label: _enable ? '分组状态：已启用' : '分组状态：已停用',
          selected: _enable,
          onTap: (_isSubmitting ||
                  !_isOwnerAllowed ||
                  widget.payload.isPersonalDefaultGroup)
              ? null
              : () => setState(() => _enable = !_enable),
        ),
        const SizedBox(height: 12.0),
        TextField(
          key: const ValueKey<String>('group_modify_remark_field'),
          controller: _remarkCtrl,
          enabled: !_isSubmitting && _isOwnerAllowed,
          maxLines: 2,
          style: TextStyle(fontSize: 13.0, color: surfaces.primaryInk),
          decoration: InputDecoration(
            labelText: '分组备注（选填）',
            hintText: '补充分组说明',
            hintMaxLines: 2,
            filled: true,
            fillColor: surfaces.insetSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: surfaces.inputBorder),
            ),
          ),
        ),
        if (_errorMessage != null) ...<Widget>[
          const SizedBox(height: 8.0),
          _ModalErrorBanner(
            bannerKey: const ValueKey<String>('group_modify_error_banner'),
            message: _errorMessage!,
            semantic: semantic,
          ),
        ],
        const SizedBox(height: 14.0),
        HigButton(
          key: const ValueKey<String>('group_modify_submit_btn'),
          label: _isSubmitting ? '正在保存...' : '保存设置',
          isBlindHighFrequency: true,
          expandFullWidth: true,
          onPressed: _canSubmit ? _handleSubmit : null,
        ),
      ],
    );
  }
}

/// 专属业务弹窗 `#6 group_delete_confirm`（删除财务分组高危二次确认 · 显式处理 `21006` 跨成员默认组拦截）。
class GroupDeleteConfirmModal extends StatefulWidget {
  const GroupDeleteConfirmModal({
    required this.payload,
    super.key,
  });

  final GroupDeleteConfirmModalPayload payload;

  @override
  State<GroupDeleteConfirmModal> createState() =>
      _GroupDeleteConfirmModalState();
}

class _GroupDeleteConfirmModalState extends State<GroupDeleteConfirmModal> {
  bool _isDeleting = false;
  String? _errorMessage;

  bool get _canDelete =>
      !_isDeleting &&
      widget.payload.targetGroupRole == GroupRole.owner &&
      !widget.payload.isPersonalDefaultGroup;

  Future<void> _handleConfirmDelete() async {
    if (!_canDelete) {
      return;
    }
    final Future<void> Function(int)? fn = widget.payload.onConfirmDeleteGroup;
    if (fn == null) {
      widget.payload.onCompleted?.call();
      return;
    }
    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });
    try {
      await fn(widget.payload.groupId);
      if (mounted) {
        setState(() => _isDeleting = false);
        widget.payload.onCompleted?.call();
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _isDeleting = false;
          _errorMessage = _readableError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return Column(
      key: const ValueKey<String>('modal_group_delete_confirm_root'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            color: semantic.dangerCrimson.tintSurface,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: semantic.dangerCrimson.foreground),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                BalancedCjkLabel(
                  '确认永久删除分组「${widget.payload.groupName}」？',
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.dangerCrimson.foreground,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  widget.payload.isPersonalDefaultGroup
                      ? '当前分组是您的个人默认分组，请先将其他分组设为个人默认分组后再删除。'
                      : '删除后该分组下的全部账本、资金账户与流水记录将不可恢复；若仍有协作成员将其设为默认分组，需先切换默认分组后才能删除。',
                  style: TextStyle(
                    fontSize: 12.0,
                    height: 1.4,
                    color: surfaces.primaryInk,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_errorMessage != null) ...<Widget>[
          const SizedBox(height: 10.0),
          _ModalErrorBanner(
            bannerKey: const ValueKey<String>('group_delete_error_banner'),
            message: _errorMessage!,
            semantic: semantic,
          ),
        ],
        const SizedBox(height: 14.0),
        HigButton(
          key: const ValueKey<String>('group_delete_confirm_btn'),
          label: _isDeleting ? '正在删除...' : '确认永久删除',
          variant: HigButtonVariant.danger,
          isBlindHighFrequency: true,
          expandFullWidth: true,
          onPressed: _canDelete ? _handleConfirmDelete : null,
        ),
      ],
    );
  }
}

/// 专属业务弹窗 `#7 member_remove_fallback`（移除分组成员与默认组安全切换确认 · 对齐《卷 B-02 §4.1 & §6.4 #7》）。
class MemberRemoveFallbackModal extends StatefulWidget {
  const MemberRemoveFallbackModal({
    required this.payload,
    super.key,
  });

  final MemberRemoveFallbackModalPayload payload;

  @override
  State<MemberRemoveFallbackModal> createState() =>
      _MemberRemoveFallbackModalState();
}

class _MemberRemoveFallbackModalState extends State<MemberRemoveFallbackModal> {
  bool _isRemoving = false;
  String? _errorMessage;

  bool get _canRemove =>
      !_isRemoving &&
      widget.payload.targetGroupRole == GroupRole.owner &&
      !widget.payload.isSelfMember &&
      widget.payload.userGroupRelationId > 0;

  Future<void> _handleConfirmRemove() async {
    if (!_canRemove) {
      return;
    }
    final Future<void> Function(int)? fn = widget.payload.onConfirmRemoveMember;
    if (fn == null) {
      widget.payload.onCompleted?.call();
      return;
    }
    setState(() {
      _isRemoving = true;
      _errorMessage = null;
    });
    try {
      await fn(widget.payload.userGroupRelationId);
      if (mounted) {
        setState(() => _isRemoving = false);
        widget.payload.onCompleted?.call();
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _isRemoving = false;
          _errorMessage = _readableError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final MemberRemoveFallbackModalPayload p = widget.payload;

    return Column(
      key: const ValueKey<String>('modal_member_remove_fallback_root'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            color: semantic.dangerCrimson.tintSurface,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: semantic.dangerCrimson.foreground),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                BalancedCjkLabel(
                  '确认将成员「${p.memberDisplayName}」移出分组「${p.groupName}」？',
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.dangerCrimson.foreground,
                  ),
                ),
                const SizedBox(height: 8.0),
                Text(
                  '若本分组是该成员当前的个人默认分组，移除后系统将自动为其切换至其他可用分组。',
                  key: const ValueKey<String>(
                    'member_remove_atomic_fallback_explanation',
                  ),
                  style: TextStyle(
                    fontSize: 12.0,
                    height: 1.4,
                    color: surfaces.primaryInk,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_errorMessage != null) ...<Widget>[
          const SizedBox(height: 10.0),
          _ModalErrorBanner(
            bannerKey: const ValueKey<String>('member_remove_error_banner'),
            message: _errorMessage!,
            semantic: semantic,
          ),
        ],
        const SizedBox(height: 14.0),
        HigButton(
          key: const ValueKey<String>('member_remove_confirm_btn'),
          label: _isRemoving ? '正在移除...' : '确认移除成员',
          variant: HigButtonVariant.danger,
          isBlindHighFrequency: true,
          expandFullWidth: true,
          onPressed: _canRemove ? _handleConfirmRemove : null,
        ),
      ],
    );
  }
}

/// 专属业务弹窗 `#8 book_create`（新建账本 · `G-M2-03` 核心红线：无创建期停用开关，固定只读展示服务端强制 `enable=true`！）。
class BookCreateModal extends StatefulWidget {
  const BookCreateModal({
    required this.payload,
    super.key,
  });

  final BookCreateModalPayload payload;

  @override
  State<BookCreateModal> createState() => _BookCreateModalState();
}

class _BookCreateModalState extends State<BookCreateModal> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _sortCtrl;
  late final TextEditingController _remarkCtrl;

  List<SelectOptionDto> _currencies = const <SelectOptionDto>[];
  List<SelectOptionDto> _templates = const <SelectOptionDto>[];
  List<EnabledAccountOptionDto> _accounts = const <EnabledAccountOptionDto>[];

  late String _selectedCurrencyCode;
  bool _userManuallyPickedCurrency = false;
  int? _selectedTemplateId;
  String? _templateRemark;
  int? _defaultExpenseAccId;
  int? _defaultIncomeAccId;
  int? _defaultTransferOutAccId;
  int? _defaultTransferInAccId;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController()..addListener(_onTextChanged);
    _sortCtrl = TextEditingController()..addListener(_onTextChanged);
    _remarkCtrl = TextEditingController()..addListener(_onTextChanged);
    _currencies = widget.payload.currencyOptions.isNotEmpty
        ? widget.payload.currencyOptions
        : _kFallbackCurrencyOptions;
    _templates = widget.payload.bookTemplateOptions;
    _accounts = widget.payload.enabledAccounts;
    final String inherited = widget.payload.inheritedGroupCurrency.trim();
    if (widget.payload.currencyOptions.isNotEmpty) {
      _selectedCurrencyCode =
          FbCurrencyDisplayHelper.resolveSmartDefaultWireCode(
        availableWireCodes: _currencies
            .map((SelectOptionDto c) => c.currencyCode)
            .toList(growable: false),
        activeGroupDefaultCurrency: inherited,
      );
    } else {
      _selectedCurrencyCode =
          inherited.isNotEmpty ? inherited.toUpperCase() : 'CNY';
    }
    _selectedTemplateId =
        _templates.isNotEmpty ? _templates.first.intValue : null;
    _loadOptionsIfProvided();
  }

  void _onTextChanged() {
    if (mounted) {
      setState(() => _errorMessage = null);
    }
  }

  Future<void> _loadOptionsIfProvided() async {
    final Future<
            (
              List<SelectOptionDto>,
              List<SelectOptionDto>,
              List<EnabledAccountOptionDto>
            )> Function()? loader = widget.payload.onLoadOptions;
    if (loader == null) {
      return;
    }
    try {
      final (
        List<SelectOptionDto> currs,
        List<SelectOptionDto> tmpls,
        List<EnabledAccountOptionDto> accs
      ) = await loader();
      if (!mounted) {
        return;
      }
      setState(() {
        if (currs.isNotEmpty) {
          _currencies = currs;
          if (!_userManuallyPickedCurrency) {
            _selectedCurrencyCode =
                FbCurrencyDisplayHelper.resolveSmartDefaultWireCode(
              availableWireCodes: currs
                  .map((SelectOptionDto c) => c.currencyCode)
                  .toList(growable: false),
              activeGroupDefaultCurrency: widget.payload.inheritedGroupCurrency,
            );
          }
        }
        _templates = tmpls;
        _accounts = accs;
        _selectedTemplateId ??=
            tmpls.isNotEmpty ? tmpls.first.intValue : null;
      });
      if (_selectedTemplateId != null) {
        final String? remark = await widget.payload.onLoadTemplateRemark
            ?.call(_selectedTemplateId!);
        if (mounted) {
          setState(() => _templateRemark = remark);
        }
      }
    } on Object {
      // 保留本地已有选项降级可用
    }
  }

  @override
  void dispose() {
    _nameCtrl
      ..removeListener(_onTextChanged)
      ..dispose();
    _sortCtrl
      ..removeListener(_onTextChanged)
      ..dispose();
    _remarkCtrl
      ..removeListener(_onTextChanged)
      ..dispose();
    super.dispose();
  }

  bool get _isActorAllowed =>
      widget.payload.targetGroupRole?.isAtLeastActor ?? false;

  bool get _canSubmit {
    if (_isSubmitting || !_isActorAllowed) {
      return false;
    }
    final String cleanName = _nameCtrl.text.trim();
    if (cleanName.isEmpty || cleanName.runes.length > 50) {
      return false;
    }
    if (_remarkCtrl.text.trim().runes.length > 512) {
      return false;
    }
    final String rawSort = _sortCtrl.text.trim();
    if (rawSort.isNotEmpty && int.tryParse(rawSort) == null) {
      return false;
    }
    return _selectedCurrencyCode.trim().isNotEmpty;
  }

  Future<void> _handleSubmit() async {
    if (!_canSubmit) {
      return;
    }
    final Future<void> Function({
      required int groupId,
      required String bookName,
      required String defaultCurrency,
      required int? bookTemplate,
      required int? defaultExpenseAccountId,
      required int? defaultIncomeAccountId,
      required int? defaultTransferOutAccountId,
      required int? defaultTransferInAccountId,
      required int? sort,
      required String remark,
    })? submitter = widget.payload.onSubmitCreateBook;
    if (submitter == null) {
      widget.payload.onCompleted?.call();
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final String validatedCurrency = SelectOptionDto.requireValidCurrencyCode(
        _selectedCurrencyCode,
        templates: _currencies,
      );
      final int? sortVal = _sortCtrl.text.trim().isEmpty
          ? null
          : int.tryParse(_sortCtrl.text.trim());
      await submitter(
        groupId: widget.payload.groupId,
        bookName: _nameCtrl.text.trim(),
        defaultCurrency: validatedCurrency,
        bookTemplate: _selectedTemplateId,
        defaultExpenseAccountId: _defaultExpenseAccId,
        defaultIncomeAccountId: _defaultIncomeAccId,
        defaultTransferOutAccountId: _defaultTransferOutAccId,
        defaultTransferInAccountId: _defaultTransferInAccId,
        sort: sortVal,
        remark: _remarkCtrl.text.trim(),
      );
      if (mounted) {
        setState(() => _isSubmitting = false);
        widget.payload.onCompleted?.call();
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = _readableError(e);
        });
      }
    }
  }

  String _resolveSelectedTemplateLabel() {
    for (final SelectOptionDto opt in _templates) {
      if (opt.intValue == _selectedTemplateId) {
        return opt.label;
      }
    }
    return _templates.isEmpty ? '默认分类模板' : _templates.first.label;
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final List<SelectOptionDto> quickCurrencies =
        FbCurrencyDisplayHelper.pickTopQuickOptions<SelectOptionDto>(
      allOptions: _currencies,
      wireCodeOf: (SelectOptionDto opt) => opt.currencyCode,
    );

    return Column(
      key: const ValueKey<String>('modal_book_create_root'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // 只读契约徽章：对齐 FortuneBookService.java:152，绝对不渲染任何创建期「启用/停用」可切换开关！
        DecoratedBox(
          key: const ValueKey<String>('book_create_readonly_enable_badge'),
          decoration: BoxDecoration(
            color: semantic.systemSuccessTeal.tintSurface,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: semantic.systemSuccessTeal.foreground),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Text(
              '新建账本默认启用；后续如需停用归档，可在账本管理中由分组管理员设置。',
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: semantic.systemSuccessTeal.foreground,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12.0),
        TextField(
          key: const ValueKey<String>('book_create_name_field'),
          controller: _nameCtrl,
          enabled: !_isSubmitting && _isActorAllowed,
          style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
          decoration: InputDecoration(
            labelText: '账本名称',
            hintText: '例如：家庭日常、旅行专项',
            hintMaxLines: 2,
            filled: true,
            fillColor: surfaces.insetSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: surfaces.inputBorder),
            ),
          ),
        ),
        const SizedBox(height: 12.0),
        FbPickerSummaryRow(
          key: const ValueKey<String>('book_create_currency_picker_row'),
          label: '账本本位币',
          leadingIcon: Icons.currency_exchange,
          summaryText: FbCurrencyDisplayHelper.formatDisplayLabel(
            rawCode: _selectedCurrencyCode,
          ),
          onTap: (_isSubmitting || !_isActorAllowed)
              ? null
              : () async {
                  final SelectOptionDto? picked =
                      await _showSearchableCurrencyTemplatePicker(
                    context: context,
                    title: '选择账本本位币',
                    allCurrencies: _currencies,
                    selectedWireCode: _selectedCurrencyCode,
                  );
                  if (picked != null && mounted) {
                    setState(() {
                      _userManuallyPickedCurrency = true;
                      _selectedCurrencyCode = picked.currencyCode;
                    });
                  }
                },
        ),
        if (quickCurrencies.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8.0),
          Wrap(
            key: const ValueKey<String>('book_create_currency_wrap'),
            spacing: 6.0,
            runSpacing: 6.0,
            children: quickCurrencies.map((SelectOptionDto opt) {
              final String code = opt.currencyCode;
              return HigActionChip(
                key: ValueKey<String>('book_create_currency_chip_$code'),
                label: FbCurrencyDisplayHelper.formatQuickChipLabel(
                  rawCode: code,
                  rawLabel: opt.label,
                ),
                selected: _selectedCurrencyCode == code,
                onTap: (_isSubmitting || !_isActorAllowed)
                    ? null
                    : () => setState(() {
                          _userManuallyPickedCurrency = true;
                          _selectedCurrencyCode = code;
                        }),
              );
            }).toList(growable: false),
          ),
        ],
        if (_templates.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12.0),
          FbPickerSummaryRow(
            key: const ValueKey<String>('book_create_template_picker_row'),
            label: '分类模板',
            leadingIcon: Icons.auto_stories_outlined,
            summaryText: _resolveSelectedTemplateLabel(),
            onTap: (_isSubmitting || !_isActorAllowed)
                ? null
                : () async {
                    final List<FbPickerOption<SelectOptionDto>> tmplOpts =
                        _templates
                            .where((SelectOptionDto o) => o.intValue != null)
                            .map(
                              (SelectOptionDto o) =>
                                  FbPickerOption<SelectOptionDto>(
                                value: o,
                                label: o.label,
                                optionKey: ValueKey<String>(
                                  'book_create_template_chip_${o.intValue}',
                                ),
                              ),
                            )
                            .toList(growable: false);
                    SelectOptionDto? currentTmpl;
                    for (final SelectOptionDto o in _templates) {
                      if (o.intValue == _selectedTemplateId) {
                        currentTmpl = o;
                        break;
                      }
                    }
                    final FbPickerOption<SelectOptionDto>? picked =
                        await FbSearchablePickerSheet.showSingle<
                            SelectOptionDto>(
                      context: context,
                      title: '选择账本分类模板',
                      options: tmplOpts,
                      initialSelectedValue: currentTmpl,
                      searchHintText: '搜索模板名称...',
                    );
                    if (picked != null &&
                        picked.value.intValue != null &&
                        mounted) {
                      final int tid = picked.value.intValue!;
                      setState(() => _selectedTemplateId = tid);
                      final String? r =
                          await widget.payload.onLoadTemplateRemark?.call(tid);
                      if (mounted && _selectedTemplateId == tid) {
                        setState(() => _templateRemark = r);
                      }
                    }
                  },
          ),
        ],
        if (_templateRemark != null && _templateRemark!.isNotEmpty) ...<Widget>[
          const SizedBox(height: 6.0),
          Text(
            '模板说明：$_templateRemark',
            style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
          ),
        ],
        if (_accounts.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12.0),
          _OptionalDefaultAccountSelector(
            slot: DefaultBookAccountSlot.expense,
            accounts: _accounts,
            selectedAccountId: _defaultExpenseAccId,
            enabled: !_isSubmitting && _isActorAllowed,
            onChanged: (int? next) =>
                setState(() => _defaultExpenseAccId = next),
          ),
          const SizedBox(height: 8.0),
          _OptionalDefaultAccountSelector(
            slot: DefaultBookAccountSlot.income,
            accounts: _accounts,
            selectedAccountId: _defaultIncomeAccId,
            enabled: !_isSubmitting && _isActorAllowed,
            onChanged: (int? next) =>
                setState(() => _defaultIncomeAccId = next),
          ),
          const SizedBox(height: 8.0),
          _OptionalDefaultAccountSelector(
            slot: DefaultBookAccountSlot.transferOut,
            accounts: _accounts,
            selectedAccountId: _defaultTransferOutAccId,
            enabled: !_isSubmitting && _isActorAllowed,
            onChanged: (int? next) =>
                setState(() => _defaultTransferOutAccId = next),
          ),
          const SizedBox(height: 8.0),
          _OptionalDefaultAccountSelector(
            slot: DefaultBookAccountSlot.transferIn,
            accounts: _accounts,
            selectedAccountId: _defaultTransferInAccId,
            enabled: !_isSubmitting && _isActorAllowed,
            onChanged: (int? next) =>
                setState(() => _defaultTransferInAccId = next),
          ),
        ],
        const SizedBox(height: 12.0),
        TextField(
          key: const ValueKey<String>('book_create_sort_field'),
          controller: _sortCtrl,
          enabled: !_isSubmitting && _isActorAllowed,
          keyboardType: TextInputType.number,
          style: TextStyle(fontSize: 13.0, color: surfaces.primaryInk),
          decoration: InputDecoration(
            labelText: '排序序号（选填）',
            hintText: '数字越小越靠前，例如 10',
            hintMaxLines: 2,
            filled: true,
            fillColor: surfaces.insetSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: surfaces.inputBorder),
            ),
          ),
        ),
        const SizedBox(height: 10.0),
        TextField(
          key: const ValueKey<String>('book_create_remark_field'),
          controller: _remarkCtrl,
          enabled: !_isSubmitting && _isActorAllowed,
          maxLines: 2,
          style: TextStyle(fontSize: 13.0, color: surfaces.primaryInk),
          decoration: InputDecoration(
            labelText: '账本备注（选填）',
            hintText: '补充账本用途说明',
            hintMaxLines: 2,
            filled: true,
            fillColor: surfaces.insetSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: surfaces.inputBorder),
            ),
          ),
        ),
        if (_errorMessage != null) ...<Widget>[
          const SizedBox(height: 8.0),
          _ModalErrorBanner(
            bannerKey: const ValueKey<String>('book_create_error_banner'),
            message: _errorMessage!,
            semantic: semantic,
          ),
        ],
        const SizedBox(height: 14.0),
        HigButton(
          key: const ValueKey<String>('book_create_submit_btn'),
          label: _isSubmitting ? '正在创建...' : '创建账本',
          isBlindHighFrequency: true,
          expandFullWidth: true,
          onPressed: _canSubmit ? _handleSubmit : null,
        ),
      ],
    );
  }
}

class _OptionalDefaultAccountSelector extends StatelessWidget {
  const _OptionalDefaultAccountSelector({
    required this.slot,
    required this.accounts,
    required this.selectedAccountId,
    required this.enabled,
    required this.onChanged,
  });

  final DefaultBookAccountSlot slot;
  final List<EnabledAccountOptionDto> accounts;
  final int? selectedAccountId;
  final bool enabled;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final List<EnabledAccountOptionDto> eligible = accounts
        .where((EnabledAccountOptionDto a) => a.enable && a.supportsSlot(slot))
        .toList(growable: false);

    String summary = '未指定';
    if (selectedAccountId != null) {
      for (final EnabledAccountOptionDto acc in eligible) {
        if (acc.accountId == selectedAccountId) {
          summary =
              '${acc.accountName} · ${FbCurrencyDisplayHelper.extractCleanIsoCode(acc.currencyCode)}';
          break;
        }
      }
    }

    return FbPickerSummaryRow(
      key: ValueKey<String>('book_create_${slot.name}_picker_row'),
      label: slot.labelZh,
      placeholder: selectedAccountId == null,
      summaryText: summary,
      onTap: !enabled
          ? null
          : () async {
              final FbPickerOption<int>? picked =
                  await FbSearchablePickerSheet.showSingle<int>(
                context: context,
                title: '选择${slot.labelZh}',
                initialSelectedValue: selectedAccountId,
                allowClear: true,
                clearLabel: '未指定',
                onCleared: () => onChanged(null),
                options: eligible
                    .map(
                      (EnabledAccountOptionDto acc) => FbPickerOption<int>(
                        value: acc.accountId,
                        label: acc.accountName,
                        groupLabel: acc.accountType.labelZh,
                        trailingBadgeText:
                            FbCurrencyDisplayHelper.extractCleanIsoCode(
                          acc.currencyCode,
                        ),
                        optionKey: ValueKey<String>(
                          'book_create_${slot.name}_acc_${acc.accountId}',
                        ),
                      ),
                    )
                    .toList(growable: false),
                searchHintText: '搜索账户名称或币种...',
              );
              if (picked != null) {
                onChanged(picked.value);
              }
            },
    );
  }
}

class _ModalErrorBanner extends StatelessWidget {
  const _ModalErrorBanner({
    required this.bannerKey,
    required this.message,
    required this.semantic,
  });

  final Key bannerKey;
  final String message;
  final FortuneSemanticTheme semantic;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: bannerKey,
      decoration: BoxDecoration(
        color: semantic.dangerCrimson.tintSurface,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: semantic.dangerCrimson.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Text(
          message,
          style: TextStyle(
            fontSize: 12.0,
            fontWeight: FontWeight.w600,
            color: semantic.dangerCrimson.foreground,
          ),
        ),
      ),
    );
  }
}

String _readableError(Object error) {
  if (error is FortuneFailure) {
    return error.message;
  }
  if (error is FortuneBusinessException) {
    return error.message;
  }
  return error.toString();
}

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';

/// 专属业务弹窗 `#11 balance_adjust`（资金账户余额校准 · `UI-P6A` 果味人话与时间选择器重塑 + `G-M2-03` 核心门禁）。
///
/// 【工程约束 / 防误报】
/// 1. 账本级写鉴权 `bookActorPermission(bookId)`：`VISITOR=3` 前置硬拦（`0` 网络包）；
/// 2. 必填四项 `@NotNull` 字段：`bookId`、`accountId`、`balance`、`tradeTime`（`yyyy-MM-dd HH:mm:ss`，锚定 `serverTimezone`）；
/// 3. 三场景强制置空禁提（由 `BalanceAdjustInputGuard` 驱动）：
///    ① 每次打开弹窗（`openNonce` 新建 State）；
///    ② 切换账户类型筛选胶囊（`0 全部 / 1 活期 / 2 信用 / 3 资产 / 4 贷款`）；
///    ③ 切换目标校准账户 `accountId`；
///    账户当前实际余额输入框一律 100% 重置为空字符串 `""` 并禁用提交按钮！
/// 4. 全基线前置长度校验：`title <= 50` 字符、`remark <= 512` 字符，越界 `0` 网络包拦截；
/// 5. 账本记录余额、账户选择器余额副标题、账户当前实际余额输入框 `.value` 与调平差额 100% 接入 `AmountMaskCubit` (`hideAmounts`) 掩码。
class BalanceAdjustModal extends StatefulWidget {
  const BalanceAdjustModal({
    required this.payload,
    super.key,
  });

  final BalanceAdjustModalPayload payload;

  @override
  State<BalanceAdjustModal> createState() => _BalanceAdjustModalState();
}

class _BalanceAdjustModalState extends State<BalanceAdjustModal> {
  late final BalanceAdjustInputGuard _adjustGuard;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _remarkCtrl;

  late DateTime _selectedTradeDateTime;
  late DateTime _serverTodayAnchor;

  /// `0` 表示展示全部分类，其余 `1..4` 对应 `AccountTypeEnum.code`。
  int _selectedTypeFilter = 0;
  bool _isSubmitting = false;
  String? _errorMessage;

  List<EnabledAccountOptionDto> get _allCandidates {
    final List<EnabledAccountOptionDto> base = widget.payload.candidateAccounts;
    final EnabledAccountOptionDto? initAcc = widget.payload.initialAccount;
    if (initAcc == null) {
      return base;
    }
    final bool exists = base.any(
      (EnabledAccountOptionDto a) => a.accountId == initAcc.accountId,
    );
    return exists ? base : <EnabledAccountOptionDto>[initAcc, ...base];
  }

  List<EnabledAccountOptionDto> get _filteredCandidates {
    final List<EnabledAccountOptionDto> all = _allCandidates;
    if (_selectedTypeFilter == 0) {
      return all;
    }
    return all
        .where(
          (EnabledAccountOptionDto a) =>
              a.accountType.code == _selectedTypeFilter,
        )
        .toList(growable: false);
  }

  EnabledAccountOptionDto? get _selectedAccount {
    final int? targetId = _adjustGuard.accountId;
    if (targetId == null) {
      return null;
    }
    for (final EnabledAccountOptionDto acc in _allCandidates) {
      if (acc.accountId == targetId) {
        return acc;
      }
    }
    return null;
  }

  bool get _hasBookActorPermission {
    final GroupRole? role = widget.payload.targetGroupRole;
    return role == GroupRole.owner || role == GroupRole.actor;
  }

  static DateTime _parseServerDateTime(String raw, DateTime fallback) {
    final RegExp re = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2})(?::(\d{2}))?',
    );
    final RegExpMatch? m = re.firstMatch(raw.trim());
    if (m == null) {
      return fallback;
    }
    return DateTime(
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      int.parse(m.group(3)!),
      int.parse(m.group(4)!),
      int.parse(m.group(5)!),
      int.tryParse(m.group(6) ?? '0') ?? 0,
    );
  }

  static String _twoDigits(int n) => n.toString().padLeft(2, '0');

  String _formatWireTradeTime(DateTime dt) {
    final String y = dt.year.toString().padLeft(4, '0');
    final String m = _twoDigits(dt.month);
    final String d = _twoDigits(dt.day);
    final String hh = _twoDigits(dt.hour);
    final String mm = _twoDigits(dt.minute);
    final String ss = _twoDigits(dt.second);
    return '$y-$m-$d $hh:$mm:$ss';
  }

  String _formatHumanTradeTime(DateTime dt) {
    final bool isToday = dt.year == _serverTodayAnchor.year &&
        dt.month == _serverTodayAnchor.month &&
        dt.day == _serverTodayAnchor.day;
    final String hm = '${_twoDigits(dt.hour)}:${_twoDigits(dt.minute)}';
    if (isToday) {
      return '今天 $hm';
    }
    final String y = dt.year.toString().padLeft(4, '0');
    final String m = _twoDigits(dt.month);
    final String d = _twoDigits(dt.day);
    return '$y-$m-$d $hm';
  }

  @override
  void initState() {
    super.initState();
    _adjustGuard = BalanceAdjustInputGuard();
    final EnabledAccountOptionDto? startAcc = widget.payload.initialAccount ??
        (_allCandidates.isNotEmpty ? _allCandidates.first : null);
    if (startAcc != null) {
      _selectedTypeFilter = startAcc.accountType.code;
      // 场景 ①：初次打开弹窗，强制置空 targetBalanceController ("")！
      _adjustGuard.openForAccount(
        accountType: startAcc.accountType.code,
        accountId: startAcc.accountId,
        currentBookBalance: startAcc.balance,
      );
    }

    final String serverNowStr =
        ServerClockFormatter.formatNowInServerTimezone(
      serverTimezone: widget.payload.serverTimezone,
    );
    _serverTodayAnchor = _parseServerDateTime(serverNowStr, DateTime.now());
    final String initialTime = widget.payload.initialTradeTimeText ?? serverNowStr;
    _selectedTradeDateTime =
        _parseServerDateTime(initialTime, _serverTodayAnchor);

    _titleCtrl = TextEditingController()..addListener(_clearError);
    _remarkCtrl = TextEditingController()..addListener(_clearError);
  }

  void _clearError() {
    if (mounted && _errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  @override
  void dispose() {
    _adjustGuard.dispose();
    _titleCtrl
      ..removeListener(_clearError)
      ..dispose();
    _remarkCtrl
      ..removeListener(_clearError)
      ..dispose();
    super.dispose();
  }

  /// 场景 ②：切换账户类型筛选胶囊 -> 强制清空实际余额输入框并重置提交锁！
  void _handleSwitchTypeFilter(int nextTypeFilter) {
    setState(() {
      _selectedTypeFilter = nextTypeFilter;
      _errorMessage = null;
      final List<EnabledAccountOptionDto> nextList = _filteredCandidates;
      if (nextList.isNotEmpty) {
        final EnabledAccountOptionDto first = nextList.first;
        _adjustGuard.openForAccount(
          accountType: first.accountType.code,
          accountId: first.accountId,
          currentBookBalance: first.balance,
        );
      } else {
        _adjustGuard.switchAccountType(nextTypeFilter);
      }
    });
  }

  /// 场景 ③：切换目标校准账户 -> 强制清空实际余额输入框并重置提交锁！
  void _handleSwitchTargetAccount(EnabledAccountOptionDto account) {
    setState(() {
      _errorMessage = null;
      _adjustGuard.switchTargetAccount(
        accountId: account.accountId,
        currentBookBalance: account.balance,
      );
    });
  }

  Future<void> _openTradeTimePickerSheet(BuildContext context) async {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    DateTime tempPicked = _selectedTradeDateTime;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: surfaces.sheetNeutral,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (BuildContext sheetCtx) {
        return SafeArea(
          child: SizedBox(
            height: 290.0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                HigVibrancySheetHeader(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      HigTouchTarget(
                        semanticsLabel: '取消',
                        onTap: () => Navigator.of(sheetCtx).pop(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8.0,
                            vertical: 8.0,
                          ),
                          child: Text(
                            '取消',
                            style: TextStyle(
                              fontSize: 15.0,
                              color: surfaces.secondaryInk,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        '选择校准时间',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: surfaces.primaryInk,
                        ),
                      ),
                      HigTouchTarget(
                        key: const ValueKey<String>(
                          'balance_adjust_time_picker_done_btn',
                        ),
                        semanticsLabel: '完成',
                        onTap: () {
                          setState(() {
                            _selectedTradeDateTime = tempPicked;
                            _errorMessage = null;
                          });
                          Navigator.of(sheetCtx).pop();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8.0,
                            vertical: 8.0,
                          ),
                          child: Text(
                            '完成',
                            style: TextStyle(
                              fontSize: 15.0,
                              fontWeight: FontWeight.w700,
                              color: semantic.focusBlue.foreground,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: CupertinoTheme(
                    data: CupertinoThemeData(
                      brightness: semantic.brightness,
                      textTheme: CupertinoTextThemeData(
                        dateTimePickerTextStyle: TextStyle(
                          fontSize: 18.0,
                          color: surfaces.primaryInk,
                        ),
                      ),
                    ),
                    child: CupertinoDatePicker(
                      key: const ValueKey<String>(
                        'balance_adjust_cupertino_date_picker',
                      ),
                      initialDateTime: _selectedTradeDateTime,
                      use24hFormat: true,
                      onDateTimeChanged: (DateTime next) {
                        tempPicked = next;
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleSubmit({required bool hideAmounts}) async {
    if (_isSubmitting) {
      return;
    }
    if (!_hasBookActorPermission) {
      setState(() {
        _errorMessage = '当前为访客只读身份，无法执行账户余额校准';
      });
      return;
    }
    final int? bookId = widget.payload.bookId;
    if (bookId == null || bookId <= 0) {
      setState(() {
        _errorMessage = '请先选择有效的入账账本后再校准余额';
      });
      return;
    }
    if (!_adjustGuard.canSubmit(hideAmounts: hideAmounts)) {
      return;
    }
    final int? accountId = _adjustGuard.accountId;
    final DecimalMoney? targetBalance = _adjustGuard.parsedTargetBalance;
    if (accountId == null || targetBalance == null) {
      return;
    }

    final String cleanTradeTime = _formatWireTradeTime(_selectedTradeDateTime);
    if (!ServerClockFormatter.isValidTradeTime(cleanTradeTime)) {
      setState(() {
        _errorMessage = '请选择有效的校准时间';
      });
      return;
    }
    final String cleanTitle = _titleCtrl.text.trim();
    if (cleanTitle.runes.length > 50) {
      setState(() {
        _errorMessage = '余额校准标题长度不能超过 50 个字符';
      });
      return;
    }
    final String cleanRemark = _remarkCtrl.text.trim();
    if (cleanRemark.runes.length > 512) {
      setState(() {
        _errorMessage = '余额校准备注长度不能超过 512 个字符';
      });
      return;
    }

    final Future<void> Function({
      required int bookId,
      required int accountId,
      required DecimalMoney targetBalance,
      required String tradeTime,
      String? title,
      String? remark,
    })? submitter = widget.payload.onSubmitBalanceAdjust;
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
        bookId: bookId,
        accountId: accountId,
        targetBalance: targetBalance,
        tradeTime: cleanTradeTime,
        title: cleanTitle.isEmpty ? null : cleanTitle,
        remark: cleanRemark.isEmpty ? null : cleanRemark,
      );
      if (mounted) {
        setState(() => _isSubmitting = false);
        widget.payload.onCompleted?.call();
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = _formatReadableError(e);
        });
      }
    }
  }

  static String _formatReadableError(Object error) {
    if (error is FortuneFailure) {
      return error.message;
    }
    if (error is FortuneBusinessException) {
      return error.message;
    }
    return error.toString();
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    const List<(int, String)> typeFilters = <(int, String)>[
      (0, '全部类型'),
      (1, '活期账户'),
      (2, '信用账户'),
      (3, '资产账户'),
      (4, '贷款账户'),
    ];

    return ListenableBuilder(
      listenable: _adjustGuard,
      builder: (BuildContext context, _) {
        return BlocBuilder<AmountMaskCubit, AmountMaskState>(
          builder: (BuildContext context, AmountMaskState maskState) {
            final EnabledAccountOptionDto? currentAcc = _selectedAccount;
            final String cleanedCurrentPrefix =
                FbCurrencyDisplayHelper.extractCleanIsoCode(
              currentAcc?.currencyCode ?? 'CNY',
            );
            final String currencyPrefix =
                cleanedCurrentPrefix.isEmpty ? 'CNY' : cleanedCurrentPrefix;
            final DecimalMoney? delta = _adjustGuard.computedDelta;
            final int? bookId = widget.payload.bookId;
            final AmountPrivacyMasker masker =
                AmountPrivacyMasker(hideAmounts: maskState.hideAmounts);

            final bool canPressSubmit = !_isSubmitting &&
                _hasBookActorPermission &&
                bookId != null &&
                bookId > 0 &&
                _adjustGuard.canSubmit(hideAmounts: maskState.hideAmounts);

            return Column(
              key: const ValueKey<String>('modal_balance_adjust_root'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                DecoratedBox(
                  key: const ValueKey<String>('balance_adjust_book_scope_badge'),
                  decoration: BoxDecoration(
                    color: (bookId != null && bookId > 0)
                        ? semantic.focusBlue.tintSurface
                        : semantic.dangerCrimson.tintSurface,
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Text(
                      (bookId != null && bookId > 0)
                          ? '差额调整记录将自动记入当前账本'
                          : '尚未选择当前账本，暂不可提交余额校准',
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color: (bookId != null && bookId > 0)
                            ? semantic.focusBlue.foreground
                            : semantic.dangerCrimson.foreground,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12.0),
                Wrap(
                  key: const ValueKey<String>('balance_adjust_type_filter_wrap'),
                  spacing: 8.0,
                  runSpacing: 8.0,
                  children: typeFilters.map(((int, String) item) {
                    return HigActionChip(
                      key: ValueKey<String>(
                        'balance_adjust_type_chip_${item.$1}',
                      ),
                      label: item.$2,
                      selected: _selectedTypeFilter == item.$1,
                      onTap: _isSubmitting
                          ? null
                          : () => _handleSwitchTypeFilter(item.$1),
                    );
                  }).toList(growable: false),
                ),
                const SizedBox(height: 12.0),
                if (_filteredCandidates.isEmpty)
                  Text(
                    '该分类下暂无可校准的启用账户',
                    style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                  )
                else
                  FbPickerSummaryRow(
                    key: const ValueKey<String>(
                      'balance_adjust_account_picker_row',
                    ),
                    label: '校准账户',
                    leadingWidget: currentAcc == null
                        ? null
                        : FbAccountBrandAvatar(
                            icon: currentAcc.icon,
                            accountName: currentAcc.accountName,
                            cardNo: currentAcc.cardNo,
                            accountTypeCode: currentAcc.accountType.code,
                          ),
                    summaryText: currentAcc == null
                        ? '请选择账户'
                        : '${currentAcc.accountName} · $currencyPrefix',
                    onTap: _isSubmitting
                        ? null
                        : () async {
                            final FbPickerOption<EnabledAccountOptionDto>?
                                picked = await FbSearchablePickerSheet
                                    .showSingle<EnabledAccountOptionDto>(
                              context: context,
                              title: '选择校准账户',
                              initialSelectedValue: currentAcc,
                              options: _filteredCandidates.map(
                                (EnabledAccountOptionDto acc) {
                                  final String cleanIso =
                                      FbCurrencyDisplayHelper
                                          .extractCleanIsoCode(
                                    acc.currencyCode,
                                  );
                                  final String effIso =
                                      cleanIso.isEmpty ? 'CNY' : cleanIso;
                                  final String balanceShown =
                                      maskState.hideAmounts
                                          ? AmountPrivacyMasker.maskedToken
                                          : '$effIso ${acc.balance.toWireFixed2()}';
                                  return FbPickerOption<
                                      EnabledAccountOptionDto>(
                                    value: acc,
                                    label: acc.accountName,
                                    groupLabel: acc.accountType.labelZh,
                                    trailingBadgeText: effIso,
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
                                      currencyPrefix: effIso,
                                      style: const TextStyle(fontSize: 11.5),
                                    ),
                                    optionKey: ValueKey<String>(
                                      'balance_adjust_account_option_${acc.accountId}',
                                    ),
                                    semanticsLabel: masker.formatSemanticsLabel(
                                      visibleLabel:
                                          '${acc.accountName}，余额 $balanceShown',
                                    ),
                                  );
                                },
                              ).toList(growable: false),
                              searchHintText: '搜索账户名称或币种...',
                            );
                            if (picked != null && mounted) {
                              _handleSwitchTargetAccount(picked.value);
                            }
                          },
                  ),
                const SizedBox(height: 12.0),
                HigGroupedSectionCard(
                  key: const ValueKey<String>('balance_adjust_preview_card'),
                  backgroundColor: surfaces.insetSurface,
                  squircleRadius: 20.0,
                  child: Padding(
                    padding: const EdgeInsets.all(14.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8.0,
                          runSpacing: 4.0,
                          children: <Widget>[
                            Text(
                              '账本记录余额',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: surfaces.secondaryInk,
                              ),
                            ),
                            SensitiveAmountText(
                              key: const ValueKey<String>(
                                'balance_adjust_current_balance_text',
                              ),
                              money: _adjustGuard.currentBookBalance,
                              currencyPrefix: currencyPrefix,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8.0),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8.0,
                          runSpacing: 4.0,
                          children: <Widget>[
                            Text(
                              '预计调整差额',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: surfaces.secondaryInk,
                              ),
                            ),
                            if (delta != null)
                              SensitiveAmountText(
                                key: const ValueKey<String>(
                                  'balance_adjust_delta_amount_text',
                                ),
                                money: delta,
                                currencyPrefix: currencyPrefix,
                                forcePlusSign: true,
                                tone: delta.isPositive
                                    ? AmountSemanticTone.positiveInflow
                                    : (delta.isNegative
                                        ? AmountSemanticTone.negativeOutflow
                                        : AmountSemanticTone.neutral),
                              )
                            else
                              Text(
                                maskState.hideAmounts
                                    ? '$currencyPrefix ${AmountPrivacyMasker.maskedToken}'
                                    : '输入实际余额后自动计算',
                                key: const ValueKey<String>(
                                  'balance_adjust_delta_placeholder',
                                ),
                                style: TextStyle(
                                  fontSize: 12.0,
                                  color: surfaces.mutedInk,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12.0),
                HigGroupedSectionCard(
                  backgroundColor: surfaces.insetSurface,
                  squircleRadius: 20.0,
                  child: Column(
                    children: <Widget>[
                      SensitiveAmountField(
                        key: const ValueKey<String>(
                          'balance_adjust_target_balance_field',
                        ),
                        controller: _adjustGuard.targetBalanceController,
                        currencyPrefix: currencyPrefix,
                        enabled: !_isSubmitting && _hasBookActorPermission,
                        embeddedInGroupedCard: true,
                        labelText: '账户当前实际余额',
                        hintText: '输入核对后的实际余额',
                      ),
                      const HigInsetHairline(
                        indent: HigCupertinoMetrics.plainRowHairlineIndent,
                      ),
                      HigCupertinoPressableRow(
                        rowKey: const ValueKey<String>(
                          'balance_adjust_trade_time_picker_row',
                        ),
                        semanticsLabel:
                            '校准时间 ${_formatHumanTradeTime(_selectedTradeDateTime)}',
                        onTap: (!_isSubmitting && _hasBookActorPermission)
                            ? () => _openTradeTimePickerSheet(context)
                            : null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14.0,
                            vertical: 12.0,
                          ),
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8.0,
                            runSpacing: 4.0,
                            children: <Widget>[
                              BalancedCjkLabel(
                                '校准时间',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  color: surfaces.primaryInk,
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    _formatHumanTradeTime(
                                      _selectedTradeDateTime,
                                    ),
                                    key: const ValueKey<String>(
                                      'balance_adjust_trade_time_display_text',
                                    ),
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: surfaces.secondaryInk,
                                      fontFeatures:
                                          HigTextStyles.tabularFigureFeatures,
                                    ),
                                  ),
                                  const SizedBox(width: 4.0),
                                  const HigCupertinoChevron(),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const HigInsetHairline(
                        indent: HigCupertinoMetrics.plainRowHairlineIndent,
                      ),
                      HigCupertinoTextFieldRow(
                        textFieldKey: const ValueKey<String>(
                          'balance_adjust_title_field',
                        ),
                        controller: _titleCtrl,
                        enabled: !_isSubmitting && _hasBookActorPermission,
                        label: '校准标题',
                        hintText: '选填，留空使用默认标题',
                      ),
                      const HigInsetHairline(
                        indent: HigCupertinoMetrics.plainRowHairlineIndent,
                      ),
                      HigCupertinoTextFieldRow(
                        textFieldKey: const ValueKey<String>(
                          'balance_adjust_remark_field',
                        ),
                        controller: _remarkCtrl,
                        enabled: !_isSubmitting && _hasBookActorPermission,
                        maxLines: 2,
                        label: '校准备注',
                        hintText: '选填，补充差异原因说明',
                      ),
                    ],
                  ),
                ),
                if (maskState.hideAmounts) ...<Widget>[
                  const SizedBox(height: 8.0),
                  Text(
                    '当前处于金额隐藏防窥模式，请先切换为「显示金额」核对实际余额后再提交校准。',
                    style: TextStyle(
                      fontSize: 12.0,
                      color: semantic.pendingAmber.foreground,
                    ),
                  ),
                ],
                if (_errorMessage != null) ...<Widget>[
                  const SizedBox(height: 10.0),
                  DecoratedBox(
                    key: const ValueKey<String>('balance_adjust_error_banner'),
                    decoration: BoxDecoration(
                      color: semantic.dangerCrimson.tintSurface,
                      borderRadius: BorderRadius.circular(10.0),
                      border: Border.all(
                        color: semantic.dangerCrimson.foreground,
                      ),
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
                const SizedBox(height: 14.0),
                HigButton(
                  key: const ValueKey<String>('balance_adjust_submit_btn'),
                  label: _isSubmitting ? '正在提交余额校准…' : '确认校准余额',
                  isBlindHighFrequency: true,
                  expandFullWidth: true,
                  onPressed: canPressSubmit
                      ? () => _handleSubmit(hideAmounts: maskState.hideAmounts)
                      : null,
                ),
              ],
            );
          },
        );
      },
    );
  }
}

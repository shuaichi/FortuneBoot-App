import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/bills/application/bills_stream_cubit.dart';
import 'package:fortuneboot/features/bills/data/bills_models_and_service.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// `UI-P13` Apple HIG 关联退款红字冲销入账面板（`POST /fortune/bill/refund`）。
class FbBillRefundModalSheet extends StatefulWidget {
  const FbBillRefundModalSheet({
    required this.sourceExpenseBill,
    required this.availableAccounts,
    required this.currencyPrefix,
    required this.onSubmitRefund,
    this.initialTradeTime,
    super.key,
  });

  final FortuneBillDto sourceExpenseBill;
  final List<EnabledAccountOptionDto> availableAccounts;
  final String currencyPrefix;
  final String? initialTradeTime;
  final Future<void> Function(BillRefundCreateCommand command) onSubmitRefund;

  static Future<bool?> show({
    required BuildContext context,
    required FortuneBillDto sourceExpenseBill,
    required List<EnabledAccountOptionDto> availableAccounts,
    required String currencyPrefix,
    required Future<void> Function(BillRefundCreateCommand command)
        onSubmitRefund,
    String? initialTradeTime,
  }) {
    final AmountMaskCubit? maybeMask = _tryReadMaskCubit(context);
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: false,
      elevation: 0.0,
      backgroundColor: HigColorTokens.oledCanvasDark.withValues(alpha: 0.0),
      builder: (BuildContext sheetCtx) {
        final Widget sheet = FbBillRefundModalSheet(
          sourceExpenseBill: sourceExpenseBill,
          availableAccounts: availableAccounts,
          currencyPrefix: currencyPrefix,
          initialTradeTime: initialTradeTime,
          onSubmitRefund: onSubmitRefund,
        );
        if (maybeMask != null) {
          return BlocProvider<AmountMaskCubit>.value(
            value: maybeMask,
            child: sheet,
          );
        }
        return sheet;
      },
    );
  }

  static AmountMaskCubit? _tryReadMaskCubit(BuildContext context) {
    try {
      return context.read<AmountMaskCubit>();
    } on Object {
      return null;
    }
  }

  @override
  State<FbBillRefundModalSheet> createState() => _FbBillRefundModalSheetState();
}

class _FbBillRefundModalSheetState extends State<FbBillRefundModalSheet> {
  late final TextEditingController _amountController;
  late final TextEditingController _timeController;
  late final TextEditingController _titleController;
  late final TextEditingController _remarkController;

  int? _selectedAccountId;
  bool _isSubmitting = false;
  String? _errorMessage;
  bool _didInitLocalizedTitle = false;

  DecimalMoney get _maxRemaining =>
      widget.sourceExpenseBill.effectiveRefundableRemaining;

  List<EnabledAccountOptionDto> get _selectableAccounts {
    final List<EnabledAccountOptionDto> filtered = <EnabledAccountOptionDto>[
      for (final EnabledAccountOptionDto acc in widget.availableAccounts)
        if (acc.supportsQuickAddDirection(13)) acc,
    ];
    final int? origId = widget.sourceExpenseBill.accountId;
    if (origId != null &&
        origId > 0 &&
        !filtered.any((EnabledAccountOptionDto a) => a.accountId == origId)) {
      filtered.insert(
        0,
        EnabledAccountOptionDto(
          accountId: origId,
          groupId: 0,
          accountName: widget.sourceExpenseBill.accountName.trim().isNotEmpty
              ? widget.sourceExpenseBill.accountName.trim()
              : '#$origId',
          accountType: AccountTypeEnum.current,
          currencyCode: widget.sourceExpenseBill.currencyCode,
        ),
      );
    }
    return filtered;
  }

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: _maxRemaining.toWireFixed2(),
    );
    final DateTime now = DateTime.now();
    final String defaultNow =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
    _timeController = TextEditingController(
      text: widget.initialTradeTime ?? defaultNow,
    );
    _titleController = TextEditingController();
    _remarkController = TextEditingController();

    final List<EnabledAccountOptionDto> opts = _selectableAccounts;
    final int? origId = widget.sourceExpenseBill.accountId;
    if (origId != null &&
        opts.any((EnabledAccountOptionDto a) => a.accountId == origId)) {
      _selectedAccountId = origId;
    } else if (opts.isNotEmpty) {
      _selectedAccountId = opts.first.accountId;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitLocalizedTitle) {
      _didInitLocalizedTitle = true;
      final String baseTitle = widget.sourceExpenseBill.title.trim().isNotEmpty
          ? widget.sourceExpenseBill.title.trim()
          : '#${widget.sourceExpenseBill.billId}';
      _titleController.text = context.t(
        'bills.refund.default_title_prefix',
        <String, Object?>{'p0': baseTitle},
      );
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _timeController.dispose();
    _titleController.dispose();
    _remarkController.dispose();
    super.dispose();
  }

  static String _generateRequestId() {
    final math.Random rng = math.Random();
    final List<int> bytes =
        List<int>.generate(16, (_) => rng.nextInt(256), growable: false);
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    return '${hex(bytes[0])}${hex(bytes[1])}${hex(bytes[2])}${hex(bytes[3])}-'
        '${hex(bytes[4])}${hex(bytes[5])}-'
        '${hex(bytes[6])}${hex(bytes[7])}-'
        '${hex(bytes[8])}${hex(bytes[9])}-'
        '${hex(bytes[10])}${hex(bytes[11])}${hex(bytes[12])}${hex(bytes[13])}${hex(bytes[14])}${hex(bytes[15])}';
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting) {
      return;
    }
    final DecimalMoney? parsedAmount =
        DecimalMoney.tryParse(_amountController.text.trim().replaceAll(',', ''));
    if (parsedAmount == null ||
        !parsedAmount.isPositive ||
        parsedAmount.compareTo(_maxRemaining) > 0) {
      setState(() {
        _errorMessage = context.t('bills.refund.err_amount_invalid');
      });
      return;
    }
    final int? accountId = _selectedAccountId;
    if (accountId == null || accountId <= 0) {
      setState(() {
        _errorMessage = context.t('bills.refund.err_account_required');
      });
      return;
    }

    final FortuneBillDto src = widget.sourceExpenseBill;
    final int? firstCatId = src.categoryAmountPair.isNotEmpty
        ? src.categoryAmountPair.first.categoryId
        : null;
    final List<int> inheritedTags = <int>[
      for (final BillTagItemDto t in src.tagList)
        if (t.tagId > 0) t.tagId,
    ];
    final BillRefundCreateCommand cmd = BillRefundCreateCommand(
      bookId: src.bookId,
      refundOfBillId: src.billId,
      accountId: accountId,
      amount: parsedAmount,
      convertedAmount: parsedAmount,
      tradeTime: _timeController.text.trim(),
      title: _titleController.text.trim().isNotEmpty
          ? _titleController.text.trim()
          : '退款 · ${src.title}',
      categoryId: (firstCatId != null && firstCatId > 0) ? firstCatId : null,
      tagIds: inheritedTags,
      payeeId: (src.payeeId != null && src.payeeId! > 0) ? src.payeeId : null,
      include: src.include,
      remark: _remarkController.text.trim(),
      requestId: _generateRequestId(),
    );

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await widget.onSubmitRefund(cmd);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } on FortuneBusinessException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSubmitting = false;
        _errorMessage = e.message;
      });
    } on ValidationFailure catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSubmitting = false;
        _errorMessage = e.message;
      });
    } on Object catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSubmitting = false;
        _errorMessage = '$e';
      });
    }
  }

  Widget _buildInsetField({
    required FortuneSurfacePalette surfaces,
    required String label,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            fontSize: 12.0,
            fontWeight: FontWeight.w600,
            color: surfaces.secondaryInk,
          ),
        ),
        const SizedBox(height: 6.0),
        DecoratedBox(
          decoration: BoxDecoration(
            color: surfaces.cardPrimary,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: surfaces.inputBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
            child: child,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final FortuneBillDto src = widget.sourceExpenseBill;
    final List<EnabledAccountOptionDto> accounts = _selectableAccounts;
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      key: ValueKey<String>('bill_refund_modal_sheet_${src.billId}'),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: HigDismissibleSheetSurface(
        enabled: !_isSubmitting,
        animateExitBeforeDismiss: false,
        onDismiss: () => Navigator.of(context).pop(false),
        child: Material(
          color: surfaces.sheetNeutral,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(24.0)),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16.0, 10.0, 16.0, 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Padding(
                  padding: EdgeInsets.only(bottom: 10.0),
                  child: HigSheetGrabber(),
                ),
                HigSheetDragHeaderRegion(
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          context.t('bills.refund.sheet_title'),
                          style: TextStyle(
                            fontSize: 17.0,
                            fontWeight: FontWeight.w700,
                            color: surfaces.headlineInk,
                          ),
                        ),
                      ),
                      HigTouchTarget(
                        key: const ValueKey<String>('bill_refund_modal_close_btn'),
                        semanticsLabel: context.t('bills.refund.sheet_title'),
                        onTap: _isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(false),
                        child: Icon(
                          Icons.close_rounded,
                          size: 20.0,
                          color: surfaces.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 10.0),
            // 顶部原支出摘要卡 + 一键全额退回胶囊
            DecoratedBox(
              key: const ValueKey<String>('bill_refund_orig_summary_card'),
              decoration: BoxDecoration(
                color: surfaces.cardPrimary,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(color: surfaces.cardDivider),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8.0,
                      runSpacing: 6.0,
                      children: <Widget>[
                        Text(
                          src.title.trim().isNotEmpty
                              ? src.title.trim()
                              : '#${src.billId}',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: surfaces.primaryInk,
                          ),
                        ),
                        Material(
                          color: semantic.systemSuccessTeal.tintSurface,
                          borderRadius: BorderRadius.circular(12.0),
                          child: InkWell(
                            key: const ValueKey<String>(
                              'bill_refund_fill_full_btn',
                            ),
                            borderRadius: BorderRadius.circular(12.0),
                            onTap: () {
                              setState(() {
                                _amountController.text =
                                    _maxRemaining.toWireFixed2();
                                _errorMessage = null;
                              });
                            },
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minWidth: 44.0,
                                minHeight: 44.0,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12.0,
                                  vertical: 8.0,
                                ),
                                child: Center(
                                  widthFactor: 1.0,
                                  child: Text(
                                    context.t('bills.refund.fill_full_btn'),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color:
                                          semantic.systemSuccessTeal.foreground,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10.0),
                    Wrap(
                      spacing: 16.0,
                      runSpacing: 8.0,
                      children: <Widget>[
                        _SummaryMetricItem(
                          label: context.t('bills.refund.orig_amount_label'),
                          money: src.amount.abs(),
                          currencyPrefix: widget.currencyPrefix,
                          valueColor: surfaces.primaryInk,
                          labelColor: surfaces.mutedInk,
                        ),
                        _SummaryMetricItem(
                          label:
                              context.t('bills.refund.refunded_amount_label'),
                          money: src.effectiveRefundedAmount.abs(),
                          currencyPrefix: widget.currencyPrefix,
                          valueColor: surfaces.secondaryInk,
                          labelColor: surfaces.mutedInk,
                        ),
                        _SummaryMetricItem(
                          key: const ValueKey<String>(
                            'bill_refund_remaining_max_metric',
                          ),
                          label: context.t('bills.refund.remaining_max_label'),
                          money: _maxRemaining,
                          currencyPrefix: widget.currencyPrefix,
                          valueColor: semantic.systemSuccessTeal.foreground,
                          labelColor: surfaces.mutedInk,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14.0),
            _buildInsetField(
              surfaces: surfaces,
              label: context.t('bills.refund.amount_field_label'),
              child: TextField(
                key: const ValueKey<String>('bill_refund_amount_input'),
                controller: _amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(
                  fontSize: 16.0,
                  fontWeight: FontWeight.w700,
                  color: surfaces.primaryInk,
                ),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  prefixText: '${widget.currencyPrefix} ',
                  hintText: context.t('bills.refund.amount_field_hint'),
                ),
              ),
            ),
            const SizedBox(height: 12.0),
            Text(
              context.t('bills.refund.account_field_label'),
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
                for (final EnabledAccountOptionDto acc in accounts)
                  Builder(
                    builder: (BuildContext context) {
                      final bool selected =
                          acc.accountId == _selectedAccountId;
                      return Material(
                        color: selected
                            ? semantic.focusBlue.tintSurface
                            : surfaces.cardPrimary,
                        borderRadius: BorderRadius.circular(12.0),
                        child: InkWell(
                          key: ValueKey<String>(
                            'bill_refund_account_option_${acc.accountId}',
                          ),
                          borderRadius: BorderRadius.circular(12.0),
                          onTap: () => setState(
                            () => _selectedAccountId = acc.accountId,
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 44.0,
                              minHeight: 44.0,
                            ),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12.0),
                                border: Border.all(
                                  color: selected
                                      ? semantic.focusBlue.foreground
                                      : surfaces.cardDivider,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12.0,
                                  vertical: 8.0,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      selected
                                          ? Icons.check_circle_rounded
                                          : Icons
                                              .account_balance_wallet_outlined,
                                      size: 16.0,
                                      color: selected
                                          ? semantic.focusBlue.foreground
                                          : surfaces.mutedInk,
                                    ),
                                    const SizedBox(width: 6.0),
                                    Flexible(
                                      child: Text(
                                        acc.accountName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: selected
                                              ? semantic.focusBlue.foreground
                                              : surfaces.primaryInk,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12.0),
            _buildInsetField(
              surfaces: surfaces,
              label: context.t('bills.refund.time_field_label'),
              child: TextField(
                key: const ValueKey<String>('bill_refund_time_input'),
                controller: _timeController,
                style: TextStyle(fontSize: 13.5, color: surfaces.primaryInk),
                decoration: const InputDecoration(border: InputBorder.none),
              ),
            ),
            const SizedBox(height: 12.0),
            _buildInsetField(
              surfaces: surfaces,
              label: context.t('bills.refund.title_field_label'),
              child: TextField(
                key: const ValueKey<String>('bill_refund_title_input'),
                controller: _titleController,
                style: TextStyle(fontSize: 13.5, color: surfaces.primaryInk),
                decoration: const InputDecoration(border: InputBorder.none),
              ),
            ),
            const SizedBox(height: 12.0),
            _buildInsetField(
              surfaces: surfaces,
              label: context.t('bills.refund.remark_field_label'),
              child: TextField(
                key: const ValueKey<String>('bill_refund_remark_input'),
                controller: _remarkController,
                style: TextStyle(fontSize: 13.5, color: surfaces.primaryInk),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: context.t('bills.refund.remark_field_hint'),
                ),
              ),
            ),
            if (_errorMessage != null &&
                _errorMessage!.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 10.0),
              DecoratedBox(
                key: const ValueKey<String>('bill_refund_error_banner'),
                decoration: BoxDecoration(
                  color: semantic.dangerCrimson.tintSurface,
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: semantic.dangerCrimson.foreground,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16.0),
            Material(
              color: semantic.systemSuccessTeal.solidFill,
              borderRadius: BorderRadius.circular(14.0),
              child: InkWell(
                key: const ValueKey<String>('bill_refund_submit_btn'),
                borderRadius: BorderRadius.circular(14.0),
                onTap: _isSubmitting ? null : _handleSubmit,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 48.0,
                    minHeight: 48.0,
                  ),
                  child: Center(
                    child: Text(
                      _isSubmitting
                          ? context.t('bills.refund.submitting_btn')
                          : context.t('bills.refund.submit_btn'),
                      style: TextStyle(
                        fontSize: 15.0,
                        fontWeight: FontWeight.w700,
                        color: semantic.systemSuccessTeal.onSolidForeground,
                      ),
                    ),
                  ),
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
}

class _SummaryMetricItem extends StatelessWidget {
  const _SummaryMetricItem({
    required this.label,
    required this.money,
    required this.currencyPrefix,
    required this.valueColor,
    required this.labelColor,
    super.key,
  });

  final String label;
  final DecimalMoney money;
  final String currencyPrefix;
  final Color valueColor;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(fontSize: 11.5, color: labelColor),
        ),
        const SizedBox(height: 2.0),
        SensitiveAmountText(
          money: money,
          currencyPrefix: currencyPrefix,
          style: TextStyle(
            fontSize: 14.0,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

/// 账单详情 Sheet 关联退款双向穿透区块（原支出单展示 `GET /fortune/bill/{bookId}/{billId}/refunds` 关联退款列表，退款单展示 `关联原支出：<标题> ›` 跳回按钮）。
class FbBillDetailLinkedRefundSection extends StatefulWidget {
  const FbBillDetailLinkedRefundSection({
    required this.bill,
    required this.cubit,
    required this.currencyPrefix,
    required this.onJumpToLinkedBill,
    super.key,
  });

  final FortuneBillDto bill;
  final BillsStreamCubit cubit;
  final String currencyPrefix;
  final ValueChanged<FortuneBillDto> onJumpToLinkedBill;

  @override
  State<FbBillDetailLinkedRefundSection> createState() =>
      _FbBillDetailLinkedRefundSectionState();
}

class _FbBillDetailLinkedRefundSectionState
    extends State<FbBillDetailLinkedRefundSection> {
  Future<List<FortuneBillDto>>? _refundsFuture;

  @override
  void initState() {
    super.initState();
    if (widget.bill.hasRefundActivity) {
      _refundsFuture = widget.cubit.fetchLinkedRefunds(widget.bill.billId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final FortuneBillDto bill = widget.bill;

    if (bill.isRefundBill &&
        bill.refundOfBillId != null &&
        bill.refundOfBillId! > 0) {
      final int origId = bill.refundOfBillId!;
      final FortuneBillDto? loadedOrig =
          widget.cubit.findLoadedBillById(origId);
      final String origTitle =
          (bill.refundOfBillTitle != null &&
                  bill.refundOfBillTitle!.trim().isNotEmpty)
              ? bill.refundOfBillTitle!.trim()
              : (loadedOrig?.title.trim().isNotEmpty == true
                  ? loadedOrig!.title.trim()
                  : context.t(
                      'bills.refund.origin_expense_fallback',
                      <String, Object?>{'p0': origId},
                    ));
      return Padding(
        padding: const EdgeInsets.only(top: 12.0),
        child: Material(
          color: semantic.systemSuccessTeal.tintSurface,
          borderRadius: BorderRadius.circular(14.0),
          child: InkWell(
            key: ValueKey<String>('bill_detail_jump_origin_$origId'),
            borderRadius: BorderRadius.circular(14.0),
            onTap: loadedOrig == null
                ? null
                : () => widget.onJumpToLinkedBill(loadedOrig),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: 48.0,
                minHeight: 48.0,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14.0,
                  vertical: 10.0,
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.reply_rounded,
                      size: 18.0,
                      color: semantic.systemSuccessTeal.foreground,
                    ),
                    const SizedBox(width: 8.0),
                    Expanded(
                      child: Text(
                        context.t(
                          'bills.refund.origin_expense_row',
                          <String, Object?>{'p0': origTitle},
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w700,
                          color: semantic.systemSuccessTeal.foreground,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18.0,
                      color: semantic.systemSuccessTeal.foreground,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (!bill.hasRefundActivity || _refundsFuture == null) {
      return const SizedBox.shrink();
    }

    return FutureBuilder<List<FortuneBillDto>>(
      future: _refundsFuture,
      builder: (
        BuildContext context,
        AsyncSnapshot<List<FortuneBillDto>> snap,
      ) {
        if (snap.connectionState == ConnectionState.waiting) {
          return Padding(
            padding: const EdgeInsets.only(top: 10.0),
            child: Text(
              context.t('bills.refund.linked_list_loading'),
              style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
            ),
          );
        }
        final List<FortuneBillDto> list =
            snap.data ?? const <FortuneBillDto>[];
        if (list.isEmpty) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(top: 12.0),
          child: DecoratedBox(
            key: ValueKey<String>(
              'bill_detail_linked_refunds_card_${bill.billId}',
            ),
            decoration: BoxDecoration(
              color: surfaces.cardPrimary,
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(color: surfaces.cardDivider),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    context.t('bills.refund.linked_list_header'),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: surfaces.secondaryInk,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  for (final FortuneBillDto r in list)
                    Material(
                      color: surfaces.subtleRowSurface,
                      borderRadius: BorderRadius.circular(10.0),
                      child: InkWell(
                        key: ValueKey<String>(
                          'bill_detail_linked_refund_row_${r.billId}',
                        ),
                        borderRadius: BorderRadius.circular(10.0),
                        onTap: () => widget.onJumpToLinkedBill(r),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 44.0,
                            minHeight: 44.0,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10.0,
                              vertical: 8.0,
                            ),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        r.title.trim().isNotEmpty
                                            ? r.title.trim()
                                            : context.t(
                                                'bills.refund.badge_refund_bill',
                                              ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13.0,
                                          fontWeight: FontWeight.w600,
                                          color: surfaces.primaryInk,
                                        ),
                                      ),
                                      if (r.tradeTime.trim().isNotEmpty)
                                        Text(
                                          r.tradeTime.trim(),
                                          style: TextStyle(
                                            fontSize: 11.0,
                                            color: surfaces.mutedInk,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                SensitiveAmountText(
                                  money: r.amount.abs(),
                                  forcePlusSign: true,
                                  currencyPrefix: widget.currencyPrefix,
                                  style: TextStyle(
                                    fontSize: 13.0,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        semantic.positiveInflow.foreground,
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18.0,
                                  color: surfaces.mutedInk,
                                ),
                              ],
                            ),
                          ),
                        ),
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
}

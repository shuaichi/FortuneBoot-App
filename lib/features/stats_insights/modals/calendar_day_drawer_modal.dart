import 'package:flutter/material.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 统计洞察模块弹窗共享后端查询服务（供 `#15 calendar_day_drawer` 与 `#16 include_policy` 使用）。
class StatsInsightsModalsApiService {
  StatsInsightsModalsApiService({
    required FortuneApiClient? Function() apiClientProvider,
  }) : _apiClientProvider = apiClientProvider;

  final FortuneApiClient? Function() _apiClientProvider;

  FortuneApiClient _requireClient() {
    final FortuneApiClient? client = _apiClientProvider();
    if (client == null) {
      throw const UnauthenticatedSessionException('当前尚未连接服务器，请先完成登录连接');
    }
    return client;
  }

  /// 查询单日（`YYYY-MM-DD`）指定账本逐笔流水明细（`GET /fortune/bill/getPage`）。
  Future<List<BillPreviewItemDto>> fetchCalendarDayBills({
    required int bookId,
    required String dateText,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    String baseCurrency = 'CNY',
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final String cleanDate = dateText.trim();
    if (!ServerClockFormatter.localDateRegex.hasMatch(cleanDate)) {
      throw ValidationFailure('查询日期格式有误（$dateText）');
    }
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/bill/getPage',
      queryParameters: <String, Object?>{
        'bookId': bookId,
        // 【工程约束 / 防误报】真实 FortuneBoot-Server FortuneBillQuery 绑定 LocalDate tradeTimeStartTime / tradeTimeEndTime (yyyy-MM-dd)；
        // 同步保留 tradeTimeStart / tradeTimeEnd 以 100% 兼容 G-M2-02 既有模态测试桩（Spring MVC 静默忽略未知别名参数）。
        'tradeTimeStartTime': cleanDate,
        'tradeTimeEndTime': cleanDate,
        'tradeTimeStart': '$cleanDate 00:00:00',
        'tradeTimeEnd': '$cleanDate 23:59:59',
        'pageNum': 1,
        'pageSize': 200,
      },
    );
    if (resp.code != FortuneBizCodes.success) {
      throw FortuneBusinessException(
        bizCode: resp.code,
        message: resp.message.trim().isNotEmpty
            ? resp.message.trim()
            : '查询单日收支明细失败',
      );
    }

    Iterable<Object?>? rawRows;
    if (resp.data is Map) {
      final Map<Object?, Object?> map = resp.data! as Map<Object?, Object?>;
      final Object? r = map['rows'] ?? map['records'] ?? map['list'];
      if (r is Iterable) {
        rawRows = r;
      }
    } else if (resp.data is Iterable) {
      rawRows = resp.data! as Iterable<Object?>;
    }
    if (rawRows == null) {
      return const <BillPreviewItemDto>[];
    }

    final List<BillPreviewItemDto> items = <BillPreviewItemDto>[];
    for (final Object? entry in rawRows) {
      if (entry is Map) {
        final BillPreviewItemDto dto = BillPreviewItemDto.fromJson(
          entry.map(
            (Object? k, Object? v) =>
                MapEntry<String, Object?>(k.toString(), v),
          ),
          defaultBaseCurrency: baseCurrency,
        );
        if (dto.tradeTime.isEmpty || dto.tradeTime.startsWith(cleanDate)) {
          items.add(dto);
        }
      }
    }
    return items;
  }

  /// 组合查询 `GET /fortune/include/getIncludePolicy` 与 `GET /fortune/include/getDisplayConfig`（对齐《卷 B-02 §6.2》）。
  Future<IncludePolicySnapshotDto> fetchIncludePolicyAndDisplayConfig({
    required OrthogonalRbacAuthorizer authorizer,
  }) async {
    if (!authorizer.isAuthenticated) {
      throw const RbacPermissionDeniedException(
        requiredPermission: 'authenticated',
        message: '未登录会话禁止查询统计口径配置',
      );
    }
    final FortuneApiClient client = _requireClient();
    final FortuneApiResponse<Object?> policyResp = await client.getJson(
      '/fortune/include/getIncludePolicy',
    );
    if (policyResp.code != FortuneBizCodes.success) {
      throw FortuneBusinessException(
        bizCode: policyResp.code,
        message: policyResp.message.trim().isNotEmpty
            ? policyResp.message.trim()
            : '读取统计口径说明失败',
      );
    }
    final FortuneApiResponse<Object?> displayResp = await client.getJson(
      '/fortune/include/getDisplayConfig',
    );
    if (displayResp.code != FortuneBizCodes.success) {
      throw FortuneBusinessException(
        bizCode: displayResp.code,
        message: displayResp.message.trim().isNotEmpty
            ? displayResp.message.trim()
            : '查询默认资产显隐配置失败',
      );
    }

    final Map<String, Object?> policyMap = policyResp.data is Map
        ? (policyResp.data! as Map<Object?, Object?>).map(
            (Object? k, Object? v) =>
                MapEntry<String, Object?>(k.toString(), v),
          )
        : const <String, Object?>{};

    return IncludePolicySnapshotDto.fromWireResponses(
      policyJson: policyMap,
      displayConfigData: displayResp.data,
    );
  }
}

/// 专属业务弹窗 `#15 calendar_day_drawer`（收支日历单日逐笔明细抽屉 · 对齐《卷 B-02 §6.2 & §6.4 #15》）。
///
/// 【工程约束 / 防误报】
/// 1. 窄屏为底部自适应抽屉，平板双栏自动映射为右侧 `336pt` Slide-Over 侧滑抽屉（`prefersSlideOverOnTabletDual == true`），双折痕屏零跨折痕；
/// 2. 单日总收入、总支出、净收支以及每一笔账单的原币/折算本位币金额 100% 通过 `SensitiveAmountText` 输出，
///    开启 `hideAmounts` 时全部视觉 `Text` 与无障碍 `Semantics` 零明文数字残留！
class CalendarDayDrawerModal extends StatefulWidget {
  const CalendarDayDrawerModal({
    required this.payload,
    super.key,
  });

  final CalendarDayDrawerModalPayload payload;

  @override
  State<CalendarDayDrawerModal> createState() => _CalendarDayDrawerModalState();
}

class _CalendarDayDrawerModalState extends State<CalendarDayDrawerModal> {
  late bool _isLoading;
  late List<BillPreviewItemDto> _dayBills;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _isLoading = widget.payload.initialLoading;
    _dayBills = List<BillPreviewItemDto>.from(widget.payload.initialBills);
    if (!_isLoading && widget.payload.onLoadDayBills != null) {
      _loadDayBills();
    }
  }

  Future<void> _loadDayBills() async {
    final Future<List<BillPreviewItemDto>> Function({
      required int bookId,
      required String dateText,
      required String baseCurrency,
    })? loader = widget.payload.onLoadDayBills;
    if (loader == null) {
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final List<BillPreviewItemDto> fetched = await loader(
        bookId: widget.payload.bookId,
        dateText: widget.payload.dateText,
        baseCurrency: widget.payload.baseCurrency,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _dayBills = fetched;
      });
    } on Object catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _errorMessage = switch (e) {
          final FortuneBusinessException ex =>
            '当日明细加载失败：${ex.message}',
          final RbacPermissionDeniedException ex => ex.message,
          final ValidationFailure ex => ex.message,
          _ => '单日明细查询失败：$e',
        };
      });
    }
  }

  (DecimalMoney, DecimalMoney, DecimalMoney) _computeDayTotals() {
    DecimalMoney totalInflow = DecimalMoney.zero;
    DecimalMoney totalOutflow = DecimalMoney.zero;
    for (final BillPreviewItemDto bill in _dayBills) {
      if (!bill.include || bill.isTransferType) {
        continue;
      }
      final DecimalMoney effective = bill.convertedAmount ?? bill.amount;
      if (bill.isInflowType) {
        totalInflow = totalInflow + effective.abs();
      } else if (bill.billType == 1 ||
          bill.billType == 7 ||
          bill.billType == 11) {
        totalOutflow = totalOutflow + effective.abs();
      }
    }
    final DecimalMoney net = totalInflow - totalOutflow;
    return (totalInflow, totalOutflow, net);
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final (
      DecimalMoney dayInflow,
      DecimalMoney dayOutflow,
      DecimalMoney dayNet
    ) = _computeDayTotals();

    return DecoratedBox(
      key: const ValueKey<String>('modal_calendar_day_drawer_root'),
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
            // 日期头与笔数胶囊
            Wrap(
              spacing: 8.0,
              runSpacing: 6.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                BalancedCjkLabel(
                  context.tr('${widget.payload.dateText} 收支明细', '${widget.payload.dateText} Entries'),
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: semantic.focusBlue.tintSurface,
                    borderRadius: BorderRadius.circular(8.0),
                    border: Border.all(color: semantic.focusBlue.foreground),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8.0,
                      vertical: 3.0,
                    ),
                    child: Text(
                      context.tr('账本 #${widget.payload.bookId} · 共 ${_dayBills.length} 笔', 'Ledger #${widget.payload.bookId} · ${_dayBills.length} entries'),
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w600,
                        color: semantic.focusBlue.foreground,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10.0),

            // 当日收支净额汇总卡（100% 接入 SensitiveAmountText 隐私掩码！）
            DecoratedBox(
              key: const ValueKey<String>('calendar_day_totals_card'),
              decoration: BoxDecoration(
                color: surfaces.insetSurface,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: surfaces.cardDivider),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Wrap(
                  spacing: 14.0,
                  runSpacing: 8.0,
                  children: <Widget>[
                    _buildSummaryMetricItem(
                      label: context.tr('当日流入', 'Inflow'),
                      amountKey: const ValueKey<String>('calendar_day_inflow'),
                      money: dayInflow,
                      prefix: widget.payload.currencyPrefix,
                      forcePlus: true,
                      tone: AmountSemanticTone.positiveInflow,
                      surfaces: surfaces,
                    ),
                    _buildSummaryMetricItem(
                      label: context.tr('当日流出', 'Outflow'),
                      amountKey: const ValueKey<String>('calendar_day_outflow'),
                      money: -dayOutflow,
                      prefix: widget.payload.currencyPrefix,
                      forcePlus: false,
                      tone: AmountSemanticTone.negativeOutflow,
                      surfaces: surfaces,
                    ),
                    _buildSummaryMetricItem(
                      label: context.tr('当日净额', 'Net'),
                      amountKey: const ValueKey<String>('calendar_day_net'),
                      money: dayNet,
                      prefix: widget.payload.currencyPrefix,
                      forcePlus: dayNet.isPositive,
                      tone: AmountSemanticTone.neutral,
                      surfaces: surfaces,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12.0),
            if (_errorMessage != null)
              DecoratedBox(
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
              )
            else if (_isLoading)
              DecoratedBox(
                key: const ValueKey<String>('calendar_day_loading_skeleton'),
                decoration: BoxDecoration(
                  color: surfaces.insetSurface,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: surfaces.cardDivider),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Text(
                    context.tr('正在拉取 ${widget.payload.dateText} 当日流水...', 'Loading entries for ${widget.payload.dateText}...'),
                    style: TextStyle(fontSize: 13.0, color: surfaces.mutedInk),
                  ),
                ),
              )
            else if (_dayBills.isEmpty)
              DecoratedBox(
                key: const ValueKey<String>('calendar_day_empty_state'),
                decoration: BoxDecoration(
                  color: surfaces.insetSurface,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: surfaces.cardDivider),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      BalancedCjkLabel(
                        context.tr('${widget.payload.dateText} 暂无收支流水', 'No Entries on ${widget.payload.dateText}'),
                        style: TextStyle(
                          fontSize: 14.0,
                          fontWeight: FontWeight.w700,
                          color: surfaces.primaryInk,
                        ),
                      ),
                      const SizedBox(height: 6.0),
                      Text(
                        context.tr('该自然日尚未记录任何支出、收入或转账单据。', 'No expenses, income, or transfers recorded on this day.'),
                        style: TextStyle(
                          fontSize: 12.0,
                          color: surfaces.mutedInk,
                        ),
                      ),
                      if (widget.payload.onQuickAddForDate != null) ...<Widget>[
                        const SizedBox(height: 10.0),
                        HigButton(
                          key: const ValueKey<String>(
                            'calendar_day_quick_add_btn',
                          ),
                          label: context.tr('补记当日一笔', 'Add Entry for This Day'),
                          onPressed: () => widget.payload.onQuickAddForDate!(
                            widget.payload.dateText,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              )
            else
              Column(
                key: const ValueKey<String>('calendar_day_bills_list'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final BillPreviewItemDto bill in _dayBills)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: _buildDayBillCard(
                        bill: bill,
                        semantic: semantic,
                        surfaces: surfaces,
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryMetricItem({
    required String label,
    required Key amountKey,
    required DecimalMoney money,
    required String prefix,
    required bool forcePlus,
    required AmountSemanticTone tone,
    required FortuneSurfacePalette surfaces,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(fontSize: 11.0, color: surfaces.mutedInk),
        ),
        const SizedBox(height: 2.0),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: SensitiveAmountText(
            key: amountKey,
            money: money,
            currencyPrefix: prefix,
            forcePlusSign: forcePlus,
            tone: tone,
            style: const TextStyle(fontSize: 14.0),
          ),
        ),
      ],
    );
  }

  Widget _buildDayBillCard({
    required BillPreviewItemDto bill,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final AmountSemanticTone tone = bill.isTransferType
        ? AmountSemanticTone.transfer
        : (bill.isInflowType
            ? AmountSemanticTone.positiveInflow
            : AmountSemanticTone.negativeOutflow);

    return DecoratedBox(
      key: ValueKey<String>('calendar_day_bill_item_${bill.billId}'),
      decoration: BoxDecoration(
        color: surfaces.subtleRowSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 8.0,
              runSpacing: 4.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  bill.title,
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                SensitiveAmountText(
                  key: ValueKey<String>(
                    'calendar_day_bill_amount_${bill.billId}',
                  ),
                  money: bill.isInflowType ? bill.amount.abs() : -bill.amount.abs(),
                  currencyPrefix: widget.payload.currencyPrefix,
                  forcePlusSign: bill.isInflowType,
                  tone: tone,
                ),
                if (bill.isCrossCurrency && bill.convertedAmount != null)
                  SensitiveAmountText(
                    key: ValueKey<String>(
                      'calendar_day_bill_converted_${bill.billId}',
                    ),
                    money: bill.convertedAmount!,
                    currencyPrefix: context.tr('折合 ${bill.bookBaseCurrencyCode}', '≈ ${bill.bookBaseCurrencyCode}'),
                    style: TextStyle(
                      fontSize: 12.0,
                      color: surfaces.mutedInk,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4.0),
            Text(
              '${context.trMsg(bill.billTypeLabelZh)}'
              '${bill.accountName.isEmpty ? '' : ' · ${bill.accountName}'}'
              '${bill.categoryBreadcrumb.isEmpty ? '' : ' · ${bill.categoryBreadcrumb}'}'
              '${context.tr(' · 成员：${bill.memberName}', ' · Member: ${bill.memberName}')}',
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
          ],
        ),
      ),
    );
  }
}

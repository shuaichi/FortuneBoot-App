import 'package:flutter/material.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// Excel 导入回执账单明细回查服务（`M0-S6` `billIds <= 500` 精确批量命中 vs 旧版节点 `<= 5 页 × 200 条` 有界降级扫描）。
class ImportedBillsResolutionService {
  ImportedBillsResolutionService({
    required FortuneApiClient? Function() apiClientProvider,
  }) : _apiClientProvider = apiClientProvider;

  final FortuneApiClient? Function() _apiClientProvider;

  static const int maxBatchBillIdsPerCall = 500;
  static const int legacyBoundedMaxPages = 5;
  static const int legacyBoundedPageSize = 200;

  FortuneApiClient _requireClient() {
    final FortuneApiClient? client = _apiClientProvider();
    if (client == null) {
      throw const UnauthenticatedSessionException('当前尚未连接受认证 HTTPS 节点');
    }
    return client;
  }

  Future<ImportedBillsResolveReport> resolveImportedBills({
    required int bookId,
    required List<int> billIds,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    bool supportsBatchBillIdsFilter = true,
    String baseCurrency = 'CNY',
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final List<int> uniqueIds = <int>[];
    final Set<int> seen = <int>{};
    for (final int id in billIds) {
      if (id > 0 && seen.add(id)) {
        uniqueIds.add(id);
      }
    }
    if (uniqueIds.isEmpty) {
      return ImportedBillsResolveReport.empty;
    }

    final FortuneApiClient client = _requireClient();

    if (supportsBatchBillIdsFilter) {
      final Map<int, BillPreviewItemDto> matchedById =
          <int, BillPreviewItemDto>{};
      int chunks = 0;
      for (int offset = 0;
          offset < uniqueIds.length;
          offset += maxBatchBillIdsPerCall) {
        final int end = (offset + maxBatchBillIdsPerCall > uniqueIds.length)
            ? uniqueIds.length
            : offset + maxBatchBillIdsPerCall;
        final List<int> slice = uniqueIds.sublist(offset, end);
        chunks += 1;
        final FortuneApiResponse<Object?> resp = await client.getJson(
          '/fortune/bill/getPage',
          queryParameters: <String, Object?>{
            'bookId': bookId,
            'billIds': slice.join(','),
            'pageNum': 1,
            'pageSize': maxBatchBillIdsPerCall,
          },
        );
        _ensureOk(resp, '按 billIds 批量回查导入明细失败');
        for (final BillPreviewItemDto dto
            in _decodeBillRows(resp.data, baseCurrency)) {
          if (seen.contains(dto.billId)) {
            matchedById[dto.billId] = dto;
          }
        }
      }

      final List<BillPreviewItemDto> orderedMatched = <BillPreviewItemDto>[
        for (final int id in uniqueIds)
          if (matchedById.containsKey(id)) matchedById[id]!,
      ];
      final List<int> missing = <int>[
        for (final int id in uniqueIds)
          if (!matchedById.containsKey(id)) id,
      ];

      return ImportedBillsResolveReport(
        mode: missing.isEmpty
            ? ImportedBillsResolutionMode.exactFullMatch
            : ImportedBillsResolutionMode.legacyBoundedPartial,
        requestedBillIds: uniqueIds,
        matchedBills: orderedMatched,
        unmatchedBillIds: missing,
        scannedPages: chunks,
      );
    }

    final Map<int, BillPreviewItemDto> matchedById =
        <int, BillPreviewItemDto>{};
    int scannedPages = 0;
    for (int page = 1; page <= legacyBoundedMaxPages; page++) {
      scannedPages = page;
      final FortuneApiResponse<Object?> resp = await client.getJson(
        '/fortune/bill/getPage',
        queryParameters: <String, Object?>{
          'bookId': bookId,
          'pageNum': page,
          'pageSize': legacyBoundedPageSize,
        },
      );
      _ensureOk(resp, '有界扫描导入回执流水失败');
      final List<BillPreviewItemDto> rows =
          _decodeBillRows(resp.data, baseCurrency);
      for (final BillPreviewItemDto dto in rows) {
        if (seen.contains(dto.billId)) {
          matchedById[dto.billId] = dto;
        }
      }
      if (matchedById.length >= uniqueIds.length ||
          rows.length < legacyBoundedPageSize) {
        break;
      }
    }

    final List<BillPreviewItemDto> orderedMatched = <BillPreviewItemDto>[
      for (final int id in uniqueIds)
        if (matchedById.containsKey(id)) matchedById[id]!,
    ];
    final List<int> unmatched = <int>[
      for (final int id in uniqueIds)
        if (!matchedById.containsKey(id)) id,
    ];

    return ImportedBillsResolveReport(
      mode: unmatched.isEmpty
          ? ImportedBillsResolutionMode.exactFullMatch
          : ImportedBillsResolutionMode.legacyBoundedPartial,
      requestedBillIds: uniqueIds,
      matchedBills: orderedMatched,
      unmatchedBillIds: unmatched,
      scannedPages: scannedPages,
      usedLegacyBoundedFallback: true,
    );
  }

  static void _ensureOk(FortuneApiResponse<Object?> resp, String fallback) {
    if (resp.code != FortuneBizCodes.success) {
      throw FortuneBusinessException(
        bizCode: resp.code,
        message: resp.message.trim().isNotEmpty ? resp.message.trim() : fallback,
      );
    }
  }

  static List<BillPreviewItemDto> _decodeBillRows(
    Object? rawData,
    String baseCurrency,
  ) {
    Iterable<Object?>? list;
    if (rawData is Map) {
      final Object? r =
          rawData['rows'] ?? rawData['records'] ?? rawData['list'];
      if (r is Iterable) {
        list = r;
      }
    } else if (rawData is Iterable) {
      list = rawData;
    }
    if (list == null) {
      return const <BillPreviewItemDto>[];
    }
    final List<BillPreviewItemDto> out = <BillPreviewItemDto>[];
    for (final Object? item in list) {
      if (item is Map) {
        out.add(
          BillPreviewItemDto.fromJson(
            item.map(
              (Object? k, Object? v) =>
                  MapEntry<String, Object?>(k.toString(), v),
            ),
            defaultBaseCurrency: baseCurrency,
          ),
        );
      }
    }
    return out;
  }
}

/// 专属业务弹窗 `#13 imported_bills_modal`（Excel 批量导入入账回执明细）。
class ImportedBillsModal extends StatefulWidget {
  const ImportedBillsModal({
    required this.payload,
    super.key,
  });

  final ImportedBillsModalPayload payload;

  @override
  State<ImportedBillsModal> createState() => _ImportedBillsModalState();
}

class _ImportedBillsModalState extends State<ImportedBillsModal> {
  static const int _virtualizeThreshold = 24;

  late bool _isLoading;
  ImportedBillsResolveReport? _report;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _isLoading = widget.payload.initialLoadingSkeleton;
    _report = widget.payload.preloadedReport;
    if (!_isLoading && _report == null) {
      if (widget.payload.importedBillIds.isEmpty &&
          widget.payload.onResolveImportedBills == null) {
        _report = ImportedBillsResolveReport.empty;
      } else {
        _resolveBills();
      }
    }
  }

  Future<void> _resolveBills() async {
    final Future<ImportedBillsResolveReport> Function({
      required int bookId,
      required List<int> billIds,
      required bool supportsBatchBillIdsFilter,
      required String baseCurrency,
    })? fn = widget.payload.onResolveImportedBills;

    if (fn == null) {
      setState(() {
        _isLoading = false;
        _report = widget.payload.importedBillIds.isEmpty
            ? ImportedBillsResolveReport.empty
            : ImportedBillsResolveReport(
                mode: ImportedBillsResolutionMode.legacyBoundedPartial,
                requestedBillIds: widget.payload.importedBillIds,
                matchedBills: const <BillPreviewItemDto>[],
                unmatchedBillIds: widget.payload.importedBillIds,
                scannedPages: 0,
                usedLegacyBoundedFallback: true,
              );
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final ImportedBillsResolveReport resolved = await fn(
        bookId: widget.payload.bookId,
        billIds: widget.payload.importedBillIds,
        supportsBatchBillIdsFilter: widget.payload.supportsBatchBillIdsFilter,
        baseCurrency: widget.payload.baseCurrency,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _report = resolved;
      });
    } on Object catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _errorMessage = switch (e) {
          final FortuneBusinessException ex =>
            '导入明细加载失败：${ex.message}',
          final RbacPermissionDeniedException ex => ex.message,
          _ => '导入回执查询失败：$e',
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return DecoratedBox(
      key: const ValueKey<String>('modal_imported_bills_modal_root'),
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
            Wrap(
              spacing: 8.0,
              runSpacing: 6.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                BalancedCjkLabel(
                  context.tr('${widget.payload.bookName} 导入回执', '${widget.payload.bookName} Import Receipt'),
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                _buildBadge(
                  text: widget.payload.supportsBatchBillIdsFilter
                      ? context.tr('本次导入明细', 'Imported Entries')
                      : context.tr('最近入账记录', 'Recent Entries'),
                  card: widget.payload.supportsBatchBillIdsFilter
                      ? semantic.systemSuccessTeal
                      : semantic.pendingAmber,
                ),
              ],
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
                  padding: const EdgeInsets.all(12.0),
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
              _buildState1Skeleton(surfaces)
            else if (_report == null ||
                _report!.mode == ImportedBillsResolutionMode.emptyZeroBills)
              _buildState4EmptyZero(surfaces)
            else if (_report!.mode ==
                ImportedBillsResolutionMode.exactFullMatch)
              _buildState2ExactFullMatch(
                report: _report!,
                semantic: semantic,
                surfaces: surfaces,
              )
            else
              _buildState3LegacyBoundedPartial(
                report: _report!,
                semantic: semantic,
                surfaces: surfaces,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildState1Skeleton(FortuneSurfacePalette surfaces) {
    return DecoratedBox(
      key: const ValueKey<String>('imported_bills_state_loading_skeleton'),
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              context.tr('正在加载本次导入的 ${widget.payload.importedBillIds.length} 笔入账流水明细...', 'Loading ${widget.payload.importedBillIds.length} imported entries...'),
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w600,
                color: surfaces.secondaryInk,
              ),
            ),
            const SizedBox(height: 10.0),
            for (int i = 0; i < 3; i++) ...<Widget>[
              Container(
                height: 28.0,
                decoration: BoxDecoration(
                  color: surfaces.subtleRowSurface,
                  borderRadius: BorderRadius.circular(8.0),
                  border: Border.all(color: surfaces.cardDivider),
                ),
              ),
              if (i < 2) const SizedBox(height: 8.0),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildState2ExactFullMatch({
    required ImportedBillsResolveReport report,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return Column(
      key: const ValueKey<String>('imported_bills_state_exact_full_match'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            color: semantic.systemSuccessTeal.tintSurface,
            borderRadius: BorderRadius.circular(10.0),
            border: Border.all(color: semantic.systemSuccessTeal.foreground),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Text(
              context.tr('本次共成功入账 ${report.matchedBills.length} / ${report.requestedBillIds.length} 笔流水。', 'Recorded ${report.matchedBills.length} / ${report.requestedBillIds.length} imported entries.'),
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: semantic.systemSuccessTeal.foreground,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10.0),
        _buildMatchedBillsList(
          bills: report.matchedBills,
          semantic: semantic,
          surfaces: surfaces,
        ),
      ],
    );
  }

  Widget _buildState3LegacyBoundedPartial({
    required ImportedBillsResolveReport report,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return Column(
      key: const ValueKey<String>('imported_bills_state_legacy_partial'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            color: semantic.pendingAmber.tintSurface,
            borderRadius: BorderRadius.circular(10.0),
            border: Border.all(color: semantic.pendingAmber.foreground),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  context.tr('已匹配近期 ${report.matchedBills.length} / ${report.requestedBillIds.length} 笔流水；其余 ${report.unmatchedBillIds.length} 笔较早日期流水已入账，可按流水号核对：', 'Matched ${report.matchedBills.length} / ${report.requestedBillIds.length} recent entries; ${report.unmatchedBillIds.length} earlier entries were recorded by ID:'),
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    color: semantic.pendingAmber.foreground,
                  ),
                ),
                const SizedBox(height: 8.0),
                Wrap(
                  spacing: 6.0,
                  runSpacing: 6.0,
                  children: <Widget>[
                    for (final int unmatchedId
                        in report.unmatchedBillIds.take(10))
                      _buildBadge(
                        key: ValueKey<String>(
                          'imported_unmatched_chip_$unmatchedId',
                        ),
                        text: '#$unmatchedId',
                        card: semantic.pendingAmber,
                      ),
                    if (report.unmatchedBillIds.length > 10)
                      _buildBadge(
                        key: const ValueKey<String>(
                          'imported_unmatched_more_badge',
                        ),
                        text: context.tr('等共 ${report.unmatchedBillIds.length} 笔', '${report.unmatchedBillIds.length} total'),
                        card: semantic.neutralGraphite,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (report.matchedBills.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10.0),
          _buildMatchedBillsList(
            bills: report.matchedBills,
            semantic: semantic,
            surfaces: surfaces,
          ),
        ],
      ],
    );
  }

  Widget _buildMatchedBillsList({
    required List<BillPreviewItemDto> bills,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    if (bills.length <= _virtualizeThreshold) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final BillPreviewItemDto bill in bills)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: _buildImportedBillRowCard(
                bill: bill,
                semantic: semantic,
                surfaces: surfaces,
              ),
            ),
        ],
      );
    }

    return SizedBox(
      height: 320.0,
      child: ListView.builder(
        key: const ValueKey<String>('imported_bills_virtualized_list'),
        itemCount: bills.length,
        itemBuilder: (BuildContext context, int index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: _buildImportedBillRowCard(
              bill: bills[index],
              semantic: semantic,
              surfaces: surfaces,
            ),
          );
        },
      ),
    );
  }

  Widget _buildState4EmptyZero(FortuneSurfacePalette surfaces) {
    return DecoratedBox(
      key: const ValueKey<String>('imported_bills_state_empty_zero'),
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
              context.tr('本次导入新增 0 笔入账流水', '0 New Entries Imported'),
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              context.tr('表格中的记录均已存在（自动防重跳过）或内容为空，本次未新增流水。', 'All rows already existed (duplicates skipped) or were empty. No new entries were added.'),
              style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImportedBillRowCard({
    required BillPreviewItemDto bill,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final AmountSemanticTone amountTone = bill.isTransferType
        ? AmountSemanticTone.transfer
        : (bill.isInflowType
            ? AmountSemanticTone.positiveInflow
            : AmountSemanticTone.negativeOutflow);

    return DecoratedBox(
      key: ValueKey<String>('imported_bill_row_${bill.billId}'),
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
                _buildBadge(
                  text: context.trMsg(bill.billTypeLabelZh),
                  card: semantic.focusBlue,
                ),
                Text(
                  bill.title,
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                SensitiveAmountText(
                  key: ValueKey<String>('imported_bill_amount_${bill.billId}'),
                  money: bill.amount,
                  currencyPrefix: bill.currencyCode,
                  forcePlusSign: bill.isInflowType,
                  tone: amountTone,
                ),
                if (bill.isCrossCurrency && bill.convertedAmount != null)
                  SensitiveAmountText(
                    key: ValueKey<String>(
                      'imported_bill_converted_${bill.billId}',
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
            const SizedBox(height: 6.0),
            Text(
              context.isEn
                  ? 'Account: ${bill.accountName.isEmpty ? 'Default Account' : bill.accountName}'
                    '${bill.categoryBreadcrumb.isEmpty ? '' : ' · Category: ${bill.categoryBreadcrumb}'}'
                    ' · Member: ${bill.memberName}'
                    '${bill.tradeTime.isEmpty ? '' : ' · ${bill.tradeTime}'}'
                  : '账户：${bill.accountName.isEmpty ? '默认账户' : bill.accountName}'
                    '${bill.categoryBreadcrumb.isEmpty ? '' : ' · 分类：${bill.categoryBreadcrumb}'}'
                    ' · 成员：${bill.memberName}'
                    '${bill.tradeTime.isEmpty ? '' : ' · ${bill.tradeTime}'}',
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadge({
    required String text,
    required SemanticColorCard card,
    Key? key,
  }) {
    return DecoratedBox(
      key: key,
      decoration: BoxDecoration(
        color: card.tintSurface,
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: card.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11.0,
            fontWeight: FontWeight.w600,
            color: card.foreground,
          ),
        ),
      ),
    );
  }
}

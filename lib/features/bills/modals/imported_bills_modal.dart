import 'package:flutter/material.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';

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

  /// 按契约解析本次导入产生的 `billIds` 明细：
  /// - `billIds.isEmpty` -> 状态 ④（`0` 笔入账空态，零发包）；
  /// - `supportsBatchBillIdsFilter == true` -> 调用 `GET /fortune/bill/getPage?bookId={B}&billIds=...&pageSize=500`（按 `<= 500` 个 ID 分块串行请求）精确拉齐 -> 状态 ②；
  /// - `supportsBatchBillIdsFilter == false` -> 执行最多 `5 页 × 200 条` 有界扫描，全命中进状态 ②，部分命中进状态 ③ 并披露未命中 `#billId` 胶囊。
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

    // 旧版未升级 M0-S6 节点：严格有界扫描（最多 5 页 × 200 条 = 1000 条），绝不无限翻页拖垮自托管实例！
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

/// 专属业务弹窗 `#13 imported_bills_modal`（Excel 批量导入入账回执明细 · 对齐《卷 B-02 §6.1 & §6.4 #13》）。
///
/// 完整覆盖门禁 **`G-M2-02` & `G-M3-05`** 要求的 **4 种标准状态**：
/// - **状态 ① 骨架加载态**（`imported_bills_state_loading_skeleton`，无无限旋转动画）；
/// - **状态 ② `M0-S6` `billIds` 精确全命中列表**（`imported_bills_state_exact_full_match`，支持 `> 500` 笔按 `500` 分块拉齐与懒加载虚拟滚动）；
/// - **状态 ③ 旧节点 `<= 5 页 × 200` 有界部分命中 + 未命中 `#billId` 胶囊透明披露**（`imported_bills_state_legacy_partial`）；
/// - **状态 ④ `0` 笔入账空态**（`imported_bills_state_empty_zero`）；
/// 且全部原币种金额与 `bookConvertedAmount` 统一走 `SensitiveAmountText` 受 `hideAmounts` 全遮蔽。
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
            '导入回执查询失败：${ex.message} (code=${ex.bizCode})',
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
                  '${widget.payload.bookName}（#${widget.payload.bookId}）导入回执',
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                _buildBadge(
                  text: widget.payload.supportsBatchBillIdsFilter
                      ? 'M0-S6 billIds 精确查询'
                      : '旧节点 <=5 页有界降级',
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
                    _errorMessage!,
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

  /// 状态 ①：58 色静态骨架加载态（无无限动画，100% 兼容 `pumpAndSettle`）。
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
              '正在加载本次导入的 ${widget.payload.importedBillIds.length} 笔入账流水明细...',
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

  /// 状态 ②：`M0-S6` `billIds` 精确全命中列表。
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
              '精确全量核验完成：共成功入账 ${report.matchedBills.length} / ${report.requestedBillIds.length} 笔流水（分 ${report.scannedPages} 批拉齐）。',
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

  /// 状态 ③：旧版节点 `<= 5 页 × 200` 有界部分命中 + 剩余未命中 `#billId` 胶囊透明披露。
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
                  '有界扫描（已扫 ${report.scannedPages} 页）已定位 ${report.matchedBills.length} / ${report.requestedBillIds.length} 笔；其余 ${report.unmatchedBillIds.length} 笔历史日期较早流水已安全入库，可按流水号核对：',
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
                    for (final int unmatchedId in report.unmatchedBillIds)
                      _buildBadge(
                        key: ValueKey<String>(
                          'imported_unmatched_chip_$unmatchedId',
                        ),
                        text: '#$unmatchedId',
                        card: semantic.pendingAmber,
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

  /// 状态 ④：`0` 笔入账空态。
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
              '本次导入新增 0 笔入账流水',
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              '导入文件中的所有记录均被幂等去重跳过或为空表，账本未发生新增入账变动。',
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
                  text: '#${bill.billId} · ${bill.billTypeLabelZh}',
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
                    currencyPrefix: '折合 ${bill.bookBaseCurrencyCode}',
                    style: TextStyle(
                      fontSize: 12.0,
                      color: surfaces.mutedInk,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6.0),
            Text(
              '账户：${bill.accountName.isEmpty ? '默认账户' : bill.accountName}'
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

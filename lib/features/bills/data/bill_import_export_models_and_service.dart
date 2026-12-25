import 'dart:convert';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/bills/data/bills_models_and_service.dart';
import 'package:meta/meta.dart';

/// 主流水双币种对账 CSV 固定 21 列格式化器（`\uFEFF` UTF-8 BOM + `FormulaSafeCsvEncoder` 防公式注入 + RFC4180 `\r\n`）。
@immutable
class DualCurrencyBillCsvFormatter {
  const DualCurrencyBillCsvFormatter({
    FormulaSafeCsvEncoder encoder = const FormulaSafeCsvEncoder(),
  }) : _encoder = encoder;

  final FormulaSafeCsvEncoder _encoder;

  /// 权威 21 列双币种与三金额列对账表头（对齐《卷 A-02 §4.1》）。
  static const List<String> headerColumns = <String>[
    '账单ID',
    '账本名称',
    '交易时间',
    '流水类型',
    '标题',
    '资金账户',
    '原币币种',
    '账户原币金额',
    '目标账户币种',
    '目标折算金额',
    '账本本位币金额',
    '分类明细',
    '标签',
    '记账成员',
    '交易对象',
    '附加费用',
    '是否确认',
    '是否计入统计',
    '关联单据ID',
    '包含附件',
    '备注',
  ];

  /// 将单条无损流水 DTO 映射为 21 列强类型防公式注入 CSV 单元格：
  /// - 全部文本列（标题、备注、分类、标签、成员、交易对象、账户名、币种代码等）均经 `FormulaSafeCsvCell.text` 执行前导/去空白前导 `=+-@\t\r` 单引号转义；
  /// - 纯数字金额列与整数 ID 列经 `FormulaSafeCsvCell.money` / `FormulaSafeCsvCell.integer` 严格校验 `^-?\d+(\.\d+)?$` 后保留原始有符号数值与历史 4 位小数。
  List<FormulaSafeCsvCell> formatBillRow(
    FortuneBillDto bill, {
    required String bookBaseCurrency,
    String fallbackBookName = '',
  }) {
    final String effectiveBookName = bill.bookName.trim().isNotEmpty
        ? bill.bookName
        : fallbackBookName;
    final String accountDisplay = _formatAccountColumn(bill);
    final DecimalMoney? effectiveBookConverted =
        bill.bookConvertedAmount ??
        bill.resolveEffectiveBookConvertedAmount(
          bookBaseCurrency: bookBaseCurrency,
        );
    final String categoryDetails = _formatCategoryColumn(bill);
    final String tagDetails = bill.tagList
        .map((BillTagItemDto t) => t.tagName)
        .where((String s) => s.trim().isNotEmpty)
        .join(' | ');
    final String memberDetails = _formatMemberColumn(bill);
    final String extraDetails = _formatExtrasColumn(bill);

    return <FormulaSafeCsvCell>[
      FormulaSafeCsvCell.integer(bill.billId),
      FormulaSafeCsvCell.text(effectiveBookName),
      FormulaSafeCsvCell.text(bill.tradeTime),
      FormulaSafeCsvCell.text(bill.capability.labelZh),
      FormulaSafeCsvCell.text(bill.title),
      FormulaSafeCsvCell.text(accountDisplay),
      FormulaSafeCsvCell.text(bill.currencyCode),
      FormulaSafeCsvCell.money(bill.amount),
      FormulaSafeCsvCell.text(bill.toCurrencyCode ?? ''),
      FormulaSafeCsvCell.money(bill.convertedAmount),
      FormulaSafeCsvCell.money(effectiveBookConverted),
      FormulaSafeCsvCell.text(categoryDetails),
      FormulaSafeCsvCell.text(tagDetails),
      FormulaSafeCsvCell.text(memberDetails),
      FormulaSafeCsvCell.text(bill.payeeName),
      FormulaSafeCsvCell.text(extraDetails),
      FormulaSafeCsvCell.text(bill.confirm ? '已确认' : '待确认'),
      FormulaSafeCsvCell.text(bill.include ? '计入' : '不计入'),
      FormulaSafeCsvCell.integer(bill.orderId),
      FormulaSafeCsvCell.text(bill.hasFile ? '是' : '否'),
      FormulaSafeCsvCell.text(bill.remark),
    ];
  }

  /// 将流水集合编码为首 3 字节恒为 `[0xEF, 0xBB, 0xBF]` (`\uFEFF`) 且行尾为 `\r\n` 的 UTF-8 CSV 字节数组。
  Uint8List encodeBillsToUtf8BomCsv(
    List<FortuneBillDto> bills, {
    required String bookBaseCurrency,
    String fallbackBookName = '',
  }) {
    final List<List<FormulaSafeCsvCell>> matrix = <List<FormulaSafeCsvCell>>[
      headerColumns.map(FormulaSafeCsvCell.text).toList(growable: false),
      for (final FortuneBillDto bill in bills)
        formatBillRow(
          bill,
          bookBaseCurrency: bookBaseCurrency,
          fallbackBookName: fallbackBookName,
        ),
    ];
    return _encoder.encodeRows(matrix);
  }

  static String _formatAccountColumn(FortuneBillDto bill) {
    final String from = bill.accountName.trim().isEmpty ? '' : bill.accountName;
    final String to =
        bill.toAccountName.trim().isEmpty ? '' : bill.toAccountName;
    if (bill.billType == 3) {
      final String left = from.isEmpty ? '未指定转出户' : from;
      final String right = to.isEmpty ? '未指定转入户' : to;
      return '$left -> $right';
    }
    return from;
  }

  static String _formatCategoryColumn(FortuneBillDto bill) {
    if (bill.categoryAmountPair.isEmpty) {
      return '';
    }
    if (bill.categoryAmountPair.length == 1) {
      return bill.categoryAmountPair.first.categoryName;
    }
    return bill.categoryAmountPair
        .map(
          (BillCategoryAmountDto item) =>
              '${item.categoryName}(${item.amount.toWirePreservingHistoricalScale()})',
        )
        .join(' | ');
  }

  static String _formatMemberColumn(FortuneBillDto bill) {
    final List<String> names = bill.memberList
        .map((BillMemberItemDto m) => m.memberName)
        .where((String s) => s.trim().isNotEmpty)
        .toList(growable: false);
    if (names.isEmpty) {
      return kUnassignedMemberLabelZh;
    }
    return names.join('、');
  }

  static String _formatExtrasColumn(FortuneBillDto bill) {
    if (bill.extras.isEmpty) {
      return '';
    }
    return bill.extras
        .map((BillExtraItemDto e) {
          final String amt = e.amount.toWirePreservingHistoricalScale();
          if (e.remark.trim().isEmpty) {
            return '${e.extraTypeLabelZh}:$amt';
          }
          return '${e.extraTypeLabelZh}:$amt(${e.remark})';
        })
        .join(' | ');
  }
}

/// 本地双币种对账 CSV 数据集拉取阶段结果类型。
enum DualCurrencyCsvDatasetOutcome {
  ready,
  emptyDataset,
  rowLimitBlocked,
}

/// 本地双币种对账 CSV 一致性快照拉取结果（`<= 10,000` 前置预检 + `pageSize=500` 水位一致性拉齐）。
@immutable
class DualCurrencyCsvDatasetFetchResult extends Equatable {
  DualCurrencyCsvDatasetFetchResult({
    required this.outcome,
    required this.totalCount,
    List<FortuneBillDto> rows = const <FortuneBillDto>[],
    this.anchorBookRevision,
    this.batchFetchRequestCount = 0,
    this.watermarkReanchorCount = 0,
    this.guidanceMessage,
  }) : rows = List<FortuneBillDto>.unmodifiable(rows);

  final DualCurrencyCsvDatasetOutcome outcome;
  final int totalCount;
  final List<FortuneBillDto> rows;
  final int? anchorBookRevision;
  final int batchFetchRequestCount;
  final int watermarkReanchorCount;
  final String? guidanceMessage;

  @override
  List<Object?> get props => <Object?>[
        outcome,
        totalCount,
        rows,
        anchorBookRevision,
        batchFetchRequestCount,
        watermarkReanchorCount,
        guidanceMessage,
      ];
}

/// View 5.2 可回导 Excel 子集导出双阈值（`5,000 / 10,000`）前置预检阶段枚举。
enum ReimportableExcelPreflightOutcome {
  exportedWorkbook,
  emptyDataset,
  segmentedFilterInterceptedOver5000,
  hardBlockedOver10000,
}

/// View 5.2 可回导 Excel 子集导出预检与下载结果。
@immutable
class ReimportableExcelSubsetExportResult extends Equatable {
  const ReimportableExcelSubsetExportResult({
    required this.outcome,
    required this.totalCount,
    this.workbookBytes,
    this.suggestedFileName,
    this.guidanceMessage,
  });

  final ReimportableExcelPreflightOutcome outcome;
  final int totalCount;
  final Uint8List? workbookBytes;
  final String? suggestedFileName;
  final String? guidanceMessage;

  @override
  List<Object?> get props => <Object?>[
        outcome,
        totalCount,
        workbookBytes,
        suggestedFileName,
        guidanceMessage,
      ];
}

/// 服务端 `POST /fortune/bill/{bookId}/import` 分支 A (`application/json`) 成功入账回执 VO（严格对齐 `FortuneBillImportResultVo.java`）。
@immutable
class FortuneBillImportResultVo extends Equatable {
  FortuneBillImportResultVo({
    required this.totalCount,
    required this.successCount,
    required this.failCount,
    List<int> billIdList = const <int>[],
    this.message = '',
  }) : billIdList = List<int>.unmodifiable(billIdList);

  factory FortuneBillImportResultVo.fromJson(Map<String, Object?> json) {
    final List<int> parsedIds = <int>[];
    final Object? rawIds = json['billIdList'] ?? json['billIds'];
    if (rawIds is Iterable) {
      for (final Object? item in rawIds) {
        final int? id = _parseImportInt(item);
        if (id != null && id > 0) {
          parsedIds.add(id);
        }
      }
    }
    final int parsedSuccess = _parseImportInt(json['successCount']) ?? parsedIds.length;
    final int parsedFail = _parseImportInt(json['failCount']) ?? 0;
    final int parsedTotal =
        _parseImportInt(json['totalCount']) ?? (parsedSuccess + parsedFail);
    return FortuneBillImportResultVo(
      totalCount: parsedTotal,
      successCount: parsedSuccess,
      failCount: parsedFail,
      billIdList: parsedIds,
      message: json['message']?.toString().trim() ?? '',
    );
  }

  final int totalCount;
  final int successCount;
  final int failCount;
  final List<int> billIdList;
  final String message;

  @override
  List<Object?> get props => <Object?>[
        totalCount,
        successCount,
        failCount,
        billIdList,
        message,
      ];
}

/// 本地 Excel 导入文件三重前置门禁（① 非空、② `.xls/.xlsx` 大小写不敏感后缀白名单、③ `<= 10MB` 体积上限）。
@immutable
class ValidatedLocalImportExcelFile extends Equatable {
  const ValidatedLocalImportExcelFile({
    required this.fileName,
    required this.extensionLower,
    required this.resolvedMimeType,
    required this.bytes,
  });

  final String fileName;
  final String extensionLower;
  final String resolvedMimeType;
  final Uint8List bytes;

  int get sizeBytes => bytes.length;

  @override
  List<Object?> get props => <Object?>[
        fileName,
        extensionLower,
        resolvedMimeType,
        bytes,
      ];
}

/// 本地 Excel 导入文件三重校验器（不合法时 100% 零网络发包原位拦截）。
@immutable
final class LocalExcelImportFileValidator {
  const LocalExcelImportFileValidator._();

  /// 单次导入工作簿文件体积上限：`10MB` (`10 * 1024 * 1024 = 10,485,760` 字节)。
  static const int maxImportFileSizeBytes = 10 * 1024 * 1024;

  /// 服务端 `FortuneBillImportFileValidator.MAX_IMPORT_ROWS` 单次导入硬上限：`5,000` 行。
  static const int maxServerImportRows = 5000;

  /// 客户端本地对账 CSV 与服务端导出硬上限：`10,000` 行。
  static const int maxExportHardLimitRows = 10000;

  /// 允许上传的工作簿扩展名白名单（大小写不敏感）。
  static const Set<String> allowedExtensions = <String>{'xls', 'xlsx'};

  static ValidatedLocalImportExcelFile validate(
    PickedAttachmentDescriptor picked,
  ) {
    final String cleanName = picked.fileName.trim();
    if (cleanName.isEmpty) {
      throw const ValidationFailure('未识别到有效文件名，请重新选择 .xls 或 .xlsx 工作簿');
    }

    // 校验 ②：后缀白名单（仅允许 .xls / .xlsx，阻断 .csv / .pdf / .png 等）
    final int dotIndex = cleanName.lastIndexOf('.');
    final String extLower = (dotIndex > 0 && dotIndex < cleanName.length - 1)
        ? cleanName.substring(dotIndex + 1).trim().toLowerCase()
        : '';
    if (!allowedExtensions.contains(extLower)) {
      throw ValidationFailure(
        '仅支持导入 .xls 或 .xlsx 格式 Excel 工作簿，已前置拦截不支持的文件格式（$cleanName）',
      );
    }

    // 校验 ①：非空字节校验（0 字节空文件 0 发包阻断）
    if (picked.bytes.isEmpty || picked.sizeBytes <= 0) {
      throw ValidationFailure('所选 Excel 工作簿为空文件（0 字节）：$cleanName');
    }

    // 校验 ③：体积上限校验（> 10MB 0 发包阻断）
    if (picked.bytes.length > maxImportFileSizeBytes ||
        picked.sizeBytes > maxImportFileSizeBytes) {
      throw ValidationFailure(
        '所选 Excel 工作簿超过 10MB 大小上限（当前 ${picked.bytes.length} 字节），请按 5,000 行以内拆分后分批导入',
      );
    }

    final String canonicalMime = extLower == 'xls'
        ? 'application/vnd.ms-excel'
        : 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

    return ValidatedLocalImportExcelFile(
      fileName: cleanName,
      extensionLower: extLower,
      resolvedMimeType: canonicalMime,
      bytes: picked.bytes,
    );
  }
}

/// `POST /fortune/bill/{bookId}/import` 双 `Content-Type` 响应分支枚举。
enum BillExcelImportWireBranch {
  jsonSuccess,
  jsonBusinessError,
  binaryErrorWorkbook,
}

/// `POST /fortune/bill/{bookId}/import` 原始字节流双分支解码结果。
@immutable
class BillExcelImportWireResult extends Equatable {
  const BillExcelImportWireResult._({
    required this.branch,
    this.successVo,
    this.errorBizCode,
    this.errorMessage,
    this.errorWorkbookBytes,
    this.errorWorkbookFileName = defaultErrorWorkbookFileName,
  });

  const BillExcelImportWireResult.jsonSuccess(FortuneBillImportResultVo vo)
      : this._(
          branch: BillExcelImportWireBranch.jsonSuccess,
          successVo: vo,
        );

  const BillExcelImportWireResult.jsonBusinessError({
    required int bizCode,
    required String message,
  }) : this._(
          branch: BillExcelImportWireBranch.jsonBusinessError,
          errorBizCode: bizCode,
          errorMessage: message,
        );

  const BillExcelImportWireResult.binaryErrorWorkbook({
    required Uint8List workbookBytes,
    String fileName = defaultErrorWorkbookFileName,
  }) : this._(
          branch: BillExcelImportWireBranch.binaryErrorWorkbook,
          errorWorkbookBytes: workbookBytes,
          errorWorkbookFileName: fileName,
        );

  static const String defaultErrorWorkbookFileName = '账单导入错误.xlsx';

  final BillExcelImportWireBranch branch;
  final FortuneBillImportResultVo? successVo;
  final int? errorBizCode;
  final String? errorMessage;
  final Uint8List? errorWorkbookBytes;
  final String errorWorkbookFileName;

  @override
  List<Object?> get props => <Object?>[
        branch,
        successVo,
        errorBizCode,
        errorMessage,
        errorWorkbookBytes,
        errorWorkbookFileName,
      ];
}

/// `L2` 账单本地双币种对账 CSV 拉齐与 View 5.2 导入导出中心 API 服务（闭合门禁 `G-M3-05`）。
class BillImportExportApiService {
  BillImportExportApiService({
    required FortuneApiClient? Function() apiClientProvider,
    BillsApiService? billsApiService,
  })  : _apiClientProvider = apiClientProvider,
        _billsApiService = billsApiService ??
            BillsApiService(apiClientProvider: apiClientProvider);

  final FortuneApiClient? Function() _apiClientProvider;
  final BillsApiService _billsApiService;

  /// 本地双币种对账 CSV 分批拉取步长（严格对齐《卷 A-02 §4.1》`pageSize = 500`）。
  static const int csvBatchPageSize = 500;

  /// 拉取期间检测到 `PageDTO.bookRevision` 水位变化时的最大自动重锚次数。
  static const int maxWatermarkReanchorAttempts = 2;

  /// 服务端 `@RequestPart("file")` 严格单数字段名（严禁误传复数 `"files"` 触发 HTTP 400）。
  static const String importMultipartFieldName = 'file';

  /// 可回导 Excel 子集不可回导项透明披露文案（对齐《卷 B-02 §6》）。
  static const String reimportableSubsetDisclosureZh =
      '可回导 Excel 仅导出服务端允许重新导入的流水子集（负收入、负转账、非支/转附加费、关联已停用或重名主数据的流水无法直接回导；如需 100% 全量精准对账，请使用主流水双币种对账 CSV 导出）。';

  FortuneApiClient _requireClient() {
    final FortuneApiClient? client = _apiClientProvider();
    if (client == null) {
      throw const UnauthenticatedSessionException('当前尚未连接受认证 HTTPS 节点');
    }
    return client;
  }

  /// 执行本地双币种对账 CSV 导出的两阶段一致性拉取（三角色 `bookVisitorPermission` 均可调用）：
  /// - Step 1：先发 `pageNum=1, pageSize=1, recycleBin=false` 读取 `total`：
  ///   - `total == 0` -> 返回 `emptyDataset`（零空文件导出）；
  ///   - `total > 10000` -> **100% 本地前置硬阻断**（`0` 次 `pageSize=500` 批量拉取请求）；
  /// - Step 2：对 `1 <= total <= 10000`，以 `pageSize = 500` 分批拉齐（支持 `v1.8.2-freeze` 同向键集游标与旧节点 `OFFSET` 翻页按 `billId` 保序去重，并校验 `bookRevision` 水位一致性防漏行/重行）。
  Future<DualCurrencyCsvDatasetFetchResult> fetchConsistentDatasetForDualCurrencyCsv({
    required int bookId,
    required BillStreamFilterQuery filter,
    required String baseCurrency,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    bool supportsMultiBillTypes = true,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveBookId(bookId);
    final ValidationFailure? preflightErr = filter.validateBeforeRequest();
    if (preflightErr != null) {
      throw preflightErr;
    }

    // 兼容旧 db214a9 节点多选 >= 2 类 billType 的有界预检与归并路径
    if (!supportsMultiBillTypes && filter.billTypes.length >= 2) {
      return await _fetchLegacyMultiTypesCsvDataset(
        bookId: bookId,
        filter: filter,
        baseCurrency: baseCurrency,
        authorizer: authorizer,
        targetGroupRole: targetGroupRole,
      );
    }

    final int? singleLegacyOverride =
        (!supportsMultiBillTypes && filter.billTypes.length == 1)
            ? filter.billTypes.first
            : null;

    // ── Step 1: `pageSize=1` 轻量预检当前筛选 `total` ──
    final BillPageResultDto precheck = await _fetchSingleBillSlice(
      bookId: bookId,
      filter: filter,
      pageSize: 1,
      baseCurrency: baseCurrency,
      singleLegacyBillTypeOverride: singleLegacyOverride,
    );

    if (precheck.total <= 0) {
      return DualCurrencyCsvDatasetFetchResult(
        outcome: DualCurrencyCsvDatasetOutcome.emptyDataset,
        totalCount: 0,
        anchorBookRevision: precheck.bookRevision,
        guidanceMessage: '当前筛选条件下暂无可导出的账单流水。',
      );
    }

    if (precheck.total > LocalExcelImportFileValidator.maxExportHardLimitRows) {
      return DualCurrencyCsvDatasetFetchResult(
        outcome: DualCurrencyCsvDatasetOutcome.rowLimitBlocked,
        totalCount: precheck.total,
        anchorBookRevision: precheck.bookRevision,
        guidanceMessage:
            '当前筛选共匹配 ${precheck.total} 笔流水，超过本地对账 CSV 导出硬上限 10,000 笔，已前置阻断全量拉取。请缩小起止交易日期、收支分类或资金账户范围后分段导出。',
      );
    }

    // ── Step 2: `pageSize = 500` 水位一致性分批拉齐（若中途 bookRevision 漂移，自动从头重锚最多 2 次） ──
    int totalBatchRequests = 0;
    for (int attempt = 0; attempt <= maxWatermarkReanchorAttempts; attempt++) {
      totalBatchRequests += 1;
      final BillPageResultDto firstBatch = await _fetchSingleBillSlice(
        bookId: bookId,
        filter: filter,
        pageSize: csvBatchPageSize,
        baseCurrency: baseCurrency,
        singleLegacyBillTypeOverride: singleLegacyOverride,
      );

      if (firstBatch.total <= 0 || firstBatch.rows.isEmpty) {
        return DualCurrencyCsvDatasetFetchResult(
          outcome: DualCurrencyCsvDatasetOutcome.emptyDataset,
          totalCount: 0,
          anchorBookRevision: firstBatch.bookRevision,
          batchFetchRequestCount: totalBatchRequests,
          watermarkReanchorCount: attempt,
          guidanceMessage: '当前筛选条件下暂无可导出的账单流水。',
        );
      }

      if (firstBatch.total >
          LocalExcelImportFileValidator.maxExportHardLimitRows) {
        return DualCurrencyCsvDatasetFetchResult(
          outcome: DualCurrencyCsvDatasetOutcome.rowLimitBlocked,
          totalCount: firstBatch.total,
          anchorBookRevision: firstBatch.bookRevision,
          batchFetchRequestCount: totalBatchRequests,
          watermarkReanchorCount: attempt,
          guidanceMessage:
              '账本并发更新后当前筛选匹配 ${firstBatch.total} 笔流水（超过 10,000 笔硬上限），请缩小日期或分类筛选范围后重试。',
        );
      }

      final int? anchorRevision = firstBatch.bookRevision;
      final List<FortuneBillDto> collected = <FortuneBillDto>[];
      final Set<int> seenIds = <int>{};
      for (final FortuneBillDto row in firstBatch.rows) {
        if (seenIds.add(row.billId)) {
          collected.add(row);
        }
      }

      bool revisionDrifted = false;

      if (firstBatch.paginationMode == BillPaginationMode.keyset &&
          _hasKeysetNextCursor(firstBatch, filter.orderColumn) &&
          collected.length < firstBatch.total &&
          firstBatch.rows.length >= csvBatchPageSize) {
        String? cursorTradeTime = firstBatch.nextCursorTradeTime;
        String? cursorAmount = firstBatch.nextCursorAmount;
        int? cursorBillId = firstBatch.nextCursorBillId;

        while (cursorBillId != null && collected.length < firstBatch.total) {
          totalBatchRequests += 1;
          final BillPageResultDto nextBatch = await _fetchSingleBillSlice(
            bookId: bookId,
            filter: filter,
            pageSize: csvBatchPageSize,
            baseCurrency: baseCurrency,
            explicitPaginationMode: BillPaginationMode.keyset,
            cursorTradeTime: filter.orderColumn == BillSortColumn.tradeTime
                ? cursorTradeTime
                : null,
            cursorAmount: filter.orderColumn == BillSortColumn.convertedAmount
                ? cursorAmount
                : null,
            cursorBillId: cursorBillId,
          );

          if (anchorRevision != null &&
              nextBatch.bookRevision != null &&
              nextBatch.bookRevision != anchorRevision) {
            revisionDrifted = true;
            break;
          }

          int newlyAdded = 0;
          for (final FortuneBillDto row in nextBatch.rows) {
            if (seenIds.add(row.billId)) {
              collected.add(row);
              newlyAdded += 1;
            }
          }

          if (nextBatch.rows.isEmpty ||
              nextBatch.rows.length < csvBatchPageSize ||
              !_hasKeysetNextCursor(nextBatch, filter.orderColumn) ||
              newlyAdded == 0) {
            break;
          }
          cursorTradeTime = nextBatch.nextCursorTradeTime;
          cursorAmount = nextBatch.nextCursorAmount;
          cursorBillId = nextBatch.nextCursorBillId;
        }
      } else if (collected.length < firstBatch.total &&
          firstBatch.rows.length >= csvBatchPageSize) {
        int pageNum = 2;
        const int maxExpectedPages =
            (LocalExcelImportFileValidator.maxExportHardLimitRows ~/
                    csvBatchPageSize) +
                2;
        while (collected.length < firstBatch.total &&
            pageNum <= maxExpectedPages) {
          totalBatchRequests += 1;
          final BillPageResultDto nextPage = await _fetchSingleBillSlice(
            bookId: bookId,
            filter: filter,
            pageSize: csvBatchPageSize,
            pageNum: pageNum,
            baseCurrency: baseCurrency,
            explicitPaginationMode: (anchorRevision != null)
                ? BillPaginationMode.offset
                : null,
            singleLegacyBillTypeOverride: singleLegacyOverride,
          );

          if (anchorRevision != null &&
              nextPage.bookRevision != null &&
              nextPage.bookRevision != anchorRevision) {
            revisionDrifted = true;
            break;
          }

          for (final FortuneBillDto row in nextPage.rows) {
            if (seenIds.add(row.billId)) {
              collected.add(row);
            }
          }

          if (nextPage.rows.isEmpty ||
              nextPage.rows.length < csvBatchPageSize) {
            break;
          }
          pageNum += 1;
        }
      }

      if (!revisionDrifted) {
        return DualCurrencyCsvDatasetFetchResult(
          outcome: DualCurrencyCsvDatasetOutcome.ready,
          totalCount: collected.length,
          rows: collected,
          anchorBookRevision: anchorRevision,
          batchFetchRequestCount: totalBatchRequests,
          watermarkReanchorCount: attempt,
        );
      }
    }

    throw const FortuneBusinessException(
      bizCode: FortuneBizCodes.invalidParameter,
      message: '导出期间账本持续发生并发写入（bookRevision 水位连续变化），为防止对账漏行或重行已中止，请稍后重试导出',
    );
  }

  Future<DualCurrencyCsvDatasetFetchResult> _fetchLegacyMultiTypesCsvDataset({
    required int bookId,
    required BillStreamFilterQuery filter,
    required String baseCurrency,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    int precheckSum = 0;
    for (final int bt in filter.billTypes) {
      final BillPageResultDto head =
          await _billsApiService.fetchLegacySingleBillTypePage(
        bookId: bookId,
        recycleBin: false,
        filter: filter,
        singleBillType: bt,
        pageNum: 1,
        pageSize: 1,
        baseCurrency: baseCurrency,
        authorizer: authorizer,
        targetGroupRole: targetGroupRole,
      );
      precheckSum += head.total;
      if (precheckSum > LocalExcelImportFileValidator.maxExportHardLimitRows) {
        return DualCurrencyCsvDatasetFetchResult(
          outcome: DualCurrencyCsvDatasetOutcome.rowLimitBlocked,
          totalCount: precheckSum,
          guidanceMessage:
              '当前多选类型累计匹配超过 10,000 笔对账导出硬上限（已检出 $precheckSum 笔），请缩小日期范围分段导出。',
        );
      }
    }
    if (precheckSum <= 0) {
      return DualCurrencyCsvDatasetFetchResult(
        outcome: DualCurrencyCsvDatasetOutcome.emptyDataset,
        totalCount: 0,
        guidanceMessage: '当前筛选条件下暂无可导出的账单流水。',
      );
    }

    final LegacyMergedBillsSnapshot merged =
        await _billsApiService.fetchLegacyMultiBillTypesMergedDataset(
      bookId: bookId,
      recycleBin: false,
      filter: filter,
      baseCurrency: baseCurrency,
      authorizer: authorizer,
      targetGroupRole: targetGroupRole,
    );
    return DualCurrencyCsvDatasetFetchResult(
      outcome: DualCurrencyCsvDatasetOutcome.ready,
      totalCount: merged.sortedRows.length,
      rows: merged.sortedRows,
    );
  }

  Future<BillPageResultDto> _fetchSingleBillSlice({
    required int bookId,
    required BillStreamFilterQuery filter,
    required int pageSize,
    required String baseCurrency,
    int pageNum = 1,
    BillPaginationMode? explicitPaginationMode,
    String? cursorTradeTime,
    String? cursorAmount,
    int? cursorBillId,
    int? singleLegacyBillTypeOverride,
  }) async {
    final Map<String, Object?> queryParams = filter.toWireQueryParameters(
      bookId: bookId,
      recycleBin: false,
      pageSize: pageSize,
      pageNum: pageNum,
      explicitPaginationMode: explicitPaginationMode,
      cursorTradeTime: cursorTradeTime,
      cursorAmount: cursorAmount,
      cursorBillId: cursorBillId,
      singleLegacyBillTypeOverride: singleLegacyBillTypeOverride,
    );
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/bill/getPage',
      queryParameters: queryParams,
    );
    _ensureJsonOk(resp, '拉取账单对账数据集失败');
    final Map<String, Object?>? map = _asMap(resp.data);
    if (map == null) {
      return BillPageResultDto(rows: const <FortuneBillDto>[], total: 0);
    }
    return BillPageResultDto.fromJson(
      map,
      fallbackCurrencyCode: baseCurrency,
    );
  }

  /// View 5.2 功能 1：下载标准导入模板 `GET /fortune/bill/{bookId}/excelTemplate`（`bookVisitorPermission` 三角色全开放，`ResponseType.bytes`）。
  Future<Uint8List> downloadImportExcelTemplate({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveBookId(bookId);
    final FortuneRawBytesResponse resp = await _requireClient().getBytes(
      '/fortune/bill/$bookId/excelTemplate',
    );
    if (resp.bytes.isEmpty) {
      throw const FortuneBusinessException(
        bizCode: -1,
        message: '服务端返回空模板字节流',
      );
    }
    return resp.bytes;
  }

  /// View 5.2 功能 2：导出可回导 Excel 子集 `GET /fortune/bill/import/excel`（`bookVisitorPermission` 三角色开放 + `5,000 / 10,000` 双阈值前置预检）：
  /// - `total == 0` -> `emptyDataset`（`0` 次导出下载发包）；
  /// - `total > 10000` -> `hardBlockedOver10000`（**100% 硬阻断，`0` 次 `/fortune/bill/import/excel` 请求**）；
  /// - `5000 < total <= 10000` -> `segmentedFilterInterceptedOver5000`（**100% 前置拦截提示分段筛选至 `<= 5,000` 行，`0` 次静默下载不可回导超限大表**）；
  /// - `1 <= total <= 5000` -> 调用 `GET /fortune/bill/import/excel` 下载 `.xlsx` 二进制字节流。
  Future<ReimportableExcelSubsetExportResult>
      exportReimportableExcelSubsetWithPreflight({
    required int bookId,
    required BillStreamFilterQuery filter,
    required String baseCurrency,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveBookId(bookId);
    final ValidationFailure? preflightErr = filter.validateBeforeRequest();
    if (preflightErr != null) {
      throw preflightErr;
    }

    final BillPageResultDto precheck = await _fetchSingleBillSlice(
      bookId: bookId,
      filter: filter,
      pageSize: 1,
      baseCurrency: baseCurrency,
    );

    if (precheck.total <= 0) {
      return const ReimportableExcelSubsetExportResult(
        outcome: ReimportableExcelPreflightOutcome.emptyDataset,
        totalCount: 0,
        guidanceMessage: '当前筛选范围内暂无可导出的流水记录。',
      );
    }

    if (precheck.total > LocalExcelImportFileValidator.maxExportHardLimitRows) {
      return ReimportableExcelSubsetExportResult(
        outcome: ReimportableExcelPreflightOutcome.hardBlockedOver10000,
        totalCount: precheck.total,
        guidanceMessage:
            '当前筛选共 ${precheck.total} 笔流水，超过服务端导出硬上限 10,000 笔，已前置阻断下载请求。请缩小起止交易日期至 5,000 笔以内分段导出。',
      );
    }

    if (precheck.total > LocalExcelImportFileValidator.maxServerImportRows) {
      return ReimportableExcelSubsetExportResult(
        outcome:
            ReimportableExcelPreflightOutcome.segmentedFilterInterceptedOver5000,
        totalCount: precheck.total,
        guidanceMessage:
            '当前筛选共 ${precheck.total} 笔流水，超过服务端单次导入上限 5,000 行（MAX_IMPORT_ROWS = 5000）。直接导出整表将无法一次性重新导入，已前置拦截：请先调整起止交易日期分段筛选至 <= 5,000 笔后再导出。',
      );
    }

    final Map<String, Object?> exportQuery = filter.toWireQueryParameters(
      bookId: bookId,
      recycleBin: false,
      pageSize: LocalExcelImportFileValidator.maxServerImportRows,
    )
      ..remove('pageNum')
      ..remove('pageSize');

    final FortuneRawBytesResponse rawResp = await _requireClient().getBytes(
      '/fortune/bill/import/excel',
      queryParameters: exportQuery,
    );
    if (rawResp.bytes.isEmpty) {
      throw const FortuneBusinessException(
        bizCode: -1,
        message: '可回导 Excel 子集响应字节为空',
      );
    }

    return ReimportableExcelSubsetExportResult(
      outcome: ReimportableExcelPreflightOutcome.exportedWorkbook,
      totalCount: precheck.total,
      workbookBytes: rawResp.bytes,
      suggestedFileName: '好记可回导流水子集_账本$bookId.xlsx',
    );
  }

  /// View 5.2 功能 3：批量导入 Excel 工作簿 `POST /fortune/bill/{bookId}/import`：
  /// - 权限门禁：`bookActorPermission`（`VISITOR=3` 100% 零发包抛出 `RbacPermissionDeniedException`）；
  /// - 本地三重校验：① 非空、② `.xls/.xlsx` 大小写不敏感后缀、③ `<= 10MB`（违规 0 发包抛出 `ValidationFailure`）；
  /// - 传输与双 `Content-Type` 分支路由：单数分片名 `"file"` + `ResponseType.bytes`，零 JSON 误解码崩溃识别 `application/json` vs `application/octet-stream` (`账单导入错误.xlsx`)。
  Future<BillExcelImportWireResult> uploadBillImportExcel({
    required int bookId,
    required PickedAttachmentDescriptor pickedFile,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _requirePositiveBookId(bookId);
    final ValidatedLocalImportExcelFile validated =
        LocalExcelImportFileValidator.validate(pickedFile);

    late final FortuneRawBytesResponse rawResp;
    try {
      rawResp = await _requireClient().postSingleMultipartFileBytes(
        '/fortune/bill/$bookId/import',
        fieldName: importMultipartFieldName,
        bytes: validated.bytes,
        fileName: validated.fileName,
        mimeType: validated.resolvedMimeType,
      );
    } on FortuneBusinessException catch (e) {
      return BillExcelImportWireResult.jsonBusinessError(
        bizCode: e.bizCode,
        message: e.message,
      );
    }

    // 分支 B：优先判定二进制错误回执工作簿（octet-stream / Excel MIME / Content-Disposition 含 xlsx / ZIP 或 OLE2 魔数）
    if (_isErrorWorkbookResponse(rawResp)) {
      return BillExcelImportWireResult.binaryErrorWorkbook(
        workbookBytes: rawResp.bytes,
        fileName: _resolveErrorWorkbookFileName(rawResp.contentDisposition),
      );
    }

    // 分支 A：UTF-8 JSON ResponseDTO
    try {
      final String jsonText =
          utf8.decode(rawResp.bytes, allowMalformed: false).trim();
      final Object? decoded = jsonDecode(jsonText);
      final Map<String, Object?>? envelope = _asMap(decoded);
      if (envelope == null) {
        return const BillExcelImportWireResult.jsonBusinessError(
          bizCode: -1,
          message: '导入响应格式异常：未收到有效 ResponseDTO 对象',
        );
      }
      final int code =
          _parseImportInt(envelope['code']) ?? FortuneBizCodes.success;
      final String msg = envelope['msg']?.toString().trim() ?? '';
      if (code != FortuneBizCodes.success) {
        return BillExcelImportWireResult.jsonBusinessError(
          bizCode: code,
          message: msg.isNotEmpty ? msg : '账单导入校验未通过 (code=$code)',
        );
      }
      final Map<String, Object?> dataMap =
          _asMap(envelope['data']) ?? const <String, Object?>{};
      final FortuneBillImportResultVo vo =
          FortuneBillImportResultVo.fromJson(dataMap);
      return BillExcelImportWireResult.jsonSuccess(vo);
    } on FormatException {
      // 若服务端未携带标准 Content-Type 头但返回了非 UTF-8 二进制流，安全兜底归入错误工作簿分支而非崩溃！
      if (rawResp.bytes.isNotEmpty) {
        return BillExcelImportWireResult.binaryErrorWorkbook(
          workbookBytes: rawResp.bytes,
          fileName: _resolveErrorWorkbookFileName(rawResp.contentDisposition),
        );
      }
      return const BillExcelImportWireResult.jsonBusinessError(
        bizCode: -1,
        message: '服务端返回了无法解析的空导入回执',
      );
    }
  }

  static bool _isErrorWorkbookResponse(FortuneRawBytesResponse resp) {
    if (resp.isBinaryWorkbookOrOctetStream) {
      return true;
    }
    final String disp = (resp.contentDisposition ?? '').toLowerCase();
    if (disp.contains('.xlsx') ||
        disp.contains('.xls') ||
        disp.contains('%e8%b4%a6%e5%8d%95%e5%af%bc%e5%85%a5%e9%94%99%e8%af%af') ||
        disp.contains('账单导入错误')) {
      return true;
    }
    if (!resp.hasJsonContentType && !_looksLikeJsonBytes(resp.bytes)) {
      return resp.bytes.isNotEmpty;
    }
    return false;
  }

  static bool _looksLikeJsonBytes(Uint8List bytes) {
    int i = 0;
    if (bytes.length >= 3 &&
        bytes[0] == 0xEF &&
        bytes[1] == 0xBB &&
        bytes[2] == 0xBF) {
      i = 3;
    }
    while (i < bytes.length) {
      final int b = bytes[i];
      if (b == 0x20 || b == 0x09 || b == 0x0A || b == 0x0D) {
        i += 1;
        continue;
      }
      return b == 0x7B;
    }
    return false;
  }

  static String _resolveErrorWorkbookFileName(String? rawDisposition) {
    if (rawDisposition == null || rawDisposition.trim().isEmpty) {
      return BillExcelImportWireResult.defaultErrorWorkbookFileName;
    }
    final String trimmed = rawDisposition.trim();
    final RegExp utf8StarPattern =
        RegExp(r"filename\*=UTF-8''([^;\s]+)", caseSensitive: false);
    final RegExpMatch? starMatch = utf8StarPattern.firstMatch(trimmed);
    if (starMatch != null) {
      final String encoded = starMatch.group(1)!.replaceAll('"', '').trim();
      final String? decoded = _tryDecodeUriComponent(encoded);
      if (decoded != null && decoded.isNotEmpty) {
        return _sanitizeExportFileName(decoded);
      }
    }
    final RegExp plainNamePattern =
        RegExp('filename="?([^";]+)"?', caseSensitive: false);
    final RegExpMatch? plainMatch = plainNamePattern.firstMatch(trimmed);
    if (plainMatch != null) {
      final String candidate = plainMatch.group(1)!.trim();
      if (candidate.isNotEmpty &&
          (candidate.toLowerCase().endsWith('.xlsx') ||
              candidate.toLowerCase().endsWith('.xls'))) {
        final String? decoded = _tryDecodeUriComponent(candidate);
        if (decoded != null && decoded.contains('账单导入错误')) {
          return _sanitizeExportFileName(decoded);
        }
      }
    }
    return BillExcelImportWireResult.defaultErrorWorkbookFileName;
  }

  static String _sanitizeExportFileName(String raw) {
    final String cleaned =
        raw.replaceAll(RegExp(r'[\\/:*?"<>|\r\n]+'), '_').trim();
    if (cleaned.isEmpty) {
      return BillExcelImportWireResult.defaultErrorWorkbookFileName;
    }
    return cleaned;
  }

  static bool _hasKeysetNextCursor(
    BillPageResultDto page,
    BillSortColumn orderColumn,
  ) {
    if (page.nextCursorBillId == null) {
      return false;
    }
    if (orderColumn == BillSortColumn.convertedAmount) {
      return page.nextCursorAmount != null && page.nextCursorAmount!.isNotEmpty;
    }
    return page.nextCursorTradeTime != null &&
        page.nextCursorTradeTime!.isNotEmpty;
  }

  static String? _tryDecodeUriComponent(String encoded) {
    if (RegExp('%(?![0-9A-Fa-f]{2})').hasMatch(encoded)) {
      return null;
    }
    return Uri.decodeComponent(encoded).trim();
  }

  static void _requirePositiveBookId(int bookId) {
    if (bookId <= 0) {
      throw const ValidationFailure('账本 ID 必须为正整数');
    }
  }

  static void _ensureJsonOk(FortuneApiResponse<Object?> resp, String fallback) {
    if (resp.code != FortuneBizCodes.success) {
      throw FortuneBusinessException(
        bizCode: resp.code,
        message: resp.message.trim().isNotEmpty ? resp.message.trim() : fallback,
      );
    }
  }
}

Map<String, Object?>? _asMap(Object? raw) {
  if (raw is Map) {
    return raw.map(
      (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
    );
  }
  return null;
}

int? _parseImportInt(Object? raw) {
  if (raw == null) {
    return null;
  }
  if (raw is int) {
    return raw;
  }
  if (raw is num) {
    return raw.toInt();
  }
  return int.tryParse(raw.toString().trim());
}

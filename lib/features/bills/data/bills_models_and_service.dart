import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:meta/meta.dart';

/// 旧 `db214a9` 节点不支持 `Compat P4` 多值 `billTypes` 时的有界拉齐与同向确定性归并快照。
@immutable
class LegacyMergedBillsSnapshot extends Equatable {
  LegacyMergedBillsSnapshot({
    required List<FortuneBillDto> sortedRows,
    required this.total,
    required this.fetchedTypeCount,
  }) : sortedRows = List<FortuneBillDto>.unmodifiable(sortedRows);

  final List<FortuneBillDto> sortedRows;
  final int total;
  final int fetchedTypeCount;

  BillPageResultDto slicePage({
    required int pageNum,
    required int pageSize,
  }) {
    final int safePage = pageNum < 1 ? 1 : pageNum;
    final int start = (safePage - 1) * pageSize;
    if (start >= sortedRows.length) {
      return BillPageResultDto(
        rows: const <FortuneBillDto>[],
        total: total,
      );
    }
    final int end = (start + pageSize > sortedRows.length)
        ? sortedRows.length
        : (start + pageSize);
    return BillPageResultDto(
      rows: sortedRows.sublist(start, end),
      total: total,
    );
  }

  @override
  List<Object?> get props => <Object?>[sortedRows, total, fetchedTypeCount];
}

/// `L2` 主流水查询、旧节点 12 类 `billTypes` 确定性归并回退、行级高频写动作与票据读取 API 服务。
class BillsApiService {
  BillsApiService({
    required FortuneApiClient? Function() apiClientProvider,
  }) : _apiClientProvider = apiClientProvider;

  final FortuneApiClient? Function() _apiClientProvider;

  FortuneApiClient? Function() get apiClientProvider => _apiClientProvider;

  /// 旧 `db214a9` 多选 `billTypes` 单类型有界分页步长（对齐《卷 A-02 §4.1》）。
  static const int legacyPerTypeFetchPageSize = 500;

  /// 旧 `db214a9` 多选 `billTypes` 客户端内存合并总行数硬上限（超 `10,000` 行原位引导缩小日期范围防 OOM）。
  static const int legacyMergeMaxTotalRows = 10000;

  bool get hasConnectedClient => _apiClientProvider() != null;

  FortuneApiClient _requireClient() {
    final FortuneApiClient? client = _apiClientProvider();
    if (client == null) {
      throw const UnauthenticatedSessionException('当前尚未连接受认证 HTTPS 节点');
    }
    return client;
  }

  /// 主流水分页查询：`GET /fortune/bill/getPage`（内置 17 参数映射、集合 `<= 500` 前置阻断与防 `103` 游标严格互斥校验）。
  Future<BillPageResultDto> fetchBillsPage({
    required int bookId,
    required bool recycleBin,
    required BillStreamFilterQuery filter,
    required int pageSize,
    required String baseCurrency,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int pageNum = 1,
    BillPaginationMode? explicitPaginationMode,
    String? cursorTradeTime,
    String? cursorAmount,
    int? cursorBillId,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    // 单选 1 种 billType 时，若调用方希望兼容所有基线，toWireQueryParameters 默认走 billTypes；
    // 当显式连接旧 db214a9 节点且仅选 1 类时可由 fetchLegacySingleOrMerged 路由单值 billType。
    final Map<String, Object?> queryParams = filter.toWireQueryParameters(
      bookId: bookId,
      recycleBin: recycleBin,
      pageSize: pageSize,
      pageNum: pageNum,
      explicitPaginationMode: explicitPaginationMode,
      cursorTradeTime: cursorTradeTime,
      cursorAmount: cursorAmount,
      cursorBillId: cursorBillId,
    );

    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/bill/getPage',
      queryParameters: queryParams,
    );
    _ensureOk(resp, '分页查询账单流水失败');
    final Map<String, Object?>? map = _asBillMap(resp.data);
    if (map == null) {
      return BillPageResultDto(rows: const <FortuneBillDto>[], total: 0);
    }
    return BillPageResultDto.fromJson(
      map,
      fallbackCurrencyCode: baseCurrency,
    );
  }

  /// 一次性轻量 `billTypes=-1` 能力探针（当未显式获知节点基线且多选 `>= 2` 类 `billTypes` 时探测服务端是否绑定 `FortuneBillQuery.billTypes`）：
  /// - `v1.8.2-freeze`：`FortuneBillQuery.normalizeAndValidateBillTypes` 强校验 `-1` 非法返回 `code == 103` -> 证明服务端已支持 `billTypes`！
  /// - `839f0b2`：`SQL IN (-1)` 生效，返回 `code == 0` 且 `rows: [], total: 0` -> 证明服务端已支持 `billTypes`！
  /// - `db214a9`：`FortuneBillQuery` 无 `billTypes` 属性，Spring 忽略该参数返回全账本流水（`total > 0`）-> 判定为不支持，切回分类型归并路径！
  Future<bool> probeMultiBillTypesSupport({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    try {
      final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
        '/fortune/bill/getPage',
        queryParameters: <String, Object?>{
          'bookId': bookId,
          'billTypes': '-1',
          'recycleBin': false,
          'pageNum': 1,
          'pageSize': 1,
        },
      );
      if (resp.code == FortuneBizCodes.invalidParameter) {
        return true;
      }
      final Map<String, Object?>? map = _asBillMap(resp.data);
      final int total = _parseInt(map?['total']) ?? 0;
      return total == 0;
    } on FortuneBusinessException catch (e) {
      if (e.bizCode == FortuneBizCodes.invalidParameter) {
        return true;
      }
      rethrow;
    }
  }

  /// 旧 `db214a9` 节点单值 `billType` 直查（当 `filter.billTypes.length == 1` 时直接映射旧字段 `billType`）。
  Future<BillPageResultDto> fetchLegacySingleBillTypePage({
    required int bookId,
    required bool recycleBin,
    required BillStreamFilterQuery filter,
    required int singleBillType,
    required int pageNum,
    required int pageSize,
    required String baseCurrency,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> queryParams = filter.toWireQueryParameters(
      bookId: bookId,
      recycleBin: recycleBin,
      pageSize: pageSize,
      pageNum: pageNum,
      singleLegacyBillTypeOverride: singleBillType,
    );
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/bill/getPage',
      queryParameters: queryParams,
    );
    _ensureOk(resp, '按单类型查询旧节点流水失败');
    final Map<String, Object?>? map = _asBillMap(resp.data);
    if (map == null) {
      return BillPageResultDto(rows: const <FortuneBillDto>[], total: 0);
    }
    return BillPageResultDto.fromJson(
      map,
      fallbackCurrencyCode: baseCurrency,
    );
  }

  /// 旧 `db214a9` 节点多选 `>= 2` 种 `billType` 有界拉取 + 同向 `(orderColumn, billId)` 确定性归并排序（0 能力退化）。
  Future<LegacyMergedBillsSnapshot> fetchLegacyMultiBillTypesMergedDataset({
    required int bookId,
    required bool recycleBin,
    required BillStreamFilterQuery filter,
    required String baseCurrency,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final ValidationFailure? preflightErr = filter.validateBeforeRequest();
    if (preflightErr != null) {
      throw preflightErr;
    }

    final Map<int, FortuneBillDto> mergedById = <int, FortuneBillDto>{};
    int cumulativeMatchedTotal = 0;

    for (final int bt in filter.billTypes) {
      int pageNum = 1;
      while (true) {
        final BillPageResultDto slice = await fetchLegacySingleBillTypePage(
          bookId: bookId,
          recycleBin: recycleBin,
          filter: filter,
          singleBillType: bt,
          pageNum: pageNum,
          pageSize: legacyPerTypeFetchPageSize,
          baseCurrency: baseCurrency,
          authorizer: authorizer,
          targetGroupRole: targetGroupRole,
        );
        if (pageNum == 1) {
          cumulativeMatchedTotal += slice.total;
          if (cumulativeMatchedTotal > legacyMergeMaxTotalRows) {
            throw ValidationFailure(
              '当前多选流水类型在旧版节点下累计匹配 $cumulativeMatchedTotal 笔（超过 $legacyMergeMaxTotalRows 笔内存保护上限），请先缩小起止交易日期筛选范围',
            );
          }
        }
        for (final FortuneBillDto row in slice.rows) {
          mergedById[row.billId] = row;
          if (mergedById.length > legacyMergeMaxTotalRows) {
            throw const ValidationFailure(
              '旧版节点多类型归并结果超过 10,000 笔安全上限，请缩小日期筛选范围',
            );
          }
        }
        if (slice.rows.isEmpty ||
            slice.rows.length < legacyPerTypeFetchPageSize ||
            pageNum * legacyPerTypeFetchPageSize >= slice.total) {
          break;
        }
        pageNum += 1;
      }
    }

    final List<FortuneBillDto> sorted = mergedById.values.toList();
    sortBillsCoDirectionally(
      sorted,
      orderColumn: filter.orderColumn,
      orderDirection: filter.orderDirection,
      bookBaseCurrency: baseCurrency,
    );

    return LegacyMergedBillsSnapshot(
      sortedRows: sorted,
      total: sorted.length,
      fetchedTypeCount: filter.billTypes.length,
    );
  }

  /// 按 `M0-S4` 严格同向全序规则对流水列表原地排序：
  /// - `tradeTime` 模式：`(tradeTime, billId)` 同为 `DESC` 或同为 `ASC`；
  /// - `convertedAmount` 模式：`(effectiveBookConvertedAmount, billId)` 同为 `DESC` 或同为 `ASC`。
  static void sortBillsCoDirectionally(
    List<FortuneBillDto> list, {
    required BillSortColumn orderColumn,
    required BillSortDirection orderDirection,
    required String bookBaseCurrency,
  }) {
    final bool asc = orderDirection == BillSortDirection.ascending;
    list.sort((FortuneBillDto a, FortuneBillDto b) {
      late final int primaryCmp;
      if (orderColumn == BillSortColumn.convertedAmount) {
        final DecimalMoney amtA = a.resolveEffectiveBookConvertedAmount(
              bookBaseCurrency: bookBaseCurrency,
            ) ??
            a.amount;
        final DecimalMoney amtB = b.resolveEffectiveBookConvertedAmount(
              bookBaseCurrency: bookBaseCurrency,
            ) ??
            b.amount;
        primaryCmp = amtA.compareTo(amtB);
      } else {
        primaryCmp = a.tradeTime.compareTo(b.tradeTime);
      }
      final int tieCmp =
          primaryCmp != 0 ? primaryCmp : a.billId.compareTo(b.billId);
      return asc ? tieCmp : -tieCmp;
    });
  }

  /// 行级动作 1：确认 / 取消确认账单
  /// `PATCH /fortune/bill/{bookId}/{billId}/confirm` | `PATCH /fortune/bill/{bookId}/{billId}/unConfirm`
  /// （受 `bookActorPermission` 门控，`VISITOR=3` 0 发包硬拦截；`ADJUST=4` 前置拦截防 `28010`）。
  Future<void> setBillConfirmStatus({
    required int bookId,
    required int billId,
    required int billType,
    required bool confirmed,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, '账本 ID');
    _requirePositiveId(billId, '流水 ID');
    if (billType == 4) {
      throw const FortuneBusinessException(
        bizCode: FortuneBizCodes.adjustBillImmutable,
        message: '余额调整流水不支持切换确认状态',
      );
    }
    final String action = confirmed ? 'confirm' : 'unConfirm';
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/bill/$bookId/$billId/$action',
    );
    _ensureOk(resp, confirmed ? '确认流水失败' : '取消确认流水失败');
  }

  /// 行级动作 2：计入统计 / 取消计入统计
  /// `PATCH /fortune/bill/{bookId}/{billId}/include` | `PATCH /fortune/bill/{bookId}/{billId}/exclude`
  /// （受 `bookActorPermission` 门控，`VISITOR=3` 0 发包硬拦截；`ADJUST=4` 前置拦截防 `28010`）。
  Future<void> setBillIncludeStatus({
    required int bookId,
    required int billId,
    required int billType,
    required bool included,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, '账本 ID');
    _requirePositiveId(billId, '流水 ID');
    if (billType == 4) {
      throw const FortuneBusinessException(
        bizCode: FortuneBizCodes.adjustBillImmutable,
        message: '余额调整流水不支持切换统计口径',
      );
    }
    final String action = included ? 'include' : 'exclude';
    final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
      '/fortune/bill/$bookId/$billId/$action',
    );
    _ensureOk(resp, included ? '设为计入统计失败' : '取消计入统计失败');
  }

  /// 行级动作 3：删除（移入回收站 / 软删）流水
  /// `DELETE /fortune/bill/{bookId}/{billId}/remove`（受 `bookActorPermission` 门控，`VISITOR=3` 0 发包硬拦截）。
  Future<void> removeBill({
    required int bookId,
    required int billId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, '账本 ID');
    _requirePositiveId(billId, '流水 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().deleteJson(
      '/fortune/bill/$bookId/$billId/remove',
    );
    _ensureOk(resp, '删除账单流水失败');
  }

  /// 查询账单关联票据附件：`GET /fortune/bill/file/{billId}/getByBillId`（供 `#12 goods_lightbox` 缩放预览）。
  Future<List<FortuneFileVo>> fetchBillFiles({
    required int billId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(billId, '流水 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/bill/file/$billId/getByBillId',
    );
    _ensureOk(resp, '读取账单票据附件失败');
    final Object? raw = resp.data;
    if (raw is! Iterable) {
      return const <FortuneFileVo>[];
    }
    final List<FortuneFileVo> files = <FortuneFileVo>[];
    for (final Object? item in raw) {
      final Map<String, Object?>? m = _asBillMap(item);
      if (m != null) {
        files.add(FortuneFileVo.fromJson(m));
      }
    }
    return files;
  }

  static void _requirePositiveId(int value, String label) {
    if (value <= 0) {
      throw ValidationFailure('$label 必须为正整数');
    }
  }

  static void _ensureOk(FortuneApiResponse<Object?> resp, String fallback) {
    if (resp.code != FortuneBizCodes.success) {
      throw FortuneBusinessException(
        bizCode: resp.code,
        message: resp.message.trim().isNotEmpty ? resp.message.trim() : fallback,
      );
    }
  }

  /// 提交服务端 `v1.9.3+` 关联退款红字冲销 `POST /fortune/bill/refund`。
  /// 若握手版本 `< 1.9.3` 或旧版服务端返回 `404`，统一抛出友好升级提示异常。
  Future<int> submitBillRefund({
    required BillRefundCreateCommand command,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    ServerNodeBaselineInfo? nodeBaseline,
    String upgradeHintMessage =
        '当前服务端版本低于 v1.9.3，请将服务端升级至 v1.9.3+ 以启用关联退款冲销',
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    if (command.bookId <= 0 || command.refundOfBillId <= 0) {
      throw const ValidationFailure('账本 ID 与原支出账单 ID 必须为正整数');
    }
    if (command.accountId <= 0) {
      throw const ValidationFailure('请选择有效的退款到账账户');
    }
    if (!command.amount.isPositive) {
      throw const ValidationFailure('退款金额必须大于 0');
    }
    if (nodeBaseline != null && !nodeBaseline.supportsLinkedRefundV193) {
      throw FortuneBusinessException(
        bizCode: 404,
        message: upgradeHintMessage,
      );
    }
    try {
      final FortuneApiResponse<Object?> resp = await _requireClient().postJson(
        '/fortune/bill/refund',
        body: command.toJson(),
      );
      if (resp.httpStatus == 404 || resp.code == 404 || resp.code == -404) {
        throw FortuneBusinessException(
          bizCode: 404,
          message: upgradeHintMessage,
        );
      }
      if (resp.code != FortuneBizCodes.success) {
        throw FortuneBusinessException(
          bizCode: resp.code,
          message: resp.message.trim().isNotEmpty
              ? resp.message.trim()
              : '提交关联退款失败',
        );
      }
      final Object? d = resp.data;
      if (d is int) return d;
      if (d is num) return d.toInt();
      if (d is Map) {
        final Object? rawId = d['billId'] ?? d['id'];
        if (rawId is num) return rawId.toInt();
        return int.tryParse('${rawId ?? ""}') ?? 0;
      }
      return int.tryParse('${d ?? ""}') ?? 0;
    } on UnexpectedHtmlResponseException catch (e) {
      if (e.httpStatus == 404) {
        throw FortuneBusinessException(
          bizCode: 404,
          message: upgradeHintMessage,
        );
      }
      rethrow;
    } on FortuneBusinessException {
      rethrow;
    } on ValidationFailure {
      rethrow;
    } on RbacPermissionDeniedException {
      rethrow;
    } on Object catch (e) {
      if ('$e'.contains('404')) {
        throw FortuneBusinessException(
          bizCode: 404,
          message: upgradeHintMessage,
        );
      }
      rethrow;
    }
  }

  /// 查询原支出单关联的全部退款明细 `GET /fortune/bill/{bookId}/{billId}/refunds`。
  Future<List<FortuneBillDto>> fetchBillRefunds({
    required int bookId,
    required int billId,
    required String baseCurrency,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    if (bookId <= 0 || billId <= 0) {
      return const <FortuneBillDto>[];
    }
    try {
      final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
        '/fortune/bill/$bookId/$billId/refunds',
      );
      if (resp.httpStatus == 404 || resp.code == 404 || resp.code == -404) {
        return const <FortuneBillDto>[];
      }
      if (resp.code != FortuneBizCodes.success) {
        return const <FortuneBillDto>[];
      }
      final Object? data = resp.data;
      Iterable<Object?>? rawList;
      if (data is Iterable<Object?>) {
        rawList = data;
      } else if (data is Map<Object?, Object?>) {
        final Object? candidate = data['rows'] ?? data['records'] ?? data['list'];
        if (candidate is Iterable<Object?>) {
          rawList = candidate;
        }
      }
      if (rawList == null) {
        return const <FortuneBillDto>[];
      }
      final List<FortuneBillDto> out = <FortuneBillDto>[];
      for (final Object? item in rawList) {
        if (item is Map) {
          out.add(
            FortuneBillDto.fromJson(
              item.map(
                (Object? k, Object? v) =>
                    MapEntry<String, Object?>(k.toString(), v),
              ),
              fallbackCurrencyCode: baseCurrency,
            ),
          );
        }
      }
      return out;
    } on Object {
      return const <FortuneBillDto>[];
    }
  }
}

Map<String, Object?>? _asBillMap(Object? raw) {
  if (raw is Map) {
    return raw.map(
      (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
    );
  }
  return null;
}

int? _parseInt(Object? raw) {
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

/// 关联退款入账请求命令对象（1:1 对齐服务端 v1.9.3 `POST /fortune/bill/refund` 契约）。
@immutable
class BillRefundCreateCommand extends Equatable {
  BillRefundCreateCommand({
    required this.bookId,
    required this.refundOfBillId,
    required this.accountId,
    required this.amount,
    required this.tradeTime,
    required this.title,
    required this.requestId,
    DecimalMoney? convertedAmount,
    this.categoryId,
    List<int> tagIds = const <int>[],
    this.payeeId,
    this.confirm = true,
    this.include = true,
    this.remark = '',
  })  : convertedAmount = convertedAmount ?? amount,
        tagIds = List<int>.unmodifiable(tagIds);

  final int bookId;
  final int refundOfBillId;
  final int accountId;
  final DecimalMoney amount;
  final DecimalMoney convertedAmount;
  final String tradeTime;
  final String title;
  final int? categoryId;
  final List<int> tagIds;
  final int? payeeId;
  final bool confirm;
  final bool include;
  final String remark;
  final String requestId;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'bookId': bookId,
      'refundOfBillId': refundOfBillId,
      'accountId': accountId,
      'amount': amount.toWirePreservingHistoricalScale(),
      'convertedAmount': convertedAmount.toWirePreservingHistoricalScale(),
      'tradeTime': tradeTime,
      'title': title.trim(),
      if (categoryId != null && categoryId! > 0) 'categoryId': categoryId,
      'tagIds': tagIds,
      if (payeeId != null && payeeId! > 0) 'payeeId': payeeId,
      'confirm': confirm,
      'include': include,
      'remark': remark.trim(),
      'requestId': requestId,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        bookId,
        refundOfBillId,
        accountId,
        amount,
        convertedAmount,
        tradeTime,
        title,
        categoryId,
        tagIds,
        payeeId,
        confirm,
        include,
        remark,
        requestId,
      ];
}

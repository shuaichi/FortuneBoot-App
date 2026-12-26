import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/calendar/trusted_clock.dart';
import 'package:fortuneboot/core/errors/fortune_failure.dart';
import 'package:fortuneboot/core/money/decimal_money.dart';
import 'package:fortuneboot/core/network/fortune_api_client.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:meta/meta.dart';

/// `30016`（`ORDER_REQUEST_CONFLICT`）同 `requestId` 异参幂等冲突确定性阻断快照。
@immutable
class FinanceOrderRequestConflict30016Dto extends Equatable {
  const FinanceOrderRequestConflict30016Dto({
    required this.orderId,
    required this.bookId,
    required this.conflictedRequestId,
    required this.attemptedOperationLabelZh,
    required this.serverMessage,
  });

  final int orderId;
  final int bookId;
  final String conflictedRequestId;
  final String attemptedOperationLabelZh;
  final String serverMessage;

  @override
  List<Object?> get props => <Object?>[
        orderId,
        bookId,
        conflictedRequestId,
        attemptedOperationLabelZh,
        serverMessage,
      ];
}

/// 单据往来对象商户选项 DTO（**严格仅源自当前账本启用 `FortunePayee`，绝不混入记账成员 `FortuneMember`！**）。
@immutable
class FinanceOrderCounterpartyPayeeOptionDto extends Equatable {
  const FinanceOrderCounterpartyPayeeOptionDto({
    required this.payeeId,
    required this.payeeName,
    this.canExpense = true,
    this.canIncome = true,
    this.remark = '',
  });

  factory FinanceOrderCounterpartyPayeeOptionDto.fromPayeeJson(
    Map<String, Object?> json,
  ) {
    return FinanceOrderCounterpartyPayeeOptionDto(
      payeeId: _parseSvcInt(json['payeeId'] ?? json['id']) ?? 0,
      payeeName: (json['payeeName'] ?? json['name'])?.toString().trim() ?? '',
      canExpense: _parseSvcBool(json['canExpense'], fallback: true),
      canIncome: _parseSvcBool(json['canIncome'], fallback: true),
      remark: json['remark']?.toString().trim() ?? '',
    );
  }

  factory FinanceOrderCounterpartyPayeeOptionDto.fromFilterOption(
    FilterDictionaryOptionDto opt,
  ) {
    return FinanceOrderCounterpartyPayeeOptionDto(
      payeeId: opt.id,
      payeeName: opt.name.trim(),
      canExpense: opt.canExpense,
      canIncome: opt.canIncome,
    );
  }

  final int payeeId;
  final String payeeName;
  final bool canExpense;
  final bool canIncome;
  final String remark;

  @override
  List<Object?> get props => <Object?>[
        payeeId,
        payeeName,
        canExpense,
        canIncome,
        remark,
      ];
}

/// `L2` `finance_orders` 单据 V2 完整 15 端点网络读写服务（同时实现 `L3 OrderV2QuickAddPort` 供 `L1` 注入 `QuickAdd`，零 `L2 <-> L2` 横向依赖）。
///
/// 【工程约束 / 防误报】
/// 1. `POST /fortune/finance/order/v2/create` 经 `FinanceOrderCreateCommandDto.toWireJson()` 序列化，
///    从结构上 100% 禁止携带 `'expectedVersion'` 键（闭合 `G-M4-01`）；
/// 2. 其余所有单据与分录写端点统一强制携带 `requestId`（同步写入 `X-Client-Request-Id` 头）与 `expectedVersion`，
///    且严格对齐 URL Path ID 与请求体 Body ID（防服务端 `requirePathMatch` 抛 `ORDER_BOOK_NOT_MATCH`）；
/// 3. 全部单据 V2 分页查询（`/page`、`/entries`、`/options`、`/reconciliation`、`/audit`）统一经 `clampFinanceOrderV2PageSize` 钳制 `pageSize ∈ 1..100`（防 `@Max(100)` 抛 `103`）；
/// 4. 切换单内分录 `PATCH /fortune/bill/{bookId}/{billId}/include|exclude` 后服务端会递增 `order.version`，
///    本服务在 `toggleEntryIncludeAndRefreshDetail` 中强制紧随重拉 `GET /fortune/finance/order/v2/{bookId}/{orderId}` 刷新版本号。
class FinanceOrdersApiService
    implements OrderV2QuickAddPort, FinanceOrderSummaryLookupPort {
  const FinanceOrdersApiService({
    required FortuneApiClient? Function() apiClientProvider,
    UuidV4Generator uuidGenerator = const UuidV4Generator(),
  })  : _apiClientProvider = apiClientProvider,
        _uuidGenerator = uuidGenerator;

  static const String _baseV2Path = '/fortune/finance/order/v2';

  final FortuneApiClient? Function() _apiClientProvider;
  final UuidV4Generator _uuidGenerator;

  bool get hasActiveClient => _apiClientProvider() != null;

  TrustedServerClockTracker? get activeClockTracker =>
      _apiClientProvider()?.clockTracker;

  String nextRequestId() => _uuidGenerator.nextUuid();

  FortuneApiClient _requireClient() {
    final FortuneApiClient? client = _apiClientProvider();
    if (client == null) {
      throw const UnauthenticatedSessionException('尚未建立受认证 HTTPS 节点会话');
    }
    return client;
  }

  // ── [1/15] GET /fortune/finance/order/v2/page (@Max(100), bookVisitorPermission) ──
  Future<FinanceOrderPageDto<FinanceOrderDetailDto>> fetchOrderPage({
    required int bookId,
    required FinanceOrderPageQueryDto query,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, '账本 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '$_baseV2Path/page',
      queryParameters: query.toWireQueryParameters(bookId: bookId),
    );
    _ensureOk(resp, '分页查询单据列表失败');
    return FinanceOrderPageDto<FinanceOrderDetailDto>.fromJson(
      resp.data,
      FinanceOrderDetailDto.fromJson,
    );
  }

  // ── [2/15] GET /fortune/finance/order/v2/{bookId}/summary (bookVisitorPermission) ──
  @override
  Future<FinanceOrderV2SummaryDto> fetchSummary({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    String fallbackCurrencyCode = 'CNY',
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, '账本 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '$_baseV2Path/$bookId/summary',
    );
    _ensureOk(resp, '查询单据看板汇总失败');
    final Map<String, Object?>? map = _asSvcMap(resp.data);
    if (map == null) {
      return FinanceOrderV2SummaryDto(currencyCode: fallbackCurrencyCode);
    }
    return FinanceOrderV2SummaryDto.fromJson(
      map,
      fallbackCurrencyCode: fallbackCurrencyCode,
    );
  }

  // ── [3/15] GET /fortune/finance/order/v2/{bookId}/reconciliation (bookVisitorPermission) ──
  Future<FinanceOrderPageDto<FinanceOrderReconciliationItemDto>>
      fetchReconciliationPage({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    int pageNum = 1,
    int pageSize = 50,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, '账本 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '$_baseV2Path/$bookId/reconciliation',
      queryParameters: <String, Object?>{
        'pageNum': pageNum < 1 ? 1 : pageNum,
        'pageSize': clampFinanceOrderV2PageSize(pageSize),
      },
    );
    _ensureOk(resp, '查询单据历史核对报告失败');
    return FinanceOrderPageDto<FinanceOrderReconciliationItemDto>.fromJson(
      resp.data,
      FinanceOrderReconciliationItemDto.fromJson,
    );
  }

  // ── [4/15] GET /fortune/finance/order/v2/{bookId}/reconciliation/export (三角色全开放 bookVisitorPermission!) ──
  Future<Uint8List> exportReconciliationCsvBytes({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, '账本 ID');
    final FortuneRawBytesResponse raw = await _requireClient().getBytes(
      '$_baseV2Path/$bookId/reconciliation/export',
    );
    if (raw.httpStatus < 200 || raw.httpStatus >= 300) {
      throw FortuneBusinessException(
        bizCode: raw.httpStatus,
        message: '导出单据核对 CSV 失败（HTTP ${raw.httpStatus}）',
      );
    }
    return _ensureUtf8BomPrefixed(raw.bytes);
  }

  // ── [5/15] POST /fortune/finance/order/v2/{bookId}/{orderId}/reconciliation/confirm (bookActorPermission) ──
  Future<FinanceOrderMutationDto> confirmReconciliation({
    required int bookId,
    required int orderId,
    required int expectedVersion,
    required OrthogonalRbacAuthorizer authorizer,
    String? requestId,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, '账本 ID');
    _requirePositiveId(orderId, '单据 ID');
    _requireNonNegativeVersion(expectedVersion);
    final String cleanReqId = _resolveRequestId(requestId);
    final FortuneApiResponse<Object?> resp = await _requireClient().postJson(
      '$_baseV2Path/$bookId/$orderId/reconciliation/confirm',
      body: <String, Object?>{
        'requestId': cleanReqId,
        'expectedVersion': expectedVersion,
        'bookId': bookId,
        'orderId': orderId,
      },
      clientRequestId: cleanReqId,
    );
    _ensureOk(resp, '人工确认历史核对单据失败');
    return _decodeMutationVo(
      resp,
      fallbackOrderId: orderId,
      fallbackNextVersion: expectedVersion + 1,
    );
  }

  // ── [6/15] GET /fortune/finance/order/v2/{bookId}/options (@Max(100), bookVisitorPermission) ──
  Future<FinanceOrderPageDto<FinanceOrderDetailDto>> fetchOrderOptionsPage({
    required int bookId,
    required int billType,
    required OrthogonalRbacAuthorizer authorizer,
    String keyword = '',
    int pageNum = 1,
    int pageSize = 50,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, '账本 ID');
    final Map<String, Object?> params = <String, Object?>{
      'billType': billType,
      'pageNum': pageNum < 1 ? 1 : pageNum,
      'pageSize': clampFinanceOrderV2PageSize(pageSize),
    };
    if (keyword.trim().isNotEmpty) {
      params['keyword'] = keyword.trim();
    }
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '$_baseV2Path/$bookId/options',
      queryParameters: params,
    );
    _ensureOk(resp, '查询单据选择器失败');
    return FinanceOrderPageDto<FinanceOrderDetailDto>.fromJson(
      resp.data,
      FinanceOrderDetailDto.fromJson,
    );
  }

  // ── [7/15] GET /fortune/finance/order/v2/{bookId}/{orderId} (bookVisitorPermission) ──
  Future<FinanceOrderDetailDto> fetchDetail({
    required int bookId,
    required int orderId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, '账本 ID');
    _requirePositiveId(orderId, '单据 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '$_baseV2Path/$bookId/$orderId',
    );
    _ensureOk(resp, '查询单据详情失败');
    final Map<String, Object?>? map = _asSvcMap(resp.data);
    if (map == null) {
      throw const FortuneBusinessException(
        bizCode: FortuneBizCodes.notFound,
        message: '单据详情响应为空',
      );
    }
    return FinanceOrderDetailDto.fromJson(map);
  }

  // ── [8/15] GET /fortune/finance/order/v2/{bookId}/{orderId}/entries (@Max(100), bookVisitorPermission) ──
  Future<FinanceOrderPageDto<FinanceOrderEntryDto>> fetchEntriesPage({
    required int bookId,
    required int orderId,
    required OrthogonalRbacAuthorizer authorizer,
    FinanceOrderEntryStatusFilter entryStatus =
        FinanceOrderEntryStatusFilter.active,
    int? billId,
    int pageNum = 1,
    int pageSize = 50,
    GroupRole? targetGroupRole,
    String fallbackCurrencyCode = 'CNY',
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, '账本 ID');
    _requirePositiveId(orderId, '单据 ID');
    final Map<String, Object?> params = <String, Object?>{
      'pageNum': pageNum < 1 ? 1 : pageNum,
      'pageSize': clampFinanceOrderV2PageSize(pageSize),
      'entryStatus': entryStatus.wireCode,
    };
    if (billId != null && billId > 0) {
      params['billId'] = billId;
    }
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '$_baseV2Path/$bookId/$orderId/entries',
      queryParameters: params,
    );
    _ensureOk(resp, '查询单据关联分录失败');
    return FinanceOrderPageDto<FinanceOrderEntryDto>.fromJson(
      resp.data,
      (Map<String, Object?> item) => FinanceOrderEntryDto.fromJson(
        item,
        fallbackCurrencyCode: fallbackCurrencyCode,
      ),
    );
  }

  // ── [9/15] GET /fortune/finance/order/v2/{bookId}/{orderId}/audit (@Max(100), bookVisitorPermission) ──
  Future<FinanceOrderPageDto<FinanceOrderAuditItemDto>> fetchAuditPage({
    required int bookId,
    required int orderId,
    required OrthogonalRbacAuthorizer authorizer,
    int pageNum = 1,
    int pageSize = 50,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, '账本 ID');
    _requirePositiveId(orderId, '单据 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '$_baseV2Path/$bookId/$orderId/audit',
      queryParameters: <String, Object?>{
        'pageNum': pageNum < 1 ? 1 : pageNum,
        'pageSize': clampFinanceOrderV2PageSize(pageSize),
      },
    );
    _ensureOk(resp, '查询单据操作审计记录失败');
    return FinanceOrderPageDto<FinanceOrderAuditItemDto>.fromJson(
      resp.data,
      FinanceOrderAuditItemDto.fromJson,
    );
  }

  // ── [10/15] POST /fortune/finance/order/v2/create (零 expectedVersion 铁律! bookActorPermission) ──
  Future<FinanceOrderMutationDto> createOrder({
    required FinanceOrderCreateCommandDto command,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    Set<int>? validEnabledPayeeIds,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> wirePayload = command.toWireJson(
      validEnabledPayeeIds: validEnabledPayeeIds,
    );
    assert(!wirePayload.containsKey('expectedVersion'));
    final FortuneApiResponse<Object?> resp = await _requireClient().postJson(
      '$_baseV2Path/create',
      body: wirePayload,
      clientRequestId: command.requestId.trim(),
    );
    _ensureOk(resp, '新建单据失败');
    return _decodeMutationVo(
      resp,
      fallbackOrderId: 0,
      fallbackNextVersion: 0,
    );
  }

  // ── [11/15] PUT /fortune/finance/order/v2/modify (锁 type + 有流水历史锁往来方! bookActorPermission) ──
  Future<FinanceOrderMutationDto> modifyOrderMetadata({
    required FinanceOrderMetadataModifyCommandDto command,
    required FinanceOrderDetailDto originalOrder,
    required bool hasEntryHistory,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    Set<int>? validEnabledPayeeIds,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> wirePayload = command.toWireJson(
      originalOrder: originalOrder,
      hasEntryHistory: hasEntryHistory,
      validEnabledPayeeIds: validEnabledPayeeIds,
    );
    final FortuneApiResponse<Object?> resp = await _requireClient().putJson(
      '$_baseV2Path/modify',
      body: wirePayload,
      clientRequestId: command.requestId.trim(),
    );
    _ensureOk(resp, '修改单据元数据失败');
    return _decodeMutationVo(
      resp,
      fallbackOrderId: command.orderId,
      fallbackNextVersion: command.expectedVersion + 1,
    );
  }

  // ── [12/15] POST /fortune/finance/order/v2/{bookId}/{orderId}/{close|reopen|remove} (bookActorPermission) ──
  Future<FinanceOrderMutationDto> transitionOrder({
    required int bookId,
    required int orderId,
    required int expectedVersion,
    required FinanceOrderTransitionAction action,
    required OrthogonalRbacAuthorizer authorizer,
    bool? currentCanDeleteFlag,
    String? requestId,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, '账本 ID');
    _requirePositiveId(orderId, '单据 ID');
    _requireNonNegativeVersion(expectedVersion);
    if (action == FinanceOrderTransitionAction.remove &&
        currentCanDeleteFlag == false) {
      throw const ValidationFailure(
        '该单据已存在关联流水记录（canDelete == false），仅允许关闭归档，严禁删除',
      );
    }
    final String cleanReqId = _resolveRequestId(requestId);
    final FortuneApiResponse<Object?> resp = await _requireClient().postJson(
      '$_baseV2Path/$bookId/$orderId/${action.wirePathSegment}',
      body: <String, Object?>{
        'requestId': cleanReqId,
        'expectedVersion': expectedVersion,
        'bookId': bookId,
        'orderId': orderId,
      },
      clientRequestId: cleanReqId,
    );
    _ensureOk(resp, '${action.labelZh}失败');
    return _decodeMutationVo(
      resp,
      fallbackOrderId: orderId,
      fallbackNextVersion: expectedVersion + 1,
    );
  }

  // ── [13/15] POST /fortune/finance/order/v2/{bookId}/{orderId}/entries (Multipart data + files, bookActorPermission) ──
  Future<FinanceOrderMutationDto> addEntryMultipart({
    required int bookId,
    required int orderId,
    required Map<String, Object?> dataJson,
    required List<MultipartAttachmentPart> files,
    required String requestId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, '账本 ID');
    _requirePositiveId(orderId, '单据 ID');
    final String cleanReqId = _resolveRequestId(requestId);
    final Map<String, Object?> alignedPayload = <String, Object?>{
      ...dataJson,
      'bookId': bookId,
      'orderId': orderId,
      'requestId': cleanReqId,
    };
    final int? expVer = _parseSvcInt(alignedPayload['expectedVersion']);
    if (expVer == null || expVer < 0) {
      throw const ValidationFailure('新增单据分录必须携带合法 expectedVersion');
    }
    final FortuneApiResponse<Object?> resp =
        await _requireClient().postMultipartDataAndFiles(
      '$_baseV2Path/$bookId/$orderId/entries',
      dataJson: alignedPayload,
      files: files,
      clientRequestId: cleanReqId,
    );
    _ensureOk(resp, '新增单据关联分录失败');
    return _decodeMutationVo(
      resp,
      fallbackOrderId: orderId,
      fallbackNextVersion: expVer + 1,
    );
  }

  // ── [14/15] PUT /fortune/finance/order/v2/{bookId}/{orderId}/entries/{billId} (Multipart data + files, bookActorPermission) ──
  Future<FinanceOrderMutationDto> modifyEntryMultipart({
    required int bookId,
    required int orderId,
    required int billId,
    required Map<String, Object?> dataJson,
    required List<MultipartAttachmentPart> files,
    required String requestId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, '账本 ID');
    _requirePositiveId(orderId, '单据 ID');
    _requirePositiveId(billId, '分录流水 ID');
    final String cleanReqId = _resolveRequestId(requestId);
    final Map<String, Object?> alignedPayload = <String, Object?>{
      ...dataJson,
      'billId': billId,
      'bookId': bookId,
      'orderId': orderId,
      'requestId': cleanReqId,
    };
    final int? expVer = _parseSvcInt(alignedPayload['expectedVersion']);
    if (expVer == null || expVer < 0) {
      throw const ValidationFailure('修改单据分录必须携带合法 expectedVersion');
    }
    final FortuneApiResponse<Object?> resp =
        await _requireClient().putMultipartDataAndFiles(
      '$_baseV2Path/$bookId/$orderId/entries/$billId',
      dataJson: alignedPayload,
      files: files,
      clientRequestId: cleanReqId,
    );
    _ensureOk(resp, '修改单据关联分录失败');
    return _decodeMutationVo(
      resp,
      fallbackOrderId: orderId,
      fallbackBillId: billId,
      fallbackNextVersion: expVer + 1,
    );
  }

  // ── [15/15] POST /fortune/finance/order/v2/{bookId}/{orderId}/entries/{billId}/{confirm|unconfirm|void|restore} ──
  Future<FinanceOrderMutationDto> mutateEntryStatus({
    required int bookId,
    required int orderId,
    required int billId,
    required int expectedVersion,
    required FinanceOrderEntryLifecycleAction action,
    required OrthogonalRbacAuthorizer authorizer,
    String? requestId,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, '账本 ID');
    _requirePositiveId(orderId, '单据 ID');
    _requirePositiveId(billId, '分录流水 ID');
    _requireNonNegativeVersion(expectedVersion);
    final String cleanReqId = _resolveRequestId(requestId);
    final FortuneApiResponse<Object?> resp = await _requireClient().postJson(
      '$_baseV2Path/$bookId/$orderId/entries/$billId/${action.wirePathSegment}',
      body: <String, Object?>{
        'requestId': cleanReqId,
        'expectedVersion': expectedVersion,
        'bookId': bookId,
        'orderId': orderId,
        'billId': billId,
      },
      clientRequestId: cleanReqId,
    );
    _ensureOk(resp, '${action.labelZh}失败');
    return _decodeMutationVo(
      resp,
      fallbackOrderId: orderId,
      fallbackBillId: billId,
      fallbackNextVersion: expectedVersion + 1,
    );
  }

  // ── 辅助契约 1：单内分录切换计入统计 PATCH /fortune/bill/{bookId}/{billId}/include|exclude + 强制重拉单据详情刷新 version ──
  Future<FinanceOrderDetailDto> toggleEntryIncludeAndRefreshDetail({
    required int bookId,
    required int orderId,
    required int billId,
    required bool targetInclude,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, '账本 ID');
    _requirePositiveId(orderId, '单据 ID');
    _requirePositiveId(billId, '分录流水 ID');
    final String actionSegment = targetInclude ? 'include' : 'exclude';
    final FortuneApiResponse<Object?> patchResp =
        await _requireClient().patchJson(
      '/fortune/bill/$bookId/$billId/$actionSegment',
    );
    _ensureOk(patchResp, '切换分录计入统计状态失败');
    // 服务端 FinanceOrderEntryMutator 在 include/exclude 时已执行 compareAndIncrementVersion，必须立即重拉单据详情刷新 version！
    return await fetchDetail(
      bookId: bookId,
      orderId: orderId,
      authorizer: authorizer,
      targetGroupRole: targetGroupRole,
    );
  }

  // ── 辅助契约 2：拉取当前账本启用的往来商户列表 GET /fortune/payee/{bookId}/getEnableList（绝不请求 /fortune/member!） ──
  Future<List<FinanceOrderCounterpartyPayeeOptionDto>>
      fetchEnabledCounterpartyPayees({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, '账本 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/payee/$bookId/getEnableList',
    );
    _ensureOk(resp, '读取账本启用往来商户失败');
    final Object? raw = resp.data;
    if (raw is! Iterable) {
      return const <FinanceOrderCounterpartyPayeeOptionDto>[];
    }
    final List<FinanceOrderCounterpartyPayeeOptionDto> payees =
        <FinanceOrderCounterpartyPayeeOptionDto>[];
    for (final Object? item in raw) {
      final Map<String, Object?>? map = _asSvcMap(item);
      if (map == null) {
        continue;
      }
      if (_parseSvcBool(map['enable'], fallback: true)) {
        final FinanceOrderCounterpartyPayeeOptionDto dto =
            FinanceOrderCounterpartyPayeeOptionDto.fromPayeeJson(map);
        if (dto.payeeId > 0 && dto.payeeName.isNotEmpty) {
          payees.add(dto);
        }
      }
    }
    return List<FinanceOrderCounterpartyPayeeOptionDto>.unmodifiable(payees);
  }

  // ── 辅助契约 3：拉取分录票据附件 GET /fortune/bill/file/{billId}/getByBillId（供 #12 goods_lightbox 使用） ──
  Future<List<FortuneFileVo>> fetchEntryAttachmentFiles({
    required int billId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(billId, '分录流水 ID');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/bill/file/$billId/getByBillId',
    );
    _ensureOk(resp, '读取单据分录票据附件失败');
    final Object? raw = resp.data;
    if (raw is! Iterable) {
      return const <FortuneFileVo>[];
    }
    final List<FortuneFileVo> files = <FortuneFileVo>[];
    for (final Object? item in raw) {
      final Map<String, Object?>? map = _asSvcMap(item);
      if (map != null) {
        files.add(FortuneFileVo.fromJson(map));
      }
    }
    return files;
  }

  // ──────────────────────────────────────────────────────────────
  // 实现 L3 OrderV2QuickAddPort 接口（供 L1 AppBootstrapCoordinator 直接注入 QuickAddApiService）
  // ──────────────────────────────────────────────────────────────

  @override
  Future<FinanceOrderQuickAddContextDto> fetchOrderDetail({
    required int bookId,
    required int orderId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    final FinanceOrderDetailDto detail = await fetchDetail(
      bookId: bookId,
      orderId: orderId,
      authorizer: authorizer,
      targetGroupRole: targetGroupRole,
    );
    return detail.toQuickAddContext();
  }

  @override
  Future<List<FinanceOrderQuickAddContextDto>> fetchOrderOptions({
    required int bookId,
    required int billType,
    required OrthogonalRbacAuthorizer authorizer,
    String keyword = '',
    int pageNum = 1,
    int pageSize = 50,
    GroupRole? targetGroupRole,
  }) async {
    final FinanceOrderPageDto<FinanceOrderDetailDto> page =
        await fetchOrderOptionsPage(
      bookId: bookId,
      billType: billType,
      keyword: keyword,
      pageNum: pageNum,
      pageSize: pageSize,
      authorizer: authorizer,
      targetGroupRole: targetGroupRole,
    );
    return page.rows
        .map((FinanceOrderDetailDto d) => d.toQuickAddContext())
        .toList(growable: false);
  }

  @override
  Future<FinanceOrderQuickAddContextDto> quickCreateOrder({
    required FinanceOrderCreateCommandDto command,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    Set<int>? validEnabledPayeeIds,
  }) async {
    final FinanceOrderMutationDto mutation = await createOrder(
      command: command,
      authorizer: authorizer,
      targetGroupRole: targetGroupRole,
      validEnabledPayeeIds: validEnabledPayeeIds,
    );
    if (mutation.orderId > 0) {
      try {
        final FinanceOrderDetailDto detail = await fetchDetail(
          bookId: command.bookId,
          orderId: mutation.orderId,
          authorizer: authorizer,
          targetGroupRole: targetGroupRole,
        );
        return detail.toQuickAddContext();
      } on Object {
        // 离线桩仅模拟 /create 时回退为标准 INIT(100) 草稿快照
      }
    }
    final List<String> initActions = switch (command.type) {
      1 => const <String>['ADVANCE'],
      2 => const <String>['LOAN_OUT'],
      3 => const <String>['LOAN_IN'],
      _ => const <String>[],
    };
    return FinanceOrderQuickAddContextDto(
      orderId: mutation.orderId,
      bookId: command.bookId,
      orderType: command.type,
      status: 100,
      reconciliationStatus: 'READY',
      currencyCode: 'CNY',
      version: mutation.version,
      title: command.title.trim(),
      pendingAmount: DecimalMoney.zero,
      allowedEntryActions: initActions,
    );
  }

  @override
  Future<FinanceOrderMutationResultDto> createOrderEntry({
    required int bookId,
    required int orderId,
    required Map<String, Object?> dataJson,
    required List<MultipartAttachmentPart> files,
    required String requestId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    final FinanceOrderMutationDto mutation = await addEntryMultipart(
      bookId: bookId,
      orderId: orderId,
      dataJson: dataJson,
      files: files,
      requestId: requestId,
      authorizer: authorizer,
      targetGroupRole: targetGroupRole,
    );
    return mutation.toQuickAddMutationResult();
  }

  @override
  Future<FinanceOrderMutationResultDto> modifyOrderEntry({
    required int bookId,
    required int orderId,
    required int billId,
    required Map<String, Object?> dataJson,
    required List<MultipartAttachmentPart> files,
    required String requestId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    final FinanceOrderMutationDto mutation = await modifyEntryMultipart(
      bookId: bookId,
      orderId: orderId,
      billId: billId,
      dataJson: dataJson,
      files: files,
      requestId: requestId,
      authorizer: authorizer,
      targetGroupRole: targetGroupRole,
    );
    return mutation.toQuickAddMutationResult();
  }

  @override
  Future<FinanceOrderMutationResultDto> confirmOrderEntry({
    required int bookId,
    required int orderId,
    required int billId,
    required int expectedVersion,
    required String requestId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    final FinanceOrderMutationDto mutation = await mutateEntryStatus(
      bookId: bookId,
      orderId: orderId,
      billId: billId,
      expectedVersion: expectedVersion,
      action: FinanceOrderEntryLifecycleAction.confirm,
      requestId: requestId,
      authorizer: authorizer,
      targetGroupRole: targetGroupRole,
    );
    return mutation.toQuickAddMutationResult();
  }

  @override
  Future<FortuneBillDto?> findOrderEntryByBillId({
    required int bookId,
    required int orderId,
    required int billId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    String fallbackCurrencyCode = 'CNY',
  }) async {
    final FinanceOrderPageDto<FinanceOrderEntryDto> page =
        await fetchEntriesPage(
      bookId: bookId,
      orderId: orderId,
      billId: billId,
      entryStatus: FinanceOrderEntryStatusFilter.all,
      pageSize: kFinanceOrderV2MaxPageSize,
      authorizer: authorizer,
      targetGroupRole: targetGroupRole,
      fallbackCurrencyCode: fallbackCurrencyCode,
    );
    for (final FinanceOrderEntryDto entry in page.rows) {
      if (entry.billId == billId) {
        return entry.toFortuneBillDto();
      }
    }
    return null;
  }

  // ── 内部工具方法 ──

  String _resolveRequestId(String? candidate) {
    if (candidate != null && candidate.trim().isNotEmpty) {
      final String trimmed = candidate.trim();
      if (trimmed.length > 64) {
        throw const ValidationFailure('请求幂等 ID 长度不能超过 64 个字符');
      }
      return trimmed;
    }
    return _uuidGenerator.nextUuid();
  }

  static void _requirePositiveId(int value, String label) {
    if (value <= 0) {
      throw ValidationFailure('$label 必须为正整数（当前: $value）');
    }
  }

  static void _requireNonNegativeVersion(int version) {
    if (version < 0) {
      throw ValidationFailure('期望版本号 expectedVersion 不能小于 0（当前: $version）');
    }
  }

  static void _ensureOk(FortuneApiResponse<Object?> resp, String fallbackMsg) {
    if (resp.httpStatus != 200 || !resp.isValidJsonEnvelope) {
      throw FortuneBusinessException(
        bizCode: resp.httpStatus != 200 ? -resp.httpStatus : 500,
        message: resp.httpStatus != 200
            ? '单据服务网关或鉴权代理异常 (HTTP ${resp.httpStatus})'
            : '单据服务响应 JSON 信封损坏或被截断',
      );
    }
    if (resp.code != FortuneBizCodes.success) {
      throw FortuneBusinessException(
        bizCode: resp.code,
        message: resp.message.trim().isNotEmpty
            ? resp.message.trim()
            : fallbackMsg,
      );
    }
  }

  static FinanceOrderMutationDto _decodeMutationVo(
    FortuneApiResponse<Object?> resp, {
    required int fallbackOrderId,
    required int fallbackNextVersion,
    int? fallbackBillId,
  }) {
    final Map<String, Object?>? map = _asSvcMap(resp.data);
    if (map != null) {
      return FinanceOrderMutationDto.fromJson(map);
    }
    return FinanceOrderMutationDto(
      orderId: _parseSvcInt(resp.data) ?? fallbackOrderId,
      billId: fallbackBillId,
      version: fallbackNextVersion,
      replayed: resp.idempotentReplayed,
    );
  }

  static Uint8List _ensureUtf8BomPrefixed(Uint8List rawBytes) {
    if (rawBytes.length >= 3 &&
        rawBytes[0] == 0xEF &&
        rawBytes[1] == 0xBB &&
        rawBytes[2] == 0xBF) {
      return rawBytes;
    }
    final Uint8List out = Uint8List(rawBytes.length + 3);
    out[0] = 0xEF;
    out[1] = 0xBB;
    out[2] = 0xBF;
    out.setRange(3, out.length, rawBytes);
    return out;
  }
}

Map<String, Object?>? _asSvcMap(Object? raw) {
  if (raw is Map<String, Object?>) {
    return raw;
  }
  if (raw is Map) {
    return raw.map(
      (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
    );
  }
  return null;
}

int? _parseSvcInt(Object? raw) {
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

bool _parseSvcBool(Object? raw, {required bool fallback}) {
  if (raw == null) {
    return fallback;
  }
  if (raw is bool) {
    return raw;
  }
  if (raw is num) {
    return raw != 0;
  }
  final String text = raw.toString().trim().toLowerCase();
  if (text == 'true' || text == '1') {
    return true;
  }
  if (text == 'false' || text == '0') {
    return false;
  }
  return fallback;
}

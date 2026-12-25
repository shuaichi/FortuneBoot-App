import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/errors/fortune_failure.dart';
import 'package:fortuneboot/core/network/fortune_api_client.dart';
import 'package:fortuneboot/domain_shared/bills/bill_stream_contracts.dart';
import 'package:fortuneboot/domain_shared/rbac/orthogonal_rbac_authorizer.dart';
import 'package:fortuneboot/domain_shared/rbac/rbac_capabilities.dart';
import 'package:meta/meta.dart';

/// 极速记账台四态会话模式（严格对齐《卷 C-01 §8.1 UML 图 8A》）。
enum QuickAddSessionMode {
  /// 纯净新建态（读取最近成功分类/账户粘性记忆，默认 `confirm = true, include = true`）。
  cleanCreate,

  /// 编辑存量流水态（锁定 `billType` 与单据组件，未触碰金额槽位无损保留历史 4 位小数与原 `tradeTime`，支持旧 Base64 附件合并重装）。
  editExisting,

  /// 复制同款预填未改动态（完整拍存 `preCopyBuffer`，清空旧附件，收起抽屉或点击「放弃复制并新建」时原子恢复 `preCopyBuffer` 零草稿污染）。
  copyPrefilledClean,

  /// 复制同款已编辑态（已产生用户主动改动；顶栏与横幅常驻 `>= 44x44pt`「放弃复制并新建」出口，点击放弃仍原子恢复 `preCopyBuffer`）。
  copyPrefilledDirty,
}

/// 单据 V2 写操作返回快照（1:1 对齐服务端 `FinanceOrderMutationVo.java`）。
@immutable
class FinanceOrderMutationResultDto extends Equatable {
  const FinanceOrderMutationResultDto({
    required this.orderId,
    required this.version,
    this.billId,
    this.replayed = false,
  });

  factory FinanceOrderMutationResultDto.fromJson(Map<String, Object?> json) {
    return FinanceOrderMutationResultDto(
      orderId: _parseQuickInt(json['orderId']) ?? 0,
      billId: _parseQuickInt(json['billId']),
      version: _parseQuickInt(json['version']) ?? 0,
      replayed: _parseQuickBool(json['replayed'], fallback: false),
    );
  }

  final int orderId;
  final int? billId;
  final int version;
  final bool replayed;

  @override
  List<Object?> get props => <Object?>[orderId, billId, version, replayed];
}

/// `L3` 报销与借贷单据 V2 极速记账分录读写端口（解耦 `L2 quick_add` 与 `L2 finance_orders`，严守 `L2` 零横向导入）。
abstract interface class OrderV2QuickAddPort {
  /// 读取单据最新详情快照（`GET /fortune/finance/order/v2/{bookId}/{orderId}`），获取最新 `version`、`reconciliationStatus`、`pendingAmount` 与 `allowedEntryActions`。
  Future<FinanceOrderQuickAddContextDto> fetchOrderDetail({
    required int bookId,
    required int orderId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  });

  /// 新建或复制单据分录（`POST /fortune/finance/order/v2/{bookId}/{orderId}/entries`）。
  Future<FinanceOrderMutationResultDto> createOrderEntry({
    required int bookId,
    required int orderId,
    required Map<String, Object?> dataJson,
    required List<MultipartAttachmentPart> files,
    required String requestId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  });

  /// 编辑存量单据分录（`PUT /fortune/finance/order/v2/{bookId}/{orderId}/entries/{billId}`）。
  Future<FinanceOrderMutationResultDto> modifyOrderEntry({
    required int bookId,
    required int orderId,
    required int billId,
    required Map<String, Object?> dataJson,
    required List<MultipartAttachmentPart> files,
    required String requestId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  });

  /// 按精确 `#billId` 查询单据分录详情（`GET /fortune/finance/order/v2/{bookId}/{orderId}/entries?billId={billId}&entryStatus=ALL&pageNum=1&pageSize=100`），
  /// 专门覆盖 `confirm == false` 待确认单据分录在主流水 `order_ledger_version=1` 隔离下点击入账回执卡「查看此笔流水」的精确直达闭环。
  Future<FortuneBillDto?> findOrderEntryByBillId({
    required int bookId,
    required int orderId,
    required int billId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    String fallbackCurrencyCode = 'CNY',
  });
}

/// 基于 `FortuneApiClient` 的标准 HTTP 单据 V2 分录读写适配器（供 `M3-P2` 极速记账台与后续 `M4 finance_orders` 统一复用）。
class DefaultHttpOrderV2QuickAddAdapter implements OrderV2QuickAddPort {
  const DefaultHttpOrderV2QuickAddAdapter({
    required FortuneApiClient? Function() apiClientProvider,
  }) : _apiClientProvider = apiClientProvider;

  final FortuneApiClient? Function() _apiClientProvider;

  FortuneApiClient _requireClient() {
    final FortuneApiClient? client = _apiClientProvider();
    if (client == null) {
      throw const UnauthenticatedSessionException('尚未建立受认证 HTTPS 节点会话');
    }
    return client;
  }

  @override
  Future<FinanceOrderQuickAddContextDto> fetchOrderDetail({
    required int bookId,
    required int orderId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/finance/order/v2/$bookId/$orderId',
    );
    _ensureSuccess(resp, '读取单据详情失败');
    final Map<String, Object?>? map = _asQuickMap(resp.data);
    if (map == null) {
      throw const FortuneBusinessException(
        bizCode: -1,
        message: '单据详情响应为空',
      );
    }
    return FinanceOrderQuickAddContextDto.fromJson(map);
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
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp =
        await _requireClient().postMultipartDataAndFiles(
      '/fortune/finance/order/v2/$bookId/$orderId/entries',
      dataJson: dataJson,
      files: files,
      clientRequestId: requestId,
    );
    _ensureSuccess(resp, '新增单据分录失败');
    final Map<String, Object?>? map = _asQuickMap(resp.data);
    if (map != null) {
      return FinanceOrderMutationResultDto.fromJson(map);
    }
    return FinanceOrderMutationResultDto(
      orderId: orderId,
      billId: _parseQuickInt(resp.data),
      version: (_parseQuickInt(dataJson['expectedVersion']) ?? 0) + 1,
      replayed: resp.idempotentReplayed,
    );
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
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp =
        await _requireClient().putMultipartDataAndFiles(
      '/fortune/finance/order/v2/$bookId/$orderId/entries/$billId',
      dataJson: dataJson,
      files: files,
      clientRequestId: requestId,
    );
    _ensureSuccess(resp, '修改单据分录失败');
    final Map<String, Object?>? map = _asQuickMap(resp.data);
    if (map != null) {
      return FinanceOrderMutationResultDto.fromJson(map);
    }
    return FinanceOrderMutationResultDto(
      orderId: orderId,
      billId: billId,
      version: (_parseQuickInt(dataJson['expectedVersion']) ?? 0) + 1,
      replayed: resp.idempotentReplayed,
    );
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
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/finance/order/v2/$bookId/$orderId/entries',
      queryParameters: <String, Object?>{
        'billId': billId,
        'entryStatus': 'ALL',
        'pageNum': 1,
        'pageSize': 100,
      },
    );
    _ensureSuccess(resp, '查询单据分录详情失败');
    final Object? raw = resp.data;
    final Iterable<Object?> rows = switch (raw) {
      final Map<Object?, Object?> m when m['rows'] is Iterable<Object?> =>
        m['rows']! as Iterable<Object?>,
      final Map<Object?, Object?> m when m['records'] is Iterable<Object?> =>
        m['records']! as Iterable<Object?>,
      final Iterable<Object?> list => list,
      _ => const <Object?>[],
    };
    for (final Object? item in rows) {
      final Map<String, Object?>? rowMap = _asQuickMap(item);
      if (rowMap == null) {
        continue;
      }
      final FortuneBillDto dto = FortuneBillDto.fromJson(
        rowMap,
        fallbackCurrencyCode: fallbackCurrencyCode,
      );
      if (dto.billId == billId) {
        return dto;
      }
    }
    return null;
  }

  static void _ensureSuccess(
    FortuneApiResponse<Object?> resp,
    String fallback,
  ) {
    if (resp.code != FortuneBizCodes.success) {
      throw FortuneBusinessException(
        bizCode: resp.code,
        message: resp.message.trim().isNotEmpty ? resp.message.trim() : fallback,
      );
    }
  }
}

Map<String, Object?>? _asQuickMap(Object? raw) {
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

int? _parseQuickInt(Object? raw) {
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

bool _parseQuickBool(Object? raw, {required bool fallback}) {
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

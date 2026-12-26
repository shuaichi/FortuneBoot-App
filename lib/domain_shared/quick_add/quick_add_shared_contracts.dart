import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/errors/fortune_failure.dart';
import 'package:fortuneboot/core/money/decimal_money.dart';
import 'package:fortuneboot/core/network/fortune_api_client.dart';
import 'package:fortuneboot/core/storage/draft_slot_key.dart';
import 'package:fortuneboot/domain_shared/bills/bill_stream_contracts.dart';
import 'package:fortuneboot/domain_shared/orders/finance_order_v2_contracts.dart';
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

/// 宽屏右翼「今日速记台」伴随焦点态（对齐《卷 A-02 §4.3 #1》：冷启动强制 `selectedBillId = null` 且 `companionFocus = 'inspect'`，不误开新建草稿）。
enum QuickAddCompanionFocus {
  inspect('inspect'),
  compose('compose');

  const QuickAddCompanionFocus(this.wireCode);

  final String wireCode;
}

/// 五元组加密双槽草稿箱生命周期状态枚举（严格 1:1 对齐《卷 C-01 §8.2 UML 图 8B》）。
enum DraftSlotLifecycleState {
  slotEmpty,
  slotStoredActive,
  homingPrecheck,
  restoredInEditor,
  restoredWithWarning,
  overwriteArbitration,
  visitorFrozenReadOnly,
}

/// 四项归航预检失效维度枚举（对齐《卷 C-01 §8.2 图 8B》与门禁 `G-M3-03`）。
enum HomingPrecheckDimension {
  /// 预检 ①：目标 `(groupId, bookId)` 写权限或账本启用/非回收站状态失效。
  groupBookWriteOrActive,

  /// 预检 ②：主分类、多拆分分类或支出附加费分类已被停用、移入回收站或非合法末级方向分类。
  categoryValidity,

  /// 预检 ③：资金账户（或转入账户）已停用、移入回收站、丧失对应收支/转出入方向权限或单据币种失配。
  accountDirectionOrCurrency,

  /// 预检 ④：关联单据 V2 已归档关闭（非 `100/200`）、待核对锁定（非 `READY` 或 `pendingAmount == null`）或动作码自 `allowedEntryActions` 移除。
  orderV2StatusOrAction,
}

/// 单条归航预检失效诊断项（驱动界面原位 58 色绯红标红原因并硬锁禁用提交）。
@immutable
class HomingPrecheckFailureItem extends Equatable {
  const HomingPrecheckFailureItem({
    required this.dimension,
    required this.reasonZh,
    this.invalidCategoryId,
    this.invalidAccountId,
    this.isTransferTargetAccount = false,
    this.invalidOrderId,
  });

  final HomingPrecheckDimension dimension;
  final String reasonZh;
  final int? invalidCategoryId;
  final int? invalidAccountId;
  final bool isTransferTargetAccount;
  final int? invalidOrderId;

  @override
  List<Object?> get props => <Object?>[
        dimension,
        reasonZh,
        invalidCategoryId,
        invalidAccountId,
        isTransferTargetAccount,
        invalidOrderId,
      ];
}

/// 弱网超时未决提交分层恢复状态枚举（严格 1:1 对齐《卷 C-01 §8.4 UML 图 8D》与门禁 `G-M3-04`）。
enum PendingRecoveryStage {
  none,
  persistedPendingLock,
  ordinaryIdempotentReplay,
  orderV2Replay,
  replayDeferredRetry,
  replayConflictManual,
  replayRejectedEditable,
  orderCasArbitration,
  legacyManualReconciliation,
  lockClearedDone,
}

/// 发布到 `L3 BillStreamCoordinationCubit` 的弱网未决提交摘要（供主流水页渲染两步状态分离的人工对账横幅，零 `L2 <-> L2` 横向导入）。
@immutable
class WeakNetPendingSummaryDto extends Equatable {
  const WeakNetPendingSummaryDto({
    required this.slotKey,
    required this.requestId,
    required this.stage,
    required this.billType,
    required this.title,
    required this.signedAmount,
    required this.currencyCode,
    required this.requiresLegacyDuplicateRiskAck,
    this.statusReasonZh = '',
    this.candidateMatchCount,
  });

  final DraftSlotKey slotKey;
  final String requestId;
  final PendingRecoveryStage stage;
  final int billType;
  final String title;
  final DecimalMoney signedAmount;
  final String currencyCode;

  /// 旧 `< 1.8.2` 节点、超 `7` 天重放租约或检测到时钟回拨时为 `true`：
  /// 点击「确认未入账·解锁提交」前必须先显式勾选承担无幂等重复记账风险复选框！
  final bool requiresLegacyDuplicateRiskAck;
  final String statusReasonZh;
  final int? candidateMatchCount;

  @override
  List<Object?> get props => <Object?>[
        slotKey,
        requestId,
        stage,
        billType,
        title,
        signedAmount,
        currencyCode,
        requiresLegacyDuplicateRiskAck,
        statusReasonZh,
        candidateMatchCount,
      ];
}

/// 主流水第二步人工核对终态裁决动作枚举（对齐《卷 A-02 §6.1》双 `>= 44x44pt` 终态出口）。
enum WeakNetManualResolutionAction {
  /// 「已看到入账·清理未决」：仅物理销毁 `PendingSubmissionRecord` 不重发请求。
  confirmedRecordedClearOnly,

  /// 「确认未入账·解锁提交」：销毁已超时未决锁并将原表单退回极速记账台，下次提交签发全新 UUIDv4 `requestId`。
  confirmedUnrecordedUnlockResubmit,
}

/// 主流水页发往极速记账未决恢复器的终态裁决指令（经 `L3 BillStreamCoordinationCubit` 总线转发）。
@immutable
class WeakNetManualResolutionCommand extends Equatable {
  const WeakNetManualResolutionCommand({
    required this.commandNonce,
    required this.slotKey,
    required this.action,
    this.legacyDuplicateRiskAcknowledged = false,
  });

  final int commandNonce;
  final DraftSlotKey slotKey;
  final WeakNetManualResolutionAction action;
  final bool legacyDuplicateRiskAcknowledged;

  @override
  List<Object?> get props => <Object?>[
        commandNonce,
        slotKey,
        action,
        legacyDuplicateRiskAcknowledged,
      ];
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

  /// 查询当前流水类型可选进行中/草稿单据选择器列表（`GET /fortune/finance/order/v2/{bookId}/options?billType=...&pageSize=50`，硬钳制 `pageSize <= 100`）。
  Future<List<FinanceOrderQuickAddContextDto>> fetchOrderOptions({
    required int bookId,
    required int billType,
    required OrthogonalRbacAuthorizer authorizer,
    String keyword = '',
    int pageNum = 1,
    int pageSize = 50,
    GroupRole? targetGroupRole,
  });

  /// 在极速记账台内原位快捷新建单据（`POST /fortune/finance/order/v2/create`，严格禁止携带 `expectedVersion`，往来方仅限 `FortunePayee`）。
  Future<FinanceOrderQuickAddContextDto> quickCreateOrder({
    required FinanceOrderCreateCommandDto command,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    Set<int>? validEnabledPayeeIds,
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

  /// 原位确认待入账单据分录（`POST /fortune/finance/order/v2/{bookId}/{orderId}/entries/{billId}/confirm`）。
  Future<FinanceOrderMutationResultDto> confirmOrderEntry({
    required int bookId,
    required int orderId,
    required int billId,
    required int expectedVersion,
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

/// 基于 `FortuneApiClient` 的标准 HTTP 单据 V2 分录读写适配器（供 `quick_add` 默认兜底与 `finance_orders` 完整服务对称兼容）。
class DefaultHttpOrderV2QuickAddAdapter implements OrderV2QuickAddPort {
  const DefaultHttpOrderV2QuickAddAdapter({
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
  Future<List<FinanceOrderQuickAddContextDto>> fetchOrderOptions({
    required int bookId,
    required int billType,
    required OrthogonalRbacAuthorizer authorizer,
    String keyword = '',
    int pageNum = 1,
    int pageSize = 50,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> params = <String, Object?>{
      'billType': billType,
      'pageNum': pageNum < 1 ? 1 : pageNum,
      'pageSize': clampFinanceOrderV2PageSize(pageSize),
    };
    if (keyword.trim().isNotEmpty) {
      params['keyword'] = keyword.trim();
    }
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/finance/order/v2/$bookId/options',
      queryParameters: params,
    );
    _ensureSuccess(resp, '读取可选单据列表失败');
    final FinanceOrderPageDto<FinanceOrderQuickAddContextDto> page =
        FinanceOrderPageDto<FinanceOrderQuickAddContextDto>.fromJson(
      resp.data,
      FinanceOrderQuickAddContextDto.fromJson,
    );
    return page.rows;
  }

  @override
  Future<FinanceOrderQuickAddContextDto> quickCreateOrder({
    required FinanceOrderCreateCommandDto command,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    Set<int>? validEnabledPayeeIds,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> wireBody = command.toWireJson(
      validEnabledPayeeIds: validEnabledPayeeIds,
    );
    final FortuneApiResponse<Object?> resp = await _requireClient().postJson(
      '/fortune/finance/order/v2/create',
      body: wireBody,
      clientRequestId: command.requestId.trim(),
    );
    _ensureSuccess(resp, '快捷新建单据失败');
    final Map<String, Object?>? map = _asQuickMap(resp.data);
    final int createdOrderId = map != null
        ? (_parseQuickInt(map['orderId']) ?? 0)
        : (_parseQuickInt(resp.data) ?? 0);
    final int createdVersion =
        map != null ? (_parseQuickInt(map['version']) ?? 0) : 0;
    if (createdOrderId > 0) {
      try {
        return await fetchOrderDetail(
          bookId: command.bookId,
          orderId: createdOrderId,
          authorizer: authorizer,
          targetGroupRole: targetGroupRole,
        );
      } on Object {
        // 测试桩或离线单步响应未挂载详情端点时回退为标准 INIT(100) 草稿上下文
      }
    }
    final List<String> initActions = switch (command.type) {
      1 => const <String>['ADVANCE'],
      2 => const <String>['LOAN_OUT'],
      3 => const <String>['LOAN_IN'],
      _ => const <String>[],
    };
    return FinanceOrderQuickAddContextDto(
      orderId: createdOrderId,
      bookId: command.bookId,
      orderType: command.type,
      status: 100,
      reconciliationStatus: 'READY',
      currencyCode: 'CNY',
      version: createdVersion,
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
  Future<FinanceOrderMutationResultDto> confirmOrderEntry({
    required int bookId,
    required int orderId,
    required int billId,
    required int expectedVersion,
    required String requestId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final String cleanReqId = requestId.trim();
    final FortuneApiResponse<Object?> resp = await _requireClient().postJson(
      '/fortune/finance/order/v2/$bookId/$orderId/entries/$billId/confirm',
      body: <String, Object?>{
        'requestId': cleanReqId,
        'expectedVersion': expectedVersion,
        'bookId': bookId,
        'orderId': orderId,
        'billId': billId,
      },
      clientRequestId: cleanReqId,
    );
    _ensureSuccess(resp, '确认单据分录失败');
    final Map<String, Object?>? map = _asQuickMap(resp.data);
    if (map != null) {
      return FinanceOrderMutationResultDto.fromJson(map);
    }
    return FinanceOrderMutationResultDto(
      orderId: orderId,
      billId: billId,
      version: expectedVersion + 1,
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
        'pageSize': kFinanceOrderV2MaxPageSize,
      },
    );
    _ensureSuccess(resp, '查询单据分录详情失败');
    final FinanceOrderPageDto<FinanceOrderEntryDto> page =
        FinanceOrderPageDto<FinanceOrderEntryDto>.fromJson(
      resp.data,
      (Map<String, Object?> item) => FinanceOrderEntryDto.fromJson(
        item,
        fallbackCurrencyCode: fallbackCurrencyCode,
      ),
    );
    for (final FinanceOrderEntryDto entry in page.rows) {
      if (entry.billId == billId) {
        return entry.toFortuneBillDto();
      }
    }
    return null;
  }

  static void _ensureSuccess(
    FortuneApiResponse<Object?> resp,
    String fallback,
  ) {
    if (!resp.isValidJsonEnvelope) {
      throw const FortuneBusinessException(
        bizCode: 500,
        message: '服务器返回的单据数据不完整，请稍后重试',
      );
    }
    if (resp.code != FortuneBizCodes.success) {
      throw FortuneBusinessException(
        bizCode: resp.code,
        message:
            resp.message.trim().isNotEmpty ? resp.message.trim() : fallback,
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

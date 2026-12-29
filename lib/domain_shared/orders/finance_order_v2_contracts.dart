import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/bills/bill_stream_contracts.dart';
import 'package:fortuneboot/domain_shared/capabilities/bill_type_capability.dart';
import 'package:fortuneboot/domain_shared/capabilities/order_action_capability.dart';
import 'package:fortuneboot/domain_shared/orders/finance_order_audit_and_reconciliation_contracts.dart';
import 'package:fortuneboot/domain_shared/quick_add/quick_add_shared_contracts.dart';
import 'package:fortuneboot/domain_shared/rbac/orthogonal_rbac_authorizer.dart';
import 'package:fortuneboot/domain_shared/rbac/rbac_capabilities.dart';
import 'package:meta/meta.dart';

/// 单据 V2 服务端分页 `@Max(100)` 硬上限（区别于普通流水的 `500`！）。
const int kFinanceOrderV2MaxPageSize = 100;
const int kFinanceOrderV2DefaultPageSize = 20;

/// 强制将所有单据 V2 分页 `pageSize` 钳制在 `1..100` 区间（防 `FinanceOrderPageQuery / EntryQuery / OptionQuery` `@Max(100)` 抛 `103`）。
int clampFinanceOrderV2PageSize(int requestedPageSize) {
  if (requestedPageSize < 1) {
    return 1;
  }
  if (requestedPageSize > kFinanceOrderV2MaxPageSize) {
    return kFinanceOrderV2MaxPageSize;
  }
  return requestedPageSize;
}

/// 单据 V2 生命周期整型状态枚举（严格对齐 `FinanceOrderStatusEnum.java`：`100 / 200 / 1000`）。
enum FinanceOrderLifecycleStatus {
  init(100, '草稿', 'Draft'),
  using(200, '进行中', 'In Progress'),
  closed(1000, '已归档', 'Archived');

  const FinanceOrderLifecycleStatus(this.wireCode, this.labelZh, this.labelEn);

  final int wireCode;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String languageCode) =>
      CompiledLocaleCatalog.t(languageCode, 'domain.order_status.$wireCode');

  bool get isEditable =>
      this == FinanceOrderLifecycleStatus.init ||
      this == FinanceOrderLifecycleStatus.using;

  static FinanceOrderLifecycleStatus fromWireCode(int code) {
    for (final FinanceOrderLifecycleStatus item in values) {
      if (item.wireCode == code) {
        return item;
      }
    }
    return FinanceOrderLifecycleStatus.init;
  }
}

/// 单据 V2 结算进度枚举（严格对齐 `FinanceOrderSettlementStateEnum.java`）。
enum FinanceOrderSettlementState {
  empty('EMPTY', '待添加明细', 'No Entries'),
  unsettled('UNSETTLED', '未结算', 'Unsettled'),
  partial('PARTIAL', '部分结算', 'Partially Settled'),
  settled('SETTLED', '已结清', 'Settled'),
  reviewRequired('REVIEW_REQUIRED', '待核对', 'Needs Review');

  const FinanceOrderSettlementState(this.wireCode, this.labelZh, this.labelEn);

  final String wireCode;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String languageCode) => CompiledLocaleCatalog.t(
        languageCode,
        'domain.order_settlement.$wireCode',
      );

  static String labelForWire(String? raw, {String languageCode = 'zh'}) {
    final String upper = raw?.trim().toUpperCase() ?? '';
    for (final FinanceOrderSettlementState item in values) {
      if (item.wireCode == upper) {
        return item.labelForLocale(languageCode);
      }
    }
    return upper.isEmpty
        ? CompiledLocaleCatalog.t(languageCode, 'domain.order_settlement.UNKNOWN')
        : upper;
  }
}

/// 单据内分录状态筛选枚举（严格对齐 `FinanceOrderEntryQuery.EntryStatus`）。
enum FinanceOrderEntryStatusFilter {
  active('ACTIVE', '有效分录', 'Active'),
  voided('VOIDED', '已作废', 'Voided'),
  all('ALL', '全部', 'All');

  const FinanceOrderEntryStatusFilter(this.wireCode, this.labelZh, this.labelEn);

  final String wireCode;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String languageCode) => CompiledLocaleCatalog.t(
        languageCode,
        'domain.order_entry_filter.$wireCode',
      );
}

/// 单据生命周期流转动作枚举（`POST /fortune/finance/order/v2/{bookId}/{orderId}/{action}`）。
enum FinanceOrderTransitionAction {
  close('close', '关闭归档', 'Archive Order'),
  reopen('reopen', '重新开启', 'Reopen Order'),
  remove('remove', '删除空单据', 'Delete Empty Order');

  const FinanceOrderTransitionAction(
    this.wirePathSegment,
    this.labelZh,
    this.labelEn,
  );

  final String wirePathSegment;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String languageCode) => CompiledLocaleCatalog.t(
        languageCode,
        'domain.order_transition.$wirePathSegment',
      );
}

/// 单据分录生命周期动作枚举（`POST /fortune/finance/order/v2/{bookId}/{orderId}/entries/{billId}/{action}`）。
enum FinanceOrderEntryLifecycleAction {
  confirm('confirm', '确认入账', 'Confirm Entry'),
  unconfirm('unconfirm', '撤销确认', 'Unconfirm'),
  voidEntry('void', '作废分录', 'Void Entry'),
  restore('restore', '恢复分录', 'Restore Entry');

  const FinanceOrderEntryLifecycleAction(
    this.wirePathSegment,
    this.labelZh,
    this.labelEn,
  );

  final String wirePathSegment;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String languageCode) => CompiledLocaleCatalog.t(
        languageCode,
        'domain.order_entry_action.$wirePathSegment',
      );
}

/// 单据 V2 通用分页响应信封（对齐服务端 `PageDTO<T>`）。
@immutable
class FinanceOrderPageDto<T> extends Equatable {
  FinanceOrderPageDto({
    required List<T> rows,
    required this.total,
  }) : rows = List<T>.unmodifiable(rows);

  factory FinanceOrderPageDto.fromJson(
    Object? rawData,
    T Function(Map<String, Object?> json) itemDecoder,
  ) {
    final List<T> decodedRows = <T>[];
    int parsedTotal = 0;

    if (rawData is Map) {
      final Map<String, Object?> map = _asOrderStringMap(rawData)!;
      final Object? rawList = map['rows'] ?? map['records'] ?? map['list'];
      if (rawList is Iterable) {
        for (final Object? item in rawList) {
          final Map<String, Object?>? itemMap = _asOrderStringMap(item);
          if (itemMap != null) {
            decodedRows.add(itemDecoder(itemMap));
          }
        }
      }
      parsedTotal =
          _parseOrderInt(map['total'] ?? map['count']) ?? decodedRows.length;
    } else if (rawData is Iterable) {
      for (final Object? item in rawData) {
        final Map<String, Object?>? itemMap = _asOrderStringMap(item);
        if (itemMap != null) {
          decodedRows.add(itemDecoder(itemMap));
        }
      }
      parsedTotal = decodedRows.length;
    }

    return FinanceOrderPageDto<T>(
      rows: decodedRows,
      total: parsedTotal,
    );
  }

  final List<T> rows;
  final int total;

  @override
  List<Object?> get props => <Object?>[rows, total];
}

/// 单据 V2 写操作返回快照（1:1 对齐服务端 `FinanceOrderMutationVo.java`）。
@immutable
class FinanceOrderMutationDto extends Equatable {
  const FinanceOrderMutationDto({
    required this.orderId,
    required this.version,
    this.billId,
    this.replayed = false,
  });

  factory FinanceOrderMutationDto.fromJson(Map<String, Object?> json) {
    return FinanceOrderMutationDto(
      orderId: _parseOrderInt(json['orderId']) ?? 0,
      billId: _parseOrderInt(json['billId']),
      version: _parseOrderInt(json['version']) ?? 0,
      replayed: _parseOrderBool(json['replayed'], fallback: false),
    );
  }

  final int orderId;
  final int? billId;
  final int version;
  final bool replayed;

  FinanceOrderMutationResultDto toQuickAddMutationResult() {
    return FinanceOrderMutationResultDto(
      orderId: orderId,
      billId: billId,
      version: version,
      replayed: replayed,
    );
  }

  @override
  List<Object?> get props => <Object?>[orderId, billId, version, replayed];
}

/// 单据 V2 详情完整无损值对象（严格 1:1 对齐服务端 `FinanceOrderDetailVo.java`，10 个十进制字符串金额零 `double` 解析！）。
@immutable
class FinanceOrderDetailDto extends Equatable {
  FinanceOrderDetailDto({
    required this.orderId,
    required this.bookId,
    required this.title,
    required this.type,
    required this.status,
    required this.counterpartyName,
    required this.currencyCode,
    required this.version,
    required this.reconciliationStatus,
    required this.settlementState,
    required this.pendingEntryCount,
    required this.overdue,
    required this.canEdit,
    required this.canDelete,
    required this.canClose,
    required this.canReopen,
    this.typeDesc,
    this.statusDesc,
    this.counterpartyId,
    this.dueDate,
    this.submitTime,
    this.closeTime,
    this.remark,
    this.reconciliationNote,
    this.readOnlyReason,
    this.outAmount,
    this.inAmount,
    this.issuedAmount,
    this.settledAmount,
    this.adjustedAmount,
    this.pendingAmount,
    this.interestIncome,
    this.interestExpense,
    this.feeAmount,
    this.netCostOrIncome,
    List<String> allowedEntryActions = const <String>[],
  }) : allowedEntryActions = List<String>.unmodifiable(allowedEntryActions);

  factory FinanceOrderDetailDto.fromJson(Map<String, Object?> json) {
    final Object? rawAllowed = json['allowedEntryActions'];
    final List<String> parsedAllowed = rawAllowed is Iterable
        ? rawAllowed
            .map((Object? e) => e?.toString().trim().toUpperCase() ?? '')
            .where((String s) => s.isNotEmpty)
            .toList(growable: false)
        : const <String>[];
    final String rawCurr =
        json['currencyCode']?.toString().trim().toUpperCase() ?? '';
    final String rawRecon =
        json['reconciliationStatus']?.toString().trim().toUpperCase() ?? '';
    final String rawSettle =
        json['settlementState']?.toString().trim().toUpperCase() ?? '';

    return FinanceOrderDetailDto(
      orderId: _parseOrderInt(json['orderId'] ?? json['id']) ?? 0,
      bookId: _parseOrderInt(json['bookId']) ?? 0,
      title: _preserveOrderText(json['title']),
      type: _parseOrderInt(json['type']) ?? 1,
      typeDesc: _normalizeOrderOptStr(json['typeDesc']),
      status: _parseOrderInt(json['status']) ?? 100,
      statusDesc: _normalizeOrderOptStr(json['statusDesc']),
      counterpartyId: _parseOrderInt(json['counterpartyId']),
      counterpartyName: _preserveOrderText(json['counterpartyName']),
      currencyCode: rawCurr.isEmpty ? 'CNY' : rawCurr,
      dueDate: _normalizeOrderOptStr(json['dueDate']),
      submitTime: _normalizeOrderOptDateTime(json['submitTime']),
      closeTime: _normalizeOrderOptDateTime(json['closeTime']),
      remark: _normalizeOrderOptStr(json['remark']),
      version: _parseOrderInt(json['version']) ?? 0,
      reconciliationStatus: rawRecon.isEmpty ? 'READY' : rawRecon,
      reconciliationNote: _normalizeOrderOptStr(json['reconciliationNote']),
      settlementState: rawSettle.isEmpty ? 'EMPTY' : rawSettle,
      pendingEntryCount: _parseOrderInt(json['pendingEntryCount']) ?? 0,
      overdue: _parseOrderBool(json['overdue'], fallback: false),
      canEdit: _parseOrderBool(json['canEdit'], fallback: false),
      canDelete: _parseOrderBool(json['canDelete'], fallback: false),
      canClose: _parseOrderBool(json['canClose'], fallback: false),
      canReopen: _parseOrderBool(json['canReopen'], fallback: false),
      readOnlyReason: _normalizeOrderOptStr(json['readOnlyReason']),
      outAmount: _normalizeLosslessDecimalString(json['outAmount']),
      inAmount: _normalizeLosslessDecimalString(json['inAmount']),
      issuedAmount: _normalizeLosslessDecimalString(json['issuedAmount']),
      settledAmount: _normalizeLosslessDecimalString(json['settledAmount']),
      adjustedAmount: _normalizeLosslessDecimalString(json['adjustedAmount']),
      pendingAmount: _normalizeLosslessDecimalString(json['pendingAmount']),
      interestIncome: _normalizeLosslessDecimalString(json['interestIncome']),
      interestExpense: _normalizeLosslessDecimalString(json['interestExpense']),
      feeAmount: _normalizeLosslessDecimalString(json['feeAmount']),
      netCostOrIncome: _normalizeLosslessDecimalString(json['netCostOrIncome']),
      allowedEntryActions: parsedAllowed,
    );
  }

  final int orderId;
  final int bookId;
  final String title;

  /// `1` 费用报销单 / `2` 借出债权单 / `3` 借入债务单。
  final int type;
  final String? typeDesc;

  /// `100` `INIT` 预立项草稿 / `200` `USING` 进行中 / `1000` `CLOSE` 已归档。
  final int status;
  final String? statusDesc;

  final int? counterpartyId;
  final String counterpartyName;
  final String currencyCode;
  final String? dueDate;
  final String? submitTime;
  final String? closeTime;
  final String? remark;
  final int version;

  /// `'READY' | 'REVIEW_REQUIRED'`。
  final String reconciliationStatus;
  final String? reconciliationNote;
  final String settlementState;
  final int pendingEntryCount;
  final bool overdue;
  final bool canEdit;
  final bool canDelete;
  final bool canClose;
  final bool canReopen;
  final String? readOnlyReason;

  // ── 10 个无损十进制字符串金额字段（绝不经过 double 解析！） ──
  final String? outAmount;
  final String? inAmount;
  final String? issuedAmount;
  final String? settledAmount;
  final String? adjustedAmount;
  final String? pendingAmount;
  final String? interestIncome;
  final String? interestExpense;
  final String? feeAmount;
  final String? netCostOrIncome;

  /// 服务端下发的允许分录动作白名单（缺省/null 已归一化为 `const <String>[]`）。
  final List<String> allowedEntryActions;

  // ── 10 个 DecimalMoney? 无损访问器 ──
  DecimalMoney? get outAmountMoney => DecimalMoney.tryParse(outAmount);
  DecimalMoney? get inAmountMoney => DecimalMoney.tryParse(inAmount);
  DecimalMoney? get issuedAmountMoney => DecimalMoney.tryParse(issuedAmount);
  DecimalMoney? get settledAmountMoney => DecimalMoney.tryParse(settledAmount);
  DecimalMoney? get adjustedAmountMoney =>
      DecimalMoney.tryParse(adjustedAmount);
  DecimalMoney? get pendingAmountMoney => DecimalMoney.tryParse(pendingAmount);
  DecimalMoney? get interestIncomeMoney =>
      DecimalMoney.tryParse(interestIncome);
  DecimalMoney? get interestExpenseMoney =>
      DecimalMoney.tryParse(interestExpense);
  DecimalMoney? get feeAmountMoney => DecimalMoney.tryParse(feeAmount);
  DecimalMoney? get netCostOrIncomeMoney =>
      DecimalMoney.tryParse(netCostOrIncome);

  FinanceOrderType get orderTypeEnum =>
      FinanceOrderType.tryFromWireCode(type) ?? FinanceOrderType.reimbursement;

  FinanceOrderLifecycleStatus get lifecycleStatusEnum =>
      FinanceOrderLifecycleStatus.fromWireCode(status);

  /// 全平台统一单据类型标准名称（`报销单` / `债权单` / `债务单`）。
  String get displayTypeLabel {
    final String raw = typeDesc?.trim() ?? '';
    return switch (raw) {
      '' || '费用报销单' || '报销单' || '报销' => orderTypeEnum.labelZh,
      '借出债权单' || '借出' => FinanceOrderType.loanOut.labelZh,
      '借入债务单' || '借入' => FinanceOrderType.loanIn.labelZh,
      _ => orderTypeEnum.labelZh,
    };
  }

  /// 列表与分段栏紧凑单据类型短徽标（`报销` / `借出` / `借入`）。
  String get displayTypeShortBadgeLabel => orderTypeEnum.shortBadgeZh;

  /// 日常人话单据生命周期标签（自动将服务端 `预立项草稿` 清洗为 `草稿`）。
  String get displayStatusLabel {
    final String raw = statusDesc?.trim() ?? '';
    return switch (raw) {
      '' || '预立项草稿' => lifecycleStatusEnum.labelZh,
      _ => raw,
    };
  }

  String get displaySettlementLabel =>
      FinanceOrderSettlementState.labelForWire(settlementState);

  String displayTypeLabelForLocale(String languageCode) {
    if (languageCode.trim().toLowerCase().startsWith('en')) {
      return orderTypeEnum.labelEn;
    }
    return displayTypeLabel;
  }

  String displayTypeShortBadgeForLocale(String languageCode) =>
      orderTypeEnum.shortBadgeForLocale(languageCode);

  String displayStatusLabelForLocale(String languageCode) {
    if (languageCode.trim().toLowerCase().startsWith('en')) {
      return lifecycleStatusEnum.labelEn;
    }
    return displayStatusLabel;
  }

  String displaySettlementLabelForLocale(String languageCode) =>
      FinanceOrderSettlementState.labelForWire(
        settlementState,
        languageCode: languageCode,
      );

  bool get isClosedArchived => status == 1000;

  /// 客户端正交核对状态强制只读硬锁覆写（闭合 `G-M4-03` 第一判据）：
  /// 服务端 `FinanceOrderDetailAssembler:82,87` 在 `reconciliationStatus == 'READY'` 但账本快照缺失（`pendingAmount == null`）时
  /// 仍会返回非空 `allowedEntryActions` 与 `canEdit == true`。客户端必须在本地显式强制覆写为只读硬锁！
  /// 同时，对正常 `READY && pendingAmount != null`（含 `INIT=100` 空草稿单 `pendingAmount == "0.00"`、`settlementState == "EMPTY"`）绝不误锁。
  bool get isClientForcedReadOnlyHardLock =>
      const OrderReconciliationGuard().isClientForceReadOnly(
        reconciliationStatus: reconciliationStatus,
        pendingAmount: pendingAmountMoney,
      );

  bool get isReviewRequired => isClientForcedReadOnlyHardLock;

  /// 经客户端只读硬锁覆写后的有效分录动作白名单（硬锁时强制置为 `const <String>[]`）。
  List<String> get effectiveAllowedEntryActions =>
      isClientForcedReadOnlyHardLock ? const <String>[] : allowedEntryActions;

  /// 经客户端只读硬锁覆写后的有效元数据编辑权限（硬锁时强制置为 `false`）。
  bool get effectiveCanEdit => !isClientForcedReadOnlyHardLock && canEdit;

  /// 经客户端只读硬锁覆写后的有效空单软删权限（硬锁时强制置为 `false`）。
  bool get effectiveCanDelete => !isClientForcedReadOnlyHardLock && canDelete;

  /// 经客户端只读硬锁覆写后的有效关闭归档权限（硬锁时强制置为 `false`）。
  bool get effectiveCanClose => !isClientForcedReadOnlyHardLock && canClose;

  /// 经客户端只读硬锁覆写后的有效重新开启权限（硬锁时强制置为 `false`）。
  bool get effectiveCanReopen => !isClientForcedReadOnlyHardLock && canReopen;

  /// 按单实例 `serverTimezone` + 受认证服务端授时判定是否逾期（绝不依赖客户端手机本地时区！）。
  bool isOverdueInServerTimezone(
    ServerTimezoneDateResolver resolver, {
    DateTime? utcOverride,
  }) {
    return resolver.evaluateOverdue(
      dueDate: dueDate,
      pendingAmount: pendingAmountMoney,
      reconciliationStatus: reconciliationStatus,
      utcOverride: utcOverride,
    );
  }

  /// 按单实例 `serverTimezone` 计算正整数逾期天数（未逾期或已结清返回 `0`）。
  int overdueDaysInServerTimezone(
    ServerTimezoneDateResolver resolver, {
    DateTime? utcOverride,
  }) {
    return resolver.computeOverdueDays(
      dueDate: dueDate,
      pendingAmount: pendingAmountMoney,
      reconciliationStatus: reconciliationStatus,
      utcOverride: utcOverride,
    );
  }

  /// 按单实例 `serverTimezone` 格式化到期/逾期倒计时说明。
  String? dueStatusLabelInServerTimezone(
    ServerTimezoneDateResolver resolver, {
    DateTime? utcOverride,
  }) {
    return resolver.formatDueStatusLabel(
      dueDate: dueDate,
      pendingAmount: pendingAmountMoney,
      reconciliationStatus: reconciliationStatus,
      orderStatus: status,
      utcOverride: utcOverride,
    );
  }

  /// 判定该单据是否已存在有效或已作废关联流水历史（对齐服务端 `FinanceOrderDetailAssembler:105` 与 `FinanceOrderMetadataMutator:94`）：
  /// 当 `canEdit == true` 时，服务端 `canDelete = canEdit && !hasBillsIncludeDeleted`，
  /// 因此 `!canDelete`（或已知 `ALL` 分录总数 `> 0` / `status != 100` / `pendingEntryCount > 0`）即代表存在流水历史，必须硬锁往来方不可修改！
  bool hasAnyEntryHistory({int? knownAllEntriesTotal}) {
    if (knownAllEntriesTotal != null && knownAllEntriesTotal > 0) {
      return true;
    }
    if (pendingEntryCount > 0 || status == 200 || status == 1000) {
      return true;
    }
    if (canEdit && !canDelete) {
      return true;
    }
    final DecimalMoney? issued = issuedAmountMoney;
    if (issued != null && !issued.isZero) {
      return true;
    }
    return false;
  }

  /// 转化为 `L3` 极速记账分录上下文快照（携带客户端只读硬锁覆写后的 `effectiveAllowedEntryActions` 与完整差异对比字段）。
  FinanceOrderQuickAddContextDto toQuickAddContext() {
    return FinanceOrderQuickAddContextDto(
      orderId: orderId,
      bookId: bookId,
      orderType: type,
      status: status,
      statusDesc: statusDesc,
      reconciliationStatus: reconciliationStatus,
      reconciliationNote: reconciliationNote,
      currencyCode: currencyCode,
      version: version,
      title: title,
      counterpartyName: counterpartyName,
      dueDate: dueDate,
      remark: remark,
      pendingAmount: pendingAmountMoney,
      settledAmount: settledAmountMoney,
      allowedEntryActions: effectiveAllowedEntryActions,
    );
  }

  FinanceOrderDetailDto copyWithVersion(int nextVersion) {
    return FinanceOrderDetailDto(
      orderId: orderId,
      bookId: bookId,
      title: title,
      type: type,
      typeDesc: typeDesc,
      status: status,
      statusDesc: statusDesc,
      counterpartyId: counterpartyId,
      counterpartyName: counterpartyName,
      currencyCode: currencyCode,
      dueDate: dueDate,
      submitTime: submitTime,
      closeTime: closeTime,
      remark: remark,
      version: nextVersion,
      reconciliationStatus: reconciliationStatus,
      reconciliationNote: reconciliationNote,
      settlementState: settlementState,
      pendingEntryCount: pendingEntryCount,
      overdue: overdue,
      canEdit: canEdit,
      canDelete: canDelete,
      canClose: canClose,
      canReopen: canReopen,
      readOnlyReason: readOnlyReason,
      outAmount: outAmount,
      inAmount: inAmount,
      issuedAmount: issuedAmount,
      settledAmount: settledAmount,
      adjustedAmount: adjustedAmount,
      pendingAmount: pendingAmount,
      interestIncome: interestIncome,
      interestExpense: interestExpense,
      feeAmount: feeAmount,
      netCostOrIncome: netCostOrIncome,
      allowedEntryActions: allowedEntryActions,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        orderId,
        bookId,
        title,
        type,
        typeDesc,
        status,
        statusDesc,
        counterpartyId,
        counterpartyName,
        currencyCode,
        dueDate,
        submitTime,
        closeTime,
        remark,
        version,
        reconciliationStatus,
        reconciliationNote,
        settlementState,
        pendingEntryCount,
        overdue,
        canEdit,
        canDelete,
        canClose,
        canReopen,
        readOnlyReason,
        outAmount,
        inAmount,
        issuedAmount,
        settledAmount,
        adjustedAmount,
        pendingAmount,
        interestIncome,
        interestExpense,
        feeAmount,
        netCostOrIncome,
        allowedEntryActions,
      ];
}

/// 单据 V2 关联分录无损值对象（严格 1:1 对齐服务端 `FinanceOrderEntryVo.java`）。
@immutable
class FinanceOrderEntryDto extends Equatable {
  FinanceOrderEntryDto({
    required this.billId,
    required this.bookId,
    required this.orderId,
    required this.title,
    required this.tradeTime,
    required this.amount,
    required this.currencyCode,
    required this.billType,
    required this.confirm,
    required this.include,
    required this.hasFile,
    required this.recycleBin,
    this.bookName = '',
    this.accountId,
    this.accountName = '',
    this.toCurrencyCode,
    this.convertedAmount,
    this.payeeId,
    this.payeeName = '',
    this.remark,
    List<BillCategoryAmountDto> categoryAmountPair =
        const <BillCategoryAmountDto>[],
    List<BillTagItemDto> tagList = const <BillTagItemDto>[],
    List<BillMemberItemDto> memberList = const <BillMemberItemDto>[],
    List<BillExtraItemDto> extras = const <BillExtraItemDto>[],
    this.orderComponent,
    this.orderLedgerVersion,
    List<String> allowedActions = const <String>[],
    this.readOnlyReason,
  })  : categoryAmountPair =
            List<BillCategoryAmountDto>.unmodifiable(categoryAmountPair),
        tagList = List<BillTagItemDto>.unmodifiable(tagList),
        memberList = List<BillMemberItemDto>.unmodifiable(memberList),
        extras = List<BillExtraItemDto>.unmodifiable(extras),
        allowedActions = List<String>.unmodifiable(allowedActions);

  factory FinanceOrderEntryDto.fromJson(
    Map<String, Object?> json, {
    String fallbackCurrencyCode = 'CNY',
  }) {
    final int parsedBillType = _parseOrderInt(json['billType']) ?? 1;
    final List<BillCategoryAmountDto> parsedCategories =
        _decodeOrderSubList<BillCategoryAmountDto>(
      json['categoryAmountPair'],
      BillCategoryAmountDto.fromJson,
    );
    final List<BillTagItemDto> parsedTags = _decodeOrderSubList<BillTagItemDto>(
      json['tagList'],
      BillTagItemDto.fromJson,
    );
    final List<BillMemberItemDto> parsedMembers =
        _decodeOrderSubList<BillMemberItemDto>(
      json['memberList'],
      BillMemberItemDto.fromJson,
    );
    final List<BillExtraItemDto> parsedExtras =
        _decodeOrderSubList<BillExtraItemDto>(
      json['extras'],
      BillExtraItemDto.fromJson,
    );
    final Object? rawAllowed = json['allowedActions'];
    final List<String> parsedAllowed = rawAllowed is Iterable
        ? rawAllowed
            .map((Object? e) => e?.toString().trim().toUpperCase() ?? '')
            .where((String s) => s.isNotEmpty)
            .toList(growable: false)
        : const <String>[];

    final String rawCurr =
        json['currencyCode']?.toString().trim().toUpperCase() ?? '';
    final String rawTitle = _preserveOrderText(json['title']);
    final String fallbackTitle = parsedCategories.isNotEmpty &&
            parsedCategories.first.categoryName.trim().isNotEmpty
        ? parsedCategories.first.categoryName
        : (BillTypeCapability.registry[parsedBillType]?.labelZh ?? '单据分录');

    return FinanceOrderEntryDto(
      billId: _parseOrderInt(json['billId'] ?? json['id']) ?? 0,
      bookId: _parseOrderInt(json['bookId']) ?? 0,
      bookName: _preserveOrderText(json['bookName']),
      orderId: _parseOrderInt(json['orderId']) ?? 0,
      title: rawTitle.isNotEmpty ? rawTitle : fallbackTitle,
      tradeTime: FortuneBillDto.normalizeTradeTimeString(json['tradeTime']),
      accountId: _parseOrderInt(json['accountId']),
      accountName: _preserveOrderText(json['accountName']),
      amount: _normalizeLosslessDecimalString(json['amount']) ?? '0.00',
      currencyCode:
          rawCurr.isEmpty ? fallbackCurrencyCode.toUpperCase() : rawCurr,
      toCurrencyCode:
          _normalizeOrderOptStr(json['toCurrencyCode'])?.toUpperCase(),
      convertedAmount: _normalizeLosslessDecimalString(json['convertedAmount']),
      payeeId: _parseOrderInt(json['payeeId']),
      payeeName: _preserveOrderText(json['payeeName']),
      billType: parsedBillType,
      confirm: _parseOrderBool(json['confirm'], fallback: true),
      include: _parseOrderBool(json['include'], fallback: true),
      remark: _normalizeOrderOptStr(json['remark']),
      categoryAmountPair: parsedCategories,
      tagList: parsedTags,
      memberList: parsedMembers,
      extras: parsedExtras,
      hasFile: _parseOrderBool(json['hasFile'], fallback: false),
      orderComponent:
          _normalizeOrderOptStr(json['orderComponent'])?.toUpperCase(),
      orderLedgerVersion: _parseOrderInt(json['orderLedgerVersion']),
      recycleBin: _parseOrderBool(json['recycleBin'], fallback: false),
      allowedActions: parsedAllowed,
      readOnlyReason: _normalizeOrderOptStr(json['readOnlyReason']),
    );
  }

  final int billId;
  final int bookId;
  final String bookName;
  final int orderId;
  final String title;
  final String tradeTime;
  final int? accountId;
  final String accountName;

  /// 无损十进制字符串金额（绝不用 `double`）。
  final String amount;
  final String currencyCode;
  final String? toCurrencyCode;
  final String? convertedAmount;
  final int? payeeId;
  final String payeeName;
  final int billType;
  final bool confirm;
  final bool include;
  final String? remark;
  final List<BillCategoryAmountDto> categoryAmountPair;
  final List<BillTagItemDto> tagList;
  final List<BillMemberItemDto> memberList;
  final List<BillExtraItemDto> extras;
  final bool hasFile;
  final String? orderComponent;
  final int? orderLedgerVersion;
  final bool recycleBin;
  final List<String> allowedActions;
  final String? readOnlyReason;

  DecimalMoney get amountMoney =>
      DecimalMoney.tryParse(amount) ?? DecimalMoney.zero;

  DecimalMoney? get convertedAmountMoney =>
      DecimalMoney.tryParse(convertedAmount);

  /// `orderLedgerVersion == 0` 的旧账本历史流水禁原位编辑（对齐《卷 A-02 §5.1》与 `G-M4-02`）。
  bool get isLegacyLedgerV0ReadOnly => orderLedgerVersion == 0;

  bool supportsEntryAction(String actionUpper) =>
      allowedActions.contains(actionUpper.trim().toUpperCase());

  bool get canEditInV2 =>
      !isLegacyLedgerV0ReadOnly && !recycleBin && supportsEntryAction('EDIT');

  bool get canConfirm => !recycleBin && supportsEntryAction('CONFIRM');
  bool get canUnconfirm => !recycleBin && supportsEntryAction('UNCONFIRM');
  bool get canVoid => !recycleBin && supportsEntryAction('VOID');
  bool get canRestore => recycleBin && supportsEntryAction('RESTORE');
  bool get canAttemptCopy => supportsEntryAction('COPY');

  String get displayComponentLabel =>
      OrderComponentKind.tryFromWire(orderComponent)?.labelZh ??
      (isLegacyLedgerV0ReadOnly ? '历史账本(V0)' : '分录');

  String displayComponentLabelForLocale(String languageCode) {
    final bool isEn = languageCode.trim().toLowerCase().startsWith('en');
    if (!isEn) {
      return displayComponentLabel;
    }
    return OrderComponentKind.tryFromWire(orderComponent)?.labelEn ??
        (isLegacyLedgerV0ReadOnly ? 'Legacy (V0)' : 'Entry');
  }

  /// 转换为通用 `FortuneBillDto`（无损保留 `orderComponent`、`orderLedgerVersion`、`recycleBin` 与 4 位小数精度）。
  FortuneBillDto toFortuneBillDto() {
    return FortuneBillDto(
      billId: billId,
      bookId: bookId,
      bookName: bookName,
      title: title,
      tradeTime: tradeTime,
      billType: billType,
      orderId: orderId,
      accountId: accountId,
      accountName: accountName,
      payeeId: payeeId,
      payeeName: payeeName,
      amount: amountMoney,
      currencyCode: currencyCode,
      convertedAmount: convertedAmountMoney,
      toCurrencyCode: toCurrencyCode,
      confirm: confirm,
      include: include,
      remark: remark ?? '',
      hasFile: hasFile,
      categoryAmountPair: categoryAmountPair,
      tagList: tagList,
      memberList: memberList,
      extras: extras,
      orderComponent: orderComponent,
      orderLedgerVersion: orderLedgerVersion,
      recycleBin: recycleBin,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        billId,
        bookId,
        bookName,
        orderId,
        title,
        tradeTime,
        accountId,
        accountName,
        amount,
        currencyCode,
        toCurrencyCode,
        convertedAmount,
        payeeId,
        payeeName,
        billType,
        confirm,
        include,
        remark,
        categoryAmountPair,
        tagList,
        memberList,
        extras,
        hasFile,
        orderComponent,
        orderLedgerVersion,
        recycleBin,
        allowedActions,
        readOnlyReason,
      ];
}

/// 单据看板顶部汇总卡 DTO（1:1 对齐服务端 `FinanceOrderSummaryVo.java`）。
@immutable
class FinanceOrderV2SummaryDto extends Equatable {
  const FinanceOrderV2SummaryDto({
    required this.currencyCode,
    this.receivableAmount,
    this.payableAmount,
    this.reimbursementAmount,
    this.overdueReceivableAmount,
    this.overduePayableAmount,
    this.overdueReimbursementAmount,
    this.receivableCount = 0,
    this.payableCount = 0,
    this.reimbursementCount = 0,
    this.pendingEntryCount = 0,
    this.reviewRequiredCount = 0,
    this.orphanLegacyBillCount = 0,
    this.asOfDate,
  });

  factory FinanceOrderV2SummaryDto.fromJson(
    Map<String, Object?> json, {
    String fallbackCurrencyCode = 'CNY',
  }) {
    final String rawCurr =
        json['currencyCode']?.toString().trim().toUpperCase() ?? '';
    return FinanceOrderV2SummaryDto(
      currencyCode:
          rawCurr.isEmpty ? fallbackCurrencyCode.toUpperCase() : rawCurr,
      receivableAmount:
          _normalizeLosslessDecimalString(json['receivableAmount']),
      payableAmount: _normalizeLosslessDecimalString(json['payableAmount']),
      reimbursementAmount:
          _normalizeLosslessDecimalString(json['reimbursementAmount']),
      overdueReceivableAmount:
          _normalizeLosslessDecimalString(json['overdueReceivableAmount']),
      overduePayableAmount:
          _normalizeLosslessDecimalString(json['overduePayableAmount']),
      overdueReimbursementAmount:
          _normalizeLosslessDecimalString(json['overdueReimbursementAmount']),
      receivableCount: _parseOrderInt(json['receivableCount']) ?? 0,
      payableCount: _parseOrderInt(json['payableCount']) ?? 0,
      reimbursementCount: _parseOrderInt(json['reimbursementCount']) ?? 0,
      pendingEntryCount: _parseOrderInt(json['pendingEntryCount']) ?? 0,
      reviewRequiredCount: _parseOrderInt(json['reviewRequiredCount']) ?? 0,
      orphanLegacyBillCount: _parseOrderInt(json['orphanLegacyBillCount']) ?? 0,
      asOfDate: _normalizeOrderOptStr(json['asOfDate']),
    );
  }

  final String currencyCode;
  final String? receivableAmount;
  final String? payableAmount;
  final String? reimbursementAmount;
  final String? overdueReceivableAmount;
  final String? overduePayableAmount;
  final String? overdueReimbursementAmount;
  final int receivableCount;
  final int payableCount;
  final int reimbursementCount;
  final int pendingEntryCount;
  final int reviewRequiredCount;
  final int orphanLegacyBillCount;
  final String? asOfDate;

  DecimalMoney get receivableMoney =>
      DecimalMoney.tryParse(receivableAmount) ?? DecimalMoney.zero;
  DecimalMoney get payableMoney =>
      DecimalMoney.tryParse(payableAmount) ?? DecimalMoney.zero;
  DecimalMoney get reimbursementMoney =>
      DecimalMoney.tryParse(reimbursementAmount) ?? DecimalMoney.zero;
  DecimalMoney get overdueReceivableMoney =>
      DecimalMoney.tryParse(overdueReceivableAmount) ?? DecimalMoney.zero;
  DecimalMoney get overduePayableMoney =>
      DecimalMoney.tryParse(overduePayableAmount) ?? DecimalMoney.zero;
  DecimalMoney get overdueReimbursementMoney =>
      DecimalMoney.tryParse(overdueReimbursementAmount) ?? DecimalMoney.zero;

  @override
  List<Object?> get props => <Object?>[
        currencyCode,
        receivableAmount,
        payableAmount,
        reimbursementAmount,
        overdueReceivableAmount,
        overduePayableAmount,
        overdueReimbursementAmount,
        receivableCount,
        payableCount,
        reimbursementCount,
        pendingEntryCount,
        reviewRequiredCount,
        orphanLegacyBillCount,
        asOfDate,
      ];
}

/// `L3` 跨特性读取账本单据 V2 汇总看板（`GET /fortune/finance/order/v2/{bookId}/summary`）抽象只读端口
/// （由 `L2 finance_orders` `FinanceOrdersApiService` 实现、`L1 app` 注入 `L2 stats_insights`，严守 `L2` 零横向导入）。
abstract interface class FinanceOrderSummaryLookupPort {
  Future<FinanceOrderV2SummaryDto> fetchSummary({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    String fallbackCurrencyCode = 'CNY',
  });
}

/// `L3` 总览 7 卡（`DashboardCardCatalog`）与统计洞察 9 卡（`StatsCardCatalog`）布局重置协同端口（供顶栏与全局偏好面板无耦合触发）。
abstract interface class CardLayoutPreferencesResetPort {
  Future<void> resetLayoutToDefault();
}

/// 单据操作审计记录 DTO（对齐 `FinanceOrderAuditVo.java`）。
@immutable
class FinanceOrderAuditItemDto extends Equatable {
  const FinanceOrderAuditItemDto({
    required this.id,
    required this.orderId,
    required this.action,
    required this.createTime,
    this.billId,
    this.creatorId,
    this.beforeJson,
    this.afterJson,
  });

  factory FinanceOrderAuditItemDto.fromJson(Map<String, Object?> json) {
    return FinanceOrderAuditItemDto(
      id: _parseOrderInt(json['id']) ?? 0,
      orderId: _parseOrderInt(json['orderId']) ?? 0,
      billId: _parseOrderInt(json['billId']),
      action: _preserveOrderText(json['action']).toUpperCase(),
      creatorId: _parseOrderInt(json['creatorId']),
      createTime: FortuneBillDto.normalizeTradeTimeString(json['createTime']),
      beforeJson: _normalizeOrderOptStr(json['beforeJson']),
      afterJson: _normalizeOrderOptStr(json['afterJson']),
    );
  }

  final int id;
  final int orderId;
  final int? billId;
  final String action;
  final int? creatorId;
  final String createTime;
  final String? beforeJson;
  final String? afterJson;

  @override
  List<Object?> get props => <Object?>[
        id,
        orderId,
        billId,
        action,
        creatorId,
        createTime,
        beforeJson,
        afterJson,
      ];
}

/// 历史核对报告项 DTO（对齐 `FinanceOrderReconciliationVo.java`，为 `M4-P1` 列表/导出与 `M4-P2` 核对中心提供统一无损底座）。
@immutable
class FinanceOrderReconciliationItemDto extends Equatable {
  FinanceOrderReconciliationItemDto({
    required this.bookId,
    this.orderId,
    this.billId,
    List<String>? issueCodes,
    this.version,
    this.originalStatus,
    this.originalOutAmount,
    this.originalInAmount,
    this.candidateIssuedAmount,
    this.candidateSettledAmount,
    this.candidatePendingAmount,
    List<int>? accountIds,
    List<String>? currencyCodes,
    this.cashEffectKnown = false,
    this.note,
  })  : issueCodes =
            List<String>.unmodifiable(issueCodes ?? const <String>[]),
        accountIds = List<int>.unmodifiable(accountIds ?? const <int>[]),
        currencyCodes =
            List<String>.unmodifiable(currencyCodes ?? const <String>[]);

  factory FinanceOrderReconciliationItemDto.fromJson(
    Map<String, Object?> json,
  ) {
    final Object? rawIssues = json['issueCodes'];
    final List<String> parsedIssues = rawIssues is Iterable
        ? rawIssues
            .map((Object? e) => e?.toString().trim().toUpperCase() ?? '')
            .where((String s) => s.isNotEmpty)
            .toList(growable: false)
        : const <String>[];
    final Object? rawAccs = json['accountIds'];
    final List<int> parsedAccs = rawAccs is Iterable
        ? rawAccs
            .map(_parseOrderInt)
            .whereType<int>()
            .toList(growable: false)
        : const <int>[];
    final Object? rawCurrs = json['currencyCodes'];
    final List<String> parsedCurrs = rawCurrs is Iterable
        ? rawCurrs
            .map((Object? e) => e?.toString().trim().toUpperCase() ?? '')
            .where((String s) => s.isNotEmpty)
            .toList(growable: false)
        : const <String>[];

    return FinanceOrderReconciliationItemDto(
      orderId: _parseOrderInt(json['orderId']),
      billId: _parseOrderInt(json['billId']),
      bookId: _parseOrderInt(json['bookId']) ?? 0,
      issueCodes: parsedIssues,
      version: _parseOrderInt(json['version']),
      originalStatus: _parseOrderInt(json['originalStatus']),
      originalOutAmount:
          _normalizeLosslessDecimalString(json['originalOutAmount']),
      originalInAmount:
          _normalizeLosslessDecimalString(json['originalInAmount']),
      candidateIssuedAmount:
          _normalizeLosslessDecimalString(json['candidateIssuedAmount']),
      candidateSettledAmount:
          _normalizeLosslessDecimalString(json['candidateSettledAmount']),
      candidatePendingAmount:
          _normalizeLosslessDecimalString(json['candidatePendingAmount']),
      accountIds: parsedAccs,
      currencyCodes: parsedCurrs,
      cashEffectKnown:
          _parseOrderBool(json['cashEffectKnown'], fallback: false),
      note: json['note']?.toString(),
    );
  }

  final int? orderId;
  final int? billId;
  final int bookId;
  final List<String> issueCodes;
  final int? version;
  final int? originalStatus;
  final String? originalOutAmount;
  final String? originalInAmount;
  final String? candidateIssuedAmount;
  final String? candidateSettledAmount;
  final String? candidatePendingAmount;
  final List<int> accountIds;
  final List<String> currencyCodes;
  final bool cashEffectKnown;
  final String? note;

  DecimalMoney? get originalOutMoney =>
      DecimalMoney.tryParse(originalOutAmount);
  DecimalMoney? get originalInMoney => DecimalMoney.tryParse(originalInAmount);
  DecimalMoney? get candidateIssuedMoney =>
      DecimalMoney.tryParse(candidateIssuedAmount);
  DecimalMoney? get candidateSettledMoney =>
      DecimalMoney.tryParse(candidateSettledAmount);
  DecimalMoney? get candidatePendingMoney =>
      DecimalMoney.tryParse(candidatePendingAmount);

  String get primaryCurrencyCode =>
      currencyCodes.isNotEmpty ? currencyCodes.first : 'CNY';

  bool get isOrphanBillReport => orderId == null && billId != null;

  bool get canConfirmOrderReconciliation => orderId != null && orderId! > 0;

  @override
  List<Object?> get props => <Object?>[
        orderId,
        billId,
        bookId,
        issueCodes,
        version,
        originalStatus,
        originalOutAmount,
        originalInAmount,
        candidateIssuedAmount,
        candidateSettledAmount,
        candidatePendingAmount,
        accountIds,
        currencyCodes,
        cashEffectKnown,
        note,
      ];
}

/// 单据分页筛选查询条件（严格对齐 `FinanceOrderPageQuery.java`，`pageSize` 硬钳制 `1..100`）。
@immutable
class FinanceOrderPageQueryDto extends Equatable {
  const FinanceOrderPageQueryDto({
    this.type,
    this.status,
    this.settlementState,
    this.overdueOnly = false,
    this.keyword = '',
    this.pageNum = 1,
    this.pageSize = kFinanceOrderV2DefaultPageSize,
  });

  static const FinanceOrderPageQueryDto initial = FinanceOrderPageQueryDto();

  final int? type;
  final int? status;
  final String? settlementState;
  final bool overdueOnly;
  final String keyword;
  final int pageNum;
  final int pageSize;

  Map<String, Object?> toWireQueryParameters({required int bookId}) {
    if (bookId <= 0) {
      throw const ValidationFailure('账本 ID 必须为正整数');
    }
    final Map<String, Object?> params = <String, Object?>{
      'bookId': bookId,
      'pageNum': pageNum < 1 ? 1 : pageNum,
      'pageSize': clampFinanceOrderV2PageSize(pageSize),
    };
    if (type != null) {
      params['type'] = type;
    }
    if (status != null) {
      params['status'] = status;
    }
    final String? cleanSettlement = _normalizeOrderOptStr(settlementState);
    if (cleanSettlement != null) {
      params['settlementState'] = cleanSettlement.toUpperCase();
    }
    if (overdueOnly) {
      params['overdueOnly'] = true;
    }
    final String? cleanKeyword = _normalizeOrderOptStr(keyword);
    if (cleanKeyword != null) {
      params['keyword'] = cleanKeyword;
    }
    return params;
  }

  FinanceOrderPageQueryDto copyWith({
    int? type,
    bool clearType = false,
    int? status,
    bool clearStatus = false,
    String? settlementState,
    bool clearSettlementState = false,
    bool? overdueOnly,
    String? keyword,
    int? pageNum,
    int? pageSize,
  }) {
    return FinanceOrderPageQueryDto(
      type: clearType ? null : (type ?? this.type),
      status: clearStatus ? null : (status ?? this.status),
      settlementState: clearSettlementState
          ? null
          : (settlementState ?? this.settlementState),
      overdueOnly: overdueOnly ?? this.overdueOnly,
      keyword: keyword ?? this.keyword,
      pageNum: pageNum ?? this.pageNum,
      pageSize: pageSize ?? this.pageSize,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        type,
        status,
        settlementState,
        overdueOnly,
        keyword,
        pageNum,
        pageSize,
      ];
}

/// 新建单据命令（`POST /fortune/finance/order/v2/create`，闭合门禁 `G-M4-01` 头号契约红线！）。
///
/// 【工程约束 / 防误报】
/// 1. 服务端 `FinanceOrderCreateCommand` 不含 `expectedVersion` 字段，且开启了未知字段强校验；
///    `toWireJson()` 构造的 Map 中**绝对禁止出现 `'expectedVersion'` 键**（连值为 `null` 也不得放入）！
/// 2. `counterpartyId` 仅允许绑定当前账本启用的 `FortunePayee`（交易对象商户），严禁混入记账成员 `FortuneMember`！
@immutable
class FinanceOrderCreateCommandDto extends Equatable {
  const FinanceOrderCreateCommandDto({
    required this.bookId,
    required this.requestId,
    required this.title,
    required this.type,
    required this.counterpartyName,
    this.counterpartyId,
    this.dueDate,
    this.remark,
  });

  static final RegExp _yyyyMmDdRegex = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  final int bookId;
  final String requestId;
  final String title;
  final int type;
  final int? counterpartyId;
  final String counterpartyName;
  final String? dueDate;
  final String? remark;

  /// 发包前本地强校四项业务必填字段、长度上限、日期格式与商户 ID 归属（防误绑 `FortuneMember`）。
  ValidationFailure? validate({Set<int>? validEnabledPayeeIds}) {
    if (bookId <= 0) {
      return const ValidationFailure('账本 ID 必须为正整数');
    }
    final String cleanReqId = requestId.trim();
    if (cleanReqId.isEmpty || cleanReqId.length > 64) {
      return const ValidationFailure('操作请求标识长度需为 1~64 个字符');
    }
    final String cleanTitle = title.trim();
    if (cleanTitle.isEmpty || cleanTitle.length > 50) {
      return const ValidationFailure('单据标题必填且长度不得超过 50 个字符');
    }
    if (type != 1 && type != 2 && type != 3) {
      return ValidationFailure('单据类型非法: $type（仅允许 1 报销 / 2 借出 / 3 借入）');
    }
    final String cleanCounterparty = counterpartyName.trim();
    if (cleanCounterparty.isEmpty || cleanCounterparty.length > 64) {
      return const ValidationFailure('往来对象名称必填且长度不得超过 64 个字符');
    }
    if (counterpartyId != null) {
      if (counterpartyId! <= 0) {
        return const ValidationFailure('往来商户 ID 必须为正整数');
      }
      if (validEnabledPayeeIds != null &&
          !validEnabledPayeeIds.contains(counterpartyId)) {
        return const ValidationFailure(
          '往来对象请从当前账本的启用商户中选择，或直接输入新名称',
        );
      }
    }
    final String? cleanDue = _normalizeOrderOptStr(dueDate);
    if (cleanDue != null && !_yyyyMmDdRegex.hasMatch(cleanDue)) {
      return ValidationFailure('到期日期请按 年-月-日 格式填写（当前：$cleanDue）');
    }
    final String? cleanRemark = _normalizeOrderOptStr(remark);
    if (cleanRemark != null && cleanRemark.length > 512) {
      return const ValidationFailure('单据备注长度不得超过 512 个字符');
    }
    return null;
  }

  /// 序列化为 `POST /fortune/finance/order/v2/create` 请求体：**严格保证 `!payload.containsKey('expectedVersion')`**！
  Map<String, Object?> toWireJson({Set<int>? validEnabledPayeeIds}) {
    final ValidationFailure? err =
        validate(validEnabledPayeeIds: validEnabledPayeeIds);
    if (err != null) {
      throw err;
    }
    final Map<String, Object?> payload = <String, Object?>{
      'bookId': bookId,
      'requestId': requestId.trim(),
      'title': title.trim(),
      'type': type,
      'counterpartyName': counterpartyName.trim(),
    };
    if (counterpartyId != null) {
      payload['counterpartyId'] = counterpartyId;
    }
    final String? cleanDue = _normalizeOrderOptStr(dueDate);
    if (cleanDue != null) {
      payload['dueDate'] = cleanDue;
    }
    final String? cleanRemark = _normalizeOrderOptStr(remark);
    if (cleanRemark != null) {
      payload['remark'] = cleanRemark;
    }
    assert(!payload.containsKey('expectedVersion'));
    return payload;
  }

  @override
  List<Object?> get props => <Object?>[
        bookId,
        requestId,
        title,
        type,
        counterpartyId,
        counterpartyName,
        dueDate,
        remark,
      ];
}

/// 修改单据元数据命令（`PUT /fortune/finance/order/v2/modify`，必带 `orderId + requestId + expectedVersion`）。
///
/// 【工程约束 / 防误报】
/// - 单据创建后 `type` 永久不可修改（`type == originalOrder.type`）；
/// - 一旦单据存在任何有效或已作废关联流水（`hasEntryHistory == true`），`counterpartyId` 与 `counterpartyName` 永久硬锁禁止更改！
@immutable
class FinanceOrderMetadataModifyCommandDto extends Equatable {
  const FinanceOrderMetadataModifyCommandDto({
    required this.orderId,
    required this.bookId,
    required this.requestId,
    required this.expectedVersion,
    required this.title,
    required this.type,
    required this.counterpartyName,
    this.counterpartyId,
    this.dueDate,
    this.remark,
  });

  final int orderId;
  final int bookId;
  final String requestId;
  final int expectedVersion;
  final String title;
  final int type;
  final int? counterpartyId;
  final String counterpartyName;
  final String? dueDate;
  final String? remark;

  ValidationFailure? validateAgainstOriginal({
    required FinanceOrderDetailDto originalOrder,
    required bool hasEntryHistory,
    Set<int>? validEnabledPayeeIds,
  }) {
    if (orderId <= 0 || orderId != originalOrder.orderId) {
      return const ValidationFailure('修改单据 ID 非法或与当前单据不匹配');
    }
    if (bookId <= 0 || bookId != originalOrder.bookId) {
      return const ValidationFailure('修改单据账本 ID 与当前单据不匹配');
    }
    if (expectedVersion < 0) {
      return const ValidationFailure('单据修订号无效，请刷新单据后重试');
    }
    if (!originalOrder.effectiveCanEdit ||
        originalOrder.isClientForcedReadOnlyHardLock ||
        originalOrder.isClosedArchived) {
      return ValidationFailure(
        originalOrder.readOnlyReason ?? '当前单据处于只读或归档状态，禁止修改元数据',
      );
    }
    if (type != originalOrder.type) {
      return const ValidationFailure('单据创建后业务类型（报销/借出/借入）永久不可修改');
    }
    if (hasEntryHistory) {
      final bool idChanged = counterpartyId != originalOrder.counterpartyId;
      final bool nameChanged =
          counterpartyName.trim() != originalOrder.counterpartyName.trim();
      if (idChanged || nameChanged) {
        return const ValidationFailure(
          '该单据已存在关联流水记录（含有效或已作废分录），往来对象已硬锁不可更改',
        );
      }
    }

    final FinanceOrderCreateCommandDto baseCheck = FinanceOrderCreateCommandDto(
      bookId: bookId,
      requestId: requestId,
      title: title,
      type: type,
      counterpartyId: counterpartyId,
      counterpartyName: counterpartyName,
      dueDate: dueDate,
      remark: remark,
    );
    // 若往来方未变且是历史存量已被停用的商户 ID，不误拦其它元数据字段编辑；仅当新增或改选商户 ID 时校验启用集合
    final bool counterpartyIdChanged =
        counterpartyId != originalOrder.counterpartyId;
    return baseCheck.validate(
      validEnabledPayeeIds:
          counterpartyIdChanged ? validEnabledPayeeIds : null,
    );
  }

  Map<String, Object?> toWireJson({
    required FinanceOrderDetailDto originalOrder,
    required bool hasEntryHistory,
    Set<int>? validEnabledPayeeIds,
  }) {
    final ValidationFailure? err = validateAgainstOriginal(
      originalOrder: originalOrder,
      hasEntryHistory: hasEntryHistory,
      validEnabledPayeeIds: validEnabledPayeeIds,
    );
    if (err != null) {
      throw err;
    }
    return <String, Object?>{
      'orderId': orderId,
      'bookId': bookId,
      'requestId': requestId.trim(),
      'expectedVersion': expectedVersion,
      'title': title.trim(),
      'type': type,
      'counterpartyId': counterpartyId,
      'counterpartyName': counterpartyName.trim(),
      'dueDate': _normalizeOrderOptStr(dueDate),
      'remark': _normalizeOrderOptStr(remark),
    };
  }

  @override
  List<Object?> get props => <Object?>[
        orderId,
        bookId,
        requestId,
        expectedVersion,
        title,
        type,
        counterpartyId,
        counterpartyName,
        dueDate,
        remark,
      ];
}

Map<String, Object?>? _asOrderStringMap(Object? raw) {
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

List<T> _decodeOrderSubList<T>(
  Object? raw,
  T Function(Map<String, Object?> json) mapper,
) {
  if (raw is! Iterable) {
    return <T>[];
  }
  final List<T> out = <T>[];
  for (final Object? item in raw) {
    final Map<String, Object?>? m = _asOrderStringMap(item);
    if (m != null) {
      out.add(mapper(m));
    }
  }
  return out;
}

int? _parseOrderInt(Object? raw) {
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

bool _parseOrderBool(Object? raw, {required bool fallback}) {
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

String _preserveOrderText(Object? raw) {
  if (raw == null) {
    return '';
  }
  final String text = raw.toString().trim();
  return text;
}

String? _normalizeOrderOptStr(Object? raw) {
  if (raw == null) {
    return null;
  }
  final String text = raw.toString().trim();
  return text.isEmpty ? null : text;
}

String? _normalizeOrderOptDateTime(Object? raw) {
  final String? s = _normalizeOrderOptStr(raw);
  if (s == null) {
    return null;
  }
  return FortuneBillDto.normalizeTradeTimeString(s);
}

/// 无损规范化十进制金额字符串（严禁经 `double` 解析！）。
String? _normalizeLosslessDecimalString(Object? raw) {
  if (raw == null) {
    return null;
  }
  final String text = raw.toString().trim();
  if (text.isEmpty) {
    return null;
  }
  final Decimal? parsed = Decimal.tryParse(text);
  if (parsed == null) {
    return null;
  }
  if (RegExp(r'^-?\d+(\.\d+)?$').hasMatch(text)) {
    return text;
  }
  return parsed.toString();
}

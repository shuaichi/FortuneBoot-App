import 'dart:convert';
import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:meta/meta.dart';

/// 自定义月账期起止窗口计算器（严格对齐《卷 A-02 §4.1》与 `DashboardQuery.java`）。
///
/// 【工程约束 / 防误报】
/// 1. 依据服务端权威 `serverTimezone`（默认 `'Asia/Shanghai'`）确定当前日历日，绝不受客户端手机本地时区偏移污染；
/// 2. 当 `monthStartDay` 配置为 `29 ~ 31` 遇到平年 2 月（28 天）、闰年 2 月（29 天）或小月（30 天）时，
///    自动将该月锚定日钳制为当月最后一天（`math.min(monthStartDay, daysInMonth)`），绝不越界产生非法日期；
/// 3. 当 `monthStartDay == 1` 时可发送 `periodType = 1`；**当 `monthStartDay != 1` 时必须发送 `periodType = 3` + 精确 `startDate / endDate`**！
@immutable
class CustomBillingPeriodWindow extends Equatable {
  const CustomBillingPeriodWindow({
    required this.monthStartDay,
    required this.serverTimezone,
    required this.startDate,
    required this.endDate,
    this.isCurrentPeriod = true,
  });

  /// 解析当前服务端时区下的活跃账期锚定年月 `(year, month)`。
  static (int year, int month) resolveCurrentBillingYearMonth({
    required int monthStartDay,
    String serverTimezone = 'Asia/Shanghai',
    DateTime? utcInstantOverride,
    (int year, int month, int day)? serverLocalDateOverride,
  }) {
    final CustomBillingPeriodWindow cur = CustomBillingPeriodWindow.compute(
      monthStartDay: monthStartDay,
      serverTimezone: serverTimezone,
      utcInstantOverride: utcInstantOverride,
      serverLocalDateOverride: serverLocalDateOverride,
    );
    return (cur.anchorYear, cur.anchorMonth);
  }

  /// 按指定锚定年月 `(year, month)` 与 `monthStartDay` 计算历史或当前月账期 `[startDate, endDate]`。
  factory CustomBillingPeriodWindow.computeForYearMonth({
    required int year,
    required int month,
    required int monthStartDay,
    String serverTimezone = 'Asia/Shanghai',
    bool isCurrentPeriod = false,
  }) {
    final int clampedStartDay = monthStartDay.clamp(1, 31);
    final int clampedMonth = month.clamp(1, 12);
    final int startAnchor =
        _clampedAnchorDay(year, clampedMonth, clampedStartDay);
    final DateTime cycleStartUtc =
        DateTime.utc(year, clampedMonth, startAnchor);
    final (int nextY, int nextM) = _nextMonth(year, clampedMonth);
    final int nextAnchor = _clampedAnchorDay(nextY, nextM, clampedStartDay);
    final DateTime cycleEndUtc =
        DateTime.utc(nextY, nextM, nextAnchor).subtract(const Duration(days: 1));
    return CustomBillingPeriodWindow(
      monthStartDay: clampedStartDay,
      serverTimezone: serverTimezone,
      startDate: _formatYyyyMmDd(cycleStartUtc),
      endDate: _formatYyyyMmDd(cycleEndUtc),
      isCurrentPeriod: isCurrentPeriod,
    );
  }

  /// 按 `serverTimezone` 当前时刻（或显式注入的参考日期）计算当前所属月账期 `[startDate, endDate]`。
  factory CustomBillingPeriodWindow.compute({
    required int monthStartDay,
    String serverTimezone = 'Asia/Shanghai',
    DateTime? utcInstantOverride,
    (int year, int month, int day)? serverLocalDateOverride,
  }) {
    final int clampedStartDay = monthStartDay.clamp(1, 31);
    final (int curYear, int curMonth, int curDay) = serverLocalDateOverride ??
        _resolveServerLocalDate(
          serverTimezone: serverTimezone,
          utcInstantOverride: utcInstantOverride,
        );

    final int thisMonthAnchor =
        _clampedAnchorDay(curYear, curMonth, clampedStartDay);

    late final DateTime cycleStartUtc;
    late final DateTime nextCycleStartUtc;

    if (curDay >= thisMonthAnchor) {
      cycleStartUtc = DateTime.utc(curYear, curMonth, thisMonthAnchor);
      final (int nextY, int nextM) = _nextMonth(curYear, curMonth);
      final int nextAnchor = _clampedAnchorDay(nextY, nextM, clampedStartDay);
      nextCycleStartUtc = DateTime.utc(nextY, nextM, nextAnchor);
    } else {
      final (int prevY, int prevM) = _previousMonth(curYear, curMonth);
      final int prevAnchor = _clampedAnchorDay(prevY, prevM, clampedStartDay);
      cycleStartUtc = DateTime.utc(prevY, prevM, prevAnchor);
      nextCycleStartUtc = DateTime.utc(curYear, curMonth, thisMonthAnchor);
    }

    final DateTime cycleEndUtc =
        nextCycleStartUtc.subtract(const Duration(days: 1));

    return CustomBillingPeriodWindow(
      monthStartDay: clampedStartDay,
      serverTimezone: serverTimezone,
      startDate: _formatYyyyMmDd(cycleStartUtc),
      endDate: _formatYyyyMmDd(cycleEndUtc),
    );
  }

  final int monthStartDay;
  final String serverTimezone;

  /// 账期起始自然日（`YYYY-MM-DD`）。
  final String startDate;

  /// 账期结束自然日（`YYYY-MM-DD`）。
  final String endDate;

  /// 是否为当前实时所属账期（历史月份恒为 `false`，发包强制走 `periodType = 3` 精确起止日期）。
  final bool isCurrentPeriod;

  int get anchorYear =>
      startDate.length >= 4 ? (int.tryParse(startDate.substring(0, 4)) ?? 1970) : 1970;

  int get anchorMonth =>
      startDate.length >= 7 ? (int.tryParse(startDate.substring(5, 7)) ?? 1) : 1;

  /// 是否启用自定义账期（`monthStartDay != 1` 时必传 `periodType = 3`）。
  bool get usesCustomPeriodType3 => monthStartDay != 1;

  /// 历史月份或非 1 号起始日均需发送 `periodType = 3` + 精确 `startDate / endDate`。
  bool get requiresExplicitDateRangeQuery =>
      usesCustomPeriodType3 || !isCurrentPeriod;

  int get wirePeriodType => requiresExplicitDateRangeQuery ? 3 : 1;

  Map<String, Object?> toDashboardQueryParameters({
    required int bookId,
    int? groupId,
  }) {
    if (requiresExplicitDateRangeQuery) {
      return <String, Object?>{
        'bookId': bookId,
        if (groupId != null && groupId > 0) 'groupId': groupId,
        'periodType': 3,
        'startDate': startDate,
        'endDate': endDate,
      };
    }
    return <String, Object?>{
      'bookId': bookId,
      if (groupId != null && groupId > 0) 'groupId': groupId,
      'periodType': 1,
    };
  }

  static (int, int, int) _resolveServerLocalDate({
    required String serverTimezone,
    DateTime? utcInstantOverride,
  }) {
    final DateTime utcNow = (utcInstantOverride ?? DateTime.now()).toUtc();
    final DateTime shifted = utcNow.add(
      ServerClockFormatter.resolveFixedOffsetForTimezone(serverTimezone),
    );
    return (shifted.year, shifted.month, shifted.day);
  }

  static int daysInMonth(int year, int month) =>
      DateTime.utc(year, month + 1, 0).day;

  static int _clampedAnchorDay(int year, int month, int monthStartDay) =>
      math.min(monthStartDay, daysInMonth(year, month));

  static (int, int) _previousMonth(int year, int month) =>
      month == 1 ? (year - 1, 12) : (year, month - 1);

  static (int, int) _nextMonth(int year, int month) =>
      month == 12 ? (year + 1, 1) : (year, month + 1);

  static String _formatYyyyMmDd(DateTime dt) {
    final String y = dt.year.toString().padLeft(4, '0');
    final String m = dt.month.toString().padLeft(2, '0');
    final String d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  List<Object?> get props => <Object?>[
        monthStartDay,
        serverTimezone,
        startDate,
        endDate,
        isCurrentPeriod,
      ];
}

/// 账期收支结余汇总 DTO（对齐服务端 `BillStatisticsVo.java`）。
@immutable
class DashboardBillStatisticsDto extends Equatable {
  DashboardBillStatisticsDto({
    DecimalMoney? income,
    DecimalMoney? expense,
    DecimalMoney? surplus,
    this.fxQuarantinedCount = 0,
    this.conversionIncomplete = false,
  })  : income = income ?? DecimalMoney.zero,
        expense = expense ?? DecimalMoney.zero,
        surplus = surplus ?? DecimalMoney.zero;

  factory DashboardBillStatisticsDto.fromJson(Map<String, Object?>? json) {
    if (json == null) {
      return DashboardBillStatisticsDto();
    }
    final int fxCount = _parseDashInt(json['fxQuarantinedCount']) ?? 0;
    return DashboardBillStatisticsDto(
      income: _parseDashMoney(json['income']),
      expense: _parseDashMoney(json['expense']),
      surplus: _parseDashMoney(json['surplus']),
      fxQuarantinedCount: fxCount,
      conversionIncomplete:
          _parseDashBool(json['conversionIncomplete'], fallback: false) ||
              fxCount > 0,
    );
  }

  final DecimalMoney income;
  final DecimalMoney expense;
  final DecimalMoney surplus;
  final int fxQuarantinedCount;
  final bool conversionIncomplete;

  @override
  List<Object?> get props => <Object?>[
        income,
        expense,
        surplus,
        fxQuarantinedCount,
        conversionIncomplete,
      ];
}

/// 近期趋势点 DTO（对齐服务端 `FortuneLineVo.java`）。
@immutable
class DashboardTrendPointDto extends Equatable {
  const DashboardTrendPointDto({
    required this.name,
    required this.value,
  });

  factory DashboardTrendPointDto.fromJson(Map<String, Object?> json) {
    return DashboardTrendPointDto(
      name: json['name']?.toString().trim() ?? '',
      value: _parseDashMoney(json['value']),
    );
  }

  final String name;
  final DecimalMoney value;

  @override
  List<Object?> get props => <Object?>[name, value];
}

/// 本账期支出分类构成饼图项 DTO（对齐服务端 `FortunePieVo.java`）。
@immutable
class DashboardCategoryShareDto extends Equatable {
  const DashboardCategoryShareDto({
    required this.name,
    required this.value,
    required this.percent,
    this.entityId,
  });

  factory DashboardCategoryShareDto.fromJson(Map<String, Object?> json) {
    final Decimal pct =
        Decimal.tryParse(json['percent']?.toString().trim() ?? '0') ??
            Decimal.zero;
    return DashboardCategoryShareDto(
      name: json['name']?.toString().trim() ?? '未分类',
      value: _parseDashMoney(json['value']),
      percent: pct,
      entityId: _parseDashInt(json['id'] ?? json['categoryId']),
    );
  }

  final String name;
  final DecimalMoney value;

  /// 服务端百分比数值（如 `35.20` 表示 `35.20%`）。
  final Decimal percent;
  final int? entityId;

  double get normalizedRatio {
    final double raw = double.tryParse(percent.toString()) ?? 0.0;
    return (raw / 100.0).clamp(0.0, 1.0);
  }

  @override
  List<Object?> get props => <Object?>[name, value, percent, entityId];
}

/// 首页总览聚合 DTO（对齐服务端 `DashboardVo.java`）。
///
/// 【工程约束 / 防误报】
/// 服务端 `DashboardVo.unconfirmedCount` 按本账期 `(order_id IS NULL OR order_ledger_version = 1)` 统计，
/// 会与单据内待确认及全周期口径产生重叠。因此客户端**严禁使用 `DashboardVo.unconfirmedCount` 渲染待确认胶囊**，
/// 仅存入只读审计字段 [ignoredPeriodOverlappingUnconfirmedCount]，左胶囊 100% 绑定 `bill/getPage(confirm=false,recycleBin=false).total`！
@immutable
class DashboardOverviewDto extends Equatable {
  DashboardOverviewDto({
    DashboardBillStatisticsDto? period,
    DashboardBillStatisticsDto? previous,
    this.ringIncomeRate,
    this.ringExpenseRate,
    DecimalMoney? totalAssets,
    DecimalMoney? totalLiabilities,
    DecimalMoney? netAssets,
    DecimalMoney? avgDailyExpense,
    DecimalMoney? maxSingleExpense,
    List<DashboardTrendPointDto> recentTrend = const <DashboardTrendPointDto>[],
    this.fxQuarantinedCount = 0,
    this.conversionIncomplete = false,
    this.ignoredPeriodOverlappingUnconfirmedCount,
  })  : period = period ?? DashboardBillStatisticsDto(),
        previous = previous ?? DashboardBillStatisticsDto(),
        totalAssets = totalAssets ?? DecimalMoney.zero,
        totalLiabilities = totalLiabilities ?? DecimalMoney.zero,
        netAssets = netAssets ?? DecimalMoney.zero,
        avgDailyExpense = avgDailyExpense ?? DecimalMoney.zero,
        maxSingleExpense = maxSingleExpense ?? DecimalMoney.zero,
        recentTrend = List<DashboardTrendPointDto>.unmodifiable(recentTrend);

  factory DashboardOverviewDto.fromJson(Map<String, Object?> json) {
    final Map<String, Object?>? periodMap = _asDashMap(json['period']);
    final Map<String, Object?>? prevMap = _asDashMap(json['previous']);
    final DashboardBillStatisticsDto periodStats =
        DashboardBillStatisticsDto.fromJson(periodMap);
    final DashboardBillStatisticsDto prevStats =
        DashboardBillStatisticsDto.fromJson(prevMap);

    final List<DashboardTrendPointDto> trends = <DashboardTrendPointDto>[];
    final Object? rawTrend = json['recentTrend'];
    if (rawTrend is Iterable) {
      for (final Object? item in rawTrend) {
        final Map<String, Object?>? m = _asDashMap(item);
        if (m != null) {
          trends.add(DashboardTrendPointDto.fromJson(m));
        }
      }
    }

    final int topFx = _parseDashInt(json['fxQuarantinedCount']) ??
        periodStats.fxQuarantinedCount;
    final bool topIncomplete = _parseDashBool(
          json['conversionIncomplete'],
          fallback: periodStats.conversionIncomplete,
        ) ||
        topFx > 0;

    return DashboardOverviewDto(
      period: periodStats,
      previous: prevStats,
      ringIncomeRate: _parseOptionalDecimal(json['ringIncomeRate']),
      ringExpenseRate: _parseOptionalDecimal(json['ringExpenseRate']),
      totalAssets: _parseDashMoney(json['totalAssets']),
      totalLiabilities: _parseDashMoney(json['totalLiabilities']),
      netAssets: _parseDashMoney(json['netAssets']),
      avgDailyExpense: _parseDashMoney(json['avgDailyExpense']),
      maxSingleExpense: _parseDashMoney(json['maxSingleExpense']),
      recentTrend: trends,
      fxQuarantinedCount: topFx,
      conversionIncomplete: topIncomplete,
      ignoredPeriodOverlappingUnconfirmedCount:
          _parseDashInt(json['unconfirmedCount']),
    );
  }

  final DashboardBillStatisticsDto period;
  final DashboardBillStatisticsDto previous;
  final Decimal? ringIncomeRate;
  final Decimal? ringExpenseRate;
  final DecimalMoney totalAssets;
  final DecimalMoney totalLiabilities;
  final DecimalMoney netAssets;
  final DecimalMoney avgDailyExpense;
  final DecimalMoney maxSingleExpense;
  final List<DashboardTrendPointDto> recentTrend;
  final int fxQuarantinedCount;
  final bool conversionIncomplete;

  /// 仅供诊断对比的旧口径字段（UI 绝对禁止绑定到待确认胶囊！）。
  final int? ignoredPeriodOverlappingUnconfirmedCount;

  @override
  List<Object?> get props => <Object?>[
        period,
        previous,
        ringIncomeRate,
        ringExpenseRate,
        totalAssets,
        totalLiabilities,
        netAssets,
        avgDailyExpense,
        maxSingleExpense,
        recentTrend,
        fxQuarantinedCount,
        conversionIncomplete,
      ];
}

/// 单据 V2 汇总看板 DTO（对齐服务端 `FinanceOrderSummaryVo.java`）。
@immutable
class FinanceOrderSummaryDto extends Equatable {
  FinanceOrderSummaryDto({
    this.currencyCode = 'CNY',
    DecimalMoney? receivableAmount,
    DecimalMoney? payableAmount,
    DecimalMoney? reimbursementAmount,
    DecimalMoney? overdueReceivableAmount,
    DecimalMoney? overduePayableAmount,
    DecimalMoney? overdueReimbursementAmount,
    this.receivableCount = 0,
    this.payableCount = 0,
    this.reimbursementCount = 0,
    this.pendingEntryCount = 0,
    this.reviewRequiredCount = 0,
    this.orphanLegacyBillCount = 0,
    this.asOfDate = '',
  })  : receivableAmount = receivableAmount ?? DecimalMoney.zero,
        payableAmount = payableAmount ?? DecimalMoney.zero,
        reimbursementAmount = reimbursementAmount ?? DecimalMoney.zero,
        overdueReceivableAmount = overdueReceivableAmount ?? DecimalMoney.zero,
        overduePayableAmount = overduePayableAmount ?? DecimalMoney.zero,
        overdueReimbursementAmount =
            overdueReimbursementAmount ?? DecimalMoney.zero;

  factory FinanceOrderSummaryDto.fromJson(Map<String, Object?> json) {
    final String rawCurr =
        json['currencyCode']?.toString().trim().toUpperCase() ?? '';
    return FinanceOrderSummaryDto(
      currencyCode: rawCurr.isEmpty ? 'CNY' : rawCurr,
      receivableAmount: _parseDashMoney(json['receivableAmount']),
      payableAmount: _parseDashMoney(json['payableAmount']),
      reimbursementAmount: _parseDashMoney(json['reimbursementAmount']),
      overdueReceivableAmount: _parseDashMoney(json['overdueReceivableAmount']),
      overduePayableAmount: _parseDashMoney(json['overduePayableAmount']),
      overdueReimbursementAmount:
          _parseDashMoney(json['overdueReimbursementAmount']),
      receivableCount: _parseDashInt(json['receivableCount']) ?? 0,
      payableCount: _parseDashInt(json['payableCount']) ?? 0,
      reimbursementCount: _parseDashInt(json['reimbursementCount']) ?? 0,
      pendingEntryCount: _parseDashInt(json['pendingEntryCount']) ?? 0,
      reviewRequiredCount: _parseDashInt(json['reviewRequiredCount']) ?? 0,
      orphanLegacyBillCount: _parseDashInt(json['orphanLegacyBillCount']) ?? 0,
      asOfDate: json['asOfDate']?.toString().trim() ?? '',
    );
  }

  final String currencyCode;
  final DecimalMoney receivableAmount;
  final DecimalMoney payableAmount;
  final DecimalMoney reimbursementAmount;
  final DecimalMoney overdueReceivableAmount;
  final DecimalMoney overduePayableAmount;
  final DecimalMoney overdueReimbursementAmount;
  final int receivableCount;
  final int payableCount;
  final int reimbursementCount;
  final int pendingEntryCount;
  final int reviewRequiredCount;
  final int orphanLegacyBillCount;
  final String asOfDate;

  bool get hasReconciliationOrOrphanWarning =>
      reviewRequiredCount > 0 || orphanLegacyBillCount > 0;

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

/// 右胶囊「报销/借贷待确认」双基线分级保真等级（对齐《卷 A-02 §4.1》）。
enum OrderPendingBaselineGrade {
  /// `>= 1.8.2` 或 `>= 839f0b2` 已含 `order_ledger_version = 1` 精确过滤。
  exactModernNode,

  /// 旧 `db214a9` 节点经 1 次 `order/v2/page?pageSize=100`（`total <= 100`）累加 `READY` 行精确还原 V2 待确认数。
  exactLegacyBounded100,

  /// 旧 `db214a9` 节点且账本总单数 `total > 100`：标注含历史单据待确认，不作伪精确去重合并。
  degradedLegacyUnversionedOver100,
}

/// 右胶囊「报销/借贷待确认」分级保真裁决结果。
@immutable
class OrderPendingResolutionDto extends Equatable {
  const OrderPendingResolutionDto({
    required this.displayPendingCount,
    required this.grade,
    required this.summary,
    this.legacyTotalOrdersScanned,
  });

  final int displayPendingCount;
  final OrderPendingBaselineGrade grade;
  final FinanceOrderSummaryDto summary;
  final int? legacyTotalOrdersScanned;

  /// 是否具备 100% 精确互斥去重资格。
  bool get supportsExactMutuallyExclusiveSum =>
      grade != OrderPendingBaselineGrade.degradedLegacyUnversionedOver100;

  /// 右胶囊消费级展示标题文案（零工程黑话）。
  String get capsuleTitleZh => switch (grade) {
        OrderPendingBaselineGrade.degradedLegacyUnversionedOver100 =>
          '报销/借贷待确认（含历史单据）',
        OrderPendingBaselineGrade.exactModernNode ||
        OrderPendingBaselineGrade.exactLegacyBounded100 =>
          '报销/借贷待确认',
      };

  String get capsuleTitleEn => switch (grade) {
        OrderPendingBaselineGrade.degradedLegacyUnversionedOver100 =>
          'Pending Claims/Loans (Incl. Legacy)',
        OrderPendingBaselineGrade.exactModernNode ||
        OrderPendingBaselineGrade.exactLegacyBounded100 =>
          'Pending Claims/Loans',
      };

  String capsuleTitleForLocale(String languageCode) =>
      languageCode.toLowerCase().startsWith('en')
          ? capsuleTitleEn
          : capsuleTitleZh;

  @override
  List<Object?> get props => <Object?>[
        displayPendingCount,
        grade,
        summary,
        legacyTotalOrdersScanned,
      ];
}

/// `DashboardCardCatalog` 法定 7 张总览卡片枚举（严格对齐《卷 A-02 §4.4》）。
enum DashboardCardId {
  netWorth('netWorth', '分组净资产主卡', 'Group Net Worth'),
  monthExpense('monthExpense', '本账期支出', 'Period Expense'),
  monthIncome('monthIncome', '本账期收入', 'Period Income'),
  trend('trend', '近期趋势快览', 'Recent Trend'),
  recentBills('recentBills', '近期入账流水', 'Recent Entries'),
  categoryTop('categoryTop', '本账期支出构成', 'Top Expense Categories'),
  quickAdd('quickAdd', '快捷记账入口卡', 'Quick Record Card');

  const DashboardCardId(this.wireId, this.titleZh, this.titleEn);

  final String wireId;
  final String titleZh;
  final String titleEn;

  String titleForLocale(String languageCode) =>
      languageCode.toLowerCase().startsWith('en') ? titleEn : titleZh;

  static DashboardCardId? tryFromWireId(String? raw) {
    if (raw == null) {
      return null;
    }
    final String clean = raw.trim();
    for (final DashboardCardId item in values) {
      if (item.wireId == clean) {
        return item;
      }
    }
    return null;
  }
}

/// 总览 7 卡目录与 `fortune.preferences.dashboard.layout` 幂等归一化布局契约（对齐《卷 A-02 §4.4 & §5.6 #4》）。
@immutable
final class DashboardCardCatalog {
  const DashboardCardCatalog._();

  static const String preferencesKey = LegacyStorageKeys.legacyDashboardLayout;
  static const String v3MirrorPreferencesKey =
      LegacyStorageKeys.v3DashboardLayout;

  /// 法定 7 张卡片默认全序列。
  static const List<DashboardCardId> canonicalOrder = DashboardCardId.values;

  /// 默认收纳于隐藏托盘的卡片集合：`defaultHidden = {'quickAdd'}`。
  static const Set<DashboardCardId> defaultHidden = <DashboardCardId>{
    DashboardCardId.quickAdd,
  };

  static final DashboardLayoutConfig defaultConfig = DashboardLayoutConfig(
    order: canonicalOrder,
    hidden: defaultHidden,
  );
}

/// 总览 7 卡布局持久化配置模型（JSON 格式：`{"order":[...],"hidden":[...]}`）。
@immutable
class DashboardLayoutConfig extends Equatable {
  DashboardLayoutConfig({
    required Iterable<DashboardCardId> order,
    required Iterable<DashboardCardId> hidden,
  })  : order = List<DashboardCardId>.unmodifiable(_normalizeOrder(order)),
        hidden = Set<DashboardCardId>.unmodifiable(hidden);

  factory DashboardLayoutConfig.fromJsonString(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) {
      return DashboardCardCatalog.defaultConfig;
    }
    try {
      final Object? decoded = jsonDecode(rawJson.trim());
      if (decoded is! Map) {
        return DashboardCardCatalog.defaultConfig;
      }
      final Object? rawOrder = decoded['order'];
      final Object? rawHidden = decoded['hidden'];

      final List<DashboardCardId> parsedOrder = <DashboardCardId>[];
      if (rawOrder is Iterable) {
        for (final Object? entry in rawOrder) {
          final DashboardCardId? id =
              DashboardCardId.tryFromWireId(entry?.toString());
          if (id != null && !parsedOrder.contains(id)) {
            parsedOrder.add(id);
          }
        }
      }

      final Set<DashboardCardId> parsedHidden = <DashboardCardId>{};
      if (rawHidden is Iterable) {
        for (final Object? entry in rawHidden) {
          final DashboardCardId? id =
              DashboardCardId.tryFromWireId(entry?.toString());
          if (id != null) {
            parsedHidden.add(id);
          }
        }
      } else if (rawOrder == null) {
        return DashboardCardCatalog.defaultConfig;
      }

      return DashboardLayoutConfig(
        order: parsedOrder,
        hidden: parsedHidden,
      );
    } on FormatException {
      return DashboardCardCatalog.defaultConfig;
    }
  }

  final List<DashboardCardId> order;
  final Set<DashboardCardId> hidden;

  List<DashboardCardId> get visibleCards => order
      .where((DashboardCardId id) => !hidden.contains(id))
      .toList(growable: false);

  List<DashboardCardId> get hiddenCards => order
      .where((DashboardCardId id) => hidden.contains(id))
      .toList(growable: false);

  bool isCardVisible(DashboardCardId id) => !hidden.contains(id);

  DashboardLayoutConfig reorderVisibleCards(
    int oldVisibleIndex,
    int newVisibleIndex,
  ) {
    final List<DashboardCardId> vis = List<DashboardCardId>.of(visibleCards);
    if (oldVisibleIndex < 0 ||
        oldVisibleIndex >= vis.length ||
        vis.length <= 1) {
      return this;
    }
    final int adjustedNew = newVisibleIndex.clamp(0, vis.length - 1);
    if (adjustedNew == oldVisibleIndex) {
      return this;
    }
    final DashboardCardId moved = vis.removeAt(oldVisibleIndex);
    vis.insert(adjustedNew, moved);
    return _rebuildPreservingHiddenSlots(vis);
  }

  DashboardLayoutConfig moveVisibleCardUp(DashboardCardId cardId) {
    final List<DashboardCardId> vis = List<DashboardCardId>.of(visibleCards);
    final int idx = vis.indexOf(cardId);
    if (idx <= 0) {
      return this;
    }
    final DashboardCardId tmp = vis[idx - 1];
    vis[idx - 1] = vis[idx];
    vis[idx] = tmp;
    return _rebuildPreservingHiddenSlots(vis);
  }

  DashboardLayoutConfig moveVisibleCardDown(DashboardCardId cardId) {
    final List<DashboardCardId> vis = List<DashboardCardId>.of(visibleCards);
    final int idx = vis.indexOf(cardId);
    if (idx < 0 || idx >= vis.length - 1) {
      return this;
    }
    final DashboardCardId tmp = vis[idx + 1];
    vis[idx + 1] = vis[idx];
    vis[idx] = tmp;
    return _rebuildPreservingHiddenSlots(vis);
  }

  DashboardLayoutConfig hideCard(DashboardCardId cardId) {
    if (hidden.contains(cardId) || visibleCards.length <= 1) {
      return this;
    }
    return DashboardLayoutConfig(
      order: order,
      hidden: <DashboardCardId>{...hidden, cardId},
    );
  }

  DashboardLayoutConfig restoreHiddenCard(DashboardCardId cardId) {
    if (!hidden.contains(cardId)) {
      return this;
    }
    final Set<DashboardCardId> nextHidden = Set<DashboardCardId>.of(hidden)
      ..remove(cardId);
    return DashboardLayoutConfig(
      order: order,
      hidden: nextHidden,
    );
  }

  String toJsonString() {
    final List<String> orderedIds =
        order.map((DashboardCardId c) => c.wireId).toList(growable: false);
    final List<String> hiddenIds = order
        .where((DashboardCardId c) => hidden.contains(c))
        .map((DashboardCardId c) => c.wireId)
        .toList(growable: false);
    return jsonEncode(<String, Object?>{
      'order': orderedIds,
      'hidden': hiddenIds,
    });
  }

  DashboardLayoutConfig _rebuildPreservingHiddenSlots(
    List<DashboardCardId> reorderedVisible,
  ) {
    final List<DashboardCardId> rebuilt = <DashboardCardId>[];
    int visCursor = 0;
    for (final DashboardCardId slot in order) {
      if (hidden.contains(slot)) {
        rebuilt.add(slot);
      } else {
        rebuilt.add(reorderedVisible[visCursor]);
        visCursor += 1;
      }
    }
    return DashboardLayoutConfig(order: rebuilt, hidden: hidden);
  }

  static List<DashboardCardId> _normalizeOrder(
    Iterable<DashboardCardId> candidate,
  ) {
    final List<DashboardCardId> out = <DashboardCardId>[];
    for (final DashboardCardId id in candidate) {
      if (!out.contains(id)) {
        out.add(id);
      }
    }
    for (final DashboardCardId canonical
        in DashboardCardCatalog.canonicalOrder) {
      if (!out.contains(canonical)) {
        out.add(canonical);
      }
    }
    return out;
  }

  @override
  List<Object?> get props => <Object?>[order, hidden];
}

/// 总览偏好持久化仓储（双向绑定 `fortune.preferences.dashboard.layout` 与 `billing.monthStartDay`）。
class DashboardPreferencesStore {
  DashboardPreferencesStore({LegacyPreferencesDriver? preferencesDriver})
      : _driver = preferencesDriver ?? InMemoryLegacyPreferencesDriver();

  final LegacyPreferencesDriver _driver;

  Future<DashboardLayoutConfig> readLayoutConfig() async {
    final String? primaryRaw =
        await _driver.readString(DashboardCardCatalog.preferencesKey);
    if (primaryRaw != null && primaryRaw.trim().isNotEmpty) {
      return DashboardLayoutConfig.fromJsonString(primaryRaw);
    }
    final String? mirrorRaw =
        await _driver.readString(DashboardCardCatalog.v3MirrorPreferencesKey);
    if (mirrorRaw != null && mirrorRaw.trim().isNotEmpty) {
      return DashboardLayoutConfig.fromJsonString(mirrorRaw);
    }
    return DashboardCardCatalog.defaultConfig;
  }

  Future<void> writeLayoutConfig(DashboardLayoutConfig config) async {
    final String encoded = config.toJsonString();
    await _driver.writeString(DashboardCardCatalog.preferencesKey, encoded);
    await _driver.writeString(
      DashboardCardCatalog.v3MirrorPreferencesKey,
      encoded,
    );
  }

  Future<int> readBillingMonthStartDay() async {
    for (final String key in <String>[
      LegacyStorageKeys.calendarMonthStartDayAlias,
      LegacyStorageKeys.legacyBillingMonthStartDay,
      LegacyStorageKeys.v3BillingMonthStartDay,
    ]) {
      final int? directInt = await _driver.readInt(key);
      if (directInt != null) {
        return directInt.clamp(1, 31);
      }
      final String? rawStr = await _driver.readString(key);
      if (rawStr != null) {
        final int? parsed = int.tryParse(rawStr.trim());
        if (parsed != null) {
          return parsed.clamp(1, 31);
        }
      }
    }
    return 1;
  }

  Future<void> writeBillingMonthStartDay(int day) async {
    final int clamped = day.clamp(1, 31);
    await _driver.writeInt(
      LegacyStorageKeys.calendarMonthStartDayAlias,
      clamped,
    );
    await _driver.writeInt(
      LegacyStorageKeys.legacyBillingMonthStartDay,
      clamped,
    );
    await _driver.writeInt(
      LegacyStorageKeys.v3BillingMonthStartDay,
      clamped,
    );
  }
}

/// 总览工作台三接口并行互斥聚合与卡片数据 API 服务（严格对齐《卷 C-01》UML 图 7B 与《卷 A-02 §4.1》）。
class DashboardApiService {
  DashboardApiService({
    required FortuneApiClient? Function() apiClientProvider,
  }) : _apiClientProvider = apiClientProvider;

  final FortuneApiClient? Function() _apiClientProvider;

  static const int legacyOrderBoundedPageSize = 100;

  bool get hasConnectedClient => _apiClientProvider() != null;

  FortuneApiClient _requireClient() {
    final FortuneApiClient? client = _apiClientProvider();
    if (client == null) {
      throw const UnauthenticatedSessionException('当前尚未连接受认证 HTTPS 节点');
    }
    return client;
  }

  Future<DashboardOverviewDto> fetchDashboardOverview({
    required int bookId,
    int? groupId,
    required CustomBillingPeriodWindow periodWindow,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveBookId(bookId);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/dashboard',
      queryParameters: periodWindow.toDashboardQueryParameters(
        bookId: bookId,
        groupId: groupId,
      ),
    );
    _ensureOk(resp, '读取总览看板失败');
    final Map<String, Object?>? map = _asDashMap(resp.data);
    return map == null
        ? DashboardOverviewDto()
        : DashboardOverviewDto.fromJson(map);
  }

  Future<int> fetchNormalUnconfirmedBillCount({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveBookId(bookId);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/bill/getPage',
      queryParameters: <String, Object?>{
        'bookId': bookId,
        'confirm': false,
        'recycleBin': false,
        'pageNum': 1,
        'pageSize': 1,
      },
    );
    _ensureOk(resp, '读取待确认流水笔数失败');
    final Map<String, Object?>? map = _asDashMap(resp.data);
    if (map == null) {
      return 0;
    }
    final BillPageResultDto page = BillPageResultDto.fromJson(map);
    return page.total;
  }

  Future<OrderPendingResolutionDto> fetchOrderSummaryWithBaselineFidelity({
    required int bookId,
    required ServerNodeBaselineInfo nodeBaseline,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveBookId(bookId);
    final FortuneApiClient client = _requireClient();

    final FortuneApiResponse<Object?> summaryResp = await client.getJson(
      '/fortune/finance/order/v2/$bookId/summary',
    );
    _ensureOk(summaryResp, '读取报销借贷单据汇总失败');
    final Map<String, Object?>? summaryMap = _asDashMap(summaryResp.data);
    final FinanceOrderSummaryDto summary = summaryMap == null
        ? FinanceOrderSummaryDto()
        : FinanceOrderSummaryDto.fromJson(summaryMap);

    if (nodeBaseline.supportsOrderV2SummaryExactLedgerFilter ||
        summary.pendingEntryCount <= 0) {
      return OrderPendingResolutionDto(
        displayPendingCount: summary.pendingEntryCount,
        grade: OrderPendingBaselineGrade.exactModernNode,
        summary: summary,
      );
    }

    final FortuneApiResponse<Object?> pageResp = await client.getJson(
      '/fortune/finance/order/v2/page',
      queryParameters: <String, Object?>{
        'bookId': bookId,
        'pageNum': 1,
        'pageSize': legacyOrderBoundedPageSize,
      },
    );
    _ensureOk(pageResp, '有界读取单据分页核验待确认数失败');
    final Map<String, Object?>? pageMap = _asDashMap(pageResp.data);
    if (pageMap == null) {
      return OrderPendingResolutionDto(
        displayPendingCount: summary.pendingEntryCount,
        grade: OrderPendingBaselineGrade.degradedLegacyUnversionedOver100,
        summary: summary,
      );
    }

    final Object? rawRows =
        pageMap['rows'] ?? pageMap['records'] ?? pageMap['list'];
    final List<Map<String, Object?>> rows = <Map<String, Object?>>[];
    if (rawRows is Iterable) {
      for (final Object? r in rawRows) {
        final Map<String, Object?>? m = _asDashMap(r);
        if (m != null) {
          rows.add(m);
        }
      }
    }
    final int totalOrders =
        _parseDashInt(pageMap['total'] ?? pageMap['count']) ?? rows.length;

    if (totalOrders <= legacyOrderBoundedPageSize) {
      int exactReadySum = 0;
      for (final Map<String, Object?> row in rows) {
        final String reconStatus =
            row['reconciliationStatus']?.toString().trim().toUpperCase() ?? '';
        if (reconStatus == 'READY') {
          exactReadySum += _parseDashInt(row['pendingEntryCount']) ?? 0;
        }
      }
      return OrderPendingResolutionDto(
        displayPendingCount: exactReadySum,
        grade: OrderPendingBaselineGrade.exactLegacyBounded100,
        summary: summary,
        legacyTotalOrdersScanned: totalOrders,
      );
    }

    return OrderPendingResolutionDto(
      displayPendingCount: summary.pendingEntryCount,
      grade: OrderPendingBaselineGrade.degradedLegacyUnversionedOver100,
      summary: summary,
      legacyTotalOrdersScanned: totalOrders,
    );
  }

  Future<List<FortuneBillDto>> fetchRecentFiveBills({
    required int bookId,
    required String baseCurrency,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveBookId(bookId);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/bill/getPage',
      queryParameters: <String, Object?>{
        'bookId': bookId,
        'recycleBin': false,
        'pageNum': 1,
        'pageSize': 5,
        'orderColumn': BillSortColumn.tradeTime.wireName,
        'orderDirection': BillSortDirection.descending.wireName,
      },
    );
    _ensureOk(resp, '读取近期入账流水失败');
    final Map<String, Object?>? map = _asDashMap(resp.data);
    if (map == null) {
      return const <FortuneBillDto>[];
    }
    return BillPageResultDto.fromJson(
      map,
      fallbackCurrencyCode: baseCurrency,
    ).rows;
  }

  Future<List<DashboardCategoryShareDto>> fetchPeriodCategoryExpenseTop({
    required int bookId,
    required CustomBillingPeriodWindow periodWindow,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveBookId(bookId);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getCategoryExpense',
      queryParameters: <String, Object?>{
        'bookId': bookId,
        'startDate': periodWindow.startDate,
        'endDate': periodWindow.endDate,
      },
    );
    _ensureOk(resp, '读取本账期支出分类构成失败');
    final Object? data = resp.data;
    if (data is! Iterable) {
      return const <DashboardCategoryShareDto>[];
    }
    final List<DashboardCategoryShareDto> shares =
        <DashboardCategoryShareDto>[];
    for (final Object? item in data) {
      final Map<String, Object?>? m = _asDashMap(item);
      if (m != null) {
        shares.add(DashboardCategoryShareDto.fromJson(m));
      }
    }
    return shares;
  }

  Future<IncludePolicySnapshotDto> fetchIncludePolicySnapshot() async {
    final FortuneApiClient client = _requireClient();
    final List<FortuneApiResponse<Object?>> responses =
        await Future.wait<FortuneApiResponse<Object?>>(
      <Future<FortuneApiResponse<Object?>>>[
        client.getJson('/fortune/include/getIncludePolicy'),
        client.getJson('/fortune/include/getDisplayConfig'),
      ],
    );
    _ensureOk(responses[0], '读取统计口径失败');
    _ensureOk(responses[1], '读取默认显示配置失败');
    final Map<String, Object?> policyMap =
        _asDashMap(responses[0].data) ?? const <String, Object?>{};
    return IncludePolicySnapshotDto.fromWireResponses(
      policyJson: policyMap,
      displayConfigData: responses[1].data,
    );
  }

  static void _requirePositiveBookId(int bookId) {
    if (bookId <= 0) {
      throw const ValidationFailure('账本 ID 必须为正整数');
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
}

Map<String, Object?>? _asDashMap(Object? raw) {
  if (raw is Map) {
    return raw.map(
      (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
    );
  }
  return null;
}

DecimalMoney _parseDashMoney(Object? raw) {
  if (raw == null) {
    return DecimalMoney.zero;
  }
  return DecimalMoney.tryParse(raw.toString()) ?? DecimalMoney.zero;
}

Decimal? _parseOptionalDecimal(Object? raw) {
  if (raw == null) {
    return null;
  }
  final String text = raw.toString().trim();
  if (text.isEmpty) {
    return null;
  }
  return Decimal.tryParse(text);
}

int? _parseDashInt(Object? raw) {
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

bool _parseDashBool(Object? raw, {required bool fallback}) {
  if (raw == null) {
    return fallback;
  }
  if (raw is bool) {
    return raw;
  }
  if (raw is num) {
    return raw != 0;
  }
  final String s = raw.toString().trim().toLowerCase();
  if (s == 'true' || s == '1') {
    return true;
  }
  if (s == 'false' || s == '0') {
    return false;
  }
  return fallback;
}

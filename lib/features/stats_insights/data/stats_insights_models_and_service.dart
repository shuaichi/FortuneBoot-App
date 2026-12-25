import 'dart:typed_data';

import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:meta/meta.dart';

/// 通用饼图切片 DTO（对齐服务端 `FortunePieVo(name, value, percent)`）。
@immutable
class FortunePieItemDto extends Equatable {
  FortunePieItemDto({
    required this.name,
    DecimalMoney? value,
    Decimal? percent,
    this.entityId,
  })  : value = value ?? DecimalMoney.zero,
        percent = percent ?? Decimal.zero;

  factory FortunePieItemDto.fromJson(Map<String, Object?> json) {
    return FortunePieItemDto(
      name: _str(json['name'], fallback: '未命名'),
      value: _money(json['value']),
      percent: _decimal(json['percent']),
      entityId: _optInt(json['id'] ?? json['categoryId'] ?? json['payeeId']),
    );
  }

  final String name;
  final DecimalMoney value;
  final Decimal percent;
  final int? entityId;

  @override
  List<Object?> get props => <Object?>[name, value, percent, entityId];
}

/// 通用柱状排行项 DTO（对齐服务端 `FortuneBarVo(name, value)`）。
@immutable
class FortuneBarItemDto extends Equatable {
  FortuneBarItemDto({
    required this.name,
    DecimalMoney? value,
    this.entityId,
  }) : value = value ?? DecimalMoney.zero;

  factory FortuneBarItemDto.fromJson(Map<String, Object?> json) {
    return FortuneBarItemDto(
      name: _str(json['name'], fallback: '未命名'),
      value: _money(json['value']),
      entityId: _optInt(
        json['id'] ?? json['tagId'] ?? json['memberId'] ?? json['billId'],
      ),
    );
  }

  final String name;
  final DecimalMoney value;
  final int? entityId;

  @override
  List<Object?> get props => <Object?>[name, value, entityId];
}

/// 通用折线趋势序列点 DTO（对齐服务端 `FortuneLineVo(name, value)`）。
@immutable
class FortuneLinePointDto extends Equatable {
  FortuneLinePointDto({
    required this.name,
    DecimalMoney? value,
  }) : value = value ?? DecimalMoney.zero;

  factory FortuneLinePointDto.fromJson(Map<String, Object?> json) {
    return FortuneLinePointDto(
      name: _str(json['name']),
      value: _money(json['value']),
    );
  }

  final String name;
  final DecimalMoney value;

  @override
  List<Object?> get props => <Object?>[name, value];
}

/// `#1 GET /fortune/include/getBillStatistics` 响应 DTO（对齐 `BillStatisticsVo(income, expense, surplus)`）。
@immutable
class InsightsBillStatisticsDto extends Equatable {
  InsightsBillStatisticsDto({
    DecimalMoney? income,
    DecimalMoney? expense,
    DecimalMoney? surplus,
  })  : income = income ?? DecimalMoney.zero,
        expense = expense ?? DecimalMoney.zero,
        surplus = surplus ?? ((income ?? DecimalMoney.zero) - (expense ?? DecimalMoney.zero));

  factory InsightsBillStatisticsDto.fromJson(Map<String, Object?> json) {
    final DecimalMoney inc = _money(json['income']);
    final DecimalMoney exp = _money(json['expense']);
    final DecimalMoney sur =
        json['surplus'] != null ? _money(json['surplus']) : (inc - exp);
    return InsightsBillStatisticsDto(
      income: inc,
      expense: exp,
      surplus: sur,
    );
  }

  final DecimalMoney income;
  final DecimalMoney expense;
  final DecimalMoney surplus;

  /// 当期结余率 `(income - expense) / income * 100`（`income <= 0` 时返回 `null`）。
  Decimal? get savingsRatePercent {
    if (!income.isPositive) {
      return null;
    }
    return ((surplus.value * Decimal.fromInt(100)) / income.value)
        .toDecimal(scaleOnInfinitePrecision: 4);
  }

  @override
  List<Object?> get props => <Object?>[income, expense, surplus];
}

/// `#10 GET /fortune/include/dashboard` 聚合看板快照 DTO（对齐服务端 `DashboardVo`）。
@immutable
class InsightsDashboardSnapshotDto extends Equatable {
  InsightsDashboardSnapshotDto({
    DecimalMoney? totalAssets,
    DecimalMoney? totalLiabilities,
    DecimalMoney? netAssets,
    DecimalMoney? income,
    DecimalMoney? expense,
    List<FortuneLinePointDto> incomeTrends = const <FortuneLinePointDto>[],
    List<FortuneLinePointDto> expenseTrends = const <FortuneLinePointDto>[],
    List<FortunePieItemDto> categoryExpense = const <FortunePieItemDto>[],
    List<FortunePieItemDto> assetsPie = const <FortunePieItemDto>[],
    List<FortunePieItemDto> liabilitiesPie = const <FortunePieItemDto>[],
  })  : totalAssets = totalAssets ?? DecimalMoney.zero,
        totalLiabilities = totalLiabilities ?? DecimalMoney.zero,
        netAssets = netAssets ?? DecimalMoney.zero,
        income = income ?? DecimalMoney.zero,
        expense = expense ?? DecimalMoney.zero,
        incomeTrends = List<FortuneLinePointDto>.unmodifiable(incomeTrends),
        expenseTrends = List<FortuneLinePointDto>.unmodifiable(expenseTrends),
        categoryExpense = List<FortunePieItemDto>.unmodifiable(categoryExpense),
        assetsPie = List<FortunePieItemDto>.unmodifiable(assetsPie),
        liabilitiesPie = List<FortunePieItemDto>.unmodifiable(liabilitiesPie);

  factory InsightsDashboardSnapshotDto.fromJson(Map<String, Object?> json) {
    final Map<String, Object?>? al = _asMap(json['assetsLiabilities']);
    final Map<String, Object?>? bs = _asMap(json['billStatistics']);
    return InsightsDashboardSnapshotDto(
      totalAssets: _money(al?['totalAssets'] ?? json['totalAssets']),
      totalLiabilities:
          _money(al?['totalLiabilities'] ?? json['totalLiabilities']),
      netAssets: _money(al?['netAssets'] ?? json['netAssets']),
      income: _money(bs?['income'] ?? json['income']),
      expense: _money(bs?['expense'] ?? json['expense']),
      incomeTrends:
          _decodeList(json['incomeTrends'], FortuneLinePointDto.fromJson),
      expenseTrends:
          _decodeList(json['expenseTrends'], FortuneLinePointDto.fromJson),
      categoryExpense:
          _decodeList(json['categoryExpense'], FortunePieItemDto.fromJson),
      assetsPie: _decodeList(
        json['totalAssetsPie'] ?? json['assetsPie'],
        FortunePieItemDto.fromJson,
      ),
      liabilitiesPie: _decodeList(
        json['totalLiabilitiesPie'] ?? json['liabilitiesPie'],
        FortunePieItemDto.fromJson,
      ),
    );
  }

  final DecimalMoney totalAssets;
  final DecimalMoney totalLiabilities;
  final DecimalMoney netAssets;
  final DecimalMoney income;
  final DecimalMoney expense;
  final List<FortuneLinePointDto> incomeTrends;
  final List<FortuneLinePointDto> expenseTrends;
  final List<FortunePieItemDto> categoryExpense;
  final List<FortunePieItemDto> assetsPie;
  final List<FortunePieItemDto> liabilitiesPie;

  @override
  List<Object?> get props => <Object?>[
        totalAssets,
        totalLiabilities,
        netAssets,
        income,
        expense,
        incomeTrends,
        expenseTrends,
        categoryExpense,
        assetsPie,
        liabilitiesPie,
      ];
}

/// `#13 GET /fortune/include/{bookId}/getLoanOverview` 应收往来排行项（对齐 `LoanDetailVo`）。
@immutable
class LoanDetailItemDto extends Equatable {
  LoanDetailItemDto({
    required this.payeeName,
    DecimalMoney? amount,
    this.lastTradeTime = '',
  }) : amount = amount ?? DecimalMoney.zero;

  factory LoanDetailItemDto.fromJson(Map<String, Object?> json) {
    return LoanDetailItemDto(
      payeeName: _str(json['payeeName'], fallback: '未指定往来方'),
      amount: _money(json['amount']),
      lastTradeTime: _str(json['lastTradeTime']),
    );
  }

  final String payeeName;
  final DecimalMoney amount;
  final String lastTradeTime;

  @override
  List<Object?> get props => <Object?>[payeeName, amount, lastTradeTime];
}

/// `#13 GET /fortune/include/{bookId}/getLoanOverview` 借贷总览响应 DTO（对齐 `LoanOverviewVo`）。
@immutable
class LoanOverviewDto extends Equatable {
  LoanOverviewDto({
    DecimalMoney? totalReceivable,
    DecimalMoney? totalPayable,
    this.receivableCount = 0,
    this.payableCount = 0,
    List<LoanDetailItemDto> topReceivables = const <LoanDetailItemDto>[],
    this.reviewRequiredCount = 0,
    this.orphanLegacyBillCount = 0,
  })  : totalReceivable = totalReceivable ?? DecimalMoney.zero,
        totalPayable = totalPayable ?? DecimalMoney.zero,
        topReceivables = List<LoanDetailItemDto>.unmodifiable(topReceivables);

  factory LoanOverviewDto.fromJson(Map<String, Object?> json) {
    return LoanOverviewDto(
      totalReceivable: _money(json['totalReceivable']),
      totalPayable: _money(json['totalPayable']),
      receivableCount: _optInt(json['receivableCount']) ?? 0,
      payableCount: _optInt(json['payableCount']) ?? 0,
      topReceivables:
          _decodeList(json['topReceivables'], LoanDetailItemDto.fromJson),
      reviewRequiredCount: _optInt(json['reviewRequiredCount']) ?? 0,
      orphanLegacyBillCount: _optInt(json['orphanLegacyBillCount']) ?? 0,
    );
  }

  final DecimalMoney totalReceivable;
  final DecimalMoney totalPayable;
  final int receivableCount;
  final int payableCount;
  final List<LoanDetailItemDto> topReceivables;
  final int reviewRequiredCount;
  final int orphanLegacyBillCount;

  bool get hasGovernanceAlerts =>
      reviewRequiredCount > 0 || orphanLegacyBillCount > 0;

  @override
  List<Object?> get props => <Object?>[
        totalReceivable,
        totalPayable,
        receivableCount,
        payableCount,
        topReceivables,
        reviewRequiredCount,
        orphanLegacyBillCount,
      ];
}

/// `#14 GET /fortune/include/getBillCompare` 多期间同比/环比收支对比项（对齐 `BillCompareVo(name, income, expense)`）。
@immutable
class BillCompareItemDto extends Equatable {
  BillCompareItemDto({
    required this.name,
    DecimalMoney? income,
    DecimalMoney? expense,
  })  : income = income ?? DecimalMoney.zero,
        expense = expense ?? DecimalMoney.zero;

  factory BillCompareItemDto.fromJson(Map<String, Object?> json) {
    return BillCompareItemDto(
      name: _str(json['name']),
      income: _money(json['income']),
      expense: _money(json['expense']),
    );
  }

  final String name;
  final DecimalMoney income;
  final DecimalMoney expense;

  DecimalMoney get surplus => income - expense;

  @override
  List<Object?> get props => <Object?>[name, income, expense];
}

/// `#15 GET /fortune/include/getIncomeExpenseCalendar` 收支日历单时段汇总项（对齐 `IncomeExpenseCalendarItemVo`）。
@immutable
class IncomeExpenseCalendarItemDto extends Equatable {
  IncomeExpenseCalendarItemDto({
    required this.period,
    DecimalMoney? income,
    DecimalMoney? expense,
    this.incomeCount = 0,
    this.expenseCount = 0,
  })  : income = income ?? DecimalMoney.zero,
        expense = expense ?? DecimalMoney.zero;

  factory IncomeExpenseCalendarItemDto.fromJson(Map<String, Object?> json) {
    return IncomeExpenseCalendarItemDto(
      period: _str(json['period'] ?? json['date']),
      income: _money(json['income']),
      expense: _money(json['expense']),
      incomeCount: _optInt(json['incomeCount']) ?? 0,
      expenseCount: _optInt(json['expenseCount']) ?? 0,
    );
  }

  final String period;
  final DecimalMoney income;
  final DecimalMoney expense;
  final int incomeCount;
  final int expenseCount;

  DecimalMoney get surplus => income - expense;

  @override
  List<Object?> get props => <Object?>[
        period,
        income,
        expense,
        incomeCount,
        expenseCount,
      ];
}

/// `#15 GET /fortune/include/getIncomeExpenseCalendar` 响应信封（对齐 `IncomeExpenseCalendarVo`）。
@immutable
class IncomeExpenseCalendarDto extends Equatable {
  IncomeExpenseCalendarDto({
    required this.granularity,
    this.startDate = '',
    this.endDate = '',
    List<IncomeExpenseCalendarItemDto> items =
        const <IncomeExpenseCalendarItemDto>[],
  }) : items = List<IncomeExpenseCalendarItemDto>.unmodifiable(items);

  factory IncomeExpenseCalendarDto.fromJson(
    Map<String, Object?> json, {
    required int fallbackGranularity,
  }) {
    return IncomeExpenseCalendarDto(
      granularity: _optInt(json['granularity']) ?? fallbackGranularity,
      startDate: _str(json['startDate']),
      endDate: _str(json['endDate']),
      items: _decodeList(
        json['items'] ?? json['list'],
        IncomeExpenseCalendarItemDto.fromJson,
      ),
    );
  }

  final int granularity;
  final String startDate;
  final String endDate;
  final List<IncomeExpenseCalendarItemDto> items;

  @override
  List<Object?> get props => <Object?>[granularity, startDate, endDate, items];
}

/// `#17 GET /fortune/include/getCalendarHeatmap` 单日热力点 DTO（对齐 `HeatmapVo(date, amount, count)`）。
@immutable
class HeatmapDayDto extends Equatable {
  HeatmapDayDto({
    required this.date,
    DecimalMoney? amount,
    this.count = 0,
  }) : amount = amount ?? DecimalMoney.zero;

  factory HeatmapDayDto.fromJson(Map<String, Object?> json) {
    return HeatmapDayDto(
      date: _str(json['date']),
      amount: _money(json['amount']),
      count: _optInt(json['count']) ?? 0,
    );
  }

  final String date;
  final DecimalMoney amount;
  final int count;

  @override
  List<Object?> get props => <Object?>[date, amount, count];
}

/// `#18 GET /fortune/include/getAccountInclude` 账户维度收支贡献项（对齐 `AccountIncludeVo`）。
@immutable
class AccountIncludeItemDto extends Equatable {
  AccountIncludeItemDto({
    required this.accountId,
    required this.accountName,
    this.accountType = 1,
    DecimalMoney? amount,
    Decimal? percent,
  })  : amount = amount ?? DecimalMoney.zero,
        percent = percent ?? Decimal.zero;

  factory AccountIncludeItemDto.fromJson(Map<String, Object?> json) {
    return AccountIncludeItemDto(
      accountId: _optInt(json['accountId']) ?? 0,
      accountName: _str(json['accountName'], fallback: '未知账户'),
      accountType: _optInt(json['accountType']) ?? 1,
      amount: _money(json['amount']),
      percent: _decimal(json['percent']),
    );
  }

  final int accountId;
  final String accountName;
  final int accountType;
  final DecimalMoney amount;
  final Decimal percent;

  @override
  List<Object?> get props =>
      <Object?>[accountId, accountName, accountType, amount, percent];
}

/// `#19 GET /fortune/include/getBillTypeDistribution` 账单类型分布项（对齐 `BillTypeDistributionVo`）。
@immutable
class BillTypeDistributionItemDto extends Equatable {
  BillTypeDistributionItemDto({
    required this.billType,
    required this.name,
    DecimalMoney? value,
    Decimal? percent,
  })  : value = value ?? DecimalMoney.zero,
        percent = percent ?? Decimal.zero;

  factory BillTypeDistributionItemDto.fromJson(Map<String, Object?> json) {
    final int bt = _optInt(json['billType']) ?? 1;
    final String fallbackLabel =
        BillTypeCapability.registry[bt]?.labelZh ?? '类型 $bt';
    return BillTypeDistributionItemDto(
      billType: bt,
      name: _str(json['name'], fallback: fallbackLabel),
      value: _money(json['value']),
      percent: _decimal(json['percent']),
    );
  }

  final int billType;
  final String name;
  final DecimalMoney value;
  final Decimal percent;

  @override
  List<Object?> get props => <Object?>[billType, name, value, percent];
}

/// `#20 GET /fortune/include/{bookId}/getFinanceProfit` 理财收益专项统计项（对齐 `FinanceProfitVo`，按单据 `submitTime` 聚合）。
@immutable
class FinanceProfitItemDto extends Equatable {
  FinanceProfitItemDto({
    required this.orderId,
    required this.title,
    DecimalMoney? outAmount,
    DecimalMoney? inAmount,
    DecimalMoney? profit,
    Decimal? profitRate,
  })  : outAmount = outAmount ?? DecimalMoney.zero,
        inAmount = inAmount ?? DecimalMoney.zero,
        profit = profit ?? DecimalMoney.zero,
        profitRate = profitRate ?? Decimal.zero;

  factory FinanceProfitItemDto.fromJson(Map<String, Object?> json) {
    return FinanceProfitItemDto(
      orderId: _optInt(json['orderId']) ?? 0,
      title: _str(json['title'], fallback: '理财记录'),
      outAmount: _money(json['outAmount']),
      inAmount: _money(json['inAmount']),
      profit: _money(json['profit']),
      profitRate: _decimal(json['profitRate']),
    );
  }

  final int orderId;
  final String title;
  final DecimalMoney outAmount;
  final DecimalMoney inAmount;
  final DecimalMoney profit;
  final Decimal profitRate;

  @override
  List<Object?> get props =>
      <Object?>[orderId, title, outAmount, inAmount, profit, profitRate];
}

/// `#21 GET /fortune/include/exportReport` 多 Sheet 报表二进制导出结果。
@immutable
class ReportExportBinaryDto extends Equatable {
  const ReportExportBinaryDto({
    required this.bytes,
    required this.fileName,
    required this.contentType,
  });

  final Uint8List bytes;
  final String fileName;
  final String contentType;

  @override
  List<Object?> get props => <Object?>[bytes.length, fileName, contentType];
}

/// `#24 GET /fortune/include/{groupId}/getFortuneAssetsLiabilities` 资产负债净值总览 DTO（对齐 `FortuneAssetsLiabilitiesVo`）。
@immutable
class InsightsAssetsLiabilitiesDto extends Equatable {
  InsightsAssetsLiabilitiesDto({
    DecimalMoney? totalAssets,
    DecimalMoney? totalLiabilities,
    DecimalMoney? netAssets,
  })  : totalAssets = totalAssets ?? DecimalMoney.zero,
        totalLiabilities = totalLiabilities ?? DecimalMoney.zero,
        netAssets = netAssets ?? DecimalMoney.zero;

  factory InsightsAssetsLiabilitiesDto.fromJson(Map<String, Object?> json) {
    return InsightsAssetsLiabilitiesDto(
      totalAssets: _money(json['totalAssets']),
      totalLiabilities: _money(json['totalLiabilities']),
      netAssets: _money(json['netAssets']),
    );
  }

  final DecimalMoney totalAssets;
  final DecimalMoney totalLiabilities;
  final DecimalMoney netAssets;

  @override
  List<Object?> get props =>
      <Object?>[totalAssets, totalLiabilities, netAssets];
}

/// `#25 GET /fortune/include/{groupId}/getAssetsByAccountType` 四类账户资产负债结构项（对齐 `AccountTypeAssetsVo`）。
@immutable
class AccountTypeAssetsItemDto extends Equatable {
  AccountTypeAssetsItemDto({
    required this.accountType,
    required this.accountTypeName,
    DecimalMoney? assets,
    DecimalMoney? liabilities,
    this.accountCount = 0,
  })  : assets = assets ?? DecimalMoney.zero,
        liabilities = liabilities ?? DecimalMoney.zero;

  factory AccountTypeAssetsItemDto.fromJson(Map<String, Object?> json) {
    final int type = _optInt(json['accountType']) ?? 1;
    final String fallbackName = switch (type) {
      1 => '活期账户',
      2 => '信用账户',
      3 => '资产账户',
      4 => '贷款账户',
      _ => '账户类型 $type',
    };
    return AccountTypeAssetsItemDto(
      accountType: type,
      accountTypeName: _str(json['accountTypeName'], fallback: fallbackName),
      assets: _money(json['assets']),
      liabilities: _money(json['liabilities']),
      accountCount: _optInt(json['accountCount']) ?? 0,
    );
  }

  final int accountType;
  final String accountTypeName;
  final DecimalMoney assets;
  final DecimalMoney liabilities;
  final int accountCount;

  @override
  List<Object?> get props => <Object?>[
        accountType,
        accountTypeName,
        assets,
        liabilities,
        accountCount,
      ];
}

/// `#26 GET /fortune/include/{groupId}/getCreditCardOverview` 信用卡额度与使用率概览项（对齐 `CreditCardVo`）。
@immutable
class CreditCardOverviewItemDto extends Equatable {
  CreditCardOverviewItemDto({
    required this.accountId,
    required this.accountName,
    this.icon = '',
    DecimalMoney? creditLimit,
    DecimalMoney? usedAmount,
    DecimalMoney? available,
    Decimal? usageRate,
  })  : creditLimit = creditLimit ?? DecimalMoney.zero,
        usedAmount = usedAmount ?? DecimalMoney.zero,
        available = available ?? DecimalMoney.zero,
        usageRate = usageRate ?? Decimal.zero;

  factory CreditCardOverviewItemDto.fromJson(Map<String, Object?> json) {
    return CreditCardOverviewItemDto(
      accountId: _optInt(json['accountId']) ?? 0,
      accountName: _str(json['accountName'], fallback: '信用账户'),
      icon: _str(json['icon']),
      creditLimit: _money(json['creditLimit']),
      usedAmount: _money(json['usedAmount']),
      available: _money(json['available']),
      usageRate: _decimal(json['usageRate']),
    );
  }

  final int accountId;
  final String accountName;
  final String icon;
  final DecimalMoney creditLimit;
  final DecimalMoney usedAmount;
  final DecimalMoney available;

  /// 使用率百分比（`0..100` 标度十进制数，开启 `hideAmounts` 时必须遮蔽为 `••%` 且进度条归零）。
  final Decimal usageRate;

  double get normalizedUsageRatio =>
      (usageRate.toDouble() / 100.0).clamp(0.0, 1.0);

  @override
  List<Object?> get props => <Object?>[
        accountId,
        accountName,
        icon,
        creditLimit,
        usedAmount,
        available,
        usageRate,
      ];
}

/// `#30 GET /fortune/include/getIncludePolicy` 服务端统计口径三布尔规则对象（对齐 `IncludePolicyVo`）。
@immutable
class IncludePolicyRuleDto extends Equatable {
  const IncludePolicyRuleDto({
    required this.excludeTransferFromExpense,
    required this.excludeLoanFromExpense,
    required this.includeUnconfirmed,
  });

  factory IncludePolicyRuleDto.fromJson(Map<String, Object?> json) {
    return IncludePolicyRuleDto(
      excludeTransferFromExpense: _bool(
        json['excludeTransferFromExpense'],
        fallback: true,
      ),
      excludeLoanFromExpense: _bool(
        json['excludeLoanFromExpense'],
        fallback: true,
      ),
      includeUnconfirmed: _bool(
        json['includeUnconfirmed'],
        fallback: false,
      ),
    );
  }

  final bool excludeTransferFromExpense;
  final bool excludeLoanFromExpense;
  final bool includeUnconfirmed;

  @override
  List<Object?> get props => <Object?>[
        excludeTransferFromExpense,
        excludeLoanFromExpense,
        includeUnconfirmed,
      ];
}

/// `BillIncludeQuery` 族端点（分类/标签/交易对象/成员/账户/类型分布/排行/日序列/期间对比/报表导出）公共筛选载荷。
@immutable
class InsightsIncludeFilter extends Equatable {
  const InsightsIncludeFilter({
    this.startDate,
    this.endDate,
    this.title,
    this.billType,
    this.categoryIds = const <int>[],
    this.tagIds = const <int>[],
    this.payeeIds = const <int>[],
    this.accountIds = const <int>[],
    this.memberIds = const <int>[],
    this.confirm,
    this.include,
  });

  final String? startDate;
  final String? endDate;
  final String? title;
  final int? billType;
  final List<int> categoryIds;
  final List<int> tagIds;
  final List<int> payeeIds;
  final List<int> accountIds;
  final List<int> memberIds;
  final bool? confirm;
  final bool? include;

  static const int maxTitleLength = 100;
  static const int maxIdCollectionSize = 100;

  /// 前置强校验所有字符串上限（`<=100`）、ID 集合容量（`<=100` 且正整数）与起止日期先后，违规 `0` 发包硬阻断。
  void validateCommonFields({bool requireDateRange = false}) {
    final String? cleanStart = _cleanStr(startDate);
    final String? cleanEnd = _cleanStr(endDate);
    if (requireDateRange && (cleanStart == null || cleanEnd == null)) {
      throw const ValidationFailure('统计区间必须同时传入合法的 startDate 与 endDate');
    }
    DateTime? parsedStart;
    DateTime? parsedEnd;
    if (cleanStart != null) {
      parsedStart = _parseStrictLocalDate(cleanStart, 'startDate');
    }
    if (cleanEnd != null) {
      parsedEnd = _parseStrictLocalDate(cleanEnd, 'endDate');
    }
    if (parsedStart != null &&
        parsedEnd != null &&
        parsedEnd.isBefore(parsedStart)) {
      throw ValidationFailure(
        '统计结束日期 ($cleanEnd) 不得早于开始日期 ($cleanStart)',
      );
    }
    final String? cleanTitle = _cleanStr(title);
    if (cleanTitle != null && cleanTitle.length > maxTitleLength) {
      throw const ValidationFailure(
        '统计标题过滤关键字长度不得超过 $maxTitleLength 字符',
      );
    }
    _validatePositiveIdList(categoryIds, 'categoryIds');
    _validatePositiveIdList(tagIds, 'tagIds');
    _validatePositiveIdList(payeeIds, 'payeeIds');
    _validatePositiveIdList(accountIds, 'accountIds');
    _validatePositiveIdList(memberIds, 'memberIds');
  }

  Map<String, Object?> toIncludeQueryParameters({
    required int bookId,
    bool includeMemberAndConfirmFlags = true,
    int? overrideBillType,
  }) {
    _requirePositiveId(bookId, 'bookId');
    validateCommonFields();
    final Map<String, Object?> params = <String, Object?>{
      'bookId': bookId,
    };
    final String? cleanStart = _cleanStr(startDate);
    if (cleanStart != null) {
      params['startDate'] = cleanStart;
    }
    final String? cleanEnd = _cleanStr(endDate);
    if (cleanEnd != null) {
      params['endDate'] = cleanEnd;
    }
    final String? cleanTitle = _cleanStr(title);
    if (cleanTitle != null) {
      params['title'] = cleanTitle;
    }
    final int? effectiveBt = overrideBillType ?? billType;
    if (effectiveBt != null) {
      params['billType'] = effectiveBt;
    }
    if (categoryIds.isNotEmpty) {
      params['categoryIds'] = categoryIds.join(',');
    }
    if (tagIds.isNotEmpty) {
      params['tagIds'] = tagIds.join(',');
    }
    if (payeeIds.isNotEmpty) {
      params['payeeIds'] = payeeIds.join(',');
    }
    if (accountIds.isNotEmpty) {
      params['accountIds'] = accountIds.join(',');
    }
    if (includeMemberAndConfirmFlags) {
      if (memberIds.isNotEmpty) {
        params['memberIds'] = memberIds.join(',');
      }
      if (confirm != null) {
        params['confirm'] = confirm;
      }
      if (include != null) {
        params['include'] = include;
      }
    }
    return params;
  }

  @override
  List<Object?> get props => <Object?>[
        startDate,
        endDate,
        title,
        billType,
        categoryIds,
        tagIds,
        payeeIds,
        accountIds,
        memberIds,
        confirm,
        include,
      ];
}

/// `L2` `stats_insights` 全量 30 个 `FortuneIncludeRest` 统计端点权威网络服务（闭合门禁 `G-M5-03`）。
class StatsInsightsApiService {
  const StatsInsightsApiService({
    required FortuneApiClient? Function() apiClientProvider,
  }) : _apiClientProvider = apiClientProvider;

  static const int maxDailyRangeDays = 366;
  static const int maxCompareOrReportMonths = 60;
  static const int maxCompareOrCalendarYears = 10;
  static const int minSupportedYear = 1900;
  static const int maxSupportedYear = 2100;

  static final RegExp _serverDateTimeSpaceRegex = RegExp(
    r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$',
  );

  final FortuneApiClient? Function() _apiClientProvider;

  bool get hasConnectedClient => _apiClientProvider() != null;

  FortuneApiClient _requireClient() {
    final FortuneApiClient? client = _apiClientProvider();
    if (client == null) {
      throw const UnauthenticatedSessionException('尚未连接受认证 HTTPS 节点');
    }
    return client;
  }

  // ===========================================================================
  // A. 账本级统计端点（21 个，均要求 bookId > 0 且受 bookVisitorPermission 门控）
  // ===========================================================================

  /// [1/30] `GET /fortune/include/getBillStatistics` -> `BillStatisticsVo(income, expense, surplus)`。
  ///
  /// 【工程约束 / 防误报】
  /// 服务端 `FortuneIncludeRest.getBillStatistics` 绑定入参为 `FortuneBillQuery`（而非 `BillIncludeQuery`）！
  /// 因此起止日期查询键名**必须为 `tradeTimeStartTime` 与 `tradeTimeEndTime`（`yyyy-MM-dd`）**，
  /// 单账户/单交易对象键名为 `accountId` / `payeeId`，严禁误传 `startDate` / `endDate`（否则服务端静默忽略时间范围返回全账本累计值）！
  Future<InsightsBillStatisticsDto> fetchBillStatistics({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    String? tradeTimeStartTime,
    String? tradeTimeEndTime,
    int? accountId,
    int? payeeId,
    int? billType,
    List<int> billTypes = const <int>[],
    List<int> categoryIds = const <int>[],
    List<int> tagIds = const <int>[],
    List<int> memberIds = const <int>[],
    bool? confirm,
    bool? include,
    String? title,
    String? remark,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, 'bookId');

    final String? cleanStart = _cleanStr(tradeTimeStartTime);
    final String? cleanEnd = _cleanStr(tradeTimeEndTime);
    DateTime? parsedStart;
    DateTime? parsedEnd;
    if (cleanStart != null) {
      parsedStart = _parseStrictLocalDate(cleanStart, 'tradeTimeStartTime');
    }
    if (cleanEnd != null) {
      parsedEnd = _parseStrictLocalDate(cleanEnd, 'tradeTimeEndTime');
    }
    if (parsedStart != null &&
        parsedEnd != null &&
        parsedEnd.isBefore(parsedStart)) {
      throw ValidationFailure(
        'tradeTimeEndTime ($cleanEnd) 不得早于 tradeTimeStartTime ($cleanStart)',
      );
    }
    if (accountId != null) {
      _requirePositiveId(accountId, 'accountId');
    }
    if (payeeId != null) {
      _requirePositiveId(payeeId, 'payeeId');
    }
    if (billType != null && (billType < 1 || billType > 12)) {
      throw ValidationFailure('非法 billType: $billType');
    }
    for (final int bt in billTypes) {
      if (bt < 1 || bt > 12) {
        throw ValidationFailure('非法 billTypes 元素: $bt');
      }
    }
    _validatePositiveIdList(categoryIds, 'categoryIds');
    _validatePositiveIdList(tagIds, 'tagIds');
    _validatePositiveIdList(memberIds, 'memberIds');
    final String? cleanTitle = _cleanStr(title);
    if (cleanTitle != null && cleanTitle.length > 100) {
      throw const ValidationFailure('title 长度不得超过 100 字符');
    }
    final String? cleanRemark = _cleanStr(remark);
    if (cleanRemark != null && cleanRemark.length > 512) {
      throw const ValidationFailure('remark 长度不得超过 512 字符');
    }

    final Map<String, Object?> query = <String, Object?>{
      'bookId': bookId,
    };
    if (cleanStart != null) {
      query['tradeTimeStartTime'] = cleanStart;
    }
    if (cleanEnd != null) {
      query['tradeTimeEndTime'] = cleanEnd;
    }
    if (accountId != null) {
      query['accountId'] = accountId;
    }
    if (payeeId != null) {
      query['payeeId'] = payeeId;
    }
    if (billType != null) {
      query['billType'] = billType;
    } else if (billTypes.isNotEmpty) {
      query['billTypes'] = billTypes.join(',');
    }
    if (categoryIds.isNotEmpty) {
      query['categoryIds'] = categoryIds.join(',');
    }
    if (tagIds.isNotEmpty) {
      query['tagIds'] = tagIds.join(',');
    }
    if (memberIds.isNotEmpty) {
      query['memberIds'] = memberIds.join(',');
    }
    if (confirm != null) {
      query['confirm'] = confirm;
    }
    if (include != null) {
      query['include'] = include;
    }
    if (cleanTitle != null) {
      query['title'] = cleanTitle;
    }
    if (cleanRemark != null) {
      query['remark'] = cleanRemark;
    }

    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getBillStatistics',
      queryParameters: query,
    );
    _ensureOk(resp, '查询收支结余统计失败');
    final Map<String, Object?>? map = _asMap(resp.data);
    if (map == null) {
      return InsightsBillStatisticsDto();
    }
    return InsightsBillStatisticsDto.fromJson(map);
  }

  /// [2/30] `GET /fortune/include/getIncomeTrends` -> `List<FortuneLineVo>`。
  ///
  /// 【工程约束 / 防误报】
  /// `FortuneBillService:1033/1041` 将 `BillTrendsQuery.timeGranularity (Integer)` 直接自动拆箱为 `int`，
  /// 且 `switch` 仅支持 `{1: 过去7天, 2: 过去30天, 3: 过去12个月, 4: 跨年按年}`！
  /// 客户端必须强制校验并恒传非空 `timeGranularity ∈ {1, 2, 3, 4}`（严防服务端拆箱 NPE），
  /// 同时 `timePoint` 必须为服务端时区空格格式 `yyyy-MM-dd HH:mm:ss`（严禁 ISO `'T'` 分隔符）！
  Future<List<FortuneLinePointDto>> fetchIncomeTrends({
    required int bookId,
    required int timeGranularity,
    required String timePoint,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    return await _fetchBillTrendsInternal(
      endpointPath: '/fortune/include/getIncomeTrends',
      bookId: bookId,
      timeGranularity: timeGranularity,
      timePoint: timePoint,
      authorizer: authorizer,
      targetGroupRole: targetGroupRole,
      fallbackError: '查询收入趋势失败',
    );
  }

  /// [3/30] `GET /fortune/include/getExpenseTrends` -> `List<FortuneLineVo>`（契约同 [fetchIncomeTrends]）。
  Future<List<FortuneLinePointDto>> fetchExpenseTrends({
    required int bookId,
    required int timeGranularity,
    required String timePoint,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    return await _fetchBillTrendsInternal(
      endpointPath: '/fortune/include/getExpenseTrends',
      bookId: bookId,
      timeGranularity: timeGranularity,
      timePoint: timePoint,
      authorizer: authorizer,
      targetGroupRole: targetGroupRole,
      fallbackError: '查询支出趋势失败',
    );
  }

  Future<List<FortuneLinePointDto>> _fetchBillTrendsInternal({
    required String endpointPath,
    required int bookId,
    required int timeGranularity,
    required String timePoint,
    required OrthogonalRbacAuthorizer authorizer,
    required String fallbackError,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, 'bookId');
    if (timeGranularity < 1 || timeGranularity > 4) {
      throw ValidationFailure(
        'timeGranularity 必须属于 {1, 2, 3, 4}，当前传入: $timeGranularity',
      );
    }
    final String cleanTimePoint = timePoint.trim();
    if (cleanTimePoint.contains('T') ||
        !_serverDateTimeSpaceRegex.hasMatch(cleanTimePoint)) {
      throw ValidationFailure(
        'timePoint 必须为服务端时区空格格式 yyyy-MM-dd HH:mm:ss（禁止 ISO T）：$timePoint',
      );
    }

    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      endpointPath,
      queryParameters: <String, Object?>{
        'bookId': bookId,
        'timeGranularity': timeGranularity,
        'timePoint': cleanTimePoint,
      },
    );
    _ensureOk(resp, fallbackError);
    return _decodeList(resp.data, FortuneLinePointDto.fromJson);
  }

  /// [4/30] `GET /fortune/include/getCategoryExpense` -> `List<FortunePieVo>`。
  Future<List<FortunePieItemDto>> fetchCategoryExpense({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    InsightsIncludeFilter filter = const InsightsIncludeFilter(),
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> query = filter.toIncludeQueryParameters(
      bookId: bookId,
      includeMemberAndConfirmFlags: false,
    );
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getCategoryExpense',
      queryParameters: query,
    );
    _ensureOk(resp, '查询支出分类占比失败');
    return _decodeList(resp.data, FortunePieItemDto.fromJson);
  }

  /// [5/30] `GET /fortune/include/getCategoryIncome` -> `List<FortunePieVo>`。
  Future<List<FortunePieItemDto>> fetchCategoryIncome({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    InsightsIncludeFilter filter = const InsightsIncludeFilter(),
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> query = filter.toIncludeQueryParameters(
      bookId: bookId,
      includeMemberAndConfirmFlags: false,
    );
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getCategoryIncome',
      queryParameters: query,
    );
    _ensureOk(resp, '查询收入分类占比失败');
    return _decodeList(resp.data, FortunePieItemDto.fromJson);
  }

  /// [6/30] `GET /fortune/include/getTagExpense` -> `List<FortuneBarVo>`。
  Future<List<FortuneBarItemDto>> fetchTagExpense({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    InsightsIncludeFilter filter = const InsightsIncludeFilter(),
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> query = filter.toIncludeQueryParameters(
      bookId: bookId,
      includeMemberAndConfirmFlags: false,
    );
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getTagExpense',
      queryParameters: query,
    );
    _ensureOk(resp, '查询支出标签排行失败');
    return _decodeList(resp.data, FortuneBarItemDto.fromJson);
  }

  /// [7/30] `GET /fortune/include/getTagIncome` -> `List<FortuneBarVo>`。
  Future<List<FortuneBarItemDto>> fetchTagIncome({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    InsightsIncludeFilter filter = const InsightsIncludeFilter(),
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> query = filter.toIncludeQueryParameters(
      bookId: bookId,
      includeMemberAndConfirmFlags: false,
    );
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getTagIncome',
      queryParameters: query,
    );
    _ensureOk(resp, '查询收入标签排行失败');
    return _decodeList(resp.data, FortuneBarItemDto.fromJson);
  }

  /// [8/30] `GET /fortune/include/getPayeeExpense` -> `List<FortunePieVo>`。
  Future<List<FortunePieItemDto>> fetchPayeeExpense({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    InsightsIncludeFilter filter = const InsightsIncludeFilter(),
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> query = filter.toIncludeQueryParameters(
      bookId: bookId,
      includeMemberAndConfirmFlags: false,
    );
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getPayeeExpense',
      queryParameters: query,
    );
    _ensureOk(resp, '查询支出交易对象占比失败');
    return _decodeList(resp.data, FortunePieItemDto.fromJson);
  }

  /// [9/30] `GET /fortune/include/getPayeeIncome` -> `List<FortunePieVo>`。
  Future<List<FortunePieItemDto>> fetchPayeeIncome({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    InsightsIncludeFilter filter = const InsightsIncludeFilter(),
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> query = filter.toIncludeQueryParameters(
      bookId: bookId,
      includeMemberAndConfirmFlags: false,
    );
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getPayeeIncome',
      queryParameters: query,
    );
    _ensureOk(resp, '查询收入交易对象占比失败');
    return _decodeList(resp.data, FortunePieItemDto.fromJson);
  }

  /// [10/30] `GET /fortune/include/dashboard` -> `DashboardVo`（`periodType ∈ {1, 2, 3}`）。
  Future<InsightsDashboardSnapshotDto> fetchDashboard({
    required int bookId,
    required int periodType,
    required OrthogonalRbacAuthorizer authorizer,
    int? groupId,
    String? startDate,
    String? endDate,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, 'bookId');
    if (groupId != null) {
      _requirePositiveId(groupId, 'groupId');
    }
    if (periodType < 1 || periodType > 3) {
      throw const ValidationFailure('dashboard periodType 必须属于 {1, 2, 3}');
    }
    final String? cleanStart = _cleanStr(startDate);
    final String? cleanEnd = _cleanStr(endDate);
    if (periodType == 3 && (cleanStart == null || cleanEnd == null)) {
      throw const ValidationFailure('dashboard 自定义区间 (periodType=3) 必传起止日期');
    }
    DateTime? parsedStart;
    DateTime? parsedEnd;
    if (cleanStart != null) {
      parsedStart = _parseStrictLocalDate(cleanStart, 'startDate');
    }
    if (cleanEnd != null) {
      parsedEnd = _parseStrictLocalDate(cleanEnd, 'endDate');
    }
    if (parsedStart != null &&
        parsedEnd != null &&
        parsedEnd.isBefore(parsedStart)) {
      throw ValidationFailure('dashboard 结束日期 ($cleanEnd) 不得早于开始日期 ($cleanStart)');
    }

    final Map<String, Object?> query = <String, Object?>{
      'bookId': bookId,
      'periodType': periodType,
    };
    if (groupId != null) {
      query['groupId'] = groupId;
    }
    if (cleanStart != null) {
      query['startDate'] = cleanStart;
    }
    if (cleanEnd != null) {
      query['endDate'] = cleanEnd;
    }

    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/dashboard',
      queryParameters: query,
    );
    _ensureOk(resp, '查询总览聚合看板失败');
    final Map<String, Object?>? map = _asMap(resp.data);
    if (map == null) {
      return InsightsDashboardSnapshotDto();
    }
    return InsightsDashboardSnapshotDto.fromJson(map);
  }

  /// [11/30] `GET /fortune/include/getDateInclude` -> `List<FortuneLineVo>`（前置强校验 `endDate >= startDate` 且总跨度 `<= 366` 天）。
  Future<List<FortuneLinePointDto>> fetchDateInclude({
    required int bookId,
    required int billType,
    required String startDate,
    required String endDate,
    required OrthogonalRbacAuthorizer authorizer,
    InsightsIncludeFilter filter = const InsightsIncludeFilter(),
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, 'bookId');
    if (billType != 1 && billType != 2) {
      throw ValidationFailure('getDateInclude billType 仅支持 1(支出) 或 2(收入): $billType');
    }
    final DateTime start = _parseStrictLocalDate(startDate.trim(), 'startDate');
    final DateTime end = _parseStrictLocalDate(endDate.trim(), 'endDate');
    if (end.isBefore(start)) {
      throw ValidationFailure('getDateInclude endDate ($endDate) 不得早于 startDate ($startDate)');
    }
    final int inclusiveDays = end.difference(start).inDays + 1;
    if (inclusiveDays > maxDailyRangeDays) {
      throw ValidationFailure(
        '按日收支序列最大跨度不得超过 $maxDailyRangeDays 天（当前 $inclusiveDays 天）',
      );
    }

    final InsightsIncludeFilter effectiveFilter = InsightsIncludeFilter(
      startDate: startDate.trim(),
      endDate: endDate.trim(),
      title: filter.title,
      billType: billType,
      categoryIds: filter.categoryIds,
      tagIds: filter.tagIds,
      payeeIds: filter.payeeIds,
      accountIds: filter.accountIds,
      memberIds: filter.memberIds,
      confirm: filter.confirm,
      include: filter.include,
    );
    final Map<String, Object?> query =
        effectiveFilter.toIncludeQueryParameters(bookId: bookId);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getDateInclude',
      queryParameters: query,
    );
    _ensureOk(resp, '查询按日收支序列失败');
    return _decodeList(resp.data, FortuneLinePointDto.fromJson);
  }

  /// [12/30] `GET /fortune/include/getMemberInclude` -> `List<FortuneBarVo>`。
  Future<List<FortuneBarItemDto>> fetchMemberInclude({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    int? billType,
    InsightsIncludeFilter filter = const InsightsIncludeFilter(),
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    if (billType != null && billType != 1 && billType != 2) {
      throw ValidationFailure('getMemberInclude billType 仅支持 1 或 2: $billType');
    }
    final Map<String, Object?> query = filter.toIncludeQueryParameters(
      bookId: bookId,
      overrideBillType: billType,
    );
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getMemberInclude',
      queryParameters: query,
    );
    _ensureOk(resp, '查询成员维度收支统计失败');
    return _decodeList(resp.data, FortuneBarItemDto.fromJson);
  }

  /// [13/30] `GET /fortune/include/{bookId}/getLoanOverview` -> `LoanOverviewVo`。
  Future<LoanOverviewDto> fetchLoanOverview({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, 'bookId');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/$bookId/getLoanOverview',
    );
    _ensureOk(resp, '查询借贷总览看板失败');
    final Map<String, Object?>? map = _asMap(resp.data);
    if (map == null) {
      return LoanOverviewDto();
    }
    return LoanOverviewDto.fromJson(map);
  }

  /// [14/30] `GET /fortune/include/getBillCompare` -> `List<BillCompareVo>`
  /// （前置强校 `endDate >= startDate`、`compareType == 1` `<= 60` 个月、`compareType == 2` `<= 10` 年）。
  Future<List<BillCompareItemDto>> fetchBillCompare({
    required int bookId,
    required int compareType,
    required String startDate,
    required String endDate,
    required OrthogonalRbacAuthorizer authorizer,
    InsightsIncludeFilter filter = const InsightsIncludeFilter(),
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, 'bookId');
    if (compareType != 1 && compareType != 2) {
      throw ValidationFailure('compareType 必须为 1(按月) 或 2(按年): $compareType');
    }
    final DateTime start = _parseStrictLocalDate(startDate.trim(), 'startDate');
    final DateTime end = _parseStrictLocalDate(endDate.trim(), 'endDate');
    if (end.isBefore(start)) {
      throw ValidationFailure('期间对比结束日期 ($endDate) 不得早于开始日期 ($startDate)');
    }
    if (compareType == 1) {
      final int monthSpan =
          (end.year - start.year) * 12 + (end.month - start.month) + 1;
      if (monthSpan > maxCompareOrReportMonths) {
        throw ValidationFailure(
          '按月收支对比跨度不得超过 $maxCompareOrReportMonths 个月（当前 $monthSpan 个月）',
        );
      }
    } else {
      final int yearSpan = (end.year - start.year) + 1;
      if (yearSpan > maxCompareOrCalendarYears) {
        throw ValidationFailure(
          '按年收支对比跨度不得超过 $maxCompareOrCalendarYears 年（当前 $yearSpan 年）',
        );
      }
    }

    final InsightsIncludeFilter merged = InsightsIncludeFilter(
      startDate: startDate.trim(),
      endDate: endDate.trim(),
      title: filter.title,
      billType: filter.billType,
      categoryIds: filter.categoryIds,
      tagIds: filter.tagIds,
      payeeIds: filter.payeeIds,
      accountIds: filter.accountIds,
      memberIds: filter.memberIds,
      confirm: filter.confirm,
      include: filter.include,
    );
    final Map<String, Object?> query =
        merged.toIncludeQueryParameters(bookId: bookId);
    query['compareType'] = compareType;

    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getBillCompare',
      queryParameters: query,
    );
    _ensureOk(resp, '查询多期间收支对比失败');
    return _decodeList(resp.data, BillCompareItemDto.fromJson);
  }

  /// [15/30] `GET /fortune/include/getIncomeExpenseCalendar` -> `IncomeExpenseCalendarVo`（门禁 `G-M5-03` 核心红线 1！）。
  ///
  /// 【工程约束 / 防误报】
  /// 严格对齐服务端 `FortuneIncludeService.java:327-369` 三粒度条件必填与互斥契约：
  /// - `granularity == 1`（按日收支月历）：必传 `year (1900..2100)` + `month (1..12)`，严禁携带 `startYear` / `endYear`；
  /// - `granularity == 2`（按月年度汇总）：必传 `year (1900..2100)`，严禁携带 `month` / `startYear` / `endYear`；
  /// - `granularity == 3`（按年区间汇总）：必传 `startYear (1900..2100)` + `endYear (1900..2100)`，严禁携带 `year` / `month`，
  ///   且在发首包前强制拦截 `endYear < startYear` 或 `(endYear - startYear + 1) > 10`（`MAX_YEAR_RANGE = 10`，违规 0 发包！）。
  Future<IncomeExpenseCalendarDto> fetchIncomeExpenseCalendar({
    required int bookId,
    required int granularity,
    required OrthogonalRbacAuthorizer authorizer,
    int? year,
    int? month,
    int? startYear,
    int? endYear,
    String? title,
    List<int> categoryIds = const <int>[],
    List<int> tagIds = const <int>[],
    List<int> payeeIds = const <int>[],
    List<int> accountIds = const <int>[],
    List<int> memberIds = const <int>[],
    bool? confirm,
    bool? include,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, 'bookId');

    final Map<String, Object?> query = <String, Object?>{
      'bookId': bookId,
      'granularity': granularity,
    };

    switch (granularity) {
      case 1:
        if (year == null || month == null) {
          throw const ValidationFailure(
            '收支日历按日模式 (granularity=1) 必须同时传入 year 与 month',
          );
        }
        if (startYear != null || endYear != null) {
          throw const ValidationFailure(
            '收支日历按日模式 (granularity=1) 严禁混传 startYear / endYear',
          );
        }
        _validateSupportedYear(year, 'year');
        if (month < 1 || month > 12) {
          throw ValidationFailure('month 必须介于 1..12，当前传入: $month');
        }
        query['year'] = year;
        query['month'] = month;

      case 2:
        if (year == null) {
          throw const ValidationFailure(
            '收支日历按月模式 (granularity=2) 必须传入 year',
          );
        }
        if (month != null || startYear != null || endYear != null) {
          throw const ValidationFailure(
            '收支日历按月模式 (granularity=2) 严禁混传 month / startYear / endYear',
          );
        }
        _validateSupportedYear(year, 'year');
        query['year'] = year;

      case 3:
        if (startYear == null || endYear == null) {
          throw const ValidationFailure(
            '收支日历按年模式 (granularity=3) 必须同时传入 startYear 与 endYear',
          );
        }
        if (year != null || month != null) {
          throw const ValidationFailure(
            '收支日历按年模式 (granularity=3) 严禁混传 year / month',
          );
        }
        _validateSupportedYear(startYear, 'startYear');
        _validateSupportedYear(endYear, 'endYear');
        if (endYear < startYear) {
          throw ValidationFailure(
            '结束年份 ($endYear) 不得早于起始年份 ($startYear)',
          );
        }
        final int yearSpan = endYear - startYear + 1;
        if (yearSpan > maxCompareOrCalendarYears) {
          throw ValidationFailure(
            '按年收支日历跨度不得超过 $maxCompareOrCalendarYears 年（当前 $startYear~$endYear 共 $yearSpan 年）',
          );
        }
        query['startYear'] = startYear;
        query['endYear'] = endYear;

      default:
        throw ValidationFailure(
          'granularity 仅允许整型 {1, 2, 3}，当前传入: $granularity',
        );
    }

    final String? cleanTitle = _cleanStr(title);
    if (cleanTitle != null) {
      if (cleanTitle.length > InsightsIncludeFilter.maxTitleLength) {
        throw const ValidationFailure('title 过滤关键字长度不得超过 100 字符');
      }
      query['title'] = cleanTitle;
    }
    _validatePositiveIdList(categoryIds, 'categoryIds');
    _validatePositiveIdList(tagIds, 'tagIds');
    _validatePositiveIdList(payeeIds, 'payeeIds');
    _validatePositiveIdList(accountIds, 'accountIds');
    _validatePositiveIdList(memberIds, 'memberIds');
    if (categoryIds.isNotEmpty) {
      query['categoryIds'] = categoryIds.join(',');
    }
    if (tagIds.isNotEmpty) {
      query['tagIds'] = tagIds.join(',');
    }
    if (payeeIds.isNotEmpty) {
      query['payeeIds'] = payeeIds.join(',');
    }
    if (accountIds.isNotEmpty) {
      query['accountIds'] = accountIds.join(',');
    }
    if (memberIds.isNotEmpty) {
      query['memberIds'] = memberIds.join(',');
    }
    if (confirm != null) {
      query['confirm'] = confirm;
    }
    if (include != null) {
      query['include'] = include;
    }

    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getIncomeExpenseCalendar',
      queryParameters: query,
    );
    _ensureOk(resp, '查询三粒度收支日历失败');
    final Map<String, Object?>? map = _asMap(resp.data);
    if (map == null) {
      return IncomeExpenseCalendarDto(granularity: granularity);
    }
    return IncomeExpenseCalendarDto.fromJson(
      map,
      fallbackGranularity: granularity,
    );
  }

  /// [16/30] `GET /fortune/include/getBillRank` -> `List<FortuneBarVo>`（`topN ∈ 1..100`，默认 `10`）。
  Future<List<FortuneBarItemDto>> fetchBillRank({
    required int bookId,
    required int billType,
    required OrthogonalRbacAuthorizer authorizer,
    int topN = 10,
    InsightsIncludeFilter filter = const InsightsIncludeFilter(),
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, 'bookId');
    if (billType != 1 && billType != 2) {
      throw ValidationFailure('getBillRank billType 仅支持 1(支出) 或 2(收入): $billType');
    }
    if (topN < 1 || topN > 100) {
      throw ValidationFailure('getBillRank topN 必须介于 1..100，当前传入: $topN');
    }
    final Map<String, Object?> query = filter.toIncludeQueryParameters(
      bookId: bookId,
      overrideBillType: billType,
    );
    query['topN'] = topN;

    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getBillRank',
      queryParameters: query,
    );
    _ensureOk(resp, '查询大额单笔排行失败');
    return _decodeList(resp.data, FortuneBarItemDto.fromJson);
  }

  /// [17/30] `GET /fortune/include/getCalendarHeatmap` -> `List<HeatmapVo>`（门禁 `G-M5-03` 核心红线 2！）。
  ///
  /// 【工程约束 / 防误报】
  /// 服务端 `CalendarHeatmapQuery` 虽继承自 `BillIncludeQuery`（带有父类 `startDate` / `endDate` 字段），
  /// 但年度热力图仅按 `bookId + year (1900..2100)`（及可选 `billType = 1|2`）聚合全年 365/366 天热力数据！
  /// 本方法在 Dart 类型签名与 Query Map 组装双层执行**物理隔离**，根本不接收 `startDate` / `endDate` 形参，
  /// 从源头 100% 杜绝通用 `BillIncludeQuery` 序列化器将 `startDate` / `endDate` 混入 URL Query！
  Future<List<HeatmapDayDto>> fetchCalendarHeatmap({
    required int bookId,
    required int year,
    required OrthogonalRbacAuthorizer authorizer,
    int? billType,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, 'bookId');
    _validateSupportedYear(year, 'year');
    if (billType != null && billType != 1 && billType != 2) {
      throw ValidationFailure('热力图 billType 仅支持 1(支出) 或 2(收入): $billType');
    }

    final Map<String, Object?> isolatedQuery = <String, Object?>{
      'bookId': bookId,
      'year': year,
    };
    if (billType != null) {
      isolatedQuery['billType'] = billType;
    }

    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getCalendarHeatmap',
      queryParameters: isolatedQuery,
    );
    _ensureOk(resp, '查询年度热力图失败');
    return _decodeList(resp.data, HeatmapDayDto.fromJson);
  }

  /// [18/30] `GET /fortune/include/getAccountInclude` -> `List<AccountIncludeVo>`。
  Future<List<AccountIncludeItemDto>> fetchAccountInclude({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    int? billType,
    InsightsIncludeFilter filter = const InsightsIncludeFilter(),
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    if (billType != null && billType != 1 && billType != 2) {
      throw ValidationFailure('getAccountInclude billType 仅支持 1 或 2: $billType');
    }
    final Map<String, Object?> query = filter.toIncludeQueryParameters(
      bookId: bookId,
      overrideBillType: billType,
    );
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getAccountInclude',
      queryParameters: query,
    );
    _ensureOk(resp, '查询账户维度收支贡献失败');
    return _decodeList(resp.data, AccountIncludeItemDto.fromJson);
  }

  /// [19/30] `GET /fortune/include/getBillTypeDistribution` -> `List<BillTypeDistributionVo>`。
  Future<List<BillTypeDistributionItemDto>> fetchBillTypeDistribution({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    InsightsIncludeFilter filter = const InsightsIncludeFilter(),
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> query =
        filter.toIncludeQueryParameters(bookId: bookId);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getBillTypeDistribution',
      queryParameters: query,
    );
    _ensureOk(resp, '查询账单类型分布失败');
    return _decodeList(resp.data, BillTypeDistributionItemDto.fromJson);
  }

  /// [20/30] `GET /fortune/include/{bookId}/getFinanceProfit` -> `List<FinanceProfitVo>`（按单据 `submitTime` 聚合）。
  Future<List<FinanceProfitItemDto>> fetchFinanceProfit({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    String? startDate,
    String? endDate,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, 'bookId');

    final String? cleanStart = _cleanStr(startDate);
    final String? cleanEnd = _cleanStr(endDate);
    DateTime? parsedStart;
    DateTime? parsedEnd;
    if (cleanStart != null) {
      parsedStart = _parseStrictLocalDate(cleanStart, 'startDate');
    }
    if (cleanEnd != null) {
      parsedEnd = _parseStrictLocalDate(cleanEnd, 'endDate');
    }
    if (parsedStart != null &&
        parsedEnd != null &&
        parsedEnd.isBefore(parsedStart)) {
      throw ValidationFailure('理财收益结束日期 ($cleanEnd) 不得早于开始日期 ($cleanStart)');
    }

    final Map<String, Object?> query = <String, Object?>{};
    if (cleanStart != null) {
      query['startDate'] = cleanStart;
    }
    if (cleanEnd != null) {
      query['endDate'] = cleanEnd;
    }

    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/$bookId/getFinanceProfit',
      queryParameters: query.isEmpty ? null : query,
    );
    _ensureOk(resp, '查询理财收益统计失败');
    return _decodeList(resp.data, FinanceProfitItemDto.fromJson);
  }

  /// [21/30] `GET /fortune/include/exportReport` -> 多 Sheet Excel 二进制字节流
  /// （`bookVisitorPermission`：对 `OWNER / ACTOR / VISITOR` 全角色开放，含 `60s/5次` 限流提示转换）。
  Future<ReportExportBinaryDto> exportReportBytes({
    required int bookId,
    required int reportType,
    required String startDate,
    required String endDate,
    required OrthogonalRbacAuthorizer authorizer,
    InsightsIncludeFilter filter = const InsightsIncludeFilter(),
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(bookId, 'bookId');
    if (reportType < 1 || reportType > 3) {
      throw ValidationFailure('reportType 必须属于 {1(月报), 2(年报), 3(自定义)}: $reportType');
    }
    final DateTime start = _parseStrictLocalDate(startDate.trim(), 'startDate');
    final DateTime end = _parseStrictLocalDate(endDate.trim(), 'endDate');
    if (end.isBefore(start)) {
      throw ValidationFailure('报表导出结束日期 ($endDate) 不得早于开始日期 ($startDate)');
    }
    if (reportType == 2) {
      final int yearSpan = (end.year - start.year) + 1;
      if (yearSpan > maxCompareOrCalendarYears) {
        throw ValidationFailure(
          '年报导出跨度不得超过 $maxCompareOrCalendarYears 年（当前 $yearSpan 年）',
        );
      }
    } else {
      final int monthSpan =
          (end.year - start.year) * 12 + (end.month - start.month) + 1;
      if (monthSpan > maxCompareOrReportMonths) {
        throw ValidationFailure(
          '月报/自定义报表导出跨度不得超过 $maxCompareOrReportMonths 个月（当前 $monthSpan 个月）',
        );
      }
    }

    final InsightsIncludeFilter merged = InsightsIncludeFilter(
      startDate: startDate.trim(),
      endDate: endDate.trim(),
      title: filter.title,
      billType: filter.billType,
      categoryIds: filter.categoryIds,
      tagIds: filter.tagIds,
      payeeIds: filter.payeeIds,
      accountIds: filter.accountIds,
      memberIds: filter.memberIds,
      confirm: filter.confirm,
      include: filter.include,
    );
    final Map<String, Object?> query =
        merged.toIncludeQueryParameters(bookId: bookId);
    query['reportType'] = reportType;

    try {
      final FortuneRawBytesResponse raw = await _requireClient().getBytes(
        '/fortune/include/exportReport',
        queryParameters: query,
      );
      final String fallbackName =
          'fortune_report_book${bookId}_${startDate.trim()}_${endDate.trim()}.xlsx';
      final String resolvedName =
          _extractFileNameFromDisposition(raw.contentDisposition) ??
              fallbackName;
      return ReportExportBinaryDto(
        bytes: raw.bytes,
        fileName: resolvedName,
        contentType: raw.contentType.trim().isNotEmpty
            ? raw.contentType.trim()
            : 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
    } on FortuneBusinessException catch (e) {
      if (e.bizCode == -429 ||
          e.bizCode == 429 ||
          e.message.contains('频繁') ||
          e.message.contains('限流')) {
        throw FortuneBusinessException(
          bizCode: e.bizCode,
          message: '统计报表导出触发服务端频率限制（每 60 秒最多 5 次），请稍候再试',
        );
      }
      rethrow;
    }
  }

  // ===========================================================================
  // B. 分组级统计端点（6 个，均要求 groupId > 0 且受 groupVisitorPermission 门控）
  // ===========================================================================

  /// [22/30] `GET /fortune/include/{groupId}/getTotalAssets` -> `List<FortunePieVo>`。
  Future<List<FortunePieItemDto>> fetchGroupTotalAssets({
    required int groupId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(groupId, 'groupId');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/$groupId/getTotalAssets',
    );
    _ensureOk(resp, '查询分组总资产分布失败');
    return _decodeList(resp.data, FortunePieItemDto.fromJson);
  }

  /// [23/30] `GET /fortune/include/{groupId}/getTotalLiabilities` -> `List<FortunePieVo>`。
  Future<List<FortunePieItemDto>> fetchGroupTotalLiabilities({
    required int groupId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(groupId, 'groupId');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/$groupId/getTotalLiabilities',
    );
    _ensureOk(resp, '查询分组总负债分布失败');
    return _decodeList(resp.data, FortunePieItemDto.fromJson);
  }

  /// [24/30] `GET /fortune/include/{groupId}/getFortuneAssetsLiabilities` -> `FortuneAssetsLiabilitiesVo`。
  Future<InsightsAssetsLiabilitiesDto> fetchGroupAssetsLiabilities({
    required int groupId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(groupId, 'groupId');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/$groupId/getFortuneAssetsLiabilities',
    );
    _ensureOk(resp, '查询分组资产负债净值失败');
    final Map<String, Object?>? map = _asMap(resp.data);
    if (map == null) {
      return InsightsAssetsLiabilitiesDto();
    }
    return InsightsAssetsLiabilitiesDto.fromJson(map);
  }

  /// [25/30] `GET /fortune/include/{groupId}/getAssetsByAccountType` -> `List<AccountTypeAssetsVo>`。
  Future<List<AccountTypeAssetsItemDto>> fetchGroupAssetsByAccountType({
    required int groupId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(groupId, 'groupId');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/$groupId/getAssetsByAccountType',
    );
    _ensureOk(resp, '查询四类账户资产分布失败');
    return _decodeList(resp.data, AccountTypeAssetsItemDto.fromJson);
  }

  /// [26/30] `GET /fortune/include/{groupId}/getCreditCardOverview` -> `List<CreditCardVo>`。
  Future<List<CreditCardOverviewItemDto>> fetchGroupCreditCardOverview({
    required int groupId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(groupId, 'groupId');
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/$groupId/getCreditCardOverview',
    );
    _ensureOk(resp, '查询信用卡额度与使用率概览失败');
    return _decodeList(resp.data, CreditCardOverviewItemDto.fromJson);
  }

  /// [27/30] `GET /fortune/include/{groupId}/netAssetsTrend` -> `List<FortuneLineVo>`（`periodType ∈ {3: 近12月, 4: 近5年}`）。
  Future<List<FortuneLinePointDto>> fetchGroupNetAssetsTrend({
    required int groupId,
    required int periodType,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(groupId, 'groupId');
    if (periodType != 3 && periodType != 4) {
      throw ValidationFailure(
        'netAssetsTrend periodType 仅支持 3(近12月) 或 4(近5年): $periodType',
      );
    }
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/$groupId/netAssetsTrend',
      queryParameters: <String, Object?>{
        'periodType': periodType,
      },
    );
    _ensureOk(resp, '查询分组净资产走势失败');
    return _decodeList(resp.data, FortuneLinePointDto.fromJson);
  }

  // ===========================================================================
  // C. 单账户级统计端点（1 个，要求 accountId > 0 且无起止日期参数）
  // ===========================================================================

  /// [28/30] `GET /fortune/include/getAccountBalanceTrend` -> `List<FortuneLineVo>`。
  ///
  /// 【工程约束 / 防误报】
  /// 服务端 `AccountBalanceTrendQuery` 强制要求 `@NotNull @Positive Long accountId` 且无 `startDate/endDate`；
  /// 当分组下无任何可读资金账户时，上层 `StatsInsightsCubit` 短路直显「当前分组暂无资金账户」轻量空态（`0` 发包）；
  /// 若直接调用本方法但传入 `accountId <= 0`，同样在本地前置硬阻断（`0` 发包，防服务端 `400` / `103`）。
  Future<List<FortuneLinePointDto>> fetchAccountBalanceTrend({
    required int accountId,
    required int periodType,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupVisitor(targetGroupRole: targetGroupRole);
    _requirePositiveId(accountId, 'accountId');
    if (periodType != 3 && periodType != 4) {
      throw ValidationFailure(
        'getAccountBalanceTrend periodType 仅支持 3(近12月) 或 4(近5年): $periodType',
      );
    }
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getAccountBalanceTrend',
      queryParameters: <String, Object?>{
        'accountId': accountId,
        'periodType': periodType,
      },
    );
    _ensureOk(resp, '查询单账户历史余额走势失败');
    return _decodeList(resp.data, FortuneLinePointDto.fromJson);
  }

  // ===========================================================================
  // D. 已登录全局口径与默认显隐配置端点（2 个，仅要求已认证会话）
  // ===========================================================================

  /// [29/30] `GET /fortune/include/getDisplayConfig` -> `"true"` | `"false"`（`sys.account.display` 原始布尔字符串）。
  Future<String> fetchDisplayConfig({
    required OrthogonalRbacAuthorizer authorizer,
  }) async {
    _requireAuthenticated(authorizer);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getDisplayConfig',
    );
    _ensureOk(resp, '读取全局默认资产显隐配置失败');
    final String raw = resp.data?.toString().trim().toLowerCase() ?? 'true';
    return raw == 'false' ? 'false' : 'true';
  }

  /// [30/30] `GET /fortune/include/getIncludePolicy` -> `IncludePolicyVo(excludeTransferFromExpense, excludeLoanFromExpense, includeUnconfirmed)`。
  Future<IncludePolicyRuleDto> fetchIncludePolicy({
    required OrthogonalRbacAuthorizer authorizer,
  }) async {
    _requireAuthenticated(authorizer);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/include/getIncludePolicy',
    );
    _ensureOk(resp, '读取服务端统计口径契约失败');
    final Map<String, Object?>? map = _asMap(resp.data);
    if (map == null) {
      return const IncludePolicyRuleDto(
        excludeTransferFromExpense: true,
        excludeLoanFromExpense: true,
        includeUnconfirmed: false,
      );
    }
    return IncludePolicyRuleDto.fromJson(map);
  }

  /// 组合拉取 `[30/30] getIncludePolicy` + `[29/30] getDisplayConfig` 构建 `#16 include_policy` 快照。
  Future<IncludePolicySnapshotDto> fetchCombinedIncludePolicySnapshot({
    required OrthogonalRbacAuthorizer authorizer,
  }) async {
    final IncludePolicyRuleDto rule =
        await fetchIncludePolicy(authorizer: authorizer);
    final String displayRaw =
        await fetchDisplayConfig(authorizer: authorizer);
    return IncludePolicySnapshotDto(
      excludeTransferFromExpense: rule.excludeTransferFromExpense,
      excludeLoanFromExpense: rule.excludeLoanFromExpense,
      includeUnconfirmed: rule.includeUnconfirmed,
      displayConfigRawString: displayRaw,
    );
  }
}

void _requireAuthenticated(OrthogonalRbacAuthorizer authorizer) {
  if (!authorizer.isAuthenticated) {
    throw const RbacPermissionDeniedException(
      requiredPermission: 'authenticated',
      message: '未登录会话禁止查询统计洞察配置',
    );
  }
}

void _requirePositiveId(int id, String fieldName) {
  if (id <= 0) {
    throw ValidationFailure('$fieldName 必须为正整数，当前传入: $id');
  }
}

void _validateSupportedYear(int year, String fieldName) {
  if (year < StatsInsightsApiService.minSupportedYear ||
      year > StatsInsightsApiService.maxSupportedYear) {
    throw ValidationFailure(
      '$fieldName 必须介于 ${StatsInsightsApiService.minSupportedYear}..${StatsInsightsApiService.maxSupportedYear}，当前传入: $year',
    );
  }
}

void _validatePositiveIdList(List<int> ids, String fieldName) {
  if (ids.length > InsightsIncludeFilter.maxIdCollectionSize) {
    throw ValidationFailure(
      '$fieldName 筛选数量不得超过 ${InsightsIncludeFilter.maxIdCollectionSize} 项（当前 ${ids.length} 项）',
    );
  }
  for (final int id in ids) {
    if (id <= 0) {
      throw ValidationFailure('$fieldName 仅允许正整数 ID，非法元素: $id');
    }
  }
}

DateTime _parseStrictLocalDate(String raw, String fieldName) {
  if (!ServerClockFormatter.localDateRegex.hasMatch(raw)) {
    throw ValidationFailure('$fieldName 必须为 yyyy-MM-dd 格式: $raw');
  }
  final List<String> parts = raw.split('-');
  final int y = int.parse(parts[0]);
  final int m = int.parse(parts[1]);
  final int d = int.parse(parts[2]);
  final DateTime dt = DateTime.utc(y, m, d);
  if (dt.year != y || dt.month != m || dt.day != d) {
    throw ValidationFailure('$fieldName 包含不存在的自然日: $raw');
  }
  return dt;
}

void _ensureOk(FortuneApiResponse<Object?> resp, String fallbackMsg) {
  if (resp.code != FortuneBizCodes.success) {
    throw FortuneBusinessException(
      bizCode: resp.code,
      message: resp.message.trim().isNotEmpty ? resp.message.trim() : fallbackMsg,
    );
  }
}

String? _extractFileNameFromDisposition(String? header) {
  if (header == null || header.trim().isEmpty) {
    return null;
  }
  final RegExp utf8Match =
      RegExp(r"filename\*=UTF-8''([^;\s]+)", caseSensitive: false);
  final RegExpMatch? m1 = utf8Match.firstMatch(header);
  if (m1 != null) {
    return Uri.decodeFull(m1.group(1)!.replaceAll('"', '').trim());
  }
  final RegExp plainMatch =
      RegExp('filename="?([^";]+)"?', caseSensitive: false);
  final RegExpMatch? m2 = plainMatch.firstMatch(header);
  if (m2 != null) {
    return m2.group(1)!.trim();
  }
  return null;
}

String? _cleanStr(String? raw) {
  if (raw == null) {
    return null;
  }
  final String t = raw.trim();
  return t.isEmpty ? null : t;
}

String _str(Object? raw, {String fallback = ''}) {
  final String t = raw?.toString().trim() ?? '';
  return t.isEmpty ? fallback : t;
}

int? _optInt(Object? raw) {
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

bool _bool(Object? raw, {required bool fallback}) {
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

DecimalMoney _money(Object? raw) {
  if (raw == null) {
    return DecimalMoney.zero;
  }
  return DecimalMoney.tryParse(raw.toString().trim()) ?? DecimalMoney.zero;
}

Decimal _decimal(Object? raw) {
  if (raw == null) {
    return Decimal.zero;
  }
  return Decimal.tryParse(raw.toString().trim()) ?? Decimal.zero;
}

Map<String, Object?>? _asMap(Object? raw) {
  if (raw is Map) {
    return raw.map(
      (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
    );
  }
  return null;
}

List<T> _decodeList<T>(
  Object? raw,
  T Function(Map<String, Object?> json) decoder,
) {
  if (raw is! Iterable) {
    return <T>[];
  }
  final List<T> out = <T>[];
  for (final Object? item in raw) {
    final Map<String, Object?>? m = _asMap(item);
    if (m != null) {
      out.add(decoder(m));
    }
  }
  return out;
}

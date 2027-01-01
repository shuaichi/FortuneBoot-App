import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/stats_insights/data/stats_card_catalog.dart';
import 'package:fortuneboot/features/stats_insights/data/stats_insights_models_and_service.dart';
import 'package:fortuneboot/features/stats_insights/modals/calendar_day_drawer_modal.dart';
import 'package:meta/meta.dart';

/// 统计洞察模块内部三子页路由枚举（主舞台 9 卡看板 / View 6.1 收支日历与热力图 / View 6.2 多维深度洞察）。
enum InsightsSubViewTab {
  mainStage('收支结构', 'Breakdown'),
  calendarAndHeatmap('日历热力', 'Calendar'),
  deepReports('净值与借贷', 'Net Worth');

  const InsightsSubViewTab(this.labelZh, this.labelEn);

  final String labelZh;
  final String labelEn;

  String labelForLocale(String? languageCode) =>
      CompiledLocaleCatalog.t(languageCode, 'enum.insights_tab.$name');
}

/// View 6.2 深度洞察多维排行榜当前激活维度。
enum InsightsRankingDimension {
  category('收支分类', 'By Category'),
  tag('交易标签', 'By Tag'),
  payee('交易对象', 'By Payee'),
  member('账本成员', 'By Member'),
  account('资金账户', 'By Account'),
  billType('账单类型', 'By Type'),
  billRank('大额单笔', 'Top Bills'),
  periodCompare('期间对比', 'Period Compare');

  const InsightsRankingDimension(this.labelZh, this.labelEn);

  final String labelZh;
  final String labelEn;

  String labelForLocale(String? languageCode) =>
      CompiledLocaleCatalog.t(languageCode, 'enum.insights_dim.$name');
}

/// 统计洞察完整状态快照（100% 不可变 `Equatable`，承载全部 30 个 `FortuneIncludeRest` 端点数据与分域加载状态）。
@immutable
class StatsInsightsState extends Equatable {
  StatsInsightsState({
    this.activeTab = InsightsSubViewTab.mainStage,
    StatsLayoutConfig? layoutConfig,
    this.isLayoutEditing = false,
    this.monthStartDay = 1,
    this.baseCurrency = 'CNY',
    this.startDate = '2026-12-01',
    this.endDate = '2026-12-31',
    this.periodMode = 1,
    this.selectedDirectionBillType = 1,
    this.trendTimeGranularity = 2,
    this.activeDimension = InsightsRankingDimension.category,
    this.compareType = 1,
    this.rankTopN = 10,
    this.exportReportType = 1,
    this.isExportingReport = false,
    this.lastExportStatusMessage,
    this.overviewPhase = ModuleLoadPhase.loadingSkeleton,
    this.overviewError,
    this.calendarPhase = ModuleLoadPhase.loadingSkeleton,
    this.calendarError,
    this.calendarValidationError,
    this.deepInsightsPhase = ModuleLoadPhase.loadingSkeleton,
    this.deepInsightsError,
    this.assetsPhase = ModuleLoadPhase.loadingSkeleton,
    this.assetsError,
    this.accountTrendPhase = ModuleLoadPhase.loadingSkeleton,
    this.accountTrendError,
    this.isOfflinePreview = false,
    InsightsBillStatisticsDto? billStatistics,
    InsightsDashboardSnapshotDto? dashboardSnapshot,
    List<FortuneLinePointDto> incomeTrends = const <FortuneLinePointDto>[],
    List<FortuneLinePointDto> expenseTrends = const <FortuneLinePointDto>[],
    List<FortuneLinePointDto> dateIncludeSeries = const <FortuneLinePointDto>[],
    List<FortunePieItemDto> categoryExpense = const <FortunePieItemDto>[],
    List<FortunePieItemDto> categoryIncome = const <FortunePieItemDto>[],
    List<FortuneBarItemDto> tagExpense = const <FortuneBarItemDto>[],
    List<FortuneBarItemDto> tagIncome = const <FortuneBarItemDto>[],
    List<FortunePieItemDto> payeeExpense = const <FortunePieItemDto>[],
    List<FortunePieItemDto> payeeIncome = const <FortunePieItemDto>[],
    List<FortuneBarItemDto> memberInclude = const <FortuneBarItemDto>[],
    List<AccountIncludeItemDto> accountInclude =
        const <AccountIncludeItemDto>[],
    List<BillTypeDistributionItemDto> billTypeDistribution =
        const <BillTypeDistributionItemDto>[],
    List<FortuneBarItemDto> billRank = const <FortuneBarItemDto>[],
    List<BillCompareItemDto> billCompare = const <BillCompareItemDto>[],
    LoanOverviewDto? loanOverview,
    this.orderV2Summary,
    List<FinanceProfitItemDto> financeProfits =
        const <FinanceProfitItemDto>[],
    this.calendarGranularity = 1,
    this.calendarYear = 2026,
    this.calendarMonth = 12,
    this.calendarStartYear = 2022,
    this.calendarEndYear = 2026,
    IncomeExpenseCalendarDto? calendarData,
    MonthlyCalendarGridSpec? monthlyGridSpec,
    this.heatmapYear = 2026,
    this.heatmapBillType,
    List<HeatmapDayDto> heatmapRawDays = const <HeatmapDayDto>[],
    AnnualIsoHeatmapGridSpec? heatmapGridSpec,
    this.heatmapInspectByWeek = false,
    this.heatmapSelectedMonth = 12,
    this.heatmapSelectedWeekColumn = 0,
    this.heatmapFocusedIsoDate,
    InsightsAssetsLiabilitiesDto? groupAssetsLiabilities,
    List<FortunePieItemDto> groupTotalAssetsPie = const <FortunePieItemDto>[],
    List<FortunePieItemDto> groupTotalLiabilitiesPie =
        const <FortunePieItemDto>[],
    List<AccountTypeAssetsItemDto> assetsByAccountType =
        const <AccountTypeAssetsItemDto>[],
    List<CreditCardOverviewItemDto> creditCardOverviews =
        const <CreditCardOverviewItemDto>[],
    this.netAssetsPeriodType = 3,
    List<FortuneLinePointDto> netAssetsTrend = const <FortuneLinePointDto>[],
    List<EnabledAccountOptionDto> groupAccounts =
        const <EnabledAccountOptionDto>[],
    this.selectedTrendAccountId,
    this.accountTrendPeriodType = 3,
    List<FortuneLinePointDto> accountBalanceTrend =
        const <FortuneLinePointDto>[],
    this.includePolicySnapshot = IncludePolicySnapshotDto.defaultContract,
    BookFilterDictionariesSnapshot? dictionariesSnapshot,
  })  : layoutConfig = layoutConfig ?? StatsCardCatalog.defaultConfig,
        billStatistics = billStatistics ?? InsightsBillStatisticsDto(),
        dashboardSnapshot = dashboardSnapshot ?? InsightsDashboardSnapshotDto(),
        incomeTrends = List<FortuneLinePointDto>.unmodifiable(incomeTrends),
        expenseTrends = List<FortuneLinePointDto>.unmodifiable(expenseTrends),
        dateIncludeSeries =
            List<FortuneLinePointDto>.unmodifiable(dateIncludeSeries),
        categoryExpense = List<FortunePieItemDto>.unmodifiable(categoryExpense),
        categoryIncome = List<FortunePieItemDto>.unmodifiable(categoryIncome),
        tagExpense = List<FortuneBarItemDto>.unmodifiable(tagExpense),
        tagIncome = List<FortuneBarItemDto>.unmodifiable(tagIncome),
        payeeExpense = List<FortunePieItemDto>.unmodifiable(payeeExpense),
        payeeIncome = List<FortunePieItemDto>.unmodifiable(payeeIncome),
        memberInclude = List<FortuneBarItemDto>.unmodifiable(memberInclude),
        accountInclude =
            List<AccountIncludeItemDto>.unmodifiable(accountInclude),
        billTypeDistribution = List<BillTypeDistributionItemDto>.unmodifiable(
          billTypeDistribution,
        ),
        billRank = List<FortuneBarItemDto>.unmodifiable(billRank),
        billCompare = List<BillCompareItemDto>.unmodifiable(billCompare),
        loanOverview = loanOverview ?? LoanOverviewDto(),
        financeProfits =
            List<FinanceProfitItemDto>.unmodifiable(financeProfits),
        calendarData = calendarData ??
            IncomeExpenseCalendarDto(granularity: calendarGranularity),
        monthlyGridSpec = monthlyGridSpec ??
            MonthlyCalendarGridSpec.build(
              year: calendarYear,
              month: calendarMonth,
            ),
        heatmapRawDays = List<HeatmapDayDto>.unmodifiable(heatmapRawDays),
        heatmapGridSpec = heatmapGridSpec ??
            AnnualIsoHeatmapGridSpec.build(year: heatmapYear),
        groupAssetsLiabilities =
            groupAssetsLiabilities ?? InsightsAssetsLiabilitiesDto(),
        groupTotalAssetsPie =
            List<FortunePieItemDto>.unmodifiable(groupTotalAssetsPie),
        groupTotalLiabilitiesPie =
            List<FortunePieItemDto>.unmodifiable(groupTotalLiabilitiesPie),
        assetsByAccountType =
            List<AccountTypeAssetsItemDto>.unmodifiable(assetsByAccountType),
        creditCardOverviews = List<CreditCardOverviewItemDto>.unmodifiable(
          creditCardOverviews,
        ),
        netAssetsTrend = List<FortuneLinePointDto>.unmodifiable(netAssetsTrend),
        groupAccounts =
            List<EnabledAccountOptionDto>.unmodifiable(groupAccounts),
        accountBalanceTrend =
            List<FortuneLinePointDto>.unmodifiable(accountBalanceTrend),
        dictionariesSnapshot =
            dictionariesSnapshot ?? BookFilterDictionariesSnapshot.empty;

  final InsightsSubViewTab activeTab;
  final StatsLayoutConfig layoutConfig;
  final bool isLayoutEditing;
  final int monthStartDay;
  final String baseCurrency;
  final String startDate;
  final String endDate;

  /// `1 = 本账期/本月`, `2 = 本年`, `3 = 自定义区间`。
  final int periodMode;

  /// `1 = 支出向`, `2 = 收入向`。
  final int selectedDirectionBillType;

  /// `1 = 近7天`, `2 = 近30天`, `3 = 近12月`, `4 = 按年`。
  final int trendTimeGranularity;

  final InsightsRankingDimension activeDimension;

  /// `1 = 按月对比`, `2 = 按年对比`。
  final int compareType;
  final int rankTopN;

  /// `1 = 月报`, `2 = 年报`, `3 = 自定义报表`。
  final int exportReportType;
  final bool isExportingReport;
  final String? lastExportStatusMessage;

  final ModuleLoadPhase overviewPhase;
  final String? overviewError;
  final ModuleLoadPhase calendarPhase;
  final String? calendarError;
  final String? calendarValidationError;
  final ModuleLoadPhase deepInsightsPhase;
  final String? deepInsightsError;
  final ModuleLoadPhase assetsPhase;
  final String? assetsError;
  final ModuleLoadPhase accountTrendPhase;
  final String? accountTrendError;
  final bool isOfflinePreview;

  final InsightsBillStatisticsDto billStatistics;
  final InsightsDashboardSnapshotDto dashboardSnapshot;
  final List<FortuneLinePointDto> incomeTrends;
  final List<FortuneLinePointDto> expenseTrends;
  final List<FortuneLinePointDto> dateIncludeSeries;
  final List<FortunePieItemDto> categoryExpense;
  final List<FortunePieItemDto> categoryIncome;
  final List<FortuneBarItemDto> tagExpense;
  final List<FortuneBarItemDto> tagIncome;
  final List<FortunePieItemDto> payeeExpense;
  final List<FortunePieItemDto> payeeIncome;
  final List<FortuneBarItemDto> memberInclude;
  final List<AccountIncludeItemDto> accountInclude;
  final List<BillTypeDistributionItemDto> billTypeDistribution;
  final List<FortuneBarItemDto> billRank;
  final List<BillCompareItemDto> billCompare;
  final LoanOverviewDto loanOverview;
  final FinanceOrderV2SummaryDto? orderV2Summary;
  final List<FinanceProfitItemDto> financeProfits;

  /// View 6.1 收支日历：`1 = 按日`, `2 = 按月`, `3 = 按年`。
  final int calendarGranularity;
  final int calendarYear;
  final int calendarMonth;
  final int calendarStartYear;
  final int calendarEndYear;
  final IncomeExpenseCalendarDto calendarData;
  final MonthlyCalendarGridSpec monthlyGridSpec;

  /// View 6.1 年度热力图。
  final int heatmapYear;
  final int? heatmapBillType;
  final List<HeatmapDayDto> heatmapRawDays;
  final AnnualIsoHeatmapGridSpec heatmapGridSpec;
  final bool heatmapInspectByWeek;
  final int heatmapSelectedMonth;
  final int heatmapSelectedWeekColumn;
  final String? heatmapFocusedIsoDate;

  /// View 6.2 分组级资产负债净值与信用卡概览。
  final InsightsAssetsLiabilitiesDto groupAssetsLiabilities;
  final List<FortunePieItemDto> groupTotalAssetsPie;
  final List<FortunePieItemDto> groupTotalLiabilitiesPie;
  final List<AccountTypeAssetsItemDto> assetsByAccountType;
  final List<CreditCardOverviewItemDto> creditCardOverviews;
  final int netAssetsPeriodType;
  final List<FortuneLinePointDto> netAssetsTrend;

  /// View 6.2 单账户历史余额走势（空账户短路零发包）。
  final List<EnabledAccountOptionDto> groupAccounts;
  final int? selectedTrendAccountId;
  final int accountTrendPeriodType;
  final List<FortuneLinePointDto> accountBalanceTrend;

  /// 全局统计口径契约与 `sys.account.display` 快照。
  final IncludePolicySnapshotDto includePolicySnapshot;
  final BookFilterDictionariesSnapshot dictionariesSnapshot;

  bool get isIncomeDirection => selectedDirectionBillType == 2;

  String get currencySymbol => resolveCurrencySymbol(baseCurrency);

  List<FortunePieItemDto> get activeCategories =>
      isIncomeDirection ? categoryIncome : categoryExpense;

  List<FortuneBarItemDto> get activeTags =>
      isIncomeDirection ? tagIncome : tagExpense;

  List<FortunePieItemDto> get activePayees =>
      isIncomeDirection ? payeeIncome : payeeExpense;

  bool get hasDualSourceGovernanceWarning =>
      loanOverview.hasGovernanceAlerts ||
      (orderV2Summary?.reviewRequiredCount ?? 0) > 0 ||
      (orderV2Summary?.orphanLegacyBillCount ?? 0) > 0;

  static String resolveCurrencySymbol(String isoCode) {
    String clean = isoCode.trim().toUpperCase();
    if ((clean.startsWith('CURRENCY_') || clean.startsWith('CURRENCY-')) &&
        clean.length > 9) {
      clean = clean.substring(9).trim();
    } else if (clean.startsWith('CURRENCY') && clean.length >= 11) {
      clean = clean.substring(8).trim();
    }
    return switch (clean) {
      '' || 'CNY' || 'CNH' || 'RMB' => '¥',
      'USD' => r'$',
      'EUR' => '€',
      'GBP' => '£',
      'HKD' => r'HK$',
      'JPY' => 'JP¥',
      'TWD' => r'NT$',
      'SGD' => r'S$',
      'AUD' => r'A$',
      'CAD' => r'CA$',
      'NZD' => r'NZ$',
      'KRW' => '₩',
      'THB' => '฿',
      final String other => other,
    };
  }

  StatsInsightsState copyWith({
    InsightsSubViewTab? activeTab,
    StatsLayoutConfig? layoutConfig,
    bool? isLayoutEditing,
    int? monthStartDay,
    String? baseCurrency,
    String? startDate,
    String? endDate,
    int? periodMode,
    int? selectedDirectionBillType,
    int? trendTimeGranularity,
    InsightsRankingDimension? activeDimension,
    int? compareType,
    int? rankTopN,
    int? exportReportType,
    bool? isExportingReport,
    String? lastExportStatusMessage,
    bool clearExportStatusMessage = false,
    ModuleLoadPhase? overviewPhase,
    String? overviewError,
    bool clearOverviewError = false,
    ModuleLoadPhase? calendarPhase,
    String? calendarError,
    bool clearCalendarError = false,
    String? calendarValidationError,
    bool clearCalendarValidationError = false,
    ModuleLoadPhase? deepInsightsPhase,
    String? deepInsightsError,
    bool clearDeepInsightsError = false,
    ModuleLoadPhase? assetsPhase,
    String? assetsError,
    bool clearAssetsError = false,
    ModuleLoadPhase? accountTrendPhase,
    String? accountTrendError,
    bool clearAccountTrendError = false,
    bool? isOfflinePreview,
    InsightsBillStatisticsDto? billStatistics,
    InsightsDashboardSnapshotDto? dashboardSnapshot,
    List<FortuneLinePointDto>? incomeTrends,
    List<FortuneLinePointDto>? expenseTrends,
    List<FortuneLinePointDto>? dateIncludeSeries,
    List<FortunePieItemDto>? categoryExpense,
    List<FortunePieItemDto>? categoryIncome,
    List<FortuneBarItemDto>? tagExpense,
    List<FortuneBarItemDto>? tagIncome,
    List<FortunePieItemDto>? payeeExpense,
    List<FortunePieItemDto>? payeeIncome,
    List<FortuneBarItemDto>? memberInclude,
    List<AccountIncludeItemDto>? accountInclude,
    List<BillTypeDistributionItemDto>? billTypeDistribution,
    List<FortuneBarItemDto>? billRank,
    List<BillCompareItemDto>? billCompare,
    LoanOverviewDto? loanOverview,
    FinanceOrderV2SummaryDto? orderV2Summary,
    bool clearOrderV2Summary = false,
    List<FinanceProfitItemDto>? financeProfits,
    int? calendarGranularity,
    int? calendarYear,
    int? calendarMonth,
    int? calendarStartYear,
    int? calendarEndYear,
    IncomeExpenseCalendarDto? calendarData,
    MonthlyCalendarGridSpec? monthlyGridSpec,
    int? heatmapYear,
    int? heatmapBillType,
    bool clearHeatmapBillType = false,
    List<HeatmapDayDto>? heatmapRawDays,
    AnnualIsoHeatmapGridSpec? heatmapGridSpec,
    bool? heatmapInspectByWeek,
    int? heatmapSelectedMonth,
    int? heatmapSelectedWeekColumn,
    String? heatmapFocusedIsoDate,
    InsightsAssetsLiabilitiesDto? groupAssetsLiabilities,
    List<FortunePieItemDto>? groupTotalAssetsPie,
    List<FortunePieItemDto>? groupTotalLiabilitiesPie,
    List<AccountTypeAssetsItemDto>? assetsByAccountType,
    List<CreditCardOverviewItemDto>? creditCardOverviews,
    int? netAssetsPeriodType,
    List<FortuneLinePointDto>? netAssetsTrend,
    List<EnabledAccountOptionDto>? groupAccounts,
    int? selectedTrendAccountId,
    bool clearSelectedTrendAccountId = false,
    int? accountTrendPeriodType,
    List<FortuneLinePointDto>? accountBalanceTrend,
    IncludePolicySnapshotDto? includePolicySnapshot,
    BookFilterDictionariesSnapshot? dictionariesSnapshot,
  }) {
    return StatsInsightsState(
      activeTab: activeTab ?? this.activeTab,
      layoutConfig: layoutConfig ?? this.layoutConfig,
      isLayoutEditing: isLayoutEditing ?? this.isLayoutEditing,
      monthStartDay: monthStartDay ?? this.monthStartDay,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      periodMode: periodMode ?? this.periodMode,
      selectedDirectionBillType:
          selectedDirectionBillType ?? this.selectedDirectionBillType,
      trendTimeGranularity: trendTimeGranularity ?? this.trendTimeGranularity,
      activeDimension: activeDimension ?? this.activeDimension,
      compareType: compareType ?? this.compareType,
      rankTopN: rankTopN ?? this.rankTopN,
      exportReportType: exportReportType ?? this.exportReportType,
      isExportingReport: isExportingReport ?? this.isExportingReport,
      lastExportStatusMessage: clearExportStatusMessage
          ? null
          : (lastExportStatusMessage ?? this.lastExportStatusMessage),
      overviewPhase: overviewPhase ?? this.overviewPhase,
      overviewError:
          clearOverviewError ? null : (overviewError ?? this.overviewError),
      calendarPhase: calendarPhase ?? this.calendarPhase,
      calendarError:
          clearCalendarError ? null : (calendarError ?? this.calendarError),
      calendarValidationError: clearCalendarValidationError
          ? null
          : (calendarValidationError ?? this.calendarValidationError),
      deepInsightsPhase: deepInsightsPhase ?? this.deepInsightsPhase,
      deepInsightsError: clearDeepInsightsError
          ? null
          : (deepInsightsError ?? this.deepInsightsError),
      assetsPhase: assetsPhase ?? this.assetsPhase,
      assetsError: clearAssetsError ? null : (assetsError ?? this.assetsError),
      accountTrendPhase: accountTrendPhase ?? this.accountTrendPhase,
      accountTrendError: clearAccountTrendError
          ? null
          : (accountTrendError ?? this.accountTrendError),
      isOfflinePreview: isOfflinePreview ?? this.isOfflinePreview,
      billStatistics: billStatistics ?? this.billStatistics,
      dashboardSnapshot: dashboardSnapshot ?? this.dashboardSnapshot,
      incomeTrends: incomeTrends ?? this.incomeTrends,
      expenseTrends: expenseTrends ?? this.expenseTrends,
      dateIncludeSeries: dateIncludeSeries ?? this.dateIncludeSeries,
      categoryExpense: categoryExpense ?? this.categoryExpense,
      categoryIncome: categoryIncome ?? this.categoryIncome,
      tagExpense: tagExpense ?? this.tagExpense,
      tagIncome: tagIncome ?? this.tagIncome,
      payeeExpense: payeeExpense ?? this.payeeExpense,
      payeeIncome: payeeIncome ?? this.payeeIncome,
      memberInclude: memberInclude ?? this.memberInclude,
      accountInclude: accountInclude ?? this.accountInclude,
      billTypeDistribution: billTypeDistribution ?? this.billTypeDistribution,
      billRank: billRank ?? this.billRank,
      billCompare: billCompare ?? this.billCompare,
      loanOverview: loanOverview ?? this.loanOverview,
      orderV2Summary:
          clearOrderV2Summary ? null : (orderV2Summary ?? this.orderV2Summary),
      financeProfits: financeProfits ?? this.financeProfits,
      calendarGranularity: calendarGranularity ?? this.calendarGranularity,
      calendarYear: calendarYear ?? this.calendarYear,
      calendarMonth: calendarMonth ?? this.calendarMonth,
      calendarStartYear: calendarStartYear ?? this.calendarStartYear,
      calendarEndYear: calendarEndYear ?? this.calendarEndYear,
      calendarData: calendarData ?? this.calendarData,
      monthlyGridSpec: monthlyGridSpec ?? this.monthlyGridSpec,
      heatmapYear: heatmapYear ?? this.heatmapYear,
      heatmapBillType:
          clearHeatmapBillType ? null : (heatmapBillType ?? this.heatmapBillType),
      heatmapRawDays: heatmapRawDays ?? this.heatmapRawDays,
      heatmapGridSpec: heatmapGridSpec ?? this.heatmapGridSpec,
      heatmapInspectByWeek: heatmapInspectByWeek ?? this.heatmapInspectByWeek,
      heatmapSelectedMonth: heatmapSelectedMonth ?? this.heatmapSelectedMonth,
      heatmapSelectedWeekColumn:
          heatmapSelectedWeekColumn ?? this.heatmapSelectedWeekColumn,
      heatmapFocusedIsoDate:
          heatmapFocusedIsoDate ?? this.heatmapFocusedIsoDate,
      groupAssetsLiabilities:
          groupAssetsLiabilities ?? this.groupAssetsLiabilities,
      groupTotalAssetsPie: groupTotalAssetsPie ?? this.groupTotalAssetsPie,
      groupTotalLiabilitiesPie:
          groupTotalLiabilitiesPie ?? this.groupTotalLiabilitiesPie,
      assetsByAccountType: assetsByAccountType ?? this.assetsByAccountType,
      creditCardOverviews: creditCardOverviews ?? this.creditCardOverviews,
      netAssetsPeriodType: netAssetsPeriodType ?? this.netAssetsPeriodType,
      netAssetsTrend: netAssetsTrend ?? this.netAssetsTrend,
      groupAccounts: groupAccounts ?? this.groupAccounts,
      selectedTrendAccountId: clearSelectedTrendAccountId
          ? null
          : (selectedTrendAccountId ?? this.selectedTrendAccountId),
      accountTrendPeriodType:
          accountTrendPeriodType ?? this.accountTrendPeriodType,
      accountBalanceTrend: accountBalanceTrend ?? this.accountBalanceTrend,
      includePolicySnapshot:
          includePolicySnapshot ?? this.includePolicySnapshot,
      dictionariesSnapshot: dictionariesSnapshot ?? this.dictionariesSnapshot,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        activeTab,
        layoutConfig,
        isLayoutEditing,
        monthStartDay,
        baseCurrency,
        startDate,
        endDate,
        periodMode,
        selectedDirectionBillType,
        trendTimeGranularity,
        activeDimension,
        compareType,
        rankTopN,
        exportReportType,
        isExportingReport,
        lastExportStatusMessage,
        overviewPhase,
        overviewError,
        calendarPhase,
        calendarError,
        calendarValidationError,
        deepInsightsPhase,
        deepInsightsError,
        assetsPhase,
        assetsError,
        accountTrendPhase,
        accountTrendError,
        isOfflinePreview,
        billStatistics,
        dashboardSnapshot,
        incomeTrends,
        expenseTrends,
        dateIncludeSeries,
        categoryExpense,
        categoryIncome,
        tagExpense,
        tagIncome,
        payeeExpense,
        payeeIncome,
        memberInclude,
        accountInclude,
        billTypeDistribution,
        billRank,
        billCompare,
        loanOverview,
        orderV2Summary,
        financeProfits,
        calendarGranularity,
        calendarYear,
        calendarMonth,
        calendarStartYear,
        calendarEndYear,
        calendarData,
        monthlyGridSpec,
        heatmapYear,
        heatmapBillType,
        heatmapRawDays,
        heatmapGridSpec,
        heatmapInspectByWeek,
        heatmapSelectedMonth,
        heatmapSelectedWeekColumn,
        heatmapFocusedIsoDate,
        groupAssetsLiabilities,
        groupTotalAssetsPie,
        groupTotalLiabilitiesPie,
        assetsByAccountType,
        creditCardOverviews,
        netAssetsPeriodType,
        netAssetsTrend,
        groupAccounts,
        selectedTrendAccountId,
        accountTrendPeriodType,
        accountBalanceTrend,
        includePolicySnapshot,
        dictionariesSnapshot,
      ];
}

/// `L2` `stats_insights` 全量 30 维统计洞察协调控制器（同时实现 `L3 CardLayoutPreferencesResetPort`）。
class StatsInsightsCubit extends Cubit<StatsInsightsState>
    implements CardLayoutPreferencesResetPort, MonthStartDaySyncPort {
  StatsInsightsCubit({
    required StatsInsightsApiService apiService,
    required ActiveScopeCubit activeScopeCubit,
    StatsInsightsModalsApiService? modalsApiService,
    StatsPreferencesStore? preferencesStore,
    FinanceOrderSummaryLookupPort? orderSummaryLookupPort,
    GroupEnabledAccountsLookupPort? accountsLookupPort,
    BookFilterDictionariesLookupPort? dictionariesLookupPort,
    DocumentExportPort? documentExportPort,
    BillStreamCoordinationCubit? coordinationCubit,
    BusinessModalHostCubit? modalHostCubit,
    MaskedToastController? toastController,
    DateTime Function()? utcClockProvider,
    bool autoLoadOnInit = true,
  })  : _apiService = apiService,
        _activeScopeCubit = activeScopeCubit,
        _modalsApiService = modalsApiService,
        _preferencesStore = preferencesStore ?? StatsPreferencesStore(),
        _orderSummaryLookupPort = orderSummaryLookupPort,
        _accountsLookupPort = accountsLookupPort,
        _dictionariesLookupPort = dictionariesLookupPort,
        _documentExportPort = documentExportPort,
        _coordinationCubit = coordinationCubit,
        _modalHostCubit = modalHostCubit,
        _toastController = toastController,
        _utcClockProvider = utcClockProvider ?? (() => DateTime.now().toUtc()),
        super(StatsInsightsState()) {
    _scopeSub = _activeScopeCubit.stream.listen(_onScopeChanged);
    _coordSub = _coordinationCubit?.stream.listen(_onCoordinationSignal);
    if (autoLoadOnInit) {
      unawaited(initializeAndRefresh());
    }
  }

  final StatsInsightsApiService _apiService;
  final ActiveScopeCubit _activeScopeCubit;
  final StatsInsightsModalsApiService? _modalsApiService;
  final StatsPreferencesStore _preferencesStore;
  final FinanceOrderSummaryLookupPort? _orderSummaryLookupPort;
  final GroupEnabledAccountsLookupPort? _accountsLookupPort;
  final BookFilterDictionariesLookupPort? _dictionariesLookupPort;
  final DocumentExportPort? _documentExportPort;
  final BillStreamCoordinationCubit? _coordinationCubit;
  final BusinessModalHostCubit? _modalHostCubit;
  final MaskedToastController? _toastController;
  final DateTime Function() _utcClockProvider;

  StreamSubscription<ActiveScopeState>? _scopeSub;
  StreamSubscription<BillStreamCoordinationState>? _coordSub;
  int _lastObservedScopeRevision = -1;
  int _lastObservedBookMutationCounter = 0;
  int _loadGeneration = 0;

  void _onScopeChanged(ActiveScopeState nextScope) {
    final int rev = nextScope.snapshot.scopeRevision;
    if (rev == _lastObservedScopeRevision) {
      return;
    }
    _lastObservedScopeRevision = rev;
    unawaited(refreshAllInsights());
  }

  void _onCoordinationSignal(BillStreamCoordinationState signal) {
    if (signal.bookMutationCounter != _lastObservedBookMutationCounter) {
      _lastObservedBookMutationCounter = signal.bookMutationCounter;
      final int? currentBookId = _activeScopeCubit.state.snapshot.bookId;
      if (currentBookId != null && signal.lastMutatedBookId == currentBookId) {
        unawaited(refreshAllInsights());
      }
    }
  }

  bool _isStale(int gen, int expectedEpoch, int expectedRevision) {
    if (isClosed || gen != _loadGeneration) {
      return true;
    }
    final RequestScopeSnapshot cur = _activeScopeCubit.state.snapshot;
    return cur.sessionEpoch != expectedEpoch ||
        cur.scopeRevision != expectedRevision;
  }

  /// 冷启动水合 9 卡持久化布局（自动归一化固定 `moreReports` 置底）并拉取统计洞察数据。
  Future<void> initializeAndRefresh() async {
    final StatsLayoutConfig savedLayout =
        await _preferencesStore.readLayoutConfig();
    final int savedStartDay =
        await _preferencesStore.readBillingMonthStartDay();
    if (isClosed) {
      return;
    }
    final String tz = _activeScopeCubit.state.snapshot.serverTimezone;
    final ({
      String startDate,
      String endDate,
      int year,
      int month,
    }) cycle = _computeBillingPeriod(
      monthStartDay: savedStartDay,
      serverTimezone: tz,
    );
    emit(
      state.copyWith(
        layoutConfig: savedLayout,
        monthStartDay: savedStartDay,
        startDate: cycle.startDate,
        endDate: cycle.endDate,
        calendarYear: cycle.year,
        calendarMonth: cycle.month,
        calendarStartYear: (cycle.year - 4).clamp(1900, 2100),
        calendarEndYear: cycle.year,
        heatmapYear: cycle.year,
        heatmapSelectedMonth: cycle.month,
      ),
    );
    await refreshAllInsights(preserveCurrentDateWindow: true);
  }

  // ===========================================================================
  // 子视图与布局编辑双通道操作
  // ===========================================================================

  void switchSubViewTab(InsightsSubViewTab tab) {
    if (state.activeTab == tab) {
      return;
    }
    emit(state.copyWith(activeTab: tab));
  }

  void toggleLayoutEditing() {
    emit(state.copyWith(isLayoutEditing: !state.isLayoutEditing));
  }

  Future<void> reorderVisibleCards(int oldIndex, int newIndex) async {
    final StatsLayoutConfig next =
        state.layoutConfig.reorderVisibleCards(oldIndex, newIndex);
    emit(state.copyWith(layoutConfig: next));
    await _preferencesStore.writeLayoutConfig(next);
  }

  Future<void> moveCardUp(StatsCardId cardId) async {
    final StatsLayoutConfig next = state.layoutConfig.moveVisibleCardUp(cardId);
    emit(state.copyWith(layoutConfig: next));
    await _preferencesStore.writeLayoutConfig(next);
  }

  Future<void> moveCardDown(StatsCardId cardId) async {
    final StatsLayoutConfig next =
        state.layoutConfig.moveVisibleCardDown(cardId);
    emit(state.copyWith(layoutConfig: next));
    await _preferencesStore.writeLayoutConfig(next);
  }

  Future<void> hideCard(StatsCardId cardId) async {
    final StatsLayoutConfig next = state.layoutConfig.hideCard(cardId);
    emit(state.copyWith(layoutConfig: next));
    await _preferencesStore.writeLayoutConfig(next);
  }

  Future<void> restoreHiddenCard(StatsCardId cardId) async {
    final StatsLayoutConfig next = state.layoutConfig.restoreHiddenCard(cardId);
    emit(state.copyWith(layoutConfig: next));
    await _preferencesStore.writeLayoutConfig(next);
  }

  @override
  Future<void> resetLayoutToDefault() async {
    final StatsLayoutConfig def = await _preferencesStore.resetToDefault();
    if (isClosed) {
      return;
    }
    emit(state.copyWith(layoutConfig: def));
  }

  @override
  Future<void> onMonthStartDayChanged(int nextMonthStartDay) async {
    final int clamped = nextMonthStartDay.clamp(1, 31);
    await _preferencesStore.writeBillingMonthStartDay(clamped);
    if (isClosed) {
      return;
    }
    final String tz = _activeScopeCubit.state.snapshot.serverTimezone;
    final ({
      String startDate,
      String endDate,
      int year,
      int month,
    }) cycle = _computeBillingPeriod(
      monthStartDay: clamped,
      serverTimezone: tz,
    );
    emit(
      state.copyWith(
        monthStartDay: clamped,
        startDate: state.periodMode == 1 ? cycle.startDate : state.startDate,
        endDate: state.periodMode == 1 ? cycle.endDate : state.endDate,
      ),
    );
    await refreshAllInsights(preserveCurrentDateWindow: true);
  }

  // ===========================================================================
  // 全量统计洞察并行水合（分域错误隔离 + 空账户 0 发包短路）
  // ===========================================================================

  Future<void> refreshAllInsights({
    bool preserveCurrentDateWindow = false,
  }) async {
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    _lastObservedScopeRevision = snap.scopeRevision;
    final int gen = ++_loadGeneration;

    final int monthStart = await _preferencesStore.readBillingMonthStartDay();
    String effectiveStart = state.startDate;
    String effectiveEnd = state.endDate;
    if (!preserveCurrentDateWindow && state.periodMode == 1) {
      final ({
        String startDate,
        String endDate,
        int year,
        int month,
      }) cycle = _computeBillingPeriod(
        monthStartDay: monthStart,
        serverTimezone: snap.serverTimezone,
      );
      effectiveStart = cycle.startDate;
      effectiveEnd = cycle.endDate;
    }

    if (!snap.hasAuthenticatedSession ||
        snap.bookId == null ||
        snap.bookId! <= 0 ||
        !_apiService.hasConnectedClient) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          isOfflinePreview: true,
          monthStartDay: monthStart,
          baseCurrency: snap.baseCurrency,
          startDate: effectiveStart,
          endDate: effectiveEnd,
          overviewPhase: ModuleLoadPhase.empty,
          calendarPhase: ModuleLoadPhase.empty,
          deepInsightsPhase: ModuleLoadPhase.empty,
          assetsPhase: ModuleLoadPhase.empty,
          accountTrendPhase: ModuleLoadPhase.empty,
          clearOverviewError: true,
          clearCalendarError: true,
          clearDeepInsightsError: true,
          clearAssetsError: true,
          clearAccountTrendError: true,
        ),
      );
      return;
    }

    final int expectedEpoch = snap.sessionEpoch;
    final int expectedRevision = snap.scopeRevision;
    final int bookId = snap.bookId!;
    final int? groupId = snap.groupId;
    final OrthogonalRbacAuthorizer authorizer = scopeState.authorizer;
    final GroupRole? groupRole = scopeState.groupRole;
    final String serverTimePoint =
        ServerClockFormatter.formatNowInServerTimezone(
      serverTimezone: snap.serverTimezone,
      utcInstantOverride: _utcClockProvider(),
    );

    emit(
      state.copyWith(
        isOfflinePreview: false,
        monthStartDay: monthStart,
        baseCurrency: snap.baseCurrency,
        startDate: effectiveStart,
        endDate: effectiveEnd,
        overviewPhase: ModuleLoadPhase.loadingSkeleton,
        calendarPhase: ModuleLoadPhase.loadingSkeleton,
        deepInsightsPhase: ModuleLoadPhase.loadingSkeleton,
        assetsPhase: (groupId != null && groupId > 0)
            ? ModuleLoadPhase.loadingSkeleton
            : ModuleLoadPhase.empty,
        accountTrendPhase: ModuleLoadPhase.loadingSkeleton,
        clearOverviewError: true,
        clearCalendarError: true,
        clearCalendarValidationError: true,
        clearDeepInsightsError: true,
        clearAssetsError: true,
        clearAccountTrendError: true,
      ),
    );

    final InsightsIncludeFilter rangeFilter = InsightsIncludeFilter(
      startDate: effectiveStart,
      endDate: effectiveEnd,
    );
    final ({String clampedStart, String clampedEnd}) dailyWindow =
        _clampDailyRangeTo366(effectiveStart, effectiveEnd);

    // 预热字典（供穿透主流水解析分类/标签/商户/成员 ID，失败不阻断统计主数据）
    BookFilterDictionariesSnapshot nextDicts = state.dictionariesSnapshot;
    final Future<void> dictTask = () async {
      if (_dictionariesLookupPort == null) {
        return;
      }
      try {
        nextDicts = await _dictionariesLookupPort.fetchBookFilterDictionaries(
          bookId: bookId,
          authorizer: authorizer,
          targetGroupRole: groupRole,
        );
      } on Object {
        // 字典查询失败不影响统计报表展示
      }
    }();

    // ── 域 1：主舞台概览、趋势、分类/标签/交易对象（#1..#11, #29, #30） ──
    InsightsBillStatisticsDto? nextStats;
    InsightsDashboardSnapshotDto? nextDash;
    List<FortuneLinePointDto>? nextIncTrends;
    List<FortuneLinePointDto>? nextExpTrends;
    List<FortuneLinePointDto>? nextDateSeries;
    List<FortunePieItemDto>? nextCatExp;
    List<FortunePieItemDto>? nextCatInc;
    List<FortuneBarItemDto>? nextTagExp;
    List<FortuneBarItemDto>? nextTagInc;
    List<FortunePieItemDto>? nextPayeeExp;
    List<FortunePieItemDto>? nextPayeeInc;
    IncludePolicySnapshotDto nextPolicy = state.includePolicySnapshot;
    String? overviewErr;

    final Future<void> overviewTask = () async {
      try {
        final int dashPeriodType =
            (state.periodMode == 1 && monthStart == 1) ? 1 : 3;
        final List<Object> res = await Future.wait<Object>(<Future<Object>>[
          _apiService.fetchBillStatistics(
            bookId: bookId,
            authorizer: authorizer,
            targetGroupRole: groupRole,
            tradeTimeStartTime: effectiveStart,
            tradeTimeEndTime: effectiveEnd,
          ),
          _apiService.fetchDashboard(
            bookId: bookId,
            groupId: (groupId != null && groupId > 0) ? groupId : null,
            periodType: dashPeriodType,
            startDate: effectiveStart,
            endDate: effectiveEnd,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchIncomeTrends(
            bookId: bookId,
            timeGranularity: state.trendTimeGranularity,
            timePoint: serverTimePoint,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchExpenseTrends(
            bookId: bookId,
            timeGranularity: state.trendTimeGranularity,
            timePoint: serverTimePoint,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchDateInclude(
            bookId: bookId,
            billType: state.selectedDirectionBillType,
            startDate: dailyWindow.clampedStart,
            endDate: dailyWindow.clampedEnd,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchCategoryExpense(
            bookId: bookId,
            filter: rangeFilter,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchCategoryIncome(
            bookId: bookId,
            filter: rangeFilter,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchTagExpense(
            bookId: bookId,
            filter: rangeFilter,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchTagIncome(
            bookId: bookId,
            filter: rangeFilter,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchPayeeExpense(
            bookId: bookId,
            filter: rangeFilter,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchPayeeIncome(
            bookId: bookId,
            filter: rangeFilter,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchCombinedIncludePolicySnapshot(
            authorizer: authorizer,
          ),
        ]);
        nextStats = res[0] as InsightsBillStatisticsDto;
        nextDash = res[1] as InsightsDashboardSnapshotDto;
        nextIncTrends = res[2] as List<FortuneLinePointDto>;
        nextExpTrends = res[3] as List<FortuneLinePointDto>;
        nextDateSeries = res[4] as List<FortuneLinePointDto>;
        nextCatExp = res[5] as List<FortunePieItemDto>;
        nextCatInc = res[6] as List<FortunePieItemDto>;
        nextTagExp = res[7] as List<FortuneBarItemDto>;
        nextTagInc = res[8] as List<FortuneBarItemDto>;
        nextPayeeExp = res[9] as List<FortunePieItemDto>;
        nextPayeeInc = res[10] as List<FortunePieItemDto>;
        nextPolicy = res[11] as IncludePolicySnapshotDto;
      } on Object catch (e) {
        overviewErr = _formatError(e);
      }
    }();

    // ── 域 2：View 6.1 收支日历（#15）与年度热力图（#17 严禁传 startDate/endDate） ──
    IncomeExpenseCalendarDto? nextCalendar;
    MonthlyCalendarGridSpec? nextMonthlyGrid;
    List<HeatmapDayDto>? nextHeatmapRaw;
    AnnualIsoHeatmapGridSpec? nextHeatmapGrid;
    String? calendarErr;

    final Future<void> calendarTask = () async {
      try {
        final IncomeExpenseCalendarDto cal = await _fetchCalendarForCurrentState(
          bookId: bookId,
          authorizer: authorizer,
          groupRole: groupRole,
        );
        final List<HeatmapDayDto> heat =
            await _apiService.fetchCalendarHeatmap(
          bookId: bookId,
          year: state.heatmapYear,
          billType: state.heatmapBillType,
          authorizer: authorizer,
          targetGroupRole: groupRole,
        );
        nextCalendar = cal;
        nextMonthlyGrid = _buildMonthlyGrid(
          year: state.calendarYear,
          month: state.calendarMonth,
          calendar: cal,
        );
        nextHeatmapRaw = heat;
        nextHeatmapGrid = _buildAnnualHeatmapGrid(
          year: state.heatmapYear,
          days: heat,
        );
      } on Object catch (e) {
        calendarErr = _formatError(e);
      }
    }();

    // ── 域 3：View 6.2 多维深度洞察、双源借贷与单据看板、理财收益（#12, #13+OrderV2Summary, #14, #16, #18, #19, #20） ──
    List<FortuneBarItemDto>? nextMembers;
    LoanOverviewDto? nextLoans;
    FinanceOrderV2SummaryDto? nextOrderSummary;
    List<BillCompareItemDto>? nextCompare;
    List<FortuneBarItemDto>? nextRank;
    List<AccountIncludeItemDto>? nextAccountsInc;
    List<BillTypeDistributionItemDto>? nextTypeDist;
    List<FinanceProfitItemDto>? nextProfits;
    String? deepErr;

    final Future<void> deepTask = () async {
      try {
        final ({String compareStart, String compareEnd}) cmpRange =
            _resolveCompareDateWindow(
          compareType: state.compareType,
          anchorEndDate: effectiveEnd,
        );
        final List<Object?> res = await Future.wait<Object?>(<Future<Object?>>[
          _apiService.fetchMemberInclude(
            bookId: bookId,
            billType: state.selectedDirectionBillType,
            filter: rangeFilter,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchLoanOverview(
            bookId: bookId,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _fetchOrderV2SummarySafely(
            bookId: bookId,
            authorizer: authorizer,
            groupRole: groupRole,
            fallbackCurrency: snap.baseCurrency,
          ),
          _apiService.fetchBillCompare(
            bookId: bookId,
            compareType: state.compareType,
            startDate: cmpRange.compareStart,
            endDate: cmpRange.compareEnd,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchBillRank(
            bookId: bookId,
            billType: state.selectedDirectionBillType,
            topN: state.rankTopN,
            filter: rangeFilter,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchAccountInclude(
            bookId: bookId,
            billType: state.selectedDirectionBillType,
            filter: rangeFilter,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchBillTypeDistribution(
            bookId: bookId,
            filter: rangeFilter,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchFinanceProfit(
            bookId: bookId,
            startDate: effectiveStart,
            endDate: effectiveEnd,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
        ]);
        nextMembers = res[0]! as List<FortuneBarItemDto>;
        nextLoans = res[1]! as LoanOverviewDto;
        nextOrderSummary = res[2] as FinanceOrderV2SummaryDto?;
        nextCompare = res[3]! as List<BillCompareItemDto>;
        nextRank = res[4]! as List<FortuneBarItemDto>;
        nextAccountsInc = res[5]! as List<AccountIncludeItemDto>;
        nextTypeDist = res[6]! as List<BillTypeDistributionItemDto>;
        nextProfits = res[7]! as List<FinanceProfitItemDto>;
      } on Object catch (e) {
        deepErr = _formatError(e);
      }
    }();

    // ── 域 4：分组级资产负债净值、四类结构、信用卡概览与净资产趋势（#22..#27） + 单账户余额趋势（#28 空账户 0 发包短路！） ──
    InsightsAssetsLiabilitiesDto? nextGroupAl;
    List<FortunePieItemDto>? nextGroupAssetsPie;
    List<FortunePieItemDto>? nextGroupLiabPie;
    List<AccountTypeAssetsItemDto>? nextTypeAssets;
    List<CreditCardOverviewItemDto>? nextCreditCards;
    List<FortuneLinePointDto>? nextNetTrend;
    String? assetsErr;

    List<EnabledAccountOptionDto> resolvedAccounts =
        const <EnabledAccountOptionDto>[];
    int? resolvedTrendAccountId;
    List<FortuneLinePointDto> nextAcctTrend = const <FortuneLinePointDto>[];
    ModuleLoadPhase nextAcctTrendPhase = ModuleLoadPhase.empty;
    String? acctTrendErr;

    final Future<void> groupAndAccountTask = () async {
      if (groupId == null || groupId <= 0) {
        return;
      }
      try {
        final List<Object> res = await Future.wait<Object>(<Future<Object>>[
          _apiService.fetchGroupAssetsLiabilities(
            groupId: groupId,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchGroupTotalAssets(
            groupId: groupId,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchGroupTotalLiabilities(
            groupId: groupId,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchGroupAssetsByAccountType(
            groupId: groupId,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchGroupCreditCardOverview(
            groupId: groupId,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
          _apiService.fetchGroupNetAssetsTrend(
            groupId: groupId,
            periodType: state.netAssetsPeriodType,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          ),
        ]);
        nextGroupAl = res[0] as InsightsAssetsLiabilitiesDto;
        nextGroupAssetsPie = res[1] as List<FortunePieItemDto>;
        nextGroupLiabPie = res[2] as List<FortunePieItemDto>;
        nextTypeAssets = res[3] as List<AccountTypeAssetsItemDto>;
        nextCreditCards = res[4] as List<CreditCardOverviewItemDto>;
        nextNetTrend = res[5] as List<FortuneLinePointDto>;
      } on Object catch (e) {
        assetsErr = _formatError(e);
      }

      // 【工程约束 / 防误报】单账户历史余额走势（#28 getAccountBalanceTrend）：
      // 先查询当前分组可读启用账户列表；若列表为空或无合法正整数 accountId，
      // 必须直接短路进入 empty 态展示「当前分组暂无资金账户」，严格发出 0 次 getAccountBalanceTrend 请求！
      try {
        if (_accountsLookupPort != null) {
          resolvedAccounts =
              await _accountsLookupPort.fetchEnabledAccountsForGroup(
            groupId: groupId,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          );
        }
        final List<EnabledAccountOptionDto> validAccounts = resolvedAccounts
            .where((EnabledAccountOptionDto a) => a.accountId > 0)
            .toList(growable: false);
        resolvedAccounts = validAccounts;

        if (validAccounts.isEmpty) {
          resolvedTrendAccountId = null;
          nextAcctTrend = const <FortuneLinePointDto>[];
          nextAcctTrendPhase = ModuleLoadPhase.empty;
        } else {
          final int? currentSelected = state.selectedTrendAccountId;
          final bool stillExists = currentSelected != null &&
              validAccounts
                  .any((EnabledAccountOptionDto a) => a.accountId == currentSelected);
          resolvedTrendAccountId =
              stillExists ? currentSelected : validAccounts.first.accountId;

          nextAcctTrend = await _apiService.fetchAccountBalanceTrend(
            accountId: resolvedTrendAccountId!,
            periodType: state.accountTrendPeriodType,
            authorizer: authorizer,
            targetGroupRole: groupRole,
          );
          nextAcctTrendPhase = nextAcctTrend.isEmpty
              ? ModuleLoadPhase.empty
              : ModuleLoadPhase.ready;
        }
      } on Object catch (e) {
        acctTrendErr = _formatError(e);
        nextAcctTrendPhase = ModuleLoadPhase.partialError;
      }
    }();

    await Future.wait<void>(<Future<void>>[
      dictTask,
      overviewTask,
      calendarTask,
      deepTask,
      groupAndAccountTask,
    ]);

    if (_isStale(gen, expectedEpoch, expectedRevision)) {
      return;
    }

    emit(
      state.copyWith(
        dictionariesSnapshot: nextDicts,
        includePolicySnapshot: nextPolicy,
        overviewPhase: overviewErr != null
            ? ModuleLoadPhase.partialError
            : ModuleLoadPhase.ready,
        overviewError: overviewErr,
        clearOverviewError: overviewErr == null,
        billStatistics: nextStats ?? state.billStatistics,
        dashboardSnapshot: nextDash ?? state.dashboardSnapshot,
        incomeTrends: nextIncTrends ?? state.incomeTrends,
        expenseTrends: nextExpTrends ?? state.expenseTrends,
        dateIncludeSeries: nextDateSeries ?? state.dateIncludeSeries,
        categoryExpense: nextCatExp ?? state.categoryExpense,
        categoryIncome: nextCatInc ?? state.categoryIncome,
        tagExpense: nextTagExp ?? state.tagExpense,
        tagIncome: nextTagInc ?? state.tagIncome,
        payeeExpense: nextPayeeExp ?? state.payeeExpense,
        payeeIncome: nextPayeeInc ?? state.payeeIncome,
        calendarPhase: calendarErr != null
            ? ModuleLoadPhase.partialError
            : ModuleLoadPhase.ready,
        calendarError: calendarErr,
        clearCalendarError: calendarErr == null,
        calendarData: nextCalendar ?? state.calendarData,
        monthlyGridSpec: nextMonthlyGrid ?? state.monthlyGridSpec,
        heatmapRawDays: nextHeatmapRaw ?? state.heatmapRawDays,
        heatmapGridSpec: nextHeatmapGrid ?? state.heatmapGridSpec,
        deepInsightsPhase:
            deepErr != null ? ModuleLoadPhase.partialError : ModuleLoadPhase.ready,
        deepInsightsError: deepErr,
        clearDeepInsightsError: deepErr == null,
        memberInclude: nextMembers ?? state.memberInclude,
        loanOverview: nextLoans ?? state.loanOverview,
        orderV2Summary: nextOrderSummary,
        clearOrderV2Summary: nextOrderSummary == null && deepErr == null,
        billCompare: nextCompare ?? state.billCompare,
        billRank: nextRank ?? state.billRank,
        accountInclude: nextAccountsInc ?? state.accountInclude,
        billTypeDistribution: nextTypeDist ?? state.billTypeDistribution,
        financeProfits: nextProfits ?? state.financeProfits,
        assetsPhase: (groupId == null || groupId <= 0)
            ? ModuleLoadPhase.empty
            : (assetsErr != null
                ? ModuleLoadPhase.partialError
                : ModuleLoadPhase.ready),
        assetsError: assetsErr,
        clearAssetsError: assetsErr == null,
        groupAssetsLiabilities: nextGroupAl ?? state.groupAssetsLiabilities,
        groupTotalAssetsPie: nextGroupAssetsPie ?? state.groupTotalAssetsPie,
        groupTotalLiabilitiesPie:
            nextGroupLiabPie ?? state.groupTotalLiabilitiesPie,
        assetsByAccountType: nextTypeAssets ?? state.assetsByAccountType,
        creditCardOverviews: nextCreditCards ?? state.creditCardOverviews,
        netAssetsTrend: nextNetTrend ?? state.netAssetsTrend,
        groupAccounts: resolvedAccounts,
        selectedTrendAccountId: resolvedTrendAccountId,
        clearSelectedTrendAccountId: resolvedTrendAccountId == null,
        accountBalanceTrend: nextAcctTrend,
        accountTrendPhase: nextAcctTrendPhase,
        accountTrendError: acctTrendErr,
        clearAccountTrendError: acctTrendErr == null,
      ),
    );
  }

  // ===========================================================================
  // 期间、收支方向、趋势粒度与深度维度切换
  // ===========================================================================

  Future<void> switchDirectionBillType(int billType) async {
    if ((billType != 1 && billType != 2) ||
        state.selectedDirectionBillType == billType) {
      return;
    }
    emit(state.copyWith(selectedDirectionBillType: billType));
    await refreshAllInsights(preserveCurrentDateWindow: true);
  }

  Future<void> switchTrendGranularity(int timeGranularity) async {
    if (timeGranularity < 1 ||
        timeGranularity > 4 ||
        state.trendTimeGranularity == timeGranularity) {
      return;
    }
    emit(state.copyWith(trendTimeGranularity: timeGranularity));
    await refreshAllInsights(preserveCurrentDateWindow: true);
  }

  void switchRankingDimension(InsightsRankingDimension dimension) {
    if (state.activeDimension == dimension) {
      return;
    }
    emit(state.copyWith(activeDimension: dimension));
  }

  Future<void> switchCompareType(int nextCompareType) async {
    if ((nextCompareType != 1 && nextCompareType != 2) ||
        state.compareType == nextCompareType) {
      return;
    }
    emit(state.copyWith(compareType: nextCompareType));
    await refreshAllInsights(preserveCurrentDateWindow: true);
  }

  Future<void> applyDateRange({
    required String startDate,
    required String endDate,
    int periodMode = 3,
  }) async {
    final String cleanStart = startDate.trim();
    final String cleanEnd = endDate.trim();
    if (!ServerClockFormatter.localDateRegex.hasMatch(cleanStart) ||
        !ServerClockFormatter.localDateRegex.hasMatch(cleanEnd)) {
      _toastController?.show(
        '统计起止日期请按 年-月-日 格式填写',
        severity: MaskedToastSeverity.warning,
      );
      return;
    }
    if (cleanEnd.compareTo(cleanStart) < 0) {
      _toastController?.show(
        '统计结束日期不得早于开始日期',
        severity: MaskedToastSeverity.warning,
      );
      return;
    }
    emit(
      state.copyWith(
        startDate: cleanStart,
        endDate: cleanEnd,
        periodMode: periodMode,
      ),
    );
    await refreshAllInsights(preserveCurrentDateWindow: true);
  }

  // ===========================================================================
  // View 6.1：三粒度收支日历（条件必填 + 年跨度 <= 10 年硬拦截 0 发包）与年度热力图
  // ===========================================================================

  Future<void> queryIncomeExpenseCalendar({
    required int granularity,
    int? year,
    int? month,
    int? startYear,
    int? endYear,
  }) async {
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    if (granularity < 1 || granularity > 3) {
      const String msg = '收支日历粒度仅支持 1(按日) / 2(按月) / 3(按年)';
      emit(state.copyWith(calendarValidationError: msg));
      _toastController?.show(msg, severity: MaskedToastSeverity.warning);
      return;
    }

    final int effYear = year ?? state.calendarYear;
    final int effMonth = month ?? state.calendarMonth;
    final int effStartYear = startYear ?? state.calendarStartYear;
    final int effEndYear = endYear ?? state.calendarEndYear;

    // 前置硬拦截：按年粒度下 endYear < startYear 或跨度 > 10 年必须 0 网络发包！
    if (granularity == 3) {
      if (effEndYear < effStartYear) {
        final String msg =
            '按年收支日历结束年份 ($effEndYear) 不得早于起始年份 ($effStartYear)';
        emit(state.copyWith(calendarValidationError: msg));
        _toastController?.show(msg, severity: MaskedToastSeverity.warning);
        return;
      }
      final int span = effEndYear - effStartYear + 1;
      if (span > StatsInsightsApiService.maxCompareOrCalendarYears) {
        final String msg =
            '按年收支日历最大跨度不得超过 10 年（当前 $effStartYear~$effEndYear 共 $span 年）';
        emit(state.copyWith(calendarValidationError: msg));
        _toastController?.show(msg, severity: MaskedToastSeverity.warning);
        return;
      }
    }

    emit(
      state.copyWith(
        calendarGranularity: granularity,
        calendarYear: effYear,
        calendarMonth: effMonth,
        calendarStartYear: effStartYear,
        calendarEndYear: effEndYear,
        clearCalendarValidationError: true,
        clearCalendarError: true,
        calendarPhase: ModuleLoadPhase.loadingSkeleton,
      ),
    );

    if (!snap.hasAuthenticatedSession ||
        snap.bookId == null ||
        snap.bookId! <= 0 ||
        !_apiService.hasConnectedClient) {
      emit(
        state.copyWith(
          calendarPhase: ModuleLoadPhase.empty,
          monthlyGridSpec: MonthlyCalendarGridSpec.build(
            year: effYear,
            month: effMonth,
          ),
        ),
      );
      return;
    }

    try {
      final IncomeExpenseCalendarDto cal = await _fetchCalendarWithParams(
        bookId: snap.bookId!,
        granularity: granularity,
        year: effYear,
        month: effMonth,
        startYear: effStartYear,
        endYear: effEndYear,
        authorizer: scopeState.authorizer,
        groupRole: scopeState.groupRole,
      );
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          calendarPhase: ModuleLoadPhase.ready,
          calendarData: cal,
          monthlyGridSpec: _buildMonthlyGrid(
            year: effYear,
            month: effMonth,
            calendar: cal,
          ),
          clearCalendarError: true,
        ),
      );
    } on Object catch (e) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          calendarPhase: ModuleLoadPhase.partialError,
          calendarError: _formatError(e),
        ),
      );
    }
  }

  Future<void> queryAnnualHeatmap({
    required int year,
    int? billType,
    bool clearBillType = false,
  }) async {
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    if (year < StatsInsightsApiService.minSupportedYear ||
        year > StatsInsightsApiService.maxSupportedYear) {
      _toastController?.show(
        '热力图年份必须介于 1900..2100',
        severity: MaskedToastSeverity.warning,
      );
      return;
    }
    final int? effBt = clearBillType ? null : (billType ?? state.heatmapBillType);
    emit(
      state.copyWith(
        heatmapYear: year,
        heatmapBillType: effBt,
        clearHeatmapBillType: clearBillType,
        heatmapSelectedWeekColumn: 0,
      ),
    );
    if (!snap.hasAuthenticatedSession ||
        snap.bookId == null ||
        snap.bookId! <= 0 ||
        !_apiService.hasConnectedClient) {
      emit(
        state.copyWith(
          heatmapGridSpec: AnnualIsoHeatmapGridSpec.build(year: year),
        ),
      );
      return;
    }
    try {
      final List<HeatmapDayDto> days = await _apiService.fetchCalendarHeatmap(
        bookId: snap.bookId!,
        year: year,
        billType: effBt,
        authorizer: scopeState.authorizer,
        targetGroupRole: scopeState.groupRole,
      );
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          heatmapRawDays: days,
          heatmapGridSpec: _buildAnnualHeatmapGrid(year: year, days: days),
        ),
      );
    } on Object catch (e) {
      if (isClosed) {
        return;
      }
      _toastController?.show(
        _formatError(e),
        severity: MaskedToastSeverity.danger,
      );
    }
  }

  void updateHeatmapInspection({
    bool? inspectByWeek,
    int? selectedMonth,
    int? selectedWeekColumn,
    String? focusedIsoDate,
  }) {
    emit(
      state.copyWith(
        heatmapInspectByWeek: inspectByWeek,
        heatmapSelectedMonth: selectedMonth?.clamp(1, 12),
        heatmapSelectedWeekColumn: selectedWeekColumn?.clamp(
          0,
          state.heatmapGridSpec.weekColumns - 1,
        ),
        heatmapFocusedIsoDate: focusedIsoDate,
      ),
    );
  }

  // ===========================================================================
  // View 6.2：净资产走势周期与单账户余额趋势切换
  // ===========================================================================

  Future<void> switchNetAssetsPeriodType(int periodType) async {
    if ((periodType != 3 && periodType != 4) ||
        state.netAssetsPeriodType == periodType) {
      return;
    }
    emit(state.copyWith(netAssetsPeriodType: periodType));
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final int? groupId = scopeState.snapshot.groupId;
    if (!scopeState.snapshot.hasAuthenticatedSession ||
        groupId == null ||
        groupId <= 0 ||
        !_apiService.hasConnectedClient) {
      return;
    }
    try {
      final List<FortuneLinePointDto> trend =
          await _apiService.fetchGroupNetAssetsTrend(
        groupId: groupId,
        periodType: periodType,
        authorizer: scopeState.authorizer,
        targetGroupRole: scopeState.groupRole,
      );
      if (!isClosed) {
        emit(state.copyWith(netAssetsTrend: trend));
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            assetsPhase: ModuleLoadPhase.partialError,
            assetsError: _formatError(e),
          ),
        );
      }
    }
  }

  Future<void> selectAccountForBalanceTrend({
    int? accountId,
    int? periodType,
  }) async {
    final int nextPeriod = periodType ?? state.accountTrendPeriodType;
    if (nextPeriod != 3 && nextPeriod != 4) {
      return;
    }
    final int? targetAcctId = accountId ?? state.selectedTrendAccountId;
    if (state.groupAccounts.isEmpty ||
        targetAcctId == null ||
        targetAcctId <= 0) {
      emit(
        state.copyWith(
          clearSelectedTrendAccountId: true,
          accountTrendPeriodType: nextPeriod,
          accountBalanceTrend: const <FortuneLinePointDto>[],
          accountTrendPhase: ModuleLoadPhase.empty,
          clearAccountTrendError: true,
        ),
      );
      return;
    }

    final ActiveScopeState scopeState = _activeScopeCubit.state;
    if (!scopeState.snapshot.hasAuthenticatedSession ||
        !_apiService.hasConnectedClient) {
      return;
    }

    emit(
      state.copyWith(
        selectedTrendAccountId: targetAcctId,
        accountTrendPeriodType: nextPeriod,
        accountTrendPhase: ModuleLoadPhase.loadingSkeleton,
        clearAccountTrendError: true,
      ),
    );
    try {
      final List<FortuneLinePointDto> series =
          await _apiService.fetchAccountBalanceTrend(
        accountId: targetAcctId,
        periodType: nextPeriod,
        authorizer: scopeState.authorizer,
        targetGroupRole: scopeState.groupRole,
      );
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          accountBalanceTrend: series,
          accountTrendPhase:
              series.isEmpty ? ModuleLoadPhase.empty : ModuleLoadPhase.ready,
          clearAccountTrendError: true,
        ),
      );
    } on Object catch (e) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          accountTrendPhase: ModuleLoadPhase.partialError,
          accountTrendError: _formatError(e),
        ),
      );
    }
  }

  // ===========================================================================
  // #21 多 Sheet 统计报表导出（OWNER / ACTOR / VISITOR 三角色均开放）
  // ===========================================================================

  Future<DocumentExportResult?> exportMultiSheetReport({
    int? reportType,
    String? customStartDate,
    String? customEndDate,
  }) async {
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    final int? bookId = snap.bookId;
    if (!snap.hasAuthenticatedSession || bookId == null || bookId <= 0) {
      _toastController?.show(
        '请先选定有效账本后再导出统计报表',
        severity: MaskedToastSeverity.warning,
      );
      return null;
    }

    final int effType = reportType ?? state.exportReportType;
    final String effStart = (customStartDate ?? state.startDate).trim();
    final String effEnd = (customEndDate ?? state.endDate).trim();

    emit(
      state.copyWith(
        exportReportType: effType,
        isExportingReport: true,
        clearExportStatusMessage: true,
      ),
    );

    try {
      final ReportExportBinaryDto exported =
          await _apiService.exportReportBytes(
        bookId: bookId,
        reportType: effType,
        startDate: effStart,
        endDate: effEnd,
        authorizer: scopeState.authorizer,
        targetGroupRole: scopeState.groupRole,
      );

      DocumentExportResult result = DocumentExportResult(
        outcome: DocumentExportOutcome.exported,
        targetUriOrPath: exported.fileName,
      );
      if (_documentExportPort != null) {
        result = await _documentExportPort.exportOrShareDocument(
          DocumentExportRequest(
            suggestedFileName: exported.fileName,
            format: ExportDocumentFormat.excelXlsx,
            bytes: exported.bytes,
          ),
        );
      }
      if (!isClosed) {
        final String msg = result.isExported
            ? '已导出统计报表：${exported.fileName}'
            : (result.errorMessage ?? '统计报表导出已取消');
        emit(
          state.copyWith(
            isExportingReport: false,
            lastExportStatusMessage: msg,
          ),
        );
        _toastController?.show(
          msg,
          severity: result.isExported
              ? MaskedToastSeverity.success
              : MaskedToastSeverity.info,
        );
      }
      return result;
    } on Object catch (e) {
      final String err = _formatError(e);
      if (!isClosed) {
        emit(
          state.copyWith(
            isExportingReport: false,
            lastExportStatusMessage: err,
          ),
        );
      }
      _toastController?.show(err, severity: MaskedToastSeverity.danger);
      return null;
    }
  }

  // ===========================================================================
  // #15 calendar_day_drawer 与 #16 include_policy 模态弹窗真实闭环
  // ===========================================================================

  Future<void> openCalendarDayDrawer(String isoDateText) async {
    final String cleanDate = isoDateText.trim();
    if (!ServerClockFormatter.localDateRegex.hasMatch(cleanDate)) {
      return;
    }
    emit(state.copyWith(heatmapFocusedIsoDate: cleanDate));
    final BusinessModalHostCubit? modalHost = _modalHostCubit;
    if (modalHost == null) {
      return;
    }
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final int bookId = scopeState.snapshot.bookId ?? 0;
    final String baseCurr = scopeState.snapshot.baseCurrency;
    final StatsInsightsModalsApiService? modalsSvc = _modalsApiService;

    final void Function(String)? quickAddCb =
        (scopeState.groupRole == GroupRole.visitor || bookId <= 0)
            ? null
            : (String selectedDate) {
                modalHost.closeModal();
                _coordinationCubit?.requestNavigateToBillStream(
                  bookId: bookId,
                  presetFilter: BillStreamFilterQuery(
                    tradeTimeStartTime: selectedDate,
                    tradeTimeEndTime: selectedDate,
                  ),
                  sourceLabel: '收支日历 $selectedDate 明细',
                );
              };

    final Future<List<BillPreviewItemDto>> Function({
      required int bookId,
      required String dateText,
      required String baseCurrency,
    })? retryLoader = (modalsSvc != null && bookId > 0)
        ? ({
            required int bookId,
            required String dateText,
            required String baseCurrency,
          }) =>
            modalsSvc.fetchCalendarDayBills(
              bookId: bookId,
              dateText: dateText,
              authorizer: scopeState.authorizer,
              targetGroupRole: scopeState.groupRole,
              baseCurrency: baseCurrency,
            )
        : null;

    if (modalsSvc == null || bookId <= 0) {
      modalHost.openModal(
        BusinessModalKind.calendarDayDrawer,
        payload: CalendarDayDrawerModalPayload(
          bookId: bookId,
          dateText: cleanDate,
          baseCurrency: baseCurr,
          currencyPrefix: StatsInsightsState.resolveCurrencySymbol(baseCurr),
          onQuickAddForDate: quickAddCb,
        ),
      );
      return;
    }

    modalHost.openModal(
      BusinessModalKind.calendarDayDrawer,
      payload: CalendarDayDrawerModalPayload(
        bookId: bookId,
        dateText: cleanDate,
        baseCurrency: baseCurr,
        currencyPrefix: StatsInsightsState.resolveCurrencySymbol(baseCurr),
        initialLoading: true,
        onQuickAddForDate: quickAddCb,
      ),
    );

    try {
      final List<BillPreviewItemDto> fetched =
          await modalsSvc.fetchCalendarDayBills(
        bookId: bookId,
        dateText: cleanDate,
        authorizer: scopeState.authorizer,
        targetGroupRole: scopeState.groupRole,
        baseCurrency: baseCurr,
      );
      if (isClosed ||
          modalHost.state.activeRequest?.kind !=
              BusinessModalKind.calendarDayDrawer) {
        return;
      }
      modalHost.openModal(
        BusinessModalKind.calendarDayDrawer,
        payload: CalendarDayDrawerModalPayload(
          bookId: bookId,
          dateText: cleanDate,
          baseCurrency: baseCurr,
          currencyPrefix: StatsInsightsState.resolveCurrencySymbol(baseCurr),
          initialBills: fetched,
          onQuickAddForDate: quickAddCb,
        ),
      );
    } on Object {
      if (isClosed ||
          modalHost.state.activeRequest?.kind !=
              BusinessModalKind.calendarDayDrawer) {
        return;
      }
      modalHost.openModal(
        BusinessModalKind.calendarDayDrawer,
        payload: CalendarDayDrawerModalPayload(
          bookId: bookId,
          dateText: cleanDate,
          baseCurrency: baseCurr,
          currencyPrefix: StatsInsightsState.resolveCurrencySymbol(baseCurr),
          onLoadDayBills: retryLoader,
          onQuickAddForDate: quickAddCb,
        ),
      );
    }
  }

  Future<void> openIncludePolicyModal() async {
    final BusinessModalHostCubit? modalHost = _modalHostCubit;
    if (modalHost == null) {
      return;
    }
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    if (!_apiService.hasConnectedClient) {
      modalHost.openModal(
        BusinessModalKind.includePolicy,
        payload: IncludePolicyModalPayload(
          initialSnapshot: state.includePolicySnapshot,
        ),
      );
      return;
    }

    modalHost.openModal(
      BusinessModalKind.includePolicy,
      payload: IncludePolicyModalPayload(
        initialSnapshot: state.includePolicySnapshot,
        initialLoading: true,
      ),
    );

    try {
      final IncludePolicySnapshotDto fresh =
          await _apiService.fetchCombinedIncludePolicySnapshot(
        authorizer: scopeState.authorizer,
      );
      if (!isClosed) {
        emit(state.copyWith(includePolicySnapshot: fresh));
      }
      if (modalHost.state.activeRequest?.kind !=
          BusinessModalKind.includePolicy) {
        return;
      }
      modalHost.openModal(
        BusinessModalKind.includePolicy,
        payload: IncludePolicyModalPayload(
          initialSnapshot: fresh,
        ),
      );
    } on Object {
      if (modalHost.state.activeRequest?.kind !=
          BusinessModalKind.includePolicy) {
        return;
      }
      modalHost.openModal(
        BusinessModalKind.includePolicy,
        payload: IncludePolicyModalPayload(
          initialSnapshot: state.includePolicySnapshot,
          onLoadPolicySnapshot: () =>
              _apiService.fetchCombinedIncludePolicySnapshot(
            authorizer: scopeState.authorizer,
          ),
        ),
      );
    }
  }

  // ===========================================================================
  // 排行榜与双源看板一键穿透主流水（BillStreamCoordinationCubit）
  // ===========================================================================

  void penetrateCategory(
    FortunePieItemDto item, {
    required bool isIncome,
    List<int>? explicitIds,
  }) {
    final int? bookId = _activeScopeCubit.state.snapshot.bookId;
    if (bookId == null || bookId <= 0) {
      return;
    }
    TelemetryCounterAccumulator.record(TelemetryEventKeys.featureReportDrilldown);
    final int bt = isIncome ? 2 : 1;
    final List<int> matchedIds =
        (explicitIds != null && explicitIds.isNotEmpty)
            ? explicitIds
            : _matchDictionaryIds(
                explicitId: item.entityId,
                targetName: item.name,
                options: state.dictionariesSnapshot.categories,
              );
    _coordinationCubit?.requestNavigateToBillStream(
      bookId: bookId,
      presetFilter: BillStreamFilterQuery(
        tradeTimeStartTime: state.startDate,
        tradeTimeEndTime: state.endDate,
        billTypes: <int>[bt],
        categoryIds: matchedIds,
        title: matchedIds.isEmpty ? item.name : '',
      ),
      sourceLabel: '分类穿透 · ${item.name}',
    );
  }

  void penetrateTag(
    FortuneBarItemDto item, {
    required bool isIncome,
    List<int>? explicitIds,
  }) {
    final int? bookId = _activeScopeCubit.state.snapshot.bookId;
    if (bookId == null || bookId <= 0) {
      return;
    }
    TelemetryCounterAccumulator.record(TelemetryEventKeys.featureReportDrilldown);
    final int bt = isIncome ? 2 : 1;
    final List<int> matchedIds =
        (explicitIds != null && explicitIds.isNotEmpty)
            ? explicitIds
            : _matchDictionaryIds(
                explicitId: item.entityId,
                targetName: item.name,
                options: state.dictionariesSnapshot.tags,
              );
    _coordinationCubit?.requestNavigateToBillStream(
      bookId: bookId,
      presetFilter: BillStreamFilterQuery(
        tradeTimeStartTime: state.startDate,
        tradeTimeEndTime: state.endDate,
        billTypes: <int>[bt],
        tagIds: matchedIds,
        title: matchedIds.isEmpty ? item.name : '',
      ),
      sourceLabel: '标签穿透 · ${item.name}',
    );
  }

  void penetratePayee(FortunePieItemDto item, {required bool isIncome}) {
    final int? bookId = _activeScopeCubit.state.snapshot.bookId;
    if (bookId == null || bookId <= 0) {
      return;
    }
    final int bt = isIncome ? 2 : 1;
    final List<int> matchedIds = _matchDictionaryIds(
      explicitId: item.entityId,
      targetName: item.name,
      options: state.dictionariesSnapshot.payees,
    );
    _coordinationCubit?.requestNavigateToBillStream(
      bookId: bookId,
      presetFilter: BillStreamFilterQuery(
        tradeTimeStartTime: state.startDate,
        tradeTimeEndTime: state.endDate,
        billTypes: <int>[bt],
        payeeId: matchedIds.isNotEmpty ? matchedIds.first : null,
        title: matchedIds.isEmpty ? item.name : '',
      ),
      sourceLabel: '交易对象穿透 · ${item.name}',
    );
  }

  void penetrateMember(FortuneBarItemDto item) {
    final int? bookId = _activeScopeCubit.state.snapshot.bookId;
    if (bookId == null || bookId <= 0) {
      return;
    }
    final List<int> matchedIds = _matchDictionaryIds(
      explicitId: item.entityId,
      targetName: item.name,
      options: state.dictionariesSnapshot.members,
    );
    _coordinationCubit?.requestNavigateToBillStream(
      bookId: bookId,
      presetFilter: BillStreamFilterQuery(
        tradeTimeStartTime: state.startDate,
        tradeTimeEndTime: state.endDate,
        billTypes: <int>[state.selectedDirectionBillType],
        memberIds: matchedIds,
        title: matchedIds.isEmpty ? item.name : '',
      ),
      sourceLabel: '成员穿透 · ${item.name}',
    );
  }

  void penetrateAccount(AccountIncludeItemDto item) {
    final int? bookId = _activeScopeCubit.state.snapshot.bookId;
    if (bookId == null || bookId <= 0) {
      return;
    }
    _coordinationCubit?.requestNavigateToBillStream(
      bookId: bookId,
      presetFilter: BillStreamFilterQuery(
        tradeTimeStartTime: state.startDate,
        tradeTimeEndTime: state.endDate,
        billTypes: <int>[state.selectedDirectionBillType],
        accountId: item.accountId > 0 ? item.accountId : null,
      ),
      sourceLabel: '账户贡献穿透 · ${item.accountName}',
    );
  }

  void penetrateBillType(BillTypeDistributionItemDto item) {
    final int? bookId = _activeScopeCubit.state.snapshot.bookId;
    if (bookId == null || bookId <= 0) {
      return;
    }
    _coordinationCubit?.requestNavigateToBillStream(
      bookId: bookId,
      presetFilter: BillStreamFilterQuery(
        tradeTimeStartTime: state.startDate,
        tradeTimeEndTime: state.endDate,
        billTypes: (item.billType >= 1 && item.billType <= 12)
            ? <int>[item.billType]
            : const <int>[],
      ),
      sourceLabel: '类型分布穿透 · ${item.name}',
    );
  }

  void penetrateBillRankItem(FortuneBarItemDto item) {
    final int? bookId = _activeScopeCubit.state.snapshot.bookId;
    if (bookId == null || bookId <= 0) {
      return;
    }
    _coordinationCubit?.requestNavigateToBillStream(
      bookId: bookId,
      presetFilter: BillStreamFilterQuery(
        tradeTimeStartTime: state.startDate,
        tradeTimeEndTime: state.endDate,
        billTypes: <int>[state.selectedDirectionBillType],
        title: item.name,
        orderColumn: BillSortColumn.convertedAmount,
      ),
      focusBillId: (item.entityId != null && item.entityId! > 0)
          ? item.entityId
          : null,
      sourceLabel: '大额单笔穿透 · ${item.name}',
    );
  }

  void navigateToDualSourceOrders({
    int? presetType,
    bool openReconciliationWorkbench = false,
  }) {
    final int? bookId = _activeScopeCubit.state.snapshot.bookId;
    if (bookId == null || bookId <= 0) {
      return;
    }
    _coordinationCubit?.requestNavigateToFinanceOrders(
      bookId: bookId,
      presetType: presetType,
      openReconciliationWorkbench: openReconciliationWorkbench,
      sourceLabel: '洞察双源借贷与单据看板',
    );
  }

  // ===========================================================================
  // 内部辅助函数
  // ===========================================================================

  Future<IncomeExpenseCalendarDto> _fetchCalendarForCurrentState({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    required GroupRole? groupRole,
  }) {
    return _fetchCalendarWithParams(
      bookId: bookId,
      granularity: state.calendarGranularity,
      year: state.calendarYear,
      month: state.calendarMonth,
      startYear: state.calendarStartYear,
      endYear: state.calendarEndYear,
      authorizer: authorizer,
      groupRole: groupRole,
    );
  }

  Future<IncomeExpenseCalendarDto> _fetchCalendarWithParams({
    required int bookId,
    required int granularity,
    required int year,
    required int month,
    required int startYear,
    required int endYear,
    required OrthogonalRbacAuthorizer authorizer,
    required GroupRole? groupRole,
  }) {
    return switch (granularity) {
      1 => _apiService.fetchIncomeExpenseCalendar(
          bookId: bookId,
          granularity: 1,
          year: year,
          month: month,
          authorizer: authorizer,
          targetGroupRole: groupRole,
        ),
      2 => _apiService.fetchIncomeExpenseCalendar(
          bookId: bookId,
          granularity: 2,
          year: year,
          authorizer: authorizer,
          targetGroupRole: groupRole,
        ),
      _ => _apiService.fetchIncomeExpenseCalendar(
          bookId: bookId,
          granularity: 3,
          startYear: startYear,
          endYear: endYear,
          authorizer: authorizer,
          targetGroupRole: groupRole,
        ),
    };
  }

  Future<FinanceOrderV2SummaryDto?> _fetchOrderV2SummarySafely({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    required GroupRole? groupRole,
    required String fallbackCurrency,
  }) async {
    final FinanceOrderSummaryLookupPort? port = _orderSummaryLookupPort;
    if (port == null) {
      return null;
    }
    try {
      return await port.fetchSummary(
        bookId: bookId,
        authorizer: authorizer,
        targetGroupRole: groupRole,
        fallbackCurrencyCode: fallbackCurrency,
      );
    } on Object {
      return null;
    }
  }

  static MonthlyCalendarGridSpec _buildMonthlyGrid({
    required int year,
    required int month,
    required IncomeExpenseCalendarDto calendar,
  }) {
    final Map<String, ({DecimalMoney income, DecimalMoney expense, int incomeCount, int expenseCount})>
        map = <String, ({DecimalMoney income, DecimalMoney expense, int incomeCount, int expenseCount})>{};
    for (final IncomeExpenseCalendarItemDto item in calendar.items) {
      if (item.period.isNotEmpty) {
        map[item.period] = (
          income: item.income,
          expense: item.expense,
          incomeCount: item.incomeCount,
          expenseCount: item.expenseCount,
        );
      }
    }
    return MonthlyCalendarGridSpec.build(
      year: year,
      month: month,
      dayMetricsByIsoDate: map,
    );
  }

  static AnnualIsoHeatmapGridSpec _buildAnnualHeatmapGrid({
    required int year,
    required List<HeatmapDayDto> days,
  }) {
    final Map<String, ({DecimalMoney amount, int count})> map =
        <String, ({DecimalMoney amount, int count})>{};
    for (final HeatmapDayDto d in days) {
      if (d.date.isNotEmpty) {
        map[d.date] = (amount: d.amount, count: d.count);
      }
    }
    return AnnualIsoHeatmapGridSpec.build(
      year: year,
      metricsByIsoDate: map,
    );
  }

  ({
    String startDate,
    String endDate,
    int year,
    int month,
  }) _computeBillingPeriod({
    required int monthStartDay,
    required String serverTimezone,
  }) {
    final DateTime shiftedNow = _utcClockProvider()
        .add(ServerClockFormatter.resolveFixedOffsetForTimezone(serverTimezone));
    final int curY = shiftedNow.year;
    final int curM = shiftedNow.month;
    final int curD = shiftedNow.day;
    final int clampedStart = monthStartDay.clamp(1, 31);

    int anchorDay(int y, int m) {
      final int maxD = DateTime.utc(y, m + 1, 0).day;
      return clampedStart > maxD ? maxD : clampedStart;
    }

    late final DateTime cycleStart;
    late final DateTime cycleEnd;
    if (curD >= anchorDay(curY, curM)) {
      cycleStart = DateTime.utc(curY, curM, anchorDay(curY, curM));
      final int nextY = curM == 12 ? curY + 1 : curY;
      final int nextM = curM == 12 ? 1 : curM + 1;
      cycleEnd = DateTime.utc(nextY, nextM, anchorDay(nextY, nextM))
          .subtract(const Duration(days: 1));
    } else {
      final int prevY = curM == 1 ? curY - 1 : curY;
      final int prevM = curM == 1 ? 12 : curM - 1;
      cycleStart = DateTime.utc(prevY, prevM, anchorDay(prevY, prevM));
      cycleEnd = DateTime.utc(curY, curM, anchorDay(curY, curM))
          .subtract(const Duration(days: 1));
    }

    return (
      startDate: _fmtIsoDate(cycleStart),
      endDate: _fmtIsoDate(cycleEnd),
      year: shiftedNow.year,
      month: shiftedNow.month,
    );
  }

  static ({String clampedStart, String clampedEnd}) _clampDailyRangeTo366(
    String startIso,
    String endIso,
  ) {
    final List<String> sParts = startIso.split('-');
    final List<String> eParts = endIso.split('-');
    final DateTime s = DateTime.utc(
      int.parse(sParts[0]),
      int.parse(sParts[1]),
      int.parse(sParts[2]),
    );
    final DateTime e = DateTime.utc(
      int.parse(eParts[0]),
      int.parse(eParts[1]),
      int.parse(eParts[2]),
    );
    final int span = e.difference(s).inDays + 1;
    if (span <= StatsInsightsApiService.maxDailyRangeDays) {
      return (clampedStart: startIso, clampedEnd: endIso);
    }
    final DateTime clampedS = e.subtract(
      const Duration(days: StatsInsightsApiService.maxDailyRangeDays - 1),
    );
    return (clampedStart: _fmtIsoDate(clampedS), clampedEnd: endIso);
  }

  static ({String compareStart, String compareEnd}) _resolveCompareDateWindow({
    required int compareType,
    required String anchorEndDate,
  }) {
    final List<String> parts = anchorEndDate.split('-');
    final int y = int.parse(parts[0]);
    final int m = int.parse(parts[1]);
    final int d = int.parse(parts[2]);
    if (compareType == 2) {
      final int startY = (y - 4).clamp(1900, y);
      return (
        compareStart: '${startY.toString().padLeft(4, '0')}-01-01',
        compareEnd: anchorEndDate,
      );
    }
    // 按月默认展示最近 6 个月环比窗口（严格 <= 60 个月）
    DateTime cursor = DateTime.utc(y, m);
    for (int i = 0; i < 5; i++) {
      cursor = cursor.month == 1
          ? DateTime.utc(cursor.year - 1, 12)
          : DateTime.utc(cursor.year, cursor.month - 1);
    }
    final DateTime endDt = DateTime.utc(y, m, d);
    return (
      compareStart: _fmtIsoDate(cursor),
      compareEnd: _fmtIsoDate(endDt),
    );
  }

  static List<int> _matchDictionaryIds({
    required int? explicitId,
    required String targetName,
    required List<FilterDictionaryOptionDto> options,
  }) {
    if (explicitId != null && explicitId > 0) {
      return <int>[explicitId];
    }
    final String clean = targetName.trim();
    if (clean.isEmpty) {
      return const <int>[];
    }
    for (final FilterDictionaryOptionDto opt in options) {
      if (opt.id > 0 &&
          (opt.name.trim() == clean || opt.displayLabel.trim() == clean)) {
        return <int>[opt.id];
      }
    }
    return const <int>[];
  }

  static String _fmtIsoDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  static String _formatError(Object error) {
    return switch (error) {
      final FortuneBusinessException e => e.message,
      final RbacPermissionDeniedException e => e.message,
      final ValidationFailure e => e.message,
      final UnauthenticatedSessionException e => e.message,
      _ =>
        '统计洞察请求失败：${FortuneNetworkErrorSanitizer.toUserFriendlyMessage(error)}',
    };
  }

  @override
  Future<void> close() async {
    await _scopeSub?.cancel();
    await _coordSub?.cancel();
    await super.close();
  }
}

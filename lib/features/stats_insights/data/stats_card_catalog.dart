import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:meta/meta.dart';

/// 统计洞察主舞台法定 9 张卡片唯一标识枚举（严格对齐《卷 A-02 §4.4 StatsCardCatalog》）。
enum StatsCardId {
  overview('overview', '收支结余总览', 'Cash Flow Summary'),
  calendar('calendar', '收支日历与热力快览', 'Calendar & Heatmap Snapshot'),
  insight('insight', '借贷与报销概览', 'Loans & Claims Snapshot'),
  dimensionPreview('dimensionPreview', '多维收支分布快览', 'Multi-Dimension Breakdown'),
  trend('trend', '收支趋势与日序列', 'Income & Expense Trends'),
  categoryShare('categoryShare', '分类收支构成占比', 'Category Share'),
  tags('tags', '交易标签排行', 'Top Tags'),
  payees('payees', '交易对象排行', 'Top Payees'),
  moreReports('moreReports', '更多深度洞察报表', 'More Deep Reports');

  const StatsCardId(this.wireId, this.titleZh, this.titleEn);

  final String wireId;
  final String titleZh;
  final String titleEn;

  String titleForLocale(String? languageCode) =>
      (languageCode ?? 'zh').toLowerCase().startsWith('en') ? titleEn : titleZh;

  /// `moreReports` 为进入 View 6.1 / View 6.2 的保底锚点卡，归一化固定置底且禁止隐藏（对齐《卷 A-02 §4.4》）。
  bool get isPinnedBottomAnchor => this == StatsCardId.moreReports;

  static StatsCardId? tryFromWireId(String? raw) {
    if (raw == null) {
      return null;
    }
    final String clean = raw.trim();
    for (final StatsCardId item in values) {
      if (item.wireId == clean) {
        return item;
      }
    }
    return null;
  }
}

/// 统计洞察 9 卡目录与 `fortune.preferences.stats.layout` 幂等归一化契约（对齐《卷 A-02 §4.4》与门禁 `G-M5-03`）。
@immutable
final class StatsCardCatalog {
  const StatsCardCatalog._();

  static const String preferencesKey = LegacyStorageKeys.legacyStatsLayout;
  static const String v3MirrorPreferencesKey = LegacyStorageKeys.v3StatsLayout;

  /// 法定 9 张洞察卡片默认全序列（第 9 项恒为 `moreReports`）。
  static const List<StatsCardId> canonicalOrder = StatsCardId.values;

  /// 默认无隐藏卡片。
  static const Set<StatsCardId> defaultHidden = <StatsCardId>{};

  static final StatsLayoutConfig defaultConfig = StatsLayoutConfig(
    order: canonicalOrder,
    hidden: defaultHidden,
  );
}

/// 统计洞察 9 卡双通道布局持久化模型（JSON 格式：`{"order":[...],"hidden":[...]}`）。
///
/// 【工程约束 / 防误报】
/// 无论本地注入何种乱序、缺项、重复或把 `moreReports` 置于首项/隐藏集合的脏 JSON，
/// 构造函数与 `fromJsonString` 均 100% 幂等强制：
/// 1. `order.length == 9` 且无重复；
/// 2. `order.last == StatsCardId.moreReports`（归一化固定置底）；
/// 3. `!hidden.contains(StatsCardId.moreReports)`（永不可被隐藏，防止深度报表入口丢失）。
@immutable
class StatsLayoutConfig extends Equatable {
  StatsLayoutConfig({
    required Iterable<StatsCardId> order,
    required Iterable<StatsCardId> hidden,
  })  : order = List<StatsCardId>.unmodifiable(_normalizeOrder(order)),
        hidden = Set<StatsCardId>.unmodifiable(_normalizeHidden(hidden));

  factory StatsLayoutConfig.fromJsonString(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) {
      return StatsCardCatalog.defaultConfig;
    }
    try {
      final Object? decoded = jsonDecode(rawJson.trim());
      if (decoded is! Map) {
        return StatsCardCatalog.defaultConfig;
      }
      final Object? rawOrder = decoded['order'];
      final Object? rawHidden = decoded['hidden'];

      final List<StatsCardId> parsedOrder = <StatsCardId>[];
      if (rawOrder is Iterable) {
        for (final Object? entry in rawOrder) {
          final StatsCardId? id =
              StatsCardId.tryFromWireId(entry?.toString());
          if (id != null && !parsedOrder.contains(id)) {
            parsedOrder.add(id);
          }
        }
      }

      final Set<StatsCardId> parsedHidden = <StatsCardId>{};
      if (rawHidden is Iterable) {
        for (final Object? entry in rawHidden) {
          final StatsCardId? id =
              StatsCardId.tryFromWireId(entry?.toString());
          if (id != null && !id.isPinnedBottomAnchor) {
            parsedHidden.add(id);
          }
        }
      } else if (rawOrder == null) {
        return StatsCardCatalog.defaultConfig;
      }

      return StatsLayoutConfig(
        order: parsedOrder,
        hidden: parsedHidden,
      );
    } on FormatException {
      return StatsCardCatalog.defaultConfig;
    }
  }

  final List<StatsCardId> order;
  final Set<StatsCardId> hidden;

  List<StatsCardId> get visibleCards => order
      .where((StatsCardId id) => !hidden.contains(id))
      .toList(growable: false);

  /// 前 8 张可自由重排/可隐藏的可见卡片（不含固定置底的 `moreReports`）。
  List<StatsCardId> get movableVisibleCards => order
      .where(
        (StatsCardId id) => !id.isPinnedBottomAnchor && !hidden.contains(id),
      )
      .toList(growable: false);

  List<StatsCardId> get hiddenCards => order
      .where(
        (StatsCardId id) => !id.isPinnedBottomAnchor && hidden.contains(id),
      )
      .toList(growable: false);

  bool isCardVisible(StatsCardId id) =>
      id.isPinnedBottomAnchor || !hidden.contains(id);

  bool canMoveCardUp(StatsCardId cardId) {
    if (cardId.isPinnedBottomAnchor || hidden.contains(cardId)) {
      return false;
    }
    final List<StatsCardId> movables = movableVisibleCards;
    return movables.indexOf(cardId) > 0;
  }

  bool canMoveCardDown(StatsCardId cardId) {
    if (cardId.isPinnedBottomAnchor || hidden.contains(cardId)) {
      return false;
    }
    final List<StatsCardId> movables = movableVisibleCards;
    final int idx = movables.indexOf(cardId);
    return idx >= 0 && idx < movables.length - 1;
  }

  bool canHideCard(StatsCardId cardId) =>
      !cardId.isPinnedBottomAnchor && !hidden.contains(cardId);

  /// 通道一（长按拖拽重排可见卡片）：原位保留隐藏卡槽位，且强制锁定 `moreReports` 永驻末尾。
  StatsLayoutConfig reorderVisibleCards(
    int oldVisibleIndex,
    int newVisibleIndex,
  ) {
    final List<StatsCardId> vis = List<StatsCardId>.of(visibleCards);
    if (oldVisibleIndex < 0 ||
        oldVisibleIndex >= vis.length ||
        vis.length <= 1) {
      return this;
    }
    if (vis[oldVisibleIndex].isPinnedBottomAnchor) {
      return this;
    }
    final List<StatsCardId> movables = List<StatsCardId>.of(movableVisibleCards);
    if (oldVisibleIndex >= movables.length || movables.length <= 1) {
      return this;
    }
    final int clampedTarget = newVisibleIndex.clamp(0, movables.length - 1);
    if (clampedTarget == oldVisibleIndex) {
      return this;
    }
    final StatsCardId moved = movables.removeAt(oldVisibleIndex);
    movables.insert(clampedTarget, moved);
    return _rebuildPreservingHiddenAndBottomAnchor(movables);
  }

  /// 通道二（`>= 44×44pt` 无障碍上移按钮）：将可移动可见卡上移 1 位。
  StatsLayoutConfig moveVisibleCardUp(StatsCardId cardId) {
    if (!canMoveCardUp(cardId)) {
      return this;
    }
    final List<StatsCardId> movables = List<StatsCardId>.of(movableVisibleCards);
    final int idx = movables.indexOf(cardId);
    final StatsCardId tmp = movables[idx - 1];
    movables[idx - 1] = movables[idx];
    movables[idx] = tmp;
    return _rebuildPreservingHiddenAndBottomAnchor(movables);
  }

  /// 通道二（`>= 44×44pt` 无障碍下移按钮）：将可移动可见卡下移 1 位（不可越过置底 `moreReports`）。
  StatsLayoutConfig moveVisibleCardDown(StatsCardId cardId) {
    if (!canMoveCardDown(cardId)) {
      return this;
    }
    final List<StatsCardId> movables = List<StatsCardId>.of(movableVisibleCards);
    final int idx = movables.indexOf(cardId);
    final StatsCardId tmp = movables[idx + 1];
    movables[idx + 1] = movables[idx];
    movables[idx] = tmp;
    return _rebuildPreservingHiddenAndBottomAnchor(movables);
  }

  /// 隐藏指定卡片至隐藏托盘（`moreReports` 恒定禁止隐藏）。
  StatsLayoutConfig hideCard(StatsCardId cardId) {
    if (!canHideCard(cardId)) {
      return this;
    }
    return StatsLayoutConfig(
      order: order,
      hidden: <StatsCardId>{...hidden, cardId},
    );
  }

  /// 从隐藏托盘一键恢复显示卡片。
  StatsLayoutConfig restoreHiddenCard(StatsCardId cardId) {
    if (!hidden.contains(cardId)) {
      return this;
    }
    final Set<StatsCardId> nextHidden = Set<StatsCardId>.of(hidden)
      ..remove(cardId);
    return StatsLayoutConfig(
      order: order,
      hidden: nextHidden,
    );
  }

  String toJsonString() {
    final List<String> orderedIds =
        order.map((StatsCardId c) => c.wireId).toList(growable: false);
    final List<String> hiddenIds = order
        .where(
          (StatsCardId c) => !c.isPinnedBottomAnchor && hidden.contains(c),
        )
        .map((StatsCardId c) => c.wireId)
        .toList(growable: false);
    return jsonEncode(<String, Object?>{
      'order': orderedIds,
      'hidden': hiddenIds,
    });
  }

  StatsLayoutConfig _rebuildPreservingHiddenAndBottomAnchor(
    List<StatsCardId> reorderedMovables,
  ) {
    final List<StatsCardId> rebuilt = <StatsCardId>[];
    int cursor = 0;
    for (final StatsCardId slot in order) {
      if (slot.isPinnedBottomAnchor) {
        continue;
      }
      if (hidden.contains(slot)) {
        rebuilt.add(slot);
      } else {
        rebuilt.add(reorderedMovables[cursor]);
        cursor += 1;
      }
    }
    rebuilt.add(StatsCardId.moreReports);
    return StatsLayoutConfig(order: rebuilt, hidden: hidden);
  }

  static List<StatsCardId> _normalizeOrder(Iterable<StatsCardId> candidate) {
    final List<StatsCardId> out = <StatsCardId>[];
    for (final StatsCardId id in candidate) {
      if (!id.isPinnedBottomAnchor && !out.contains(id)) {
        out.add(id);
      }
    }
    for (final StatsCardId canonical in StatsCardCatalog.canonicalOrder) {
      if (!canonical.isPinnedBottomAnchor && !out.contains(canonical)) {
        out.add(canonical);
      }
    }
    out.add(StatsCardId.moreReports);
    return out;
  }

  static Set<StatsCardId> _normalizeHidden(Iterable<StatsCardId> candidate) {
    final Set<StatsCardId> out = <StatsCardId>{};
    for (final StatsCardId id in candidate) {
      if (!id.isPinnedBottomAnchor) {
        out.add(id);
      }
    }
    return out;
  }

  @override
  List<Object?> get props => <Object?>[order, hidden];
}

/// 统计洞察 9 卡偏好持久化仓储（双向同步 `fortune.preferences.stats.layout` 与 `fortune.v3.preferences.stats.layout`）。
class StatsPreferencesStore {
  StatsPreferencesStore({LegacyPreferencesDriver? preferencesDriver})
      : _driver = preferencesDriver ?? InMemoryLegacyPreferencesDriver();

  final LegacyPreferencesDriver _driver;

  Future<StatsLayoutConfig> readLayoutConfig() async {
    final String? primaryRaw =
        await _driver.readString(StatsCardCatalog.preferencesKey);
    if (primaryRaw != null && primaryRaw.trim().isNotEmpty) {
      final StatsLayoutConfig normalized =
          StatsLayoutConfig.fromJsonString(primaryRaw);
      final String canonicalJson = normalized.toJsonString();
      if (canonicalJson != primaryRaw.trim()) {
        await writeLayoutConfig(normalized);
      }
      return normalized;
    }
    final String? mirrorRaw =
        await _driver.readString(StatsCardCatalog.v3MirrorPreferencesKey);
    if (mirrorRaw != null && mirrorRaw.trim().isNotEmpty) {
      final StatsLayoutConfig normalized =
          StatsLayoutConfig.fromJsonString(mirrorRaw);
      final String canonicalJson = normalized.toJsonString();
      if (canonicalJson != mirrorRaw.trim()) {
        await writeLayoutConfig(normalized);
      }
      return normalized;
    }
    return StatsCardCatalog.defaultConfig;
  }

  Future<void> writeLayoutConfig(StatsLayoutConfig config) async {
    final String encoded = config.toJsonString();
    await _driver.writeString(StatsCardCatalog.preferencesKey, encoded);
    await _driver.writeString(
      StatsCardCatalog.v3MirrorPreferencesKey,
      encoded,
    );
  }

  Future<StatsLayoutConfig> resetToDefault() async {
    final StatsLayoutConfig def = StatsCardCatalog.defaultConfig;
    await writeLayoutConfig(def);
    return def;
  }

  Future<int> readBillingMonthStartDay() async {
    for (final String key in <String>[
      LegacyStorageKeys.calendarMonthStartDayAlias,
      LegacyStorageKeys.legacyBillingMonthStartDay,
      LegacyStorageKeys.v3BillingMonthStartDay,
    ]) {
      final int? directInt = await _driver.readInt(key);
      if (directInt != null && directInt >= 1 && directInt <= 31) {
        return directInt;
      }
      final String? rawStr = await _driver.readString(key);
      if (rawStr != null) {
        final int? parsed = int.tryParse(rawStr.trim());
        if (parsed != null && parsed >= 1 && parsed <= 31) {
          return parsed;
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

/// View 6.1 按日收支月历单格模型（包含前导/尾部补齐占位格与真实自然日格，总格数严格为 `N × 7`）。
@immutable
class MonthlyCalendarCellSpec extends Equatable {
  MonthlyCalendarCellSpec({
    required this.slotIndex,
    required this.isPlaceholder,
    this.dayOfMonth,
    this.isoDateText,
    DecimalMoney? income,
    DecimalMoney? expense,
    this.incomeCount = 0,
    this.expenseCount = 0,
  })  : income = income ?? DecimalMoney.zero,
        expense = expense ?? DecimalMoney.zero;

  final int slotIndex;
  final bool isPlaceholder;
  final int? dayOfMonth;
  final String? isoDateText;
  final DecimalMoney income;
  final DecimalMoney expense;
  final int incomeCount;
  final int expenseCount;

  bool get hasActivity =>
      !income.isZero || !expense.isZero || incomeCount > 0 || expenseCount > 0;

  @override
  List<Object?> get props => <Object?>[
        slotIndex,
        isPlaceholder,
        dayOfMonth,
        isoDateText,
        income,
        expense,
        incomeCount,
        expenseCount,
      ];
}

/// View 6.1 按日收支月历完整 `N × 7`（`28 / 35 / 42`）矩形网格计算器（ISO 周一为首列）。
@immutable
class MonthlyCalendarGridSpec extends Equatable {
  MonthlyCalendarGridSpec({
    required this.year,
    required this.month,
    required this.leadingPlaceholderCount,
    required this.daysInMonth,
    required this.trailingPlaceholderCount,
    required List<MonthlyCalendarCellSpec> cells,
  }) : cells = List<MonthlyCalendarCellSpec>.unmodifiable(cells);

  factory MonthlyCalendarGridSpec.build({
    required int year,
    required int month,
    Map<String, ({DecimalMoney income, DecimalMoney expense, int incomeCount, int expenseCount})>
        dayMetricsByIsoDate =
        const <String, ({DecimalMoney income, DecimalMoney expense, int incomeCount, int expenseCount})>{},
  }) {
    final DateTime firstDay = DateTime.utc(year, month);
    final int daysCount = DateTime.utc(year, month + 1, 0).day;
    // ISO 8601: Monday = 1 .. Sunday = 7 -> 前导占位 0..6
    final int leading = firstDay.weekday - 1;
    final int used = leading + daysCount;
    final int trailing = (7 - (used % 7)) % 7;

    final List<MonthlyCalendarCellSpec> built = <MonthlyCalendarCellSpec>[];
    int slot = 0;
    for (int i = 0; i < leading; i++) {
      built.add(
        MonthlyCalendarCellSpec(
          slotIndex: slot,
          isPlaceholder: true,
        ),
      );
      slot += 1;
    }

    final String yStr = year.toString().padLeft(4, '0');
    final String mStr = month.toString().padLeft(2, '0');
    for (int day = 1; day <= daysCount; day++) {
      final String dStr = day.toString().padLeft(2, '0');
      final String iso = '$yStr-$mStr-$dStr';
      final ({
        DecimalMoney income,
        DecimalMoney expense,
        int incomeCount,
        int expenseCount,
      })? metric = dayMetricsByIsoDate[iso];
      built.add(
        MonthlyCalendarCellSpec(
          slotIndex: slot,
          isPlaceholder: false,
          dayOfMonth: day,
          isoDateText: iso,
          income: metric?.income ?? DecimalMoney.zero,
          expense: metric?.expense ?? DecimalMoney.zero,
          incomeCount: metric?.incomeCount ?? 0,
          expenseCount: metric?.expenseCount ?? 0,
        ),
      );
      slot += 1;
    }

    for (int i = 0; i < trailing; i++) {
      built.add(
        MonthlyCalendarCellSpec(
          slotIndex: slot,
          isPlaceholder: true,
        ),
      );
      slot += 1;
    }

    return MonthlyCalendarGridSpec(
      year: year,
      month: month,
      leadingPlaceholderCount: leading,
      daysInMonth: daysCount,
      trailingPlaceholderCount: trailing,
      cells: built,
    );
  }

  final int year;
  final int month;
  final int leadingPlaceholderCount;
  final int daysInMonth;
  final int trailingPlaceholderCount;
  final List<MonthlyCalendarCellSpec> cells;

  int get totalCells => cells.length;

  int get rowCount => cells.length ~/ 7;

  @override
  List<Object?> get props => <Object?>[
        year,
        month,
        leadingPlaceholderCount,
        daysInMonth,
        trailingPlaceholderCount,
        cells,
      ];
}

/// View 6.1 年度真 365/366 天热力图单槽位模型。
@immutable
class AnnualHeatmapSlotSpec extends Equatable {
  AnnualHeatmapSlotSpec({
    required this.weekColumnIndex,
    required this.weekdayRowIndex,
    required this.isPaddingSlot,
    this.isoDateText,
    this.month,
    this.dayOfMonth,
    DecimalMoney? amount,
    this.count = 0,
    this.rawIntensityBucket = 0,
  }) : amount = amount ?? DecimalMoney.zero;

  /// 周列索引：`0 .. weekColumns - 1`（`53` 列或闰年周日开年 `54` 列）。
  final int weekColumnIndex;

  /// ISO 星期行索引：`0 = 周一 .. 6 = 周日`。
  final int weekdayRowIndex;
  final bool isPaddingSlot;
  final String? isoDateText;
  final int? month;
  final int? dayOfMonth;
  final DecimalMoney amount;
  final int count;

  /// 未脱敏原始热力阶梯 `0..4`（渲染时必须经过 `AmountPrivacyMasker.neutralizeHeatmapIntensity` 过滤！）。
  final int rawIntensityBucket;

  @override
  List<Object?> get props => <Object?>[
        weekColumnIndex,
        weekdayRowIndex,
        isPaddingSlot,
        isoDateText,
        month,
        dayOfMonth,
        amount,
        count,
        rawIntensityBucket,
      ];
}

/// View 6.1 真 365/366 天 ISO 星期一对齐年度热力矩阵计算器（`53 × 7` 或闰年周日起始自动扩展 `54 × 7`）。
@immutable
class AnnualIsoHeatmapGridSpec extends Equatable {
  AnnualIsoHeatmapGridSpec({
    required this.year,
    required this.daysInYear,
    required this.leadingEmptyCount,
    required this.trailingEmptyCount,
    required this.weekColumns,
    required this.maxDailyAmount,
    required List<DecimalMoney> tierThresholds,
    required List<AnnualHeatmapSlotSpec> slots,
  })  : tierThresholds = List<DecimalMoney>.unmodifiable(tierThresholds),
        slots = List<AnnualHeatmapSlotSpec>.unmodifiable(slots);

  factory AnnualIsoHeatmapGridSpec.build({
    required int year,
    Map<String, ({DecimalMoney amount, int count})> metricsByIsoDate =
        const <String, ({DecimalMoney amount, int count})>{},
  }) {
    final DateTime jan1 = DateTime.utc(year);
    final DateTime dec31 = DateTime.utc(year, 12, 31);
    final int daysInYear = dec31.difference(jan1).inDays + 1;
    final int leadingEmpty = jan1.weekday - 1;
    final int rawUsedSlots = leadingEmpty + daysInYear;
    final int weekCols = (rawUsedSlots + 6) ~/ 7;
    final int totalGridSlots = weekCols * 7;
    final int trailingEmpty = totalGridSlots - rawUsedSlots;

    DecimalMoney maxAmt = DecimalMoney.zero;
    for (final ({DecimalMoney amount, int count}) m in metricsByIsoDate.values) {
      final DecimalMoney absVal = m.amount.abs();
      if (absVal.compareTo(maxAmt) > 0) {
        maxAmt = absVal;
      }
    }

    // 4 档正数阶梯阈值（25% / 50% / 75% / 100% of maxDailyAmount，纯 Decimal 零浮点计算）
    final List<DecimalMoney> thresholds = maxAmt.isZero
        ? <DecimalMoney>[
            DecimalMoney.zero,
            DecimalMoney.zero,
            DecimalMoney.zero,
            DecimalMoney.zero,
          ]
        : <DecimalMoney>[
            DecimalMoney(
              (maxAmt.value * Decimal.parse('0.25')).round(scale: 2),
            ),
            DecimalMoney(
              (maxAmt.value * Decimal.parse('0.50')).round(scale: 2),
            ),
            DecimalMoney(
              (maxAmt.value * Decimal.parse('0.75')).round(scale: 2),
            ),
            maxAmt,
          ];

    int resolveBucket(DecimalMoney amount, int count) {
      final DecimalMoney absAmt = amount.abs();
      if (absAmt.isZero && count <= 0) {
        return 0;
      }
      if (maxAmt.isZero) {
        return count > 0 ? 1 : 0;
      }
      if (absAmt.compareTo(thresholds[0]) <= 0) {
        return 1;
      }
      if (absAmt.compareTo(thresholds[1]) <= 0) {
        return 2;
      }
      if (absAmt.compareTo(thresholds[2]) <= 0) {
        return 3;
      }
      return 4;
    }

    final List<AnnualHeatmapSlotSpec> allSlots = <AnnualHeatmapSlotSpec>[];
    for (int i = 0; i < leadingEmpty; i++) {
      allSlots.add(
        AnnualHeatmapSlotSpec(
          weekColumnIndex: i ~/ 7,
          weekdayRowIndex: i % 7,
          isPaddingSlot: true,
        ),
      );
    }

    for (int dayOffset = 0; dayOffset < daysInYear; dayOffset++) {
      final DateTime cur = jan1.add(Duration(days: dayOffset));
      final String iso =
          '${cur.year.toString().padLeft(4, '0')}-${cur.month.toString().padLeft(2, '0')}-${cur.day.toString().padLeft(2, '0')}';
      final ({DecimalMoney amount, int count})? metric = metricsByIsoDate[iso];
      final DecimalMoney amt = metric?.amount ?? DecimalMoney.zero;
      final int cnt = metric?.count ?? 0;
      final int flatIndex = leadingEmpty + dayOffset;
      allSlots.add(
        AnnualHeatmapSlotSpec(
          weekColumnIndex: flatIndex ~/ 7,
          weekdayRowIndex: flatIndex % 7,
          isPaddingSlot: false,
          isoDateText: iso,
          month: cur.month,
          dayOfMonth: cur.day,
          amount: amt,
          count: cnt,
          rawIntensityBucket: resolveBucket(amt, cnt),
        ),
      );
    }

    for (int i = 0; i < trailingEmpty; i++) {
      final int flatIndex = rawUsedSlots + i;
      allSlots.add(
        AnnualHeatmapSlotSpec(
          weekColumnIndex: flatIndex ~/ 7,
          weekdayRowIndex: flatIndex % 7,
          isPaddingSlot: true,
        ),
      );
    }

    return AnnualIsoHeatmapGridSpec(
      year: year,
      daysInYear: daysInYear,
      leadingEmptyCount: leadingEmpty,
      trailingEmptyCount: trailingEmpty,
      weekColumns: weekCols,
      maxDailyAmount: maxAmt,
      tierThresholds: thresholds,
      slots: allSlots,
    );
  }

  final int year;
  final int daysInYear;
  final int leadingEmptyCount;
  final int trailingEmptyCount;

  /// `53`（常规平年/普通闰年）或 `54`（周日开年的闰年，如 `2012` / `2040`：`6 + 366 = 372` -> `54 × 7`）。
  final int weekColumns;
  final DecimalMoney maxDailyAmount;
  final List<DecimalMoney> tierThresholds;
  final List<AnnualHeatmapSlotSpec> slots;

  List<AnnualHeatmapSlotSpec> realDaysForMonth(int targetMonth) => slots
      .where(
        (AnnualHeatmapSlotSpec s) => !s.isPaddingSlot && s.month == targetMonth,
      )
      .toList(growable: false);

  List<AnnualHeatmapSlotSpec> realDaysForWeekColumn(int targetWeekColumn) =>
      slots
          .where(
            (AnnualHeatmapSlotSpec s) =>
                !s.isPaddingSlot && s.weekColumnIndex == targetWeekColumn,
          )
          .toList(growable: false);

  @override
  List<Object?> get props => <Object?>[
        year,
        daysInYear,
        leadingEmptyCount,
        trailingEmptyCount,
        weekColumns,
        maxDailyAmount,
        tierThresholds,
        slots,
      ];
}

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/errors/fortune_failure.dart';
import 'package:fortuneboot/core/l10n/compiled_locale_catalog.g.dart';
import 'package:fortuneboot/domain_shared/master_data/master_data_shared_contracts.dart';
import 'package:meta/meta.dart';

/// 四频可视化周期模式枚举（对齐《卷 A-02 §4.1 #4》与《卷 B-02 §6 第一段》）。
enum VisualCronFrequency {
  daily('daily', '每日', 'Daily'),
  weekly('weekly', '每周', 'Weekly'),
  monthly('monthly', '每月', 'Monthly'),
  yearly('yearly', '每年', 'Yearly');

  const VisualCronFrequency(this.wireKey, this.labelZh, this.labelEn);

  final String wireKey;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String? languageCode) =>
      CompiledLocaleCatalog.t(languageCode, 'enum.cron_freq.$wireKey');
}

/// Quartz 星期枚举（周一至周日 UI 展示顺序；输出采用无歧义英文三字母缩写 `MON..SUN`，双向兼容解析 Quartz 数字 `1=SUN..7=SAT`）。
enum QuartzWeekday {
  mon('MON', 2, DateTime.monday, '周一', 'Mon'),
  tue('TUE', 3, DateTime.tuesday, '周二', 'Tue'),
  wed('WED', 4, DateTime.wednesday, '周三', 'Wed'),
  thu('THU', 5, DateTime.thursday, '周四', 'Thu'),
  fri('FRI', 6, DateTime.friday, '周五', 'Fri'),
  sat('SAT', 7, DateTime.saturday, '周六', 'Sat'),
  sun('SUN', 1, DateTime.sunday, '周日', 'Sun');

  const QuartzWeekday(
    this.quartzSymbol,
    this.quartzNumber,
    this.isoWeekday,
    this.labelZh,
    this.labelEn,
  );

  /// Quartz 标准英文三字母符号（`MON..SUN`）。
  final String quartzSymbol;

  /// Quartz 数字星期编码（注意 Quartz 中 `1 = SUN`, `2 = MON`, ..., `7 = SAT`）。
  final int quartzNumber;

  /// Dart `DateTime.weekday` ISO 编码（`1 = Monday .. 7 = Sunday`）。
  final int isoWeekday;

  final String labelZh;
  final String labelEn;

  String labelForLocale(String? languageCode) =>
      CompiledLocaleCatalog.t(languageCode, 'enum.weekday.$quartzSymbol');

  /// 双向解析单个 Quartz 星期 token（仅接受无修饰符的 `MON..SUN` 或 `1..7`；含 `#`/`L`/`/`/`-` 返回 `null`）。
  static QuartzWeekday? tryParseSingleToken(String rawToken) {
    final String upper = rawToken.trim().toUpperCase();
    if (upper.isEmpty) {
      return null;
    }
    for (final QuartzWeekday item in values) {
      if (item.quartzSymbol == upper || '${item.quartzNumber}' == upper) {
        return item;
      }
    }
    return null;
  }

  static QuartzWeekday fromIsoWeekday(int iso) {
    for (final QuartzWeekday item in values) {
      if (item.isoWeekday == iso) {
        return item;
      }
    }
    return QuartzWeekday.mon;
  }
}

/// 四频单时间点可视化 Quartz 6 域 Cron 规格值对象。
@immutable
class VisualCronSpec extends Equatable {
  VisualCronSpec({
    this.frequency = VisualCronFrequency.monthly,
    int hour = 8,
    int minute = 0,
    List<QuartzWeekday> weekdays = const <QuartzWeekday>[QuartzWeekday.mon],
    int dayOfMonth = 1,
    this.isLastDayOfMonth = false,
    int month = 1,
  })  : hour = hour.clamp(0, 23),
        minute = minute.clamp(0, 59),
        month = month.clamp(1, 12),
        dayOfMonth = frequency == VisualCronFrequency.yearly
            ? dayOfMonth.clamp(1, maxValidDayForMonth(month.clamp(1, 12)))
            : dayOfMonth.clamp(1, 31),
        weekdays = _normalizeNonEmptyWeekdays(weekdays);

  final VisualCronFrequency frequency;
  final int hour;
  final int minute;

  /// 每周模式选中的星期集合（**恒保底至少 1 天，按周一..周日固定顺序排列**）。
  final List<QuartzWeekday> weekdays;

  /// 每月（`1..31`）或每年（`1..maxValidDayForMonth(month)`）执行日。
  final int dayOfMonth;

  /// 每月模式是否启用 `L`（月末最后一天）。
  final bool isLastDayOfMonth;

  /// 每年模式月份（`1..12`）。
  final int month;

  /// 指定月份允许的最大合法日期（1/3/5/7/8/10/12 月 31 日，4/6/9/11 月 30 日，2 月支持至 29 日）。
  static int maxValidDayForMonth(int month) {
    return switch (month) {
      2 => 29,
      4 || 6 || 9 || 11 => 30,
      _ => 31,
    };
  }

  static List<QuartzWeekday> _normalizeNonEmptyWeekdays(
    Iterable<QuartzWeekday> raw,
  ) {
    final Set<QuartzWeekday> set = raw.toSet();
    if (set.isEmpty) {
      return const <QuartzWeekday>[QuartzWeekday.mon];
    }
    final List<QuartzWeekday> ordered = QuartzWeekday.values
        .where(set.contains)
        .toList(growable: false);
    return List<QuartzWeekday>.unmodifiable(ordered);
  }

  /// 切换某个星期的选中状态：**若当前仅剩最后 1 个选中星期，点击该星期强制保持不变，严禁产生空集！**
  VisualCronSpec toggleWeekday(QuartzWeekday target) {
    final Set<QuartzWeekday> next = weekdays.toSet();
    if (next.contains(target)) {
      if (next.length <= 1) {
        return this;
      }
      next.remove(target);
    } else {
      next.add(target);
    }
    return copyWith(weekdays: next.toList(growable: false));
  }

  /// 生成标准无歧义 Quartz 6 域 Cron 表达式（第 4 域日与第 6 域周严格 `?` 互斥）。
  String toQuartzCron() {
    switch (frequency) {
      case VisualCronFrequency.daily:
        return '0 $minute $hour * * ?';
      case VisualCronFrequency.weekly:
        final String dowText =
            weekdays.map((QuartzWeekday w) => w.quartzSymbol).join(',');
        return '0 $minute $hour ? * $dowText';
      case VisualCronFrequency.monthly:
        final String domText = isLastDayOfMonth ? 'L' : '$dayOfMonth';
        return '0 $minute $hour $domText * ?';
      case VisualCronFrequency.yearly:
        final int clampedDay =
            dayOfMonth.clamp(1, maxValidDayForMonth(month));
        return '0 $minute $hour $clampedDay $month ?';
    }
  }

  String get summaryZh {
    final String hh = hour.toString().padLeft(2, '0');
    final String mm = minute.toString().padLeft(2, '0');
    return switch (frequency) {
      VisualCronFrequency.daily => '每日 $hh:$mm 自动执行',
      VisualCronFrequency.weekly =>
        '每周 ${weekdays.map((QuartzWeekday w) => w.labelZh).join("、")} $hh:$mm 自动执行',
      VisualCronFrequency.monthly => isLastDayOfMonth
          ? '每月最后一天 (L) $hh:$mm 自动执行'
          : '每月 $dayOfMonth 日 $hh:$mm 自动执行',
      VisualCronFrequency.yearly =>
        '每年 $month 月 $dayOfMonth 日 $hh:$mm 自动执行',
    };
  }

  String summaryForLocale(String? languageCode) {
    if (!(languageCode ?? 'zh').toLowerCase().startsWith('en')) {
      return summaryZh;
    }
    final String hh = hour.toString().padLeft(2, '0');
    final String mm = minute.toString().padLeft(2, '0');
    return switch (frequency) {
      VisualCronFrequency.daily => 'Daily at $hh:$mm',
      VisualCronFrequency.weekly =>
        'Weekly on ${weekdays.map((QuartzWeekday w) => w.labelEn).join(", ")} at $hh:$mm',
      VisualCronFrequency.monthly => isLastDayOfMonth
          ? 'Monthly on last day (L) at $hh:$mm'
          : 'Monthly on day $dayOfMonth at $hh:$mm',
      VisualCronFrequency.yearly =>
        'Yearly on $month/$dayOfMonth at $hh:$mm',
    };
  }

  VisualCronSpec copyWith({
    VisualCronFrequency? frequency,
    int? hour,
    int? minute,
    List<QuartzWeekday>? weekdays,
    int? dayOfMonth,
    bool? isLastDayOfMonth,
    int? month,
  }) {
    final VisualCronFrequency nextFreq = frequency ?? this.frequency;
    final int nextMonth = (month ?? this.month).clamp(1, 12);
    final int rawDay = dayOfMonth ?? this.dayOfMonth;
    final int clampedDay = nextFreq == VisualCronFrequency.yearly
        ? rawDay.clamp(1, maxValidDayForMonth(nextMonth))
        : rawDay.clamp(1, 31);

    return VisualCronSpec(
      frequency: nextFreq,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      weekdays: weekdays ?? this.weekdays,
      dayOfMonth: clampedDay,
      isLastDayOfMonth: nextFreq == VisualCronFrequency.monthly &&
          (isLastDayOfMonth ?? this.isLastDayOfMonth),
      month: nextMonth,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        frequency,
        hour,
        minute,
        weekdays,
        dayOfMonth,
        isLastDayOfMonth,
        month,
      ];
}

/// 双向纯函数 Quartz 6 域 Cron 编解码、前置 `<= 100` 字符 / `>= 1h` 间隔守卫与 `serverTimezone` 执行时间推算器（对齐门禁 `G-M5-02`）。
@immutable
final class QuartzVisualCronCodec {
  const QuartzVisualCronCodec._();

  /// `FortuneRecurringBillRuleAddCommand.cronExpression` 字符硬上限：`100`。
  static const int maxCronLength = 100;

  /// 相邻两次周期触发最小合法间隔：`3,600` 秒（`1 小时`）。
  static const int minFireIntervalSeconds = 3600;

  static final RegExp _plainDigitsRegex = RegExp(r'^\d+$');

  static const Map<String, int> _monthAliasMap = <String, int>{
    'JAN': 1,
    'FEB': 2,
    'MAR': 3,
    'APR': 4,
    'MAY': 5,
    'JUN': 6,
    'JUL': 7,
    'AUG': 8,
    'SEP': 9,
    'OCT': 10,
    'NOV': 11,
    'DEC': 12,
  };

  /// 尝试将任意 Quartz Cron 表达式无损解析为四频单时间点 [VisualCronSpec]；
  /// 若表达式为空、超长、含步长（如 `0 0 */6 * * ?`）、第 N 周星期（如 `0 15 10 ? * 6#3`）、多小时或多分钟等无法无损编辑的复杂语法，
  /// 一律返回 `null`，驱动 UI 进入「自定义周期规则 · 暂不支持可视化修改」只读态并彻底移除保存按钮！
  static VisualCronSpec? tryParse(String? rawCron) {
    if (rawCron == null) {
      return null;
    }
    final String trimmed = rawCron.trim();
    if (trimmed.isEmpty ||
        rawCron.length > maxCronLength ||
        trimmed.length > maxCronLength) {
      return null;
    }
    final List<String> fields = trimmed.split(RegExp(r'\s+'));
    if (fields.length != 6 && !(fields.length == 7 && fields[6] == '*')) {
      return null;
    }

    final int? sec = _parseExactBoundedInt(fields[0], 0, 59);
    if (sec != 0) {
      return null;
    }
    final int? minute = _parseExactBoundedInt(fields[1], 0, 59);
    final int? hour = _parseExactBoundedInt(fields[2], 0, 23);
    if (minute == null || hour == null) {
      return null;
    }

    final String dom = fields[3].trim().toUpperCase();
    final String monthStr = fields[4].trim().toUpperCase();
    final String dow = fields[5].trim().toUpperCase();

    // ① 每日：0 m h * * ?
    if (dom == '*' && monthStr == '*' && dow == '?') {
      return VisualCronSpec(
        frequency: VisualCronFrequency.daily,
        hour: hour,
        minute: minute,
      );
    }

    // ② 每周：0 m h ? * MON,TUE... (或 1..7)
    if (dom == '?' && monthStr == '*' && dow != '?' && dow != '*') {
      final List<String> tokens = dow.split(',');
      if (tokens.isEmpty) {
        return null;
      }
      final List<QuartzWeekday> parsedDays = <QuartzWeekday>[];
      for (final String tok in tokens) {
        final QuartzWeekday? day = QuartzWeekday.tryParseSingleToken(tok);
        if (day == null) {
          return null;
        }
        parsedDays.add(day);
      }
      return VisualCronSpec(
        frequency: VisualCronFrequency.weekly,
        hour: hour,
        minute: minute,
        weekdays: parsedDays,
      );
    }

    // ③ 每月：0 m h (1..31 | L) * ?
    if (monthStr == '*' && dow == '?') {
      if (dom == 'L') {
        return VisualCronSpec(
          hour: hour,
          minute: minute,
          isLastDayOfMonth: true,
        );
      }
      final int? domInt = _parseExactBoundedInt(dom, 1, 31);
      if (domInt != null) {
        return VisualCronSpec(
          hour: hour,
          minute: minute,
          dayOfMonth: domInt,
        );
      }
      return null;
    }

    // ④ 每年：0 m h (1..31) (1..12 | JAN..DEC) ?
    if (dow == '?') {
      final int? parsedMonth =
          _parseExactBoundedInt(monthStr, 1, 12) ?? _monthAliasMap[monthStr];
      if (parsedMonth == null) {
        return null;
      }
      final int maxDom = VisualCronSpec.maxValidDayForMonth(parsedMonth);
      final int? domInt = _parseExactBoundedInt(dom, 1, maxDom);
      if (domInt == null) {
        return null;
      }
      return VisualCronSpec(
        frequency: VisualCronFrequency.yearly,
        hour: hour,
        minute: minute,
        month: parsedMonth,
        dayOfMonth: domInt,
      );
    }

    return null;
  }

  /// 提交/在线复核前的本地硬校验（非空白、`<= 100` 字符、6/7 域 Quartz `?` 互斥、触发间隔 `>= 1 小时`）。
  /// 合法返回 `null`；任何违规返回 [ValidationFailure] 供客户端 **0 发包硬拦截**。
  static ValidationFailure? validateCronPreflight(
    String? rawCron, {
    String serverTimezone = 'Asia/Shanghai',
    DateTime? referenceUtc,
  }) {
    if (rawCron == null) {
      return const ValidationFailure('执行周期表达式不能为空');
    }
    final String trimmed = rawCron.trim();
    if (trimmed.isEmpty) {
      return const ValidationFailure('执行周期表达式不能为空');
    }
    if (rawCron.length > maxCronLength || trimmed.length > maxCronLength) {
      return ValidationFailure(
        'Cron 表达式长度不能超过 $maxCronLength 个字符（当前 ${rawCron.length > trimmed.length ? rawCron.length : trimmed.length} 字符）',
      );
    }

    final _CompiledQuartzSchedule? compiled =
        _CompiledQuartzSchedule.tryCompile(trimmed);
    if (compiled == null) {
      return const ValidationFailure(
        '执行周期格式无效，请检查日期与星期设置',
      );
    }

    if (!compiled.guaranteesAtLeastOneHourInterval) {
      return const ValidationFailure(
        '自动记账触发过于频繁：两次执行间隔至少需满 1 小时',
      );
    }

    final List<DateTime> fireInstants = compiled.computeNextFireShiftedTimes(
      serverTimezone: serverTimezone,
      referenceUtc: referenceUtc,
      count: 5,
    );
    if (fireInstants.isEmpty) {
      return const ValidationFailure('当前周期规则在未来年份内无有效执行时间');
    }
    for (int i = 1; i < fireInstants.length; i++) {
      final int gapSeconds =
          fireInstants[i].difference(fireInstants[i - 1]).inSeconds;
      if (gapSeconds < minFireIntervalSeconds) {
        return ValidationFailure(
          '相邻两次触发间隔仅 ${gapSeconds}s，低于最低 1 小时 (3600s) 限制',
        );
      }
    }

    return null;
  }

  /// 强校验并返回去首尾空白的合法 Cron 串，不合法立即抛 [ValidationFailure]。
  static String requireValidCronOrThrow(
    String? rawCron, {
    String serverTimezone = 'Asia/Shanghai',
    DateTime? referenceUtc,
  }) {
    final ValidationFailure? err = validateCronPreflight(
      rawCron,
      serverTimezone: serverTimezone,
      referenceUtc: referenceUtc,
    );
    if (err != null) {
      throw err;
    }
    return rawCron!.trim();
  }

  /// 按单实例 `serverTimezone` 计算未来 `count`（默认 `4`，范围 `3..5`）次预计执行时间（精确处理大小月、`L` 月末及平闰年 2 月 29 日）。
  static List<String> previewNextFireTimes(
    String rawCron, {
    String serverTimezone = 'Asia/Shanghai',
    DateTime? referenceUtc,
    int count = 4,
  }) {
    final String trimmed = rawCron.trim();
    if (trimmed.isEmpty || trimmed.length > maxCronLength) {
      return const <String>[];
    }
    final _CompiledQuartzSchedule? compiled =
        _CompiledQuartzSchedule.tryCompile(trimmed);
    if (compiled == null) {
      return const <String>[];
    }
    final int targetCount = count.clamp(1, 10);
    final List<DateTime> instants = compiled.computeNextFireShiftedTimes(
      serverTimezone: serverTimezone,
      referenceUtc: referenceUtc,
      count: targetCount,
    );
    return instants
        .map(ServerClockFormatter.formatDateTimeToSecond)
        .toList(growable: false);
  }

  static int? _parseExactBoundedInt(String token, int min, int max) {
    final String clean = token.trim();
    if (!_plainDigitsRegex.hasMatch(clean)) {
      return null;
    }
    final int? val = int.tryParse(clean);
    if (val == null || val < min || val > max) {
      return null;
    }
    return val;
  }
}

/// 内部轻量 Quartz 6/7 域表达式编译器与未来触发时刻推算器（覆盖四频模式与常见复杂只读 Cron 预览，如 `0 0 */6 * * ?`、`0 15 10 ? * 6#3`）。
class _CompiledQuartzSchedule {
  const _CompiledQuartzSchedule({
    required this.seconds,
    required this.minutes,
    required this.hours,
    required this.domMatcher,
    required this.months,
    required this.dowMatcher,
    required this.years,
  });

  final List<int> seconds;
  final List<int> minutes;
  final List<int> hours;
  final _DomMatcher domMatcher;
  final Set<int> months;
  final _DowMatcher dowMatcher;
  final Set<int>? years;

  /// 若秒或分在单小时内存在 >= 2 个触发点，则同一小时内必然产生 `< 3600s` 的高频触发。
  bool get guaranteesAtLeastOneHourInterval =>
      seconds.length == 1 && minutes.length == 1 && hours.isNotEmpty;

  static _CompiledQuartzSchedule? tryCompile(String cron) {
    final List<String> parts = cron.split(RegExp(r'\s+'));
    if (parts.length != 6 && parts.length != 7) {
      return null;
    }

    final String domRaw = parts[3].trim().toUpperCase();
    final String dowRaw = parts[5].trim().toUpperCase();
    // Quartz 规范：日域与周域必须严格一个为 `?`、另一个不为 `?`
    final bool domIsQ = domRaw == '?';
    final bool dowIsQ = dowRaw == '?';
    if (domIsQ == dowIsQ) {
      return null;
    }

    final List<int>? secs = _parseIntField(parts[0], 0, 59);
    final List<int>? mins = _parseIntField(parts[1], 0, 59);
    final List<int>? hrs = _parseIntField(parts[2], 0, 23);
    final List<int>? mos = _parseMonthField(parts[4]);
    if (secs == null ||
        secs.isEmpty ||
        mins == null ||
        mins.isEmpty ||
        hrs == null ||
        hrs.isEmpty ||
        mos == null ||
        mos.isEmpty) {
      return null;
    }

    final _DomMatcher? domM = _DomMatcher.tryParse(domRaw);
    final _DowMatcher? dowM = _DowMatcher.tryParse(dowRaw);
    if (domM == null || dowM == null) {
      return null;
    }

    Set<int>? yearSet;
    if (parts.length == 7 && parts[6].trim() != '*') {
      final List<int>? yrs = _parseIntField(parts[6], 1970, 2299);
      if (yrs == null || yrs.isEmpty) {
        return null;
      }
      yearSet = yrs.toSet();
    }

    return _CompiledQuartzSchedule(
      seconds: secs,
      minutes: mins,
      hours: hrs,
      domMatcher: domM,
      months: mos.toSet(),
      dowMatcher: dowM,
      years: yearSet,
    );
  }

  List<DateTime> computeNextFireShiftedTimes({
    required String serverTimezone,
    DateTime? referenceUtc,
    int count = 4,
  }) {
    final Duration tzOffset =
        ServerClockFormatter.resolveFixedOffsetForTimezone(serverTimezone);
    final DateTime baseUtc = (referenceUtc ?? DateTime.now()).toUtc();
    final DateTime nowShifted = baseUtc.add(tzOffset);

    final List<DateTime> results = <DateTime>[];
    // 从当前服务端日期起向后按自然日扫描（上限 8 年 = 2924 天，足以覆盖闰年 2 月 29 日两次以上触发）
    final DateTime cursorDay = DateTime.utc(
      nowShifted.year,
      nowShifted.month,
      nowShifted.day,
    );

    for (int dayOffset = 0;
        dayOffset <= 2924 && results.length < count;
        dayOffset++) {
      final DateTime day = cursorDay.add(Duration(days: dayOffset));
      if (years != null && !years!.contains(day.year)) {
        continue;
      }
      if (!months.contains(day.month)) {
        continue;
      }
      if (!domMatcher.matches(day.year, day.month, day.day)) {
        continue;
      }
      if (!dowMatcher.matches(day.year, day.month, day.day, day.weekday)) {
        continue;
      }

      for (final int h in hours) {
        for (final int m in minutes) {
          for (final int s in seconds) {
            final DateTime candidate = DateTime.utc(
              day.year,
              day.month,
              day.day,
              h,
              m,
              s,
            );
            if (candidate.isAfter(nowShifted)) {
              results.add(candidate);
              if (results.length >= count) {
                return results;
              }
            }
          }
        }
      }
    }
    return results;
  }

  static List<int>? _parseMonthField(String raw) {
    String normalized = raw.trim().toUpperCase();
    for (final MapEntry<String, int> e
        in QuartzVisualCronCodec._monthAliasMap.entries) {
      normalized = normalized.replaceAll(e.key, '${e.value}');
    }
    return _parseIntField(normalized, 1, 12);
  }

  static List<int>? _parseIntField(String raw, int min, int max) {
    final String clean = raw.trim();
    if (clean.isEmpty) {
      return null;
    }
    if (clean == '*') {
      return List<int>.generate(max - min + 1, (int i) => min + i);
    }
    final Set<int> values = <int>{};
    for (final String seg in clean.split(',')) {
      final String part = seg.trim();
      if (part.isEmpty) {
        return null;
      }
      if (part.contains('/')) {
        final List<String> slash = part.split('/');
        if (slash.length != 2) {
          return null;
        }
        final int? step = int.tryParse(slash[1]);
        if (step == null || step <= 0) {
          return null;
        }
        int rangeStart = min;
        int rangeEnd = max;
        if (slash[0] != '*' && slash[0].isNotEmpty) {
          if (slash[0].contains('-')) {
            final List<String> bounds = slash[0].split('-');
            if (bounds.length != 2) {
              return null;
            }
            final int? a = int.tryParse(bounds[0]);
            final int? b = int.tryParse(bounds[1]);
            if (a == null || b == null || a < min || b > max || a > b) {
              return null;
            }
            rangeStart = a;
            rangeEnd = b;
          } else {
            final int? start = int.tryParse(slash[0]);
            if (start == null || start < min || start > max) {
              return null;
            }
            rangeStart = start;
          }
        }
        for (int v = rangeStart; v <= rangeEnd; v += step) {
          values.add(v);
        }
      } else if (part.contains('-')) {
        final List<String> bounds = part.split('-');
        if (bounds.length != 2) {
          return null;
        }
        final int? a = int.tryParse(bounds[0]);
        final int? b = int.tryParse(bounds[1]);
        if (a == null || b == null || a < min || b > max || a > b) {
          return null;
        }
        for (int v = a; v <= b; v++) {
          values.add(v);
        }
      } else {
        final int? v = int.tryParse(part);
        if (v == null || v < min || v > max) {
          return null;
        }
        values.add(v);
      }
    }
    final List<int> sorted = values.toList()..sort();
    return sorted;
  }
}

class _DomMatcher {
  const _DomMatcher._({
    this.any = false,
    this.lastDay = false,
    this.allowedDays = const <int>{},
  });

  final bool any;
  final bool lastDay;
  final Set<int> allowedDays;

  static _DomMatcher? tryParse(String raw) {
    if (raw == '?' || raw == '*') {
      return const _DomMatcher._(any: true);
    }
    if (raw == 'L') {
      return const _DomMatcher._(lastDay: true);
    }
    final List<int>? days = _CompiledQuartzSchedule._parseIntField(raw, 1, 31);
    if (days == null || days.isEmpty) {
      return null;
    }
    return _DomMatcher._(allowedDays: days.toSet());
  }

  bool matches(int year, int month, int day) {
    if (any) {
      return true;
    }
    if (lastDay) {
      final int last = DateTime.utc(year, month + 1, 0).day;
      return day == last;
    }
    return allowedDays.contains(day);
  }
}

class _DowMatcher {
  const _DowMatcher._({
    this.any = false,
    this.allowedIsoWeekdays = const <int>{},
    this.nthIsoWeekday,
    this.nthOccurrence,
    this.lastIsoWeekdayInMonth,
  });

  final bool any;
  final Set<int> allowedIsoWeekdays;
  final int? nthIsoWeekday;
  final int? nthOccurrence;
  final int? lastIsoWeekdayInMonth;

  static _DowMatcher? tryParse(String raw) {
    if (raw == '?' || raw == '*') {
      return const _DowMatcher._(any: true);
    }
    // 支持复杂只读 Cron 预览：如 `6#3`（当月第 3 个周五，Quartz 6=FRI）
    if (raw.contains('#')) {
      final List<String> sp = raw.split('#');
      if (sp.length != 2) {
        return null;
      }
      final QuartzWeekday? wk = QuartzWeekday.tryParseSingleToken(sp[0]);
      final int? nth = int.tryParse(sp[1]);
      if (wk == null || nth == null || nth < 1 || nth > 5) {
        return null;
      }
      return _DowMatcher._(
        nthIsoWeekday: wk.isoWeekday,
        nthOccurrence: nth,
      );
    }
    // 支持如 `6L`（当月最后一个周五）
    if (raw.endsWith('L') && raw.length > 1) {
      final QuartzWeekday? wk =
          QuartzWeekday.tryParseSingleToken(raw.substring(0, raw.length - 1));
      if (wk == null) {
        return null;
      }
      return _DowMatcher._(lastIsoWeekdayInMonth: wk.isoWeekday);
    }

    final Set<int> isoSet = <int>{};
    for (final String seg in raw.split(',')) {
      final String part = seg.trim();
      if (part.contains('-')) {
        final List<String> b = part.split('-');
        if (b.length != 2) {
          return null;
        }
        final QuartzWeekday? start = QuartzWeekday.tryParseSingleToken(b[0]);
        final QuartzWeekday? end = QuartzWeekday.tryParseSingleToken(b[1]);
        if (start == null || end == null) {
          return null;
        }
        int cur = start.quartzNumber;
        for (int guard = 0; guard < 7; guard++) {
          final QuartzWeekday? matched =
              QuartzWeekday.tryParseSingleToken('$cur');
          if (matched != null) {
            isoSet.add(matched.isoWeekday);
          }
          if (cur == end.quartzNumber) {
            break;
          }
          cur = cur == 7 ? 1 : cur + 1;
        }
      } else {
        final QuartzWeekday? wk = QuartzWeekday.tryParseSingleToken(part);
        if (wk == null) {
          return null;
        }
        isoSet.add(wk.isoWeekday);
      }
    }
    if (isoSet.isEmpty) {
      return null;
    }
    return _DowMatcher._(allowedIsoWeekdays: isoSet);
  }

  bool matches(int year, int month, int day, int isoWeekday) {
    if (any) {
      return true;
    }
    if (nthIsoWeekday != null && nthOccurrence != null) {
      if (isoWeekday != nthIsoWeekday) {
        return false;
      }
      final int occ = ((day - 1) ~/ 7) + 1;
      return occ == nthOccurrence;
    }
    if (lastIsoWeekdayInMonth != null) {
      if (isoWeekday != lastIsoWeekdayInMonth) {
        return false;
      }
      final int lastDay = DateTime.utc(year, month + 1, 0).day;
      return day + 7 > lastDay;
    }
    return allowedIsoWeekdays.contains(isoWeekday);
  }
}

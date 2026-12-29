import 'dart:convert';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/bills/bill_stream_contracts.dart';
import 'package:fortuneboot/domain_shared/capabilities/order_action_capability.dart';
import 'package:fortuneboot/domain_shared/orders/finance_order_v2_contracts.dart';
import 'package:meta/meta.dart';

/// 单实例跨时区权威日期与逾期判定解析器（对齐 `M0-S2 ConfigDTO.serverTimezone`、《卷 B-02 §6.2》与门禁 `G-M4-03`）。
///
/// 【工程约束 / 防误报】
/// 1. **严禁调用受手机操作系统本地时区支配的 `DateTime.now().year/.month/.day`**：
///    所有当前时刻一律优先取自受认证 HTTPS 响应头锚定的 [TrustedServerClockTracker]（未锚定时回退至纯 UTC 时钟 `toUtc()`），
///    再显式叠加单实例 [serverTimezone] 偏移并在 `isUtc: true` 坐标空间内提取年/月/日/时/分/秒；
/// 2. 即使手机系统处于纽约时区 `America/New_York`（`UTC-5`，当地仍为前一日 `21:30:00`），
///    只要所连服务端 `serverTimezone == 'Asia/Shanghai'`（`UTC+8`，当地已进入次日 `10:30:00`），
///    客户端逾期判定、到期日基准与 15 列核对 CSV `generatedAt` 均 100% 与上海服务端完全一致！
@immutable
class ServerTimezoneDateResolver {
  const ServerTimezoneDateResolver({
    this.serverTimezone = kDefaultServerTimezone,
    this.clockTracker,
    this.trustedUtcNowOverride,
    this.fallbackUtcClock,
    this.simulatedDeviceTimezone,
  });

  static final RegExp _ymdRegex = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
  static final RegExp _explicitOffsetRegex = RegExp(
    r'^(?:UTC|GMT)?\s*([+-])\s*(\d{1,2})(?::?(\d{2}))?$',
    caseSensitive: false,
  );
  static final RegExp _etcGmtRegex = RegExp(
    r'^Etc/GMT([+-]\d{1,2})$',
    caseSensitive: false,
  );

  /// 服务端声明的单实例 IANA 标准时区（如 `'Asia/Shanghai'`）。
  final String serverTimezone;

  /// 受认证 HTTPS `HTTP Date` + 单调时钟追踪器（生产运行态首要权威时间源）。
  final TrustedServerClockTracker? clockTracker;

  /// 可选显式授时 UTC 覆盖时刻（专供确定性跨时区测试与快照导出锚定）。
  final DateTime? trustedUtcNowOverride;

  /// 未完成首次 HTTP Date 锚定时的纯 UTC 兜底时钟（内部强制 `.toUtc()`，绝不读取本地时区日历字段）。
  final DateTime Function()? fallbackUtcClock;

  /// 仅用于跨时区隔离门禁诊断记录的模拟手机本地时区标识（**绝不参与任何服务端账期、逾期或 CSV 时间计算！**）。
  final String? simulatedDeviceTimezone;

  /// 解析当前权威服务端 UTC 绝对时刻。
  DateTime resolveTrustedUtcInstant({DateTime? utcOverride}) {
    if (utcOverride != null) {
      return utcOverride.toUtc();
    }
    if (trustedUtcNowOverride != null) {
      return trustedUtcNowOverride!.toUtc();
    }
    final TrustedServerClockSnapshot? snap = clockTracker?.currentSnapshot();
    if (snap != null) {
      return DateTime.fromMillisecondsSinceEpoch(
        snap.serverUtcEpochMs,
        isUtc: true,
      );
    }
    if (fallbackUtcClock != null) {
      return fallbackUtcClock!().toUtc();
    }
    return DateTime.now().toUtc();
  }

  /// 计算指定 UTC 时刻在给定 IANA / UTC 偏移时区下的精确偏移量（含北美与欧洲夏令时规则）。
  static Duration resolveTimezoneOffsetAtUtc(
    String rawTimezone,
    DateTime utcInstant,
  ) {
    final DateTime utc = utcInstant.toUtc();
    final String tz = rawTimezone.trim();
    if (tz.isEmpty) {
      return const Duration(hours: 8);
    }
    final String upper = tz.toUpperCase();
    if (upper == 'UTC' ||
        upper == 'ETC/UTC' ||
        upper == 'GMT' ||
        upper == 'ETC/GMT' ||
        upper == 'Z') {
      return Duration.zero;
    }

    // POSIX Etc/GMT+5 表示西五区 (UTC-5)，Etc/GMT-8 表示东八区 (UTC+8)
    final RegExpMatch? etcMatch = _etcGmtRegex.firstMatch(tz);
    if (etcMatch != null) {
      final int posixHours = int.parse(etcMatch.group(1)!);
      return Duration(hours: -posixHours);
    }

    final RegExpMatch? offsetMatch = _explicitOffsetRegex.firstMatch(tz);
    if (offsetMatch != null) {
      final int sign = offsetMatch.group(1) == '-' ? -1 : 1;
      final int hh = int.parse(offsetMatch.group(2)!);
      final int mm = int.tryParse(offsetMatch.group(3) ?? '0') ?? 0;
      return Duration(minutes: sign * (hh * 60 + mm));
    }

    return switch (tz) {
      'Asia/Shanghai' ||
      'Asia/Chongqing' ||
      'Asia/Harbin' ||
      'Asia/Urumqi' ||
      'Asia/Hong_Kong' ||
      'Asia/Macau' ||
      'Asia/Taipei' ||
      'Asia/Singapore' ||
      'Asia/Kuala_Lumpur' ||
      'Asia/Manila' ||
      'Australia/Perth' ||
      'PRC' =>
        const Duration(hours: 8),
      'Asia/Tokyo' || 'Asia/Seoul' => const Duration(hours: 9),
      'Asia/Bangkok' || 'Asia/Jakarta' || 'Asia/Ho_Chi_Minh' =>
        const Duration(hours: 7),
      'Asia/Kolkata' || 'Asia/Calcutta' =>
        const Duration(hours: 5, minutes: 30),
      'Asia/Dubai' => const Duration(hours: 4),
      'Europe/Moscow' => const Duration(hours: 3),
      'Europe/London' || 'GB' => _isEuSummerTimeUtc(utc)
          ? const Duration(hours: 1)
          : Duration.zero,
      'Europe/Berlin' ||
      'Europe/Paris' ||
      'Europe/Rome' ||
      'Europe/Madrid' ||
      'Europe/Amsterdam' ||
      'Europe/Zurich' =>
        _isEuSummerTimeUtc(utc)
            ? const Duration(hours: 2)
            : const Duration(hours: 1),
      'America/New_York' || 'US/Eastern' || 'America/Toronto' =>
        _isUsDaylightSavingUtc(utc, standardOffsetHours: -5)
            ? const Duration(hours: -4)
            : const Duration(hours: -5),
      'America/Chicago' || 'US/Central' =>
        _isUsDaylightSavingUtc(utc, standardOffsetHours: -6)
            ? const Duration(hours: -5)
            : const Duration(hours: -6),
      'America/Denver' || 'US/Mountain' =>
        _isUsDaylightSavingUtc(utc, standardOffsetHours: -7)
            ? const Duration(hours: -6)
            : const Duration(hours: -7),
      'America/Phoenix' => const Duration(hours: -7),
      'America/Los_Angeles' || 'US/Pacific' || 'America/Vancouver' =>
        _isUsDaylightSavingUtc(utc, standardOffsetHours: -8)
            ? const Duration(hours: -7)
            : const Duration(hours: -8),
      'Pacific/Auckland' => const Duration(hours: 12),
      'Australia/Sydney' || 'Australia/Melbourne' => const Duration(hours: 10),
      _ => const Duration(hours: 8),
    };
  }

  /// 将权威 UTC 时刻平移至 `serverTimezone` 日历坐标空间（`isUtc: true` 承载，彻底隔绝宿主 OS 本地时区干扰）。
  DateTime resolveServerLocalDateTime({DateTime? utcOverride}) {
    final DateTime utc = resolveTrustedUtcInstant(utcOverride: utcOverride);
    final Duration offset = resolveTimezoneOffsetAtUtc(serverTimezone, utc);
    return DateTime.fromMillisecondsSinceEpoch(
      utc.millisecondsSinceEpoch + offset.inMilliseconds,
      isUtc: true,
    );
  }

  /// 获取 `serverTimezone` 下的权威今日日期串 `"yyyy-MM-dd"`。
  String resolveServerTodayYmd({DateTime? utcOverride}) {
    final DateTime shifted = resolveServerLocalDateTime(utcOverride: utcOverride);
    return _formatYmd(shifted.year, shifted.month, shifted.day);
  }

  /// 获取 `serverTimezone` 下的秒级时间戳 `"yyyy-MM-dd HH:mm:ss"`（空格分隔，1:1 对齐 `FinanceOrderReconciliationCsvWriter.GENERATED_AT_FORMAT`）。
  String formatServerGeneratedAt({DateTime? utcOverride}) {
    final DateTime shifted = resolveServerLocalDateTime(utcOverride: utcOverride);
    final String ymd = _formatYmd(shifted.year, shifted.month, shifted.day);
    final String hh = shifted.hour.toString().padLeft(2, '0');
    final String mm = shifted.minute.toString().padLeft(2, '0');
    final String ss = shifted.second.toString().padLeft(2, '0');
    return '$ymd $hh:$mm:$ss';
  }

  /// 在纯格里高利日历上对 `"yyyy-MM-dd"` 安全加减天数。
  static String addDaysToYmd(String baseYmd, int deltaDays) {
    final DateTime? parsed = _tryParseUtcMidnight(baseYmd);
    if (parsed == null) {
      return baseYmd;
    }
    final DateTime next = DateTime.utc(
      parsed.year,
      parsed.month,
      parsed.day + deltaDays,
    );
    return _formatYmd(next.year, next.month, next.day);
  }

  /// 严格对齐服务端 `FinanceOrderDetailAssembler.java:109-112` 的单实例 `serverTimezone` 逾期充要判定：
  /// - 若处于待核对只读硬锁（`reconciliationStatus != 'READY'` 或 `pendingAmount == null`）-> `false`；
  /// - 充要条件：`dueDate != null && dueDate < serverTodayYmd && pendingAmount > 0`
  ///   （到期日当天 `dueDate == serverTodayYmd` 不算逾期；`pendingAmount <= 0` 已结清不算逾期）。
  bool evaluateOverdue({
    required String? dueDate,
    required DecimalMoney? pendingAmount,
    String reconciliationStatus = 'READY',
    DateTime? utcOverride,
  }) {
    if (const OrderReconciliationGuard().isClientForceReadOnly(
      reconciliationStatus: reconciliationStatus,
      pendingAmount: pendingAmount,
    )) {
      return false;
    }
    if (dueDate == null || pendingAmount == null || !pendingAmount.isPositive) {
      return false;
    }
    final String cleanDue = dueDate.trim();
    if (!_ymdRegex.hasMatch(cleanDue)) {
      return false;
    }
    final String todayYmd = resolveServerTodayYmd(utcOverride: utcOverride);
    return cleanDue.compareTo(todayYmd) < 0;
  }

  /// 计算逾期正整数天数（未逾期、今日到期或已结清时恒返回 `0`）。
  int computeOverdueDays({
    required String? dueDate,
    required DecimalMoney? pendingAmount,
    String reconciliationStatus = 'READY',
    DateTime? utcOverride,
  }) {
    if (!evaluateOverdue(
      dueDate: dueDate,
      pendingAmount: pendingAmount,
      reconciliationStatus: reconciliationStatus,
      utcOverride: utcOverride,
    )) {
      return 0;
    }
    final DateTime? dueUtc = _tryParseUtcMidnight(dueDate!.trim());
    final DateTime? todayUtc =
        _tryParseUtcMidnight(resolveServerTodayYmd(utcOverride: utcOverride));
    if (dueUtc == null || todayUtc == null) {
      return 0;
    }
    final int diff = todayUtc.difference(dueUtc).inDays;
    return diff > 0 ? diff : 0;
  }

  /// 生成按 `serverTimezone` 校核的到期/逾期可读状态文案（如 `"已逾期 1 天"`、`"今日到期"`、`"剩余 5 天到期"`）。
  String? formatDueStatusLabel({
    required String? dueDate,
    required DecimalMoney? pendingAmount,
    String reconciliationStatus = 'READY',
    int orderStatus = 200,
    DateTime? utcOverride,
    String languageCode = 'zh',
  }) {
    final bool isEn = languageCode.trim().toLowerCase().startsWith('en');
    if (dueDate == null || dueDate.trim().isEmpty) {
      return null;
    }
    final String cleanDue = dueDate.trim();
    if (!_ymdRegex.hasMatch(cleanDue)) {
      return null;
    }
    if (orderStatus == 1000) {
      return isEn ? 'Archived' : '已归档';
    }
    if (const OrderReconciliationGuard().isClientForceReadOnly(
      reconciliationStatus: reconciliationStatus,
      pendingAmount: pendingAmount,
    )) {
      return isEn ? 'Needs Review' : '待核对';
    }
    if (pendingAmount == null || !pendingAmount.isPositive) {
      return isEn ? 'Principal Settled' : '本金已结清';
    }
    final DateTime? dueUtc = _tryParseUtcMidnight(cleanDue);
    final DateTime? todayUtc =
        _tryParseUtcMidnight(resolveServerTodayYmd(utcOverride: utcOverride));
    if (dueUtc == null || todayUtc == null) {
      return null;
    }
    final int deltaDays = dueUtc.difference(todayUtc).inDays;
    if (deltaDays < 0) {
      return isEn ? 'Overdue by ${-deltaDays}d' : '已逾期 ${-deltaDays} 天';
    }
    if (deltaDays == 0) {
      return isEn ? 'Due Today' : '今日到期';
    }
    return isEn ? 'Due in ${deltaDays}d' : '剩余 $deltaDays 天到期';
  }

  static DateTime? _tryParseUtcMidnight(String ymd) {
    final RegExpMatch? m = _ymdRegex.firstMatch(ymd);
    if (m == null) {
      return null;
    }
    final int year = int.parse(m.group(1)!);
    final int month = int.parse(m.group(2)!);
    final int day = int.parse(m.group(3)!);
    return DateTime.utc(year, month, day);
  }

  static String _formatYmd(int year, int month, int day) {
    final String y = year.toString().padLeft(4, '0');
    final String m = month.toString().padLeft(2, '0');
    final String d = day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// 北美夏令时规则：3 月第 2 个周日当地标准时 02:00 至 11 月第 1 个周日当地夏令时 02:00。
  static bool _isUsDaylightSavingUtc(
    DateTime utc, {
    required int standardOffsetHours,
  }) {
    final int year = utc.year;
    final int marchSecondSunday = _nthWeekdayOfMonth(
      year: year,
      month: 3,
      weekday: DateTime.sunday,
      nth: 2,
    );
    final DateTime dstStartUtc = DateTime.utc(
      year,
      3,
      marchSecondSunday,
      2 - standardOffsetHours,
    );
    final int novFirstSunday = _nthWeekdayOfMonth(
      year: year,
      month: 11,
      weekday: DateTime.sunday,
      nth: 1,
    );
    final int daylightOffsetHours = standardOffsetHours + 1;
    final DateTime dstEndUtc = DateTime.utc(
      year,
      11,
      novFirstSunday,
      2 - daylightOffsetHours,
    );
    return !utc.isBefore(dstStartUtc) && utc.isBefore(dstEndUtc);
  }

  /// 欧洲夏令时规则：3 月最后一个周日 01:00 UTC 至 10 月最后一个周日 01:00 UTC。
  static bool _isEuSummerTimeUtc(DateTime utc) {
    final int year = utc.year;
    final int marchLastSunday = _lastSundayOfMonth(year: year, month: 3);
    final DateTime startUtc = DateTime.utc(year, 3, marchLastSunday, 1);
    final int octLastSunday = _lastSundayOfMonth(year: year, month: 10);
    final DateTime endUtc = DateTime.utc(year, 10, octLastSunday, 1);
    return !utc.isBefore(startUtc) && utc.isBefore(endUtc);
  }

  static int _nthWeekdayOfMonth({
    required int year,
    required int month,
    required int weekday,
    required int nth,
  }) {
    final DateTime firstDay = DateTime.utc(year, month);
    final int offset = (weekday - firstDay.weekday + 7) % 7;
    return 1 + offset + (nth - 1) * 7;
  }

  static int _lastSundayOfMonth({required int year, required int month}) {
    final DateTime lastDay = DateTime.utc(year, month + 1, 0);
    final int back = lastDay.weekday % 7;
    return lastDay.day - back;
  }
}

/// 单据操作审计动作目录（完整覆盖 10 类状态审计 `FinanceOrderAuditActionEnum` + 6 类分录动作 `FinanceOrderEntryMutation.Operation`）。
@immutable
class FinanceOrderAuditActionDescriptor extends Equatable {
  const FinanceOrderAuditActionDescriptor({
    required this.wireAction,
    required this.labelZh,
    required this.categoryLabelZh,
    required this.isEntryAction,
  });

  final String wireAction;
  final String labelZh;
  final String categoryLabelZh;
  final bool isEntryAction;

  String get labelEn => switch (wireAction) {
        'CREATE' => 'Order Created',
        'MODIFY' => isEntryAction ? 'Entry Updated' : 'Order Updated',
        'USING' => 'Moved to In Progress',
        'INCLUDE' => 'Included in Stats',
        'EXCLUDE' => 'Excluded from Stats',
        'CLOSE' => 'Order Archived',
        'REOPEN' => 'Order Reopened',
        'REMOVE' => 'Empty Order Deleted',
        'RECONCILE' => 'System Reconciliation Scan',
        'RECONCILE_CONFIRM' => 'Reviewed & Confirmed',
        'ADD' => 'Entry Added',
        'CONFIRM' => 'Entry Confirmed',
        'UNCONFIRM' => 'Entry Unconfirmed',
        'VOID' => 'Entry Voided',
        'RESTORE' => 'Entry Restored',
        _ => wireAction,
      };

  String get categoryLabelEn => isEntryAction ? 'Entry Audit' : 'Status Audit';

  String labelForLocale(String languageCode) {
    final String key = wireAction == 'MODIFY'
        ? (isEntryAction
            ? 'domain.order_audit.MODIFY_ENTRY'
            : 'domain.order_audit.MODIFY_ORDER')
        : 'domain.order_audit.$wireAction';
    final String resolved = CompiledLocaleCatalog.t(languageCode, key);
    return resolved == key ? wireAction : resolved;
  }

  String categoryLabelForLocale(String languageCode) => CompiledLocaleCatalog.t(
        languageCode,
        isEntryAction
            ? 'domain.order_audit_cat.entry'
            : 'domain.order_audit_cat.status',
      );

  @override
  List<Object?> get props =>
      <Object?>[wireAction, labelZh, categoryLabelZh, isEntryAction];
}

@immutable
final class FinanceOrderAuditActionCatalog {
  const FinanceOrderAuditActionCatalog();

  String get catalogDomain => 'finance_order_v2_audit';

  /// 10 类单据级状态与核对审计动作（`FinanceOrderAuditActionEnum.java`）。
  static const List<String> stateAuditActions = <String>[
    'CREATE',
    'MODIFY',
    'USING',
    'INCLUDE',
    'EXCLUDE',
    'CLOSE',
    'REOPEN',
    'REMOVE',
    'RECONCILE',
    'RECONCILE_CONFIRM',
  ];

  /// 6 类分录级写入审计动作（`FinanceOrderEntryMutation.Operation`）。
  static const List<String> entryAuditActions = <String>[
    'ADD',
    'MODIFY',
    'CONFIRM',
    'UNCONFIRM',
    'VOID',
    'RESTORE',
  ];

  static FinanceOrderAuditActionDescriptor describe({
    required String rawAction,
    int? billId,
  }) {
    final String upper = rawAction.trim().toUpperCase();
    final bool hasBill = billId != null && billId > 0;
    return switch (upper) {
      'CREATE' => const FinanceOrderAuditActionDescriptor(
          wireAction: 'CREATE',
          labelZh: '立项创建单据',
          categoryLabelZh: '状态审计',
          isEntryAction: false,
        ),
      'MODIFY' when hasBill => const FinanceOrderAuditActionDescriptor(
          wireAction: 'MODIFY',
          labelZh: '修改单据分录',
          categoryLabelZh: '分录审计',
          isEntryAction: true,
        ),
      'MODIFY' => const FinanceOrderAuditActionDescriptor(
          wireAction: 'MODIFY',
          labelZh: '修改单据信息',
          categoryLabelZh: '状态审计',
          isEntryAction: false,
        ),
      'USING' => const FinanceOrderAuditActionDescriptor(
          wireAction: 'USING',
          labelZh: '流转至进行中',
          categoryLabelZh: '状态审计',
          isEntryAction: false,
        ),
      'INCLUDE' => const FinanceOrderAuditActionDescriptor(
          wireAction: 'INCLUDE',
          labelZh: '分录设为计入统计',
          categoryLabelZh: '状态审计',
          isEntryAction: false,
        ),
      'EXCLUDE' => const FinanceOrderAuditActionDescriptor(
          wireAction: 'EXCLUDE',
          labelZh: '分录设为不计统计',
          categoryLabelZh: '状态审计',
          isEntryAction: false,
        ),
      'CLOSE' => const FinanceOrderAuditActionDescriptor(
          wireAction: 'CLOSE',
          labelZh: '关闭归档单据',
          categoryLabelZh: '状态审计',
          isEntryAction: false,
        ),
      'REOPEN' => const FinanceOrderAuditActionDescriptor(
          wireAction: 'REOPEN',
          labelZh: '重新开启单据',
          categoryLabelZh: '状态审计',
          isEntryAction: false,
        ),
      'REMOVE' => const FinanceOrderAuditActionDescriptor(
          wireAction: 'REMOVE',
          labelZh: '删除空单据',
          categoryLabelZh: '状态审计',
          isEntryAction: false,
        ),
      'RECONCILE' => const FinanceOrderAuditActionDescriptor(
          wireAction: 'RECONCILE',
          labelZh: '系统历史核对扫描',
          categoryLabelZh: '状态审计',
          isEntryAction: false,
        ),
      'RECONCILE_CONFIRM' => const FinanceOrderAuditActionDescriptor(
          wireAction: 'RECONCILE_CONFIRM',
          labelZh: '人工确认核对无误',
          categoryLabelZh: '状态审计',
          isEntryAction: false,
        ),
      'ADD' => const FinanceOrderAuditActionDescriptor(
          wireAction: 'ADD',
          labelZh: '新增单据分录',
          categoryLabelZh: '分录审计',
          isEntryAction: true,
        ),
      'CONFIRM' => const FinanceOrderAuditActionDescriptor(
          wireAction: 'CONFIRM',
          labelZh: '确认分录入账',
          categoryLabelZh: '分录审计',
          isEntryAction: true,
        ),
      'UNCONFIRM' => const FinanceOrderAuditActionDescriptor(
          wireAction: 'UNCONFIRM',
          labelZh: '撤销分录确认',
          categoryLabelZh: '分录审计',
          isEntryAction: true,
        ),
      'VOID' => const FinanceOrderAuditActionDescriptor(
          wireAction: 'VOID',
          labelZh: '作废单据分录',
          categoryLabelZh: '分录审计',
          isEntryAction: true,
        ),
      'RESTORE' => const FinanceOrderAuditActionDescriptor(
          wireAction: 'RESTORE',
          labelZh: '恢复已作废分录',
          categoryLabelZh: '分录审计',
          isEntryAction: true,
        ),
      _ => FinanceOrderAuditActionDescriptor(
          wireAction: upper.isEmpty ? 'UNKNOWN' : upper,
          labelZh: upper.isEmpty ? '未知审计操作' : upper,
          categoryLabelZh: hasBill ? '分录审计' : '状态审计',
          isEntryAction: hasBill,
        ),
    };
  }
}

/// 单据审计快照 `beforeJson / afterJson` 递归资金字段零死角脱敏与 `13/10/8` 键可读差异生成器（闭合 `G-M4-03` 隐私红线）。
///
/// 【工程约束 / 防误报】
/// 当 `hideAmounts == true` 时，同时对「折叠可读差异摘要」与「展开原始格式化 JSON」执行 AST 递归遍历（外加损坏 JSON 正则兜底），
/// 将所有非 `null` 的资金敏感键值统一替换为 `'$currencySymbol ••••'`，确保 Widget 树与 `Semantics` 树原始金额检出数严格为 `0`！
@immutable
final class FinanceOrderAuditJsonRedactor {
  const FinanceOrderAuditJsonRedactor({this.defaultCurrencySymbol = '¥'});

  final String defaultCurrencySymbol;

  static const Set<String> _exactSensitiveKeysLower = <String>{
    'amount',
    'pendingamount',
    'inamount',
    'outamount',
    'issuedamount',
    'settledamount',
    'adjustedamount',
    'feeamount',
    'interestincome',
    'interestexpense',
    'netcostorincome',
    'convertedamount',
    'bookconvertedamount',
    'originaloutamount',
    'originalinamount',
    'candidateissuedamount',
    'candidatesettledamount',
    'candidatependingamount',
    'balance',
    'initialbalance',
  };

  /// 覆盖 `orderAuditSnapshot` (13 键)、`reconciliationAuditSnapshot` (10 键) 与 `billAuditSnapshot` (8 键) 的权威中文字段名。
  static const Map<String, String> _fieldLabelsZh = <String, String>{
    'orderId': '单据ID',
    'bookId': '账本ID',
    'title': '单据标题',
    'type': '单据类型',
    'status': '单据状态',
    'counterpartyId': '往来商户ID',
    'counterpartyName': '往来对象',
    'currencyCode': '币种',
    'dueDate': '到期日',
    'remark': '备注',
    'version': '单据修订号',
    'reconciliationStatus': '核对状态',
    'reconciliationNote': '核对说明',
    'closeTime': '归档时间',
    'outAmount': '累计流出',
    'inAmount': '累计流入',
    'issuedAmount': '本金发生额',
    'settledAmount': '本金已结清',
    'adjustedAmount': '核销调整额',
    'pendingAmount': '待结清余额',
    'interestIncome': '利息收入',
    'interestExpense': '利息支出',
    'feeAmount': '手续费用',
    'netCostOrIncome': '净成本/收益',
    'billId': '分录流水ID',
    'accountId': '资金账户ID',
    'amount': '分录金额',
    'confirm': '确认入账',
    'recycleBin': '已作废(回收站)',
    'orderComponent': '账务组件',
    'settlementState': '结算进度',
  };

  static const List<String> _canonicalDiffKeyOrder = <String>[
    'title',
    'type',
    'status',
    'reconciliationStatus',
    'reconciliationNote',
    'settlementState',
    'counterpartyId',
    'counterpartyName',
    'currencyCode',
    'dueDate',
    'remark',
    'closeTime',
    'billId',
    'orderComponent',
    'accountId',
    'amount',
    'pendingAmount',
    'issuedAmount',
    'settledAmount',
    'outAmount',
    'inAmount',
    'adjustedAmount',
    'interestIncome',
    'interestExpense',
    'feeAmount',
    'netCostOrIncome',
    'confirm',
    'recycleBin',
    'version',
    'orderId',
    'bookId',
  ];

  static final RegExp _fallbackJsonKeyValueRegex = RegExp(
    r'"([A-Za-z0-9_]+)"\s*:\s*("[^"\\]*(?:\\.[^"\\]*)*"|-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)',
  );

  static bool isSensitiveFinancialKey(String key) {
    final String lower = key.trim().toLowerCase();
    if (lower.isEmpty) {
      return false;
    }
    if (_exactSensitiveKeysLower.contains(lower)) {
      return true;
    }
    return lower.endsWith('amount') ||
        lower.endsWith('income') ||
        lower.endsWith('expense') ||
        lower.endsWith('balance') ||
        lower.endsWith('price') ||
        lower.endsWith('cost');
  }

  /// 对原始审计 JSON 字符串按 `hideAmounts` 执行递归资金脱敏并格式化输出。
  static String redactIfHidden(
    String? rawJson, {
    required bool hideAmounts,
    String currencySymbol = '¥',
    bool prettyPrint = true,
  }) {
    if (rawJson == null || rawJson.trim().isEmpty) {
      return '{}';
    }
    final String trimmed = rawJson.trim();
    final String maskReplacement = '$currencySymbol ${AmountPrivacyMasker.maskedToken}';
    try {
      final Object? decoded = jsonDecode(trimmed);
      final Object? processed = hideAmounts
          ? _redactNodeRecursive(decoded, maskReplacement: maskReplacement)
          : decoded;
      return prettyPrint
          ? const JsonEncoder.withIndent('  ').convert(processed)
          : jsonEncode(processed);
    } on FormatException {
      if (!hideAmounts) {
        return trimmed;
      }
      return _redactMalformedJsonFallback(
        trimmed,
        maskReplacement: maskReplacement,
      );
    }
  }

  /// 生成「折叠可读差异摘要」行列表（对比 `orderAuditSnapshot` 13 键、`reconciliationAuditSnapshot` 10 键、`billAuditSnapshot` 8 键变化）。
  static const Map<String, String> _fieldLabelsEn = <String, String>{
    'orderId': 'Order ID',
    'bookId': 'Book ID',
    'title': 'Title',
    'type': 'Order Type',
    'status': 'Status',
    'counterpartyId': 'Counterparty ID',
    'counterpartyName': 'Counterparty',
    'currencyCode': 'Currency',
    'dueDate': 'Due Date',
    'remark': 'Note',
    'version': 'Revision',
    'reconciliationStatus': 'Review Status',
    'reconciliationNote': 'Review Note',
    'closeTime': 'Archived At',
    'outAmount': 'Total Outflow',
    'inAmount': 'Total Inflow',
    'issuedAmount': 'Principal Issued',
    'settledAmount': 'Principal Settled',
    'adjustedAmount': 'Write-Off Amount',
    'pendingAmount': 'Pending Balance',
    'interestIncome': 'Interest Income',
    'interestExpense': 'Interest Expense',
    'feeAmount': 'Fees',
    'netCostOrIncome': 'Net Cost / Gain',
    'billId': 'Entry ID',
    'accountId': 'Account ID',
    'amount': 'Entry Amount',
    'confirm': 'Confirmed',
    'recycleBin': 'Voided',
    'orderComponent': 'Component',
    'settlementState': 'Settlement',
  };

  static List<String> buildReadableSnapshotDiffLines({
    required String? beforeJson,
    required String? afterJson,
    required bool hideAmounts,
    String currencySymbol = '¥',
    String languageCode = 'zh',
  }) {
    final bool isEn = languageCode.trim().toLowerCase().startsWith('en');
    final Map<String, Object?> beforeMap = _tryDecodeToMap(beforeJson);
    final Map<String, Object?> afterMap = _tryDecodeToMap(afterJson);
    final String maskToken = '$currencySymbol ${AmountPrivacyMasker.maskedToken}';

    if (beforeMap.isEmpty && afterMap.isEmpty) {
      if ((beforeJson == null || beforeJson.trim().isEmpty) &&
          (afterJson == null || afterJson.trim().isEmpty)) {
        return isEn
            ? const <String>['No structured field changes']
            : const <String>['无结构化字段快照变更'];
      }
      final String safeBefore = redactIfHidden(
        beforeJson,
        hideAmounts: hideAmounts,
        currencySymbol: currencySymbol,
        prettyPrint: false,
      );
      final String safeAfter = redactIfHidden(
        afterJson,
        hideAmounts: hideAmounts,
        currencySymbol: currencySymbol,
        prettyPrint: false,
      );
      final String summaryLine = isEn
          ? 'Snapshot: $safeBefore → $safeAfter'
          : '快照变更：$safeBefore → $safeAfter';
      return <String>[summaryLine];
    }

    final List<String> orderedKeys = <String>[];
    final Set<String> seen = <String>{};
    for (final String k in _canonicalDiffKeyOrder) {
      if ((beforeMap.containsKey(k) || afterMap.containsKey(k)) && seen.add(k)) {
        orderedKeys.add(k);
      }
    }
    for (final String k in <String>[...beforeMap.keys, ...afterMap.keys]) {
      if (seen.add(k)) {
        orderedKeys.add(k);
      }
    }

    final List<String> diffLines = <String>[];
    final bool isInitialCreate = beforeMap.isEmpty && afterMap.isNotEmpty;
    final bool isFullRemoval = beforeMap.isNotEmpty && afterMap.isEmpty;

    for (final String key in orderedKeys) {
      final bool hasBefore = beforeMap.containsKey(key);
      final bool hasAfter = afterMap.containsKey(key);
      final Object? rawBefore = beforeMap[key];
      final Object? rawAfter = afterMap[key];

      final bool valueChanged = (hasBefore != hasAfter) ||
          !_jsonScalarOrStructEquals(rawBefore, rawAfter);
      if (!valueChanged) {
        continue;
      }

      // 新建快照跳过值为 null 的空可选键以保持摘要凝练可读
      if (isInitialCreate && rawAfter == null) {
        continue;
      }

      final String label = isEn
          ? (_fieldLabelsEn[key] ?? key)
          : (_fieldLabelsZh[key] ?? key);
      final String sep = isEn ? ': ' : '：';
      final bool sensitive = isSensitiveFinancialKey(key);
      final String beforeText = _formatSnapshotValueForSummary(
        key: key,
        value: rawBefore,
        exists: hasBefore,
        isSensitive: sensitive,
        hideAmounts: hideAmounts,
        maskToken: maskToken,
        isEn: isEn,
      );
      final String afterText = _formatSnapshotValueForSummary(
        key: key,
        value: rawAfter,
        exists: hasAfter,
        isSensitive: sensitive,
        hideAmounts: hideAmounts,
        maskToken: maskToken,
        isEn: isEn,
      );

      if (isInitialCreate) {
        diffLines.add('$label$sep$afterText');
      } else if (isFullRemoval) {
        diffLines.add('$label$sep$beforeText → ${isEn ? "Removed" : "已移除"}');
      } else {
        diffLines.add('$label$sep$beforeText → $afterText');
      }
    }

    if (diffLines.isEmpty) {
      // 若前后键值相同（如幂等快照记录），安全输出核心版本/金额脱敏摘要
      if (afterMap.containsKey('version')) {
        diffLines.add(
          isEn
              ? 'Revision: v${afterMap['version']}'
              : '单据修订号：第 ${afterMap['version']} 版',
        );
      }
      if (afterMap.containsKey('reconciliationStatus')) {
        diffLines.add(
          isEn
              ? 'Review Status: ${afterMap['reconciliationStatus']}'
              : '核对状态：${afterMap['reconciliationStatus']}',
        );
      }
      if (diffLines.isEmpty) {
        diffLines.add(isEn ? 'No snapshot field changes' : '快照字段无差异变动');
      }
    }
    return List<String>.unmodifiable(diffLines);
  }

  static Object? _redactNodeRecursive(
    Object? node, {
    required String maskReplacement,
    bool forceMaskPrimitive = false,
  }) {
    if (node == null) {
      return null;
    }
    if (node is Map) {
      final Map<String, Object?> out = <String, Object?>{};
      node.forEach((Object? rawKey, Object? rawVal) {
        final String keyStr = rawKey?.toString() ?? '';
        final bool keySensitive =
            forceMaskPrimitive || isSensitiveFinancialKey(keyStr);
        if (rawVal == null) {
          out[keyStr] = null;
        } else if (rawVal is Map || rawVal is List) {
          out[keyStr] = _redactNodeRecursive(
            rawVal,
            maskReplacement: maskReplacement,
            forceMaskPrimitive: keySensitive,
          );
        } else if (keySensitive) {
          out[keyStr] = maskReplacement;
        } else if (rawVal is String) {
          final String trimmedVal = rawVal.trim();
          if ((trimmedVal.startsWith('{') && trimmedVal.endsWith('}')) ||
              (trimmedVal.startsWith('[') && trimmedVal.endsWith(']'))) {
            out[keyStr] = redactIfHidden(
              trimmedVal,
              hideAmounts: true,
              currencySymbol: maskReplacement.split(' ').first,
              prettyPrint: false,
            );
          } else {
            out[keyStr] = rawVal;
          }
        } else {
          out[keyStr] = rawVal;
        }
      });
      return out;
    }
    if (node is List) {
      return node
          .map(
            (Object? item) => _redactNodeRecursive(
              item,
              maskReplacement: maskReplacement,
              forceMaskPrimitive: forceMaskPrimitive,
            ),
          )
          .toList(growable: false);
    }
    if (forceMaskPrimitive) {
      return maskReplacement;
    }
    return node;
  }

  static String _redactMalformedJsonFallback(
    String raw, {
    required String maskReplacement,
  }) {
    return raw.replaceAllMapped(_fallbackJsonKeyValueRegex, (Match m) {
      final String key = m.group(1) ?? '';
      final String rawValueToken = m.group(2) ?? '';
      if (!isSensitiveFinancialKey(key) || rawValueToken == 'null') {
        return m.group(0)!;
      }
      return '"$key": "$maskReplacement"';
    });
  }

  static Map<String, Object?> _tryDecodeToMap(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) {
      return const <String, Object?>{};
    }
    try {
      final Object? decoded = jsonDecode(rawJson.trim());
      if (decoded is Map) {
        return decoded.map(
          (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
        );
      }
    } on FormatException {
      // 非标准 JSON 走上层正则兜底
    }
    return const <String, Object?>{};
  }

  static bool _jsonScalarOrStructEquals(Object? a, Object? b) {
    if (identical(a, b)) {
      return true;
    }
    if (a == null || b == null) {
      return false;
    }
    if (a is Map || a is List || b is Map || b is List) {
      return jsonEncode(a) == jsonEncode(b);
    }
    return a.toString() == b.toString();
  }

  static String _formatSnapshotValueForSummary({
    required String key,
    required Object? value,
    required bool exists,
    required bool isSensitive,
    required bool hideAmounts,
    required String maskToken,
    bool isEn = false,
  }) {
    if (!exists || value == null) {
      return isEn ? 'Empty' : '空';
    }
    if (isSensitive && hideAmounts) {
      return maskToken;
    }
    if (value is Map || value is List) {
      final Object? safeNode = hideAmounts
          ? _redactNodeRecursive(
              value,
              maskReplacement: maskToken,
              forceMaskPrimitive: isSensitive,
            )
          : value;
      return jsonEncode(safeNode);
    }
    if (key == 'status') {
      final int? code = int.tryParse(value.toString());
      return switch (code) {
        100 => isEn ? 'Draft' : '草稿',
        200 => isEn ? 'In Progress' : '进行中',
        1000 => isEn ? 'Archived' : '已归档',
        _ => value.toString(),
      };
    }
    if (key == 'type') {
      final int? code = int.tryParse(value.toString());
      return switch (code) {
        1 => isEn ? 'Expense Claim (1)' : '报销单(1)',
        2 => isEn ? 'Receivable Order (2)' : '债权单(2)',
        3 => isEn ? 'Payable Order (3)' : '债务单(3)',
        _ => value.toString(),
      };
    }
    if (value is bool) {
      return value ? (isEn ? 'Yes' : '是') : (isEn ? 'No' : '否');
    }
    return value.toString();
  }
}

/// 服务端 `FinanceOrderReconciliationIssueEnum.java` 全部 18 类历史核对问题枚举 1:1 精确映射。
enum FinanceOrderReconciliationIssue {
  backfillFailed(
    'BACKFILL_FAILED',
    '历史回填失败',
    '历史单据快照自动回填未通过安全校验，请核对原出入账金额后点击「确认核对无误」或修正关联流水。',
  ),
  unknownOrderType(
    'UNKNOWN_ORDER_TYPE',
    '单据业务类型未知',
    '单据类型编码不在 1(报销)/2(借出)/3(借入) 范围内，请核实历史迁移源数据。',
  ),
  unknownStatus(
    'UNKNOWN_STATUS',
    '单据生命周期状态未知',
    '单据状态编码不在 100(草稿)/200(进行中)/1000(已归档) 范围内，需人工核实当前生命周期。',
  ),
  crossBook(
    'CROSS_BOOK',
    '关联分录跨账本串账',
    '检出关联流水的账本 ID 与父单据账本 ID 不一致，请排查历史迁移跨账本引用。',
  ),
  unknownLedgerVersion(
    'UNKNOWN_LEDGER_VERSION',
    '分录账本代数异常',
    '部分关联流水属于旧版格式，请导出对账表格核对明细。',
  ),
  unknownComponent(
    'UNKNOWN_COMPONENT',
    '分录账务组件未知',
    '部分明细缺少本金、利息、费用或差额核销归属，请核对账务分类。',
  ),
  unknownBillType(
    'UNKNOWN_BILL_TYPE',
    '关联流水类型非法',
    '单据内存在历史遗留的特殊流水类型，请核对收支明细。',
  ),
  amountInvalid(
    'AMOUNT_INVALID',
    '单据或分录金额非法',
    '检出为空、非正数或无法安全解析的金额字段，请核对原始凭证金额后人工确认。',
  ),
  tradeTimeMissing(
    'TRADE_TIME_MISSING',
    '关联分录缺失交易时间',
    '部分关联流水缺少交易时间，建议补齐日期后再核对结清进度。',
  ),
  transferAccountInvalid(
    'TRANSFER_ACCOUNT_INVALID',
    '历史转账型分录账户异常',
    '历史转账关联分录存在转出/转入账户缺失或同户异常，请核对账户现金流向。',
  ),
  accountMissing(
    'ACCOUNT_MISSING',
    '现金流分录缺失资金账户',
    '非差额核销分录缺少关联资金账户 ID 或目标账户已不存在，请核对账户余额影响。',
  ),
  currencyMismatch(
    'CURRENCY_MISMATCH',
    '单据与账户/分录币种不一致',
    '单据币种与关联资金账户或分录币种存在跨币种失配，请人工确认本位币口径。',
  ),
  claimLegacyTypeUnknown(
    'CLAIM_LEGACY_TYPE_UNKNOWN',
    '历史报销流水收支方向未明',
    '旧版报销单挂载的历史流水无法自动判定为垫付或报销回款，请核对后人工确认。',
  ),
  legacyLoanIsolated(
    'LEGACY_LOAN_ISOLATED',
    '孤立历史借贷/报销流水',
    '部分历史借贷或报销流水未关联单据，已设为只读以保护账目余额。',
  ),
  calculationInvalid(
    'CALCULATION_INVALID',
    '本金发生与结清重算失衡',
    '历史结清总额超过发生总额或待结清推导为负值，请对照核对 CSV 审查历史分录明细。',
  ),
  closedNotSettled(
    'CLOSED_NOT_SETTLED',
    '已归档单据尚未结清',
    '单据已归档关闭，但仍有待结清余额或未确认明细。',
  ),
  entryAfterClose(
    'ENTRY_AFTER_CLOSE',
    '归档时间后存在分录',
    '发现晚于单据归档时间的关联明细，请确认是否需要重新开启单据整理。',
  ),
  orphanOrder(
    'ORPHAN_ORDER',
    '关联父单据记录缺失',
    '发现原关联单据已被移除的历史流水，可导出对账表格留存记录。',
  );

  const FinanceOrderReconciliationIssue(
    this.wireCode,
    this.titleZh,
    this.repairGuidanceZh,
  );

  final String wireCode;
  final String titleZh;
  final String repairGuidanceZh;

  static FinanceOrderReconciliationIssue? tryFromWireCode(String? rawCode) {
    if (rawCode == null) {
      return null;
    }
    final String upper = rawCode.trim().toUpperCase();
    for (final FinanceOrderReconciliationIssue item in values) {
      if (item.wireCode == upper) {
        return item;
      }
    }
    return null;
  }

  String get titleEn => switch (this) {
        FinanceOrderReconciliationIssue.backfillFailed =>
          'Historical Backfill Check Needed',
        FinanceOrderReconciliationIssue.unknownOrderType =>
          'Unknown Order Type',
        FinanceOrderReconciliationIssue.unknownStatus =>
          'Unknown Order Status',
        FinanceOrderReconciliationIssue.crossBook =>
          'Cross-Book Entry Reference',
        FinanceOrderReconciliationIssue.unknownLedgerVersion =>
          'Legacy Entry Format Detected',
        FinanceOrderReconciliationIssue.unknownComponent =>
          'Missing Accounting Component',
        FinanceOrderReconciliationIssue.unknownBillType =>
          'Unsupported Legacy Entry Type',
        FinanceOrderReconciliationIssue.amountInvalid =>
          'Invalid Order or Entry Amount',
        FinanceOrderReconciliationIssue.tradeTimeMissing =>
          'Missing Entry Timestamp',
        FinanceOrderReconciliationIssue.transferAccountInvalid =>
          'Invalid Legacy Transfer Account',
        FinanceOrderReconciliationIssue.accountMissing =>
          'Missing Funding Account',
        FinanceOrderReconciliationIssue.currencyMismatch =>
          'Currency Mismatch Detected',
        FinanceOrderReconciliationIssue.claimLegacyTypeUnknown =>
          'Ambiguous Legacy Claim Direction',
        FinanceOrderReconciliationIssue.legacyLoanIsolated =>
          'Unlinked Legacy Loan / Claim Entry',
        FinanceOrderReconciliationIssue.calculationInvalid =>
          'Principal Settlement Imbalance',
        FinanceOrderReconciliationIssue.closedNotSettled =>
          'Archived Order Has Unsettled Balance',
        FinanceOrderReconciliationIssue.entryAfterClose =>
          'Entries Found After Archive Date',
        FinanceOrderReconciliationIssue.orphanOrder =>
          'Missing Parent Order Record',
      };

  String get repairGuidanceEn =>
      'Verify original entry amounts against the exported reconciliation CSV, then confirm review or adjust entries.';

  static String displayTitleForCode(
    String rawCode, {
    String languageCode = 'zh',
  }) {
    final bool isEn = languageCode.trim().toLowerCase().startsWith('en');
    final FinanceOrderReconciliationIssue? item = tryFromWireCode(rawCode);
    if (item == null) {
      return rawCode.trim();
    }
    return isEn ? item.titleEn : item.titleZh;
  }

  static String displayGuidanceForCode(
    String rawCode, {
    String languageCode = 'zh',
  }) {
    final bool isEn = languageCode.trim().toLowerCase().startsWith('en');
    final FinanceOrderReconciliationIssue? item = tryFromWireCode(rawCode);
    if (isEn) {
      return item?.repairGuidanceEn ??
          'Verify original ledger records against the exported 15-column CSV before confirming.';
    }
    return item?.repairGuidanceZh ??
        '请结合导出的 15 列核对 CSV 核实原始账务流水后执行人工确认。';
  }
}

/// 与服务端 Java `FinanceOrderReconciliationCsvWriter.java` + `CsvWriterUtil.java` **100% 逐字节一致**的 15 列核对 CSV 生成器。
///
/// 【逐字节契约铁律（闭合 `G-M4-03`）】
/// 1. 首 3 字节固定为 UTF-8 BOM `[0xEF, 0xBB, 0xBF]`；
/// 2. 行分隔符严格使用纯 `\n`（LF，全文 `\r` 出现次数严格为 `0`）；
/// 3. 表头行（无引号）严格为 15 列：
///    `orderId,billId,bookId,issueCodes,originalStatus,originalOutAmount,originalInAmount,candidateIssuedAmount,candidateSettledAmount,candidatePendingAmount,accountIds,currencyCodes,cashEffectKnown,note,generatedAt\n`
/// 4. 数据行 15 列每个单元格均以 `"..."` 包裹（内部 `"` 转义为 `""`）：
///    - `null` 输出 `""`；
///    - `issueCodes / accountIds / currencyCodes` 非空时以竖线 `|` 拼接，空或 `null` 的 `accountIds` 精确输出 `""`；
///    - `cashEffectKnown` 输出 `"true"` 或 `"false"`；
///    - 第 14 列 `note` 严格对齐 `CsvWriterUtil.cell(note, true)`（`alwaysFormulaSafe = true`，恒前置单引号 `'`）；
///    - 其余列按 `CsvWriterUtil.isFormulaTrigger` 在命中 `=+-@\t\r\n` 或前导空白/控制符后跟 `=+-@` 时前置 `'`；
///    - 第 15 列 `generatedAt` 严格按单实例 `serverTimezone` 格式化为 `"yyyy-MM-dd HH:mm:ss"`。
@immutable
final class FinanceOrderReconciliationCsvFormatter {
  const FinanceOrderReconciliationCsvFormatter({this.includeBom = true});

  final bool includeBom;

  static const List<int> utf8BomBytes = <int>[0xEF, 0xBB, 0xBF];

  static const String headerLine =
      'orderId,billId,bookId,issueCodes,originalStatus,originalOutAmount,'
      'originalInAmount,candidateIssuedAmount,candidateSettledAmount,'
      'candidatePendingAmount,accountIds,currencyCodes,cashEffectKnown,note,generatedAt\n';

  static const String _formulaPrefixes = '=+-@\t\r\n';
  static const String _formulaOperators = '=+-@';

  /// 生成不含前导 3 字节 BOM 的纯 LF 文本主体（首行为 15 列标准无引号表头）。
  static String formatBodyWithoutBom(
    List<FinanceOrderReconciliationItemDto> reports, {
    required ServerTimezoneDateResolver dateResolver,
    DateTime? utcOverride,
  }) {
    final String generatedAt =
        dateResolver.formatServerGeneratedAt(utcOverride: utcOverride);
    final StringBuffer sb = StringBuffer(headerLine);
    for (final FinanceOrderReconciliationItemDto report in reports) {
      _appendRow(sb, report, generatedAt);
    }
    return sb.toString();
  }

  /// 生成带首 3 字节 `[0xEF, 0xBB, 0xBF]` UTF-8 BOM 的完整逐字节同构 CSV 二进制流。
  static Uint8List encodeUtf8BomBytes(
    List<FinanceOrderReconciliationItemDto> reports, {
    required ServerTimezoneDateResolver dateResolver,
    DateTime? utcOverride,
  }) {
    final String body = formatBodyWithoutBom(
      reports,
      dateResolver: dateResolver,
      utcOverride: utcOverride,
    );
    final List<int> bodyBytes = utf8.encode(body);
    final Uint8List out = Uint8List(utf8BomBytes.length + bodyBytes.length);
    out.setRange(0, utf8BomBytes.length, utf8BomBytes);
    out.setRange(utf8BomBytes.length, out.length, bodyBytes);
    return out;
  }

  /// 由单张单据详情构造单行核对报告快照（供详情页离线/单单快照导出与跨时区核验复用）。
  static FinanceOrderReconciliationItemDto snapshotItemFromOrderDetail(
    FinanceOrderDetailDto detail,
  ) {
    return FinanceOrderReconciliationItemDto(
      orderId: detail.orderId,
      bookId: detail.bookId,
      issueCodes: detail.isClientForcedReadOnlyHardLock
          ? <String>[detail.reconciliationStatus]
          : const <String>[],
      version: detail.version,
      originalStatus: detail.status,
      originalOutAmount: detail.outAmount,
      originalInAmount: detail.inAmount,
      candidateIssuedAmount: detail.issuedAmount,
      candidateSettledAmount: detail.settledAmount,
      candidatePendingAmount: detail.pendingAmount,
      accountIds: const <int>[],
      currencyCodes: <String>[detail.currencyCode],
      cashEffectKnown: !detail.isClientForcedReadOnlyHardLock,
      note: detail.reconciliationNote ?? detail.remark,
    );
  }

  static void _appendRow(
    StringBuffer sb,
    FinanceOrderReconciliationItemDto report,
    String generatedAt,
  ) {
    final String bookIdText =
        report.bookId > 0 ? report.bookId.toString() : '';
    final String accountIdsJoined = report.accountIds.isEmpty
        ? ''
        : report.accountIds.map((int id) => id.toString()).join('|');

    sb
      ..write(csvCell(_intToText(report.orderId), alwaysFormulaSafe: false))
      ..write(',')
      ..write(csvCell(_intToText(report.billId), alwaysFormulaSafe: false))
      ..write(',')
      ..write(csvCell(bookIdText, alwaysFormulaSafe: false))
      ..write(',')
      ..write(csvCell(report.issueCodes.join('|'), alwaysFormulaSafe: false))
      ..write(',')
      ..write(
        csvCell(_intToText(report.originalStatus), alwaysFormulaSafe: false),
      )
      ..write(',')
      ..write(csvCell(report.originalOutAmount, alwaysFormulaSafe: false))
      ..write(',')
      ..write(csvCell(report.originalInAmount, alwaysFormulaSafe: false))
      ..write(',')
      ..write(csvCell(report.candidateIssuedAmount, alwaysFormulaSafe: false))
      ..write(',')
      ..write(csvCell(report.candidateSettledAmount, alwaysFormulaSafe: false))
      ..write(',')
      ..write(csvCell(report.candidatePendingAmount, alwaysFormulaSafe: false))
      ..write(',')
      ..write(csvCell(accountIdsJoined, alwaysFormulaSafe: false))
      ..write(',')
      ..write(csvCell(report.currencyCodes.join('|'), alwaysFormulaSafe: false))
      ..write(',')
      ..write(
        csvCell(
          report.cashEffectKnown ? 'true' : 'false',
          alwaysFormulaSafe: false,
        ),
      )
      ..write(',')
      ..write(csvCell(report.note, alwaysFormulaSafe: true))
      ..write(',')
      ..write(csvCell(generatedAt, alwaysFormulaSafe: false))
      ..write('\n');
  }

  /// 1:1 对齐服务端 `CsvWriterUtil.cell(String value, boolean alwaysFormulaSafe)`，并清理单元格内部 `\r` 确保全文 0 个 CR 字节。
  static String csvCell(String? value, {required bool alwaysFormulaSafe}) {
    String text = value == null ? '' : _sanitizeCrToLf(value);
    if (alwaysFormulaSafe || _isFormulaTrigger(text)) {
      text = "'$text";
    }
    final String escaped = text.replaceAll('"', '""');
    return '"$escaped"';
  }

  static String? _intToText(int? v) => v?.toString();

  static String _sanitizeCrToLf(String raw) {
    if (!raw.contains('\r')) {
      return raw;
    }
    return raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  }

  static bool _isFormulaTrigger(String text) {
    if (text.isEmpty) {
      return false;
    }
    if (_formulaPrefixes.contains(text[0])) {
      return true;
    }
    final String stripped = _stripLeadingFormulaIgnorable(text);
    return stripped.isNotEmpty && _formulaOperators.contains(stripped[0]);
  }

  /// 1:1 对齐服务端 `CustomExcelUtil.stripLeadingFormulaIgnorable(String text)`。
  static String _stripLeadingFormulaIgnorable(String text) {
    int idx = 0;
    while (idx < text.length) {
      final int cu = text.codeUnitAt(idx);
      final bool isWsOrCtrl = cu <= 0x20 ||
          (cu >= 0x7F && cu <= 0x9F) ||
          cu == 0x00A0 ||
          cu == 0x200B ||
          cu == 0x200C ||
          cu == 0x200D ||
          cu == 0xFEFF ||
          text[idx].trim().isEmpty;
      if (isWsOrCtrl) {
        idx++;
      } else {
        break;
      }
    }
    return idx == 0 ? text : text.substring(idx);
  }
}

/// `30011`（`ORDER_VERSION_CONFLICT`）动态 `v{N} -> v{N+1}` 乐观锁并发差异复核共享值对象（全金额字段严格接入 `AmountPrivacyMasker`）。
@immutable
class FinanceOrderCasConflictCompareDto extends Equatable {
  const FinanceOrderCasConflictCompareDto({
    required this.orderId,
    required this.bookId,
    required this.localExpectedVersion,
    required this.remoteLatestContext,
    required this.attemptedOperationLabelZh,
    required this.canResubmitWithLatestVersion,
    required this.isEntryCreateOrCopyDraft,
    this.localOrderContext,
    this.attemptedActionCode,
    this.draftAmount,
    this.draftTitle,
    this.draftDueDate,
    this.draftRemark,
    this.resubmitBlockedReasonZh = '',
  });

  final int orderId;
  final int bookId;
  final int localExpectedVersion;
  final FinanceOrderQuickAddContextDto? localOrderContext;
  final FinanceOrderQuickAddContextDto remoteLatestContext;
  final String? attemptedActionCode;
  final String attemptedOperationLabelZh;
  final DecimalMoney? draftAmount;
  final String? draftTitle;
  final String? draftDueDate;
  final String? draftRemark;
  final bool canResubmitWithLatestVersion;
  final String resubmitBlockedReasonZh;
  final bool isEntryCreateOrCopyDraft;

  int get remoteVersion => remoteLatestContext.version;

  String get versionTransitionBadge =>
      'v$localExpectedVersion → v$remoteVersion';

  String resubmitBlockedReasonForLocale(String languageCode) {
    if (!languageCode.trim().toLowerCase().startsWith('en') ||
        resubmitBlockedReasonZh.isEmpty) {
      return resubmitBlockedReasonZh;
    }
    if (resubmitBlockedReasonZh.contains('归档') || resubmitBlockedReasonZh.contains('CLOSE')) {
      return 'Order is archived (CLOSE) on remote server; resubmit locked.';
    }
    if (remoteLatestContext.isClientForcedReadOnlyHardLock) {
      return 'Order requires reconciliation review on remote server; resubmit locked.';
    }
    return 'Action is no longer allowed in remote v$remoteVersion; resubmit locked.';
  }

  /// 生成严格经过 [AmountPrivacyMasker] 遮蔽的本地草稿与远端 `v{N+1}` 快照并排差异行。
  List<String> buildMaskedComparisonLines(
    AmountPrivacyMasker masker, {
    String languageCode = 'zh',
  }) {
    final bool isEn = languageCode.trim().toLowerCase().startsWith('en');
    if (isEn) {
      final String curr = remoteLatestContext.currencyCode;
      final String sym = _currencySymbolForIso(curr);
      final List<String> linesEn = <String>[];
      final String localStatusEn =
          localOrderContext?.displayStatusLabelForLocale('en') ??
              'v$localExpectedVersion';
      final String remoteStatusEn =
          remoteLatestContext.displayStatusLabelForLocale('en');
      linesEn.add(
        'Status: $localStatusEn → $remoteStatusEn (Review: ${remoteLatestContext.reconciliationStatus})',
      );
      final String localPendingFmt = _formatNullableMoney(
        masker,
        localOrderContext?.pendingAmount,
        symbol: sym,
        english: true,
      );
      final String remotePendingFmt = _formatNullableMoney(
        masker,
        remoteLatestContext.pendingAmount,
        symbol: sym,
        english: true,
      );
      linesEn.add('Pending: $localPendingFmt → $remotePendingFmt ($curr)');
      if (localOrderContext?.settledAmount != null ||
          remoteLatestContext.settledAmount != null) {
        final String localSettledFmt = _formatNullableMoney(
          masker,
          localOrderContext?.settledAmount,
          symbol: sym,
          english: true,
        );
        final String remoteSettledFmt = _formatNullableMoney(
          masker,
          remoteLatestContext.settledAmount,
          symbol: sym,
          english: true,
        );
        linesEn.add('Settled: $localSettledFmt → $remoteSettledFmt ($curr)');
      }
      final List<String> remoteActions =
          remoteLatestContext.effectiveAllowedEntryActions;
      linesEn.add(
        'Remote v$remoteVersion allowed actions: ${remoteActions.isEmpty ? "[] (none)" : remoteActions.join(" / ")}',
      );
      if (draftAmount != null) {
        final String draftAmtFmt = masker.formatMoney(
          draftAmount!,
          currencyPrefix: sym,
          spaceAfterPrefix: false,
        );
        linesEn.add(
          'Local draft: $draftAmtFmt ($curr)${(draftTitle != null && draftTitle!.trim().isNotEmpty) ? " · ${draftTitle!.trim()}" : ""}',
        );
      }
      return List<String>.unmodifiable(linesEn);
    }
    final String curr = remoteLatestContext.currencyCode;
    final String sym = _currencySymbolForIso(curr);
    final List<String> lines = <String>[];

    final String localStatus =
        localOrderContext?.displayStatusLabel ?? 'v$localExpectedVersion 原状态';
    final String remoteStatus = remoteLatestContext.displayStatusLabel;
    lines.add(
      '单据状态：$localStatus → $remoteStatus（核对态 ${remoteLatestContext.reconciliationStatus}）',
    );

    final String localPendingFmt = _formatNullableMoney(
      masker,
      localOrderContext?.pendingAmount,
      symbol: sym,
    );
    final String remotePendingFmt = _formatNullableMoney(
      masker,
      remoteLatestContext.pendingAmount,
      symbol: sym,
    );
    lines.add('待结清额：$localPendingFmt → $remotePendingFmt ($curr)');

    if (localOrderContext?.settledAmount != null ||
        remoteLatestContext.settledAmount != null) {
      final String localSettledFmt = _formatNullableMoney(
        masker,
        localOrderContext?.settledAmount,
        symbol: sym,
      );
      final String remoteSettledFmt = _formatNullableMoney(
        masker,
        remoteLatestContext.settledAmount,
        symbol: sym,
      );
      lines.add('已结清额：$localSettledFmt → $remoteSettledFmt ($curr)');
    }

    final List<String> remoteActions =
        remoteLatestContext.effectiveAllowedEntryActions;
    lines.add(
      '远端 v$remoteVersion 允许动作集：${remoteActions.isEmpty ? "[]（无可用记账动作）" : remoteActions.join(" / ")}',
    );

    if (draftAmount != null) {
      final String draftAmtFmt = masker.formatMoney(
        draftAmount!,
        currencyPrefix: sym,
        spaceAfterPrefix: false,
      );
      lines.add(
        '本地拟提草稿：$attemptedOperationLabelZh · $draftAmtFmt ($curr)${(draftTitle != null && draftTitle!.trim().isNotEmpty) ? " · ${draftTitle!.trim()}" : ""}',
      );
    } else {
      lines.add(
        '本地拟提操作：$attemptedOperationLabelZh'
        '${(draftTitle != null && draftTitle!.trim().isNotEmpty) ? " · 标题「${draftTitle!.trim()}」" : ""}'
        '${(draftDueDate != null && draftDueDate!.trim().isNotEmpty) ? " · 到期日 ${draftDueDate!.trim()}" : ""}',
      );
    }

    if (remoteLatestContext.title.trim().isNotEmpty ||
        (remoteLatestContext.dueDate?.trim().isNotEmpty ?? false) ||
        (remoteLatestContext.remark?.trim().isNotEmpty ?? false)) {
      lines.add(
        '远端最新元数据：标题「${remoteLatestContext.title}」'
        '${(remoteLatestContext.dueDate != null && remoteLatestContext.dueDate!.isNotEmpty) ? " · 到期 ${remoteLatestContext.dueDate}" : ""}'
        '${(remoteLatestContext.remark != null && remoteLatestContext.remark!.isNotEmpty) ? " · 备注「${remoteLatestContext.remark}」" : ""}',
      );
    }

    return List<String>.unmodifiable(lines);
  }

  static String _formatNullableMoney(
    AmountPrivacyMasker masker,
    DecimalMoney? money, {
    required String symbol,
    bool english = false,
  }) {
    if (money == null) {
      return masker.hideAmounts
          ? '$symbol${AmountPrivacyMasker.maskedToken}'
          : (english ? '— Pending Review' : '— 待核对');
    }
    return masker.formatMoney(
      money,
      currencyPrefix: symbol,
      spaceAfterPrefix: false,
    );
  }

  static String _currencySymbolForIso(String rawIso) {
    return switch (rawIso.trim().toUpperCase()) {
      'CNY' || 'RMB' || 'JPY' => '¥',
      'USD' => r'$',
      'EUR' => '€',
      'GBP' => '£',
      'HKD' => r'HK$',
      'TWD' => r'NT$',
      'SGD' => r'S$',
      final String other => '$other ',
    };
  }

  @override
  List<Object?> get props => <Object?>[
        orderId,
        bookId,
        localExpectedVersion,
        localOrderContext,
        remoteLatestContext,
        attemptedActionCode,
        attemptedOperationLabelZh,
        draftAmount,
        draftTitle,
        draftDueDate,
        draftRemark,
        canResubmitWithLatestVersion,
        resubmitBlockedReasonZh,
        isEntryCreateOrCopyDraft,
      ];
}

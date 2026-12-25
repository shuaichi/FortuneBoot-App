import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:meta/meta.dart';

/// 鸿蒙旧版桌面卡片 Preferences 文件名（`DesktopWidgetStore.ets:8`）。
const String kLegacyOhosWidgetPreferencesName = 'fortuneboot_desktop_widget';

/// 鸿蒙宿主 `formProvider.updateForm` 明确表示目标桌面卡片已卸载不存在的法定错误码（《卷 C-01 §1.4.1 #5 & §7.6》）。
const int kOhosFormNotExistErrorCode = 16501001;

/// 图 7F 三重回读确认全零后写入的确定性审计事件标识。
const String kOhosWidgetWipeConfirmedTag = 'WIDGET_WIPE_CONFIRMED';

/// 鸿蒙 `EL2 RdbStore` v3 三张跨进程卡片隔离表名（《卷 C-01 §7.6 UML 图 7F》）。
const List<String> kOhosRdbV3TableNames = <String>[
  'widget_snapshot_v3',
  'widget_meta_v3',
  'widget_cursors_v3',
];

/// 旧版 `'fortuneboot_desktop_widget'` 全量 23 项明文键权威清单（精确 23 键，一项不差）。
const List<String> kLegacyOhosWidget23Keys = <String>[
  'formIds',
  'subtitle',
  'hideAmounts',
  'updatedAt',
  'bookId',
  'monthTitle',
  'weekdays',
  'cellsJson',
  'monthIncomeText',
  'monthExpenseText',
  'netAssetsText',
  'groupId',
  'calendarYear',
  'calendarMonth',
  'yearTitle',
  'yearCellsJson',
  'yearIncomeText',
  'yearExpenseText',
  'yearViewYear',
  'ordersPacked',
  'orderSelections',
  'defaultOrderId',
  'formNames',
];

/// 单张鸿蒙桌面卡片 `updateForm` IPC 调用结果分类。
enum OhosFormIpcOutcome {
  /// IPC 刷新成功。
  succeeded,

  /// 宿主明确返回 `16501001`（卡片已被用户从桌面移除），视同无需再刷。
  formNotExist16501001,

  /// 发生超时、跨进程繁忙或其他异常，必须保留在 `pendingFormIdsSnapshot` 中等待补偿重试。
  failedRetryable,
}

/// 鸿蒙 `EL2 RdbStore` 第 3 张隔离表 `widget_cursors_v3` 单张卡片游标记录。
///
/// 【工程约束 / 防误报】
/// 图 7F 场景 B（`EntryFormAbility` 独立进程翻月/翻年/切报销单据）**仅允许更新 `widget_cursors_v3`**，
/// 严禁反向写入或篡改主进程独占的 `widget_snapshot_v3` 财务快照表！
@immutable
class OhosWidgetCursorRecord extends Equatable {
  const OhosWidgetCursorRecord({
    required this.formId,
    this.formName = 'income_expense_calendar_card',
    this.calendarYear = 2026,
    this.calendarMonth = 12,
    this.yearViewYear = 2026,
    this.selectedOrderId = 0,
  });

  factory OhosWidgetCursorRecord.fromJson(Map<String, Object?> map) {
    return OhosWidgetCursorRecord(
      formId: map['formId']?.toString().trim() ?? '',
      formName: map['formName']?.toString().trim() ??
          'income_expense_calendar_card',
      calendarYear: (map['calendarYear'] as num?)?.toInt() ?? 2026,
      calendarMonth: (map['calendarMonth'] as num?)?.toInt() ?? 12,
      yearViewYear: (map['yearViewYear'] as num?)?.toInt() ?? 2026,
      selectedOrderId: (map['selectedOrderId'] as num?)?.toInt() ?? 0,
    );
  }

  final String formId;
  final String formName;
  final int calendarYear;
  final int calendarMonth;
  final int yearViewYear;
  final int selectedOrderId;

  OhosWidgetCursorRecord shiftMonth(int delta) {
    int year = calendarYear;
    int month = calendarMonth + delta;
    while (month < 1) {
      month += 12;
      year -= 1;
    }
    while (month > 12) {
      month -= 12;
      year += 1;
    }
    return copyWith(
      calendarYear: year.clamp(1900, 2100),
      calendarMonth: month.clamp(1, 12),
    );
  }

  OhosWidgetCursorRecord shiftYear(int delta) {
    return copyWith(
      yearViewYear: (yearViewYear + delta).clamp(1900, 2100),
    );
  }

  OhosWidgetCursorRecord copyWith({
    String? formName,
    int? calendarYear,
    int? calendarMonth,
    int? yearViewYear,
    int? selectedOrderId,
  }) {
    return OhosWidgetCursorRecord(
      formId: formId,
      formName: formName ?? this.formName,
      calendarYear: calendarYear ?? this.calendarYear,
      calendarMonth: calendarMonth ?? this.calendarMonth,
      yearViewYear: yearViewYear ?? this.yearViewYear,
      selectedOrderId: selectedOrderId ?? this.selectedOrderId,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'formId': formId,
        'formName': formName,
        'calendarYear': calendarYear,
        'calendarMonth': calendarMonth,
        'yearViewYear': yearViewYear,
        'selectedOrderId': selectedOrderId,
      };

  @override
  List<Object?> get props => <Object?>[
        formId,
        formName,
        calendarYear,
        calendarMonth,
        yearViewYear,
        selectedOrderId,
      ];
}

/// 鸿蒙桌面卡片墓碑与删前待刷卡片持久化元数据快照（对应 `widget_meta_v3` 与崩溃安全 `pendingFormIdsSnapshot`）。
@immutable
class OhosPendingSnapshotMeta extends Equatable {
  const OhosPendingSnapshotMeta({
    this.snapshotCaptured = false,
    this.pendingFormIds = const <String>[],
    this.widgetGeneration = 0,
    this.clearedTombstone = false,
  });

  factory OhosPendingSnapshotMeta.fromJson(Map<String, Object?> map) {
    final Object? rawIds = map['pendingFormIds'];
    final List<String> ids = rawIds is Iterable
        ? rawIds
            .map((Object? e) => e?.toString().trim() ?? '')
            .where((String s) => s.isNotEmpty)
            .toList(growable: false)
        : const <String>[];
    return OhosPendingSnapshotMeta(
      snapshotCaptured: map['snapshotCaptured'] == true,
      pendingFormIds: ids,
      widgetGeneration: (map['widgetGeneration'] as num?)?.toInt() ?? 0,
      clearedTombstone: map['clearedTombstone'] == true,
    );
  }

  final bool snapshotCaptured;
  final List<String> pendingFormIds;
  final int widgetGeneration;
  final bool clearedTombstone;

  OhosPendingSnapshotMeta copyWith({
    bool? snapshotCaptured,
    List<String>? pendingFormIds,
    int? widgetGeneration,
    bool? clearedTombstone,
  }) {
    return OhosPendingSnapshotMeta(
      snapshotCaptured: snapshotCaptured ?? this.snapshotCaptured,
      pendingFormIds: pendingFormIds ?? this.pendingFormIds,
      widgetGeneration: widgetGeneration ?? this.widgetGeneration,
      clearedTombstone: clearedTombstone ?? this.clearedTombstone,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'snapshotCaptured': snapshotCaptured,
        'pendingFormIds': pendingFormIds,
        'widgetGeneration': widgetGeneration,
        'clearedTombstone': clearedTombstone,
      };

  @override
  List<Object?> get props => <Object?>[
        snapshotCaptured,
        pendingFormIds,
        widgetGeneration,
        clearedTombstone,
      ];
}

/// 场景 C（旧 23 键清扫 / 登出 / 改密 / 注销卡片清零）执行报告。
@immutable
class OhosPurgeResult extends Equatable {
  const OhosPurgeResult({
    required this.confirmedCleared,
    required this.clearRequired,
    required this.snapshotCaptured,
    required this.pendingFormIdsSnapshot,
    this.lockTimedOut = false,
    this.legacy23AllEmpty = false,
    this.rdbThreeTablesEmpty = false,
    this.wipeConfirmedLogged = false,
  });

  static const OhosPurgeResult skippedNonOhos = OhosPurgeResult(
    confirmedCleared: true,
    clearRequired: false,
    snapshotCaptured: false,
    pendingFormIdsSnapshot: <String>[],
    legacy23AllEmpty: true,
    rdbThreeTablesEmpty: true,
  );

  final bool confirmedCleared;
  final bool clearRequired;
  final bool snapshotCaptured;
  final List<String> pendingFormIdsSnapshot;
  final bool lockTimedOut;
  final bool legacy23AllEmpty;
  final bool rdbThreeTablesEmpty;
  final bool wipeConfirmedLogged;

  @override
  List<Object?> get props => <Object?>[
        confirmedCleared,
        clearRequired,
        snapshotCaptured,
        pendingFormIdsSnapshot,
        lockTimedOut,
        legacy23AllEmpty,
        rdbThreeTablesEmpty,
        wipeConfirmedLogged,
      ];
}

/// 场景 A（主端推送最新脱敏快照）执行结果枚举。
enum OhosSnapshotPushStatus {
  skippedNonOhos,
  pushedAllForms,
  blockedByClearRequiredTombstone,
  skippedLockTimeoutDirtyMarked,
  partialIpcFailureDirtyMarked,
}

@immutable
class OhosSnapshotPushResult extends Equatable {
  const OhosSnapshotPushResult({
    required this.status,
    required this.dirtyPendingForegroundRetry,
    this.triggeredCompensationResult,
  });

  final OhosSnapshotPushStatus status;
  final bool dirtyPendingForegroundRetry;
  final OhosPurgeResult? triggeredCompensationResult;

  @override
  List<Object?> get props => <Object?>[
        status,
        dirtyPendingForegroundRetry,
        triggeredCompensationResult,
      ];
}

/// 场景 B（`EntryFormAbility` 独立进程渲染与翻月/翻年/切单据游标交互）执行结果。
@immutable
class OhosFormExtensionRenderResult extends Equatable {
  const OhosFormExtensionRenderResult({
    required this.formId,
    required this.renderedPayload,
    required this.renderedEmptyTombstoneCard,
    required this.lockTimedOutDegraded,
    this.updatedCursor,
  });

  final String formId;
  final Map<String, Object?> renderedPayload;
  final bool renderedEmptyTombstoneCard;
  final bool lockTimedOutDegraded;
  final OhosWidgetCursorRecord? updatedCursor;

  @override
  List<Object?> get props => <Object?>[
        formId,
        renderedPayload,
        renderedEmptyTombstoneCard,
        lockTimedOutDegraded,
        updatedCursor,
      ];
}

/// L4B 鸿蒙桌面卡片原生窄驱动接口（严禁在 L4B 直接引用 `packages/*_ohos`）。
abstract interface class OhosWidgetNativeDriver {
  Future<bool> readClearRequired();

  Future<void> writeClearRequired(bool value);

  Future<OhosPendingSnapshotMeta> readPendingSnapshotMeta();

  Future<void> writePendingSnapshotMeta(OhosPendingSnapshotMeta meta);

  Future<bool> tryAcquireFlock({
    Duration timeout = const Duration(milliseconds: 1500),
  });

  Future<void> releaseFlock();

  Future<Map<String, Object?>> readLegacy23Preferences();

  Future<List<String>> queryHostActiveFormIds();

  Future<void> clearRdbThreeTables({
    required int widgetGeneration,
    required bool clearedTombstone,
  });

  /// 返回 `widget_snapshot_v3 / widget_meta_v3 / widget_cursors_v3` 中残留的业务快照与游标记录条数。
  Future<Map<String, int>> readRdbThreeTableBusinessRowCounts();

  Future<void> deleteLegacy23Preferences();

  Future<void> writeDesensitizedSnapshot({
    required int widgetGeneration,
    required Map<String, Object?> desensitizedPayload,
  });

  /// 只读读取 `EL2 RdbStore` `widget_snapshot_v3` 当前脱敏快照（无快照时返回 `null`）。
  Future<Map<String, Object?>?> readDesensitizedSnapshot() async => null;

  /// 只读读取 `EL2 RdbStore` `widget_cursors_v3` 全部卡片游标映射。
  Future<Map<String, OhosWidgetCursorRecord>> readWidgetCursors() async =>
      const <String, OhosWidgetCursorRecord>{};

  /// 场景 B 专属：仅更新 `widget_cursors_v3` 单张卡片游标（严禁修改 `widget_snapshot_v3`）。
  Future<void> upsertWidgetCursorOnly(OhosWidgetCursorRecord cursor) async {}

  Future<OhosFormIpcOutcome> updateForm({
    required String formId,
    required Map<String, Object?> payload,
  });
}

/// 默认基于 `MethodChannel('fortuneboot/ohos_desktop_widget')` 的鸿蒙桌面卡片驱动实现。
class MethodChannelOhosWidgetNativeDriver implements OhosWidgetNativeDriver {
  const MethodChannelOhosWidgetNativeDriver({
    MethodChannel? channel,
  }) : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'fortuneboot/ohos_desktop_widget';

  final MethodChannel _channel;

  @override
  Future<bool> readClearRequired() async {
    try {
      return await _channel.invokeMethod<bool>('readClearRequired') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> writeClearRequired(bool value) async {
    await _channel.invokeMethod<void>(
      'writeClearRequired',
      <String, Object?>{'clearRequired': value},
    );
  }

  @override
  Future<OhosPendingSnapshotMeta> readPendingSnapshotMeta() async {
    try {
      final Map<Object?, Object?>? raw = await _channel
          .invokeMethod<Map<Object?, Object?>>('readPendingSnapshotMeta');
      if (raw == null) {
        return const OhosPendingSnapshotMeta();
      }
      return OhosPendingSnapshotMeta.fromJson(
        raw.map(
          (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
        ),
      );
    } on MissingPluginException {
      return const OhosPendingSnapshotMeta();
    }
  }

  @override
  Future<void> writePendingSnapshotMeta(OhosPendingSnapshotMeta meta) async {
    await _channel.invokeMethod<void>(
      'writePendingSnapshotMeta',
      meta.toJson(),
    );
  }

  @override
  Future<bool> tryAcquireFlock({
    Duration timeout = const Duration(milliseconds: 1500),
  }) async {
    try {
      return await _channel.invokeMethod<bool>(
            'tryAcquireFlock',
            <String, Object?>{'timeoutMs': timeout.inMilliseconds},
          ) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return true;
    }
  }

  @override
  Future<void> releaseFlock() async {
    try {
      await _channel.invokeMethod<void>('releaseFlock');
    } on MissingPluginException {
      // 非完整原生桩环境静默放行
    }
  }

  @override
  Future<Map<String, Object?>> readLegacy23Preferences() async {
    try {
      final Map<Object?, Object?>? raw = await _channel
          .invokeMethod<Map<Object?, Object?>>('readLegacy23Preferences');
      if (raw == null) {
        return const <String, Object?>{};
      }
      return raw.map(
        (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
      );
    } on MissingPluginException {
      return const <String, Object?>{};
    }
  }

  @override
  Future<List<String>> queryHostActiveFormIds() async {
    try {
      final List<Object?>? raw =
          await _channel.invokeMethod<List<Object?>>('queryHostActiveFormIds');
      if (raw == null) {
        return const <String>[];
      }
      return raw
          .map((Object? e) => e?.toString().trim() ?? '')
          .where((String s) => s.isNotEmpty)
          .toList(growable: false);
    } on MissingPluginException {
      return const <String>[];
    }
  }

  @override
  Future<void> clearRdbThreeTables({
    required int widgetGeneration,
    required bool clearedTombstone,
  }) async {
    await _channel.invokeMethod<void>(
      'clearRdbThreeTables',
      <String, Object?>{
        'widgetGeneration': widgetGeneration,
        'clearedTombstone': clearedTombstone,
      },
    );
  }

  @override
  Future<Map<String, int>> readRdbThreeTableBusinessRowCounts() async {
    try {
      final Map<Object?, Object?>? raw = await _channel
          .invokeMethod<Map<Object?, Object?>>('readRdbThreeTableRowCounts');
      if (raw == null) {
        return const <String, int>{
          'widget_snapshot_v3': 0,
          'widget_meta_v3': 0,
          'widget_cursors_v3': 0,
        };
      }
      return raw.map(
        (Object? k, Object? v) => MapEntry<String, int>(
          k.toString(),
          (v as num?)?.toInt() ?? 0,
        ),
      );
    } on MissingPluginException {
      return const <String, int>{
        'widget_snapshot_v3': 0,
        'widget_meta_v3': 0,
        'widget_cursors_v3': 0,
      };
    }
  }

  @override
  Future<void> deleteLegacy23Preferences() async {
    await _channel.invokeMethod<void>(
      'deleteLegacy23Preferences',
      <String, Object?>{
        'preferencesName': kLegacyOhosWidgetPreferencesName,
        'keys': kLegacyOhosWidget23Keys,
      },
    );
  }

  @override
  Future<void> writeDesensitizedSnapshot({
    required int widgetGeneration,
    required Map<String, Object?> desensitizedPayload,
  }) async {
    await _channel.invokeMethod<void>(
      'writeDesensitizedSnapshot',
      <String, Object?>{
        'widgetGeneration': widgetGeneration,
        'payload': desensitizedPayload,
      },
    );
  }

  @override
  Future<Map<String, Object?>?> readDesensitizedSnapshot() async {
    try {
      final Map<Object?, Object?>? raw = await _channel
          .invokeMethod<Map<Object?, Object?>>('readDesensitizedSnapshot');
      if (raw == null) {
        return null;
      }
      return raw.map(
        (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
      );
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<Map<String, OhosWidgetCursorRecord>> readWidgetCursors() async {
    try {
      final Map<Object?, Object?>? raw =
          await _channel.invokeMethod<Map<Object?, Object?>>('readWidgetCursors');
      if (raw == null) {
        return const <String, OhosWidgetCursorRecord>{};
      }
      final Map<String, OhosWidgetCursorRecord> out =
          <String, OhosWidgetCursorRecord>{};
      for (final MapEntry<Object?, Object?> entry in raw.entries) {
        final String formId = entry.key?.toString().trim() ?? '';
        if (formId.isEmpty || entry.value is! Map) {
          continue;
        }
        final Map<String, Object?> itemMap =
            (entry.value! as Map<Object?, Object?>).map(
          (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
        );
        out[formId] = OhosWidgetCursorRecord.fromJson(<String, Object?>{
          ...itemMap,
          'formId': formId,
        });
      }
      return out;
    } on MissingPluginException {
      return const <String, OhosWidgetCursorRecord>{};
    }
  }

  @override
  Future<void> upsertWidgetCursorOnly(OhosWidgetCursorRecord cursor) async {
    try {
      await _channel.invokeMethod<void>(
        'upsertWidgetCursorOnly',
        cursor.toJson(),
      );
    } on MissingPluginException {
      // 非鸿蒙环境静默放行
    }
  }

  @override
  Future<OhosFormIpcOutcome> updateForm({
    required String formId,
    required Map<String, Object?> payload,
  }) async {
    try {
      final Object? resp = await _channel.invokeMethod<Object?>(
        'updateForm',
        <String, Object?>{
          'formId': formId,
          'payload': payload,
        },
      );
      if (resp is int && resp == kOhosFormNotExistErrorCode) {
        return OhosFormIpcOutcome.formNotExist16501001;
      }
      if (resp is Map && resp['errorCode'] == kOhosFormNotExistErrorCode) {
        return OhosFormIpcOutcome.formNotExist16501001;
      }
      return OhosFormIpcOutcome.succeeded;
    } on PlatformException catch (e) {
      if (e.code == '$kOhosFormNotExistErrorCode' ||
          (e.message?.contains('$kOhosFormNotExistErrorCode') ?? false)) {
        return OhosFormIpcOutcome.formNotExist16501001;
      }
      return OhosFormIpcOutcome.failedRetryable;
    } on Object {
      return OhosFormIpcOutcome.failedRetryable;
    }
  }
}

/// 支持全故障注入（`flock` 超时、逐卡 `16501001`/IPC 失败、按步 `SIGKILL`、`EL2 RdbStore` 三表跨进程模拟）的鸿蒙桌面卡片驱动。
class InMemoryOhosWidgetNativeDriver implements OhosWidgetNativeDriver {
  InMemoryOhosWidgetNativeDriver({
    Map<String, Object?>? initialLegacy23Prefs,
    List<String>? hostActiveFormIds,
    Map<String, int>? initialRdbRowCounts,
    Map<String, OhosWidgetCursorRecord>? initialCursors,
    this.onAfterMutation,
  })  : _legacyPrefs = Map<String, Object?>.of(
          initialLegacy23Prefs ?? const <String, Object?>{},
        ),
        _hostActiveFormIds = List<String>.of(
          hostActiveFormIds ?? const <String>[],
        ),
        _cursorsTable = Map<String, OhosWidgetCursorRecord>.of(
          initialCursors ?? const <String, OhosWidgetCursorRecord>{},
        ),
        _rdbBusinessRowCounts = Map<String, int>.of(
          initialRdbRowCounts ??
              <String, int>{
                'widget_snapshot_v3': 1,
                'widget_meta_v3': 1,
                'widget_cursors_v3': initialCursors?.length ?? 1,
              },
        );

  final Map<String, Object?> _legacyPrefs;
  final List<String> _hostActiveFormIds;
  final Map<String, int> _rdbBusinessRowCounts;
  final Map<String, OhosWidgetCursorRecord> _cursorsTable;

  bool _clearRequired = false;
  bool _flockHeld = false;
  OhosPendingSnapshotMeta _meta = const OhosPendingSnapshotMeta();
  Map<String, Object?>? _latestDesensitizedSnapshot;
  int _snapshotWriteCount = 0;
  final Map<String, List<Map<String, Object?>>> deliveredFormPayloads =
      <String, List<Map<String, Object?>>>{};

  /// 故障注入开关：令 `tryAcquireFlock` 模拟 `1.5s` 超时失败。
  bool simulateFlockTimeout = false;

  /// 故障注入表：按 `formId` 指定 `updateForm` 返回状态或抛错。
  final Map<String, OhosFormIpcOutcome> scriptedIpcOutcomes =
      <String, OhosFormIpcOutcome>{};
  final Set<String> throwOnUpdateFormIds = <String>{};

  void Function(String stepTag)? onAfterMutation;

  bool get isFlockHeld => _flockHeld;
  Map<String, Object?>? get latestDesensitizedSnapshot =>
      _latestDesensitizedSnapshot;
  int get snapshotTableWriteCount => _snapshotWriteCount;
  Map<String, Object?> get rawLegacyPrefs => _legacyPrefs;
  Map<String, OhosWidgetCursorRecord> get rawCursorsTable =>
      Map<String, OhosWidgetCursorRecord>.unmodifiable(_cursorsTable);

  @override
  Future<bool> readClearRequired() async => _clearRequired;

  @override
  Future<void> writeClearRequired(bool value) async {
    _clearRequired = value;
    onAfterMutation?.call('ohos.writeClearRequired:$value');
  }

  @override
  Future<OhosPendingSnapshotMeta> readPendingSnapshotMeta() async => _meta;

  @override
  Future<void> writePendingSnapshotMeta(OhosPendingSnapshotMeta meta) async {
    _meta = meta;
    onAfterMutation?.call(
      'ohos.writePendingSnapshotMeta:${meta.snapshotCaptured}:${meta.pendingFormIds.join(",")}',
    );
  }

  @override
  Future<bool> tryAcquireFlock({
    Duration timeout = const Duration(milliseconds: 1500),
  }) async {
    if (simulateFlockTimeout || _flockHeld) {
      return false;
    }
    _flockHeld = true;
    return true;
  }

  @override
  Future<void> releaseFlock() async {
    _flockHeld = false;
  }

  @override
  Future<Map<String, Object?>> readLegacy23Preferences() async =>
      Map<String, Object?>.of(_legacyPrefs);

  @override
  Future<List<String>> queryHostActiveFormIds() async =>
      List<String>.of(_hostActiveFormIds);

  @override
  Future<void> clearRdbThreeTables({
    required int widgetGeneration,
    required bool clearedTombstone,
  }) async {
    for (final String table in kOhosRdbV3TableNames) {
      _rdbBusinessRowCounts[table] = 0;
    }
    _latestDesensitizedSnapshot = null;
    _cursorsTable.clear();
    _meta = _meta.copyWith(
      widgetGeneration: widgetGeneration,
      clearedTombstone: clearedTombstone,
    );
    onAfterMutation?.call('ohos.clearRdbThreeTables:$widgetGeneration');
  }

  @override
  Future<Map<String, int>> readRdbThreeTableBusinessRowCounts() async =>
      Map<String, int>.of(_rdbBusinessRowCounts);

  @override
  Future<void> deleteLegacy23Preferences() async {
    for (final String key in kLegacyOhosWidget23Keys) {
      _legacyPrefs.remove(key);
    }
    onAfterMutation?.call('ohos.deleteLegacy23Preferences');
  }

  @override
  Future<void> writeDesensitizedSnapshot({
    required int widgetGeneration,
    required Map<String, Object?> desensitizedPayload,
  }) async {
    _latestDesensitizedSnapshot = Map<String, Object?>.of(desensitizedPayload);
    _snapshotWriteCount += 1;
    _rdbBusinessRowCounts['widget_snapshot_v3'] = 1;
    _rdbBusinessRowCounts['widget_meta_v3'] = 1;
    _meta = _meta.copyWith(
      widgetGeneration: widgetGeneration,
      clearedTombstone: false,
    );
    onAfterMutation?.call('ohos.writeDesensitizedSnapshot:$widgetGeneration');
  }

  @override
  Future<Map<String, Object?>?> readDesensitizedSnapshot() async =>
      _latestDesensitizedSnapshot == null
          ? null
          : Map<String, Object?>.of(_latestDesensitizedSnapshot!);

  @override
  Future<Map<String, OhosWidgetCursorRecord>> readWidgetCursors() async =>
      Map<String, OhosWidgetCursorRecord>.of(_cursorsTable);

  @override
  Future<void> upsertWidgetCursorOnly(OhosWidgetCursorRecord cursor) async {
    if (cursor.formId.trim().isEmpty) {
      return;
    }
    _cursorsTable[cursor.formId.trim()] = cursor;
    _rdbBusinessRowCounts['widget_cursors_v3'] = _cursorsTable.length;
    onAfterMutation?.call('ohos.upsertWidgetCursorOnly:${cursor.formId}');
  }

  @override
  Future<OhosFormIpcOutcome> updateForm({
    required String formId,
    required Map<String, Object?> payload,
  }) async {
    if (throwOnUpdateFormIds.contains(formId)) {
      throw PlatformException(
        code: 'ipc_broken',
        message: 'Simulated formProvider.updateForm IPC failure for $formId',
      );
    }
    final OhosFormIpcOutcome outcome =
        scriptedIpcOutcomes[formId] ?? OhosFormIpcOutcome.succeeded;
    if (outcome == OhosFormIpcOutcome.succeeded) {
      deliveredFormPayloads
          .putIfAbsent(formId, () => <Map<String, Object?>>[])
          .add(Map<String, Object?>.of(payload));
    } else if (outcome == OhosFormIpcOutcome.formNotExist16501001) {
      _hostActiveFormIds.remove(formId);
      _cursorsTable.remove(formId);
      _rdbBusinessRowCounts['widget_cursors_v3'] = _cursorsTable.length;
    }
    return outcome;
  }
}

/// 鸿蒙桌面卡片图 7F 唯一权威崩溃安全墓碑桥（严格对齐《卷 C-01 §1.4.1 #5、§1.4.1.1 #2 与 §7.6 UML 图 7F》）。
///
/// 【工程约束 / 防误报】
/// 1. 在请求 `1.5s` `flock` **之前**必须先原子持久化并回读确认 `clearRequired = true` 墓碑；
/// 2. 在物理删除 `'fortuneboot_desktop_widget'` 23 键**之前**，必须先将旧 `formIds`、游标表 `widget_cursors_v3`
///    及宿主在册卡片 ID 合并既有未完成的 `pendingFormIdsSnapshot` 持久化落盘（`snapshotCaptured = true`）；
///    重入时绝对禁止用已删空的 `formIds` 覆盖既有非空 `pendingFormIdsSnapshot`（严禁以删 23 键后的空 `formIds` 充当无卡片证据！）；
/// 3. 唯有「① 23 键逐键回读全空 + ② `EL2 RdbStore` 快照/游标业务行回读全 0 且 `clearedTombstone == true` +
///    ③ `snapshotCaptured == true` 且 `pendingFormIdsSnapshot` 内全部卡片 IPC 成功（`16501001` 视同已卸载）」
///    三重回读同时达成，才允许清空 `pendingFormIdsSnapshot`、将 `clearRequired` 置为 `false` 并记录 `WIDGET_WIPE_CONFIRMED`！
class OhosDesktopSnapshotBridge {
  OhosDesktopSnapshotBridge({
    OhosWidgetNativeDriver? driver,
    bool? isOhosPlatformOverride,
    this.onAuditEvent,
  })  : _driver = driver ?? const MethodChannelOhosWidgetNativeDriver(),
        _isOhosPlatformOverride = isOhosPlatformOverride;

  /// 未登录 / 墓碑激活 / 锁超时降级态统一零数值、零标题脱敏空卡载荷。
  static const Map<String, Object?> loggedOutEmptyCardPayload =
      <String, Object?>{
    'state': 'loggedOutEmptyCard',
    'clearedTombstone': true,
    'hideAmounts': true,
    'subtitle': '未登录 · 点击打开好记完成安全验证',
    'monthTitle': '收支日历',
    'yearTitle': '年度收支',
    'orderTitle': '报销与借贷单据',
    'monthIncomeText': '¥ ••••',
    'monthExpenseText': '¥ ••••',
    'yearIncomeText': '¥ ••••',
    'yearExpenseText': '¥ ••••',
    'netAssetsText': '¥ ••••',
    'orderOutText': '¥ ••••',
    'orderInText': '¥ ••••',
    'cellsJson': '[]',
    'yearCellsJson': '[]',
    'ordersPacked': '',
  };

  /// 标准补偿退避延迟阶梯（`+200ms`、`+1s`）。
  static const List<Duration> defaultRetryBackoffs = <Duration>[
    Duration(milliseconds: 200),
    Duration(seconds: 1),
  ];

  final OhosWidgetNativeDriver _driver;
  final bool? _isOhosPlatformOverride;
  final void Function(String auditTag)? onAuditEvent;

  bool _dirtySnapshotPendingForegroundRetry = false;
  Map<String, Object?>? _lastQueuedDirtyPayload;
  final List<String> _wipeConfirmedAuditLog = <String>[];

  bool get isOhosPlatform =>
      _isOhosPlatformOverride ??
      (!kIsWeb && Platform.operatingSystem == 'ohos');

  bool get hasDirtySnapshotPendingRetry => _dirtySnapshotPendingForegroundRetry;

  List<String> get wipeConfirmedAuditLog =>
      List<String>.unmodifiable(_wipeConfirmedAuditLog);

  Future<bool> isClearRequired() async {
    if (!isOhosPlatform) {
      return false;
    }
    return await _driver.readClearRequired();
  }

  Future<OhosPendingSnapshotMeta> readPendingMeta() async {
    if (!isOhosPlatform) {
      return const OhosPendingSnapshotMeta();
    }
    return await _driver.readPendingSnapshotMeta();
  }

  /// 场景 C：执行旧版 23 键明文清扫 / 登出 / 改密 / 注销卡片清零五步不可逆协议。
  Future<OhosPurgeResult> purgeLegacyAndEnsureEmpty() async {
    if (!isOhosPlatform) {
      return OhosPurgeResult.skippedNonOhos;
    }

    // 第 1 步（墓碑先行）：在尝试获取 1.5s 锁之前，先原子持久化落盘 clearRequired = true 并回读确认 == true！
    await _driver.writeClearRequired(true);
    final bool tombstoneConfirmed = await _driver.readClearRequired();
    if (!tombstoneConfirmed) {
      throw StateError('鸿蒙卡片墓碑 clearRequired=true 落盘回读校验失败');
    }

    final bool lockAcquired = await _driver.tryAcquireFlock();
    if (!lockAcquired) {
      final OhosPendingSnapshotMeta currentMeta =
          await _driver.readPendingSnapshotMeta();
      return OhosPurgeResult(
        confirmedCleared: false,
        clearRequired: true,
        snapshotCaptured: currentMeta.snapshotCaptured,
        pendingFormIdsSnapshot: currentMeta.pendingFormIds,
        lockTimedOut: true,
      );
    }

    try {
      // 第 2 步（删前不可变卡片快照采集与幂等合并）：
      // 在物理删除 23 键之前，读取旧库 formIds、游标表卡片 ID 与宿主在册卡片 ID；
      // 若重入时已有未完成的 pendingFormIdsSnapshot，必须合并保留原快照，严禁被后续已删空的 formIds 覆盖为空集！
      OhosPendingSnapshotMeta meta = await _driver.readPendingSnapshotMeta();
      final Map<String, Object?> rawLegacy =
          await _driver.readLegacy23Preferences();
      final List<String> legacyFormIds =
          parseLegacyFormIds(rawLegacy['formIds']);
      final Map<String, OhosWidgetCursorRecord> existingCursors =
          await _driver.readWidgetCursors();
      final List<String> hostFormIds = !meta.snapshotCaptured
          ? await _driver.queryHostActiveFormIds()
          : const <String>[];

      final List<String> mergedUniqueIds = <String>[];
      final Set<String> seen = <String>{};
      for (final String id in <String>[
        ...meta.pendingFormIds,
        if (!meta.snapshotCaptured) ...legacyFormIds,
        if (!meta.snapshotCaptured) ...existingCursors.keys,
        ...hostFormIds,
      ]) {
        final String trimmed = id.trim();
        if (trimmed.isNotEmpty && seen.add(trimmed)) {
          mergedUniqueIds.add(trimmed);
        }
      }

      if (!meta.snapshotCaptured ||
          mergedUniqueIds.length != meta.pendingFormIds.length) {
        meta = meta.copyWith(
          snapshotCaptured: true,
          pendingFormIds: mergedUniqueIds,
        );
        await _driver.writePendingSnapshotMeta(meta);
        final OhosPendingSnapshotMeta snapshotReadback =
            await _driver.readPendingSnapshotMeta();
        if (!snapshotReadback.snapshotCaptured ||
            snapshotReadback.pendingFormIds.length != mergedUniqueIds.length) {
          throw StateError('鸿蒙卡片删前 pendingFormIdsSnapshot 回读不一致');
        }
      }

      // 第 3 步（清表与物理删 23 键）：递增 generation++、置 clearedTombstone=true、清空 EL2 RdbStore 数据行并物理删 23 键
      final int nextGeneration = meta.widgetGeneration + 1;
      meta = meta.copyWith(
        widgetGeneration: nextGeneration,
        clearedTombstone: true,
      );
      await _driver.writePendingSnapshotMeta(meta);
      await _driver.clearRdbThreeTables(
        widgetGeneration: nextGeneration,
        clearedTombstone: true,
      );
      await _driver.deleteLegacy23Preferences();

      // 第 4 步（逐卡脱敏空卡 IPC 刷新）：16501001 视同已卸载移除，其余失败保留在 pendingFormIdsSnapshot 待重试
      final List<String> remainingPending =
          List<String>.of(meta.pendingFormIds);
      for (final String formId in List<String>.of(meta.pendingFormIds)) {
        OhosFormIpcOutcome outcome;
        try {
          outcome = await _driver.updateForm(
            formId: formId,
            payload: loggedOutEmptyCardPayload,
          );
        } on Object {
          outcome = OhosFormIpcOutcome.failedRetryable;
        }
        if (outcome == OhosFormIpcOutcome.succeeded ||
            outcome == OhosFormIpcOutcome.formNotExist16501001) {
          remainingPending.remove(formId);
        }
      }
      meta = meta.copyWith(pendingFormIds: remainingPending);
      await _driver.writePendingSnapshotMeta(meta);
    } finally {
      await _driver.releaseFlock();
    }

    // 第 5 步（三重回读唯一解墓碑门禁）
    final Map<String, Object?> legacyReadback =
        await _driver.readLegacy23Preferences();
    final bool legacy23AllEmpty = kLegacyOhosWidget23Keys.every(
      (String k) => legacyReadback[k] == null,
    );

    final Map<String, int> rdbCounts =
        await _driver.readRdbThreeTableBusinessRowCounts();
    final bool rdbThreeTablesEmpty = kOhosRdbV3TableNames.every(
      (String table) => (rdbCounts[table] ?? 0) == 0,
    );

    final OhosPendingSnapshotMeta postMeta =
        await _driver.readPendingSnapshotMeta();
    final bool rdbTombstoneActive = postMeta.clearedTombstone;
    final bool allSnapshotCardsFlushed =
        postMeta.snapshotCaptured && postMeta.pendingFormIds.isEmpty;

    if (legacy23AllEmpty &&
        rdbThreeTablesEmpty &&
        rdbTombstoneActive &&
        allSnapshotCardsFlushed) {
      final OhosPendingSnapshotMeta cleanMeta = postMeta.copyWith(
        snapshotCaptured: false,
        pendingFormIds: const <String>[],
      );
      await _driver.writePendingSnapshotMeta(cleanMeta);
      await _driver.writeClearRequired(false);
      final bool clearedReadback = await _driver.readClearRequired();
      if (clearedReadback) {
        throw StateError('鸿蒙卡片三重回读通过后解除 clearRequired=false 回读失败');
      }
      _wipeConfirmedAuditLog.add(
        '$kOhosWidgetWipeConfirmedTag:gen=${postMeta.widgetGeneration}',
      );
      onAuditEvent?.call(kOhosWidgetWipeConfirmedTag);
      return const OhosPurgeResult(
        confirmedCleared: true,
        clearRequired: false,
        snapshotCaptured: false,
        pendingFormIdsSnapshot: <String>[],
        legacy23AllEmpty: true,
        rdbThreeTablesEmpty: true,
        wipeConfirmedLogged: true,
      );
    }

    // 未同时满足三重回读：严格保持 clearRequired = true 与剩余 pendingFormIdsSnapshot 不丢！
    return OhosPurgeResult(
      confirmedCleared: false,
      clearRequired: true,
      snapshotCaptured: postMeta.snapshotCaptured,
      pendingFormIdsSnapshot: postMeta.pendingFormIds,
      legacy23AllEmpty: legacy23AllEmpty,
      rdbThreeTablesEmpty: rdbThreeTablesEmpty,
    );
  }

  /// 按 `+200ms / +1s` 阶梯或自定义等待器执行幂等补偿清理（直至三重回读达成或本轮退避耗尽）。
  Future<OhosPurgeResult> runCompensationWithBackoff({
    List<Duration> backoffs = defaultRetryBackoffs,
    Future<void> Function(Duration delay)? delayFn,
  }) async {
    if (!isOhosPlatform) {
      return OhosPurgeResult.skippedNonOhos;
    }
    OhosPurgeResult result = await purgeLegacyAndEnsureEmpty();
    if (result.confirmedCleared) {
      return result;
    }
    final Future<void> Function(Duration) waitFn =
        delayFn ?? Future<void>.delayed;
    for (final Duration delay in backoffs) {
      await waitFn(delay);
      result = await purgeLegacyAndEnsureEmpty();
      if (result.confirmedCleared) {
        return result;
      }
    }
    return result;
  }

  /// 场景 A：主进程推送最新预脱敏财务快照（若 `clearRequired == true`，立即拒绝写入并自动转入场景 C 补偿清扫）。
  Future<OhosSnapshotPushResult> pushDesensitizedSnapshot(
    Map<String, Object?> desensitizedPayload,
  ) async {
    if (!isOhosPlatform) {
      return const OhosSnapshotPushResult(
        status: OhosSnapshotPushStatus.skippedNonOhos,
        dirtyPendingForegroundRetry: false,
      );
    }

    if (await _driver.readClearRequired()) {
      _dirtySnapshotPendingForegroundRetry = true;
      _lastQueuedDirtyPayload = Map<String, Object?>.of(desensitizedPayload);
      final OhosPurgeResult comp = await purgeLegacyAndEnsureEmpty();
      return OhosSnapshotPushResult(
        status: OhosSnapshotPushStatus.blockedByClearRequiredTombstone,
        dirtyPendingForegroundRetry: true,
        triggeredCompensationResult: comp,
      );
    }

    final bool lockAcquired = await _driver.tryAcquireFlock();
    if (!lockAcquired) {
      _dirtySnapshotPendingForegroundRetry = true;
      _lastQueuedDirtyPayload = Map<String, Object?>.of(desensitizedPayload);
      return const OhosSnapshotPushResult(
        status: OhosSnapshotPushStatus.skippedLockTimeoutDirtyMarked,
        dirtyPendingForegroundRetry: true,
      );
    }

    bool anyIpcFailed = false;
    try {
      final OhosPendingSnapshotMeta meta =
          await _driver.readPendingSnapshotMeta();
      final int nextGen = meta.widgetGeneration + 1;
      await _driver.writeDesensitizedSnapshot(
        widgetGeneration: nextGen,
        desensitizedPayload: desensitizedPayload,
      );
      await _driver.writePendingSnapshotMeta(
        meta.copyWith(
          widgetGeneration: nextGen,
          clearedTombstone: false,
        ),
      );
      final List<String> activeForms = await _driver.queryHostActiveFormIds();
      for (final String formId in activeForms) {
        try {
          final OhosFormIpcOutcome outcome = await _driver.updateForm(
            formId: formId,
            payload: desensitizedPayload,
          );
          if (outcome == OhosFormIpcOutcome.failedRetryable) {
            anyIpcFailed = true;
          }
        } on Object {
          anyIpcFailed = true;
        }
      }
    } finally {
      await _driver.releaseFlock();
    }

    _dirtySnapshotPendingForegroundRetry = anyIpcFailed;
    _lastQueuedDirtyPayload =
        anyIpcFailed ? Map<String, Object?>.of(desensitizedPayload) : null;
    return OhosSnapshotPushResult(
      status: anyIpcFailed
          ? OhosSnapshotPushStatus.partialIpcFailureDirtyMarked
          : OhosSnapshotPushStatus.pushedAllForms,
      dirtyPendingForegroundRetry: anyIpcFailed,
    );
  }

  /// 场景 B：`EntryFormAbility` 独立进程渲染与翻月/翻年/切报销单游标交互状态机（对齐图 7F 场景 B）：
  /// 1. 首步读取原子墓碑 `clearRequired` 与 `widget_meta_v3.clearedTombstone`：任一为 `true` 立即无条件刷新并返回 `loggedOutEmptyCardPayload`；
  /// 2. 尝试在 `1.5s` 内获取跨进程 `flock`：若超时，立即降级返回 `loggedOutEmptyCardPayload`（零阻塞）；
  /// 3. 获锁后**仅更新 `widget_cursors_v3`**（严禁篡改 `widget_snapshot_v3`），结合现有脱敏快照调用 `updateForm` 后释放锁。
  Future<OhosFormExtensionRenderResult> handleFormExtensionRenderOrEvent({
    required String formId,
    String formName = 'income_expense_calendar_card',
    String? navigationKind,
    int delta = 0,
  }) async {
    final String cleanFormId = formId.trim();
    final bool clearReq = await _driver.readClearRequired();
    final OhosPendingSnapshotMeta meta =
        await _driver.readPendingSnapshotMeta();
    if (clearReq || meta.clearedTombstone) {
      try {
        await _driver.updateForm(
          formId: cleanFormId,
          payload: loggedOutEmptyCardPayload,
        );
      } on Object {
        // 墓碑态即使 IPC 暂态异常亦返回脱敏空卡绑定
      }
      return OhosFormExtensionRenderResult(
        formId: cleanFormId,
        renderedPayload: loggedOutEmptyCardPayload,
        renderedEmptyTombstoneCard: true,
        lockTimedOutDegraded: false,
      );
    }

    final bool lockAcquired = await _driver.tryAcquireFlock();
    if (!lockAcquired) {
      try {
        await _driver.updateForm(
          formId: cleanFormId,
          payload: loggedOutEmptyCardPayload,
        );
      } on Object {
        // 锁超时降级
      }
      return OhosFormExtensionRenderResult(
        formId: cleanFormId,
        renderedPayload: loggedOutEmptyCardPayload,
        renderedEmptyTombstoneCard: true,
        lockTimedOutDegraded: true,
      );
    }

    try {
      // 二次复核锁内墓碑（防获锁瞬间主进程刚置墓碑）
      final bool clearReqUnderLock = await _driver.readClearRequired();
      final OhosPendingSnapshotMeta metaUnderLock =
          await _driver.readPendingSnapshotMeta();
      if (clearReqUnderLock || metaUnderLock.clearedTombstone) {
        await _driver.updateForm(
          formId: cleanFormId,
          payload: loggedOutEmptyCardPayload,
        );
        return OhosFormExtensionRenderResult(
          formId: cleanFormId,
          renderedPayload: loggedOutEmptyCardPayload,
          renderedEmptyTombstoneCard: true,
          lockTimedOutDegraded: false,
        );
      }

      final Map<String, Object?>? snapshot =
          await _driver.readDesensitizedSnapshot();
      if (snapshot == null || snapshot.isEmpty) {
        await _driver.updateForm(
          formId: cleanFormId,
          payload: loggedOutEmptyCardPayload,
        );
        return OhosFormExtensionRenderResult(
          formId: cleanFormId,
          renderedPayload: loggedOutEmptyCardPayload,
          renderedEmptyTombstoneCard: true,
          lockTimedOutDegraded: false,
        );
      }

      final Map<String, OhosWidgetCursorRecord> cursors =
          await _driver.readWidgetCursors();
      OhosWidgetCursorRecord cursor = cursors[cleanFormId] ??
          OhosWidgetCursorRecord(
            formId: cleanFormId,
            formName: formName,
            calendarYear: (snapshot['calendarYear'] as num?)?.toInt() ?? 2026,
            calendarMonth: (snapshot['calendarMonth'] as num?)?.toInt() ?? 12,
            yearViewYear: (snapshot['yearViewYear'] as num?)?.toInt() ?? 2026,
            selectedOrderId:
                (snapshot['defaultOrderId'] as num?)?.toInt() ?? 0,
          );

      if (navigationKind == 'month' && delta != 0) {
        cursor = cursor.shiftMonth(delta);
      } else if (navigationKind == 'year' && delta != 0) {
        cursor = cursor.shiftYear(delta);
      } else if (navigationKind == 'order' && delta != 0) {
        final List<int> orderIds =
            _extractOrderIdsFromPacked(snapshot['ordersPacked']?.toString());
        if (orderIds.isNotEmpty) {
          final int curIdx = orderIds.indexOf(cursor.selectedOrderId);
          final int baseIdx = curIdx >= 0 ? curIdx : 0;
          int nextIdx = (baseIdx + delta) % orderIds.length;
          if (nextIdx < 0) {
            nextIdx += orderIds.length;
          }
          cursor = cursor.copyWith(selectedOrderId: orderIds[nextIdx]);
        }
      }

      // 严格仅写 widget_cursors_v3，绝不修改 widget_snapshot_v3！
      await _driver.upsertWidgetCursorOnly(cursor);

      final bool hide = snapshot['hideAmounts'] == true;
      final Map<String, Object?> boundViewPayload = <String, Object?>{
        ...snapshot,
        'cursorFormId': cursor.formId,
        'calendarYear': cursor.calendarYear,
        'calendarMonth': cursor.calendarMonth,
        'monthTitle': '${cursor.calendarYear}年${cursor.calendarMonth}月',
        'yearViewYear': cursor.yearViewYear,
        'yearTitle': '${cursor.yearViewYear}年',
        'selectedOrderId': cursor.selectedOrderId,
        if (hide) ...<String, Object?>{
          'monthIncomeText': '¥ ••••',
          'monthExpenseText': '¥ ••••',
          'yearIncomeText': '¥ ••••',
          'yearExpenseText': '¥ ••••',
          'netAssetsText': '¥ ••••',
        },
      };

      await _driver.updateForm(
        formId: cleanFormId,
        payload: boundViewPayload,
      );
      return OhosFormExtensionRenderResult(
        formId: cleanFormId,
        renderedPayload: boundViewPayload,
        renderedEmptyTombstoneCard: false,
        lockTimedOutDegraded: false,
        updatedCursor: cursor,
      );
    } finally {
      await _driver.releaseFlock();
    }
  }

  /// 切回前台（`AppLifecycleState.resumed`）生命周期补偿钩子：
  /// 若存在 `clearRequired == true` 墓碑则优先执行场景 C 幂等补偿清扫；
  /// 若墓碑已清零且存在上次锁超时/IPC 部分失败暂存的脱敏快照，则自动补推。
  Future<OhosPurgeResult?> onForegroundCompensate() async {
    if (!isOhosPlatform) {
      return null;
    }
    if (await _driver.readClearRequired()) {
      return await purgeLegacyAndEnsureEmpty();
    }
    if (_dirtySnapshotPendingForegroundRetry &&
        _lastQueuedDirtyPayload != null) {
      await pushDesensitizedSnapshot(_lastQueuedDirtyPayload!);
    }
    return null;
  }

  static List<int> _extractOrderIdsFromPacked(String? rawPacked) {
    if (rawPacked == null || rawPacked.trim().isEmpty) {
      return const <int>[];
    }
    final List<int> out = <int>[];
    for (final String seg in rawPacked.split(';')) {
      final String clean = seg.trim();
      if (clean.isEmpty) {
        continue;
      }
      final int pipe = clean.indexOf('|');
      final String idStr = pipe > 0 ? clean.substring(0, pipe) : clean;
      final int? id = int.tryParse(idStr.trim());
      if (id != null && id > 0 && !out.contains(id)) {
        out.add(id);
      }
    }
    return out;
  }

  /// 兼容旧版 `'["1001","1002"]'` JSON 数组、`'1001,1002'` 逗号分隔串或 `List` 提取卡片 ID。
  static List<String> parseLegacyFormIds(Object? rawValue) {
    if (rawValue == null) {
      return const <String>[];
    }
    if (rawValue is Iterable) {
      return rawValue
          .map((Object? e) => e?.toString().trim() ?? '')
          .where((String s) => s.isNotEmpty)
          .toList(growable: false);
    }
    final String text = rawValue.toString().trim();
    if (text.isEmpty) {
      return const <String>[];
    }
    if (text.startsWith('[')) {
      try {
        final Object? decoded = jsonDecode(text);
        if (decoded is List) {
          return decoded
              .map((Object? e) => e?.toString().trim() ?? '')
              .where((String s) => s.isNotEmpty)
              .toList(growable: false);
        }
      } on FormatException {
        // 回退至下方分隔符解析
      }
    }
    return text
        .split(RegExp(r'[,\s;]+'))
        .map((String s) => s.trim())
        .where((String s) => s.isNotEmpty)
        .toList(growable: false);
  }
}

/// 鸿蒙旧版 23 键明文卡片与 `EL2 RdbStore` 墓碑清扫协调器（对齐《卷 B-02 §6.3 View 6.4》与图 7F）。
class LegacyOhosWidgetSnapshotPurger {
  const LegacyOhosWidgetSnapshotPurger({
    required this.bridge,
  });

  final OhosDesktopSnapshotBridge bridge;

  Future<OhosPurgeResult> purgeAllAndVerifyZeroResidual({
    List<Duration> retryBackoffs = OhosDesktopSnapshotBridge.defaultRetryBackoffs,
    Future<void> Function(Duration delay)? delayFn,
  }) {
    return bridge.runCompensationWithBackoff(
      backoffs: retryBackoffs,
      delayFn: delayFn,
    );
  }
}

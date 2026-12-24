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

/// 鸿蒙桌面卡片墓碑与删前待刷卡片持久化元数据快照。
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

  @override
  List<Object?> get props => <Object?>[
        confirmedCleared,
        clearRequired,
        snapshotCaptured,
        pendingFormIdsSnapshot,
        lockTimedOut,
        legacy23AllEmpty,
        rdbThreeTablesEmpty,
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

  /// 返回 `widget_snapshot_v3 / widget_meta_v3 / widget_cursors_v3` 中残留的业务快照记录条数。
  Future<Map<String, int>> readRdbThreeTableBusinessRowCounts();

  Future<void> deleteLegacy23Preferences();

  Future<void> writeDesensitizedSnapshot({
    required int widgetGeneration,
    required Map<String, Object?> desensitizedPayload,
  });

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

/// 支持全故障注入（`flock` 超时、逐卡 `16501001`/IPC 失败、按步 `SIGKILL`）的内存版鸿蒙桌面卡片驱动。
class InMemoryOhosWidgetNativeDriver implements OhosWidgetNativeDriver {
  InMemoryOhosWidgetNativeDriver({
    Map<String, Object?>? initialLegacy23Prefs,
    List<String>? hostActiveFormIds,
    Map<String, int>? initialRdbRowCounts,
    this.onAfterMutation,
  })  : _legacyPrefs = Map<String, Object?>.of(
          initialLegacy23Prefs ?? const <String, Object?>{},
        ),
        _hostActiveFormIds = List<String>.of(
          hostActiveFormIds ?? const <String>[],
        ),
        _rdbBusinessRowCounts = Map<String, int>.of(
          initialRdbRowCounts ??
              const <String, int>{
                'widget_snapshot_v3': 1,
                'widget_meta_v3': 1,
                'widget_cursors_v3': 1,
              },
        );

  final Map<String, Object?> _legacyPrefs;
  final List<String> _hostActiveFormIds;
  final Map<String, int> _rdbBusinessRowCounts;

  bool _clearRequired = false;
  bool _flockHeld = false;
  OhosPendingSnapshotMeta _meta = const OhosPendingSnapshotMeta();
  Map<String, Object?>? _latestDesensitizedSnapshot;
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
  Map<String, Object?> get rawLegacyPrefs => _legacyPrefs;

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
    _rdbBusinessRowCounts['widget_snapshot_v3'] = 1;
    _rdbBusinessRowCounts['widget_meta_v3'] = 1;
    _meta = _meta.copyWith(
      widgetGeneration: widgetGeneration,
      clearedTombstone: false,
    );
    onAfterMutation?.call('ohos.writeDesensitizedSnapshot:$widgetGeneration');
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
    }
    return outcome;
  }
}

/// 鸿蒙桌面卡片图 7F 唯一权威崩溃安全墓碑桥（严格对齐《卷 C-01 §1.4.1 #5、§1.4.1.1 #2 与 §7.6 UML 图 7F》）。
///
/// 【工程约束 / 防误报】
/// 1. 在请求 `1.5s` `flock` **之前**必须先原子持久化并回读确认 `clearRequired = true` 墓碑；
/// 2. 在物理删除 `'fortuneboot_desktop_widget'` 23 键**之前**，必须先将旧 `formIds` 合并宿主在册卡片 ID 持久化入
///    `pendingFormIdsSnapshot`（`snapshotCaptured = true`）；重入时若 `snapshotCaptured == true` 必须直接复用已存快照，
///    绝不允许用删后读到的空 `formIds` 覆盖原快照导致跳过 `updateForm` IPC；
/// 3. 唯有「23 键回读全空 + RdbStore 三表业务快照全空 + `snapshotCaptured == true` 且剩余待刷 `pendingFormIdsSnapshot` 为空」
///    三重回读同时通过，才允许把 `clearRequired` 置为 `false`！
class OhosDesktopSnapshotBridge {
  OhosDesktopSnapshotBridge({
    OhosWidgetNativeDriver? driver,
    bool? isOhosPlatformOverride,
  })  : _driver = driver ?? const MethodChannelOhosWidgetNativeDriver(),
        _isOhosPlatformOverride = isOhosPlatformOverride;

  static const Map<String, Object?> loggedOutEmptyCardPayload =
      <String, Object?>{
    'state': 'loggedOutEmptyCard',
    'clearedTombstone': true,
    'hideAmounts': true,
    'subtitle': '未登录 · 点击打开好记完成安全验证',
    'monthIncomeText': '¥ ••••',
    'monthExpenseText': '¥ ••••',
    'netAssetsText': '¥ ••••',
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

  bool _dirtySnapshotPendingForegroundRetry = false;

  bool get isOhosPlatform =>
      _isOhosPlatformOverride ??
      (!kIsWeb && Platform.operatingSystem == 'ohos');

  bool get hasDirtySnapshotPendingRetry => _dirtySnapshotPendingForegroundRetry;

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

    // 第 1 步：获锁前先立墓碑并立即回读确认！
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
      // 第 2 步：在物理删除 23 键之前，先采集并持久化待刷卡片不可变快照！
      OhosPendingSnapshotMeta meta = await _driver.readPendingSnapshotMeta();
      if (!meta.snapshotCaptured) {
        final Map<String, Object?> rawLegacy =
            await _driver.readLegacy23Preferences();
        final List<String> legacyFormIds =
            parseLegacyFormIds(rawLegacy['formIds']);
        final List<String> hostFormIds =
            await _driver.queryHostActiveFormIds();
        final List<String> mergedUniqueIds = <String>[];
        final Set<String> seen = <String>{};
        for (final String id in <String>[...legacyFormIds, ...hostFormIds]) {
          final String trimmed = id.trim();
          if (trimmed.isNotEmpty && seen.add(trimmed)) {
            mergedUniqueIds.add(trimmed);
          }
        }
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

      // 第 3 步：递增代数、置位 clearedTombstone、清空 EL2 RdbStore 三表并物理删除 23 键明文库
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

      // 第 4 步：按删前固化的 pendingFormIdsSnapshot 逐卡发送脱敏空卡 updateForm IPC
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

    // 第 5 步：锁释放后执行三重回读终态门禁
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
    final bool allSnapshotCardsFlushed =
        postMeta.snapshotCaptured && postMeta.pendingFormIds.isEmpty;

    if (legacy23AllEmpty && rdbThreeTablesEmpty && allSnapshotCardsFlushed) {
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
      return OhosPurgeResult.skippedNonOhos;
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

  /// 场景 A：主端推送最新脱敏快照（若 `clearRequired == true`，立即拒绝推送并转入场景 C 补偿清扫）。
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
    return OhosSnapshotPushResult(
      status: anyIpcFailed
          ? OhosSnapshotPushStatus.partialIpcFailureDirtyMarked
          : OhosSnapshotPushStatus.pushedAllForms,
      dirtyPendingForegroundRetry: anyIpcFailed,
    );
  }

  /// 切回前台生命周期补偿钩子：若存在 `clearRequired` 墓碑优先执行场景 C 补偿清扫。
  Future<OhosPurgeResult?> onForegroundCompensate() async {
    if (!isOhosPlatform) {
      return null;
    }
    if (await _driver.readClearRequired()) {
      return await purgeLegacyAndEnsureEmpty();
    }
    return null;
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

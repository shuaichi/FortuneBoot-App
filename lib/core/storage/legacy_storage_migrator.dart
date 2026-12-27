import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/platform/ohos_desktop_snapshot_bridge.dart';
import 'package:fortuneboot/core/platform/secure_vault_port.dart';
import 'package:fortuneboot/core/security/app_lock_verifier_format.dart';
import 'package:fortuneboot/core/storage/app_lock_migration_gate.dart';
import 'package:fortuneboot/core/storage/legacy_storage_keys.dart';
import 'package:meta/meta.dart';

/// 模拟第 K 次底层存储落盘后立即遭遇系统 `SIGKILL` 进程强杀的测试异常。
class SimulatedSigkillCrash implements Exception {
  const SimulatedSigkillCrash({
    required this.writeSequenceNumber,
    required this.operationLabel,
  });

  final int writeSequenceNumber;
  final String operationLabel;

  @override
  String toString() =>
      'SimulatedSigkillCrash(write #$writeSequenceNumber @ $operationLabel)';
}

/// 跨存储（`SecureVault` + `SharedPreferences` + `OhosWidgetDriver`）统一写断点故障注入控制器。
class MigrationWriteFaultController {
  MigrationWriteFaultController({this.crashAtWriteCount});

  /// 若非空，在第 `crashAtWriteCount` 次底层写/删操作完成落盘后立即抛出 `SimulatedSigkillCrash`。
  int? crashAtWriteCount;
  int _observedWrites = 0;

  int get observedWrites => _observedWrites;

  void resetCounter({int? nextCrashAtWriteCount}) {
    _observedWrites = 0;
    crashAtWriteCount = nextCrashAtWriteCount;
  }

  void recordMutation(String label) {
    _observedWrites++;
    if (crashAtWriteCount != null && _observedWrites == crashAtWriteCount) {
      throw SimulatedSigkillCrash(
        writeSequenceNumber: _observedWrites,
        operationLabel: label,
      );
    }
  }
}

/// 轻量级键值偏好读写抽象驱动（L4B 零平台耦合，`L1` 绑定真实 `SharedPreferences`）。
abstract interface class LegacyPreferencesDriver {
  Future<Object?> readRaw(String key);

  Future<String?> readString(String key);

  Future<int?> readInt(String key);

  Future<bool?> readBool(String key);

  Future<void> writeString(String key, String value);

  Future<void> writeInt(String key, int value);

  Future<void> writeBool(String key, bool value);

  Future<void> remove(String key);

  Future<bool> containsKey(String key);
}

/// 支持类型混存模拟与写断点 `SIGKILL` 故障注入的内存版 `LegacyPreferencesDriver`。
class InMemoryLegacyPreferencesDriver implements LegacyPreferencesDriver {
  InMemoryLegacyPreferencesDriver({
    Map<String, Object?>? initialValues,
    this.onAfterMutation,
  }) : _values = Map<String, Object?>.of(
          initialValues ?? const <String, Object?>{},
        );

  final Map<String, Object?> _values;
  void Function(String key, Object? value)? onAfterMutation;

  @visibleForTesting
  Map<String, Object?> get rawMap => _values;

  @override
  Future<Object?> readRaw(String key) async => _values[key];

  @override
  Future<String?> readString(String key) async {
    final Object? v = _values[key];
    return v is String ? v : null;
  }

  @override
  Future<int?> readInt(String key) async {
    final Object? v = _values[key];
    return v is int ? v : null;
  }

  @override
  Future<bool?> readBool(String key) async {
    final Object? v = _values[key];
    return v is bool ? v : null;
  }

  @override
  Future<void> writeString(String key, String value) async {
    _values[key] = value;
    onAfterMutation?.call(key, value);
  }

  @override
  Future<void> writeInt(String key, int value) async {
    _values[key] = value;
    onAfterMutation?.call(key, value);
  }

  @override
  Future<void> writeBool(String key, bool value) async {
    _values[key] = value;
    onAfterMutation?.call(key, value);
  }

  @override
  Future<void> remove(String key) async {
    _values.remove(key);
    onAfterMutation?.call(key, null);
  }

  @override
  Future<bool> containsKey(String key) async => _values.containsKey(key);
}

/// 五阶段崩溃安全迁移进度枚举（严格对齐《卷 C-01 §1.4.1.1》）。
enum MigrationStage {
  notStarted('NOT_STARTED', 0),
  stage1OhosPurged('STAGE1_OHOS_PURGED', 1),
  stage2AppLockVerified('STAGE2_APPLOCK_VERIFIED', 2),
  stage3PrefsConverged('STAGE3_PREFS_CONVERGED', 3),
  stage4SessionStaged('STAGE4_SESSION_STAGED', 4),
  completed('COMPLETED', 5);

  const MigrationStage(this.wireCode, this.orderIndex);

  final String wireCode;
  final int orderIndex;

  bool isAtLeast(MigrationStage target) => orderIndex >= target.orderIndex;

  static MigrationStage fromWireCode(String? raw) {
    for (final MigrationStage item in values) {
      if (item.wireCode == raw) {
        return item;
      }
    }
    return MigrationStage.notStarted;
  }
}

/// 持久化于 `fortune.v3.migration.journal_v1` 的五阶段迁移状态日志模型。
@immutable
class MigrationJournalV1 extends Equatable {
  const MigrationJournalV1({
    this.schemaVersion = currentSchemaVersion,
    this.stage = MigrationStage.notStarted,
    this.formIdsSnapshotCaptured = false,
    this.pendingFormIdsSnapshot = const <String>[],
    this.ohosCompensationPending = false,
    this.stageReadbackDigests = const <String, String>{},
    this.archivedLegacyColors = const <String, String?>{},
    this.archivedCorruptedLayouts = const <String, String>{},
    this.corruptedLockRecoveryRequired = false,
    this.corruptedLockReason,
  });

  factory MigrationJournalV1.fromJsonString(String rawJson) {
    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! Map) {
      return const MigrationJournalV1();
    }
    final Map<String, Object?> map = decoded.map(
      (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
    );
    final Object? rawFormIds = map['pendingFormIdsSnapshot'];
    final Object? rawDigests = map['stageReadbackDigests'];
    final Object? rawColors = map['archivedLegacyColors'];
    final Object? rawCorruptedLayouts = map['archivedCorruptedLayouts'];

    return MigrationJournalV1(
      schemaVersion: (map['schemaVersion'] as num?)?.toInt() ??
          currentSchemaVersion,
      stage: MigrationStage.fromWireCode(map['stage']?.toString()),
      formIdsSnapshotCaptured: map['formIdsSnapshotCaptured'] == true,
      pendingFormIdsSnapshot: rawFormIds is Iterable
          ? rawFormIds.map((Object? e) => e.toString()).toList(growable: false)
          : const <String>[],
      ohosCompensationPending: map['ohosCompensationPending'] == true,
      stageReadbackDigests: rawDigests is Map
          ? rawDigests.map(
              (Object? k, Object? v) =>
                  MapEntry<String, String>(k.toString(), v?.toString() ?? ''),
            )
          : const <String, String>{},
      archivedLegacyColors: rawColors is Map
          ? rawColors.map(
              (Object? k, Object? v) =>
                  MapEntry<String, String?>(k.toString(), v?.toString()),
            )
          : const <String, String?>{},
      archivedCorruptedLayouts: rawCorruptedLayouts is Map
          ? rawCorruptedLayouts.map(
              (Object? k, Object? v) =>
                  MapEntry<String, String>(k.toString(), v?.toString() ?? ''),
            )
          : const <String, String>{},
      corruptedLockRecoveryRequired:
          map['corruptedLockRecoveryRequired'] == true,
      corruptedLockReason: map['corruptedLockReason']?.toString(),
    );
  }

  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final MigrationStage stage;
  final bool formIdsSnapshotCaptured;
  final List<String> pendingFormIdsSnapshot;
  final bool ohosCompensationPending;
  final Map<String, String> stageReadbackDigests;
  final Map<String, String?> archivedLegacyColors;
  final Map<String, String> archivedCorruptedLayouts;
  final bool corruptedLockRecoveryRequired;
  final String? corruptedLockReason;

  MigrationJournalV1 copyWith({
    MigrationStage? stage,
    bool? formIdsSnapshotCaptured,
    List<String>? pendingFormIdsSnapshot,
    bool? ohosCompensationPending,
    Map<String, String>? stageReadbackDigests,
    Map<String, String?>? archivedLegacyColors,
    Map<String, String>? archivedCorruptedLayouts,
    bool? corruptedLockRecoveryRequired,
    String? corruptedLockReason,
    bool clearCorruptedLockReason = false,
  }) {
    return MigrationJournalV1(
      schemaVersion: schemaVersion,
      stage: stage ?? this.stage,
      formIdsSnapshotCaptured:
          formIdsSnapshotCaptured ?? this.formIdsSnapshotCaptured,
      pendingFormIdsSnapshot:
          pendingFormIdsSnapshot ?? this.pendingFormIdsSnapshot,
      ohosCompensationPending:
          ohosCompensationPending ?? this.ohosCompensationPending,
      stageReadbackDigests: stageReadbackDigests ?? this.stageReadbackDigests,
      archivedLegacyColors: archivedLegacyColors ?? this.archivedLegacyColors,
      archivedCorruptedLayouts:
          archivedCorruptedLayouts ?? this.archivedCorruptedLayouts,
      corruptedLockRecoveryRequired:
          corruptedLockRecoveryRequired ?? this.corruptedLockRecoveryRequired,
      corruptedLockReason: clearCorruptedLockReason
          ? null
          : (corruptedLockReason ?? this.corruptedLockReason),
    );
  }

  String toJsonString() => jsonEncode(<String, Object?>{
        'schemaVersion': schemaVersion,
        'stage': stage.wireCode,
        'formIdsSnapshotCaptured': formIdsSnapshotCaptured,
        'pendingFormIdsSnapshot': pendingFormIdsSnapshot,
        'ohosCompensationPending': ohosCompensationPending,
        'stageReadbackDigests': stageReadbackDigests,
        'archivedLegacyColors': archivedLegacyColors,
        'archivedCorruptedLayouts': archivedCorruptedLayouts,
        'corruptedLockRecoveryRequired': corruptedLockRecoveryRequired,
        'corruptedLockReason': corruptedLockReason,
      });

  @override
  List<Object?> get props => <Object?>[
        schemaVersion,
        stage,
        formIdsSnapshotCaptured,
        pendingFormIdsSnapshot,
        ohosCompensationPending,
        stageReadbackDigests,
        archivedLegacyColors,
        archivedCorruptedLayouts,
        corruptedLockRecoveryRequired,
        corruptedLockReason,
      ];
}

/// 迁移后的服务器节点历史记录模型（`protocol == 'http'` 强制打标 `requiresHttpsUpgrade: true`）。
@immutable
class MigratedServerHistoryEntry extends Equatable {
  const MigratedServerHistoryEntry({
    required this.protocol,
    required this.host,
    required this.port,
    required this.requiresHttpsUpgrade,
  });

  factory MigratedServerHistoryEntry.fromJson(Map<String, Object?> json) {
    final String proto =
        (json['protocol']?.toString() ?? 'https').trim().toLowerCase();
    return MigratedServerHistoryEntry(
      protocol: proto,
      host: (json['host']?.toString() ?? '').trim(),
      port: (json['port']?.toString() ?? '').trim(),
      requiresHttpsUpgrade:
          json['requiresHttpsUpgrade'] == true || proto != 'https',
    );
  }

  final String protocol;
  final String host;
  final String port;
  final bool requiresHttpsUpgrade;

  String get identityKey => '$protocol|${host.toLowerCase()}|$port';

  String get suggestedHttpsOrigin {
    final String hostSegment = host.contains(':') && !host.startsWith('[')
        ? '[$host]'
        : host;
    return port.isEmpty
        ? 'https://$hostSegment'
        : 'https://$hostSegment:$port';
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'protocol': protocol,
        'host': host,
        'port': port,
        'requiresHttpsUpgrade': requiresHttpsUpgrade,
        'suggestedHttpsOrigin': suggestedHttpsOrigin,
      };

  @override
  List<Object?> get props =>
      <Object?>[protocol, host, port, requiresHttpsUpgrade];
}

/// 单次运行 `LegacyStorageMigrator.migrateIfNeeded()` 的完整结果摘要。
@immutable
class MigrationRunReport extends Equatable {
  const MigrationRunReport({
    required this.journal,
    required this.fastPathAlreadyCompleted,
    required this.ohosPurgeResult,
  });

  final MigrationJournalV1 journal;
  final bool fastPathAlreadyCompleted;
  final OhosPurgeResult ohosPurgeResult;

  @override
  List<Object?> get props => <Object?>[
        journal,
        fastPathAlreadyCompleted,
        ohosPurgeResult,
      ];
}

/// `fortune.v3.migration.journal_v1` 全量 53 键五阶段崩溃安全可重入迁移器
/// （严格对齐《卷 C-01 §1.4.1 & §1.4.1.1》及门禁 `G-M1-03`）。
class LegacyStorageMigrator {
  LegacyStorageMigrator({
    required LegacyPreferencesDriver preferencesDriver,
    required LegacyVerifierDriver legacyVerifierDriver,
    required SecureVaultPort secureVault,
    required OhosDesktopSnapshotBridge ohosSnapshotBridge,
    LegacyColorConvergenceResolver colorResolver =
        const LegacyColorConvergenceResolver(),
  })  : _prefs = preferencesDriver,
        _legacyVerifier = legacyVerifierDriver,
        _vault = secureVault,
        _ohosBridge = ohosSnapshotBridge,
        _colorResolver = colorResolver;

  static const int maxServerHistoryEntries = 12;

  static const Set<String> _validPreferredUnlockTokens = <String>{
    'face',
    'fingerprint',
    'biometric',
    'pin',
    'pattern',
  };

  static final RegExp _threeSegmentJwtRegex = RegExp(
    r'^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$',
  );

  final LegacyPreferencesDriver _prefs;
  final LegacyVerifierDriver _legacyVerifier;
  final SecureVaultPort _vault;
  final OhosDesktopSnapshotBridge _ohosBridge;
  final LegacyColorConvergenceResolver _colorResolver;

  /// 构建绑定当前迁移日志同步钩子的 `AppLockMigrationGateController`。
  AppLockMigrationGateController createAppLockGateController() {
    return AppLockMigrationGateController(
      vault: _vault,
      legacyVerifierDriver: _legacyVerifier,
      onOnlineResetClearedJournalHook: () async {
        final MigrationJournalV1 current = await readJournal();
        if (current.corruptedLockRecoveryRequired) {
          await _persistAndVerifyJournal(
            current.copyWith(
              corruptedLockRecoveryRequired: false,
              clearCorruptedLockReason: true,
            ),
          );
        }
      },
    );
  }

  /// 读取当前迁移状态日志（缺失或损坏时安全返回 `MigrationStage.notStarted`）。
  Future<MigrationJournalV1> readJournal() async {
    final String? raw = await _vault.read(
      namespace: VaultNamespace.migrationJournal,
      key: LegacyStorageKeys.v3MigrationJournalKey,
    );
    if (raw == null || raw.trim().isEmpty) {
      return const MigrationJournalV1();
    }
    try {
      return MigrationJournalV1.fromJsonString(raw);
    } on FormatException {
      return const MigrationJournalV1();
    }
  }

  /// 执行幂等可重入五阶段升级迁移：
  /// - 若 `stage == completed`：执行轻量残留 `SharedPreferences` 29 键补扫（修复阶段 5 封账后删源中途遭遇 `SIGKILL` 的残留），
  ///   并在鸿蒙 `clearRequired == true` 或 `ohosCompensationPending == true` 时自动执行后台卡片墓碑补偿；
  /// - 若 `stage != completed`：严格从最后一次回读确认阶段的下一阶段幂等续跑。
  Future<MigrationRunReport> migrateIfNeeded() async {
    MigrationJournalV1 journal = await readJournal();
    OhosPurgeResult latestOhosResult = OhosPurgeResult.skippedNonOhos;

    if (journal.stage == MigrationStage.completed) {
      await _sweepLegacySharedPreferences29Keys();
      if (_ohosBridge.isOhosPlatform &&
          (journal.ohosCompensationPending ||
              await _ohosBridge.isClearRequired())) {
        latestOhosResult = await _ohosBridge.purgeLegacyAndEnsureEmpty();
        final MigrationJournalV1 synced = journal.copyWith(
          ohosCompensationPending: !latestOhosResult.confirmedCleared,
          formIdsSnapshotCaptured: latestOhosResult.snapshotCaptured,
          pendingFormIdsSnapshot: latestOhosResult.pendingFormIdsSnapshot,
        );
        if (synced != journal) {
          journal = await _persistAndVerifyJournal(synced);
        }
      }
      return MigrationRunReport(
        journal: journal,
        fastPathAlreadyCompleted: true,
        ohosPurgeResult: latestOhosResult,
      );
    }

    // ── 阶段 1：23 键鸿蒙明文卡片墓碑清零 -> STAGE1_OHOS_PURGED ──
    if (!journal.stage.isAtLeast(MigrationStage.stage1OhosPurged)) {
      final (MigrationJournalV1 nextJournal, OhosPurgeResult ohosRes) =
          await _runStage1OhosPurge(journal);
      journal = nextJournal;
      latestOhosResult = ohosRes;
    } else if (_ohosBridge.isOhosPlatform &&
        (journal.ohosCompensationPending ||
            await _ohosBridge.isClearRequired())) {
      latestOhosResult = await _ohosBridge.purgeLegacyAndEnsureEmpty();
      journal = await _persistAndVerifyJournal(
        journal.copyWith(
          ohosCompensationPending: !latestOhosResult.confirmedCleared,
          formIdsSnapshotCaptured: latestOhosResult.snapshotCaptured,
          pendingFormIdsSnapshot: latestOhosResult.pendingFormIdsSnapshot,
        ),
      );
    }

    // ── 阶段 2：5 项应用锁键原子迁移与 32+64 小写 hex 强校 -> STAGE2_APPLOCK_VERIFIED ──
    if (!journal.stage.isAtLeast(MigrationStage.stage2AppLockVerified)) {
      journal = await _runStage2AppLockVerify(journal);
    }

    // ── 阶段 3：8 项常规布局 1:1 无损迁移 + 10 项色彩 9 角色 58 色收敛 -> STAGE3_PREFS_CONVERGED ──
    if (!journal.stage.isAtLeast(MigrationStage.stage3PrefsConverged)) {
      journal = await _runStage3PreferencesConverge(journal);
    }

    // ── 阶段 4：7 项会话、节点历史与 books_manage_last_tab 逐键迁移回读 -> STAGE4_SESSION_STAGED ──
    if (!journal.stage.isAtLeast(MigrationStage.stage4SessionStaged)) {
      journal = await _runStage4SessionAndEndpoints(journal);
    }

    // ── 阶段 5：复核阶段 1~4 回读 -> 先原子封账 COMPLETED -> 再按 29 键清单擦除 SharedPreferences 源键 ──
    if (!journal.stage.isAtLeast(MigrationStage.completed)) {
      journal = await _runStage5SealAndPurgeLegacySources(journal);
    }

    return MigrationRunReport(
      journal: journal,
      fastPathAlreadyCompleted: false,
      ohosPurgeResult: latestOhosResult,
    );
  }

  Future<(MigrationJournalV1, OhosPurgeResult)> _runStage1OhosPurge(
    MigrationJournalV1 journal,
  ) async {
    if (!_ohosBridge.isOhosPlatform) {
      final String digest = _computeSha256Hex(<String, String>{
        'platform': 'non_ohos',
        'clearRequired': 'false',
      });
      final MigrationJournalV1 updated = await _persistAndVerifyJournal(
        journal.copyWith(
          stage: MigrationStage.stage1OhosPurged,
          formIdsSnapshotCaptured: false,
          pendingFormIdsSnapshot: const <String>[],
          ohosCompensationPending: false,
          stageReadbackDigests: <String, String>{
            ...journal.stageReadbackDigests,
            MigrationStage.stage1OhosPurged.wireCode: digest,
          },
        ),
      );
      return (updated, OhosPurgeResult.skippedNonOhos);
    }

    final OhosPurgeResult purgeResult =
        await _ohosBridge.purgeLegacyAndEnsureEmpty();
    final bool tombstoneReadback = await _ohosBridge.isClearRequired();
    if (purgeResult.confirmedCleared && tombstoneReadback) {
      throw StateError('阶段 1 鸿蒙卡片三重回读宣称已清零，但 clearRequired 回读仍为 true');
    }
    if (!purgeResult.confirmedCleared && !tombstoneReadback) {
      throw StateError('阶段 1 鸿蒙卡片未完成三重回读，但 clearRequired 墓碑意外丢失');
    }

    final String digest = _computeSha256Hex(<String, String>{
      'confirmedCleared': '${purgeResult.confirmedCleared}',
      'clearRequired': '$tombstoneReadback',
      'pendingFormIds': purgeResult.pendingFormIdsSnapshot.join(','),
    });

    // 若 IPC 暂时部分失败或 flock 超时，clearRequired 墓碑已 100% 锁定卡片脱敏空态；
    // 持久化 pendingFormIdsSnapshot 与 ohosCompensationPending=true 后允许主端继续进入阶段 2 应用锁验证防主 App 裸奔。
    final MigrationJournalV1 updated = await _persistAndVerifyJournal(
      journal.copyWith(
        stage: MigrationStage.stage1OhosPurged,
        formIdsSnapshotCaptured: purgeResult.snapshotCaptured,
        pendingFormIdsSnapshot: purgeResult.pendingFormIdsSnapshot,
        ohosCompensationPending: !purgeResult.confirmedCleared,
        stageReadbackDigests: <String, String>{
          ...journal.stageReadbackDigests,
          MigrationStage.stage1OhosPurged.wireCode: digest,
        },
      ),
    );
    return (updated, purgeResult);
  }

  Future<MigrationJournalV1> _runStage2AppLockVerify(
    MigrationJournalV1 journal,
  ) async {
    final Object? rawEnabledObj =
        await _prefs.readRaw(LegacyStorageKeys.legacyAppLockEnabled);
    final bool legacyEnabled =
        rawEnabledObj == true || rawEnabledObj == 'true';

    if (!legacyEnabled) {
      final Map<String, String> disabledTargets = <String, String>{
        LegacyStorageKeys.v3AppLockEnabled: 'false',
        LegacyStorageKeys.v3AppLockCorruptedRecoveryRequired: 'false',
      };
      await _writeAndVerifyVaultBatch(
        namespace: VaultNamespace.appLockVerifier,
        entries: disabledTargets,
        keysToDelete: const <String>[
          LegacyStorageKeys.v3AppLockVerifier,
          LegacyStorageKeys.v3AppLockCorruptedReason,
        ],
      );
      final String digest = _computeSha256Hex(disabledTargets);
      return await _persistAndVerifyJournal(
        journal.copyWith(
          stage: MigrationStage.stage2AppLockVerified,
          corruptedLockRecoveryRequired: false,
          clearCorruptedLockReason: true,
          stageReadbackDigests: <String, String>{
            ...journal.stageReadbackDigests,
            MigrationStage.stage2AppLockVerified.wireCode: digest,
          },
        ),
      );
    }

    // 旧锁已开启：强校 method、biometric_enabled、preferred_unlock 与双源 verifier
    final String? rawMethod =
        await _prefs.readString(LegacyStorageKeys.legacyAppLockMethod);
    final LegacyLockMethod? expectedMethod = switch (rawMethod) {
      'pin' => LegacyLockMethod.pin,
      'pattern' => LegacyLockMethod.pattern,
      _ => null,
    };

    if (expectedMethod == null) {
      return await _isolateCorruptedAppLock(
        journal: journal,
        reason: '应用锁已开启但 method 缺失或非法: "$rawMethod"',
      );
    }

    final bool biometricEnabled =
        (await _prefs.readBool(
          LegacyStorageKeys.legacyAppLockBiometricEnabled,
        )) ??
        false;
    final String? rawPreferred =
        await _prefs.readString(LegacyStorageKeys.legacyAppLockPreferredUnlock);
    final String normalizedPreferred =
        (rawPreferred != null && _validPreferredUnlockTokens.contains(rawPreferred))
            ? rawPreferred
            : (biometricEnabled ? 'fingerprint' : expectedMethod.wirePrefix);

    String? rawVerifier;
    try {
      rawVerifier = await _legacyVerifier.readLegacyVerifier();
    } on Object catch (error) {
      return await _isolateCorruptedAppLock(
        journal: journal,
        reason: '读取旧安全容器 fortune.app_lock.verifier 抛出异常: $error',
      );
    }

    const AppLockVerifierFormat verifierFormat = AppLockVerifierFormat();
    final VerifierInspectionResult inspection = verifierFormat.inspect(
      rawVerifier: rawVerifier,
      expectedMethod: expectedMethod,
    );

    if (!inspection.isValid) {
      return await _isolateCorruptedAppLock(
        journal: journal,
        reason: inspection.failureReason ?? '未知 verifier 格式损坏',
      );
    }

    final Map<String, String> validTargets = <String, String>{
      LegacyStorageKeys.v3AppLockEnabled: 'true',
      LegacyStorageKeys.v3AppLockMethod: expectedMethod.wirePrefix,
      LegacyStorageKeys.v3AppLockBiometricEnabled: '$biometricEnabled',
      LegacyStorageKeys.v3AppLockPreferredUnlock: normalizedPreferred,
      LegacyStorageKeys.v3AppLockVerifier: rawVerifier!,
      LegacyStorageKeys.v3AppLockCorruptedRecoveryRequired: 'false',
    };

    await _writeAndVerifyVaultBatch(
      namespace: VaultNamespace.appLockVerifier,
      entries: validTargets,
      keysToDelete: const <String>[LegacyStorageKeys.v3AppLockCorruptedReason],
    );

    final String digest = _computeSha256Hex(validTargets);
    return await _persistAndVerifyJournal(
      journal.copyWith(
        stage: MigrationStage.stage2AppLockVerified,
        corruptedLockRecoveryRequired: false,
        clearCorruptedLockReason: true,
        stageReadbackDigests: <String, String>{
          ...journal.stageReadbackDigests,
          MigrationStage.stage2AppLockVerified.wireCode: digest,
        },
      ),
    );
  }

  Future<MigrationJournalV1> _isolateCorruptedAppLock({
    required MigrationJournalV1 journal,
    required String reason,
  }) async {
    final Map<String, String> isolationEntries = <String, String>{
      LegacyStorageKeys.v3AppLockEnabled: 'true',
      LegacyStorageKeys.v3AppLockCorruptedRecoveryRequired: 'true',
      LegacyStorageKeys.v3AppLockCorruptedReason: reason,
    };
    await _writeAndVerifyVaultBatch(
      namespace: VaultNamespace.appLockVerifier,
      entries: isolationEntries,
      keysToDelete: const <String>[LegacyStorageKeys.v3AppLockVerifier],
    );
    final String digest = _computeSha256Hex(isolationEntries);
    return await _persistAndVerifyJournal(
      journal.copyWith(
        stage: MigrationStage.stage2AppLockVerified,
        corruptedLockRecoveryRequired: true,
        corruptedLockReason: reason,
        stageReadbackDigests: <String, String>{
          ...journal.stageReadbackDigests,
          MigrationStage.stage2AppLockVerified.wireCode: digest,
        },
      ),
    );
  }

  Future<MigrationJournalV1> _runStage3PreferencesConverge(
    MigrationJournalV1 journal,
  ) async {
    // ── 分支 3A：8 项常规与卡片布局键 1:1 无损迁移 ──
    final int rawMonthStartDay =
        (await _prefs.readInt(LegacyStorageKeys.legacyBillingMonthStartDay)) ??
        1;
    final int clampedMonthStartDay = rawMonthStartDay.clamp(1, 31);

    final bool copyUsesCurrentTime =
        (await _prefs.readBool(
          LegacyStorageKeys.legacyBillingCopyUsesCurrentTime,
        )) ??
        true;

    final String? rawThemeMode =
        await _prefs.readString(LegacyStorageKeys.legacyThemeMode);
    final String normalizedThemeMode = switch (rawThemeMode) {
      'light' || 'dark' || 'system' => rawThemeMode!,
      _ => 'system',
    };

    final String? rawLocale =
        await _prefs.readString(LegacyStorageKeys.legacyLocaleCode);
    final String normalizedLocale = _normalizeLocaleCode(rawLocale);

    final bool hideAmounts =
        (await _prefs.readBool(
          LegacyStorageKeys.legacyDashboardHideAmounts,
        )) ??
        false;

    final bool allowScreenCapture =
        (await _prefs.readBool(
          LegacyStorageKeys.legacyAllowScreenCapture,
        )) ??
        false;

    final Map<String, String> corruptedLayouts =
        Map<String, String>.of(journal.archivedCorruptedLayouts);

    final String? rawDashboardLayout =
        await _prefs.readString(LegacyStorageKeys.legacyDashboardLayout);
    final (String normalizedDashboardJson, bool dashboardWasCorrupted) =
        _normalizeCardLayoutJson(
      rawJson: rawDashboardLayout,
      knownCardIds: LegacyStorageKeys.defaultDashboard7CardIds,
      defaultHiddenWhenUnconfigured: const <String>{'quickAdd'},
    );
    if (dashboardWasCorrupted && rawDashboardLayout != null) {
      corruptedLayouts[LegacyStorageKeys.legacyDashboardLayout] =
          rawDashboardLayout;
    }

    final String? rawStatsLayout =
        await _prefs.readString(LegacyStorageKeys.legacyStatsLayout);
    final (String normalizedStatsJson, bool statsWasCorrupted) =
        _normalizeCardLayoutJson(
      rawJson: rawStatsLayout,
      knownCardIds: LegacyStorageKeys.defaultStats9CardIds,
      defaultHiddenWhenUnconfigured: const <String>{},
    );
    if (statsWasCorrupted && rawStatsLayout != null) {
      corruptedLayouts[LegacyStorageKeys.legacyStatsLayout] = rawStatsLayout;
    }

    // ── 分支 3B：10 项 financeColors.* 只读归档与确定性 Mode A~D 收敛 ──
    final Map<String, String?> archivedColors = <String, String?>{};
    for (final String colorKey in LegacyStorageKeys.domain4FinanceColors10Keys) {
      final Object? rawVal = await _prefs.readRaw(colorKey);
      archivedColors[colorKey] = rawVal?.toString();
    }

    final ConvergedFinanceColorMode convergedMode = _colorResolver.converge(
      rawPreset:
          await _prefs.readString(LegacyStorageKeys.legacyFinanceColorsPreset),
      rawIncomeArgb:
          await _prefs.readRaw(LegacyStorageKeys.legacyFinanceColorsIncome),
      rawExpenseArgb:
          await _prefs.readRaw(LegacyStorageKeys.legacyFinanceColorsExpense),
    );

    // 逐键写入 v3 规范化偏好并逐键回读核验
    await _prefs.writeInt(
      LegacyStorageKeys.v3BillingMonthStartDay,
      clampedMonthStartDay,
    );
    await _prefs.writeBool(
      LegacyStorageKeys.v3BillingCopyUsesCurrentTime,
      copyUsesCurrentTime,
    );
    await _prefs.writeString(
      LegacyStorageKeys.v3ThemeMode,
      normalizedThemeMode,
    );
    await _prefs.writeString(
      LegacyStorageKeys.v3LocaleCode,
      normalizedLocale,
    );
    await _prefs.writeBool(
      LegacyStorageKeys.v3DashboardHideAmounts,
      hideAmounts,
    );
    await _prefs.writeString(
      LegacyStorageKeys.v3DashboardLayout,
      normalizedDashboardJson,
    );
    await _prefs.writeString(
      LegacyStorageKeys.v3StatsLayout,
      normalizedStatsJson,
    );
    await _prefs.writeBool(
      LegacyStorageKeys.v3AllowScreenCapture,
      allowScreenCapture,
    );
    await _prefs.writeString(
      LegacyStorageKeys.v3ColorMode,
      convergedMode.storageKey,
    );

    // 逐键逐值回读确认
    if (await _prefs.readInt(LegacyStorageKeys.v3BillingMonthStartDay) !=
            clampedMonthStartDay ||
        await _prefs.readBool(LegacyStorageKeys.v3BillingCopyUsesCurrentTime) !=
            copyUsesCurrentTime ||
        await _prefs.readString(LegacyStorageKeys.v3ThemeMode) !=
            normalizedThemeMode ||
        await _prefs.readString(LegacyStorageKeys.v3LocaleCode) !=
            normalizedLocale ||
        await _prefs.readBool(LegacyStorageKeys.v3DashboardHideAmounts) !=
            hideAmounts ||
        await _prefs.readString(LegacyStorageKeys.v3DashboardLayout) !=
            normalizedDashboardJson ||
        await _prefs.readString(LegacyStorageKeys.v3StatsLayout) !=
            normalizedStatsJson ||
        await _prefs.readBool(LegacyStorageKeys.v3AllowScreenCapture) !=
            allowScreenCapture ||
        await _prefs.readString(LegacyStorageKeys.v3ColorMode) !=
            convergedMode.storageKey) {
      throw StateError('阶段 3 常规布局或四档色觉模式落盘回读校验不一致');
    }

    final String digest = _computeSha256Hex(<String, String>{
      LegacyStorageKeys.v3BillingMonthStartDay: '$clampedMonthStartDay',
      LegacyStorageKeys.v3BillingCopyUsesCurrentTime: '$copyUsesCurrentTime',
      LegacyStorageKeys.v3ThemeMode: normalizedThemeMode,
      LegacyStorageKeys.v3LocaleCode: normalizedLocale,
      LegacyStorageKeys.v3DashboardHideAmounts: '$hideAmounts',
      LegacyStorageKeys.v3DashboardLayout: normalizedDashboardJson,
      LegacyStorageKeys.v3StatsLayout: normalizedStatsJson,
      LegacyStorageKeys.v3AllowScreenCapture: '$allowScreenCapture',
      LegacyStorageKeys.v3ColorMode: convergedMode.storageKey,
    });

    return await _persistAndVerifyJournal(
      journal.copyWith(
        stage: MigrationStage.stage3PrefsConverged,
        archivedLegacyColors: archivedColors,
        archivedCorruptedLayouts: corruptedLayouts,
        stageReadbackDigests: <String, String>{
          ...journal.stageReadbackDigests,
          MigrationStage.stage3PrefsConverged.wireCode: digest,
        },
      ),
    );
  }

  Future<MigrationJournalV1> _runStage4SessionAndEndpoints(
    MigrationJournalV1 journal,
  ) async {
    final String? rawUserToken =
        await _prefs.readString(LegacyStorageKeys.legacyUserToken);
    final String? extractedJwt = extractThreeSegmentJwt(rawUserToken);

    final String? rawUserInfo =
        await _prefs.readString(LegacyStorageKeys.legacyUserInfo);
    final String normalizedUserInfo = _sanitizeJsonObjectOrEmpty(rawUserInfo);

    final String rawProtocol =
        (await _prefs.readString(LegacyStorageKeys.legacyBaseUrlProtocol) ?? '')
            .trim()
            .toLowerCase();
    final String rawDomain =
        (await _prefs.readString(LegacyStorageKeys.legacyBaseUrlDomain) ?? '')
            .trim();
    final String rawPort =
        (await _prefs.readString(LegacyStorageKeys.legacyBaseUrlPort) ?? '')
            .trim();
    final Object? rawHistoryObj =
        await _prefs.readRaw(LegacyStorageKeys.legacyServerUrlHistory);

    final String effectiveProtocol =
        (rawProtocol == 'http' || rawProtocol == 'https')
            ? rawProtocol
            : 'https';

    final List<MigratedServerHistoryEntry> mergedHistory =
        _mergeServerUrlHistory(
      currentProtocol: effectiveProtocol,
      currentDomain: rawDomain,
      currentPort: rawPort,
      rawHistory: rawHistoryObj,
    );
    final String historyJson = jsonEncode(
      mergedHistory
          .map((MigratedServerHistoryEntry e) => e.toJson())
          .toList(growable: false),
    );

    final bool currentIsPlainHttp =
        rawProtocol == 'http' && rawDomain.isNotEmpty;
    final String currentEndpointJson = jsonEncode(<String, Object?>{
      'protocol': rawDomain.isEmpty ? 'https' : effectiveProtocol,
      'host': rawDomain,
      'port': rawPort,
      'requiresHttpsUpgrade': currentIsPlainHttp,
      'probeApiPrefixes': const <String>['/prod-api', ''],
    });

    final String? rawBooksLastTab =
        await _prefs.readString(LegacyStorageKeys.legacyBooksManageLastTab);
    final String normalizedBooksTab =
        (rawBooksLastTab == 'groups' || rawBooksLastTab == 'books')
            ? rawBooksLastTab!
            : 'books';

    // 写入会话金库槽位：若旧节点为明文 http://，严禁放入活跃 HTTPS 会话槽！
    // 【工程约束 / 防误报】flutter_secure_storage_linux (libsecret) 读取空字符串 "" 会返回 null，
    // 因此当 normalizedUserInfo 为空串时必须走 vaultDeletes 删除清理，严禁向金库写入 "" 并断言 == ""！
    final Map<String, String> vaultEntries = <String, String>{
      if (normalizedUserInfo.isNotEmpty)
        LegacyStorageKeys.v3CachedUserInfo: normalizedUserInfo,
    };
    final List<String> vaultDeletes = <String>[
      if (normalizedUserInfo.isEmpty) LegacyStorageKeys.v3CachedUserInfo,
    ];

    if (extractedJwt != null && rawDomain.isNotEmpty) {
      if (currentIsPlainHttp) {
        vaultEntries[LegacyStorageKeys.v3PendingHttpsUpgradeSession] =
            jsonEncode(<String, Object?>{
          'jwt': extractedJwt,
          'legacyProtocol': 'http',
          'host': rawDomain,
          'port': rawPort,
          'requiresHttpsUpgrade': true,
          'requiresCertificatePinningIfSelfSigned': true,
        });
        vaultDeletes.add(LegacyStorageKeys.v3StagedHttpsSession);
      } else {
        vaultEntries[LegacyStorageKeys.v3StagedHttpsSession] =
            jsonEncode(<String, Object?>{
          'jwt': extractedJwt,
          'protocol': 'https',
          'host': rawDomain,
          'port': rawPort,
          'probeApiPrefixes': const <String>['/prod-api', ''],
        });
        vaultDeletes.add(LegacyStorageKeys.v3PendingHttpsUpgradeSession);
      }
    } else {
      vaultDeletes.add(LegacyStorageKeys.v3StagedHttpsSession);
      vaultDeletes.add(LegacyStorageKeys.v3PendingHttpsUpgradeSession);
    }

    await _writeAndVerifyVaultBatch(
      namespace: VaultNamespace.activeSession,
      entries: vaultEntries,
      keysToDelete: vaultDeletes,
    );

    await _prefs.writeString(
      LegacyStorageKeys.v3CurrentServerEndpoint,
      currentEndpointJson,
    );
    await _prefs.writeString(
      LegacyStorageKeys.v3ServerUrlHistory,
      historyJson,
    );
    await _prefs.writeString(
      LegacyStorageKeys.v3BooksLastTab,
      normalizedBooksTab,
    );

    if (await _prefs.readString(LegacyStorageKeys.v3CurrentServerEndpoint) !=
            currentEndpointJson ||
        await _prefs.readString(LegacyStorageKeys.v3ServerUrlHistory) !=
            historyJson ||
        await _prefs.readString(LegacyStorageKeys.v3BooksLastTab) !=
            normalizedBooksTab) {
      throw StateError('阶段 4 节点历史或 books_manage_last_tab 回读不一致');
    }

    final String digest = _computeSha256Hex(<String, String>{
      LegacyStorageKeys.v3CachedUserInfo: normalizedUserInfo,
      ...vaultEntries,
      LegacyStorageKeys.v3CurrentServerEndpoint: currentEndpointJson,
      LegacyStorageKeys.v3ServerUrlHistory: historyJson,
      LegacyStorageKeys.v3BooksLastTab: normalizedBooksTab,
    });

    return await _persistAndVerifyJournal(
      journal.copyWith(
        stage: MigrationStage.stage4SessionStaged,
        stageReadbackDigests: <String, String>{
          ...journal.stageReadbackDigests,
          MigrationStage.stage4SessionStaged.wireCode: digest,
        },
      ),
    );
  }

  Future<MigrationJournalV1> _runStage5SealAndPurgeLegacySources(
    MigrationJournalV1 journal,
  ) async {
    // 复核阶段 2~4 核心目标槽位确实可读无损
    final String? lockEnabled = await _vault.read(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockEnabled,
    );
    final String? colorMode =
        await _prefs.readString(LegacyStorageKeys.v3ColorMode);
    final String? booksTab =
        await _prefs.readString(LegacyStorageKeys.v3BooksLastTab);
    if (lockEnabled == null || colorMode == null || booksTab == null) {
      throw StateError('阶段 5 封账前复核失败：阶段 2~4 关键目标键缺失');
    }

    // 若鸿蒙阶段 1 存在待补偿项，封账前再尝试一次幂等补偿
    bool ohosStillPending = journal.ohosCompensationPending;
    bool snapshotCaptured = journal.formIdsSnapshotCaptured;
    List<String> pendingForms = journal.pendingFormIdsSnapshot;
    if (_ohosBridge.isOhosPlatform &&
        (ohosStillPending || await _ohosBridge.isClearRequired())) {
      final OhosPurgeResult retryRes =
          await _ohosBridge.purgeLegacyAndEnsureEmpty();
      ohosStillPending = !retryRes.confirmedCleared;
      snapshotCaptured = retryRes.snapshotCaptured;
      pendingForms = retryRes.pendingFormIdsSnapshot;
    }

    // 第一步（铁律）：先原子落盘 COMPLETED 封账并回读确认 stage == completed！
    final MigrationJournalV1 sealedJournal = await _persistAndVerifyJournal(
      journal.copyWith(
        stage: MigrationStage.completed,
        ohosCompensationPending: ohosStillPending,
        formIdsSnapshotCaptured: snapshotCaptured,
        pendingFormIdsSnapshot: pendingForms,
      ),
    );
    if (sealedJournal.stage != MigrationStage.completed) {
      throw StateError('阶段 5 journal_v1 封账 COMPLETED 回读校验未通过');
    }

    // 第二步：封账回读成功之后，按 29 键精确清单擦除 SharedPreferences 旧源键并逐键确认清空
    // （注意：绝不在此处删除 LegacyVerifierDriver 中的第 20 项源键 fortune.app_lock.verifier！）
    await _sweepLegacySharedPreferences29Keys();

    return sealedJournal;
  }

  Future<void> _sweepLegacySharedPreferences29Keys() async {
    for (final String legacyKey
        in LegacyStorageKeys.stage5SharedPrefsPurgeAll29Keys) {
      if (await _prefs.containsKey(legacyKey)) {
        await _prefs.remove(legacyKey);
      }
      if (await _prefs.containsKey(legacyKey) ||
          await _prefs.readRaw(legacyKey) != null) {
        throw StateError('阶段 5 擦除旧 SharedPreferences 源键回读残留: $legacyKey');
      }
    }
  }

  Future<void> _writeAndVerifyVaultBatch({
    required VaultNamespace namespace,
    required Map<String, String> entries,
    List<String> keysToDelete = const <String>[],
  }) async {
    final List<String> effectiveDeletes = <String>[...keysToDelete];
    final Map<String, String> nonEmptyEntries = <String, String>{};
    for (final MapEntry<String, String> entry in entries.entries) {
      if (entry.value.isEmpty) {
        effectiveDeletes.add(entry.key);
      } else {
        nonEmptyEntries[entry.key] = entry.value;
      }
    }
    for (final String delKey in effectiveDeletes) {
      await _vault.delete(namespace: namespace, key: delKey);
    }
    for (final MapEntry<String, String> entry in nonEmptyEntries.entries) {
      await _vault.write(
        namespace: namespace,
        key: entry.key,
        value: entry.value,
      );
    }
    for (final String delKey in effectiveDeletes) {
      final String? deletedRead =
          await _vault.read(namespace: namespace, key: delKey);
      if (deletedRead != null && deletedRead.isNotEmpty) {
        throw StateError('SecureVault 删除键回读非空: ${namespace.name}::$delKey');
      }
    }
    for (final MapEntry<String, String> entry in nonEmptyEntries.entries) {
      final String? readback = await _vault.read(
        namespace: namespace,
        key: entry.key,
      );
      if (readback != entry.value) {
        throw StateError(
          'SecureVault 写入逐字节回读比对失败: ${namespace.name}::${entry.key}',
        );
      }
    }
  }

  Future<MigrationJournalV1> _persistAndVerifyJournal(
    MigrationJournalV1 next,
  ) async {
    final String encoded = next.toJsonString();
    await _vault.write(
      namespace: VaultNamespace.migrationJournal,
      key: LegacyStorageKeys.v3MigrationJournalKey,
      value: encoded,
    );
    final String? readbackRaw = await _vault.read(
      namespace: VaultNamespace.migrationJournal,
      key: LegacyStorageKeys.v3MigrationJournalKey,
    );
    if (readbackRaw != encoded) {
      throw StateError('fortune.v3.migration.journal_v1 落盘逐字节回读校验失败');
    }

    await _prefs.writeString(
      LegacyStorageKeys.v3MigrationStageMirrorPrefsKey,
      next.stage.wireCode,
    );
    final String? mirrorReadback = await _prefs.readString(
      LegacyStorageKeys.v3MigrationStageMirrorPrefsKey,
    );
    if (mirrorReadback != next.stage.wireCode) {
      throw StateError('SharedPreferences 迁移阶段只读镜像回读校验失败');
    }
    return MigrationJournalV1.fromJsonString(readbackRaw!);
  }

  /// 从旧版 `userToken` JSON 请求头字典 `{"Cookie":..., "Authorization":"Bearer <jwt>"}` 或纯 `Bearer <jwt>` 提取合法三段式 JWT。
  static String? extractThreeSegmentJwt(String? rawUserToken) {
    if (rawUserToken == null) {
      return null;
    }
    final String trimmed = rawUserToken.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    String candidate = trimmed;
    if (trimmed.startsWith('{')) {
      try {
        final Object? decoded = jsonDecode(trimmed);
        if (decoded is! Map) {
          return null;
        }
        String? authHeader;
        for (final MapEntry<Object?, Object?> entry in decoded.entries) {
          if (entry.key?.toString().toLowerCase() == 'authorization') {
            authHeader = entry.value?.toString();
            break;
          }
        }
        if (authHeader == null || authHeader.trim().isEmpty) {
          return null;
        }
        candidate = authHeader.trim();
      } on FormatException {
        return null;
      }
    }

    if (candidate.toLowerCase().startsWith('bearer ')) {
      candidate = candidate.substring(7).trim();
    }
    if (!_threeSegmentJwtRegex.hasMatch(candidate)) {
      return null;
    }
    return candidate;
  }

  static String _normalizeLocaleCode(String? raw) {
    final String lower = (raw ?? '').trim().toLowerCase();
    if (lower == 'en' || lower.startsWith('en_') || lower.startsWith('en-')) {
      return 'en';
    }
    if (lower == 'system') {
      return 'system';
    }
    // 未显式锁定英文时统一默认锚定为中文 'zh'，杜绝冷启动跟随宿主 en_US 造成半英半中语言撕裂。
    return 'zh';
  }

  /// 校验并规范化 7 卡 / 9 卡布局 JSON；若 JSON 损坏则返回 `(默认全显 JSON, true)` 以便上层归档坏串。
  static (String normalizedJson, bool wasCorrupted) _normalizeCardLayoutJson({
    required String? rawJson,
    required List<String> knownCardIds,
    required Set<String> defaultHiddenWhenUnconfigured,
  }) {
    if (rawJson == null || rawJson.trim().isEmpty) {
      return (
        jsonEncode(<String, Object?>{
          'order': knownCardIds,
          'hidden': defaultHiddenWhenUnconfigured.toList(growable: false),
        }),
        false,
      );
    }

    try {
      final Object? decoded = jsonDecode(rawJson);
      if (decoded is! Map) {
        return (_buildAllVisibleFallbackJson(knownCardIds), true);
      }
      final Object? rawOrder = decoded['order'];
      final Object? rawHidden = decoded['hidden'];
      if (rawOrder != null && rawOrder is! List) {
        return (_buildAllVisibleFallbackJson(knownCardIds), true);
      }
      if (rawHidden != null && rawHidden is! List) {
        return (_buildAllVisibleFallbackJson(knownCardIds), true);
      }

      final Set<String> knownSet = knownCardIds.toSet();
      final List<String> preservedOrder = <String>[];
      final Set<String> seen = <String>{};

      if (rawOrder is List) {
        for (final Object? item in rawOrder) {
          final String id = item?.toString().trim() ?? '';
          if (knownSet.contains(id) && seen.add(id)) {
            preservedOrder.add(id);
          }
        }
      }
      for (final String id in knownCardIds) {
        if (seen.add(id)) {
          preservedOrder.add(id);
        }
      }

      final List<String> preservedHidden = <String>[];
      final Set<String> seenHidden = <String>{};
      if (rawHidden is List) {
        for (final Object? item in rawHidden) {
          final String id = item?.toString().trim() ?? '';
          if (knownSet.contains(id) && seenHidden.add(id)) {
            preservedHidden.add(id);
          }
        }
      }

      return (
        jsonEncode(<String, Object?>{
          'order': preservedOrder,
          'hidden': preservedHidden,
        }),
        false,
      );
    } on FormatException {
      return (_buildAllVisibleFallbackJson(knownCardIds), true);
    }
  }

  static String _buildAllVisibleFallbackJson(List<String> knownCardIds) {
    return jsonEncode(<String, Object?>{
      'order': knownCardIds,
      'hidden': const <String>[],
    });
  }

  static String _sanitizeJsonObjectOrEmpty(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) {
      return '';
    }
    try {
      final Object? decoded = jsonDecode(rawJson);
      if (decoded is Map) {
        return jsonEncode(decoded);
      }
      return '';
    } on FormatException {
      return '';
    }
  }

  static List<MigratedServerHistoryEntry> _mergeServerUrlHistory({
    required String currentProtocol,
    required String currentDomain,
    required String currentPort,
    required Object? rawHistory,
  }) {
    final List<MigratedServerHistoryEntry> merged =
        <MigratedServerHistoryEntry>[];
    final Set<String> seenKeys = <String>{};

    void tryAdd(String protocol, String host, String port) {
      final String cleanHost = host.trim();
      if (cleanHost.isEmpty) {
        return;
      }
      final String cleanProto = protocol.trim().toLowerCase() == 'http'
          ? 'http'
          : 'https';
      final String cleanPort = port.trim();
      final MigratedServerHistoryEntry entry = MigratedServerHistoryEntry(
        protocol: cleanProto,
        host: cleanHost,
        port: cleanPort,
        requiresHttpsUpgrade: cleanProto != 'https',
      );
      if (merged.length < maxServerHistoryEntries &&
          seenKeys.add(entry.identityKey)) {
        merged.add(entry);
      }
    }

    if (currentDomain.isNotEmpty) {
      tryAdd(currentProtocol, currentDomain, currentPort);
    }

    List<Object?> rawItems = const <Object?>[];
    if (rawHistory is List) {
      rawItems = rawHistory.cast<Object?>();
    } else if (rawHistory is String && rawHistory.trim().isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(rawHistory);
        if (decoded is List) {
          rawItems = decoded.cast<Object?>();
        }
      } on FormatException {
        rawItems = const <Object?>[];
      }
    }

    for (final Object? item in rawItems) {
      if (merged.length >= maxServerHistoryEntries) {
        break;
      }
      if (item is Map) {
        tryAdd(
          item['protocol']?.toString() ?? 'https',
          item['host']?.toString() ?? '',
          item['port']?.toString() ?? '',
        );
      } else if (item is String) {
        final Uri? uri = Uri.tryParse(item.trim());
        if (uri != null && uri.host.isNotEmpty) {
          tryAdd(
            uri.scheme.isEmpty ? 'https' : uri.scheme,
            uri.host,
            uri.hasPort ? '${uri.port}' : '',
          );
        }
      }
    }

    return merged;
  }

  static String _computeSha256Hex(Map<String, String> sortedTargetEntries) {
    final List<String> keys = sortedTargetEntries.keys.toList()..sort();
    final StringBuffer canonical = StringBuffer();
    for (final String k in keys) {
      canonical
        ..write(k)
        ..write('=')
        ..write(sortedTargetEntries[k])
        ..write('\n');
    }
    return crypto.sha256.convert(utf8.encode(canonical.toString())).toString();
  }
}

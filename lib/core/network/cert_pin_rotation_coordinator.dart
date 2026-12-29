import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/network/async_mutex.dart';
import 'package:fortuneboot/core/network/https_only_endpoint_guard.dart';
import 'package:fortuneboot/core/network/server_revocation_outbox_store.dart';
import 'package:fortuneboot/core/network/trusted_cert_fingerprint_store.dart';
import 'package:fortuneboot/core/platform/secure_vault_port.dart';
import 'package:fortuneboot/core/security/active_session_vault.dart';
import 'package:fortuneboot/core/security/app_lock_controller.dart';
import 'package:fortuneboot/core/security/multi_session_vault_store.dart';
import 'package:fortuneboot/core/storage/legacy_storage_keys.dart';
import 'package:meta/meta.dart';

/// 证书轮换四步跨存储事务状态枚举（对齐《卷 C-01 §1.3 #3 & UML 图 5 / 图 7A》）。
enum PinRotationTxnState {
  /// Step 1 已落盘：旧票已进 `ServerRevocationOutboxStore`，正准备驱逐 `ActiveSessionVault`。
  evictingSession('EVICTING_SESSION'),

  /// Step 2 已落盘：`ActiveSessionVault` 已驱逐且回读确认 `jwtToken == null`，正准备提交新 64-hex 指纹。
  sessionEvictedWritingPin('SESSION_EVICTED_WRITING_PIN'),

  /// Step 3 已落盘：新 64-hex 指纹已持久化并回读确认。
  committed('COMMITTED');

  const PinRotationTxnState(this.wireCode);

  final String wireCode;

  static PinRotationTxnState fromWireCode(String? raw) {
    for (final PinRotationTxnState s in values) {
      if (s.wireCode == raw) {
        return s;
      }
    }
    return PinRotationTxnState.evictingSession;
  }
}

/// 持久化于 `VaultNamespace.serverRevocationOutbox` 的轻量换证崩溃恢复事务日志。
@immutable
class PinRotationTxnRecord extends Equatable {
  const PinRotationTxnRecord({
    required this.originId,
    required this.logoutUrl,
    required this.targetPinSha256,
    required this.state,
  });

  factory PinRotationTxnRecord.fromJsonString(String rawJson) {
    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! Map) {
      throw const FormatException('PinRotationTxnRecord 非 JSON 对象');
    }
    return PinRotationTxnRecord(
      originId: decoded['originId']?.toString() ?? '',
      logoutUrl: decoded['logoutUrl']?.toString() ?? '',
      targetPinSha256: decoded['targetPinSha256']?.toString() ?? '',
      state: PinRotationTxnState.fromWireCode(decoded['state']?.toString()),
    );
  }

  final String originId;
  final String logoutUrl;
  final String targetPinSha256;
  final PinRotationTxnState state;

  PinRotationTxnRecord copyWith({PinRotationTxnState? state}) {
    return PinRotationTxnRecord(
      originId: originId,
      logoutUrl: logoutUrl,
      targetPinSha256: targetPinSha256,
      state: state ?? this.state,
    );
  }

  String toJsonString() => jsonEncode(<String, Object?>{
        'originId': originId,
        'logoutUrl': logoutUrl,
        'targetPinSha256': targetPinSha256,
        'state': state.wireCode,
      });

  @override
  List<Object?> get props =>
      <Object?>[originId, logoutUrl, targetPinSha256, state];
}

/// 换证四步阶段标识（供单测精确注入 Step 1 / Step 2 / Step 3 `SIGKILL` 崩溃切点）。
enum PinRotationStepCheckpoint {
  afterStep1OutboxAndEvictingTxnSaved,
  afterStep2VaultEvictedBeforeTxnAdvance,
  afterStep2ActiveSessionEvicted,
  afterStep3CommittedBeforeTxnCleared,
  afterStep3NewPinCommitted,
}

/// 证书轮换单飞执行完成报告。
@immutable
class CertPinRotationResult extends Equatable {
  const CertPinRotationResult({
    required this.committedPinRecord,
    required this.evictedSessionEpoch,
    required this.outboxFlushSummary,
  });

  final PinnedCertRecord committedPinRecord;
  final int evictedSessionEpoch;
  final OutboxFlushSummary outboxFlushSummary;

  @override
  List<Object?> get props => <Object?>[
        committedPinRecord,
        evictedSessionEpoch,
        outboxFlushSummary,
      ];
}

/// 单飞 4 步崩溃安全自签证书轮换协调器（彻底根除 `{新证书已生效 + 旧活跃/多会话缓存 JWT 仍驻留}` 的撕裂窗口）。
class CertPinRotationCoordinator {
  CertPinRotationCoordinator({
    required SecureVaultPort secureVault,
    required ActiveSessionVault activeSessionVault,
    required TrustedCertFingerprintStore pinStore,
    required ServerRevocationOutboxStore outboxStore,
    MultiSessionVaultStore? multiSessionVaultStore,
    this.appLockController,
    AsyncMutex? sessionWriteMutex,
    TlsPinOutOfBandParser outOfBandParser = const TlsPinOutOfBandParser(),
    this.onCheckpointForTest,
    this.onReauthenticationRequired,
  })  : _vault = secureVault,
        _sessionVault = activeSessionVault,
        _pinStore = pinStore,
        _outboxStore = outboxStore,
        _multiSessionVault = multiSessionVaultStore ??
            MultiSessionVaultStore(secureVault: secureVault),
        _sessionWriteMutex = sessionWriteMutex ?? AsyncMutex(),
        _oobParser = outOfBandParser;

  static const String txnStorageKey =
      'fortune.v3.pin_rotation.active_txn_record_v1';

  final SecureVaultPort _vault;
  final ActiveSessionVault _sessionVault;
  final TrustedCertFingerprintStore _pinStore;
  final ServerRevocationOutboxStore _outboxStore;
  final MultiSessionVaultStore _multiSessionVault;
  AppLockController? appLockController;
  final AsyncMutex _sessionWriteMutex;
  final TlsPinOutOfBandParser _oobParser;

  /// 测试钩子：在指定检查点落盘后立即抛异常模拟进程被 `SIGKILL` 强杀。
  void Function(PinRotationStepCheckpoint checkpoint)? onCheckpointForTest;

  /// 换证驱逐本地会话完成后的上层重登录通知回调。
  Future<void> Function(String originId)? onReauthenticationRequired;

  AsyncMutex get sessionWriteMutex => _sessionWriteMutex;

  static String _buildLogoutUrlForSession(
    MultiSessionEntry entry,
    String fallbackLogoutUrl,
  ) {
    final String cleanOrigin = entry.serverOrigin.trim();
    if (cleanOrigin.isEmpty) {
      return fallbackLogoutUrl;
    }
    String cleanPrefix = entry.apiPathPrefix.trim();
    while (cleanPrefix.endsWith('/')) {
      cleanPrefix = cleanPrefix.substring(0, cleanPrefix.length - 1);
    }
    if (cleanPrefix.isNotEmpty && !cleanPrefix.startsWith('/')) {
      cleanPrefix = '/$cleanPrefix';
    }
    return '$cleanOrigin$cleanPrefix/logout';
  }

  /// 执行单飞 4 步崩溃安全证书轮换：
  /// Step 1: Write-Ahead 预写 `ServerRevocationOutboxStore`（含当前活跃票与 `MultiSessionVaultStore` 同源全部缓存票） + `PinRotationTxnRecord(EVICTING_SESSION)`；
  /// Step 2: 强驱逐 `ActiveSessionVault` 与 `MultiSessionVaultStore` 中该 `originId` 下全部会话并回读空态（非空硬阻断进 Step 3）；
  /// Step 3: 持久化新 64-hex 证书指纹至 `TrustedCertFingerprintStore` 并标记 `COMMITTED`；
  /// Step 4: 走新钉扎信道立即触发一次 `outboxStore.flushOutbox()` 补发 `POST /logout`。
  Future<CertPinRotationResult> rotateCertificatePin({
    required ServerOriginKey origin,
    required String newPinOutOfBandInput,
  }) {
    return _sessionWriteMutex.synchronized<CertPinRotationResult>(() async {
      // 前置强校完整 64 位 SHA-256 指纹（8 位短码在此直接抛 InvalidTlsPinFormatException，零状态污染）
      final ParsedTlsPinPairingCode parsedNewPin =
          _oobParser.parse(newPinOutOfBandInput);
      if (parsedNewPin.port != null &&
          parsedNewPin.port != origin.effectivePort) {
        throw InvalidTlsPinFormatException(
          '新证书配对码端口 (${parsedNewPin.port}) 与目标节点端口 (${origin.effectivePort}) 不匹配',
          rawInput: newPinOutOfBandInput,
        );
      }

      // ── Step 1: Write-Ahead 预写待吊销旧票（当前活跃会话 + 多会话仓同源缓存会话）与 EVICTING_SESSION 事务日志 ──
      final ActiveSessionRecord currentSession = _sessionVault.currentRecord;
      if (currentSession.hasActiveJwt &&
          currentSession.serverId == origin.originId) {
        final String oldJwt = currentSession.jwtToken!;
        final int expSec = currentSession.jwtExpiresAtEpochSeconds ??
            ActiveSessionVault.extractJwtExpOrConservativeFallback(oldJwt);
        await _outboxStore.enqueueDeduplicatedAndVerifyReadback(
          serverOriginKey: origin.originId,
          logoutUrl: origin.logoutUrl,
          oldJwt: oldJwt,
          jwtExpEpochSeconds: expSec,
          userId: currentSession.userId,
        );
      }

      final List<MultiSessionEntry> allSavedSessions =
          await _multiSessionVault.loadAllSessions();
      for (final MultiSessionEntry cached in allSavedSessions) {
        if (cached.serverId.trim().toLowerCase() ==
                origin.originId.trim().toLowerCase() &&
            cached.jwtToken.trim().isNotEmpty) {
          await _outboxStore.enqueueDeduplicatedAndVerifyReadback(
            serverOriginKey: origin.originId,
            logoutUrl: _buildLogoutUrlForSession(cached, origin.logoutUrl),
            oldJwt: cached.jwtToken,
            jwtExpEpochSeconds: cached.jwtExpiresAtEpochSeconds,
            userId: cached.userId,
          );
        }
      }

      PinRotationTxnRecord txn = PinRotationTxnRecord(
        originId: origin.originId,
        logoutUrl: origin.logoutUrl,
        targetPinSha256: parsedNewPin.sha256Fingerprint,
        state: PinRotationTxnState.evictingSession,
      );
      await _writeAndVerifyTxn(txn);
      onCheckpointForTest?.call(
        PinRotationStepCheckpoint.afterStep1OutboxAndEvictingTxnSaved,
      );

      // ── Step 2: 强驱逐本地活跃会话与同源多会话仓并强制回读确认空态（回读非空严禁进入 Step 3！） ──
      final ActiveSessionRecord evictedRecord =
          await _sessionVault.evictActiveSessionAndBumpEpoch();
      final ActiveSessionRecord reloadedCheck =
          await _sessionVault.loadFromVault();
      if (reloadedCheck.jwtToken != null || reloadedCheck.hasActiveJwt) {
        throw StateError(
          '安全熔断：Step 2 驱逐 ActiveSessionVault 后回读仍存在活跃 Token，严禁提交新证书指纹',
        );
      }
      await _multiSessionVault.extractAndPurgeAllForServerOrigin(
        serverOriginId: origin.originId,
      );
      await _vault.delete(
        namespace: VaultNamespace.activeSession,
        key: LegacyStorageKeys.v3CachedUserInfo,
      );
      appLockController?.bindLockedSessionAnchor(
        serverOrigin: null,
        username: '',
        userId: null,
      );
      onCheckpointForTest?.call(
        PinRotationStepCheckpoint.afterStep2VaultEvictedBeforeTxnAdvance,
      );

      txn = txn.copyWith(state: PinRotationTxnState.sessionEvictedWritingPin);
      await _writeAndVerifyTxn(txn);
      onCheckpointForTest?.call(
        PinRotationStepCheckpoint.afterStep2ActiveSessionEvicted,
      );

      // ── Step 3: 提交新 256-bit 指纹至 TrustedCertFingerprintStore 并回读确认 ──
      final PinnedCertRecord committedPin =
          await _pinStore.savePinAndVerifyReadback(
        origin: origin,
        sha256Fingerprint: parsedNewPin.sha256Fingerprint,
      );
      txn = txn.copyWith(state: PinRotationTxnState.committed);
      await _writeAndVerifyTxn(txn);
      onCheckpointForTest?.call(
        PinRotationStepCheckpoint.afterStep3CommittedBeforeTxnCleared,
      );
      await _clearTxnAndVerifyEmpty();
      onCheckpointForTest?.call(
        PinRotationStepCheckpoint.afterStep3NewPinCommitted,
      );

      // ── Step 4: 经新钉扎信道立即重放一次 POST /logout 吊销旧 Token ──
      final OutboxFlushSummary flushSummary = await _outboxStore.flushOutbox(
        filterServerOriginKey: origin.originId,
      );
      await onReauthenticationRequired?.call(origin.originId);

      return CertPinRotationResult(
        committedPinRecord: committedPin,
        evictedSessionEpoch: evictedRecord.sessionEpoch,
        outboxFlushSummary: flushSummary,
      );
    });
  }

  /// 冷启动崩溃自愈：若上次进程在 Step 1 ~ Step 3 中途遭遇 `SIGKILL`，
  /// 无条件先确保旧票（含 `MultiSessionVaultStore` 同源缓存票）入重放盒并驱逐回读为空，再完成已授信新指纹落盘与重放吊销。
  Future<bool> recoverPendingRotationIfNeeded({
    bool flushOutboxAfterRecovery = true,
  }) {
    return _sessionWriteMutex.synchronized<bool>(() async {
      final String? rawTxn = await _vault.read(
        namespace: VaultNamespace.serverRevocationOutbox,
        key: txnStorageKey,
      );
      if (rawTxn == null || rawTxn.trim().isEmpty) {
        return false;
      }

      final PinRotationTxnRecord pendingTxn =
          PinRotationTxnRecord.fromJsonString(rawTxn);
      final ActiveSessionRecord loadedSession =
          await _sessionVault.loadFromVault();

      // 若残留旧活跃会话，先补入重放盒并强制驱逐回读全空！
      if (loadedSession.hasActiveJwt &&
          loadedSession.serverId == pendingTxn.originId) {
        final String oldJwt = loadedSession.jwtToken!;
        final int expSec = loadedSession.jwtExpiresAtEpochSeconds ??
            ActiveSessionVault.extractJwtExpOrConservativeFallback(oldJwt);
        await _outboxStore.enqueueDeduplicatedAndVerifyReadback(
          serverOriginKey: pendingTxn.originId,
          logoutUrl: pendingTxn.logoutUrl,
          oldJwt: oldJwt,
          jwtExpEpochSeconds: expSec,
          userId: loadedSession.userId,
        );
      }

      final List<MultiSessionEntry> savedSessions =
          await _multiSessionVault.loadAllSessions();
      for (final MultiSessionEntry cached in savedSessions) {
        if (cached.serverId.trim().toLowerCase() ==
                pendingTxn.originId.trim().toLowerCase() &&
            cached.jwtToken.trim().isNotEmpty) {
          await _outboxStore.enqueueDeduplicatedAndVerifyReadback(
            serverOriginKey: pendingTxn.originId,
            logoutUrl: _buildLogoutUrlForSession(cached, pendingTxn.logoutUrl),
            oldJwt: cached.jwtToken,
            jwtExpEpochSeconds: cached.jwtExpiresAtEpochSeconds,
            userId: cached.userId,
          );
        }
      }
      await _multiSessionVault.extractAndPurgeAllForServerOrigin(
        serverOriginId: pendingTxn.originId,
      );

      if (loadedSession.hasActiveJwt ||
          pendingTxn.state == PinRotationTxnState.evictingSession) {
        await _sessionVault.evictActiveSessionAndBumpEpoch();
        final ActiveSessionRecord checkEmpty =
            await _sessionVault.loadFromVault();
        if (checkEmpty.jwtToken != null) {
          throw StateError('换证崩溃恢复失败：ActiveSessionVault 无法清空');
        }
        await _vault.delete(
          namespace: VaultNamespace.activeSession,
          key: LegacyStorageKeys.v3CachedUserInfo,
        );
        appLockController?.bindLockedSessionAnchor(
          serverOrigin: null,
          username: '',
          userId: null,
        );
      }

      await _pinStore.savePinByOriginIdAndVerifyReadback(
        originId: pendingTxn.originId,
        sha256Fingerprint: pendingTxn.targetPinSha256,
      );
      await _clearTxnAndVerifyEmpty();

      if (flushOutboxAfterRecovery) {
        await _outboxStore.flushOutbox(
          filterServerOriginKey: pendingTxn.originId,
        );
      }
      await onReauthenticationRequired?.call(pendingTxn.originId);
      return true;
    });
  }

  Future<void> _writeAndVerifyTxn(PinRotationTxnRecord record) async {
    final String encoded = record.toJsonString();
    await _vault.write(
      namespace: VaultNamespace.serverRevocationOutbox,
      key: txnStorageKey,
      value: encoded,
    );
    final String? readback = await _vault.read(
      namespace: VaultNamespace.serverRevocationOutbox,
      key: txnStorageKey,
    );
    if (readback != encoded) {
      throw StateError('PinRotationTxnRecord 落盘逐字节回读校验失败');
    }
  }

  Future<void> _clearTxnAndVerifyEmpty() async {
    await _vault.delete(
      namespace: VaultNamespace.serverRevocationOutbox,
      key: txnStorageKey,
    );
    final String? readback = await _vault.read(
      namespace: VaultNamespace.serverRevocationOutbox,
      key: txnStorageKey,
    );
    if (readback != null) {
      throw StateError('PinRotationTxnRecord 清理后回读仍非空');
    }
  }
}

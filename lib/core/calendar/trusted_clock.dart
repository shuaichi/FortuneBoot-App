import 'dart:io' show HttpDate;
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// 普通流水幂等自动重放最大合法租约窗口：`7` 天（`604,800` 秒，远小于服务端 `90` 天收据 TTL）。
const Duration kMaxIdempotentReplayLease = Duration(days: 7);

/// `7` 天重放租约最大秒数常量（`7 * 86400 = 604800`）。
const int kMaxIdempotentReplayLeaseSeconds = 7 * 86400;

/// 受认证服务端 `Date` 授时与本机单调时钟交叉校验快照（对齐《卷 C-01 §1.1 #7 & §1.3 #3》与 `M0-S7`）。
///
/// 【工程约束 / 防误报】严禁仅依赖用户可回拨/前拨的手机系统墙钟（`DateTime.now()`）判断
/// `7` 天幂等重放租约或 `exp + 300s` 登出过期，必须结合受认证 HTTPS 响应头 `Date` 与同启动代次单调增量。
@immutable
class TrustedServerClockSnapshot extends Equatable {
  const TrustedServerClockSnapshot({
    required this.serverUtcEpochMs,
    required this.bootId,
    required this.monotonicElapsedMs,
  });

  final int serverUtcEpochMs;
  final String bootId;
  final int monotonicElapsedMs;

  int get serverUtcEpochSeconds => serverUtcEpochMs ~/ 1000;

  /// 校验最新授时快照相对于首次提交快照是否处于合法防回拨 `7` 天重放租约内。
  bool canAutoReplayWithinLease(
    TrustedServerClockSnapshot latest, {
    Duration maxLease = kMaxIdempotentReplayLease,
  }) {
    final int serverDeltaMs = latest.serverUtcEpochMs - serverUtcEpochMs;
    if (serverDeltaMs < 0) {
      return false;
    }
    if (bootId == latest.bootId) {
      final int monoDeltaMs = latest.monotonicElapsedMs - monotonicElapsedMs;
      if (monoDeltaMs < 0 || monoDeltaMs > maxLease.inMilliseconds) {
        return false;
      }
    }
    return serverDeltaMs <= maxLease.inMilliseconds;
  }

  @override
  List<Object?> get props => <Object?>[
        serverUtcEpochMs,
        bootId,
        monotonicElapsedMs,
      ];
}

/// 基于受认证 HTTPS 响应头 `HTTP Date` + 单调递增 `Stopwatch` 的可信服务端时钟追踪器。
///
/// - 每次冷启动默认随机生成唯一进程启动代次 [bootId]（决不跨进程复用）；
/// - 未收到任何经认证 HTTPS 服务端 `Date` 头锚定前，`currentSnapshot()` 严格返回 `null`；
/// - 即使攻击者或用户将设备系统墙钟人为调快 `+365 天` 或回拨 `-85 天`，
///   `currentSnapshot()` 仅服从受认证服务端 `HTTP Date` + 单调时钟增量，绝不读取本机 `DateTime.now()`！
class TrustedServerClockTracker {
  TrustedServerClockTracker({
    String? bootId,
    int Function()? monotonicMillisProvider,
  })  : _bootId = (bootId != null && bootId.trim().isNotEmpty)
            ? bootId.trim()
            : _generateUniqueBootId(),
        _monotonicMillisProvider = monotonicMillisProvider,
        _stopwatch = Stopwatch()..start();

  static final math.Random _secureRandom = math.Random.secure();

  final String _bootId;
  final int Function()? _monotonicMillisProvider;
  final Stopwatch _stopwatch;

  TrustedServerClockSnapshot? _anchor;
  int? _latestRawHeaderServerEpochSeconds;

  String get bootId => _bootId;

  bool get isAnchored => _anchor != null;

  int get currentMonotonicMs =>
      _monotonicMillisProvider?.call() ?? _stopwatch.elapsedMilliseconds;

  /// 最近一次从受认证 HTTPS 响应头原始解析出的服务端秒级时间戳（未经本地单调累加）。
  int? get latestRawHeaderServerEpochSeconds =>
      _latestRawHeaderServerEpochSeconds;

  /// 从受认证 HTTPS 响应头中的标准 RFC 1123 `Date` 字符串更新授时锚点。
  TrustedServerClockSnapshot? recordAuthenticatedHttpDateHeader(
    String? rawDateHeader,
  ) {
    if (rawDateHeader == null || rawDateHeader.trim().isEmpty) {
      return currentSnapshot();
    }
    try {
      final DateTime parsedUtc = HttpDate.parse(rawDateHeader.trim()).toUtc();
      return recordAuthenticatedServerUtc(parsedUtc);
    } on Object {
      return currentSnapshot();
    }
  }

  /// 直接以已验证的服务端 UTC 时间锚定单调时钟基准。
  TrustedServerClockSnapshot recordAuthenticatedServerUtc(DateTime serverUtc) {
    final int monoNow = currentMonotonicMs;
    final int epochMs = serverUtc.toUtc().millisecondsSinceEpoch;
    _latestRawHeaderServerEpochSeconds = epochMs ~/ 1000;
    final TrustedServerClockSnapshot next = TrustedServerClockSnapshot(
      serverUtcEpochMs: epochMs,
      bootId: _bootId,
      monotonicElapsedMs: monoNow,
    );
    _anchor = next;
    return next;
  }

  /// 获取经单调时钟推进后的当前可信服务端时间快照；未完成服务端 `Date` 锚定时严格返回 `null`。
  TrustedServerClockSnapshot? currentSnapshot() {
    final TrustedServerClockSnapshot? base = _anchor;
    if (base == null) {
      return null;
    }
    final int monoNow = currentMonotonicMs;
    final int deltaMs = math.max(0, monoNow - base.monotonicElapsedMs);
    return TrustedServerClockSnapshot(
      serverUtcEpochMs: base.serverUtcEpochMs + deltaMs,
      bootId: _bootId,
      monotonicElapsedMs: monoNow,
    );
  }

  /// 返回当前已锚定的可信服务端秒级时间戳；未锚定时严格返回 `null`。
  int? get trustedServerNowEpochSeconds =>
      currentSnapshot()?.serverUtcEpochSeconds;

  static String _generateUniqueBootId() {
    final Uint8List bytes = Uint8List(16);
    for (int i = 0; i < 16; i++) {
      bytes[i] = _secureRandom.nextInt(256);
    }
    bytes[6] = (bytes[6] & 0x0F) | 0x40;
    bytes[8] = (bytes[8] & 0x3F) | 0x80;
    final StringBuffer sb = StringBuffer('boot_');
    for (int i = 0; i < 16; i++) {
      if (i == 4 || i == 6 || i == 8 || i == 10) {
        sb.write('-');
      }
      sb.write(bytes[i].toRadixString(16).padLeft(2, '0'));
    }
    return sb.toString();
  }
}

/// 普通流水 `7` 天无回拨幂等重放租约阻断原因枚举（对齐《卷 C-01 §8.4 图 8D》与门禁 `G-M3-04`）。
enum ReplayLeaseRejectReason {
  /// 目标服务端版本 `< 1.8.2`（无 `M0-S7` `fortune_bill_request` 同事务幂等表）。
  legacyServerBelow182,

  /// 首次提交或当前重连缺失经认证 HTTPS 服务端 `HTTP Date` 授时锚点。
  missingTrustedServerHttpDate,

  /// 检测到服务端 `HTTP Date` 负向时钟回拨（`latestServerEpochSec < firstAttemptServerEpochSec`）。
  serverClockRollbackDetected,

  /// 同一进程启动代次内检测到单调时钟负向回退或超界，或服务端时间与单调流逝出现反向漂移。
  monotonicClockRollbackDetected,

  /// 检测到设备本地墙钟相对首次提交时刻出现大幅恶意回拨异常（辅助风控拒绝自动重放）。
  localWallClockRollbackAnomaly,

  /// 真实服务端流逝时长已超过 `7` 天（`> 604,800` 秒），禁止原 `requestId` 自动重放以防越过 `90` 天收据 TTL 双记。
  leaseExpiredOver7Days,
}

/// `IdempotentReplayLeaseEvaluator` 判定结论值对象。
@immutable
class IdempotentReplayLeaseDecision extends Equatable {
  const IdempotentReplayLeaseDecision({
    required this.allowAutoIdempotentReplay,
    this.rejectReason,
    this.serverElapsedSeconds,
  });

  final bool allowAutoIdempotentReplay;
  final ReplayLeaseRejectReason? rejectReason;
  final int? serverElapsedSeconds;

  @override
  List<Object?> get props => <Object?>[
        allowAutoIdempotentReplay,
        rejectReason,
        serverElapsedSeconds,
      ];
}

/// `M0-S7` 普通流水 `7` 天防时钟回拨重放租约守卫（彻底封堵第 `91` 天回拨手机时钟越过 90 天收据 TTL 二次入账）。
///
/// 【工程约束 / 防误报】
/// 1. **严禁使用客户端 `DateTime.now()` 墙钟授予重放租约**：`serverElapsedSeconds` 唯一由
///    `latestTrustedServerEpochSec - firstAttemptServerEpochSec`（均源自受认证 HTTPS 响应头 `HTTP Date`）计算；
///    即便服务端已到第 `91/92` 天而用户将手机本地系统时间回拨至首次提交后第 `6` 天，仍 100% 判定 `leaseExpiredOver7Days` 并阻断自动重放！
/// 2. 若可选传入 `firstAttemptLocalWallEpochSec` 与 `currentLocalWallEpochSec` 且检测到本地墙钟向后倒退超过 `300s`，
///    同样触发 `localWallClockRollbackAnomaly` 拒绝自动重放（本地墙钟仅可作为**单向否决因子**，绝不可作为放行依据）。
@immutable
final class IdempotentReplayLeaseEvaluator {
  const IdempotentReplayLeaseEvaluator();

  static const int maxAllowedNegativeDriftToleranceSec = 300;

  IdempotentReplayLeaseDecision checkLease({
    required bool serverSupportsM0S7Idempotency,
    required int? firstAttemptServerEpochSec,
    required String firstAttemptBootId,
    required int firstAttemptMonotonicMs,
    required int? latestTrustedServerEpochSec,
    required String currentBootId,
    required int currentMonotonicMs,
  }) => evaluate(
        serverSupportsM0S7Idempotency: serverSupportsM0S7Idempotency,
        firstAttemptServerEpochSec: firstAttemptServerEpochSec,
        firstAttemptBootId: firstAttemptBootId,
        firstAttemptMonotonicMs: firstAttemptMonotonicMs,
        latestTrustedServerEpochSec: latestTrustedServerEpochSec,
        currentBootId: currentBootId,
        currentMonotonicMs: currentMonotonicMs,
      );

  static IdempotentReplayLeaseDecision evaluate({
    required bool serverSupportsM0S7Idempotency,
    required int? firstAttemptServerEpochSec,
    required String firstAttemptBootId,
    required int firstAttemptMonotonicMs,
    required int? latestTrustedServerEpochSec,
    required String currentBootId,
    required int currentMonotonicMs,
    int maxLeaseSeconds = kMaxIdempotentReplayLeaseSeconds,
    int? firstAttemptLocalWallEpochSec,
    int? currentLocalWallEpochSec,
  }) {
    // 条件 1：目标节点必须 >= 1.8.2（支持 M0-S7 fortune_bill_request 90 天幂等表）
    if (!serverSupportsM0S7Idempotency) {
      return const IdempotentReplayLeaseDecision(
        allowAutoIdempotentReplay: false,
        rejectReason: ReplayLeaseRejectReason.legacyServerBelow182,
      );
    }

    // 条件 2：首次提交与当前重连均必须持有受认证 HTTPS 服务端 HTTP Date 授时
    if (firstAttemptServerEpochSec == null ||
        latestTrustedServerEpochSec == null) {
      return const IdempotentReplayLeaseDecision(
        allowAutoIdempotentReplay: false,
        rejectReason: ReplayLeaseRejectReason.missingTrustedServerHttpDate,
      );
    }

    final int serverElapsedSec =
        latestTrustedServerEpochSec - firstAttemptServerEpochSec;
    if (serverElapsedSec < 0) {
      return IdempotentReplayLeaseDecision(
        allowAutoIdempotentReplay: false,
        rejectReason: ReplayLeaseRejectReason.serverClockRollbackDetected,
        serverElapsedSeconds: serverElapsedSec,
      );
    }

    // 条件 3：同一进程生命周期（bootId 相同）内交叉校验单调时钟非负与防回拨一致性
    if (currentBootId.isNotEmpty && currentBootId == firstAttemptBootId) {
      final int monoDeltaMs = currentMonotonicMs - firstAttemptMonotonicMs;
      if (monoDeltaMs < 0) {
        return IdempotentReplayLeaseDecision(
          allowAutoIdempotentReplay: false,
          rejectReason: ReplayLeaseRejectReason.monotonicClockRollbackDetected,
          serverElapsedSeconds: serverElapsedSec,
        );
      }
      final int monoDeltaSec = monoDeltaMs ~/ 1000;
      if (monoDeltaSec > maxLeaseSeconds) {
        return IdempotentReplayLeaseDecision(
          allowAutoIdempotentReplay: false,
          rejectReason: ReplayLeaseRejectReason.leaseExpiredOver7Days,
          serverElapsedSeconds: serverElapsedSec,
        );
      }
      // 同一进程内若单调时钟真实流逝显著大于服务端 Date 增量，说明服务端时间被回拨
      if (monoDeltaSec - serverElapsedSec >
          maxAllowedNegativeDriftToleranceSec) {
        return IdempotentReplayLeaseDecision(
          allowAutoIdempotentReplay: false,
          rejectReason: ReplayLeaseRejectReason.serverClockRollbackDetected,
          serverElapsedSeconds: serverElapsedSec,
        );
      }
    }

    // 条件 4：真实受认证服务端流逝时长严格 <= 7 天（604,800 秒）
    if (serverElapsedSec > maxLeaseSeconds) {
      return IdempotentReplayLeaseDecision(
        allowAutoIdempotentReplay: false,
        rejectReason: ReplayLeaseRejectReason.leaseExpiredOver7Days,
        serverElapsedSeconds: serverElapsedSec,
      );
    }

    // 附加单向否决：若调用方提供了首次与当前本机墙钟且本机墙钟被人为大幅向后回拨，同样转人工核对
    if (firstAttemptLocalWallEpochSec != null &&
        currentLocalWallEpochSec != null &&
        currentLocalWallEpochSec - firstAttemptLocalWallEpochSec <
            -maxAllowedNegativeDriftToleranceSec) {
      return IdempotentReplayLeaseDecision(
        allowAutoIdempotentReplay: false,
        rejectReason: ReplayLeaseRejectReason.localWallClockRollbackAnomaly,
        serverElapsedSeconds: serverElapsedSec,
      );
    }

    return IdempotentReplayLeaseDecision(
      allowAutoIdempotentReplay: true,
      serverElapsedSeconds: serverElapsedSec,
    );
  }
}

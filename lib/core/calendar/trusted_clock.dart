import 'dart:io' show HttpDate;
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// 普通流水幂等自动重放最大合法租约窗口：`7` 天（远小于服务端 `90` 天收据 TTL）。
const Duration kMaxIdempotentReplayLease = Duration(days: 7);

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
/// - 未收到任何经认证 HTTPS 服务端 `Date` 头锚定前，`currentSnapshot()` 严格返回 `null`；
/// - 即使攻击者或用户将设备系统墙钟人为调快 `+365 天`，只要单调时钟 `monotonicMillis` 未实际流逝，
///   `currentSnapshot()` 绝不会跟随本地墙钟跳变，从根源上防止 `ServerRevocationOutboxStore` 提前误删未过期旧票！
class TrustedServerClockTracker {
  TrustedServerClockTracker({
    String bootId = 'boot_default',
    int Function()? monotonicMillisProvider,
  })  : _bootId = bootId,
        _monotonicMillisProvider = monotonicMillisProvider,
        _stopwatch = Stopwatch()..start();

  final String _bootId;
  final int Function()? _monotonicMillisProvider;
  final Stopwatch _stopwatch;

  TrustedServerClockSnapshot? _anchor;

  String get bootId => _bootId;

  bool get isAnchored => _anchor != null;

  int get currentMonotonicMs =>
      _monotonicMillisProvider?.call() ?? _stopwatch.elapsedMilliseconds;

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
    final TrustedServerClockSnapshot next = TrustedServerClockSnapshot(
      serverUtcEpochMs: serverUtc.toUtc().millisecondsSinceEpoch,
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
}

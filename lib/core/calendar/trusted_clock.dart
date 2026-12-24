import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// 普通流水幂等自动重放最大合法租约窗口：`7` 天（远小于服务端 `90` 天收据 TTL）。
const Duration kMaxIdempotentReplayLease = Duration(days: 7);

/// 受认证服务端 `Date` 授时与本机单调时钟交叉校验快照（对齐《卷 C-01 §1.1 #7》与 `M0-S7`）。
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

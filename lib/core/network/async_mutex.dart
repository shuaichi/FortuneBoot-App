import 'dart:async';
import 'dart:collection';

/// 轻量级 Zone 安全 FIFO 异步单飞互斥锁（用于串行化证书轮换、多会话金库读写与响应头滑动换票）。
///
/// 【工程约束 / 防误报】：
/// 1. 空闲态（`!_isLocked`）零保留历史 `Future` 链并在当前帧同步置锁启动 `action()`，
///    根除 `WidgetTester` (`FakeAsync` Zone) 与 `tester.runAsync` (`Zone.root`) 交替调用时因跨 Zone `_tail` 微任务隔离引发的假死锁；
/// 2. 竞争移交期间保持 `_isLocked == true` 直至队列排空，杜绝第三协程插队（strict FIFO, zero barging）。
class AsyncMutex {
  final Queue<Completer<void>> _waiters = Queue<Completer<void>>();
  bool _isLocked = false;

  bool get isLocked => _isLocked;

  Future<T> synchronized<T>(Future<T> Function() action) async {
    if (_isLocked) {
      final Completer<void> waiter =
          Zone.root.run<Completer<void>>(Completer<void>.new);
      _waiters.addLast(waiter);
      await waiter.future;
    } else {
      _isLocked = true;
    }
    try {
      return await action();
    } finally {
      if (_waiters.isNotEmpty) {
        final Completer<void> next = _waiters.removeFirst();
        Zone.root.run<void>(next.complete);
      } else {
        _isLocked = false;
      }
    }
  }
}

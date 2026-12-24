import 'dart:async';

/// 轻量级 FIFO 异步单飞互斥锁（用于串行化证书轮换、会话写操作与响应头滑动换票）。
class AsyncMutex {
  Future<void> _tail = Future<void>.value();
  bool _isLocked = false;

  bool get isLocked => _isLocked;

  Future<T> synchronized<T>(Future<T> Function() action) {
    final Completer<void> gate = Completer<void>();
    final Future<void> previous = _tail;
    _tail = gate.future;

    return previous.then<T>((_) async {
      _isLocked = true;
      try {
        return await action();
      } finally {
        _isLocked = false;
        gate.complete();
      }
    });
  }
}

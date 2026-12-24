import 'package:fortuneboot/core/contracts/request_scope_snapshot.dart';

/// L4B 供网络与存储基座消费的会话作用域窄接口（对齐《卷 C-01 §4.2 & 图 5》）。
///
/// 【工程约束 / 防误报】由 L3 `ActiveScopeCubit` 实现并由 L1 注入 L4B，
/// 彻底切断 `lib/core -> lib/domain_shared` 反向依赖边（严守 UML 图 3 单向依赖）。
abstract interface class SessionScopeReader {
  /// 读取当前同步作用域快照。
  RequestScopeSnapshot get currentScopeSnapshot;

  /// 订阅作用域快照变更流。
  Stream<RequestScopeSnapshot> get scopeSnapshots;

  /// 校验给定会话代次是否仍为当前活跃代次。
  bool isCurrentSessionEpoch(int expectedEpoch);

  /// 校验给定会话代次与账本作用域版本号是否同时有效。
  bool isCurrentScopeGeneration({
    required int expectedEpoch,
    required int expectedRevision,
  });

  /// 响应头单飞滑动换票成功时回调（仅当代次仍匹配时更新上层元数据）。
  Future<void> onSlidingTokenRotated({
    required String serverId,
    required int userId,
    required int observedSessionEpoch,
    required String newJwt,
  });

  /// 当受认证请求收到合法业务会话失效（如 JSON `code == 107`）且代次匹配时通知上层失效会话。
  Future<void> onUnauthorizedSessionExpired({
    required int observedSessionEpoch,
    String? reason,
  });
}

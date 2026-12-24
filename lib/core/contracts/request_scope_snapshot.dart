import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// 单实例服务端默认标准时区（对齐服务端 M0-S2 `fortuneboot.timezone` 默认值）。
const String kDefaultServerTimezone = 'Asia/Shanghai';

/// L4B 不可变请求与存储作用域快照（零反向依赖 L3 `domain_shared`）。
///
/// 用于网络拦截器、幂等收据锁与五元组加密草稿箱在发起/落盘操作时捕获代次快照：
/// - `sessionEpoch`：防止登出/换号/换证重钉扎后在途旧请求晚到回写（跨会话隔离）；
/// - `scopeRevision`：防止切换分组或切换账本后在途旧分页响应串账本污染（跨账本隔离）。
@immutable
class RequestScopeSnapshot extends Equatable {
  const RequestScopeSnapshot({
    required this.serverId,
    this.apiPrefix = '',
    this.serverTimezone = kDefaultServerTimezone,
    this.userId,
    this.sessionEpoch = 0,
    this.scopeRevision = 0,
    this.groupId,
    this.bookId,
    this.baseCurrency = 'CNY',
  });

  /// 未登录冷启动初始空快照。
  static const RequestScopeSnapshot unauthenticated = RequestScopeSnapshot(
    serverId: '',
  );

  final String serverId;
  final String apiPrefix;
  final String serverTimezone;
  final int? userId;
  final int sessionEpoch;
  final int scopeRevision;
  final int? groupId;
  final int? bookId;
  final String baseCurrency;

  bool get hasAuthenticatedSession => userId != null && serverId.isNotEmpty;

  bool get hasActiveBookScope =>
      hasAuthenticatedSession && groupId != null && bookId != null;

  bool matchesGeneration({
    required int expectedEpoch,
    required int expectedRevision,
  }) {
    return sessionEpoch == expectedEpoch && scopeRevision == expectedRevision;
  }

  RequestScopeSnapshot copyWith({
    String? serverId,
    String? apiPrefix,
    String? serverTimezone,
    int? userId,
    bool clearUserId = false,
    int? sessionEpoch,
    int? scopeRevision,
    int? groupId,
    bool clearGroupId = false,
    int? bookId,
    bool clearBookId = false,
    String? baseCurrency,
  }) {
    return RequestScopeSnapshot(
      serverId: serverId ?? this.serverId,
      apiPrefix: apiPrefix ?? this.apiPrefix,
      serverTimezone: serverTimezone ?? this.serverTimezone,
      userId: clearUserId ? null : (userId ?? this.userId),
      sessionEpoch: sessionEpoch ?? this.sessionEpoch,
      scopeRevision: scopeRevision ?? this.scopeRevision,
      groupId: clearGroupId ? null : (groupId ?? this.groupId),
      bookId: clearBookId ? null : (bookId ?? this.bookId),
      baseCurrency: baseCurrency ?? this.baseCurrency,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        serverId,
        apiPrefix,
        serverTimezone,
        userId,
        sessionEpoch,
        scopeRevision,
        groupId,
        bookId,
        baseCurrency,
      ];
}

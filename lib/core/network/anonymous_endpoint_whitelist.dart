import 'package:meta/meta.dart';

/// 移动端消费的 9 条匿名端点白名单匹配器（对齐《卷 C-01 §4.2 & 图 5》与《01_追踪总表》第 85 行）。
///
/// 【工程约束 / 防误报】网络拦截器对命中本白名单的请求必须强制剥离 `Authorization` 头，
/// 防止切换节点或旧票残留干扰匿名四步探针、图形验证码、用户名查重与注册登录请求。
@immutable
class AnonymousEndpointWhitelist {
  const AnonymousEndpointWhitelist({this.apiPrefix = ''});

  static const Set<String> exactAnonymousPaths = <String>{
    '/getApiVersion',
    '/getConfig',
    '/getIcp',
    '/getRsaPublicKey',
    '/captchaImage',
    '/login',
    '/getAllowRegisterRoles',
    '/register',
  };

  /// 第 9 条带路径参数的匿名查重路由：`POST /{userName}/checkRepeat`。
  static final RegExp _checkRepeatPattern = RegExp(r'^/[^/]+/checkRepeat$');

  /// 法定匿名路由总数（8 条精确路径 + 1 条路径参数路由 = 9 条）。
  static const int totalAnonymousRouteCount = 9;

  final String apiPrefix;

  /// 判断剥离 `apiPrefix`（如 `/prod-api`）后的规范化路径是否属于 9 条匿名白名单。
  bool isAnonymousPath(String rawPath) {
    String normalized = rawPath.trim();
    final int queryIdx = normalized.indexOf('?');
    if (queryIdx >= 0) {
      normalized = normalized.substring(0, queryIdx);
    }
    final String cleanPrefix = apiPrefix.trim();
    if (cleanPrefix.isNotEmpty && normalized.startsWith(cleanPrefix)) {
      normalized = normalized.substring(cleanPrefix.length);
    }
    if (!normalized.startsWith('/')) {
      normalized = '/$normalized';
    }
    if (normalized.length > 1 && normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    if (exactAnonymousPaths.contains(normalized)) {
      return true;
    }
    return _checkRepeatPattern.hasMatch(normalized);
  }
}

import 'package:meta/meta.dart';

export 'legacy_http_upgrade_banner.dart';

/// L2 业务特性模块：`auth_onboarding`（节点受认证 HTTPS 握手、注册登录、应用锁与个人身份入口）。
///
/// 【工程约束 / 防误报】L2 仅允许依赖 L3/L4A/L4B，严禁横向 import 其他 `lib/features/*` 模块。
@immutable
final class AuthOnboardingFeatureModule {
  const AuthOnboardingFeatureModule._();

  static const String moduleId = 'auth_onboarding';
  static const String defaultRoutePath = '/auth';
}

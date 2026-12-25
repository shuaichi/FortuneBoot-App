import 'package:meta/meta.dart';

export 'application/auth_onboarding_cubit.dart';
export 'application/user_profile_cubit.dart';
export 'data/auth_onboarding_api_service.dart';
export 'data/server_history_store.dart';
export 'data/sys_profile_api_service.dart';
export 'legacy_http_upgrade_banner.dart';
export 'modals/handshake_detail_modal.dart';
export 'modals/password_change_modal.dart';
export 'presentation/auth_onboarding_screen.dart';
export 'presentation/user_profile_danger_view.dart';

/// L2 业务特性模块：`auth_onboarding`（节点受认证 HTTPS 握手、注册登录、应用锁与 View 1.4 个人身份生命周期）。
///
/// 【工程约束 / 防误报】L2 仅允许依赖 L3/L4A/L4B，严禁横向 import 其他 `lib/features/*` 模块。
@immutable
final class AuthOnboardingFeatureModule {
  const AuthOnboardingFeatureModule._();

  static const String moduleId = 'auth_onboarding';
  static const String defaultRoutePath = '/auth';
}

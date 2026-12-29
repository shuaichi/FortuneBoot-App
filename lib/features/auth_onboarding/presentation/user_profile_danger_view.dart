import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/network/https_only_endpoint_guard.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/auth_onboarding/application/user_profile_cubit.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// View 1.4 `profile_danger` 个人资料、账号安全与逐组三分支 RSA 自助注销工作台
/// （严格对齐《卷 B-02 §3.3》与《卷 C-01 §7.5 UML 图 7E》，闭合门禁 `G-M5-04`）。
///
/// 【工程约束 / 防误报】
/// 1. 100% 采用 `kRegisteredHexWhitelist` 58 色语义令牌（零 `Colors.*`、零未注册 HEX）；
/// 2. 全部可交互控件热区严格 `>= 44×44pt`（高频主提交钮 `>= 48×48pt`），适配 6 组硬件姿态 Profile × `1.0x~3.0x` 零横溢；
/// 3. 客户端**仅对确定性内置超管（`userId == 1 || username == 'admin' || roleKey == 'admin'`）**物理隐藏自助注销入口与密码框；
///    自定义角色（即使具备服务端 `isAdmin=true` 或 `*:*:*`）仍开放入口，交由服务端 `UserModel.checkSelfDeletionAllowed()`
///    权威返回 `USER_ADMIN_CAN_NOT_BE_DELETE` 并原位高亮呈现；
/// 4. 注销密码输入框每次挂载强制置空 `""`，输入非空白口令前「确认永久注销」按钮呈 58 色不透明低强调灰禁用态。
class UserProfileDangerView extends StatefulWidget {
  const UserProfileDangerView({
    required this.cubit,
    super.key,
    this.onNavigateToGlobalPreferences,
    this.onSafeLogout,
  });

  final UserProfileCubit cubit;
  final VoidCallback? onNavigateToGlobalPreferences;
  final VoidCallback? onSafeLogout;

  @override
  State<UserProfileDangerView> createState() => _UserProfileDangerViewState();
}

class _UserProfileDangerViewState extends State<UserProfileDangerView> {
  late final TextEditingController _nicknameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _selfDeletePasswordCtrl;

  int _selectedSex = 0;
  int? _hydratedProfileUserId;
  String? _hydratedProfileSignature;

  @override
  void initState() {
    super.initState();
    _nicknameCtrl = TextEditingController();
    _phoneCtrl = TextEditingController();
    _emailCtrl = TextEditingController();
    // 【G-M5-04 铁律】注销验密口令输入框初值强制为空串 ""，严禁预填！
    _selfDeletePasswordCtrl = TextEditingController()
      ..addListener(_onDeletePwdChanged);

    final UserProfileDetailDto? existing = widget.cubit.state.profile;
    if (existing != null) {
      _applyProfileToControllers(existing);
    } else {
      final UserDto? fallback =
          context.read<ActiveScopeCubit>().state.currentUser?.userInfo;
      if (fallback != null) {
        _nicknameCtrl.text = fallback.nickname;
        _phoneCtrl.text = fallback.phoneNumber;
        _emailCtrl.text = fallback.email;
        _selectedSex = fallback.sex.clamp(0, 2);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.cubit.loadProfileAndGroupPrecheck();
        }
      });
    }
  }

  void _onDeletePwdChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _applyProfileToControllers(UserProfileDetailDto p) {
    final String sig =
        '${p.userId}|${p.nickname}|${p.phoneNumber}|${p.email}|${p.sex}';
    if (_hydratedProfileUserId == p.userId &&
        _hydratedProfileSignature == sig) {
      return;
    }
    _hydratedProfileUserId = p.userId;
    _hydratedProfileSignature = sig;
    _nicknameCtrl.text = p.nickname;
    _phoneCtrl.text = p.phoneNumber;
    _emailCtrl.text = p.email;
    _selectedSex = p.sex.clamp(0, 2);
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _selfDeletePasswordCtrl
      ..removeListener(_onDeletePwdChanged)
      ..clear()
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    const HigTextStyles textStyles = HigTextStyles();

    return BlocBuilder<ActiveScopeCubit, ActiveScopeState>(
      builder: (BuildContext context, ActiveScopeState scopeState) {
        final OrthogonalRbacAuthorizer authorizer = scopeState.authorizer;
        final bool isBuiltInSuperAdmin = authorizer.isBuiltInSuperAdmin;

        return BlocConsumer<UserProfileCubit, UserProfileState>(
          bloc: widget.cubit,
          listenWhen: (UserProfileState prev, UserProfileState curr) =>
              prev.profile != curr.profile && curr.profile != null,
          listener: (BuildContext context, UserProfileState curr) {
            if (curr.profile != null) {
              setState(() {
                _applyProfileToControllers(curr.profile!);
              });
            }
          },
          builder: (BuildContext context, UserProfileState state) {
            final UserProfileDetailDto? profile = state.profile;
            final UserDto? sessionUser = scopeState.currentUser?.userInfo;
            final String displayUsername = profile?.username.isNotEmpty == true
                ? profile!.username
                : (sessionUser?.username.isNotEmpty == true
                    ? sessionUser!.username
                    : scopeState.username);
            final String displayNickname = profile?.nickname.isNotEmpty == true
                ? profile!.nickname
                : (sessionUser?.nickname ?? '');
            final String rawRoleLabel = profile?.roleName.isNotEmpty == true
                ? profile!.roleName
                : (sessionUser?.roleName.isNotEmpty == true
                    ? sessionUser!.roleName
                    : scopeState.roleKey);
            final String sysAdminLabel = context.t('auth_onboarding.s_3b38a84c');
            final String displayRoleName = switch (rawRoleLabel.trim()) {
              '' || 'common' || 'COMMON' || '普通角色' || '普通成员' =>
                context.t('auth_onboarding.s_c60594c1'),
              'admin' || 'ADMIN' || '系统管理员' => sysAdminLabel,
              final String other => context.trMsg(other),
            };
            final String rawAvatarUrl = profile?.avatar.isNotEmpty == true
                ? profile!.avatar
                : (sessionUser?.avatar ?? '');
            final String avatarUrl = HttpsOnlyEndpointGuard.resolveAvatarUrl(
              rawAvatar: rawAvatarUrl,
              serverBaseUrl: scopeState.snapshot.serverId,
              apiPathPrefix: scopeState.snapshot.apiPrefix,
            );
            final int displayUserId = profile?.userId ??
                sessionUser?.userId ??
                scopeState.snapshot.userId ??
                0;

            return RefreshIndicator(
              onRefresh: widget.cubit.loadProfileAndGroupPrecheck,
              child: SingleChildScrollView(
                key: const ValueKey<String>('view_1_4_profile_danger_scroll'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 48.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // 1. 顶部身份与头像概览卡
                  _buildIdentityAndAvatarCard(
                    state: state,
                    displayUserId: displayUserId,
                    displayUsername: displayUsername,
                    displayNickname: displayNickname,
                    displayRoleName: displayRoleName,
                    avatarUrl: avatarUrl,
                    loginIp: profile?.loginIp ?? sessionUser?.loginIp ?? '',
                    loginDate: profile?.loginDate ?? '',
                    createTime: profile?.createTime ?? '',
                    isBuiltInSuperAdmin: isBuiltInSuperAdmin,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                  const SizedBox(height: 14.0),

                  // 2. 资料四字段完整编辑卡（PUT /system/user/profile）
                  _buildFourFieldProfileFormCard(
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                  const SizedBox(height: 16.0),

                  // 3. 账号自助注销低调管理区（【UI-P7A 规格 5.1】已移除重复的「修改登录密码」与「安全退出登录」，保持 G-M5-04 注销契约不退化）
                  if (isBuiltInSuperAdmin)
                    _buildBuiltInSuperAdminProtectedNotice(
                      surfaces: surfaces,
                      semantic: semantic,
                    )
                  else
                    _buildSelfDeletionDangerCard(
                      state: state,
                      semantic: semantic,
                      surfaces: surfaces,
                      textStyles: textStyles,
                    ),
                ],
              ),
              ),
            );
          },
        );
      },
    );
  }

  /// 将各类服务端时间串清洗为无 ISO `T` 字符的清爽 `YYYY-MM-DD HH:mm` 格式。
  static String formatFriendlyTimestamp(String raw) {
    final String clean = raw.trim();
    if (clean.isEmpty) {
      return '';
    }
    final RegExp re = RegExp(r'^(\d{4}-\d{2}-\d{2})[T ](\d{2}:\d{2})');
    final RegExpMatch? m = re.firstMatch(clean);
    if (m != null) {
      return '${m.group(1)} ${m.group(2)}';
    }
    return clean.replaceAll('T', ' ');
  }

  Widget _buildIdentityAndAvatarCard({
    required UserProfileState state,
    required int displayUserId,
    required String displayUsername,
    required String displayNickname,
    required String displayRoleName,
    required String avatarUrl,
    required String loginIp,
    required String loginDate,
    required String createTime,
    required bool isBuiltInSuperAdmin,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    final String badgeChar = (displayNickname.isNotEmpty
            ? displayNickname
            : (displayUsername.isNotEmpty ? displayUsername : context.t('auth_onboarding.s_62ae89ad')))
        .characters
        .first
        .toUpperCase();
    final String cleanLoginDate = formatFriendlyTimestamp(loginDate);
    final String cleanCreateTime = formatFriendlyTimestamp(createTime);

    return HigGroupedSectionCard(
      key: const ValueKey<String>('profile_identity_overview_card'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16.0, 20.0, 16.0, 16.0),
        child: Column(
          children: <Widget>[
            Center(
              child: HigTouchTarget(
                key: const ValueKey<String>('profile_upload_avatar_btn'),
                semanticsLabel: state.isUploadingAvatar
                    ? context.t('auth_onboarding.s_f88f9912')
                    : context.t('auth_onboarding.s_cdc4043a'),
                onTap: state.isUploadingAvatar
                    ? null
                    : () => widget.cubit.pickOrUploadAvatar(),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Container(
                      key: const ValueKey<String>('profile_avatar_badge'),
                      width: 76.0,
                      height: 76.0,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: semantic.focusBlue.tintSurface,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: semantic.focusBlue.foreground.withValues(
                            alpha: 0.25,
                          ),
                          width: 1.5,
                        ),
                      ),
                      child: avatarUrl.isEmpty
                          ? Text(
                              badgeChar,
                              style: TextStyle(
                                fontSize: 28.0,
                                fontWeight: FontWeight.w700,
                                color: semantic.focusBlue.foreground,
                              ),
                            )
                          : ClipOval(
                              child: Image.network(
                                avatarUrl,
                                key: const ValueKey<String>(
                                  'profile_avatar_network_image',
                                ),
                                width: 76.0,
                                height: 76.0,
                                fit: BoxFit.cover,
                                errorBuilder: (
                                  BuildContext _,
                                  Object _,
                                  StackTrace? _,
                                ) {
                                  return Center(
                                    child: Text(
                                      badgeChar,
                                      style: TextStyle(
                                        fontSize: 28.0,
                                        fontWeight: FontWeight.w700,
                                        color: semantic.focusBlue.foreground,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                    ),
                    Positioned(
                      right: 0.0,
                      bottom: 0.0,
                      child: DecoratedBox(
                        key: const ValueKey<String>(
                          'profile_avatar_camera_badge',
                        ),
                        decoration: BoxDecoration(
                          color: semantic.focusBlue.solidFill,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: surfaces.cardPrimary,
                            width: 2.0,
                          ),
                        ),
                        child: SizedBox(
                          width: 26.0,
                          height: 26.0,
                          child: Icon(
                            Icons.camera_alt_rounded,
                            size: 13.5,
                            color: semantic.focusBlue.onSolidForeground,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10.0),
            BalancedCjkLabel(
              displayNickname.isNotEmpty
                  ? displayNickname
                  : (displayUsername.isEmpty
                      ? context.t('auth_onboarding.s_438118c2')
                      : displayUsername),
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 3.0),
            Text(
              <String>[
                if (displayUsername.isNotEmpty) '@$displayUsername',
                if (isBuiltInSuperAdmin &&
                    displayRoleName != context.t('auth_onboarding.s_3b38a84c'))
                  '$displayRoleName · ${context.t('auth_onboarding.s_3b38a84c')}'
                else
                  displayRoleName,
              ].join(' · '),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: surfaces.secondaryInk,
              ),
            ),
            const SizedBox(height: 4.0),
            Text(
              state.isUploadingAvatar
                  ? context.t('auth_onboarding.s_844fea42')
                  : context.t('auth_onboarding.s_7e060b1b'),
              style: TextStyle(
                fontSize: 11.5,
                color: semantic.focusBlue.foreground,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (loginIp.isNotEmpty ||
                cleanLoginDate.isNotEmpty ||
                cleanCreateTime.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10.0),
              Text(
                <String>[
                  if (cleanLoginDate.isNotEmpty)
                    context.t('auth_onboarding.s_1a78a0d2', <String, Object?>{'p0': cleanLoginDate}),
                  if (loginIp.isNotEmpty) 'IP $loginIp',
                  if (cleanCreateTime.isNotEmpty)
                    context.t('auth_onboarding.s_8af3e42d', <String, Object?>{'p0': cleanCreateTime}),
                ].join(' · '),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  color: surfaces.mutedInk,
                  fontFeatures: HigTextStyles.tabularFigureFeatures,
                ),
              ),
            ],
            if (state.statusMessage != null) ...<Widget>[
              const SizedBox(height: 10.0),
              DecoratedBox(
                key: const ValueKey<String>('profile_status_banner'),
                decoration: BoxDecoration(
                  color: semantic.systemSuccessTeal.tintSurface,
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Text(
                    context.trMsg(state.statusMessage!),
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: semantic.systemSuccessTeal.foreground,
                    ),
                  ),
                ),
              ),
            ],
            if (state.errorMessage != null) ...<Widget>[
              const SizedBox(height: 10.0),
              DecoratedBox(
                key: const ValueKey<String>('profile_error_banner'),
                decoration: BoxDecoration(
                  color: semantic.dangerCrimson.tintSurface,
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Text(
                    context.trMsg(state.errorMessage!),
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: semantic.dangerCrimson.foreground,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFourFieldProfileFormCard({
    required UserProfileState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('profile_four_fields_form_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              context.t('auth_onboarding.s_d7c34163'),
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 6.0),
            Text(
              context.t('auth_onboarding.s_24755892'),
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 12.0),
            HigGroupedSectionCard(
              backgroundColor: surfaces.insetSurface,
              squircleRadius: 20.0,
              child: Column(
                children: <Widget>[
                  HigCupertinoTextFieldRow(
                    textFieldKey:
                        const ValueKey<String>('profile_nickname_field'),
                    controller: _nicknameCtrl,
                    enabled: !state.isSavingProfile,
                    label: context.t('auth_onboarding.s_67efe55a'),
                    hintText: context.t('auth_onboarding.s_44484efe'),
                  ),
                  const HigInsetHairline(
                    indent: HigCupertinoMetrics.plainRowHairlineIndent,
                  ),
                  HigCupertinoTextFieldRow(
                    textFieldKey: const ValueKey<String>('profile_phone_field'),
                    controller: _phoneCtrl,
                    enabled: !state.isSavingProfile,
                    keyboardType: TextInputType.phone,
                    label: context.t('auth_onboarding.s_80011afc'),
                    hintText: context.t('auth_onboarding.s_6535302a'),
                  ),
                  const HigInsetHairline(
                    indent: HigCupertinoMetrics.plainRowHairlineIndent,
                  ),
                  HigCupertinoTextFieldRow(
                    textFieldKey: const ValueKey<String>('profile_email_field'),
                    controller: _emailCtrl,
                    enabled: !state.isSavingProfile,
                    keyboardType: TextInputType.emailAddress,
                    label: context.t('auth_onboarding.s_8ca52ad1'),
                    hintText: context.t('auth_onboarding.s_a11dcd1f'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12.0),
            Text(
              context.t('auth_onboarding.s_40b44ab3'),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: surfaces.secondaryInk,
              ),
            ),
            const SizedBox(height: 8.0),
            HigSegmentedControl<int>(
              key: const ValueKey<String>('profile_sex_segmented_control'),
              selectedValue: _selectedSex,
              onChanged: (int sexCode) {
                if (!state.isSavingProfile) {
                  setState(() => _selectedSex = sexCode);
                }
              },
              items: <HigSegmentItem<int>>[
                for (final (int sexCode, String label) in <(int, String)>[
                  (0, context.t('auth_onboarding.s_b65892d6')),
                  (1, context.t('auth_onboarding.s_293be409')),
                  (2, context.t('auth_onboarding.s_24691320')),
                ])
                  HigSegmentItem<int>(
                    value: sexCode,
                    itemKey: ValueKey<String>('profile_sex_chip_$sexCode'),
                    label: label,
                    enabled: !state.isSavingProfile,
                  ),
              ],
            ),
            const SizedBox(height: 14.0),
            HigButton(
              key: const ValueKey<String>('profile_save_four_fields_btn'),
              label: state.isSavingProfile
                  ? context.t('auth_onboarding.s_1fe48be4')
                  : context.t('auth_onboarding.s_743bd9ea'),
              isBlindHighFrequency: true,
              expandFullWidth: true,
              onPressed: state.isSavingProfile
                  ? null
                  : () => widget.cubit.saveFourFieldProfile(
                        nickname: _nicknameCtrl.text,
                        phoneNumber: _phoneCtrl.text,
                        email: _emailCtrl.text,
                        sex: _selectedSex,
                      ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBuiltInSuperAdminProtectedNotice({
    required FortuneSurfacePalette surfaces,
    required FortuneSemanticTheme semantic,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('profile_builtin_superadmin_no_delete_card'),
      decoration: BoxDecoration(
        color: surfaces.disabledContainer,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              context.t('auth_onboarding.s_89272a7e'),
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: surfaces.disabledForeground,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              context.t('auth_onboarding.s_49646bd0'),
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelfDeletionDangerCard({
    required UserProfileState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    final bool canConfirmDelete =
        !state.isDeletingAccount && _selfDeletePasswordCtrl.text.trim().isNotEmpty;

    return DecoratedBox(
      key: const ValueKey<String>('profile_self_delete_danger_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              context.t('auth_onboarding.s_bcd1606e'),
              style: textStyles.cardTitle(
                color: semantic.dangerCrimson.foreground,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              context.t('auth_onboarding.s_522fc3e2'),
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 12.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  context.t('auth_onboarding.s_636f2797', <String, Object?>{'p0': state.groupDeletionImpacts.length}),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                HigActionChip(
                  key: const ValueKey<String>(
                    'profile_refresh_delete_precheck_btn',
                  ),
                  label: state.isLoadingDeletionPrecheck
                      ? context.t('auth_onboarding.s_35f69346')
                      : context.t('auth_onboarding.s_0d635720'),
                  onTap: state.isLoadingDeletionPrecheck
                      ? null
                      : widget.cubit.refreshGroupDeletionPrecheck,
                ),
              ],
            ),
            const SizedBox(height: 10.0),
            if (state.isLoadingDeletionPrecheck)
              Text(
                context.t('auth_onboarding.s_2c31bc1c'),
                style: TextStyle(fontSize: 12.5, color: surfaces.mutedInk),
              )
            else if (state.groupDeletionImpacts.isEmpty)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: surfaces.insetSurface,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: surfaces.cardDivider),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Text(
                    context.t('auth_onboarding.s_198683a6'),
                    style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                  ),
                ),
              )
            else
              for (final GroupSelfDeletionImpactItem item
                  in state.groupDeletionImpacts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: _buildGroupImpactTile(
                    item: item,
                    semantic: semantic,
                    surfaces: surfaces,
                  ),
                ),
            const SizedBox(height: 12.0),
            HigCupertinoTextFieldRow(
              textFieldKey:
                  const ValueKey<String>('self_delete_password_field'),
              controller: _selfDeletePasswordCtrl,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              enabled: !state.isDeletingAccount,
              label: context.t('auth_onboarding.s_d723ac38'),
              hintText: context.t('auth_onboarding.s_3fbded20'),
              useInsetBackground: true,
            ),
            if (state.selfDeleteErrorMessage != null) ...<Widget>[
              const SizedBox(height: 10.0),
              DecoratedBox(
                key: const ValueKey<String>('self_delete_error_banner'),
                decoration: BoxDecoration(
                  color: semantic.dangerCrimson.tintSurface,
                  borderRadius: BorderRadius.circular(10.0),
                  border: Border.all(color: semantic.dangerCrimson.foreground),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Text(
                    context.trMsg(state.selfDeleteErrorMessage!),
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: semantic.dangerCrimson.foreground,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14.0),
            HigButton(
              key: const ValueKey<String>('self_delete_submit_btn'),
              label: state.isDeletingAccount
                  ? context.t('auth_onboarding.s_efb16613')
                  : context.t('auth_onboarding.s_b760be29'),
              variant: HigButtonVariant.danger,
              isBlindHighFrequency: true,
              expandFullWidth: true,
              onPressed: canConfirmDelete
                  ? () async {
                      final String pwd = _selfDeletePasswordCtrl.text;
                      final ScopedAccountWipeVerificationReport? res =
                          await widget.cubit.submitSelfDeleteAccount(
                        plainPassword: pwd,
                      );
                      if (res != null && mounted) {
                        _selfDeletePasswordCtrl.clear();
                      }
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupImpactTile({
    required GroupSelfDeletionImpactItem item,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final SemanticColorCard badgeCard = switch (item.branch) {
      GroupDeletionDispositionBranch.branch1SoleGroupCascadeDelete =>
        semantic.dangerCrimson,
      GroupDeletionDispositionBranch.branch2UniqueOwnerTransferToFirstSuccessor =>
        semantic.pendingAmber,
      GroupDeletionDispositionBranch.branch3SharedGroupRemoveSelfOnly =>
        semantic.systemSuccessTeal,
    };
    final String branchTag = switch (item.branch) {
      GroupDeletionDispositionBranch.branch1SoleGroupCascadeDelete =>
        context.t('auth_onboarding.s_06b2e7f5'),
      GroupDeletionDispositionBranch.branch2UniqueOwnerTransferToFirstSuccessor =>
        context.t('auth_onboarding.s_97e090d3'),
      GroupDeletionDispositionBranch.branch3SharedGroupRemoveSelfOnly =>
        context.t('auth_onboarding.s_28e84481'),
    };

    return DecoratedBox(
      key: ValueKey<String>('self_delete_group_impact_${item.groupId}'),
      decoration: BoxDecoration(
        color: surfaces.subtleRowSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 8.0,
              runSpacing: 4.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  context.t('auth_onboarding.s_f26a06aa', <String, Object?>{'p0': item.groupName, 'p1': item.memberCount, 'p2': item.selfRole.labelZh, 'p3': item.selfRole.labelForLocale(context.languageCode)}),
                  style: TextStyle(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: badgeCard.tintSurface,
                    borderRadius: BorderRadius.circular(8.0),
                    border: Border.all(color: badgeCard.foreground),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8.0,
                      vertical: 2.0,
                    ),
                    child: Text(
                      branchTag,
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w600,
                        color: badgeCard.foreground,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6.0),
            Text(
              item.dispositionSummaryForLocale(context.languageCode),
              style: TextStyle(
                fontSize: 12.0,
                height: 1.35,
                color: surfaces.secondaryInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

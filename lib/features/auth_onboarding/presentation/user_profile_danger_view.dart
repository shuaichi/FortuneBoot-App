import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/auth_onboarding/application/user_profile_cubit.dart';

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
            final String displayRoleName = switch (rawRoleLabel.trim()) {
              '' || 'common' || 'COMMON' || '普通角色' => '普通成员',
              'admin' || 'ADMIN' => '系统管理员',
              final String other => other,
            };
            final String avatarUrl = profile?.avatar.isNotEmpty == true
                ? profile!.avatar
                : (sessionUser?.avatar ?? '');
            final int displayUserId = profile?.userId ??
                sessionUser?.userId ??
                scopeState.snapshot.userId ??
                0;

            return SingleChildScrollView(
              key: const ValueKey<String>('view_1_4_profile_danger_scroll'),
              padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 108.0),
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
                  const SizedBox(height: 14.0),

                  // 3. 登录密码安全与会话操作卡（#2 pwd_change & 安全退出）
                  _buildPasswordAndSessionCard(
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                  const SizedBox(height: 14.0),

                  // 4. 账号自助注销高危区（内置超管物理隐藏入口 vs 非内置超管逐组三分支预检 + RSA 验密）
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
            );
          },
        );
      },
    );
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
            : (displayUsername.isNotEmpty ? displayUsername : '好'))
        .characters
        .first
        .toUpperCase();

    return DecoratedBox(
      key: const ValueKey<String>('profile_identity_overview_card'),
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
            Wrap(
              spacing: 12.0,
              runSpacing: 10.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Container(
                  key: const ValueKey<String>('profile_avatar_badge'),
                  width: 52.0,
                  height: 52.0,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: semantic.focusBlue.tintSurface,
                    shape: BoxShape.circle,
                    border: Border.all(color: semantic.focusBlue.foreground),
                  ),
                  child: Text(
                    badgeChar,
                    style: TextStyle(
                      fontSize: 20.0,
                      fontWeight: FontWeight.w700,
                      color: semantic.focusBlue.foreground,
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    BalancedCjkLabel(
                      displayNickname.isNotEmpty
                          ? '$displayNickname (@$displayUsername)'
                          : (displayUsername.isEmpty
                              ? '已认证用户'
                              : '@$displayUsername'),
                      style: textStyles.cardTitle(color: surfaces.primaryInk),
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      isBuiltInSuperAdmin && displayRoleName != '系统管理员'
                          ? '$displayRoleName · 系统管理员'
                          : displayRoleName,
                      style: TextStyle(
                        fontSize: 12.0,
                        color: surfaces.secondaryInk,
                      ),
                    ),
                    if (avatarUrl.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2.0),
                      Text(
                        '头像资源：$avatarUrl',
                        key: const ValueKey<String>('profile_avatar_url_text'),
                        style: TextStyle(
                          fontSize: 11.0,
                          color: surfaces.mutedInk,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            if (loginIp.isNotEmpty ||
                loginDate.isNotEmpty ||
                createTime.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10.0),
              Text(
                <String>[
                  if (loginIp.isNotEmpty) '最近登录 IP：$loginIp',
                  if (loginDate.isNotEmpty) '最近登录：$loginDate',
                  if (createTime.isNotEmpty) '注册时间：$createTime',
                ].join(' · '),
                style: TextStyle(fontSize: 11.5, color: surfaces.mutedInk),
              ),
            ],
            const SizedBox(height: 12.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('profile_upload_avatar_btn'),
                  label: state.isUploadingAvatar ? '正在上传头像' : '上传更换头像',
                  semanticCard: semantic.focusBlue,
                  onTap: state.isUploadingAvatar
                      ? null
                      : () => widget.cubit.pickOrUploadAvatar(),
                ),
                HigActionChip(
                  key: const ValueKey<String>('profile_refresh_btn'),
                  label: state.isLoadingProfile ? '正在同步资料' : '同步最新资料',
                  onTap: state.isLoadingProfile
                      ? null
                      : widget.cubit.loadProfileAndGroupPrecheck,
                ),
                if (widget.onNavigateToGlobalPreferences != null)
                  HigActionChip(
                    key: const ValueKey<String>(
                      'profile_go_global_preferences_btn',
                    ),
                    label: '全局偏好与卡片设置',
                    semanticCard: semantic.systemSuccessTeal,
                    onTap: widget.onNavigateToGlobalPreferences,
                  ),
              ],
            ),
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
                    state.statusMessage!,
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
                    state.errorMessage!,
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
              '个人基本资料',
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 6.0),
            Text(
              '修改昵称、手机号、电子邮箱或性别后点击保存，未改动的信息将自动保留。',
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 12.0),
            TextField(
              key: const ValueKey<String>('profile_nickname_field'),
              controller: _nicknameCtrl,
              enabled: !state.isSavingProfile,
              style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
              decoration: InputDecoration(
                labelText: '昵称（必填，32 字以内）',
                hintText: '输入显示昵称',
                hintMaxLines: 2,
                filled: true,
                fillColor: surfaces.insetSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  borderSide: BorderSide(color: surfaces.inputBorder),
                ),
              ),
            ),
            const SizedBox(height: 10.0),
            TextField(
              key: const ValueKey<String>('profile_phone_field'),
              controller: _phoneCtrl,
              enabled: !state.isSavingProfile,
              keyboardType: TextInputType.phone,
              style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
              decoration: InputDecoration(
                labelText: '手机号码（选填）',
                hintText: '输入联系手机号',
                hintMaxLines: 2,
                filled: true,
                fillColor: surfaces.insetSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  borderSide: BorderSide(color: surfaces.inputBorder),
                ),
              ),
            ),
            const SizedBox(height: 10.0),
            TextField(
              key: const ValueKey<String>('profile_email_field'),
              controller: _emailCtrl,
              enabled: !state.isSavingProfile,
              keyboardType: TextInputType.emailAddress,
              style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
              decoration: InputDecoration(
                labelText: '电子邮箱（选填）',
                hintText: '例如 user@example.com',
                hintMaxLines: 2,
                filled: true,
                fillColor: surfaces.insetSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  borderSide: BorderSide(color: surfaces.inputBorder),
                ),
              ),
            ),
            const SizedBox(height: 12.0),
            Text(
              '性别',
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
                for (final (int sexCode, String label) in const <(int, String)>[
                  (0, '保密'),
                  (1, '男'),
                  (2, '女'),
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
              label: state.isSavingProfile ? '正在保存资料' : '保存个人资料',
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

  Widget _buildPasswordAndSessionCard({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('profile_security_actions_card'),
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
              '密码与登录安全',
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 6.0),
            Text(
              '修改登录密码后需使用新密码重新登录；本机设置的应用锁密码不会受影响。',
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 12.0),
            Wrap(
              spacing: 10.0,
              runSpacing: 10.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('profile_open_pwd_change_btn'),
                  label: '修改登录密码',
                  semanticCard: semantic.focusBlue,
                  onTap: widget.cubit.openPasswordChangeModal,
                ),
                if (widget.onSafeLogout != null)
                  HigActionChip(
                    key: const ValueKey<String>('profile_safe_logout_btn'),
                    label: '安全退出登录',
                    semanticCard: semantic.pendingAmber,
                    onTap: widget.onSafeLogout,
                  ),
              ],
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
              '系统默认管理员账号受保护',
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: surfaces.disabledForeground,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              '当前账号为服务器初始管理员，为防止系统失去管理权限，不支持自助注销此账号。',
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
        border: Border.all(color: semantic.dangerCrimson.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              '永久注销当前账号',
              style: textStyles.cardTitle(
                color: semantic.dangerCrimson.foreground,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              '账号注销后无法恢复。个人独有分组及其账本数据将被永久清理，多人共享分组将保留给组内其他成员；本机保存的当前账号登录凭证与草稿也会同步清除。',
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 12.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  '各分组数据影响预览（共 ${state.groupDeletionImpacts.length} 个分组）',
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
                      ? '正在读取分组…'
                      : '刷新分组影响',
                  onTap: state.isLoadingDeletionPrecheck
                      ? null
                      : widget.cubit.refreshGroupDeletionPrecheck,
                ),
              ],
            ),
            const SizedBox(height: 10.0),
            if (state.isLoadingDeletionPrecheck)
              Text(
                '正在实时读取您的分组与成员顺位关系...',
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
                    '暂未读取到分组信息，点击「刷新分组影响」可查看各分组在注销后的处理方式。',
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
            TextField(
              key: const ValueKey<String>('self_delete_password_field'),
              controller: _selfDeletePasswordCtrl,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              enabled: !state.isDeletingAccount,
              style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
              decoration: InputDecoration(
                labelText: '输入当前登录密码确认身份',
                hintText: '请输入当前登录密码',
                hintMaxLines: 2,
                filled: true,
                fillColor: surfaces.insetSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  borderSide: BorderSide(color: surfaces.inputBorder),
                ),
              ),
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
                    state.selfDeleteErrorMessage!,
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
              label: state.isDeletingAccount ? '正在验证密码并注销账号…' : '确认永久注销',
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
      GroupDeletionDispositionBranch.branch1SoleGroupCascadeDelete => '独有分组清理',
      GroupDeletionDispositionBranch.branch2UniqueOwnerTransferToFirstSuccessor =>
        '移交管理员',
      GroupDeletionDispositionBranch.branch3SharedGroupRemoveSelfOnly =>
        '退出共享组',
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
                  '${item.groupName}（共 ${item.memberCount} 人 · 我的角色：${item.selfRole.labelZh}）',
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
              item.dispositionSummaryZh,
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

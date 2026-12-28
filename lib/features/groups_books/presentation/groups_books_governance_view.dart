import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/groups_books/application/groups_books_cubit.dart';
import 'package:fortuneboot/features/groups_books/data/groups_books_models_and_service.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// Views 2.1 ~ 2.3 分组治理、成员协作与账本治理统一工作台。
///
/// 【工程约束 / 防误报】
/// - 严格遵循 `L2` 特性隔离，零横向导入 `lib/features/accounts/`（四向默认账户候选项通过 `L3` `EnabledAccountOptionDto` 承载）；
/// - 全部动作按钮严格按目标选中分组内的真实角色裁决 RBAC：无权限态一律渲染 58 色不透明禁用灰（`onPressed: null`）。
class GroupsBooksGovernanceView extends StatefulWidget {
  const GroupsBooksGovernanceView({
    super.key,
    this.cubit,
    this.autoInitializeOnMount = true,
  });

  final GroupsBooksCubit? cubit;
  final bool autoInitializeOnMount;

  @override
  State<GroupsBooksGovernanceView> createState() =>
      _GroupsBooksGovernanceViewState();
}

class _GroupsBooksGovernanceViewState extends State<GroupsBooksGovernanceView> {
  late final TextEditingController _inviteUsernameCtrl;
  int _inviteRoleType = 2;

  GroupsBooksCubit _resolveCubit(BuildContext context) =>
      widget.cubit ?? context.read<GroupsBooksCubit>();

  @override
  void initState() {
    super.initState();
    _inviteUsernameCtrl = TextEditingController()
      ..addListener(() {
        if (mounted) {
          setState(() {});
        }
      });
    if (widget.autoInitializeOnMount) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        final GroupsBooksCubit cubit = _resolveCubit(context);
        if (cubit.state.groups.isEmpty && !cubit.state.isLoading) {
          cubit.initialize();
        }
      });
    }
  }

  @override
  void dispose() {
    _inviteUsernameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitInvite(GroupsBooksCubit cubit) async {
    final String cleanUser = _inviteUsernameCtrl.text.trim();
    if (cleanUser.isEmpty) {
      return;
    }
    try {
      await cubit.inviteMemberToSelectedGroup(
        username: cleanUser,
        roleType: _inviteRoleType,
      );
      if (mounted) {
        _inviteUsernameCtrl.clear();
      }
    } on Object {
      // 错误提示已由 Cubit 写入 state.errorMessage
    }
  }

  @override
  Widget build(BuildContext context) {
    final GroupsBooksCubit cubit = _resolveCubit(context);
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    const HigTextStyles textStyles = HigTextStyles();

    return BlocBuilder<GroupsBooksCubit, GroupsBooksGovernanceState>(
      bloc: cubit,
      builder: (BuildContext context, GroupsBooksGovernanceState state) {
        final FortuneGroupDetailVo? selectedGroup = state.selectedGroup;
        final GroupCapabilities groupCaps = cubit.selectedGroupCapabilities;
        final BookCapabilities bookCaps = cubit.selectedBookCapabilities;

        return RefreshIndicator(
          onRefresh: cubit.reloadAll,
          child: SingleChildScrollView(
            key: const ValueKey<String>('groups_books_governance_scroll'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              16.0,
              12.0,
              16.0,
              36.0 + HigSafeAreaMetrics.bottomInsetOf(context),
            ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildHeaderAndGroupScopeCard(
                cubit: cubit,
                state: state,
                selectedGroup: selectedGroup,
                semantic: semantic,
                surfaces: surfaces,
                textStyles: textStyles,
              ),
              if (state.crossMemberDefaultGroupWarning != null) ...<Widget>[
                const SizedBox(height: 12.0),
                _GovernanceNoticeBanner(
                  bannerKey: const ValueKey<String>(
                    'groups_21006_cross_member_warning_banner',
                  ),
                  message: state.crossMemberDefaultGroupWarning!,
                  card: semantic.dangerCrimson,
                ),
              ],
              if (state.errorMessage != null) ...<Widget>[
                const SizedBox(height: 12.0),
                _GovernanceNoticeBanner(
                  bannerKey: const ValueKey<String>(
                    'groups_books_error_banner',
                  ),
                  message: state.errorMessage!,
                  card: semantic.dangerCrimson,
                ),
              ],
              if (state.statusNotice != null) ...<Widget>[
                const SizedBox(height: 12.0),
                _GovernanceNoticeBanner(
                  bannerKey: const ValueKey<String>(
                    'groups_books_status_banner',
                  ),
                  message: state.statusNotice!,
                  card: semantic.systemSuccessTeal,
                ),
              ],
              const SizedBox(height: 12.0),
              _buildGovernanceTabsBar(cubit, state),
              const SizedBox(height: 14.0),
              switch (state.activeTab) {
                GroupsBooksManageTab.groups => _buildGroupsListSection(
                    cubit: cubit,
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                GroupsBooksManageTab.members => _buildMembersSection(
                    context: context,
                    cubit: cubit,
                    state: state,
                    groupCaps: groupCaps,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                GroupsBooksManageTab.books => _buildActiveBooksSection(
                    cubit: cubit,
                    state: state,
                    selectedGroup: selectedGroup,
                    bookCaps: bookCaps,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                GroupsBooksManageTab.booksRecycleBin =>
                  _buildRecycleBinBooksSection(
                    cubit: cubit,
                    state: state,
                    bookCaps: bookCaps,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
              },
            ],
          ),
          ),
        );
      },
    );
  }

  Widget _buildHeaderAndGroupScopeCard({
    required GroupsBooksCubit cubit,
    required GroupsBooksGovernanceState state,
    required FortuneGroupDetailVo? selectedGroup,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    final bool canCreateGroup = cubit.authorizer.canCreateOwnGroup;
    final String roleText =
        selectedGroup?.roleType?.labelForLocale(context.languageCode) ??
            context.tr('未选分组', 'No Group');

    return DecoratedBox(
      key: const ValueKey<String>('groups_books_scope_header_card'),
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
              runSpacing: 8.0,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    BalancedCjkLabel(
                      context.tr('分组、成员与账本', 'Groups, Members & Books'),
                      style: textStyles.cardTitle(color: surfaces.primaryInk),
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      selectedGroup == null
                          ? context.tr('请选择或新建财务分组', 'Select or create a financial group')
                          : context.tr(
                              '当前分组：${selectedGroup.groupName} (${selectedGroup.defaultCurrency}) · 本组身份：$roleText',
                              'Active Group: ${selectedGroup.groupName} (${selectedGroup.defaultCurrency}) · Role: $roleText',
                            ),
                      key: const ValueKey<String>(
                        'groups_books_current_scope_summary',
                      ),
                      style: TextStyle(
                        fontSize: 12.0,
                        color: surfaces.secondaryInk,
                      ),
                    ),
                  ],
                ),
                HigButton(
                  key: const ValueKey<String>(
                    'groups_open_create_modal_btn',
                  ),
                  label: context.tr('新建分组', 'New Group'),
                  onPressed: (!state.isMutating && canCreateGroup)
                      ? cubit.openCreateGroupModal
                      : null,
                ),
              ],
            ),
            if (state.groups.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12.0),
              if (state.groups.length <= 6)
                Wrap(
                  key: const ValueKey<String>('groups_scope_switcher_wrap'),
                  spacing: 8.0,
                  runSpacing: 8.0,
                  children: state.groups.map((FortuneGroupDetailVo g) {
                    final String roleTag =
                        g.roleType?.labelForLocale(context.languageCode) ?? '';
                    final bool isDefault =
                        state.personalDefaultGroupId == g.groupId;
                    final String chipText = isDefault
                        ? context.tr(
                            '${g.groupName} · 默认 ($roleTag)',
                            '${g.groupName} · Default ($roleTag)',
                          )
                        : '${g.groupName} ($roleTag)';
                    return HigActionChip(
                      key: ValueKey<String>('scope_switch_group_${g.groupId}'),
                      label: chipText,
                      selected: selectedGroup?.groupId == g.groupId,
                      onTap: () => cubit.selectAndActivateGroup(g.groupId),
                    );
                  }).toList(growable: false),
                )
              else
                FbPickerSummaryRow(
                  key: const ValueKey<String>('groups_scope_switcher_picker'),
                  label: context.tr('切换分组', 'Switch Group'),
                  summaryText: selectedGroup == null
                      ? context.tr('请选择分组', 'Select group')
                      : '${selectedGroup.groupName} (${FbCurrencyDisplayHelper.extractCleanIsoCode(selectedGroup.defaultCurrency)})',
                  onTap: () async {
                    final FbPickerOption<int>? picked =
                        await FbSearchablePickerSheet.showSingle<int>(
                      context: context,
                      title: context.tr('切换财务分组', 'Switch Group'),
                      initialSelectedValue: selectedGroup?.groupId,
                      options: state.groups
                          .map(
                            (FortuneGroupDetailVo g) => FbPickerOption<int>(
                              value: g.groupId,
                              label: g.groupName,
                              subtitle: g.roleType
                                  ?.labelForLocale(context.languageCode),
                              trailingBadgeText:
                                  FbCurrencyDisplayHelper.extractCleanIsoCode(
                                g.defaultCurrency,
                              ),
                            ),
                          )
                          .toList(growable: false),
                      searchHintText:
                          context.tr('搜索分组名称...', 'Search group name…'),
                    );
                    if (picked != null) {
                      cubit.selectAndActivateGroup(picked.value);
                    }
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildGovernanceTabsBar(
    GroupsBooksCubit cubit,
    GroupsBooksGovernanceState state,
  ) {
    final List<(GroupsBooksManageTab, String)> tabs =
        <(GroupsBooksManageTab, String)>[
      (GroupsBooksManageTab.groups, context.tr('财务分组', 'Groups')),
      (GroupsBooksManageTab.members, context.tr('成员协作', 'Members')),
      (GroupsBooksManageTab.books, context.tr('正常账本', 'Books')),
      (GroupsBooksManageTab.booksRecycleBin, context.tr('账本回收站', 'Trash')),
    ];

    return HigSegmentedControl<GroupsBooksManageTab>(
      key: const ValueKey<String>('groups_books_tabs_wrap'),
      selectedValue: state.activeTab,
      onChanged: cubit.selectTab,
      items: <HigSegmentItem<GroupsBooksManageTab>>[
        for (final (GroupsBooksManageTab tab, String label) in tabs)
          HigSegmentItem<GroupsBooksManageTab>(
            value: tab,
            label: label,
            itemKey: ValueKey<String>('groups_books_tab_${tab.storageCode}'),
          ),
      ],
    );
  }

  Widget _buildGroupsListSection({
    required GroupsBooksCubit cubit,
    required GroupsBooksGovernanceState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    if (state.groups.isEmpty) {
      return _EmptySectionCard(
        cardKey: const ValueKey<String>('groups_empty_card'),
        title: context.tr('暂无可访问的财务分组', 'No Financial Groups'),
        subtitle: context.tr(
          '点击上方「新建分组」即可创建独立财务分组并自动成为管理员。',
          'Tap "New Group" above to create a financial group and become its admin.',
        ),
        surfaces: surfaces,
      );
    }

    return Column(
      key: const ValueKey<String>('view_2_1_groups_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: state.groups.map((FortuneGroupDetailVo group) {
        final GroupCapabilities caps =
            cubit.authorizer.capabilitiesForGroup(group.roleType);
        final bool isPersonalDefault =
            state.personalDefaultGroupId == group.groupId;
        final bool isActiveSelected =
            state.selectedGroup?.groupId == group.groupId;

        final bool canSetDefault =
            !state.isMutating && caps.canSetDefaultGroup && !isPersonalDefault;
        final bool canEditGroup =
            !state.isMutating && caps.groupOwnerPermission;
        final bool canToggleEnable = !state.isMutating &&
            caps.groupOwnerPermission &&
            !(group.enable && isPersonalDefault);
        final bool canDeleteGroup = !state.isMutating &&
            caps.groupOwnerPermission &&
            !isPersonalDefault;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: DecoratedBox(
            key: ValueKey<String>('group_card_${group.groupId}'),
            decoration: BoxDecoration(
              color: surfaces.cardPrimary,
              borderRadius: BorderRadius.circular(20.0),
              border: Border.all(
                color: isActiveSelected
                    ? semantic.focusBlue.foreground
                    : surfaces.cardDivider,
                width: isActiveSelected ? 1.5 : 1.0,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 6.0,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      BalancedCjkLabel(
                        '${group.groupName} (${group.defaultCurrency})',
                        style: textStyles.cardTitle(color: surfaces.primaryInk),
                      ),
                      Wrap(
                        spacing: 6.0,
                        runSpacing: 6.0,
                        children: <Widget>[
                          _StatusPillBadge(
                            label: context.tr(
                              '角色：${group.roleType?.labelZh ?? group.roleTypeDesc}',
                              'Role: ${group.roleType?.labelForLocale(context.languageCode) ?? context.trMsg(group.roleTypeDesc)}',
                            ),
                            card: group.roleType == GroupRole.owner
                                ? semantic.focusBlue
                                : semantic.neutralGraphite,
                          ),
                          if (isPersonalDefault)
                            _StatusPillBadge(
                              label: context.tr('个人默认组', 'Personal Default'),
                              card: semantic.systemSuccessTeal,
                            ),
                          _StatusPillBadge(
                            label: group.enable
                                ? context.tr('已启用', 'Active')
                                : context.tr('已停用', 'Disabled'),
                            card: group.enable
                                ? semantic.systemSuccessTeal
                                : semantic.pendingAmber,
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (group.defaultBookName.isNotEmpty ||
                      group.remark.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 6.0),
                    Text(
                      <String>[
                        if (group.defaultBookName.isNotEmpty)
                          context.tr(
                            '组默认账本：${group.defaultBookName}',
                            'Default Book: ${group.defaultBookName}',
                          ),
                        if (group.remark.isNotEmpty)
                          context.tr('备注：${group.remark}', 'Note: ${group.remark}'),
                      ].join(' · '),
                      style: TextStyle(
                        fontSize: 12.0,
                        color: surfaces.secondaryInk,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12.0),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: <Widget>[
                      HigButton(
                        key: ValueKey<String>(
                          'group_activate_btn_${group.groupId}',
                        ),
                        label: isActiveSelected
                            ? context.tr('当前活跃组', 'Active Group')
                            : context.tr('切换至此组', 'Switch Here'),
                        variant: HigButtonVariant.secondary,
                        onPressed: isActiveSelected
                            ? null
                            : () => cubit.selectAndActivateGroup(group.groupId),
                      ),
                      HigButton(
                        key: ValueKey<String>(
                          'group_set_default_btn_${group.groupId}',
                        ),
                        label: isPersonalDefault
                            ? context.tr('已是默认组', 'Default Group')
                            : context.tr('设为默认组', 'Set Default'),
                        variant: HigButtonVariant.secondary,
                        onPressed: canSetDefault
                            ? () => cubit.setPersonalDefaultGroup(group)
                            : null,
                      ),
                      HigButton(
                        key: ValueKey<String>(
                          'group_edit_btn_${group.groupId}',
                        ),
                        label: context.tr('编辑分组', 'Edit'),
                        variant: HigButtonVariant.secondary,
                        onPressed: canEditGroup
                            ? () => cubit.openModifyGroupModal(group)
                            : null,
                      ),
                      HigButton(
                        key: ValueKey<String>(
                          'group_toggle_enable_btn_${group.groupId}',
                        ),
                        label: group.enable
                            ? context.tr('停用分组', 'Disable')
                            : context.tr('启用分组', 'Enable'),
                        variant: HigButtonVariant.secondary,
                        onPressed: canToggleEnable
                            ? () => cubit.toggleGroupEnable(
                                  group,
                                  nextEnable: !group.enable,
                                )
                            : null,
                      ),
                      HigButton(
                        key: ValueKey<String>(
                          'group_delete_btn_${group.groupId}',
                        ),
                        label: context.tr('删除分组', 'Delete'),
                        variant: HigButtonVariant.danger,
                        onPressed: canDeleteGroup
                            ? () => cubit.openDeleteGroupConfirmModal(group)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(growable: false),
    );
  }

  Widget _buildMembersSection({
    required BuildContext context,
    required GroupsBooksCubit cubit,
    required GroupsBooksGovernanceState state,
    required GroupCapabilities groupCaps,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    final bool isOwner = groupCaps.groupOwnerPermission;
    final ActiveScopeState scopeState = context.watch<ActiveScopeCubit>().state;
    final int? currentUserId = scopeState.snapshot.userId;
    final String currentUsername = scopeState.username;

    return Column(
      key: const ValueKey<String>('view_2_2_members_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DecoratedBox(
          key: const ValueKey<String>('members_invite_card'),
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
                  isOwner
                      ? context.tr('邀请成员加入当前分组', 'Invite Member to Group')
                      : context.tr('邀请成员（仅本分组管理员可用）', 'Invite Member (Group Admin Only)'),
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                const SizedBox(height: 10.0),
                HigCupertinoTextFieldRow(
                  textFieldKey:
                      const ValueKey<String>('member_invite_username_field'),
                  controller: _inviteUsernameCtrl,
                  enabled: isOwner && !state.isMutating,
                  label: context.tr('受邀用户名', 'Username'),
                  hintText: context.tr('输入已注册成员的登录用户名', 'Enter registered username'),
                  useInsetBackground: true,
                ),
                const SizedBox(height: 10.0),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 8.0,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    for (final GroupRoleOptionDto opt in state.roleTypeOptions)
                      HigActionChip(
                        key: ValueKey<String>(
                          'member_invite_role_chip_${opt.roleTypeCode}',
                        ),
                        label: opt.label,
                        selected: _inviteRoleType == opt.roleTypeCode,
                        onTap: (isOwner && !state.isMutating)
                            ? () => setState(
                                  () => _inviteRoleType = opt.roleTypeCode,
                                )
                            : null,
                      ),
                    HigButton(
                      key: const ValueKey<String>('member_invite_submit_btn'),
                      label: context.tr('发送邀请', 'Send Invite'),
                      onPressed: (isOwner &&
                              !state.isMutating &&
                              _inviteUsernameCtrl.text.trim().isNotEmpty)
                          ? () => _submitInvite(cubit)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12.0),
        if (state.members.isEmpty)
          _EmptySectionCard(
            cardKey: const ValueKey<String>('members_empty_card'),
            title: context.tr('暂无协作成员记录', 'No Members Found'),
            subtitle: context.tr(
              '分组成员将在此处展示角色与协作关系。',
              'Group members and collaboration roles will appear here.',
            ),
            surfaces: surfaces,
          )
        else
          ...state.members.map((FortuneGroupMemberVo member) {
            final bool isSelf = member.isCurrentLoginUser(
              currentUserId: currentUserId,
              currentUsername: currentUsername,
            );
            final bool canRemoveMember =
                isOwner && !isSelf && !state.isMutating;

            return Padding(
              padding: const EdgeInsets.only(bottom: 10.0),
              child: DecoratedBox(
                key: ValueKey<String>(
                  'member_card_${member.userGroupRelationId}',
                ),
                decoration: BoxDecoration(
                  color: surfaces.cardPrimary,
                  borderRadius: BorderRadius.circular(20.0),
                  border: Border.all(color: surfaces.cardDivider),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Wrap(
                    spacing: 12.0,
                    runSpacing: 8.0,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Wrap(
                            spacing: 6.0,
                            runSpacing: 4.0,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Text(
                                '${member.displayName} (@${member.username})',
                                style: TextStyle(
                                  fontSize: 14.0,
                                  fontWeight: FontWeight.w700,
                                  color: surfaces.primaryInk,
                                ),
                              ),
                              _StatusPillBadge(
                                label: member.roleType != null
                                    ? member.roleType!
                                        .labelForLocale(context.languageCode)
                                    : (member.roleTypeDesc.isNotEmpty
                                        ? context.trMsg(member.roleTypeDesc)
                                        : context.tr('成员', 'Member')),
                                card: member.roleType == GroupRole.owner
                                    ? semantic.focusBlue
                                    : semantic.neutralGraphite,
                              ),
                              if (isSelf)
                                _StatusPillBadge(
                                  label: context.tr('当前登录本人', 'You'),
                                  card: semantic.systemSuccessTeal,
                                ),
                            ],
                          ),

                        ],
                      ),
                      HigButton(
                        key: ValueKey<String>(
                          'member_remove_btn_${member.userGroupRelationId}',
                        ),
                        label: isSelf
                            ? context.tr('本人不可移除', 'Cannot Remove Self')
                            : context.tr('移除成员', 'Remove'),
                        variant: HigButtonVariant.danger,
                        onPressed: canRemoveMember
                            ? () => cubit.openRemoveMemberFallbackModal(member)
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildActiveBooksSection({
    required GroupsBooksCubit cubit,
    required GroupsBooksGovernanceState state,
    required FortuneGroupDetailVo? selectedGroup,
    required BookCapabilities bookCaps,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    final bool canCreateOrEditBook =
        !state.isMutating && bookCaps.bookActorPermission;
    final bool isBookOwner = !state.isMutating && bookCaps.bookOwnerPermission;

    return Column(
      key: const ValueKey<String>('view_2_3_active_books_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            BalancedCjkLabel(
              context.tr(
                '本分组正常账本列表 (${state.activeBooks.length})',
                'Active Books (${state.activeBooks.length})',
              ),
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            HigButton(
              key: const ValueKey<String>('books_open_create_modal_btn'),
              label: context.tr('新建账本', 'New Book'),
              onPressed: canCreateOrEditBook ? cubit.openCreateBookModal : null,
            ),
          ],
        ),
        if (state.editingBook != null) ...<Widget>[
          const SizedBox(height: 12.0),
          _BookModifyEditorCard(
            key: ValueKey<String>(
              'book_modify_editor_${state.editingBook!.bookId}',
            ),
            book: state.editingBook!,
            enabledAccounts: state.enabledAccountsInGroup,
            currencyTemplates: state.currencyTemplates,
            isMutating: state.isMutating,
            canEdit: bookCaps.bookActorPermission,
            onCancel: cubit.cancelEditingBook,
            onSave: cubit.saveBookModification,
          ),
        ],
        const SizedBox(height: 12.0),
        if (state.activeBooks.isEmpty)
          _EmptySectionCard(
            cardKey: const ValueKey<String>('active_books_empty_card'),
            title: context.tr('当前分组暂无正常账本', 'No Active Books'),
            subtitle: context.tr(
              '管理员或协作者可点击「新建账本」创建（新建默认启用）。',
              'Admins or collaborators can tap "New Book" to create one.',
            ),
            surfaces: surfaces,
          )
        else
          ...state.activeBooks.map((FortuneBookDetailVo book) {
            final int? activeScopeBookId =
                context.watch<ActiveScopeCubit>().state.snapshot.bookId;
            final bool isCurrentActiveBook = activeScopeBookId == book.bookId;
            final bool isGroupDefaultBook =
                selectedGroup?.defaultBookId == book.bookId;
            final bool canRecycleThisBook =
                canCreateOrEditBook && !isGroupDefaultBook;
            final bool canSetDefaultBook =
                isBookOwner && !isGroupDefaultBook && book.enable;
            final bool canToggleBookEnable =
                isBookOwner && !(book.enable && isGroupDefaultBook);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: HigGroupedSectionCard(
                key: ValueKey<String>('book_card_${book.bookId}'),
                child: HigCupertinoPressableRow(
                  rowKey: ValueKey<String>('book_card_tap_row_${book.bookId}'),
                  semanticsLabel: isCurrentActiveBook
                      ? context.tr('${book.bookName}（当前使用中）', '${book.bookName} (In Use)')
                      : context.tr('切换至账本 ${book.bookName}', 'Switch to ${book.bookName}'),
                  onTap: (!isCurrentActiveBook && book.enable)
                      ? () => cubit.activateBookInCurrentGroup(book)
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16.0, 14.0, 10.0, 14.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Wrap(
                                spacing: 6.0,
                                runSpacing: 6.0,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  BalancedCjkLabel(
                                    '${book.bookName} (${FbCurrencyDisplayHelper.extractCleanIsoCode(book.defaultCurrency)})',
                                    style: textStyles.cardTitle(
                                      color: surfaces.primaryInk,
                                    ),
                                  ),
                                  if (isCurrentActiveBook)
                                    _StatusPillBadge(
                                      label: context.tr('当前使用中', 'In Use'),
                                      card: semantic.systemSuccessTeal,
                                    ),
                                  if (isGroupDefaultBook)
                                    _StatusPillBadge(
                                      label: context.tr('默认账本', 'Default'),
                                      card: semantic.focusBlue,
                                    ),
                                  if (!book.enable)
                                    _StatusPillBadge(
                                      label: context.tr('已停用', 'Disabled'),
                                      card: semantic.pendingAmber,
                                    ),
                                  if (book.hasBillsOrOrders)
                                    _StatusPillBadge(
                                      label: context.tr('已锁币种', 'Currency Locked'),
                                      card: semantic.neutralGraphite,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6.0),
                              Text(
                                _formatFourDefaultAccountsSummary(
                                  book,
                                  state.enabledAccountsInGroup,
                                  english: context.isEn,
                                ),
                                key: ValueKey<String>(
                                  'book_default_accounts_summary_${book.bookId}',
                                ),
                                style: TextStyle(
                                  fontSize: 12.0,
                                  color: surfaces.secondaryInk,
                                ),
                              ),
                              if (book.remark.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 4.0),
                                Text(
                                  context.tr('备注：${book.remark}', 'Note: ${book.remark}'),
                                  style: TextStyle(
                                    fontSize: 12.0,
                                    color: surfaces.mutedInk,
                                  ),
                                ),
                              ],
                              if (!isCurrentActiveBook && book.enable) ...<Widget>[
                                const SizedBox(height: 4.0),
                                Text(
                                  context.tr('轻点卡片即可切换至此账本', 'Tap card to switch to this book'),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: semantic.focusBlue.foreground,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 4.0),
                        HigIconButton(
                          key: ValueKey<String>(
                            'book_more_actions_btn_${book.bookId}',
                          ),
                          icon: Icons.more_horiz_rounded,
                          semanticsLabel: context.tr(
                            '账本更多操作 ${book.bookName}',
                            'More actions for ${book.bookName}',
                          ),
                          onPressed: () => _openBookActionsBottomSheet(
                            context: context,
                            cubit: cubit,
                            book: book,
                            isCurrentActiveBook: isCurrentActiveBook,
                            isGroupDefaultBook: isGroupDefaultBook,
                            canCreateOrEditBook: canCreateOrEditBook,
                            canSetDefaultBook: canSetDefaultBook,
                            canToggleBookEnable: canToggleBookEnable,
                            canRecycleThisBook: canRecycleThisBook,
                            surfaces: surfaces,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Future<void> _openBookActionsBottomSheet({
    required BuildContext context,
    required GroupsBooksCubit cubit,
    required FortuneBookDetailVo book,
    required bool isCurrentActiveBook,
    required bool isGroupDefaultBook,
    required bool canCreateOrEditBook,
    required bool canSetDefaultBook,
    required bool canToggleBookEnable,
    required bool canRecycleThisBook,
    required FortuneSurfacePalette surfaces,
  }) async {
    await showFbAdaptivePickerOverlay<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 20.0),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: BalancedCjkLabel(
                        book.bookName,
                        style: TextStyle(
                          fontSize: 16.0,
                          fontWeight: FontWeight.w700,
                          color: surfaces.primaryInk,
                        ),
                      ),
                    ),
                    HigSheetCloseButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 12.0),
                if (!isCurrentActiveBook && book.enable) ...<Widget>[
                  HigButton(
                    key: ValueKey<String>('book_activate_btn_${book.bookId}'),
                    label: sheetCtx.tr('切换为当前账本', 'Set as Active Book'),
                    variant: HigButtonVariant.secondary,
                    expandFullWidth: true,
                    onPressed: () {
                      Navigator.of(sheetCtx).pop();
                      cubit.activateBookInCurrentGroup(book);
                    },
                  ),
                  const SizedBox(height: 8.0),
                ],
                HigButton(
                  key: ValueKey<String>('book_edit_btn_${book.bookId}'),
                  label: sheetCtx.tr('默认收支账户', 'Default Accounts & Edit'),
                  variant: HigButtonVariant.secondary,
                  expandFullWidth: true,
                  onPressed: canCreateOrEditBook
                      ? () {
                          Navigator.of(sheetCtx).pop();
                          cubit.startEditingBook(book);
                        }
                      : null,
                ),
                const SizedBox(height: 8.0),
                HigButton(
                  key: ValueKey<String>('book_set_default_btn_${book.bookId}'),
                  label: isGroupDefaultBook
                      ? sheetCtx.tr('已是分组默认账本', 'Group Default Book')
                      : sheetCtx.tr('设为分组默认账本', 'Set as Group Default'),
                  variant: HigButtonVariant.secondary,
                  expandFullWidth: true,
                  onPressed: canSetDefaultBook
                      ? () {
                          Navigator.of(sheetCtx).pop();
                          cubit.setGroupDefaultBook(book);
                        }
                      : null,
                ),
                const SizedBox(height: 8.0),
                HigButton(
                  key: ValueKey<String>(
                    'book_toggle_enable_btn_${book.bookId}',
                  ),
                  label: book.enable
                      ? sheetCtx.tr('停用账本', 'Disable Book')
                      : sheetCtx.tr('启用账本', 'Enable Book'),
                  variant: HigButtonVariant.secondary,
                  expandFullWidth: true,
                  onPressed: canToggleBookEnable
                      ? () {
                          Navigator.of(sheetCtx).pop();
                          cubit.toggleBookEnable(
                            book,
                            nextEnable: !book.enable,
                          );
                        }
                      : null,
                ),
                const SizedBox(height: 8.0),
                HigButton(
                  key: ValueKey<String>('book_recycle_btn_${book.bookId}'),
                  label: sheetCtx.tr('移入回收站', 'Move to Trash'),
                  variant: HigButtonVariant.danger,
                  expandFullWidth: true,
                  onPressed: canRecycleThisBook
                      ? () {
                          Navigator.of(sheetCtx).pop();
                          cubit.moveBookToRecycleBin(book);
                        }
                      : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRecycleBinBooksSection({
    required GroupsBooksCubit cubit,
    required GroupsBooksGovernanceState state,
    required BookCapabilities bookCaps,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    final bool canRestore = !state.isMutating && bookCaps.canMoveOrRestoreBookRecycle;
    // 【G-M2-03 红线】账本回收站彻底删除 (`DELETE /fortune/book/base/{bookId}/remove`) 仅限 OWNER=1 (`bookOwnerPermission`)！
    final bool canHardDelete = !state.isMutating && bookCaps.canHardDeleteBook;

    if (state.recycledBooks.isEmpty) {
      return _EmptySectionCard(
        cardKey: const ValueKey<String>('recycle_books_empty_card'),
        title: context.tr('账本回收站为空', 'Book Trash Is Empty'),
        subtitle: context.tr(
          '移入回收站的账本可由管理员/协作者恢复，仅本组管理员可执行彻底删除。',
          'Trashed books can be restored by admins or collaborators; permanent deletion requires Group Admin.',
        ),
        surfaces: surfaces,
      );
    }

    return Column(
      key: const ValueKey<String>('view_2_3_recycle_books_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: state.recycledBooks.map((FortuneBookDetailVo book) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: DecoratedBox(
            key: ValueKey<String>('recycled_book_card_${book.bookId}'),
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
                    spacing: 8.0,
                    runSpacing: 6.0,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      BalancedCjkLabel(
                        '${book.bookName} (${book.defaultCurrency})',
                        style: textStyles.cardTitle(color: surfaces.primaryInk),
                      ),
                      _StatusPillBadge(
                        label: context.tr('已移入回收站', 'In Trash'),
                        card: semantic.pendingAmber,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12.0),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: <Widget>[
                      HigButton(
                        key: ValueKey<String>(
                          'book_restore_btn_${book.bookId}',
                        ),
                        label: context.tr('恢复账本', 'Restore'),
                        variant: HigButtonVariant.secondary,
                        onPressed: canRestore
                            ? () => cubit.restoreBookFromRecycleBin(book)
                            : null,
                      ),
                      HigButton(
                        key: ValueKey<String>(
                          'book_hard_delete_btn_${book.bookId}',
                        ),
                        label: context.tr('彻底删除', 'Delete Permanently'),
                        variant: HigButtonVariant.danger,
                        onPressed: canHardDelete
                            ? () => cubit.hardDeleteBookFromRecycleBin(book)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(growable: false),
    );
  }

  static String _formatFourDefaultAccountsSummary(
    FortuneBookDetailVo book,
    List<EnabledAccountOptionDto> accounts, {
    bool english = false,
  }) {
    String labelFor(int? id, String voFallbackName) {
      if (id == null) {
        return english ? 'Unbound' : '未绑定';
      }
      for (final EnabledAccountOptionDto acc in accounts) {
        if (acc.accountId == id) {
          return acc.accountName;
        }
      }
      return voFallbackName.isNotEmpty
          ? voFallbackName
          : (english ? 'Bound' : '已绑定账户');
    }

    if (english) {
      return 'Exp: ${labelFor(book.defaultExpenseAccountId, book.defaultExpenseAccountName)} · '
          'Inc: ${labelFor(book.defaultIncomeAccountId, book.defaultIncomeAccountName)} · '
          'Out: ${labelFor(book.defaultTransferOutAccountId, book.defaultTransferOutAccountName)} · '
          'In: ${labelFor(book.defaultTransferInAccountId, book.defaultTransferInAccountName)}';
    }
    return '默认支出：${labelFor(book.defaultExpenseAccountId, book.defaultExpenseAccountName)} · '
        '默认收入：${labelFor(book.defaultIncomeAccountId, book.defaultIncomeAccountName)} · '
        '默认转出：${labelFor(book.defaultTransferOutAccountId, book.defaultTransferOutAccountName)} · '
        '默认转入：${labelFor(book.defaultTransferInAccountId, book.defaultTransferInAccountName)}';
  }
}

/// 页内账本编辑与四向默认账户完整保真回传编辑器（`PUT /fortune/book/base/modify`）。
///
/// 【工程约束 / 防误报】
/// 服务端 `FortuneBookService.modify` 执行全量属性更新，仅修改 `bookName` 时若漏传 4 个默认账户 ID 会导致原有绑定被清空为 `null`！
/// 本组件在 `initState` 与 `didUpdateWidget` 中 100% 完整水合原账本的 `defaultExpenseAccountId / defaultIncomeAccountId / defaultTransferOutAccountId / defaultTransferInAccountId / sort / remark / enable`，
/// 并在保存时通过 `FortuneBookModifyCommand` 11 字段完整回传。
class _BookModifyEditorCard extends StatefulWidget {
  const _BookModifyEditorCard({
    required this.book,
    required this.enabledAccounts,
    required this.currencyTemplates,
    required this.isMutating,
    required this.canEdit,
    required this.onCancel,
    required this.onSave,
    super.key,
  });

  final FortuneBookDetailVo book;
  final List<EnabledAccountOptionDto> enabledAccounts;
  final List<SelectOptionDto> currencyTemplates;
  final bool isMutating;
  final bool canEdit;
  final VoidCallback onCancel;
  final Future<void> Function(FortuneBookModifyCommand command) onSave;

  @override
  State<_BookModifyEditorCard> createState() => _BookModifyEditorCardState();
}

class _BookModifyEditorCardState extends State<_BookModifyEditorCard> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _sortCtrl;
  late final TextEditingController _remarkCtrl;

  late String _defaultCurrency;
  int? _expenseAccountId;
  int? _incomeAccountId;
  int? _transferOutAccountId;
  int? _transferInAccountId;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.book.bookName)
      ..addListener(_rebuild);
    _sortCtrl = TextEditingController(
      text: widget.book.sort == null ? '' : '${widget.book.sort}',
    );
    _remarkCtrl = TextEditingController(text: widget.book.remark)
      ..addListener(_rebuild);
    _hydrateFromBook(widget.book);
  }

  @override
  void didUpdateWidget(covariant _BookModifyEditorCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.book.bookId != widget.book.bookId) {
      _nameCtrl.text = widget.book.bookName;
      _sortCtrl.text = widget.book.sort == null ? '' : '${widget.book.sort}';
      _remarkCtrl.text = widget.book.remark;
      _hydrateFromBook(widget.book);
    }
  }

  void _hydrateFromBook(FortuneBookDetailVo b) {
    _defaultCurrency = b.defaultCurrency;
    _expenseAccountId = b.defaultExpenseAccountId;
    _incomeAccountId = b.defaultIncomeAccountId;
    _transferOutAccountId = b.defaultTransferOutAccountId;
    _transferInAccountId = b.defaultTransferInAccountId;
  }

  void _rebuild() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _nameCtrl
      ..removeListener(_rebuild)
      ..dispose();
    _sortCtrl.dispose();
    _remarkCtrl
      ..removeListener(_rebuild)
      ..dispose();
    super.dispose();
  }

  bool get _canSubmit {
    if (!widget.canEdit || widget.isMutating) {
      return false;
    }
    final String cleanName = _nameCtrl.text.trim();
    if (cleanName.isEmpty || cleanName.runes.length > 50) {
      return false;
    }
    if (_remarkCtrl.text.trim().runes.length > 512) {
      return false;
    }
    return _defaultCurrency.trim().isNotEmpty;
  }

  Future<void> _handleSave() async {
    if (!_canSubmit) {
      return;
    }
    final String rawSort = _sortCtrl.text.trim();
    final int? parsedSort =
        rawSort.isEmpty ? widget.book.sort : int.tryParse(rawSort);

    final FortuneBookModifyCommand cmd = FortuneBookModifyCommand(
      bookId: widget.book.bookId,
      groupId: widget.book.groupId,
      bookName: _nameCtrl.text.trim(),
      defaultCurrency: widget.book.hasBillsOrOrders
          ? widget.book.defaultCurrency
          : _defaultCurrency,
      defaultExpenseAccountId: _expenseAccountId,
      defaultIncomeAccountId: _incomeAccountId,
      defaultTransferOutAccountId: _transferOutAccountId,
      defaultTransferInAccountId: _transferInAccountId,
      sort: parsedSort,
      remark: _remarkCtrl.text.trim(),
      enable: widget.book.enable,
    );

    try {
      await widget.onSave(cmd);
    } on Object {
      // 错误横幅已由 Cubit 承载
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final List<String> currencyCandidates = <String>{
      widget.book.defaultCurrency,
      'CNY',
      'USD',
      'EUR',
      'HKD',
      for (final SelectOptionDto opt in widget.currencyTemplates)
        opt.currencyCode,
    }.toList(growable: false);

    return DecoratedBox(
      key: const ValueKey<String>('book_modify_editor_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(
          color: semantic.focusBlue.foreground,
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              context.tr(
                '默认收支账户与账本设置：${widget.book.bookName}',
                'Default Accounts & Book Settings: ${widget.book.bookName}',
              ),
              style: TextStyle(
                fontSize: 15.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 12.0),
            HigCupertinoTextFieldRow(
              textFieldKey: const ValueKey<String>('book_modify_name_field'),
              controller: _nameCtrl,
              enabled: !widget.isMutating && widget.canEdit,
              label: context.tr('账本名称', 'Book Name'),
              hintText: context.tr('输入账本名称', 'Enter book name'),
              useInsetBackground: true,
            ),
            const SizedBox(height: 12.0),
            if (widget.book.hasBillsOrOrders)
              DecoratedBox(
                key: const ValueKey<String>(
                  'book_modify_locked_currency_badge',
                ),
                decoration: BoxDecoration(
                  color: surfaces.disabledContainer,
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Text(
                    context.tr(
                      '账本默认币种（已有流水/单据只读锁定）：${widget.book.defaultCurrency}',
                      'Base Currency (Locked by existing entries): ${widget.book.defaultCurrency}',
                    ),
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w700,
                      color: surfaces.disabledForeground,
                    ),
                  ),
                ),
              )
            else ...<Widget>[
              FbPickerSummaryRow(
                key: const ValueKey<String>('book_modify_currency_picker_row'),
                label: context.tr('账本默认币种', 'Base Currency'),
                summaryText: FbCurrencyDisplayHelper.formatDisplayLabel(
                  rawCode: _defaultCurrency,
                  languageCode: context.languageCode,
                ),
                onTap: widget.isMutating
                    ? null
                    : () async {
                        final List<String> sortedCodes =
                            FbCurrencyDisplayHelper.sortOptionsCommonFirst<
                                String>(
                          options: currencyCandidates,
                          wireCodeOf: (String c) => c,
                        );
                        final FbPickerOption<String>? picked =
                            await FbSearchablePickerSheet.showSingle<String>(
                          context: context,
                          title: context.tr('选择账本默认币种', 'Select Base Currency'),
                          initialSelectedValue: _defaultCurrency,
                          options: sortedCodes
                              .map(
                                (String c) => FbPickerOption<String>(
                                  value: c,
                                  label:
                                      FbCurrencyDisplayHelper.formatDisplayLabel(
                                    rawCode: c,
                                    languageCode: context.languageCode,
                                  ),
                                  groupLabel: FbCurrencyDisplayHelper
                                          .isCommonCurrency(c)
                                      ? context.tr('常用币种', 'Common Currencies')
                                      : context.tr('更多币种', 'More Currencies'),
                                  searchKeywords: FbCurrencyDisplayHelper
                                      .buildSearchKeywords(rawCode: c),
                                ),
                              )
                              .toList(growable: false),
                          searchHintText:
                              context.tr('搜索货币代码或中文名...', 'Search currency code or name…'),
                        );
                        if (picked != null && mounted) {
                          setState(() => _defaultCurrency = picked.value);
                        }
                      },
              ),
            ],
            const SizedBox(height: 12.0),
            _buildDefaultAccountSlotSelector(
              slot: DefaultBookAccountSlot.expense,
              selectedAccountId: _expenseAccountId,
              onSelect: (int? nextId) =>
                  setState(() => _expenseAccountId = nextId),
              surfaces: surfaces,
            ),
            const SizedBox(height: 10.0),
            _buildDefaultAccountSlotSelector(
              slot: DefaultBookAccountSlot.income,
              selectedAccountId: _incomeAccountId,
              onSelect: (int? nextId) =>
                  setState(() => _incomeAccountId = nextId),
              surfaces: surfaces,
            ),
            const SizedBox(height: 10.0),
            _buildDefaultAccountSlotSelector(
              slot: DefaultBookAccountSlot.transferOut,
              selectedAccountId: _transferOutAccountId,
              onSelect: (int? nextId) =>
                  setState(() => _transferOutAccountId = nextId),
              surfaces: surfaces,
            ),
            const SizedBox(height: 10.0),
            _buildDefaultAccountSlotSelector(
              slot: DefaultBookAccountSlot.transferIn,
              selectedAccountId: _transferInAccountId,
              onSelect: (int? nextId) =>
                  setState(() => _transferInAccountId = nextId),
              surfaces: surfaces,
            ),
            const SizedBox(height: 12.0),
            HigCupertinoTextFieldRow(
              textFieldKey: const ValueKey<String>('book_modify_remark_field'),
              controller: _remarkCtrl,
              enabled: !widget.isMutating && widget.canEdit,
              maxLines: 2,
              label: context.tr('账本备注', 'Note'),
              hintText: context.tr('选填，输入账本用途说明', 'Optional book note'),
              useInsetBackground: true,
            ),
            const SizedBox(height: 14.0),
            Wrap(
              spacing: 10.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigButton(
                  key: const ValueKey<String>('book_modify_save_btn'),
                  label: widget.isMutating
                      ? context.tr('正在保存账本', 'Saving…')
                      : context.tr('保存账本修改', 'Save Changes'),
                  isBlindHighFrequency: true,
                  onPressed: _canSubmit ? _handleSave : null,
                ),
                HigButton(
                  key: const ValueKey<String>('book_modify_cancel_btn'),
                  label: context.tr('取消编辑', 'Cancel'),
                  variant: HigButtonVariant.secondary,
                  onPressed: widget.isMutating ? null : widget.onCancel,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultAccountSlotSelector({
    required DefaultBookAccountSlot slot,
    required int? selectedAccountId,
    required ValueChanged<int?> onSelect,
    required FortuneSurfacePalette surfaces,
  }) {
    final List<EnabledAccountOptionDto> eligible = widget.enabledAccounts
        .where(
          (EnabledAccountOptionDto a) =>
              a.supportsSlot(slot) || a.accountId == selectedAccountId,
        )
        .toList(growable: false);

    String summary = context.tr('未绑定', 'Unbound');
    EnabledAccountOptionDto? selectedAcc;
    if (selectedAccountId != null) {
      for (final EnabledAccountOptionDto acc in eligible) {
        if (acc.accountId == selectedAccountId) {
          selectedAcc = acc;
          summary =
              '${acc.accountName} · ${FbCurrencyDisplayHelper.extractCleanIsoCode(acc.currencyCode)}';
          break;
        }
      }
    }

    return FbPickerSummaryRow(
      key: ValueKey<String>('book_modify_slot_${slot.jsonFieldKey}_picker'),
      label: slot.labelForLocale(context.languageCode),
      leadingWidget: selectedAcc == null
          ? null
          : FbAccountBrandAvatar(
              icon: selectedAcc.icon,
              accountName: selectedAcc.accountName,
              cardNo: selectedAcc.cardNo,
              accountTypeCode: selectedAcc.accountType.code,
            ),
      placeholder: selectedAccountId == null,
      summaryText: summary,
      onTap: widget.isMutating
          ? null
          : () async {
              final FbPickerOption<int>? picked =
                  await FbSearchablePickerSheet.showSingle<int>(
                context: context,
                title: context.tr('选择${slot.labelZh}', 'Select ${slot.labelEn}'),
                initialSelectedValue: selectedAccountId,
                allowClear: true,
                clearLabel: context.tr('未绑定（清空）', 'Unbound (Clear)'),
                onCleared: () => onSelect(null),
                options: eligible
                    .map(
                      (EnabledAccountOptionDto acc) => FbPickerOption<int>(
                        value: acc.accountId,
                        label: acc.accountName,
                        groupLabel:
                            acc.accountType.labelForLocale(context.languageCode),
                        leadingWidget: FbAccountBrandAvatar(
                          icon: acc.icon,
                          accountName: acc.accountName,
                          cardNo: acc.cardNo,
                          accountTypeCode: acc.accountType.code,
                          dimension: 30.0,
                          squircleRadius: 8.0,
                        ),
                        trailingBadgeText:
                            FbCurrencyDisplayHelper.extractCleanIsoCode(
                          acc.currencyCode,
                        ),
                      ),
                    )
                    .toList(growable: false),
                searchHintText:
                    context.tr('搜索账户名称或币种...', 'Search account or currency…'),
              );
              if (picked != null) {
                onSelect(picked.value);
              }
            },
    );
  }
}

class _StatusPillBadge extends StatelessWidget {
  const _StatusPillBadge({
    required this.label,
    required this.card,
  });

  final String label;
  final SemanticColorCard card;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: card.tintSurface,
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: card.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.0,
            fontWeight: FontWeight.w700,
            color: card.foreground,
          ),
        ),
      ),
    );
  }
}

class _GovernanceNoticeBanner extends StatelessWidget {
  const _GovernanceNoticeBanner({
    required this.bannerKey,
    required this.message,
    required this.card,
  });

  final Key bannerKey;
  final String message;
  final SemanticColorCard card;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: bannerKey,
      decoration: BoxDecoration(
        color: card.tintSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: card.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Text(
          context.trMsg(message),
          style: TextStyle(
            fontSize: 12.0,
            fontWeight: FontWeight.w600,
            color: card.foreground,
          ),
        ),
      ),
    );
  }
}

class _EmptySectionCard extends StatelessWidget {
  const _EmptySectionCard({
    required this.cardKey,
    required this.title,
    required this.subtitle,
    required this.surfaces,
  });

  final Key cardKey;
  final String title;
  final String subtitle;
  final FortuneSurfacePalette surfaces;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: cardKey,
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: <Widget>[
            BalancedCjkLabel(
              title,
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.0,
                color: surfaces.secondaryInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

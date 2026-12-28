import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/groups_books/application/groups_books_cubit.dart';
import 'package:fortuneboot/features/groups_books/data/groups_books_models_and_service.dart';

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
            padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 36.0),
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
    final String roleText = selectedGroup?.roleType?.labelZh ?? '未选分组';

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
                      '分组、成员与账本',
                      style: textStyles.cardTitle(color: surfaces.primaryInk),
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      selectedGroup == null
                          ? '请选择或新建财务分组'
                          : '当前分组：${selectedGroup.groupName} (${selectedGroup.defaultCurrency}) · 本组身份：$roleText',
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
                  label: '新建分组',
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
                    final String roleTag = g.roleType?.labelZh ?? '';
                    final bool isDefault =
                        state.personalDefaultGroupId == g.groupId;
                    final String chipText = isDefault
                        ? '${g.groupName} · 默认 ($roleTag)'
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
                  label: '切换分组',
                  summaryText: selectedGroup == null
                      ? '请选择分组'
                      : '${selectedGroup.groupName} (${FbCurrencyDisplayHelper.extractCleanIsoCode(selectedGroup.defaultCurrency)})',
                  onTap: () async {
                    final FbPickerOption<int>? picked =
                        await FbSearchablePickerSheet.showSingle<int>(
                      context: context,
                      title: '切换财务分组',
                      initialSelectedValue: selectedGroup?.groupId,
                      options: state.groups
                          .map(
                            (FortuneGroupDetailVo g) => FbPickerOption<int>(
                              value: g.groupId,
                              label: g.groupName,
                              subtitle: g.roleType?.labelZh,
                              trailingBadgeText:
                                  FbCurrencyDisplayHelper.extractCleanIsoCode(
                                g.defaultCurrency,
                              ),
                            ),
                          )
                          .toList(growable: false),
                      searchHintText: '搜索分组名称...',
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
    const List<(GroupsBooksManageTab, String)> tabs =
        <(GroupsBooksManageTab, String)>[
      (GroupsBooksManageTab.groups, '财务分组'),
      (GroupsBooksManageTab.members, '成员协作'),
      (GroupsBooksManageTab.books, '正常账本'),
      (GroupsBooksManageTab.booksRecycleBin, '账本回收站'),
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
        title: '暂无可访问的财务分组',
        subtitle: '点击上方「新建分组」即可创建独立财务分组并自动成为管理员。',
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
                            label:
                                '角色：${group.roleType?.labelZh ?? group.roleTypeDesc}',
                            card: group.roleType == GroupRole.owner
                                ? semantic.focusBlue
                                : semantic.neutralGraphite,
                          ),
                          if (isPersonalDefault)
                            _StatusPillBadge(
                              label: '个人默认组',
                              card: semantic.systemSuccessTeal,
                            ),
                          _StatusPillBadge(
                            label: group.enable ? '已启用' : '已停用',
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
                          '组默认账本：${group.defaultBookName}',
                        if (group.remark.isNotEmpty) '备注：${group.remark}',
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
                        label: isActiveSelected ? '当前活跃组' : '切换至此组',
                        variant: HigButtonVariant.secondary,
                        onPressed: isActiveSelected
                            ? null
                            : () => cubit.selectAndActivateGroup(group.groupId),
                      ),
                      HigButton(
                        key: ValueKey<String>(
                          'group_set_default_btn_${group.groupId}',
                        ),
                        label: isPersonalDefault ? '已是默认组' : '设为默认组',
                        variant: HigButtonVariant.secondary,
                        onPressed: canSetDefault
                            ? () => cubit.setPersonalDefaultGroup(group)
                            : null,
                      ),
                      HigButton(
                        key: ValueKey<String>(
                          'group_edit_btn_${group.groupId}',
                        ),
                        label: '编辑分组',
                        variant: HigButtonVariant.secondary,
                        onPressed: canEditGroup
                            ? () => cubit.openModifyGroupModal(group)
                            : null,
                      ),
                      HigButton(
                        key: ValueKey<String>(
                          'group_toggle_enable_btn_${group.groupId}',
                        ),
                        label: group.enable ? '停用分组' : '启用分组',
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
                        label: '删除分组',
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
                  isOwner ? '邀请成员加入当前分组' : '邀请成员（仅本分组管理员可用）',
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                const SizedBox(height: 10.0),
                HigCupertinoTextFieldRow(
                  textFieldKey:
                      const ValueKey<String>('member_invite_username_field'),
                  controller: _inviteUsernameCtrl,
                  enabled: isOwner && !state.isMutating,
                  label: '受邀用户名',
                  hintText: '输入已注册成员的登录用户名',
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
                      label: '发送邀请',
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
            title: '暂无协作成员记录',
            subtitle: '分组成员将在此处展示角色与协作关系。',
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
                                label: member.roleTypeDesc.isNotEmpty
                                    ? member.roleTypeDesc
                                    : (member.roleType?.labelZh ?? '成员'),
                                card: member.roleType == GroupRole.owner
                                    ? semantic.focusBlue
                                    : semantic.neutralGraphite,
                              ),
                              if (isSelf)
                                _StatusPillBadge(
                                  label: '当前登录本人',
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
                        label: isSelf ? '本人不可移除' : '移除成员',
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
              '本分组正常账本列表 (${state.activeBooks.length})',
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            HigButton(
              key: const ValueKey<String>('books_open_create_modal_btn'),
              label: '新建账本',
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
            title: '当前分组暂无正常账本',
            subtitle: '管理员或协作者可点击「新建账本」创建（新建默认启用）。',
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
                      ? '${book.bookName}（当前使用中）'
                      : '切换至账本 ${book.bookName}',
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
                                      label: '当前使用中',
                                      card: semantic.systemSuccessTeal,
                                    ),
                                  if (isGroupDefaultBook)
                                    _StatusPillBadge(
                                      label: '默认账本',
                                      card: semantic.focusBlue,
                                    ),
                                  if (!book.enable)
                                    _StatusPillBadge(
                                      label: '已停用',
                                      card: semantic.pendingAmber,
                                    ),
                                  if (book.hasBillsOrOrders)
                                    _StatusPillBadge(
                                      label: '已锁币种',
                                      card: semantic.neutralGraphite,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6.0),
                              Text(
                                _formatFourDefaultAccountsSummary(
                                  book,
                                  state.enabledAccountsInGroup,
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
                                  '备注：${book.remark}',
                                  style: TextStyle(
                                    fontSize: 12.0,
                                    color: surfaces.mutedInk,
                                  ),
                                ),
                              ],
                              if (!isCurrentActiveBook && book.enable) ...<Widget>[
                                const SizedBox(height: 4.0),
                                Text(
                                  '轻点卡片即可切换至此账本',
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
                          semanticsLabel: '账本更多操作 ${book.bookName}',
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
                    label: '切换为当前账本',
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
                  label: '默认收支账户',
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
                  label:
                      isGroupDefaultBook ? '已是分组默认账本' : '设为分组默认账本',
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
                  label: book.enable ? '停用账本' : '启用账本',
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
                  label: '移入回收站',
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
        title: '账本回收站为空',
        subtitle: '移入回收站的账本可由管理员/协作者恢复，仅本组管理员可执行彻底删除。',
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
                        label: '已移入回收站',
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
                        label: '恢复账本',
                        variant: HigButtonVariant.secondary,
                        onPressed: canRestore
                            ? () => cubit.restoreBookFromRecycleBin(book)
                            : null,
                      ),
                      HigButton(
                        key: ValueKey<String>(
                          'book_hard_delete_btn_${book.bookId}',
                        ),
                        label: '彻底删除',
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
    List<EnabledAccountOptionDto> accounts,
  ) {
    String labelFor(int? id, String voFallbackName) {
      if (id == null) {
        return '未绑定';
      }
      for (final EnabledAccountOptionDto acc in accounts) {
        if (acc.accountId == id) {
          return acc.accountName;
        }
      }
      return voFallbackName.isNotEmpty ? voFallbackName : '已绑定账户';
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
              '默认收支账户与账本设置：${widget.book.bookName}',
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
              label: '账本名称',
              hintText: '输入账本名称',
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
                    '账本默认币种（已有流水/单据只读锁定）：${widget.book.defaultCurrency}',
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
                label: '账本默认币种',
                summaryText: FbCurrencyDisplayHelper.formatDisplayLabel(
                  rawCode: _defaultCurrency,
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
                          title: '选择账本默认币种',
                          initialSelectedValue: _defaultCurrency,
                          options: sortedCodes
                              .map(
                                (String c) => FbPickerOption<String>(
                                  value: c,
                                  label:
                                      FbCurrencyDisplayHelper.formatDisplayLabel(
                                    rawCode: c,
                                  ),
                                  groupLabel: FbCurrencyDisplayHelper
                                          .isCommonCurrency(c)
                                      ? '常用币种'
                                      : '更多币种',
                                  searchKeywords: FbCurrencyDisplayHelper
                                      .buildSearchKeywords(rawCode: c),
                                ),
                              )
                              .toList(growable: false),
                          searchHintText: '搜索货币代码或中文名...',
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
              label: '账本备注',
              hintText: '选填，输入账本用途说明',
              useInsetBackground: true,
            ),
            const SizedBox(height: 14.0),
            Wrap(
              spacing: 10.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigButton(
                  key: const ValueKey<String>('book_modify_save_btn'),
                  label: widget.isMutating ? '正在保存账本' : '保存账本修改',
                  isBlindHighFrequency: true,
                  onPressed: _canSubmit ? _handleSave : null,
                ),
                HigButton(
                  key: const ValueKey<String>('book_modify_cancel_btn'),
                  label: '取消编辑',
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

    String summary = '未绑定';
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
      label: slot.labelZh,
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
                title: '选择${slot.labelZh}',
                initialSelectedValue: selectedAccountId,
                allowClear: true,
                clearLabel: '未绑定（清空）',
                onCleared: () => onSelect(null),
                options: eligible
                    .map(
                      (EnabledAccountOptionDto acc) => FbPickerOption<int>(
                        value: acc.accountId,
                        label: acc.accountName,
                        groupLabel: acc.accountType.labelZh,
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
                searchHintText: '搜索账户名称或币种...',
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
          message,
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

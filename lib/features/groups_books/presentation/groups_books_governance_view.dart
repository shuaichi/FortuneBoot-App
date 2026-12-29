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
            context.t('groups_books.s_21423709');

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
                      context.t('groups_books.s_f7742aab'),
                      style: textStyles.cardTitle(color: surfaces.primaryInk),
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      selectedGroup == null
                          ? context.t('groups_books.s_69ed241d')
                          : context.t('groups_books.s_554f8c84', <String, Object?>{'p0': selectedGroup.groupName, 'p1': selectedGroup.defaultCurrency, 'p2': roleText}),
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
                  label: context.t('groups_books.s_d4aa2fad'),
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
                        ? context.t('groups_books.s_2303e1ad', <String, Object?>{'p0': g.groupName, 'p1': roleTag})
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
                  label: context.t('groups_books.s_00dc10ec'),
                  summaryText: selectedGroup == null
                      ? context.t('groups_books.s_63bf5b77')
                      : '${selectedGroup.groupName} (${FbCurrencyDisplayHelper.extractCleanIsoCode(selectedGroup.defaultCurrency)})',
                  onTap: () async {
                    final FbPickerOption<int>? picked =
                        await FbSearchablePickerSheet.showSingle<int>(
                      context: context,
                      title: context.t('groups_books.s_3ffd8ab4'),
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
                          context.t('groups_books.s_d8db4e29'),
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
    final GroupsBooksManageTab effectivePrimaryTab =
        state.activeTab == GroupsBooksManageTab.booksRecycleBin
            ? GroupsBooksManageTab.books
            : state.activeTab;
    final List<(GroupsBooksManageTab, String)> tabs =
        <(GroupsBooksManageTab, String)>[
      (GroupsBooksManageTab.groups, context.t('groups_books.tab_groups_short')),
      (
        GroupsBooksManageTab.members,
        context.t('groups_books.tab_members_short'),
      ),
      (GroupsBooksManageTab.books, context.t('groups_books.tab_books_short')),
    ];

    return HigSegmentedControl<GroupsBooksManageTab>(
      key: const ValueKey<String>('groups_books_tabs_wrap'),
      selectedValue: effectivePrimaryTab,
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
        title: context.t('groups_books.s_93ef0194'),
        subtitle: context.t('groups_books.s_87007e0b'),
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      HigSquircleIconBadge(
                        icon: Icons.folder_shared_rounded,
                        tone: isActiveSelected
                            ? HigBadgeTone.focusBlue
                            : HigBadgeTone.neutralSlate,
                      ),
                      const SizedBox(width: 10.0),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            BalancedCjkLabel(
                              '${group.groupName} (${group.defaultCurrency})',
                              style: textStyles.cardTitle(
                                color: surfaces.primaryInk,
                              ),
                            ),
                            const SizedBox(height: 3.0),
                            Text(
                              <String>[
                                context.t(
                                  'groups_books.s_8828bf94',
                                  <String, Object?>{
                                    'p0': group.roleType?.labelZh ??
                                        group.roleTypeDesc,
                                    'p1': group.roleType?.labelForLocale(
                                          context.languageCode,
                                        ) ??
                                        context.trMsg(group.roleTypeDesc),
                                  },
                                ),
                                if (group.defaultBookName.isNotEmpty)
                                  context.t(
                                    'groups_books.s_f62eb322',
                                    <String, Object?>{
                                      'p0': group.defaultBookName,
                                    },
                                  ),
                                if (group.remark.isNotEmpty)
                                  context.t(
                                    'groups_books.s_fc983b8e',
                                    <String, Object?>{'p0': group.remark},
                                  ),
                              ].join(' · '),
                              style: TextStyle(
                                fontSize: 12.0,
                                color: surfaces.secondaryInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8.0),
                      Wrap(
                        spacing: 6.0,
                        runSpacing: 4.0,
                        alignment: WrapAlignment.end,
                        children: <Widget>[
                          if (isActiveSelected)
                            _StatusPillBadge(
                              label: context.t('groups_books.s_686b37c2'),
                              card: semantic.focusBlue,
                            ),
                          if (isPersonalDefault)
                            _StatusPillBadge(
                              label: context
                                  .t('groups_books.group_badge_default_short'),
                              card: semantic.systemSuccessTeal,
                            ),
                          if (!group.enable)
                            _StatusPillBadge(
                              label: context.t('dictionaries.s_475ec81f'),
                              card: semantic.pendingAmber,
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12.0),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: isActiveSelected
                            ? HigButton(
                                key: ValueKey<String>(
                                  'group_edit_btn_${group.groupId}',
                                ),
                                label: context.t('groups_books.s_d643aebc'),
                                variant: HigButtonVariant.secondary,
                                expandFullWidth: true,
                                onPressed: canEditGroup
                                    ? () => cubit.openModifyGroupModal(group)
                                    : null,
                              )
                            : HigButton(
                                key: ValueKey<String>(
                                  'group_activate_btn_${group.groupId}',
                                ),
                                label: context.t('groups_books.s_5eda53bf'),
                                variant: HigButtonVariant.secondary,
                                expandFullWidth: true,
                                onPressed: () =>
                                    cubit.selectAndActivateGroup(group.groupId),
                              ),
                      ),
                      const SizedBox(width: 10.0),
                      Expanded(
                        child: HigButton(
                          key: ValueKey<String>(
                            'group_manage_sheet_btn_${group.groupId}',
                          ),
                          label: isActiveSelected
                              ? context
                                  .t('groups_books.group_more_actions_btn')
                              : context.t('groups_books.group_manage_btn'),
                          variant: HigButtonVariant.secondary,
                          expandFullWidth: true,
                          onPressed: () => _openGroupActionsBottomSheet(
                            context: context,
                            cubit: cubit,
                            group: group,
                            isActiveSelected: isActiveSelected,
                            isPersonalDefault: isPersonalDefault,
                            canSetDefault: canSetDefault,
                            canEditGroup: canEditGroup,
                            canToggleEnable: canToggleEnable,
                            canDeleteGroup: canDeleteGroup,
                            surfaces: surfaces,
                          ),
                        ),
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

  Future<void> _openGroupActionsBottomSheet({
    required BuildContext context,
    required GroupsBooksCubit cubit,
    required FortuneGroupDetailVo group,
    required bool isActiveSelected,
    required bool isPersonalDefault,
    required bool canSetDefault,
    required bool canEditGroup,
    required bool canToggleEnable,
    required bool canDeleteGroup,
    required FortuneSurfacePalette surfaces,
  }) async {
    await showFbAdaptivePickerOverlay<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return Padding(
          key: ValueKey<String>('group_actions_sheet_${group.groupId}'),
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
                        sheetCtx.t(
                          'groups_books.group_action_sheet_title',
                          <String, Object?>{'p0': group.groupName},
                        ),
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
                HigButton(
                  key: ValueKey<String>(
                    'group_set_default_btn_${group.groupId}',
                  ),
                  label: isPersonalDefault
                      ? sheetCtx.t('groups_books.s_da01534a')
                      : sheetCtx.t('groups_books.s_d466c63c'),
                  variant: HigButtonVariant.secondary,
                  expandFullWidth: true,
                  onPressed: canSetDefault
                      ? () {
                          Navigator.of(sheetCtx).pop();
                          cubit.setPersonalDefaultGroup(group);
                        }
                      : null,
                ),
                const SizedBox(height: 8.0),
                HigButton(
                  key: ValueKey<String>(
                    isActiveSelected
                        ? 'group_sheet_edit_btn_${group.groupId}'
                        : 'group_edit_btn_${group.groupId}',
                  ),
                  label: sheetCtx.t('groups_books.s_d643aebc'),
                  variant: HigButtonVariant.secondary,
                  expandFullWidth: true,
                  onPressed: canEditGroup
                      ? () {
                          Navigator.of(sheetCtx).pop();
                          cubit.openModifyGroupModal(group);
                        }
                      : null,
                ),
                const SizedBox(height: 8.0),
                HigButton(
                  key: ValueKey<String>(
                    'group_toggle_enable_btn_${group.groupId}',
                  ),
                  label: group.enable
                      ? sheetCtx.t('groups_books.s_39dcba90')
                      : sheetCtx.t('groups_books.s_ee5071e7'),
                  variant: HigButtonVariant.secondary,
                  expandFullWidth: true,
                  onPressed: canToggleEnable
                      ? () {
                          Navigator.of(sheetCtx).pop();
                          cubit.toggleGroupEnable(
                            group,
                            nextEnable: !group.enable,
                          );
                        }
                      : null,
                ),
                const SizedBox(height: 8.0),
                HigButton(
                  key: ValueKey<String>(
                    'group_delete_btn_${group.groupId}',
                  ),
                  label: sheetCtx.t('groups_books.s_a2bc45ba'),
                  variant: HigButtonVariant.danger,
                  expandFullWidth: true,
                  onPressed: canDeleteGroup
                      ? () {
                          Navigator.of(sheetCtx).pop();
                          cubit.openDeleteGroupConfirmModal(group);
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
                      ? context.t('groups_books.s_691b69cc')
                      : context.t('groups_books.s_8c2dbd31'),
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                const SizedBox(height: 10.0),
                HigCupertinoTextFieldRow(
                  textFieldKey:
                      const ValueKey<String>('member_invite_username_field'),
                  controller: _inviteUsernameCtrl,
                  enabled: isOwner && !state.isMutating,
                  label: context.t('groups_books.s_c53a4920'),
                  hintText: context.t('groups_books.s_7fb993b3'),
                  useInsetBackground: true,
                ),
                const SizedBox(height: 10.0),
                if (state.roleTypeOptions.isNotEmpty) ...<Widget>[
                  HigSegmentedControl<int>(
                    key: const ValueKey<String>(
                      'member_invite_role_segmented',
                    ),
                    selectedValue: _inviteRoleType,
                    onChanged: (int nextCode) {
                      if (isOwner && !state.isMutating) {
                        setState(() => _inviteRoleType = nextCode);
                      }
                    },
                    items: <HigSegmentItem<int>>[
                      for (final GroupRoleOptionDto opt
                          in state.roleTypeOptions)
                        HigSegmentItem<int>(
                          value: opt.roleTypeCode,
                          label: opt.label,
                          enabled: isOwner && !state.isMutating,
                          itemKey: ValueKey<String>(
                            'member_invite_role_chip_${opt.roleTypeCode}',
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12.0),
                ],
                SizedBox(
                  height: 48.0,
                  child: HigButton(
                    key: const ValueKey<String>('member_invite_submit_btn'),
                    label: context.t('groups_books.s_7a0c1797'),
                    expandFullWidth: true,
                    onPressed: (isOwner &&
                            !state.isMutating &&
                            _inviteUsernameCtrl.text.trim().isNotEmpty)
                        ? () => _submitInvite(cubit)
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12.0),
        if (state.members.isEmpty)
          _EmptySectionCard(
            cardKey: const ValueKey<String>('members_empty_card'),
            title: context.t('groups_books.s_283b4865'),
            subtitle: context.t('groups_books.s_c26221ad'),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14.0,
                    vertical: 12.0,
                  ),
                  child: Row(
                    children: <Widget>[
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: isSelf
                              ? semantic.focusBlue.tintSurface
                              : surfaces.insetSurface,
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox(
                          width: 36.0,
                          height: 36.0,
                          child: Center(
                            child: Text(
                              member.displayName.trim().isNotEmpty
                                  ? member.displayName
                                      .trim()
                                      .substring(0, 1)
                                      .toUpperCase()
                                  : (member.username.trim().isNotEmpty
                                      ? member.username
                                          .trim()
                                          .substring(0, 1)
                                          .toUpperCase()
                                      : '?'),
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: isSelf
                                    ? semantic.focusBlue.foreground
                                    : surfaces.primaryInk,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Wrap(
                              spacing: 6.0,
                              runSpacing: 4.0,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                Text(
                                  member.displayName,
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
                                          : context.t('app.s_ddb02644')),
                                  card: member.roleType == GroupRole.owner
                                      ? semantic.focusBlue
                                      : semantic.neutralGraphite,
                                ),
                              ],
                            ),
                            const SizedBox(height: 2.0),
                            Text(
                              '@${member.username}',
                              style: TextStyle(
                                fontSize: 12.0,
                                color: surfaces.secondaryInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8.0),
                      if (isSelf)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: Text(
                            context.t('groups_books.member_self_static_label'),
                            key: ValueKey<String>(
                              'member_self_label_${member.userGroupRelationId}',
                            ),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: surfaces.mutedInk,
                            ),
                          ),
                        )
                      else if (canRemoveMember)
                        HigButton(
                          key: ValueKey<String>(
                            'member_remove_btn_${member.userGroupRelationId}',
                          ),
                          label: context.t('groups_books.s_c0fd0739'),
                          variant: HigButtonVariant.danger,
                          onPressed: () =>
                              cubit.openRemoveMemberFallbackModal(member),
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
              context.t('groups_books.s_675ee2ae', <String, Object?>{'p0': state.activeBooks.length}),
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            Wrap(
              spacing: 8.0,
              runSpacing: 6.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                HigButton(
                  key: const ValueKey<String>('books_open_recycle_bin_btn'),
                  label: context.t('groups_books.s_8fce6576'),
                  variant: HigButtonVariant.secondary,
                  onPressed: () =>
                      cubit.selectTab(GroupsBooksManageTab.booksRecycleBin),
                ),
                HigButton(
                  key: const ValueKey<String>('books_open_create_modal_btn'),
                  label: context.t('groups_books.s_388bc691'),
                  onPressed:
                      canCreateOrEditBook ? cubit.openCreateBookModal : null,
                ),
              ],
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
            title: context.t('groups_books.s_78390418'),
            subtitle: context.t('groups_books.s_14aa351e'),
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
                      ? context.t('groups_books.s_92be4b04', <String, Object?>{'p0': book.bookName})
                      : context.t('groups_books.s_bcb8a73f', <String, Object?>{'p0': book.bookName}),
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
                                      label: context.t('groups_books.s_686b37c2'),
                                      card: semantic.systemSuccessTeal,
                                    ),
                                  if (isGroupDefaultBook)
                                    _StatusPillBadge(
                                      label: context.t('groups_books.s_6a94c44c'),
                                      card: semantic.focusBlue,
                                    ),
                                  if (!book.enable)
                                    _StatusPillBadge(
                                      label: context.t('dictionaries.s_475ec81f'),
                                      card: semantic.pendingAmber,
                                    ),
                                  if (book.hasBillsOrOrders)
                                    _StatusPillBadge(
                                      label: context.t('groups_books.s_17b87d66'),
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
                                  context.t('groups_books.s_fc983b8e', <String, Object?>{'p0': book.remark}),
                                  style: TextStyle(
                                    fontSize: 12.0,
                                    color: surfaces.mutedInk,
                                  ),
                                ),
                              ],
                              if (!isCurrentActiveBook && book.enable) ...<Widget>[
                                const SizedBox(height: 4.0),
                                Text(
                                  context.t('groups_books.s_ef077ad0'),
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
                          semanticsLabel: context.t('groups_books.s_c33a0f47', <String, Object?>{'p0': book.bookName}),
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
                    label: sheetCtx.t('groups_books.s_5ba5a6b8'),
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
                  label: sheetCtx.t('groups_books.s_f21415e6'),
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
                      ? sheetCtx.t('groups_books.s_d551e367')
                      : sheetCtx.t('groups_books.s_ba9eaedc'),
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
                      ? sheetCtx.t('groups_books.s_4315a783')
                      : sheetCtx.t('groups_books.s_808104c1'),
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
                  label: sheetCtx.t('accounts.s_6e28b9d1'),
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

    final Widget backHeader = Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          BalancedCjkLabel(
            context.t('groups_books.s_8fce6576'),
            style: textStyles.cardTitle(color: surfaces.primaryInk),
          ),
          HigButton(
            key: const ValueKey<String>('books_back_to_active_btn'),
            label: context.t('groups_books.books_back_to_active_btn'),
            variant: HigButtonVariant.secondary,
            onPressed: () => cubit.selectTab(GroupsBooksManageTab.books),
          ),
        ],
      ),
    );

    if (state.recycledBooks.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          backHeader,
          _EmptySectionCard(
            cardKey: const ValueKey<String>('recycle_books_empty_card'),
            title: context.t('groups_books.s_4f00a9bb'),
            subtitle: context.t('groups_books.s_d6732320'),
            surfaces: surfaces,
          ),
        ],
      );
    }

    return Column(
      key: const ValueKey<String>('view_2_3_recycle_books_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        backHeader,
        ...state.recycledBooks.map((FortuneBookDetailVo book) {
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
                        label: context.t('groups_books.s_12ca8a8b'),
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
                        label: context.t('groups_books.s_94e69f44'),
                        variant: HigButtonVariant.secondary,
                        onPressed: canRestore
                            ? () => cubit.restoreBookFromRecycleBin(book)
                            : null,
                      ),
                      HigButton(
                        key: ValueKey<String>(
                          'book_hard_delete_btn_${book.bookId}',
                        ),
                        label: context.t('accounts.s_ffc64c9b'),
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
      }),
      ],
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
              context.t('groups_books.s_055a1a04', <String, Object?>{'p0': widget.book.bookName}),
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
              label: context.t('groups_books.s_8623f709'),
              hintText: context.t('groups_books.s_dced4efc'),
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
                    context.t('groups_books.s_a2109ba1', <String, Object?>{'p0': widget.book.defaultCurrency}),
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
                label: context.t('groups_books.s_1dcf5dd4'),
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
                          title: context.t('groups_books.s_7c73bf8c'),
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
                                      ? context.t('accounts.s_0a2a777a')
                                      : context.t('accounts.s_8063a245'),
                                  searchKeywords: FbCurrencyDisplayHelper
                                      .buildSearchKeywords(rawCode: c),
                                ),
                              )
                              .toList(growable: false),
                          searchHintText:
                              context.t('accounts.s_3ec0e6eb'),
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
              label: context.t('groups_books.s_e526a0af'),
              hintText: context.t('groups_books.s_da99823d'),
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
                      ? context.t('groups_books.s_35591d9c')
                      : context.t('groups_books.s_81cdff9b'),
                  isBlindHighFrequency: true,
                  onPressed: _canSubmit ? _handleSave : null,
                ),
                HigButton(
                  key: const ValueKey<String>('book_modify_cancel_btn'),
                  label: context.t('groups_books.s_19070a98'),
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

    String summary = context.t('groups_books.s_b4f93aa7');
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
                title: context.t('groups_books.s_bbb5cdf6', <String, Object?>{'p0': slot.labelZh, 'p1': slot.labelEn}),
                initialSelectedValue: selectedAccountId,
                allowClear: true,
                clearLabel: context.t('groups_books.s_14bb94b6'),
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
                    context.t('accounts.s_8d62d3d0'),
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

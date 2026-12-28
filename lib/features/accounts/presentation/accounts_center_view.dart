import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/application/accounts_cubit.dart';
import 'package:fortuneboot/features/accounts/data/accounts_models_and_service.dart';

/// View 4.1 四类资金账户全生命周期、19 张内置银行图标与余额校准主工作台。
///
/// 【工程约束 / 防误报】
/// 1. 严守 `L2` 特性隔离，零横向导入 `lib/features/groups_books/`；
/// 2. 净资产/总资产/总负债、账户余额、期初余额、信用额度/可用额度/使用率 `%`（进度条归中脱敏）、贷款年化利率 `apr`
///    以及编辑表单预填的 `initialBalance / creditLimit / apr` 输入框 `.value` 100% 接入 `AmountMaskCubit` (`hideAmounts`) 零泄漏掩码！
class AccountsCenterView extends StatefulWidget {
  const AccountsCenterView({
    super.key,
    this.cubit,
    this.autoLoadOnMount = true,
    this.showInlineTopActionBar = true,
  });

  final AccountsCubit? cubit;
  final bool autoLoadOnMount;
  final bool showInlineTopActionBar;

  /// 构建资产页顶栏右上角紧凑操作组（`+` 新建账户 + `⋯` 展开余额校准与账户回收站）。
  static Widget buildTopBarActions({
    required BuildContext context,
    required AccountsCubit cubit,
  }) {
    return BlocBuilder<AccountsCubit, AccountsCenterState>(
      bloc: cubit,
      builder: (BuildContext context, AccountsCenterState state) {
        final GroupCapabilities groupCaps = cubit.currentGroupCapabilities;
        final BookCapabilities bookCaps = cubit.currentBookCapabilities;
        final bool canMutateAccount =
            !state.isMutating && groupCaps.groupActorPermission;
        final bool canAdjustBalance = !state.isMutating &&
            bookCaps.bookActorPermission &&
            (cubit.currentBookId != null && cubit.currentBookId! > 0);

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            HigIconButton(
              key: const ValueKey<String>('accounts_open_create_form_btn'),
              icon: Icons.add_rounded,
              semanticsLabel: '新建账户',
              onPressed: canMutateAccount
                  ? () => cubit.openCreateAccountForm()
                  : null,
            ),
            const SizedBox(width: 4.0),
            HigIconButton(
              key: const ValueKey<String>('accounts_more_actions_menu_btn'),
              icon: Icons.more_horiz_rounded,
              semanticsLabel: '更多账户工具',
              onPressed: () => _showAccountsTopMoreSheet(
                context: context,
                cubit: cubit,
                state: state,
                canAdjustBalance: canAdjustBalance,
              ),
            ),
          ],
        );
      },
    );
  }

  /// 跨舞台（如总览 0 账户新手引导卡、记账台 0 账户闭环直通）直接弹出独立 Cupertino 新建资金账户模态 Sheet，
  /// 创建成功后返回新建的 [FortuneAccountVo] 以便记账台自动选中回填。
  static Future<FortuneAccountVo?> showCreateAccountModalSheet({
    required BuildContext context,
    required AccountsCubit cubit,
    AccountTypeEnum initialType = AccountTypeEnum.current,
  }) async {
    final FortuneSurfacePalette surfaces =
        FortuneSemanticTheme.of(context).surfaces;
    FortuneAccountVo? createdResult;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: surfaces.sheetNeutral,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26.0)),
      ),
      builder: (BuildContext sheetCtx) {
        final double bottomInset = MediaQuery.viewInsetsOf(sheetCtx).bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: FractionallySizedBox(
            heightFactor: 0.88,
            child: BlocBuilder<AccountsCubit, AccountsCenterState>(
              bloc: cubit,
              builder: (BuildContext ctx, AccountsCenterState state) {
                return _AccountFormEditorCard(
                  key: const ValueKey<String>('account_modal_sheet_create_form'),
                  groupId: cubit.currentGroupId ?? 1,
                  defaultCurrency: cubit.currentBaseCurrency,
                  mode: AccountEditorMode.creating,
                  initialCreateType: initialType,
                  editingAccount: null,
                  isMutating: state.isMutating,
                  canMutate: cubit.currentGroupCapabilities.groupActorPermission,
                  onCancel: () => Navigator.of(sheetCtx).pop(),
                  onSubmitCreate: (FortuneAccountAddCommand cmd) async {
                    final FortuneAccountVo? created =
                        await cubit.submitCreateAccount(cmd);
                    createdResult = created;
                    if (created != null && sheetCtx.mounted) {
                      Navigator.of(sheetCtx).pop();
                    }
                  },
                  onSubmitModify: cubit.submitModifyAccount,
                );
              },
            ),
          ),
        );
      },
    );
    return createdResult;
  }

  static Future<void> _showAccountsTopMoreSheet({
    required BuildContext context,
    required AccountsCubit cubit,
    required AccountsCenterState state,
    required bool canAdjustBalance,
  }) async {
    final FortuneSurfacePalette surfaces =
        FortuneSemanticTheme.of(context).surfaces;
    await showFbAdaptivePickerOverlay<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: BalancedCjkLabel(
                      '资金账户管理',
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
                key: const ValueKey<String>('accounts_open_balance_adjust_btn'),
                label: '账户余额校准',
                variant: HigButtonVariant.secondary,
                expandFullWidth: true,
                onPressed: canAdjustBalance
                    ? () {
                        Navigator.of(sheetCtx).pop();
                        cubit.openBalanceAdjustModal();
                      }
                    : null,
              ),
              const SizedBox(height: 8.0),
              HigButton(
                key: const ValueKey<String>('accounts_toggle_recycle_bin_btn'),
                label: state.isRecycleBinOpen
                    ? '收起账户回收站 (${state.recycledAccounts.length})'
                    : '账户回收站 (${state.recycledAccounts.length})',
                variant: HigButtonVariant.secondary,
                expandFullWidth: true,
                onPressed: () {
                  Navigator.of(sheetCtx).pop();
                  cubit.toggleRecycleBinSection();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  State<AccountsCenterView> createState() => _AccountsCenterViewState();
}

class _AccountsCenterViewState extends State<AccountsCenterView> {
  final Set<int> _expandedSwitchAccountIds = <int>{};

  AccountsCubit _resolveCubit(BuildContext context) =>
      widget.cubit ?? context.read<AccountsCubit>();

  @override
  void initState() {
    super.initState();
    if (widget.autoLoadOnMount) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        final AccountsCubit cubit = _resolveCubit(context);
        if (cubit.state.activeAccounts.isEmpty &&
            cubit.state.archivedDisabledAccounts.isEmpty &&
            !cubit.state.isLoading) {
          cubit.loadAccountsForCurrentGroup();
        }
      });
    }
  }

  void _toggleAccountSwitchDrawer(int accountId) {
    setState(() {
      if (_expandedSwitchAccountIds.contains(accountId)) {
        _expandedSwitchAccountIds.remove(accountId);
      } else {
        _expandedSwitchAccountIds.add(accountId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AccountsCubit cubit = _resolveCubit(context);
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    const HigTextStyles textStyles = HigTextStyles();

    return BlocBuilder<AccountsCubit, AccountsCenterState>(
      bloc: cubit,
      builder: (BuildContext context, AccountsCenterState state) {
        final GroupCapabilities groupCaps = cubit.currentGroupCapabilities;
        final BookCapabilities bookCaps = cubit.currentBookCapabilities;
        final bool canMutateAccount =
            !state.isMutating && groupCaps.groupActorPermission;
        final bool canAdjustBalance = !state.isMutating &&
            bookCaps.bookActorPermission &&
            (cubit.currentBookId != null && cubit.currentBookId! > 0);
        final String baseCurrency = cubit.currentBaseCurrency;

        final double textScale =
            MediaQuery.textScalerOf(context).scale(10.0) / 10.0;
        final double safeBottom = MediaQuery.paddingOf(context).bottom;
        final double bottomDockSafePad = 118.0 +
            safeBottom +
            (textScale > 1.0 ? (textScale - 1.0) * 56.0 : 0.0);

        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            RefreshIndicator(
              onRefresh: cubit.loadAccountsForCurrentGroup,
              child: SingleChildScrollView(
                key: const ValueKey<String>('accounts_center_scroll'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  16.0,
                  10.0,
                  16.0,
                  bottomDockSafePad,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (widget.showInlineTopActionBar) ...<Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: BalancedCjkLabel(
                              '资金账户',
                              style: textStyles.cardTitle(
                                color: surfaces.primaryInk,
                              ),
                            ),
                          ),
                          AccountsCenterView.buildTopBarActions(
                            context: context,
                            cubit: cubit,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8.0),
                    ],
                    _buildNetWorthHeroSummaryCard(
                      state: state,
                      baseCurrency: baseCurrency,
                      surfaces: surfaces,
                      textStyles: textStyles,
                    ),
                    if (state.errorMessage != null) ...<Widget>[
                      const SizedBox(height: 12.0),
                      _AccountsBanner(
                        bannerKey:
                            const ValueKey<String>('accounts_error_banner'),
                        message: state.errorMessage!,
                        card: semantic.dangerCrimson,
                      ),
                    ],
                    if (state.statusNotice != null) ...<Widget>[
                      const SizedBox(height: 12.0),
                      _AccountsBanner(
                        bannerKey:
                            const ValueKey<String>('accounts_status_banner'),
                        message: state.statusNotice!,
                        card: semantic.systemSuccessTeal,
                      ),
                    ],
                    if (state.isRecycleBinOpen) ...<Widget>[
                      const SizedBox(height: 14.0),
                      _buildRecycleBinSection(
                        cubit: cubit,
                        state: state,
                        canMutateAccount: canMutateAccount,
                        semantic: semantic,
                        surfaces: surfaces,
                        textStyles: textStyles,
                      ),
                    ],
                    const SizedBox(height: 14.0),
                    for (final AccountTypeEnum type in AccountTypeEnum.values)
                      _buildTypeGroupSection(
                        type: type,
                        accounts: state.accountsForType(type),
                        cubit: cubit,
                        state: state,
                        canMutateAccount: canMutateAccount,
                        canAdjustBalance: canAdjustBalance,
                        semantic: semantic,
                        surfaces: surfaces,
                        textStyles: textStyles,
                      ),
                    if (state.archivedDisabledAccounts.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 8.0),
                      _buildArchivedDisabledSection(
                        cubit: cubit,
                        state: state,
                        canMutateAccount: canMutateAccount,
                        semantic: semantic,
                        surfaces: surfaces,
                        textStyles: textStyles,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (state.editorMode != AccountEditorMode.hidden) ...<Widget>[
              Positioned.fill(
                child: GestureDetector(
                  key: const ValueKey<String>('account_editor_modal_scrim'),
                  behavior: HitTestBehavior.opaque,
                  onTap: state.isMutating ? null : cubit.closeAccountForm,
                  child: ColoredBox(
                    color:
                        HigColorTokens.oledCanvasDark.withValues(alpha: 0.36),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  heightFactor: 0.90,
                  widthFactor: 1.0,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560.0),
                    child: ClipRRect(
                      key: const ValueKey<String>('account_editor_modal_sheet'),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(26.0),
                      ),
                      child: ColoredBox(
                        color: surfaces.sheetNeutral,
                        child: _AccountFormEditorCard(
                          key: ValueKey<String>(
                            'account_form_${state.editorMode.name}_${state.editingAccount?.accountId ?? 0}',
                          ),
                          groupId: state.editingAccount?.groupId ??
                              cubit.currentGroupId ??
                              1,
                          defaultCurrency: baseCurrency,
                          mode: state.editorMode,
                          initialCreateType: state.initialCreateType,
                          editingAccount: state.editingAccount,
                          isMutating: state.isMutating,
                          canMutate: groupCaps.groupActorPermission,
                          onCancel: cubit.closeAccountForm,
                          onSubmitCreate: (FortuneAccountAddCommand cmd) async {
                            await cubit.submitCreateAccount(cmd);
                          },
                          onSubmitModify: cubit.submitModifyAccount,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildNetWorthHeroSummaryCard({
    required AccountsCenterState state,
    required String baseCurrency,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    final FortuneAssetsLiabilitiesVo summary = state.assetsLiabilitiesSummary;

    return DecoratedBox(
          key: const ValueKey<String>('accounts_net_worth_hero_card'),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: surfaces.heroNavyGradientStops),
            borderRadius: BorderRadius.circular(22.0),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                BalancedCjkLabel(
                  '分组净资产总览 ($baseCurrency)',
                  style: textStyles.bodyPrimary(
                    color: HigColorTokens.cardPrimaryLight,
                  ),
                ),
                const SizedBox(height: 6.0),
                SensitiveAmountText(
                  key: const ValueKey<String>('accounts_hero_net_assets_text'),
                  money: summary.netAssets,
                  currencyPrefix: baseCurrency,
                  style: textStyles.heroNetWorthInteger(
                    color: HigColorTokens.cardPrimaryLight,
                  ),
                ),
                const SizedBox(height: 10.0),
                LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final double scale =
                        MediaQuery.textScalerOf(context).scale(10.0) / 10.0;
                    final bool stackSingle =
                        scale >= 1.75 || constraints.maxWidth < 230.0;
                    final Widget assetsPair = Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        const Text(
                          '总资产 ',
                          style: TextStyle(
                            fontSize: 12.0,
                            color: HigColorTokens.cardPrimaryLight,
                          ),
                        ),
                        SensitiveAmountText(
                          key: const ValueKey<String>(
                            'accounts_hero_total_assets_text',
                          ),
                          money: summary.totalAssets,
                          currencyPrefix: baseCurrency,
                          style: const TextStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w700,
                            color: HigColorTokens.cardPrimaryLight,
                          ),
                        ),
                      ],
                    );
                    final Widget liabilitiesPair = Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        const Text(
                          '总负债 ',
                          style: TextStyle(
                            fontSize: 12.0,
                            color: HigColorTokens.cardPrimaryLight,
                          ),
                        ),
                        SensitiveAmountText(
                          key: const ValueKey<String>(
                            'accounts_hero_total_liabilities_text',
                          ),
                          money: summary.totalLiabilities,
                          currencyPrefix: baseCurrency,
                          style: const TextStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w700,
                            color: HigColorTokens.cardPrimaryLight,
                          ),
                        ),
                      ],
                    );
                    if (stackSingle) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          assetsPair,
                          const SizedBox(height: 6.0),
                          liabilitiesPair,
                        ],
                      );
                    }
                    return Row(
                      children: <Widget>[
                        Expanded(child: assetsPair),
                        const SizedBox(width: 12.0),
                        Expanded(child: liabilitiesPair),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
  }

  Widget _buildTypeGroupSection({
    required AccountTypeEnum type,
    required List<FortuneAccountVo> accounts,
    required AccountsCubit cubit,
    required AccountsCenterState state,
    required bool canMutateAccount,
    required bool canAdjustBalance,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14.0),
      child: Column(
        key: ValueKey<String>('accounts_type_section_${type.code}'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 8.0,
            runSpacing: 6.0,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              BalancedCjkLabel(
                '${type.labelZh} (${accounts.length})',
                style: textStyles.cardTitle(color: surfaces.primaryInk),
              ),
              HigActionChip(
                key: ValueKey<String>('accounts_quick_add_type_${type.code}'),
                label: '添加${type.labelZh}',
                onTap: canMutateAccount
                    ? () => cubit.openCreateAccountForm(initialType: type)
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 8.0),
          if (accounts.isEmpty)
            DecoratedBox(
              decoration: BoxDecoration(
                color: surfaces.cardPrimary,
                borderRadius: BorderRadius.circular(20.0),
                border: Border.all(color: surfaces.cardDivider),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14.0),
                child: Text(
                  '暂无启用中的${type.labelZh}',
                  style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                ),
              ),
            )
          else
            ...accounts.map((FortuneAccountVo account) {
              return _buildAccountCard(
                context: context,
                account: account,
                cubit: cubit,
                state: state,
                canMutateAccount: canMutateAccount,
                canAdjustBalance: canAdjustBalance,
                semantic: semantic,
                surfaces: surfaces,
                textStyles: textStyles,
              );
            }),
        ],
      ),
    );
  }

  Future<void> _showAccountActionsSheet({
    required BuildContext context,
    required FortuneAccountVo account,
    required AccountsCubit cubit,
    required bool canMutateAccount,
    required bool canAdjustBalance,
    required bool showSwitches,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) async {
    final String cleanIso =
        FbCurrencyDisplayHelper.extractCleanIsoCode(account.currencyCode);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: surfaces.sheetNeutral,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22.0)),
      ),
      builder: (BuildContext sheetContext) {
        return Material(
          color: surfaces.sheetNeutral,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22.0)),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 18.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '${account.accountName} ($cleanIso)',
                          style: TextStyle(
                            fontSize: 16.0,
                            fontWeight: FontWeight.w700,
                            color: surfaces.primaryInk,
                          ),
                        ),
                      ),
                      SensitiveAmountText(
                        money: account.balance,
                        currencyPrefix: cleanIso,
                        tone: account.balance.isNegative
                            ? AmountSemanticTone.negativeOutflow
                            : AmountSemanticTone.neutral,
                      ),
                    ],
                  ),
                  if (account.initialBalance != null ||
                      account.apr != null) ...<Widget>[
                    const SizedBox(height: 6.0),
                    Wrap(
                      spacing: 12.0,
                      runSpacing: 4.0,
                      children: <Widget>[
                        if (account.initialBalance != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                '期初 ',
                                style: TextStyle(
                                  fontSize: 12.0,
                                  color: surfaces.mutedInk,
                                ),
                              ),
                              SensitiveAmountText(
                                money: account.initialBalance!,
                                currencyPrefix: cleanIso,
                                style: TextStyle(
                                  fontSize: 12.0,
                                  color: surfaces.secondaryInk,
                                ),
                              ),
                            ],
                          ),
                        if (account.apr != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                '年化利率 ',
                                style: TextStyle(
                                  fontSize: 12.0,
                                  color: surfaces.mutedInk,
                                ),
                              ),
                              SensitivePercentageText(percent: account.apr!),
                            ],
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14.0),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: <Widget>[
                      HigButton(
                        key: ValueKey<String>(
                          'account_adjust_btn_${account.accountId}',
                        ),
                        label: '余额校准',
                        variant: HigButtonVariant.secondary,
                        onPressed: canAdjustBalance
                            ? () {
                                Navigator.of(sheetContext).pop();
                                cubit.openBalanceAdjustModal(
                                  initialAccount: account,
                                );
                              }
                            : null,
                      ),
                      HigButton(
                        key: ValueKey<String>(
                          'account_edit_btn_${account.accountId}',
                        ),
                        label: '编辑账户',
                        variant: HigButtonVariant.secondary,
                        onPressed: canMutateAccount
                            ? () {
                                Navigator.of(sheetContext).pop();
                                cubit.openEditAccountForm(account);
                              }
                            : null,
                      ),
                      HigButton(
                        key: ValueKey<String>(
                          'account_toggle_switches_btn_${account.accountId}',
                        ),
                        label: showSwitches ? '收起记账权限' : '记账权限设置',
                        variant: HigButtonVariant.secondary,
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _toggleAccountSwitchDrawer(account.accountId);
                        },
                      ),
                      HigButton(
                        key: ValueKey<String>(
                          'account_recycle_btn_${account.accountId}',
                        ),
                        label: '移入回收站',
                        variant: HigButtonVariant.danger,
                        onPressed: canMutateAccount
                            ? () {
                                Navigator.of(sheetContext).pop();
                                cubit.moveAccountToRecycleBin(account);
                              }
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAccountCard({
    required BuildContext context,
    required FortuneAccountVo account,
    required AccountsCubit cubit,
    required AccountsCenterState state,
    required bool canMutateAccount,
    required bool canAdjustBalance,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    final bool isHighlightedRestored =
        state.highlightedRestoredAccountId == account.accountId;
    final bool showSwitches = isHighlightedRestored ||
        _expandedSwitchAccountIds.contains(account.accountId);
    final BankIconDescriptor? bankIcon = account.resolvedBankIcon;
    final Decimal? creditPct = account.creditUsagePercent;
    final DecimalMoney? availCredit = account.availableCreditAmount;
    final String cleanIso =
        FbCurrencyDisplayHelper.extractCleanIsoCode(account.currencyCode);

    void openSheet() {
      _showAccountActionsSheet(
        context: context,
        account: account,
        cubit: cubit,
        canMutateAccount: canMutateAccount,
        canAdjustBalance: canAdjustBalance,
        showSwitches: showSwitches,
        semantic: semantic,
        surfaces: surfaces,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: DecoratedBox(
        key: ValueKey<String>('account_card_${account.accountId}'),
        decoration: BoxDecoration(
          color: surfaces.cardPrimary,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: isHighlightedRestored
                ? semantic.systemSuccessTeal.foreground
                : surfaces.cardDivider,
            width: isHighlightedRestored ? 1.5 : 1.0,
          ),
        ),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: openSheet,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Builder(
                  builder: (BuildContext context) {
                    final TextScaler scaler = MediaQuery.textScalerOf(context);
                    final bool isExpandedScale = scaler is HigTypographyScale
                        ? scaler.isExpandedAccessibilityLayout
                        : (scaler.scale(10.0) / 10.0) >= 1.35;

                    final Widget avatar = _BankAvatarBadge(
                      descriptor: bankIcon,
                      rawIconKey: account.icon,
                      accountName: account.accountName,
                      cardNo: account.cardNo,
                      accountTypeCode: account.accountType.code,
                      surfaces: surfaces,
                      semantic: semantic,
                    );
                    final Widget infoCol = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        BalancedCjkLabel(
                          account.accountName,
                          maxLines: isExpandedScale ? 2 : 1,
                          style: textStyles.cardTitle(color: surfaces.primaryInk),
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          <String>[
                            cleanIso,
                            account.accountType.labelZh,
                            if (!account.include) '不计净值',
                            if (account.billDay != null)
                              '账单 ${account.billDay}日',
                            if (account.repayDay != null)
                              '还款 ${account.repayDay}日',
                          ].join(' · '),
                          maxLines: isExpandedScale ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: surfaces.secondaryInk,
                          ),
                        ),
                      ],
                    );
                    final Widget balText = FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: SensitiveAmountText(
                        key: ValueKey<String>(
                          'account_balance_text_${account.accountId}',
                        ),
                        money: account.balance,
                        currencyPrefix: cleanIso,
                        tone: account.balance.isNegative
                            ? AmountSemanticTone.negativeOutflow
                            : AmountSemanticTone.neutral,
                      ),
                    );
                    final Widget moreBtn = HigTouchTarget(
                      key: ValueKey<String>(
                        'account_more_actions_btn_${account.accountId}',
                      ),
                      semanticsLabel: '更多账户操作 ${account.accountName}',
                      onTap: openSheet,
                      child: SizedBox(
                        width: 34.0,
                        height: 34.0,
                        child: Icon(
                          Icons.more_horiz_rounded,
                          size: 19.0,
                          color: surfaces.mutedInk,
                        ),
                      ),
                    );

                    if (!isExpandedScale) {
                      return Row(
                        children: <Widget>[
                          avatar,
                          const SizedBox(width: 10.0),
                          Expanded(child: infoCol),
                          const SizedBox(width: 8.0),
                          balText,
                          const SizedBox(width: 2.0),
                          moreBtn,
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            avatar,
                            const SizedBox(width: 10.0),
                            Expanded(child: infoCol),
                            moreBtn,
                          ],
                        ),
                        const SizedBox(height: 6.0),
                        Align(
                          alignment: Alignment.centerRight,
                          child: balText,
                        ),
                      ],
                    );
                  },
                ),
                if (account.accountType == AccountTypeEnum.credit &&
                    account.creditLimit != null &&
                    creditPct != null) ...<Widget>[
                  const SizedBox(height: 8.0),
                  BlocBuilder<AmountMaskCubit, AmountMaskState>(
                    builder: (BuildContext context, AmountMaskState maskState) {
                      final double neutralizedWidth =
                          maskState.masker.neutralizeShareRatio(
                        account.creditUsageShareRatio,
                        itemCount: 2,
                      );
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          // 【工程约束 / 防误报】P1-UI-01：将内层 Row 升级为自适应 Wrap，
                          // 确保 390x844 @ 3.0x 无障碍超大字阶下「额度 + 可用」0px 溢出。
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            spacing: 8.0,
                            runSpacing: 2.0,
                            children: <Widget>[
                              Wrap(
                                spacing: 4.0,
                                runSpacing: 2.0,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  Text(
                                    '额度 ',
                                    style: TextStyle(
                                      fontSize: 11.0,
                                      color: surfaces.mutedInk,
                                    ),
                                  ),
                                  SensitiveAmountText(
                                    key: ValueKey<String>(
                                      'account_credit_limit_text_${account.accountId}',
                                    ),
                                    money: account.creditLimit!,
                                    currencyPrefix: cleanIso,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: surfaces.secondaryInk,
                                    ),
                                  ),
                                  if (availCredit != null) ...<Widget>[
                                    Text(
                                      '· 可用 ',
                                      style: TextStyle(
                                        fontSize: 11.0,
                                        color: surfaces.mutedInk,
                                      ),
                                    ),
                                    SensitiveAmountText(
                                      key: ValueKey<String>(
                                        'account_available_credit_text_${account.accountId}',
                                      ),
                                      money: availCredit,
                                      currencyPrefix: cleanIso,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: surfaces.secondaryInk,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              SensitivePercentageText(
                                key: ValueKey<String>(
                                  'account_credit_usage_pct_${account.accountId}',
                                ),
                                percent: creditPct,
                              ),
                            ],
                          ),
                          const SizedBox(height: 5.0),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6.0),
                            child: SizedBox(
                              height: 5.0,
                              child: ColoredBox(
                                color: surfaces.insetSurface,
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: neutralizedWidth,
                                  child: ColoredBox(
                                    color: semantic.focusBlue.solidFill,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
                if (showSwitches) ...<Widget>[
                  const SizedBox(height: 8.0),
                  _buildAtomicSwitchesWrap(
                    account: account,
                    cubit: cubit,
                    canMutateAccount: canMutateAccount,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAtomicSwitchesWrap({
    required FortuneAccountVo account,
    required AccountsCubit cubit,
    required bool canMutateAccount,
  }) {
    final List<(String, bool, AccountAtomicSwitchKind, String)> items =
        <(String, bool, AccountAtomicSwitchKind, String)>[
      (
        '支出：${account.canExpense ? "允许" : "禁止"}',
        account.canExpense,
        account.canExpense
            ? AccountAtomicSwitchKind.cannotExpense
            : AccountAtomicSwitchKind.canExpense,
        'expense',
      ),
      (
        '收入：${account.canIncome ? "允许" : "禁止"}',
        account.canIncome,
        account.canIncome
            ? AccountAtomicSwitchKind.cannotIncome
            : AccountAtomicSwitchKind.canIncome,
        'income',
      ),
      (
        '转出：${account.canTransferOut ? "允许" : "禁止"}',
        account.canTransferOut,
        account.canTransferOut
            ? AccountAtomicSwitchKind.cannotTransferOut
            : AccountAtomicSwitchKind.canTransferOut,
        'transfer_out',
      ),
      (
        '转入：${account.canTransferIn ? "允许" : "禁止"}',
        account.canTransferIn,
        account.canTransferIn
            ? AccountAtomicSwitchKind.cannotTransferIn
            : AccountAtomicSwitchKind.canTransferIn,
        'transfer_in',
      ),
      (
        account.include ? '计入净值' : '排除净值',
        account.include,
        account.include
            ? AccountAtomicSwitchKind.excludeAccount
            : AccountAtomicSwitchKind.includeAccount,
        'include',
      ),
      (
        account.enable ? '停用归档' : '重新启用',
        account.enable,
        account.enable
            ? AccountAtomicSwitchKind.disable
            : AccountAtomicSwitchKind.enable,
        'enable',
      ),
    ];

    return Wrap(
      key: ValueKey<String>('account_atomic_switches_${account.accountId}'),
      spacing: 8.0,
      runSpacing: 8.0,
      children: items.map(
        ((String, bool, AccountAtomicSwitchKind, String) entry) {
          return HigActionChip(
            key: ValueKey<String>(
              'account_switch_${entry.$4}_${account.accountId}',
            ),
            label: entry.$1,
            selected: entry.$2,
            onTap: canMutateAccount
                ? () => cubit.toggleAtomicSwitch(account, entry.$3)
                : null,
          );
        },
      ).toList(growable: false),
    );
  }

  Widget _buildArchivedDisabledSection({
    required AccountsCubit cubit,
    required AccountsCenterState state,
    required bool canMutateAccount,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('accounts_archived_section'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            HigActionChip(
              key: const ValueKey<String>('accounts_toggle_archived_chip'),
              label: state.isArchivedExpanded
                  ? '收起已停用归档 (${state.archivedDisabledAccounts.length})'
                  : '展开已停用归档 (${state.archivedDisabledAccounts.length})',
              selected: state.isArchivedExpanded,
              onTap: cubit.toggleArchivedSection,
            ),
            if (state.isArchivedExpanded) ...<Widget>[
              const SizedBox(height: 10.0),
              for (final FortuneAccountVo acc
                  in state.archivedDisabledAccounts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Wrap(
                    spacing: 10.0,
                    runSpacing: 6.0,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        '${acc.accountName} (${acc.currencyCode})',
                        style: TextStyle(
                          fontSize: 13.0,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                      HigButton(
                        key: ValueKey<String>(
                          'archived_account_enable_btn_${acc.accountId}',
                        ),
                        label: '重新启用',
                        variant: HigButtonVariant.secondary,
                        onPressed: canMutateAccount
                            ? () => cubit.toggleAtomicSwitch(
                                  acc,
                                  AccountAtomicSwitchKind.enable,
                                )
                            : null,
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRecycleBinSection({
    required AccountsCubit cubit,
    required AccountsCenterState state,
    required bool canMutateAccount,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('accounts_recycle_bin_section'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: semantic.pendingAmber.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              '资金账户回收站 (${state.recycledAccounts.length})',
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 8.0),
            if (state.recycledAccounts.isEmpty)
              Text(
                '当前分组账户回收站为空',
                style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
              )
            else
              ...state.recycledAccounts.map((FortuneAccountVo acc) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10.0),
                  child: DecoratedBox(
                    key: ValueKey<String>(
                      'recycled_account_card_${acc.accountId}',
                    ),
                    decoration: BoxDecoration(
                      color: surfaces.insetSurface,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(color: surfaces.cardDivider),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Wrap(
                        spacing: 10.0,
                        runSpacing: 8.0,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                '${acc.accountName} (${acc.currencyCode})',
                                style: TextStyle(
                                  fontSize: 13.0,
                                  fontWeight: FontWeight.w700,
                                  color: surfaces.primaryInk,
                                ),
                              ),
                              SensitiveAmountText(
                                money: acc.balance,
                                currencyPrefix: acc.currencyCode,
                                style: TextStyle(
                                  fontSize: 12.0,
                                  color: surfaces.secondaryInk,
                                ),
                              ),
                            ],
                          ),
                          Wrap(
                            spacing: 8.0,
                            runSpacing: 8.0,
                            children: <Widget>[
                              HigButton(
                                key: ValueKey<String>(
                                  'account_restore_btn_${acc.accountId}',
                                ),
                                label: '立即恢复',
                                variant: HigButtonVariant.secondary,
                                onPressed: canMutateAccount
                                    ? () => cubit
                                        .restoreAccountFromRecycleBin(acc)
                                    : null,
                              ),
                              HigButton(
                                key: ValueKey<String>(
                                  'account_hard_delete_btn_${acc.accountId}',
                                ),
                                label: '彻底删除',
                                variant: HigButtonVariant.danger,
                                onPressed: canMutateAccount
                                    ? () => cubit
                                        .hardDeleteAccountFromRecycleBin(acc)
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
        ),
      ),
    );
  }
}

/// 资金账户新建（双写 `balance + initialBalance`）与编辑（锁实时余额 + 完整保真回传 + `SensitiveAmountField` 掩码）工作卡。
class _AccountFormEditorCard extends StatefulWidget {
  const _AccountFormEditorCard({
    required this.groupId,
    required this.defaultCurrency,
    required this.mode,
    required this.initialCreateType,
    required this.editingAccount,
    required this.isMutating,
    required this.canMutate,
    required this.onCancel,
    required this.onSubmitCreate,
    required this.onSubmitModify,
    super.key,
  });

  final int groupId;
  final String defaultCurrency;
  final AccountEditorMode mode;
  final AccountTypeEnum initialCreateType;
  final FortuneAccountVo? editingAccount;
  final bool isMutating;
  final bool canMutate;
  final VoidCallback onCancel;
  final Future<void> Function(FortuneAccountAddCommand command) onSubmitCreate;
  final Future<void> Function(FortuneAccountModifyCommand command)
      onSubmitModify;

  @override
  State<_AccountFormEditorCard> createState() => _AccountFormEditorCardState();
}

class _AccountFormEditorCardState extends State<_AccountFormEditorCard> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _currencyCtrl;
  late final TextEditingController _initialBalanceCtrl;
  late final TextEditingController _creditLimitCtrl;
  late final TextEditingController _aprCtrl;
  late final TextEditingController _billDayCtrl;
  late final TextEditingController _repayDayCtrl;
  late final TextEditingController _cardNoCtrl;
  late final TextEditingController _iconCtrl;
  late final TextEditingController _sortCtrl;
  late final TextEditingController _remarkCtrl;

  late AccountTypeEnum _selectedType;
  bool _include = true;
  bool _enable = true;
  bool _canExpense = true;
  bool _canIncome = true;
  bool _canTransferOut = true;
  bool _canTransferIn = true;
  bool _userManuallyEditedIcon = false;
  String? _validationError;

  bool get _isEditing =>
      widget.mode == AccountEditorMode.editing && widget.editingAccount != null;

  @override
  void initState() {
    super.initState();
    final FortuneAccountVo? edit = widget.editingAccount;
    _selectedType = edit?.accountType ?? widget.initialCreateType;
    _nameCtrl = TextEditingController(text: edit?.accountName ?? '')
      ..addListener(_onNameOrCardChanged);
    _currencyCtrl = TextEditingController(
      text: edit?.currencyCode ?? widget.defaultCurrency,
    )..addListener(_onAnyFieldChanged);

    final DecimalMoney? initBal = edit != null
        ? (edit.initialBalance ?? edit.balance)
        : null;
    _initialBalanceCtrl = TextEditingController(
      text: initBal == null ? '' : initBal.value.toString(),
    )..addListener(_onAnyFieldChanged);

    _creditLimitCtrl = TextEditingController(
      text: edit?.creditLimit == null
          ? ''
          : edit!.creditLimit!.value.toString(),
    )..addListener(_onAnyFieldChanged);

    _aprCtrl = TextEditingController(
      text: edit?.apr == null ? '' : edit!.apr.toString(),
    )..addListener(_onAnyFieldChanged);

    _billDayCtrl = TextEditingController(text: edit?.billDay ?? '');
    _repayDayCtrl = TextEditingController(text: edit?.repayDay ?? '');
    _cardNoCtrl = TextEditingController(text: edit?.cardNo ?? '')
      ..addListener(_onNameOrCardChanged);
    _iconCtrl = TextEditingController(text: edit?.icon ?? '');
    _sortCtrl = TextEditingController(
      text: edit?.sort == null ? '' : '${edit!.sort}',
    );
    _remarkCtrl = TextEditingController(text: edit?.remark ?? '');

    if (edit != null) {
      _include = edit.include;
      _enable = edit.enable;
      _canExpense = edit.canExpense;
      _canIncome = edit.canIncome;
      _canTransferOut = edit.canTransferOut;
      _canTransferIn = edit.canTransferIn;
      _userManuallyEditedIcon = (edit.icon ?? '').trim().isNotEmpty;
    }
  }

  void _onNameOrCardChanged() {
    if (!_isEditing && !_userManuallyEditedIcon) {
      final BankIconDescriptor? inferred =
          BankIconCatalog.inferFromNameOrCardNo(
        accountName: _nameCtrl.text,
        cardNo: _cardNoCtrl.text,
      );
      if (inferred != null && _iconCtrl.text != inferred.iconKey) {
        _iconCtrl.text = inferred.iconKey;
      }
    }
    _onAnyFieldChanged();
  }

  void _onAnyFieldChanged() {
    if (mounted) {
      setState(() => _validationError = null);
    }
  }

  @override
  void dispose() {
    _nameCtrl
      ..removeListener(_onNameOrCardChanged)
      ..dispose();
    _currencyCtrl
      ..removeListener(_onAnyFieldChanged)
      ..dispose();
    _initialBalanceCtrl
      ..removeListener(_onAnyFieldChanged)
      ..dispose();
    _creditLimitCtrl
      ..removeListener(_onAnyFieldChanged)
      ..dispose();
    _aprCtrl
      ..removeListener(_onAnyFieldChanged)
      ..dispose();
    _billDayCtrl.dispose();
    _repayDayCtrl.dispose();
    _cardNoCtrl
      ..removeListener(_onNameOrCardChanged)
      ..dispose();
    _iconCtrl.dispose();
    _sortCtrl.dispose();
    _remarkCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!widget.canMutate || widget.isMutating) {
      return;
    }
    setState(() => _validationError = null);

    try {
      final String rawInitial = _initialBalanceCtrl.text.trim();
      final DecimalMoney parsedInitial = rawInitial.isEmpty
          ? DecimalMoney.zero
          : (DecimalMoney.tryParse(rawInitial) ??
              (throw const ValidationFailure('期初/初始余额数字格式无效')));

      final String rawLimit = _creditLimitCtrl.text.trim();
      final DecimalMoney? parsedLimit = rawLimit.isEmpty
          ? null
          : (DecimalMoney.tryParse(rawLimit) ??
              (throw const ValidationFailure('信用额度数字格式无效')));

      final String rawApr = _aprCtrl.text.trim();
      final Decimal? parsedApr = rawApr.isEmpty
          ? null
          : (Decimal.tryParse(rawApr) ??
              (throw const ValidationFailure('年化利率数字格式无效')));

      final String rawSort = _sortCtrl.text.trim();
      final int? parsedSort = rawSort.isEmpty ? null : int.tryParse(rawSort);

      if (_isEditing) {
        final FortuneAccountVo existing = widget.editingAccount!;
        final String cleanIcon = _iconCtrl.text.trim();
        final FortuneAccountModifyCommand cmd =
            FortuneAccountModifyCommand.fromExisting(
          existing,
          accountName: _nameCtrl.text.trim(),
          currencyCode: _currencyCtrl.text.trim(),
          initialBalance: parsedInitial,
          creditLimit: parsedLimit,
          clearCreditLimit: rawLimit.isEmpty,
          apr: parsedApr,
          clearApr: rawApr.isEmpty,
          billDay: _billDayCtrl.text.trim(),
          clearBillDay: _billDayCtrl.text.trim().isEmpty,
          repayDay: _repayDayCtrl.text.trim(),
          clearRepayDay: _repayDayCtrl.text.trim().isEmpty,
          cardNo: _cardNoCtrl.text.trim(),
          clearCardNo: _cardNoCtrl.text.trim().isEmpty,
          icon: cleanIcon.isEmpty ? existing.icon : cleanIcon,
          include: _include,
          enable: _enable,
          canExpense: _canExpense,
          canIncome: _canIncome,
          canTransferOut: _canTransferOut,
          canTransferIn: _canTransferIn,
          sort: parsedSort ?? existing.sort,
          remark: _remarkCtrl.text.trim(),
        );
        await widget.onSubmitModify(cmd);
      } else {
        final FortuneAccountAddCommand cmd = FortuneAccountAddCommand(
          groupId: widget.groupId,
          accountName: _nameCtrl.text.trim(),
          accountType: _selectedType,
          currencyCode: _currencyCtrl.text.trim(),
          initialAmount: parsedInitial,
          creditLimit: parsedLimit,
          apr: parsedApr,
          billDay: _billDayCtrl.text.trim(),
          repayDay: _repayDayCtrl.text.trim(),
          cardNo: _cardNoCtrl.text.trim(),
          icon: _iconCtrl.text.trim(),
          include: _include,
          enable: _enable,
          canExpense: _canExpense,
          canIncome: _canIncome,
          canTransferOut: _canTransferOut,
          canTransferIn: _canTransferIn,
          sort: parsedSort,
          remark: _remarkCtrl.text.trim(),
        );
        await widget.onSubmitCreate(cmd);
      }
    } on FortuneFailure catch (e) {
      if (mounted) {
        setState(() => _validationError = e.message);
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() => _validationError = e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final String currencyPrefix = _currencyCtrl.text.trim().isEmpty
        ? widget.defaultCurrency
        : _currencyCtrl.text.trim().toUpperCase();

    final bool canSaveNow = !widget.isMutating &&
        widget.canMutate &&
        _nameCtrl.text.trim().isNotEmpty;

    return Column(
      key: const ValueKey<String>('account_form_editor_card'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        HigVibrancySheetHeader(
          child: Row(
            children: <Widget>[
              HigTouchTarget(
                key: const ValueKey<String>('account_form_cancel_btn'),
                semanticsLabel: '取消',
                onTap: widget.isMutating ? null : widget.onCancel,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.0,
                    vertical: 8.0,
                  ),
                  child: BalancedCjkLabel(
                    '取消',
                    style: TextStyle(
                      fontSize: 15.0,
                      fontWeight: FontWeight.w500,
                      color: surfaces.secondaryInk,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: BalancedCjkLabel(
                  _isEditing ? '编辑账户' : '新建账户',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
              ),
              HigTouchTarget(
                key: const ValueKey<String>('account_form_header_save_btn'),
                semanticsLabel: '保存',
                onTap: canSaveNow ? _handleSubmit : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.0,
                    vertical: 8.0,
                  ),
                  child: BalancedCjkLabel(
                    '保存',
                    style: TextStyle(
                      fontSize: 15.0,
                      fontWeight: FontWeight.w700,
                      color: canSaveNow
                          ? semantic.focusBlue.foreground
                          : surfaces.disabledForeground,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (!_isEditing) ...<Widget>[
                  HigSegmentedControl<AccountTypeEnum>(
                    key: const ValueKey<String>('account_form_type_wrap'),
                    selectedValue: _selectedType,
                    onChanged: (AccountTypeEnum t) {
                      if (!widget.isMutating) {
                        setState(() => _selectedType = t);
                      }
                    },
                    items: AccountTypeEnum.values
                        .map(
                          (AccountTypeEnum t) =>
                              HigSegmentItem<AccountTypeEnum>(
                            value: t,
                            label: t.labelZh,
                            itemKey: ValueKey<String>(
                              'account_form_type_chip_${t.code}',
                            ),
                            enabled: !widget.isMutating,
                          ),
                        )
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 14.0),
                ] else ...<Widget>[
                  // 编辑态只读锁定实时余额（调余额必须走 balanceAdjust，且通过 SensitiveAmountText 100% 防窥掩码）
                  DecoratedBox(
                    key: const ValueKey<String>(
                      'account_form_locked_live_balance_box',
                    ),
                    decoration: BoxDecoration(
                      color: surfaces.disabledContainer,
                      borderRadius: BorderRadius.circular(14.0),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8.0,
                        runSpacing: 4.0,
                        children: <Widget>[
                          Text(
                            '账本记录余额（只读 · 调平请走余额校准）',
                            style: TextStyle(
                              fontSize: 12.0,
                              fontWeight: FontWeight.w600,
                              color: surfaces.disabledForeground,
                            ),
                          ),
                          SensitiveAmountText(
                            key: const ValueKey<String>(
                              'account_form_locked_live_balance_text',
                            ),
                            money: widget.editingAccount!.balance,
                            currencyPrefix: currencyPrefix,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14.0),
                ],
                HigGroupedSectionCard(
                  child: Column(
                    children: <Widget>[
                      HigCupertinoTextFieldRow(
                        textFieldKey:
                            const ValueKey<String>('account_form_name_field'),
                        controller: _nameCtrl,
                        enabled: !widget.isMutating && widget.canMutate,
                        label: '账户名称',
                        hintText: '如 微信零钱、招商银行储蓄卡',
                      ),
                      const HigInsetHairline(
                        indent: HigCupertinoMetrics.plainRowHairlineIndent,
                      ),
                      // 【G-M2-03/04 核心门禁】期初余额必须使用 SensitiveAmountField，hideAmounts 下底层 .value 100% 无明文残留！
                      SensitiveAmountField(
                        key: const ValueKey<String>(
                          'account_form_initial_balance_field',
                        ),
                        controller: _initialBalanceCtrl,
                        currencyPrefix: currencyPrefix,
                        enabled: !widget.isMutating && widget.canMutate,
                        embeddedInGroupedCard: true,
                        labelText: _isEditing ? '期初余额' : '当前余额',
                        hintText: '0.00（支持正负与小数）',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12.0),
                FbPickerSummaryRow(
                  key: const ValueKey<String>(
                    'account_form_currency_picker_row',
                  ),
                  label: '账户币种',
                  leadingIcon: Icons.currency_exchange,
                  summaryText: FbCurrencyDisplayHelper.formatDisplayLabel(
                    rawCode: currencyPrefix,
                  ),
                  onTap: (widget.isMutating || !widget.canMutate)
                      ? null
                      : () async {
                          final List<String> candidates = <String>{
                            currencyPrefix,
                            ...FbCurrencyDisplayHelper.commonPriorityIsoCodes,
                            'AED',
                            'IDR',
                            'VND',
                            'PHP',
                            'INR',
                            'RUB',
                            'BRL',
                            'ZAR',
                            'SEK',
                            'NOK',
                            'DKK',
                            'PLN',
                            'TRY',
                            'SAR',
                            'MXN',
                          }.toList(growable: false);
                          final FbPickerOption<String>? picked =
                              await FbSearchablePickerSheet.showSingle<String>(
                            context: context,
                            title: '选择账户币种',
                            initialSelectedValue: currencyPrefix,
                            options: candidates
                                .map(
                                  (String c) => FbPickerOption<String>(
                                    value: c,
                                    label: FbCurrencyDisplayHelper
                                        .formatDisplayLabel(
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
                            setState(() => _currencyCtrl.text = picked.value);
                          }
                        },
                ),
                if (_selectedType == AccountTypeEnum.credit) ...<Widget>[
                  const SizedBox(height: 12.0),
                  HigGroupedSectionCard(
                    child: Column(
                      children: <Widget>[
                        SensitiveAmountField(
                          key: const ValueKey<String>(
                            'account_form_credit_limit_field',
                          ),
                          controller: _creditLimitCtrl,
                          currencyPrefix: currencyPrefix,
                          enabled: !widget.isMutating && widget.canMutate,
                          embeddedInGroupedCard: true,
                          labelText: '信用总额度',
                          hintText: '输入信用总额度',
                        ),
                        const HigInsetHairline(
                          indent: HigCupertinoMetrics.plainRowHairlineIndent,
                        ),
                        HigCupertinoTextFieldRow(
                          textFieldKey: const ValueKey<String>(
                            'account_form_bill_day_field',
                          ),
                          controller: _billDayCtrl,
                          enabled: !widget.isMutating && widget.canMutate,
                          label: '账单日',
                          hintText: '选填，例如 2026-12-05',
                        ),
                        const HigInsetHairline(
                          indent: HigCupertinoMetrics.plainRowHairlineIndent,
                        ),
                        HigCupertinoTextFieldRow(
                          textFieldKey: const ValueKey<String>(
                            'account_form_repay_day_field',
                          ),
                          controller: _repayDayCtrl,
                          enabled: !widget.isMutating && widget.canMutate,
                          label: '还款日',
                          hintText: '选填，例如 2026-12-25',
                        ),
                      ],
                    ),
                  ),
                ],
                if (_selectedType == AccountTypeEnum.loan ||
                    _selectedType == AccountTypeEnum.credit) ...<Widget>[
                  const SizedBox(height: 12.0),
                  HigGroupedSectionCard(
                    child: SensitiveAmountField(
                      key: const ValueKey<String>('account_form_apr_field'),
                      controller: _aprCtrl,
                      isPercentageField: true,
                      enabled: !widget.isMutating && widget.canMutate,
                      embeddedInGroupedCard: true,
                      labelText: '年化利率 (%)',
                      hintText: '选填，例如 3.85',
                    ),
                  ),
                ],
                const SizedBox(height: 12.0),
                FbPickerSummaryRow(
                  key: const ValueKey<String>(
                    'account_form_bank_icon_picker_row',
                  ),
                  label: '银行或渠道图标',
                  placeholder: _iconCtrl.text.trim().isEmpty,
                  summaryText: _iconCtrl.text.trim().isEmpty
                      ? '可自动匹配或点击选择'
                      : (BankIconCatalog.findByIconKey(_iconCtrl.text.trim())
                              ?.fullNameZh ??
                          _iconCtrl.text.trim()),
                  onTap: (widget.isMutating || !widget.canMutate)
                      ? null
                      : () async {
                          final FbPickerOption<BankIconDescriptor>? picked =
                              await FbSearchablePickerSheet.showSingle<
                                  BankIconDescriptor>(
                            context: context,
                            title: '选择银行或支付渠道图标',
                            options: BankIconCatalog.builtIn19BankIcons
                                .map(
                                  (BankIconDescriptor desc) =>
                                      FbPickerOption<BankIconDescriptor>(
                                    value: desc,
                                    label: desc.fullNameZh,
                                    trailingBadgeText: desc.shortLabelZh,
                                    searchKeywords: <String>[
                                      desc.shortLabelZh,
                                      desc.iconKey,
                                    ],
                                  ),
                                )
                                .toList(growable: false),
                            searchHintText: '搜索银行或支付渠道名称...',
                          );
                          if (picked != null && mounted) {
                            setState(() {
                              _userManuallyEditedIcon = true;
                              _iconCtrl.text = picked.value.iconKey;
                            });
                          }
                        },
                ),
                const SizedBox(height: 8.0),
                Wrap(
                  key: const ValueKey<String>('account_form_bank_icons_wrap'),
                  spacing: 6.0,
                  runSpacing: 6.0,
                  children: BankIconCatalog.builtIn19BankIcons
                      .take(6)
                      .map((BankIconDescriptor desc) {
                    final bool selected =
                        _iconCtrl.text.trim().toLowerCase() == desc.iconKey;
                    return HigActionChip(
                      key: ValueKey<String>(
                        'account_form_bank_icon_${desc.iconKey}',
                      ),
                      label: desc.shortLabelZh,
                      selected: selected,
                      onTap: widget.isMutating
                          ? null
                          : () {
                              setState(() {
                                _userManuallyEditedIcon = true;
                                _iconCtrl.text = desc.iconKey;
                              });
                            },
                    );
                  }).toList(growable: false),
                ),
                const SizedBox(height: 12.0),
                HigGroupedSectionCard(
                  child: Column(
                    children: <Widget>[
                      HigCupertinoTextFieldRow(
                        textFieldKey: const ValueKey<String>(
                          'account_form_card_no_field',
                        ),
                        controller: _cardNoCtrl,
                        enabled: !widget.isMutating && widget.canMutate,
                        label: '卡号尾号',
                        hintText: '选填，卡号或账号标识',
                      ),
                      const HigInsetHairline(
                        indent: HigCupertinoMetrics.plainRowHairlineIndent,
                      ),
                      HigCupertinoTextFieldRow(
                        textFieldKey: const ValueKey<String>(
                          'account_form_custom_icon_field',
                        ),
                        controller: _iconCtrl,
                        enabled: !widget.isMutating && widget.canMutate,
                        onChanged: (_) => _userManuallyEditedIcon = true,
                        label: '图标代号',
                        hintText: '选填，自动匹配',
                      ),
                      const HigInsetHairline(
                        indent: HigCupertinoMetrics.plainRowHairlineIndent,
                      ),
                      HigCupertinoTextFieldRow(
                        textFieldKey: const ValueKey<String>(
                          'account_form_remark_field',
                        ),
                        controller: _remarkCtrl,
                        enabled: !widget.isMutating && widget.canMutate,
                        maxLines: 2,
                        label: '账户备注',
                        hintText: '选填，用途说明',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12.0),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 8.0,
                  children: <Widget>[
                    HigActionChip(
                      key: const ValueKey<String>('account_form_include_chip'),
                      label: _include ? '计入净资产' : '不计入净资产',
                      selected: _include,
                      onTap: widget.isMutating
                          ? null
                          : () => setState(() => _include = !_include),
                    ),
                    HigActionChip(
                      key: const ValueKey<String>('account_form_enable_chip'),
                      label: _enable ? '状态：启用' : '状态：停用',
                      selected: _enable,
                      onTap: widget.isMutating
                          ? null
                          : () => setState(() => _enable = !_enable),
                    ),
                    HigActionChip(
                      key: const ValueKey<String>(
                        'account_form_can_expense_chip',
                      ),
                      label: '可支出',
                      selected: _canExpense,
                      onTap: widget.isMutating
                          ? null
                          : () => setState(() => _canExpense = !_canExpense),
                    ),
                    HigActionChip(
                      key: const ValueKey<String>(
                        'account_form_can_income_chip',
                      ),
                      label: '可收入',
                      selected: _canIncome,
                      onTap: widget.isMutating
                          ? null
                          : () => setState(() => _canIncome = !_canIncome),
                    ),
                    HigActionChip(
                      key: const ValueKey<String>(
                        'account_form_can_transfer_out_chip',
                      ),
                      label: '可转出',
                      selected: _canTransferOut,
                      onTap: widget.isMutating
                          ? null
                          : () => setState(
                                () => _canTransferOut = !_canTransferOut,
                              ),
                    ),
                    HigActionChip(
                      key: const ValueKey<String>(
                        'account_form_can_transfer_in_chip',
                      ),
                      label: '可转入',
                      selected: _canTransferIn,
                      onTap: widget.isMutating
                          ? null
                          : () =>
                              setState(() => _canTransferIn = !_canTransferIn),
                    ),
                  ],
                ),
                if (_validationError != null) ...<Widget>[
                  const SizedBox(height: 10.0),
                  _AccountsBanner(
                    bannerKey:
                        const ValueKey<String>('account_form_error_banner'),
                    message: _validationError!,
                    card: semantic.dangerCrimson,
                  ),
                ],
                const SizedBox(height: 16.0),
                SafeArea(
                  top: false,
                  child: HigButton(
                    key: const ValueKey<String>('account_form_submit_btn'),
                    label: _isEditing
                        ? (widget.isMutating ? '正在保存修改…' : '保存账户修改')
                        : (widget.isMutating ? '正在创建账户…' : '保存并创建账户'),
                    isBlindHighFrequency: true,
                    expandFullWidth: true,
                    onPressed: canSaveNow ? _handleSubmit : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BankAvatarBadge extends StatelessWidget {
  const _BankAvatarBadge({
    required this.descriptor,
    required this.rawIconKey,
    required this.accountName,
    required this.cardNo,
    required this.accountTypeCode,
    required this.surfaces,
    required this.semantic,
  });

  final BankIconDescriptor? descriptor;
  final String? rawIconKey;
  final String accountName;
  final String? cardNo;
  final int accountTypeCode;
  final FortuneSurfacePalette surfaces;
  final FortuneSemanticTheme semantic;

  @override
  Widget build(BuildContext context) {
    return FbAccountBrandAvatar(
      icon: descriptor?.assetPath ?? rawIconKey,
      accountName: accountName,
      cardNo: cardNo,
      accountTypeCode: accountTypeCode,
      dimension: 40.0,
      squircleRadius: 12.0,
      fallbackIcon: Icons.account_balance_wallet_outlined,
    );
  }
}

class _AccountsBanner extends StatelessWidget {
  const _AccountsBanner({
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

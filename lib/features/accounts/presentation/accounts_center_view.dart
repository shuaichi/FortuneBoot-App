import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/application/accounts_cubit.dart';
import 'package:fortuneboot/features/accounts/data/accounts_models_and_service.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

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
              semanticsLabel: context.tr('新建账户', 'New Account'),
              onPressed: canMutateAccount
                  ? () => cubit.openCreateAccountForm()
                  : null,
            ),
            const SizedBox(width: 4.0),
            HigIconButton(
              key: const ValueKey<String>('accounts_more_actions_menu_btn'),
              icon: Icons.more_horiz_rounded,
              semanticsLabel: context.tr('更多账户工具', 'More Account Tools'),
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
        final MediaQueryData mq = MediaQuery.of(sheetCtx);
        final double bottomInset = mq.viewInsets.bottom;
        final double safeFactor = HigSafeAreaMetrics.cappedSheetHeightFactor(
          mq: mq,
          desiredFactor: 0.88,
        );
        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: FractionallySizedBox(
            heightFactor: safeFactor,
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
                      sheetCtx.tr('资金账户管理', 'Account Tools'),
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
                label: sheetCtx.tr('账户余额校准', 'Adjust Account Balance'),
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
                    ? sheetCtx.tr(
                        '收起账户回收站 (${state.recycledAccounts.length})',
                        'Hide Account Trash (${state.recycledAccounts.length})',
                      )
                    : sheetCtx.tr(
                        '账户回收站 (${state.recycledAccounts.length})',
                        'Account Trash (${state.recycledAccounts.length})',
                      ),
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
                              context.tr('资金账户', 'Accounts'),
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
    final String localizedBaseName =
        FbCurrencyDisplayHelper.formatLocalizedNameOnly(
      baseCurrency,
      languageCode: context.languageCode,
    );
    final String baseSymbol =
        FbCurrencyDisplayHelper.resolveCurrencySymbol(baseCurrency);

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
                  context.tr(
                    '分组净资产总览 · $localizedBaseName',
                    'Group Net Worth · $localizedBaseName',
                  ),
                  style: textStyles.bodyPrimary(
                    color: HigColorTokens.cardPrimaryLight,
                  ),
                ),
                const SizedBox(height: 6.0),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: SensitiveAmountText(
                    key: const ValueKey<String>('accounts_hero_net_assets_text'),
                    money: summary.netAssets,
                    currencyPrefix: baseSymbol,
                    style: textStyles.heroNetWorthInteger(
                      color: HigColorTokens.cardPrimaryLight,
                    ),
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
                        Text(
                          context.tr('总资产 ', 'Assets '),
                          style: const TextStyle(
                            fontSize: 12.0,
                            color: HigColorTokens.cardPrimaryLight,
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: SensitiveAmountText(
                            key: const ValueKey<String>(
                              'accounts_hero_total_assets_text',
                            ),
                            money: summary.totalAssets,
                            currencyPrefix: baseSymbol,
                            style: const TextStyle(
                              fontSize: 13.0,
                              fontWeight: FontWeight.w700,
                              color: HigColorTokens.cardPrimaryLight,
                            ),
                          ),
                        ),
                      ],
                    );
                    final Widget liabilitiesPair = Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          context.tr('总负债 ', 'Liabilities '),
                          style: const TextStyle(
                            fontSize: 12.0,
                            color: HigColorTokens.cardPrimaryLight,
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: SensitiveAmountText(
                            key: const ValueKey<String>(
                              'accounts_hero_total_liabilities_text',
                            ),
                            money: summary.totalLiabilities,
                            currencyPrefix: baseSymbol,
                            style: const TextStyle(
                              fontSize: 13.0,
                              fontWeight: FontWeight.w700,
                              color: HigColorTokens.cardPrimaryLight,
                            ),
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
                '${type.labelForLocale(context.languageCode)} (${accounts.length})',
                style: textStyles.cardTitle(color: surfaces.primaryInk),
              ),
              HigActionChip(
                key: ValueKey<String>('accounts_quick_add_type_${type.code}'),
                label: context.tr('添加${type.labelZh}', '+ Add'),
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
                  context.tr('暂无启用中的${type.labelZh}', 'No active ${type.labelEn.toLowerCase()}'),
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
    required FortuneSurfacePalette surfaces,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: surfaces.groupedCanvas,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (BuildContext sheetContext) {
        final MediaQueryData sheetMq = MediaQuery.of(sheetContext);
        final double desiredFactor =
            sheetMq.size.height <= 640.0 ? 0.82 : 0.78;
        final double targetFactor = HigSafeAreaMetrics.cappedSheetHeightFactor(
          mq: sheetMq,
          desiredFactor: desiredFactor,
        );
        return FractionallySizedBox(
          heightFactor: targetFactor,
          child: _AccountDetailGroupedSheet(
            initialAccount: account,
            cubit: cubit,
            canMutateAccount: canMutateAccount,
            canAdjustBalance: canAdjustBalance,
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
    final bool showSwitches = isHighlightedRestored;
    final BankIconDescriptor? bankIcon = account.resolvedBankIcon;
    final Decimal? creditPct = account.creditUsagePercent;
    final DecimalMoney? availCredit = account.availableCreditAmount;
    final String localizedCurrencyName =
        FbCurrencyDisplayHelper.formatLocalizedNameOnly(
      account.currencyCode,
      languageCode: context.languageCode,
    );
    final String currencySymbol =
        FbCurrencyDisplayHelper.resolveCurrencySymbol(account.currencyCode);

    void openSheet() {
      _showAccountActionsSheet(
        context: context,
        account: account,
        cubit: cubit,
        canMutateAccount: canMutateAccount,
        canAdjustBalance: canAdjustBalance,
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
                            localizedCurrencyName,
                            account.accountType
                                .labelForLocale(context.languageCode),
                            if (!account.include)
                              context.tr('不计净值', 'Excl. Net Worth'),
                            if (account.billDay != null)
                              context.tr(
                                '账单 ${account.billDay}日',
                                'Stmt Day ${account.billDay}',
                              ),
                            if (account.repayDay != null)
                              context.tr(
                                '还款 ${account.repayDay}日',
                                'Due Day ${account.repayDay}',
                              ),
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
                        currencyPrefix: currencySymbol,
                        tone: account.balance.isNegative
                            ? AmountSemanticTone.negativeOutflow
                            : AmountSemanticTone.neutral,
                      ),
                    );

                    // 【UI-P9A 修复 / 防误报】移除卡片最右侧多余的 `⋯` 按钮，将右侧横向空间完整归还给账户名称与余额，点击整张卡片直接弹出分层详情 Sheet。
                    if (!isExpandedScale) {
                      return Row(
                        children: <Widget>[
                          avatar,
                          const SizedBox(width: 10.0),
                          Expanded(child: infoCol),
                          const SizedBox(width: 8.0),
                          balText,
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
                                    context.tr('额度 ', 'Limit '),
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
                                    currencyPrefix: currencySymbol,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: surfaces.secondaryInk,
                                    ),
                                  ),
                                  if (availCredit != null) ...<Widget>[
                                    Text(
                                      context.tr('· 可用 ', '· Avail '),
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
                                      currencyPrefix: currencySymbol,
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
        context.tr(
          '支出：${account.canExpense ? "允许" : "禁止"}',
          'Expense: ${account.canExpense ? "On" : "Off"}',
        ),
        account.canExpense,
        account.canExpense
            ? AccountAtomicSwitchKind.cannotExpense
            : AccountAtomicSwitchKind.canExpense,
        'expense',
      ),
      (
        context.tr(
          '收入：${account.canIncome ? "允许" : "禁止"}',
          'Income: ${account.canIncome ? "On" : "Off"}',
        ),
        account.canIncome,
        account.canIncome
            ? AccountAtomicSwitchKind.cannotIncome
            : AccountAtomicSwitchKind.canIncome,
        'income',
      ),
      (
        context.tr(
          '转出：${account.canTransferOut ? "允许" : "禁止"}',
          'Transfer Out: ${account.canTransferOut ? "On" : "Off"}',
        ),
        account.canTransferOut,
        account.canTransferOut
            ? AccountAtomicSwitchKind.cannotTransferOut
            : AccountAtomicSwitchKind.canTransferOut,
        'transfer_out',
      ),
      (
        context.tr(
          '转入：${account.canTransferIn ? "允许" : "禁止"}',
          'Transfer In: ${account.canTransferIn ? "On" : "Off"}',
        ),
        account.canTransferIn,
        account.canTransferIn
            ? AccountAtomicSwitchKind.cannotTransferIn
            : AccountAtomicSwitchKind.canTransferIn,
        'transfer_in',
      ),
      (
        account.include
            ? context.tr('计入净值', 'Incl. Net Worth')
            : context.tr('排除净值', 'Excl. Net Worth'),
        account.include,
        account.include
            ? AccountAtomicSwitchKind.excludeAccount
            : AccountAtomicSwitchKind.includeAccount,
        'include',
      ),
      (
        account.enable
            ? context.tr('停用归档', 'Archive')
            : context.tr('重新启用', 'Re-enable'),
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
                  ? context.tr(
                      '收起已停用归档 (${state.archivedDisabledAccounts.length})',
                      'Hide Archived (${state.archivedDisabledAccounts.length})',
                    )
                  : context.tr(
                      '展开已停用归档 (${state.archivedDisabledAccounts.length})',
                      'Show Archived (${state.archivedDisabledAccounts.length})',
                    ),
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
                        '${acc.accountName} · ${FbCurrencyDisplayHelper.formatLocalizedNameOnly(acc.currencyCode, languageCode: context.languageCode)}',
                        style: TextStyle(
                          fontSize: 13.0,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                      HigButton(
                        key: ValueKey<String>(
                          'archived_account_enable_btn_${acc.accountId}',
                        ),
                        label: context.tr('重新启用', 'Re-enable'),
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
              context.tr(
                '资金账户回收站 (${state.recycledAccounts.length})',
                'Account Trash (${state.recycledAccounts.length})',
              ),
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 8.0),
            if (state.recycledAccounts.isEmpty)
              Text(
                context.tr('当前分组账户回收站为空', 'Account trash is empty'),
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
                                '${acc.accountName} · ${FbCurrencyDisplayHelper.formatLocalizedNameOnly(acc.currencyCode, languageCode: context.languageCode)}',
                                style: TextStyle(
                                  fontSize: 13.0,
                                  fontWeight: FontWeight.w700,
                                  color: surfaces.primaryInk,
                                ),
                              ),
                              SensitiveAmountText(
                                money: acc.balance,
                                currencyPrefix: FbCurrencyDisplayHelper
                                    .resolveCurrencySymbol(acc.currencyCode),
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
                                label: context.tr('立即恢复', 'Restore'),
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
                                label: context.tr('彻底删除', 'Delete Permanently'),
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
    final String rawCurr = _currencyCtrl.text.trim().isEmpty
        ? widget.defaultCurrency
        : _currencyCtrl.text.trim();
    final String currencyPrefix =
        FbCurrencyDisplayHelper.resolveCurrencySymbol(rawCurr);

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
                semanticsLabel: context.tr('取消', 'Cancel'),
                onTap: widget.isMutating ? null : widget.onCancel,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.0,
                    vertical: 8.0,
                  ),
                  child: BalancedCjkLabel(
                    context.tr('取消', 'Cancel'),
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
                  _isEditing
                      ? context.tr('编辑账户', 'Edit Account')
                      : context.tr('新建账户', 'New Account'),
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
                semanticsLabel: context.tr('保存', 'Save'),
                onTap: canSaveNow ? _handleSubmit : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.0,
                    vertical: 8.0,
                  ),
                  child: BalancedCjkLabel(
                    context.tr('保存', 'Save'),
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
                            label: t.labelForLocale(context.languageCode),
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
                            context.tr(
                              '账本记录余额（只读 · 调平请走余额校准）',
                              'Recorded Balance (Read-Only · Use Balance Adjust)',
                            ),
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
                        label: context.tr('账户名称', 'Name'),
                        hintText: context.tr('如 微信零钱、招商银行储蓄卡', 'e.g. Main Checking, Wallet'),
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
                        labelText: _isEditing
                            ? context.tr('期初余额', 'Initial Balance')
                            : context.tr('当前余额', 'Current Balance'),
                        hintText: context.tr('0.00（支持正负与小数）', '0.00 (supports negative & decimals)'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12.0),
                FbPickerSummaryRow(
                  key: const ValueKey<String>(
                    'account_form_currency_picker_row',
                  ),
                  label: context.tr('账户币种', 'Currency'),
                  leadingIcon: Icons.currency_exchange,
                  summaryText: FbCurrencyDisplayHelper.formatDisplayLabel(
                    rawCode: currencyPrefix,
                    languageCode: context.languageCode,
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
                            title: context.tr('选择账户币种', 'Select Currency'),
                            initialSelectedValue: currencyPrefix,
                            options: candidates
                                .map(
                                  (String c) => FbPickerOption<String>(
                                    value: c,
                                    label: FbCurrencyDisplayHelper
                                        .formatDisplayLabel(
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
                          labelText: context.tr('信用总额度', 'Credit Limit'),
                          hintText: context.tr('输入信用总额度', 'Enter total credit limit'),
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
                          label: context.tr('账单日', 'Statement Date'),
                          hintText: context.tr('选填，例如 2026-12-05', 'Optional, e.g. 2026-12-05'),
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
                          label: context.tr('还款日', 'Due Date'),
                          hintText: context.tr('选填，例如 2026-12-25', 'Optional, e.g. 2026-12-25'),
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
                      labelText: context.tr('年化利率 (%)', 'APR (%)'),
                      hintText: context.tr('选填，例如 3.85', 'Optional, e.g. 3.85'),
                    ),
                  ),
                ],
                const SizedBox(height: 12.0),
                FbPickerSummaryRow(
                  key: const ValueKey<String>(
                    'account_form_bank_icon_picker_row',
                  ),
                  label: context.tr('银行或渠道图标', 'Bank / Brand Icon'),
                  placeholder: _iconCtrl.text.trim().isEmpty,
                  summaryText: _iconCtrl.text.trim().isEmpty
                      ? context.tr('可自动匹配或点击选择', 'Auto-matched or tap to select')
                      : (BankIconCatalog.findByIconKey(_iconCtrl.text.trim())
                              ?.fullNameForLocale(context.languageCode) ??
                          _iconCtrl.text.trim()),
                  onTap: (widget.isMutating || !widget.canMutate)
                      ? null
                      : () async {
                          final FbPickerOption<BankIconDescriptor>? picked =
                              await FbSearchablePickerSheet.showSingle<
                                  BankIconDescriptor>(
                            context: context,
                            title:
                                context.tr('选择银行或支付渠道图标', 'Select Bank or Channel Icon'),
                            options: BankIconCatalog.builtIn19BankIcons
                                .map(
                                  (BankIconDescriptor desc) =>
                                      FbPickerOption<BankIconDescriptor>(
                                    value: desc,
                                    label: desc
                                        .fullNameForLocale(context.languageCode),
                                    trailingBadgeText: desc.shortLabelForLocale(
                                      context.languageCode,
                                    ),
                                    searchKeywords: <String>[
                                      desc.fullNameZh,
                                      desc.fullNameEn,
                                      desc.shortLabelZh,
                                      desc.iconKey,
                                    ],
                                  ),
                                )
                                .toList(growable: false),
                            searchHintText:
                                context.tr('搜索银行或支付渠道名称...', 'Search bank or payment channel…'),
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
                      label: desc.shortLabelForLocale(context.languageCode),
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
                        label: context.tr('卡号尾号', 'Card / Acct No.'),
                        hintText: context.tr('选填，卡号或账号标识', 'Optional last 4 digits or ID'),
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
                        label: context.tr('图标代号', 'Icon Key'),
                        hintText: context.tr('选填，自动匹配', 'Optional, auto-matched'),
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
                        label: context.tr('账户备注', 'Note'),
                        hintText: context.tr('选填，用途说明', 'Optional account note'),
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
                      label: _include
                          ? context.tr('计入净资产', 'Include in Net Worth')
                          : context.tr('不计入净资产', 'Exclude from Net Worth'),
                      selected: _include,
                      onTap: widget.isMutating
                          ? null
                          : () => setState(() => _include = !_include),
                    ),
                    HigActionChip(
                      key: const ValueKey<String>('account_form_enable_chip'),
                      label: _enable
                          ? context.tr('状态：启用', 'Status: Active')
                          : context.tr('状态：停用', 'Status: Disabled'),
                      selected: _enable,
                      onTap: widget.isMutating
                          ? null
                          : () => setState(() => _enable = !_enable),
                    ),
                    HigActionChip(
                      key: const ValueKey<String>(
                        'account_form_can_expense_chip',
                      ),
                      label: context.tr('可支出', 'Allow Expense'),
                      selected: _canExpense,
                      onTap: widget.isMutating
                          ? null
                          : () => setState(() => _canExpense = !_canExpense),
                    ),
                    HigActionChip(
                      key: const ValueKey<String>(
                        'account_form_can_income_chip',
                      ),
                      label: context.tr('可收入', 'Allow Income'),
                      selected: _canIncome,
                      onTap: widget.isMutating
                          ? null
                          : () => setState(() => _canIncome = !_canIncome),
                    ),
                    HigActionChip(
                      key: const ValueKey<String>(
                        'account_form_can_transfer_out_chip',
                      ),
                      label: context.tr('可转出', 'Allow Transfer Out'),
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
                      label: context.tr('可转入', 'Allow Transfer In'),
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
                    message: context.trMsg(_validationError!),
                    card: semantic.dangerCrimson,
                  ),
                ],
                const SizedBox(height: 16.0),
                SafeArea(
                  top: false,
                  child: HigButton(
                    key: const ValueKey<String>('account_form_submit_btn'),
                    label: _isEditing
                        ? (widget.isMutating
                            ? context.tr('正在保存修改…', 'Saving Changes…')
                            : context.tr('保存账户修改', 'Save Changes'))
                        : (widget.isMutating
                            ? context.tr('正在创建账户…', 'Creating Account…')
                            : context.tr('保存并创建账户', 'Create Account')),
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

/// 四层殿堂级 Apple HIG 资金账户详情 Sheet（对齐 `_BillDetailGroupedSheet` 分层分组画布秩序）。
class _AccountDetailGroupedSheet extends StatelessWidget {
  const _AccountDetailGroupedSheet({
    required this.initialAccount,
    required this.cubit,
    required this.canMutateAccount,
    required this.canAdjustBalance,
  });

  final FortuneAccountVo initialAccount;
  final AccountsCubit cubit;
  final bool canMutateAccount;
  final bool canAdjustBalance;

  FortuneAccountVo _resolveLatestAccount(AccountsCenterState state) {
    for (final FortuneAccountVo item in state.activeAccounts) {
      if (item.accountId == initialAccount.accountId) {
        return item;
      }
    }
    for (final FortuneAccountVo item in state.archivedDisabledAccounts) {
      if (item.accountId == initialAccount.accountId) {
        return item;
      }
    }
    return initialAccount;
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final double scale = scaler.scale(10.0) / 10.0;
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : scale >= 1.35;

    return BlocBuilder<AccountsCubit, AccountsCenterState>(
      bloc: cubit,
      builder: (BuildContext sheetContext, AccountsCenterState state) {
        final FortuneAccountVo account = _resolveLatestAccount(state);
        final bool mutating = state.isMutating;
        final bool switchEnabled = canMutateAccount && !mutating;
        final String localizedCurrName =
            FbCurrencyDisplayHelper.formatLocalizedNameOnly(
          account.currencyCode,
          languageCode: sheetContext.languageCode,
        );
        final String localizedCurrWithIso =
            FbCurrencyDisplayHelper.formatLocalizedNameWithIso(
          account.currencyCode,
          languageCode: sheetContext.languageCode,
        );
        final String currSymbol =
            FbCurrencyDisplayHelper.resolveCurrencySymbol(account.currencyCode);
        final String typeLabel =
            account.accountType.labelForLocale(sheetContext.languageCode);

        return Material(
          key: ValueKey<String>(
            'account_detail_grouped_sheet_${account.accountId}',
          ),
          color: surfaces.groupedCanvas,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              HigVibrancySheetHeader(
                child: Row(
                  children: <Widget>[
                    const SizedBox(width: 44.0, height: 44.0),
                    Expanded(
                      child: Center(
                        child: BalancedCjkLabel(
                          sheetContext.tr('账户详情', 'Account Details'),
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 16.0,
                            fontWeight: FontWeight.w700,
                            color: surfaces.primaryInk,
                          ),
                        ),
                      ),
                    ),
                    HigSheetCloseButton(
                      buttonKey: ValueKey<String>(
                        'account_detail_close_btn_${account.accountId}',
                      ),
                      onPressed: () => Navigator.of(sheetContext).pop(),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (BuildContext ctx, BoxConstraints viewport) {
                    final bool stackActionButtons =
                        scale >= 1.85 || viewport.maxWidth < 310.0;
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _buildHeroBalanceCard(
                            context: sheetContext,
                            account: account,
                            localizedCurrName: localizedCurrName,
                            typeLabel: typeLabel,
                            currSymbol: currSymbol,
                            semantic: semantic,
                            surfaces: surfaces,
                          ),
                          const SizedBox(height: 12.0),
                          _buildAttributesWhiteCard(
                            context: sheetContext,
                            account: account,
                            typeLabel: typeLabel,
                            localizedCurrWithIso: localizedCurrWithIso,
                            currSymbol: currSymbol,
                            surfaces: surfaces,
                            expandedScale: expandedScale,
                          ),
                          const SizedBox(height: 12.0),
                          _buildPermissionsSwitchWhiteCard(
                            context: sheetContext,
                            account: account,
                            semantic: semantic,
                            surfaces: surfaces,
                            enabled: switchEnabled,
                            expandedScale: expandedScale,
                          ),
                          const SizedBox(height: 16.0),
                          _buildFullWidthSymmetricalActions(
                            sheetContext: sheetContext,
                            account: account,
                            semantic: semantic,
                            surfaces: surfaces,
                            mutating: mutating,
                            stackVertically: stackActionButtons,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeroBalanceCard({
    required BuildContext context,
    required FortuneAccountVo account,
    required String localizedCurrName,
    required String typeLabel,
    required String currSymbol,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return HigGroupedSectionCard(
      key: ValueKey<String>('account_detail_hero_card_${account.accountId}'),
      squircleRadius: 20.0,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18.0, 18.0, 18.0, 18.0),
        child: Column(
          children: <Widget>[
            FbAccountBrandAvatar(
              icon: account.icon,
              accountName: account.accountName,
              cardNo: account.cardNo,
              accountTypeCode: account.accountType.code,
              dimension: 48.0,
              squircleRadius: 14.0,
            ),
            const SizedBox(height: 10.0),
            BalancedCjkLabel(
              account.accountName,
              maxLines: 3,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 4.0),
            Text(
              '$localizedCurrName · $typeLabel',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: surfaces.secondaryInk,
              ),
            ),
            if (!account.include || !account.enable) ...<Widget>[
              const SizedBox(height: 6.0),
              Wrap(
                spacing: 6.0,
                runSpacing: 4.0,
                alignment: WrapAlignment.center,
                children: <Widget>[
                  if (!account.include)
                    _buildMicroStatusPill(
                      label: context.tr('不计入净资产', 'Excluded from Net Worth'),
                      bg: surfaces.insetSurface,
                      fg: surfaces.mutedInk,
                    ),
                  if (!account.enable)
                    _buildMicroStatusPill(
                      label: context.tr('已停用归档', 'Archived'),
                      bg: semantic.pendingAmber.tintSurface,
                      fg: semantic.pendingAmber.foreground,
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12.0),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: SensitiveAmountText(
                key: ValueKey<String>(
                  'account_detail_hero_balance_${account.accountId}',
                ),
                money: account.balance,
                currencyPrefix: currSymbol,
                tone: account.balance.isNegative
                    ? AmountSemanticTone.negativeOutflow
                    : AmountSemanticTone.neutral,
                style: const TextStyle(
                  fontSize: 32.0,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                  letterSpacing: -0.5,
                  fontFeatures: HigTextStyles.tabularFigureFeatures,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMicroStatusPill({
    required String label,
    required Color bg,
    required Color fg,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999.0),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 2.5),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: fg,
          ),
        ),
      ),
    );
  }

  Widget _buildAttributesWhiteCard({
    required BuildContext context,
    required FortuneAccountVo account,
    required String typeLabel,
    required String localizedCurrWithIso,
    required String currSymbol,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
  }) {
    final List<Widget> rows = <Widget>[];
    void addRow(Widget row) {
      if (rows.isNotEmpty) {
        rows.add(const HigInsetHairline());
      }
      rows.add(row);
    }

    addRow(
      _buildAttributeInfoRow(
        surfaces: surfaces,
        expandedScale: expandedScale,
        leading: const HigSquircleIconBadge(
          icon: Icons.account_balance_wallet_outlined,
        ),
        label: context.tr('账户类型', 'Account Type'),
        valueText: typeLabel,
      ),
    );

    addRow(
      _buildAttributeInfoRow(
        surfaces: surfaces,
        expandedScale: expandedScale,
        leading: const HigSquircleIconBadge(
          icon: Icons.currency_exchange_rounded,
          tone: HigBadgeTone.successTeal,
        ),
        label: context.tr('结算币种', 'Currency'),
        valueText: localizedCurrWithIso,
      ),
    );

    addRow(
      _buildAttributeInfoRow(
        surfaces: surfaces,
        expandedScale: expandedScale,
        leading: const HigSquircleIconBadge(
          icon: Icons.savings_outlined,
          tone: HigBadgeTone.orderIndigo,
        ),
        label: context.tr('期初余额', 'Initial Balance'),
        trailingWidget: FittedBox(
          fit: BoxFit.scaleDown,
          alignment:
              expandedScale ? Alignment.centerLeft : Alignment.centerRight,
          child: SensitiveAmountText(
            money: account.initialBalance ?? DecimalMoney.zero,
            currencyPrefix: currSymbol,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: surfaces.primaryInk,
            ),
          ),
        ),
      ),
    );

    final String cleanCardNo = (account.cardNo ?? '').trim();
    if (cleanCardNo.isNotEmpty) {
      addRow(
        _buildAttributeInfoRow(
          surfaces: surfaces,
          expandedScale: expandedScale,
          leading: const HigSquircleIconBadge(
            icon: Icons.credit_card_rounded,
            tone: HigBadgeTone.neutralSlate,
          ),
          label: context.tr('卡号 / 账号', 'Card / Account No.'),
          valueText: cleanCardNo,
          tabularValue: true,
        ),
      );
    }

    if (account.creditLimit != null) {
      addRow(
        _buildAttributeInfoRow(
          surfaces: surfaces,
          expandedScale: expandedScale,
          leading: const HigSquircleIconBadge(
            icon: Icons.speed_rounded,
          ),
          label: context.tr('信用额度', 'Credit Limit'),
          trailingWidget: FittedBox(
            fit: BoxFit.scaleDown,
            alignment:
                expandedScale ? Alignment.centerLeft : Alignment.centerRight,
            child: SensitiveAmountText(
              money: account.creditLimit!,
              currencyPrefix: currSymbol,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: surfaces.primaryInk,
              ),
            ),
          ),
        ),
      );
    }

    final DecimalMoney? availCredit = account.availableCreditAmount;
    if (availCredit != null) {
      addRow(
        _buildAttributeInfoRow(
          surfaces: surfaces,
          expandedScale: expandedScale,
          leading: const HigSquircleIconBadge(
            icon: Icons.check_circle_outline_rounded,
            tone: HigBadgeTone.successTeal,
          ),
          label: context.tr('可用额度', 'Available Credit'),
          trailingWidget: FittedBox(
            fit: BoxFit.scaleDown,
            alignment:
                expandedScale ? Alignment.centerLeft : Alignment.centerRight,
            child: SensitiveAmountText(
              money: availCredit,
              currencyPrefix: currSymbol,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: surfaces.primaryInk,
              ),
            ),
          ),
        ),
      );
    }

    if (account.billDay != null || account.repayDay != null) {
      final List<String> cycleParts = <String>[
        if (account.billDay != null)
          context.tr(
            '账单日 每月 ${account.billDay} 日',
            'Stmt Day ${account.billDay}',
          ),
        if (account.repayDay != null)
          context.tr(
            '还款日 每月 ${account.repayDay} 日',
            'Due Day ${account.repayDay}',
          ),
      ];
      addRow(
        _buildAttributeInfoRow(
          surfaces: surfaces,
          expandedScale: expandedScale,
          leading: const HigSquircleIconBadge(
            icon: Icons.event_repeat_rounded,
            tone: HigBadgeTone.pendingAmber,
          ),
          label: context.tr('账单日 / 还款日', 'Billing Cycle'),
          valueText: cycleParts.join(' · '),
        ),
      );
    }

    if (account.apr != null) {
      addRow(
        _buildAttributeInfoRow(
          surfaces: surfaces,
          expandedScale: expandedScale,
          leading: const HigSquircleIconBadge(
            icon: Icons.percent_rounded,
            tone: HigBadgeTone.pendingAmber,
          ),
          label: context.tr('年化利率', 'APR'),
          trailingWidget: SensitivePercentageText(
            percent: account.apr!,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: surfaces.primaryInk,
            ),
          ),
        ),
      );
    }

    if (account.remark.trim().isNotEmpty) {
      addRow(
        _buildAttributeInfoRow(
          surfaces: surfaces,
          expandedScale: expandedScale,
          leading: const HigSquircleIconBadge(
            icon: Icons.notes_rounded,
            tone: HigBadgeTone.neutralSlate,
          ),
          label: context.tr('备注说明', 'Notes'),
          valueText: account.remark.trim(),
        ),
      );
    }

    return HigGroupedSectionCard(
      key: ValueKey<String>(
        'account_detail_attributes_card_${account.accountId}',
      ),
      squircleRadius: 18.0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }

  Widget _buildAttributeInfoRow({
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
    required Widget leading,
    required String label,
    String? valueText,
    Widget? trailingWidget,
    bool tabularValue = false,
  }) {
    final Widget resolvedTrailing = trailingWidget ??
        BalancedCjkLabel(
          valueText ?? '',
          maxLines: 3,
          textAlign: expandedScale ? TextAlign.start : TextAlign.end,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: surfaces.primaryInk,
            fontFeatures:
                tabularValue ? HigTextStyles.tabularFigureFeatures : null,
          ),
        );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 11.0),
      child: expandedScale
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    leading,
                    const SizedBox(width: 12.0),
                    Expanded(
                      child: BalancedCjkLabel(
                        label,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4.0),
                Padding(
                  padding: const EdgeInsets.only(left: 40.0),
                  child: resolvedTrailing,
                ),
              ],
            )
          : Row(
              children: <Widget>[
                leading,
                const SizedBox(width: 12.0),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 124.0),
                  child: BalancedCjkLabel(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: surfaces.secondaryInk,
                    ),
                  ),
                ),
                const SizedBox(width: 12.0),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: resolvedTrailing,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildPermissionsSwitchWhiteCard({
    required BuildContext context,
    required FortuneAccountVo account,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool enabled,
    required bool expandedScale,
  }) {
    Widget buildSwitchRow({
      required String keyToken,
      required IconData icon,
      required HigBadgeTone tone,
      required String title,
      required bool value,
      required VoidCallback onToggle,
    }) {
      final Widget cupertinoSwitch = HigCupertinoSwitch(
        switchKey: ValueKey<String>(
          'account_switch_${keyToken}_${account.accountId}',
        ),
        value: value,
        semanticsLabel: title,
        activeTrackColor: semantic.focusBlue.solidFill,
        onChanged: enabled ? (_) => onToggle() : null,
      );

      return HigCupertinoPressableRow(
        rowKey: ValueKey<String>(
          'account_detail_switch_row_${keyToken}_${account.accountId}',
        ),
        minHeight: 50.0,
        semanticsLabel: context.tr(
          '$title：${value ? "已开启" : "已关闭"}',
          '$title: ${value ? "On" : "Off"}',
        ),
        onTap: enabled ? onToggle : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 6.0, 12.0, 6.0),
          child: expandedScale
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        HigSquircleIconBadge(icon: icon, tone: tone),
                        const SizedBox(width: 12.0),
                        Expanded(
                          child: BalancedCjkLabel(
                            title,
                            style: TextStyle(
                              fontSize: 14.0,
                              fontWeight: FontWeight.w500,
                              color: enabled
                                  ? surfaces.primaryInk
                                  : surfaces.mutedInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: cupertinoSwitch,
                    ),
                  ],
                )
              : Row(
                  children: <Widget>[
                    HigSquircleIconBadge(icon: icon, tone: tone),
                    const SizedBox(width: 12.0),
                    Expanded(
                      child: BalancedCjkLabel(
                        title,
                        style: TextStyle(
                          fontSize: 14.0,
                          fontWeight: FontWeight.w500,
                          color:
                              enabled ? surfaces.primaryInk : surfaces.mutedInk,
                        ),
                      ),
                    ),
                    cupertinoSwitch,
                  ],
                ),
        ),
      );
    }

    return HigGroupedSectionCard(
      key: ValueKey<String>(
        'account_detail_switches_card_${account.accountId}',
      ),
      squircleRadius: 18.0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          buildSwitchRow(
            keyToken: 'include',
            icon: Icons.pie_chart_outline_rounded,
            tone: HigBadgeTone.orderIndigo,
            title: context.tr('计入净资产', 'Include in Net Worth'),
            value: account.include,
            onToggle: () => cubit.toggleAtomicSwitch(
              account,
              account.include
                  ? AccountAtomicSwitchKind.excludeAccount
                  : AccountAtomicSwitchKind.includeAccount,
            ),
          ),
          const HigInsetHairline(),
          buildSwitchRow(
            keyToken: 'expense',
            icon: Icons.shopping_bag_outlined,
            tone: HigBadgeTone.dangerCrimson,
            title: context.tr('允许支出记账', 'Allow Expense'),
            value: account.canExpense,
            onToggle: () => cubit.toggleAtomicSwitch(
              account,
              account.canExpense
                  ? AccountAtomicSwitchKind.cannotExpense
                  : AccountAtomicSwitchKind.canExpense,
            ),
          ),
          const HigInsetHairline(),
          buildSwitchRow(
            keyToken: 'income',
            icon: Icons.trending_up_rounded,
            tone: HigBadgeTone.successTeal,
            title: context.tr('允许收入记账', 'Allow Income'),
            value: account.canIncome,
            onToggle: () => cubit.toggleAtomicSwitch(
              account,
              account.canIncome
                  ? AccountAtomicSwitchKind.cannotIncome
                  : AccountAtomicSwitchKind.canIncome,
            ),
          ),
          const HigInsetHairline(),
          buildSwitchRow(
            keyToken: 'transfer_out',
            icon: Icons.call_made_rounded,
            tone: HigBadgeTone.transferPurple,
            title: context.tr('允许转出', 'Allow Transfer Out'),
            value: account.canTransferOut,
            onToggle: () => cubit.toggleAtomicSwitch(
              account,
              account.canTransferOut
                  ? AccountAtomicSwitchKind.cannotTransferOut
                  : AccountAtomicSwitchKind.canTransferOut,
            ),
          ),
          const HigInsetHairline(),
          buildSwitchRow(
            keyToken: 'transfer_in',
            icon: Icons.call_received_rounded,
            tone: HigBadgeTone.orderIndigo,
            title: context.tr('允许转入', 'Allow Transfer In'),
            value: account.canTransferIn,
            onToggle: () => cubit.toggleAtomicSwitch(
              account,
              account.canTransferIn
                  ? AccountAtomicSwitchKind.cannotTransferIn
                  : AccountAtomicSwitchKind.canTransferIn,
            ),
          ),
          const HigInsetHairline(),
          buildSwitchRow(
            keyToken: 'enable',
            icon: Icons.archive_outlined,
            tone: HigBadgeTone.neutralSlate,
            title: context.tr('启用该账户', 'Account Enabled'),
            value: account.enable,
            onToggle: () {
              final bool willDisable = account.enable;
              cubit.toggleAtomicSwitch(
                account,
                willDisable
                    ? AccountAtomicSwitchKind.disable
                    : AccountAtomicSwitchKind.enable,
              );
              if (willDisable && context.mounted) {
                Navigator.of(context).pop();
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFullWidthSymmetricalActions({
    required BuildContext sheetContext,
    required FortuneAccountVo account,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool mutating,
    required bool stackVertically,
  }) {
    final bool adjustEnabled = canAdjustBalance && !mutating;
    final bool mutateEnabled = canMutateAccount && !mutating;

    final Widget adjustTile = _buildSymmetricalActionTile(
      tileKey: ValueKey<String>('account_adjust_btn_${account.accountId}'),
      icon: Icons.tune_rounded,
      label: sheetContext.tr('余额校准', 'Adjust Balance'),
      card: semantic.focusBlue,
      surfaces: surfaces,
      enabled: adjustEnabled,
      onTap: () {
        Navigator.of(sheetContext).pop();
        cubit.openBalanceAdjustModal(initialAccount: account);
      },
    );

    final Widget editTile = _buildSymmetricalActionTile(
      tileKey: ValueKey<String>('account_edit_btn_${account.accountId}'),
      icon: Icons.edit_outlined,
      label: sheetContext.tr('编辑账户', 'Edit Account'),
      card: semantic.systemSuccessTeal,
      surfaces: surfaces,
      enabled: mutateEnabled,
      onTap: () {
        Navigator.of(sheetContext).pop();
        cubit.openEditAccountForm(account);
      },
    );

    final Color deleteBg = mutateEnabled
        ? semantic.dangerCrimson.tintSurface
        : surfaces.disabledContainer;
    final Color deleteFg = mutateEnabled
        ? semantic.dangerCrimson.foreground
        : surfaces.disabledForeground;

    final Widget recycleCard = HigCupertinoPressableRow(
      rowKey: ValueKey<String>('account_recycle_btn_${account.accountId}'),
      minHeight: 48.0,
      borderRadius: BorderRadius.circular(16.0),
      semanticsLabel: sheetContext.tr('移入回收站', 'Move to Trash'),
      onTap: mutateEnabled
          ? () {
              Navigator.of(sheetContext).pop();
              cubit.moveAccountToRecycleBin(account);
            }
          : null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: deleteBg,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: mutateEnabled
                ? deleteFg.withValues(alpha: 0.24)
                : surfaces.cardDivider,
            width: HigCupertinoMetrics.hairlineThickness,
          ),
        ),
        child: SizedBox(
          height: 48.0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(Icons.delete_outline_rounded, size: 18.5, color: deleteFg),
              const SizedBox(width: 7.0),
              BalancedCjkLabel(
                sheetContext.tr('移入回收站', 'Move to Trash'),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: deleteFg,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (stackVertically) ...<Widget>[
          adjustTile,
          const SizedBox(height: 10.0),
          editTile,
        ] else
          Row(
            children: <Widget>[
              Expanded(child: adjustTile),
              const SizedBox(width: 10.0),
              Expanded(child: editTile),
            ],
          ),
        const SizedBox(height: 10.0),
        recycleCard,
      ],
    );
  }

  Widget _buildSymmetricalActionTile({
    required Key tileKey,
    required IconData icon,
    required String label,
    required SemanticColorCard card,
    required FortuneSurfacePalette surfaces,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    final Color bg = enabled ? card.tintSurface : surfaces.disabledContainer;
    final Color fg = enabled ? card.foreground : surfaces.disabledForeground;

    return HigCupertinoPressableRow(
      rowKey: tileKey,
      minHeight: 50.0,
      borderRadius: BorderRadius.circular(16.0),
      semanticsLabel: label,
      onTap: enabled ? onTap : null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: enabled
                ? fg.withValues(alpha: 0.22)
                : surfaces.cardDivider,
            width: HigCupertinoMetrics.hairlineThickness,
          ),
        ),
        child: SizedBox(
          height: 50.0,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(icon, size: 18.0, color: fg),
                const SizedBox(width: 7.0),
                Flexible(
                  child: BalancedCjkLabel(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

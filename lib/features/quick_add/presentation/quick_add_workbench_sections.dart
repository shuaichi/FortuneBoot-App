import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/quick_add/application/quick_add_cubit.dart';
import 'package:fortuneboot/features/quick_add/data/quick_add_models_and_service.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 极速记账台顶部会话横幅（复制同款常驻 `>= 44x44pt`「放弃复制并新建」出口、编辑态 `#billId` 锁定横幅与单据 V2 关联提示）。
class QuickAddSessionModeBanner extends StatelessWidget {
  const QuickAddSessionModeBanner({
    required this.state,
    required this.cubit,
    super.key,
    this.onDiscardCopyFallback,
  });

  final QuickAddState state;
  final QuickAddCubit cubit;
  final VoidCallback? onDiscardCopyFallback;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context);

    if (state.isCopyMode) {
      return DecoratedBox(
        key: const ValueKey<String>('quick_add_copy_mode_banner'),
        decoration: BoxDecoration(
          color: semantic.pendingAmber.tintSurface,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: semantic.pendingAmber.foreground),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
          child: Wrap(
            spacing: 8.0,
            runSpacing: 6.0,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                '复制同款自 #${state.copySourceBillId ?? "-"} · 旧附件已自动清空${state.modifiedSinceCopy ? "（已修改）" : ""}',
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: semantic.pendingAmber.foreground,
                ),
              ),
              HigActionChip(
                key: const ValueKey<String>(
                  'quick_add_header_discard_copy_btn',
                ),
                label: l10n.discardCopyAndCreateNew,
                semanticCard: semantic.pendingAmber,
                onTap: () {
                  cubit.discardCopyAndCreateNew();
                  onDiscardCopyFallback?.call();
                },
              ),
            ],
          ),
        ),
      );
    }

    if (state.isEditMode) {
      return DecoratedBox(
        key: const ValueKey<String>('quick_add_edit_mode_banner'),
        decoration: BoxDecoration(
          color: semantic.editingSlate.tintSurface,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: semantic.editingSlate.foreground),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
          child: Wrap(
            spacing: 8.0,
            runSpacing: 6.0,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                '编辑存量流水 #${state.editingBillId} · ${state.capability.labelZh}（类型已锁定）',
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: semantic.editingSlate.foreground,
                ),
              ),
              HigActionChip(
                key: const ValueKey<String>('quick_add_cancel_edit_btn'),
                label: '退出编辑',
                semanticCard: semantic.editingSlate,
                onTap: () => cubit.enterCleanCreate(
                  billType: state.capability.allowPublicCreate
                      ? state.billType
                      : 1,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (state.isOrderV2Mode && state.orderContext != null) {
      return DecoratedBox(
        key: const ValueKey<String>('quick_add_order_v2_banner'),
        decoration: BoxDecoration(
          color: semantic.orderIndigo.tintSurface,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: semantic.orderIndigo.foreground),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
          child: Wrap(
            spacing: 8.0,
            runSpacing: 6.0,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                '单据分录 #${state.orderContext!.orderId} · ${state.orderAction?.labelZh ?? state.capability.labelZh}（v${state.orderContext!.version}）',
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: semantic.orderIndigo.foreground,
                ),
              ),
              if (!state.isEditMode && !state.isCopyMode)
                HigActionChip(
                  key: const ValueKey<String>('quick_add_unbind_order_btn'),
                  label: '解除单据绑定',
                  semanticCard: semantic.orderIndigo,
                  onTap: cubit.clearOrderBindingToOrdinaryExpense,
                ),
            ],
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

/// 四模式实时 `toFixed(2)` 含费完整等式、外币账户双行无截断折算与半折悬停态「主金额 / 改优惠 / 改手续费」焦点切换条。
class QuickAddLiveEquationAndFxPanel extends StatelessWidget {
  const QuickAddLiveEquationAndFxPanel({
    required this.state,
    required this.cubit,
    required this.posture,
    super.key,
  });

  final QuickAddState state;
  final QuickAddCubit cubit;
  final PostureMetrics posture;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final QuickAddEquationSummary eq = state.liveEquationSummary;
    final bool supportsExtras = !state.isOrderV2Mode &&
        state.capability.extrasPolicy != ExtrasSupportPolicy.forbidden;
    final bool isHalfFold =
        posture.layoutProfile == LayoutProfile.foldableTabletopHalfOpened;

    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final AmountPrivacyMasker masker = maskState.masker;
        final String equationText = eq.formatEquationLine(
          masker,
          transferTargetCurrency:
              state.transferTargetAccountDiagnostic.currencyCode,
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // 半折悬停态（或已开启优惠/手续费时）显式提供 >= 44x44pt 键盘目标焦点切换器（对齐《卷 A-02 §5.1》）
            if (supportsExtras &&
                (isHalfFold || state.discountEnabled || state.feeEnabled)) ...<
              Widget
            >[
              Wrap(
                key: const ValueKey<String>('quick_add_keypad_focus_switcher'),
                spacing: 6.0,
                runSpacing: 6.0,
                children: <Widget>[
                  HigActionChip(
                    key: const ValueKey<String>('quick_add_focus_main_amount'),
                    label: '主金额',
                    selected: state.keypadFocusSlot ==
                        QuickAddKeypadFocusSlot.mainAmount,
                    semanticCard: semantic.focusBlue,
                    onTap: () => cubit.setKeypadFocusSlot(
                      QuickAddKeypadFocusSlot.mainAmount,
                    ),
                  ),
                  if (state.billType == 1)
                    HigActionChip(
                      key: const ValueKey<String>('quick_add_focus_discount'),
                      label: '改优惠',
                      selected: state.keypadFocusSlot ==
                          QuickAddKeypadFocusSlot.discount,
                      semanticCard: semantic.positiveInflow,
                      onTap: () {
                        if (!state.discountEnabled) {
                          cubit.toggleDiscountChip();
                        } else {
                          cubit.setKeypadFocusSlot(
                            QuickAddKeypadFocusSlot.discount,
                          );
                        }
                      },
                    ),
                  HigActionChip(
                    key: const ValueKey<String>('quick_add_focus_fee'),
                    label: '改手续费',
                    selected:
                        state.keypadFocusSlot == QuickAddKeypadFocusSlot.fee,
                    semanticCard: semantic.pendingAmber,
                    onTap: () {
                      if (!state.feeEnabled) {
                        cubit.toggleFeeChip();
                      } else {
                        cubit.setKeypadFocusSlot(QuickAddKeypadFocusSlot.fee);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6.0),
            ],

            // 四模式实时 toFixed(2) 完整等式回显条
            Semantics(
              label: masker.formatSemanticsLabel(visibleLabel: equationText),
              excludeSemantics: true,
              child: DecoratedBox(
                key: const ValueKey<String>('quick_add_live_equation_bar'),
                decoration: BoxDecoration(
                  color: surfaces.subtleRowSurface,
                  borderRadius: BorderRadius.circular(10.0),
                  border: Border.all(color: surfaces.cardDivider),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10.0,
                    vertical: 7.0,
                  ),
                  child: Text(
                    equationText,
                    softWrap: true,
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: surfaces.secondaryInk,
                      fontFeatures: HigTextStyles.tabularFigureFeatures,
                    ),
                  ),
                ),
              ),
            ),

            // 外币账户双行无截断折算与实时参考汇率展示（隐藏态金额与汇率双双遮蔽为 ••••）
            if (eq.isCrossCurrencyAccount) ...<Widget>[
              const SizedBox(height: 6.0),
              Semantics(
                label: masker.formatSemanticsLabel(
                  visibleLabel:
                      '${eq.formatForeignPrimaryLine(masker)}，${eq.formatForeignSecondaryLine(masker)}',
                ),
                excludeSemantics: true,
                child: DecoratedBox(
                  key: const ValueKey<String>('quick_add_fx_dual_line_box'),
                  decoration: BoxDecoration(
                    color: semantic.focusBlue.tintSurface,
                    borderRadius: BorderRadius.circular(10.0),
                    border: Border.all(color: semantic.focusBlue.foreground),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10.0,
                      vertical: 8.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          eq.formatForeignPrimaryLine(masker),
                          key: const ValueKey<String>('quick_add_fx_line_1'),
                          softWrap: true,
                          style: TextStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w700,
                            color: semantic.focusBlue.foreground,
                            fontFeatures: HigTextStyles.tabularFigureFeatures,
                          ),
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          eq.formatForeignSecondaryLine(masker),
                          key: const ValueKey<String>('quick_add_fx_line_2'),
                          softWrap: true,
                          style: TextStyle(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w600,
                            color: surfaces.secondaryInk,
                            fontFeatures: HigTextStyles.tabularFigureFeatures,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ] else if (!state.accountsLoaded &&
                !activeScopeCubitHasSession(context)) ...<Widget>[
              const SizedBox(height: 6.0),
              SensitiveRateText.reference(
                fromCurrency: 'USD',
                toCurrency: 'CNY',
                forwardRate: eq.fxReferenceRateToBook ??
                    DecimalMoney.parse('7.2345').value,
              ),
            ],
          ],
        );
      },
    );
  }

  static bool activeScopeCubitHasSession(BuildContext context) {
    try {
      return context
          .read<ActiveScopeCubit>()
          .state
          .snapshot
          .hasAuthenticatedSession;
    } on Object {
      return false;
    }
  }
}

/// 极速记账台账户选择、撤权绯红原位硬锁、分类/多拆分、按方向过滤标签/商户/成员、附加费槽位与五重附件选择面板。
class QuickAddStructuredFormSections extends StatelessWidget {
  const QuickAddStructuredFormSections({
    required this.state,
    required this.cubit,
    super.key,
    this.onDiscardCopyFallback,
  });

  final QuickAddState state;
  final QuickAddCubit cubit;
  final VoidCallback? onDiscardCopyFallback;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final AppLocalizations l10n = AppLocalizations.of(context);

    final AccountSlotDiagnostic primaryDiag = state.primaryAccountDiagnostic;
    final AccountSlotDiagnostic toDiag = state.transferTargetAccountDiagnostic;
    final bool supportsExtras = !state.isOrderV2Mode &&
        state.capability.extrasPolicy != ExtrasSupportPolicy.forbidden;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // ── 1. 资金账户选择与撤权/停用/移入回收站绯红原位保留硬锁（零静默替换！） ──
        if (!state.isWriteOffAction) ...<Widget>[
          _buildSectionCaption(
            surfaces: surfaces,
            text: state.billType == 3 ? '转出资金账户' : '结算资金账户',
          ),
          const SizedBox(height: 4.0),
          if (primaryDiag.isRevokedOrInvalidLocked) ...<Widget>[
            _buildRevokedCrimsonLockCard(
              key: const ValueKey<String>(
                'quick_add_revoked_primary_account_card',
              ),
              semantic: semantic,
              accountName: primaryDiag.boundAccountName,
              warningMessage: primaryDiag.crimsonWarningMessage ??
                  '! 原选账户权限已撤销，请手动改选其他账户',
            ),
            const SizedBox(height: 6.0),
          ],
          _buildAccountOptionChips(
            keyPrefix: 'quick_add_primary_account',
            options: state.eligiblePrimaryAccounts,
            selectedAccountId: state.selectedAccountId,
            emptyHint: primaryDiag.isRevokedOrInvalidLocked
                ? '当前分组暂无符合权限的可选替代账户，提交已安全锁定'
                : '当前分组暂无可用资金账户',
            surfaces: surfaces,
            semantic: semantic,
            onSelect: (int id) => cubit.selectPrimaryAccount(id),
          ),
        ] else ...<Widget>[
          DecoratedBox(
            key: const ValueKey<String>('quick_add_write_off_no_account_hint'),
            decoration: BoxDecoration(
              color: semantic.orderIndigo.tintSurface,
              borderRadius: BorderRadius.circular(10.0),
              border: Border.all(color: semantic.orderIndigo.foreground),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10.0),
              child: Text(
                '差额核销 / 债务豁免无现金流：已锁定确认入账 (confirm=true)、无需选择资金账户，请在备注栏填写必填核销原因。',
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: semantic.orderIndigo.foreground,
                ),
              ),
            ),
          ),
        ],

        // ── 2. 内部转账专属：转入目标账户、跨币种到账额与手续费双侧分段开关 ──
        if (state.billType == 3) ...<Widget>[
          const SizedBox(height: 8.0),
          _buildSectionCaption(surfaces: surfaces, text: '转入目标账户'),
          const SizedBox(height: 4.0),
          if (toDiag.isRevokedOrInvalidLocked) ...<Widget>[
            _buildRevokedCrimsonLockCard(
              key: const ValueKey<String>('quick_add_revoked_to_account_card'),
              semantic: semantic,
              accountName: toDiag.boundAccountName,
              warningMessage: toDiag.crimsonWarningMessage ??
                  '! 原选转入账户权限已撤销，请手动改选其他账户',
            ),
            const SizedBox(height: 6.0),
          ],
          _buildAccountOptionChips(
            keyPrefix: 'quick_add_target_account',
            options: state.eligibleTransferTargetAccounts,
            selectedAccountId: state.selectedToAccountId,
            emptyHint: '当前分组暂无可用转入账户',
            surfaces: surfaces,
            semantic: semantic,
            onSelect: cubit.selectTransferTargetAccount,
          ),
          if (state.liveEquationSummary.isCrossCurrencyTransfer) ...<Widget>[
            const SizedBox(height: 6.0),
            _buildKeypadBoundSlotTile(
              context: context,
              key: const ValueKey<String>(
                'quick_add_transfer_converted_slot',
              ),
              label:
                  '跨币种转入到账额 (${toDiag.currencyCode.isEmpty ? "目标币" : toDiag.currencyCode})',
              rawExpression: state.transferConvertedAmountExpression,
              isFocused: state.keypadFocusSlot ==
                  QuickAddKeypadFocusSlot.transferConvertedAmount,
              semantic: semantic,
              surfaces: surfaces,
              onTap: () => cubit.setKeypadFocusSlot(
                QuickAddKeypadFocusSlot.transferConvertedAmount,
              ),
            ),
          ],
        ],

        // ── 3. 收支分类与多分类拆分（转账隐藏；PROFIT=5 使用收入分类树 categoryType=2；归航预检失效分类原位绯红标红） ──
        if (!state.capability.requiresEmptyCategoryPair &&
            (state.eligibleCategories.isNotEmpty ||
                state.homingPrecheckFailures.any(
                  (HomingPrecheckFailureItem f) =>
                      f.dimension == HomingPrecheckDimension.categoryValidity,
                ))) ...<Widget>[
          const SizedBox(height: 8.0),
          _buildSectionCaption(
            surfaces: surfaces,
            text: state.capability.categoryTreeDomain ==
                    CategoryTreeDomain.income
                ? '收入分类（${state.capability.labelZh}）'
                : '支出分类',
          ),
          const SizedBox(height: 4.0),
          for (final HomingPrecheckFailureItem catFail
              in state.homingPrecheckFailures.where(
                (HomingPrecheckFailureItem f) =>
                    f.dimension == HomingPrecheckDimension.categoryValidity,
              )) ...<Widget>[
            _buildRevokedCrimsonLockCard(
              key: const ValueKey<String>('quick_add_revoked_category_card'),
              semantic: semantic,
              accountName: state.selectedPrimaryCategoryName.isNotEmpty
                  ? state.selectedPrimaryCategoryName
                  : '分类#${catFail.invalidCategoryId ?? "-"}',
              warningMessage: '! ${catFail.reasonZh}',
            ),
            const SizedBox(height: 6.0),
          ],
          if (!state.isMultiSplitMode)
            Wrap(
              key: const ValueKey<String>('quick_add_category_chips_wrap'),
              spacing: 6.0,
              runSpacing: 6.0,
              children: <Widget>[
                for (final FilterDictionaryOptionDto cat
                    in state.eligibleCategories)
                  HigActionChip(
                    key: ValueKey<String>('quick_add_category_${cat.id}'),
                    label: cat.displayLabel,
                    selected: state.selectedPrimaryCategoryId == cat.id,
                    semanticCard: semantic.focusBlue,
                    onTap: () => cubit.selectPrimaryCategory(
                      cat.id,
                      categoryName: cat.name,
                    ),
                  ),
              ],
            )
          else
            _buildMultiSplitEditor(
              context: context,
              semantic: semantic,
              surfaces: surfaces,
            ),
        ],

        // ── 4. 按记账方向过滤的多标签、商户与成员胶囊（仅字典存在启用项时展示） ──
        if (state.eligibleTags.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8.0),
          _buildSectionCaption(surfaces: surfaces, text: '关联标签（多选）'),
          const SizedBox(height: 4.0),
          Wrap(
            key: const ValueKey<String>('quick_add_tags_chips_wrap'),
            spacing: 6.0,
            runSpacing: 6.0,
            children: <Widget>[
              for (final FilterDictionaryOptionDto tag in state.eligibleTags)
                HigActionChip(
                  key: ValueKey<String>('quick_add_tag_${tag.id}'),
                  label: '#${tag.displayLabel}',
                  selected: state.selectedTagIds.contains(tag.id),
                  semanticCard: semantic.focusBlue,
                  onTap: () => cubit.toggleTag(tag.id),
                ),
            ],
          ),
        ],

        if (state.eligiblePayees.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8.0),
          _buildSectionCaption(surfaces: surfaces, text: '交易对象'),
          const SizedBox(height: 4.0),
          Wrap(
            key: const ValueKey<String>('quick_add_payees_chips_wrap'),
            spacing: 6.0,
            runSpacing: 6.0,
            children: <Widget>[
              for (final FilterDictionaryOptionDto p in state.eligiblePayees)
                HigActionChip(
                  key: ValueKey<String>('quick_add_payee_${p.id}'),
                  label: p.name,
                  selected: state.selectedPayeeId == p.id,
                  semanticCard: semantic.neutralGraphite,
                  onTap: () => cubit.selectPayee(
                    state.selectedPayeeId == p.id ? null : p.id,
                  ),
                ),
            ],
          ),
        ],

        if (state.eligibleMembers.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8.0),
          _buildSectionCaption(surfaces: surfaces, text: '账本成员（多选）'),
          const SizedBox(height: 4.0),
          Wrap(
            key: const ValueKey<String>('quick_add_members_chips_wrap'),
            spacing: 6.0,
            runSpacing: 6.0,
            children: <Widget>[
              for (final FilterDictionaryOptionDto m in state.eligibleMembers)
                HigActionChip(
                  key: ValueKey<String>('quick_add_member_${m.id}'),
                  label: m.name,
                  selected: state.selectedMemberIds.contains(m.id),
                  semanticCard: semantic.orderIndigo,
                  onTap: () => cubit.toggleMember(m.id),
                ),
            ],
          ),
        ],

        // ── 5. 附加费（优惠 / 手续费）算式槽与转账双侧切换开关 ──
        if (supportsExtras &&
            (state.discountEnabled || state.feeEnabled)) ...<Widget>[
          const SizedBox(height: 8.0),
          if (state.billType == 3) ...<Widget>[
            Wrap(
              key: const ValueKey<String>('quick_add_transfer_side_toggle'),
              spacing: 8.0,
              runSpacing: 6.0,
              children: <Widget>[
                HigActionChip(
                  key: const ValueKey<String>('quick_add_transfer_side_1'),
                  label: '转出方多扣',
                  selected: state.transferExtraAccountSide == 1 ||
                      state.isCrossCurrencyTransferSideLocked,
                  semanticCard: semantic.transferPurple,
                  onTap: () => cubit.setTransferExtraAccountSide(1),
                ),
                if (!state.isCrossCurrencyTransferSideLocked)
                  HigActionChip(
                    key: const ValueKey<String>('quick_add_transfer_side_2'),
                    label: '转入方少收',
                    selected: state.transferExtraAccountSide == 2,
                    semanticCard: semantic.transferPurple,
                    onTap: () => cubit.setTransferExtraAccountSide(2),
                  ),
              ],
            ),
            const SizedBox(height: 6.0),
          ],
          if (state.discountEnabled && state.billType == 1) ...<Widget>[
            _buildKeypadBoundSlotTile(
              context: context,
              key: const ValueKey<String>('quick_add_discount_slot_tile'),
              label: '优惠减免金额（点击用数字键盘输入）',
              rawExpression: state.discountExpression,
              isFocused:
                  state.keypadFocusSlot == QuickAddKeypadFocusSlot.discount,
              semantic: semantic,
              surfaces: surfaces,
              onTap: () =>
                  cubit.setKeypadFocusSlot(QuickAddKeypadFocusSlot.discount),
            ),
            const SizedBox(height: 6.0),
          ],
          if (state.feeEnabled) ...<Widget>[
            _buildKeypadBoundSlotTile(
              context: context,
              key: const ValueKey<String>('quick_add_fee_slot_tile'),
              label: '附加手续费金额（点击用数字键盘输入）',
              rawExpression: state.feeExpression,
              isFocused: state.keypadFocusSlot == QuickAddKeypadFocusSlot.fee,
              semantic: semantic,
              surfaces: surfaces,
              onTap: () =>
                  cubit.setKeypadFocusSlot(QuickAddKeypadFocusSlot.fee),
            ),
          ],
        ],

        // ── 6. 高频功能操作开关与附件列表（保留 G-M1-02 / G-M1-05 既有键名契约！） ──
        const SizedBox(height: 8.0),
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          children: <Widget>[
            if (!state.capability.requiresEmptyCategoryPair)
              HigActionChip(
                key: const ValueKey<String>('editor_chip_split'),
                label: '多分类拆分',
                selected: state.isMultiSplitMode,
                onTap: cubit.toggleMultiSplitMode,
              ),
            if (supportsExtras && state.billType == 1)
              HigActionChip(
                key: const ValueKey<String>('editor_chip_discount'),
                label: '添加优惠',
                selected: state.discountEnabled,
                onTap: cubit.toggleDiscountChip,
              ),
            if (supportsExtras)
              HigActionChip(
                key: const ValueKey<String>('editor_chip_fee'),
                label: '附加手续费',
                selected: state.feeEnabled,
                onTap: cubit.toggleFeeChip,
              ),
            HigActionChip(
              key: const ValueKey<String>('quick_add_chip_confirm'),
              label: state.confirm ? '已确认入账' : '待确认流水',
              selected: state.confirm,
              semanticCard: state.confirm
                  ? semantic.systemSuccessTeal
                  : semantic.pendingAmber,
              onTap: cubit.toggleConfirm,
            ),
            HigActionChip(
              key: const ValueKey<String>('quick_add_chip_include'),
              label: state.include ? '计入统计' : '不计统计',
              selected: state.include,
              semanticCard: semantic.focusBlue,
              onTap: cubit.toggleInclude,
            ),
            HigActionChip(
              key: const ValueKey<String>('quick_add_pick_attachment_btn'),
              label: '票据附件 (${state.activeAttachmentCount}/10)',
              leadingIcon: Icons.attach_file,
              selected: state.activeAttachmentCount > 0,
              semanticCard: semantic.focusBlue,
              onTap: cubit.pickAndAddAttachments,
            ),
            // 【工程约束 / 防误报】仅在活跃在线会话开放手动关联单据胶囊，避免离线壳层在 390pt 与 560pt 间产生折行高度差触发滚动钳制（G-M1-02）。
            if (!state.isEditMode &&
                !state.isCopyMode &&
                state.orderContext == null &&
                cubit.canBindOrderInWorkbench)
              HigActionChip(
                key: const ValueKey<String>('quick_add_bind_order_chip'),
                label: '关联单据',
                selected: state.isOrderPickerExpanded,
                semanticCard: semantic.orderIndigo,
                onTap: cubit.toggleUnboundOrderPicker,
              ),
            if (state.isCopyMode)
              HigActionChip(
                key: const ValueKey<String>('editor_chip_discard_copy'),
                label: l10n.discardCopyAndCreateNew,
                semanticCard: semantic.pendingAmber,
                onTap: () {
                  cubit.discardCopyAndCreateNew();
                  onDiscardCopyFallback?.call();
                },
              ),
          ],
        ),

        // ── 6B. 未预绑单据选择器（GET /{bookId}/options?billType=...&pageSize=50） ──
        if (state.isOrderPickerExpanded && state.orderContext == null) ...<Widget>[
          const SizedBox(height: 8.0),
          _QuickAddInlineOrderPickerCard(state: state, cubit: cubit),
        ],

        // ── 7. 存量 Base64 票据附件（移除 / 撤销移除）与新选本地附件清单 ──
        if (state.existingAttachments.isNotEmpty ||
            state.newAttachments.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8.0),
          _buildAttachmentsList(semantic: semantic, surfaces: surfaces),
        ],

        // ── 8. 前置校验内联提示条（全量经 AmountPrivacyMasker 脱敏防泄露） ──
        if (state.inlineValidationError != null &&
            state.inlineValidationError!.trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: 8.0),
          BlocBuilder<AmountMaskCubit, AmountMaskState>(
            builder: (BuildContext context, AmountMaskState maskState) {
              final String safeErr = maskState.masker.maskToastMessage(
                state.inlineValidationError!,
              );
              return DecoratedBox(
                key: const ValueKey<String>('quick_add_inline_error_banner'),
                decoration: BoxDecoration(
                  color: semantic.dangerCrimson.tintSurface,
                  borderRadius: BorderRadius.circular(10.0),
                  border: Border.all(color: semantic.dangerCrimson.foreground),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Text(
                    safeErr,
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: semantic.dangerCrimson.foreground,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildSectionCaption({
    required FortuneSurfacePalette surfaces,
    required String text,
  }) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12.0,
        fontWeight: FontWeight.w700,
        color: surfaces.secondaryInk,
      ),
    );
  }

  Widget _buildRevokedCrimsonLockCard({
    required Key key,
    required FortuneSemanticTheme semantic,
    required String accountName,
    required String warningMessage,
  }) {
    return DecoratedBox(
      key: key,
      decoration: BoxDecoration(
        color: semantic.dangerCrimson.tintSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(
          color: semantic.dangerCrimson.foreground,
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '已锁定原绑定账户：$accountName',
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w700,
                color: semantic.dangerCrimson.foreground,
              ),
            ),
            const SizedBox(height: 3.0),
            Text(
              warningMessage,
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: semantic.dangerCrimson.foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccountOptionChips({
    required String keyPrefix,
    required List<EnabledAccountOptionDto> options,
    required int? selectedAccountId,
    required String emptyHint,
    required FortuneSurfacePalette surfaces,
    required FortuneSemanticTheme semantic,
    required ValueChanged<int> onSelect,
  }) {
    if (options.isEmpty) {
      return Text(
        emptyHint,
        key: ValueKey<String>('${keyPrefix}_empty_hint'),
        style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
      );
    }
    return Wrap(
      spacing: 6.0,
      runSpacing: 6.0,
      children: <Widget>[
        for (final EnabledAccountOptionDto acc in options)
          HigActionChip(
            key: ValueKey<String>('${keyPrefix}_${acc.accountId}'),
            label: '${acc.accountName} (${acc.currencyCode})',
            selected: selectedAccountId == acc.accountId,
            semanticCard: semantic.focusBlue,
            onTap: () => onSelect(acc.accountId),
          ),
      ],
    );
  }

  Widget _buildMultiSplitEditor({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return Column(
      key: const ValueKey<String>('quick_add_multi_split_editor'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < state.splitRows.length; i++) ...<Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              color: surfaces.insetSurface,
              borderRadius: BorderRadius.circular(10.0),
              border: Border.all(
                color: (state.keypadFocusSlot ==
                            QuickAddKeypadFocusSlot.splitRow &&
                        state.focusedSplitRowIndex == i)
                    ? semantic.focusBlue.foreground
                    : surfaces.cardDivider,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Wrap(
                    spacing: 6.0,
                    runSpacing: 6.0,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        '拆分行 #${i + 1} · ${state.splitRows[i].categoryName.isEmpty ? "请选择分类" : state.splitRows[i].categoryName}',
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w700,
                          color: surfaces.primaryInk,
                        ),
                      ),
                      if (state.splitRows.length > 1)
                        HigActionChip(
                          key: ValueKey<String>('quick_add_split_remove_$i'),
                          label: '移除此行',
                          semanticCard: semantic.dangerCrimson,
                          onTap: () => cubit.removeSplitRow(i),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6.0),
                  _buildKeypadBoundSlotTile(
                    context: context,
                    key: ValueKey<String>('quick_add_split_amount_slot_$i'),
                    label: '第 ${i + 1} 行拆分金额',
                    rawExpression: state.splitRows[i].rawExpression,
                    isFocused: state.keypadFocusSlot ==
                            QuickAddKeypadFocusSlot.splitRow &&
                        state.focusedSplitRowIndex == i,
                    semantic: semantic,
                    surfaces: surfaces,
                    onTap: () => cubit.setKeypadFocusSlot(
                      QuickAddKeypadFocusSlot.splitRow,
                      splitRowIndex: i,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  Wrap(
                    spacing: 6.0,
                    runSpacing: 6.0,
                    children: <Widget>[
                      for (final FilterDictionaryOptionDto cat
                          in state.eligibleCategories)
                        HigActionChip(
                          key: ValueKey<String>(
                            'quick_add_split_${i}_cat_${cat.id}',
                          ),
                          label: cat.name,
                          selected: state.splitRows[i].categoryId == cat.id,
                          semanticCard: semantic.focusBlue,
                          onTap: () => cubit.updateSplitRowCategory(
                            i,
                            cat.id,
                            name: cat.name,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6.0),
        ],
        HigActionChip(
          key: const ValueKey<String>('quick_add_add_split_row_btn'),
          label: '新增拆分行',
          leadingIcon: Icons.add,
          semanticCard: semantic.focusBlue,
          onTap: cubit.addSplitRow,
        ),
      ],
    );
  }

  Widget _buildKeypadBoundSlotTile({
    required BuildContext context,
    required Key key,
    required String label,
    required String rawExpression,
    required bool isFocused,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required VoidCallback onTap,
  }) {
    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final String shownValue = rawExpression.trim().isEmpty
            ? '0.00'
            : (maskState.hideAmounts
                  ? AmountPrivacyMasker.maskedToken
                  : rawExpression);

        return HigTouchTarget(
          key: key,
          semanticsLabel: maskState.masker.formatSemanticsLabel(
            visibleLabel: '$label $shownValue',
          ),
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isFocused
                  ? semantic.focusBlue.tintSurface
                  : surfaces.cardPrimary,
              borderRadius: BorderRadius.circular(10.0),
              border: Border.all(
                color: isFocused
                    ? semantic.focusBlue.foreground
                    : surfaces.inputBorder,
                width: isFocused ? 1.5 : 1.0,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 10.0,
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8.0,
                runSpacing: 4.0,
                children: <Widget>[
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: isFocused
                          ? semantic.focusBlue.foreground
                          : surfaces.secondaryInk,
                    ),
                  ),
                  Text(
                    shownValue,
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                      color: surfaces.primaryInk,
                      fontFeatures: HigTextStyles.tabularFigureFeatures,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAttachmentsList({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('quick_add_attachments_list_card'),
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final RetainedExistingAttachment existing
                in state.existingAttachments)
              Padding(
                padding: const EdgeInsets.only(bottom: 6.0),
                child: Wrap(
                  spacing: 8.0,
                  runSpacing: 4.0,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      existing.markedForRemoval
                          ? '待移除旧附件：${existing.vo.originalName}'
                          : '保留旧附件：${existing.vo.originalName} (${existing.vo.formattedSizeText})',
                      style: TextStyle(
                        fontSize: 12.0,
                        color: existing.markedForRemoval
                            ? semantic.dangerCrimson.foreground
                            : surfaces.primaryInk,
                      ),
                    ),
                    if (!existing.markedForRemoval)
                      HigActionChip(
                        key: ValueKey<String>(
                          'quick_add_remove_existing_file_${existing.vo.fileId}',
                        ),
                        label: '移除附件',
                        semanticCard: semantic.dangerCrimson,
                        onTap: () => cubit.markExistingAttachmentRemoved(
                          existing.vo.fileId,
                        ),
                      )
                    else
                      HigActionChip(
                        key: ValueKey<String>(
                          'quick_add_undo_existing_file_${existing.vo.fileId}',
                        ),
                        label: '撤销移除',
                        semanticCard: semantic.focusBlue,
                        onTap: () => cubit.undoExistingAttachmentRemoval(
                          existing.vo.fileId,
                        ),
                      ),
                  ],
                ),
              ),
            for (int i = 0; i < state.newAttachments.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6.0),
                child: Wrap(
                  spacing: 8.0,
                  runSpacing: 4.0,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      '新增附件：${state.newAttachments[i].fileName} (${state.newAttachments[i].sizeBytes} B)',
                      style: TextStyle(
                        fontSize: 12.0,
                        color: surfaces.primaryInk,
                      ),
                    ),
                    HigActionChip(
                      key: ValueKey<String>('quick_add_remove_new_file_$i'),
                      label: '移除新增',
                      semanticCard: semantic.dangerCrimson,
                      onTap: () => cubit.removeNewlyPickedAttachmentAt(i),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}


class _QuickAddInlineOrderPickerCard extends StatefulWidget {
  const _QuickAddInlineOrderPickerCard({
    required this.state,
    required this.cubit,
  });

  final QuickAddState state;
  final QuickAddCubit cubit;

  @override
  State<_QuickAddInlineOrderPickerCard> createState() =>
      _QuickAddInlineOrderPickerCardState();
}

class _QuickAddInlineOrderPickerCardState
    extends State<_QuickAddInlineOrderPickerCard> {
  final TextEditingController _quickTitleCtrl = TextEditingController();
  final TextEditingController _quickCounterpartyCtrl = TextEditingController();
  int _selectedOrderType = 1;
  int? _selectedPayeeId;
  bool _showQuickCreate = false;

  @override
  void dispose() {
    _quickTitleCtrl.dispose();
    _quickCounterpartyCtrl.dispose();
    super.dispose();
  }

  int _defaultBillTypeForOrderType(int type) => switch (type) {
        2 => 9,
        3 => 11,
        _ => 7,
      };

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final List<FilterDictionaryOptionDto> enabledPayees = widget
        .state.dictionaries.payees
        .where((FilterDictionaryOptionDto p) => p.enable)
        .toList(growable: false);

    return DecoratedBox(
      key: const ValueKey<String>('quick_add_inline_order_picker_card'),
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: semantic.orderIndigo.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 6.0,
              runSpacing: 6.0,
              children: <Widget>[
                for (final FinanceOrderType t in FinanceOrderType.values)
                  HigActionChip(
                    key: ValueKey<String>('quick_add_order_opt_type_${t.code}'),
                    label: t.labelZh,
                    selected: _selectedOrderType == t.code,
                    semanticCard: semantic.orderIndigo,
                    onTap: () {
                      setState(() => _selectedOrderType = t.code);
                      widget.cubit.loadSelectableOrderOptions(
                        forBillType: _defaultBillTypeForOrderType(t.code),
                      );
                    },
                  ),
                HigActionChip(
                  key: const ValueKey<String>(
                    'quick_add_toggle_quick_create_order_btn',
                  ),
                  label: _showQuickCreate ? '返回选择已有单据' : '+ 原位快捷立项',
                  selected: _showQuickCreate,
                  semanticCard: semantic.focusBlue,
                  onTap: () =>
                      setState(() => _showQuickCreate = !_showQuickCreate),
                ),
              ],
            ),
            const SizedBox(height: 8.0),
            if (!_showQuickCreate) ...<Widget>[
              if (widget.state.isLoadingOrderOptions)
                Text(
                  '正在加载进行中单据…',
                  style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                )
              else if (widget.state.availableOrderOptions.isEmpty)
                Text(
                  '当前类型暂无可记账单据，可点击上方「+ 原位快捷立项」。',
                  style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                )
              else
                Wrap(
                  spacing: 6.0,
                  runSpacing: 6.0,
                  children: <Widget>[
                    for (final FinanceOrderQuickAddContextDto opt
                        in widget.state.availableOrderOptions)
                      HigActionChip(
                        key: ValueKey<String>(
                          'quick_add_select_order_opt_${opt.orderId}',
                        ),
                        label: '${opt.title.isEmpty ? "单据" : opt.title} (#${opt.orderId})',
                        semanticCard: semantic.orderIndigo,
                        onTap: () =>
                            widget.cubit.bindSelectedOrderOption(opt),
                      ),
                  ],
                ),
            ] else ...<Widget>[
              TextField(
                key: const ValueKey<String>('quick_add_order_create_title'),
                controller: _quickTitleCtrl,
                style: TextStyle(fontSize: 13.0, color: surfaces.primaryInk),
                decoration: InputDecoration(
                  hintText: '新单据标题（必填，<=50字）',
                  hintStyle: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.placeholderInk,
                  ),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8.0),
              if (enabledPayees.isNotEmpty) ...<Widget>[
                Wrap(
                  spacing: 6.0,
                  runSpacing: 6.0,
                  children: <Widget>[
                    for (final FilterDictionaryOptionDto p in enabledPayees)
                      HigActionChip(
                        key: ValueKey<String>(
                          'quick_add_order_create_payee_${p.id}',
                        ),
                        label: p.name,
                        selected: _selectedPayeeId == p.id,
                        semanticCard: semantic.focusBlue,
                        onTap: () => setState(() {
                          _selectedPayeeId = p.id;
                          _quickCounterpartyCtrl.text = p.name;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 6.0),
              ],
              TextField(
                key: const ValueKey<String>(
                  'quick_add_order_create_counterparty',
                ),
                controller: _quickCounterpartyCtrl,
                onChanged: (_) {
                  if (_selectedPayeeId != null) {
                    setState(() => _selectedPayeeId = null);
                  }
                },
                style: TextStyle(fontSize: 13.0, color: surfaces.primaryInk),
                decoration: InputDecoration(
                  hintText: '往来对象名称（仅限商户 Payee 或自定义名称，<=64字）',
                  hintStyle: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.placeholderInk,
                  ),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8.0),
              HigButton(
                key: const ValueKey<String>(
                  'quick_add_order_create_submit_btn',
                ),
                label: '立即立项并绑定单据',
                onPressed: () => widget.cubit.quickCreateAndBindOrder(
                  title: _quickTitleCtrl.text,
                  orderType: _selectedOrderType,
                  counterpartyId: _selectedPayeeId,
                  counterpartyName: _quickCounterpartyCtrl.text,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

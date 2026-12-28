import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/quick_add/application/quick_add_cubit.dart';
import 'package:fortuneboot/features/quick_add/data/quick_add_draft_and_recovery_models.dart';
import 'package:fortuneboot/features/quick_add/data/quick_add_models_and_service.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 极速记账台双槽加密草稿箱、不透明高对比覆盖仲裁卡、访客只读冻结保护、四项归航预检绯红卡、`30011` 单据乐观锁差异复核三路安全出口卡与 `28016 / 30016` 弱网未决恢复面板。
///
/// 【宽屏唯一挂载锚点铁律（《卷 A-02 §4.3 #2》&《卷 A-02 §6 #2》）】
/// 本组件**唯一挂载于 `StableEditorHost` 表单顶部**（宽屏双屏与平板三栏展开态下即右侧常驻工作台顶部，
/// 手机/半折/平板双栏 `640pt/768pt` 滑出面板同样统一承载；外层采用不透明 `surfaces.cardPrimary` `#FFFFFF / #1C1C1E` 底板，
/// 左栏总览与主流水页严禁重复渲染草稿箱）。
class QuickAddDraftAndRecoveryPanel extends StatelessWidget {
  const QuickAddDraftAndRecoveryPanel({
    required this.state,
    required this.cubit,
    super.key,
  });

  final QuickAddState state;
  final QuickAddCubit cubit;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool hasEncryptedStore =
        cubit.encryptedDraftAndPendingStore != null;

    final bool showReplayLifecycle =
        state.replayLifecycleBannerMessage != null &&
        state.replayLifecycleBannerMessage!.trim().isNotEmpty;
    final bool showOrderCasConflict = state.activeOrderCasConflict != null;
    final bool showPendingLock =
        state.activePendingSubmission != null && !showOrderCasConflict;
    final bool showOverwriteArbitration = state.overwriteArbitration != null;
    final bool showHomingWarnings = state.homingPrecheckFailures.isNotEmpty;
    final bool hasAnyStoredDrafts = state.currentBookCreateDraft != null ||
        state.currentBookEditDraft != null ||
        state.allUserDrafts.isNotEmpty;
    final bool showDraftAnchorBox =
        hasEncryptedStore && (hasAnyStoredDrafts || !state.isCopyMode);

    if (!showReplayLifecycle &&
        !showOrderCasConflict &&
        !showPendingLock &&
        !showOverwriteArbitration &&
        !showHomingWarnings &&
        !showDraftAnchorBox) {
      return const SizedBox.shrink();
    }

    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final AmountPrivacyMasker masker = maskState.masker;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // 1. X-Fortune-Bill-Lifecycle 删后回放三态提示（RECYCLED / DELETED）
            if (showReplayLifecycle) ...<Widget>[
              _buildReplayLifecycleCard(context: context, semantic: semantic),
              const SizedBox(height: 8.0),
            ],

            // 1B. 单据 V2 并发版本冲突 30011 动态 v{N} -> v{N+1} 差异复核与全五姿态三路安全出口卡
            if (showOrderCasConflict) ...<Widget>[
              _buildOrderCasDiffReviewCard(
                context: context,
                cas: state.activeOrderCasConflict!,
                semantic: semantic,
                surfaces: surfaces,
                masker: masker,
              ),
              const SizedBox(height: 8.0),
            ],

            // 2. 弱网超时未决提交持久化锁提示（支持普通流水 28016 与单据分录 30016 人工冲突阻断裁决）
            if (showPendingLock) ...<Widget>[
              _buildPendingSubmissionLockCard(
                context: context,
                semantic: semantic,
                surfaces: surfaces,
                masker: masker,
              ),
              const SizedBox(height: 8.0),
            ],

            // 3. 同槽覆盖不透明高对比仲裁卡（亮 #FEF2F2 底 + #991B1B 标题 + #9A5200 ↔ 变更明细；暗 #281114 底 + #FCA5A5 标题 + #FFB340 ↔ 变更明细）
            if (showOverwriteArbitration) ...<Widget>[
              _buildOpaqueOverwriteArbitrationCard(
                context: context,
                semantic: semantic,
                masker: masker,
                arbitration: state.overwriteArbitration!,
              ),
              const SizedBox(height: 8.0),
            ],

            // 4. 跨账本四项归航预检失效绯红汇总卡（原位标注全部失效原因并硬锁禁用提交）
            if (showHomingWarnings) ...<Widget>[
              _buildHomingPrecheckCrimsonCard(
                context: context,
                semantic: semantic,
              ),
              const SizedBox(height: 8.0),
            ],

            // 5. 五元组 AES-256-GCM 双槽草稿箱与访客只读冻结保护锚点
            if (showDraftAnchorBox)
              _buildDualSlotDraftBoxAnchor(
                context: context,
                semantic: semantic,
                surfaces: surfaces,
                masker: masker,
                hasAnyStoredDrafts: hasAnyStoredDrafts,
              ),
          ],
        );
      },
    );
  }

  Widget _buildOrderCasDiffReviewCard({
    required BuildContext context,
    required FinanceOrderCasConflictCompareDto cas,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required AmountPrivacyMasker masker,
  }) {
    final List<String> diffLines = cas.buildMaskedComparisonLines(
      masker,
      languageCode: context.languageCode,
    );
    final bool canResubmit =
        cas.canResubmitWithLatestVersion && !state.isSubmitting;
    final String resubmitLabel = context.tr(
      '刷新至 v${cas.remoteVersion} 并确认重提',
      'Refresh to v${cas.remoteVersion} & Resubmit',
    );

    return DecoratedBox(
      key: const ValueKey<String>('order_cas_diff_review_card'),
      decoration: BoxDecoration(
        color: semantic.dangerCrimson.tintSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(
          color: semantic.dangerCrimson.foreground,
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              context.tr(
                '关联单据已在其他设备更新 · ${cas.versionTransitionBadge} 内容核对',
                'Linked order updated elsewhere · ${cas.versionTransitionBadge} Review',
              ),
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w700,
                color: semantic.dangerCrimson.foreground,
              ),
            ),
            const SizedBox(height: 6.0),
            for (final String line in diffLines)
              Padding(
                padding: const EdgeInsets.only(bottom: 4.0),
                child: Semantics(
                  label: masker.formatSemanticsLabel(
                    visibleLabel: line,
                    english: context.isEn,
                  ),
                  excludeSemantics: true,
                  child: Text(
                    '• $line',
                    style: TextStyle(
                      fontSize: 12.0,
                      color: surfaces.primaryInk,
                    ),
                  ),
                ),
              ),
            if (!cas.canResubmitWithLatestVersion &&
                cas
                    .resubmitBlockedReasonForLocale(context.languageCode)
                    .isNotEmpty) ...<Widget>[
              const SizedBox(height: 4.0),
              Text(
                '! ${cas.resubmitBlockedReasonForLocale(context.languageCode)}',
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w700,
                  color: semantic.pendingAmber.foreground,
                ),
              ),
            ],
            const SizedBox(height: 10.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                // 刷新重提按钮：远端已归档 CLOSE(1000) / 待核对硬锁 / 动作移出白名单时严格渲染为 58 色不透明禁用灰（亮 6.15:1 / 暗 5.81:1）硬锁！
                HigTouchTarget(
                  key: const ValueKey<String>(
                    'order_cas_refresh_and_resubmit_btn',
                  ),
                  semanticsLabel: canResubmit
                      ? resubmitLabel
                      : context.tr(
                          '$resubmitLabel（已锁定禁用）',
                          '$resubmitLabel (Disabled)',
                        ),
                  onTap: canResubmit
                      ? () => cubit.confirmOrderCasRefreshAndResubmit()
                      : null,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: canResubmit
                          ? semantic.focusBlue.foreground
                          : surfaces.disabledContainer,
                      borderRadius: BorderRadius.circular(10.0),
                      border: Border.all(
                        color: canResubmit
                            ? semantic.focusBlue.foreground
                            : surfaces.cardDivider,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12.0,
                        vertical: 10.0,
                      ),
                      child: Center(
                        widthFactor: 1.0,
                        child: BalancedCjkLabel(
                          resubmitLabel,
                          maxLines: 2,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: canResubmit
                                ? surfaces.cardPrimary
                                : surfaces.disabledForeground,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // 全五姿态常驻安全出口 ①：查看最新单据详情 (v{N+1})
                HigButton(
                  key: const ValueKey<String>(
                    'order_cas_escape_view_latest_detail_btn',
                  ),
                  label: context.tr(
                    '查看最新单据详情 (v${cas.remoteVersion})',
                    'View Latest Order (v${cas.remoteVersion})',
                  ),
                  variant: HigButtonVariant.secondary,
                  onPressed: () => cubit.escapeOrderCasToViewLatestDetail(),
                ),

                // 全五姿态常驻安全出口 ②：改选其他进行中单据
                HigButton(
                  key: const ValueKey<String>(
                    'order_cas_escape_switch_other_order_btn',
                  ),
                  label: context.tr('改选其他进行中单据', 'Switch to Another Order'),
                  variant: HigButtonVariant.secondary,
                  onPressed: () => cubit.escapeOrderCasToSelectOtherOrder(),
                ),

                // 全五姿态常驻安全出口 ③：转为普通流水草稿（新建/复制单据分录草稿零数据丢失剥离单据上下文）
                if (cas.isEntryCreateOrCopyDraft)
                  HigButton(
                    key: const ValueKey<String>(
                      'order_cas_escape_convert_ordinary_draft_btn',
                    ),
                    label: context.tr('转为普通流水草稿', 'Convert to Regular Bill Draft'),
                    variant: HigButtonVariant.secondary,
                    onPressed: () => cubit.escapeOrderCasToOrdinaryBillDraft(),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReplayLifecycleCard({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
  }) {
    final SemanticColorCard card =
        state.lastReplayLifecycleHeader == BillLifecycleHeader.deleted
            ? semantic.dangerCrimson
            : semantic.pendingAmber;
    return DecoratedBox(
      key: const ValueKey<String>('quick_add_replay_lifecycle_banner'),
      decoration: BoxDecoration(
        color: card.tintSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: card.foreground, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Wrap(
          spacing: 8.0,
          runSpacing: 6.0,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              context.trMsg(state.replayLifecycleBannerMessage!),
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w700,
                color: card.foreground,
              ),
            ),
            HigActionChip(
              key: const ValueKey<String>(
                'quick_add_dismiss_replay_lifecycle_btn',
              ),
              label: context.tr('知道了', 'Got It'),
              semanticCard: card,
              onTap: cubit.dismissReplayLifecycleBanner,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPendingSubmissionLockCard({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required AmountPrivacyMasker masker,
  }) {
    final PendingSubmissionRecord rec = state.activePendingSubmission!;
    final bool isConflict =
        state.pendingRecoveryStage == PendingRecoveryStage.replayConflictManual;
    final bool isOrder30016Conflict = isConflict &&
        (rec.pipeline == PendingPipelineKind.orderV2Entry ||
            state.pendingConflictBizCode ==
                FortuneBizCodes.orderIdempotentPayloadConflict);
    final SemanticColorCard card =
        isConflict ? semantic.dangerCrimson : semantic.pendingAmber;
    final DecimalMoney amt =
        DecimalMoney.tryParse(rec.baseline.signedAmountText) ??
            DecimalMoney.zero;
    final String sym = QuickAddEquationSummary.currencySymbolForIso(
      rec.bookCurrency,
    );
    final String maskedAmt = masker.formatMoney(
      amt,
      currencyPrefix: sym,
      spaceAfterPrefix: false,
    );

    final String headingText = isOrder30016Conflict
        ? context.tr(
            '重复提交保护：提交内容有变动，请先核对单据最新明细',
            'Idempotency Guard: Payload changed, please verify latest order entries',
          )
        : (isConflict
            ? context.tr(
                '重复提交保护：请先在流水页核对是否已入账',
                'Duplicate Guard: Please check Ledger to verify if already recorded',
              )
            : context.tr(
                '网络波动防重保护：正在确认上一笔账单状态',
                'Network Retry Guard: Verifying previous submission status',
              ));

    return DecoratedBox(
      key: ValueKey<String>(
        isOrder30016Conflict
            ? 'order_idempotency_conflict_30016_card'
            : 'quick_add_pending_lock_card',
      ),
      decoration: BoxDecoration(
        color: card.tintSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: card.foreground, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              headingText,
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w700,
                color: card.foreground,
              ),
            ),
            const SizedBox(height: 4.0),
            Semantics(
              label: masker.formatSemanticsLabel(
                visibleLabel: context.tr(
                  '未决流水：${rec.baseline.title} · $maskedAmt ${rec.bookCurrency}',
                  'Pending entry: ${rec.baseline.title} · $maskedAmt ${rec.bookCurrency}',
                ),
                english: context.isEn,
              ),
              excludeSemantics: true,
              child: Text(
                context.tr(
                  '未决流水：${rec.baseline.title} · $maskedAmt ${rec.bookCurrency} · ${state.pendingStatusMessage ?? "等待重连校验或两步人工核对"}',
                  'Pending: ${rec.baseline.title} · $maskedAmt ${rec.bookCurrency} · ${context.trMsg(state.pendingStatusMessage ?? "等待重连校验或两步人工核对")}',
                ),
                style: TextStyle(
                  fontSize: 12.0,
                  color: surfaces.primaryInk,
                ),
              ),
            ),
            const SizedBox(height: 8.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                if (!isConflict)
                  HigButton(
                    key: const ValueKey<String>('quick_add_pending_retry_btn'),
                    label: context.tr('重新连接并确认状态', 'Reconnect & Verify Status'),
                    onPressed: () => cubit.attemptPendingSubmissionRecovery(),
                  ),
                if (isOrder30016Conflict) ...<Widget>[
                  HigButton(
                    key: const ValueKey<String>(
                      'order_conflict_30016_inspect_order_btn',
                    ),
                    label: context.tr('刷新查看单据分录核实', 'Inspect Order Entries'),
                    onPressed: cubit.inspectOrderEntriesFor30016Conflict,
                  ),
                  HigButton(
                    key: const ValueKey<String>(
                      'order_conflict_30016_reset_new_req_btn',
                    ),
                    label: context.tr('返回重新编辑提交', 'Edit & Submit as New'),
                    variant: HigButtonVariant.secondary,
                    onPressed: () =>
                        cubit.unlock30016ConflictAndRotateNewRequestId(),
                  ),
                ],
                HigButton(
                  key: const ValueKey<String>(
                    'quick_add_pending_confirm_recorded_clear_btn',
                  ),
                  label: context.tr('已确认远端入账·清理未决', 'Already Recorded · Clear Lock'),
                  variant: HigButtonVariant.secondary,
                  onPressed: () => cubit.confirmPendingRecordedAndClearOnly(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOpaqueOverwriteArbitrationCard({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required AmountPrivacyMasker masker,
    required QuickAddOverwriteArbitrationRequest arbitration,
  }) {
    final String diffText = arbitration.buildBidirectionalDiffLine(
      masker,
      languageCode: context.languageCode,
    );

    return DecoratedBox(
      key: const ValueKey<String>('quick_add_overwrite_arbitration_card'),
      decoration: BoxDecoration(
        // 严格采用不透明 #FEF2F2（亮） / #281114（暗）底板
        color: semantic.dangerCrimson.tintSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(
          color: semantic.dangerCrimson.foreground,
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // 标题：#991B1B / #FEF2F2 = 7.60:1（亮），#FCA5A5 / #281114 = 9.37:1（暗）
            BalancedCjkLabel(
              context.tr('发现已有未完成的草稿（是否替换？）', 'Replace Existing Unfinished Draft?'),
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w700,
                color: semantic.dangerCrimson.foreground,
              ),
            ),
            const SizedBox(height: 6.0),
            // 双向变更明细：#9A5200 / #FEF2F2 = 5.36:1（亮），#FFB340 / #281114 = 9.97:1（暗）
            Text(
              diffText,
              key: const ValueKey<String>(
                'quick_add_overwrite_arbitration_diff_text',
              ),
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w700,
                color: semantic.pendingAmber.foreground,
              ),
            ),
            const SizedBox(height: 10.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                HigButton(
                  key: const ValueKey<String>(
                    'quick_add_arbitration_overwrite_btn',
                  ),
                  label: context.tr('覆盖为当前草稿', 'Replace with Current'),
                  variant: HigButtonVariant.danger,
                  onPressed: () => cubit.confirmOverwriteStoredDraft(),
                ),
                HigButton(
                  key: const ValueKey<String>(
                    'quick_add_arbitration_keep_prev_btn',
                  ),
                  label: context.tr('保留上一份草稿', 'Keep Previous Draft'),
                  variant: HigButtonVariant.secondary,
                  onPressed: () => cubit.keepPreviousStoredDraft(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomingPrecheckCrimsonCard({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('quick_add_homing_warning_card'),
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              context.tr(
                '四项归航预检告警：已切回原账本并锁定入账，请重选下方标红失效项',
                'Draft Preflight Alert: Switched to source ledger. Reselect invalid items highlighted below.',
              ),
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w700,
                color: semantic.dangerCrimson.foreground,
              ),
            ),
            const SizedBox(height: 4.0),
            for (final HomingPrecheckFailureItem item
                in state.homingPrecheckFailures)
              Padding(
                padding: const EdgeInsets.only(top: 2.0),
                child: Text(
                  '! ${context.trMsg(item.reasonZh)}',
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    color: semantic.dangerCrimson.foreground,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDualSlotDraftBoxAnchor({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required AmountPrivacyMasker masker,
    required bool hasAnyStoredDrafts,
  }) {
    // 【P1-11】无待恢复草稿且非访客冻结提示态时 0px 完全隐形（保留宽屏锚点坐标满足 G-M3-03，手动「暂存」已收拢至顶栏）
    if (!hasAnyStoredDrafts && !state.isVisitorDraftFrozen) {
      return const SizedBox(
        key: ValueKey<String>('quick_add_dual_slot_draft_box_anchor'),
        width: double.infinity,
        height: 0.0,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: DecoratedBox(
        key: const ValueKey<String>('quick_add_dual_slot_draft_box_anchor'),
        decoration: BoxDecoration(
          // 不透明 #FFFFFF / #1C1C1E 主卡片底板
          color: surfaces.cardPrimary,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: surfaces.cardDivider),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              BalancedCjkLabel(
                state.isVisitorDraftFrozen
                    ? context.tr(
                        '有未完成的记账草稿（当前访客只读可预览）',
                        'Unfinished Drafts (Read-Only Viewer Preview)',
                      )
                    : context.tr('有未完成的记账草稿', 'Unfinished Drafts'),
                key: state.isVisitorDraftFrozen
                    ? const ValueKey<String>(
                        'quick_add_visitor_frozen_draft_banner',
                      )
                    : const ValueKey<String>('quick_add_draft_box_title'),
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w700,
                  color: state.isVisitorDraftFrozen
                      ? semantic.pendingAmber.foreground
                      : surfaces.primaryInk,
                ),
              ),
              if (hasAnyStoredDrafts) ...<Widget>[
                const SizedBox(height: 8.0),
                for (final EncryptedDraftRecord rec in state.allUserDrafts) ...<
                  Widget
                >[
                  _buildStoredDraftRow(
                    context: context,
                    record: rec,
                    semantic: semantic,
                    surfaces: surfaces,
                    masker: masker,
                  ),
                  const SizedBox(height: 4.0),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStoredDraftRow({
    required BuildContext context,
    required EncryptedDraftRecord record,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required AmountPrivacyMasker masker,
  }) {
    final QuickAddDraftFormSnapshot snap =
        QuickAddDraftFormSnapshot.fromJson(record.formStateJson);
    final bool isSameBook = record.slotKey.bookId == state.bookId &&
        record.slotKey.groupId == state.groupId;
    final String slotBadge = record.slotKey.slot == DraftSlotKind.edit
        ? context.tr('修改草稿', 'Edit Draft')
        : context.tr('新建草稿', 'New Draft');
    final String otherBookLabel = record.bookName.trim().isNotEmpty
        ? record.bookName.trim()
        : context.tr('其他账本', 'Other Ledger');
    final String scopeLabel = isSameBook
        ? '${context.tr("当前账本", "Current Ledger")} · $slotBadge'
        : '$otherBookLabel · $slotBadge';
    final String sym = QuickAddEquationSummary.currencySymbolForIso(
      snap.effectiveCurrencyCode,
    );
    final String maskedMoney = masker.formatMoney(
      snap.previewMoney,
      currencyPrefix: sym,
      spaceAfterPrefix: false,
    );
    final String rowIdSuffix =
        '${record.slotKey.bookId}_${record.slotKey.slot.wireKey}';
    final bool isPreviewExpanded =
        state.previewingFrozenDraftSlot == record.slotKey;

    return DecoratedBox(
      key: ValueKey<String>('quick_add_stored_draft_row_$rowIdSuffix'),
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              '$scopeLabel · ${snap.effectiveTitleDisplayForLocale(context.languageCode)} · $maskedMoney ${snap.effectiveCurrencyCode}',
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 6.0),
            if (state.isVisitorDraftFrozen) ...<Widget>[
              // 访客只读冻结态：100% 隐藏恢复/放弃/覆盖可变按钮，仅展示 >= 44x44pt「预览备忘」与「复制全部备忘」
              Wrap(
                spacing: 8.0,
                runSpacing: 6.0,
                children: <Widget>[
                  HigActionChip(
                    key: ValueKey<String>(
                      'quick_add_frozen_preview_btn_$rowIdSuffix',
                    ),
                    label: isPreviewExpanded
                        ? context.tr('收起备忘', 'Hide Memo')
                        : context.tr('预览备忘', 'Preview Memo'),
                    semanticCard: semantic.pendingAmber,
                    onTap: () =>
                        cubit.togglePreviewFrozenDraftMemo(record.slotKey),
                  ),
                  HigActionChip(
                    key: ValueKey<String>(
                      'quick_add_frozen_copy_memo_btn_$rowIdSuffix',
                    ),
                    label: context.tr('复制全部备忘', 'Copy Memo'),
                    semanticCard: semantic.focusBlue,
                    onTap: () => cubit.copyFrozenDraftMemoText(
                      record.slotKey,
                      masker: masker,
                    ),
                  ),
                ],
              ),
              if (isPreviewExpanded) ...<Widget>[
                const SizedBox(height: 6.0),
                Text(
                  snap.buildReadOnlyMemoText(
                    masker,
                    bookLabel: record.bookName.isNotEmpty
                        ? record.bookName
                        : '#${record.slotKey.bookId}',
                    languageCode: context.languageCode,
                  ),
                  key: ValueKey<String>(
                    'quick_add_frozen_memo_preview_$rowIdSuffix',
                  ),
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.secondaryInk,
                  ),
                ),
              ],
            ] else
              Wrap(
                spacing: 8.0,
                runSpacing: 6.0,
                children: <Widget>[
                  HigActionChip(
                    key: ValueKey<String>(
                      'quick_add_restore_draft_btn_$rowIdSuffix',
                    ),
                    label: isSameBook
                        ? context.tr('恢复草稿', 'Restore Draft')
                        : context.tr('切回原账本并恢复草稿', 'Switch Ledger & Restore'),
                    semanticCard: semantic.systemSuccessTeal,
                    onTap: () =>
                        cubit.restoreDraftWithHomingPrecheck(record.slotKey),
                  ),
                  HigActionChip(
                    key: ValueKey<String>(
                      'quick_add_discard_draft_btn_$rowIdSuffix',
                    ),
                    label: context.tr('放弃草稿', 'Discard'),
                    semanticCard: semantic.dangerCrimson,
                    onTap: () => cubit.discardStoredDraftSlot(record.slotKey),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

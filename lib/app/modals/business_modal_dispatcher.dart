import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/app/security/applock_recovery_modal.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/auth_onboarding/auth_onboarding.dart';
import 'package:fortuneboot/features/groups_books/groups_books.dart';
import 'package:fortuneboot/features/settings_diagnostics/settings_diagnostics.dart';

/// `L1` 16 类专属业务模态弹窗统一双射调度层（100% 穷尽映射 `BusinessModalKind.values`，复用 `HigAdaptiveModal` 五姿态零跨折痕容器）。
///
/// 当前已完整点亮 **`10 / 16`** 个生产级业务模态弹窗（`M2-P1` 4 项 + `M2-P2` 6 项）：
/// - `#1 handshake_detail` (`HandshakeDetailModal`)
/// - `#2 pwd_change` (`PasswordChangeModal` · 每次 `openNonce` 全新空白控制器，零预填空框禁提)
/// - `#3 applock_recovery` (`AppLockRecoveryModal` · 只读锁定 `serverOrigin + username` 联机 RSA `/login` 重设 PIN)
/// - `#4 group_create` (`GroupCreateModal` · 任意已登录用户新建分组，`SelectOptionDto.label` 币种代码绑定)
/// - `#5 group_modify` (`GroupModifyModal` · 双基线只读锁定并原样回传 `defaultCurrency`)
/// - `#6 group_delete_confirm` (`GroupDeleteConfirmModal` · 高危二次确认与 `21006` 跨成员默认组拦截)
/// - `#7 member_remove_fallback` (`MemberRemoveFallbackModal` · 统一 `switchDefaultGroupAtomic` 默认组安全回退确认)
/// - `#8 book_create` (`BookCreateModal` · 无创建期启停开关，强制 `enable = true`)
/// - `#11 balance_adjust` (`BalanceAdjustModal` · `bookActorPermission` 四必填字段 + 初开/切类型/切户三场景置空禁提)
/// - `#14 log_detail` (`AuditLogDetailModal` · `1.0x~3.0x` 自动折行零横向溢出)
/// 剩余 6 个枚举槽位（`#9, #10, #12, #13, #15, #16`）由后续字典/归物/导入/洞察阶段填充生产表单。
class BusinessModalDispatcher extends StatelessWidget {
  const BusinessModalDispatcher({
    required this.posture,
    super.key,
    this.defaultPasswordChangePayload,
  });

  /// 当前已落地完整生产级交互组件的 10 类业务弹窗集合（供门禁 `G-M2-02 / G-M2-03` 反射断言）。
  static const Set<BusinessModalKind> productionImplementedModalKinds =
      <BusinessModalKind>{
    BusinessModalKind.handshakeDetail,
    BusinessModalKind.pwdChange,
    BusinessModalKind.applockRecovery,
    BusinessModalKind.groupCreate,
    BusinessModalKind.groupModify,
    BusinessModalKind.groupDeleteConfirm,
    BusinessModalKind.memberRemoveFallback,
    BusinessModalKind.bookCreate,
    BusinessModalKind.balanceAdjust,
    BusinessModalKind.logDetail,
  };

  final PostureMetrics posture;
  final PasswordChangeModalPayload? defaultPasswordChangePayload;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BusinessModalHostCubit, BusinessModalHostState>(
      builder: (BuildContext context, BusinessModalHostState modalState) {
        final BusinessModalRequest? req = modalState.activeRequest;
        if (req == null) {
          return const SizedBox.shrink();
        }
        final BusinessModalHostCubit hostCubit =
            context.read<BusinessModalHostCubit>();

        return HigAdaptiveModal(
          key: ValueKey<String>(
            'business_modal_container_${req.kind.wireKey}_${req.openNonce}',
          ),
          posture: posture,
          title: req.kind.titleZh,
          wideDialogMaxWidth: 480.0,
          fullScreenLightbox: req.kind.isFullScreenLightbox,
          tabletDualStyle: req.kind.prefersSlideOverOnTabletDual
              ? HigTabletDualModalStyle.slideOver336
              : HigTabletDualModalStyle.centeredDialog360,
          onClose: hostCubit.closeModal,
          child: KeyedSubtree(
            key: ValueKey<String>(
              'business_modal_body_${req.kind.wireKey}_nonce_${req.openNonce}',
            ),
            child: _buildModalContentForRequest(
              context: context,
              request: req,
              hostCubit: hostCubit,
            ),
          ),
        );
      },
    );
  }

  Widget _buildModalContentForRequest({
    required BuildContext context,
    required BusinessModalRequest request,
    required BusinessModalHostCubit hostCubit,
  }) {
    final Object? payload = request.payload;

    switch (request.kind) {
      case BusinessModalKind.handshakeDetail:
        final HandshakeDetailModalPayload effectivePayload =
            payload is HandshakeDetailModalPayload
                ? payload
                : const HandshakeDetailModalPayload(rawEndpointUrl: '');
        return HandshakeDetailModal(payload: effectivePayload);

      case BusinessModalKind.pwdChange:
        final PasswordChangeModalPayload effectivePayload =
            payload is PasswordChangeModalPayload
                ? payload
                : (defaultPasswordChangePayload ??
                    PasswordChangeModalPayload(
                      onPasswordChangedReloginRequired: hostCubit.closeModal,
                    ));
        return PasswordChangeModal(payload: effectivePayload);

      case BusinessModalKind.applockRecovery:
        return AppLockRecoveryModal(
          onRecoveryCompleted: hostCubit.closeModal,
        );

      case BusinessModalKind.groupCreate:
        final GroupCreateModalPayload effectivePayload =
            payload is GroupCreateModalPayload
                ? payload
                : GroupCreateModalPayload(onCompleted: hostCubit.closeModal);
        return GroupCreateModal(payload: effectivePayload);

      case BusinessModalKind.groupModify:
        final GroupModifyModalPayload effectivePayload =
            payload is GroupModifyModalPayload
                ? payload
                : GroupModifyModalPayload(
                    groupId: 1,
                    initialGroupName: '',
                    lockedDefaultCurrency: 'CNY',
                    onCompleted: hostCubit.closeModal,
                  );
        return GroupModifyModal(payload: effectivePayload);

      case BusinessModalKind.groupDeleteConfirm:
        final GroupDeleteConfirmModalPayload effectivePayload =
            payload is GroupDeleteConfirmModalPayload
                ? payload
                : GroupDeleteConfirmModalPayload(
                    groupId: 1,
                    groupName: '当前分组',
                    onCompleted: hostCubit.closeModal,
                  );
        return GroupDeleteConfirmModal(payload: effectivePayload);

      case BusinessModalKind.memberRemoveFallback:
        final MemberRemoveFallbackModalPayload effectivePayload =
            payload is MemberRemoveFallbackModalPayload
                ? payload
                : MemberRemoveFallbackModalPayload(
                    groupId: 1,
                    groupName: '当前分组',
                    userGroupRelationId: 1,
                    memberUsername: 'member',
                    memberDisplayName: '协作成员',
                    onCompleted: hostCubit.closeModal,
                  );
        return MemberRemoveFallbackModal(payload: effectivePayload);

      case BusinessModalKind.bookCreate:
        final BookCreateModalPayload effectivePayload =
            payload is BookCreateModalPayload
                ? payload
                : BookCreateModalPayload(
                    groupId: 1,
                    onCompleted: hostCubit.closeModal,
                  );
        return BookCreateModal(payload: effectivePayload);

      case BusinessModalKind.balanceAdjust:
        final BalanceAdjustModalPayload effectivePayload =
            payload is BalanceAdjustModalPayload
                ? payload
                : BalanceAdjustModalPayload(
                    bookId: 1,
                    groupId: 1,
                    onCompleted: hostCubit.closeModal,
                  );
        return BalanceAdjustModal(payload: effectivePayload);

      case BusinessModalKind.logDetail:
        final AuditLogDetailModalPayload effectivePayload =
            payload is AuditLogDetailModalPayload
                ? payload
                : const AuditLogDetailModalPayload(
                    category: AuditLogDetailCategory.operationLog,
                    recordIdText: '0',
                    title: '审计日志详情',
                    statusLabel: '正常',
                    isSuccess: true,
                    timestampText: '',
                  );
        return AuditLogDetailModal(payload: effectivePayload);

      case BusinessModalKind.dictForm:
      case BusinessModalKind.dictHardDelete:
      case BusinessModalKind.goodsLightbox:
      case BusinessModalKind.importedBillsModal:
      case BusinessModalKind.calendarDayDrawer:
      case BusinessModalKind.includePolicy:
        return _RegisteredModalContractSlotCard(kind: request.kind);
    }
  }
}

class _RegisteredModalContractSlotCard extends StatelessWidget {
  const _RegisteredModalContractSlotCard({required this.kind});

  final BusinessModalKind kind;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final SemanticColorCard toneCard = kind.isHighRiskConfirmation
        ? semantic.dangerCrimson
        : semantic.focusBlue;

    return DecoratedBox(
      key: ValueKey<String>('modal_${kind.wireKey}_root'),
      decoration: BoxDecoration(
        color: toneCard.tintSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: toneCard.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            BalancedCjkLabel(
              '#${kind.slotNumber} ${kind.titleZh}',
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: toneCard.foreground,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              '模态契约标识：${kind.wireKey} · 所属视图：${kind.sourceViewCode}',
              style: TextStyle(
                fontSize: 12.0,
                color: surfaces.primaryInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

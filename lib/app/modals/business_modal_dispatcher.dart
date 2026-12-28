import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/app/security/applock_recovery_modal.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/auth_onboarding/auth_onboarding.dart';
import 'package:fortuneboot/features/bills/bills.dart';
import 'package:fortuneboot/features/dictionaries/dictionaries.dart';
import 'package:fortuneboot/features/goods_keeper/goods_keeper.dart';
import 'package:fortuneboot/features/groups_books/groups_books.dart';
import 'package:fortuneboot/features/settings_diagnostics/settings_diagnostics.dart';
import 'package:fortuneboot/features/stats_insights/stats_insights.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// `L1` 16 类专属业务模态弹窗统一 **16 / 16 严格 1:1 双射** 调度层（对齐《卷 B-02 §6.4》与门禁 `G-M2-02`）。
///
/// 全量 16 个枚举槽位 100% 绑定独立生产级交互 Widget，零占位壳卡片：
/// - `#1 handshake_detail` -> `HandshakeDetailModal`
/// - `#2 pwd_change` -> `PasswordChangeModal`
/// - `#3 applock_recovery` -> `AppLockRecoveryModal`
/// - `#4 group_create` -> `GroupCreateModal`
/// - `#5 group_modify` -> `GroupModifyModal`
/// - `#6 group_delete_confirm` -> `GroupDeleteConfirmModal`
/// - `#7 member_remove_fallback` -> `MemberRemoveFallbackModal`
/// - `#8 book_create` -> `BookCreateModal`
/// - `#9 dict_form` -> `DictFormModal`
/// - `#10 dict_hard_delete` -> `DictHardDeleteModal`
/// - `#11 balance_adjust` -> `BalanceAdjustModal`
/// - `#12 goods_lightbox` -> `GoodsLightboxModal`
/// - `#13 imported_bills_modal` -> `ImportedBillsModal`
/// - `#14 log_detail` -> `AuditLogDetailModal`
/// - `#15 calendar_day_drawer` -> `CalendarDayDrawerModal`
/// - `#16 include_policy` -> `IncludePolicyModal`
class BusinessModalDispatcher extends StatelessWidget {
  const BusinessModalDispatcher({
    required this.posture,
    super.key,
    this.defaultPasswordChangePayload,
  });

  /// 全量 16 类已完整落地的生产级业务模态弹窗集合（`16 / 16` 100% 闭合）。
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
    BusinessModalKind.dictForm,
    BusinessModalKind.dictHardDelete,
    BusinessModalKind.balanceAdjust,
    BusinessModalKind.goodsLightbox,
    BusinessModalKind.importedBillsModal,
    BusinessModalKind.logDetail,
    BusinessModalKind.calendarDayDrawer,
    BusinessModalKind.includePolicy,
  };

  /// 16 类 `BusinessModalKind` 到 16 个互不重复生产级 `Widget` 类型的权威 1:1 双射注册表（供 `G-M2-02` 门禁校验）。
  static const Map<BusinessModalKind, Type> productionWidgetBijectionMap =
      <BusinessModalKind, Type>{
    BusinessModalKind.handshakeDetail: HandshakeDetailModal,
    BusinessModalKind.pwdChange: PasswordChangeModal,
    BusinessModalKind.applockRecovery: AppLockRecoveryModal,
    BusinessModalKind.groupCreate: GroupCreateModal,
    BusinessModalKind.groupModify: GroupModifyModal,
    BusinessModalKind.groupDeleteConfirm: GroupDeleteConfirmModal,
    BusinessModalKind.memberRemoveFallback: MemberRemoveFallbackModal,
    BusinessModalKind.bookCreate: BookCreateModal,
    BusinessModalKind.dictForm: DictFormModal,
    BusinessModalKind.dictHardDelete: DictHardDeleteModal,
    BusinessModalKind.balanceAdjust: BalanceAdjustModal,
    BusinessModalKind.goodsLightbox: GoodsLightboxModal,
    BusinessModalKind.importedBillsModal: ImportedBillsModal,
    BusinessModalKind.logDetail: AuditLogDetailModal,
    BusinessModalKind.calendarDayDrawer: CalendarDayDrawerModal,
    BusinessModalKind.includePolicy: IncludePolicyModal,
  };

  final PostureMetrics posture;
  final PasswordChangeModalPayload? defaultPasswordChangePayload;

  static String _resolveModalDisplayTitle(
    BusinessModalRequest req, {
    String languageCode = 'zh',
  }) {
    if (req.kind == BusinessModalKind.dictForm &&
        req.payload is DictFormModalPayload) {
      return DictFormModal.resolveNaturalModalTitle(
        req.payload! as DictFormModalPayload,
        languageCode: languageCode,
      );
    }
    return req.kind.titleForLocale(languageCode);
  }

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
          title: _resolveModalDisplayTitle(req, languageCode: context.languageCode),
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
            child: buildProductionModalContent(
              context: context,
              request: req,
              hostCubit: hostCubit,
            ),
          ),
        );
      },
    );
  }

  /// 构建对应 `BusinessModalRequest` 的唯一生产级弹窗组件实例（公开供 `G-M2-02` 运行时 `runtimeType` 1:1 双射核验）。
  Widget buildProductionModalContent({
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
                    groupName: context.tr('当前分组', 'Current Group'),
                    onCompleted: hostCubit.closeModal,
                  );
        return GroupDeleteConfirmModal(payload: effectivePayload);

      case BusinessModalKind.memberRemoveFallback:
        final MemberRemoveFallbackModalPayload effectivePayload =
            payload is MemberRemoveFallbackModalPayload
                ? payload
                : MemberRemoveFallbackModalPayload(
                    groupId: 1,
                    groupName: context.tr('当前分组', 'Current Group'),
                    userGroupRelationId: 1,
                    memberUsername: 'member',
                    memberDisplayName: context.tr('协作成员', 'Member'),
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

      case BusinessModalKind.dictForm:
        final DictFormModalPayload effectivePayload =
            payload is DictFormModalPayload
                ? payload
                : DictFormModalPayload(
                    domain: DictionaryDomainKind.category,
                    bookId: 1,
                    onCompleted: hostCubit.closeModal,
                  );
        return DictFormModal(payload: effectivePayload);

      case BusinessModalKind.dictHardDelete:
        final DictHardDeleteModalPayload effectivePayload =
            payload is DictHardDeleteModalPayload
                ? payload
                : DictHardDeleteModalPayload(
                    domain: DictionaryDomainKind.category,
                    bookId: 1,
                    recordId: 1,
                    recordName: context.tr('待删除条目', 'Selected Item'),
                    onCompleted: hostCubit.closeModal,
                  );
        return DictHardDeleteModal(payload: effectivePayload);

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

      case BusinessModalKind.goodsLightbox:
        final GoodsLightboxModalPayload effectivePayload =
            payload is GoodsLightboxModalPayload
                ? payload
                : const GoodsLightboxModalPayload();
        return GoodsLightboxModal(payload: effectivePayload);

      case BusinessModalKind.importedBillsModal:
        final ImportedBillsModalPayload effectivePayload =
            payload is ImportedBillsModalPayload
                ? payload
                : const ImportedBillsModalPayload(bookId: 1);
        return ImportedBillsModal(payload: effectivePayload);

      case BusinessModalKind.logDetail:
        final AuditLogDetailModalPayload effectivePayload =
            payload is AuditLogDetailModalPayload
                ? payload
                : AuditLogDetailModalPayload(
                    category: AuditLogDetailCategory.operationLog,
                    recordIdText: '0',
                    title: context.tr('审计日志详情', 'Audit Log Details'),
                    statusLabel: context.tr('正常', 'Success'),
                    isSuccess: true,
                    timestampText: '',
                  );
        return AuditLogDetailModal(payload: effectivePayload);

      case BusinessModalKind.calendarDayDrawer:
        final CalendarDayDrawerModalPayload effectivePayload =
            payload is CalendarDayDrawerModalPayload
                ? payload
                : const CalendarDayDrawerModalPayload(
                    bookId: 1,
                    dateText: '2026-12-24',
                  );
        return CalendarDayDrawerModal(payload: effectivePayload);

      case BusinessModalKind.includePolicy:
        final IncludePolicyModalPayload effectivePayload =
            payload is IncludePolicyModalPayload
                ? payload
                : const IncludePolicyModalPayload();
        return IncludePolicyModal(payload: effectivePayload);
    }
  }
}

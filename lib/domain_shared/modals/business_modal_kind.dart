import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/money/decimal_money.dart';
import 'package:fortuneboot/core/network/https_only_endpoint_guard.dart';
import 'package:fortuneboot/core/network/tofu_tls_http_client_factory.dart';
import 'package:fortuneboot/domain_shared/auth/auth_models.dart';
import 'package:fortuneboot/domain_shared/master_data/master_data_shared_contracts.dart';
import 'package:fortuneboot/domain_shared/rbac/rbac_capabilities.dart';
import 'package:meta/meta.dart';

/// 16 类专属业务模态弹窗唯一权威枚举注册表（严格 1:1 闭合映射《卷 B-02 §6.4》）。
enum BusinessModalKind {
  handshakeDetail(
    1,
    'handshake_detail',
    'View 1.1',
    '实例连接四步探针与 256-bit 钉扎诊断',
  ),
  pwdChange(
    2,
    'pwd_change',
    'View 1.4',
    '修改登录密码',
  ),
  applockRecovery(
    3,
    'applock_recovery',
    'View 1.5',
    '忘记本地锁 · 联机身份核验恢复',
  ),
  groupCreate(
    4,
    'group_create',
    'View 2.1',
    '新建财务分组',
  ),
  groupModify(
    5,
    'group_modify',
    'View 2.1',
    '编辑分组治理',
  ),
  groupDeleteConfirm(
    6,
    'group_delete_confirm',
    'View 2.1',
    '删除财务分组高危确认',
  ),
  memberRemoveFallback(
    7,
    'member_remove_fallback',
    'View 2.2',
    '移除分组成员与默认组安全回退确认',
  ),
  bookCreate(
    8,
    'book_create',
    'View 2.3',
    '新建账本（默认启用）',
  ),
  dictForm(
    9,
    'dict_form',
    'Views 3.1~3.4',
    '主数据字典新增与编辑',
  ),
  dictHardDelete(
    10,
    'dict_hard_delete',
    'Views 3.1~3.4',
    '字典回收站彻底删除确认',
  ),
  balanceAdjust(
    11,
    'balance_adjust',
    'View 4.1',
    '资金账户余额校准',
  ),
  goodsLightbox(
    12,
    'goods_lightbox',
    'View 4.4',
    '归物票据与铭牌附件预览灯箱',
  ),
  importedBillsModal(
    13,
    'imported_bills_modal',
    'View 5.2',
    'Excel 导入入账回执明细',
  ),
  logDetail(
    14,
    'log_detail',
    'View 6.3',
    '审计日志完整详情',
  ),
  calendarDayDrawer(
    15,
    'calendar_day_drawer',
    'View 6.1',
    '单日逐笔收支明细抽屉',
  ),
  includePolicy(
    16,
    'include_policy',
    'View 6.2',
    '统计口径契约与默认显隐说明',
  );

  const BusinessModalKind(
    this.slotNumber,
    this.wireKey,
    this.sourceViewCode,
    this.titleZh,
  );

  static const int expectedTotalModalCount = 16;

  final int slotNumber;
  final String wireKey;
  final String sourceViewCode;
  final String titleZh;

  /// 平板双栏姿态是否优先采用右侧 `336pt` Slide-Over 侧滑抽屉（对齐《卷 B-02 §6.4》#9/#15）。
  bool get prefersSlideOverOnTabletDual =>
      this == BusinessModalKind.dictForm ||
      this == BusinessModalKind.calendarDayDrawer;

  /// 是否为全屏沉浸翻页灯箱（半折态仍锁定上半屏 `<= 41%` 严禁跨横折痕）。
  bool get isFullScreenLightbox => this == BusinessModalKind.goodsLightbox;

  /// 是否为高危二次确认弹窗。
  bool get isHighRiskConfirmation =>
      this == BusinessModalKind.groupDeleteConfirm ||
      this == BusinessModalKind.memberRemoveFallback ||
      this == BusinessModalKind.dictHardDelete;

  static BusinessModalKind? tryFromWireKey(String? raw) {
    if (raw == null) {
      return null;
    }
    final String clean = raw.trim();
    for (final BusinessModalKind item in BusinessModalKind.values) {
      if (item.wireKey == clean) {
        return item;
      }
    }
    return null;
  }

  static BusinessModalKind fromWireKey(String raw) {
    final BusinessModalKind? matched = tryFromWireKey(raw);
    if (matched == null) {
      throw ArgumentError.value(raw, 'raw', '未注册的 BusinessModalKind 标识');
    }
    return matched;
  }
}

/// `#1 handshake_detail` 四步探针单项状态枚举。
enum HandshakeProbeStepStatus {
  idle,
  running,
  succeeded,
  failed,
}

/// `#1 handshake_detail` 模态弹窗跨层纯领域载荷。
@immutable
class HandshakeDetailModalPayload extends Equatable {
  const HandshakeDetailModalPayload({
    required this.rawEndpointUrl,
    this.apiPrefix = '',
    this.guardPassed = true,
    this.guardBlockReasonCode,
    this.guardMessage = 'AUTHENTICATED_HTTPS 传输门禁核验通过',
    this.origin,
    this.stage0Probe,
    this.pinnedSha256Fingerprint,
    this.stage1Snapshot,
    this.apiVersionProbeStatus = HandshakeProbeStepStatus.idle,
    this.configProbeStatus = HandshakeProbeStepStatus.idle,
    this.icpProbeStatus = HandshakeProbeStepStatus.idle,
    this.rsaKeyProbeStatus = HandshakeProbeStepStatus.idle,
    this.pendingRevocationCount = 0,
    this.lastRevocationStatusNote,
    this.onCommit64HexPin,
    this.onFlushRevocationOutbox,
  });

  final String rawEndpointUrl;
  final String apiPrefix;
  final bool guardPassed;
  final String? guardBlockReasonCode;
  final String guardMessage;
  final ServerOriginKey? origin;
  final Stage0TlsProbeResult? stage0Probe;
  final String? pinnedSha256Fingerprint;
  final Stage1BootstrapConfigSnapshot? stage1Snapshot;
  final HandshakeProbeStepStatus apiVersionProbeStatus;
  final HandshakeProbeStepStatus configProbeStatus;
  final HandshakeProbeStepStatus icpProbeStatus;
  final HandshakeProbeStepStatus rsaKeyProbeStatus;
  final int pendingRevocationCount;
  final String? lastRevocationStatusNote;

  /// 提交用户粘贴的 64-hex 或 `fortuneboot-pin://` 配对码回调。
  final Future<void> Function(String rawPinOrUri)? onCommit64HexPin;

  /// 手动触发待注销旧票队列重放回调。
  final Future<int> Function()? onFlushRevocationOutbox;

  @override
  List<Object?> get props => <Object?>[
        rawEndpointUrl,
        apiPrefix,
        guardPassed,
        guardBlockReasonCode,
        guardMessage,
        origin,
        stage0Probe,
        pinnedSha256Fingerprint,
        stage1Snapshot,
        apiVersionProbeStatus,
        configProbeStatus,
        icpProbeStatus,
        rsaKeyProbeStatus,
        pendingRevocationCount,
        lastRevocationStatusNote,
      ];
}

/// `#2 pwd_change` 修改登录密码弹窗跨层纯领域载荷。
///
/// 【工程约束 / 防误报】严禁在此载荷中声明任何 `initialOldPassword` / `initialNewPassword` 字段，
/// 从源头保证 `#2 pwd_change` 每次打开 100% 零预填、零上次残留！
@immutable
class PasswordChangeModalPayload extends Equatable {
  const PasswordChangeModalPayload({
    this.rsaPublicKeyBase64,
    this.passwordRsaTransportSupported,
    this.onSubmitPasswordChange,
    this.onPasswordChangedReloginRequired,
  });

  final String? rsaPublicKeyBase64;
  final bool? passwordRsaTransportSupported;

  /// 可选自定义改密提交处理器（未注入时默认走标准 `PasswordChangeSubmissionService`）。
  final Future<void> Function({
    required String oldPassword,
    required String newPassword,
  })? onSubmitPasswordChange;

  /// 改密成功并完成会话驱逐后的回调（如切回登录页提示使用新密码重新登录）。
  final void Function()? onPasswordChangedReloginRequired;

  @override
  List<Object?> get props => <Object?>[
        rsaPublicKeyBase64,
        passwordRsaTransportSupported,
      ];
}

/// `#4 group_create` 新建财务分组弹窗跨层纯领域载荷（对全部已登录用户开放，新建后自动成为新组 `OWNER`）。
@immutable
class GroupCreateModalPayload extends Equatable {
  const GroupCreateModalPayload({
    this.currencyOptions = const <SelectOptionDto>[],
    this.bookTemplateOptions = const <SelectOptionDto>[],
    this.initialTemplateRemark,
    this.onLoadOptions,
    this.onLoadTemplateRemark,
    this.onSubmitCreateGroup,
    this.onCompleted,
  });

  final List<SelectOptionDto> currencyOptions;
  final List<SelectOptionDto> bookTemplateOptions;
  final String? initialTemplateRemark;

  final Future<(List<SelectOptionDto>, List<SelectOptionDto>)> Function()?
      onLoadOptions;
  final Future<String?> Function(int templateId)? onLoadTemplateRemark;
  final Future<void> Function({
    required String groupName,
    required String defaultCurrency,
    required int? bookTemplate,
    required bool enable,
    required String remark,
  })? onSubmitCreateGroup;
  final void Function()? onCompleted;

  @override
  List<Object?> get props => <Object?>[
        currencyOptions,
        bookTemplateOptions,
        initialTemplateRemark,
      ];
}

/// `#5 group_modify` 编辑分组治理弹窗跨层纯领域载荷（仅本组 `OWNER=1` 可用，双基线只读锁定并原样回传 `defaultCurrency`）。
@immutable
class GroupModifyModalPayload extends Equatable {
  const GroupModifyModalPayload({
    required this.groupId,
    required this.initialGroupName,
    required this.lockedDefaultCurrency,
    this.initialDefaultBookId,
    this.initialEnable = true,
    this.initialRemark = '',
    this.enabledBooksInGroup = const <FortuneBookSummaryDto>[],
    this.isPersonalDefaultGroup = false,
    this.targetGroupRole = GroupRole.owner,
    this.onSubmitModifyGroup,
    this.onCompleted,
  });

  final int groupId;
  final String initialGroupName;
  final String lockedDefaultCurrency;
  final int? initialDefaultBookId;
  final bool initialEnable;
  final String initialRemark;
  final List<FortuneBookSummaryDto> enabledBooksInGroup;
  final bool isPersonalDefaultGroup;
  final GroupRole? targetGroupRole;

  final Future<void> Function({
    required int groupId,
    required String groupName,
    required String defaultCurrency,
    required int? defaultBookId,
    required bool enable,
    required String remark,
  })? onSubmitModifyGroup;
  final void Function()? onCompleted;

  @override
  List<Object?> get props => <Object?>[
        groupId,
        initialGroupName,
        lockedDefaultCurrency,
        initialDefaultBookId,
        initialEnable,
        initialRemark,
        enabledBooksInGroup,
        isPersonalDefaultGroup,
        targetGroupRole,
      ];
}

/// `#6 group_delete_confirm` 删除财务分组高危二次确认弹窗跨层纯领域载荷（显式捕获 `21006` 跨成员默认组占用）。
@immutable
class GroupDeleteConfirmModalPayload extends Equatable {
  const GroupDeleteConfirmModalPayload({
    required this.groupId,
    required this.groupName,
    this.isPersonalDefaultGroup = false,
    this.targetGroupRole = GroupRole.owner,
    this.onConfirmDeleteGroup,
    this.onCompleted,
  });

  final int groupId;
  final String groupName;
  final bool isPersonalDefaultGroup;
  final GroupRole? targetGroupRole;
  final Future<void> Function(int groupId)? onConfirmDeleteGroup;
  final void Function()? onCompleted;

  @override
  List<Object?> get props => <Object?>[
        groupId,
        groupName,
        isPersonalDefaultGroup,
        targetGroupRole,
      ];
}

/// `#7 member_remove_fallback` 移除分组成员与 `switchDefaultGroupAtomic` 默认组回退确认弹窗跨层纯领域载荷。
@immutable
class MemberRemoveFallbackModalPayload extends Equatable {
  const MemberRemoveFallbackModalPayload({
    required this.groupId,
    required this.groupName,
    required this.userGroupRelationId,
    required this.memberUsername,
    required this.memberDisplayName,
    this.memberRole,
    this.isSelfMember = false,
    this.targetGroupRole = GroupRole.owner,
    this.onConfirmRemoveMember,
    this.onCompleted,
  });

  final int groupId;
  final String groupName;
  final int userGroupRelationId;
  final String memberUsername;
  final String memberDisplayName;
  final GroupRole? memberRole;
  final bool isSelfMember;
  final GroupRole? targetGroupRole;
  final Future<void> Function(int userGroupRelationId)? onConfirmRemoveMember;
  final void Function()? onCompleted;

  @override
  List<Object?> get props => <Object?>[
        groupId,
        groupName,
        userGroupRelationId,
        memberUsername,
        memberDisplayName,
        memberRole,
        isSelfMember,
        targetGroupRole,
      ];
}

/// `#8 book_create` 新建账本弹窗跨层纯领域载荷（对齐 `FortuneBookService.java:152` 强制默认启用，**不设创建期启停开关**）。
@immutable
class BookCreateModalPayload extends Equatable {
  const BookCreateModalPayload({
    required this.groupId,
    this.inheritedGroupCurrency = 'CNY',
    this.targetGroupRole = GroupRole.owner,
    this.currencyOptions = const <SelectOptionDto>[],
    this.bookTemplateOptions = const <SelectOptionDto>[],
    this.enabledAccounts = const <EnabledAccountOptionDto>[],
    this.onLoadOptions,
    this.onLoadTemplateRemark,
    this.onSubmitCreateBook,
    this.onCompleted,
  });

  final int groupId;
  final String inheritedGroupCurrency;
  final GroupRole? targetGroupRole;
  final List<SelectOptionDto> currencyOptions;
  final List<SelectOptionDto> bookTemplateOptions;
  final List<EnabledAccountOptionDto> enabledAccounts;

  final Future<
          (
            List<SelectOptionDto>,
            List<SelectOptionDto>,
            List<EnabledAccountOptionDto>
          )> Function()? onLoadOptions;
  final Future<String?> Function(int templateId)? onLoadTemplateRemark;
  final Future<void> Function({
    required int groupId,
    required String bookName,
    required String defaultCurrency,
    required int? bookTemplate,
    required int? defaultExpenseAccountId,
    required int? defaultIncomeAccountId,
    required int? defaultTransferOutAccountId,
    required int? defaultTransferInAccountId,
    required int? sort,
    required String remark,
  })? onSubmitCreateBook;
  final void Function()? onCompleted;

  @override
  List<Object?> get props => <Object?>[
        groupId,
        inheritedGroupCurrency,
        targetGroupRole,
        currencyOptions,
        bookTemplateOptions,
        enabledAccounts,
      ];
}

/// `#11 balance_adjust` 资金账户余额校准弹窗跨层纯领域载荷（`G-M2-03` 最核心门禁！）。
///
/// 【工程约束 / 防误报】严禁在此载荷中声明任何 `initialTargetBalance` 字段！
/// 初次打开、切换账户类型筛选、切换目标账户时，目标实盘余额输入框一律 100% 强制置空 `""` 并禁用提交按钮。
@immutable
class BalanceAdjustModalPayload extends Equatable {
  const BalanceAdjustModalPayload({
    required this.bookId,
    required this.groupId,
    this.initialAccount,
    this.candidateAccounts = const <EnabledAccountOptionDto>[],
    this.serverTimezone = 'Asia/Shanghai',
    this.initialTradeTimeText,
    this.targetGroupRole = GroupRole.owner,
    this.onSubmitBalanceAdjust,
    this.onCompleted,
  });

  final int? bookId;
  final int? groupId;
  final EnabledAccountOptionDto? initialAccount;
  final List<EnabledAccountOptionDto> candidateAccounts;
  final String serverTimezone;
  final String? initialTradeTimeText;
  final GroupRole? targetGroupRole;

  final Future<void> Function({
    required int bookId,
    required int accountId,
    required DecimalMoney targetBalance,
    required String tradeTime,
    String? title,
    String? remark,
  })? onSubmitBalanceAdjust;
  final void Function()? onCompleted;

  @override
  List<Object?> get props => <Object?>[
        bookId,
        groupId,
        initialAccount,
        candidateAccounts,
        serverTimezone,
        initialTradeTimeText,
        targetGroupRole,
      ];
}

/// `#14 log_detail` 审计日志种类枚举。
enum AuditLogDetailCategory {
  loginLog,
  operationLog,
}

/// `#14 log_detail` 单条登录日志 / 操作日志完整详情跨层载荷。
@immutable
class AuditLogDetailModalPayload extends Equatable {
  const AuditLogDetailModalPayload({
    required this.category,
    required this.recordIdText,
    required this.title,
    required this.statusLabel,
    required this.isSuccess,
    required this.timestampText,
    this.username = '',
    this.userIdText = '',
    this.operatorTypeStr = '',
    this.ipAddress = '',
    this.location = '',
    this.httpMethod = '',
    this.requestModule = '',
    this.businessTypeStr = '',
    this.requestUrl = '',
    this.calledMethod = '',
    this.browser = '',
    this.operationSystem = '',
    this.operationParam = '',
    this.operationResult = '',
    this.errorStack = '',
  });

  final AuditLogDetailCategory category;
  final String recordIdText;
  final String title;
  final String statusLabel;
  final bool isSuccess;
  final String timestampText;
  final String username;
  final String userIdText;
  final String operatorTypeStr;
  final String ipAddress;
  final String location;
  final String httpMethod;
  final String requestModule;
  final String businessTypeStr;
  final String requestUrl;
  final String calledMethod;
  final String browser;
  final String operationSystem;
  final String operationParam;
  final String operationResult;
  final String errorStack;

  @override
  List<Object?> get props => <Object?>[
        category,
        recordIdText,
        title,
        statusLabel,
        isSuccess,
        timestampText,
        username,
        userIdText,
        operatorTypeStr,
        ipAddress,
        location,
        httpMethod,
        requestModule,
        businessTypeStr,
        requestUrl,
        calledMethod,
        browser,
        operationSystem,
        operationParam,
        operationResult,
        errorStack,
      ];
}

/// 单次唤起业务模态弹窗请求快照（携带单调自增 `openNonce`，确保二次打开强制重建全新空白表单 State）。
@immutable
class BusinessModalRequest extends Equatable {
  const BusinessModalRequest({
    required this.kind,
    required this.openNonce,
    this.payload,
  });

  final BusinessModalKind kind;
  final int openNonce;
  final Object? payload;

  @override
  List<Object?> get props => <Object?>[kind, openNonce, payload];
}

@immutable
class BusinessModalHostState extends Equatable {
  const BusinessModalHostState({
    this.activeRequest,
    this.nextNonce = 1,
  });

  static const BusinessModalHostState idle = BusinessModalHostState();

  final BusinessModalRequest? activeRequest;
  final int nextNonce;

  bool get isOpen => activeRequest != null;

  @override
  List<Object?> get props => <Object?>[activeRequest, nextNonce];
}

/// `L3` 全局 16 类业务模态弹窗统一状态控制器（解耦 `L2` 各业务模块弹窗唤起与 `L1` 容器承载，严守零横向依赖）。
class BusinessModalHostCubit extends Cubit<BusinessModalHostState> {
  BusinessModalHostCubit() : super(BusinessModalHostState.idle);

  void openModal(
    BusinessModalKind kind, {
    Object? payload,
  }) {
    final int nonce = state.nextNonce;
    emit(
      BusinessModalHostState(
        activeRequest: BusinessModalRequest(
          kind: kind,
          openNonce: nonce,
          payload: payload,
        ),
        nextNonce: nonce + 1,
      ),
    );
  }

  void closeModal() {
    if (state.activeRequest == null) {
      return;
    }
    emit(
      BusinessModalHostState(
        nextNonce: state.nextNonce,
      ),
    );
  }
}

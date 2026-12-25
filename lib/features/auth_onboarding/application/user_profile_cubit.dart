import 'dart:typed_data';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/components/masked_toast_overlay.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:meta/meta.dart';

/// View 1.4 个人资料与账号注销工作台不可变状态快照。
@immutable
class UserProfileState extends Equatable {
  const UserProfileState({
    this.isLoadingProfile = false,
    this.isSavingProfile = false,
    this.isUploadingAvatar = false,
    this.isLoadingDeletionPrecheck = false,
    this.isDeletingAccount = false,
    this.profile,
    this.groupDeletionImpacts = const <GroupSelfDeletionImpactItem>[],
    this.lastWipeReport,
    this.statusMessage,
    this.errorMessage,
    this.selfDeleteErrorMessage,
  });

  final bool isLoadingProfile;
  final bool isSavingProfile;
  final bool isUploadingAvatar;
  final bool isLoadingDeletionPrecheck;
  final bool isDeletingAccount;
  final UserProfileDetailDto? profile;
  final List<GroupSelfDeletionImpactItem> groupDeletionImpacts;
  final ScopedAccountWipeVerificationReport? lastWipeReport;
  final String? statusMessage;
  final String? errorMessage;
  final String? selfDeleteErrorMessage;

  UserProfileState copyWith({
    bool? isLoadingProfile,
    bool? isSavingProfile,
    bool? isUploadingAvatar,
    bool? isLoadingDeletionPrecheck,
    bool? isDeletingAccount,
    UserProfileDetailDto? profile,
    List<GroupSelfDeletionImpactItem>? groupDeletionImpacts,
    ScopedAccountWipeVerificationReport? lastWipeReport,
    String? statusMessage,
    bool clearStatus = false,
    String? errorMessage,
    bool clearError = false,
    String? selfDeleteErrorMessage,
    bool clearSelfDeleteError = false,
  }) {
    return UserProfileState(
      isLoadingProfile: isLoadingProfile ?? this.isLoadingProfile,
      isSavingProfile: isSavingProfile ?? this.isSavingProfile,
      isUploadingAvatar: isUploadingAvatar ?? this.isUploadingAvatar,
      isLoadingDeletionPrecheck:
          isLoadingDeletionPrecheck ?? this.isLoadingDeletionPrecheck,
      isDeletingAccount: isDeletingAccount ?? this.isDeletingAccount,
      profile: profile ?? this.profile,
      groupDeletionImpacts: groupDeletionImpacts ?? this.groupDeletionImpacts,
      lastWipeReport: lastWipeReport ?? this.lastWipeReport,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      selfDeleteErrorMessage: clearSelfDeleteError
          ? null
          : (selfDeleteErrorMessage ?? this.selfDeleteErrorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isLoadingProfile,
        isSavingProfile,
        isUploadingAvatar,
        isLoadingDeletionPrecheck,
        isDeletingAccount,
        profile,
        groupDeletionImpacts,
        lastWipeReport,
        statusMessage,
        errorMessage,
        selfDeleteErrorMessage,
      ];
}

/// View 1.4 个人资料、头像上传、`#2 pwd_change` 改密唤起与非内置超管逐组三分支注销协调控制器。
class UserProfileCubit extends Cubit<UserProfileState> {
  UserProfileCubit({
    required UserProfileLifecyclePort profilePort,
    required ActiveScopeCubit activeScopeCubit,
    UserGroupsDeletionPrecheckPort? groupsPrecheckPort,
    FilePickerPort? filePickerPort,
    BusinessModalHostCubit? modalHostCubit,
    MaskedToastController? toastController,
    bool? Function()? passwordRsaTransportSupportedProvider,
  })  : _profilePort = profilePort,
        _activeScopeCubit = activeScopeCubit,
        _groupsPrecheckPort = groupsPrecheckPort,
        _filePickerPort = filePickerPort,
        _modalHostCubit = modalHostCubit,
        _toastController = toastController,
        _passwordRsaSupportedProvider = passwordRsaTransportSupportedProvider,
        super(const UserProfileState());

  final UserProfileLifecyclePort _profilePort;
  final ActiveScopeCubit _activeScopeCubit;
  final UserGroupsDeletionPrecheckPort? _groupsPrecheckPort;
  final FilePickerPort? _filePickerPort;
  final BusinessModalHostCubit? _modalHostCubit;
  final MaskedToastController? _toastController;
  final bool? Function()? _passwordRsaSupportedProvider;

  /// 加载 `GET /system/user/profile` 资料快照，并对非内置超管同步拉取逐组实时三分支注销影响预检。
  Future<void> loadProfileAndGroupPrecheck() async {
    emit(
      state.copyWith(
        isLoadingProfile: true,
        clearError: true,
        clearStatus: true,
      ),
    );
    try {
      final UserProfileDetailDto detail = await _profilePort.fetchUserProfile();
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          isLoadingProfile: false,
          profile: detail,
        ),
      );
      if (!_activeScopeCubit.authorizer.isBuiltInSuperAdmin) {
        await refreshGroupDeletionPrecheck();
      }
    } on Object catch (e) {
      if (isClosed) {
        return;
      }
      // 离线或无服务端连接时回退展示当前会话缓存快照
      final UserDto? cached = _activeScopeCubit.state.currentUser?.userInfo;
      emit(
        state.copyWith(
          isLoadingProfile: false,
          profile: state.profile ??
              (cached == null
                  ? null
                  : UserProfileDetailDto(
                      userId: cached.userId,
                      roleId: cached.roleId,
                      roleName: cached.roleName,
                      username: cached.username,
                      nickname: cached.nickname,
                      email: cached.email,
                      phoneNumber: cached.phoneNumber,
                      sex: cached.sex,
                      avatar: cached.avatar,
                      loginIp: cached.loginIp,
                      remark: cached.remark,
                    )),
          errorMessage: _formatError(e),
        ),
      );
    }
  }

  /// 提交四字段完整回传 `PUT /system/user/profile`。
  Future<bool> saveFourFieldProfile({
    required String nickname,
    required String phoneNumber,
    required String email,
    required int sex,
  }) async {
    final UpdateUserProfileCommandDto command = UpdateUserProfileCommandDto(
      nickname: nickname,
      phoneNumber: phoneNumber,
      email: email,
      sex: sex,
    );
    try {
      command.validateOrThrow();
    } on ValidationFailure catch (e) {
      emit(state.copyWith(errorMessage: e.message, clearStatus: true));
      return false;
    }

    emit(
      state.copyWith(
        isSavingProfile: true,
        clearError: true,
        clearStatus: true,
      ),
    );
    try {
      final UserProfileDetailDto updated =
          await _profilePort.updateUserProfile(command);
      if (isClosed) {
        return true;
      }
      emit(
        state.copyWith(
          isSavingProfile: false,
          profile: updated,
          statusMessage: '个人资料已更新并同步至全局会话',
        ),
      );
      _toastController?.show(
        '个人资料已保存',
        severity: MaskedToastSeverity.success,
      );
      return true;
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isSavingProfile: false,
            errorMessage: _formatError(e),
          ),
        );
      }
      return false;
    }
  }

  /// 通过 `FilePickerPort` 选择图片或直接上传给定字节流至 `POST /system/user/profile/avatar`（字段名 `"avatarfile"`）。
  Future<bool> pickOrUploadAvatar({
    Uint8List? explicitBytes,
    String explicitFileName = 'avatar.png',
    String explicitMimeType = 'image/png',
  }) async {
    Uint8List? targetBytes = explicitBytes;
    String targetName = explicitFileName;
    String targetMime = explicitMimeType;

    if (targetBytes == null) {
      final FilePickerPort? picker = _filePickerPort;
      if (picker == null) {
        emit(state.copyWith(errorMessage: '当前环境未挂载文件选择器'));
        return false;
      }
      final List<PickedAttachmentDescriptor> picked =
          await picker.pickReceiptAttachments(remainingQuota: 1);
      if (picked.isEmpty) {
        return false;
      }
      targetBytes = picked.first.bytes;
      targetName = picked.first.fileName;
      targetMime = picked.first.mimeType ?? 'image/png';
    }

    emit(
      state.copyWith(
        isUploadingAvatar: true,
        clearError: true,
        clearStatus: true,
      ),
    );
    try {
      final String imgUrl = await _profilePort.uploadAvatar(
        fileName: targetName,
        fileBytes: targetBytes,
        mimeType: targetMime,
      );
      if (!isClosed) {
        final UserProfileDetailDto? current = state.profile;
        emit(
          state.copyWith(
            isUploadingAvatar: false,
            profile: current?.copyWith(avatar: imgUrl),
            statusMessage: '头像上传成功：$imgUrl',
          ),
        );
      }
      _toastController?.show(
        '个人头像已更新',
        severity: MaskedToastSeverity.success,
      );
      return true;
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isUploadingAvatar: false,
            errorMessage: _formatError(e),
          ),
        );
      }
      return false;
    }
  }

  /// 唤起 `#2 BusinessModalKind.pwdChange` 专属业务模态弹窗（每次打开三个密码框 100% 全新空串初始化）。
  void openPasswordChangeModal() {
    _modalHostCubit?.openModal(
      BusinessModalKind.pwdChange,
      payload: PasswordChangeModalPayload(
        passwordRsaTransportSupported: _passwordRsaSupportedProvider?.call(),
        onSubmitPasswordChange: ({
          required String oldPassword,
          required String newPassword,
        }) =>
            _profilePort.updatePasswordAndEvictSession(
          oldPassword: oldPassword,
          newPassword: newPassword,
        ),
        onPasswordChangedReloginRequired: () {
          _modalHostCubit.closeModal();
          _toastController?.show(
            '登录密码修改成功，请使用新密码重新登录',
            severity: MaskedToastSeverity.success,
          );
        },
      ),
    );
  }

  /// 实时刷新当前用户全部分组在自助注销时的三分支处置影响列表。
  Future<void> refreshGroupDeletionPrecheck() async {
    final OrthogonalRbacAuthorizer authorizer = _activeScopeCubit.authorizer;
    if (authorizer.isBuiltInSuperAdmin || _groupsPrecheckPort == null) {
      return;
    }
    final int uid = state.profile?.userId ??
        _activeScopeCubit.state.snapshot.userId ??
        _activeScopeCubit.state.currentUser?.userInfo.userId ??
        0;
    final String uname = state.profile?.username.isNotEmpty == true
        ? state.profile!.username
        : _activeScopeCubit.state.username;

    emit(
      state.copyWith(
        isLoadingDeletionPrecheck: true,
        clearSelfDeleteError: true,
      ),
    );
    try {
      final List<GroupSelfDeletionImpactItem> items =
          await _groupsPrecheckPort.inspectUserGroupsForSelfDeletion(
        currentUserId: uid,
        currentUsername: uname,
        authorizer: authorizer,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoadingDeletionPrecheck: false,
            groupDeletionImpacts: items,
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoadingDeletionPrecheck: false,
            selfDeleteErrorMessage: '分组影响预检读取失败：${_formatError(e)}',
          ),
        );
      }
    }
  }

  /// 提交全基线 RSA 验密账号自助注销（`DELETE /system/user/profile` + 作用域级密码学粉碎）。
  Future<ScopedAccountWipeVerificationReport?> submitSelfDeleteAccount({
    required String plainPassword,
  }) async {
    if (_activeScopeCubit.authorizer.isBuiltInSuperAdmin) {
      emit(
        state.copyWith(
          selfDeleteErrorMessage: '内置超级管理员禁止自助注销账号',
        ),
      );
      return null;
    }
    if (plainPassword.trim().isEmpty) {
      emit(
        state.copyWith(
          selfDeleteErrorMessage: '请输入当前登录密码后再确认注销',
        ),
      );
      return null;
    }

    emit(
      state.copyWith(
        isDeletingAccount: true,
        clearSelfDeleteError: true,
      ),
    );
    try {
      final ScopedAccountWipeVerificationReport report = await _profilePort
          .selfDeleteAccountWithRsaAndShredScope(plainPassword: plainPassword);
      if (!isClosed) {
        emit(
          state.copyWith(
            isDeletingAccount: false,
            lastWipeReport: report,
            statusMessage: '账号已永久注销，当前作用域本地密文资产已粉碎归零',
          ),
        );
      }
      _toastController?.show('账号已安全注销，本机 PIN 锁保持不变');
      return report;
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isDeletingAccount: false,
            selfDeleteErrorMessage: _formatError(e),
          ),
        );
      }
      return null;
    }
  }

  static String _formatError(Object error) {
    return switch (error) {
      final ValidationFailure ex => ex.message,
      final RbacPermissionDeniedException ex => ex.message,
      final FortuneBusinessException ex =>
        '${ex.message} (code=${ex.bizCode})',
      _ => error.toString(),
    };
  }
}

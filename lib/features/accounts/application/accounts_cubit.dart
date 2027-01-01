import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/data/accounts_models_and_service.dart';
import 'package:meta/meta.dart';

/// 资金账户页内表单模式枚举。
enum AccountEditorMode {
  hidden,
  creating,
  editing,
}

@immutable
class AccountsCenterState extends Equatable {
  AccountsCenterState({
    this.isLoading = false,
    this.isMutating = false,
    this.activeGroupId,
    this.activeAccounts = const <FortuneAccountVo>[],
    this.archivedDisabledAccounts = const <FortuneAccountVo>[],
    this.recycledAccounts = const <FortuneAccountVo>[],
    FortuneAssetsLiabilitiesVo? assetsLiabilitiesSummary,
    this.isArchivedExpanded = false,
    this.isRecycleBinOpen = false,
    this.highlightedRestoredAccountId,
    this.editorMode = AccountEditorMode.hidden,
    this.initialCreateType = AccountTypeEnum.current,
    this.editingAccount,
    this.statusNotice,
    this.errorMessage,
  }) : assetsLiabilitiesSummary =
            assetsLiabilitiesSummary ?? FortuneAssetsLiabilitiesVo();

  final bool isLoading;
  final bool isMutating;
  final int? activeGroupId;
  final List<FortuneAccountVo> activeAccounts;
  final List<FortuneAccountVo> archivedDisabledAccounts;
  final List<FortuneAccountVo> recycledAccounts;
  final FortuneAssetsLiabilitiesVo assetsLiabilitiesSummary;
  final bool isArchivedExpanded;
  final bool isRecycleBinOpen;

  /// 从账户回收站恢复后自动高亮并展开四向权限核查抽屉的账户 ID（对齐《卷 A-02 §6.4》）。
  final int? highlightedRestoredAccountId;

  final AccountEditorMode editorMode;
  final AccountTypeEnum initialCreateType;
  final FortuneAccountVo? editingAccount;
  final String? statusNotice;
  final String? errorMessage;

  List<FortuneAccountVo> accountsForType(AccountTypeEnum type) =>
      activeAccounts
          .where((FortuneAccountVo a) => a.accountType == type)
          .toList(growable: false);

  AccountsCenterState copyWith({
    bool? isLoading,
    bool? isMutating,
    int? activeGroupId,
    List<FortuneAccountVo>? activeAccounts,
    List<FortuneAccountVo>? archivedDisabledAccounts,
    List<FortuneAccountVo>? recycledAccounts,
    FortuneAssetsLiabilitiesVo? assetsLiabilitiesSummary,
    bool? isArchivedExpanded,
    bool? isRecycleBinOpen,
    int? highlightedRestoredAccountId,
    bool clearHighlightedRestored = false,
    AccountEditorMode? editorMode,
    AccountTypeEnum? initialCreateType,
    FortuneAccountVo? editingAccount,
    bool clearEditingAccount = false,
    String? statusNotice,
    bool clearStatusNotice = false,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return AccountsCenterState(
      isLoading: isLoading ?? this.isLoading,
      isMutating: isMutating ?? this.isMutating,
      activeGroupId: activeGroupId ?? this.activeGroupId,
      activeAccounts: activeAccounts ?? this.activeAccounts,
      archivedDisabledAccounts:
          archivedDisabledAccounts ?? this.archivedDisabledAccounts,
      recycledAccounts: recycledAccounts ?? this.recycledAccounts,
      assetsLiabilitiesSummary:
          assetsLiabilitiesSummary ?? this.assetsLiabilitiesSummary,
      isArchivedExpanded: isArchivedExpanded ?? this.isArchivedExpanded,
      isRecycleBinOpen: isRecycleBinOpen ?? this.isRecycleBinOpen,
      highlightedRestoredAccountId: clearHighlightedRestored
          ? null
          : (highlightedRestoredAccountId ?? this.highlightedRestoredAccountId),
      editorMode: editorMode ?? this.editorMode,
      initialCreateType: initialCreateType ?? this.initialCreateType,
      editingAccount:
          clearEditingAccount ? null : (editingAccount ?? this.editingAccount),
      statusNotice:
          clearStatusNotice ? null : (statusNotice ?? this.statusNotice),
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isLoading,
        isMutating,
        activeGroupId,
        activeAccounts,
        archivedDisabledAccounts,
        recycledAccounts,
        assetsLiabilitiesSummary,
        isArchivedExpanded,
        isRecycleBinOpen,
        highlightedRestoredAccountId,
        editorMode,
        initialCreateType,
        editingAccount,
        statusNotice,
        errorMessage,
      ];
}

/// View 4.1 四类资金账户全生命周期与 `#11 balance_adjust` 余额校准状态控制器。
class AccountsCubit extends Cubit<AccountsCenterState> {
  AccountsCubit({
    required AccountsApiService apiService,
    required ActiveScopeCubit activeScopeCubit,
    this.modalHostCubit,
    this.coordinationCubit,
    bool autoLoadOnInit = false,
  })  : _apiService = apiService,
        _activeScopeCubit = activeScopeCubit,
        super(AccountsCenterState()) {
    _scopeSubscription = _activeScopeCubit.stream.listen(_onActiveScopeChanged);
    if (autoLoadOnInit) {
      _onActiveScopeChanged(_activeScopeCubit.state);
    }
  }

  final AccountsApiService _apiService;
  final ActiveScopeCubit _activeScopeCubit;
  final BusinessModalHostCubit? modalHostCubit;
  final BillStreamCoordinationCubit? coordinationCubit;

  void _notifyAccountMasterDataMutated({
    required int? groupId,
    required String action,
  }) {
    coordinationCubit?.notifyMasterDataMutated(
      groupId: groupId ?? currentGroupId,
      mutationAction: action,
    );
  }
  StreamSubscription<ActiveScopeState>? _scopeSubscription;
  int _lastObservedSessionEpoch = -1;
  int _lastObservedGroupId = -1;

  OrthogonalRbacAuthorizer get authorizer => _activeScopeCubit.authorizer;

  GroupRole? get currentGroupRole => _activeScopeCubit.state.groupRole;

  int? get currentGroupId => _activeScopeCubit.currentScopeSnapshot.groupId;

  int? get currentBookId => _activeScopeCubit.currentScopeSnapshot.bookId;

  String get currentBaseCurrency =>
      _activeScopeCubit.currentScopeSnapshot.baseCurrency;

  GroupCapabilities get currentGroupCapabilities =>
      authorizer.capabilitiesForGroup(currentGroupRole);

  BookCapabilities get currentBookCapabilities =>
      authorizer.capabilitiesForBook(currentGroupRole);

  void _onActiveScopeChanged(ActiveScopeState nextScope) {
    final int? nextGroupId = nextScope.snapshot.groupId;
    if (!nextScope.snapshot.hasAuthenticatedSession ||
        nextGroupId == null ||
        nextGroupId <= 0) {
      _lastObservedSessionEpoch = -1;
      _lastObservedGroupId = -1;
      return;
    }
    if (!nextScope.groupCapabilities.groupVisitorPermission) {
      return;
    }
    final int nextEpoch = nextScope.snapshot.sessionEpoch;
    if (nextEpoch != _lastObservedSessionEpoch ||
        nextGroupId != _lastObservedGroupId) {
      _lastObservedSessionEpoch = nextEpoch;
      _lastObservedGroupId = nextGroupId;
      unawaited(loadAccountsForCurrentGroup());
    }
  }

  /// 拉取当前活跃分组下的正常账户（`recycleBin: false`）、回收站账户（`recycleBin: true`）与净资产汇总。
  Future<void> loadAccountsForCurrentGroup({
    int? groupIdOverride,
    int? preserveHighlightAccountId,
    bool autoCloseEmptyRecycleBin = false,
  }) async {
    final int? gid = groupIdOverride ?? currentGroupId;
    if (!authorizer.isAuthenticated || gid == null || gid <= 0) {
      return;
    }
    if (!currentGroupCapabilities.groupVisitorPermission) {
      return;
    }
    _lastObservedSessionEpoch = _activeScopeCubit.currentScopeSnapshot.sessionEpoch;
    _lastObservedGroupId = gid;

    emit(
      state.copyWith(
        isLoading: true,
        activeGroupId: gid,
        clearErrorMessage: true,
      ),
    );

    try {
      final AccountsPageDto normalPage = await _apiService.getAccountPage(
        groupId: gid,
        recycleBin: false,
        authorizer: authorizer,
        targetGroupRole: currentGroupRole,
      );
      final AccountsPageDto recyclePage = await _apiService.getAccountPage(
        groupId: gid,
        recycleBin: true,
        authorizer: authorizer,
        targetGroupRole: currentGroupRole,
      );

      final List<FortuneAccountVo> activeRows = normalPage.rows
          .where((FortuneAccountVo a) => a.enable && !a.recycleBin)
          .toList(growable: false);
      final List<FortuneAccountVo> archivedRows = normalPage.rows
          .where((FortuneAccountVo a) => !a.enable && !a.recycleBin)
          .toList(growable: false);
      final List<FortuneAccountVo> recycledRows = recyclePage.rows;

      final FortuneAssetsLiabilitiesVo summary =
          await _apiService.tryGetGroupAssetsLiabilities(
                gid,
                authorizer: authorizer,
                targetGroupRole: currentGroupRole,
              ) ??
              FortuneAssetsLiabilitiesVo.computeFromAccounts(normalPage.rows);

      if (isClosed) {
        return;
      }

      final bool nextRecycleOpen =
          !(autoCloseEmptyRecycleBin && recycledRows.isEmpty) &&
              state.isRecycleBinOpen;

      emit(
        state.copyWith(
          isLoading: false,
          activeGroupId: gid,
          activeAccounts: activeRows,
          archivedDisabledAccounts: archivedRows,
          recycledAccounts: recycledRows,
          assetsLiabilitiesSummary: summary,
          isRecycleBinOpen: nextRecycleOpen,
          highlightedRestoredAccountId: preserveHighlightAccountId,
          clearHighlightedRestored: preserveHighlightAccountId == null,
        ),
      );
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: '加载资金账户失败: $e',
          ),
        );
      }
    }
  }

  void toggleArchivedSection() {
    emit(state.copyWith(isArchivedExpanded: !state.isArchivedExpanded));
  }

  void toggleRecycleBinSection() {
    emit(state.copyWith(isRecycleBinOpen: !state.isRecycleBinOpen));
  }

  void openCreateAccountForm({
    AccountTypeEnum initialType = AccountTypeEnum.current,
  }) {
    authorizer.requireGroupActor(targetGroupRole: currentGroupRole);
    emit(
      state.copyWith(
        editorMode: AccountEditorMode.creating,
        initialCreateType: initialType,
        clearEditingAccount: true,
        clearErrorMessage: true,
        clearStatusNotice: true,
      ),
    );
  }

  void openEditAccountForm(FortuneAccountVo account) {
    authorizer.requireGroupActor(targetGroupRole: currentGroupRole);
    emit(
      state.copyWith(
        editorMode: AccountEditorMode.editing,
        editingAccount: account,
        clearErrorMessage: true,
        clearStatusNotice: true,
      ),
    );
  }

  void closeAccountForm() {
    emit(
      state.copyWith(
        editorMode: AccountEditorMode.hidden,
        clearEditingAccount: true,
      ),
    );
  }

  /// 提交新建资金账户并刷新当前分组账户列表，返回新建成功的 `FortuneAccountVo`（供记账台 0 账户直通创建后自动回填选中）。
  Future<FortuneAccountVo?> submitCreateAccount(
    FortuneAccountAddCommand command,
  ) async {
    authorizer.requireGroupActor(targetGroupRole: currentGroupRole);
    final Set<int> preExistingIds = state.activeAccounts
        .map((FortuneAccountVo a) => a.accountId)
        .toSet();
    emit(state.copyWith(isMutating: true, clearErrorMessage: true));
    try {
      await _apiService.addAccount(
        command,
        authorizer: authorizer,
        targetGroupRole: currentGroupRole,
      );
      await loadAccountsForCurrentGroup(groupIdOverride: command.groupId);
      FortuneAccountVo? newlyCreated;
      final String targetName = command.accountName.trim();
      for (final FortuneAccountVo acc in state.activeAccounts) {
        if (!preExistingIds.contains(acc.accountId) &&
            acc.accountName.trim() == targetName) {
          newlyCreated = acc;
          break;
        }
      }
      newlyCreated ??= state.activeAccounts
          .where((FortuneAccountVo a) => !preExistingIds.contains(a.accountId))
          .fold<FortuneAccountVo?>(
            null,
            (FortuneAccountVo? best, FortuneAccountVo cur) =>
                (best == null || cur.accountId > best.accountId) ? cur : best,
          );
      newlyCreated ??= state.activeAccounts
          .where((FortuneAccountVo a) => a.accountName.trim() == targetName)
          .firstOrNull;
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            editorMode: AccountEditorMode.hidden,
            clearEditingAccount: true,
            statusNotice: '资金账户「$targetName」创建成功',
          ),
        );
      }
      _notifyAccountMasterDataMutated(
        groupId: command.groupId,
        action: 'account_created',
      );
      return newlyCreated;
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isMutating: false, errorMessage: '$e'));
      }
      rethrow;
    }
  }

  Future<void> submitModifyAccount(FortuneAccountModifyCommand command) async {
    authorizer.requireGroupActor(targetGroupRole: currentGroupRole);
    emit(state.copyWith(isMutating: true, clearErrorMessage: true));
    try {
      await _apiService.modifyAccount(
        command,
        authorizer: authorizer,
        targetGroupRole: currentGroupRole,
      );
      await loadAccountsForCurrentGroup(groupIdOverride: command.groupId);
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            editorMode: AccountEditorMode.hidden,
            clearEditingAccount: true,
            statusNotice: '账户「${command.accountName.trim()}」配置已保存（期初与图标完整保真）',
          ),
        );
      }
      _notifyAccountMasterDataMutated(
        groupId: command.groupId,
        action: 'account_modified',
      );
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isMutating: false, errorMessage: '$e'));
      }
      rethrow;
    }
  }

  Future<void> toggleAtomicSwitch(
    FortuneAccountVo account,
    AccountAtomicSwitchKind action,
  ) async {
    authorizer.requireGroupActor(targetGroupRole: currentGroupRole);
    emit(state.copyWith(isMutating: true, clearErrorMessage: true));
    try {
      await _apiService.toggleAccountAtomicSwitch(
        groupId: account.groupId,
        accountId: account.accountId,
        action: action,
        authorizer: authorizer,
        targetGroupRole: currentGroupRole,
      );
      await loadAccountsForCurrentGroup(
        groupIdOverride: account.groupId,
        preserveHighlightAccountId: state.highlightedRestoredAccountId,
      );
      if (!isClosed) {
        emit(state.copyWith(isMutating: false));
      }
      _notifyAccountMasterDataMutated(
        groupId: account.groupId,
        action: 'account_switch_toggled',
      );
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isMutating: false, errorMessage: '$e'));
      }
      rethrow;
    }
  }

  Future<void> moveAccountToRecycleBin(FortuneAccountVo account) async {
    authorizer.requireGroupActor(targetGroupRole: currentGroupRole);
    emit(state.copyWith(isMutating: true, clearErrorMessage: true));
    try {
      await _apiService.moveAccountToRecycleBin(
        groupId: account.groupId,
        accountId: account.accountId,
        authorizer: authorizer,
        targetGroupRole: currentGroupRole,
      );
      await loadAccountsForCurrentGroup(groupIdOverride: account.groupId);
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            statusNotice: '账户「${account.accountName}」已移入账户回收站',
          ),
        );
      }
      _notifyAccountMasterDataMutated(
        groupId: account.groupId,
        action: 'account_recycled',
      );
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isMutating: false, errorMessage: '$e'));
      }
      rethrow;
    }
  }

  /// 从账户回收站恢复（恢复后高亮卡片并自动展开四向权限核查；若回收站清零则自动收起抽屉）。
  Future<void> restoreAccountFromRecycleBin(FortuneAccountVo account) async {
    authorizer.requireGroupActor(targetGroupRole: currentGroupRole);
    emit(state.copyWith(isMutating: true, clearErrorMessage: true));
    try {
      await _apiService.putBackAccount(
        groupId: account.groupId,
        accountId: account.accountId,
        authorizer: authorizer,
        targetGroupRole: currentGroupRole,
      );
      await loadAccountsForCurrentGroup(
        groupIdOverride: account.groupId,
        preserveHighlightAccountId: account.accountId,
        autoCloseEmptyRecycleBin: true,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            isArchivedExpanded: !account.enable || state.isArchivedExpanded,
            statusNotice: '账户「${account.accountName}」已恢复，请核对四向出入账开关',
          ),
        );
      }
      _notifyAccountMasterDataMutated(
        groupId: account.groupId,
        action: 'account_restored',
      );
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isMutating: false, errorMessage: '$e'));
      }
      rethrow;
    }
  }

  Future<void> hardDeleteAccountFromRecycleBin(FortuneAccountVo account) async {
    authorizer.requireGroupActor(targetGroupRole: currentGroupRole);
    emit(state.copyWith(isMutating: true, clearErrorMessage: true));
    try {
      await _apiService.removeAccountPermanently(
        groupId: account.groupId,
        accountId: account.accountId,
        authorizer: authorizer,
        targetGroupRole: currentGroupRole,
      );
      await loadAccountsForCurrentGroup(
        groupIdOverride: account.groupId,
        autoCloseEmptyRecycleBin: true,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            statusNotice: '账户「${account.accountName}」已从回收站彻底删除',
          ),
        );
      }
      _notifyAccountMasterDataMutated(
        groupId: account.groupId,
        action: 'account_hard_deleted',
      );
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isMutating: false, errorMessage: '$e'));
      }
      rethrow;
    }
  }

  void openBalanceAdjustModal({FortuneAccountVo? initialAccount}) {
    authorizer.requireBookActor(targetGroupRole: currentGroupRole);
    final BusinessModalHostCubit? host = modalHostCubit;
    if (host == null) {
      return;
    }
    final List<EnabledAccountOptionDto> candidates = state.activeAccounts
        .where((FortuneAccountVo a) => !a.accountType.isManagedReadOnly)
        .map((FortuneAccountVo a) => a.toEnabledOptionDto())
        .toList(growable: false);

    host.openModal(
      BusinessModalKind.balanceAdjust,
      payload: BalanceAdjustModalPayload(
        bookId: currentBookId,
        groupId: initialAccount?.groupId ?? currentGroupId,
        initialAccount: initialAccount?.toEnabledOptionDto(),
        candidateAccounts: candidates,
        serverTimezone: _activeScopeCubit.currentScopeSnapshot.serverTimezone,
        targetGroupRole: currentGroupRole,
        onSubmitBalanceAdjust: ({
          required int bookId,
          required int accountId,
          required DecimalMoney targetBalance,
          required String tradeTime,
          String? title,
          String? remark,
        }) async {
          await submitBalanceAdjust(
            FortuneAccountAdjustCommand(
              bookId: bookId,
              accountId: accountId,
              balance: targetBalance,
              tradeTime: tradeTime,
              title: title,
              remark: remark,
            ),
          );
        },
        onCompleted: host.closeModal,
      ),
    );
  }

  Future<void> submitBalanceAdjust(FortuneAccountAdjustCommand command) async {
    authorizer.requireBookActor(targetGroupRole: currentGroupRole);
    emit(state.copyWith(isMutating: true, clearErrorMessage: true));
    try {
      await _apiService.adjustAccountBalance(
        command,
        authorizer: authorizer,
        targetGroupRole: currentGroupRole,
      );
      await loadAccountsForCurrentGroup();
      if (!isClosed) {
        emit(
          state.copyWith(
            isMutating: false,
            statusNotice: '账户余额校准已完成，差额调整记录已入账',
          ),
        );
      }
      _notifyAccountMasterDataMutated(
        groupId: currentGroupId,
        action: 'account_balance_adjusted',
      );
    } on Object catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isMutating: false, errorMessage: '$e'));
      }
      rethrow;
    }
  }

  @override
  Future<void> close() async {
    await _scopeSubscription?.cancel();
    await super.close();
  }
}

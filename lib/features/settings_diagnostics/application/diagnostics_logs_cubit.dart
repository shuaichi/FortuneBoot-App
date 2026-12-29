import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/settings_diagnostics/data/audit_logs_models_and_service.dart';
import 'package:meta/meta.dart';

/// View 6.3 三页签枚举。
enum DiagnosticsCenterTab {
  /// 登录审计日志（门控：`monitor:logininfor:list` 或 `*:*:*`）。
  loginLogs,

  /// 操作审计日志（门控：`monitor:operlog:list` 或 `*:*:*`）。
  operationLogs,

  /// 本机 500 条脱敏环形诊断日志（全员可用）。
  localSanitizedLogs,
}

typedef DiagnosticsTimerFactory = Timer Function(
  Duration duration,
  void Function() callback,
);

@immutable
class DiagnosticsLogsState extends Equatable {
  const DiagnosticsLogsState({
    this.activeTab = DiagnosticsCenterTab.loginLogs,
    this.loginQuery = const LoginLogQuery(),
    this.loginLogs = const <LoginLogDto>[],
    this.loginTotal = 0,
    this.isLoadingLoginLogs = false,
    this.loginLogsError,
    this.operationQuery = const OperationLogQuery(),
    this.operationLogs = const <OperationLogDto>[],
    this.operationTotal = 0,
    this.isLoadingOperationLogs = false,
    this.operationLogsError,
    this.localRingEntries = const <DiagnosticLogEntry>[],
    this.isExportingRingLogs = false,
    this.lastExportResult,
    this.exportNotice,
  });

  final DiagnosticsCenterTab activeTab;

  final LoginLogQuery loginQuery;
  final List<LoginLogDto> loginLogs;
  final int loginTotal;
  final bool isLoadingLoginLogs;
  final String? loginLogsError;

  final OperationLogQuery operationQuery;
  final List<OperationLogDto> operationLogs;
  final int operationTotal;
  final bool isLoadingOperationLogs;
  final String? operationLogsError;

  final List<DiagnosticLogEntry> localRingEntries;
  final bool isExportingRingLogs;
  final DocumentExportResult? lastExportResult;
  final String? exportNotice;

  DiagnosticsLogsState copyWith({
    DiagnosticsCenterTab? activeTab,
    LoginLogQuery? loginQuery,
    List<LoginLogDto>? loginLogs,
    int? loginTotal,
    bool? isLoadingLoginLogs,
    String? loginLogsError,
    bool clearLoginError = false,
    OperationLogQuery? operationQuery,
    List<OperationLogDto>? operationLogs,
    int? operationTotal,
    bool? isLoadingOperationLogs,
    String? operationLogsError,
    bool clearOperationError = false,
    List<DiagnosticLogEntry>? localRingEntries,
    bool? isExportingRingLogs,
    DocumentExportResult? lastExportResult,
    String? exportNotice,
    bool clearExportNotice = false,
  }) {
    return DiagnosticsLogsState(
      activeTab: activeTab ?? this.activeTab,
      loginQuery: loginQuery ?? this.loginQuery,
      loginLogs: loginLogs ?? this.loginLogs,
      loginTotal: loginTotal ?? this.loginTotal,
      isLoadingLoginLogs: isLoadingLoginLogs ?? this.isLoadingLoginLogs,
      loginLogsError:
          clearLoginError ? null : (loginLogsError ?? this.loginLogsError),
      operationQuery: operationQuery ?? this.operationQuery,
      operationLogs: operationLogs ?? this.operationLogs,
      operationTotal: operationTotal ?? this.operationTotal,
      isLoadingOperationLogs:
          isLoadingOperationLogs ?? this.isLoadingOperationLogs,
      operationLogsError: clearOperationError
          ? null
          : (operationLogsError ?? this.operationLogsError),
      localRingEntries: localRingEntries ?? this.localRingEntries,
      isExportingRingLogs: isExportingRingLogs ?? this.isExportingRingLogs,
      lastExportResult: lastExportResult ?? this.lastExportResult,
      exportNotice:
          clearExportNotice ? null : (exportNotice ?? this.exportNotice),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        activeTab,
        loginQuery,
        loginLogs,
        loginTotal,
        isLoadingLoginLogs,
        loginLogsError,
        operationQuery,
        operationLogs,
        operationTotal,
        isLoadingOperationLogs,
        operationLogsError,
        localRingEntries,
        isExportingRingLogs,
        lastExportResult,
        exportNotice,
      ];
}

/// View 6.3 双独立权限点审计日志与本机脱敏环形日志控制器（`G-M2-01` 核心判据实现）：
/// - `monitor:logininfor:list` 与 `monitor:operlog:list` 严格独立裁决；
/// - 未获授权的标签页 100% 锁止且对应服务端端点发出的网络请求数严格为 `0`！
class DiagnosticsLogsCubit extends Cubit<DiagnosticsLogsState> {
  DiagnosticsLogsCubit({
    required AuditLogsApiService apiService,
    required ActiveScopeCubit activeScopeCubit,
    required SanitizedRingLogger ringLogger,
    this.documentExportPort,
    this.modalHostCubit,
    DiagnosticsTimerFactory? timerFactory,
  })  : _apiService = apiService,
        _activeScopeCubit = activeScopeCubit,
        _ringLogger = ringLogger,
        _timerFactory = timerFactory ?? Timer.new,
        super(
          DiagnosticsLogsState(
            localRingEntries: ringLogger.snapshotEntries(),
          ),
        );

  static const Duration searchDebounceDuration = Duration(milliseconds: 400);

  final AuditLogsApiService _apiService;
  final ActiveScopeCubit _activeScopeCubit;
  final SanitizedRingLogger _ringLogger;
  final DocumentExportPort? documentExportPort;
  final BusinessModalHostCubit? modalHostCubit;
  final DiagnosticsTimerFactory _timerFactory;

  Timer? _loginDebounceTimer;
  Timer? _operationDebounceTimer;
  int _lastLoadedLoginSessionEpoch = -1;
  int _lastLoadedLoginUserId = -1;

  OrthogonalRbacAuthorizer get authorizer => _activeScopeCubit.authorizer;

  bool get canReadLoginLogs => authorizer.canReadLoginLogs;

  bool get canReadOperationLogs => authorizer.canReadOperationLogs;

  /// 初始化视图数据：严格仅拉取当前用户拥有独立权限点的日志分栏，未获授权分栏 **0 网络请求**！
  Future<void> initializeAuthorizedTabs() async {
    refreshLocalRingSnapshot();
    final bool allowLogin = canReadLoginLogs;
    final bool allowOper = canReadOperationLogs;

    if (!allowLogin && allowOper && state.activeTab == DiagnosticsCenterTab.loginLogs) {
      emit(state.copyWith(activeTab: DiagnosticsCenterTab.operationLogs));
    } else if (!allowLogin && !allowOper) {
      emit(state.copyWith(activeTab: DiagnosticsCenterTab.localSanitizedLogs));
    }

    if (allowLogin) {
      await loadLoginLogs();
    }
    if (allowOper) {
      await loadOperationLogs();
    }
  }

  /// 首屏挂载或会话就绪时确保默认激活页签（如 Tab 0「登录日志」）自动发起首次加载，
  /// 严格遵守独立 RBAC 授权门禁（无权限时切换安全页签且 0 网络请求；已预加载过当前会话时不重复请求）。
  Future<void> ensureInitialActiveTabLoaded() async {
    refreshLocalRingSnapshot();
    final bool allowLogin = canReadLoginLogs;
    final bool allowOper = canReadOperationLogs;

    if (!allowLogin &&
        allowOper &&
        state.activeTab == DiagnosticsCenterTab.loginLogs) {
      emit(state.copyWith(activeTab: DiagnosticsCenterTab.operationLogs));
      if (state.operationLogs.isEmpty && !state.isLoadingOperationLogs) {
        await loadOperationLogs();
      }
      return;
    }
    if (!allowLogin && !allowOper) {
      if (state.activeTab != DiagnosticsCenterTab.localSanitizedLogs) {
        emit(
          state.copyWith(activeTab: DiagnosticsCenterTab.localSanitizedLogs),
        );
      }
      return;
    }

    if (state.activeTab == DiagnosticsCenterTab.loginLogs && allowLogin) {
      final RequestScopeSnapshot snap = _activeScopeCubit.state.snapshot;
      final int epoch = snap.sessionEpoch;
      final int uid = snap.userId ?? -1;
      final bool alreadyFetchedForSession =
          _lastLoadedLoginSessionEpoch == epoch &&
              _lastLoadedLoginUserId == uid;
      if (!alreadyFetchedForSession &&
          state.loginLogs.isEmpty &&
          !state.isLoadingLoginLogs) {
        await loadLoginLogs();
      }
    } else if (state.activeTab == DiagnosticsCenterTab.operationLogs &&
        allowOper &&
        state.operationLogs.isEmpty &&
        !state.isLoadingOperationLogs) {
      await loadOperationLogs();
    }
  }

  Future<void> selectTab(DiagnosticsCenterTab nextTab) async {
    emit(state.copyWith(activeTab: nextTab));
    switch (nextTab) {
      case DiagnosticsCenterTab.loginLogs:
        if (canReadLoginLogs && state.loginLogs.isEmpty) {
          await loadLoginLogs();
        }
      case DiagnosticsCenterTab.operationLogs:
        if (canReadOperationLogs && state.operationLogs.isEmpty) {
          await loadOperationLogs();
        }
      case DiagnosticsCenterTab.localSanitizedLogs:
        refreshLocalRingSnapshot();
    }
  }

  void refreshLocalRingSnapshot() {
    emit(state.copyWith(localRingEntries: _ringLogger.snapshotEntries()));
  }

  /// 更新登录日志筛选条件并按 `400ms` 防抖查询（无 `canReadLoginLogs` 时直接硬短路，0 请求发出）。
  void updateLoginSearchDebounced({
    String? username,
    String? ipAddress,
    int? status,
    bool clearStatus = false,
  }) {
    if (!canReadLoginLogs) {
      return;
    }
    final LoginLogQuery updated = state.loginQuery.copyWith(
      pageNum: 1,
      username: username,
      ipAddress: ipAddress,
      status: status,
      clearStatus: clearStatus,
    );
    emit(state.copyWith(loginQuery: updated));
    _loginDebounceTimer?.cancel();
    _loginDebounceTimer = _timerFactory(searchDebounceDuration, () {
      if (!isClosed && canReadLoginLogs) {
        unawaited(loadLoginLogs());
      }
    });
  }

  /// 更新操作日志筛选条件并按 `400ms` 防抖查询（无 `canReadOperationLogs` 时直接硬短路，0 请求发出）。
  void updateOperationSearchDebounced({
    String? username,
    String? requestModule,
    int? businessType,
    bool clearBusinessType = false,
    int? status,
    bool clearStatus = false,
  }) {
    if (!canReadOperationLogs) {
      return;
    }
    final OperationLogQuery updated = state.operationQuery.copyWith(
      pageNum: 1,
      username: username,
      requestModule: requestModule,
      businessType: businessType,
      clearBusinessType: clearBusinessType,
      status: status,
      clearStatus: clearStatus,
    );
    emit(state.copyWith(operationQuery: updated));
    _operationDebounceTimer?.cancel();
    _operationDebounceTimer = _timerFactory(searchDebounceDuration, () {
      if (!isClosed && canReadOperationLogs) {
        unawaited(loadOperationLogs());
      }
    });
  }

  /// 拉取登录日志分页（无 `monitor:logininfor:list` 且无 `*:*:*` 时 100% 锁止，0 请求发出）。
  Future<void> loadLoginLogs({int? pageNum}) async {
    if (!canReadLoginLogs) {
      emit(
        state.copyWith(
          loginLogs: const <LoginLogDto>[],
          loginTotal: 0,
          isLoadingLoginLogs: false,
        ),
      );
      return;
    }
    final RequestScopeSnapshot snap = _activeScopeCubit.state.snapshot;
    _lastLoadedLoginSessionEpoch = snap.sessionEpoch;
    _lastLoadedLoginUserId = snap.userId ?? -1;
    final LoginLogQuery effectiveQuery = pageNum == null
        ? state.loginQuery
        : state.loginQuery.copyWith(pageNum: pageNum);
    emit(
      state.copyWith(
        loginQuery: effectiveQuery,
        isLoadingLoginLogs: true,
        clearLoginError: true,
      ),
    );

    try {
      final AuditLogPageDto<LoginLogDto> page =
          await _apiService.fetchLoginLogs(
        authorizer: authorizer,
        query: effectiveQuery,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoadingLoginLogs: false,
            loginLogs: page.rows,
            loginTotal: page.total,
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoadingLoginLogs: false,
            loginLogsError: '加载登录记录失败：$e',
          ),
        );
      }
    }
  }

  /// 拉取操作日志分页（无 `monitor:operlog:list` 且无 `*:*:*` 时 100% 锁止，0 请求发出）。
  Future<void> loadOperationLogs({int? pageNum}) async {
    if (!canReadOperationLogs) {
      emit(
        state.copyWith(
          operationLogs: const <OperationLogDto>[],
          operationTotal: 0,
          isLoadingOperationLogs: false,
        ),
      );
      return;
    }
    final OperationLogQuery effectiveQuery = pageNum == null
        ? state.operationQuery
        : state.operationQuery.copyWith(pageNum: pageNum);
    emit(
      state.copyWith(
        operationQuery: effectiveQuery,
        isLoadingOperationLogs: true,
        clearOperationError: true,
      ),
    );

    try {
      final AuditLogPageDto<OperationLogDto> page =
          await _apiService.fetchOperationLogs(
        authorizer: authorizer,
        query: effectiveQuery,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoadingOperationLogs: false,
            operationLogs: page.rows,
            operationTotal: page.total,
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoadingOperationLogs: false,
            operationLogsError: '加载操作记录失败：$e',
          ),
        );
      }
    }
  }

  void openLoginLogDetail(LoginLogDto log) {
    modalHostCubit?.openModal(
      BusinessModalKind.logDetail,
      payload: log.toDetailModalPayload(),
    );
  }

  void openOperationLogDetail(OperationLogDto log) {
    modalHostCubit?.openModal(
      BusinessModalKind.logDetail,
      payload: log.toDetailModalPayload(),
    );
  }

  /// 一键通过 `DocumentExportPort` 导出最近 500 条本机脱敏环形日志文本文件（二次纵深脱敏校验零 JWT/口令/私钥/明文金额）。
  Future<DocumentExportResult?> exportSanitizedDiagnosticLogs() async {
    final DocumentExportPort? exporter = documentExportPort;
    if (exporter == null) {
      emit(state.copyWith(exportNotice: '当前设备暂不支持直接导出文件'));
      return null;
    }

    emit(
      state.copyWith(
        isExportingRingLogs: true,
        clearExportNotice: true,
      ),
    );

    final List<String> lines =
        _ringLogger.exportSanitizedLines();
    // 二次纵深脱敏校验，100% 杜绝任何 JWT、口令、PEM 私钥与明文金额进入导出字节流
    final String doublySanitizedBody = SanitizedRingLogger.sanitizeText(
      lines.join('\n'),
      maskAmounts: true,
    );
    final Uint8List utf8Bytes =
        Uint8List.fromList(utf8.encode(doublySanitizedBody));

    final DocumentExportResult result = await exporter.exportOrShareDocument(
      DocumentExportRequest(
        suggestedFileName: 'fortuneboot_diagnostics_sanitized.txt',
        format: ExportDocumentFormat.diagnosticLogTxt,
        bytes: utf8Bytes,
      ),
    );

    if (!isClosed) {
      emit(
        state.copyWith(
          isExportingRingLogs: false,
          localRingEntries: _ringLogger.snapshotEntries(),
          lastExportResult: result,
          exportNotice: result.isExported
              ? '诊断记录导出完成（共 ${lines.length} 条）'
              : (result.errorMessage ?? '导出已取消'),
        ),
      );
    }
    return result;
  }

  @override
  Future<void> close() {
    _loginDebounceTimer?.cancel();
    _operationDebounceTimer?.cancel();
    return super.close();
  }
}

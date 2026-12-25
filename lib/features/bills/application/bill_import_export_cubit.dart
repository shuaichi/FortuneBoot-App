import 'dart:async';
import 'dart:typed_data';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/bills/data/bill_import_export_models_and_service.dart';
import 'package:fortuneboot/features/bills/modals/imported_bills_modal.dart';
import 'package:meta/meta.dart';

/// View 5.2 账单数据导入导出中心状态（闭合门禁 `G-M3-05`）。
@immutable
class BillImportExportState extends Equatable {
  BillImportExportState({
    BillStreamFilterQuery? exportFilter,
    this.isDownloadingTemplate = false,
    this.templateMessage,
    this.templateIsError = false,
    this.isExportingReimportableExcel = false,
    this.lastExcelPreflightOutcome,
    this.lastExcelPreflightTotal,
    this.reimportableExcelMessage,
    this.isExportingReconcileCsv = false,
    this.reconcileCsvMessage,
    this.reconcileCsvIsError = false,
    this.selectedImportFile,
    this.isUploadingImportExcel = false,
    this.localValidationOrRbacError,
    this.lastImportBranch,
    this.lastImportSuccessVo,
    this.lastImportBizErrorCode,
    this.lastImportBizErrorMessage,
    this.pendingErrorWorkbookBytes,
    this.pendingErrorWorkbookFileName =
        BillExcelImportWireResult.defaultErrorWorkbookFileName,
    this.errorWorkbookSavedMessage,
  }) : exportFilter = exportFilter ?? BillStreamFilterQuery.initial;

  final BillStreamFilterQuery exportFilter;

  /// 功能 1：标准导入模板下载状态（`GET /fortune/bill/{bookId}/excelTemplate`）。
  final bool isDownloadingTemplate;
  final String? templateMessage;
  final bool templateIsError;

  /// 功能 2：可回导 Excel 子集导出状态（`GET /fortune/bill/import/excel`，含 `5,000 / 10,000` 双阈值预检）。
  final bool isExportingReimportableExcel;
  final ReimportableExcelPreflightOutcome? lastExcelPreflightOutcome;
  final int? lastExcelPreflightTotal;
  final String? reimportableExcelMessage;

  /// 联动快捷功能：双币种 `\uFEFF` UTF-8 BOM 防公式注入对账 CSV 导出状态。
  final bool isExportingReconcileCsv;
  final String? reconcileCsvMessage;
  final bool reconcileCsvIsError;

  /// 功能 3：批量导入向导状态（`POST /fortune/bill/{bookId}/import`）。
  final PickedAttachmentDescriptor? selectedImportFile;
  final bool isUploadingImportExcel;
  final String? localValidationOrRbacError;
  final BillExcelImportWireBranch? lastImportBranch;
  final FortuneBillImportResultVo? lastImportSuccessVo;
  final int? lastImportBizErrorCode;
  final String? lastImportBizErrorMessage;
  final Uint8List? pendingErrorWorkbookBytes;
  final String pendingErrorWorkbookFileName;
  final String? errorWorkbookSavedMessage;

  bool get hasPendingErrorWorkbook =>
      lastImportBranch == BillExcelImportWireBranch.binaryErrorWorkbook &&
      pendingErrorWorkbookBytes != null &&
      pendingErrorWorkbookBytes!.isNotEmpty;

  BillImportExportState copyWith({
    BillStreamFilterQuery? exportFilter,
    bool? isDownloadingTemplate,
    String? templateMessage,
    bool clearTemplateMessage = false,
    bool? templateIsError,
    bool? isExportingReimportableExcel,
    ReimportableExcelPreflightOutcome? lastExcelPreflightOutcome,
    bool clearLastExcelPreflightOutcome = false,
    int? lastExcelPreflightTotal,
    bool clearLastExcelPreflightTotal = false,
    String? reimportableExcelMessage,
    bool clearReimportableExcelMessage = false,
    bool? isExportingReconcileCsv,
    String? reconcileCsvMessage,
    bool clearReconcileCsvMessage = false,
    bool? reconcileCsvIsError,
    PickedAttachmentDescriptor? selectedImportFile,
    bool clearSelectedImportFile = false,
    bool? isUploadingImportExcel,
    String? localValidationOrRbacError,
    bool clearLocalValidationOrRbacError = false,
    BillExcelImportWireBranch? lastImportBranch,
    bool clearLastImportBranch = false,
    FortuneBillImportResultVo? lastImportSuccessVo,
    bool clearLastImportSuccessVo = false,
    int? lastImportBizErrorCode,
    bool clearLastImportBizErrorCode = false,
    String? lastImportBizErrorMessage,
    bool clearLastImportBizErrorMessage = false,
    Uint8List? pendingErrorWorkbookBytes,
    bool clearPendingErrorWorkbookBytes = false,
    String? pendingErrorWorkbookFileName,
    String? errorWorkbookSavedMessage,
    bool clearErrorWorkbookSavedMessage = false,
  }) {
    return BillImportExportState(
      exportFilter: exportFilter ?? this.exportFilter,
      isDownloadingTemplate:
          isDownloadingTemplate ?? this.isDownloadingTemplate,
      templateMessage: clearTemplateMessage
          ? null
          : (templateMessage ?? this.templateMessage),
      templateIsError: templateIsError ?? this.templateIsError,
      isExportingReimportableExcel:
          isExportingReimportableExcel ?? this.isExportingReimportableExcel,
      lastExcelPreflightOutcome: clearLastExcelPreflightOutcome
          ? null
          : (lastExcelPreflightOutcome ?? this.lastExcelPreflightOutcome),
      lastExcelPreflightTotal: clearLastExcelPreflightTotal
          ? null
          : (lastExcelPreflightTotal ?? this.lastExcelPreflightTotal),
      reimportableExcelMessage: clearReimportableExcelMessage
          ? null
          : (reimportableExcelMessage ?? this.reimportableExcelMessage),
      isExportingReconcileCsv:
          isExportingReconcileCsv ?? this.isExportingReconcileCsv,
      reconcileCsvMessage: clearReconcileCsvMessage
          ? null
          : (reconcileCsvMessage ?? this.reconcileCsvMessage),
      reconcileCsvIsError: reconcileCsvIsError ?? this.reconcileCsvIsError,
      selectedImportFile: clearSelectedImportFile
          ? null
          : (selectedImportFile ?? this.selectedImportFile),
      isUploadingImportExcel:
          isUploadingImportExcel ?? this.isUploadingImportExcel,
      localValidationOrRbacError: clearLocalValidationOrRbacError
          ? null
          : (localValidationOrRbacError ?? this.localValidationOrRbacError),
      lastImportBranch: clearLastImportBranch
          ? null
          : (lastImportBranch ?? this.lastImportBranch),
      lastImportSuccessVo: clearLastImportSuccessVo
          ? null
          : (lastImportSuccessVo ?? this.lastImportSuccessVo),
      lastImportBizErrorCode: clearLastImportBizErrorCode
          ? null
          : (lastImportBizErrorCode ?? this.lastImportBizErrorCode),
      lastImportBizErrorMessage: clearLastImportBizErrorMessage
          ? null
          : (lastImportBizErrorMessage ?? this.lastImportBizErrorMessage),
      pendingErrorWorkbookBytes: clearPendingErrorWorkbookBytes
          ? null
          : (pendingErrorWorkbookBytes ?? this.pendingErrorWorkbookBytes),
      pendingErrorWorkbookFileName:
          pendingErrorWorkbookFileName ?? this.pendingErrorWorkbookFileName,
      errorWorkbookSavedMessage: clearErrorWorkbookSavedMessage
          ? null
          : (errorWorkbookSavedMessage ?? this.errorWorkbookSavedMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        exportFilter,
        isDownloadingTemplate,
        templateMessage,
        templateIsError,
        isExportingReimportableExcel,
        lastExcelPreflightOutcome,
        lastExcelPreflightTotal,
        reimportableExcelMessage,
        isExportingReconcileCsv,
        reconcileCsvMessage,
        reconcileCsvIsError,
        selectedImportFile,
        isUploadingImportExcel,
        localValidationOrRbacError,
        lastImportBranch,
        lastImportSuccessVo,
        lastImportBizErrorCode,
        lastImportBizErrorMessage,
        pendingErrorWorkbookBytes,
        pendingErrorWorkbookFileName,
        errorWorkbookSavedMessage,
      ];
}

/// View 5.2 账单数据导入导出中心状态机（标准模板下载、可回导子集 `5,000 / 10,000` 双阈值预检导出、双 `Content-Type` 导入向导与 `#13 imported_bills_modal` 分块回查）。
class BillImportExportCubit extends Cubit<BillImportExportState> {
  BillImportExportCubit({
    required BillImportExportApiService apiService,
    required ActiveScopeCubit activeScopeCubit,
    required ImportedBillsResolutionService importedBillsResolutionService,
    DocumentExportPort? documentExportPort,
    FilePickerPort? filePickerPort,
    BusinessModalHostCubit? modalHostCubit,
    BillStreamCoordinationCubit? coordinationCubit,
    ServerNodeBaselineInfo Function()? nodeBaselineProvider,
  })  : _apiService = apiService,
        _activeScopeCubit = activeScopeCubit,
        _importedBillsResolutionService = importedBillsResolutionService,
        _documentExportPort = documentExportPort,
        _filePickerPort = filePickerPort,
        _modalHostCubit = modalHostCubit,
        _coordinationCubit = coordinationCubit,
        _nodeBaselineProvider = nodeBaselineProvider,
        super(BillImportExportState()) {
    _lastObservedScopeRevision =
        _activeScopeCubit.currentScopeSnapshot.scopeRevision;
    _scopeSubscription = _activeScopeCubit.stream.listen(_onScopeChanged);
  }

  final BillImportExportApiService _apiService;
  final ActiveScopeCubit _activeScopeCubit;
  final ImportedBillsResolutionService _importedBillsResolutionService;
  final DocumentExportPort? _documentExportPort;
  final FilePickerPort? _filePickerPort;
  final BusinessModalHostCubit? _modalHostCubit;
  final BillStreamCoordinationCubit? _coordinationCubit;
  final ServerNodeBaselineInfo Function()? _nodeBaselineProvider;

  StreamSubscription<ActiveScopeState>? _scopeSubscription;
  int _lastObservedScopeRevision = -1;

  void _onScopeChanged(ActiveScopeState nextScope) {
    final int rev = nextScope.snapshot.scopeRevision;
    if (rev == _lastObservedScopeRevision) {
      return;
    }
    _lastObservedScopeRevision = rev;
    emit(BillImportExportState());
  }

  /// 同步或调整用于可回导 Excel 子集与双币种对账 CSV 的筛选条件。
  void syncExportFilter(BillStreamFilterQuery filter) {
    emit(
      state.copyWith(
        exportFilter: filter,
        clearLastExcelPreflightOutcome: true,
        clearLastExcelPreflightTotal: true,
        clearReimportableExcelMessage: true,
        clearReconcileCsvMessage: true,
      ),
    );
  }

  /// 在 View 5.2 直接设置分段导出的起止交易日期（方便遇到 `> 5,000` / `> 10,000` 预检拦截后原位缩小时间段重试）。
  void updateExportDateRange({
    String? startDate,
    String? endDate,
  }) {
    final String cleanStart = (startDate ?? '').trim();
    final String cleanEnd = (endDate ?? '').trim();
    final BillStreamFilterQuery updated = state.exportFilter.copyWith(
      tradeTimeStartTime: cleanStart.isEmpty ? null : cleanStart,
      clearTradeTimeStart: cleanStart.isEmpty,
      tradeTimeEndTime: cleanEnd.isEmpty ? null : cleanEnd,
      clearTradeTimeEnd: cleanEnd.isEmpty,
    );
    syncExportFilter(updated);
  }

  /// 功能 1：下载标准导入模板 `GET /fortune/bill/{bookId}/excelTemplate`（`OWNER/ACTOR/VISITOR` 三角色全开放）。
  Future<DocumentExportResult?> downloadStandardExcelTemplate() async {
    if (state.isDownloadingTemplate) {
      return null;
    }
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final int? bookId = scopeState.snapshot.bookId;
    if (!scopeState.snapshot.hasAuthenticatedSession ||
        bookId == null ||
        bookId <= 0) {
      emit(
        state.copyWith(
          templateMessage: '当前尚未连接受认证账本节点，无法下载标准模板',
          templateIsError: true,
        ),
      );
      return null;
    }

    emit(
      state.copyWith(
        isDownloadingTemplate: true,
        clearTemplateMessage: true,
        templateIsError: false,
      ),
    );

    try {
      final Uint8List bytes = await _apiService.downloadImportExcelTemplate(
        bookId: bookId,
        authorizer: scopeState.authorizer,
        targetGroupRole: scopeState.groupRole,
      );
      if (isClosed) {
        return null;
      }

      final DocumentExportPort? port = _documentExportPort;
      if (port == null) {
        emit(
          state.copyWith(
            isDownloadingTemplate: false,
            templateMessage: '当前环境未挂载文档导出分享端口',
            templateIsError: true,
          ),
        );
        return null;
      }

      final DocumentExportResult res = await port.exportOrShareDocument(
        DocumentExportRequest(
          suggestedFileName: '账单导入模板.xlsx',
          format: ExportDocumentFormat.excelXlsx,
          bytes: bytes,
        ),
      );
      if (isClosed) {
        return res;
      }

      emit(
        state.copyWith(
          isDownloadingTemplate: false,
          templateIsError: !res.isExported &&
              res.outcome != DocumentExportOutcome.canceled,
          templateMessage: res.isExported
              ? '已下载并导出《账单导入模板.xlsx》（含当前账本账户、分类与标签主数据校验下拉项）。'
              : (res.outcome == DocumentExportOutcome.canceled
                  ? null
                  : (res.errorMessage ?? '导出《账单导入模板.xlsx》失败')),
        ),
      );
      return res;
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isDownloadingTemplate: false,
            templateIsError: true,
            templateMessage: _formatError(e),
          ),
        );
      }
      return null;
    }
  }

  /// 功能 2：可回导 Excel 子集导出（`GET /fortune/bill/import/excel`，强制执行 `5,000 / 10,000` 双阈值前置预检，`OWNER/ACTOR/VISITOR` 三角色开放）。
  Future<DocumentExportResult?> exportReimportableExcelSubset() async {
    if (state.isExportingReimportableExcel) {
      return null;
    }
    final ValidationFailure? filterErr =
        state.exportFilter.validateBeforeRequest();
    if (filterErr != null) {
      emit(
        state.copyWith(
          lastExcelPreflightOutcome:
              ReimportableExcelPreflightOutcome.hardBlockedOver10000,
          reimportableExcelMessage: filterErr.message,
        ),
      );
      return null;
    }

    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    final int? bookId = snap.bookId;
    if (!snap.hasAuthenticatedSession || bookId == null || bookId <= 0) {
      emit(
        state.copyWith(
          reimportableExcelMessage: '当前尚未连接受认证账本节点，无法导出可回导 Excel 子集',
        ),
      );
      return null;
    }

    emit(
      state.copyWith(
        isExportingReimportableExcel: true,
        clearLastExcelPreflightOutcome: true,
        clearLastExcelPreflightTotal: true,
        clearReimportableExcelMessage: true,
      ),
    );

    try {
      final ReimportableExcelSubsetExportResult result =
          await _apiService.exportReimportableExcelSubsetWithPreflight(
        bookId: bookId,
        filter: state.exportFilter,
        baseCurrency: snap.baseCurrency,
        authorizer: scopeState.authorizer,
        targetGroupRole: scopeState.groupRole,
      );
      if (isClosed) {
        return null;
      }

      switch (result.outcome) {
        case ReimportableExcelPreflightOutcome.emptyDataset:
        case ReimportableExcelPreflightOutcome.segmentedFilterInterceptedOver5000:
        case ReimportableExcelPreflightOutcome.hardBlockedOver10000:
          emit(
            state.copyWith(
              isExportingReimportableExcel: false,
              lastExcelPreflightOutcome: result.outcome,
              lastExcelPreflightTotal: result.totalCount,
              reimportableExcelMessage: result.guidanceMessage,
            ),
          );
          return result.outcome ==
                  ReimportableExcelPreflightOutcome.emptyDataset
              ? null
              : const DocumentExportResult(
                  outcome: DocumentExportOutcome.rowLimitExceeded,
                );

        case ReimportableExcelPreflightOutcome.exportedWorkbook:
          final DocumentExportPort? port = _documentExportPort;
          if (port == null) {
            emit(
              state.copyWith(
                isExportingReimportableExcel: false,
                reimportableExcelMessage: '当前环境未挂载文档导出分享端口',
              ),
            );
            return null;
          }
          final DocumentExportResult exportRes =
              await port.exportOrShareDocument(
            DocumentExportRequest(
              suggestedFileName:
                  result.suggestedFileName ?? '好记可回导流水子集_账本$bookId.xlsx',
              format: ExportDocumentFormat.excelXlsx,
              bytes: result.workbookBytes!,
            ),
          );
          if (isClosed) {
            return exportRes;
          }
          emit(
            state.copyWith(
              isExportingReimportableExcel: false,
              lastExcelPreflightOutcome:
                  ReimportableExcelPreflightOutcome.exportedWorkbook,
              lastExcelPreflightTotal: result.totalCount,
              reimportableExcelMessage: exportRes.isExported
                  ? '已通过双阈值预检（当前筛选匹配 ${result.totalCount} 笔 <= 5,000 上限）并导出可回导 Excel 子集。'
                  : (exportRes.errorMessage ?? '导出可回导 Excel 子集已取消或失败'),
            ),
          );
          return exportRes;
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isExportingReimportableExcel: false,
            reimportableExcelMessage: _formatError(e),
          ),
        );
      }
      return null;
    }
  }

  /// 在 View 5.2 直接导出当前筛选双币种 `\uFEFF` UTF-8 BOM 防公式注入对账 CSV（`OWNER/ACTOR/VISITOR` 三角色开放）。
  Future<DocumentExportResult?> exportDualCurrencyReconcileCsv() async {
    if (state.isExportingReconcileCsv) {
      return null;
    }
    final ValidationFailure? filterErr =
        state.exportFilter.validateBeforeRequest();
    if (filterErr != null) {
      emit(
        state.copyWith(
          reconcileCsvIsError: true,
          reconcileCsvMessage: filterErr.message,
        ),
      );
      return null;
    }

    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    final int? bookId = snap.bookId;
    if (!snap.hasAuthenticatedSession || bookId == null || bookId <= 0) {
      emit(
        state.copyWith(
          reconcileCsvIsError: true,
          reconcileCsvMessage: '当前尚未连接受认证账本节点，无法导出对账 CSV',
        ),
      );
      return null;
    }

    emit(
      state.copyWith(
        isExportingReconcileCsv: true,
        clearReconcileCsvMessage: true,
        reconcileCsvIsError: false,
      ),
    );

    try {
      final bool supportsMultiTypes =
          _nodeBaselineProvider?.call().supportsMultiBillTypesSqlIn ?? true;
      final DualCurrencyCsvDatasetFetchResult dataset =
          await _apiService.fetchConsistentDatasetForDualCurrencyCsv(
        bookId: bookId,
        filter: state.exportFilter,
        baseCurrency: snap.baseCurrency,
        authorizer: scopeState.authorizer,
        targetGroupRole: scopeState.groupRole,
        supportsMultiBillTypes: supportsMultiTypes,
      );
      if (isClosed) {
        return null;
      }

      switch (dataset.outcome) {
        case DualCurrencyCsvDatasetOutcome.emptyDataset:
          emit(
            state.copyWith(
              isExportingReconcileCsv: false,
              reconcileCsvIsError: false,
              reconcileCsvMessage:
                  dataset.guidanceMessage ?? '当前筛选条件下暂无可导出的账单流水。',
            ),
          );
          return null;

        case DualCurrencyCsvDatasetOutcome.rowLimitBlocked:
          emit(
            state.copyWith(
              isExportingReconcileCsv: false,
              reconcileCsvIsError: true,
              reconcileCsvMessage: dataset.guidanceMessage,
            ),
          );
          return const DocumentExportResult(
            outcome: DocumentExportOutcome.rowLimitExceeded,
          );

        case DualCurrencyCsvDatasetOutcome.ready:
          final DocumentExportPort? port = _documentExportPort;
          if (port == null) {
            emit(
              state.copyWith(
                isExportingReconcileCsv: false,
                reconcileCsvIsError: true,
                reconcileCsvMessage: '当前环境未挂载文档导出分享端口',
              ),
            );
            return null;
          }
          const DualCurrencyBillCsvFormatter formatter =
              DualCurrencyBillCsvFormatter();
          final Uint8List csvBytes = formatter.encodeBillsToUtf8BomCsv(
            dataset.rows,
            bookBaseCurrency: snap.baseCurrency,
            fallbackBookName: '账本#$bookId',
          );
          final DocumentExportResult res = await port.exportOrShareDocument(
            DocumentExportRequest(
              suggestedFileName: '好记主流水双币种对账_账本$bookId.csv',
              format: ExportDocumentFormat.utf8BomCsv,
              bytes: csvBytes,
            ),
          );
          if (isClosed) {
            return res;
          }
          emit(
            state.copyWith(
              isExportingReconcileCsv: false,
              reconcileCsvIsError: !res.isExported &&
                  res.outcome != DocumentExportOutcome.canceled,
              reconcileCsvMessage: res.isExported
                  ? '已成功导出 ${dataset.rows.length} 笔双币种对账 CSV（UTF-8 BOM 防公式注入）。'
                  : res.errorMessage,
            ),
          );
          return res;
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isExportingReconcileCsv: false,
            reconcileCsvIsError: true,
            reconcileCsvMessage: _formatError(e),
          ),
        );
      }
      return null;
    }
  }

  /// 功能 3 Step A：通过系统 `FilePickerPort.pickImportExcelFile()` 选择并执行本地三重门禁预检（`VISITOR` 或违规文件 100% 零网络发包）。
  Future<bool> pickImportExcelFileFromSystem() async {
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    if (!scopeState.bookCapabilities.canWriteBillsAndOrders) {
      emit(
        state.copyWith(
          localValidationOrRbacError: '当前访客只读角色无权执行批量导入写入操作',
        ),
      );
      return false;
    }
    final FilePickerPort? picker = _filePickerPort;
    if (picker == null) {
      emit(
        state.copyWith(
          localValidationOrRbacError: '当前环境未挂载系统文件选择器端口',
        ),
      );
      return false;
    }
    final PickedAttachmentDescriptor? picked =
        await picker.pickImportExcelFile();
    if (isClosed || picked == null) {
      return false;
    }
    return selectImportExcelFileDescriptor(picked);
  }

  /// 直接注入或暂存待导入文件描述符并执行本地三重门禁预检（① 非空、② `.xls/.xlsx` 大小写不敏感、③ `<= 10MB`）。
  bool selectImportExcelFileDescriptor(PickedAttachmentDescriptor picked) {
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    if (!scopeState.bookCapabilities.canWriteBillsAndOrders) {
      emit(
        state.copyWith(
          clearSelectedImportFile: true,
          localValidationOrRbacError: '当前访客只读角色无权执行批量导入写入操作',
        ),
      );
      return false;
    }

    try {
      LocalExcelImportFileValidator.validate(picked);
      emit(
        state.copyWith(
          selectedImportFile: picked,
          clearLocalValidationOrRbacError: true,
          clearLastImportBranch: true,
          clearLastImportSuccessVo: true,
          clearLastImportBizErrorCode: true,
          clearLastImportBizErrorMessage: true,
          clearPendingErrorWorkbookBytes: true,
          clearErrorWorkbookSavedMessage: true,
        ),
      );
      return true;
    } on ValidationFailure catch (e) {
      emit(
        state.copyWith(
          clearSelectedImportFile: true,
          localValidationOrRbacError: e.message,
        ),
      );
      return false;
    }
  }

  /// 功能 3 Step B：提交当前选定的 Excel 工作簿执行 `POST /fortune/bill/{bookId}/import`：
  /// - `VISITOR=3` 或违反本地三重校验（空文件 / 非 `.xls/.xlsx` / `> 10MB`）-> **100% 零网络发包**；
  /// - 分支 A (`application/json`)：更新入账成功卡片，广播 `BillStreamCoordinationCubit` 刷新主流水与总览水位；
  /// - 分支 B (`application/octet-stream` / `账单导入错误.xlsx`)：**零 JSON 解析崩溃**，暂存原始 `Uint8List` 供一键下载错误批注工作簿。
  Future<BillExcelImportWireResult?> submitImportExcel({
    PickedAttachmentDescriptor? fileOverride,
  }) async {
    if (state.isUploadingImportExcel) {
      return null;
    }
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    if (!scopeState.bookCapabilities.canWriteBillsAndOrders) {
      // VISITOR=3 函数级硬阻断，确保 0 发包！
      emit(
        state.copyWith(
          localValidationOrRbacError: '当前访客只读角色无权上传导入账单工作簿',
        ),
      );
      return null;
    }

    final PickedAttachmentDescriptor? candidate =
        fileOverride ?? state.selectedImportFile;
    if (candidate == null) {
      emit(
        state.copyWith(
          localValidationOrRbacError: '请先选择 .xls 或 .xlsx 格式 Excel 工作簿文件',
        ),
      );
      return null;
    }

    // 发包前再次执行本地三重门禁校验（确保 fileOverride 直传非法格式/超 10MB/0B 同样 0 发包拦截）
    try {
      LocalExcelImportFileValidator.validate(candidate);
    } on ValidationFailure catch (e) {
      emit(
        state.copyWith(
          clearSelectedImportFile: fileOverride == null,
          localValidationOrRbacError: e.message,
        ),
      );
      return null;
    }

    final int? bookId = scopeState.snapshot.bookId;
    if (!scopeState.snapshot.hasAuthenticatedSession ||
        bookId == null ||
        bookId <= 0) {
      emit(
        state.copyWith(
          localValidationOrRbacError: '当前尚未连接受认证账本节点，无法执行批量导入',
        ),
      );
      return null;
    }

    emit(
      state.copyWith(
        selectedImportFile: candidate,
        isUploadingImportExcel: true,
        clearLocalValidationOrRbacError: true,
        clearLastImportBranch: true,
        clearLastImportSuccessVo: true,
        clearLastImportBizErrorCode: true,
        clearLastImportBizErrorMessage: true,
        clearPendingErrorWorkbookBytes: true,
        clearErrorWorkbookSavedMessage: true,
      ),
    );

    try {
      final BillExcelImportWireResult wireResult =
          await _apiService.uploadBillImportExcel(
        bookId: bookId,
        pickedFile: candidate,
        authorizer: scopeState.authorizer,
        targetGroupRole: scopeState.groupRole,
      );
      if (isClosed) {
        return wireResult;
      }

      switch (wireResult.branch) {
        case BillExcelImportWireBranch.jsonSuccess:
          final FortuneBillImportResultVo vo = wireResult.successVo!;
          emit(
            state.copyWith(
              isUploadingImportExcel: false,
              lastImportBranch: BillExcelImportWireBranch.jsonSuccess,
              lastImportSuccessVo: vo,
            ),
          );
          _coordinationCubit?.notifyBillMutated(
            bookId: bookId,
            billId: vo.billIdList.isEmpty ? 0 : vo.billIdList.first,
            mutationAction: 'bill_import_excel',
          );
          return wireResult;

        case BillExcelImportWireBranch.jsonBusinessError:
          emit(
            state.copyWith(
              isUploadingImportExcel: false,
              lastImportBranch: BillExcelImportWireBranch.jsonBusinessError,
              lastImportBizErrorCode: wireResult.errorBizCode,
              lastImportBizErrorMessage: wireResult.errorMessage,
            ),
          );
          return wireResult;

        case BillExcelImportWireBranch.binaryErrorWorkbook:
          emit(
            state.copyWith(
              isUploadingImportExcel: false,
              lastImportBranch: BillExcelImportWireBranch.binaryErrorWorkbook,
              pendingErrorWorkbookBytes: wireResult.errorWorkbookBytes,
              pendingErrorWorkbookFileName: wireResult.errorWorkbookFileName,
            ),
          );
          return wireResult;
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isUploadingImportExcel: false,
            localValidationOrRbacError: _formatError(e),
          ),
        );
      }
      return null;
    }
  }

  /// 分支 B 动作：通过 `DocumentExportPort` 将服务端返回的二进制错误批注工作簿以 `账单导入错误.xlsx` 逐字节无损导出。
  Future<DocumentExportResult?> downloadPendingErrorWorkbook() async {
    final Uint8List? bytes = state.pendingErrorWorkbookBytes;
    if (bytes == null || bytes.isEmpty) {
      return null;
    }
    final DocumentExportPort? port = _documentExportPort;
    if (port == null) {
      emit(
        state.copyWith(
          errorWorkbookSavedMessage: '当前环境未挂载文档导出分享端口',
        ),
      );
      return null;
    }

    final String targetName = state.pendingErrorWorkbookFileName.trim().isEmpty
        ? BillExcelImportWireResult.defaultErrorWorkbookFileName
        : state.pendingErrorWorkbookFileName.trim();

    final DocumentExportResult res = await port.exportOrShareDocument(
      DocumentExportRequest(
        suggestedFileName: targetName,
        format: ExportDocumentFormat.excelXlsx,
        bytes: bytes,
      ),
    );
    if (isClosed) {
      return res;
    }
    if (res.isExported) {
      emit(
        state.copyWith(
          errorWorkbookSavedMessage:
              '已导出《$targetName》（${bytes.length} 字节），修正标红批注行后可重新选择文件上传。',
        ),
      );
    }
    return res;
  }

  /// 重置导入向导，清空上一次回执或错误工作簿以便重新选择修正后的 Excel 文件上传。
  void resetImportWizard() {
    emit(
      state.copyWith(
        clearSelectedImportFile: true,
        clearLocalValidationOrRbacError: true,
        clearLastImportBranch: true,
        clearLastImportSuccessVo: true,
        clearLastImportBizErrorCode: true,
        clearLastImportBizErrorMessage: true,
        clearPendingErrorWorkbookBytes: true,
        clearErrorWorkbookSavedMessage: true,
      ),
    );
  }

  /// 功能 4：点击「查看本次入账明细」唤起 `#13 imported_bills_modal`：
  /// - `>= 1.8.2` 节点按 `<= 500` 个 ID 分块串行调用 `GET /fortune/bill/getPage?bookId={B}&billIds=...&pageSize=500` 合并全量结果；
  /// - `< 1.8.2` 旧节点执行 `<= 5 页 × 200` 有界扫描并透明披露未命中 `#billId` 胶囊。
  void openLastImportedBillsModal() {
    final FortuneBillImportResultVo? vo = state.lastImportSuccessVo;
    if (vo == null) {
      return;
    }
    final ActiveScopeState scopeState = _activeScopeCubit.state;
    final RequestScopeSnapshot snap = scopeState.snapshot;
    final int? bookId = snap.bookId;
    if (bookId == null || bookId <= 0) {
      return;
    }

    final bool supportsBatchBillIds = _nodeBaselineProvider == null ||
        _nodeBaselineProvider().supportsM0S4KeysetAndBookRevision;

    _modalHostCubit?.openModal(
      BusinessModalKind.importedBillsModal,
      payload: ImportedBillsModalPayload(
        bookId: bookId,
        bookName: '账本#$bookId',
        baseCurrency: snap.baseCurrency,
        importedBillIds: vo.billIdList,
        supportsBatchBillIdsFilter: supportsBatchBillIds,
        onResolveImportedBills: ({
          required int bookId,
          required List<int> billIds,
          required bool supportsBatchBillIdsFilter,
          required String baseCurrency,
        }) {
          final ActiveScopeState latestScope = _activeScopeCubit.state;
          return _importedBillsResolutionService.resolveImportedBills(
            bookId: bookId,
            billIds: billIds,
            authorizer: latestScope.authorizer,
            targetGroupRole: latestScope.groupRole,
            supportsBatchBillIdsFilter: supportsBatchBillIdsFilter,
            baseCurrency: baseCurrency,
          );
        },
      ),
    );
  }

  static String _formatError(Object error) {
    return switch (error) {
      final FortuneBusinessException ex =>
        '${ex.message} (code=${ex.bizCode})',
      final RbacPermissionDeniedException ex => ex.message,
      final ValidationFailure ex => ex.message,
      _ => error.toString(),
    };
  }

  @override
  Future<void> close() async {
    await _scopeSubscription?.cancel();
    await super.close();
  }
}

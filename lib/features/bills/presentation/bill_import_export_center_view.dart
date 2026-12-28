import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/bills/application/bill_import_export_cubit.dart';
import 'package:fortuneboot/features/bills/data/bill_import_export_models_and_service.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// `L2` View 5.2 账单数据导入导出中心（对齐《卷 B-02 §6 / §6.4 #13》与门禁 `G-M3-05`）：
/// 1. 下载标准导入模板：`GET /fortune/bill/{bookId}/excelTemplate`（`OWNER/ACTOR/VISITOR` 三角色开放）；
/// 2. 可回导 Excel 子集导出：`GET /fortune/bill/import/excel`（`OWNER/ACTOR/VISITOR` 三角色开放 + 不可回导项透明披露 + `5,000 / 10,000` 双阈值前置预检）；
/// 3. 本地双币种 `\uFEFF` UTF-8 BOM 防公式注入对账 CSV 导出快捷入口（`OWNER/ACTOR/VISITOR` 三角色开放，`<= 10,000` 预检）；
/// 4. 批量导入向导：`POST /fortune/bill/{bookId}/import`（仅 `OWNER/ACTOR` 开放，`VISITOR` 渲染 58 色不透明禁用灰锁止 + `0` 发包；本地 `.xls/.xlsx` 非空 `<= 10MB` 三重校验；`@RequestPart("file")` 原始字节流双 `Content-Type` 分支无损路由与 `#13 imported_bills_modal` 分块回查）。
class BillImportExportCenterView extends StatefulWidget {
  const BillImportExportCenterView({
    required this.cubit,
    super.key,
    this.onBackToBillsStream,
  });

  final BillImportExportCubit cubit;
  final VoidCallback? onBackToBillsStream;

  @override
  State<BillImportExportCenterView> createState() =>
      _BillImportExportCenterViewState();
}

class _BillImportExportCenterViewState
    extends State<BillImportExportCenterView> {
  late final TextEditingController _startDateCtrl;
  late final TextEditingController _endDateCtrl;

  @override
  void initState() {
    super.initState();
    final BillStreamFilterQuery q = widget.cubit.state.exportFilter;
    _startDateCtrl = TextEditingController(text: q.tradeTimeStartTime ?? '');
    _endDateCtrl = TextEditingController(text: q.tradeTimeEndTime ?? '');
  }

  @override
  void dispose() {
    _startDateCtrl.dispose();
    _endDateCtrl.dispose();
    super.dispose();
  }

  void _applySegmentedDateRange() {
    widget.cubit.updateExportDateRange(
      startDate: _startDateCtrl.text,
      endDate: _endDateCtrl.text,
    );
  }

  static String _fmtYmd(DateTime d) =>
      '${d.year.toString().padLeft(4, "0")}-${d.month.toString().padLeft(2, "0")}-${d.day.toString().padLeft(2, "0")}';

  String _resolveActiveQuickPeriod(String startRaw, String endRaw) {
    final String s = startRaw.trim();
    final String e = endRaw.trim();
    if (s.isEmpty && e.isEmpty) {
      return 'all';
    }
    final DateTime now = DateTime.now();
    final String thisMonthStart = _fmtYmd(DateTime(now.year, now.month));
    final String thisMonthEnd = _fmtYmd(DateTime(now.year, now.month + 1, 0));
    if (s == thisMonthStart && e == thisMonthEnd) {
      return 'this_month';
    }
    final DateTime prevMonthDate = DateTime(now.year, now.month - 1);
    final String lastMonthStart = _fmtYmd(prevMonthDate);
    final String lastMonthEnd = _fmtYmd(
      DateTime(prevMonthDate.year, prevMonthDate.month + 1, 0),
    );
    if (s == lastMonthStart && e == lastMonthEnd) {
      return 'last_month';
    }
    final String thisYearStart = '${now.year.toString().padLeft(4, "0")}-01-01';
    final String thisYearEnd = '${now.year.toString().padLeft(4, "0")}-12-31';
    if (s == thisYearStart && e == thisYearEnd) {
      return 'this_year';
    }
    return 'custom';
  }

  void _selectQuickPeriod(String mode) {
    final DateTime now = DateTime.now();
    String nextStart = '';
    String nextEnd = '';
    switch (mode) {
      case 'this_month':
        nextStart = _fmtYmd(DateTime(now.year, now.month));
        nextEnd = _fmtYmd(DateTime(now.year, now.month + 1, 0));
      case 'last_month':
        final DateTime prev = DateTime(now.year, now.month - 1);
        nextStart = _fmtYmd(prev);
        nextEnd = _fmtYmd(DateTime(prev.year, prev.month + 1, 0));
      case 'this_year':
        nextStart = '${now.year.toString().padLeft(4, "0")}-01-01';
        nextEnd = '${now.year.toString().padLeft(4, "0")}-12-31';
      default:
        nextStart = '';
        nextEnd = '';
    }
    setState(() {
      _startDateCtrl.text = nextStart;
      _endDateCtrl.text = nextEnd;
    });
    _applySegmentedDateRange();
  }

  Future<void> _pickExportDate({
    required BuildContext context,
    required TextEditingController controller,
    required String title,
  }) async {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final DateTime initial =
        DateTime.tryParse(controller.text.trim()) ?? DateTime.now();
    DateTime tempPicked = initial;

    await showFbAdaptivePickerOverlay<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              HigVibrancySheetHeader(
                child: Row(
                  children: <Widget>[
                    HigTouchTarget(
                      semanticsLabel: context.tr('清空日期', 'Clear Date'),
                      onTap: () {
                        setState(() => controller.clear());
                        _applySegmentedDateRange();
                        Navigator.of(sheetCtx).pop();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6.0),
                        child: Center(
                          widthFactor: 1.0,
                          child: Text(
                            context.tr('清空', 'Clear'),
                            style: TextStyle(
                              fontSize: 14.5,
                              color: surfaces.secondaryInk,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: BalancedCjkLabel(
                          title,
                          style: TextStyle(
                            fontSize: 16.0,
                            fontWeight: FontWeight.w700,
                            color: surfaces.primaryInk,
                          ),
                        ),
                      ),
                    ),
                    HigTouchTarget(
                      semanticsLabel: context.tr('确认选择日期', 'Confirm Date'),
                      onTap: () {
                        setState(() => controller.text = _fmtYmd(tempPicked));
                        _applySegmentedDateRange();
                        Navigator.of(sheetCtx).pop();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6.0),
                        child: Center(
                          widthFactor: 1.0,
                          child: Text(
                            context.tr('确定', 'Done'),
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: semantic.focusBlue.foreground,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 210.0,
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.date,
                  initialDateTime: initial,
                  minimumYear: 2000,
                  maximumYear: 2100,
                  onDateTimeChanged: (DateTime next) {
                    tempPicked = next;
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    const HigTextStyles textStyles = HigTextStyles();

    return BlocBuilder<ActiveScopeCubit, ActiveScopeState>(
      builder: (BuildContext context, ActiveScopeState scopeState) {
        final bool canImportWrite =
            scopeState.bookCapabilities.canWriteBillsAndOrders;
        final String roleBadgeZh = switch (scopeState.groupRole) {
          GroupRole.owner => context.tr('管理员', 'Admin'),
          GroupRole.actor => context.tr('协作者', 'Collaborator'),
          GroupRole.visitor => context.tr('访客只读', 'Read-Only'),
          null => context.tr('未选定分组角色', 'No Role'),
        };

        return BlocConsumer<BillImportExportCubit, BillImportExportState>(
          bloc: widget.cubit,
          listenWhen:
              (BillImportExportState prev, BillImportExportState curr) =>
                  prev.exportFilter.tradeTimeStartTime !=
                      curr.exportFilter.tradeTimeStartTime ||
                  prev.exportFilter.tradeTimeEndTime !=
                      curr.exportFilter.tradeTimeEndTime,
          listener: (BuildContext context, BillImportExportState state) {
            final String nextStart =
                state.exportFilter.tradeTimeStartTime ?? '';
            final String nextEnd = state.exportFilter.tradeTimeEndTime ?? '';
            if (_startDateCtrl.text != nextStart) {
              _startDateCtrl.text = nextStart;
            }
            if (_endDateCtrl.text != nextEnd) {
              _endDateCtrl.text = nextEnd;
            }
          },
          builder: (BuildContext context, BillImportExportState state) {
            return SingleChildScrollView(
              key: const ValueKey<String>(
                'view_5_2_bill_import_export_center_scroll',
              ),
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildHeaderOverviewCard(
                    scopeState: scopeState,
                    roleBadgeZh: roleBadgeZh,
                    canImportWrite: canImportWrite,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                  const SizedBox(height: 14.0),
                  _buildExportDateRangeAndCsvCard(
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                  const SizedBox(height: 14.0),
                  _buildStandardTemplateCard(
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                  const SizedBox(height: 14.0),
                  _buildReimportableExcelSubsetCard(
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                  const SizedBox(height: 14.0),
                  _buildBatchImportWizardCard(
                    state: state,
                    canImportWrite: canImportWrite,
                    semantic: semantic,
                    surfaces: surfaces,
                    textStyles: textStyles,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildHeaderOverviewCard({
    required ActiveScopeState scopeState,
    required String roleBadgeZh,
    required bool canImportWrite,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    final String cleanBookName = scopeState.activeBookName.trim();
    final String bookLabel = cleanBookName.isNotEmpty ? cleanBookName : context.tr('当前账本', 'Current Ledger');

    return DecoratedBox(
      key: const ValueKey<String>('view_5_2_header_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                BalancedCjkLabel(
                  context.tr('账单数据导入与导出中心', 'Bill Import & Export'),
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
                _buildRoleBadge(
                  label: roleBadgeZh,
                  card: canImportWrite
                      ? semantic.systemSuccessTeal
                      : semantic.pendingAmber,
                ),

              ],
            ),
            const SizedBox(height: 8.0),
            Text(
              context.tr(
                '当前账本：$bookLabel · 本位币：${FbCurrencyDisplayHelper.extractCleanIsoCode(scopeState.snapshot.baseCurrency)}。 '
                '支持导出对账 CSV 与 Excel 账单；批量导入面向管理员与协作者开放。',
                'Active Ledger: $bookLabel · Base: ${FbCurrencyDisplayHelper.extractCleanIsoCode(scopeState.snapshot.baseCurrency)}. '
                'Export reconciliation CSVs or Excel workbooks; batch import is open to Admins and Collaborators.',
              ),
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExportDateRangeAndCsvCard({
    required BillImportExportState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('view_5_2_date_range_and_csv_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              context.tr('按日期导出对账 CSV', 'Export Reconciliation CSV by Date'),
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 6.0),
            Text(
              context.tr('导出包含原币与本位币金额的对账 CSV 表格（单次最多 10,000 笔，完整保留小数精度、退款记录与外币折算信息）。', 'Export dual-currency reconciliation CSVs (up to 10,000 entries per export, preserving full decimal precision, refunds, and FX conversions).'),
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 12.0),
            HigSegmentedControl<String>(
              key: const ValueKey<String>(
                'view_5_2_quick_period_segmented_bar',
              ),
              selectedValue: _resolveActiveQuickPeriod(
                _startDateCtrl.text,
                _endDateCtrl.text,
              ),
              onChanged: _selectQuickPeriod,
              items: <HigSegmentItem<String>>[
                HigSegmentItem<String>(
                  value: 'this_month',
                  label: context.tr('本月', 'This Month'),
                  itemKey: const ValueKey<String>('view_5_2_period_this_month'),
                ),
                HigSegmentItem<String>(
                  value: 'last_month',
                  label: context.tr('上月', 'Last Month'),
                  itemKey: const ValueKey<String>('view_5_2_period_last_month'),
                ),
                HigSegmentItem<String>(
                  value: 'this_year',
                  label: context.tr('本年', 'This Year'),
                  itemKey: const ValueKey<String>('view_5_2_period_this_year'),
                ),
                HigSegmentItem<String>(
                  value: 'all',
                  label: context.tr('全部', 'All'),
                  itemKey: const ValueKey<String>('view_5_2_period_all'),
                ),
              ],
            ),
            const SizedBox(height: 10.0),
            HigGroupedSectionCard(
              backgroundColor: surfaces.insetSurface,
              squircleRadius: 20.0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildDateTextField(
                    key: const ValueKey<String>('view_5_2_export_start_date'),
                    pickerBtnKey: const ValueKey<String>(
                      'view_5_2_export_start_date_picker_btn',
                    ),
                    controller: _startDateCtrl,
                    label: context.tr('开始日期', 'Start Date'),
                    hint: context.tr('不限起始日（点击选择）', 'Any start date'),
                    semantic: semantic,
                  ),
                  const HigInsetHairline(
                    indent: HigCupertinoMetrics.plainRowHairlineIndent,
                  ),
                  _buildDateTextField(
                    key: const ValueKey<String>('view_5_2_export_end_date'),
                    pickerBtnKey: const ValueKey<String>(
                      'view_5_2_export_end_date_picker_btn',
                    ),
                    controller: _endDateCtrl,
                    label: context.tr('结束日期', 'End Date'),
                    hint: context.tr('不限结束日（点击选择）', 'Any end date'),
                    semantic: semantic,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12.0),
            Semantics(
              button: true,
              enabled: !state.isExportingReconcileCsv,
              label: context.tr('导出当前筛选主流水双币种对账 CSV', 'Export Dual-Currency Reconciliation CSV'),
              excludeSemantics: true,
              child: HigButton(
                key: const ValueKey<String>('view_5_2_export_reconcile_csv_btn'),
                label: state.isExportingReconcileCsv
                    ? context.tr('正在拉取并生成双币种对账 CSV...', 'Generating Dual-Currency CSV...')
                    : context.tr('导出双币种对账 CSV', 'Export Dual-Currency CSV'),
                variant: HigButtonVariant.secondary,
                expandFullWidth: true,
                onPressed: state.isExportingReconcileCsv
                    ? null
                    : () {
                        _applySegmentedDateRange();
                        widget.cubit.exportDualCurrencyReconcileCsv();
                      },
              ),
            ),
            if (state.reconcileCsvMessage != null) ...<Widget>[
              const SizedBox(height: 10.0),
              _buildFeedbackCallout(
                key: const ValueKey<String>('view_5_2_reconcile_csv_feedback'),
                card: state.reconcileCsvIsError
                    ? semantic.dangerCrimson
                    : semantic.systemSuccessTeal,
                message: context.trMsg(state.reconcileCsvMessage!),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStandardTemplateCard({
    required BillImportExportState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('view_5_2_template_download_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              context.tr('① 下载当前账本标准导入模板', '1. Download Standard Import Template'),
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 6.0),
            Text(
              context.tr('生成包含当前账本账户、分类、标签与成员选项的标准表格《账单导入模板.xlsx》，填写后可直接批量导入。', 'Generate a standard Excel template prefilled with accounts, categories, tags, and members for this ledger.'),
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 12.0),
            HigButton(
              key: const ValueKey<String>('view_5_2_download_template_btn'),
              label: state.isDownloadingTemplate
                  ? context.tr('正在下载标准模板...', 'Downloading Template...')
                  : context.tr('下载《账单导入模板.xlsx》', 'Download Template (.xlsx)'),
              variant: HigButtonVariant.secondary,
              expandFullWidth: true,
              onPressed: state.isDownloadingTemplate
                  ? null
                  : () => widget.cubit.downloadStandardExcelTemplate(),
            ),
            if (state.templateMessage != null) ...<Widget>[
              const SizedBox(height: 10.0),
              _buildFeedbackCallout(
                key: const ValueKey<String>('view_5_2_template_feedback'),
                card: state.templateIsError
                    ? semantic.dangerCrimson
                    : semantic.systemSuccessTeal,
                message: context.trMsg(state.templateMessage!),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildReimportableExcelSubsetCard({
    required BillImportExportState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    final ReimportableExcelPreflightOutcome? outcome =
        state.lastExcelPreflightOutcome;
    final SemanticColorCard feedbackCard = switch (outcome) {
      ReimportableExcelPreflightOutcome.hardBlockedOver10000 =>
        semantic.dangerCrimson,
      ReimportableExcelPreflightOutcome.segmentedFilterInterceptedOver5000 =>
        semantic.pendingAmber,
      ReimportableExcelPreflightOutcome.emptyDataset => semantic.pendingAmber,
      ReimportableExcelPreflightOutcome.exportedWorkbook =>
        semantic.systemSuccessTeal,
      null => semantic.dangerCrimson,
    };

    return DecoratedBox(
      key: const ValueKey<String>('view_5_2_reimportable_excel_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              context.tr('② 导出可重新导入的 Excel 账单', '2. Export Re-importable Excel'),
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 8.0),
            DecoratedBox(
              key: const ValueKey<String>(
                'view_5_2_reimportable_subset_disclosure',
              ),
              decoration: BoxDecoration(
                color: semantic.pendingAmber.tintSurface,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: semantic.pendingAmber.foreground),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Text(
                  context.trMsg(BillImportExportApiService.reimportableSubsetDisclosureZh),
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    color: semantic.pendingAmber.foreground,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12.0),
            HigButton(
              key: const ValueKey<String>(
                'view_5_2_export_reimportable_excel_btn',
              ),
              label: state.isExportingReimportableExcel
                  ? context.tr('正在预检行数并导出可回导 Excel...', 'Prechecking & Exporting Excel...')
                  : context.tr('预检并导出可回导 Excel 子集', 'Export Re-importable Excel'),
              variant: HigButtonVariant.secondary,
              expandFullWidth: true,
              onPressed: state.isExportingReimportableExcel
                  ? null
                  : () {
                      _applySegmentedDateRange();
                      widget.cubit.exportReimportableExcelSubset();
                    },
            ),
            if (state.reimportableExcelMessage != null) ...<Widget>[
              const SizedBox(height: 10.0),
              _buildFeedbackCallout(
                key: const ValueKey<String>(
                  'view_5_2_reimportable_excel_feedback',
                ),
                card: feedbackCard,
                message: context.trMsg(state.reimportableExcelMessage!),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBatchImportWizardCard({
    required BillImportExportState state,
    required bool canImportWrite,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required HigTextStyles textStyles,
  }) {
    final PickedAttachmentDescriptor? picked = state.selectedImportFile;
    final FortuneBillImportResultVo? successVo = state.lastImportSuccessVo;

    return DecoratedBox(
      key: const ValueKey<String>('view_5_2_batch_import_wizard_card'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              context.tr('③ Excel 表格批量导入', '3. Batch Import Excel Workbook'),
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 6.0),
            Text(
              context.tr('支持导入 10MB 以内的 .xls 或 .xlsx 账单表格（单次最多 5,000 行）。若存在格式有误的行，将自动导出带批注的《账单导入错误.xlsx》方便修正。', 'Supports .xls or .xlsx workbooks up to 10 MB (max 5,000 rows). Invalid rows generate an annotated error workbook for quick fixing.'),
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 12.0),

            if (!canImportWrite) ...<Widget>[
              DecoratedBox(
                key: const ValueKey<String>('view_5_2_visitor_import_lock_card'),
                decoration: BoxDecoration(
                  color: surfaces.disabledContainer,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: surfaces.cardDivider),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Text(
                    context.tr('当前为访客只读角色，可下载模板与导出账单，不支持批量导入新流水。', 'Read-only viewers can download templates and export bills, but cannot import new entries.'),
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: surfaces.disabledForeground,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10.0),
            ],

            if (picked != null) ...<Widget>[
              DecoratedBox(
                key: const ValueKey<String>('view_5_2_selected_file_summary'),
                decoration: BoxDecoration(
                  color: surfaces.insetSurface,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: surfaces.cardDivider),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Text(
                    context.tr('已选工作簿：${picked.fileName}（${picked.sizeBytes} 字节）', 'Selected: ${picked.fileName} (${picked.sizeBytes} B)'),
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: surfaces.primaryInk,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10.0),
            ],

            Wrap(
              spacing: 10.0,
              runSpacing: 10.0,
              children: <Widget>[
                HigButton(
                  key: const ValueKey<String>('view_5_2_pick_import_excel_btn'),
                  label: context.tr('选择 Excel 工作簿 (.xls/.xlsx)', 'Select Excel Workbook (.xls/.xlsx)'),
                  variant: HigButtonVariant.secondary,
                  onPressed: (!canImportWrite || state.isUploadingImportExcel)
                      ? null
                      : () => widget.cubit.pickImportExcelFileFromSystem(),
                ),
                HigButton(
                  key: const ValueKey<String>(
                    'view_5_2_submit_import_excel_btn',
                  ),
                  label: state.isUploadingImportExcel
                      ? context.tr('正在上传并校验...', 'Uploading & Validating...')
                      : context.tr('开始批量导入', 'Start Batch Import'),
                  onPressed: (!canImportWrite ||
                          state.isUploadingImportExcel ||
                          picked == null)
                      ? null
                      : () => widget.cubit.submitImportExcel(),
                ),
                if (picked != null || state.lastImportBranch != null)
                  HigActionChip(
                    key: const ValueKey<String>(
                      'view_5_2_reset_import_wizard_chip',
                    ),
                    label: context.tr('重置重新选文件', 'Reset File'),
                    leadingIcon: Icons.refresh_outlined,
                    onTap: state.isUploadingImportExcel
                        ? null
                        : () => widget.cubit.resetImportWizard(),
                  ),
              ],
            ),

            if (state.localValidationOrRbacError != null) ...<Widget>[
              const SizedBox(height: 12.0),
              _buildFeedbackCallout(
                key: const ValueKey<String>(
                  'view_5_2_import_local_validation_error',
                ),
                card: semantic.dangerCrimson,
                message: context.trMsg(state.localValidationOrRbacError!),
              ),
            ],

            if (state.lastImportBranch ==
                    BillExcelImportWireBranch.jsonBusinessError &&
                state.lastImportBizErrorMessage != null) ...<Widget>[
              const SizedBox(height: 12.0),
              _buildFeedbackCallout(
                key: const ValueKey<String>('view_5_2_import_biz_error_card'),
                card: semantic.dangerCrimson,
                message:
                    context.tr('导入未通过：${state.lastImportBizErrorMessage}', 'Import rejected: ${context.trMsg(state.lastImportBizErrorMessage!)}'),
              ),
            ],

            if (state.lastImportBranch ==
                    BillExcelImportWireBranch.jsonSuccess &&
                successVo != null) ...<Widget>[
              const SizedBox(height: 12.0),
              DecoratedBox(
                key: const ValueKey<String>('view_5_2_import_json_success_card'),
                decoration: BoxDecoration(
                  color: semantic.systemSuccessTeal.tintSurface,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(
                    color: semantic.systemSuccessTeal.foreground,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        context.tr(
                          '批量导入完成：总计解析 ${successVo.totalCount} 行，成功入账 ${successVo.successCount} 笔，失败 ${successVo.failCount} 笔。'
                          '${successVo.message.isEmpty ? "" : "（${successVo.message}）"}',
                          'Import complete: ${successVo.totalCount} parsed, ${successVo.successCount} recorded, ${successVo.failCount} failed.'
                          '${successVo.message.isEmpty ? "" : " (${context.trMsg(successVo.message)})" }',
                        ),
                        style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w700,
                          color: semantic.systemSuccessTeal.foreground,
                        ),
                      ),
                      const SizedBox(height: 10.0),
                      HigButton(
                        key: const ValueKey<String>(
                          'view_5_2_open_imported_bills_modal_btn',
                        ),
                        label: context.tr('查看本次入账明细', 'View Imported Entries'),
                        expandFullWidth: true,
                        onPressed: () =>
                            widget.cubit.openLastImportedBillsModal(),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            if (state.hasPendingErrorWorkbook) ...<Widget>[
              const SizedBox(height: 12.0),
              DecoratedBox(
                key: const ValueKey<String>(
                  'view_5_2_import_error_workbook_card',
                ),
                decoration: BoxDecoration(
                  color: semantic.dangerCrimson.tintSurface,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: semantic.dangerCrimson.foreground),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        context.tr('导入存在校验未通过行：服务端已生成带逐行错误原因批注的《${state.pendingErrorWorkbookFileName}》（${state.pendingErrorWorkbookBytes!.length} 字节），请下载修正后重新选择上传。', 'Validation errors found: Download the annotated error workbook (${state.pendingErrorWorkbookBytes!.length} B), fix the highlighted rows, and upload again.'),
                        style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w700,
                          color: semantic.dangerCrimson.foreground,
                        ),
                      ),
                      const SizedBox(height: 10.0),
                      HigButton(
                        key: const ValueKey<String>(
                          'view_5_2_download_error_xlsx_btn',
                        ),
                        label: context.tr('下载《${state.pendingErrorWorkbookFileName}》', 'Download Error Workbook (.xlsx)'),
                        variant: HigButtonVariant.danger,
                        expandFullWidth: true,
                        onPressed: () =>
                            widget.cubit.downloadPendingErrorWorkbook(),
                      ),
                      if (state.errorWorkbookSavedMessage != null) ...<Widget>[
                        const SizedBox(height: 8.0),
                        Text(
                          context.trMsg(state.errorWorkbookSavedMessage!),
                          key: const ValueKey<String>(
                            'view_5_2_error_xlsx_saved_hint',
                          ),
                          style: TextStyle(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w600,
                            color: semantic.systemSuccessTeal.foreground,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDateTextField({
    required Key key,
    required Key pickerBtnKey,
    required TextEditingController controller,
    required String label,
    required String hint,
    required FortuneSemanticTheme semantic,
  }) {
    return HigCupertinoTextFieldRow(
      textFieldKey: key,
      controller: controller,
      label: label,
      hintText: hint,
      onChanged: (_) {
        setState(() {});
        _applySegmentedDateRange();
      },
      onSubmitted: (_) => _applySegmentedDateRange(),
      trailing: HigTouchTarget(
        key: pickerBtnKey,
        semanticsLabel: context.tr('选择$label', 'Select $label'),
        onTap: () => _pickExportDate(
          context: context,
          controller: controller,
          title: context.tr('选择$label', 'Select $label'),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.calendar_today_outlined,
                size: 15.0,
                color: semantic.focusBlue.foreground,
              ),
              const SizedBox(width: 2.0),
              const HigCupertinoChevron(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleBadge({
    required String label,
    required SemanticColorCard card,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: card.tintSurface,
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: card.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.0,
            fontWeight: FontWeight.w700,
            color: card.foreground,
          ),
        ),
      ),
    );
  }

  Widget _buildFeedbackCallout({
    required Key key,
    required SemanticColorCard card,
    required String message,
  }) {
    return DecoratedBox(
      key: key,
      decoration: BoxDecoration(
        color: card.tintSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: card.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Text(
          message,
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

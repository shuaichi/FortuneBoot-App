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
                      semanticsLabel: context.t('bills.s_44d5c03d'),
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
                            context.t('design_system.s_c69ad09e'),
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
                      semanticsLabel: context.t('bills.s_d751f91a'),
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
                            context.t('bills.s_1450d985'),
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
          GroupRole.owner => context.t('app.s_f22d5ee6'),
          GroupRole.actor => context.t('bills.s_d5dfebdc'),
          GroupRole.visitor => context.t('app.s_6bea1f6f'),
          null => context.t('bills.s_17e8bfb8'),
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
    final String bookLabel = cleanBookName.isNotEmpty ? cleanBookName : context.t('bills.s_c909ca63');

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
                  context.t('bills.s_35921687'),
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
              context.t('bills.s_2b479de2', <String, Object?>{'p0': bookLabel, 'p1': FbCurrencyDisplayHelper.extractCleanIsoCode(scopeState.snapshot.baseCurrency)}),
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
              context.t('bills.s_76e0b25d'),
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 6.0),
            Text(
              context.t('bills.s_ecefc300'),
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
                  label: context.t('bills.s_4b57e864'),
                  itemKey: const ValueKey<String>('view_5_2_period_this_month'),
                ),
                HigSegmentItem<String>(
                  value: 'last_month',
                  label: context.t('bills.s_58015330'),
                  itemKey: const ValueKey<String>('view_5_2_period_last_month'),
                ),
                HigSegmentItem<String>(
                  value: 'this_year',
                  label: context.t('bills.s_0637a211'),
                  itemKey: const ValueKey<String>('view_5_2_period_this_year'),
                ),
                HigSegmentItem<String>(
                  value: 'all',
                  label: context.t('bills.s_bafb97cd'),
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
                    label: context.t('bills.s_ae0b5920'),
                    hint: context.t('bills.s_c8b84084'),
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
                    label: context.t('bills.s_9b3a3bdd'),
                    hint: context.t('bills.s_12be01aa'),
                    semantic: semantic,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12.0),
            Semantics(
              button: true,
              enabled: !state.isExportingReconcileCsv,
              label: context.t('bills.s_bb9b3024'),
              excludeSemantics: true,
              child: HigButton(
                key: const ValueKey<String>('view_5_2_export_reconcile_csv_btn'),
                label: state.isExportingReconcileCsv
                    ? context.t('bills.s_71b9e373')
                    : context.t('bills.s_f7b0d891'),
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
              context.t('bills.s_16e604a1'),
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 6.0),
            Text(
              context.t('bills.s_308b3674'),
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
            const SizedBox(height: 12.0),
            HigButton(
              key: const ValueKey<String>('view_5_2_download_template_btn'),
              label: state.isDownloadingTemplate
                  ? context.t('bills.s_47f25202')
                  : context.t('bills.s_082e3881'),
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
              context.t('bills.s_24f08d7c'),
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
                  ? context.t('bills.s_2cf64d4d')
                  : context.t('bills.s_15f21150'),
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
              context.t('bills.s_9271430f'),
              style: textStyles.cardTitle(color: surfaces.primaryInk),
            ),
            const SizedBox(height: 6.0),
            Text(
              context.t('bills.s_4150bcb6'),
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
                    context.t('bills.s_92adee1e'),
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
                    context.t('bills.s_b7de994d', <String, Object?>{'p0': picked.fileName, 'p1': picked.sizeBytes}),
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
                  label: context.t('bills.s_9d52d567'),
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
                      ? context.t('bills.s_405ac8ce')
                      : context.t('bills.s_b4055ed3'),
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
                    label: context.t('bills.s_820b7ca9'),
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
                    context.t('bills.s_a30dd278', <String, Object?>{'p0': state.lastImportBizErrorMessage, 'p1': context.trMsg(state.lastImportBizErrorMessage!)}),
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
                        context.t('bills.s_c2e694fe', <String, Object?>{'p0': successVo.totalCount, 'p1': successVo.successCount, 'p2': successVo.failCount, 'p3': successVo.message.isEmpty ? "" : "（${successVo.message}）", 'p4': successVo.message.isEmpty ? "" : " (${context.trMsg(successVo.message)})"}),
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
                        label: context.t('bills.s_f96eb44a'),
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
                        context.t('bills.s_8cc3be32', <String, Object?>{'p0': state.pendingErrorWorkbookFileName, 'p1': state.pendingErrorWorkbookBytes!.length}),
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
                        label: context.t('bills.s_ca26d9de', <String, Object?>{'p0': state.pendingErrorWorkbookFileName}),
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
        semanticsLabel: context.t('bills.s_b98d4d7e', <String, Object?>{'p0': label}),
        onTap: () => _pickExportDate(
          context: context,
          controller: controller,
          title: context.t('bills.s_b98d4d7e', <String, Object?>{'p0': label}),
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

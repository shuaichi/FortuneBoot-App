import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/features/dashboard/data/dashboard_models_and_service.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 总览左上角账期胶囊唤起的 Apple HIG 月份选择器（`FbBillingMonthPickerSheet`）：
/// - 磨砂顶栏 + `‹ YYYY年 ›` 年份步进器（左右箭头热区 `>= 44×44pt`）+ 右上角「回到本月」一键复位；
/// - 当 `monthStartDay != 1` 时动态展示所选月份对应的真实账期起止日期副标；
/// - `3 × 4`（1月 ~ 12月）等宽对称圆角矩阵：已选月份实心主色高亮、当前所属账期月份细框/小圆点标记、未来未发生月份禁用置灰；
/// - 点选任一可用月份立即收起抽屉并通知 `DashboardCubit` 切换账期重拉数据。
class FbBillingMonthPickerSheet extends StatefulWidget {
  const FbBillingMonthPickerSheet({
    required this.selectedYear,
    required this.selectedMonth,
    required this.currentYear,
    required this.currentMonth,
    required this.monthStartDay,
    required this.serverTimezone,
    required this.onSelectYearMonth,
    required this.onResetCurrentMonth,
    super.key,
  });

  final int selectedYear;
  final int selectedMonth;
  final int currentYear;
  final int currentMonth;
  final int monthStartDay;
  final String serverTimezone;
  final void Function(int year, int month) onSelectYearMonth;
  final VoidCallback onResetCurrentMonth;

  static Future<void> show({
    required BuildContext context,
    required int selectedYear,
    required int selectedMonth,
    required int currentYear,
    required int currentMonth,
    required int monthStartDay,
    required String serverTimezone,
    required void Function(int year, int month) onSelectYearMonth,
    required VoidCallback onResetCurrentMonth,
  }) {
    return showFbAdaptivePickerOverlay<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return FbBillingMonthPickerSheet(
          selectedYear: selectedYear,
          selectedMonth: selectedMonth,
          currentYear: currentYear,
          currentMonth: currentMonth,
          monthStartDay: monthStartDay,
          serverTimezone: serverTimezone,
          onSelectYearMonth: onSelectYearMonth,
          onResetCurrentMonth: onResetCurrentMonth,
        );
      },
    );
  }

  @override
  State<FbBillingMonthPickerSheet> createState() =>
      _FbBillingMonthPickerSheetState();
}

class _FbBillingMonthPickerSheetState extends State<FbBillingMonthPickerSheet> {
  late int _browsingYear;

  static const List<String> _enShortMonths = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  void initState() {
    super.initState();
    _browsingYear = widget.selectedYear;
  }

  String _monthLabel(BuildContext context, int month) {
    if (context.isEn) {
      return _enShortMonths[(month - 1).clamp(0, 11)];
    }
    return context.t(
      'dashboard.month_picker_month_fmt',
      <String, Object?>{'p0': month},
    );
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool isDark = semantic.brightness == Brightness.dark;
    const HigTextStyles textStyles = HigTextStyles();

    final bool isAlreadyOnCurrentMonth =
        widget.selectedYear == widget.currentYear &&
            widget.selectedMonth == widget.currentMonth &&
            _browsingYear == widget.currentYear;

    final int previewMonth = _browsingYear == widget.selectedYear
        ? widget.selectedMonth
        : (_browsingYear == widget.currentYear ? widget.currentMonth : 1);
    final CustomBillingPeriodWindow previewWindow =
        CustomBillingPeriodWindow.computeForYearMonth(
      year: _browsingYear,
      month: previewMonth,
      monthStartDay: widget.monthStartDay,
      serverTimezone: widget.serverTimezone,
      isCurrentPeriod: _browsingYear == widget.currentYear &&
          previewMonth == widget.currentMonth,
    );

    final Color headerGlassFill = isDark
        ? HigColorTokens.cardPrimaryDark.withValues(alpha: 0.86)
        : HigColorTokens.cardPrimaryLight.withValues(alpha: 0.88);

    return SingleChildScrollView(
      key: const ValueKey<String>('fb_billing_month_picker_sheet'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20.0, sigmaY: 20.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: headerGlassFill,
                  border: Border(
                    bottom: BorderSide(
                      color: surfaces.cardDivider,
                      width: HigCupertinoMetrics.hairlineThickness,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16.0, 10.0, 10.0, 10.0),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: BalancedCjkLabel(
                          context.t('dashboard.month_picker_title'),
                          style: textStyles.cardTitle(
                            color: surfaces.primaryInk,
                          ),
                        ),
                      ),
                      HigTouchTarget(
                        key: const ValueKey<String>(
                          'month_picker_reset_current_btn',
                        ),
                        semanticsLabel:
                            context.t('dashboard.month_picker_reset_current'),
                        onTap: isAlreadyOnCurrentMonth
                            ? null
                            : () {
                                Navigator.of(context).pop();
                                widget.onResetCurrentMonth();
                              },
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: isAlreadyOnCurrentMonth
                                ? surfaces.insetSurface
                                : semantic.focusBlue.tintSurface,
                            borderRadius: BorderRadius.circular(12.0),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12.0,
                              vertical: 8.0,
                            ),
                            child: Text(
                              context.t('dashboard.month_picker_reset_current'),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: isAlreadyOnCurrentMonth
                                    ? surfaces.disabledForeground
                                    : semantic.focusBlue.foreground,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4.0),
                      HigSheetCloseButton(
                        buttonKey: const ValueKey<String>(
                          'month_picker_close_btn',
                        ),
                        semanticsLabel:
                            context.t('dashboard.month_picker_close'),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 22.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // 年份步进栏 ‹ YYYY年 ›
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: surfaces.insetSurface,
                    borderRadius: BorderRadius.circular(16.0),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6.0,
                      vertical: 4.0,
                    ),
                    child: Row(
                      children: <Widget>[
                        HigIconButton(
                          key: const ValueKey<String>(
                            'month_picker_prev_year_btn',
                          ),
                          icon: Icons.chevron_left_rounded,
                          semanticsLabel:
                              context.t('dashboard.month_picker_prev_year'),
                          onPressed: _browsingYear > 1970
                              ? () => setState(() => _browsingYear--)
                              : null,
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              context.t(
                                'dashboard.month_picker_year_fmt',
                                <String, Object?>{'p0': _browsingYear},
                              ),
                              key: const ValueKey<String>(
                                'month_picker_year_label',
                              ),
                              style: TextStyle(
                                fontSize: 16.0,
                                fontWeight: FontWeight.w700,
                                color: surfaces.primaryInk,
                                fontFeatures:
                                    HigTextStyles.tabularFigureFeatures,
                              ),
                            ),
                          ),
                        ),
                        HigIconButton(
                          key: const ValueKey<String>(
                            'month_picker_next_year_btn',
                          ),
                          icon: Icons.chevron_right_rounded,
                          semanticsLabel:
                              context.t('dashboard.month_picker_next_year'),
                          onPressed: _browsingYear <= widget.currentYear
                              ? () => setState(() => _browsingYear++)
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
                if (widget.monthStartDay != 1) ...<Widget>[
                  const SizedBox(height: 10.0),
                  Center(
                    child: Text(
                      context.t(
                        'dashboard.month_picker_cycle_range',
                        <String, Object?>{
                          'p0': previewWindow.startDate,
                          'p1': previewWindow.endDate,
                        },
                      ),
                      key: const ValueKey<String>(
                        'month_picker_cycle_range_subtitle',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w500,
                        color: surfaces.secondaryInk,
                        fontFeatures: HigTextStyles.tabularFigureFeatures,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14.0),
                // 3 × 4 对称圆角月份网格（1月 ~ 12月）
                for (int row = 0; row < 3; row++) ...<Widget>[
                  if (row > 0) const SizedBox(height: 10.0),
                  Row(
                    children: <Widget>[
                      for (int col = 0; col < 4; col++) ...<Widget>[
                        if (col > 0) const SizedBox(width: 10.0),
                        Expanded(
                          child: _buildMonthCell(
                            context: context,
                            month: row * 4 + col + 1,
                            semantic: semantic,
                            surfaces: surfaces,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthCell({
    required BuildContext context,
    required int month,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final bool isFuture = _browsingYear > widget.currentYear ||
        (_browsingYear == widget.currentYear && month > widget.currentMonth);
    final bool isSelected = _browsingYear == widget.selectedYear &&
        month == widget.selectedMonth;
    final bool isCurrent = _browsingYear == widget.currentYear &&
        month == widget.currentMonth;

    final Color bgColor = isSelected
        ? semantic.focusBlue.solidFill
        : (isFuture ? surfaces.insetSurface : surfaces.cardPrimary);
    final Color borderColor = isSelected
        ? semantic.focusBlue.solidFill
        : (isCurrent && !isFuture
            ? semantic.focusBlue.foreground
            : surfaces.cardDivider);
    final Color textColor = isSelected
        ? semantic.focusBlue.onSolidForeground
        : (isFuture
            ? surfaces.disabledForeground
            : (isCurrent
                ? semantic.focusBlue.foreground
                : surfaces.primaryInk));

    final String label = _monthLabel(context, month);

    return HigTouchTarget(
      key: ValueKey<String>('month_picker_month_$month'),
      semanticsLabel: label,
      onTap: isFuture
          ? null
          : () {
              Navigator.of(context).pop();
              widget.onSelectYearMonth(_browsingYear, month);
            },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(
            color: borderColor,
            width: (isCurrent && !isSelected && !isFuture) ? 1.5 : 1.0,
          ),
        ),
        child: SizedBox(
          height: 48.0,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: (isSelected || isCurrent)
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: textColor,
                        fontFeatures: HigTextStyles.tabularFigureFeatures,
                      ),
                    ),
                  ),
                  if (isCurrent) ...<Widget>[
                    const SizedBox(height: 3.0),
                    DecoratedBox(
                      key: const ValueKey<String>(
                        'month_picker_current_dot',
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? semantic.focusBlue.onSolidForeground
                            : semantic.focusBlue.foreground,
                        shape: BoxShape.circle,
                      ),
                      child: const SizedBox(width: 4.5, height: 4.5),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

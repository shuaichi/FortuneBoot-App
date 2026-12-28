import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/currencies/application/currencies_cubit.dart';
import 'package:fortuneboot/features/currencies/data/currencies_models_and_service.dart';
import 'package:fortuneboot/features/currencies/presentation/currencies_center_view.dart';
import 'package:fortuneboot/features/finance_orders/application/finance_orders_cubit.dart';
import 'package:fortuneboot/features/finance_orders/data/finance_orders_models_and_service.dart';
import 'package:fortuneboot/features/finance_orders/presentation/finance_orders_screen.dart';
import 'package:fortuneboot/features/goods_keeper/application/goods_keeper_cubit.dart';
import 'package:fortuneboot/features/goods_keeper/data/goods_keeper_models_and_service.dart';
import 'package:fortuneboot/features/goods_keeper/presentation/goods_keeper_screen.dart';
import 'package:fortuneboot/features/recurring_bills/application/recurring_bills_cubit.dart';
import 'package:fortuneboot/features/recurring_bills/data/recurring_bills_models_and_service.dart';
import 'package:fortuneboot/features/recurring_bills/presentation/recurring_bills_screen.dart';
import 'package:fortuneboot/features/settings_diagnostics/data/audit_logs_models_and_service.dart';
import 'package:fortuneboot/features/stats_insights/application/stats_insights_cubit.dart';
import 'package:fortuneboot/features/stats_insights/data/stats_card_catalog.dart';
import 'package:fortuneboot/features/stats_insights/data/stats_insights_models_and_service.dart';
import 'package:fortuneboot/features/stats_insights/modals/include_policy_modal.dart';
import 'package:fortuneboot/features/stats_insights/presentation/insights_charts_and_painters.dart';
import 'package:fortuneboot/features/stats_insights/presentation/stats_insights_screen.dart';

Widget _wrapHigGateStage({
  required ActiveScopeCubit activeScopeCubit,
  required AmountMaskCubit amountMaskCubit,
  required Widget child,
  FinanceOrdersCubit? financeOrdersCubit,
  double textScale = 1.0,
}) {
  final List<BlocProvider<StateStreamableSource<Object?>>> providers =
      <BlocProvider<StateStreamableSource<Object?>>>[
    BlocProvider<ActiveScopeCubit>.value(value: activeScopeCubit),
    BlocProvider<AmountMaskCubit>.value(value: amountMaskCubit),
    if (financeOrdersCubit != null)
      BlocProvider<FinanceOrdersCubit>.value(value: financeOrdersCubit),
  ];

  return MultiBlocProvider(
    providers: providers,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildFortuneThemeData(brightness: Brightness.light),
      builder: (BuildContext context, Widget? inner) {
        final MediaQueryData mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(textScale)),
          child: inner ?? const SizedBox.shrink(),
        );
      },
      home: Scaffold(body: child),
    ),
  );
}

List<String> _collectRenderedTextAndSemantics(WidgetTester tester) {
  final List<String> results = <String>[];
  for (final Element el in find.byType(Text).evaluate()) {
    final Text widget = el.widget as Text;
    if (widget.data != null && widget.data!.isNotEmpty) {
      results.add(widget.data!);
    }
  }
  for (final Element el in find.byType(Semantics).evaluate()) {
    final Semantics sem = el.widget as Semantics;
    final String? label = sem.properties.label;
    if (label != null && label.isNotEmpty) {
      results.add(label);
    }
  }
  return results;
}

FinanceOrderDetailDto _buildSampleOrder({
  required int orderId,
  required String title,
  required int type,
  required int status,
  required String counterpartyName,
  required String pendingAmount,
}) {
  return FinanceOrderDetailDto.fromJson(<String, Object?>{
    'orderId': orderId,
    'bookId': 100,
    'title': title,
    'type': type,
    'status': status,
    'counterpartyName': counterpartyName,
    'currencyCode': 'CNY',
    'version': 1,
    'reconciliationStatus': 'READY',
    'settlementState': status == 1000 ? 'SETTLED' : 'PARTIAL',
    'pendingEntryCount': 1,
    'overdue': false,
    'canEdit': true,
    'canDelete': false,
    'canClose': true,
    'canReopen': false,
    'issuedAmount': '1200.00',
    'settledAmount': '200.00',
    'pendingAmount': pendingAmount,
    'allowedEntryActions': const <String>['ADVANCE', 'REIMBURSE'],
  });
}

void main() {
  group('UI-P6B Gate #29: 六大纵深域 Apple HIG 产品化收官与全仓零黑框/零黑话门禁', () {
    test(
      '1. 全仓静态架构红线：13 个 lib/features/* 零横向依赖、0 处 OutlineInputBorder(、0 处 ignore/野生色/豆腐块与残余黑话清零',
      () {
        final Directory featuresDir = Directory('lib/features');
        expect(featuresDir.existsSync(), isTrue);

        final List<Directory> featureModules = featuresDir
            .listSync()
            .whereType<Directory>()
            .toList()
          ..sort((Directory a, Directory b) => a.path.compareTo(b.path));
        expect(featureModules.length, equals(13));

        const String outlineToken = 'OutlineInput' 'Border(';
        const String ignoreToken = '//' ' ignore:';
        const String rawIconToken = 'IconData' '(0x';
        final RegExp tofuTriangles = RegExp(
          r'[\u25be\u2304\u25bc\u25b8\u25b4\u25c0\u25b6\u25bd\u25b3]',
        );

        for (final Directory mod in featureModules) {
          final String modName = mod.uri.pathSegments
              .where((String s) => s.isNotEmpty)
              .last;
          for (final File file
              in mod.listSync(recursive: true).whereType<File>()) {
            if (!file.path.endsWith('.dart')) {
              continue;
            }
            final String content = file.readAsStringSync();
            expect(
              content.contains(outlineToken),
              isFalse,
              reason: 'features/$modName 仍残留深色框线输入边框: ${file.path}',
            );
            final Iterable<RegExpMatch> imports = RegExp(
              r"import\s+'package:fortuneboot/features/([a-z0-9_]+)/",
            ).allMatches(content);
            for (final RegExpMatch m in imports) {
              final String targetFeature = m.group(1) ?? '';
              expect(
                targetFeature,
                equals(modName),
                reason: 'L2 横向依赖越界: ${file.path} -> features/$targetFeature',
              );
            }
          }
        }

        const List<String> purgedJargonAndLegacyKeys = <String>[
          '借出债权单',
          '借入债务单',
          '费用报销单',
          '预立项草稿',
          '停机恢复补偿策略',
          '仅补偿最近N次',
          '节点握手诊断',
          '头像资源 : ',
          '头像资源：',
          'view_5_2_apply_export_date_range_chip',
          'heatmap_month_chip_',
          'heatmap_accessible_day_grid',
        ];

        for (final File file
            in Directory('lib').listSync(recursive: true).whereType<File>()) {
          if (!file.path.endsWith('.dart')) {
            continue;
          }
          final String src = file.readAsStringSync();
          expect(src.contains(ignoreToken), isFalse, reason: file.path);
          final String codeWithoutComments = src
              .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
              .replaceAll(RegExp(r'//.*$', multiLine: true), '');
          expect(
            RegExp(r'\bColors\.').hasMatch(codeWithoutComments),
            isFalse,
            reason: file.path,
          );
          expect(
            codeWithoutComments.contains(rawIconToken),
            isFalse,
            reason: file.path,
          );
          expect(
            tofuTriangles.hasMatch(codeWithoutComments),
            isFalse,
            reason: file.path,
          );
          final bool isServerWireDescTranslationTable = file.path.endsWith(
            'domain_shared/orders/finance_order_v2_contracts.dart',
          );
          if (!isServerWireDescTranslationTable) {
            for (final String banned in purgedJargonAndLegacyKeys) {
              expect(
                codeWithoutComments.contains(banned),
                isFalse,
                reason: '发现未清零生硬黑话或冗余药丸矩阵残留 [$banned] 于 ${file.path}',
              );
            }
          }
        }

        final RegExp realIgnoreLine = RegExp(
          r'^\s*//\s*ignore(?:_for_file)?:',
          multiLine: true,
        );
        for (final File file
            in Directory('test').listSync(recursive: true).whereType<File>()) {
          if (!file.path.endsWith('.dart')) {
            continue;
          }
          final String src = file.readAsStringSync();
          expect(realIgnoreLine.hasMatch(src), isFalse, reason: file.path);
        }
      },
    );

    testWidgets(
      '2. 规格 1 真实挂载 (390x844)：砍掉 10 连状态药丸墙、首屏直接露出 >= 3 张单据白卡、⋯ 更多菜单/筛选 Sheet/新建模态 Sheet 与返回手势优先关 Sheet',
      (WidgetTester tester) async {
        expect(FinanceOrderType.reimbursement.labelZh, equals('报销'));
        expect(FinanceOrderType.reimbursement.shortBadgeZh, equals('报销'));
        expect(FinanceOrderType.loanOut.labelZh, equals('借出（别人欠我）'));
        expect(FinanceOrderType.loanOut.shortBadgeZh, equals('借出'));
        expect(FinanceOrderType.loanIn.labelZh, equals('借入（我欠别人）'));
        expect(FinanceOrderType.loanIn.shortBadgeZh, equals('借入'));

        final ActiveScopeCubit scopeCubit = ActiveScopeCubit();
        final AmountMaskCubit maskCubit = AmountMaskCubit();
        scopeCubit.establishAuthenticatedSession(
          serverId: 'https://127.0.0.1:8443',
          userId: 1,
          username: 'owner',
          roleKey: 'admin',
          groupId: 1,
          groupRole: GroupRole.owner,
          bookId: 100,
        );

        final FinanceOrdersCubit ordersCubit = FinanceOrdersCubit(
          apiService: const FinanceOrdersApiService(
            apiClientProvider: _nullApiClient,
          ),
          activeScopeCubit: scopeCubit,
        );
        addTearDown(() async {
          await ordersCubit.close();
          await scopeCubit.close();
          await maskCubit.close();
        });

        ordersCubit.emit(
          FinanceOrdersState(
            bookId: 100,
              groupRole: GroupRole.owner,
            orders: <FinanceOrderDetailDto>[
              _buildSampleOrder(
                orderId: 501,
                title: '12月杭州差旅报销',
                type: 1,
                status: 200,
                counterpartyName: '财务中心',
                pendingAmount: '680.00',
              ),
              _buildSampleOrder(
                orderId: 502,
                title: '借给阿杰周转',
                type: 2,
                status: 200,
                counterpartyName: '阿杰',
                pendingAmount: '1000.00',
              ),
              _buildSampleOrder(
                orderId: 503,
                title: '工作室设备垫资',
                type: 3,
                status: 200,
                counterpartyName: '供应商A',
                pendingAmount: '450.00',
              ),
              _buildSampleOrder(
                orderId: 504,
                title: '跨年团建预算草稿',
                type: 1,
                status: 100,
                counterpartyName: '行政组',
                pendingAmount: '0.00',
              ),
            ],
            totalOrders: 4,
          ),
        );

        const Rect viewport = Rect.fromLTWH(0.0, 0.0, 390.0, 844.0);
        tester.view.physicalSize = viewport.size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          _wrapHigGateStage(
            activeScopeCubit: scopeCubit,
            amountMaskCubit: maskCubit,
            financeOrdersCubit: ordersCubit,
            child: const FinanceOrdersScreen(autoLoadOnMount: false),
          ),
        );
        await tester.pumpAndSettle();

        // 首屏几何断言：无需滚动，390x844 首屏必须直接清晰露出至少 3 张业务单据白卡！
        int visibleOrderCardsCount = 0;
        for (final int id in const <int>[501, 502, 503, 504]) {
          final Finder cardFinder = find.byKey(
            ValueKey<String>('finance_order_item_$id'),
          );
          if (cardFinder.evaluate().isNotEmpty) {
            final Rect cardRect = tester.getRect(cardFinder);
            final Rect clipped = cardRect.intersect(viewport);
            if (clipped.width >= 200.0 && clipped.height >= 40.0) {
              visibleOrderCardsCount++;
            }
          }
        }
        expect(
          visibleOrderCardsCount,
          greaterThanOrEqualTo(3),
          reason: '390x844 首屏露出单据卡不足 3 张（实际 $visibleOrderCardsCount 张）',
        );

        // 顶栏 ⋯ 更多菜单收拢「待核对单据台」与「导出核对明细 (CSV)」
        await tester.tap(
          find.byKey(const ValueKey<String>('finance_orders_top_more_menu_btn')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey<String>('finance_orders_open_recon_workbench_btn'),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('finance_orders_export_csv_btn')),
          findsOneWidget,
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        // 筛选漏斗弹出底部筛选 Sheet 并支持系统返回手势优先关闭
        await tester.tap(
          find.byKey(const ValueKey<String>('finance_orders_filter_funnel_btn')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey<String>('finance_orders_filter_modal_sheet'),
          ),
          findsOneWidget,
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey<String>('finance_orders_filter_modal_sheet'),
          ),
          findsNothing,
        );

        // 点击顶栏 + 弹出果味新建单据模态 Sheet，且系统返回手势通过 PopScope 优先关闭 Sheet
        await tester.tap(
          find.byKey(const ValueKey<String>('finance_orders_create_btn')),
        );
        await tester.pumpAndSettle();
        expect(ordersCubit.state.isOrderFormSheetOpen, isTrue);
        expect(
          find.byKey(const ValueKey<String>('finance_order_create_panel')),
          findsOneWidget,
        );
        expect(find.byType(HigVibrancySheetHeader), findsOneWidget);
        expect(find.byType(HigCupertinoTextFieldRow), findsWidgets);

        final NavigatorState nav = tester.state<NavigatorState>(
          find.byType(Navigator),
        );
        await nav.maybePop();
        await tester.pumpAndSettle();
        expect(ordersCubit.state.isOrderFormSheetOpen, isFalse);
        expect(find.byType(FinanceOrdersScreen), findsOneWidget);
      },
    );

    testWidgets(
      '3. 规格 2 真实挂载：砍掉 12月+31日药丸矩阵、月历窄格金额紧凑单行防劈裂、排行维度分段、双环图表头与统计口径 ⓘ 温和说明',
      (WidgetTester tester) async {
        expect(
          StatsInsightsScreen.formatCompactCalendarCellAmount(
            DecimalMoney.parse('26500.00'),
            isIncome: true,
            hideAmounts: false,
          ),
          equals('+2.65万'),
        );
        expect(
          StatsInsightsScreen.formatCompactCalendarCellAmount(
            DecimalMoney.parse('12000'),
            isIncome: false,
            hideAmounts: false,
          ),
          equals('−1.2万'),
        );
        expect(
          StatsInsightsScreen.formatCompactCalendarCellAmount(
            DecimalMoney.parse('3500.00'),
            isIncome: true,
            hideAmounts: false,
          ),
          equals('+3500'),
        );
        expect(
          StatsInsightsScreen.formatCompactCalendarCellAmount(
            DecimalMoney.parse('26500.00'),
            isIncome: true,
            hideAmounts: true,
          ),
          equals('••••'),
        );

        final FortuneSemanticTheme themeTokens = buildFortuneThemeData(
          brightness: Brightness.light,
        ).extension<FortuneSemanticTheme>()!;
        final PanoramicAnnualHeatmapStrip heatmapWidget =
            PanoramicAnnualHeatmapStrip(
          gridSpec: AnnualIsoHeatmapGridSpec.build(year: 2026),
          activeSemanticCard: themeTokens.focusBlue,
        );
        final String? tappedIso = heatmapWidget.resolveTappedIsoDate(
          localPosition: const Offset(20.0, 20.0),
          outerBoxSize: const Size(340.0, 112.0),
        );
        expect(tappedIso, isNotNull);
        expect(tappedIso!.startsWith('2026-'), isTrue);

        final ActiveScopeCubit scopeCubit = ActiveScopeCubit();
        final AmountMaskCubit maskCubit = AmountMaskCubit();
        scopeCubit.establishAuthenticatedSession(
          serverId: 'https://127.0.0.1:8443',
          userId: 1,
          username: 'owner',
          roleKey: 'admin',
          groupId: 1,
          groupRole: GroupRole.owner,
          bookId: 100,
        );

        final StatsInsightsCubit statsCubit = StatsInsightsCubit(
          apiService: const StatsInsightsApiService(
            apiClientProvider: _nullApiClient,
          ),
          activeScopeCubit: scopeCubit,
          autoLoadOnInit: false,
        );
        addTearDown(() async {
          await statsCubit.close();
          await scopeCubit.close();
          await maskCubit.close();
        });

        tester.view.physicalSize = const Size(390.0, 844.0);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // 挂载 View 6.1 日历与热力页：断言 0 处 12月/31日药丸矩阵，且窄格金额 maxLines==1 紧凑不劈裂
        statsCubit.emit(
          StatsInsightsState(
            activeTab: InsightsSubViewTab.calendarAndHeatmap,
            calendarPhase: ModuleLoadPhase.ready,
            monthlyGridSpec: MonthlyCalendarGridSpec.build(
              year: 2026,
              month: 12,
              dayMetricsByIsoDate: <
                String,
                ({
                  DecimalMoney income,
                  DecimalMoney expense,
                  int incomeCount,
                  int expenseCount,
                })
              >{
                '2026-12-05': (
                  income: DecimalMoney.parse('26500.00'),
                  expense: DecimalMoney.zero,
                  incomeCount: 1,
                  expenseCount: 0,
                ),
                '2026-12-06': (
                  income: DecimalMoney.parse('3500.00'),
                  expense: DecimalMoney.zero,
                  incomeCount: 1,
                  expenseCount: 0,
                ),
                '2026-12-07': (
                  income: DecimalMoney.zero,
                  expense: DecimalMoney.parse('12000.00'),
                  incomeCount: 0,
                  expenseCount: 1,
                ),
              },
            ),
            calendarData: IncomeExpenseCalendarDto(
              granularity: 1,
              startDate: '2026-12-01',
              endDate: '2026-12-31',
              items: <IncomeExpenseCalendarItemDto>[
                IncomeExpenseCalendarItemDto(
                  period: '2026-12-05',
                  income: DecimalMoney.parse('26500.00'),
                  incomeCount: 1,
                ),
                IncomeExpenseCalendarItemDto(
                  period: '2026-12-06',
                  income: DecimalMoney.parse('3500.00'),
                  incomeCount: 1,
                ),
                IncomeExpenseCalendarItemDto(
                  period: '2026-12-07',
                  expense: DecimalMoney.parse('12000.00'),
                  expenseCount: 1,
                ),
              ],
            ),
          ),
        );

        await tester.pumpWidget(
          _wrapHigGateStage(
            activeScopeCubit: scopeCubit,
            amountMaskCubit: maskCubit,
            child: StatsInsightsScreen(cubit: statsCubit),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('heatmap_accessible_day_grid')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('heatmap_month_chip_1')),
          findsNothing,
        );
        expect(find.text('+2.65万'), findsOneWidget);
        expect(find.text('−1.2万'), findsOneWidget);
        expect(find.text('+3500'), findsOneWidget);
        final Text compactCellText = tester.widget<Text>(find.text('+2.65万'));
        expect(compactCellText.maxLines, equals(1));

        // 切到主舞台 9 卡看板：核验构成排行单维度切换条与顶栏 ⓘ 说明入口
        statsCubit.emit(
          statsCubit.state.copyWith(
            activeTab: InsightsSubViewTab.mainStage,
            overviewPhase: ModuleLoadPhase.ready,
            deepInsightsPhase: ModuleLoadPhase.ready,
            assetsPhase: ModuleLoadPhase.ready,
            accountTrendPhase: ModuleLoadPhase.ready,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey<String>('insights_preview_dim_segmented_bar'),
          ),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.info_outline_rounded), findsWidgets);

        // 切到深度报表页：核验资产负债双环图小标题与下方明细列头
        statsCubit.emit(
          statsCubit.state.copyWith(
            activeTab: InsightsSubViewTab.deepReports,
            deepInsightsPhase: ModuleLoadPhase.ready,
            assetsPhase: ModuleLoadPhase.ready,
            accountTrendPhase: ModuleLoadPhase.ready,
            assetsByAccountType: <AccountTypeAssetsItemDto>[
              AccountTypeAssetsItemDto(
                accountType: 1,
                accountTypeName: '活期账户',
                assets: DecimalMoney.parse('50000.00'),
                liabilities: DecimalMoney.zero,
                accountCount: 2,
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        await tester.drag(
          find.byKey(const ValueKey<String>('stats_insights_scroll_root')),
          const Offset(0.0, -520.0),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('insights_assets_donut_heading')),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('insights_liabilities_donut_heading'),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('insights_assets_breakdown_header_row'),
          ),
          findsOneWidget,
        );

        // 挂载 #16 IncludePolicyModal 核验温和引导框
        await tester.pumpWidget(
          _wrapHigGateStage(
            activeScopeCubit: scopeCubit,
            amountMaskCubit: maskCubit,
            child: const IncludePolicyModal(
              payload: IncludePolicyModalPayload(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey<String>('include_policy_gentle_guidance_box'),
          ),
          findsOneWidget,
        );
        expect(find.textContaining('计入统计'), findsWidgets);
      },
    );

    testWidgets(
      '4. 规格 3 & 5 真实挂载：归物与周期记账独立底部模态 Sheet 弹出、HigCupertinoSwitch 滑动生效、PopScope 返回优先关 Sheet 与日志/资料人话契约',
      (WidgetTester tester) async {
        expect(GoodsKeeperStatusEnum.active.labelZh, equals('使用中'));
        expect(GoodsKeeperStatusEnum.retired.labelZh, equals('已闲置'));

        expect(
          RecurringBillsScreen.resolveTimezoneMismatchGentleHint(
            'Asia/Shanghai',
            localOffsetOverride: const Duration(hours: 8),
          ),
          isNull,
        );
        final String? tzHint =
            RecurringBillsScreen.resolveTimezoneMismatchGentleHint(
          'Asia/Shanghai',
          localOffsetOverride: const Duration(hours: -8),
        );
        expect(tzHint, isNotNull);
        expect(tzHint!.contains('UTC+8'), isTrue);

        expect(
          LoginLogDto.formatFriendlyDeviceSummary('Unknown', 'Unknown'),
          equals('当前移动设备'),
        );
        expect(
          LoginLogDto.formatFriendlyDeviceSummary('iOS 18', 'Safari'),
          equals('iOS 18 · Safari'),
        );
        final String zhAction =
            OperationLogDto.inferChineseBusinessActionFromRoute(
          method: 'POST',
          url: '/fortune/bill/add',
        );
        expect(zhAction.isNotEmpty, isTrue);
        expect(zhAction.contains('/fortune/'), isFalse);

        final ActiveScopeCubit scopeCubit = ActiveScopeCubit();
        final AmountMaskCubit maskCubit = AmountMaskCubit();
        scopeCubit.establishAuthenticatedSession(
          serverId: 'https://127.0.0.1:8443',
          userId: 1,
          username: 'owner',
          roleKey: 'admin',
          groupId: 1,
          groupRole: GroupRole.owner,
          bookId: 100,
        );

        final GoodsKeeperCubit goodsCubit = GoodsKeeperCubit(
          apiService: GoodsKeeperApiService(apiClientProvider: _nullApiClient),
          activeScopeCubit: scopeCubit,
        );
        final RecurringBillsCubit recurringCubit = RecurringBillsCubit(
          apiService: RecurringBillsApiService(
            apiClientProvider: _nullApiClient,
          ),
          activeScopeCubit: scopeCubit,
        );
        addTearDown(() async {
          await goodsCubit.close();
          await recurringCubit.close();
          await scopeCubit.close();
          await maskCubit.close();
        });

        tester.view.physicalSize = const Size(390.0, 844.0);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // (A) 归物管理：初始列表绝不在半腰平铺表单；点 + 弹出独立底部模态 Sheet，HigCupertinoSwitch 与 PopScope 生效
        goodsCubit.emit(
          GoodsKeeperState(
            items: <FortuneGoodsKeeperVo>[
              FortuneGoodsKeeperVo.fromJson(const <String, Object?>{
                'goodsKeeperId': 801,
                'bookId': 100,
                'goodsName': 'MacBook Pro 14',
                'price': '14999.00',
                'purchaseDate': '2026-01-10',
                'status': 1,
                'useByTimes': true,
                'usageNum': 42,
              }),
            ],
            totalCount: 1,
          ),
        );
        await tester.pumpWidget(
          _wrapHigGateStage(
            activeScopeCubit: scopeCubit,
            amountMaskCubit: maskCubit,
            child: GoodsKeeperScreen(cubit: goodsCubit),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('goods_keeper_form_card')),
          findsNothing,
        );

        goodsCubit.openCreateForm();
        await tester.pumpAndSettle();
        expect(goodsCubit.state.form.isOpen, isTrue);
        expect(
          find.byKey(const ValueKey<String>('goods_keeper_form_card')),
          findsOneWidget,
        );
        expect(find.byType(HigVibrancySheetHeader), findsOneWidget);
        expect(find.text('添加物品'), findsWidgets);

        final Finder useByTimesSwitch = find.byKey(
          const ValueKey<String>('goods_form_use_by_times_toggle'),
        );
        await tester.ensureVisible(useByTimesSwitch);
        await tester.pumpAndSettle();
        expect(goodsCubit.state.form.useByTimes, isFalse);
        await tester.tap(useByTimesSwitch);
        await tester.pumpAndSettle();
        expect(goodsCubit.state.form.useByTimes, isTrue);

        await tester
            .state<NavigatorState>(find.byType(Navigator))
            .maybePop();
        await tester.pumpAndSettle();
        expect(goodsCubit.state.form.isOpen, isFalse);

        // (B) 周期自动记账：点 + 弹出独立底部模态 Sheet，HigCupertinoSwitch、折叠「高级设置 -> 离线漏记自动补录」与 PopScope 生效
        recurringCubit.emit(
          RecurringBillsState(
            rules: <FortuneRecurringBillRuleVo>[
              FortuneRecurringBillRuleVo.fromJson(const <String, Object?>{
                'ruleId': 701,
                'bookId': 100,
                'ruleName': '每月房租扣款',
                'cronExpression': '0 0 9 1 * ?',
                'enable': true,
                'recoveryStrategy': 2,
                'maxRecoveryCount': 3,
              }),
            ],
            totalRulesCount: 1,
          ),
        );

        await tester.pumpWidget(
          _wrapHigGateStage(
            activeScopeCubit: scopeCubit,
            amountMaskCubit: maskCubit,
            child: RecurringBillsScreen(cubit: recurringCubit),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('recurring_wizard_card')),
          findsNothing,
        );

        recurringCubit.openCreateRuleWizard();
        await tester.pumpAndSettle();
        expect(recurringCubit.state.form.isOpen, isTrue);
        expect(
          find.byKey(const ValueKey<String>('recurring_wizard_card')),
          findsOneWidget,
        );
        expect(find.byType(HigVibrancySheetHeader), findsOneWidget);
        expect(find.byType(HigCupertinoSwitch), findsWidgets);

        final Finder enableSwitch = find.byKey(
          const ValueKey<String>('recurring_form_enable_toggle'),
        );
        await tester.ensureVisible(enableSwitch);
        await tester.pumpAndSettle();
        expect(recurringCubit.state.form.enable, isTrue);
        await tester.tap(enableSwitch);
        await tester.pumpAndSettle();
        expect(recurringCubit.state.form.enable, isFalse);

        final Finder advToggle = find.byKey(
          const ValueKey<String>('recurring_advanced_settings_toggle_row'),
        );
        await tester.ensureVisible(advToggle);
        await tester.pumpAndSettle();
        await tester.tap(advToggle);
        await tester.pumpAndSettle();
        expect(find.text('离线漏记自动补录'), findsOneWidget);
        expect(find.text('自动补录最近漏记'), findsWidgets);

        await tester
            .state<NavigatorState>(find.byType(Navigator))
            .maybePop();
        await tester.pumpAndSettle();
        expect(recurringCubit.state.form.isOpen, isFalse);
      },
    );

    testWidgets(
      '5. 规格 4 真实挂载：全球汇率中心自动锚定活跃账本本位币 CNY、首屏置顶常用中文币种、中英文搜索、hideAmounts 零泄漏与 360x780 @ 3.0x 零溢出',
      (WidgetTester tester) async {
        final SemanticsHandle semanticsHandle = tester.ensureSemantics();
        final ActiveScopeCubit scopeCubit = ActiveScopeCubit();
        final AmountMaskCubit maskCubit = AmountMaskCubit();

        scopeCubit.establishAuthenticatedSession(
          serverId: 'https://127.0.0.1:8443',
          userId: 1,
          username: 'admin',
          roleKey: 'admin',
          permissions: const <String>{'*:*:*'},
          groupId: 1,
          bookId: 100,
        );

        final CurrenciesCubit fxCubit = CurrenciesCubit(
          apiService: const CurrenciesApiService(apiClientProvider: _nullApiClient),
          activeScopeCubit: scopeCubit,
        );
        addTearDown(() async {
          await fxCubit.close();
          await scopeCubit.close();
          await maskCubit.close();
        });

        expect(fxCubit.state.baseCurrency, equals('CNY'));
        expect(
          FbCurrencyDisplayHelper.formatDisplayLabel(rawCode: 'CNY'),
          equals('CNY · 人民币'),
        );

        fxCubit.emit(
          CurrenciesCenterState(
            allRates: <FortuneCurrencyVo>[
              FortuneCurrencyVo(
                currencyName: 'AED',
                rate: Decimal.parse('0.5068'),
                    baseCurrency: 'CNY',
              ),
              FortuneCurrencyVo(
                currencyName: 'AFN',
                rate: Decimal.parse('9.6800'),
                    baseCurrency: 'CNY',
              ),
              FortuneCurrencyVo(
                currencyName: 'USD',
                rate: Decimal.parse('0.1383'),
                    baseCurrency: 'CNY',
              ),
              FortuneCurrencyVo(
                currencyName: 'HKD',
                rate: Decimal.parse('1.0765'),
                    baseCurrency: 'CNY',
              ),
              FortuneCurrencyVo(
                currencyName: 'JPY',
                rate: Decimal.parse('21.4500'),
                    baseCurrency: 'CNY',
              ),
              FortuneCurrencyVo(
                currencyName: 'THB',
                rate: Decimal.parse('4.7200'),
                    baseCurrency: 'CNY',
              ),
            ],
          ),
        );

        tester.view.physicalSize = const Size(390.0, 844.0);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          _wrapHigGateStage(
            activeScopeCubit: scopeCubit,
            amountMaskCubit: maskCubit,
            child: CurrenciesCenterView(
              cubit: fxCubit,
              relatedCurrencyCodes: const <String>{'THB'},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('CNY · 人民币'), findsOneWidget);
        expect(find.text('已自动跟随当前账本本位币'), findsOneWidget);

        final Finder pinnedCard = find.byKey(
          const ValueKey<String>('fx_pinned_common_currencies_card'),
        );
        final Finder otherCard = find.byKey(
          const ValueKey<String>('fx_other_global_currencies_card'),
        );
        expect(pinnedCard, findsOneWidget);
        expect(otherCard, findsOneWidget);
        expect(
          tester.getTopLeft(pinnedCard).dy,
          lessThan(tester.getTopLeft(otherCard).dy),
        );

        expect(find.text('1 USD = 7.2307 CNY'), findsOneWidget);
        expect(find.text('反向 1 CNY = 0.1383 USD'), findsOneWidget);
        expect(find.text('账本关联'), findsOneWidget);

        await tester.enterText(find.byType(TextField).first, '日元');
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('fx_forward_eq_JPY')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('fx_forward_eq_AED')),
          findsNothing,
        );

        await tester.enterText(find.byType(TextField).first, '');
        await tester.pumpAndSettle();

        maskCubit.setHideAmounts(true);
        await tester.pumpAndSettle();
        expect(find.text('1 USD = •••• CNY'), findsOneWidget);
        expect(find.text('反向 1 CNY = •••• USD'), findsOneWidget);
        for (final String rendered in _collectRenderedTextAndSemantics(tester)) {
          expect(rendered.contains('7.2307'), isFalse, reason: rendered);
          expect(rendered.contains('0.1383'), isFalse, reason: rendered);
          expect(rendered.contains('21.4500'), isFalse, reason: rendered);
        }

        tester.view.physicalSize = const Size(360.0, 780.0);
        await tester.pumpWidget(
          _wrapHigGateStage(
            activeScopeCubit: scopeCubit,
            amountMaskCubit: maskCubit,
            textScale: 3.0,
            child: CurrenciesCenterView(
              cubit: fxCubit,
              relatedCurrencyCodes: const <String>{'THB'},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        semanticsHandle.dispose();
      },
    );
  });
}

FortuneApiClient? _nullApiClient() => null;

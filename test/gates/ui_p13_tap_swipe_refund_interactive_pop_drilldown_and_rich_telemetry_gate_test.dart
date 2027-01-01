import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/shell/hig_shell_chrome.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/bills/bills.dart';
import 'package:fortuneboot/features/stats_insights/presentation/insights_charts_and_painters.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

class _MockTelemetryTransport implements TelemetryTransport {
  _MockTelemetryTransport(this.handler);

  final Future<int> Function(Uri endpoint, String jsonBody, Duration timeout)
      handler;

  @override
  Future<int> postHeartbeatJson({
    required Uri endpoint,
    required String jsonBody,
    required Duration timeout,
  }) =>
      handler(endpoint, jsonBody, timeout);
}

Widget _wrapHigTestApp({
  required Widget child,
  AmountMaskCubit? maskCubit,
  FortuneBrandTheme brandTheme = FortuneBrandTheme.vibrantCoral,
  FinanceColorMode financeColorMode = FinanceColorMode.modeA,
  Brightness brightness = Brightness.light,
  Locale locale = const Locale('zh', 'CN'),
  double textScale = 1.0,
}) {
  final AmountMaskCubit effectiveMask = maskCubit ?? AmountMaskCubit();
  final ThemeData baseTheme = buildFortuneThemeData(
    brightness: brightness,
    financeColorMode: financeColorMode,
    brandTheme: brandTheme,
  );
  return BlocProvider<AmountMaskCubit>.value(
    value: effectiveMask,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: baseTheme,
      builder: (BuildContext context, Widget? inner) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: inner ?? const SizedBox.shrink(),
        );
      },
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  group('UI-P13 Gate 1: 流水五态正交手势状态机与 v1.9.3 关联退款红字冲销闭环', () {
    testWidgets(
      '直接左滑/右滑 0ms 让出 PageView 切页；单击 240ms 打开详情；单击右滑复制同款；单击左滑弹出关联退款或阻尼提示',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390.0, 844.0));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final TelemetryCounterAccumulator acc = TelemetryCounterAccumulator();
        TelemetryCounterAccumulator.activeInstance = acc;
        addTearDown(() {
          if (TelemetryCounterAccumulator.activeInstance == acc) {
            TelemetryCounterAccumulator.activeInstance = null;
          }
        });

        final FortuneBillDto refundableExpense = FortuneBillDto(
          billId: 9001,
          bookId: 10,
          title: '山姆超市采购',
          billType: BillType.expense.code,
          accountId: 301,
          accountName: '招商信用卡',
          amount: DecimalMoney.parse('120.00'),
          convertedAmount: DecimalMoney.parse('120.00'),
          tradeTime: '2026-12-31 12:30:00',
          refundedAmount: DecimalMoney.parse('20.00'),
          refundableRemainingAmount: DecimalMoney.parse('100.00'),
          refundStatus: 'PARTIAL',
        );
        final FortuneBillDto nonRefundableIncome = FortuneBillDto(
          billId: 9002,
          bookId: 10,
          title: '年终奖金',
          billType: BillType.income.code,
          accountId: 302,
          accountName: '工商储蓄卡',
          amount: DecimalMoney.parse('5000.00'),
          convertedAmount: DecimalMoney.parse('5000.00'),
          tradeTime: '2026-12-31 10:00:00',
        );

        final PageController pageController = PageController(initialPage: 1);
        int singleTapCount = 0;
        int copyTriggerCount = 0;
        int refundTriggerCount = 0;
        int ineligibleHintCount = 0;

        await tester.pumpWidget(
          _wrapHigTestApp(
            child: PageView(
              controller: pageController,
              children: <Widget>[
                const Center(child: Text('TAB_OVERVIEW')),
                ListView(
                  children: <Widget>[
                    FbTapThenSwipeBillRow(
                      key: const ValueKey<String>('test_row_expense'),
                      bill: refundableExpense,
                      onSingleTap: () => singleTapCount++,
                      onTriggerCopySame: () => copyTriggerCount++,
                      onTriggerRefund: () => refundTriggerCount++,
                      onIneligibleRefundHint: () => ineligibleHintCount++,
                      child: const SizedBox(
                        height: 68.0,
                        child: Center(child: Text('山姆超市采购')),
                      ),
                    ),
                    FbTapThenSwipeBillRow(
                      key: const ValueKey<String>('test_row_income'),
                      bill: nonRefundableIncome,
                      onSingleTap: () => singleTapCount++,
                      onTriggerCopySame: () => copyTriggerCount++,
                      onTriggerRefund: () => refundTriggerCount++,
                      onIneligibleRefundHint: () => ineligibleHintCount++,
                      child: const SizedBox(
                        height: 68.0,
                        child: Center(child: Text('年终奖金')),
                      ),
                    ),
                  ],
                ),
                const Center(child: Text('TAB_ASSETS')),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 行为 ①：直接左滑 -> 行组件 0ms 放弃水平竞技场，父级 PageView 无延迟切至右侧资产页 (page 2)
        await tester.drag(
          find.byKey(const ValueKey<String>('test_row_expense')),
          const Offset(-260.0, 0.0),
        );
        await tester.pumpAndSettle();
        expect(pageController.page, closeTo(2.0, 0.01));
        expect(refundTriggerCount, equals(0));

        pageController.jumpToPage(1);
        await tester.pumpAndSettle();

        // 行为 ②：直接右滑 -> 行组件 0ms 放弃水平竞技场，父级 PageView 无延迟切至左侧总览页 (page 0)
        await tester.drag(
          find.byKey(const ValueKey<String>('test_row_expense')),
          const Offset(260.0, 0.0),
        );
        await tester.pumpAndSettle();
        expect(pageController.page, closeTo(0.0, 0.01));
        expect(copyTriggerCount, equals(0));

        pageController.jumpToPage(1);
        await tester.pumpAndSettle();

        // 行为 ③：单击 -> 240ms 观察窗到期立即打开详情 Sheet
        await tester.tap(find.byKey(const ValueKey<String>('test_row_expense')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(singleTapCount, equals(0));
        await tester.pump(const Duration(milliseconds: 160));
        expect(singleTapCount, equals(1));

        // 行为 ④：单击后 240ms 内第二次按住右滑 >= 56pt -> 锁止父级 PageView 并触发「复制同款」
        await tester.tap(find.byKey(const ValueKey<String>('test_row_expense')));
        await tester.pump(const Duration(milliseconds: 60));
        await tester.drag(
          find.byKey(const ValueKey<String>('test_row_expense')),
          const Offset(92.0, 0.0),
        );
        await tester.pumpAndSettle();
        expect(pageController.page, closeTo(1.0, 0.01));
        expect(copyTriggerCount, equals(1));
        expect(singleTapCount, equals(1));
        expect(
          acc.countFor(TelemetryEventKeys.gestureTapSwipeCopy),
          equals(1),
        );

        // 行为 ⑤(a)：可退支出单单击后 240ms 内第二次按住左滑 <= -56pt -> 触发「记退款」
        await tester.tap(find.byKey(const ValueKey<String>('test_row_expense')));
        await tester.pump(const Duration(milliseconds: 60));
        await tester.drag(
          find.byKey(const ValueKey<String>('test_row_expense')),
          const Offset(-92.0, 0.0),
        );
        await tester.pumpAndSettle();
        expect(pageController.page, closeTo(1.0, 0.01));
        expect(refundTriggerCount, equals(1));
        expect(
          acc.countFor(TelemetryEventKeys.gestureTapSwipeRefund),
          equals(1),
        );

        // 行为 ⑤(b)：收入单单击左滑 -> 橡皮筋阻尼回弹并给出「仅未全额退完的支出账单支持关联退款」提示
        await tester.tap(find.byKey(const ValueKey<String>('test_row_income')));
        await tester.pump(const Duration(milliseconds: 60));
        await tester.drag(
          find.byKey(const ValueKey<String>('test_row_income')),
          const Offset(-92.0, 0.0),
        );
        await tester.pumpAndSettle();
        expect(refundTriggerCount, equals(1));
        expect(ineligibleHintCount, equals(1));
      },
    );

    testWidgets(
      'FbBillRefundModalSheet 校验额度、切换退回账户提交 POST /fortune/bill/refund 载荷，兼容 <1.9.3 升级提示与退款单 +¥x 正向会计展示',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390.0, 960.0));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        expect(BillType.refund.code, equals(13));
        expect(BillType.refund.capability.labelZh, equals('退款'));
        expect(
          BillTypeCapability.publicCreatableCapabilities.length,
          equals(4),
        );

        final FortuneBillDto refundBill = FortuneBillDto(
          billId: 9013,
          bookId: 10,
          title: '退款 · 山姆超市采购',
          billType: BillType.refund.code,
          accountId: 305,
          accountName: '支付宝零钱',
          amount: DecimalMoney.parse('66.50'),
          convertedAmount: DecimalMoney.parse('66.50'),
          tradeTime: '2026-12-31 15:00:00',
          refundOfBillId: 9001,
          refundOfBillTitle: '山姆超市采购',
        );
        final SignedBillAccountingDisplay disp =
            refundBill.resolveAccountingDisplay();
        expect(disp.flowDirection, equals(AccountingFlowDirection.inflow));
        expect(disp.forcePlusSign, isTrue);
        expect(disp.signedDisplayMoney, equals(DecimalMoney.parse('66.50')));

        final FortuneBillDto origExpense = FortuneBillDto(
          billId: 9001,
          bookId: 10,
          title: '山姆超市采购',
          billType: BillType.expense.code,
          accountId: 301,
          accountName: '招商信用卡',
          amount: DecimalMoney.parse('120.00'),
          convertedAmount: DecimalMoney.parse('120.00'),
          tradeTime: '2026-12-31 12:30:00',
          payeeId: 77,
          categoryAmountPair: <BillCategoryAmountDto>[
            BillCategoryAmountDto(
              categoryId: 501,
              categoryName: '餐饮美食',
              amount: DecimalMoney.parse('120.00'),
            ),
          ],
          tagList: const <BillTagItemDto>[
            BillTagItemDto(tagId: 601, tagName: '家庭刚需'),
          ],
          refundedAmount: DecimalMoney.parse('20.00'),
          refundableRemainingAmount: DecimalMoney.parse('100.00'),
          refundStatus: 'PARTIAL',
        );

        BillRefundCreateCommand? submittedCmd;
        bool simulateLegacy404 = true;

        await tester.pumpWidget(
          _wrapHigTestApp(
            child: FbBillRefundModalSheet(
              sourceExpenseBill: origExpense,
              currencyPrefix: '¥',
              initialTradeTime: '2026-12-31 16:00:00',
              availableAccounts: <EnabledAccountOptionDto>[
                EnabledAccountOptionDto(
                  accountId: 301,
                  groupId: 1,
                  accountName: '招商信用卡',
                  accountType: AccountTypeEnum.credit,
                ),
                EnabledAccountOptionDto(
                  accountId: 305,
                  groupId: 1,
                  accountName: '支付宝零钱',
                  accountType: AccountTypeEnum.current,
                ),
              ],
              onSubmitRefund: (BillRefundCreateCommand cmd) async {
                if (simulateLegacy404) {
                  throw const FortuneBusinessException(
                    bizCode: 404,
                    message:
                        '当前服务端版本低于 v1.9.3，请将服务端升级至 v1.9.3+ 以启用关联退款冲销',
                  );
                }
                submittedCmd = cmd;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 超额校验 (> 100.00)
        await tester.enterText(
          find.byKey(const ValueKey<String>('bill_refund_amount_input')),
          '150.00',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('bill_refund_submit_btn')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('bill_refund_error_banner')),
          findsOneWidget,
        );

        // 一键「全额退回」胶囊回填 100.00，并改选退回账户至「支付宝零钱」(305)
        await tester.tap(
          find.byKey(const ValueKey<String>('bill_refund_fill_full_btn')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('bill_refund_account_option_305')),
        );
        await tester.pumpAndSettle();

        // 旧服务端 < v1.9.3 / 404 友好提示
        await tester.tap(
          find.byKey(const ValueKey<String>('bill_refund_submit_btn')),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('v1.9.3'), findsOneWidget);

        // 现代服务端 v1.9.3+ 成功提交并核验完整 JSON 载荷
        simulateLegacy404 = false;
        await tester.tap(
          find.byKey(const ValueKey<String>('bill_refund_submit_btn')),
        );
        await tester.pumpAndSettle();
        expect(submittedCmd, isNotNull);
        final Map<String, Object?> wire = submittedCmd!.toJson();
        expect(wire['bookId'], equals(10));
        expect(wire['refundOfBillId'], equals(9001));
        expect(wire['accountId'], equals(305));
        expect(wire['amount'], equals('100.00'));
        expect(wire['convertedAmount'], equals('100.00'));
        expect(wire['categoryId'], equals(501));
        expect(wire['tagIds'], equals(<int>[601]));
        expect(wire['payeeId'], equals(77));
        expect('${wire['requestId']}'.length, greaterThanOrEqualTo(36));
      },
    );
  });

  group('UI-P13 Gate 2 & Gate 3: 设置中心两行紧凑账号卡 (3.0x 零溢出) 与 1:1 跟手层叠视差返回', () {
    testWidgets(
      'HigSettingsHubModalBody 5 套官方品牌主题 × 360x780 @ 3.0x 大字号零溢出、零冗长前缀',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(360.0, 780.0));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        for (final FortuneBrandTheme brand in FortuneBrandTheme.values) {
          await tester.pumpWidget(
            _wrapHigTestApp(
              brandTheme: brand,
              textScale: 3.0,
              child: SingleChildScrollView(
                child: HigSettingsHubModalBody(
                  userDisplayName: '当前账号：张弛',
                  roleSummaryLabel: '当前分组角色：管理员（全部权限）',
                  currentServerHostLabel: 'home.fortuneboot.com:46084',
                  activeSessionCount: 3,
                  onTapAccountSwitcher: () {},
                  onOpenGroupsBooks: () {},
                  onOpenDictionaries: () {},
                  onOpenCurrencies: () {},
                  onOpenRecurringBills: () {},
                  onOpenImportExport: () {},
                  onOpenUserProfile: () {},
                  onOpenGlobalPreferences: () {},
                  onOpenPasswordChange: () {},
                  onOpenDiagnosticsAudit: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('张弛'), findsOneWidget);
          expect(find.text('管理员'), findsOneWidget);
          expect(find.text('home.fortuneboot.com:46084'), findsOneWidget);
          expect(find.textContaining('当前账号：'), findsNothing);
          expect(find.textContaining('当前分组角色：'), findsNothing);
          expect(find.textContaining('（全部权限）'), findsNothing);
        }
      },
    );

    testWidgets(
      'HigInteractiveCupertinoPopStack 静止态冻结底层、跟手拖拽 1:1 位移与 -0.28W 视差、过阈值还原来源 Sheet 滚动位置、AppLock 硬阻断',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(400.0, 800.0));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        bool poppedToOrigin = false;
        const double savedSettingsScrollOffset = 216.0;
        bool isAppLocked = false;

        late StateSetter hostSetState;
        await tester.pumpWidget(
          _wrapHigTestApp(
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                hostSetState = setState;
                if (poppedToOrigin) {
                  return Center(
                    child: Text(
                      'RESTORED_SETTINGS_OFFSET_${savedSettingsScrollOffset.toStringAsFixed(0)}',
                    ),
                  );
                }
                return HigInteractiveCupertinoPopStack(
                  enabled: !isAppLocked,
                  onCommitPop: () {
                    setState(() {
                      poppedToOrigin = true;
                    });
                  },
                  underlayerBuilder: (BuildContext ctx) => const ColoredBox(
                    key: ValueKey<String>('origin_settings_underlayer'),
                    color: HigColorTokens.cardPrimaryLight,
                    child: Center(child: Text('SETTINGS_HUB_PREVIEW')),
                  ),
                  child: Column(
                    children: <Widget>[
                      HigPageHeader(
                        largeTitle: '偏好设置',
                        groupName: '家庭账本组',
                        bookName: '日常开销',
                        groupRole: GroupRole.owner,
                        monthStartDay: 1,
                        baseCurrency: 'CNY',
                        hideAmounts: false,
                        avatarInitial: '张',
                        hideBookPill: false,
                        onTapScopePill: () {},
                        onToggleHideAmounts: () {},
                        onTapAvatarSettings: () {},
                        isSecondarySubView: true,
                        subViewBackLabelOverride: '设置',
                        onBackFromSubView: () {},
                      ),
                      const Expanded(
                        child: Center(child: Text('PREFERENCES_BODY')),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 语义化左上角返回文案「设置」且静止态底层 Offstage 零开销（skipOffstage 默认忽略 Offstage 子树）
        expect(find.text('设置'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('origin_settings_underlayer')),
          findsNothing,
        );

        // AppLock 锁定态硬阻断右滑返回
        hostSetState(() => isAppLocked = true);
        await tester.pump();
        await tester.dragFrom(
          const Offset(12.0, 400.0),
          const Offset(240.0, 0.0),
        );
        await tester.pumpAndSettle();
        expect(poppedToOrigin, isFalse);

        // 解锁后从左缘按下右滑 100pt (< 0.35 * 400 = 140pt)：验证帧 0 唤醒底层与中段松手回弹取消
        hostSetState(() => isAppLocked = false);
        await tester.pump();
        final TestGesture cancelGesture =
            await tester.startGesture(const Offset(12.0, 400.0));
        await cancelGesture.moveBy(const Offset(24.0, 0.0));
        await cancelGesture.moveBy(const Offset(80.0, 0.0));
        await tester.pump();
        expect(
          find.byKey(const ValueKey<String>('origin_settings_underlayer')),
          findsOneWidget,
        );
        await cancelGesture.up();
        await tester.pumpAndSettle();
        expect(poppedToOrigin, isFalse);

        // 右滑超过 0.35W (220pt >= 140pt)：平滑滑出并原子还原设置中心与保存的滚动偏移 216
        await tester.dragFrom(
          const Offset(16.0, 400.0),
          const Offset(220.0, 0.0),
        );
        await tester.pumpAndSettle();
        expect(poppedToOrigin, isTrue);
        expect(find.text('RESTORED_SETTINGS_OFFSET_216'), findsOneWidget);
      },
    );
  });

  group('UI-P13 Gate 4: 报表一级聚合 + L1->L2->L3 面包屑下钻、本级直记 100.00% 守恒、红字负净额钳制与隐身零泄露', () {
    testWidgets(
      'L1->L2->L3 聚合守恒、<父名称>（本级直记）补齐、负净额环形图 0 弧度钳制与 AmountMaskCubit 遮蔽',
      (WidgetTester tester) async {
        const List<FilterDictionaryOptionDto> tree =
            <FilterDictionaryOptionDto>[
          FilterDictionaryOptionDto(
            id: 10,
            name: '餐饮美食',
            isLeaf: false,
          ),
          FilterDictionaryOptionDto(
            id: 101,
            name: '外卖',
            parentId: 10,
            depth: 2,
          ),
          FilterDictionaryOptionDto(
            id: 102,
            name: '堂食',
            parentId: 10,
            depth: 2,
            isLeaf: false,
          ),
          FilterDictionaryOptionDto(
            id: 1021,
            name: '火锅',
            parentId: 102,
            depth: 3,
          ),
          FilterDictionaryOptionDto(
            id: 1022,
            name: '粤菜',
            parentId: 102,
            depth: 3,
          ),
          FilterDictionaryOptionDto(
            id: 20,
            name: '数码退款净冲销',
          ),
        ];

        final List<ReportStatRawEntry> raw = <ReportStatRawEntry>[
          ReportStatRawEntry(
            name: '餐饮美食',
            entityId: 10,
            amount: DecimalMoney.parse('580.00'),
          ),
          ReportStatRawEntry(
            name: '外卖',
            entityId: 101,
            amount: DecimalMoney.parse('1200.00'),
          ),
          ReportStatRawEntry(
            name: '火锅',
            entityId: 1021,
            amount: DecimalMoney.parse('900.00'),
          ),
          ReportStatRawEntry(
            name: '粤菜',
            entityId: 1022,
            amount: DecimalMoney.parse('600.00'),
          ),
          ReportStatRawEntry(
            name: '数码退款净冲销',
            entityId: 20,
            amount: DecimalMoney.parse('-80.00'),
          ),
        ];

        final ReportHierarchyLevelProjection l1 =
            ReportHierarchyRollupEngine.project(
          rawEntries: raw,
          treeOptions: tree,
          mode: ReportDrillDisplayMode.hierarchy,
        );
        expect(l1.rows.length, equals(2));
        expect(l1.rows.first.label, equals('餐饮美食'));
        expect(l1.rows.first.amount, equals(DecimalMoney.parse('3280.00')));
        expect(l1.rows.first.activeChildCount, equals(2));
        expect(l1.rows.first.isDrillable, isTrue);
        expect(l1.rows.last.amount, equals(DecimalMoney.parse('-80.00')));
        expect(l1.rows.last.clampedVisualRatio, equals(0.0));

        final ReportHierarchyLevelProjection l2 =
            ReportHierarchyRollupEngine.project(
          rawEntries: raw,
          treeOptions: tree,
          mode: ReportDrillDisplayMode.hierarchy,
          drillPathNodeIds: const <int>[10],
        );
        expect(l2.rows.length, equals(3));
        final DecimalMoney sumL2Amount = l2.rows.fold<DecimalMoney>(
          DecimalMoney.zero,
          (DecimalMoney a, ReportDrillResolvedRow b) => a + b.amount,
        );
        final Decimal sumL2Pct = l2.rows.fold<Decimal>(
          Decimal.zero,
          (Decimal a, ReportDrillResolvedRow b) => a + b.percent,
        );
        expect(sumL2Amount, equals(DecimalMoney.parse('3280.00')));
        expect(sumL2Pct, equals(Decimal.parse('100.00')));
        final ReportDrillResolvedRow selfRow = l2.rows.singleWhere(
          (ReportDrillResolvedRow r) => r.isDirectSelfEntry,
        );
        expect(selfRow.label, equals('餐饮美食（本级直记）'));
        expect(selfRow.penetrateEntityIds, equals(<int>[10]));

        final ReportHierarchyLevelProjection l3 =
            ReportHierarchyRollupEngine.project(
          rawEntries: raw,
          treeOptions: tree,
          mode: ReportDrillDisplayMode.hierarchy,
          drillPathNodeIds: const <int>[10, 102],
        );
        expect(l3.rows.length, equals(2));
        expect(l3.breadcrumbs.length, equals(3));

        final AmountMaskCubit maskCubit =
            AmountMaskCubit(initialHideAmounts: true);
        await tester.pumpWidget(
          _wrapHigTestApp(
            maskCubit: maskCubit,
            child: Column(
              children: <Widget>[
                HigReportDrillBreadcrumbBar(
                  backUpLabel: '上一级',
                  onBackUpTap: () {},
                  items: <HigReportBreadcrumbChipItem>[
                    const HigReportBreadcrumbChipItem(
                      label: '全部一级',
                      onTap: null,
                    ),
                    HigReportBreadcrumbChipItem(
                      label: '餐饮美食',
                      amount: DecimalMoney.parse('3280.00'),
                      showAmount: true,
                      isCurrent: true,
                      onTap: null,
                    ),
                  ],
                ),
                const InsightsDonutChart(
                  title: '支出分类',
                  slices: <DonutSliceSpec>[
                    DonutSliceSpec(
                      label: '餐饮美食',
                      rawRatio: 1.0,
                      color: HigColorTokens.focusBlueLight,
                    ),
                    DonutSliceSpec(
                      label: '红字冲销负项',
                      rawRatio: -0.25,
                      color: HigColorTokens.emeraldLight,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.textContaining('3,280'), findsNothing);
        expect(find.textContaining('3280'), findsNothing);
      },
    );
  });

  group('UI-P13 Gate 5: v2.0.3 封版锁、App Store id6745729066 与零敏感 Telemetry v1.1 (12 traits + 29 counters)', () {
    test(
      'AppReleaseVersion v2.0.3、默认 iOS 商店链接 id6745729066、私有域名零泄露、HTTP 200 原子扣减 / 500 保留与 1 分钟限流',
      () async {
        expect(AppReleaseVersion.name, equals('2.0.4'));
        expect(AppReleaseVersion.build, equals('2027010102'));
        expect(
          AppReleaseManifest.defaultIosAppStoreUrl,
          equals('itms-apps://itunes.apple.com/app/id6745729066'),
        );
        expect(
          AppReleaseManifest.defaultIosAppStoreWebUrl,
          equals('https://apps.apple.com/cn/app/id6745729066'),
        );
        expect(
          TelemetryEventKeys.strictAllowedCounterKeys.length,
          equals(29),
        );
        expect(
          TelemetryTraitsSnapshot.strictAllowedTraitKeys.length,
          equals(12),
        );

        final InMemoryLegacyPreferencesDriver prefs = InMemoryLegacyPreferencesDriver();
        final InMemorySecureVault vault = InMemorySecureVault();
        final AnonymousInstallIdStore installStore =
            AnonymousInstallIdStore(secureVault: vault);
        final TelemetryCounterAccumulator accumulator =
            TelemetryCounterAccumulator(preferencesDriver: prefs);
        await accumulator.hydrateFromStorage();
        await accumulator.increment(TelemetryEventKeys.billCreateRefund, 2);
        await accumulator.increment(TelemetryEventKeys.gestureTapSwipeRefund, 3);
        await accumulator.increment(
          TelemetryEventKeys.featureReportDrilldown,
          4,
        );

        DateTime fakeNow = DateTime.utc(2027, 1, 1, 8);
        int simulatedHttpStatus = 500;
        final List<Map<String, Object?>> capturedBodies =
            <Map<String, Object?>>[];

        final AnonymousTelemetryHeartbeatService service =
            AnonymousTelemetryHeartbeatService(
          installIdStore: installStore,
          counterAccumulator: accumulator,
          operatingSystemOverride: 'ios',
          clock: () => fakeNow,
          traitsProvider: (String normalizedLocale) => TelemetryTraitsSnapshot(
            connectionState: TelemetryTraitsSnapshot.classifyConnectionState(
              hasActiveConnection: true,
              rawServerUrlOrHost:
                  'https://my-family-nas.internal.lan:46084/prod-api',
            ),
            pairingMethod: 'QR_SCAN',
            sessionCountBucket: TelemetryTraitsSnapshot.bucketSessionCount(3),
            brandTheme: 'obsidianGold',
            themeBrightness: 'DARK',
            financeColorMode: 'MODE_B',
            fontScaleBucket: TelemetryTraitsSnapshot.bucketFontScale(3.0),
            appLocale: normalizedLocale,
            appLockMode: 'BIOMETRIC',
            amountMaskDefault: 'ON',
            leftHandedMode: 'ON',
          ),
          transport: _MockTelemetryTransport((
            Uri endpoint,
            String jsonBody,
            Duration timeout,
          ) async {
            capturedBodies.add(
              jsonDecode(jsonBody) as Map<String, Object?>,
            );
            return simulatedHttpStatus;
          }),
        );

        // 1) HTTP 500 失败：本地计数器必须完整保留零丢失
        final TelemetryHeartbeatAttemptResult failRes =
            await service.triggerOnBackgroundPaused();
        expect(
          failRes.status,
          equals(TelemetryHeartbeatOutcomeStatus.swallowedFailure),
        );
        expect(
          accumulator.countFor(TelemetryEventKeys.billCreateRefund),
          equals(2),
        );

        // 2) HTTP 200 成功：核验 0 私有域名泄漏、batchId UUID v4、12 traits、counters 原子扣减清零
        simulatedHttpStatus = 200;
        final TelemetryHeartbeatAttemptResult okRes =
            await service.triggerOnForegroundResumed();
        expect(
          okRes.status,
          equals(TelemetryHeartbeatOutcomeStatus.sentSucceeded),
        );
        expect(capturedBodies.length, equals(2));

        final String rawWire = jsonEncode(capturedBodies.last);
        expect(rawWire.contains('my-family-nas'), isFalse);
        expect(rawWire.contains('46084'), isFalse);

        final Map<String, Object?> sent = capturedBodies.last;
        expect(sent['appVersion'], equals('2.0.4'));
        expect(
          AnonymousInstallIdStore.isValidRfc4122UuidV4('${sent['batchId']}'),
          isTrue,
        );
        final Map<String, Object?> traits =
            sent['traits']! as Map<String, Object?>;
        expect(traits['connection_state'], equals('PRIVATE_SERVER'));
        expect(traits['brand_theme'], equals('obsidianGold'));
        expect(traits['session_count_bucket'], equals('3+'));
        expect(traits['font_scale_bucket'], equals('2.0-3.0x'));

        final Map<String, Object?> counters =
            sent['counters']! as Map<String, Object?>;
        expect(counters['bill_create_refund'], equals(2));
        expect(counters['gesture_tap_swipe_refund'], equals(3));
        expect(counters['feature_report_drilldown'], equals(4));

        expect(
          accumulator.countFor(TelemetryEventKeys.billCreateRefund),
          equals(0),
        );
        expect(accumulator.hasPendingCounters, isFalse);

        // 3) 1 分钟最小节流硬上限：30s 内再次累加触发必须被 minReportInterval (1 min) 拦截
        await accumulator.increment(TelemetryEventKeys.billCreateExpense);
        fakeNow = fakeNow.add(const Duration(seconds: 30));
        final TelemetryHeartbeatAttemptResult throttled =
            await service.triggerOnBackgroundPaused();
        expect(
          throttled.status,
          equals(TelemetryHeartbeatOutcomeStatus.throttledMinInterval),
        );
        expect(
          accumulator.countFor(TelemetryEventKeys.billCreateExpense),
          equals(1),
        );
      },
    );
  });
}

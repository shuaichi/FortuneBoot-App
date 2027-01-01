import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/bills/bills.dart';

void main() {
  group('全应用各类型 Sheet 物理跟手滑动退出门禁', () {
    testWidgets(
      '1. HigAdaptiveModal（设置中心 / 分组账本快切 / 16类业务弹窗）：支持顶栏抓手直拖退出、内容置顶下拉退出、列表滚至中途下拉仅滚列表不误关、短拖回弹与强制更新不可滑关',
      (WidgetTester tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(390.0, 844.0);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final ActiveScopeCubit authedScope = ActiveScopeCubit();
        addTearDown(authedScope.close);
        authedScope.establishAuthenticatedSession(
          serverId: 'https://demo.fortuneboot.com:443',
          apiPrefix: '/prod-api',
          userId: 1,
          username: 'demo',
          groupId: 1,
          groupRole: GroupRole.owner,
          bookId: 1,
          activeGroupName: '默认组',
          activeBookName: '日常账本',
        );

        await tester.pumpWidget(
          FortuneApp(
            activeScopeCubit: authedScope,
          ),
        );
        await tester.pumpAndSettle();

        final AdaptivePostureShellState shell =
            tester.state<AdaptivePostureShellState>(
          find.byType(AdaptivePostureShell),
        );

        // (A) 打开设置中心 Sheet：短距离下滑 36pt 松手应平滑回弹不关闭
        shell.openSettingsHubSheet();
        await tester.pumpAndSettle();
        final Finder modalCard =
            find.byKey(const ValueKey<String>('hig_adaptive_modal_card'));
        expect(modalCard, findsOneWidget);
        final Finder modalHeader = find.descendant(
          of: modalCard,
          matching: find.byType(HigVibrancySheetHeader),
        );
        expect(modalHeader, findsOneWidget);
        final double restTop = tester.getTopLeft(modalCard).dy;

        await tester.drag(modalHeader, const Offset(0.0, 36.0));
        await tester.pumpAndSettle();
        expect(modalCard, findsOneWidget);
        expect(tester.getTopLeft(modalCard).dy, closeTo(restTop, 0.5));

        // (B) 列表先向上滑滚至中途（pixels > 0）：此时在列表内容区向下拉动仅把列表滚回顶部，绝不误关 Sheet
        final Finder bodyScroll = find.byKey(
          const ValueKey<String>('hig_adaptive_modal_body_scroll'),
        );
        await tester.drag(bodyScroll, const Offset(0.0, -240.0));
        await tester.pumpAndSettle();
        final ScrollableState scrollableState = tester.state<ScrollableState>(
          find.descendant(of: bodyScroll, matching: find.byType(Scrollable)),
        );
        expect(scrollableState.position.pixels, greaterThan(50.0));

        await tester.drag(bodyScroll, const Offset(0.0, 140.0));
        await tester.pumpAndSettle();
        expect(
          modalCard,
          findsOneWidget,
          reason: '列表处于非顶部滚动位置时下拉应仅滚动内容，严禁误关 Sheet',
        );

        // (C) 即便列表仍未到顶，直接按住顶部毛玻璃标题栏向下滑 240pt 必须 1:1 跟手并立即退出！
        final Finder grabberInHeader = find.descendant(
          of: modalHeader,
          matching: find.byType(HigSheetGrabber),
        );
        final TestGesture headerDrag = await tester.startGesture(
          tester.getCenter(grabberInHeader),
        );
        await tester.pump();
        await headerDrag.moveBy(const Offset(0.0, 80.0));
        await tester.pump();
        expect(
          tester.getTopLeft(modalCard).dy,
          greaterThan(restTop + 60.0),
          reason: '按住顶栏下滑期间卡片必须实时 1:1 跟手下移',
        );
        await headerDrag.moveBy(const Offset(0.0, 160.0));
        await headerDrag.up();
        await tester.pumpAndSettle();
        expect(modalCard, findsNothing, reason: '顶栏下滑越过阈值后必须收起设置中心 Sheet');

        // (D) 打开「切换分组与账本」Sheet：内容处于顶部（pixels == 0）时直接在内容区下拉 240pt 顺滑退出
        shell.openBookSwitcherSheet();
        await tester.pumpAndSettle();
        expect(modalCard, findsOneWidget);
        await tester.drag(bodyScroll, const Offset(0.0, 240.0));
        await tester.pumpAndSettle();
        expect(modalCard, findsNothing, reason: '内容置顶时在内容区直接下拉必须收起账本快切 Sheet');

        // (E) dismissible == false（如强制安全更新锁止态）时严禁通过下滑绕过关闭
        bool nonDismissibleClosed = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: buildFortuneThemeData(brightness: Brightness.light),
            home: Scaffold(
              body: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  HigAdaptiveModal(
                    posture: PostureMetrics.resolve(
                      viewportSize: const Size(390.0, 844.0),
                    ),
                    title: '强制安全版本升级',
                    dismissible: false,
                    onClose: () => nonDismissibleClosed = true,
                    child: const SizedBox(
                      height: 200.0,
                      child: Center(child: Text('不可跳过更新说明')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.drag(find.text('强制安全版本升级'), const Offset(0.0, 260.0));
        await tester.pumpAndSettle();
        expect(nonDismissibleClosed, isFalse);
      },
    );

    testWidgets(
      '2. 极速记账台（StableEditorHost）：按住顶栏抓手下滑可顺滑收起，底部数字键盘滑手零误关且二次唤起归零无偏移',
      (WidgetTester tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(390.0, 844.0);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final ActiveScopeCubit authedScope = ActiveScopeCubit();
        addTearDown(authedScope.close);
        authedScope.establishAuthenticatedSession(
          serverId: 'https://demo.fortuneboot.com:443',
          userId: 1,
          username: 'demo',
          groupId: 1,
          groupRole: GroupRole.owner,
          bookId: 1,
          activeGroupName: '默认组',
          activeBookName: '日常账本',
        );

        await tester.pumpWidget(
          FortuneApp(
            activeScopeCubit: authedScope,
            initialEditorOpen: true,
          ),
        );
        await tester.pumpAndSettle();

        final Finder editorSlot = find.byKey(
          const ValueKey<String>('adaptive_shell_editor_positioned_slot'),
        );
        final Finder editorOffstage = find.descendant(
          of: editorSlot,
          matching: find.byType(Offstage),
        );
        expect(tester.widget<Offstage>(editorOffstage).offstage, isFalse);

        // (A) 在底部数字键盘区域（y > 600pt）意外下滑，绝不误关记账台
        await tester.dragFrom(
          const Offset(195.0, 680.0),
          const Offset(0.0, 140.0),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<Offstage>(editorOffstage).offstage,
          isFalse,
          reason: '底部高频数字键盘滑手不得误触关闭记账台',
        );

        // (B) 从记账台顶部抓手/标题区下滑 260pt -> 顺滑收起记账台
        final Finder grabber = find.descendant(
          of: editorSlot,
          matching: find.byType(HigSheetGrabber),
        );
        expect(grabber, findsOneWidget);
        await tester.drag(grabber, const Offset(0.0, 260.0));
        await tester.pumpAndSettle();
        expect(
          tester.widget<Offstage>(editorOffstage).offstage,
          isTrue,
          reason: '从记账台顶栏抓手下滑必须顺滑收起记账抽屉',
        );

        // (C) 再次打开记账台：位移必须完全归零，零残留偏移
        tester
            .state<AdaptivePostureShellState>(find.byType(AdaptivePostureShell))
            .openEditorSheet();
        await tester.pumpAndSettle();
        expect(tester.widget<Offstage>(editorOffstage).offstage, isFalse);
        expect(tester.getTopLeft(grabber).dy, lessThan(200.0));
      },
    );

    testWidgets(
      '3. showFbAdaptivePickerOverlay（可搜索选择器 / 日期滚轮 Sheet）与 showModalBottomSheet（关联退款 Sheet）：均支持下滑退出且不干扰 CupertinoDatePicker 滚轮拨动',
      (WidgetTester tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(390.0, 844.0);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final AmountMaskCubit maskCubit = AmountMaskCubit();
        addTearDown(maskCubit.close);

        late BuildContext hostCtx;
        await tester.pumpWidget(
          BlocProvider<AmountMaskCubit>.value(
            value: maskCubit,
            child: MaterialApp(
              theme: buildFortuneThemeData(brightness: Brightness.light),
              home: Scaffold(
                body: Builder(
                  builder: (BuildContext ctx) {
                    hostCtx = ctx;
                    return const SizedBox.expand();
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // (A) FbSearchablePickerSheet：列表在顶部时直接从列表内容区下拉 250pt 即退出
        bool pickerResolved = false;
        FbSearchablePickerSheet.showSingle<int>(
          context: hostCtx,
          title: '选择资金账户',
          options: const <FbPickerOption<int>>[
            FbPickerOption<int>(value: 1, label: '招商银行储蓄卡'),
            FbPickerOption<int>(value: 2, label: '支付宝余额宝'),
          ],
        ).then((_) => pickerResolved = true);
        await tester.pumpAndSettle();

        final Finder pickerCard = find.byKey(
          const ValueKey<String>('fb_adaptive_picker_sheet_card'),
        );
        expect(pickerCard, findsOneWidget);

        await tester.drag(find.text('招商银行储蓄卡'), const Offset(0.0, 250.0));
        await tester.pumpAndSettle();
        expect(pickerCard, findsNothing);
        expect(pickerResolved, isTrue);

        // (B) 含 CupertinoDatePicker 的选择器浮层：在滚轮上向下拨动仅滚日期不误关，按住顶栏下滑则正常关闭
        showFbAdaptivePickerOverlay<void>(
          context: hostCtx,
          builder: (BuildContext sheetCtx) {
            return SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const HigVibrancySheetHeader(
                    child: Center(child: Text('选择入账日期')),
                  ),
                  SizedBox(
                    height: 210.0,
                    child: CupertinoDatePicker(
                      mode: CupertinoDatePickerMode.date,
                      initialDateTime: DateTime(2027, 6, 15),
                      onDateTimeChanged: (_) {},
                    ),
                  ),
                ],
              ),
            );
          },
        );
        await tester.pumpAndSettle();
        expect(pickerCard, findsOneWidget);

        await tester.drag(
          find.byType(CupertinoDatePicker),
          const Offset(0.0, 140.0),
        );
        await tester.pumpAndSettle();
        expect(
          pickerCard,
          findsOneWidget,
          reason: '拨动 CupertinoDatePicker 日期滚轮绝不能误关日期选择 Sheet',
        );

        await tester.drag(find.text('选择入账日期'), const Offset(0.0, 240.0));
        await tester.pumpAndSettle();
        expect(pickerCard, findsNothing);

        // (C) showModalBottomSheet 封装（FbBillRefundModalSheet）：在内部 SingleChildScrollView 顶部直接下拉退出
        bool refundDismissed = false;
        FbBillRefundModalSheet.show(
          context: hostCtx,
          sourceExpenseBill: FortuneBillDto(
            billId: 888,
            bookId: 1,
            title: '测试数码消费',
            billType: 1,
            amount: DecimalMoney.parse('199.00'),
            convertedAmount: DecimalMoney.parse('199.00'),
            tradeTime: '2027-01-01 10:00:00',
          ),
          availableAccounts: <EnabledAccountOptionDto>[
            EnabledAccountOptionDto(
              accountId: 10,
              groupId: 1,
              accountName: '微信零钱',
              accountType: AccountTypeEnum.current,
              balance: DecimalMoney.parse('1000.00'),
            ),
          ],
          currencyPrefix: '¥',
          onSubmitRefund: (_) async {},
        ).then((_) => refundDismissed = true);
        await tester.pumpAndSettle();

        final Finder refundSheet = find.byKey(
          const ValueKey<String>('bill_refund_modal_sheet_888'),
        );
        expect(refundSheet, findsOneWidget);

        await tester.drag(refundSheet, const Offset(0.0, 260.0));
        await tester.pumpAndSettle();
        expect(refundSheet, findsNothing);
        expect(refundDismissed, isTrue);
      },
    );

    testWidgets(
      '4. 内联 Stack 底部面板（流水 13 维高级筛选 Sheet）与平板双栏右侧 Slide-Over 面板（向右滑出收起）均 1:1 跟手退出',
      (WidgetTester tester) async {
        // (A) 手机态内联 Stack Sheet：流水 13 维高级筛选抽屉下拉退出
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(390.0, 844.0);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final ActiveScopeCubit authedScope = ActiveScopeCubit();
        addTearDown(authedScope.close);
        authedScope.establishAuthenticatedSession(
          serverId: 'https://demo.fortuneboot.com:443',
          userId: 1,
          username: 'demo',
          groupId: 1,
          groupRole: GroupRole.owner,
          bookId: 1,
          activeGroupName: '默认组',
          activeBookName: '日常账本',
        );

        await tester.pumpWidget(
          FortuneApp(
            activeScopeCubit: authedScope,
            initialNavIndex: 1,
          ),
        );
        await tester.pumpAndSettle();

        final BillsStreamCubit billsCubit = tester
            .widget<BillsStreamScreen>(find.byType(BillsStreamScreen))
            .cubit;
        billsCubit.toggleFilterPanelExpanded();
        await tester.pumpAndSettle();

        final Finder filterDrawer = find.byKey(
          const ValueKey<String>('bills_13_filters_drawer_panel'),
        );
        expect(filterDrawer, findsOneWidget);

        final Finder filterGrabber = find.descendant(
          of: filterDrawer,
          matching: find.byType(HigSheetGrabber),
        );
        expect(filterGrabber, findsOneWidget);
        await tester.drag(filterGrabber, const Offset(0.0, 260.0));
        await tester.pumpAndSettle();
        expect(filterDrawer, findsNothing);
        expect(billsCubit.state.isFilterPanelExpanded, isFalse);

        // (B) 平板双栏态（820x1180）右侧 Slide-Over Sheet：向右滑动收起
        tester.view.physicalSize = const Size(820.0, 1180.0);
        bool slideOverClosed = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: buildFortuneThemeData(brightness: Brightness.light),
            home: Scaffold(
              body: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  HigAdaptiveModal(
                    posture: PostureMetrics.resolve(
                      viewportSize: const Size(820.0, 1180.0),
                    ),
                    tabletDualStyle: HigTabletDualModalStyle.slideOver336,
                    title: '双栏侧滑抽屉',
                    onClose: () => slideOverClosed = true,
                    child: const SizedBox(
                      height: 300.0,
                      child: Center(child: Text('Slide-Over 内容区')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.drag(find.text('Slide-Over 内容区'), const Offset(220.0, 0.0));
        await tester.pumpAndSettle();
        expect(slideOverClosed, isTrue);
      },
    );
  });

  group('客户端版本号统一升级至 v2.0.4+2027010102 三端一致性门禁', () {
    test(
      'AppReleaseVersion、pubspec.yaml、HarmonyOS app.json5 与 app-version.example.json 统一对齐 2.0.4+2027010102',
      () {
        expect(AppReleaseVersion.defaultName, equals('2.0.4'));
        expect(AppReleaseVersion.defaultBuild, equals('2027010102'));
        expect(AppReleaseVersion.name, equals('2.0.4'));
        expect(AppReleaseVersion.build, equals('2027010102'));

        final String pubspec = File('pubspec.yaml').readAsStringSync();
        expect(pubspec.contains('version: 2.0.4+2027010102'), isTrue);

        final String ohosJson =
            File('ohos/AppScope/app.json5').readAsStringSync();
        expect(ohosJson.contains('"versionName": "2.0.4"'), isTrue);
        expect(ohosJson.contains('"versionCode": 2027010102'), isTrue);

        final String exampleJson =
            File('docs/app-version.example.json').readAsStringSync();
        expect(exampleJson.contains('"latestVersion": "2.0.4"'), isTrue);
      },
    );
  });
}

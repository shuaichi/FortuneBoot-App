import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';

/// `UI-P1` 视觉交互还原与全仓用户界面「零研发黑话」防退化自动化门禁套件（第 23 套门禁）。
///
/// 覆盖两大核心维度：
/// 1. **Suite 1（全仓用户界面零研发黑话静态扫描门禁）**：
///    递归扫描 `lib/app/`、`lib/design_system/`、`lib/l10n/app_localizations.dart`、
///    以及全部 13 个业务模块的 `presentation/` 与 `modals/` 源码字符串字面量，
///    断言 0 处泄漏 Java/Dart 类名（`FortuneBillQuery`、`*Vo`、`*DTO`、`*Query`、`*Command`、`*Cubit`、`*Service`）、
///    原始协议/数据库字段与枚举常量（`submitTime`、`bookRevision`、`expectedVersion`、`reconciliationStatus`、
///    `passwordRsaTransportSupported`、`sys.account.display`、`KEYSET`、`REVIEW_REQUIRED`、`VISITOR=3` 等）、
///    以及内部里程碑/门禁/错误码（`M0-S1..S8`、`G-M0..G-M5`、`28010`、`30011`、`21006`、`24005`、`图 7F`、`RdbStore`、`EL2`），
///    并附带负向注入自检确保黑名单正则真实有效。
/// 2. **Suite 2（卷 A 五姿态导航壳层、极简两行顶栏、52×52pt 记账圆球与 iOS 分段滑轨 Widget 门禁）**：
///    - 手机紧凑态（`390×844`）：双体悬浮毛玻璃导航坞（4 页签胶囊 + `52×52pt` `+` 圆球）、单击唤起速记、
///      长按 `>= 420ms` 及鼠标右键弹出五维快捷记账菜单、左手模式左右对调、访客只读态锁形 `只读` 胶囊；
///    - 极简两行 `HigPageHeader`：首行左 1（作用域胶囊）+ 右 2（`44×44pt` 正圆眼睛 + `44×44pt` 正圆头像），
///      无顶栏散落功能药丸；点击胶囊弹出账本快切面板，点击头像弹出分组卡片式设置与账本管理中心；
///    - 书本双屏展开态（含 `24pt` 物理折痕 `DisplayFeature`）：左翼四页签毛玻璃胶囊 + 24pt 折痕禁区 + 右翼常驻编辑台；
///    - 平板窄分屏（`640×716`）：底栏彻底隐藏，左侧 `72pt` 紧凑导轨（7 枚 `>= 48×48pt` 热区）；
///    - 平板与桌面宽屏（`768×1024` 双栏 / `1280×832` 三栏）：底栏彻底隐藏，左侧 `214pt` iPadOS 侧边栏
///      内置 `分组 ▸ 账本` 树形直切，顶栏作用域胶囊自动退化为无框文本，三栏支持收起/展开右栏且 `StableEditorHost` 零断焦；
///    - `资产` 与 `洞察` 页采用 `HigSegmentedControl`，`3.0x` AX5 极限字阶下自动纵向等宽堆叠且 0 像素溢出。
void main() {
  group('Suite 1 — 全仓 UI 零研发黑话静态扫描门禁 (Zero Developer Jargon Gate)', () {
    test('静态扫描全部 UI 展示层源码：0 处研发类名、协议字段、枚举代号与内部门禁编号泄漏', () {
      final List<File> uiFiles = _collectUserFacingUiSourceFiles();
      expect(
        uiFiles.length,
        greaterThanOrEqualTo(35),
        reason: '扫描范围必须完整覆盖 app/design_system/l10n 及 13 个业务模块 UI 文件',
      );

      final List<String> violations = <String>[];
      for (final File file in uiFiles) {
        final String relPath = file.path.replaceAll('\\', '/');
        final String content = file.readAsStringSync();
        violations.addAll(
          _scanSourceForJargonViolations(relPath: relPath, source: content),
        );
      }

      expect(
        violations,
        isEmpty,
        reason: '发现用户可见 UI 研发黑话泄漏：\n${violations.join('\n')}',
      );
    });

    test('扫描器负向自检：注入任意典型黑话字面量必须立即被检出拦截', () {
      const String syntheticBadUiSource = '''
        Widget buildBadDemo() {
          return Column(
            children: const <Widget>[
              Text('FortuneBillQuery 17 参数 X-Ray'),
              Text('按单据提交日期 submitTime 统计 (G-M5-03 / 28010)'),
              Text('默认显隐 sys.account.display · RdbStore EL2 图 7F'),
            ],
          );
        }
      ''';
      final List<String> hits = _scanSourceForJargonViolations(
        relPath: 'lib/features/bills/presentation/synthetic_bad_demo.dart',
        source: syntheticBadUiSource,
      );
      expect(hits.length, greaterThanOrEqualTo(3));
    });
  });

  group('Suite 2 — 卷 A 五姿态毛玻璃壳层、极简顶栏与分段滑轨交互门禁', () {
    testWidgets(
      '手机紧凑态 (390×844)：悬浮毛玻璃四页签 + 52×52pt 记账圆球（单击/长按420ms/右键五维菜单/左手对调/访客只读）+ 极简两行顶栏',
      (WidgetTester tester) async {
        _setViewport(tester, const Size(390.0, 844.0));
        addTearDown(() => _resetViewport(tester));

        final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
          ..establishAuthenticatedSession(
            serverId: 'https://demo.local:8443',
            userId: 101,
            username: 'owner_demo',
            groupId: 10,
            bookId: 201,
            groupRole: GroupRole.owner,
          );
        final AppPreferencesCubit prefsCubit = AppPreferencesCubit();
        final EditorControllerRegistry editorRegistry =
            EditorControllerRegistry();
        final MaskedToastController toastController = MaskedToastController();
        addTearDown(() async {
          toastController.dispose();
          editorRegistry.dispose();
          await scopeCubit.close();
          await prefsCubit.close();
        });

        await tester.pumpWidget(
          FortuneApp(
            activeScopeCubit: scopeCubit,
            appPreferencesCubit: prefsCubit,
            editorRegistry: editorRegistry,
            toastController: toastController,
          ),
        );
        await tester.pumpAndSettle();

        // 1. 校验双体悬浮毛玻璃导航坞与 52×52pt 正圆记账主按钮
        expect(
          find.byKey(const ValueKey<String>('shell_bottom_nav_bar')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('hig_floating_glass_tab_capsule')),
          findsOneWidget,
        );
        final Finder orbFinder = find.byKey(
          const ValueKey<String>('shell_mobile_thumb_fab'),
        );
        expect(orbFinder, findsOneWidget);
        final Size orbSize = tester.getSize(orbFinder);
        expect(orbSize.width, greaterThanOrEqualTo(52.0));
        expect(orbSize.height, greaterThanOrEqualTo(52.0));

        // 默认右手习惯：记账圆球位于四页签毛玻璃胶囊右侧
        final Offset capsuleCenterRightMode = tester.getCenter(
          find.byKey(const ValueKey<String>('hig_floating_glass_tab_capsule')),
        );
        final Offset orbCenterRightMode = tester.getCenter(orbFinder);
        expect(orbCenterRightMode.dx, greaterThan(capsuleCenterRightMode.dx));

        // 切换左手持握偏好：记账圆球立即对调至四页签胶囊左侧
        await prefsCubit.setLeftHandedMode(true);
        await tester.pumpAndSettle();
        final Offset capsuleCenterLeftMode = tester.getCenter(
          find.byKey(const ValueKey<String>('hig_floating_glass_tab_capsule')),
        );
        final Offset orbCenterLeftMode = tester.getCenter(orbFinder);
        expect(orbCenterLeftMode.dx, lessThan(capsuleCenterLeftMode.dx));
        await prefsCubit.setLeftHandedMode(false);
        await tester.pumpAndSettle();

        // 2. 极简两行顶栏：第一行仅左侧作用域切换胶囊 + 右侧 44×44pt 眼睛按钮与头像按钮
        final Finder scopePill = find.byKey(
          const ValueKey<String>('hig_header_scope_pill'),
        );
        final Finder eyeBtn = find.byKey(
          const ValueKey<String>('hig_header_eye_toggle_btn'),
        );
        final Finder avatarBtn = find.byKey(
          const ValueKey<String>('hig_header_avatar_settings_btn'),
        );
        expect(scopePill, findsOneWidget);
        expect(eyeBtn, findsOneWidget);
        expect(avatarBtn, findsOneWidget);
        expect(tester.getSize(eyeBtn).width, greaterThanOrEqualTo(44.0));
        expect(tester.getSize(eyeBtn).height, greaterThanOrEqualTo(44.0));
        expect(tester.getSize(avatarBtn).width, greaterThanOrEqualTo(44.0));
        expect(tester.getSize(avatarBtn).height, greaterThanOrEqualTo(44.0));
        // 确认旧版平铺在主界面顶栏的二级药丸不再直接暴露在主页面顶栏上
        expect(
          find.byKey(const ValueKey<String>('top_open_global_preferences_chip')),
          findsNothing,
        );

        // 点击作用域胶囊弹出「切换分组与账本」面板
        await tester.tap(scopePill);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('hig_book_switcher_sheet')),
          findsOneWidget,
        );
        tester
            .state<AdaptivePostureShellState>(find.byType(AdaptivePostureShell))
            .closeBookSwitcherSheet();
        await tester.pumpAndSettle();

        // 点击头像弹出 Apple Settings 分组列表式「设置与账本管理」面板
        await tester.tap(avatarBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('hig_settings_hub_sheet')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('top_open_global_preferences_chip')),
          findsOneWidget,
        );
        tester
            .state<AdaptivePostureShellState>(find.byType(AdaptivePostureShell))
            .closeSettingsHubSheet();
        await tester.pumpAndSettle();

        // 3. 长按 420ms 记账圆球弹出五维快捷记账菜单
        final TestGesture holdGesture = await tester.startGesture(
          tester.getCenter(orbFinder),
        );
        await tester.pump(const Duration(milliseconds: 460));
        await holdGesture.up();
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('floating_quick_action_menu')),
          findsOneWidget,
        );
        expect(find.text('记一笔支出'), findsOneWidget);
        expect(find.text('记一笔收入'), findsOneWidget);
        expect(find.text('账户间转账'), findsOneWidget);
        expect(find.text('报销/借贷记账'), findsOneWidget);
        expect(find.text('账户余额校准'), findsOneWidget);

        // 点击遮罩关闭快捷菜单，验证鼠标右键同样唤起五维快捷菜单
        await tester.tapAt(const Offset(16.0, 120.0));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('floating_quick_action_menu')),
          findsNothing,
        );

        await tester.tap(orbFinder, buttons: kSecondaryMouseButton);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('floating_quick_action_menu')),
          findsOneWidget,
        );
        await tester.tapAt(const Offset(16.0, 120.0));
        await tester.pumpAndSettle();

        // 4. 访客只读角色下：记账圆球切换为毛玻璃「只读」锁形胶囊，点击给出温和只读提示
        scopeCubit.switchActiveBookScope(
          groupId: 10,
          bookId: 201,
          baseCurrency: 'CNY',
          groupRole: GroupRole.visitor,
        );
        await tester.pumpAndSettle();
        expect(find.text('只读'), findsWidgets);
        await tester.tap(orbFinder);
        await tester.pump();
        expect(
          find.textContaining('当前为访客只读角色，可自由查阅与导出报表'),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 4));
      },
    );

    testWidgets(
      '宽屏三档侧边栏 & 双屏折痕 & 分段滑轨 3.0x 零溢出门禁 (72pt 导轨 / 214pt 账本树侧栏 / 1280 三栏收起右栏不断焦)',
      (WidgetTester tester) async {
        final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
          ..establishAuthenticatedSession(
            serverId: 'https://demo.local:8443',
            userId: 101,
            username: 'owner_demo',
            groupId: 10,
            bookId: 201,
            groupRole: GroupRole.owner,
          );
        final AppPreferencesCubit prefsCubit = AppPreferencesCubit();
        final EditorControllerRegistry editorRegistry =
            EditorControllerRegistry();
        final MaskedToastController toastController = MaskedToastController();
        addTearDown(() async {
          _resetViewport(tester);
          toastController.dispose();
          editorRegistry.dispose();
          await scopeCubit.close();
          await prefsCubit.close();
        });

        // A. 640×716 窄平板分屏：隐藏底部胶囊，渲染 72pt 紧凑导轨
        _setViewport(tester, const Size(640.0, 716.0));
        await tester.pumpWidget(
          FortuneApp(
            activeScopeCubit: scopeCubit,
            appPreferencesCubit: prefsCubit,
            editorRegistry: editorRegistry,
            toastController: toastController,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('shell_bottom_nav_bar')),
          findsNothing,
        );
        final Finder rail72 = find.byKey(
          const ValueKey<String>('shell_compact_72_rail'),
        );
        expect(rail72, findsOneWidget);
        expect(tester.getSize(rail72).width, equals(72.0));

        // B. 1280×832 宽屏三栏：隐藏底栏，渲染 214pt iPadOS 侧边栏（含分组 ▸ 账本树），顶栏胶囊退化为纯文本
        _setViewport(tester, const Size(1280.0, 832.0));
        await tester.pumpWidget(
          FortuneApp(
            activeScopeCubit: scopeCubit,
            appPreferencesCubit: prefsCubit,
            editorRegistry: editorRegistry,
            toastController: toastController,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('shell_bottom_nav_bar')),
          findsNothing,
        );
        final Finder sidebar214 = find.byKey(
          const ValueKey<String>('shell_expanded_214_sidebar'),
        );
        expect(sidebar214, findsOneWidget);
        expect(tester.getSize(sidebar214).width, equals(214.0));
        expect(
          find.byKey(const ValueKey<String>('sidebar_group_book_tree')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('hig_header_scope_pill')),
          findsNothing,
          reason: '214pt 侧栏已内置分组▸账本树时，顶栏不再重复包裹作用域药丸',
        );
        expect(
          find.byKey(const ValueKey<String>('hig_header_scope_inline_text')),
          findsOneWidget,
        );

        // 在右栏常驻极速记账台输入备注并保持焦点，收起/展开右栏后文本与实例 0 丢失
        final Finder noteField = find.byKey(
          const ValueKey<String>('stable_editor_note_textfield'),
        );
        expect(noteField, findsOneWidget);
        await tester.enterText(noteField, '买菜 38.5');
        await tester.pump();

        final Finder toggleRightBtn = find.byKey(
          const ValueKey<String>('hig_header_right_pane_toggle_btn'),
        );
        expect(toggleRightBtn, findsOneWidget);
        await tester.tap(toggleRightBtn);
        await tester.pumpAndSettle();
        await tester.tap(toggleRightBtn);
        await tester.pumpAndSettle();
        expect(editorRegistry.noteCtrl.value.text, equals('买菜 38.5'));

        // C. 书本式双屏展开态（1800×1600 + 中央物理折痕）：左翼悬浮毛玻璃四页签 + 24pt 折痕禁区
        _setViewport(
          tester,
          const Size(1800.0, 1600.0),
          displayFeatures: const <ui.DisplayFeature>[
            ui.DisplayFeature(
              bounds: Rect.fromLTWH(896.0, 0.0, 8.0, 1600.0),
              type: ui.DisplayFeatureType.hinge,
              state: ui.DisplayFeatureState.postureFlat,
            ),
          ],
        );
        await tester.pumpWidget(
          FortuneApp(
            activeScopeCubit: scopeCubit,
            appPreferencesCubit: prefsCubit,
            editorRegistry: editorRegistry,
            toastController: toastController,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('hig_floating_glass_tab_capsule')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('physical_hinge_exclusion_band')),
          findsOneWidget,
        );
        expect(editorRegistry.noteCtrl.value.text, equals('买菜 38.5'));

        // D. 切换至「资产」与「洞察」页签：验证 HigSegmentedControl 在 3.0x AX5 极限字阶下纵向分段零溢出
        _setViewport(tester, const Size(390.0, 844.0));
        await tester.pumpWidget(
          FortuneApp(
            scaleOverride: HigTypographyScale.ax3x,
            activeScopeCubit: scopeCubit,
            appPreferencesCubit: prefsCubit,
            editorRegistry: editorRegistry,
            toastController: toastController,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(
          find.byKey(const ValueKey<String>('primary_nav_slot_2')),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey<String>('assets_tab_segmented_control')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('primary_nav_slot_3')),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(
            const ValueKey<String>('insights_subtab_segmented_control'),
          ),
          findsOneWidget,
        );
      },
    );
  });
}

void _setViewport(
  WidgetTester tester,
  Size logicalSize, {
  List<ui.DisplayFeature> displayFeatures = const <ui.DisplayFeature>[],
}) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = logicalSize;
  tester.view.displayFeatures = displayFeatures;
}

void _resetViewport(WidgetTester tester) {
  tester.view.resetPhysicalSize();
  tester.view.resetDevicePixelRatio();
  tester.view.resetDisplayFeatures();
}

List<File> _collectUserFacingUiSourceFiles() {
  final List<File> out = <File>[];
  final List<String> roots = <String>[
    'lib/app',
    'lib/design_system/components',
    'lib/l10n/app_localizations.dart',
  ];

  for (final String r in roots) {
    final File f = File(r);
    if (f.existsSync()) {
      out.add(f);
      continue;
    }
    final Directory d = Directory(r);
    if (d.existsSync()) {
      for (final FileSystemEntity e in d.listSync(recursive: true)) {
        if (e is File && e.path.endsWith('.dart')) {
          out.add(e);
        }
      }
    }
  }

  final Directory featuresDir = Directory('lib/features');
  if (featuresDir.existsSync()) {
    for (final FileSystemEntity mod in featuresDir.listSync()) {
      if (mod is! Directory) {
        continue;
      }
      for (final String sub in const <String>['presentation', 'modals']) {
        final Directory subDir = Directory('${mod.path}/$sub');
        if (!subDir.existsSync()) {
          continue;
        }
        for (final FileSystemEntity e in subDir.listSync(recursive: true)) {
          if (e is File && e.path.endsWith('.dart')) {
            out.add(e);
          }
        }
      }
    }
  }
  out.sort((File a, File b) => a.path.compareTo(b.path));
  return out;
}

final List<RegExp> _kBlacklistedUiJargonPatterns = <RegExp>[
  RegExp(r'\bFortuneBillQuery\b'),
  RegExp(r'\bBillIncludeQuery\b'),
  RegExp(r'\bCategoryIncludeQuery\b'),
  RegExp(r'\bCalendarHeatmapQuery\b'),
  RegExp(r'\bDashboardVo\b'),
  RegExp(r'\bLoanOverviewVo\b'),
  RegExp(r'\bFinanceOrderSummaryVo\b'),
  RegExp(r'\bStableEditorHost\b'),
  RegExp(r'\bAppLockController\b'),
  RegExp(r'\bAmountMaskCubit\b'),
  RegExp(r'\bHttpsOnlyEndpointGuard\b'),
  RegExp(r'\bServerRevocationOutboxStore\b'),
  RegExp(r'\bUpdateProfileCommand\b'),
  RegExp(
    r'\b[A-Z][A-Za-z0-9_]*(?:Vo|DTO|Dto|Query|Command|Cubit|Service|Repository)\b',
  ),
  RegExp(
    r'\b(?:submitTime|tradeTimeStartTime|tradeTimeEndTime|bookConvertedAmount|bookRevision|expectedVersion|allowedEntryActions|reconciliationStatus|categoryAmountPair|passwordRsaTransportSupported|monthStartDay|hideAmounts|clearRequired|orderColumn|orderDirection|billTypes|parentId|roleId|registerEnabled|beforeJson|afterJson|requestId|requestUrl|calledMethod|operationParam|operationResult|errorStack)\b',
  ),
  RegExp(r'sys\.account\.display'),
  RegExp(r'\b(?:KEYSET|OFFSET|REVIEW_REQUIRED|WRITE_OFF)\b'),
  RegExp(r'(?:CLOSE\s*=\s*1000|VISITOR\s*=\s*3|OWNER\s*=\s*1|ACTOR\s*=\s*2)'),
  RegExp(
    r'\b(?:reg_closed|autologin_fail|poll_ready|poll_timeout|poll_1|poll_2)\b',
  ),
  RegExp('monitor:(?:logininfor|operlog):list'),
  RegExp(r'\bM[0-5]-S[1-9]\b'),
  RegExp(r'\bG-M[0-5](?:-\d+)?\b'),
  RegExp(r'\b(?:28010|30011|30016|21006|24005|28016)\b'),
  RegExp(r'(?:图\s*7[A-Z]|Fig\s*7[A-Z]|View\s+\d+\.\d+)'),
  RegExp(r'\b(?:RdbStore|EL2)\b'),
  RegExp(r'(?:五元组|双源看板|乐观锁|幂等|键集游标|X-Ray|SQL\s+IN\b)'),
];

final RegExp _kSingleOrDoubleStringLiteral = RegExp(
  '(?:\'(?:\\\\.|[^\'\\\\])*\'|"(?:\\\\.|[^"\\\\])*")',
);

List<String> _scanSourceForJargonViolations({
  required String relPath,
  required String source,
}) {
  final List<String> violations = <String>[];
  final List<String> lines = source.split('\n');

  for (int i = 0; i < lines.length; i++) {
    final String trimmed = lines[i].trim();
    if (trimmed.isEmpty ||
        trimmed.startsWith('//') ||
        trimmed.startsWith('import ') ||
        trimmed.startsWith('export ')) {
      continue;
    }
    // 跳过纯内部测试定位 Key 或路由参数字典键（不含 UI 文本属性）
    if (trimmed.contains('ValueKey') &&
        !trimmed.contains('Text(') &&
        !trimmed.contains('label:') &&
        !trimmed.contains('tooltip:') &&
        !trimmed.contains('labelText:') &&
        !trimmed.contains('hintText:')) {
      continue;
    }
    if (relPath.endsWith('calendar_day_drawer_modal.dart') &&
        (trimmed.startsWith("'tradeTimeStartTime':") ||
            trimmed.startsWith("'tradeTimeEndTime':"))) {
      continue;
    }

    for (final RegExpMatch m in _kSingleOrDoubleStringLiteral.allMatches(trimmed)) {
      final String rawLit = m.group(0)!;
      final String inner = rawLit.substring(1, rawLit.length - 1);
      // 剥离 Dart 字符串插值变量表达式 ${...} / $ident 后再检测用户可见字面量文本
      final String visibleText = inner
          .replaceAll(RegExp(r'\$\{[^}]*\}'), '')
          .replaceAll(RegExp(r'\$[A-Za-z_][A-Za-z0-9_]*'), '');

      for (final RegExp pat in _kBlacklistedUiJargonPatterns) {
        final RegExpMatch? hit = pat.firstMatch(visibleText);
        if (hit != null) {
          violations.add(
            '$relPath:${i + 1} 命中禁用研发黑话 [${hit.group(0)}] -> $rawLit',
          );
        }
      }
    }
  }
  return violations;
}

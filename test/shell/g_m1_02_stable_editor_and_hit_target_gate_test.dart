import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
import 'package:fortuneboot/app/shell/stable_editor_host.dart';
import 'package:fortuneboot/design_system/design_system.dart';

class _PostureFixture {
  const _PostureFixture({
    required this.name,
    required this.size,
    required this.expectedProfile,
    required this.expectedSlot,
    this.displayFeatures = const <DisplayFeature>[],
  });

  final String name;
  final Size size;
  final LayoutProfile expectedProfile;
  final ShellPostureSlot expectedSlot;
  final List<DisplayFeature> displayFeatures;
}

const List<_PostureFixture> _allPostureFixtures = <_PostureFixture>[
  _PostureFixture(
    name: 'P01_compactPortrait_390x844',
    size: Size(390.0, 844.0),
    expectedProfile: LayoutProfile.phoneCompact,
    expectedSlot: ShellPostureSlot.p01CompactPortrait,
  ),
  _PostureFixture(
    name: 'P02_compactLandscape_932x430',
    size: Size(932.0, 430.0),
    expectedProfile: LayoutProfile.phoneCompact,
    expectedSlot: ShellPostureSlot.p02CompactLandscape,
  ),
  _PostureFixture(
    name: 'P03_foldableHalfFold_840x1800',
    size: Size(840.0, 1800.0),
    expectedProfile: LayoutProfile.foldableTabletopHalfOpened,
    expectedSlot: ShellPostureSlot.p03FoldableHalfFold,
    displayFeatures: <DisplayFeature>[
      DisplayFeature(
        bounds: Rect.fromLTWH(0.0, 898.0, 840.0, 4.0),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      ),
    ],
  ),
  _PostureFixture(
    name: 'P04_foldableDualScreen_1800x1600',
    size: Size(1800.0, 1600.0),
    expectedProfile: LayoutProfile.foldableDualScreen,
    expectedSlot: ShellPostureSlot.p04FoldableDualScreen,
    displayFeatures: <DisplayFeature>[
      DisplayFeature(
        bounds: Rect.fromLTWH(896.0, 0.0, 8.0, 1600.0),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureFlat,
      ),
    ],
  ),
  _PostureFixture(
    name: 'P05a_tabletDualCompactRail_640x716',
    size: Size(640.0, 716.0),
    expectedProfile: LayoutProfile.tabletDualPaneCompactRail,
    expectedSlot: ShellPostureSlot.p05TabletDualColumn,
  ),
  _PostureFixture(
    name: 'P05b_tabletDualExpandedTree_768x716',
    size: Size(768.0, 716.0),
    expectedProfile: LayoutProfile.tabletDualPaneExpandedTree,
    expectedSlot: ShellPostureSlot.p05TabletDualColumn,
  ),
  _PostureFixture(
    name: 'P06_tabletThreeColumn_1056x768',
    size: Size(1056.0, 768.0),
    expectedProfile: LayoutProfile.tabletThreeColumnWorkspace,
    expectedSlot: ShellPostureSlot.p06TabletThreeColumn,
  ),
];

void _configureTestView(
  WidgetTester tester,
  _PostureFixture fixture,
) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = fixture.size;
  tester.view.displayFeatures = fixture.displayFeatures;
}

void _resetTestView(WidgetTester tester) {
  tester.view.resetPhysicalSize();
  tester.view.resetDevicePixelRatio();
  tester.view.resetDisplayFeatures();
}

void main() {
  group('G-M1-02 (1) StableEditorHost 中文 IME 组合期与算式选区跨 6 组布局 Profile 零断焦门禁', () {
    testWidgets(
      '连续动态切遍全部 6 组布局 Profile 及抽屉收展：EditableTextState 零重建、IME composing 与算式光标选区零丢失',
      (WidgetTester tester) async {
        addTearDown(() => _resetTestView(tester));

        final EditorControllerRegistry registry = EditorControllerRegistry();
        addTearDown(registry.dispose);

        _configureTestView(tester, _allPostureFixtures.first);
        await tester.pumpWidget(
          FortuneApp(
            editorRegistry: registry,
            initialEditorOpen: true,
          ),
        );
        await tester.pumpAndSettle();

        const TextEditingValue expectedAmountValue = TextEditingValue(
          text: '128.50+36.20',
          selection: TextSelection(baseOffset: 3, extentOffset: 7),
        );
        const TextEditingValue expectedImeNoteValue = TextEditingValue(
          text: '午餐 wucan',
          selection: TextSelection.collapsed(offset: 8),
          composing: TextRange(start: 3, end: 8),
        );

        registry.amountCtrl.value = expectedAmountValue;

        final Finder noteFieldFinder =
            find.byKey(const ValueKey<String>('stable_editor_note_textfield'));
        await tester.ensureVisible(noteFieldFinder);
        await tester.pumpAndSettle();

        // 若上舱尚未产生正滚动偏移，推进一个小正偏移以同时验证滚动偏移保活
        if (registry.formScrollCtrl.hasClients &&
            registry.formScrollCtrl.offset == 0.0 &&
            registry.formScrollCtrl.position.maxScrollExtent > 0.0) {
          registry.formScrollCtrl.jumpTo(
            registry.formScrollCtrl.position.maxScrollExtent.clamp(4.0, 24.0),
          );
          await tester.pump();
        }

        await tester.tap(noteFieldFinder);
        await tester.pump();
        registry.noteCtrl.value = expectedImeNoteValue;
        await tester.pump();

        final EditorInteractionSnapshot initialSnap =
            registry.preserveSelectionAndOffset();
        expect(registry.noteFocusNode.hasFocus, isTrue);
        expect(initialSnap.formScrollOffset, greaterThan(0.0));

        final Finder amountEditableFinder = find.descendant(
          of: find.byKey(
            const ValueKey<String>('stable_editor_amount_textfield'),
          ),
          matching: find.byType(EditableText),
        );
        final Finder noteEditableFinder = find.descendant(
          of: noteFieldFinder,
          matching: find.byType(EditableText),
        );

        final EditableTextState initialAmountEditableState =
            tester.state<EditableTextState>(amountEditableFinder);
        final EditableTextState initialNoteEditableState =
            tester.state<EditableTextState>(noteEditableFinder);
        final StableEditorHostState initialHostState =
            tester.state<StableEditorHostState>(find.byType(StableEditorHost));

        final List<_PostureFixture> traversalSequence = <_PostureFixture>[
          ..._allPostureFixtures.skip(1),
          _allPostureFixtures.first,
        ];

        for (final _PostureFixture step in traversalSequence) {
          _configureTestView(tester, step);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '切至 ${step.name} 零异常');

          final PostureMetrics resolved = PostureMetrics.resolve(
            viewportSize: step.size,
            displayFeatures: step.displayFeatures,
          );
          expect(resolved.layoutProfile, equals(step.expectedProfile));
          expect(resolved.shellSlot, equals(step.expectedSlot));

          final EditableTextState currentAmountEditable =
              tester.state<EditableTextState>(amountEditableFinder);
          final EditableTextState currentNoteEditable =
              tester.state<EditableTextState>(noteEditableFinder);
          final StableEditorHostState currentHostState =
              tester.state<StableEditorHostState>(find.byType(StableEditorHost));

          expect(
            identical(currentHostState, initialHostState),
            isTrue,
            reason: '${step.name} 下 StableEditorHostState 严禁重建',
          );
          expect(
            identical(currentAmountEditable, initialAmountEditableState),
            isTrue,
            reason: '${step.name} 下算式框 EditableTextState 严禁重建',
          );
          expect(
            identical(currentNoteEditable, initialNoteEditableState),
            isTrue,
            reason: '${step.name} 下备注框 EditableTextState 严禁重建',
          );

          expect(
            registry.noteFocusNode.hasFocus,
            isTrue,
            reason: '${step.name} 下备注框焦点不得中断',
          );
          expect(
            registry.noteCtrl.value.text,
            equals('午餐 wucan'),
            reason: '${step.name} 下备注组合文本零丢失',
          );
          expect(
            registry.noteCtrl.value.composing,
            equals(const TextRange(start: 3, end: 8)),
            reason: '${step.name} 下中文输入法未上屏 composing 区间零丢失',
          );
          expect(
            registry.amountCtrl.value.text,
            equals('128.50+36.20'),
            reason: '${step.name} 下算式文本零丢失',
          );
          expect(
            registry.amountCtrl.value.selection,
            equals(const TextSelection(baseOffset: 3, extentOffset: 7)),
            reason: '${step.name} 下算式中段选中选区零偏移',
          );
          expect(
            registry.preservedScrollOffset,
            equals(initialSnap.formScrollOffset),
            reason: '${step.name} 下表单滚动偏移记录零丢失',
          );
        }

        final AdaptivePostureShellState shellState =
            tester.state<AdaptivePostureShellState>(
          find.byType(AdaptivePostureShell),
        );
        shellState.closeEditorSheet();
        await tester.pumpAndSettle();
        shellState.openEditorSheet();
        await tester.pumpAndSettle();

        expect(
          identical(
            tester.state<EditableTextState>(
              find.descendant(
                of: find.byKey(
                  const ValueKey<String>('stable_editor_note_textfield'),
                  skipOffstage: false,
                ),
                matching: find.byType(EditableText, skipOffstage: false),
                skipOffstage: false,
              ),
            ),
            initialNoteEditableState,
          ),
          isTrue,
        );
        expect(registry.noteCtrl.value.text, equals('午餐 wucan'));
        expect(
          registry.amountCtrl.value.selection,
          equals(const TextSelection(baseOffset: 3, extentOffset: 7)),
        );
      },
    );
  });

  group('G-M1-02 (2) 全姿态 44pt/48pt/52pt 二维设备坐标触控热区与 24pt 物理折痕零跨越门禁', () {
    testWidgets(
      '遍历全部 6 组 Profile × 1.0x/3.0x：全可见点击热区 >= 44pt、盲操键盘与导航 >= 48pt、拇指球 >= 52pt、折痕禁区 0px 跨越',
      (WidgetTester tester) async {
        addTearDown(() => _resetTestView(tester));

        const List<HigTypographyScale> scales = <HigTypographyScale>[
          HigTypographyScale.standard1x,
          HigTypographyScale.ax3x,
        ];

        for (final HigTypographyScale scale in scales) {
          for (final _PostureFixture fixture in _allPostureFixtures) {
            _configureTestView(tester, fixture);
            final MaskedToastController toastCtrl = MaskedToastController();
            addTearDown(toastCtrl.dispose);

            await tester.pumpWidget(
              FortuneApp(
                key: ValueKey<String>('${fixture.name}_${scale.scaleFactor}'),
                scaleOverride: scale,
                toastController: toastCtrl,
                initialEditorOpen: true,
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '${fixture.name} @ ${scale.scaleFactor}x 渲染零异常',
            );

            final Finder allTargets = find.byType(HigTouchTarget);
            expect(allTargets, findsWidgets);
            for (final Element el in allTargets.evaluate()) {
              final HigTouchTarget targetWidget = el.widget as HigTouchTarget;
              final Rect rect = tester.getRect(find.byElementPredicate(
                (Element candidate) => identical(candidate, el),
              ));
              expect(
                rect.width,
                greaterThanOrEqualTo(
                  HigTouchTargets.minInteractiveDimension - 0.01,
                ),
                reason:
                    '${fixture.name} @ ${scale.scaleFactor}x 发现宽度低于 44pt 的控件 '
                    '(${targetWidget.semanticsLabel}): $rect',
              );
              expect(
                rect.height,
                greaterThanOrEqualTo(
                  HigTouchTargets.minInteractiveDimension - 0.01,
                ),
                reason:
                    '${fixture.name} @ ${scale.scaleFactor}x 发现高度低于 44pt 的控件 '
                    '(${targetWidget.semanticsLabel}): $rect',
              );
            }

            final Finder primaryNavs = find.byType(HigPrimaryNavItem);
            for (final Element el in primaryNavs.evaluate()) {
              final Rect rect = tester.getRect(find.byElementPredicate(
                (Element candidate) => identical(candidate, el),
              ));
              expect(
                rect.width,
                greaterThanOrEqualTo(
                  HigTouchTargets.minBlindControlDimension - 0.01,
                ),
              );
              expect(
                rect.height,
                greaterThanOrEqualTo(
                  HigTouchTargets.minBlindControlDimension - 0.01,
                ),
              );
            }

            if (fixture.expectedProfile ==
                LayoutProfile.tabletDualPaneCompactRail) {
              final Finder railTargets = find.descendant(
                of: find.byKey(const ValueKey<String>('shell_compact_72_rail')),
                matching: find.byType(HigTouchTarget),
              );
              expect(railTargets.evaluate().length, equals(7));
              for (final Element el in railTargets.evaluate()) {
                final Rect rect = tester.getRect(find.byElementPredicate(
                  (Element candidate) => identical(candidate, el),
                ));
                expect(rect.width, greaterThanOrEqualTo(47.99));
                expect(rect.height, greaterThanOrEqualTo(47.99));
              }
            }

            final Finder keypadTargets = find.descendant(
              of: find.byType(HigNumericKeypad),
              matching: find.byType(HigTouchTarget),
            );
            expect(keypadTargets.evaluate().length, equals(16));
            for (final Element el in keypadTargets.evaluate()) {
              final Rect rect = tester.getRect(find.byElementPredicate(
                (Element candidate) => identical(candidate, el),
              ));
              expect(
                rect.width,
                greaterThanOrEqualTo(
                  HigTouchTargets.minBlindControlDimension - 0.01,
                ),
                reason:
                    '${fixture.name} @ ${scale.scaleFactor}x 键盘键宽低于 48pt: $rect',
              );
              expect(
                rect.height,
                greaterThanOrEqualTo(
                  HigTouchTargets.minBlindControlDimension - 0.01,
                ),
                reason:
                    '${fixture.name} @ ${scale.scaleFactor}x 键盘键高低于 48pt: $rect',
              );
            }

            final Finder thumbFab = find.byType(HigThumbFab);
            for (final Element el in thumbFab.evaluate()) {
              final Rect rect = tester.getRect(find.byElementPredicate(
                (Element candidate) => identical(candidate, el),
              ));
              expect(
                rect.width,
                greaterThanOrEqualTo(
                  HigTouchTargets.mobileThumbFabDimension - 0.01,
                ),
              );
              expect(
                rect.height,
                greaterThanOrEqualTo(
                  HigTouchTargets.mobileThumbFabDimension - 0.01,
                ),
              );
            }

            final PostureMetrics metrics = PostureMetrics.resolve(
              viewportSize: fixture.size,
              displayFeatures: fixture.displayFeatures,
            );
            if (metrics.hingeExclusionRect != null) {
              final AdaptivePostureShellState shellState =
                  tester.state<AdaptivePostureShellState>(
                find.byType(AdaptivePostureShell),
              );
              shellState.openAdaptiveModal();
              toastCtrl.show('节点安全巡检完成');
              await tester.pumpAndSettle();

              final Rect editorBox = tester.getRect(
                find.byKey(const ValueKey<String>('stable_editor_host_surface')),
              );
              final Rect modalBox = tester.getRect(
                find.byKey(const ValueKey<String>('hig_adaptive_modal_card')),
              );
              final Rect toastBox = tester.getRect(
                find.byKey(const ValueKey<String>('masked_toast_banner')),
              );

              expect(
                metrics.isOverlayFreeFromHingeCrossing(editorBox),
                isTrue,
                reason: '${fixture.name} StableEditorHost 不得跨越 24pt 折痕禁区',
              );
              expect(
                metrics.isOverlayFreeFromHingeCrossing(modalBox),
                isTrue,
                reason: '${fixture.name} HigAdaptiveModal 不得跨越 24pt 折痕禁区',
              );
              expect(
                metrics.isOverlayFreeFromHingeCrossing(toastBox),
                isTrue,
                reason: '${fixture.name} MaskedToastOverlay 不得跨越 24pt 折痕禁区',
              );

              if (fixture.expectedProfile == LayoutProfile.foldableDualScreen) {
                final Rect leftNavBox = tester.getRect(
                  find.byKey(const ValueKey<String>('shell_bottom_nav_bar')),
                );
                expect(
                  metrics.isOverlayFreeFromHingeCrossing(leftNavBox),
                  isTrue,
                  reason: '双屏左翼四槽导航胶囊不得跨越中轴 24pt 折痕禁区',
                );
              }
            }

          }
        }
      },
    );
  });
}

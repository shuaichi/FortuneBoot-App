import 'dart:convert';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';

class _LayoutCase {
  const _LayoutCase({
    required this.name,
    required this.size,
    this.displayFeatures = const <DisplayFeature>[],
  });

  final String name;
  final Size size;
  final List<DisplayFeature> displayFeatures;
}

const List<_LayoutCase> _sixProfileCases = <_LayoutCase>[
  _LayoutCase(name: 'P01_phonePortrait_390x844', size: Size(390.0, 844.0)),
  _LayoutCase(name: 'P02_phoneLandscape_932x430', size: Size(932.0, 430.0)),
  _LayoutCase(
    name: 'P03_foldableHalfFold_840x1800',
    size: Size(840.0, 1800.0),
    displayFeatures: <DisplayFeature>[
      DisplayFeature(
        bounds: Rect.fromLTWH(0.0, 898.0, 840.0, 4.0),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      ),
    ],
  ),
  _LayoutCase(
    name: 'P04_foldableDualScreen_1800x1600',
    size: Size(1800.0, 1600.0),
    displayFeatures: <DisplayFeature>[
      DisplayFeature(
        bounds: Rect.fromLTWH(896.0, 0.0, 8.0, 1600.0),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureFlat,
      ),
    ],
  ),
  _LayoutCase(
    name: 'P05a_tabletCompactRail_640x716',
    size: Size(640.0, 716.0),
  ),
  _LayoutCase(
    name: 'P05b_tabletExpandedTree_768x716',
    size: Size(768.0, 716.0),
  ),
  _LayoutCase(
    name: 'P06_tabletThreeColumn_1056x768',
    size: Size(1056.0, 768.0),
  ),
];

void _applyViewport(WidgetTester tester, _LayoutCase c) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = c.size;
  tester.view.displayFeatures = c.displayFeatures;
}

void _resetViewport(WidgetTester tester) {
  tester.view.resetPhysicalSize();
  tester.view.resetDevicePixelRatio();
  tester.view.resetDisplayFeatures();
}

/// 收集当前屏幕所有可见 `Text`、`EditableText.controller.value.text` 与 `Semantics` 语义标签字符串。
List<String> _collectAllVisibleAndSemanticStrings(WidgetTester tester) {
  final List<String> collected = <String>[];

  for (final Element el in find.byType(Text).evaluate()) {
    final Text t = el.widget as Text;
    if (t.data != null && t.data!.isNotEmpty) {
      collected.add(t.data!);
    } else if (t.textSpan != null) {
      collected.add(t.textSpan!.toPlainText());
    }
  }

  for (final Element el in find.byType(EditableText).evaluate()) {
    final EditableText ed = el.widget as EditableText;
    if (ed.controller.value.text.isNotEmpty) {
      collected.add(ed.controller.value.text);
    }
  }

  for (final Element el in find.byType(Semantics).evaluate()) {
    final Semantics sem = el.widget as Semantics;
    final String? label = sem.properties.label;
    if (label != null && label.isNotEmpty) {
      collected.add(label);
    }
    final String? value = sem.properties.value;
    if (value != null && value.isNotEmpty) {
      collected.add(value);
    }
  }

  return collected;
}

void main() {
  group('G-M1-05 (1) AmountMaskCubit 全介质掩码、审计 JSON 递归脱敏、输入框 .value 锁定与余额校准空初值门禁', () {
    test('标准金额、无符号编辑字段、跨币种参考汇率、正反向比值、百分比、比例条/热力图与单据审计 JSON 零泄漏', () {
      final AmountMaskCubit cubit = AmountMaskCubit(initialHideAmounts: true);

      expect(
        cubit.formatMoney(DecimalMoney.parse('-128450.3456')),
        equals('¥ ••••'),
      );
      expect(
        cubit.formatMoney(
          DecimalMoney.parse('98.50'),
          currencyPrefix: '€',
          forcePlusSign: true,
        ),
        equals('€ ••••'),
      );
      expect(
        cubit.formatMoney(
          DecimalMoney.parse('45.80'),
          currencyPrefix: r'HK$',
        ),
        equals(r'HK$ ••••'),
      );
      expect(
        cubit.formatMoney(
          DecimalMoney.parse('1200'),
          currencyPrefix: r'NT$',
        ),
        equals(r'NT$ ••••'),
      );
      expect(
        cubit.formatMoney(
          DecimalMoney.parse('250.00'),
          currencyPrefix: 'SGD',
        ),
        equals('SGD ••••'),
      );

      expect(cubit.formatUnsignedField('128.50+36.20'), equals('••••'));
      expect(cubit.formatUnsignedField('   '), equals(''));
      expect(
        cubit.formatSemanticsLabel(visibleLabel: '支出 128.50 元'),
        equals('金额已隐藏'),
      );

      expect(
        cubit.formatReferenceRate(
          fromCurrency: 'USD',
          toCurrency: 'CNY',
          rate: Decimal.parse('7.2345'),
        ),
        equals('1 USD = •••• CNY'),
      );
      expect(
        cubit.formatReferenceRate(
          fromCurrency: 'USD',
          toCurrency: 'CNY',
          rate: Decimal.parse('7.2345'),
          labeled: true,
        ),
        equals('参考汇率 ••••'),
      );
      expect(
        cubit.formatForwardReverseRate(
          forwardRate: Decimal.parse('7.2345'),
          reverseRate: Decimal.parse('0.1382'),
        ),
        equals('•••• (反向 ••••)'),
      );

      expect(
        cubit.formatPercentage(Decimal.parse('18.65'), signed: true),
        equals('••%'),
      );
      expect(cubit.neutralizeShareRatio(0.82, itemCount: 4), equals(0.0));
      expect(
        cubit.neutralizeShareRatio(
          0.82,
          itemCount: 4,
          equalShareWhenHidden: true,
        ),
        closeTo(0.25, 0.0001),
      );
      expect(cubit.neutralizeHeatmapIntensity(4), equals(0));

      final String rawAuditJson = jsonEncode(<String, Object?>{
        'orderId': 1024,
        'billId': 8801,
        'status': 200,
        'currencyCode': 'USD',
        'pendingAmount': '320.00',
        'settled_amount': '180.00',
        'nestedSnapshot': <String, Object?>{
          'amount': 500.00,
          'bookConvertedAmount': '3617.25',
          'credit_limit': '50000.00',
          'apr': '4.35',
          'purchasePrice': '8999.00',
          'sold_price': '4500.00',
          'fee': '12.50',
          'discount': '5.00',
          'exchangeRate': '7.2345',
        },
      });
      final String maskedJsonStr = cubit.maskAuditJson(rawAuditJson)! as String;
      final Map<String, dynamic> maskedMap =
          jsonDecode(maskedJsonStr) as Map<String, dynamic>;

      expect(maskedMap['orderId'], equals(1024));
      expect(maskedMap['billId'], equals(8801));
      expect(maskedMap['status'], equals(200));
      expect(maskedMap['currencyCode'], equals('USD'));
      expect(maskedMap['pendingAmount'], equals('••••'));
      expect(maskedMap['settled_amount'], equals('••••'));

      final Map<String, dynamic> nested =
          maskedMap['nestedSnapshot'] as Map<String, dynamic>;
      for (final String key in nested.keys) {
        expect(nested[key], equals('••••'), reason: '审计敏感键 $key 必须脱敏为 ••••');
      }

      cubit.close();
    });

    testWidgets(
      'SensitiveAmountField 隐藏态锁定 readOnly 且底层 EditableText.controller.value.text 零原值残留；BalanceAdjustInputGuard 三场景强制置空禁提',
      (WidgetTester tester) async {
        final AmountMaskCubit maskCubit = AmountMaskCubit();
        final TextEditingController businessCtrl =
            TextEditingController(text: '58600.75');
        final BalanceAdjustInputGuard adjustGuard = BalanceAdjustInputGuard();
        addTearDown(() {
          maskCubit.close();
          businessCtrl.dispose();
          adjustGuard.dispose();
        });

        adjustGuard.targetBalanceController.text = '9999.00';
        adjustGuard.openForAccount(
          accountType: 1,
          accountId: 11,
          currentBookBalance: DecimalMoney.parse('3200.00'),
        );
        expect(adjustGuard.targetBalanceController.text, isEmpty);
        expect(adjustGuard.canSubmit(hideAmounts: false), isFalse);

        adjustGuard.targetBalanceController.text = '3200.00';
        expect(adjustGuard.canSubmit(hideAmounts: false), isFalse);

        adjustGuard.targetBalanceController.text = '3500.00';
        expect(adjustGuard.canSubmit(hideAmounts: false), isTrue);
        expect(adjustGuard.canSubmit(hideAmounts: true), isFalse);

        adjustGuard.switchAccountType(2);
        expect(adjustGuard.targetBalanceController.text, isEmpty);
        expect(adjustGuard.canSubmit(hideAmounts: false), isFalse);

        adjustGuard.targetBalanceController.text = '1200.00';
        adjustGuard.switchTargetAccount(
          accountId: 22,
          currentBookBalance: DecimalMoney.parse('800.00'),
        );
        expect(adjustGuard.targetBalanceController.text, isEmpty);
        expect(adjustGuard.canSubmit(hideAmounts: false), isFalse);

        await tester.pumpWidget(
          FortuneApp(
            amountMaskCubit: maskCubit,
          ),
        );
        await tester.pumpAndSettle();

        final Finder stageFilterField = find.byKey(
          const ValueKey<String>('stage_filter_min_amount_field'),
        );
        final Finder innerEditableFinder = find.descendant(
          of: stageFilterField,
          matching: find.byType(EditableText),
        );

        final EditableText editableBefore =
            tester.widget<EditableText>(innerEditableFinder);
        expect(editableBefore.readOnly, isFalse);
        expect(editableBefore.controller.value.text, equals('500.00'));

        maskCubit.setHideAmounts(true);
        await tester.pumpAndSettle();

        final EditableText editableHidden =
            tester.widget<EditableText>(innerEditableFinder);
        expect(editableHidden.readOnly, isTrue);
        expect(editableHidden.controller.value.text, equals('¥ ••••'));
        expect(editableHidden.controller.value.text.contains('500'), isFalse);

        maskCubit.setHideAmounts(false);
        await tester.pumpAndSettle();

        final EditableText editableRestored =
            tester.widget<EditableText>(innerEditableFinder);
        expect(editableRestored.readOnly, isFalse);
        expect(editableRestored.controller.value.text, equals('500.00'));
      },
    );

    testWidgets(
      r'开启 hideAmounts 后逐一触发超额核销、归物 +1 与全币种（¥/$/€/£/HK$/NT$/S$ 及 8 类 ISO 代码）动态 Toast：全屏 Text 与 Semantics 零数值泄漏',
      (WidgetTester tester) async {
        addTearDown(() => _resetViewport(tester));
        _applyViewport(tester, _sixProfileCases.first);

        final AmountMaskCubit maskCubit =
            AmountMaskCubit(initialHideAmounts: true);
        final MaskedToastController toastCtrl = MaskedToastController();
        addTearDown(() {
          maskCubit.close();
          toastCtrl.dispose();
        });

        await tester.pumpWidget(
          FortuneApp(
            amountMaskCubit: maskCubit,
            toastController: toastCtrl,
            initialEditorOpen: true,
          ),
        );
        await tester.pumpAndSettle();

        final List<(String, List<String>, List<String>)> toastScenarios =
            <(String, List<String>, List<String>)>[
          (
            '单据 #1024 本次结算 ¥500.00 超过待结金额 ¥320.00（超额 56.25%）',
            <String>['500.00', '320.00', '56.25'],
            <String>['#1024', '¥ ••••', '••%'],
          ),
          (
            r'归物 #88 已记录第 8 次使用，当前次均成本 HK$ 45.80（日均 ¥12.50）',
            <String>['45.80', '12.50'],
            <String>['#88', '第 8 次', r'HK$ ••••', '¥ ••••'],
          ),
          (
            r'多币种回执：+€ 88.90 / -£19.99 / $126.40 / NT$ 1,250 / S$ 36.50',
            <String>['88.90', '19.99', '126.40', '1,250', '36.50'],
            <String>[
              '€ ••••',
              '£ ••••',
              r'$ ••••',
              r'NT$ ••••',
              r'S$ ••••',
            ],
          ),
          (
            'ISO 结算：CNY 3,600.00 | 420.50 USD | EUR 95.20 | 880.00 HKD | JPY 15,800 | 210.75 SGD | 64.30 GBP',
            <String>[
              '3,600',
              '420.50',
              '95.20',
              '880.00',
              '15,800',
              '210.75',
              '64.30',
            ],
            <String>[
              'CNY ••••',
              'USD ••••',
              'EUR ••••',
              'HKD ••••',
              'JPY ••••',
              'SGD ••••',
              'GBP ••••',
            ],
          ),
          (
            '汇率变动：1 USD = 7.2345 CNY，正反向 7.2345 (反向 0.1382)，涨跌 +1.45%',
            <String>['7.2345', '0.1382', '1.45'],
            <String>['1 USD = •••• CNY', '•••• (反向 ••••)', '••%'],
          ),
        ];

        const List<String> stageSecrets = <String>[
          '128,450',
          '128450',
          '32,000',
          '8,640',
          '73.00',
          '7.2345',
          '0.1382',
        ];

        for (final (
              String rawToast,
              List<String> forbiddenDigits,
              List<String> expectedTokens,
            ) in toastScenarios) {
          toastCtrl.show(rawToast, severity: MaskedToastSeverity.warning);
          await tester.pumpAndSettle();

          final List<String> allRenderedStrings =
              _collectAllVisibleAndSemanticStrings(tester);
          final String joinedAll = allRenderedStrings.join('\n');

          for (final String secret in <String>[
            ...forbiddenDigits,
            ...stageSecrets,
          ]) {
            expect(
              joinedAll.contains(secret),
              isFalse,
              reason: 'hideAmounts 开启时屏幕与语义树泄漏了敏感数值 "$secret"！\n$joinedAll',
            );
          }

          for (final String expected in expectedTokens) {
            expect(
              joinedAll.contains(expected),
              isTrue,
              reason: '脱敏后应保留安全上下文或掩码标识 "$expected"',
            );
          }
        }
      },
    );
  });

  group('G-M1-05 (2) 6 组布局 Profile × 1.0x/3.0x 零越界、零单字竖排、零末行孤字与底键必达门禁', () {
    testWidgets(
      '遍历全部 6 组 Profile × 1.0x/3.0x（含侧栏/顶栏标志长文案与自适应弹窗）：0 越界、0 占位截断、0 单字竖排、0 末行孤字，且底行 0 与 完成入账 真实可点',
      (WidgetTester tester) async {
        addTearDown(() => _resetViewport(tester));

        const List<HigTypographyScale> scales = <HigTypographyScale>[
          HigTypographyScale.standard1x,
          HigTypographyScale.ax3x,
        ];

        for (final HigTypographyScale scale in scales) {
          for (final _LayoutCase layoutCase in _sixProfileCases) {
            _applyViewport(tester, layoutCase);
            final MaskedToastController toastCtrl = MaskedToastController();
            addTearDown(toastCtrl.dispose);

            await tester.pumpWidget(
              FortuneApp(
                key: ValueKey<String>('${layoutCase.name}_${scale.scaleFactor}'),
                scaleOverride: scale,
                toastController: toastCtrl,
                initialEditorOpen: true,
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '${layoutCase.name} @ ${scale.scaleFactor}x 舞台+记账台零越界异常',
            );

            for (final Element el in find.byType(BalancedCjkLabel).evaluate()) {
              final BalancedCjkLabel labelWidget =
                  el.widget as BalancedCjkLabel;
              final RenderObject? ro = el.renderObject;
              if (ro is! RenderBox || !ro.hasSize) {
                continue;
              }
              final TextStyle effectiveStyle =
                  DefaultTextStyle.of(el).style.merge(labelWidget.style);
              final double scaledFont =
                  scale.scale(effectiveStyle.fontSize ?? 14.0);

              if (labelWidget.text.trim().runes.length >= 2) {
                expect(
                  ro.size.width,
                  greaterThanOrEqualTo(scaledFont * 1.8),
                  reason:
                      '${layoutCase.name} @ ${scale.scaleFactor}x "${labelWidget.text}" 容器过窄 (${ro.size.width}px) 触发单字竖排',
                );
              }

              final Finder innerTextFinder = find.descendant(
                of: find.byElementPredicate(
                  (Element candidate) => identical(candidate, el),
                ),
                matching: find.byType(Text),
              );
              if (innerTextFinder.evaluate().isNotEmpty) {
                final Text innerText = tester.widget<Text>(innerTextFinder.first);
                final String renderedStr = innerText.data ?? '';
                final List<String> lines = BalancedCjkLabel.measureVisibleLines(
                  renderedText: renderedStr,
                  effectiveStyle: effectiveStyle,
                  textScaler: scale,
                  maxWidth: ro.size.width,
                );
                if (lines.length >= 2) {
                  expect(
                    lines.last.runes.length,
                    greaterThanOrEqualTo(2),
                    reason:
                        '${layoutCase.name} @ ${scale.scaleFactor}x "${labelWidget.text}" 出现末行单字孤行: $lines',
                  );
                }
              }
            }

            for (final Element el in find.byType(TextField).evaluate()) {
              final TextField tf = el.widget as TextField;
              final RenderBox box = el.renderObject! as RenderBox;
              expect(box.size.width, greaterThanOrEqualTo(120.0));
              if (tf.decoration?.hintText != null) {
                expect(
                  tf.decoration!.hintMaxLines ?? 1,
                  greaterThanOrEqualTo(2),
                  reason: '${layoutCase.name} 输入框占位符必须允许至少 2 行防 3.0x 截断',
                );
              }
            }

            if (scale == HigTypographyScale.ax3x) {
              final Finder key8Finder =
                  find.byKey(const ValueKey<String>('keypad_key_8'));
              final Finder key0Finder =
                  find.byKey(const ValueKey<String>('keypad_key_0'));
              final Finder commitFinder =
                  find.byKey(const ValueKey<String>('keypad_key_commit'));

              await tester.ensureVisible(key8Finder);
              await tester.pumpAndSettle();
              await tester.tap(key8Finder);
              await tester.pump();
              await tester.ensureVisible(key0Finder);
              await tester.pumpAndSettle();
              await tester.tap(key0Finder);
              await tester.pump();

              await tester.ensureVisible(commitFinder);
              await tester.pumpAndSettle();
              await tester.tap(commitFinder);
              await tester.pumpAndSettle();
              expect(
                tester.takeException(),
                isNull,
                reason: '${layoutCase.name} @ 3.0x 点击底行 0 与 完成入账 零异常',
              );
              expect(
                toastCtrl.current,
                isNotNull,
                reason: '${layoutCase.name} @ 3.0x 点击 完成入账 必须真实命中触发提交回执',
              );
              toastCtrl.dismiss();
              await tester.pumpAndSettle();
            }

            final AdaptivePostureShellState shellState =
                tester.state<AdaptivePostureShellState>(
              find.byType(AdaptivePostureShell),
            );
            shellState.openAdaptiveModal();
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '${layoutCase.name} @ ${scale.scaleFactor}x 打开 HigAdaptiveModal 零越界',
            );
            expect(
              find.byKey(const ValueKey<String>('hig_adaptive_modal_card')),
              findsOneWidget,
            );
            shellState.closeAdaptiveModal();
            await tester.pumpAndSettle();

          }
        }
      },
    );
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/settings_diagnostics/settings_diagnostics.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

Widget _buildBrandThemeHarness({
  required ActiveScopeCubit scopeCubit,
  required AmountMaskCubit maskCubit,
  required AppPreferencesCubit prefsCubit,
  HigTypographyScale? scaleOverride,
}) {
  return MultiBlocProvider(
    providers: <BlocProvider<dynamic>>[
      BlocProvider<ActiveScopeCubit>.value(value: scopeCubit),
      BlocProvider<AmountMaskCubit>.value(value: maskCubit),
      BlocProvider<AppPreferencesCubit>.value(value: prefsCubit),
    ],
    child: BlocBuilder<AppPreferencesCubit, AppPreferencesState>(
      bloc: prefsCubit,
      builder: (BuildContext context, AppPreferencesState prefs) {
        final ThemeMode resolvedMode = switch (prefs.themeMode) {
          AppThemePreferenceMode.light => ThemeMode.light,
          AppThemePreferenceMode.dark => ThemeMode.dark,
          AppThemePreferenceMode.system => ThemeMode.light,
        };
        final FinanceColorMode financeMode =
            FinanceColorMode.fromConverged(prefs.financeColorMode);
        final FortuneBrandTheme brand =
            FortuneBrandTheme.fromConverged(prefs.brandTheme);
        final Locale locale = prefs.localePreference == AppLocalePreference.en
            ? const Locale('en', 'US')
            : const Locale('zh', 'CN');

        return MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: locale,
          themeMode: resolvedMode,
          theme: buildFortuneThemeData(
            brightness: Brightness.light,
            financeColorMode: financeMode,
            brandTheme: brand,
            customThemePack: prefs.customThemePack,
          ),
          darkTheme: buildFortuneThemeData(
            brightness: Brightness.dark,
            financeColorMode: financeMode,
            brandTheme: brand,
            customThemePack: prefs.customThemePack,
          ),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (BuildContext ctx, Widget? child) {
            if (scaleOverride == null) {
              return child ?? const SizedBox.shrink();
            }
            return MediaQuery(
              data: MediaQuery.of(ctx).copyWith(textScaler: scaleOverride),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: Scaffold(
            body: Column(
              children: <Widget>[
                Expanded(
                  child: GlobalPreferencesView(cubit: prefsCubit),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    children: <Widget>[
                      HigThumbFab(
                        key: const ValueKey<String>('probe_thumb_fab'),
                        onTap: () {},
                      ),
                      const SizedBox(width: 8.0),
                      Expanded(
                        child: HigNumericKeypad(
                          expressionPreview: '128',
                          commitLabel: '完成入账',
                          commitEnabled: true,
                          onKeyTap: (_) {},
                          onEvaluateTap: () {},
                          onCommitTap: () {},
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

void main() {
  group('Official Brand Themes & Declarative Plugin Foundation Gate', () {
    test(
      '1. 新装默认激活「好记多彩」(vibrantCoral)，三套官方主题切换持久化零漂移且与 Mode C/D 无障碍色觉严格正交',
      () async {
        final InMemoryLegacyPreferencesDriver driver =
            InMemoryLegacyPreferencesDriver();
        final AppPreferencesStore store = AppPreferencesStore(
          preferencesDriver: driver,
        );

        final AppPreferencesState freshState = await store.loadInitialState();
        expect(
          freshState.brandTheme,
          equals(ConvergedBrandThemeId.vibrantCoral),
        );
        expect(freshState.customThemePack, isNull);

        final AppPreferencesCubit cubit = AppPreferencesCubit(
          store: store,
          initialState: freshState,
        );
        addTearDown(cubit.close);

        await cubit.setBrandTheme(ConvergedBrandThemeId.emeraldClassic);
        expect(
          cubit.state.brandTheme,
          equals(ConvergedBrandThemeId.emeraldClassic),
        );
        expect(
          await driver.readString(LegacyStorageKeys.v3BrandTheme),
          equals('emerald_classic'),
        );

        final AppPreferencesState reloaded = await AppPreferencesStore(
          preferencesDriver: driver,
        ).loadInitialState();
        expect(
          reloaded.brandTheme,
          equals(ConvergedBrandThemeId.emeraldClassic),
        );

        // 验证品牌主题与无障碍色觉模式正交：好记多彩 + Mode D（蓝收绯红支）流入色保持高对比度无障碍蓝而非珊瑚红
        final FortuneSemanticTheme coralModeD = FortuneSemanticTheme.resolve(
          brightness: Brightness.light,
          brandTheme: FortuneBrandTheme.vibrantCoral,
          financeColorMode: FinanceColorMode.modeD,
        );
        expect(
          coralModeD.focusBlue.solidFill,
          equals(HigColorTokens.brandCoralLight),
        );
        expect(
          coralModeD.positiveInflow.foreground,
          equals(HigColorTokens.focusBlueLight),
        );
        expect(
          coralModeD.negativeOutflow.foreground,
          equals(HigColorTokens.dangerCrimsonLight),
        );
      },
    );

    testWidgets(
      '2. View 6.4 主题风格选择器实时穿透悬浮 + 记账球、数字键盘托盘与分组画布，且 360x780 @ 3.0x 双语零溢出',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
          ..establishAuthenticatedSession(
            serverId: 'https://demo.fortuneboot.local:8443',
            userId: 1,
            username: 'admin',
            groupId: 10,
            groupRole: GroupRole.owner,
            bookId: 100,
          );
        final AmountMaskCubit maskCubit = AmountMaskCubit();
        final AppPreferencesCubit prefsCubit = AppPreferencesCubit(
          amountMaskCubit: maskCubit,
        );
        addTearDown(() async {
          await prefsCubit.close();
          await maskCubit.close();
          await scopeCubit.close();
        });

        await tester.pumpWidget(
          _buildBrandThemeHarness(
            scopeCubit: scopeCubit,
            maskCubit: maskCubit,
            prefsCubit: prefsCubit,
          ),
        );
        await tester.pumpAndSettle();

        Color currentFabFill() {
          final Finder fabBoxes = find.descendant(
            of: find.byKey(const ValueKey<String>('probe_thumb_fab')),
            matching: find.byType(DecoratedBox),
          );
          final BoxDecoration deco =
              tester.widget<DecoratedBox>(fabBoxes.first).decoration
                  as BoxDecoration;
          return deco.color!;
        }

        Color currentKeypadTrayFill() {
          final DecoratedBox tray = tester.widget<DecoratedBox>(
            find.byKey(const ValueKey<String>('hig_numeric_keypad_tray')),
          );
          return (tray.decoration as ShapeDecoration).color!;
        }

        // 初始默认「好记多彩」
        expect(currentFabFill(), equals(HigColorTokens.brandCoralLight));
        expect(
          currentKeypadTrayFill(),
          equals(HigColorTokens.coralStudioBackdropLight),
        );

        // 点击切换「翡翠经典」
        final Finder emeraldOption = find.byKey(
          const ValueKey<String>('pref_brand_theme_emerald_classic'),
        );
        await tester.ensureVisible(emeraldOption);
        await tester.tap(emeraldOption);
        await tester.pumpAndSettle();
        expect(currentFabFill(), equals(HigColorTokens.brandEmeraldLight));
        expect(
          currentKeypadTrayFill(),
          equals(HigColorTokens.emeraldStudioBackdropLight),
        );

        // 点击切换「深海经典」
        final Finder navyOption = find.byKey(
          const ValueKey<String>('pref_brand_theme_classic_navy'),
        );
        await tester.ensureVisible(navyOption);
        await tester.tap(navyOption);
        await tester.pumpAndSettle();
        expect(currentFabFill(), equals(HigColorTokens.focusBlueLight));
        expect(
          currentKeypadTrayFill(),
          equals(HigColorTokens.studioBackdropLight),
        );

        // 360x780 @ 3.0x AX5 极限无障碍大字阶（中文 + 英文）零溢出校验
        tester.view.physicalSize = const Size(360, 780);
        await tester.pumpWidget(
          _buildBrandThemeHarness(
            scopeCubit: scopeCubit,
            maskCubit: maskCubit,
            prefsCubit: prefsCubit,
            scaleOverride: HigTypographyScale.ax3x,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await prefsCubit.setLocalePreference(AppLocalePreference.en);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    test(
      '3. 声明式主题插件契约 (fortuneboot.theme.v1) 序列化回环与低对比度防白屏拦截门禁',
      () async {
        for (final FortuneThemePackSpec official
            in FortuneThemePackSpec.officialBuiltInPacks) {
          final String jsonText = official.toJsonString();
          final FortuneThemePackValidationResult parsed =
              FortuneThemePackSpec.parseAndValidateJson(
            jsonText,
            minContrast: FortuneThemePackSpec.officialSystemContrastFloor,
          );
          expect(parsed.isValid, isTrue, reason: parsed.errors.join('\n'));
          expect(parsed.pack!.id, equals(official.id));
        }

        // 模拟外部用户导入低对比度“白底浅灰字”劣质主题包 -> 必须被 >= 4.50:1 安全门禁拒绝
        final Map<String, Object?> badJsonMap =
            FortuneThemePackSpec.officialVibrantCoral.toJsonMap();
        final Map<String, Object?> badLight = Map<String, Object?>.from(
          badJsonMap['light']! as Map<String, Object?>,
        );
        badLight['primaryInk'] = '#EAEAEA';
        badLight['cardPrimary'] = '#FFFFFF';
        badJsonMap['id'] = 'broken_white_on_white';
        badJsonMap['light'] = badLight;

        final FortuneThemePackSpec brokenCandidate = FortuneThemePackSpec(
          id: 'broken_white_on_white',
          nameZh: '低对比坏包',
          nameEn: 'Broken Low Contrast',
          light: FortuneThemePolarityTokens.tryFromJsonMap(
            badLight,
            <String>[],
            polarityLabel: 'light',
          )!,
          dark: FortuneThemePackSpec.officialVibrantCoral.dark,
        );
        final FortuneThemePackValidationResult rejected =
            FortuneThemePackSpec.parseAndValidateJson(
          brokenCandidate.toJsonString(),
        );
        expect(rejected.isValid, isFalse);
        expect(rejected.errors, isNotEmpty);

        // 合法外部主题包安装与切回官方主题自动解绑闭环
        final InMemoryLegacyPreferencesDriver driver =
            InMemoryLegacyPreferencesDriver();
        final AppPreferencesCubit cubit = AppPreferencesCubit(
          store: AppPreferencesStore(preferencesDriver: driver),
        );
        addTearDown(cubit.close);

        final String customPackJson = FortuneThemePackSpec(
          id: 'community_plum_ledger',
          nameZh: '社区梅子账本',
          nameEn: 'Community Plum Ledger',
          author: 'IndieCreator',
          light: FortuneThemePackSpec.officialVibrantCoral.light,
          dark: FortuneThemePackSpec.officialVibrantCoral.dark,
        ).toJsonString();

        final FortuneThemePackValidationResult applied =
            await cubit.applyCustomThemePackJson(customPackJson);
        expect(applied.isValid, isTrue);
        expect(cubit.state.customThemePack?.id, equals('community_plum_ledger'));

        await cubit.setBrandTheme(ConvergedBrandThemeId.classicNavy);
        expect(cubit.state.customThemePack, isNull);
        expect(
          cubit.state.brandTheme,
          equals(ConvergedBrandThemeId.classicNavy),
        );
      },
    );
  });
}

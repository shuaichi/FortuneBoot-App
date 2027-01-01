import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/settings_diagnostics/settings_diagnostics.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

Widget _buildFiveThemesHarness({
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
          ),
          darkTheme: buildFortuneThemeData(
            brightness: Brightness.dark,
            financeColorMode: financeMode,
            brandTheme: brand,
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
  group('Five Official Built-in Brand Themes Gate', () {
    test(
      '1. 新装默认激活「好记多彩」，五套内置官方主题持久化无损回环且与 Mode C/D 无障碍蓝严格正交',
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

        final AppPreferencesCubit cubit = AppPreferencesCubit(
          store: store,
          initialState: freshState,
        );
        addTearDown(cubit.close);

        for (final ConvergedBrandThemeId target
            in ConvergedBrandThemeId.values) {
          await cubit.setBrandTheme(target);
          expect(cubit.state.brandTheme, equals(target));
          final AppPreferencesState reloaded = await AppPreferencesStore(
            preferencesDriver: driver,
          ).loadInitialState();
          expect(reloaded.brandTheme, equals(target));
        }

        // 验证宣纸墨韵浅色采用古法宣纸 #F3EDE0 画布、象牙宣白 #FFFEFA 卡片、松烟深墨 #241C15 与朱砂印泥红 #9E2A2B
        final FortuneSemanticTheme xuanLight = FortuneSemanticTheme.resolve(
          brightness: Brightness.light,
          brandTheme: FortuneBrandTheme.xuanPaperInk,
        );
        expect(
          xuanLight.surfaces.groupedCanvas,
          equals(HigColorTokens.xuanCanvasLight),
        );
        expect(
          xuanLight.surfaces.cardPrimary,
          equals(HigColorTokens.xuanCardPrimaryLight),
        );
        expect(
          xuanLight.surfaces.primaryInk,
          equals(HigColorTokens.xuanPrimaryInkLight),
        );
        expect(
          xuanLight.focusBlue.solidFill,
          equals(HigColorTokens.brandXuanCinnabarLight),
        );
        expect(
          xuanLight.focusBlue.onSolidForeground,
          equals(HigColorTokens.xuanCardPrimaryLight),
        );

        // 验证深海黑金光学对比：夜间实心鎏金底 (#D4AF37) 配黑曜字 (#14161A)，日间私行黑卡底 (#1B1F27) 配亮金字 (#F5D061)
        final FortuneSemanticTheme obsidianDark = FortuneSemanticTheme.resolve(
          brightness: Brightness.dark,
          brandTheme: FortuneBrandTheme.obsidianGold,
        );
        expect(
          obsidianDark.focusBlue.solidFill,
          equals(HigColorTokens.brandMetallicGoldDark),
        );
        expect(
          obsidianDark.focusBlue.onSolidForeground,
          equals(HigColorTokens.obsidianInkDark),
        );

        final FortuneSemanticTheme obsidianLightModeD =
            FortuneSemanticTheme.resolve(
          brightness: Brightness.light,
          brandTheme: FortuneBrandTheme.obsidianGold,
          financeColorMode: FinanceColorMode.modeD,
        );
        expect(
          obsidianLightModeD.focusBlue.solidFill,
          equals(HigColorTokens.obsidianSurfaceSolid),
        );
        expect(
          obsidianLightModeD.focusBlue.onSolidForeground,
          equals(HigColorTokens.obsidianOnSolidGoldLight),
        );
        expect(
          obsidianLightModeD.positiveInflow.foreground,
          equals(HigColorTokens.focusBlueLight),
        );
        expect(
          obsidianLightModeD.negativeOutflow.foreground,
          equals(HigColorTokens.dangerCrimsonLight),
        );
      },
    );

    testWidgets(
      '2. View 6.4 五行主题列表等宽对齐、实时穿透悬浮 + 记账球（含黑金反色图标）与数字键盘，且 360x780 @ 3.0x 双语零溢出',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 1080);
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
          _buildFiveThemesHarness(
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

        Color currentFabIconColor() {
          final Finder fabIcon = find.descendant(
            of: find.byKey(const ValueKey<String>('probe_thumb_fab')),
            matching: find.byIcon(Icons.add_rounded),
          );
          return tester.widget<Icon>(fabIcon).color!;
        }

        Color currentKeypadTrayFill() {
          final DecoratedBox tray = tester.widget<DecoratedBox>(
            find.byKey(const ValueKey<String>('hig_numeric_keypad_tray')),
          );
          return (tray.decoration as ShapeDecoration).color!;
        }

        // 校验五套主题选项行左右边缘像素级等宽对齐
        final List<Rect> rowRects = <Rect>[];
        for (final FortuneBrandTheme brand in FortuneBrandTheme.values) {
          final Finder rowFinder = find.byKey(
            ValueKey<String>('pref_brand_theme_${brand.storageKey}'),
          );
          await tester.ensureVisible(rowFinder);
          await tester.pumpAndSettle();
          rowRects.add(tester.getRect(rowFinder));
        }
        for (int i = 1; i < rowRects.length; i++) {
          expect(rowRects[i].left, closeTo(rowRects.first.left, 0.01));
          expect(rowRects[i].right, closeTo(rowRects.first.right, 0.01));
        }

        // 初始默认「好记多彩」
        expect(currentFabFill(), equals(HigColorTokens.brandCoralLight));
        expect(currentFabIconColor(), equals(HigColorTokens.cardPrimaryLight));

        // 切换「翡翠经典」
        final Finder emeraldRow = find.byKey(
          const ValueKey<String>('pref_brand_theme_emerald_classic'),
        );
        await tester.ensureVisible(emeraldRow);
        await tester.tap(emeraldRow);
        await tester.pumpAndSettle();
        expect(currentFabFill(), equals(HigColorTokens.brandEmeraldLight));
        expect(
          currentKeypadTrayFill(),
          equals(HigColorTokens.emeraldStudioBackdropLight),
        );

        // 切换「宣纸墨韵」
        final Finder xuanRow = find.byKey(
          const ValueKey<String>('pref_brand_theme_xuan_paper_ink'),
        );
        await tester.ensureVisible(xuanRow);
        await tester.tap(xuanRow);
        await tester.pumpAndSettle();
        expect(
          currentFabFill(),
          equals(HigColorTokens.brandXuanCinnabarLight),
        );
        expect(
          currentFabIconColor(),
          equals(HigColorTokens.xuanCardPrimaryLight),
        );
        expect(
          currentKeypadTrayFill(),
          equals(HigColorTokens.xuanStudioBackdropLight),
        );

        // 切换「深海黑金」（浅色态：黑曜按钮 + 亮金 + 号；切换暗色态：鎏金按钮 + 黑曜 + 号）
        final Finder obsidianRow = find.byKey(
          const ValueKey<String>('pref_brand_theme_obsidian_gold'),
        );
        await tester.ensureVisible(obsidianRow);
        await tester.tap(obsidianRow);
        await tester.pumpAndSettle();
        expect(currentFabFill(), equals(HigColorTokens.obsidianSurfaceSolid));
        expect(
          currentFabIconColor(),
          equals(HigColorTokens.obsidianOnSolidGoldLight),
        );

        await prefsCubit.setThemeMode(AppThemePreferenceMode.dark);
        await tester.pumpAndSettle();
        expect(
          currentFabFill(),
          equals(HigColorTokens.brandMetallicGoldDark),
        );
        expect(currentFabIconColor(), equals(HigColorTokens.obsidianInkDark));

        // 360x780 @ 3.0x AX5 极限无障碍大字阶（中文 + 英文）零溢出校验
        tester.view.physicalSize = const Size(360, 780);
        await tester.pumpWidget(
          _buildFiveThemesHarness(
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
  });
}

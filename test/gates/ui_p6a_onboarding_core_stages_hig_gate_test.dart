import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
import 'package:fortuneboot/app/shell/stable_editor_host.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/auth_onboarding/auth_onboarding.dart';
import 'package:fortuneboot/features/bills/bills.dart';
import 'package:fortuneboot/features/currencies/currencies.dart';
import 'package:fortuneboot/features/dashboard/dashboard.dart';
import 'package:fortuneboot/features/dictionaries/dictionaries.dart';
import 'package:fortuneboot/features/quick_add/quick_add.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

Widget _wrapHigTestApp({
  required Widget child,
  ActiveScopeCubit? scopeCubit,
  AmountMaskCubit? maskCubit,
  BusinessModalHostCubit? modalCubit,
  HigTypographyScale scale = HigTypographyScale.standard1x,
  Locale locale = const Locale('zh', 'CN'),
}) {
  final ActiveScopeCubit effectiveScope = scopeCubit ?? ActiveScopeCubit();
  final AmountMaskCubit effectiveMask = maskCubit ?? AmountMaskCubit();
  final BusinessModalHostCubit effectiveModal =
      modalCubit ?? BusinessModalHostCubit();

  return MultiBlocProvider(
    providers: <BlocProvider<dynamic>>[
      BlocProvider<ActiveScopeCubit>.value(value: effectiveScope),
      BlocProvider<AmountMaskCubit>.value(value: effectiveMask),
      BlocProvider<BusinessModalHostCubit>.value(value: effectiveModal),
    ],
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
      theme: buildFortuneThemeData(
        brightness: Brightness.light,
      ),
      builder: (BuildContext context, Widget? inner) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: scale),
          child: inner ?? const SizedBox.shrink(),
        );
      },
      home: Scaffold(body: child),
    ),
  );
}

class _StubAuthOnboardingApiService extends AuthOnboardingApiService {
  _StubAuthOnboardingApiService({
    required super.apiClientResolver,
    required super.tlsClientFactory,
    required super.activeSessionVault,
    required super.outboxStore,
    required super.activeScopeCubit,
  });

  @override
  Future<List<RoleDto>> fetchAllowRegisterRoles(ServerOriginKey origin) async {
    return const <RoleDto>[
      RoleDto(roleId: 2, roleName: '普通成员'),
    ];
  }
}

void main() {
  group('UI-P6A 首分钟 4 大 P0 清零、无框果味输入、单层二级顶栏与核心舞台 HIG 门禁 (Suite #28)', () {
    testWidgets(
      '1. 默认语言中文锚定 + L4A 无框果味输入 (InputBorder.none / 3.0x) + 全仓 lib/ 零特殊 Unicode 三角符与核心舞台零 OutlineInputBorder',
      (WidgetTester tester) async {
        // 1a. 未显式设置英文偏好时，FortuneApp 默认锚定 zh_CN，杜绝外壳英文与业务卡中文同屏撕裂
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        await tester.pumpWidget(const FortuneApp());
        await tester.pumpAndSettle();
        expect(find.text('总览'), findsWidgets);
        final List<String> defaultNavLabels = tester
            .widgetList<HigPrimaryNavItem>(find.byType(HigPrimaryNavItem))
            .map((HigPrimaryNavItem item) => item.label)
            .toList(growable: false);
        expect(
          defaultNavLabels,
          containsAll(<String>['总览', '流水', '资产', '洞察']),
        );
        expect(defaultNavLabels, isNot(contains('Overview')));
        expect(defaultNavLabels, isNot(contains('Ledger')));
        expect(find.text('Overview'), findsNothing);

        // 单元测试显式传入 Locale('en') 仍正常响应英文国际化
        await tester.pumpWidget(
          const FortuneApp(locale: Locale('en')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Overview'), findsWidgets);
        final List<String> englishNavLabels = tester
            .widgetList<HigPrimaryNavItem>(find.byType(HigPrimaryNavItem))
            .map((HigPrimaryNavItem item) => item.label)
            .toList(growable: false);
        expect(
          englishNavLabels,
          containsAll(<String>['Overview', 'Ledger', 'Assets', 'Insights']),
        );

        // 1b. L4A HigCupertinoTextFieldRow & HigCupertinoSearchField 无框输入与 3.0x 大字阶零叠印/零溢出验证
        tester.view.physicalSize = const Size(360, 780);

        final TextEditingController urlController = TextEditingController(
          text: 'https://book.example.com:9443',
        );
        final TextEditingController searchController = TextEditingController();
        addTearDown(() {
          urlController.dispose();
          searchController.dispose();
        });
        String latestSearch = '';

        await tester.pumpWidget(
          _wrapHigTestApp(
            scale: HigTypographyScale.ax3x,
            child: SingleChildScrollView(
              child: Column(
                children: <Widget>[
                  HigCupertinoSearchField(
                    key: const ValueKey<String>('p6a_test_search_field'),
                    controller: searchController,
                    hintText: '搜索分类或备注',
                    onChanged: (String value) => latestSearch = value,
                    onClear: () => latestSearch = '',
                  ),
                  HigGroupedSectionCard(
                    child: HigCupertinoTextFieldRow(
                      key: const ValueKey<String>('p6a_test_url_row'),
                      label: '服务器地址',
                      controller: urlController,
                      hintText: 'https://your-domain:port',
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('服务器地址'), findsOneWidget);

        final Iterable<TextField> textFields = tester.widgetList<TextField>(
          find.byType(TextField),
        );
        expect(textFields.length, equals(2));
        for (final TextField field in textFields) {
          final InputDecoration? decoration = field.decoration;
          expect(decoration, isNotNull);
          expect(decoration!.labelText, isNull);
          expect(decoration.border, equals(InputBorder.none));
          expect(decoration.enabledBorder, equals(InputBorder.none));
          expect(decoration.focusedBorder, equals(InputBorder.none));
        }

        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey<String>('p6a_test_search_field')),
            matching: find.byType(TextField),
          ),
          '餐饮',
        );
        await tester.pumpAndSettle();
        expect(latestSearch, equals('餐饮'));

        // 1c. 真实源码路径与全仓 lib/ 字符串契约核验：零 // ignore:、零特殊几何三角符、改造域零 OutlineInputBorder
        final String fortuneAppSource = File(
          'lib/app/fortune_app.dart',
        ).readAsStringSync();
        expect(
          fortuneAppSource.contains("const Locale('zh', 'CN')"),
          isTrue,
        );

        final String dashboardSource = File(
          'lib/features/dashboard/presentation/dashboard_screen.dart',
        ).readAsStringSync();
        expect(
          dashboardSource.contains('dashboard_zero_account_onboarding_card'),
          isTrue,
        );

        final String zhLocaleJson = File(
          'lib/l10n/locales/zh_CN.json',
        ).readAsStringSync();

        final String balanceAdjustSource = File(
          'lib/features/accounts/modals/balance_adjust_modal.dart',
        ).readAsStringSync();
        expect(balanceAdjustSource.contains("accounts.s_fd810aa9"), isTrue);
        expect(balanceAdjustSource.contains("accounts.s_fad96b70"), isTrue);
        expect(zhLocaleJson.contains('"accounts.s_fd810aa9": "账本记录余额"'), isTrue);
        expect(zhLocaleJson.contains('"accounts.s_fad96b70": "账户当前实际余额"'), isTrue);

        final String groupsBooksSource = File(
          'lib/features/groups_books/presentation/groups_books_governance_view.dart',
        ).readAsStringSync();
        expect(groupsBooksSource.contains("groups_books.s_686b37c2"), isTrue);
        expect(zhLocaleJson.contains('"groups_books.s_686b37c2": "当前使用中"'), isTrue);

        final RegExp forbiddenTriangles = RegExp('[▾⌄▼▸▴◀▶▽△☒]');
        final List<File> libFiles = Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((File f) => f.path.endsWith('.dart'))
            .toList(growable: false);
        expect(libFiles, isNotEmpty);

        const List<String> uiP6aBorderlessScopes = <String>[
          'lib/features/auth_onboarding/',
          'lib/features/accounts/',
          'lib/features/groups_books/',
          'lib/features/dictionaries/',
          'lib/features/bills/',
          'lib/features/dashboard/',
          'lib/features/currencies/',
          'lib/features/settings_diagnostics/',
          'lib/features/quick_add/',
        ];

        for (final File file in libFiles) {
          final String normalizedPath = file.path.replaceAll(r'\', '/');
          final List<String> lines = file.readAsLinesSync();
          for (int i = 0; i < lines.length; i++) {
            final String line = lines[i];
            final String trimmed = line.trim();
            expect(
              trimmed.contains('// ignore:'),
              isFalse,
              reason: '严禁使用 // ignore: ($normalizedPath:${i + 1})',
            );
            if (trimmed.startsWith('//')) {
              continue;
            }
            expect(
              forbiddenTriangles.hasMatch(line),
              isFalse,
              reason:
                  '检出易裂为 ☒ 豆腐块的特殊 Unicode 三角字符 ($normalizedPath:${i + 1}): $trimmed',
            );
            if (uiP6aBorderlessScopes.any(normalizedPath.startsWith)) {
              expect(
                line.contains('OutlineInputBorder('),
                isFalse,
                reason:
                    'UI-P6A 改造域必须全面替换为无框 HigCupertinoTextFieldRow / HigCupertinoSearchField ($normalizedPath:${i + 1})',
              );
            }
          }
        }
      },
    );

    testWidgets(
      '2. 0 账户冷启动破局与记账台提交防呆：总览 0 账户引导卡 + 记账台「+ 创建首个资金账户」闭环回填 + 0 金额主提交键禁用',
      (WidgetTester tester) async {
        final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
          ..establishAuthenticatedSession(
            serverId: 'https://haoji.example.com:443',
            userId: 101,
            username: 'alice',
            groupId: 10,
            groupRole: GroupRole.owner,
            bookId: 201,
          );
        addTearDown(scopeCubit.close);

        // 2a. 总览页 0 账户新手引导卡紧邻净资产主卡下方渲染，点击触发新建账户回调
        int createTapCount = 0;
        final DashboardCubit dashCubit = DashboardCubit(
          apiService: DashboardApiService(apiClientProvider: () => null),
          activeScopeCubit: scopeCubit,
        );
        addTearDown(dashCubit.close);

        await tester.pumpWidget(
          _wrapHigTestApp(
            scopeCubit: scopeCubit,
            child: DashboardScreen(
              cubit: dashCubit,
              showZeroAccountOnboardingCard: true,
              onCreateFirstAccountTap: () => createTapCount += 1,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('dashboard_zero_account_onboarding_card'),
          ),
          findsOneWidget,
        );
        expect(
          find.text('开启第一笔账单：请先添加一个常用资金账户（如微信、支付宝或储蓄卡）'),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(
            const ValueKey<String>('dashboard_create_first_account_btn'),
          ),
        );
        await tester.pump();
        expect(createTapCount, equals(1));

        // 2b. 记账台 0 账户直通创建回填与 0 金额主提交按钮禁用防呆
        final QuickAddCubit qaCubit = QuickAddCubit(
          apiService: QuickAddApiService(apiClientProvider: () => null),
          activeScopeCubit: scopeCubit,
          dictionariesLookupPort:
              DictionariesApiService(apiClientProvider: () => null),
          accountsLookupPort: AccountsApiService(apiClientProvider: () => null),
          fxRateLookupPort: CurrenciesApiService(apiClientProvider: () => null),
        );
        addTearDown(qaCubit.close);

        qaCubit.emit(
          qaCubit.state.copyWith(
            accountsLoaded: true,
            accountsSnapshot: GroupQuickAddAccountsSnapshot(groupId: 10),
            dictionaries: BookFilterDictionariesSnapshot(
              bookId: 201,
              categories: const <FilterDictionaryOptionDto>[
                FilterDictionaryOptionDto(
                  id: 11,
                  name: '餐饮美食',
                  categoryType: CategoryTypeEnum.expense,
                ),
              ],
            ),
            selectedPrimaryCategoryId: 11,
            selectedPrimaryCategoryName: '餐饮美食',
            mainExpression: '',
          ),
        );

        final EditorControllerRegistry controllers = EditorControllerRegistry();
        addTearDown(controllers.dispose);
        int quickAddCreateAccountCalls = 0;

        await tester.pumpWidget(
          _wrapHigTestApp(
            scopeCubit: scopeCubit,
            child: Builder(
              builder: (BuildContext ctx) {
                return StableEditorHost(
                  controllers: controllers,
                  posture: PostureMetrics.fromMediaQuery(MediaQuery.of(ctx)),
                  quickAddCubit: qaCubit,
                  onCreateFirstAccountRequested: ({
                    required bool forTransferTarget,
                  }) async {
                    quickAddCreateAccountCalls += 1;
                    final EnabledAccountOptionDto created =
                        EnabledAccountOptionDto(
                      accountId: 501,
                      groupId: 10,
                      accountName: '招商银行储蓄卡',
                      accountType: AccountTypeEnum.current,
                      balance: DecimalMoney.parse('1000.00'),
                    );
                    qaCubit.emit(
                      qaCubit.state.copyWith(
                        accountsLoaded: true,
                        accountsSnapshot: GroupQuickAddAccountsSnapshot(
                          groupId: 10,
                          enabledAccounts: <EnabledAccountOptionDto>[created],
                          allKnownAccountsById: <int, EnabledAccountOptionDto>{
                            501: created,
                          },
                        ),
                        selectedAccountId: 501,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 0 账户时核心白卡账户行高亮展示「+ 创建首个资金账户」，且金额为空/0 时键盘右下角「完成入账」处于禁用态
        expect(find.text('+ 创建首个资金账户'), findsOneWidget);
        expect(
          tester
              .widget<HigTouchTarget>(
                find.byKey(const ValueKey<String>('keypad_key_commit')),
              )
              .onTap,
          isNull,
        );

        // 点击「+ 创建首个资金账户」触发模态创建闭环并自动选中回填新账户（同时收起数字键盘呈现底栏按钮）
        await tester.tap(
          find.byKey(
            const ValueKey<String>('quick_add_primary_account_picker_row'),
          ),
        );
        await tester.pumpAndSettle();
        expect(quickAddCreateAccountCalls, equals(1));
        expect(qaCubit.state.selectedAccountId, equals(501));
        expect(find.textContaining('招商银行储蓄卡'), findsOneWidget);

        // 此时金额仍为 0，收起态底栏「完成入账」保持柔和禁用防呆
        expect(
          qaCubit.state.isCommitReady(hasAuthenticatedSession: true),
          isFalse,
        );
        expect(
          tester
              .widget<HigButton>(
                find.byKey(
                  const ValueKey<String>('quick_add_collapsed_commit_btn'),
                ),
              )
              .onPressed,
          isNull,
        );

        // 输入有效非零金额 68 后，主提交按钮立即点亮可点
        qaCubit.onUserEditedMainExpression('68');
        await tester.pumpAndSettle();
        expect(
          qaCubit.state.isCommitReady(hasAuthenticatedSession: true),
          isTrue,
        );
        expect(
          tester
              .widget<HigButton>(
                find.byKey(
                  const ValueKey<String>('quick_add_collapsed_commit_btn'),
                ),
              )
              .onPressed,
          isNotNull,
        );
      },
    );

    testWidgets(
      '3. 二级子页单层沉浸顶栏同步隐藏主舞台顶栏与悬浮底栏 + 首次连接引导单页化与 TOFU 64 位 SHA-256 强核验门禁',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(const FortuneApp());
        await tester.pumpAndSettle();

        // 3a. 一级主舞台同时渲染作用域胶囊、防窥眼、头像入口及底部悬浮导航坞
        expect(
          find.byKey(const ValueKey<String>('hig_header_scope_pill')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('hig_header_eye_toggle_btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('hig_header_avatar_settings_btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('hig_floating_glass_tab_capsule'),
          ),
          findsOneWidget,
        );

        final AdaptivePostureShellState shell =
            tester.state<AdaptivePostureShellState>(
          find.byType(AdaptivePostureShell),
        );

        for (final ShellSecondarySubView subView in <ShellSecondarySubView>[
          ShellSecondarySubView.groupsBooksGovernance,
          ShellSecondarySubView.dictionariesGovernance,
          ShellSecondarySubView.userProfileCenter,
          ShellSecondarySubView.globalPreferencesCenter,
          ShellSecondarySubView.diagnosticsAuditCenter,
          ShellSecondarySubView.billImportExportCenter,
        ]) {
          shell.showSecondarySubView(subView);
          await tester.pumpAndSettle();

          // 单层毛玻璃 Cupertino 导航栏生效，主舞台顶栏三控件与悬浮底栏同步全部隐藏
          expect(
            find.byKey(
              const ValueKey<String>('hig_secondary_cupertino_nav_bar'),
            ),
            findsOneWidget,
            reason: '$subView 必须渲染单层 Cupertino 毛玻璃导航顶栏',
          );
          expect(
            find.byKey(const ValueKey<String>('hig_header_scope_pill')),
            findsNothing,
            reason: '$subView 严禁叠罗汉残留主舞台 [分组·账本] 胶囊',
          );
          expect(
            find.byKey(const ValueKey<String>('hig_header_eye_toggle_btn')),
            findsNothing,
          );
          expect(
            find.byKey(
              const ValueKey<String>('hig_header_avatar_settings_btn'),
            ),
            findsNothing,
            reason: '$subView 严禁残留头像按钮造成无限套娃弹窗',
          );
          expect(
            find.byKey(
              const ValueKey<String>('hig_floating_glass_tab_capsule'),
            ),
            findsNothing,
            reason: '$subView 必须同步隐藏主舞台底部悬浮导航坞',
          );

          final Size backSize = tester.getSize(
            find.byKey(const ValueKey<String>('hig_header_subview_back_btn')),
          );
          expect(backSize.width, greaterThanOrEqualTo(44.0));
          expect(backSize.height, greaterThanOrEqualTo(44.0));

          await tester.tap(
            find.byKey(const ValueKey<String>('hig_header_subview_back_btn')),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(
              const ValueKey<String>('hig_floating_glass_tab_capsule'),
            ),
            findsOneWidget,
          );
        }

        // 3b. 首次连接引导拆分：未连接首屏仅展示「连接好记服务器」，握手后平滑切换登录 <-> 注册
        final InMemorySecureVault vault = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver prefs =
            InMemoryLegacyPreferencesDriver();
        final TrustedCertFingerprintStore pinStore =
            TrustedCertFingerprintStore(secureVault: vault);
        final TrustedServerClockTracker clockTracker =
            TrustedServerClockTracker();
        final TofuTlsHttpClientFactory tlsFactory = TofuTlsHttpClientFactory(
          pinStore: pinStore,
        );
        final ActiveSessionVault sessionVault = ActiveSessionVault(
          secureVault: vault,
        );
        final ServerRevocationOutboxStore outboxStore =
            ServerRevocationOutboxStore(
          secureVault: vault,
          tlsClientFactory: tlsFactory,
          clockTracker: clockTracker,
        );
        final ActiveScopeCubit authScope = ActiveScopeCubit();
        final List<FortuneApiClient> openedClients = <FortuneApiClient>[];

        final AuthOnboardingCubit authCubit = AuthOnboardingCubit(
          apiService: _StubAuthOnboardingApiService(
            apiClientResolver: (ServerOriginKey origin) {
              final FortuneApiClient client = FortuneApiClient(
                origin: origin,
                tlsClientFactory: tlsFactory,
                activeSessionVault: sessionVault,
                outboxStore: outboxStore,
                clockTracker: clockTracker,
                scopeReader: authScope,
              );
              openedClients.add(client);
              return client;
            },
            tlsClientFactory: tlsFactory,
            activeSessionVault: sessionVault,
            outboxStore: outboxStore,
            activeScopeCubit: authScope,
          ),
          historyStore: ServerHistoryStore(preferencesDriver: prefs),
          pinStore: pinStore,
          outboxStore: outboxStore,
          activeScopeCubit: authScope,
        );
        addTearDown(() async {
          for (final FortuneApiClient client in openedClients) {
            client.close(force: true);
          }
          await authCubit.close();
          await authScope.close();
          await sessionVault.dispose();
        });

        await tester.pumpWidget(
          _wrapHigTestApp(
            scopeCubit: authScope,
            child: AuthOnboardingScreen(cubit: authCubit),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('连接好记服务器'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('view_1_1_server_connection')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('view_1_2_rsa_login')),
          findsNothing,
        );

        final ServerOriginKey connectedOrigin =
            ServerOriginKey.fromValidatedUri(
          Uri.parse('https://my-box.example.com:9443'),
        );
        authCubit.emit(
          authCubit.state.copyWith(
            viewStep: AuthOnboardingViewStep.login,
            connectedOrigin: connectedOrigin,
            stage1Report: Stage1FourStepProbeReport(
              resolvedOrigin: connectedOrigin,
              apiVersion: '1.8.2',
              config: ServerBootstrapConfigDto(
                isCaptchaOn: false,
                registerEnabled: true,
                passwordRsaTransportSupported: true,
              ),
              icpRecordText: '',
              rsaPublicKeyBase64: 'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8A',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('账号登录'), findsWidgets);
        expect(
          find.byKey(const ValueKey<String>('auth_switch_server_btn')),
          findsOneWidget,
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('auth_go_register_link')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('auth_go_register_link')),
        );
        await tester.pumpAndSettle();
        expect(find.text('注册新账号'), findsWidgets);
        expect(
          find.byKey(const ValueKey<String>('view_1_3_register_form')),
          findsOneWidget,
        );

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('auth_back_to_login_link')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('auth_back_to_login_link')),
        );
        await tester.pumpAndSettle();
        expect(find.text('账号登录'), findsWidgets);

        // 3c. HandshakeDetailModal 人话提示 + G-M1-04 64 位 SHA-256 强核验（拒绝 8 位短码）+ 动态 host:port 折叠帮助
        const String valid64Hex =
            'a1b2c3d4e5f60718293a4b5c6d7e8f90112233445566778899aabbccddeeff00';
        String? committedFingerprint;

        await tester.pumpWidget(
          _wrapHigTestApp(
            child: SingleChildScrollView(
              child: HandshakeDetailModal(
                payload: HandshakeDetailModalPayload(
                  rawEndpointUrl: 'https://my-box.example.com:9443',
                  pinnedSha256Fingerprint: valid64Hex,
                  onCommit64HexPin: (String rawPin) async {
                    committedFingerprint = rawPin;
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('该私有服务器使用自签名加密证书'),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('handshake_dynamic_openssl_cmd_text'),
          ),
          findsNothing,
        );

        // 仅输入 8 位短码 "DDEEFF00" -> 提交按钮必须 100% 保持禁用灰态
        await tester.enterText(
          find.byKey(const ValueKey<String>('handshake_pin_input_field')),
          'DDEEFF00',
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<HigButton>(
                find.byKey(const ValueKey<String>('handshake_commit_pin_btn')),
              )
              .onPressed,
          isNull,
        );

        // 填入完整匹配 64 位十六进制指纹 -> 展示末尾 8 位核对码并点亮「信任并连接」
        await tester.enterText(
          find.byKey(const ValueKey<String>('handshake_pin_input_field')),
          valid64Hex,
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey<String>('handshake_pin_verified_preview_box'),
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining('指纹核验匹配 · 末尾 8 位核对码：DDEEFF00'),
          findsOneWidget,
        );

        final HigButton trustBtn = tester.widget<HigButton>(
          find.byKey(const ValueKey<String>('handshake_commit_pin_btn')),
        );
        expect(trustBtn.onPressed, isNotNull);
        await tester.tap(
          find.byKey(const ValueKey<String>('handshake_commit_pin_btn')),
        );
        await tester.pumpAndSettle();
        expect(committedFingerprint, equals(valid64Hex));

        await tester.tap(
          find.byKey(
            const ValueKey<String>('handshake_toggle_fingerprint_help_btn'),
          ),
        );
        await tester.pumpAndSettle();
        final SelectableText cmdWidget = tester.widget<SelectableText>(
          find.byKey(
            const ValueKey<String>('handshake_dynamic_openssl_cmd_text'),
          ),
        );
        expect(cmdWidget.data, contains('my-box.example.com:9443'));
        expect(cmdWidget.data!.contains('127.0.0.1:8443'), isFalse);
      },
    );

    testWidgets(
      '4. 主流水 1 行检索与分类彩底图标及省略空成员 + 账户新建模态 Sheet + 字典树形子项微标与单页聚合回收站 (360x780 @ 3.0x 零溢出)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
          ..establishAuthenticatedSession(
            serverId: 'https://haoji.example.com:443',
            userId: 101,
            username: 'alice',
            groupId: 10,
            groupRole: GroupRole.owner,
            bookId: 201,
          );
        addTearDown(scopeCubit.close);

        // 4a. 主流水：1 行无框搜索 + 零「大额平铺」黑话 + 36pt 分类彩底图标 + 待确认琥珀微标 + 省略空成员
        final BillsApiService billsApi = BillsApiService(
          apiClientProvider: () => null,
        );
        final BillsStreamCubit billsCubit = BillsStreamCubit(
          apiService: billsApi,
          activeScopeCubit: scopeCubit,
          dictionariesLookupPort:
              DictionariesApiService(apiClientProvider: () => null),
          accountsLookupPort: AccountsApiService(apiClientProvider: () => null),
          autoLoadOnInit: false,
        );
        addTearDown(billsCubit.close);

        final FortuneBillDto diningPendingBill = FortuneBillDto(
          billId: 901,
          bookId: 201,
          title: '海底捞火锅聚餐',
          billType: 1,
          amount: DecimalMoney.parse('328.00'),
          convertedAmount: DecimalMoney.parse('328.00'),
          tradeTime: '2026-12-27 19:30:00',
          confirm: false,
          accountId: 1,
          accountName: '招商信用卡',
          categoryAmountPair: <BillCategoryAmountDto>[
            BillCategoryAmountDto(
              categoryId: 11,
              categoryName: '餐饮美食',
              amount: DecimalMoney.parse('328.00'),
            ),
          ],
        );
        final (IconData diningIcon, HigBadgeTone diningTone) =
            BillsStreamScreen.resolveBillCategoryBadge(diningPendingBill);
        expect(diningIcon, equals(Icons.restaurant_rounded));
        expect(diningTone, equals(HigBadgeTone.pendingAmber));

        billsCubit.emit(
          billsCubit.state.copyWith(
            isLoadingFirstPage: false,
            items: <FortuneBillDto>[diningPendingBill],
            totalCount: 1,
          ),
        );

        await tester.pumpWidget(
          _wrapHigTestApp(
            scopeCubit: scopeCubit,
            scale: HigTypographyScale.ax3x,
            child: BillsStreamScreen(cubit: billsCubit),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey<String>('bills_quick_title_search_btn')),
          findsNothing,
        );
        expect(find.textContaining('大额平铺'), findsNothing);
        expect(find.textContaining('成员：未指定'), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('bill_pending_badge_901')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('bill_category_icon_badge_901')),
          findsOneWidget,
        );

        // 4b. 资产账户：新建账户以底部模态 Sheet 弹出，删除 6 币种重复药丸，360x780 @ 3.0x 零溢出
        final AccountsCubit accCubit = AccountsCubit(
          apiService: AccountsApiService(apiClientProvider: () => null),
          activeScopeCubit: scopeCubit,
        )..openCreateAccountForm();
        addTearDown(accCubit.close);

        await tester.pumpWidget(
          _wrapHigTestApp(
            scopeCubit: scopeCubit,
            scale: HigTypographyScale.ax3x,
            child: AccountsCenterView(
              cubit: accCubit,
              autoLoadOnMount: false,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey<String>('account_editor_modal_sheet')),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('account_form_currency_quick_wrap'),
          ),
          findsNothing,
        );

        // 4c. 字典治理：父节点带「N 项」微标，回收站取消 6 子页签胶囊直接单页四分组白卡聚合展示，360x780 @ 3.0x 零溢出
        final DictionariesCubit dictCubit = DictionariesCubit(
          apiService: DictionariesApiService(apiClientProvider: () => null),
          activeScopeCubit: scopeCubit,
        );
        addTearDown(dictCubit.close);

        dictCubit.emit(
          dictCubit.state.copyWith(
            activeCategoriesFlat: const <FortuneCategoryVo>[
              FortuneCategoryVo(
                categoryId: 10,
                bookId: 201,
                categoryName: '餐饮日常',
                sort: 1,
              ),
              FortuneCategoryVo(
                categoryId: 11,
                bookId: 201,
                categoryName: '工作日午餐',
                parentId: 10,
                sort: 1,
              ),
            ],
            recycledPayees: const <FortunePayeeVo>[
              FortunePayeeVo(
                payeeId: 81,
                bookId: 201,
                payeeName: '星巴克咖啡',
                canIncome: false,
                recycleBin: true,
              ),
            ],
          ),
        );

        await tester.pumpWidget(
          _wrapHigTestApp(
            scopeCubit: scopeCubit,
            scale: HigTypographyScale.ax3x,
            child: DictionariesGovernanceView(cubit: dictCubit),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(
            const ValueKey<String>('tree_child_count_badge_category_10'),
          ),
          findsOneWidget,
        );
        expect(find.text('1 项'), findsOneWidget);

        dictCubit.selectTab(DictionariesCenterTab.recycleBin);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey<String>('recycle_domain_tab_categories')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('dict_recycle_group_payees')),
          findsOneWidget,
        );
        expect(find.text('星巴克咖啡'), findsOneWidget);
      },
    );
  });
}

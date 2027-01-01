import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
import 'package:fortuneboot/app/shell/stable_editor_host.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/currencies/currencies.dart';
import 'package:fortuneboot/features/quick_add/quick_add.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

class _ControlledQuickAddPorts
    implements BookFilterDictionariesLookupPort, GroupQuickAddAccountsLookupPort {
  int dictFetchHits = 0;
  int accountFetchHits = 0;
  bool failNextAccountFetch = false;
  Completer<void>? inFlightBarrier;

  List<FilterDictionaryOptionDto> categories = <FilterDictionaryOptionDto>[
    const FilterDictionaryOptionDto(
      id: 11,
      name: '餐饮美食',
      categoryType: CategoryTypeEnum.expense,
    ),
  ];

  List<FortuneAccountVo> serverAccounts = <FortuneAccountVo>[
    FortuneAccountVo(
      accountId: 101,
      groupId: 10,
      accountName: '微信',
      accountType: AccountTypeEnum.current,
      balance: DecimalMoney.parse('91042.94'),
    ),
    FortuneAccountVo(
      accountId: 102,
      groupId: 10,
      accountName: '支付宝',
      accountType: AccountTypeEnum.current,
      balance: DecimalMoney.parse('3600.00'),
    ),
  ];

  @override
  Future<BookFilterDictionariesSnapshot> fetchBookFilterDictionaries({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    dictFetchHits += 1;
    final Completer<void>? barrier = inFlightBarrier;
    if (barrier != null && !barrier.isCompleted) {
      await barrier.future;
    }
    return BookFilterDictionariesSnapshot(
      bookId: bookId,
      categories: categories,
    );
  }

  @override
  Future<GroupQuickAddAccountsSnapshot> fetchQuickAddAccountsSnapshot({
    required int groupId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    Set<int> inspectAccountIds = const <int>{},
  }) async {
    authorizer.requireGroupVisitor(targetGroupRole: targetGroupRole);
    accountFetchHits += 1;
    final Completer<void>? barrier = inFlightBarrier;
    if (barrier != null && !barrier.isCompleted) {
      await barrier.future;
    }
    if (failNextAccountFetch) {
      failNextAccountFetch = false;
      throw StateError('simulated_transient_network_timeout');
    }
    final List<EnabledAccountOptionDto> enabled = <EnabledAccountOptionDto>[];
    final Map<int, EnabledAccountOptionDto> known =
        <int, EnabledAccountOptionDto>{};
    for (final FortuneAccountVo vo in serverAccounts) {
      if (vo.groupId != groupId) {
        continue;
      }
      final EnabledAccountOptionDto dto = vo.toEnabledOptionDto();
      known[dto.accountId] = dto;
      if (dto.enable && !dto.recycleBin) {
        enabled.add(dto);
      }
    }
    return GroupQuickAddAccountsSnapshot(
      groupId: groupId,
      enabledAccounts: enabled,
      allKnownAccountsById: known,
    );
  }
}

class _FakeAccountsApiService extends AccountsApiService {
  _FakeAccountsApiService({required this.ports})
      : super(apiClientProvider: () => null);

  final _ControlledQuickAddPorts ports;
  int _nextId = 200;

  @override
  Future<AccountsPageDto> getAccountPage({
    required int groupId,
    required bool recycleBin,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int pageNum = 1,
    int pageSize = 100,
    int? accountType,
    bool? enable,
    bool? include,
    String? accountName,
  }) async {
    authorizer.requireGroupVisitor(targetGroupRole: targetGroupRole);
    final List<FortuneAccountVo> rows = ports.serverAccounts
        .where(
          (FortuneAccountVo a) =>
              a.groupId == groupId && a.recycleBin == recycleBin,
        )
        .toList(growable: false);
    return AccountsPageDto(rows: rows, total: rows.length);
  }

  @override
  Future<FortuneAssetsLiabilitiesVo?> tryGetGroupAssetsLiabilities(
    int groupId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    return FortuneAssetsLiabilitiesVo.computeFromAccounts(ports.serverAccounts);
  }

  @override
  Future<int?> addAccount(
    FortuneAccountAddCommand command, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupActor(targetGroupRole: targetGroupRole);
    _nextId += 1;
    ports.serverAccounts = <FortuneAccountVo>[
      ...ports.serverAccounts,
      FortuneAccountVo(
        accountId: _nextId,
        groupId: command.groupId,
        accountName: command.accountName,
        accountType: command.accountType,
        currencyCode: command.currencyCode,
        balance: command.initialAmount,
        enable: command.enable,
        include: command.include,
        canExpense: command.canExpense,
        canIncome: command.canIncome,
        canTransferOut: command.canTransferOut,
        canTransferIn: command.canTransferIn,
      ),
    ];
    return _nextId;
  }

  @override
  Future<void> toggleAccountAtomicSwitch({
    required int groupId,
    required int accountId,
    required AccountAtomicSwitchKind action,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupActor(targetGroupRole: targetGroupRole);
    ports.serverAccounts = ports.serverAccounts.map((FortuneAccountVo a) {
      if (a.accountId != accountId) {
        return a;
      }
      return FortuneAccountVo(
        accountId: a.accountId,
        groupId: a.groupId,
        accountName: a.accountName,
        accountType: a.accountType,
        currencyCode: a.currencyCode,
        balance: a.balance,
        enable: action != AccountAtomicSwitchKind.disable &&
            (action == AccountAtomicSwitchKind.enable || a.enable),
        include: a.include,
        canExpense: action != AccountAtomicSwitchKind.cannotExpense &&
            (action == AccountAtomicSwitchKind.canExpense || a.canExpense),
        canIncome: a.canIncome,
        canTransferOut: a.canTransferOut,
        canTransferIn: a.canTransferIn,
        recycleBin: a.recycleBin,
      );
    }).toList(growable: false);
  }
}

Widget _wrapQuickAddTestApp({
  required ActiveScopeCubit scopeCubit,
  required Widget child,
}) {
  return MultiBlocProvider(
    providers: <BlocProvider<dynamic>>[
      BlocProvider<ActiveScopeCubit>.value(value: scopeCubit),
      BlocProvider<AmountMaskCubit>(create: (_) => AmountMaskCubit()),
      BlocProvider<BusinessModalHostCubit>(
        create: (_) => BusinessModalHostCubit(),
      ),
      BlocProvider<ReceiptOwnerCubit>(
        create: (_) => ReceiptOwnerCubit(),
      ),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('zh', 'CN'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: buildFortuneThemeData(brightness: Brightness.light),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  group('QuickAdd 账户与字典冷启动 scopeRevision 竞态及主数据变更实时同步门禁', () {
    testWidgets(
      '1. 冷启动/登录同账本 scopeRevision 递增不丢弃在途账户与字典响应，且加载中绝不误显「+ 创建首个资金账户」',
      (WidgetTester tester) async {
        final _ControlledQuickAddPorts ports = _ControlledQuickAddPorts()
          ..inFlightBarrier = Completer<void>();
        final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
          ..establishAuthenticatedSession(
            serverId: 'https://fortune.example.com:8443',
            userId: 101,
            username: 'alice',
            groupId: 10,
            groupRole: GroupRole.owner,
            bookId: 201,
            activeGroupName: '默认组',
            activeBookName: '专业账本',
          );
        addTearDown(scopeCubit.close);

        final QuickAddCubit qaCubit = QuickAddCubit(
          apiService: QuickAddApiService(apiClientProvider: () => null),
          activeScopeCubit: scopeCubit,
          dictionariesLookupPort: ports,
          accountsLookupPort: ports,
          fxRateLookupPort: CurrenciesApiService(apiClientProvider: () => null),
        );
        addTearDown(qaCubit.close);

        final EditorControllerRegistry controllers = EditorControllerRegistry();
        addTearDown(controllers.dispose);

        await tester.pumpWidget(
          _wrapQuickAddTestApp(
            scopeCubit: scopeCubit,
            child: Builder(
              builder: (BuildContext ctx) {
                return StableEditorHost(
                  controllers: controllers,
                  posture: PostureMetrics.fromMediaQuery(MediaQuery.of(ctx)),
                  quickAddCubit: qaCubit,
                  onCreateFirstAccountRequested: ({
                    required bool forTransferTarget,
                  }) async {},
                );
              },
            ),
          ),
        );
        await tester.pump();

        // 模拟 GroupsBooksCubit.reloadAll() 完成 needsInitialSessionBroadcast：
        // 对同一 (groupId=10, bookId=201) 广播 switchActiveBookScope，使 scopeRevision 1 -> 2。
        expect(qaCubit.state.isLoadingMetadata, isTrue);
        expect(qaCubit.state.accountsLoaded, isFalse);
        expect(
          find.text('+ 创建首个资金账户'),
          findsNothing,
          reason: '账户快照尚未完成加载期间，严禁误判为 0 账户误导用户弹出新建账户窗',
        );

        scopeCubit.switchActiveBookScope(
          groupId: 10,
          groupRole: GroupRole.owner,
          bookId: 201,
          baseCurrency: 'CNY',
          groupName: '默认组',
          bookName: '专业账本',
        );
        await tester.pump();

        // 放行首轮在途元数据响应：因仍处于同一 (sessionEpoch, groupId=10, bookId=201)，必须完整采纳并预选默认分类与微信账户！
        ports.inFlightBarrier!.complete();
        await tester.pumpAndSettle();

        expect(qaCubit.state.isLoadingMetadata, isFalse);
        expect(qaCubit.state.accountsLoaded, isTrue);
        expect(qaCubit.state.eligiblePrimaryAccounts.length, equals(2));
        expect(qaCubit.state.selectedAccountId, equals(101));
        expect(qaCubit.state.selectedPrimaryCategoryId, equals(11));
        expect(find.text('+ 创建首个资金账户'), findsNothing);
        expect(find.textContaining('微信'), findsOneWidget);
        expect(find.textContaining('餐饮美食'), findsOneWidget);

        // 点击账户行正常弹出包含 2 个可用账户的选择面板，而非新建账户弹窗
        final Finder accountRow = find.byKey(
          const ValueKey<String>('quick_add_primary_account_picker_row'),
        );
        await tester.ensureVisible(accountRow);
        await tester.tap(accountRow);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('fb_adaptive_picker_sheet_card')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '2. groupRole 延迟水合自动补拉 + openEditorSheet 弱网失败自愈 + 切入 visitor 只读态严格 0 发包守卫',
      (WidgetTester tester) async {
        final _ControlledQuickAddPorts ports = _ControlledQuickAddPorts();
        // 2a. 初始会话尚未水合 groupRole (null) -> 首轮拉取被前置 RBAC 拦截，随后同账本水合 owner 后自动补拉成功
        final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
          ..establishAuthenticatedSession(
            serverId: 'https://fortune.example.com:8443',
            userId: 101,
            username: 'alice',
            groupId: 10,
            bookId: 201,
          );
        addTearDown(scopeCubit.close);

        final QuickAddCubit qaCubit = QuickAddCubit(
          apiService: QuickAddApiService(apiClientProvider: () => null),
          activeScopeCubit: scopeCubit,
          dictionariesLookupPort: ports,
          accountsLookupPort: ports,
        );
        addTearDown(qaCubit.close);
        await tester.pump();
        expect(qaCubit.state.accountsLoaded, isFalse);

        scopeCubit.switchActiveBookScope(
          groupId: 10,
          groupRole: GroupRole.owner,
          bookId: 201,
          baseCurrency: 'CNY',
        );
        await tester.pumpAndSettle();
        expect(qaCubit.state.accountsLoaded, isTrue);
        expect(qaCubit.state.selectedAccountId, equals(101));

        // 2b. 反向验证 G-M3-03 / G-M3-05 边界：同账本切入 GroupRole.visitor 严禁产生任何额外后台拉取请求
        final int dictHitsBeforeVisitor = ports.dictFetchHits;
        final int accHitsBeforeVisitor = ports.accountFetchHits;
        scopeCubit.switchActiveBookScope(
          groupId: 10,
          groupRole: GroupRole.visitor,
          bookId: 201,
          baseCurrency: 'CNY',
        );
        await tester.pumpAndSettle();
        expect(qaCubit.state.isVisitorDraftFrozen, isTrue);
        expect(ports.dictFetchHits, equals(dictHitsBeforeVisitor));
        expect(ports.accountFetchHits, equals(accHitsBeforeVisitor));

        // 2c. 冷启动首轮弱网超时导致 !accountsLoaded 时，再次唤起 openEditorSheet 自动触发自愈刷新
        ports.failNextAccountFetch = true;
        scopeCubit.switchActiveBookScope(
          groupId: 10,
          groupRole: GroupRole.owner,
          bookId: 202,
          baseCurrency: 'CNY',
        );
        await tester.pumpAndSettle();
        expect(qaCubit.state.accountsLoaded, isFalse);
        expect(qaCubit.state.isLoadingMetadata, isFalse);

        final GlobalKey<AdaptivePostureShellState> shellKey =
            GlobalKey<AdaptivePostureShellState>();
        await tester.pumpWidget(
          _wrapQuickAddTestApp(
            scopeCubit: scopeCubit,
            child: AdaptivePostureShell(
              key: shellKey,
              quickAddCubit: qaCubit,
            ),
          ),
        );
        await tester.pump();

        shellKey.currentState!.openEditorSheet();
        await tester.pumpAndSettle();
        expect(qaCubit.state.accountsLoaded, isTrue);
        expect(qaCubit.state.selectedAccountId, equals(101));
      },
    );

    test(
      '3. 资产中心 AccountsCubit 新增/启停四向权限变更通过协调总线实时同步至 QuickAddCubit（保护已落笔输入不误改）',
      () async {
        final _ControlledQuickAddPorts ports = _ControlledQuickAddPorts()
          ..serverAccounts = <FortuneAccountVo>[];
        final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
          ..establishAuthenticatedSession(
            serverId: 'https://fortune.example.com:8443',
            userId: 101,
            username: 'alice',
            groupId: 10,
            groupRole: GroupRole.owner,
            bookId: 201,
          );
        final BillStreamCoordinationCubit coordinationCubit =
            BillStreamCoordinationCubit();
        final AccountsCubit accountsCubit = AccountsCubit(
          apiService: _FakeAccountsApiService(ports: ports),
          activeScopeCubit: scopeCubit,
          coordinationCubit: coordinationCubit,
        );
        final QuickAddCubit qaCubit = QuickAddCubit(
          apiService: QuickAddApiService(apiClientProvider: () => null),
          activeScopeCubit: scopeCubit,
          dictionariesLookupPort: ports,
          accountsLookupPort: ports,
          coordinationCubit: coordinationCubit,
        );
        addTearDown(() async {
          await qaCubit.close();
          await accountsCubit.close();
          await coordinationCubit.close();
          await scopeCubit.close();
        });

        await pumpEventQueue();
        expect(qaCubit.state.accountsLoaded, isTrue);
        expect(qaCubit.state.eligiblePrimaryAccounts, isEmpty);
        expect(qaCubit.state.selectedAccountId, isNull);

        // 1) 用户在资产中心新建首个账户「微信」与备用账户「招行卡」-> 记账台自动热刷新并选中首个可用账户
        final FortuneAccountVo? wechat = await accountsCubit.submitCreateAccount(
          FortuneAccountAddCommand(
            groupId: 10,
            accountName: '微信',
            accountType: AccountTypeEnum.current,
            currencyCode: 'CNY',
            initialAmount: DecimalMoney.parse('500.00'),
          ),
        );
        final FortuneAccountVo? cmb = await accountsCubit.submitCreateAccount(
          FortuneAccountAddCommand(
            groupId: 10,
            accountName: '招行卡',
            accountType: AccountTypeEnum.current,
            currencyCode: 'CNY',
            initialAmount: DecimalMoney.parse('1200.00'),
          ),
        );
        await pumpEventQueue();

        expect(wechat, isNotNull);
        expect(cmb, isNotNull);
        expect(coordinationCubit.state.masterDataMutationCounter, equals(2));
        expect(qaCubit.state.eligiblePrimaryAccounts.length, equals(2));
        expect(qaCubit.state.selectedAccountId, equals(wechat!.accountId));

        // 2) 未落笔新建态下，在资产中心关闭「微信」的支出权限 -> 记账台自动将默认预选账户轮转至「招行卡」
        await accountsCubit.toggleAtomicSwitch(
          wechat,
          AccountAtomicSwitchKind.cannotExpense,
        );
        await pumpEventQueue();
        expect(qaCubit.state.eligiblePrimaryAccounts.length, equals(1));
        expect(qaCubit.state.selectedAccountId, equals(cmb!.accountId));

        // 3) 若用户已在记账台输入了金额（落笔编辑中），即使资产中心停用了当前选中账户，也绝不静默篡改用户已选账户 ID
        qaCubit.onUserEditedMainExpression('88.50');
        await accountsCubit.toggleAtomicSwitch(
          cmb,
          AccountAtomicSwitchKind.disable,
        );
        await pumpEventQueue();
        expect(qaCubit.state.mainExpression, equals('88.50'));
        expect(qaCubit.state.selectedAccountId, equals(cmb.accountId));
        expect(
          qaCubit.state.primaryAccountDiagnostic.isRevokedOrInvalidLocked,
          isTrue,
        );
      },
    );
  });
}

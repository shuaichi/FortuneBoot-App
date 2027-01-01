import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/bootstrap/app_bootstrap_coordinator.dart';
import 'package:fortuneboot/app/platform/platform_port_registry.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/dashboard/dashboard.dart';
import 'package:fortuneboot/features/groups_books/groups_books.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

class _ControlledDashboardApiService extends DashboardApiService {
  _ControlledDashboardApiService() : super(apiClientProvider: () => null);

  int overviewFetchCount = 0;
  Completer<void>? refreshGate;
  DecimalMoney netAssetsByBook201 = DecimalMoney.parse('978404165.19');
  DecimalMoney netAssetsByBook202 = DecimalMoney.parse('52000.00');

  @override
  bool get hasConnectedClient => true;

  @override
  Future<DashboardOverviewDto> fetchDashboardOverview({
    required int bookId,
    int? groupId,
    required CustomBillingPeriodWindow periodWindow,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    overviewFetchCount += 1;
    final Completer<void>? gate = refreshGate;
    if (gate != null && !gate.isCompleted) {
      await gate.future;
    }
    return DashboardOverviewDto(
      netAssets: bookId == 202 ? netAssetsByBook202 : netAssetsByBook201,
      totalAssets: bookId == 202 ? netAssetsByBook202 : netAssetsByBook201,
    );
  }

  @override
  Future<int> fetchNormalUnconfirmedBillCount({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    final Completer<void>? gate = refreshGate;
    if (gate != null && !gate.isCompleted) {
      await gate.future;
    }
    return bookId == 202 ? 2 : 115;
  }

  @override
  Future<OrderPendingResolutionDto> fetchOrderSummaryWithBaselineFidelity({
    required int bookId,
    required ServerNodeBaselineInfo nodeBaseline,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    final Completer<void>? gate = refreshGate;
    if (gate != null && !gate.isCompleted) {
      await gate.future;
    }
    return OrderPendingResolutionDto(
      displayPendingCount: 0,
      grade: OrderPendingBaselineGrade.exactModernNode,
      summary: FinanceOrderSummaryDto(),
    );
  }

  @override
  Future<List<FortuneBillDto>> fetchRecentFiveBills({
    required int bookId,
    required String baseCurrency,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    final Completer<void>? gate = refreshGate;
    if (gate != null && !gate.isCompleted) {
      await gate.future;
    }
    return const <FortuneBillDto>[];
  }

  @override
  Future<List<DashboardCategoryShareDto>> fetchPeriodCategoryExpenseTop({
    required int bookId,
    required CustomBillingPeriodWindow periodWindow,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    final Completer<void>? gate = refreshGate;
    if (gate != null && !gate.isCompleted) {
      await gate.future;
    }
    return const <DashboardCategoryShareDto>[];
  }
}

class _DelayedHydrationGroupsBooksApiService extends GroupsBooksApiService {
  _DelayedHydrationGroupsBooksApiService()
      : super(apiClientProvider: () => null);

  final Completer<void> hydrationGate = Completer<void>();

  @override
  bool get hasActiveClient => true;

  @override
  Future<List<FortuneGroupDetailVo>> getEnabledGroups() async {
    if (!hydrationGate.isCompleted) {
      await hydrationGate.future;
    }
    return const <FortuneGroupDetailVo>[
      FortuneGroupDetailVo(
        groupId: 10,
        groupName: '中证',
        defaultBookId: 201,
        defaultBookName: '6月',
      ),
    ];
  }

  @override
  Future<MasterDataPageDto<FortuneGroupDetailVo>> getGroupPage({
    int pageNum = 1,
    int pageSize = 200,
  }) async {
    final List<FortuneGroupDetailVo> rows = await getEnabledGroups();
    return MasterDataPageDto<FortuneGroupDetailVo>(rows: rows, total: 1);
  }

  @override
  Future<int?> getDefaultGroupId() async => 10;

  @override
  Future<List<FortuneBookDetailVo>> getEnabledBooks(
    int groupId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    return const <FortuneBookDetailVo>[
      FortuneBookDetailVo(
        bookId: 201,
        groupId: 10,
        bookName: '6月',
      ),
      FortuneBookDetailVo(
        bookId: 202,
        groupId: 10,
        bookName: '7月',
      ),
    ];
  }

  @override
  Future<MasterDataPageDto<FortuneBookDetailVo>> getBookPage({
    required int groupId,
    required bool recycleBin,
    bool? enable,
    int pageNum = 1,
    int pageSize = 200,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    if (recycleBin) {
      return const MasterDataPageDto<FortuneBookDetailVo>(
        rows: <FortuneBookDetailVo>[],
        total: 0,
      );
    }
    final List<FortuneBookDetailVo> rows = await getEnabledBooks(
      groupId,
      authorizer: authorizer,
      targetGroupRole: targetGroupRole,
    );
    return MasterDataPageDto<FortuneBookDetailVo>(
      rows: rows,
      total: rows.length,
    );
  }

  @override
  Future<List<FortuneGroupMemberVo>> getGroupUsers(
    int groupId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    return const <FortuneGroupMemberVo>[
      FortuneGroupMemberVo(
        userGroupRelationId: 1,
        groupId: 10,
        userId: 101,
        username: 'admin',
        nickname: 'FortuneBoot',
      ),
    ];
  }
}

class _NoopBiometric implements BiometricPort {
  const _NoopBiometric();

  @override
  Future<BiometricCapabilitySnapshot> probeCapability() async =>
      BiometricCapabilitySnapshot.unsupported;

  @override
  Future<BiometricAuthOutcome> authenticateSingleFlight({
    required String localizedReason,
    Duration timeout = const Duration(seconds: 30),
  }) async =>
      BiometricAuthOutcome.authenticated;
}

class _NoopScreenProtection implements ScreenProtectionPort {
  ScreenPrivacyState _state = const ScreenPrivacyState(
    screenCaptureBlocked: false,
    backgroundBlurActive: false,
  );
  final StreamController<ScreenPrivacyState> _controller =
      StreamController<ScreenPrivacyState>.broadcast();

  @override
  ScreenPrivacyState get currentState => _state;

  @override
  Stream<ScreenPrivacyState> get privacyStateChanges => _controller.stream;

  @override
  Future<void> setScreenCaptureBlocked({required bool blocked}) async {
    _state = ScreenPrivacyState(
      screenCaptureBlocked: blocked,
      backgroundBlurActive: _state.backgroundBlurActive,
    );
    _controller.add(_state);
  }

  @override
  Future<void> setBackgroundPrivacyMaskActive({required bool active}) async {
    _state = ScreenPrivacyState(
      screenCaptureBlocked: _state.screenCaptureBlocked,
      backgroundBlurActive: active,
    );
    _controller.add(_state);
  }
}

class _NoopFilePicker implements FilePickerPort {
  const _NoopFilePicker();

  @override
  Future<List<PickedAttachmentDescriptor>> pickImageFromGallery({
    int maxImages = 1,
  }) async =>
      const <PickedAttachmentDescriptor>[];

  @override
  Future<List<PickedAttachmentDescriptor>> pickDocumentFile({
    int remainingQuota = AttachmentConstraints.maxAttachmentsPerOwner,
  }) async =>
      const <PickedAttachmentDescriptor>[];

  @override
  Future<List<PickedAttachmentDescriptor>> pickReceiptAttachments({
    int remainingQuota = AttachmentConstraints.maxAttachmentsPerOwner,
  }) async =>
      const <PickedAttachmentDescriptor>[];

  @override
  Future<PickedAttachmentDescriptor?> pickImportExcelFile() async => null;
}

class _NoopImageSave implements ImageSavePort {
  const _NoopImageSave();

  @override
  Future<ImageSaveResult> savePngToGallery({
    required Uint8List pngBytes,
    required String suggestedFileName,
  }) async =>
      const ImageSaveResult(outcome: ImageSaveOutcome.saved);
}

class _NoopDocExport implements DocumentExportPort {
  const _NoopDocExport();

  @override
  Future<DocumentExportResult> exportOrShareDocument(
    DocumentExportRequest request,
  ) async =>
      const DocumentExportResult(outcome: DocumentExportOutcome.exported);
}

String _buildTestJwt(int userId) {
  String b64(Map<String, Object?> m) =>
      base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  return '${b64(<String, Object?>{'alg': 'HS256', 'typ': 'JWT'})}.'
      '${b64(<String, Object?>{'sub': '$userId', 'userId': userId, 'exp': 2114380800})}.sig';
}

Widget _wrapDashboardStage({
  required ActiveScopeCubit scopeCubit,
  required AmountMaskCubit maskCubit,
  required DashboardCubit dashboardCubit,
}) {
  return MultiBlocProvider(
    providers: <BlocProvider<dynamic>>[
      BlocProvider<ActiveScopeCubit>.value(value: scopeCubit),
      BlocProvider<AmountMaskCubit>.value(value: maskCubit),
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
      home: Scaffold(
        body: DashboardScreen(cubit: dashboardCubit),
      ),
    ),
  );
}

void main() {
  group('冷启动防二次闪回加载、同账本原位静默刷新与顶栏头像昵称首字母恢复门禁', () {
    testWidgets(
      '1. 冷启动本地缓存已命中同一 (groupId, bookId, baseCurrency, role) 时，后台 GroupsBooksCubit 水合不递增 scopeRevision、不触发二次骨架屏重拉',
      (WidgetTester tester) async {
        final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
          ..establishAuthenticatedSession(
            serverId: 'https://fortune.example.com:8443',
            userId: 101,
            username: 'admin',
            groupId: 10,
            groupRole: GroupRole.owner,
            bookId: 201,
            activeGroupName: '中证(旧缓存名)',
            activeBookName: '6月',
          );
        addTearDown(scopeCubit.close);

        final AmountMaskCubit maskCubit = AmountMaskCubit();
        addTearDown(maskCubit.close);

        final _ControlledDashboardApiService dashApi =
            _ControlledDashboardApiService();
        final _DelayedHydrationGroupsBooksApiService gbApi =
            _DelayedHydrationGroupsBooksApiService();

        final GroupsBooksCubit gbCubit = GroupsBooksCubit(
          apiService: gbApi,
          activeScopeCubit: scopeCubit,
          autoHydrateOnSession: true,
        );
        addTearDown(gbCubit.close);

        final DashboardCubit dashCubit = DashboardCubit(
          apiService: dashApi,
          activeScopeCubit: scopeCubit,
        );
        addTearDown(dashCubit.close);

        await tester.pumpWidget(
          _wrapDashboardStage(
            scopeCubit: scopeCubit,
            maskCubit: maskCubit,
            dashboardCubit: dashCubit,
          ),
        );
        await tester.pumpAndSettle();

        // 第一波：总览首屏已完整渲染，scopeRevision == 1，仅请求 1 次总览接口
        expect(scopeCubit.currentScopeSnapshot.scopeRevision, equals(1));
        expect(dashApi.overviewFetchCount, equals(1));
        expect(
          find.byKey(const ValueKey<String>('dashboard_loading_skeleton')),
          findsNothing,
        );
        expect(find.textContaining('978,404,165.19'), findsAtLeastNWidgets(1));

        // 第二波：放行慢半拍返回的 GroupsBooksCubit 串行水合
        dashApi.refreshGate = Completer<void>();
        gbApi.hydrationGate.complete();
        await tester.pump();
        await tester.pump();

        // 因 (groupId=10, bookId=201, CNY, owner) 完全未变：
        // 仅无损同步最新展示名称（'中证(旧缓存名)' -> '中证'），scopeRevision 保持为 1，绝不退回骨架屏或发起第 2 次总览请求！
        expect(scopeCubit.state.activeGroupName, equals('中证'));
        expect(scopeCubit.currentScopeSnapshot.scopeRevision, equals(1));
        expect(dashApi.overviewFetchCount, equals(1));
        expect(dashCubit.state.isInitialLoading, isFalse);
        expect(
          find.byKey(const ValueKey<String>('dashboard_loading_skeleton')),
          findsNothing,
        );
        expect(find.textContaining('978,404,165.19'), findsAtLeastNWidgets(1));
      },
    );

    testWidgets(
      '2. 同账本原位刷新保留在屏卡片零骨架屏闪烁，而跨账本切换严格清空旧数并展示骨架屏防串数',
      (WidgetTester tester) async {
        final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
          ..establishAuthenticatedSession(
            serverId: 'https://fortune.example.com:8443',
            userId: 101,
            username: 'admin',
            groupId: 10,
            groupRole: GroupRole.owner,
            bookId: 201,
            activeGroupName: '中证',
            activeBookName: '6月',
          );
        addTearDown(scopeCubit.close);

        final AmountMaskCubit maskCubit = AmountMaskCubit();
        addTearDown(maskCubit.close);

        final _ControlledDashboardApiService dashApi =
            _ControlledDashboardApiService();
        final DashboardCubit dashCubit = DashboardCubit(
          apiService: dashApi,
          activeScopeCubit: scopeCubit,
        );
        addTearDown(dashCubit.close);

        await tester.pumpWidget(
          _wrapDashboardStage(
            scopeCubit: scopeCubit,
            maskCubit: maskCubit,
            dashboardCubit: dashCubit,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('978,404,165.19'), findsAtLeastNWidgets(1));

        // 2a. 同一账本 (bookId=201) 触发刷新：在途期间保持在屏卡片可见，不闪回 dashboard_loading_skeleton
        final Completer<void> sameBookGate = Completer<void>();
        dashApi.refreshGate = sameBookGate;
        dashApi.netAssetsByBook201 = DecimalMoney.parse('978405000.00');
        final Future<void> sameBookRefresh = dashCubit.refreshAllParallel();
        await tester.pump();

        expect(dashCubit.state.isInitialLoading, isFalse);
        expect(
          find.byKey(const ValueKey<String>('dashboard_loading_skeleton')),
          findsNothing,
        );
        expect(find.textContaining('978,404,165.19'), findsAtLeastNWidgets(1));

        sameBookGate.complete();
        await sameBookRefresh;
        await tester.pumpAndSettle();
        expect(find.textContaining('978,405,000.00'), findsAtLeastNWidgets(1));

        // 2b. 真正切换至新账本 (bookId=202)：立即清空旧账本数字并展示骨架屏，严防跨账本串数
        final Completer<void> crossBookGate = Completer<void>();
        dashApi.refreshGate = crossBookGate;
        scopeCubit.switchActiveBookScope(
          groupId: 10,
          groupRole: GroupRole.owner,
          bookId: 202,
          baseCurrency: 'CNY',
          groupName: '中证',
          bookName: '7月',
        );
        await tester.pump();
        await tester.pump();

        expect(dashCubit.state.isInitialLoading, isTrue);
        expect(
          find.byKey(const ValueKey<String>('dashboard_loading_skeleton')),
          findsOneWidget,
        );
        expect(find.textContaining('978,405,000.00'), findsNothing);

        crossBookGate.complete();
        await tester.pumpAndSettle();
        expect(dashCubit.state.isInitialLoading, isFalse);
        expect(find.textContaining('52,000.00'), findsAtLeastNWidgets(1));
      },
    );

    testWidgets(
      '3. AppBootstrapCoordinator 冷启动恢复会话时完整还原 currentUser.nickname 与 avatar，消除顶栏头像首字母从 F 退化为 A',
      (WidgetTester tester) async {
        final InMemorySecureVault vault = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver prefs =
            InMemoryLegacyPreferencesDriver(
          initialValues: <String, Object?>{
            LegacyStorageKeys.v2InstallMarker: true,
          },
        );
        await vault.write(
          namespace: VaultNamespace.migrationJournal,
          key: LegacyStorageKeys.v3MigrationJournalKey,
          value: const MigrationJournalV1(
            stage: MigrationStage.completed,
          ).toJsonString(),
        );
        await vault.write(
          namespace: VaultNamespace.activeSession,
          key: LegacyStorageKeys.v3CachedUserInfo,
          value: CurrentLoginUserDto(
            userInfo: const UserDto(
              userId: 101,
              username: 'admin',
              nickname: 'FortuneBoot',
              avatar: '/profile/avatar/u101.png',
            ),
            roleKey: 'admin',
            permissions: const <String>{'*:*:*'},
          ).toJsonString(),
        );
        await ActiveSessionVault(secureVault: vault).establishSession(
          serverId: 'https://fortune.example.com:8443',
          serverBaseUrl: 'https://fortune.example.com:8443',
          userId: 101,
          jwtToken: _buildTestJwt(101),
        );

        final AppBootstrapResult? bootNullable = await tester.runAsync(
          () => AppBootstrapCoordinator(
            autoHydrateScopeOnSession: false,
            ports: PlatformPortRegistry(
              secureVault: vault,
              biometric: const _NoopBiometric(),
              screenProtection: _NoopScreenProtection(),
              filePicker: const _NoopFilePicker(),
              imageSave: const _NoopImageSave(),
              documentExport: const _NoopDocExport(),
              ohosSnapshotBridge: OhosDesktopSnapshotBridge(
                isOhosPlatformOverride: false,
              ),
              legacyPreferencesDriver: prefs,
              legacyVerifierDriver: InMemoryLegacyVerifierDriver(),
            ),
          ).bootstrap(),
        );
        final AppBootstrapResult boot = bootNullable!;
        addTearDown(boot.dispose);

        final UserDto? restoredUser =
            boot.activeScopeCubit.state.currentUser?.userInfo;
        expect(restoredUser, isNotNull);
        expect(restoredUser!.userId, equals(101));
        expect(restoredUser.username, equals('admin'));
        expect(restoredUser.nickname, equals('FortuneBoot'));
        expect(restoredUser.avatar, equals('/profile/avatar/u101.png'));
        expect(boot.activeScopeCubit.state.roleKey, equals('admin'));
      },
    );
  });
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/security/hig_app_lock_overlay.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
import 'package:fortuneboot/app/shell/hig_shell_chrome.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/auth_onboarding/auth_onboarding.dart';
import 'package:fortuneboot/features/bills/bills.dart';
import 'package:fortuneboot/features/currencies/currencies.dart';
import 'package:fortuneboot/features/dashboard/dashboard.dart';
import 'package:fortuneboot/features/dictionaries/dictionaries.dart';
import 'package:fortuneboot/features/finance_orders/finance_orders.dart';
import 'package:fortuneboot/features/goods_keeper/goods_keeper.dart';
import 'package:fortuneboot/features/groups_books/groups_books.dart';
import 'package:fortuneboot/features/quick_add/quick_add.dart';
import 'package:fortuneboot/features/recurring_bills/recurring_bills.dart';
import 'package:fortuneboot/features/settings_diagnostics/settings_diagnostics.dart';
import 'package:fortuneboot/features/stats_insights/stats_insights.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

const String _kP8CertSha256 =
    '3083b59434de529af7d3cb746f3725762d7544064f4c26da147ac7580b0e24fe';

const String _kP8CertPem = '''
-----BEGIN CERTIFICATE-----
MIIDZzCCAk+gAwIBAgIULeBOaefEcwXkG0WL/234lgsUeZswDQYJKoZIhvcNAQEL
BQAwNTESMBAGA1UEAwwJMTI3LjAuMC4xMR8wHQYDVQQKDBZGb3J0dW5lQm9vdC1U
ZXN0LUNlcnRBMB4XDTI2MTIyNDExMDE0MloXDTM2MTIyMTExMDE0MlowNTESMBAG
A1UEAwwJMTI3LjAuMC4xMR8wHQYDVQQKDBZGb3J0dW5lQm9vdC1UZXN0LUNlcnRB
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAjuOyzfvFeptQZfdCFWeQ
HMyVawvuGHtvpq7cUQK3pzr9mEokTGv3QsRsk2hDamKx+PwJpqEtQ2LT5CEEBstv
OfB5IKBIw3TGDj5R05S2M7m3ECSkZMhh8QseGNPCHPDsxFSyuCR3m0zjK64T55+I
1ksM4W6XWYUQIJOr6pU34K3u9ZYDYyj0yBTpVUfiDOO6EpYqqdokmLYy0vT+sCKc
4vHNdqgXr8L66/9MTg5Zeyhqh3kgZY18L/Q6BpzzoS8KPRToZkYr+RwAdZ/7NX4U
QM+4+VyA43tUJvSO5Fz15jcwKsWZlmlMUuB7lLHJBSb6lnXq1QAOVcMpJBeSHHVK
vwIDAQABo28wbTAdBgNVHQ4EFgQUC8qzeVhTNvoIJ3gYBGDq7hV+Oy4wHwYDVR0j
BBgwFoAUC8qzeVhTNvoIJ3gYBGDq7hV+Oy4wDwYDVR0TAQH/BAUwAwEB/zAaBgNV
HREEEzARhwR/AAABgglsb2NhbGhvc3QwDQYJKoZIhvcNAQELBQADggEBAAB8bvFj
f2jctKbphkM5+gxZ5FljFOdwGBh5BG3KMFUj108ZaWBPetoTFl/EFnfY+hEZl+lP
UBRvfg5tM5wWoPVktP958RqZVq2hq9rvIa4pcMlhrZRM/XAji7Uy07Lt0484ksAU
/J2B82BySK/7W41I1hvUFuX5Ttan5Aa/JA3xNr5QZ1Lr/0Oq48uXyvjzyBVL0dOC
KTj1+f92J/7JnU43mPolDNt8LhqhwUrEomQtW7bDjLVZkYOYq4E+zGBcnUoahcYQ
ySJ7F9FkAEwCm4FmnKYH98t41R/+QqDuOQfhii9aDrcX4Axw2hxtJvAePbe4iMEX
/w2d6HsM6afzFfY=
-----END CERTIFICATE-----
''';

const String _kP8CertKeyPem = '''
-----BEGIN PRIVATE KEY-----
MIIEvQIBADANBgkqhkiG9w0BAQEFAASCBKcwggSjAgEAAoIBAQCO47LN+8V6m1Bl
90IVZ5AczJVrC+4Ye2+mrtxRArenOv2YSiRMa/dCxGyTaENqYrH4/AmmoS1DYtPk
IQQGy2858HkgoEjDdMYOPlHTlLYzubcQJKRkyGHxCx4Y08Ic8OzEVLK4JHebTOMr
rhPnn4jWSwzhbpdZhRAgk6vqlTfgre71lgNjKPTIFOlVR+IM47oSliqp2iSYtjLS
9P6wIpzi8c12qBevwvrr/0xODll7KGqHeSBljXwv9DoGnPOhLwo9FOhmRiv5HAB1
n/s1fhRAz7j5XIDje1Qm9I7kXPXmNzAqxZmWaUxS4HuUsckFJvqWderVAA5Vwykk
F5IcdUq/AgMBAAECggEALao+XA8Q+xCE3rlpEK8iwtltDSNoacGVGpd6iJdOOy8i
mZdkR1of0OI2ctuY4/h7uT9PFEYhUY5VemxEvakpOEKOa2teJbz9iNLI0s4NdrVs
+EdFlIHnryGm8jdGq3ohqNMKtMfOw76MQUrmSJlXIWklyivOSck5MLgQ8qzSiUaC
vuljsNBQo6CcsRLlyPqlclXpQxWomdDE8PWHE1cp167dKuDKRSBeJf7gOMq7ss0N
Td6lzW3EMBsm9TR8BCUMTSCcoZNxa1In4D+IUTEyYSkd2tVkhxskzBYu3ZgSmJBN
zlxmFIKuBGnFNmdylRqqkNBMPHx7L1IpsXYzMX8NtQKBgQC/ijTIkXUmHWkpo4P7
NXzGow82tYk5mpfmn0wtirP3W4Ph5oW/wA8XDqWPMVegN7VEmfvOAYqnyHylCvmy
YWI+n5635BD9K/8jfCV0FLHtYh5bX2aVU4JVKwO2c/9QUSDJvtG9vUV9bQYv/eVz
l0Ge1KWXgGFe9IxtcviP8RZP4wKBgQC++hjxaBqFoVLRbWiDg7av569XiIx+4Fny
ovdwiGpcOxuaAOoMt+duIWHaG9Dha8aaoCmnoaMw7qJ6Hnks3bxf7iUyvKsbtk3b
FMeBkGKZ5OPL7+I8sOxUC7bsG6zH5vs5bXjIQAWeGnfgO/f/77knFVC7Nu8m0rqG
bfoCGxyYdQKBgAnBdlLI5didIuAWDgDbhpFveLTmpiii8R2z+2NOb0AoDx2QajuM
Ari/7DrQ3o+whrEJzsN9XJyTH5Ygavtk7mYWJzVijmL2vLYH+rhg3XcjyjwJLeZp
LHg+CqBeZCCpISxlZbVuUH3E8c279tXeXF9EoXKH/W2iswxYEMT0GJjVAoGAePVk
+PnL2pmMH/Ng//NbsVxYFWP6QJ4Ounx3poHwg8w4NjmgBEAyx/FCzedSTIR7vRH2
cCMTfnmW1SwZ6c3jcwsd6l3PLnUwKLOnjSuLGBf+I/wi2ffhJ3Zn/HGm5NIqinwI
xSSvqizvgknZUPRf3B5HDNzFalyMIXrkn5LWcMUCgYEAm6X46r2GEb5/RCHJI4xu
Zd8Sk/D+wD+eC4Axg7Crco9d4nG9iNXhnuxoOQv48Ju46/UkTjG5smGv/4RI7Ft3
9oiXUjJGkJnjZPo7khEFSICrDoQEGUedpV7M78OCyjJTUe59Kf7WMUKfrdxBfsjG
V9UzpjhPwomebqmp2dSior0=
-----END PRIVATE KEY-----
''';

/// 1x1 合法 PNG 光栅图像 Base64（魔数 `89 50 4E 47`）。
const String _kValid1x1PngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

/// 最小合法 PDF 字节流 Base64。
final String _kMinimalPdfBase64 = base64Encode(
  utf8.encode('%PDF-1.4\n1 0 obj<<>>endobj\ntrailer<<>>\n%%EOF'),
);

final RegExp _kCjkRegex = RegExp(r'[\u4e00-\u9fff]');

String _buildP8Jwt(int userId) {
  final String header = base64Url
      .encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'))
      .replaceAll('=', '');
  final String payload = base64Url
      .encode(
        utf8.encode(
          jsonEncode(<String, Object?>{
            'sub': '$userId',
            'userId': userId,
            'exp': 4102444800,
          }),
        ),
      )
      .replaceAll('=', '');
  return '$header.$payload.sig_ui_p8';
}

Future<void> _pumpAndDrainIo(WidgetTester tester) async {
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 40)),
  );
  await tester.pump(const Duration(milliseconds: 260));
  await tester.pump();
}

List<String> _collectRenderedTexts(WidgetTester tester) {
  final List<String> texts = <String>[];
  for (final Text w in tester.widgetList<Text>(find.byType(Text))) {
    final String? s = w.data ?? w.textSpan?.toPlainText();
    if (s != null && s.trim().isNotEmpty) {
      texts.add(s.trim());
    }
  }
  for (final RichText r in tester.widgetList<RichText>(find.byType(RichText))) {
    final String s = r.text.toPlainText().trim();
    if (s.isNotEmpty) {
      texts.add(s);
    }
  }
  return texts;
}

class _FakeP8FilePickerPort implements FilePickerPort {
  List<PickedAttachmentDescriptor> queuedPickedFiles =
      const <PickedAttachmentDescriptor>[];

  @override
  Future<List<PickedAttachmentDescriptor>> pickImageFromGallery({
    int maxImages = 1,
  }) =>
      pickReceiptAttachments(remainingQuota: maxImages);

  @override
  Future<List<PickedAttachmentDescriptor>> pickDocumentFile({
    int remainingQuota = AttachmentConstraints.maxAttachmentsPerOwner,
  }) =>
      pickReceiptAttachments(remainingQuota: remainingQuota);

  @override
  Future<List<PickedAttachmentDescriptor>> pickReceiptAttachments({
    int remainingQuota = AttachmentConstraints.maxAttachmentsPerOwner,
  }) async {
    return queuedPickedFiles.take(remainingQuota).toList(growable: false);
  }

  @override
  Future<PickedAttachmentDescriptor?> pickImportExcelFile() async => null;
}

class _UiP8FullAppHarness {
  _UiP8FullAppHarness._({
    required this.server,
    required this.apiClient,
    required this.activeScopeCubit,
    required this.amountMaskCubit,
    required this.modalHostCubit,
    required this.coordinationCubit,
    required this.receiptOwnerCubit,
    required this.appLockController,
    required this.editorRegistry,
    required this.toastController,
    required this.filePickerPort,
    required this.dashboardCubit,
    required this.billsStreamCubit,
    required this.quickAddCubit,
    required this.groupsBooksCubit,
    required this.accountsCubit,
    required this.financeOrdersCubit,
    required this.goodsKeeperCubit,
    required this.recurringBillsCubit,
    required this.dictionariesCubit,
    required this.currenciesCubit,
    required this.billImportExportCubit,
    required this.statsInsightsCubit,
    required this.diagnosticsLogsCubit,
    required this.appPreferencesCubit,
  });

  final HttpServer server;
  final FortuneApiClient apiClient;
  final ActiveScopeCubit activeScopeCubit;
  final AmountMaskCubit amountMaskCubit;
  final BusinessModalHostCubit modalHostCubit;
  final BillStreamCoordinationCubit coordinationCubit;
  final ReceiptOwnerCubit receiptOwnerCubit;
  final AppLockController appLockController;
  final EditorControllerRegistry editorRegistry;
  final MaskedToastController toastController;
  final _FakeP8FilePickerPort filePickerPort;

  final DashboardCubit dashboardCubit;
  final BillsStreamCubit billsStreamCubit;
  final QuickAddCubit quickAddCubit;
  final GroupsBooksCubit groupsBooksCubit;
  final AccountsCubit accountsCubit;
  final FinanceOrdersCubit financeOrdersCubit;
  final GoodsKeeperCubit goodsKeeperCubit;
  final RecurringBillsCubit recurringBillsCubit;
  final DictionariesCubit dictionariesCubit;
  final CurrenciesCubit currenciesCubit;
  final BillImportExportCubit billImportExportCubit;
  final StatsInsightsCubit statsInsightsCubit;
  final DiagnosticsLogsCubit diagnosticsLogsCubit;
  final AppPreferencesCubit appPreferencesCubit;

  final List<String> requestedPathsWithQuery = <String>[];
  int billModifyCallCount = 0;
  int lastModifiedRetainedFileCount = -1;
  Completer<void>? pendingAttachmentFetchCompleter;
  bool failNextAttachmentFetch = false;

  bool _isDisposed = false;

  static Future<_UiP8FullAppHarness> start({
    String group10Name = '家庭主账组',
    String group20Name = '工作室经营组',
    String book201Name = '家庭日常账本',
    String book202Name = '旅行备用账本',
    String book301Name = '工作室主账本',
    String book302Name = '跨境电商账本',
    String bill901Title = 'Apple Store 设备采购',
    String bill901Remark = 'iPhone 18 Pro Max 测试样机票据',
  }) async {
    final SecurityContext tlsCtx = SecurityContext()
      ..useCertificateChainBytes(utf8.encode(_kP8CertPem))
      ..usePrivateKeyBytes(utf8.encode(_kP8CertKeyPem));
    final HttpServer server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      tlsCtx,
    );

    final ServerOriginKey origin = ServerOriginKey.fromHostPort(
      host: '127.0.0.1',
      port: server.port,
    );
    final InMemorySecureVault vault = InMemorySecureVault();
    final TrustedCertFingerprintStore pinStore =
        TrustedCertFingerprintStore(secureVault: vault);
    await pinStore.savePinAndVerifyReadback(
      origin: origin,
      sha256Fingerprint: _kP8CertSha256,
    );

    final TrustedServerClockTracker clockTracker = TrustedServerClockTracker(
      monotonicMillisProvider: () => 1000,
    );
    final TofuTlsHttpClientFactory tlsFactory = TofuTlsHttpClientFactory(
      pinStore: pinStore,
      dnsLookup: (String host) async => <InternetAddress>[
        InternetAddress.loopbackIPv4,
      ],
    );
    final ActiveSessionVault sessionVault =
        ActiveSessionVault(secureVault: vault);
    await sessionVault.establishSession(
      serverId: origin.originId,
      serverBaseUrl: origin.baseUri.toString(),
      userId: 10,
      jwtToken: _buildP8Jwt(10),
    );
    final ServerRevocationOutboxStore outbox = ServerRevocationOutboxStore(
      secureVault: vault,
      tlsClientFactory: tlsFactory,
      clockTracker: clockTracker,
    );

    final ActiveScopeCubit activeScopeCubit = ActiveScopeCubit()
      ..establishAuthenticatedSession(
        serverId: origin.originId,
        userId: 10,
        username: 'alex_hig',
        roleKey: 'admin',
        permissions: const <String>{'*:*:*'},
        groupId: 10,
        groupRole: GroupRole.owner,
        bookId: 201,
                activeGroupName: group10Name,
        activeBookName: book201Name,
      );
    final AmountMaskCubit amountMaskCubit = AmountMaskCubit();
    final BusinessModalHostCubit modalHostCubit = BusinessModalHostCubit();
    final BillStreamCoordinationCubit coordinationCubit =
        BillStreamCoordinationCubit();
    final ReceiptOwnerCubit receiptOwnerCubit = ReceiptOwnerCubit();
    final AppLockController appLockController = AppLockController(
      secureVault: vault,
      legacyVerifierDriver: InMemoryLegacyVerifierDriver(),
    );
    final EditorControllerRegistry editorRegistry = EditorControllerRegistry();
    final MaskedToastController toastController = MaskedToastController();
    final _FakeP8FilePickerPort filePickerPort = _FakeP8FilePickerPort();
    final InMemoryLegacyPreferencesDriver prefsDriver =
        InMemoryLegacyPreferencesDriver();

    final FortuneApiClient apiClient = FortuneApiClient(
      origin: origin,
      tlsClientFactory: tlsFactory,
      activeSessionVault: sessionVault,
      outboxStore: outbox,
      clockTracker: clockTracker,
      scopeReader: activeScopeCubit,
    );

    final DictionariesApiService dictSvc =
        DictionariesApiService(apiClientProvider: () => apiClient);
    final AccountsApiService accSvc =
        AccountsApiService(apiClientProvider: () => apiClient);
    final CurrenciesApiService currSvc =
        CurrenciesApiService(apiClientProvider: () => apiClient);
    final GroupsBooksApiService grpSvc =
        GroupsBooksApiService(apiClientProvider: () => apiClient);

    final DashboardCubit dashboardCubit = DashboardCubit(
      apiService: DashboardApiService(apiClientProvider: () => apiClient),
      activeScopeCubit: activeScopeCubit,
      preferencesStore:
          DashboardPreferencesStore(preferencesDriver: prefsDriver),
      coordinationCubit: coordinationCubit,
      modalHostCubit: modalHostCubit,
      autoLoadOnInit: false,
    );
    final BillsStreamCubit billsStreamCubit = BillsStreamCubit(
      apiService: BillsApiService(apiClientProvider: () => apiClient),
      activeScopeCubit: activeScopeCubit,
      dictionariesLookupPort: dictSvc,
      accountsLookupPort: accSvc,
      receiptOwnerCubit: receiptOwnerCubit,
      coordinationCubit: coordinationCubit,
      modalHostCubit: modalHostCubit,
      autoLoadOnInit: false,
    );
    final QuickAddCubit quickAddCubit = QuickAddCubit(
      apiService: QuickAddApiService(apiClientProvider: () => apiClient),
      activeScopeCubit: activeScopeCubit,
      dictionariesLookupPort: dictSvc,
      accountsLookupPort: accSvc,
      fxRateLookupPort: currSvc,
      filePickerPort: filePickerPort,
      toastController: toastController,
      receiptOwnerCubit: receiptOwnerCubit,
      coordinationCubit: coordinationCubit,
    );
    // 保持 autoHydrateOnSession: false 模拟冷启动尚未预拉全量分组列表的真实边界态！
    final GroupsBooksCubit groupsBooksCubit = GroupsBooksCubit(
      apiService: grpSvc,
      activeScopeCubit: activeScopeCubit,
      accountsLookupPort: accSvc,
      preferencesDriver: prefsDriver,
      modalHostCubit: modalHostCubit,
    );
    final AccountsCubit accountsCubit = AccountsCubit(
      apiService: accSvc,
      activeScopeCubit: activeScopeCubit,
      modalHostCubit: modalHostCubit,
    );
    final FinanceOrdersCubit financeOrdersCubit = FinanceOrdersCubit(
      apiService: FinanceOrdersApiService(apiClientProvider: () => apiClient),
      activeScopeCubit: activeScopeCubit,
      coordinationCubit: coordinationCubit,
      modalHostCubit: modalHostCubit,
    );
    final GoodsKeeperCubit goodsKeeperCubit = GoodsKeeperCubit(
      apiService: GoodsKeeperApiService(apiClientProvider: () => apiClient),
      activeScopeCubit: activeScopeCubit,
      dictionariesLookupPort: dictSvc,
      modalHostCubit: modalHostCubit,
    );
    final RecurringBillsCubit recurringBillsCubit = RecurringBillsCubit(
      apiService: RecurringBillsApiService(apiClientProvider: () => apiClient),
      activeScopeCubit: activeScopeCubit,
      dictionariesLookupPort: dictSvc,
      accountsLookupPort: accSvc,
      coordinationCubit: coordinationCubit,
    );
    final DictionariesCubit dictionariesCubit = DictionariesCubit(
      apiService: dictSvc,
      activeScopeCubit: activeScopeCubit,
      modalHostCubit: modalHostCubit,
    );
    final CurrenciesCubit currenciesCubit = CurrenciesCubit(
      apiService: currSvc,
      activeScopeCubit: activeScopeCubit,
    );
    final BillImportExportCubit billImportExportCubit = BillImportExportCubit(
      apiService:
          BillImportExportApiService(apiClientProvider: () => apiClient),
      activeScopeCubit: activeScopeCubit,
      importedBillsResolutionService:
          ImportedBillsResolutionService(apiClientProvider: () => apiClient),
      modalHostCubit: modalHostCubit,
      coordinationCubit: coordinationCubit,
    );
    final StatsInsightsCubit statsInsightsCubit = StatsInsightsCubit(
      apiService: StatsInsightsApiService(apiClientProvider: () => apiClient),
      activeScopeCubit: activeScopeCubit,
      modalsApiService:
          StatsInsightsModalsApiService(apiClientProvider: () => apiClient),
      accountsLookupPort: accSvc,
      dictionariesLookupPort: dictSvc,
      coordinationCubit: coordinationCubit,
      modalHostCubit: modalHostCubit,
      autoLoadOnInit: false,
    );
    final DiagnosticsLogsCubit diagnosticsLogsCubit = DiagnosticsLogsCubit(
      apiService: AuditLogsApiService(apiClientProvider: () => apiClient),
      activeScopeCubit: activeScopeCubit,
      ringLogger: SanitizedRingLogger()..info('network', 'TLS ready'),
      modalHostCubit: modalHostCubit,
    );
    final AppPreferencesCubit appPreferencesCubit = AppPreferencesCubit(
      amountMaskCubit: amountMaskCubit,
      dashboardLayoutResetPort: dashboardCubit,
      statsLayoutResetPort: statsInsightsCubit,
      monthStartDaySyncListeners: <MonthStartDaySyncPort>[
        dashboardCubit,
        statsInsightsCubit,
      ],
    );

    final _UiP8FullAppHarness harness = _UiP8FullAppHarness._(
      server: server,
      apiClient: apiClient,
      activeScopeCubit: activeScopeCubit,
      amountMaskCubit: amountMaskCubit,
      modalHostCubit: modalHostCubit,
      coordinationCubit: coordinationCubit,
      receiptOwnerCubit: receiptOwnerCubit,
      appLockController: appLockController,
      editorRegistry: editorRegistry,
      toastController: toastController,
      filePickerPort: filePickerPort,
      dashboardCubit: dashboardCubit,
      billsStreamCubit: billsStreamCubit,
      quickAddCubit: quickAddCubit,
      groupsBooksCubit: groupsBooksCubit,
      accountsCubit: accountsCubit,
      financeOrdersCubit: financeOrdersCubit,
      goodsKeeperCubit: goodsKeeperCubit,
      recurringBillsCubit: recurringBillsCubit,
      dictionariesCubit: dictionariesCubit,
      currenciesCubit: currenciesCubit,
      billImportExportCubit: billImportExportCubit,
      statsInsightsCubit: statsInsightsCubit,
      diagnosticsLogsCubit: diagnosticsLogsCubit,
      appPreferencesCubit: appPreferencesCubit,
    );

    server.listen((HttpRequest req) async {
      final BytesBuilder bb = BytesBuilder(copy: false);
      await for (final List<int> chunk in req) {
        bb.add(chunk);
      }
      final Uint8List bodyBytes = bb.takeBytes();
      final String p = req.uri.path;
      final String fullUrl = req.uri.hasQuery ? '$p?${req.uri.query}' : p;
      harness.requestedPathsWithQuery.add('${req.method} $fullUrl');

      void reply(Object? data, {int code = 0, String msg = 'ok'}) {
        req.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..headers.set(
            HttpHeaders.dateHeader,
            HttpDate.format(DateTime.utc(2026, 12, 28, 8)),
          )
          ..write(
            jsonEncode(<String, Object?>{
              'code': code,
              'msg': msg,
              'data': data,
            }),
          )
          ..close();
      }

      // 1:1 复现真实 FortuneBoot-Server `FortuneGroupService`：roleType 为 null，仅填充 roleTypeDesc！
      final List<Map<String, Object?>> serverGroups = <Map<String, Object?>>[
        <String, Object?>{
          'groupId': 10,
          'groupName': group10Name,
          'defaultCurrency': 'CNY',
          'roleType': null,
          'roleTypeDesc': '管理员',
          'defaultBookId': 201,
          'defaultBookName': book201Name,
          'enable': true,
        },
        <String, Object?>{
          'groupId': 20,
          'groupName': group20Name,
          'defaultCurrency': 'USD',
          'roleType': null,
          'roleTypeDesc': '协作者',
          'defaultBookId': 301,
          'defaultBookName': book301Name,
          'enable': true,
        },
      ];

      final Map<int, List<Map<String, Object?>>> booksByGroup =
          <int, List<Map<String, Object?>>>{
        10: <Map<String, Object?>>[
          <String, Object?>{
            'bookId': 201,
            'groupId': 10,
            'bookName': book201Name,
            'defaultCurrency': 'CNY',
            'enable': true,
            'recycleBin': false,
          },
          <String, Object?>{
            'bookId': 202,
            'groupId': 10,
            'bookName': book202Name,
            'defaultCurrency': 'HKD',
            'enable': true,
            'recycleBin': false,
          },
        ],
        20: <Map<String, Object?>>[
          <String, Object?>{
            'bookId': 301,
            'groupId': 20,
            'bookName': book301Name,
            'defaultCurrency': 'USD',
            'enable': true,
            'recycleBin': false,
          },
          <String, Object?>{
            'bookId': 302,
            'groupId': 20,
            'bookName': book302Name,
            'defaultCurrency': 'EUR',
            'enable': true,
            'recycleBin': false,
          },
        ],
      };

      if (p == '/fortune/group/getEnableList') {
        reply(serverGroups);
        return;
      }
      if (p == '/fortune/group/getPage') {
        reply(<String, Object?>{'rows': serverGroups, 'total': 2});
        return;
      }
      if (p == '/fortune/group/getDefaultGroupId') {
        reply(10);
        return;
      }
      final RegExp enabledBookRe =
          RegExp(r'^/fortune/book/base/(\d+)/getEnableList$');
      final RegExpMatch? bookMatch = enabledBookRe.firstMatch(p);
      if (bookMatch != null) {
        final int gid = int.parse(bookMatch.group(1)!);
        reply(booksByGroup[gid] ?? const <Object?>[]);
        return;
      }
      if (p == '/fortune/book/base/getPage') {
        final int gid =
            int.tryParse(req.uri.queryParameters['groupId'] ?? '10') ?? 10;
        final bool rec = req.uri.queryParameters['recycleBin'] == 'true';
        final List<Map<String, Object?>> rows =
            rec ? const <Map<String, Object?>>[] : (booksByGroup[gid] ?? const <Map<String, Object?>>[]);
        reply(<String, Object?>{'rows': rows, 'total': rows.length});
        return;
      }
      if (p.contains('/fortune/account/') && p.endsWith('/getEnableList')) {
        final bool isGroup20 = p.contains('/20/');
        reply(<Map<String, Object?>>[
          <String, Object?>{
            'accountId': isGroup20 ? 502 : 501,
            'groupId': isGroup20 ? 20 : 10,
            'accountName': isGroup20 ? 'Chase Business' : 'CMB Checking',
            'accountType': 1,
            'currencyCode': isGroup20 ? 'USD' : 'CNY',
            'balance': '12800.00',
            'enable': true,
            'include': true,
            'canExpense': true,
            'canIncome': true,
            'canTransferOut': true,
            'canTransferIn': true,
          },
        ]);
        return;
      }
      if (p.contains('/fortune/category/') && p.endsWith('/getEnableList')) {
        reply(<Map<String, Object?>>[
          <String, Object?>{
            'categoryId': 701,
            'bookId': 201,
            'categoryName': 'Digital Gear',
            'categoryType': 1,
            'parentId': -1,
            'enable': true,
          },
        ]);
        return;
      }
      if ((p.contains('/fortune/tag/') ||
              p.contains('/fortune/payee/') ||
              p.contains('/fortune/member/')) &&
          p.endsWith('/getEnableList')) {
        reply(const <Object?>[]);
        return;
      }
      if (p == '/fortune/bill/getPage') {
        reply(<String, Object?>{
          'rows': <Map<String, Object?>>[
            <String, Object?>{
              'billId': 901,
              'bookId': 201,
              'title': bill901Title,
              'billType': 1,
              'accountId': 501,
              'accountName': 'CMB Checking',
              'currencyCode': 'CNY',
              'amount': 8999.00,
              'convertedAmount': 8999.00,
              'tradeTime': '2026-12-28 10:30:00',
              'confirm': true,
              'include': true,
              'hasFile': true,
              'payeeName': 'Apple Store',
              'remark': bill901Remark,
              'tagList': <Map<String, Object?>>[
                <String, Object?>{'tagId': 81, 'tagName': 'Hardware'},
              ],
              'categoryAmountPair': <Map<String, Object?>>[
                <String, Object?>{
                  'categoryId': 701,
                  'categoryName': 'Digital Gear',
                  'amount': 8999.00,
                },
              ],
            },
          ],
          'total': 1,
        });
        return;
      }
      if (p == '/fortune/include/getBillStatistics') {
        reply(<String, Object?>{
          'expense': 8999.00,
          'income': 20000.00,
          'surplus': 11001.00,
        });
        return;
      }
      if (p == '/fortune/bill/file/901/getByBillId') {
        final Completer<void>? gate = harness.pendingAttachmentFetchCompleter;
        if (gate != null && !gate.isCompleted) {
          await gate.future;
        }
        if (harness.failNextAttachmentFetch) {
          harness.failNextAttachmentFetch = false;
          reply(null, code: 500, msg: 'Attachment storage timeout');
          return;
        }
        reply(<Map<String, Object?>>[
          <String, Object?>{
            'fileId': 51,
            'billId': 901,
            'originalName':
                'image_picker_CAF84482-1234-5678-ABCD-999988887777.jpg',
            'contentType': 'image/jpeg',
            'size': 3607101,
            'fileData': _kValid1x1PngBase64,
          },
          <String, Object?>{
            'fileId': 52,
            'billId': 901,
            'originalName': 'apple_tax_invoice_2026_12_long_serial_8899.pdf',
            'contentType': 'application/pdf',
            'size': 262144,
            'fileData': _kMinimalPdfBase64,
          },
        ]);
        return;
      }
      if (req.method == 'PUT' && p == '/fortune/bill/modify') {
        harness.billModifyCallCount++;
        final String rawBodyText = latin1.decode(bodyBytes);
        harness.lastModifiedRetainedFileCount =
            RegExp('filename="').allMatches(rawBodyText).length;
        reply(true);
        return;
      }
      if (p.contains('AssetsLiabilities')) {
        reply(<String, Object?>{
          'totalAssets': 80000,
          'totalLiabilities': 5000,
          'netAssets': 75000,
        });
        return;
      }
      if (p.contains('/getPage')) {
        reply(<String, Object?>{'rows': const <Object?>[], 'total': 0});
        return;
      }
      reply(const <Object?>[]);
    });

    return harness;
  }

  Widget buildSimulatedIphone18ProMaxStage({
    required Locale locale,
    required GlobalKey<AdaptivePostureShellState> shellKey,
    EdgeInsets padding = const EdgeInsets.only(top: 59.0, bottom: 34.0),
    EdgeInsets viewPadding = const EdgeInsets.only(top: 59.0, bottom: 34.0),
    Size size = const Size(430.0, 932.0),
  }) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<ActiveScopeCubit>.value(value: activeScopeCubit),
        BlocProvider<AmountMaskCubit>.value(value: amountMaskCubit),
        BlocProvider<BusinessModalHostCubit>.value(value: modalHostCubit),
        BlocProvider<BillStreamCoordinationCubit>.value(
          value: coordinationCubit,
        ),
        BlocProvider<ReceiptOwnerCubit>.value(value: receiptOwnerCubit),
        BlocProvider<AppLockController>.value(value: appLockController),
        BlocProvider<AppPreferencesCubit>.value(value: appPreferencesCubit),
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
        theme: buildFortuneThemeData(brightness: Brightness.light),
        builder: (BuildContext context, Widget? child) {
          final MediaQueryData baseMq = MediaQuery.of(context);
          return MediaQuery(
            data: baseMq.copyWith(
              size: size,
              padding: padding,
              viewPadding: viewPadding,
              textScaler: HigTypographyScale.fromSystemScaler(
                TextScaler.noScaling,
              ),
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: AdaptivePostureShell(
          key: shellKey,
          editorRegistry: editorRegistry,
          toastController: toastController,
          quickAddCubit: quickAddCubit,
          dashboardCubit: dashboardCubit,
          billsStreamCubit: billsStreamCubit,
          groupsBooksCubit: groupsBooksCubit,
          accountsCubit: accountsCubit,
          financeOrdersCubit: financeOrdersCubit,
          goodsKeeperCubit: goodsKeeperCubit,
          recurringBillsCubit: recurringBillsCubit,
          dictionariesCubit: dictionariesCubit,
          currenciesCubit: currenciesCubit,
          billImportExportCubit: billImportExportCubit,
          statsInsightsCubit: statsInsightsCubit,
          diagnosticsLogsCubit: diagnosticsLogsCubit,
          appPreferencesCubit: appPreferencesCubit,
        ),
      ),
    );
  }

  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    editorRegistry.dispose();
    toastController.dispose();
    await dashboardCubit.close();
    await billsStreamCubit.close();
    await quickAddCubit.close();
    await groupsBooksCubit.close();
    await accountsCubit.close();
    await financeOrdersCubit.close();
    await goodsKeeperCubit.close();
    await recurringBillsCubit.close();
    await dictionariesCubit.close();
    await currenciesCubit.close();
    await billImportExportCubit.close();
    await statsInsightsCubit.close();
    await diagnosticsLogsCubit.close();
    await appPreferencesCubit.close();
    await appLockController.close();
    await coordinationCubit.close();
    await modalHostCubit.close();
    await receiptOwnerCubit.close();
    await amountMaskCubit.close();
    await activeScopeCubit.close();
    await Future<void>.delayed(const Duration(milliseconds: 350));
    await server.close();
    apiClient.close(force: true);
    await server.close(force: true);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  group('UI-P8 Gate #32: iPhone 18 Pro Max 灵动岛避让、跨组切换、详情调序与编辑态缩略图灯箱门禁', () {
    HttpOverrides? savedHttpOverrides;
    setUp(() {
      savedHttpOverrides = HttpOverrides.current;
      HttpOverrides.global = null;
    });
    tearDown(() {
      HttpOverrides.global = savedHttpOverrides;
    });
    testWidgets(
      '32.1 iPhone 18 Pro Max (430x932, top=59pt, bottom=34pt) 全一级主舞台、11 个二级子页、未登录页、应用锁与高屏抽屉零灵动岛遮挡',
      (WidgetTester tester) async {
        tester.view.padding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
        tester.view.viewPadding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
        addTearDown(tester.view.reset);
        tester.view.physicalSize = const Size(430.0 * 3.0, 932.0 * 3.0);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _UiP8FullAppHarness harness = (await tester.runAsync(_UiP8FullAppHarness.start))!;
        addTearDown(() => tester.runAsync(harness.dispose));
        final GlobalKey<AdaptivePostureShellState> shellKey =
            GlobalKey<AdaptivePostureShellState>();

        // 即使外层父组件意外清零了 padding，仅保留 viewPadding.top = 59.0 / bottom = 34.0 也必须 100% 避让！
        await tester.pumpWidget(
          harness.buildSimulatedIphone18ProMaxStage(
            locale: const Locale('zh'),
            shellKey: shellKey,
            padding: EdgeInsets.zero,
          ),
        );
        await _pumpAndDrainIo(tester);

        // 顶部毛玻璃背景层必须向上铺满至物理顶缘 y = 0.0
        final Finder frostedTopBar = find.byKey(
          const ValueKey<String>('hig_main_stage_top_safe_frosted_bar'),
        );
        expect(frostedTopBar, findsOneWidget);
        expect(tester.getTopLeft(frostedTopBar).dy, equals(0.0));

        // 核查四大一级主舞台 Tab 顶栏胶囊、隐私小眼睛、个人头像及底部悬浮导航坞
        for (int navIdx = 0; navIdx < 4; navIdx++) {
          await tester.tap(
            find.byKey(ValueKey<String>('primary_nav_slot_$navIdx')),
          );
          await _pumpAndDrainIo(tester);

          final double pillTop = tester
              .getTopLeft(
                find.byKey(const ValueKey<String>('hig_header_scope_pill')),
              )
              .dy;
          final double eyeTop = tester
              .getTopLeft(
                find.byKey(const ValueKey<String>('hig_header_eye_toggle_btn')),
              )
              .dy;
          final double avatarTop = tester
              .getTopLeft(
                find.byKey(
                  const ValueKey<String>('hig_header_avatar_settings_btn'),
                ),
              )
              .dy;
          expect(
            pillTop,
            greaterThanOrEqualTo(59.0),
            reason: 'Tab $navIdx 顶栏分组·账本胶囊被 59pt 灵动岛遮挡: dy=$pillTop',
          );
          expect(
            eyeTop,
            greaterThanOrEqualTo(59.0),
            reason: 'Tab $navIdx 顶栏小眼睛被 59pt 灵动岛遮挡: dy=$eyeTop',
          );
          expect(
            avatarTop,
            greaterThanOrEqualTo(59.0),
            reason: 'Tab $navIdx 顶栏头像被 59pt 灵动岛遮挡: dy=$avatarTop',
          );
        }

        // 底部悬浮毛玻璃导航坞妥善避让 34pt Home 指示条（底边 <= 932 - 34 = 898）
        final double dockBottom = tester
            .getBottomRight(find.byType(HigFloatingGlassDock))
            .dy;
        expect(dockBottom, lessThanOrEqualTo(932.0 - 34.0));

        // 核查全局全部 11 个二级子页单层毛玻璃导航栏：毛玻璃顶缘 y == 0，返回按钮与标题 dy >= 59.0
        for (final ShellSecondarySubView subView
            in ShellSecondarySubView.values) {
          if (subView == ShellSecondarySubView.none) {
            continue;
          }
          shellKey.currentState!.showSecondarySubView(subView);
          await tester.pump();
          await tester.runAsync<void>(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 120));

          final Finder navGlass = find.byKey(
            const ValueKey<String>('hig_secondary_cupertino_nav_bar'),
          );
          expect(navGlass, findsOneWidget);
          expect(tester.getTopLeft(navGlass).dy, equals(0.0));

          final double backTop = tester
              .getTopLeft(
                find.byKey(
                  const ValueKey<String>('hig_header_subview_back_btn'),
                ),
              )
              .dy;
          final double titleTop = tester
              .getTopLeft(
                find.byKey(const ValueKey<String>('hig_header_large_title')),
              )
              .dy;
          expect(
            backTop,
            greaterThanOrEqualTo(59.0),
            reason: '$subView 二级页返回按钮侵入 59pt 灵动岛: dy=$backTop',
          );
          expect(
            titleTop,
            greaterThanOrEqualTo(59.0),
            reason: '$subView 二级页标题侵入 59pt 灵动岛: dy=$titleTop',
          );
        }

        // 返回主舞台并打开 90% 高屏极速记账台抽屉：顶边必须停在灵动岛下方 (>= 69pt)，底栏避让 34pt Home 指示条
        shellKey.currentState!.showSecondarySubView(
          ShellSecondarySubView.none,
        );
        await _pumpAndDrainIo(tester);
        await tester.tap(
          find.byKey(const ValueKey<String>('primary_nav_slot_0')),
        );
        shellKey.currentState!.openEditorSheet();
        await _pumpAndDrainIo(tester);

        final Rect editorRect = tester.getRect(
          find.byKey(
            const ValueKey<String>('adaptive_shell_editor_positioned_slot'),
          ),
        );
        expect(editorRect.top, greaterThanOrEqualTo(59.0 + 10.0));
        expect(editorRect.height, lessThanOrEqualTo(932.0 - 59.0 - 10.0));

        // 即使在矮屏灵动岛视口（如横屏 844x390, top=59pt）下，记账抽屉顶边依然严格 >= 69pt！
        await tester.pumpWidget(
          harness.buildSimulatedIphone18ProMaxStage(
            locale: const Locale('zh'),
            shellKey: shellKey,
            size: const Size(844.0, 390.0),
            padding: const EdgeInsets.only(top: 59.0, bottom: 21.0),
            viewPadding: const EdgeInsets.only(top: 59.0, bottom: 21.0),
          ),
        );
        await _pumpAndDrainIo(tester);
        final Rect landscapeEditorRect = tester.getRect(
          find.byKey(
            const ValueKey<String>('adaptive_shell_editor_positioned_slot'),
          ),
        );
        expect(landscapeEditorRect.top, greaterThanOrEqualTo(59.0 + 10.0));

        // 同步校验 MaskedToastOverlay、未登录 AuthOnboardingScreen 与应用锁 PIN 解锁页在 top=59pt 下零重叠
        harness.toastController.show('灵动岛顶部安全区提示测试');
        await tester.pump();
        final double toastTop = tester
            .getTopLeft(find.byKey(const ValueKey<String>('masked_toast_banner')))
            .dy;
        expect(toastTop, greaterThanOrEqualTo(59.0));

        final InMemorySecureVault authVault = InMemorySecureVault();
        final TrustedCertFingerprintStore authPinStore =
            TrustedCertFingerprintStore(secureVault: authVault);
        final TrustedServerClockTracker authClock = TrustedServerClockTracker(
          monotonicMillisProvider: () => 1000,
        );
        final TofuTlsHttpClientFactory authTls = TofuTlsHttpClientFactory(
          pinStore: authPinStore,
          dnsLookup: (String _) async => <InternetAddress>[
            InternetAddress.loopbackIPv4,
          ],
        );
        final ActiveSessionVault authSession =
            ActiveSessionVault(secureVault: authVault);
        final ServerRevocationOutboxStore authOutbox =
            ServerRevocationOutboxStore(
          secureVault: authVault,
          tlsClientFactory: authTls,
          clockTracker: authClock,
        );
        final ActiveScopeCubit authScope = ActiveScopeCubit();
        final AuthOnboardingCubit authCubit = AuthOnboardingCubit(
          apiService: AuthOnboardingApiService(
            apiClientResolver: (ServerOriginKey o) => FortuneApiClient(
              origin: o,
              tlsClientFactory: authTls,
              activeSessionVault: authSession,
              outboxStore: authOutbox,
              clockTracker: authClock,
              scopeReader: authScope,
            ),
            tlsClientFactory: authTls,
            activeSessionVault: authSession,
            outboxStore: authOutbox,
            activeScopeCubit: authScope,
          ),
          historyStore: ServerHistoryStore(
            preferencesDriver: InMemoryLegacyPreferencesDriver(),
          ),
          pinStore: authPinStore,
          outboxStore: authOutbox,
          activeScopeCubit: authScope,
        );
        addTearDown(() async {
          await authCubit.close();
          await authScope.close();
          await authSession.dispose();
        });
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<ActiveScopeCubit>.value(value: authScope),
              BlocProvider<AmountMaskCubit>.value(
                value: harness.amountMaskCubit,
              ),
            ],
            child: MaterialApp(
              locale: const Locale('zh'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              theme: buildFortuneThemeData(brightness: Brightness.light),
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(430.0, 932.0),
                  viewPadding: EdgeInsets.only(top: 59.0, bottom: 34.0),
                ),
                child: AuthOnboardingScreen(cubit: authCubit),
              ),
            ),
          ),
        );
        await _pumpAndDrainIo(tester);
        final double authFirstTextTop =
            tester.getTopLeft(find.byType(Text).first).dy;
        expect(authFirstTextTop, greaterThanOrEqualTo(59.0));

        harness.appLockController.emit(
          harness.appLockController.state.copyWith(
            isLocked: true,
            overlayMode: AppLockOverlayMode.pinUnlock,
          ),
        );
        await tester.pumpWidget(
          BlocProvider<AppLockController>.value(
            value: harness.appLockController,
            child: MaterialApp(
              locale: const Locale('zh'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              theme: buildFortuneThemeData(brightness: Brightness.light),
              home: const MediaQuery(
                data: MediaQueryData(
                  size: Size(430.0, 932.0),
                  viewPadding: EdgeInsets.only(top: 59.0, bottom: 34.0),
                ),
                child: Scaffold(body: HigAppLockOverlay()),
              ),
            ),
          ),
        );
        await _pumpAndDrainIo(tester);
        final double lockFirstTextTop =
            tester.getTopLeft(find.byType(Text).first).dy;
        expect(lockFirstTextTop, greaterThanOrEqualTo(59.0));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)),
        );
        await tester.pump();
        await tester.runAsync(harness.dispose);
        await tester.pump(const Duration(seconds: 1));
      },
    );

    testWidgets(
      '32.2 顶栏「分组·账本」切换面板：冷启动自动拉取全部分组、兼容服务端 roleType=null+roleTypeDesc、一键跨分组切换与展开直选账本闭环',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430.0 * 3.0, 932.0 * 3.0);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _UiP8FullAppHarness harness = (await tester.runAsync(_UiP8FullAppHarness.start))!;
        addTearDown(() => tester.runAsync(harness.dispose));
        final GlobalKey<AdaptivePostureShellState> shellKey =
            GlobalKey<AdaptivePostureShellState>();

        // 确认初始冷启动缓存中 GroupsBooksCubit 尚未加载全部分组
        expect(harness.groupsBooksCubit.state.groups, isEmpty);

        await tester.pumpWidget(
          harness.buildSimulatedIphone18ProMaxStage(
            locale: const Locale('zh'),
            shellKey: shellKey,
          ),
        );
        await _pumpAndDrainIo(tester);

        // 1. 点击顶栏 [● 分组·账本 ⌄] 胶囊 -> 自动请求 /fortune/group/getEnableList 拉回全部启用分组
        await tester.runAsync<void>(() async {
          await tester.tap(
            find.byKey(const ValueKey<String>('hig_header_scope_pill')),
          );
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 300));
        });
        await _pumpAndDrainIo(tester);

        expect(
          harness.requestedPathsWithQuery
              .any((String r) => r == 'GET /fortune/group/getEnableList'),
          isTrue,
        );
        expect(
          find.byKey(const ValueKey<String>('hig_book_switcher_sheet')),
          findsOneWidget,
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await _pumpAndDrainIo(tester);
        expect(
          find.byKey(const ValueKey<String>('book_switcher_group_10')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('book_switcher_group_20')),
          findsOneWidget,
        );
        // 当前活跃分组 #10 具备清晰的苹果蓝 ✓ 标识，且每个分组热区高度 >= 44pt
        expect(
          find.byKey(const ValueKey<String>('book_switcher_group_check_10')),
          findsOneWidget,
        );
        expect(
          tester
              .getSize(
                find.byKey(const ValueKey<String>('book_switcher_group_20')),
              )
              .height,
          greaterThanOrEqualTo(44.0),
        );

        // 2. 点击非当前分组「工作室经营组」(#20) -> 自动加载 /fortune/book/base/20/getEnableList，
        // 选中默认账本 #301，更新 ActiveScopeCubit，驱动看板与流水重刷，并平滑关闭切换面板！
        harness.requestedPathsWithQuery.clear();
        await tester.runAsync<void>(() async {
          await tester.tap(
            find.byKey(const ValueKey<String>('book_switcher_group_20')),
          );
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 160));
        });
        await _pumpAndDrainIo(tester);

        expect(
          find.byKey(const ValueKey<String>('hig_book_switcher_sheet')),
          findsNothing,
          reason: '切换至新分组成功后应平滑关闭快切面板',
        );
        expect(harness.activeScopeCubit.currentScopeSnapshot.groupId, equals(20));
        expect(harness.activeScopeCubit.currentScopeSnapshot.bookId, equals(301));
        expect(
          harness.activeScopeCubit.currentScopeSnapshot.baseCurrency,
          equals('USD'),
        );
        expect(
          harness.activeScopeCubit.state.groupRole,
          equals(GroupRole.actor),
        );
        expect(
          harness.requestedPathsWithQuery.any(
            (String r) => r == 'GET /fortune/book/base/20/getEnableList',
          ),
          isTrue,
        );
        // 验证全局业务模块收到 ActiveScopeCubit 变更并自动触发重刷请求
        // Wait briefly for downstream cubits listening to ActiveScopeCubit
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 120)),
        );
        await _pumpAndDrainIo(tester);
        expect(
          harness.requestedPathsWithQuery.any(
            (String r) =>
                r.contains('/fortune/include/getBillStatistics') ||
                r.contains('/fortune/bill/getPage') ||
                r.contains('/fortune/account/') ||
                r.contains('/fortune/include/'),
          ),
          isTrue,
          reason:
              'Expected scope switch to trigger downstream refresh, got: ${harness.requestedPathsWithQuery}',
        );
        expect(
          find.textContaining('工作室经营组 · 工作室主账本'),
          findsOneWidget,
        );

        // 3. 再次打开切换面板，展开非活跃分组 #10 的账本列表并直接点选非默认账本 #202（旅行备用账本）
        await tester.runAsync<void>(() async {
          await tester.tap(
            find.byKey(const ValueKey<String>('hig_header_scope_pill')),
          );
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 120));
        });
        await _pumpAndDrainIo(tester);

        expect(
          find.byKey(const ValueKey<String>('book_switcher_group_check_20')),
          findsOneWidget,
        );
        await tester.runAsync<void>(() async {
          await tester.tap(
            find.byKey(const ValueKey<String>('book_switcher_expand_group_10')),
          );
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 120));
        });
        await _pumpAndDrainIo(tester);

        final Finder book202Finder = find.byKey(
          const ValueKey<String>('book_switcher_book_202'),
        );
        expect(book202Finder, findsOneWidget);
        await tester.runAsync<void>(() async {
          await tester.tap(book202Finder);
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 160));
        });
        await _pumpAndDrainIo(tester);

        expect(harness.activeScopeCubit.currentScopeSnapshot.groupId, equals(10));
        expect(harness.activeScopeCubit.currentScopeSnapshot.bookId, equals(202));
        expect(
          harness.activeScopeCubit.currentScopeSnapshot.baseCurrency,
          equals('HKD'),
        );

        // 4. 复查「分组、成员与账本管理」二级页中的分组切换芯片同样 100% 联动 ActiveScopeCubit
        await tester.runAsync<void>(() async {
          shellKey.currentState!.showSecondarySubView(
            ShellSecondarySubView.groupsBooksGovernance,
          );
          await Future<void>.delayed(const Duration(milliseconds: 300));
        });
        await _pumpAndDrainIo(tester);

        await tester.runAsync<void>(() async {
          await tester.tap(
            find.byKey(const ValueKey<String>('scope_switch_group_20')),
          );
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 160));
        });
        await _pumpAndDrainIo(tester);
        expect(harness.activeScopeCubit.currentScopeSnapshot.groupId, equals(20));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)),
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(harness.dispose);
        await tester.pump(const Duration(seconds: 1));
      },
    );

    testWidgets(
      '32.3 账单流水详情 Sheet 严格几何视觉层次：状态开关白卡位于信息卡之后、[编辑 | 复制同款] 与 [删除] 之前，且顶缘不越灵动岛',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430.0 * 3.0, 932.0 * 3.0);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _UiP8FullAppHarness harness = (await tester.runAsync(_UiP8FullAppHarness.start))!;
        addTearDown(() => tester.runAsync(harness.dispose));
        final GlobalKey<AdaptivePostureShellState> shellKey =
            GlobalKey<AdaptivePostureShellState>();

        await tester.pumpWidget(
          harness.buildSimulatedIphone18ProMaxStage(
            locale: const Locale('zh'),
            shellKey: shellKey,
          ),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('primary_nav_slot_1')),
        );
        await _pumpAndDrainIo(tester);
        await tester.runAsync<void>(() async {
          await harness.billsStreamCubit.loadFirstPage();
          await Future<void>.delayed(const Duration(milliseconds: 120));
        });
        await _pumpAndDrainIo(tester);

        await tester.runAsync<void>(() async {
          await tester.tap(
            find.byKey(const ValueKey<String>('bill_row_card_901')),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 300));
        });
        await _pumpAndDrainIo(tester);

        final Finder detailSheet = find.byKey(
          const ValueKey<String>('bill_detail_grouped_sheet_901'),
        );
        expect(detailSheet, findsOneWidget);
        expect(
          tester.getTopLeft(detailSheet).dy,
          greaterThanOrEqualTo(59.0 + 10.0),
          reason: '账单详情 Sheet 顶边必须停在 59pt 灵动岛下方',
        );

        final Rect heroRect = tester.getRect(
          find.byKey(const ValueKey<String>('bill_detail_hero_card_901')),
        );
        final Rect accountingRect = tester.getRect(
          find.byKey(const ValueKey<String>('bill_detail_accounting_card_901')),
        );
        final Rect attributionRect = tester.getRect(
          find.byKey(
            const ValueKey<String>('bill_detail_attribution_card_901'),
          ),
        );
        final Rect remarkAttachmentsRect = tester.getRect(
          find.byKey(
            const ValueKey<String>('bill_detail_remark_attachments_card_901'),
          ),
        );

        // 滚至下半区核查 ⑤ 状态开关白卡 -> ⑥ [编辑 | 复制同款] -> ⑦ [删除此笔账单] 的严格上下坐标序
        final Finder deleteFinder = find.byKey(
          const ValueKey<String>('bill_action_delete_request_901'),
        );
        expect(heroRect.top, lessThan(accountingRect.top));
        expect(accountingRect.top, lessThan(attributionRect.top));
        expect(attributionRect.top, lessThan(remarkAttachmentsRect.top));

        await tester.ensureVisible(deleteFinder);
        await _pumpAndDrainIo(tester);

        final Rect remarkAfterScroll = tester.getRect(
          find.byKey(
            const ValueKey<String>('bill_detail_remark_attachments_card_901'),
          ),
        );
        final Rect switchesRect = tester.getRect(
          find.byKey(const ValueKey<String>('bill_detail_switches_card_901')),
        );
        final Rect editRect = tester.getRect(
          find.byKey(const ValueKey<String>('bill_action_edit_901')),
        );
        final Rect copyRect = tester.getRect(
          find.byKey(const ValueKey<String>('bill_action_copy_901')),
        );
        final Rect deleteRect = tester.getRect(deleteFinder);

        expect(
          remarkAfterScroll.bottom,
          lessThanOrEqualTo(switchesRect.top),
          reason: '⑤ 状态开关白卡必须位于 ④ 备注与票据附件卡下方',
        );
        expect(
          switchesRect.bottom,
          lessThanOrEqualTo(editRect.top),
          reason: '⑤ 状态开关白卡必须上移至 ⑥ [编辑 | 复制同款] 之前！',
        );
        expect(editRect.top, closeTo(copyRect.top, 0.01));
        expect(editRect.width, closeTo(copyRect.width, 0.01));
        expect(
          editRect.bottom,
          lessThanOrEqualTo(deleteRect.top),
          reason: '⑥ [编辑 | 复制同款] 必须位于 ⑦ [删除此笔账单] 之上',
        );
      },
    );

    testWidgets(
      '32.4 极速记账编辑态：历史附件异步加载期与失败态锁止保存按钮防清空、76x76 圆角图片缩略图 + 全屏缩放翻页灯箱 + Apple Files 文档卡 + Locale(en) 零汉字残留',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430.0 * 3.0, 932.0 * 3.0);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _UiP8FullAppHarness harness = (await tester.runAsync(
          () => _UiP8FullAppHarness.start(
            group10Name: 'Family Group',
            group20Name: 'Studio Group',
            book201Name: 'Household Book',
            book202Name: 'Travel Book',
            book301Name: 'Studio Main Book',
            book302Name: 'Global Commerce Book',
            bill901Title: 'Apple Store Purchase',
            bill901Remark: 'Hardware receipt verification',
          ),
        ))!;
        addTearDown(() => tester.runAsync(harness.dispose));
        final GlobalKey<AdaptivePostureShellState> shellKey =
            GlobalKey<AdaptivePostureShellState>();

        await tester.pumpWidget(
          harness.buildSimulatedIphone18ProMaxStage(
            locale: const Locale('zh'),
            shellKey: shellKey,
          ),
        );
        await _pumpAndDrainIo(tester);

        final FortuneBillDto billToEdit = FortuneBillDto(
          billId: 901,
          bookId: 201,
          billType: 1,
          title: 'Apple Store Purchase',
          accountId: 501,
          accountName: 'CMB Checking',
          amount: DecimalMoney.parse('8999.00'),
          convertedAmount: DecimalMoney.parse('8999.00'),
          tradeTime: '2026-12-28 10:30:00',
          // 刻意保持默认 hasFile == false 模拟列表/分录简略 DTO 未带标记的极端场景，验证编辑态依然可靠拉取 getByBillId！
          remark: 'Hardware receipt verification',
          categoryAmountPair: <BillCategoryAmountDto>[
            BillCategoryAmountDto(
              categoryId: 701,
              categoryName: 'Digital Gear',
              amount: DecimalMoney.parse('8999.00'),
            ),
          ],
        );

        // 1. 挂起 GET /fortune/bill/file/901/getByBillId 并注入首次失败：
        // 验证加载期间展示「正在加载原有附件...」且底部「保存修改」硬禁用（0 发包防清空存量票据）！
        final Completer<void> fetchGate = Completer<void>();
        harness.pendingAttachmentFetchCompleter = fetchGate;
        harness.failNextAttachmentFetch = true;

        late Future<bool> enterEditFuture;
        await tester.runAsync<void>(() async {
          enterEditFuture = harness.quickAddCubit.enterEditExisting(billToEdit);
          shellKey.currentState!.openEditorSheet();
          await Future<void>.delayed(const Duration(milliseconds: 60));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(harness.quickAddCubit.state.isLoadingAttachments, isTrue);
        expect(
          harness.quickAddCubit.state.isCommitReady(
            hasAuthenticatedSession: true,
          ),
          isFalse,
          reason: '历史附件异步加载完成前必须禁用保存修改按钮，严防误删原有票据',
        );
        expect(
          find.byKey(
            const ValueKey<String>('quick_add_attachments_loading_bar'),
          ),
          findsOneWidget,
        );
        expect(find.text('正在加载原有附件...'), findsOneWidget);

        // 即使强行调用 submit() 也必须 0 发包拦截！
        await tester.runAsync<void>(() async {
          final QuickAddCommitOutcome? blocked =
              await harness.quickAddCubit.submit();
          expect(blocked, isNull);
        });
        expect(harness.billModifyCallCount, equals(0));

        // 2. 放行首次失败响应 -> 验证失败提示与重试按钮呈现，且保存修改依然保持禁用锁止！
        await tester.runAsync<void>(() async {
          fetchGate.complete();
          await enterEditFuture;
        });
        await _pumpAndDrainIo(tester);

        expect(harness.quickAddCubit.state.attachmentLoadError, isNotNull);
        expect(
          harness.quickAddCubit.state.isCommitReady(
            hasAuthenticatedSession: true,
          ),
          isFalse,
        );
        final Finder retryBtn = find.byKey(
          const ValueKey<String>('quick_add_attachments_retry_btn'),
        );
        await tester.ensureVisible(retryBtn);
        await _pumpAndDrainIo(tester);
        expect(retryBtn, findsOneWidget);

        // 3. 点击「重试」成功拉回历史图片 (#51) + PDF (#52) -> 保存按钮解锁，渲染 76x76 圆角缩略图与 36x36 PDF 卡片！
        await tester.runAsync<void>(() async {
          await tester.tap(retryBtn);
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 300));
        });
        await _pumpAndDrainIo(tester);

        expect(harness.quickAddCubit.state.isLoadingAttachments, isFalse);
        expect(harness.quickAddCubit.state.attachmentLoadError, isNull);
        expect(
          harness.quickAddCubit.state.isCommitReady(
            hasAuthenticatedSession: true,
          ),
          isTrue,
        );

        final Finder existingThumb51 = find.byKey(
          const ValueKey<String>('quick_add_image_thumb_existing_51'),
        );
        final Finder existingPdf52 = find.byKey(
          const ValueKey<String>('quick_add_file_card_existing_52'),
        );
        await tester.ensureVisible(existingThumb51);
        await _pumpAndDrainIo(tester);

        expect(existingThumb51, findsOneWidget);
        expect(
          tester.getSize(existingThumb51),
          equals(const Size(76.0, 76.0)),
          reason: '图片附件必须渲染为 76x76pt Apple HIG 圆角缩略图',
        );
        expect(
          find.descendant(of: existingThumb51, matching: find.byType(Image)),
          findsOneWidget,
        );
        // 绝不再打印冗长的临时文件名文本行
        expect(
          find.textContaining('image_picker_CAF84482-1234-5678-ABCD'),
          findsNothing,
        );
        expect(existingPdf52, findsOneWidget);
        expect(find.text('PDF'), findsOneWidget);
        expect(find.text('256 KB'), findsOneWidget);

        // 4. 再新选入 1 张图片附件，验证新建/新增图片同样渲染 76x76 缩略图，点击缩略图弹出全屏可缩放翻页灯箱！
        harness.filePickerPort.queuedPickedFiles = <PickedAttachmentDescriptor>[
          PickedAttachmentDescriptor(
            fileName: 'camera_receipt_second_page.png',
            sizeBytes: 184320,
            bytes: base64Decode(_kValid1x1PngBase64),
            mimeType: 'image/png',
          ),
        ];
        await tester.runAsync<void>(() async {
          await harness.quickAddCubit.pickAndAddAttachments();
        });
        await _pumpAndDrainIo(tester);

        final Finder newThumb0 = find.byKey(
          const ValueKey<String>('quick_add_image_thumb_new_0'),
        );
        expect(newThumb0, findsOneWidget);
        expect(tester.getSize(newThumb0), equals(const Size(76.0, 76.0)));

        // 点击第一张缩略图唤起全屏可缩放翻页预览灯箱（避让 59pt 灵动岛）
        await tester.tap(existingThumb51);
        await _pumpAndDrainIo(tester);

        expect(
          find.byKey(const ValueKey<String>('quick_add_image_lightbox_dialog')),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('quick_add_lightbox_interactive_viewer_0'),
          ),
          findsOneWidget,
        );
        expect(find.text('1 / 2'), findsOneWidget);
        final double lightboxCloseTop = tester
            .getTopLeft(
              find.byKey(
                const ValueKey<String>('quick_add_lightbox_close_btn'),
              ),
            )
            .dy;
        expect(lightboxCloseTop, greaterThanOrEqualTo(59.0));

        // 翻页至第 2 张再关闭灯箱
        await tester.tap(
          find.byKey(const ValueKey<String>('quick_add_lightbox_next_btn')),
        );
        await _pumpAndDrainIo(tester);
        expect(find.text('2 / 2'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('quick_add_lightbox_close_btn')),
        );
        await _pumpAndDrainIo(tester);
        expect(
          find.byKey(const ValueKey<String>('quick_add_image_lightbox_dialog')),
          findsNothing,
        );

        // 点击右上角圆形 ✕ 角标移除刚新增的第 2 张图片，保存修改时原有 #51 与 #52 两个附件 100% 保留上传！
        await tester.tap(
          find.byKey(const ValueKey<String>('quick_add_remove_new_file_0')),
        );
        await _pumpAndDrainIo(tester);
        expect(newThumb0, findsNothing);

        await tester.runAsync<void>(() async {
          final QuickAddCommitOutcome? outcome =
              await harness.quickAddCubit.submit();
          expect(outcome, isNotNull);
        });
        expect(harness.billModifyCallCount, equals(1));
        expect(
          harness.lastModifiedRetainedFileCount,
          equals(2),
          reason: '保存修改时原有未移除的 2 个历史票据附件必须完整随 Multipart 回传保留',
        );

        // 5. 切换至 Locale('en') 校验本批次新增与调整的全部 UI 界面 100% 零汉字残留！
        await tester.runAsync<void>(() async {
          await harness.quickAddCubit.enterEditExisting(billToEdit);
        });
        await tester.pumpWidget(
          harness.buildSimulatedIphone18ProMaxStage(
            locale: const Locale('en'),
            shellKey: shellKey,
          ),
        );
        await _pumpAndDrainIo(tester);

        for (final String text in _collectRenderedTexts(tester)) {
          expect(
            _kCjkRegex.hasMatch(text),
            isFalse,
            reason: 'Locale(en) 编辑态记账台与缩略图区域发现汉字残留: "$text"',
          );
        }

        shellKey.currentState!.closeEditorSheet();
        await tester.runAsync<void>(() async {
          shellKey.currentState!.openBookSwitcherSheet();
          await Future<void>.delayed(const Duration(milliseconds: 120));
        });
        await _pumpAndDrainIo(tester);

        for (final String text in _collectRenderedTexts(tester)) {
          expect(
            _kCjkRegex.hasMatch(text),
            isFalse,
            reason: 'Locale(en) 分组·账本快切面板发现汉字残留: "$text"',
          );
        }

        expect(FortuneApp, isNotNull);
      },
    );
  });
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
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

const String _kP7bCertSha256 =
    '3083b59434de529af7d3cb746f3725762d7544064f4c26da147ac7580b0e24fe';

const String _kP7bCertPem = '''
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

const String _kP7bCertKeyPem = '''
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

final RegExp _kCjkRegex = RegExp(r'[\u4e00-\u9fff]');

/// 100+ 种代表性常用与冷门 ISO-4217 货币代码（100% 覆盖提示词要求的全部代码）。
const List<String> _kRepresentativeIsoCodes = <String>[
  'AED',
  'AFN',
  'ALL',
  'AMD',
  'ANG',
  'AOA',
  'ARS',
  'AUD',
  'AWG',
  'AZN',
  'BAM',
  'BBD',
  'BDT',
  'BGN',
  'BHD',
  'BIF',
  'BMD',
  'BND',
  'BOB',
  'BRL',
  'BSD',
  'BTN',
  'BWP',
  'BYN',
  'BZD',
  'CAD',
  'CDF',
  'CHF',
  'CLP',
  'CNH',
  'CNY',
  'COP',
  'CRC',
  'CUP',
  'CVE',
  'CZK',
  'DJF',
  'DKK',
  'DOP',
  'DZD',
  'EGP',
  'ERN',
  'ETB',
  'EUR',
  'FJD',
  'FKP',
  'GBP',
  'GEL',
  'GHS',
  'GIP',
  'GMD',
  'GNF',
  'GTQ',
  'GYD',
  'HKD',
  'HNL',
  'HTG',
  'HUF',
  'IDR',
  'ILS',
  'INR',
  'IQD',
  'IRR',
  'ISK',
  'JMD',
  'JOD',
  'JPY',
  'KES',
  'KGS',
  'KHR',
  'KMF',
  'KRW',
  'KWD',
  'KYD',
  'KZT',
  'LAK',
  'LBP',
  'LKR',
  'LRD',
  'LSL',
  'LYD',
  'MAD',
  'MDL',
  'MGA',
  'MKD',
  'MMK',
  'MNT',
  'MOP',
  'MRU',
  'MUR',
  'MVR',
  'MWK',
  'MXN',
  'MYR',
  'MZN',
  'NAD',
  'NGN',
  'NIO',
  'NOK',
  'NPR',
  'NZD',
  'OMR',
  'PAB',
  'PEN',
  'PGK',
  'PHP',
  'PKR',
  'PLN',
  'PYG',
  'QAR',
  'RON',
  'RSD',
  'RUB',
  'RWF',
  'SAR',
  'SBD',
  'SCR',
  'SDG',
  'SEK',
  'SGD',
  'SHP',
  'SLE',
  'SOS',
  'SRD',
  'STN',
  'SYP',
  'SZL',
  'THB',
  'TJS',
  'TMT',
  'TND',
  'TOP',
  'TRY',
  'TTD',
  'TWD',
  'TZS',
  'UAH',
  'UGX',
  'USD',
  'UYU',
  'UZS',
  'VES',
  'VND',
  'VUV',
  'WST',
  'XAF',
  'XAG',
  'XAU',
  'XCD',
  'XDR',
  'XOF',
  'XPF',
  'YER',
  'ZAR',
  'ZMW',
  'ZWG',
  'ZWL',
];

String _buildJwt(int userId) {
  final String h =
      base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'));
  final String p = base64Url.encode(
    utf8.encode('{"userId":$userId,"exp":1999999999}'),
  );
  return '$h.$p.sig';
}

Future<void> _pumpAndDrainIo(WidgetTester tester) async {
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 25)),
  );
  await tester.pump(const Duration(milliseconds: 220));
  await tester.pump();
}

/// 递归扫描当前挂载树内所有可见 `Text`、`RichText` 与 `TextField` 占位符，
/// 断言 `Locale('en')` 下 UI 框架文案汉字残留严格为 `0`（仅豁免语言切换器本身的 `'简体中文'` 选项）。
void _assertZeroCjkInEnglishTree(
  WidgetTester tester, {
  required String scene,
}) {
  final List<String> leaks = <String>[];

  void inspectString(String? raw, String kind) {
    if (raw == null) {
      return;
    }
    final String trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed == '简体中文') {
      return;
    }
    if (_kCjkRegex.hasMatch(trimmed)) {
      leaks.add('[$scene][$kind] "$trimmed"');
    }
  }

  for (final Widget w in tester.allWidgets) {
    if (w is Text) {
      inspectString(w.data ?? w.textSpan?.toPlainText(), 'Text');
    } else if (w is RichText) {
      inspectString(w.text.toPlainText(), 'RichText');
    } else if (w is TextField) {
      final InputDecoration? dec = w.decoration;
      if (dec != null) {
        inspectString(dec.hintText, 'TextField.hintText');
        inspectString(dec.labelText, 'TextField.labelText');
        inspectString(dec.helperText, 'TextField.helperText');
        inspectString(dec.errorText, 'TextField.errorText');
      }
    }
  }

  expect(
    leaks,
    isEmpty,
    reason: 'Locale(en) 下在场景 [$scene] 检出中文残留：\n${leaks.join('\n')}',
  );
}

class _StubEnAuthApiService extends AuthOnboardingApiService {
  _StubEnAuthApiService({
    required super.apiClientResolver,
    required super.tlsClientFactory,
    required super.activeSessionVault,
    required super.outboxStore,
    required super.activeScopeCubit,
  });

  @override
  Future<List<RoleDto>> fetchAllowRegisterRoles(ServerOriginKey origin) async {
    return const <RoleDto>[
      RoleDto(roleId: 2, roleName: 'Standard Member'),
    ];
  }
}

class _UiP7bEnglishFullAppHarness {
  _UiP7bEnglishFullAppHarness._({
    required this.server,
    required this.apiClient,
    required this.sessionVault,
    required this.outboxStore,
    required this.activeScopeCubit,
    required this.amountMaskCubit,
    required this.modalHostCubit,
    required this.coordinationCubit,
    required this.receiptOwnerCubit,
    required this.appLockController,
    required this.editorRegistry,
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
  final ActiveSessionVault sessionVault;
  final ServerRevocationOutboxStore outboxStore;
  final ActiveScopeCubit activeScopeCubit;
  final AmountMaskCubit amountMaskCubit;
  final BusinessModalHostCubit modalHostCubit;
  final BillStreamCoordinationCubit coordinationCubit;
  final ReceiptOwnerCubit receiptOwnerCubit;
  final AppLockController appLockController;
  final EditorControllerRegistry editorRegistry;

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

  bool _isDisposed = false;

  static Future<_UiP7bEnglishFullAppHarness> start() async {
    final SecurityContext tlsCtx = SecurityContext()
      ..useCertificateChainBytes(utf8.encode(_kP7bCertPem))
      ..usePrivateKeyBytes(utf8.encode(_kP7bCertKeyPem));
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
      sha256Fingerprint: _kP7bCertSha256,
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
      jwtToken: _buildJwt(10),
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
        username: 'alex_ledger',
        roleKey: 'admin',
        permissions: const <String>{'*:*:*'},
        groupId: 10,
        groupRole: GroupRole.owner,
        bookId: 201,
        baseCurrency: 'USD',
      )
      ..syncActiveScopeDisplayNames(
        groupName: 'Family Group',
        bookName: 'Household Ledger',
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
      receiptOwnerCubit: receiptOwnerCubit,
      coordinationCubit: coordinationCubit,
    );
    final GroupsBooksCubit groupsBooksCubit = GroupsBooksCubit(
      apiService: grpSvc,
      activeScopeCubit: activeScopeCubit,
      accountsLookupPort: accSvc,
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
      ringLogger: SanitizedRingLogger()
        ..info('network', 'TLS connection verified'),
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

    final List<Map<String, Object?>> currencyTemplateJson = <String>[
      ..._kRepresentativeIsoCodes,
      'CURRENCYIDR',
    ]
        .map(
          (String code) => <String, Object?>{'value': code, 'label': code},
        )
        .toList(growable: false);

    final List<Map<String, Object?>> englishCategories = <Map<String, Object?>>[
      <String, Object?>{
        'categoryId': 1,
        'bookId': 201,
        'categoryType': 1,
        'parentId': -1,
        'categoryName': 'Dining',
        'enable': true,
        'sort': 1,
        'children': <Map<String, Object?>>[
          <String, Object?>{
            'categoryId': 2,
            'bookId': 201,
            'categoryType': 1,
            'parentId': 1,
            'categoryName': 'Coffee & Tea',
            'enable': true,
            'sort': 1,
            'children': const <Object?>[],
          },
        ],
      },
      <String, Object?>{
        'categoryId': 10,
        'bookId': 201,
        'categoryType': 2,
        'parentId': -1,
        'categoryName': 'Salary',
        'enable': true,
        'sort': 2,
        'children': const <Object?>[],
      },
    ];

    final List<Map<String, Object?>> englishTags = <Map<String, Object?>>[
      <String, Object?>{
        'tagId': 101,
        'bookId': 201,
        'parentId': -1,
        'tagName': 'Work',
        'enable': true,
        'canExpense': true,
        'canIncome': true,
        'canTransfer': true,
        'children': const <Object?>[],
      },
    ];

    final List<Map<String, Object?>> englishAccounts = <Map<String, Object?>>[
      <String, Object?>{
        'accountId': 301,
        'groupId': 10,
        'accountName': 'Main Checking',
        'accountType': 1,
        'currencyCode': 'USD',
        'balance': '12500.00',
        'enable': true,
        'include': true,
        'canExpense': true,
        'canIncome': true,
        'canTransferOut': true,
        'canTransferIn': true,
      },
      <String, Object?>{
        'accountId': 302,
        'groupId': 10,
        'accountName': 'Travel Card',
        'accountType': 2,
        'currencyCode': 'AFN',
        'balance': '-340.00',
        'creditLimit': '5000.00',
        'enable': true,
        'include': true,
        'canExpense': true,
        'canIncome': true,
        'canTransferOut': true,
        'canTransferIn': true,
      },
    ];

    final List<Map<String, Object?>> englishPayees = <Map<String, Object?>>[
      <String, Object?>{
        'payeeId': 701,
        'bookId': 201,
        'payeeName': 'Blue Bottle Coffee',
        'enable': true,
        'canExpense': true,
        'canIncome': true,
      },
    ];

    final List<Map<String, Object?>> englishMembers = <Map<String, Object?>>[
      <String, Object?>{
        'memberId': 801,
        'bookId': 201,
        'memberName': 'Alex',
        'enable': true,
      },
    ];

    server.listen((HttpRequest req) async {
      await utf8.decoder.bind(req).join();
      void reply(Object? data) {
        req.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..headers.set(
            'date',
            HttpDate.format(DateTime.utc(2026, 12, 26, 8)),
          )
          ..write(
            jsonEncode(<String, Object?>{
              'code': 0,
              'msg': 'ok',
              'data': data,
            }),
          )
          ..close();
      }

      final String p = req.uri.path;
      final Map<String, String> q = req.uri.queryParameters;

      if (p.endsWith('/getCurrencyTemplate')) {
        reply(currencyTemplateJson);
        return;
      }
      if (p == '/fortune/currency/getList' || p.endsWith('/currency/list')) {
        reply(<Map<String, Object?>>[
          <String, Object?>{
            'currencyId': 1,
            'currencyName': 'USD',
            'rate': '1.0000',
            'remark': 'Base',
          },
          <String, Object?>{
            'currencyId': 2,
            'currencyName': 'AFN',
            'rate': '70.5000',
            'remark': 'FX',
          },
          <String, Object?>{
            'currencyId': 3,
            'currencyName': 'AWG',
            'rate': '1.7900',
            'remark': 'FX',
          },
        ]);
        return;
      }
      if (p.endsWith('/getBookTemplate')) {
        reply(<Map<String, Object?>>[
          <String, Object?>{'value': 1, 'label': 'Standard Household'},
        ]);
        return;
      }
      if (p == '/fortune/group/getList' || p.endsWith('/group/getEnableList')) {
        reply(<Map<String, Object?>>[
          <String, Object?>{
            'groupId': 10,
            'groupName': 'Family Group',
            'defaultCurrency': 'USD',
            'role': 'OWNER',
            'enable': true,
            'defaultBookId': 201,
            'defaultBookName': 'Household Ledger',
          },
        ]);
        return;
      }
      if (p.contains('/book/getPage') || p.contains('/book/getList')) {
        final List<Map<String, Object?>> books = <Map<String, Object?>>[
          <String, Object?>{
            'bookId': 201,
            'groupId': 10,
            'bookName': 'Household Ledger',
            'defaultCurrency': 'USD',
            'enable': true,
            'defaultExpenseAccountId': 301,
            'defaultExpenseAccountName': 'Main Checking',
          },
        ];
        if (p.endsWith('/getPage')) {
          reply(<String, Object?>{'rows': books, 'total': 1});
        } else {
          reply(books);
        }
        return;
      }
      if (p == '/fortune/category/getList') {
        reply(q['recycleBin'] == 'true' ? const <Object?>[] : englishCategories);
        return;
      }
      if (p == '/fortune/tag/getList') {
        reply(q['recycleBin'] == 'true' ? const <Object?>[] : englishTags);
        return;
      }
      if (p.startsWith('/fortune/account/') &&
          (p.endsWith('/getEnableAccountList') ||
              p.endsWith('/getEnableList'))) {
        reply(englishAccounts);
        return;
      }
      if (p == '/fortune/account/getPage') {
        reply(<String, Object?>{
          'rows': q['recycleBin'] == 'true' ? const <Object?>[] : englishAccounts,
          'total': q['recycleBin'] == 'true' ? 0 : englishAccounts.length,
        });
        return;
      }
      if (p.startsWith('/fortune/payee/') && p.endsWith('/getEnableList')) {
        reply(englishPayees);
        return;
      }
      if (p == '/fortune/payee/getPage') {
        reply(<String, Object?>{
          'rows': q['recycleBin'] == 'true' ? const <Object?>[] : englishPayees,
          'total': q['recycleBin'] == 'true' ? 0 : englishPayees.length,
        });
        return;
      }
      if (p.startsWith('/fortune/member/') && p.endsWith('/getEnableList')) {
        reply(englishMembers);
        return;
      }
      if (p == '/fortune/member/getPage') {
        reply(<String, Object?>{
          'rows': q['recycleBin'] == 'true' ? const <Object?>[] : englishMembers,
          'total': q['recycleBin'] == 'true' ? 0 : englishMembers.length,
        });
        return;
      }
      if (p == '/fortune/include/dashboard') {
        reply(<String, Object?>{
          'period': <String, Object?>{
            'income': '8600.00',
            'expense': '2150.00',
            'surplus': '6450.00',
          },
          'previous': <String, Object?>{
            'income': '8200.00',
            'expense': '1980.00',
            'surplus': '6220.00',
          },
          'ringIncomeRate': '4.88',
          'ringExpenseRate': '8.59',
          'totalAssets': '48500.00',
          'totalLiabilities': '340.00',
          'netAssets': '48160.00',
          'avgDailyExpense': '71.67',
          'maxSingleExpense': '420.00',
          'recentTrend': <Map<String, Object?>>[
            <String, Object?>{'name': '12-24', 'value': '45.00'},
            <String, Object?>{'name': '12-25', 'value': '82.00'},
          ],
        });
        return;
      }
      if (p == '/fortune/bill/getPage') {
        if (q['confirm'] == 'false' && q['pageSize'] == '1') {
          reply(const <String, Object?>{'total': 2, 'rows': <Object?>[]});
          return;
        }
        reply(<String, Object?>{
          'total': 1,
          'bookRevision': 5,
          'paginationMode': 'KEYSET',
          'rows': <Map<String, Object?>>[
            <String, Object?>{
              'billId': 901,
              'bookId': 201,
              'bookName': 'Household Ledger',
              'title': 'Morning Espresso',
              'tradeTime': '2026-12-25 09:15:00',
              'billType': 1,
              'amount': '6.50',
              'currencyCode': 'USD',
              'bookConvertedAmount': '6.50',
              'accountId': 301,
              'accountName': 'Main Checking',
              'payeeId': 701,
              'payeeName': 'Blue Bottle Coffee',
              'confirm': false,
              'include': true,
              'hasFile': false,
              'remark': 'Single origin pour-over',
              'categoryAmountPair': <Map<String, Object?>>[
                <String, Object?>{
                  'categoryId': 2,
                  'categoryName': 'Coffee & Tea',
                  'amount': '6.50',
                },
              ],
              'tagList': <Map<String, Object?>>[
                <String, Object?>{'tagId': 101, 'tagName': 'Work'},
              ],
              'memberList': <Map<String, Object?>>[
                <String, Object?>{'memberId': 801, 'memberName': 'Alex'},
              ],
              'extras': const <Object?>[],
            },
          ],
        });
        return;
      }
      if (p.contains('/finance/order/v2/') && p.endsWith('/summary')) {
        reply(<String, Object?>{
          'currencyCode': 'USD',
          'pendingEntryCount': 1,
          'reviewRequiredCount': 0,
          'orphanLegacyBillCount': 0,
          'receivableCount': 1,
          'payableCount': 0,
          'reimbursementCount': 1,
          'receivableAmount': '300.00',
          'payableAmount': '0.00',
          'reimbursementAmount': '450.00',
        });
        return;
      }
      if (p.contains('/finance/order/v2/') && p.endsWith('/orders')) {
        reply(<String, Object?>{
          'total': 1,
          'rows': <Map<String, Object?>>[
            <String, Object?>{
              'orderId': 501,
              'bookId': 201,
              'title': 'NYC Conference Claim',
              'type': 1,
              'status': 100,
              'counterpartyName': 'Acme Corp',
              'currencyCode': 'USD',
              'version': 1,
              'reconciliationStatus': 'READY',
              'settlementState': 'PARTIAL',
              'pendingEntryCount': 1,
              'overdue': false,
              'dueDate': '2027-01-15',
              'issuedAmount': '600.00',
              'settledAmount': '150.00',
              'pendingAmount': '450.00',
            },
          ],
        });
        return;
      }
      if (p.contains('/finance/order/v2/201/orders/501') &&
          !p.endsWith('/entries') &&
          !p.endsWith('/audit')) {
        reply(<String, Object?>{
          'orderId': 501,
          'bookId': 201,
          'title': 'NYC Conference Claim',
          'type': 1,
          'status': 100,
          'counterpartyName': 'Acme Corp',
          'currencyCode': 'USD',
          'version': 1,
          'reconciliationStatus': 'READY',
          'settlementState': 'PARTIAL',
          'pendingEntryCount': 1,
          'overdue': false,
          'canEdit': true,
          'canDelete': false,
          'canClose': true,
          'canReopen': false,
          'dueDate': '2027-01-15',
          'submitTime': '2026-12-20 10:00:00',
          'remark': 'Flight and hotel',
          'issuedAmount': '600.00',
          'settledAmount': '150.00',
          'pendingAmount': '450.00',
          'allowedEntryActions': const <String>['ADVANCE', 'REIMBURSE'],
        });
        return;
      }
      if (p.contains('/goods/keeper/') && p.endsWith('/statistics')) {
        reply(<String, Object?>{
          'allPrice': '2499.00',
          'allDailyPrice': '6.85',
          'activePrice': '2499.00',
          'activeDailyPrice': '6.85',
        });
        return;
      }
      if (p.contains('/goods/keeper') && p.endsWith('/getPage')) {
        reply(<String, Object?>{
          'total': 1,
          'rows': <Map<String, Object?>>[
            <String, Object?>{
              'goodsKeeperId': 601,
              'bookId': 201,
              'goodsName': 'MacBook Pro 14',
              'categoryId': 1,
              'categoryName': 'Dining',
              'price': '2499.00',
              'purchaseDate': '2026-01-10',
              'status': 1,
              'useByTimes': false,
              'usageNum': 0,
              'holdingTime': 350,
              'dailyAverageCost': '7.14',
            },
          ],
        });
        return;
      }
      if (p.contains('/recurring/bill') &&
          (p.endsWith('/getPage') || p.endsWith('/getRulePage'))) {
        reply(<String, Object?>{
          'total': 1,
          'rows': <Map<String, Object?>>[
            <String, Object?>{
              'ruleId': 701,
              'bookId': 201,
              'ruleName': 'Monthly Cloud Server',
              'cronExpression': '0 0 9 1 * ?',
              'enable': true,
              'recoveryStrategy': 2,
              'maxRecoveryCount': 3,
              'nextExecutionTime': '2027-01-01 09:00:00',
              'billRequestJson': jsonEncode(<String, Object?>{
                'bookId': 201,
                'title': 'Cloud Hosting',
                'billType': 1,
                'accountId': 301,
                'amount': '24.00',
                'confirm': true,
                'include': true,
                'categoryAmountPair': <Map<String, Object?>>[
                  <String, Object?>{'categoryId': 1, 'amount': '24.00'},
                ],
              }),
            },
          ],
        });
        return;
      }
      if (p == '/fortune/report/getBillStatistics') {
        reply(<String, Object?>{
          'income': '8600.00',
          'expense': '2150.00',
          'surplus': '6450.00',
        });
        return;
      }
      if (p == '/fortune/report/getExpenseCategory') {
        reply(const <Map<String, Object?>>[
          <String, Object?>{
            'name': 'Dining',
            'value': '1250.00',
            'percent': '58.14',
          },
          <String, Object?>{
            'name': 'Coffee & Tea',
            'value': '900.00',
            'percent': '41.86',
          },
        ]);
        return;
      }
      if (p.contains('/include/policy') || p.endsWith('/getIncludePolicy')) {
        reply(<String, Object?>{
          'excludeTransferFromExpense': true,
          'excludeLoanFromExpense': true,
          'includeUnconfirmed': false,
        });
        return;
      }
      if (p.contains('/loginInfo/list') || p.endsWith('/loginLogs')) {
        reply(<String, Object?>{
          'total': 1,
          'rows': <Map<String, Object?>>[
            <String, Object?>{
              'infoId': 11,
              'username': 'alex_ledger',
              'ipAddress': '127.0.0.1',
              'loginLocation': 'Local LAN',
              'browser': 'Flutter iOS',
              'os': 'iOS 18',
              'status': 0,
              'msg': '成功',
              'loginTime': '2026-12-26 08:00:00',
            },
          ],
        });
        return;
      }
      if (p.contains('/operationLog/list') || p.endsWith('/operLogs')) {
        reply(<String, Object?>{
          'total': 1,
          'rows': <Map<String, Object?>>[
            <String, Object?>{
              'operationId': 22,
              'username': 'alex_ledger',
              'requestModule': 'Ledger',
              'requestMethod': 'POST',
              'requestUrl': '/fortune/bill/add',
              'operatorIp': '127.0.0.1',
              'status': 0,
              'operationTime': '2026-12-26 08:05:00',
            },
          ],
        });
        return;
      }
      if (p.endsWith('/getPage') ||
          p.endsWith('/getListPage') ||
          p.endsWith('/page') ||
          p.endsWith('/entries') ||
          p.endsWith('/audit') ||
          p.endsWith('/reconciliation')) {
        reply(const <String, Object?>{'rows': <Object?>[], 'total': 0});
        return;
      }
      if (p.contains('/assetsLiabilities') || p.endsWith('/getNetAssets')) {
        reply(const <String, Object?>{
          'totalAssets': '12500.00',
          'totalLiabilities': '340.00',
          'netAssets': '12160.00',
        });
        return;
      }
      if (p.contains('/loanOverview')) {
        reply(const <String, Object?>{
          'receivableCount': 1,
          'payableCount': 0,
          'totalReceivable': '300.00',
          'totalPayable': '0.00',
        });
        return;
      }
      reply(const <Object?>[]);
    });

    return _UiP7bEnglishFullAppHarness._(
      server: server,
      apiClient: apiClient,
      sessionVault: sessionVault,
      outboxStore: outbox,
      activeScopeCubit: activeScopeCubit,
      amountMaskCubit: amountMaskCubit,
      modalHostCubit: modalHostCubit,
      coordinationCubit: coordinationCubit,
      receiptOwnerCubit: receiptOwnerCubit,
      appLockController: appLockController,
      editorRegistry: editorRegistry,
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
  }

  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    editorRegistry.dispose();
    await appPreferencesCubit.close();
    await diagnosticsLogsCubit.close();
    await statsInsightsCubit.close();
    await billImportExportCubit.close();
    await currenciesCubit.close();
    await dictionariesCubit.close();
    await recurringBillsCubit.close();
    await goodsKeeperCubit.close();
    await financeOrdersCubit.close();
    await accountsCubit.close();
    await groupsBooksCubit.close();
    await quickAddCubit.close();
    await billsStreamCubit.close();
    await dashboardCubit.close();
    await appLockController.close();
    await receiptOwnerCubit.close();
    await coordinationCubit.close();
    await modalHostCubit.close();
    await amountMaskCubit.close();
    await activeScopeCubit.close();
    await sessionVault.dispose();
    apiClient.close(force: true);
    await server.close(force: true);
  }
}

Widget _buildP7bShellHost({
  required _UiP7bEnglishFullAppHarness harness,
  required Locale locale,
}) {
  return MultiBlocProvider(
    providers: <BlocProvider<dynamic>>[
      BlocProvider<ActiveScopeCubit>.value(value: harness.activeScopeCubit),
      BlocProvider<AmountMaskCubit>.value(value: harness.amountMaskCubit),
      BlocProvider<BusinessModalHostCubit>.value(value: harness.modalHostCubit),
      BlocProvider<BillStreamCoordinationCubit>.value(
        value: harness.coordinationCubit,
      ),
      BlocProvider<ReceiptOwnerCubit>.value(value: harness.receiptOwnerCubit),
      BlocProvider<AppLockController>.value(value: harness.appLockController),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      theme: buildFortuneThemeData(brightness: Brightness.light),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: AdaptivePostureShell(
        editorRegistry: harness.editorRegistry,
        appPreferencesCubit: harness.appPreferencesCubit,
        dashboardCubit: harness.dashboardCubit,
        billsStreamCubit: harness.billsStreamCubit,
        quickAddCubit: harness.quickAddCubit,
        groupsBooksCubit: harness.groupsBooksCubit,
        accountsCubit: harness.accountsCubit,
        financeOrdersCubit: harness.financeOrdersCubit,
        goodsKeeperCubit: harness.goodsKeeperCubit,
        recurringBillsCubit: harness.recurringBillsCubit,
        dictionariesCubit: harness.dictionariesCubit,
        currenciesCubit: harness.currenciesCubit,
        billImportExportCubit: harness.billImportExportCubit,
        statsInsightsCubit: harness.statsInsightsCubit,
        diagnosticsLogsCubit: harness.diagnosticsLogsCubit,
      ),
    ),
  );
}

Widget _buildIsolatedEnglishStage({
  required ActiveScopeCubit scopeCubit,
  required AmountMaskCubit maskCubit,
  required Widget child,
  Locale locale = const Locale('en'),
}) {
  return MultiBlocProvider(
    providers: <BlocProvider<dynamic>>[
      BlocProvider<ActiveScopeCubit>.value(value: scopeCubit),
      BlocProvider<AmountMaskCubit>.value(value: maskCubit),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      theme: buildFortuneThemeData(brightness: Brightness.light),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  group('UI-P7B Gate #31: 180+ CLDR 全币种中英字典、全仓 5 层 100% 英文国际化覆盖与 v2.0.0 版本封版门禁', () {
    HttpOverrides? savedHttpOverrides;
    setUp(() {
      savedHttpOverrides = HttpOverrides.current;
      HttpOverrides.global = null;
    });
    tearDown(() {
      HttpOverrides.global = savedHttpOverrides;
    });

    test(
      '1. 全球 180+ ISO-4217 CLDR 双语权威字典：150+ 代表性常用与冷门货币及脏前缀 CURRENCYIDR 中英精准映射、三向检索与 wireCode 100% 无损保真',
      () {
        expect(
          _kRepresentativeIsoCodes.length,
          greaterThanOrEqualTo(150),
        );

        for (final String iso in _kRepresentativeIsoCodes) {
          final String zhLabel = FbCurrencyDisplayHelper.formatDisplayLabel(
            rawCode: iso,
            );
          final String enLabel = FbCurrencyDisplayHelper.formatDisplayLabel(
            rawCode: iso,
            languageCode: 'en',
          );

          // zh 下必须输出 `<ISO> · <中文名>`，杜绝裸三位英文字母
          expect(
            zhLabel.startsWith('$iso · '),
            isTrue,
            reason: '币种 $iso 在 zh 下必须输出 "$iso · 中文名"，实测="$zhLabel"',
          );
          expect(
            _kCjkRegex.hasMatch(zhLabel),
            isTrue,
            reason: '币种 $iso 在 zh 下必须包含简体中文名称，实测="$zhLabel"',
          );

          // en 下必须输出 `<ISO> · <English Name>`，且 0 汉字残留
          expect(
            enLabel.startsWith('$iso · '),
            isTrue,
            reason: '币种 $iso 在 en 下必须输出 "$iso · English Name"，实测="$enLabel"',
          );
          expect(
            _kCjkRegex.hasMatch(enLabel),
            isFalse,
            reason: '币种 $iso 在 en 下不得残留任何汉字，实测="$enLabel"',
          );
          final String enNamePart = enLabel.substring('$iso · '.length).trim();
          expect(
            enNamePart.length,
            greaterThan(3),
            reason: '币种 $iso 在 en 下必须具备完整英文货币名而非裸代码，实测="$enLabel"',
          );

          // 搜索索引同时包含 ISO 码、中文名与英文名
          final List<String> keywords =
              FbCurrencyDisplayHelper.buildSearchKeywords(rawCode: iso);
          expect(keywords, contains(iso));
          expect(
            keywords.any(_kCjkRegex.hasMatch),
            isTrue,
            reason: '币种 $iso 搜索关键字必须包含中文名',
          );
          expect(
            keywords.any(
              (String k) => k != iso && !_kCjkRegex.hasMatch(k),
            ),
            isTrue,
            reason: '币种 $iso 搜索关键字必须包含英文名',
          );
        }

        // 脏前缀 CURRENCYIDR 展示还原但 wireCode 原样保持不变
        const String dirtyWire = 'CURRENCYIDR';
        expect(
          FbCurrencyDisplayHelper.formatDisplayLabel(
            rawWireCode: dirtyWire,
          ),
          equals('IDR · 印尼盾'),
        );
        expect(
          FbCurrencyDisplayHelper.formatDisplayLabel(
            rawWireCode: dirtyWire,
            languageCode: 'en',
          ),
          equals('IDR · Indonesian Rupiah'),
        );
        final String preservedWire =
            FbCurrencyDisplayHelper.resolveSmartDefaultWireCode(
          availableWireCodes: const <String>['AED', dirtyWire],
          activeGroupDefaultCurrency: 'IDR',
        );
        expect(
          preservedWire,
          equals('CURRENCYIDR'),
          reason: '回传服务端 DTO 的 wireCode 必须 100% 保持原始脏编码无损',
        );
      },
    );

    testWidgets(
      '2A. 未登录引导、自签证书弹窗、登录/注册与个人资料注销预检在 Locale(en) + 390x844 @ 3.0x 下 0 汉字残留且 0 溢出',
      (WidgetTester tester) async {
        tester.view.devicePixelRatio = 3.0;
        tester.view.physicalSize = const Size(1170.0, 2532.0);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final List<String> overflowErrors = <String>[];
        final void Function(FlutterErrorDetails)? prevOnError =
            FlutterError.onError;
        FlutterError.onError = (FlutterErrorDetails details) {
          final String msg = details.exceptionAsString();
          if (msg.contains('RenderFlex overflowed')) {
            overflowErrors.add(msg);
          }
          prevOnError?.call(details);
        };
        addTearDown(() => FlutterError.onError = prevOnError);

        final InMemorySecureVault vault = InMemorySecureVault();
        final TrustedCertFingerprintStore pinStore =
            TrustedCertFingerprintStore(secureVault: vault);
        final TrustedServerClockTracker clockTracker =
            TrustedServerClockTracker(monotonicMillisProvider: () => 1000);
        final TofuTlsHttpClientFactory tlsFactory = TofuTlsHttpClientFactory(
          pinStore: pinStore,
          dnsLookup: (String host) async => <InternetAddress>[
            InternetAddress.loopbackIPv4,
          ],
        );
        final ActiveSessionVault sessionVault =
            ActiveSessionVault(secureVault: vault);
        final ServerRevocationOutboxStore outboxStore =
            ServerRevocationOutboxStore(
          secureVault: vault,
          tlsClientFactory: tlsFactory,
          clockTracker: clockTracker,
        );
        final ActiveScopeCubit authScope = ActiveScopeCubit();
        final AmountMaskCubit maskCubit = AmountMaskCubit();

        final AuthOnboardingCubit authCubit = AuthOnboardingCubit(
          apiService: _StubEnAuthApiService(
            apiClientResolver: (ServerOriginKey origin) => FortuneApiClient(
              origin: origin,
              tlsClientFactory: tlsFactory,
              activeSessionVault: sessionVault,
              outboxStore: outboxStore,
              clockTracker: clockTracker,
              scopeReader: authScope,
            ),
            tlsClientFactory: tlsFactory,
            activeSessionVault: sessionVault,
            outboxStore: outboxStore,
            activeScopeCubit: authScope,
          ),
          historyStore: ServerHistoryStore(
            preferencesDriver: InMemoryLegacyPreferencesDriver(),
          ),
          pinStore: pinStore,
          outboxStore: outboxStore,
          activeScopeCubit: authScope,
        );
        final UserProfileCubit profileCubit = UserProfileCubit(
          profilePort: SysProfileApiService(
            apiClientProvider: () => null,
            activeScopeCubit: authScope,
            activeSessionVault: sessionVault,
            outboxStore: outboxStore,
          ),
          activeScopeCubit: authScope,
        );
        addTearDown(() async {
          await profileCubit.close();
          await authCubit.close();
          await maskCubit.close();
          await authScope.close();
          await sessionVault.dispose();
        });

        // ① Server connection step
        await tester.pumpWidget(
          _buildIsolatedEnglishStage(
            scopeCubit: authScope,
            maskCubit: maskCubit,
            child: AuthOnboardingScreen(cubit: authCubit),
          ),
        );
        await tester.pumpAndSettle();
        _assertZeroCjkInEnglishTree(tester, scene: 'AuthOnboarding.ServerConnect');

        // ② Login step
        final ServerOriginKey origin = ServerOriginKey.fromValidatedUri(
          Uri.parse('https://ledger.example.com:8443'),
        );
        authCubit.emit(
          authCubit.state.copyWith(
            viewStep: AuthOnboardingViewStep.login,
            connectedOrigin: origin,
            stage1Report: Stage1FourStepProbeReport(
              resolvedOrigin: origin,
              apiVersion: '1.8.2',
              config: ServerBootstrapConfigDto(
                isCaptchaOn: true,
                registerEnabled: true,
                passwordRsaTransportSupported: true,
              ),
              icpRecordText: '',
              rsaPublicKeyBase64: 'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8A',
            ),
          ),
        );
        await tester.pumpAndSettle();
        _assertZeroCjkInEnglishTree(tester, scene: 'AuthOnboarding.Login');

        // ③ Register step
        authCubit.emit(
          authCubit.state.copyWith(
            viewStep: AuthOnboardingViewStep.register,
            allowRegisterRoles: const <RoleDto>[
              RoleDto(roleId: 2, roleName: 'Standard Member'),
            ],
          ),
        );
        await tester.pumpAndSettle();
        _assertZeroCjkInEnglishTree(tester, scene: 'AuthOnboarding.Register');

        // ④ User Profile & Self-Delete Preflight
        await tester.pumpWidget(
          _buildIsolatedEnglishStage(
            scopeCubit: authScope,
            maskCubit: maskCubit,
            child: UserProfileDangerView(cubit: profileCubit),
          ),
        );
        await tester.pumpAndSettle();
        _assertZeroCjkInEnglishTree(tester, scene: 'UserProfileDangerView');

        expect(
          overflowErrors,
          isEmpty,
          reason: '390x844 @ 3.0x 英文引导登录注册与个人资料页必须 0 溢出',
        );
      },
    );

    testWidgets(
      '2B. 全应用 13 业务模块真实挂载巡检 (Locale(en) + 390x844 @ 3.0x)：四大主舞台、极速记账台(更多选项+选择器)、Settings & Books 抽屉、账单详情 Sheet、13 维筛选抽屉与全部二级子页 0 汉字残留、0 溢出及 zh 往返恢复',
      (WidgetTester tester) async {
        tester.view.devicePixelRatio = 3.0;
        tester.view.physicalSize = const Size(1170.0, 2532.0);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final List<String> overflowErrors = <String>[];
        final void Function(FlutterErrorDetails)? prevOnError =
            FlutterError.onError;
        FlutterError.onError = (FlutterErrorDetails details) {
          final String msg = details.exceptionAsString();
          if (msg.contains('RenderFlex overflowed')) {
            overflowErrors.add(msg);
          }
          prevOnError?.call(details);
        };
        addTearDown(() => FlutterError.onError = prevOnError);

        final _UiP7bEnglishFullAppHarness harness =
            (await tester.runAsync(_UiP7bEnglishFullAppHarness.start))!;

        await tester.runAsync(() async {
          await harness.dashboardCubit.initializeAndRefresh();
          await harness.billsStreamCubit.initializeForCurrentBook();
          await harness.accountsCubit.loadAccountsForCurrentGroup();
          await harness.dictionariesCubit.loadAllForActiveBook();
          await harness.currenciesCubit.loadRates();
          await harness.groupsBooksCubit.initialize();
          await harness.financeOrdersCubit.loadWorkbench();
          await harness.goodsKeeperCubit.loadWorkspace();
          await harness.recurringBillsCubit.loadWorkspace();
          await harness.statsInsightsCubit.initializeAndRefresh();
          await harness.diagnosticsLogsCubit.initializeAuthorizedTabs();
          await harness.quickAddCubit.enterCleanCreate();
        });

        await tester.pumpWidget(
          _buildP7bShellHost(
            harness: harness,
            locale: const Locale('en'),
          ),
        );
        await _pumpAndDrainIo(tester);
        expect(tester.takeException(), isNull);

        final AdaptivePostureShellState shellState =
            tester.state<AdaptivePostureShellState>(
          find.byType(AdaptivePostureShell),
        );

        // ── 1) 四大一级主舞台 + 核心抽屉/Sheet 深度扫描 ──
        // Tab 0: Overview
        _assertZeroCjkInEnglishTree(tester, scene: 'MainTab0.Overview');

        // Settings & Books 抽屉 + Sign Out 二次确认
        final Finder settingsHubBtn = find.byKey(
          const ValueKey<String>('shell_top_settings_hub_btn'),
        );
        if (settingsHubBtn.evaluate().isNotEmpty) {
          await tester.tap(settingsHubBtn);
          await _pumpAndDrainIo(tester);
          _assertZeroCjkInEnglishTree(tester, scene: 'SettingsAndBooksDrawer');

          final Finder signOutBtn = find.byKey(
            const ValueKey<String>('settings_hub_logout_btn'),
          );
          if (signOutBtn.evaluate().isNotEmpty) {
            await tester.ensureVisible(signOutBtn);
            await tester.tap(signOutBtn);
            await _pumpAndDrainIo(tester);
            _assertZeroCjkInEnglishTree(
              tester,
              scene: 'SettingsAndBooksDrawer.SignOutConfirm',
            );
          }
          Navigator.of(shellState.context).pop();
          await _pumpAndDrainIo(tester);
        }

        // Tab 1: Ledger + 13 维筛选抽屉 + 账单详情 Sheet
        await tester.tap(
          find.byKey(const ValueKey<String>('primary_nav_slot_1')),
        );
        await _pumpAndDrainIo(tester);
        _assertZeroCjkInEnglishTree(tester, scene: 'MainTab1.LedgerStream');

        // 打开 13 维筛选抽屉
        harness.billsStreamCubit.toggleFilterPanelExpanded();
        await _pumpAndDrainIo(tester);
        _assertZeroCjkInEnglishTree(
          tester,
          scene: 'MainTab1.13DimFilterDrawer',
        );
        harness.billsStreamCubit.toggleFilterPanelExpanded();
        await _pumpAndDrainIo(tester);

        // 打开账单详情 Sheet（四层卡片/操作钮/开关/删除确认）
        harness.billsStreamCubit.focusBillById(901);
        await _pumpAndDrainIo(tester);
        _assertZeroCjkInEnglishTree(tester, scene: 'MainTab1.BillDetailSheet');
        harness.billsStreamCubit.closeFocusedBillDetailSheet();
        await _pumpAndDrainIo(tester);

        // Tab 2: Assets + 新建账户 Sheet
        await tester.tap(
          find.byKey(const ValueKey<String>('primary_nav_slot_2')),
        );
        await _pumpAndDrainIo(tester);
        _assertZeroCjkInEnglishTree(tester, scene: 'MainTab2.Assets');
        harness.accountsCubit.openCreateAccountForm();
        await _pumpAndDrainIo(tester);
        _assertZeroCjkInEnglishTree(
          tester,
          scene: 'MainTab2.CreateAccountSheet',
        );
        harness.accountsCubit.closeAccountForm();
        await _pumpAndDrainIo(tester);

        // Tab 3: Insights（构成排行 + 9 卡布局编辑 + 日历热力图 + 净值与借贷 + 统计口径说明弹窗）
        await tester.tap(
          find.byKey(const ValueKey<String>('primary_nav_slot_3')),
        );
        await _pumpAndDrainIo(tester);
        _assertZeroCjkInEnglishTree(tester, scene: 'MainTab3.InsightsBreakdown');

        harness.statsInsightsCubit.toggleLayoutEditing();
        await _pumpAndDrainIo(tester);
        _assertZeroCjkInEnglishTree(
          tester,
          scene: 'MainTab3.Insights9CardLayoutDrawer',
        );
        harness.statsInsightsCubit.toggleLayoutEditing();
        await _pumpAndDrainIo(tester);

        harness.statsInsightsCubit.switchSubViewTab(
          InsightsSubViewTab.calendarAndHeatmap,
        );
        await _pumpAndDrainIo(tester);
        _assertZeroCjkInEnglishTree(
          tester,
          scene: 'MainTab3.CalendarAnd365Heatmap',
        );

        harness.statsInsightsCubit.switchSubViewTab(
          InsightsSubViewTab.deepReports,
        );
        await _pumpAndDrainIo(tester);
        _assertZeroCjkInEnglishTree(
          tester,
          scene: 'MainTab3.NetWorthAndLoans',
        );

        await tester.runAsync(harness.statsInsightsCubit.openIncludePolicyModal);
        await _pumpAndDrainIo(tester);
        expect(find.byType(IncludePolicyModal), findsOneWidget);
        _assertZeroCjkInEnglishTree(
          tester,
          scene: 'MainTab3.IncludePolicyModal',
        );
        harness.modalHostCubit.closeModal();
        await _pumpAndDrainIo(tester);

        // ── 2) 极速记账台（含更多选项展开与分类/账户选择器） ──
        shellState.openEditorSheet();
        await _pumpAndDrainIo(tester);
        _assertZeroCjkInEnglishTree(tester, scene: 'QuickAddStudio.Base');

        final Finder moreOptionsToggle = find.byKey(
          const ValueKey<String>('quick_add_more_options_toggle'),
        );
        if (moreOptionsToggle.evaluate().isNotEmpty) {
          await tester.ensureVisible(moreOptionsToggle);
          await tester.tap(moreOptionsToggle);
          await _pumpAndDrainIo(tester);
          _assertZeroCjkInEnglishTree(
            tester,
            scene: 'QuickAddStudio.MoreOptionsExpanded',
          );
        }

        final Finder catRow = find.byKey(
          const ValueKey<String>('quick_add_category_picker_row'),
        );
        if (catRow.evaluate().isNotEmpty) {
          await tester.ensureVisible(catRow);
          await tester.tap(catRow);
          await _pumpAndDrainIo(tester);
          _assertZeroCjkInEnglishTree(
            tester,
            scene: 'QuickAddStudio.CategoryHierarchicalPicker',
          );
          Navigator.of(shellState.context).pop();
          await _pumpAndDrainIo(tester);
        }
        shellState.closeEditorSheet();
        await _pumpAndDrainIo(tester);

        // ── 3) 全部核心二级子页逐一挂载与内部 Sheet/Modal 深度扫描 ──
        final List<ShellSecondarySubView> subViewsToInspect =
            <ShellSecondarySubView>[
          ShellSecondarySubView.billImportExportCenter,
          ShellSecondarySubView.financeOrdersCenter,
          ShellSecondarySubView.goodsKeeperCenter,
          ShellSecondarySubView.recurringBillsCenter,
          ShellSecondarySubView.currenciesCenter,
          ShellSecondarySubView.groupsBooksGovernance,
          ShellSecondarySubView.dictionariesGovernance,
          ShellSecondarySubView.globalPreferencesCenter,
          ShellSecondarySubView.diagnosticsAuditCenter,
        ];

        for (final ShellSecondarySubView subView in subViewsToInspect) {
          shellState.showSecondarySubView(subView);
          await _pumpAndDrainIo(tester);
          expect(tester.takeException(), isNull);
          _assertZeroCjkInEnglishTree(
            tester,
            scene: 'SecondarySubView.${subView.name}',
          );

          // 针对重点复杂二级模块打开内部二级表单/详情/核对台/日志弹窗深度扫描
          if (subView == ShellSecondarySubView.financeOrdersCenter) {
            await tester.runAsync(
              () => harness.financeOrdersCubit.selectOrder(501),
            );
            await _pumpAndDrainIo(tester);
            _assertZeroCjkInEnglishTree(
              tester,
              scene: 'FinanceOrders.Detail10MetricsAndActions',
            );

            await tester.runAsync(
              () => harness.financeOrdersCubit.loadSelectedOrderAuditLogs(),
            );
            await _pumpAndDrainIo(tester);
            _assertZeroCjkInEnglishTree(
              tester,
              scene: 'FinanceOrders.AuditHistory',
            );
            // audit logs loaded in detail
            await _pumpAndDrainIo(tester);

            await tester.runAsync(
              () => harness.financeOrdersCubit.openReconciliationWorkbench(),
            );
            await _pumpAndDrainIo(tester);
            _assertZeroCjkInEnglishTree(
              tester,
              scene: 'FinanceOrders.ReconciliationDesk',
            );
            harness.financeOrdersCubit.closeReconciliationWorkbench();
            await _pumpAndDrainIo(tester);

            harness.financeOrdersCubit.openCreateOrderSheet();
            await _pumpAndDrainIo(tester);
            _assertZeroCjkInEnglishTree(
              tester,
              scene: 'FinanceOrders.CreateOrderSheet',
            );
            harness.financeOrdersCubit.closeOrderFormSheet();
            await _pumpAndDrainIo(tester);
          } else if (subView == ShellSecondarySubView.goodsKeeperCenter) {
            harness.goodsKeeperCubit.openCreateForm();
            await _pumpAndDrainIo(tester);
            _assertZeroCjkInEnglishTree(
              tester,
              scene: 'GoodsKeeper.AddEditSheet',
            );
            harness.goodsKeeperCubit.closeForm();
            await _pumpAndDrainIo(tester);
          } else if (subView == ShellSecondarySubView.recurringBillsCenter) {
            harness.recurringBillsCubit.openCreateRuleWizard();
            await _pumpAndDrainIo(tester);
            _assertZeroCjkInEnglishTree(
              tester,
              scene: 'RecurringBills.ScheduleWizard',
            );
            harness.recurringBillsCubit.closeWizard();
            await _pumpAndDrainIo(tester);

            if (harness.recurringBillsCubit.state.rules.isNotEmpty) {
              await tester.runAsync(
                () => harness.recurringBillsCubit.openLogsForRule(
                  harness.recurringBillsCubit.state.rules.first,
                ),
              );
              await _pumpAndDrainIo(tester);
              _assertZeroCjkInEnglishTree(
                tester,
                scene: 'RecurringBills.ExecutionLogs',
              );
              harness.recurringBillsCubit.closeLogsPanel();
              await _pumpAndDrainIo(tester);
            }
          } else if (subView == ShellSecondarySubView.globalPreferencesCenter) {
            // 断言语言切换器保留 '简体中文' 原文且关于区展示 v2.0.0
            expect(find.text('简体中文'), findsOneWidget);
            expect(find.text('English'), findsOneWidget);
            expect(
              find.textContaining('FortuneBoot v2.0.3'),
              findsOneWidget,
            );
          } else if (subView == ShellSecondarySubView.diagnosticsAuditCenter) {
            if (harness.diagnosticsLogsCubit.state.loginLogs.isNotEmpty) {
              harness.diagnosticsLogsCubit.openLoginLogDetail(
                harness.diagnosticsLogsCubit.state.loginLogs.first,
              );
              await _pumpAndDrainIo(tester);
              expect(find.byType(AuditLogDetailModal), findsOneWidget);
              _assertZeroCjkInEnglishTree(
                tester,
                scene: 'DiagnosticsAudit.LogDetailModal',
              );
              harness.modalHostCubit.closeModal();
              await _pumpAndDrainIo(tester);
            }
            await tester.runAsync(
              () => harness.diagnosticsLogsCubit.selectTab(
                DiagnosticsCenterTab.operationLogs,
              ),
            );
            await _pumpAndDrainIo(tester);
            _assertZeroCjkInEnglishTree(
              tester,
              scene: 'DiagnosticsAudit.OperationLogsTab',
            );
            await tester.runAsync(
              () => harness.diagnosticsLogsCubit.selectTab(
                DiagnosticsCenterTab.localSanitizedLogs,
              ),
            );
            await _pumpAndDrainIo(tester);
            _assertZeroCjkInEnglishTree(
              tester,
              scene: 'DiagnosticsAudit.LocalSanitizedLogsTab',
            );
          }

          // 退出当前二级子页（含内部详情态逐级出栈）回到一级主舞台
          while (shellState.activeSubView != ShellSecondarySubView.none) {
            if (!shellState.handleSystemBack()) {
              break;
            }
          }
          await _pumpAndDrainIo(tester);
        }

        expect(
          overflowErrors,
          isEmpty,
          reason: '390x844 @ 3.0x 英文态全仓 13 模块巡检必须 0 RenderFlex 溢出',
        );

        // ── 4) 切回 Locale('zh', 'CN') 往返一致性验证 ──
        await tester.pumpWidget(
          _buildP7bShellHost(
            harness: harness,
            locale: const Locale('zh', 'CN'),
          ),
        );
        await _pumpAndDrainIo(tester);
        expect(find.text('总览'), findsWidgets);
        expect(find.text('流水'), findsWidgets);
        expect(find.text('资产'), findsWidgets);
        expect(find.text('洞察'), findsWidgets);

        shellState.showSecondarySubView(
          ShellSecondarySubView.globalPreferencesCenter,
        );
        await _pumpAndDrainIo(tester);
        expect(
          find.text('好记（FortuneBoot）v2.0.3 开源自托管记账客户端'),
          findsOneWidget,
        );

        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(harness.dispose);
        await tester.pump(const Duration(seconds: 16));
      },
    );

    test(
      '3. 客户端版本统一 v2.0.0、服务端 API 1.8.2 兼容契约与 fortune.v3.* 存储键零篡改、五层单向依赖及零 // ignore: 终检',
      () {
        // 3a~3c. 客户端运行时版本常量 (2.x.y)、pubspec.yaml 与 ohos/AppScope/app.json5 三端严格对齐
        expect(
          RegExp(r'^2\.\d+\.\d+$').hasMatch(AppReleaseVersion.defaultName),
          isTrue,
          reason: 'AppReleaseVersion.defaultName 必须保持 2.x.y 语义版本，实测=${AppReleaseVersion.defaultName}',
        );
        expect(AppReleaseVersion.name, equals(AppReleaseVersion.defaultName));

        final String pubspecContent = File('pubspec.yaml').readAsStringSync();
        final RegExpMatch? versionMatch = RegExp(
          r'^version:\s*([^\s#]+)',
          multiLine: true,
        ).firstMatch(pubspecContent);
        expect(versionMatch, isNotNull);
        expect(
          versionMatch!.group(1)!.startsWith('${AppReleaseVersion.defaultName}+'),
          isTrue,
          reason:
              'pubspec.yaml version 字段必须与 AppReleaseVersion.defaultName (${AppReleaseVersion.defaultName}+<build>) 对齐，实测=${versionMatch.group(1)}',
        );

        final String ohosAppJson =
            File('ohos/AppScope/app.json5').readAsStringSync();
        expect(
          RegExp(
            '"versionName"\\s*:\\s*"${RegExp.escape(AppReleaseVersion.defaultName)}"',
          ).hasMatch(ohosAppJson),
          isTrue,
          reason:
              'ohos/AppScope/app.json5 versionName 必须与 ${AppReleaseVersion.defaultName} 对齐',
        );

        // 3d. 服务端 API 1.8.2 / >= 1.8.1 兼容契约、fortune.v3.* 存储键与历史冻结清单未被篡改
        final String freezeManifest = File(
          'docs/freeze/M0_CLIENT_HOST_FREEZE_MANIFEST.md',
        ).readAsStringSync();
        expect(freezeManifest.contains('1.6.1+2026101816'), isTrue);

        final List<File> storageFiles = Directory('lib/core/storage')
            .listSync(recursive: true)
            .whereType<File>()
            .where((File f) => f.path.endsWith('.dart'))
            .toList(growable: false);
        expect(
          storageFiles.any(
            (File f) => f.readAsStringSync().contains('fortune.v3.'),
          ),
          isTrue,
          reason: 'fortune.v3.* 本地存储命名空间严禁重命名',
        );

        final List<File> authAndNetFiles = <File>[
          ...Directory('lib/core/network')
              .listSync(recursive: true)
              .whereType<File>(),
          ...Directory('lib/features/auth_onboarding')
              .listSync(recursive: true)
              .whereType<File>(),
        ].where((File f) => f.path.endsWith('.dart')).toList(growable: false);
        expect(
          authAndNetFiles.any(
            (File f) {
              final String c = f.readAsStringSync();
              return c.contains('1.8.1') || c.contains('1.8.2');
            },
          ),
          isTrue,
          reason: '服务端 API 版本握手兼容阈值（>= 1.8.1 / 1.8.2）严禁被客户端版本号误改',
        );

        // 3e. L3 (lib/domain_shared/) 零 L4A/Flutter 导入 & 全仓 lib/ + test/ 零 // ignore:
        for (final File f in Directory('lib/domain_shared')
            .listSync(recursive: true)
            .whereType<File>()
            .where((File f) => f.path.endsWith('.dart'))) {
          final String content = f.readAsStringSync();
          expect(content.contains('/l10n/'), isFalse, reason: f.path);
          expect(content.contains('/design_system/'), isFalse, reason: f.path);
          expect(content.contains('package:flutter/'), isFalse, reason: f.path);
        }

        final RegExp realLintIgnore = RegExp(r'//\s*ignore:\s*[a-z0-9_]+');
        for (final String rootDir in const <String>['lib', 'test']) {
          for (final File f in Directory(rootDir)
              .listSync(recursive: true)
              .whereType<File>()
              .where((File f) => f.path.endsWith('.dart'))) {
            final List<String> lines = f.readAsLinesSync();
            for (int i = 0; i < lines.length; i++) {
              final String ln = lines[i];
              expect(
                realLintIgnore.hasMatch(ln),
                isFalse,
                reason: '严禁引入 lint ignore 注释 (${f.path}:${i + 1})',
              );
            }
          }
        }
      },
    );
  });
}

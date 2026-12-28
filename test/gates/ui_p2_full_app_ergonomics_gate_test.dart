import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
import 'package:fortuneboot/app/shell/hig_shell_chrome.dart';
import 'package:fortuneboot/app/shell/stable_editor_host.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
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

const String _kUiP2CertSha256 =
    '3083b59434de529af7d3cb746f3725762d7544064f4c26da147ac7580b0e24fe';

const String _kUiP2CertPem = '''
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

const String _kUiP2CertKeyPem = '''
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

/// `UI-P2` 全仓工程调试黑话与协议哨兵硬黑名单。
const List<String> _kEngineeringJargonBlacklist = <String>[
  '主数据字典',
  '治理中心',
  '顶级根节点',
  '(-1)',
  'CURRENCYIDR',
  '不含单',
  '就绪单内',
  '互斥待办去重合计',
  '祖先链',
  '严格封顶',
  '<= 50',
  '<= 32',
];

/// 构造 172+ 全球币种高密度样本（首项刻意设为 `AED` 还原真实字母序陷阱，并注入脏前缀编码 `CURRENCYIDR`）。
List<SelectOptionDto> _build172GlobalCurrencyTemplates() {
  const List<String> rawCodes = <String>[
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
    'CNY',
    'COP',
    'CRC',
    'CUP',
    'CURRENCYIDR',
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
    'HRK',
    'HTG',
    'HUF',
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
    'KPW',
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
    'SSP',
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
    'XCD',
    'XOF',
    'XPF',
    'YER',
    'ZAR',
    'ZMW',
    'ZWL',
    'BOV',
    'CHE',
    'CHW',
    'CLF',
    'COU',
    'CUC',
    'MXV',
    'SVC',
    'USN',
    'UYI',
    'UYW',
    'XAG',
    'XAU',
    'XBA',
    'XBB',
    'XBC',
    'XBD',
  ];
  return List<SelectOptionDto>.generate(
    rawCodes.length,
    (int i) => SelectOptionDto(
      rawValue: '${i + 1}',
      label: rawCodes[i],
      intValue: i + 1,
    ),
    growable: false,
  );
}

/// 构造 70 个三级分类树节点（10 棵完整 1+2+4=7 节点三级树 = 70 节点）。
List<Map<String, Object?>> _build70ThreeLevelCategories() {
  final List<Map<String, Object?>> roots = <Map<String, Object?>>[];
  int nextId = 1;
  for (int r = 1; r <= 10; r++) {
    final int rootId = nextId++;
    final List<Map<String, Object?>> l2List = <Map<String, Object?>>[];
    for (int c = 1; c <= 2; c++) {
      final int l2Id = nextId++;
      final List<Map<String, Object?>> l3List = <Map<String, Object?>>[];
      for (int g = 1; g <= 2; g++) {
        final int l3Id = nextId++;
        l3List.add(<String, Object?>{
          'categoryId': l3Id,
          'bookId': 201,
          'categoryType': 1,
          'parentId': l2Id,
          'categoryName': '三级细项_${r}_${c}_$g',
          'enable': true,
          'sort': g,
        });
      }
      l2List.add(<String, Object?>{
        'categoryId': l2Id,
        'bookId': 201,
        'categoryType': 1,
        'parentId': rootId,
        'categoryName': '二级分类_${r}_$c',
        'enable': true,
        'sort': c,
        'children': l3List,
      });
    }
    roots.add(<String, Object?>{
      'categoryId': rootId,
      'bookId': 201,
      'categoryType': 1,
      'parentId': -1,
      'categoryName': '日常大类_$r',
      'enable': true,
      'sort': r,
      'children': l2List,
    });
  }
  return roots;
}

/// 构造 63 个三级标签树节点（9 棵完整 1+2+4=7 节点三级树 = 63 节点）。
List<Map<String, Object?>> _build63ThreeLevelTags() {
  final List<Map<String, Object?>> roots = <Map<String, Object?>>[];
  int nextId = 1001;
  for (int r = 1; r <= 9; r++) {
    final int rootId = nextId++;
    final List<Map<String, Object?>> l2List = <Map<String, Object?>>[];
    for (int c = 1; c <= 2; c++) {
      final int l2Id = nextId++;
      final List<Map<String, Object?>> l3List = <Map<String, Object?>>[];
      for (int g = 1; g <= 2; g++) {
        final int l3Id = nextId++;
        l3List.add(<String, Object?>{
          'tagId': l3Id,
          'bookId': 201,
          'parentId': l2Id,
          'tagName': '场景细标_${r}_${c}_$g',
          'enable': true,
          'canExpense': true,
          'canIncome': true,
          'canTransfer': true,
        });
      }
      l2List.add(<String, Object?>{
        'tagId': l2Id,
        'bookId': 201,
        'parentId': rootId,
        'tagName': '二级标签_${r}_$c',
        'enable': true,
        'canExpense': true,
        'canIncome': true,
        'canTransfer': true,
        'children': l3List,
      });
    }
    roots.add(<String, Object?>{
      'tagId': rootId,
      'bookId': 201,
      'parentId': -1,
      'tagName': '主题标签_$r',
      'enable': true,
      'canExpense': true,
      'canIncome': true,
      'canTransfer': true,
      'children': l2List,
    });
  }
  return roots;
}

/// 构造 24 个多币种资金账户。
List<Map<String, Object?>> _build24MultiCurrencyAccounts() {
  const List<String> currencies = <String>[
    'CNY',
    'USD',
    'HKD',
    'CURRENCYIDR',
    'EUR',
    'JPY',
  ];
  return List<Map<String, Object?>>.generate(24, (int i) {
    final int id = 301 + i;
    return <String, Object?>{
      'accountId': id,
      'groupId': 10,
      'accountName': '高频账户_${i + 1}',
      'accountType': (i % 4) + 1,
      'currencyCode': currencies[i % currencies.length],
      'balance': '${(i + 1) * 1250}.00',
      'enable': true,
      'include': true,
      'canExpense': true,
      'canIncome': true,
      'canTransferOut': true,
      'canTransferIn': true,
    };
  }, growable: false);
}

List<Map<String, Object?>> _build22Payees() {
  return List<Map<String, Object?>>.generate(
    22,
    (int i) => <String, Object?>{
      'payeeId': 701 + i,
      'bookId': 201,
      'payeeName': '常用商家_${i + 1}',
      'enable': true,
      'canExpense': true,
      'canIncome': true,
    },
    growable: false,
  );
}

List<Map<String, Object?>> _build8Members() {
  return List<Map<String, Object?>>.generate(
    8,
    (int i) => <String, Object?>{
      'memberId': 801 + i,
      'bookId': 201,
      'memberName': '家庭成员_${i + 1}',
      'enable': true,
    },
    growable: false,
  );
}

String _buildJwt(int userId) {
  final String h =
      base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'));
  final String p = base64Url.encode(
    utf8.encode('{"userId":$userId,"exp":1999999999}'),
  );
  return '$h.$p.sig';
}

/// 在 `FakeAsync` 测试环境中释放本机 `127.0.0.1` 真实 HTTPS 套接字 I/O 并推进过渡帧，
/// 确保所有视图挂载触发的异步请求完整收敛且零残留 `Dio` 超时 Timer。
Future<void> _pumpAndDrainRealIo(WidgetTester tester) async {
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 25)),
  );
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump();
}

/// 在 `testWidgets` 退出触发 `TestWidgetsFlutterBinding.postTest` (`!timersPending`) 前，
/// 完整排空多步串联 TLS 请求并幂等关闭客户端/服务端套接字。
Future<void> _drainAndDisposeHarnessBeforeExit(
  WidgetTester tester,
  _UiP2HeavyFixtureHarness harness,
) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 120)),
  );
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.runAsync(harness.dispose);
  await tester.pump(const Duration(seconds: 16));
}

class _UiP2HeavyFixtureHarness {
  _UiP2HeavyFixtureHarness._({
    required this.server,
    required this.apiClient,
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

  int normalUnconfirmedTotal = 0;
  int orderPendingCount = 0;
  Map<String, Object?>? lastCreateGroupBody;
  bool _isDisposed = false;

  static Future<_UiP2HeavyFixtureHarness> start() async {
    final SecurityContext tlsCtx = SecurityContext()
      ..useCertificateChainBytes(utf8.encode(_kUiP2CertPem))
      ..usePrivateKeyBytes(utf8.encode(_kUiP2CertKeyPem));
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
      sha256Fingerprint: _kUiP2CertSha256,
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
        username: 'ui_p2_auditor',
        groupId: 10,
        groupRole: GroupRole.owner,
        bookId: 201,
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
      ringLogger: SanitizedRingLogger(),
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

    final _UiP2HeavyFixtureHarness harness = _UiP2HeavyFixtureHarness._(
      server: server,
      apiClient: apiClient,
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

    final List<Map<String, Object?>> currencyTemplateJson =
        _build172GlobalCurrencyTemplates()
            .map(
              (SelectOptionDto o) => <String, Object?>{
                'value': o.rawValue,
                'label': o.label,
              },
            )
            .toList(growable: false);
    final List<Map<String, Object?>> categories70 =
        _build70ThreeLevelCategories();
    final List<Map<String, Object?>> tags63 = _build63ThreeLevelTags();
    final List<Map<String, Object?>> accounts24 =
        _build24MultiCurrencyAccounts();
    final List<Map<String, Object?>> payees22 = _build22Payees();
    final List<Map<String, Object?>> members8 = _build8Members();

    server.listen((HttpRequest req) async {
      final String rawBody = await utf8.decoder.bind(req).join();
      Map<String, Object?> parsedBody = const <String, Object?>{};
      if (rawBody.trim().startsWith('{')) {
        final Object? dec = jsonDecode(rawBody);
        if (dec is Map) {
          parsedBody = dec.map(
            (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
          );
        }
      }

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
      if (p.endsWith('/getBookTemplate')) {
        reply(<Map<String, Object?>>[
          <String, Object?>{'value': 1, 'label': '日常家庭账本模板'},
          <String, Object?>{'value': 2, 'label': '旅行AA账本模板'},
        ]);
        return;
      }
      if (p == '/fortune/group/add' && req.method == 'POST') {
        harness.lastCreateGroupBody = parsedBody;
        reply(true);
        return;
      }
      if (p == '/fortune/category/getList') {
        if (q['recycleBin'] == 'true') {
          reply(const <Object?>[]);
        } else {
          reply(categories70);
        }
        return;
      }
      if (p == '/fortune/tag/getList') {
        if (q['recycleBin'] == 'true') {
          reply(const <Object?>[]);
        } else {
          reply(tags63);
        }
        return;
      }
      if (p.startsWith('/fortune/account/') &&
          (p.endsWith('/getEnableAccountList') ||
              p.endsWith('/getEnableList'))) {
        reply(accounts24);
        return;
      }
      if (p == '/fortune/account/getPage') {
        reply(<String, Object?>{
          'rows': accounts24,
          'total': accounts24.length,
        });
        return;
      }
      if (p.startsWith('/fortune/payee/') && p.endsWith('/getEnableList')) {
        reply(payees22);
        return;
      }
      if (p == '/fortune/payee/getPage') {
        if (q['recycleBin'] == 'true') {
          reply(const <String, Object?>{'rows': <Object?>[], 'total': 0});
        } else {
          reply(<String, Object?>{'rows': payees22, 'total': payees22.length});
        }
        return;
      }
      if (p.startsWith('/fortune/member/') && p.endsWith('/getEnableList')) {
        reply(members8);
        return;
      }
      if (p == '/fortune/member/getPage') {
        if (q['recycleBin'] == 'true') {
          reply(const <String, Object?>{'rows': <Object?>[], 'total': 0});
        } else {
          reply(<String, Object?>{'rows': members8, 'total': members8.length});
        }
        return;
      }
      if (p == '/fortune/include/dashboard') {
        reply(<String, Object?>{
          'period': <String, Object?>{
            'income': '26800.00',
            'expense': '8420.50',
            'surplus': '18379.50',
          },
          'previous': <String, Object?>{
            'income': '24000.00',
            'expense': '7900.00',
            'surplus': '16100.00',
          },
          'ringIncomeRate': '11.67',
          'ringExpenseRate': '6.59',
          'totalAssets': '368000.00',
          'totalLiabilities': '42000.00',
          'netAssets': '326000.00',
          'avgDailyExpense': '280.68',
          'maxSingleExpense': '1999.00',
          'recentTrend': <Map<String, Object?>>[
            <String, Object?>{'name': '12-24', 'value': '320.00'},
            <String, Object?>{'name': '12-25', 'value': '580.00'},
          ],
        });
        return;
      }
      if (p == '/fortune/bill/getPage') {
        if (q['confirm'] == 'false' && q['pageSize'] == '1') {
          reply(<String, Object?>{
            'total': harness.normalUnconfirmedTotal,
            'rows': const <Object?>[],
          });
          return;
        }
        reply(<String, Object?>{
          'total': 1,
          'bookRevision': 12,
          'paginationMode': 'KEYSET',
          'rows': <Map<String, Object?>>[
            <String, Object?>{
              'billId': 901,
              'bookId': 201,
              'bookName': '家庭日常账本',
              'title': '超市生鲜采购',
              'tradeTime': '2026-12-25 18:30:00',
              'billType': 1,
              'amount': '168.50',
              'currencyCode': 'CNY',
              'bookConvertedAmount': '168.50',
              'accountId': 301,
              'accountName': '高频账户_1',
              'confirm': true,
              'include': true,
              'categoryAmountPair': <Map<String, Object?>>[
                <String, Object?>{
                  'categoryId': 1,
                  'categoryName': '日常大类_1',
                  'amount': '168.50',
                },
              ],
              'tagList': const <Object?>[],
              'memberList': const <Object?>[],
              'extras': const <Object?>[],
            },
          ],
        });
        return;
      }
      if (p == '/fortune/finance/order/v2/201/summary') {
        reply(<String, Object?>{
          'currencyCode': 'CNY',
          'pendingEntryCount': harness.orderPendingCount,
          'reviewRequiredCount': 0,
          'orphanLegacyBillCount': 0,
          'receivableAmount': '0.00',
          'payableAmount': '0.00',
          'reimbursementAmount': '0.00',
        });
        return;
      }
      if (p == '/fortune/report/getExpenseCategory') {
        reply(const <Map<String, Object?>>[
          <String, Object?>{
            'name': '日常大类_1',
            'value': '5200.00',
            'percent': '61.75',
          },
          <String, Object?>{
            'name': '日常大类_2',
            'value': '3220.50',
            'percent': '38.25',
          },
        ]);
        return;
      }
      if (p.endsWith('/getPage') ||
          p.endsWith('/getListPage') ||
          p.endsWith('/page') ||
          p.endsWith('/getRulePage')) {
        reply(const <String, Object?>{'rows': <Object?>[], 'total': 0});
        return;
      }
      reply(const <Object?>[]);
    });

    return harness;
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
    apiClient.close(force: true);
    await server.close(force: true);
  }
}

Widget _buildUiP2AppHost({
  required _UiP2HeavyFixtureHarness harness,
  HigTypographyScale scale = HigTypographyScale.standard1x,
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
      locale: const Locale('zh'),
      theme: buildFortuneThemeData(brightness: Brightness.light),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (BuildContext context, Widget? child) {
        final MediaQueryData mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: scale),
          child: child ?? const SizedBox.shrink(),
        );
      },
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

/// 扫描当前挂载树内所有 `Text` / `RichText` 文本，断言零工程调试黑话与零脏串泄露。
void _assertZeroEngineeringJargon(WidgetTester tester, {required String scene}) {
  for (final Widget w in tester.allWidgets) {
    String? text;
    if (w is Text) {
      text = w.data ?? w.textSpan?.toPlainText();
    } else if (w is RichText) {
      text = w.text.toPlainText();
    }
    if (text == null || text.trim().isEmpty) {
      continue;
    }
    for (final String forbidden in _kEngineeringJargonBlacklist) {
      expect(
        text.contains(forbidden),
        isFalse,
        reason: '[$scene] 检出未清理工程调试黑话/脏串 "$forbidden" -> "$text"',
      );
    }
  }
}

/// 扫描当前挂载树内所有 `Wrap`，断言任何 `Wrap` 的直接胶囊子项数严格 `<= 12`（彻底根绝百枚药丸墙）。
void _assertZeroPillWalls(WidgetTester tester, {required String scene}) {
  for (final Wrap wrap in tester.widgetList<Wrap>(find.byType(Wrap))) {
    expect(
      wrap.children.length,
      lessThanOrEqualTo(12),
      reason: '[$scene] 检出超过 12 枚子项的平铺药丸墙 (children=${wrap.children.length})',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  setUp(() {
    HttpOverrides.global = null;
  });

  group(
    'UI-P2 全仓真实视口 (390x844 @ 1.0x & 3.0x) 高基数数据挂载巡检门禁',
    () {
      testWidgets(
        '门禁 1~5 (390x844 @ 1.0x)：二级子页自动收起底栏、记账台 90% 高屏与防呆收键盘/返回隔离/防窥掩码、172 币种优先级与 CURRENCYIDR 清洗保真、字典高密度树 >=6 行同屏、总览净值卡首屏第一焦点与零黑话',
        (WidgetTester tester) async {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = const Size(390.0, 844.0);
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final _UiP2HeavyFixtureHarness harness =
              (await tester.runAsync(_UiP2HeavyFixtureHarness.start))!;
          addTearDown(() => tester.runAsync(harness.dispose));

          // 预加载高密度业务数据（172 币种、70 三级分类、63 三级标签、24 多币种账户、0 待办总览）
          await tester.runAsync(() async {
            await harness.dashboardCubit.initializeAndRefresh();
            await harness.billsStreamCubit.initializeForCurrentBook();
            await harness.dictionariesCubit.loadAllForActiveBook();
            await harness.quickAddCubit.enterCleanCreate();
          });

          await tester.pumpWidget(_buildUiP2AppHost(harness: harness));
          await _pumpAndDrainRealIo(tester);
          expect(tester.takeException(), isNull);

          // ════════════════════════════════════════════════════════════════
          // 【门禁 5A】总览首屏视觉优先级：待办为 0 时提示条 0px 折叠，深海净资产主卡置顶首屏且无黑话
          // ════════════════════════════════════════════════════════════════
          expect(
            find.byKey(
              const ValueKey<String>('dashboard_pending_reminder_strip'),
            ),
            findsNothing,
            reason: '待确认笔数为 0 时必须自动折叠为 0px，绝不展示 0 计数占位卡',
          );
          final Rect netWorthRect0 = tester.getRect(
            find.byKey(const ValueKey<String>('dashboard_card_netWorth')),
          );
          final Rect monthExpenseRect0 = tester.getRect(
            find.byKey(const ValueKey<String>('dashboard_card_monthExpense')),
          );
          expect(netWorthRect0.top, lessThan(220.0));
          expect(netWorthRect0.top, lessThan(monthExpenseRect0.top));
          _assertZeroEngineeringJargon(tester, scene: '总览根视图(0待办)');
          _assertZeroPillWalls(tester, scene: '总览根视图(0待办)');

          // 当存在待确认账单与报销单时：净资产主卡依然为首屏第一视觉焦点（Y 坐标严格在待办提醒条上方）
          harness.normalUnconfirmedTotal = 5;
          harness.orderPendingCount = 2;
          await tester.runAsync(harness.dashboardCubit.refreshAllParallel);
          await _pumpAndDrainRealIo(tester);
          expect(
            find.byKey(
              const ValueKey<String>('dashboard_pending_reminder_strip'),
            ),
            findsOneWidget,
          );
          final Rect netWorthRectPending = tester.getRect(
            find.byKey(const ValueKey<String>('dashboard_card_netWorth')),
          );
          final Rect pendingStripRect = tester.getRect(
            find.byKey(
              const ValueKey<String>('dashboard_pending_reminder_strip'),
            ),
          );
          expect(
            netWorthRectPending.top,
            lessThan(pendingStripRect.top),
            reason: '深海净资产主卡必须位于待办提醒条与趋势卡之前，稳居首屏第一视觉焦点',
          );
          _assertZeroEngineeringJargon(tester, scene: '总览根视图(有待办)');

          // ════════════════════════════════════════════════════════════════
          // 【门禁 1】L1 壳层路由层级纪律：四大一级主舞台显示悬浮胶囊与 52pt 记账球，进入全部二级子页立即隐藏
          // ════════════════════════════════════════════════════════════════
          final AdaptivePostureShellState shellState =
              tester.state<AdaptivePostureShellState>(
            find.byType(AdaptivePostureShell),
          );

          for (int tabIdx = 0; tabIdx < 4; tabIdx++) {
            await tester.tap(
              find.byKey(ValueKey<String>('primary_nav_slot_$tabIdx')),
            );
            await _pumpAndDrainRealIo(tester);
            expect(tester.takeException(), isNull);
            expect(
              find.byType(HigFloatingGlassDock),
              findsOneWidget,
              reason: '一级主舞台 Tab#$tabIdx 必须显示底部悬浮主导航胶囊',
            );
            final Finder orbFinder = find.byKey(
              const ValueKey<String>('shell_mobile_thumb_fab'),
            );
            expect(orbFinder, findsOneWidget);
            final Size orbSize = tester.getSize(orbFinder);
            expect(orbSize.width, greaterThanOrEqualTo(52.0));
            expect(orbSize.height, greaterThanOrEqualTo(52.0));
            _assertZeroEngineeringJargon(tester, scene: '主舞台Tab#$tabIdx');
            _assertZeroPillWalls(tester, scene: '主舞台Tab#$tabIdx');
          }

          final List<ShellSecondarySubView> allSecondaryViews =
              ShellSecondarySubView.values
                  .where(
                    (ShellSecondarySubView v) => v != ShellSecondarySubView.none,
                  )
                  .toList(growable: false);

          for (final ShellSecondarySubView subView in allSecondaryViews) {
            shellState.showSecondarySubView(subView);
            await _pumpAndDrainRealIo(tester);
            expect(tester.takeException(), isNull);
            expect(
              find.byType(HigFloatingGlassDock),
              findsNothing,
              reason: '进入二级子页 $subView 时必须自动收起底部一级主导航胶囊',
            );
            expect(
              find.byKey(const ValueKey<String>('shell_mobile_thumb_fab')),
              findsNothing,
              reason: '进入二级子页 $subView 时必须自动收起底部 + 记账球',
            );
            _assertZeroEngineeringJargon(tester, scene: '二级子页:${subView.name}');
            _assertZeroPillWalls(tester, scene: '二级子页:${subView.name}');

            // 退回主舞台
            shellState.showSecondarySubView(subView);
            await _pumpAndDrainRealIo(tester);
          }
          expect(find.byType(HigFloatingGlassDock), findsOneWidget);

          // ════════════════════════════════════════════════════════════════
          // 【门禁 4】字典高密度树几何门禁：70 个三级分类节点挂载下，单行高度 <= 68pt 且 844pt 视口内同屏可见 >= 6 行
          // ════════════════════════════════════════════════════════════════
          shellState.showSecondarySubView(
            ShellSecondarySubView.dictionariesGovernance,
          );
          await _pumpAndDrainRealIo(tester);

          // UI-P7A 规格 4：初入字典分类树 10 个一级父节点默认全部收起；点击「全部展开」后核验 70 节点三级高密度几何
          final Iterable<Element> initialCollapsedRoots = find
              .byWidgetPredicate(
                (Widget w) =>
                    w.key is ValueKey<String> &&
                    (w.key! as ValueKey<String>)
                        .value
                        .startsWith('tree_node_card_category_'),
              )
              .evaluate();
          expect(initialCollapsedRoots.length, equals(10));
          await tester.tap(
            find.byKey(const ValueKey<String>('dict_toggle_expand_all_btn')),
          );
          await tester.pumpAndSettle();

          final Iterable<Element> categoryTreeCards = find
              .byWidgetPredicate(
                (Widget w) =>
                    w.key is ValueKey<String> &&
                    (w.key! as ValueKey<String>)
                        .value
                        .startsWith('tree_node_card_category_'),
              )
              .evaluate();
          expect(categoryTreeCards.length, greaterThanOrEqualTo(15));

          int visibleIn844Viewport = 0;
          for (final Element el in categoryTreeCards) {
            final RenderBox box = el.renderObject! as RenderBox;
            final Offset topLeft = box.localToGlobal(Offset.zero);
            final Rect rect = topLeft & box.size;
            expect(
              rect.height,
              lessThanOrEqualTo(68.0),
              reason: '高密度三级树单行紧凑高度不得退化回 220px 巨卡 (实测=${rect.height})',
            );
            if (rect.top >= 0.0 && rect.bottom <= 844.0) {
              visibleIn844Viewport += 1;
            }
          }
          expect(
            visibleIn844Viewport,
            greaterThanOrEqualTo(6),
            reason: '844pt 高度视口内同屏完整可见树节点数必须 >= 6 行 (实测=$visibleIn844Viewport)',
          );

          // 退回一级主舞台
          shellState.showSecondarySubView(
            ShellSecondarySubView.dictionariesGovernance,
          );
          await _pumpAndDrainRealIo(tester);

          // ════════════════════════════════════════════════════════════════
          // 【门禁 2 & 防呆 A/B】极速记账台 90% 高屏、横向滑动防误触收键盘、二级浮层返回键隔离与账户余额防窥掩码
          // ════════════════════════════════════════════════════════════════
          shellState.openEditorSheet();
          await _pumpAndDrainRealIo(tester);
          expect(tester.takeException(), isNull);
          _assertZeroPillWalls(tester, scene: '极速记账台(63标签+24账户+70分类)');
          _assertZeroEngineeringJargon(tester, scene: '极速记账台');

          final Rect editorHostRect =
              tester.getRect(find.byType(StableEditorHost));
          expect(
            editorHostRect.height,
            greaterThanOrEqualTo(844.0 * 0.88),
            reason: '移动端极速记账台必须升级为 ~90% 高屏抽屉 (实测=${editorHostRect.height})',
          );

          // 初次打开记账台：数字键盘默认展开
          expect(find.byType(HigNumericKeypad), findsOneWidget);

          // 【防呆细节 A】横向拖拽滚动通知与程序化非手指拖拽滚动绝不能误收起数字键盘！
          final BuildContext formScrollCtx = tester.element(
            find.byKey(const ValueKey<String>('stable_editor_form_scroll')),
          );
          ScrollUpdateNotification(
            metrics: FixedScrollMetrics(
              minScrollExtent: 0.0,
              maxScrollExtent: 240.0,
              pixels: 36.0,
              viewportDimension: 360.0,
              axisDirection: AxisDirection.right,
              devicePixelRatio: 1.0,
            ),
            context: formScrollCtx,
            scrollDelta: 18.0,
            dragDetails: DragUpdateDetails(
              globalPosition: const Offset(120.0, 420.0),
              delta: const Offset(-18.0, 0.0),
              primaryDelta: -18.0,
            ),
          ).dispatch(formScrollCtx);
          await tester.pump();
          expect(
            find.byType(HigNumericKeypad),
            findsOneWidget,
            reason: '横向滑动（Axis.horizontal）绝不能误触发底部数字键盘收折',
          );

          // 程序化滚动通知（dragDetails == null）亦绝不能误收起数字键盘
          ScrollUpdateNotification(
            metrics: FixedScrollMetrics(
              minScrollExtent: 0.0,
              maxScrollExtent: 300.0,
              pixels: 24.0,
              viewportDimension: 180.0,
              axisDirection: AxisDirection.down,
              devicePixelRatio: 1.0,
            ),
            context: formScrollCtx,
            scrollDelta: 24.0,
          ).dispatch(formScrollCtx);
          await tester.pump();
          expect(
            find.byType(HigNumericKeypad),
            findsOneWidget,
            reason: '程序化布局高度变化引发的非手指滚动通知（dragDetails==null）绝不能误收起数字键盘',
          );

          // 纵向真实手指拖拽（Axis.vertical && dragDetails != null）立即收起数字键盘
          ScrollUpdateNotification(
            metrics: FixedScrollMetrics(
              minScrollExtent: 0.0,
              maxScrollExtent: 300.0,
              pixels: 32.0,
              viewportDimension: 180.0,
              axisDirection: AxisDirection.down,
              devicePixelRatio: 1.0,
            ),
            context: formScrollCtx,
            scrollDelta: 16.0,
            dragDetails: DragUpdateDetails(
              globalPosition: const Offset(195.0, 430.0),
              delta: const Offset(0.0, -16.0),
              primaryDelta: -16.0,
            ),
          ).dispatch(formScrollCtx);
          await tester.pump();
          expect(
            find.byType(HigNumericKeypad),
            findsNothing,
            reason: '用户在表单纵向轴真实手指下滑浏览更多字段时必须立即收起数字键盘',
          );

          // 点击顶部实时金额/等式栏 -> 数字键盘立即恢复展开
          await tester.tap(
            find.byKey(const ValueKey<String>('quick_add_hero_amount_stage')),
          );
          await tester.pump();
          expect(
            find.byType(HigNumericKeypad),
            findsOneWidget,
            reason: '点击顶部实时金额/等式区必须立即重新唤出算式数字键盘',
          );

          // 【防呆细节 B】开启防窥掩码 (hideAmounts == true) 后打开账户选择器：
          // 1) 余额副标题严格脱敏显示掩码（0 明文泄漏）；
          // 2) 按系统返回键（handlePopRoute）仅关闭当前选择器浮层，底层的记账台抽屉保持完好打开！
          harness.amountMaskCubit.setHideAmounts(true);
          await tester.pump();

          final Finder accountPickerTrigger = find.byKey(
            const ValueKey<String>('quick_add_primary_account_picker_row'),
          );
          await tester.ensureVisible(accountPickerTrigger);
          await tester.pump();
          await tester.tap(accountPickerTrigger);
          await _pumpAndDrainRealIo(tester);
          expect(
            find.byKey(const ValueKey<String>('fb_adaptive_picker_sheet_card')),
            findsOneWidget,
          );
          _assertZeroEngineeringJargon(
            tester,
            scene: '记账台账户搜索面板(防窥态+CURRENCYIDR清洗)',
          );
          expect(
            find.textContaining('1250.00'),
            findsNothing,
            reason: 'hideAmounts==true 时账户选择器余额副标题严禁泄露明文余额',
          );
          expect(
            find.textContaining('2500.00'),
            findsNothing,
            reason: 'hideAmounts==true 时账户选择器余额副标题严禁泄露明文余额',
          );
          expect(
            find.textContaining(AmountPrivacyMasker.maskedToken),
            findsWidgets,
            reason: 'hideAmounts==true 时账户选择器余额副标题必须显示标准脱敏掩码',
          );

          // 模拟系统返回键：仅关闭账户选择器浮层，底层记账台抽屉绝不误关！
          final bool poppedPicker = await tester.binding.handlePopRoute();
          await _pumpAndDrainRealIo(tester);
          expect(poppedPicker, isTrue);
          expect(
            find.byKey(const ValueKey<String>('fb_adaptive_picker_sheet_card')),
            findsNothing,
            reason: '按系统返回键后二级选择器浮层必须关闭',
          );
          expect(
            find.byType(StableEditorHost),
            findsOneWidget,
            reason: '按系统返回键关闭二级选择器浮层时绝不能误关底层的记账台抽屉',
          );

          harness.amountMaskCubit.setHideAmounts(false);
          await tester.pump();

          expect(
            find.byType(HigNumericKeypad),
            findsNothing,
            reason: '点选账户/分类/标签等非金额区域后，数字键盘必须保持收起不占半屏',
          );
          expect(find.text('再记一笔'), findsOneWidget);
          expect(find.text('完成入账'), findsOneWidget);

          // 用户展开「更多选项」白卡并点击标签行打开 63 节点三级标签搜索面板 -> 零药丸墙，点返回仅关浮层
          final Finder moreOptionsTile = find.byKey(
            const ValueKey<String>('quick_add_more_options_tile'),
          );
          await tester.ensureVisible(moreOptionsTile);
          await _pumpAndDrainRealIo(tester);
          await tester.tap(moreOptionsTile);
          await _pumpAndDrainRealIo(tester);
          final Finder tagRowTrigger = find.byKey(
            const ValueKey<String>('quick_add_tags_row'),
          );
          await tester.ensureVisible(tagRowTrigger);
          await _pumpAndDrainRealIo(tester);
          await tester.tap(tagRowTrigger);
          await _pumpAndDrainRealIo(tester);
          _assertZeroPillWalls(tester, scene: '记账台63节点三级标签搜索面板');
          await tester.binding.handlePopRoute();
          await _pumpAndDrainRealIo(tester);
          expect(find.byType(StableEditorHost), findsOneWidget);
          expect(find.byType(HigNumericKeypad), findsNothing);

          shellState.closeEditorSheet();
          await _pumpAndDrainRealIo(tester);

          // ════════════════════════════════════════════════════════════════
          // 【门禁 3 & 防呆 C】币种智能默认值优先级对齐 G-M2-03：
          // 1) #4 group_create 无上级币种上下文时即使当前处于 USD 组也固定优先默认选中 CNY（杜绝 AED），且 CURRENCYIDR 清洗回传原值；
          // 2) #8 book_create 优先继承当前分组本位币（如 USD），无上下文时再兜底 CNY；
          // 3) #5 group_modify 严格只读锁定 defaultCurrency 并原样回传。
          // ════════════════════════════════════════════════════════════════
          String? submittedWireCurrency;
          final List<SelectOptionDto> templates172 =
              _build172GlobalCurrencyTemplates();
          expect(templates172.first.currencyCode, equals('AED'));
          final String currentServerId =
              harness.activeScopeCubit.state.snapshot.serverId;

          // 刻意先将当前活跃作用域切到 USD 外币组，验证新建顶层分组依然默认 CNY 而不受干扰
          harness.activeScopeCubit.establishAuthenticatedSession(
            serverId: currentServerId,
            userId: 10,
            username: 'ui_p2_auditor',
            groupId: 10,
            groupRole: GroupRole.owner,
            bookId: 201,
            baseCurrency: 'USD',
          );

          harness.modalHostCubit.openModal(
            BusinessModalKind.groupCreate,
            payload: GroupCreateModalPayload(
              currencyOptions: templates172,
              onLoadOptions: () async =>
                  (templates172, const <SelectOptionDto>[]),
              onSubmitCreateGroup: ({
                required String groupName,
                required String defaultCurrency,
                required int? bookTemplate,
                required bool enable,
                required String remark,
              }) async {
                submittedWireCurrency = defaultCurrency;
              },
              onCompleted: harness.modalHostCubit.closeModal,
            ),
          );
          await _pumpAndDrainRealIo(tester);
          expect(find.byType(GroupCreateModal), findsOneWidget);
          _assertZeroPillWalls(tester, scene: '#4 group_create (172币种)');
          _assertZeroEngineeringJargon(tester, scene: '#4 group_create');

          // 新建分组无上级币种上下文，默认选中 CNY · 人民币（杜绝首项 AED 与外币组串味）
          expect(find.text('CNY · 人民币'), findsOneWidget);

          // 打开可搜索币种面板后先测试系统返回键：仅关闭币种浮层，绝不误关底层 GroupCreateModal！
          await tester.tap(
            find.byKey(
              const ValueKey<String>('group_create_currency_picker_row'),
            ),
          );
          await _pumpAndDrainRealIo(tester);
          expect(
            find.byKey(const ValueKey<String>('fb_adaptive_picker_sheet_card')),
            findsOneWidget,
          );
          await tester.binding.handlePopRoute();
          await _pumpAndDrainRealIo(tester);
          expect(
            find.byKey(const ValueKey<String>('fb_adaptive_picker_sheet_card')),
            findsNothing,
          );
          expect(
            find.byType(GroupCreateModal),
            findsOneWidget,
            reason: '在业务弹窗内按返回键关闭二级选择器时绝不能误关底层的业务编辑弹窗',
          );

          // 再次打开币种搜索面板，输入中文「印尼盾」搜索被清洗的 CURRENCYIDR 项
          await tester.tap(
            find.byKey(
              const ValueKey<String>('group_create_currency_picker_row'),
            ),
          );
          await _pumpAndDrainRealIo(tester);
          await tester.enterText(
            find.byKey(const ValueKey<String>('fb_picker_search_textfield')),
            '印尼盾',
          );
          await tester.pump();
          _assertZeroEngineeringJargon(tester, scene: '币种搜索面板(印尼盾)');
          expect(find.text('IDR · 印尼盾'), findsOneWidget);
          await tester.tap(find.text('IDR · 印尼盾'));
          await _pumpAndDrainRealIo(tester);

          // 提交表单：UI 展示干净 "IDR · 印尼盾"，但回传服务端 DTO 的原始编码严格保持 "CURRENCYIDR" 零报错！
          await tester.enterText(
            find.byKey(const ValueKey<String>('group_create_name_field')),
            '东南亚旅居分组',
          );
          await tester.pump();
          final Finder createGroupBtn = find
              .descendant(
                of: find.byKey(
                  const ValueKey<String>('modal_group_create_root'),
                ),
                matching: find.byType(HigButton),
              )
              .last;
          await tester.ensureVisible(createGroupBtn);
          await tester.pump();
          await tester.tap(createGroupBtn);
          await _pumpAndDrainRealIo(tester);
          expect(
            submittedWireCurrency,
            equals('CURRENCYIDR'),
            reason: 'UI 清洗脏前缀后，提交给后端的 wire value 必须 100% 保持原始模板编码契约',
          );

          // 验证 #8 book_create：在 USD 分组下优先继承 USD · 美元；无上级上下文时兜底 CNY · 人民币
          harness.modalHostCubit.openModal(
            BusinessModalKind.bookCreate,
            payload: BookCreateModalPayload(
              groupId: 10,
              inheritedGroupCurrency: 'USD',
              currencyOptions: templates172,
              onLoadOptions: () async => (
                templates172,
                const <SelectOptionDto>[],
                const <EnabledAccountOptionDto>[],
              ),
            ),
          );
          await _pumpAndDrainRealIo(tester);
          expect(
            find.text('USD · 美元'),
            findsOneWidget,
            reason: '在 USD 分组下新建账本必须优先继承分组本位币 USD',
          );
          harness.modalHostCubit.closeModal();
          await tester.pump();

          harness.modalHostCubit.openModal(
            BusinessModalKind.bookCreate,
            payload: BookCreateModalPayload(
              groupId: 10,
              inheritedGroupCurrency: '',
              currencyOptions: templates172,
            ),
          );
          await _pumpAndDrainRealIo(tester);
          expect(
            find.text('CNY · 人民币'),
            findsOneWidget,
            reason: '新建账本无上级币种上下文时必须兜底默认 CNY（杜绝 AED）',
          );
          harness.modalHostCubit.closeModal();
          await tester.pump();

          // 验证 #5 group_modify：只读锁定既有 defaultCurrency 并原样回传
          String? echoedLockedGroupCurrency;
          harness.modalHostCubit.openModal(
            BusinessModalKind.groupModify,
            payload: GroupModifyModalPayload(
              groupId: 10,
              initialGroupName: '港币理财组',
              lockedDefaultCurrency: 'HKD',
              onSubmitModifyGroup: ({
                required int groupId,
                required String groupName,
                required String defaultCurrency,
                required int? defaultBookId,
                required bool enable,
                required String remark,
              }) async {
                echoedLockedGroupCurrency = defaultCurrency;
              },
              onCompleted: harness.modalHostCubit.closeModal,
            ),
          );
          await _pumpAndDrainRealIo(tester);
          expect(
            find.byKey(
              const ValueKey<String>('group_modify_locked_currency_box'),
            ),
            findsOneWidget,
          );
          final Finder saveModifyBtn = find.byKey(
            const ValueKey<String>('group_modify_submit_btn'),
          );
          await tester.ensureVisible(saveModifyBtn);
          await tester.pump();
          await tester.tap(saveModifyBtn);
          await _pumpAndDrainRealIo(tester);
          expect(echoedLockedGroupCurrency, equals('HKD'));

          // 恢复默认 CNY 活跃上下文
          harness.activeScopeCubit.establishAuthenticatedSession(
            serverId: currentServerId,
            userId: 10,
            username: 'ui_p2_auditor',
            groupId: 10,
            groupRole: GroupRole.owner,
            bookId: 201,
          );

          // 遍历全部 16 类业务弹窗：60+ 父节点下 #9 dict_form 等全部弹窗 0 药丸墙、0 黑话、0 溢出
          await tester.runAsync(() async {
            harness.dictionariesCubit.openCreateRootModal(
              domain: DictionaryDomainKind.tag,
            );
          });
          await _pumpAndDrainRealIo(tester);
          _assertZeroPillWalls(tester, scene: '#9 dict_form (63标签父候选)');
          _assertZeroEngineeringJargon(tester, scene: '#9 dict_form (63标签父候选)');
          expect(find.text('无（作为一级标签）'), findsOneWidget);
          harness.modalHostCubit.closeModal();
          await tester.pump();

          for (final BusinessModalKind kind in BusinessModalKind.values) {
            harness.modalHostCubit.openModal(kind);
            await _pumpAndDrainRealIo(tester);
            expect(tester.takeException(), isNull);
            _assertZeroPillWalls(tester, scene: 'Modal:${kind.wireKey}');
            _assertZeroEngineeringJargon(tester, scene: 'Modal:${kind.wireKey}');
            harness.modalHostCubit.closeModal();
            await tester.pump();
          }
          await _drainAndDisposeHarnessBeforeExit(tester, harness);
        },
      );

      testWidgets(
        '门禁 6 (390x844 @ 3.0x 极限无障碍字阶)：全主舞台、高密度字典树、极速记账台与业务弹窗零溢出且触控热区 >= 44/48/52pt',
        (WidgetTester tester) async {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = const Size(390.0, 844.0);
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final _UiP2HeavyFixtureHarness harness =
              (await tester.runAsync(_UiP2HeavyFixtureHarness.start))!;
          addTearDown(() => tester.runAsync(harness.dispose));

          await tester.runAsync(() async {
            await harness.dashboardCubit.initializeAndRefresh();
            await harness.dictionariesCubit.loadAllForActiveBook();
            await harness.quickAddCubit.enterCleanCreate();
          });

          await tester.pumpWidget(
            _buildUiP2AppHost(
              harness: harness,
              scale: HigTypographyScale.ax3x,
            ),
          );
          await _pumpAndDrainRealIo(tester);
          expect(tester.takeException(), isNull);

          // 校验主导航槽位 >= 48x48pt、中央记账球 >= 52x52pt
          for (int i = 0; i < 4; i++) {
            final Size navSlotSize = tester.getSize(
              find.byKey(ValueKey<String>('primary_nav_slot_$i')),
            );
            expect(navSlotSize.width, greaterThanOrEqualTo(48.0 - 0.01));
            expect(navSlotSize.height, greaterThanOrEqualTo(48.0 - 0.01));
          }
          final Size orbSize = tester.getSize(
            find.byKey(const ValueKey<String>('shell_mobile_thumb_fab')),
          );
          expect(orbSize.width, greaterThanOrEqualTo(52.0 - 0.01));
          expect(orbSize.height, greaterThanOrEqualTo(52.0 - 0.01));

          final AdaptivePostureShellState shellState =
              tester.state<AdaptivePostureShellState>(
            find.byType(AdaptivePostureShell),
          );

          // 3.0x 下遍历高密度字典页、全局偏好页、分组账本页与全球汇率页：零溢出且二级页自动隐藏底栏
          for (final ShellSecondarySubView sub in <ShellSecondarySubView>[
            ShellSecondarySubView.dictionariesGovernance,
            ShellSecondarySubView.globalPreferencesCenter,
            ShellSecondarySubView.groupsBooksGovernance,
            ShellSecondarySubView.currenciesCenter,
          ]) {
            shellState.showSecondarySubView(sub);
            await _pumpAndDrainRealIo(tester);
            expect(
              tester.takeException(),
              isNull,
              reason: '390x844 @ 3.0x 二级页 ${sub.name} 必须零溢出',
            );
            expect(find.byType(HigFloatingGlassDock), findsNothing);
            for (final Element chipEl
                in find.byType(HigActionChip).evaluate().take(10)) {
              final RenderBox box = chipEl.renderObject! as RenderBox;
              if (box.hasSize) {
                expect(box.size.width, greaterThanOrEqualTo(44.0 - 0.01));
                expect(box.size.height, greaterThanOrEqualTo(44.0 - 0.01));
              }
            }
            shellState.showSecondarySubView(sub);
            await _pumpAndDrainRealIo(tester);
          }

          // 3.0x 下打开 90% 高屏记账台与 #4 group_create (172 币种)：零溢出
          shellState.openEditorSheet();
          await _pumpAndDrainRealIo(tester);
          expect(tester.takeException(), isNull);
          shellState.closeEditorSheet();
          await _pumpAndDrainRealIo(tester);

          harness.modalHostCubit.openModal(
            BusinessModalKind.groupCreate,
            payload: GroupCreateModalPayload(
              currencyOptions: _build172GlobalCurrencyTemplates(),
            ),
          );
          await _pumpAndDrainRealIo(tester);
          expect(tester.takeException(), isNull);
          harness.modalHostCubit.closeModal();
          await _drainAndDisposeHarnessBeforeExit(tester, harness);
        },
      );
    },
  );
}

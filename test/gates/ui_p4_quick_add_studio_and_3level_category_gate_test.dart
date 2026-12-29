import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
import 'package:fortuneboot/app/shell/stable_editor_host.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/bills/bills.dart';
import 'package:fortuneboot/features/currencies/currencies.dart';
import 'package:fortuneboot/features/dashboard/dashboard.dart';
import 'package:fortuneboot/features/dictionaries/dictionaries.dart';
import 'package:fortuneboot/features/quick_add/quick_add.dart';

const String _kUiP4CertSha256 =
    '3083b59434de529af7d3cb746f3725762d7544064f4c26da147ac7580b0e24fe';

const String _kUiP4CertPem = '''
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

const String _kUiP4CertKeyPem = '''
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

SecurityContext _buildUiP4TlsContext() {
  return SecurityContext()
    ..useCertificateChainBytes(utf8.encode(_kUiP4CertPem))
    ..usePrivateKeyBytes(utf8.encode(_kUiP4CertKeyPem));
}

String _buildUiP4Jwt(int userId) {
  final String header = base64Url
      .encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'))
      .replaceAll('=', '');
  final String payload = base64Url
      .encode(
        utf8.encode(
          jsonEncode(<String, Object?>{
            'userId': userId,
            'exp': 1950000000,
            'tag': 'uip4',
          }),
        ),
      )
      .replaceAll('=', '');
  return '$header.$payload.sig_uip4';
}

class _UiP4FakeFilePicker implements FilePickerPort {
  List<PickedAttachmentDescriptor> nextBatch =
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
  }) async =>
      nextBatch;

  @override
  Future<PickedAttachmentDescriptor?> pickImportExcelFile() async => null;
}

class _UiP4QuickAddHarness {
  _UiP4QuickAddHarness._({
    required this.server,
    required this.origin,
    required this.apiClient,
    required this.activeScopeCubit,
    required this.receiptOwnerCubit,
    required this.amountMaskCubit,
    required this.coordinationCubit,
    required this.modalHostCubit,
    required this.preferencesDriver,
    required this.filePickerPort,
    required this.toastController,
    required this.editorRegistry,
    required this.quickAddCubit,
    required this.billsStreamCubit,
    required this.dashboardCubit,
  });

  final HttpServer server;
  final ServerOriginKey origin;
  final FortuneApiClient apiClient;
  final ActiveScopeCubit activeScopeCubit;
  final ReceiptOwnerCubit receiptOwnerCubit;
  final AmountMaskCubit amountMaskCubit;
  final BillStreamCoordinationCubit coordinationCubit;
  final BusinessModalHostCubit modalHostCubit;
  final InMemoryLegacyPreferencesDriver preferencesDriver;
  final _UiP4FakeFilePicker filePickerPort;
  final MaskedToastController toastController;
  final EditorControllerRegistry editorRegistry;
  final QuickAddCubit quickAddCubit;
  final BillsStreamCubit billsStreamCubit;
  final DashboardCubit dashboardCubit;

  int billAddCalls = 0;

  static Future<_UiP4QuickAddHarness> start() async {
    final HttpServer server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      _buildUiP4TlsContext(),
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
      sha256Fingerprint: _kUiP4CertSha256,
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
      userId: 1001,
      jwtToken: _buildUiP4Jwt(1001),
    );
    final ServerRevocationOutboxStore outboxStore = ServerRevocationOutboxStore(
      secureVault: vault,
      tlsClientFactory: tlsFactory,
      clockTracker: clockTracker,
    );

    final ActiveScopeCubit activeScopeCubit = ActiveScopeCubit();
    activeScopeCubit.establishAuthenticatedSession(
      serverId: origin.originId,
      userId: 1001,
      username: 'zhangchi118',
      groupId: 10,
      groupRole: GroupRole.owner,
      bookId: 201,
      activeGroupName: '新创工作室',
      activeBookName: '张弛的默认账本',
    );

    final FortuneApiClient apiClient = FortuneApiClient(
      origin: origin,
      tlsClientFactory: tlsFactory,
      activeSessionVault: sessionVault,
      outboxStore: outboxStore,
      clockTracker: clockTracker,
      scopeReader: activeScopeCubit,
    );

    final ReceiptOwnerCubit receiptOwnerCubit = ReceiptOwnerCubit();
    final AmountMaskCubit amountMaskCubit = AmountMaskCubit();
    final BillStreamCoordinationCubit coordinationCubit =
        BillStreamCoordinationCubit();
    final BusinessModalHostCubit modalHostCubit = BusinessModalHostCubit();
    final InMemoryLegacyPreferencesDriver preferencesDriver =
        InMemoryLegacyPreferencesDriver();
    final _UiP4FakeFilePicker filePickerPort = _UiP4FakeFilePicker();
    final MaskedToastController toastController = MaskedToastController();
    final EditorControllerRegistry editorRegistry = EditorControllerRegistry();

    final AccountsApiService accountsSvc =
        AccountsApiService(apiClientProvider: () => apiClient);
    final DictionariesApiService dictsSvc =
        DictionariesApiService(apiClientProvider: () => apiClient);
    final CurrenciesApiService currSvc =
        CurrenciesApiService(apiClientProvider: () => apiClient);
    final QuickAddApiService quickAddApi =
        QuickAddApiService(apiClientProvider: () => apiClient);

    final QuickAddCubit quickAddCubit = QuickAddCubit(
      apiService: quickAddApi,
      activeScopeCubit: activeScopeCubit,
      dictionariesLookupPort: dictsSvc,
      accountsLookupPort: accountsSvc,
      fxRateLookupPort: currSvc,
      filePickerPort: filePickerPort,
      preferencesDriver: preferencesDriver,
      secureVault: vault,
      receiptOwnerCubit: receiptOwnerCubit,
      coordinationCubit: coordinationCubit,
      toastController: toastController,
      utcNowProvider: () => DateTime.utc(2026, 12, 26, 4, 30),
    );

    final BillsStreamCubit billsStreamCubit = BillsStreamCubit(
      apiService: BillsApiService(apiClientProvider: () => apiClient),
      activeScopeCubit: activeScopeCubit,
      dictionariesLookupPort: dictsSvc,
      accountsLookupPort: accountsSvc,
      receiptOwnerCubit: receiptOwnerCubit,
      coordinationCubit: coordinationCubit,
      modalHostCubit: modalHostCubit,
      autoLoadOnInit: false,
    );

    final DashboardCubit dashboardCubit = DashboardCubit(
      apiService: DashboardApiService(apiClientProvider: () => apiClient),
      activeScopeCubit: activeScopeCubit,
      coordinationCubit: coordinationCubit,
      modalHostCubit: modalHostCubit,
      autoLoadOnInit: false,
    );

    final _UiP4QuickAddHarness harness = _UiP4QuickAddHarness._(
      server: server,
      origin: origin,
      apiClient: apiClient,
      activeScopeCubit: activeScopeCubit,
      receiptOwnerCubit: receiptOwnerCubit,
      amountMaskCubit: amountMaskCubit,
      coordinationCubit: coordinationCubit,
      modalHostCubit: modalHostCubit,
      preferencesDriver: preferencesDriver,
      filePickerPort: filePickerPort,
      toastController: toastController,
      editorRegistry: editorRegistry,
      quickAddCubit: quickAddCubit,
      billsStreamCubit: billsStreamCubit,
      dashboardCubit: dashboardCubit,
    );

    server.listen(harness._handleHttpRequest);
    await quickAddCubit.refreshBookAndGroupMetadata();
    return harness;
  }

  static const List<Map<String, Object?>> _mockAccounts =
      <Map<String, Object?>>[
    <String, Object?>{
      'accountId': 101,
      'groupId': 10,
      'accountName': '招行储蓄卡',
      'accountType': 1,
      'currencyCode': 'CNY',
      'balance': '15800.00',
      'enable': true,
      'include': true,
      'canExpense': true,
      'canIncome': true,
      'canTransferOut': true,
      'canTransferIn': true,
    },
    <String, Object?>{
      'accountId': 102,
      'groupId': 10,
      'accountName': '微信零钱',
      'accountType': 1,
      'currencyCode': 'CNY',
      'balance': '2460.50',
      'enable': true,
      'include': true,
      'canExpense': true,
      'canIncome': true,
      'canTransferOut': true,
      'canTransferIn': true,
    },
  ];

  /// 完整三级支出分类树：
  /// - L1 `餐饮` (100) -> L2 `正餐` (110) -> L3 `午餐` (111), `晚餐` (112)
  ///                 -> L2 `饮品` (120, 无 L3)
  /// - L1 `交通` (200) -> L2 `公共交通` (210) -> L3 `地铁` (211), `公交` (212)
  /// - L1 `居家` (300) -> L2 `水电燃气` (310, 无 L3)
  static const List<Map<String, Object?>> _mockExpenseCategories =
      <Map<String, Object?>>[
    <String, Object?>{
      'categoryId': 100,
      'bookId': 201,
      'categoryName': '餐饮',
      'categoryType': 1,
      'parentId': -1,
      'enable': true,
      'children': <Map<String, Object?>>[
        <String, Object?>{
          'categoryId': 110,
          'bookId': 201,
          'categoryName': '正餐',
          'categoryType': 1,
          'parentId': 100,
          'enable': true,
          'children': <Map<String, Object?>>[
            <String, Object?>{
              'categoryId': 111,
              'bookId': 201,
              'categoryName': '午餐',
              'categoryType': 1,
              'parentId': 110,
              'enable': true,
            },
            <String, Object?>{
              'categoryId': 112,
              'bookId': 201,
              'categoryName': '晚餐',
              'categoryType': 1,
              'parentId': 110,
              'enable': true,
            },
          ],
        },
        <String, Object?>{
          'categoryId': 120,
          'bookId': 201,
          'categoryName': '饮品',
          'categoryType': 1,
          'parentId': 100,
          'enable': true,
        },
      ],
    },
    <String, Object?>{
      'categoryId': 200,
      'bookId': 201,
      'categoryName': '交通',
      'categoryType': 1,
      'parentId': -1,
      'enable': true,
      'children': <Map<String, Object?>>[
        <String, Object?>{
          'categoryId': 210,
          'bookId': 201,
          'categoryName': '公共交通',
          'categoryType': 1,
          'parentId': 200,
          'enable': true,
          'children': <Map<String, Object?>>[
            <String, Object?>{
              'categoryId': 211,
              'bookId': 201,
              'categoryName': '地铁',
              'categoryType': 1,
              'parentId': 210,
              'enable': true,
            },
            <String, Object?>{
              'categoryId': 212,
              'bookId': 201,
              'categoryName': '公交',
              'categoryType': 1,
              'parentId': 210,
              'enable': true,
            },
          ],
        },
      ],
    },
    <String, Object?>{
      'categoryId': 300,
      'bookId': 201,
      'categoryName': '居家',
      'categoryType': 1,
      'parentId': -1,
      'enable': true,
      'children': <Map<String, Object?>>[
        <String, Object?>{
          'categoryId': 310,
          'bookId': 201,
          'categoryName': '水电燃气',
          'categoryType': 1,
          'parentId': 300,
          'enable': true,
        },
      ],
    },
  ];

  static const List<Map<String, Object?>> _mockIncomeCategories =
      <Map<String, Object?>>[
    <String, Object?>{
      'categoryId': 500,
      'bookId': 201,
      'categoryName': '薪资',
      'categoryType': 2,
      'parentId': -1,
      'enable': true,
    },
    <String, Object?>{
      'categoryId': 510,
      'bookId': 201,
      'categoryName': '投资分红',
      'categoryType': 2,
      'parentId': -1,
      'enable': true,
    },
  ];

  static const List<Map<String, Object?>> _mockTags = <Map<String, Object?>>[
    <String, Object?>{
      'tagId': 31,
      'bookId': 201,
      'tagName': '工作日',
      'parentId': -1,
      'enable': true,
      'canExpense': true,
      'canIncome': true,
      'canTransfer': true,
    },
    <String, Object?>{
      'tagId': 32,
      'bookId': 201,
      'tagName': '报销候选',
      'parentId': -1,
      'enable': true,
      'canExpense': true,
      'canIncome': false,
      'canTransfer': false,
    },
  ];

  static const List<Map<String, Object?>> _mockPayees = <Map<String, Object?>>[
    <String, Object?>{
      'payeeId': 41,
      'bookId': 201,
      'payeeName': '星巴克臻选',
      'enable': true,
      'canExpense': true,
      'canIncome': false,
    },
  ];

  static const List<Map<String, Object?>> _mockMembers = <Map<String, Object?>>[
    <String, Object?>{
      'memberId': 51,
      'bookId': 201,
      'memberName': '张弛',
      'enable': true,
    },
  ];

  Future<void> _handleHttpRequest(HttpRequest req) async {
    await req.drain<void>();
    final String path = req.uri.path;

    void replyJson(Object? data) {
      req.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.json
        ..headers.set('Date', HttpDate.format(DateTime.utc(2026, 12, 26, 4)))
        ..write(
          jsonEncode(<String, Object?>{
            'code': 0,
            'msg': 'OK',
            'data': data,
          }),
        );
    }

    if (path.endsWith('/getEnableList') && path.contains('/fortune/account/')) {
      replyJson(_mockAccounts);
    } else if (path == '/fortune/category/getList' ||
        (path.contains('/fortune/category/') &&
            path.endsWith('/getEnableList'))) {
      final String catType = req.uri.queryParameters['categoryType'] ?? '';
      if (catType == '1') {
        replyJson(_mockExpenseCategories);
      } else if (catType == '2') {
        replyJson(_mockIncomeCategories);
      } else {
        replyJson(<Map<String, Object?>>[
          ..._mockExpenseCategories,
          ..._mockIncomeCategories,
        ]);
      }
    } else if (path == '/fortune/tag/getList' ||
        (path.contains('/fortune/tag/') && path.endsWith('/getEnableList'))) {
      replyJson(_mockTags);
    } else if (path.contains('/fortune/payee/') &&
        path.endsWith('/getEnableList')) {
      replyJson(_mockPayees);
    } else if (path.contains('/fortune/member/') &&
        path.endsWith('/getEnableList')) {
      replyJson(_mockMembers);
    } else if (path == '/fortune/currency') {
      replyJson(const <Object?>[]);
    } else if (req.method == 'POST' && path == '/fortune/bill/add') {
      billAddCalls++;
      replyJson(9100 + billAddCalls);
    } else if (path.startsWith('/fortune/finance/order/v2/') &&
        (path.endsWith('/options') || path.endsWith('/page'))) {
      final List<Map<String, Object?>> rows = <Map<String, Object?>>[
        <String, Object?>{
          'orderId': 701,
          'bookId': 201,
          'title': '12月差旅报销单',
          'counterpartyName': '差旅中心',
          'orderType': 1,
          'type': 1,
          'status': 200,
          'reconciliationStatus': 'READY',
          'currencyCode': 'CNY',
          'version': 1,
          'outAmount': '320.00',
          'inAmount': '0.00',
          'pendingAmount': '320.00',
          'allowedEntryActions': <String>[
            'ADVANCE',
            'REIMBURSE',
            'FEE',
            'WRITE_OFF',
          ],
        },
      ];
      replyJson(<String, Object?>{'rows': rows, 'total': 1});
    } else {
      replyJson(<String, Object?>{
        'rows': const <Object?>[],
        'total': 0,
      });
    }
    await req.response.close();
  }

  Widget buildApp({bool initialEditorOpen = true}) {
    return FortuneApp(
      activeScopeCubit: activeScopeCubit,
      receiptOwnerCubit: receiptOwnerCubit,
      amountMaskCubit: amountMaskCubit,
      modalHostCubit: modalHostCubit,
      billStreamCoordinationCubit: coordinationCubit,
      dashboardCubit: dashboardCubit,
      billsStreamCubit: billsStreamCubit,
      quickAddCubit: quickAddCubit,
      editorRegistry: editorRegistry,
      toastController: toastController,
      initialEditorOpen: initialEditorOpen,
    );
  }

  Future<void> dispose() async {
    editorRegistry.dispose();
    toastController.dispose();
    await quickAddCubit.close();
    await billsStreamCubit.close();
    await dashboardCubit.close();
    await coordinationCubit.close();
    await modalHostCubit.close();
    await amountMaskCubit.close();
    await receiptOwnerCubit.close();
    await activeScopeCubit.close();
    apiClient.close(force: true);
    await server.close(force: true);
  }
}

bool _fontsLoadedForCapture = false;

Future<void> _maybeLoadHostFontsForScreenshotCapture() async {
  if (_fontsLoadedForCapture ||
      Platform.environment['UI_P4_CAPTURE_SCREENSHOTS'] != '1') {
    return;
  }
  _fontsLoadedForCapture = true;
  final File notoCjk = File('/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc');
  final File notoCjkBold = File('/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc');
  if (notoCjk.existsSync()) {
    final Uint8List regBytes = notoCjk.readAsBytesSync();
    final Uint8List? boldBytes =
        notoCjkBold.existsSync() ? notoCjkBold.readAsBytesSync() : null;
    for (final String family in <String>[
      'Roboto',
      '.SF UI Text',
      '.SF Pro Text',
      'sans-serif',
    ]) {
      final FontLoader loader = FontLoader(family)
        ..addFont(Future<ByteData>.value(ByteData.sublistView(regBytes)));
      if (boldBytes != null) {
        loader.addFont(Future<ByteData>.value(ByteData.sublistView(boldBytes)));
      }
      await loader.load();
    }
  }
  final String? flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null) {
    final File iconFont = File(
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (iconFont.existsSync()) {
      final Uint8List iconBytes = iconFont.readAsBytesSync();
      final FontLoader iconLoader = FontLoader('MaterialIcons')
        ..addFont(Future<ByteData>.value(ByteData.sublistView(iconBytes)));
      await iconLoader.load();
    }
  }
}

Future<void> _maybeCaptureViewportPng(
  WidgetTester tester,
  String outputPathInTmp,
) async {
  if (Platform.environment['UI_P4_CAPTURE_SCREENSHOTS'] != '1') {
    return;
  }
  final RenderView rootRender = tester.binding.renderViews.first;
  final OffsetLayer? layer = rootRender.debugLayer as OffsetLayer?;
  if (layer == null) {
    return;
  }
  final Size logicalSize =
      tester.view.physicalSize / tester.view.devicePixelRatio;
  final Uint8List? pngBytes = await tester.runAsync<Uint8List?>(() async {
    final ui.Image image = await layer.toImage(
      Offset.zero & logicalSize,
      pixelRatio: 2.0,
    );
    final ByteData? byteData =
        await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return byteData?.buffer.asUint8List();
  });
  if (pngBytes != null) {
    File(outputPathInTmp).writeAsBytesSync(pngBytes);
  }
}

void main() {
  HttpOverrides.global = null;
  setUp(() {
    HttpOverrides.global = null;
  });

  group('UI-P4 极速记账台极简分组白卡与真三级分类选择器门禁 (Suite #26)', () {
    testWidgets(
      '1. 真三级分类树双栏展开与三级可选门禁：左栏切大类右栏二级默认折叠、右侧独立单选圈直接选二级并回显、点击主体箭头原地展开选三级并回显完整路径、即时搜索与 3.0x 水平导轨零溢出',
      (WidgetTester tester) async {
        await tester.runAsync(_maybeLoadHostFontsForScreenshotCapture);
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _UiP4QuickAddHarness harness =
            (await tester.runAsync<_UiP4QuickAddHarness>(
          _UiP4QuickAddHarness.start,
        ))!;
        addTearDown(() => tester.runAsync(harness.dispose));

        await tester.pumpWidget(harness.buildApp());
        await tester.pumpAndSettle();

        // 打开分类选择器（初始尚未选定任何三级子项，验证二级全部默认折叠）
        await tester.tap(
          find.byKey(const ValueKey<String>('quick_add_category_row')),
        );
        await tester.pumpAndSettle();

        // ① 顶栏清爽搜索框与左栏一级导轨存在，绝无旧版拗口「（直接选此大类）」文案
        expect(find.text('选择支出分类'), findsOneWidget);
        expect(find.text('搜索分类名称...'), findsOneWidget);
        expect(find.textContaining('直接选此大类'), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('fb_tree_picker_left_root_rail')),
          findsOneWidget,
        );

        // 点击左栏「餐饮」(100)，断言右栏呈现「选择「餐饮」全部」、二级「正餐」与「饮品」处于默认折叠态（三级「午餐」「晚餐」不可见）
        await tester.tap(
          find.byKey(const ValueKey<String>('fb_tree_l1_rail_100')),
        );
        await tester.pumpAndSettle();

        expect(find.text('选择「餐饮」全部'), findsOneWidget);
        expect(find.text('正餐'), findsOneWidget);
        expect(find.text('饮品'), findsOneWidget);
        expect(find.text('午餐'), findsNothing);
        expect(find.text('晚餐'), findsNothing);

        await _maybeCaptureViewportPng(
          tester,
          '/tmp/ui_p4_4a_category_l2_collapsed.png',
        );

        // ② 点击「正餐」右侧独立单选圈 (>= 44x44pt)：直接选中二级「正餐」(110)、关闭面板并在记账台回显「餐饮 / 正餐」
        final Finder l2DirectSelectRadio = find.byKey(
          const ValueKey<String>('fb_tree_l2_select_110'),
        );
        expect(l2DirectSelectRadio, findsOneWidget);
        final Size l2RadioSize = tester.getSize(l2DirectSelectRadio);
        expect(l2RadioSize.width, greaterThanOrEqualTo(44.0));
        expect(l2RadioSize.height, greaterThanOrEqualTo(44.0));

        await tester.tap(l2DirectSelectRadio);
        await tester.pumpAndSettle();

        // 面板已关闭，且记账台分类行回显「餐饮 / 正餐」
        expect(
          find.byKey(const ValueKey<String>('fb_tree_picker_left_root_rail')),
          findsNothing,
        );
        expect(harness.quickAddCubit.state.selectedPrimaryCategoryId, 110);
        expect(find.text('餐饮 / 正餐'), findsOneWidget);

        // ③ 再次打开分类选择器：因当前选中项为二级「正餐」而非三级子项，二级依然默认保持收起；
        //    点击「正餐」左中主体展开箭头 -> 原地顺滑展开三级「午餐」「晚餐」 -> 点选三级「午餐」并回显完整三级路径「餐饮 / 正餐 / 午餐」
        await tester.tap(
          find.byKey(const ValueKey<String>('quick_add_category_row')),
        );
        await tester.pumpAndSettle();
        expect(find.text('午餐'), findsNothing);

        await tester.tap(
          find.byKey(const ValueKey<String>('fb_tree_l2_toggle_110')),
        );
        await tester.pumpAndSettle();

        expect(find.text('午餐'), findsOneWidget);
        expect(find.text('晚餐'), findsOneWidget);

        await _maybeCaptureViewportPng(
          tester,
          '/tmp/ui_p4_4b_category_l3_expanded.png',
        );

        // 校验切换左栏一级大类（交通 -> 餐饮）时右侧所有二级恢复默认收起
        await tester.tap(
          find.byKey(const ValueKey<String>('fb_tree_l1_rail_200')),
        );
        await tester.pumpAndSettle();
        expect(find.text('公共交通'), findsOneWidget);
        expect(find.text('地铁'), findsNothing);

        await tester.tap(
          find.byKey(const ValueKey<String>('fb_tree_l1_rail_100')),
        );
        await tester.pumpAndSettle();
        expect(find.text('午餐'), findsNothing);

        // 展开「正餐」并点选三级「午餐」(111)
        await tester.tap(
          find.byKey(const ValueKey<String>('fb_tree_l2_toggle_110')),
        );
        await tester.pumpAndSettle();
        final Finder l3LunchRow = find.byKey(
          const ValueKey<String>('fb_tree_l3_row_111'),
        );
        expect(tester.getSize(l3LunchRow).height, greaterThanOrEqualTo(44.0));
        await tester.tap(l3LunchRow);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('fb_tree_picker_left_root_rail')),
          findsNothing,
        );
        expect(harness.quickAddCubit.state.selectedPrimaryCategoryId, 111);
        expect(find.text('餐饮 / 正餐 / 午餐'), findsOneWidget);

        // ④ UI-P7A 规格 4：即使初始选中项为三级子项「午餐」，重开面板时右栏所有二级分类亦严格默认收起，点击二级「正餐」才展开三级「午餐」
        await tester.tap(
          find.byKey(const ValueKey<String>('quick_add_category_row')),
        );
        await tester.pumpAndSettle();
        expect(find.text('午餐'), findsNothing);
        await tester.tap(
          find.byKey(const ValueKey<String>('fb_tree_l2_toggle_110')),
        );
        await tester.pumpAndSettle();
        expect(find.text('午餐'), findsOneWidget);

        await tester.enterText(
          find.byKey(
            const ValueKey<String>('fb_tree_picker_search_textfield'),
          ),
          '地铁',
        );
        await tester.pumpAndSettle();
        expect(find.text('交通 / 公共交通 / 地铁'), findsOneWidget);

        await tester.tap(find.text('交通 / 公共交通 / 地铁'));
        await tester.pumpAndSettle();
        expect(harness.quickAddCubit.state.selectedPrimaryCategoryId, 211);
        expect(find.text('交通 / 公共交通 / 地铁'), findsOneWidget);
      },
    );

    testWidgets(
      '2. 极速记账台极简秩序美学与几何门禁：纯三态滑轨剔除收益（编辑历史收益单 100% 保真）、0 值净额零占位、删除重复金额回显条、单色分组白卡零彩色药丸与 36+12 键盘 = / 完成入账动态切换',
      (WidgetTester tester) async {
        await tester.runAsync(_maybeLoadHostFontsForScreenshotCapture);
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _UiP4QuickAddHarness harness =
            (await tester.runAsync<_UiP4QuickAddHarness>(
          _UiP4QuickAddHarness.start,
        ))!;
        addTearDown(() => tester.runAsync(harness.dispose));

        await tester.pumpWidget(harness.buildApp());
        await tester.pumpAndSettle();

        final Finder editorHost = find.byType(StableEditorHost);
        expect(editorHost, findsOneWidget);

        // ① 顶栏无框关闭 × 与无框「暂存」热区均 >= 44x44pt，居中静默呈现账本名，公开新建分段控制器仅含「支出 / 收入 / 转账」（不含「收益」）
        final Finder closeBtn = find.byKey(
          const ValueKey<String>('stable_editor_collapse_btn'),
        );
        final Finder stashBtn = find.byKey(
          const ValueKey<String>('quick_add_stash_draft_btn'),
        );
        expect(tester.getSize(closeBtn).width, greaterThanOrEqualTo(44.0));
        expect(tester.getSize(closeBtn).height, greaterThanOrEqualTo(44.0));
        expect(tester.getSize(stashBtn).width, greaterThanOrEqualTo(44.0));
        expect(tester.getSize(stashBtn).height, greaterThanOrEqualTo(44.0));
        expect(find.text('张弛的默认账本'), findsOneWidget);

        final Finder modeSeg = find.byKey(
          const ValueKey<String>('editor_bill_type_segmented_control'),
        );
        expect(modeSeg, findsOneWidget);
        expect(
          find.descendant(of: modeSeg, matching: find.text('支出')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: modeSeg, matching: find.text('收入')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: modeSeg, matching: find.text('转账')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: modeSeg, matching: find.text('收益')),
          findsNothing,
        );

        // ② 首屏默认态几何与极简秩序断言：
        //    - discount==0 && fee==0 时绝不渲染任何「原价 ¥0.00」恒等式文字
        //    - 数字键盘内绝不出现第二个 0.00 [=] 重复金额回显框
        //    - 「更多选项」默认处于单行紧凑折叠态，高级开关与标签行默认收起
        //    - 彻底清零散装彩色药丸（ChoiceChip / FilterChip / ActionChip / FbQuickTriggerChip / Wrap == 0）
        expect(find.textContaining('原价'), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('quick_add_live_equation_bar')),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(HigNumericKeypad),
            matching: find.text('0.00'),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byKey(
              const ValueKey<String>('quick_add_hero_amount_stage'),
            ),
            matching: find.text('0.00'),
          ),
          findsOneWidget,
        );

        final Finder moreOptionsTile = find.byKey(
          const ValueKey<String>('quick_add_more_options_tile'),
        );
        expect(moreOptionsTile, findsOneWidget);
        expect(tester.getSize(moreOptionsTile).height, lessThanOrEqualTo(58.0));
        expect(
          find.byKey(const ValueKey<String>('quick_add_tags_row')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('quick_add_confirm_switch_row')),
          findsNothing,
        );

        expect(
          find.descendant(of: editorHost, matching: find.byType(ChoiceChip)),
          findsNothing,
        );
        expect(
          find.descendant(of: editorHost, matching: find.byType(FilterChip)),
          findsNothing,
        );
        expect(
          find.descendant(of: editorHost, matching: find.byType(ActionChip)),
          findsNothing,
        );
        expect(
          find.descendant(
            of: editorHost,
            matching: find.byType(FbQuickTriggerChip),
          ),
          findsNothing,
        );
        expect(
          find.descendant(of: editorHost, matching: find.byType(Wrap)),
          findsNothing,
        );

        await _maybeCaptureViewportPng(
          tester,
          '/tmp/ui_p4_1_default_collapsed.png',
        );

        // ③ 算式输入与一体化四列数字键盘联动：输入 36+12 时右下角主操作键动态变为 "="；点击 "=" 原地求值为 48.00 并切换回「完成入账」
        for (final String k in <String>['3', '6', '+', '1', '2']) {
          final Finder keyFinder = find.byKey(
            ValueKey<String>('keypad_key_$k'),
          );
          expect(tester.getSize(keyFinder).width, greaterThanOrEqualTo(48.0));
          expect(tester.getSize(keyFinder).height, greaterThanOrEqualTo(48.0));
          await tester.tap(keyFinder);
          await tester.pump();
        }
        await tester.pumpAndSettle();

        final Finder commitKey = find.byKey(
          const ValueKey<String>('keypad_key_commit'),
        );
        expect(
          find.descendant(of: commitKey, matching: find.text('=')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: commitKey, matching: find.text('完成入账')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('quick_add_hero_evaluated_amount')),
          findsOneWidget,
        );

        await _maybeCaptureViewportPng(
          tester,
          '/tmp/ui_p4_3_formula_input.png',
        );

        // 点击右下角 "=" 完成求值 -> 唯一大字号金额台更新为 48.00，主操作键恢复为「完成入账」
        await tester.tap(commitKey);
        await tester.pumpAndSettle();

        expect(harness.quickAddCubit.state.mainExpression, equals('48.00'));
        expect(
          find.descendant(
            of: find.byKey(
              const ValueKey<String>('quick_add_hero_amount_stage'),
            ),
            matching: find.text('48.00'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: commitKey, matching: find.text('完成入账')),
          findsOneWidget,
        );

        // ④ 点击「更多选项」渐进展开白卡：标签、交易对象、成员、优惠与手续费、多分类拆分 Switch、关联报销/借贷单、已确认 Switch、计入统计 Switch 全单色分组行
        // 先收起键盘以便完整观察并截图「更多选项」展开白卡
        await tester.tap(
          find.byKey(const ValueKey<String>('quick_add_collapse_keypad_btn')),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(moreOptionsTile);
        await tester.pumpAndSettle();
        await tester.tap(moreOptionsTile);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('quick_add_tags_row')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('quick_add_payee_row')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('quick_add_members_row')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('quick_add_extras_row')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('quick_add_split_switch_row')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('quick_add_bind_order_row')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('quick_add_confirm_switch_row')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('quick_add_include_switch_row')),
          findsOneWidget,
        );
        // 展开态依旧 0 枚散装彩色药丸
        expect(
          find.descendant(
            of: editorHost,
            matching: find.byType(FbQuickTriggerChip),
          ),
          findsNothing,
        );

        await _maybeCaptureViewportPng(
          tester,
          '/tmp/ui_p4_2_more_options_expanded.png',
        );

        // 启用非零优惠 (8.00) 时才渐进显现精简净额摘要「原价 ... · 优惠 ... · 实扣 ...」
        harness.quickAddCubit.setDiscountDraft(
          expression: '8',
          categoryId: 110,
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('quick_add_live_equation_bar')),
          findsOneWidget,
        );
        expect(find.textContaining('原价'), findsOneWidget);
        expect(find.textContaining('实扣'), findsOneWidget);

        // 点击「关联报销 / 借贷单」弹出清爽单色底部选择面板（无内联紫框药丸）
        final Finder bindOrderRow = find.byKey(
          const ValueKey<String>('quick_add_bind_order_row'),
        );
        await tester.scrollUntilVisible(
          bindOrderRow,
          60.0,
          scrollable: find
              .descendant(
                of: find.byKey(
                  const ValueKey<String>('stable_editor_form_scroll'),
                ),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          await tester.tap(bindOrderRow);
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 180));
        });
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('quick_add_order_binding_sheet')),
          findsOneWidget,
        );
        expect(find.text('报销单'), findsOneWidget);
        expect(find.text('债权单'), findsOneWidget);
        expect(find.text('债务单'), findsOneWidget);
        expect(find.text('12月差旅报销单 (#701)'), findsOneWidget);

        // 点选 READY 状态单据 -> 自动绑定首个合法动作 ADVANCE (billType=7)、关闭面板并在记账台回填单据名
        await tester.runAsync(() async {
          await tester.tap(
            find.byKey(
              const ValueKey<String>('quick_add_select_order_opt_701'),
            ),
          );
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 180));
        });
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('quick_add_order_binding_sheet')),
          findsNothing,
        );
        expect(harness.quickAddCubit.state.orderContext?.orderId, equals(701));
        expect(
          harness.quickAddCubit.state.orderAction?.actionCode,
          equals('ADVANCE'),
        );
        expect(harness.quickAddCubit.state.billType, equals(7));
        expect(find.text('12月差旅报销单 (#701)'), findsOneWidget);

        // 再次打开关联单据面板并点击「不关联单据（解除当前关联）」-> 干净退回普通支出 (billType=1)
        await tester.scrollUntilVisible(
          bindOrderRow,
          60.0,
          scrollable: find
              .descendant(
                of: find.byKey(
                  const ValueKey<String>('stable_editor_form_scroll'),
                ),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          await tester.tap(bindOrderRow);
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 180));
        });
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(
            const ValueKey<String>('quick_add_sheet_unbind_order_row'),
          ),
        );
        await tester.pumpAndSettle();
        expect(harness.quickAddCubit.state.orderContext, isNull);
        expect(harness.quickAddCubit.state.billType, equals(1));

        // ⑤ 切换至「转账」模式：卡片一前两行平滑切换为「转出账户」「转入账户」及无框对调按钮
        await tester.ensureVisible(modeSeg);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(of: modeSeg, matching: find.text('转账')),
        );
        await tester.pumpAndSettle();
        expect(harness.quickAddCubit.state.billType, equals(3));
        expect(
          find.byKey(
            const ValueKey<String>('quick_add_transfer_dual_account_card'),
          ),
          findsOneWidget,
        );
        final Finder swapBtn = find.byKey(
          const ValueKey<String>('quick_add_swap_transfer_accounts_btn'),
        );
        expect(tester.getSize(swapBtn).width, greaterThanOrEqualTo(44.0));
        expect(tester.getSize(swapBtn).height, greaterThanOrEqualTo(44.0));

        // ⑥ 历史 BillType.profit(5) 编辑/复制领域契约 100% 完好保留，顶栏呈现只读标题「编辑理财收益」
        final FortuneBillDto historicalProfitBill = FortuneBillDto(
          billId: 7701,
          bookId: 201,
          title: '稳健理财收益',
          tradeTime: '2026-12-20 10:00:00',
          billType: 5,
          accountId: 101,
          accountName: '招行储蓄卡',
          amount: DecimalMoney.parse('128.60'),
          confirm: false,
          categoryAmountPair: <BillCategoryAmountDto>[
            BillCategoryAmountDto(
              categoryId: 510,
              categoryName: '投资分红',
              amount: DecimalMoney.parse('128.60'),
            ),
          ],
        );
        await tester.runAsync(
          () => harness.quickAddCubit.enterEditExisting(historicalProfitBill),
        );
        await tester.pumpAndSettle();
        expect(harness.quickAddCubit.state.billType, equals(5));
        expect(find.text('编辑理财收益'), findsOneWidget);
      },
    );

    testWidgets(
      '3. 360x780 @ 3.0x 极限无障碍大字阶门禁：极速记账台（折叠态/展开态）与三级分类选择器水平一级导轨 0px 布局溢出',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 3.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });

        final _UiP4QuickAddHarness harness =
            (await tester.runAsync<_UiP4QuickAddHarness>(
          _UiP4QuickAddHarness.start,
        ))!;
        addTearDown(() => tester.runAsync(harness.dispose));

        await tester.pumpWidget(harness.buildApp());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // 展开「更多选项」白卡在 360x780 @ 3.0x 下零溢出
        final Finder moreTile = find.byKey(
          const ValueKey<String>('quick_add_more_options_tile'),
        );
        await tester.ensureVisible(moreTile);
        await tester.pumpAndSettle();
        await tester.tap(moreTile);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // 预设选中一级大类「餐饮」(100)，打开三级分类选择器：>= 2.0x 自动切换顶部水平一级大类导轨，展开二级「正餐」露出三级「午餐」零溢出
        harness.quickAddCubit.selectPrimaryCategory(100);
        await tester.pumpAndSettle();
        final Finder categoryRow = find.byKey(
          const ValueKey<String>('quick_add_category_row'),
        );
        await tester.ensureVisible(categoryRow);
        await tester.pumpAndSettle();
        await tester.tap(categoryRow);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(
            const ValueKey<String>('fb_tree_picker_top_horizontal_rail'),
          ),
          findsOneWidget,
        );

        final Finder toggleL2 = find.byKey(
          const ValueKey<String>('fb_tree_l2_toggle_110'),
        );
        await tester.ensureVisible(toggleL2);
        await tester.pumpAndSettle();
        await tester.tap(toggleL2);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.text('午餐'),
          120.0,
          scrollable: find.descendant(
            of: find.byKey(
              const ValueKey<String>('fb_tree_picker_split_right_list'),
            ),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('午餐'), findsOneWidget);
      },
    );
  });
}

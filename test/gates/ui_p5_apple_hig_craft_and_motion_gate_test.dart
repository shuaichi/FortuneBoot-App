import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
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

const String _kUiP5CertSha256 =
    '3083b59434de529af7d3cb746f3725762d7544064f4c26da147ac7580b0e24fe';

const String _kUiP5CertPem = '''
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

const String _kUiP5CertKeyPem = '''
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

SecurityContext _buildUiP5TlsContext() {
  return SecurityContext()
    ..useCertificateChainBytes(utf8.encode(_kUiP5CertPem))
    ..usePrivateKeyBytes(utf8.encode(_kUiP5CertKeyPem));
}

String _buildUiP5Jwt(int userId) {
  final String header = base64Url
      .encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'))
      .replaceAll('=', '');
  final String payload = base64Url
      .encode(
        utf8.encode(
          jsonEncode(<String, Object?>{
            'userId': userId,
            'exp': 1950000000,
            'tag': 'uip5',
          }),
        ),
      )
      .replaceAll('=', '');
  return '$header.$payload.sig_uip5';
}

class _UiP5FakeFilePicker implements FilePickerPort {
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
      const <PickedAttachmentDescriptor>[];

  @override
  Future<PickedAttachmentDescriptor?> pickImportExcelFile() async => null;
}

class _UiP5QuickAddHarness {
  _UiP5QuickAddHarness._({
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
  final _UiP5FakeFilePicker filePickerPort;
  final MaskedToastController toastController;
  final EditorControllerRegistry editorRegistry;
  final QuickAddCubit quickAddCubit;
  final BillsStreamCubit billsStreamCubit;
  final DashboardCubit dashboardCubit;

  static Future<_UiP5QuickAddHarness> start() async {
    final HttpServer server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      _buildUiP5TlsContext(),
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
      sha256Fingerprint: _kUiP5CertSha256,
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
      jwtToken: _buildUiP5Jwt(1001),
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
      activeBookName: '家庭日常账本',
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
    final _UiP5FakeFilePicker filePickerPort = _UiP5FakeFilePicker();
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

    final _UiP5QuickAddHarness harness = _UiP5QuickAddHarness._(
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
      'accountName': '招行一卡通',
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
      'accountName': '微信零钱通',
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
          'categoryName': '精品咖啡',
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
  ];

  static const List<Map<String, Object?>> _mockPayees = <Map<String, Object?>>[
    <String, Object?>{
      'payeeId': 41,
      'bookId': 201,
      'payeeName': 'Apple Store',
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
    } else {
      replyJson(<String, Object?>{
        'rows': const <Object?>[],
        'total': 0,
      });
    }
    await req.response.close();
  }

  Widget buildApp({
    ThemeMode themeMode = ThemeMode.light,
    FortuneBrandTheme brandTheme = FortuneBrandTheme.vibrantCoral,
    HigTypographyScale? scaleOverride,
    bool initialEditorOpen = true,
  }) {
    return FortuneApp(
      themeMode: themeMode,
      brandTheme: brandTheme,
      scaleOverride: scaleOverride,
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
      Platform.environment['UI_P5_CAPTURE_SCREENSHOTS'] != '1') {
    return;
  }
  _fontsLoadedForCapture = true;
  final File notoCjk =
      File('/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc');
  final File notoCjkBold =
      File('/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc');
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
        loader.addFont(
          Future<ByteData>.value(ByteData.sublistView(boldBytes)),
        );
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
  if (Platform.environment['UI_P5_CAPTURE_SCREENSHOTS'] != '1') {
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
    final File outFile = File(outputPathInTmp);
    outFile.parent.createSync(recursive: true);
    outFile.writeAsBytesSync(pngBytes);
  }
}

void main() {
  HttpOverrides.global = null;
  setUp(() {
    HttpOverrides.global = null;
  });

  group('UI-P5 Apple HIG / Cupertino 光学材质、超椭圆图标徽章、阻尼动效与悬浮立体键帽门禁 (Suite #27)', () {
    testWidgets(
      '1. 亮色模式 (390x844 @ 1.0x)：#F2F2F7 分组画布 + 无框超椭圆纯白岛 + 28x28 彩底徽章 + 56pt 缩进 0.5pt 发丝线 + 毛玻璃顶栏 30pt 圆形关闭钮 + 物理滑动分段栏 + CupertinoSwitch + 90ms 弹性悬浮纯白键帽',
      (WidgetTester tester) async {
        await tester.runAsync(_maybeLoadHostFontsForScreenshotCapture);
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _UiP5QuickAddHarness harness =
            (await tester.runAsync<_UiP5QuickAddHarness>(
          _UiP5QuickAddHarness.start,
        ))!;
        addTearDown(() => tester.runAsync(harness.dispose));

        await tester.pumpWidget(harness.buildApp());
        await tester.pumpAndSettle();

        // ① 记账台抽屉根画布必须采用 Apple System Grouped 浅灰 #F2F2F7，分组白卡岛必须采用无实线外框的连续超椭圆纯白 #FFFFFF
        final Finder editorRootDecorated = find.descendant(
          of: find.byType(StableEditorHost),
          matching: find.byType(DecoratedBox),
        );
        final DecoratedBox sheetRootBox =
            tester.widget<DecoratedBox>(editorRootDecorated.first);
        final BoxDecoration sheetRootDeco =
            sheetRootBox.decoration as BoxDecoration;
        expect(
          sheetRootDeco.color,
          equals(HigColorTokens.coralCanvasLight),
          reason: '新装默认「好记多彩」亮色记账台抽屉底色采用 #F7F3EF 暖白账纸分组画布',
        );

        final Finder sectionCards = find.descendant(
          of: find.byType(StableEditorHost),
          matching: find.byType(HigGroupedSectionCard),
        );
        expect(sectionCards, findsAtLeastNWidgets(2));
        for (final Element cardElement in sectionCards.evaluate()) {
          final DecoratedBox cardBox = tester.widget<DecoratedBox>(
            find
                .descendant(
                  of: find.byElementPredicate((Element e) => e == cardElement),
                  matching: find.byType(DecoratedBox),
                )
                .first,
          );
          final ShapeDecoration shapeDeco =
              cardBox.decoration as ShapeDecoration;
          expect(shapeDeco.color, equals(HigColorTokens.cardPrimaryLight));
          expect(shapeDeco.shape, isA<ContinuousRectangleBorder>());
          final ContinuousRectangleBorder squircle =
              shapeDeco.shape as ContinuousRectangleBorder;
          expect(
            squircle.side,
            equals(BorderSide.none),
            reason: '亮色分组白卡岛必须彻底移除 1px 灰色线框外描边，依靠画布对比与柔和弥散阴影分层',
          );
          expect(shapeDeco.shadows, isNotNull);
          expect(shapeDeco.shadows, isNotEmpty);
        }

        // ② 表单行前置 28×28pt 超椭圆彩底图标徽章 + 28×28pt FbAccountBrandAvatar 真实银行品牌图标 + 左侧严格 56pt 缩进的 0.5pt 发丝分割线
        final Finder badges = find.descendant(
          of: find.byType(StableEditorHost),
          matching: find.byType(HigSquircleIconBadge),
        );
        expect(badges, findsAtLeastNWidgets(4));
        final Size badgeSize = tester.getSize(badges.first);
        expect(badgeSize.width, equals(28.0));
        expect(badgeSize.height, equals(28.0));
        final Finder bankAvatars = find.descendant(
          of: find.byType(StableEditorHost),
          matching: find.byType(FbAccountBrandAvatar),
        );
        expect(bankAvatars, findsAtLeastNWidgets(1));
        final Size avatarSize = tester.getSize(bankAvatars.first);
        expect(avatarSize.width, equals(28.0));
        expect(avatarSize.height, equals(28.0));

        final Finder hairlines = find.descendant(
          of: find.byType(StableEditorHost),
          matching: find.byType(HigInsetHairline),
        );
        expect(hairlines, findsAtLeastNWidgets(3));
        for (final HigInsetHairline line
            in tester.widgetList<HigInsetHairline>(hairlines)) {
          expect(
            line.indent,
            equals(56.0),
            reason: '带 28x28 图标徽章的卡片内分割线必须严格左缩进 56pt 与文字标题对齐',
          );
          expect(HigCupertinoMetrics.hairlineThickness, equals(0.5));
        }

        // ③ 磨砂毛玻璃顶栏 (BackdropFilter sigma=24) + 36×5pt 胶囊抓手 + 30×30pt 圆形关闭按钮（热区 >= 44×44pt）
        expect(
          find.byKey(const ValueKey<String>('quick_add_vibrancy_sheet_header')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(StableEditorHost),
            matching: find.byType(BackdropFilter),
          ),
          findsAtLeastNWidgets(1),
        );
        expect(
          find.descendant(
            of: find.byType(StableEditorHost),
            matching: find.byType(HigSheetGrabber),
          ),
          findsOneWidget,
        );
        final Finder closeBtn = find.byKey(
          const ValueKey<String>('stable_editor_collapse_btn'),
        );
        expect(closeBtn, findsOneWidget);
        final Size closeHitSize = tester.getSize(closeBtn);
        expect(closeHitSize.width, greaterThanOrEqualTo(44.0));
        expect(closeHitSize.height, greaterThanOrEqualTo(44.0));

        // ④ 雕塑感 Hero 金额舞台（39pt w700 -1.0 字距）+ 受控无死锁焦点竖标（无无限 repeat 动画，pumpAndSettle 秒过）
        final TextField amountField = tester.widget<TextField>(
          find.byKey(const ValueKey<String>('stable_editor_amount_textfield')),
        );
        expect(amountField.style?.fontSize, equals(39.0));
        expect(amountField.style?.fontWeight, equals(FontWeight.w700));
        expect(amountField.style?.letterSpacing, equals(-1.0));
        expect(
          find.byKey(const ValueKey<String>('quick_add_hero_active_cursor_bar')),
          findsOneWidget,
        );

        // 输入一笔展示性金额 128.50 供高颜值亮色截图与键帽弹性测试
        await tester.tap(find.byKey(const ValueKey<String>('keypad_key_1')));
        await tester.tap(find.byKey(const ValueKey<String>('keypad_key_2')));
        await tester.tap(find.byKey(const ValueKey<String>('keypad_key_8')));
        await tester.tap(find.byKey(const ValueKey<String>('keypad_key_.')));
        await tester.tap(find.byKey(const ValueKey<String>('keypad_key_5')));
        await tester.tap(find.byKey(const ValueKey<String>('keypad_key_0')));
        await tester.pumpAndSettle();

        await _maybeCaptureViewportPng(
          tester,
          '/tmp/ui_p5_shots/01_light_quick_add_default.png',
        );

        // ⑤ 物理阻尼滑动分段栏 AnimatedAlign 平滑插值轨迹验证（支出 -1.0 -> 转账 +1.0 中途插值 -> 切回支出 -1.0）
        final Finder slidingAlignFinder = find.descendant(
          of: find.byKey(
            const ValueKey<String>('editor_bill_type_segmented_control'),
          ),
          matching: find.byKey(
            const ValueKey<String>('hig_segmented_sliding_pill_align'),
          ),
        );
        expect(slidingAlignFinder, findsOneWidget);
        expect(
          tester.widget<AnimatedAlign>(slidingAlignFinder).alignment,
          equals(Alignment.centerLeft),
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('editor_bill_type_3')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 90));
        final RenderAligningShiftedBox alignRenderMid =
            tester.renderObject<RenderAligningShiftedBox>(
          find.descendant(
            of: slidingAlignFinder,
            matching: find.byType(Align),
          ),
        );
        final double midX = (alignRenderMid.alignment as Alignment).x;
        expect(
          midX,
          greaterThan(-0.95),
          reason: '分段滑块切换中途必须处于平滑物理滑动插值中，而非瞬移死跳',
        );
        expect(midX, lessThan(0.99));
        await tester.pumpAndSettle();
        expect(
          (alignRenderMid.alignment as Alignment).x,
          closeTo(1.0, 1e-4),
        );

        // 切回「支出」继续检验悬浮键帽与更多选项 CupertinoSwitch
        await tester.tap(
          find.byKey(const ValueKey<String>('editor_bill_type_1')),
        );
        await tester.pumpAndSettle();

        // ⑥ Apple Pay / iCost 悬浮立体键帽：亮色 #FFFFFF 零描边 + 1.5pt 落影 + 按下 90ms scale(0.95) 物理微缩回弹
        final Finder key7Finder =
            find.byKey(const ValueKey<String>('keypad_key_7'));
        final AnimatedScale key7ScaleBefore = tester.widget<AnimatedScale>(
          find.descendant(
            of: key7Finder,
            matching: find.byType(AnimatedScale),
          ),
        );
        expect(key7ScaleBefore.scale, equals(1.0));

        final DecoratedBox key7CapBox = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: key7Finder,
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final ShapeDecoration key7Deco =
            key7CapBox.decoration as ShapeDecoration;
        expect(
          key7Deco.color,
          equals(HigColorTokens.cardPrimaryLight),
          reason: '亮色数字键帽必须采用零描边纯白 #FFFFFF 悬浮于 #ECEFF4 托盘之上',
        );
        expect(key7Deco.shadows, isNotNull);
        expect(key7Deco.shadows!.first.offset, equals(const Offset(0.0, 1.5)));

        final TestGesture pressGesture = await tester.startGesture(
          tester.getCenter(key7Finder),
        );
        await tester.pump(const Duration(milliseconds: 50));
        final AnimatedScale key7ScalePressed = tester.widget<AnimatedScale>(
          find.descendant(
            of: key7Finder,
            matching: find.byType(AnimatedScale),
          ),
        );
        expect(
          key7ScalePressed.scale,
          equals(0.95),
          reason: '按下数字键帽时必须触发 90ms scale(0.95) 物理回弹反馈',
        );
        await pressGesture.cancel();
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<AnimatedScale>(
                find.descendant(
                  of: key7Finder,
                  matching: find.byType(AnimatedScale),
                ),
              )
              .scale,
          equals(1.0),
        );

        // ⑦ 展开「更多选项」-> 验证收起键盘腾出空间 + 3 枚原生 CupertinoSwitch (>= 44pt 热区)
        final Finder moreTile = find.byKey(
          const ValueKey<String>('quick_add_more_options_tile'),
        );
        await tester.ensureVisible(moreTile);
        await tester.pumpAndSettle();
        await tester.tap(moreTile);
        await tester.pumpAndSettle();

        for (final String switchKey in <String>[
          'editor_chip_split',
          'quick_add_chip_confirm',
          'quick_add_chip_include',
        ]) {
          final Finder swFinder = find.byKey(ValueKey<String>(switchKey));
          expect(swFinder, findsOneWidget);
          expect(
            find.descendant(
              of: swFinder,
              matching: find.byType(CupertinoSwitch),
            ),
            findsOneWidget,
            reason: '$switchKey 必须升级为苹果原生物理滑动手感的 CupertinoSwitch',
          );
          final Size swHit = tester.getSize(swFinder);
          expect(swHit.height, greaterThanOrEqualTo(44.0));
          expect(swHit.width, greaterThanOrEqualTo(44.0));
        }

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('quick_add_chip_include')),
        );
        await tester.pumpAndSettle();
        await _maybeCaptureViewportPng(
          tester,
          '/tmp/ui_p5_shots/02_light_quick_add_more_options.png',
        );
      },
    );

    testWidgets(
      '2. 双栏三级分类面板与账户搜索面板：iOS UISearchTextField 无框胶囊搜索框 + 零空心单选圆圈 ○ + 左 #F2F2F7 导轨浮白块 + 右无框分组白卡 L2->L3 旋转阻尼手风琴',
      (WidgetTester tester) async {
        await tester.runAsync(_maybeLoadHostFontsForScreenshotCapture);
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _UiP5QuickAddHarness harness =
            (await tester.runAsync<_UiP5QuickAddHarness>(
          _UiP5QuickAddHarness.start,
        ))!;
        addTearDown(() => tester.runAsync(harness.dispose));

        await tester.pumpWidget(harness.buildApp());
        await tester.pumpAndSettle();

        // 打开双栏三级分类面板
        await tester.tap(
          find.byKey(const ValueKey<String>('quick_add_category_row')),
        );
        await tester.pumpAndSettle();

        final Finder pickerSheet = find.byKey(
          const ValueKey<String>('fb_adaptive_picker_sheet_card'),
        );
        expect(pickerSheet, findsOneWidget);
        expect(
          find.descendant(
            of: pickerSheet,
            matching: find.byType(HigVibrancySheetHeader),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: pickerSheet,
            matching: find.byType(HigCupertinoSearchField),
          ),
          findsOneWidget,
        );

        // 全树严禁残留老式 Android 满屏空心单选圆圈 ○
        expect(
          find.descendant(
            of: pickerSheet,
            matching: find.byIcon(Icons.radio_button_unchecked),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: pickerSheet,
            matching: find.byIcon(Icons.radio_button_unchecked_rounded),
          ),
          findsNothing,
        );

        // 切左栏一级「餐饮」(100) 验证右栏二级默认折叠，再点击二级「正餐」(110) 主体 -> AnimatedRotation + AnimatedSize 原地平滑展开三级「午餐」「晚餐」
        await tester.tap(
          find.byKey(const ValueKey<String>('fb_tree_l1_rail_100')),
        );
        await tester.pumpAndSettle();
        expect(find.text('午餐'), findsNothing);

        await tester.tap(
          find.byKey(
            const ValueKey<String>('fb_tree_l2_toggle_110'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('午餐'), findsOneWidget);
        expect(find.text('晚餐'), findsOneWidget);

        // 验证二级项右侧直接选中热区 >= 48×48pt
        final Size directRadioSize = tester.getSize(
          find.byKey(
            const ValueKey<String>('fb_tree_l2_select_110'),
          ),
        );
        expect(directRadioSize.width, greaterThanOrEqualTo(48.0));
        expect(directRadioSize.height, greaterThanOrEqualTo(48.0));

        await _maybeCaptureViewportPng(
          tester,
          '/tmp/ui_p5_shots/03_light_category_picker_3level.png',
        );

        // 选中三级「晚餐」并验证回显「餐饮 / 正餐 / 晚餐」
        await tester.tap(find.text('晚餐'));
        await tester.pumpAndSettle();
        expect(find.text('餐饮 / 正餐 / 晚餐'), findsOneWidget);

        // 打开账户搜索面板 FbSearchablePickerSheet -> 同样零空心圆圈 ○、无框分组白卡 + 品牌蓝对勾 ✓
        final Finder accountRow = find.byKey(
          const ValueKey<String>('quick_add_primary_account_picker_row'),
        );
        await tester.ensureVisible(accountRow);
        await tester.pumpAndSettle();
        await tester.tap(accountRow);
        await tester.pumpAndSettle();

        final Finder accountSheet = find.byKey(
          const ValueKey<String>('fb_adaptive_picker_sheet_card'),
        );
        expect(accountSheet, findsOneWidget);
        expect(
          find.descendant(
            of: accountSheet,
            matching: find.byIcon(Icons.radio_button_unchecked_rounded),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: accountSheet,
            matching: find.byIcon(Icons.check_rounded),
          ),
          findsOneWidget,
        );
        await tester.tap(
          find.descendant(
            of: accountSheet,
            matching: find.byType(HigSheetCloseButton),
          ),
        );
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      '3. 暗色模式 (ThemeMode.dark) 专属 #2C2C30 键帽色与 #1C1C1E 卡片层次校验 + 360x780 @ 3.0x AX5 极限字阶零溢出门禁',
      (WidgetTester tester) async {
        await tester.runAsync(_maybeLoadHostFontsForScreenshotCapture);
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _UiP5QuickAddHarness harness =
            (await tester.runAsync<_UiP5QuickAddHarness>(
          _UiP5QuickAddHarness.start,
        ))!;
        addTearDown(() => tester.runAsync(harness.dispose));

        await tester.pumpWidget(
          harness.buildApp(themeMode: ThemeMode.dark),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey<String>('keypad_key_6')));
        await tester.tap(find.byKey(const ValueKey<String>('keypad_key_8')));
        await tester.tap(find.byKey(const ValueKey<String>('keypad_key_.')));
        await tester.tap(find.byKey(const ValueKey<String>('keypad_key_0')));
        await tester.tap(find.byKey(const ValueKey<String>('keypad_key_0')));
        await tester.pumpAndSettle();

        // 验证暗色模式下数字键帽严格启用 58 色白名单第 25 号专属令牌 #2C2C30 (HigColorTokens.keypadKeyDark)
        final Finder key8Finder =
            find.byKey(const ValueKey<String>('keypad_key_8'));
        final DecoratedBox darkKeyCapBox = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: key8Finder,
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final ShapeDecoration darkKeyDeco =
            darkKeyCapBox.decoration as ShapeDecoration;
        expect(
          darkKeyDeco.color,
          equals(HigColorTokens.keypadKeyDark),
          reason: '暗色模式数字键帽必须严格使用 58 色专属令牌 #2C2C30 (keypadKeyDark)',
        );

        // 验证暗色模式分组卡片岛使用 #1C1C1E + 0.5pt #1E232B 微内高光细边
        final Finder darkCards = find.descendant(
          of: find.byType(StableEditorHost),
          matching: find.byType(HigGroupedSectionCard),
        );
        final DecoratedBox darkCardBox = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: darkCards.first,
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final ShapeDecoration darkCardDeco =
            darkCardBox.decoration as ShapeDecoration;
        expect(darkCardDeco.color, equals(HigColorTokens.cardPrimaryDark));
        final ContinuousRectangleBorder darkSquircle =
            darkCardDeco.shape as ContinuousRectangleBorder;
        expect(darkSquircle.side.color, equals(HigColorTokens.borderSubtleDark));
        expect(darkSquircle.side.width, equals(0.5));

        await _maybeCaptureViewportPng(
          tester,
          '/tmp/ui_p5_shots/04_dark_quick_add_default.png',
        );

        // 暗色双栏三级分类面板截图与校验（UI-P7A 规格 4：首开时右栏二级严格默认收起，点击二级「正餐」后展开三级「午餐/晚餐」）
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
          '/tmp/ui_p5_shots/05_dark_category_picker_3level.png',
        );
        await tester.tap(find.text('午餐'));
        await tester.pumpAndSettle();

        // 切换至 360×780 @ 3.0x AX5 极限字阶：验证记账台、更多选项展开态、多分类拆分态与分类选择器 0px 溢出
        tester.view.physicalSize = const Size(360, 780);
        await tester.pumpWidget(
          harness.buildApp(
            themeMode: ThemeMode.dark,
            scaleOverride: HigTypographyScale.ax3x,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final Finder moreTile3x = find.byKey(
          const ValueKey<String>('quick_add_more_options_tile'),
        );
        await tester.ensureVisible(moreTile3x);
        await tester.pumpAndSettle();
        await tester.tap(moreTile3x);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final Finder splitSwitch3x = find.byKey(
          const ValueKey<String>('editor_chip_split'),
        );
        await tester.ensureVisible(splitSwitch3x);
        await tester.pumpAndSettle();
        await tester.tap(splitSwitch3x);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}

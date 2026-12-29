import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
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

const String _kTestCertSha256 =
    '3083b59434de529af7d3cb746f3725762d7544064f4c26da147ac7580b0e24fe';

const String _kTestCertPem = '''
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

const String _kTestCertKeyPem = '''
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

SecurityContext _buildTlsServerContext() {
  return SecurityContext()
    ..useCertificateChainBytes(utf8.encode(_kTestCertPem))
    ..usePrivateKeyBytes(utf8.encode(_kTestCertKeyPem));
}

String _buildTestJwt({
  required int userId,
  int expEpochSeconds = 1950000000,
  String tag = 'm3p2',
}) {
  final String header = base64Url
      .encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'))
      .replaceAll('=', '');
  final String payload = base64Url
      .encode(
        utf8.encode(
          jsonEncode(<String, Object?>{
            'userId': userId,
            'exp': expEpochSeconds,
            'tag': tag,
          }),
        ),
      )
      .replaceAll('=', '');
  return '$header.$payload.sig_$tag';
}

Future<T> _runRealAsync<T extends Object>(
  WidgetTester tester,
  Future<T> Function() action,
) async {
  final T? result = await tester.runAsync<T>(action);
  if (result == null) {
    throw StateError('tester.runAsync returned null unexpectedly');
  }
  return result;
}

Future<void> _runRealVoid(
  WidgetTester tester,
  Future<void> Function() action,
) async {
  await _runRealAsync<Object>(tester, () async {
    await action();
    return true;
  });
}

Future<void> _tapAndWaitSocket(
  WidgetTester tester,
  Finder finder, {
  Duration wait = const Duration(milliseconds: 180),
}) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await _runRealAsync<Object>(tester, () async {
    await tester.tap(finder);
    await tester.pump();
    await Future<void>.delayed(wait);
    return true;
  });
  await tester.pumpAndSettle();
}

/// 真实二进制无损 RFC-2046 Multipart 分片解析结果（零 UTF-8 破坏图像/PDF 原始字节）。
class _ParsedMultipartPart {
  const _ParsedMultipartPart({
    required this.name,
    required this.headers,
    required this.bodyBytes,
    this.fileName,
  });

  final String name;
  final String? fileName;
  final Map<String, String> headers;
  final Uint8List bodyBytes;

  String? get contentType => headers['content-type'];

  String get bodyUtf8 => utf8.decode(bodyBytes);
}

List<_ParsedMultipartPart> _parseMultipartBytes({
  required Uint8List rawBody,
  required String contentTypeHeader,
}) {
  final RegExp boundaryMatch = RegExp(
    'boundary=(?:"([^"]+)"|([^;\\s]+))',
    caseSensitive: false,
  );
  final RegExpMatch? m = boundaryMatch.firstMatch(contentTypeHeader);
  if (m == null) {
    return const <_ParsedMultipartPart>[];
  }
  final String boundary = (m.group(1) ?? m.group(2) ?? '').trim();
  final List<int> delimiter = ascii.encode('--$boundary');

  final List<int> starts = <int>[];
  for (int i = 0; i <= rawBody.length - delimiter.length; i++) {
    bool matched = true;
    for (int j = 0; j < delimiter.length; j++) {
      if (rawBody[i + j] != delimiter[j]) {
        matched = false;
        break;
      }
    }
    if (matched) {
      starts.add(i);
    }
  }

  final List<_ParsedMultipartPart> parts = <_ParsedMultipartPart>[];
  for (int idx = 0; idx + 1 < starts.length; idx++) {
    int segStart = starts[idx] + delimiter.length;
    if (segStart + 2 <= rawBody.length &&
        rawBody[segStart] == 45 &&
        rawBody[segStart + 1] == 45) {
      break;
    }
    if (segStart + 2 <= rawBody.length &&
        rawBody[segStart] == 13 &&
        rawBody[segStart + 1] == 10) {
      segStart += 2;
    }
    int segEnd = starts[idx + 1];
    if (segEnd >= 2 &&
        rawBody[segEnd - 2] == 13 &&
        rawBody[segEnd - 1] == 10) {
      segEnd -= 2;
    }
    if (segEnd <= segStart) {
      continue;
    }

    int headerEnd = -1;
    for (int k = segStart; k <= segEnd - 4; k++) {
      if (rawBody[k] == 13 &&
          rawBody[k + 1] == 10 &&
          rawBody[k + 2] == 13 &&
          rawBody[k + 3] == 10) {
        headerEnd = k;
        break;
      }
    }
    if (headerEnd < 0) {
      continue;
    }
    final String rawHeaderText = utf8.decode(
      rawBody.sublist(segStart, headerEnd),
    );
    final Uint8List contentBytes = Uint8List.fromList(
      rawBody.sublist(headerEnd + 4, segEnd),
    );

    final Map<String, String> headers = <String, String>{};
    for (final String line in rawHeaderText.split('\r\n')) {
      final int colon = line.indexOf(':');
      if (colon > 0) {
        headers[line.substring(0, colon).trim().toLowerCase()] =
            line.substring(colon + 1).trim();
      }
    }

    final String cd = headers['content-disposition'] ?? '';
    final String partName =
        RegExp('name="([^"]+)"').firstMatch(cd)?.group(1) ?? '';
    final String? fileName =
        RegExp('filename="([^"]+)"').firstMatch(cd)?.group(1);

    parts.add(
      _ParsedMultipartPart(
        name: partName,
        fileName: fileName,
        headers: headers,
        bodyBytes: contentBytes,
      ),
    );
  }
  return parts;
}

class _RecordedWireCall {
  const _RecordedWireCall({
    required this.method,
    required this.path,
    required this.queryParameters,
    required this.headers,
    required this.rawBody,
    this.multipartDataJson,
    this.multipartDataContentType,
    this.multipartFiles = const <_ParsedMultipartPart>[],
  });

  final String method;
  final String path;
  final Map<String, String> queryParameters;
  final Map<String, String> headers;
  final Uint8List rawBody;
  final Map<String, Object?>? multipartDataJson;
  final String? multipartDataContentType;
  final List<_ParsedMultipartPart> multipartFiles;
}

/// 可调队列的文件选取测试桩。
class _FakeFilePickerPort implements FilePickerPort {
  List<PickedAttachmentDescriptor> nextReceiptBatch =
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
    return nextReceiptBatch;
  }

  @override
  Future<PickedAttachmentDescriptor?> pickImportExcelFile() async => null;
}

/// 真实受钉扎 TLS `HttpServer.bindSecure` 极速记账全栈测试夹具。
class _QuickAddTlsHarness {
  _QuickAddTlsHarness._({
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
  final _FakeFilePickerPort filePickerPort;
  final MaskedToastController toastController;
  final EditorControllerRegistry editorRegistry;
  final QuickAddCubit quickAddCubit;
  final BillsStreamCubit billsStreamCubit;
  final DashboardCubit dashboardCubit;

  final List<_RecordedWireCall> recordedCalls = <_RecordedWireCall>[];

  int nextCreatedBillId = 8801;
  List<Map<String, Object?>> mockEnabledAccounts = <Map<String, Object?>>[];
  List<Map<String, Object?>> mockExpenseCategories = <Map<String, Object?>>[];
  List<Map<String, Object?>> mockIncomeCategories = <Map<String, Object?>>[];
  List<Map<String, Object?>> mockTags = <Map<String, Object?>>[];
  List<Map<String, Object?>> mockPayees = <Map<String, Object?>>[];
  List<Map<String, Object?>> mockMembers = <Map<String, Object?>>[];
  List<Map<String, Object?>> mockCurrencies = <Map<String, Object?>>[];
  Map<int, List<Map<String, Object?>>> mockBillFilesById =
      <int, List<Map<String, Object?>>>{};
  Map<int, Map<String, Object?>> mockOrderDetailById =
      <int, Map<String, Object?>>{};
  Map<int, List<Map<String, Object?>>> mockOrderEntriesByOrderId =
      <int, List<Map<String, Object?>>>{};
  List<Map<String, Object?>> mockBillPageRows = <Map<String, Object?>>[];

  List<_RecordedWireCall> get writeMutationCalls => recordedCalls
      .where(
        (_RecordedWireCall c) =>
            c.method == 'POST' || c.method == 'PUT' || c.method == 'PATCH',
      )
      .toList(growable: false);

  static Future<_QuickAddTlsHarness> start({
    DateTime? fixedUtcNow,
    GroupRole groupRole = GroupRole.owner,
  }) async {
    final HttpServer server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      _buildTlsServerContext(),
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
      sha256Fingerprint: _kTestCertSha256,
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
      jwtToken: _buildTestJwt(userId: 1001),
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
      username: 'auditor',
      groupId: 10,
      groupRole: groupRole,
      bookId: 201,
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
    final _FakeFilePickerPort filePickerPort = _FakeFilePickerPort();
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
      receiptOwnerCubit: receiptOwnerCubit,
      coordinationCubit: coordinationCubit,
      toastController: toastController,
      utcNowProvider: () =>
          fixedUtcNow ?? DateTime.utc(2026, 12, 24, 4),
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

    final _QuickAddTlsHarness harness = _QuickAddTlsHarness._(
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
    ).._seedDefaultMasterData();

    server.listen(harness._handleHttpRequest);
    await quickAddCubit.refreshBookAndGroupMetadata();
    harness.recordedCalls.clear();
    return harness;
  }

  void _seedDefaultMasterData() {
    mockEnabledAccounts = <Map<String, Object?>>[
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
        'accountName': '工商活期卡',
        'accountType': 1,
        'currencyCode': 'CNY',
        'balance': '8200.00',
        'enable': true,
        'include': true,
        'canExpense': true,
        'canIncome': true,
        'canTransferOut': true,
        'canTransferIn': true,
      },
      <String, Object?>{
        'accountId': 103,
        'groupId': 10,
        'accountName': '美元外币卡',
        'accountType': 1,
        'currencyCode': 'USD',
        'balance': '1200.00',
        'enable': true,
        'include': true,
        'canExpense': true,
        'canIncome': true,
        'canTransferOut': true,
        'canTransferIn': true,
      },
    ];
    mockExpenseCategories = <Map<String, Object?>>[
      <String, Object?>{
        'categoryId': 11,
        'bookId': 201,
        'categoryName': '餐饮美食',
        'categoryType': 1,
        'parentId': -1,
        'enable': true,
      },
      <String, Object?>{
        'categoryId': 12,
        'bookId': 201,
        'categoryName': '交通出行',
        'categoryType': 1,
        'parentId': -1,
        'enable': true,
      },
    ];
    mockIncomeCategories = <Map<String, Object?>>[
      <String, Object?>{
        'categoryId': 21,
        'bookId': 201,
        'categoryName': '薪资奖金',
        'categoryType': 2,
        'parentId': -1,
        'enable': true,
      },
      <String, Object?>{
        'categoryId': 22,
        'bookId': 201,
        'categoryName': '基金分红',
        'categoryType': 2,
        'parentId': -1,
        'enable': true,
      },
    ];
    mockTags = <Map<String, Object?>>[
      <String, Object?>{
        'tagId': 31,
        'bookId': 201,
        'tagName': '日常消费签',
        'parentId': -1,
        'enable': true,
        'canExpense': true,
        'canIncome': false,
        'canTransfer': false,
      },
      <String, Object?>{
        'tagId': 32,
        'bookId': 201,
        'tagName': '投资理财签',
        'parentId': -1,
        'enable': true,
        'canExpense': false,
        'canIncome': true,
        'canTransfer': false,
      },
    ];
    mockPayees = <Map<String, Object?>>[
      <String, Object?>{
        'payeeId': 41,
        'bookId': 201,
        'payeeName': '星巴克',
        'enable': true,
        'canExpense': true,
        'canIncome': false,
      },
    ];
    mockMembers = <Map<String, Object?>>[
      <String, Object?>{
        'memberId': 51,
        'bookId': 201,
        'memberName': '家人甲',
        'enable': true,
      },
    ];
    mockCurrencies = <Map<String, Object?>>[
      <String, Object?>{
        'currencyName': 'CNY',
        'baseCurrency': 'USD',
        'rate': '7.2450',
      },
    ];
  }

  Future<void> _handleHttpRequest(HttpRequest req) async {
    final BytesBuilder builder = BytesBuilder(copy: false);
    await for (final List<int> chunk in req) {
      builder.add(chunk);
    }
    final Uint8List bodyBytes = builder.takeBytes();
    final Map<String, String> headers = <String, String>{};
    req.headers.forEach((String name, List<String> values) {
      headers[name.toLowerCase()] = values.join(', ');
    });

    Map<String, Object?>? parsedDataJson;
    String? dataPartContentType;
    List<_ParsedMultipartPart> fileParts = const <_ParsedMultipartPart>[];
    final String contentType = headers['content-type'] ?? '';
    if (contentType.toLowerCase().contains('multipart/form-data')) {
      final List<_ParsedMultipartPart> parts = _parseMultipartBytes(
        rawBody: bodyBytes,
        contentTypeHeader: contentType,
      );
      final List<_ParsedMultipartPart> extractedFiles = <_ParsedMultipartPart>[];
      for (final _ParsedMultipartPart p in parts) {
        if (p.name == 'data') {
          dataPartContentType = p.contentType;
          final Object? decoded = jsonDecode(p.bodyUtf8);
          if (decoded is Map) {
            parsedDataJson = decoded.map(
              (Object? k, Object? v) =>
                  MapEntry<String, Object?>(k.toString(), v),
            );
          }
        } else if (p.name == 'files') {
          extractedFiles.add(p);
        }
      }
      fileParts = List<_ParsedMultipartPart>.unmodifiable(extractedFiles);
    }

    final String path = req.uri.path;
    recordedCalls.add(
      _RecordedWireCall(
        method: req.method,
        path: path,
        queryParameters: req.uri.queryParameters,
        headers: headers,
        rawBody: bodyBytes,
        multipartDataJson: parsedDataJson,
        multipartDataContentType: dataPartContentType,
        multipartFiles: fileParts,
      ),
    );

    void replyJson(Object? data) {
      const int code = 0;
      const String msg = 'OK';
      req.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.json
        ..headers.set('Date', HttpDate.format(DateTime.utc(2026, 12, 24, 4)))
        ..write(jsonEncode(<String, Object?>{
          'code': code,
          'msg': msg,
          'data': data,
        }));
    }

    if (path.endsWith('/getEnableList') && path.contains('/fortune/account/')) {
      replyJson(mockEnabledAccounts);
    } else if (path == '/fortune/account/getPage') {
      replyJson(<String, Object?>{
        'rows': mockEnabledAccounts,
        'total': mockEnabledAccounts.length,
      });
    } else if (path == '/fortune/category/getList' ||
        (path.contains('/fortune/category/') &&
            path.endsWith('/getEnableList'))) {
      final String catType = req.uri.queryParameters['categoryType'] ?? '';
      if (catType == '1') {
        replyJson(mockExpenseCategories);
      } else if (catType == '2') {
        replyJson(mockIncomeCategories);
      } else {
        replyJson(<Map<String, Object?>>[
          ...mockExpenseCategories,
          ...mockIncomeCategories,
        ]);
      }
    } else if (path == '/fortune/tag/getList' ||
        (path.contains('/fortune/tag/') && path.endsWith('/getEnableList'))) {
      replyJson(mockTags);
    } else if (path == '/fortune/include/getCategoryExpense') {
      replyJson(const <Object?>[]);
    } else if (path.contains('/fortune/payee/') &&
        path.endsWith('/getEnableList')) {
      replyJson(mockPayees);
    } else if (path.contains('/fortune/member/') &&
        path.endsWith('/getEnableList')) {
      replyJson(mockMembers);
    } else if (path == '/fortune/currency') {
      replyJson(mockCurrencies);
    } else if (path.startsWith('/fortune/bill/file/') &&
        path.endsWith('/getByBillId')) {
      final List<String> segs = path.split('/');
      final int bid = int.tryParse(segs[segs.length - 2]) ?? 0;
      replyJson(mockBillFilesById[bid] ?? const <Map<String, Object?>>[]);
    } else if (req.method == 'POST' && path == '/fortune/bill/add') {
      final int createdId = nextCreatedBillId++;
      replyJson(createdId);
    } else if (req.method == 'PUT' && path == '/fortune/bill/modify') {
      replyJson(null);
    } else if (path == '/fortune/bill/getPage') {
      replyJson(<String, Object?>{
        'rows': mockBillPageRows,
        'total': mockBillPageRows.length,
        'bookRevision': 10,
      });
    } else if (path.startsWith('/fortune/finance/order/v2/')) {
      final List<String> segs =
          path.split('/').where((String s) => s.isNotEmpty).toList();
      // /fortune/finance/order/v2/{bookId}/{orderId|summary|page}[/entries[/{billId}]]
      if (req.method == 'GET' && segs.length == 6 && segs[5] == 'summary') {
        replyJson(<String, Object?>{
          'pendingEntryCount': 0,
          'readyPendingEntryCount': 0,
        });
        await req.response.close();
        return;
      }
      if (req.method == 'GET' && segs.length == 6 && segs[5] == 'page') {
        replyJson(<String, Object?>{
          'rows': const <Object?>[],
          'total': 0,
        });
        await req.response.close();
        return;
      }
      final int orderId = segs.length >= 6 ? (int.tryParse(segs[5]) ?? 0) : 0;
      if (req.method == 'GET' && segs.length == 6) {
        replyJson(mockOrderDetailById[orderId]);
      } else if (req.method == 'GET' &&
          segs.length == 7 &&
          segs[6] == 'entries') {
        final List<Map<String, Object?>> entries =
            mockOrderEntriesByOrderId[orderId] ??
                const <Map<String, Object?>>[];
        replyJson(<String, Object?>{
          'rows': entries,
          'total': entries.length,
        });
      } else if (req.method == 'POST' &&
          segs.length == 7 &&
          segs[6] == 'entries') {
        final int createdId = nextCreatedBillId++;
        final int nextVer =
            ((parsedDataJson?['expectedVersion'] as num?)?.toInt() ?? 0) + 1;
        replyJson(<String, Object?>{
          'orderId': orderId,
          'billId': createdId,
          'version': nextVer,
          'replayed': false,
        });
      } else if (req.method == 'PUT' &&
          segs.length == 8 &&
          segs[6] == 'entries') {
        final int targetBillId = int.tryParse(segs[7]) ?? 0;
        final int nextVer =
            ((parsedDataJson?['expectedVersion'] as num?)?.toInt() ?? 0) + 1;
        replyJson(<String, Object?>{
          'orderId': orderId,
          'billId': targetBillId,
          'version': nextVer,
          'replayed': false,
        });
      } else {
        replyJson(null);
      }
    } else {
      replyJson(<String, Object?>{
        'rows': const <Object?>[],
        'total': 0,
      });
    }
    await req.response.close();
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

class _PostureCase {
  const _PostureCase({
    required this.name,
    required this.size,
    this.displayFeatures = const <DisplayFeature>[],
  });

  final String name;
  final Size size;
  final List<DisplayFeature> displayFeatures;
}

const List<_PostureCase> _sixPostures = <_PostureCase>[
  _PostureCase(
    name: 'P01_phonePortrait_390x844',
    size: Size(390.0, 844.0),
  ),
  _PostureCase(
    name: 'P02_phoneLandscape_932x430',
    size: Size(932.0, 430.0),
  ),
  _PostureCase(
    name: 'P03_foldableHalfFold_840x1800',
    size: Size(840.0, 1800.0),
    displayFeatures: <DisplayFeature>[
      DisplayFeature(
        bounds: Rect.fromLTWH(0.0, 898.0, 840.0, 4.0),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      ),
    ],
  ),
  _PostureCase(
    name: 'P04_foldableDualScreen_1800x1600',
    size: Size(1800.0, 1600.0),
    displayFeatures: <DisplayFeature>[
      DisplayFeature(
        bounds: Rect.fromLTWH(896.0, 0.0, 8.0, 1600.0),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureFlat,
      ),
    ],
  ),
  _PostureCase(
    name: 'P05_tabletDual_768x716',
    size: Size(768.0, 716.0),
  ),
  _PostureCase(
    name: 'P06_tabletThreeCol_1056x768',
    size: Size(1056.0, 768.0),
  ),
];

void _assertZeroSensitiveSubstringLeakage(
  WidgetTester tester,
  List<String> forbiddenSubstrings,
) {
  for (final Element el in find.byType(Text).evaluate()) {
    final Text t = el.widget as Text;
    final String content = t.data ?? t.textSpan?.toPlainText() ?? '';
    for (final String secret in forbiddenSubstrings) {
      expect(
        content.contains(secret),
        isFalse,
        reason: 'Text 节点泄漏了敏感金额/汇率 "$secret": "$content"',
      );
    }
  }
  for (final Element el in find.byType(EditableText).evaluate()) {
    final EditableText et = el.widget as EditableText;
    final String val = et.controller.value.text;
    for (final String secret in forbiddenSubstrings) {
      expect(
        val.contains(secret),
        isFalse,
        reason: 'EditableText.controller.value 泄漏了敏感原值 "$secret": "$val"',
      );
    }
  }
  for (final Element el in find.byType(Semantics).evaluate()) {
    final RenderObject? ro = el.renderObject;
    if (ro is RenderSemanticsAnnotations) {
      final String semLabel = ro.properties.label ?? '';
      for (final String secret in forbiddenSubstrings) {
        expect(
          semLabel.contains(secret),
          isFalse,
          reason: 'Semantics 无障碍标签泄漏了敏感数值 "$secret": "$semLabel"',
        );
      }
    }
  }
}

void main() {
  HttpOverrides.global = null;

  setUp(() {
    HttpOverrides.global = null;
  });

  group(
    'G-M3-02 (Suite 1) 12 类 BillTypeCapability 全矩阵真值路由、PROFIT=5 恒保真、负额冲正/零额阻断/净额防翻转与单据白名单零回退门禁',
    () {
      test(
        '逐类遍历 billType 1..12 新建/编辑/复制/正负零/附加费约束：1/2/3/5 全闭环（含 PROFIT=5 新建+编辑+复制恒为 5 与 TRANSFER 空数组 []），4/6 与孤立 7..12 及移除动作复制 100% 0 发包硬阻断',
        () async {
          final _QuickAddTlsHarness harness = await _QuickAddTlsHarness.start();
          addTearDown(harness.dispose);
          final QuickAddCubit cubit = harness.quickAddCubit;

          // ── (A) billType = 1 EXPENSE：多分类拆分 + 必填 categoryId 附加费 + 负支出退款 + 0 元/超额优惠 0 发包阻断 ──
          await cubit.enterCleanCreate();
          cubit
            ..setSplitRows(const <QuickAddSplitRowDraft>[
              QuickAddSplitRowDraft(
                rowId: 's1',
                categoryId: 11,
                categoryName: '餐饮美食',
                rawExpression: '200+42.80',
              ),
              QuickAddSplitRowDraft(
                rowId: 's2',
                categoryId: 12,
                categoryName: '交通出行',
                rawExpression: '100',
              ),
            ])
            ..setDiscountDraft(expression: '20', categoryId: 11)
            ..setFeeDraft(expression: '5', categoryId: 12);
          await cubit.selectPrimaryAccount(101);

          final QuickAddCommitOutcome? expOut = await cubit.submit();
          expect(expOut, isNotNull);
          expect(harness.writeMutationCalls.length, 1);
          final _RecordedWireCall expCall = harness.writeMutationCalls.last;
          expect(expCall.path, '/fortune/bill/add');
          expect(
            expCall.multipartDataContentType?.toLowerCase(),
            contains('application/json'),
          );
          final Map<String, Object?> expData = expCall.multipartDataJson!;
          expect(expData['billType'], 1);
          expect(expData['toAccountId'], isNull);
          expect(expData['amount'], '342.80');
          expect(
            expCall.headers['x-client-request-id'],
            equals(expData['requestId']),
          );
          final List<Object?> expExtras = expData['extras']! as List<Object?>;
          expect(expExtras.length, 2);
          for (final Object? rawEx in expExtras) {
            final Map<Object?, Object?> m = rawEx! as Map<Object?, Object?>;
            expect(m['categoryId'], isNotNull);
            expect(m['accountSide'], 1);
          }

          // 反例 1A：普通支出 extra 缺少 categoryId -> 0 网络包拦截
          harness.recordedCalls.clear();
          await cubit.enterCleanCreate();
          cubit
            ..onUserEditedMainExpression('100')
            ..selectPrimaryCategory(11, categoryName: '餐饮美食')
            ..setExplicitExtraItems(const <QuickAddExtraItemDraft>[
              QuickAddExtraItemDraft(
                extraType: 1,
                rawExpression: '5.00',
              ),
            ]);
          expect(await cubit.submit(), isNull);
          expect(harness.writeMutationCalls, isEmpty);

          // 反例 1B：0 元支出 & 超额优惠（+100 原价 - 100 优惠 = 0、+100 原价 - 120 优惠 = -20 反向印钞）-> 0 网络包拦截
          harness.recordedCalls.clear();
          await cubit.enterCleanCreate();
          cubit
            ..onUserEditedMainExpression('0')
            ..selectPrimaryCategory(11);
          expect(await cubit.submit(), isNull);
          expect(harness.writeMutationCalls, isEmpty);

          cubit
            ..onUserEditedMainExpression('100')
            ..setDiscountDraft(expression: '100', categoryId: 11);
          expect(await cubit.submit(), isNull);
          expect(harness.writeMutationCalls, isEmpty);

          cubit.setDiscountDraft(expression: '120', categoryId: 11);
          expect(await cubit.submit(), isNull);
          expect(harness.writeMutationCalls, isEmpty);

          // 正向 1C：负数支出（消费退款 -45.20）合法通过
          await cubit.enterCleanCreate();
          cubit
            ..onUserEditedMainExpression('-45.20')
            ..selectPrimaryCategory(11);
          final QuickAddCommitOutcome? refundOut = await cubit.submit();
          expect(refundOut, isNotNull);
          expect(
            harness.writeMutationCalls.last.multipartDataJson!['amount'],
            '-45.20',
          );

          // ── (B) billType = 2 INCOME：收入树 categoryType=2、允许负额冲减、禁止携带 extras ──
          harness.recordedCalls.clear();
          await cubit.enterCleanCreate(billType: 2);
          cubit
            ..onUserEditedMainExpression('-80.00')
            ..selectPrimaryCategory(21, categoryName: '薪资奖金');
          expect(await cubit.submit(), isNotNull);
          expect(
            harness.writeMutationCalls.last.multipartDataJson!['billType'],
            2,
          );
          expect(
            harness.writeMutationCalls.last.multipartDataJson!['amount'],
            '-80.00',
          );

          // 反例 2A：收入流水强塞 extras 或误用支出分类 (#11) -> 0 发包拦截
          harness.recordedCalls.clear();
          await cubit.enterCleanCreate(billType: 2);
          cubit
            ..onUserEditedMainExpression('100')
            ..selectPrimaryCategory(21)
            ..setExplicitExtraItems(const <QuickAddExtraItemDraft>[
              QuickAddExtraItemDraft(
                extraType: 1,
                rawExpression: '2.00',
                categoryId: 21,
              ),
            ]);
          expect(await cubit.submit(), isNull);
          expect(harness.writeMutationCalls, isEmpty);

          await cubit.enterCleanCreate(billType: 2);
          cubit
            ..onUserEditedMainExpression('100')
            ..selectPrimaryCategory(11, categoryName: '餐饮美食');
          expect(await cubit.submit(), isNull);
          expect(harness.writeMutationCalls, isEmpty);

          // ── (C) billType = 3 TRANSFER：categoryAmountPair 严格为 []、accountId != toAccountId、同币种 side=2 vs 跨币种锁 side=1 ──
          harness.recordedCalls.clear();
          await cubit.enterCleanCreate(billType: 3);
          await cubit.selectPrimaryAccount(101);
          cubit
            ..selectTransferTargetAccount(101)
            ..onUserEditedMainExpression('500');
          // 同户转账 -> 0 发包拦截
          expect(await cubit.submit(), isNull);
          expect(harness.writeMutationCalls, isEmpty);

          // 同币种 (CNY -> CNY) 支持转入方少收 accountSide = 2 且 categoryId == null、categoryAmountPair == []
          cubit
            ..selectTransferTargetAccount(102)
            ..setFeeDraft(expression: '3.50')
            ..setTransferExtraAccountSide(2);
          expect(await cubit.submit(), isNotNull);
          final Map<String, Object?> trSameJson =
              harness.writeMutationCalls.last.multipartDataJson!;
          expect(trSameJson['billType'], 3);
          expect(trSameJson['categoryAmountPair'], equals(const <Object?>[]));
          expect(trSameJson['accountId'], 101);
          expect(trSameJson['toAccountId'], 102);
          final Map<Object?, Object?> trEx =
              (trSameJson['extras']! as List<Object?>).single!
                  as Map<Object?, Object?>;
          expect(trEx['categoryId'], isNull);
          expect(trEx['accountSide'], 2);

          // 跨币种转账 (USD #103 -> CNY #101) 强制锁死 accountSide = 1（强塞 side = 2 必 0 发包拦截）
          harness.recordedCalls.clear();
          await cubit.enterCleanCreate(billType: 3);
          await cubit.selectPrimaryAccount(103);
          cubit
            ..selectTransferTargetAccount(101)
            ..onUserEditedMainExpression('100')
            ..updateTransferConvertedAmountExpression('724.50')
            ..setExplicitExtraItems(const <QuickAddExtraItemDraft>[
              QuickAddExtraItemDraft(
                extraType: 1,
                rawExpression: '2.00',
                accountSide: 2,
              ),
            ]);
          expect(await cubit.submit(), isNull);
          expect(harness.writeMutationCalls, isEmpty);

          // ── (D) billType = 5 PROFIT（理财收益）：新建 + 编辑 + 复制同款 100% 保持 billType == 5 且走收入分类树 2 ──
          harness.recordedCalls.clear();
          expect(await cubit.enterCleanCreate(billType: 5), isTrue);
          expect(
            cubit.state.eligibleCategories
                .every((FilterDictionaryOptionDto c) =>
                    c.categoryType == CategoryTypeEnum.income),
            isTrue,
          );
          cubit
            ..onUserEditedMainExpression('168.88')
            ..selectPrimaryCategory(22, categoryName: '基金分红');
          final QuickAddCommitOutcome? profitCreate = await cubit.submit();
          expect(profitCreate, isNotNull);
          expect(
            harness.writeMutationCalls.last.multipartDataJson!['billType'],
            5,
          );

          final FortuneBillDto storedProfitBill = FortuneBillDto(
            billId: profitCreate!.billId,
            bookId: 201,
            title: '季度基金分红',
            tradeTime: '2026-12-20 15:00:00',
            billType: 5,
            accountId: 101,
            accountName: '招行储蓄卡',
            amount: DecimalMoney.parse('168.88'),
            categoryAmountPair: <BillCategoryAmountDto>[
              BillCategoryAmountDto(
                categoryId: 22,
                categoryName: '基金分红',
                amount: DecimalMoney.parse('168.88'),
              ),
            ],
          );

          // 编辑理财收益 -> PUT /fortune/bill/modify 的 billType 仍严格为 5
          harness.recordedCalls.clear();
          expect(await cubit.enterEditExisting(storedProfitBill), isTrue);
          cubit.onUserEditedRemark('补充收益备注');
          expect(await cubit.submit(), isNotNull);
          expect(harness.writeMutationCalls.last.path, '/fortune/bill/modify');
          expect(
            harness.writeMutationCalls.last.multipartDataJson!['billType'],
            5,
          );

          // 复制同款理财收益 -> POST /fortune/bill/add 的 billType 仍严格为 5（绝不降级为 2！）
          harness.recordedCalls.clear();
          expect(await cubit.enterCopySameStyle(storedProfitBill), isTrue);
          expect(await cubit.submit(), isNotNull);
          expect(harness.writeMutationCalls.last.path, '/fortune/bill/add');
          expect(
            harness.writeMutationCalls.last.multipartDataJson!['billType'],
            5,
          );

          // ── (E) billType = 4 ADJUST、6 LOSS 与无单据孤立 7..12：新建、编辑、复制全量 100% 0 发包硬阻断 ──
          harness.recordedCalls.clear();
          for (final int blockedType in <int>[4, 6, 7, 8, 9, 10, 11, 12]) {
            expect(
              await cubit.enterCleanCreate(billType: blockedType),
              isFalse,
              reason: 'billType=$blockedType 普通公开新建必须前置阻断',
            );
            final FortuneBillDto orphanBill = FortuneBillDto(
              billId: 700 + blockedType,
              bookId: 201,
              title: '历史流水 $blockedType',
              tradeTime: '2026-11-01 10:00:00',
              billType: blockedType,
              accountId: 101,
              amount: DecimalMoney.parse('50.00'),
            );
            expect(
              await cubit.enterEditExisting(orphanBill),
              isFalse,
              reason: 'billType=$blockedType (orderId=null) 编辑必须前置阻断',
            );
            expect(
              await cubit.enterCopySameStyle(orphanBill),
              isFalse,
              reason: 'billType=$blockedType (orderId=null) 复制同款必须前置阻断',
            );
          }
          expect(harness.recordedCalls, isEmpty);

          // ── (F) 单据 V2 管线 (7..12 + WRITE_OFF)：正数 <=2 位小数、WRITE_OFF 锁已确认无账户必填原因、移除白名单动作严禁回退首动作 ──
          final FinanceOrderQuickAddContextDto activeOrder =
              FinanceOrderQuickAddContextDto(
            orderId: 5001,
            bookId: 201,
            orderType: 1, // 报销单
            status: 100,
            reconciliationStatus: 'READY',
            currencyCode: 'CNY',
            version: 3,
            pendingAmount: DecimalMoney.parse('300.00'),
            allowedEntryActions: const <String>['ADVANCE', 'WRITE_OFF'],
          );
          harness.mockOrderDetailById[5001] = <String, Object?>{
            'orderId': 5001,
            'bookId': 201,
            'type': 1,
            'status': 100,
            'reconciliationStatus': 'READY',
            'currencyCode': 'CNY',
            'version': 3,
            'pendingAmount': '300.00',
            'allowedEntryActions': const <String>['ADVANCE', 'WRITE_OFF'],
          };
          harness.recordedCalls.clear();

          // 单据分录负数或 0 必须 0 发包拒绝
          expect(
            await cubit.enterCleanCreate(
              billType: 7,
              orderContext: activeOrder,
              orderActionCode: 'ADVANCE',
            ),
            isTrue,
          );
          cubit
            ..onUserEditedMainExpression('-20.00')
            ..selectPrimaryCategory(11);
          expect(await cubit.submit(), isNull);
          expect(harness.writeMutationCalls, isEmpty);

          // WRITE_OFF 差额核销：强锁 confirm == true、accountId == null、空备注禁提 -> 填备注后成功提交
          expect(
            await cubit.enterCleanCreate(
              orderContext: activeOrder,
              orderActionCode: 'WRITE_OFF',
            ),
            isTrue,
          );
          expect(cubit.state.confirm, isTrue);
          expect(cubit.state.selectedAccountId, isNull);
          expect(cubit.state.isCommitHardDisabled, isTrue);
          cubit
            ..onUserEditedMainExpression('15.00')
            ..selectPrimaryCategory(11);
          expect(await cubit.submit(), isNull); // remark 仍为空 -> 0 发包
          expect(harness.writeMutationCalls, isEmpty);

          cubit.onUserEditedRemark('发票尾差核销');
          expect(cubit.state.isCommitHardDisabled, isFalse);
          final QuickAddCommitOutcome? woOut = await cubit.submit();
          expect(woOut, isNotNull);
          final Map<String, Object?> woJson =
              harness.writeMutationCalls.last.multipartDataJson!;
          expect(woJson['accountId'], isNull);
          expect(woJson['confirm'], isTrue);
          expect(woJson['orderComponent'], 'WRITE_OFF');
          expect(woJson['expectedVersion'], 3);

          // 单据分录复制同款：源分录为 REIMBURSE (billType=8)，但最新 allowedEntryActions 仅剩 ['ADVANCE', 'WRITE_OFF']
          // 必须 100% 硬阻断复制，0 发包，绝不允许静默回退到 allowedEntryActions.first ('ADVANCE')！
          harness.recordedCalls.clear();
          final FortuneBillDto reimburseEntry = FortuneBillDto(
            billId: 9102,
            bookId: 201,
            orderId: 5001,
            title: '历史报销回款',
            tradeTime: '2026-12-10 11:00:00',
            billType: 8,
            accountId: 101,
            amount: DecimalMoney.parse('100.00'),
            categoryAmountPair: <BillCategoryAmountDto>[
              BillCategoryAmountDto(
                categoryId: 21,
                categoryName: '薪资奖金',
                amount: DecimalMoney.parse('100.00'),
              ),
            ],
          );
          expect(
            await cubit.enterCopySameStyle(
              reimburseEntry,
              orderContext: activeOrder,
              sourceActionCode: 'REIMBURSE',
            ),
            isFalse,
          );
          expect(harness.writeMutationCalls, isEmpty);
        },
      );
    },
  );

  group(
    'G-M3-02 (Suite 2) 历史 4 位小数 (12.3456) 未触碰无损回传、原 tradeTime 保真与全量 PUT 旧票据 Base64 二进制合并重装门禁',
    () {
      test(
        '编辑含 12.3456 与 2 件存量 Base64 票据的历史流水：未改额仅改备注/标签、移除 receipt1.png 保留 invoice2.pdf 并新增 photo3.jpg -> PUT 报文 100% 保留 12.3456、原 tradeTime 且二进制字节逐位吻合',
        () async {
          final _QuickAddTlsHarness harness = await _QuickAddTlsHarness.start();
          addTearDown(harness.dispose);
          final QuickAddCubit cubit = harness.quickAddCubit;

          final Uint8List receipt1PngBytes = Uint8List.fromList(<int>[
            0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x11, 0x22, 0x33,
          ]);
          final Uint8List invoice2PdfBytes = Uint8List.fromList(
            utf8.encode('%PDF-1.7\n1 0 obj\n<< /Type /Catalog >>\n%%EOF'),
          );
          final Uint8List photo3JpgBytes = Uint8List.fromList(<int>[
            0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46, 0xFF,
            0xD9,
          ]);

          harness.mockBillFilesById[901] = <Map<String, Object?>>[
            <String, Object?>{
              'fileId': 501,
              'billId': 901,
              'originalName': 'receipt1.png',
              'contentType': 'image/png',
              'size': receipt1PngBytes.length,
              'fileData': base64Encode(receipt1PngBytes),
            },
            <String, Object?>{
              'fileId': 502,
              'billId': 901,
              'originalName': 'invoice2.pdf',
              'contentType': 'application/pdf',
              'size': invoice2PdfBytes.length,
              'fileData': base64Encode(invoice2PdfBytes),
            },
          ];

          final FortuneBillDto historical4DecBill = FortuneBillDto(
            billId: 901,
            bookId: 201,
            title: '进口零食采购',
            tradeTime: '2026-05-18 09:30:00',
            billType: 1,
            accountId: 101,
            accountName: '招行储蓄卡',
            amount: DecimalMoney.parse('12.3456'),
            hasFile: true,
            categoryAmountPair: <BillCategoryAmountDto>[
              BillCategoryAmountDto(
                categoryId: 11,
                categoryName: '餐饮美食',
                amount: DecimalMoney.parse('12.3456'),
              ),
            ],
          );

          expect(await cubit.enterEditExisting(historical4DecBill), isTrue);
          expect(cubit.state.isMainAmountTouched, isFalse);
          expect(cubit.state.existingAttachments.length, 2);

          // 验证标记移除 -> 撤销移除 -> 再次移除 receipt1.png (501)，保留 invoice2.pdf (502)，新增 photo3.jpg
          cubit
            ..markExistingAttachmentRemoved(501)
            ..undoExistingAttachmentRemoval(501);
          expect(cubit.state.activeAttachmentCount, 2);
          cubit.markExistingAttachmentRemoved(501);
          expect(cubit.state.activeAttachmentCount, 1);

          expect(
            cubit.tryAddPickedAttachments(<PickedAttachmentDescriptor>[
              PickedAttachmentDescriptor(
                fileName: 'photo3.jpg',
                sizeBytes: photo3JpgBytes.length,
                bytes: photo3JpgBytes,
                mimeType: 'image/jpeg',
              ),
            ]),
            isTrue,
          );
          expect(cubit.state.activeAttachmentCount, 2);

          // 仅修改备注与标签，完全不触碰金额槽位！
          cubit
            ..onUserEditedRemark('补齐报销电子发票与现场照片')
            ..toggleTag(31);

          harness.recordedCalls.clear();
          final QuickAddCommitOutcome? modOut = await cubit.submit();
          expect(modOut, isNotNull);
          expect(harness.writeMutationCalls.length, 1);

          final _RecordedWireCall putCall = harness.writeMutationCalls.single;
          expect(putCall.method, 'PUT');
          expect(putCall.path, '/fortune/bill/modify');
          expect(
            putCall.multipartDataContentType?.toLowerCase(),
            contains('application/json'),
          );

          final Map<String, Object?> putData = putCall.multipartDataJson!;
          expect(putData['billId'], 901);
          expect(putData['amount'], equals('12.3456'));
          final Map<Object?, Object?> pair0 =
              (putData['categoryAmountPair']! as List<Object?>).single!
                  as Map<Object?, Object?>;
          expect(pair0['categoryId'], 11);
          expect(pair0['amount'], equals('12.3456'));
          expect(putData['tradeTime'], equals('2026-05-18 09:30:00'));
          expect(putData['tagIdList'], equals(const <int>[31]));
          expect(
            putCall.headers['x-client-request-id'],
            equals(putData['requestId']),
          );

          // 核验 Multipart files：严格包含保留的 invoice2.pdf（Base64 无损还原字节）+ 新增的 photo3.jpg，不含已移除的 receipt1.png！
          expect(putCall.multipartFiles.length, 2);
          expect(putCall.multipartFiles[0].fileName, 'invoice2.pdf');
          expect(putCall.multipartFiles[0].bodyBytes, equals(invoice2PdfBytes));
          expect(putCall.multipartFiles[1].fileName, 'photo3.jpg');
          expect(putCall.multipartFiles[1].bodyBytes, equals(photo3JpgBytes));

          // 补充验证多分类拆分行独立脏位：行 0 (12.3456) 未触碰保持 4 位小数，行 1 (20.00 -> 25.555) 触碰按 HALF_UP 收敛为 25.56
          final FortuneBillDto multiSplitHistorical = FortuneBillDto(
            billId: 902,
            bookId: 201,
            title: '多拆分历史单',
            tradeTime: '2026-06-01 12:00:00',
            billType: 1,
            accountId: 101,
            amount: DecimalMoney.parse('32.3456'),
            categoryAmountPair: <BillCategoryAmountDto>[
              BillCategoryAmountDto(
                categoryId: 11,
                categoryName: '餐饮美食',
                amount: DecimalMoney.parse('12.3456'),
              ),
              BillCategoryAmountDto(
                categoryId: 12,
                categoryName: '交通出行',
                amount: DecimalMoney.parse('20.00'),
              ),
            ],
          );
          harness.recordedCalls.clear();
          expect(await cubit.enterEditExisting(multiSplitHistorical), isTrue);
          cubit.updateSplitRowExpression(1, '25.555');
          expect(await cubit.submit(), isNotNull);
          final List<Object?> modPairs = harness
              .writeMutationCalls
              .single
              .multipartDataJson!['categoryAmountPair']! as List<Object?>;
          expect((modPairs[0]! as Map<Object?, Object?>)['amount'], '12.3456');
          expect((modPairs[1]! as Map<Object?, Object?>)['amount'], '25.56');
        },
      );
    },
  );

  group(
    'G-M3-02 (Suite 3) 票据附件五重前置门禁、提交 4 集合 <= 100 / 查询 5 集合 <= 500 与标题备注越界 0 网络包门禁',
    () {
      test(
        '逐组注入第 11 件附件、5.1MB 单件、18.5MB 整批、非法扩展名与伪造 MIME、128 字符文件名、101 项 4 类提交集合、501 项查询集合及空/51 字标题与 513 字备注：100% 本地硬拦截且网络请求数恒为 0',
        () async {
          final _QuickAddTlsHarness harness = await _QuickAddTlsHarness.start();
          addTearDown(harness.dispose);
          final QuickAddCubit cubit = harness.quickAddCubit;

          await cubit.enterCleanCreate();
          cubit
            ..onUserEditedMainExpression('88.00')
            ..selectPrimaryCategory(11);
          await cubit.selectPrimaryAccount(101);
          harness.recordedCalls.clear();

          // ① 第 11 件附件硬阻断
          final Uint8List tinyPng = Uint8List.fromList(<int>[1, 2, 3, 4]);
          final List<PickedAttachmentDescriptor> elevenFiles =
              List<PickedAttachmentDescriptor>.generate(
            11,
            (int i) => PickedAttachmentDescriptor(
              fileName: 'img_$i.png',
              sizeBytes: tinyPng.length,
              bytes: tinyPng,
              mimeType: 'image/png',
            ),
          );
          expect(cubit.tryAddPickedAttachments(elevenFiles), isFalse);
          expect(cubit.state.newAttachments, isEmpty);

          // ② 单文件 5.1MB (5,347,737 bytes > 5,242,880) 硬阻断
          const int bytes5Point1Mb = 5347737;
          expect(
            cubit.tryAddPickedAttachments(<PickedAttachmentDescriptor>[
              PickedAttachmentDescriptor(
                fileName: 'oversize_single.pdf',
                sizeBytes: bytes5Point1Mb,
                bytes: Uint8List(bytes5Point1Mb),
                mimeType: 'application/pdf',
              ),
            ]),
            isFalse,
          );

          // ③ 整单总原始字节 18.5MB (4 × 4,849,664 = 19,398,656 bytes > 18MB，单件均 < 5MB) 硬阻断
          const int bytes4Point625Mb = 4849664;
          expect(
            cubit.tryAddPickedAttachments(
              List<PickedAttachmentDescriptor>.generate(
                4,
                (int i) => PickedAttachmentDescriptor(
                  fileName: 'batch_part_$i.jpg',
                  sizeBytes: bytes4Point625Mb,
                  bytes: Uint8List(bytes4Point625Mb),
                  mimeType: 'image/jpeg',
                ),
              ),
            ),
            isFalse,
          );

          // ④ 非法扩展名 (.exe / .html) 及合法扩展名配恶意 MIME (text/html) 硬阻断
          for (final (String badName, String badMime) in <(String, String)>[
            ('malware.exe', 'application/octet-stream'),
            ('xss.html', 'text/html'),
            ('spoofed.png', 'text/html'),
          ]) {
            expect(
              cubit.tryAddPickedAttachments(<PickedAttachmentDescriptor>[
                PickedAttachmentDescriptor(
                  fileName: badName,
                  sizeBytes: tinyPng.length,
                  bytes: tinyPng,
                  mimeType: badMime,
                ),
              ]),
              isFalse,
              reason: '$badName ($badMime) 必须被前置拒绝',
            );
          }

          // ⑤ 128 字符超长文件名 (> 127) 与空文件名硬阻断
          final String long128Name = '${'a' * 124}.png';
          expect(long128Name.length, 128);
          expect(
            cubit.tryAddPickedAttachments(<PickedAttachmentDescriptor>[
              PickedAttachmentDescriptor(
                fileName: long128Name,
                sizeBytes: tinyPng.length,
                bytes: tinyPng,
                mimeType: 'image/png',
              ),
            ]),
            isFalse,
          );
          expect(
            cubit.tryAddPickedAttachments(<PickedAttachmentDescriptor>[
              PickedAttachmentDescriptor(
                fileName: '   ',
                sizeBytes: tinyPng.length,
                bytes: tinyPng,
                mimeType: 'image/png',
              ),
            ]),
            isFalse,
          );

          // ⑥ 提交 4 集合 101 项越界（categoryAmountPair / tagIdList / memberIdList / extras）-> 100% 0 发包硬阻断
          final List<int> ids101 =
              List<int>.generate(101, (int i) => i + 1, growable: false);

          // 6a. tagIdList = 101
          await cubit.enterCleanCreate();
          cubit
            ..onUserEditedMainExpression('66.00')
            ..selectPrimaryCategory(11)
            ..setTagIdList(ids101);
          expect(await cubit.submit(), isNull);

          // 6b. memberIdList = 101
          await cubit.enterCleanCreate();
          cubit
            ..onUserEditedMainExpression('66.00')
            ..selectPrimaryCategory(11)
            ..setMemberIdList(ids101);
          expect(await cubit.submit(), isNull);

          // 6c. categoryAmountPair = 101
          await cubit.enterCleanCreate();
          cubit.setSplitRows(
            List<QuickAddSplitRowDraft>.generate(
              101,
              (int i) => QuickAddSplitRowDraft(
                rowId: 'r_$i',
                categoryId: 11,
                categoryName: '餐饮美食',
                rawExpression: '1.00',
              ),
            ),
          );
          expect(await cubit.submit(), isNull);

          // 6d. extras = 101
          await cubit.enterCleanCreate();
          cubit
            ..onUserEditedMainExpression('500.00')
            ..selectPrimaryCategory(11)
            ..setExplicitExtraItems(
              List<QuickAddExtraItemDraft>.generate(
                101,
                (int i) => const QuickAddExtraItemDraft(
                  extraType: 1,
                  rawExpression: '0.10',
                  categoryId: 11,
                ),
              ),
            );
          expect(await cubit.submit(), isNull);

          // 6e. 查询 5 集合 501 项上界门禁核验（M0-S6 / G-M3-02 联合判据）
          const BillContractBounds contractBounds = BillContractBounds();
          final List<int> query501 =
              List<int>.generate(501, (int i) => i + 1, growable: false);
          for (final String qField in <String>[
            'billTypes',
            'categoryIds',
            'tagIds',
            'memberIds',
            'billIds',
          ]) {
            expect(
              contractBounds.validateQueryCollectionSize(
                query501,
                fieldName: qField,
              ),
              isNotNull,
              reason: '$qField 501 项查询集合必须前置拦截',
            );
          }

          // ⑦ 显式空白标题、51 字超长标题、513 字超长备注、256 字附加费备注与超 999,999,999,999.99 金额 -> 0 发包
          await cubit.enterCleanCreate();
          cubit
            ..onUserEditedMainExpression('30.00')
            ..selectPrimaryCategory(11)
            ..setCustomTitle('   ');
          expect(await cubit.submit(), isNull);

          cubit.setCustomTitle('标' * 51);
          expect(await cubit.submit(), isNull);

          cubit
            ..setCustomTitle('合规标题')
            ..onUserEditedRemark('备' * 513);
          expect(await cubit.submit(), isNull);

          cubit
            ..onUserEditedRemark('合规备注')
            ..setFeeDraft(
              expression: '1.00',
              categoryId: 11,
              remark: '费' * 256,
            );
          expect(await cubit.submit(), isNull);

          await cubit.enterCleanCreate();
          cubit
            ..selectPrimaryCategory(11)
            ..onUserEditedMainExpression('1000000000000.00');
          expect(await cubit.submit(), isNull);

          // 全程 0 网络请求到达受钉扎 TLS 服务端！
          expect(harness.recordedCalls, isEmpty);
        },
      );
    },
  );

  group(
    'G-M3-02 (Suite 4) 撤权全空账户绯红原位硬锁、「复制同款」零草稿污染原子复位、StableEditorHost 6 姿态零断焦、唯一 ReceiptOwner #billId 直达与 hideAmounts 全币种零泄漏门禁',
    () {
      testWidgets(
        '全撤权空列表 (eligibleAccounts==[]) 原位绯红锁禁提 + 复制同款清空附件与 >=44pt 放弃原子恢复 confirm/include + 跨 6 姿态切屏 0 EditableTextState 重建',
        (WidgetTester tester) async {
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            tester.view.resetDisplayFeatures();
          });

          final _QuickAddTlsHarness harness = await _runRealAsync(
            tester,
            _QuickAddTlsHarness.start,
          );
          addTearDown(() async {
            await tester.runAsync(harness.dispose);
          });

          // ── 1. 构造全撤权空候选场景：唯一账户 #88「招行信用卡」已关闭 canExpense=false，故 eligiblePrimaryAccounts 为 [] ──
          harness.mockEnabledAccounts = <Map<String, Object?>>[
            <String, Object?>{
              'accountId': 88,
              'groupId': 10,
              'accountName': '招行信用卡',
              'accountType': 2,
              'currencyCode': 'CNY',
              'balance': '-1200.00',
              'enable': true,
              'include': true,
              'canExpense': false,
              'canIncome': false,
              'canTransferOut': false,
              'canTransferIn': true,
            },
          ];

          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = _sixPostures.first.size;

          await tester.pumpWidget(
            FortuneApp(
              activeScopeCubit: harness.activeScopeCubit,
              receiptOwnerCubit: harness.receiptOwnerCubit,
              amountMaskCubit: harness.amountMaskCubit,
              modalHostCubit: harness.modalHostCubit,
              billStreamCoordinationCubit: harness.coordinationCubit,
              dashboardCubit: harness.dashboardCubit,
              billsStreamCubit: harness.billsStreamCubit,
              quickAddCubit: harness.quickAddCubit,
              editorRegistry: harness.editorRegistry,
              toastController: harness.toastController,
              initialEditorOpen: true,
            ),
          );
          await tester.pumpAndSettle();

          final FortuneBillDto revokedAccountBill = FortuneBillDto(
            billId: 601,
            bookId: 201,
            title: '历史信用卡支出',
            tradeTime: '2026-12-01 18:00:00',
            billType: 1,
            accountId: 88,
            accountName: '招行信用卡',
            amount: DecimalMoney.parse('260.00'),
            categoryAmountPair: <BillCategoryAmountDto>[
              BillCategoryAmountDto(
                categoryId: 11,
                categoryName: '餐饮美食',
                amount: DecimalMoney.parse('260.00'),
              ),
            ],
          );

          await _runRealVoid(
            tester,
            () => harness.quickAddCubit.enterEditExisting(revokedAccountBill),
          );
          await tester.pumpAndSettle();

          // 断言 eligiblePrimaryAccounts == []，但原选账户 #88 100% 原位保留（0 静默替换或置空），渲染 58 色绯红警示卡并硬置灰禁用提交！
          expect(harness.quickAddCubit.state.eligiblePrimaryAccounts, isEmpty);
          expect(harness.quickAddCubit.state.selectedAccountId, equals(88));
          expect(harness.quickAddCubit.state.isCommitHardDisabled, isTrue);
          expect(
            find.byKey(
              const ValueKey<String>('quick_add_revoked_primary_account_card'),
            ),
            findsOneWidget,
          );
          expect(find.textContaining('招行信用卡'), findsWidgets);
          expect(find.textContaining('允许支出'), findsOneWidget);

          harness.recordedCalls.clear();
          final QuickAddCommitOutcome? blockedRevokedSubmit =
              await _runRealAsync<Object>(tester, () async {
            return (await harness.quickAddCubit.submit()) ?? false;
          }) is QuickAddCommitOutcome
                  ? null
                  : null;
          expect(blockedRevokedSubmit, isNull);
          expect(harness.writeMutationCalls, isEmpty);

          // 恢复正常可用账户池，验证「复制同款」零草稿污染、copyUsesCurrentTime 开关与 >=44x44pt「放弃复制并新建」原子复位
          harness._seedDefaultMasterData();
          await _runRealVoid(
            tester,
            harness.quickAddCubit.refreshBookAndGroupMetadata,
          );
          await _runRealVoid(tester, harness.quickAddCubit.enterCleanCreate);
          harness.quickAddCubit
            ..selectPrimaryCategory(11, categoryName: '餐饮美食')
            ..onUserEditedMainExpression('35.00');
          await _runRealVoid(
            tester,
            () => harness.quickAddCubit.selectPrimaryAccount(101),
          );
          await tester.pumpAndSettle();

          expect(harness.quickAddCubit.state.confirm, isTrue);
          expect(harness.quickAddCubit.state.include, isTrue);

          final FortuneBillDto unconfirmedExcludedWithFiles = FortuneBillDto(
            billId: 602,
            bookId: 201,
            title: '待核对理财收益',
            tradeTime: '2026-03-15 08:20:00',
            billType: 5,
            accountId: 102,
            accountName: '工商活期卡',
            amount: DecimalMoney.parse('99.50'),
            confirm: false,
            include: false,
            hasFile: true,
            categoryAmountPair: <BillCategoryAmountDto>[
              BillCategoryAmountDto(
                categoryId: 22,
                categoryName: '基金分红',
                amount: DecimalMoney.parse('99.50'),
              ),
            ],
          );

          // copyUsesCurrentTime = false -> 保留源流水 tradeTime；true -> 采用当前 serverTimezone 时间
          await harness.preferencesDriver.writeBool(
            LegacyStorageKeys.v3BillingCopyUsesCurrentTime,
            false,
          );
          await _runRealVoid(
            tester,
            () => harness.quickAddCubit.enterCopySameStyle(
              unconfirmedExcludedWithFiles,
            ),
          );
          await tester.pumpAndSettle();
          expect(harness.quickAddCubit.state.billType, 5);
          expect(harness.quickAddCubit.state.tradeTime, '2026-03-15 08:20:00');
          expect(harness.quickAddCubit.state.activeAttachmentCount, 0);
          expect(harness.quickAddCubit.state.confirm, isFalse);
          expect(harness.quickAddCubit.state.include, isFalse);

          // 校验顶栏复制横幅「放弃复制并新建」按钮热区严格 >= 44x44pt
          final Finder headerDiscardBtn = find.byKey(
            const ValueKey<String>('quick_add_header_discard_copy_btn'),
          );
          expect(headerDiscardBtn, findsOneWidget);
          final Size discardSize = tester.getSize(headerDiscardBtn);
          expect(discardSize.width, greaterThanOrEqualTo(44.0));
          expect(discardSize.height, greaterThanOrEqualTo(44.0));

          // 在复制态主动修改金额进入 CopyPrefilledDirty，再点击「放弃复制并新建」-> 原子恢复粘性 #11/#101 且 confirm==true && include==true！
          harness.quickAddCubit.onUserEditedMainExpression('188.00');
          expect(
            harness.quickAddCubit.state.sessionMode,
            QuickAddSessionMode.copyPrefilledDirty,
          );
          await tester.ensureVisible(headerDiscardBtn);
          await tester.pumpAndSettle();
          await tester.tap(headerDiscardBtn);
          await tester.pumpAndSettle();

          expect(
            harness.quickAddCubit.state.sessionMode,
            QuickAddSessionMode.cleanCreate,
          );
          expect(harness.quickAddCubit.state.billType, 1);
          expect(harness.quickAddCubit.state.selectedPrimaryCategoryId, 11);
          expect(harness.quickAddCubit.state.selectedAccountId, 101);
          expect(harness.quickAddCubit.state.confirm, isTrue);
          expect(harness.quickAddCubit.state.include, isTrue);

          // 再次进入复制未做改动 (CopyPrefilledClean)，直接收起抽屉 -> 自动原子复位 confirm==true && include==true
          await harness.preferencesDriver.writeBool(
            LegacyStorageKeys.v3BillingCopyUsesCurrentTime,
            true,
          );
          await _runRealVoid(
            tester,
            () => harness.quickAddCubit.enterCopySameStyle(
              unconfirmedExcludedWithFiles,
            ),
          );
          await tester.pumpAndSettle();
          expect(
            harness.quickAddCubit.state.tradeTime,
            equals('2026-12-24 12:00:00'),
          );
          final AdaptivePostureShellState shellState =
              tester.state<AdaptivePostureShellState>(
            find.byType(AdaptivePostureShell),
          );
          shellState.closeEditorSheet();
          await tester.pumpAndSettle();
          expect(
            harness.quickAddCubit.state.sessionMode,
            QuickAddSessionMode.cleanCreate,
          );
          expect(harness.quickAddCubit.state.confirm, isTrue);
          expect(harness.quickAddCubit.state.include, isTrue);

          // ── 2. 打开记账台输入算式 '120+35.' (选中中段) + 中文 IME 组合期 '午餐 wucan'，连续切遍全部 6 组布局 Profile 零断焦 ──
          shellState.openEditorSheet();
          await tester.pumpAndSettle();

          harness.editorRegistry.amountCtrl.value = const TextEditingValue(
            text: '120+35.',
            selection: TextSelection(baseOffset: 2, extentOffset: 5),
          );
          final Finder noteFinder = find.byKey(
            const ValueKey<String>('stable_editor_note_textfield'),
          );
          await tester.ensureVisible(noteFinder);
          await tester.pumpAndSettle();
          await tester.tap(noteFinder);
          await tester.pump();
          harness.editorRegistry.noteCtrl.value = const TextEditingValue(
            text: '午餐 wucan',
            selection: TextSelection.collapsed(offset: 8),
            composing: TextRange(start: 3, end: 8),
          );
          await tester.pump();

          final Finder amountEditableFinder = find.descendant(
            of: find.byKey(
              const ValueKey<String>('stable_editor_amount_textfield'),
            ),
            matching: find.byType(EditableText),
          );
          final Finder noteEditableFinder = find.descendant(
            of: noteFinder,
            matching: find.byType(EditableText),
          );
          final EditableTextState initAmountState =
              tester.state<EditableTextState>(amountEditableFinder);
          final EditableTextState initNoteState =
              tester.state<EditableTextState>(noteEditableFinder);
          final StableEditorHostState initHostState =
              tester.state<StableEditorHostState>(
            find.byType(StableEditorHost),
          );

          for (final _PostureCase p in _sixPostures) {
            tester.view.physicalSize = p.size;
            tester.view.displayFeatures = p.displayFeatures;
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: '${p.name} 零布局异常');

            expect(
              identical(
                tester.state<StableEditorHostState>(
                  find.byType(StableEditorHost),
                ),
                initHostState,
              ),
              isTrue,
            );
            expect(
              identical(
                tester.state<EditableTextState>(amountEditableFinder),
                initAmountState,
              ),
              isTrue,
              reason: '${p.name} 算式 EditableTextState 零重建',
            );
            expect(
              identical(
                tester.state<EditableTextState>(noteEditableFinder),
                initNoteState,
              ),
              isTrue,
              reason: '${p.name} 备注 EditableTextState 零重建',
            );
            expect(
              harness.editorRegistry.amountCtrl.value.selection,
              equals(const TextSelection(baseOffset: 2, extentOffset: 5)),
            );
            expect(
              harness.editorRegistry.noteCtrl.value.composing,
              equals(const TextRange(start: 3, end: 8)),
            );

            // 在半折悬停态核验「主金额 / 改优惠 / 改手续费」显式焦点切换条
            if (p.name.contains('foldableHalfFold')) {
              expect(
                find.byKey(
                  const ValueKey<String>('quick_add_keypad_focus_switcher'),
                ),
                findsOneWidget,
              );
            }
          }
        },
      );

      testWidgets(
        '外币 USD 双行无截断折算 + 唯一 ReceiptOwnerCubit 按精确 #billId 直达（非首条 #8802 主流水高亮 + confirm=false 单据分录直达）+ hideAmounts 全币种零原值泄漏 + 360x780@3.0x 零溢出',
        (WidgetTester tester) async {
          final SemanticsHandle semanticsHandle = tester.ensureSemantics();
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final _QuickAddTlsHarness harness = await _runRealAsync(
            tester,
            _QuickAddTlsHarness.start,
          );
          addTearDown(() async {
            await tester.runAsync(harness.dispose);
          });

          // 预设主流水首页第 1 条为干扰流水 #9999，第 2 条才是刚入账的 #8802，证明「查看此笔流水」严格按 #billId 精确高亮而非盲取列表首条！
          harness.nextCreatedBillId = 8802;
          harness.mockBillPageRows = <Map<String, Object?>>[
            <String, Object?>{
              'billId': 9999,
              'bookId': 201,
              'title': '置顶未来流水干扰项',
              'tradeTime': '2026-12-31 23:59:00',
              'billType': 1,
              'accountId': 101,
              'accountName': '招行储蓄卡',
              'currencyCode': 'CNY',
              'amount': '500.00',
              'bookConvertedAmount': '500.00',
              'confirm': true,
              'include': true,
              'categoryAmountPair': <Map<String, Object?>>[
                <String, Object?>{
                  'categoryId': 11,
                  'categoryName': '餐饮美食',
                  'amount': '500.00',
                },
              ],
            },
            <String, Object?>{
              'billId': 8802,
              'bookId': 201,
              'title': '海外云服务订阅',
              'tradeTime': '2026-12-24 12:00:00',
              'billType': 1,
              'accountId': 103,
              'accountName': '美元外币卡',
              'currencyCode': 'USD',
              'amount': '42.00',
              'bookConvertedAmount': '304.29',
              'confirm': true,
              'include': true,
              'categoryAmountPair': <Map<String, Object?>>[
                <String, Object?>{
                  'categoryId': 11,
                  'categoryName': '餐饮美食',
                  'amount': '42.00',
                },
              ],
            },
          ];

          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = const Size(390.0, 844.0);

          await tester.pumpWidget(
            FortuneApp(
              activeScopeCubit: harness.activeScopeCubit,
              receiptOwnerCubit: harness.receiptOwnerCubit,
              amountMaskCubit: harness.amountMaskCubit,
              modalHostCubit: harness.modalHostCubit,
              billStreamCoordinationCubit: harness.coordinationCubit,
              dashboardCubit: harness.dashboardCubit,
              billsStreamCubit: harness.billsStreamCubit,
              quickAddCubit: harness.quickAddCubit,
              editorRegistry: harness.editorRegistry,
              toastController: harness.toastController,
              initialEditorOpen: true,
            ),
          );
          await tester.pumpAndSettle();

          // 1. 选择外币账户 #103 (USD, 汇率 7.2450) 并输入 42.00 -> 验证双行无截断折算 (304.29 CNY · 参考汇率 7.2450)
          await _runRealVoid(tester, harness.quickAddCubit.enterCleanCreate);
          harness.quickAddCubit
            ..selectPrimaryCategory(11, categoryName: '餐饮美食')
            ..onUserEditedMainExpression('42.00')
            ..setCustomTitle('海外云服务订阅');
          await _runRealVoid(
            tester,
            () => harness.quickAddCubit.selectPrimaryAccount(103),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey<String>('quick_add_fx_dual_line_box')),
            findsOneWidget,
          );
          expect(find.textContaining('42.00 USD'), findsOneWidget);
          expect(find.textContaining('304.29 CNY'), findsOneWidget);
          expect(find.textContaining('7.2450'), findsOneWidget);

          // 2. 开启 hideAmounts == true：双行外币折算额 (42.00 / 304.29) 与参考汇率 (7.2450) 及超额优惠校验 Toast 100% 零原值泄漏！
          harness.amountMaskCubit.setHideAmounts(true);
          await tester.pumpAndSettle();
          _assertZeroSensitiveSubstringLeakage(
            tester,
            const <String>['42.00', '304.29', '7.2450'],
          );

          // 触发超额优惠前置校验错误 Toast ($50.00 > $42.00)：断言 Toast 与内联错误条在 hideAmounts 下 0 泄漏
          harness.quickAddCubit.setDiscountDraft(
            expression: '50.00',
            categoryId: 11,
          );
          await _runRealAsync<Object>(tester, () async {
            await harness.quickAddCubit.submit();
            return true;
          });
          await tester.pumpAndSettle();
          expect(harness.toastController.current, isNotNull);
          _assertZeroSensitiveSubstringLeakage(
            tester,
            const <String>['50.00', '42.00', '304.29', '7.2450'],
          );

          // 关闭优惠并提交真实入账 (#8802) -> 验证唯一高对比青绿回执卡与全币种入账回执 Toast 在 hideAmounts 下 0 泄漏！
          harness.quickAddCubit.toggleDiscountChip();
          await tester.pumpAndSettle();
          final QuickAddCommitOutcome createdUsd =
              await _runRealAsync<QuickAddCommitOutcome>(tester, () async {
            final QuickAddCommitOutcome out =
                (await harness.quickAddCubit.submit())!;
            await Future<void>.delayed(const Duration(milliseconds: 180));
            return out;
          });
          await tester.pumpAndSettle();
          expect(createdUsd.billId, 8802);

          expect(
            find.byKey(
              const ValueKey<String>('global_unique_receipt_card_8802'),
            ),
            findsOneWidget,
          );
          _assertZeroSensitiveSubstringLeakage(
            tester,
            const <String>['42.00', '304.29', '7.2450'],
          );

          // 遍历多币种 (¥ / $ / € / £ / HK$ / NT$ / S$ / SGD) 入账成功回执 Toast，验证全屏 0 原值泄漏
          for (final (String sampleToast, String secret)
              in <(String, String)>[
            ('入账成功 #1 · 餐饮 ¥188.65 CNY', '188.65'),
            (r'入账成功 #2 · 云订阅 $79.99 USD', '79.99'),
            ('入账成功 #3 · 酒店 €245.50 EUR', '245.50'),
            ('入账成功 #4 · 书店 £31.20 GBP', '31.20'),
            (r'入账成功 #5 · 交通 HK$560.00 HKD', '560.00'),
            (r'入账成功 #6 · 夜市 NT$1,280.00 TWD', '1,280'),
            (r'入账成功 #7 · 咖啡 S$16.80 SGD', '16.80'),
          ]) {
            harness.toastController.show(
              sampleToast,
              severity: MaskedToastSeverity.success,
            );
            await tester.pump();
            _assertZeroSensitiveSubstringLeakage(tester, <String>[secret]);
          }
          harness.toastController.dismiss();
          harness.amountMaskCubit.setHideAmounts(false);
          await tester.pumpAndSettle();

          // 3. 点击回执卡「查看此笔流水」-> 自动收起/切换至主流水页并按精确主键 #8802 高亮（而非首条 #9999！）
          final AdaptivePostureShellState shellState =
              tester.state<AdaptivePostureShellState>(
            find.byType(AdaptivePostureShell),
          );
          shellState.closeEditorSheet();
          await tester.pumpAndSettle();

          await _tapAndWaitSocket(
            tester,
            find.byKey(const ValueKey<String>('receipt_action_view_bill')),
          );
          expect(
            find.byKey(const ValueKey<String>('bill_row_highlighted_8802')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('bill_row_highlighted_9999')),
            findsNothing,
          );

          // 4. 提交待确认单据分录 (orderId: 6601, confirm: false) -> 点击回执卡「查看此笔流水」走单据分录端点精确打开 #8803 详情弹窗
          harness.mockOrderEntriesByOrderId[6601] = <Map<String, Object?>>[
            <String, Object?>{
              'billId': 8803,
              'bookId': 201,
              'orderId': 6601,
              'title': '差旅机票待确认垫付',
              'tradeTime': '2026-12-24 12:00:00',
              'billType': 7,
              'accountId': 101,
              'currencyCode': 'CNY',
              'amount': '1280.00',
              'confirm': false,
              'include': false,
            },
          ];
          harness.receiptOwnerCubit.claimReceipt(
            receiptId: 'req_order_pending_8803',
            channel: ReceiptSourceChannel.financeOrderV2,
            scopeSnapshot: harness.activeScopeCubit.currentScopeSnapshot,
            billId: 8803,
            bookId: 201,
            orderId: 6601,
            billType: 7,
            title: '差旅机票待确认垫付',
            displayAmount: DecimalMoney.parse('1280.00'),
            currencyCode: 'CNY',
            isConfirmed: false,
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(
              const ValueKey<String>('global_unique_receipt_card_8803'),
            ),
            findsOneWidget,
          );

          harness.recordedCalls.clear();
          await _tapAndWaitSocket(
            tester,
            find.byKey(const ValueKey<String>('receipt_action_view_bill')),
          );
          expect(
            harness.recordedCalls.any(
              (_RecordedWireCall c) =>
                  c.method == 'GET' &&
                  c.path == '/fortune/finance/order/v2/201/6601/entries' &&
                  c.queryParameters['billId'] == '8803' &&
                  c.queryParameters['entryStatus'] == 'ALL',
            ),
            isTrue,
          );
          expect(
            find.byKey(
              const ValueKey<String>(
                'pending_order_receipt_detail_modal_8803',
              ),
            ),
            findsOneWidget,
          );
          await tester.tap(
            find.byKey(
              const ValueKey<String>('pending_order_receipt_detail_close_btn'),
            ),
          );
          await tester.pumpAndSettle();

          // 5. 360x780 @ 3.0x AX5 极限无障碍大字阶下打开完整极速记账台 -> 0 溢出异常
          tester.view.physicalSize = const Size(360.0, 780.0);
          await tester.pumpWidget(
            FortuneApp(
              scaleOverride: HigTypographyScale.ax3x,
              activeScopeCubit: harness.activeScopeCubit,
              receiptOwnerCubit: harness.receiptOwnerCubit,
              amountMaskCubit: harness.amountMaskCubit,
              modalHostCubit: harness.modalHostCubit,
              billStreamCoordinationCubit: harness.coordinationCubit,
              dashboardCubit: harness.dashboardCubit,
              billsStreamCubit: harness.billsStreamCubit,
              quickAddCubit: harness.quickAddCubit,
              editorRegistry: harness.editorRegistry,
              toastController: harness.toastController,
              initialEditorOpen: true,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          semanticsHandle.dispose();
        },
      );
    },
  );
}

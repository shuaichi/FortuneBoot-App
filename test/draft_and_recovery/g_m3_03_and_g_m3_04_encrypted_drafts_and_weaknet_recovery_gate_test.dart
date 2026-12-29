import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/bills/bills.dart';
import 'package:fortuneboot/features/currencies/currencies.dart';
import 'package:fortuneboot/features/dashboard/dashboard.dart';
import 'package:fortuneboot/features/dictionaries/dictionaries.dart';
import 'package:fortuneboot/features/groups_books/groups_books.dart';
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
  String tag = 'm3p3',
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

Future<T?> _runRealNullable<T extends Object>(
  WidgetTester tester,
  Future<T?> Function() action,
) async {
  final List<T?> box = await _runRealAsync<List<T?>>(
    tester,
    () async => <T?>[await action()],
  );
  return box.single;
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

Future<void> _pumpSettledFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
  await tester.pump(const Duration(milliseconds: 240));
}

Future<void> _tapAndWaitSocket(
  WidgetTester tester,
  Finder finder, {
  Duration wait = const Duration(milliseconds: 260),
}) async {
  await tester.ensureVisible(finder);
  await _pumpSettledFrames(tester);
  await _runRealAsync<Object>(tester, () async {
    await tester.tap(finder);
    await tester.pump();
    await Future<void>.delayed(wait);
    return true;
  });
  await _pumpSettledFrames(tester);
}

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
        reason: 'Text 节点泄漏了敏感金额 "$secret": "$content"',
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

class _RecordedCall {
  const _RecordedCall({
    required this.method,
    required this.path,
    required this.query,
    required this.headers,
    required this.rawBody,
  });

  final String method;
  final String path;
  final Map<String, String> query;
  final Map<String, String> headers;
  final Uint8List rawBody;

  String? get clientRequestId => headers['x-client-request-id'];
}

/// 供 `POST /fortune/bill/add` 逐次注入超时、HTTP 200 脏响应、28016 冲突与删后三态的仿真策略。
enum _BillAddFaultMode {
  normalSuccess,
  hangPastTimeout,
  abruptDisconnectMidFlight,
  http200Code500,
  http200TruncatedJson,
  http200Conflict28016,
  http200Validation103,
  http200ReplayedActive,
  http200ReplayedRecycled,
  http200ReplayedDeleted,
}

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

/// `G-M3-03` & `G-M3-04` 真实受钉扎 TLS `HttpServer.bindSecure` 端到端集成夹具。
class _DraftAndRecoveryTlsHarness {
  _DraftAndRecoveryTlsHarness._({
    required this.server,
    required this.origin,
    required this.secureVault,
    required this.preferencesDriver,
    required this.clockTracker,
    required this.apiClient,
    required this.activeScopeCubit,
    required this.receiptOwnerCubit,
    required this.amountMaskCubit,
    required this.coordinationCubit,
    required this.modalHostCubit,
    required this.filePickerPort,
    required this.toastController,
    required this.editorRegistry,
    required this.quickAddCubit,
    required this.billsStreamCubit,
    required this.dashboardCubit,
    required int Function() getMonotonicMs,
    required void Function(int) setMonotonicMs,
    required DateTime Function() getServerHttpDateUtc,
    required void Function(DateTime) setServerHttpDateUtc,
    required DateTime Function() getLocalWallUtc,
    required void Function(DateTime) setLocalWallUtc,
    required ServerNodeBaselineInfo Function() getBaseline,
    required void Function(ServerNodeBaselineInfo) setBaseline,
  })  : _getMonotonicMs = getMonotonicMs,
        _setMonotonicMs = setMonotonicMs,
        _getServerHttpDateUtc = getServerHttpDateUtc,
        _setServerHttpDateUtc = setServerHttpDateUtc,
        _getLocalWallUtc = getLocalWallUtc,
        _setLocalWallUtc = setLocalWallUtc,
        _getBaseline = getBaseline,
        _setBaseline = setBaseline;

  final HttpServer server;
  final ServerOriginKey origin;
  final InMemorySecureVault secureVault;
  final InMemoryLegacyPreferencesDriver preferencesDriver;
  final TrustedServerClockTracker clockTracker;
  final FortuneApiClient apiClient;
  final ActiveScopeCubit activeScopeCubit;
  final ReceiptOwnerCubit receiptOwnerCubit;
  final AmountMaskCubit amountMaskCubit;
  final BillStreamCoordinationCubit coordinationCubit;
  final BusinessModalHostCubit modalHostCubit;
  final _FakeFilePickerPort filePickerPort;
  final MaskedToastController toastController;
  final EditorControllerRegistry editorRegistry;
  final QuickAddCubit quickAddCubit;
  final BillsStreamCubit billsStreamCubit;
  final DashboardCubit dashboardCubit;

  final int Function() _getMonotonicMs;
  final void Function(int) _setMonotonicMs;
  final DateTime Function() _getServerHttpDateUtc;
  final void Function(DateTime) _setServerHttpDateUtc;
  final DateTime Function() _getLocalWallUtc;
  final void Function(DateTime) _setLocalWallUtc;
  final ServerNodeBaselineInfo Function() _getBaseline;
  final void Function(ServerNodeBaselineInfo) _setBaseline;

  int get monotonicMs => _getMonotonicMs();
  set monotonicMs(int value) => _setMonotonicMs(value);

  DateTime get serverHttpDateUtc => _getServerHttpDateUtc();
  set serverHttpDateUtc(DateTime value) => _setServerHttpDateUtc(value);

  DateTime get localWallUtc => _getLocalWallUtc();
  set localWallUtc(DateTime value) => _setLocalWallUtc(value);

  ServerNodeBaselineInfo get nodeBaseline => _getBaseline();
  set nodeBaseline(ServerNodeBaselineInfo value) => _setBaseline(value);

  final List<_RecordedCall> recordedCalls = <_RecordedCall>[];

  _BillAddFaultMode billAddFaultMode = _BillAddFaultMode.normalSuccess;
  int nextCreatedBillId = 9901;

  /// 按 `groupId` 隔离的分组元数据与账户数据（支持 `(G1=10, B1=201)` 与 `(G2=20, B2=202)` 跨分组归航校验）。
  late List<Map<String, Object?>> mockGroups;
  late Map<int, List<Map<String, Object?>>> mockActiveBooksByGroup;
  late Map<int, List<Map<String, Object?>>> mockRecycledBooksByGroup;
  late Map<int, List<Map<String, Object?>>> mockEnabledAccountsByGroup;
  late Map<int, List<Map<String, Object?>>> mockAllAccountsByGroup;

  /// 按 `bookId` 隔离的分类字典与单据详情。
  late Map<int, List<Map<String, Object?>>> mockExpenseCategoriesByBook;
  late Map<int, List<Map<String, Object?>>> mockIncomeCategoriesByBook;
  late Map<int, Map<String, Object?>> mockOrderDetailById;
  List<Map<String, Object?>> mockBillPageRows = <Map<String, Object?>>[];

  List<_RecordedCall> get billAddCalls => recordedCalls
      .where(
        (_RecordedCall c) =>
            c.method == 'POST' && c.path == '/fortune/bill/add',
      )
      .toList(growable: false);

  List<_RecordedCall> get allWriteCalls => recordedCalls
      .where(
        (_RecordedCall c) =>
            c.method == 'POST' || c.method == 'PUT' || c.method == 'PATCH',
      )
      .toList(growable: false);

  static Future<_DraftAndRecoveryTlsHarness> start({
    Duration clientTimeout = const Duration(seconds: 5),
    DateTime? initialServerUtc,
    GroupRole initialRole = GroupRole.owner,
    ServerNodeBaselineInfo initialBaseline =
        const ServerNodeBaselineInfo.modernFreeze(),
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

    int currentMonotonicMs = 10000;
    DateTime currentServerUtc =
        initialServerUtc ?? DateTime.utc(2026, 9, 1, 10);
    DateTime currentLocalWallUtc = currentServerUtc;
    ServerNodeBaselineInfo activeBaseline = initialBaseline;

    final TrustedServerClockTracker clockTracker = TrustedServerClockTracker(
      bootId: 'boot_m3_p3_test_epoch_1',
      monotonicMillisProvider: () => currentMonotonicMs,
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
      groupRole: initialRole,
      bookId: 201,
    );

    final FortuneApiClient apiClient = FortuneApiClient(
      origin: origin,
      tlsClientFactory: tlsFactory,
      activeSessionVault: sessionVault,
      outboxStore: outboxStore,
      clockTracker: clockTracker,
      scopeReader: activeScopeCubit,
      timeout: clientTimeout,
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
    final GroupsBooksApiService groupsBooksSvc =
        GroupsBooksApiService(apiClientProvider: () => apiClient);
    final QuickAddApiService quickAddApi =
        QuickAddApiService(apiClientProvider: () => apiClient);

    final QuickAddCubit quickAddCubit = QuickAddCubit(
      apiService: quickAddApi,
      activeScopeCubit: activeScopeCubit,
      dictionariesLookupPort: dictsSvc,
      accountsLookupPort: accountsSvc,
      fxRateLookupPort: currSvc,
      scopeGovernanceLookupPort: groupsBooksSvc,
      filePickerPort: filePickerPort,
      preferencesDriver: preferencesDriver,
      secureVault: vault,
      receiptOwnerCubit: receiptOwnerCubit,
      coordinationCubit: coordinationCubit,
      toastController: toastController,
      utcNowProvider: () => currentServerUtc,
      localWallClockUtcProvider: () => currentLocalWallUtc,
      clockTrackerProvider: () => clockTracker,
      nodeBaselineProvider: () => activeBaseline,
    );

    final BillsStreamCubit billsStreamCubit = BillsStreamCubit(
      apiService: BillsApiService(apiClientProvider: () => apiClient),
      activeScopeCubit: activeScopeCubit,
      dictionariesLookupPort: dictsSvc,
      accountsLookupPort: accountsSvc,
      receiptOwnerCubit: receiptOwnerCubit,
      coordinationCubit: coordinationCubit,
      modalHostCubit: modalHostCubit,
      nodeBaselineProvider: () => activeBaseline,
      autoLoadOnInit: false,
    );

    final DashboardCubit dashboardCubit = DashboardCubit(
      apiService: DashboardApiService(apiClientProvider: () => apiClient),
      activeScopeCubit: activeScopeCubit,
      coordinationCubit: coordinationCubit,
      modalHostCubit: modalHostCubit,
      nodeBaselineProvider: () => activeBaseline,
      autoLoadOnInit: false,
    );

    final _DraftAndRecoveryTlsHarness harness = _DraftAndRecoveryTlsHarness._(
      server: server,
      origin: origin,
      secureVault: vault,
      preferencesDriver: preferencesDriver,
      clockTracker: clockTracker,
      apiClient: apiClient,
      activeScopeCubit: activeScopeCubit,
      receiptOwnerCubit: receiptOwnerCubit,
      amountMaskCubit: amountMaskCubit,
      coordinationCubit: coordinationCubit,
      modalHostCubit: modalHostCubit,
      filePickerPort: filePickerPort,
      toastController: toastController,
      editorRegistry: editorRegistry,
      quickAddCubit: quickAddCubit,
      billsStreamCubit: billsStreamCubit,
      dashboardCubit: dashboardCubit,
      getMonotonicMs: () => currentMonotonicMs,
      setMonotonicMs: (int v) => currentMonotonicMs = v,
      getServerHttpDateUtc: () => currentServerUtc,
      setServerHttpDateUtc: (DateTime d) => currentServerUtc = d,
      getLocalWallUtc: () => currentLocalWallUtc,
      setLocalWallUtc: (DateTime d) => currentLocalWallUtc = d,
      getBaseline: () => activeBaseline,
      setBaseline: (ServerNodeBaselineInfo b) => activeBaseline = b,
    ).._seedMultiGroupMultiBookData();

    server.listen(harness._handleRequest);
    await quickAddCubit.refreshBookAndGroupMetadata();
    await quickAddCubit.reloadEncryptedDraftsAndPendingState();
    harness.recordedCalls.clear();
    return harness;
  }

  void _seedMultiGroupMultiBookData() {
    mockGroups = <Map<String, Object?>>[
      <String, Object?>{
        'groupId': 10,
        'groupName': '家庭主账组',
        'defaultCurrency': 'CNY',
        'enable': true,
        'roleType': 1,
        'defaultBookId': 201,
      },
      <String, Object?>{
        'groupId': 20,
        'groupName': '海外专项组',
        'defaultCurrency': 'USD',
        'enable': true,
        'roleType': 1,
        'defaultBookId': 202,
      },
    ];
    mockActiveBooksByGroup = <int, List<Map<String, Object?>>>{
      10: <Map<String, Object?>>[
        <String, Object?>{
          'bookId': 201,
          'groupId': 10,
          'bookName': '日常家庭账本',
          'defaultCurrency': 'CNY',
          'enable': true,
          'recycleBin': false,
        },
      ],
      20: <Map<String, Object?>>[
        <String, Object?>{
          'bookId': 202,
          'groupId': 20,
          'bookName': '美元旅行账本',
          'defaultCurrency': 'USD',
          'enable': true,
          'recycleBin': false,
        },
      ],
    };
    mockRecycledBooksByGroup = <int, List<Map<String, Object?>>>{
      10: <Map<String, Object?>>[],
      20: <Map<String, Object?>>[],
    };

    final List<Map<String, Object?>> g10Accounts = <Map<String, Object?>>[
      <String, Object?>{
        'accountId': 101,
        'groupId': 10,
        'accountName': '招行储蓄卡',
        'accountType': 1,
        'currencyCode': 'CNY',
        'balance': '15800.00',
        'enable': true,
        'recycleBin': false,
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
        'recycleBin': false,
        'include': true,
        'canExpense': true,
        'canIncome': true,
        'canTransferOut': true,
        'canTransferIn': true,
      },
    ];
    final List<Map<String, Object?>> g20Accounts = <Map<String, Object?>>[
      <String, Object?>{
        'accountId': 2010,
        'groupId': 20,
        'accountName': 'Chase Checking',
        'accountType': 1,
        'currencyCode': 'USD',
        'balance': '3600.00',
        'enable': true,
        'recycleBin': false,
        'include': true,
        'canExpense': true,
        'canIncome': true,
        'canTransferOut': true,
        'canTransferIn': true,
      },
    ];
    mockEnabledAccountsByGroup = <int, List<Map<String, Object?>>>{
      10: List<Map<String, Object?>>.of(g10Accounts),
      20: List<Map<String, Object?>>.of(g20Accounts),
    };
    mockAllAccountsByGroup = <int, List<Map<String, Object?>>>{
      10: List<Map<String, Object?>>.of(g10Accounts),
      20: List<Map<String, Object?>>.of(g20Accounts),
    };

    mockExpenseCategoriesByBook = <int, List<Map<String, Object?>>>{
      201: <Map<String, Object?>>[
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
      ],
      202: <Map<String, Object?>>[
        <String, Object?>{
          'categoryId': 211,
          'bookId': 202,
          'categoryName': 'Hotel & Flight',
          'categoryType': 1,
          'parentId': -1,
          'enable': true,
        },
      ],
    };
    mockIncomeCategoriesByBook = <int, List<Map<String, Object?>>>{
      201: <Map<String, Object?>>[
        <String, Object?>{
          'categoryId': 21,
          'bookId': 201,
          'categoryName': '薪资奖金',
          'categoryType': 2,
          'parentId': -1,
          'enable': true,
        },
      ],
      202: <Map<String, Object?>>[
        <String, Object?>{
          'categoryId': 221,
          'bookId': 202,
          'categoryName': 'Travel Refund',
          'categoryType': 2,
          'parentId': -1,
          'enable': true,
        },
      ],
    };
    mockOrderDetailById = <int, Map<String, Object?>>{
      701: <String, Object?>{
        'orderId': 701,
        'bookId': 201,
        'type': 1,
        'status': 200,
        'reconciliationStatus': 'READY',
        'currencyCode': 'CNY',
        'version': 3,
        'title': 'Q4 差旅报销单',
        'pendingAmount': '500.00',
        'allowedEntryActions': <String>['ADVANCE', 'REIMBURSE'],
      },
    };
  }

  Future<void> _handleRequest(HttpRequest req) async {
    final BytesBuilder builder = BytesBuilder(copy: false);
    await for (final List<int> chunk in req) {
      builder.add(chunk);
    }
    final Uint8List rawBody = builder.takeBytes();
    final Map<String, String> headers = <String, String>{};
    req.headers.forEach((String k, List<String> vals) {
      headers[k.toLowerCase()] = vals.join(', ');
    });
    final String path = req.uri.path;
    recordedCalls.add(
      _RecordedCall(
        method: req.method,
        path: path,
        query: req.uri.queryParameters,
        headers: headers,
        rawBody: rawBody,
      ),
    );

    void setCommonDateHeader() {
      req.response.headers.set('Date', HttpDate.format(serverHttpDateUtc));
    }

    void replyJson(
      Object? data, {
      int code = 0,
      String msg = 'OK',
      Map<String, String> extraHeaders = const <String, String>{},
    }) {
      req.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.json;
      setCommonDateHeader();
      extraHeaders.forEach((String k, String v) {
        req.response.headers.set(k, v);
      });
      req.response.write(
        jsonEncode(<String, Object?>{
          'code': code,
          'msg': msg,
          'data': data,
        }),
      );
    }

    // ── POST /fortune/bill/add 故障注入与删后回放三态矩阵 ──
    if (req.method == 'POST' && path == '/fortune/bill/add') {
      switch (billAddFaultMode) {
        case _BillAddFaultMode.abruptDisconnectMidFlight:
          final Socket rawSocket =
              await req.response.detachSocket(writeHeaders: false);
          rawSocket.destroy();
          return;
        case _BillAddFaultMode.hangPastTimeout:
          await Future<void>.delayed(const Duration(milliseconds: 950));
          try {
            req.response.statusCode = HttpStatus.gatewayTimeout;
            await req.response.close();
          } on Object {
            // 客户端已超时主动断开 socket
          }
          return;
        case _BillAddFaultMode.http200Code500:
          replyJson(null, code: 500, msg: 'Transient DB lock wait timeout');
          await req.response.close();
          return;
        case _BillAddFaultMode.http200TruncatedJson:
          req.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.json;
          setCommonDateHeader();
          req.response.write('{"code":0,"da');
          await req.response.close();
          return;
        case _BillAddFaultMode.http200Conflict28016:
          replyJson(
            null,
            code: 28016,
            msg: '相同 X-Client-Request-Id 携带了不同的请求体摘要',
          );
          await req.response.close();
          return;
        case _BillAddFaultMode.http200Validation103:
          replyJson(
            null,
            code: 103,
            msg: '标题或业务校验参数不合法',
          );
          await req.response.close();
          return;
        case _BillAddFaultMode.http200ReplayedActive:
          final int id = nextCreatedBillId++;
          replyJson(
            id,
            extraHeaders: const <String, String>{
              'X-Fortune-Idempotent-Replayed': 'true',
              'X-Fortune-Bill-Lifecycle': 'ACTIVE',
            },
          );
          await req.response.close();
          return;
        case _BillAddFaultMode.http200ReplayedRecycled:
          final int id = nextCreatedBillId++;
          replyJson(
            id,
            extraHeaders: const <String, String>{
              'X-Fortune-Idempotent-Replayed': 'true',
              'X-Fortune-Bill-Lifecycle': 'RECYCLED',
            },
          );
          await req.response.close();
          return;
        case _BillAddFaultMode.http200ReplayedDeleted:
          final int id = nextCreatedBillId++;
          replyJson(
            id,
            extraHeaders: const <String, String>{
              'X-Fortune-Idempotent-Replayed': 'true',
              'X-Fortune-Bill-Lifecycle': 'DELETED',
            },
          );
          await req.response.close();
          return;
        case _BillAddFaultMode.normalSuccess:
          final int id = nextCreatedBillId++;
          replyJson(id);
          await req.response.close();
          return;
      }
    }

    if (path == '/fortune/group/getPage') {
      replyJson(<String, Object?>{
        'rows': mockGroups,
        'total': mockGroups.length,
      });
    } else if (path == '/fortune/group/getEnableList') {
      replyJson(
        mockGroups
            .where((Map<String, Object?> g) => g['enable'] == true)
            .toList(),
      );
    } else if (path == '/fortune/book/base/getPage') {
      final int gid = int.tryParse(req.uri.queryParameters['groupId'] ?? '') ??
          (activeScopeCubit.state.snapshot.groupId ?? 10);
      final bool rec = req.uri.queryParameters['recycleBin'] == 'true';
      final List<Map<String, Object?>> rows = rec
          ? (mockRecycledBooksByGroup[gid] ?? const <Map<String, Object?>>[])
          : (mockActiveBooksByGroup[gid] ?? const <Map<String, Object?>>[]);
      replyJson(<String, Object?>{'rows': rows, 'total': rows.length});
    } else if (path.startsWith('/fortune/book/base/') &&
        path.endsWith('/getEnableList')) {
      final List<String> segs = path.split('/');
      final int gid = int.tryParse(segs[segs.length - 2]) ?? 10;
      replyJson(mockActiveBooksByGroup[gid] ?? const <Map<String, Object?>>[]);
    } else if (path.contains('/fortune/account/') &&
        path.endsWith('/getEnableList')) {
      final List<String> segs = path.split('/');
      final int gid = int.tryParse(segs[segs.length - 2]) ?? 10;
      replyJson(
        mockEnabledAccountsByGroup[gid] ?? const <Map<String, Object?>>[],
      );
    } else if (path == '/fortune/account/getPage') {
      final int gid = int.tryParse(req.uri.queryParameters['groupId'] ?? '') ??
          (activeScopeCubit.state.snapshot.groupId ?? 10);
      final bool rec = req.uri.queryParameters['recycleBin'] == 'true';
      final List<Map<String, Object?>> all =
          mockAllAccountsByGroup[gid] ?? const <Map<String, Object?>>[];
      final List<Map<String, Object?>> filtered = all
          .where((Map<String, Object?> a) => (a['recycleBin'] == true) == rec)
          .toList(growable: false);
      replyJson(<String, Object?>{'rows': filtered, 'total': filtered.length});
    } else if (path == '/fortune/category/getList' ||
        (path.contains('/fortune/category/') &&
            path.endsWith('/getEnableList'))) {
      int bid = int.tryParse(req.uri.queryParameters['bookId'] ?? '') ?? 0;
      if (bid <= 0) {
        final List<String> segs = path.split('/');
        for (final String s in segs) {
          final int? parsed = int.tryParse(s);
          if (parsed != null && parsed > 0) {
            bid = parsed;
            break;
          }
        }
      }
      if (bid <= 0) {
        bid = activeScopeCubit.state.snapshot.bookId ?? 201;
      }
      final String catType = req.uri.queryParameters['categoryType'] ?? '';
      final List<Map<String, Object?>> exp =
          mockExpenseCategoriesByBook[bid] ?? const <Map<String, Object?>>[];
      final List<Map<String, Object?>> inc =
          mockIncomeCategoriesByBook[bid] ?? const <Map<String, Object?>>[];
      if (catType == '1') {
        replyJson(exp);
      } else if (catType == '2') {
        replyJson(inc);
      } else {
        replyJson(<Map<String, Object?>>[...exp, ...inc]);
      }
    } else if (path.contains('/fortune/tag/') ||
        path.contains('/fortune/payee/') ||
        path.contains('/fortune/member/') ||
        path == '/fortune/include/getCategoryExpense') {
      replyJson(const <Object?>[]);
    } else if (path == '/fortune/currency') {
      replyJson(const <Map<String, Object?>>[
        <String, Object?>{
          'currencyName': 'CNY',
          'baseCurrency': 'USD',
          'rate': '7.2450',
        },
      ]);
    } else if (path == '/fortune/bill/getPage') {
      replyJson(<String, Object?>{
        'rows': mockBillPageRows,
        'total': mockBillPageRows.length,
        'bookRevision': nodeBaseline.supportsM0S4KeysetAndBookRevision
            ? 12
            : null,
      });
    } else if (path.startsWith('/fortune/finance/order/v2/')) {
      final List<String> segs =
          path.split('/').where((String s) => s.isNotEmpty).toList();
      if (segs.length == 6 && segs[5] == 'summary') {
        replyJson(<String, Object?>{
          'pendingEntryCount': 0,
          'readyPendingEntryCount': 0,
        });
      } else if (segs.length == 6 && segs[5] == 'page') {
        replyJson(<String, Object?>{'rows': const <Object?>[], 'total': 0});
      } else if (req.method == 'GET' && segs.length == 6) {
        final int orderId = int.tryParse(segs[5]) ?? 0;
        final Map<String, Object?>? detail = mockOrderDetailById[orderId];
        if (detail == null) {
          replyJson(null, code: 30001, msg: '关联单据不存在');
        } else {
          replyJson(detail);
        }
      } else {
        replyJson(null);
      }
    } else {
      replyJson(<String, Object?>{'rows': const <Object?>[], 'total': 0});
    }
    await req.response.close();
  }

  Future<void> dispose() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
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

void _assertAllRawPersistedStorageZeroPlaintext({
  required InMemoryLegacyPreferencesDriver preferencesDriver,
  required InMemorySecureVault secureVault,
  required List<String> forbiddenPlaintexts,
}) {
  preferencesDriver.rawMap.forEach((String k, Object? v) {
    final String dump = '$k => $v';
    for (final String secret in forbiddenPlaintexts) {
      expect(
        dump.contains(secret),
        isFalse,
        reason: 'Preferences 持久化层出现未加密明文残留 "$secret" (key=$k)',
      );
    }
  });
  secureVault.rawBackingStore.forEach((String k, String v) {
    final String dump = '$k => $v';
    for (final String secret in forbiddenPlaintexts) {
      expect(
        dump.contains(secret),
        isFalse,
        reason: 'SecureVault 命名空间出现业务明文残留 "$secret" (key=$k)',
      );
    }
  });
}

void main() {
  HttpOverrides.global = null;

  setUp(() {
    HttpOverrides.global = null;
  });

  group(
    'G-M3-03 (Suite 1) 五元组 AES-256-GCM 静态加密双槽草稿箱、AAD 跨账本防篡改、不透明高对比覆盖仲裁、访客只读冻结与跨账本四项归航预检门禁',
    () {
      testWidgets(
        'AES-256-GCM 静态密文零明文残留、create/edit 双槽与 preCopyBuffer 物理隔离、0 字节附件二进制落盘、跨账本 AAD 移植必抛 CipherAuthenticationFailedException 与用户级密码学粉碎',
        (WidgetTester tester) async {
          final _DraftAndRecoveryTlsHarness harness = await _runRealAsync(
            tester,
            _DraftAndRecoveryTlsHarness.start,
          );
          addTearDown(() async {
            await tester.runAsync(harness.dispose);
          });

          // 1. 挂入一张带独特明文字节特征的附件，录入敏感标题/金额/备注并暂存至 create 草稿槽
          final Uint8List rawSecretAttachmentBytes = Uint8List.fromList(
            utf8.encode('RAW_PNG_SECRET_PAYLOAD_7788_DO_NOT_PERSIST_IN_DRAFT'),
          );
          final String rawSecretBase64 = base64Encode(rawSecretAttachmentBytes);
          harness.filePickerPort.nextReceiptBatch =
              <PickedAttachmentDescriptor>[
            PickedAttachmentDescriptor(
              fileName: 'secret_invoice.png',
              mimeType: 'image/png',
              sizeBytes: rawSecretAttachmentBytes.length,
              bytes: rawSecretAttachmentBytes,
            ),
          ];

          await _runRealVoid(tester, harness.quickAddCubit.enterCleanCreate);
          harness.quickAddCubit
            ..selectPrimaryCategory(11, categoryName: '餐饮美食')
            ..onUserEditedMainExpression('6543.21')
            ..setCustomTitle('年终私密分红98765')
            ..onUserEditedRemark('绝密卡尾号4321备注');
          await _runRealVoid(
            tester,
            () => harness.quickAddCubit.selectPrimaryAccount(101),
          );
          await _runRealVoid(
            tester,
            harness.quickAddCubit.pickAndAddAttachments,
          );
          expect(harness.quickAddCubit.state.activeAttachmentCount, 1);

          final bool stashedCreate = await _runRealAsync<bool>(
            tester,
            () => harness.quickAddCubit.stashOrArbitrateCurrentDraft(
              groupName: '家庭主账组',
              bookName: '日常家庭账本',
            ),
          );
          expect(stashedCreate, isTrue);
          expect(
            harness.quickAddCubit.state.currentBookCreateDraft,
            isNotNull,
          );
          expect(
            harness.quickAddCubit.state.currentBookCreateDraft!
                .omittedAttachmentCount,
            1,
          );

          // 2. 同时在同账本 (G1=10, B1=201) 打开编辑流水 #5001 并暂存至 edit 草稿槽 -> 双槽独立共存互不覆盖！
          final FortuneBillDto existingBill = FortuneBillDto(
            billId: 5001,
            bookId: 201,
            title: '历史物业水电单',
            tradeTime: '2026-09-01 08:30:00',
            billType: 1,
            amount: DecimalMoney.parse('388.50'),
            accountId: 101,
            accountName: '招行储蓄卡',
            remark: '原编辑前备注',
            categoryAmountPair: <BillCategoryAmountDto>[
              BillCategoryAmountDto(
                categoryId: 12,
                categoryName: '交通出行',
                amount: DecimalMoney.parse('388.50'),
              ),
            ],
          );
          await _runRealVoid(
            tester,
            () => harness.quickAddCubit.enterEditExisting(existingBill),
          );
          harness.quickAddCubit.onUserEditedRemark('编辑槽专属密文备注8899');
          final bool stashedEdit = await _runRealAsync<bool>(
            tester,
            () => harness.quickAddCubit.stashOrArbitrateCurrentDraft(
              groupName: '家庭主账组',
              bookName: '日常家庭账本',
            ),
          );
          expect(stashedEdit, isTrue);
          expect(harness.quickAddCubit.state.currentBookCreateDraft, isNotNull);
          expect(harness.quickAddCubit.state.currentBookEditDraft, isNotNull);

          // 3. 验证「复制同款」preCopyBuffer 与双槽草稿箱物理隔离：进入复制同款并放弃，不触碰也不污染 create / edit 任一草稿槽！
          await _runRealVoid(
            tester,
            () => harness.quickAddCubit.enterCopySameStyle(existingBill),
          );
          harness.quickAddCubit
            ..setCustomTitle('复制态瞬时脏标题不应入草稿')
            ..onUserEditedMainExpression('99999.99');
          final bool copyStashAttempt = await _runRealAsync<bool>(
            tester,
            harness.quickAddCubit.stashOrArbitrateCurrentDraft,
          );
          expect(copyStashAttempt, isFalse);
          harness.quickAddCubit.discardCopyAndCreateNew();

          // 4. 全量扫描底层存储：任何标题、金额、备注、附件原字节及 Base64 字符串 100% 零明文出现！
          _assertAllRawPersistedStorageZeroPlaintext(
            preferencesDriver: harness.preferencesDriver,
            secureVault: harness.secureVault,
            forbiddenPlaintexts: <String>[
              '年终私密分红98765',
              '绝密卡尾号4321备注',
              '6543.21',
              '编辑槽专属密文备注8899',
              '388.50',
              '复制态瞬时脏标题不应入草稿',
              'RAW_PNG_SECRET_PAYLOAD_7788',
              rawSecretBase64,
            ],
          );

          // 5. 反向安全自检：将账本 B1(201) 的合法密文原封不动拷入同用户账本 B2(202) 的存储键 -> 五元组 AAD 不匹配必抛 CipherAuthenticationFailedException！
          final EncryptedDraftAndPendingStore store =
              harness.quickAddCubit.encryptedDraftAndPendingStore!;
          final DraftSlotKey b1CreateKey = DraftSlotKey(
            serverId: harness.origin.originId,
            userId: 1001,
            groupId: 10,
            bookId: 201,
            slot: DraftSlotKind.create,
          );
          final DraftSlotKey b2CreateKey = DraftSlotKey(
            serverId: harness.origin.originId,
            userId: 1001,
            groupId: 10,
            bookId: 202,
            slot: DraftSlotKind.create,
          );
          final String b1CipherEnvelope = await _runRealAsync<String>(
            tester,
            () async =>
                (await harness.preferencesDriver.readString(
                  b1CreateKey.toStorageKey(),
                ))!,
          );
          await _runRealVoid(
            tester,
            () => harness.preferencesDriver.writeString(
              b2CreateKey.toStorageKey(),
              b1CipherEnvelope,
            ),
          );
          await expectLater(
            () => store.readDraft(b2CreateKey),
            throwsA(isA<CipherAuthenticationFailedException>()),
          );

          // 篡改密文 1 个字节同样立即触发 GCM 128-bit Tag 认证失败
          final Map<String, Object?> parsedEnv =
              (jsonDecode(b1CipherEnvelope) as Map<Object?, Object?>).map(
                (Object? k, Object? v) =>
                    MapEntry<String, Object?>(k.toString(), v),
              );
          final Uint8List ctBytes = base64Decode(parsedEnv['ct'].toString());
          ctBytes[0] ^= 0x01;
          parsedEnv['ct'] = base64Encode(ctBytes);
          await _runRealVoid(
            tester,
            () => harness.preferencesDriver.writeString(
              b2CreateKey.toStorageKey(),
              jsonEncode(parsedEnv),
            ),
          );
          await expectLater(
            () => store.readDraft(b2CreateKey),
            throwsA(isA<CipherAuthenticationFailedException>()),
          );
          await _runRealVoid(
            tester,
            () => harness.preferencesDriver.remove(b2CreateKey.toStorageKey()),
          );

          // 6. 验证 DraftKeyringStore.destroyKeysForUserScope 密码学粉碎：销毁 256-bit DEK 后旧密文无法用新密钥解出
          final DraftKeyringStore keyring =
              DraftKeyringStore(secureVault: harness.secureVault);
          await _runRealVoid(
            tester,
            () => keyring.destroyKeysForUserScope(
              serverOriginKey: harness.origin.originId,
              userId: 1001,
            ),
          );
          expect(
            await _runRealAsync<bool>(
              tester,
              () => keyring.hasMasterDek(
                serverOriginKey: harness.origin.originId,
                userId: 1001,
              ),
            ),
            isFalse,
          );
          await expectLater(
            () => store.readDraft(b1CreateKey),
            throwsA(isA<CipherAuthenticationFailedException>()),
          );
        },
      );

      testWidgets(
        '宽屏右侧常驻工作台唯一双槽草稿锚点、冷启动默认只读查看态、不透明 #FEF2F2/#281114 高对比覆盖仲裁卡（含 hideAmounts 脱敏）与 VISITOR(3) 只读冻结保护闭环',
        (WidgetTester tester) async {
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            tester.view.resetDisplayFeatures();
          });

          final _DraftAndRecoveryTlsHarness harness = await _runRealAsync(
            tester,
            _DraftAndRecoveryTlsHarness.start,
          );
          addTearDown(() async {
            await tester.runAsync(harness.dispose);
          });

          // 1. 宽屏折叠双屏姿态 (1800x1600, 物理折痕 x=896..904) 冷启动核验：
          //    - selectedBillId == null && companionFocus == QuickAddCompanionFocus.inspect；
          //    - 双槽草稿箱唯一挂载于右屏常驻记账工作台 (rect.left >= 904)，左屏总览/主流水零重复草稿横幅！
          expect(harness.quickAddCubit.state.selectedBillId, isNull);
          expect(
            harness.quickAddCubit.state.companionFocus,
            QuickAddCompanionFocus.inspect,
          );

          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = const Size(1800.0, 1600.0);
          tester.view.displayFeatures = const <DisplayFeature>[
            DisplayFeature(
              bounds: Rect.fromLTWH(896.0, 0.0, 8.0, 1600.0),
              type: DisplayFeatureType.hinge,
              state: DisplayFeatureState.postureFlat,
            ),
          ];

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
          await _pumpSettledFrames(tester);

          final Finder draftAnchorFinder = find.byKey(
            const ValueKey<String>('quick_add_dual_slot_draft_box_anchor'),
          );
          expect(draftAnchorFinder, findsOneWidget);
          final Rect anchorRect = tester.getRect(draftAnchorFinder);
          expect(
            anchorRect.left,
            greaterThanOrEqualTo(904.0),
            reason: '宽屏双槽草稿箱必须唯一位于右侧常驻工作台，严禁侵入左屏或跨越折痕',
          );

          // 2. 先存入第一份草稿 (6543.21 / 首份采购草稿)，再修改为 (1288.00 / 第二份差旅草稿) 再次点暂存 -> 弹出不透明 #FEF2F2 高对比覆盖仲裁卡！
          harness.quickAddCubit
            ..selectPrimaryCategory(11, categoryName: '餐饮美食')
            ..onUserEditedMainExpression('6543.21')
            ..setCustomTitle('首份采购草稿');
          await _runRealVoid(
            tester,
            () => harness.quickAddCubit.selectPrimaryAccount(101),
          );
          await _pumpSettledFrames(tester);
          await _tapAndWaitSocket(
            tester,
            find.byKey(const ValueKey<String>('quick_add_stash_draft_btn')),
          );
          expect(
            harness.quickAddCubit.state.draftLifecycleState,
            DraftSlotLifecycleState.slotStoredActive,
          );

          harness.quickAddCubit
            ..selectPrimaryCategory(12, categoryName: '交通出行')
            ..onUserEditedMainExpression('1288.00')
            ..setCustomTitle('第二份差旅草稿');
          await _pumpSettledFrames(tester);
          await _tapAndWaitSocket(
            tester,
            find.byKey(const ValueKey<String>('quick_add_stash_draft_btn')),
          );

          expect(
            harness.quickAddCubit.state.draftLifecycleState,
            DraftSlotLifecycleState.overwriteArbitration,
          );
          final Finder arbCardFinder = find.byKey(
            const ValueKey<String>('quick_add_overwrite_arbitration_card'),
          );
          expect(arbCardFinder, findsOneWidget);

          // 核验亮色不透明 #FEF2F2 底板、#991B1B 标题与 #9A5200 双向变更明细及 >= 44x44pt 双出口
          final DecoratedBox arbBox =
              tester.widget<DecoratedBox>(arbCardFinder);
          final BoxDecoration arbDeco = arbBox.decoration as BoxDecoration;
          expect(arbDeco.color, const Color(0xFFFEF2F2));

          final Text diffWidget = tester.widget<Text>(
            find.byKey(
              const ValueKey<String>('quick_add_overwrite_arbitration_diff_text'),
            ),
          );
          expect(diffWidget.data, contains('↔ 变更明细'));
          expect(diffWidget.data, contains('6,543.21'));
          expect(diffWidget.data, contains('1,288.00'));
          expect(diffWidget.style?.color, const Color(0xFF9A5200));

          final Size overwriteBtnSize = tester.getSize(
            find.byKey(
              const ValueKey<String>('quick_add_arbitration_overwrite_btn'),
            ),
          );
          final Size keepPrevBtnSize = tester.getSize(
            find.byKey(
              const ValueKey<String>('quick_add_arbitration_keep_prev_btn'),
            ),
          );
          expect(overwriteBtnSize.height, greaterThanOrEqualTo(44.0));
          expect(keepPrevBtnSize.height, greaterThanOrEqualTo(44.0));

          // 开启 hideAmounts == true：覆盖仲裁卡中的 6543.21 与 1288.00 必须 100% 掩码脱敏零明文泄漏！
          harness.amountMaskCubit.setHideAmounts(true);
          await _pumpSettledFrames(tester);
          _assertZeroSensitiveSubstringLeakage(
            tester,
            const <String>['6,543.21', '6543.21', '1,288.00', '1288.00'],
          );
          harness.amountMaskCubit.setHideAmounts(false);
          await _pumpSettledFrames(tester);

          // 先点「保留上一份草稿」验证原 6543.21 未被覆盖；再重新触发点「覆盖为当前草稿」验证更新为 1288.00
          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('quick_add_arbitration_keep_prev_btn'),
            ),
          );
          expect(find.textContaining('首份采购草稿'), findsOneWidget);

          await _tapAndWaitSocket(
            tester,
            find.byKey(const ValueKey<String>('quick_add_stash_draft_btn')),
          );
          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('quick_add_arbitration_overwrite_btn'),
            ),
          );
          expect(find.textContaining('第二份差旅草稿'), findsOneWidget);

          // 3. 动态降级当前分组角色为 VISITOR(3) -> 立即进入 VisitorFrozenReadOnly 只读冻结保护态！
          await _runRealVoid(tester, () async {
            harness.activeScopeCubit.switchActiveBookScope(
              groupId: 10,
              groupRole: GroupRole.visitor,
              bookId: 201,
              baseCurrency: 'CNY',
            );
            await Future<void>.delayed(const Duration(milliseconds: 240));
          });
          await _pumpSettledFrames(tester);

          expect(harness.quickAddCubit.state.isVisitorDraftFrozen, isTrue);
          expect(
            harness.quickAddCubit.state.draftLifecycleState,
            DraftSlotLifecycleState.visitorFrozenReadOnly,
          );
          expect(
            find.byKey(
              const ValueKey<String>('quick_add_visitor_frozen_draft_banner'),
            ),
            findsOneWidget,
          );
          // 恢复 / 放弃 / 暂存可变按钮 100% 隐藏，且直接调 Cubit 方法亦硬阻断返回 false
          expect(
            find.byKey(
              const ValueKey<String>('quick_add_restore_draft_btn_201_create'),
            ),
            findsNothing,
          );
          expect(
            find.byKey(
              const ValueKey<String>('quick_add_discard_draft_btn_201_create'),
            ),
            findsNothing,
          );
          expect(
            find.byKey(const ValueKey<String>('quick_add_stash_draft_btn')),
            findsNothing,
          );

          final DraftSlotKey slot201Create = DraftSlotKey(
            serverId: harness.origin.originId,
            userId: 1001,
            groupId: 10,
            bookId: 201,
            slot: DraftSlotKind.create,
          );
          expect(
            await _runRealAsync<bool>(
              tester,
              () => harness.quickAddCubit.restoreDraftWithHomingPrecheck(
                slot201Create,
              ),
            ),
            isFalse,
          );
          expect(
            await _runRealAsync<bool>(
              tester,
              () => harness.quickAddCubit.discardStoredDraftSlot(slot201Create),
            ),
            isFalse,
          );

          // 开放只读「预览备忘」与「复制全部备忘」（开启 hideAmounts 时备忘文本同步掩码脱敏）
          harness.amountMaskCubit.setHideAmounts(true);
          await _pumpSettledFrames(tester);
          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('quick_add_frozen_preview_btn_201_create'),
            ),
            wait: const Duration(milliseconds: 40),
          );
          expect(
            find.byKey(
              const ValueKey<String>(
                'quick_add_frozen_memo_preview_201_create',
              ),
            ),
            findsOneWidget,
          );
          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>(
                'quick_add_frozen_copy_memo_btn_201_create',
              ),
            ),
            wait: const Duration(milliseconds: 40),
          );
          expect(
            harness.quickAddCubit.state.lastCopiedFrozenDraftMemo,
            isNotNull,
          );
          expect(
            harness.quickAddCubit.state.lastCopiedFrozenDraftMemo!
                .contains('1,288.00'),
            isFalse,
          );
          expect(
            harness.quickAddCubit.state.lastCopiedFrozenDraftMemo!
                .contains('1288.00'),
            isFalse,
          );
          _assertZeroSensitiveSubstringLeakage(
            tester,
            const <String>['1,288.00', '1288.00'],
          );

          // 恢复 OWNER(1) 写权限后无需丢数据自动解冻回 SlotStoredActive
          harness.amountMaskCubit.setHideAmounts(false);
          await _runRealVoid(tester, () async {
            harness.activeScopeCubit.switchActiveBookScope(
              groupId: 10,
              groupRole: GroupRole.owner,
              bookId: 201,
              baseCurrency: 'CNY',
            );
            await Future<void>.delayed(const Duration(milliseconds: 240));
          });
          await _pumpSettledFrames(tester);
          expect(harness.quickAddCubit.state.isVisitorDraftFrozen, isFalse);
          expect(
            harness.quickAddCubit.state.draftLifecycleState,
            DraftSlotLifecycleState.slotStoredActive,
          );
          expect(
            find.byKey(
              const ValueKey<String>('quick_add_restore_draft_btn_201_create'),
            ),
            findsOneWidget,
          );

          // 360x780 @ 3.0x AX5 极限窄屏字阶零像素溢出核验
          tester.view.displayFeatures = const <DisplayFeature>[];
          tester.view.physicalSize = const Size(360.0, 780.0);
          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(
                size: Size(360.0, 780.0),
                textScaler: TextScaler.linear(3.0),
              ),
              child: FortuneApp(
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
            ),
          );
          await _pumpSettledFrames(tester);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        '跨分组/跨账本 (G1=10, B1=201) -> (G2=20, B2=202) 自动切回原账本归航与四项归航预检反例（原选分类进回收站 + 账户被撤除支出权限 + 单据 V2 版本刷新/硬锁）0 脏发包及重选解锁清槽闭环',
        (WidgetTester tester) async {
          final _DraftAndRecoveryTlsHarness harness = await _runRealAsync(
            tester,
            _DraftAndRecoveryTlsHarness.start,
          );
          addTearDown(() async {
            await tester.runAsync(harness.dispose);
          });

          // 1. 在 (G1=10, B1=201, CNY) 选分类 #11 (餐饮美食) + 账户 #101 (招行储蓄卡) 暂存新建草稿
          await _runRealVoid(tester, harness.quickAddCubit.enterCleanCreate);
          harness.quickAddCubit
            ..selectPrimaryCategory(11, categoryName: '餐饮美食')
            ..onUserEditedMainExpression('268.00')
            ..setCustomTitle('跨账本归航校验单');
          await _runRealVoid(
            tester,
            () => harness.quickAddCubit.selectPrimaryAccount(101),
          );
          expect(
            await _runRealAsync<bool>(
              tester,
              () => harness.quickAddCubit.stashOrArbitrateCurrentDraft(
                groupName: '家庭主账组',
                bookName: '日常家庭账本',
              ),
            ),
            isTrue,
          );

          // 2. 用户切到另一分组账本 (G2=20, B2=202, USD)
          harness.activeScopeCubit.switchActiveBookScope(
            groupId: 20,
            groupRole: GroupRole.owner,
            bookId: 202,
            baseCurrency: 'USD',
          );
          await _runRealVoid(
            tester,
            () => Future<void>.delayed(const Duration(milliseconds: 120)),
          );
          expect(harness.activeScopeCubit.state.snapshot.groupId, 20);
          expect(harness.activeScopeCubit.state.snapshot.bookId, 202);

          // 3. 模拟服务端在草稿留存期间发生两项破坏性元数据变更：
          //    - 账本 B1(201) 的原选分类 #11 (餐饮美食) 被移入分类回收站（从启用列表消失）；
          //    - 分组 G1(10) 的原选账户 #101 (招行储蓄卡) 被管理员关闭了支出权限 (canExpense = false)！
          harness.mockExpenseCategoriesByBook[201] = <Map<String, Object?>>[
            <String, Object?>{
              'categoryId': 12,
              'bookId': 201,
              'categoryName': '交通出行',
              'categoryType': 1,
              'parentId': -1,
              'enable': true,
            },
          ];
          harness.mockEnabledAccountsByGroup[10]![0]['canExpense'] = false;
          harness.mockAllAccountsByGroup[10]![0]['canExpense'] = false;
          harness.recordedCalls.clear();

          // 4. 在 (G2=20, B2=202) 触发恢复属于 (G1=10, B1=201) 的草稿：
          //    - 必须先自动将 ActiveScopeCubit 原子切回 (G1=10, B1=201, CNY)！
          //    - 精确检出分类 #11 失效 + 账户 #101 撤除支出权限两项失败，进入 RestoredWithWarning 并硬锁禁用提交（0 发包）！
          final DraftSlotKey b1Slot = DraftSlotKey(
            serverId: harness.origin.originId,
            userId: 1001,
            groupId: 10,
            bookId: 201,
            slot: DraftSlotKind.create,
          );
          final bool passedPrecheck = await _runRealAsync<bool>(
            tester,
            () => harness.quickAddCubit.restoreDraftWithHomingPrecheck(b1Slot),
          );
          expect(passedPrecheck, isFalse);
          expect(harness.activeScopeCubit.state.snapshot.groupId, 10);
          expect(harness.activeScopeCubit.state.snapshot.bookId, 201);
          expect(harness.activeScopeCubit.state.snapshot.baseCurrency, 'CNY');
          expect(
            harness.quickAddCubit.state.draftLifecycleState,
            DraftSlotLifecycleState.restoredWithWarning,
          );
          expect(
            harness.quickAddCubit.state.homingPrecheckFailures.map(
              (HomingPrecheckFailureItem f) => f.dimension,
            ),
            containsAll(<HomingPrecheckDimension>[
              HomingPrecheckDimension.categoryValidity,
              HomingPrecheckDimension.accountDirectionOrCurrency,
            ]),
          );

          // 此时点击提交必须 100% 本地硬拦截，POST /fortune/bill/add 请求数为 0！
          harness.recordedCalls.clear();
          final QuickAddCommitOutcome? blockedCommit =
              await _runRealNullable<QuickAddCommitOutcome>(
                tester,
                () async => await harness.quickAddCubit.submit(),
              );
          expect(blockedCommit, isNull);
          expect(harness.billAddCalls, isEmpty);

          // 5. 用户重选有效分类 #12 (交通出行) 与具备支出权限的账户 #102 (工商活期卡) -> 自动跃迁至 RestoredInEditor 解锁提交并自动清空草稿槽！
          harness.quickAddCubit.selectPrimaryCategory(
            12,
            categoryName: '交通出行',
          );
          await _runRealVoid(
            tester,
            () => harness.quickAddCubit.selectPrimaryAccount(102),
          );
          expect(harness.quickAddCubit.state.homingPrecheckFailures, isEmpty);
          expect(
            harness.quickAddCubit.state.draftLifecycleState,
            DraftSlotLifecycleState.restoredInEditor,
          );

          final QuickAddCommitOutcome? fixedOutcome =
              await _runRealNullable<QuickAddCommitOutcome>(
                tester,
                () async => await harness.quickAddCubit.submit(),
              );
          expect(fixedOutcome, isNotNull);
          expect(fixedOutcome!.bookId, 201);
          expect(harness.billAddCalls.length, 1);
          expect(
            await _runRealNullable<Object>(
              tester,
              () async =>
                  (await harness.quickAddCubit.encryptedDraftAndPendingStore!
                      .readDraft(b1Slot)) ??
                  'CLEARED',
            ),
            equals('CLEARED'),
          );

          // 6. 预检 ④ 单据 V2 归航校验：正常 READY 刷新最新 expectedVersion (v1 -> v3)；切 REVIEW_REQUIRED 立即进 RestoredWithWarning 硬锁
          await _runRealVoid(
            tester,
            () => harness.quickAddCubit.enterCleanCreate(
              orderContext: FinanceOrderQuickAddContextDto(
                orderId: 701,
                bookId: 201,
                orderType: 1,
                status: 200,
                reconciliationStatus: 'READY',
                currencyCode: 'CNY',
                version: 1,
                title: 'Q4 差旅报销单',
                pendingAmount: DecimalMoney.parse('500.00'),
                allowedEntryActions: const <String>['ADVANCE', 'REIMBURSE'],
              ),
              orderActionCode: 'ADVANCE',
            ),
          );
          harness.quickAddCubit
            ..selectPrimaryCategory(12, categoryName: '交通出行')
            ..onUserEditedMainExpression('120.00');
          await _runRealVoid(
            tester,
            () => harness.quickAddCubit.selectPrimaryAccount(102),
          );
          expect(
            await _runRealAsync<bool>(
              tester,
              harness.quickAddCubit.stashOrArbitrateCurrentDraft,
            ),
            isTrue,
          );

          // 服务端单据版本号升至 3 且仍为 READY -> 归航预检通过并自动刷新 expectedVersion == 3
          expect(
            await _runRealAsync<bool>(
              tester,
              () =>
                  harness.quickAddCubit.restoreDraftWithHomingPrecheck(b1Slot),
            ),
            isTrue,
          );
          expect(harness.quickAddCubit.state.orderContext?.version, 3);

          // 服务端单据变为 REVIEW_REQUIRED -> 归航预检 ④ 拦截进入 RestoredWithWarning
          harness.mockOrderDetailById[701]!['reconciliationStatus'] =
              'REVIEW_REQUIRED';
          expect(
            await _runRealAsync<bool>(
              tester,
              () =>
                  harness.quickAddCubit.restoreDraftWithHomingPrecheck(b1Slot),
            ),
            isFalse,
          );
          expect(
            harness.quickAddCubit.state.draftLifecycleState,
            DraftSlotLifecycleState.restoredWithWarning,
          );
          expect(
            harness.quickAddCubit.state.homingPrecheckFailures.any(
              (HomingPrecheckFailureItem f) =>
                  f.dimension ==
                  HomingPrecheckDimension.orderV2StatusOrAction,
            ),
            isTrue,
          );
        },
      );
    },
  );

  group(
    'G-M3-04 (Suite 2) 写前未决提交持久化锁、双部 SHA-256 摘要、HTTP 200 四组失败反例防误清锁与 X-Fortune-Bill-Lifecycle 删后三态回放门禁',
    () {
      testWidgets(
        '首次 POST /fortune/bill/add 超时建锁 (R1) + 连续注入 HTTP 200 (code=500 / 截断坏 JSON / code=28016 / code=103) 四组反例：500 与截断 JSON 严禁清锁保 R1、28016 停重放转冲突、103 清锁退回编辑器且下次提交必换全新 requestId=R2!=R1',
        (WidgetTester tester) async {
          // 1. 先核验 M0-S7 双部复合 SHA-256 摘要对附件字节与顺序变化的逐位敏感性
          const DualPartPayloadHasher hasher = DualPartPayloadHasher();
          final DualPartPayloadDigest dA = hasher.compute(
            dataJson: const <String, Object?>{
              'bookId': 201,
              'amount': '88.00',
              'billType': 1,
            },
            files: <MultipartAttachmentPart>[
              MultipartAttachmentPart(
                fileName: 'a.png',
                mimeType: 'image/png',
                bytes: Uint8List.fromList(const <int>[1, 2, 3, 4]),
              ),
              MultipartAttachmentPart(
                fileName: 'b.pdf',
                mimeType: 'application/pdf',
                bytes: Uint8List.fromList(const <int>[9, 8, 7, 6]),
              ),
            ],
          );
          final DualPartPayloadDigest dReordered = hasher.compute(
            dataJson: const <String, Object?>{
              'amount': '88.00',
              'billType': 1,
              'bookId': 201,
            },
            files: <MultipartAttachmentPart>[
              MultipartAttachmentPart(
                fileName: 'b.pdf',
                mimeType: 'application/pdf',
                bytes: Uint8List.fromList(const <int>[9, 8, 7, 6]),
              ),
              MultipartAttachmentPart(
                fileName: 'a.png',
                mimeType: 'image/png',
                bytes: Uint8List.fromList(const <int>[1, 2, 3, 4]),
              ),
            ],
          );
          // 键顺序不影响规范化 Part 1，但附件顺序变化必须改变 Part 2 与 Composite SHA-256！
          expect(dA.dataSha256, equals(dReordered.dataSha256));
          expect(
            dA.filesSha256,
            isNot(equals(dReordered.filesSha256)),
          );
          expect(
            dA.compositeSha256,
            isNot(equals(dReordered.compositeSha256)),
          );

          final _DraftAndRecoveryTlsHarness harness = await _runRealAsync(
            tester,
            () => _DraftAndRecoveryTlsHarness.start(
              clientTimeout: const Duration(milliseconds: 700),
            ),
          );
          addTearDown(() async {
            await tester.runAsync(harness.dispose);
          });

          // 2. 首次提交注入弱网超时 (hangPastTimeout) -> 自动持久化加密 PendingSubmissionRecord (requestId = R1)
          await _runRealVoid(tester, harness.quickAddCubit.enterCleanCreate);
          harness.quickAddCubit
            ..selectPrimaryCategory(11, categoryName: '餐饮美食')
            ..onUserEditedMainExpression('199.50')
            ..setCustomTitle('弱网高铁商务餐');
          await _runRealVoid(
            tester,
            () => harness.quickAddCubit.selectPrimaryAccount(101),
          );

          harness.billAddFaultMode = _BillAddFaultMode.hangPastTimeout;
          harness.recordedCalls.clear();

          final QuickAddCommitOutcome? firstAttempt =
              await _runRealNullable<QuickAddCommitOutcome>(
                tester,
                () async => await harness.quickAddCubit.submit(),
              );
          expect(firstAttempt, isNull);
          expect(harness.billAddCalls.length, 1);
          final String r1 = harness.billAddCalls.single.clientRequestId!;
          expect(r1.length, greaterThanOrEqualTo(32));
          expect(harness.quickAddCubit.state.activePendingSubmission, isNotNull);
          expect(
            harness.quickAddCubit.state.activePendingSubmission!.requestId,
            equals(r1),
          );
          expect(harness.receiptOwnerCubit.state.hasActiveReceipt, isFalse);

          // 确认 PendingSubmissionRecord 在磁盘上同样 100% 密文存储零明文
          _assertAllRawPersistedStorageZeroPlaintext(
            preferencesDriver: harness.preferencesDriver,
            secureVault: harness.secureVault,
            forbiddenPlaintexts: const <String>['弱网高铁商务餐', '199.50'],
          );

          // 未决锁驻留期间再次点提交必须 100% 本地硬阻断，绝不发出第 2 个写包！
          final int callsBeforeBlockedTap = harness.billAddCalls.length;
          expect(
            await _runRealNullable<QuickAddCommitOutcome>(
              tester,
              () async => await harness.quickAddCubit.submit(),
            ),
            isNull,
          );
          expect(harness.billAddCalls.length, equals(callsBeforeBlockedTap));

          final EncryptedDraftAndPendingStore store =
              harness.quickAddCubit.encryptedDraftAndPendingStore!;

          // 3. 反例 ①：7 天租约内重连返回 HTTP 200 + {"code": 500, "msg": "..."} -> 严禁误入 LockClearedDone 清锁！必须保锁且保留 R1！
          harness.monotonicMs += 30 * 1000;
          harness.serverHttpDateUtc =
              harness.serverHttpDateUtc.add(const Duration(seconds: 30));
          harness.billAddFaultMode = _BillAddFaultMode.http200Code500;
          final PendingRecoveryStage stage500 =
              await _runRealAsync<PendingRecoveryStage>(
                tester,
                harness.quickAddCubit.attemptPendingSubmissionRecovery,
              );
          expect(stage500, PendingRecoveryStage.replayDeferredRetry);
          expect(harness.billAddCalls.last.clientRequestId, equals(r1));
          expect(harness.quickAddCubit.state.activePendingSubmission, isNotNull);
          expect(
            (await _runRealNullable<PendingSubmissionRecord>(
              tester,
              () async => await store.readPendingSubmission(
                serverId: harness.origin.originId,
                userId: 1001,
                groupId: 10,
                bookId: 201,
              ),
            ))
                ?.requestId,
            equals(r1),
          );
          expect(harness.receiptOwnerCubit.state.hasActiveReceipt, isFalse);

          // 4. 反例 ②：7 天租约内重连返回 HTTP 200 + 半截截断损坏 JSON '{"code":0,"da' -> 严禁清锁！必须保锁且保留 R1！
          harness.monotonicMs += 20 * 1000;
          harness.serverHttpDateUtc =
              harness.serverHttpDateUtc.add(const Duration(seconds: 20));
          harness.billAddFaultMode = _BillAddFaultMode.http200TruncatedJson;
          final PendingRecoveryStage stageTruncated =
              await _runRealAsync<PendingRecoveryStage>(
                tester,
                harness.quickAddCubit.attemptPendingSubmissionRecovery,
              );
          expect(stageTruncated, PendingRecoveryStage.replayDeferredRetry);
          expect(harness.billAddCalls.last.clientRequestId, equals(r1));
          expect(harness.quickAddCubit.state.activePendingSubmission, isNotNull);
          expect(
            (await _runRealNullable<PendingSubmissionRecord>(
              tester,
              () async => await store.readPendingSubmission(
                serverId: harness.origin.originId,
                userId: 1001,
                groupId: 10,
                bookId: 201,
              ),
            ))
                ?.requestId,
            equals(r1),
          );
          expect(harness.receiptOwnerCubit.state.hasActiveReceipt, isFalse);

          // 5. 反例 ③：返回 HTTP 200 + {"code": 28016} -> 立即进入 ReplayConflictManual 停止自动重放，保留锁且 0 成功回执！
          harness.monotonicMs += 20 * 1000;
          harness.serverHttpDateUtc =
              harness.serverHttpDateUtc.add(const Duration(seconds: 20));
          harness.billAddFaultMode = _BillAddFaultMode.http200Conflict28016;
          final PendingRecoveryStage stage28016 =
              await _runRealAsync<PendingRecoveryStage>(
                tester,
                harness.quickAddCubit.attemptPendingSubmissionRecovery,
              );
          expect(stage28016, PendingRecoveryStage.replayConflictManual);
          expect(harness.quickAddCubit.state.activePendingSubmission, isNotNull);
          expect(harness.receiptOwnerCubit.state.hasActiveReceipt, isFalse);

          // 处于 28016 人工冲突裁决态时再次调用 attemptPendingSubmissionRecovery 必须 0 写请求短路！
          final int writeCountAtConflict = harness.billAddCalls.length;
          expect(
            await _runRealAsync<PendingRecoveryStage>(
              tester,
              harness.quickAddCubit.attemptPendingSubmissionRecovery,
            ),
            PendingRecoveryStage.replayConflictManual,
          );
          expect(harness.billAddCalls.length, equals(writeCountAtConflict));

          // 人工确认清理掉 28016 旧锁后，验证反例 ④：首次超时 (R1_103) -> 重放返回 HTTP 200 + {"code": 103} -> 清锁退回编辑器且下次提交必换发全新 R2 != R1_103！
          await _runRealVoid(
            tester,
            harness.quickAddCubit.confirmPendingRecordedAndClearOnly,
          );
          await _runRealVoid(tester, harness.quickAddCubit.enterCleanCreate);
          harness.quickAddCubit
            ..selectPrimaryCategory(11, categoryName: '餐饮美食')
            ..onUserEditedMainExpression('86.00')
            ..setCustomTitle('待修正参数单');
          await _runRealVoid(
            tester,
            () => harness.quickAddCubit.selectPrimaryAccount(101),
          );

          harness.billAddFaultMode = _BillAddFaultMode.abruptDisconnectMidFlight;
          harness.recordedCalls.clear();
          await _runRealNullable<QuickAddCommitOutcome>(
            tester,
            () async => await harness.quickAddCubit.submit(),
          );
          final String r1For103 = harness.billAddCalls.single.clientRequestId!;

          harness.monotonicMs += 15 * 1000;
          harness.serverHttpDateUtc =
              harness.serverHttpDateUtc.add(const Duration(seconds: 15));
          harness.billAddFaultMode = _BillAddFaultMode.http200Validation103;
          final PendingRecoveryStage stage103 =
              await _runRealAsync<PendingRecoveryStage>(
                tester,
                harness.quickAddCubit.attemptPendingSubmissionRecovery,
              );
          expect(stage103, PendingRecoveryStage.replayRejectedEditable);
          expect(harness.quickAddCubit.state.activePendingSubmission, isNull);
          expect(harness.receiptOwnerCubit.state.hasActiveReceipt, isFalse);
          expect(
            await _runRealNullable<Object>(
              tester,
              () async =>
                  (await store.readPendingSubmission(
                    serverId: harness.origin.originId,
                    userId: 1001,
                    groupId: 10,
                    bookId: 201,
                  )) ??
                  'CLEARED',
            ),
            equals('CLEARED'),
          );
          // 原表单数据已无损回填至编辑器供用户修正
          expect(harness.quickAddCubit.state.customTitle, '待修正参数单');
          expect(harness.quickAddCubit.state.mainExpression, '86.00');

          // 用户修改后再次提交：服务端正常返回 code=0，且携带的 X-Client-Request-Id 必须是全新 UUIDv4 (R2 != R1_103)！
          harness.quickAddCubit.setCustomTitle('已修正合法参数单');
          harness.billAddFaultMode = _BillAddFaultMode.normalSuccess;
          harness.nextCreatedBillId = 9905;
          harness.recordedCalls.clear();

          final QuickAddCommitOutcome? resubmitOutcome =
              await _runRealNullable<QuickAddCommitOutcome>(
                tester,
                () async => await harness.quickAddCubit.submit(),
              );
          expect(resubmitOutcome, isNotNull);
          expect(resubmitOutcome!.billId, 9905);
          final String r2 = harness.billAddCalls.single.clientRequestId!;
          expect(r2, isNot(equals(r1For103)));
          expect(harness.receiptOwnerCubit.state.billId, 9905);
        },
      );

      testWidgets(
        'X-Fortune-Bill-Lifecycle (ACTIVE / RECYCLED / DELETED) 删后回放三态精准识别与清锁零双记闭环',
        (WidgetTester tester) async {
          final _DraftAndRecoveryTlsHarness harness = await _runRealAsync(
            tester,
            () => _DraftAndRecoveryTlsHarness.start(
            ),
          );
          addTearDown(() async {
            await tester.runAsync(harness.dispose);
          });

          Future<void> triggerTimeoutPending(String title) async {
            await _runRealVoid(tester, harness.quickAddCubit.enterCleanCreate);
            harness.quickAddCubit
              ..selectPrimaryCategory(11, categoryName: '餐饮美食')
              ..onUserEditedMainExpression('55.00')
              ..setCustomTitle(title);
            await _runRealVoid(
              tester,
              () => harness.quickAddCubit.selectPrimaryAccount(101),
            );
            harness.billAddFaultMode = _BillAddFaultMode.abruptDisconnectMidFlight;
            await _runRealNullable<QuickAddCommitOutcome>(
              tester,
              () async => await harness.quickAddCubit.submit(),
            );
            expect(
              harness.quickAddCubit.state.activePendingSubmission,
              isNotNull,
            );
          }

          // 1. ACTIVE：清锁并正常签发 #9911 入账回执卡
          await triggerTimeoutPending('三态校验-ACTIVE');
          harness.nextCreatedBillId = 9911;
          harness.monotonicMs += 10 * 1000;
          harness.serverHttpDateUtc =
              harness.serverHttpDateUtc.add(const Duration(seconds: 10));
          harness.billAddFaultMode = _BillAddFaultMode.http200ReplayedActive;
          expect(
            await _runRealAsync<PendingRecoveryStage>(
              tester,
              harness.quickAddCubit.attemptPendingSubmissionRecovery,
            ),
            PendingRecoveryStage.lockClearedDone,
          );
          expect(harness.quickAddCubit.state.activePendingSubmission, isNull);
          expect(harness.receiptOwnerCubit.state.billId, 9911);
          expect(
            harness.quickAddCubit.state.replayLifecycleBannerMessage,
            isNull,
          );

          // 2. RECYCLED：清锁、零重复发包，不伪造正常活跃回执，显式提示「原账单目前位于回收站（未重复记账）」
          harness.receiptOwnerCubit.dismiss();
          await triggerTimeoutPending('三态校验-RECYCLED');
          harness.nextCreatedBillId = 9912;
          harness.monotonicMs += 10 * 1000;
          harness.serverHttpDateUtc =
              harness.serverHttpDateUtc.add(const Duration(seconds: 10));
          harness.billAddFaultMode = _BillAddFaultMode.http200ReplayedRecycled;
          expect(
            await _runRealAsync<PendingRecoveryStage>(
              tester,
              harness.quickAddCubit.attemptPendingSubmissionRecovery,
            ),
            PendingRecoveryStage.lockClearedDone,
          );
          expect(harness.quickAddCubit.state.activePendingSubmission, isNull);
          expect(harness.receiptOwnerCubit.state.hasActiveReceipt, isFalse);
          expect(
            harness.quickAddCubit.state.lastReplayLifecycleHeader,
            BillLifecycleHeader.recycled,
          );
          expect(
            harness.quickAddCubit.state.replayLifecycleBannerMessage,
            contains('位于回收站（未重复记账）'),
          );

          // 3. DELETED：清锁、零重复发包，显式提示「原账单已被删除（未重复记账）」并在 UI 渲染生命周期横幅
          await triggerTimeoutPending('三态校验-DELETED');
          harness.nextCreatedBillId = 9913;
          harness.monotonicMs += 10 * 1000;
          harness.serverHttpDateUtc =
              harness.serverHttpDateUtc.add(const Duration(seconds: 10));
          harness.billAddFaultMode = _BillAddFaultMode.http200ReplayedDeleted;
          expect(
            await _runRealAsync<PendingRecoveryStage>(
              tester,
              harness.quickAddCubit.attemptPendingSubmissionRecovery,
            ),
            PendingRecoveryStage.lockClearedDone,
          );
          expect(harness.quickAddCubit.state.activePendingSubmission, isNull);
          expect(
            harness.quickAddCubit.state.lastReplayLifecycleHeader,
            BillLifecycleHeader.deleted,
          );
          expect(
            harness.quickAddCubit.state.replayLifecycleBannerMessage,
            contains('已被删除（未重复记账）'),
          );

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
          await _pumpSettledFrames(tester);
          expect(
            find.byKey(
              const ValueKey<String>('quick_add_replay_lifecycle_banner'),
            ),
            findsOneWidget,
          );
        },
      );
    },
  );

  group(
    'G-M3-04 (Suite 3) 第 91/92 天回拨手机系统时间至第 6 天防越过 90 天收据 TTL 二次入账反例与负向时钟回拨拦截门禁',
    () {
      testWidgets(
        '真实 TLS HTTP Date 第 92 天 (2026-12-02) + 手机本地墙钟恶意回拨至首次提交后第 6 天 (2026-09-07)：100% 硬阻断原 requestId 自动重放（POST /fortune/bill/add 请求数 == 0）并强制转入 LegacyManualReconciliation',
        (WidgetTester tester) async {
          final DateTime day0Utc = DateTime.utc(2026, 9, 1, 10);
          final _DraftAndRecoveryTlsHarness harness = await _runRealAsync(
            tester,
            () => _DraftAndRecoveryTlsHarness.start(
              initialServerUtc: day0Utc,
            ),
          );
          addTearDown(() async {
            await tester.runAsync(harness.dispose);
          });

          // 1. Day 0 (Tue, 01 Sep 2026 10:00:00 GMT)：首次提交弱网超时，落盘 firstAttemptServerEpochSec
          await _runRealVoid(tester, harness.quickAddCubit.enterCleanCreate);
          harness.quickAddCubit
            ..selectPrimaryCategory(11, categoryName: '餐饮美食')
            ..onUserEditedMainExpression('1080.00')
            ..setCustomTitle('跨季度第92天防双记账单');
          await _runRealVoid(
            tester,
            () => harness.quickAddCubit.selectPrimaryAccount(101),
          );
          harness.billAddFaultMode = _BillAddFaultMode.abruptDisconnectMidFlight;
          await _runRealNullable<QuickAddCommitOutcome>(
            tester,
            () async => await harness.quickAddCubit.submit(),
          );
          expect(
            harness.quickAddCubit.state.activePendingSubmission
                ?.firstAttemptServerEpochSec,
            equals(day0Utc.millisecondsSinceEpoch ~/ 1000),
          );

          // 2. Day 92 (Wed, 02 Dec 2026 10:00:00 GMT，已越过服务端 fortune_bill_request 90 天幂等收据 TTL！)
          //    同时用户将手机本地系统时间回拨至 2026-09-07 10:00:00 (+6 天，企图欺骗 7 天本地墙钟检查！)
          harness.serverHttpDateUtc = DateTime.utc(2026, 12, 2, 10);
          harness.localWallUtc = DateTime.utc(2026, 9, 7, 10);
          harness.monotonicMs += 5000;
          harness.billAddFaultMode = _BillAddFaultMode.normalSuccess;
          harness.recordedCalls.clear();

          final PendingRecoveryStage stageDay92 =
              await _runRealAsync<PendingRecoveryStage>(
                tester,
                harness.quickAddCubit.attemptPendingSubmissionRecovery,
              );

          // 核心安全断言：POST /fortune/bill/add 请求数严格等于 0！绝不允许原 requestId 越过 90 天 TTL 造成二次入账！
          expect(
            harness.billAddCalls,
            isEmpty,
            reason: '服务端 HTTP Date 已超 7 天租约 (+92 天)，即使本地手机时间被回拨至第 6 天也严禁发出任何 /fortune/bill/add 重放包',
          );
          expect(stageDay92, PendingRecoveryStage.legacyManualReconciliation);
          expect(
            harness.quickAddCubit.state.requiresLegacyDuplicateRiskAck,
            isTrue,
          );
          expect(
            harness.quickAddCubit.state.pendingStatusMessage,
            contains('距首次提交已超过 7 天'),
          );

          // 3. 反向边界矩阵补充：服务端 HTTP Date 负向回拨 (Day -1) 或同进程单调时钟超前漂移 (>300s) 亦 100% 拒绝放行
          final IdempotentReplayLeaseDecision serverRollback =
              IdempotentReplayLeaseEvaluator.evaluate(
            serverSupportsM0S7Idempotency: true,
            firstAttemptServerEpochSec: 1756720800,
            firstAttemptBootId: 'boot_a',
            firstAttemptMonotonicMs: 1000,
            latestTrustedServerEpochSec: 1756720700,
            currentBootId: 'boot_b',
            currentMonotonicMs: 500,
          );
          expect(serverRollback.allowAutoIdempotentReplay, isFalse);
          expect(
            serverRollback.rejectReason,
            ReplayLeaseRejectReason.serverClockRollbackDetected,
          );

          final IdempotentReplayLeaseDecision monoDriftRollback =
              IdempotentReplayLeaseEvaluator.evaluate(
            serverSupportsM0S7Idempotency: true,
            firstAttemptServerEpochSec: 1756720800,
            firstAttemptBootId: 'boot_same',
            firstAttemptMonotonicMs: 1000,
            latestTrustedServerEpochSec: 1756720810,
            currentBootId: 'boot_same',
            currentMonotonicMs: 1000 + 800 * 1000,
          );
          expect(monoDriftRollback.allowAutoIdempotentReplay, isFalse);
          expect(
            monoDriftRollback.rejectReason,
            ReplayLeaseRejectReason.serverClockRollbackDetected,
          );
        },
      );
    },
  );

  group(
    'G-M3-04 & Part A (Suite 4) 两步严格状态分离「清空 13 项筛选 + 时间纯平铺」人工对账、旧 <1.8.2 节点 +600s 零自动解锁与筛选金额框 hideAmounts 零泄漏门禁',
    () {
      testWidgets(
        '旧 1.8.1 节点 0 候选命中推进 +600s 持久保锁 + 第一步未清筛选绝不渲染「已清空全部 13 项筛选」+ 点击第一步原子切回原账本清空 13 项筛选锁定「排序: 时间纯平铺 ↓ (核对中)」折叠日头 + 勾选风险复选框解锁换新 requestId + 一键还原 13 项筛选快照',
        (WidgetTester tester) async {
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          const ServerNodeBaselineInfo legacy181 = ServerNodeBaselineInfo(
            apiVersion: '1.8.1',
            isLegacyDb214a9: true,
            supportsMultiBillTypesSqlIn: false,
            supportsM0S4KeysetAndBookRevision: false,
            supportsOrderV2SummaryExactLedgerFilter: false,
          );

          final _DraftAndRecoveryTlsHarness harness = await _runRealAsync(
            tester,
            () => _DraftAndRecoveryTlsHarness.start(
              initialBaseline: legacy181,
            ),
          );
          addTearDown(() async {
            await tester.runAsync(harness.dispose);
          });

          // 预设跨 2 个交易日的存量流水（不含待核对的 366.00 超时账单 -> 0 候选命中）
          harness.mockBillPageRows = <Map<String, Object?>>[
            <String, Object?>{
              'billId': 6102,
              'bookId': 201,
              'title': '跨日最新平铺第1条',
              'tradeTime': '2026-09-01 18:20:00',
              'billType': 1,
              'accountId': 101,
              'accountName': '招行储蓄卡',
              'currencyCode': 'CNY',
              'amount': '120.00',
              'bookConvertedAmount': '120.00',
              'confirm': true,
              'include': true,
            },
            <String, Object?>{
              'billId': 6101,
              'bookId': 201,
              'title': '跨日次新平铺第2条',
              'tradeTime': '2026-08-31 09:15:00',
              'billType': 1,
              'accountId': 101,
              'accountName': '招行储蓄卡',
              'currencyCode': 'CNY',
              'amount': '85.00',
              'bookConvertedAmount': '85.00',
              'confirm': true,
              'include': true,
            },
          ];

          // 1. 在 (G1=10, B1=201) 提交一笔 366.00 流水触发弱网超时，随后在旧 1.8.1 基线下执行重连恢复（0 写包、0 候选命中 -> 持久进入 LegacyManualReconciliation）
          await _runRealVoid(tester, harness.quickAddCubit.enterCleanCreate);
          harness.quickAddCubit
            ..selectPrimaryCategory(11, categoryName: '餐饮美食')
            ..onUserEditedMainExpression('366.00')
            ..setCustomTitle('旧节点待人工对账单');
          await _runRealVoid(
            tester,
            () => harness.quickAddCubit.selectPrimaryAccount(101),
          );
          harness.billAddFaultMode = _BillAddFaultMode.abruptDisconnectMidFlight;
          await _runRealNullable<QuickAddCommitOutcome>(
            tester,
            () async => await harness.quickAddCubit.submit(),
          );
          final String firstTimeoutReqId =
              harness.billAddCalls.last.clientRequestId!;

          harness.billAddFaultMode = _BillAddFaultMode.normalSuccess;
          harness.recordedCalls.clear();
          expect(
            await _runRealAsync<PendingRecoveryStage>(
              tester,
              harness.quickAddCubit.attemptPendingSubmissionRecovery,
            ),
            PendingRecoveryStage.legacyManualReconciliation,
          );
          expect(harness.billAddCalls, isEmpty);

          // 推进时钟 +600s (10 分钟) 并再次轮询：严禁用固定秒数假定远端已回滚自动解锁！
          harness.monotonicMs += 600 * 1000;
          harness.serverHttpDateUtc =
              harness.serverHttpDateUtc.add(const Duration(seconds: 600));
          expect(
            harness.quickAddCubit.state.activePendingSubmission,
            isNotNull,
          );
          expect(
            harness.quickAddCubit.state.pendingRecoveryStage,
            PendingRecoveryStage.legacyManualReconciliation,
          );

          // 2. 在主流水页预置重度筛选条件（billTypes={1,5}、amountMin=50.00、amountMax=900.00、title='差旅'、confirm=true、大额平铺 convertedAmount）并切至另一账本 (G2=20, B2=202)
          final BillStreamFilterQuery preVerifyHeavyFilter =
              BillStreamFilterQuery(
            billTypes: const <int>[1, 5],
            amountMin: DecimalMoney.parse('50.00'),
            amountMax: DecimalMoney.parse('900.00'),
            title: '差旅',
            confirm: true,
            orderColumn: BillSortColumn.convertedAmount,
          );
          harness.activeScopeCubit.switchActiveBookScope(
            groupId: 20,
            groupRole: GroupRole.owner,
            bookId: 202,
            baseCurrency: 'USD',
          );
          await _runRealVoid(
            tester,
            () => harness.billsStreamCubit.applyFilterQuery(
              preVerifyHeavyFilter,
            ),
          );

          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = const Size(1056.0, 960.0);
          await tester.pumpWidget(
            MaterialApp(
              theme: buildFortuneThemeData(
                brightness: Brightness.light,
              ),
              home: MultiBlocProvider(
                providers: <BlocProvider<dynamic>>[
                  BlocProvider<ActiveScopeCubit>.value(
                    value: harness.activeScopeCubit,
                  ),
                  BlocProvider<AmountMaskCubit>.value(
                    value: harness.amountMaskCubit,
                  ),
                ],
                child: Scaffold(
                  body: BillsStreamScreen(cubit: harness.billsStreamCubit),
                ),
              ),
            ),
          );
          await _pumpSettledFrames(tester);

          // 3. 第一步（timeoutFlatVerifyMode == false）严格状态分离校验：
          //    - 显示 #FFFBEB 琥珀卡「第一步待执行：检测到弱网超时未决提交（当前流水筛选尚未清空）」；
          //    - 严禁提前出现任何「已清空全部 13 项筛选」字样！
          expect(harness.billsStreamCubit.state.timeoutFlatVerifyMode, isFalse);
          final Finder step1Banner = find.byKey(
            const ValueKey<String>('weaknet_step1_pending_amber_banner'),
          );
          expect(step1Banner, findsOneWidget);
          final DecoratedBox step1Box = tester.widget<DecoratedBox>(step1Banner);
          expect(
            (step1Box.decoration as BoxDecoration).color,
            const Color(0xFFFFFBEB),
          );
          expect(
            find.textContaining('第一步待执行：检测到弱网超时未决提交（当前流水筛选尚未清空）'),
            findsOneWidget,
          );
          expect(find.textContaining('已清空全部 13 项筛选'), findsNothing);

          final Finder step1Btn = find.byKey(
            const ValueKey<String>(
              'weaknet_step1_execute_clear_13_filters_btn',
            ),
          );
          expect(tester.getSize(step1Btn).height, greaterThanOrEqualTo(44.0));

          // 4. 点击执行第一步 -> 原子切回原账本 (G1=10, B1=201)、一次性清空全部 13 项筛选、折叠按日分组头、锁定「排序: 时间纯平铺 ↓ (核对中)」并切入第二步！
          await _tapAndWaitSocket(tester, step1Btn);

          expect(harness.activeScopeCubit.state.snapshot.groupId, 10);
          expect(harness.activeScopeCubit.state.snapshot.bookId, 201);
          expect(harness.billsStreamCubit.state.timeoutFlatVerifyMode, isTrue);
          expect(
            harness.billsStreamCubit.state.filter.hasAnyActiveFilter,
            isFalse,
          );
          expect(
            harness.billsStreamCubit.state.filter.orderColumn,
            BillSortColumn.tradeTime,
          );
          expect(
            harness.billsStreamCubit.state.filter.orderDirection,
            BillSortDirection.descending,
          );

          expect(
            find.byKey(
              const ValueKey<String>('bills_sort_locked_flat_verify_pill'),
            ),
            findsOneWidget,
          );
          expect(find.text('排序：最新交易时间（核对中）'), findsOneWidget);
          expect(
            find.byKey(const ValueKey<String>('bills_timeout_flat_verify_list')),
            findsOneWidget,
          );
          // 跨日 2026-09-01 与 2026-08-31 的按日分组吸顶头在纯平铺核对态下 100% 折叠消失！
          expect(
            find.byKey(const ValueKey<String>('bills_day_grouped_timeline')),
            findsNothing,
          );
          expect(
            find.byKey(const ValueKey<String>('bills_day_header_2026-09-01')),
            findsNothing,
          );
          expect(
            find.byKey(
              const ValueKey<String>('weaknet_step2_flat_reconcile_banner'),
            ),
            findsOneWidget,
          );
          expect(
            find.textContaining('第二步人工核对：已清空全部 13 项筛选（含金额区间）并按最新交易时间纯平铺'),
            findsOneWidget,
          );

          // 5. 未勾选旧节点无幂等重复风险知悉复选框前，「确认未入账·解锁提交」硬禁用（onPressed == null）且直接调用返回 false！
          final Finder unlockBtnFinder = find.byKey(
            const ValueKey<String>(
              'weaknet_step2_confirm_unrecorded_unlock_btn',
            ),
          );
          expect(
            tester.widget<HigButton>(unlockBtnFinder).onPressed,
            isNull,
          );
          expect(
            await _runRealAsync<bool>(
              tester,
              () => harness.quickAddCubit
                  .confirmPendingUnrecordedAndUnlockForResubmit(
                    legacyDuplicateRiskAcknowledged: false,
                  ),
            ),
            isFalse,
          );

          // 勾选 >= 44x44pt 风险知悉复选框后点击「确认未入账·解锁提交」 -> 物理清除旧未决锁、回填原表单并在下次提交签发全新 requestId！
          final Finder riskCheckboxFinder = find.byKey(
            const ValueKey<String>('weaknet_legacy_risk_ack_checkbox'),
          );
          expect(
            tester.getSize(riskCheckboxFinder).height,
            greaterThanOrEqualTo(44.0),
          );
          await _tapAndWaitSocket(
            tester,
            riskCheckboxFinder,
            wait: const Duration(milliseconds: 40),
          );
          expect(
            tester.widget<HigButton>(unlockBtnFinder).onPressed,
            isNotNull,
          );
          await _tapAndWaitSocket(tester, unlockBtnFinder);

          expect(harness.quickAddCubit.state.activePendingSubmission, isNull);
          expect(harness.quickAddCubit.state.customTitle, '旧节点待人工对账单');
          expect(harness.quickAddCubit.state.mainExpression, '366.00');

          harness.recordedCalls.clear();
          final QuickAddCommitOutcome? unlockedResubmit =
              await _runRealNullable<QuickAddCommitOutcome>(
                tester,
                () async => await harness.quickAddCubit.submit(),
              );
          expect(unlockedResubmit, isNotNull);
          expect(
            harness.billAddCalls.single.clientRequestId,
            isNot(equals(firstTimeoutReqId)),
          );

          // 6. 核对完成后显示高对比恢复条，点击「恢复原 13 项筛选快照」一键精准还原 preVerifyFilterSnapshot！
          expect(
            find.byKey(const ValueKey<String>('weaknet_restore_filters_bar')),
            findsOneWidget,
          );
          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('weaknet_restore_pre_verify_filters_btn'),
            ),
          );
          final BillStreamFilterQuery restoredFilter =
              harness.billsStreamCubit.state.filter;
          expect(restoredFilter.billTypes, equals(const <int>[1, 5]));
          expect(restoredFilter.amountMin, DecimalMoney.parse('50.00'));
          expect(restoredFilter.amountMax, DecimalMoney.parse('900.00'));
          expect(restoredFilter.title, '差旅');
          expect(restoredFilter.confirm, isTrue);
          expect(restoredFilter.orderColumn, BillSortColumn.convertedAmount);

          // 7. 展开 13 项筛选面板并开启 hideAmounts == true：验证 amountMin (50.00) / amountMax (900.00) 输入框只读锁定 ¥ •••• 且零 .controller.value 与 Semantics 泄漏！
          harness.billsStreamCubit.toggleFilterPanelExpanded();
          await _pumpSettledFrames(tester);
          expect(
            find.byKey(const ValueKey<String>('bills_filter_2_amount_min')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('bills_filter_2_amount_max')),
            findsOneWidget,
          );

          harness.amountMaskCubit.setHideAmounts(true);
          await _pumpSettledFrames(tester);

          final Iterable<EditableText> minEditables = tester.widgetList<
            EditableText
          >(
            find.descendant(
              of: find.byKey(
                const ValueKey<String>('bills_filter_2_amount_min'),
              ),
              matching: find.byType(EditableText),
            ),
          );
          final Iterable<EditableText> maxEditables = tester.widgetList<
            EditableText
          >(
            find.descendant(
              of: find.byKey(
                const ValueKey<String>('bills_filter_2_amount_max'),
              ),
              matching: find.byType(EditableText),
            ),
          );
          for (final EditableText et in <EditableText>[
            ...minEditables,
            ...maxEditables,
          ]) {
            expect(et.readOnly, isTrue);
          }
          _assertZeroSensitiveSubstringLeakage(
            tester,
            const <String>['50.00', '900.00', '120.00', '85.00'],
          );

          // 关闭 hideAmounts 后原筛选阈值无损恢复
          harness.amountMaskCubit.setHideAmounts(false);
          await _pumpSettledFrames(tester);
          expect(find.text('50.00'), findsWidgets);
          expect(find.text('900.00'), findsWidgets);
        },
      );
    },
  );
}

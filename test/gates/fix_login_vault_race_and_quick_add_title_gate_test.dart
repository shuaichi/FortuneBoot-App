import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/bootstrap/app_bootstrap_coordinator.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/platform/platform_port_registry.dart';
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

const String _kFixCertSha256 =
    '3083b59434de529af7d3cb746f3725762d7544064f4c26da147ac7580b0e24fe';

const String _kFixCertPem = '''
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

const String _kFixCertKeyPem = '''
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

const String _kFixRsaPublicKeyBase64 =
    'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAriZVDS9i/C2bz84EWFoA'
    'Ksda6K4fC30nsYrMKYPoQveyiLq3y7kRvFqyqXir8H7mvXqjK5m5knek/ikP3SnE'
    'sqlxrTLvT//h1raUjzNyGlxkYH4EZOEwfvzh/Y9LPWkdaMnlDhVKoHRPi1mzZzIy'
    'Lg80dPNSoC/aws/EtzHojefUoVBDzA+58n3z4K7rH2R2uLalVNfEIG+hD59ehJP1'
    'VZFBKzHXEJ/rQCMqEYZ8AS+2hPboph74quMJP7NcASec3RnGvJWzOutCSeINfkCQ'
    'C1588C4GEVIA/ASMflEcgz53slo5yGvJ0gpZwGQQSSEl9nLGAm+lhpKsPkD6Cmao'
    'yQIDAQAB';

String _buildFixJwt(int userId, String tag) {
  final String header = base64Url
      .encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'))
      .replaceAll('=', '');
  final String payload = base64Url
      .encode(
        utf8.encode(
          jsonEncode(<String, Object?>{
            'userId': userId,
            'exp': 1950000000,
            'tag': tag,
          }),
        ),
      )
      .replaceAll('=', '');
  return '$header.$payload.sig_$tag';
}

/// 模拟移动端真实 iOS Keychain / Android Keystore / HarmonyOS HUKS 异步 PlatformChannel 延迟金库（含两段式写入窗口）。
///
/// 未加 `AsyncMutex` 串行化前，并发调用 `MultiSessionVaultStore.upsertSession` 与 `updateScopeSnapshot`
/// 会在此异步延迟窗口内发生写后回读交错覆盖，必现 `Bad state: MultiSessionVaultStore 落盘逐字节回读比对失败`。
class _DelayedMobileChannelSecureVault implements SecureVaultPort {
  _DelayedMobileChannelSecureVault({
    this.ioDelay = const Duration(milliseconds: 10),
  });

  final Duration ioDelay;
  final Map<String, String> _storage = <String, String>{};
  int multiSessionWriteCount = 0;

  @override
  Future<String?> read({
    required VaultNamespace namespace,
    required String key,
  }) async {
    await Future<void>.delayed(ioDelay);
    return _storage[namespace.qualifyKey(key)];
  }

  @override
  Future<void> write({
    required VaultNamespace namespace,
    required String key,
    required String value,
  }) async {
    await Future<void>.delayed(ioDelay);
    _storage[namespace.qualifyKey(key)] = value;
    if (namespace == VaultNamespace.multiSessionVault &&
        key == MultiSessionVaultStore.storageKey) {
      multiSessionWriteCount += 1;
    }
    // 模拟 PlatformSecureVaultAdapter 写入主值后继续异步更新 __namespace_keys_manifest_v1 的二段延迟窗口
    await Future<void>.delayed(ioDelay);
  }

  @override
  Future<void> delete({
    required VaultNamespace namespace,
    required String key,
  }) async {
    await Future<void>.delayed(ioDelay);
    _storage.remove(namespace.qualifyKey(key));
  }

  @override
  Future<bool> containsKey({
    required VaultNamespace namespace,
    required String key,
  }) async {
    await Future<void>.delayed(ioDelay);
    return _storage.containsKey(namespace.qualifyKey(key));
  }

  @override
  Future<void> clearNamespace(VaultNamespace namespace) async {
    await Future<void>.delayed(ioDelay);
    final String prefix = '${namespace.storagePrefix}::';
    _storage.removeWhere((String k, String _) => k.startsWith(prefix));
  }
}

class _NoOpBiometricPort implements BiometricPort {
  const _NoOpBiometricPort();

  @override
  Future<BiometricCapabilitySnapshot> probeCapability() async =>
      BiometricCapabilitySnapshot.unsupported;

  @override
  Future<BiometricAuthOutcome> authenticateSingleFlight({
    required String localizedReason,
    Duration timeout = const Duration(seconds: 30),
  }) async =>
      BiometricAuthOutcome.hardwareUnavailable;
}

class _NoOpScreenProtectionPort implements ScreenProtectionPort {
  final StreamController<ScreenPrivacyState> _ctrl =
      StreamController<ScreenPrivacyState>.broadcast();
  ScreenPrivacyState _state = ScreenPrivacyState.initialProtected;

  @override
  ScreenPrivacyState get currentState => _state;

  @override
  Stream<ScreenPrivacyState> get privacyStateChanges => _ctrl.stream;

  @override
  Future<void> setScreenCaptureBlocked({required bool blocked}) async {
    _state = ScreenPrivacyState(
      screenCaptureBlocked: blocked,
      backgroundBlurActive: _state.backgroundBlurActive,
    );
    _ctrl.add(_state);
  }

  @override
  Future<void> setBackgroundPrivacyMaskActive({required bool active}) async {
    _state = ScreenPrivacyState(
      screenCaptureBlocked: _state.screenCaptureBlocked,
      backgroundBlurActive: active,
    );
    _ctrl.add(_state);
  }
}

class _NoOpFilePickerPort implements FilePickerPort {
  const _NoOpFilePickerPort();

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

class _NoOpImageSavePort implements ImageSavePort {
  const _NoOpImageSavePort();

  @override
  Future<ImageSaveResult> savePngToGallery({
    required Uint8List pngBytes,
    required String suggestedFileName,
  }) async =>
      const ImageSaveResult(outcome: ImageSaveOutcome.saved);
}

class _NoOpDocumentExportPort implements DocumentExportPort {
  const _NoOpDocumentExportPort();

  @override
  Future<DocumentExportResult> exportOrShareDocument(
    DocumentExportRequest request,
  ) async =>
      const DocumentExportResult(outcome: DocumentExportOutcome.exported);
}

class _ReloginTlsServer {
  _ReloginTlsServer({required this.issuedJwt});

  String issuedJwt;
  late HttpServer server;

  String get httpsRootUrl => 'https://127.0.0.1:${server.port}';

  String get pairingDeepLink =>
      'fortuneboot-pin://pair?url=${Uri.encodeComponent(httpsRootUrl)}&fp=$_kFixCertSha256';

  Future<void> start() async {
    final SecurityContext ctx = SecurityContext()
      ..useCertificateChainBytes(utf8.encode(_kFixCertPem))
      ..usePrivateKeyBytes(utf8.encode(_kFixCertKeyPem));
    server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      ctx,
    );
    server.listen(_handle);
  }

  Future<void> _handle(HttpRequest req) async {
    final String path = req.uri.path;
    await utf8.decoder.bind(req).join();
    req.response.persistentConnection = false;
    req.response.headers.set('Date', HttpDate.format(DateTime.now().toUtc()));

    void replyJson(Object? data) {
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode(<String, Object?>{
            'code': 0,
            'msg': 'OK',
            'data': data,
          }),
        );
    }

    if (path == '/getApiVersion' || path == '/getConfig') {
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.html
        ..write('<!DOCTYPE html><html><body>FortuneBoot Web</body></html>');
    } else if (path == '/prod-api/getApiVersion') {
      replyJson('1.9.2');
    } else if (path == '/prod-api/getConfig') {
      replyJson(<String, Object?>{
        'isCaptchaOn': false,
        'registerEnabled': true,
        'passwordRsaTransportSupported': true,
        'serverTimezone': 'Asia/Shanghai',
      });
    } else if (path.endsWith('/getIcp')) {
      replyJson('');
    } else if (path.endsWith('/getRsaPublicKey')) {
      replyJson(_kFixRsaPublicKeyBase64);
    } else if (path.endsWith('/login')) {
      replyJson(<String, Object?>{
        'token': issuedJwt,
        'currentUser': <String, Object?>{
          'roleKey': 'admin',
          'permissions': <String>['*:*:*'],
          'userInfo': <String, Object?>{
            'userId': 1001,
            'username': 'shuaichi',
            'nickname': '帅驰',
            'roleId': 1,
            'roleName': '管理员',
          },
        },
      });
    } else if (path.endsWith('/fortune/group/getDefaultGroupId')) {
      replyJson(10);
    } else if (path.endsWith('/fortune/group/getEnableList')) {
      replyJson(<Map<String, Object?>>[
        <String, Object?>{
          'groupId': 10,
          'groupName': '家庭核心分组',
          'defaultCurrency': 'CNY',
          'defaultBookId': 201,
          'defaultBookName': '升级验证账本',
          'roleType': 1,
          'enable': true,
        },
      ]);
    } else if (path.contains('/fortune/book/')) {
      replyJson(<Map<String, Object?>>[
        <String, Object?>{
          'bookId': 201,
          'groupId': 10,
          'bookName': '升级验证账本',
          'defaultCurrency': 'CNY',
          'enable': true,
        },
      ]);
    } else {
      replyJson(const <String, Object?>{});
    }
    await req.response.close();
  }

  Future<void> close() async {
    await server.close(force: true);
  }
}

class _TitleQuickAddHarness {
  _TitleQuickAddHarness._({
    required this.server,
    required this.activeScopeCubit,
    required this.receiptOwnerCubit,
    required this.amountMaskCubit,
    required this.coordinationCubit,
    required this.modalHostCubit,
    required this.toastController,
    required this.editorRegistry,
    required this.quickAddCubit,
    required this.billsStreamCubit,
    required this.dashboardCubit,
  });

  final HttpServer server;
  final ActiveScopeCubit activeScopeCubit;
  final ReceiptOwnerCubit receiptOwnerCubit;
  final AmountMaskCubit amountMaskCubit;
  final BillStreamCoordinationCubit coordinationCubit;
  final BusinessModalHostCubit modalHostCubit;
  final MaskedToastController toastController;
  final EditorControllerRegistry editorRegistry;
  final QuickAddCubit quickAddCubit;
  final BillsStreamCubit billsStreamCubit;
  final DashboardCubit dashboardCubit;

  final List<Map<String, Object?>> submittedAddPayloads =
      <Map<String, Object?>>[];
  final List<Map<String, Object?>> submittedModifyPayloads =
      <Map<String, Object?>>[];
  int _nextBillId = 9001;

  static Future<_TitleQuickAddHarness> start() async {
    final SecurityContext ctx = SecurityContext()
      ..useCertificateChainBytes(utf8.encode(_kFixCertPem))
      ..usePrivateKeyBytes(utf8.encode(_kFixCertKeyPem));
    final HttpServer server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      ctx,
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
      sha256Fingerprint: _kFixCertSha256,
    );
    final TrustedServerClockTracker clockTracker = TrustedServerClockTracker(
      monotonicMillisProvider: () => 1000,
    );
    final TofuTlsHttpClientFactory tlsFactory = TofuTlsHttpClientFactory(
      pinStore: pinStore,
      dnsLookup: (String _) async => <InternetAddress>[
        InternetAddress.loopbackIPv4,
      ],
    );
    final ActiveSessionVault sessionVault =
        ActiveSessionVault(secureVault: vault);
    await sessionVault.establishSession(
      serverId: origin.originId,
      serverBaseUrl: origin.baseUri.toString(),
      userId: 1001,
      jwtToken: _buildFixJwt(1001, 'quick_add_title'),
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
      username: 'shuaichi',
      groupId: 10,
      groupRole: GroupRole.owner,
      bookId: 201,
      activeGroupName: '家庭分组',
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
      filePickerPort: const _NoOpFilePickerPort(),
      preferencesDriver: InMemoryLegacyPreferencesDriver(),
      secureVault: vault,
      receiptOwnerCubit: receiptOwnerCubit,
      coordinationCubit: coordinationCubit,
      toastController: toastController,
      utcNowProvider: () => DateTime.utc(2027, 1, 1, 4),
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

    final _TitleQuickAddHarness harness = _TitleQuickAddHarness._(
      server: server,
      activeScopeCubit: activeScopeCubit,
      receiptOwnerCubit: receiptOwnerCubit,
      amountMaskCubit: amountMaskCubit,
      coordinationCubit: coordinationCubit,
      modalHostCubit: modalHostCubit,
      toastController: toastController,
      editorRegistry: editorRegistry,
      quickAddCubit: quickAddCubit,
      billsStreamCubit: billsStreamCubit,
      dashboardCubit: dashboardCubit,
    );
    server.listen(harness._handleRequest);
    await quickAddCubit.refreshBookAndGroupMetadata();
    return harness;
  }

  static Map<String, Object?>? _extractMultipartDataJson(String rawBody) {
    final RegExp dataFieldPattern = RegExp(
      r'name="data"[\s\S]*?\r\n\r\n([\s\S]*?)\r\n--',
    );
    final RegExpMatch? match = dataFieldPattern.firstMatch(rawBody);
    if (match == null) {
      return null;
    }
    final String jsonPart = (match.group(1) ?? '').trim();
    if (jsonPart.isEmpty) {
      return null;
    }
    final Object? decoded = jsonDecode(jsonPart);
    if (decoded is Map) {
      return decoded.map(
        (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
      );
    }
    return null;
  }

  Future<void> _handleRequest(HttpRequest req) async {
    final String path = req.uri.path;
    final List<int> rawBytes = await req.fold<List<int>>(
      <int>[],
      (List<int> acc, List<int> chunk) => acc..addAll(chunk),
    );
    final String bodyText = utf8.decode(rawBytes, allowMalformed: true);

    void replyJson(Object? data) {
      req.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.json
        ..headers.set('Date', HttpDate.format(DateTime.utc(2027, 1, 1, 4)))
        ..write(
          jsonEncode(<String, Object?>{
            'code': 0,
            'msg': 'OK',
            'data': data,
          }),
        );
    }

    if (path.endsWith('/getEnableList') && path.contains('/fortune/account/')) {
      replyJson(<Map<String, Object?>>[
        <String, Object?>{
          'accountId': 101,
          'groupId': 10,
          'accountName': '招行储蓄卡',
          'accountType': 1,
          'currencyCode': 'CNY',
          'balance': '12000.00',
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
          'balance': '3500.00',
          'enable': true,
          'include': true,
          'canExpense': true,
          'canIncome': true,
          'canTransferOut': true,
          'canTransferIn': true,
        },
      ]);
    } else if (path == '/fortune/category/getList' ||
        (path.contains('/fortune/category/') &&
            path.endsWith('/getEnableList'))) {
      final String catType = req.uri.queryParameters['categoryType'] ?? '';
      final List<Map<String, Object?>> expenseCats = <Map<String, Object?>>[
        <String, Object?>{
          'categoryId': 100,
          'bookId': 201,
          'categoryName': '餐饮日常',
          'categoryType': 1,
          'parentId': -1,
          'enable': true,
        },
      ];
      final List<Map<String, Object?>> incomeCats = <Map<String, Object?>>[
        <String, Object?>{
          'categoryId': 500,
          'bookId': 201,
          'categoryName': '工资薪水',
          'categoryType': 2,
          'parentId': -1,
          'enable': true,
        },
      ];
      if (catType == '1') {
        replyJson(expenseCats);
      } else if (catType == '2') {
        replyJson(incomeCats);
      } else {
        replyJson(<Map<String, Object?>>[...expenseCats, ...incomeCats]);
      }
    } else if (path == '/fortune/bill/add') {
      final Map<String, Object?>? parsed = _extractMultipartDataJson(bodyText);
      if (parsed != null) {
        submittedAddPayloads.add(parsed);
      }
      replyJson(_nextBillId++);
    } else if (path == '/fortune/bill/modify') {
      final Map<String, Object?>? parsed = _extractMultipartDataJson(bodyText);
      if (parsed != null) {
        submittedModifyPayloads.add(parsed);
      }
      replyJson(true);
    } else if (path.contains('/fortune/bill/file/')) {
      replyJson(const <Object?>[]);
    } else if (path == '/fortune/currency' ||
        path.endsWith('/getEnableList') ||
        path == '/fortune/tag/getList') {
      replyJson(const <Object?>[]);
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
    await receiptOwnerCubit.close();
    await amountMaskCubit.close();
    await activeScopeCubit.close();
    await server.close(force: true);
  }
}

Future<void> _pumpAndDrainIo(WidgetTester tester) async {
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 60)),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  group(
    'Fix #1 — 手机端重登 / 多会话切换 MultiSessionVaultStore 并发写后逐字节回读竞态修复门禁',
    () {
      test(
        '1. 高延迟移动端异步安全金库下并发执行 upsertSession / updateScopeSnapshot / updateRotatedJwt / updateUserProfileSnapshot：0 Bad state 异常且无变化作用域 0 冗余落盘',
        () async {
          final _DelayedMobileChannelSecureVault delayedVault =
              _DelayedMobileChannelSecureVault(
            ioDelay: const Duration(milliseconds: 12),
          );
          final MultiSessionVaultStore store = MultiSessionVaultStore(
            secureVault: delayedVault,
          );

          const String originUrl = 'https://nas.example.com:8443';
          final String serverId =
              SavedLoginCredentialVault.resolveOriginId(originUrl);
          final String profileId = MultiSessionEntry.buildProfileId(
            serverOriginUrl: originUrl,
            apiPathPrefix: '/prod-api',
            userId: 1001,
          );

          await store.upsertSession(
            MultiSessionEntry(
              profileId: profileId,
              serverOrigin: originUrl,
              serverId: serverId,
              apiPathPrefix: '/prod-api',
              userId: 1001,
              username: 'shuaichi',
              nickname: '旧昵称',
              jwtToken: _buildFixJwt(1001, 'old_v1'),
              jwtExpiresAtEpochSeconds: 1900000000,
              groupId: 10,
              groupRoleCode: 1,
              groupName: '家庭组',
              bookId: 201,
              bookName: '日常账本',
              lastActiveAt: '2026-12-31T10:00:00.000Z',
            ),
          );
          final int writesAfterSeed = delayedVault.multiSessionWriteCount;
          expect(writesAfterSeed, equals(1));

          // 相同作用域 6 元组重复通知（模拟记账后 bookRevision++ 触发 _scopeSyncSub）：0 次硬件金库落盘！
          await store.updateScopeSnapshot(
            serverId: serverId,
            userId: 1001,
            groupId: 10,
            groupRoleCode: 1,
            groupName: '家庭组',
            bookId: 201,
            bookName: '日常账本',
          );
          expect(delayedVault.multiSessionWriteCount, equals(writesAfterSeed));

          // 模拟真实手机重登时多路并发写入同一键：零 Bad state 报错！
          final String freshJwt = _buildFixJwt(1001, 'rotated_final');
          await Future.wait<Object?>(<Future<Object?>>[
            store.updateScopeSnapshot(
              serverId: serverId,
              userId: 1001,
              groupId: 10,
              groupRoleCode: 1,
              groupName: '家庭组',
              bookId: 202,
              bookName: '年度账本',
            ),
            store.upsertSession(
              MultiSessionEntry(
                profileId: profileId,
                serverOrigin: originUrl,
                serverId: serverId,
                apiPathPrefix: '/prod-api',
                userId: 1001,
                username: 'shuaichi',
                nickname: '帅驰',
                jwtToken: _buildFixJwt(1001, 'relogin_v2'),
                jwtExpiresAtEpochSeconds: 1950000000,
                groupId: 10,
                groupRoleCode: 1,
                groupName: '家庭组',
                bookId: 202,
                bookName: '年度账本',
                  lastActiveAt: DateTime.now().toUtc().toIso8601String(),
              ),
            ),
            store.updateUserProfileSnapshot(
              serverId: serverId,
              userId: 1001,
              username: 'shuaichi',
              nickname: '帅驰-已更新',
            ),
            store.updateRotatedJwt(
              serverId: serverId,
              userId: 1001,
              newJwtToken: freshJwt,
              jwtExpiresAtEpochSeconds: 1960000000,
            ),
          ]);

          final List<MultiSessionEntry> loaded = await store.loadAllSessions();
          expect(loaded, hasLength(1));
          expect(loaded.single.jwtToken, equals(freshJwt));
          expect(loaded.single.nickname, equals('帅驰-已更新'));
          expect(loaded.single.bookId, equals(202));
        },
      );

      test(
        '2. 真实 TLS 重登全链路（存量会话已存在于高延迟金库 + ActiveScopeCubit 实时订阅并发触发 updateScopeSnapshot）：submitRsaLogin 零异常且新 JWT 100% 落盘保留',
        () async {
          final HttpOverrides? savedOverrides = HttpOverrides.current;
          HttpOverrides.global = null;
          addTearDown(() {
            HttpOverrides.global = savedOverrides;
          });

          final _ReloginTlsServer tlsServer = _ReloginTlsServer(
            issuedJwt: _buildFixJwt(1001, 'relogin_after_server_upgrade'),
          );
          await tlsServer.start();
          addTearDown(tlsServer.close);

          final _DelayedMobileChannelSecureVault delayedVault =
              _DelayedMobileChannelSecureVault();
          final InMemoryLegacyPreferencesDriver prefs =
              InMemoryLegacyPreferencesDriver();

          final AppBootstrapResult boot = await AppBootstrapCoordinator(
            ports: PlatformPortRegistry(
              secureVault: delayedVault,
              biometric: const _NoOpBiometricPort(),
              screenProtection: _NoOpScreenProtectionPort(),
              filePicker: const _NoOpFilePickerPort(),
              imageSave: const _NoOpImageSavePort(),
              documentExport: const _NoOpDocumentExportPort(),
              ohosSnapshotBridge:
                  OhosDesktopSnapshotBridge(isOhosPlatformOverride: false),
              legacyPreferencesDriver: prefs,
              legacyVerifierDriver: InMemoryLegacyVerifierDriver(),
            ),
            dnsLookup: (String _) async => <InternetAddress>[
              InternetAddress.loopbackIPv4,
            ],
            autoHydrateScopeOnSession: false,
          ).bootstrap();
          addTearDown(boot.dispose);

          // 预置同服同 userId 的历史会话条目（复现服务端升级后 App 端过期重登场景）
          final String serverId = SavedLoginCredentialVault.resolveOriginId(
            tlsServer.httpsRootUrl,
          );
          await boot.multiSessionVaultStore.upsertSession(
            MultiSessionEntry(
              profileId: MultiSessionEntry.buildProfileId(
                serverOriginUrl: tlsServer.httpsRootUrl,
                apiPathPrefix: '/prod-api',
                userId: 1001,
              ),
              serverOrigin: tlsServer.httpsRootUrl,
              serverId: serverId,
              apiPathPrefix: '/prod-api',
              userId: 1001,
              username: 'shuaichi',
              nickname: '帅驰',
              jwtToken: _buildFixJwt(1001, 'expired_pre_upgrade_token'),
              jwtExpiresAtEpochSeconds: 1800000000,
              groupId: 10,
              groupRoleCode: 1,
              groupName: '旧分组名',
              bookId: 199,
              bookName: '旧账本名',
              lastActiveAt: '2026-12-01T00:00:00.000Z',
            ),
          );

          await boot.authOnboardingCubit.applyPairingDeepLink(
            tlsServer.pairingDeepLink,
          );
          await boot.authOnboardingCubit.submitRsaLogin(
            username: 'shuaichi',
            plainPassword: 'UpgradeLogin#2027',
          );
          await Future<void>.delayed(const Duration(milliseconds: 250));

          expect(
            boot.activeScopeCubit.state.snapshot.hasAuthenticatedSession,
            isTrue,
          );
          expect(boot.activeScopeCubit.state.username, equals('shuaichi'));
          expect(
            boot.activeScopeCubit.state.activeBookName,
            equals('升级验证账本'),
          );

          final List<MultiSessionEntry> sessions =
              await boot.multiSessionVaultStore.loadAllSessions();
          expect(sessions, hasLength(1));
          expect(sessions.single.jwtToken, equals(tlsServer.issuedJwt));
          expect(sessions.single.bookId, equals(201));
          expect(sessions.single.bookName, equals('升级验证账本'));
        },
      );
    },
  );

  group(
    'Fix #2 — 极速记账台（新建 / 编辑 / 复制同款）内联账单标题行、智能回退与 6 姿态零断焦门禁',
    () {
      testWidgets(
        '1. 标题输入框渲染、留空回退分类名/内部转账、自定义标题入账、一键清空复位及编辑/复制预填与跨 6 姿态零断焦',
        (WidgetTester tester) async {
          final HttpOverrides? savedOverrides = HttpOverrides.current;
          HttpOverrides.global = null;
          addTearDown(() {
            HttpOverrides.global = savedOverrides;
          });

          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = const Size(390, 844);
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            tester.view.resetDisplayFeatures();
          });

          final _TitleQuickAddHarness harness =
              (await tester.runAsync<_TitleQuickAddHarness>(
            _TitleQuickAddHarness.start,
          ))!;
          addTearDown(() => tester.runAsync(harness.dispose));

          await tester.pumpWidget(harness.buildApp());
          await tester.pumpAndSettle();

          // ① 验证标题行与内联 TextField 存在于主白卡内，支出默认占位提示为「账单标题（选填，留空默认取分类）」
          final Finder titleRow = find.byKey(
            const ValueKey<String>('quick_add_title_row'),
          );
          final Finder titleFieldFinder = find.byKey(
            const ValueKey<String>('stable_editor_title_textfield'),
          );
          expect(titleRow, findsOneWidget);
          expect(titleFieldFinder, findsOneWidget);

          TextField titleTextField = tester.widget<TextField>(titleFieldFinder);
          expect(
            titleTextField.decoration?.hintText,
            equals('账单标题（选填，留空默认取分类）'),
          );
          expect(
            find.byKey(const ValueKey<String>('quick_add_clear_title_btn')),
            findsNothing,
          );

          // 切到「转账」Tab 时，标题占位提示自动切换为「账单标题（选填，默认内部转账）」
          await tester.tap(
            find.byKey(const ValueKey<String>('editor_bill_type_3')),
          );
          await tester.pumpAndSettle();
          titleTextField = tester.widget<TextField>(titleFieldFinder);
          expect(
            titleTextField.decoration?.hintText,
            equals('账单标题（选填，默认内部转账）'),
          );

          // 切回「支出」Tab
          await tester.tap(
            find.byKey(const ValueKey<String>('editor_bill_type_1')),
          );
          await tester.pumpAndSettle();

          // ② 留空不填标题直接记一笔 35 元支出 -> 自动回退使用当前所选分类名「餐饮日常」入账
          harness.quickAddCubit.onUserEditedMainExpression('35');
          await tester.pump();
          final QuickAddCommitOutcome? defaultTitleOutcome =
              await tester.runAsync<QuickAddCommitOutcome?>(
            () => harness.quickAddCubit.submit(),
          );
          await _pumpAndDrainIo(tester);
          expect(defaultTitleOutcome, isNotNull);
          expect(defaultTitleOutcome!.title, equals('餐饮日常'));
          expect(harness.submittedAddPayloads, hasLength(1));
          expect(
            harness.submittedAddPayloads.last['title'],
            equals('餐饮日常'),
          );

          // ③ 输入自定义账单标题 -> 出现 >= 44x44pt 清空按钮；提交后报文 title 精确为自定义标题，且提交成功后自动清空复位
          await tester.ensureVisible(titleFieldFinder);
          await tester.pumpAndSettle();
          await tester.enterText(titleFieldFinder, '山姆会员店周末采购');
          await tester.pump();

          final Finder clearTitleBtn = find.byKey(
            const ValueKey<String>('quick_add_clear_title_btn'),
          );
          expect(clearTitleBtn, findsOneWidget);
          expect(tester.getSize(clearTitleBtn).width, greaterThanOrEqualTo(44.0));
          expect(
            tester.getSize(clearTitleBtn).height,
            greaterThanOrEqualTo(44.0),
          );
          expect(harness.quickAddCubit.state.customTitle, equals('山姆会员店周末采购'));
          expect(harness.quickAddCubit.state.hasExplicitCustomTitle, isTrue);

          harness.quickAddCubit.onUserEditedMainExpression('268.50');
          await tester.pump();
          final QuickAddCommitOutcome? customTitleOutcome =
              await tester.runAsync<QuickAddCommitOutcome?>(
            () => harness.quickAddCubit.submit(),
          );
          await _pumpAndDrainIo(tester);
          expect(customTitleOutcome, isNotNull);
          expect(customTitleOutcome!.title, equals('山姆会员店周末采购'));
          expect(
            harness.submittedAddPayloads.last['title'],
            equals('山姆会员店周末采购'),
          );
          expect(harness.editorRegistry.titleCtrl.text, isEmpty);

          // ④ 输入标题后点按 ✕ 清空按钮 -> hasExplicitCustomTitle 自动复位为 false，入账顺滑回退至默认分类名（绝不误报空标题错误）
          await tester.ensureVisible(titleFieldFinder);
          await tester.pumpAndSettle();
          await tester.enterText(titleFieldFinder, '临时草稿标题');
          await tester.pump();
          expect(harness.quickAddCubit.state.hasExplicitCustomTitle, isTrue);

          await tester.tap(clearTitleBtn);
          await tester.pump();
          expect(harness.editorRegistry.titleCtrl.text, isEmpty);
          expect(harness.quickAddCubit.state.customTitle, isEmpty);
          expect(harness.quickAddCubit.state.hasExplicitCustomTitle, isFalse);

          harness.quickAddCubit.onUserEditedMainExpression('18');
          await tester.pump();
          final QuickAddCommitOutcome? clearedFallbackOutcome =
              await tester.runAsync<QuickAddCommitOutcome?>(
            () => harness.quickAddCubit.submit(),
          );
          await _pumpAndDrainIo(tester);
          expect(clearedFallbackOutcome, isNotNull);
          expect(clearedFallbackOutcome!.title, equals('餐饮日常'));

          // ⑤ 编辑存量账单：自动回显原账单标题「星巴克美式」，支持直接修改为「星巴克燕麦拿铁」并 PUT /fortune/bill/modify
          final FortuneBillDto existingBill = FortuneBillDto(
            billId: 7788,
            bookId: 201,
            title: '星巴克美式',
            tradeTime: '2027-01-01 09:30:00',
            billType: 1,
            amount: DecimalMoney.parse('32.00'),
            accountId: 101,
            accountName: '招行储蓄卡',
            categoryAmountPair: <BillCategoryAmountDto>[
              BillCategoryAmountDto(
                categoryId: 100,
                categoryName: '餐饮日常',
                amount: DecimalMoney.parse('32.00'),
              ),
            ],
          );
          await tester.runAsync<bool>(
            () => harness.quickAddCubit.enterEditExisting(existingBill),
          );
          await _pumpAndDrainIo(tester);
          expect(harness.editorRegistry.titleCtrl.text, equals('星巴克美式'));

          await tester.ensureVisible(titleFieldFinder);
          await tester.pumpAndSettle();
          await tester.enterText(titleFieldFinder, '星巴克燕麦拿铁');
          await tester.pump();
          final QuickAddCommitOutcome? editedOutcome =
              await tester.runAsync<QuickAddCommitOutcome?>(
            () => harness.quickAddCubit.submit(),
          );
          await _pumpAndDrainIo(tester);
          expect(editedOutcome, isNotNull);
          expect(editedOutcome!.title, equals('星巴克燕麦拿铁'));
          expect(harness.submittedModifyPayloads, hasLength(1));
          expect(
            harness.submittedModifyPayloads.last['title'],
            equals('星巴克燕麦拿铁'),
          );

          // ⑤-b 复制同款存量账单：同样自动回填源账单标题并支持编辑或覆盖
          await tester.runAsync<bool>(
            () => harness.quickAddCubit.enterCopySameStyle(existingBill),
          );
          await _pumpAndDrainIo(tester);
          expect(harness.editorRegistry.titleCtrl.text, equals('星巴克美式'));

          // ⑥ 跨全 6 组布局姿态切换：标题框处于中文 IME composing 组合期时 EditableTextState 重建次数恒为 0
          await tester.ensureVisible(titleFieldFinder);
          await tester.pumpAndSettle();
          await tester.tap(titleFieldFinder);
          await tester.pump();
          harness.editorRegistry.titleCtrl.value = const TextEditingValue(
            text: '午餐 wucan',
            selection: TextSelection.collapsed(offset: 8),
            composing: TextRange(start: 3, end: 8),
          );
          await tester.pump();

          final Finder titleEditableFinder = find.descendant(
            of: titleFieldFinder,
            matching: find.byType(EditableText),
          );
          final EditableTextState initialTitleEditableState =
              tester.state<EditableTextState>(titleEditableFinder);
          final StableEditorHostState initialHostState =
              tester.state<StableEditorHostState>(
            find.byType(StableEditorHost),
          );

          final List<(Size, List<ui.DisplayFeature>)> postures =
              <(Size, List<ui.DisplayFeature>)>[
            (const Size(390, 844), const <ui.DisplayFeature>[]),
            (const Size(844, 390), const <ui.DisplayFeature>[]),
            (
              const Size(673, 841),
              <ui.DisplayFeature>[
                const ui.DisplayFeature(
                  bounds: Rect.fromLTWH(335, 0, 3, 841),
                  type: ui.DisplayFeatureType.hinge,
                  state: ui.DisplayFeatureState.postureFlat,
                ),
              ],
            ),
            (
              const Size(700, 840),
              <ui.DisplayFeature>[
                const ui.DisplayFeature(
                  bounds: Rect.fromLTWH(0, 418, 700, 4),
                  type: ui.DisplayFeatureType.fold,
                  state: ui.DisplayFeatureState.postureHalfOpened,
                ),
              ],
            ),
            (const Size(820, 1180), const <ui.DisplayFeature>[]),
            (const Size(1366, 1024), const <ui.DisplayFeature>[]),
          ];

          for (final (Size sz, List<ui.DisplayFeature> feats) in postures) {
            tester.view.physicalSize = sz;
            tester.view.displayFeatures = feats;
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(
              identical(
                tester.state<StableEditorHostState>(
                  find.byType(StableEditorHost),
                ),
                initialHostState,
              ),
              isTrue,
            );
            expect(
              identical(
                tester.state<EditableTextState>(titleEditableFinder),
                initialTitleEditableState,
              ),
              isTrue,
            );
            expect(
              harness.editorRegistry.titleCtrl.value.composing,
              equals(const TextRange(start: 3, end: 8)),
            );
          }
        },
      );
    },
  );
}

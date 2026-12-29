import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/bootstrap/app_bootstrap_coordinator.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/modals/business_modal_dispatcher.dart';
import 'package:fortuneboot/app/platform/platform_port_registry.dart';
import 'package:fortuneboot/app/security/applock_recovery_modal.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/currencies/currencies.dart';
import 'package:fortuneboot/features/dictionaries/dictionaries.dart';
import 'package:fortuneboot/features/groups_books/groups_books.dart';
import 'package:fortuneboot/features/quick_add/quick_add.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import 'architecture/g_m1_01_layer_and_color_gate_test.dart'
    show ArchitectureDependencyScanner, SourceColorWhitelistScanner;

const String _kCertASha256 =
    '3083b59434de529af7d3cb746f3725762d7544064f4c26da147ac7580b0e24fe';

const String _kCertBSha256 =
    'f1e2d3c4b5a697887766554433221100ffeeddccbbaa99887766554433221100';

const String _kCertAPem = '''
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

const String _kCertAKeyPem = '''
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

const String _kLoginRsaBareBase64Pub =
    'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAriZVDS9i/C2bz84EWFoA'
    'Ksda6K4fC30nsYrMKYPoQveyiLq3y7kRvFqyqXir8H7mvXqjK5m5knek/ikP3SnE'
    'sqlxrTLvT//h1raUjzNyGlxkYH4EZOEwfvzh/Y9LPWkdaMnlDhVKoHRPi1mzZzIy'
    'Lg80dPNSoC/aws/EtzHojefUoVBDzA+58n3z4K7rH2R2uLalVNfEIG+hD59ehJP1'
    'VZFBKzHXEJ/rQCMqEYZ8AS+2hPboph74quMJP7NcASec3RnGvJWzOutCSeINfkCQ'
    'C1588C4GEVIA/ASMflEcgz53slo5yGvJ0gpZwGQQSSEl9nLGAm+lhpKsPkD6Cmao'
    'yQIDAQAB';

const String _kLoginRsaPrivPem = '''
-----BEGIN PRIVATE KEY-----
MIIEvQIBADANBgkqhkiG9w0BAQEFAASCBKcwggSjAgEAAoIBAQCuJlUNL2L8LZvP
zgRYWgAqx1rorh8LfSexiswpg+hC97KIurfLuRG8WrKpeKvwfua9eqMrmbmSd6T+
KQ/dKcSyqXGtMu9P/+HWtpSPM3IaXGRgfgRk4TB+/OH9j0s9aR1oyeUOFUqgdE+L
WbNnMjIuDzR081KgL9rCz8S3MeiN59ShUEPMD7nyffPgrusfZHa4tqVU18Qgb6EP
n16Ek/VVkUErMdcQn+tAIyoRhnwBL7aE9uimHviq4wk/s1wBJ5zdGca8lbM660JJ
4g1+QJALXnzwLgYRUgD8BIx+URyDPneyWjnIa8nSClnAZBBJISX2csYCb6WGkqw+
QPoKZqjJAgMBAAECggEADeeyonxg93NpfaoHT8n+jxaJjDWcS022yybNeW0hBk6C
e1yz9eN05pNesPMZK3k+fEJGtWGvXwyy6GD9SsfzKYl9BvrKVUVq/Lq/BEDJK2YA
KnI1cJvzGYNLRMnZv0ay2fNGQ53F7nzgUxHvpghB2HVPV3KMQOJr9w0hjw0VnVWT
ppxFPWFmRHZ+k3QS0Il5CNJ7pDU+Uhy1XKaWp+QT3oaCqL/nQNWzA8tN6MU/K40k
VvZk6MmIX8q/C2MOJCDJJ+kmrD+yrSPzCar+OEL6aK5wo+s3XbZK/S9Bpv8RmbJ3
dUedsFeyuWemZ9E+T0HbSjHOBfdpViThQ33jRaslrwKBgQDuxvBwCEP3GjG4wt44
QEmpx5kbxNSMOY0CyU+h3XQaCckPEtIPC8F+ZA7+4Fvom68oSeasorckqNmGHrWA
iO9EfnboYT+v4sVUcbR0qADCWBE6Z0i30aVO6x4/0cC8yznvJynV92HKSJmUmTOe
6woVwI85UIVlihXnM0nPzhjNMwKBgQC6tgmRp+VAFV9AYMxbJBpjrh/KHzZn0d0b
j/MQW/HO9Fs6v/P1FsCKlH2PmbzB2XsMjuVaPw1ldhUEUR4i3snTL8MezMiyn3yF
LbM/uK696DnxybdQNYgmNSeu9DMAdHYjf/U0QiTP8GLtJfeQoOraGbSKk/x3eBge
EhOCrObaEwKBgC0hduKF/WqgDdPRKTVSmVm4uyyveEkEu61SJXX/qGkfflwV/5QO
ccUU3my4NUby3hlsVmg83QbVzz91YHLp7udwS8NCVkpFP2zljOkbtAEHqkHysaDk
xCz1baM8XwSQGOQl79dcSaR1MmoOxt37qM1RtwBrQrtdbSRk4kefubpXAoGAAuFa
BnAznih2PrT/kgxdh9ogzWpr2XAoXAt9cWwpr8qfOanKZqaCM+EUismRWuAzAL+X
lCvS1hTbQCTMNTeAn4xmEyyPkAnbzuYklMARmgZiFnPJKyiYQBaj1RQZUVF6nROV
Qcgfb0HDFOt4BTgmR1UMLvMXevRUUupueJ6YNRcCgYEAg0H1ULJRugN2GEvmEIk8
AjUYyc9SrssoVyixdSUUaB5NvD4Gm9GKn8nZBdGlptr2RRfsAXt+H6dul3zKhON5
8AtxVHB9D2mIOfBovLCmgOSr6byMoWP3fVeaBCt6aHToyGATVLwGmYJEbKzZnxEi
eiLu+bFu0YKQsDaibVTh0CE=
-----END PRIVATE KEY-----
''';

SecurityContext _buildCertAServerContext() {
  return SecurityContext()
    ..useCertificateChainBytes(utf8.encode(_kCertAPem))
    ..usePrivateKeyBytes(utf8.encode(_kCertAKeyPem));
}

/// 构造与服务端 `TokenService.java:167` (`createTokenAndPutUserInCache`) 1:1 一致的真实格式三段式 JWT：
/// Payload 仅含 `{"token":"<uuid>"}`（无任何 `userId` / `uid` / `sub` 声明）！
String _buildServerRealisticUuidOnlyJwt({
  required String tokenUuid,
  int? expEpochSeconds,
}) {
  final String header = base64Url
      .encode(utf8.encode('{"alg":"HS512"}'))
      .replaceAll('=', '');
  final Map<String, Object?> payloadMap = <String, Object?>{
    'token': tokenUuid,
    'exp': ?expEpochSeconds,
  };
  final String payload = base64Url
      .encode(utf8.encode(jsonEncode(payloadMap)))
      .replaceAll('=', '');
  return '$header.$payload.sig_$tokenUuid';
}

Future<T> _runRealAsync<T extends Object>(
  WidgetTester tester,
  Future<T> Function() action,
) async {
  final T? result = await tester.runAsync<T>(action);
  if (result == null) {
    throw StateError('tester.runAsync unexpectedly returned null');
  }
  return result;
}

Future<T?> _runRealNullable<T extends Object>(
  WidgetTester tester,
  Future<T?> Function() action,
) async {
  return await tester.runAsync<T?>(action);
}

Future<void> _runRealVoid(
  WidgetTester tester,
  Future<void> Function() action,
) async {
  await tester.runAsync<void>(action);
}

Future<void> _pumpRealIoHops(WidgetTester tester, {int hops = 10}) async {
  for (int i = 0; i < hops; i++) {
    await _runRealVoid(
      tester,
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await tester.pump(const Duration(milliseconds: 10));
  }
}

Future<void> _drainInFlightHttpAndCleanShutdown({
  required WidgetTester tester,
  required AppBootstrapResult boot,
  required List<_RedTeamTlsNode> servers,
}) async {
  await _pumpRealIoHops(tester, hops: 12);
  await tester.pumpWidget(const SizedBox.shrink());
  await _pumpRealIoHops(tester, hops: 6);
  await _runRealVoid(tester, boot.dispose);
  await _pumpRealIoHops(tester, hops: 4);
  for (final _RedTeamTlsNode srv in servers) {
    await _runRealVoid(tester, srv.dispose);
  }
}

class _StubBiometricPort implements BiometricPort {
  @override
  Future<BiometricCapabilitySnapshot> probeCapability() async {
    return const BiometricCapabilitySnapshot(
      isHardwareSupported: true,
      isEnrolled: true,
      availableModalities: <BiometricModality>{BiometricModality.fingerprint},
    );
  }

  @override
  Future<BiometricAuthOutcome> authenticateSingleFlight({
    required String localizedReason,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    return BiometricAuthOutcome.authenticated;
  }
}

class _StubScreenProtectionPort implements ScreenProtectionPort {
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

class _StubFilePickerPort implements FilePickerPort {
  const _StubFilePickerPort();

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

class _StubImageSavePort implements ImageSavePort {
  const _StubImageSavePort();

  @override
  Future<ImageSaveResult> savePngToGallery({
    required Uint8List pngBytes,
    required String suggestedFileName,
  }) async =>
      const ImageSaveResult(outcome: ImageSaveOutcome.saved);
}

class _StubDocumentExportPort implements DocumentExportPort {
  const _StubDocumentExportPort();

  @override
  Future<DocumentExportResult> exportOrShareDocument(
    DocumentExportRequest request,
  ) async =>
      const DocumentExportResult(outcome: DocumentExportOutcome.exported);
}

PlatformPortRegistry _createPorts({
  required InMemorySecureVault vault,
  required InMemoryLegacyPreferencesDriver prefs,
  required InMemoryLegacyVerifierDriver verifier,
}) {
  return PlatformPortRegistry(
    secureVault: vault,
    biometric: _StubBiometricPort(),
    screenProtection: _StubScreenProtectionPort(),
    filePicker: const _StubFilePickerPort(),
    imageSave: const _StubImageSavePort(),
    documentExport: const _StubDocumentExportPort(),
    ohosSnapshotBridge: OhosDesktopSnapshotBridge(
      driver: InMemoryOhosWidgetNativeDriver(),
      isOhosPlatformOverride: false,
    ),
    legacyPreferencesDriver: prefs,
    legacyVerifierDriver: verifier,
  );
}

/// 轻量真实自签 TLS 1.3 服务端桩（支持 RSA 口令核验登录、登出可控失败、销户验密及流水异常注入）。
class _RedTeamTlsNode {
  _RedTeamTlsNode._({
    required this.server,
    required this.origin,
  });

  final HttpServer server;
  final ServerOriginKey origin;

  final Map<String, ({int userId, String password})> accounts =
      <String, ({int userId, String password})>{};

  bool failLogoutWith503 = false;
  int logoutCode0Hits = 0;
  int loginHits = 0;
  int deleteProfileHits = 0;

  /// 控制 `/fortune/bill/add` 的注入响应 `(httpStatus, rawBody)`。
  (int, String) billAddResponse = (200, '{"code":0,"msg":"OK","data":9101}');
  int billAddHits = 0;
  final List<String?> capturedRequestIds = <String?>[];
  DateTime serverUtcClock = DateTime.utc(2026, 12, 26, 4);

  int _tokenSeq = 0;

  static Future<_RedTeamTlsNode> start() async {
    final HttpServer srv = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      _buildCertAServerContext(),
    );
    final ServerOriginKey origin = ServerOriginKey.fromHostPort(
      host: '127.0.0.1',
      port: srv.port,
    );
    final _RedTeamTlsNode node = _RedTeamTlsNode._(
      server: srv,
      origin: origin,
    );
    srv.listen(node._handleRequest);
    return node;
  }

  Future<void> _handleRequest(HttpRequest req) async {
    req.response.persistentConnection = false;
    req.response.headers
      ..set(HttpHeaders.dateHeader, HttpDate.format(serverUtcClock))
      ..contentType = ContentType.json;

    switch (req.uri.path) {
      case '/getApiVersion':
        req.response
          ..statusCode = 200
          ..write('{"code":0,"msg":"OK","data":"1.8.2"}');
      case '/getConfig':
        req.response
          ..statusCode = 200
          ..write(
            '{"code":0,"msg":"OK","data":{"isCaptchaOn":false,"registerEnabled":true,"passwordRsaTransportSupported":true,"serverTimezone":"Asia/Shanghai"}}',
          );
      case '/getIcp':
        req.response
          ..statusCode = 200
          ..write('{"code":0,"msg":"OK","data":""}');
      case '/getRsaPublicKey':
        req.response
          ..statusCode = 200
          ..write('{"code":0,"msg":"OK","data":"$_kLoginRsaBareBase64Pub"}');
      case '/getAllowRegisterRoles':
        req.response
          ..statusCode = 200
          ..write(
            '{"code":0,"msg":"OK","data":[{"roleId":2,"roleName":"普通成员","roleKey":"common"}]}',
          );
      case '/register':
        final String bodyText = await utf8.decoder.bind(req).join();
        final Map<String, Object?> map =
            (jsonDecode(bodyText) as Map).cast<String, Object?>();
        final String uname = map['username']?.toString().trim() ?? '';
        final String cipher = map['password']?.toString() ?? '';
        final String plain = const RsaPasswordEncryptor()
            .decryptPkcs1Base64ForVerification(
          privateKeyPem: _kLoginRsaPrivPem,
          base64CipherText: cipher,
        );
        accounts[uname] = (userId: 300 + accounts.length + 1, password: plain);
        req.response
          ..statusCode = 200
          ..write('{"code":0,"msg":"OK"}');
      case '/login':
        loginHits += 1;
        final String bodyText = await utf8.decoder.bind(req).join();
        final Map<String, Object?> map =
            (jsonDecode(bodyText) as Map).cast<String, Object?>();
        final String uname = map['username']?.toString().trim() ?? '';
        final String cipher = map['password']?.toString() ?? '';
        String plain = '';
        try {
          plain = const RsaPasswordEncryptor()
              .decryptPkcs1Base64ForVerification(
            privateKeyPem: _kLoginRsaPrivPem,
            base64CipherText: cipher,
          );
        } on Object {
          plain = '';
        }
        final ({int userId, String password})? acc = accounts[uname];
        if (acc == null || acc.password != plain) {
          req.response
            ..statusCode = 200
            ..write('{"code":10004,"msg":"用户名或密码错误"}');
          break;
        }
        _tokenSeq += 1;
        final String realisticJwt = _buildServerRealisticUuidOnlyJwt(
          tokenUuid: 'uuid-$uname-${acc.userId}-$_tokenSeq',
        );
        req.response
          ..statusCode = 200
          ..write(
            jsonEncode(<String, Object?>{
              'code': 0,
              'msg': 'OK',
              'data': <String, Object?>{
                'token': realisticJwt,
                'currentUser': <String, Object?>{
                  'userInfo': <String, Object?>{
                    'userId': acc.userId,
                    'username': uname,
                    'nickname': uname,
                  },
                  'roleKey': 'common',
                  'permissions': const <String>[],
                },
              },
            }),
          );
      case '/logout':
        if (failLogoutWith503) {
          req.response
            ..statusCode = 503
            ..headers.contentType = ContentType.html
            ..write('<html><body>503 Service Unavailable</body></html>');
        } else {
          logoutCode0Hits += 1;
          req.response
            ..statusCode = 200
            ..write('{"code":0,"msg":"OK"}');
        }
      case '/system/user/profile/password':
        req.response
          ..statusCode = 200
          ..write('{"code":0,"msg":"OK"}');
      case '/system/user/profile':
        if (req.method == 'DELETE') {
          deleteProfileHits += 1;
          final String bodyText = await utf8.decoder.bind(req).join();
          final Map<String, Object?> map =
              (jsonDecode(bodyText) as Map).cast<String, Object?>();
          final String cipher = map['password']?.toString() ?? '';
          final String plain = const RsaPasswordEncryptor()
              .decryptPkcs1Base64ForVerification(
            privateKeyPem: _kLoginRsaPrivPem,
            base64CipherText: cipher,
          );
          final bool matchedAny = accounts.values.any(
            (({int userId, String password}) a) => a.password == plain,
          );
          req.response
            ..statusCode = 200
            ..write(
              matchedAny
                  ? '{"code":0,"msg":"OK"}'
                  : '{"code":10004,"msg":"注销口令错误"}',
            );
        } else {
          req.response
            ..statusCode = 200
            ..write('{"code":0,"msg":"OK","data":{}}');
        }
      case '/fortune/group/getDefaultGroupId':
        req.response
          ..statusCode = 200
          ..write('{"code":0,"msg":"OK","data":10}');
      case '/fortune/group/getEnableList':
        req.response
          ..statusCode = 200
          ..write(
            '{"code":0,"msg":"OK","data":[{"groupId":10,"groupName":"默认账本组","roleType":1,"defaultBookId":100,"defaultCurrency":"CNY","enable":true}]}',
          );
      case '/fortune/book/base/10/getEnableList':
        req.response
          ..statusCode = 200
          ..write(
            '{"code":0,"msg":"OK","data":[{"bookId":100,"groupId":10,"bookName":"日常账本","defaultCurrency":"CNY","enable":true}]}',
          );
      case '/fortune/category/100/getEnableList':
        req.response
          ..statusCode = 200
          ..write(
            '{"code":0,"msg":"OK","data":[{"categoryId":11,"categoryName":"餐饮美食","categoryType":1,"parentId":-1,"enable":true,"recycleBin":false}]}',
          );
      case '/fortune/tag/100/getEnableList':
      case '/fortune/payee/100/getEnableList':
      case '/fortune/book/100/getEnableMemberList':
        req.response
          ..statusCode = 200
          ..write('{"code":0,"msg":"OK","data":[]}');
      case '/fortune/account/10/getEnableList':
      case '/fortune/account/10/getAllList':
        req.response
          ..statusCode = 200
          ..write(
            '{"code":0,"msg":"OK","data":[{"accountId":101,"accountName":"主力储蓄卡","accountType":1,"currencyCode":"CNY","balance":"5000.00","canExpense":true,"canIncome":true,"canTransferOut":true,"canTransferIn":true,"enable":true,"recycleBin":false}]}',
          );
      case '/fortune/bill/getPage':
        req.response
          ..statusCode = 200
          ..write('{"code":0,"msg":"OK","data":{"rows":[],"total":0}}');
      case '/fortune/bill/add':
        await req.drain<void>();
        billAddHits += 1;
        capturedRequestIds.add(
          req.headers.value(IdempotencyHeaderInterceptor.requestHeaderName),
        );
        final (int status, String raw) = billAddResponse;
        req.response
          ..statusCode = status
          ..write(raw);
      default:
        await req.drain<void>();
        req.response
          ..statusCode = 200
          ..write('{"code":0,"msg":"OK","data":null}');
    }
    await req.response.close();
  }

  Future<void> dispose() async {
    await server.close(force: true);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    HttpOverrides.global = null;
  });

  group('Red-Team R1 Security & Release Lock Elimination Gate (fix(redteam-r1))', () {
    testWidgets(
      'Test 1: [P0-01 路径 A] alice@serverA 冷启动 -> 退登切换 bob@serverB (及改密/换证/自动登录切点) -> 重锁只读锚定 bob@serverB，拒绝 alice 越权恢复且 ActiveSessionVault 零污染',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1194, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _RedTeamTlsNode serverA =
            await _runRealAsync(tester, _RedTeamTlsNode.start);
        final _RedTeamTlsNode serverB =
            await _runRealAsync(tester, _RedTeamTlsNode.start);
        serverA.accounts['alice'] = (userId: 101, password: 'AlicePassword#1');
        serverB.accounts['bob'] = (userId: 202, password: 'BobPassword#2');

        // serverA / serverB 由末尾 _drainInFlightHttpAndCleanShutdown 顺序关闭

        final InMemorySecureVault vault = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver prefs =
            InMemoryLegacyPreferencesDriver(
          initialValues: <String, Object?>{
            LegacyStorageKeys.v2InstallMarker: true,
          },
        );
        final InMemoryLegacyVerifierDriver verifierDriver =
            InMemoryLegacyVerifierDriver();

        const Pbkdf2AppLockCredentialCodec codec =
            Pbkdf2AppLockCredentialCodec();
        final String pinVerifier = await _runRealAsync(
          tester,
          () => codec.createPinVerifier(
            '135790',
            deterministicSalt16: List<int>.filled(16, 0x41),
          ),
        );

        // 预置 alice@serverA 冷启动持久化会话与应用锁配置
        final TrustedCertFingerprintStore seedPins =
            TrustedCertFingerprintStore(secureVault: vault);
        await _runRealVoid(tester, () async {
          await seedPins.savePinAndVerifyReadback(
            origin: serverA.origin,
            sha256Fingerprint: _kCertASha256,
          );
          await seedPins.savePinAndVerifyReadback(
            origin: serverB.origin,
            sha256Fingerprint: _kCertASha256,
          );
          final ActiveSessionVault seedSession =
              ActiveSessionVault(secureVault: vault);
          await seedSession.establishSession(
            serverId: serverA.origin.originId,
            serverBaseUrl: serverA.origin.originUrl,
            userId: 101,
            jwtToken: _buildServerRealisticUuidOnlyJwt(
              tokenUuid: 'uuid-alice-cold-boot',
            ),
          );
          await seedSession.dispose();
          await vault.write(
            namespace: VaultNamespace.activeSession,
            key: LegacyStorageKeys.v3CachedUserInfo,
            value: jsonEncode(<String, Object?>{
              'userInfo': <String, Object?>{
                'userId': 101,
                'username': 'alice',
              },
              'roleKey': 'common',
            }),
          );
          await vault.write(
            namespace: VaultNamespace.appLockVerifier,
            key: LegacyStorageKeys.v3AppLockEnabled,
            value: 'true',
          );
          await vault.write(
            namespace: VaultNamespace.appLockVerifier,
            key: LegacyStorageKeys.v3AppLockMethod,
            value: 'pin',
          );
          await vault.write(
            namespace: VaultNamespace.appLockVerifier,
            key: LegacyStorageKeys.v3AppLockPinLength,
            value: '6',
          );
          await vault.write(
            namespace: VaultNamespace.appLockVerifier,
            key: LegacyStorageKeys.v3AppLockVerifier,
            value: pinVerifier,
          );
          await vault.write(
            namespace: VaultNamespace.migrationJournal,
            key: LegacyStorageKeys.v3MigrationJournalKey,
            value: const MigrationJournalV1(
              stage: MigrationStage.completed,
            ).toJsonString(),
          );
        });

        final AppBootstrapCoordinator coordinator = AppBootstrapCoordinator(
          autoHydrateScopeOnSession: false,
          ports: _createPorts(
            vault: vault,
            prefs: prefs,
            verifier: verifierDriver,
          ),
        );
        final AppBootstrapResult boot =
            await _runRealAsync(tester, coordinator.bootstrap);

        await tester.pumpWidget(FortuneApp.fromBootstrap(boot));
        await _pumpRealIoHops(tester, hops: 8);

        final AppLockController lockCtrl = boot.appLockController;
        expect(lockCtrl.state.isLocked, isTrue);
        expect(lockCtrl.state.lockedServerOrigin, equals(serverA.origin));
        expect(lockCtrl.state.lockedUsername, equals('alice'));
        expect(lockCtrl.state.lockedUserId, equals(101));

        // 1. 解锁冷启动应用锁，随后 alice 执行主动登出 -> 断言锚点立即清零
        for (final String d in '135790'.split('')) {
          await _runRealNullable(tester, () => lockCtrl.appendPinDigit(d));
        }
        await tester.pump();
        expect(lockCtrl.state.isLocked, isFalse);

        await _runRealVoid(tester, boot.authOnboardingCubit.performSafeLogout);
        await tester.pump();
        expect(lockCtrl.state.hasLockedOnlineSession, isFalse);
        expect(lockCtrl.state.lockedServerOrigin, isNull);
        expect(lockCtrl.state.lockedUsername, isEmpty);
        expect(lockCtrl.state.lockedUserId, isNull);

        // 2. 切换连接 serverB 并登录 bob@serverB -> 断言锚点零滞后更新为 bob@serverB
        await _runRealVoid(
          tester,
          () => boot.authOnboardingCubit.connectAndProbeServer(
            overrideUrl: serverB.origin.originUrl,
          ),
        );
        final bool bobLoggedIn = await _runRealAsync(
          tester,
          () => boot.authOnboardingCubit.submitRsaLogin(
            username: 'bob',
            plainPassword: 'BobPassword#2',
          ),
        );
        expect(bobLoggedIn, isTrue);
        await _pumpRealIoHops(tester, hops: 8);

        final String bobJwtBeforeLock =
            boot.activeSessionVault.currentRecord.jwtToken!;
        expect(bobJwtBeforeLock, isNotEmpty);
        expect(boot.activeSessionVault.currentRecord.userId, equals(202));
        expect(
          boot.activeSessionVault.currentRecord.serverId,
          equals(serverB.origin.originId),
        );
        expect(lockCtrl.state.lockedServerOrigin, equals(serverB.origin));
        expect(lockCtrl.state.lockedUsername, equals('bob'));
        expect(lockCtrl.state.lockedUserId, equals(202));

        // 3. 切后台触发立即重锁，并进入「忘记 PIN · 联机验证恢复」
        lockCtrl.onAppBackgrounded();
        await tester.pump();
        expect(lockCtrl.state.isLocked, isTrue);

        await _runRealVoid(
          tester,
          lockCtrl.enterForgotCredentialOnlineRecovery,
        );
        await tester.pump();

        // UI 只读锁定的是 bob@serverB，绝无 alice@serverA 残留
        expect(
          find.text(serverB.origin.baseUri.toString()),
          findsOneWidget,
        );
        expect(find.text('bob'), findsOneWidget);
        expect(find.text('alice'), findsNothing);
        expect(
          find.text(serverA.origin.baseUri.toString()),
          findsNothing,
        );

        // 4. 尝试用 alice 的口令在锁屏恢复面板解锁 -> 100% 拒绝且 bob 会话零污染
        final bool rejectedOnBobOrigin = await _runRealAsync(
          tester,
          () => lockCtrl.verifyOnlineAccountPassword(
            plainPassword: 'AlicePassword#1',
          ),
        );
        expect(rejectedOnBobOrigin, isFalse);
        expect(lockCtrl.state.isLocked, isTrue);
        expect(
          boot.activeSessionVault.currentRecord.jwtToken,
          equals(bobJwtBeforeLock),
        );

        // 5. 纵深防御测试：即便恶意篡改内存锚点回指 alice@serverA，verifyOnlineAccountPassword 的
        // ActiveSessionVault 实时回读守卫亦在发包前硬阻断跨号恢复（serverA 0 次越权登录、ActiveSessionVault 0 覆写）！
        final int serverALoginsBefore = serverA.loginHits;
        lockCtrl.bindLockedSessionAnchor(
          serverOrigin: serverA.origin,
          username: 'alice',
          userId: 101,
        );
        final bool blockedByVaultGuard = await _runRealAsync(
          tester,
          () => lockCtrl.verifyOnlineAccountPassword(
            plainPassword: 'AlicePassword#1',
          ),
        );
        expect(blockedByVaultGuard, isFalse);
        expect(serverA.loginHits, equals(serverALoginsBefore));
        expect(lockCtrl.state.isLocked, isTrue);
        expect(
          boot.activeSessionVault.currentRecord.serverId,
          equals(serverB.origin.originId),
        );
        expect(boot.activeSessionVault.currentRecord.userId, equals(202));
        expect(
          boot.activeSessionVault.currentRecord.jwtToken,
          equals(bobJwtBeforeLock),
        );

        // 恢复真实锚点后，改密退登与自助注册自动登录切点同样 100% 实时同步锚点
        lockCtrl.bindLockedSessionAnchor(
          serverOrigin: serverB.origin,
          username: 'bob',
          userId: 202,
        );
        final bool bobVerified = await _runRealAsync(
          tester,
          () => lockCtrl.verifyOnlineAccountPassword(
            plainPassword: 'BobPassword#2',
          ),
        );
        expect(bobVerified, isTrue);
        final bool newPinCommitted = await _runRealAsync(
          tester,
          () => lockCtrl.commitNewPinAfterVerification(
            newPin: '246810',
            confirmPin: '246810',
          ),
        );
        expect(newPinCommitted, isTrue);
        expect(lockCtrl.state.isLocked, isFalse);

        // 改密退登切点 -> 锚点立即清空
        await _runRealVoid(
          tester,
          () => boot.sysProfileApiService.updatePasswordAndEvictSession(
            oldPassword: 'BobPassword#2',
            newPassword: 'BobPassword#2New',
          ),
        );
        await tester.pump();
        expect(lockCtrl.state.hasLockedOnlineSession, isFalse);
        expect(lockCtrl.state.lockedServerOrigin, isNull);

        // 注册自动登录切点 -> 锚点立即绑定新注册账号 carol@serverB
        await _runRealVoid(tester, boot.authOnboardingCubit.navigateToRegister);
        await _runRealVoid(
          tester,
          () => boot.authOnboardingCubit.submitSelfRegistration(
            username: 'carol',
            nickname: 'Carol',
            roleId: 2,
            plainPassword: 'CarolPassword#3',
            confirmPassword: 'CarolPassword#3',
          ),
        );
        await tester.pump();
        expect(lockCtrl.state.hasLockedOnlineSession, isTrue);
        expect(lockCtrl.state.lockedServerOrigin, equals(serverB.origin));
        expect(lockCtrl.state.lockedUsername, equals('carol'));

        await _drainInFlightHttpAndCleanShutdown(
          tester: tester,
          boot: boot,
          servers: <_RedTeamTlsNode>[serverA, serverB],
        );
      },
    );

    testWidgets(
      'Test 2: [P0-01 路径 B] 未登录空会话冷启动 -> 运行期登录 bob@serverB 并开启应用锁 -> 重锁后 hasLockedOnlineSession==true、#3 弹窗正常提交且无密抹锁出口被 ActiveSessionVault 回读硬阻断',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1194, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _RedTeamTlsNode serverB =
            await _runRealAsync(tester, _RedTeamTlsNode.start);
        serverB.accounts['bob'] = (userId: 202, password: 'BobRuntime#2026');
        // serverB 由末尾 _drainInFlightHttpAndCleanShutdown 顺序关闭

        final InMemorySecureVault vault = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver prefs =
            InMemoryLegacyPreferencesDriver(
          initialValues: <String, Object?>{
            LegacyStorageKeys.v2InstallMarker: true,
          },
        );
        final InMemoryLegacyVerifierDriver verifierDriver =
            InMemoryLegacyVerifierDriver();

        await _runRealVoid(tester, () async {
          await TrustedCertFingerprintStore(secureVault: vault)
              .savePinAndVerifyReadback(
            origin: serverB.origin,
            sha256Fingerprint: _kCertASha256,
          );
          await vault.write(
            namespace: VaultNamespace.migrationJournal,
            key: LegacyStorageKeys.v3MigrationJournalKey,
            value: const MigrationJournalV1(
              stage: MigrationStage.completed,
            ).toJsonString(),
          );
        });

        // 1. 以未登录空会话冷启动
        final AppBootstrapCoordinator coordinator = AppBootstrapCoordinator(
          autoHydrateScopeOnSession: false,
          ports: _createPorts(
            vault: vault,
            prefs: prefs,
            verifier: verifierDriver,
          ),
        );
        final AppBootstrapResult boot =
            await _runRealAsync(tester, coordinator.bootstrap);

        final AppLockController lockCtrl = boot.appLockController;
        expect(boot.activeSessionVault.currentRecord.hasActiveJwt, isFalse);
        expect(lockCtrl.state.hasLockedOnlineSession, isFalse);
        expect(lockCtrl.state.enabled, isFalse);

        await tester.pumpWidget(FortuneApp.fromBootstrap(boot));
        await _pumpRealIoHops(tester, hops: 8);

        // 2. 运行期连接并登录 bob@serverB，随后在设置中开启 6 位应用锁 PIN
        await _runRealVoid(
          tester,
          () => boot.authOnboardingCubit.connectAndProbeServer(
            overrideUrl: serverB.origin.originUrl,
          ),
        );
        final bool loggedIn = await _runRealAsync(
          tester,
          () => boot.authOnboardingCubit.submitRsaLogin(
            username: 'bob',
            plainPassword: 'BobRuntime#2026',
          ),
        );
        expect(loggedIn, isTrue);
        await _pumpRealIoHops(tester, hops: 8);

        final bool pinConfigured = await _runRealAsync(
          tester,
          () => lockCtrl.configurePinFromSettings(
            newPin: '654321',
            confirmPin: '654321',
          ),
        );
        expect(pinConfigured, isTrue);
        final String? savedVerifierBefore = await _runRealNullable(
          tester,
          () => vault.read(
            namespace: VaultNamespace.appLockVerifier,
            key: LegacyStorageKeys.v3AppLockVerifier,
          ),
        );
        expect(savedVerifierBefore, isNotNull);
        expect(savedVerifierBefore, isNotEmpty);
        final String bobActiveJwt =
            boot.activeSessionVault.currentRecord.jwtToken!;
        expect(bobActiveJwt, isNotEmpty);

        // 3. 切后台重锁 -> 断言 hasLockedOnlineSession == true 且锁定 bob@serverB
        lockCtrl.onAppBackgrounded();
        await tester.pump();
        expect(lockCtrl.state.isLocked, isTrue);
        expect(lockCtrl.state.hasLockedOnlineSession, isTrue);
        expect(lockCtrl.state.lockedServerOrigin, equals(serverB.origin));
        expect(lockCtrl.state.lockedUsername, equals('bob'));

        // 4. 模拟极端场景：即便将内存锚点强行置空，直接调用 evictUnauthenticatedLocalStateAndResetToOnboarding()
        // 亦被 ActiveSessionVault 回读守卫硬阻断，自动补齐 bob@serverB 锚点，v3AppLockVerifier 与活跃 JWT 零丢失！
        lockCtrl.bindLockedSessionAnchor(
          serverOrigin: null,
          username: '',
          userId: null,
        );
        expect(lockCtrl.state.hasLockedOnlineSession, isFalse);

        await _runRealVoid(
          tester,
          lockCtrl.evictUnauthenticatedLocalStateAndResetToOnboarding,
        );
        await tester.pump();

        expect(lockCtrl.state.enabled, isTrue);
        expect(lockCtrl.state.isLocked, isTrue);
        expect(lockCtrl.state.hasLockedOnlineSession, isTrue);
        expect(lockCtrl.state.lockedServerOrigin, equals(serverB.origin));
        expect(lockCtrl.state.lockedUsername, equals('bob'));
        expect(
          await _runRealNullable(
            tester,
            () => vault.read(
              namespace: VaultNamespace.appLockVerifier,
              key: LegacyStorageKeys.v3AppLockEnabled,
            ),
          ),
          equals('true'),
        );
        expect(
          await _runRealNullable(
            tester,
            () => vault.read(
              namespace: VaultNamespace.appLockVerifier,
              key: LegacyStorageKeys.v3AppLockVerifier,
            ),
          ),
          equals(savedVerifierBefore),
        );
        expect(boot.activeSessionVault.currentRecord.hasActiveJwt, isTrue);
        expect(
          boot.activeSessionVault.currentRecord.jwtToken,
          equals(bobActiveJwt),
        );

        // 5. 验证 #3 applock_recovery 弹窗：即便打开前内存锚点为空，弹窗挂载时亦自动从 ActiveSessionVault 水合 bob@serverB 且按钮可正常提交验密！
        lockCtrl.bindLockedSessionAnchor(
          serverOrigin: null,
          username: '',
          userId: null,
        );

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<ActiveScopeCubit>.value(value: boot.activeScopeCubit),
              BlocProvider<AmountMaskCubit>.value(value: boot.amountMaskCubit),
              BlocProvider<BusinessModalHostCubit>.value(
                value: boot.modalHostCubit,
              ),
              BlocProvider<AppLockController>.value(value: lockCtrl),
            ],
            child: MaterialApp(
              theme: buildFortuneThemeData(brightness: Brightness.light),
              home: Scaffold(
                body: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    const SizedBox.expand(),
                    BusinessModalDispatcher(
                      posture: PostureMetrics.resolve(
                        viewportSize: const Size(1194, 900),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        boot.modalHostCubit.openModal(BusinessModalKind.applockRecovery);
        await tester.pump();
        await _runRealVoid(
          tester,
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AppLockRecoveryModal), findsOneWidget);
        expect(find.text('未绑定活跃节点'), findsNothing);
        expect(find.text('未绑定活跃账号'), findsNothing);
        expect(
          find.text(serverB.origin.baseUri.toString()),
          findsOneWidget,
        );
        expect(find.text('bob'), findsOneWidget);

        final Finder modalVerifyBtn =
            find.byKey(const ValueKey<String>('modal_applock_verify_btn'));
        expect(
          tester.widget<HigButton>(modalVerifyBtn).onPressed,
          isNotNull,
        );

        await tester.enterText(
          find.byKey(const ValueKey<String>('modal_applock_password_field')),
          'BobRuntime#2026',
        );
        await tester.pump();

        final int loginsBeforeModalSubmit = serverB.loginHits;
        await _runRealVoid(tester, () async {
          tester.widget<HigButton>(modalVerifyBtn).onPressed!();
          for (int i = 0;
              i < 40 && serverB.loginHits == loginsBeforeModalSubmit;
              i++) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
          await Future<void>.delayed(const Duration(milliseconds: 30));
        });
        await tester.pumpAndSettle();

        expect(
          lockCtrl.state.onlineRecoveryStage,
          equals(OnlineRecoveryStage.setNewPinAfterOnlineAuth),
        );
        expect(
          find.byKey(const ValueKey<String>('modal_applock_recovery_pin_setup')),
          findsOneWidget,
        );

        await _drainInFlightHttpAndCleanShutdown(
          tester: tester,
          boot: boot,
          servers: <_RedTeamTlsNode>[serverB],
        );
      },
    );

    testWidgets(
      'Test 3: [P1-01] 同节点 S1 真实格式无 userId Claim JWT：账号 A (101) 离线登出与换证入队 -> 账号 B (102) 自助销户粉碎 -> B 归零且 A 的 2 条待注销凭证 100% 完好保留（0 误删）',
      (WidgetTester tester) async {
        final _RedTeamTlsNode nodeS1 =
            await _runRealAsync(tester, _RedTeamTlsNode.start);
        nodeS1.accounts['user_a'] = (userId: 101, password: 'UserAPass#101');
        nodeS1.accounts['user_b'] = (userId: 102, password: 'UserBPass#102');
        addTearDown(() async {
          await _runRealVoid(tester, nodeS1.dispose);
        });

        final InMemorySecureVault vault = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver prefs =
            InMemoryLegacyPreferencesDriver(
          initialValues: <String, Object?>{
            LegacyStorageKeys.v2InstallMarker: true,
          },
        );
        final InMemoryLegacyVerifierDriver verifierDriver =
            InMemoryLegacyVerifierDriver();

        await _runRealVoid(tester, () async {
          await TrustedCertFingerprintStore(secureVault: vault)
              .savePinAndVerifyReadback(
            origin: nodeS1.origin,
            sha256Fingerprint: _kCertASha256,
          );
          await vault.write(
            namespace: VaultNamespace.migrationJournal,
            key: LegacyStorageKeys.v3MigrationJournalKey,
            value: const MigrationJournalV1(
              stage: MigrationStage.completed,
            ).toJsonString(),
          );
        });

        final AppBootstrapCoordinator coordinator = AppBootstrapCoordinator(
          autoHydrateScopeOnSession: false,
          ports: _createPorts(
            vault: vault,
            prefs: prefs,
            verifier: verifierDriver,
          ),
        );
        final AppBootstrapResult boot =
            await _runRealAsync(tester, coordinator.bootstrap);
        addTearDown(() async {
          await _runRealVoid(tester, boot.dispose);
        });

        // 1. 账号 A (userId=101) 登录同节点 S1：服务端返回仅含 {"token":"uuid-..."} 无 userId Claim 的真实格式 JWT
        final TokenDto loginA1 = await _runRealAsync(
          tester,
          () => boot.authOnboardingApiService.loginAndEstablishSession(
            origin: nodeS1.origin,
            username: 'user_a',
            plainPassword: 'UserAPass#101',
            rsaPublicKeyBase64: _kLoginRsaBareBase64Pub,
            isCaptchaOn: false,
          ),
        );
        final String jwtA1 = loginA1.token;
        expect(
          ServerRevocationOutboxRecord.tryExtractUserIdFromJwt(jwtA1),
          isNull,
          reason: '真实服务端 JWT Payload 不含 userId Claim',
        );

        // 模拟离线/弱网（/logout 返回 503），账号 A 执行 logoutSafely() 入队第 1 条记录
        nodeS1.failLogoutWith503 = true;
        await _runRealVoid(
          tester,
          () => boot.authOnboardingApiService.logoutSafely(
            explicitOrigin: nodeS1.origin,
          ),
        );

        // 2. 账号 A 再次登录并触发 TLS 换证入队第 2 条记录（同样无 userId Claim）
        final TokenDto loginA2 = await _runRealAsync(
          tester,
          () => boot.authOnboardingApiService.loginAndEstablishSession(
            origin: nodeS1.origin,
            username: 'user_a',
            plainPassword: 'UserAPass#101',
            rsaPublicKeyBase64: _kLoginRsaBareBase64Pub,
            isCaptchaOn: false,
          ),
        );
        final String jwtA2 = loginA2.token;
        expect(
          ServerRevocationOutboxRecord.tryExtractUserIdFromJwt(jwtA2),
          isNull,
        );

        await _runRealAsync(
          tester,
          () => boot.pinRotationCoordinator.rotateCertificatePin(
            origin: nodeS1.origin,
            newPinOutOfBandInput: _kCertBSha256,
          ),
        );
        // 换证后将服务端实际使用的证书指纹切回 _kCertASha256 以便后续账号 B 在同节点 S1 正常通信
        await _runRealVoid(
          tester,
          () => boot.pinStore.savePinAndVerifyReadback(
            origin: nodeS1.origin,
            sha256Fingerprint: _kCertASha256,
          ),
        );
        // 换证清会话后 AppLockController 锚点必须已同步清空
        expect(boot.appLockController.state.hasLockedOnlineSession, isFalse);

        final List<ServerRevocationOutboxRecord> afterAEnqueues =
            await _runRealAsync(tester, boot.outboxStore.loadAllRecords);
        expect(afterAEnqueues, hasLength(2));
        for (final ServerRevocationOutboxRecord rec in afterAEnqueues) {
          expect(rec.userId, equals(101));
        }

        // 3. 同一节点 S1 上登录账号 B (userId=102)，先产生 1 条 B 的离线登出票，再重新登录 B 并执行 DELETE /system/user/profile 自助销户粉碎
        final TokenDto loginB1 = await _runRealAsync(
          tester,
          () => boot.authOnboardingApiService.loginAndEstablishSession(
            origin: nodeS1.origin,
            username: 'user_b',
            plainPassword: 'UserBPass#102',
            rsaPublicKeyBase64: _kLoginRsaBareBase64Pub,
            isCaptchaOn: false,
          ),
        );
        final String jwtBOld = loginB1.token;
        expect(
          ServerRevocationOutboxRecord.tryExtractUserIdFromJwt(jwtBOld),
          isNull,
        );
        await _runRealVoid(
          tester,
          () => boot.authOnboardingApiService.logoutSafely(
            explicitOrigin: nodeS1.origin,
          ),
        );

        final TokenDto loginB2 = await _runRealAsync(
          tester,
          () => boot.authOnboardingApiService.loginAndEstablishSession(
            origin: nodeS1.origin,
            username: 'user_b',
            plainPassword: 'UserBPass#102',
            rsaPublicKeyBase64: _kLoginRsaBareBase64Pub,
            isCaptchaOn: false,
          ),
        );
        final String jwtBActive = loginB2.token;
        expect(
          boot.appLockController.state.lockedUsername,
          equals('user_b'),
        );
        expect(boot.appLockController.state.lockedUserId, equals(102));

        final ScopedAccountWipeVerificationReport wipeReport =
            await _runRealAsync(
          tester,
          () => boot.sysProfileApiService.selfDeleteAccountWithRsaAndShredScope(
            plainPassword: 'UserBPass#102',
          ),
        );

        // 4. 断言账号 B 的活跃会话、同作用域待注销记录与 AppLock 锚点全部清零，而账号 A 的 2 条待注销记录 100% 完好保留！
        expect(wipeReport.isZeroResidualVerified, isTrue);
        expect(wipeReport.wipedUserId, equals(102));
        expect(wipeReport.outboxRemainingCountForScope, equals(0));
        expect(boot.activeSessionVault.currentRecord.hasActiveJwt, isFalse);
        expect(boot.appLockController.state.hasLockedOnlineSession, isFalse);
        expect(
          await _runRealAsync(
            tester,
            () => boot.outboxStore.containsJwt(jwtBOld),
          ),
          isFalse,
        );
        expect(
          await _runRealAsync(
            tester,
            () => boot.outboxStore.containsJwt(jwtBActive),
          ),
          isFalse,
        );

        expect(
          await _runRealAsync(
            tester,
            () => boot.outboxStore.containsJwt(jwtA1),
          ),
          isTrue,
          reason: '同节点账号 A 的离线登出待吊销凭证严禁被账号 B 销户误删',
        );
        expect(
          await _runRealAsync(
            tester,
            () => boot.outboxStore.containsJwt(jwtA2),
          ),
          isTrue,
          reason: '同节点账号 A 的换证待吊销凭证严禁被账号 B 销户误删',
        );
        expect(
          await _runRealAsync(
            tester,
            () => boot.outboxStore.countRecordsForUserScope(
              serverOriginKey: nodeS1.origin.originId,
              userId: 101,
            ),
          ),
          equals(2),
        );
      },
    );

    testWidgets(
      'Test 4: [P1-02] pubspec.lock 保持 Flutter >=3.41.0 基线 + 三端发版脚本零废止路径/零 l10n 生成 + [P2-01] bizCode==106 与反代非标 HTTP 401/403 100% 保锁不丢 requestId',
      (WidgetTester tester) async {
        final Directory repoRoot = Directory.current;

        // ── Part A: [P1-02] pubspec.lock SDK 下限与发版脚本静态门禁 ──
        final File lockFile = File(p.join(repoRoot.path, 'pubspec.lock'));
        expect(lockFile.existsSync(), isTrue);
        final YamlMap lockYaml = loadYaml(lockFile.readAsStringSync()) as YamlMap;
        final YamlMap sdks = lockYaml['sdks'] as YamlMap;
        expect(
          sdks['flutter']?.toString(),
          equals('>=3.41.0'),
          reason: 'pubspec.lock 必须保持 OpenHarmony flutter_flutter 3.41.x 冻结基线，严禁漂移至 >=3.47.0',
        );
        // 【工程约束 / 防误报】兼容上游 f30895e (修复 iOS 构建失败) 锁定 pubspec.lock 零改动基线 (>=3.13.0-0 <4.0.0)，同时锁定 flutter >=3.41.0。
        expect(
          sdks['dart']?.toString(),
          isIn(const <String>['>=3.11.0 <4.0.0', '>=3.13.0-0 <4.0.0']),
        );

        final List<String> releaseScripts = <String>[
          'build.sh',
          'scripts/set_ohos_version.ps1',
          'scripts/build_android.ps1',
        ];
        for (final String relScript in releaseScripts) {
          final File scriptFile = File(p.join(repoRoot.path, relScript));
          expect(scriptFile.existsSync(), isTrue, reason: '缺少发版脚本 $relScript');
          final String scriptText = scriptFile.readAsStringSync();
          expect(
            scriptText.contains('lib/core/app/app_release_version.dart'),
            isFalse,
            reason: '$relScript 严禁引用已废止路径 lib/core/app/app_release_version.dart',
          );
          expect(
            scriptText.contains(r'lib\core\app\app_release_version.dart'),
            isFalse,
            reason: '$relScript 严禁引用已废止 Windows 路径 lib\\core\\app\\app_release_version.dart',
          );
          expect(
            scriptText.contains('tool/generate_l10n.dart') ||
                scriptText.contains(r'tool\generate_l10n.dart'),
            isFalse,
            reason: '$relScript 严禁调用 tool/generate_l10n.dart 产生非法顶层目录 lib/generated/',
          );
        }

        expect(
          File(p.join(repoRoot.path, 'build.sh'))
              .readAsStringSync()
              .contains('lib/core/version/app_release_version.dart'),
          isTrue,
        );
        expect(
          File(p.join(repoRoot.path, 'scripts/set_ohos_version.ps1'))
              .readAsStringSync()
              .contains(r'lib\core\version\app_release_version.dart'),
          isTrue,
        );

        final File versionFile = File(
          p.join(repoRoot.path, 'lib/core/version/app_release_version.dart'),
        );
        expect(versionFile.existsSync(), isTrue);
        expect(AppReleaseVersion.name, isNotEmpty);
        expect(AppReleaseVersion.build, isNotEmpty);
        expect(
          AppReleaseVersion.display,
          equals('${AppReleaseVersion.name}（${AppReleaseVersion.build}）'),
        );

        const ArchitectureDependencyScanner archScanner =
            ArchitectureDependencyScanner();
        const SourceColorWhitelistScanner colorScanner =
            SourceColorWhitelistScanner();
        final String versionDartSource = versionFile.readAsStringSync();
        expect(
          archScanner.scanDartSource(
            sourceRelPathInLib: 'core/version/app_release_version.dart',
            dartSource: versionDartSource,
          ),
          isEmpty,
        );
        expect(
          colorScanner.scanDartSource(
            sourceRelPathInLib: 'core/version/app_release_version.dart',
            dartSource: versionDartSource,
          ),
          isEmpty,
        );

        // ── Part B: [P2-01] PendingWireOutcomeClassifier 单元级精确验证 ──
        final PendingWireAttemptResult ex106 =
            PendingWireOutcomeClassifier.classifyThrownException(
          const FortuneBusinessException(
            bizCode: FortuneBizCodes.noAuthorization,
            message: 'COMMON_NO_AUTHORIZATION',
          ),
        );
        expect(ex106.kind, equals(PendingWireOutcomeKind.replayDeferredRetry));

        final PendingWireAttemptResult resp106 =
            PendingWireOutcomeClassifier.classifyNormalBillResponse(
          resp: const FortuneApiResponse<Object?>(
            code: FortuneBizCodes.noAuthorization,
            message: '未授权',
            httpStatus: 200,
          ),
          actionType: PendingActionType.add,
        );
        expect(
          resp106.kind,
          equals(PendingWireOutcomeKind.replayDeferredRetry),
        );

        final PendingWireAttemptResult proxy401 =
            PendingWireOutcomeClassifier.classifyNormalBillResponse(
          resp: const FortuneApiResponse<Object?>(
            code: 0,
            message: 'OK',
            httpStatus: 401,
            isValidJsonEnvelope: false,
          ),
          actionType: PendingActionType.add,
        );
        expect(
          proxy401.kind,
          equals(PendingWireOutcomeKind.replayDeferredRetry),
        );

        final PendingWireAttemptResult proxy403 =
            PendingWireOutcomeClassifier.classifyNormalBillResponse(
          resp: const FortuneApiResponse<Object?>(
            code: 0,
            message: 'forbidden',
            httpStatus: 403,
            isValidJsonEnvelope: false,
          ),
          actionType: PendingActionType.add,
        );
        expect(
          proxy403.kind,
          equals(PendingWireOutcomeKind.replayDeferredRetry),
        );

        // 对比验证：合法认证 HTTP 200 + 标准 ResponseDTO JSON 确定性参数错误 103 仍正常解锁可改稿
        final PendingWireAttemptResult valid103 =
            PendingWireOutcomeClassifier.classifyNormalBillResponse(
          resp: const FortuneApiResponse<Object?>(
            code: FortuneBizCodes.invalidParameter,
            message: '参数校验未通过',
            httpStatus: 200,
          ),
          actionType: PendingActionType.add,
        );
        expect(
          valid103.kind,
          equals(PendingWireOutcomeKind.replayRejectedEditable),
        );

        // ── Part C: [P2-01] QuickAddCubit 端到端真实 TLS 注入 106 / 非标 401 / 非标 403 保锁验证 ──
        final _RedTeamTlsNode server =
            await _runRealAsync(tester, _RedTeamTlsNode.start);
        addTearDown(() async {
          await _runRealVoid(tester, server.dispose);
        });

        final InMemorySecureVault vault = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver prefsDriver =
            InMemoryLegacyPreferencesDriver();
        final TrustedCertFingerprintStore pinStore =
            TrustedCertFingerprintStore(secureVault: vault);
        int monotonicMs = 1000;
        final TrustedServerClockTracker clockTracker =
            TrustedServerClockTracker(
          monotonicMillisProvider: () => monotonicMs,
          bootId: 'boot-redteam-r1',
        );
        final TofuTlsHttpClientFactory tlsFactory =
            TofuTlsHttpClientFactory(pinStore: pinStore);
        final ActiveSessionVault sessionVault =
            ActiveSessionVault(secureVault: vault);
        final ServerRevocationOutboxStore outboxStore =
            ServerRevocationOutboxStore(
          secureVault: vault,
          tlsClientFactory: tlsFactory,
          clockTracker: clockTracker,
        );
        final ActiveScopeCubit activeScopeCubit = ActiveScopeCubit();

        await _runRealVoid(tester, () async {
          await pinStore.savePinAndVerifyReadback(
            origin: server.origin,
            sha256Fingerprint: _kCertASha256,
          );
          await sessionVault.establishSession(
            serverId: server.origin.originId,
            serverBaseUrl: server.origin.originUrl,
            userId: 1001,
            jwtToken: _buildServerRealisticUuidOnlyJwt(
              tokenUuid: 'uuid-quickadd-p2-01',
            ),
          );
        });
        activeScopeCubit.establishAuthenticatedSession(
          serverId: server.origin.originId,
          userId: 1001,
          username: 'ledger_actor',
          groupId: 10,
          groupRole: GroupRole.actor,
          bookId: 100,
        );

        final FortuneApiClient apiClient = FortuneApiClient(
          origin: server.origin,
          tlsClientFactory: tlsFactory,
          activeSessionVault: sessionVault,
          outboxStore: outboxStore,
          clockTracker: clockTracker,
          scopeReader: activeScopeCubit,
        );
        final DraftKeyringStore keyringStore =
            DraftKeyringStore(secureVault: vault);
        final EncryptedDraftAndPendingStore encryptedStore =
            EncryptedDraftAndPendingStore(
          preferencesDriver: prefsDriver,
          keyringStore: keyringStore,
        );
        final ReceiptOwnerCubit receiptOwnerCubit = ReceiptOwnerCubit();
        final BillStreamCoordinationCubit coordinationCubit =
            BillStreamCoordinationCubit();

        final QuickAddCubit quickAddCubit = await _runRealAsync(
          tester,
          () async {
            final QuickAddCubit cubit = QuickAddCubit(
              apiService:
                  QuickAddApiService(apiClientProvider: () => apiClient),
              activeScopeCubit: activeScopeCubit,
              dictionariesLookupPort:
                  DictionariesApiService(apiClientProvider: () => apiClient),
              accountsLookupPort:
                  AccountsApiService(apiClientProvider: () => apiClient),
              fxRateLookupPort:
                  CurrenciesApiService(apiClientProvider: () => apiClient),
              scopeGovernanceLookupPort:
                  GroupsBooksApiService(apiClientProvider: () => apiClient),
              preferencesDriver: prefsDriver,
              secureVault: vault,
              encryptedStore: encryptedStore,
              receiptOwnerCubit: receiptOwnerCubit,
              coordinationCubit: coordinationCubit,
              utcNowProvider: () => server.serverUtcClock,
              localWallClockUtcProvider: () => server.serverUtcClock,
              clockTrackerProvider: () => clockTracker,
              nodeBaselineProvider: () =>
                  const ServerNodeBaselineInfo.modernFreeze(),
            );
            await cubit.refreshBookAndGroupMetadata();
            await cubit.reloadEncryptedDraftsAndPendingState();
            return cubit;
          },
        );

        addTearDown(() async {
          await _runRealVoid(tester, () async {
            await quickAddCubit.close();
            await coordinationCubit.close();
            await receiptOwnerCubit.close();
            await activeScopeCubit.close();
            await sessionVault.dispose();
            apiClient.close(force: true);
          });
        });

        await _runRealVoid(tester, quickAddCubit.enterCleanCreate);
        quickAddCubit
          ..selectPrimaryCategory(11, categoryName: '餐饮美食')
          ..onUserEditedMainExpression('128.80')
          ..setCustomTitle('红队保锁防双记测试单');
        await _runRealVoid(
          tester,
          () => quickAddCubit.selectPrimaryAccount(101),
        );

        // 1) 首次提交遭遇业务码 106 (FortuneBusinessException(bizCode: 106)) -> 必须生成并保留原 requestId 未决锁！
        server.billAddResponse = (200, '{"code":106,"msg":"未授权，请先登录"}');
        final QuickAddCommitOutcome? firstRes = await _runRealNullable(
          tester,
          quickAddCubit.submit,
        );
        expect(firstRes, isNull);
        expect(quickAddCubit.state.activePendingSubmission, isNotNull);
        expect(
          quickAddCubit.state.pendingRecoveryStage,
          equals(PendingRecoveryStage.replayDeferredRetry),
        );
        final String originalRequestId =
            quickAddCubit.state.activePendingSubmission!.requestId;
        expect(originalRequestId.length, greaterThanOrEqualTo(32));
        expect(server.capturedRequestIds.last, equals(originalRequestId));

        Future<void> assertPendingLockIntact() async {
          final PendingSubmissionRecord? persisted = await _runRealNullable(
            tester,
            () => encryptedStore.readPendingSubmission(
              serverId: server.origin.originId,
              userId: 1001,
              groupId: 10,
              bookId: 100,
            ),
          );
          expect(persisted, isNotNull);
          expect(persisted!.requestId, equals(originalRequestId));
          expect(quickAddCubit.state.activePendingSubmission, isNotNull);
          expect(
            quickAddCubit.state.activePendingSubmission!.requestId,
            equals(originalRequestId),
          );
          expect(receiptOwnerCubit.state.hasActiveReceipt, isFalse);
        }

        await assertPendingLockIntact();

        // 2) 重放遭遇反向代理非标 HTTP 401 {"error":"unauthorized"} -> 100% 保留未决锁与原 requestId！
        monotonicMs += 10 * 1000;
        server.serverUtcClock =
            server.serverUtcClock.add(const Duration(seconds: 10));
        server.billAddResponse = (401, '{"error":"unauthorized"}');
        final PendingRecoveryStage stage401 = await _runRealAsync(
          tester,
          quickAddCubit.attemptPendingSubmissionRecovery,
        );
        expect(stage401, equals(PendingRecoveryStage.replayDeferredRetry));
        expect(server.capturedRequestIds.last, equals(originalRequestId));
        await assertPendingLockIntact();

        // 3) 重放遭遇反向代理/WAF 非标 HTTP 403 {"msg":"forbidden"} -> 100% 保留未决锁与原 requestId！
        monotonicMs += 10 * 1000;
        server.serverUtcClock =
            server.serverUtcClock.add(const Duration(seconds: 10));
        server.billAddResponse = (403, '{"msg":"forbidden"}');
        final PendingRecoveryStage stage403 = await _runRealAsync(
          tester,
          quickAddCubit.attemptPendingSubmissionRecovery,
        );
        expect(stage403, equals(PendingRecoveryStage.replayDeferredRetry));
        expect(server.capturedRequestIds.last, equals(originalRequestId));
        await assertPendingLockIntact();

        // 4) 重新认证恢复后，以完全相同的原 requestId 幂等重放成功入账并安全清锁
        monotonicMs += 10 * 1000;
        server.serverUtcClock =
            server.serverUtcClock.add(const Duration(seconds: 10));
        server.billAddResponse = (200, '{"code":0,"msg":"OK","data":9888}');
        final PendingRecoveryStage stageRecovered = await _runRealAsync(
          tester,
          quickAddCubit.attemptPendingSubmissionRecovery,
        );
        expect(stageRecovered, equals(PendingRecoveryStage.lockClearedDone));
        expect(server.capturedRequestIds.last, equals(originalRequestId));
        expect(quickAddCubit.state.activePendingSubmission, isNull);
        expect(receiptOwnerCubit.state.billId, equals(9888));
      },
    );
  });
}

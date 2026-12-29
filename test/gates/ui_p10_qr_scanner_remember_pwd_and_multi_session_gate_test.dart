import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/bootstrap/app_bootstrap_coordinator.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/platform/platform_port_registry.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/auth_onboarding/auth_onboarding.dart';

const String _kP10CertSha256 =
    '3083b59434de529af7d3cb746f3725762d7544064f4c26da147ac7580b0e24fe';

const String _kP10RotatedCertSha256 =
    'a1b2c3d4e5f60718293a4b5c6d7e8f90112233445566778899aabbccddeeff00';

const String _kP10CertPem = '''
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

const String _kP10CertKeyPem = '''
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

const String _kP10RsaPublicKeyBase64 =
    'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAriZVDS9i/C2bz84EWFoA'
    'Ksda6K4fC30nsYrMKYPoQveyiLq3y7kRvFqyqXir8H7mvXqjK5m5knek/ikP3SnE'
    'sqlxrTLvT//h1raUjzNyGlxkYH4EZOEwfvzh/Y9LPWkdaMnlDhVKoHRPi1mzZzIy'
    'Lg80dPNSoC/aws/EtzHojefUoVBDzA+58n3z4K7rH2R2uLalVNfEIG+hD59ehJP1'
    'VZFBKzHXEJ/rQCMqEYZ8AS+2hPboph74quMJP7NcASec3RnGvJWzOutCSeINfkCQ'
    'C1588C4GEVIA/ASMflEcgz53slo5yGvJ0gpZwGQQSSEl9nLGAm+lhpKsPkD6Cmao'
    'yQIDAQAB';

Widget _buildShellApp(AppBootstrapResult boot) {
  return FortuneApp(
    activeScopeCubit: boot.activeScopeCubit,
    amountMaskCubit: boot.amountMaskCubit,
    modalHostCubit: boot.modalHostCubit,
    appLockController: boot.appLockController,
    authOnboardingCubit: boot.authOnboardingCubit,
    appPreferencesCubit: boot.appPreferencesCubit,
    toastController: boot.toastController,
    multiSessionVaultStore: boot.multiSessionVaultStore,
    routeUnauthenticatedToOnboarding: true,
  );
}

Future<AppBootstrapResult> _bootstrapReal(
  WidgetTester tester,
  AppBootstrapCoordinator coordinator,
) async {
  final AppBootstrapResult? result =
      await tester.runAsync<AppBootstrapResult>(coordinator.bootstrap);
  if (result == null) {
    throw StateError('tester.runAsync returned null during bootstrap');
  }
  return result;
}

class _StubFilePickerPort implements FilePickerPort {
  _StubFilePickerPort({this.nextPickedBytes});

  Uint8List? nextPickedBytes;
  int pickCalls = 0;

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
    pickCalls += 1;
    final Uint8List? bytes = nextPickedBytes;
    if (bytes == null) {
      return const <PickedAttachmentDescriptor>[];
    }
    return <PickedAttachmentDescriptor>[
      PickedAttachmentDescriptor(
        fileName: 'pairing_qr.png',
        sizeBytes: bytes.length,
        bytes: bytes,
        mimeType: 'image/png',
      ),
    ];
  }

  @override
  Future<PickedAttachmentDescriptor?> pickImportExcelFile() async => null;
}

class _StubNoOpBiometricPort implements BiometricPort {
  const _StubNoOpBiometricPort();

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

class _StubNoOpScreenProtectionPort implements ScreenProtectionPort {
  _StubNoOpScreenProtectionPort();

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

class _StubNoOpImageSavePort implements ImageSavePort {
  const _StubNoOpImageSavePort();

  @override
  Future<ImageSaveResult> savePngToGallery({
    required Uint8List pngBytes,
    required String suggestedFileName,
  }) async =>
      const ImageSaveResult(outcome: ImageSaveOutcome.saved);
}

class _StubNoOpDocumentExportPort implements DocumentExportPort {
  const _StubNoOpDocumentExportPort();

  @override
  Future<DocumentExportResult> exportOrShareDocument(
    DocumentExportRequest request,
  ) async =>
      const DocumentExportResult(outcome: DocumentExportOutcome.exported);
}

class _MockFortuneTlsStation {
  _MockFortuneTlsStation({
    required this.stationName,
    required this.userId,
    required this.username,
    required this.nickname,
    required this.issuedJwt,
    required this.groupId,
    required this.groupName,
    required this.bookId,
    required this.bookName,
  });

  final String stationName;
  final int userId;
  final String username;
  final String nickname;
  final String issuedJwt;
  final int groupId;
  final String groupName;
  final int bookId;
  final String bookName;

  late HttpServer server;
  int logoutCallCount = 0;
  int deleteProfileCallCount = 0;
  int activeRequests = 0;
  final List<String> logoutAuthHeaders = <String>[];
  final List<Map<String, Object?>> loginPayloads = <Map<String, Object?>>[];

  String get httpsRootUrl => 'https://127.0.0.1:${server.port}';

  String get pairingDeepLink =>
      'fortuneboot-pin://pair?url=${Uri.encodeComponent(httpsRootUrl)}&fp=$_kP10CertSha256';

  Future<void> start() async {
    final SecurityContext ctx = SecurityContext()
      ..useCertificateChainBytes(utf8.encode(_kP10CertPem))
      ..usePrivateKeyBytes(utf8.encode(_kP10CertKeyPem));
    server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      ctx,
    );
    server.listen(_handleRequest);
  }

  Future<void> _handleRequest(HttpRequest req) async {
    activeRequests += 1;
    try {
      await _handleRequestInner(req);
    } finally {
      activeRequests -= 1;
    }
  }

  Future<void> _handleRequestInner(HttpRequest req) async {
    final String path = req.uri.path;
    final String bodyText = await utf8.decoder.bind(req).join();
    req.response.persistentConnection = false;
    req.response.headers.set('Date', HttpDate.format(DateTime.now().toUtc()));

    void writeJson(Object? data, {int code = 0, String msg = 'OK'}) {
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode(<String, Object?>{
            'code': code,
            'msg': msg,
            'data': data,
          }),
        );
    }

    if (path == '/getApiVersion' || path == '/getConfig') {
      // 模拟根路径返回 Nginx SPA HTML，验证客户端自动回退探测 `/prod-api`！
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.html
        ..write(
          '<!DOCTYPE html><html><head></head><body>FortuneBoot Web</body></html>',
        );
    } else if (path == '/prod-api/getApiVersion') {
      writeJson('1.9.1');
    } else if (path == '/prod-api/getConfig') {
      writeJson(<String, Object?>{
        'isCaptchaOn': false,
        'registerEnabled': true,
        'passwordRsaTransportSupported': true,
        'serverTimezone': 'Asia/Shanghai',
      });
    } else if (path == '/prod-api/getIcp') {
      writeJson('');
    } else if (path == '/prod-api/getRsaPublicKey') {
      writeJson(_kP10RsaPublicKeyBase64);
    } else if (path == '/prod-api/login') {
      final Map<String, Object?> decoded = bodyText.trim().isEmpty
          ? const <String, Object?>{}
          : (jsonDecode(bodyText) as Map<String, dynamic>)
              .cast<String, Object?>();
      loginPayloads.add(decoded);
      final String reqUser = decoded['username']?.toString() ?? username;
      writeJson(<String, Object?>{
        'token': issuedJwt,
        'currentUser': <String, Object?>{
          'roleKey': 'common',
          'permissions': <String>['fortune:bill:list', 'fortune:group:list'],
          'userInfo': <String, Object?>{
            'userId': userId,
            'username': reqUser,
            'nickname': nickname,
            'roleId': 2,
            'roleName': '普通角色',
          },
        },
      });
    } else if (path == '/prod-api/logout') {
      logoutCallCount += 1;
      logoutAuthHeaders.add(
        req.headers.value(HttpHeaders.authorizationHeader) ?? '',
      );
      writeJson(true);
    } else if (path == '/prod-api/system/user/profile' &&
        req.method == 'DELETE') {
      deleteProfileCallCount += 1;
      writeJson(true);
    } else if (path == '/prod-api/fortune/group/getDefaultGroupId') {
      writeJson(groupId);
    } else if (path == '/prod-api/fortune/group/getEnableList') {
      writeJson(<Map<String, Object?>>[
        <String, Object?>{
          'groupId': groupId,
          'groupName': groupName,
          'defaultCurrency': 'CNY',
          'defaultBookId': bookId,
          'defaultBookName': bookName,
          'roleType': 1,
          'enable': true,
        },
      ]);
    } else if (path == '/prod-api/fortune/book/base/$groupId/getEnableList' ||
        path.endsWith('/getEnableList')) {
      writeJson(<Map<String, Object?>>[]);
    } else if (path.endsWith('/order/v2/summary')) {
      writeJson(<String, Object?>{
        'currencyCode': 'CNY',
        'openReimbursementCount': 0,
        'openLendingCount': 0,
        'openBorrowingCount': 0,
        'reviewRequiredCount': 0,
        'pendingReimbursementAmount': '0.00',
        'pendingLendingPrincipal': '0.00',
        'pendingBorrowingPrincipal': '0.00',
      });
    } else if (path.contains('/getPage') || path.endsWith('/page')) {
      writeJson(<String, Object?>{
        'rows': const <Object?>[],
        'total': 0,
      });
    } else {
      writeJson(const <String, Object?>{});
    }
    await req.response.close();
  }

  Future<void> close() async {
    await server.close(force: true);
  }
}

PlatformPortRegistry _createInMemoryTestPorts({
  required InMemorySecureVault secureVault,
  required InMemoryLegacyPreferencesDriver prefsDriver,
  _StubFilePickerPort? filePicker,
  QrScannerPort qrScanner = const MethodChannelQrScannerAdapter(),
}) {
  return PlatformPortRegistry(
    secureVault: secureVault,
    biometric: const _StubNoOpBiometricPort(),
    screenProtection: _StubNoOpScreenProtectionPort(),
    filePicker: filePicker ?? _StubFilePickerPort(),
    imageSave: const _StubNoOpImageSavePort(),
    documentExport: const _StubNoOpDocumentExportPort(),
    ohosSnapshotBridge: OhosDesktopSnapshotBridge(isOhosPlatformOverride: false),
    legacyPreferencesDriver: prefsDriver,
    legacyVerifierDriver: InMemoryLegacyVerifierDriver(),
    qrScanner: qrScanner,
  );
}

void main() {
  final Directory repoRoot = Directory.current;

  // HttpOverrides restored per test so real loopback TLS sockets work under TestWidgetsFlutterBinding.

  group('UI-P10 (1) 零 Pub 依赖三端原生内置相机扫码 + 相册识码钉扎门禁', () {
    test(
      '① pubspec 零第三方扫码依赖且 Android (Camera2+ZXing)、iOS (AVFoundation+PHPicker+CIDetector)、HarmonyOS (ScanKit) 原生宿主完整闭合',
      () {
        final String pubspecYaml =
            File('${repoRoot.path}/pubspec.yaml').readAsStringSync();
        for (final String forbiddenPkg in <String>[
          'mobile_scanner',
          'qr_code_scanner',
          'barcode_scan',
          'flutter_barcode_scanner',
          'zxing_widget',
        ]) {
          expect(
            pubspecYaml.contains(forbiddenPkg),
            isFalse,
            reason: '严禁引入第三方扫码插件: $forbiddenPkg',
          );
        }

        // Android 静态契约核验
        final String androidGradle =
            File('${repoRoot.path}/android/app/build.gradle.kts')
                .readAsStringSync();
        expect(
          androidGradle,
          contains('implementation("com.google.zxing:core:3.5.3")'),
        );
        expect(androidGradle.contains('play-services'), isFalse);
        expect(androidGradle.contains('mlkit'), isFalse);

        final String androidManifest = File(
          '${repoRoot.path}/android/app/src/main/AndroidManifest.xml',
        ).readAsStringSync();
        expect(androidManifest, contains('android.permission.CAMERA'));
        expect(androidManifest, contains('android.hardware.camera'));
        expect(androidManifest, contains('android:required="false"'));
        expect(androidManifest, contains('.QrScannerActivity'));
        expect(androidManifest.contains('READ_EXTERNAL_STORAGE'), isFalse);
        expect(androidManifest.contains('READ_MEDIA_IMAGES'), isFalse);

        final String mainActivityKt = File(
          '${repoRoot.path}/android/app/src/main/kotlin/com/fortuneboot/intelligent/MainActivity.kt',
        ).readAsStringSync();
        final String scannerActivityKt = File(
          '${repoRoot.path}/android/app/src/main/kotlin/com/fortuneboot/intelligent/QrScannerActivity.kt',
        ).readAsStringSync();
        expect(mainActivityKt, contains('com.fortuneboot/qr_scanner'));
        expect(mainActivityKt, contains('scanQrFromCamera'));
        expect(mainActivityKt, contains('decodeQrFromImageBytes'));
        expect(scannerActivityKt, contains('PlanarYUVLuminanceSource'));
        expect(scannerActivityKt, contains('RGBLuminanceSource'));
        expect(scannerActivityKt, contains('FLASH_MODE_TORCH'));

        // iOS 静态契约核验
        final String iosInfoPlist =
            File('${repoRoot.path}/ios/Runner/Info.plist').readAsStringSync();
        expect(iosInfoPlist, contains('NSCameraUsageDescription'));
        expect(iosInfoPlist, contains('配对二维码'));

        final String iosScannerSwift =
            File('${repoRoot.path}/ios/Runner/QrScannerViewController.swift')
                .readAsStringSync();
        final String iosAppDelegate =
            File('${repoRoot.path}/ios/Runner/AppDelegate.swift')
                .readAsStringSync();
        final String iosPbxproj = File(
          '${repoRoot.path}/ios/Runner.xcodeproj/project.pbxproj',
        ).readAsStringSync();
        expect(iosScannerSwift, contains('com.fortuneboot/qr_scanner'));
        expect(iosScannerSwift, contains('AVCaptureMetadataOutput'));
        expect(iosScannerSwift, contains('PHPickerViewController'));
        expect(iosScannerSwift, contains('CIDetectorTypeQRCode'));
        expect(iosAppDelegate, contains('FortuneQrScannerPlugin.register'));
        expect(
          iosPbxproj,
          contains('/* QrScannerViewController.swift in Sources */'),
        );

        // HarmonyOS 静态契约核验
        final String ohosQrEts = File(
          '${repoRoot.path}/ohos/entry/src/main/ets/qr/QrScannerChannel.ets',
        ).readAsStringSync();
        final String ohosEntryAbility = File(
          '${repoRoot.path}/ohos/entry/src/main/ets/entryability/EntryAbility.ets',
        ).readAsStringSync();
        final String ohosModuleJson = File(
          '${repoRoot.path}/ohos/entry/src/main/module.json5',
        ).readAsStringSync();
        expect(ohosQrEts, contains('com.fortuneboot/qr_scanner'));
        expect(ohosQrEts, contains('@kit.ScanKit'));
        expect(ohosQrEts, contains('startScanForResult'));
        expect(ohosEntryAbility, contains('QrScannerChannel.register'));
        expect(ohosModuleJson, contains('"2in1"'));
      },
    );

    testWidgets(
      '② 入口 A & 入口 B 端到端实测：连接页双扫码入口一键预钉扎 + /prod-api 探测直达登录页；首次连接安全确认弹窗 [扫码核验安全指纹] 拦截跨服串绑并自动信任同服配对码',
      (WidgetTester tester) async {
        final HttpOverrides? savedHttpOverrides = HttpOverrides.current;
        HttpOverrides.global = null;
        addTearDown(() {
          HttpOverrides.global = savedHttpOverrides;
        });
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(430, 932);
        await tester.binding.setSurfaceSize(const Size(430, 932));
        addTearDown(() async {
          await tester.binding.setSurfaceSize(null);
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _MockFortuneTlsStation stationA = _MockFortuneTlsStation(
          stationName: 'PrivateHomeA',
          userId: 101,
          username: 'homeUser',
          nickname: '家庭主理人',
          issuedJwt: 'jwt_home_station_a_101',
          groupId: 11,
          groupName: '家庭财务组',
          bookId: 21,
          bookName: '家庭日常账本',
        );
        await tester.runAsync(() => stationA.start());
        addTearDown(() => stationA.close());

        Object? nextChannelReply = <String, Object?>{'cancelled': true};
        int scanCameraInvocations = 0;
        int decodeImageInvocations = 0;

        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(
            const MethodChannel(kQrScannerChannelName),
            null,
          );
        });
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
          const MethodChannel(kQrScannerChannelName),
          (MethodCall call) async {
            if (call.method == 'scanQrFromCamera') {
              scanCameraInvocations += 1;
              if (nextChannelReply is PlatformException) {
                throw nextChannelReply;
              }
              return nextChannelReply;
            }
            if (call.method == 'decodeQrFromImageBytes') {
              decodeImageInvocations += 1;
              return <String, Object?>{'rawValue': stationA.pairingDeepLink};
            }
            return null;
          },
        );

        // ── 场景 2A：连接页首屏双扫码按钮 -> 取消零报错 -> 桌面/无摄像头回退相册选图一键预钉扎直达登录页 ──
        final InMemorySecureVault vaultA = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver prefsA =
            InMemoryLegacyPreferencesDriver();
        final _StubFilePickerPort pickerA = _StubFilePickerPort(
          nextPickedBytes: Uint8List.fromList(<int>[137, 80, 78, 71, 1, 2, 3]),
        );
        final AppBootstrapResult bootA = await _bootstrapReal(
          tester,
          AppBootstrapCoordinator(
            ports: _createInMemoryTestPorts(
              secureVault: vaultA,
              prefsDriver: prefsA,
              filePicker: pickerA,
            ),
            dnsLookup: (_) async => <InternetAddress>[
              InternetAddress.loopbackIPv4,
            ],
            autoHydrateScopeOnSession: false,
          ),
        );
        addTearDown(() => bootA.dispose());

        await tester.pumpWidget(_buildShellApp(bootA));
        await tester.pump();

        expect(
          find.byKey(const ValueKey<String>('auth_endpoint_qr_scan_icon_btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('auth_qr_pair_server_btn')),
          findsOneWidget,
        );
        expect(find.text('扫码一键配对服务器'), findsOneWidget);

        // 校验触控热区 >= 44x44pt (Apple HIG 红线)
        final Size iconBtnSize = tester.getSize(
          find.byKey(const ValueKey<String>('auth_endpoint_qr_scan_icon_btn')),
        );
        expect(iconBtnSize.width, greaterThanOrEqualTo(44.0));
        expect(iconBtnSize.height, greaterThanOrEqualTo(44.0));

        // 1) 用户打开扫码后点击关闭取消：静默无报错
        await tester.tap(
          find.byKey(const ValueKey<String>('auth_endpoint_qr_scan_icon_btn')),
        );
        await tester.pump();
        expect(scanCameraInvocations, equals(1));
        expect(bootA.authOnboardingCubit.state.errorMessage, isNull);
        expect(
          bootA.authOnboardingCubit.state.viewStep,
          equals(AuthOnboardingViewStep.serverConnection),
        );

        // 2) 模拟桌面/无摄像头环境返回 UNSUPPORTED -> 自动回退调用 FilePickerPort + decodeQrFromImageBytes 一步配对直达登录页！
        nextChannelReply = PlatformException(
          code: 'UNSUPPORTED',
          message: 'Desktop has no camera',
        );
        await tester.runAsync(
          () => bootA.authOnboardingCubit.scanAndPairServerFromQr(),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(pickerA.pickCalls, equals(1));
        expect(decodeImageInvocations, equals(1));
        expect(
          bootA.authOnboardingCubit.state.viewStep,
          equals(AuthOnboardingViewStep.login),
        );
        expect(
          bootA.authOnboardingCubit.state.connectedOrigin?.apiPrefix,
          equals('/prod-api'),
        );
        expect(
          bootA.authOnboardingCubit.state.pinnedSha256Fingerprint,
          equals(_kP10CertSha256),
        );

        // ── 场景 2B：先手输自签 HTTPS 地址弹出「首次连接安全确认」框 -> 点击 [扫码核验安全指纹] 拦截跨服串绑并授信同服码 ──
        final InMemorySecureVault vaultB = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver prefsB =
            InMemoryLegacyPreferencesDriver();
        final AppBootstrapResult bootB = await _bootstrapReal(
          tester,
          AppBootstrapCoordinator(
            ports: _createInMemoryTestPorts(
              secureVault: vaultB,
              prefsDriver: prefsB,
            ),
            dnsLookup: (_) async => <InternetAddress>[
              InternetAddress.loopbackIPv4,
            ],
            autoHydrateScopeOnSession: false,
          ),
        );
        addTearDown(() => bootB.dispose());

        await tester.pumpWidget(_buildShellApp(bootB));
        await tester.pump();

        await tester.enterText(
          find.byKey(const ValueKey<String>('auth_endpoint_url_field')),
          stationA.httpsRootUrl,
        );
        await tester.pump();
        await tester.runAsync(
          () => bootB.authOnboardingCubit.connectAndProbeServer(
            overrideUrl: stationA.httpsRootUrl,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // 确认「首次连接安全确认」弹窗已打开且 [扫码核验安全指纹] 位于 [粘贴服务器安全指纹] 正上方
        final Finder scanPinBtn =
            find.byKey(const ValueKey<String>('handshake_scan_qr_pin_btn'));
        final Finder pastePinBtn = find.byKey(
          const ValueKey<String>('handshake_paste_clipboard_pin_btn'),
        );
        expect(scanPinBtn, findsOneWidget);
        expect(pastePinBtn, findsOneWidget);
        expect(find.text('扫码核验安全指纹'), findsOneWidget);
        expect(
          tester.getTopLeft(scanPinBtn).dy,
          lessThan(tester.getTopLeft(pastePinBtn).dy),
        );

        // 负向防串绑断言：扫入另一台不同主机/端口的配对二维码，100% 拦截且不写入钉扎库
        nextChannelReply = <String, Object?>{
          'rawValue':
              'fortuneboot-pin://pair?url=${Uri.encodeComponent("https://spoof-other.example.com:9443")}&fp=$_kP10CertSha256',
        };
        await tester.tap(scanPinBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          find.byKey(const ValueKey<String>('handshake_pin_error_banner')),
          findsOneWidget,
        );
        expect(find.textContaining('已拦截跨服串绑'), findsOneWidget);
        expect(
          bootB.authOnboardingCubit.state.viewStep,
          equals(AuthOnboardingViewStep.serverConnection),
        );

        // 正向同服配对码扫码：自动校验 64-hex 指纹、落盘信任、关闭弹窗并完成 /prod-api 探测直达登录页！
        nextChannelReply = <String, Object?>{
          'rawValue': stationA.pairingDeepLink,
        };
        await tester.runAsync(() async {
          await tester.tap(scanPinBtn);
          await Future<void>.delayed(const Duration(milliseconds: 120));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          bootB.authOnboardingCubit.state.viewStep,
          equals(AuthOnboardingViewStep.login),
        );
        expect(
          bootB.authOnboardingCubit.state.connectedOrigin?.apiPrefix,
          equals('/prod-api'),
        );
        expect(bootB.modalHostCubit.state.isOpen, isFalse);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  });

  group('UI-P10 (2) 按服务器隔离的硬件加密「记住账号与密码」+ 密码显隐小眼睛 + AutofillGroup 门禁', () {
    testWidgets(
      '① 密码显隐小眼睛 (>=44pt)、AutofillGroup、默认开启记住密码、退登重进自动预填、跨服务器严格隔离、关闭开关即时物理抹除 SecureVault 密文且 SharedPreferences/日志零泄漏',
      (WidgetTester tester) async {
        final HttpOverrides? savedHttpOverrides = HttpOverrides.current;
        HttpOverrides.global = null;
        addTearDown(() {
          HttpOverrides.global = savedHttpOverrides;
        });
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(430, 932);
        await tester.binding.setSurfaceSize(const Size(430, 932));
        addTearDown(() async {
          await tester.binding.setSurfaceSize(null);
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        const String secretPasswordA = 'MyUltraVault#Pwd2026!';
        final _MockFortuneTlsStation serverA = _MockFortuneTlsStation(
          stationName: 'ServerA',
          userId: 301,
          username: 'aliceVault',
          nickname: 'Alice',
          issuedJwt: 'jwt_alice_server_a_301',
          groupId: 1,
          groupName: '个人组A',
          bookId: 10,
          bookName: '主账本A',
        );
        final _MockFortuneTlsStation serverB = _MockFortuneTlsStation(
          stationName: 'ServerB',
          userId: 302,
          username: 'bobVault',
          nickname: 'Bob',
          issuedJwt: 'jwt_bob_server_b_302',
          groupId: 2,
          groupName: '个人组B',
          bookId: 20,
          bookName: '主账本B',
        );
        await tester.runAsync(() async {
          await serverA.start();
          await serverB.start();
        });
        addTearDown(() async {
          await serverA.close();
          await serverB.close();
        });

        final InMemorySecureVault secureVault = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver prefs =
            InMemoryLegacyPreferencesDriver();
        final AppBootstrapResult boot = await _bootstrapReal(
          tester,
          AppBootstrapCoordinator(
            ports: _createInMemoryTestPorts(
              secureVault: secureVault,
              prefsDriver: prefs,
            ),
            dnsLookup: (_) async => <InternetAddress>[
              InternetAddress.loopbackIPv4,
            ],
            autoHydrateScopeOnSession: false,
          ),
        );
        addTearDown(() => boot.dispose());

        await tester.pumpWidget(_buildShellApp(boot));
        await tester.pump();

        // 配对连接 Server A 进入登录视图
        await tester.runAsync(
          () => boot.authOnboardingCubit.applyPairingDeepLink(
            serverA.pairingDeepLink,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          boot.authOnboardingCubit.state.viewStep,
          equals(AuthOnboardingViewStep.login),
        );
        expect(find.byType(AutofillGroup), findsOneWidget);
        expect(find.text('记住账号与密码'), findsOneWidget);
        expect(
          boot.authOnboardingCubit.state.rememberLoginCredentials,
          isTrue,
        );

        // 密码显隐小眼睛按钮尺寸 >= 44x44pt 且点击切换 obscureText
        final Finder pwdFieldFinder =
            find.byKey(const ValueKey<String>('auth_login_password_field'));
        final Finder eyeBtnFinder = find.byKey(
          const ValueKey<String>('auth_login_password_visibility_btn'),
        );
        expect(eyeBtnFinder, findsOneWidget);
        final Size eyeSize = tester.getSize(eyeBtnFinder);
        expect(eyeSize.width, greaterThanOrEqualTo(44.0));
        expect(eyeSize.height, greaterThanOrEqualTo(44.0));

        expect(tester.widget<TextField>(pwdFieldFinder).obscureText, isTrue);
        await tester.tap(eyeBtnFinder);
        await tester.pump();
        expect(tester.widget<TextField>(pwdFieldFinder).obscureText, isFalse);
        await tester.tap(eyeBtnFinder);
        await tester.pump();
        expect(tester.widget<TextField>(pwdFieldFinder).obscureText, isTrue);

        // 输入账号与密码并登录 Server A
        await tester.enterText(
          find.byKey(const ValueKey<String>('auth_login_username_field')),
          'aliceVault',
        );
        await tester.enterText(pwdFieldFinder, secretPasswordA);
        await tester.pump();

        await tester.runAsync(() async {
          await boot.authOnboardingCubit.submitRsaLogin(
            username: 'aliceVault',
            plainPassword: secretPasswordA,
          );
          await Future<void>.delayed(const Duration(milliseconds: 60));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));

        expect(
          boot.activeScopeCubit.state.snapshot.hasAuthenticatedSession,
          isTrue,
        );

        // 安全红线核验：密码仅存在于 SecureVault (savedLoginCredentials)，SharedPreferences 与诊断日志 0 泄漏！
        final String prefsDump = jsonEncode(prefs.rawMap);
        expect(prefsDump.contains(secretPasswordA), isFalse);
        expect(prefsDump.contains('jwt_alice_server_a_301'), isFalse);
        final String logsDump = boot.logger.exportSanitizedLines().join('\n');
        expect(logsDump.contains(secretPasswordA), isFalse);

        final SavedLoginCredentialRecord? savedForA =
            await boot.savedLoginCredentialVault.readForServer(
          serverOriginUrl: serverA.httpsRootUrl,
          apiPathPrefix: '/prod-api',
        );
        expect(savedForA, isNotNull);
        expect(savedForA!.username, equals('aliceVault'));
        expect(savedForA.encryptedOrVaultPassword, equals(secretPasswordA));

        // 退出当前账号回到 Server A 登录页 -> 自动从 SecureVault 异步预填账号与密码
        await tester.runAsync(
          () => boot.authOnboardingCubit.performSafeLogout(),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));

        expect(
          boot.authOnboardingCubit.state.viewStep,
          equals(AuthOnboardingViewStep.login),
        );
        expect(
          tester
              .widget<TextField>(
                find.byKey(const ValueKey<String>('auth_login_username_field')),
              )
              .controller!
              .text,
          equals('aliceVault'),
        );
        expect(
          tester.widget<TextField>(pwdFieldFinder).controller!.text,
          equals(secretPasswordA),
        );

        // 跨服务器严格隔离断言：切换到 Server B 登录页时，绝不把 Server A 的密码串填到 Server B！
        await tester.runAsync(
          () => boot.authOnboardingCubit.applyPairingDeepLink(
            serverB.pairingDeepLink,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));

        expect(
          boot.authOnboardingCubit.state.viewStep,
          equals(AuthOnboardingViewStep.login),
        );
        expect(
          tester.widget<TextField>(pwdFieldFinder).controller!.text,
          isEmpty,
        );

        // 切回 Server A 登录页 -> 关闭「记住账号与密码」开关 -> 立即物理擦除 SecureVault 中的已存密码！
        await tester.runAsync(
          () => boot.authOnboardingCubit.connectAndProbeServer(
            overrideUrl: serverA.httpsRootUrl,
            overrideApiPrefix: '/prod-api',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          tester.widget<TextField>(pwdFieldFinder).controller!.text,
          equals(secretPasswordA),
        );

        await tester.runAsync(() async {
          await tester.tap(
            find.byKey(const ValueKey<String>('auth_remember_credentials_switch')),
          );
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          boot.authOnboardingCubit.state.rememberLoginCredentials,
          isFalse,
        );
        final SavedLoginCredentialRecord? wipedForA =
            await boot.savedLoginCredentialVault.readForServer(
          serverOriginUrl: serverA.httpsRootUrl,
          apiPathPrefix: '/prod-api',
        );
        expect(wipedForA, isNull);
        final String? rawCredNamespace = await secureVault.read(
          namespace: VaultNamespace.savedLoginCredentials,
          key: SavedLoginCredentialVault.storageKey,
        );
        expect(
          (rawCredNamespace ?? '').contains(secretPasswordA),
          isFalse,
          reason: '关闭记住密码开关后 SecureVault 必须立即物理清零该站密码，零密文残留',
        );
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  });

  group('UI-P10 (3) 多服务器 / 多账号「保留登录态秒级快切」中心与 G-M1-04 / G-M5-04 安全联动门禁', () {
    testWidgets(
      '① Demo 站登录 -> [+ 登录其他服务器或新账号] 零 /logout 接入私有站 + [‹ 返回当前账本] 无损折返 -> 设置中心顶部账号卡角标 2 与抽屉 <0.2s 免密秒切 + 锁屏防绕锁 + 显式移除/退出销毁单站 Token',
      (WidgetTester tester) async {
        final HttpOverrides? savedHttpOverrides = HttpOverrides.current;
        HttpOverrides.global = null;
        addTearDown(() {
          HttpOverrides.global = savedHttpOverrides;
        });
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(430, 932);
        await tester.binding.setSurfaceSize(const Size(430, 932));
        addTearDown(() async {
          await tester.binding.setSurfaceSize(null);
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _MockFortuneTlsStation demoStation = _MockFortuneTlsStation(
          stationName: 'OfficialDemo',
          userId: 101,
          username: 'demoUser',
          nickname: 'demoUser',
          issuedJwt: 'jwt_demo_station_token_101',
          groupId: 10,
          groupName: '官方演示分组',
          bookId: 100,
          bookName: '演示体验账本',
        );
        final _MockFortuneTlsStation prodStation = _MockFortuneTlsStation(
          stationName: 'PrivateProd',
          userId: 202,
          username: 'prodAdmin',
          nickname: 'prodAdmin',
          issuedJwt: 'jwt_prod_station_token_202',
          groupId: 20,
          groupName: '家庭私有分组',
          bookId: 200,
          bookName: '家庭核心生产账本',
        );
        await tester.runAsync(() async {
          await demoStation.start();
          await prodStation.start();
        });
        addTearDown(() async {
          await demoStation.close();
          await prodStation.close();
        });

        final InMemorySecureVault secureVault = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver prefs =
            InMemoryLegacyPreferencesDriver();
        final AppBootstrapResult boot = await _bootstrapReal(
          tester,
          AppBootstrapCoordinator(
            ports: _createInMemoryTestPorts(
              secureVault: secureVault,
              prefsDriver: prefs,
            ),
            dnsLookup: (_) async => <InternetAddress>[
              InternetAddress.loopbackIPv4,
            ],
            autoHydrateScopeOnSession: false,
          ),
        );
        addTearDown(() => boot.dispose());

        await tester.pumpWidget(_buildShellApp(boot));
        await tester.pump();

        // 1. 先配对并登录站点 A（demoStation: demoUser）
        await tester.runAsync(() async {
          await boot.authOnboardingCubit.applyPairingDeepLink(
            demoStation.pairingDeepLink,
          );
          await boot.authOnboardingCubit.submitRsaLogin(
            username: 'demoUser',
            plainPassword: 'DemoPwd#123456',
          );
          await Future<void>.delayed(const Duration(milliseconds: 80));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          boot.activeScopeCubit.state.snapshot.hasAuthenticatedSession,
          isTrue,
        );
        expect(boot.activeScopeCubit.state.username, equals('demoUser'));
        expect(
          boot.activeScopeCubit.state.activeBookName,
          equals('演示体验账本'),
        );
        expect(boot.multiSessionVaultStore.cachedSessions, hasLength(1));

        // 2. 打开设置中心 -> 点击顶部账号卡 -> 点击 [+ 登录其他服务器或新账号] -> 验证 0 次 /logout 且支持 [‹ 返回当前账本] 无损返回！
        await tester.tap(
          find.byKey(const ValueKey<String>('hig_header_avatar_settings_btn')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));

        expect(
          find.byKey(const ValueKey<String>('settings_hub_account_switcher_btn')),
          findsOneWidget,
        );
        expect(find.text('切换账号 / 服务器'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('settings_hub_account_switcher_btn')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));

        expect(find.text('切换账号与服务器'), findsOneWidget);
        expect(find.text('✓ 当前使用'), findsOneWidget);
        expect(find.text('+ 登录其他服务器或新账号'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('multi_session_add_account_btn')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));

        // 此时进入了「连接好记服务器」引导页，但 Demo 站会话绝未被退出（0 /logout）！
        expect(demoStation.logoutCallCount, equals(0));
        expect(
          boot.activeScopeCubit.state.snapshot.hasAuthenticatedSession,
          isTrue,
        );
        final Finder returnBtn = find.byKey(
          const ValueKey<String>('auth_return_to_active_book_btn'),
        );
        expect(returnBtn, findsOneWidget);
        expect(find.text('返回当前账本'), findsOneWidget);

        // 点击左上角「返回当前账本」：瞬间无损回到原账本主舞台！
        await tester.tap(returnBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        expect(
          find.byKey(const ValueKey<String>('hig_header_avatar_settings_btn')),
          findsOneWidget,
        );
        expect(boot.activeScopeCubit.state.username, equals('demoUser'));

        // 3. 再次进入「+ 登录其他服务器或新账号」，配对并登录站点 B（prodStation: prodAdmin）
        await tester.runAsync(
          () => boot.authOnboardingCubit.beginAddAdditionalAccountFlow(),
        );
        await tester.pump();
        await tester.runAsync(() async {
          await boot.authOnboardingCubit.applyPairingDeepLink(
            prodStation.pairingDeepLink,
          );
          await boot.authOnboardingCubit.submitRsaLogin(
            username: 'prodAdmin',
            plainPassword: 'ProdPwd#654321',
          );
          await Future<void>.delayed(const Duration(milliseconds: 80));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // 铁律断言：切换/新增登录站点 B 全程对站点 A 发送 0 次 /logout！两站 JWT 均仅存于 SecureVault！
        expect(demoStation.logoutCallCount, equals(0));
        expect(prodStation.logoutCallCount, equals(0));
        expect(boot.multiSessionVaultStore.cachedSessions, hasLength(2));
        expect(boot.activeScopeCubit.state.username, equals('prodAdmin'));
        expect(
          boot.activeScopeCubit.state.activeBookName,
          equals('家庭核心生产账本'),
        );
        expect(
          boot.appLockController.state.lockedUsername,
          equals('prodAdmin'),
        );

        final String prefsDump = jsonEncode(prefs.rawMap);
        expect(prefsDump.contains('jwt_demo_station_token_101'), isFalse);
        expect(prefsDump.contains('jwt_prod_station_token_202'), isFalse);

        // 4. 在站点 B 打开设置中心：验证顶部账号卡显示当前域名端口、角标 `2` -> 打开切换抽屉看到 `demoUser · 127.0.0.1:<port>` -> <0.2s 无感秒切！
        await tester.tap(
          find.byKey(const ValueKey<String>('hig_header_avatar_settings_btn')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));

        expect(
          find.byKey(const ValueKey<String>('settings_hub_session_count_badge')),
          findsOneWidget,
        );
        expect(
          find.text('127.0.0.1:${prodStation.server.port}'),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('settings_hub_account_switcher_btn')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));

        final String demoExpectedLabel =
            'demoUser · 127.0.0.1:${demoStation.server.port}';
        expect(find.text(demoExpectedLabel), findsOneWidget);

        final MultiSessionEntry demoEntry = boot
            .multiSessionVaultStore
            .cachedSessions
            .firstWhere((MultiSessionEntry e) => e.username == 'demoUser');
        final MultiSessionEntry prodEntry = boot
            .multiSessionVaultStore
            .cachedSessions
            .firstWhere((MultiSessionEntry e) => e.username == 'prodAdmin');

        final Stopwatch switchWatch = Stopwatch();
        await tester.runAsync(() async {
          switchWatch.start();
          await tester.tap(
            find.byKey(ValueKey<String>('multi_session_row_${demoEntry.profileId}')),
          );
          while (boot.activeScopeCubit.state.username != 'demoUser' &&
              switchWatch.elapsedMilliseconds < 500) {
            await Future<void>.delayed(const Duration(milliseconds: 2));
          }
          switchWatch.stop();
          await Future<void>.delayed(const Duration(milliseconds: 250));
          for (int i = 0;
              i < 40 &&
                  (demoStation.activeRequests > 0 ||
                      prodStation.activeRequests > 0);
              i++) {
            await Future<void>.delayed(const Duration(milliseconds: 25));
          }
        });
        await tester.pump();

        expect(
          switchWatch.elapsedMilliseconds,
          lessThan(200),
          reason: '多会话本地安全金库秒切耗时必须 < 200ms',
        );
        expect(prodStation.logoutCallCount, equals(0));
        expect(
          boot.activeSessionVault.currentRecord.jwtToken,
          equals('jwt_demo_station_token_101'),
        );
        expect(boot.activeScopeCubit.state.username, equals('demoUser'));
        expect(
          boot.activeScopeCubit.state.activeBookName,
          equals('演示体验账本'),
        );
        expect(
          boot.appLockController.state.lockedUsername,
          equals('demoUser'),
        );
        expect(
          boot.appLockController.state.lockedUserId,
          equals(101),
        );

        // 5. RedTeam-R1 锁屏防绕锁门禁：锁屏状态下尝试调用 switchActiveSession 必须拒绝且保持锁屏！
        await tester.runAsync(() async {
          await boot.appLockController.configurePinFromSettings(
            newPin: '246810',
            confirmPin: '246810',
          );
        });
        boot.appLockController.lockImmediately();
        await tester.pump();
        expect(boot.appLockController.state.isLocked, isTrue);
        final bool? blockedWhileLocked = await tester.runAsync(
          () => boot.authOnboardingCubit.switchActiveSession(prodEntry),
        );
        expect(blockedWhileLocked, isFalse);
        expect(boot.appLockController.state.isLocked, isTrue);
        expect(boot.activeScopeCubit.state.username, equals('demoUser'));

        // 输入正确 PIN 解锁
        await tester.runAsync(() async {
          for (final String d in '246810'.split('')) {
            await boot.appLockController.appendPinDigit(d);
          }
          if (boot.appLockController.state.isLocked) {
            await boot.appLockController.submitPinExplicitly();
          }
        });
        await tester.pump();
        expect(boot.appLockController.state.isLocked, isFalse);

        // 6. 在切换抽屉中点击非当前会话（prodEntry）右侧移除按钮 -> 触发 prodStation POST /logout 并从多会话仓移除
        await tester.tap(
          find.byKey(const ValueKey<String>('hig_header_avatar_settings_btn')),
        );
        await tester.pump();
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_hub_account_switcher_btn')),
        );
        await tester.pump();

        await tester.runAsync(() async {
          await tester.tap(
            find.byKey(
              ValueKey<String>('multi_session_remove_btn_${prodEntry.profileId}'),
            ),
          );
          for (int i = 0; i < 60 && prodStation.logoutCallCount < 1; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 25));
          }
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump();

        expect(prodStation.logoutCallCount, equals(1));
        expect(boot.multiSessionVaultStore.cachedSessions, hasLength(1));
        expect(
          boot.multiSessionVaultStore.cachedSessions.single.username,
          equals('demoUser'),
        );

        // 7. 显式退出当前活跃会话（demoUser）：触发 demoStation POST /logout 并清空该站多会话 JWT！
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 150));
          for (int i = 0;
              i < 40 &&
                  (demoStation.activeRequests > 0 ||
                      prodStation.activeRequests > 0);
              i++) {
            await Future<void>.delayed(const Duration(milliseconds: 25));
          }
          await boot.authOnboardingCubit.performSafeLogout();
          await Future<void>.delayed(const Duration(milliseconds: 120));
        });
        await tester.pump();

        expect(demoStation.logoutCallCount, equals(1));
        expect(boot.multiSessionVaultStore.cachedSessions, isEmpty);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    test(
      '② G-M5-04 自助注销账号与 G-M1-04 自签证书轮换联动：彻底擦除目标作用域多会话仓与记住密码仓密文且另一站点会话 100% 隔离完好',
      () async {
        final HttpOverrides? savedHttpOverrides = HttpOverrides.current;
        HttpOverrides.global = null;
        addTearDown(() {
          HttpOverrides.global = savedHttpOverrides;
        });
        final _MockFortuneTlsStation station1 = _MockFortuneTlsStation(
          stationName: 'Station1',
          userId: 501,
          username: 'keepUser',
          nickname: 'KeepUser',
          issuedJwt: 'jwt_station1_keep_501',
          groupId: 1,
          groupName: '保留组',
          bookId: 11,
          bookName: '保留账本',
        );
        final _MockFortuneTlsStation station2 = _MockFortuneTlsStation(
          stationName: 'Station2',
          userId: 502,
          username: 'deleteMeUser',
          nickname: 'DeleteMe',
          issuedJwt: 'jwt_station2_delete_502',
          groupId: 2,
          groupName: '待销户组',
          bookId: 22,
          bookName: '待销户账本',
        );
        await station1.start();
        await station2.start();
        addTearDown(() async {
          await station1.close();
          await station2.close();
        });

        final InMemorySecureVault secureVault = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver prefs =
            InMemoryLegacyPreferencesDriver();
        final AppBootstrapResult boot = await AppBootstrapCoordinator(
          ports: _createInMemoryTestPorts(
            secureVault: secureVault,
            prefsDriver: prefs,
          ),
          dnsLookup: (_) async => <InternetAddress>[
            InternetAddress.loopbackIPv4,
          ],
          autoHydrateScopeOnSession: false,
        ).bootstrap();
        addTearDown(() => boot.dispose());

        // 登录 Station 1 并记住密码
        await boot.authOnboardingCubit.applyPairingDeepLink(
          station1.pairingDeepLink,
        );
        await boot.authOnboardingCubit.submitRsaLogin(
          username: 'keepUser',
          plainPassword: 'KeepPassword#111',
          rememberCredentials: true,
        );

        // 免退登新增登录 Station 2 并记住密码
        await boot.authOnboardingCubit.beginAddAdditionalAccountFlow();
        await boot.authOnboardingCubit.applyPairingDeepLink(
          station2.pairingDeepLink,
        );
        await boot.authOnboardingCubit.submitRsaLogin(
          username: 'deleteMeUser',
          plainPassword: 'DeletePassword#222',
          rememberCredentials: true,
        );

        expect(boot.multiSessionVaultStore.cachedSessions, hasLength(2));

        // 1) 执行 G-M5-04 自助永久注销 Station 2 账号 -> 验证 Station 2 多会话记录与记住密码记录均 100% 物理归零！
        final ScopedAccountWipeVerificationReport wipeReport = await boot
            .sysProfileApiService
            .selfDeleteAccountWithRsaAndShredScope(
          plainPassword: 'DeletePassword#222',
        );
        expect(station2.deleteProfileCallCount, equals(1));
        expect(wipeReport.isZeroResidualVerified, isTrue);
        expect(wipeReport.multiSessionRemainingCountForScope, equals(0));
        expect(wipeReport.savedCredentialsRemainingCountForScope, equals(0));

        final SavedLoginCredentialRecord? deletedCredCheck =
            await boot.savedLoginCredentialVault.readForServer(
          serverOriginUrl: station2.httpsRootUrl,
          apiPathPrefix: '/prod-api',
        );
        expect(deletedCredCheck, isNull);

        // 同时验证 Station 1 的多会话登录态与记住密码毫发无损！
        expect(boot.multiSessionVaultStore.cachedSessions, hasLength(1));
        expect(
          boot.multiSessionVaultStore.cachedSessions.single.username,
          equals('keepUser'),
        );
        final SavedLoginCredentialRecord? keptCredCheck =
            await boot.savedLoginCredentialVault.readForServer(
          serverOriginUrl: station1.httpsRootUrl,
          apiPathPrefix: '/prod-api',
        );
        expect(
          keptCredCheck?.encryptedOrVaultPassword,
          equals('KeepPassword#111'),
        );

        // 2) 执行 G-M1-04 Station 1 证书指纹轮换 -> 验证 MultiSessionVaultStore 中 Station 1 缓存旧票被自动提取送入 Outbox 并清空防撕裂！
        final ServerOriginKey origin1 = boot.authOnboardingApiService
            .validateAndNormalizeOrigin(
          station1.httpsRootUrl,
          explicitApiPrefix: '/prod-api',
        );
        await boot.pinRotationCoordinator.rotateCertificatePin(
          origin: origin1,
          newPinOutOfBandInput: _kP10RotatedCertSha256,
        );

        expect(
          await boot.multiSessionVaultStore.countRemainingForServerOrigin(
            serverOriginId: origin1.originId,
          ),
          equals(0),
          reason: 'G-M1-04 换证后该 originId 下全部多会话缓存旧票必须清零并转入待吊销队列',
        );
      },
    );
  });
}

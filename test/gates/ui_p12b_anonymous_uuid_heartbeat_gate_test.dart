import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/bootstrap/app_bootstrap_coordinator.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/platform/platform_port_registry.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/app/shell/hig_shell_chrome.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/auth_onboarding/auth_onboarding.dart';

const String _kUiP12bTlsCertPem = '''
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

const String _kUiP12bTlsKeyPem = '''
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

const String _kUiP12bRsaPublicKeyBase64 =
    'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAriZVDS9i/C2bz84EWFoA'
    'Ksda6K4fC30nsYrMKYPoQveyiLq3y7kRvFqyqXir8H7mvXqjK5m5knek/ikP3SnE'
    'sqlxrTLvT//h1raUjzNyGlxkYH4EZOEwfvzh/Y9LPWkdaMnlDhVKoHRPi1mzZzIy'
    'Lg80dPNSoC/aws/EtzHojefUoVBDzA+58n3z4K7rH2R2uLalVNfEIG+hD59ehJP1'
    'VZFBKzHXEJ/rQCMqEYZ8AS+2hPboph74quMJP7NcASec3RnGvJWzOutCSeINfkCQ'
    'C1588C4GEVIA/ASMflEcgz53slo5yGvJ0gpZwGQQSSEl9nLGAm+lhpKsPkD6Cmao'
    'yQIDAQAB';

SecurityContext _buildLoopbackServerTlsContext() {
  return SecurityContext()
    ..useCertificateChainBytes(utf8.encode(_kUiP12bTlsCertPem))
    ..usePrivateKeyBytes(utf8.encode(_kUiP12bTlsKeyPem));
}

class _RealIoHttpOverrides extends HttpOverrides {}

/// 构造将真实生产 HTTPS 域名（如 `fortuneboot.com`、`api.github.com`）透明导向本地 TLS 测试服务器的 `HttpClient`。
///
/// 借此在不改动任何生产 URL 常量的前提下，完成 100% 真实 TLS 握手、真实 HTTP 报文序列化与全请求头/载荷抓包审计。
HttpClient _createDomainRoutingLoopbackTlsHttpClient(int localTlsPort) {
  return HttpOverrides.runWithHttpOverrides<HttpClient>(
    () {
      final SecurityContext clientCtx = SecurityContext()
        ..setTrustedCertificatesBytes(utf8.encode(_kUiP12bTlsCertPem));
      final HttpClient client = HttpClient(context: clientCtx)
        ..connectionFactory = (Uri uri, String? proxyHost, int? proxyPort) {
          if (uri.scheme.toLowerCase() != 'https') {
            return Socket.startConnect(InternetAddress.loopbackIPv4, localTlsPort);
          }
          return SecureSocket.startConnect(
            InternetAddress.loopbackIPv4,
            localTlsPort,
            context: clientCtx,
            onBadCertificate: (X509Certificate _) => true,
          );
        };
      return client;
    },
    _RealIoHttpOverrides(),
  );
}

Future<void> _simulateBackgroundAndForegroundResume(
  WidgetTester tester,
) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
  await tester.pump();
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pump();
}

String _buildTestJwt(int userId, {String tag = 'SECRET_JWT_TOKEN_MARKER'}) {
  final String header = base64Url
      .encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'))
      .replaceAll('=', '');
  final String payload = base64Url
      .encode(
        utf8.encode(
          jsonEncode(<String, Object?>{
            'sub': '$userId',
            'userId': userId,
            'marker': tag,
            'exp': 4102444800,
          }),
        ),
      )
      .replaceAll('=', '');
  return '$header.$payload.sig_$tag';
}

class _CapturedHttpPacket {
  const _CapturedHttpPacket({
    required this.method,
    required this.hostHeader,
    required this.requestPathAndQuery,
    required this.headersLower,
    required this.rawBody,
  });

  final String method;
  final String hostHeader;
  final String requestPathAndQuery;
  final Map<String, List<String>> headersLower;
  final String rawBody;

  String dumpAllForLeakAudit() {
    final StringBuffer sb = StringBuffer()
      ..writeln('$method $hostHeader$requestPathAndQuery');
    headersLower.forEach((String k, List<String> v) {
      sb.writeln('$k: ${v.join(", ")}');
    });
    sb.writeln(rawBody);
    return sb.toString();
  }
}

class _CountingSecureVault implements SecureVaultPort {
  _CountingSecureVault([InMemorySecureVault? delegate])
      : _delegate = delegate ?? InMemorySecureVault();

  final InMemorySecureVault _delegate;
  int telemetryReadCalls = 0;
  int telemetryWriteCalls = 0;

  @override
  Future<String?> read({
    required VaultNamespace namespace,
    required String key,
  }) {
    if (namespace == VaultNamespace.telemetryInstallId) {
      telemetryReadCalls += 1;
    }
    return _delegate.read(namespace: namespace, key: key);
  }

  @override
  Future<void> write({
    required VaultNamespace namespace,
    required String key,
    required String value,
  }) {
    if (namespace == VaultNamespace.telemetryInstallId) {
      telemetryWriteCalls += 1;
    }
    return _delegate.write(namespace: namespace, key: key, value: value);
  }

  @override
  Future<void> delete({
    required VaultNamespace namespace,
    required String key,
  }) =>
      _delegate.delete(namespace: namespace, key: key);

  @override
  Future<bool> containsKey({
    required VaultNamespace namespace,
    required String key,
  }) =>
      _delegate.containsKey(namespace: namespace, key: key);

  @override
  Future<void> clearNamespace(VaultNamespace namespace) =>
      _delegate.clearNamespace(namespace);
}

class _RecordingTelemetryTransport implements TelemetryTransport {
  _RecordingTelemetryTransport({this.handler});

  Future<int> Function(Uri endpoint, String jsonBody, Duration timeout)? handler;

  final List<({Uri endpoint, String jsonBody, Duration timeout})> recordedCalls =
      <({Uri endpoint, String jsonBody, Duration timeout})>[];

  @override
  Future<int> postHeartbeatJson({
    required Uri endpoint,
    required String jsonBody,
    required Duration timeout,
  }) async {
    recordedCalls.add(
      (endpoint: endpoint, jsonBody: jsonBody, timeout: timeout),
    );
    final Future<int> Function(Uri, String, Duration)? fn = handler;
    if (fn != null) {
      return await fn(endpoint, jsonBody, timeout);
    }
    return HttpStatus.ok;
  }
}

class _NoopBiometricPort implements BiometricPort {
  const _NoopBiometricPort();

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

class _NoopScreenProtectionPort implements ScreenProtectionPort {
  ScreenPrivacyState _state = const ScreenPrivacyState(
    screenCaptureBlocked: false,
    backgroundBlurActive: false,
  );
  final StreamController<ScreenPrivacyState> _controller =
      StreamController<ScreenPrivacyState>.broadcast();

  @override
  ScreenPrivacyState get currentState => _state;

  @override
  Stream<ScreenPrivacyState> get privacyStateChanges => _controller.stream;

  @override
  Future<void> setScreenCaptureBlocked({required bool blocked}) async {
    _state = ScreenPrivacyState(
      screenCaptureBlocked: blocked,
      backgroundBlurActive: _state.backgroundBlurActive,
    );
    _controller.add(_state);
  }

  @override
  Future<void> setBackgroundPrivacyMaskActive({required bool active}) async {
    _state = ScreenPrivacyState(
      screenCaptureBlocked: _state.screenCaptureBlocked,
      backgroundBlurActive: active,
    );
    _controller.add(_state);
  }
}

class _NoopFilePickerPort implements FilePickerPort {
  const _NoopFilePickerPort();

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

class _NoopImageSavePort implements ImageSavePort {
  const _NoopImageSavePort();

  @override
  Future<ImageSaveResult> savePngToGallery({
    required Uint8List pngBytes,
    required String suggestedFileName,
  }) async =>
      const ImageSaveResult(outcome: ImageSaveOutcome.saved);
}

class _NoopDocumentExportPort implements DocumentExportPort {
  const _NoopDocumentExportPort();

  @override
  Future<DocumentExportResult> exportOrShareDocument(
    DocumentExportRequest request,
  ) async =>
      const DocumentExportResult(outcome: DocumentExportOutcome.exported);
}

PlatformPortRegistry _buildTestPortRegistry({
  required SecureVaultPort vault,
  required LegacyPreferencesDriver prefsDriver,
  bool isOhos = false,
}) {
  return PlatformPortRegistry(
    secureVault: vault,
    biometric: const _NoopBiometricPort(),
    screenProtection: _NoopScreenProtectionPort(),
    filePicker: const _NoopFilePickerPort(),
    imageSave: const _NoopImageSavePort(),
    documentExport: const _NoopDocumentExportPort(),
    ohosSnapshotBridge: OhosDesktopSnapshotBridge(
      driver: InMemoryOhosWidgetNativeDriver(),
      isOhosPlatformOverride: isOhos,
    ),
    legacyPreferencesDriver: prefsDriver,
    legacyVerifierDriver: InMemoryLegacyVerifierDriver(),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(
    'UI-P12B Gate #38: 持久化随机匿名 RFC 4122 UUID v4 日活心跳、双通道联动与零隐私泄露封版门禁',
    () {
      test(
        '1. RFC 4122 UUID v4 格式合法性、并发单飞内存缓存、跨重启持久化一致性及退出登录/多服务器切换/单站销户后 installId 恒定不变',
        () async {
          final HttpOverrides? previousOverrides = HttpOverrides.current;
          HttpOverrides.global = null;
          addTearDown(() {
            HttpOverrides.global = previousOverrides;
          });

          final RegExp strictRfc4122V4 = RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          );
          final Set<String> sampledUuids = <String>{};
          for (int i = 0; i < 256; i++) {
            final String uuid = AnonymousInstallIdStore.generateRfc4122UuidV4();
            expect(uuid.length, equals(36));
            expect(strictRfc4122V4.hasMatch(uuid), isTrue, reason: uuid);
            expect(AnonymousInstallIdStore.isValidRfc4122UuidV4(uuid), isTrue);
            sampledUuids.add(uuid);
          }
          expect(sampledUuids.length, equals(256));
          expect(
            AnonymousInstallIdStore.isValidRfc4122UuidV4(
              '550e8400-e29b-11d4-a716-446655440000',
            ),
            isFalse,
            reason: 'UUID v1 必须被拒绝',
          );
          expect(
            AnonymousInstallIdStore.isValidRfc4122UuidV4(
              '550e8400-e29b-41d4-c716-446655440000',
            ),
            isFalse,
            reason: '非 RFC 4122 variant (c) 必须被拒绝',
          );

          // 1A) 并发单飞生成 + 内存一级缓存零重复 I/O
          final InMemorySecureVault rawVault = InMemorySecureVault();
          final _CountingSecureVault countingVault =
              _CountingSecureVault(rawVault);
          final AnonymousInstallIdStore storeA =
              AnonymousInstallIdStore(secureVault: countingVault);

          final List<String> concurrentResults = await Future.wait<String>(
            List<Future<String>>.generate(
              12,
              (int _) => storeA.getOrCreateInstallId(),
            ),
          );
          final String canonicalInstallId = concurrentResults.first;
          expect(strictRfc4122V4.hasMatch(canonicalInstallId), isTrue);
          for (final String id in concurrentResults) {
            expect(id, equals(canonicalInstallId));
          }
          expect(countingVault.telemetryReadCalls, equals(1));
          expect(countingVault.telemetryWriteCalls, equals(1));

          // 再次读取：100% 命中内存缓存，0 次底层 Vault I/O
          for (int i = 0; i < 5; i++) {
            expect(
              await storeA.getOrCreateInstallId(),
              equals(canonicalInstallId),
            );
          }
          expect(countingVault.telemetryReadCalls, equals(1));
          expect(countingVault.telemetryWriteCalls, equals(1));

          // 模拟损坏脏数据自愈
          final InMemorySecureVault corruptedVault = InMemorySecureVault();
          await corruptedVault.write(
            namespace: VaultNamespace.telemetryInstallId,
            key: AnonymousInstallIdStore.storageKey,
            value: 'not-a-valid-uuid',
          );
          final String healedId = await AnonymousInstallIdStore(
            secureVault: corruptedVault,
          ).getOrCreateInstallId();
          expect(strictRfc4122V4.hasMatch(healedId), isTrue);
          expect(
            await corruptedVault.read(
              namespace: VaultNamespace.telemetryInstallId,
              key: AnonymousInstallIdStore.storageKey,
            ),
            equals(healedId),
          );

          // 1B) 完整 AppBootstrapCoordinator 跨重启持久化 + 多服务器切换 + 主动登出 + 单站销户全生命周期保护
          final HttpServer privateLedgerServer = await HttpServer.bindSecure(
            InternetAddress.loopbackIPv4,
            0,
            _buildLoopbackServerTlsContext(),
          );
          addTearDown(() => privateLedgerServer.close(force: true));

          privateLedgerServer.listen((HttpRequest req) async {
            req.response.statusCode = HttpStatus.ok;
            req.response.headers.contentType = ContentType.json;
            if (req.uri.path.endsWith('/getRsaPublicKey')) {
              req.response.write(
                jsonEncode(<String, Object?>{
                  'code': 0,
                  'msg': 'ok',
                  'data': _kUiP12bRsaPublicKeyBase64,
                }),
              );
            } else {
              req.response.write(
                jsonEncode(<String, Object?>{
                  'code': 0,
                  'msg': 'ok',
                  'data': true,
                }),
              );
            }
            await req.response.close();
          });

          final InMemoryLegacyPreferencesDriver sharedPrefs =
              InMemoryLegacyPreferencesDriver(
            initialValues: <String, Object>{
              LegacyStorageKeys.v2InstallMarker: true,
            },
          );

          final AppBootstrapResult boot1 = await AppBootstrapCoordinator(
            autoHydrateScopeOnSession: false,
            dnsLookup: (String _) async => <InternetAddress>[
              InternetAddress.loopbackIPv4,
            ],
            ports: _buildTestPortRegistry(
              vault: rawVault,
              prefsDriver: sharedPrefs,
            ),
          ).bootstrap();
          addTearDown(boot1.dispose);

          expect(
            await boot1.anonymousInstallIdStore.getOrCreateInstallId(),
            equals(canonicalInstallId),
          );

          // 为本地私有节点预置 TOFU 证书指纹，构造聚焦认证与销户服务（避免全局 UI 工作台监听触发无关业务表分页请求）
          final ServerOriginKey serverAOrigin = ServerOriginKey.fromHostPort(
            host: '127.0.0.1',
            port: privateLedgerServer.port,
            apiPrefix: '/prod-api',
          );
          final Stage0TlsProbeResult stage0 =
              await boot1.tlsClientFactory.probeStage0Certificate(
            serverAOrigin.baseUri,
            apiPrefix: serverAOrigin.apiPrefix,
          );
          await boot1.tlsClientFactory.verifyOutOfBandAndCommitInitialPin(
            stage0Probe: stage0,
            userOutOfBandInput: stage0.sha256Fingerprint,
          );

          final ActiveScopeCubit isolatedScopeCubit = ActiveScopeCubit(
            preferencesDriver: sharedPrefs,
          );
          addTearDown(isolatedScopeCubit.close);
          final ActiveSessionVault lifecycleSessionVault = ActiveSessionVault(
            secureVault: rawVault,
          );
          await lifecycleSessionVault.loadFromVault();
          addTearDown(lifecycleSessionVault.dispose);
          final MultiSessionVaultStore lifecycleMultiStore =
              MultiSessionVaultStore(secureVault: rawVault);
          await lifecycleMultiStore.loadAllSessions();
          addTearDown(lifecycleMultiStore.dispose);
          final SavedLoginCredentialVault lifecycleCredVault =
              SavedLoginCredentialVault(secureVault: rawVault);
          final ServerRevocationOutboxStore lifecycleOutbox =
              ServerRevocationOutboxStore(
            secureVault: rawVault,
            tlsClientFactory: boot1.tlsClientFactory,
            clockTracker: boot1.clockTracker,
          );

          FortuneApiClient resolveLifecycleClient(ServerOriginKey origin) {
            return FortuneApiClient(
              origin: origin,
              tlsClientFactory: boot1.tlsClientFactory,
              activeSessionVault: lifecycleSessionVault,
              outboxStore: lifecycleOutbox,
              clockTracker: boot1.clockTracker,
              scopeReader: isolatedScopeCubit,
            );
          }

          final AuthOnboardingApiService lifecycleAuthService =
              AuthOnboardingApiService(
            apiClientResolver: resolveLifecycleClient,
            tlsClientFactory: boot1.tlsClientFactory,
            activeSessionVault: lifecycleSessionVault,
            outboxStore: lifecycleOutbox,
            activeScopeCubit: isolatedScopeCubit,
            secureVault: rawVault,
            multiSessionVaultStore: lifecycleMultiStore,
            savedLoginCredentialVault: lifecycleCredVault,
          );

          final DraftKeyringStore lifecycleKeyring =
              DraftKeyringStore(secureVault: rawVault);
          final EncryptedDraftAndPendingStore lifecycleDrafts =
              EncryptedDraftAndPendingStore(
            preferencesDriver: sharedPrefs,
            keyringStore: lifecycleKeyring,
          );
          final FortuneApiClient pinnedServerAClient =
              resolveLifecycleClient(serverAOrigin);
          addTearDown(() => pinnedServerAClient.close(force: true));

          final SysProfileApiService lifecycleProfileService =
              SysProfileApiService(
            apiClientProvider: () => pinnedServerAClient,
            activeSessionVault: lifecycleSessionVault,
            outboxStore: lifecycleOutbox,
            activeScopeCubit: isolatedScopeCubit,
            draftAndPendingStore: lifecycleDrafts,
            draftKeyringStore: lifecycleKeyring,
            secureVault: rawVault,
            multiSessionVaultStore: lifecycleMultiStore,
            savedLoginCredentialVault: lifecycleCredVault,
            cachedRsaPublicKeyProvider: () => _kUiP12bRsaPublicKeyBase64,
          );

          final MultiSessionEntry sessionServerA = MultiSessionEntry(
            profileId: MultiSessionEntry.buildProfileId(
              serverOriginUrl: serverAOrigin.originUrl,
              apiPathPrefix: '/prod-api',
              userId: 101,
            ),
            serverOrigin: serverAOrigin.originUrl,
            serverId: serverAOrigin.originId,
            apiPathPrefix: '/prod-api',
            userId: 101,
            username: 'alice_private',
            nickname: 'Alice',
            jwtToken: _buildTestJwt(101, tag: 'ALICE_SERVER_A'),
            jwtExpiresAtEpochSeconds: 4102444800,
            groupId: 1,
            groupRoleCode: 1,
            groupName: '家庭组',
            bookId: 10,
            bookName: '日常账本',
            lastActiveAt: '2026-12-30T01:00:00Z',
          );
          const String serverBUrl = 'https://nas-b.internal.example:9443';
          final MultiSessionEntry sessionServerB = MultiSessionEntry(
            profileId: MultiSessionEntry.buildProfileId(
              serverOriginUrl: serverBUrl,
              apiPathPrefix: '/prod-api',
              userId: 202,
            ),
            serverOrigin: serverBUrl,
            serverId: 'nas-b.internal.example:9443',
            apiPathPrefix: '/prod-api',
            userId: 202,
            username: 'bob_private',
            nickname: 'Bob',
            jwtToken: _buildTestJwt(202, tag: 'BOB_SERVER_B'),
            jwtExpiresAtEpochSeconds: 4102444800,
            groupId: 2,
            groupRoleCode: 1,
            groupName: '工作室',
            bookId: 20,
            bookName: '经营账本',
            baseCurrency: 'USD',
            lastActiveAt: '2026-12-30T01:05:00Z',
          );

          await lifecycleMultiStore.upsertSession(sessionServerA);
          await lifecycleMultiStore.upsertSession(sessionServerB);

          // 切换至私有服务器 B，再切回私有服务器 A
          await lifecycleAuthService.activateSavedMultiSession(sessionServerB);
          expect(
            await boot1.anonymousInstallIdStore.getOrCreateInstallId(),
            equals(canonicalInstallId),
          );
          await lifecycleAuthService.activateSavedMultiSession(sessionServerA);
          expect(
            await boot1.anonymousInstallIdStore.getOrCreateInstallId(),
            equals(canonicalInstallId),
          );

          // 执行单站点账号自助注销（作用域密码学粉碎）
          final ScopedAccountWipeVerificationReport wipeReport =
              await lifecycleProfileService
                  .selfDeleteAccountWithRsaAndShredScope(
            plainPassword: 'Password#2026',
          );
          expect(wipeReport.isZeroResidualVerified, isTrue);
          expect(
            await rawVault.read(
              namespace: VaultNamespace.telemetryInstallId,
              key: AnonymousInstallIdStore.storageKey,
            ),
            equals(canonicalInstallId),
            reason: '单站点账号销户粉碎绝不可误删设备级匿名 installId',
          );

          // 再次激活服务器 B 并执行主动退出登录（logout）
          await lifecycleAuthService.activateSavedMultiSession(sessionServerB);
          await lifecycleAuthService.logoutSafely();
          expect(lifecycleSessionVault.currentRecord.hasActiveJwt, isFalse);
          expect(
            await rawVault.read(
              namespace: VaultNamespace.telemetryInstallId,
              key: AnonymousInstallIdStore.storageKey,
            ),
            equals(canonicalInstallId),
            reason: '主动退出登录绝不可误删设备级匿名 installId',
          );

          // 模拟冷重启（全新进程构建 AppBootstrapCoordinator 挂载同一持久化金库与偏好）
          final AppBootstrapResult boot2 = await AppBootstrapCoordinator(
            autoHydrateScopeOnSession: false,
            ports: _buildTestPortRegistry(
              vault: rawVault,
              prefsDriver: sharedPrefs,
            ),
          ).bootstrap();
          addTearDown(boot2.dispose);

          expect(
            await boot2.anonymousInstallIdStore.getOrCreateInstallId(),
            equals(canonicalInstallId),
            reason: '跨进程重启后必须 100% 复用首次生成的同一匿名 installId',
          );
        },
      );

      testWidgets(
        '2. 未登录引导页与已登录主壳层冷启动 2.5s 异步触发、跨 UTC+8 自然日与满 12h 前台唤醒补发、同日内存节流、断网恢复重试及 6 大平台载荷契约',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          // 2A) 六大平台枚举识别 + >64 字符 osVersion 安全截断 + 语言归一化契约校验
          expect(
            AnonymousTelemetryPlatform.resolve(operatingSystemOverride: 'ios'),
            equals('IOS'),
          );
          expect(
            AnonymousTelemetryPlatform.resolve(
              operatingSystemOverride: 'ANDROID',
            ),
            equals('ANDROID'),
          );
          expect(
            AnonymousTelemetryPlatform.resolve(operatingSystemOverride: 'ohos'),
            equals('OHOS'),
          );
          expect(
            AnonymousTelemetryPlatform.resolve(
              operatingSystemOverride: 'macos',
            ),
            equals('MACOS'),
          );
          expect(
            AnonymousTelemetryPlatform.resolve(
              operatingSystemOverride: 'windows',
            ),
            equals('WINDOWS'),
          );
          expect(
            AnonymousTelemetryPlatform.resolve(
              operatingSystemOverride: 'linux',
            ),
            equals('LINUX'),
          );

          const String longOsVersion =
              'HarmonyOS NEXT 5.0.2.150 (Build 20261230-ArkCompiler-AArch64-ExtraLongSuffix-9988776655)';
          expect(longOsVersion.length, greaterThan(64));
          final String truncatedOs =
              AnonymousTelemetryPlatform.truncateOsVersion(longOsVersion);
          expect(truncatedOs.length, equals(64));
          expect(
            AnonymousTelemetryPlatform.normalizeLocaleTag('zh-CN.UTF-8'),
            equals('zh_CN'),
          );
          expect(
            AnonymousTelemetryPlatform.normalizeLocaleTag('en'),
            equals('en_US'),
          );

          // 2B) 场景一：新下载未登录用户停留在「连接好记服务器」引导页，冷启动满 2.5s 自动发送首次 DNU/DAU 心跳
          final _RecordingTelemetryTransport onboardingTransport =
              _RecordingTelemetryTransport();
          DateTime clockNow = DateTime.parse('2026-12-30T15:50:00Z'); // UTC+8 为 2026-12-30 23:50

          final InMemorySecureVault sharedDeviceVault = InMemorySecureVault();
          final InMemoryLegacyPreferencesDriver sharedDevicePrefs =
              InMemoryLegacyPreferencesDriver();

          final AppBootstrapResult unauthedBoot = (await tester.runAsync(
            () => AppBootstrapCoordinator(
              autoHydrateScopeOnSession: false,
              telemetryTransport: onboardingTransport,
              operatingSystemOverride: 'ios',
              telemetryClock: () => clockNow,
              ports: _buildTestPortRegistry(
                vault: sharedDeviceVault,
                prefsDriver: sharedDevicePrefs,
              ),
            ).bootstrap(),
          ))!;
          addTearDown(unauthedBoot.dispose);

          expect(
            unauthedBoot.activeScopeCubit.state.snapshot.hasAuthenticatedSession,
            isFalse,
          );
          await tester.pumpWidget(
            FortuneApp.fromBootstrap(
              unauthedBoot,
              key: const ValueKey<String>('cold_boot_unauthed_instance'),
            ),
          );
          await tester.pump();
          expect(find.byType(AuthOnboardingScreen), findsOneWidget);

          // 1.0 秒时尚未到达 2.5s 冷启动延迟窗口：0 请求，绝不抢占首屏渲染帧
          await tester.pump(const Duration(seconds: 1));
          expect(onboardingTransport.recordedCalls, isEmpty);

          // 推进至满 2.5 秒：未登录引导页自动异步发出 1 次 POST 心跳
          await tester.pump(const Duration(milliseconds: 1600));
          await tester.pump();
          expect(onboardingTransport.recordedCalls, hasLength(1));

          final ({Uri endpoint, String jsonBody, Duration timeout}) firstCall =
              onboardingTransport.recordedCalls.single;
          expect(
            firstCall.endpoint.toString(),
            equals('https://fortuneboot.com/hub-api/v1/telemetry/heartbeat'),
          );
          expect(
            firstCall.timeout.inMilliseconds,
            lessThanOrEqualTo(3000),
          );

          final Map<String, Object?> firstJson =
              (jsonDecode(firstCall.jsonBody) as Map<Object?, Object?>)
                  .map<String, Object?>(
            (Object? k, Object? v) => MapEntry<String, Object?>('$k', v),
          );
          final String persistedInstallId =
              await unauthedBoot.anonymousInstallIdStore.getOrCreateInstallId();
          expect(
            firstJson.keys.toSet(),
            equals(AnonymousTelemetryHeartbeatPayload.strictAllowedJsonKeys),
          );
          expect(firstJson['nodeType'], equals('APP'));
          expect(firstJson['installId'], equals(persistedInstallId));
          expect(firstJson['platform'], equals('IOS'));
          expect(firstJson['appVersion'], equals('2.0.2'));
          expect(firstJson['buildNumber'], equals('2026122821'));
          expect((firstJson['osVersion']! as String).length, lessThanOrEqualTo(64));
          expect((firstJson['locale']! as String).isNotEmpty, isTrue);
          expect(firstJson['tzOffsetMinutes'], isA<int>());

          // 2C) 场景二：已登录主壳层冷启动 + 同 UTC+8 自然日内存节流 + 跨 UTC+8 自然日唤醒补发 + 满 12h 补发 + 断网失败下次唤醒自动重试
          final _RecordingTelemetryTransport shellTransport =
              _RecordingTelemetryTransport();

          // 预先写入已认证私有服务器会话
          await ActiveSessionVault(secureVault: sharedDeviceVault)
              .establishSession(
            serverId: 'private-ledger.myfamily.org:8443',
            serverBaseUrl: 'https://private-ledger.myfamily.org:8443/prod-api',
            userId: 88,
            jwtToken: _buildTestJwt(88, tag: 'PRIVATE_SHELL_SESSION'),
            apiPrefix: '/prod-api',
          );
          await sharedDevicePrefs.writeString(
            LegacyStorageKeys.v3CurrentServerEndpoint,
            jsonEncode(<String, Object?>{
              'protocol': 'https',
              'host': 'private-ledger.myfamily.org',
              'port': '8443',
              'apiPrefix': '/prod-api',
            }),
          );
          await sharedDevicePrefs.writeString(
            LegacyStorageKeys.v3LocaleCode,
            'en',
          );

          final AppBootstrapResult authedBoot = (await tester.runAsync(
            () => AppBootstrapCoordinator(
              autoHydrateScopeOnSession: false,
              telemetryTransport: shellTransport,
              operatingSystemOverride: 'ohos',
              telemetryClock: () => clockNow,
              ports: _buildTestPortRegistry(
                vault: sharedDeviceVault,
                prefsDriver: sharedDevicePrefs,
                isOhos: true,
              ),
            ).bootstrap(),
          ))!;
          addTearDown(authedBoot.dispose);

          expect(
            authedBoot.activeScopeCubit.state.snapshot.hasAuthenticatedSession,
            isTrue,
          );
          await tester.pumpWidget(
            FortuneApp.fromBootstrap(
              authedBoot,
              key: const ValueKey<String>('cold_boot_authed_instance'),
            ),
          );
          await tester.pump();
          expect(find.byType(AdaptivePostureShell), findsOneWidget);
          await tester.pump(const Duration(milliseconds: 2600));
          await tester.pump();

          // 已登录主壳层冷启动成功发出当日（UTC+8 2026-12-30）心跳，且 installId 与未登录阶段 100% 恒定一致！
          expect(shellTransport.recordedCalls, hasLength(1));
          final Map<String, Object?> shellFirstJson =
              (jsonDecode(shellTransport.recordedCalls.first.jsonBody)
                      as Map<Object?, Object?>)
                  .map<String, Object?>(
            (Object? k, Object? v) => MapEntry<String, Object?>('$k', v),
          );
          expect(shellFirstJson['installId'], equals(persistedInstallId));
          expect(shellFirstJson['platform'], equals('OHOS'));
          expect(shellFirstJson['locale'], equals('en_US'));

          // 同一 UTC+8 自然日（2026-12-30 23:55，仅过 5 分钟）切后台再回前台 -> 命中内存节流，不重复发送
          clockNow = DateTime.parse('2026-12-30T15:55:00Z'); // UTC+8 2026-12-30 23:55
          await _simulateBackgroundAndForegroundResume(tester);
          expect(shellTransport.recordedCalls, hasLength(1));

          // 跨过东八区零点（UTC+8 2026-12-31 00:05，虽仅距上次 15 分钟但 UTC+8 日期已变为 2026-12-31）切回前台 -> 自动静默补发！
          clockNow = DateTime.parse('2026-12-30T16:05:00Z'); // UTC+8 2026-12-31 00:05
          await _simulateBackgroundAndForegroundResume(tester);
          expect(shellTransport.recordedCalls, hasLength(2));

          // 同一 UTC+8 自然日（2026-12-31）常驻后台超过 12 小时（12:10 UTC+8）后切回前台 -> 自动静默补发一次
          clockNow = DateTime.parse('2026-12-31T04:10:00Z'); // UTC+8 2026-12-31 12:10
          await _simulateBackgroundAndForegroundResume(tester);
          expect(shellTransport.recordedCalls, hasLength(3));

          // 跨入 2027-01-01，首次前台唤醒遭遇断网失败（SocketException）-> 静默吞没，下次切回前台自动重试成功！
          clockNow = DateTime.parse('2026-12-31T16:10:00Z'); // UTC+8 2027-01-01 00:10
          shellTransport.handler = (Uri _, String _, Duration _) {
            return Future<int>.error(
              const SocketException('Network unreachable'),
            );
          };
          await _simulateBackgroundAndForegroundResume(tester);
          expect(shellTransport.recordedCalls, hasLength(4));
          expect(
            authedBoot.telemetryHeartbeatService.lastSuccessUtc8Date,
            equals('2026-12-31'),
            reason: '断网失败不得污染成功日期游标，确保网络恢复后允许静默重试',
          );

          // 5 分钟后网络恢复切回前台 -> 自动静默重试一次并成功推进游标至 2027-01-01
          clockNow = DateTime.parse('2026-12-31T16:15:00Z'); // UTC+8 2027-01-01 00:15
          shellTransport.handler = null;
          await _simulateBackgroundAndForegroundResume(tester);
          expect(shellTransport.recordedCalls, hasLength(5));
          expect(
            authedBoot.telemetryHeartbeatService.lastSuccessUtc8Date,
            equals('2027-01-01'),
          );

          // 重试成功后同日再次切前后台 -> 再次进入内存节流，零多余发包
          clockNow = DateTime.parse('2026-12-31T16:20:00Z');
          await _simulateBackgroundAndForegroundResume(tester);
          expect(shellTransport.recordedCalls, hasLength(5));
        },
      );

      test(
        '3. 通道 A + 通道 B 真实 TLS 抓包审计：仅 fortuneboot.com 携带 X-Fortune-* 三项匿名头、GitHub API 零附加、全链路 0 私有信息泄露与 3s 内全故障静默吞没',
        () async {
          final List<_CapturedHttpPacket> capturedPackets =
              <_CapturedHttpPacket>[];
          bool failOfficialManifestWith502 = false;
          bool heartbeatReturn500 = false;
          bool heartbeatDowngradeToHttpRedirect = false;
          bool heartbeatHangForever = false;

          final HttpServer hubAndGithubTlsServer = await HttpServer.bindSecure(
            InternetAddress.loopbackIPv4,
            0,
            _buildLoopbackServerTlsContext(),
          );
          addTearDown(() => hubAndGithubTlsServer.close(force: true));

          final List<HttpResponse> hangingResponses = <HttpResponse>[];
          addTearDown(() async {
            for (final HttpResponse r in hangingResponses) {
              try {
                await r.close();
              } on Object {
                // 忽略强关已超时断开连接
              }
            }
          });

          hubAndGithubTlsServer.listen((HttpRequest req) async {
            final String rawBody = await utf8.decoder.bind(req).join();
            final Map<String, List<String>> headersSnap =
                <String, List<String>>{};
            req.headers.forEach((String name, List<String> values) {
              headersSnap[name.toLowerCase()] = List<String>.from(values);
            });
            capturedPackets.add(
              _CapturedHttpPacket(
                method: req.method,
                hostHeader: req.headers.host ?? '',
                requestPathAndQuery: req.uri.toString(),
                headersLower: headersSnap,
                rawBody: rawBody,
              ),
            );

            if (req.uri.path == '/hub-api/v1/telemetry/heartbeat') {
              if (heartbeatHangForever) {
                hangingResponses.add(req.response);
                return;
              }
              if (heartbeatDowngradeToHttpRedirect) {
                req.response.statusCode = HttpStatus.temporaryRedirect;
                req.response.headers.set(
                  HttpHeaders.locationHeader,
                  'http://fortuneboot.com/hub-api/v1/telemetry/heartbeat',
                );
                await req.response.close();
                return;
              }
              if (heartbeatReturn500) {
                req.response.statusCode = HttpStatus.internalServerError;
                req.response.write('{"code":500,"msg":"hub busy"}');
                await req.response.close();
                return;
              }
              req.response.statusCode = HttpStatus.ok;
              req.response.headers.contentType = ContentType.json;
              req.response.write('{"code":0,"data":{"recorded":true}}');
              await req.response.close();
              return;
            }

            if (req.uri.path == '/app-version.json') {
              if (failOfficialManifestWith502) {
                req.response.statusCode = HttpStatus.badGateway;
                await req.response.close();
                return;
              }
              req.response.statusCode = HttpStatus.ok;
              req.response.headers.contentType = ContentType.json;
              req.response.write(
                jsonEncode(<String, Object?>{
                  'latestVersion': '2.0.2',
                  'releaseDate': '2026-12-30',
                  'releaseNotesZh': '当前已是最新封版',
                  'releaseNotesEn': 'Up to date',
                  'fallbackWebDownloadUrl': 'https://fortuneboot.com',
                }),
              );
              await req.response.close();
              return;
            }

            if (req.uri.path ==
                '/repos/shuaichi/FortuneBoot-App/releases/latest') {
              req.response.statusCode = HttpStatus.ok;
              req.response.headers.contentType = ContentType.json;
              req.response.write(
                jsonEncode(<String, Object?>{
                  'tag_name': 'v2.0.3',
                  'published_at': '2026-12-30T10:00:00Z',
                  'html_url':
                      'https://github.com/shuaichi/FortuneBoot-App/releases/tag/v2.0.3',
                  'body': 'GitHub fallback notes',
                  'assets': const <Object>[],
                }),
              );
              await req.response.close();
              return;
            }

            req.response.statusCode = HttpStatus.notFound;
            await req.response.close();
          });

          // 构造同时承载高敏感私有账本会话的安全金库，验证双通道抓包 0 字节泄露
          const String secretServerHost = 'my-secret-nas.family-vault.vip';
          const String secretServerPort = '46084';
          const String secretServerOrigin =
              'https://$secretServerHost:$secretServerPort/prod-api';
          const String secretUsername = 'chief_architect_vip888';
          const String secretJwtMarker = 'SUPER_SECRET_BEARER_JWT_99887766';
          const String secretLedgerAmount = '987654.32';

          final InMemorySecureVault vault = InMemorySecureVault();
          await ActiveSessionVault(secureVault: vault).establishSession(
            serverId: '$secretServerHost:$secretServerPort',
            serverBaseUrl: secretServerOrigin,
            userId: 777,
            jwtToken: _buildTestJwt(777, tag: secretJwtMarker),
            apiPrefix: '/prod-api',
          );
          await vault.write(
            namespace: VaultNamespace.activeSession,
            key: LegacyStorageKeys.v3CachedUserInfo,
            value: jsonEncode(<String, Object?>{
              'userId': 777,
              'username': secretUsername,
              'netWorth': secretLedgerAmount,
            }),
          );

          final AnonymousInstallIdStore installIdStore =
              AnonymousInstallIdStore(secureVault: vault);
          final String installId = await installIdStore.getOrCreateInstallId();

          HttpClient createLoopbackTlsClient() =>
              _createDomainRoutingLoopbackTlsHttpClient(
                hubAndGithubTlsServer.port,
              );

          // 3A) 通道 A 真实 TLS 发包至 https://fortuneboot.com/hub-api/v1/telemetry/heartbeat
          final AnonymousTelemetryHeartbeatService heartbeatService =
              AnonymousTelemetryHeartbeatService(
            installIdStore: installIdStore,
            operatingSystemOverride: 'android',
            osVersionProvider: () => 'Android 16 (API 36; Pixel 9 Pro)',
            localeProvider: () => 'zh_CN',
            transport: DartIoTelemetryTransport(
              httpClientFactory: createLoopbackTlsClient,
            ),
          );

          final TelemetryHeartbeatAttemptResult hbOk =
              await heartbeatService.triggerColdStart();
          expect(hbOk.isSucceeded, isTrue);
          expect(hbOk.httpStatusCode, equals(HttpStatus.ok));

          // 3B) 通道 B 真实 TLS 发包：主源 https://fortuneboot.com/app-version.json 携带三项匿名头；
          //     主源 502 切换至 https://api.github.com/repos/shuaichi/FortuneBoot-App/releases/latest 时 0 自定义头！
          final InAppUpdateService updateService = InAppUpdateService(
            transport: DartIoAppUpdateHttpTransport(
              httpClientFactory: createLoopbackTlsClient,
              installIdStore: installIdStore,
              operatingSystemOverride: 'android',
            ),
          );

          final AppUpdateCheckDecision officialCheck =
              await updateService.checkVersion(manual: false);
          expect(officialCheck.isSucceeded, isTrue);

          failOfficialManifestWith502 = true;
          final AppUpdateCheckDecision fallbackCheck =
              await updateService.checkVersion(manual: true);
          expect(fallbackCheck.isSucceeded, isTrue);
          expect(
            fallbackCheck.manifest?.source,
            equals(AppUpdateSourceKind.githubReleasesFallback),
          );

          // 验证抓包记录：1 条 POST /hub-api/v1/telemetry/heartbeat + 2 条 GET /app-version.json + 1 条 GET GitHub API
          expect(capturedPackets, hasLength(4));

          final _CapturedHttpPacket heartbeatPkt = capturedPackets[0];
          expect(heartbeatPkt.method, equals('POST'));
          expect(heartbeatPkt.hostHeader, equals('fortuneboot.com'));
          expect(
            heartbeatPkt.requestPathAndQuery,
            equals('/hub-api/v1/telemetry/heartbeat'),
          );

          final _CapturedHttpPacket officialVerPkt = capturedPackets[1];
          expect(officialVerPkt.method, equals('GET'));
          expect(officialVerPkt.hostHeader, equals('fortuneboot.com'));
          expect(officialVerPkt.requestPathAndQuery, equals('/app-version.json'));
          expect(
            officialVerPkt.headersLower['x-fortune-install-id']?.single,
            equals(installId),
          );
          expect(
            officialVerPkt.headersLower['x-fortune-platform']?.single,
            equals('ANDROID'),
          );
          expect(
            officialVerPkt.headersLower['x-fortune-version']?.single,
            equals('2.0.2'),
          );

          final _CapturedHttpPacket githubFallbackPkt = capturedPackets[3];
          expect(githubFallbackPkt.method, equals('GET'));
          expect(githubFallbackPkt.hostHeader, equals('api.github.com'));
          expect(
            githubFallbackPkt.requestPathAndQuery,
            equals('/repos/shuaichi/FortuneBoot-App/releases/latest'),
          );
          expect(
            githubFallbackPkt.headersLower.containsKey('x-fortune-install-id'),
            isFalse,
            reason: 'GitHub API 兜底请求严禁附加 X-Fortune-Install-Id',
          );
          expect(
            githubFallbackPkt.headersLower.containsKey('x-fortune-platform'),
            isFalse,
            reason: 'GitHub API 兜底请求严禁附加 X-Fortune-Platform',
          );
          expect(
            githubFallbackPkt.headersLower.containsKey('x-fortune-version'),
            isFalse,
            reason: 'GitHub API 兜底请求严禁附加 X-Fortune-Version',
          );

          // 额外验证 demo.fortuneboot.com 非官方根域亦绝不附带 X-Fortune-* 头
          expect(
            DartIoAppUpdateHttpTransport.isOfficialTelemetryHost(
              Uri.parse('https://fortuneboot.com/app-version.json'),
            ),
            isTrue,
          );
          expect(
            DartIoAppUpdateHttpTransport.isOfficialTelemetryHost(
              Uri.parse('https://demo.fortuneboot.com/app-version.json'),
            ),
            isFalse,
          );
          expect(
            DartIoAppUpdateHttpTransport.isOfficialTelemetryHost(
              Uri.parse(
                'https://api.github.com/repos/shuaichi/FortuneBoot-App/releases/latest',
              ),
            ),
            isFalse,
          );

          // 全量抓包零隐私泄露红线断言
          const List<String> forbiddenLeakSubstrings = <String>[
            secretServerHost,
            secretServerPort,
            secretServerOrigin,
            secretUsername,
            secretJwtMarker,
            secretLedgerAmount,
            'authorization:',
            'bearer ',
            'cookie:',
            'serverorigin',
            'username',
          ];
          for (final _CapturedHttpPacket pkt in capturedPackets) {
            expect(pkt.headersLower.containsKey('authorization'), isFalse);
            expect(pkt.headersLower.containsKey('cookie'), isFalse);
            expect(pkt.headersLower.containsKey('x-fortune-server'), isFalse);
            expect(pkt.headersLower.containsKey('x-user-id'), isFalse);
            final String lowerDump = pkt.dumpAllForLeakAudit().toLowerCase();
            for (final String forbidden in forbiddenLeakSubstrings) {
              expect(
                lowerDump.contains(forbidden.toLowerCase()),
                isFalse,
                reason: '抓包检出严禁外泄的敏感标识 "$forbidden":\n${pkt.dumpAllForLeakAudit()}',
              );
            }
          }

          // 3C) HTTP 500、307 明文 HTTP 降级重定向、SocketException、连接黑洞挂起均在 <= 3s 内 100% 静默吞没（0 未捕获异常）
          final List<Object> uncaughtZoneErrors = <Object>[];
          await runZonedGuarded<Future<void>>(
            () async {
              // 故障 1：服务端返回 HTTP 500
              heartbeatReturn500 = true;
              final AnonymousTelemetryHeartbeatService svc500 =
                  AnonymousTelemetryHeartbeatService(
                installIdStore: installIdStore,
                transport: DartIoTelemetryTransport(
                  httpClientFactory: createLoopbackTlsClient,
                ),
              );
              final TelemetryHeartbeatAttemptResult res500 =
                  await svc500.triggerColdStart();
              expect(
                res500.status,
                equals(TelemetryHeartbeatOutcomeStatus.swallowedFailure),
              );
              expect(res500.httpStatusCode, equals(500));

              // 故障 2：307 重定向企图降级至明文 http://fortuneboot.com -> 零明文字节熔断并静默吞没
              heartbeatReturn500 = false;
              heartbeatDowngradeToHttpRedirect = true;
              final int packetsBeforeDowngrade = capturedPackets.length;
              final AnonymousTelemetryHeartbeatService svcDowngrade =
                  AnonymousTelemetryHeartbeatService(
                installIdStore: installIdStore,
                transport: DartIoTelemetryTransport(
                  httpClientFactory: createLoopbackTlsClient,
                ),
              );
              final TelemetryHeartbeatAttemptResult resDowngrade =
                  await svcDowngrade.triggerColdStart();
              expect(
                resDowngrade.status,
                equals(TelemetryHeartbeatOutcomeStatus.swallowedFailure),
              );
              // 仅发出了首跳 HTTPS 请求，收到 http:// Location 后立即熔断，绝不发出第 2 跳明文请求！
              expect(
                capturedPackets.length,
                equals(packetsBeforeDowngrade + 1),
              );

              // 故障 3：明文 http:// 配置前置零发包阻断并静默吞没
              final AnonymousTelemetryHeartbeatService svcPlain =
                  AnonymousTelemetryHeartbeatService(
                installIdStore: installIdStore,
                heartbeatUrl:
                    'http://fortuneboot.com/hub-api/v1/telemetry/heartbeat',
                transport: DartIoTelemetryTransport(
                  httpClientFactory: createLoopbackTlsClient,
                ),
              );
              final int packetsBeforePlain = capturedPackets.length;
              final TelemetryHeartbeatAttemptResult resPlain =
                  await svcPlain.triggerColdStart();
              expect(
                resPlain.status,
                equals(TelemetryHeartbeatOutcomeStatus.swallowedFailure),
              );
              expect(capturedPackets.length, equals(packetsBeforePlain));

              // 故障 4：DNS / 离线 SocketException 静默吞没
              final AnonymousTelemetryHeartbeatService svcOffline =
                  AnonymousTelemetryHeartbeatService(
                installIdStore: installIdStore,
                transport: _RecordingTelemetryTransport(
                  handler: (Uri _, String _, Duration _) {
                    return Future<int>.error(
                      const SocketException(
                        'Failed host lookup: fortuneboot.com',
                      ),
                    );
                  },
                ),
              );
              final TelemetryHeartbeatAttemptResult resOffline =
                  await svcOffline.triggerColdStart();
              expect(
                resOffline.status,
                equals(TelemetryHeartbeatOutcomeStatus.swallowedFailure),
              );

              // 故障 5：服务端黑洞死挂不响应 -> 严格在 <= 3s 硬上限内超时熔断并静默吞没
              heartbeatDowngradeToHttpRedirect = false;
              heartbeatHangForever = true;
              final Stopwatch sw = Stopwatch()..start();
              final AnonymousTelemetryHeartbeatService svcTimeout =
                  AnonymousTelemetryHeartbeatService(
                installIdStore: installIdStore,
                requestTimeout: const Duration(milliseconds: 600),
                transport: DartIoTelemetryTransport(
                  httpClientFactory: createLoopbackTlsClient,
                ),
              );
              final TelemetryHeartbeatAttemptResult resTimeout =
                  await svcTimeout.triggerColdStart();
              sw.stop();
              expect(
                resTimeout.status,
                equals(TelemetryHeartbeatOutcomeStatus.swallowedFailure),
              );
              expect(sw.elapsedMilliseconds, lessThan(3000));
            },
            (Object error, StackTrace _) {
              uncaughtZoneErrors.add(error);
            },
          );
          expect(uncaughtZoneErrors, isEmpty);
        },
      );

      testWidgets(
        '4. 全设置页面 0 处关闭心跳开关、测试环境默认零外网短路、零硬件设备指纹读取且版本号维持 2.0.2+2026122821',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(430, 932);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          // 4A) 版本号保持 2.0.2 (2026122821) 不变
          expect(AppReleaseVersion.defaultName, equals('2.0.2'));
          expect(AppReleaseVersion.defaultBuild, equals('2026122821'));
          expect(AppReleaseVersion.name, equals('2.0.2'));
          expect(AppReleaseVersion.build, equals('2026122821'));
          final String pubspecContent = File('pubspec.yaml').readAsStringSync();
          expect(
            pubspecContent.contains('version: 2.0.2+2026122821'),
            isTrue,
          );

          // 4B) 默认未显式注入 TelemetryTransport 的测试环境下自动静默短路（0 外网请求、0 pending timer）
          final InMemorySecureVault vault = InMemorySecureVault();
          final InMemoryLegacyPreferencesDriver prefs =
              InMemoryLegacyPreferencesDriver();
          await ActiveSessionVault(secureVault: vault).establishSession(
            serverId: 'demo.fortuneboot.com:443',
            serverBaseUrl: 'https://demo.fortuneboot.com:443/prod-api',
            userId: 1,
            jwtToken: _buildTestJwt(1),
            apiPrefix: '/prod-api',
          );
          await prefs.writeString(
            LegacyStorageKeys.v3CurrentServerEndpoint,
            jsonEncode(<String, Object?>{
              'protocol': 'https',
              'host': 'demo.fortuneboot.com',
              'port': '443',
              'apiPrefix': '/prod-api',
            }),
          );

          final AppBootstrapResult defaultBoot = (await tester.runAsync(
            () => AppBootstrapCoordinator(
              autoHydrateScopeOnSession: false,
              ports: _buildTestPortRegistry(vault: vault, prefsDriver: prefs),
            ).bootstrap(),
          ))!;
          addTearDown(defaultBoot.dispose);

          expect(
            defaultBoot.telemetryHeartbeatService.hasExplicitTransport,
            isFalse,
          );
          final TelemetryHeartbeatAttemptResult shortCircuitRes =
              await defaultBoot.telemetryHeartbeatService.triggerColdStart();
          expect(
            shortCircuitRes.status,
            equals(
              TelemetryHeartbeatOutcomeStatus.skippedInTestWithoutTransport,
            ),
          );
          expect(defaultBoot.toastController.current, isNull);
          expect(defaultBoot.modalHostCubit.state.isOpen, isFalse);

          // 4C) 挂载全局设置页面（View 6.4 GlobalPreferencesView）与设置中心面板，断言 0 处遥测/日活心跳关闭开关
          await tester.pumpWidget(FortuneApp.fromBootstrap(defaultBoot));
          await tester.pumpAndSettle();

          final AdaptivePostureShellState shellState =
              tester.state<AdaptivePostureShellState>(
            find.byType(AdaptivePostureShell),
          );
          shellState.openSettingsHubSheet();
          await tester.pumpAndSettle();
          expect(find.byType(HigSettingsHubModalBody), findsOneWidget);

          const List<String> forbiddenOptOutLabels = <String>[
            '日活心跳',
            '匿名统计',
            '用户体验改进计划',
            '遥测开关',
            '关闭统计',
            'Anonymous Telemetry',
            'Usage Analytics',
            'Heartbeat Toggle',
          ];
          for (final String label in forbiddenOptOutLabels) {
            expect(find.textContaining(label), findsNothing);
          }

          // 进入 View 6.4 全局偏好设置页，校验仅存在既定合法业务开关（隐藏金额、允许截屏、应用锁等），0 处心跳关闭开关
          shellState.showSecondarySubView(
            ShellSecondarySubView.globalPreferencesCenter,
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('view_6_4_global_preferences_scroll')),
            findsOneWidget,
          );
          for (final String label in forbiddenOptOutLabels) {
            expect(find.textContaining(label), findsNothing);
          }
          expect(find.byType(CupertinoSwitch), isNotNull);

          // 4D) 静态源码合规审计：lib/core/telemetry/ 零硬件指纹 API 调用、lib/features/settings_diagnostics/ 零遥测开关引用
          final List<File> telemetryFiles = Directory('lib/core/telemetry')
              .listSync(recursive: true)
              .whereType<File>()
              .where((File f) => f.path.endsWith('.dart'))
              .toList(growable: false);
          expect(telemetryFiles.length, equals(2));

          const List<String> forbiddenHardwareApis = <String>[
            'identifierForVendor',
            'advertisingIdentifier',
            'idfa',
            'idfv',
            'androidId',
            'getImei',
            'getMacAddress',
            'device_info_plus',
            'advertising_id',
          ];
          for (final File f in telemetryFiles) {
            final String linesWithoutComments = f
                .readAsLinesSync()
                .where((String line) => !line.trimLeft().startsWith('//'))
                .join('\n')
                .toLowerCase();
            for (final String api in forbiddenHardwareApis) {
              expect(
                linesWithoutComments.contains(api.toLowerCase()),
                isFalse,
                reason: '${f.path} 严禁调用硬件指纹接口 "$api"',
              );
            }
          }

          final List<File> settingsUiFiles =
              Directory('lib/features/settings_diagnostics')
                  .listSync(recursive: true)
                  .whereType<File>()
                  .where((File f) => f.path.endsWith('.dart'))
                  .toList(growable: false);
          for (final File f in settingsUiFiles) {
            final String src = f.readAsStringSync();
            expect(
              src.contains('AnonymousTelemetryHeartbeatService') ||
                  src.contains('telemetryEnabled') ||
                  src.contains('disableTelemetry'),
              isFalse,
              reason: '${f.path} 严禁提供匿名日活心跳关闭开关',
            );
          }
        },
      );
    },
  );
}

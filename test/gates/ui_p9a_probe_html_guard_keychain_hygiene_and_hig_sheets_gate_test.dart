import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/bootstrap/app_bootstrap_coordinator.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/platform/platform_port_registry.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/auth_onboarding/auth_onboarding.dart';
import 'package:fortuneboot/features/bills/bills.dart';
import 'package:fortuneboot/features/dictionaries/dictionaries.dart';
import 'package:fortuneboot/features/stats_insights/stats_insights.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

const String _kP9aCertSha256 =
    '3083b59434de529af7d3cb746f3725762d7544064f4c26da147ac7580b0e24fe';

const String _kP9aCertPem = '''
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

const String _kP9aCertKeyPem = '''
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

const String _kP9aRsaBareBase64Pub =
    'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAriZVDS9i/C2bz84EWFoA'
    'Ksda6K4fC30nsYrMKYPoQveyiLq3y7kRvFqyqXir8H7mvXqjK5m5knek/ikP3SnE'
    'sqlxrTLvT//h1raUjzNyGlxkYH4EZOEwfvzh/Y9LPWkdaMnlDhVKoHRPi1mzZzIy'
    'Lg80dPNSoC/aws/EtzHojefUoVBDzA+58n3z4K7rH2R2uLalVNfEIG+hD59ehJP1'
    'VZFBKzHXEJ/rQCMqEYZ8AS+2hPboph74quMJP7NcASec3RnGvJWzOutCSeINfkCQ'
    'C1588C4GEVIA/ASMflEcgz53slo5yGvJ0gpZwGQQSSEl9nLGAm+lhpKsPkD6Cmao'
    'yQIDAQAB';

const String _kVueSpaIndexHtml = '''
<!DOCTYPE html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>FortuneBoot Web Frontend</title>
  </head>
  <body>
    <div id="app"></div>
    <script type="module" src="/assets/index-D9f2A.js"></script>
  </body>
</html>''';

final RegExp _kCjkRegex = RegExp(r'[\u4e00-\u9fff]');

SecurityContext _buildP9aServerSecurityContext() {
  return SecurityContext()
    ..useCertificateChainBytes(utf8.encode(_kP9aCertPem))
    ..usePrivateKeyBytes(utf8.encode(_kP9aCertKeyPem));
}

String _buildP9aJwt(int userId) {
  final String header = base64Url
      .encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'))
      .replaceAll('=', '');
  final String payload = base64Url
      .encode(
        utf8.encode(
          jsonEncode(<String, Object?>{
            'sub': '$userId',
            'userId': userId,
            'exp': 4102444800,
          }),
        ),
      )
      .replaceAll('=', '');
  return '$header.$payload.sig_ui_p9a';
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
  required InMemorySecureVault vault,
  required InMemoryLegacyPreferencesDriver prefsDriver,
  InMemoryLegacyVerifierDriver? verifierDriver,
}) {
  return PlatformPortRegistry(
    secureVault: vault,
    biometric: const _NoopBiometricPort(),
    screenProtection: _NoopScreenProtectionPort(),
    filePicker: const _NoopFilePickerPort(),
    imageSave: const _NoopImageSavePort(),
    documentExport: const _NoopDocumentExportPort(),
    ohosSnapshotBridge: OhosDesktopSnapshotBridge(
      isOhosPlatformOverride: false,
    ),
    legacyPreferencesDriver: prefsDriver,
    legacyVerifierDriver: verifierDriver ?? InMemoryLegacyVerifierDriver(),
  );
}

class _P9aNetworkHarness {
  _P9aNetworkHarness()
      : vault = InMemorySecureVault(),
        prefsDriver = InMemoryLegacyPreferencesDriver(
          initialValues: <String, Object?>{
            LegacyStorageKeys.v2InstallMarker: true,
          },
        ),
        activeScopeCubit = ActiveScopeCubit(),
        amountMaskCubit = AmountMaskCubit(),
        modalHostCubit = BusinessModalHostCubit() {
    pinStore = TrustedCertFingerprintStore(secureVault: vault);
    clockTracker = TrustedServerClockTracker(monotonicMillisProvider: () => 0);
    tlsFactory = TofuTlsHttpClientFactory(
      pinStore: pinStore,
      dnsLookup: (_) async => <InternetAddress>[InternetAddress.loopbackIPv4],
    );
    sessionVault = ActiveSessionVault(secureVault: vault);
    outboxStore = ServerRevocationOutboxStore(
      secureVault: vault,
      tlsClientFactory: tlsFactory,
      clockTracker: clockTracker,
    );
  }

  final InMemorySecureVault vault;
  final InMemoryLegacyPreferencesDriver prefsDriver;
  final ActiveScopeCubit activeScopeCubit;
  final AmountMaskCubit amountMaskCubit;
  final BusinessModalHostCubit modalHostCubit;
  late final TrustedCertFingerprintStore pinStore;
  late final TrustedServerClockTracker clockTracker;
  late final TofuTlsHttpClientFactory tlsFactory;
  late final ActiveSessionVault sessionVault;
  late final ServerRevocationOutboxStore outboxStore;
  final Map<String, FortuneApiClient> _clients = <String, FortuneApiClient>{};

  FortuneApiClient clientFor(ServerOriginKey origin) {
    final String key = '${origin.originId}::${origin.apiPrefix}';
    return _clients.putIfAbsent(
      key,
      () => FortuneApiClient(
        origin: origin,
        tlsClientFactory: tlsFactory,
        activeSessionVault: sessionVault,
        outboxStore: outboxStore,
        clockTracker: clockTracker,
        scopeReader: activeScopeCubit,
      ),
    );
  }

  AuthOnboardingCubit buildAuthCubit() {
    return AuthOnboardingCubit(
      apiService: AuthOnboardingApiService(
        apiClientResolver: clientFor,
        tlsClientFactory: tlsFactory,
        activeSessionVault: sessionVault,
        outboxStore: outboxStore,
        activeScopeCubit: activeScopeCubit,
        secureVault: vault,
      ),
      historyStore: ServerHistoryStore(preferencesDriver: prefsDriver),
      pinStore: pinStore,
      outboxStore: outboxStore,
      activeScopeCubit: activeScopeCubit,
      modalHostCubit: modalHostCubit,
    );
  }

  Future<void> dispose() async {
    for (final FortuneApiClient c in _clients.values) {
      c.close(force: true);
    }
    _clients.clear();
    await modalHostCubit.close();
    await amountMaskCubit.close();
    await activeScopeCubit.close();
    await sessionVault.dispose();
  }
}

Widget _buildLocalizedStage({
  required Widget child,
  required ActiveScopeCubit activeScopeCubit,
  required AmountMaskCubit amountMaskCubit,
  required BusinessModalHostCubit modalHostCubit,
  AccountsCubit? accountsCubit,
  BillsStreamCubit? billsStreamCubit,
  StatsInsightsCubit? statsInsightsCubit,
  Locale locale = const Locale('zh', 'CN'),
  HigTypographyScale? scaleOverride,
}) {
  return MultiBlocProvider(
    providers: <BlocProvider<dynamic>>[
      BlocProvider<ActiveScopeCubit>.value(value: activeScopeCubit),
      BlocProvider<AmountMaskCubit>.value(value: amountMaskCubit),
      BlocProvider<BusinessModalHostCubit>.value(value: modalHostCubit),
      if (accountsCubit != null)
        BlocProvider<AccountsCubit>.value(value: accountsCubit),
      if (billsStreamCubit != null)
        BlocProvider<BillsStreamCubit>.value(value: billsStreamCubit),
      if (statsInsightsCubit != null)
        BlocProvider<StatsInsightsCubit>.value(value: statsInsightsCubit),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: buildFortuneThemeData(brightness: Brightness.light),
      builder: (BuildContext context, Widget? navigatorChild) {
        final MediaQueryData mq = MediaQuery.of(context);
        return MediaQuery(
          data: scaleOverride == null
              ? mq
              : mq.copyWith(textScaler: scaleOverride),
          child: navigatorChild ?? const SizedBox.shrink(),
        );
      },
      home: Scaffold(body: child),
    ),
  );
}

List<String> _collectAllVisibleTexts(WidgetTester tester) {
  final List<String> results = <String>[];
  for (final Text t in tester.widgetList<Text>(find.byType(Text))) {
    final String s = (t.data ?? t.textSpan?.toPlainText() ?? '').trim();
    if (s.isNotEmpty) {
      results.add(s);
    }
  }
  return results;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('UI-P9A Gate #33: 探针防 HTML 倾泻与自动前缀发现、iOS 重装钥匙串净化、果味详情 Sheet 与单行自适应金额门禁', () {
    HttpOverrides? savedOverrides;

    setUp(() {
      savedOverrides = HttpOverrides.current;
      HttpOverrides.global = null;
    });

    tearDown(() {
      HttpOverrides.global = savedOverrides;
    });

    test(
      '1. [修复 1 & G-M1-04] 防 HTML 源码倾泻、连接失败温和双语提示、留空前缀自动探测 /prod-api 与 /api，且未钉扎自签 TLS 维持 0 HTTP 字节',
      () async {
        final _P9aNetworkHarness net = _P9aNetworkHarness();
        String activeBackendMountPrefix = '/prod-api';
        bool pureHtmlFrontendMode = false;
        int observedHttpRequests = 0;

        final HttpServer server = await HttpServer.bindSecure(
          InternetAddress.loopbackIPv4,
          0,
          _buildP9aServerSecurityContext(),
        );
        server.listen((HttpRequest req) async {
          observedHttpRequests += 1;
          final String p = req.uri.path;
          if (pureHtmlFrontendMode) {
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.contentType = ContentType.html
              ..write(_kVueSpaIndexHtml);
            await req.response.close();
            return;
          }

          if (p == '$activeBackendMountPrefix/getApiVersion') {
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.contentType = ContentType.json
              ..write('{"code":0,"data":"1.9.0"}');
          } else if (p == '$activeBackendMountPrefix/getConfig') {
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.contentType = ContentType.json
              ..write(
                '{"code":0,"data":{"isCaptchaOn":false,"registerEnabled":true,'
                '"passwordRsaTransportSupported":true,"serverTimezone":"Asia/Shanghai"}}',
              );
          } else if (p == '$activeBackendMountPrefix/getIcp') {
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.contentType = ContentType.json
              ..write('{"code":0,"data":""}');
          } else if (p == '$activeBackendMountPrefix/getRsaPublicKey') {
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.contentType = ContentType.json
              ..write('{"code":0,"data":"$_kP9aRsaBareBase64Pub"}');
          } else if (!p.startsWith('/prod-api/') && !p.startsWith('/api/')) {
            // 模拟标准 Nginx + Vue SPA 部署：根路径未命中 API 时 fallback 返回 HTTP 200 index.html
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.contentType = ContentType.html
              ..write(_kVueSpaIndexHtml);
          } else {
            req.response
              ..statusCode = HttpStatus.notFound
              ..headers.contentType = ContentType.json
              ..write('{"code":404,"msg":"Not Found"}');
          }
          await req.response.close();
        });

        final AuthOnboardingCubit cubit = net.buildAuthCubit();
        addTearDown(() async {
          await cubit.close();
          await net.dispose();
          await server.close(force: true);
        });

        final String serverBaseUrl = 'https://127.0.0.1:${server.port}';

        // (1A) G-M1-04 红线核验：未钉扎自签 TLS 首次连接，进入 Stage 0 纯 TLS 握手提取指纹，HTTP 请求数严格为 0！
        await cubit.connectAndProbeServer(
          overrideUrl: serverBaseUrl,
          overrideApiPrefix: '',
        );
        expect(observedHttpRequests, equals(0));
        expect(cubit.state.stage0PendingPinProbe, isNotNull);
        expect(
          cubit.state.stage0PendingPinProbe!.sha256Fingerprint,
          equals(_kP9aCertSha256),
        );

        // (1B) 完成 64 位指纹钉扎后留空前缀自动识别：根路径 "" 返回 Vue HTML -> 自动命中并采纳 /prod-api！
        await cubit.commitOutOfBandPinAndRunStage1(_kP9aCertSha256);
        expect(cubit.state.viewStep, equals(AuthOnboardingViewStep.login));
        expect(cubit.state.connectedOrigin?.apiPrefix, equals('/prod-api'));
        expect(cubit.state.apiPrefixInput, equals('/prod-api'));
        expect(cubit.state.historyNodes.first.apiPrefix, equals('/prod-api'));

        // (1C) 切换反向代理挂载至 /api（"" 返回 HTML，/prod-api 返回 404，/api 返回 1.9.0）-> 自动命中并采纳 /api！
        activeBackendMountPrefix = '/api';
        cubit.navigateToServerConnection();
        await cubit.connectAndProbeServer(
          overrideUrl: serverBaseUrl,
          overrideApiPrefix: '',
        );
        expect(cubit.state.viewStep, equals(AuthOnboardingViewStep.login));
        expect(cubit.state.connectedOrigin?.apiPrefix, equals('/api'));
        expect(cubit.state.apiPrefixInput, equals('/api'));

        // (1D) 纯网页前端地址（所有路径均返回 <!DOCTYPE html>...）：绝不打印任何 HTML 源码或异常类名，双语提示精准温和！
        pureHtmlFrontendMode = true;
        cubit.navigateToServerConnection();
        await cubit.connectAndProbeServer(
          overrideUrl: serverBaseUrl,
          overrideApiPrefix: '',
        );
        final String htmlErrZh = cubit.state.errorMessage ?? '';
        expect(
          htmlErrZh,
          equals('该地址返回的是网页前端而非后端接口，请检查地址或填写接口路径前缀（如 /prod-api）'),
        );
        expect(htmlErrZh.contains('<!DOCTYPE'), isFalse);
        expect(htmlErrZh.contains('<html'), isFalse);
        expect(htmlErrZh.contains('DioException'), isFalse);
        expect(
          AppLocalizations.translateDynamicMessage(
            htmlErrZh,
            'en',
          ),
          equals(
            'This URL returned a web page instead of the API service. Check the URL or enter an API path prefix (e.g. /prod-api).',
          ),
        );

        // (1E) 连接拒绝 / 不可达端口：0 DioException、0 SocketException、0 堆栈，双语温和提示
        final ServerSocket ephemeral =
            await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
        final int closedPort = ephemeral.port;
        await ephemeral.close();

        await net.pinStore.savePinAndVerifyReadback(
          origin: ServerOriginKey.fromHostPort(
            host: '127.0.0.1',
            port: closedPort,
          ),
          sha256Fingerprint: _kP9aCertSha256,
        );
        await cubit.connectAndProbeServer(
          overrideUrl: 'https://127.0.0.1:$closedPort',
          overrideApiPrefix: '',
        );
        final String netErrZh = cubit.state.errorMessage ?? '';
        expect(
          netErrZh,
          equals('无法连接到服务器，请检查网络连接或确认服务器地址是否正确'),
        );
        expect(netErrZh.contains('DioException'), isFalse);
        expect(netErrZh.contains('SocketException'), isFalse);
        expect(
          AppLocalizations.translateDynamicMessage(
            netErrZh,
            'en',
          ),
          equals(
            'Unable to reach the server. Please check your network or verify the server URL.',
          ),
        );
      },
    );

    testWidgets(
      '2. [修复 2 & 修复 3] iOS 卸载重装空白 SharedPreferences 自动净化孤儿 Keychain、旧版升级保留 G-M1-03 迁移、显式 Material 消灭黄线、>=44pt 关闭按钮、HTTPS 握手后即刻消隐与官方演示站一键入口',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // ── (2A) 模拟 iOS 卸载重装：SharedPreferences 完全空白，但 Keychain 残留上一轮卸载遗留的 COMPLETED 日志与 pending HTTP 会话 ──
        final InMemorySecureVault orphanedKeychain = InMemorySecureVault();
        await orphanedKeychain.write(
          namespace: VaultNamespace.migrationJournal,
          key: LegacyStorageKeys.v3MigrationJournalKey,
          value: const MigrationJournalV1(
            stage: MigrationStage.completed,
          ).toJsonString(),
        );
        await orphanedKeychain.write(
          namespace: VaultNamespace.activeSession,
          key: LegacyStorageKeys.v3PendingHttpsUpgradeSession,
          value: '{"host":"192.168.1.88","port":"8080","jwt":"stale_jwt"}',
        );
        await ActiveSessionVault(secureVault: orphanedKeychain).establishSession(
          serverId: 'http://192.168.1.88:8080',
          serverBaseUrl: 'http://192.168.1.88:8080',
          userId: 99,
          jwtToken: _buildP9aJwt(99),
        );

        final InMemoryLegacyPreferencesDriver freshReinstallPrefs =
            InMemoryLegacyPreferencesDriver();
        final AppBootstrapResult reinstallBoot = (await tester.runAsync(
          () => AppBootstrapCoordinator(
            autoHydrateScopeOnSession: false,
            ports: _buildTestPortRegistry(
              vault: orphanedKeychain,
              prefsDriver: freshReinstallPrefs,
            ),
          ).bootstrap(),
        ))!;
        addTearDown(reinstallBoot.dispose);

        expect(
          await freshReinstallPrefs.readBool(LegacyStorageKeys.v2InstallMarker),
          isTrue,
        );
        expect(reinstallBoot.legacyHttpUpgradeState, isNull);
        expect(
          await orphanedKeychain.read(
            namespace: VaultNamespace.activeSession,
            key: LegacyStorageKeys.v3PendingHttpsUpgradeSession,
          ),
          isNull,
        );
        expect(
          reinstallBoot.activeSessionVault.currentRecord.hasActiveJwt,
          isFalse,
        );

        await tester.pumpWidget(FortuneApp.fromBootstrap(reinstallBoot));
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey<String>('legacy_http_upgrade_required_banner'),
          ),
          findsNothing,
        );

        // ── (2B / 修复 3) 验证服务器地址默认演示站提示、留空点击温和引导文案与一键连接演示站卡片 ──
        final Finder urlFieldFinder =
            find.byKey(const ValueKey<String>('auth_endpoint_url_field'));
        expect(urlFieldFinder, findsOneWidget);
        expect(find.text('https://demo.fortuneboot.com'), findsOneWidget);
        expect(
          find.text('暂无私有服务器？一键体验官方演示站 (demo.fortuneboot.com) ›'),
          findsOneWidget,
        );
        final Finder demoQuickBtn = find.byKey(
          const ValueKey<String>('auth_connect_official_demo_btn'),
        );
        expect(demoQuickBtn, findsOneWidget);
        expect(tester.getSize(demoQuickBtn).height, greaterThanOrEqualTo(44.0));

        // 未输入任何地址直接点击「连接服务器」-> 温和双语引导提示
        await tester.tap(
          find.byKey(const ValueKey<String>('auth_probe_connect_btn')),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('请输入服务器地址，或连接官方演示站 https://demo.fortuneboot.com'),
          findsOneWidget,
        );

        // ── (2C) 模拟 G-M1-03 真实 v1 覆盖升级（SharedPreferences 含旧版 http:// 键 + 混合历史列表）：迁移正常保留、横幅包裹在 Material 内、点 ✕ 永久关闭且历史列表剔除 http:// ──
        final InMemorySecureVault upgradeVault = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver legacyUpgradePrefs =
            InMemoryLegacyPreferencesDriver(
          initialValues: <String, Object?>{
            LegacyStorageKeys.legacyBaseUrlProtocol: 'http',
            LegacyStorageKeys.legacyBaseUrlDomain: '192.168.31.10',
            LegacyStorageKeys.legacyBaseUrlPort: '8080',
            LegacyStorageKeys.legacyServerUrlHistory: jsonEncode(<String>[
              'http://192.168.31.10:8080',
              'http://legacy.lan:8080/prod-api',
              'https://demo.fortuneboot.com:443/prod-api',
            ]),
          },
        );
        final AppBootstrapResult upgradeBoot = (await tester.runAsync(
          () => AppBootstrapCoordinator(
            autoHydrateScopeOnSession: false,
            ports: _buildTestPortRegistry(
              vault: upgradeVault,
              prefsDriver: legacyUpgradePrefs,
            ),
          ).bootstrap(),
        ))!;
        addTearDown(upgradeBoot.dispose);

        expect(upgradeBoot.legacyHttpUpgradeState, isNotNull);
        // ServerHistoryStore 已彻底剔除所有 http:// 记录，仅保留 https:// 节点
        expect(upgradeBoot.authOnboardingCubit.state.historyNodes, hasLength(1));
        expect(
          upgradeBoot.authOnboardingCubit.state.historyNodes.single.baseUrl,
          startsWith('https://demo.fortuneboot.com'),
        );

        await tester.pumpWidget(FortuneApp.fromBootstrap(upgradeBoot));
        await tester.pumpAndSettle();

        final Finder bannerFinder = find.byKey(
          const ValueKey<String>('legacy_http_upgrade_required_banner'),
        );
        expect(bannerFinder, findsOneWidget);
        // 核验横幅具备显式 Material 祖先（彻底消灭黄色双下划线！）
        final BuildContext bannerCtx = tester.element(bannerFinder);
        expect(Material.maybeOf(bannerCtx), isNotNull);

        // 核验右上角 ✕ 关闭按钮尺寸 >= 44x44pt，点击后立即消失并永久清除存储标记
        final Finder dismissBtn = find.byKey(
          const ValueKey<String>('legacy_http_upgrade_dismiss_btn'),
        );
        expect(dismissBtn, findsOneWidget);
        final Size dismissSize = tester.getSize(dismissBtn);
        expect(dismissSize.width, greaterThanOrEqualTo(44.0));
        expect(dismissSize.height, greaterThanOrEqualTo(44.0));

        await tester.runAsync(() async {
          await tester.tap(dismissBtn);
        });
        await tester.pumpAndSettle();
        expect(bannerFinder, findsNothing);
        expect(
          await upgradeVault.read(
            namespace: VaultNamespace.activeSession,
            key: LegacyStorageKeys.v3PendingHttpsUpgradeSession,
          ),
          isNull,
        );

        // ── (2D) 验证已建立有效 HTTPS 登录会话时，顶层旧 HTTP 警告横幅自动彻底消隐（绝不挂在已登录资产首页头顶） ──
        final InMemorySecureVault autoHideVault = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver autoHidePrefs =
            InMemoryLegacyPreferencesDriver(
          initialValues: <String, Object?>{
            LegacyStorageKeys.legacyBaseUrlProtocol: 'http',
            LegacyStorageKeys.legacyBaseUrlDomain: '10.0.0.5',
            LegacyStorageKeys.legacyBaseUrlPort: '8080',
          },
        );
        final AppBootstrapResult autoHideBoot = (await tester.runAsync(
          () => AppBootstrapCoordinator(
            autoHydrateScopeOnSession: false,
            ports: _buildTestPortRegistry(
              vault: autoHideVault,
              prefsDriver: autoHidePrefs,
            ),
          ).bootstrap(),
        ))!;
        addTearDown(autoHideBoot.dispose);

        await tester.pumpWidget(FortuneApp.fromBootstrap(autoHideBoot));
        await tester.pumpAndSettle();
        expect(bannerFinder, findsOneWidget);

        // 一旦用户完成 HTTPS 登录建立认证会话 -> 横幅在同一帧自动消失！
        autoHideBoot.activeScopeCubit.establishAuthenticatedSession(
          serverId: 'https://demo.fortuneboot.com:443',
          userId: 101,
          username: 'demo',
          apiPrefix: '/prod-api',
        );
        await tester.pumpAndSettle();
        expect(bannerFinder, findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      '3. [修复 4 & 修复 5] 资产卡片与主流水卡片 0 处右侧多余 ⋯、点击整卡弹出四层 Apple HIG 账户详情 Sheet（100% 满宽对称按钮 + 人民币/¥ 人性化币种 + hideAmounts 零泄漏）',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        late final _P9aNetworkHarness net;
        late final HttpServer server;
        late final AccountsCubit accountsCubit;
        late final BillsStreamCubit billsCubit;
        await tester.runAsync(() async {
          net = _P9aNetworkHarness();
          server = await HttpServer.bindSecure(
            InternetAddress.loopbackIPv4,
            0,
            _buildP9aServerSecurityContext(),
          );
          server.listen((HttpRequest req) async {
            await req.drain<void>();
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.contentType = ContentType.json
              ..headers.set(
                HttpHeaders.dateHeader,
                HttpDate.format(DateTime.utc(2026, 12, 28, 12)),
              );
            switch (req.uri.path) {
              case '/fortune/account/getPage':
                final bool isRec =
                    req.uri.queryParameters['recycleBin'] == 'true';
                req.response.write(
                  jsonEncode(<String, Object?>{
                    'code': 0,
                    'data': <String, Object?>{
                      'rows': isRec
                          ? const <Object?>[]
                          : <Map<String, Object?>>[
                              <String, Object?>{
                                'accountId': 101,
                                'groupId': 1,
                                'accountName': '中国农业银行工资储蓄卡',
                                'accountType': 1,
                                'currencyCode': 'CNY',
                                'balance': 3935250.00,
                                'initialBalance': 500000.00,
                                'cardNo': '6228 **** 8899',
                                'icon': 'abc',
                                'include': true,
                                'enable': true,
                                'canExpense': true,
                                'canIncome': true,
                                'canTransferOut': true,
                                'canTransferIn': true,
                                'remark': '主力家庭工资卡',
                              },
                              <String, Object?>{
                                'accountId': 102,
                                'groupId': 1,
                                'accountName': '招商银行百夫长信用卡',
                                'accountType': 2,
                                'currencyCode': 'USD',
                                'balance': -1280.50,
                                'initialBalance': 0,
                                'creditLimit': 20000.00,
                                'billDay': '5',
                                'repayDay': '23',
                                'apr': 18.25,
                                'icon': 'cmb',
                                'include': true,
                                'enable': true,
                              },
                            ],
                      'total': isRec ? 0 : 2,
                    },
                  }),
                );
              case '/fortune/include/1/getFortuneAssetsLiabilities':
                req.response.write(
                  '{"code":0,"data":{"totalAssets":3935250.00,"totalLiabilities":9280.50,"netAssets":3925969.50}}',
                );
              case '/fortune/bill/getPage':
                req.response.write(
                  jsonEncode(<String, Object?>{
                    'code': 0,
                    'data': <String, Object?>{
                      'rows': <Map<String, Object?>>[
                        <String, Object?>{
                          'billId': 501,
                          'bookId': 1,
                          'title': '盒马鲜生家庭采购',
                          'billType': 1,
                          'amount': 328.60,
                          'convertedAmount': 328.60,
                          'currencyCode': 'CNY',
                          'accountId': 101,
                          'accountName': '中国农业银行工资储蓄卡',
                          'tradeTime': '2026-12-28 18:20:00',
                          'confirm': true,
                          'include': true,
                          'hasFile': false,
                          'categoryAmountPair': <Map<String, Object?>>[
                            <String, Object?>{
                              'categoryId': 11,
                              'categoryName': '餐饮食材',
                              'amount': 328.60,
                            },
                          ],
                        },
                      ],
                      'total': 1,
                    },
                  }),
                );
              default:
                req.response.write('{"code":0,"data":[]}');
            }
            await req.response.close();
          });

          final ServerOriginKey origin = ServerOriginKey.fromHostPort(
            host: '127.0.0.1',
            port: server.port,
          );
          await net.pinStore.savePinAndVerifyReadback(
            origin: origin,
            sha256Fingerprint: _kP9aCertSha256,
          );
          await net.sessionVault.establishSession(
            serverId: origin.originId,
            serverBaseUrl: origin.originUrl,
            userId: 1,
            jwtToken: _buildP9aJwt(1),
          );
          net.activeScopeCubit.establishAuthenticatedSession(
            serverId: origin.originId,
            userId: 1,
            username: 'arch',
            groupId: 1,
            bookId: 1,
            groupRole: GroupRole.owner,
          );

          final FortuneApiClient apiClient = net.clientFor(origin);
          final AccountsApiService accountsApi = AccountsApiService(
            apiClientProvider: () => apiClient,
          );
          accountsCubit = AccountsCubit(
            apiService: accountsApi,
            activeScopeCubit: net.activeScopeCubit,
            modalHostCubit: net.modalHostCubit,
          );
          final DictionariesApiService dictApi = DictionariesApiService(
            apiClientProvider: () => apiClient,
          );
          final BillsApiService billsApi = BillsApiService(
            apiClientProvider: () => apiClient,
          );
          billsCubit = BillsStreamCubit(
            apiService: billsApi,
            activeScopeCubit: net.activeScopeCubit,
            dictionariesLookupPort: dictApi,
            accountsLookupPort: accountsApi,
            receiptOwnerCubit: ReceiptOwnerCubit(),
            coordinationCubit: BillStreamCoordinationCubit(),
            modalHostCubit: net.modalHostCubit,
            autoLoadOnInit: false,
          );
          await accountsCubit.loadAccountsForCurrentGroup();
          await billsCubit.loadFirstPage();
        });
        addTearDown(() => tester.runAsync(() async {
          await billsCubit.close();
          await accountsCubit.close();
          await net.dispose();
          await server.close(force: true);
        }));

        // ── (3A) 核验资产中心：行内 0 处 `⋯`、人性化币种名称与货币符号、点击整卡弹出四层 Apple HIG 详情 Sheet ──
        await tester.pumpWidget(
          _buildLocalizedStage(
            activeScopeCubit: net.activeScopeCubit,
            amountMaskCubit: net.amountMaskCubit,
            modalHostCubit: net.modalHostCubit,
            accountsCubit: accountsCubit,
            child: AccountsCenterView(
              cubit: accountsCubit,
              autoLoadOnMount: false,
            ),
          ),
        );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 220)));
      await tester.pump();
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('account_more_actions_btn_101')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('account_more_actions_btn_102')),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('account_card_101')),
            matching: find.byIcon(Icons.more_horiz_rounded),
          ),
          findsNothing,
        );

        // 告别生硬裸 CNY：显示「分组净资产总览 · 人民币」、「人民币 · 活期账户」、「¥ 3,935,250.00」与「$ 1,280.50」
        expect(find.text('分组净资产总览 · 人民币'), findsOneWidget);
        expect(find.text('分组净资产总览 (CNY)'), findsNothing);
        expect(find.textContaining('人民币 · 活期账户'), findsOneWidget);
        expect(find.textContaining('美元 · 信用账户'), findsOneWidget);
        expect(find.textContaining('CNY ·'), findsNothing);
        expect(find.text('¥ 3,935,250.00'), findsWidgets);
        expect(find.text('CNY 3,935,250.00'), findsNothing);

        // 点击整张账户卡片 #101 -> 弹出四层 Apple HIG 详情 Sheet
        await tester.tap(
          find.byKey(const ValueKey<String>('account_card_101')),
        );
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 220)));
      await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('account_detail_grouped_sheet_101'),
          ),
          findsOneWidget,
        );
        expect(find.text('账户详情'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('account_detail_hero_card_101')),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('account_detail_attributes_card_101'),
          ),
          findsOneWidget,
        );
        expect(find.text('人民币 (CNY)'), findsOneWidget);
        expect(
          find.byKey(
            const ValueKey<String>('account_detail_switches_card_101'),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('account_switch_include_101')),
          findsOneWidget,
        );

        // 滚到底部核验第四层 100% 满宽对称双按钮（左 [余额校准] 50pt + 右 [编辑账户] 50pt 等宽零右侧空白）与独立 48pt 红色 [移入回收站] 卡
        final Finder sheetScroll = find.descendant(
          of: find.byKey(
            const ValueKey<String>('account_detail_grouped_sheet_101'),
          ),
          matching: find.byType(SingleChildScrollView),
        );
        await tester.drag(sheetScroll, const Offset(0, -360));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 220)));
      await tester.pumpAndSettle();

        final Finder adjustBtn =
            find.byKey(const ValueKey<String>('account_adjust_btn_101'));
        final Finder editBtn =
            find.byKey(const ValueKey<String>('account_edit_btn_101'));
        final Finder recycleBtn =
            find.byKey(const ValueKey<String>('account_recycle_btn_101'));
        expect(adjustBtn, findsOneWidget);
        expect(editBtn, findsOneWidget);
        expect(recycleBtn, findsOneWidget);

        final Rect adjustRect = tester.getRect(adjustBtn);
        final Rect editRect = tester.getRect(editBtn);
        final Rect recycleRect = tester.getRect(recycleBtn);
        expect(adjustRect.height, equals(50.0));
        expect(editRect.height, equals(50.0));
        expect((adjustRect.width - editRect.width).abs(), lessThan(0.5));
        expect(editRect.right, closeTo(390.0 - 16.0, 0.5));
        expect(recycleRect.height, equals(48.0));
        expect(recycleRect.width, closeTo(390.0 - 32.0, 0.5));

        // 开启 hideAmounts == true：详情 Sheet 与底层卡片所有真实金额 100% 零泄漏！
        net.amountMaskCubit.setHideAmounts(true);
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 220)));
      await tester.pumpAndSettle();
        for (final String text in _collectAllVisibleTexts(tester)) {
          expect(text.contains('3,935,250'), isFalse);
          expect(text.contains('500,000'), isFalse);
          expect(text.contains('1,280.50'), isFalse);
        }
        net.amountMaskCubit.setHideAmounts(false);
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 220)));
      await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('account_detail_close_btn_101')),
        );
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 220)));
      await tester.pumpAndSettle();

        // ── (3B) 核验主流水列表：行内 0 处 `⋯`，点击整条流水卡片直接打开账单详情 Sheet ──
        await tester.pumpWidget(
          _buildLocalizedStage(
            activeScopeCubit: net.activeScopeCubit,
            amountMaskCubit: net.amountMaskCubit,
            modalHostCubit: net.modalHostCubit,
            billsStreamCubit: billsCubit,
            child: BillsStreamScreen(
              cubit: billsCubit,
            ),
          ),
        );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 220)));
      await tester.pump();
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('bill_action_more_501')),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('bill_row_card_501')),
            matching: find.byIcon(Icons.more_horiz_rounded),
          ),
          findsNothing,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('bill_row_card_501')),
        );
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 220)));
      await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('bill_detail_hero_amount_501')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '4. [修复 6 & 第 31 套英文零汉字门禁] 洞察页三列百万级金额在 390x844 @ 1.0x 单行不劈裂 (¥/-¥ 不断行)，3.0x 超大字阶自动切单列满宽 0 溢出，且 Locale("en") 0 汉字残留',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        late final _P9aNetworkHarness net;
        late final HttpServer server;
        late final StatsInsightsCubit statsCubit;
        late final AccountsCubit enAccountsCubit;
        late final AuthOnboardingCubit enAuthCubit;
        await tester.runAsync(() async {
          net = _P9aNetworkHarness();
          server = await HttpServer.bindSecure(
            InternetAddress.loopbackIPv4,
            0,
            _buildP9aServerSecurityContext(),
          );
          server.listen((HttpRequest req) async {
            await req.drain<void>();
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.contentType = ContentType.json
              ..headers.set(
                HttpHeaders.dateHeader,
                HttpDate.format(DateTime.utc(2026, 12, 28, 12)),
              );
            final String p = req.uri.path;
            if (p.contains('getFortuneAssetsLiabilities')) {
              req.response.write(
                '{"code":0,"data":{"totalAssets":3935250.00,"totalLiabilities":-712153.72,"netAssets":3223096.28}}',
              );
            } else if (p.contains('getCreditCardOverview')) {
              req.response.write(
                jsonEncode(<String, Object?>{
                  'code': 0,
                  'data': <Map<String, Object?>>[
                    <String, Object?>{
                      'accountId': 201,
                      'accountName': 'CMB Platinum Card',
                      'icon': 'cmb',
                      'creditLimit': 1250000.00,
                      'usedAmount': -712153.72,
                      'available': 537846.28,
                      'usageRate': 56.97,
                    },
                  ],
                }),
              );
            } else if (p == '/fortune/account/getPage') {
              req.response.write(
                '{"code":0,"data":{"rows":[],"total":0}}',
              );
            } else {
              req.response.write('{"code":0,"data":[]}');
            }
            await req.response.close();
          });

          final ServerOriginKey origin = ServerOriginKey.fromHostPort(
            host: '127.0.0.1',
            port: server.port,
          );
          await net.pinStore.savePinAndVerifyReadback(
            origin: origin,
            sha256Fingerprint: _kP9aCertSha256,
          );
          await net.sessionVault.establishSession(
            serverId: origin.originId,
            serverBaseUrl: origin.originUrl,
            userId: 1,
            jwtToken: _buildP9aJwt(1),
          );
          net.activeScopeCubit.establishAuthenticatedSession(
            serverId: origin.originId,
            userId: 1,
            username: 'arch',
            groupId: 1,
            bookId: 1,
            groupRole: GroupRole.owner,
          );

          final FortuneApiClient apiClient = net.clientFor(origin);
          statsCubit = StatsInsightsCubit(
            apiService: StatsInsightsApiService(
              apiClientProvider: () => apiClient,
            ),
            activeScopeCubit: net.activeScopeCubit,
            preferencesStore: StatsPreferencesStore(
              preferencesDriver: net.prefsDriver,
            ),
            modalHostCubit: net.modalHostCubit,
            autoLoadOnInit: false,
          );
          enAccountsCubit = AccountsCubit(
            apiService: AccountsApiService(apiClientProvider: () => apiClient),
            activeScopeCubit: net.activeScopeCubit,
            modalHostCubit: net.modalHostCubit,
          );
          enAuthCubit = net.buildAuthCubit();
          await statsCubit.refreshAllInsights();
          await enAccountsCubit.loadAccountsForCurrentGroup();
          statsCubit.switchSubViewTab(InsightsSubViewTab.deepReports);
        });
        addTearDown(() => tester.runAsync(() async {
          await enAuthCubit.close();
          await enAccountsCubit.close();
          await statsCubit.close();
          await net.dispose();
          await server.close(force: true);
        }));

        // ── (4A) 390x844 @ 1.0x：洞察资产页三列百万级金额严格单行不折行（高度 <= 26pt，绝不把 ¥ / −¥ 与数字劈裂成两行） ──
        await tester.pumpWidget(
          _buildLocalizedStage(
            activeScopeCubit: net.activeScopeCubit,
            amountMaskCubit: net.amountMaskCubit,
            modalHostCubit: net.modalHostCubit,
            statsInsightsCubit: statsCubit,
            child: StatsInsightsScreen(
              cubit: statsCubit,
            ),
          ),
        );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 220)));
      await tester.pump();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        for (final String targetAmount in <String>[
          '¥ 3,935,250.00',
          '−¥ 712,153.72',
          '¥ 3,223,096.28',
          '¥ 1,250,000.00',
          '¥ 537,846.28',
        ]) {
          final Finder f = find.text(targetAmount);
          expect(f, findsWidgets, reason: '未找到单行金额 $targetAmount');
          for (final Element el in f.evaluate()) {
            final Text textWidget = el.widget as Text;
            expect(textWidget.maxLines, equals(1));
            expect(textWidget.softWrap, isFalse);
            final Size renderedSize = tester.getSize(find.byWidget(textWidget));
            expect(
              renderedSize.height,
              lessThanOrEqualTo(26.0),
              reason: '$targetAmount 发生换行劈裂，渲染高度异常: $renderedSize',
            );
          }
        }

        // ── (4B) 390x844 @ 3.0x AX5 超大字阶 + Locale('en')：自动切换「左标签 — 右金额」单列满宽行，0px 溢出且 0 汉字残留 ──
        await tester.pumpWidget(
          _buildLocalizedStage(
            activeScopeCubit: net.activeScopeCubit,
            amountMaskCubit: net.amountMaskCubit,
            modalHostCubit: net.modalHostCubit,
            statsInsightsCubit: statsCubit,
            locale: const Locale('en'),
            scaleOverride: HigTypographyScale.ax3x,
            child: StatsInsightsScreen(
              cubit: statsCubit,
            ),
          ),
        );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 220)));
      await tester.pump();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final String s in _collectAllVisibleTexts(tester)) {
          expect(
            _kCjkRegex.hasMatch(s),
            isFalse,
            reason: 'Locale("en") StatsInsightsScreen 残留汉字: $s',
          );
        }

        // 核验 Locale('en') 下 AuthOnboardingScreen + 空输入提示 + LegacyHttpUpgradeBanner 0 汉字残留且 3.0x 0 溢出
        await enAuthCubit.connectAndProbeServer(overrideUrl: '');
        await tester.pumpWidget(
          _buildLocalizedStage(
            activeScopeCubit: net.activeScopeCubit,
            amountMaskCubit: net.amountMaskCubit,
            modalHostCubit: net.modalHostCubit,
            locale: const Locale('en'),
            scaleOverride: HigTypographyScale.ax3x,
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: AuthOnboardingScreen(cubit: enAuthCubit),
                ),
                const Positioned(
                  left: 16.0,
                  right: 16.0,
                  top: 16.0,
                  child: LegacyHttpUpgradeBanner(
                    upgradeState: LegacyHttpUpgradeRequiredState(
                      legacyHttpUrl: 'http://192.168.1.10:8080',
                      host: '192.168.1.10',
                      legacyPort: '8080',
                      suggestedHttpsUrl: 'https://192.168.1.10:8443',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 220)));
      await tester.pump();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.text(
            'Enter your server URL, or connect to the official demo https://demo.fortuneboot.com',
          ),
          findsOneWidget,
        );
        for (final String s in _collectAllVisibleTexts(tester)) {
          expect(
            _kCjkRegex.hasMatch(s),
            isFalse,
            reason: 'Locale("en") AuthOnboardingScreen / Banner 残留汉字: $s',
          );
        }

        // 核验 Locale('en') 下 AccountsCenterView（Group Net Worth · Chinese Yuan）0 汉字残留
        await tester.pumpWidget(
          _buildLocalizedStage(
            activeScopeCubit: net.activeScopeCubit,
            amountMaskCubit: net.amountMaskCubit,
            modalHostCubit: net.modalHostCubit,
            accountsCubit: enAccountsCubit,
            locale: const Locale('en'),
            child: AccountsCenterView(
              cubit: enAccountsCubit,
              autoLoadOnMount: false,
            ),
          ),
        );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 220)));
      await tester.pump();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Group Net Worth · Chinese Yuan'), findsOneWidget);
        for (final String s in _collectAllVisibleTexts(tester)) {
          expect(
            _kCjkRegex.hasMatch(s),
            isFalse,
            reason: 'Locale("en") AccountsCenterView 残留汉字: $s',
          );
        }
      },
    );
  });
}

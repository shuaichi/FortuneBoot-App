import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/app/shell/hig_shell_chrome.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

const String _kUiP12TlsCertPem = '''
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

const String _kUiP12TlsKeyPem = '''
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

SecurityContext _buildLoopbackServerTlsContext() {
  return SecurityContext()
    ..useCertificateChainBytes(utf8.encode(_kUiP12TlsCertPem))
    ..usePrivateKeyBytes(utf8.encode(_kUiP12TlsKeyPem));
}

class _RealIoHttpOverrides extends HttpOverrides {}

HttpClient _createTrustingLoopbackHttpClient() {
  return HttpOverrides.runWithHttpOverrides<HttpClient>(
    () {
      final SecurityContext clientCtx = SecurityContext()
        ..setTrustedCertificatesBytes(utf8.encode(_kUiP12TlsCertPem));
      return HttpClient(context: clientCtx);
    },
    _RealIoHttpOverrides(),
  );
}

class _FakeControllableUpdateTransport implements AppUpdateHttpTransport {
  _FakeControllableUpdateTransport({
    this.primaryHandler,
    this.streamFactory,
  });

  Future<String> Function(Uri uri, Duration timeout)? primaryHandler;
  Future<String> Function(Uri uri, Duration timeout)? fallbackHandler;
  Future<AppUpdateByteStreamResponse> Function(Uri uri)? streamFactory;

  int primaryCalls = 0;
  int fallbackCalls = 0;
  int downloadCalls = 0;
  final List<Uri> requestedUris = <Uri>[];

  @override
  Future<String> fetchJsonString(
    Uri uri, {
    required Duration timeout,
  }) {
    requestedUris.add(uri);
    if (uri.path.endsWith('app-version.json')) {
      primaryCalls += 1;
      final Future<String> Function(Uri, Duration)? handler = primaryHandler;
      if (handler == null) {
        return Future<String>.error(
          const HttpException('Primary source unavailable'),
        );
      }
      return handler(uri, timeout);
    }
    fallbackCalls += 1;
    final Future<String> Function(Uri, Duration)? handler = fallbackHandler;
    if (handler == null) {
      return Future<String>.error(
        const HttpException('Fallback source unavailable'),
      );
    }
    return handler(uri, timeout);
  }

  @override
  Future<AppUpdateByteStreamResponse> openApkDownloadStream(
    Uri uri, {
    required Duration connectTimeout,
  }) {
    downloadCalls += 1;
    requestedUris.add(uri);
    final Future<AppUpdateByteStreamResponse> Function(Uri)? factory =
        streamFactory;
    if (factory == null) {
      return Future<AppUpdateByteStreamResponse>.error(
        const HttpException('No download stream configured'),
      );
    }
    return factory(uri);
  }
}

Widget _wrapTestHost({
  required Widget child,
  ActiveScopeCubit? scopeCubit,
  AmountMaskCubit? maskCubit,
  AppLockController? appLockController,
  Locale locale = const Locale('zh', 'CN'),
  HigTypographyScale scale = HigTypographyScale.standard1x,
}) {
  final ActiveScopeCubit effectiveScope = scopeCubit ?? ActiveScopeCubit();
  final AmountMaskCubit effectiveMask = maskCubit ?? AmountMaskCubit();
  return MultiBlocProvider(
    providers: <BlocProvider<dynamic>>[
      BlocProvider<ActiveScopeCubit>.value(value: effectiveScope),
      BlocProvider<AmountMaskCubit>.value(value: effectiveMask),
      if (appLockController != null)
        BlocProvider<AppLockController>.value(value: appLockController),
    ],
    child: MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: buildFortuneThemeData(
        brightness: Brightness.light,
      ),
      builder: (BuildContext context, Widget? inner) {
        final MediaQueryData mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: scale),
          child: inner ?? const SizedBox.shrink(),
        );
      },
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(
    'UI-P12 Gate #37: 零第三方 Pub 依赖双源在线版本检测、纯 Dart 流式 SHA-256 防篡改安装、iOS/鸿蒙商店跳转与 v2.0.4 三端封版门禁',
    () {
      test(
        '1. 双源高可用切换（官网 JSON 5s 优先 -> GitHub Releases 自动兜底）、100% HTTPS 强制校验与零隐私头泄露',
        () async {
          expect(
            InAppUpdateService.defaultOfficialManifestUrl,
            equals('https://fortuneboot.com/app-version.json'),
          );
          expect(
            InAppUpdateService.canonicalGitHubOwnerRepo,
            equals('shuaichi/FortuneBoot-App'),
          );
          expect(
            InAppUpdateService.defaultGitHubReleasesLatestUrl,
            equals(
              'https://api.github.com/repos/shuaichi/FortuneBoot-App/releases/latest',
            ),
          );
          expect(
            InAppUpdateService.defaultPrimaryTimeout,
            equals(const Duration(seconds: 5)),
          );

          final List<Map<String, List<String>>> observedHeaders =
              <Map<String, List<String>>>[];
          final List<String> observedPaths = <String>[];
          bool failPrimary = false;
          bool downgradeRedirectToHttp = false;

          final HttpServer tlsServer = await HttpServer.bindSecure(
            InternetAddress.loopbackIPv4,
            0,
            _buildLoopbackServerTlsContext(),
          );
          addTearDown(() => tlsServer.close(force: true));

          final String baseHttps = 'https://127.0.0.1:${tlsServer.port}';
          final Uint8List sampleApkBytes =
              Uint8List.fromList(utf8.encode('fortuneboot-arm64-apk-v2.0.5'));
          final String sampleApkSha256 =
              PureDartSha256.hashBytesHex(sampleApkBytes);

          tlsServer.listen((HttpRequest req) async {
            final Map<String, List<String>> snapshot = <String, List<String>>{};
            req.headers.forEach((String name, List<String> values) {
              snapshot[name.toLowerCase()] = List<String>.from(values);
            });
            observedHeaders.add(snapshot);
            observedPaths.add(req.uri.toString());

            if (req.uri.path == '/app-version.json') {
              if (downgradeRedirectToHttp) {
                req.response.statusCode = HttpStatus.found;
                req.response.headers.set(
                  HttpHeaders.locationHeader,
                  'http://127.0.0.1:${tlsServer.port}/insecure.json',
                );
                await req.response.close();
                return;
              }
              if (failPrimary) {
                req.response.statusCode = HttpStatus.notFound;
                await req.response.close();
                return;
              }
              req.response.statusCode = HttpStatus.ok;
              req.response.headers.contentType = ContentType.json;
              req.response.write(
                jsonEncode(<String, Object?>{
                  'latestVersion': '2.0.5',
                  'minRequiredVersion': '2.0.0',
                  'releaseDate': '2026-12-30',
                  'releaseNotesZh': '主源秒开更新说明',
                  'releaseNotesEn': 'Official mirror release notes',
                  'androidApkUrl': '$baseHttps/downloads/app-v2.0.5.apk',
                  'androidApkSha256': sampleApkSha256,
                  'androidApkSizeBytes': sampleApkBytes.length,
                  'iosAppStoreUrl':
                      'itms-apps://itunes.apple.com/app/id6739988776',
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
                  'tag_name': 'v2.0.5',
                  'published_at': '2026-12-30T08:00:00Z',
                  'html_url':
                      'https://github.com/shuaichi/FortuneBoot-App/releases/tag/v2.0.5',
                  'body': 'GitHub 兜底发行说明\n修复若干问题',
                  'assets': <Map<String, Object?>>[
                    <String, Object?>{
                      'name': 'FortuneBoot-v2.0.5-x86_64.apk',
                      'size': 31000000,
                      'browser_download_url':
                          '$baseHttps/releases/download/v2.0.5/x86_64.apk',
                    },
                    <String, Object?>{
                      'name': 'FortuneBoot-v2.0.5-arm64-v8a.apk',
                      'size': sampleApkBytes.length,
                      'digest': 'sha256:$sampleApkSha256',
                      'browser_download_url':
                          '$baseHttps/releases/download/v2.0.5/arm64-v8a.apk',
                    },
                  ],
                }),
              );
              await req.response.close();
              return;
            }

            req.response.statusCode = HttpStatus.notFound;
            await req.response.close();
          });

          const DartIoAppUpdateHttpTransport realTransport =
              DartIoAppUpdateHttpTransport(
            httpClientFactory: _createTrustingLoopbackHttpClient,
          );
          final InAppUpdateService service = InAppUpdateService(
            transport: realTransport,
            officialManifestUrl: '$baseHttps/app-version.json',
            githubReleasesLatestUrl:
                '$baseHttps/repos/shuaichi/FortuneBoot-App/releases/latest',
          );

          // 1A) 主源正常：直接命中官网 JSON，零请求发往 GitHub 兜底源，且请求头 0 隐私字段泄露
          final AppUpdateCheckDecision primaryDecision =
              await service.checkVersion(manual: false);
          expect(primaryDecision.isSucceeded, isTrue);
          expect(primaryDecision.hasUpdate, isTrue);
          expect(
            primaryDecision.manifest?.source,
            equals(AppUpdateSourceKind.officialJson),
          );
          expect(primaryDecision.manifest?.latestVersion, equals('2.0.5'));
          expect(observedPaths, equals(<String>['/app-version.json']));
          expect(observedHeaders, hasLength(1));
          final Map<String, List<String>> sentHeaders = observedHeaders.single;
          expect(sentHeaders.containsKey('authorization'), isFalse);
          expect(sentHeaders.containsKey('cookie'), isFalse);
          expect(sentHeaders.containsKey('x-fortune-server'), isFalse);
          expect(sentHeaders.containsKey('x-user-id'), isFalse);
          expect(
            sentHeaders['user-agent']?.single,
            equals('FortuneBoot-App/2.0.4'),
          );

          // 1B) 主源 404/异常：无感自动切换 GitHub Releases 兜底，去前导 v 并优先匹配 arm64-v8a APK 与 sha256 digest
          failPrimary = true;
          final AppUpdateCheckDecision fallbackDecision =
              await service.checkVersion(manual: true);
          expect(fallbackDecision.isSucceeded, isTrue);
          expect(fallbackDecision.hasUpdate, isTrue);
          expect(
            fallbackDecision.manifest?.source,
            equals(AppUpdateSourceKind.githubReleasesFallback),
          );
          expect(fallbackDecision.manifest?.latestVersion, equals('2.0.5'));
          expect(fallbackDecision.manifest?.releaseDate, equals('2026-12-30'));
          expect(
            fallbackDecision.manifest?.androidApkUrl,
            equals('$baseHttps/releases/download/v2.0.5/arm64-v8a.apk'),
          );
          expect(
            fallbackDecision.manifest?.androidApkSha256,
            equals(sampleApkSha256),
          );

          // 1C) HTTPS 强制红线：302 重定向降级至 http://、明文 http:// 源或清单内明文 http:// APK 链接一律硬抛 EndpointSecurityException 阻断
          downgradeRedirectToHttp = true;
          failPrimary = false;
          final InAppUpdateService redirectDowngradeService =
              InAppUpdateService(
            transport: realTransport,
            officialManifestUrl: '$baseHttps/app-version.json',
            githubReleasesLatestUrl: '$baseHttps/nonexistent-fallback',
          );
          await expectLater(
            () => redirectDowngradeService.checkVersion(manual: true),
            throwsA(
              isA<EndpointSecurityException>().having(
                (EndpointSecurityException e) => e.reason,
                'reason',
                EndpointBlockReason.blockedPlaintextHttp,
              ),
            ),
          );

          final InAppUpdateService plainHttpService = InAppUpdateService(
            transport: realTransport,
            officialManifestUrl: 'http://fortuneboot.com/app-version.json',
          );
          await expectLater(
            () => plainHttpService.checkVersion(manual: true),
            throwsA(
              isA<EndpointSecurityException>().having(
                (EndpointSecurityException e) => e.reason,
                'reason',
                EndpointBlockReason.blockedPlaintextHttp,
              ),
            ),
          );

          expect(
            () => AppReleaseManifest.fromOfficialJson(
              const <String, Object?>{
                'latestVersion': '2.0.6',
                'androidApkUrl': 'http://fortuneboot.com/insecure.apk',
              },
            ),
            throwsA(isA<EndpointSecurityException>()),
          );
        },
      );

      test(
        '2. 纯 Dart FIPS 180-4 流式 SHA-256 标准向量、严谨 SemVer 比对、24h 稍后与跳过版本节流及手动绕过',
        () async {
          expect(
            PureDartSha256.hashBytesHex(const <int>[]),
            equals(
              'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
            ),
          );
          expect(
            PureDartSha256.hashBytesHex(utf8.encode('abc')),
            equals(
              'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
            ),
          );
          expect(
            PureDartSha256.hashBytesHex(
              utf8.encode(
                'abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq',
              ),
            ),
            equals(
              '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
            ),
          );

          final SemVerTriplet v202 = SemVerTriplet.parse('2.0.4');
          expect(
            SemVerTriplet.parse('2.0.1').isStrictlyGreaterThan(v202),
            isFalse,
          );
          expect(
            SemVerTriplet.parse('v2.0.4').isStrictlyGreaterThan(v202),
            isFalse,
          );
          expect(
            SemVerTriplet.parse('2.0.4-rc.1').isStrictlyGreaterThan(v202),
            isFalse,
          );
          expect(
            SemVerTriplet.parse('v2.0.5').isStrictlyGreaterThan(v202),
            isTrue,
          );
          expect(
            SemVerTriplet.parse('2.10.0').isStrictlyGreaterThan(
              SemVerTriplet.parse('2.9.9'),
            ),
            isTrue,
          );

          DateTime fakeNow = DateTime.utc(2026, 12, 30, 8);
          String activeRemoteVersion = '2.0.5';
          String? activeMinRequired;

          final InMemoryLegacyPreferencesDriver prefs =
              InMemoryLegacyPreferencesDriver();
          final _FakeControllableUpdateTransport fakeTransport =
              _FakeControllableUpdateTransport(
            primaryHandler: (Uri _, Duration _) async => jsonEncode(
              <String, Object?>{
                'latestVersion': activeRemoteVersion,
                'minRequiredVersion': ?activeMinRequired,
                'releaseDate': '2026-12-30',
                'releaseNotesZh': '更新日志',
                'releaseNotesEn': 'Release notes',
                'fallbackWebDownloadUrl': 'https://fortuneboot.com',
              },
            ),
          );

          final InAppUpdateService svc = InAppUpdateService(
            transport: fakeTransport,
            preferencesDriver: prefs,
            clock: () => fakeNow,
          );

          activeRemoteVersion = '2.0.4';
          final AppUpdateCheckDecision sameVer =
              await svc.checkVersion(manual: true);
          expect(sameVer.hasUpdate, isFalse);
          expect(sameVer.shouldPresentModal, isFalse);

          activeRemoteVersion = '2.0.5';
          final AppUpdateCheckDecision firstAuto =
              await svc.checkVersion(manual: false);
          expect(firstAuto.hasUpdate, isTrue);
          expect(firstAuto.shouldPresentModal, isTrue);

          await svc.recordSnoozeFor24Hours();
          fakeNow = fakeNow.add(const Duration(hours: 23, minutes: 59));
          final AppUpdateCheckDecision snoozedAuto =
              await svc.checkVersion(manual: false);
          expect(snoozedAuto.hasUpdate, isTrue);
          expect(snoozedAuto.isSuppressedBySnooze, isTrue);
          expect(snoozedAuto.shouldPresentModal, isFalse);

          final AppUpdateCheckDecision manualDuringSnooze =
              await svc.checkVersion(manual: true);
          expect(manualDuringSnooze.shouldPresentModal, isTrue);

          fakeNow = fakeNow.add(const Duration(minutes: 2));
          final AppUpdateCheckDecision after24hAuto =
              await svc.checkVersion(manual: false);
          expect(after24hAuto.shouldPresentModal, isTrue);

          await svc.recordSkippedVersion('2.0.5');
          final AppUpdateCheckDecision skipped203Auto =
              await svc.checkVersion(manual: false);
          expect(skipped203Auto.isSuppressedBySkipVersion, isTrue);
          expect(skipped203Auto.shouldPresentModal, isFalse);

          final AppUpdateCheckDecision manualOnSkipped =
              await svc.checkVersion(manual: true);
          expect(manualOnSkipped.shouldPresentModal, isTrue);

          activeRemoteVersion = '2.0.6';
          final AppUpdateCheckDecision new204Auto =
              await svc.checkVersion(manual: false);
          expect(new204Auto.shouldPresentModal, isTrue);

          await svc.recordSkippedVersion('2.0.6');
          await svc.recordSnoozeFor24Hours();
          activeMinRequired = '2.0.6';
          final AppUpdateCheckDecision forcedDecision =
              await svc.checkVersion(manual: false);
          expect(forcedDecision.isForceUpdate, isTrue);
          expect(forcedDecision.shouldPresentModal, isTrue);
        },
      );

      testWidgets(
        '3. Android 应用内流式下载进度条、取消清理、纯 Dart SHA-256 篡改物理销毁拦截与校验通过自动拉起系统安装器',
        (WidgetTester tester) async {
          final Directory tempCacheDir =
              Directory.systemTemp.createTempSync('fb_uip12_apk_cache_');
          addTearDown(() {
            if (tempCacheDir.existsSync()) {
              tempCacheDir.deleteSync(recursive: true);
            }
          });

          final List<MethodCall> updaterChannelCalls = <MethodCall>[];
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(
            const MethodChannel(kAppUpdaterChannelName),
            (MethodCall call) async {
              updaterChannelCalls.add(call);
              switch (call.method) {
                case MethodChannelAppUpdaterAdapter
                      .methodGetApkDownloadCachePath:
                  final Map<Object?, Object?> args =
                      call.arguments as Map<Object?, Object?>;
                  final String name = args['fileName'].toString();
                  return '${tempCacheDir.path}${Platform.pathSeparator}$name';
                case MethodChannelAppUpdaterAdapter.methodInstallAndroidApk:
                  return true;
                case MethodChannelAppUpdaterAdapter
                      .methodOpenExternalStoreOrUrl:
                  return true;
              }
              return null;
            },
          );
          addTearDown(() {
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
                .setMockMethodCallHandler(
              const MethodChannel(kAppUpdaterChannelName),
              null,
            );
          });

          final Uint8List authenticApkPayload = Uint8List.fromList(
            List<int>.generate(256 * 1024, (int i) => (i * 31 + 7) & 0xff),
          );
          final String expectedSha256 =
              PureDartSha256.hashBytesHex(authenticApkPayload);

          StreamController<List<int>>? activeChunkStream;
          bool serveTamperedPayload = true;

          final _FakeControllableUpdateTransport transport =
              _FakeControllableUpdateTransport(
            primaryHandler: (Uri _, Duration _) async => jsonEncode(
              <String, Object?>{
                'latestVersion': '2.0.5',
                'releaseDate': '2026-12-30',
                'releaseNotesZh': '1. Android 应用内流式下载与 SHA-256 防篡改校验',
                'releaseNotesEn': '1. Android streaming update with SHA-256',
                'androidApkUrl':
                    'https://fortuneboot.com/downloads/FortuneBoot-v2.0.5.apk',
                'androidApkSha256': expectedSha256,
                'androidApkSizeBytes': authenticApkPayload.length,
                'fallbackWebDownloadUrl': 'https://fortuneboot.com',
              },
            ),
            streamFactory: (Uri _) async {
              final StreamController<List<int>> ctrl =
                  StreamController<List<int>>();
              activeChunkStream = ctrl;
              return AppUpdateByteStreamResponse(
                stream: ctrl.stream,
                contentLength: authenticApkPayload.length,
                abort: () async {
                  if (!ctrl.isClosed) {
                    await ctrl.close();
                  }
                },
              );
            },
          );

          final AppUpdateController controller = AppUpdateController(
            service: InAppUpdateService(transport: transport),
            operatingSystemOverride: 'android',
          );
          addTearDown(controller.dispose);

          await controller.checkForUpdate(manual: true);
          expect(controller.isModalVisible, isTrue);

          await tester.pumpWidget(
            _wrapTestHost(
              child: Builder(
                builder: (BuildContext ctx) {
                  final PostureMetrics posture =
                      PostureMetrics.fromMediaQuery(MediaQuery.of(ctx));
                  return Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      HigAppUpdateModalSheet(
                        posture: posture,
                        controller: controller,
                      ),
                    ],
                  );
                },
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('v2.0.4 -> v2.0.5'), findsOneWidget);
          expect(find.text('立即下载并安装'), findsOneWidget);

          // 交替推进 FakeAsync（驱动 MethodChannel mock 与 UI 帧）与真实 dart:io 文件流
          Future<void> pumpHybridUntil(
            bool Function() predicate, {
            int maxIterations = 80,
            String timeoutReason = 'Hybrid async condition did not settle',
          }) async {
            for (int i = 0; i < maxIterations; i++) {
              if (predicate()) {
                return;
              }
              await tester.pump();
              await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 10)),
              );
            }
            await tester.pump();
            if (!predicate()) {
              throw StateError(timeoutReason);
            }
          }

          // 3A) 启动流式下载：实时进度条更新 + 点击「取消下载」清理 .part 临时文件
          activeChunkStream = null;
          await tester.tap(
            find.byKey(const ValueKey<String>('hig_app_update_primary_cta_btn')),
          );
          await pumpHybridUntil(
            () => activeChunkStream != null,
            timeoutReason: 'Stream A did not open in time',
          );
          final StreamController<List<int>> streamA = activeChunkStream!;
          await tester.pump();

          expect(
            find.byKey(const ValueKey<String>('hig_app_update_progress_bar')),
            findsOneWidget,
          );
          expect(find.text('取消下载'), findsOneWidget);

          final int half = authenticApkPayload.length ~/ 2;
          await tester.runAsync(() async {
            streamA.add(authenticApkPayload.sublist(0, half));
            await Future<void>.delayed(const Duration(milliseconds: 20));
          });
          await tester.pump();
          expect(find.textContaining('50%'), findsOneWidget);

          await tester.tap(
            find.byKey(
              const ValueKey<String>('hig_app_update_cancel_download_btn'),
            ),
          );
          await pumpHybridUntil(
            () => controller.downloadPhase == AppUpdateDownloadPhase.idle,
            timeoutReason: 'Cancel download did not return to idle',
          );
          await tester.pumpAndSettle();

          expect(controller.downloadPhase, equals(AppUpdateDownloadPhase.idle));
          expect(
            tempCacheDir
                .listSync()
                .where((FileSystemEntity e) => e.path.endsWith('.part')),
            isEmpty,
          );

          // 3B) 注入篡改字节流：SHA-256 校验不匹配 -> 立即物理删除临时 APK 并阻断安装
          activeChunkStream = null;
          await tester.tap(
            find.byKey(const ValueKey<String>('hig_app_update_primary_cta_btn')),
          );
          await pumpHybridUntil(
            () => activeChunkStream != null,
            timeoutReason: 'Stream B did not open in time',
          );
          final StreamController<List<int>> streamB = activeChunkStream!;
          await tester.runAsync(() async {
            final Uint8List tampered = Uint8List.fromList(authenticApkPayload);
            if (serveTamperedPayload) {
              tampered[tampered.length - 1] ^= 0xff;
            }
            streamB.add(tampered);
            await streamB.close();
          });
          await pumpHybridUntil(
            () => controller.downloadPhase == AppUpdateDownloadPhase.failed,
            timeoutReason: 'Tampered stream did not trigger SHA-256 failure',
          );
          await tester.pumpAndSettle();

          expect(
            controller.downloadPhase,
            equals(AppUpdateDownloadPhase.failed),
          );
          expect(
            controller.failureKind,
            equals(AppUpdateFailureKind.sha256Mismatch),
          );
          expect(
            find.byKey(const ValueKey<String>('hig_app_update_error_banner')),
            findsOneWidget,
          );
          expect(find.textContaining('SHA-256'), findsWidgets);
          expect(tempCacheDir.listSync(), isEmpty);
          expect(
            updaterChannelCalls.where(
              (MethodCall c) =>
                  c.method ==
                  MethodChannelAppUpdaterAdapter.methodInstallAndroidApk,
            ),
            isEmpty,
          );

          // 3C) 真实未篡改字节流：流式 SHA-256 校验通过 -> 自动调用原生安装器并保留「重新拉起安装」
          serveTamperedPayload = false;
          activeChunkStream = null;
          await tester.tap(
            find.byKey(const ValueKey<String>('hig_app_update_primary_cta_btn')),
          );
          await pumpHybridUntil(
            () => activeChunkStream != null,
            timeoutReason: 'Stream C did not open in time',
          );
          final StreamController<List<int>> streamC = activeChunkStream!;
          await tester.runAsync(() async {
            streamC.add(authenticApkPayload.sublist(0, half));
            streamC.add(authenticApkPayload.sublist(half));
            await streamC.close();
          });
          await pumpHybridUntil(
            () =>
                controller.downloadPhase ==
                    AppUpdateDownloadPhase.readyToInstall &&
                updaterChannelCalls
                    .where(
                      (MethodCall c) =>
                          c.method ==
                          MethodChannelAppUpdaterAdapter
                              .methodInstallAndroidApk,
                    )
                    .isNotEmpty,
            timeoutReason:
                'Authentic stream did not reach readyToInstall + installer call',
          );
          await tester.pumpAndSettle();

          expect(
            controller.downloadPhase,
            equals(AppUpdateDownloadPhase.readyToInstall),
          );
          expect(controller.verifiedApkPath, isNotNull);
          expect(File(controller.verifiedApkPath!).existsSync(), isTrue);

          final List<MethodCall> installCallsAfterVerify = updaterChannelCalls
              .where(
                (MethodCall c) =>
                    c.method ==
                    MethodChannelAppUpdaterAdapter.methodInstallAndroidApk,
              )
              .toList();
          expect(installCallsAfterVerify, hasLength(1));

          final Finder reinstallBtn = find.byKey(
            const ValueKey<String>('hig_app_update_reinstall_btn'),
          );
          expect(reinstallBtn, findsOneWidget);
          expect(find.text('重新拉起安装'), findsOneWidget);

          await tester.tap(reinstallBtn);
          await pumpHybridUntil(
            () =>
                updaterChannelCalls
                    .where(
                      (MethodCall c) =>
                          c.method ==
                          MethodChannelAppUpdaterAdapter
                              .methodInstallAndroidApk,
                    )
                    .length ==
                2,
            timeoutReason: 'Reinstall button did not invoke installer again',
          );
          await tester.pumpAndSettle();

          expect(
            updaterChannelCalls.where(
              (MethodCall c) =>
                  c.method ==
                  MethodChannelAppUpdaterAdapter.methodInstallAndroidApk,
            ),
            hasLength(2),
          );
        },
      );

      testWidgets(
        '4. iOS itms-apps:// 一键跳转 App Store 与双级优雅回退 + HarmonyOS / 桌面端官方安全下载跳转',
        (WidgetTester tester) async {
          final List<String> launchedUrls = <String>[];
          bool rejectItmsAppsScheme = false;

          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(
            const MethodChannel(kAppUpdaterChannelName),
            (MethodCall call) async {
              if (call.method ==
                  MethodChannelAppUpdaterAdapter.methodOpenExternalStoreOrUrl) {
                final Map<Object?, Object?> args =
                    call.arguments as Map<Object?, Object?>;
                final String url = args['url'].toString();
                launchedUrls.add(url);
                if (rejectItmsAppsScheme && url.startsWith('itms-apps://')) {
                  return false;
                }
                return true;
              }
              return null;
            },
          );
          addTearDown(() {
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
                .setMockMethodCallHandler(
              const MethodChannel(kAppUpdaterChannelName),
              null,
            );
          });

          String configuredIosUrl =
              'itms-apps://itunes.apple.com/app/id6739112233';
          final _FakeControllableUpdateTransport transport =
              _FakeControllableUpdateTransport(
            primaryHandler: (Uri _, Duration _) async => jsonEncode(
              <String, Object?>{
                'latestVersion': '2.0.5',
                'releaseDate': '2026-12-30',
                'releaseNotesZh': 'iOS App Store 升级体验优化',
                'releaseNotesEn': 'iOS App Store update improvements',
                'iosAppStoreUrl': configuredIosUrl,
                'fallbackWebDownloadUrl': 'https://fortuneboot.com',
              },
            ),
          );

          final AppUpdateController iosController = AppUpdateController(
            service: InAppUpdateService(transport: transport),
            operatingSystemOverride: 'ios',
          );
          addTearDown(iosController.dispose);

          await iosController.checkForUpdate(manual: true);
          await tester.pumpWidget(
            _wrapTestHost(
              child: SingleChildScrollView(
                child: HigAppUpdateModalBody(controller: iosController),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('前往 App Store 更新'), findsOneWidget);

          await tester.tap(
            find.byKey(const ValueKey<String>('hig_app_update_primary_cta_btn')),
          );
          await tester.pumpAndSettle();
          expect(
            launchedUrls,
            equals(<String>['itms-apps://itunes.apple.com/app/id6739112233']),
          );

          launchedUrls.clear();
          rejectItmsAppsScheme = true;
          await iosController.launchIosAppStoreOrFallback();
          expect(
            launchedUrls,
            equals(<String>[
              'itms-apps://itunes.apple.com/app/id6739112233',
              'https://apps.apple.com/app/id6739112233',
            ]),
          );

          launchedUrls.clear();
          configuredIosUrl = 'itms-apps://itunes.apple.com/app/idXXXXXXXXXX';
          await iosController.checkForUpdate(manual: true);
          await iosController.launchIosAppStoreOrFallback();
          expect(
            launchedUrls,
            equals(<String>[
              'itms-apps://itunes.apple.com/app/id6745729066',
              'https://apps.apple.com/cn/app/id6745729066',
            ]),
          );

          launchedUrls.clear();
          final AppUpdateController ohosController = AppUpdateController(
            service: InAppUpdateService(transport: transport),
            operatingSystemOverride: 'ohos',
          );
          addTearDown(ohosController.dispose);
          await ohosController.checkForUpdate(manual: true);

          await tester.pumpWidget(
            _wrapTestHost(
              child: SingleChildScrollView(
                child: HigAppUpdateModalBody(controller: ohosController),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('前往官网下载更新'), findsOneWidget);

          await tester.tap(
            find.byKey(const ValueKey<String>('hig_app_update_primary_cta_btn')),
          );
          await tester.pumpAndSettle();
          expect(launchedUrls, equals(<String>['https://fortuneboot.com']));

          const MethodChannelAppUpdaterAdapter rawAdapter =
              MethodChannelAppUpdaterAdapter();
          expect(
            await rawAdapter.openExternalStoreOrUrl('http://fortuneboot.com'),
            isFalse,
          );
          expect(
            await rawAdapter.openExternalStoreOrUrl(
              'store://appgallery.huawei.com/app/detail?id=com.fortuneboot.haoji',
            ),
            isTrue,
          );
        },
      );

      testWidgets(
        '5. 设置中心常驻 v2.0.4 与新版徽章、AppLock 解锁 3s 后静默检查、手动已是最新提示及强制更新防关闭保护',
        (WidgetTester tester) async {
          final ActiveScopeCubit authedScope = ActiveScopeCubit();
          addTearDown(authedScope.close);
          authedScope.establishAuthenticatedSession(
            serverId: 'https://demo.fortuneboot.com:443',
            apiPrefix: '/prod-api',
            userId: 1001,
            username: 'architect',
            groupId: 1,
            groupRole: GroupRole.owner,
            bookId: 1,
            activeGroupName: '默认家庭组',
            activeBookName: '日常账本',
          );

          final InMemorySecureVault lockVault = InMemorySecureVault();
          final InMemoryLegacyVerifierDriver verifierDriver =
              InMemoryLegacyVerifierDriver();
          final AppLockController appLock = AppLockController(
            secureVault: lockVault,
            legacyVerifierDriver: verifierDriver,
          );
          addTearDown(appLock.close);

          await tester.runAsync(() async {
            await appLock.initializeOnColdBoot();
            final bool pinSet = await appLock.configurePinFromSettings(
              newPin: '246810',
              confirmPin: '246810',
            );
            expect(pinSet, isTrue);
          });
          appLock.lockImmediately();
          expect(appLock.state.isLocked, isTrue);

          String remoteVersion = '2.0.5';
          String? minReqVersion;
          final _FakeControllableUpdateTransport transport =
              _FakeControllableUpdateTransport(
            primaryHandler: (Uri _, Duration _) async => jsonEncode(
              <String, Object?>{
                'latestVersion': remoteVersion,
                'minRequiredVersion': ?minReqVersion,
                'releaseDate': '2026-12-30',
                'releaseNotesZh': '重要架构升级',
                'releaseNotesEn': 'Core architecture update',
                'fallbackWebDownloadUrl': 'https://fortuneboot.com',
              },
            ),
          );

          final AppUpdateController updateController = AppUpdateController(
            service: InAppUpdateService(transport: transport),
            operatingSystemOverride: 'ios',
          );
          addTearDown(updateController.dispose);

          final MaskedToastController toastCtrl = MaskedToastController();
          addTearDown(toastCtrl.dispose);

          await tester.pumpWidget(
            FortuneApp(
              activeScopeCubit: authedScope,
              appLockController: appLock,
              toastController: toastCtrl,
              appUpdateController: updateController,
              enableStartupUpdateAutoCheckInTests: true,
            ),
          );
          await tester.pump();

          // 5A) AppLock 处于锁定态时，即使等待 5 秒也绝不提前发起后台版本检查
          await tester.pump(const Duration(seconds: 5));
          expect(transport.primaryCalls, equals(0));
          expect(updateController.isModalVisible, isFalse);

          // 解锁 AppLock 后：2 秒时尚未触发，满 3 秒后自动静默检查一次并弹出更新面板
          await tester.runAsync(() async {
            for (final String ch in '246810'.split('')) {
              await appLock.appendPinDigit(ch);
            }
            if (appLock.state.isLocked) {
              await appLock.submitPinExplicitly();
            }
          });
          expect(appLock.state.isLocked, isFalse);
          await tester.pump();
          await tester.pump(const Duration(seconds: 2));
          expect(transport.primaryCalls, equals(0));

          await tester.pump(const Duration(milliseconds: 1200));
          await tester.pumpAndSettle();
          expect(transport.primaryCalls, equals(1));
          expect(updateController.isModalVisible, isTrue);
          expect(
            find.byKey(const ValueKey<String>('hig_app_update_modal_sheet')),
            findsOneWidget,
          );

          // 点击「稍后再说」收起更新面板，进入设置中心核验右侧常驻「v2.0.4」与「有新版 v2.0.5」高亮语义徽章
          final Finder snoozeBtn = find.byKey(
            const ValueKey<String>('hig_app_update_snooze_btn'),
          );
          await tester.ensureVisible(snoozeBtn);
          await tester.pumpAndSettle();
          await tester.tap(snoozeBtn);
          await tester.pumpAndSettle();
          expect(updateController.isModalVisible, isFalse);

          tester
              .state<AdaptivePostureShellState>(
                find.byType(AdaptivePostureShell),
              )
              .openSettingsHubSheet();
          await tester.pumpAndSettle();
          expect(find.byType(HigSettingsHubModalBody), findsOneWidget);
          expect(find.text('检查版本更新'), findsOneWidget);
          expect(find.text('v2.0.4'), findsOneWidget);
          expect(find.text('有新版 v2.0.5'), findsOneWidget);
          expect(
            find.byKey(const ValueKey<String>('settings_hub_new_version_badge')),
            findsOneWidget,
          );

          // 5B) 当远端版本为 2.0.4（已是最新）时，手动点击「检查版本更新」给出清晰原生提示「当前已是最新版本 v2.0.4」
          remoteVersion = '2.0.4';
          final Finder checkRow = find.byKey(
            const ValueKey<String>('settings_hub_check_update_row'),
          );
          await tester.ensureVisible(checkRow);
          await tester.pumpAndSettle();
          await tester.tap(checkRow);
          await tester.pumpAndSettle();
          expect(
            toastCtrl.current?.rawMessage,
            equals('当前已是最新版本 v2.0.4'),
          );

          // 5C) 强制更新保护：当本地版本 2.0.4 低于 minRequiredVersion (2.0.5) 时，隐藏关闭、稍后与跳过，且拦截系统返回键
          remoteVersion = '2.0.5';
          minReqVersion = '2.0.5';
          await tester.tap(checkRow);
          await tester.pumpAndSettle();
          expect(updateController.isModalVisible, isTrue);
          expect(updateController.isForceUpdate, isTrue);
          expect(
            find.byKey(const ValueKey<String>('hig_app_update_force_banner')),
            findsOneWidget,
          );
          expect(
            find.byKey(
              const ValueKey<String>('hig_adaptive_modal_close_btn'),
            ),
            findsNothing,
          );
          expect(
            find.byKey(const ValueKey<String>('hig_app_update_snooze_btn')),
            findsNothing,
          );
          expect(
            find.byKey(const ValueKey<String>('hig_app_update_skip_btn')),
            findsNothing,
          );
          expect(
            tester
                .state<AdaptivePostureShellState>(
                  find.byType(AdaptivePostureShell),
                )
                .handleSystemBack(),
            isTrue,
          );
          expect(updateController.isModalVisible, isTrue);
        },
      );

      test(
        '6. 客户端三端版本号统一升级至 2.0.4、原生通道契约完整度、官网示例模板合规性与零第三方插件污染终检',
        () {
          expect(AppReleaseVersion.defaultName, equals('2.0.4'));
          expect(AppReleaseVersion.name, equals('2.0.4'));

          final String pubspec = File('pubspec.yaml').readAsStringSync();
          final RegExpMatch? pubVer = RegExp(
            r'^version:\s*([^\s#]+)',
            multiLine: true,
          ).firstMatch(pubspec);
          expect(pubVer, isNotNull);
          expect(pubVer!.group(1)!.startsWith('2.0.4+'), isTrue);

          final String ohosAppJson =
              File('ohos/AppScope/app.json5').readAsStringSync();
          expect(
            RegExp(r'"versionName"\s*:\s*"2\.0\.4"').hasMatch(ohosAppJson),
            isTrue,
          );

          final String androidGradle =
              File('android/app/build.gradle.kts').readAsStringSync();
          expect(
            androidGradle.contains('versionName = flutter.versionName'),
            isTrue,
          );

          final String iosPlist =
              File('ios/Runner/Info.plist').readAsStringSync();
          expect(iosPlist.contains(r'$(FLUTTER_BUILD_NAME)'), isTrue);

          final File exampleFile = File('docs/app-version.example.json');
          expect(exampleFile.existsSync(), isTrue);
          final Map<String, Object?> exampleMap = (jsonDecode(
            exampleFile.readAsStringSync(),
          ) as Map<String, dynamic>)
              .map<String, Object?>(
            (String k, dynamic v) => MapEntry<String, Object?>(k, v),
          );
          final AppReleaseManifest parsedExample =
              AppReleaseManifest.fromOfficialJson(exampleMap);
          expect(parsedExample.latestVersion, equals('2.0.4'));
          expect(parsedExample.minRequiredVersion, equals('2.0.0'));
          expect(parsedExample.androidApkUrl, startsWith('https://'));
          expect(
            PureDartSha256.isValidSha256Hex(parsedExample.androidApkSha256),
            isTrue,
          );
          expect(parsedExample.iosAppStoreUrl, startsWith('itms-apps://'));
          expect(
            parsedExample.fallbackWebDownloadUrl,
            equals('https://fortuneboot.com'),
          );

          final String manifestXml = File(
            'android/app/src/main/AndroidManifest.xml',
          ).readAsStringSync();
          expect(
            manifestXml.contains('android.permission.REQUEST_INSTALL_PACKAGES'),
            isTrue,
          );
          expect(manifestXml.contains('.ApkUpdateFileProvider'), isTrue);
          expect(manifestXml.contains('READ_EXTERNAL_STORAGE'), isFalse);
          expect(manifestXml.contains('WRITE_EXTERNAL_STORAGE'), isFalse);

          final String providerKt = File(
            'android/app/src/main/kotlin/com/fortuneboot/intelligent/ApkUpdateFileProvider.kt',
          ).readAsStringSync();
          expect(
            providerKt.contains('ParcelFileDescriptor.MODE_READ_ONLY'),
            isTrue,
          );

          final String mainActivityKt = File(
            'android/app/src/main/kotlin/com/fortuneboot/intelligent/MainActivity.kt',
          ).readAsStringSync();
          expect(mainActivityKt.contains('com.fortuneboot/app_updater'), isTrue);
          expect(mainActivityKt.contains('canRequestPackageInstalls'), isTrue);
          expect(
            mainActivityKt.contains('ACTION_MANAGE_UNKNOWN_APP_SOURCES'),
            isTrue,
          );
          expect(mainActivityKt.contains('override fun onResume()'), isTrue);

          final String appDelegateSwift =
              File('ios/Runner/AppDelegate.swift').readAsStringSync();
          expect(
            appDelegateSwift.contains('com.fortuneboot/app_updater'),
            isTrue,
          );
          expect(appDelegateSwift.contains('itms-apps'), isTrue);
          expect(
            appDelegateSwift.contains('UIApplication.shared.open'),
            isTrue,
          );

          final String entryAbilityEts = File(
            'ohos/entry/src/main/ets/entryability/EntryAbility.ets',
          ).readAsStringSync();
          expect(
            entryAbilityEts.contains('com.fortuneboot/app_updater'),
            isTrue,
          );
          expect(entryAbilityEts.contains('https://'), isTrue);
          expect(entryAbilityEts.contains('store://'), isTrue);

          final List<File> updaterDartFiles = <File>[
            File('lib/core/platform/app_updater_port.dart'),
            File('lib/core/version/pure_dart_sha256.dart'),
            File('lib/core/version/app_version_update_models.dart'),
            File('lib/core/version/in_app_update_service.dart'),
            File('lib/design_system/components/hig_app_update_modal_sheet.dart'),
          ];
          const List<String> forbiddenPackages = <String>[
            'package:package_info_plus',
            'package:ota_update',
            'package:open_file',
            'package:url_launcher',
            'package:dio',
            'package:http/',
          ];
          for (final File f in updaterDartFiles) {
            final String src = f.readAsStringSync();
            for (final String pkg in forbiddenPackages) {
              expect(
                src.contains(pkg),
                isFalse,
                reason: '${f.path} 严禁导入第三方插件 $pkg',
              );
            }
          }
        },
      );
    },
  );
}

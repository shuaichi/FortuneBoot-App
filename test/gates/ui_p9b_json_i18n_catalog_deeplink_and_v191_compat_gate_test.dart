import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/router/fortune_pin_deep_link_handler.dart';
import 'package:fortuneboot/app/shell/hig_shell_chrome.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/auth_onboarding/auth_onboarding.dart';
import 'package:fortuneboot/features/quick_add/quick_add.dart';
import 'package:fortuneboot/features/recurring_bills/recurring_bills.dart';
import 'package:fortuneboot/features/settings_diagnostics/settings_diagnostics.dart';
import 'package:fortuneboot/features/stats_insights/stats_insights.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

const String _kP9bCertSha256 =
    '3083b59434de529af7d3cb746f3725762d7544064f4c26da147ac7580b0e24fe';

const String _kP9bCertPem = '''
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

const String _kP9bCertKeyPem = '''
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

const String _kP9bRsaBareBase64Pub =
    'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAriZVDS9i/C2bz84EWFoA'
    'Ksda6K4fC30nsYrMKYPoQveyiLq3y7kRvFqyqXir8H7mvXqjK5m5knek/ikP3SnE'
    'sqlxrTLvT//h1raUjzNyGlxkYH4EZOEwfvzh/Y9LPWkdaMnlDhVKoHRPi1mzZzIy'
    'Lg80dPNSoC/aws/EtzHojefUoVBDzA+58n3z4K7rH2R2uLalVNfEIG+hD59ehJP1'
    'VZFBKzHXEJ/rQCMqEYZ8AS+2hPboph74quMJP7NcASec3RnGvJWzOutCSeINfkCQ'
    'C1588C4GEVIA/ASMflEcgz53slo5yGvJ0gpZwGQQSSEl9nLGAm+lhpKsPkD6Cmao'
    'yQIDAQAB';

Future<void> _pushRouteLocation(WidgetTester tester, String location) async {
  final ByteData message = const JSONMethodCodec().encodeMethodCall(
    MethodCall('pushRouteInformation', <String, dynamic>{
      'location': location,
      'state': null,
    }),
  );
  final Completer<void> done = Completer<void>();
  tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/navigation',
    message,
    (_) => done.complete(),
  );
  await done.future;
}

SecurityContext _buildP9bSecurityContext() {
  return SecurityContext()
    ..useCertificateChainBytes(utf8.encode(_kP9bCertPem))
    ..usePrivateKeyBytes(utf8.encode(_kP9bCertKeyPem));
}

String _resolveDartExecutable() {
  final String? flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null && flutterRoot.isNotEmpty) {
    final String candidate = '$flutterRoot/bin/cache/dart-sdk/bin/dart';
    if (File(candidate).existsSync()) {
      return candidate;
    }
  }
  return Platform.resolvedExecutable;
}

class _P9bTlsPairingHarness {
  _P9bTlsPairingHarness()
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

/// 启动模拟反代服务器：根路径返回 SPA HTML，`/prod-api/*` 返回 `v1.9.1` 后端握手接口。
Future<HttpServer> _startReverseProxyV191TlsServer() async {
  final HttpServer server = await HttpServer.bindSecure(
    InternetAddress.loopbackIPv4,
    0,
    _buildP9bSecurityContext(),
  );
  server.listen((HttpRequest req) async {
    final String path = req.uri.path;
    if (path == '/prod-api/getApiVersion') {
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(<String, Object?>{'code': 0, 'data': '1.9.1'}));
    } else if (path == '/prod-api/getConfig') {
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode(<String, Object?>{
            'code': 0,
            'data': <String, Object?>{
              'isCaptchaOn': false,
              'registerEnabled': true,
              'serverTimezone': 'Asia/Shanghai',
              'passwordRsaTransportSupported': true,
            },
          }),
        );
    } else if (path == '/prod-api/getIcp') {
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(<String, Object?>{'code': 0, 'data': ''}));
    } else if (path == '/prod-api/getRsaPublicKey') {
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode(<String, Object?>{
            'code': 0,
            'data': _kP9bRsaBareBase64Pub,
          }),
        );
    } else if (path == '/prod-api/logout') {
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(<String, Object?>{'code': 0}));
    } else {
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.html
        ..write('<!DOCTYPE html><html><head></head><body>SPA</body></html>');
    }
    await req.response.close();
  });
  return server;
}

void main() {
  final Directory repoRoot = Directory.current;

  tearDown(() {
    CompiledLocaleCatalog.resetRuntimeLocalesForTesting();
  });

  group('UI-P9B (1) JSON 语言包完整性与零代码扩容门禁', () {
    test(
      '① zh_CN.json 与 en_US.json 合法标准 JSON、键名字典序、零未转义 \$var、键集合 100% 对称（覆盖全仓 UI、L3 领域与 205+ 币种）且重编译字节级幂等一致',
      () {
        final File zhFile =
            File('${repoRoot.path}/lib/l10n/locales/zh_CN.json');
        final File enFile =
            File('${repoRoot.path}/lib/l10n/locales/en_US.json');
        final File readmeFile =
            File('${repoRoot.path}/lib/l10n/locales/README.md');
        expect(zhFile.existsSync(), isTrue);
        expect(enFile.existsSync(), isTrue);
        expect(readmeFile.existsSync(), isTrue);

        final Map<String, dynamic> zhMap =
            jsonDecode(zhFile.readAsStringSync()) as Map<String, dynamic>;
        final Map<String, dynamic> enMap =
            jsonDecode(enFile.readAsStringSync()) as Map<String, dynamic>;

        expect(zhMap['_meta.locale'], equals('zh_CN'));
        expect(zhMap['_meta.languageCode'], equals('zh'));
        expect(zhMap['_meta.nativeName'], equals('简体中文'));
        expect(enMap['_meta.locale'], equals('en_US'));
        expect(enMap['_meta.languageCode'], equals('en'));
        expect(enMap['_meta.nativeName'], equals('English'));

        final List<String> zhKeysList = zhMap.keys.toList();
        final List<String> enKeysList = enMap.keys.toList();
        expect(zhKeysList.toSet(), equals(enKeysList.toSet()));

        // 验证键名严格按字典序排列（_meta.* 在前，其余按键名字典序排列）
        final List<String> expectedOrder = <String>[
          ...(zhKeysList.where((String k) => k.startsWith('_meta.')).toList()
            ..sort()),
          ...(zhKeysList.where((String k) => !k.startsWith('_meta.')).toList()
            ..sort()),
        ];
        expect(zhKeysList, equals(expectedOrder));
        expect(enKeysList, equals(expectedOrder));

        // 零未转义 Dart $var 插值残留
        final RegExp rawDartVar = RegExp(r'\$[a-zA-Z_{]');
        for (final String k in zhKeysList) {
          expect(
            rawDartVar.hasMatch(zhMap[k] as String),
            isFalse,
            reason: 'zh_CN.json key "$k" 存在未转义 \$var',
          );
          expect(
            rawDartVar.hasMatch(enMap[k] as String),
            isFalse,
            reason: 'en_US.json key "$k" 存在未转义 \$var',
          );
        }

        // 覆盖 205+ 全球货币与 L3 domain_shared 领域展示名
        final int currencyKeyCount = zhKeysList
            .where((String k) => k.startsWith('currency.name.'))
            .length;
        expect(currencyKeyCount, greaterThanOrEqualTo(205));
        expect(
          FbCurrencyDisplayHelper.supportedIsoCodes.length,
          equals(currencyKeyCount),
        );
        expect(
          CompiledLocaleCatalog.resolveCurrencyName('zh_CN', 'CNY'),
          equals('人民币'),
        );
        expect(
          CompiledLocaleCatalog.resolveCurrencyName('en_US', 'CNY'),
          equals('Chinese Yuan'),
        );
        expect(
          CompiledLocaleCatalog.resolveCurrencyName('zh_CN', 'AFN'),
          equals('阿富汗尼'),
        );
        expect(
          CompiledLocaleCatalog.resolveCurrencyName('en_US', 'AFN'),
          equals('Afghan Afghani'),
        );

        // 重编译幂等一致性 & L4B 0 package:flutter 导入校验
        final File generatedFile = File(
          '${repoRoot.path}/lib/core/l10n/compiled_locale_catalog.g.dart',
        );
        expect(generatedFile.existsSync(), isTrue);
        final String committedGenerated = generatedFile.readAsStringSync();
        expect(committedGenerated.contains('package:flutter'), isFalse);

        final Directory tempRoot = Directory.systemTemp.createTempSync(
          'fb_l10n_idempotent_',
        );
        try {
          final Directory tempLocales = Directory(
            '${tempRoot.path}/lib/l10n/locales',
          )..createSync(recursive: true);
          zhFile.copySync('${tempLocales.path}/zh_CN.json');
          enFile.copySync('${tempLocales.path}/en_US.json');

          final ProcessResult res = Process.runSync(
            _resolveDartExecutable(),
            <String>[
              '${repoRoot.path}/tool/compile_l10n.dart',
              tempRoot.path,
            ],
          );
          expect(
            res.exitCode,
            equals(0),
            reason: 'compile_l10n.dart 执行失败: ${res.stderr}',
          );
          final String recompiled = File(
            '${tempRoot.path}/lib/core/l10n/compiled_locale_catalog.g.dart',
          ).readAsStringSync();
          expect(recompiled, equals(committedGenerated));
        } finally {
          tempRoot.deleteSync(recursive: true);
        }
      },
    );

    test(
      '② 扫描 lib/app、lib/features、lib/design_system、lib/domain_shared 彻底清零双参内联硬编码 context.tr() 与硬编码 labelForLocale',
      () {
        final RegExp inlineTrPattern = RegExp(
          r'\b(?:context|sheetCtx|sheetContext|ctx|dialogCtx|l10n)\.tr\s*\(',
        );
        final RegExp hardcodedLabelForLocalePattern = RegExp(
          r'String\s+labelForLocale\([^)]*\)\s*=>\s*[^;]*startsWith\(',
        );
        final List<String> violations = <String>[];
        for (final String subDir in <String>[
          'lib/app',
          'lib/features',
          'lib/design_system',
          'lib/domain_shared',
          'lib/l10n',
        ]) {
          final Directory dir = Directory('${repoRoot.path}/$subDir');
          for (final File file in dir
              .listSync(recursive: true)
              .whereType<File>()
              .where((File f) => f.path.endsWith('.dart'))) {
            final String fullContent = file.readAsStringSync();
            if (hardcodedLabelForLocalePattern.hasMatch(fullContent)) {
              violations.add(
                "${file.path}: labelForLocale 仍残留 startsWith('en') 硬编码三元判断",
              );
            }
            final List<String> lines = fullContent.split('\n');
            for (int i = 0; i < lines.length; i++) {
              final String line = lines[i];
              if (line.trimLeft().startsWith('//')) {
                continue;
              }
              if (inlineTrPattern.hasMatch(line)) {
                violations.add('${file.path}:${i + 1}: ${line.trim()}');
              }
            }
          }
        }
        expect(
          violations,
          isEmpty,
          reason: '检出未抽离的双语硬编码:\n${violations.join('\n')}',
        );
      },
    );

    testWidgets(
      '③ 模拟注册第 3 语言包（ja_JP / 日本語）：编译器自动注册且偏好设置语言列表自动渲染「日本語」，点击后实时动态切换全界面文本',
      (WidgetTester tester) async {
        // 3a. 验证文件级放置 ja_JP.json 后运行 compile_l10n.dart 零代码生成日语表
        final Directory tempRoot = Directory.systemTemp.createTempSync(
          'fb_l10n_ja_test_',
        );
        try {
          final Directory tempLocales =
              Directory('${tempRoot.path}/lib/l10n/locales')
                ..createSync(recursive: true);
          final File srcZh =
              File('${repoRoot.path}/lib/l10n/locales/zh_CN.json');
          final File srcEn =
              File('${repoRoot.path}/lib/l10n/locales/en_US.json');
          srcZh.copySync('${tempLocales.path}/zh_CN.json');
          srcEn.copySync('${tempLocales.path}/en_US.json');

          final Map<String, dynamic> jaMap =
              jsonDecode(srcEn.readAsStringSync()) as Map<String, dynamic>;
          jaMap['_meta.locale'] = 'ja_JP';
          jaMap['_meta.languageCode'] = 'ja';
          jaMap['_meta.nativeName'] = '日本語';
          jaMap['l10n.nav_dashboard'] = '概要';
          jaMap['domain.account_type.5'] = '定期預金';
          jaMap['currency.name.CNY'] = '中国人民元';
          File('${tempLocales.path}/ja_JP.json').writeAsStringSync(
            jsonEncode(jaMap),
          );

          final ProcessResult result = Process.runSync(
            _resolveDartExecutable(),
            <String>[
              '${repoRoot.path}/tool/compile_l10n.dart',
              tempRoot.path,
            ],
          );
          expect(
            result.exitCode,
            equals(0),
            reason: 'compile_l10n.dart failed: ${result.stderr}',
          );
          final String outCode = File(
            '${tempRoot.path}/lib/core/l10n/compiled_locale_catalog.g.dart',
          ).readAsStringSync();
          expect(outCode, contains("localeTag: 'ja_JP'"));
          expect(outCode, contains("nativeName: '日本語'"));
          expect(outCode, contains("'l10n.nav_dashboard': '概要'"));
        } finally {
          tempRoot.deleteSync(recursive: true);
        }

        // 3b. 运行时挂载第 3 语言包 ja_JP 并真实渲染偏好设置页 + 动态点击切换
        CompiledLocaleCatalog.registerRuntimeLocaleForTesting(
          meta: const CompiledLocaleMeta(
            localeTag: 'ja_JP',
            languageCode: 'ja',
            countryCode: 'JP',
            nativeName: '日本語',
          ),
          translations: const <String, String>{
            '_meta.locale': 'ja_JP',
            '_meta.languageCode': 'ja',
            '_meta.nativeName': '日本語',
            'settings_diagnostics.s_7c502cd9': '外観と表示言語',
            'settings_diagnostics.s_eb9d79ae': 'インターフェース言語',
            'l10n.nav_dashboard': '概要',
            'domain.account_type.5': '定期預金',
            'currency.name.CNY': '中国人民元',
          },
        );

        final AppPreferencesCubit prefsCubit = AppPreferencesCubit();
        final ActiveScopeCubit scopeCubit = ActiveScopeCubit();
        final AmountMaskCubit maskCubit = AmountMaskCubit();
        final AppLockController lockCtrl = AppLockController(
          secureVault: InMemorySecureVault(),
          legacyVerifierDriver: InMemoryLegacyVerifierDriver(),
        );
        addTearDown(() async {
          await prefsCubit.close();
          await lockCtrl.close();
          await maskCubit.close();
          await scopeCubit.close();
        });

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<ActiveScopeCubit>.value(value: scopeCubit),
              BlocProvider<AmountMaskCubit>.value(value: maskCubit),
            ],
            child: BlocBuilder<AppPreferencesCubit, AppPreferencesState>(
              bloc: prefsCubit,
            builder: (BuildContext context, AppPreferencesState prefs) {
              return MaterialApp(
                locale: FortuneApp.resolveLocaleFromPreference(
                  prefs.localePreference,
                ),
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
                home: Scaffold(
                  body: GlobalPreferencesView(
                    cubit: prefsCubit,
                    appLockController: lockCtrl,
                  ),
                ),
              );
            },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 偏好设置语言切换器已零业务代码自动渲染出「日本語」选项
        final Finder jaSegment = find.byKey(
          const ValueKey<String>('pref_locale_ja'),
        );
        expect(jaSegment, findsOneWidget);
        expect(find.text('日本語'), findsOneWidget);

        // 点击「日本語」立即切换全界面语言
        await tester.ensureVisible(jaSegment);
        await tester.tap(jaSegment);
        await tester.pumpAndSettle();

        expect(prefsCubit.state.localePreference.storageCode, equals('ja'));
        expect(find.text('外観と表示言語'), findsOneWidget);
        expect(find.text('インターフェース言語'), findsOneWidget);
        expect(
          AccountTypeEnum.fixedDeposit.labelForLocale('ja'),
          equals('定期預金'),
        );
        expect(
          FbCurrencyDisplayHelper.localizedNameForIso(
            'CNY',
            languageCode: 'ja',
          ),
          equals('中国人民元'),
        );
      },
    );
  });

  group('UI-P9B (2) fortuneboot-pin://pair 扫码唤起与安全防护门禁', () {
    test(
      '① Info.plist、AndroidManifest.xml 与 module.json5 均已注册 fortuneboot-pin 且保持鸿蒙三形态不变',
      () {
        final String iosPlist =
            File('${repoRoot.path}/ios/Runner/Info.plist').readAsStringSync();
        expect(iosPlist, contains('CFBundleURLSchemes'));
        expect(iosPlist, contains('<string>fortuneboot-pin</string>'));
        expect(iosPlist, contains('FlutterDeepLinkingEnabled'));

        final String androidManifest = File(
          '${repoRoot.path}/android/app/src/main/AndroidManifest.xml',
        ).readAsStringSync();
        expect(
          androidManifest,
          contains('android:scheme="fortuneboot-pin"'),
        );
        expect(androidManifest, contains('android:host="pair"'));
        expect(androidManifest, contains('android.intent.action.VIEW'));
        expect(androidManifest, contains('android.intent.category.BROWSABLE'));
        expect(androidManifest, contains('flutter_deeplinking_enabled'));

        final Map<String, dynamic> ohosJson = jsonDecode(
          File('${repoRoot.path}/ohos/entry/src/main/module.json5')
              .readAsStringSync(),
        ) as Map<String, dynamic>;
        final Map<String, dynamic> mod =
            ohosJson['module'] as Map<String, dynamic>;
        expect(
          mod['deviceTypes'],
          equals(<String>['phone', 'tablet', '2in1']),
        );
        final String ohosRaw =
            File('${repoRoot.path}/ohos/entry/src/main/module.json5')
                .readAsStringSync();
        expect(ohosRaw, contains('"scheme": "fortuneboot-pin"'));
        expect(ohosRaw, contains('"host": "pair"'));
      },
    );

    testWidgets(
      '② 未登录态接收 fortuneboot-pin://pair 路由推送与输入框粘贴均自动完成指纹预钉扎 + /prod-api 探测进入登录页；http://、SSRF、8位短码、伪造指纹、锁屏与已登录态拦截全闭环',
      (WidgetTester tester) async {
        final HttpOverrides? savedOverrides = HttpOverrides.current;
        HttpOverrides.global = null;
        addTearDown(() {
          HttpOverrides.global = savedOverrides;
        });
        late HttpServer tlsServer;
        await tester.runAsync(() async {
          tlsServer = await _startReverseProxyV191TlsServer();
        });
        addTearDown(() async {
          await tester.runAsync(() async {
            await tlsServer.close(force: true);
          });
        });

        final int port = tlsServer.port;
        final String encodedHttpsRoot = Uri.encodeQueryComponent(
          'https://127.0.0.1:$port',
        );
        final String validPairingLink =
            'fortuneboot-pin://pair?url=$encodedHttpsRoot&fp=$_kP9bCertSha256';

        // 2a. 反例硬阻断校验：http://、云元数据 IP、8 位短码
        const TlsPinOutOfBandParser parser = TlsPinOutOfBandParser();
        expect(
          () => parser.parse(
            'fortuneboot-pin://pair?url=http%3A%2F%2F127.0.0.1%3A$port&fp=$_kP9bCertSha256',
          ),
          throwsA(isA<InvalidTlsPinFormatException>()),
        );
        expect(
          () => parser.parse(
            'fortuneboot-pin://pair?url=https%3A%2F%2F169.254.169.254%2Flatest&fp=$_kP9bCertSha256',
          ),
          throwsA(isA<InvalidTlsPinFormatException>()),
        );
        expect(
          () => parser.parse(
            'fortuneboot-pin://pair?url=$encodedHttpsRoot&fp=0b0e24fe',
          ),
          throwsA(isA<InvalidTlsPinFormatException>()),
        );

        // 2b. 挂载真实 FortuneApp：未登录态通过路由推送唤起 -> 预钉扎 + 自动发现 /prod-api -> 直达登录页
        final _P9bTlsPairingHarness harnessA = _P9bTlsPairingHarness();
        final AuthOnboardingCubit authCubitA = harnessA.buildAuthCubit();
        final AppLockController lockCtrlA = AppLockController(
          secureVault: harnessA.vault,
          legacyVerifierDriver: InMemoryLegacyVerifierDriver(),
        );
        addTearDown(() async {
          await authCubitA.close();
          await lockCtrlA.close();
          await harnessA.dispose();
        });

        await tester.pumpWidget(
          FortuneApp(
            activeScopeCubit: harnessA.activeScopeCubit,
            amountMaskCubit: harnessA.amountMaskCubit,
            modalHostCubit: harnessA.modalHostCubit,
            appLockController: lockCtrlA,
            authOnboardingCubit: authCubitA,
            routeUnauthenticatedToOnboarding: true,
          ),
        );
        await tester.pump();
        expect(
          authCubitA.state.viewStep,
          equals(AuthOnboardingViewStep.serverConnection),
        );

        // 先测伪造不匹配 64 位指纹：100% 阻断停留在连接页
        const String wrongFp64 =
            'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff';
        await tester.runAsync(() async {
          await _pushRouteLocation(
            tester,
            'fortuneboot-pin://pair?url=$encodedHttpsRoot&fp=$wrongFp64',
          );
        });
        await tester.pump();
        expect(
          authCubitA.state.viewStep,
          equals(AuthOnboardingViewStep.serverConnection),
        );
        expect(authCubitA.state.errorMessage, isNotNull);

        // 再推送合法配对二维码 Deep Link：一步直达 Login 视图且自动识别 /prod-api
        await tester.runAsync(() async {
          await _pushRouteLocation(tester, validPairingLink);
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          authCubitA.state.viewStep,
          equals(AuthOnboardingViewStep.login),
        );
        expect(authCubitA.state.errorMessage, isNull);
        expect(
          authCubitA.state.connectedOrigin?.apiPrefix,
          equals('/prod-api'),
        );
        expect(
          authCubitA.state.stage1Report?.apiVersion,
          equals('1.9.1'),
        );

        // 2c. 连接页输入框直接粘贴整串 fortuneboot-pin://pair?... 同样一步直达登录页
        final _P9bTlsPairingHarness harnessPaste = _P9bTlsPairingHarness();
        final AuthOnboardingCubit authCubitPaste =
            harnessPaste.buildAuthCubit();
        addTearDown(() async {
          await authCubitPaste.close();
          await harnessPaste.dispose();
        });
        bool pasteConnected = false;
        await tester.runAsync(() async {
          await authCubitPaste.connectAndProbeServer(
            overrideUrl: validPairingLink,
          );
          pasteConnected =
              authCubitPaste.state.viewStep == AuthOnboardingViewStep.login;
        });
        expect(pasteConnected, isTrue);
        expect(
          authCubitPaste.state.connectedOrigin?.apiPrefix,
          equals('/prod-api'),
        );

        // 2d. 锁屏态硬阻断（绝不绕锁）与已登录态弹窗确认防静默切服
        await lockCtrlA.configurePinFromSettings(
          newPin: '135790',
          confirmPin: '135790',
        );
        lockCtrlA.lockImmediately();
        final MaskedToastController toastCtrl = MaskedToastController();
        addTearDown(toastCtrl.dispose);

        const FortunePinDeepLinkHandler handler = FortunePinDeepLinkHandler();
        final FortunePinDeepLinkOutcome lockedRes =
            await handler.handleIncomingUri(
          uri: Uri.parse(validPairingLink),
          appLockController: lockCtrlA,
          activeScopeCubit: harnessA.activeScopeCubit,
          authOnboardingCubit: authCubitA,
          toastController: toastCtrl,
        );
        expect(lockedRes, equals(FortunePinDeepLinkOutcome.blockedLocked));
        expect(lockCtrlA.state.isLocked, isTrue);

        // 解锁并模拟已登录活跃账本会话：收到外部唤起必先弹出双语确认框
        for (final String digit in '135790'.split('')) {
          await lockCtrlA.appendPinDigit(digit);
        }
        if (lockCtrlA.state.isLocked) {
          await lockCtrlA.submitPinExplicitly();
        }
        expect(lockCtrlA.state.isLocked, isFalse);
        harnessA.activeScopeCubit.establishAuthenticatedSession(
          serverId: 'https://existing.fortuneboot.com',
          apiPrefix: '/prod-api',
          userId: 88,
          groupId: 1,
          bookId: 2,
          username: 'admin',
          roleKey: 'admin',
        );
        await tester.pump();

        // 推送外部唤起 -> 弹出 CupertinoAlertDialog 确认框 -> 点击取消 -> 原会话毫发无损
        unawaited(_pushRouteLocation(tester, validPairingLink));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('切换配对新服务器？'), findsOneWidget);
        await tester.tap(find.text('取消'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          harnessA.activeScopeCubit.state.snapshot.hasAuthenticatedSession,
          isTrue,
        );
        expect(
          harnessA.activeScopeCubit.state.snapshot.serverId,
          equals('https://existing.fortuneboot.com'),
        );
      },
    );
  });

  group('UI-P9B (3) 服务端 v1.9.1 定期存款科目与反代头像路径无缝兼容门禁', () {
    test('① /getApiVersion 返回 1.9.1 握手兼容通过', () {
      expect(const ServerApiVersionChecker().isCompatible('1.9.1'), isTrue);
    });

    testWidgets(
      '② accountType = 5 (定期存款) 在资产页中英双语渲染只读受管详情（隐藏手动校准/编辑/删除按钮）且在极速记账/周期记账手动账户选择器中自动过滤',
      (WidgetTester tester) async {
        final FortuneAccountVo checkingVo = FortuneAccountVo.fromJson(
          const <String, Object?>{
            'accountId': 101,
            'accountName': '招商银行储蓄卡',
            'accountType': 1,
            'currencyCode': 'CNY',
            'balance': '12500.00',
            'include': true,
            'canExpense': true,
            'canIncome': true,
            'canTransferOut': true,
            'canTransferIn': true,
            'enable': true,
            'recycleBin': false,
          },
        );
        final FortuneAccountVo fixedDepositVo = FortuneAccountVo.fromJson(
          const <String, Object?>{
            'accountId': 505,
            'accountName': '三年期大额存单',
            'accountType': 5,
            'currencyCode': 'CNY',
            'balance': '100000.00',
            'include': true,
            'canExpense': true,
            'canIncome': true,
            'canTransferOut': true,
            'canTransferIn': true,
            'enable': true,
            'recycleBin': false,
          },
        );

        expect(
          fixedDepositVo.accountType,
          equals(AccountTypeEnum.fixedDeposit),
        );
        expect(fixedDepositVo.accountType.isManagedReadOnly, isTrue);

        // 验证极速记账台与周期记账账户过滤：accountType=5 100% 自动过滤
        final List<EnabledAccountOptionDto> rawEnabled =
            <EnabledAccountOptionDto>[
          checkingVo.toEnabledOptionDto(),
          fixedDepositVo.toEnabledOptionDto(),
        ];
        final GroupQuickAddAccountsSnapshot qaSnap =
            GroupQuickAddAccountsSnapshot(groupId: 10, enabledAccounts: rawEnabled);
        for (final int bt in <int>[1, 2, 3]) {
          final List<EnabledAccountOptionDto> quickAddFiltered =
              QuickAddAccountGuard.filterEligibleAccounts(
            snapshot: qaSnap,
            billType: bt,
          );
          expect(
            quickAddFiltered.map((EnabledAccountOptionDto a) => a.accountId),
            equals(<int>[101]),
            reason: '极速记账 billType=$bt 不应暴露 accountType=5 受管账户',
          );
        }
        final RecurringBillsState recurringState = RecurringBillsState(
          enabledAccounts: rawEnabled,
        );
        expect(
          recurringState
              .eligiblePrimaryAccounts(1)
              .map((EnabledAccountOptionDto a) => a.accountId),
          equals(<int>[101]),
        );
        expect(
          recurringState
              .eligibleTransferTargetAccounts()
              .map((EnabledAccountOptionDto a) => a.accountId),
          equals(<int>[101]),
        );

        // 验证统计 DTO 解析
        final AccountTypeAssetsItemDto statsDto =
            AccountTypeAssetsItemDto.fromJson(const <String, Object?>{
          'accountType': 5,
          'assets': '100000.00',
          'liabilities': '0.00',
          'accountCount': 1,
        });
        expect(statsDto.accountTypeName, equals('定期存款'));

        // 真实挂载资产页 AccountsCenterView（英文态），验证 Fixed Deposit 分组、无新建按钮、打开详情 Sheet 展示只读受管提示且隐藏写按钮
        final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
          ..establishAuthenticatedSession(
            serverId: 'https://demo.fortuneboot.com',
            apiPrefix: '/prod-api',
            userId: 1,
            groupId: 10,
            bookId: 20,
            username: 'admin',
            roleKey: 'admin',
            groupRole: GroupRole.owner,
          );
        final AmountMaskCubit maskCubit = AmountMaskCubit();
        final BusinessModalHostCubit modalCubit = BusinessModalHostCubit();
        final _P9bTlsPairingHarness netHarness = _P9bTlsPairingHarness();
        final AccountsCubit accountsCubit = AccountsCubit(
          apiService: AccountsApiService(apiClientProvider: () => null),
          activeScopeCubit: scopeCubit,
          modalHostCubit: modalCubit,
        );
        addTearDown(() async {
          await accountsCubit.close();
          await modalCubit.close();
          await maskCubit.close();
          await scopeCubit.close();
          await netHarness.dispose();
        });

        accountsCubit.emit(
          AccountsCenterState(
            activeAccounts: <FortuneAccountVo>[checkingVo, fixedDepositVo],
          ),
        );

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<ActiveScopeCubit>.value(value: scopeCubit),
              BlocProvider<AmountMaskCubit>.value(value: maskCubit),
              BlocProvider<BusinessModalHostCubit>.value(value: modalCubit),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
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
              home: Scaffold(
                body: AccountsCenterView(cubit: accountsCubit),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Fixed Deposit (1)'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('accounts_managed_type_badge_5')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('accounts_quick_add_type_5')),
          findsNothing,
        );

        // 点击定期存款卡片打开详情 Sheet -> 展示温和只读说明且隐藏校准/编辑/删除按钮
        final Finder fdCard = find.text('三年期大额存单');
        await tester.ensureVisible(fdCard);
        await tester.tap(fdCard);
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('account_managed_readonly_notice_505'),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('account_adjust_btn_505')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('account_edit_btn_505')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('account_recycle_btn_505')),
          findsNothing,
        );
      },
    );

    testWidgets(
      '③ 带 /prod-api 反代前缀时相对头像路径 /profile/avatar/abc.png 在工具方法与顶栏头像组件中均精确拼接为 <origin>/prod-api/profile/avatar/abc.png',
      (WidgetTester tester) async {
        const String expectedFullAvatarUrl =
            'https://demo.fortuneboot.com/prod-api/profile/avatar/abc.png';
        expect(
          HttpsOnlyEndpointGuard.resolveAvatarUrl(
            rawAvatar: '/profile/avatar/abc.png',
            serverBaseUrl: 'https://demo.fortuneboot.com',
            apiPathPrefix: '/prod-api',
          ),
          equals(expectedFullAvatarUrl),
        );
        expect(
          HttpsOnlyEndpointGuard.resolveAvatarUrl(
            rawAvatar: '/profile/avatar/abc.png',
            serverBaseUrl: 'https://demo.fortuneboot.com/prod-api',
          ),
          equals(expectedFullAvatarUrl),
        );
        expect(
          HttpsOnlyEndpointGuard.resolveAvatarUrl(
            rawAvatar: 'http://insecure.example.com/u/1.png',
            serverBaseUrl: 'https://demo.fortuneboot.com',
            apiPathPrefix: '/prod-api',
          ),
          equals(''),
        );

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh', 'CN'),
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
            home: Scaffold(
              body: HigPageHeader(
                largeTitle: '总览',
                groupName: '家庭组',
                bookName: '日常账本',
                groupRole: GroupRole.owner,
                monthStartDay: 1,
                baseCurrency: 'CNY',
                hideAmounts: false,
                avatarInitial: 'A',
                avatarUrl: HttpsOnlyEndpointGuard.resolveAvatarUrl(
                  rawAvatar: '/profile/avatar/abc.png',
                  serverBaseUrl: 'https://demo.fortuneboot.com',
                  apiPathPrefix: '/prod-api',
                ),
                hideBookPill: false,
                onTapScopePill: () {},
                onToggleHideAmounts: () {},
                onTapAvatarSettings: () {},
              ),
            ),
          ),
        );
        await tester.pump();

        final Image headerAvatarImg = tester.widget<Image>(
          find.byKey(
            const ValueKey<String>('hig_header_avatar_network_image'),
          ),
        );
        expect(headerAvatarImg.image, isA<NetworkImage>());
        expect(
          (headerAvatarImg.image as NetworkImage).url,
          equals(expectedFullAvatarUrl),
        );
      },
    );
  });
}

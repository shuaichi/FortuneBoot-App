import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/platform/platform_media_document_adapters.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
import 'package:fortuneboot/app/shell/hig_shell_chrome.dart';
import 'package:fortuneboot/app/shell/stable_editor_host.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/auth_onboarding/auth_onboarding.dart';
import 'package:fortuneboot/features/dashboard/dashboard.dart';
import 'package:fortuneboot/features/dictionaries/dictionaries.dart';
import 'package:fortuneboot/features/goods_keeper/goods_keeper.dart';
import 'package:fortuneboot/features/groups_books/groups_books.dart';
import 'package:fortuneboot/features/quick_add/quick_add.dart';
import 'package:fortuneboot/features/settings_diagnostics/settings_diagnostics.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

const String _kUiP11CertSha256 =
    '3083b59434de529af7d3cb746f3725762d7544064f4c26da147ac7580b0e24fe';

const String _kUiP11CertPem = '''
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

const String _kUiP11CertKeyPem = '''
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

SecurityContext _buildUiP11TlsContext() {
  return SecurityContext()
    ..useCertificateChainBytes(utf8.encode(_kUiP11CertPem))
    ..usePrivateKeyBytes(utf8.encode(_kUiP11CertKeyPem));
}

String _buildUiP11Jwt(int userId) {
  final String header = base64Url
      .encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'))
      .replaceAll('=', '');
  final String payload = base64Url
      .encode(
        utf8.encode(
          jsonEncode(<String, Object?>{
            'userId': userId,
            'exp': 1950000000,
            'tag': 'uip11',
          }),
        ),
      )
      .replaceAll('=', '');
  return '$header.$payload.sig_uip11';
}

Future<T> _runRealAsync<T extends Object>(
  WidgetTester tester,
  Future<T> Function() action,
) async {
  final T? res = await tester.runAsync<T>(action);
  if (res == null) {
    throw StateError('tester.runAsync unexpectedly returned null');
  }
  return res;
}

final Uint8List _kValidTinyPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
);

class _RecordingFilePickerPort implements FilePickerPort {
  int galleryCallCount = 0;
  int documentCallCount = 0;
  int legacyReceiptCallCount = 0;

  @override
  Future<List<PickedAttachmentDescriptor>> pickImageFromGallery({
    int maxImages = 1,
  }) async {
    galleryCallCount += 1;
    return <PickedAttachmentDescriptor>[
      PickedAttachmentDescriptor(
        fileName: 'gallery_photo_$galleryCallCount.png',
        sizeBytes: _kValidTinyPngBytes.length,
        bytes: _kValidTinyPngBytes,
        mimeType: 'image/png',
      ),
    ];
  }

  @override
  Future<List<PickedAttachmentDescriptor>> pickDocumentFile({
    int remainingQuota = AttachmentConstraints.maxAttachmentsPerOwner,
  }) async {
    documentCallCount += 1;
    final Uint8List pdfBytes =
        Uint8List.fromList(utf8.encode('%PDF-1.4 invoice'));
    return <PickedAttachmentDescriptor>[
      PickedAttachmentDescriptor(
        fileName: 'einvoice_$documentCallCount.pdf',
        sizeBytes: pdfBytes.length,
        bytes: pdfBytes,
        mimeType: 'application/pdf',
      ),
    ];
  }

  @override
  Future<List<PickedAttachmentDescriptor>> pickReceiptAttachments({
    int remainingQuota = AttachmentConstraints.maxAttachmentsPerOwner,
  }) {
    legacyReceiptCallCount += 1;
    return pickDocumentFile(remainingQuota: remainingQuota);
  }

  @override
  Future<PickedAttachmentDescriptor?> pickImportExcelFile() async => null;
}

class _PinnedTlsFixture {
  _PinnedTlsFixture({
    required this.server,
    required this.origin,
    required this.vault,
    required this.sessionVault,
    required this.outboxStore,
    required this.apiClient,
    required this.scopeCubit,
  });

  final HttpServer server;
  final ServerOriginKey origin;
  final InMemorySecureVault vault;
  final ActiveSessionVault sessionVault;
  final ServerRevocationOutboxStore outboxStore;
  final FortuneApiClient apiClient;
  final ActiveScopeCubit scopeCubit;

  Future<void> dispose() async {
    await scopeCubit.close();
    apiClient.close(force: true);
    await server.close(force: true);
  }
}

Future<_PinnedTlsFixture> _startPinnedTlsFixture({
  required Future<void> Function(
    HttpRequest req,
    Map<String, Object?> body,
    Uint8List rawBytes,
  ) onRequest,
  Set<String> permissions = const <String>{'*:*:*'},
  String roleKey = 'admin',
  int userId = 1,
  GroupRole groupRole = GroupRole.owner,
}) async {
  HttpOverrides.global = null;
  final HttpServer server = await HttpServer.bindSecure(
    InternetAddress.loopbackIPv4,
    0,
    _buildUiP11TlsContext(),
  );
  server.listen((HttpRequest req) async {
    final BytesBuilder bb = BytesBuilder(copy: false);
    await for (final List<int> chunk in req) {
      bb.add(chunk);
    }
    final Uint8List rawBytes = bb.takeBytes();
    final String rawBody = utf8.decode(rawBytes, allowMalformed: true);
    Map<String, Object?> parsed = const <String, Object?>{};
    if (rawBody.trim().isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(rawBody);
        if (decoded is Map<String, Object?>) {
          parsed = decoded;
        }
      } on Object {
        parsed = const <String, Object?>{};
      }
    }
    await onRequest(req, parsed, rawBytes);
  });

  final ServerOriginKey origin = ServerOriginKey.fromHostPort(
    host: '127.0.0.1',
    port: server.port,
  );
  final InMemorySecureVault vault = InMemorySecureVault();
  final TrustedCertFingerprintStore pinStore =
      TrustedCertFingerprintStore(secureVault: vault);
  await pinStore.savePinAndVerifyReadback(
    origin: origin,
    sha256Fingerprint: _kUiP11CertSha256,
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
  final ActiveSessionVault sessionVault = ActiveSessionVault(secureVault: vault);
  await sessionVault.establishSession(
    serverId: origin.originId,
    serverBaseUrl: origin.baseUri.toString(),
    userId: userId,
    jwtToken: _buildUiP11Jwt(userId),
  );
  final ServerRevocationOutboxStore outboxStore = ServerRevocationOutboxStore(
    secureVault: vault,
    tlsClientFactory: tlsFactory,
    clockTracker: clockTracker,
  );

  final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
    ..establishAuthenticatedSession(
      serverId: origin.originId,
      userId: userId,
      username: 'owner',
      roleKey: roleKey,
      permissions: permissions,
      groupId: 10,
      groupRole: groupRole,
      bookId: 100,
    );

  final FortuneApiClient apiClient = FortuneApiClient(
    origin: origin,
    tlsClientFactory: tlsFactory,
    activeSessionVault: sessionVault,
    outboxStore: outboxStore,
    clockTracker: clockTracker,
    scopeReader: scopeCubit,
  );

  return _PinnedTlsFixture(
    server: server,
    origin: origin,
    vault: vault,
    sessionVault: sessionVault,
    outboxStore: outboxStore,
    apiClient: apiClient,
    scopeCubit: scopeCubit,
  );
}

void _replyOk(HttpRequest req, Object? data) {
  req.response
    ..statusCode = 200
    ..headers.contentType = ContentType.json
    ..write(
      jsonEncode(<String, Object?>{
        'code': 0,
        'msg': 'ok',
        'data': data,
      }),
    )
    ..close();
}

Widget _wrapHigTestStage({
  required ActiveScopeCubit scopeCubit,
  required Widget child,
  AmountMaskCubit? maskCubit,
  BusinessModalHostCubit? modalHostCubit,
  double textScale = 1.0,
}) {
  final AmountMaskCubit effectiveMask = maskCubit ?? AmountMaskCubit();
  final BusinessModalHostCubit effectiveModal =
      modalHostCubit ?? BusinessModalHostCubit();
  final FortuneSemanticTheme semantic = FortuneSemanticTheme.resolve(
    brightness: Brightness.light,
  );

  return MultiBlocProvider(
    providers: <BlocProvider<dynamic>>[
      BlocProvider<ActiveScopeCubit>.value(value: scopeCubit),
      BlocProvider<AmountMaskCubit>.value(value: effectiveMask),
      BlocProvider<BusinessModalHostCubit>.value(value: effectiveModal),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('zh'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        extensions: <ThemeExtension<dynamic>>[semantic],
      ),
      builder: (BuildContext context, Widget? navigatorChild) {
        final MediaQueryData mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: HigTypographyScale(textScale)),
          child: navigatorChild ?? const SizedBox.shrink(),
        );
      },
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(
    'UI-P11 Gate #36: 月份选择器、单据命名统一与款项性质双向联动、全手势导航、首屏审计加载、对齐重构与三端相册/文件分流门禁',
    () {
      test(
        '36.1 静态架构、双语 JSON 词典对称性、单据标准命名统一与三端原生 MediaPicker 通道审计',
        () {
          final Map<String, Object?> zhMap = jsonDecode(
            File('lib/l10n/locales/zh_CN.json').readAsStringSync(),
          ) as Map<String, Object?>;
          final Map<String, Object?> enMap = jsonDecode(
            File('lib/l10n/locales/en_US.json').readAsStringSync(),
          ) as Map<String, Object?>;

          final List<String> zhKeys = zhMap.keys.toList();
          final List<String> enKeys = enMap.keys.toList();
          expect(zhKeys, equals(enKeys));
          expect(zhKeys.length, greaterThanOrEqualTo(2393));
          expect(
            zhKeys,
            equals(List<String>.of(zhKeys)..sort()),
            reason: 'zh_CN.json 必须保持严格字典序',
          );

          // 单据类型标准名称全平台严格统一为 报销单 / 债权单 / 债务单
          expect(zhMap['domain.order_type.1'], equals('报销单'));
          expect(zhMap['domain.order_type.2'], equals('债权单'));
          expect(zhMap['domain.order_type.3'], equals('债务单'));
          expect(enMap['domain.order_type.1'], equals('Expense Claim'));
          expect(enMap['domain.order_type.2'], equals('Receivable Order'));
          expect(enMap['domain.order_type.3'], equals('Payable Order'));

          expect(FinanceOrderType.reimbursement.labelZh, equals('报销单'));
          expect(FinanceOrderType.loanOut.labelZh, equals('债权单'));
          expect(FinanceOrderType.loanIn.labelZh, equals('债务单'));
          expect(FinanceOrderType.loanOut.labelEn, equals('Receivable Order'));
          expect(FinanceOrderType.loanIn.labelEn, equals('Payable Order'));

          for (final String v in zhMap.values.whereType<String>()) {
            expect(v.contains('借出（别人欠我）'), isFalse);
            expect(v.contains('借入（我欠别人）'), isFalse);
          }

          // 三端原生宿主 MediaPicker 通道与零宽泛存储权限核验
          final String iosPlugin =
              File('ios/Runner/MediaPickerPlugin.swift').readAsStringSync();
          expect(iosPlugin, contains('com.fortuneboot/media_picker'));
          expect(iosPlugin, contains('PHPickerViewController'));
          expect(iosPlugin, contains('UIDocumentPickerViewController'));
          expect(
            File('ios/Runner/AppDelegate.swift').readAsStringSync(),
            contains('FortuneMediaPickerPlugin.register'),
          );

          final String androidMain = File(
            'android/app/src/main/kotlin/com/fortuneboot/intelligent/MainActivity.kt',
          ).readAsStringSync();
          expect(androidMain, contains('com.fortuneboot/media_picker'));
          expect(androidMain, contains('pickImageFromGallery'));
          expect(androidMain, contains('pickDocumentFile'));
          final String androidManifest = File(
            'android/app/src/main/AndroidManifest.xml',
          ).readAsStringSync();
          expect(androidManifest.contains('READ_EXTERNAL_STORAGE'), isFalse);
          expect(androidManifest.contains('READ_MEDIA_IMAGES'), isFalse);

          final String ohosChannel = File(
            'ohos/entry/src/main/ets/picker/MediaPickerChannel.ets',
          ).readAsStringSync();
          expect(ohosChannel, contains('com.fortuneboot/media_picker'));
          expect(ohosChannel, contains('PhotoViewPicker'));
          expect(ohosChannel, contains('DocumentViewPicker'));
          expect(
            File('ohos/entry/src/main/ets/entryability/EntryAbility.ets')
                .readAsStringSync(),
            contains('MediaPickerChannel'),
          );
        },
      );

      testWidgets(
        '36.2 规格 1：总览左上角月份胶囊唤起 FbBillingMonthPickerSheet（年份步进、3x4 月份矩阵、未来月锁止、自定义账期副标、回到本月与右侧 ⓘ 职责解耦）',
        (WidgetTester tester) async {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = const Size(430, 932);
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final List<Map<String, String>> dashboardQueries =
              <Map<String, String>>[];

          final _PinnedTlsFixture fx = await _runRealAsync(
            tester,
            () => _startPinnedTlsFixture(
              onRequest: (
                HttpRequest req,
                Map<String, Object?> body,
                Uint8List rawBytes,
              ) async {
                final String path = req.uri.path;
                if (path == '/fortune/include/dashboard') {
                  dashboardQueries.add(req.uri.queryParameters);
                  final String start =
                      req.uri.queryParameters['startDate'] ?? '2026-07-25';
                  final bool isMay = start.startsWith('2026-05');
                  _replyOk(req, <String, Object?>{
                    'period': <String, Object?>{
                      'income': isMay ? '9800.00' : '15600.00',
                      'expense': isMay ? '3200.00' : '4500.00',
                      'surplus': isMay ? '6600.00' : '11100.00',
                    },
                    'previous': <String, Object?>{
                      'income': '10000.00',
                      'expense': '4000.00',
                      'surplus': '6000.00',
                    },
                    'totalAssets': '88000.00',
                    'totalLiabilities': '2000.00',
                    'netWorth': '86000.00',
                  });
                  return;
                }
                if (path == '/fortune/bill/getPage') {
                  _replyOk(req, <String, Object?>{
                    'rows': const <Object?>[],
                    'total': 0,
                  });
                  return;
                }
                if (path == '/fortune/financeOrder/summary') {
                  _replyOk(req, <String, Object?>{
                    'usingCount': 0,
                    'pendingBillCount': 0,
                    'reviewRequiredCount': 0,
                  });
                  return;
                }
                if (path == '/fortune/bill/statistics/categoryExpense') {
                  _replyOk(req, const <Object?>[]);
                  return;
                }
                _replyOk(req, const <String, Object?>{});
              },
            ),
          );

          final BusinessModalHostCubit modalHost = BusinessModalHostCubit();
          final DashboardPreferencesStore prefStore = DashboardPreferencesStore();
          await prefStore.writeBillingMonthStartDay(25);
          final DashboardCubit dashCubit = DashboardCubit(
            apiService: DashboardApiService(
              apiClientProvider: () => fx.apiClient,
            ),
            activeScopeCubit: fx.scopeCubit,
            preferencesStore: prefStore,
            modalHostCubit: modalHost,
            // 2026-08-18 + monthStartDay=25 -> 当前活跃账期锚定在 2026年7月 (2026-07-25 ~ 2026-08-24)
            serverLocalDateOverrideProvider: () => (2026, 8, 18),
            autoLoadOnInit: false,
          );
          addTearDown(() async {
            await dashCubit.close();
            await modalHost.close();
            await fx.dispose();
          });

          await tester.runAsync<void>(() => dashCubit.initializeAndRefresh());
          await tester.pumpWidget(
            _wrapHigTestStage(
              scopeCubit: fx.scopeCubit,
              modalHostCubit: modalHost,
              child: DashboardScreen(cubit: dashCubit),
            ),
          );
          await tester.pumpAndSettle();

          // 1. 右侧 ⓘ 按钮依然独立打开统计口径说明弹窗
          await tester.tap(
            find.byKey(
              const ValueKey<String>('dashboard_open_include_policy_btn'),
            ),
          );
          await tester.pump();
          expect(
            modalHost.state.activeRequest?.kind,
            equals(BusinessModalKind.includePolicy),
          );
          modalHost.closeModal();
          await tester.pumpAndSettle();

          // 2. 左上角账期胶囊唤起 FbBillingMonthPickerSheet，显示 2026年、实际账期副标，且未来月份 (9月) 禁用不可点
          expect(find.textContaining('2026年7月'), findsOneWidget);
          await tester.tap(
            find.byKey(const ValueKey<String>('dashboard_billing_period_badge')),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('fb_billing_month_picker_sheet')),
            findsOneWidget,
          );
          expect(
            find.byKey(
              const ValueKey<String>('month_picker_cycle_range_subtitle'),
            ),
            findsOneWidget,
          );
          expect(
            tester
                .getSize(
                  find.byKey(
                    const ValueKey<String>('month_picker_prev_year_btn'),
                  ),
                )
                .width,
            greaterThanOrEqualTo(44.0),
          );

          final int queriesBeforeFutureTap = dashboardQueries.length;
          await tester.tap(
            find.byKey(const ValueKey<String>('month_picker_month_9')),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('fb_billing_month_picker_sheet')),
            findsOneWidget,
          );
          expect(dashboardQueries.length, equals(queriesBeforeFutureTap));

          // 3. 点选可用历史月份 5月 -> 立即收起抽屉，按 2026-05-25 ~ 2026-06-24 重拉总览并刷新胶囊文案
          await tester.runAsync<void>(() async {
            await tester.tap(
              find.byKey(const ValueKey<String>('month_picker_month_5')),
            );
            await tester.pump();
            await Future<void>.delayed(const Duration(milliseconds: 120));
          });
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('fb_billing_month_picker_sheet')),
            findsNothing,
          );
          expect(dashCubit.state.selectedBillingYear, equals(2026));
          expect(dashCubit.state.selectedBillingMonth, equals(5));
          expect(dashboardQueries.last['periodType'], equals('3'));
          expect(dashboardQueries.last['startDate'], equals('2026-05-25'));
          expect(dashboardQueries.last['endDate'], equals('2026-06-24'));
          expect(find.textContaining('2026年5月'), findsOneWidget);

          // 4. 再次打开抽屉点击右上角「回到本月」 -> 复位至当前账期 2026年7月
          await tester.tap(
            find.byKey(const ValueKey<String>('dashboard_billing_period_badge')),
          );
          await tester.pumpAndSettle();
          await tester.runAsync<void>(() async {
            await tester.tap(
              find.byKey(
                const ValueKey<String>('month_picker_reset_current_btn'),
              ),
            );
            await tester.pump();
            await Future<void>.delayed(const Duration(milliseconds: 120));
          });
          await tester.pumpAndSettle();
          expect(dashCubit.state.selectedBillingYear, isNull);
          expect(dashboardQueries.last['startDate'], equals('2026-07-25'));
          expect(find.textContaining('2026年7月'), findsOneWidget);
          await tester.pump(const Duration(seconds: 16));
        },
      );

      testWidgets(
        '36.3 规格 2：记一笔关联报销单/债权单/债务单滑出「款项性质」单行选择器，与顶栏「支出/收入」双向智能联动并准确提交 orderComponent',
        (WidgetTester tester) async {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = const Size(430, 932);
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final List<Map<String, Object?>> submittedPayloads =
              <Map<String, Object?>>[];

          final _PinnedTlsFixture fx = await _runRealAsync(
            tester,
            () => _startPinnedTlsFixture(
              onRequest: (
                HttpRequest req,
                Map<String, Object?> body,
                Uint8List rawBytes,
              ) async {
                final String p = req.uri.path;
                if (p.contains('/fortune/account/') &&
                    p.endsWith('/getEnableList')) {
                  _replyOk(req, <Map<String, Object?>>[
                    <String, Object?>{
                      'accountId': 101,
                      'groupId': 10,
                      'accountName': '招商储蓄卡',
                      'accountType': 1,
                      'currencyCode': 'CNY',
                      'balance': '5000.00',
                      'include': true,
                      'canExpense': true,
                      'canIncome': true,
                      'canTransferOut': true,
                      'canTransferIn': true,
                      'enable': true,
                    },
                  ]);
                  return;
                }
                if (p == '/fortune/category/getList' ||
                    p.contains('/fortune/category/')) {
                  final String ct =
                      req.uri.queryParameters['categoryType'] ?? '';
                  final List<Map<String, Object?>> expCats =
                      <Map<String, Object?>>[
                    <String, Object?>{
                      'categoryId': 110,
                      'bookId': 100,
                      'categoryName': '借出垫付分类',
                      'categoryType': 1,
                      'parentId': -1,
                      'enable': true,
                    },
                  ];
                  final List<Map<String, Object?>> incCats =
                      <Map<String, Object?>>[
                    <String, Object?>{
                      'categoryId': 210,
                      'bookId': 100,
                      'categoryName': '借款收回分类',
                      'categoryType': 2,
                      'parentId': -1,
                      'enable': true,
                    },
                  ];
                  _replyOk(
                    req,
                    ct == '1'
                        ? expCats
                        : (ct == '2'
                            ? incCats
                            : <Map<String, Object?>>[...expCats, ...incCats]),
                  );
                  return;
                }
                if (p.contains('/fortune/tag/') ||
                    p.contains('/fortune/payee/') ||
                    p.contains('/fortune/member/') ||
                    p == '/fortune/currency') {
                  _replyOk(req, const <Object?>[]);
                  return;
                }
                if (p == '/fortune/bill/add' || p.endsWith('/entries')) {
                  if (body.isNotEmpty) {
                    submittedPayloads.add(body);
                  } else {
                    final String rawText =
                        utf8.decode(rawBytes, allowMalformed: true);
                    final RegExp jsonMatch =
                        RegExp(r'\{[\s\S]*"billType"[\s\S]*\}');
                    final Match? m = jsonMatch.firstMatch(rawText);
                    if (m != null) {
                      submittedPayloads.add(
                        jsonDecode(m.group(0)!) as Map<String, Object?>,
                      );
                    }
                  }
                  _replyOk(req, 9001);
                  return;
                }
                _replyOk(req, const <String, Object?>{});
              },
            ),
          );

          final EditorControllerRegistry registry = EditorControllerRegistry();
          final MaskedToastController toast = MaskedToastController();
          final QuickAddCubit qaCubit = await _runRealAsync<QuickAddCubit>(
            tester,
            () async {
              final QuickAddCubit c = QuickAddCubit(
                apiService:
                    QuickAddApiService(apiClientProvider: () => fx.apiClient),
                activeScopeCubit: fx.scopeCubit,
                dictionariesLookupPort: DictionariesApiService(
                  apiClientProvider: () => fx.apiClient,
                ),
                accountsLookupPort:
                    AccountsApiService(apiClientProvider: () => fx.apiClient),
                secureVault: fx.vault,
                toastController: toast,
              );
              await Future<void>.delayed(const Duration(milliseconds: 120));
              await c.refreshBookAndGroupMetadata();
              return c;
            },
          );
          addTearDown(() async {
            await qaCubit.close();
            registry.dispose();
            toast.dispose();
            await fx.dispose();
          });
          await tester.pumpWidget(
            _wrapHigTestStage(
              scopeCubit: fx.scopeCubit,
              child: Builder(
                builder: (BuildContext ctx) {
                  return StableEditorHost(
                    key: registry.stableEditorHostKey,
                    controllers: registry,
                    posture: PostureMetrics.fromMediaQuery(MediaQuery.of(ctx)),
                    quickAddCubit: qaCubit,
                    activeBookTitle: '日常主账本',
                    isExpandedSheet: true,
                  );
                },
              ),
            ),
          );
          await tester.pumpAndSettle();

          // 绑定进行中「债权单」(#702) -> 自动展开更多选项并滑出单行对称「款项性质」[借出本金 | 收回本金 | 利息收入]
          final FinanceOrderQuickAddContextDto receivableOrder =
              FinanceOrderQuickAddContextDto(
            orderId: 702,
            bookId: 100,
            title: '小王周转债权单',
            orderType: 2,
            status: 200,
            version: 1,
            currencyCode: 'CNY',
            reconciliationStatus: 'READY',
            pendingAmount: DecimalMoney.parse('1000.00'),
            allowedEntryActions: const <String>[
              'LOAN_OUT',
              'LOAN_RECOVER',
              'INTEREST_IN',
              'FEE',
              'WRITE_OFF',
            ],
          );
          await tester.runAsync<bool>(
            () => qaCubit.bindSelectedOrderOption(receivableOrder),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(
              const ValueKey<String>('editor_bill_type_segmented_control'),
            ),
            findsOneWidget,
          );
          expect(
            find.byKey(
              const ValueKey<String>('quick_add_order_entry_action_row'),
            ),
            findsOneWidget,
          );
          final Finder natureRow = find.byKey(
            const ValueKey<String>('quick_add_order_entry_action_row'),
          );
          expect(find.text('款项性质'), findsOneWidget);
          expect(
            find.descendant(of: natureRow, matching: find.text('借出本金')),
            findsOneWidget,
          );
          expect(
            find.descendant(of: natureRow, matching: find.text('收回本金')),
            findsOneWidget,
          );
          expect(
            find.descendant(of: natureRow, matching: find.text('利息收入')),
            findsOneWidget,
          );
          expect(qaCubit.state.orderAction?.actionCode, equals('LOAN_OUT'));
          expect(qaCubit.state.billType, equals(9));

          // 1. 点击「收回本金」 -> 顶栏分段自动切向「收入」(value=2)，分类树切换为收入域，且单据保持绑定
          final Finder recoverChip = find.byKey(
            const ValueKey<String>('quick_add_order_action_LOAN_RECOVER'),
          );
          await tester.scrollUntilVisible(
            recoverChip,
            60.0,
            scrollable: find
                .descendant(
                  of: find.byKey(
                    const ValueKey<String>('stable_editor_form_scroll'),
                  ),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.pumpAndSettle();
          await tester.runAsync<void>(() async {
            await tester.tap(recoverChip);
            await tester.pump();
          });
          await tester.pumpAndSettle();

          expect(qaCubit.state.orderContext?.orderId, equals(702));
          expect(qaCubit.state.orderAction?.actionCode, equals('LOAN_RECOVER'));
          expect(qaCubit.state.billType, equals(10));
          final HigSegmentedControl<int> topSegAfterRecover =
              tester.widget<HigSegmentedControl<int>>(
            find.byKey(
              const ValueKey<String>('editor_bill_type_segmented_control'),
            ),
          );
          expect(topSegAfterRecover.selectedValue, equals(2));

          // 2. 点击「利息收入」 -> billType=2, orderComponent=INTEREST
          await tester.runAsync<void>(() async {
            await tester.tap(
              find.byKey(
                const ValueKey<String>('quick_add_order_action_INTEREST_IN'),
              ),
            );
            await tester.pump();
          });
          await tester.pumpAndSettle();
          expect(qaCubit.state.orderAction?.actionCode, equals('INTEREST_IN'));
          expect(qaCubit.state.billType, equals(2));

          // 3. 用户反向点击顶栏「支出」页签 -> 不解绑单据，智能切回该债权单支出侧默认性质「借出本金」(billType=9)
          await tester.runAsync<void>(() async {
            await tester.tap(
              find.byKey(const ValueKey<String>('editor_bill_type_1')),
            );
            await tester.pump();
          });
          await tester.pumpAndSettle();
          expect(qaCubit.state.orderContext?.orderId, equals(702));
          expect(qaCubit.state.orderAction?.actionCode, equals('LOAN_OUT'));
          expect(qaCubit.state.billType, equals(9));

          // 输入金额并提交 -> 精确携带 orderId=702, billType=9, orderComponent=PRINCIPAL
          qaCubit
            ..handleNumericKeypadKey('3', hideAmounts: false)
            ..handleNumericKeypadKey('0', hideAmounts: false)
            ..handleNumericKeypadKey('0', hideAmounts: false);
          await tester.pump();
          await tester.runAsync<QuickAddCommitOutcome?>(() => qaCubit.submit());
          await tester.pump(const Duration(seconds: 5));
          expect(submittedPayloads, isNotEmpty);
          expect(submittedPayloads.last['orderId'], equals(702));
          expect(submittedPayloads.last['billType'], equals(9));
          expect(submittedPayloads.last['orderComponent'], equals('PRINCIPAL'));

          // 4. 绑定状态下点击顶栏「转账」 -> 主动解绑关联单据并进入普通转账态 (billType=3)
          await tester.runAsync<bool>(
            () => qaCubit.bindSelectedOrderOption(receivableOrder),
          );
          await tester.pumpAndSettle();
          await tester.runAsync<void>(() async {
            await tester.tap(
              find.byKey(const ValueKey<String>('editor_bill_type_3')),
            );
            await tester.pump();
            await Future<void>.delayed(const Duration(milliseconds: 80));
          });
          await tester.pumpAndSettle();
          expect(qaCubit.state.orderContext, isNull);
          expect(qaCubit.state.billType, equals(3));
          await tester.pump(const Duration(seconds: 16));
        },
      );

      testWidgets(
        '36.4 规格 3：四大主 Tab PageView 左右横滑（状态保活 + 跨栏点击零闪烁 + 锁屏禁滑）与二级子页全屏防冲突右滑返回',
        (WidgetTester tester) async {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = const Size(430, 932);
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final GlobalKey<AdaptivePostureShellState> shellKey =
              GlobalKey<AdaptivePostureShellState>();
          final ActiveScopeCubit scopeCubit = ActiveScopeCubit();
          final InMemorySecureVault vault = InMemorySecureVault();
          final AppLockController lockCtrl = AppLockController(
            secureVault: vault,
            legacyVerifierDriver: InMemoryLegacyVerifierDriver(),
          );
          addTearDown(() async {
            await lockCtrl.close();
            await scopeCubit.close();
          });

          await tester.pumpWidget(
            MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<ActiveScopeCubit>.value(value: scopeCubit),
                BlocProvider<AmountMaskCubit>(create: (_) => AmountMaskCubit()),
                BlocProvider<ReceiptOwnerCubit>(
                  create: (_) => ReceiptOwnerCubit(),
                ),
                BlocProvider<BusinessModalHostCubit>(
                  create: (_) => BusinessModalHostCubit(),
                ),
                BlocProvider<AppLockController>.value(value: lockCtrl),
              ],
              child: MaterialApp(
                locale: const Locale('zh'),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                theme: ThemeData(
                  useMaterial3: true,
                  extensions: <ThemeExtension<dynamic>>[
                    FortuneSemanticTheme.resolve(brightness: Brightness.light),
                  ],
                ),
                home: AdaptivePostureShell(key: shellKey),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // 1. 在总览 (Tab 0) 向下滚动 160pt，再连续向左横滑切过 0 -> 1 -> 2 -> 3，随后跨栏点回 0，断言滚动偏移量保活未丢失
          final ScrollableState dashScrollState = tester.state<ScrollableState>(
            find
                .descendant(
                  of: find.byKey(
                    const ValueKey<String>('main_dashboard_stage_scroll'),
                  ),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          dashScrollState.position.jumpTo(160.0);
          await tester.pump();
          expect(dashScrollState.position.pixels, closeTo(160.0, 0.5));

          for (int targetTab = 1; targetTab <= 3; targetTab++) {
            await tester.fling(
              find.byType(PageView),
              const Offset(-300.0, 0.0),
              1200.0,
            );
            await tester.pumpAndSettle();
            expect(
              tester
                  .widget<HigFloatingGlassDock>(
                    find.byType(HigFloatingGlassDock),
                  )
                  .selectedNavIndex,
              equals(targetTab),
            );
          }

          // 点击底部导航坞跨栏跳回 Tab 0 (总览) -> 零闪烁一步到位且 160pt 滚动位置完整保活
          await tester.tap(
            find.byKey(const ValueKey<String>('primary_nav_slot_0')),
          );
          await tester.pumpAndSettle();
          expect(dashScrollState.position.pixels, closeTo(160.0, 0.5));

          // 2. 进入二级页（分组与账本管理）测试左边缘 0~44pt 右滑返回与中部空白区域右滑返回
          shellKey.currentState!.showSecondarySubView(
            ShellSecondarySubView.groupsBooksGovernance,
          );
          await tester.pumpAndSettle();
          expect(
            shellKey.currentState!.activeSubView,
            equals(ShellSecondarySubView.groupsBooksGovernance),
          );
          expect(
            find.byKey(
              const ValueKey<String>('hig_secondary_swipe_back_wrapper'),
            ),
            findsOneWidget,
          );

          await tester.timedDragFrom(
            const Offset(16.0, 420.0),
            const Offset(140.0, 6.0),
            const Duration(milliseconds: 180),
          );
          await tester.pumpAndSettle();
          expect(
            shellKey.currentState!.activeSubView,
            equals(ShellSecondarySubView.none),
          );

          // 再次进入二级页（偏好设置），在屏幕中部空白区域 (x=180 -> x=310, dy=4) 右滑返回
          shellKey.currentState!.showSecondarySubView(
            ShellSecondarySubView.globalPreferencesCenter,
          );
          await tester.pumpAndSettle();
          expect(
            shellKey.currentState!.activeSubView,
            equals(ShellSecondarySubView.globalPreferencesCenter),
          );
          await tester.timedDragFrom(
            const Offset(180.0, 500.0),
            const Offset(130.0, 4.0),
            const Duration(milliseconds: 180),
          );
          await tester.pumpAndSettle();
          expect(
            shellKey.currentState!.activeSubView,
            equals(ShellSecondarySubView.none),
          );

          // 3. 启用并触发 AppLock 锁定态 -> 主 Tab 横滑与二级页右滑返回均被严密阻断
          await tester.runAsync<bool>(
            () => lockCtrl.configurePinFromSettings(
              newPin: '246810',
              confirmPin: '246810',
            ),
          );
          lockCtrl.lockImmediately();
          await tester.pumpAndSettle();
          expect(lockCtrl.state.isLocked, isTrue);

          await tester.fling(
            find.byType(PageView),
            const Offset(-300.0, 0.0),
            1200.0,
          );
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<HigFloatingGlassDock>(find.byType(HigFloatingGlassDock))
                .selectedNavIndex,
            equals(0),
          );

          shellKey.currentState!.showSecondarySubView(
            ShellSecondarySubView.currenciesCenter,
          );
          await tester.pumpAndSettle();
          await tester.timedDragFrom(
            const Offset(20.0, 420.0),
            const Offset(150.0, 0.0),
            const Duration(milliseconds: 180),
          );
          await tester.pumpAndSettle();
          expect(
            shellKey.currentState!.activeSubView,
            equals(ShellSecondarySubView.currenciesCenter),
          );
        },
      );

      testWidgets(
        '36.5 规格 4：诊断与审计中心首次进入无需来回切 Tab 即自动加载「登录日志」，且无权限角色保持 0 越权网络请求',
        (WidgetTester tester) async {
          int loginLogsHits = 0;
          int operLogsHits = 0;

          final _PinnedTlsFixture adminFx = await _runRealAsync(
            tester,
            () => _startPinnedTlsFixture(
              onRequest: (
                HttpRequest req,
                Map<String, Object?> body,
                Uint8List rawBytes,
              ) async {
                if (req.uri.path == '/logs/loginLogs') {
                  loginLogsHits += 1;
                  _replyOk(req, <String, Object?>{
                    'rows': <Map<String, Object?>>[
                      <String, Object?>{
                        'infoId': 1,
                        'username': 'owner',
                        'ipAddress': '127.0.0.1',
                        'loginLocation': 'Local',
                        'browser': 'FortuneBoot App',
                        'os': 'iOS',
                        'status': 1,
                        'msg': '登录成功',
                        'loginTime': '2026-12-29 10:00:00',
                      },
                    ],
                    'total': 1,
                  });
                  return;
                }
                if (req.uri.path == '/logs/operationLogs') {
                  operLogsHits += 1;
                  _replyOk(req, <String, Object?>{
                    'rows': const <Object?>[],
                    'total': 0,
                  });
                  return;
                }
                _replyOk(req, const <String, Object?>{});
              },
            ),
          );

          final DiagnosticsLogsCubit adminDiagCubit = DiagnosticsLogsCubit(
            apiService: AuditLogsApiService(
              apiClientProvider: () => adminFx.apiClient,
            ),
            activeScopeCubit: adminFx.scopeCubit,
            ringLogger: SanitizedRingLogger(),
          );
          addTearDown(() async {
            await adminDiagCubit.close();
            await adminFx.dispose();
          });

          await tester.runAsync<void>(() async {
            await tester.pumpWidget(
              _wrapHigTestStage(
                scopeCubit: adminFx.scopeCubit,
                child: DiagnosticsAuditCenterView(cubit: adminDiagCubit),
              ),
            );
            await Future<void>.delayed(const Duration(milliseconds: 120));
          });
          await tester.pumpAndSettle();

          expect(loginLogsHits, equals(1));
          expect(adminDiagCubit.state.loginLogs.length, equals(1));
          expect(find.text('owner · 登录成功'), findsOneWidget);

          // 无审计权限普通成员首次进入：0 次越权请求并自动落位至本机脱敏诊断日志页签
          loginLogsHits = 0;
          operLogsHits = 0;
          final _PinnedTlsFixture commonFx = await _runRealAsync(
            tester,
            () => _startPinnedTlsFixture(
              userId: 88,
              roleKey: 'common',
              permissions: const <String>{},
              groupRole: GroupRole.actor,
              onRequest: (
                HttpRequest req,
                Map<String, Object?> body,
                Uint8List rawBytes,
              ) async {
                if (req.uri.path == '/logs/loginLogs') {
                  loginLogsHits += 1;
                }
                if (req.uri.path == '/logs/operationLogs') {
                  operLogsHits += 1;
                }
                _replyOk(req, const <String, Object?>{});
              },
            ),
          );
          final DiagnosticsLogsCubit commonDiagCubit = DiagnosticsLogsCubit(
            apiService: AuditLogsApiService(
              apiClientProvider: () => commonFx.apiClient,
            ),
            activeScopeCubit: commonFx.scopeCubit,
            ringLogger: SanitizedRingLogger()
              ..info('diag', 'UI-P11 local ring ready'),
          );
          addTearDown(() async {
            await commonDiagCubit.close();
            await commonFx.dispose();
          });

          await tester.runAsync<void>(() async {
            await tester.pumpWidget(
              _wrapHigTestStage(
                scopeCubit: commonFx.scopeCubit,
                child: DiagnosticsAuditCenterView(cubit: commonDiagCubit),
              ),
            );
            await Future<void>.delayed(const Duration(milliseconds: 80));
          });
          await tester.pumpAndSettle();
          expect(loginLogsHits, equals(0));
          expect(operLogsHits, equals(0));
          expect(
            commonDiagCubit.state.activeTab,
            equals(DiagnosticsCenterTab.localSanitizedLogs),
          );
          await tester.pump(const Duration(seconds: 16));
        },
      );

      testWidgets(
        '36.6 规格 5 & 6：偏好设置收支配色 4 行像素级对齐 (+100.00/-100.00 等宽列) 与分组账本页四处排版重塑（1.0x & 3.0x 零溢出）',
        (WidgetTester tester) async {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = const Size(390, 844);
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
            ..establishAuthenticatedSession(
              serverId: 'https://127.0.0.1:8443',
              userId: 1,
              username: 'owner',
              groupId: 10,
              groupRole: GroupRole.owner,
              bookId: 100,
            );
          final AmountMaskCubit maskCubit = AmountMaskCubit();
          final AppPreferencesCubit prefsCubit = AppPreferencesCubit(
            amountMaskCubit: maskCubit,
          );
          addTearDown(() async {
            await prefsCubit.close();
            await maskCubit.close();
            await scopeCubit.close();
          });

          // 1. 规格 5：收支配色方案 4 行等宽左缘/右缘像素级对齐校验
          await tester.pumpWidget(
            _wrapHigTestStage(
              scopeCubit: scopeCubit,
              maskCubit: maskCubit,
              child: GlobalPreferencesView(cubit: prefsCubit),
            ),
          );
          await tester.pumpAndSettle();

          final Finder rowA =
              find.byKey(const ValueKey<String>('pref_finance_color_modeA'));
          final Finder rowB =
              find.byKey(const ValueKey<String>('pref_finance_color_modeB'));
          final Finder rowC =
              find.byKey(const ValueKey<String>('pref_finance_color_modeC'));
          final Finder rowD =
              find.byKey(const ValueKey<String>('pref_finance_color_modeD'));
          await tester.ensureVisible(rowD);
          await tester.pumpAndSettle();

          final Rect rectA = tester.getRect(rowA);
          final Rect rectB = tester.getRect(rowB);
          final Rect rectC = tester.getRect(rowC);
          final Rect rectD = tester.getRect(rowD);
          expect(rectA.left, closeTo(rectB.left, 0.01));
          expect(rectB.left, closeTo(rectC.left, 0.01));
          expect(rectC.left, closeTo(rectD.left, 0.01));
          expect(rectA.right, closeTo(rectB.right, 0.01));
          expect(rectB.right, closeTo(rectC.right, 0.01));
          expect(rectC.right, closeTo(rectD.right, 0.01));
          expect(find.text('+100.00'), findsNWidgets(4));
          expect(find.text('-100.00'), findsNWidgets(4));

          // 360x780 @ 3.0x 极限字阶零溢出
          tester.view.physicalSize = const Size(360, 780);
          await tester.pumpWidget(
            _wrapHigTestStage(
              scopeCubit: scopeCubit,
              maskCubit: maskCubit,
              textScale: 3.0,
              child: GlobalPreferencesView(cubit: prefsCubit),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // 2. 规格 6：GroupsBooksGovernanceView 四处排版与对齐校验
          tester.view.physicalSize = const Size(390, 844);
          final _PinnedTlsFixture gbFx = await _runRealAsync(
            tester,
            () => _startPinnedTlsFixture(
              onRequest: (
                HttpRequest req,
                Map<String, Object?> body,
                Uint8List rawBytes,
              ) async {
                final String p = req.uri.path;
                if (p == '/fortune/group/getEnableList') {
                  _replyOk(req, <Map<String, Object?>>[
                    <String, Object?>{
                      'groupId': 10,
                      'groupName': '家庭共享组',
                      'defaultCurrency': 'CNY',
                      'defaultBookId': 100,
                      'defaultBookName': '日常主账本',
                      'roleType': 1,
                      'roleTypeDesc': '管理员',
                      'enable': true,
                    },
                    <String, Object?>{
                      'groupId': 20,
                      'groupName': '个人副业组',
                      'defaultCurrency': 'USD',
                      'defaultBookId': 200,
                      'defaultBookName': '副业账本',
                      'roleType': 1,
                      'roleTypeDesc': '管理员',
                      'enable': true,
                    },
                  ]);
                  return;
                }
                if (p == '/fortune/group/getPage') {
                  _replyOk(req, <String, Object?>{
                    'rows': <Map<String, Object?>>[
                      <String, Object?>{
                        'groupId': 10,
                        'groupName': '家庭共享组',
                        'defaultCurrency': 'CNY',
                        'defaultBookId': 100,
                        'defaultBookName': '日常主账本',
                        'roleType': 1,
                        'roleTypeDesc': '管理员',
                        'enable': true,
                      },
                      <String, Object?>{
                        'groupId': 20,
                        'groupName': '个人副业组',
                        'defaultCurrency': 'USD',
                        'defaultBookId': 200,
                        'defaultBookName': '副业账本',
                        'roleType': 1,
                        'roleTypeDesc': '管理员',
                        'enable': true,
                      },
                    ],
                    'total': 2,
                  });
                  return;
                }
                if (p == '/fortune/group/getDefaultGroupId') {
                  _replyOk(req, 10);
                  return;
                }
                if (p == '/fortune/group/getRoleTypes') {
                  _replyOk(req, <Map<String, Object?>>[
                    <String, Object?>{'value': 1, 'label': '管理员'},
                    <String, Object?>{'value': 2, 'label': '协作者'},
                    <String, Object?>{'value': 3, 'label': '访客'},
                  ]);
                  return;
                }
                if (p.endsWith('/getGroupUser')) {
                  _replyOk(req, <Map<String, Object?>>[
                    <String, Object?>{
                      'id': 901,
                      'userId': 1,
                      'username': 'owner',
                      'nickname': '户主本人',
                      'roleType': 1,
                    },
                    <String, Object?>{
                      'id': 902,
                      'userId': 2,
                      'username': 'partner',
                      'nickname': '家庭搭档',
                      'roleType': 2,
                    },
                  ]);
                  return;
                }
                if (p == '/fortune/book/base/getPage') {
                  _replyOk(req, <String, Object?>{
                    'rows': const <Object?>[],
                    'total': 0,
                  });
                  return;
                }
                if (p == '/fortune/account/getEnableList') {
                  _replyOk(req, const <Object?>[]);
                  return;
                }
                _replyOk(req, const <String, Object?>{});
              },
            ),
          );

          final GroupsBooksCubit gbCubit = GroupsBooksCubit(
            apiService: GroupsBooksApiService(
              apiClientProvider: () => gbFx.apiClient,
            ),
            activeScopeCubit: gbFx.scopeCubit,
          );
          addTearDown(() async {
            await gbCubit.close();
            await gbFx.dispose();
          });

          await tester.runAsync<void>(() => gbCubit.initialize());
          await tester.runAsync<void>(
            () => gbCubit.selectTab(GroupsBooksManageTab.groups),
          );
          await tester.pumpWidget(
            _wrapHigTestStage(
              scopeCubit: gbFx.scopeCubit,
              child: GroupsBooksGovernanceView(
                cubit: gbCubit,
                autoInitializeOnMount: false,
              ),
            ),
          );
          await tester.pumpAndSettle();

          // 区域 1：顶栏三等分通栏分段控制器（分组 | 成员 | 账本）与下方卡片左右严格齐平
          final Rect topTabsRect = tester.getRect(
            find.byKey(const ValueKey<String>('groups_books_tabs_wrap')),
          );
          final Rect firstGroupCardRect = tester.getRect(
            find.byKey(const ValueKey<String>('group_card_10')),
          );
          expect(topTabsRect.left, closeTo(firstGroupCardRect.left, 0.01));
          expect(topTabsRect.right, closeTo(firstGroupCardRect.right, 0.01));
          expect(
            find.byKey(const ValueKey<String>('groups_books_tab_recycle')),
            findsNothing,
          );

          // 区域 2：分组卡片底部仅 2 个对称等宽按钮，点击「管理分组」弹出 HIG 底部操作菜单
          final Rect leftBtn20 = tester.getRect(
            find.byKey(const ValueKey<String>('group_activate_btn_20')),
          );
          final Rect rightBtn20 = tester.getRect(
            find.byKey(const ValueKey<String>('group_manage_sheet_btn_20')),
          );
          expect(leftBtn20.width, closeTo(rightBtn20.width, 0.5));
          await tester.tap(
            find.byKey(const ValueKey<String>('group_manage_sheet_btn_20')),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('group_actions_sheet_20')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('group_set_default_btn_20')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('group_delete_btn_20')),
            findsOneWidget,
          );
          Navigator.of(
            tester.element(
              find.byKey(const ValueKey<String>('group_actions_sheet_20')),
            ),
          ).pop();
          await tester.pumpAndSettle();

          // 区域 3 & 4：切至「成员」页签，核验三等分角色选择器与全宽 48pt 发送邀请按钮左右齐平，且本人仅显静态「本人」、他人显「移除」
          await tester.runAsync<void>(
            () => gbCubit.selectTab(GroupsBooksManageTab.members),
          );
          await tester.pumpAndSettle();

          final Rect roleSegRect = tester.getRect(
            find.byKey(const ValueKey<String>('member_invite_role_segmented')),
          );
          final Rect inviteBtnRect = tester.getRect(
            find.byKey(const ValueKey<String>('member_invite_submit_btn')),
          );
          expect(roleSegRect.left, closeTo(inviteBtnRect.left, 0.01));
          expect(roleSegRect.right, closeTo(inviteBtnRect.right, 0.01));
          expect(inviteBtnRect.height, closeTo(48.0, 0.5));

          expect(
            find.byKey(const ValueKey<String>('member_self_label_901')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('member_remove_btn_901')),
            findsNothing,
          );
          expect(
            find.byKey(const ValueKey<String>('member_remove_btn_902')),
            findsOneWidget,
          );
          await tester.pump(const Duration(seconds: 16));
        },
      );

      testWidgets(
        '36.7 规格 7：com.fortuneboot/media_picker 通道契约、修改头像直通手机相册、记一笔与归物添加附件弹出 HIG 相册/本地文件分流菜单',
        (WidgetTester tester) async {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = const Size(430, 932);
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          // 1. 验证 PlatformFilePickerAdapter 与原生 MethodChannel('com.fortuneboot/media_picker') 真实协议编解码
          const MethodChannel mediaChannel = MethodChannel(
            kMediaPickerChannelName,
          );
          final List<String> invokedNativeMethods = <String>[];
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(mediaChannel, (MethodCall call) async {
            invokedNativeMethods.add(call.method);
            if (call.method == 'pickImageFromGallery') {
              return <Map<String, Object?>>[
                <String, Object?>{
                  'fileName': 'album_receipt.png',
                  'sizeBytes': _kValidTinyPngBytes.length,
                  'bytes': _kValidTinyPngBytes,
                  'mimeType': 'image/png',
                },
              ];
            }
            if (call.method == 'pickDocumentFile') {
              final Uint8List pdfBytes =
                  Uint8List.fromList(utf8.encode('%PDF-1.4 doc'));
              return <Map<String, Object?>>[
                <String, Object?>{
                  'fileName': 'vat_invoice.pdf',
                  'sizeBytes': pdfBytes.length,
                  'bytes': pdfBytes,
                  'mimeType': 'application/pdf',
                },
              ];
            }
            return null;
          });
          addTearDown(() {
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
                .setMockMethodCallHandler(mediaChannel, null);
          });

          for (final String mobileOs in <String>['ios', 'android', 'ohos']) {
            final PlatformFilePickerAdapter adapter = PlatformFilePickerAdapter(
              operatingSystemOverride: mobileOs,
            );
            final List<PickedAttachmentDescriptor> galleryItems =
                await adapter.pickImageFromGallery(maxImages: 3);
            expect(galleryItems.single.fileName, equals('album_receipt.png'));
            final List<PickedAttachmentDescriptor> docItems =
                await adapter.pickDocumentFile(remainingQuota: 5);
            expect(docItems.single.fileName, equals('vat_invoice.pdf'));
          }
          expect(
            invokedNativeMethods,
            equals(<String>[
              'pickImageFromGallery',
              'pickDocumentFile',
              'pickImageFromGallery',
              'pickDocumentFile',
              'pickImageFromGallery',
              'pickDocumentFile',
            ]),
          );

          // 2. 验证「个人资料 -> 修改头像」直接调用 pickImageFromGallery（0 次文档管理器调用）
          int avatarUploadHits = 0;
          final _PinnedTlsFixture avatarFx = await _runRealAsync(
            tester,
            () => _startPinnedTlsFixture(
              onRequest: (
                HttpRequest req,
                Map<String, Object?> body,
                Uint8List rawBytes,
              ) async {
                if (req.uri.path == '/system/user/profile/avatar') {
                  avatarUploadHits += 1;
                  _replyOk(req, <String, Object?>{
                    'imgUrl': '/profile/avatar/gallery_photo_1.png',
                  });
                  return;
                }
                _replyOk(req, const <String, Object?>{});
              },
            ),
          );

          final _RecordingFilePickerPort recordingPicker =
              _RecordingFilePickerPort();
          final SysProfileApiService profileSvc = SysProfileApiService(
            apiClientProvider: () => avatarFx.apiClient,
            activeSessionVault: avatarFx.sessionVault,
            outboxStore: avatarFx.outboxStore,
            activeScopeCubit: avatarFx.scopeCubit,
          );
          final UserProfileCubit profileCubit = UserProfileCubit(
            profilePort: profileSvc,
            activeScopeCubit: avatarFx.scopeCubit,
            groupsPrecheckPort: GroupsBooksApiService(
              apiClientProvider: () => avatarFx.apiClient,
            ),
            filePickerPort: recordingPicker,
          );

          final EditorControllerRegistry registry = EditorControllerRegistry();
          final QuickAddCubit qaCubit = QuickAddCubit(
            apiService: QuickAddApiService(apiClientProvider: () => null),
            activeScopeCubit: avatarFx.scopeCubit,
            dictionariesLookupPort:
                DictionariesApiService(apiClientProvider: () => null),
            accountsLookupPort:
                AccountsApiService(apiClientProvider: () => null),
            filePickerPort: recordingPicker,
          );
          final GoodsKeeperCubit goodsCubit = GoodsKeeperCubit(
            apiService: GoodsKeeperApiService(apiClientProvider: () => null),
            activeScopeCubit: avatarFx.scopeCubit,
            filePickerPort: recordingPicker,
          );

          addTearDown(() async {
            await goodsCubit.close();
            await qaCubit.close();
            registry.dispose();
            await profileCubit.close();
            await avatarFx.dispose();
          });

          final bool avatarOk = await _runRealAsync<bool>(
            tester,
            () => profileCubit.pickOrUploadAvatar(),
          );
          expect(avatarOk, isTrue);
          expect(avatarUploadHits, equals(1));
          expect(recordingPicker.galleryCallCount, equals(1));
          expect(recordingPicker.documentCallCount, equals(0));

          // 3. 验证「记一笔 -> 曲别针附件按钮」弹出 Apple HIG 分流菜单，分别精准路由至相册与本地文件
          await tester.pumpWidget(
            _wrapHigTestStage(
              scopeCubit: avatarFx.scopeCubit,
              child: Builder(
                builder: (BuildContext ctx) {
                  return StableEditorHost(
                    key: registry.stableEditorHostKey,
                    controllers: registry,
                    posture: PostureMetrics.fromMediaQuery(MediaQuery.of(ctx)),
                    quickAddCubit: qaCubit,
                    activeBookTitle: '日常主账本',
                    isExpandedSheet: true,
                  );
                },
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(
            find.byKey(const ValueKey<String>('quick_add_pick_attachment_btn')),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('hig_attachment_source_sheet')),
            findsOneWidget,
          );
          expect(find.text('从手机相册选择图片'), findsOneWidget);
          expect(find.text('选择本地文件（PDF / 发票 / 文档）'), findsOneWidget);

          await tester.tap(
            find.byKey(
              const ValueKey<String>('attachment_source_pick_gallery_btn'),
            ),
          );
          await tester.pumpAndSettle();
          expect(recordingPicker.galleryCallCount, equals(2));
          expect(qaCubit.state.newAttachments.length, equals(1));

          await tester.tap(
            find.byKey(const ValueKey<String>('quick_add_pick_attachment_btn')),
          );
          await tester.pumpAndSettle();
          await tester.tap(
            find.byKey(
              const ValueKey<String>('attachment_source_pick_document_btn'),
            ),
          );
          await tester.pumpAndSettle();
          expect(recordingPicker.documentCallCount, equals(1));
          expect(qaCubit.state.newAttachments.length, equals(2));

          // 4. 验证「归物管理 -> 添加附件」同样弹出 Apple HIG 分流菜单并路由至对应通道
          await tester.pumpWidget(
            _wrapHigTestStage(
              scopeCubit: avatarFx.scopeCubit,
              child: GoodsKeeperScreen(cubit: goodsCubit),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(
            find.byKey(const ValueKey<String>('goods_open_create_btn')),
          );
          await tester.pumpAndSettle();

          final Finder goodsPickBtn = find.byKey(
            const ValueKey<String>('goods_pick_attachments_btn'),
          );
          await tester.ensureVisible(goodsPickBtn);
          await tester.pumpAndSettle();
          await tester.tap(goodsPickBtn);
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('hig_attachment_source_sheet')),
            findsOneWidget,
          );
          await tester.tap(
            find.byKey(
              const ValueKey<String>('attachment_source_pick_gallery_btn'),
            ),
          );
          await tester.pumpAndSettle();
          expect(recordingPicker.galleryCallCount, equals(3));
          expect(goodsCubit.state.form.newAttachments.length, equals(1));
          await tester.pump(const Duration(seconds: 16));
        },
      );
    },
  );
}

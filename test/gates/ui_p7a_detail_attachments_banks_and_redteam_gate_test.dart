import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/app/shell/hig_shell_chrome.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/auth_onboarding/auth_onboarding.dart';
import 'package:fortuneboot/features/bills/bills.dart';
import 'package:fortuneboot/features/finance_orders/finance_orders.dart';
import 'package:fortuneboot/features/goods_keeper/goods_keeper.dart';
import 'package:fortuneboot/features/settings_diagnostics/settings_diagnostics.dart';
import 'package:fortuneboot/features/stats_insights/stats_insights.dart';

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

const String _kValid1x1PngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

final String _kValidPdfBase64 = base64Encode(utf8.encode('%PDF-1.7\n%%EOF\n'));
final String _kValidZipBase64 = base64Encode(
  Uint8List.fromList(<int>[0x50, 0x4B, 0x03, 0x04, 0x14, 0x00, 0x00, 0x00]),
);
final String _kValidXlsxBase64 = base64Encode(
  Uint8List.fromList(<int>[0x50, 0x4B, 0x03, 0x04, 0x0A, 0x00, 0x02, 0x00]),
);

String _buildTestJwt({int userId = 18}) {
  final String header = base64Url
      .encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'))
      .replaceAll('=', '');
  final String payload = base64Url
      .encode(
        utf8.encode('{"sub":"$userId","exp":2000000000}'),
      )
      .replaceAll('=', '');
  return '$header.$payload.sig';
}

class _P7aTlsHarness {
  _P7aTlsHarness({
    required this.server,
    required this.origin,
    required this.vault,
    required this.sessionVault,
    required this.outboxStore,
    required this.apiClient,
    required this.activeScopeCubit,
    required this.amountMaskCubit,
    required this.modalHostCubit,
    required this.coordinationCubit,
    required this.receiptOwnerCubit,
    required this.recordedPaths,
  });

  final HttpServer server;
  final ServerOriginKey origin;
  final InMemorySecureVault vault;
  final ActiveSessionVault sessionVault;
  final ServerRevocationOutboxStore outboxStore;
  final FortuneApiClient apiClient;
  final ActiveScopeCubit activeScopeCubit;
  final AmountMaskCubit amountMaskCubit;
  final BusinessModalHostCubit modalHostCubit;
  final BillStreamCoordinationCubit coordinationCubit;
  final ReceiptOwnerCubit receiptOwnerCubit;
  final List<String> recordedPaths;

  Future<void> dispose() async {
    apiClient.close(force: true);
    await server.close(force: true);
    await coordinationCubit.close();
    await modalHostCubit.close();
    await amountMaskCubit.close();
    await receiptOwnerCubit.close();
    await activeScopeCubit.close();
  }
}

Future<_P7aTlsHarness> _startP7aTlsHarness({
  required Future<void> Function(HttpRequest req) onRequest,
  Set<String> permissions = const <String>{'*:*:*'},
  String roleKey = 'common',
  int userId = 18,
}) async {
  final SecurityContext sec = SecurityContext()
    ..useCertificateChainBytes(utf8.encode(_kTestCertPem))
    ..usePrivateKeyBytes(utf8.encode(_kTestCertKeyPem));
  final HttpServer server = await HttpServer.bindSecure(
    InternetAddress.loopbackIPv4,
    0,
    sec,
  );
  final List<String> recordedPaths = <String>[];
  server.listen((HttpRequest req) async {
    await utf8.decoder.bind(req).join();
    recordedPaths.add('${req.method} ${req.uri.path}');
    req.response.headers.contentType = ContentType.json;
    req.response.headers.set(
      'date',
      HttpDate.format(DateTime.utc(2026, 12, 27, 16)),
    );
    await onRequest(req);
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
    userId: userId,
    jwtToken: _buildTestJwt(userId: userId),
  );
  final ServerRevocationOutboxStore outboxStore = ServerRevocationOutboxStore(
    secureVault: vault,
    tlsClientFactory: tlsFactory,
    clockTracker: clockTracker,
  );

  final ActiveScopeCubit activeScopeCubit = ActiveScopeCubit()
    ..establishAuthenticatedSession(
      serverId: origin.originId,
      userId: userId,
      username: 'p7a_auditor',
      roleKey: roleKey,
      permissions: permissions,
      groupId: 1,
      groupRole: GroupRole.owner,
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
  return _P7aTlsHarness(
    server: server,
    origin: origin,
    vault: vault,
    sessionVault: sessionVault,
    outboxStore: outboxStore,
    apiClient: apiClient,
    activeScopeCubit: activeScopeCubit,
    amountMaskCubit: AmountMaskCubit(),
    modalHostCubit: BusinessModalHostCubit(),
    coordinationCubit: BillStreamCoordinationCubit(),
    receiptOwnerCubit: ReceiptOwnerCubit(),
    recordedPaths: recordedPaths,
  );
}

void _replyOk(HttpRequest req, Object? data) {
  req.response
    ..statusCode = HttpStatus.ok
    ..headers.contentType = ContentType.json
    ..write(jsonEncode(<String, Object?>{'code': 0, 'msg': 'ok', 'data': data}))
    ..close();
}

void _replyBizError(HttpRequest req, int code, String msg) {
  req.response
    ..statusCode = HttpStatus.ok
    ..headers.contentType = ContentType.json
    ..write(jsonEncode(<String, Object?>{'code': code, 'msg': msg}))
    ..close();
}

Widget _wrapStage({
  required ActiveScopeCubit activeScopeCubit,
  required AmountMaskCubit amountMaskCubit,
  required Widget child,
  BusinessModalHostCubit? modalHostCubit,
  FinanceOrdersCubit? financeOrdersCubit,
  TextScaler textScaler = TextScaler.noScaling,
  ThemeMode themeMode = ThemeMode.light,
}) {
  return MultiBlocProvider(
    providers: <BlocProvider<StateStreamableSource<Object?>>>[
      BlocProvider<ActiveScopeCubit>.value(value: activeScopeCubit),
      BlocProvider<AmountMaskCubit>.value(value: amountMaskCubit),
      if (modalHostCubit != null)
        BlocProvider<BusinessModalHostCubit>.value(value: modalHostCubit),
      if (financeOrdersCubit != null)
        BlocProvider<FinanceOrdersCubit>.value(value: financeOrdersCubit),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: buildFortuneThemeData(brightness: Brightness.light),
      darkTheme: buildFortuneThemeData(brightness: Brightness.dark),
      builder: (BuildContext context, Widget? inner) {
        final MediaQueryData mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: textScaler),
          child: inner ?? const SizedBox.shrink(),
        );
      },
      home: Scaffold(body: child),
    ),
  );
}

List<String> _collectAllTextsAndSemantics(WidgetTester tester) {
  final List<String> out = <String>[];
  for (final Element el in find.byType(Text).evaluate()) {
    final Text w = el.widget as Text;
    if (w.data != null && w.data!.isNotEmpty) {
      out.add(w.data!);
    }
  }
  for (final Element el in find.byType(RichText).evaluate()) {
    final RichText rt = el.widget as RichText;
    final String plain = rt.text.toPlainText();
    if (plain.isNotEmpty) {
      out.add(plain);
    }
  }
  for (final Element el in find.byType(Semantics).evaluate()) {
    final Semantics s = el.widget as Semantics;
    final String? label = s.properties.label;
    if (label != null && label.isNotEmpty) {
      out.add(label);
    }
  }
  return out;
}

void main() {
  setUp(() {
    HttpOverrides.global = null;
  });

  group('UI-P7A 体验重构与红队终审清零门禁 (Suite #30)', () {
    testWidgets(
      '1. 规格 1 & 2：流水详情 78%~86% 高屏四层分组白卡 + 100% 等宽 50pt 双操作栏 + 双行设置开关 + 88x88 缩略图与 PDF/ZIP/XLS Apple Files 全类型附件 + hideAmounts 零泄漏',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        bool failFirstFileFetch = true;
        final _P7aTlsHarness harness =
            (await tester.runAsync<_P7aTlsHarness>(() {
          return _startP7aTlsHarness(
            onRequest: (HttpRequest req) async {
              final String p = req.uri.path;
              if (p == '/fortune/bill/getPage') {
                _replyOk(req, <String, Object?>{
                  'total': 2,
                  'bookRevision': 88,
                  'paginationMode': 'KEYSET',
                  'rows': <Map<String, Object?>>[
                    <String, Object?>{
                      'billId': 901,
                      'bookId': 201,
                      'title': '山姆家庭采购',
                      'tradeTime': '2026-12-27 14:30:00',
                      'billType': 1,
                      'orderId': 5501,
                      'accountId': 31,
                      'accountName': '招商银行信用卡',
                      'payeeId': 8,
                      'payeeName': '山姆会员商店',
                      'amount': '388.50',
                      'currencyCode': 'CNY',
                      'confirm': false,
                      'include': true,
                      'hasFile': true,
                      'remark': '购买生鲜牛奶与纸品套装',
                      'categoryAmountPair': <Map<String, Object?>>[
                        <String, Object?>{
                          'categoryId': 11,
                          'categoryName': '居家购物',
                          'amount': '388.50',
                        },
                      ],
                      'tagList': <Map<String, Object?>>[
                        <String, Object?>{'tagId': 1, 'tagName': '家庭采购'},
                        <String, Object?>{'tagId': 2, 'tagName': '周末'},
                      ],
                      'memberList': <Map<String, Object?>>[
                        <String, Object?>{'memberId': 3, 'memberName': '父母'},
                      ],
                      'extras': <Map<String, Object?>>[
                        <String, Object?>{
                          'extraType': 'DISCOUNT',
                          'amount': '12.00',
                        },
                      ],
                    },
                    <String, Object?>{
                      'billId': 902,
                      'bookId': 201,
                      'title': '余额校准系统流水',
                      'tradeTime': '2026-12-27 09:00:00',
                      'billType': 4,
                      'accountId': 32,
                      'accountName': '工商银行储蓄卡',
                      'amount': '50.00',
                      'currencyCode': 'CNY',
                      'confirm': true,
                      'include': false,
                      'hasFile': false,
                    },
                  ],
                });
                return;
              }
              if (p == '/fortune/bill/file/901/getByBillId') {
                if (failFirstFileFetch) {
                  failFirstFileFetch = false;
                  _replyBizError(req, 500, '模拟瞬时网络抖动');
                  return;
                }
                _replyOk(req, <Map<String, Object?>>[
                  <String, Object?>{
                    'fileId': 11,
                    'originalName': 'sam_receipt.png',
                    'contentType': 'image/png',
                    'size': 1280,
                    'fileData': 'data:image/png;base64,$_kValid1x1PngBase64',
                  },
                  <String, Object?>{
                    'fileId': 12,
                    'originalName': 'einvoice_2026.pdf',
                    'contentType': 'application/pdf',
                    'fileSize': 262144,
                    'fileData':
                        '${_kValidPdfBase64.substring(0, 6)}\n${_kValidPdfBase64.substring(6)}',
                  },
                  <String, Object?>{
                    'fileId': 13,
                    'fileName': 'receipts_bundle.zip',
                    'contentType': 'application/zip',
                    'size': 524288,
                    'fileData': _kValidZipBase64,
                  },
                  <String, Object?>{
                    'fileId': 14,
                    'fileName': 'monthly_detail.xlsx',
                    'contentType':
                        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                    'size': 65536,
                    'fileData': _kValidXlsxBase64,
                  },
                ]);
                return;
              }
              _replyOk(req, true);
            },
          );
        }))!;
        addTearDown(() async {
          await tester.runAsync<void>(harness.dispose);
        });

        final BillsStreamCubit cubit = BillsStreamCubit(
          apiService: BillsApiService(
            apiClientProvider: () => harness.apiClient,
          ),
          activeScopeCubit: harness.activeScopeCubit,
          coordinationCubit: harness.coordinationCubit,
          modalHostCubit: harness.modalHostCubit,
          autoLoadOnInit: false,
        );
        addTearDown(cubit.close);

        await tester.runAsync<void>(cubit.loadFirstPage);
        await tester.pumpWidget(
          _wrapStage(
            activeScopeCubit: harness.activeScopeCubit,
            amountMaskCubit: harness.amountMaskCubit,
            modalHostCubit: harness.modalHostCubit,
            child: BillsStreamScreen(cubit: cubit),
          ),
        );
        await tester.pumpAndSettle();

        // 打开 #901 详情 Sheet：首次模拟失败展示轻量重试按钮（绝不静默吞错！）
        await tester.runAsync<void>(() async {
          await tester.tap(
            find.byKey(const ValueKey<String>('bill_row_card_901')),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 120));
        });
        await tester.pumpAndSettle();

        final Finder sheetFinder = find.byKey(
          const ValueKey<String>('bill_detail_grouped_sheet_901'),
        );
        expect(sheetFinder, findsOneWidget);
        final Size sheetSize = tester.getSize(sheetFinder);
        final double heightRatio = sheetSize.height / 844.0;
        expect(heightRatio, greaterThanOrEqualTo(0.78));
        expect(heightRatio, lessThanOrEqualTo(0.86));

        expect(find.text('账单详情'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('bill_detail_hero_card_901')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('bill_detail_accounting_card_901')),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('bill_detail_attribution_card_901'),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('bill_detail_remark_attachments_card_901'),
          ),
          findsOneWidget,
        );

        // 验证招商银行真实品牌图标命中 cmb.png
        expect(
          FbAccountBrandAvatar.resolveBrand(accountName: '招商银行信用卡')?.assetPath,
          equals('assets/images/banks/cmb.png'),
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('bill_detail_account_901')),
            matching: find.byType(FbAccountBrandAvatar),
          ),
          findsOneWidget,
        );

        // 验证附件首次失败呈现重试按钮，点击重试拉回 4 类附件（PNG + PDF + ZIP + XLSX）
        final Finder retryBtn = find.byKey(
          const ValueKey<String>('bill_detail_attachments_retry_btn_901'),
        );
        await tester.ensureVisible(retryBtn);
        await tester.pumpAndSettle();
        expect(retryBtn, findsOneWidget);

        await tester.runAsync<void>(() async {
          await tester.tap(retryBtn);
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 120));
        });
        await tester.pumpAndSettle();

        final Finder thumb11 = find.byKey(
          const ValueKey<String>('bill_detail_image_thumb_11'),
        );
        expect(thumb11, findsOneWidget);
        expect(tester.getSize(thumb11), equals(const Size(88.0, 88.0)));
        expect(
          find.byKey(const ValueKey<String>('bill_detail_file_row_12')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('bill_detail_file_row_13')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('bill_detail_file_row_14')),
          findsOneWidget,
        );
        expect(find.text('PDF'), findsOneWidget);
        expect(find.text('ZIP'), findsOneWidget);
        expect(find.text('XLS'), findsOneWidget);
        expect(find.text('256 KB'), findsOneWidget);

        // 验证等宽对称双操作栏（高度统一 50pt，宽度 100% 严格相等！）
        final Finder editTile = find.byKey(
          const ValueKey<String>('bill_action_edit_901'),
        );
        final Finder copyTile = find.byKey(
          const ValueKey<String>('bill_action_copy_901'),
        );
        await tester.ensureVisible(editTile);
        await tester.pumpAndSettle();
        final Size editSize = tester.getSize(editTile);
        final Size copySize = tester.getSize(copyTile);
        expect(editSize.height, equals(50.0));
        expect(copySize.height, equals(50.0));
        expect(editSize.width, closeTo(copySize.width, 0.01));

        // 验证两行式 iOS 设置开关白卡（已确认入账 + 计入收支统计）与独立 48pt 删除白卡
        expect(
          find.byKey(const ValueKey<String>('bill_action_confirm_switch_901')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('bill_action_include_switch_901')),
          findsOneWidget,
        );
        final Finder deleteTile = find.byKey(
          const ValueKey<String>('bill_action_delete_request_901'),
        );
        await tester.ensureVisible(deleteTile);
        await tester.pumpAndSettle();
        expect(tester.getSize(deleteTile).height, equals(48.0));

        // 开启 hideAmounts == true：详情全屏零原值泄漏
        harness.amountMaskCubit.setHideAmounts(true);
        await tester.pumpAndSettle();
        for (final String s in _collectAllTextsAndSemantics(tester)) {
          expect(s.contains('388.50'), isFalse, reason: '主金额脱敏泄漏: $s');
          expect(s.contains('12.00'), isFalse, reason: '优惠金额脱敏泄漏: $s');
        }
        harness.amountMaskCubit.setHideAmounts(false);
        await tester.pumpAndSettle();

        // 点击「关联报销/借贷单」整行直达单据详情（无蓝色下划线裸链接）
        final Finder orderRow = find.byKey(
          const ValueKey<String>('bill_detail_related_order_row_901'),
        );
        await tester.ensureVisible(orderRow);
        await tester.pumpAndSettle();
        await tester.tap(orderRow);
        await tester.pumpAndSettle();
        expect(
          harness.coordinationCubit.state.pendingFinanceOrdersIntent
              ?.focusOrderId,
          equals(5501),
        );
        expect(
          harness.coordinationCubit.state.pendingFinanceOrdersIntent
              ?.focusEntryBillId,
          equals(901),
        );

        // 验证系统流水 billType=4 (#902) 遵循 BillTypeCapability 禁编辑/禁复制、空字段自动隐藏第 3/4 卡
        await tester.tap(
          find.byKey(const ValueKey<String>('bill_row_card_902')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('bill_action_edit_902')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('bill_action_copy_902')),
          findsNothing,
        );
        expect(
          find.byKey(
            const ValueKey<String>('bill_detail_attribution_card_902'),
          ),
          findsNothing,
        );
        expect(
          find.byKey(
            const ValueKey<String>('bill_detail_remark_attachments_card_902'),
          ),
          findsNothing,
        );
        await tester.tap(
          find.byKey(
            const ValueKey<String>('bill_detail_sheet_header_close_btn'),
          ),
        );
        await tester.pumpAndSettle();

        // 验证 GoodsLightboxModal 对 ZIP 非图像非 PDF 附件渲染 Apple Files 卡片（0 光栅解码崩溃）
        await tester.pumpWidget(
          _wrapStage(
            activeScopeCubit: harness.activeScopeCubit,
            amountMaskCubit: harness.amountMaskCubit,
            child: GoodsLightboxModal(
              payload: GoodsLightboxModalPayload(
                billId: 901,
                initialFiles: <FortuneFileVo>[
                  FortuneFileVo(
                    fileId: 13,
                    contentType: 'application/zip',
                    fileDataBase64: _kValidZipBase64,
                    sizeBytes: 524288,
                    originalName: 'receipts_bundle.zip',
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey<String>('goods_lightbox_file_card_13')),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('goods_lightbox_interactive_viewer_13'),
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      '2. 规格 3：FbAccountBrandAvatar 全量 19 家真实银行/支付渠道双重智能匹配、BOC/BOCOM 词边界防误判与自定义账户矢量兜底',
      (WidgetTester tester) async {
        expect(FbAccountBrandAvatar.builtIn19Brands.length, equals(19));
        for (final FbBuiltInBankBrandSpec spec
            in FbAccountBrandAvatar.builtIn19Brands) {
          expect(
            File(spec.assetPath).existsSync(),
            isTrue,
            reason: '缺少物理银行图标资产: ${spec.assetPath}',
          );
          expect(
            FbAccountBrandAvatar.resolveBrand(icon: spec.key)?.key,
            equals(spec.key),
          );
        }

        // 关键字智能识别（当 icon 为空或通用 mdi:* 图标时）
        final List<(String, String)> keywordCases = <(String, String)>[
          ('工商银行工资卡', 'icbc'),
          ('工行储蓄卡', 'icbc'),
          ('招商银行一卡通', 'cmb'),
          ('农业银行金穗卡', 'abc'),
          ('中国银行外币卡', 'boc'),
          ('建设银行龙卡', 'ccb'),
          ('交通银行信用卡', 'bocom'),
          ('BOCOM International', 'bocom'),
          ('邮储银行绿卡', 'psbc'),
          ('光大银行阳光卡', 'ceb'),
          ('中国人民银行数字账户', 'pbc'),
          ('网商银行余利宝', 'mybank'),
          ('辽阳银行市民卡', 'lyb'),
          ('微信零钱', 'wechat'),
          ('支付宝主账户', 'alipay'),
          ('支付宝余额宝', 'yuebao'),
          ('蚂蚁花呗', 'huabei'),
          ('芝麻信用押金', 'zhima'),
        ];
        for (final (String name, String expectedKey) in keywordCases) {
          expect(
            FbAccountBrandAvatar.resolveBrand(
              icon: 'mdi:wallet',
              accountName: name,
            )?.key,
            equals(expectedKey),
            reason: '账户名「$name」应智能命中品牌 $expectedKey',
          );
        }

        // 未入库品牌与自定义账户优雅回退至矢量图标徽章，0 异常
        expect(
          FbAccountBrandAvatar.resolveBrand(accountName: '住房公积金个人账户'),
          isNull,
        );

        final ActiveScopeCubit scope = ActiveScopeCubit();
        final AmountMaskCubit mask = AmountMaskCubit();
        addTearDown(scope.close);
        addTearDown(mask.close);

        await tester.pumpWidget(
          _wrapStage(
            activeScopeCubit: scope,
            amountMaskCubit: mask,
            child: const Row(
              children: <Widget>[
                FbAccountBrandAvatar(accountName: '工商银行工资卡'),
                FbAccountBrandAvatar(accountName: '微信零钱'),
                FbAccountBrandAvatar(accountName: '住房公积金个人账户'),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(FbAccountBrandAvatar), findsNWidgets(3));
        expect(find.byType(HigSquircleIconBadge), findsOneWidget);
      },
    );

    testWidgets(
      '3. 规格 4：FbHierarchicalPickerSheet 多选树/单选树 100% 默认全部收起，点哪个展开哪个',
      (WidgetTester tester) async {
        final ActiveScopeCubit scope = ActiveScopeCubit();
        final AmountMaskCubit mask = AmountMaskCubit();
        addTearDown(scope.close);
        addTearDown(mask.close);

        final List<FbTreePickerNode<int>> tagRoots = <FbTreePickerNode<int>>[
          const FbTreePickerNode<int>(
            value: 10,
            label: '支付优惠',
            children: <FbTreePickerNode<int>>[
              FbTreePickerNode<int>(
                value: 11,
                label: '信用卡返现',
                children: <FbTreePickerNode<int>>[
                  FbTreePickerNode<int>(value: 12, label: '招行周五五折'),
                ],
              ),
            ],
          ),
          const FbTreePickerNode<int>(
            value: 20,
            label: '项目归属',
            children: <FbTreePickerNode<int>>[
              FbTreePickerNode<int>(value: 21, label: '年度旅行'),
            ],
          ),
        ];

        await tester.pumpWidget(
          _wrapStage(
            activeScopeCubit: scope,
            amountMaskCubit: mask,
            child: Builder(
              builder: (BuildContext ctx) {
                return HigButton(
                  key: const ValueKey<String>('open_multi_tag_tree_btn'),
                  label: '打开多选标签树',
                  onPressed: () {
                    FbHierarchicalPickerSheet.showMulti<int>(
                      context: ctx,
                      title: '选择标签（可多选）',
                      roots: tagRoots,
                      initialSelectedValues: const <int>{12},
                    );
                  },
                );
              },
            ),
          ),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('open_multi_tag_tree_btn')),
        );
        await tester.pumpAndSettle();

        // 一级父节点全部可见，但所有二级/三级子节点 100% 默认收起（即使 12 处于已选状态！）
        expect(find.text('支付优惠'), findsOneWidget);
        expect(find.text('项目归属'), findsOneWidget);
        expect(find.text('信用卡返现'), findsNothing);
        expect(find.text('年度旅行'), findsNothing);
        expect(find.text('招行周五五折'), findsNothing);

        // 点击一级「支付优惠」展开二级「信用卡返现」，再点击二级展开已选三级「招行周五五折」，且「项目归属」的子项仍保持收起
        await tester.tap(
          find.byKey(const ValueKey<String>('fb_tree_node_toggle_10')),
        );
        await tester.pumpAndSettle();
        expect(find.text('信用卡返现'), findsOneWidget);
        expect(find.text('招行周五五折'), findsNothing);
        expect(find.text('年度旅行'), findsNothing);

        await tester.tap(
          find.byKey(const ValueKey<String>('fb_tree_node_toggle_11')),
        );
        await tester.pumpAndSettle();
        expect(find.text('招行周五五折'), findsOneWidget);
      },
    );

    testWidgets(
      '4. 规格 5 & P2-NAV-01：设置中心唯一改密入口 + 底部独立退出登录二次确认 + 个人资料页零冗余 + 二级子页严格 LIFO 返回栈',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _P7aTlsHarness harness =
            (await tester.runAsync<_P7aTlsHarness>(() {
          return _startP7aTlsHarness(
            onRequest: (HttpRequest req) async {
              _replyOk(req, const <String, Object?>{});
            },
          );
        }))!;
        addTearDown(() async {
          await tester.runAsync<void>(harness.dispose);
        });

        int logoutConfirmedCount = 0;
        await tester.pumpWidget(
          _wrapStage(
            activeScopeCubit: harness.activeScopeCubit,
            amountMaskCubit: harness.amountMaskCubit,
            child: SingleChildScrollView(
              child: HigSettingsHubModalBody(
                userDisplayName: 'HIG 设计师',
                roleSummaryLabel: '所有者',
                onOpenGroupsBooks: () {},
                onOpenDictionaries: () {},
                onOpenCurrencies: () {},
                onOpenRecurringBills: () {},
                onOpenImportExport: () {},
                onOpenUserProfile: () {},
                onOpenGlobalPreferences: () {},
                onOpenPasswordChange: () {},
                onOpenDiagnosticsAudit: () {},
                onSafeLogout: () => logoutConfirmedCount++,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('个人资料'), findsOneWidget);
        expect(find.text('修改登录密码'), findsOneWidget);
        expect(find.textContaining('个人资料与安全注销'), findsNothing);

        final Finder logoutBtn = find.byKey(
          const ValueKey<String>('settings_hub_safe_logout_btn'),
        );
        await tester.ensureVisible(logoutBtn);
        await tester.pumpAndSettle();
        await tester.tap(logoutBtn);
        await tester.pumpAndSettle();
        expect(logoutConfirmedCount, equals(0));
        expect(
          find.byKey(
            const ValueKey<String>('settings_hub_logout_confirm_dialog'),
          ),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_hub_logout_confirm_btn')),
        );
        await tester.pumpAndSettle();
        expect(logoutConfirmedCount, equals(1));

        // 验证个人资料页已彻底剔除重复的「修改登录密码」与「退出当前账号」
        final UserProfileCubit profileCubit = UserProfileCubit(
          profilePort: SysProfileApiService(
            apiClientProvider: () => null,
            activeScopeCubit: harness.activeScopeCubit,
            activeSessionVault: harness.sessionVault,
            outboxStore: harness.outboxStore,
          ),
          activeScopeCubit: harness.activeScopeCubit,
        );
        addTearDown(profileCubit.close);

        await tester.pumpWidget(
          _wrapStage(
            activeScopeCubit: harness.activeScopeCubit,
            amountMaskCubit: harness.amountMaskCubit,
            child: UserProfileDangerView(cubit: profileCubit),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('修改登录密码'), findsNothing);
        expect(find.text('退出当前账号'), findsNothing);
        expect(find.text('退出登录'), findsNothing);

        // 验证 P2-NAV-01：二级子页多级推栈与 handleSystemBack() 严格 LIFO 逐级出栈
        await tester.pumpWidget(
          FortuneApp(
            activeScopeCubit: harness.activeScopeCubit,
            amountMaskCubit: harness.amountMaskCubit,
          ),
        );
        await tester.pumpAndSettle();

        final AdaptivePostureShellState shellState =
            tester.state<AdaptivePostureShellState>(
          find.byType(AdaptivePostureShell),
        );
        expect(shellState.activeSubView, equals(ShellSecondarySubView.none));

        shellState.showSecondarySubView(ShellSecondarySubView.accountsCenter);
        await tester.pumpAndSettle();
        expect(
          shellState.activeSubView,
          equals(ShellSecondarySubView.accountsCenter),
        );

        shellState.showSecondarySubView(
          ShellSecondarySubView.dictionariesGovernance,
        );
        await tester.pumpAndSettle();
        expect(
          shellState.activeSubView,
          equals(ShellSecondarySubView.dictionariesGovernance),
        );

        // 第 1 次返回：必须回到上一级二级子页 accountsCenter（绝不能一步踢回一级主舞台！）
        expect(shellState.handleSystemBack(), isTrue);
        await tester.pumpAndSettle();
        expect(
          shellState.activeSubView,
          equals(ShellSecondarySubView.accountsCenter),
        );

        // 第 2 次返回：退出 accountsCenter 回到一级主舞台
        expect(shellState.handleSystemBack(), isTrue);
        await tester.pumpAndSettle();
        expect(shellState.activeSubView, equals(ShellSecondarySubView.none));
      },
    );

    testWidgets(
      '5. 规格 6：BillsStreamScreen 入账回执定位条右侧 ✕ 关闭 (>=44x44pt) + 3.5s 自动温润消隐 + FakeAsync 零残留计时器',
      (WidgetTester tester) async {
        final ActiveScopeCubit scope = ActiveScopeCubit()
          ..establishAuthenticatedSession(
            serverId: 'https://127.0.0.1:9443',
            userId: 18,
            username: 'p7a_user',
            roleKey: 'common',
            groupId: 1,
            groupRole: GroupRole.owner,
            bookId: 201,
                );
        final AmountMaskCubit mask = AmountMaskCubit();
        final BillsStreamCubit cubit = BillsStreamCubit(
          apiService: BillsApiService(apiClientProvider: () => null),
          activeScopeCubit: scope,
          autoLoadOnInit: false,
        );
        addTearDown(cubit.close);
        addTearDown(mask.close);
        addTearDown(scope.close);

        await tester.pumpWidget(
          _wrapStage(
            activeScopeCubit: scope,
            amountMaskCubit: mask,
            child: BillsStreamScreen(cubit: cubit),
          ),
        );
        await tester.pumpAndSettle();

        // ① 点击右侧 ✕ 关闭按钮立即消隐
        cubit.focusBillById(8801);
        await tester.pump();
        await tester.pump();
        expect(
          find.byKey(const ValueKey<String>('bills_receipt_locate_banner')),
          findsOneWidget,
        );
        final Finder closeBtn = find.byKey(
          const ValueKey<String>('bills_receipt_locate_banner_close_btn'),
        );
        expect(closeBtn, findsOneWidget);
        final Size closeSize = tester.getSize(closeBtn);
        expect(closeSize.width, greaterThanOrEqualTo(44.0));
        expect(closeSize.height, greaterThanOrEqualTo(44.0));

        await tester.tap(closeBtn);
        await tester.pumpAndSettle();
        expect(cubit.state.highlightedBillId, isNull);
        expect(
          find.byKey(const ValueKey<String>('bills_receipt_locate_banner')),
          findsNothing,
        );

        // ② 3.5 秒自动温润消隐（3.2s 仍在 -> 3.6s 自动消失，且零残留 Timer）
        cubit.focusBillById(8802);
        await tester.pump();
        await tester.pump();
        expect(
          find.byKey(const ValueKey<String>('bills_receipt_locate_banner')),
          findsOneWidget,
        );
        await tester.pump(const Duration(milliseconds: 3200));
        expect(
          find.byKey(const ValueKey<String>('bills_receipt_locate_banner')),
          findsOneWidget,
        );
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
        expect(cubit.state.highlightedBillId, isNull);
        expect(
          find.byKey(const ValueKey<String>('bills_receipt_locate_banner')),
          findsNothing,
        );
      },
    );

    testWidgets(
      '6. 规格 7 & 红队 P1-UI-01 / P2-PRIV-01 / P2-UI-02：单据 10 项汇总与归物 2x2 满宽等宽网格、390@3.0x 信用卡额度零溢出、月历脱敏中性色与紧凑无权限标签',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final DateTime now = DateTime.now();
        final String sampleIsoDay =
            '${now.year}-${now.month.toString().padLeft(2, '0')}-15';

        Future<void> pumpAndDrainLoopbackIo(Widget widget) async {
          await tester.pumpWidget(widget);
          await tester.runAsync<void>(() async {
            await Future<void>.delayed(const Duration(milliseconds: 120));
          });
          await tester.pumpAndSettle();
        }

        final _P7aTlsHarness harness =
            (await tester.runAsync<_P7aTlsHarness>(() {
          return _startP7aTlsHarness(
            onRequest: (HttpRequest req) async {
              final String p = req.uri.path;
              if (p == '/fortune/finance/order/v2/page') {
                _replyOk(req, <String, Object?>{
                  'total': 1,
                  'rows': <Map<String, Object?>>[
                    <String, Object?>{
                      'orderId': 701,
                      'bookId': 201,
                      'title': '杭州出差报销单',
                      'type': 2,
                      'status': 200,
                      'settlementState': 'READY',
                      'counterpartyName': '公司财务部',
                      'currencyCode': 'CNY',
                      'outAmount': '1200.00',
                      'inAmount': '200.00',
                      'pendingAmount': '1000.00',
                      'principalOutAmount': '1200.00',
                      'principalInAmount': '200.00',
                      'writeOffAmount': '0.00',
                      'interestIncome': '0.00',
                      'interestExpense': '0.00',
                      'feeAmount': '0.00',
                      'netCostOrIncome': '0.00',
                      'canEdit': true,
                      'canClose': true,
                      'version': 1,
                    },
                  ],
                });
                return;
              }
              if (p == '/fortune/finance/order/v2/201/summary') {
                _replyOk(req, <String, Object?>{
                  'receivableCount': 0,
                  'payableCount': 0,
                  'reimbursementCount': 1,
                  'reimbursementMoney': '1000.00',
                });
                return;
              }
              if (p == '/fortune/finance/order/v2/201/701/entries') {
                _replyOk(req, <String, Object?>{
                  'total': 0,
                  'rows': const <Map<String, Object?>>[],
                });
                return;
              }
              if (p == '/fortune/finance/order/v2/201/701') {
                _replyOk(req, <String, Object?>{
                  'orderId': 701,
                  'bookId': 201,
                  'title': '杭州出差报销单',
                  'type': 2,
                  'status': 200,
                  'settlementState': 'READY',
                  'counterpartyName': '公司财务部',
                  'currencyCode': 'CNY',
                  'outAmount': '1200.00',
                  'inAmount': '200.00',
                  'pendingAmount': '1000.00',
                  'principalOutAmount': '1200.00',
                  'principalInAmount': '200.00',
                  'writeOffAmount': '0.00',
                  'interestIncome': '0.00',
                  'interestExpense': '0.00',
                  'feeAmount': '0.00',
                  'netCostOrIncome': '0.00',
                  'canEdit': true,
                  'canClose': true,
                  'version': 1,
                  'entries': const <Map<String, Object?>>[],
                });
                return;
              }
              if (p == '/fortune/account/getPage') {
                _replyOk(req, <String, Object?>{
                  'total': 1,
                  'rows': <Map<String, Object?>>[
                    <String, Object?>{
                      'accountId': 51,
                      'groupId': 1,
                      'accountName': '招商银行百夫长白金信用卡',
                      'accountType': 2,
                      'currencyCode': 'CNY',
                      'balance': '-12345.68',
                      'creditLimit': '100000.00',
                      'billDay': '2026-12-15',
                      'repayDay': '2026-12-03',
                      'enable': true,
                      'include': true,
                    },
                  ],
                });
                return;
              }
              if (p.startsWith('/fortune/account/')) {
                _replyOk(req, <Map<String, Object?>>[
                  <String, Object?>{
                    'accountId': 51,
                    'groupId': 1,
                    'accountName': '招商银行百夫长白金信用卡',
                    'accountType': 2,
                    'currencyCode': 'CNY',
                    'balance': '-12345.68',
                    'creditLimit': '100000.00',
                    'billDay': '2026-12-15',
                    'repayDay': '2026-12-03',
                    'enable': true,
                    'include': true,
                  },
                ]);
                return;
              }
              if (p == '/fortune/goods/keeper/getPage') {
                _replyOk(req, <String, Object?>{
                  'total': 1,
                  'rows': <Map<String, Object?>>[
                    <String, Object?>{
                      'goodsKeeperId': 801,
                      'bookId': 201,
                      'goodsName': 'MacBook Pro 14',
                      'price': '9999.00',
                      'purchaseDate': '2026-01-01',
                      'status': 1,
                      'usageNum': 120,
                      'dailyAverageCost': '27.39',
                    },
                  ],
                });
                return;
              }
              if (p == '/fortune/goods/keeper/getStatistics') {
                _replyOk(req, <String, Object?>{
                  'allPrice': '9999.00',
                  'allDailyPrice': '27.39',
                  'activePrice': '8888.00',
                  'activeDailyPrice': '24.35',
                });
                return;
              }
              if (p == '/fortune/include/getIncomeExpenseCalendar') {
                _replyOk(req, <String, Object?>{
                  'granularity': 1,
                  'items': <Map<String, Object?>>[
                    <String, Object?>{
                      'period': sampleIsoDay,
                      'income': '0.00',
                      'expense': '258.00',
                      'expenseCount': 1,
                    },
                  ],
                });
                return;
              }
              _replyOk(req, const <Object?>[]);
            },
          );
        }))!;
        addTearDown(() async {
          await tester.runAsync<void>(harness.dispose);
        });

        // ── (A) 规格 7：单据 10 项资金明细汇总 +「记账操作」双列 Expanded 100% 满宽等宽对称 ──
        final FinanceOrdersCubit ordersCubit = FinanceOrdersCubit(
          apiService: FinanceOrdersApiService(
            apiClientProvider: () => harness.apiClient,
          ),
          activeScopeCubit: harness.activeScopeCubit,
          coordinationCubit: harness.coordinationCubit,
        );
        addTearDown(ordersCubit.close);
        await tester.runAsync<void>(ordersCubit.loadWorkbench);
        await tester.runAsync<void>(() => ordersCubit.selectOrder(701));

        await pumpAndDrainLoopbackIo(
          _wrapStage(
            activeScopeCubit: harness.activeScopeCubit,
            amountMaskCubit: harness.amountMaskCubit,
            financeOrdersCubit: ordersCubit,
            child: const FinanceOrdersScreen(),
          ),
        );

        final Finder tenMetricsCard = find.byKey(
          const ValueKey<String>('finance_order_ten_metrics_card'),
        );
        expect(tenMetricsCard, findsOneWidget);
        final Size tenMetricsCardSize = tester.getSize(tenMetricsCard);
        final List<Element> tenMetricRows = find
            .descendant(
              of: tenMetricsCard,
              matching: find.byType(Row),
            )
            .evaluate()
            .toList();
        expect(tenMetricRows.length, equals(5));
        for (final Element rowEl in tenMetricRows) {
          final List<Element> expandedCells = <Element>[];
          rowEl.visitChildElements((Element child) {
            if (child.widget is Expanded) {
              expandedCells.add(child);
            }
          });
          expect(expandedCells.length, equals(2));
          final Size c0 = (expandedCells[0].renderObject! as RenderBox).size;
          final Size c1 = (expandedCells[1].renderObject! as RenderBox).size;
          expect(c0.width, closeTo(c1.width, 0.01));
          // 2 列等宽 + 10pt 间距 + 两侧各 14pt 内边距 + 2px 边框 = 100% 撑满整张汇总卡，零右侧空白残缺
          expect(
            c0.width + c1.width + 10.0 + 28.0,
            closeTo(tenMetricsCardSize.width, 3.0),
          );
        }

        expect(find.text('记账操作'), findsOneWidget);
        expect(find.textContaining('单据记账动作'), findsNothing);

        final Finder actionCapsulesCard = find.byKey(
          const ValueKey<String>('finance_order_action_capsules_card'),
        );
        final Iterable<Element> capsuleEls = find
            .descendant(
              of: actionCapsulesCard,
              matching: find.byWidgetPredicate(
                (Widget w) =>
                    w.key is ValueKey<String> &&
                    (w.key! as ValueKey<String>)
                        .value
                        .startsWith('order_action_capsule_'),
              ),
            )
            .evaluate();
        expect(capsuleEls.length, greaterThanOrEqualTo(2));
        final List<Size> capsuleSizes = capsuleEls
            .take(2)
            .map((Element e) => (e.renderObject! as RenderBox).size)
            .toList();
        expect(capsuleSizes[0].width, closeTo(capsuleSizes[1].width, 0.01));
        expect(capsuleSizes[0].height, greaterThanOrEqualTo(48.0));

        // ── (B) 规格 7：归物 4 项统计卡 2x2 Expanded 100% 满宽等宽对称 ──
        final GoodsKeeperCubit goodsCubit = GoodsKeeperCubit(
          apiService: GoodsKeeperApiService(
            apiClientProvider: () => harness.apiClient,
          ),
          activeScopeCubit: harness.activeScopeCubit,
        );
        addTearDown(goodsCubit.close);
        await tester.runAsync<void>(goodsCubit.loadWorkspace);
        await pumpAndDrainLoopbackIo(
          _wrapStage(
            activeScopeCubit: harness.activeScopeCubit,
            amountMaskCubit: harness.amountMaskCubit,
            child: GoodsKeeperScreen(cubit: goodsCubit),
          ),
        );
        final Size g0 = tester.getSize(
          find.byKey(const ValueKey<String>('goods_stat_tile_all_price')),
        );
        final Size g1 = tester.getSize(
          find.byKey(const ValueKey<String>('goods_stat_tile_all_daily')),
        );
        final Size g2 = tester.getSize(
          find.byKey(const ValueKey<String>('goods_stat_tile_active_price')),
        );
        final Size g3 = tester.getSize(
          find.byKey(const ValueKey<String>('goods_stat_tile_active_daily')),
        );
        expect(g0.width, closeTo(g1.width, 0.01));
        expect(g2.width, closeTo(g3.width, 0.01));
        expect(g0.width, closeTo(g2.width, 0.01));

        // ── (C) 红队 P1-UI-01：AccountsCenterView 在 390x844 @ 3.0x 字阶下信用卡额度+可用 0px 溢出 ──
        final AccountsCubit accountsCubit = AccountsCubit(
          apiService: AccountsApiService(
            apiClientProvider: () => harness.apiClient,
          ),
          activeScopeCubit: harness.activeScopeCubit,
        );
        addTearDown(accountsCubit.close);
        await tester.runAsync<void>(accountsCubit.loadAccountsForCurrentGroup);
        await pumpAndDrainLoopbackIo(
          _wrapStage(
            activeScopeCubit: harness.activeScopeCubit,
            amountMaskCubit: harness.amountMaskCubit,
            textScaler: HigTypographyScale.ax3x,
            child: AccountsCenterView(
              cubit: accountsCubit,
              autoLoadOnMount: false,
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        final Finder ccLimitFinder = find.byKey(
          const ValueKey<String>('account_credit_limit_text_51'),
        );
        await tester.ensureVisible(ccLimitFinder);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(ccLimitFinder, findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('account_available_credit_text_51')),
          findsOneWidget,
        );

        // ── (D) 红队 P2-PRIV-01 & P2-UI-02：StatsInsightsScreen (i) 按钮同排不孤行 + 月历脱敏中性色 ──
        final StatsInsightsCubit statsCubit = StatsInsightsCubit(
          apiService: StatsInsightsApiService(
            apiClientProvider: () => harness.apiClient,
          ),
          activeScopeCubit: harness.activeScopeCubit,
          autoLoadOnInit: false,
        );
        addTearDown(statsCubit.close);
        await tester.pumpWidget(
          _wrapStage(
            activeScopeCubit: harness.activeScopeCubit,
            amountMaskCubit: harness.amountMaskCubit,
            child: StatsInsightsScreen(cubit: statsCubit),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        final Offset dirCenter = tester.getCenter(
          find.byKey(const ValueKey<String>('insights_dir_expense_btn')),
        );
        final Offset infoCenter = tester.getCenter(
          find.byKey(
            const ValueKey<String>('insights_open_include_policy_btn'),
          ),
        );
        expect((dirCenter.dy - infoCenter.dy).abs(), lessThanOrEqualTo(12.0));

        await tester.runAsync<void>(() async {
          statsCubit.switchSubViewTab(InsightsSubViewTab.calendarAndHeatmap);
          await statsCubit.queryIncomeExpenseCalendar(
            granularity: 1,
            year: now.year,
            month: now.month,
          );
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        final FortuneSemanticTheme lightSemantic =
            FortuneSemanticTheme.resolve(brightness: Brightness.light);
        final Finder activeCellTextFinder = find.byKey(
          ValueKey<String>('calendar_cell_amount_$sampleIsoDay'),
        );
        final Finder activeDayCellFinder = find.byKey(
          ValueKey<String>('calendar_day_cell_$sampleIsoDay'),
        );
        expect(activeCellTextFinder, findsOneWidget);
        expect(
          tester.widget<Text>(activeCellTextFinder).style?.color,
          equals(lightSemantic.negativeOutflow.foreground),
        );

        harness.amountMaskCubit.setHideAmounts(true);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        final Text maskedCellText = tester.widget<Text>(activeCellTextFinder);
        expect(
          maskedCellText.style?.color,
          equals(lightSemantic.surfaces.mutedInk),
        );
        final Material dayCellMaterial = tester.widget<Material>(
          find
              .ancestor(
                of: activeDayCellFinder,
                matching: find.byType(Material),
              )
              .first,
        );
        expect(
          dayCellMaterial.color,
          equals(lightSemantic.surfaces.subtleRowSurface),
        );
        harness.amountMaskCubit.setHideAmounts(false);

        // ── (E) 红队 P2-UI-02：诊断审计页无权限分段紧凑前缀标签零单字折行 ──
        final ActiveScopeCubit restrictedScopeCubit = ActiveScopeCubit()
          ..establishAuthenticatedSession(
            serverId: harness.origin.originId,
            userId: 99,
            username: 'p7a_restricted_member',
            roleKey: 'common',
            groupId: 1,
            groupRole: GroupRole.visitor,
            bookId: 201,
          );
        addTearDown(restrictedScopeCubit.close);
        final DiagnosticsLogsCubit logsCubit = DiagnosticsLogsCubit(
          apiService: AuditLogsApiService(
            apiClientProvider: () => harness.apiClient,
          ),
          activeScopeCubit: restrictedScopeCubit,
          ringLogger: SanitizedRingLogger(),
        );
        addTearDown(logsCubit.close);
        await pumpAndDrainLoopbackIo(
          _wrapStage(
            activeScopeCubit: restrictedScopeCubit,
            amountMaskCubit: harness.amountMaskCubit,
            child: DiagnosticsAuditCenterView(cubit: logsCubit),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.text('🔒 登录日志'), findsOneWidget);
        expect(find.text('🔒 操作日志'), findsOneWidget);
        expect(find.textContaining('(无权限)'), findsNothing);
      },
    );

    testWidgets(
      '7. 红队 P1-SEC-01：锁屏态 ExcludeFocus 生效且 primaryFocus 立即释放，外接物理键盘无法盲写底层输入框',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final InMemorySecureVault offlineVault = InMemorySecureVault();
        final ActiveScopeCubit offlineScopeCubit = ActiveScopeCubit()
          ..establishAuthenticatedSession(
            serverId: 'https://127.0.0.1:9443',
            userId: 18,
            username: 'p7a_lock_auditor',
            roleKey: 'common',
            permissions: const <String>{'*:*:*'},
            groupId: 1,
            groupRole: GroupRole.owner,
            bookId: 201,
          );
        final AmountMaskCubit maskCubit = AmountMaskCubit();
        final AppLockController lockCtrl = AppLockController(
          secureVault: offlineVault,
          legacyVerifierDriver: InMemoryLegacyVerifierDriver(),
        );
        addTearDown(() async {
          await lockCtrl.close();
          await maskCubit.close();
          await offlineScopeCubit.close();
        });

        final bool pinConfigured = await tester.runAsync<bool>(() {
          return lockCtrl.configurePinFromSettings(
            newPin: '246810',
            confirmPin: '246810',
          );
        }) ?? false;
        expect(pinConfigured, isTrue);

        await tester.pumpWidget(
          FortuneApp(
            initialNavIndex: 1,
            activeScopeCubit: offlineScopeCubit,
            amountMaskCubit: maskCubit,
            appLockController: lockCtrl,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // 聚焦流水页顶栏可见搜索框（全程使用确定性帧推进，避免聚焦光标闪烁引发 pumpAndSettle 超时）
        final Finder searchField = find.byKey(
          const ValueKey<String>('bills_quick_title_search_field'),
        );
        expect(searchField, findsOneWidget);
        await tester.tap(searchField);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        final Finder searchEditable = find.descendant(
          of: searchField,
          matching: find.byType(EditableText),
        );
        final EditableTextState editableState =
            tester.state<EditableTextState>(searchEditable);
        expect(editableState.renderEditable.hasFocus, isTrue);
        expect(editableState.widget.focusNode.hasPrimaryFocus, isTrue);
        final String textBeforeLock = editableState.textEditingValue.text;

        // 触发立即上锁：验证 ExcludeFocus(excluding: true) 挂载生效、primaryFocus 立即释放、IME 连接关闭、外接物理键盘无法盲写底层输入框
        lockCtrl.lockImmediately();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 200));

        expect(lockCtrl.state.isLocked, isTrue);
        expect(
          find.byWidgetPredicate(
            (Widget w) => w is ExcludeFocus && w.excluding,
          ),
          findsWidgets,
        );
        expect(editableState.widget.focusNode.hasPrimaryFocus, isFalse);
        expect(editableState.widget.focusNode.hasFocus, isFalse);
        expect(tester.testTextInput.hasAnyClients, isFalse);
        expect(editableState.renderEditable.hasFocus, isFalse);

        await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
        await tester.pump(const Duration(milliseconds: 300));
        expect(editableState.textEditingValue.text, equals(textBeforeLock));
      },
    );
  });
}

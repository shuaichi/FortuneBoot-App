import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/modals/business_modal_dispatcher.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/bills/bills.dart';
import 'package:fortuneboot/features/dashboard/dashboard.dart';
import 'package:fortuneboot/features/dictionaries/dictionaries.dart';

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

SecurityContext _buildTlsServerContext() {
  return SecurityContext()
    ..useCertificateChainBytes(utf8.encode(_kTestCertPem))
    ..usePrivateKeyBytes(utf8.encode(_kTestCertKeyPem));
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

Future<void> _runRealVoid(
  WidgetTester tester,
  Future<void> Function() action,
) async {
  await _runRealAsync<Object>(tester, () async {
    await action();
    return true;
  });
}

Future<void> _tapAndWaitSocket(
  WidgetTester tester,
  Finder finder, {
  Duration wait = const Duration(milliseconds: 160),
}) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await _runRealAsync<Object>(tester, () async {
    await tester.tap(finder);
    await tester.pump();
    await Future<void>.delayed(wait);
    return true;
  });
  await tester.pumpAndSettle();
}

String _buildTestJwt({
  required int userId,
  int expEpochSeconds = 1950000000,
  String tag = 'm3p1',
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

class _RecordedHttpCall {
  const _RecordedHttpCall({
    required this.method,
    required this.path,
    required this.queryParameters,
    required this.body,
  });

  final String method;
  final String path;
  final Map<String, String> queryParameters;
  final Map<String, Object?> body;

  String get signature => '$method $path';
}

class _PinnedTlsHarness {
  _PinnedTlsHarness({
    required this.server,
    required this.origin,
    required this.apiClient,
    required this.activeScopeCubit,
    required this.receiptOwnerCubit,
    required this.amountMaskCubit,
    required this.modalHostCubit,
    required this.coordinationCubit,
    required this.appLockController,
    required this.preferencesDriver,
    required this.recordedCalls,
  });

  final HttpServer server;
  final ServerOriginKey origin;
  final FortuneApiClient apiClient;
  final ActiveScopeCubit activeScopeCubit;
  final ReceiptOwnerCubit receiptOwnerCubit;
  final AmountMaskCubit amountMaskCubit;
  final BusinessModalHostCubit modalHostCubit;
  final BillStreamCoordinationCubit coordinationCubit;
  final AppLockController appLockController;
  final InMemoryLegacyPreferencesDriver preferencesDriver;
  final List<_RecordedHttpCall> recordedCalls;

  Future<void> dispose() async {
    apiClient.close(force: true);
    await server.close(force: true);
    await coordinationCubit.close();
    await appLockController.close();
    await modalHostCubit.close();
    await amountMaskCubit.close();
    await receiptOwnerCubit.close();
    await activeScopeCubit.close();
  }
}

Future<_PinnedTlsHarness> _startPinnedTlsHarness({
  required Future<void> Function(
    HttpRequest req,
    Map<String, Object?> body,
  ) onRequest,
  int userId = 10,
  String username = 'captain',
  String roleKey = 'admin',
  Set<String> permissions = const <String>{'*:*:*'},
  int initialGroupId = 1,
  GroupRole initialGroupRole = GroupRole.owner,
  int initialBookId = 201,
  String baseCurrency = 'CNY',
  String serverTimezone = 'Asia/Shanghai',
  Map<String, Object?>? initialPreferences,
}) async {
  final List<_RecordedHttpCall> recordedCalls = <_RecordedHttpCall>[];
  final HttpServer server = await HttpServer.bindSecure(
    InternetAddress.loopbackIPv4,
    0,
    _buildTlsServerContext(),
  );

  server.listen((HttpRequest req) async {
    final String rawText = await utf8.decoder.bind(req).join();
    Map<String, Object?> parsedBody = <String, Object?>{};
    if (rawText.trim().startsWith('{')) {
      final Object? decoded = jsonDecode(rawText);
      if (decoded is Map) {
        parsedBody = decoded.map(
          (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
        );
      }
    }
    recordedCalls.add(
      _RecordedHttpCall(
        method: req.method.toUpperCase(),
        path: req.uri.path,
        queryParameters: req.uri.queryParameters,
        body: parsedBody,
      ),
    );
    req.response.headers.contentType = ContentType.json;
    req.response.headers.set(
      'date',
      HttpDate.format(DateTime.utc(2026, 12, 24, 16)),
    );
    await onRequest(req, parsedBody);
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

  final ReceiptOwnerCubit receiptOwnerCubit = ReceiptOwnerCubit();
  final ActiveScopeCubit activeScopeCubit = ActiveScopeCubit()
    ..establishAuthenticatedSession(
      serverId: origin.originId,
      userId: userId,
      username: username,
      roleKey: roleKey,
      permissions: permissions.isEmpty ? const <String>{} : permissions,
      groupId: initialGroupId,
      groupRole: initialGroupRole,
      bookId: initialBookId,
      baseCurrency: baseCurrency,
      serverTimezone: serverTimezone,
    );

  final FortuneApiClient apiClient = FortuneApiClient(
    origin: origin,
    tlsClientFactory: tlsFactory,
    activeSessionVault: sessionVault,
    outboxStore: outboxStore,
    clockTracker: clockTracker,
    scopeReader: activeScopeCubit,
  );

  final AppLockController appLockController = AppLockController(
    secureVault: vault,
    legacyVerifierDriver: InMemoryLegacyVerifierDriver(),
  );

  final InMemoryLegacyPreferencesDriver prefs = InMemoryLegacyPreferencesDriver(
    initialValues: initialPreferences,
  );

  return _PinnedTlsHarness(
    server: server,
    origin: origin,
    apiClient: apiClient,
    activeScopeCubit: activeScopeCubit,
    receiptOwnerCubit: receiptOwnerCubit,
    amountMaskCubit: AmountMaskCubit(),
    modalHostCubit: BusinessModalHostCubit(),
    coordinationCubit: BillStreamCoordinationCubit(),
    appLockController: appLockController,
    preferencesDriver: prefs,
    recordedCalls: recordedCalls,
  );
}

void _replyJson(
  HttpRequest req, {
  int code = 0,
  String msg = 'ok',
  Object? data,
}) {
  req.response
    ..statusCode = HttpStatus.ok
    ..write(
      jsonEncode(<String, Object?>{
        'code': code,
        'msg': msg,
        'data': data,
      }),
    )
    ..close();
}

Map<String, Object?> _billJson({
  required int billId,
  int bookId = 201,
  String title = '测试流水',
  String tradeTime = '2026-12-24 12:00:00',
  int billType = 1,
  String amount = '100.00',
  String currencyCode = 'CNY',
  String? convertedAmount,
  String? toCurrencyCode,
  String? bookConvertedAmount,
  int? orderId,
  int? accountId = 11,
  String accountName = '招商储蓄卡',
  int? toAccountId,
  String? toAccountName,
  int? payeeId,
  String? payeeName,
  bool confirm = true,
  bool include = true,
  bool hasFile = false,
  String remark = '',
  List<Map<String, Object?>>? categoryAmountPair,
  List<Map<String, Object?>>? tagList,
  List<Map<String, Object?>>? memberList,
  List<Map<String, Object?>>? extras,
}) {
  return <String, Object?>{
    'billId': billId,
    'bookId': bookId,
    'bookName': '家庭主账本',
    'title': title,
    'tradeTime': tradeTime,
    'billType': billType,
    'amount': amount,
    'currencyCode': currencyCode,
    'convertedAmount': ?convertedAmount,
    'toCurrencyCode': ?toCurrencyCode,
    'bookConvertedAmount': ?bookConvertedAmount,
    'orderId': ?orderId,
    'accountId': ?accountId,
    'accountName': accountName,
    'toAccountId': ?toAccountId,
    'toAccountName': ?toAccountName,
    'payeeId': ?payeeId,
    'payeeName': ?payeeName,
    'confirm': confirm,
    'include': include,
    'hasFile': hasFile,
    'remark': remark,
    'categoryAmountPair': categoryAmountPair ??
        <Map<String, Object?>>[
          <String, Object?>{
            'categoryId': 501,
            'categoryName': '餐饮美食',
            'amount': amount,
          },
        ],
    'tagList': tagList ?? const <Map<String, Object?>>[],
    'memberList': memberList ?? const <Map<String, Object?>>[],
    'extras': extras ?? const <Map<String, Object?>>[],
  };
}

Widget _wrapTestStage({
  required _PinnedTlsHarness harness,
  required Widget child,
  double textScale = 1.0,
  bool disableAnimations = false,
  Brightness brightness = Brightness.light,
}) {
  return MultiBlocProvider(
    providers: <BlocProvider<dynamic>>[
      BlocProvider<ActiveScopeCubit>.value(value: harness.activeScopeCubit),
      BlocProvider<ReceiptOwnerCubit>.value(value: harness.receiptOwnerCubit),
      BlocProvider<AmountMaskCubit>.value(value: harness.amountMaskCubit),
      BlocProvider<BusinessModalHostCubit>.value(value: harness.modalHostCubit),
      BlocProvider<BillStreamCoordinationCubit>.value(
        value: harness.coordinationCubit,
      ),
      BlocProvider<AppLockController>.value(value: harness.appLockController),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildFortuneThemeData(brightness: brightness),
      builder: (BuildContext context, Widget? navigatorChild) {
        final MediaQueryData mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: HigTypographyScale(textScale),
            disableAnimations: disableAnimations,
          ),
          child: navigatorChild ?? const SizedBox.shrink(),
        );
      },
      home: Builder(
        builder: (BuildContext context) {
          final PostureMetrics posture =
              PostureMetrics.fromMediaQuery(MediaQuery.of(context));
          return Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                child,
                BusinessModalDispatcher(posture: posture),
              ],
            ),
          );
        },
      ),
    ),
  );
}

List<String> _collectAllVisibleTexts(WidgetTester tester) {
  final List<String> texts = <String>[];
  for (final Widget w in tester.allWidgets) {
    if (w is Text && w.data != null && w.data!.trim().isNotEmpty) {
      texts.add(w.data!);
    } else if (w is RichText) {
      final String plain = w.text.toPlainText();
      if (plain.trim().isNotEmpty) {
        texts.add(plain);
      }
    } else if (w is EditableText) {
      final String val = w.controller.value.text;
      if (val.trim().isNotEmpty) {
        texts.add(val);
      }
    }
  }
  return texts;
}

List<String> _collectAllSemanticsLabels(WidgetTester tester) {
  final List<String> labels = <String>[];
  void walk(SemanticsNode? node) {
    if (node == null) {
      return;
    }
    final SemanticsData data = node.getSemanticsData();
    if (data.label.trim().isNotEmpty) {
      labels.add(data.label);
    }
    if (data.value.trim().isNotEmpty) {
      labels.add(data.value);
    }
    if (data.hint.trim().isNotEmpty) {
      labels.add(data.hint);
    }
    node.visitChildren((SemanticsNode child) {
      walk(child);
      return true;
    });
  }

  walk(tester.binding.rootPipelineOwner.semanticsOwner?.rootSemanticsNode);
  return labels;
}

void main() {
  HttpOverrides.global = null;

  setUp(() {
    HttpOverrides.global = null;
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Suite 1: G-M3-01 双模式同向键集游标分页、跨币种 bookConvertedAmount 视觉单调性与空尾页 total 保真门禁
  // ═══════════════════════════════════════════════════════════════════════════
  group(
    'G-M3-01 (Suite 1) 双模式同向键集游标分页、跨币种 bookConvertedAmount 视觉单调性与空尾页 total 保真门禁',
    () {
      testWidgets(
        'tradeTime 按日分组同秒决胜 (108->105->102)：首页零 cursor、第 2 页仅传 cursorTradeTime+cursorBillId 禁 cursorAmount、空尾页 total=25 绝不归零 + 真实有符号会计展示',
        (WidgetTester tester) async {
          int tailPageMode = 0;
          final _PinnedTlsHarness harness = await _runRealAsync(
            tester,
            () => _startPinnedTlsHarness(
              onRequest: (HttpRequest req, Map<String, Object?> body) async {
                if (req.uri.path == '/fortune/bill/getPage') {
                  final Map<String, String> q = req.uri.queryParameters;
                  final String? cTime = q['cursorTradeTime'];
                  final String? cId = q['cursorBillId'];
                  if (cTime == null && cId == null) {
                    _replyJson(
                      req,
                      data: <String, Object?>{
                        'total': 25,
                        'bookRevision': 10,
                        'paginationMode': 'KEYSET',
                        'nextCursorTradeTime': '2026-12-24 12:00:00',
                        'nextCursorBillId': 105,
                        'rows': <Map<String, Object?>>[
                          _billJson(
                            billId: 108,
                            title: '午间商务简餐',
                            amount: '88.50',
                            bookConvertedAmount: '88.50',
                          ),
                          _billJson(
                            billId: 105,
                            title: '咖啡消费退款',
                            amount: '-26.00',
                            bookConvertedAmount: '-26.00',
                          ),
                        ],
                      },
                    );
                    return;
                  }
                  if (cTime == '2026-12-24 12:00:00' && cId == '105') {
                    _replyJson(
                      req,
                      data: <String, Object?>{
                        'total': 25,
                        'bookRevision': 10,
                        'paginationMode': 'KEYSET',
                        'nextCursorTradeTime': '2026-12-24 12:00:00',
                        'nextCursorBillId': 102,
                        'rows': <Map<String, Object?>>[
                          _billJson(
                            billId: 102,
                            title: '理财红利冲减',
                            billType: 5,
                            amount: '-12.3456',
                            bookConvertedAmount: '-12.3456',
                          ),
                        ],
                      },
                    );
                    return;
                  }
                  if (cTime == '2026-12-24 12:00:00' && cId == '102') {
                    _replyJson(
                      req,
                      data: <String, Object?>{
                        'total': tailPageMode == 0 ? 25 : 0,
                        'bookRevision': 10,
                        'paginationMode': 'KEYSET',
                        'nextCursorTradeTime': null,
                        'nextCursorBillId': null,
                        'rows': const <Object?>[],
                      },
                    );
                    return;
                  }
                }
                _replyJson(
                  req,
                  data: const <String, Object?>{'rows': <Object?>[], 'total': 0},
                );
              },
            ),
          );
          addTearDown(() => _runRealVoid(tester, harness.dispose));

          final BillsStreamCubit cubit = BillsStreamCubit(
            apiService: BillsApiService(
              apiClientProvider: () => harness.apiClient,
            ),
            activeScopeCubit: harness.activeScopeCubit,
            pageSize: 2,
            autoLoadOnInit: false,
          );
          addTearDown(cubit.close);

          await _runRealVoid(tester, cubit.initializeForCurrentBook);

          await tester.pumpWidget(
            _wrapTestStage(
              harness: harness,
              child: BillsStreamScreen(cubit: cubit),
            ),
          );
          await tester.pumpAndSettle();

          final List<_RecordedHttpCall> pageCallsAfterP1 = harness.recordedCalls
              .where((_RecordedHttpCall c) => c.path == '/fortune/bill/getPage')
              .toList();
          expect(pageCallsAfterP1.length, 1);
          final Map<String, String> p1Query =
              pageCallsAfterP1.first.queryParameters;
          expect(p1Query['orderColumn'], 'tradeTime');
          expect(p1Query['orderDirection'], 'descending');
          expect(p1Query.containsKey('cursorTradeTime'), isFalse);
          expect(p1Query.containsKey('cursorAmount'), isFalse);
          expect(p1Query.containsKey('cursorBillId'), isFalse);

          // 验证按日分组头部及真实有符号会计展示（正支出 −¥88.50、负支出「退款 +¥ 26.00」）
          expect(
            find.byKey(const ValueKey<String>('bills_day_header_2026-12-24')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('bill_accounting_prefix_105')),
            findsOneWidget,
          );
          expect(find.textContaining('退款'), findsWidgets);

          // 触发第 2 页：精确携带 cursorTradeTime=2026-12-24 12:00:00 & cursorBillId=105，严禁 cursorAmount！
          await _runRealVoid(tester, cubit.loadNextPage);
          await tester.pumpAndSettle();

          final List<_RecordedHttpCall> pageCallsAfterP2 = harness.recordedCalls
              .where((_RecordedHttpCall c) => c.path == '/fortune/bill/getPage')
              .toList();
          expect(pageCallsAfterP2.length, 2);
          final Map<String, String> p2Query =
              pageCallsAfterP2[1].queryParameters;
          expect(p2Query['orderColumn'], 'tradeTime');
          expect(p2Query['orderDirection'], 'descending');
          expect(p2Query['cursorTradeTime'], '2026-12-24 12:00:00');
          expect(p2Query['cursorBillId'], '105');
          expect(p2Query.containsKey('cursorAmount'), isFalse);

          // 同秒 3 笔 [108, 105, 102] 严格保序、0 漏行、0 重行，且 4 位历史小数 -12.3456 展示「冲减」
          expect(
            cubit.state.items.map((FortuneBillDto b) => b.billId).toList(),
            <int>[108, 105, 102],
          );
          expect(find.textContaining('冲减'), findsWidgets);
          expect(find.textContaining('12.3456'), findsWidgets);

          // 触发第 3 页（空尾页 rows: [], total: 0/25, nextCursor*: null）：展示总条数恒保 25 绝不归零！
          tailPageMode = 1;
          await _runRealVoid(tester, cubit.loadNextPage);
          await tester.pumpAndSettle();

          expect(cubit.state.hasMorePages, isFalse);
          expect(cubit.state.totalCount, 25);
          expect(
            cubit.state.items.map((FortuneBillDto b) => b.billId).toList(),
            <int>[108, 105, 102],
          );
          expect(find.textContaining('共 25 笔'), findsOneWidget);
        },
      );

      testWidgets(
        'convertedAmount 大额平铺跨币种本币单调性：100 USD -> 780 HKD 在 CNY 账本主显 ¥ 724.50（非 780 HKD）、游标严格仅传 cursorAmount+cursorBillId 且防 103 跨模式游标前置阻断',
        (WidgetTester tester) async {
          // 前置契约断言：任何跨模式混传游标或半游标均在本地发包前抛出 ValidationFailure（防止触发服务端 103）
          expect(
            () => BillStreamFilterQuery(
              orderColumn: BillSortColumn.convertedAmount,
            ).toWireQueryParameters(
              bookId: 201,
              recycleBin: false,
              pageSize: 20,
              cursorTradeTime: '2026-12-24 12:00:00',
              cursorBillId: 305,
            ),
            throwsA(isA<ValidationFailure>()),
          );
          expect(
            () => BillStreamFilterQuery().toWireQueryParameters(
              bookId: 201,
              recycleBin: false,
              pageSize: 20,
              cursorAmount: '724.50',
              cursorBillId: 305,
            ),
            throwsA(isA<ValidationFailure>()),
          );
          expect(
            () => BillStreamFilterQuery(
              orderColumn: BillSortColumn.convertedAmount,
            ).toWireQueryParameters(
              bookId: 201,
              recycleBin: false,
              pageSize: 20,
              cursorTradeTime: '2026-12-24 12:00:00',
              cursorAmount: '724.50',
              cursorBillId: 305,
            ),
            throwsA(isA<ValidationFailure>()),
          );

          final _PinnedTlsHarness harness = await _runRealAsync(
            tester,
            () => _startPinnedTlsHarness(
              onRequest: (HttpRequest req, Map<String, Object?> body) async {
                if (req.uri.path == '/fortune/bill/getPage') {
                  final Map<String, String> q = req.uri.queryParameters;
                  if (q['orderColumn'] == 'convertedAmount') {
                    if (q['cursorAmount'] == null &&
                        q['cursorBillId'] == null) {
                      _replyJson(
                        req,
                        data: <String, Object?>{
                          'total': 3,
                          'bookRevision': 22,
                          'paginationMode': 'KEYSET',
                          'nextCursorAmount': '724.50',
                          'nextCursorBillId': 305,
                          'rows': <Map<String, Object?>>[
                            _billJson(
                              billId: 309,
                              title: '美港跨币种调拨',
                              tradeTime: '2026-12-23 18:00:00',
                              billType: 3,
                              currencyCode: 'USD',
                              convertedAmount: '780.00',
                              toCurrencyCode: 'HKD',
                              bookConvertedAmount: '724.50',
                              accountName: '花旗美元户',
                              toAccountId: 12,
                              toAccountName: '汇丰港币户',
                            ),
                            _billJson(
                              billId: 305,
                              title: '机票预订同额支出',
                              tradeTime: '2026-12-24 09:30:00',
                              amount: '724.50',
                              bookConvertedAmount: '724.50',
                            ),
                          ],
                        },
                      );
                      return;
                    }
                    if (q['cursorAmount'] == '724.50' &&
                        q['cursorBillId'] == '305') {
                      _replyJson(
                        req,
                        data: <String, Object?>{
                          'total': 3,
                          'bookRevision': 22,
                          'paginationMode': 'KEYSET',
                          'nextCursorAmount': null,
                          'nextCursorBillId': null,
                          'rows': <Map<String, Object?>>[
                            _billJson(
                              billId: 298,
                              title: '年度会员订阅',
                              tradeTime: '2026-12-20 10:00:00',
                              amount: '500.00',
                              bookConvertedAmount: '500.00',
                            ),
                          ],
                        },
                      );
                      return;
                    }
                  }
                }
                _replyJson(
                  req,
                  data: const <String, Object?>{'rows': <Object?>[], 'total': 0},
                );
              },
            ),
          );
          addTearDown(() => _runRealVoid(tester, harness.dispose));

          final BillsStreamCubit cubit = BillsStreamCubit(
            apiService: BillsApiService(
              apiClientProvider: () => harness.apiClient,
            ),
            activeScopeCubit: harness.activeScopeCubit,
            pageSize: 2,
            autoLoadOnInit: false,
          );
          addTearDown(cubit.close);

          await _runRealVoid(
            tester,
            () => cubit.switchSortColumn(BillSortColumn.convertedAmount),
          );

          await tester.pumpWidget(
            _wrapTestStage(
              harness: harness,
              child: BillsStreamScreen(cubit: cubit),
            ),
          );
          await tester.pumpAndSettle();

          // 大额平铺模式收起按日分组头，改为平铺列表
          expect(
            find.byKey(const ValueKey<String>('bills_day_grouped_timeline')),
            findsNothing,
          );
          expect(
            find.byKey(const ValueKey<String>('bills_flat_amount_list')),
            findsOneWidget,
          );

          // 加载第 2 页：断言严格仅传 cursorAmount=724.50 & cursorBillId=305，零 cursorTradeTime！
          await _runRealVoid(tester, cubit.loadNextPage);
          await tester.pumpAndSettle();

          final List<_RecordedHttpCall> amountCalls = harness.recordedCalls
              .where(
                (_RecordedHttpCall c) =>
                    c.path == '/fortune/bill/getPage' &&
                    c.queryParameters['orderColumn'] == 'convertedAmount',
              )
              .toList();
          expect(amountCalls.length, 2);
          expect(
            amountCalls[0].queryParameters.containsKey('cursorAmount'),
            isFalse,
          );
          expect(
            amountCalls[0].queryParameters.containsKey('cursorTradeTime'),
            isFalse,
          );
          expect(amountCalls[1].queryParameters['cursorAmount'], '724.50');
          expect(amountCalls[1].queryParameters['cursorBillId'], '305');
          expect(
            amountCalls[1].queryParameters.containsKey('cursorTradeTime'),
            isFalse,
          );

          // 验证 UI 主金额显式渲染账本本位币 ¥ 724.50（而非 780.00 HKD）
          final SensitiveAmountText primary309 =
              tester.widget<SensitiveAmountText>(
            find.byKey(const ValueKey<String>('bill_primary_book_amount_309')),
          );
          final SensitiveAmountText primary305 =
              tester.widget<SensitiveAmountText>(
            find.byKey(const ValueKey<String>('bill_primary_book_amount_305')),
          );
          final SensitiveAmountText primary298 =
              tester.widget<SensitiveAmountText>(
            find.byKey(const ValueKey<String>('bill_primary_book_amount_298')),
          );
          expect(primary309.currencyPrefix, '¥');
          expect(primary309.money, DecimalMoney.parse('724.50'));
          expect(primary305.money, DecimalMoney.parse('724.50'));
          expect(primary298.money, DecimalMoney.parse('500.00'));

          // 严格单调非递增校验 + 同额按 billId 严格递减校验 (309 > 305)
          final List<FortuneBillDto> renderedItems = cubit.state.items;
          expect(renderedItems.length, 3);
          for (int i = 0; i + 1 < renderedItems.length; i++) {
            final DecimalMoney curAmt = renderedItems[i]
                .resolveEffectiveBookConvertedAmount(bookBaseCurrency: 'CNY')!;
            final DecimalMoney nextAmt = renderedItems[i + 1]
                .resolveEffectiveBookConvertedAmount(bookBaseCurrency: 'CNY')!;
            final int cmp = curAmt.compareTo(nextAmt);
            expect(cmp >= 0, isTrue);
            if (cmp == 0) {
              expect(
                renderedItems[i].billId > renderedItems[i + 1].billId,
                isTrue,
              );
            }
          }
        },
      );
    },
  );

  // ═══════════════════════════════════════════════════════════════════════════
  // Suite 2: G-M3-01 OFFSET 降级兼容 + 四大不改变 total 并发突变 bookRevision 水位漂移零漏行重锚门禁
  // ═══════════════════════════════════════════════════════════════════════════
  group(
    'G-M3-01 (Suite 2) OFFSET 降级兼容 + 四大不改变 total 并发突变 bookRevision 水位漂移零漏行重锚门禁',
    () {
      testWidgets(
        'M0-S5 汇率隔离琥珀色合规横幅 + 四大保持 total==4 不变并发突变（①已读行改额落尾 ②未读行改时升顶 ③一删一增 ④后台补汇率重算）100% 检出 bookRevision 10->11 并无感重锚零漏行零重行',
        (WidgetTester tester) async {
          int serverBookRevision = 10;
          int serverFxQuarantined = 2;
          bool serverConversionIncomplete = true;
          List<Map<String, Object?>> serverOrderedSnapshot =
              <Map<String, Object?>>[];

          List<Map<String, Object?>> buildInitialRev10Snapshot() {
            return <Map<String, Object?>>[
              _billJson(
                billId: 40,
                title: '流水 #40',
                tradeTime: '2026-12-24 16:00:00',
                amount: '400.00',
                bookConvertedAmount: '400.00',
              ),
              _billJson(
                billId: 30,
                title: '流水 #30',
                tradeTime: '2026-12-24 15:00:00',
                amount: '300.00',
                bookConvertedAmount: '300.00',
              ),
              _billJson(
                billId: 20,
                title: '流水 #20',
                tradeTime: '2026-12-24 14:00:00',
                amount: '200.00',
                bookConvertedAmount: '200.00',
              ),
              _billJson(
                billId: 10,
                title: '流水 #10',
                tradeTime: '2026-12-24 13:00:00',
                bookConvertedAmount: '100.00',
              ),
            ];
          }

          serverOrderedSnapshot = buildInitialRev10Snapshot();

          final _PinnedTlsHarness harness = await _runRealAsync(
            tester,
            () => _startPinnedTlsHarness(
              onRequest: (HttpRequest req, Map<String, Object?> body) async {
                if (req.uri.path == '/fortune/bill/getPage') {
                  final Map<String, String> q = req.uri.queryParameters;
                  expect(q.containsKey('cursorTradeTime'), isFalse);
                  expect(q.containsKey('cursorAmount'), isFalse);
                  expect(q.containsKey('cursorBillId'), isFalse);

                  final int pageNum = int.parse(q['pageNum'] ?? '1');
                  final int pageSize = int.parse(q['pageSize'] ?? '2');
                  final int start = ((pageNum - 1) * pageSize)
                      .clamp(0, serverOrderedSnapshot.length);
                  final int end = (start + pageSize)
                      .clamp(start, serverOrderedSnapshot.length);
                  final List<Map<String, Object?>> slice =
                      serverOrderedSnapshot.sublist(start, end);

                  _replyJson(
                    req,
                    data: <String, Object?>{
                      'total': serverOrderedSnapshot.length,
                      'bookRevision': serverBookRevision,
                      'paginationMode': 'OFFSET',
                      'fxQuarantinedCount': serverFxQuarantined,
                      'conversionIncomplete': serverConversionIncomplete,
                      'rows': slice,
                    },
                  );
                  return;
                }
                _replyJson(
                  req,
                  data: const <String, Object?>{'rows': <Object?>[], 'total': 0},
                );
              },
            ),
          );
          addTearDown(() => _runRealVoid(tester, harness.dispose));

          final BillsStreamCubit cubit = BillsStreamCubit(
            apiService: BillsApiService(
              apiClientProvider: () => harness.apiClient,
            ),
            activeScopeCubit: harness.activeScopeCubit,
            pageSize: 2,
            autoLoadOnInit: false,
          );
          addTearDown(cubit.close);

          await tester.pumpWidget(
            _wrapTestStage(
              harness: harness,
              child: BillsStreamScreen(cubit: cubit),
            ),
          );

          final List<(String, List<Map<String, Object?>>, List<int>, int, bool)>
              fourSameTotalMutations =
              <(String, List<Map<String, Object?>>, List<int>, int, bool)>[
            (
              '① 修改第 1 页已读 bill#40 金额使其排序落至末尾',
              <Map<String, Object?>>[
                _billJson(
                  billId: 30,
                  title: '流水 #30',
                  amount: '300.00',
                  bookConvertedAmount: '300.00',
                ),
                _billJson(
                  billId: 20,
                  title: '流水 #20',
                  amount: '200.00',
                  bookConvertedAmount: '200.00',
                ),
                _billJson(
                  billId: 10,
                  title: '流水 #10',
                  bookConvertedAmount: '100.00',
                ),
                _billJson(
                  billId: 40,
                  title: '流水 #40(改额)',
                  amount: '50.00',
                  bookConvertedAmount: '50.00',
                ),
              ],
              <int>[30, 20, 10, 40],
              2,
              true,
            ),
            (
              '② 修改第 2 页未读 bill#10 的 tradeTime 使其升至第 1 页首行',
              <Map<String, Object?>>[
                _billJson(
                  billId: 10,
                  title: '流水 #10(改时升顶)',
                  tradeTime: '2026-12-24 19:00:00',
                  bookConvertedAmount: '100.00',
                ),
                _billJson(
                  billId: 40,
                  title: '流水 #40',
                  tradeTime: '2026-12-24 16:00:00',
                  amount: '400.00',
                  bookConvertedAmount: '400.00',
                ),
                _billJson(
                  billId: 30,
                  title: '流水 #30',
                  tradeTime: '2026-12-24 15:00:00',
                  amount: '300.00',
                  bookConvertedAmount: '300.00',
                ),
                _billJson(
                  billId: 20,
                  title: '流水 #20',
                  tradeTime: '2026-12-24 14:00:00',
                  amount: '200.00',
                  bookConvertedAmount: '200.00',
                ),
              ],
              <int>[10, 40, 30, 20],
              2,
              true,
            ),
            (
              '③ 软删旧流水 bill#20 + 新增新流水 bill#50（一删一增后 total 恒等于 4）',
              <Map<String, Object?>>[
                _billJson(
                  billId: 50,
                  title: '新入账流水 #50',
                  tradeTime: '2026-12-24 20:00:00',
                  amount: '500.00',
                  bookConvertedAmount: '500.00',
                ),
                _billJson(
                  billId: 40,
                  title: '流水 #40',
                  tradeTime: '2026-12-24 16:00:00',
                  amount: '400.00',
                  bookConvertedAmount: '400.00',
                ),
                _billJson(
                  billId: 30,
                  title: '流水 #30',
                  tradeTime: '2026-12-24 15:00:00',
                  amount: '300.00',
                  bookConvertedAmount: '300.00',
                ),
                _billJson(
                  billId: 10,
                  title: '流水 #10',
                  tradeTime: '2026-12-24 13:00:00',
                  bookConvertedAmount: '100.00',
                ),
              ],
              <int>[50, 40, 30, 10],
              2,
              true,
            ),
            (
              '④ 后台补录缺失汇率触发 bookConvertedAmount 重算重排',
              <Map<String, Object?>>[
                _billJson(
                  billId: 20,
                  title: '补汇后重算 #20',
                  amount: '80.00',
                  currencyCode: 'USD',
                  bookConvertedAmount: '580.00',
                ),
                _billJson(
                  billId: 40,
                  title: '流水 #40',
                  amount: '400.00',
                  bookConvertedAmount: '400.00',
                ),
                _billJson(
                  billId: 10,
                  title: '补汇后重算 #10',
                  amount: '50.00',
                  currencyCode: 'USD',
                  bookConvertedAmount: '362.50',
                ),
                _billJson(
                  billId: 30,
                  title: '流水 #30',
                  amount: '300.00',
                  bookConvertedAmount: '300.00',
                ),
              ],
              <int>[20, 40, 10, 30],
              0,
              false,
            ),
          ];

          int expectedReanchors = 0;
          for (final (
                String scenarioName,
                List<Map<String, Object?>> mutatedRev11Rows,
                List<int> expectedIds,
                int nextFxCount,
                bool nextIncomplete,
              ) in fourSameTotalMutations) {
            serverBookRevision = 10;
            serverFxQuarantined = 2;
            serverConversionIncomplete = true;
            serverOrderedSnapshot = buildInitialRev10Snapshot();

            await _runRealVoid(tester, cubit.loadFirstPage);
            await tester.pumpAndSettle();

            expect(
              cubit.state.items.map((FortuneBillDto b) => b.billId).toList(),
              <int>[40, 30],
              reason: '$scenarioName 首页锚点校验',
            );
            expect(cubit.state.anchorBookRevision, 10);
            expect(
              find.byKey(
                const ValueKey<String>('bills_fx_quarantine_amber_banner'),
              ),
              findsOneWidget,
              reason: 'OFFSET + fxQuarantinedCount=2 必须渲染琥珀色汇率隔离提示条',
            );

            serverBookRevision = 11;
            serverFxQuarantined = nextFxCount;
            serverConversionIncomplete = nextIncomplete;
            serverOrderedSnapshot = mutatedRev11Rows;

            await _runRealVoid(tester, cubit.loadNextPage);
            await tester.pumpAndSettle();

            expectedReanchors += 1;
            expect(cubit.state.reanchorTriggerCount, expectedReanchors);
            expect(cubit.state.anchorBookRevision, 11);
            expect(cubit.state.totalCount, 4);
            expect(
              find.byKey(
                const ValueKey<String>('bills_watermark_reanchored_banner'),
              ),
              findsOneWidget,
              reason: '$scenarioName 必须弹出无感重锚提示条',
            );

            final List<int> actualIds =
                cubit.state.items.map((FortuneBillDto b) => b.billId).toList();
            expect(
              actualIds,
              expectedIds,
              reason: '$scenarioName 重锚后必须与服务端 revision=11 全集 1:1 严格一致（0 漏行、0 重行）',
            );
            expect(actualIds.toSet().length, 4);
          }
        },
      );
    },
  );

  // ═══════════════════════════════════════════════════════════════════════════
  // Suite 3: 主流水 13 项筛选 17 参数精确映射、501 项前置阻断、旧节点 12 类 billTypes 归并、
  //          成员空值「未指定」、行级操作与 #billId 回执高亮门禁
  // ═══════════════════════════════════════════════════════════════════════════
  group(
    'G-M3-01 (Suite 3) 13 项筛选 17 参数映射、501 集合前置阻断、旧节点 billTypes 归并、成员未指定、行级操作与 #billId 高亮门禁',
    () {
      testWidgets(
        '展开 13 项筛选抽屉 + apiXray 显影：提交全部 13 项控件精确输出 17 个查询排序参数（title/remark 物理分离、orderDirection 全拼 ascending），501 项集合本地硬阻断 0 发包',
        (WidgetTester tester) async {
          final _PinnedTlsHarness harness = await _runRealAsync(
            tester,
            () => _startPinnedTlsHarness(
              onRequest: (HttpRequest req, Map<String, Object?> body) async {
                final String p = req.uri.path;
                if (p == '/fortune/category/getList') {
                  _replyJson(
                    req,
                    data: <Map<String, Object?>>[
                      <String, Object?>{
                        'categoryId': 501,
                        'categoryName': '餐饮美食',
                        'categoryType': 1,
                        'parentId': -1,
                        'enable': true,
                      },
                    ],
                  );
                  return;
                }
                if (p == '/fortune/tag/getList') {
                  _replyJson(
                    req,
                    data: <Map<String, Object?>>[
                      <String, Object?>{
                        'tagId': 601,
                        'tagName': '差旅报销',
                        'parentId': -1,
                        'enable': true,
                      },
                    ],
                  );
                  return;
                }
                if (p.startsWith('/fortune/payee/') && p.endsWith('/getEnableList')) {
                  _replyJson(
                    req,
                    data: <Map<String, Object?>>[
                      <String, Object?>{
                        'payeeId': 701,
                        'payeeName': '星巴克',
                        'enable': true,
                      },
                    ],
                  );
                  return;
                }
                if (p.startsWith('/fortune/member/') && p.endsWith('/getEnableList')) {
                  _replyJson(
                    req,
                    data: <Map<String, Object?>>[
                      <String, Object?>{
                        'memberId': 801,
                        'memberName': '伴侣',
                        'enable': true,
                      },
                    ],
                  );
                  return;
                }
                if (p.startsWith('/fortune/account/') && p.endsWith('/getEnableList')) {
                  _replyJson(
                    req,
                    data: <Map<String, Object?>>[
                      <String, Object?>{
                        'accountId': 11,
                        'accountName': '招商储蓄卡',
                        'currencyCode': 'CNY',
                        'accountType': 1,
                        'enable': true,
                      },
                    ],
                  );
                  return;
                }
                if (p == '/fortune/bill/getPage') {
                  _replyJson(
                    req,
                    data: <String, Object?>{
                      'total': 1,
                      'bookRevision': 31,
                      'paginationMode': 'KEYSET',
                      'rows': <Map<String, Object?>>[
                        _billJson(billId: 901, title: '命中筛选流水'),
                      ],
                    },
                  );
                  return;
                }
                _replyJson(req, data: const <Object?>[]);
              },
            ),
          );
          addTearDown(() => _runRealVoid(tester, harness.dispose));

          final DictionariesApiService dictService = DictionariesApiService(
            apiClientProvider: () => harness.apiClient,
          );
          final AccountsApiService accountsService = AccountsApiService(
            apiClientProvider: () => harness.apiClient,
          );
          final BillsStreamCubit cubit = BillsStreamCubit(
            apiService: BillsApiService(
              apiClientProvider: () => harness.apiClient,
            ),
            activeScopeCubit: harness.activeScopeCubit,
            dictionariesLookupPort: dictService,
            accountsLookupPort: accountsService,
            autoLoadOnInit: false,
          );
          addTearDown(cubit.close);

          await _runRealVoid(tester, cubit.initializeForCurrentBook);

          await tester.pumpWidget(
            _wrapTestStage(
              harness: harness,
              child: BillsStreamScreen(cubit: cubit),
            ),
          );
          await tester.pumpAndSettle();

          await _runRealVoid(tester, cubit.toggleSortDirection);
          await tester.pumpAndSettle();
          expect(
            cubit.state.filter.orderDirection,
            BillSortDirection.ascending,
          );

          await tester.tap(
            find.byKey(const ValueKey<String>('bills_toggle_13_filters_chip')),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey<String>('bills_filter_1_start_date')),
            findsOneWidget,
          );

          await tester.enterText(
            find.byKey(const ValueKey<String>('bills_filter_1_start_date')),
            '2026-01-01',
          );
          await tester.enterText(
            find.byKey(const ValueKey<String>('bills_filter_1_end_date')),
            '2026-12-31',
          );
          await tester.enterText(
            find.descendant(
              of: find.byKey(
                const ValueKey<String>('bills_filter_2_amount_min'),
              ),
              matching: find.byType(TextField),
            ),
            '-300.50',
          );
          await tester.enterText(
            find.descendant(
              of: find.byKey(
                const ValueKey<String>('bills_filter_2_amount_max'),
              ),
              matching: find.byType(TextField),
            ),
            '9999.99',
          );

          Future<void> tapDrawerChip(String keyStr) async {
            final Finder f = find.byKey(ValueKey<String>(keyStr));
            await tester.ensureVisible(f);
            await tester.pumpAndSettle();
            await tester.tap(f);
            await tester.pumpAndSettle();
          }

          Future<void> tapSheetOption(String optionKey) async {
            final Finder opt = find.byKey(ValueKey<String>(optionKey));
            if (opt.evaluate().isEmpty) {
              final Finder sheetScroll = find.descendant(
                of: find.byKey(
                  const ValueKey<String>('fb_adaptive_picker_sheet_card'),
                ),
                matching: find.byType(Scrollable),
              );
              await tester.scrollUntilVisible(
                opt,
                120.0,
                scrollable: sheetScroll.first,
              );
            }
            await tester.ensureVisible(opt);
            await tester.pumpAndSettle();
            await tester.tap(opt);
            await tester.pumpAndSettle();
          }

          Future<void> confirmMultiPickerSheet() async {
            final Finder flatDone =
                find.byKey(const ValueKey<String>('fb_picker_multi_done_btn'));
            if (flatDone.evaluate().isNotEmpty) {
              await tester.tap(flatDone);
            } else {
              final Finder treeDone = find.descendant(
                of: find.byKey(
                  const ValueKey<String>('fb_adaptive_picker_sheet_card'),
                ),
                matching: find.textContaining('完成'),
              );
              await tester.tap(treeDone.first);
            }
            await tester.pumpAndSettle();
          }

          // 3. 资金账户（单选面板）
          await tapDrawerChip('bills_filter_3_account_picker');
          await tapSheetOption('bills_filter_3_account_11');

          // 4. 流水类型（多选面板：1 支出 / 5 理财收益 / 7 报销垫付）
          await tapDrawerChip('bills_filter_4_bill_types_picker');
          await tapSheetOption('bills_filter_4_bill_type_1');
          await tapSheetOption('bills_filter_4_bill_type_5');
          await tapSheetOption('bills_filter_4_bill_type_7');
          await confirmMultiPickerSheet();

          // 5. 收支分类（三级树多选面板）
          await tapDrawerChip('bills_filter_5_category_picker');
          await tapSheetOption('bills_filter_5_category_501');
          await confirmMultiPickerSheet();

          // 6. 交易标签（三级树多选面板）
          await tapDrawerChip('bills_filter_6_tag_picker');
          await tapSheetOption('bills_filter_6_tag_601');
          await confirmMultiPickerSheet();

          // 7. 记账成员（多选面板）
          await tapDrawerChip('bills_filter_7_member_picker');
          await tapSheetOption('bills_filter_7_member_801');
          await confirmMultiPickerSheet();

          // 8. 交易对象（单选面板）
          await tapDrawerChip('bills_filter_8_payee_picker');
          await tapSheetOption('bills_filter_8_payee_701');

          final Finder titleField =
              find.byKey(const ValueKey<String>('bills_filter_9_title'));
          await tester.ensureVisible(titleField);
          await tester.enterText(titleField, '仅标题检索词');

          final Finder remarkField =
              find.byKey(const ValueKey<String>('bills_filter_10_remark'));
          await tester.ensureVisible(remarkField);
          await tester.enterText(remarkField, '仅备注独立词');

          await tapDrawerChip('bills_filter_11_confirm_false');
          await tapDrawerChip('bills_filter_12_include_true');

          final Finder orderField =
              find.byKey(const ValueKey<String>('bills_filter_13_order_id'));
          await tester.ensureVisible(orderField);
          await tester.enterText(orderField, '8801');
          await tapDrawerChip('bills_filter_13_has_file_chip');

          harness.recordedCalls.clear();
          final Finder applyBtn =
              find.byKey(const ValueKey<String>('bills_apply_13_filters_btn'));
          await tester.ensureVisible(applyBtn);
          await tester.pumpAndSettle();
          await _tapAndWaitSocket(tester, applyBtn);

          final List<_RecordedHttpCall> filterCalls = harness.recordedCalls
              .where((_RecordedHttpCall c) => c.path == '/fortune/bill/getPage')
              .toList();
          expect(filterCalls.length, 1);
          final Map<String, String> q = filterCalls.single.queryParameters;

          expect(q['tradeTimeStartTime'], '2026-01-01');
          expect(q['tradeTimeEndTime'], '2026-12-31');
          expect(q['amountMin'], '-300.5');
          expect(q['amountMax'], '9999.99');
          expect(q['accountId'], '11');
          expect(q['billTypes'], '1,5,7');
          expect(q['categoryIds'], '501');
          expect(q['tagIds'], '601');
          expect(q['memberIds'], '801');
          expect(q['payeeId'], '701');
          expect(q['title'], '仅标题检索词');
          expect(q['remark'], '仅备注独立词');
          expect(q['confirm'], 'false');
          expect(q['include'], 'true');
          expect(q['orderId'], '8801');
          expect(q['fileInclude'], 'true');
          expect(q['orderColumn'], 'tradeTime');
          expect(q['orderDirection'], 'ascending');
          expect(cubit.state.filter.activeFilterControlCount, 13);

          // 501 项集合上限前置硬拦截：分别向 categoryIds / tagIds / memberIds 注入 501 项，网络请求数严格为 0！
          final List<int> oversize501 =
              List<int>.generate(501, (int i) => i + 1);
          harness.recordedCalls.clear();

          await _runRealVoid(
            tester,
            () => cubit.applyFilterQuery(
              BillStreamFilterQuery(categoryIds: oversize501),
            ),
          );
          expect(cubit.state.validationOrActionError, contains('categoryIds'));
          expect(harness.recordedCalls, isEmpty);

          await _runRealVoid(
            tester,
            () => cubit.applyFilterQuery(
              BillStreamFilterQuery(tagIds: oversize501),
            ),
          );
          expect(cubit.state.validationOrActionError, contains('tagIds'));
          expect(harness.recordedCalls, isEmpty);

          await _runRealVoid(
            tester,
            () => cubit.applyFilterQuery(
              BillStreamFilterQuery(memberIds: oversize501),
            ),
          );
          expect(cubit.state.validationOrActionError, contains('memberIds'));
          expect(harness.recordedCalls, isEmpty);
        },
      );

      testWidgets(
        '旧 db214a9 节点多选 [1, 5, 7] 三类 billTypes 有界本地同向归并分页 + memberList:[] 恒显「未指定」+ VISITOR 0 发包 + 单据分录 version 刷新 + #12 票据灯箱 + #billId 青绿高亮',
        (WidgetTester tester) async {
          final _PinnedTlsHarness harness = await _runRealAsync(
            tester,
            () => _startPinnedTlsHarness(
              onRequest: (HttpRequest req, Map<String, Object?> body) async {
                final String p = req.uri.path;
                final Map<String, String> q = req.uri.queryParameters;

                if (p == '/fortune/bill/getPage') {
                  final String? singleType = q['billType'];
                  if (singleType == '1') {
                    _replyJson(
                      req,
                      data: <String, Object?>{
                        'total': 2,
                        'rows': <Map<String, Object?>>[
                          _billJson(
                            billId: 710,
                            title: '旧节点支出 A',
                            tradeTime: '2026-12-24 18:00:00',
                            amount: '120.00',
                            hasFile: true,
                          ),
                          _billJson(
                            billId: 702,
                            title: '旧节点支出 B',
                            tradeTime: '2026-12-24 10:00:00',
                            amount: '60.00',
                          ),
                        ],
                      },
                    );
                    return;
                  }
                  if (singleType == '5') {
                    _replyJson(
                      req,
                      data: <String, Object?>{
                        'total': 1,
                        'rows': <Map<String, Object?>>[
                          _billJson(
                            billId: 715,
                            title: '旧节点理财收益',
                            tradeTime: '2026-12-24 18:00:00',
                            billType: 5,
                            amount: '35.80',
                          ),
                        ],
                      },
                    );
                    return;
                  }
                  if (singleType == '7') {
                    _replyJson(
                      req,
                      data: <String, Object?>{
                        'total': 1,
                        'rows': <Map<String, Object?>>[
                          _billJson(
                            billId: 708,
                            title: '报销垫付分录',
                            tradeTime: '2026-12-24 15:00:00',
                            billType: 7,
                            orderId: 5501,
                            confirm: false,
                            amount: '260.00',
                          ),
                        ],
                      },
                    );
                    return;
                  }
                  _replyJson(
                    req,
                    data: <String, Object?>{
                      'total': 2,
                      'bookRevision': 40,
                      'paginationMode': 'KEYSET',
                      'rows': <Map<String, Object?>>[
                        _billJson(
                          billId: 710,
                          title: '带票据普通支出',
                          tradeTime: '2026-12-24 18:00:00',
                          amount: '120.00',
                          hasFile: true,
                          confirm: false,
                        ),
                        _billJson(
                          billId: 708,
                          title: '报销垫付分录',
                          tradeTime: '2026-12-24 15:00:00',
                          billType: 7,
                          orderId: 5501,
                          amount: '260.00',
                        ),
                      ],
                    },
                  );
                  return;
                }

                if (p.endsWith('/confirm') ||
                    p.endsWith('/unConfirm') ||
                    p.endsWith('/include') ||
                    p.endsWith('/exclude') ||
                    p.endsWith('/remove')) {
                  _replyJson(req, data: true);
                  return;
                }

                if (p == '/fortune/bill/file/710/getByBillId') {
                  _replyJson(
                    req,
                    data: <Map<String, Object?>>[
                      <String, Object?>{
                        'fileId': 9901,
                        'originalName': 'receipt_710.png',
                        'contentType': 'image/png',
                        'size': 256,
                        'fileData': _kValid1x1PngBase64,
                      },
                    ],
                  );
                  return;
                }

                _replyJson(req, data: const <Object?>[]);
              },
            ),
          );
          addTearDown(() => _runRealVoid(tester, harness.dispose));

          ServerNodeBaselineInfo activeNode =
              const ServerNodeBaselineInfo.legacyDb214a9();

          final BillsStreamCubit cubit = BillsStreamCubit(
            apiService: BillsApiService(
              apiClientProvider: () => harness.apiClient,
            ),
            activeScopeCubit: harness.activeScopeCubit,
            receiptOwnerCubit: harness.receiptOwnerCubit,
            coordinationCubit: harness.coordinationCubit,
            modalHostCubit: harness.modalHostCubit,
            nodeBaselineProvider: () => activeNode,
            pageSize: 2,
            autoLoadOnInit: false,
          );
          addTearDown(cubit.close);

          // 1. 旧 db214a9 节点多选 [1, 5, 7]：按类型单值 billType (pageSize=500) 拉取并在本地按 (tradeTime, billId) 同向归并切片
          await _runRealVoid(
            tester,
            () => cubit.applyFilterQuery(
              BillStreamFilterQuery(billTypes: const <int>[1, 5, 7]),
            ),
          );

          final List<_RecordedHttpCall> legacyCalls = harness.recordedCalls
              .where((_RecordedHttpCall c) => c.path == '/fortune/bill/getPage')
              .toList();
          expect(legacyCalls.length, 3);
          expect(
            legacyCalls
                .map((_RecordedHttpCall c) => c.queryParameters['billType'])
                .toSet(),
            <String?>{'1', '5', '7'},
          );
          expect(
            legacyCalls.every(
              (_RecordedHttpCall c) =>
                  c.queryParameters['pageSize'] == '500' &&
                  !c.queryParameters.containsKey('billTypes'),
            ),
            isTrue,
          );

          // 同秒 18:00:00 的 #715 与 #710 按 billId 同向降序决胜 -> 完整全序为 [715, 710] + 第 2 页 [708, 702]
          expect(cubit.state.usedLegacyMultiTypeMerge, isTrue);
          expect(cubit.state.totalCount, 4);
          expect(
            cubit.state.items.map((FortuneBillDto b) => b.billId).toList(),
            <int>[715, 710],
          );

          harness.recordedCalls.clear();
          await _runRealVoid(tester, cubit.loadNextPage);
          expect(harness.recordedCalls, isEmpty);
          expect(
            cubit.state.items.map((FortuneBillDto b) => b.billId).toList(),
            <int>[715, 710, 708, 702],
          );

          // 2. 切回 v1.8.2-freeze 主路径渲染 UI，校验 memberList:[] 恒显「未指定」绝不回退“本人”
          activeNode = const ServerNodeBaselineInfo.modernFreeze();
          await _runRealVoid(tester, cubit.clearAll13Filters);

          await tester.pumpWidget(
            _wrapTestStage(
              harness: harness,
              child: BillsStreamScreen(cubit: cubit),
            ),
          );
          await tester.pumpAndSettle();

          // UI-P6A 规格 4.2：主流水行当成员为空/未指定时直接省略冗余的「成员：未指定」，且绝不回退为「本人」
          expect(find.textContaining('成员：未指定'), findsNothing);
          for (final String txt in _collectAllVisibleTexts(tester)) {
            expect(txt.contains('本人'), isFalse);
          }

          // 3. VISITOR=3 只读角色前置拦截：调用确认/计入/删除均 0 网络发包！
          harness.activeScopeCubit.switchActiveBookScope(
            groupId: 1,
            groupRole: GroupRole.visitor,
            bookId: 201,
            baseCurrency: 'CNY',
          );
          await _runRealVoid(tester, cubit.loadFirstPage);
          await tester.pumpAndSettle();

          harness.recordedCalls.clear();
          final FortuneBillDto target710 = cubit.state.items.first;
          await _runRealVoid(tester, () => cubit.toggleBillConfirm(target710));
          await _runRealVoid(tester, () => cubit.toggleBillInclude(target710));
          await _runRealVoid(
            tester,
            () => cubit.confirmAndRemoveBill(target710),
          );
          expect(harness.recordedCalls, isEmpty);

          // 4. 恢复 OWNER(1) 角色：校验 confirm / 单据分录 include 触发 OrderVersionRefreshNotice / 二次确认 remove / #12 灯箱 / #billId 青绿高亮
          harness.activeScopeCubit.switchActiveBookScope(
            groupId: 1,
            groupRole: GroupRole.owner,
            bookId: 201,
            baseCurrency: 'CNY',
          );
          await _runRealVoid(tester, cubit.loadFirstPage);
          await tester.pumpAndSettle();
          harness.recordedCalls.clear();

          // UI-P6A 规格 4.2：行内展示安静琥珀色「待确认」小微标，点击行打开详情操作单顶部主按钮「确认此笔入账」
          expect(
            find.byKey(const ValueKey<String>('bill_pending_badge_710')),
            findsOneWidget,
          );
          await tester.tap(
            find.byKey(const ValueKey<String>('bill_row_card_710')),
          );
          await tester.pumpAndSettle();
          await _tapAndWaitSocket(
            tester,
            find.byKey(const ValueKey<String>('bill_action_confirm_710')),
          );
          expect(
            harness.recordedCalls.any(
              (_RecordedHttpCall c) =>
                  c.method == 'PATCH' &&
                  c.path == '/fortune/bill/201/710/confirm',
            ),
            isTrue,
          );
          await tester.tap(
            find.byKey(
              const ValueKey<String>('bill_detail_sheet_header_close_btn'),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(
            find.byKey(const ValueKey<String>('bill_action_more_708')),
          );
          await tester.pumpAndSettle();
          await _tapAndWaitSocket(
            tester,
            find.byKey(const ValueKey<String>('bill_action_include_708')),
          );
          expect(
            harness.recordedCalls.any(
              (_RecordedHttpCall c) =>
                  c.method == 'PATCH' &&
                  c.path == '/fortune/bill/201/708/exclude',
            ),
            isTrue,
          );
          await tester.tap(
            find.byKey(
              const ValueKey<String>('bill_detail_sheet_header_close_btn'),
            ),
          );
          await tester.pumpAndSettle();
          final OrderVersionRefreshNotice? orderNotice =
              harness.coordinationCubit.state.latestOrderVersionNotice;
          expect(orderNotice, isNotNull);
          expect(orderNotice!.orderId, 5501);
          expect(orderNotice.triggerBillId, 708);
          expect(orderNotice.reason, 'exclude');

          // ReceiptOwnerCubit 发布 #708 入账回执 -> 目标行以 58 色青绿语义色（#F0FDFA / #0F766E）高亮
          harness.receiptOwnerCubit.claimReceipt(
            receiptId: 'rcpt-708',
            channel: ReceiptSourceChannel.financeOrderV2,
            scopeSnapshot: harness.activeScopeCubit.state.snapshot,
            billId: 708,
            summaryCode: 'ORDER_ENTRY_COMMITTED',
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey<String>('bill_row_highlighted_708')),
            findsOneWidget,
          );
          final FortuneSemanticTheme lightSemantic =
              FortuneSemanticTheme.resolve(brightness: Brightness.light);
          final DecoratedBox highlightedBox = tester.widget<DecoratedBox>(
            find.byKey(const ValueKey<String>('bill_row_card_708')),
          );
          final BoxDecoration boxDec =
              highlightedBox.decoration as BoxDecoration;
          expect(boxDec.color, lightSemantic.systemSuccessTeal.tintSurface);
          expect(
            (boxDec.border! as Border).top.color,
            lightSemantic.systemSuccessTeal.foreground,
          );

          // 点击 #710 票据附件徽章 -> GET /fortune/bill/file/710/getByBillId 并唤起 #12 goods_lightbox
          await _tapAndWaitSocket(
            tester,
            find.byKey(const ValueKey<String>('bill_action_attachments_710')),
          );

          expect(
            harness.modalHostCubit.state.activeRequest?.kind,
            BusinessModalKind.goodsLightbox,
          );
          expect(
            harness.recordedCalls.any(
              (_RecordedHttpCall c) =>
                  c.method == 'GET' &&
                  c.path == '/fortune/bill/file/710/getByBillId',
            ),
            isTrue,
          );
          harness.modalHostCubit.closeModal();
          await tester.pumpAndSettle();

          // 二次确认软删 #710 -> 先展开确认按钮（零发包），再点「确认删除」触发 DELETE /fortune/bill/201/710/remove
          harness.recordedCalls.clear();
          await tester.tap(
            find.byKey(
              const ValueKey<String>('bill_action_more_710'),
            ),
          );
          await tester.pumpAndSettle();
          final Finder deleteReq710 = find.byKey(
            const ValueKey<String>('bill_action_delete_request_710'),
          );
          await tester.ensureVisible(deleteReq710);
          await tester.pumpAndSettle();
          await tester.tap(deleteReq710);
          await tester.pumpAndSettle();
          expect(harness.recordedCalls, isEmpty);

          await _tapAndWaitSocket(
            tester,
            find.byKey(const ValueKey<String>('bill_action_delete_confirm_710')),
          );
          expect(
            harness.recordedCalls.any(
              (_RecordedHttpCall c) =>
                  c.method == 'DELETE' &&
                  c.path == '/fortune/bill/201/710/remove',
            ),
            isTrue,
          );
        },
      );
    },
  );

  // ═══════════════════════════════════════════════════════════════════════════
  // Suite 4: 总览工作台三接口并行互斥双胶囊、monthStartDay 跨小月钳制、7 卡双通道布局持久化、
  //          解耦脉冲骨架屏与 hideAmounts + 3.0x 零溢出门禁
  // ═══════════════════════════════════════════════════════════════════════════
  group(
    'G-M3-01 & Part A (Suite 4) 总览三接口并行互斥双胶囊、monthStartDay 小月钳制、7 卡持久化、解耦骨架屏与 hideAmounts + 3.0x 门禁',
    () {
      testWidgets(
        'monthStartDay=31 平年二月 (2026-02-15) 钳制不越界 + 三接口并行互斥双胶囊（忽略 DashboardVo.unconfirmedCount=99 干扰项）+ 旧节点 <=100 精确累加 vs >100 降级标签 + 局部重试',
        (WidgetTester tester) async {
          final CustomBillingPeriodWindow feb15Clamp =
              CustomBillingPeriodWindow.compute(
            monthStartDay: 31,
            serverLocalDateOverride: (2026, 2, 15),
          );
          expect(feb15Clamp.usesCustomPeriodType3, isTrue);
          expect(feb15Clamp.startDate, '2026-01-31');
          expect(feb15Clamp.endDate, '2026-02-27');

          final CustomBillingPeriodWindow feb28Clamp =
              CustomBillingPeriodWindow.compute(
            monthStartDay: 31,
            serverLocalDateOverride: (2026, 2, 28),
          );
          expect(feb28Clamp.startDate, '2026-02-28');
          expect(feb28Clamp.endDate, '2026-03-30');

          final CustomBillingPeriodWindow day25Win =
              CustomBillingPeriodWindow.compute(
            monthStartDay: 25,
            serverLocalDateOverride: (2026, 3, 10),
          );
          expect(day25Win.startDate, '2026-02-25');
          expect(day25Win.endDate, '2026-03-24');

          bool failDashboardOnce = false;
          int legacyOrderTotal = 2;

          final _PinnedTlsHarness harness = await _runRealAsync(
            tester,
            () => _startPinnedTlsHarness(
              initialPreferences: <String, Object?>{
                LegacyStorageKeys.v3BillingMonthStartDay: 31,
              },
              onRequest: (HttpRequest req, Map<String, Object?> body) async {
                final String p = req.uri.path;
                final Map<String, String> q = req.uri.queryParameters;

                if (p == '/fortune/include/dashboard') {
                  if (failDashboardOnce) {
                    _replyJson(req, code: 500, msg: '模拟总览单接口瞬时故障');
                    return;
                  }
                  _replyJson(
                    req,
                    data: <String, Object?>{
                      'period': <String, Object?>{
                        'income': '18500.00',
                        'expense': '6420.50',
                        'surplus': '12079.50',
                      },
                      'previous': <String, Object?>{
                        'income': '15000.00',
                        'expense': '6000.00',
                        'surplus': '9000.00',
                      },
                      'ringIncomeRate': '23.33',
                      'ringExpenseRate': '7.01',
                      'totalAssets': '258900.00',
                      'totalLiabilities': '42100.00',
                      'netAssets': '216800.00',
                      'avgDailyExpense': '229.30',
                      'maxSingleExpense': '1899.00',
                      'unconfirmedCount': 99,
                      'recentTrend': <Map<String, Object?>>[
                        <String, Object?>{'name': '02-13', 'value': '310.00'},
                        <String, Object?>{'name': '02-14', 'value': '680.00'},
                      ],
                    },
                  );
                  return;
                }

                if (p == '/fortune/bill/getPage') {
                  if (q['confirm'] == 'false' && q['pageSize'] == '1') {
                    _replyJson(
                      req,
                      data: const <String, Object?>{
                        'total': 7,
                        'rows': <Object?>[],
                      },
                    );
                    return;
                  }
                  _replyJson(
                    req,
                    data: <String, Object?>{
                      'total': 1,
                      'rows': <Map<String, Object?>>[
                        _billJson(
                          billId: 881,
                          title: '生鲜超市采购',
                          amount: '158.60',
                        ),
                      ],
                    },
                  );
                  return;
                }

                if (p == '/fortune/finance/order/v2/201/summary') {
                  _replyJson(
                    req,
                    data: const <String, Object?>{
                      'currencyCode': 'CNY',
                      'pendingEntryCount': 3,
                      'reviewRequiredCount': 2,
                      'orphanLegacyBillCount': 1,
                      'receivableAmount': '1200.00',
                      'payableAmount': '300.00',
                      'reimbursementAmount': '450.00',
                    },
                  );
                  return;
                }

                if (p == '/fortune/finance/order/v2/page') {
                  _replyJson(
                    req,
                    data: <String, Object?>{
                      'total': legacyOrderTotal,
                      'rows': <Map<String, Object?>>[
                        <String, Object?>{
                          'orderId': 1,
                          'reconciliationStatus': 'READY',
                          'pendingEntryCount': 2,
                        },
                        <String, Object?>{
                          'orderId': 2,
                          'reconciliationStatus': 'REVIEW_REQUIRED',
                          'pendingEntryCount': 9,
                        },
                      ],
                    },
                  );
                  return;
                }

                if (p == '/fortune/report/getExpenseCategory') {
                  _replyJson(
                    req,
                    data: const <Map<String, Object?>>[
                      <String, Object?>{
                        'name': '居家餐饮',
                        'value': '3852.30',
                        'percent': '60.00',
                      },
                      <String, Object?>{
                        'name': '通勤交通',
                        'value': '2568.20',
                        'percent': '40.00',
                      },
                    ],
                  );
                  return;
                }

                if (p == '/fortune/include/policy') {
                  _replyJson(
                    req,
                    data: const <String, Object?>{
                      'version': '1.8.2',
                      'rules': <String>['计入统计的已确认与待确认流水口径说明'],
                    },
                  );
                  return;
                }

                _replyJson(req, data: const <Object?>[]);
              },
            ),
          );
          addTearDown(() => _runRealVoid(tester, harness.dispose));

          ServerNodeBaselineInfo nodeBaseline =
              const ServerNodeBaselineInfo.modernFreeze();

          final DashboardCubit cubit = DashboardCubit(
            apiService: DashboardApiService(
              apiClientProvider: () => harness.apiClient,
            ),
            activeScopeCubit: harness.activeScopeCubit,
            preferencesStore: DashboardPreferencesStore(
              preferencesDriver: harness.preferencesDriver,
            ),
            coordinationCubit: harness.coordinationCubit,
            modalHostCubit: harness.modalHostCubit,
            nodeBaselineProvider: () => nodeBaseline,
            serverLocalDateOverrideProvider: () => (2026, 2, 15),
            autoLoadOnInit: false,
          );
          addTearDown(cubit.close);

          await _runRealVoid(tester, cubit.initializeAndRefresh);

          await tester.pumpWidget(
            _wrapTestStage(
              harness: harness,
              child: DashboardScreen(cubit: cubit),
            ),
          );
          await tester.pumpAndSettle();

          final _RecordedHttpCall dashCall = harness.recordedCalls.firstWhere(
            (_RecordedHttpCall c) => c.path == '/fortune/include/dashboard',
          );
          expect(dashCall.queryParameters['periodType'], '3');
          expect(dashCall.queryParameters['startDate'], '2026-01-31');
          expect(dashCall.queryParameters['endDate'], '2026-02-27');

          expect(
            tester
                .widget<Text>(
                  find.byKey(
                    const ValueKey<String>(
                      'dashboard_left_normal_unconfirmed_count',
                    ),
                  ),
                )
                .data,
            '7',
          );
          expect(
            tester
                .widget<Text>(
                  find.byKey(
                    const ValueKey<String>(
                      'dashboard_right_order_pending_count',
                    ),
                  ),
                )
                .data,
            '3',
          );
          expect(cubit.state.mutuallyExclusivePendingTotal, 10);
          expect(find.text('待确认账单'), findsOneWidget);
          expect(
            find.byKey(
              const ValueKey<String>(
                'dashboard_reconciliation_orphan_warning_badge',
              ),
            ),
            findsOneWidget,
          );

          await tester.tap(
            find.byKey(
              const ValueKey<String>(
                'dashboard_left_normal_unconfirmed_capsule',
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            harness.coordinationCubit.state.pendingNavigationIntent?.presetFilter
                .confirm,
            isFalse,
          );

          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('dashboard_open_include_policy_btn'),
            ),
          );
          expect(
            harness.modalHostCubit.state.activeRequest?.kind,
            BusinessModalKind.includePolicy,
          );
          harness.modalHostCubit.closeModal();
          await tester.pumpAndSettle();

          nodeBaseline = const ServerNodeBaselineInfo.legacyDb214a9();
          legacyOrderTotal = 2;
          await _runRealVoid(tester, cubit.refreshAllParallel);
          await tester.pumpAndSettle();

          expect(
            tester
                .widget<Text>(
                  find.byKey(
                    const ValueKey<String>(
                      'dashboard_right_order_pending_count',
                    ),
                  ),
                )
                .data,
            '2',
          );
          expect(cubit.state.mutuallyExclusivePendingTotal, 9);

          legacyOrderTotal = 135;
          await _runRealVoid(tester, cubit.refreshAllParallel);
          await tester.pumpAndSettle();

          expect(
            find.byKey(
              const ValueKey<String>('dashboard_right_order_pending_label'),
            ),
            findsOneWidget,
          );
          expect(
            cubit.state.supportsMutuallyExclusiveDeduplicatedTotal,
            isFalse,
          );

          nodeBaseline = const ServerNodeBaselineInfo.modernFreeze();
          failDashboardOnce = true;
          await _runRealVoid(tester, cubit.refreshAllParallel);
          await tester.pumpAndSettle();

          expect(
            find.byKey(
              const ValueKey<String>('dashboard_card_error_netWorth'),
            ),
            findsOneWidget,
          );
          expect(
            find.byKey(
              const ValueKey<String>(
                'dashboard_left_normal_unconfirmed_capsule',
              ),
            ),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('dashboard_card_recentBills')),
            findsOneWidget,
          );

          failDashboardOnce = false;
          await _runRealVoid(tester, cubit.retryOverviewSlice);
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('dashboard_card_netWorth')),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'DashboardCardCatalog 7 卡双通道布局持久化（默认隐藏 quickAdd、按钮上下移/显隐/拖拽排序、fortune.preferences.dashboard.layout 跨会话重装恢复）',
        (WidgetTester tester) async {
          final _PinnedTlsHarness harness = await _runRealAsync(
            tester,
            () => _startPinnedTlsHarness(
              onRequest: (HttpRequest req, Map<String, Object?> body) async {
                _replyJson(
                  req,
                  data: const <String, Object?>{'rows': <Object?>[], 'total': 0},
                );
              },
            ),
          );
          addTearDown(() => _runRealVoid(tester, harness.dispose));

          final DashboardPreferencesStore prefStore = DashboardPreferencesStore(
            preferencesDriver: harness.preferencesDriver,
          );
          final DashboardCubit cubit1 = DashboardCubit(
            apiService: DashboardApiService(
              apiClientProvider: () => harness.apiClient,
            ),
            activeScopeCubit: harness.activeScopeCubit,
            preferencesStore: prefStore,
            autoLoadOnInit: false,
          );
          addTearDown(cubit1.close);

          await _runRealVoid(tester, cubit1.initializeAndRefresh);

          await tester.pumpWidget(
            _wrapTestStage(
              harness: harness,
              child: DashboardScreen(cubit: cubit1),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            cubit1.state.layoutConfig.visibleCards,
            <DashboardCardId>[
              DashboardCardId.netWorth,
              DashboardCardId.monthExpense,
              DashboardCardId.monthIncome,
              DashboardCardId.trend,
              DashboardCardId.recentBills,
              DashboardCardId.categoryTop,
            ],
          );
          expect(
            cubit1.state.layoutConfig.hidden,
            <DashboardCardId>{DashboardCardId.quickAdd},
          );
          expect(
            find.byKey(const ValueKey<String>('dashboard_card_quickAdd')),
            findsNothing,
          );

          await tester.tap(
            find.byKey(
              const ValueKey<String>('dashboard_toggle_layout_edit_btn'),
            ),
          );
          await tester.pumpAndSettle();

          final Finder restoreQuickAdd = find.byKey(
            const ValueKey<String>('dashboard_card_restore_quickAdd'),
          );
          await tester.ensureVisible(restoreQuickAdd);
          await tester.pumpAndSettle();
          await tester.tap(restoreQuickAdd);
          await tester.pump();
          await tester.pumpAndSettle();

          final Finder hideTrend = find.byKey(
            const ValueKey<String>('dashboard_card_hide_trend'),
          );
          await tester.ensureVisible(hideTrend);
          await tester.pumpAndSettle();
          await tester.tap(hideTrend);
          await tester.pumpAndSettle();

          final Finder moveIncomeUp = find.byKey(
            const ValueKey<String>('dashboard_card_move_up_monthIncome'),
          );
          await tester.ensureVisible(moveIncomeUp);
          await tester.pumpAndSettle();
          await tester.tap(moveIncomeUp);
          await tester.pumpAndSettle();

          await cubit1.reorderVisibleCardByDrag(0, 2);
          await tester.pumpAndSettle();

          final List<DashboardCardId> expectedVisible = <DashboardCardId>[
            DashboardCardId.monthIncome,
            DashboardCardId.monthExpense,
            DashboardCardId.netWorth,
            DashboardCardId.recentBills,
            DashboardCardId.categoryTop,
            DashboardCardId.quickAdd,
          ];
          expect(cubit1.state.layoutConfig.visibleCards, expectedVisible);
          expect(
            cubit1.state.layoutConfig.hidden,
            <DashboardCardId>{DashboardCardId.trend},
          );

          final String? persistedRaw = await harness.preferencesDriver
              .readString('fortune.preferences.dashboard.layout');
          expect(persistedRaw, isNotNull);
          final Map<String, Object?> persistedJson =
              jsonDecode(persistedRaw!) as Map<String, Object?>;
          expect(persistedJson['hidden'], <Object?>['trend']);

          final DashboardCubit cubit2 = DashboardCubit(
            apiService: DashboardApiService(
              apiClientProvider: () => harness.apiClient,
            ),
            activeScopeCubit: harness.activeScopeCubit,
            preferencesStore: prefStore,
            autoLoadOnInit: false,
          );
          addTearDown(cubit2.close);
          await _runRealVoid(tester, cubit2.initializeAndRefresh);

          expect(cubit2.state.layoutConfig.visibleCards, expectedVisible);
          expect(
            cubit2.state.layoutConfig.hidden,
            <DashboardCardId>{DashboardCardId.trend},
          );
        },
      );

      testWidgets(
        '解耦脉冲骨架屏（disableAnimations 停用脉冲且状态文案置于脉冲层外 opacity==1.0）+ hideAmounts 全介质零泄漏（••% + 等宽柱）+ 360x780@3.0x 极限字阶零溢出',
        (WidgetTester tester) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: buildFortuneThemeData(brightness: Brightness.light),
              home: const MediaQuery(
                data: MediaQueryData(disableAnimations: true),
                child: Scaffold(
                  body: HigDecoupledPulseSkeleton(
                    statusLabel: '正在并行同步总览净资产与待办快照...',
                  ),
                ),
              ),
            ),
          );
          await tester.pump();

          final Finder statusTextFinder = find.byKey(
            const ValueKey<String>('hig_decoupled_skeleton_readable_label'),
          );
          final Finder pulseBarsWrapperFinder = find.byKey(
            const ValueKey<String>('hig_decoupled_skeleton_decorative_bars'),
          );
          expect(statusTextFinder, findsOneWidget);
          expect(pulseBarsWrapperFinder, findsOneWidget);
          // 证明可读加载文案置于脉冲 ExcludeSemantics/FadeTransition 层外部，恒保 opacity 1.0
          expect(
            find.descendant(
              of: pulseBarsWrapperFinder,
              matching: statusTextFinder,
            ),
            findsNothing,
          );
          final HigDecoupledPulseSkeletonState skelState =
              tester.state<HigDecoupledPulseSkeletonState>(
            find.byType(HigDecoupledPulseSkeleton),
          );
          expect(skelState.isAnimatingPulse, isFalse);
          final FadeTransition pulseFade = tester.widget<FadeTransition>(
            find.descendant(
              of: pulseBarsWrapperFinder,
              matching: find.byType(FadeTransition),
            ),
          );
          expect(pulseFade.opacity.value, 1.0);

          await tester.binding.setSurfaceSize(const Size(360.0, 780.0));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          final SemanticsHandle semanticsHandle = tester.ensureSemantics();

          final _PinnedTlsHarness harness = await _runRealAsync(
            tester,
            () => _startPinnedTlsHarness(
              onRequest: (HttpRequest req, Map<String, Object?> body) async {
                final String p = req.uri.path;
                if (p == '/fortune/include/dashboard') {
                  _replyJson(
                    req,
                    data: <String, Object?>{
                      'period': <String, Object?>{
                        'income': '91823.45',
                        'expense': '47612.88',
                        'surplus': '44210.57',
                      },
                      'ringIncomeRate': '34.56',
                      'ringExpenseRate': '-18.92',
                      'totalAssets': '864219.33',
                      'totalLiabilities': '125439.11',
                      'netAssets': '738780.22',
                      'avgDailyExpense': '1587.09',
                      'maxSingleExpense': '6899.00',
                      'recentTrend': <Map<String, Object?>>[
                        <String, Object?>{'name': 'D1', 'value': '1234.56'},
                        <String, Object?>{'name': 'D2', 'value': '7890.12'},
                      ],
                    },
                  );
                  return;
                }
                if (p == '/fortune/report/getExpenseCategory') {
                  _replyJson(
                    req,
                    data: const <Map<String, Object?>>[
                      <String, Object?>{
                        'name': '餐饮',
                        'value': '29451.77',
                        'percent': '73.41',
                      },
                      <String, Object?>{
                        'name': '住房',
                        'value': '18161.11',
                        'percent': '26.59',
                      },
                    ],
                  );
                  return;
                }
                if (p == '/fortune/finance/order/v2/201/summary') {
                  _replyJson(
                    req,
                    data: const <String, Object?>{
                      'currencyCode': 'CNY',
                      'pendingEntryCount': 3,
                      'reviewRequiredCount': 0,
                      'orphanLegacyBillCount': 0,
                    },
                  );
                  return;
                }
                if (p == '/fortune/bill/getPage') {
                  _replyJson(
                    req,
                    data: <String, Object?>{
                      'total': 1,
                      'bookRevision': 55,
                      'paginationMode': 'KEYSET',
                      'rows': <Map<String, Object?>>[
                        _billJson(
                          billId: 6601,
                          title: '跨币种大额设备采购',
                          tradeTime: '2026-12-24 14:20:00',
                          amount: '2345.67',
                          currencyCode: 'USD',
                          convertedAmount: '16988.44',
                          toCurrencyCode: 'CNY',
                          bookConvertedAmount: '16988.44',
                          extras: <Map<String, Object?>>[
                            <String, Object?>{
                              'extraId': 1,
                              'billId': 6601,
                              'extraType': 1,
                              'amount': '49.95',
                              'accountSide': 1,
                            },
                          ],
                        ),
                      ],
                    },
                  );
                  return;
                }
                _replyJson(req, data: const <Object?>[]);
              },
            ),
          );
          addTearDown(() => _runRealVoid(tester, harness.dispose));

          harness.amountMaskCubit.setHideAmounts(true);

          final DashboardCubit dashCubit = DashboardCubit(
            apiService: DashboardApiService(
              apiClientProvider: () => harness.apiClient,
            ),
            activeScopeCubit: harness.activeScopeCubit,
            preferencesStore: DashboardPreferencesStore(
              preferencesDriver: harness.preferencesDriver,
            ),
            autoLoadOnInit: false,
          );
          addTearDown(dashCubit.close);
          await _runRealVoid(tester, dashCubit.initializeAndRefresh);

          await tester.pumpWidget(
            _wrapTestStage(
              harness: harness,
              textScale: 3.0,
              child: DashboardScreen(cubit: dashCubit),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          const List<String> forbiddenSecrets = <String>[
            '91823',
            '91,823',
            '47612',
            '47,612',
            '44210',
            '44,210',
            '34.56',
            '18.92',
            '864219',
            '864,219',
            '125439',
            '125,439',
            '738780',
            '738,780',
            '1587.09',
            '1,587.09',
            '6899',
            '6,899',
            '1234.56',
            '7890.12',
            '29451',
            '18161',
            '73.41',
            '26.59',
            '2345.67',
            '2,345.67',
            '16988',
            '16,988',
            '49.95',
          ];

          for (final String visible in _collectAllVisibleTexts(tester)) {
            for (final String secret in forbiddenSecrets) {
              expect(
                visible.contains(secret),
                isFalse,
                reason: '总览 3.0x + hideAmounts 检出敏感数值泄漏: "$secret" in "$visible"',
              );
            }
          }
          for (final String sem in _collectAllSemanticsLabels(tester)) {
            for (final String secret in forbiddenSecrets) {
              expect(
                sem.contains(secret),
                isFalse,
                reason: '总览 Semantics 检出敏感数值泄漏: "$secret" in "$sem"',
              );
            }
          }
          expect(find.textContaining('••%'), findsWidgets);
          final Iterable<FractionallySizedBox> bars =
              tester.widgetList<FractionallySizedBox>(
            find.byType(FractionallySizedBox),
          );
          expect(bars, isNotEmpty);
          for (final FractionallySizedBox bar in bars) {
            expect(bar.widthFactor, closeTo(0.5, 1e-6));
          }

          final BillsStreamCubit billsCubit = BillsStreamCubit(
            apiService: BillsApiService(
              apiClientProvider: () => harness.apiClient,
            ),
            activeScopeCubit: harness.activeScopeCubit,
            autoLoadOnInit: false,
          );
          addTearDown(billsCubit.close);
          await _runRealVoid(tester, billsCubit.initializeForCurrentBook);
          billsCubit.toggleFilterPanelExpanded();

          await tester.pumpWidget(
            _wrapTestStage(
              harness: harness,
              textScale: 3.0,
              child: BillsStreamScreen(cubit: billsCubit),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          for (final String visible in _collectAllVisibleTexts(tester)) {
            for (final String secret in forbiddenSecrets) {
              expect(
                visible.contains(secret),
                isFalse,
                reason: '主流水 3.0x + hideAmounts 检出敏感数值泄漏: "$secret" in "$visible"',
              );
            }
          }
          for (final String sem in _collectAllSemanticsLabels(tester)) {
            for (final String secret in forbiddenSecrets) {
              expect(
                sem.contains(secret),
                isFalse,
                reason: '主流水 Semantics 检出敏感数值泄漏: "$secret" in "$sem"',
              );
            }
          }
          semanticsHandle.dispose();
        },
      );
    },
  );
}

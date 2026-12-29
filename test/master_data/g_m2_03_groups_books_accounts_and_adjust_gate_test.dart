import 'dart:convert';
import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/modals/business_modal_dispatcher.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/groups_books/groups_books.dart';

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

String _buildTestJwt({
  required int userId,
  int expEpochSeconds = 1950000000,
  String tag = 'm2p2',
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
}

class _PinnedTlsHarness {
  _PinnedTlsHarness({
    required this.server,
    required this.origin,
    required this.apiClient,
    required this.activeScopeCubit,
    required this.amountMaskCubit,
    required this.modalHostCubit,
    required this.preferencesDriver,
    required this.recordedCalls,
  });

  final HttpServer server;
  final ServerOriginKey origin;
  final FortuneApiClient apiClient;
  final ActiveScopeCubit activeScopeCubit;
  final AmountMaskCubit amountMaskCubit;
  final BusinessModalHostCubit modalHostCubit;
  final InMemoryLegacyPreferencesDriver preferencesDriver;
  final List<_RecordedHttpCall> recordedCalls;

  Future<void> dispose() async {
    apiClient.close(force: true);
    await server.close(force: true);
    await modalHostCubit.close();
    await amountMaskCubit.close();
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
      HttpDate.format(DateTime.utc(2026, 12, 24, 15, 30)),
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

  final ActiveScopeCubit activeScopeCubit = ActiveScopeCubit()
    ..establishAuthenticatedSession(
      serverId: origin.originId,
      userId: userId,
      username: username,
      roleKey: roleKey,
      permissions: permissions,
      groupId: initialGroupId,
      groupRole: initialGroupRole,
      bookId: initialBookId,
      baseCurrency: baseCurrency,
    );

  final FortuneApiClient apiClient = FortuneApiClient(
    origin: origin,
    tlsClientFactory: tlsFactory,
    activeSessionVault: sessionVault,
    outboxStore: outboxStore,
    clockTracker: clockTracker,
    scopeReader: activeScopeCubit,
  );

  return _PinnedTlsHarness(
    server: server,
    origin: origin,
    apiClient: apiClient,
    activeScopeCubit: activeScopeCubit,
    amountMaskCubit: AmountMaskCubit(),
    modalHostCubit: BusinessModalHostCubit(),
    preferencesDriver: InMemoryLegacyPreferencesDriver(),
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

Widget _wrapMasterDataTestStage({
  required ActiveScopeCubit activeScopeCubit,
  required AmountMaskCubit amountMaskCubit,
  required BusinessModalHostCubit modalHostCubit,
  required Widget child,
  GroupsBooksCubit? groupsBooksCubit,
  AccountsCubit? accountsCubit,
  HigTypographyScale scale = HigTypographyScale.standard1x,
}) {
  return MultiBlocProvider(
    providers: <BlocProvider<dynamic>>[
      BlocProvider<ActiveScopeCubit>.value(value: activeScopeCubit),
      BlocProvider<AmountMaskCubit>.value(value: amountMaskCubit),
      BlocProvider<BusinessModalHostCubit>.value(value: modalHostCubit),
      if (groupsBooksCubit != null)
        BlocProvider<GroupsBooksCubit>.value(value: groupsBooksCubit),
      if (accountsCubit != null)
        BlocProvider<AccountsCubit>.value(value: accountsCubit),
    ],
    child: MaterialApp(
      theme: buildFortuneThemeData(
        brightness: Brightness.light,
      ),
      builder: (BuildContext context, Widget? navigatorChild) {
        final MediaQueryData mq = MediaQuery.of(context).copyWith(
          textScaler: scale,
        );
        return MediaQuery(
          data: mq,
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

void _collectAllSemanticsStrings(SemanticsNode? node, List<String> sink) {
  if (node == null) {
    return;
  }
  final SemanticsData data = node.getSemanticsData();
  if (data.label.isNotEmpty) {
    sink.add(data.label);
  }
  if (data.value.isNotEmpty) {
    sink.add(data.value);
  }
  if (data.hint.isNotEmpty) {
    sink.add(data.hint);
  }
  node.visitChildren((SemanticsNode child) {
    _collectAllSemanticsStrings(child, sink);
    return true;
  });
}

void main() {
  setUp(() {
    HttpOverrides.global = null;
  });

  group(
    'G-M2-03 (Suite 1) 分组锁币种、SelectOptionsVo.label 币种映射、21006 跨成员拦截与 #7 成员移除弹窗门禁',
    () {
      testWidgets(
        'VISITOR=3 仍可通过 #4 group_create 新建分组（defaultCurrency 取 label 字符串而非数字 value）并自动切入新组成为 OWNER；#5 group_modify 只读锁死 defaultCurrency 并原样回传',
        (WidgetTester tester) async {
          bool createdNewGroup = false;
          final _PinnedTlsHarness harness = await _runRealAsync(
            tester,
            () => _startPinnedTlsHarness(
              initialGroupId: 10,
              initialGroupRole: GroupRole.visitor,
              initialBookId: 1001,
              onRequest: (HttpRequest req, Map<String, Object?> body) async {
                final String p = req.uri.path;
                if (p == '/fortune/group/getEnableList' ||
                    p == '/fortune/group/getPage') {
                  final List<Map<String, Object?>> rows =
                      <Map<String, Object?>>[
                    <String, Object?>{
                      'groupId': 10,
                      'groupName': '受邀只读组',
                      'defaultCurrency': 'CNY',
                      // FortuneGroupVo.roleType 服务端为 String ("3")
                      'roleType': '3',
                      'enable': true,
                      'defaultBookId': 1001,
                      'defaultBookName': '共享账本',
                    },
                    if (createdNewGroup)
                      <String, Object?>{
                        'groupId': 25,
                        'groupName': '自建美元资产组',
                        'defaultCurrency': 'USD',
                        'roleType': '1',
                        'enable': true,
                        'defaultBookId': 2501,
                        'defaultBookName': '美元默认账本',
                      },
                  ];
                  _replyJson(
                    req,
                    data: p.endsWith('/getPage')
                        ? <String, Object?>{'rows': rows, 'total': rows.length}
                        : rows,
                  );
                  return;
                }
                if (p == '/fortune/group/getDefaultGroupId') {
                  _replyJson(req, data: 10);
                  return;
                }
                if (p == '/fortune/group/getCurrencyTemplate') {
                  // SelectOptionsVo: value 为数字 ID (33/1)，label 为字母币种代码 ("USD"/"CNY")
                  _replyJson(
                    req,
                    data: <Map<String, Object?>>[
                      <String, Object?>{'value': 33, 'label': 'USD'},
                      <String, Object?>{'value': 1, 'label': 'CNY'},
                    ],
                  );
                  return;
                }
                if (p == '/fortune/group/getBookTemplate') {
                  _replyJson(
                    req,
                    data: <Map<String, Object?>>[
                      <String, Object?>{'value': 7, 'label': '标准双币模板'},
                    ],
                  );
                  return;
                }
                if (p == '/fortune/group/7/getBookTemplateRemarkById') {
                  _replyJson(req, data: '内置三级收支分类与基础账户');
                  return;
                }
                if (p == '/fortune/group/add' && req.method == 'POST') {
                  createdNewGroup = true;
                  _replyJson(req, data: 25);
                  return;
                }
                if (p == '/fortune/group/modify' && req.method == 'PUT') {
                  _replyJson(req);
                  return;
                }
                if (p == '/fortune/book/base/getPage') {
                  final int gid =
                      int.tryParse(req.uri.queryParameters['groupId'] ?? '') ??
                          10;
                  final bool isRec =
                      req.uri.queryParameters['recycleBin'] == 'true';
                  final List<Map<String, Object?>> bookRows = isRec
                      ? const <Map<String, Object?>>[]
                      : <Map<String, Object?>>[
                          <String, Object?>{
                            'bookId': gid == 25 ? 2501 : 1001,
                            'groupId': gid,
                            'bookName': gid == 25 ? '美元默认账本' : '共享账本',
                            'defaultCurrency': gid == 25 ? 'USD' : 'CNY',
                            'enable': true,
                            'recycleBin': false,
                          },
                        ];
                  _replyJson(
                    req,
                    data: <String, Object?>{
                      'rows': bookRows,
                      'total': bookRows.length,
                    },
                  );
                  return;
                }
                if (p.endsWith('/getEnableList') &&
                    p.startsWith('/fortune/book/base/')) {
                  _replyJson(req, data: const <Object?>[]);
                  return;
                }
                if (p.endsWith('/getGroupUser')) {
                  _replyJson(req, data: const <Object?>[]);
                  return;
                }
                if (p == '/fortune/group/getRoleTypes') {
                  _replyJson(
                    req,
                    data: <Map<String, Object?>>[
                      <String, Object?>{'value': 1, 'label': '管理员'},
                      <String, Object?>{'value': 2, 'label': '协作者'},
                      <String, Object?>{'value': 3, 'label': '访客'},
                    ],
                  );
                  return;
                }
                _replyJson(req, data: const <Object?>[]);
              },
            ),
          );

          final GroupsBooksApiService apiService = GroupsBooksApiService(
            apiClientProvider: () => harness.apiClient,
          );
          final GroupsBooksCubit cubit = GroupsBooksCubit(
            apiService: apiService,
            activeScopeCubit: harness.activeScopeCubit,
            preferencesDriver: harness.preferencesDriver,
            modalHostCubit: harness.modalHostCubit,
          );

          await _runRealAsync(tester, () async {
            await cubit.initialize();
            return true;
          });
          await _runRealAsync(tester, () async {
            await cubit.selectTab(GroupsBooksManageTab.groups);
            return true;
          });

          await tester.pumpWidget(
            _wrapMasterDataTestStage(
              activeScopeCubit: harness.activeScopeCubit,
              amountMaskCubit: harness.amountMaskCubit,
              modalHostCubit: harness.modalHostCubit,
              groupsBooksCubit: cubit,
              child: GroupsBooksGovernanceView(
                cubit: cubit,
                autoInitializeOnMount: false,
              ),
            ),
          );
          await tester.pump();

          // VISITOR=3 在组 10 的编辑与管理抽屉内设默认按钮必须为禁用态，但「新建分组」可用！
          final HigButton visitorEditBtn = tester.widget<HigButton>(
            find.byKey(const ValueKey<String>('group_edit_btn_10')),
          );
          expect(visitorEditBtn.onPressed, isNull);
          await tester.tap(
            find.byKey(const ValueKey<String>('group_manage_sheet_btn_10')),
          );
          await tester.pumpAndSettle();
          final HigButton visitorSetDefaultBtn = tester.widget<HigButton>(
            find.byKey(const ValueKey<String>('group_set_default_btn_10')),
          );
          expect(visitorSetDefaultBtn.onPressed, isNull);
          Navigator.of(
            tester.element(
              find.byKey(const ValueKey<String>('group_actions_sheet_10')),
            ),
          ).pop();
          await tester.pumpAndSettle();

          // 点击「新建分组」唤起 #4 group_create（在 runAsync 内推进挂载帧以完成真实 TLS Socket 拉取模板与备注）
          await _runRealAsync(tester, () async {
            await tester.tap(
              find.byKey(const ValueKey<String>('groups_open_create_modal_btn')),
            );
            await tester.pump();
            await Future<void>.delayed(const Duration(milliseconds: 120));
            return true;
          });
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey<String>('modal_group_create_root')),
            findsOneWidget,
          );
          expect(
            find.byKey(
              const ValueKey<String>('group_create_template_remark_box'),
            ),
            findsOneWidget,
          );

          // 选择 USD (value=33, label="USD") 并填入分组名
          await tester.tap(
            find.byKey(const ValueKey<String>('group_create_currency_picker_row')),
          );
          await tester.pumpAndSettle();
          await tester.tap(
            find.byKey(const ValueKey<String>('currency_picker_option_USD')),
          );
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const ValueKey<String>('group_create_name_field')),
            '自建美元资产组',
          );
          await tester.pump();

          final int scopeRevBefore =
              harness.activeScopeCubit.currentScopeSnapshot.scopeRevision;

          await _runRealAsync(tester, () async {
            await tester.tap(
              find.byKey(const ValueKey<String>('group_create_submit_btn')),
            );
            for (int i = 0; i < 25; i++) {
              await Future<void>.delayed(const Duration(milliseconds: 40));
              if (harness.activeScopeCubit.currentScopeSnapshot.groupId == 25) {
                break;
              }
            }
            return true;
          });
          await tester.pumpAndSettle();

          final _RecordedHttpCall addCall = harness.recordedCalls.firstWhere(
            (_RecordedHttpCall c) => c.path == '/fortune/group/add',
          );
          // 核心红线：defaultCurrency 必须为字符串 "USD"，严禁传数字 33；bookTemplate 为整型 7！
          expect(addCall.body['defaultCurrency'], equals('USD'));
          expect(addCall.body['bookTemplate'], equals(7));
          expect(addCall.body['groupName'], equals('自建美元资产组'));

          // 新建成功后自动切入新组 #25 成为 OWNER，且 scopeRevision 单调递增！
          expect(
            harness.activeScopeCubit.currentScopeSnapshot.groupId,
            equals(25),
          );
          expect(
            harness.activeScopeCubit.state.groupRole,
            equals(GroupRole.owner),
          );
          expect(
            harness.activeScopeCubit.currentScopeSnapshot.scopeRevision,
            greaterThan(scopeRevBefore),
          );

          // 打开 #5 group_modify 编辑新组 #25：断言无币种选择器，defaultCurrency 只读锁死且保存时原样回传 "USD"
          await tester.tap(
            find.byKey(const ValueKey<String>('group_edit_btn_25')),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey<String>('modal_group_modify_root')),
            findsOneWidget,
          );
          expect(
            find.byKey(
              const ValueKey<String>('group_modify_locked_currency_box'),
            ),
            findsOneWidget,
          );
          expect(find.textContaining('默认币种（只读锁定）：USD'), findsOneWidget);
          expect(
            find.byKey(const ValueKey<String>('group_create_currency_wrap')),
            findsNothing,
          );

          await tester.enterText(
            find.byKey(const ValueKey<String>('group_modify_name_field')),
            '自建美元资产组Pro',
          );
          await tester.pump();

          await _runRealAsync(tester, () async {
            await tester.tap(
              find.byKey(const ValueKey<String>('group_modify_submit_btn')),
            );
            await Future<void>.delayed(const Duration(milliseconds: 100));
            return true;
          });
          await tester.pumpAndSettle();

          final _RecordedHttpCall modifyCall = harness.recordedCalls.firstWhere(
            (_RecordedHttpCall c) => c.path == '/fortune/group/modify',
          );
          expect(modifyCall.body['groupId'], equals(25));
          expect(modifyCall.body['groupName'], equals('自建美元资产组Pro'));
          expect(modifyCall.body['defaultCurrency'], equals('USD'));

          await _runRealAsync(tester, () async {
            await cubit.close();
            await harness.dispose();
            return true;
          });
          await tester.pump(const Duration(milliseconds: 20));
        },
      );

      testWidgets(
        '停用/删除分组 21006 跨成员默认组占用拦截（保留原组并显示提示）+ View 2.2 整数 roleType 兼容、禁移本人与 #7 member_remove_fallback 统一确认',
        (WidgetTester tester) async {
          final _PinnedTlsHarness harness = await _runRealAsync(
            tester,
            () => _startPinnedTlsHarness(
              initialGroupId: 50,
              onRequest: (HttpRequest req, Map<String, Object?> body) async {
                final String p = req.uri.path;
                if (p == '/fortune/group/getEnableList' ||
                    p == '/fortune/group/getPage') {
                  final List<Map<String, Object?>> rows =
                      <Map<String, Object?>>[
                    <String, Object?>{
                      'groupId': 50,
                      'groupName': '联合经营组',
                      'defaultCurrency': 'CNY',
                      'roleType': '1',
                      'enable': true,
                      'defaultBookId': 501,
                    },
                    <String, Object?>{
                      'groupId': 60,
                      'groupName': '个人默认组',
                      'defaultCurrency': 'CNY',
                      'roleType': '1',
                      'enable': true,
                    },
                  ];
                  _replyJson(
                    req,
                    data: p.endsWith('/getPage')
                        ? <String, Object?>{'rows': rows, 'total': 2}
                        : rows,
                  );
                  return;
                }
                if (p == '/fortune/group/getDefaultGroupId') {
                  _replyJson(req, data: 60);
                  return;
                }
                if (p == '/fortune/group/50/disable' ||
                    p == '/fortune/group/50/remove') {
                  // 模拟服务端 checkDefault(groupId) 抛出 21006
                  _replyJson(
                    req,
                    code: FortuneBizCodes.groupCannotDisableDefaultGroup,
                    msg: '分组被 alice 设置为默认分组，不能停用',
                  );
                  return;
                }
                if (p == '/fortune/group/50/getGroupUser') {
                  // FortuneUserGroupRelationVo.roleType 为 Integer (1/2/3) 且无 defaultGroup 字段！
                  _replyJson(
                    req,
                    data: <Map<String, Object?>>[
                      <String, Object?>{
                        'userGroupRelationId': 901,
                        'groupId': 50,
                        'userId': 10,
                        'username': 'captain',
                        'nickname': '组长本人',
                        'roleType': 1,
                      },
                      <String, Object?>{
                        'userGroupRelationId': 902,
                        'groupId': 50,
                        'userId': 88,
                        'username': 'alice',
                        'nickname': '协作者Alice',
                        'roleType': 2,
                      },
                    ],
                  );
                  return;
                }
                if (p == '/fortune/group/902/removeGroupUser' &&
                    req.method == 'DELETE') {
                  _replyJson(req);
                  return;
                }
                _replyJson(req, data: const <Object?>[]);
              },
            ),
          );

          final GroupsBooksApiService apiService = GroupsBooksApiService(
            apiClientProvider: () => harness.apiClient,
          );
          final GroupsBooksCubit cubit = GroupsBooksCubit(
            apiService: apiService,
            activeScopeCubit: harness.activeScopeCubit,
            preferencesDriver: harness.preferencesDriver,
            modalHostCubit: harness.modalHostCubit,
          );

          await _runRealAsync(tester, () async {
            await cubit.initialize();
            await cubit.selectAndActivateGroup(50);
            await cubit.selectTab(GroupsBooksManageTab.groups);
            return true;
          });

          await tester.pumpWidget(
            _wrapMasterDataTestStage(
              activeScopeCubit: harness.activeScopeCubit,
              amountMaskCubit: harness.amountMaskCubit,
              modalHostCubit: harness.modalHostCubit,
              groupsBooksCubit: cubit,
              child: GroupsBooksGovernanceView(
                cubit: cubit,
                autoInitializeOnMount: false,
              ),
            ),
          );
          await tester.pump();

          // 1. 个人默认组 #60 的停用和删除按钮在管理抽屉内前置锁止（0 请求发出）
          await tester.tap(
            find.byKey(const ValueKey<String>('group_manage_sheet_btn_60')),
          );
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<HigButton>(
                  find.byKey(const ValueKey<String>('group_delete_btn_60')),
                )
                .onPressed,
            isNull,
          );
          Navigator.of(
            tester.element(
              find.byKey(const ValueKey<String>('group_actions_sheet_60')),
            ),
          ).pop();
          await tester.pumpAndSettle();

          // 2. 对非本人默认组 #50 打开管理抽屉并触发停用 -> 服务端返 21006 -> 原组保留且展示跨成员默认组提示横幅
          await tester.tap(
            find.byKey(const ValueKey<String>('group_manage_sheet_btn_50')),
          );
          await tester.pumpAndSettle();
          await _runRealAsync(tester, () async {
            await tester.tap(
              find.byKey(const ValueKey<String>('group_toggle_enable_btn_50')),
            );
            await Future<void>.delayed(const Duration(milliseconds: 80));
            return true;
          });
          await tester.pumpAndSettle();

          expect(
            cubit.state.groups.any((FortuneGroupDetailVo g) => g.groupId == 50),
            isTrue,
          );
          expect(
            find.byKey(
              const ValueKey<String>(
                'groups_21006_cross_member_warning_banner',
              ),
            ),
            findsOneWidget,
          );
          expect(find.textContaining('默认分组'), findsOneWidget);

          // 3. 切换至 View 2.2 成员协作页签
          await _runRealAsync(tester, () async {
            await cubit.selectTab(GroupsBooksManageTab.members);
            return true;
          });
          await tester.pumpAndSettle();

          // 验证 Integer roleType (1 / 2) 无损解码为 GroupRole.owner / actor
          expect(cubit.state.members.length, equals(2));
          expect(cubit.state.members[0].roleType, equals(GroupRole.owner));
          expect(cubit.state.members[1].roleType, equals(GroupRole.actor));

          // 本人行 (#901) 右侧仅显示弱化静态「本人」文案，不渲染移除按钮
          expect(
            find.byKey(const ValueKey<String>('member_remove_btn_901')),
            findsNothing,
          );
          expect(
            find.byKey(const ValueKey<String>('member_self_label_901')),
            findsOneWidget,
          );

          // 点击非本人成员 (#902, userId=88) 移除 -> 统一弹出 #7 member_remove_fallback 确认窗
          await tester.ensureVisible(
            find.byKey(const ValueKey<String>('member_remove_btn_902')),
          );
          await tester.pumpAndSettle();
          await tester.tap(
            find.byKey(const ValueKey<String>('member_remove_btn_902')),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(
              const ValueKey<String>('modal_member_remove_fallback_root'),
            ),
            findsOneWidget,
          );
          expect(
            find.textContaining('确认将成员「'),
            findsOneWidget,
          );

          await _runRealAsync(tester, () async {
            await tester.tap(
              find.byKey(const ValueKey<String>('member_remove_confirm_btn')),
            );
            await Future<void>.delayed(const Duration(milliseconds: 80));
            return true;
          });
          await tester.pumpAndSettle();

          // 断言 DELETE 路径参数精确使用关系主键 userGroupRelationId=902，绝非 userId=88！
          expect(
            harness.recordedCalls.any(
              (_RecordedHttpCall c) =>
                  c.method == 'DELETE' &&
                  c.path == '/fortune/group/902/removeGroupUser',
            ),
            isTrue,
          );

          await _runRealAsync(tester, () async {
            await cubit.close();
            await harness.dispose();
            return true;
          });
          await tester.pump(const Duration(milliseconds: 20));
        },
      );
    },
  );

  group(
    'G-M2-03 (Suite 2) 账本新建无停用开关、编辑四向默认户完整保真回传、显式 recycleBin 分页与 OWNER 专属硬删门禁',
    () {
      testWidgets(
        '#8 book_create 零创建期启停开关；编辑账本仅改名时 PUT /fortune/book/base/modify 100% 完整回传四向默认户 ID 与锁死币种；ACTOR 禁点硬删/启停/设默认（0 网络包）',
        (WidgetTester tester) async {
          final _PinnedTlsHarness harness = await _runRealAsync(
            tester,
            () => _startPinnedTlsHarness(
              initialGroupRole: GroupRole.actor,
              onRequest: (HttpRequest req, Map<String, Object?> body) async {
                final String p = req.uri.path;
                if (p == '/fortune/group/getEnableList' ||
                    p == '/fortune/group/getPage') {
                  final List<Map<String, Object?>> rows =
                      <Map<String, Object?>>[
                    <String, Object?>{
                      'groupId': 1,
                      'groupName': '核心家庭组',
                      'defaultCurrency': 'CNY',
                      'roleType': '2', // 当前用户在本组为 ACTOR=2（协作者）
                      'enable': true,
                      'defaultBookId': 201,
                    },
                  ];
                  _replyJson(
                    req,
                    data: p.endsWith('/getPage')
                        ? <String, Object?>{'rows': rows, 'total': 1}
                        : rows,
                  );
                  return;
                }
                if (p == '/fortune/account/1/getEnableList') {
                  _replyJson(
                    req,
                    data: <Map<String, Object?>>[
                      <String, Object?>{
                        'accountId': 101,
                        'groupId': 1,
                        'accountName': '招行工资卡',
                        'accountType': 1,
                        'currencyCode': 'CNY',
                        'balance': 12000,
                        'canExpense': true,
                        'canIncome': true,
                        'canTransferOut': true,
                        'canTransferIn': true,
                        'enable': true,
                      },
                      <String, Object?>{
                        'accountId': 102,
                        'groupId': 1,
                        'accountName': '微信零钱',
                        'accountType': 1,
                        'currencyCode': 'CNY',
                        'balance': 800,
                        'canExpense': true,
                        'canIncome': true,
                        'canTransferOut': true,
                        'canTransferIn': true,
                        'enable': true,
                      },
                    ],
                  );
                  return;
                }
                if (p == '/fortune/book/base/getPage') {
                  final String? recParam = req.uri.queryParameters['recycleBin'];
                  if (recParam == 'true') {
                    _replyJson(
                      req,
                      data: <String, Object?>{
                        'rows': <Map<String, Object?>>[
                          <String, Object?>{
                            'bookId': 299,
                            'groupId': 1,
                            'bookName': '归档旅行账本',
                            'defaultCurrency': 'CNY',
                            'enable': false,
                            'recycleBin': true,
                          },
                        ],
                        'total': 1,
                      },
                    );
                    return;
                  }
                  _replyJson(
                    req,
                    data: <String, Object?>{
                      'rows': <Map<String, Object?>>[
                        <String, Object?>{
                          'bookId': 201,
                          'groupId': 1,
                          'bookName': '日常主账本',
                          'defaultCurrency': 'CNY',
                          'defaultExpenseAccountId': 101,
                          'defaultIncomeAccountId': 101,
                          'defaultTransferOutAccountId': 102,
                          'defaultTransferInAccountId': 101,
                          'sort': 3,
                          'remark': '家庭主账',
                          'enable': true,
                          'recycleBin': false,
                          'hasBills': true,
                        },
                        <String, Object?>{
                          'bookId': 202,
                          'groupId': 1,
                          'bookName': '装修专项账本',
                          'defaultCurrency': 'CNY',
                          'enable': true,
                          'recycleBin': false,
                        },
                      ],
                      'total': 2,
                    },
                  );
                  return;
                }
                if (p == '/fortune/book/base/201/getById') {
                  _replyJson(
                    req,
                    data: <String, Object?>{
                      'bookId': 201,
                      'groupId': 1,
                      'bookName': '日常主账本',
                      'defaultCurrency': 'CNY',
                      'defaultExpenseAccountId': 101,
                      'defaultIncomeAccountId': 101,
                      'defaultTransferOutAccountId': 102,
                      'defaultTransferInAccountId': 101,
                      'sort': 3,
                      'remark': '家庭主账',
                      'enable': true,
                      'recycleBin': false,
                      'hasBills': true,
                    },
                  );
                  return;
                }
                if (p == '/fortune/book/base/add' && req.method == 'POST') {
                  _replyJson(req, data: 203);
                  return;
                }
                if (p == '/fortune/book/base/modify' && req.method == 'PUT') {
                  _replyJson(req);
                  return;
                }
                _replyJson(req, data: const <Object?>[]);
              },
            ),
          );

          final AccountsApiService accountsApiService = AccountsApiService(
            apiClientProvider: () => harness.apiClient,
          );
          final GroupsBooksApiService groupsBooksApiService =
              GroupsBooksApiService(
            apiClientProvider: () => harness.apiClient,
          );
          final GroupsBooksCubit cubit = GroupsBooksCubit(
            apiService: groupsBooksApiService,
            activeScopeCubit: harness.activeScopeCubit,
            accountsLookupPort: accountsApiService,
            preferencesDriver: harness.preferencesDriver,
            modalHostCubit: harness.modalHostCubit,
          );

          await _runRealAsync(tester, () async {
            await cubit.initialize();
            return true;
          });

          // 断言 getPage 显式传递了 groupId=1 与布尔字符串 recycleBin=false / recycleBin=true
          final Iterable<_RecordedHttpCall> bookPageCalls =
              harness.recordedCalls.where(
            (_RecordedHttpCall c) => c.path == '/fortune/book/base/getPage',
          );
          expect(
            bookPageCalls.any(
              (_RecordedHttpCall c) =>
                  c.queryParameters['groupId'] == '1' &&
                  c.queryParameters['recycleBin'] == 'false',
            ),
            isTrue,
          );
          expect(
            bookPageCalls.any(
              (_RecordedHttpCall c) =>
                  c.queryParameters['groupId'] == '1' &&
                  c.queryParameters['recycleBin'] == 'true',
            ),
            isTrue,
          );

          await tester.pumpWidget(
            _wrapMasterDataTestStage(
              activeScopeCubit: harness.activeScopeCubit,
              amountMaskCubit: harness.amountMaskCubit,
              modalHostCubit: harness.modalHostCubit,
              groupsBooksCubit: cubit,
              child: GroupsBooksGovernanceView(
                cubit: cubit,
                autoInitializeOnMount: false,
              ),
            ),
          );
          await tester.pump();

          // 1. 打开 #8 book_create：断言展示只读「新建默认启用 (enable = true)」契约，且零创建期停用开关！
          await _runRealAsync(tester, () async {
            await tester.tap(
              find.byKey(const ValueKey<String>('books_open_create_modal_btn')),
            );
            await tester.pump();
            await Future<void>.delayed(const Duration(milliseconds: 100));
            return true;
          });
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey<String>('modal_book_create_root')),
            findsOneWidget,
          );
          expect(
            find.byKey(
              const ValueKey<String>('book_create_readonly_enable_badge'),
            ),
            findsOneWidget,
          );
          expect(find.byType(Switch), findsNothing);
          expect(find.byType(CupertinoSwitch), findsNothing);
          expect(find.textContaining('创建后停用'), findsNothing);

          harness.modalHostCubit.closeModal();
          await tester.pumpAndSettle();

          // 2. 编辑账本 #201：通过右上角 ⋯ 打开果味操作单 -> 编辑默认收支账户与名称，断言四向默认账户 ID (101, 101, 102, 101) 与锁死币种 100% 完整回传！
          await tester.tap(
            find.byKey(const ValueKey<String>('book_more_actions_btn_201')),
          );
          await tester.pumpAndSettle();
          await _runRealAsync(tester, () async {
            await tester.tap(
              find.byKey(const ValueKey<String>('book_edit_btn_201')),
            );
            await Future<void>.delayed(const Duration(milliseconds: 80));
            return true;
          });
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey<String>('book_modify_editor_card')),
            findsOneWidget,
          );
          expect(
            find.byKey(
              const ValueKey<String>('book_modify_locked_currency_badge'),
            ),
            findsOneWidget,
          );

          await tester.enterText(
            find.byKey(const ValueKey<String>('book_modify_name_field')),
            '日常主账本2027',
          );
          await tester.pump();

          await tester.ensureVisible(
            find.byKey(const ValueKey<String>('book_modify_save_btn')),
          );
          await tester.pumpAndSettle();
          await _runRealAsync(tester, () async {
            await tester.tap(
              find.byKey(const ValueKey<String>('book_modify_save_btn')),
            );
            await tester.pump();
            await Future<void>.delayed(const Duration(milliseconds: 100));
            return true;
          });
          await tester.pumpAndSettle();

          final _RecordedHttpCall bookModifyCall =
              harness.recordedCalls.firstWhere(
            (_RecordedHttpCall c) => c.path == '/fortune/book/base/modify',
          );
          expect(bookModifyCall.body['bookId'], equals(201));
          expect(bookModifyCall.body['groupId'], equals(1));
          expect(bookModifyCall.body['bookName'], equals('日常主账本2027'));
          expect(bookModifyCall.body['defaultCurrency'], equals('CNY'));
          expect(bookModifyCall.body['defaultExpenseAccountId'], equals(101));
          expect(bookModifyCall.body['defaultIncomeAccountId'], equals(101));
          expect(
            bookModifyCall.body['defaultTransferOutAccountId'],
            equals(102),
          );
          expect(
            bookModifyCall.body['defaultTransferInAccountId'],
            equals(101),
          );
          expect(bookModifyCall.body['sort'], equals(3));
          expect(bookModifyCall.body['remark'], equals('家庭主账'));
          expect(bookModifyCall.body['enable'], isTrue);

          // 3. 验证 ACTOR=2 对 bookOwnerPermission 专属接口（设默认账本、启停账本、回收站彻底删除）在 ⋯ 操作单中 100% 灰态禁点 + 函数前置 0 网络包拦截！
          await tester.tap(
            find.byKey(const ValueKey<String>('book_more_actions_btn_202')),
          );
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<HigButton>(
                  find.byKey(
                    const ValueKey<String>('book_set_default_btn_202'),
                  ),
                )
                .onPressed,
            isNull,
          );
          expect(
            tester
                .widget<HigButton>(
                  find.byKey(
                    const ValueKey<String>('book_toggle_enable_btn_202'),
                  ),
                )
                .onPressed,
            isNull,
          );
          Navigator.of(
            tester.element(
              find.byKey(const ValueKey<String>('book_set_default_btn_202')),
            ),
          ).pop();
          await tester.pumpAndSettle();

          // 切换到账本回收站页签并核验 books_manage_last_tab 双键持久化
          await _runRealAsync(tester, () async {
            await cubit.selectTab(GroupsBooksManageTab.booksRecycleBin);
            return true;
          });
          await tester.pumpAndSettle();

          expect(
            await harness.preferencesDriver
                .readString(LegacyStorageKeys.v3BooksLastTab),
            equals('books_recycle'),
          );
          expect(
            await harness.preferencesDriver
                .readString(LegacyStorageKeys.legacyBooksManageLastTab),
            equals('books_recycle'),
          );

          // ACTOR 在回收站中「恢复账本」可用，「彻底删除」严格禁用置灰！
          expect(
            tester
                .widget<HigButton>(
                  find.byKey(const ValueKey<String>('book_restore_btn_299')),
                )
                .onPressed,
            isNotNull,
          );
          expect(
            tester
                .widget<HigButton>(
                  find.byKey(
                    const ValueKey<String>('book_hard_delete_btn_299'),
                  ),
                )
                .onPressed,
            isNull,
          );

          final int callCountBeforeBlockedOps = harness.recordedCalls.length;
          final FortuneBookDetailVo book299 = cubit.state.recycledBooks.first;
          expect(
            () => cubit.hardDeleteBookFromRecycleBin(book299),
            throwsA(isA<RbacPermissionDeniedException>()),
          );
          expect(
            () => cubit.setGroupDefaultBook(book299),
            throwsA(isA<RbacPermissionDeniedException>()),
          );
          expect(
            harness.recordedCalls.length,
            equals(callCountBeforeBlockedOps),
          );

          await _runRealAsync(tester, () async {
            await cubit.close();
            await harness.dispose();
            return true;
          });
          await tester.pump(const Duration(milliseconds: 20));
        },
      );
    },
  );

  group(
    'G-M2-03 (Suite 3) 账户新建双写 balance+initialBalance、编辑保真回传与 #11 balance_adjust 三场景置空 + 四必填门禁',
    () {
      testWidgets(
        'POST /fortune/account/add 同步双写 balance 与 initialBalance；PUT /fortune/account/modify 只读锁实时余额并原样回传 icon/initialBalance；#11 balance_adjust 初开/切类型/切户三次置空禁提与四必填+长度前置拦截',
        (WidgetTester tester) async {
          final _PinnedTlsHarness harness = await _runRealAsync(
            tester,
            () => _startPinnedTlsHarness(

              onRequest: (HttpRequest req, Map<String, Object?> body) async {
                final String p = req.uri.path;
                if (p == '/fortune/account/getPage') {
                  final bool isRec =
                      req.uri.queryParameters['recycleBin'] == 'true';
                  if (isRec) {
                    _replyJson(
                      req,
                      data: <String, Object?>{
                        'rows': <Map<String, Object?>>[
                          <String, Object?>{
                            'accountId': 399,
                            'groupId': 1,
                            'accountName': '旧储蓄卡',
                            'accountType': 1,
                            'currencyCode': 'CNY',
                            'balance': 100,
                            'enable': true,
                            'recycleBin': true,
                          },
                        ],
                        'total': 1,
                      },
                    );
                    return;
                  }
                  _replyJson(
                    req,
                    data: <String, Object?>{
                      'rows': <Map<String, Object?>>[
                        <String, Object?>{
                          'accountId': 301,
                          'groupId': 1,
                          'accountName': '工商银行储蓄卡',
                          'accountType': 1,
                          'currencyCode': 'CNY',
                          'balance': 8800.00,
                          'initialBalance': 5000.00,
                          'icon': 'icbc',
                          'include': true,
                          'enable': true,
                          'canExpense': true,
                          'canIncome': true,
                          'canTransferOut': true,
                          'canTransferIn': true,
                          'sort': 1,
                          'remark': '主力结算户',
                        },
                        <String, Object?>{
                          'accountId': 302,
                          'groupId': 1,
                          'accountName': '招商银行信用卡',
                          'accountType': 2,
                          'currencyCode': 'CNY',
                          'balance': -2400.00,
                          'initialBalance': -500.00,
                          'creditLimit': 30000.00,
                          'apr': 3.65,
                          'billDay': '2026-12-05',
                          'repayDay': '2026-12-25',
                          'icon': 'cmb',
                          'include': true,
                          'enable': true,
                        },
                        <String, Object?>{
                          'accountId': 303,
                          'groupId': 1,
                          'accountName': '蚂蚁花呗',
                          'accountType': 2,
                          'currencyCode': 'CNY',
                          'balance': -620.00,
                          'creditLimit': 10000.00,
                          'icon': 'huabei',
                          'include': true,
                          'enable': true,
                        },
                      ],
                      'total': 3,
                    },
                  );
                  return;
                }
                if (p == '/fortune/include/1/getFortuneAssetsLiabilities') {
                  _replyJson(
                    req,
                    data: <String, Object?>{
                      'totalAssets': 8800.00,
                      'totalLiabilities': 3020.00,
                      'netAssets': 5780.00,
                    },
                  );
                  return;
                }
                if (p == '/fortune/account/add' && req.method == 'POST') {
                  _replyJson(req, data: 305);
                  return;
                }
                if (p == '/fortune/account/modify' && req.method == 'PUT') {
                  _replyJson(req);
                  return;
                }
                if (p == '/fortune/account/balanceAdjust' &&
                    req.method == 'PATCH') {
                  _replyJson(req);
                  return;
                }
                _replyJson(req);
              },
            ),
          );

          final AccountsApiService apiService = AccountsApiService(
            apiClientProvider: () => harness.apiClient,
          );
          final AccountsCubit cubit = AccountsCubit(
            apiService: apiService,
            activeScopeCubit: harness.activeScopeCubit,
            modalHostCubit: harness.modalHostCubit,
          );

          await _runRealAsync(tester, () async {
            await cubit.loadAccountsForCurrentGroup();
            return true;
          });

          // 核验 GET /fortune/account/getPage 显式传递 groupId=1 与布尔 recycleBin=false/true
          final Iterable<_RecordedHttpCall> accPageCalls =
              harness.recordedCalls.where(
            (_RecordedHttpCall c) => c.path == '/fortune/account/getPage',
          );
          expect(
            accPageCalls.any(
              (_RecordedHttpCall c) =>
                  c.queryParameters['groupId'] == '1' &&
                  c.queryParameters['recycleBin'] == 'false',
            ),
            isTrue,
          );
          expect(
            accPageCalls.any(
              (_RecordedHttpCall c) =>
                  c.queryParameters['groupId'] == '1' &&
                  c.queryParameters['recycleBin'] == 'true',
            ),
            isTrue,
          );

          await tester.pumpWidget(
            _wrapMasterDataTestStage(
              activeScopeCubit: harness.activeScopeCubit,
              amountMaskCubit: harness.amountMaskCubit,
              modalHostCubit: harness.modalHostCubit,
              accountsCubit: cubit,
              child: AccountsCenterView(
                cubit: cubit,
                autoLoadOnMount: false,
              ),
            ),
          );
          await tester.pump();

          // 1. 新建账户：输入初始金额 -1250.50，断言请求体同步双写 balance 与 initialBalance！
          await tester.tap(
            find.byKey(const ValueKey<String>('accounts_open_create_form_btn')),
          );
          await tester.pump();

          await tester.enterText(
            find.byKey(const ValueKey<String>('account_form_name_field')),
            '招商银行联名卡',
          );
          await tester.enterText(
            find.byKey(
              const ValueKey<String>('account_form_initial_balance_field'),
            ),
            '-1250.50',
          );
          await tester.pump();

          await tester.ensureVisible(
            find.byKey(const ValueKey<String>('account_form_submit_btn')),
          );
          await tester.pumpAndSettle();
          await _runRealAsync(tester, () async {
            await tester.tap(
              find.byKey(const ValueKey<String>('account_form_submit_btn')),
            );
            await tester.pump();
            await Future<void>.delayed(const Duration(milliseconds: 100));
            return true;
          });
          await tester.pump();

          final _RecordedHttpCall addAccCall =
              harness.recordedCalls.firstWhere(
            (_RecordedHttpCall c) => c.path == '/fortune/account/add',
          );
          expect(addAccCall.body['balance'], equals(-1250.5));
          expect(addAccCall.body['initialBalance'], equals(-1250.5));
          // 根据名称「招商银行」自动匹配内置 19 银行品牌键 'cmb'
          expect(addAccCall.body['icon'], equals('cmb'));

          // 2. 编辑账户 #302：仅修改 accountName，断言实时余额只读锁死，且 PUT /modify 原样保留 icon、initialBalance、creditLimit、apr、billDay、repayDay！
          final FortuneAccountVo cmbCredit = cubit.state.activeAccounts
              .firstWhere((FortuneAccountVo a) => a.accountId == 302);
          cubit.openEditAccountForm(cmbCredit);
          await tester.pump();

          expect(
            find.byKey(
              const ValueKey<String>('account_form_locked_live_balance_box'),
            ),
            findsOneWidget,
          );
          await tester.enterText(
            find.byKey(const ValueKey<String>('account_form_name_field')),
            '招行白金信用卡',
          );
          await tester.pump();

          await tester.ensureVisible(
            find.byKey(const ValueKey<String>('account_form_submit_btn')),
          );
          await tester.pumpAndSettle();
          await _runRealAsync(tester, () async {
            await tester.tap(
              find.byKey(const ValueKey<String>('account_form_submit_btn')),
            );
            await tester.pump();
            await Future<void>.delayed(const Duration(milliseconds: 100));
            return true;
          });
          await tester.pump();

          final _RecordedHttpCall modAccCall =
              harness.recordedCalls.firstWhere(
            (_RecordedHttpCall c) => c.path == '/fortune/account/modify',
          );
          expect(modAccCall.body['accountId'], equals(302));
          expect(modAccCall.body['accountName'], equals('招行白金信用卡'));
          expect(modAccCall.body['icon'], equals('cmb'));
          expect(modAccCall.body['initialBalance'], equals(-500));
          expect(modAccCall.body['creditLimit'], equals(30000));
          expect(modAccCall.body['apr'], equals(3.65));
          expect(modAccCall.body['billDay'], equals('2026-12-05'));
          expect(modAccCall.body['repayDay'], equals('2026-12-25'));
          expect(modAccCall.body.containsKey('balance'), isFalse);

          // 3. 唤起 #11 balance_adjust 门禁测试：初开、切账户类型、切目标账户三场景 100% 置空禁提！
          final FortuneAccountVo icbcCurrent = cubit.state.activeAccounts
              .firstWhere((FortuneAccountVo a) => a.accountId == 301);
          cubit.openBalanceAdjustModal(initialAccount: icbcCurrent);
          await tester.pumpAndSettle();

          Finder targetFieldFinder() => find.descendant(
                of: find.byKey(
                  const ValueKey<String>(
                    'balance_adjust_target_balance_field',
                  ),
                ),
                matching: find.byType(EditableText),
              );
          Finder submitBtnFinder() =>
              find.byKey(const ValueKey<String>('balance_adjust_submit_btn'));

          // 断言 ① 初次打开：目标实盘余额框严格为 ""，提交按钮严格禁用！
          expect(
            tester.widget<EditableText>(targetFieldFinder()).controller.text,
            equals(''),
          );
          expect(tester.widget<HigButton>(submitBtnFinder()).onPressed, isNull);

          // 输入一个数值使提交按钮激活
          await tester.enterText(targetFieldFinder(), '9500.00');
          await tester.pump();
          expect(
            tester.widget<HigButton>(submitBtnFinder()).onPressed,
            isNotNull,
          );

          // 断言 ② 切换账户类型筛选胶囊（1 活期 -> 2 信用）：目标余额框立即重置为 "" 且提交按钮禁用！
          await tester.tap(
            find.byKey(const ValueKey<String>('balance_adjust_type_chip_2')),
          );
          await tester.pump();
          expect(
            tester.widget<EditableText>(targetFieldFinder()).controller.text,
            equals(''),
          );
          expect(tester.widget<HigButton>(submitBtnFinder()).onPressed, isNull);

          // 再次输入数值，然后切换目标账户（#302 -> #303 蚂蚁花呗）：
          await tester.enterText(targetFieldFinder(), '-1800.00');
          await tester.pump();
          expect(
            tester.widget<HigButton>(submitBtnFinder()).onPressed,
            isNotNull,
          );

          // 断言 ③ 切换目标 accountId：目标余额框再次立即重置为 "" 且提交按钮禁用！
          await tester.tap(
            find.byKey(
              const ValueKey<String>('balance_adjust_account_picker_row'),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(
            find.byKey(
              const ValueKey<String>('balance_adjust_account_option_303'),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.widget<EditableText>(targetFieldFinder()).controller.text,
            equals(''),
          );
          expect(tester.widget<HigButton>(submitBtnFinder()).onPressed, isNull);

          // 填入合法目标负余额 -850.25，测试 title 51 字符与 remark 513 字符前置拦截（0 网络包！）
          await tester.enterText(targetFieldFinder(), '-850.25');
          await tester.enterText(
            find.byKey(const ValueKey<String>('balance_adjust_title_field')),
            'T' * 51,
          );
          await tester.pump();

          await tester.ensureVisible(submitBtnFinder());
          await tester.pumpAndSettle();
          final int callsBeforeInvalidAdjust = harness.recordedCalls.length;
          await tester.tap(submitBtnFinder());
          await tester.pump();
          expect(
            find.byKey(const ValueKey<String>('balance_adjust_error_banner')),
            findsOneWidget,
          );
          expect(
            harness.recordedCalls.length,
            equals(callsBeforeInvalidAdjust),
          );

          await tester.enterText(
            find.byKey(const ValueKey<String>('balance_adjust_title_field')),
            '年末花呗对账调平',
          );
          await tester.enterText(
            find.byKey(const ValueKey<String>('balance_adjust_remark_field')),
            'R' * 513,
          );
          await tester.pump();

          await tester.ensureVisible(submitBtnFinder());
          await tester.pumpAndSettle();
          await tester.tap(submitBtnFinder());
          await tester.pump();
          expect(
            find.byKey(const ValueKey<String>('balance_adjust_error_banner')),
            findsOneWidget,
          );
          expect(
            harness.recordedCalls.length,
            equals(callsBeforeInvalidAdjust),
          );

          // 修正备注后正式提交：断言 PATCH /fortune/account/balanceAdjust 携带完整四必填字段！
          await tester.enterText(
            find.byKey(const ValueKey<String>('balance_adjust_remark_field')),
            '账单实盘核对一致',
          );
          await tester.pump();

          await tester.ensureVisible(submitBtnFinder());
          await tester.pumpAndSettle();
          await _runRealAsync(tester, () async {
            await tester.tap(submitBtnFinder());
            await tester.pump();
            await Future<void>.delayed(const Duration(milliseconds: 100));
            return true;
          });
          await tester.pumpAndSettle();

          final _RecordedHttpCall adjustCall =
              harness.recordedCalls.firstWhere(
            (_RecordedHttpCall c) =>
                c.method == 'PATCH' &&
                c.path == '/fortune/account/balanceAdjust',
          );
          expect(adjustCall.body['bookId'], equals(201));
          expect(adjustCall.body['accountId'], equals(303));
          expect(adjustCall.body['balance'], equals(-850.25));
          expect(
            RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$')
                .hasMatch(adjustCall.body['tradeTime']?.toString() ?? ''),
            isTrue,
          );
          expect(adjustCall.body['title'], equals('年末花呗对账调平'));
          expect(adjustCall.body['remark'], equals('账单实盘核对一致'));

          // 4. 切换为 VISITOR=3 角色，断言触发余额校准 100% 被前置拦截（0 网络包！）
          harness.activeScopeCubit.switchActiveBookScope(
            groupId: 1,
            groupRole: GroupRole.visitor,
            bookId: 201,
            baseCurrency: 'CNY',
          );
          final int callsBeforeVisitorBlock = harness.recordedCalls.length;
          expect(
            () => cubit.openBalanceAdjustModal(initialAccount: icbcCurrent),
            throwsA(isA<RbacPermissionDeniedException>()),
          );
          expect(
            () => cubit.submitBalanceAdjust(
              FortuneAccountAdjustCommand(
                bookId: 201,
                accountId: 301,
                balance: DecimalMoney.parse('100.00'),
                tradeTime: '2026-12-24 18:00:00',
              ),
            ),
            throwsA(isA<RbacPermissionDeniedException>()),
          );
          expect(
            harness.recordedCalls.length,
            equals(callsBeforeVisitorBlock),
          );

          await _runRealAsync(tester, () async {
            await cubit.close();
            await harness.dispose();
            return true;
          });
          await tester.pump(const Duration(milliseconds: 20));
        },
      );
    },
  );

  group(
    'G-M2-04 & G-M2-02 (Suite 4) hideAmounts 账户期初/额度/年化利率输入框 .value 零泄漏与 10/16 生产弹窗 3.0x 门禁',
    () {
      testWidgets(
        '开启 hideAmounts == true 时：账户编辑页预填 initialBalance、creditLimit、apr 的 EditableText.controller.value.text、全树 Text/RichText 与 Semantics 零明文数字泄漏，关闭后无损恢复',
        (WidgetTester tester) async {
          final SemanticsHandle semanticsHandle = tester.ensureSemantics();
          final _PinnedTlsHarness harness = await _runRealAsync(
            tester,
            () => _startPinnedTlsHarness(
              onRequest: (HttpRequest req, Map<String, Object?> body) async {
                if (req.uri.path == '/fortune/account/getPage') {
                  final bool isRec =
                      req.uri.queryParameters['recycleBin'] == 'true';
                  _replyJson(
                    req,
                    data: <String, Object?>{
                      'rows': isRec
                          ? const <Object?>[]
                          : <Map<String, Object?>>[
                              <String, Object?>{
                                'accountId': 701,
                                'groupId': 1,
                                'accountName': '高敏私行信用卡',
                                'accountType': 2,
                                'currencyCode': 'CNY',
                                'balance': -13579.24,
                                'initialBalance': 15876.43,
                                'creditLimit': 64200.00,
                                'apr': 4.89,
                                'icon': 'boc',
                                'include': true,
                                'enable': true,
                              },
                            ],
                      'total': isRec ? 0 : 1,
                    },
                  );
                  return;
                }
                if (req.uri.path ==
                    '/fortune/include/1/getFortuneAssetsLiabilities') {
                  _replyJson(
                    req,
                    data: <String, Object?>{
                      'totalAssets': 89123.45,
                      'totalLiabilities': 13579.24,
                      'netAssets': 75544.21,
                    },
                  );
                  return;
                }
                _replyJson(req);
              },
            ),
          );

          final AccountsCubit cubit = AccountsCubit(
            apiService: AccountsApiService(
              apiClientProvider: () => harness.apiClient,
            ),
            activeScopeCubit: harness.activeScopeCubit,
            modalHostCubit: harness.modalHostCubit,
          );

          await _runRealAsync(tester, () async {
            await cubit.loadAccountsForCurrentGroup();
            return true;
          });

          // 打开账户 #701 的页内编辑表单，让 initialBalance (15876.43)、creditLimit (64200)、apr (4.89) 同时预填挂载在界面上！
          cubit.openEditAccountForm(cubit.state.activeAccounts.first);

          await tester.pumpWidget(
            _wrapMasterDataTestStage(
              activeScopeCubit: harness.activeScopeCubit,
              amountMaskCubit: harness.amountMaskCubit,
              modalHostCubit: harness.modalHostCubit,
              accountsCubit: cubit,
              child: AccountsCenterView(
                cubit: cubit,
                autoLoadOnMount: false,
              ),
            ),
          );
          await tester.pump();

          Finder editableInside(String fieldKey) => find.descendant(
                of: find.byKey(ValueKey<String>(fieldKey)),
                matching: find.byType(EditableText),
              );

          // 未开启隐藏时：三个输入框 .value.text 精确持有预填数值
          expect(
            tester
                .widget<EditableText>(
                  editableInside('account_form_initial_balance_field'),
                )
                .controller
                .value
                .text,
            equals('15876.43'),
          );
          expect(
            tester
                .widget<EditableText>(
                  editableInside('account_form_credit_limit_field'),
                )
                .controller
                .value
                .text,
            equals('64200'),
          );
          expect(
            tester
                .widget<EditableText>(editableInside('account_form_apr_field'))
                .controller
                .value
                .text,
            equals('4.89'),
          );

          // 开启 hideAmounts == true！
          harness.amountMaskCubit.setHideAmounts(true);
          await tester.pumpAndSettle();

          // 1. 核验三个预填输入框底层 EditableText.controller.value.text 已被彻底替换为脱敏令牌且 readOnly == true
          final EditableText hiddenInitEdit = tester.widget<EditableText>(
            editableInside('account_form_initial_balance_field'),
          );
          final EditableText hiddenLimitEdit = tester.widget<EditableText>(
            editableInside('account_form_credit_limit_field'),
          );
          final EditableText hiddenAprEdit = tester.widget<EditableText>(
            editableInside('account_form_apr_field'),
          );
          expect(hiddenInitEdit.controller.value.text, equals('¥ ••••'));
          expect(hiddenLimitEdit.controller.value.text, equals('¥ ••••'));
          expect(hiddenAprEdit.controller.value.text, equals('••%'));
          expect(hiddenInitEdit.readOnly, isTrue);
          expect(hiddenLimitEdit.readOnly, isTrue);
          expect(hiddenAprEdit.readOnly, isTrue);

          // 2. 核验信用额度进度条比例已归零中性化脱敏为 0.0
          final FractionallySizedBox creditBar =
              tester.widget<FractionallySizedBox>(
            find.descendant(
              of: find.byKey(const ValueKey<String>('account_card_701')),
              matching: find.byType(FractionallySizedBox),
            ),
          );
          expect(creditBar.widthFactor, equals(0.0));

          // 3. 扫描全树所有 EditableText.controller.value.text、Text、RichText 与 Semantics 节点：任何敏感金额/利率子串出现次数严格为 0！
          const List<String> forbiddenSubstrings = <String>[
            '89123',
            '89,123',
            '75544',
            '75,544',
            '13579',
            '13,579',
            '15876',
            '15,876',
            '64200',
            '64,200',
            '50620',
            '50,620',
            '21.15',
            '4.89',
          ];

          for (final EditableText et
              in tester.widgetList<EditableText>(find.byType(EditableText))) {
            final String val = et.controller.value.text;
            for (final String secret in forbiddenSubstrings) {
              expect(
                val.contains(secret),
                isFalse,
                reason: 'EditableText.controller.value.text 泄漏敏感数值 $secret: $val',
              );
            }
          }

          for (final Text t in tester.widgetList<Text>(find.byType(Text))) {
            final String val =
                t.data ?? t.textSpan?.toPlainText() ?? '';
            for (final String secret in forbiddenSubstrings) {
              expect(
                val.contains(secret),
                isFalse,
                reason: 'Text 节点泄漏敏感数值 $secret: $val',
              );
            }
          }

          for (final RichText rt
              in tester.widgetList<RichText>(find.byType(RichText))) {
            final String val = rt.text.toPlainText();
            for (final String secret in forbiddenSubstrings) {
              expect(
                val.contains(secret),
                isFalse,
                reason: 'RichText 节点泄漏敏感数值 $secret: $val',
              );
            }
          }

          final List<String> allSemanticsStrings = <String>[];
          for (final RenderView rv in tester.binding.renderViews) {
            _collectAllSemanticsStrings(rv.debugSemantics, allSemanticsStrings);
          }
          for (final String sem in allSemanticsStrings) {
            for (final String secret in forbiddenSubstrings) {
              expect(
                sem.contains(secret),
                isFalse,
                reason: 'Semantics 无障碍节点泄漏敏感数值 $secret: $sem',
              );
            }
          }

          // 4. 关闭 hideAmounts == false：验证原输入值 100% 无损恢复
          harness.amountMaskCubit.setHideAmounts(false);
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<EditableText>(
                  editableInside('account_form_initial_balance_field'),
                )
                .controller
                .value
                .text,
            equals('15876.43'),
          );
          expect(
            tester
                .widget<EditableText>(
                  editableInside('account_form_credit_limit_field'),
                )
                .controller
                .value
                .text,
            equals('64200'),
          );
          expect(
            tester
                .widget<EditableText>(editableInside('account_form_apr_field'))
                .controller
                .value
                .text,
            equals('4.89'),
          );

          semanticsHandle.dispose();
          await _runRealAsync(tester, () async {
            await cubit.close();
            await harness.dispose();
            return true;
          });
          await tester.pump(const Duration(milliseconds: 20));
        },
      );

      testWidgets(
        'BusinessModalDispatcher 已点亮 10/16 生产弹窗且新增 6 类弹窗（#4/#5/#6/#7/#8/#11）在 360x780 × 3.0x AX5 极限字阶下零溢出渲染',
        (WidgetTester tester) async {
          expect(
            BusinessModalDispatcher.productionImplementedModalKinds.length,
            greaterThanOrEqualTo(10),
          );
          expect(BankIconCatalog.builtIn19BankIcons.length, equals(19));

          await tester.binding.setSurfaceSize(const Size(360.0, 780.0));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          final ActiveScopeCubit scopeCubit = ActiveScopeCubit();
          final AmountMaskCubit maskCubit = AmountMaskCubit();
          final BusinessModalHostCubit modalHost = BusinessModalHostCubit();

          await tester.pumpWidget(
            _wrapMasterDataTestStage(
              activeScopeCubit: scopeCubit,
              amountMaskCubit: maskCubit,
              modalHostCubit: modalHost,
              scale: HigTypographyScale.ax3x,
              child: const SizedBox.expand(),
            ),
          );

          const List<BusinessModalKind> m2p2Modals = <BusinessModalKind>[
            BusinessModalKind.groupCreate,
            BusinessModalKind.groupModify,
            BusinessModalKind.groupDeleteConfirm,
            BusinessModalKind.memberRemoveFallback,
            BusinessModalKind.bookCreate,
            BusinessModalKind.balanceAdjust,
          ];

          for (final BusinessModalKind kind in m2p2Modals) {
            modalHost.openModal(kind);
            await tester.pumpAndSettle();
            expect(
              find.byKey(ValueKey<String>('modal_${kind.wireKey}_root')),
              findsOneWidget,
              reason: '${kind.wireKey} 必须在 3.0x 字阶下成功挂载独立生产根节点',
            );
            expect(tester.takeException(), isNull);
          }

          await modalHost.close();
          await maskCubit.close();
          await scopeCubit.close();
        },
      );

      test(
        'FortuneAccountRest 全量 20 端点原子开关与回收站恢复/硬删路径契约核验',
        () async {
          final _PinnedTlsHarness harness = await _startPinnedTlsHarness(
            onRequest: (HttpRequest req, Map<String, Object?> body) async {
              _replyJson(req, data: const <Object?>[]);
            },
          );

          final AccountsApiService svc = AccountsApiService(
            apiClientProvider: () => harness.apiClient,
          );
          final OrthogonalRbacAuthorizer auth =
              harness.activeScopeCubit.authorizer;

          await svc.setCanExpense(
            groupId: 1,
            accountId: 88,
            enabled: true,
            authorizer: auth,
          );
          await svc.setCanExpense(
            groupId: 1,
            accountId: 88,
            enabled: false,
            authorizer: auth,
          );
          await svc.setCanIncome(
            groupId: 1,
            accountId: 88,
            enabled: true,
            authorizer: auth,
          );
          await svc.setCanIncome(
            groupId: 1,
            accountId: 88,
            enabled: false,
            authorizer: auth,
          );
          await svc.setCanTransferOut(
            groupId: 1,
            accountId: 88,
            enabled: true,
            authorizer: auth,
          );
          await svc.setCanTransferOut(
            groupId: 1,
            accountId: 88,
            enabled: false,
            authorizer: auth,
          );
          await svc.setCanTransferIn(
            groupId: 1,
            accountId: 88,
            enabled: true,
            authorizer: auth,
          );
          await svc.setCanTransferIn(
            groupId: 1,
            accountId: 88,
            enabled: false,
            authorizer: auth,
          );
          await svc.setIncludeAccount(
            groupId: 1,
            accountId: 88,
            include: true,
            authorizer: auth,
          );
          await svc.setIncludeAccount(
            groupId: 1,
            accountId: 88,
            include: false,
            authorizer: auth,
          );
          await svc.setEnableAccount(
            groupId: 1,
            accountId: 88,
            enable: true,
            authorizer: auth,
          );
          await svc.setEnableAccount(
            groupId: 1,
            accountId: 88,
            enable: false,
            authorizer: auth,
          );
          await svc.moveAccountToRecycleBin(
            groupId: 1,
            accountId: 88,
            authorizer: auth,
          );
          await svc.putBackAccount(
            groupId: 1,
            accountId: 88,
            authorizer: auth,
          );
          await svc.removeAccountPermanently(
            groupId: 1,
            accountId: 88,
            authorizer: auth,
          );
          await svc.getEnabledAccounts(1, authorizer: auth);

          final Set<String> recordedMethodPaths = harness.recordedCalls
              .map((_RecordedHttpCall c) => '${c.method} ${c.path}')
              .toSet();

          expect(
            recordedMethodPaths,
            containsAll(<String>[
              'PATCH /fortune/account/1/88/canExpense',
              'PATCH /fortune/account/1/88/cannotExpense',
              'PATCH /fortune/account/1/88/canIncome',
              'PATCH /fortune/account/1/88/cannotIncome',
              'PATCH /fortune/account/1/88/canTransferOut',
              'PATCH /fortune/account/1/88/cannotTransferOut',
              'PATCH /fortune/account/1/88/canTransferIn',
              'PATCH /fortune/account/1/88/cannotTransferIn',
              'PATCH /fortune/account/1/88/includeAccount',
              'PATCH /fortune/account/1/88/excludeAccount',
              'PATCH /fortune/account/1/88/enable',
              'PATCH /fortune/account/1/88/disable',
              'PATCH /fortune/account/1/88/moveToRecycleBin',
              'PATCH /fortune/account/1/88/putBack',
              'DELETE /fortune/account/1/88/remove',
              'GET /fortune/account/1/getEnableList',
            ]),
          );

          // 进一步校验 Decimal 高精度（4 位历史小数 12.3456）序列化零截断
          final Map<String, Object?> highPrecJson = FortuneAccountAddCommand(
            groupId: 1,
            accountName: '高精度外币户',
            accountType: AccountTypeEnum.asset,
            currencyCode: 'USD',
            initialAmount: DecimalMoney(Decimal.parse('12.3456')),
          ).toValidatedJson();
          expect(highPrecJson['balance'], equals(12.3456));
          expect(highPrecJson['initialBalance'], equals(12.3456));

          await harness.dispose();
        },
      );
    },
  );
}

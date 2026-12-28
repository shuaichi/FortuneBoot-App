import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/modals/business_modal_dispatcher.dart';
import 'package:fortuneboot/app/security/applock_recovery_modal.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/auth_onboarding/auth_onboarding.dart';
import 'package:fortuneboot/features/bills/bills.dart';
import 'package:fortuneboot/features/dictionaries/dictionaries.dart';
import 'package:fortuneboot/features/goods_keeper/goods_keeper.dart';
import 'package:fortuneboot/features/groups_books/groups_books.dart';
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

/// 1x1 合法透明 PNG Base64 载荷（供 `#12 goods_lightbox` 真实 `Image.memory` 渲染校验）。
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

String _buildTestJwt({
  required int userId,
  int expEpochSeconds = 1950000000,
  String tag = 'm2p3',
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
    required this.amountMaskCubit,
    required this.modalHostCubit,
    required this.appLockController,
    required this.recordedCalls,
  });

  final HttpServer server;
  final ServerOriginKey origin;
  final FortuneApiClient apiClient;
  final ActiveScopeCubit activeScopeCubit;
  final AmountMaskCubit amountMaskCubit;
  final BusinessModalHostCubit modalHostCubit;
  final AppLockController appLockController;
  final List<_RecordedHttpCall> recordedCalls;

  Future<void> dispose() async {
    apiClient.close(force: true);
    await server.close(force: true);
    await appLockController.close();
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

  return _PinnedTlsHarness(
    server: server,
    origin: origin,
    apiClient: apiClient,
    activeScopeCubit: activeScopeCubit,
    amountMaskCubit: AmountMaskCubit(),
    modalHostCubit: BusinessModalHostCubit(),
    appLockController: appLockController,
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

void _setTestViewport(
  WidgetTester tester,
  Size size, {
  List<DisplayFeature> displayFeatures = const <DisplayFeature>[],
}) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  tester.view.displayFeatures = displayFeatures;
}

void _resetTestViewport(WidgetTester tester) {
  tester.view.resetPhysicalSize();
  tester.view.resetDevicePixelRatio();
  tester.view.resetDisplayFeatures();
}

Future<void> _triggerAndWaitRealSocket(
  WidgetTester tester,
  Future<void> Function() trigger, {
  Duration wait = const Duration(milliseconds: 160),
}) async {
  await _runRealAsync<Object>(tester, () async {
    await trigger();
    await tester.pump();
    await Future<void>.delayed(wait);
    return true;
  });
  await tester.pumpAndSettle();
}

Widget _wrapM2P3TestStage({
  required ActiveScopeCubit activeScopeCubit,
  required AmountMaskCubit amountMaskCubit,
  required BusinessModalHostCubit modalHostCubit,
  required Widget child,
  AppLockController? appLockController,
  DictionariesCubit? dictionariesCubit,
  HigTypographyScale scale = HigTypographyScale.standard1x,
  List<DisplayFeature>? displayFeatures,
}) {
  final AppLockController effectiveLock = appLockController ??
      AppLockController(
        secureVault: InMemorySecureVault(),
        legacyVerifierDriver: InMemoryLegacyVerifierDriver(),
      );

  return MultiBlocProvider(
    providers: <BlocProvider<dynamic>>[
      BlocProvider<ActiveScopeCubit>.value(value: activeScopeCubit),
      BlocProvider<AmountMaskCubit>.value(value: amountMaskCubit),
      BlocProvider<BusinessModalHostCubit>.value(value: modalHostCubit),
      BlocProvider<AppLockController>.value(value: effectiveLock),
      if (dictionariesCubit != null)
        BlocProvider<DictionariesCubit>.value(value: dictionariesCubit),
    ],
    child: MaterialApp(
      theme: buildFortuneThemeData(brightness: Brightness.light),
      builder: (BuildContext context, Widget? navigatorChild) {
        final MediaQueryData baseMq = MediaQuery.of(context);
        final MediaQueryData mq = baseMq.copyWith(
          textScaler: scale,
          displayFeatures: displayFeatures ?? baseMq.displayFeatures,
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

List<String> _extractVisibleRenderedStrings(WidgetTester tester) {
  final List<String> out = <String>[];
  for (final Widget w in tester.allWidgets) {
    if (w is Text && w.data != null && w.data!.trim().isNotEmpty) {
      out.add(w.data!);
    } else if (w is RichText) {
      final String plain = w.text.toPlainText();
      if (plain.trim().isNotEmpty) {
        out.add(plain);
      }
    }
  }
  return out;
}

void main() {
  HttpOverrides.global = null;

  setUp(() {
    HttpOverrides.global = null;
  });

  group(
    'G-M2-02 (Suite 1) 16/16 BusinessModalKind 严格 1:1 生产级双射、多姿态零跨折痕、360x780×3.0x 零溢出与 openNonce 零残留门禁',
    () {
      testWidgets(
        '全部 16 个 BusinessModalKind 1:1 双射到 16 个互不重复生产级 Widget 类型（零占位壳）且逐一真实挂载通过',
        (WidgetTester tester) async {
          const Map<BusinessModalKind, Type> expected16Bijection =
              <BusinessModalKind, Type>{
            BusinessModalKind.handshakeDetail: HandshakeDetailModal,
            BusinessModalKind.pwdChange: PasswordChangeModal,
            BusinessModalKind.applockRecovery: AppLockRecoveryModal,
            BusinessModalKind.groupCreate: GroupCreateModal,
            BusinessModalKind.groupModify: GroupModifyModal,
            BusinessModalKind.groupDeleteConfirm: GroupDeleteConfirmModal,
            BusinessModalKind.memberRemoveFallback: MemberRemoveFallbackModal,
            BusinessModalKind.bookCreate: BookCreateModal,
            BusinessModalKind.dictForm: DictFormModal,
            BusinessModalKind.dictHardDelete: DictHardDeleteModal,
            BusinessModalKind.balanceAdjust: BalanceAdjustModal,
            BusinessModalKind.goodsLightbox: GoodsLightboxModal,
            BusinessModalKind.importedBillsModal: ImportedBillsModal,
            BusinessModalKind.logDetail: AuditLogDetailModal,
            BusinessModalKind.calendarDayDrawer: CalendarDayDrawerModal,
            BusinessModalKind.includePolicy: IncludePolicyModal,
          };

          expect(BusinessModalKind.values, hasLength(16));
          expect(
            BusinessModalDispatcher.productionImplementedModalKinds,
            equals(BusinessModalKind.values.toSet()),
          );
          expect(
            BusinessModalDispatcher.productionWidgetBijectionMap,
            equals(expected16Bijection),
          );
          // 16 个枚举值映射到的运行时 Widget Type 必须严格等于 16 个互不相同的生产类！
          expect(
            BusinessModalDispatcher.productionWidgetBijectionMap.values.toSet(),
            hasLength(16),
          );

          final ActiveScopeCubit scopeCubit = ActiveScopeCubit();
          final AmountMaskCubit maskCubit = AmountMaskCubit();
          final BusinessModalHostCubit modalHost = BusinessModalHostCubit();
          final AppLockController appLock = AppLockController(
            secureVault: InMemorySecureVault(),
            legacyVerifierDriver: InMemoryLegacyVerifierDriver(),
          );
          addTearDown(() async {
            await appLock.close();
            await modalHost.close();
            await maskCubit.close();
            await scopeCubit.close();
          });

          await tester.pumpWidget(
            _wrapM2P3TestStage(
              activeScopeCubit: scopeCubit,
              amountMaskCubit: maskCubit,
              modalHostCubit: modalHost,
              appLockController: appLock,
              child: const SizedBox.expand(),
            ),
          );

          final Set<Type> observedRuntimeWidgetTypes = <Type>{};
          for (final BusinessModalKind kind in BusinessModalKind.values) {
            modalHost.openModal(kind);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            final Type expectedType = expected16Bijection[kind]!;
            expect(
              find.byType(expectedType),
              findsOneWidget,
              reason: '${kind.wireKey} 必须唯一挂载生产组件 $expectedType',
            );
            expect(
              find.byKey(ValueKey<String>('modal_${kind.wireKey}_root')),
              findsOneWidget,
              reason: '${kind.wireKey} 必须包含标准生产根键 modal_${kind.wireKey}_root',
            );
            final Widget mountedModalWidget =
                tester.widget(find.byType(expectedType));
            observedRuntimeWidgetTypes.add(mountedModalWidget.runtimeType);

            modalHost.closeModal();
            await tester.pumpAndSettle();
          }

          expect(observedRuntimeWidgetTypes, hasLength(16));
        },
      );

      testWidgets(
        'M2-P3 新点亮 6 类生产弹窗（#9/#10/#12/#13/#15/#16）在 360x780×3.0x 极限字阶零溢出、平板双栏 336pt Slide-Over 与双折痕 0px 跨越校验 + #9 openNonce 零残留',
        (WidgetTester tester) async {
          final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
            ..establishAuthenticatedSession(
              serverId: '127.0.0.1:8443',
              userId: 1,
              username: 'owner_user',
              groupId: 1,
              groupRole: GroupRole.owner,
              bookId: 101,
            );
          final AmountMaskCubit maskCubit = AmountMaskCubit();
          final BusinessModalHostCubit modalHost = BusinessModalHostCubit();
          final AppLockController appLock = AppLockController(
            secureVault: InMemorySecureVault(),
            legacyVerifierDriver: InMemoryLegacyVerifierDriver(),
          );
          addTearDown(() async {
            _resetTestViewport(tester);
            await appLock.close();
            await modalHost.close();
            await maskCubit.close();
            await scopeCubit.close();
          });

          const List<BusinessModalKind> m2p3Modals = <BusinessModalKind>[
            BusinessModalKind.dictForm,
            BusinessModalKind.dictHardDelete,
            BusinessModalKind.goodsLightbox,
            BusinessModalKind.importedBillsModal,
            BusinessModalKind.calendarDayDrawer,
            BusinessModalKind.includePolicy,
          ];

          // 1) 360x780 窄屏 × 3.0x AX5 极限字阶全 6 弹窗零溢出渲染
          _setTestViewport(tester, const Size(360.0, 780.0));
          await tester.pumpWidget(
            _wrapM2P3TestStage(
              activeScopeCubit: scopeCubit,
              amountMaskCubit: maskCubit,
              modalHostCubit: modalHost,
              scale: HigTypographyScale.ax3x,
              child: const SizedBox.expand(),
            ),
          );

          for (final BusinessModalKind kind in m2p3Modals) {
            modalHost.openModal(kind);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(
              find.byKey(ValueKey<String>('modal_${kind.wireKey}_root')),
              findsOneWidget,
            );
            modalHost.closeModal();
            await tester.pumpAndSettle();
          }

          // 2) #9 dict_form 连续两次打开：openNonce 强制重建全新空白表单且空名称禁用提交按钮
          await tester.pumpWidget(
            _wrapM2P3TestStage(
              activeScopeCubit: scopeCubit,
              amountMaskCubit: maskCubit,
              modalHostCubit: modalHost,
              child: const SizedBox.expand(),
            ),
          );
          modalHost.openModal(
            BusinessModalKind.dictForm,
            payload: const DictFormModalPayload(
              domain: DictionaryDomainKind.tag,
              bookId: 101,
            ),
          );
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const ValueKey<String>('dict_form_name_field')),
            '未保存临时草稿标签',
          );
          await tester.pump();
          expect(
            tester
                .widget<HigButton>(
                  find.byKey(const ValueKey<String>('dict_form_submit_btn')),
                )
                .onPressed,
            isNotNull,
          );

          modalHost.closeModal();
          await tester.pumpAndSettle();

          // 第二次重新打开新建：必须 100% 空白且提交按钮禁用
          modalHost.openModal(
            BusinessModalKind.dictForm,
            payload: const DictFormModalPayload(
              domain: DictionaryDomainKind.tag,
              bookId: 101,
            ),
          );
          await tester.pumpAndSettle();
          final TextField reopenedNameField = tester.widget<TextField>(
            find.byKey(const ValueKey<String>('dict_form_name_field')),
          );
          expect(reopenedNameField.controller?.text, isEmpty);
          expect(
            tester
                .widget<HigButton>(
                  find.byKey(const ValueKey<String>('dict_form_submit_btn')),
                )
                .onPressed,
            isNull,
          );
          modalHost.closeModal();
          await tester.pumpAndSettle();

          // 3) 平板双栏 (820x780)：#9 dict_form 与 #15 calendar_day_drawer 严格映射右侧 336pt Slide-Over
          _setTestViewport(tester, const Size(820.0, 780.0));
          await tester.pumpWidget(
            _wrapM2P3TestStage(
              activeScopeCubit: scopeCubit,
              amountMaskCubit: maskCubit,
              modalHostCubit: modalHost,
              child: const SizedBox.expand(),
            ),
          );
          for (final BusinessModalKind slideOverKind in <BusinessModalKind>[
            BusinessModalKind.dictForm,
            BusinessModalKind.calendarDayDrawer,
          ]) {
            modalHost.openModal(slideOverKind);
            await tester.pumpAndSettle();
            final Rect cardRect = tester.getRect(
              find.byKey(const ValueKey<String>('hig_adaptive_modal_card')),
            );
            expect(cardRect.width, closeTo(336.0, 0.5));
            expect(cardRect.right, closeTo(820.0, 0.5));
            modalHost.closeModal();
            await tester.pumpAndSettle();
          }

          // 4) 纵向双折痕展开屏 (840x780, 中轴 408..432 24pt 折痕)：包括 #12 全屏灯箱在内的全部弹窗 0px 跨越物理折痕！
          const Rect verticalHinge = Rect.fromLTWH(408.0, 0.0, 24.0, 780.0);
          _setTestViewport(
            tester,
            const Size(840.0, 780.0),
            displayFeatures: const <DisplayFeature>[
              DisplayFeature(
                bounds: verticalHinge,
                type: DisplayFeatureType.hinge,
                state: DisplayFeatureState.postureFlat,
              ),
            ],
          );
          await tester.pumpWidget(
            _wrapM2P3TestStage(
              activeScopeCubit: scopeCubit,
              amountMaskCubit: maskCubit,
              modalHostCubit: modalHost,
              appLockController: appLock,
              child: const SizedBox.expand(),
            ),
          );
          for (final BusinessModalKind kind in m2p3Modals) {
            modalHost.openModal(kind);
            await tester.pumpAndSettle();
            final Rect cardRect = tester.getRect(
              find.byKey(const ValueKey<String>('hig_adaptive_modal_card')),
            );
            expect(
              cardRect.overlaps(verticalHinge),
              isFalse,
              reason: '${kind.wireKey} 在纵向双折痕屏严禁跨越 24pt 折痕禁区 ($cardRect)',
            );
            modalHost.closeModal();
            await tester.pumpAndSettle();
          }

          // 5) 横向半折悬停态 (720x800, 388..412 横折痕)：全部弹窗锁定上半屏 <= 41%，0px 跨越横折痕！
          const Rect horizontalHinge = Rect.fromLTWH(0.0, 388.0, 720.0, 24.0);
          _setTestViewport(
            tester,
            const Size(720.0, 800.0),
            displayFeatures: const <DisplayFeature>[
              DisplayFeature(
                bounds: horizontalHinge,
                type: DisplayFeatureType.fold,
                state: DisplayFeatureState.postureHalfOpened,
              ),
            ],
          );
          await tester.pumpWidget(
            _wrapM2P3TestStage(
              activeScopeCubit: scopeCubit,
              amountMaskCubit: maskCubit,
              modalHostCubit: modalHost,
              appLockController: appLock,
              child: const SizedBox.expand(),
            ),
          );
          for (final BusinessModalKind kind in m2p3Modals) {
            modalHost.openModal(kind);
            await tester.pumpAndSettle();
            final Rect cardRect = tester.getRect(
              find.byKey(const ValueKey<String>('hig_adaptive_modal_card')),
            );
            expect(
              cardRect.overlaps(horizontalHinge),
              isFalse,
              reason: '${kind.wireKey} 在横向半折态严禁跨越横折痕 ($cardRect)',
            );
            expect(cardRect.height, lessThanOrEqualTo(800.0 * 0.41 + 0.5));
            modalHost.closeModal();
            await tester.pumpAndSettle();
          }
        },
      );
    },
  );

  group(
    'G-M2-04 (Suite 2) 四类字典全量 50 端点契约、parentId=-1 严格根节点、<=L3 封顶、保留祖先搜索、全量合并保 icon、VISITOR 0 发包与成员空值「未指定」门禁',
    () {
      test(
        '四类字典全量 50 个服务端端点（Category 11 + Tag 17 + Payee 13 + Member 9）路径、方法、bookId+recycleBin 显式传参及 parentId=-1 / L3 防越界全覆盖核验',
        () async {
          final _PinnedTlsHarness harness = await _startPinnedTlsHarness(
            onRequest: (HttpRequest req, Map<String, Object?> body) async {
              final String p = req.uri.path;
              if (p.endsWith('/getPage') || p.endsWith('/getListPage')) {
                _replyJson(
                  req,
                  data: const <String, Object?>{
                    'rows': <Object?>[],
                    'total': 0,
                  },
                );
                return;
              }
              if (p.endsWith('/getList') || p.endsWith('/getEnableList')) {
                _replyJson(req, data: const <Object?>[]);
                return;
              }
              _replyJson(req, data: true);
            },
          );
          addTearDown(harness.dispose);

          final DictionariesApiService svc = DictionariesApiService(
            apiClientProvider: () => harness.apiClient,
          );
          final OrthogonalRbacAuthorizer auth =
              harness.activeScopeCubit.authorizer;
          const int bId = 201;

          // ── 负向反例 1：尝试给根节点传非法 parentId = 0，必须 0 发包前置抛出 ValidationFailure ──
          await expectLater(
            () => svc.addCategory(
              command: const FortuneCategoryAddCommand(
                bookId: bId,
                categoryType: CategoryTypeEnum.expense,
                parentId: 0,
                categoryName: '非法零父级分类',
              ),
              authorizer: auth,
            ),
            throwsA(isA<ValidationFailure>()),
          );
          await expectLater(
            () => svc.addTag(
              command: const FortuneTagAddCommand(
                bookId: bId,
                parentId: 0,
                tagName: '非法零父级标签',
              ),
              authorizer: auth,
            ),
            throwsA(isA<ValidationFailure>()),
          );
          // ── 负向反例 2：尝试在 L3 节点（parentDepth = 3）下继续创建 L4 第 4 级，必须 0 发包拦截 ──
          await expectLater(
            () => svc.addCategory(
              command: const FortuneCategoryAddCommand(
                bookId: bId,
                categoryType: CategoryTypeEnum.expense,
                parentId: 33,
                categoryName: '越界第四级分类',
              ),
              authorizer: auth,
              parentDepth: 3,
            ),
            throwsA(isA<ValidationFailure>()),
          );
          expect(harness.recordedCalls, isEmpty);

          // ── 1) Category 全量 11 个独立端点 ──
          await svc.getCategoriesPage(
            bookId: bId,
            recycleBin: false,
            authorizer: auth,
          );
          await svc.getCategoriesTreeList(
            bookId: bId,
            recycleBin: false,
            authorizer: auth,
          );
          await svc.getCategoriesFlatListPage(
            bookId: bId,
            recycleBin: true,
            authorizer: auth,
          );
          await svc.getEnabledCategories(
            bookId: bId,
            authorizer: auth,
            billType: 1,
          );
          await svc.addCategory(
            command: const FortuneCategoryAddCommand(
              bookId: bId,
              categoryType: CategoryTypeEnum.expense,
              categoryName: '餐饮美食',
              icon: 'mdi:food-fork-drink',
            ),
            authorizer: auth,
          );
          await svc.modifyCategory(
            command: const FortuneCategoryModifyCommand(
              categoryId: 11,
              bookId: bId,
              categoryType: CategoryTypeEnum.expense,
              categoryName: '餐饮与零食',
              icon: 'mdi:food-fork-drink',
            ),
            authorizer: auth,
          );
          await svc.moveCategoryToRecycleBin(
            bookId: bId,
            categoryId: 11,
            authorizer: auth,
          );
          await svc.putCategoryBack(
            bookId: bId,
            categoryId: 11,
            authorizer: auth,
          );
          await svc.hardRemoveCategory(
            bookId: bId,
            categoryId: 11,
            authorizer: auth,
          );
          await svc.enableCategory(
            bookId: bId,
            categoryId: 11,
            authorizer: auth,
          );
          await svc.disableCategory(
            bookId: bId,
            categoryId: 11,
            authorizer: auth,
          );

          // ── 2) Tag 全量 17 个独立端点 ──
          await svc.getTagsPage(
            bookId: bId,
            recycleBin: false,
            authorizer: auth,
          );
          await svc.getTagsTreeList(
            bookId: bId,
            recycleBin: false,
            authorizer: auth,
          );
          await svc.getTagsFlatListPage(
            bookId: bId,
            recycleBin: true,
            authorizer: auth,
          );
          await svc.getEnabledTags(bookId: bId, authorizer: auth);
          await svc.addTag(
            command: const FortuneTagAddCommand(
              bookId: bId,
              tagName: '家庭日常',
              icon: 'mdi:tag-outline',
            ),
            authorizer: auth,
          );
          await svc.modifyTag(
            command: const FortuneTagModifyCommand(
              tagId: 21,
              bookId: bId,
              tagName: '家庭高频',
              icon: 'mdi:tag-outline',
            ),
            authorizer: auth,
          );
          await svc.moveTagToRecycleBin(
            bookId: bId,
            tagId: 21,
            authorizer: auth,
          );
          await svc.putTagBack(bookId: bId, tagId: 21, authorizer: auth);
          await svc.hardRemoveTag(bookId: bId, tagId: 21, authorizer: auth);
          await svc.setTagEnabled(
            bookId: bId,
            tagId: 21,
            enabled: true,
            authorizer: auth,
          );
          await svc.setTagEnabled(
            bookId: bId,
            tagId: 21,
            enabled: false,
            authorizer: auth,
          );
          await svc.setTagCanExpense(
            bookId: bId,
            tagId: 21,
            allowed: true,
            authorizer: auth,
          );
          await svc.setTagCanExpense(
            bookId: bId,
            tagId: 21,
            allowed: false,
            authorizer: auth,
          );
          await svc.setTagCanIncome(
            bookId: bId,
            tagId: 21,
            allowed: true,
            authorizer: auth,
          );
          await svc.setTagCanIncome(
            bookId: bId,
            tagId: 21,
            allowed: false,
            authorizer: auth,
          );
          await svc.setTagCanTransfer(
            bookId: bId,
            tagId: 21,
            allowed: true,
            authorizer: auth,
          );
          await svc.setTagCanTransfer(
            bookId: bId,
            tagId: 21,
            allowed: false,
            authorizer: auth,
          );

          // ── 3) Payee 全量 13 个独立端点 ──
          await svc.getPayeesPage(
            bookId: bId,
            recycleBin: false,
            authorizer: auth,
          );
          await svc.getEnabledPayees(bookId: bId, authorizer: auth);
          await svc.addPayee(
            command: const FortunePayeeAddCommand(
              bookId: bId,
              payeeName: '山姆会员商店',
              icon: 'mdi:storefront-outline',
            ),
            authorizer: auth,
          );
          await svc.modifyPayee(
            command: const FortunePayeeModifyCommand(
              payeeId: 31,
              bookId: bId,
              payeeName: '山姆超市',
              icon: 'mdi:storefront-outline',
            ),
            authorizer: auth,
          );
          await svc.movePayeeToRecycleBin(
            bookId: bId,
            payeeId: 31,
            authorizer: auth,
          );
          await svc.putPayeeBack(bookId: bId, payeeId: 31, authorizer: auth);
          await svc.hardRemovePayee(bookId: bId, payeeId: 31, authorizer: auth);
          await svc.setPayeeEnabled(
            bookId: bId,
            payeeId: 31,
            enabled: true,
            authorizer: auth,
          );
          await svc.setPayeeEnabled(
            bookId: bId,
            payeeId: 31,
            enabled: false,
            authorizer: auth,
          );
          await svc.setPayeeCanExpense(
            bookId: bId,
            payeeId: 31,
            allowed: true,
            authorizer: auth,
          );
          await svc.setPayeeCanExpense(
            bookId: bId,
            payeeId: 31,
            allowed: false,
            authorizer: auth,
          );
          await svc.setPayeeCanIncome(
            bookId: bId,
            payeeId: 31,
            allowed: true,
            authorizer: auth,
          );
          await svc.setPayeeCanIncome(
            bookId: bId,
            payeeId: 31,
            allowed: false,
            authorizer: auth,
          );

          // ── 4) Member 全量 9 个独立端点 ──
          await svc.getMembersPage(
            bookId: bId,
            recycleBin: false,
            authorizer: auth,
          );
          await svc.getEnabledMembers(bookId: bId, authorizer: auth);
          await svc.addMember(
            command: const FortuneMemberAddCommand(
              bookId: bId,
              memberName: '家庭主理人',
              icon: 'mdi:account-outline',
            ),
            authorizer: auth,
          );
          await svc.modifyMember(
            command: const FortuneMemberModifyCommand(
              memberId: 41,
              bookId: bId,
              memberName: '宝宝专属',
              icon: 'mdi:account-outline',
            ),
            authorizer: auth,
          );
          await svc.moveMemberToRecycleBin(
            bookId: bId,
            memberId: 41,
            authorizer: auth,
          );
          await svc.putMemberBack(bookId: bId, memberId: 41, authorizer: auth);
          await svc.hardRemoveMember(
            bookId: bId,
            memberId: 41,
            authorizer: auth,
          );
          await svc.setMemberEnabled(
            bookId: bId,
            memberId: 41,
            enabled: true,
            authorizer: auth,
          );
          await svc.setMemberEnabled(
            bookId: bId,
            memberId: 41,
            enabled: false,
            authorizer: auth,
          );

          // 精确核验 11 + 17 + 13 + 9 = 50 个互不重复服务端签名全部真实发出！
          expect(harness.recordedCalls, hasLength(50));
          expect(
            harness.recordedCalls
                .map((_RecordedHttpCall c) => c.signature)
                .toSet(),
            hasLength(50),
          );

          // 核验一级根节点 parentId 严格等于整型 -1（非 0、非 null）以及新建默认布尔值
          final _RecordedHttpCall catAddCall = harness.recordedCalls.firstWhere(
            (_RecordedHttpCall c) => c.signature == 'POST /fortune/category/add',
          );
          expect(catAddCall.body['parentId'], equals(-1));
          expect(catAddCall.body['categoryName'], equals('餐饮美食'));

          final _RecordedHttpCall tagAddCall = harness.recordedCalls.firstWhere(
            (_RecordedHttpCall c) => c.signature == 'POST /fortune/tag/add',
          );
          expect(tagAddCall.body['parentId'], equals(-1));
          expect(tagAddCall.body['tagName'], equals('家庭日常'));
          expect(tagAddCall.body['canExpense'], isTrue);
          expect(tagAddCall.body['canIncome'], isTrue);
          expect(tagAddCall.body['canTransfer'], isTrue);
          expect(tagAddCall.body['enable'], isTrue);

          final _RecordedHttpCall payeeAddCall =
              harness.recordedCalls.firstWhere(
            (_RecordedHttpCall c) => c.signature == 'POST /fortune/payee/add',
          );
          expect(payeeAddCall.body['payeeName'], equals('山姆会员商店'));
          expect(payeeAddCall.body['canExpense'], isTrue);
          expect(payeeAddCall.body['canIncome'], isTrue);
          expect(payeeAddCall.body['enable'], isTrue);

          // 核验全部 getPage / getList / getListPage 均显式携带 bookId 与布尔 recycleBin
          for (final _RecordedHttpCall call in harness.recordedCalls.where(
            (_RecordedHttpCall c) =>
                c.path.endsWith('/getPage') ||
                c.path.endsWith('/getList') ||
                c.path.endsWith('/getListPage'),
          )) {
            expect(call.queryParameters['bookId'], equals('201'));
            expect(
              <String>{'true', 'false'},
              contains(call.queryParameters['recycleBin']),
            );
          }
        },
      );

      testWidgets(
        'UI 端到端：可视化三级导轨树（L1 边框 + 2px 导轨 + 高密度折叠行 + 搜索完整面包屑）、关键词搜索保留祖先链、L3 隐藏新增子项、#9 编辑仅改名 100% 保留 icon、3.0x 窄屏零横溢、VISITOR 0 发包与成员空值「未指定」',
        (WidgetTester tester) async {
          Map<String, Object?>? capturedModifyCategoryBody;

          final _PinnedTlsHarness harness =
              await _runRealAsync<_PinnedTlsHarness>(
            tester,
            () => _startPinnedTlsHarness(
              onRequest: (HttpRequest req, Map<String, Object?> body) async {
                final String p = req.uri.path;
                final String? recycleParam = req.uri.queryParameters['recycleBin'];
                if (p == '/fortune/category/getList' && recycleParam == 'false') {
                  _replyJson(
                    req,
                    data: <Map<String, Object?>>[
                      <String, Object?>{
                        'categoryId': 1,
                        'bookId': 201,
                        'categoryType': 1,
                        'parentId': -1,
                        'categoryName': '餐饮美食',
                        'icon': 'mdi:food-fork-drink',
                        'sort': 1,
                        'enable': true,
                        'remark': '家庭餐饮预算',
                        'children': <Map<String, Object?>>[
                          <String, Object?>{
                            'categoryId': 2,
                            'bookId': 201,
                            'categoryType': 1,
                            'parentId': 1,
                            'categoryName': '日常三餐',
                            'icon': 'mdi:rice',
                            'sort': 1,
                            'enable': true,
                            'children': <Map<String, Object?>>[
                              <String, Object?>{
                                'categoryId': 3,
                                'bookId': 201,
                                'categoryType': 1,
                                'parentId': 2,
                                'categoryName': '工作午餐',
                                'icon': 'mdi:lunch',
                                'sort': 1,
                                'enable': true,
                              },
                            ],
                          },
                        ],
                      },
                    ],
                  );
                  return;
                }
                if (p == '/fortune/category/modify' && req.method == 'PUT') {
                  capturedModifyCategoryBody = body;
                  _replyJson(req, data: true);
                  return;
                }
                if (p.endsWith('/getPage') || p.endsWith('/getListPage')) {
                  _replyJson(
                    req,
                    data: const <String, Object?>{
                      'rows': <Object?>[],
                      'total': 0,
                    },
                  );
                  return;
                }
                _replyJson(req, data: const <Object?>[]);
              },
            ),
          );

          final DictionariesApiService svc = DictionariesApiService(
            apiClientProvider: () => harness.apiClient,
          );
          final DictionariesCubit cubit = DictionariesCubit(
            apiService: svc,
            activeScopeCubit: harness.activeScopeCubit,
            modalHostCubit: harness.modalHostCubit,
          );
          await _runRealAsync<Object>(tester, () async {
            await cubit.loadAllForActiveBook();
            return true;
          });

          await tester.pumpWidget(
            _wrapM2P3TestStage(
              activeScopeCubit: harness.activeScopeCubit,
              amountMaskCubit: harness.amountMaskCubit,
              modalHostCubit: harness.modalHostCubit,
              dictionariesCubit: cubit,
              child: DictionariesGovernanceView(cubit: cubit),
            ),
          );
          await tester.pumpAndSettle();

          // 1) UI-P7A 规格 4：初始进入分类树默认全部收起，点击「全部展开」后核验 L1 / L2 / L3 导轨，且 L3 硬隐藏“新增子项”
          expect(
            find.byKey(const ValueKey<String>('tree_guide_rail_category_2')),
            findsNothing,
          );
          await tester.tap(
            find.byKey(const ValueKey<String>('dict_toggle_expand_all_btn')),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('tree_guide_rail_category_2')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('tree_guide_rail_category_3')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('tree_add_child_category_1')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('tree_add_child_category_2')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('tree_add_child_category_3')),
            findsNothing,
            reason: 'L3 三级节点必须硬性移除/禁用继续新增 L4 子项入口',
          );

          // 2) 搜索 L3 关键词「工作午餐」：必须 100% 保留并展开 L1(餐饮美食) -> L2(日常三餐) -> L3(工作午餐) 完整祖先链并展示层级面包屑
          await tester.enterText(
            find.byKey(const ValueKey<String>('dict_search_field')),
            '工作午餐',
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('tree_node_card_category_1')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('tree_node_card_category_2')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('tree_node_card_category_3')),
            findsOneWidget,
          );
          expect(
            find.text('餐饮美食 / 日常三餐 / 工作午餐'),
            findsOneWidget,
          );
          await tester.enterText(
            find.byKey(const ValueKey<String>('dict_search_field')),
            '',
          );
          await tester.pumpAndSettle();

          // 3) 通过高密度行右侧更多操作 `⋯` 打开 #9 dict_form 编辑 L1「餐饮美食」：仅修改分类名称，提交 PUT /fortune/category/modify 必须 100% 原样回传 icon/sort/enable/remark/parentId=-1
          final Finder moreBtn1 =
              find.byKey(const ValueKey<String>('tree_more_category_1'));
          await tester.ensureVisible(moreBtn1);
          await tester.pumpAndSettle();
          await tester.tap(moreBtn1);
          await tester.pumpAndSettle();
          final Finder editBtn1 =
              find.byKey(const ValueKey<String>('tree_edit_category_1'));
          await tester.tap(editBtn1);
          await tester.pumpAndSettle();
          expect(find.byType(DictFormModal), findsOneWidget);
          // L3 节点不得出现在上级父节点候选集中，且拥有 L3 孙节点的 L1 父节点自身也只能挂在 -1 根节点
          await tester.tap(
            find.byKey(const ValueKey<String>('dict_form_parent_picker_row')),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('dict_form_parent_chip_3')),
            findsNothing,
          );
          await tester.tap(
            find.byKey(const ValueKey<String>('dict_form_parent_root_chip')),
          );
          await tester.pumpAndSettle();

          await tester.enterText(
            find.byKey(const ValueKey<String>('dict_form_name_field')),
            '餐饮与茶饮',
          );
          await tester.pump();
          final Finder submitBtn =
              find.byKey(const ValueKey<String>('dict_form_submit_btn'));
          await tester.ensureVisible(submitBtn);
          await tester.pumpAndSettle();
          await _triggerAndWaitRealSocket(
            tester,
            () => tester.tap(submitBtn),
            wait: const Duration(milliseconds: 220),
          );

          expect(capturedModifyCategoryBody, isNotNull);
          expect(capturedModifyCategoryBody!['categoryId'], equals(1));
          expect(capturedModifyCategoryBody!['parentId'], equals(-1));
          expect(capturedModifyCategoryBody!['categoryName'], equals('餐饮与茶饮'));
          expect(
            capturedModifyCategoryBody!['icon'],
            equals('mdi:food-fork-drink'),
            reason: '仅改名绝对不能将既有 icon 抹空为 null！',
          );
          expect(capturedModifyCategoryBody!['remark'], equals('家庭餐饮预算'));

          // 4) 切换 View 3.4 账本成员：验证空值恒显「未指定」契约提示与 BillPreviewItemDto 空值归一化
          await tester.tap(
            find.byKey(const ValueKey<String>('dict_center_tab_members')),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(
              const ValueKey<String>('member_unassigned_contract_banner'),
            ),
            findsOneWidget,
          );
          expect(find.textContaining('未指定'), findsWidgets);
          expect(
            BillPreviewItemDto(
              billId: 1,
              bookId: 201,
              title: '早餐',
              billType: 1,
              memberName: '   ',
            ).memberName,
            equals('未指定'),
          );

          // 5) 360x780 × 3.0x AX5 极限字阶下三级分类树自动收窄导轨缩进：展开全树后 0 横向溢出且三级节点完整挂载
          await tester.tap(
            find.byKey(const ValueKey<String>('dict_center_tab_categories')),
          );
          await tester.pumpAndSettle();
          await tester.tap(
            find.byKey(const ValueKey<String>('dict_toggle_expand_all_btn')),
          );
          await tester.pumpAndSettle();
          _setTestViewport(tester, const Size(360.0, 780.0));
          await tester.pumpWidget(
            _wrapM2P3TestStage(
              activeScopeCubit: harness.activeScopeCubit,
              amountMaskCubit: harness.amountMaskCubit,
              modalHostCubit: harness.modalHostCubit,
              dictionariesCubit: cubit,
              scale: HigTypographyScale.ax3x,
              child: DictionariesGovernanceView(cubit: cubit),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const ValueKey<String>('tree_node_card_category_3')),
            findsOneWidget,
          );
          _resetTestViewport(tester);

          await tester.pumpWidget(
            _wrapM2P3TestStage(
              activeScopeCubit: harness.activeScopeCubit,
              amountMaskCubit: harness.amountMaskCubit,
              modalHostCubit: harness.modalHostCubit,
              appLockController: harness.appLockController,
              dictionariesCubit: cubit,
              child: DictionariesGovernanceView(cubit: cubit),
            ),
          );
          await tester.pumpAndSettle();

          // 6) 切换为 VISITOR=3 只读角色（即使该账号拥有系统 *:*:* 权限！）：写按钮禁用灰且写调用 0 网络发包抛 RbacPermissionDeniedException
          await _runRealAsync<Object>(tester, () async {
            harness.activeScopeCubit.switchActiveBookScope(
              groupId: 1,
              groupRole: GroupRole.visitor,
              bookId: 201,
              baseCurrency: 'CNY',
            );
            await Future<void>.delayed(const Duration(milliseconds: 120));
            return true;
          });
          await tester.pumpAndSettle();

          final int callCountBeforeVisitorWrite = harness.recordedCalls.length;
          expect(
            tester
                .widget<HigButton>(
                  find.byKey(
                    const ValueKey<String>('dict_create_root_category_btn'),
                  ),
                )
                .onPressed,
            isNull,
          );
          expect(
            () => cubit.openCreateRootModal(
              domain: DictionaryDomainKind.category,
            ),
            throwsA(isA<RbacPermissionDeniedException>()),
          );
          expect(
            harness.recordedCalls.length,
            equals(callCountBeforeVisitorWrite),
            reason: 'VISITOR=3 越权写尝试网络发包数必须严格为 0',
          );

          await tester.pumpWidget(const SizedBox.shrink());
          await _runRealAsync<Object>(tester, () async {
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
    'G-M2-04 (Suite 3) 孤立回收站子树 100% 可见性（扁平 getListPage）与 L1 -> L2 -> L3 父到子串行 putBack 队列中途失败立即熔断门禁',
    () {
      testWidgets(
        '父节点正常在用仅 L2/L3 移入回收站时孤立回收子树 100% 可见；整棵 L1->L2->L3 串行恢复全成功；L2 返回 24005 冲突时立即中止（L3 putBack 请求数 == 0）并精准刷新部分恢复态',
        (WidgetTester tester) async {
          // 模拟服务端真实表状态：
          // 组 A（孤立回收子树）：10(L1 正常在用) -> 20(L2 回收站) -> 30(L3 回收站)
          // 组 B（全链串行成功）：100(L1 回收站) -> 200(L2 回收站) -> 300(L3 回收站)
          // 组 C（L2 24005 中途受阻）：101(L1 回收站) -> 201(L2 回收站，恢复时返 24005) -> 301(L3 回收站)
          final Map<int, Map<String, Object?>> serverCategoryRows =
              <int, Map<String, Object?>>{
            10: <String, Object?>{
              'categoryId': 10,
              'bookId': 201,
              'categoryType': 1,
              'parentId': -1,
              'categoryName': '居家物业',
              'recycleBin': false,
              'enable': true,
            },
            20: <String, Object?>{
              'categoryId': 20,
              'bookId': 201,
              'categoryType': 1,
              'parentId': 10,
              'categoryName': '水电燃气',
              'recycleBin': true,
              'enable': true,
            },
            30: <String, Object?>{
              'categoryId': 30,
              'bookId': 201,
              'categoryType': 1,
              'parentId': 20,
              'categoryName': '阶梯电费',
              'recycleBin': true,
              'enable': true,
            },
            100: <String, Object?>{
              'categoryId': 100,
              'bookId': 201,
              'categoryType': 1,
              'parentId': -1,
              'categoryName': '交通出行',
              'recycleBin': true,
              'enable': true,
            },
            200: <String, Object?>{
              'categoryId': 200,
              'bookId': 201,
              'categoryType': 1,
              'parentId': 100,
              'categoryName': '公共交通',
              'recycleBin': true,
              'enable': true,
            },
            300: <String, Object?>{
              'categoryId': 300,
              'bookId': 201,
              'categoryType': 1,
              'parentId': 200,
              'categoryName': '地铁通勤',
              'recycleBin': true,
              'enable': true,
            },
            101: <String, Object?>{
              'categoryId': 101,
              'bookId': 201,
              'categoryType': 1,
              'parentId': -1,
              'categoryName': '数码娱乐',
              'recycleBin': true,
              'enable': true,
            },
            201: <String, Object?>{
              'categoryId': 201,
              'bookId': 201,
              'categoryType': 1,
              'parentId': 101,
              'categoryName': '重名冲突二级类',
              'recycleBin': true,
              'enable': true,
            },
            301: <String, Object?>{
              'categoryId': 301,
              'bookId': 201,
              'categoryType': 1,
              'parentId': 201,
              'categoryName': '主机游戏订阅',
              'recycleBin': true,
              'enable': true,
            },
          };

          final List<int> putBackHitOrder = <int>[];

          final _PinnedTlsHarness harness =
              await _runRealAsync<_PinnedTlsHarness>(
            tester,
            () => _startPinnedTlsHarness(
              onRequest: (HttpRequest req, Map<String, Object?> body) async {
                final String p = req.uri.path;
                final String? recycleParam =
                    req.uri.queryParameters['recycleBin'];

                if (p == '/fortune/category/getList' &&
                    recycleParam == 'false') {
                  final List<Map<String, Object?>> activeRows =
                      serverCategoryRows.values
                          .where(
                            (Map<String, Object?> r) => r['recycleBin'] == false,
                          )
                          .toList(growable: false);
                  _replyJson(req, data: activeRows);
                  return;
                }

                // 模拟服务端真实差异：扁平 getListPage(recycleBin=true) 返回全部 recycleBin=true 行（含父级正常在用的孤立 L2/L3 节点 20、30）！
                if (p == '/fortune/category/getListPage' &&
                    recycleParam == 'true') {
                  final List<Map<String, Object?>> recycledRows =
                      serverCategoryRows.values
                          .where(
                            (Map<String, Object?> r) => r['recycleBin'] == true,
                          )
                          .toList(growable: false);
                  _replyJson(
                    req,
                    data: <String, Object?>{
                      'rows': recycledRows,
                      'total': recycledRows.length,
                    },
                  );
                  return;
                }

                final RegExp putBackRegex = RegExp(
                  r'^/fortune/category/201/(\d+)/putBack$',
                );
                final RegExpMatch? m = putBackRegex.firstMatch(p);
                if (m != null && req.method == 'PATCH') {
                  final int targetId = int.parse(m.group(1)!);
                  putBackHitOrder.add(targetId);
                  if (targetId == 201) {
                    _replyJson(
                      req,
                      code: 24005,
                      msg: '同级下已存在同名分类「重名冲突二级类」',
                    );
                    return;
                  }
                  serverCategoryRows[targetId]?['recycleBin'] = false;
                  _replyJson(req, data: true);
                  return;
                }

                if (p.endsWith('/getPage') || p.endsWith('/getListPage')) {
                  _replyJson(
                    req,
                    data: const <String, Object?>{
                      'rows': <Object?>[],
                      'total': 0,
                    },
                  );
                  return;
                }
                _replyJson(req, data: const <Object?>[]);
              },
            ),
          );

          final DictionariesCubit cubit = DictionariesCubit(
            apiService: DictionariesApiService(
              apiClientProvider: () => harness.apiClient,
            ),
            activeScopeCubit: harness.activeScopeCubit,
            modalHostCubit: harness.modalHostCubit,
          );

          await _runRealAsync<Object>(tester, () async {
            await cubit.loadAllForActiveBook();
            return true;
          });
          cubit.selectTab(DictionariesCenterTab.recycleBin);

          await tester.pumpWidget(
            _wrapM2P3TestStage(
              activeScopeCubit: harness.activeScopeCubit,
              amountMaskCubit: harness.amountMaskCubit,
              modalHostCubit: harness.modalHostCubit,
              dictionariesCubit: cubit,
              child: DictionariesGovernanceView(cubit: cubit),
            ),
          );
          await tester.pumpAndSettle();

          // ── 断言 1：父级 L1(10) 正常在用时，孤立回收子节点 L2(20) 与 L3(30) 100% 可见且面包屑完整！ ──
          expect(
            find.byKey(
              const ValueKey<String>('recycled_tree_card_category_20'),
            ),
            findsOneWidget,
          );
          expect(
            find.byKey(
              const ValueKey<String>('recycled_tree_card_category_30'),
            ),
            findsOneWidget,
          );
          final RecycledTreeEntryVo isolatedL2 = cubit
              .state.recycledCategoryEntries
              .firstWhere((RecycledTreeEntryVo e) => e.recordId == 20);
          expect(isolatedL2.isIsolatedRecycledSubtreeNode, isTrue);
          expect(isolatedL2.breadcrumbPath, equals('居家物业 / 水电燃气'));
          expect(isolatedL2.serialRestoreTotalCount, equals(1));

          // ── 断言 2：点击 L3(300)「地铁通勤」执行父→子串行恢复 -> 严格按 100 -> 200 -> 300 顺序串行发包全成功！ ──
          putBackHitOrder.clear();
          final RecycledTreeEntryVo target300 = cubit
              .state.recycledCategoryEntries
              .firstWhere((RecycledTreeEntryVo e) => e.recordId == 300);
          expect(target300.serialRestoreTotalCount, equals(3));

          final SerialPutBackReport okReport =
              await _runRealAsync<SerialPutBackReport>(
            tester,
            () => cubit.restoreRecycledTreeEntrySerial(target300),
          );
          await tester.pumpAndSettle();

          expect(okReport.allSucceeded, isTrue);
          expect(putBackHitOrder, equals(<int>[100, 200, 300]));

          // ── 断言 3：点击 L3(301)「主机游戏订阅」执行父→子串行恢复，L2(201) 返回 24005 失败 -> 立即中止！301 发包数严格为 0！ ──
          putBackHitOrder.clear();
          final RecycledTreeEntryVo target301 = cubit
              .state.recycledCategoryEntries
              .firstWhere((RecycledTreeEntryVo e) => e.recordId == 301);
          expect(target301.serialRestoreTotalCount, equals(3));

          final SerialPutBackReport partialReport =
              await _runRealAsync<SerialPutBackReport>(
            tester,
            () => cubit.restoreRecycledTreeEntrySerial(target301),
          );
          await tester.pumpAndSettle();

          // 核心门禁断言：仅发出了 [101, 201] 两次请求，L3(301) putBack 请求发包数严格为 0！
          expect(putBackHitOrder, equals(<int>[101, 201]));
          expect(putBackHitOrder.contains(301), isFalse);
          expect(partialReport.allSucceeded, isFalse);
          expect(partialReport.isPartialFailure, isTrue);
          expect(
            partialReport.restoredSteps
                .map((SerialPutBackStep s) => s.recordId)
                .toList(),
            equals(<int>[101]),
          );
          expect(partialReport.failedStep?.recordId, equals(201));
          expect(partialReport.failureBizCode, equals(24005));
          expect(
            partialReport.skippedSteps
                .map((SerialPutBackStep s) => s.recordId)
                .toList(),
            equals(<int>[301]),
          );

          // UI 已如实局部刷新：101 已回到活跃树不在回收站，201 与 301 仍保留在回收站，且横幅如实告知部分成功与阻塞原因（绝不虚报全成功）！
          expect(
            cubit.state.activeCategoriesFlat
                .any((FortuneCategoryVo c) => c.categoryId == 101),
            isTrue,
          );
          expect(
            find.byKey(
              const ValueKey<String>('recycled_tree_card_category_101'),
            ),
            findsNothing,
          );
          expect(
            find.byKey(
              const ValueKey<String>('recycled_tree_card_category_201'),
            ),
            findsOneWidget,
          );
          expect(
            find.byKey(
              const ValueKey<String>('recycled_tree_card_category_301'),
            ),
            findsOneWidget,
          );
          expect(cubit.state.isErrorFeedback, isTrue);
          expect(find.textContaining('同级下已存在同名分类'), findsOneWidget);

          await tester.pumpWidget(const SizedBox.shrink());
          await _runRealAsync<Object>(tester, () async {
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
    'G-M2-02 & G-M2-04 (Suite 4) 生产弹窗 #10/#12/#13(四态+5页封顶)/#15/#16 端到端契约与全局 hideAmounts 零泄漏门禁',
    () {
      testWidgets(
        '#12 goods_lightbox (PNG 缩放 + 损坏 Base64 零崩溃降级 + PDF 预览导出 + hideAmounts 脱敏) 与 #10 dict_hard_delete 物理删除闭环',
        (WidgetTester tester) async {
          int hardDeleteHitCount = 0;
          int pdfExportHitCount = 0;

          final _PinnedTlsHarness harness =
              await _runRealAsync<_PinnedTlsHarness>(
            tester,
            () => _startPinnedTlsHarness(
              onRequest: (HttpRequest req, Map<String, Object?> body) async {
                if (req.uri.path == '/fortune/tag/201/88/remove' &&
                    req.method == 'DELETE') {
                  hardDeleteHitCount += 1;
                  _replyJson(req, data: true);
                  return;
                }
                if (req.uri.path == '/fortune/goods/keeper/201/77/files' &&
                    req.method == 'GET') {
                  _replyJson(
                    req,
                    data: <Map<String, Object?>>[
                      <String, Object?>{
                        'fileId': 1,
                        'contentType': 'image/png',
                        'fileData': _kValid1x1PngBase64,
                        'size': 68,
                        'originalName': 'macbook_receipt.png',
                        'goodsKeeperId': 77,
                      },
                      <String, Object?>{
                        'fileId': 2,
                        'contentType': 'image/jpeg',
                        'fileData': '!!!CORRUPTED_NOT_BASE64@@@',
                        'size': 2048,
                        'originalName': 'damaged_nameplate.jpg',
                        'goodsKeeperId': 77,
                      },
                      <String, Object?>{
                        'fileId': 3,
                        'contentType': 'application/pdf',
                        'fileData': base64Encode(utf8.encode('%PDF-1.7 mock')),
                        'size': 4096,
                        'originalName': 'apple_care_invoice.pdf',
                        'goodsKeeperId': 77,
                      },
                    ],
                  );
                  return;
                }
                _replyJson(req, data: const <Object?>[]);
              },
            ),
          );

          final SemanticsHandle semanticsHandle = tester.ensureSemantics();
          final GoodsAttachmentsApiService attachSvc =
              GoodsAttachmentsApiService(
            apiClientProvider: () => harness.apiClient,
          );
          final DictionariesApiService dictSvc = DictionariesApiService(
            apiClientProvider: () => harness.apiClient,
          );

          await tester.pumpWidget(
            _wrapM2P3TestStage(
              activeScopeCubit: harness.activeScopeCubit,
              amountMaskCubit: harness.amountMaskCubit,
              modalHostCubit: harness.modalHostCubit,
              child: const SizedBox.expand(),
            ),
          );

          // 1) 打开 #12 goods_lightbox：从服务端拉取 3 件 FortuneFileVo（合法 PNG + 损坏 Base64 + PDF），并校验 14999.00 单价脱敏
          await _triggerAndWaitRealSocket(
            tester,
            () async {
              harness.modalHostCubit.openModal(
                BusinessModalKind.goodsLightbox,
                payload: GoodsLightboxModalPayload(
                  bookId: 201,
                  goodsKeeperId: 77,
                  subjectTitle: 'MacBook Pro 归物票据',
                  referenceAmount: DecimalMoney.parse('14999.00'),
                  onLoadAttachmentFiles: () =>
                      attachSvc.getGoodsKeeperFilesByBookAndKeeper(
                    bookId: 201,
                    keeperId: 77,
                    authorizer: harness.activeScopeCubit.authorizer,
                  ),
                  onExportPdfOrAttachment:
                      (FortuneFileVo file, Uint8List bytes) async {
                    pdfExportHitCount += 1;
                  },
                ),
              );
            },
          );

          // 第 1 页：合法 PNG 挂载 InteractiveViewer
          expect(find.text('第 1 / 3 件附件'), findsOneWidget);
          expect(
            find.byKey(
              const ValueKey<String>('goods_lightbox_interactive_viewer_1'),
            ),
            findsOneWidget,
          );

          // 开启 hideAmounts == true：单价 14,999.00 / 14999 在 Text 与 Semantics 中 100% 零泄漏！
          harness.amountMaskCubit.setHideAmounts(true);
          await tester.pumpAndSettle();
          final List<String> lightboxTexts =
              _extractVisibleRenderedStrings(tester);
          final List<String> lightboxSemantics = <String>[];
          _collectAllSemanticsStrings(
            tester.binding.rootPipelineOwner.semanticsOwner?.rootSemanticsNode,
            lightboxSemantics,
          );
          for (final String s in <String>[
            ...lightboxTexts,
            ...lightboxSemantics,
          ]) {
            expect(s.contains('14,999'), isFalse, reason: '泄漏明文单价: $s');
            expect(s.contains('14999'), isFalse, reason: '泄漏明文单价: $s');
          }
          harness.amountMaskCubit.setHideAmounts(false);
          await tester.pumpAndSettle();

          // 翻到第 2 页：损坏 Base64 优雅降级零崩溃
          await tester.tap(
            find.byKey(const ValueKey<String>('goods_lightbox_next_btn')),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            find.byKey(
              const ValueKey<String>('goods_lightbox_corrupted_fallback_2'),
            ),
            findsOneWidget,
          );

          // 翻到第 3 页：application/pdf 元信息卡片与导出触发
          await tester.tap(
            find.byKey(const ValueKey<String>('goods_lightbox_next_btn')),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('goods_lightbox_pdf_card_3')),
            findsOneWidget,
          );
          await tester.tap(
            find.byKey(const ValueKey<String>('goods_lightbox_export_pdf_btn')),
          );
          await tester.pumpAndSettle();
          expect(pdfExportHitCount, equals(1));

          harness.modalHostCubit.closeModal();
          await tester.pumpAndSettle();

          // 2) 打开 #10 dict_hard_delete 确认彻底删除标签 #88
          harness.modalHostCubit.openModal(
            BusinessModalKind.dictHardDelete,
            payload: DictHardDeleteModalPayload(
              domain: DictionaryDomainKind.tag,
              bookId: 201,
              recordId: 88,
              recordName: '废弃旧标签',
              recycledDescendantCount: 2,
              onConfirmHardDelete: ({
                required DictionaryDomainKind domain,
                required int bookId,
                required int recordId,
              }) =>
                  dictSvc.hardRemoveTag(
                bookId: bookId,
                tagId: recordId,
                authorizer: harness.activeScopeCubit.authorizer,
              ),
              onCompleted: harness.modalHostCubit.closeModal,
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(DictHardDeleteModal), findsOneWidget);
          final Finder hardDeleteConfirmBtn = find.byKey(
            const ValueKey<String>('dict_hard_delete_confirm_btn'),
          );
          await tester.ensureVisible(hardDeleteConfirmBtn);
          await tester.pumpAndSettle();
          await _triggerAndWaitRealSocket(
            tester,
            () => tester.tap(hardDeleteConfirmBtn),
          );
          expect(hardDeleteHitCount, equals(1));
          expect(harness.modalHostCubit.state.isOpen, isFalse);

          semanticsHandle.dispose();
          await _runRealAsync<Object>(tester, () async {
            await harness.dispose();
            return true;
          });
          await tester.pump(const Duration(milliseconds: 20));
        },
      );

      testWidgets(
        '#13 imported_bills_modal 四态完整覆盖（①骨架 ②M0-S6 精确全命中 ③旧节点 5 页×200 有界部分命中与未命中 #billId 披露 ④0 笔空态）、#15 calendar_day_drawer、#16 include_policy 与 hideAmounts 全遮蔽',
        (WidgetTester tester) async {
          int legacyScanHitPages = 0;

          final _PinnedTlsHarness harness =
              await _runRealAsync<_PinnedTlsHarness>(
            tester,
            () => _startPinnedTlsHarness(
              onRequest: (HttpRequest req, Map<String, Object?> body) async {
                final String p = req.uri.path;

                if (p == '/fortune/bill/getPage') {
                  final String? billIdsParam =
                      req.uri.queryParameters['billIds'];
                  final String? startParam =
                      req.uri.queryParameters['tradeTimeStart'];

                  // A. #13 M0-S6 billIds 精确批量查询
                  if (billIdsParam != null) {
                    _replyJson(
                      req,
                      data: <String, Object?>{
                        'rows': <Map<String, Object?>>[
                          <String, Object?>{
                            'billId': 501,
                            'bookId': 201,
                            'title': '跨境云主机订阅',
                            'billType': 1,
                            'amount': '88.50',
                            'convertedAmount': '640.25',
                            'currencyCode': 'USD',
                            'toCurrencyCode': 'CNY',
                            'accountName': '招行全币卡',
                            'categoryName': '数码办公 / 云服务',
                            'memberName': '',
                            'tradeTime': '2026-12-24 09:30:00',
                          },
                          <String, Object?>{
                            'billId': 502,
                            'bookId': 201,
                            'title': '技术稿费收入',
                            'billType': 2,
                            'amount': '3600.00',
                            'currencyCode': 'CNY',
                            'accountName': '工行储蓄卡',
                            'categoryName': '兼职副业',
                            'memberName': '船长',
                            'tradeTime': '2026-12-24 11:00:00',
                          },
                        ],
                        'total': 2,
                      },
                    );
                    return;
                  }

                  // B. #15 calendar_day_drawer 单日 2026-12-24 查询
                  if (startParam != null &&
                      startParam.startsWith('2026-12-24')) {
                    _replyJson(
                      req,
                      data: <String, Object?>{
                        'rows': <Map<String, Object?>>[
                          <String, Object?>{
                            'billId': 701,
                            'bookId': 201,
                            'title': '月度薪资入账',
                            'billType': 2,
                            'amount': '18500.00',
                            'currencyCode': 'CNY',
                            'accountName': '招行工资卡',
                            'categoryName': '职业薪资',
                            'memberName': null,
                            'tradeTime': '2026-12-24 10:00:00',
                            'include': true,
                          },
                          <String, Object?>{
                            'billId': 702,
                            'bookId': 201,
                            'title': '生鲜超市采购',
                            'billType': 1,
                            'amount': '426.80',
                            'currencyCode': 'CNY',
                            'accountName': '微信零钱',
                            'categoryName': '餐饮美食 / 生鲜果蔬',
                            'memberName': '',
                            'tradeTime': '2026-12-24 18:20:00',
                            'include': true,
                          },
                        ],
                        'total': 2,
                      },
                    );
                    return;
                  }

                  // C. #13 旧版无 M0-S6 节点有界分页扫描（模拟海量 2000 条历史数据：每页满 200 条，仅第 1 页含 #601，#699 在第 9 页超出 5 页上限）
                  legacyScanHitPages += 1;
                  final int pageNum =
                      int.tryParse(req.uri.queryParameters['pageNum'] ?? '1') ??
                          1;
                  final List<Map<String, Object?>> fake200Rows =
                      List<Map<String, Object?>>.generate(200, (int idx) {
                    final int fakeId = pageNum == 1 && idx == 0
                        ? 601
                        : (10000 + pageNum * 200 + idx);
                    return <String, Object?>{
                      'billId': fakeId,
                      'bookId': 201,
                      'title': '历史流水 #$fakeId',
                      'billType': 1,
                      'amount': '55.00',
                      'currencyCode': 'CNY',
                      'tradeTime': '2026-11-01 12:00:00',
                    };
                  });
                  _replyJson(
                    req,
                    data: <String, Object?>{
                      'rows': fake200Rows,
                      'total': 2400,
                    },
                  );
                  return;
                }

                // D. #16 include_policy 双端点契约
                if (p == '/fortune/include/getIncludePolicy') {
                  _replyJson(
                    req,
                    data: const <String, Object?>{
                      'excludeTransferFromExpense': true,
                      'excludeLoanFromExpense': true,
                      'includeUnconfirmed': false,
                    },
                  );
                  return;
                }
                if (p == '/fortune/include/getDisplayConfig') {
                  _replyJson(req, data: 'false');
                  return;
                }

                _replyJson(req, data: const <Object?>[]);
              },
            ),
          );

          final SemanticsHandle semanticsHandle = tester.ensureSemantics();
          final ImportedBillsResolutionService importSvc =
              ImportedBillsResolutionService(
            apiClientProvider: () => harness.apiClient,
          );
          final StatsInsightsModalsApiService statsSvc =
              StatsInsightsModalsApiService(
            apiClientProvider: () => harness.apiClient,
          );

          await tester.pumpWidget(
            _wrapM2P3TestStage(
              activeScopeCubit: harness.activeScopeCubit,
              amountMaskCubit: harness.amountMaskCubit,
              modalHostCubit: harness.modalHostCubit,
              child: const SizedBox.expand(),
            ),
          );

          // ── 1) #13 状态 ①：骨架加载态 ──
          harness.modalHostCubit.openModal(
            BusinessModalKind.importedBillsModal,
            payload: const ImportedBillsModalPayload(
              bookId: 201,
              importedBillIds: <int>[501, 502],
              initialLoadingSkeleton: true,
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(
              const ValueKey<String>('imported_bills_state_loading_skeleton'),
            ),
            findsOneWidget,
          );

          // ── 2) #13 状态 ④：0 笔入账空态 ──
          harness.modalHostCubit.openModal(
            BusinessModalKind.importedBillsModal,
            payload: const ImportedBillsModalPayload(
              bookId: 201,
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(
              const ValueKey<String>('imported_bills_state_empty_zero'),
            ),
            findsOneWidget,
          );

          // ── 3) #13 状态 ②：M0-S6 billIds 精确全命中列表 + hideAmounts 原币/折算本位币 100% 全脱敏 ──
          await _triggerAndWaitRealSocket(
            tester,
            () async {
              harness.modalHostCubit.openModal(
                BusinessModalKind.importedBillsModal,
                payload: ImportedBillsModalPayload(
                  bookId: 201,
                  importedBillIds: const <int>[501, 502],
                  onResolveImportedBills: ({
                    required int bookId,
                    required List<int> billIds,
                    required bool supportsBatchBillIdsFilter,
                    required String baseCurrency,
                  }) =>
                      importSvc.resolveImportedBills(
                    bookId: bookId,
                    billIds: billIds,
                    authorizer: harness.activeScopeCubit.authorizer,
                    supportsBatchBillIdsFilter: supportsBatchBillIdsFilter,
                    baseCurrency: baseCurrency,
                  ),
                ),
              );
            },
          );
          expect(
            find.byKey(
              const ValueKey<String>('imported_bills_state_exact_full_match'),
            ),
            findsOneWidget,
          );
          expect(find.textContaining('成员：未指定'), findsOneWidget);

          harness.amountMaskCubit.setHideAmounts(true);
          await tester.pumpAndSettle();
          final List<String> importMaskedStrings = <String>[
            ..._extractVisibleRenderedStrings(tester),
          ];
          _collectAllSemanticsStrings(
            tester.binding.rootPipelineOwner.semanticsOwner?.rootSemanticsNode,
            importMaskedStrings,
          );
          for (final String s in importMaskedStrings) {
            expect(s.contains('88.50'), isFalse, reason: '原币金额未遮蔽: $s');
            expect(s.contains('640.25'), isFalse, reason: '折算本位币未遮蔽: $s');
            expect(s.contains('3,600'), isFalse, reason: '收入金额未遮蔽: $s');
          }
          harness.amountMaskCubit.setHideAmounts(false);
          await tester.pumpAndSettle();

          // ── 4) #13 状态 ③：旧版节点 supportsBatchBillIdsFilter=false 严格 <=5 页有界扫描并透明披露 #699 ──
          await _triggerAndWaitRealSocket(
            tester,
            () async {
              harness.modalHostCubit.openModal(
                BusinessModalKind.importedBillsModal,
                payload: ImportedBillsModalPayload(
                  bookId: 201,
                  importedBillIds: const <int>[601, 699],
                  supportsBatchBillIdsFilter: false,
                  onResolveImportedBills: ({
                    required int bookId,
                    required List<int> billIds,
                    required bool supportsBatchBillIdsFilter,
                    required String baseCurrency,
                  }) =>
                      importSvc.resolveImportedBills(
                    bookId: bookId,
                    billIds: billIds,
                    authorizer: harness.activeScopeCubit.authorizer,
                    supportsBatchBillIdsFilter: supportsBatchBillIdsFilter,
                    baseCurrency: baseCurrency,
                  ),
                ),
              );
            },
            wait: const Duration(milliseconds: 250),
          );
          expect(
            legacyScanHitPages,
            equals(5),
            reason: '旧节点有界降级扫描最多只允许请求 5 页（5 × 200 = 1000 条硬封顶）',
          );
          expect(
            find.byKey(
              const ValueKey<String>('imported_bills_state_legacy_partial'),
            ),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('imported_unmatched_chip_699')),
            findsOneWidget,
          );

          // ── 5) #15 calendar_day_drawer 单日明细 + 当日汇总 + hideAmounts 全遮蔽（Text & Semantics） ──
          await _triggerAndWaitRealSocket(
            tester,
            () async {
              harness.modalHostCubit.openModal(
                BusinessModalKind.calendarDayDrawer,
                payload: CalendarDayDrawerModalPayload(
                  bookId: 201,
                  dateText: '2026-12-24',
                  onLoadDayBills: ({
                    required int bookId,
                    required String dateText,
                    required String baseCurrency,
                  }) =>
                      statsSvc.fetchCalendarDayBills(
                    bookId: bookId,
                    dateText: dateText,
                    authorizer: harness.activeScopeCubit.authorizer,
                    baseCurrency: baseCurrency,
                  ),
                ),
              );
            },
          );
          expect(find.byType(CalendarDayDrawerModal), findsOneWidget);
          expect(find.text('2026-12-24 收支明细'), findsOneWidget);
          expect(find.textContaining('成员：未指定'), findsNWidgets(2));

          harness.amountMaskCubit.setHideAmounts(true);
          await tester.pumpAndSettle();
          final List<String> drawerMaskedStrings = <String>[
            ..._extractVisibleRenderedStrings(tester),
          ];
          _collectAllSemanticsStrings(
            tester.binding.rootPipelineOwner.semanticsOwner?.rootSemanticsNode,
            drawerMaskedStrings,
          );
          for (final String s in drawerMaskedStrings) {
            expect(s.contains('18,500'), isFalse, reason: '日历流入未遮蔽: $s');
            expect(s.contains('426.80'), isFalse, reason: '日历流出未遮蔽: $s');
            expect(s.contains('18,073.20'), isFalse, reason: '日历净额未遮蔽: $s');
          }
          harness.amountMaskCubit.setHideAmounts(false);
          await tester.pumpAndSettle();

          // ── 6) #16 include_policy 真实解析 /getIncludePolicy 与 /getDisplayConfig ("false") ──
          await _triggerAndWaitRealSocket(
            tester,
            () async {
              harness.modalHostCubit.openModal(
                BusinessModalKind.includePolicy,
                payload: IncludePolicyModalPayload(
                  onLoadPolicySnapshot: () =>
                      statsSvc.fetchIncludePolicyAndDisplayConfig(
                    authorizer: harness.activeScopeCubit.authorizer,
                  ),
                ),
              );
            },
          );
          expect(find.byType(IncludePolicyModal), findsOneWidget);
          expect(
            find.textContaining('首页默认隐藏金额'),
            findsOneWidget,
          );
          expect(
            find.byKey(
              const ValueKey<String>('include_rule_exclude_transfer'),
            ),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('include_rule_exclude_loan')),
            findsOneWidget,
          );
          expect(
            find.byKey(
              const ValueKey<String>('include_rule_include_unconfirmed'),
            ),
            findsOneWidget,
          );

          semanticsHandle.dispose();
          await _runRealAsync<Object>(tester, () async {
            await harness.dispose();
            return true;
          });
          await tester.pump(const Duration(milliseconds: 20));
        },
      );
    },
  );
}

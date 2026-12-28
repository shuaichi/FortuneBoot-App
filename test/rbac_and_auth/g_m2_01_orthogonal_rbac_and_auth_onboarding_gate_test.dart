import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/modals/business_modal_dispatcher.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/auth_onboarding/auth_onboarding.dart';
import 'package:fortuneboot/features/currencies/currencies.dart';
import 'package:fortuneboot/features/settings_diagnostics/settings_diagnostics.dart';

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

const String _kRsaBareBase64Pub =
    'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAriZVDS9i/C2bz84EWFoA'
    'Ksda6K4fC30nsYrMKYPoQveyiLq3y7kRvFqyqXir8H7mvXqjK5m5knek/ikP3SnE'
    'sqlxrTLvT//h1raUjzNyGlxkYH4EZOEwfvzh/Y9LPWkdaMnlDhVKoHRPi1mzZzIy'
    'Lg80dPNSoC/aws/EtzHojefUoVBDzA+58n3z4K7rH2R2uLalVNfEIG+hD59ehJP1'
    'VZFBKzHXEJ/rQCMqEYZ8AS+2hPboph74quMJP7NcASec3RnGvJWzOutCSeINfkCQ'
    'C1588C4GEVIA/ASMflEcgz53slo5yGvJ0gpZwGQQSSEl9nLGAm+lhpKsPkD6Cmao'
    'yQIDAQAB';

const String _kRsaPrivPem = '''
-----BEGIN PRIVATE KEY-----
MIIEvQIBADANBgkqhkiG9w0BAQEFAASCBKcwggSjAgEAAoIBAQCuJlUNL2L8LZvP
zgRYWgAqx1rorh8LfSexiswpg+hC97KIurfLuRG8WrKpeKvwfua9eqMrmbmSd6T+
KQ/dKcSyqXGtMu9P/+HWtpSPM3IaXGRgfgRk4TB+/OH9j0s9aR1oyeUOFUqgdE+L
WbNnMjIuDzR081KgL9rCz8S3MeiN59ShUEPMD7nyffPgrusfZHa4tqVU18Qgb6EP
n16Ek/VVkUErMdcQn+tAIyoRhnwBL7aE9uimHviq4wk/s1wBJ5zdGca8lbM660JJ
4g1+QJALXnzwLgYRUgD8BIx+URyDPneyWjnIa8nSClnAZBBJISX2csYCb6WGkqw+
QPoKZqjJAgMBAAECggEADeeyonxg93NpfaoHT8n+jxaJjDWcS022yybNeW0hBk6C
e1yz9eN05pNesPMZK3k+fEJGtWGvXwyy6GD9SsfzKYl9BvrKVUVq/Lq/BEDJK2YA
KnI1cJvzGYNLRMnZv0ay2fNGQ53F7nzgUxHvpghB2HVPV3KMQOJr9w0hjw0VnVWT
ppxFPWFmRHZ+k3QS0Il5CNJ7pDU+Uhy1XKaWp+QT3oaCqL/nQNWzA8tN6MU/K40k
VvZk6MmIX8q/C2MOJCDJJ+kmrD+yrSPzCar+OEL6aK5wo+s3XbZK/S9Bpv8RmbJ3
dUedsFeyuWemZ9E+T0HbSjHOBfdpViThQ33jRaslrwKBgQDuxvBwCEP3GjG4wt44
QEmpx5kbxNSMOY0CyU+h3XQaCckPEtIPC8F+ZA7+4Fvom68oSeasorckqNmGHrWA
iO9EfnboYT+v4sVUcbR0qADCWBE6Z0i30aVO6x4/0cC8yznvJynV92HKSJmUmTOe
6woVwI85UIVlihXnM0nPzhjNMwKBgQC6tgmRp+VAFV9AYMxbJBpjrh/KHzZn0d0b
j/MQW/HO9Fs6v/P1FsCKlH2PmbzB2XsMjuVaPw1ldhUEUR4i3snTL8MezMiyn3yF
LbM/uK696DnxybdQNYgmNSeu9DMAdHYjf/U0QiTP8GLtJfeQoOraGbSKk/x3eBge
EhOCrObaEwKBgC0hduKF/WqgDdPRKTVSmVm4uyyveEkEu61SJXX/qGkfflwV/5QO
ccUU3my4NUby3hlsVmg83QbVzz91YHLp7udwS8NCVkpFP2zljOkbtAEHqkHysaDk
xCz1baM8XwSQGOQl79dcSaR1MmoOxt37qM1RtwBrQrtdbSRk4kefubpXAoGAAuFa
BnAznih2PrT/kgxdh9ogzWpr2XAoXAt9cWwpr8qfOanKZqaCM+EUismRWuAzAL+X
lCvS1hTbQCTMNTeAn4xmEyyPkAnbzuYklMARmgZiFnPJKyiYQBaj1RQZUVF6nROV
Qcgfb0HDFOt4BTgmR1UMLvMXevRUUupueJ6YNRcCgYEAg0H1ULJRugN2GEvmEIk8
AjUYyc9SrssoVyixdSUUaB5NvD4Gm9GKn8nZBdGlptr2RRfsAXt+H6dul3zKhON5
8AtxVHB9D2mIOfBovLCmgOSr6byMoWP3fVeaBCt6aHToyGATVLwGmYJEbKzZnxEi
eiLu+bFu0YKQsDaibVTh0CE=
-----END PRIVATE KEY-----
''';

/// 1x1 合法透明 PNG Base64，避免测试渲染图形验证码时发生图片解码报错。
const String _kTiny1x1PngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';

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
  String tag = 'm2p1',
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

Future<Map<String, Object?>> _readJsonBody(HttpRequest req) async {
  final String text = await utf8.decoder.bind(req).join();
  if (text.trim().isEmpty) {
    return const <String, Object?>{};
  }
  final Object? decoded = jsonDecode(text);
  if (decoded is Map) {
    return decoded.map(
      (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
    );
  }
  return const <String, Object?>{};
}

/// 可控虚拟定时器调度器，用于确定性捕获 `5.25s` 6 拍轮询与 `8s` 验证码退避的每一次定时时长与句柄销毁状态。
class _DeterministicTimerHarness {
  final List<_ScheduledFakeTimer> timers = <_ScheduledFakeTimer>[];
  final List<Duration> recordedDelays = <Duration>[];

  Timer createTimer(Duration duration, void Function() callback) {
    recordedDelays.add(duration);
    final _ScheduledFakeTimer timer = _ScheduledFakeTimer(
      duration: duration,
      callback: callback,
    );
    timers.add(timer);
    return timer;
  }

  _ScheduledFakeTimer? get nextActiveTimer {
    for (final _ScheduledFakeTimer t in timers) {
      if (t.isActive) {
        return t;
      }
    }
    return null;
  }

  int get activeTimerCount =>
      timers.where((_ScheduledFakeTimer t) => t.isActive).length;

  void fireNextActiveTimer() {
    final _ScheduledFakeTimer? target = nextActiveTimer;
    if (target != null) {
      target.fire();
    }
  }
}

class _ScheduledFakeTimer implements Timer {
  _ScheduledFakeTimer({
    required this.duration,
    required void Function() callback,
  }) : _callback = callback;

  final Duration duration;
  final void Function() _callback;
  bool _active = true;
  int _tick = 0;

  @override
  bool get isActive => _active;

  @override
  int get tick => _tick;

  void fire() {
    if (!_active) {
      return;
    }
    _active = false;
    _tick += 1;
    _callback();
  }

  @override
  void cancel() {
    _active = false;
  }
}

class _RecordingDocumentExportPort implements DocumentExportPort {
  final List<DocumentExportRequest> capturedRequests =
      <DocumentExportRequest>[];

  @override
  Future<DocumentExportResult> exportOrShareDocument(
    DocumentExportRequest request,
  ) async {
    capturedRequests.add(request);
    return DocumentExportResult(
      outcome: DocumentExportOutcome.exported,
      targetUriOrPath: '/sandbox/exported/${request.suggestedFileName}',
    );
  }
}

class _SpyBiometricPort implements BiometricPort {
  @override
  Future<BiometricCapabilitySnapshot> probeCapability() async {
    return BiometricCapabilitySnapshot.unsupported;
  }

  @override
  Future<BiometricAuthOutcome> authenticateSingleFlight({
    required String localizedReason,
    Duration timeout = const Duration(seconds: 30),
  }) async =>
      BiometricAuthOutcome.hardwareUnavailable;
}

/// 包装受测子组件的统一主题、作用域、金额掩码与 16 弹窗调度宿主。
Widget _wrapTestStage({
  required Widget child,
  required ActiveScopeCubit activeScopeCubit,
  required AmountMaskCubit amountMaskCubit,
  required BusinessModalHostCubit modalHostCubit,
  AppLockController? appLockController,
  PostureMetrics? posture,
  PasswordChangeModalPayload? defaultPasswordChangePayload,
  double textScale = 1.0,
}) {
  final PostureMetrics effectivePosture = posture ??
      PostureMetrics.resolve(
        viewportSize: const Size(390.0, 844.0),
      );

  Widget body = Stack(
    children: <Widget>[
      Positioned.fill(child: child),
      BusinessModalDispatcher(
        posture: effectivePosture,
        defaultPasswordChangePayload: defaultPasswordChangePayload,
      ),
    ],
  );

  if (appLockController != null) {
    body = BlocProvider<AppLockController>.value(
      value: appLockController,
      child: body,
    );
  }

  return MultiBlocProvider(
    providers: <BlocProvider<StateStreamableSource<Object?>>>[
      BlocProvider<ActiveScopeCubit>.value(value: activeScopeCubit),
      BlocProvider<AmountMaskCubit>.value(value: amountMaskCubit),
      BlocProvider<BusinessModalHostCubit>.value(value: modalHostCubit),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildFortuneThemeData(
        brightness: Brightness.light,
      ),
      builder: (BuildContext context, Widget? navigatorChild) {
        final MediaQueryData mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(body: navigatorChild ?? const SizedBox.shrink()),
        );
      },
      home: body,
    ),
  );
}

/// 递归收集整棵渲染树上所有可见 `Text`、`RichText` 与 `Semantics` 文本串（用于零数值泄漏硬核扫描）。
List<String> _collectAllRenderedTextAndSemantics(WidgetTester tester) {
  final List<String> collected = <String>[];
  for (final Widget w in tester.allWidgets) {
    if (w is Text) {
      if (w.data != null && w.data!.isNotEmpty) {
        collected.add(w.data!);
      }
      if (w.textSpan != null) {
        collected.add(w.textSpan!.toPlainText());
      }
    } else if (w is RichText) {
      collected.add(w.text.toPlainText());
    } else if (w is EditableText) {
      if (w.controller.value.text.isNotEmpty) {
        collected.add(w.controller.value.text);
      }
    } else if (w is Semantics) {
      final String? label = w.properties.label;
      final String? value = w.properties.value;
      if (label != null && label.isNotEmpty) {
        collected.add(label);
      }
      if (value != null && value.isNotEmpty) {
        collected.add(value);
      }
    }
  }

  void walkSemantics(SemanticsNode? node) {
    if (node == null) {
      return;
    }
    if (node.label.isNotEmpty) {
      collected.add(node.label);
    }
    if (node.value.isNotEmpty) {
      collected.add(node.value);
    }
    node.visitChildren((SemanticsNode child) {
      walkSemantics(child);
      return true;
    });
  }

  for (final RenderView rv in tester.binding.renderViews) {
    walkSemantics(rv.debugSemantics);
  }
  return collected;
}

class _TestNetworkBundle {
  _TestNetworkBundle({
    required this.vault,
    required this.prefsDriver,
    required this.verifierDriver,
    required this.ohosDriver,
    required this.ohosBridge,
    required this.pinStore,
    required this.clockTracker,
    required this.tlsFactory,
    required this.sessionVault,
    required this.outboxStore,
    required this.activeScopeCubit,
    required this.amountMaskCubit,
    required this.modalHostCubit,
    required this.ringLogger,
    required this.exportPort,
  });

  final InMemorySecureVault vault;
  final InMemoryLegacyPreferencesDriver prefsDriver;
  final InMemoryLegacyVerifierDriver verifierDriver;
  final InMemoryOhosWidgetNativeDriver ohosDriver;
  final OhosDesktopSnapshotBridge ohosBridge;
  final TrustedCertFingerprintStore pinStore;
  final TrustedServerClockTracker clockTracker;
  final TofuTlsHttpClientFactory tlsFactory;
  final ActiveSessionVault sessionVault;
  final ServerRevocationOutboxStore outboxStore;
  final ActiveScopeCubit activeScopeCubit;
  final AmountMaskCubit amountMaskCubit;
  final BusinessModalHostCubit modalHostCubit;
  final SanitizedRingLogger ringLogger;
  final _RecordingDocumentExportPort exportPort;

  final List<FortuneApiClient> _clients = <FortuneApiClient>[];

  FortuneApiClient clientFor(ServerOriginKey origin) {
    final FortuneApiClient c = FortuneApiClient(
      origin: origin,
      tlsClientFactory: tlsFactory,
      activeSessionVault: sessionVault,
      outboxStore: outboxStore,
      clockTracker: clockTracker,
      scopeReader: activeScopeCubit,
    );
    _clients.add(c);
    return c;
  }

  Future<void> dispose() async {
    for (final FortuneApiClient c in _clients) {
      c.close(force: true);
    }
    await modalHostCubit.close();
    await amountMaskCubit.close();
    await activeScopeCubit.close();
    await sessionVault.dispose();
  }
}

_TestNetworkBundle _createTestNetworkBundle() {
  final InMemorySecureVault vault = InMemorySecureVault();
  final InMemoryLegacyPreferencesDriver prefsDriver =
      InMemoryLegacyPreferencesDriver();
  final InMemoryLegacyVerifierDriver verifierDriver =
      InMemoryLegacyVerifierDriver();
  final InMemoryOhosWidgetNativeDriver ohosDriver =
      InMemoryOhosWidgetNativeDriver();
  final OhosDesktopSnapshotBridge ohosBridge = OhosDesktopSnapshotBridge(
    driver: ohosDriver,
    isOhosPlatformOverride: true,
  );
  final SanitizedRingLogger ringLogger = SanitizedRingLogger();
  final TrustedCertFingerprintStore pinStore = TrustedCertFingerprintStore(
    secureVault: vault,
  );
  final TrustedServerClockTracker clockTracker = TrustedServerClockTracker();
  final TofuTlsHttpClientFactory tlsFactory = TofuTlsHttpClientFactory(
    pinStore: pinStore,
  );
  final ActiveSessionVault sessionVault = ActiveSessionVault(
    secureVault: vault,
  );
  final ServerRevocationOutboxStore outboxStore = ServerRevocationOutboxStore(
    secureVault: vault,
    tlsClientFactory: tlsFactory,
    clockTracker: clockTracker,
  );
  return _TestNetworkBundle(
    vault: vault,
    prefsDriver: prefsDriver,
    verifierDriver: verifierDriver,
    ohosDriver: ohosDriver,
    ohosBridge: ohosBridge,
    pinStore: pinStore,
    clockTracker: clockTracker,
    tlsFactory: tlsFactory,
    sessionVault: sessionVault,
    outboxStore: outboxStore,
    activeScopeCubit: ActiveScopeCubit(),
    amountMaskCubit: AmountMaskCubit(),
    modalHostCubit: BusinessModalHostCubit(),
    ringLogger: ringLogger,
    exportPort: _RecordingDocumentExportPort(),
  );
}

void main() {
  setUp(() {
    HttpOverrides.global = null;
  });

  group('G-M2-01 (Suite 1) 四级正交 RBAC 权限矩阵、汇率 *:*:* 门控与双独立日志权限点零越权门禁', () {
    test('6 组笛卡尔积正交矩阵全量断言：系统权限维与分组/账本角色维 100% 正交解耦，零 *:*:* 跨组越权', () {
      // ① 普通系统角色 + 当前分组 OWNER(1)
      final OrthogonalRbacAuthorizer normalGroupOwner = OrthogonalRbacAuthorizer(
        currentUser: CurrentLoginUserDto(
          userInfo: const UserDto(
            userId: 102,
            roleId: 2,
            roleName: '普通成员',
            username: 'alice',
            nickname: 'Alice',
          ),
          roleKey: 'common',
          permissions: const <String>{},
        ),
        activeGroupRole: GroupRole.owner,
      );
      expect(normalGroupOwner.isAuthenticated, isTrue);
      expect(normalGroupOwner.isBuiltInSuperAdmin, isFalse);
      expect(normalGroupOwner.canSelfDeleteAccount, isTrue);
      expect(normalGroupOwner.hasWildcardSystemPermission, isFalse);
      expect(normalGroupOwner.canRefreshGlobalCurrencyRates, isFalse);
      expect(normalGroupOwner.canReadLoginLogs, isFalse);
      expect(normalGroupOwner.canReadOperationLogs, isFalse);
      expect(normalGroupOwner.canCreateOwnGroup, isTrue);
      expect(normalGroupOwner.groupCapabilities.groupOwnerPermission, isTrue);
      expect(
        normalGroupOwner.groupCapabilities.canModifyOrToggleOrDeleteGroup,
        isTrue,
      );
      expect(
        normalGroupOwner.groupCapabilities.canInviteOrRemoveGroupMember,
        isTrue,
      );
      expect(normalGroupOwner.groupCapabilities.groupActorPermission, isTrue);
      expect(normalGroupOwner.bookCapabilities.bookActorPermission, isTrue);
      expect(
        normalGroupOwner.requireCanRefreshGlobalCurrencyRates,
        throwsA(isA<RbacPermissionDeniedException>()),
      );

      // ② 自定义角色持系统 *:*:*（非内置超管） + 当前分组 ACTOR(2)
      final OrthogonalRbacAuthorizer customOpsInActorGroup =
          OrthogonalRbacAuthorizer(
        currentUser: CurrentLoginUserDto(
          userInfo: const UserDto(
            userId: 99,
            roleId: 8,
            roleName: '平台运维',
            username: 'ops_lead',
          ),
          roleKey: 'custom_ops',
          permissions: const <String>{'*:*:*'},
        ),
        activeGroupRole: GroupRole.actor,
      );
      expect(customOpsInActorGroup.isBuiltInSuperAdmin, isFalse);
      expect(customOpsInActorGroup.canSelfDeleteAccount, isTrue);
      expect(customOpsInActorGroup.hasWildcardSystemPermission, isTrue);
      expect(customOpsInActorGroup.canRefreshGlobalCurrencyRates, isTrue);
      expect(customOpsInActorGroup.canReadLoginLogs, isTrue);
      expect(customOpsInActorGroup.canReadOperationLogs, isTrue);
      // 核心红线：即使持 *:*:*，在 ACTOR(2) 分组中也绝无 groupOwnerPermission！
      expect(
        customOpsInActorGroup.groupCapabilities.groupOwnerPermission,
        isFalse,
      );
      expect(
        customOpsInActorGroup.groupCapabilities.canModifyOrToggleOrDeleteGroup,
        isFalse,
      );
      expect(
        customOpsInActorGroup.groupCapabilities.canInviteOrRemoveGroupMember,
        isFalse,
      );
      expect(
        customOpsInActorGroup.groupCapabilities.groupActorPermission,
        isTrue,
      );
      expect(
        customOpsInActorGroup.bookCapabilities.bookActorPermission,
        isTrue,
      );
      expect(
        customOpsInActorGroup.requireGroupOwner,
        throwsA(isA<RbacPermissionDeniedException>()),
      );

      // ③ 内置超管（userId=1 / username='admin' / roleKey='admin'）持 *:*:* + 当前分组 VISITOR(3)
      final OrthogonalRbacAuthorizer superAdminInVisitorGroup =
          OrthogonalRbacAuthorizer(
        currentUser: CurrentLoginUserDto(
          userInfo: const UserDto(
            userId: 1,
            roleId: 1,
            roleName: '超级管理员',
            username: 'admin',
          ),
          roleKey: 'admin',
          permissions: const <String>{'*:*:*'},
        ),
        activeGroupRole: GroupRole.visitor,
      );
      expect(superAdminInVisitorGroup.isBuiltInSuperAdmin, isTrue);
      expect(superAdminInVisitorGroup.canSelfDeleteAccount, isFalse);
      expect(
        superAdminInVisitorGroup.groupCapabilities.groupVisitorPermission,
        isTrue,
      );
      expect(
        superAdminInVisitorGroup.groupCapabilities.groupActorPermission,
        isFalse,
      );
      expect(
        superAdminInVisitorGroup.groupCapabilities.groupOwnerPermission,
        isFalse,
      );
      expect(
        superAdminInVisitorGroup.bookCapabilities.bookVisitorPermission,
        isTrue,
      );
      expect(
        superAdminInVisitorGroup.bookCapabilities.bookActorPermission,
        isFalse,
      );
      expect(
        superAdminInVisitorGroup.requireGroupOwner,
        throwsA(isA<RbacPermissionDeniedException>()),
      );
      expect(
        superAdminInVisitorGroup.requireGroupActor,
        throwsA(isA<RbacPermissionDeniedException>()),
      );
      expect(
        superAdminInVisitorGroup.requireBookActor,
        throwsA(isA<RbacPermissionDeniedException>()),
      );

      // 校验内置超管另外两条独立命中条件（username == 'ADMIN' 或 roleKey == 'Admin'）
      expect(
        OrthogonalRbacAuthorizer.fromRawContext(
          userId: 50,
          username: 'ADMIN',
          roleKey: 'custom',
        ).isBuiltInSuperAdmin,
        isTrue,
      );
      expect(
        OrthogonalRbacAuthorizer.fromRawContext(
          userId: 51,
          username: 'operator',
          roleKey: 'Admin',
        ).isBuiltInSuperAdmin,
        isTrue,
      );

      // ④ 仅授 monitor:logininfor:list（双日志权限点严格独立）
      final OrthogonalRbacAuthorizer loginLogOnly =
          OrthogonalRbacAuthorizer.fromRawContext(
        userId: 201,
        username: 'sec_login_auditor',
        roleKey: 'login_auditor',
        permissions: const <String>{'monitor:logininfor:list'},
        activeGroupRole: GroupRole.visitor,
      );
      expect(loginLogOnly.canReadLoginLogs, isTrue);
      expect(loginLogOnly.canReadOperationLogs, isFalse);
      expect(loginLogOnly.canRefreshGlobalCurrencyRates, isFalse);
      expect(
        loginLogOnly.requireCanReadOperationLogs,
        throwsA(isA<RbacPermissionDeniedException>()),
      );

      // ⑤ 仅授 monitor:operlog:list（反向严格独立）
      final OrthogonalRbacAuthorizer operLogOnly =
          OrthogonalRbacAuthorizer.fromRawContext(
        userId: 202,
        username: 'sec_oper_auditor',
        roleKey: 'oper_auditor',
        permissions: const <String>{'monitor:operlog:list'},
        activeGroupRole: GroupRole.visitor,
      );
      expect(operLogOnly.canReadLoginLogs, isFalse);
      expect(operLogOnly.canReadOperationLogs, isTrue);
      expect(
        operLogOnly.requireCanReadLoginLogs,
        throwsA(isA<RbacPermissionDeniedException>()),
      );

      // ⑥ 未加入目标分组 (activeGroupRole == null)：即使持 *:*:* 亦无任何跨组读写权，但可自建新组
      final OrthogonalRbacAuthorizer nonMemberWildcard =
          OrthogonalRbacAuthorizer.fromRawContext(
        userId: 1,
        username: 'admin',
        roleKey: 'admin',
        permissions: const <String>{'*:*:*'},
      );
      expect(nonMemberWildcard.canCreateOwnGroup, isTrue);
      expect(
        nonMemberWildcard.groupCapabilities.groupVisitorPermission,
        isFalse,
      );
      expect(
        nonMemberWildcard.groupCapabilities.groupActorPermission,
        isFalse,
      );
      expect(
        nonMemberWildcard.groupCapabilities.groupOwnerPermission,
        isFalse,
      );
      expect(
        nonMemberWildcard.bookCapabilities.bookVisitorPermission,
        isFalse,
      );
      expect(
        nonMemberWildcard.bookCapabilities.bookActorPermission,
        isFalse,
      );
    });

    testWidgets(
        '分组 OWNER(1) 无 *:*:* 时 View 5.3 汇率刷新按钮不透明禁用灰锁止且 POST /fortune/currency/refresh 发包数为 0；授 *:*:* 后正常刷新并支持 429 冷却与 fx_route_unavailable 降级',
        (WidgetTester tester) async {
      final _TestNetworkBundle net = _createTestNetworkBundle();
      int getCurrencyCount = 0;
      int postRefreshCount = 0;
      int nextRefreshResponseMode = 0; // 0: ok, 1: 102 rateLimit, 2: 502 routeErr

      final HttpServer server = await _runRealAsync<HttpServer>(tester, () async {
        final HttpServer s = await HttpServer.bindSecure(
          InternetAddress.loopbackIPv4,
          0,
          _buildTlsServerContext(),
        );
        s.listen((HttpRequest req) async {
          req.response.headers.contentType = ContentType.json;
          if (req.uri.path == '/fortune/currency' && req.method == 'GET') {
            getCurrencyCount += 1;
            final String base = req.uri.queryParameters['base'] ?? 'USD';
            req.response
              ..statusCode = 200
              ..write(
                jsonEncode(<String, Object?>{
                  'code': 0,
                  'data': <Map<String, Object?>>[
                    <String, Object?>{
                      'currencyName': 'CNY',
                      'baseCurrency': base,
                      'rate': base == 'USD' ? '7.2450' : '1.0000',
                    },
                    <String, Object?>{
                      'currencyName': 'EUR',
                      'baseCurrency': base,
                      'rate': base == 'USD' ? '0.9215' : '0.1272',
                    },
                  ],
                }),
              );
          } else if (req.uri.path == '/fortune/currency/refresh' &&
              req.method == 'POST') {
            postRefreshCount += 1;
            if (nextRefreshResponseMode == 1) {
              req.response
                ..statusCode = 200
                ..write('{"code":102,"msg":"60秒内最多刷新3次"}');
            } else if (nextRefreshResponseMode == 2) {
              req.response
                ..statusCode = 502
                ..write('{"code":500,"msg":"upstream fx provider timeout"}');
            } else {
              req.response
                ..statusCode = 200
                ..write('{"code":0,"data":true}');
            }
          } else {
            req.response
              ..statusCode = 404
              ..write('{"code":404}');
          }
          await req.response.close();
        });
        return s;
      });

      final ServerOriginKey origin = ServerOriginKey.fromHostPort(
        host: '127.0.0.1',
        port: server.port,
      );
      await tester.runAsync<void>(() async {
        await net.pinStore.savePinAndVerifyReadback(
          origin: origin,
          sha256Fingerprint: _kTestCertSha256,
        );
        await net.sessionVault.establishSession(
          serverId: origin.originId,
          serverBaseUrl: 'https://127.0.0.1:${server.port}',
          userId: 88,
          jwtToken: _buildTestJwt(userId: 88),
        );
      });

      // 当前用户是分组 OWNER(1)，但系统角色无 *:*:*
      net.activeScopeCubit.establishAuthenticatedSession(
        serverId: origin.originId,
        userId: 88,
        username: 'group_owner_bob',
        roleKey: 'common',
        groupId: 10,
        groupRole: GroupRole.owner,
        bookId: 20,
        baseCurrency: 'USD',
      );
      expect(
        net.activeScopeCubit.authorizer.groupCapabilities.groupOwnerPermission,
        isTrue,
      );
      expect(
        net.activeScopeCubit.authorizer.canRefreshGlobalCurrencyRates,
        isFalse,
      );

      final FortuneApiClient apiClient = net.clientFor(origin);
      final CurrenciesApiService fxService = CurrenciesApiService(
        apiClientProvider: () => apiClient,
      );
      final CurrenciesCubit fxCubit = CurrenciesCubit(
        apiService: fxService,
        activeScopeCubit: net.activeScopeCubit,
      );
      addTearDown(() async {
        await fxCubit.close();
        await net.dispose();
        await server.close(force: true);
      });

      await tester.runAsync<void>(fxCubit.loadRates);
      await tester.pumpWidget(
        _wrapTestStage(
          activeScopeCubit: net.activeScopeCubit,
          amountMaskCubit: net.amountMaskCubit,
          modalHostCubit: net.modalHostCubit,
          child: CurrenciesCenterView(cubit: fxCubit),
        ),
      );
      await tester.pumpAndSettle();

      expect(getCurrencyCount, equals(1));
      expect(find.text('1 CNY = 0.1380 USD'), findsOneWidget);
      expect(find.text('反向 1 USD = 7.2450 CNY'), findsOneWidget);
      // 1 / 7.2450 = 0.1380 (HALF_UP 4 位)
      expect(
        fxCubit.state.allRates.first.formattedReverseRate4,
        equals('0.1380'),
      );

      // UI 按钮必须为禁用态且展示 RBAC 锁止提示卡
      final HigButton disabledBtn = tester.widget<HigButton>(
        find.byKey(const ValueKey<String>('fx_refresh_global_rates_btn')),
      );
      expect(disabledBtn.onPressed, isNull);
      expect(
        find.byKey(const ValueKey<String>('fx_refresh_rbac_locked_hint')),
        findsOneWidget,
      );

      // 即使绕过 UI 强调 Cubit 与 Service，前置硬门控也必须拦截，服务端收到 0 次 POST /fortune/currency/refresh！
      await tester.runAsync<void>(fxCubit.refresh);
      expect(
        () => fxService.refreshGlobalCurrencyRates(
          authorizer: net.activeScopeCubit.authorizer,
        ),
        throwsA(isA<RbacPermissionDeniedException>()),
      );
      expect(postRefreshCount, equals(0));

      // 赋予 *:*:* 权限后按钮立即激活并可正常刷新，同时验证 429/102 冷却与 fx_route_unavailable 原位降级
      net.activeScopeCubit.establishAuthenticatedSession(
        serverId: origin.originId,
        userId: 1,
        username: 'admin',
        roleKey: 'admin',
        permissions: const <String>{'*:*:*'},
        groupId: 10,
        groupRole: GroupRole.visitor,
        bookId: 20,
        baseCurrency: 'USD',
      );
      await tester.pumpAndSettle();

      final HigButton enabledBtn = tester.widget<HigButton>(
        find.byKey(const ValueKey<String>('fx_refresh_global_rates_btn')),
      );
      expect(enabledBtn.onPressed, isNotNull);

      await tester.runAsync<void>(fxCubit.refresh);
      await tester.pumpAndSettle();
      expect(postRefreshCount, equals(1));

      nextRefreshResponseMode = 1;
      await tester.runAsync<void>(fxCubit.refresh);
      await tester.pumpAndSettle();
      expect(
        fxCubit.state.statusKind,
        equals(FxCenterStatusKind.rateLimitedCooldown),
      );
      expect(
        find.byKey(const ValueKey<String>('fx_rate_limited_banner')),
        findsOneWidget,
      );

      nextRefreshResponseMode = 2;
      await tester.runAsync<void>(fxCubit.refresh);
      await tester.pumpAndSettle();
      expect(
        fxCubit.state.statusKind,
        equals(FxCenterStatusKind.fxRouteUnavailable),
      );
      expect(
        find.byKey(const ValueKey<String>('fx_route_unavailable_banner')),
        findsOneWidget,
      );
      // 原位降级下本地已加载汇率快照依然保留可见
      expect(find.text('1 CNY = 0.1380 USD'), findsOneWidget);
      expect(find.text('反向 1 USD = 7.2450 CNY'), findsOneWidget);
    });

    testWidgets(
        'View 6.3 双独立权限点正交锁止与 0 越权网络请求证明（monitor:logininfor:list vs monitor:operlog:list）+ 500 条本机脱敏环形日志导出',
        (WidgetTester tester) async {
      final _TestNetworkBundle net = _createTestNetworkBundle();
      int loginLogsHitCount = 0;
      int operationLogsHitCount = 0;

      final HttpServer server = await _runRealAsync<HttpServer>(tester, () async {
        final HttpServer s = await HttpServer.bindSecure(
          InternetAddress.loopbackIPv4,
          0,
          _buildTlsServerContext(),
        );
        s.listen((HttpRequest req) async {
          req.response.headers.contentType = ContentType.json;
          if (req.uri.path == '/logs/loginLogs') {
            loginLogsHitCount += 1;
            req.response
              ..statusCode = 200
              ..write(
                jsonEncode(<String, Object?>{
                  'code': 0,
                  'data': <String, Object?>{
                    'total': 1,
                    'rows': <Map<String, Object?>>[
                      <String, Object?>{
                        'logId': 'LOGIN-20261224-001',
                        'username': 'auditor_a',
                        'ipAddress': '10.8.0.12',
                        'loginLocation': '内网专线',
                        'browser': 'Flutter-OHOS',
                        'operationSystem': 'HarmonyOS NEXT',
                        'status': 1,
                        'statusStr': '登录成功',
                        'msg': 'RSA 鉴权通过',
                        'loginTime': '2026-12-24 10:15:00',
                      },
                    ],
                  },
                }),
              );
          } else if (req.uri.path == '/logs/operationLogs') {
            operationLogsHitCount += 1;
            req.response
              ..statusCode = 200
              ..write(
                jsonEncode(<String, Object?>{
                  'code': 0,
                  'data': <String, Object?>{
                    'total': 1,
                    'rows': <Map<String, Object?>>[
                      <String, Object?>{
                        'operationId': 900108,
                        'requestModule': '账单流水',
                        'businessTypeStr': '新增',
                        'requestMethod': 'POST',
                        'requestUrl': '/fortune/bill/add',
                        'calledMethod': 'FortuneBillRest.add()',
                        'username': 'auditor_b',
                        'operatorIp': '10.8.0.19',
                        'operatorLocation': '内网专线',
                        'status': 1,
                        'statusStr': '成功',
                        'operationParam': '{"amount":520.00}',
                        'operationResult': '{"code":0}',
                        'operationTime': '2026-12-24 10:20:00',
                      },
                    ],
                  },
                }),
              );
          } else {
            req.response
              ..statusCode = 404
              ..write('{"code":404}');
          }
          await req.response.close();
        });
        return s;
      });

      final ServerOriginKey origin = ServerOriginKey.fromHostPort(
        host: '127.0.0.1',
        port: server.port,
      );
      await tester.runAsync<void>(() async {
        await net.pinStore.savePinAndVerifyReadback(
          origin: origin,
          sha256Fingerprint: _kTestCertSha256,
        );
        await net.sessionVault.establishSession(
          serverId: origin.originId,
          serverBaseUrl: 'https://127.0.0.1:${server.port}',
          userId: 301,
          jwtToken: _buildTestJwt(userId: 301),
        );
      });

      final FortuneApiClient apiClient = net.clientFor(origin);
      final AuditLogsApiService logsService = AuditLogsApiService(
        apiClientProvider: () => apiClient,
      );

      // 向环形缓冲日志器灌入 520 条混杂 JWT、明文口令、私钥 PEM 与金额 ¥ 98,765.43 的原始日志
      net.ringLogger.maskAmountsOnIngest = true;
      for (int i = 0; i < 520; i++) {
        net.ringLogger.info(
          'audit_probe',
          'seq=$i Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.eyJ1c2VySWQiOjF9.sigSecret '
              '"password":"MyPlainPassword#99" -----BEGIN PRIVATE KEY----- MIIEvQIBADAN -----END PRIVATE KEY----- '
              'amount=¥ 98,765.43',
        );
      }
      expect(
        net.ringLogger.length,
        equals(SanitizedRingLogger.defaultCapacity),
      );

      // ── 场景 A：仅授 monitor:logininfor:list ──
      net.activeScopeCubit.establishAuthenticatedSession(
        serverId: origin.originId,
        userId: 301,
        username: 'auditor_a',
        roleKey: 'login_only_role',
        permissions: const <String>{'monitor:logininfor:list'},
      );

      final DiagnosticsLogsCubit logsCubit = DiagnosticsLogsCubit(
        apiService: logsService,
        activeScopeCubit: net.activeScopeCubit,
        ringLogger: net.ringLogger,
        documentExportPort: net.exportPort,
        modalHostCubit: net.modalHostCubit,
      );
      addTearDown(() async {
        await logsCubit.close();
        await net.dispose();
        await server.close(force: true);
      });

      await tester.runAsync<void>(logsCubit.initializeAuthorizedTabs);
      await tester.pumpWidget(
        _wrapTestStage(
          activeScopeCubit: net.activeScopeCubit,
          amountMaskCubit: net.amountMaskCubit,
          modalHostCubit: net.modalHostCubit,
          child: DiagnosticsAuditCenterView(cubit: logsCubit),
        ),
      );
      await tester.pumpAndSettle();

      // 登录日志成功解码 String logId，且操作日志请求数为 0
      expect(loginLogsHitCount, equals(1));
      expect(operationLogsHitCount, equals(0));
      expect(
        logsCubit.state.loginLogs.single.logId,
        equals('LOGIN-20261224-001'),
      );
      expect(
        find.byKey(const ValueKey<String>('login_logs_authorized_panel')),
        findsOneWidget,
      );

      // 切换到「操作日志」标签页并显式尝试刷新 -> UI 锁止卡片渲染，且 /logs/operationLogs 请求计数严格为 0！
      await tester.tap(
        find.byKey(const ValueKey<String>('diagnostics_tab_operation_logs')),
      );
      await tester.pumpAndSettle();
      await tester.runAsync<void>(logsCubit.loadOperationLogs);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('operation_logs_rbac_locked_card')),
        findsOneWidget,
      );
      expect(operationLogsHitCount, equals(0));

      // ── 场景 B：切换为仅授 monitor:operlog:list ──
      net.activeScopeCubit.establishAuthenticatedSession(
        serverId: origin.originId,
        userId: 302,
        username: 'auditor_b',
        roleKey: 'oper_only_role',
        permissions: const <String>{'monitor:operlog:list'},
      );
      final int loginHitsBeforeOperOnly = loginLogsHitCount;

      // 此时刷新操作日志成功（int operationId = 900108），而切回登录日志标签页 100% 锁止且新增 /logs/loginLogs 请求数为 0！
      await tester.runAsync<void>(logsCubit.loadOperationLogs);
      await tester.pumpAndSettle();
      expect(operationLogsHitCount, equals(1));
      expect(logsCubit.state.operationLogs.single.operationId, equals(900108));
      expect(
        find.byKey(const ValueKey<String>('operation_logs_authorized_panel')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('diagnostics_tab_login_logs')),
      );
      await tester.pumpAndSettle();
      await tester.runAsync<void>(logsCubit.loadLoginLogs);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('login_logs_rbac_locked_card')),
        findsOneWidget,
      );
      expect(loginLogsHitCount, equals(loginHitsBeforeOperOnly));

      // ── 场景 C：切至「本机脱敏诊断日志」页签并导出 .txt，断言 0 JWT / 0 口令 / 0 私钥 / 0 明文金额 ──
      await tester.tap(
        find.byKey(const ValueKey<String>('diagnostics_tab_local_ring_logs')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('local_sanitized_ring_logs_panel')),
        findsOneWidget,
      );

      await tester.runAsync<void>(logsCubit.exportSanitizedDiagnosticLogs);
      await tester.pumpAndSettle();

      expect(net.exportPort.capturedRequests, hasLength(1));
      final DocumentExportRequest exportedReq =
          net.exportPort.capturedRequests.single;
      expect(exportedReq.suggestedFileName, endsWith('.txt'));
      final String exportedText = utf8.decode(exportedReq.bytes);
      expect(exportedText.contains('eyJhbGci'), isFalse);
      expect(exportedText.contains('MyPlainPassword#99'), isFalse);
      expect(exportedText.contains('BEGIN PRIVATE KEY'), isFalse);
      expect(exportedText.contains('98,765.43'), isFalse);
      expect(exportedText.contains('98765.43'), isFalse);
    });
  });

  group('G-M2-01 (Suite 2) 自托管节点探针钉扎、验证码 8s 退避、注册 6 态状态机与 5.25s 6 拍轮询全闭环门禁', () {
    testWidgets(
        'View 1.1 明文 http:// 零字节拦截与一键 :8443 纠正、Stage 0 -> #1 handshake_detail 拒 8 位短码/钉扎 64-hex -> Stage 1 自动 /prod-api 探针、低版本 <1.8.1 阻断与验证码 429/102 8s 倒计时退避',
        (WidgetTester tester) async {
      final _TestNetworkBundle net = _createTestNetworkBundle();
      final _DeterministicTimerHarness fakeTimers =
          _DeterministicTimerHarness();

      String mockedApiVersion = '1.8.1';
      int captchaCallCount = 0;
      bool rateLimitNextCaptcha = false;

      final HttpServer server = await _runRealAsync<HttpServer>(tester, () async {
        final HttpServer s = await HttpServer.bindSecure(
          InternetAddress.loopbackIPv4,
          0,
          _buildTlsServerContext(),
        );
        s.listen((HttpRequest req) async {
          req.response.headers.contentType = ContentType.json;
          // 刻意仅在 /prod-api/* 挂载路由，验证初始空前缀自动回退发现 /prod-api
          switch (req.uri.path) {
            case '/prod-api/getApiVersion':
              req.response
                ..statusCode = 200
                ..write('{"code":0,"data":"$mockedApiVersion"}');
            case '/prod-api/getConfig':
              req.response
                ..statusCode = 200
                ..write(
                  jsonEncode(<String, Object?>{
                    'code': 0,
                    'data': <String, Object?>{
                      'isCaptchaOn': true,
                      'registerEnabled': true,
                      'passwordRsaTransportSupported': true,
                      'serverTimezone': 'Asia/Shanghai',
                    },
                  }),
                );
            case '/prod-api/getIcp':
              req.response
                ..statusCode = 200
                ..write('{"code":0,"data":"沪ICP备20260001号"}');
            case '/prod-api/getRsaPublicKey':
              req.response
                ..statusCode = 200
                ..write('{"code":0,"data":"$_kRsaBareBase64Pub"}');
            case '/prod-api/captchaImage':
              captchaCallCount += 1;
              if (rateLimitNextCaptcha) {
                req.response
                  ..statusCode = 429
                  ..write('{"code":102,"msg":"验证码获取过于频繁"}');
              } else {
                req.response
                  ..statusCode = 200
                  ..write(
                    jsonEncode(<String, Object?>{
                      'code': 0,
                      'data': <String, Object?>{
                        'isCaptchaOn': true,
                        'captchaCodeKey': 'cap-key-$captchaCallCount',
                        'captchaCodeImg': _kTiny1x1PngBase64,
                      },
                    }),
                  );
              }
            default:
              req.response
                ..statusCode = 404
                ..write('{"code":404,"msg":"not found"}');
          }
          await req.response.close();
        });
        return s;
      });

      final ServerHistoryStore historyStore =
          ServerHistoryStore(preferencesDriver: net.prefsDriver);
      final AuthOnboardingApiService authService = AuthOnboardingApiService(
        apiClientResolver: net.clientFor,
        tlsClientFactory: net.tlsFactory,
        activeSessionVault: net.sessionVault,
        outboxStore: net.outboxStore,
        activeScopeCubit: net.activeScopeCubit,
        secureVault: net.vault,
        ohosSnapshotBridge: net.ohosBridge,
        logger: net.ringLogger,
      );
      final AuthOnboardingCubit cubit = AuthOnboardingCubit(
        apiService: authService,
        historyStore: historyStore,
        pinStore: net.pinStore,
        outboxStore: net.outboxStore,
        activeScopeCubit: net.activeScopeCubit,
        modalHostCubit: net.modalHostCubit,
        timerFactory: fakeTimers.createTimer,
      );
      addTearDown(() async {
        await cubit.close();
        await net.dispose();
        await server.close(force: true);
      });

      await tester.pumpWidget(
        _wrapTestStage(
          activeScopeCubit: net.activeScopeCubit,
          amountMaskCubit: net.amountMaskCubit,
          modalHostCubit: net.modalHostCubit,
          child: AuthOnboardingScreen(cubit: cubit),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 输入明文 http:// 节点 -> 零字节静态拦截 + 一键纠正为 https://<host>:8443
      cubit.updateEndpointInput('http://127.0.0.1:8080/prod-api');
      await tester.runAsync<void>(cubit.connectAndProbeServer);
      await tester.pumpAndSettle();
      expect(cubit.state.plainHttpSuggestion, isNotNull);
      expect(
        cubit.state.plainHttpSuggestion!.suggestedHttps8443Url,
        equals('https://127.0.0.1:8443/prod-api'),
      );
      cubit.applyHttps8443QuickCorrection();
      expect(cubit.state.endpointUrlInput, equals('https://127.0.0.1:8443'));
      expect(cubit.state.apiPrefixInput, equals('/prod-api'));

      // 2. 首次连接未钉扎自签 TLS 节点（故意置空 apiPrefix 验证自动 /prod-api 探测）
      cubit.updateEndpointInput(
        'https://127.0.0.1:${server.port}',
        apiPrefix: '',
      );
      await tester.runAsync<void>(cubit.connectAndProbeServer);
      await tester.pumpAndSettle();

      // Stage 0 已提取指纹并自动打开 #1 handshake_detail 弹窗
      expect(cubit.state.stage0PendingPinProbe, isNotNull);
      expect(
        cubit.state.stage0PendingPinProbe!.sha256Fingerprint,
        equals(_kTestCertSha256),
      );
      expect(
        net.modalHostCubit.state.activeRequest?.kind,
        equals(BusinessModalKind.handshakeDetail),
      );
      expect(
        find.byKey(const ValueKey<String>('modal_handshake_detail_root')),
        findsOneWidget,
      );

      // 3. 在 #1 handshake_detail 中仅输入 8 位 TLS-OOB-8 短码 -> 必须 100% 硬拒绝！
      final String oob8Only =
          _kTestCertSha256.substring(_kTestCertSha256.length - 8).toUpperCase();
      expect(
        () => cubit.commitOutOfBandPinAndRunStage1(oob8Only),
        throwsA(isA<InvalidTlsPinFormatException>()),
      );

      // 4. 先测试低版本 < 1.8.1 拦截：模拟服务端报 1.7.9
      mockedApiVersion = '1.7.9';
      await tester.runAsync<void>(() async {
        await cubit.commitOutOfBandPinAndRunStage1(_kTestCertSha256);
      });
      await tester.pumpAndSettle();
      expect(
        cubit.state.viewStep,
        equals(AuthOnboardingViewStep.serverConnection),
      );
      expect(cubit.state.errorMessage, contains('1.8.1'));

      // 5. 服务端升级至 1.8.1 后再次探针 -> 自动发现 /prod-api，持久化至 ServerHistoryStore 并进入 View 1.2 登录页
      mockedApiVersion = '1.8.1';
      await tester.runAsync<void>(cubit.connectAndProbeServer);
      await tester.pumpAndSettle();

      expect(cubit.state.viewStep, equals(AuthOnboardingViewStep.login));
      expect(cubit.state.connectedOrigin?.apiPrefix, equals('/prod-api'));
      expect(cubit.state.historyNodes, hasLength(1));
      expect(cubit.state.historyNodes.single.apiPrefix, equals('/prod-api'));
      expect(captchaCallCount, equals(1));

      // 6. 触发验证码 429 / 102 限流 -> 启动精确 8s 原位倒计时退避，冷却期内防重发
      rateLimitNextCaptcha = true;
      await tester.runAsync<void>(cubit.refreshCaptcha);
      await tester.pump();
      expect(cubit.state.captchaCooldownSeconds, equals(8));
      expect(cubit.state.isCaptchaInCooldown, isTrue);

      final int hitsDuringCooldown = captchaCallCount;
      await tester.runAsync<void>(cubit.refreshCaptcha);
      expect(captchaCallCount, equals(hitsDuringCooldown));

      // 逐秒推进 8 次定时器直到底线归零
      for (int remaining = 7; remaining >= 0; remaining--) {
        fakeTimers.fireNextActiveTimer();
        expect(cubit.state.captchaCooldownSeconds, equals(remaining));
      }
      expect(cubit.state.isCaptchaInCooldown, isFalse);
    });

    test(
        'View 1.3 注册分支 A (isCaptchaOn == true 单次核销 0 次静默 /login) + checkRepeat 判重 + reg_closed 双基线 (false 与 null+10002)',
        () async {
      final _TestNetworkBundle net = _createTestNetworkBundle();
      int registerHitCount = 0;
      int loginHitCount = 0;
      int captchaHitCount = 0;
      int checkRepeatHitCount = 0;
      bool? serverConfigRegisterEnabled = true;
      bool rejectRegisterWith10002 = false;
      Map<String, Object?> lastRegisterBody = const <String, Object?>{};

      final HttpServer server = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        0,
        _buildTlsServerContext(),
      );
      server.listen((HttpRequest req) async {
        req.response.headers.contentType = ContentType.json;
        if (req.uri.path == '/getApiVersion') {
          req.response.write('{"code":0,"data":"1.8.2"}');
        } else if (req.uri.path == '/getConfig') {
          final Map<String, Object?> cfgData = <String, Object?>{
            'isCaptchaOn': true,
            'registerEnabled': ?serverConfigRegisterEnabled,
            'passwordRsaTransportSupported': true,
            'serverTimezone': 'Asia/Shanghai',
          };
          req.response.write(
            jsonEncode(<String, Object?>{
              'code': 0,
              'data': cfgData,
            }),
          );
        } else if (req.uri.path == '/getIcp') {
          req.response.write('{"code":0,"data":""}');
        } else if (req.uri.path == '/getRsaPublicKey') {
          req.response.write('{"code":0,"data":"$_kRsaBareBase64Pub"}');
        } else if (req.uri.path == '/captchaImage') {
          captchaHitCount += 1;
          req.response.write(
            jsonEncode(<String, Object?>{
              'code': 0,
              'data': <String, Object?>{
                'isCaptchaOn': true,
                'captchaCodeKey': 'uuid-cap-$captchaHitCount',
                'captchaCodeImg': _kTiny1x1PngBase64,
              },
            }),
          );
        } else if (req.uri.path == '/getAllowRegisterRoles') {
          req.response.write(
            jsonEncode(<String, Object?>{
              'code': 0,
              'data': <Map<String, Object?>>[
                <String, Object?>{
                  'roleId': 3,
                  'roleName': '标准记账成员',
                  'roleKey': 'common',
                },
              ],
            }),
          );
        } else if (req.uri.path.endsWith('/checkRepeat')) {
          checkRepeatHitCount += 1;
          final bool taken = req.uri.path.contains('/taken_user/');
          req.response.write('{"code":0,"data":$taken}');
        } else if (req.uri.path == '/register' && req.method == 'POST') {
          registerHitCount += 1;
          lastRegisterBody = await _readJsonBody(req);
          if (rejectRegisterWith10002) {
            req.response.write(
              '{"code":10002,"msg":"COMMON_UNSUPPORTED_OPERATION: 系统未开启注册"}',
            );
          } else {
            req.response.write('{"code":0,"data":true}');
          }
        } else if (req.uri.path == '/login') {
          loginHitCount += 1;
          req.response.write('{"code":0,"data":{"token":"unexpected"}}');
        } else {
          req.response
            ..statusCode = 404
            ..write('{"code":404}');
        }
        await req.response.close();
      });

      final ServerOriginKey origin = ServerOriginKey.fromHostPort(
        host: '127.0.0.1',
        port: server.port,
      );
      await net.pinStore.savePinAndVerifyReadback(
        origin: origin,
        sha256Fingerprint: _kTestCertSha256,
      );

      final AuthOnboardingCubit cubit = AuthOnboardingCubit(
        apiService: AuthOnboardingApiService(
          apiClientResolver: net.clientFor,
          tlsClientFactory: net.tlsFactory,
          activeSessionVault: net.sessionVault,
          outboxStore: net.outboxStore,
          activeScopeCubit: net.activeScopeCubit,
          secureVault: net.vault,
          logger: net.ringLogger,
        ),
        historyStore: ServerHistoryStore(preferencesDriver: net.prefsDriver),
        pinStore: net.pinStore,
        outboxStore: net.outboxStore,
        activeScopeCubit: net.activeScopeCubit,
      );
      addTearDown(() async {
        await cubit.close();
        await net.dispose();
        await server.close(force: true);
      });

      await cubit.connectAndProbeServer(
        overrideUrl: 'https://127.0.0.1:${server.port}',
      );
      await cubit.navigateToRegister();
      expect(cubit.state.allowRegisterRoles.single.roleId, equals(3));

      // 1. 用户名实时判重 POST /{userName}/checkRepeat
      expect(await cubit.checkRegisterUsernameRepeat('taken_user'), isTrue);
      expect(cubit.state.isUsernameRepeated, isTrue);
      expect(
        await cubit.checkRegisterUsernameRepeat('new_family_user'),
        isFalse,
      );
      expect(cubit.state.isUsernameRepeated, isFalse);
      expect(checkRepeatHitCount, equals(2));

      // 2. 分支 A (isCaptchaOn == true) 提交注册（含 3 个独立可选字段 phoneNumber / email / sex 与 M0-S2 RSA 口令加密）
      final int captchaBeforeRegister = captchaHitCount;
      await cubit.submitSelfRegistration(
        username: 'new_family_user',
        nickname: '好记新成员',
        roleId: 3,
        plainPassword: 'RegPassword#2026',
        confirmPassword: 'RegPassword#2026',
        phoneNumber: '13800138000',
        email: 'family@example.com',
        sex: 1,
        captchaCode: 'ABCD',
      );

      expect(registerHitCount, equals(1));
      // 核心门禁红线：isCaptchaOn == true 时 POST /login 调用次数严格为 0！
      expect(loginHitCount, equals(0));
      // 注册成功后自动切回登录页、携带刚注册的用户名，并额外拉取 1 次全新 /captchaImage
      expect(cubit.state.viewStep, equals(AuthOnboardingViewStep.login));
      expect(cubit.state.prefilledLoginUsername, equals('new_family_user'));
      expect(captchaHitCount, equals(captchaBeforeRegister + 1));

      // 核对注册报文：3 项可选字段齐备 + RSA PKCS#1 v1.5 私钥 100% 无损解密还原
      expect(lastRegisterBody['phoneNumber'], equals('13800138000'));
      expect(lastRegisterBody['email'], equals('family@example.com'));
      expect(lastRegisterBody['sex'], equals(1));
      expect(lastRegisterBody['rsaEncrypted'], isTrue);
      expect(
        const RsaPasswordEncryptor().decryptPkcs1Base64ForVerification(
          privateKeyPem: _kRsaPrivPem,
          base64CipherText: lastRegisterBody['password']! as String,
        ),
        equals('RegPassword#2026'),
      );

      // 3. 验证 registerEnabled == false 直接锁定 reg_closed
      serverConfigRegisterEnabled = false;
      await cubit.connectAndProbeServer(
        overrideUrl: 'https://127.0.0.1:${server.port}',
      );
      await cubit.navigateToRegister();
      expect(
        cubit.state.registrationPhase,
        equals(RegistrationFsmPhase.regClosed),
      );

      // 4. 验证旧版 db214a9 节点 registerEnabled == null 时提交命中 10002 立即固化为 reg_closed
      serverConfigRegisterEnabled = null;
      rejectRegisterWith10002 = true;
      await cubit.connectAndProbeServer(
        overrideUrl: 'https://127.0.0.1:${server.port}',
      );
      await cubit.navigateToRegister();
      expect(
        cubit.state.registrationPhase,
        equals(RegistrationFsmPhase.formEditing),
      );
      await cubit.submitSelfRegistration(
        username: 'legacy_try',
        nickname: '旧节点测试',
        roleId: 3,
        plainPassword: 'RegPassword#2026',
        confirmPassword: 'RegPassword#2026',
        captchaCode: 'XY12',
      );
      expect(
        cubit.state.registrationPhase,
        equals(RegistrationFsmPhase.regClosed),
      );
    });

    test(
        'View 1.3 注册分支 B (isCaptchaOn == false)：旧基线 TLS 直传自适应、autologin_fail 兜底、0->250->500->1000->1500->2000ms (累计 5.25s) 6 拍轮询、poll_timeout 仅轮询零重注册与半途取消零幽灵跳转',
        () async {
      final _TestNetworkBundle net = _createTestNetworkBundle();
      final _DeterministicTimerHarness fakeTimers =
          _DeterministicTimerHarness();

      int registerHitCount = 0;
      int loginHitCount = 0;
      int getDefaultGroupHitCount = 0;
      bool failNextSilentLogin = false;
      int? readyDefaultGroupId;
      Map<String, Object?> lastRegisterBody = const <String, Object?>{};
      Completer<void>? inFlightGroupHoldGate;

      final HttpServer server = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        0,
        _buildTlsServerContext(),
      );
      server.listen((HttpRequest req) async {
        req.response.headers.contentType = ContentType.json;
        switch (req.uri.path) {
          case '/getApiVersion':
            req.response.write('{"code":0,"data":"1.8.1"}');
          case '/getConfig':
            // 模拟 isCaptchaOn == false 且旧节点 passwordRsaTransportSupported == false
            req.response.write(
              jsonEncode(<String, Object?>{
                'code': 0,
                'data': <String, Object?>{
                  'isCaptchaOn': false,
                  'registerEnabled': true,
                  'passwordRsaTransportSupported': false,
                  'serverTimezone': 'Asia/Shanghai',
                },
              }),
            );
          case '/getIcp':
            req.response.write('{"code":0,"data":""}');
          case '/getRsaPublicKey':
            req.response.write('{"code":0,"data":"$_kRsaBareBase64Pub"}');
          case '/getAllowRegisterRoles':
            req.response.write(
              '{"code":0,"data":[{"roleId":2,"roleName":"普通角色","roleKey":"common"}]}',
            );
          case '/register':
            registerHitCount += 1;
            lastRegisterBody = await _readJsonBody(req);
            req.response.write('{"code":0,"data":true}');
          case '/login':
            loginHitCount += 1;
            final Map<String, Object?> loginBody = await _readJsonBody(req);
            // 即使 passwordRsaTransportSupported == false，/login 依然 100% RSA 强加密！
            final String decryptedLoginPwd =
                const RsaPasswordEncryptor().decryptPkcs1Base64ForVerification(
              privateKeyPem: _kRsaPrivPem,
              base64CipherText: loginBody['password']! as String,
            );
            if (failNextSilentLogin || decryptedLoginPwd.isEmpty) {
              req.response.write('{"code":106,"msg":"模拟自动登录暂态失败"}');
            } else {
              req.response.write(
                jsonEncode(<String, Object?>{
                  'code': 0,
                  'data': <String, Object?>{
                    'token': _buildTestJwt(userId: 501, tag: 'reg_auto'),
                    'currentUser': <String, Object?>{
                      'roleKey': 'common',
                      'permissions': <String>[],
                      'userInfo': <String, Object?>{
                        'userId': 501,
                        'roleId': 2,
                        'username': loginBody['username'],
                        'nickname': '新用户',
                      },
                    },
                  },
                }),
              );
            }
          case '/fortune/group/getDefaultGroupId':
            getDefaultGroupHitCount += 1;
            final Completer<void>? holdGate = inFlightGroupHoldGate;
            if (holdGate != null) {
              await holdGate.future;
            }
            req.response.write(
              jsonEncode(<String, Object?>{
                'code': 0,
                'data': readyDefaultGroupId,
              }),
            );
          case '/fortune/group/getEnableList':
            req.response.write(
              jsonEncode(<String, Object?>{
                'code': 0,
                'data': readyDefaultGroupId == null
                    ? const <Object?>[]
                    : <Map<String, Object?>>[
                        <String, Object?>{
                          'groupId': readyDefaultGroupId,
                          'groupName': '默认家庭分组',
                          'roleType': 1,
                          'defaultCurrency': 'CNY',
                          'defaultBookId': 701,
                        },
                      ],
              }),
            );
          case '/fortune/book/getEnableList':
            req.response.write(
              jsonEncode(<String, Object?>{
                'code': 0,
                'data': <Map<String, Object?>>[
                  <String, Object?>{
                    'bookId': 701,
                    'groupId': readyDefaultGroupId ?? 101,
                    'bookName': '日常家庭账本',
                    'defaultCurrency': 'CNY',
                  },
                ],
              }),
            );
          default:
            req.response
              ..statusCode = 404
              ..write('{"code":404}');
        }
        await req.response.close();
      });

      final ServerOriginKey origin = ServerOriginKey.fromHostPort(
        host: '127.0.0.1',
        port: server.port,
      );
      await net.pinStore.savePinAndVerifyReadback(
        origin: origin,
        sha256Fingerprint: _kTestCertSha256,
      );

      final AuthOnboardingCubit cubit = AuthOnboardingCubit(
        apiService: AuthOnboardingApiService(
          apiClientResolver: net.clientFor,
          tlsClientFactory: net.tlsFactory,
          activeSessionVault: net.sessionVault,
          outboxStore: net.outboxStore,
          activeScopeCubit: net.activeScopeCubit,
          secureVault: net.vault,
          logger: net.ringLogger,
        ),
        historyStore: ServerHistoryStore(preferencesDriver: net.prefsDriver),
        pinStore: net.pinStore,
        outboxStore: net.outboxStore,
        activeScopeCubit: net.activeScopeCubit,
        timerFactory: fakeTimers.createTimer,
      );
      addTearDown(() async {
        await cubit.close();
        await net.dispose();
        await server.close(force: true);
      });

      await cubit.connectAndProbeServer(
        overrideUrl: 'https://127.0.0.1:${server.port}',
      );
      await cubit.navigateToRegister();

      // ── 1. 验证 autologin_fail 态：注册成功但静默 /login 失败 ──
      failNextSilentLogin = true;
      await cubit.submitSelfRegistration(
        username: 'bob_autologin_err',
        nickname: 'Bob',
        roleId: 2,
        plainPassword: 'BobPassword#88',
        confirmPassword: 'BobPassword#88',
      );
      expect(
        cubit.state.registrationPhase,
        equals(RegistrationFsmPhase.autologinFail),
      );
      expect(loginHitCount, equals(1));
      // 旧基线 passwordRsaTransportSupported == false 时 /register 不附加 rsaEncrypted: true 防锁号
      expect(lastRegisterBody.containsKey('rsaEncrypted'), isFalse);
      expect(lastRegisterBody['password'], equals('BobPassword#88'));

      // ── 2. 验证 6 拍 5.25s 完整超时 -> poll_timeout -> 「手动重试默认账本轮询」零重注册水合闭环 ──
      failNextSilentLogin = false;
      readyDefaultGroupId = null;
      registerHitCount = 0;
      loginHitCount = 0;
      getDefaultGroupHitCount = 0;
      fakeTimers.recordedDelays.clear();
      fakeTimers.timers.clear();

      await cubit.navigateToRegister();
      final List<RegistrationFsmPhase> observedPhases = <RegistrationFsmPhase>[];
      final StreamSubscription<AuthOnboardingState> sub = cubit.stream.listen(
        (AuthOnboardingState s) {
          if (observedPhases.isEmpty ||
              observedPhases.last != s.registrationPhase) {
            observedPhases.add(s.registrationPhase);
          }
        },
      );

      final Future<void> regFlow = cubit.submitSelfRegistration(
        username: 'carol_poll_test',
        nickname: 'Carol',
        roleId: 2,
        plainPassword: 'CarolPassword#99',
        confirmPassword: 'CarolPassword#99',
      );

      // 等待第 1 拍 (0ms) 完成并挂起第 2 拍 (250ms) 定时器，再依次触发第 2..6 拍定时器
      for (int beat = 2; beat <= 6; beat++) {
        while (fakeTimers.nextActiveTimer == null) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        fakeTimers.fireNextActiveTimer();
      }
      await regFlow;
      await Future<void>.delayed(Duration.zero);

      // 精确校验 6 拍与 5 段退避间隔：250 + 500 + 1000 + 1500 + 2000 = 5,250ms (5.25s)
      expect(registerHitCount, equals(1));
      expect(loginHitCount, equals(1));
      expect(getDefaultGroupHitCount, equals(6));
      expect(
        fakeTimers.recordedDelays,
        equals(const <Duration>[
          Duration(milliseconds: 250),
          Duration(milliseconds: 500),
          Duration(milliseconds: 1000),
          Duration(milliseconds: 1500),
          Duration(milliseconds: 2000),
        ]),
      );
      final int cumulativeMs = fakeTimers.recordedDelays
          .fold<int>(0, (int sum, Duration d) => sum + d.inMilliseconds);
      expect(cumulativeMs, equals(5250));
      expect(
        cubit.state.registrationPhase,
        equals(RegistrationFsmPhase.pollTimeout),
      );
      expect(
        observedPhases,
        containsAllInOrder(const <RegistrationFsmPhase>[
          RegistrationFsmPhase.submitting,
          RegistrationFsmPhase.poll1,
          RegistrationFsmPhase.poll2,
          RegistrationFsmPhase.pollTimeout,
        ]),
      );

      // 在 poll_timeout 下点击「手动重试默认账本轮询」且第 2 拍服务端默认组就绪：
      // 铁律：POST /register 总次数必须严格保持 1（绝不重发注册）！
      final Future<void> retryFlow = cubit.retryDefaultGroupPollingOnly();
      while (fakeTimers.nextActiveTimer == null) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      readyDefaultGroupId = 101;
      fakeTimers.fireNextActiveTimer();
      await retryFlow;

      expect(registerHitCount, equals(1));
      expect(getDefaultGroupHitCount, equals(8)); // 原 6 拍 + 重试 2 拍
      expect(
        cubit.state.registrationPhase,
        equals(RegistrationFsmPhase.pollReady),
      );
      expect(net.activeScopeCubit.state.snapshot.groupId, equals(101));
      expect(net.activeScopeCubit.state.groupRole, equals(GroupRole.owner));
      expect(net.activeScopeCubit.state.snapshot.bookId, equals(701));

      // ── 3. 验证轮询等待期与在途响应期点击「取消并带账号回登录」：销毁定时器句柄且 +5000ms 零幽灵二次跳转 ──
      readyDefaultGroupId = null;
      final Future<void> cancelTimerFlow = cubit.retryDefaultGroupPollingOnly();
      while (fakeTimers.nextActiveTimer == null) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      final _ScheduledFakeTimer pendingBeat2Timer = fakeTimers.nextActiveTimer!;
      expect(pendingBeat2Timer.isActive, isTrue);
      final int hitsAtCancel = getDefaultGroupHitCount;

      await cubit.cancelPollingAndReturnToLogin();
      await cancelTimerFlow;

      // 定时器句柄必须已物理 cancel() 销毁
      expect(pendingBeat2Timer.isActive, isFalse);
      expect(fakeTimers.activeTimerCount, equals(0));
      expect(cubit.state.viewStep, equals(AuthOnboardingViewStep.login));
      expect(cubit.state.prefilledLoginUsername, equals('carol_poll_test'));

      // 即使强行触发已取消定时器并等待，后台新增请求数仍为 0，且页面绝不发生幽灵跳变！
      pendingBeat2Timer.fire();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(getDefaultGroupHitCount, equals(hitsAtCancel));
      expect(cubit.state.viewStep, equals(AuthOnboardingViewStep.login));

      // 再验证网络请求已在飞行途中时点击取消：迟到的 readyDefaultGroupId = 101 响应绝不触发幽灵 poll_ready！
      inFlightGroupHoldGate = Completer<void>();
      readyDefaultGroupId = 101;
      final Future<void> inFlightCancelFlow =
          cubit.retryDefaultGroupPollingOnly();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await cubit.cancelPollingAndReturnToLogin();
      inFlightGroupHoldGate.complete();
      await inFlightCancelFlow;
      expect(cubit.state.viewStep, equals(AuthOnboardingViewStep.login));
      expect(
        cubit.state.registrationPhase,
        isNot(equals(RegistrationFsmPhase.pollReady)),
      );

      await sub.cancel();
    });
  });

  group(
      'G-M2-01 / G-M2-02 / G-M2-04 (Suite 3) 16 类弹窗双射注册表、#2 pwd_change 零预填空框禁提、#3 applock_recovery、#14 log_detail 3.0x 零横溢与 View 5.3 hideAmounts 全遮蔽门禁',
      () {
    testWidgets(
        'BusinessModalKind 精确包含《卷 B-02 §6.4》全部 16 项 1:1 机器标识且 BusinessModalDispatcher 16/16 穷举挂载零异常',
        (WidgetTester tester) async {
      const List<String> expected16WireKeys = <String>[
        'handshake_detail',
        'pwd_change',
        'applock_recovery',
        'group_create',
        'group_modify',
        'group_delete_confirm',
        'member_remove_fallback',
        'book_create',
        'dict_form',
        'dict_hard_delete',
        'balance_adjust',
        'goods_lightbox',
        'imported_bills_modal',
        'log_detail',
        'calendar_day_drawer',
        'include_policy',
      ];

      expect(BusinessModalKind.values, hasLength(16));
      expect(
        BusinessModalKind.values
            .map((BusinessModalKind k) => k.wireKey)
            .toList(growable: false),
        equals(expected16WireKeys),
      );
      for (int i = 0; i < expected16WireKeys.length; i++) {
        final String key = expected16WireKeys[i];
        final BusinessModalKind kind = BusinessModalKind.fromWireKey(key);
        expect(kind.slotNumber, equals(i + 1));
        expect(BusinessModalKind.tryFromWireKey('  $key  '), equals(kind));
      }
      expect(BusinessModalKind.tryFromWireKey('unknown_modal'), isNull);

      final _TestNetworkBundle net = _createTestNetworkBundle();
      final AppLockController appLockCtrl = AppLockController(
        secureVault: net.vault,
        legacyVerifierDriver: net.verifierDriver,
        biometricPort: _SpyBiometricPort(),
        monotonicSource: StopwatchMonotonicSource(),
        logger: net.ringLogger,
      );
      addTearDown(() async {
        await appLockCtrl.close();
        await net.dispose();
      });

      await tester.pumpWidget(
        _wrapTestStage(
          activeScopeCubit: net.activeScopeCubit,
          amountMaskCubit: net.amountMaskCubit,
          modalHostCubit: net.modalHostCubit,
          appLockController: appLockCtrl,
          child: const SizedBox.expand(),
        ),
      );

      for (final BusinessModalKind kind in BusinessModalKind.values) {
        net.modalHostCubit.openModal(kind);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text(kind.titleZh), findsWidgets);
        net.modalHostCubit.closeModal();
        await tester.pumpAndSettle();
      }
    });

    testWidgets(
        '#2 pwd_change 连续两次打开 100% 零预填、空框/过短/不一致禁用灰硬锁禁提、M0-S2 双基线 PUT /system/user/profile/password 加密传输、sessionEpoch++ 清 JWT 且 100% 保留本机 PIN 锁',
        (WidgetTester tester) async {
      final _TestNetworkBundle net = _createTestNetworkBundle();
      bool serverSupportsRsaPwdChange = true;
      int putPasswordHitCount = 0;
      Map<String, Object?> lastPutPwdBody = const <String, Object?>{};

      final HttpServer server = await _runRealAsync<HttpServer>(tester, () async {
        final HttpServer s = await HttpServer.bindSecure(
          InternetAddress.loopbackIPv4,
          0,
          _buildTlsServerContext(),
        );
        s.listen((HttpRequest req) async {
          req.response.headers.contentType = ContentType.json;
          if (req.uri.path == '/system/user/profile/password' &&
              req.method == 'PUT') {
            putPasswordHitCount += 1;
            lastPutPwdBody = await _readJsonBody(req);
            req.response
              ..statusCode = 200
              ..write('{"code":0,"data":true}');
          } else {
            req.response
              ..statusCode = 404
              ..write('{"code":404}');
          }
          await req.response.close();
        });
        return s;
      });

      final ServerOriginKey origin = ServerOriginKey.fromHostPort(
        host: '127.0.0.1',
        port: server.port,
      );
      const String preservedLocalAppLockVerifier =
          'pin:v3:120000:00112233445566778899aabbccddeeff:8f9e0d1c2b3a495867768594a3b2c1d08f9e0d1c2b3a495867768594a3b2c1d0';

      await tester.runAsync<void>(() async {
        await net.pinStore.savePinAndVerifyReadback(
          origin: origin,
          sha256Fingerprint: _kTestCertSha256,
        );
        // 预埋设备级本机 PIN 锁 verifier 与鸿蒙卡片旧快照，验证改密后 PIN 100% 保留、JWT 与卡片清零
        await net.vault.write(
          namespace: VaultNamespace.appLockVerifier,
          key: LegacyStorageKeys.v3AppLockVerifier,
          value: preservedLocalAppLockVerifier,
        );
        net.ohosDriver.rawLegacyPrefs['formIds'] = '["1001"]';
        net.ohosDriver.rawLegacyPrefs['monthIncomeText'] = '¥ 18,888.00';
        await net.sessionVault.establishSession(
          serverId: origin.originId,
          serverBaseUrl: 'https://127.0.0.1:${server.port}',
          userId: 601,
          jwtToken: _buildTestJwt(userId: 601),
        );
      });
      net.activeScopeCubit.establishAuthenticatedSession(
        serverId: origin.originId,
        userId: 601,
        username: 'alice_pwd_user',
        roleKey: 'common',
      );
      final int epochBeforeChange = net.sessionVault.currentRecord.sessionEpoch;
      expect(net.sessionVault.currentRecord.hasActiveJwt, isTrue);

      final FortuneApiClient apiClient = net.clientFor(origin);
      final AuthOnboardingApiService authService = AuthOnboardingApiService(
        apiClientResolver: (_) => apiClient,
        tlsClientFactory: net.tlsFactory,
        activeSessionVault: net.sessionVault,
        outboxStore: net.outboxStore,
        activeScopeCubit: net.activeScopeCubit,
        secureVault: net.vault,
        ohosSnapshotBridge: net.ohosBridge,
        logger: net.ringLogger,
      );
      addTearDown(() async {
        await net.dispose();
        await server.close(force: true);
      });

      bool reloginCallbackFired = false;
      PasswordChangeModalPayload buildPayload() => PasswordChangeModalPayload(
            rsaPublicKeyBase64: _kRsaBareBase64Pub,
            passwordRsaTransportSupported: serverSupportsRsaPwdChange,
            onSubmitPasswordChange: ({
              required String oldPassword,
              required String newPassword,
            }) =>
                authService.changeLoginPasswordAndEvictSession(
              origin: origin,
              oldPassword: oldPassword,
              newPassword: newPassword,
              rsaPublicKeyBase64: _kRsaBareBase64Pub,
              passwordRsaTransportSupported: serverSupportsRsaPwdChange,
            ),
            onPasswordChangedReloginRequired: () {
              reloginCallbackFired = true;
              net.modalHostCubit.closeModal();
            },
          );

      await tester.pumpWidget(
        _wrapTestStage(
          activeScopeCubit: net.activeScopeCubit,
          amountMaskCubit: net.amountMaskCubit,
          modalHostCubit: net.modalHostCubit,
          child: const SizedBox.expand(),
        ),
      );

      final Finder oldFieldFinder =
          find.byKey(const ValueKey<String>('pwd_change_old_password_field'));
      final Finder newFieldFinder =
          find.byKey(const ValueKey<String>('pwd_change_new_password_field'));
      final Finder confirmFieldFinder = find
          .byKey(const ValueKey<String>('pwd_change_confirm_password_field'));
      final Finder submitBtnFinder =
          find.byKey(const ValueKey<String>('pwd_change_submit_btn'));

      // ── 第 1 次打开 #2 pwd_change：断言 3 框 100% 为空且提交按钮禁用 ──
      net.modalHostCubit.openModal(
        BusinessModalKind.pwdChange,
        payload: buildPayload(),
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(oldFieldFinder).controller!.text,
        isEmpty,
      );
      expect(
        tester.widget<TextField>(newFieldFinder).controller!.text,
        isEmpty,
      );
      expect(
        tester.widget<TextField>(confirmFieldFinder).controller!.text,
        isEmpty,
      );
      expect(tester.widget<HigButton>(submitBtnFinder).onPressed, isNull);

      // 输入半截残值（含 < 6 位过短新密码 '12345'），断言按钮仍处于禁用硬锁态
      await tester.enterText(oldFieldFinder, 'ResidualOld#1');
      await tester.enterText(newFieldFinder, '12345');
      await tester.enterText(confirmFieldFinder, '12345');
      await tester.pump();
      expect(tester.widget<HigButton>(submitBtnFinder).onPressed, isNull);

      // 关闭弹窗后立即第 2 次重新打开 -> 断言 3 框再次 100% 空白，零预填、零上次残留！
      net.modalHostCubit.closeModal();
      await tester.pumpAndSettle();

      net.modalHostCubit.openModal(
        BusinessModalKind.pwdChange,
        payload: buildPayload(),
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(oldFieldFinder).controller!.text,
        isEmpty,
      );
      expect(
        tester.widget<TextField>(newFieldFinder).controller!.text,
        isEmpty,
      );
      expect(
        tester.widget<TextField>(confirmFieldFinder).controller!.text,
        isEmpty,
      );
      expect(tester.widget<HigButton>(submitBtnFinder).onPressed, isNull);

      // 两次新密码不一致或新旧密码相同时均保持禁用
      await tester.enterText(oldFieldFinder, 'OldSecret#2026');
      await tester.enterText(newFieldFinder, 'OldSecret#2026');
      await tester.enterText(confirmFieldFinder, 'OldSecret#2026');
      await tester.pump();
      expect(tester.widget<HigButton>(submitBtnFinder).onPressed, isNull);

      await tester.enterText(newFieldFinder, 'NewSecret#2026_OK');
      await tester.enterText(confirmFieldFinder, 'Mismatch#2026_NO');
      await tester.pump();
      expect(tester.widget<HigButton>(submitBtnFinder).onPressed, isNull);

      // 输入合法一致的 6~50 位新密码 -> 按钮解锁，提交 M0-S2 RSA 加密改密
      await tester.enterText(confirmFieldFinder, 'NewSecret#2026_OK');
      await tester.pump();
      final VoidCallback? unlockedSubmit =
          tester.widget<HigButton>(submitBtnFinder).onPressed;
      expect(unlockedSubmit, isNotNull);

      await tester.runAsync<void>(() async {
        unlockedSubmit!();
        for (int i = 0; i < 30 && putPasswordHitCount == 0; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      await tester.pumpAndSettle();

      expect(putPasswordHitCount, equals(1));
      expect(reloginCallbackFired, isTrue);
      expect(lastPutPwdBody['rsaEncrypted'], isTrue);
      const RsaPasswordEncryptor rsa = RsaPasswordEncryptor();
      expect(
        rsa.decryptPkcs1Base64ForVerification(
          privateKeyPem: _kRsaPrivPem,
          base64CipherText: lastPutPwdBody['oldPassword']! as String,
        ),
        equals('OldSecret#2026'),
      );
      expect(
        rsa.decryptPkcs1Base64ForVerification(
          privateKeyPem: _kRsaPrivPem,
          base64CipherText: lastPutPwdBody['newPassword']! as String,
        ),
        equals('NewSecret#2026_OK'),
      );

      // 断言改密成功后：活跃 JWT 已清空、sessionEpoch 已递增、鸿蒙旧快照已清零，而本机应用锁 verifier 100% 原样保留！
      expect(net.sessionVault.currentRecord.jwtToken, isNull);
      expect(
        net.sessionVault.currentRecord.sessionEpoch,
        equals(epochBeforeChange + 1),
      );
      expect(
        net.activeScopeCubit.state.snapshot.hasAuthenticatedSession,
        isFalse,
      );
      expect(
        await tester.runAsync<bool>(net.ohosBridge.isClearRequired),
        isFalse,
      );
      expect(
        net.ohosDriver.rawLegacyPrefs.containsKey('monthIncomeText'),
        isFalse,
      );
      expect(
        await tester.runAsync<String?>(
          () => net.vault.read(
            namespace: VaultNamespace.appLockVerifier,
            key: LegacyStorageKeys.v3AppLockVerifier,
          ),
        ),
        equals(preservedLocalAppLockVerifier),
      );

      // 补充验证旧节点 passwordRsaTransportSupported == false 分支直传标准字段且不附带 rsaEncrypted: true
      serverSupportsRsaPwdChange = false;
      await tester.runAsync<void>(() async {
        await net.sessionVault.establishSession(
          serverId: origin.originId,
          serverBaseUrl: 'https://127.0.0.1:${server.port}',
          userId: 601,
          jwtToken: _buildTestJwt(userId: 601, tag: 'legacy_pwd'),
        );
        await authService.changeLoginPasswordAndEvictSession(
          origin: origin,
          oldPassword: 'LegacyOld#1',
          newPassword: 'LegacyNew#2',
          rsaPublicKeyBase64: _kRsaBareBase64Pub,
          passwordRsaTransportSupported: false,
        );
      });
      expect(putPasswordHitCount, equals(2));
      expect(lastPutPwdBody.containsKey('rsaEncrypted'), isFalse);
      expect(lastPutPwdBody['oldPassword'], equals('LegacyOld#1'));
      expect(lastPutPwdBody['newPassword'], equals('LegacyNew#2'));
    });

    testWidgets(
        '#3 applock_recovery 绑定 BusinessModalKind.applockRecovery 只读锁定 serverOrigin + username 并复用受认证 HTTPS + RSA /login 重设 PIN',
        (WidgetTester tester) async {
      final _TestNetworkBundle net = _createTestNetworkBundle();
      int onlineLoginVerifyHits = 0;

      final HttpServer server = await _runRealAsync<HttpServer>(tester, () async {
        final HttpServer s = await HttpServer.bindSecure(
          InternetAddress.loopbackIPv4,
          0,
          _buildTlsServerContext(),
        );
        s.listen((HttpRequest req) async {
          req.response.headers.contentType = ContentType.json;
          switch (req.uri.path) {
            case '/getConfig':
              req.response
                  .write('{"code":0,"data":{"isCaptchaOn":false,"serverTimezone":"Asia/Shanghai"}}');
            case '/getRsaPublicKey':
              req.response.write('{"code":0,"data":"$_kRsaBareBase64Pub"}');
            case '/login':
              onlineLoginVerifyHits += 1;
              final Map<String, Object?> body = await _readJsonBody(req);
              final String decrypted =
                  const RsaPasswordEncryptor().decryptPkcs1Base64ForVerification(
                privateKeyPem: _kRsaPrivPem,
                base64CipherText: body['password']! as String,
              );
              expect(body['username'], equals('locked_owner'));
              expect(decrypted, equals('OnlineVerify#2026'));
              req.response.write(
                jsonEncode(<String, Object?>{
                  'code': 0,
                  'data': <String, Object?>{
                    'token': _buildTestJwt(userId: 707, tag: 'recovery'),
                    'currentUser': <String, Object?>{
                      'roleKey': 'common',
                      'permissions': <String>[],
                      'userInfo': <String, Object?>{
                        'userId': 707,
                        'username': 'locked_owner',
                      },
                    },
                  },
                }),
              );
            default:
              req.response
                ..statusCode = 404
                ..write('{"code":404}');
          }
          await req.response.close();
        });
        return s;
      });

      final ServerOriginKey lockedOrigin = ServerOriginKey.fromHostPort(
        host: '127.0.0.1',
        port: server.port,
      );

      final AppLockController appLockCtrl = AppLockController(
        secureVault: net.vault,
        legacyVerifierDriver: net.verifierDriver,
        biometricPort: _SpyBiometricPort(),
        activeSessionVault: net.sessionVault,
        apiClientResolver: net.clientFor,
        monotonicSource: StopwatchMonotonicSource(),
        logger: net.ringLogger,
      );
      addTearDown(() async {
        await appLockCtrl.close();
        await net.dispose();
        await server.close(force: true);
      });

      await tester.runAsync<void>(() async {
        await net.pinStore.savePinAndVerifyReadback(
          origin: lockedOrigin,
          sha256Fingerprint: _kTestCertSha256,
        );
        // 注入损坏 verifier 强制锁定并绑定活跃节点与账号
        await net.vault.write(
          namespace: VaultNamespace.appLockVerifier,
          key: LegacyStorageKeys.v3AppLockEnabled,
          value: 'true',
        );
        await net.vault.write(
          namespace: VaultNamespace.appLockVerifier,
          key: LegacyStorageKeys.v3AppLockVerifier,
          value: 'pin:0:A',
        );
        await appLockCtrl.initializeOnColdBoot(
          lockedServerOrigin: lockedOrigin,
          lockedUsername: 'locked_owner',
          lockedUserId: 707,
        );
      });

      await tester.pumpWidget(
        _wrapTestStage(
          activeScopeCubit: net.activeScopeCubit,
          amountMaskCubit: net.amountMaskCubit,
          modalHostCubit: net.modalHostCubit,
          appLockController: appLockCtrl,
          child: const SizedBox.expand(),
        ),
      );

      net.modalHostCubit.openModal(BusinessModalKind.applockRecovery);
      await tester.pump();
      await tester.runAsync<void>(() async {
        await Future<void>.delayed(const Duration(milliseconds: 40));
      });
      await tester.pumpAndSettle();

      // 只读展示锁定节点与账号，且弹窗内仅存在 1 个可编辑 TextField（密码框，初始为空）
      expect(find.textContaining('127.0.0.1:${server.port}'), findsOneWidget);
      expect(find.text('locked_owner'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      final Finder pwdFinder =
          find.byKey(const ValueKey<String>('modal_applock_password_field'));
      expect(tester.widget<TextField>(pwdFinder).controller!.text, isEmpty);

      await tester.enterText(pwdFinder, 'OnlineVerify#2026');
      await tester.pump();
      final VoidCallback? verifyTap = tester
          .widget<HigButton>(
            find.byKey(const ValueKey<String>('modal_applock_verify_btn')),
          )
          .onPressed;
      expect(verifyTap, isNotNull);
      await tester.runAsync<void>(() async {
        verifyTap!();
        for (int i = 0; i < 30 && onlineLoginVerifyHits == 0; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      await tester.pumpAndSettle();

      expect(onlineLoginVerifyHits, equals(1));
      expect(
        find.byKey(const ValueKey<String>('modal_applock_recovery_pin_setup')),
        findsOneWidget,
      );
    });

    testWidgets(
        '#14 log_detail 在 360pt 窄屏 × 3.0x AX5 极限字阶下零横向像素溢出，且 hideAmounts == true 时自动脱敏 JSON 财务金额',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(360.0, 800.0));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final _TestNetworkBundle net = _createTestNetworkBundle();
      addTearDown(net.dispose);
      net.amountMaskCubit.setHideAmounts(true);

      final PostureMetrics narrow360Posture = PostureMetrics.resolve(
        viewportSize: const Size(360.0, 800.0),
      );

      await tester.pumpWidget(
        _wrapTestStage(
          activeScopeCubit: net.activeScopeCubit,
          amountMaskCubit: net.amountMaskCubit,
          modalHostCubit: net.modalHostCubit,
          posture: narrow360Posture,
          textScale: 3.0,
          child: const SizedBox.expand(),
        ),
      );

      net.modalHostCubit.openModal(
        BusinessModalKind.logDetail,
        payload: const AuditLogDetailModalPayload(
          category: AuditLogDetailCategory.operationLog,
          recordIdText: '99887766',
          title: '账单管理 · 跨币种报销核销',
          statusLabel: '执行异常',
          isSuccess: false,
          timestampText: '2026-12-24 14:30:59',
          username: 'super_long_enterprise_auditor_account_01',
          userIdText: '10086',
          operatorTypeStr: '移动端',
          ipAddress: '2001:0db8:85a3:0000:0000:8a2e:0370:7334',
          location: '新加坡自托管可用区',
          httpMethod: 'POST',
          requestUrl:
              'https://ledger.internal.selfhosted.example.com:8443/prod-api/fortune/bill/v2/reimburse/batch_settle_with_extremely_long_unbroken_trace_path_20261224',
          calledMethod:
              'com.fortuneboot.service.fortune.impl.FortuneBillAtomicCrossCurrencySettlementServiceImpl.executeStrictWriteOffAndSyncBalance()',
          operationParam:
              '{"billId":4096,"amount":8848.55,"convertedAmount":"19200.75","remark":"年度差旅"}',
          operationResult: '{"code":500,"balance":65432.10}',
          errorStack:
              'com.fortuneboot.common.exception.ApiException:OptimisticLockConflict_at_FortuneAccountMapper_updateBalanceWithVersionCheck_line_218',
        ),
      );
      await tester.pumpAndSettle();

      // 1. 3.0x × 360pt 窄屏下零 Flutter 布局越界异常，且弹窗子树内所有 RenderBox 右边界 <= 360.0pt
      expect(tester.takeException(), isNull);
      final Finder modalRoot =
          find.byKey(const ValueKey<String>('modal_log_detail_root'));
      expect(modalRoot, findsOneWidget);

      for (final Element el in find
          .descendant(of: modalRoot, matching: find.byType(Widget))
          .evaluate()) {
        final RenderObject? ro = el.renderObject;
        if (ro is RenderBox && ro.hasSize) {
          final Offset topLeft = ro.localToGlobal(Offset.zero);
          final double rightEdge = topLeft.dx + ro.size.width;
          expect(
            rightEdge,
            lessThanOrEqualTo(360.5),
            reason:
                '组件 ${el.widget.runtimeType} 在 3.0x 360pt 窄屏发生横向越界 ($rightEdge)',
          );
        }
      }

      // 2. hideAmounts == true 时 JSON 中的 8848.55 / 19200.75 / 65432.10 全部被递归脱敏，出现次数严格为 0
      final String joined =
          _collectAllRenderedTextAndSemantics(tester).join('\n');
      expect(joined.contains('8848.55'), isFalse);
      expect(joined.contains('19200.75'), isFalse);
      expect(joined.contains('65432.10'), isFalse);
    });

    testWidgets(
        'G-M2-04 (汇率中心部分) View 5.3 开启 AmountMaskCubit.hideAmounts == true 后正反向汇率及 Semantics 无障碍标签 100% 遮蔽零原值泄漏',
        (WidgetTester tester) async {
      final SemanticsHandle semanticsHandle = tester.ensureSemantics();
      final _TestNetworkBundle net = _createTestNetworkBundle();
      net.activeScopeCubit.establishAuthenticatedSession(
        serverId: 'https://127.0.0.1:8443',
        userId: 1,
        username: 'admin',
        roleKey: 'admin',
        permissions: const <String>{'*:*:*'},
      );

      final CurrenciesCubit fxCubit = CurrenciesCubit(
        apiService: CurrenciesApiService(apiClientProvider: () => null),
        activeScopeCubit: net.activeScopeCubit,
      );
      addTearDown(() async {
        await fxCubit.close();
        await net.dispose();
      });

      // 直接水合真实高精度汇率快照：USD->CNY 7.2450 (反向 0.1380) 与 USD->EUR 0.9215 (反向 1.0852)
      fxCubit.emit(
        CurrenciesCenterState(
          baseCurrency: 'USD',
          allRates: <FortuneCurrencyVo>[
            FortuneCurrencyVo(
              currencyName: 'CNY',
              rate: Decimal.parse('7.2450'),
              baseCurrency: 'USD',
            ),
            FortuneCurrencyVo(
              currencyName: 'EUR',
              rate: Decimal.parse('0.9215'),
              baseCurrency: 'USD',
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        _wrapTestStage(
          activeScopeCubit: net.activeScopeCubit,
          amountMaskCubit: net.amountMaskCubit,
          modalHostCubit: net.modalHostCubit,
          child: CurrenciesCenterView(cubit: fxCubit),
        ),
      );
      await tester.pumpAndSettle();

      // 未遮蔽时正反向汇率清晰可见
      expect(find.text('1 CNY = 0.1380 USD'), findsOneWidget);
      expect(find.text('反向 1 USD = 7.2450 CNY'), findsOneWidget);
      expect(find.text('1 EUR = 1.0852 USD'), findsOneWidget);
      expect(find.text('反向 1 USD = 0.9215 EUR'), findsOneWidget);

      // 开启 hideAmounts == true 后：正反向汇率及整棵 Semantics 树原值出现次数严格为 0！
      net.amountMaskCubit.setHideAmounts(true);
      await tester.pumpAndSettle();

      expect(find.text('1 CNY = •••• USD'), findsOneWidget);
      expect(find.text('反向 1 USD = •••• CNY'), findsOneWidget);
      expect(find.text('1 EUR = •••• USD'), findsOneWidget);
      expect(find.text('反向 1 USD = •••• EUR'), findsOneWidget);

      final List<String> allRendered =
          _collectAllRenderedTextAndSemantics(tester);
      for (final String entry in allRendered) {
        expect(entry.contains('7.245'), isFalse, reason: '泄漏正向汇率: $entry');
        expect(entry.contains('0.138'), isFalse, reason: '泄漏反向汇率: $entry');
        expect(entry.contains('0.9215'), isFalse, reason: '泄漏正向汇率: $entry');
        expect(entry.contains('1.0852'), isFalse, reason: '泄漏反向汇率: $entry');
      }
      semanticsHandle.dispose();
    });
  });
}

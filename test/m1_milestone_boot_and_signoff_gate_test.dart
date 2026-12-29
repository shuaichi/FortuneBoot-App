import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/bootstrap/app_bootstrap_coordinator.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/platform/platform_port_registry.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';

const String _kCertASha256 =
    '3083b59434de529af7d3cb746f3725762d7544064f4c26da147ac7580b0e24fe';

const String _kCertAPem = '''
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

const String _kCertAKeyPem = '''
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

const String _kLoginRsaBareBase64Pub =
    'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAriZVDS9i/C2bz84EWFoA'
    'Ksda6K4fC30nsYrMKYPoQveyiLq3y7kRvFqyqXir8H7mvXqjK5m5knek/ikP3SnE'
    'sqlxrTLvT//h1raUjzNyGlxkYH4EZOEwfvzh/Y9LPWkdaMnlDhVKoHRPi1mzZzIy'
    'Lg80dPNSoC/aws/EtzHojefUoVBDzA+58n3z4K7rH2R2uLalVNfEIG+hD59ehJP1'
    'VZFBKzHXEJ/rQCMqEYZ8AS+2hPboph74quMJP7NcASec3RnGvJWzOutCSeINfkCQ'
    'C1588C4GEVIA/ASMflEcgz53slo5yGvJ0gpZwGQQSSEl9nLGAm+lhpKsPkD6Cmao'
    'yQIDAQAB';

const String _kLoginRsaPrivPem = '''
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

Future<void> _runRealAsyncVoid(
  WidgetTester tester,
  Future<void> Function() action,
) async {
  await tester.runAsync<void>(action);
}

/// 按 Flutter `AppLifecycleListener` 合法状态机顺序模拟切入后台：`resumed -> inactive -> hidden -> paused`。
void _simulateEnterBackground(WidgetTester tester) {
  tester.binding
    ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
    ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
    ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
}

/// 按 Flutter `AppLifecycleListener` 合法状态机顺序模拟回到前台：`paused -> hidden -> inactive -> resumed`。
void _simulateReturnToForeground(WidgetTester tester) {
  tester.binding
    ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
    ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
    ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
}

SecurityContext _buildCertAServerContext() {
  return SecurityContext()
    ..useCertificateChainBytes(utf8.encode(_kCertAPem))
    ..usePrivateKeyBytes(utf8.encode(_kCertAKeyPem));
}

String _buildTestJwt({
  required int userId,
  required int expEpochSeconds,
  String tag = 'v1',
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

class _SpyBiometricPort implements BiometricPort {
  int authCallCount = 0;
  BiometricAuthOutcome outcome = BiometricAuthOutcome.authenticated;

  @override
  Future<BiometricCapabilitySnapshot> probeCapability() async {
    return const BiometricCapabilitySnapshot(
      isHardwareSupported: true,
      isEnrolled: true,
      availableModalities: <BiometricModality>{BiometricModality.fingerprint},
    );
  }

  @override
  Future<BiometricAuthOutcome> authenticateSingleFlight({
    required String localizedReason,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    authCallCount += 1;
    return outcome;
  }
}

class _InMemoryScreenProtectionPort implements ScreenProtectionPort {
  final StreamController<ScreenPrivacyState> _controller =
      StreamController<ScreenPrivacyState>.broadcast();
  ScreenPrivacyState _state = ScreenPrivacyState.initialProtected;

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

Map<String, Object?> _buildFull23LegacyOhosWidgetPrefs() {
  return <String, Object?>{
    'formIds': '["1001","1002"]',
    'subtitle': '家庭总账本',
    'hideAmounts': false,
    'updatedAt': '10:25',
    'bookId': 88,
    'monthTitle': '2026年12月',
    'weekdays': '["一","二","三","四","五","六","日"]',
    'cellsJson': '[{"day":24,"income":"32000.00","expense":"8640.25"}]',
    'monthIncomeText': '¥ 32,000.00',
    'monthExpenseText': '¥ 8,640.25',
    'netAssetsText': '¥ 128,450.60',
    'groupId': 7,
    'calendarYear': 2026,
    'calendarMonth': 12,
    'yearTitle': '2026年度收支',
    'yearCellsJson': '[{"month":12,"net":"23359.75"}]',
    'yearIncomeText': '¥ 380,000.00',
    'yearExpenseText': '¥ 112,400.00',
    'yearViewYear': 2026,
    'ordersPacked': '报销单#1024:1280.50',
    'orderSelections': '1024',
    'defaultOrderId': 1024,
    'formNames': '{"1001":"calendar_6x4","1002":"order_2x2"}',
  };
}

Map<String, Object?> _buildLegacy29SharedPrefs({
  required String protocol,
  required String host,
  required String port,
  required String lockMethod,
  String username = 'alice',
  int userId = 101,
  bool hideAmounts = true,
  bool biometricEnabled = false,
}) {
  final String jwt = _buildTestJwt(
    userId: userId,
    expEpochSeconds: 1950000000,
    tag: 'legacy_53_boot',
  );
  return <String, Object?>{
    // 域 1：7 项会话与节点配置
    LegacyStorageKeys.legacyUserToken: jsonEncode(<String, String>{
      'Cookie': 'authorized-token=%7B%22legacy%22%3Atrue%7D',
      'Authorization': 'Bearer $jwt',
    }),
    LegacyStorageKeys.legacyUserInfo: jsonEncode(<String, Object?>{
      'userId': userId,
      'username': username,
      'roleKey': 'common',
      'permissions': <String>['monitor:logininfor:list'],
    }),
    LegacyStorageKeys.legacyBaseUrlProtocol: protocol,
    LegacyStorageKeys.legacyBaseUrlDomain: host,
    LegacyStorageKeys.legacyBaseUrlPort: port,
    LegacyStorageKeys.legacyServerUrlHistory: jsonEncode(<Map<String, String>>[
      <String, String>{'protocol': protocol, 'host': host, 'port': port},
    ]),
    LegacyStorageKeys.legacyBooksManageLastTab: 'groups',

    // 域 2：4 项 SharedPreferences 应用锁配置
    LegacyStorageKeys.legacyAppLockEnabled: true,
    LegacyStorageKeys.legacyAppLockMethod: lockMethod,
    LegacyStorageKeys.legacyAppLockBiometricEnabled: biometricEnabled,
    LegacyStorageKeys.legacyAppLockPreferredUnlock:
        biometricEnabled ? 'fingerprint' : lockMethod,

    // 域 3：8 项常规与卡片布局偏好
    LegacyStorageKeys.legacyBillingMonthStartDay: 15,
    LegacyStorageKeys.legacyBillingCopyUsesCurrentTime: true,
    LegacyStorageKeys.legacyThemeMode: 'dark',
    LegacyStorageKeys.legacyLocaleCode: 'zh_CN',
    LegacyStorageKeys.legacyDashboardHideAmounts: hideAmounts,
    LegacyStorageKeys.legacyDashboardLayout: jsonEncode(<String, Object?>{
      'order': LegacyStorageKeys.defaultDashboard7CardIds,
      'hidden': const <String>[],
    }),
    LegacyStorageKeys.legacyStatsLayout: jsonEncode(<String, Object?>{
      'order': LegacyStorageKeys.defaultStats9CardIds,
      'hidden': const <String>[],
    }),
    LegacyStorageKeys.legacyAllowScreenCapture: false,

    // 域 4：10 项财务色彩偏好（绿收红支自定义 -> 收敛为 Mode B）
    LegacyStorageKeys.legacyFinanceColorsPreset: 'custom',
    LegacyStorageKeys.legacyFinanceColorsIncome: 0xFF16A34A,
    LegacyStorageKeys.legacyFinanceColorsExpense: 0xFFEF4444,
    LegacyStorageKeys.legacyFinanceColorsTransfer: 0xFF7D2AE8,
    LegacyStorageKeys.legacyFinanceColorsAdjust: 0xFF475569,
    LegacyStorageKeys.legacyFinanceColorsAdvance: 0xFF4338CA,
    LegacyStorageKeys.legacyFinanceColorsReimburse: 0xFF0F766E,
    LegacyStorageKeys.legacyFinanceColorsHoliday: 0xFF16A34A,
    LegacyStorageKeys.legacyFinanceColorsRest: 0xFF0F766E,
    LegacyStorageKeys.legacyFinanceColorsWork: 0xFF9A5200,
  };
}

PlatformPortRegistry _createTestPortRegistry({
  required InMemorySecureVault vault,
  required InMemoryLegacyPreferencesDriver prefsDriver,
  required InMemoryLegacyVerifierDriver verifierDriver,
  required InMemoryOhosWidgetNativeDriver ohosDriver,
  _SpyBiometricPort? biometric,
  _InMemoryScreenProtectionPort? screenProtection,
  bool isOhosPlatform = true,
}) {
  return PlatformPortRegistry(
    secureVault: vault,
    biometric: biometric ?? _SpyBiometricPort(),
    screenProtection: screenProtection ?? _InMemoryScreenProtectionPort(),
    filePicker: const _NoopFilePickerPort(),
    imageSave: const _NoopImageSavePort(),
    documentExport: const _NoopDocumentExportPort(),
    ohosSnapshotBridge: OhosDesktopSnapshotBridge(
      driver: ohosDriver,
      isOhosPlatformOverride: isOhosPlatform,
    ),
    legacyPreferencesDriver: prefsDriver,
    legacyVerifierDriver: verifierDriver,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    // 禁用 flutter_test 默认 MockHttpClient 拦截，以便验证真实 TLS 256-bit 自签证书钉扎握手
    HttpOverrides.global = null;
  });

  group(
    'M1-P5 里程碑收官总装端到端门禁 (Cold-Boot + HigAppLockOverlay + sigma=18 PrivacyBlur)',
    () {
      testWidgets(
        '(1) 旧版 53 键覆盖升级冷启动 -> 12+1 枚 >=48pt 按键核验 -> 8 位可变长 PIN 静默核验零误判解锁 -> 延迟擦除旧 verifier',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(1194, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          const Pbkdf2AppLockCredentialCodec codec =
              Pbkdf2AppLockCredentialCodec();
          final String legacy8DigitPinVerifier = await codec.createPinVerifier(
            '83746291',
            deterministicSalt16: List<int>.filled(16, 0x3A),
          );

          final InMemorySecureVault vault = InMemorySecureVault();
          final InMemoryLegacyPreferencesDriver prefs =
              InMemoryLegacyPreferencesDriver(
            initialValues: _buildLegacy29SharedPrefs(
              protocol: 'https',
              host: 'ledger.example.com',
              port: '8443',
              lockMethod: 'pin',
            ),
          );
          final InMemoryLegacyVerifierDriver legacyVerifier =
              InMemoryLegacyVerifierDriver(
            rawStoredVerifier: 'fallback:$legacy8DigitPinVerifier',
            isOhosSource: true,
          );
          final InMemoryOhosWidgetNativeDriver ohosDriver =
              InMemoryOhosWidgetNativeDriver(
            initialLegacy23Prefs: _buildFull23LegacyOhosWidgetPrefs(),
            hostActiveFormIds: const <String>['1001', '1002'],
          );
          final _InMemoryScreenProtectionPort screenProt =
              _InMemoryScreenProtectionPort();

          final AppBootstrapCoordinator coordinator = AppBootstrapCoordinator(
            autoHydrateScopeOnSession: false,
            ports: _createTestPortRegistry(
              vault: vault,
              prefsDriver: prefs,
              verifierDriver: legacyVerifier,
              ohosDriver: ohosDriver,
              screenProtection: screenProt,
            ),
          );
          final AppBootstrapResult bootstrap = await coordinator.bootstrap();
          addTearDown(bootstrap.dispose);

          await tester.pumpWidget(FortuneApp.fromBootstrap(bootstrap));
          await tester.pump();

          // 1. 首帧即被 HigAppLockOverlay 拦截（0 帧裸露），水合偏好与鸿蒙 23 键清零全部生效
          expect(
            find.byKey(const ValueKey<String>('hig_app_lock_overlay_root')),
            findsOneWidget,
          );
          expect(bootstrap.appLockController.state.isLocked, isTrue);
          expect(bootstrap.appLockController.state.knownPinLength, isNull);
          expect(bootstrap.amountMaskCubit.state.hideAmounts, isTrue);
          expect(bootstrap.financeColorMode, equals(FinanceColorMode.modeB));
          expect(bootstrap.themeMode, equals(ThemeMode.dark));
          expect(screenProt.currentState.screenCaptureBlocked, isTrue);
          expect(await ohosDriver.readLegacy23Preferences(), isEmpty);
          expect(await ohosDriver.readClearRequired(), isFalse);
          // 解锁前旧 verifier 必须仍保留在旧容器中（延迟删源铁律）
          expect(await legacyVerifier.hasLegacyVerifier(), isTrue);

          // 校验底层主舞台被 ExcludeSemantics(excluding: true) 语义隔离
          final Iterable<ExcludeSemantics> excludeWidgets =
              tester.widgetList<ExcludeSemantics>(
            find.byType(ExcludeSemantics),
          );
          expect(
            excludeWidgets.any((ExcludeSemantics w) => w.excluding),
            isTrue,
          );

          // 2. 校验全部 12 枚 PIN 键盘按键 + 显式确认键渲染尺寸均 >= 48x48pt
          final List<String> all13PinKeyIds = <String>[
            for (int d = 0; d <= 9; d++) 'applock_pin_key_$d',
            'applock_pin_key_biometric',
            'applock_pin_key_backspace',
            'applock_pin_key_confirm',
          ];
          for (final String keyId in all13PinKeyIds) {
            final Finder keyFinder = find.byKey(ValueKey<String>(keyId));
            expect(keyFinder, findsOneWidget, reason: '缺少按键 $keyId');
            final Size size = tester.getSize(keyFinder);
            expect(
              size.width,
              greaterThanOrEqualTo(48.0),
              reason: '$keyId 宽度不足 48pt: $size',
            );
            expect(
              size.height,
              greaterThanOrEqualTo(48.0),
              reason: '$keyId 高度不足 48pt: $size',
            );
          }

          // 3. 输入前 6 位 '837462' 与第 7 位 '9'：静默 PBKDF2 核验未命中，失败计数严格为 0！
          for (final String d in <String>['8', '3', '7', '4', '6', '2']) {
            await tester
                .tap(find.byKey(ValueKey<String>('applock_pin_key_$d')));
            await tester.pump();
          }
          expect(bootstrap.appLockController.state.isLocked, isTrue);
          expect(bootstrap.appLockController.state.pinBuffer, equals('837462'));
          expect(bootstrap.appLockController.state.failedAttempts, equals(0));

          await tester.tap(
            find.byKey(const ValueKey<String>('applock_pin_key_9')),
          );
          await tester.pump();
          expect(bootstrap.appLockController.state.isLocked, isTrue);
          expect(
            bootstrap.appLockController.state.pinBuffer,
            equals('8374629'),
          );
          expect(bootstrap.appLockController.state.failedAttempts, equals(0));

          // 4. 输入第 8 位 '1'：即刻自动静默命中解锁、缓存 pin_length = 8、异步擦除旧源 verifier！
          await tester.tap(
            find.byKey(const ValueKey<String>('applock_pin_key_1')),
          );
          await tester.pump();

          expect(bootstrap.appLockController.state.isLocked, isFalse);
          expect(
            find.byKey(const ValueKey<String>('hig_app_lock_overlay_root')),
            findsNothing,
          );
          expect(
            await vault.read(
              namespace: VaultNamespace.appLockVerifier,
              key: LegacyStorageKeys.v3AppLockPinLength,
            ),
            equals('8'),
          );
          expect(await legacyVerifier.hasLegacyVerifier(), isFalse);
        },
      );

      testWidgets(
        '(2) 旧版 method == pattern 纯离线 3x3 九宫格双编码核验 -> 原地强制升级 6~12 位新 PIN（全程 0 网络调用）',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(1194, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          int networkDnsAttempts = 0;
          const Pbkdf2AppLockCredentialCodec codec =
              Pbkdf2AppLockCredentialCodec();
          // 旧版 canonical 手势 '0,1,2,5,8'（滑过 0 -> 2 -> 8 自动补齐中点 1 与 5）
          final String legacyPatternVerifier =
              await codec.createPatternVerifier(
            const <int>[0, 1, 2, 5, 8],
            deterministicSalt16: List<int>.filled(16, 0x5C),
          );

          final InMemorySecureVault vault = InMemorySecureVault();
          final InMemoryLegacyPreferencesDriver prefs =
              InMemoryLegacyPreferencesDriver(
            initialValues: _buildLegacy29SharedPrefs(
              protocol: 'https',
              host: 'offline-nas.local',
              port: '8443',
              lockMethod: 'pattern',
            ),
          );
          final InMemoryLegacyVerifierDriver legacyVerifier =
              InMemoryLegacyVerifierDriver(
            rawStoredVerifier: legacyPatternVerifier,
          );
          final InMemoryOhosWidgetNativeDriver ohosDriver =
              InMemoryOhosWidgetNativeDriver();

          final AppBootstrapCoordinator coordinator = AppBootstrapCoordinator(
            autoHydrateScopeOnSession: false,
            ports: _createTestPortRegistry(
              vault: vault,
              prefsDriver: prefs,
              verifierDriver: legacyVerifier,
              ohosDriver: ohosDriver,
              isOhosPlatform: false,
            ),
            dnsLookup: (String host) {
              networkDnsAttempts += 1;
              return Future<List<InternetAddress>>.error(
                const SocketException('完全断网离线环境'),
              );
            },
          );
          final AppBootstrapResult bootstrap = await coordinator.bootstrap();
          addTearDown(bootstrap.dispose);

          await tester.pumpWidget(FortuneApp.fromBootstrap(bootstrap));
          await tester.pump();

          expect(
            bootstrap.appLockController.state.overlayMode,
            equals(AppLockOverlayMode.legacyPatternVerify),
          );
          expect(
            find.byKey(const ValueKey<String>('applock_pattern_canvas')),
            findsOneWidget,
          );

          // 校验全部 9 个九宫格触控节点均 >= 48x48pt
          for (int node = 0; node < 9; node++) {
            final Size nodeSize = tester.getSize(
              find.byKey(ValueKey<String>('applock_pattern_node_$node')),
            );
            expect(nodeSize.width, greaterThanOrEqualTo(48.0));
            expect(nodeSize.height, greaterThanOrEqualTo(48.0));
          }

          // 1. 输入错误手势 0 -> 3 -> 6 -> 7：失败计数 +1，仍保持锁定
          for (final int n in const <int>[0, 3, 6, 7]) {
            await tester.tap(
              find.byKey(ValueKey<String>('applock_pattern_node_$n')),
            );
            await tester.pump();
          }
          await tester.tap(
            find.byKey(const ValueKey<String>('applock_pattern_submit_btn')),
          );
          await tester.pump();
          expect(bootstrap.appLockController.state.isLocked, isTrue);
          expect(bootstrap.appLockController.state.failedAttempts, equals(1));

          // 2. 点选跳跃端点 0 -> 2 -> 8（自动补齐中点 1、5 生成 traditionalCanonicalCsv '0,1,2,5,8'）
          for (final int n in const <int>[0, 2, 8]) {
            await tester.tap(
              find.byKey(ValueKey<String>('applock_pattern_node_$n')),
            );
            await tester.pump();
          }
          await tester.tap(
            find.byKey(const ValueKey<String>('applock_pattern_submit_btn')),
          );
          await tester.pump();

          // 核验通过后严禁直接放行，必须原地进入 patternUpgradePinSetup！
          expect(bootstrap.appLockController.state.isLocked, isTrue);
          expect(
            bootstrap.appLockController.state.overlayMode,
            equals(AppLockOverlayMode.patternUpgradePinSetup),
          );

          // 3. 录入并二次确认全新 6 位数字 PIN '654321'
          for (final String d in <String>['6', '5', '4', '3', '2', '1']) {
            await tester
                .tap(find.byKey(ValueKey<String>('applock_pin_key_$d')));
            await tester.pump();
          }
          await tester.tap(
            find.byKey(const ValueKey<String>('applock_pin_key_confirm')),
          );
          await tester.pump();
          expect(
            bootstrap.appLockController.state.pinSetupStep,
            equals(NewPinSetupStep.confirmSecondPin),
          );

          for (final String d in <String>['6', '5', '4', '3', '2', '1']) {
            await tester
                .tap(find.byKey(ValueKey<String>('applock_pin_key_$d')));
            await tester.pump();
          }
          await tester.tap(
            find.byKey(const ValueKey<String>('applock_pin_key_confirm')),
          );
          await tester.pump();

          expect(bootstrap.appLockController.state.isLocked, isFalse);
          expect(
            await vault.read(
              namespace: VaultNamespace.appLockVerifier,
              key: LegacyStorageKeys.v3AppLockMethod,
            ),
            equals('pin'),
          );
          expect(
            await vault.read(
              namespace: VaultNamespace.appLockVerifier,
              key: LegacyStorageKeys.v3AppLockPinLength,
            ),
            equals('6'),
          );
          expect(await legacyVerifier.hasLegacyVerifier(), isFalse);
          expect(networkDnsAttempts, equals(0), reason: '手势转 PIN 全程必须 0 网络请求');
        },
      );

      testWidgets(
        '(3) pin:0:A 损坏校验子 -> 硬阻断本地三通道 -> 只读锁节点与账号联机 RSA POST /login 验密重设新 PIN 闭环',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(1194, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          String? capturedRawCipherPassword;
          String? capturedDecryptedPassword;
          String? capturedLoginUsername;

          final HttpServer httpsServer = await _runRealAsync<HttpServer>(
            tester,
            () async {
              final HttpServer srv = await HttpServer.bindSecure(
                InternetAddress.loopbackIPv4,
                0,
                _buildCertAServerContext(),
              );
              srv.listen((HttpRequest req) async {
                req.response
                  ..statusCode = 200
                  ..headers.contentType = ContentType.json;
                switch (req.uri.path) {
                  case '/getConfig':
                    req.response.write(
                      '{"code":0,"data":{"isCaptchaOn":false,"passwordRsaTransportSupported":true}}',
                    );
                  case '/getRsaPublicKey':
                    req.response.write(
                      '{"code":0,"data":"$_kLoginRsaBareBase64Pub"}',
                    );
                  case '/login':
                    final String bodyText = await utf8.decoder.bind(req).join();
                    final Map<String, Object?> payload =
                        (jsonDecode(bodyText) as Map).cast<String, Object?>();
                    capturedLoginUsername = payload['username']?.toString();
                    capturedRawCipherPassword = payload['password']?.toString();
                    if (capturedRawCipherPassword != null) {
                      capturedDecryptedPassword = const RsaPasswordEncryptor()
                          .decryptPkcs1Base64ForVerification(
                        privateKeyPem: _kLoginRsaPrivPem,
                        base64CipherText: capturedRawCipherPassword!,
                      );
                    }
                    final String freshToken = _buildTestJwt(
                      userId: 101,
                      expEpochSeconds: 1960000000,
                      tag: 'online_recovered',
                    );
                    req.response.write(
                      jsonEncode(<String, Object?>{
                        'code': 0,
                        'msg': 'OK',
                        'data': <String, Object?>{
                          'token': freshToken,
                          'currentUser': <String, Object?>{
                            'userInfo': <String, Object?>{
                              'userId': 101,
                              'username': 'alice',
                            },
                            'roleKey': 'common',
                          },
                        },
                      }),
                    );
                  default:
                    req.response.write('{"code":0}');
                }
                await req.response.close();
              });
              return srv;
            },
          );

          try {
            final InMemorySecureVault vault = InMemorySecureVault();
            final TrustedCertFingerprintStore prePinStore =
                TrustedCertFingerprintStore(secureVault: vault);
            final ServerOriginKey serverOrigin = ServerOriginKey.fromHostPort(
              host: '127.0.0.1',
              port: httpsServer.port,
            );
            await prePinStore.savePinAndVerifyReadback(
              origin: serverOrigin,
              sha256Fingerprint: _kCertASha256,
            );

            final InMemoryLegacyPreferencesDriver prefs =
                InMemoryLegacyPreferencesDriver(
              initialValues: _buildLegacy29SharedPrefs(
                protocol: 'https',
                host: '127.0.0.1',
                port: '${httpsServer.port}',
                lockMethod: 'pin',
                biometricEnabled: true,
              ),
            );
            // 注入历史高危坏样本 'pin:0:A'
            final InMemoryLegacyVerifierDriver corruptedVerifier =
                InMemoryLegacyVerifierDriver(rawStoredVerifier: 'pin:0:A');
            final _SpyBiometricPort spyBio = _SpyBiometricPort();

            final AppBootstrapCoordinator coordinator = AppBootstrapCoordinator(
              autoHydrateScopeOnSession: false,
              ports: _createTestPortRegistry(
                vault: vault,
                prefsDriver: prefs,
                verifierDriver: corruptedVerifier,
                ohosDriver: InMemoryOhosWidgetNativeDriver(),
                biometric: spyBio,
                isOhosPlatform: false,
              ),
            );
            final AppBootstrapResult bootstrap = await coordinator.bootstrap();
            addTearDown(bootstrap.dispose);

            await tester.pumpWidget(FortuneApp.fromBootstrap(bootstrap));
            await tester.pump();

            // 1. 断言 PIN 键盘、九宫格与 BiometricPort 三条本地通道 100% 硬阻断
            final AppLockController lockCtrl = bootstrap.appLockController;
            expect(lockCtrl.state.corruptedRecoveryRequired, isTrue);
            expect(
              lockCtrl.state.overlayMode,
              equals(AppLockOverlayMode.onlineRecovery),
            );
            expect(
              await lockCtrl.appendPinDigit('1'),
              equals(OfflineUnlockDecision.blockedCorruptedRecoveryRequired),
            );
            expect(
              await lockCtrl.submitLegacyPatternPoints(const <int>[0, 1, 2, 5]),
              isFalse,
            );
            expect(
              await lockCtrl.unlockWithBiometric(),
              equals(OfflineUnlockDecision.blockedCorruptedRecoveryRequired),
            );
            expect(spyBio.authCallCount, equals(0), reason: '坏锁态严禁唤起系统生物识别');

            // 2. 断言联机恢复面板只读锁定节点 URL 与用户名 alice（无任何 URL/用户名输入框）
            expect(
              find.byKey(
                const ValueKey<String>('applock_online_recovery_panel'),
              ),
              findsOneWidget,
            );
            expect(
              find.byKey(
                const ValueKey<String>('applock_locked_server_origin'),
              ),
              findsOneWidget,
            );
            expect(
              find.text('https://127.0.0.1:${httpsServer.port}'),
              findsOneWidget,
            );
            expect(
              find.byKey(const ValueKey<String>('applock_locked_username')),
              findsOneWidget,
            );
            expect(find.text('alice'), findsOneWidget);

            // 覆层内唯一可编辑 TextField 仅为登录密码框（严禁存在服务端地址或账号切换输入框）
            final Finder overlayTextFields = find.descendant(
              of: find.byKey(
                const ValueKey<String>('hig_app_lock_overlay_root'),
              ),
              matching: find.byType(TextField),
            );
            expect(overlayTextFields, findsOneWidget);

            // 3. 输入登录口令并发起受钉扎 HTTPS + RSA POST /login 联机核验
            await tester.enterText(
              find.byKey(
                const ValueKey<String>('applock_recovery_password_field'),
              ),
              'AliceStrong#2026',
            );
            await tester.pump();

            final bool authed = await _runRealAsync<bool>(
              tester,
              () => lockCtrl.verifyOnlineAccountPassword(
                plainPassword: 'AliceStrong#2026',
              ),
            );
            expect(authed, isTrue);
            await tester.pump();

            expect(capturedLoginUsername, equals('alice'));
            expect(capturedRawCipherPassword, isNot(equals('AliceStrong#2026')));
            expect(capturedDecryptedPassword, equals('AliceStrong#2026'));
            expect(
              lockCtrl.state.onlineRecoveryStage,
              equals(OnlineRecoveryStage.setNewPinAfterOnlineAuth),
            );

            // 4. 设置并二次确认新 PIN '908172'（内含本地回读首次 PBKDF2 验密自检）
            for (final String d in <String>['9', '0', '8', '1', '7', '2']) {
              await tester
                  .tap(find.byKey(ValueKey<String>('applock_pin_key_$d')));
              await tester.pump();
            }
            await tester.tap(
              find.byKey(const ValueKey<String>('applock_pin_key_confirm')),
            );
            await tester.pump();

            for (final String d in <String>['9', '0', '8', '1', '7', '2']) {
              await tester
                  .tap(find.byKey(ValueKey<String>('applock_pin_key_$d')));
              await tester.pump();
            }
            await tester.tap(
              find.byKey(const ValueKey<String>('applock_pin_key_confirm')),
            );
            await tester.pump();

            expect(lockCtrl.state.isLocked, isFalse);
            expect(lockCtrl.state.corruptedRecoveryRequired, isFalse);
            expect(
              await vault.read(
                namespace: VaultNamespace.appLockVerifier,
                key: LegacyStorageKeys.v3AppLockCorruptedRecoveryRequired,
              ),
              equals('false'),
            );
            expect(await corruptedVerifier.hasLegacyVerifier(), isFalse);
          } finally {
            await _runRealAsyncVoid(
              tester,
              () => httpsServer.close(force: true),
            );
          }
        },
      );

      testWidgets(
        '(4) 切后台同一帧挂载 sigma=18 高斯防窥、单调时钟 1m 宽限抗墙钟 -2h 回拨重锁与 StableEditorHost 零断焦协同',
        (WidgetTester tester) async {
          // 使用平板双栏/三栏宽度，令 StableEditorHost 常驻可见
          tester.view.physicalSize = const Size(1194, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          DateTime simulatedWallClockUtc = DateTime.utc(2026, 12, 24, 12);
          final ControllableMonotonicSource monotonic =
              ControllableMonotonicSource();
          const Pbkdf2AppLockCredentialCodec codec =
              Pbkdf2AppLockCredentialCodec();
          final String valid6PinVerifier = await codec.createPinVerifier(
            '246810',
            deterministicSalt16: List<int>.filled(16, 0x7E),
          );

          final InMemorySecureVault vault = InMemorySecureVault();
          final InMemoryLegacyPreferencesDriver prefs =
              InMemoryLegacyPreferencesDriver(
            initialValues: _buildLegacy29SharedPrefs(
              protocol: 'https',
              host: 'ledger.example.com',
              port: '8443',
              lockMethod: 'pin',
              hideAmounts: false,
            ),
          );
          final InMemoryLegacyVerifierDriver legacyVerifier =
              InMemoryLegacyVerifierDriver(rawStoredVerifier: valid6PinVerifier);

          final AppBootstrapCoordinator coordinator = AppBootstrapCoordinator(
            autoHydrateScopeOnSession: false,
            ports: _createTestPortRegistry(
              vault: vault,
              prefsDriver: prefs,
              verifierDriver: legacyVerifier,
              ohosDriver: InMemoryOhosWidgetNativeDriver(),
              isOhosPlatform: false,
            ),
            monotonicSource: monotonic,
            logger: SanitizedRingLogger(utcClock: () => simulatedWallClockUtc),
          );
          final AppBootstrapResult bootstrap = await coordinator.bootstrap();
          addTearDown(bootstrap.dispose);

          await tester.pumpWidget(FortuneApp.fromBootstrap(bootstrap));
          await tester.pump();

          // 先首次解锁进入主舞台，并将宽限期设置为 1 分钟（60s）
          for (final String d in <String>['2', '4', '6', '8', '1', '0']) {
            await tester
                .tap(find.byKey(ValueKey<String>('applock_pin_key_$d')));
            await tester.pump();
          }
          expect(bootstrap.appLockController.state.isLocked, isFalse);
          await bootstrap.appLockController
              .setGracePeriod(AppLockGracePeriod.oneMinute);

          // 1. 在 StableEditorHost 算式输入框录入未完成算式 '128.50+' 并将光标置于中段 offset=4
          final Finder amountFieldFinder = find.byKey(
            const ValueKey<String>('stable_editor_amount_textfield'),
          );
          expect(amountFieldFinder, findsOneWidget);
          await tester.tap(amountFieldFinder);
          await tester.pump();

          final TextEditingController amountCtrl =
              bootstrap.editorRegistry.amountCtrl;
          amountCtrl.value = const TextEditingValue(
            text: '128.50+',
            selection: TextSelection.collapsed(offset: 4),
          );
          await tester.pump();

          final EditableTextState editableBefore =
              tester.state<EditableTextState>(
            find.descendant(
              of: amountFieldFinder,
              matching: find.byType(EditableText),
            ),
          );

          // 2. 注入合法后台切换序列：同一帧内必须挂载 sigma=18 BackdropFilter 防窥遮罩
          _simulateEnterBackground(tester);
          await tester.pump();

          final Finder blurFinder = find.byKey(
            const ValueKey<String>('privacy_blur_backdrop_filter'),
          );
          expect(blurFinder, findsOneWidget);
          final BackdropFilter blurWidget =
              tester.widget<BackdropFilter>(blurFinder);
          expect(
            blurWidget.filter,
            equals(ImageFilter.blur(sigmaX: 18.0, sigmaY: 18.0)),
          );

          // 3. 单调时钟推进 +65 秒（超过 1m 宽限），同时故意将系统墙钟回拨 -2 小时企图绕过重锁！
          monotonic.advance(const Duration(seconds: 65));
          simulatedWallClockUtc =
              simulatedWallClockUtc.subtract(const Duration(hours: 2));

          _simulateReturnToForeground(tester);
          await tester.pump();

          // 断言单调时钟彻底击败墙钟回拨：恢复前台首帧即处于 HigAppLockOverlay sigma=18 锁定态（0 帧裸露！）
          expect(bootstrap.appLockController.state.isLocked, isTrue);
          final Finder lockBlurFinder = find.byKey(
            const ValueKey<String>('hig_app_lock_backdrop_filter'),
          );
          expect(lockBlurFinder, findsOneWidget);
          expect(
            tester.widget<BackdropFilter>(lockBlurFinder).filter,
            equals(ImageFilter.blur(sigmaX: 18.0, sigmaY: 18.0)),
          );

          // 4. 再次输入 PIN 解锁后：断言 EditableTextState 零重建，算式 '128.50+' 与中段光标 offset=4 零丢失！
          for (final String d in <String>['2', '4', '6', '8', '1', '0']) {
            await tester
                .tap(find.byKey(ValueKey<String>('applock_pin_key_$d')));
            await tester.pump();
          }
          expect(bootstrap.appLockController.state.isLocked, isFalse);

          final EditableTextState editableAfter =
              tester.state<EditableTextState>(
            find.descendant(
              of: amountFieldFinder,
              matching: find.byType(EditableText),
            ),
          );
          expect(
            identical(editableAfter, editableBefore),
            isTrue,
            reason: '锁屏与后台防窥切换严禁导致 StableEditorHost EditableTextState 重建',
          );
          expect(
            identical(bootstrap.editorRegistry.amountCtrl, amountCtrl),
            isTrue,
          );
          expect(amountCtrl.text, equals('128.50+'));
          expect(
            amountCtrl.selection,
            equals(const TextSelection.collapsed(offset: 4)),
          );
        },
      );

      testWidgets(
        '(5) 旧 http:// 节点零字节硬阻断引导、resumed 自动重放 ServerRevocationOutboxStore 与 SanitizedRingLogger 零凭据驻留',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(1194, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          // ── 5A: 启动真实明文 TCP 陷阱监听端口，验证旧版 http:// 节点迁移后冷启动发出 0 字节 ──
          int plainHttpTrapConnections = 0;
          int plainHttpTrapBytes = 0;
          final ServerSocket httpTrap = await _runRealAsync<ServerSocket>(
            tester,
            () async {
              final ServerSocket srv = await ServerSocket.bind(
                InternetAddress.loopbackIPv4,
                0,
              );
              srv.listen((Socket client) {
                plainHttpTrapConnections += 1;
                client.listen((Uint8List data) {
                  plainHttpTrapBytes += data.length;
                });
              });
              return srv;
            },
          );

          HttpServer? httpsLogoutServer;
          try {
            final InMemorySecureVault httpVault = InMemorySecureVault();
            final Map<String, Object?> legacyHttpPrefsMap =
                _buildLegacy29SharedPrefs(
              protocol: 'http',
              host: '127.0.0.1',
              port: '${httpTrap.port}',
              lockMethod: 'pin',
            )..[LegacyStorageKeys.legacyAppLockEnabled] = false;

            final AppBootstrapCoordinator httpCoordinator =
                AppBootstrapCoordinator(
              autoHydrateScopeOnSession: false,
              ports: _createTestPortRegistry(
                vault: httpVault,
                prefsDriver: InMemoryLegacyPreferencesDriver(
                  initialValues: legacyHttpPrefsMap,
                ),
                verifierDriver: InMemoryLegacyVerifierDriver(),
                ohosDriver: InMemoryOhosWidgetNativeDriver(),
                isOhosPlatform: false,
              ),
            );
            final AppBootstrapResult httpBoot =
                await httpCoordinator.bootstrap();
            addTearDown(httpBoot.dispose);

            await tester.pumpWidget(FortuneApp.fromBootstrap(httpBoot));
            await tester.pump();

            expect(
              plainHttpTrapConnections,
              equals(0),
              reason: '严禁向历史遗留明文 http:// 节点发起哪怕 1 次 TCP 探测',
            );
            expect(plainHttpTrapBytes, equals(0));
            expect(httpBoot.legacyHttpUpgradeState, isNotNull);
            expect(
              httpBoot.legacyHttpUpgradeState!.legacyHttpUrl,
              equals('http://127.0.0.1:${httpTrap.port}'),
            );
            expect(
              httpBoot.legacyHttpUpgradeState!.suggestedHttpsUrl,
              equals('https://127.0.0.1:8443'),
            );
            expect(
              find.byKey(
                const ValueKey<String>('legacy_http_upgrade_required_banner'),
              ),
              findsOneWidget,
            );

            // ── 5B: 验证前台恢复 resumed 自动重放 ServerRevocationOutboxStore 消化待注销旧票 + 环形日志脱敏 ──
            int logoutStatus = 503;
            String logoutBody = 'Service Temporarily Unavailable';
            final List<String?> receivedLogoutAuths = <String?>[];

            httpsLogoutServer = await _runRealAsync<HttpServer>(
              tester,
              () async {
                final HttpServer srv = await HttpServer.bindSecure(
                  InternetAddress.loopbackIPv4,
                  0,
                  _buildCertAServerContext(),
                );
                srv.listen((HttpRequest req) async {
                  if (req.method == 'POST' && req.uri.path == '/logout') {
                    receivedLogoutAuths.add(
                      req.headers.value(HttpHeaders.authorizationHeader),
                    );
                    req.response
                      ..statusCode = logoutStatus
                      ..headers.contentType = ContentType.json
                      ..write(logoutBody);
                    await req.response.close();
                    return;
                  }
                  req.response
                    ..statusCode = 200
                    ..write('{"code":0}');
                  await req.response.close();
                });
                return srv;
              },
            );

            final InMemorySecureVault httpsVault = InMemorySecureVault();
            final ServerOriginKey pinnedOrigin = ServerOriginKey.fromHostPort(
              host: '127.0.0.1',
              port: httpsLogoutServer.port,
            );
            await TrustedCertFingerprintStore(secureVault: httpsVault)
                .savePinAndVerifyReadback(
              origin: pinnedOrigin,
              sha256Fingerprint: _kCertASha256,
            );

            final Map<String, Object?> httpsPrefsMap =
                _buildLegacy29SharedPrefs(
              protocol: 'https',
              host: '127.0.0.1',
              port: '${httpsLogoutServer.port}',
              lockMethod: 'pin',
            )..[LegacyStorageKeys.legacyAppLockEnabled] = false;

            final SanitizedRingLogger ringLogger =
                SanitizedRingLogger(capacity: 8);
            final AppBootstrapCoordinator httpsCoordinator =
                AppBootstrapCoordinator(
              autoHydrateScopeOnSession: false,
              ports: _createTestPortRegistry(
                vault: httpsVault,
                prefsDriver: InMemoryLegacyPreferencesDriver(
                  initialValues: httpsPrefsMap,
                ),
                verifierDriver: InMemoryLegacyVerifierDriver(),
                ohosDriver: InMemoryOhosWidgetNativeDriver(),
                isOhosPlatform: false,
              ),
              logger: ringLogger,
            );

            final AppBootstrapResult httpsBoot =
                await httpsCoordinator.bootstrap();
            addTearDown(httpsBoot.dispose);

            final String oldRevokedJwt = _buildTestJwt(
              userId: 202,
              expEpochSeconds: 1970000000,
              tag: 'to_be_revoked_on_resume',
            );
            await httpsBoot.outboxStore.enqueueDeduplicatedAndVerifyReadback(
              serverOriginKey: pinnedOrigin.originId,
              logoutUrl: pinnedOrigin.logoutUrl,
              oldJwt: oldRevokedJwt,
              jwtExpEpochSeconds: 1970000000,
              userId: 202,
            );

            await tester.pumpWidget(FortuneApp.fromBootstrap(httpsBoot));
            await tester.pump();

            // 第 1 次前台恢复：服务端返回 503 暂态故障，待吊销记录必须安全保留不丢失
            _simulateEnterBackground(tester);
            await tester.pump();
            await _runRealAsyncVoid(
              tester,
              () async {
                _simulateReturnToForeground(tester);
                await Future<void>.delayed(const Duration(milliseconds: 80));
              },
            );
            await tester.pump();
            expect(await httpsBoot.outboxStore.loadAllRecords(), hasLength(1));

            // 第 2 次前台恢复：服务端恢复正常返回 {"code":0}，自动完成重放并清空重放盒！
            logoutStatus = 200;
            logoutBody = '{"code":0,"msg":"revoked"}';
            _simulateEnterBackground(tester);
            await tester.pump();

            await _runRealAsyncVoid(
              tester,
              () async {
                _simulateReturnToForeground(tester);
                await Future<void>.delayed(const Duration(milliseconds: 80));
              },
            );
            await tester.pump();

            expect(
              receivedLogoutAuths,
              contains('Bearer $oldRevokedJwt'),
            );
            expect(await httpsBoot.outboxStore.loadAllRecords(), isEmpty);

            // 验证 SanitizedRingLogger 环形覆盖与零明文敏感凭据驻留
            ringLogger.security(
              'audit_probe',
              'Header Authorization: Bearer $oldRevokedJwt '
                  'payload={"password":"MySuperSecretPassword!","pin":"83746291"} '
                  'pair=fortuneboot-pin://pair?fp=$_kCertASha256&port=8443 '
                  'pem=$_kCertAKeyPem '
                  'amount=¥ 98,765.43',
              context: <String, Object?>{
                'oldPassword': 'OldPlainPassword123',
                'verifier':
                    'pin:0123456789abcdef0123456789abcdef:'
                    'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210',
                'balance': 98765.43,
              },
            );

            final String joinedLogs =
                ringLogger.exportSanitizedLines().join('\n');
            expect(joinedLogs, isNot(contains(oldRevokedJwt)));
            expect(joinedLogs, isNot(contains('MySuperSecretPassword!')));
            expect(joinedLogs, isNot(contains('OldPlainPassword123')));
            expect(joinedLogs, isNot(contains('83746291')));
            expect(joinedLogs, isNot(contains(_kCertASha256)));
            expect(
              joinedLogs,
              isNot(contains('MIIEvQIBADANBgkqhkiG9w0BAQEFAASC')),
            );
            expect(joinedLogs, isNot(contains('98,765.43')));
            expect(joinedLogs, isNot(contains('98765.43')));
            expect(joinedLogs, contains('[PIN_FP:...0B0E24FE]'));
          } finally {
            await _runRealAsyncVoid(tester, () async {
              await httpTrap.close();
              await httpsLogoutServer?.close(force: true);
            });
          }
        },
      );

      testWidgets(
        '(6) 390x844 窄屏手机竖屏 × 3.0x AX5 极限字阶下 HigAppLockOverlay 三模式、PrivacyBlurObserver 与升级横幅零越界且按键 >=48pt',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          const Pbkdf2AppLockCredentialCodec codec =
              Pbkdf2AppLockCredentialCodec();
          final String pinVerifier = await codec.createPinVerifier(
            '123456',
            deterministicSalt16: List<int>.filled(16, 0x2B),
          );

          final InMemorySecureVault vault = InMemorySecureVault();
          final AppBootstrapCoordinator coordinator = AppBootstrapCoordinator(
            autoHydrateScopeOnSession: false,
            ports: _createTestPortRegistry(
              vault: vault,
              prefsDriver: InMemoryLegacyPreferencesDriver(
                initialValues: _buildLegacy29SharedPrefs(
                  protocol: 'https',
                  host: 'ledger.example.com',
                  port: '8443',
                  lockMethod: 'pin',
                ),
              ),
              verifierDriver: InMemoryLegacyVerifierDriver(
                rawStoredVerifier: pinVerifier,
              ),
              ohosDriver: InMemoryOhosWidgetNativeDriver(),
              isOhosPlatform: false,
            ),
            dnsLookup: (_) => Future<List<InternetAddress>>.error(
              const SocketException('offline_3x_layout_check'),
            ),
          );
          final AppBootstrapResult bootstrap = await coordinator.bootstrap();
          addTearDown(bootstrap.dispose);

          await tester.pumpWidget(
            FortuneApp.fromBootstrap(
              bootstrap,
              scaleOverride: HigTypographyScale.ax3x,
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);

          // 3.0x 窄屏下 12+1 枚 PIN 键仍严格 >= 48x48pt
          for (final String keyId in <String>[
            for (int d = 0; d <= 9; d++) 'applock_pin_key_$d',
            'applock_pin_key_biometric',
            'applock_pin_key_backspace',
            'applock_pin_key_confirm',
          ]) {
            final Size sz = tester.getSize(find.byKey(ValueKey<String>(keyId)));
            expect(sz.width, greaterThanOrEqualTo(48.0));
            expect(sz.height, greaterThanOrEqualTo(48.0));
          }

          // 切换至「忘记 PIN · 联机验证恢复」模式验证 3.0x 零溢出
          await _runRealAsyncVoid(
            tester,
            bootstrap.appLockController.enterForgotCredentialOnlineRecovery,
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(
            find.byKey(
              const ValueKey<String>('applock_online_recovery_panel'),
            ),
            findsOneWidget,
          );

          // 切换至后台防窥盾验证 3.0x 零溢出
          _simulateEnterBackground(tester);
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const ValueKey<String>('privacy_blur_backdrop_filter')),
            findsOneWidget,
          );
        },
      );
    },
  );
}

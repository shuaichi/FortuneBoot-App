import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/bootstrap/app_bootstrap_coordinator.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/platform/platform_port_registry.dart';
import 'package:fortuneboot/app/router/fortune_router.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/auth_onboarding/auth_onboarding.dart';
import 'package:fortuneboot/features/currencies/currencies.dart';
import 'package:fortuneboot/features/groups_books/groups_books.dart';
import 'package:fortuneboot/features/recurring_bills/recurring_bills.dart';

const String _kUiP3CertSha256 =
    '3083b59434de529af7d3cb746f3725762d7544064f4c26da147ac7580b0e24fe';

const String _kUiP3CertPem = '''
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

const String _kUiP3CertKeyPem = '''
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

const String _kLoginRsaPubBase64 =
    'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAriZVDS9i/C2bz84EWFoA'
    'Ksda6K4fC30nsYrMKYPoQveyiLq3y7kRvFqyqXir8H7mvXqjK5m5knek/ikP3SnE'
    'sqlxrTLvT//h1raUjzNyGlxkYH4EZOEwfvzh/Y9LPWkdaMnlDhVKoHRPi1mzZzIy'
    'Lg80dPNSoC/aws/EtzHojefUoVBDzA+58n3z4K7rH2R2uLalVNfEIG+hD59ehJP1'
    'VZFBKzHXEJ/rQCMqEYZ8AS+2hPboph74quMJP7NcASec3RnGvJWzOutCSeINfkCQ'
    'C1588C4GEVIA/ASMflEcgz53slo5yGvJ0gpZwGQQSSEl9nLGAm+lhpKsPkD6Cmao'
    'yQIDAQAB';

const String _kSampleVectorSvgCaptcha = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 150 50" width="150" height="50">
  <rect width="150" height="50" fill="#F4F6F9"/>
  <line x1="8" y1="38" x2="142" y2="12" stroke="#8892A0" stroke-width="1.4"/>
  <circle cx="30" cy="24" r="9" fill="none" stroke="#4A6CF7" stroke-width="1.2"/>
  <polyline points="12,12 48,38 92,14 138,35" fill="none" stroke="#5B6B7C"/>
  <path d="M16 34 L28 14 H42 V36 C54 12 78 42 96 20 S120 12 138 32 Q108 44 74 26 T22 30 A10 8 0 0 1 38 24 Z" fill="none" stroke="#1F2937" stroke-width="2.1"/>
  <text x="44" y="33" font-size="20" fill="#111827">7+5=?</text>
</svg>
''';

String _svgBase64DataUri() =>
    'data:image/svg+xml;base64,${base64Encode(utf8.encode(_kSampleVectorSvgCaptcha.trim()))}';

String _buildTestJwt(int userId) {
  String b64Url(Map<String, Object?> obj) => base64Url
      .encode(utf8.encode(jsonEncode(obj)))
      .replaceAll('=', '');
  final String header = b64Url(<String, Object?>{'alg': 'HS256', 'typ': 'JWT'});
  final String payload = b64Url(<String, Object?>{
    'sub': '$userId',
    'userId': userId,
    'exp': 2114380800,
  });
  return '$header.$payload.uip3sig';
}

/// 模拟 Linux `libsecret` 空字符串边界语义的 `SecureVaultPort`：
/// - 禁止写入空串 `""`（若尝试写入空串立即记录违规并抛错）；
/// - 缺失或空值读取一律返回 `null`。
class _LinuxLibsecretStrictVault implements SecureVaultPort {
  final Map<String, String> _store = <String, String>{};
  final List<String> emptyWriteViolations = <String>[];

  @override
  Future<String?> read({
    required VaultNamespace namespace,
    required String key,
  }) async {
    final String? val = _store[namespace.qualifyKey(key)];
    if (val == null || val.isEmpty) {
      return null;
    }
    return val;
  }

  @override
  Future<void> write({
    required VaultNamespace namespace,
    required String key,
    required String value,
  }) async {
    if (value.isEmpty) {
      emptyWriteViolations.add(namespace.qualifyKey(key));
      throw StateError('Linux libsecret empty secret write forbidden: $key');
    }
    _store[namespace.qualifyKey(key)] = value;
  }

  @override
  Future<void> delete({
    required VaultNamespace namespace,
    required String key,
  }) async {
    _store.remove(namespace.qualifyKey(key));
  }

  @override
  Future<bool> containsKey({
    required VaultNamespace namespace,
    required String key,
  }) async {
    final String? val = _store[namespace.qualifyKey(key)];
    return val != null && val.isNotEmpty;
  }

  @override
  Future<void> clearNamespace(VaultNamespace namespace) async {
    final String prefix = '${namespace.storagePrefix}::';
    _store.removeWhere((String k, _) => k.startsWith(prefix));
  }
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
      BiometricAuthOutcome.authenticated;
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

PlatformPortRegistry _buildTestPorts({
  required SecureVaultPort vault,
  required LegacyPreferencesDriver prefs,
  LegacyVerifierDriver? verifier,
}) {
  return PlatformPortRegistry(
    secureVault: vault,
    biometric: const _NoopBiometricPort(),
    screenProtection: _InMemoryScreenProtectionPort(),
    filePicker: const _NoopFilePickerPort(),
    imageSave: const _NoopImageSavePort(),
    documentExport: const _NoopDocumentExportPort(),
    ohosSnapshotBridge: OhosDesktopSnapshotBridge(
      isOhosPlatformOverride: false,
    ),
    legacyPreferencesDriver: prefs,
    legacyVerifierDriver: verifier ?? InMemoryLegacyVerifierDriver(),
  );
}

class _UiP3LiveMockTlsServer {
  _UiP3LiveMockTlsServer._({
    required this.server,
    required this.origin,
  });

  final HttpServer server;
  final ServerOriginKey origin;
  int billAddCalls = 0;
  int currencyFetchCalls = 0;

  static Future<_UiP3LiveMockTlsServer> start() async {
    final SecurityContext ctx = SecurityContext()
      ..useCertificateChainBytes(utf8.encode(_kUiP3CertPem))
      ..usePrivateKeyBytes(utf8.encode(_kUiP3CertKeyPem));
    final HttpServer server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      ctx,
    );
    final ServerOriginKey origin = ServerOriginKey.fromHostPort(
      host: '127.0.0.1',
      port: server.port,
    );
    final _UiP3LiveMockTlsServer instance = _UiP3LiveMockTlsServer._(
      server: server,
      origin: origin,
    );
    instance._listen();
    return instance;
  }

  void _listen() {
    server.listen((HttpRequest req) async {
      await utf8.decoder.bind(req).join();
      final String p = req.uri.path;

      void reply(Object? data) {
        req.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..headers.set('date', HttpDate.format(DateTime.utc(2026, 12, 26, 12)))
          ..write(
            jsonEncode(<String, Object?>{
              'code': 0,
              'msg': 'ok',
              'data': data,
            }),
          )
          ..close();
      }

      if (p.endsWith('/getApiVersion')) {
        reply('1.8.2');
        return;
      }
      if (p.endsWith('/getConfig')) {
        reply(<String, Object?>{
          'isCaptchaOn': true,
          'isRegisterEnabled': true,
          'registerEnabled': true,
          'passwordRsaTransportSupported': true,
        });
        return;
      }
      if (p.endsWith('/getIcp')) {
        reply('');
        return;
      }
      if (p.endsWith('/getRsaPublicKey')) {
        reply(_kLoginRsaPubBase64);
        return;
      }
      if (p.endsWith('/captchaImage')) {
        final String svgUri = _svgBase64DataUri();
        reply(<String, Object?>{
          'captchaCodeKey': 'svg-key-001',
          'captchaCodeImg': svgUri,
          'uuid': 'svg-key-001',
          'img': svgUri,
          'isCaptchaOn': true,
        });
        return;
      }
      if (p.endsWith('/getAllowRegisterRoles')) {
        reply(<Map<String, Object?>>[
          <String, Object?>{
            'roleId': 2,
            'roleName': '普通角色',
            'roleKey': 'common',
          },
        ]);
        return;
      }
      if (p.endsWith('/fortune/group/getDefaultGroupId')) {
        reply(2);
        return;
      }
      if (p.endsWith('/fortune/group/getEnableList')) {
        reply(<Map<String, Object?>>[
          <String, Object?>{
            'groupId': 2,
            'groupName': '新创工作室',
            'defaultCurrency': 'USD',
            'roleType': 1,
            'defaultBookId': 2,
            'enable': true,
          },
        ]);
        return;
      }
      if (p.endsWith('/fortune/group/getPage')) {
        reply(<String, Object?>{
          'total': 1,
          'rows': <Map<String, Object?>>[
            <String, Object?>{
              'groupId': 2,
              'groupName': '新创工作室',
              'defaultCurrency': 'USD',
              'roleType': 1,
              'defaultBookId': 2,
              'enable': true,
            },
          ],
        });
        return;
      }
      if (p.contains('/fortune/book/base/') && p.endsWith('/getEnableList')) {
        reply(<Map<String, Object?>>[
          <String, Object?>{
            'bookId': 2,
            'groupId': 2,
            'bookName': '2026主账本',
            'defaultCurrency': 'USD',
            'defaultExpenseAccountId': 301,
            'defaultIncomeAccountId': 301,
            'defaultTransferOutAccountId': 301,
            'defaultTransferInAccountId': 302,
            'enable': true,
          },
        ]);
        return;
      }
      if (p.endsWith('/fortune/book/base/getPage')) {
        reply(<String, Object?>{
          'total': 1,
          'rows': <Map<String, Object?>>[
            <String, Object?>{
              'bookId': 2,
              'groupId': 2,
              'bookName': '2026主账本',
              'defaultCurrency': 'USD',
              'defaultExpenseAccountId': 301,
              'defaultIncomeAccountId': 301,
              'defaultTransferOutAccountId': 301,
              'defaultTransferInAccountId': 302,
              'enable': true,
            },
          ],
        });
        return;
      }
      if (p.contains('/fortune/account/') &&
          (p.endsWith('/getEnableAccountList') || p.endsWith('/getEnableList'))) {
        reply(<Map<String, Object?>>[
          <String, Object?>{
            'accountId': 301,
            'groupId': 2,
            'accountName': '工作室基本户',
            'accountType': 1,
            'currencyCode': 'USD',
            'balance': '15800.00',
            'canExpense': true,
            'canIncome': true,
            'canTransferOut': true,
            'canTransferIn': true,
            'include': true,
            'enable': true,
          },
          <String, Object?>{
            'accountId': 302,
            'groupId': 2,
            'accountName': '备用金账户',
            'accountType': 1,
            'currencyCode': 'USD',
            'balance': '4200.00',
            'canExpense': true,
            'canIncome': true,
            'canTransferOut': true,
            'canTransferIn': true,
            'include': true,
            'enable': true,
          },
        ]);
        return;
      }
      if (p == '/fortune/category/getList') {
        reply(<Map<String, Object?>>[
          <String, Object?>{
            'categoryId': 11,
            'bookId': 2,
            'categoryType': 1,
            'parentId': -1,
            'categoryName': '云服务支出',
            'enable': true,
          },
          <String, Object?>{
            'categoryId': 21,
            'bookId': 2,
            'categoryType': 2,
            'parentId': -1,
            'categoryName': '软件订阅收入',
            'enable': true,
          },
        ]);
        return;
      }
      if (p == '/fortune/tag/getList' ||
          p.endsWith('/payee/2/getEnableList') ||
          p.endsWith('/member/2/getEnableList')) {
        reply(const <Object?>[]);
        return;
      }
      if (p == '/fortune/bill/add' && req.method == 'POST') {
        billAddCalls++;
        reply(9000 + billAddCalls);
        return;
      }
      if (p == '/fortune/currency') {
        currencyFetchCalls++;
        reply(<Map<String, Object?>>[
          <String, Object?>{
            'currencyName': 'CNY',
            'target': 'CNY',
            'baseCurrency': 'USD',
            'rate': '7.2345',
          },
          <String, Object?>{
            'currencyName': 'EUR',
            'target': 'EUR',
            'baseCurrency': 'USD',
            'rate': '0.9215',
          },
        ]);
        return;
      }
      if (p == '/fortune/recurring/bill/getRecoveryStrategy') {
        reply(<Map<String, Object?>>[
          <String, Object?>{'value': 1, 'label': '顺延补记最近一次'},
        ]);
        return;
      }
      if (p == '/fortune/recurring/bill/getRulePage') {
        final String singleEncoded = jsonEncode(<String, Object?>{
          'bookId': 2,
          'title': '云服务器月租',
          'billType': 1,
          'accountId': 301,
          'amount': '128.50',
          'categoryAmountPair': <Map<String, Object?>>[
            <String, Object?>{'categoryId': 11, 'amount': '128.50'},
          ],
        });
        final String doubleEncodedPairOnly = jsonEncode(
          jsonEncode(<String, Object?>{
            'bookId': 2,
            'title': '域名与证书年费',
            'billType': 1,
            'accountId': 301,
            'amount': 0,
            'categoryAmountPair': <Map<String, Object?>>[
              <String, Object?>{'categoryId': 11, 'amount': 199.00},
              <String, Object?>{'categoryId': 11, 'amount': 100.00},
            ],
          }),
        );
        reply(<String, Object?>{
          'total': 2,
          'rows': <Map<String, Object?>>[
            <String, Object?>{
              'ruleId': 51,
              'bookId': 2,
              'ruleName': '腾讯云轻量服务器',
              'cronExpression': '0 0 9 1 * ?',
              'enable': true,
              'recoveryStrategy': 1,
              'billRequest': singleEncoded,
            },
            <String, Object?>{
              'ruleId': 52,
              'bookId': 2,
              'ruleName': '企业域名续费',
              'cronExpression': '0 30 10 15 * ?',
              'enable': true,
              'recoveryStrategy': 1,
              'billRequest': doubleEncodedPairOnly,
            },
          ],
        });
        return;
      }
      if (p == '/fortune/bill/getPage') {
        reply(const <String, Object?>{
          'total': 0,
          'rows': <Object?>[],
          'bookRevision': 1,
        });
        return;
      }
      if (p == '/fortune/include/dashboard') {
        reply(<String, Object?>{
          'period': <String, Object?>{
            'income': '1000.00',
            'expense': '200.00',
            'surplus': '800.00',
          },
          'previous': <String, Object?>{
            'income': '0.00',
            'expense': '0.00',
            'surplus': '0.00',
          },
          'totalAssets': '20000.00',
          'totalLiabilities': '0.00',
          'netAssets': '20000.00',
          'recentTrend': const <Object?>[],
        });
        return;
      }
      if (p.contains('/fortune/finance/order/v2/') && p.endsWith('/summary')) {
        reply(<String, Object?>{
          'currencyCode': 'USD',
          'pendingEntryCount': 0,
          'reviewRequiredCount': 0,
          'orphanLegacyBillCount': 0,
          'receivableAmount': '0.00',
          'payableAmount': '0.00',
          'reimbursementAmount': '0.00',
        });
        return;
      }
      reply(const <String, Object?>{'rows': <Object?>[], 'total': 0});
    });
  }

  Future<void> close() async {
    await server.close(force: true);
  }
}

void main() {
  setUp(() {
    HttpOverrides.global = null;
  });

  group('UI-P3 真机阻断级缺陷与体验回归自动化门禁 (Suite #25)', () {
    testWidgets(
      '① 未登录态唤起 handshake_detail (TOFU) 弹窗含 Material 祖先且输入 64 位指纹 0 ErrorWidget、0 黄双下划线',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final BusinessModalHostCubit modalHost = BusinessModalHostCubit();
        final ActiveScopeCubit unauthScope = ActiveScopeCubit();
        addTearDown(modalHost.close);
        addTearDown(unauthScope.close);

        String? committedPin;
        await tester.pumpWidget(
          FortuneApp(
            activeScopeCubit: unauthScope,
            modalHostCubit: modalHost,
            routeUnauthenticatedToOnboarding: true,
          ),
        );
        await tester.pumpAndSettle();

        modalHost.openModal(
          BusinessModalKind.handshakeDetail,
          payload: HandshakeDetailModalPayload(
            rawEndpointUrl: 'https://127.0.0.1:8443',
            pinnedSha256Fingerprint: _kUiP3CertSha256,
            onCommit64HexPin: (String rawPin) async {
              committedPin = rawPin.trim().toLowerCase();
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(ErrorWidget), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('modal_handshake_detail_root')),
          findsOneWidget,
        );

        final Finder pinField = find.byKey(
          const ValueKey<String>('handshake_pin_input_field'),
        );
        expect(pinField, findsOneWidget);

        final BuildContext fieldCtx = tester.element(pinField);
        expect(Material.maybeOf(fieldCtx), isNotNull);
        expect(
          DefaultTextStyle.of(fieldCtx).style.decoration,
          isNot(equals(TextDecoration.underline)),
        );

        await tester.enterText(pinField, _kUiP3CertSha256);
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.byType(ErrorWidget), findsNothing);

        final Finder commitBtn = find.byKey(
          const ValueKey<String>('handshake_commit_pin_btn'),
        );
        await tester.ensureVisible(commitBtn);
        await tester.pumpAndSettle();
        await tester.tap(commitBtn);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(committedPin, equals(_kUiP3CertSha256));
      },
    );

    testWidgets(
      '② SVG (<svg><path .../></svg>) 矢量验证码在登录、注册（单角色自动隐藏角色行）、应用锁恢复三处均正确渲染 CustomPaint 且保留 >= 44x44pt 刷新热区',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _UiP3LiveMockTlsServer tlsServer =
            (await tester.runAsync<_UiP3LiveMockTlsServer>(
          _UiP3LiveMockTlsServer.start,
        ))!;
        AppBootstrapResult? activeBootForTearDown;
        addTearDown(
          () => tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 80));
            await activeBootForTearDown?.dispose();
            await tlsServer.close();
          }),
        );

        final InMemorySecureVault vault = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver prefs =
            InMemoryLegacyPreferencesDriver(
          initialValues: <String, Object?>{
            LegacyStorageKeys.v2InstallMarker: true,
          },
        );
        await tester.runAsync(() async {
          await vault.write(
            namespace: VaultNamespace.migrationJournal,
            key: LegacyStorageKeys.v3MigrationJournalKey,
            value: const MigrationJournalV1(
              stage: MigrationStage.completed,
            ).toJsonString(),
          );
          await TrustedCertFingerprintStore(secureVault: vault)
              .savePinAndVerifyReadback(
            origin: tlsServer.origin,
            sha256Fingerprint: _kUiP3CertSha256,
          );
        });

        final AppBootstrapCoordinator coordinator = AppBootstrapCoordinator(
          ports: _buildTestPorts(vault: vault, prefs: prefs),
          dnsLookup: (_) async => <InternetAddress>[
            InternetAddress.loopbackIPv4,
          ],
        );
        final AppBootstrapResult boot =
            (await tester.runAsync<AppBootstrapResult>(coordinator.bootstrap))!;
        activeBootForTearDown = boot;

        await tester.pumpWidget(FortuneApp.fromBootstrap(boot));
        await tester.pumpAndSettle();

        // 1. 探测服务器进入登录页（View 1.2），校验 SVG 矢量验证码渲染 CustomPaint 与 >= 44x44pt 热区
        boot.authOnboardingCubit.updateEndpointInput(
          tlsServer.origin.baseUri.toString(),
        );
        await tester.runAsync<void>(
          boot.authOnboardingCubit.connectAndProbeServer,
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          boot.authOnboardingCubit.state.viewStep,
          equals(AuthOnboardingViewStep.login),
        );
        final Finder loginCaptchaBox = find.byType(FbCaptchaImageBox);
        expect(loginCaptchaBox, findsOneWidget);
        expect(
          find.descendant(
            of: loginCaptchaBox,
            matching: find.byType(CustomPaint),
          ),
          findsWidgets,
        );
        final Size loginBoxSize = tester.getSize(loginCaptchaBox);
        expect(loginBoxSize.width, greaterThanOrEqualTo(44.0));
        expect(loginBoxSize.height, greaterThanOrEqualTo(44.0));

        // 2. 切入自助注册页（View 1.3），校验 SVG 验证码渲染 CustomPaint、>= 44x44pt 热区，且唯一角色自动隐藏角色选择行
        await tester.runAsync<void>(
          boot.authOnboardingCubit.navigateToRegister,
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          boot.authOnboardingCubit.state.viewStep,
          equals(AuthOnboardingViewStep.register),
        );
        expect(
          find.byKey(const ValueKey<String>('reg_role_selector_wrap')),
          findsNothing,
        );
        final Finder regCaptchaBox = find.byType(FbCaptchaImageBox);
        expect(regCaptchaBox, findsOneWidget);
        expect(
          find.descendant(
            of: regCaptchaBox,
            matching: find.byType(CustomPaint),
          ),
          findsWidgets,
        );
        final Size regBoxSize = tester.getSize(regCaptchaBox);
        expect(regBoxSize.width, greaterThanOrEqualTo(44.0));
        expect(regBoxSize.height, greaterThanOrEqualTo(44.0));

        // 3. 唤起 #3 applock_recovery 弹窗，校验应用锁在线恢复页 SVG 验证码渲染 CustomPaint 与 >= 44x44pt 热区
        boot.appLockController.bindLockedSessionAnchor(
          serverOrigin: tlsServer.origin,
          username: 'uip3_owner',
          userId: 202,
        );
        await tester.runAsync<void>(
          () => boot.appLockController.prepareOnlineRecoveryConfig(
            forceRefreshCaptcha: true,
          ),
        );
        boot.modalHostCubit.openModal(BusinessModalKind.applockRecovery);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final Finder recoveryCaptchaBox = find.byKey(
          const ValueKey<String>('modal_applock_captcha_preview_box'),
        );
        expect(recoveryCaptchaBox, findsOneWidget);
        expect(
          find.descendant(
            of: recoveryCaptchaBox,
            matching: find.byType(CustomPaint),
          ),
          findsWidgets,
        );
        final Size recoveryBoxSize = tester.getSize(recoveryCaptchaBox);
        expect(recoveryBoxSize.width, greaterThanOrEqualTo(44.0));
        expect(recoveryBoxSize.height, greaterThanOrEqualTo(44.0));
      },
    );

    testWidgets(
      '③ FortuneRouterDelegate.popRoute() 按「二级选择器浮层 -> 16 类业务弹窗 -> 记账台抽屉 -> 二级子页 -> 13 维筛选抽屉 -> 一级主舞台」严格 LIFO 退栈，且 HigAdaptiveModal 滚到底部时顶栏与 [×] 常驻可见',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _UiP3LiveMockTlsServer tlsServer =
            (await tester.runAsync<_UiP3LiveMockTlsServer>(
          _UiP3LiveMockTlsServer.start,
        ))!;
        AppBootstrapResult? activeBootForTearDown;
        addTearDown(
          () => tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 80));
            await activeBootForTearDown?.dispose();
            await tlsServer.close();
          }),
        );

        final InMemorySecureVault vault = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver prefs =
            InMemoryLegacyPreferencesDriver(
          initialValues: <String, Object?>{
            LegacyStorageKeys.v2InstallMarker: true,
          },
        );
        await tester.runAsync(() async {
          await vault.write(
            namespace: VaultNamespace.migrationJournal,
            key: LegacyStorageKeys.v3MigrationJournalKey,
            value: const MigrationJournalV1(
              stage: MigrationStage.completed,
            ).toJsonString(),
          );
          await TrustedCertFingerprintStore(secureVault: vault)
              .savePinAndVerifyReadback(
            origin: tlsServer.origin,
            sha256Fingerprint: _kUiP3CertSha256,
          );
          await ActiveSessionVault(secureVault: vault).establishSession(
            serverId: tlsServer.origin.originId,
            serverBaseUrl: tlsServer.origin.baseUri.toString(),
            userId: 202,
            jwtToken: _buildTestJwt(202),
          );
        });

        final AppBootstrapCoordinator coordinator = AppBootstrapCoordinator(
          ports: _buildTestPorts(vault: vault, prefs: prefs),
          dnsLookup: (_) async => <InternetAddress>[
            InternetAddress.loopbackIPv4,
          ],
        );
        final AppBootstrapResult boot =
            (await tester.runAsync<AppBootstrapResult>(() async {
          final AppBootstrapResult res = await coordinator.bootstrap();
          await Future<void>.delayed(const Duration(milliseconds: 400));
          return res;
        }))!;
        activeBootForTearDown = boot;

        await tester.pumpWidget(
          FortuneApp.fromBootstrap(
            boot,
            initialNavIndex: 1,
          ),
        );
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 520)),
        );
        await tester.pump();
        await tester.pumpAndSettle();

        final BuildContext shellCtx =
            tester.element(find.byType(AdaptivePostureShell));
        final FortuneRouterDelegate routerDelegate =
            Router.of(shellCtx).routerDelegate as FortuneRouterDelegate;
        final AdaptivePostureShellState shell =
            routerDelegate.shellKey.currentState!;

        // 逐层压栈：主舞台(流水 Tab + 13维筛选抽屉) -> 二级子页 -> 记账台抽屉 -> 16类业务弹窗(#1 handshake_detail 长内容) -> 二级选择器浮层
        boot.billsStreamCubit.toggleFilterPanelExpanded();
        await tester.pumpAndSettle();
        expect(boot.billsStreamCubit.state.isFilterPanelExpanded, isTrue);

        shell.showSecondarySubView(ShellSecondarySubView.dictionariesGovernance);
        await tester.pumpAndSettle();
        expect(
          shell.activeSubView,
          equals(ShellSecondarySubView.dictionariesGovernance),
        );

        shell.openEditorSheet();
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('quick_add_collapse_keypad_btn')),
          findsOneWidget,
        );

        boot.modalHostCubit.openModal(
          BusinessModalKind.handshakeDetail,
          payload: const HandshakeDetailModalPayload(
            rawEndpointUrl: 'https://127.0.0.1:8443',
            pinnedSha256Fingerprint: _kUiP3CertSha256,
          ),
        );
        await tester.pumpAndSettle();
        expect(boot.modalHostCubit.state.isOpen, isTrue);

        // 在业务弹窗之上弹出二级可搜索选择器浮层
        unawaited(
          FbSearchablePickerSheet.showSingle<String>(
            context: routerDelegate.navigatorKey.currentContext!,
            title: '选择测试币种',
            options: const <FbPickerOption<String>>[
              FbPickerOption<String>(value: 'CNY', label: '人民币 (CNY)'),
              FbPickerOption<String>(value: 'USD', label: '美元 (USD)'),
            ],
            initialSelectedValue: 'CNY',
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('选择测试币种'), findsOneWidget);

        // LIFO 第 1 退：仅关闭顶层二级选择器浮层，不误关底层 16 类业务弹窗
        expect(await routerDelegate.popRoute(), isTrue);
        await tester.pumpAndSettle();
        expect(find.text('选择测试币种'), findsNothing);
        expect(boot.modalHostCubit.state.isOpen, isTrue);

        // 验证 HigAdaptiveModal 滚到底部时顶栏标题与右上角 [×] 关闭按钮仍固定在视口内
        final Finder modalCloseIcon = find.descendant(
          of: find.byType(HigAdaptiveModal),
          matching: find.byIcon(Icons.close),
        );
        final Finder closeTarget = modalCloseIcon.evaluate().isNotEmpty
            ? modalCloseIcon.first
            : find
                .descendant(
                  of: find.byType(HigAdaptiveModal),
                  matching: find.byIcon(Icons.close_rounded),
                )
                .first;
        final double closeDyBeforeScroll = tester.getTopLeft(closeTarget).dy;
        final Finder modalScroll = find.descendant(
          of: find.byType(HigAdaptiveModal),
          matching: find.byType(SingleChildScrollView),
        );
        expect(modalScroll, findsWidgets);
        await tester.drag(modalScroll.first, const Offset(0, -420));
        await tester.pumpAndSettle();
        final double closeDyAfterScroll = tester.getTopLeft(closeTarget).dy;
        expect((closeDyAfterScroll - closeDyBeforeScroll).abs(), lessThan(1.0));
        expect(closeDyAfterScroll, greaterThanOrEqualTo(0.0));
        expect(closeDyAfterScroll, lessThan(844.0));

        // LIFO 第 2 退：关闭 16 类业务弹窗，记账台抽屉仍保持开启
        expect(await routerDelegate.popRoute(), isTrue);
        await tester.pumpAndSettle();
        expect(boot.modalHostCubit.state.isOpen, isFalse);
        expect(
          find.byKey(const ValueKey<String>('quick_add_collapse_keypad_btn')),
          findsOneWidget,
        );

        // LIFO 第 3 退：关闭记账台抽屉，二级子页仍保持挂载
        expect(await routerDelegate.popRoute(), isTrue);
        await tester.pumpAndSettle();
        expect(
          shell.activeSubView,
          equals(ShellSecondarySubView.dictionariesGovernance),
        );

        // LIFO 第 4 退：退出二级子页回到流水主舞台，此时之前打开的 13 维筛选抽屉仍在
        expect(await routerDelegate.popRoute(), isTrue);
        await tester.pumpAndSettle();
        expect(shell.activeSubView, equals(ShellSecondarySubView.none));
        expect(boot.billsStreamCubit.state.isFilterPanelExpanded, isTrue);

        // LIFO 第 5 退：收起流水 13 维模态筛选抽屉，回到干净一级主舞台
        expect(await routerDelegate.popRoute(), isTrue);
        await tester.pumpAndSettle();
        expect(boot.billsStreamCubit.state.isFilterPanelExpanded, isFalse);

        // LIFO 第 6 退：已在一级根舞台，popRoute() 返回 false 交还系统处理
        expect(await routerDelegate.popRoute(), isFalse);
      },
    );

    testWidgets(
      '④ 冷启动会话恢复在 autoHydrateScopeOnSession: true 下准确水合非 1/1 真实作用域 (groupId=2, bookId=2) 与名称，且 lib/ 0 处残留硬编码演示组名',
      (WidgetTester tester) async {
        final _UiP3LiveMockTlsServer tlsServer =
            (await tester.runAsync<_UiP3LiveMockTlsServer>(
          _UiP3LiveMockTlsServer.start,
        ))!;
        AppBootstrapResult? activeBootForTearDown;
        addTearDown(
          () => tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 80));
            await activeBootForTearDown?.dispose();
            await tlsServer.close();
          }),
        );

        final InMemorySecureVault vault = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver prefs =
            InMemoryLegacyPreferencesDriver(
          initialValues: <String, Object?>{
            LegacyStorageKeys.v2InstallMarker: true,
            LegacyStorageKeys.activeBookScopeKey(
              serverId: tlsServer.origin.originId,
              userId: 202,
            ): const PersistedActiveScopeRecord(
              groupId: 2,
              groupRole: GroupRole.owner,
              bookId: 2,
              baseCurrency: 'USD',
              groupName: '上次缓存组名',
              bookName: '上次缓存账本',
            ).toJsonString(),
          },
        );
        await tester.runAsync(() async {
          await vault.write(
            namespace: VaultNamespace.migrationJournal,
            key: LegacyStorageKeys.v3MigrationJournalKey,
            value: const MigrationJournalV1(
              stage: MigrationStage.completed,
            ).toJsonString(),
          );
          await TrustedCertFingerprintStore(secureVault: vault)
              .savePinAndVerifyReadback(
            origin: tlsServer.origin,
            sha256Fingerprint: _kUiP3CertSha256,
          );
          await ActiveSessionVault(secureVault: vault).establishSession(
            serverId: tlsServer.origin.originId,
            serverBaseUrl: tlsServer.origin.baseUri.toString(),
            userId: 202,
            jwtToken: _buildTestJwt(202),
          );
        });

        final AppBootstrapCoordinator coordinator = AppBootstrapCoordinator(
          ports: _buildTestPorts(vault: vault, prefs: prefs),
          dnsLookup: (_) async => <InternetAddress>[
            InternetAddress.loopbackIPv4,
          ],
        );
        expect(coordinator.autoHydrateScopeOnSession, isTrue);

        final AppBootstrapResult boot =
            (await tester.runAsync<AppBootstrapResult>(() async {
          final AppBootstrapResult res = await coordinator.bootstrap();
          for (int i = 0; i < 25; i++) {
            if (res.activeScopeCubit.state.activeGroupName == '新创工作室' &&
                res.activeScopeCubit.state.activeBookName == '2026主账本') {
              break;
            }
            await Future<void>.delayed(const Duration(milliseconds: 30));
          }
          await Future<void>.delayed(const Duration(milliseconds: 220));
          return res;
        }))!;
        activeBootForTearDown = boot;

        expect(boot.activeScopeCubit.currentScopeSnapshot.groupId, equals(2));
        expect(boot.activeScopeCubit.currentScopeSnapshot.bookId, equals(2));
        expect(
          boot.activeScopeCubit.currentScopeSnapshot.baseCurrency,
          equals('USD'),
        );
        expect(boot.activeScopeCubit.state.activeGroupName, equals('新创工作室'));
        expect(boot.activeScopeCubit.state.activeBookName, equals('2026主账本'));

        // 全仓 lib/ 生产代码 0 处残留 '家庭核心组' 或 '育儿专项账本'
        final List<String> demoLeaks = <String>[];
        for (final FileSystemEntity entity
            in Directory('lib').listSync(recursive: true)) {
          if (entity is File && entity.path.endsWith('.dart')) {
            final String src = entity.readAsStringSync();
            if (src.contains('家庭核心组') || src.contains('育儿专项账本')) {
              demoLeaks.add(entity.path);
            }
          }
        }
        expect(demoLeaks, isEmpty);
      },
    );

    test(
      '⑤ LegacyStorageMigrator 在空用户信息 + Linux libsecret 空值返回 null 语义下 0 崩溃通过',
      () async {
        final _LinuxLibsecretStrictVault strictVault =
            _LinuxLibsecretStrictVault();
        final InMemoryLegacyPreferencesDriver prefs =
            InMemoryLegacyPreferencesDriver(
          initialValues: <String, Object?>{
            LegacyStorageKeys.legacyUserInfo: '',
            LegacyStorageKeys.legacyUserToken: '',
            LegacyStorageKeys.legacyBaseUrlProtocol: 'https',
            LegacyStorageKeys.legacyBaseUrlDomain: '127.0.0.1',
            LegacyStorageKeys.legacyBaseUrlPort: '8443',
            LegacyStorageKeys.legacyBooksManageLastTab: '',
          },
        );
        final LegacyStorageMigrator migrator = LegacyStorageMigrator(
          preferencesDriver: prefs,
          legacyVerifierDriver: InMemoryLegacyVerifierDriver(
            rawStoredVerifier: '',
          ),
          secureVault: strictVault,
          ohosSnapshotBridge: OhosDesktopSnapshotBridge(
            isOhosPlatformOverride: false,
          ),
        );

        final MigrationRunReport report = await migrator.migrateIfNeeded();
        expect(report.journal.stage, equals(MigrationStage.completed));
        expect(strictVault.emptyWriteViolations, isEmpty);
        expect(
          await strictVault.read(
            namespace: VaultNamespace.activeSession,
            key: LegacyStorageKeys.v3CachedUserInfo,
          ),
          isNull,
        );
      },
    );

    test(
      '⑥ 静态代码扫描 lib/ 下手写裸十六进制 IconData(0x 命中数严格为 0（同步核验 0 Colors.* 与 0 // ignore:）',
      () {
        final RegExp rawHexIconRe = RegExp(r'IconData\s*\(\s*0x');
        final RegExp materialColorsRe = RegExp(r'\bColors\.');
        final RegExp ignoreDirectiveRe = RegExp(r'//\s*ignore(?:_for_file)?:');

        final List<String> violations = <String>[];
        for (final FileSystemEntity entity
            in Directory('lib').listSync(recursive: true)) {
          if (entity is! File || !entity.path.endsWith('.dart')) {
            continue;
          }
          final String text = entity.readAsStringSync();
          if (ignoreDirectiveRe.hasMatch(text)) {
            violations.add('Lint ignore directive in ${entity.path}');
          }
          final String codeWithoutComments = text
              .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
              .replaceAll(RegExp(r'//.*$', multiLine: true), '');
          if (rawHexIconRe.hasMatch(codeWithoutComments)) {
            violations.add('Raw hex IconData(0x...) in ${entity.path}');
          }
          if (materialColorsRe.hasMatch(codeWithoutComments)) {
            violations.add('Material Colors.* in ${entity.path}');
          }
        }
        expect(violations, isEmpty, reason: violations.join('\n'));
      },
    );

    testWidgets(
      '⑦ 记账台点「再记一笔」保留抽屉并重开键盘、点「完成入账」自动收起抽屉、空草稿框高度为 0、1.0x 下 4/5-Tab HigSegmentedControl 单行高度 <= 56pt',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _UiP3LiveMockTlsServer tlsServer =
            (await tester.runAsync<_UiP3LiveMockTlsServer>(
          _UiP3LiveMockTlsServer.start,
        ))!;
        AppBootstrapResult? activeBootForTearDown;
        addTearDown(
          () => tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 80));
            await activeBootForTearDown?.dispose();
            await tlsServer.close();
          }),
        );

        final InMemorySecureVault vault = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver prefs =
            InMemoryLegacyPreferencesDriver(
          initialValues: <String, Object?>{
            LegacyStorageKeys.v2InstallMarker: true,
          },
        );
        await tester.runAsync(() async {
          await vault.write(
            namespace: VaultNamespace.migrationJournal,
            key: LegacyStorageKeys.v3MigrationJournalKey,
            value: const MigrationJournalV1(
              stage: MigrationStage.completed,
            ).toJsonString(),
          );
          await TrustedCertFingerprintStore(secureVault: vault)
              .savePinAndVerifyReadback(
            origin: tlsServer.origin,
            sha256Fingerprint: _kUiP3CertSha256,
          );
          await ActiveSessionVault(secureVault: vault).establishSession(
            serverId: tlsServer.origin.originId,
            serverBaseUrl: tlsServer.origin.baseUri.toString(),
            userId: 202,
            jwtToken: _buildTestJwt(202),
          );
        });

        final AppBootstrapCoordinator coordinator = AppBootstrapCoordinator(
          ports: _buildTestPorts(vault: vault, prefs: prefs),
          dnsLookup: (_) async => <InternetAddress>[
            InternetAddress.loopbackIPv4,
          ],
        );
        final AppBootstrapResult boot =
            (await tester.runAsync<AppBootstrapResult>(() async {
          final AppBootstrapResult res = await coordinator.bootstrap();
          await Future<void>.delayed(const Duration(milliseconds: 150));
          await res.quickAddCubit.refreshBookAndGroupMetadata();
          return res;
        }))!;
        activeBootForTearDown = boot;

        await tester.pumpWidget(FortuneApp.fromBootstrap(boot));
        await tester.pumpAndSettle();

        final BuildContext shellCtx =
            tester.element(find.byType(AdaptivePostureShell));
        final FortuneRouterDelegate routerDelegate =
            Router.of(shellCtx).routerDelegate as FortuneRouterDelegate;
        final AdaptivePostureShellState shell =
            routerDelegate.shellKey.currentState!;

        // 校验 1.0x 下 4-Tab（分组账本治理）与 5-Tab（字典中心 & 记账台）HigSegmentedControl 单行高度 <= 56pt
        shell.showSecondarySubView(ShellSecondarySubView.groupsBooksGovernance);
        await tester.pumpAndSettle();
        final Finder fourTabSeg = find.byType(
          HigSegmentedControl<GroupsBooksManageTab>,
        );
        expect(fourTabSeg, findsOneWidget);
        expect(tester.getSize(fourTabSeg).height, lessThanOrEqualTo(56.0));

        shell.showSecondarySubView(
          ShellSecondarySubView.dictionariesGovernance,
        );
        await tester.pumpAndSettle();
        final Finder dictSegs = find.byWidgetPredicate(
          (Widget w) =>
              w.runtimeType.toString().startsWith('HigSegmentedControl<'),
        );
        expect(dictSegs, findsWidgets);
        expect(tester.getSize(dictSegs.first).height, lessThanOrEqualTo(56.0));

        // 打开极速记账台抽屉
        shell.showSecondarySubView(ShellSecondarySubView.none);
        await tester.pumpAndSettle();
        shell.openEditorSheet();
        await tester.pumpAndSettle();

        // 空草稿态首屏草稿占位框高度严格为 0.0
        final Finder draftBoxAnchor = find.byKey(
          const ValueKey<String>('quick_add_dual_slot_draft_box_anchor'),
        );
        expect(draftBoxAnchor, findsOneWidget);
        expect(tester.getSize(draftBoxAnchor).height, equals(0.0));

        // 预设合法金额 + 账户 + 分类，收起数字键盘后点击「再记一笔」-> 提交入账、抽屉保持打开且数字键盘自动重开
        await tester.runAsync<void>(
          () => boot.quickAddCubit.selectPrimaryAccount(301),
        );
        boot.quickAddCubit
          ..selectPrimaryCategory(11, categoryName: '云服务支出')
          ..onUserEditedMainExpression('88');
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('quick_add_collapse_keypad_btn')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('quick_add_record_another_btn')),
          findsOneWidget,
        );

        final HigButton recordAnotherWidget = tester.widget<HigButton>(
          find.byKey(const ValueKey<String>('quick_add_record_another_btn')),
        );
        expect(recordAnotherWidget.onPressed, isNotNull);
        await tester.runAsync(() async {
          recordAnotherWidget.onPressed!.call();
          await Future<void>.delayed(const Duration(milliseconds: 180));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(tlsServer.billAddCalls, equals(1));
        // 抽屉仍开启，且数字键盘已重新展开
        expect(find.byType(HigNumericKeypad), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('quick_add_collapse_keypad_btn')),
          findsOneWidget,
        );

        // 再录入一笔并点击「完成入账」-> 提交成功后非驻留记账抽屉自动收起！
        await tester.runAsync<void>(
          () => boot.quickAddCubit.selectPrimaryAccount(301),
        );
        boot.quickAddCubit
          ..selectPrimaryCategory(11, categoryName: '云服务支出')
          ..onUserEditedMainExpression('65');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        await tester.tap(
          find.byKey(const ValueKey<String>('quick_add_collapse_keypad_btn')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        final HigButton commitBtnWidget = tester.widget<HigButton>(
          find.byKey(const ValueKey<String>('quick_add_collapsed_commit_btn')),
        );
        expect(commitBtnWidget.onPressed, isNotNull);
        await tester.runAsync(() async {
          commitBtnWidget.onPressed!.call();
          await Future<void>.delayed(const Duration(milliseconds: 180));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(tlsServer.billAddCalls, equals(2));
        // 非驻留记账抽屉已自动收起（此刻 popRoute 在根舞台返回 false）
        expect(await routerDelegate.popRoute(), isFalse);
      },
    );

    testWidgets(
      '⑧ 周期记账列表正常态 (hideAmounts == false) 从单/双层 JSON 及 categoryAmountPair 准确解析显示真实金额，且汇率中心 initState 自动触发加载',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _UiP3LiveMockTlsServer tlsServer =
            (await tester.runAsync<_UiP3LiveMockTlsServer>(
          _UiP3LiveMockTlsServer.start,
        ))!;
        AppBootstrapResult? activeBootForTearDown;
        addTearDown(
          () => tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 80));
            await activeBootForTearDown?.dispose();
            await tlsServer.close();
          }),
        );

        final InMemorySecureVault vault = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver prefs =
            InMemoryLegacyPreferencesDriver(
          initialValues: <String, Object?>{
            LegacyStorageKeys.v2InstallMarker: true,
          },
        );
        await tester.runAsync(() async {
          await vault.write(
            namespace: VaultNamespace.migrationJournal,
            key: LegacyStorageKeys.v3MigrationJournalKey,
            value: const MigrationJournalV1(
              stage: MigrationStage.completed,
            ).toJsonString(),
          );
          await TrustedCertFingerprintStore(secureVault: vault)
              .savePinAndVerifyReadback(
            origin: tlsServer.origin,
            sha256Fingerprint: _kUiP3CertSha256,
          );
          await ActiveSessionVault(secureVault: vault).establishSession(
            serverId: tlsServer.origin.originId,
            serverBaseUrl: tlsServer.origin.baseUri.toString(),
            userId: 202,
            jwtToken: _buildTestJwt(202),
          );
        });

        final AppBootstrapCoordinator coordinator = AppBootstrapCoordinator(
          ports: _buildTestPorts(vault: vault, prefs: prefs),
          dnsLookup: (_) async => <InternetAddress>[
            InternetAddress.loopbackIPv4,
          ],
        );
        final AppBootstrapResult boot =
            (await tester.runAsync<AppBootstrapResult>(() async {
          final AppBootstrapResult res = await coordinator.bootstrap();
          await Future<void>.delayed(const Duration(milliseconds: 120));
          await res.recurringBillsCubit.loadWorkspace();
          return res;
        }))!;
        activeBootForTearDown = boot;

        expect(boot.amountMaskCubit.state.hideAmounts, isFalse);

        await tester.pumpWidget(FortuneApp.fromBootstrap(boot));
        await tester.pumpAndSettle();

        final BuildContext shellCtx =
            tester.element(find.byType(AdaptivePostureShell));
        final FortuneRouterDelegate routerDelegate =
            Router.of(shellCtx).routerDelegate as FortuneRouterDelegate;
        final AdaptivePostureShellState shell =
            routerDelegate.shellKey.currentState!;

        // 1. 进入周期自动记账子页，核对单层 JSON (128.50) 与双层 JSON + categoryAmountPair (299.00) 真实金额显示
        shell.showSecondarySubView(ShellSecondarySubView.recurringBillsCenter);
        await tester.pumpAndSettle();

        expect(find.byType(RecurringBillsScreen), findsOneWidget);
        expect(find.textContaining('128.50'), findsWidgets);
        expect(find.textContaining('299.00'), findsWidgets);

        // 2. 直接挂载独立 CurrenciesCenterView（未事先手调 loadRates），验证 initState 自动触发 GET /fortune/currency
        final int fetchBefore = tlsServer.currencyFetchCalls;
        final CurrenciesCubit freshCurrenciesCubit = CurrenciesCubit(
          apiService: CurrenciesApiService(
            apiClientProvider: () => FortuneApiClient(
              origin: tlsServer.origin,
              tlsClientFactory: TofuTlsHttpClientFactory(
                pinStore: TrustedCertFingerprintStore(secureVault: vault),
                dnsLookup: (_) async => <InternetAddress>[
                  InternetAddress.loopbackIPv4,
                ],
              ),
              activeSessionVault: boot.activeSessionVault,
              outboxStore: ServerRevocationOutboxStore(
                secureVault: vault,
                tlsClientFactory: TofuTlsHttpClientFactory(
                  pinStore: TrustedCertFingerprintStore(secureVault: vault),
                  dnsLookup: (_) async => <InternetAddress>[
                    InternetAddress.loopbackIPv4,
                  ],
                ),
                clockTracker: TrustedServerClockTracker(
                  monotonicMillisProvider: () => 1000,
                ),
              ),
              clockTracker: TrustedServerClockTracker(
                monotonicMillisProvider: () => 1000,
              ),
              scopeReader: boot.activeScopeCubit,
            ),
          ),
          activeScopeCubit: boot.activeScopeCubit,
        );
        addTearDown(freshCurrenciesCubit.close);

        await tester.runAsync(() async {
          await tester.pumpWidget(
            MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<ActiveScopeCubit>.value(
                  value: boot.activeScopeCubit,
                ),
                BlocProvider<AmountMaskCubit>.value(
                  value: boot.amountMaskCubit,
                ),
              ],
              child: MaterialApp(
                theme: buildFortuneThemeData(
                  brightness: Brightness.light,
                ),
                home: Scaffold(
                  body: CurrenciesCenterView(cubit: freshCurrenciesCubit),
                ),
              ),
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 180));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(tlsServer.currencyFetchCalls, greaterThan(fetchBefore));
        expect(freshCurrenciesCubit.state.allRates, isNotEmpty);
        expect(find.textContaining('7.2345'), findsWidgets);
      },
    );
  });
}

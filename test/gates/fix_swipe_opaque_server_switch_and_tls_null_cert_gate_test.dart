import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/bootstrap/app_bootstrap_coordinator.dart';
import 'package:fortuneboot/app/platform/platform_port_registry.dart';
import 'package:fortuneboot/app/shell/hig_shell_chrome.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/dashboard/dashboard.dart';

const String _kPinnedCertASha256 =
    '3083b59434de529af7d3cb746f3725762d7544064f4c26da147ac7580b0e24fe';

const String _kMitmCertBSha256 =
    '026577898b8aac4f9f4cda595a998d16829e0b9d5a48f0c1e8fcad3408d3a698';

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

const String _kCertBPem = '''
-----BEGIN CERTIFICATE-----
MIIDZzCCAk+gAwIBAgIUeyWYmAJnNoOo+fp/4DWmW6RTXawwDQYJKoZIhvcNAQEL
BQAwNTESMBAGA1UEAwwJMTI3LjAuMC4xMR8wHQYDVQQKDBZGb3J0dW5lQm9vdC1U
ZXN0LUNlcnRCMB4XDTI2MTIyNDExMDE0MloXDTM2MTIyMTExMDE0MlowNTESMBAG
A1UEAwwJMTI3LjAuMC4xMR8wHQYDVQQKDBZGb3J0dW5lQm9vdC1UZXN0LUNlcnRC
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAqB9L1AT1MD+2DjNBvvMZ
NzMenlf5WgyTPmYapmoTtx57HsVvyD/3gPfxFQ4j636TCv+0m/TlDF3JcgrGevvb
5dqc4v8VZPIOPJQ3p8wnvRVh2Q69QHfyBJlWTi6mcNAQOASksa1tHKt6l3xrA+w3
M+WbmPKGq0aFi3l2lFps7R/kPFwJlQS9zLohniBaIUzjqKYvwL9TDX/WkJP7gUjc
P2X4LP4khqfPGNIen0cT0w1vxy9Pzbbti250ocaUvpRoQuu8tcTdWHLEp7ffYg1v
MetApHA3ClazJwqLj5/V7mHigeauUBzzVS3c23bkv2RmzaouPHf+x9FNx6+K3OZ6
HwIDAQABo28wbTAdBgNVHQ4EFgQUmETwg0UEFHo0wvZliO6hf7w56+8wHwYDVR0j
BBgwFoAUmETwg0UEFHo0wvZliO6hf7w56+8wDwYDVR0TAQH/BAUwAwEB/zAaBgNV
HREEEzARhwR/AAABgglsb2NhbGhvc3QwDQYJKoZIhvcNAQELBQADggEBAErPgvnC
UVuFm9dEbyDa0EpWSAMHPMZpDGzigWUjlFfjBpFSEsMbOOxjEh/gU8yMtr8HMe13
hB8jJa/XVS6ZwcURIoErs4HcBuoazsdBRIBRkcx1/QUMMTGeEwNC3bUmxMlAgR64
Kcx9odk0S8/2MuMYOE+zFHpyF2y9UeW97syJxDbuYeYrHSVmal5rbhcqR8abx3CL
Q0sK13+VAoW/HK4BOCmnhGKvJ2VhG1d1ThjSTOHL6LFQGJ8P40sVNwpd7hXXaJWB
zXRuQOv0k4/3HYKfM8O05TXT5QZq/ad1ikhB/1Yi6MXotpa2COTj2VCmO3+WLjXN
/FEjggBJoJ0+duM=
-----END CERTIFICATE-----
''';

const String _kCertBKeyPem = '''
-----BEGIN PRIVATE KEY-----
MIIEvgIBADANBgkqhkiG9w0BAQEFAASCBKgwggSkAgEAAoIBAQCoH0vUBPUwP7YO
M0G+8xk3Mx6eV/laDJM+ZhqmahO3HnsexW/IP/eA9/EVDiPrfpMK/7Sb9OUMXcly
CsZ6+9vl2pzi/xVk8g48lDenzCe9FWHZDr1Ad/IEmVZOLqZw0BA4BKSxrW0cq3qX
fGsD7Dcz5ZuY8oarRoWLeXaUWmztH+Q8XAmVBL3MuiGeIFohTOOopi/Av1MNf9aQ
k/uBSNw/Zfgs/iSGp88Y0h6fRxPTDW/HL0/Ntu2LbnShxpS+lGhC67y1xN1YcsSn
t99iDW8x60CkcDcKVrMnCouPn9XuYeKB5q5QHPNVLdzbduS/ZGbNqi48d/7H0U3H
r4rc5nofAgMBAAECggEAC1yaFkkDfPBBUHJcVhg9swJMZm0Rl+lTphrmYCq5DF4N
+gVjyYexJVEcRM0A1nBmZY7kWMnTFOPdskxSH4uXz8/XXGvauUi2d5eYr0lXwiqI
w0+AsLOqcm8eawgyDVuyTObbbnqG7jIUhdpNrSUwkdxJiKuTOE36xnM99UarJ9cs
0Pfh3noX0e91OFR06GwWjF1rGeavb5xumbUW3VFJNp9jt75+DOG82208bng2+V31
kPYOlgACq2VLkYqr+cw6fmdk51P4TyNlnv5MP3Uz+ic7KGIPu7KVSuunBMD6/JkG
8cJps9SkI/yBO+FD0UJENFnXPe94z8FaY5aUltWvuQKBgQDcYOvO4X7+Yq0txhb9
X86431UaXQjKcByYVhig2qHNlOWSPaNoQ0A2aKUEX8RH8iQRpaXA1fDK6hhCd/vk
XeEWMAhCZhd6/i2atkKGQ80waMtIktmIkkYJaQcMz/2KIQPwgcJXLdNHnaTyoe80
iPNrfeqfU0vwqVrHIxKSUB4inQKBgQDDTA1InEnoGrtUJwLf+IT9RVv7ISOGzkt5
hik+a6/ewR/orDxJRpiRoIG7LsTlGpnHn0amuIFfEQKPZ8xV1Z6rOVUnf6jH9dRK
7Mf9SWbyWjFoKrgkOSjTCm33wpT1h6iI7lGSXaEgCKZhchaW7GTCSMBy4+3CrP2K
WH2/iMdE6wKBgQDAvM9fVx3/E4QMRXPz0yfzzfcbIITAr/6CSMIvZCcgqnmBRgE0
/aQaMbkosyzyE1byTCJEHZgDj2r6Lv+RQX3LLuT6VVlxyv1Nkttpm8DH9s7bQPuZ
kvxH3KA612kRtkBAxuuV3VEsEDajsXaIRsJFn5FkGLCQ4Tywbv8eEY3ZjQKBgQDC
5RCUl7OBt7ueXVgXHzHIdwE1+nozu4fCfMqICnt2NxCa59c54QO8wIr2u9OuNv+k
ISUmmBYzQwxlBFb8ibRQd2StiE5tTrxPEUD7WdcsoCmSJJ+jNo+xHEVl7X8uD/V2
wS4SfPGgwEEaGfrFHp/m6ydzAFdz4aMb/vduvxbthQKBgAKMyZjrsakJr6vT8dcd
d8NFL40moyT94jEos2Hg+G1JBJdJ1GRE+ggxM11ee5ZJ/iF7N4m1f91QIDdheMsM
i1GywEAhYcikdMnjmdfKiTtKA57LxWktQdHhN1XjIkucXxQX/xy0HAxwoMYZja0Z
88swGkl3sP1rk8YupGOgKf1j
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

class _NoOpFilePickerPort implements FilePickerPort {
  const _NoOpFilePickerPort();

  @override
  Future<List<PickedAttachmentDescriptor>> pickImageFromGallery({
    int maxImages = 1,
  }) async =>
      const <PickedAttachmentDescriptor>[];

  @override
  Future<List<PickedAttachmentDescriptor>> pickDocumentFile({
    int remainingQuota = AttachmentConstraints.maxAttachmentsPerOwner,
  }) async =>
      const <PickedAttachmentDescriptor>[];

  @override
  Future<List<PickedAttachmentDescriptor>> pickReceiptAttachments({
    int remainingQuota = AttachmentConstraints.maxAttachmentsPerOwner,
  }) async =>
      const <PickedAttachmentDescriptor>[];

  @override
  Future<PickedAttachmentDescriptor?> pickImportExcelFile() async => null;
}

class _NoOpBiometricPort implements BiometricPort {
  const _NoOpBiometricPort();

  @override
  Future<BiometricCapabilitySnapshot> probeCapability() async =>
      BiometricCapabilitySnapshot.unsupported;

  @override
  Future<BiometricAuthOutcome> authenticateSingleFlight({
    required String localizedReason,
    Duration timeout = const Duration(seconds: 30),
  }) async =>
      BiometricAuthOutcome.hardwareUnavailable;
}

class _NoOpScreenProtectionPort implements ScreenProtectionPort {
  _NoOpScreenProtectionPort();

  final StreamController<ScreenPrivacyState> _ctrl =
      StreamController<ScreenPrivacyState>.broadcast();
  ScreenPrivacyState _state = ScreenPrivacyState.initialProtected;

  @override
  ScreenPrivacyState get currentState => _state;

  @override
  Stream<ScreenPrivacyState> get privacyStateChanges => _ctrl.stream;

  @override
  Future<void> setScreenCaptureBlocked({required bool blocked}) async {
    _state = ScreenPrivacyState(
      screenCaptureBlocked: blocked,
      backgroundBlurActive: _state.backgroundBlurActive,
    );
    _ctrl.add(_state);
  }

  @override
  Future<void> setBackgroundPrivacyMaskActive({required bool active}) async {
    _state = ScreenPrivacyState(
      screenCaptureBlocked: _state.screenCaptureBlocked,
      backgroundBlurActive: active,
    );
    _ctrl.add(_state);
  }
}

class _NoOpImageSavePort implements ImageSavePort {
  const _NoOpImageSavePort();

  @override
  Future<ImageSaveResult> savePngToGallery({
    required Uint8List pngBytes,
    required String suggestedFileName,
  }) async =>
      const ImageSaveResult(outcome: ImageSaveOutcome.saved);
}

class _NoOpDocumentExportPort implements DocumentExportPort {
  const _NoOpDocumentExportPort();

  @override
  Future<DocumentExportResult> exportOrShareDocument(
    DocumentExportRequest request,
  ) async =>
      const DocumentExportResult(outcome: DocumentExportOutcome.exported);
}

PlatformPortRegistry _buildInMemoryPorts({
  required InMemorySecureVault secureVault,
  required InMemoryLegacyPreferencesDriver prefs,
}) {
  return PlatformPortRegistry(
    secureVault: secureVault,
    biometric: const _NoOpBiometricPort(),
    screenProtection: _NoOpScreenProtectionPort(),
    filePicker: const _NoOpFilePickerPort(),
    imageSave: const _NoOpImageSavePort(),
    documentExport: const _NoOpDocumentExportPort(),
    ohosSnapshotBridge: OhosDesktopSnapshotBridge(isOhosPlatformOverride: false),
    legacyPreferencesDriver: prefs,
    legacyVerifierDriver: InMemoryLegacyVerifierDriver(),
  );
}

SecurityContext _serverCtx({required String cert, required String key}) {
  return SecurityContext()
    ..useCertificateChainBytes(utf8.encode(cert))
    ..usePrivateKeyBytes(utf8.encode(key));
}

String _makeJwt({required int userId, required String tag}) {
  final String header = base64Url
      .encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'))
      .replaceAll('=', '');
  final String payload = base64Url
      .encode(
        utf8.encode(
          jsonEncode(<String, Object?>{
            'userId': userId,
            'exp': 1950000000,
            'tag': tag,
          }),
        ),
      )
      .replaceAll('=', '');
  return '$header.$payload.sig_$tag';
}

void main() {
  group('Bug #1 侧滑退出二级页面前景底部画布不透明回归门禁', () {
    testWidgets(
      '右滑返回二级页面（dx > 0）时，前景 DecoratedBox 始终携带当前品牌主题 groupedCanvas 不透明底色，卡片间隙零透底',
      (WidgetTester tester) async {
        for (final (FortuneBrandTheme themeId, Brightness brightness)
            in <(FortuneBrandTheme, Brightness)>[
          (FortuneBrandTheme.xuanPaperInk, Brightness.light),
          (FortuneBrandTheme.obsidianGold, Brightness.dark),
          (FortuneBrandTheme.vibrantCoral, Brightness.light),
        ]) {
          final ThemeData themeData = buildFortuneThemeData(
            brightness: brightness,
            brandTheme: themeId,
          );
          final Color expectedCanvasColor =
              themeData.extension<FortuneSemanticTheme>()!.surfaces.groupedCanvas;

          await tester.pumpWidget(
            MaterialApp(
              theme: themeData,
              home: Scaffold(
                backgroundColor: expectedCanvasColor,
                body: SizedBox(
                  width: 390,
                  height: 844,
                  child: HigInteractiveCupertinoPopStack(
                    onCommitPop: () {},
                    underlayerBuilder: (BuildContext context) => const ColoredBox(
                      color: Color(0xFFFF00FF),
                      child: Center(child: Text('底层设置总览文字')),
                    ),
                    // 复现 _buildSubViewWithTopHeader 结构：顶栏不透明、下方 Column 卡片间隙无独立底色
                    child: const Column(
                      children: <Widget>[
                        SizedBox(height: 56, child: ColoredBox(color: Colors.white)),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('分组、成员与账本管理前景卡片'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );

          await tester.pumpAndSettle();

          // 模拟从左缘 10px 处越过水平手势识别阈值后向右拖动 120px（复现 IMG_8313 侧滑中途截图姿态）
          final TestGesture gesture =
              await tester.startGesture(const Offset(10.0, 420.0));
          await tester.pump();
          await gesture.moveBy(const Offset(24.0, 0.0));
          await tester.pump();
          await gesture.moveBy(const Offset(120.0, 0.0));
          await tester.pump();

          final Finder topTranslateFinder = find.byKey(
            const ValueKey<String>('hig_pop_stack_top_page_translate'),
          );
          expect(topTranslateFinder, findsOneWidget);
          final Transform topTransform =
              tester.widget<Transform>(topTranslateFinder);
          expect(topTransform.transform.getTranslation().x, greaterThan(50.0));

          final Finder foregroundDecoratedFinder = find.descendant(
            of: topTranslateFinder,
            matching: find.byType(DecoratedBox),
          );
          expect(foregroundDecoratedFinder, findsWidgets);

          final DecoratedBox foregroundBox =
              tester.widget<DecoratedBox>(foregroundDecoratedFinder.first);
          final BoxDecoration boxDecoration =
              foregroundBox.decoration as BoxDecoration;

          expect(
            boxDecoration.color,
            equals(expectedCanvasColor),
            reason: '主题 $themeId ($brightness) 侧滑返回前景必须绑定 groupedCanvas 底色',
          );
          expect(
            boxDecoration.color!.a,
            equals(1.0),
            reason: '侧滑返回前景画布 Alpha 必须严格为 1.0（零透明透底）',
          );
          expect(boxDecoration.boxShadow, isNotNull);

          await gesture.cancel();
          await tester.pumpAndSettle();
        }
      },
    );
  });

  group('Bug #2 切换服务器跨源 Token 隔离、冷启动 sessionEpoch=32 同步与 107 过期无感重登门禁', () {
    test(
      '复现并验证：(A) 切服瞬间旧服 FortuneApiClient 零字节阻断跨源串票与误驱逐；(B) 冷启动 epoch=32 对齐滑动换票与 107 静默 RSA 续接',
      () async {
        final HttpOverrides? savedOverrides = HttpOverrides.current;
        HttpOverrides.global = null;
        addTearDown(() {
          HttpOverrides.global = savedOverrides;
        });

        final String initialServerBJwt =
            _makeJwt(userId: 22, tag: 'demo_initial_token');
        final Set<String> validServerAJwts = <String>{
          _makeJwt(userId: 11, tag: 'home_zhang_v1'),
        };
        final Set<String> validServerBJwts = <String>{
          initialServerBJwt,
        };
        int serverACrossToken107Hits = 0;
        int serverBLoginCount = 0;
        bool rotateOnNextServerACall = false;

        final HttpServer serverA = await HttpServer.bindSecure(
          InternetAddress.loopbackIPv4,
          0,
          _serverCtx(cert: _kCertAPem, key: _kCertAKeyPem),
        );
        serverA.listen((HttpRequest req) async {
          req.response.headers.contentType = ContentType.json;
          final String auth =
              req.headers.value(HttpHeaders.authorizationHeader) ?? '';
          final String token = auth.startsWith('Bearer ')
              ? auth.substring(7).trim()
              : auth.trim();
          if (!validServerAJwts.contains(token)) {
            serverACrossToken107Hits += 1;
            req.response
              ..statusCode = 200
              ..write('{"code":107,"msg":"token异常"}');
            await req.response.close();
            return;
          }
          if (rotateOnNextServerACall) {
            rotateOnNextServerACall = false;
            final String rotated = _makeJwt(userId: 11, tag: 'home_zhang_v2');
            validServerAJwts.add(rotated);
            req.response.headers.set('Authorization', 'Bearer $rotated');
          }
          req.response
            ..statusCode = 200
            ..write('{"code":0,"data":{"totalIncome":100,"totalExpense":50}}');
          await req.response.close();
        });

        final HttpServer serverB = await HttpServer.bindSecure(
          InternetAddress.loopbackIPv4,
          0,
          _serverCtx(cert: _kCertAPem, key: _kCertAKeyPem),
        );
        serverB.listen((HttpRequest req) async {
          req.response.headers.contentType = ContentType.json;
          switch (req.uri.path) {
            case '/getApiVersion':
              req.response.write('{"code":0,"data":"1.9.3"}');
            case '/getConfig':
              req.response.write(
                '{"code":0,"data":{"isCaptchaOn":false,"registerEnabled":false,'
                '"passwordRsaTransportSupported":true,"serverTimezone":"Asia/Shanghai"}}',
              );
            case '/getIcp':
              req.response.write('{"code":0,"data":""}');
            case '/getRsaPublicKey':
              req.response.write('{"code":0,"data":"$_kLoginRsaBareBase64Pub"}');
            case '/login':
              serverBLoginCount += 1;
              final String freshDemoJwt =
                  _makeJwt(userId: 22, tag: 'demo_fresh_$serverBLoginCount');
              validServerBJwts.add(freshDemoJwt);
              req.response.write(
                jsonEncode(<String, Object?>{
                  'code': 0,
                  'data': <String, Object?>{
                    'token': freshDemoJwt,
                    'currentUser': <String, Object?>{
                      'userInfo': <String, Object?>{
                        'userId': 22,
                        'username': 'demo',
                        'nickname': 'FortuneDemo',
                      },
                      'roleKey': 'admin',
                      'permissions': <String>['*:*:*'],
                    },
                  },
                }),
              );
            case '/fortune/group/getDefaultGroupId':
              final String auth =
                  req.headers.value(HttpHeaders.authorizationHeader) ?? '';
              final String tok = auth.replaceFirst('Bearer ', '').trim();
              if (!validServerBJwts.contains(tok)) {
                req.response.write('{"code":107,"msg":"token异常"}');
              } else {
                req.response.write('{"code":0,"data":200}');
              }
            case '/fortune/group/getEnableList':
              req.response.write(
                '{"code":0,"data":[{"groupId":200,"groupName":"默认组",'
                '"role":1,"defaultCurrency":"CNY","defaultBookId":201,"enable":true}]}',
              );
            case '/fortune/book/getEnableList':
              req.response.write(
                '{"code":0,"data":[{"bookId":201,"groupId":200,'
                '"bookName":"2024-2026 全景家庭生活账本","currency":"CNY","enable":true}]}',
              );
            default:
              final String auth =
                  req.headers.value(HttpHeaders.authorizationHeader) ?? '';
              final String tok = auth.replaceFirst('Bearer ', '').trim();
              if (!validServerBJwts.contains(tok)) {
                req.response.write('{"code":107,"msg":"token异常"}');
              } else {
                req.response.write('{"code":0,"data":{}}');
              }
          }
          await req.response.close();
        });

        // 模拟真机历经多次重启后 Keychain 中 ActiveSessionVault.sessionEpoch 已累积到 31（切服后为 32！）
        final InMemorySecureVault rawVault = InMemorySecureVault();
        final InMemoryLegacyPreferencesDriver prefs =
            InMemoryLegacyPreferencesDriver();
        final TrustedCertFingerprintStore pinStore =
            TrustedCertFingerprintStore(secureVault: rawVault);
        final ServerOriginKey originA = ServerOriginKey.fromHostPort(
          host: '127.0.0.1',
          port: serverA.port,
        );
        final ServerOriginKey originB = ServerOriginKey.fromHostPort(
          host: '127.0.0.1',
          port: serverB.port,
        );
        await pinStore.savePinAndVerifyReadback(
          origin: originA,
          sha256Fingerprint: _kPinnedCertASha256,
        );
        await pinStore.savePinAndVerifyReadback(
          origin: originB,
          sha256Fingerprint: _kPinnedCertASha256,
        );

        final String serverAJwtV1 = validServerAJwts.first;
        await rawVault.write(
          namespace: VaultNamespace.activeSession,
          key: ActiveSessionVault.storageKey,
          value: ActiveSessionRecord(
            serverId: originA.originId,
            serverBaseUrl: originA.originUrl,
            userId: 11,
            jwtToken: serverAJwtV1,
            jwtExpiresAtEpochSeconds: 1950000000,
            sessionEpoch: 31,
          ).toJsonString(),
        );
        await rawVault.write(
          namespace: VaultNamespace.activeSession,
          key: LegacyStorageKeys.v3CachedUserInfo,
          value: jsonEncode(<String, Object?>{
            'userInfo': <String, Object?>{
              'userId': 11,
              'username': 'zhang',
              'nickname': '张',
            },
            'roleKey': 'admin',
            'permissions': <String>['*:*:*'],
          }),
        );
        await rawVault.write(
          namespace: VaultNamespace.migrationJournal,
          key: LegacyStorageKeys.v3MigrationJournalKey,
          value: const MigrationJournalV1(
            stage: MigrationStage.completed,
          ).toJsonString(),
        );
        await prefs.writeBool(LegacyStorageKeys.v2InstallMarker, true);
        await prefs.writeString(
          LegacyStorageKeys.v3CurrentServerEndpoint,
          jsonEncode(<String, Object?>{
            'scheme': 'https',
            'host': '127.0.0.1',
            'port': '${serverA.port}',
            'apiPrefix': '',
          }),
        );

        final MultiSessionVaultStore seedMultiStore =
            MultiSessionVaultStore(secureVault: rawVault);
        await seedMultiStore.upsertSession(
          MultiSessionEntry(
            profileId: MultiSessionEntry.buildProfileId(
              serverOriginUrl: originA.originUrl,
              apiPathPrefix: '',
              userId: 11,
            ),
            serverOrigin: originA.originUrl,
            serverId: originA.originId,
            apiPathPrefix: '',
            userId: 11,
            username: 'zhang',
            nickname: '张',
            jwtToken: serverAJwtV1,
            jwtExpiresAtEpochSeconds: 1950000000,
            groupId: 100,
            groupRoleCode: 1,
            groupName: '默认组',
            bookId: 101,
            bookName: '专业账本',
            lastActiveAt: '2027-01-01T09:00:00Z',
          ),
        );
        final MultiSessionEntry demoSavedEntry = MultiSessionEntry(
          profileId: MultiSessionEntry.buildProfileId(
            serverOriginUrl: originB.originUrl,
            apiPathPrefix: '',
            userId: 22,
          ),
          serverOrigin: originB.originUrl,
          serverId: originB.originId,
          apiPathPrefix: '',
          userId: 22,
          username: 'demo',
          nickname: 'F',
          jwtToken: initialServerBJwt,
          jwtExpiresAtEpochSeconds: 1950000000,
          groupId: 200,
          groupRoleCode: 1,
          groupName: '默认组',
          bookId: 201,
          bookName: '2024-2026 全景家庭生活账本',
          lastActiveAt: '2027-01-01T08:00:00Z',
        );
        await seedMultiStore.upsertSession(demoSavedEntry);

        // 用户此前在 demo 站勾选了“记住账号与密码”
        final SavedLoginCredentialVault credVault =
            SavedLoginCredentialVault(secureVault: rawVault);
        await credVault.saveOnLoginSuccess(
          serverOriginUrl: originB.originUrl,
          apiPathPrefix: '',
          username: 'demo',
          password: 'demoPassword123',
          rememberPassword: true,
        );

        final AppBootstrapCoordinator coordinator = AppBootstrapCoordinator(
          ports: _buildInMemoryPorts(
            secureVault: rawVault,
            prefs: prefs,
          ),
          autoHydrateScopeOnSession: false,
        );
        final AppBootstrapResult boot = await coordinator.bootstrap();
        // package:test addTearDown 按 FIFO 顺序执行：先释放全部 Cubit/Dio，再关闭本地回环 TLS Server
        addTearDown(() async {
          await boot.dispose();
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await serverA.close(force: true);
          await serverB.close(force: true);
        });

        // 断言 1：冷启动后 ActiveScopeCubit.sessionEpoch 精准对齐 Keychain 中的 31（而非脱节为 1！）
        expect(boot.activeSessionVault.currentRecord.sessionEpoch, equals(31));
        expect(
          boot.activeScopeCubit.state.snapshot.sessionEpoch,
          equals(31),
          reason: '冷启动后 ActiveScopeCubit 必须与 ActiveSessionVault 代次 1:1 对齐',
        );

        // 断言 2：冷启动后服务器 A 响应头触发单飞滑动续期，新 Token 必须成功回写 MultiSessionVaultStore
        rotateOnNextServerACall = true;
        final FortuneApiClient clientA = boot.apiClientResolver(originA)!;
        await clientA.getJson('/fortune/dashboard/probe');
        final MultiSessionEntry refreshedA = boot
            .multiSessionVaultStore.cachedSessions
            .firstWhere((MultiSessionEntry e) => e.userId == 11);
        expect(
          refreshedA.jwtToken,
          isNot(equals(serverAJwtV1)),
          reason: '冷启动代次对齐后，单飞滑动换发的新 JWT 必须实时同步回多会话金库',
        );

        // 断言 3 (Sub-case 2A)：切换至有效会话服务器 B（epoch 推进至 32）；
        // 此时旧服务器 A 客户端若有残留迟到请求发包，必须在 0 网络字节前短路且绝不触发跨源 107 误驱逐服务器 B！
        final bool switched =
            await boot.authOnboardingCubit.switchActiveSession(demoSavedEntry);
        expect(switched, isTrue);
        expect(boot.activeSessionVault.currentRecord.sessionEpoch, equals(32));
        expect(boot.activeScopeCubit.state.snapshot.sessionEpoch, equals(32));

        await expectLater(
          clientA.getJson('/fortune/late_request_from_old_server_a'),
          throwsA(isA<UnauthenticatedSessionException>()),
        );
        expect(
          serverACrossToken107Hits,
          equals(0),
          reason: '旧服务器客户端严禁将新服务器 B 的 Token 串发至旧服务器 A',
        );
        expect(
          boot.activeSessionVault.currentRecord.hasActiveJwt,
          isTrue,
          reason: '拦截跨源旧请求后，新服务器 B 的活跃会话必须完好无损',
        );

        // 断言 4 (Sub-case 2B · 复现 IMG_8315 场景)：模拟服务器 B 后台 Redis 会话超时过期（code=107, epoch=32）
        validServerBJwts.remove(initialServerBJwt);
        final FortuneApiClient clientB = boot.apiClientResolver(originB)!;
        await expectLater(
          clientB.getJson('/fortune/dashboard/overview'),
          throwsA(isA<FortuneSessionExpiredException>()),
        );

        // 等待异步 _scopeSyncSub -> _handleExpiredActiveSessionFallback -> Stage1 + 静默 submitRsaLogin 完成
        for (int i = 0;
            i < 60 &&
                (!boot.activeScopeCubit.state.snapshot.hasAuthenticatedSession ||
                    serverBLoginCount == 0);
            i++) {
          await Future<void>.delayed(const Duration(milliseconds: 25));
        }

        expect(
          serverBLoginCount,
          equals(1),
          reason: '已记住密码且无图形验证码时，107 过期应自动执行单次静默 RSA 重登',
        );
        expect(
          boot.activeScopeCubit.state.snapshot.hasAuthenticatedSession,
          isTrue,
          reason: '静默重登完成后会话自动无缝恢复，零僵尸报错停留',
        );
        expect(boot.activeScopeCubit.state.username, equals('demo'));

        // 用续接后的全新 Token 再次请求服务器 B，100% 返回 code=0，且等待监听流派生的后台请求平息
        final FortuneApiResponse<Object?> retryResp =
            await clientB.getJson('/fortune/dashboard/overview');
        expect(retryResp.data, isA<Map<Object?, Object?>>());
        await Future<void>.delayed(const Duration(milliseconds: 80));
      },
    );
  });

  group('Bug #3 4G 弱网 TLS 握手中途断连防误报 tls_mitm(actual=null) 与多并发钉扎连接门禁', () {
    test(
      '复现并验证：(A) 6 路并发钉扎 HTTPS 请求零 actual=null 误报；(B) 4G 握手中途未收到证书即 EOF/RST 原样抛连接中断而非 TlsPinMismatchException；(C) 真实错误证书 Cert B 仍 100% 握手期阻断',
      () async {
        final HttpOverrides? savedOverrides = HttpOverrides.current;
        HttpOverrides.global = null;
        addTearDown(() {
          HttpOverrides.global = savedOverrides;
        });

        final InMemorySecureVault vault = InMemorySecureVault();
        final TrustedCertFingerprintStore pinStore =
            TrustedCertFingerprintStore(secureVault: vault);
        final TofuTlsHttpClientFactory tlsFactory =
            TofuTlsHttpClientFactory(pinStore: pinStore);

        // (A) 模拟总览页并行发起多路受钉扎 HTTPS 连接（验证隔离 TLS 1.3 PSK Ticket 后零 peerCertificate=null 误报）
        final HttpServer pinnedServer = await HttpServer.bindSecure(
          InternetAddress.loopbackIPv4,
          0,
          _serverCtx(cert: _kCertAPem, key: _kCertAKeyPem),
        );
        addTearDown(() => pinnedServer.close(force: true));
        pinnedServer.listen((HttpRequest req) async {
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write('{"code":0,"data":"pong"}');
          await req.response.close();
        });

        final ServerOriginKey pinnedOrigin = ServerOriginKey.fromHostPort(
          host: '127.0.0.1',
          port: pinnedServer.port,
        );
        await pinStore.savePinAndVerifyReadback(
          origin: pinnedOrigin,
          sha256Fingerprint: _kPinnedCertASha256,
        );

        final ActiveSessionVault sessionVault =
            ActiveSessionVault(secureVault: vault);
        await sessionVault.establishSession(
          serverId: pinnedOrigin.originId,
          serverBaseUrl: pinnedOrigin.originUrl,
          userId: 1,
          jwtToken: _makeJwt(userId: 1, tag: 'tls_test'),
        );
        addTearDown(() => sessionVault.dispose());

        final TrustedServerClockTracker clockTracker =
            TrustedServerClockTracker();
        final FortuneApiClient pinnedClient = FortuneApiClient(
          origin: pinnedOrigin,
          tlsClientFactory: tlsFactory,
          activeSessionVault: sessionVault,
          outboxStore: ServerRevocationOutboxStore(
            secureVault: vault,
            tlsClientFactory: tlsFactory,
            clockTracker: clockTracker,
          ),
          clockTracker: clockTracker,
        );
        addTearDown(() => pinnedClient.close(force: true));

        // 连续两轮 6 并发请求（覆盖新建连接、TLS 1.3 Ticket 下发后二次建连与连接池复用）
        for (int round = 0; round < 2; round++) {
          final List<FortuneApiResponse<Object?>> responses = await Future.wait(
            List<Future<FortuneApiResponse<Object?>>>.generate(
              6,
              (int i) => pinnedClient.getJson('/fortune/parallel_$i'),
            ),
          );
          expect(responses.length, equals(6));
        }

        // (B) 复现 IMG_8314 场景：原始 TCP 服务端接受连接并在收到 ClientHello 首包后、发送 Certificate 前立即关闭连接（模拟 4G 移动网络握手中途断流）
        final ServerSocket midHandshakeDropServer = await ServerSocket.bind(
          InternetAddress.loopbackIPv4,
          0,
        );
        addTearDown(() => midHandshakeDropServer.close());
        midHandshakeDropServer.listen((Socket rawClient) {
          late final StreamSubscription<Uint8List> sub;
          sub = rawClient.listen(
            (Uint8List _) {
              unawaited(sub.cancel());
              rawClient.destroy();
            },
            onError: (Object _) => rawClient.destroy(),
            onDone: () => rawClient.destroy(),
          );
        });

        final ServerOriginKey flaky4gOrigin = ServerOriginKey.fromHostPort(
          host: '127.0.0.1',
          port: midHandshakeDropServer.port,
        );
        await pinStore.savePinAndVerifyReadback(
          origin: flaky4gOrigin,
          sha256Fingerprint: _kPinnedCertASha256,
        );
        await sessionVault.establishSession(
          serverId: flaky4gOrigin.originId,
          serverBaseUrl: flaky4gOrigin.originUrl,
          userId: 1,
          jwtToken: _makeJwt(userId: 1, tag: 'flaky_4g'),
        );

        final FortuneApiClient flaky4gClient = FortuneApiClient(
          origin: flaky4gOrigin,
          tlsClientFactory: tlsFactory,
          activeSessionVault: sessionVault,
          outboxStore: ServerRevocationOutboxStore(
            secureVault: vault,
            tlsClientFactory: tlsFactory,
            clockTracker: clockTracker,
          ),
          clockTracker: clockTracker,
        );
        addTearDown(() => flaky4gClient.close(force: true));

        Object? caught4gError;
        try {
          await flaky4gClient.getJson('/fortune/dashboard/overview');
        } on Object catch (e) {
          caught4gError = e;
        }
        expect(caught4gError, isNotNull);
        expect(
          caught4gError,
          isNot(isA<TlsPinMismatchException>()),
          reason: '未收到对端证书的 4G 握手中途断连绝不能误报为 TlsPinMismatchException[tls_mitm]',
        );
        final String friendlyMsg =
            FortuneNetworkErrorSanitizer.toUserFriendlyMessage(caught4gError!);
        expect(
          friendlyMsg,
          equals(FortuneNetworkErrorSanitizer.unreachableServerMessageZh),
        );
        expect(friendlyMsg.contains('TlsPinMismatchException'), isFalse);
        expect(friendlyMsg.contains('actual=null'), isFalse);

        // 同时验证 DashboardCubit 捕获网络/会话异常时展示友好中文文案，零原始类名倾泻
        final ActiveScopeCubit dashScope = ActiveScopeCubit();
        addTearDown(() => dashScope.close());
        dashScope.establishAuthenticatedSession(
          serverId: flaky4gOrigin.originId,
          userId: 1,
          username: 'zhang',
          groupId: 1,
          groupRole: GroupRole.owner,
          bookId: 1,
        );
        final DashboardCubit dashboardCubit = DashboardCubit(
          apiService: DashboardApiService(
            apiClientProvider: () => flaky4gClient,
          ),
          activeScopeCubit: dashScope,
          coordinationCubit: BillStreamCoordinationCubit(),
          preferencesStore: DashboardPreferencesStore(
            preferencesDriver: InMemoryLegacyPreferencesDriver(),
          ),
        );
        addTearDown(() => dashboardCubit.close());

        await dashboardCubit.refreshAllParallel();
        expect(
          dashboardCubit.state.overviewError,
          equals(FortuneNetworkErrorSanitizer.unreachableServerMessageZh),
          reason: '总览离线提示卡必须展示可理解的中文断连引导，严禁展示原始异常 toString()',
        );

        // (C) 安全红线回归：当对端真正出示了未授权的错误证书 Cert B 时，仍必须 100% 抛出 TlsPinMismatchException(actual=CertB) 且 0 字节应用层泄露！
        int mitmAppBytes = 0;
        final SecureServerSocket realMitmServer = await SecureServerSocket.bind(
          InternetAddress.loopbackIPv4,
          0,
          _serverCtx(cert: _kCertBPem, key: _kCertBKeyPem),
        );
        addTearDown(() => realMitmServer.close());
        realMitmServer.listen(
          (SecureSocket s) {
            s.listen(
              (Uint8List chunk) => mitmAppBytes += chunk.length,
              onError: (Object _) => s.destroy(),
              onDone: () => s.destroy(),
            );
          },
          onError: (Object _) {},
        );

        final ServerOriginKey mitmOrigin = ServerOriginKey.fromHostPort(
          host: '127.0.0.1',
          port: realMitmServer.port,
        );
        await pinStore.savePinAndVerifyReadback(
          origin: mitmOrigin,
          sha256Fingerprint: _kPinnedCertASha256,
        );
        await sessionVault.establishSession(
          serverId: mitmOrigin.originId,
          serverBaseUrl: mitmOrigin.originUrl,
          userId: 1,
          jwtToken: _makeJwt(userId: 1, tag: 'mitm_check'),
        );
        final FortuneApiClient mitmClient = FortuneApiClient(
          origin: mitmOrigin,
          tlsClientFactory: tlsFactory,
          activeSessionVault: sessionVault,
          outboxStore: ServerRevocationOutboxStore(
            secureVault: vault,
            tlsClientFactory: tlsFactory,
            clockTracker: clockTracker,
          ),
          clockTracker: clockTracker,
        );
        addTearDown(() => mitmClient.close(force: true));

        await expectLater(
          mitmClient.getJson('/fortune/dashboard/overview'),
          throwsA(
            isA<TlsPinMismatchException>().having(
              (TlsPinMismatchException e) => e.actualSha256,
              'actualSha256',
              equals(_kMitmCertBSha256),
            ),
          ),
        );
        expect(mitmAppBytes, equals(0));
      },
    );
  });
}

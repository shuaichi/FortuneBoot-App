import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/core/core.dart';

const String kCertASha256 =
    '3083b59434de529af7d3cb746f3725762d7544064f4c26da147ac7580b0e24fe';

const String kCertBSha256 =
    '026577898b8aac4f9f4cda595a998d16829e0b9d5a48f0c1e8fcad3408d3a698';

const String kCertAPem = '''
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

const String kCertAKeyPem = '''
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

const String kCertBPem = '''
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

const String kCertBKeyPem = '''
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

const String kLoginRsaBareBase64Pub =
    'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAriZVDS9i/C2bz84EWFoA'
    'Ksda6K4fC30nsYrMKYPoQveyiLq3y7kRvFqyqXir8H7mvXqjK5m5knek/ikP3SnE'
    'sqlxrTLvT//h1raUjzNyGlxkYH4EZOEwfvzh/Y9LPWkdaMnlDhVKoHRPi1mzZzIy'
    'Lg80dPNSoC/aws/EtzHojefUoVBDzA+58n3z4K7rH2R2uLalVNfEIG+hD59ehJP1'
    'VZFBKzHXEJ/rQCMqEYZ8AS+2hPboph74quMJP7NcASec3RnGvJWzOutCSeINfkCQ'
    'C1588C4GEVIA/ASMflEcgz53slo5yGvJ0gpZwGQQSSEl9nLGAm+lhpKsPkD6Cmao'
    'yQIDAQAB';

const String kLoginRsaPrivPem = '''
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

SecurityContext _buildServerContext({
  required String certPem,
  required String keyPem,
}) {
  return SecurityContext()
    ..useCertificateChainBytes(utf8.encode(certPem))
    ..usePrivateKeyBytes(utf8.encode(keyPem));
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

class _SimulatedRotationCrash implements Exception {
  const _SimulatedRotationCrash(this.checkpoint);
  final PinRotationStepCheckpoint checkpoint;
}

void main() {
  group('G-M1-04 (1) 全链路禁明文 http:// 与零重定向降级门禁', () {
    test('所有 http:// 地址（公网、局域网 RFC1918、Tailscale、回环、.local）100% 发首字节前抛 blockedPlaintextHttp', () async {
      const HttpsOnlyEndpointGuard guard = HttpsOnlyEndpointGuard();
      final InMemorySecureVault vault = InMemorySecureVault();
      final TrustedCertFingerprintStore pinStore =
          TrustedCertFingerprintStore(secureVault: vault);
      final TofuTlsHttpClientFactory tlsFactory =
          TofuTlsHttpClientFactory(pinStore: pinStore);
      final ActiveSessionVault sessionVault =
          ActiveSessionVault(secureVault: vault);
      final TrustedServerClockTracker clockTracker =
          TrustedServerClockTracker();
      final ServerRevocationOutboxStore outbox = ServerRevocationOutboxStore(
        secureVault: vault,
        tlsClientFactory: tlsFactory,
        clockTracker: clockTracker,
      );
      final FortuneApiClient apiClient = FortuneApiClient(
        origin: ServerOriginKey.fromHostPort(host: '127.0.0.1', port: 8443),
        tlsClientFactory: tlsFactory,
        activeSessionVault: sessionVault,
        outboxStore: outbox,
        clockTracker: clockTracker,
      );
      addTearDown(() async {
        apiClient.close(force: true);
        await sessionVault.dispose();
      });

      const List<String> forbiddenHttpUrls = <String>[
        'http://example.com/getApiVersion',
        'http://192.168.1.10:8080/login',
        'http://100.64.0.1/getConfig',
        'http://127.0.0.1:8080/getApiVersion',
        'http://[::1]:8080/getConfig',
        'http://nas.local/getIcp',
      ];

      for (final String url in forbiddenHttpUrls) {
        expect(
          () => guard.parseAndValidateUrl(url),
          throwsA(
            isA<EndpointSecurityException>().having(
              (EndpointSecurityException e) => e.reason,
              'reason',
              EndpointBlockReason.blockedPlaintextHttp,
            ),
          ),
          reason: '静态守卫必须拦截 $url',
        );
        await expectLater(
          apiClient.getJson(url),
          throwsA(
            isA<EndpointSecurityException>().having(
              (EndpointSecurityException e) => e.reason,
              'reason',
              EndpointBlockReason.blockedPlaintextHttp,
            ),
          ),
          reason: 'FortuneApiClient 发首字节前必须拦截 $url',
        );
      }
    });

    test('受钉扎 HTTPS 服务端返回 302 -> http:// 回环陷阱 或 307 -> https://169.254.169.254 时零自动跟随跳转（陷阱收到 0 请求）', () async {
      int trapHits = 0;
      final HttpServer httpTrap = await HttpServer.bind(
        InternetAddress.loopbackIPv4,
        0,
      );
      httpTrap.listen((HttpRequest req) {
        trapHits++;
        req.response
          ..statusCode = 200
          ..write('leaked')
          ..close();
      });
      addTearDown(() => httpTrap.close(force: true));

      final HttpServer httpsServer = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        0,
        _buildServerContext(certPem: kCertAPem, keyPem: kCertAKeyPem),
      );
      httpsServer.listen((HttpRequest req) async {
        if (req.uri.path == '/getApiVersion') {
          req.response
            ..statusCode = 302
            ..headers.set(
              HttpHeaders.locationHeader,
              'http://127.0.0.1:${httpTrap.port}/leak',
            );
          await req.response.close();
          return;
        }
        req.response
          ..statusCode = 307
          ..headers.set(
            HttpHeaders.locationHeader,
            'https://169.254.169.254/latest/meta-data/',
          );
        await req.response.close();
      });
      addTearDown(() => httpsServer.close(force: true));

      final InMemorySecureVault vault = InMemorySecureVault();
      final TrustedCertFingerprintStore pinStore =
          TrustedCertFingerprintStore(secureVault: vault);
      final ServerOriginKey origin = ServerOriginKey.fromHostPort(
        host: '127.0.0.1',
        port: httpsServer.port,
      );
      await pinStore.savePinAndVerifyReadback(
        origin: origin,
        sha256Fingerprint: kCertASha256,
      );

      final TofuTlsHttpClientFactory tlsFactory =
          TofuTlsHttpClientFactory(pinStore: pinStore);
      final ActiveSessionVault sessionVault =
          ActiveSessionVault(secureVault: vault);
      final TrustedServerClockTracker clockTracker =
          TrustedServerClockTracker();
      final FortuneApiClient apiClient = FortuneApiClient(
        origin: origin,
        tlsClientFactory: tlsFactory,
        activeSessionVault: sessionVault,
        outboxStore: ServerRevocationOutboxStore(
          secureVault: vault,
          tlsClientFactory: tlsFactory,
          clockTracker: clockTracker,
        ),
        clockTracker: clockTracker,
      );
      addTearDown(() async {
        apiClient.close(force: true);
        await sessionVault.dispose();
      });

      await expectLater(
        apiClient.getJson('/getApiVersion'),
        throwsA(
          isA<RedirectBlockedException>().having(
            (RedirectBlockedException e) => e.statusCode,
            'statusCode',
            302,
          ),
        ),
      );
      await expectLater(
        apiClient.getJson('/getConfig'),
        throwsA(
          isA<RedirectBlockedException>().having(
            (RedirectBlockedException e) => e.statusCode,
            'statusCode',
            307,
          ),
        ),
      );
      expect(trapHits, equals(0));
    });
  });

  group('G-M1-04 (2) 全协议元数据与链路本地 SSRF + 反 DNS 重绑定单次解析直连门禁', () {
    test('169.254/16、::ffff:169.254/112、fe80::/10（含 Zone ID）、fd00:ec2::/64 及八进制/十六进制/单整数变形 IPv4 100% 抛 blockedMetadataSsrf', () {
      const HttpsOnlyEndpointGuard guard = HttpsOnlyEndpointGuard();
      const List<String> metadataSsrfUrls = <String>[
        'https://169.254.169.254/',
        'https://[::ffff:169.254.169.254]/',
        'https://[0:0:0:0:0:ffff:a9fe:a9fe]/',
        'https://[64:ff9b::169.254.169.254]/',
        'https://[fe80::1%25eth0]/',
        'https://[fe80::1%eth0]/',
        'https://[fd00:ec2::254]/',
        'https://0251.0376.0251.0376/',
        'https://0xa9fea9fe/',
        'https://0xa9.0xfe.0xa9.0xfe/',
        'https://2852039166/',
        'https://169.254.43518/',
      ];

      for (final String url in metadataSsrfUrls) {
        expect(
          () => guard.parseAndValidateUrl(url),
          throwsA(
            isA<EndpointSecurityException>().having(
              (EndpointSecurityException e) => e.reason,
              'reason',
              EndpointBlockReason.blockedMetadataSsrf,
            ),
          ),
          reason: '必须将 $url 精确阻断为 blockedMetadataSsrf',
        );
      }

      // userInfo 钓鱼伪装拦截为 blockedMalformedEndpoint，加密回环 https://127.0.0.1 与 https://[::1] 合法通过
      expect(
        () => guard.parseAndValidateUrl('https://admin:secret@example.com/'),
        throwsA(
          isA<EndpointSecurityException>().having(
            (EndpointSecurityException e) => e.reason,
            'reason',
            EndpointBlockReason.blockedMalformedEndpoint,
          ),
        ),
      );
      expect(
        guard.parseAndValidateUrl('https://127.0.0.1:8443/getApiVersion').port,
        equals(8443),
      );
      expect(
        guard.parseAndValidateUrl('https://[::1]:8443/getConfig').port,
        equals(8443),
      );
    });

    test('混合多记录 DNS 污染前置整体熔断，且单次连接仅触发 1 次 DNS 解析直接拨号已校验 IP（消除二次 DNS 重绑定 TOCTOU）', () async {
      final HttpServer httpsServer = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        0,
        _buildServerContext(certPem: kCertAPem, keyPem: kCertAKeyPem),
      );
      httpsServer.listen((HttpRequest req) async {
        req.response
          ..statusCode = 200
          ..headers.contentType = ContentType.json
          ..write('{"code":0,"msg":"ok","data":"1.8.2"}');
        await req.response.close();
      });
      addTearDown(() => httpsServer.close(force: true));

      final InMemorySecureVault vault = InMemorySecureVault();
      final TrustedCertFingerprintStore pinStore =
          TrustedCertFingerprintStore(secureVault: vault);

      // 1. 混合多记录 [93.184.216.34, ::ffff:169.254.169.254] 在 Socket.connect 前 100% 整体抛 blockedMetadataSsrf
      final TofuTlsHttpClientFactory poisonedFactory = TofuTlsHttpClientFactory(
        pinStore: pinStore,
        dnsLookup: (String host) async => <InternetAddress>[
          InternetAddress('93.184.216.34'),
          InternetAddress('::ffff:169.254.169.254'),
        ],
      );
      await expectLater(
        poisonedFactory.probeStage0Certificate(
          Uri.parse('https://evil.rebind.test:${httpsServer.port}'),
        ),
        throwsA(
          isA<EndpointSecurityException>().having(
            (EndpointSecurityException e) => e.reason,
            'reason',
            EndpointBlockReason.blockedMetadataSsrf,
          ),
        ),
      );

      // 2. 验证单次建连仅调用 1 次 DnsLookupFn（若存在二次 DNS 解析，第二次将返回污染 IP 导致失败）
      int dnsLookupCalls = 0;
      final ServerOriginKey domainOrigin = ServerOriginKey.fromHostPort(
        host: 'localhost',
        port: httpsServer.port,
      );
      await pinStore.savePinAndVerifyReadback(
        origin: domainOrigin,
        sha256Fingerprint: kCertASha256,
      );

      final TofuTlsHttpClientFactory antiRebindFactory =
          TofuTlsHttpClientFactory(
        pinStore: pinStore,
        dnsLookup: (String host) async {
          dnsLookupCalls++;
          if (dnsLookupCalls == 1) {
            return <InternetAddress>[InternetAddress.loopbackIPv4];
          }
          return <InternetAddress>[InternetAddress('::ffff:169.254.169.254')];
        },
      );
      final ActiveSessionVault sessionVault =
          ActiveSessionVault(secureVault: vault);
      final TrustedServerClockTracker clockTracker =
          TrustedServerClockTracker();
      final FortuneApiClient client = FortuneApiClient(
        origin: domainOrigin,
        tlsClientFactory: antiRebindFactory,
        activeSessionVault: sessionVault,
        outboxStore: ServerRevocationOutboxStore(
          secureVault: vault,
          tlsClientFactory: antiRebindFactory,
          clockTracker: clockTracker,
        ),
        clockTracker: clockTracker,
      );
      addTearDown(() async {
        client.close(force: true);
        await sessionVault.dispose();
      });

      final FortuneApiResponse<Object?> resp =
          await client.getJson('/getApiVersion');
      expect(resp.data, equals('1.8.2'));
      expect(dnsLookupCalls, equals(1));
    });
  });

  group('G-M1-04 (3) Stage 0 零业务字节证明、8 位短码硬拒绝、Stage 1 四探针与证书突变 MITM 零泄露门禁', () {
    test('真实 SecureServerSocket 抓包验证：Stage 0 应用层字节数严格为 0、8 位短码 100% 拒绝、Stage 1 四探针无 Token 调通、切 Cert B 握手期熔断且 0 字节泄露', () async {
      // 1. 启动原始 SecureServerSocket 精确计量客户端在 Stage 0 发出的解密后应用层字节数
      int stage0AppLayerBytes = 0;
      final SecureServerSocket rawTlsServerA = await SecureServerSocket.bind(
        InternetAddress.loopbackIPv4,
        0,
        _buildServerContext(certPem: kCertAPem, keyPem: kCertAKeyPem),
      );
      final int stage0Port = rawTlsServerA.port;
      final StreamSubscription<SecureSocket> stage0Sub = rawTlsServerA.listen(
        (SecureSocket clientSocket) {
          clientSocket.listen(
            (Uint8List data) {
              stage0AppLayerBytes += data.length;
            },
            onDone: () => clientSocket.destroy(),
            onError: (Object _) => clientSocket.destroy(),
          );
        },
        onError: (Object _) {},
      );

      final InMemorySecureVault vault = InMemorySecureVault();
      final TrustedCertFingerprintStore pinStore =
          TrustedCertFingerprintStore(secureVault: vault);
      final TofuTlsHttpClientFactory tlsFactory =
          TofuTlsHttpClientFactory(pinStore: pinStore);

      final Stage0TlsProbeResult stage0 =
          await tlsFactory.probeStage0Certificate(
        Uri.parse('https://127.0.0.1:$stage0Port'),
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));
      await stage0Sub.cancel();
      await rawTlsServerA.close();

      expect(stage0.sha256Fingerprint, equals(kCertASha256));
      expect(stage0.readOnlyOob8Suffix, equals('0B0E24FE'));
      expect(
        stage0AppLayerBytes,
        equals(0),
        reason: 'Stage 0 纯 TLS 握手取证严禁发送哪怕 1 字节的 HTTP 请求数据',
      );

      // 2. 验证 TlsPinOutOfBandParser 兼容配对二维码与冒号分隔 64-hex，同时 100% 硬拒绝 8 位短码
      const TlsPinOutOfBandParser parser = TlsPinOutOfBandParser();
      expect(
        () => parser.parse('0B0E24FE'),
        throwsA(isA<InvalidTlsPinFormatException>()),
      );
      expect(
        () => parser.parse('fortuneboot-pin://pair?fp=0b0e24fe&port=8443'),
        throwsA(isA<InvalidTlsPinFormatException>()),
      );

      final String colonFormatted64 = <String>[
        for (int i = 0; i < kCertASha256.length; i += 2)
          kCertASha256.substring(i, i + 2).toUpperCase(),
      ].join(':');
      expect(
        parser.parse(colonFormatted64).sha256Fingerprint,
        equals(kCertASha256),
      );

      // 3. 启动真实 HttpServer.bindSecure(Cert A)，验证未钉扎前访问立即抛 UntrustedSelfSignedCertException，
      //    扫码钉扎后 Stage 1 四个匿名引导探针全部无 Authorization 调通
      final List<String> stage1Paths = <String>[];
      final List<String?> stage1AuthHeaders = <String?>[];
      final HttpServer httpServerA = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        0,
        _buildServerContext(certPem: kCertAPem, keyPem: kCertAKeyPem),
      );
      final int livePort = httpServerA.port;
      httpServerA.listen((HttpRequest req) async {
        stage1Paths.add(req.uri.path);
        stage1AuthHeaders.add(req.headers.value(HttpHeaders.authorizationHeader));
        req.response
          ..statusCode = 200
          ..headers.contentType = ContentType.json;
        switch (req.uri.path) {
          case '/getApiVersion':
            req.response.write('{"code":0,"data":"1.8.2"}');
          case '/getConfig':
            req.response.write(
              '{"code":0,"data":{"isCaptchaOn":false,"registerEnabled":true,'
              '"passwordRsaTransportSupported":true,"serverTimezone":"Asia/Shanghai"}}',
            );
          case '/getIcp':
            req.response.write('{"code":0,"data":"沪ICP备20260001号"}');
          case '/getRsaPublicKey':
            req.response.write('{"code":0,"data":"$kLoginRsaBareBase64Pub"}');
          default:
            req.response.write('{"code":0,"data":"ok"}');
        }
        await req.response.close();
      });

      final ServerOriginKey liveOrigin = ServerOriginKey.fromHostPort(
        host: '127.0.0.1',
        port: livePort,
      );
      await expectLater(
        tlsFactory.runStage1BootstrapProbes(origin: liveOrigin),
        throwsA(isA<UntrustedSelfSignedCertException>()),
      );

      final Stage0TlsProbeResult liveStage0 =
          await tlsFactory.probeStage0Certificate(liveOrigin.baseUri);
      await tlsFactory.verifyOutOfBandAndCommitInitialPin(
        stage0Probe: liveStage0,
        userOutOfBandInput:
            'fortuneboot-pin://pair?fp=$kCertASha256&port=$livePort',
      );

      final Stage1BootstrapConfigSnapshot bootstrap =
          await tlsFactory.runStage1BootstrapProbes(origin: liveOrigin);
      expect(bootstrap.apiVersion, equals('1.8.2'));
      expect(bootstrap.passwordRsaTransportSupported, isTrue);
      expect(bootstrap.rsaPublicKeyBase64, equals(kLoginRsaBareBase64Pub));
      expect(
        stage1Paths,
        equals(<String>[
          '/getApiVersion',
          '/getConfig',
          '/getIcp',
          '/getRsaPublicKey',
        ]),
      );
      expect(stage1AuthHeaders.every((String? h) => h == null), isTrue);

      await httpServerA.close(force: true);

      // 4. 证书突变 MITM 零字节泄露测试：在同一端口或新钉扎源挂载未授权 Cert B，携带活跃 Bearer Token 发起请求
      int mitmAppLayerBytes = 0;
      int mitmServerHandshakeAborts = 0;
      final SecureServerSocket mitmServerB = await SecureServerSocket.bind(
        InternetAddress.loopbackIPv4,
        0,
        _buildServerContext(certPem: kCertBPem, keyPem: kCertBKeyPem),
      );
      final StreamSubscription<SecureSocket> mitmSub = mitmServerB.listen(
        (SecureSocket sock) {
          sock.listen(
            (Uint8List chunk) {
              mitmAppLayerBytes += chunk.length;
            },
            onDone: () => sock.destroy(),
            onError: (Object _) => sock.destroy(),
          );
        },
        onError: (Object error) {
          if (error is HandshakeException) {
            mitmServerHandshakeAborts += 1;
          }
        },
      );
      addTearDown(() async {
        await mitmSub.cancel();
        await mitmServerB.close();
      });

      final ServerOriginKey mitmTargetOrigin = ServerOriginKey.fromHostPort(
        host: '127.0.0.1',
        port: mitmServerB.port,
      );
      // 模拟该节点原本已钉扎 Cert A，但实际网络对端已突变为 Cert B
      await pinStore.savePinAndVerifyReadback(
        origin: mitmTargetOrigin,
        sha256Fingerprint: kCertASha256,
      );

      final ActiveSessionVault sessionVault =
          ActiveSessionVault(secureVault: vault);
      await sessionVault.establishSession(
        serverId: mitmTargetOrigin.originId,
        serverBaseUrl: mitmTargetOrigin.baseUri.toString(),
        userId: 101,
        jwtToken: _buildTestJwt(
          userId: 101,
          expEpochSeconds: 1900000000,
          tag: 'top_secret',
        ),
      );
      final TrustedServerClockTracker clockTracker =
          TrustedServerClockTracker();
      final FortuneApiClient protectedClient = FortuneApiClient(
        origin: mitmTargetOrigin,
        tlsClientFactory: tlsFactory,
        activeSessionVault: sessionVault,
        outboxStore: ServerRevocationOutboxStore(
          secureVault: vault,
          tlsClientFactory: tlsFactory,
          clockTracker: clockTracker,
        ),
        clockTracker: clockTracker,
      );
      addTearDown(() async {
        protectedClient.close(force: true);
        await sessionVault.dispose();
      });

      await expectLater(
        protectedClient.getJson('/fortune/group/getEnableList'),
        throwsA(
          isA<TlsPinMismatchException>().having(
            (TlsPinMismatchException e) => e.securityCode,
            'securityCode',
            'tls_mitm',
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(
        mitmServerHandshakeAborts,
        equals(1),
        reason: '客户端必须在 TLS 握手期直接中断未授权 Cert B 连接',
      );
      expect(
        mitmAppLayerBytes,
        equals(0),
        reason: '证书突变 MITM 必须在握手期直接熔断，应用层 HTTP 与 Bearer Token 字节泄露必须为 0',
      );
    });
  });

  group('G-M1-04 (4) 单飞 4 步崩溃安全证书轮换与 SIGKILL 故障注入零撕裂门禁', () {
    test('Step 1 崩溃、Step 2 崩溃与 Step 2 回读失败硬阻断：任何切点下 0 撕裂态，冷启动重入一致收敛并在 Cert B 真实收到 POST /logout', () async {
      final List<String?> receivedLogoutAuthHeaders = <String?>[];
      final HttpServer serverB = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        0,
        _buildServerContext(certPem: kCertBPem, keyPem: kCertBKeyPem),
      );
      serverB.listen((HttpRequest req) async {
        if (req.method == 'POST' && req.uri.path == '/logout') {
          receivedLogoutAuthHeaders.add(
            req.headers.value(HttpHeaders.authorizationHeader),
          );
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write('{"code":0,"msg":"logout_ok"}');
          await req.response.close();
          return;
        }
        req.response
          ..statusCode = 404
          ..close();
      });
      addTearDown(() => serverB.close(force: true));

      final ServerOriginKey origin = ServerOriginKey.fromHostPort(
        host: '127.0.0.1',
        port: serverB.port,
      );
      final String oldJwt = _buildTestJwt(
        userId: 88,
        expEpochSeconds: 1900000000,
        tag: 'old_session',
      );

      // ── 切点 C：Step 2 驱逐回读校验失败时，100% 硬阻断进入 Step 3（新指纹绝不落盘！） ──
      {
        final InMemorySecureVault vault = InMemorySecureVault();
        final TrustedCertFingerprintStore pinStore =
            TrustedCertFingerprintStore(secureVault: vault);
        await pinStore.savePinAndVerifyReadback(
          origin: origin,
          sha256Fingerprint: kCertASha256,
        );
        final ActiveSessionVault sessionVault = ActiveSessionVault(
          secureVault: vault,
          simulateEvictionReadbackCorruptionForTest: true,
        );
        await sessionVault.establishSession(
          serverId: origin.originId,
          serverBaseUrl: origin.baseUri.toString(),
          userId: 88,
          jwtToken: oldJwt,
        );
        final TofuTlsHttpClientFactory tlsFactory =
            TofuTlsHttpClientFactory(pinStore: pinStore);
        final ServerRevocationOutboxStore outbox = ServerRevocationOutboxStore(
          secureVault: vault,
          tlsClientFactory: tlsFactory,
          clockTracker: TrustedServerClockTracker(),
        );
        final CertPinRotationCoordinator coordinator =
            CertPinRotationCoordinator(
          secureVault: vault,
          activeSessionVault: sessionVault,
          pinStore: pinStore,
          outboxStore: outbox,
        );

        await expectLater(
          coordinator.rotateCertificatePin(
            origin: origin,
            newPinOutOfBandInput: kCertBSha256,
          ),
          throwsStateError,
        );
        expect(
          (await pinStore.readPin(origin))?.sha256Fingerprint,
          equals(kCertASha256),
          reason: 'Step 2 回读失败时严禁将新证书指纹 Cert B 写入金库',
        );
        await sessionVault.dispose();
      }

      // ── 切点 A 与切点 B：分别在 Step 1 后、Step 2 后模拟 SIGKILL 强杀，验证 0 撕裂态且冷启动自愈完成重放 ──
      for (final PinRotationStepCheckpoint crashPoint
          in <PinRotationStepCheckpoint>[
        PinRotationStepCheckpoint.afterStep1OutboxAndEvictingTxnSaved,
        PinRotationStepCheckpoint.afterStep2VaultEvictedBeforeTxnAdvance,
        PinRotationStepCheckpoint.afterStep2ActiveSessionEvicted,
        PinRotationStepCheckpoint.afterStep3CommittedBeforeTxnCleared,
      ]) {
        receivedLogoutAuthHeaders.clear();
        final InMemorySecureVault vault = InMemorySecureVault();
        final TrustedCertFingerprintStore pinStore =
            TrustedCertFingerprintStore(secureVault: vault);
        await pinStore.savePinAndVerifyReadback(
          origin: origin,
          sha256Fingerprint: kCertASha256,
        );

        final ActiveSessionVault sessionVault1 =
            ActiveSessionVault(secureVault: vault);
        final ActiveSessionRecord initialSession =
            await sessionVault1.establishSession(
          serverId: origin.originId,
          serverBaseUrl: origin.baseUri.toString(),
          userId: 88,
          jwtToken: oldJwt,
        );

        final TofuTlsHttpClientFactory tlsFactory =
            TofuTlsHttpClientFactory(pinStore: pinStore);
        final ServerRevocationOutboxStore outbox = ServerRevocationOutboxStore(
          secureVault: vault,
          tlsClientFactory: tlsFactory,
          clockTracker: TrustedServerClockTracker(),
        );
        final CertPinRotationCoordinator crashingCoordinator =
            CertPinRotationCoordinator(
          secureVault: vault,
          activeSessionVault: sessionVault1,
          pinStore: pinStore,
          outboxStore: outbox,
          onCheckpointForTest: (PinRotationStepCheckpoint cp) {
            if (cp == crashPoint) {
              throw _SimulatedRotationCrash(cp);
            }
          },
        );

        await expectLater(
          crashingCoordinator.rotateCertificatePin(
            origin: origin,
            newPinOutOfBandInput: kCertBSha256,
          ),
          throwsA(isA<_SimulatedRotationCrash>()),
        );

        // 核心不变量断言：绝对不能出现 {Cert B 已生效 && oldJwt 仍为活跃会话} 的撕裂窗口！
        final String? midCrashPin =
            (await pinStore.readPin(origin))?.sha256Fingerprint;
        final ActiveSessionRecord midCrashSession =
            await sessionVault1.loadFromVault();
        final bool tornState =
            midCrashPin == kCertBSha256 && midCrashSession.hasActiveJwt;
        expect(tornState, isFalse, reason: '崩溃切点 $crashPoint 绝不可出现跨存储撕裂态');
        await sessionVault1.dispose();

        // 模拟冷启动创建新实例执行 recoverPendingRotationIfNeeded()
        final ActiveSessionVault sessionVault2 =
            ActiveSessionVault(secureVault: vault);
        await sessionVault2.loadFromVault();
        int reauthNotified = 0;
        final CertPinRotationCoordinator restartedCoordinator =
            CertPinRotationCoordinator(
          secureVault: vault,
          activeSessionVault: sessionVault2,
          pinStore: pinStore,
          outboxStore: outbox,
          onReauthenticationRequired: (String _) async {
            reauthNotified++;
          },
        );

        final bool recovered =
            await restartedCoordinator.recoverPendingRotationIfNeeded();
        expect(recovered, isTrue);
        expect(reauthNotified, equals(1));
        expect(
          (await pinStore.readPin(origin))?.sha256Fingerprint,
          equals(kCertBSha256),
        );
        expect(sessionVault2.currentRecord.jwtToken, isNull);
        expect(
          sessionVault2.currentRecord.sessionEpoch,
          greaterThan(initialSession.sessionEpoch),
        );
        expect(
          receivedLogoutAuthHeaders,
          equals(<String?>['Bearer $oldJwt']),
        );
        expect(await outbox.loadAllRecords(), isEmpty);
        await sessionVault2.dispose();
      }
    });
  });

  group('G-M1-04 (5) ServerRevocationOutboxStore 严苛终态销毁与反时钟欺骗门禁', () {
    test('106 / 108 / WAF 403 HTML / 断网 / 未锚定调快本地时钟 +365 天 100% 保留不删；仅 HTTP200+code=0、JSON 107 或受认证 Date+单调时钟超 exp+300s 物理销毁', () async {
      int responseStatus = 200;
      String responseBody = '{"code":106,"msg":"gateway_no_auth"}';
      String? responseDateHeader;

      final HttpServer serverB = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        0,
        _buildServerContext(certPem: kCertBPem, keyPem: kCertBKeyPem),
      );
      serverB.listen((HttpRequest req) async {
        req.response.statusCode = responseStatus;
        final String? dateHeader = responseDateHeader;
        if (dateHeader != null) {
          req.response.headers.set('Date', dateHeader);
        }
        req.response.write(responseBody);
        await req.response.close();
      });
      addTearDown(() => serverB.close(force: true));

      final InMemorySecureVault vault = InMemorySecureVault();
      final TrustedCertFingerprintStore pinStore =
          TrustedCertFingerprintStore(secureVault: vault);
      final ServerOriginKey origin = ServerOriginKey.fromHostPort(
        host: '127.0.0.1',
        port: serverB.port,
      );
      await pinStore.savePinAndVerifyReadback(
        origin: origin,
        sha256Fingerprint: kCertBSha256,
      );

      int fakeMonotonicMs = 0;
      final TrustedServerClockTracker clockTracker = TrustedServerClockTracker(
        bootId: 'boot_test_1',
        monotonicMillisProvider: () => fakeMonotonicMs,
      );
      final TofuTlsHttpClientFactory tlsFactory =
          TofuTlsHttpClientFactory(pinStore: pinStore);
      final ServerRevocationOutboxStore outbox = ServerRevocationOutboxStore(
        secureVault: vault,
        tlsClientFactory: tlsFactory,
        clockTracker: clockTracker,
      );

      // 基准服务端时刻 T0 = 2026-12-24T10:00:00Z (1798106400)，旧票 exp = T0 + 600s
      final DateTime serverBaseUtc = DateTime.utc(2026, 12, 24, 10);
      final int t0Sec = serverBaseUtc.millisecondsSinceEpoch ~/ 1000;
      final int tokenExpSec = t0Sec + 600;
      final String token1 = _buildTestJwt(
        userId: 1,
        expEpochSeconds: tokenExpSec,
        tag: 'tok1',
      );

      // 幂等去重入队验证：同一 token 重复预写两次仍只有 1 条记录
      await outbox.enqueueDeduplicatedAndVerifyReadback(
        serverOriginKey: origin.originId,
        logoutUrl: origin.logoutUrl,
        oldJwt: token1,
        jwtExpEpochSeconds: tokenExpSec,
        userId: 1,
        enqueuedAtEpochSeconds: t0Sec,
      );
      await outbox.enqueueDeduplicatedAndVerifyReadback(
        serverOriginKey: origin.originId,
        logoutUrl: origin.logoutUrl,
        oldJwt: token1,
        jwtExpEpochSeconds: tokenExpSec,
        userId: 1,
        enqueuedAtEpochSeconds: t0Sec,
      );
      expect(await outbox.loadAllRecords(), hasLength(1));

      // 反例 ①：JSON code == 106 -> 保留不删
      responseStatus = 200;
      responseBody = '{"code":106,"msg":"no_authorization"}';
      expect((await outbox.flushOutbox()).remainingCount, equals(1));

      // 反例 ②：JSON code == 108 -> 保留不删
      responseStatus = 200;
      responseBody = '{"code":108,"msg":"redis_busy"}';
      expect((await outbox.flushOutbox()).remainingCount, equals(1));

      // 反例 ③：WAF / Nginx HTML 403 -> 保留不删
      responseStatus = 403;
      responseBody = '<html><head><title>403 Forbidden</title></head></html>';
      expect((await outbox.flushOutbox()).remainingCount, equals(1));

      // 反例 ④：网络连接断开（指向未监听端口的隔离记录）-> 保留不删
      final ServerSocket tempPortProbe =
          await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final int closedPort = tempPortProbe.port;
      await tempPortProbe.close();
      final ServerOriginKey deadOrigin = ServerOriginKey.fromHostPort(
        host: '127.0.0.1',
        port: closedPort,
      );
      final String deadNetToken = _buildTestJwt(
        userId: 2,
        expEpochSeconds: tokenExpSec,
        tag: 'dead_net',
      );
      await outbox.enqueueDeduplicatedAndVerifyReadback(
        serverOriginKey: deadOrigin.originId,
        logoutUrl: deadOrigin.logoutUrl,
        oldJwt: deadNetToken,
        jwtExpEpochSeconds: tokenExpSec,
        userId: 2,
      );
      expect(
        (await outbox.flushOutbox(filterServerOriginKey: deadOrigin.originId))
            .remainingCount,
        equals(2),
      );

      // 反例 ⑤：未锚定服务端 Date 时，即便攻击者将本地墙钟调快 +365 天（enqueuedAt 传入 +365d），绝不误删！
      expect(clockTracker.isAnchored, isFalse);
      expect(
        (await outbox.flushOutbox(filterServerOriginKey: origin.originId))
            .remainingCount,
        equals(2),
      );

      // 终态 ①：HTTP 200 + JSON {"code": 0} -> 物理销毁 token1，且自动采集服务端 Date 头完成授时锚定！
      responseStatus = 200;
      responseBody = '{"code":0,"msg":"success"}';
      responseDateHeader = HttpDate.format(serverBaseUtc);
      final OutboxFlushSummary okFlush =
          await outbox.flushOutbox(filterServerOriginKey: origin.originId);
      expect(
        okFlush.outcomesByDedupKey[
            ServerRevocationOutboxStore.computeTokenSha256(token1)],
        equals(RevocationReplayOutcome.revokedCode0),
      );
      expect(okFlush.remainingCount, equals(1)); // 仅剩 deadNetToken
      expect(clockTracker.isAnchored, isTrue);

      // 终态 ②：JSON {"code": 107} (INVALID_TOKEN) -> 物理销毁 token2
      final String token2 = _buildTestJwt(
        userId: 3,
        expEpochSeconds: tokenExpSec,
        tag: 'tok2_107',
      );
      await outbox.enqueueDeduplicatedAndVerifyReadback(
        serverOriginKey: origin.originId,
        logoutUrl: origin.logoutUrl,
        oldJwt: token2,
        jwtExpEpochSeconds: tokenExpSec,
        userId: 3,
      );
      responseStatus = 200;
      responseBody = '{"code":107,"msg":"invalid_token"}';
      final OutboxFlushSummary flush107 =
          await outbox.flushOutbox(filterServerOriginKey: origin.originId);
      expect(
        flush107.outcomesByDedupKey[
            ServerRevocationOutboxStore.computeTokenSha256(token2)],
        equals(RevocationReplayOutcome.alreadyInvalidCode107),
      );
      expect(flush107.remainingCount, equals(1)); // 仅剩 deadNetToken

      // 终态 ③：单调时钟仅推进 +800s（T0+800 <= T0+600+300）时 deadNetToken 仍保留；
      //         推进至 +905s（T0+905 > exp+300）后，经可信服务端时钟安全裁剪清零！
      fakeMonotonicMs = 800 * 1000;
      expect((await outbox.flushOutbox()).remainingCount, equals(1));

      fakeMonotonicMs = 905 * 1000;
      final OutboxFlushSummary expiredFlush = await outbox.flushOutbox();
      expect(
        expiredFlush.outcomesByDedupKey[
            ServerRevocationOutboxStore.computeTokenSha256(deadNetToken)],
        equals(RevocationReplayOutcome.expiredByTrustedServerClock),
      );
      expect(expiredFlush.remainingCount, equals(0));
    });
  });

  group('G-M1-04 (6) RSA PKCS#1 v1.5 密码加密、单飞滑动续期防幽灵复活与 M0-S7 幂等 Header 门禁', () {
    test('RSA PKCS#1 v1.5 私钥 100% 无损解密还原，且 /login 强加密与 /register 按 M0-S2 passwordRsaTransportSupported 精准自适应', () {
      const RsaPasswordEncryptor encryptor = RsaPasswordEncryptor();
      const String plainPwd = 'P@ssw0rd!好记#2026';

      final PasswordTransportPayload loginPayload =
          encryptor.buildPasswordTransportPayload(
        operation: PasswordTransportOperation.login,
        plainPassword: plainPwd,
        rsaPublicKeyBase64: kLoginRsaBareBase64Pub,
        passwordRsaTransportSupported: false, // login 忽略该标志恒加密
      );
      expect(loginPayload.rsaEncrypted, isTrue);
      expect(loginPayload.passwordFieldValue, isNot(equals(plainPwd)));
      expect(
        encryptor.decryptPkcs1Base64ForVerification(
          privateKeyPem: kLoginRsaPrivPem,
          base64CipherText: loginPayload.passwordFieldValue,
        ),
        equals(plainPwd),
      );

      final PasswordTransportPayload registerModern =
          encryptor.buildPasswordTransportPayload(
        operation: PasswordTransportOperation.register,
        plainPassword: plainPwd,
        rsaPublicKeyBase64: kLoginRsaBareBase64Pub,
        passwordRsaTransportSupported: true,
      );
      expect(registerModern.rsaEncrypted, isTrue);
      expect(
        registerModern.toAdaptiveFlagFields(),
        equals(<String, Object?>{'rsaEncrypted': true}),
      );

      final PasswordTransportPayload registerLegacy =
          encryptor.buildPasswordTransportPayload(
        operation: PasswordTransportOperation.register,
        plainPassword: plainPwd,
        rsaPublicKeyBase64: kLoginRsaBareBase64Pub,
        passwordRsaTransportSupported: false,
      );
      expect(registerLegacy.rsaEncrypted, isFalse);
      expect(registerLegacy.passwordFieldValue, equals(plainPwd));
      expect(registerLegacy.toAdaptiveFlagFields(), isEmpty);
    });

    test('单飞滑动续期、飞行途中登出防幽灵复活、106/108 保活 vs 107 单飞失活、X-Client-Request-Id / X-Fortune-Bill-Lifecycle / 28016 冲突映射', () async {
      final Completer<void> slowFlightGate = Completer<void>();
      String? capturedIdempotencyHeader;
      final List<String?> anonCheckRepeatAuthHeaders = <String?>[];

      final String initialJwt = _buildTestJwt(
        userId: 77,
        expEpochSeconds: 1900000000,
        tag: 'init',
      );
      final String rotatedJwt = _buildTestJwt(
        userId: 77,
        expEpochSeconds: 1900003600,
        tag: 'rotated_ok',
      );
      final String ghostJwt = _buildTestJwt(
        userId: 77,
        expEpochSeconds: 1900007200,
        tag: 'ghost_late',
      );

      final HttpServer server = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        0,
        _buildServerContext(certPem: kCertAPem, keyPem: kCertAKeyPem),
      );
      server.listen((HttpRequest req) async {
        req.response.headers.contentType = ContentType.json;
        switch (req.uri.path) {
          case '/prod-api/alice/checkRepeat':
            anonCheckRepeatAuthHeaders.add(
              req.headers.value(HttpHeaders.authorizationHeader),
            );
            req.response
              ..statusCode = 200
              ..write('{"code":0,"data":false}');
          case '/prod-api/fortune/bill/list':
            req.response
              ..statusCode = 200
              ..headers.set('Authorization', 'Bearer $rotatedJwt')
              ..write('{"code":0,"data":[]}');
          case '/prod-api/fortune/bill/slow':
            await slowFlightGate.future;
            req.response
              ..statusCode = 200
              ..headers.set('Authorization', 'Bearer $ghostJwt')
              ..write('{"code":0,"data":"late"}');
          case '/prod-api/fortune/bill/add':
            capturedIdempotencyHeader =
                req.headers.value('X-Client-Request-Id');
            req.response
              ..statusCode = 200
              ..headers.set('X-Fortune-Bill-Lifecycle', 'RECYCLED')
              ..headers.set('X-Fortune-Idempotent-Replayed', 'true')
              ..write('{"code":0,"data":9001}');
          case '/prod-api/fortune/bill/conflict28016':
            req.response
              ..statusCode = 200
              ..write('{"code":28016,"msg":"payload_conflict"}');
          case '/prod-api/fortune/code106':
            req.response
              ..statusCode = 200
              ..write('{"code":106,"msg":"no_permission"}');
          case '/prod-api/fortune/code108':
            req.response
              ..statusCode = 200
              ..write('{"code":108,"msg":"token_cache_error"}');
          case '/prod-api/fortune/code107':
            req.response
              ..statusCode = 200
              ..write('{"code":107,"msg":"token_expired"}');
          default:
            req.response
              ..statusCode = 200
              ..write('{"code":0}');
        }
        await req.response.close();
      });
      addTearDown(() => server.close(force: true));

      final InMemorySecureVault vault = InMemorySecureVault();
      final TrustedCertFingerprintStore pinStore =
          TrustedCertFingerprintStore(secureVault: vault);
      final ServerOriginKey origin = ServerOriginKey.fromHostPort(
        host: '127.0.0.1',
        port: server.port,
        apiPrefix: '/prod-api',
      );
      await pinStore.savePinAndVerifyReadback(
        origin: origin,
        sha256Fingerprint: kCertASha256,
      );

      final ActiveSessionVault sessionVault =
          ActiveSessionVault(secureVault: vault);
      await sessionVault.establishSession(
        serverId: origin.originId,
        serverBaseUrl: origin.baseUri.toString(),
        apiPrefix: '/prod-api',
        userId: 77,
        jwtToken: initialJwt,
      );
      final int activeEpoch = sessionVault.currentRecord.sessionEpoch;

      final TofuTlsHttpClientFactory tlsFactory =
          TofuTlsHttpClientFactory(pinStore: pinStore);
      final TrustedServerClockTracker clockTracker =
          TrustedServerClockTracker();
      final AsyncMutex sharedMutex = AsyncMutex();
      final FortuneApiClient apiClient = FortuneApiClient(
        origin: origin,
        tlsClientFactory: tlsFactory,
        activeSessionVault: sessionVault,
        outboxStore: ServerRevocationOutboxStore(
          secureVault: vault,
          tlsClientFactory: tlsFactory,
          clockTracker: clockTracker,
        ),
        clockTracker: clockTracker,
        sessionWriteMutex: sharedMutex,
      );
      addTearDown(() async {
        apiClient.close(force: true);
        await sessionVault.dispose();
      });

      // 1. 第 9 条带参匿名路由 /{userName}/checkRepeat 强制剥离 Authorization 头
      await apiClient.postJson('/alice/checkRepeat');
      expect(anonCheckRepeatAuthHeaders, equals(<String?>[null]));

      // 2. 并发请求单飞滑动续期：jwtToken 原子更新为 rotatedJwt，且 sessionEpoch 保持不变
      await Future.wait(<Future<Object?>>[
        apiClient.getJson('/fortune/bill/list'),
        apiClient.getJson('/fortune/bill/list'),
      ]);
      expect(sessionVault.currentRecord.jwtToken, equals(rotatedJwt));
      expect(sessionVault.currentRecord.sessionEpoch, equals(activeEpoch));

      // 3. M0-S7 幂等请求头注入、X-Fortune-Bill-Lifecycle 解析与 28016 异载荷冲突异常
      final FortuneApiResponse<Object?> addResp = await apiClient.postJson(
        '/fortune/bill/add',
        body: const <String, Object?>{'amount': '88.00'},
        clientRequestId: '550e8400-e29b-41d4-a716-446655440000',
      );
      expect(
        capturedIdempotencyHeader,
        equals('550e8400-e29b-41d4-a716-446655440000'),
      );
      expect(addResp.data, equals(9001));
      expect(addResp.billLifecycle, equals(BillLifecycleHeader.recycled));
      expect(addResp.idempotentReplayed, isTrue);

      await expectLater(
        apiClient.postJson(
          '/fortune/bill/conflict28016',
          clientRequestId: '550e8400-e29b-41d4-a716-446655440000',
        ),
        throwsA(
          isA<IdempotencyPayloadConflictException>().having(
            (IdempotencyPayloadConflictException e) => e.bizCode,
            'bizCode',
            28016,
          ),
        ),
      );

      // 4. 业务码 106 与 108 透传异常但绝不清空 ActiveSessionVault
      await expectLater(
        apiClient.getJson('/fortune/code106'),
        throwsA(
          isA<FortuneBusinessException>().having(
            (FortuneBusinessException e) => e.bizCode,
            'bizCode',
            106,
          ),
        ),
      );
      await expectLater(
        apiClient.getJson('/fortune/code108'),
        throwsA(
          isA<FortuneBusinessException>().having(
            (FortuneBusinessException e) => e.bizCode,
            'bizCode',
            108,
          ),
        ),
      );
      expect(sessionVault.currentRecord.jwtToken, equals(rotatedJwt));

      // 5. 飞行途中登出/驱逐会话（sessionEpoch++）：迟到响应携带的 ghostJwt 100% 丢弃不复活！
      final Future<FortuneApiResponse<Object?>> inFlightFuture =
          apiClient.getJson('/fortune/bill/slow');
      await Future<void>.delayed(const Duration(milliseconds: 30));
      await sessionVault.evictActiveSessionAndBumpEpoch();
      final int postLogoutEpoch = sessionVault.currentRecord.sessionEpoch;
      expect(sessionVault.currentRecord.jwtToken, isNull);

      slowFlightGate.complete();
      await inFlightFuture;
      expect(
        sessionVault.currentRecord.jwtToken,
        isNull,
        reason: 'sessionEpoch 已变更后，迟到的响应头 Authorization 严禁复活已登出会话',
      );
      expect(sessionVault.currentRecord.sessionEpoch, equals(postLogoutEpoch));

      // 6. 重新登录后并发命中 code == 107：单飞精确驱逐一次（epoch 仅 +1，零重复驱逐风暴）
      await sessionVault.establishSession(
        serverId: origin.originId,
        serverBaseUrl: origin.baseUri.toString(),
        apiPrefix: '/prod-api',
        userId: 77,
        jwtToken: rotatedJwt,
      );
      final int reLoginEpoch = sessionVault.currentRecord.sessionEpoch;
      await Future.wait(<Future<void>>[
        expectLater(
          apiClient.getJson('/fortune/code107'),
          throwsA(isA<FortuneSessionExpiredException>()),
        ),
        expectLater(
          apiClient.getJson('/fortune/code107'),
          throwsA(isA<FortuneSessionExpiredException>()),
        ),
      ]);
      expect(sessionVault.currentRecord.jwtToken, isNull);
      expect(sessionVault.currentRecord.sessionEpoch, equals(reLoginEpoch + 1));
    });
  });
}

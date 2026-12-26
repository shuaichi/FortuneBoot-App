import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/modals/business_modal_dispatcher.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/auth_onboarding/auth_onboarding.dart';
import 'package:fortuneboot/features/dashboard/dashboard.dart';
import 'package:fortuneboot/features/groups_books/groups_books.dart';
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

String _buildJwtForUser(int userId, {int expEpochSec = 1999999999}) {
  final String header =
      base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'));
  final String payload = base64Url.encode(
    utf8.encode('{"userId":$userId,"sub":"user_$userId","exp":$expEpochSec}'),
  );
  return '$header.$payload.sig_$userId';
}

class _RecordedHttpRequest {
  const _RecordedHttpRequest({
    required this.method,
    required this.path,
    required this.queryParameters,
    required this.contentType,
    required this.rawBodyBytes,
  });

  final String method;
  final String path;
  final Map<String, String> queryParameters;
  final String contentType;
  final Uint8List rawBodyBytes;

  String get bodyUtf8 => utf8.decode(rawBodyBytes, allowMalformed: true);

  Map<String, Object?> get bodyJson {
    final Object? decoded = jsonDecode(bodyUtf8);
    if (decoded is Map) {
      return decoded.map(
        (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
      );
    }
    return const <String, Object?>{};
  }
}

class _PinnedTlsMockServer {
  _PinnedTlsMockServer._(this._server, this.origin);

  final HttpServer _server;
  final ServerOriginKey origin;
  final List<_RecordedHttpRequest> requests = <_RecordedHttpRequest>[];

  int avatarResponseCode = 0;
  int deleteAccountBizCode = 0;
  String deleteAccountBizMsg = '操作成功';
  String displayConfigValue = 'true';
  bool excludeTransferFromExpense = true;
  bool excludeLoanFromExpense = true;
  bool includeUnconfirmed = false;

  Map<String, Object?> profileUserJson = <String, Object?>{
    'userId': 202,
    'roleId': 2,
    'username': 'lin_user',
    'nickname': '林记账',
    'email': 'lin@fortuneboot.local',
    'phoneNumber': '13800138000',
    'sex': 1,
    'avatar': '/profile/avatar/initial.png',
    'loginIp': '10.8.0.12',
    'loginDate': '2026-12-25 14:20:00',
    'createTime': '2026-01-01 09:00:00',
  };
  String profileRoleName = '家庭理财师';

  static Future<_PinnedTlsMockServer> start() async {
    final HttpServer server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      _buildTlsServerContext(),
    );
    final ServerOriginKey origin = ServerOriginKey.fromHostPort(
      host: '127.0.0.1',
      port: server.port,
    );
    final _PinnedTlsMockServer mock = _PinnedTlsMockServer._(server, origin);
    server.listen(mock._handleRequest);
    return mock;
  }

  List<_RecordedHttpRequest> requestsMatching(String method, String path) =>
      requests
          .where(
            (_RecordedHttpRequest r) =>
                r.method.toUpperCase() == method.toUpperCase() &&
                r.path == path,
          )
          .toList(growable: false);

  Future<void> _handleRequest(HttpRequest req) async {
    final BytesBuilder bb = BytesBuilder(copy: false);
    await for (final List<int> chunk in req) {
      bb.add(chunk);
    }
    final Uint8List rawBytes = bb.takeBytes();
    final _RecordedHttpRequest recorded = _RecordedHttpRequest(
      method: req.method,
      path: req.uri.path,
      queryParameters: req.uri.queryParameters,
      contentType: req.headers.contentType?.toString() ?? '',
      rawBodyBytes: rawBytes,
    );
    requests.add(recorded);

    Map<String, Object?> payload;
    if (req.method == 'GET' && req.uri.path == '/getRsaPublicKey') {
      payload = <String, Object?>{
        'code': 0,
        'msg': 'ok',
        'data': _kRsaBareBase64Pub,
      };
    } else if (req.method == 'GET' && req.uri.path == '/system/user/profile') {
      payload = <String, Object?>{
        'code': 0,
        'msg': 'ok',
        'data': <String, Object?>{
          'user': profileUserJson,
          'roleName': profileRoleName,
        },
      };
    } else if (req.method == 'PUT' && req.uri.path == '/system/user/profile') {
      final Map<String, Object?> incoming = recorded.bodyJson;
      profileUserJson = <String, Object?>{
        ...profileUserJson,
        'nickname': incoming['nickname'],
        'phoneNumber': incoming['phoneNumber'],
        'email': incoming['email'],
        'sex': incoming['sex'],
      };
      payload = <String, Object?>{
        'code': 0,
        'msg': 'ok',
        'data': <String, Object?>{
          'user': profileUserJson,
          'roleName': profileRoleName,
        },
      };
    } else if (req.method == 'POST' &&
        req.uri.path == '/system/user/profile/avatar') {
      if (avatarResponseCode != 0) {
        payload = <String, Object?>{
          'code': avatarResponseCode,
          'msg': '请求过于频繁',
          'data': null,
        };
      } else {
        profileUserJson = <String, Object?>{
          ...profileUserJson,
          'avatar': '/profile/avatar/uploaded_v3.png',
        };
        payload = <String, Object?>{
          'code': 0,
          'msg': 'ok',
          'data': <String, Object?>{
            'imgUrl': '/profile/avatar/uploaded_v3.png',
          },
        };
      }
    } else if (req.method == 'PUT' &&
        req.uri.path == '/system/user/profile/password') {
      payload = <String, Object?>{'code': 0, 'msg': 'ok', 'data': null};
    } else if (req.method == 'DELETE' &&
        req.uri.path == '/system/user/profile') {
      payload = <String, Object?>{
        'code': deleteAccountBizCode,
        'msg': deleteAccountBizMsg,
        'data': null,
      };
    } else if (req.method == 'GET' && req.uri.path == '/fortune/group/getPage') {
      payload = <String, Object?>{
        'code': 0,
        'msg': 'ok',
        'data': <String, Object?>{
          'total': 3,
          'rows': <Map<String, Object?>>[
            <String, Object?>{
              'groupId': 10,
              'groupName': '个人独享组',
              'roleType': 1,
              'defaultCurrency': 'CNY',
              'enable': true,
            },
            <String, Object?>{
              'groupId': 20,
              'groupName': '家庭共享组',
              'roleType': 1,
              'defaultCurrency': 'CNY',
              'enable': true,
            },
            <String, Object?>{
              'groupId': 30,
              'groupName': '团队协作组',
              'roleType': 2,
              'defaultCurrency': 'CNY',
              'enable': true,
            },
          ],
        },
      };
    } else if (req.method == 'GET' &&
        req.uri.path == '/fortune/group/getEnableList') {
      payload = <String, Object?>{
        'code': 0,
        'msg': 'ok',
        'data': const <Object?>[],
      };
    } else if (req.method == 'GET' &&
        req.uri.path == '/fortune/group/10/getGroupUser') {
      payload = <String, Object?>{
        'code': 0,
        'msg': 'ok',
        'data': <Map<String, Object?>>[
          <String, Object?>{
            'groupUserId': 101,
            'userId': 202,
            'username': 'lin_user',
            'nickname': '林记账',
            'roleType': 1,
          },
        ],
      };
    } else if (req.method == 'GET' &&
        req.uri.path == '/fortune/group/20/getGroupUser') {
      payload = <String, Object?>{
        'code': 0,
        'msg': 'ok',
        'data': <Map<String, Object?>>[
          <String, Object?>{
            'groupUserId': 201,
            'userId': 202,
            'username': 'lin_user',
            'nickname': '林记账',
            'roleType': 1,
          },
          <String, Object?>{
            'groupUserId': 202,
            'userId': 305,
            'username': 'alice_family',
            'nickname': '爱丽丝',
            'roleType': 2,
          },
          <String, Object?>{
            'groupUserId': 203,
            'userId': 306,
            'username': 'bob_family',
            'nickname': '鲍勃',
            'roleType': 3,
          },
        ],
      };
    } else if (req.method == 'GET' &&
        req.uri.path == '/fortune/group/30/getGroupUser') {
      payload = <String, Object?>{
        'code': 0,
        'msg': 'ok',
        'data': <Map<String, Object?>>[
          <String, Object?>{
            'groupUserId': 301,
            'userId': 401,
            'username': 'team_lead',
            'nickname': '团队负责人',
            'roleType': 1,
          },
          <String, Object?>{
            'groupUserId': 302,
            'userId': 202,
            'username': 'lin_user',
            'nickname': '林记账',
            'roleType': 2,
          },
        ],
      };
    } else if (req.method == 'GET' &&
        req.uri.path == '/fortune/include/getIncludePolicy') {
      payload = <String, Object?>{
        'code': 0,
        'msg': 'ok',
        'data': <String, Object?>{
          'excludeTransferFromExpense': excludeTransferFromExpense,
          'excludeLoanFromExpense': excludeLoanFromExpense,
          'includeUnconfirmed': includeUnconfirmed,
        },
      };
    } else if (req.method == 'GET' &&
        req.uri.path == '/fortune/include/getDisplayConfig') {
      payload = <String, Object?>{
        'code': 0,
        'msg': 'ok',
        'data': displayConfigValue,
      };
    } else {
      payload = <String, Object?>{'code': 0, 'msg': 'ok', 'data': null};
    }

    req.response.statusCode = HttpStatus.ok;
    req.response.headers.contentType = ContentType.json;
    req.response.headers.set(
      HttpHeaders.dateHeader,
      HttpDate.format(DateTime.utc(2026, 12, 25, 14, 30)),
    );
    req.response.write(jsonEncode(payload));
    await req.response.close();
  }

  Future<void> close() async {
    await _server.close(force: true);
  }
}

class _ProfileTestHarness {
  _ProfileTestHarness._({
    required this.server,
    required this.secureVault,
    required this.prefsDriver,
    required this.activeSessionVault,
    required this.outboxStore,
    required this.activeScopeCubit,
    required this.modalHostCubit,
    required this.keyringStore,
    required this.encryptedDraftStore,
    required this.ohosDriver,
    required this.ohosBridge,
    required this.apiClient,
    required this.sysProfileApiService,
    required this.groupsApiService,
    required this.userProfileCubit,
  });

  final _PinnedTlsMockServer server;
  final InMemorySecureVault secureVault;
  final InMemoryLegacyPreferencesDriver prefsDriver;
  final ActiveSessionVault activeSessionVault;
  final ServerRevocationOutboxStore outboxStore;
  final ActiveScopeCubit activeScopeCubit;
  final BusinessModalHostCubit modalHostCubit;
  final DraftKeyringStore keyringStore;
  final EncryptedDraftAndPendingStore encryptedDraftStore;
  final InMemoryOhosWidgetNativeDriver ohosDriver;
  final OhosDesktopSnapshotBridge ohosBridge;
  final FortuneApiClient apiClient;
  final SysProfileApiService sysProfileApiService;
  final GroupsBooksApiService groupsApiService;
  final UserProfileCubit userProfileCubit;

  String? lastReloginUsername;
  int accountDeletedCallbackCount = 0;

  static Future<_ProfileTestHarness> create({
    int userId = 202,
    String username = 'lin_user',
    String roleKey = 'common',
    Set<String> permissions = const <String>{},
    bool? passwordRsaTransportSupported = true,
  }) async {
    final _PinnedTlsMockServer server = await _PinnedTlsMockServer.start();
    server.profileUserJson = <String, Object?>{
      ...server.profileUserJson,
      'userId': userId,
      'username': username,
    };
    final InMemorySecureVault vault = InMemorySecureVault();
    final InMemoryLegacyPreferencesDriver prefs =
        InMemoryLegacyPreferencesDriver();
    final TrustedCertFingerprintStore pinStore =
        TrustedCertFingerprintStore(secureVault: vault);
    await pinStore.savePinAndVerifyReadback(
      origin: server.origin,
      sha256Fingerprint: _kTestCertSha256,
    );

    final TofuTlsHttpClientFactory tlsFactory = TofuTlsHttpClientFactory(
      pinStore: pinStore,
    );
    final TrustedServerClockTracker clockTracker = TrustedServerClockTracker(
      monotonicMillisProvider: () => 1000,
    );
    final ActiveSessionVault sessionVault =
        ActiveSessionVault(secureVault: vault);
    final String jwt = _buildJwtForUser(userId);
    await sessionVault.establishSession(
      serverId: server.origin.originId,
      serverBaseUrl: server.origin.originUrl,
      userId: userId,
      jwtToken: jwt,
    );

    // 预置设备级应用锁 PIN verifier，核验改密与销户绝不误删设备锁
    await vault.write(
      namespace: VaultNamespace.appLockVerifier,
      key: LegacyStorageKeys.v3AppLockVerifier,
      value: 'pin:60000:c2FsdA==:aGFzaA==',
    );

    final ServerRevocationOutboxStore outbox = ServerRevocationOutboxStore(
      secureVault: vault,
      tlsClientFactory: tlsFactory,
      clockTracker: clockTracker,
    );
    final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
      ..establishAuthenticatedSession(
        serverId: server.origin.originId,
        userId: userId,
        username: username,
        roleKey: roleKey,
        permissions: permissions,
      )
      ..switchActiveBookScope(
        groupId: 10,
        groupRole: GroupRole.owner,
        bookId: 100,
        baseCurrency: 'CNY',
      );
    final BusinessModalHostCubit modalHost = BusinessModalHostCubit();

    final DraftKeyringStore keyring = DraftKeyringStore(secureVault: vault);
    final EncryptedDraftAndPendingStore draftStore =
        EncryptedDraftAndPendingStore(
      preferencesDriver: prefs,
      keyringStore: keyring,
    );

    final InMemoryOhosWidgetNativeDriver ohosDriver =
        InMemoryOhosWidgetNativeDriver(
      initialLegacy23Prefs: <String, Object?>{
        for (final String k in kLegacyOhosWidget23Keys) k: 'legacy_val_$k',
        'formIds': '["1001"]',
      },
      hostActiveFormIds: <String>['1001'],
    );
    final OhosDesktopSnapshotBridge ohosBridge = OhosDesktopSnapshotBridge(
      driver: ohosDriver,
      isOhosPlatformOverride: true,
    );

    final FortuneApiClient client = FortuneApiClient(
      origin: server.origin,
      tlsClientFactory: tlsFactory,
      activeSessionVault: sessionVault,
      outboxStore: outbox,
      clockTracker: clockTracker,
      scopeReader: scopeCubit,
    );

    late final _ProfileTestHarness harness;
    final SysProfileApiService profileSvc = SysProfileApiService(
      apiClientProvider: () => client,
      activeSessionVault: sessionVault,
      outboxStore: outbox,
      activeScopeCubit: scopeCubit,
      draftAndPendingStore: draftStore,
      draftKeyringStore: keyring,
      secureVault: vault,
      ohosSnapshotBridge: ohosBridge,
      passwordRsaTransportSupportedProvider: () => passwordRsaTransportSupported,
      onReloginRequiredWithUsername: (String u) {
        harness.lastReloginUsername = u;
      },
      onAccountDeletedRoutedToLogin: () {
        harness.accountDeletedCallbackCount += 1;
      },
    );
    final GroupsBooksApiService groupsSvc = GroupsBooksApiService(
      apiClientProvider: () => client,
    );
    final UserProfileCubit profileCubit = UserProfileCubit(
      profilePort: profileSvc,
      activeScopeCubit: scopeCubit,
      groupsPrecheckPort: groupsSvc,
      modalHostCubit: modalHost,
      passwordRsaTransportSupportedProvider: () => passwordRsaTransportSupported,
    );

    return harness = _ProfileTestHarness._(
      server: server,
      secureVault: vault,
      prefsDriver: prefs,
      activeSessionVault: sessionVault,
      outboxStore: outbox,
      activeScopeCubit: scopeCubit,
      modalHostCubit: modalHost,
      keyringStore: keyring,
      encryptedDraftStore: draftStore,
      ohosDriver: ohosDriver,
      ohosBridge: ohosBridge,
      apiClient: client,
      sysProfileApiService: profileSvc,
      groupsApiService: groupsSvc,
      userProfileCubit: profileCubit,
    );
  }

  Future<void> dispose() async {
    await userProfileCubit.close();
    await modalHostCubit.close();
    await activeScopeCubit.close();
    apiClient.close(force: true);
    await activeSessionVault.dispose();
    await server.close();
  }
}

class _RecordingScreenProtectionPort implements ScreenProtectionPort {
  final StreamController<ScreenPrivacyState> _ctrl =
      StreamController<ScreenPrivacyState>.broadcast();
  ScreenPrivacyState _state = ScreenPrivacyState.initialProtected;

  bool get isScreenCaptureBlocked => _state.screenCaptureBlocked;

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

void main() {
  HttpOverrides.global = null;

  setUp(() {
    HttpOverrides.global = null;
  });

  // ===========================================================================
  // Suite 1: G-M5-04 个人资料四端点与 M0-S2 双基线零锁号改密门禁
  // ===========================================================================
  group('G-M5-04 (Suite 1) SysProfileRest 个人资料四端点与 M0-S2 双基线零锁号改密门禁', () {
    test(
      'GET/PUT /system/user/profile 四字段完整回传防 null 覆写、超长 0 发包拦截与 POST /avatar ("avatarfile") 上传及限流',
      () async {
        final _ProfileTestHarness h = await _ProfileTestHarness.create();
        addTearDown(h.dispose);

        // 1. GET /system/user/profile 完整解析并同步 ActiveScopeCubit
        final UserProfileDetailDto loaded =
            await h.sysProfileApiService.fetchUserProfile();
        expect(loaded.userId, 202);
        expect(loaded.roleId, 2);
        expect(loaded.roleName, '家庭理财师');
        expect(loaded.username, 'lin_user');
        expect(loaded.nickname, '林记账');
        expect(loaded.email, 'lin@fortuneboot.local');
        expect(loaded.phoneNumber, '13800138000');
        expect(loaded.sex, 1);
        expect(loaded.avatar, '/profile/avatar/initial.png');
        expect(loaded.loginIp, '10.8.0.12');
        expect(
          h.activeScopeCubit.state.currentUser?.userInfo.nickname,
          '林记账',
        );

        // 2. 前置边界硬拦截（nickname>32 / phone>18 / email>128 / 非法邮箱 / 非法性别 均 0 发包）
        final int putCountBefore =
            h.server.requestsMatching('PUT', '/system/user/profile').length;
        await expectLater(
          () => h.sysProfileApiService.updateUserProfile(
            UpdateUserProfileCommandDto(
              nickname: '超' * 33,
              phoneNumber: '13800138000',
              email: 'a@b.co',
              sex: 1,
            ),
          ),
          throwsA(isA<ValidationFailure>()),
        );
        await expectLater(
          () => h.sysProfileApiService.updateUserProfile(
            const UpdateUserProfileCommandDto(
              nickname: '合法昵称',
              phoneNumber: '1234567890123456789',
              email: 'a@b.co',
              sex: 1,
            ),
          ),
          throwsA(isA<ValidationFailure>()),
        );
        await expectLater(
          () => h.sysProfileApiService.updateUserProfile(
            UpdateUserProfileCommandDto(
              nickname: '合法昵称',
              phoneNumber: '13800138000',
              email: '${'e' * 120}@fortuneboot.local',
              sex: 1,
            ),
          ),
          throwsA(isA<ValidationFailure>()),
        );
        await expectLater(
          () => h.sysProfileApiService.updateUserProfile(
            const UpdateUserProfileCommandDto(
              nickname: '合法昵称',
              phoneNumber: '13800138000',
              email: 'not-an-email',
              sex: 1,
            ),
          ),
          throwsA(isA<ValidationFailure>()),
        );
        expect(
          h.server.requestsMatching('PUT', '/system/user/profile').length,
          putCountBefore,
        );

        // 3. PUT /system/user/profile 仅修改昵称时仍 100% 完整回传四字段，防服务端置 null
        final UserProfileDetailDto updated =
            await h.sysProfileApiService.updateUserProfile(
          UpdateUserProfileCommandDto.mergeFromExisting(
            existing: loaded,
            nickname: '林记账V3',
          ),
        );
        expect(updated.nickname, '林记账V3');
        expect(updated.phoneNumber, '13800138000');
        expect(updated.email, 'lin@fortuneboot.local');
        expect(updated.sex, 1);
        final Map<String, Object?> sentPutBody = h.server
            .requestsMatching('PUT', '/system/user/profile')
            .single
            .bodyJson;
        expect(
          sentPutBody.keys.toSet(),
          equals(<String>{'nickname', 'phoneNumber', 'email', 'sex'}),
        );
        expect(sentPutBody['nickname'], '林记账V3');
        expect(sentPutBody['phoneNumber'], '13800138000');
        expect(sentPutBody['email'], 'lin@fortuneboot.local');
        expect(sentPutBody['sex'], 1);

        // 4. POST /system/user/profile/avatar 空字节 0 发包拦截 + 精确字段名 "avatarfile" + -429 限流友好反馈
        await expectLater(
          () => h.sysProfileApiService.uploadAvatar(
            fileName: 'empty.png',
            fileBytes: Uint8List(0),
          ),
          throwsA(isA<ValidationFailure>()),
        );
        expect(
          h.server.requestsMatching('POST', '/system/user/profile/avatar'),
          isEmpty,
        );

        final String uploadedUrl = await h.sysProfileApiService.uploadAvatar(
          fileName: 'my_avatar.png',
          fileBytes: Uint8List.fromList(<int>[137, 80, 78, 71, 1, 2, 3, 4]),
        );
        expect(uploadedUrl, '/profile/avatar/uploaded_v3.png');
        final _RecordedHttpRequest avatarReq = h.server
            .requestsMatching('POST', '/system/user/profile/avatar')
            .single;
        expect(avatarReq.contentType.toLowerCase(), contains('multipart/form-data'));
        expect(avatarReq.bodyUtf8, contains('name="avatarfile"'));
        expect(
          h.activeScopeCubit.state.currentUser?.userInfo.avatar,
          '/profile/avatar/uploaded_v3.png',
        );

        h.server.avatarResponseCode = -429;
        await expectLater(
          () => h.sysProfileApiService.uploadAvatar(
            fileName: 'second.png',
            fileBytes: Uint8List.fromList(<int>[1, 2, 3, 4]),
          ),
          throwsA(
            isA<FortuneBusinessException>().having(
              (FortuneBusinessException e) => e.message,
              'message',
              contains('10次/300秒'),
            ),
          ),
        );
      },
    );

    testWidgets(
      '#2 pwd_change 空初值禁提 + M0-S2 双基线（v1.8.2-freeze RSA+rsaEncrypted:true vs 839f0b2/db214a9 TLS+rsaEncrypted:false）零锁号闭环',
      (WidgetTester tester) async {
        // ── 基线 A：v1.8.2-freeze（passwordRsaTransportSupported == true） ──
        final _ProfileTestHarness hModern = await _runRealAsync(
          tester,
          _ProfileTestHarness.create,
        );
        addTearDown(() async {
          await tester.runAsync(hModern.dispose);
        });

        final int epochBefore =
            hModern.activeSessionVault.currentRecord.sessionEpoch;
        hModern.userProfileCubit.openPasswordChangeModal();

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<ActiveScopeCubit>.value(
                value: hModern.activeScopeCubit,
              ),
              BlocProvider<AmountMaskCubit>(create: (_) => AmountMaskCubit()),
              BlocProvider<BusinessModalHostCubit>.value(
                value: hModern.modalHostCubit,
              ),
            ],
            child: MaterialApp(
              theme: buildFortuneThemeData(brightness: Brightness.light),
              home: Scaffold(
                body: Builder(
                  builder: (BuildContext ctx) {
                    final PostureMetrics posture =
                        PostureMetrics.fromMediaQuery(MediaQuery.of(ctx));
                    return Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        const SizedBox.expand(),
                        BusinessModalDispatcher(posture: posture),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final TextField oldField = tester.widget<TextField>(
          find.byKey(const ValueKey<String>('pwd_change_old_password_field')),
        );
        final TextField newField = tester.widget<TextField>(
          find.byKey(const ValueKey<String>('pwd_change_new_password_field')),
        );
        final TextField confirmField = tester.widget<TextField>(
          find.byKey(
            const ValueKey<String>('pwd_change_confirm_password_field'),
          ),
        );
        // 100% 空串初始化，零预填
        expect(oldField.controller!.text, isEmpty);
        expect(newField.controller!.text, isEmpty);
        expect(confirmField.controller!.text, isEmpty);
        expect(
          tester
              .widget<HigButton>(
                find.byKey(const ValueKey<String>('pwd_change_submit_btn')),
              )
              .onPressed,
          isNull,
        );

        // < 6 位、> 50 位、新旧密码相同均锁定禁提且 0 发包
        await tester.enterText(
          find.byKey(const ValueKey<String>('pwd_change_old_password_field')),
          'OldPass#2026',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('pwd_change_new_password_field')),
          '12345',
        );
        await tester.enterText(
          find.byKey(
            const ValueKey<String>('pwd_change_confirm_password_field'),
          ),
          '12345',
        );
        await tester.pump();
        expect(
          tester
              .widget<HigButton>(
                find.byKey(const ValueKey<String>('pwd_change_submit_btn')),
              )
              .onPressed,
          isNull,
        );

        await tester.enterText(
          find.byKey(const ValueKey<String>('pwd_change_new_password_field')),
          'X' * 51,
        );
        await tester.enterText(
          find.byKey(
            const ValueKey<String>('pwd_change_confirm_password_field'),
          ),
          'X' * 51,
        );
        await tester.pump();
        expect(
          tester
              .widget<HigButton>(
                find.byKey(const ValueKey<String>('pwd_change_submit_btn')),
              )
              .onPressed,
          isNull,
        );

        await tester.enterText(
          find.byKey(const ValueKey<String>('pwd_change_new_password_field')),
          'OldPass#2026',
        );
        await tester.enterText(
          find.byKey(
            const ValueKey<String>('pwd_change_confirm_password_field'),
          ),
          'OldPass#2026',
        );
        await tester.pump();
        expect(
          tester
              .widget<HigButton>(
                find.byKey(const ValueKey<String>('pwd_change_submit_btn')),
              )
              .onPressed,
          isNull,
        );
        expect(
          hModern.server
              .requestsMatching('PUT', '/system/user/profile/password'),
          isEmpty,
        );

        // 输入合法 6..50 位新密码并通过真实 TLS 信道提交
        await _runRealAsync(tester, () async {
          await hModern.sysProfileApiService.updatePasswordAndEvictSession(
            oldPassword: 'OldPass#2026',
            newPassword: 'NewStrongPass#2027',
          );
          return true;
        });

        final Map<String, Object?> modernBody = hModern.server
            .requestsMatching('PUT', '/system/user/profile/password')
            .single
            .bodyJson;
        expect(modernBody['rsaEncrypted'], isTrue);
        expect(modernBody['oldPassword'], isNot('OldPass#2026'));
        expect(modernBody['newPassword'], isNot('NewStrongPass#2027'));
        const RsaPasswordEncryptor rsa = RsaPasswordEncryptor();
        expect(
          rsa.decryptPkcs1Base64ForVerification(
            privateKeyPem: _kRsaPrivPem,
            base64CipherText: modernBody['oldPassword']! as String,
          ),
          'OldPass#2026',
        );
        expect(
          rsa.decryptPkcs1Base64ForVerification(
            privateKeyPem: _kRsaPrivPem,
            base64CipherText: modernBody['newPassword']! as String,
          ),
          'NewStrongPass#2027',
        );

        // 验证会话立即递增 sessionEpoch++、清空 JWT、保留本机 PIN 锁、触发鸿蒙图 7F 清扫并携带当前用户名退回登录
        expect(
          hModern.activeSessionVault.currentRecord.sessionEpoch,
          greaterThan(epochBefore),
        );
        expect(hModern.activeSessionVault.currentRecord.hasActiveJwt, isFalse);
        expect(
          await hModern.secureVault.read(
            namespace: VaultNamespace.appLockVerifier,
            key: LegacyStorageKeys.v3AppLockVerifier,
          ),
          'pin:60000:c2FsdA==:aGFzaA==',
        );
        expect(hModern.ohosBridge.wipeConfirmedAuditLog, isNotEmpty);
        expect(hModern.lastReloginUsername, 'lin_user');

        // ── 基线 B：旧 839f0b2 / db214a9（passwordRsaTransportSupported != true）零锁号直传 ──
        final _ProfileTestHarness hLegacy = await _runRealAsync(
          tester,
          () => _ProfileTestHarness.create(passwordRsaTransportSupported: false),
        );
        addTearDown(() async {
          await tester.runAsync(hLegacy.dispose);
        });

        await _runRealAsync(tester, () async {
          await hLegacy.sysProfileApiService.updatePasswordAndEvictSession(
            oldPassword: 'LegacyOld!88',
            newPassword: 'LegacyNew!99',
          );
          return true;
        });
        final Map<String, Object?> legacyBody = hLegacy.server
            .requestsMatching('PUT', '/system/user/profile/password')
            .single
            .bodyJson;
        expect(legacyBody['rsaEncrypted'], isFalse);
        expect(legacyBody['oldPassword'], 'LegacyOld!88');
        expect(legacyBody['newPassword'], 'LegacyNew!99');
        expect(
          hLegacy.server.requestsMatching('GET', '/getRsaPublicKey'),
          isEmpty,
        );
      },
    );
  });

  // ===========================================================================
  // Suite 2: G-M5-04 内置超管隐藏、自定义超管服务端裁决、逐组三分支预检与 RSA 自助销户作用域粉碎门禁
  // ===========================================================================
  group('G-M5-04 (Suite 2) 非内置超管边界、逐组三分支预检与 RSA 自助注销作用域密码学粉碎门禁', () {
    testWidgets(
      '内置超管 (userId==1 / admin) 物理隐藏自助注销入口且 0 发包；自定义角色开放入口交服务端 USER_ADMIN_CAN_NOT_BE_DELETE 权威裁决',
      (WidgetTester tester) async {
        // 1. 内置超管（userId == 1, username == 'admin', roleKey == 'admin'）
        final _ProfileTestHarness hAdmin = await _runRealAsync(
          tester,
          () => _ProfileTestHarness.create(
            userId: 1,
            username: 'admin',
            roleKey: 'admin',
            permissions: const <String>{'*:*:*'},
          ),
        );
        addTearDown(() async {
          await tester.runAsync(hAdmin.dispose);
        });
        await _runRealAsync(tester, () async {
          await hAdmin.userProfileCubit.loadProfileAndGroupPrecheck();
          return true;
        });

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<ActiveScopeCubit>.value(
                value: hAdmin.activeScopeCubit,
              ),
              BlocProvider<AmountMaskCubit>(create: (_) => AmountMaskCubit()),
            ],
            child: MaterialApp(
              theme: buildFortuneThemeData(brightness: Brightness.light),
              home: Scaffold(
                body: UserProfileDangerView(cubit: hAdmin.userProfileCubit),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.byKey(
            const ValueKey<String>('profile_builtin_superadmin_no_delete_card'),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('profile_self_delete_danger_card')),
          findsNothing,
        );
        expect(
          find.byKey(
            const ValueKey<String>('self_delete_password_field'),
          ),
          findsNothing,
        );
        await expectLater(
          () => hAdmin.sysProfileApiService.selfDeleteAccountWithRsaAndShredScope(
            plainPassword: 'AdminPassword123',
          ),
          throwsA(isA<RbacPermissionDeniedException>()),
        );
        expect(
          hAdmin.server.requestsMatching('DELETE', '/system/user/profile'),
          isEmpty,
        );

        // 2. 自定义管理角色（userId == 88, roleKey == 'custom_ops', permissions == {'*:*:*'}）
        final _ProfileTestHarness hCustom = await _runRealAsync(
          tester,
          () => _ProfileTestHarness.create(
            userId: 88,
            username: 'ops_lead',
            roleKey: 'custom_ops',
            permissions: const <String>{'*:*:*'},
          ),
        );
        addTearDown(() async {
          await tester.runAsync(hCustom.dispose);
        });
        hCustom.server.deleteAccountBizCode = 10209;
        hCustom.server.deleteAccountBizMsg =
            'USER_ADMIN_CAN_NOT_BE_DELETE: 管理员角色禁止自助注销';

        await _runRealAsync(tester, () async {
          await hCustom.userProfileCubit.loadProfileAndGroupPrecheck();
          return true;
        });

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<ActiveScopeCubit>.value(
                value: hCustom.activeScopeCubit,
              ),
              BlocProvider<AmountMaskCubit>(create: (_) => AmountMaskCubit()),
            ],
            child: MaterialApp(
              theme: buildFortuneThemeData(brightness: Brightness.light),
              home: Scaffold(
                body: UserProfileDangerView(cubit: hCustom.userProfileCubit),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.byKey(const ValueKey<String>('profile_self_delete_danger_card')),
          findsOneWidget,
        );

        await _runRealAsync(tester, () async {
          final ScopedAccountWipeVerificationReport? res = await hCustom
              .userProfileCubit
              .submitSelfDeleteAccount(plainPassword: 'OpsSecret#88');
          expect(res, isNull);
          return true;
        });
        await tester.pump();

        expect(
          hCustom.server.requestsMatching('DELETE', '/system/user/profile'),
          hasLength(1),
        );
        expect(
          find.textContaining('USER_ADMIN_CAN_NOT_BE_DELETE'),
          findsOneWidget,
        );
        // 服务端拒绝后会话仍然保活
        expect(hCustom.activeSessionVault.currentRecord.hasActiveJwt, isTrue);
      },
    );

    testWidgets(
      '逐组三分支影响预检（独享级联销毁 / 唯一 OWNER 顺位自动移交 / 多 OWNER 或普通成员仅退组）+ 全基线 RSA 自助注销作用域零残留粉碎',
      (WidgetTester tester) async {
        // 特意选用旧基线 passwordRsaTransportSupported: false，证明自助注销在全基线恒走 RSA 加密！
        final _ProfileTestHarness h = await _runRealAsync(
          tester,
          () => _ProfileTestHarness.create(passwordRsaTransportSupported: false),
        );
        addTearDown(() async {
          await tester.runAsync(h.dispose);
        });

        final String serverId1 = h.server.origin.originId;
        const String serverId2 = 'https://backup-node.fortuneboot.local:8443';
        const int userId1 = 202;
        const int userId2 = 909;

        // 1. 为待注销作用域 (serverId1, 202) 预埋双槽加密草稿、弱网未决提交锁与待注销队列项
        await h.outboxStore.enqueueDeduplicatedAndVerifyReadback(
          serverOriginKey: serverId1,
          logoutUrl: '${h.server.origin.originUrl}/logout',
          oldJwt: _buildJwtForUser(userId1),
          jwtExpEpochSeconds: 1999999999,
          userId: userId1,
        );
        await h.encryptedDraftStore.saveDraftAndVerifyReadback(
          EncryptedDraftRecord(
            slotKey: DraftSlotKey(
              serverId: serverId1,
              userId: userId1,
              groupId: 10,
              bookId: 100,
              slot: DraftSlotKind.create,
            ),
            formStateJson: const <String, Object?>{
              'title': '待粉碎新建草稿',
              'amountExpr': '88.50',
            },
          ),
        );
        await h.encryptedDraftStore.saveDraftAndVerifyReadback(
          EncryptedDraftRecord(
            slotKey: DraftSlotKey(
              serverId: serverId1,
              userId: userId1,
              groupId: 20,
              bookId: 200,
              slot: DraftSlotKind.edit,
            ),
            formStateJson: const <String, Object?>{
              'title': '待粉碎编辑草稿',
              'amountExpr': '199.00',
            },
          ),
        );
        await h.encryptedDraftStore.savePendingSubmissionAndVerifyReadback(
          PendingSubmissionRecord(
            slotKey: DraftSlotKey(
              serverId: serverId1,
              userId: userId1,
              groupId: 10,
              bookId: 100,
              slot: DraftSlotKind.pending,
            ),
            pipeline: PendingPipelineKind.normalBill,
            actionType: PendingActionType.add,
            requestId: 'req-self-delete-shred-01',
            digest: DualPartPayloadDigest(
              dataSha256: 'a' * 64,
              filesSha256: 'b' * 64,
              compositeSha256: 'c' * 64,
            ),
            dataJson: const <String, Object?>{'title': '弱网未决单'},
            formStateJson: const <String, Object?>{'title': '弱网未决单'},
            baseline: PendingPreSubmitBaseline(
              billType: 1,
              signedAmountText: '-88.50',
              title: '弱网未决单',
            ),
            bootId: 'boot-2026',
            firstAttemptMonotonicMs: 500,
          ),
        );

        // 2. 同时为隔离作用域 (serverId2, 909) 预埋加密草稿、DEK 与待注销票，核验零误伤！
        const DraftSlotKey isolatedDraftKey = DraftSlotKey(
          serverId: serverId2,
          userId: userId2,
          groupId: 77,
          bookId: 770,
          slot: DraftSlotKind.create,
        );
        await h.encryptedDraftStore.saveDraftAndVerifyReadback(
          EncryptedDraftRecord(
            slotKey: isolatedDraftKey,
            formStateJson: const <String, Object?>{
              'title': '另一节点账号隔离保护草稿',
              'amountExpr': '520.00',
            },
          ),
        );
        await h.outboxStore.enqueueDeduplicatedAndVerifyReadback(
          serverOriginKey: serverId2,
          logoutUrl: '$serverId2/logout',
          oldJwt: _buildJwtForUser(userId2),
          jwtExpEpochSeconds: 1999999999,
          userId: userId2,
        );

        // 3. 加载 View 1.4 并断言实时逐组三分支影响预检 100% 呈现
        await _runRealAsync(tester, () async {
          await h.userProfileCubit.loadProfileAndGroupPrecheck();
          return true;
        });

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<ActiveScopeCubit>.value(value: h.activeScopeCubit),
              BlocProvider<AmountMaskCubit>(create: (_) => AmountMaskCubit()),
            ],
            child: MaterialApp(
              theme: buildFortuneThemeData(brightness: Brightness.light),
              home: Scaffold(
                body: UserProfileDangerView(cubit: h.userProfileCubit),
              ),
            ),
          ),
        );
        await tester.pump();

        final List<GroupSelfDeletionImpactItem> impacts =
            h.userProfileCubit.state.groupDeletionImpacts;
        expect(impacts, hasLength(3));
        expect(
          impacts[0].branch,
          GroupDeletionDispositionBranch.branch1SoleGroupCascadeDelete,
        );
        expect(
          impacts[1].branch,
          GroupDeletionDispositionBranch.branch2UniqueOwnerTransferToFirstSuccessor,
        );
        expect(impacts[1].successorDisplayName, '爱丽丝');
        expect(
          impacts[2].branch,
          GroupDeletionDispositionBranch.branch3SharedGroupRemoveSelfOnly,
        );

        expect(
          find.byKey(const ValueKey<String>('self_delete_group_impact_10')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('self_delete_group_impact_20')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('self_delete_group_impact_30')),
          findsOneWidget,
        );
        expect(find.textContaining('爱丽丝'), findsOneWidget);

        // 4. 注销密码框初始严格为空 "" 且提交按钮禁用灰硬锁
        final TextField deletePwdField = tester.widget<TextField>(
          find.byKey(
            const ValueKey<String>('self_delete_password_field'),
          ),
        );
        expect(deletePwdField.controller!.text, isEmpty);
        expect(
          tester
              .widget<HigButton>(
                find.byKey(
                  const ValueKey<String>('self_delete_submit_btn'),
                ),
              )
              .onPressed,
          isNull,
        );

        // 5. 执行全基线 RSA 加密 DELETE /system/user/profile 与作用域级密码学粉碎
        ScopedAccountWipeVerificationReport? report;
        await _runRealAsync(tester, () async {
          report = await h.userProfileCubit.submitSelfDeleteAccount(
            plainPassword: 'DeleteMyAccount#2026',
          );
          return true;
        });
        expect(report, isNotNull);
        expect(report!.isZeroResidualVerified, isTrue);
        expect(report!.activeJwtRemainingCount, 0);
        expect(report!.outboxRemainingCountForScope, 0);
        expect(report!.encryptedDraftsRemainingCountForScope, 0);
        expect(report!.pendingSubmissionsRemainingCountForScope, 0);
        expect(report!.hasMasterDekForScope, isFalse);
        expect(report!.deviceAppLockVerifierPreserved, isTrue);
        expect(report!.ohosPurgeResult.confirmedCleared, isTrue);

        expect(h.accountDeletedCallbackCount, 1);

        // 校验服务端收到的 DELETE /system/user/profile 请求体为真实 RSA PKCS#1 密文
        final Map<String, Object?> delBody = h.server
            .requestsMatching('DELETE', '/system/user/profile')
            .single
            .bodyJson;
        expect(delBody['password'], isNot('DeleteMyAccount#2026'));
        expect(
          const RsaPasswordEncryptor().decryptPkcs1Base64ForVerification(
            privateKeyPem: _kRsaPrivPem,
            base64CipherText: delBody['password']! as String,
          ),
          'DeleteMyAccount#2026',
        );

        // 校验另一隔离作用域 (serverId2, 909) 的 DEK、AES-256-GCM 密文草稿及待注销票 100% 完好可解
        expect(
          await h.keyringStore.hasMasterDek(
            serverOriginKey: serverId2,
            userId: userId2,
          ),
          isTrue,
        );
        final EncryptedDraftRecord? preservedOtherDraft =
            await h.encryptedDraftStore.readDraft(isolatedDraftKey);
        expect(preservedOtherDraft, isNotNull);
        expect(
          preservedOtherDraft!.formStateJson['title'],
          '另一节点账号隔离保护草稿',
        );
        expect(
          await h.outboxStore.countRecordsForUserScope(
            serverOriginKey: serverId2,
            userId: userId2,
          ),
          1,
        );
      },
    );
  });

  // ===========================================================================
  // Suite 3: G-M5-04 View 6.4 全局偏好设置、58 色 Mode A~D 实时切换与 7 卡/9 卡双布局重置门禁
  // ===========================================================================
  group('G-M5-04 (Suite 3) View 6.4 全局偏好、1..31 月起始日、Mode A~D 四档语义色与双看板重置门禁', () {
    testWidgets(
      '1..31 月起始日（31 日短月锚定说明 + 联动总览/洞察）、copyUsesCurrentTime、allowScreenCapture、Mode A~D 实时切色与 7 卡/9 卡重置',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1024, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final InMemoryLegacyPreferencesDriver prefsDriver =
            InMemoryLegacyPreferencesDriver();
        final InMemorySecureVault secureVault = InMemorySecureVault();
        final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
          ..establishAuthenticatedSession(
            serverId: 'https://127.0.0.1:8443',
            userId: 202,
            username: 'lin_user',
          )
          ..switchActiveBookScope(
            groupId: 10,
            groupRole: GroupRole.owner,
            bookId: 100,
            baseCurrency: 'CNY',
          );
        final AmountMaskCubit maskCubit = AmountMaskCubit();
        final _RecordingScreenProtectionPort screenPort =
            _RecordingScreenProtectionPort();
        final AppLockController lockCtrl = AppLockController(
          secureVault: secureVault,
          legacyVerifierDriver: InMemoryLegacyVerifierDriver(),
        );
        await lockCtrl.initializeOnColdBoot();

        final DashboardPreferencesStore dashStore = DashboardPreferencesStore(
          preferencesDriver: prefsDriver,
        );
        final DashboardCubit dashCubit = DashboardCubit(
          apiService: DashboardApiService(apiClientProvider: () => null),
          activeScopeCubit: scopeCubit,
          preferencesStore: dashStore,
          autoLoadOnInit: false,
        );
        // 先故意打乱总览 7 卡布局（将默认隐藏的 quickAdd 放回可见区并隐藏 recentBills）
        await dashCubit.restoreCardFromHiddenTray(DashboardCardId.quickAdd);
        await dashCubit.moveCardToHiddenTray(DashboardCardId.recentBills);
        expect(
          dashCubit.state.layoutConfig.hidden.contains(DashboardCardId.quickAdd),
          isFalse,
        );

        final StatsPreferencesStore statsStore = StatsPreferencesStore(
          preferencesDriver: prefsDriver,
        );
        final StatsInsightsCubit statsCubit = StatsInsightsCubit(
          apiService: StatsInsightsApiService(apiClientProvider: () => null),
          activeScopeCubit: scopeCubit,
          preferencesStore: statsStore,
          autoLoadOnInit: false,
        );
        // 先故意打乱统计洞察 9 卡布局（隐藏 categoryBreakdown 并上移卡片）
        await statsCubit.hideCard(StatsCardId.categoryShare);
        await statsCubit.moveCardUp(StatsCardId.trend);
        expect(
          statsCubit.state.layoutConfig.hidden
              .contains(StatsCardId.categoryShare),
          isTrue,
        );

        final AppPreferencesStore appPrefsStore = AppPreferencesStore(
          preferencesDriver: prefsDriver,
        );
        final AppPreferencesCubit appPrefsCubit = AppPreferencesCubit(
          store: appPrefsStore,
          amountMaskCubit: maskCubit,
          screenProtectionPort: screenPort,
          dashboardLayoutResetPort: dashCubit,
          statsLayoutResetPort: statsCubit,
          monthStartDaySyncListeners: <MonthStartDaySyncPort>[
            dashCubit,
            statsCubit,
          ],
          serverDisplayConfigLoader: () async => 'false',
        );

        addTearDown(() async {
          await appPrefsCubit.close();
          await statsCubit.close();
          await dashCubit.close();
          await lockCtrl.close();
          await maskCubit.close();
          await scopeCubit.close();
        });

        await tester.pumpWidget(
          FortuneApp(
            activeScopeCubit: scopeCubit,
            amountMaskCubit: maskCubit,
            appLockController: lockCtrl,
            appPreferencesCubit: appPrefsCubit,
            dashboardCubit: dashCubit,
            statsInsightsCubit: statsCubit,
          ),
        );
        await tester.pumpAndSettle();

        // 从极简顶栏右上角头像打开 Apple Settings 管理中心，进入全局偏好设置
        await tester.tap(
          find.byKey(const ValueKey<String>('hig_header_avatar_settings_btn')),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('top_open_global_preferences_chip')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('top_open_global_preferences_chip')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('view_6_4_global_preferences_scroll')),
          findsOneWidget,
        );

        // 1. 通过紧凑单行触发器唤起 1..31 分行选择面板，点选每月 31 日作为账期起始日：展示短月锚定说明并同步至总览 & 洞察
        final Finder monthTrigger = find
                .byKey(
                  const ValueKey<String>('month_start_day_picker_trigger'),
                )
                .evaluate()
                .isNotEmpty
            ? find.byKey(
                const ValueKey<String>('month_start_day_picker_trigger'),
              )
            : find.byType(FbPickerSummaryRow).first;
        await tester.ensureVisible(monthTrigger);
        await tester.pumpAndSettle();
        await tester.tap(monthTrigger);
        await tester.pumpAndSettle();
        final Finder day31Chip = find.byKey(
          const ValueKey<String>('month_start_day_chip_31'),
        );
        await tester.ensureVisible(day31Chip);
        await tester.pumpAndSettle();
        await tester.tap(day31Chip);
        await tester.pumpAndSettle();

        expect(appPrefsCubit.state.monthStartDay, 31);
        expect(dashCubit.state.monthStartDay, 31);
        expect(statsCubit.state.monthStartDay, 31);
        expect(
          await prefsDriver.readInt(LegacyStorageKeys.calendarMonthStartDayAlias),
          31,
        );
        expect(
          await prefsDriver.readInt(LegacyStorageKeys.legacyBillingMonthStartDay),
          31,
        );
        expect(
          find.byKey(
            const ValueKey<String>('month_start_day_short_month_notice'),
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining('短月自动锚定当月最后一天，如平年 2 月锚定 28 日、闰年 29 日、小月 30 日'),
          findsWidgets,
        );

        // 2. 切换 copyUsesCurrentTime 与 allowScreenCapture 及 defaultHideAmounts
        await tester.ensureVisible(
          find.byKey(
            const ValueKey<String>('pref_toggle_copy_uses_current_time'),
          ),
        );
        await tester.tap(
          find.byKey(
            const ValueKey<String>('pref_toggle_copy_uses_current_time'),
          ),
        );
        await tester.pumpAndSettle();
        expect(appPrefsCubit.state.copyUsesCurrentTime, isTrue);
        expect(
          await prefsDriver.readBool(
            LegacyStorageKeys.legacyBillingCopyUsesCurrentTime,
          ),
          isTrue,
        );

        await tester.ensureVisible(
          find.byKey(
            const ValueKey<String>('pref_toggle_allow_screen_capture'),
          ),
        );
        await tester.tap(
          find.byKey(
            const ValueKey<String>('pref_toggle_allow_screen_capture'),
          ),
        );
        await tester.pumpAndSettle();
        expect(appPrefsCubit.state.allowScreenCapture, isTrue);
        expect(screenPort.isScreenCaptureBlocked, isFalse);

        await tester.tap(
          find.byKey(
            const ValueKey<String>('pref_toggle_default_hide_amounts'),
          ),
        );
        await tester.pumpAndSettle();
        expect(maskCubit.state.hideAmounts, isTrue);

        // 3. 实时切换 Mode A -> Mode B -> Mode C -> Mode D 四档 58 色财务语义色并校验主题令牌即时生效
        Color currentInflowFg() => FortuneSemanticTheme.of(
              tester.element(
                find.byKey(const ValueKey<String>('preview_income_badge')),
              ),
            ).positiveInflow.foreground;
        Color currentOutflowFg() => FortuneSemanticTheme.of(
              tester.element(
                find.byKey(const ValueKey<String>('preview_expense_badge')),
              ),
            ).negativeOutflow.foreground;

        final Color modeAIn = currentInflowFg();
        final Color modeAOut = currentOutflowFg();
        expect(const WcagColorAudit().isRegisteredColor(modeAIn), isTrue);
        expect(const WcagColorAudit().isRegisteredColor(modeAOut), isTrue);

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('pref_finance_color_modeB')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('pref_finance_color_modeB')),
        );
        await tester.pumpAndSettle();
        // Mode B 绿收红支与 Mode A 红收绿支收支前景色精确对调
        expect(currentInflowFg(), equals(modeAOut));
        expect(currentOutflowFg(), equals(modeAIn));

        await tester.tap(
          find.byKey(const ValueKey<String>('pref_finance_color_modeC')),
        );
        await tester.pumpAndSettle();
        final Color modeCIn = currentInflowFg();
        final Color modeCOut = currentOutflowFg();
        expect(modeCIn, isNot(equals(modeAIn)));
        expect(const WcagColorAudit().isRegisteredColor(modeCIn), isTrue);
        expect(const WcagColorAudit().isRegisteredColor(modeCOut), isTrue);

        await tester.tap(
          find.byKey(const ValueKey<String>('pref_finance_color_modeD')),
        );
        await tester.pumpAndSettle();
        expect(currentInflowFg(), equals(modeCOut));

        // 4. 一键重置总览 7 卡布局（quickAdd 回归隐藏托盘）与统计洞察 9 卡布局（moreReports 恒置底且恢复全部可见卡）
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('reset_dashboard_7_cards_btn')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('reset_dashboard_7_cards_btn')),
        );
        await tester.pumpAndSettle();
        expect(
          dashCubit.state.layoutConfig,
          equals(DashboardCardCatalog.defaultConfig),
        );
        expect(
          dashCubit.state.layoutConfig.hidden,
          equals(<DashboardCardId>{DashboardCardId.quickAdd}),
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('reset_stats_9_cards_btn')),
        );
        await tester.pumpAndSettle();
        expect(
          statsCubit.state.layoutConfig,
          equals(StatsCardCatalog.defaultConfig),
        );
        expect(statsCubit.state.layoutConfig.hidden, isEmpty);
        expect(
          statsCubit.state.layoutConfig.order.last,
          StatsCardId.moreReports,
        );
      },
    );
  });

  // ===========================================================================
  // Suite 4: G-M5-05 鸿蒙桌面卡片图 7F 三重回读墓碑协议、EL2 RdbStore 三表跨进程隔离与 3 类故障注入门禁
  // ===========================================================================
  group('G-M5-05 (Suite 4) 鸿蒙桌面卡片图 7F 三重回读墓碑、EL2 RdbStore 三表隔离与 3 类故障注入门禁', () {
    test(
      '故障注入 ① (1.5s flock 争用超时降级与恢复) + 故障注入 ② (多卡 16501001 vs IPC 暂态失败保留快照与场景 B 仅写 widget_cursors_v3)',
      () async {
        final Map<String, Object?> seededLegacy23 = <String, Object?>{
          for (final String k in kLegacyOhosWidget23Keys) k: 'plain_$k',
          'formIds': '["1001","1002","1003"]',
          'netAssetsText': '¥ 987,654.32',
        };
        final InMemoryOhosWidgetNativeDriver driver =
            InMemoryOhosWidgetNativeDriver(
          initialLegacy23Prefs: seededLegacy23,
          hostActiveFormIds: <String>['1001', '1002', '1003'],
          initialCursors: <String, OhosWidgetCursorRecord>{
            '1001': const OhosWidgetCursorRecord(
              formId: '1001',
            ),
          },
        );
        final List<String> auditEvents = <String>[];
        final OhosDesktopSnapshotBridge bridge = OhosDesktopSnapshotBridge(
          driver: driver,
          isOhosPlatformOverride: true,
          onAuditEvent: auditEvents.add,
        );

        // ── 故障注入 ①：1.5s flock 超时 ──
        driver.simulateFlockTimeout = true;
        final OhosPurgeResult lockTimeoutRes =
            await bridge.purgeLegacyAndEnsureEmpty();
        expect(lockTimeoutRes.lockTimedOut, isTrue);
        expect(lockTimeoutRes.confirmedCleared, isFalse);
        // 墓碑必须在请求锁前已原子落盘为 true！
        expect(lockTimeoutRes.clearRequired, isTrue);
        expect(await bridge.isClearRequired(), isTrue);

        // 墓碑激活期间，场景 B（EntryFormAbility 独立进程）无条件返回零数值脱敏空卡
        final OhosFormExtensionRenderResult sceneBUnderTombstone =
            await bridge.handleFormExtensionRenderOrEvent(
          formId: '1001',
          navigationKind: 'month',
          delta: -1,
        );
        expect(sceneBUnderTombstone.renderedEmptyTombstoneCard, isTrue);
        expect(
          sceneBUnderTombstone.renderedPayload['netAssetsText'],
          '¥ ••••',
        );

        // 墓碑激活期间，场景 A 推送新快照立即被拦截并尝试补偿
        final OhosSnapshotPushResult sceneABlocked =
            await bridge.pushDesensitizedSnapshot(<String, Object?>{
          'netAssetsText': '¥ 12,300.00',
        });
        expect(
          sceneABlocked.status,
          OhosSnapshotPushStatus.blockedByClearRequiredTombstone,
        );

        // ── 故障注入 ②：锁释放后，3 张卡片中 1001 成功、1002 报 16501001（已卸载）、1003 IPC 抛异常 ──
        driver.simulateFlockTimeout = false;
        driver.scriptedIpcOutcomes['1001'] = OhosFormIpcOutcome.succeeded;
        driver.scriptedIpcOutcomes['1002'] =
            OhosFormIpcOutcome.formNotExist16501001;
        driver.throwOnUpdateFormIds.add('1003');

        final OhosPurgeResult partialRes =
            await bridge.purgeLegacyAndEnsureEmpty();
        expect(partialRes.confirmedCleared, isFalse);
        // 23 键与 EL2 RdbStore 三表已物理清空，但 1003 未刷空，绝不可提前清 clearRequired=false！
        expect(partialRes.legacy23AllEmpty, isTrue);
        expect(partialRes.rdbThreeTablesEmpty, isTrue);
        expect(partialRes.clearRequired, isTrue);
        expect(partialRes.snapshotCaptured, isTrue);
        expect(partialRes.pendingFormIdsSnapshot, equals(<String>['1003']));
        expect(auditEvents, isEmpty);

        // 恢复 1003 IPC 并在切回前台/+200ms 补偿重试：三重回读全部通过，写入 WIDGET_WIPE_CONFIRMED
        driver.throwOnUpdateFormIds.remove('1003');
        final OhosPurgeResult? resumedRes =
            await bridge.onForegroundCompensate();
        expect(resumedRes, isNotNull);
        expect(resumedRes!.confirmedCleared, isTrue);
        expect(resumedRes.clearRequired, isFalse);
        expect(resumedRes.pendingFormIdsSnapshot, isEmpty);
        expect(resumedRes.wipeConfirmedLogged, isTrue);
        expect(auditEvents, contains(kOhosWidgetWipeConfirmedTag));
        expect(
          driver.deliveredFormPayloads['1003']!.last['state'],
          'loggedOutEmptyCard',
        );

        // 墓碑解除后，场景 A 正常推送预脱敏快照并递增 generation
        final int genBeforePush =
            (await bridge.readPendingMeta()).widgetGeneration;
        final OhosSnapshotPushResult pushOk =
            await bridge.pushDesensitizedSnapshot(<String, Object?>{
          'hideAmounts': false,
          'calendarYear': 2026,
          'calendarMonth': 12,
          'yearViewYear': 2026,
          'defaultOrderId': 501,
          'ordersPacked': '501|差旅报销单;502|团建垫付单',
          'monthIncomeText': '+¥ 8,000.00',
          'monthExpenseText': '-¥ 2,100.00',
          'netAssetsText': '¥ 56,000.00',
        });
        expect(pushOk.status, OhosSnapshotPushStatus.pushedAllForms);
        expect(
          (await bridge.readPendingMeta()).widgetGeneration,
          genBeforePush + 1,
        );

        // 验证场景 B（EntryFormAbility 翻月/翻年/切报销单）严格仅写 widget_cursors_v3，绝不触碰 widget_snapshot_v3！
        final int snapshotWritesBeforeCursor = driver.snapshotTableWriteCount;
        final Map<String, Object?>? snapshotBeforeCursor =
            await driver.readDesensitizedSnapshot();

        final OhosFormExtensionRenderResult monthShift =
            await bridge.handleFormExtensionRenderOrEvent(
          formId: '1001',
          navigationKind: 'month',
          delta: -1,
        );
        expect(monthShift.renderedEmptyTombstoneCard, isFalse);
        expect(monthShift.updatedCursor?.calendarMonth, 11);
        expect(monthShift.updatedCursor?.calendarYear, 2026);

        final OhosFormExtensionRenderResult orderShift =
            await bridge.handleFormExtensionRenderOrEvent(
          formId: '1001',
          navigationKind: 'order',
          delta: 1,
        );
        expect(orderShift.updatedCursor?.selectedOrderId, 502);
        expect(driver.snapshotTableWriteCount, snapshotWritesBeforeCursor);
        expect(
          await driver.readDesensitizedSnapshot(),
          equals(snapshotBeforeCursor),
        );
        expect(driver.rawCursorsTable['1001']?.calendarMonth, 11);
        expect(driver.rawCursorsTable['1001']?.selectedOrderId, 502);

        // 验证场景 B 遇锁争用超时亦立即降级返回脱敏空卡，零死锁等待
        driver.simulateFlockTimeout = true;
        final OhosFormExtensionRenderResult sceneBLockDegraded =
            await bridge.handleFormExtensionRenderOrEvent(
          formId: '1001',
          navigationKind: 'year',
          delta: -1,
        );
        expect(sceneBLockDegraded.lockTimedOutDegraded, isTrue);
        expect(sceneBLockDegraded.renderedEmptyTombstoneCard, isTrue);
      },
    );

    test(
      '故障注入 ③ (清理中途双切点 SIGKILL 强杀冷启动重入：墓碑刚置位崩溃 & 物理删 23 键后未调 updateForm 前崩溃零卡片漏刷)',
      () async {
        // ── 切点 3A：刚落盘 clearRequired = true 尚未获取锁即遭遇 SIGKILL ──
        final InMemoryOhosWidgetNativeDriver driverA =
            InMemoryOhosWidgetNativeDriver(
          initialLegacy23Prefs: <String, Object?>{
            for (final String k in kLegacyOhosWidget23Keys) k: 'v_$k',
            'formIds': '["2001","2002"]',
          },
          hostActiveFormIds: const <String>[],
        );
        bool crashedAtCutpointA = false;
        driverA.onAfterMutation = (String tag) {
          if (!crashedAtCutpointA && tag == 'ohos.writeClearRequired:true') {
            crashedAtCutpointA = true;
            throw StateError('SIGKILL_AFTER_TOMBSTONE_WRITE');
          }
        };
        final OhosDesktopSnapshotBridge bridgeA = OhosDesktopSnapshotBridge(
          driver: driverA,
          isOhosPlatformOverride: true,
        );
        await expectLater(
          bridgeA.purgeLegacyAndEnsureEmpty,
          throwsA(isA<StateError>()),
        );
        expect(await bridgeA.isClearRequired(), isTrue);

        // 冷启动重入：自动从仍完好的旧库采集 ['2001','2002']、刷空两张卡片并收敛解墓碑
        final OhosDesktopSnapshotBridge rebootBridgeA =
            OhosDesktopSnapshotBridge(
          driver: driverA,
          isOhosPlatformOverride: true,
        );
        final OhosPurgeResult recoveredA =
            await rebootBridgeA.purgeLegacyAndEnsureEmpty();
        expect(recoveredA.confirmedCleared, isTrue);
        expect(recoveredA.clearRequired, isFalse);
        expect(driverA.deliveredFormPayloads.keys, containsAll(<String>['2001', '2002']));

        // ── 切点 3B：已物理删空 23 键（旧 formIds 现已为 null），但在调 updateForm IPC 前遭遇 SIGKILL ──
        // 【核心红线验证】重启后绝不可把已删空的旧库 formIds 当成“无在册卡片”，必须依靠删前持久化的 pendingFormIdsSnapshot 刷空全部卡片！
        final InMemoryOhosWidgetNativeDriver driverB =
            InMemoryOhosWidgetNativeDriver(
          initialLegacy23Prefs: <String, Object?>{
            for (final String k in kLegacyOhosWidget23Keys) k: 'v_$k',
            'formIds': '["3001","3002"]',
          },
          hostActiveFormIds: const <String>[],
        );
        bool crashedAfter23Deleted = false;
        driverB.onAfterMutation = (String tag) {
          if (!crashedAfter23Deleted && tag == 'ohos.deleteLegacy23Preferences') {
            crashedAfter23Deleted = true;
            throw StateError('SIGKILL_AFTER_23_KEYS_DELETED_BEFORE_IPC');
          }
        };
        final OhosDesktopSnapshotBridge bridgeB = OhosDesktopSnapshotBridge(
          driver: driverB,
          isOhosPlatformOverride: true,
        );
        await expectLater(
          bridgeB.purgeLegacyAndEnsureEmpty,
          throwsA(isA<StateError>()),
        );
        // 此时 23 键已被彻底删除（formIds == null），锁已在 finally 中释放，且尚未向 3001/3002 发过任何 IPC
        expect(driverB.rawLegacyPrefs['formIds'], isNull);
        expect(driverB.isFlockHeld, isFalse);
        expect(driverB.deliveredFormPayloads, isEmpty);
        expect(await bridgeB.isClearRequired(), isTrue);

        // 冷启动重入：依靠删前落盘的 pendingFormIdsSnapshot 精确补刷 3001 与 3002 脱敏空卡并记录 WIDGET_WIPE_CONFIRMED
        final OhosDesktopSnapshotBridge rebootBridgeB =
            OhosDesktopSnapshotBridge(
          driver: driverB,
          isOhosPlatformOverride: true,
        );
        final OhosPurgeResult recoveredB =
            await rebootBridgeB.purgeLegacyAndEnsureEmpty();
        expect(recoveredB.confirmedCleared, isTrue);
        expect(recoveredB.clearRequired, isFalse);
        expect(recoveredB.wipeConfirmedLogged, isTrue);
        expect(
          driverB.deliveredFormPayloads.keys,
          containsAll(<String>['3001', '3002']),
        );
        expect(
          driverB.deliveredFormPayloads['3001']!.single['state'],
          'loggedOutEmptyCard',
        );
        expect(
          driverB.deliveredFormPayloads['3002']!.single['state'],
          'loggedOutEmptyCard',
        );
      },
    );

    test(
      '原生宿主静态源码审计：ohos/entry/src/main/ets/**/*.ets 零 userToken、零 @ohos.net.http、EL2 RdbStore 三表与三端配置冻结',
      () {
        final Directory etsRoot = Directory('ohos/entry/src/main/ets');
        expect(etsRoot.existsSync(), isTrue);
        final List<File> etsFiles = etsRoot
            .listSync(recursive: true)
            .whereType<File>()
            .where((File f) => f.path.endsWith('.ets'))
            .toList(growable: false);
        expect(etsFiles, isNotEmpty);

        for (final File f in etsFiles) {
          final String src = f.readAsStringSync();
          expect(
            src.contains('userToken'),
            isFalse,
            reason: '${f.path} 严禁残留旧版 flutter.userToken 明文凭证读取',
          );
          expect(
            src.contains('@ohos.net.http') || src.contains('createHttp'),
            isFalse,
            reason: '${f.path} 严禁残留未钉扎 @ohos.net.http 跨进程直连请求',
          );
        }

        final String widgetStoreSrc = File(
          'ohos/entry/src/main/ets/widget/DesktopWidgetStore.ets',
        ).readAsStringSync();
        expect(widgetStoreSrc, contains('AreaMode.EL2'));
        expect(widgetStoreSrc, contains('widget_snapshot_v3'));
        expect(widgetStoreSrc, contains('widget_meta_v3'));
        expect(widgetStoreSrc, contains('widget_cursors_v3'));
        expect(widgetStoreSrc, contains('16501001'));
        expect(widgetStoreSrc, contains('WIDGET_WIPE_CONFIRMED'));

        final String ohosModuleJson =
            File('ohos/entry/src/main/module.json5').readAsStringSync();
        expect(ohosModuleJson, contains('"phone"'));
        expect(ohosModuleJson, contains('"tablet"'));
        expect(ohosModuleJson, contains('"2in1"'));

        final String androidGradle =
            File('android/app/build.gradle.kts').readAsStringSync();
        expect(androidGradle, contains('minSdk = 29'));
        expect(androidGradle, contains('targetSdk = 36'));

        final String androidManifest =
            File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
        expect(androidManifest, contains('android:allowBackup="false"'));
        expect(
          androidManifest,
          contains('android:fullBackupContent="false"'),
        );
      },
    );
  });

  // ===========================================================================
  // Suite 5: 全 6 组硬件姿态 Profile × 1.0x/3.0x × hideAmounts 零越界、>=44pt 热区、StableEditorHost 零断焦与 #16 双端点复核
  // ===========================================================================
  group('G-M5-04 & G-M5-05 (Suite 5) 全 6 姿态 × 1.0x/3.0x 终验横扫与 #16 include_policy 真实双端点复核', () {
    testWidgets(
      '#16 BusinessModalKind.includePolicy 真实连接钉扎 TLS 服务端精确调用 getIncludePolicy + getDisplayConfig',
      (WidgetTester tester) async {
        final _PinnedTlsMockServer server =
            await _runRealAsync(tester, _PinnedTlsMockServer.start);
        addTearDown(() async {
          await tester.runAsync(server.close);
        });
        server.excludeTransferFromExpense = true;
        server.excludeLoanFromExpense = false;
        server.includeUnconfirmed = true;
        server.displayConfigValue = 'false';

        final InMemorySecureVault vault = InMemorySecureVault();
        final TrustedCertFingerprintStore pinStore =
            TrustedCertFingerprintStore(secureVault: vault);
        await pinStore.savePinAndVerifyReadback(
          origin: server.origin,
          sha256Fingerprint: _kTestCertSha256,
        );
        final ActiveSessionVault sessionVault =
            ActiveSessionVault(secureVault: vault);
        await sessionVault.establishSession(
          serverId: server.origin.originId,
          serverBaseUrl: server.origin.originUrl,
          userId: 202,
          jwtToken: _buildJwtForUser(202),
        );
        final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
          ..establishAuthenticatedSession(
            serverId: server.origin.originId,
            userId: 202,
            username: 'lin_user',
          )
          ..switchActiveBookScope(
            groupId: 10,
            groupRole: GroupRole.owner,
            bookId: 100,
            baseCurrency: 'CNY',
          );
        final BusinessModalHostCubit modalHost = BusinessModalHostCubit();
        final TrustedServerClockTracker clock =
            TrustedServerClockTracker(monotonicMillisProvider: () => 1000);
        final TofuTlsHttpClientFactory tlsFactory =
            TofuTlsHttpClientFactory(pinStore: pinStore);
        final FortuneApiClient client = FortuneApiClient(
          origin: server.origin,
          tlsClientFactory: tlsFactory,
          activeSessionVault: sessionVault,
          outboxStore: ServerRevocationOutboxStore(
            secureVault: vault,
            tlsClientFactory: tlsFactory,
            clockTracker: clock,
          ),
          clockTracker: clock,
          scopeReader: scopeCubit,
        );
        final StatsInsightsCubit statsCubit = StatsInsightsCubit(
          apiService: StatsInsightsApiService(apiClientProvider: () => client),
          activeScopeCubit: scopeCubit,
          modalHostCubit: modalHost,
          autoLoadOnInit: false,
        );

        addTearDown(() async {
          await statsCubit.close();
          await modalHost.close();
          await scopeCubit.close();
          client.close(force: true);
          await sessionVault.dispose();
        });

        await _runRealAsync(tester, () async {
          await statsCubit.openIncludePolicyModal();
          return true;
        });

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<ActiveScopeCubit>.value(value: scopeCubit),
              BlocProvider<AmountMaskCubit>(create: (_) => AmountMaskCubit()),
              BlocProvider<BusinessModalHostCubit>.value(value: modalHost),
            ],
            child: MaterialApp(
              theme: buildFortuneThemeData(brightness: Brightness.light),
              home: Scaffold(
                body: Builder(
                  builder: (BuildContext ctx) {
                    return Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        const SizedBox.expand(),
                        BusinessModalDispatcher(
                          posture:
                              PostureMetrics.fromMediaQuery(MediaQuery.of(ctx)),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          server.requestsMatching('GET', '/fortune/include/getIncludePolicy'),
          hasLength(1),
        );
        expect(
          server.requestsMatching('GET', '/fortune/include/getDisplayConfig'),
          hasLength(1),
        );
        expect(
          find.byKey(const ValueKey<String>('modal_include_policy_root')),
          findsOneWidget,
        );
        expect(
          statsCubit.state.includePolicySnapshot.displayConfigRawString,
          'false',
        );
        expect(
          statsCubit.state.includePolicySnapshot.includeUnconfirmed,
          isTrue,
        );
      },
    );

    testWidgets(
      '全 6 组硬件姿态 Profile × 1.0x/3.0x × hideAmounts 遍历 View 1.4 / View 6.4 / #2 pwd_change：0 溢出、热区 >=44pt 且 StableEditorHost 0 断焦',
      (WidgetTester tester) async {
        final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
          ..establishAuthenticatedSession(
            serverId: 'https://127.0.0.1:8443',
            userId: 202,
            username: 'lin_user',
          )
          ..switchActiveBookScope(
            groupId: 10,
            groupRole: GroupRole.owner,
            bookId: 100,
            baseCurrency: 'CNY',
          );
        final AmountMaskCubit maskCubit = AmountMaskCubit(
          initialHideAmounts: true,
        );
        final BusinessModalHostCubit modalHost = BusinessModalHostCubit();
        final EditorControllerRegistry editorRegistry =
            EditorControllerRegistry();
        final AppPreferencesCubit appPrefsCubit = AppPreferencesCubit(
          amountMaskCubit: maskCubit,
        );

        addTearDown(() async {
          editorRegistry.dispose();
          await appPrefsCubit.close();
          await modalHost.close();
          await maskCubit.close();
          await scopeCubit.close();
        });

        final List<(String, Size, List<DisplayFeature>)> postures =
            <(String, Size, List<DisplayFeature>)>[
          ('phoneCompactPortrait', const Size(390, 844), const <DisplayFeature>[]),
          (
            'foldableTabletopHalfOpened',
            const Size(673, 841),
            const <DisplayFeature>[
              DisplayFeature(
                bounds: Rect.fromLTWH(0, 408, 673, 24),
                type: DisplayFeatureType.hinge,
                state: DisplayFeatureState.postureHalfOpened,
              ),
            ],
          ),
          (
            'foldableDualScreen',
            const Size(841, 673),
            const <DisplayFeature>[
              DisplayFeature(
                bounds: Rect.fromLTWH(408, 0, 24, 673),
                type: DisplayFeatureType.hinge,
                state: DisplayFeatureState.postureFlat,
              ),
            ],
          ),
          ('tabletDualPaneCompactRail', const Size(640, 716), const <DisplayFeature>[]),
          ('tabletDualPaneExpandedTree', const Size(820, 1180), const <DisplayFeature>[]),
          ('tabletThreeColumnWorkspace', const Size(1280, 832), const <DisplayFeature>[]),
        ];

        // 预写入记账算式并验证全程跨姿态切换零丢失
        editorRegistry.amountCtrl.value = const TextEditingValue(
          text: '128+64',
          selection: TextSelection.collapsed(offset: 6),
        );

        for (final double textScale in <double>[1.0, 3.0]) {
          for (final (String label, Size size, List<DisplayFeature> features)
              in postures) {
            await tester.binding.setSurfaceSize(size);
            await tester.pumpWidget(
              MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: TextScaler.linear(textScale),
                  displayFeatures: features,
                ),
                child: FortuneApp(
                  scaleOverride: HigTypographyScale(textScale),
                  activeScopeCubit: scopeCubit,
                  amountMaskCubit: maskCubit,
                  modalHostCubit: modalHost,
                  appPreferencesCubit: appPrefsCubit,
                  editorRegistry: editorRegistry,
                ),
              ),
            );
            await tester.pump();

            final AdaptivePostureShellState shellState =
                tester.state<AdaptivePostureShellState>(
              find.byType(AdaptivePostureShell),
            );

            // 切至 View 1.4 个人资料与账号注销工作台
            shellState.showSecondarySubView(
              ShellSecondarySubView.userProfileCenter,
            );
            await tester.pump();
            expect(
              tester.takeException(),
              isNull,
              reason: 'View 1.4 overflow at $label @ ${textScale}x',
            );

            // 校验可见 HigActionChip 热区严格 >= 44x44pt
            for (final Element el
                in find.byType(HigActionChip).evaluate().take(8)) {
              final RenderBox box = el.renderObject! as RenderBox;
              if (box.hasSize) {
                expect(
                  box.size.width,
                  greaterThanOrEqualTo(44.0 - 0.01),
                  reason: 'HigActionChip width < 44pt at $label @ ${textScale}x',
                );
                expect(
                  box.size.height,
                  greaterThanOrEqualTo(44.0 - 0.01),
                  reason:
                      'HigActionChip height < 44pt at $label @ ${textScale}x',
                );
              }
            }

            // 切至 View 6.4 全局偏好设置工作台
            shellState.showSecondarySubView(
              ShellSecondarySubView.globalPreferencesCenter,
            );
            await tester.pump();
            expect(
              tester.takeException(),
              isNull,
              reason: 'View 6.4 overflow at $label @ ${textScale}x',
            );

            // 打开 #2 pwd_change 模态弹窗并校验零溢出
            modalHost.openModal(
              BusinessModalKind.pwdChange,
              payload: const PasswordChangeModalPayload(
                passwordRsaTransportSupported: true,
              ),
            );
            await tester.pump();
            expect(
              tester.takeException(),
              isNull,
              reason: '#2 pwd_change overflow at $label @ ${textScale}x',
            );
            modalHost.closeModal();
            await tester.pump();

            // 断言 StableEditorHost 常驻算式与光标位置跨姿态 0 丢失
            expect(editorRegistry.amountCtrl.text, '128+64');
            expect(
              editorRegistry.amountCtrl.selection.baseOffset,
              6,
            );
          }
        }
        await tester.binding.setSurfaceSize(null);
      },
    );
  });
}

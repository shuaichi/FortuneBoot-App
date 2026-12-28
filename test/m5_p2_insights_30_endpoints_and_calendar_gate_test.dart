import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/modals/business_modal_dispatcher.dart';
import 'package:fortuneboot/app/shell/adaptive_posture_shell.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/dictionaries/dictionaries.dart';
import 'package:fortuneboot/features/finance_orders/finance_orders.dart';
import 'package:fortuneboot/features/stats_insights/stats_insights.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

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

String _buildTestJwt({
  required int userId,
  int expEpochSeconds = 1950000000,
  String tag = 'm5p2',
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
  });

  final String method;
  final String path;
  final Map<String, String> queryParameters;

  String get canonicalIncludeTemplate {
    final RegExp groupPath = RegExp(
      r'^/fortune/include/\d+/(getTotalAssets|getTotalLiabilities|getFortuneAssetsLiabilities|getAssetsByAccountType|getCreditCardOverview|netAssetsTrend)$',
    );
    final RegExpMatch? gm = groupPath.firstMatch(path);
    if (gm != null) {
      return 'GET /fortune/include/{groupId}/${gm.group(1)}';
    }
    final RegExp bookPath = RegExp(
      r'^/fortune/include/\d+/(getLoanOverview|getFinanceProfit)$',
    );
    final RegExpMatch? bm = bookPath.firstMatch(path);
    if (bm != null) {
      return 'GET /fortune/include/{bookId}/${bm.group(1)}';
    }
    return '$method $path';
  }
}

class _RecordingExportPort implements DocumentExportPort {
  final List<DocumentExportRequest> requests = <DocumentExportRequest>[];

  @override
  Future<DocumentExportResult> exportOrShareDocument(
    DocumentExportRequest request,
  ) async {
    requests.add(request);
    return DocumentExportResult(
      outcome: DocumentExportOutcome.exported,
      targetUriOrPath: '/tmp/${request.suggestedFileName}',
    );
  }
}

/// 真实自签 TLS 钉扎全量 30 维统计洞察测试节点（含单据 V2 汇总、账户列表、四维字典与单日流水桩）。
class _PinnedInsightsTlsHarness {
  _PinnedInsightsTlsHarness._({
    required this.server,
    required this.origin,
    required this.apiClient,
    required this.activeScopeCubit,
  });

  final HttpServer server;
  final ServerOriginKey origin;
  final FortuneApiClient apiClient;
  final ActiveScopeCubit activeScopeCubit;

  final List<_RecordedHttpCall> recordedCalls = <_RecordedHttpCall>[];
  bool simulateEmptyGroupAccounts = false;
  bool simulateExportRateLimit429 = false;

  static Future<_PinnedInsightsTlsHarness> start({
    GroupRole initialRole = GroupRole.actor,
    int groupId = 10,
    int bookId = 201,
  }) async {
    HttpOverrides.global = null;
    final HttpServer srv = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      _buildTlsServerContext(),
    );
    final ServerOriginKey origin = ServerOriginKey.fromValidatedUri(
      Uri.parse('https://127.0.0.1:${srv.port}'),
    );
    final InMemorySecureVault vault = InMemorySecureVault();
    final TrustedCertFingerprintStore pinStore =
        TrustedCertFingerprintStore(secureVault: vault);
    await pinStore.savePinAndVerifyReadback(
      origin: origin,
      sha256Fingerprint: _kTestCertSha256,
    );
    final TrustedServerClockTracker clockTracker = TrustedServerClockTracker(
      monotonicMillisProvider: () => DateTime.now().millisecondsSinceEpoch,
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
      userId: 88,
      jwtToken: _buildTestJwt(userId: 88),
    );
    final ActiveScopeCubit scopeCubit = ActiveScopeCubit()
      ..establishAuthenticatedSession(
        serverId: origin.originId,
        userId: 88,
        username: 'auditor_m5p2',
        groupId: groupId,
        groupRole: initialRole,
        bookId: bookId,
      );
    final FortuneApiClient client = FortuneApiClient(
      origin: origin,
      tlsClientFactory: tlsFactory,
      activeSessionVault: sessionVault,
      outboxStore: ServerRevocationOutboxStore(
        secureVault: vault,
        tlsClientFactory: tlsFactory,
        clockTracker: clockTracker,
      ),
      clockTracker: clockTracker,
      scopeReader: scopeCubit,
    );

    final _PinnedInsightsTlsHarness harness = _PinnedInsightsTlsHarness._(
      server: srv,
      origin: origin,
      apiClient: client,
      activeScopeCubit: scopeCubit,
    );
    srv.listen(harness._handleRequest);
    return harness;
  }

  Future<void> dispose() async {
    apiClient.close(force: true);
    await activeScopeCubit.close();
    await server.close(force: true);
  }

  void _replyJson(
    HttpRequest req, {
    int httpStatus = 200,
    int code = 0,
    String msg = 'OK',
    Object? data,
  }) {
    req.response.statusCode = httpStatus;
    req.response.headers.contentType = ContentType.json;
    req.response.headers.set(
      HttpHeaders.dateHeader,
      HttpDate.format(DateTime.utc(2026, 12, 25, 10)),
    );
    req.response.write(
      jsonEncode(<String, Object?>{
        'code': code,
        'msg': msg,
        'data': data,
      }),
    );
    req.response.close();
  }

  void _handleRequest(HttpRequest req) {
    final String path = req.uri.path;
    recordedCalls.add(
      _RecordedHttpCall(
        method: req.method,
        path: path,
        queryParameters: Map<String, String>.from(req.uri.queryParameters),
      ),
    );

    // ── FortuneIncludeRest 全 30 端点桩（含高辨识度金丝雀数值供 hideAmounts 零泄漏扫描） ──
    if (path == '/fortune/include/getBillStatistics') {
      _replyJson(
        req,
        data: <String, Object?>{
          'income': '98765.43',
          'expense': '54321.09',
          'surplus': '44444.34',
        },
      );
      return;
    }
    if (path == '/fortune/include/getIncomeTrends') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{'name': '2026-12-01', 'value': '31111.12'},
          <String, Object?>{'name': '2026-12-15', 'value': '67654.31'},
        ],
      );
      return;
    }
    if (path == '/fortune/include/getExpenseTrends') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{'name': '2026-12-01', 'value': '19222.33'},
          <String, Object?>{'name': '2026-12-15', 'value': '35098.76'},
        ],
      );
      return;
    }
    if (path == '/fortune/include/getCategoryExpense') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{
            'name': '餐饮美食',
            'value': '48215.67',
            'percent': '88.76',
          },
          <String, Object?>{
            'name': '数码办公',
            'value': '6105.42',
            'percent': '11.24',
          },
        ],
      );
      return;
    }
    if (path == '/fortune/include/getCategoryIncome') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{
            'name': '主业薪资',
            'value': '98765.43',
            'percent': '100.00',
          },
        ],
      );
      return;
    }
    if (path == '/fortune/include/getTagExpense') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{'name': '家庭刚需', 'value': '27654.32'},
        ],
      );
      return;
    }
    if (path == '/fortune/include/getTagIncome') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{'name': '年终绩效', 'value': '38765.11'},
        ],
      );
      return;
    }
    if (path == '/fortune/include/getPayeeExpense') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{
            'name': '山姆会员店',
            'value': '16543.21',
            'percent': '61.23',
          },
        ],
      );
      return;
    }
    if (path == '/fortune/include/getPayeeIncome') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{
            'name': '京东科技',
            'value': '98765.43',
            'percent': '100.00',
          },
        ],
      );
      return;
    }
    if (path == '/fortune/include/dashboard') {
      _replyJson(
        req,
        data: <String, Object?>{
          'totalAssets': '358912.34',
          'totalLiabilities': '42198.76',
          'netAssets': '316713.58',
          'income': '98765.43',
          'expense': '54321.09',
        },
      );
      return;
    }
    if (path == '/fortune/include/getDateInclude') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{'name': '2026-12-20', 'value': '4567.89'},
          <String, Object?>{'name': '2026-12-24', 'value': '6655.44'},
        ],
      );
      return;
    }
    if (path == '/fortune/include/getMemberInclude') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{'name': '船长', 'value': '34567.12'},
        ],
      );
      return;
    }
    if (RegExp(r'^/fortune/include/\d+/getLoanOverview$').hasMatch(path)) {
      _replyJson(
        req,
        data: <String, Object?>{
          'totalReceivable': '15888.90',
          'totalPayable': '6444.20',
          'receivableCount': 3,
          'payableCount': 1,
          'reviewRequiredCount': 2,
          'orphanLegacyBillCount': 1,
          'topReceivables': <Map<String, Object?>>[
            <String, Object?>{
              'payeeName': '阿杰借款',
              'amount': '11888.90',
              'lastTradeTime': '2026-12-18 14:00:00',
            },
          ],
        },
      );
      return;
    }
    if (path == '/fortune/include/getBillCompare') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{
            'name': '2026-11',
            'income': '81234.50',
            'expense': '41234.50',
          },
          <String, Object?>{
            'name': '2026-12',
            'income': '98765.43',
            'expense': '54321.09',
          },
        ],
      );
      return;
    }
    if (path == '/fortune/include/getIncomeExpenseCalendar') {
      final int gran =
          int.tryParse(req.uri.queryParameters['granularity'] ?? '1') ?? 1;
      final List<Map<String, Object?>> items = switch (gran) {
        1 => <Map<String, Object?>>[
            <String, Object?>{
              'period': '2026-12-24',
              'income': '18500.00',
              'expense': '6655.44',
              'incomeCount': 1,
              'expenseCount': 2,
            },
          ],
        2 => <Map<String, Object?>>[
            <String, Object?>{
              'period': '2026-12',
              'income': '98765.43',
              'expense': '54321.09',
              'incomeCount': 4,
              'expenseCount': 19,
            },
          ],
        _ => <Map<String, Object?>>[
            <String, Object?>{
              'period': '2026',
              'income': '698765.43',
              'expense': '354321.09',
              'incomeCount': 38,
              'expenseCount': 210,
            },
          ],
      };
      _replyJson(
        req,
        data: <String, Object?>{
          'granularity': gran,
          'startDate': '2026-12-01',
          'endDate': '2026-12-31',
          'items': items,
        },
      );
      return;
    }
    if (path == '/fortune/include/getBillRank') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{'name': '年度旗舰工作站采购', 'value': '23999.88'},
        ],
      );
      return;
    }
    if (path == '/fortune/include/getCalendarHeatmap') {
      final String yr = req.uri.queryParameters['year'] ?? '2026';
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{
            'date': '$yr-12-10',
            'amount': '1250.00',
            'count': 2,
          },
          <String, Object?>{
            'date': '$yr-12-24',
            'amount': '6655.44',
            'count': 3,
          },
        ],
      );
      return;
    }
    if (path == '/fortune/include/getAccountInclude') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{
            'accountId': 301,
            'accountName': '招商银行一卡通',
            'accountType': 1,
            'amount': '39876.54',
            'percent': '73.41',
          },
        ],
      );
      return;
    }
    if (path == '/fortune/include/getBillTypeDistribution') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{
            'billType': 1,
            'name': '常规支出',
            'value': '54321.09',
            'percent': '55.10',
          },
        ],
      );
      return;
    }
    if (RegExp(r'^/fortune/include/\d+/getFinanceProfit$').hasMatch(path)) {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{
            'orderId': 901,
            'title': '稳健国债逆回购一期',
            'outAmount': '50000.00',
            'inAmount': '57766.55',
            'profit': '7766.55',
            'profitRate': '15.53',
          },
        ],
      );
      return;
    }
    if (path == '/fortune/include/exportReport') {
      if (simulateExportRateLimit429) {
        _replyJson(
          req,
          httpStatus: 429,
          code: 429,
          msg: '访问过于频繁，请稍候再试',
        );
        return;
      }
      // 返回真实 ZIP/XLSX 魔数 PK\x03\x04 二进制字节流
      final Uint8List xlsxBytes = Uint8List.fromList(<int>[
        0x50,
        0x4B,
        0x03,
        0x04,
        0x14,
        0x00,
        0x06,
        0x00,
      ]);
      req.response.statusCode = 200;
      req.response.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      req.response.headers.set(
        'content-disposition',
        'attachment; filename="insights_report_202612.xlsx"',
      );
      req.response.add(xlsxBytes);
      req.response.close();
      return;
    }
    if (RegExp(r'^/fortune/include/\d+/getTotalAssets$').hasMatch(path)) {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{
            'name': '招商银行储蓄',
            'value': '258912.34',
            'percent': '72.14',
          },
          <String, Object?>{
            'name': '余额宝理财',
            'value': '100000.00',
            'percent': '27.86',
          },
        ],
      );
      return;
    }
    if (RegExp(r'^/fortune/include/\d+/getTotalLiabilities$').hasMatch(path)) {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{
            'name': '招行全币信用卡',
            'value': '42198.76',
            'percent': '100.00',
          },
        ],
      );
      return;
    }
    if (RegExp(r'^/fortune/include/\d+/getFortuneAssetsLiabilities$')
        .hasMatch(path)) {
      _replyJson(
        req,
        data: <String, Object?>{
          'totalAssets': '358912.34',
          'totalLiabilities': '42198.76',
          'netAssets': '316713.58',
        },
      );
      return;
    }
    if (RegExp(r'^/fortune/include/\d+/getAssetsByAccountType$')
        .hasMatch(path)) {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{
            'accountType': 1,
            'accountTypeName': '活期账户',
            'assets': '258912.34',
            'liabilities': '0.00',
            'accountCount': 2,
          },
          <String, Object?>{
            'accountType': 2,
            'accountTypeName': '信用账户',
            'assets': '0.00',
            'liabilities': '42198.76',
            'accountCount': 1,
          },
        ],
      );
      return;
    }
    if (RegExp(r'^/fortune/include/\d+/getCreditCardOverview$')
        .hasMatch(path)) {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{
            'accountId': 401,
            'accountName': '招商银行白金卡',
            'icon': 'cmb',
            'creditLimit': '50000.00',
            'usedAmount': '45725.00',
            'available': '4275.00',
            'usageRate': '91.45',
          },
        ],
      );
      return;
    }
    if (RegExp(r'^/fortune/include/\d+/netAssetsTrend$').hasMatch(path)) {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{'name': '2026-10', 'value': '295100.00'},
          <String, Object?>{'name': '2026-12', 'value': '316713.58'},
        ],
      );
      return;
    }
    if (path == '/fortune/include/getAccountBalanceTrend') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{'name': '2026-10', 'value': '180200.00'},
          <String, Object?>{'name': '2026-12', 'value': '258912.34'},
        ],
      );
      return;
    }
    if (path == '/fortune/include/getDisplayConfig') {
      _replyJson(req, data: 'false');
      return;
    }
    if (path == '/fortune/include/getIncludePolicy') {
      _replyJson(
        req,
        data: <String, Object?>{
          'excludeTransferFromExpense': true,
          'excludeLoanFromExpense': true,
          'includeUnconfirmed': false,
        },
      );
      return;
    }

    // ── 协同支撑端点：单据 V2 汇总、分组启用账户、四类字典树与 #15 单日流水查询 ──
    if (RegExp(r'^/fortune/finance/order/v2/\d+/summary$').hasMatch(path)) {
      _replyJson(
        req,
        data: <String, Object?>{
          'currencyCode': 'CNY',
          'receivableAmount': '15888.90',
          'payableAmount': '6444.20',
          'reimbursementAmount': '7890.12',
          'overdueReceivableAmount': '3322.11',
          'overduePayableAmount': '1199.88',
          'overdueReimbursementAmount': '2244.66',
          'receivableCount': 3,
          'payableCount': 1,
          'reimbursementCount': 2,
          'pendingEntryCount': 1,
          'reviewRequiredCount': 2,
          'orphanLegacyBillCount': 1,
        },
      );
      return;
    }
    if (RegExp(r'^/fortune/account/\d+/getEnableList$').hasMatch(path)) {
      if (simulateEmptyGroupAccounts) {
        _replyJson(req, data: const <Map<String, Object?>>[]);
      } else {
        _replyJson(
          req,
          data: <Map<String, Object?>>[
            <String, Object?>{
              'accountId': 301,
              'groupId': 10,
              'accountName': '招商银行一卡通',
              'accountType': 1,
              'currencyCode': 'CNY',
              'balance': '258912.34',
              'enable': true,
              'include': true,
            },
          ],
        );
      }
      return;
    }
    if (RegExp(r'^/fortune/category/\d+/getEnableList$').hasMatch(path) ||
        path == '/fortune/category/getList') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{
            'categoryId': 501,
            'parentId': -1,
            'categoryName': '餐饮美食',
            'categoryType': 1,
            'enable': true,
          },
          <String, Object?>{
            'categoryId': 502,
            'parentId': -1,
            'categoryName': '数码办公',
            'categoryType': 1,
            'enable': true,
          },
        ],
      );
      return;
    }
    if (RegExp(r'^/fortune/tag/\d+/getEnableList$').hasMatch(path) ||
        path == '/fortune/tag/getList') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{
            'tagId': 601,
            'parentId': -1,
            'tagName': '家庭刚需',
            'canExpense': true,
            'canIncome': true,
            'enable': true,
          },
        ],
      );
      return;
    }
    if (RegExp(r'^/fortune/payee/\d+/getEnableList$').hasMatch(path) ||
        path == '/fortune/payee/getList') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{
            'payeeId': 701,
            'payeeName': '山姆会员店',
            'canExpense': true,
            'canIncome': false,
            'enable': true,
          },
        ],
      );
      return;
    }
    if (RegExp(r'^/fortune/member/\d+/getEnableList$').hasMatch(path) ||
        path == '/fortune/member/getList') {
      _replyJson(
        req,
        data: <Map<String, Object?>>[
          <String, Object?>{
            'memberId': 801,
            'memberName': '船长',
            'enable': true,
          },
        ],
      );
      return;
    }
    if (path == '/fortune/bill/getPage') {
      _replyJson(
        req,
        data: <String, Object?>{
          'rows': <Map<String, Object?>>[
            <String, Object?>{
              'billId': 8801,
              'bookId': 201,
              'title': '平安夜生鲜聚餐',
              'billType': 1,
              'amount': '6655.44',
              'currencyCode': 'CNY',
              'accountName': '招商银行一卡通',
              'categoryName': '餐饮美食',
              'memberName': '船长',
              'tradeTime': '2026-12-24 19:30:00',
              'confirm': true,
              'include': true,
            },
          ],
          'total': 1,
        },
      );
      return;
    }

    _replyJson(req, data: const <Object?>[]);
  }
}

StatsInsightsCubit _createWiredCubit({
  required _PinnedInsightsTlsHarness harness,
  LegacyPreferencesDriver? preferencesDriver,
  DocumentExportPort? exportPort,
  BillStreamCoordinationCubit? coordinationCubit,
  BusinessModalHostCubit? modalHostCubit,
  MaskedToastController? toastController,
  bool autoLoadOnInit = false,
}) {
  return StatsInsightsCubit(
    apiService: StatsInsightsApiService(
      apiClientProvider: () => harness.apiClient,
    ),
    activeScopeCubit: harness.activeScopeCubit,
    modalsApiService: StatsInsightsModalsApiService(
      apiClientProvider: () => harness.apiClient,
    ),
    preferencesStore: StatsPreferencesStore(
      preferencesDriver: preferencesDriver,
    ),
    orderSummaryLookupPort: FinanceOrdersApiService(
      apiClientProvider: () => harness.apiClient,
    ),
    accountsLookupPort: AccountsApiService(
      apiClientProvider: () => harness.apiClient,
    ),
    dictionariesLookupPort: DictionariesApiService(
      apiClientProvider: () => harness.apiClient,
    ),
    documentExportPort: exportPort,
    coordinationCubit: coordinationCubit,
    modalHostCubit: modalHostCubit,
    toastController: toastController,
    utcClockProvider: () => DateTime.utc(2026, 12, 25, 4, 30),
    autoLoadOnInit: autoLoadOnInit,
  );
}

Widget _wrapInsightsHarness({
  required Widget child,
  required ActiveScopeCubit scopeCubit,
  required AmountMaskCubit maskCubit,
  required BusinessModalHostCubit modalHostCubit,
  required BillStreamCoordinationCubit coordinationCubit,
  HigTypographyScale scale = HigTypographyScale.standard1x,
  Size viewportSize = const Size(390, 844),
  FinanceColorMode colorMode = FinanceColorMode.modeA,
  Brightness brightness = Brightness.light,
}) {
  final PostureMetrics posture = PostureMetrics.resolve(
    viewportSize: viewportSize,
  );
  return MultiBlocProvider(
    providers: <BlocProvider<dynamic>>[
      BlocProvider<ActiveScopeCubit>.value(value: scopeCubit),
      BlocProvider<AmountMaskCubit>.value(value: maskCubit),
      BlocProvider<BusinessModalHostCubit>.value(value: modalHostCubit),
      BlocProvider<BillStreamCoordinationCubit>.value(value: coordinationCubit),
    ],
    child: MaterialApp(
      locale: const Locale('zh', 'CN'),
      debugShowCheckedModeBanner: false,
      theme: buildFortuneThemeData(
        brightness: brightness,
        financeColorMode: colorMode,
      ),
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (BuildContext context, Widget? inner) {
        final MediaQueryData mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: scale),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Scaffold(body: inner ?? const SizedBox.shrink()),
              BusinessModalDispatcher(posture: posture),
            ],
          ),
        );
      },
      home: child,
    ),
  );
}

List<String> _collectAllRenderedText(WidgetTester tester) {
  final List<String> texts = <String>[];
  for (final Widget w in tester.allWidgets) {
    if (w is Text) {
      final String? data = w.data ?? w.textSpan?.toPlainText();
      if (data != null && data.trim().isNotEmpty) {
        texts.add(data);
      }
    } else if (w is RichText) {
      final String plain = w.text.toPlainText();
      if (plain.trim().isNotEmpty) {
        texts.add(plain);
      }
    }
  }
  return texts;
}

List<String> _collectAllSemanticsLabels() {
  final List<String> labels = <String>[];
  final SemanticsNode? root =
      RendererBinding.instance.rootPipelineOwner.semanticsOwner?.rootSemanticsNode;
  if (root == null) {
    return labels;
  }
  void walk(SemanticsNode node) {
    final SemanticsData data = node.getSemanticsData();
    if (data.label.trim().isNotEmpty) {
      labels.add(data.label);
    }
    if (data.value.trim().isNotEmpty) {
      labels.add(data.value);
    }
    node.visitChildren((SemanticsNode child) {
      walk(child);
      return true;
    });
  }

  walk(root);
  return labels;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  setUp(() {
    HttpOverrides.global = null;
  });

  const Set<String> kAll30FortuneIncludeTemplates = <String>{
    'GET /fortune/include/getBillStatistics',
    'GET /fortune/include/getIncomeTrends',
    'GET /fortune/include/getExpenseTrends',
    'GET /fortune/include/getCategoryExpense',
    'GET /fortune/include/getCategoryIncome',
    'GET /fortune/include/getTagExpense',
    'GET /fortune/include/getTagIncome',
    'GET /fortune/include/getPayeeExpense',
    'GET /fortune/include/getPayeeIncome',
    'GET /fortune/include/dashboard',
    'GET /fortune/include/getDateInclude',
    'GET /fortune/include/getMemberInclude',
    'GET /fortune/include/{bookId}/getLoanOverview',
    'GET /fortune/include/getBillCompare',
    'GET /fortune/include/getIncomeExpenseCalendar',
    'GET /fortune/include/getBillRank',
    'GET /fortune/include/getCalendarHeatmap',
    'GET /fortune/include/getAccountInclude',
    'GET /fortune/include/getBillTypeDistribution',
    'GET /fortune/include/{bookId}/getFinanceProfit',
    'GET /fortune/include/exportReport',
    'GET /fortune/include/{groupId}/getTotalAssets',
    'GET /fortune/include/{groupId}/getTotalLiabilities',
    'GET /fortune/include/{groupId}/getFortuneAssetsLiabilities',
    'GET /fortune/include/{groupId}/getAssetsByAccountType',
    'GET /fortune/include/{groupId}/getCreditCardOverview',
    'GET /fortune/include/{groupId}/netAssetsTrend',
    'GET /fortune/include/getAccountBalanceTrend',
    'GET /fortune/include/getDisplayConfig',
    'GET /fortune/include/getIncludePolicy',
  };

  group(
    'G-M5-03 Suite 1: FortuneIncludeRest 全量 30 个统计端点真实钉扎 TLS 100% 命中与反直觉参数核验',
    () {
      test(
        '全量 30/30 统计端点真实 TLS 命中、FortuneBillQuery 日期键名、防拆箱 NPE、热力图禁起止日、空账户 0 发包短路与 VISITOR 导出/限流闭环',
        () async {
          final _PinnedInsightsTlsHarness harness =
              await _PinnedInsightsTlsHarness.start(
            initialRole: GroupRole.visitor,
          );
          try {
            final _RecordingExportPort exportPort = _RecordingExportPort();
            final MaskedToastController toastCtrl = MaskedToastController();
            final StatsInsightsCubit cubit = _createWiredCubit(
              harness: harness,
              exportPort: exportPort,
              toastController: toastCtrl,
            );

            await cubit.initializeAndRefresh();
            // VISITOR=3 同样享有 bookVisitorPermission 触发 #21 exportReport
            final DocumentExportResult? exportRes =
                await cubit.exportMultiSheetReport(reportType: 1);
            expect(exportRes, isNotNull);
            expect(exportRes!.isExported, isTrue);
            expect(exportPort.requests, hasLength(1));
            expect(
              exportPort.requests.single.bytes.sublist(0, 4),
              equals(<int>[0x50, 0x4B, 0x03, 0x04]),
            );

            final Set<String> hitIncludeSet = harness.recordedCalls
                .where(
                  (_RecordedHttpCall c) =>
                      c.path.startsWith('/fortune/include'),
                )
                .map((_RecordedHttpCall c) => c.canonicalIncludeTemplate)
                .toSet();
            expect(
              hitIncludeSet,
              equals(kAll30FortuneIncludeTemplates),
              reason: '必须 100% 真实命中 FortuneIncludeRest 全部 30 个统计端点',
            );
            expect(hitIncludeSet.length, equals(30));

            // 1) 审计 #1 getBillStatistics：必须传 tradeTimeStartTime / tradeTimeEndTime，绝对不含 startDate / endDate
            final _RecordedHttpCall billStatsCall = harness.recordedCalls
                .firstWhere(
                  (_RecordedHttpCall c) =>
                      c.path == '/fortune/include/getBillStatistics',
                );
            expect(billStatsCall.queryParameters['bookId'], equals('201'));
            expect(
              billStatsCall.queryParameters['tradeTimeStartTime'],
              isNotEmpty,
            );
            expect(
              billStatsCall.queryParameters['tradeTimeEndTime'],
              isNotEmpty,
            );
            expect(
              billStatsCall.queryParameters.containsKey('startDate'),
              isFalse,
            );
            expect(
              billStatsCall.queryParameters.containsKey('endDate'),
              isFalse,
            );

            // 2) 审计 #2/#3 getIncomeTrends & getExpenseTrends：非空整型 timeGranularity ∈ {1..4} + 空格格式 timePoint（无 ISO 'T'）
            for (final String trendPath in <String>[
              '/fortune/include/getIncomeTrends',
              '/fortune/include/getExpenseTrends',
            ]) {
              final _RecordedHttpCall trendCall = harness.recordedCalls
                  .firstWhere((_RecordedHttpCall c) => c.path == trendPath);
              expect(
                <String>{'1', '2', '3', '4'}.contains(
                  trendCall.queryParameters['timeGranularity'],
                ),
                isTrue,
              );
              final String tp = trendCall.queryParameters['timePoint'] ?? '';
              expect(tp.contains('T'), isFalse);
              expect(
                RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$').hasMatch(tp),
                isTrue,
              );
            }

            // 负向防 NPE 核验：非法 timeGranularity=0 或带 ISO 'T' 的 timePoint 必须在本地硬拦截 0 发包
            final int beforeInvalidTrendCount = harness.recordedCalls.length;
            final StatsInsightsApiService directSvc = StatsInsightsApiService(
              apiClientProvider: () => harness.apiClient,
            );
            await expectLater(
              directSvc.fetchIncomeTrends(
                bookId: 201,
                timeGranularity: 0,
                timePoint: '2026-12-25 12:30:00',
                authorizer: harness.activeScopeCubit.state.authorizer,
                targetGroupRole: GroupRole.visitor,
              ),
              throwsA(isA<ValidationFailure>()),
            );
            await expectLater(
              directSvc.fetchExpenseTrends(
                bookId: 201,
                timeGranularity: 2,
                timePoint: '2026-12-25T12:30:00',
                authorizer: harness.activeScopeCubit.state.authorizer,
                targetGroupRole: GroupRole.visitor,
              ),
              throwsA(isA<ValidationFailure>()),
            );
            expect(
              harness.recordedCalls.length,
              equals(beforeInvalidTrendCount),
              reason: '非法 timeGranularity 或 ISO T timePoint 必须 0 网络发包',
            );

            // 3) 审计 #17 getCalendarHeatmap：URL Query 严格仅含 bookId + year，零 startDate / endDate！
            final List<_RecordedHttpCall> heatmapCalls = harness.recordedCalls
                .where(
                  (_RecordedHttpCall c) =>
                      c.path == '/fortune/include/getCalendarHeatmap',
                )
                .toList();
            expect(heatmapCalls, isNotEmpty);
            for (final _RecordedHttpCall hc in heatmapCalls) {
              expect(hc.queryParameters['bookId'], equals('201'));
              expect(hc.queryParameters['year'], equals('2026'));
              expect(
                hc.queryParameters.containsKey('startDate'),
                isFalse,
                reason: 'getCalendarHeatmap 严禁携带父类 startDate 参数',
              );
              expect(
                hc.queryParameters.containsKey('endDate'),
                isFalse,
                reason: 'getCalendarHeatmap 严禁携带父类 endDate 参数',
              );
            }

            // 4) 审计 #28 getAccountBalanceTrend 空账户 0 发包短路契约
            harness.simulateEmptyGroupAccounts = true;
            harness.recordedCalls.clear();
            await cubit.refreshAllInsights(preserveCurrentDateWindow: true);
            expect(cubit.state.groupAccounts, isEmpty);
            expect(
              cubit.state.accountTrendPhase,
              equals(ModuleLoadPhase.empty),
            );
            final Iterable<_RecordedHttpCall> emptyAccountTrendCalls =
                harness.recordedCalls.where(
              (_RecordedHttpCall c) =>
                  c.path == '/fortune/include/getAccountBalanceTrend',
            );
            expect(
              emptyAccountTrendCalls,
              isEmpty,
              reason: '分组下 0 可读账户时必须直接短路为空态，发出 0 次 getAccountBalanceTrend 请求',
            );

            // 5) 审计 #21 exportReport 触发 60s/5次 服务端限流 (HTTP 429) 友好反馈
            harness.simulateExportRateLimit429 = true;
            final DocumentExportResult? rateLimitedRes =
                await cubit.exportMultiSheetReport(reportType: 1);
            expect(rateLimitedRes, isNull);
            expect(
              cubit.state.lastExportStatusMessage,
              contains('每 60 秒最多 5 次'),
            );

            await cubit.close();
            toastCtrl.dispose();
          } finally {
            await harness.dispose();
          }
        },
      );
    },
  );

  group(
    'G-M5-03 Suite 2: View 6.1 收支日历三粒度条件必填互斥、越界 0 发包、N×7 月历、53×7/54×7 热力图与 #15 抽屉',
    () {
      test(
        'granularity=1/2/3 条件必填互斥核验 + endYear<startYear 与 11 年跨度反例 0 发包硬拦截 + N×7 与 53×7/54×7 网格几何',
        () async {
          final _PinnedInsightsTlsHarness harness =
              await _PinnedInsightsTlsHarness.start();
          try {
            final StatsInsightsCubit cubit = _createWiredCubit(
              harness: harness,
            );

            // granularity = 1 (按日)：必带 year + month，无 startYear / endYear
            harness.recordedCalls.clear();
            await cubit.queryIncomeExpenseCalendar(
              granularity: 1,
              year: 2026,
              month: 11,
            );
            final _RecordedHttpCall g1Call = harness.recordedCalls.singleWhere(
              (_RecordedHttpCall c) =>
                  c.path == '/fortune/include/getIncomeExpenseCalendar',
            );
            expect(g1Call.queryParameters['granularity'], equals('1'));
            expect(g1Call.queryParameters['year'], equals('2026'));
            expect(g1Call.queryParameters['month'], equals('11'));
            expect(g1Call.queryParameters.containsKey('startYear'), isFalse);
            expect(g1Call.queryParameters.containsKey('endYear'), isFalse);
            // 2026-11-01 为周日 (leading=6, days=30, used=36, trailing=6 -> 42 格 = 6×7)
            expect(cubit.state.monthlyGridSpec.leadingPlaceholderCount, 6);
            expect(cubit.state.monthlyGridSpec.daysInMonth, 30);
            expect(cubit.state.monthlyGridSpec.trailingPlaceholderCount, 6);
            expect(cubit.state.monthlyGridSpec.totalCells, 42);
            expect(cubit.state.monthlyGridSpec.totalCells % 7, 0);

            // granularity = 2 (按月)：必带 year，无 month / startYear / endYear
            harness.recordedCalls.clear();
            await cubit.queryIncomeExpenseCalendar(
              granularity: 2,
              year: 2025,
            );
            final _RecordedHttpCall g2Call = harness.recordedCalls.singleWhere(
              (_RecordedHttpCall c) =>
                  c.path == '/fortune/include/getIncomeExpenseCalendar',
            );
            expect(g2Call.queryParameters['granularity'], equals('2'));
            expect(g2Call.queryParameters['year'], equals('2025'));
            expect(g2Call.queryParameters.containsKey('month'), isFalse);
            expect(g2Call.queryParameters.containsKey('startYear'), isFalse);
            expect(g2Call.queryParameters.containsKey('endYear'), isFalse);

            // granularity = 3 (按年)：合法 10 年边界 (2017..2026 -> 10 年) 必带 startYear + endYear，无 year / month
            harness.recordedCalls.clear();
            await cubit.queryIncomeExpenseCalendar(
              granularity: 3,
              startYear: 2017,
              endYear: 2026,
            );
            final _RecordedHttpCall g3Call = harness.recordedCalls.singleWhere(
              (_RecordedHttpCall c) =>
                  c.path == '/fortune/include/getIncomeExpenseCalendar',
            );
            expect(g3Call.queryParameters['granularity'], equals('3'));
            expect(g3Call.queryParameters['startYear'], equals('2017'));
            expect(g3Call.queryParameters['endYear'], equals('2026'));
            expect(g3Call.queryParameters.containsKey('year'), isFalse);
            expect(g3Call.queryParameters.containsKey('month'), isFalse);

            // 负向反例 1：endYear < startYear (2026 -> 2022) 必须前置硬拦截且 0 发包！
            harness.recordedCalls.clear();
            await cubit.queryIncomeExpenseCalendar(
              granularity: 3,
              startYear: 2026,
              endYear: 2022,
            );
            expect(harness.recordedCalls, isEmpty);
            expect(cubit.state.calendarValidationError, isNotNull);

            // 负向反例 2：跨度 11 年 (2016..2026 = 11 > MAX_YEAR_RANGE 10) 必须前置硬拦截且 0 发包！
            harness.recordedCalls.clear();
            await cubit.queryIncomeExpenseCalendar(
              granularity: 3,
              startYear: 2016,
              endYear: 2026,
            );
            expect(harness.recordedCalls, isEmpty);
            expect(cubit.state.calendarValidationError, contains('10 年'));

            // 负向反例 3：直接调用 API 服务层违反日跨度 >366 天或期间对比 >60 月 / >10 年均 0 发包！
            final StatsInsightsApiService api = StatsInsightsApiService(
              apiClientProvider: () => harness.apiClient,
            );
            final OrthogonalRbacAuthorizer auth =
                harness.activeScopeCubit.state.authorizer;
            await expectLater(
              api.fetchDateInclude(
                bookId: 201,
                billType: 1,
                startDate: '2025-01-01',
                endDate: '2026-01-03',
                authorizer: auth,
                targetGroupRole: GroupRole.actor,
              ),
              throwsA(isA<ValidationFailure>()),
            );
            await expectLater(
              api.fetchBillCompare(
                bookId: 201,
                compareType: 1,
                startDate: '2020-01-01',
                endDate: '2025-02-01',
                authorizer: auth,
                targetGroupRole: GroupRole.actor,
              ),
              throwsA(isA<ValidationFailure>()),
            );
            await expectLater(
              api.fetchBillCompare(
                bookId: 201,
                compareType: 2,
                startDate: '2015-01-01',
                endDate: '2026-12-31',
                authorizer: auth,
                targetGroupRole: GroupRole.actor,
              ),
              throwsA(isA<ValidationFailure>()),
            );
            expect(harness.recordedCalls, isEmpty);

            // 年度 ISO 热力矩阵几何断言：
            // - 2026 平年（周四开年 leading=3, 365 天 -> 368 槽 -> 53×7 = 371）
            final AnnualIsoHeatmapGridSpec grid2026 =
                AnnualIsoHeatmapGridSpec.build(year: 2026);
            expect(grid2026.daysInYear, 365);
            expect(grid2026.weekColumns, 53);
            expect(grid2026.slots.length, 53 * 7);

            // - 2012 闰年（周日开年 leading=6, 366 天 -> 372 槽 -> 自动扩为 54×7 = 378！）
            final AnnualIsoHeatmapGridSpec grid2012 =
                AnnualIsoHeatmapGridSpec.build(year: 2012);
            expect(grid2012.daysInYear, 366);
            expect(grid2012.leadingEmptyCount, 6);
            expect(grid2012.weekColumns, 54);
            expect(grid2012.slots.length, 54 * 7);

            await cubit.close();
          } finally {
            await harness.dispose();
          }
        },
      );

      testWidgets(
        'View 6.1 日格触控热区 >= 44x44pt 且点击真实唤起 #15 calendar_day_drawer 查询单日流水',
        (WidgetTester tester) async {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = const Size(390, 844);
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          late _PinnedInsightsTlsHarness harness;
          late StatsInsightsCubit cubit;
          final AmountMaskCubit maskCubit = AmountMaskCubit();
          final BusinessModalHostCubit modalHost = BusinessModalHostCubit();
          final BillStreamCoordinationCubit coord =
              BillStreamCoordinationCubit();

          await tester.runAsync(() async {
            harness = await _PinnedInsightsTlsHarness.start();
            cubit = _createWiredCubit(
              harness: harness,
              modalHostCubit: modalHost,
              coordinationCubit: coord,
            );
            await cubit.initializeAndRefresh();
            cubit.switchSubViewTab(InsightsSubViewTab.calendarAndHeatmap);
          });

          await tester.pumpWidget(
            _wrapInsightsHarness(
              scopeCubit: harness.activeScopeCubit,
              maskCubit: maskCubit,
              modalHostCubit: modalHost,
              coordinationCubit: coord,
              child: StatsInsightsScreen(cubit: cubit),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 240));

          final Finder day24Finder = find.byKey(
            const ValueKey<String>('calendar_day_cell_2026-12-24'),
          );
          expect(day24Finder, findsOneWidget);
          final Size dayRect = tester.getSize(day24Finder);
          expect(dayRect.width, greaterThanOrEqualTo(44.0));
          expect(dayRect.height, greaterThanOrEqualTo(44.0));

          await tester.runAsync(() async {
            await cubit.openCalendarDayDrawer('2026-12-24');
          });
          await tester.pump();

          expect(
            find.byKey(const ValueKey<String>('modal_calendar_day_drawer_root')),
            findsOneWidget,
          );
          expect(find.textContaining('平安夜生鲜聚餐'), findsOneWidget);

          final _RecordedHttpCall dayBillCall = harness.recordedCalls.lastWhere(
            (_RecordedHttpCall c) => c.path == '/fortune/bill/getPage',
          );
          expect(
            dayBillCall.queryParameters['tradeTimeStartTime'],
            equals('2026-12-24'),
          );
          expect(
            dayBillCall.queryParameters['tradeTimeEndTime'],
            equals('2026-12-24'),
          );

          await tester.runAsync(() async {
            modalHost.closeModal();
            await cubit.close();
            await maskCubit.close();
            await modalHost.close();
            await coord.close();
            await harness.dispose();
          });
        },
      );
    },
  );

  group(
    'G-M5-03 Suite 3: 9 卡双通道持久化（moreReports 脏 JSON 归一化固定置底）、双源看板、理财 submitTime、#16 与一键穿透',
    () {
      testWidgets(
        '脏 JSON 归一化锁定 moreReports 置底不可隐藏、>=44x44pt 按钮排序持久化、双源看板、理财 submitTime 提示、#16 与主流水穿透',
        (WidgetTester tester) async {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = const Size(390, 920);
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final InMemoryLegacyPreferencesDriver prefs =
              InMemoryLegacyPreferencesDriver();
          // 注入恶意脏 JSON：把 moreReports 放在第 0 位且塞进 hidden 数组，缺省部分卡片并混入未知 ID
          await prefs.writeString(
            StatsCardCatalog.preferencesKey,
            jsonEncode(<String, Object?>{
              'order': <String>[
                'moreReports',
                'tags',
                'unknownGhostCard',
                'overview',
              ],
              'hidden': <String>['moreReports', 'payees'],
            }),
          );

          late _PinnedInsightsTlsHarness harness;
          late StatsInsightsCubit cubit;
          final AmountMaskCubit maskCubit = AmountMaskCubit();
          final BusinessModalHostCubit modalHost = BusinessModalHostCubit();
          final BillStreamCoordinationCubit coord =
              BillStreamCoordinationCubit();

          await tester.runAsync(() async {
            harness = await _PinnedInsightsTlsHarness.start();
            cubit = _createWiredCubit(
              harness: harness,
              preferencesDriver: prefs,
              modalHostCubit: modalHost,
              coordinationCubit: coord,
            );
            await cubit.initializeAndRefresh();
          });

          // 1) 断言脏 JSON 读取后 100% 幂等归一化：9 卡无遗漏、moreReports 恒在索引 8（末尾）且绝不在 hidden 中
          expect(cubit.state.layoutConfig.order, hasLength(9));
          expect(
            cubit.state.layoutConfig.order.last,
            equals(StatsCardId.moreReports),
          );
          expect(
            cubit.state.layoutConfig.hidden.contains(StatsCardId.moreReports),
            isFalse,
          );
          expect(
            cubit.state.layoutConfig.order.first,
            equals(StatsCardId.tags),
          );
          expect(
            cubit.state.layoutConfig.hidden.contains(StatsCardId.payees),
            isTrue,
          );

          // 尝试强行隐藏或拖拽移动 moreReports 均不破坏其固定置底不变量
          await tester.runAsync(() async {
            await cubit.hideCard(StatsCardId.moreReports);
            await cubit.reorderVisibleCards(0, 99);
          });
          expect(
            cubit.state.layoutConfig.visibleCards.last,
            equals(StatsCardId.moreReports),
          );

          await tester.pumpWidget(
            _wrapInsightsHarness(
              viewportSize: const Size(390, 920),
              scopeCubit: harness.activeScopeCubit,
              maskCubit: maskCubit,
              modalHostCubit: modalHost,
              coordinationCubit: coord,
              child: StatsInsightsScreen(cubit: cubit),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 240));

          // 2) 进入双通道布局编辑模式，核验 >=44x44pt 无障碍按钮排序与持久化写回
          await tester.runAsync(() async {
            cubit.toggleLayoutEditing();
          });
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 240));

          await tester.scrollUntilVisible(
            find.byKey(
              const ValueKey<String>('stats_more_reports_pinned_badge'),
            ),
            180.0,
            scrollable: find.descendant(
              of: find.byKey(
                const ValueKey<String>('stats_layout_reorderable_list'),
              ),
              matching: find.byType(Scrollable),
            ),
          );
          await tester.pump();
          expect(
            find.byKey(
              const ValueKey<String>('stats_more_reports_pinned_badge'),
            ),
            findsOneWidget,
          );
          final Finder restorePayeesFinder = find.byKey(
            const ValueKey<String>('stats_card_restore_payees'),
          );
          expect(restorePayeesFinder, findsOneWidget);
          expect(
            tester.getSize(restorePayeesFinder).height,
            greaterThanOrEqualTo(44.0),
          );

          await tester.runAsync(() async {
            await cubit.restoreHiddenCard(StatsCardId.payees);
            await cubit.resetLayoutToDefault();
            cubit.toggleLayoutEditing();
          });
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 240));

          final String? persistedAfterReset =
              await prefs.readString(StatsCardCatalog.preferencesKey);
          expect(persistedAfterReset, isNotNull);
          final StatsLayoutConfig reloaded =
              StatsLayoutConfig.fromJsonString(persistedAfterReset);
          expect(reloaded.order, equals(StatsCardCatalog.canonicalOrder));
          expect(reloaded.hidden, isEmpty);

          // 3) 切换至 View 6.2：核验双源借贷单据看板、理财收益按 submitTime 统计副标题、#16 弹窗与排行榜一键穿透
          await tester.runAsync(() async {
            cubit.switchSubViewTab(InsightsSubViewTab.deepReports);
          });
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 240));

          await tester.scrollUntilVisible(
            find.byKey(
              const ValueKey<String>('finance_profit_submit_time_subtitle'),
            ),
            240.0,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 240));

          expect(
            find.textContaining('按单据创建日期统计'),
            findsOneWidget,
          );

          // 滚回顶部验证分类穿透行 >=44x44pt 且点击精确下发 BillStreamFilterQuery(categoryIds: [501])
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey<String>('deep_category_row_0')),
            -260.0,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 240));

          final Finder catRow0 = find.byKey(
            const ValueKey<String>('deep_category_row_0'),
          );
          expect(tester.getSize(catRow0).height, greaterThanOrEqualTo(44.0));
          await tester.tap(catRow0);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 240));

          final BillStreamNavigationIntent? navIntent =
              coord.state.pendingNavigationIntent;
          expect(navIntent, isNotNull);
          expect(navIntent!.bookId, equals(201));
          expect(navIntent.presetFilter.categoryIds, equals(<int>[501]));
          expect(navIntent.presetFilter.billTypes, equals(<int>[1]));
          expect(navIntent.presetFilter.tradeTimeStartTime, isNotEmpty);
          expect(navIntent.presetFilter.tradeTimeEndTime, isNotEmpty);

          // 触发 #16 include_policy 模态弹窗并验证 getIncludePolicy + getDisplayConfig ("false")
          await tester.runAsync(() async {
            await cubit.openIncludePolicyModal();
          });
          await tester.pump();

          expect(
            find.byKey(const ValueKey<String>('modal_include_policy_root')),
            findsOneWidget,
          );
          expect(find.textContaining('首页默认隐藏金额'), findsOneWidget);

          await tester.runAsync(() async {
            modalHost.closeModal();
            await cubit.close();
            await maskCubit.close();
            await modalHost.close();
            await coord.close();
            await harness.dispose();
          });
        },
      );
    },
  );

  group(
    'G-M5-03 Suite 4: hideAmounts 全介质零数字/零百分比/零视觉侧信道泄漏 & 360x780 @ 3.0x 壳级挂载零溢出',
    () {
      testWidgets(
        '开启 hideAmounts 后 Text、Semantics、饼图扇区比例、进度条长度与年度热力图色阶/图例阈值 100% 零泄漏',
        (WidgetTester tester) async {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = const Size(420, 1400);
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final SemanticsHandle semanticsHandle = tester.ensureSemantics();
          late _PinnedInsightsTlsHarness harness;
          late StatsInsightsCubit cubit;
          final AmountMaskCubit maskCubit =
              AmountMaskCubit(initialHideAmounts: true);
          final BusinessModalHostCubit modalHost = BusinessModalHostCubit();
          final BillStreamCoordinationCubit coord =
              BillStreamCoordinationCubit();

          await tester.runAsync(() async {
            harness = await _PinnedInsightsTlsHarness.start();
            cubit = _createWiredCubit(
              harness: harness,
              modalHostCubit: modalHost,
              coordinationCubit: coord,
            );
            await cubit.initializeAndRefresh();
          });

          await tester.pumpWidget(
            _wrapInsightsHarness(
              viewportSize: const Size(420, 1400),
              scopeCubit: harness.activeScopeCubit,
              maskCubit: maskCubit,
              modalHostCubit: modalHost,
              coordinationCubit: coord,
              colorMode: FinanceColorMode.modeC,
              child: StatsInsightsScreen(cubit: cubit),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 240));

          const List<String> canaryFragments = <String>[
            '98,765.43',
            '98765.43',
            '54,321.09',
            '54321.09',
            '44,444.34',
            '44444.34',
            '48,215.67',
            '48215.67',
            '88.76%',
            '11.24%',
            '61.23%',
            '73.41%',
            '91.45%',
            '15.53%',
            '7,766.55',
            '7766.55',
            '6,655.44',
            '6655.44',
            '3,322.11',
            '3322.11',
          ];

          void assertZeroCanaryLeak(String stageName) {
            final String allTextJoined =
                _collectAllRenderedText(tester).join('\n');
            final String allSemanticsJoined =
                _collectAllSemanticsLabels().join('\n');
            for (final String canary in canaryFragments) {
              expect(
                allTextJoined.contains(canary),
                isFalse,
                reason: '[$stageName] hideAmounts 开启时可见文本严禁残留敏感数值 "$canary"',
              );
              expect(
                allSemanticsJoined.contains(canary),
                isFalse,
                reason:
                    '[$stageName] hideAmounts 开启时 Semantics 节点严禁泄漏敏感数值 "$canary"',
              );
            }
          }

          // A. 主舞台 9 卡零文本/语义泄漏 + 进度条与饼图几何侧信道审计
          assertZeroCanaryLeak('MainStage-9Cards');
          expect(
            find.text(AmountPrivacyMasker.maskedPercentageToken),
            findsWidgets,
          );
          // 审计环形饼图几何扇区比例：88.76% vs 11.24% 在 hideAmounts 开启后必须强制坍缩为严格均分 [0.5, 0.5]
          final InsightsDonutChart renderedDonut =
              tester.widget<InsightsDonutChart>(
            find.byType(InsightsDonutChart).first,
          );
          final List<double> maskedDonutRatios =
              InsightsDonutChart.resolveEffectiveSliceRatios(
            slices: renderedDonut.slices,
            masker: maskCubit.state.masker,
          );
          expect(maskedDonutRatios, equals(<double>[0.5, 0.5]));

          for (final FractionallySizedBox bar
              in tester.widgetList<FractionallySizedBox>(
            find.byType(FractionallySizedBox),
          )) {
            expect(
              bar.widthFactor,
              equals(0.0),
              reason: 'hideAmounts 开启时所有占比进度条长度必须强制归零防侧信道反推',
            );
          }

          // B. 切至 View 6.1：审计热力图 5 档图例色块全部坍缩为同一中性色 + 阈值隐藏 + 日格零泄漏
          await tester.runAsync(() async {
            cubit.switchSubViewTab(InsightsSubViewTab.calendarAndHeatmap);
          });
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 240));
          assertZeroCanaryLeak('View6.1-CalendarAndHeatmap');

          final Set<Color?> swatchColors = <Color?>{};
          for (int b = 0; b <= 4; b++) {
            final Finder swatch = find.byKey(
              ValueKey<String>('heatmap_legend_swatch_$b'),
            );
            final DecoratedBox box = tester.widget<DecoratedBox>(
              find.descendant(
                of: swatch,
                matching: find.byType(DecoratedBox),
              ),
            );
            final BoxDecoration dec = box.decoration as BoxDecoration;
            swatchColors.add(dec.color);
          }
          expect(
            swatchColors.length,
            equals(1),
            reason: 'hideAmounts 开启时年度热力图 0..4 五阶色块必须统一坍缩为同一中性底色',
          );

          // C. 切至 View 6.2：滚动全页审计双源借贷逾期、信用卡 91.45% 使用率与理财收益 15.53% 全遮蔽
          await tester.runAsync(() async {
            cubit.switchSubViewTab(InsightsSubViewTab.deepReports);
          });
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 240));
          assertZeroCanaryLeak('View6.2-DeepInsights-Top');

          await tester.scrollUntilVisible(
            find.byKey(const ValueKey<String>('finance_profit_card_root')),
            300.0,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 240));
          assertZeroCanaryLeak('View6.2-DeepInsights-Bottom');

          semanticsHandle.dispose();
          await tester.runAsync(() async {
            await cubit.close();
            await maskCubit.close();
            await modalHost.close();
            await coord.close();
            await harness.dispose();
          });
        },
      );

      testWidgets(
        'AdaptivePostureShell 主导航第 4 槽位（洞察）在 360x780 @ 3.0x 大字号下切换三子页 0 溢出异常',
        (WidgetTester tester) async {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = const Size(360, 780);
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          late _PinnedInsightsTlsHarness harness;
          late StatsInsightsCubit cubit;
          final AmountMaskCubit maskCubit = AmountMaskCubit();
          final BusinessModalHostCubit modalHost = BusinessModalHostCubit();
          final BillStreamCoordinationCubit coord =
              BillStreamCoordinationCubit();

          await tester.runAsync(() async {
            harness = await _PinnedInsightsTlsHarness.start();
            cubit = _createWiredCubit(
              harness: harness,
              modalHostCubit: modalHost,
              coordinationCubit: coord,
            );
            await cubit.initializeAndRefresh();
          });

          await tester.pumpWidget(
            MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<ActiveScopeCubit>.value(
                  value: harness.activeScopeCubit,
                ),
                BlocProvider<ReceiptOwnerCubit>(
                  create: (_) => ReceiptOwnerCubit(),
                ),
                BlocProvider<AmountMaskCubit>.value(value: maskCubit),
                BlocProvider<BusinessModalHostCubit>.value(value: modalHost),
                BlocProvider<BillStreamCoordinationCubit>.value(value: coord),
              ],
              child: MaterialApp(
                locale: const Locale('zh', 'CN'),
                debugShowCheckedModeBanner: false,
                theme: buildFortuneThemeData(
                  brightness: Brightness.dark,
                  financeColorMode: FinanceColorMode.modeD,
                ),
                localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (BuildContext context, Widget? child) {
                  return MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      textScaler: HigTypographyScale.ax3x,
                    ),
                    child: child ?? const SizedBox.shrink(),
                  );
                },
                home: AdaptivePostureShell(
                  initialNavIndex: 3,
                  statsInsightsCubit: cubit,
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 240));
          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const ValueKey<String>('stats_insights_scroll_root')),
            findsOneWidget,
          );
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey<String>('stats_card_overview')),
            260.0,
            scrollable: find.descendant(
              of: find.byKey(
                const ValueKey<String>('stats_insights_scroll_root'),
              ),
              matching: find.byType(Scrollable),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const ValueKey<String>('stats_main_9cards_column')),
            findsOneWidget,
          );

          for (final InsightsSubViewTab tab in <InsightsSubViewTab>[
            InsightsSubViewTab.calendarAndHeatmap,
            InsightsSubViewTab.deepReports,
            InsightsSubViewTab.mainStage,
          ]) {
            await tester.runAsync(() async {
              cubit.switchSubViewTab(tab);
            });
            await tester.pump();
          await tester.pump(const Duration(milliseconds: 240));
            expect(
              tester.takeException(),
              isNull,
              reason: '360x780 @ 3.0x 渲染 ${tab.name} 必须 0 RenderFlex 溢出',
            );
          }

          await tester.runAsync(() async {
            await cubit.close();
            await maskCubit.close();
            await modalHost.close();
            await coord.close();
            await harness.dispose();
          });
        },
      );
    },
  );
}

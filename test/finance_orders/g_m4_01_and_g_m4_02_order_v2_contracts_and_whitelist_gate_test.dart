import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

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
import 'package:fortuneboot/features/currencies/currencies.dart';
import 'package:fortuneboot/features/dictionaries/dictionaries.dart';
import 'package:fortuneboot/features/finance_orders/finance_orders.dart';
import 'package:fortuneboot/features/quick_add/quick_add.dart';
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
  String tag = 'm4p1',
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

class _RecordedOrderWireCall {
  const _RecordedOrderWireCall({
    required this.method,
    required this.path,
    required this.queryParameters,
    required this.headers,
    required this.rawBodyBytes,
    this.jsonBody,
    this.multipartDataJson,
  });

  final String method;
  final String path;
  final Map<String, String> queryParameters;
  final Map<String, String> headers;
  final Uint8List rawBodyBytes;
  final Map<String, Object?>? jsonBody;
  final Map<String, Object?>? multipartDataJson;

  bool get isWriteMutation =>
      method == 'POST' ||
      method == 'PUT' ||
      method == 'PATCH' ||
      method == 'DELETE';
}

Map<String, Object?>? _extractMultipartDataJson(
  Uint8List rawBytes,
  String contentType,
) {
  final RegExp boundaryMatch = RegExp(
    'boundary=(?:"([^"]+)"|([^;\\s]+))',
    caseSensitive: false,
  );
  final RegExpMatch? m = boundaryMatch.firstMatch(contentType);
  if (m == null) {
    return null;
  }
  final String boundary = (m.group(1) ?? m.group(2) ?? '').trim();
  final String text = utf8.decode(rawBytes, allowMalformed: true);
  final List<String> segments = text.split('--$boundary');
  for (final String seg in segments) {
    if (seg.contains('name="data"')) {
      final int splitIdx = seg.indexOf('\r\n\r\n');
      if (splitIdx > 0) {
        final String jsonPart = seg.substring(splitIdx + 4).trim();
        final Object? decoded = jsonDecode(jsonPart);
        if (decoded is Map) {
          return decoded.map(
            (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
          );
        }
      }
    }
  }
  return null;
}

class _MemoryDocumentExportPort implements DocumentExportPort {
  final List<DocumentExportRequest> exportedRequests =
      <DocumentExportRequest>[];

  @override
  Future<DocumentExportResult> exportOrShareDocument(
    DocumentExportRequest request,
  ) async {
    exportedRequests.add(request);
    return DocumentExportResult(
      outcome: DocumentExportOutcome.exported,
      targetUriOrPath: '/tmp/${request.suggestedFileName}',
    );
  }
}

/// 真实 `HttpServer.bindSecure` + 256-bit 钉扎证书的单据 V2 全 15 端点有状态契约测试桩。
class _OrderV2TlsHarness {
  _OrderV2TlsHarness._({
    required this.server,
    required this.apiClient,
    required this.activeScopeCubit,
    required this.receiptOwnerCubit,
    required this.amountMaskCubit,
    required this.modalHostCubit,
    required this.coordinationCubit,
    required this.toastController,
    required this.exportPort,
    required this.financeOrdersApiService,
    required this.financeOrdersCubit,
    required this.quickAddCubit,
  });

  final HttpServer server;
  final FortuneApiClient apiClient;
  final ActiveScopeCubit activeScopeCubit;
  final ReceiptOwnerCubit receiptOwnerCubit;
  final AmountMaskCubit amountMaskCubit;
  final BusinessModalHostCubit modalHostCubit;
  final BillStreamCoordinationCubit coordinationCubit;
  final MaskedToastController toastController;
  final _MemoryDocumentExportPort exportPort;
  final FinanceOrdersApiService financeOrdersApiService;
  final FinanceOrdersCubit financeOrdersCubit;
  final QuickAddCubit quickAddCubit;

  final List<_RecordedOrderWireCall> recordedCalls = <_RecordedOrderWireCall>[];
  int _nextOrderId = 7100;
  int _nextBillId = 9500;

  final Map<int, Map<String, Object?>> ordersById =
      <int, Map<String, Object?>>{};
  final Map<int, List<Map<String, Object?>>> entriesByOrderId =
      <int, List<Map<String, Object?>>>{};

  List<_RecordedOrderWireCall> get writeCalls => recordedCalls
      .where((_RecordedOrderWireCall c) => c.isWriteMutation)
      .toList(growable: false);

  static Future<_OrderV2TlsHarness> start({
    GroupRole initialRole = GroupRole.owner,
  }) async {
    final HttpServer server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      _buildTlsServerContext(),
    );

    final InMemorySecureVault vault = InMemorySecureVault();
    final TrustedCertFingerprintStore pinStore =
        TrustedCertFingerprintStore(secureVault: vault);
    final ServerOriginKey origin = ServerOriginKey.fromHostPort(
      host: '127.0.0.1',
      port: server.port,
    );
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
      userId: 1001,
      jwtToken: _buildTestJwt(userId: 1001),
    );
    final ServerRevocationOutboxStore outboxStore =
        ServerRevocationOutboxStore(
      secureVault: vault,
      tlsClientFactory: tlsFactory,
      clockTracker: clockTracker,
    );

    final ActiveScopeCubit activeScopeCubit = ActiveScopeCubit()
      ..establishAuthenticatedSession(
        serverId: origin.originId,
        userId: 1001,
        username: 'auditor_m4',
        groupId: 10,
        groupRole: initialRole,
        bookId: 201,
      );
    final ReceiptOwnerCubit receiptOwnerCubit = ReceiptOwnerCubit();
    final AmountMaskCubit amountMaskCubit = AmountMaskCubit();
    final BusinessModalHostCubit modalHostCubit = BusinessModalHostCubit();
    final BillStreamCoordinationCubit coordinationCubit =
        BillStreamCoordinationCubit();
    final MaskedToastController toastController = MaskedToastController();
    final _MemoryDocumentExportPort exportPort = _MemoryDocumentExportPort();

    final FortuneApiClient apiClient = FortuneApiClient(
      origin: origin,
      tlsClientFactory: tlsFactory,
      activeSessionVault: sessionVault,
      outboxStore: outboxStore,
      clockTracker: clockTracker,
      scopeReader: activeScopeCubit,
    );

    final FinanceOrdersApiService financeOrdersApiService =
        FinanceOrdersApiService(apiClientProvider: () => apiClient);
    final DictionariesApiService dictionariesApiService =
        DictionariesApiService(apiClientProvider: () => apiClient);
    final AccountsApiService accountsApiService =
        AccountsApiService(apiClientProvider: () => apiClient);
    final CurrenciesApiService currenciesApiService =
        CurrenciesApiService(apiClientProvider: () => apiClient);

    final FinanceOrdersCubit financeOrdersCubit = FinanceOrdersCubit(
      apiService: financeOrdersApiService,
      activeScopeCubit: activeScopeCubit,
      coordinationCubit: coordinationCubit,
      modalHostCubit: modalHostCubit,
      documentExportPort: exportPort,
      toastController: toastController,
    );

    final QuickAddCubit quickAddCubit = QuickAddCubit(
      apiService: QuickAddApiService(
        apiClientProvider: () => apiClient,
        orderV2Port: financeOrdersApiService,
      ),
      activeScopeCubit: activeScopeCubit,
      dictionariesLookupPort: dictionariesApiService,
      accountsLookupPort: accountsApiService,
      fxRateLookupPort: currenciesApiService,
      receiptOwnerCubit: receiptOwnerCubit,
      coordinationCubit: coordinationCubit,
      toastController: toastController,
      clockTrackerProvider: () => clockTracker,
    );

    final _OrderV2TlsHarness harness = _OrderV2TlsHarness._(
      server: server,
      apiClient: apiClient,
      activeScopeCubit: activeScopeCubit,
      receiptOwnerCubit: receiptOwnerCubit,
      amountMaskCubit: amountMaskCubit,
      modalHostCubit: modalHostCubit,
      coordinationCubit: coordinationCubit,
      toastController: toastController,
      exportPort: exportPort,
      financeOrdersApiService: financeOrdersApiService,
      financeOrdersCubit: financeOrdersCubit,
      quickAddCubit: quickAddCubit,
    );
    harness._seedDefaultFixtures();
    server.listen(harness._handleHttpRequest);
    await quickAddCubit.refreshBookAndGroupMetadata();
    return harness;
  }

  void _seedDefaultFixtures() {
    // 1. 进行中费用报销单 #7001 (USING=200, READY, pendingAmount=350.80)
    ordersById[7001] = <String, Object?>{
      'orderId': 7001,
      'bookId': 201,
      'title': '华东客户差旅报销',
      'type': 1,
      'typeDesc': '费用报销单',
      'status': 200,
      'statusDesc': '进行中',
      'counterpartyId': 301,
      'counterpartyName': '携程商旅商户',
      'currencyCode': 'CNY',
      'dueDate': '2026-12-31',
      'submitTime': '2026-12-01 09:30:00',
      'closeTime': null,
      'remark': '年度客户巡访',
      'version': 4,
      'reconciliationStatus': 'READY',
      'reconciliationNote': null,
      'settlementState': 'PARTIAL',
      'pendingEntryCount': 1,
      'overdue': false,
      'canEdit': true,
      'canDelete': false,
      'canClose': true,
      'canReopen': false,
      'readOnlyReason': null,
      'outAmount': '520.80',
      'inAmount': '150.00',
      'issuedAmount': '500.80',
      'settledAmount': '150.00',
      'adjustedAmount': '0.00',
      'pendingAmount': '350.80',
      'interestIncome': '0.00',
      'interestExpense': '0.00',
      'feeAmount': '20.00',
      'netCostOrIncome': '-20.00',
      'allowedEntryActions': <String>[
        'ADVANCE',
        'REIMBURSE',
        'FEE',
        'WRITE_OFF',
      ],
    };
    entriesByOrderId[7001] = <Map<String, Object?>>[
      <String, Object?>{
        'billId': 9001,
        'bookId': 201,
        'orderId': 7001,
        'title': '高铁票垫付',
        'tradeTime': '2026-12-02 10:00:00',
        'accountId': 101,
        'accountName': '招商储蓄卡',
        'amount': '500.80',
        'currencyCode': 'CNY',
        'payeeId': 301,
        'payeeName': '携程商旅商户',
        'billType': 7,
        'confirm': true,
        'include': false,
        'remark': 'G12 高铁一等座',
        'categoryAmountPair': <Map<String, Object?>>[
          <String, Object?>{
            'categoryId': 11,
            'categoryName': '差旅交通',
            'amount': '500.80',
          },
        ],
        'tagList': const <Object?>[],
        'memberList': const <Object?>[],
        'hasFile': true,
        'orderComponent': 'PRINCIPAL',
        'orderLedgerVersion': 1,
        'recycleBin': false,
        'allowedActions': <String>['EDIT', 'UNCONFIRM', 'VOID', 'COPY'],
        'readOnlyReason': null,
      },
      // 旧账本 V0 历史分录：orderLedgerVersion == 0（禁原位编辑！）
      <String, Object?>{
        'billId': 9002,
        'bookId': 201,
        'orderId': 7001,
        'title': '旧版迁移历史报销回款',
        'tradeTime': '2026-11-20 14:00:00',
        'accountId': 101,
        'accountName': '招商储蓄卡',
        'amount': '150.00',
        'currencyCode': 'CNY',
        'payeeId': 301,
        'payeeName': '携程商旅商户',
        'billType': 8,
        'confirm': true,
        'include': false,
        'remark': 'V0 迁移分录',
        'categoryAmountPair': <Map<String, Object?>>[
          <String, Object?>{
            'categoryId': 21,
            'categoryName': '报销入账',
            'amount': '150.00',
          },
        ],
        'tagList': const <Object?>[],
        'memberList': const <Object?>[],
        'hasFile': false,
        'orderComponent': null,
        'orderLedgerVersion': 0,
        'recycleBin': false,
        'allowedActions': <String>['COPY'],
        'readOnlyReason': '历史账本版本(V0)禁止原位修改',
      },
    ];

    // 2. 借入债务单 #7002 (Type 3, USING=200, READY, pendingAmount=0.00 -> 测试零待结清锁止 + WRITE_OFF 走收入树2 + INTEREST_OUT vs FEE 精确复制白名单)
    ordersById[7002] = <String, Object?>{
      'orderId': 7002,
      'bookId': 201,
      'title': '经营短期周转借入单',
      'type': 3,
      'typeDesc': '债务单',
      'status': 200,
      'statusDesc': '进行中',
      'counterpartyId': 302,
      'counterpartyName': '沪上供应链商户',
      'currencyCode': 'CNY',
      'dueDate': '2026-12-28',
      'submitTime': '2026-11-01 08:00:00',
      'closeTime': null,
      'remark': '短期周转',
      'version': 7,
      'reconciliationStatus': 'READY',
      'reconciliationNote': null,
      'settlementState': 'SETTLED',
      'pendingEntryCount': 0,
      'overdue': false,
      'canEdit': true,
      'canDelete': false,
      'canClose': true,
      'canReopen': false,
      'readOnlyReason': null,
      'outAmount': '1045.00',
      'inAmount': '1000.00',
      'issuedAmount': '1000.00',
      'settledAmount': '980.00',
      'adjustedAmount': '20.00',
      'pendingAmount': '0.00',
      'interestIncome': '0.00',
      'interestExpense': '35.00',
      'feeAmount': '10.00',
      'netCostOrIncome': '-25.00',
      'allowedEntryActions': <String>[
        'LOAN_IN',
        'LOAN_REPAY',
        'INTEREST_OUT',
        'FEE',
        'WRITE_OFF',
      ],
    };
    entriesByOrderId[7002] = <Map<String, Object?>>[
      <String, Object?>{
        'billId': 9003,
        'bookId': 201,
        'orderId': 7002,
        'title': '月度借款利息支出',
        'tradeTime': '2026-12-05 12:00:00',
        'accountId': 101,
        'accountName': '招商储蓄卡',
        'amount': '35.00',
        'currencyCode': 'CNY',
        'billType': 1,
        'confirm': true,
        'include': true,
        'remark': '12月利息',
        'categoryAmountPair': <Map<String, Object?>>[
          <String, Object?>{
            'categoryId': 11,
            'categoryName': '差旅交通',
            'amount': '35.00',
          },
        ],
        'tagList': const <Object?>[],
        'memberList': const <Object?>[],
        'hasFile': false,
        'orderComponent': 'INTEREST',
        'orderLedgerVersion': 1,
        'recycleBin': false,
        'allowedActions': <String>['EDIT', 'VOID', 'COPY'],
      },
    ];

    // 3. 待核对单据 #7003 (USING=200, REVIEW_REQUIRED, pendingAmount=null -> 测试「— 待核对」与 reconciliation/confirm 保持 status=200 不变)
    ordersById[7003] = <String, Object?>{
      'orderId': 7003,
      'bookId': 201,
      'title': '历史迁移借出债权单',
      'type': 2,
      'typeDesc': '债权单',
      'status': 200,
      'statusDesc': '进行中',
      'counterpartyId': null,
      'counterpartyName': '远景合作方',
      'currencyCode': 'CNY',
      'dueDate': '2026-10-15',
      'submitTime': '2026-09-01 09:00:00',
      'closeTime': null,
      'remark': '历史迁移需人工确认',
      'version': 2,
      'reconciliationStatus': 'REVIEW_REQUIRED',
      'reconciliationNote': '检出历史跨版余额差额，请核对无误后人工解锁',
      'settlementState': 'REVIEW_REQUIRED',
      'pendingEntryCount': 0,
      'overdue': true,
      'canEdit': false,
      'canDelete': false,
      'canClose': false,
      'canReopen': false,
      'readOnlyReason': '待人工核对确认',
      'outAmount': '800.00',
      'inAmount': '200.00',
      'issuedAmount': null,
      'settledAmount': null,
      'adjustedAmount': null,
      'pendingAmount': null,
      'interestIncome': '0.00',
      'interestExpense': '0.00',
      'feeAmount': '0.00',
      'netCostOrIncome': null,
      'allowedEntryActions': const <String>[],
    };
    entriesByOrderId[7003] = <Map<String, Object?>>[];

    // 4. 已归档单据 #7004 (CLOSE=1000 -> 测试全部五种姿态下渲染 >=44x44pt「+ 新建记账」拉起纯净普通支出 QuickAdd)
    ordersById[7004] = <String, Object?>{
      'orderId': 7004,
      'bookId': 201,
      'title': '已归档年度展会报销单',
      'type': 1,
      'typeDesc': '费用报销单',
      'status': 1000,
      'statusDesc': '已归档',
      'counterpartyId': 301,
      'counterpartyName': '携程商旅商户',
      'currencyCode': 'CNY',
      'dueDate': '2026-11-30',
      'submitTime': '2026-11-01 10:00:00',
      'closeTime': '2026-11-29 18:00:00',
      'remark': '已全额结清归档',
      'version': 9,
      'reconciliationStatus': 'READY',
      'reconciliationNote': null,
      'settlementState': 'SETTLED',
      'pendingEntryCount': 0,
      'overdue': false,
      'canEdit': false,
      'canDelete': false,
      'canClose': false,
      'canReopen': true,
      'readOnlyReason': '单据已归档关闭',
      'outAmount': '1288.66',
      'inAmount': '1288.66',
      'issuedAmount': '1288.66',
      'settledAmount': '1288.66',
      'adjustedAmount': '0.00',
      'pendingAmount': '0.00',
      'interestIncome': '0.00',
      'interestExpense': '0.00',
      'feeAmount': '0.00',
      'netCostOrIncome': '0.00',
      'allowedEntryActions': const <String>[],
    };
    entriesByOrderId[7004] = <Map<String, Object?>>[];
  }

  Future<void> _handleHttpRequest(HttpRequest req) async {
    final BytesBuilder builder = BytesBuilder(copy: false);
    await for (final List<int> chunk in req) {
      builder.add(chunk);
    }
    final Uint8List rawBytes = builder.takeBytes();
    final String contentType =
        req.headers.value(HttpHeaders.contentTypeHeader) ?? '';
    final Map<String, String> flatHeaders = <String, String>{};
    req.headers.forEach((String name, List<String> values) {
      flatHeaders[name.toLowerCase()] = values.join(',');
    });

    Map<String, Object?>? parsedJson;
    Map<String, Object?>? multipartData;
    if (contentType.toLowerCase().contains('multipart/form-data')) {
      multipartData = _extractMultipartDataJson(rawBytes, contentType);
    } else if (rawBytes.isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(utf8.decode(rawBytes));
        if (decoded is Map) {
          parsedJson = decoded.map(
            (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
          );
        }
      } on Object {
        parsedJson = null;
      }
    }

    recordedCalls.add(
      _RecordedOrderWireCall(
        method: req.method.toUpperCase(),
        path: req.uri.path,
        queryParameters: req.uri.queryParameters,
        headers: flatHeaders,
        rawBodyBytes: rawBytes,
        jsonBody: parsedJson,
        multipartDataJson: multipartData,
      ),
    );

    final String path = req.uri.path;
    final String method = req.method.toUpperCase();

    void sendOk(Object? data) {
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..headers.set('date', 'Fri, 25 Dec 2026 10:00:00 GMT')
        ..write(
          jsonEncode(<String, Object?>{
            'code': 0,
            'msg': 'ok',
            'data': data,
          }),
        )
        ..close();
    }

    void sendErr(int bizCode, String msg) {
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode(<String, Object?>{
            'code': bizCode,
            'msg': msg,
            'data': null,
          }),
        )
        ..close();
    }

    // 字典与账户基础桩（严格区分 Payee id=301/302 与 Member id=801/802！）
    if (method == 'GET' && path == '/fortune/payee/201/getEnableList') {
      sendOk(<Map<String, Object?>>[
        <String, Object?>{
          'payeeId': 301,
          'payeeName': '携程商旅商户',
          'enable': true,
          'canExpense': true,
          'canIncome': true,
        },
        <String, Object?>{
          'payeeId': 302,
          'payeeName': '沪上供应链商户',
          'enable': true,
          'canExpense': true,
          'canIncome': true,
        },
      ]);
      return;
    }
    if (method == 'GET' && path == '/fortune/member/201/getEnableList') {
      sendOk(<Map<String, Object?>>[
        <String, Object?>{
          'memberId': 801,
          'memberName': '记账成员张三',
          'enable': true,
        },
      ]);
      return;
    }
    if (method == 'GET' && path == '/fortune/category/201/getEnableList') {
      final String? rawType = req.uri.queryParameters['categoryType'];
      final List<Map<String, Object?>> allCats = <Map<String, Object?>>[
        <String, Object?>{
          'categoryId': 11,
          'categoryName': '差旅交通',
          'categoryType': 1,
          'parentId': -1,
          'enable': true,
        },
        <String, Object?>{
          'categoryId': 21,
          'categoryName': '债务豁免与报销收入',
          'categoryType': 2,
          'parentId': -1,
          'enable': true,
        },
      ];
      if (rawType != null) {
        final int filterType = int.tryParse(rawType) ?? 1;
        sendOk(
          allCats
              .where((Map<String, Object?> c) => c['categoryType'] == filterType)
              .toList(),
        );
      } else {
        sendOk(allCats);
      }
      return;
    }
    if (method == 'GET' && path == '/fortune/tag/201/getEnableList') {
      sendOk(const <Object?>[]);
      return;
    }
    if (method == 'GET' && path == '/fortune/account/10/getEnableList') {
      sendOk(<Map<String, Object?>>[
        <String, Object?>{
          'accountId': 101,
          'accountName': '招商储蓄卡',
          'currencyCode': 'CNY',
          'accountType': 1,
          'balance': '20000.00',
          'enable': true,
          'canExpense': true,
          'canIncome': true,
          'canTransferOut': true,
          'canTransferIn': true,
        },
      ]);
      return;
    }
    if (method == 'GET' && RegExp(r'^/fortune/bill/file/\d+/getByBillId$').hasMatch(path)) {
      sendOk(<Map<String, Object?>>[
        <String, Object?>{
          'fileId': 601,
          'billId': 9001,
          'originalName': 'train_ticket.png',
          'contentType': 'image/png',
          'size': 68,
          'fileData': base64Encode(<int>[
            0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
          ]),
        },
      ]);
      return;
    }

    // 服务端 @Max(100) 硬校验：任何单据 V2 分页请求若 pageSize > 100 直接返回 103 报错！
    if (path.startsWith('/fortune/finance/order/v2')) {
      final int? ps = int.tryParse(req.uri.queryParameters['pageSize'] ?? '');
      if (ps != null && (ps < 1 || ps > 100)) {
        sendErr(103, '每页数量不能超过100 (actual=$ps)');
        return;
      }
    }

    // [1/15] GET /fortune/finance/order/v2/page
    if (method == 'GET' && path == '/fortune/finance/order/v2/page') {
      final String kw = (req.uri.queryParameters['keyword'] ?? '').trim();
      final int? filterType = int.tryParse(req.uri.queryParameters['type'] ?? '');
      final int? filterStatus =
          int.tryParse(req.uri.queryParameters['status'] ?? '');
      final String? filterSettle = req.uri.queryParameters['settlementState'];
      final bool overdueOnly =
          req.uri.queryParameters['overdueOnly'] == 'true';

      final List<Map<String, Object?>> filtered = ordersById.values.where(
        (Map<String, Object?> row) {
          if (filterType != null && row['type'] != filterType) {
            return false;
          }
          if (filterStatus != null && row['status'] != filterStatus) {
            return false;
          }
          if (filterSettle != null &&
              filterSettle.isNotEmpty &&
              row['settlementState'] != filterSettle) {
            return false;
          }
          if (overdueOnly && row['overdue'] != true) {
            return false;
          }
          if (kw.isNotEmpty) {
            final String title = row['title']?.toString() ?? '';
            final String cp = row['counterpartyName']?.toString() ?? '';
            if (!title.contains(kw) && !cp.contains(kw)) {
              return false;
            }
          }
          return true;
        },
      ).toList();
      sendOk(<String, Object?>{
        'rows': filtered,
        'total': filtered.length,
      });
      return;
    }

    // [2/15] GET /fortune/finance/order/v2/{bookId}/summary
    if (method == 'GET' && path == '/fortune/finance/order/v2/201/summary') {
      sendOk(<String, Object?>{
        'currencyCode': 'CNY',
        'receivableAmount': '600.00',
        'payableAmount': '0.00',
        'reimbursementAmount': '350.80',
        'overdueReceivableAmount': '600.00',
        'overduePayableAmount': '0.00',
        'overdueReimbursementAmount': '0.00',
        'receivableCount': 1,
        'payableCount': 1,
        'reimbursementCount': 1,
        'pendingEntryCount': 1,
        'reviewRequiredCount': 1,
        'orphanLegacyBillCount': 2,
        'asOfDate': '2026-12-25',
      });
      return;
    }

    // [3/15] GET /fortune/finance/order/v2/{bookId}/reconciliation
    if (method == 'GET' &&
        path == '/fortune/finance/order/v2/201/reconciliation') {
      sendOk(<String, Object?>{
        'rows': <Map<String, Object?>>[
          <String, Object?>{
            'orderId': 7003,
            'bookId': 201,
            'issueCodes': <String>['CALCULATION_INVALID'],
            'version': 2,
            'originalStatus': 200,
            'originalOutAmount': '800.00',
            'originalInAmount': '200.00',
            'candidatePendingAmount': '600.00',
            'accountIds': <int>[101],
            'currencyCodes': <String>['CNY'],
            'cashEffectKnown': true,
          },
        ],
        'total': 1,
      });
      return;
    }

    // [4/15] GET /fortune/finance/order/v2/{bookId}/reconciliation/export
    if (method == 'GET' &&
        path == '/fortune/finance/order/v2/201/reconciliation/export') {
      req.response
        ..statusCode = 200
        ..headers.set(HttpHeaders.contentTypeHeader, 'text/csv;charset=UTF-8')
        ..headers.set(
          'content-disposition',
          'attachment; filename=finance-order-reconciliation.csv',
        )
        ..add(utf8.encode('orderId,bookId,issueCodes\r\n7003,201,CALCULATION_INVALID\r\n'))
        ..close();
      return;
    }

    // [5/15] POST /fortune/finance/order/v2/{bookId}/{orderId}/reconciliation/confirm
    final RegExp reconConfirmRe = RegExp(
      r'^/fortune/finance/order/v2/(\d+)/(\d+)/reconciliation/confirm$',
    );
    final RegExpMatch? reconMatch = reconConfirmRe.firstMatch(path);
    if (method == 'POST' && reconMatch != null) {
      final int pathBook = int.parse(reconMatch.group(1)!);
      final int pathOrder = int.parse(reconMatch.group(2)!);
      final Map<String, Object?> body = parsedJson ?? const <String, Object?>{};
      if (body['bookId'] != pathBook || body['orderId'] != pathOrder) {
        sendErr(30010, 'ORDER_BOOK_NOT_MATCH');
        return;
      }
      final Map<String, Object?>? ord = ordersById[pathOrder];
      if (ord == null) {
        sendErr(104, '单据不存在');
        return;
      }
      if (body['expectedVersion'] != ord['version']) {
        sendErr(FortuneBizCodes.orderOptimisticLockConflict, '版本冲突');
        return;
      }
      final int nextVer = (ord['version']! as int) + 1;
      // 仅将 reconciliationStatus 置为 READY 并清空 note，保持 status (100/200/1000) 不变！
      ord['version'] = nextVer;
      ord['reconciliationStatus'] = 'READY';
      ord['reconciliationNote'] = null;
      ord['settlementState'] = 'PARTIAL';
      ord['issuedAmount'] = '800.00';
      ord['settledAmount'] = '200.00';
      ord['adjustedAmount'] = '0.00';
      ord['pendingAmount'] = '600.00';
      ord['netCostOrIncome'] = '0.00';
      ord['canEdit'] = ord['status'] != 1000;
      ord['canClose'] = ord['status'] != 1000;
      ord['allowedEntryActions'] = <String>[
        'LOAN_OUT',
        'LOAN_RECOVER',
        'INTEREST_IN',
        'FEE',
        'WRITE_OFF',
      ];
      sendOk(<String, Object?>{
        'orderId': pathOrder,
        'billId': null,
        'version': nextVer,
        'replayed': false,
      });
      return;
    }

    // [6/15] GET /fortune/finance/order/v2/{bookId}/options
    if (method == 'GET' && path == '/fortune/finance/order/v2/201/options') {
      final int billType =
          int.tryParse(req.uri.queryParameters['billType'] ?? '') ?? 7;
      final int targetOrderType = switch (billType) {
        9 || 10 => 2,
        11 || 12 => 3,
        _ => 1,
      };
      final List<Map<String, Object?>> opts = ordersById.values
          .where(
            (Map<String, Object?> o) =>
                o['type'] == targetOrderType &&
                o['status'] != 1000 &&
                o['reconciliationStatus'] == 'READY',
          )
          .toList();
      sendOk(<String, Object?>{'rows': opts, 'total': opts.length});
      return;
    }

    // [10/15] POST /fortune/finance/order/v2/create (严禁包含 expectedVersion 键！)
    if (method == 'POST' && path == '/fortune/finance/order/v2/create') {
      final Map<String, Object?> body = parsedJson ?? const <String, Object?>{};
      if (body.containsKey('expectedVersion')) {
        sendErr(103, '新建单据严禁携带 expectedVersion 字段');
        return;
      }
      final int newId = ++_nextOrderId;
      final int t = (body['type']! as num).toInt();
      final List<String> initAllowed = switch (t) {
        1 => <String>['ADVANCE'],
        2 => <String>['LOAN_OUT'],
        3 => <String>['LOAN_IN'],
        _ => <String>[],
      };
      ordersById[newId] = <String, Object?>{
        'orderId': newId,
        'bookId': body['bookId'],
        'title': body['title'],
        'type': t,
        'status': 100,
        'statusDesc': '草稿',
        'counterpartyId': body['counterpartyId'],
        'counterpartyName': body['counterpartyName'],
        'currencyCode': 'CNY',
        'dueDate': body['dueDate'],
        'submitTime': '2026-12-25 10:00:00',
        'closeTime': null,
        'remark': body['remark'],
        'version': 0,
        'reconciliationStatus': 'READY',
        'reconciliationNote': null,
        'settlementState': 'EMPTY',
        'pendingEntryCount': 0,
        'overdue': false,
        'canEdit': true,
        'canDelete': true,
        'canClose': true,
        'canReopen': false,
        'readOnlyReason': null,
        'outAmount': '0.00',
        'inAmount': '0.00',
        'issuedAmount': '0.00',
        'settledAmount': '0.00',
        'adjustedAmount': '0.00',
        'pendingAmount': '0.00',
        'interestIncome': '0.00',
        'interestExpense': '0.00',
        'feeAmount': '0.00',
        'netCostOrIncome': '0.00',
        'allowedEntryActions': initAllowed,
      };
      entriesByOrderId[newId] = <Map<String, Object?>>[];
      sendOk(<String, Object?>{
        'orderId': newId,
        'billId': null,
        'version': 0,
        'replayed': false,
      });
      return;
    }

    // [11/15] PUT /fortune/finance/order/v2/modify
    if (method == 'PUT' && path == '/fortune/finance/order/v2/modify') {
      final Map<String, Object?> body = parsedJson ?? const <String, Object?>{};
      final int oid = (body['orderId']! as num).toInt();
      final Map<String, Object?>? ord = ordersById[oid];
      if (ord == null) {
        sendErr(104, '单据不存在');
        return;
      }
      if (body['expectedVersion'] != ord['version']) {
        sendErr(FortuneBizCodes.orderOptimisticLockConflict, '版本冲突');
        return;
      }
      final int nextVer = (ord['version']! as int) + 1;
      ord['title'] = body['title'];
      ord['counterpartyId'] = body['counterpartyId'];
      ord['counterpartyName'] = body['counterpartyName'];
      ord['dueDate'] = body['dueDate'];
      ord['remark'] = body['remark'];
      ord['version'] = nextVer;
      sendOk(<String, Object?>{
        'orderId': oid,
        'billId': null,
        'version': nextVer,
        'replayed': false,
      });
      return;
    }

    // [12/15] POST /fortune/finance/order/v2/{bookId}/{orderId}/{close|reopen|remove}
    final RegExp transitionRe = RegExp(
      r'^/fortune/finance/order/v2/(\d+)/(\d+)/(close|reopen|remove)$',
    );
    final RegExpMatch? trMatch = transitionRe.firstMatch(path);
    if (method == 'POST' && trMatch != null) {
      final int pathBook = int.parse(trMatch.group(1)!);
      final int pathOrder = int.parse(trMatch.group(2)!);
      final String action = trMatch.group(3)!;
      final Map<String, Object?> body = parsedJson ?? const <String, Object?>{};
      if (body['bookId'] != pathBook || body['orderId'] != pathOrder) {
        sendErr(30010, 'ORDER_BOOK_NOT_MATCH');
        return;
      }
      final Map<String, Object?>? ord = ordersById[pathOrder];
      if (ord == null) {
        sendErr(104, '单据不存在');
        return;
      }
      if (body['expectedVersion'] != ord['version']) {
        sendErr(FortuneBizCodes.orderOptimisticLockConflict, '版本冲突');
        return;
      }
      final int nextVer = (ord['version']! as int) + 1;
      if (action == 'remove') {
        if (ord['canDelete'] != true) {
          sendErr(30015, '非空单据禁止删除');
          return;
        }
        ordersById.remove(pathOrder);
        entriesByOrderId.remove(pathOrder);
      } else if (action == 'close') {
        ord['status'] = 1000;
        ord['statusDesc'] = '已归档';
        ord['canEdit'] = false;
        ord['canDelete'] = false;
        ord['canClose'] = false;
        ord['canReopen'] = true;
        ord['allowedEntryActions'] = const <String>[];
        ord['version'] = nextVer;
      } else if (action == 'reopen') {
        final bool hasEntries =
            (entriesByOrderId[pathOrder] ?? const <Object?>[]).isNotEmpty;
        ord['status'] = hasEntries ? 200 : 100;
        ord['statusDesc'] = hasEntries ? '进行中' : '草稿';
        ord['canEdit'] = true;
        ord['canDelete'] = !hasEntries;
        ord['canClose'] = true;
        ord['canReopen'] = false;
        ord['allowedEntryActions'] = hasEntries
            ? <String>['ADVANCE', 'REIMBURSE', 'FEE', 'WRITE_OFF']
            : <String>['ADVANCE'];
        ord['version'] = nextVer;
      }
      sendOk(<String, Object?>{
        'orderId': pathOrder,
        'billId': null,
        'version': nextVer,
        'replayed': false,
      });
      return;
    }

    // [13/15] POST /fortune/finance/order/v2/{bookId}/{orderId}/entries
    final RegExp addEntryRe =
        RegExp(r'^/fortune/finance/order/v2/(\d+)/(\d+)/entries$');
    final RegExpMatch? addEntryMatch = addEntryRe.firstMatch(path);
    if (method == 'POST' && addEntryMatch != null) {
      final int pathBook = int.parse(addEntryMatch.group(1)!);
      final int pathOrder = int.parse(addEntryMatch.group(2)!);
      final Map<String, Object?> data =
          multipartData ?? const <String, Object?>{};
      if (data['bookId'] != pathBook || data['orderId'] != pathOrder) {
        sendErr(30010, 'ORDER_BOOK_NOT_MATCH');
        return;
      }
      final Map<String, Object?>? ord = ordersById[pathOrder];
      if (ord == null) {
        sendErr(104, '单据不存在');
        return;
      }
      if (data['expectedVersion'] != ord['version']) {
        sendErr(FortuneBizCodes.orderOptimisticLockConflict, '版本冲突');
        return;
      }
      final int nextVer = (ord['version']! as int) + 1;
      final int newBillId = ++_nextBillId;
      ord['version'] = nextVer;
      if (ord['status'] == 100) {
        ord['status'] = 200;
        ord['statusDesc'] = '进行中';
        ord['canDelete'] = false;
        ord['allowedEntryActions'] = switch (ord['type']) {
          2 => <String>[
              'LOAN_OUT',
              'LOAN_RECOVER',
              'INTEREST_IN',
              'FEE',
              'WRITE_OFF',
            ],
          3 => <String>[
              'LOAN_IN',
              'LOAN_REPAY',
              'INTEREST_OUT',
              'FEE',
              'WRITE_OFF',
            ],
          _ => <String>['ADVANCE', 'REIMBURSE', 'FEE', 'WRITE_OFF'],
        };
      }
      final bool isConfirmed = data['confirm'] == true;
      final Map<String, Object?> newEntry = <String, Object?>{
        'billId': newBillId,
        'bookId': pathBook,
        'orderId': pathOrder,
        'title': data['title'] ?? '单据新分录',
        'tradeTime': data['tradeTime'] ?? '2026-12-25 10:00:00',
        'accountId': data['accountId'],
        'accountName': data['accountId'] == null ? '' : '招商储蓄卡',
        'amount': data['amount']?.toString() ?? '0.00',
        'currencyCode': 'CNY',
        'billType': data['billType'] ?? 7,
        'confirm': isConfirmed,
        'include': data['include'] == true,
        'remark': data['remark'],
        'categoryAmountPair': data['categoryAmountPair'] ?? const <Object?>[],
        'tagList': const <Object?>[],
        'memberList': const <Object?>[],
        'hasFile': false,
        'orderComponent': data['orderComponent'],
        'orderLedgerVersion': 1,
        'recycleBin': false,
        'allowedActions': isConfirmed
            ? <String>['EDIT', 'UNCONFIRM', 'VOID', 'COPY']
            : <String>['EDIT', 'CONFIRM', 'VOID', 'COPY'],
      };
      entriesByOrderId
          .putIfAbsent(pathOrder, () => <Map<String, Object?>>[])
          .insert(0, newEntry);
      sendOk(<String, Object?>{
        'orderId': pathOrder,
        'billId': newBillId,
        'version': nextVer,
        'replayed': false,
      });
      return;
    }

    // [14/15] PUT /fortune/finance/order/v2/{bookId}/{orderId}/entries/{billId}
    final RegExp modEntryRe =
        RegExp(r'^/fortune/finance/order/v2/(\d+)/(\d+)/entries/(\d+)$');
    final RegExpMatch? modEntryMatch = modEntryRe.firstMatch(path);
    if (method == 'PUT' && modEntryMatch != null) {
      final int pathBook = int.parse(modEntryMatch.group(1)!);
      final int pathOrder = int.parse(modEntryMatch.group(2)!);
      final int pathBill = int.parse(modEntryMatch.group(3)!);
      final Map<String, Object?> data =
          multipartData ?? const <String, Object?>{};
      if (data['bookId'] != pathBook ||
          data['orderId'] != pathOrder ||
          data['billId'] != pathBill) {
        sendErr(30010, 'ORDER_BOOK_NOT_MATCH');
        return;
      }
      final Map<String, Object?>? ord = ordersById[pathOrder];
      if (ord == null || data['expectedVersion'] != ord['version']) {
        sendErr(FortuneBizCodes.orderOptimisticLockConflict, '版本冲突');
        return;
      }
      final int nextVer = (ord['version']! as int) + 1;
      ord['version'] = nextVer;
      final List<Map<String, Object?>> list =
          entriesByOrderId[pathOrder] ?? <Map<String, Object?>>[];
      for (final Map<String, Object?> row in list) {
        if (row['billId'] == pathBill) {
          row['title'] = data['title'] ?? row['title'];
          row['amount'] = data['amount']?.toString() ?? row['amount'];
          row['remark'] = data['remark'];
        }
      }
      sendOk(<String, Object?>{
        'orderId': pathOrder,
        'billId': pathBill,
        'version': nextVer,
        'replayed': false,
      });
      return;
    }

    // [15/15] POST /fortune/finance/order/v2/{bookId}/{orderId}/entries/{billId}/{confirm|unconfirm|void|restore}
    final RegExp entryActRe = RegExp(
      r'^/fortune/finance/order/v2/(\d+)/(\d+)/entries/(\d+)/(confirm|unconfirm|void|restore)$',
    );
    final RegExpMatch? entryActMatch = entryActRe.firstMatch(path);
    if (method == 'POST' && entryActMatch != null) {
      final int pathBook = int.parse(entryActMatch.group(1)!);
      final int pathOrder = int.parse(entryActMatch.group(2)!);
      final int pathBill = int.parse(entryActMatch.group(3)!);
      final String action = entryActMatch.group(4)!;
      final Map<String, Object?> body = parsedJson ?? const <String, Object?>{};
      if (body['bookId'] != pathBook ||
          body['orderId'] != pathOrder ||
          body['billId'] != pathBill) {
        sendErr(30010, 'ORDER_BOOK_NOT_MATCH');
        return;
      }
      final Map<String, Object?>? ord = ordersById[pathOrder];
      if (ord == null || body['expectedVersion'] != ord['version']) {
        sendErr(FortuneBizCodes.orderOptimisticLockConflict, '版本冲突');
        return;
      }
      final int nextVer = (ord['version']! as int) + 1;
      ord['version'] = nextVer;
      for (final Map<String, Object?> row
          in entriesByOrderId[pathOrder] ?? <Map<String, Object?>>[]) {
        if (row['billId'] == pathBill) {
          if (action == 'confirm') {
            row['confirm'] = true;
            row['allowedActions'] = <String>[
              'EDIT',
              'UNCONFIRM',
              'VOID',
              'COPY',
            ];
          } else if (action == 'unconfirm') {
            row['confirm'] = false;
            row['allowedActions'] = <String>['EDIT', 'CONFIRM', 'VOID', 'COPY'];
          } else if (action == 'void') {
            row['recycleBin'] = true;
            row['allowedActions'] = <String>['RESTORE', 'COPY'];
          } else if (action == 'restore') {
            row['recycleBin'] = false;
            row['allowedActions'] = <String>[
              'EDIT',
              'UNCONFIRM',
              'VOID',
              'COPY',
            ];
          }
        }
      }
      sendOk(<String, Object?>{
        'orderId': pathOrder,
        'billId': pathBill,
        'version': nextVer,
        'replayed': false,
      });
      return;
    }

    // PATCH /fortune/bill/{bookId}/{billId}/{include|exclude} -> 模拟服务端 FinanceOrderEntryMutator 递增关联父单据 version！
    final RegExp billIncludeRe =
        RegExp(r'^/fortune/bill/(\d+)/(\d+)/(include|exclude)$');
    final RegExpMatch? incMatch = billIncludeRe.firstMatch(path);
    if (method == 'PATCH' && incMatch != null) {
      final int targetBillId = int.parse(incMatch.group(2)!);
      final bool inc = incMatch.group(3) == 'include';
      for (final MapEntry<int, List<Map<String, Object?>>> e
          in entriesByOrderId.entries) {
        for (final Map<String, Object?> row in e.value) {
          if (row['billId'] == targetBillId) {
            row['include'] = inc;
            final Map<String, Object?>? parent = ordersById[e.key];
            if (parent != null) {
              parent['version'] = (parent['version']! as int) + 1;
            }
          }
        }
      }
      sendOk(true);
      return;
    }

    // [8/15] GET /fortune/finance/order/v2/{bookId}/{orderId}/entries
    final RegExp entriesRe =
        RegExp(r'^/fortune/finance/order/v2/(\d+)/(\d+)/entries$');
    final RegExpMatch? entriesMatch = entriesRe.firstMatch(path);
    if (method == 'GET' && entriesMatch != null) {
      final int pathOrder = int.parse(entriesMatch.group(2)!);
      final String statusFilter =
          (req.uri.queryParameters['entryStatus'] ?? 'ACTIVE').toUpperCase();
      final int? filterBillId =
          int.tryParse(req.uri.queryParameters['billId'] ?? '');
      final List<Map<String, Object?>> all =
          entriesByOrderId[pathOrder] ?? const <Map<String, Object?>>[];
      final List<Map<String, Object?>> filtered = all.where(
        (Map<String, Object?> r) {
          if (filterBillId != null && r['billId'] != filterBillId) {
            return false;
          }
          final bool voided = r['recycleBin'] == true;
          return switch (statusFilter) {
            'ACTIVE' => !voided,
            'VOIDED' => voided,
            _ => true,
          };
        },
      ).toList();
      sendOk(<String, Object?>{'rows': filtered, 'total': filtered.length});
      return;
    }

    // [9/15] GET /fortune/finance/order/v2/{bookId}/{orderId}/audit
    final RegExp auditRe =
        RegExp(r'^/fortune/finance/order/v2/(\d+)/(\d+)/audit$');
    final RegExpMatch? auditMatch = auditRe.firstMatch(path);
    if (method == 'GET' && auditMatch != null) {
      final int pathOrder = int.parse(auditMatch.group(2)!);
      sendOk(<String, Object?>{
        'rows': <Map<String, Object?>>[
          <String, Object?>{
            'id': 1,
            'orderId': pathOrder,
            'billId': null,
            'action': 'CREATE',
            'creatorId': 1001,
            'createTime': '2026-12-01 09:30:00',
          },
        ],
        'total': 1,
      });
      return;
    }

    // [7/15] GET /fortune/finance/order/v2/{bookId}/{orderId}
    final RegExp detailRe =
        RegExp(r'^/fortune/finance/order/v2/(\d+)/(\d+)$');
    final RegExpMatch? detailMatch = detailRe.firstMatch(path);
    if (method == 'GET' && detailMatch != null) {
      final int pathOrder = int.parse(detailMatch.group(2)!);
      final Map<String, Object?>? ord = ordersById[pathOrder];
      if (ord == null) {
        sendErr(104, '单据不存在');
        return;
      }
      sendOk(ord);
      return;
    }

    sendErr(404, '未匹配测试桩路径: $method $path');
  }

  Future<void> dispose() async {
    await quickAddCubit.close();
    await financeOrdersCubit.close();
    await coordinationCubit.close();
    await modalHostCubit.close();
    await amountMaskCubit.close();
    await receiptOwnerCubit.close();
    await activeScopeCubit.close();
    toastController.dispose();
    await server.close(force: true);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  setUp(() {
    HttpOverrides.global = null;
  });
  group(
    'Step 0 安全护栏校准：默认 HttpsOnlyEndpointGuard 全禁 http:// 与 Debug 严格仅放行本机回环 + 全协议云元数据 SSRF 阻断',
    () {
      test(
        '默认构造 100% 拦截 http://127.0.0.1；显式 Debug 回环开关仅放行 localhost/127.0.0.1/::1，对局域网 http:// 与 169.254/::ffff:169.254/fe80::/fd00:ec2:: 全阻断',
        () {
          const HttpsOnlyEndpointGuard defaultGuard = HttpsOnlyEndpointGuard();
          expect(
            () => defaultGuard.parseAndValidateUrl(
              'http://127.0.0.1:8080/getApiVersion',
            ),
            throwsA(isA<EndpointSecurityException>()),
          );

          const HttpsOnlyEndpointGuard debugLoopbackGuard =
              HttpsOnlyEndpointGuard(allowDebugLoopbackHttp: true);
          expect(
            debugLoopbackGuard
                .parseAndValidateUrl('http://127.0.0.1:9090/getApiVersion')
                .scheme,
            equals('http'),
          );
          expect(
            debugLoopbackGuard
                .parseAndValidateUrl('http://localhost:9090/getApiVersion')
                .host,
            equals('localhost'),
          );
          expect(
            debugLoopbackGuard
                .parseAndValidateUrl('http://[::1]:9090/getApiVersion')
                .scheme,
            equals('http'),
          );

          // 局域网与公网明文 http:// 依然 100% 硬阻断
          for (final String blockedPlainHttp in <String>[
            'http://192.168.1.20:8080/getApiVersion',
            'http://10.0.0.8:8080/getApiVersion',
            'http://nas.example.com:8080/getApiVersion',
          ]) {
            expect(
              () => debugLoopbackGuard.parseAndValidateUrl(blockedPlainHttp),
              throwsA(isA<EndpointSecurityException>()),
              reason: '$blockedPlainHttp 即使在 Debug 联调模式下也必须硬阻断',
            );
          }

          // 云元数据与链路本地 SSRF 在 https:// 与 http:// 下全阻断（含 Web 纯 Dart IPv6 解析分支）
          for (final String ssrfTarget in <String>[
            'https://169.254.169.254/latest/meta-data/',
            'https://[::ffff:169.254.169.254]/latest/meta-data/',
            'https://[fe80::1]:8443/getApiVersion',
            'https://[fd00:ec2::254]/latest/meta-data/',
          ]) {
            expect(
              () => debugLoopbackGuard.parseAndValidateUrl(ssrfTarget),
              throwsA(isA<EndpointSecurityException>()),
              reason: '云元数据 SSRF 目标 $ssrfTarget 必须 100% 阻断',
            );
          }
        },
      );
    },
  );

  group(
    'G-M4-01 单据 V2 无损 Wire 契约、POST /create 零 expectedVersion 铁律、Payee-only 往来绑定与生命周期流转门禁',
    () {
      test(
        '无损 10 金额字段解码、pageSize<=100 硬钳制、POST /create 严禁 expectedVersion 且禁绑 Member、有流水历史锁往来方、空单软删与核对确认保持 status 不变',
        () async {
          final _OrderV2TlsHarness harness = await _OrderV2TlsHarness.start();
          addTearDown(harness.dispose);
          final FinanceOrdersCubit cubit = harness.financeOrdersCubit;

          // 1. 加载工作台与分页 pageSize 钳制校验（请求 500 -> Wire 实发 100，防服务端 @Max(100) 抛 103）
          harness.recordedCalls.clear();
          await cubit.loadWorkbench(focusOrderId: 7001);
          expect(cubit.state.summary?.reimbursementMoney, DecimalMoney.parse('350.80'));
          expect(cubit.state.selectedOrderDetail?.pendingAmount, equals('350.80'));
          expect(cubit.state.enabledPayeeIdSet, equals(<int>{301, 302}));
          // 确认从未请求 /fortune/member 混入往来对象列表
          expect(
            harness.recordedCalls
                .any((_RecordedOrderWireCall c) => c.path.contains('/fortune/member/')),
            isFalse,
          );

          await harness.financeOrdersApiService.fetchOrderPage(
            bookId: 201,
            query: const FinanceOrderPageQueryDto(pageSize: 500),
            authorizer: harness.activeScopeCubit.authorizer,
            targetGroupRole: GroupRole.owner,
          );
          expect(
            harness.recordedCalls.last.queryParameters['pageSize'],
            equals('100'),
          );

          // 2. 400ms 关键字防抖验证
          harness.recordedCalls.clear();
          cubit.onKeywordChangedDebounced('华');
          await Future<void>.delayed(const Duration(milliseconds: 150));
          cubit.onKeywordChangedDebounced('华东');
          expect(
            harness.recordedCalls
                .where((_RecordedOrderWireCall c) => c.path.endsWith('/page'))
                .length,
            equals(0),
          );
          await Future<void>.delayed(const Duration(milliseconds: 460));
          final List<_RecordedOrderWireCall> pageCalls = harness.recordedCalls
              .where((_RecordedOrderWireCall c) => c.path.endsWith('/page'))
              .toList();
          expect(pageCalls.length, equals(1));
          expect(pageCalls.single.queryParameters['keyword'], equals('华东'));
          await cubit.resetAllFilters();

          // 3. POST /fortune/finance/order/v2/create：
          // (a) 缺少必填项或试图绑定记账成员 ID (801, 不在 enabledPayees {301, 302} 中) -> 0 写请求前置阻断！
          harness.recordedCalls.clear();
          expect(
            await cubit.createNewOrder(
              title: '',
              type: 1,
              counterpartyName: '携程商旅商户',
            ),
            isNull,
          );
          expect(
            await cubit.createNewOrder(
              title: '违规绑定成员测试',
              type: 1,
              counterpartyId: 801, // 记账成员张三 ID，非 FortunePayee！
              counterpartyName: '记账成员张三',
            ),
            isNull,
          );
          expect(harness.writeCalls, isEmpty);

          // (b) 合法绑定 FortunePayee (301) 新建 -> Wire JSON 绝对不含 'expectedVersion' 键！
          final FinanceOrderDetailDto? createdDraft = await cubit.createNewOrder(
            title: '深圳技术峰会差旅立项',
            type: 1,
            counterpartyId: 301,
            counterpartyName: '携程商旅商户',
            dueDate: '2026-12-30',
            remark: '机酒预算预立项',
          );
          expect(createdDraft, isNotNull);
          expect(createdDraft!.status, equals(100)); // INIT
          expect(createdDraft.canDelete, isTrue);
          expect(createdDraft.allowedEntryActions, equals(<String>['ADVANCE']));

          final _RecordedOrderWireCall createWire = harness.writeCalls.singleWhere(
            (_RecordedOrderWireCall c) => c.path == '/fortune/finance/order/v2/create',
          );
          expect(createWire.jsonBody, isNotNull);
          expect(createWire.jsonBody!.containsKey('expectedVersion'), isFalse);
          expect(
            createWire.headers['x-client-request-id'],
            equals(createWire.jsonBody!['requestId']),
          );

          // 4. 空草稿单据（无任何流水历史）：允许改往来方（手输自定义新往来方 counterpartyId=null），严禁改 type，且允许软删 remove！
          harness.recordedCalls.clear();
          expect(
            await cubit.modifySelectedOrderMetadata(
              title: '企图篡改单据类型',
              attemptedTypeOverride: 2,
              counterpartyName: '携程商旅商户',
            ),
            isFalse,
          );
          expect(harness.writeCalls, isEmpty);

          expect(
            await cubit.modifySelectedOrderMetadata(
              title: '深圳技术峰会差旅立项(修订)',
              counterpartyName: '自定义新酒店合作方',
              dueDate: '2026-12-31',
              remark: '改手输新往来方',
            ),
            isTrue,
          );
          final _RecordedOrderWireCall modEmptyWire = harness.writeCalls.singleWhere(
            (_RecordedOrderWireCall c) => c.path == '/fortune/finance/order/v2/modify',
          );
          expect(modEmptyWire.jsonBody!['expectedVersion'], equals(0));
          expect(modEmptyWire.jsonBody!['counterpartyId'], isNull);
          expect(
            modEmptyWire.jsonBody!['counterpartyName'],
            equals('自定义新酒店合作方'),
          );

          // 软删该空单据 (canDelete == true)
          expect(
            await cubit.transitionSelectedOrder(
              FinanceOrderTransitionAction.remove,
            ),
            isTrue,
          );
          expect(harness.ordersById.containsKey(createdDraft.orderId), isFalse);

          // 5. 已有流水历史的单据 #7001 (canDelete == false)：
          // 严禁软删 remove (0 发包)，严禁修改往来对象 (0 发包)，但允许修改标题备注与执行 close -> reopen！
          await cubit.selectOrder(7001);
          harness.recordedCalls.clear();
          expect(
            await cubit.transitionSelectedOrder(
              FinanceOrderTransitionAction.remove,
            ),
            isFalse,
          );
          expect(
            await cubit.modifySelectedOrderMetadata(
              title: '华东客户差旅报销',
              counterpartyId: 302, // 企图在有流水历史后篡改往来方 -> 0 发包硬拦截！
              counterpartyName: '沪上供应链商户',
            ),
            isFalse,
          );
          expect(harness.writeCalls, isEmpty);

          expect(
            await cubit.transitionSelectedOrder(
              FinanceOrderTransitionAction.close,
            ),
            isTrue,
          );
          expect(cubit.state.selectedOrderDetail?.status, equals(1000));
          expect(
            await cubit.transitionSelectedOrder(
              FinanceOrderTransitionAction.reopen,
            ),
            isTrue,
          );
          expect(cubit.state.selectedOrderDetail?.status, equals(200));

          // 6. 待核对单据 #7003 (status=200, REVIEW_REQUIRED, pendingAmount=null)：
          // 人工确认 reconciliation/confirm 后 reconciliationStatus 变 READY、note 清空，整型 status 保持 200 不变！
          await cubit.selectOrder(7003);
          expect(cubit.state.selectedOrderDetail?.pendingAmountMoney, isNull);
          expect(await cubit.confirmSelectedOrderReconciliation(), isTrue);
          expect(
            cubit.state.selectedOrderDetail?.reconciliationStatus,
            equals('READY'),
          );
          expect(cubit.state.selectedOrderDetail?.reconciliationNote, isNull);
          expect(cubit.state.selectedOrderDetail?.status, equals(200));

          // 7. VISITOR=3 角色权限校验：禁新建/禁修改（0 写请求），但导出核对 CSV 100% 畅通且带 UTF-8 BOM！
          harness.activeScopeCubit.switchActiveBookScope(
            groupId: 10,
            groupRole: GroupRole.visitor,
            bookId: 201,
            baseCurrency: 'CNY',
          );
          harness.recordedCalls.clear();
          expect(
            await cubit.createNewOrder(
              title: '访客越权新建',
              type: 1,
              counterpartyName: '某商户',
            ),
            isNull,
          );
          expect(harness.writeCalls, isEmpty);

          final DocumentExportResult? csvRes =
              await cubit.exportReconciliationCsv();
          expect(csvRes?.isExported, isTrue);
          final Uint8List exportedBytes =
              harness.exportPort.exportedRequests.single.bytes;
          expect(exportedBytes.sublist(0, 3), equals(<int>[0xEF, 0xBB, 0xBF]));
        },
      );
    },
  );

  group(
    'G-M4-02 11 行动作富化、借入单 WRITE_OFF 收入树、零待结清锁止、include/exclude 刷新 version、复制白名单硬阻断与 P5 直达闭环门禁',
    () {
      test(
        '借入单 pendingAmount=0 锁止本金结清/核销但开放利息费用；借入 WRITE_OFF 走收入树(2)；include/exclude 强制重拉 version；复制缺失动作 0 发包严禁回退 .first；P5 billId 并行直达原位确认',
        () async {
          final _OrderV2TlsHarness harness = await _OrderV2TlsHarness.start();
          addTearDown(harness.dispose);
          final FinanceOrdersCubit ordersCubit = harness.financeOrdersCubit;
          final QuickAddCubit quickAddCubit = harness.quickAddCubit;

          // 1. 借入债务单 #7002 (Type 3, status=200, READY, pendingAmount=0.00)：
          // 本金结清 LOAN_REPAY 与债务豁免 WRITE_OFF 必须锁止禁用，而 LOAN_IN / INTEREST_OUT / FEE 保持开放！
          await ordersCubit.selectOrder(7002);
          final Map<String, EnrichedOrderActionCapsuleDto> capsulesByCode =
              <String, EnrichedOrderActionCapsuleDto>{
            for (final EnrichedOrderActionCapsuleDto c
                in ordersCubit.state.enrichedActionCapsules)
              c.capability.actionCode: c,
          };
          expect(capsulesByCode.length, equals(5));
          expect(capsulesByCode['LOAN_REPAY']!.isEnabled, isFalse);
          expect(capsulesByCode['LOAN_REPAY']!.isLockedByZeroPending, isTrue);
          expect(capsulesByCode['WRITE_OFF']!.isEnabled, isFalse);
          expect(capsulesByCode['WRITE_OFF']!.isLockedByZeroPending, isTrue);
          expect(capsulesByCode['INTEREST_OUT']!.isEnabled, isTrue);
          expect(capsulesByCode['FEE']!.isEnabled, isTrue);

          // 当借入债务单有待结清本金 (pendingAmount=200.00) 时：WRITE_OFF（债务豁免）走收入分类树 (billType=2, CategoryTreeDomain.income)，禁选账户、强锁 confirm=true、必填备注！
          harness.ordersById[7002]!['pendingAmount'] = '200.00';
          await ordersCubit.selectOrder(7002);
          final FinanceOrderQuickAddContextDto loanInCtx =
              ordersCubit.state.selectedOrderDetail!.toQuickAddContext();
          expect(
            await quickAddCubit.enterCleanCreate(
              orderContext: loanInCtx,
              orderActionCode: 'WRITE_OFF',
            ),
            isTrue,
          );
          expect(quickAddCubit.state.billType, equals(2)); // 收入树！
          expect(quickAddCubit.state.selectedAccountId, isNull);
          expect(quickAddCubit.state.confirm, isTrue);

          // 超待结清余额 (250.00 > 200.00) 必须前置 0 发包硬拦截！
          harness.recordedCalls.clear();
          quickAddCubit
            ..onUserEditedMainExpression('250.00')
            ..selectPrimaryCategory(21)
            ..onUserEditedRemark('超额豁免拦截测试');
          expect(await quickAddCubit.submit(), isNull);
          expect(harness.writeCalls, isEmpty);

          // 合法 20.00 <= 200.00 提交成功
          quickAddCubit.onUserEditedMainExpression('20.00');
          final QuickAddCommitOutcome? woCommit = await quickAddCubit.submit();
          expect(woCommit, isNotNull);
          final Map<String, Object?> woWire =
              harness.writeCalls.last.multipartDataJson!;
          expect(woWire['billType'], equals(2));
          expect(woWire['accountId'], isNull);
          expect(woWire['confirm'], isTrue);
          expect(woWire['orderComponent'], equals('WRITE_OFF'));

          // 2. 分录复制白名单硬阻断（精确区分 Type 3 INTEREST_OUT vs FEE，缺失时 0 发包、绝不回退 allowedEntryActions.first！）
          // 源分录 #9003 为 INTEREST_OUT (billType=1, orderComponent='INTEREST')；
          // 服务端最新 allowedEntryActions 仅开放 ['FEE']（首项也是 billType=1 的 FEE！）
          harness.ordersById[7002]!['allowedEntryActions'] = <String>['FEE'];
          final FinanceOrderEntryDto interestEntry = ordersCubit.state.entries
              .firstWhere((FinanceOrderEntryDto e) => e.billId == 9003);
          harness.recordedCalls.clear();

          // (a) 从单据工作台点击「复制同款」-> 实时重拉详情发现 INTEREST_OUT 不在 ['FEE'] 中 -> 100% 硬阻断，不发打开意图、0 写请求！
          expect(
            await ordersCubit.launchCopyOrderEntryStrict(interestEntry),
            isFalse,
          );
          expect(harness.writeCalls, isEmpty);

          // (b) 即使向 QuickAddCubit.enterCopySameStyle 传入过期的旧缓存 loanInCtx（含 INTEREST_OUT），
          // QuickAddCubit 也会向服务端实时拉取最新 allowedEntryActions (['FEE']) 并 100% 硬阻断，绝不静默回退到 'FEE'！
          expect(
            await quickAddCubit.enterCopySameStyle(
              interestEntry.toFortuneBillDto(),
              orderContext: loanInCtx,
            ),
            isFalse,
          );
          expect(quickAddCubit.state.orderAction?.actionCode, isNot('FEE'));
          expect(harness.writeCalls, isEmpty);

          // 3. 旧账本 V0 历史分录 (#9002, orderLedgerVersion == 0) 禁止原位编辑（0 写请求）
          await ordersCubit.selectOrder(7001);
          final FinanceOrderEntryDto legacyV0Entry = ordersCubit.state.entries
              .firstWhere((FinanceOrderEntryDto e) => e.billId == 9002);
          harness.recordedCalls.clear();
          expect(ordersCubit.launchEditOrderEntry(legacyV0Entry), isFalse);
          expect(
            await quickAddCubit.enterEditExisting(
              legacyV0Entry.toFortuneBillDto(),
              orderContext:
                  ordersCubit.state.selectedOrderDetail!.toQuickAddContext(),
            ),
            isFalse,
          );
          expect(harness.writeCalls, isEmpty);

          // 4. PATCH /fortune/bill/{bookId}/{billId}/include|exclude 强制重拉单据详情刷新 version，随后紧接分录动作零 30011 冲突！
          final int verBeforeInclude =
              ordersCubit.state.selectedOrderDetail!.version;
          final FinanceOrderEntryDto activeV1Entry = ordersCubit.state.entries
              .firstWhere((FinanceOrderEntryDto e) => e.billId == 9001);
          expect(await ordersCubit.toggleEntryInclude(activeV1Entry), isTrue);
          final int verAfterInclude =
              ordersCubit.state.selectedOrderDetail!.version;
          expect(verAfterInclude, equals(verBeforeInclude + 1));

          // 紧接着执行 unconfirm -> 自动携带刷新后的最新 expectedVersion，一次成功无 30011！
          final FinanceOrderEntryDto refreshed9001 = ordersCubit.state.entries
              .firstWhere((FinanceOrderEntryDto e) => e.billId == 9001);
          expect(
            await ordersCubit.executeEntryLifecycleAction(
              entry: refreshed9001,
              action: FinanceOrderEntryLifecycleAction.unconfirm,
            ),
            isTrue,
          );
          expect(
            ordersCubit.state.selectedOrderDetail!.version,
            equals(verAfterInclude + 1),
          );

          // 5. P5 待确认单据分录 (confirm == false) billId 直达闭环（pageSize=100, entryStatus=ALL + 并行详情 + 原位确认入账！）
          final FinanceOrderQuickAddContextDto order7001Ctx =
              ordersCubit.state.selectedOrderDetail!.toQuickAddContext();
          expect(
            await quickAddCubit.enterCleanCreate(
              billType: 7,
              orderContext: order7001Ctx,
              orderActionCode: 'ADVANCE',
            ),
            isTrue,
          );
          quickAddCubit
            ..onUserEditedMainExpression('88.50')
            ..selectPrimaryCategory(11)
            ..selectPrimaryAccount(101)
            ..toggleConfirm(); // 置为 confirm = false 待确认分录！
          expect(quickAddCubit.state.confirm, isFalse);

          final QuickAddCommitOutcome? pendingOut =
              await quickAddCubit.submit();
          expect(pendingOut, isNotNull);
          final int pendingBillId = pendingOut!.billId;

          harness.recordedCalls.clear();
          await quickAddCubit.viewReceiptBillByExactId(
            harness.receiptOwnerCubit.state,
          );
          // 断言发出了带 billId & entryStatus=ALL & pageSize=100 的精确查询 + 单据详情查询
          final _RecordedOrderWireCall p5EntriesCall =
              harness.recordedCalls.singleWhere(
            (_RecordedOrderWireCall c) =>
                c.path == '/fortune/finance/order/v2/201/7001/entries' &&
                c.queryParameters['billId'] == '$pendingBillId',
          );
          expect(
            p5EntriesCall.queryParameters['billId'],
            equals('$pendingBillId'),
          );
          expect(p5EntriesCall.queryParameters['entryStatus'], equals('ALL'));
          expect(p5EntriesCall.queryParameters['pageSize'], equals('100'));
          expect(
            quickAddCubit.state.inspectedReceiptDetailBill?.billId,
            equals(pendingBillId),
          );
          expect(quickAddCubit.state.inspectedReceiptDetailBill?.confirm, isFalse);

          // 在回执详情弹窗原位确认入账 -> POST .../entries/{billId}/confirm
          expect(
            await quickAddCubit.confirmInspectedReceiptOrderEntry(),
            isTrue,
          );
          expect(quickAddCubit.state.inspectedReceiptDetailBill?.confirm, isTrue);

          // 工作台侧 locateOrderEntryDirectByBillId 同样高亮定位该分录
          final FinanceOrderEntryDto? located =
              await ordersCubit.locateOrderEntryDirectByBillId(
            orderId: 7001,
            billId: pendingBillId,
          );
          expect(located?.billId, equals(pendingBillId));
          expect(ordersCubit.state.highlightedEntryBillId, equals(pendingBillId));
        },
      );
    },
  );

  group(
    'G-M4-02 五姿态 UI 护栏：CLOSE(1000) 全 5 姿态 >=44x44pt「+ 新建记账」清空上下文、hideAmounts 零泄露、#12 灯箱与 360pt@3.0x 零溢出',
    () {
      testWidgets(
        '遍历手机/半折/双屏/平板双栏/平板三栏 5 姿态：CLOSE(1000) 恒显 >=44x44pt「+ 新建记账」并清空单据上下文；hideAmounts 视觉+语义零明文数字泄露；360x780@3.0x 零溢出',
        (WidgetTester tester) async {
          final _OrderV2TlsHarness harness =
              (await tester.runAsync<_OrderV2TlsHarness>(
            _OrderV2TlsHarness.start,
          ))!;
          addTearDown(() async {
            await tester.runAsync(harness.dispose);
          });

          await tester.runAsync(() async {
            await harness.financeOrdersCubit.loadWorkbench(focusOrderId: 7004);
          });

          Widget buildHost({
            required String postureKey,
            required Size size,
            List<DisplayFeature> features = const <DisplayFeature>[],
            double textScale = 1.0,
          }) {
            return MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<ActiveScopeCubit>.value(
                  value: harness.activeScopeCubit,
                ),
                BlocProvider<ReceiptOwnerCubit>.value(
                  value: harness.receiptOwnerCubit,
                ),
                BlocProvider<AmountMaskCubit>.value(
                  value: harness.amountMaskCubit,
                ),
                BlocProvider<BusinessModalHostCubit>.value(
                  value: harness.modalHostCubit,
                ),
                BlocProvider<BillStreamCoordinationCubit>.value(
                  value: harness.coordinationCubit,
                ),
                BlocProvider<FinanceOrdersCubit>.value(
                  value: harness.financeOrdersCubit,
                ),
                BlocProvider<QuickAddCubit>.value(value: harness.quickAddCubit),
              ],
              child: MaterialApp(
                locale: const Locale('zh'),
                theme: buildFortuneThemeData(brightness: Brightness.light),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                home: MediaQuery(
                  data: MediaQueryData(
                    size: size,
                    displayFeatures: features,
                    textScaler: HigTypographyScale.fromSystemScaler(
                      TextScaler.linear(textScale),
                    ),
                  ),
                  child: AdaptivePostureShell(
                    key: ValueKey<String>('shell_$postureKey'),
                    toastController: harness.toastController,
                    quickAddCubit: harness.quickAddCubit,
                    financeOrdersCubit: harness.financeOrdersCubit,
                    initialNavIndex: 2,
                  ),
                ),
              ),
            );
          }

          final List<(String, Size, List<DisplayFeature>)> fivePostures =
              <(String, Size, List<DisplayFeature>)>[
            ('phoneHandheld', const Size(390, 844), const <DisplayFeature>[]),
            (
              'foldableTabletopHalfOpened',
              const Size(840, 900),
              const <DisplayFeature>[
                DisplayFeature(
                  bounds: Rect.fromLTWH(0, 438, 840, 24),
                  type: DisplayFeatureType.hinge,
                  state: DisplayFeatureState.postureHalfOpened,
                ),
              ],
            ),
            (
              'foldableBookDualWing',
              const Size(1080, 900),
              const <DisplayFeature>[
                DisplayFeature(
                  bounds: Rect.fromLTWH(528, 0, 24, 900),
                  type: DisplayFeatureType.hinge,
                  state: DisplayFeatureState.postureFlat,
                ),
              ],
            ),
            ('tabletDualPane', const Size(768, 1024), const <DisplayFeature>[]),
            (
              'tabletThreeColumn',
              const Size(1180, 820),
              const <DisplayFeature>[],
            ),
          ];

          for (final (String name, Size sz, List<DisplayFeature> feats)
              in fivePostures) {
            tester.view.physicalSize = sz;
            tester.view.devicePixelRatio = 1.0;

            // 先给 QuickAdd 预置一个旧单据上下文，验证点击 CLOSE(1000)「+ 新建记账」后被彻底清空！
            await tester.runAsync(() async {
              await harness.quickAddCubit.enterCleanCreate(
                billType: 7,
                orderContext:
                    FinanceOrderDetailDto.fromJson(harness.ordersById[7001]!)
                        .toQuickAddContext(),
                orderActionCode: 'ADVANCE',
              );
            });
            expect(harness.quickAddCubit.state.orderContext, isNotNull);

            await tester.pumpWidget(buildHost(postureKey: name, size: sz, features: feats));
            await tester.pumpAndSettle();

            // 切换到资产 Tab 的「报销与借贷单据」分段
            final Finder ordersSeg = find.byKey(
              const ValueKey<String>('assets_tab_segment_orders'),
            );
            await tester.ensureVisible(ordersSeg);
            await tester.tap(ordersSeg);
            await tester.pumpAndSettle();

            final Finder closedCleanBtn = find.byKey(
              const ValueKey<String>('finance_order_closed_clean_quick_add_btn'),
            );
            if (closedCleanBtn.evaluate().isEmpty) {
              await tester.scrollUntilVisible(
                closedCleanBtn,
                160.0,
                scrollable: find.descendant(
                  of: find.byKey(
                    const ValueKey<String>('finance_order_detail_pane_7004'),
                  ),
                  matching: find.byType(Scrollable),
                ),
              );
            }
            await tester.ensureVisible(closedCleanBtn);
            await tester.pumpAndSettle();
            expect(
              closedCleanBtn,
              findsOneWidget,
              reason: '姿态 $name 下归档单据必须渲染「+ 新建记账」按钮',
            );

            final Size btnSize = tester.getSize(closedCleanBtn);
            expect(btnSize.width, greaterThanOrEqualTo(44.0));
            expect(btnSize.height, greaterThanOrEqualTo(44.0));

            await tester.tap(closedCleanBtn);
            await tester.pumpAndSettle();

            expect(
              harness.quickAddCubit.state.orderContext,
              isNull,
              reason: '姿态 $name 点击归档单「+ 新建记账」必须彻底清空单据上下文',
            );
            expect(harness.quickAddCubit.state.orderAction, isNull);
            expect(harness.quickAddCubit.state.billType, equals(1));
          }

          // 验证 #7001 票据附件灯箱 (#12 goods_lightbox) 与 hideAmounts 全量掩码零泄露 + 360x780@3.0x 零像素溢出
          await tester.runAsync(() async {
            await harness.financeOrdersCubit.selectOrder(7001);
          });
          harness.amountMaskCubit.setHideAmounts(true);

          tester.view.physicalSize = const Size(360, 780);
          tester.view.devicePixelRatio = 1.0;
          await tester.pumpWidget(
            MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<ActiveScopeCubit>.value(
                  value: harness.activeScopeCubit,
                ),
                BlocProvider<AmountMaskCubit>.value(
                  value: harness.amountMaskCubit,
                ),
                BlocProvider<BusinessModalHostCubit>.value(
                  value: harness.modalHostCubit,
                ),
                BlocProvider<FinanceOrdersCubit>.value(
                  value: harness.financeOrdersCubit,
                ),
              ],
              child: MaterialApp(
                locale: const Locale('zh'),
                theme: buildFortuneThemeData(brightness: Brightness.light),
                home: MediaQuery(
                  data: MediaQueryData(
                    size: const Size(360, 780),
                    textScaler: HigTypographyScale.fromSystemScaler(
                      const TextScaler.linear(3.0),
                    ),
                  ),
                  child: Scaffold(
                    body: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        const FinanceOrdersScreen(autoLoadOnMount: false),
                        BusinessModalDispatcher(
                          posture: PostureMetrics.resolve(
                            viewportSize: const Size(360, 780),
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
          expect(tester.takeException(), isNull);

          // hideAmounts == true 时，单据 10 项指标金额 (500.80 / 350.80 / 520.80 / 150.00) 严禁泄露在任何 Text 或 Semantics 节点中
          for (final Element el in find.byType(Text).evaluate()) {
            final Text txt = el.widget as Text;
            final String content = txt.data ?? txt.textSpan?.toPlainText() ?? '';
            expect(content.contains('350.80'), isFalse);
            expect(content.contains('500.80'), isFalse);
            expect(content.contains('520.80'), isFalse);
          }
          final SemanticsHandle semHandle = tester.ensureSemantics();
          await tester.pump();
          final SemanticsNode rootSem =
              tester.getSemantics(find.byType(FinanceOrdersScreen));
          void checkNode(SemanticsNode node) {
            expect(node.label.contains('350.80'), isFalse);
            expect(node.label.contains('500.80'), isFalse);
            node.visitChildren((SemanticsNode child) {
              checkNode(child);
              return true;
            });
          }
          checkNode(rootSem);
          semHandle.dispose();

          // 点击分录 #9001「查看票据」唤起 #12 goods_lightbox（3.0x 大字阶 ListView 懒加载滚动定位）
          final Finder filesBtn = find.byKey(
            const ValueKey<String>('order_entry_files_btn_9001'),
          );
          await tester.scrollUntilVisible(
            filesBtn,
            240.0,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.ensureVisible(filesBtn);
          await tester.pumpAndSettle();
          await tester.runAsync(() async {
            await tester.tap(filesBtn);
            await tester.pump();
            await Future<void>.delayed(const Duration(milliseconds: 120));
          });
          await tester.pumpAndSettle();
          expect(
            harness.modalHostCubit.state.activeRequest?.kind,
            equals(BusinessModalKind.goodsLightbox),
          );

          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });
        },
      );
    },
  );
}

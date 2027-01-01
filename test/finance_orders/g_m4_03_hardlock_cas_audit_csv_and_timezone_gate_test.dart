import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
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
  String tag = 'm4p2',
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



class _RecordedWireCall {
  const _RecordedWireCall({
    required this.method,
    required this.path,
    required this.queryParameters,
    required this.headers,
    this.jsonBody,
    this.multipartDataJson,
  });

  final String method;
  final String path;
  final Map<String, String> queryParameters;
  final Map<String, String> headers;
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

/// 断言整棵 Widget 树（`Text`、`RichText`、`SelectableText`、`EditableText`）与 `Semantics` 树中
/// 任何敏感金额原值子串的出现次数均严格为 `0`！
void _assertZeroRawAmountLeaksInWidgetAndSemanticsTree(
  WidgetTester tester, {
  required Finder rootFinder,
  required List<String> forbiddenAmountTokens,
}) {
  for (final Element el in find.byType(Text).evaluate()) {
    final Text w = el.widget as Text;
    final String content = w.data ?? w.textSpan?.toPlainText() ?? '';
    for (final String token in forbiddenAmountTokens) {
      expect(
        content.contains(token),
        isFalse,
        reason: 'Text 节点严禁泄漏原始金额 "$token"，实际文本: $content',
      );
    }
  }
  for (final Element el in find.byType(RichText).evaluate()) {
    final RichText w = el.widget as RichText;
    final String content = w.text.toPlainText();
    for (final String token in forbiddenAmountTokens) {
      expect(
        content.contains(token),
        isFalse,
        reason: 'RichText 节点严禁泄漏原始金额 "$token"，实际文本: $content',
      );
    }
  }
  for (final Element el in find.byType(SelectableText).evaluate()) {
    final SelectableText w = el.widget as SelectableText;
    final String content = w.data ?? w.textSpan?.toPlainText() ?? '';
    for (final String token in forbiddenAmountTokens) {
      expect(
        content.contains(token),
        isFalse,
        reason: 'SelectableText 节点严禁泄漏原始金额 "$token"，实际文本: $content',
      );
    }
  }
  for (final Element el in find.byType(EditableText).evaluate()) {
    final EditableText w = el.widget as EditableText;
    final String content = w.controller.text;
    for (final String token in forbiddenAmountTokens) {
      expect(
        content.contains(token),
        isFalse,
        reason: 'EditableText 节点严禁泄漏原始金额 "$token"，实际文本: $content',
      );
    }
  }

  final SemanticsHandle semHandle = tester.ensureSemantics();
  try {
    final SemanticsNode rootSem = tester.getSemantics(rootFinder);
    void visitSem(SemanticsNode node) {
      final String combined =
          '${node.label} ${node.value} ${node.increasedValue} ${node.decreasedValue}';
      for (final String token in forbiddenAmountTokens) {
        expect(
          combined.contains(token),
          isFalse,
          reason: 'Semantics 节点严禁泄漏原始金额 "$token"，实际语义: $combined',
        );
      }
      node.visitChildren((SemanticsNode child) {
        visitSem(child);
        return true;
      });
    }

    visitSem(rootSem);
  } finally {
    semHandle.dispose();
  }
}

class _M4P2TlsHarness {
  _M4P2TlsHarness._({
    required this.server,
    required this.apiClient,
    required this.clockTracker,
    required this.activeScopeCubit,
    required this.receiptOwnerCubit,
    required this.amountMaskCubit,
    required this.modalHostCubit,
    required this.coordinationCubit,
    required this.toastController,
    required this.exportPort,
    required this.encryptedStore,
    required this.financeOrdersApiService,
    required this.financeOrdersCubit,
    required this.quickAddCubit,
  });

  final HttpServer server;
  final FortuneApiClient apiClient;
  final TrustedServerClockTracker clockTracker;
  final ActiveScopeCubit activeScopeCubit;
  final ReceiptOwnerCubit receiptOwnerCubit;
  final AmountMaskCubit amountMaskCubit;
  final BusinessModalHostCubit modalHostCubit;
  final BillStreamCoordinationCubit coordinationCubit;
  final MaskedToastController toastController;
  final _MemoryDocumentExportPort exportPort;
  final EncryptedDraftAndPendingStore encryptedStore;
  final FinanceOrdersApiService financeOrdersApiService;
  final FinanceOrdersCubit financeOrdersCubit;
  final QuickAddCubit quickAddCubit;

  final List<_RecordedWireCall> recordedCalls = <_RecordedWireCall>[];
  final Map<int, Map<String, Object?>> ordersById =
      <int, Map<String, Object?>>{};
  final Map<int, List<Map<String, Object?>>> entriesByOrderId =
      <int, List<Map<String, Object?>>>{};
  final Map<int, List<Map<String, Object?>>> auditLogsByOrderId =
      <int, List<Map<String, Object?>>>{};
  List<Map<String, Object?>> reconciliationRows = <Map<String, Object?>>[];

  /// 控制服务端模拟行为开关（模拟弱网 503、幂等重放命中、30016 同键异参冲突、自定义权威 HTTP Date）。
  DateTime serverHttpDateUtc = DateTime.utc(2026, 12, 25, 2, 30); // 上海 2026-12-25 10:30:00 / 纽约 2026-12-24 21:30:00
  bool failNextOrderEntryWriteWith503 = false;
  final Set<String> force30016RequestIds = <String>{};
  final Map<String, Map<String, Object?>> idempotentOrderEntryReceipts =
      <String, Map<String, Object?>>{};
  Uint8List? customBinaryExportCsvBytes;
  int _nextBillId = 9600;

  List<_RecordedWireCall> get writeCalls => recordedCalls
      .where((_RecordedWireCall c) => c.isWriteMutation)
      .toList(growable: false);

  static Future<_M4P2TlsHarness> start({
    GroupRole initialRole = GroupRole.owner,
    String serverTimezone = 'Asia/Shanghai',
    DateTime? initialServerUtc,
  }) async {
    final HttpServer server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      _buildTlsServerContext(),
    );

    final InMemorySecureVault vault = InMemorySecureVault();
    final InMemoryLegacyPreferencesDriver prefs = InMemoryLegacyPreferencesDriver();
    final EncryptedDraftAndPendingStore encryptedStore =
        EncryptedDraftAndPendingStore(
      preferencesDriver: prefs,
      keyringStore: DraftKeyringStore(secureVault: vault),
    );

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

    final DateTime anchorUtc =
        (initialServerUtc ?? DateTime.utc(2026, 12, 25, 2, 30)).toUtc();
    final TrustedServerClockTracker clockTracker = TrustedServerClockTracker(
      monotonicMillisProvider: () => 1000,
    )..recordAuthenticatedHttpDateHeader(HttpDate.format(anchorUtc));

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
        username: 'auditor_m4_p2',
        groupId: 10,
        groupRole: initialRole,
        bookId: 201,
        serverTimezone: serverTimezone,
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
      clockTrackerProvider: () => clockTracker,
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
      encryptedStore: encryptedStore,
      receiptOwnerCubit: receiptOwnerCubit,
      coordinationCubit: coordinationCubit,
      toastController: toastController,
      clockTrackerProvider: () => clockTracker,
    );

    final _M4P2TlsHarness harness = _M4P2TlsHarness._(
      server: server,
      apiClient: apiClient,
      clockTracker: clockTracker,
      activeScopeCubit: activeScopeCubit,
      receiptOwnerCubit: receiptOwnerCubit,
      amountMaskCubit: amountMaskCubit,
      modalHostCubit: modalHostCubit,
      coordinationCubit: coordinationCubit,
      toastController: toastController,
      exportPort: exportPort,
      encryptedStore: encryptedStore,
      financeOrdersApiService: financeOrdersApiService,
      financeOrdersCubit: financeOrdersCubit,
      quickAddCubit: quickAddCubit,
    )..serverHttpDateUtc = anchorUtc;

    harness._seedM4P2Fixtures();
    server.listen(harness._handleHttpRequest);
    await quickAddCubit.refreshBookAndGroupMetadata();
    return harness;
  }

  void _seedM4P2Fixtures() {
    // 1. 反例 A (#7301): reconciliationStatus == 'REVIEW_REQUIRED'，服务端仍带残留 allowedEntryActions 与 canEdit=true
    ordersById[7301] = <String, Object?>{
      'orderId': 7301,
      'bookId': 201,
      'title': '历史迁移借出核对单A',
      'type': 2,
      'typeDesc': '借出债权单',
      'status': 200,
      'statusDesc': '进行中',
      'counterpartyId': 301,
      'counterpartyName': '远航供应链商户',
      'currencyCode': 'CNY',
      'dueDate': '2026-12-20',
      'submitTime': '2026-11-15 09:00:00',
      'remark': '迁移自动核对异常',
      'version': 2,
      'reconciliationStatus': 'REVIEW_REQUIRED',
      'reconciliationNote': '历史回填结清失衡（CALCULATION_INVALID），需人工核对确认',
      'settlementState': 'REVIEW_REQUIRED',
      'pendingEntryCount': 0,
      'overdue': false,
      'canEdit': true,
      'canDelete': false,
      'canClose': true,
      'canReopen': false,
      'outAmount': '900.00',
      'inAmount': '100.00',
      'issuedAmount': null,
      'settledAmount': null,
      'adjustedAmount': null,
      'pendingAmount': null,
      'interestIncome': null,
      'interestExpense': null,
      'feeAmount': null,
      'netCostOrIncome': null,
      'allowedEntryActions': <String>['LOAN_OUT', 'LOAN_RECOVER', 'FEE'],
    };
    entriesByOrderId[7301] = <Map<String, Object?>>[
      <String, Object?>{
        'billId': 9301,
        'bookId': 201,
        'orderId': 7301,
        'title': '历史借出款',
        'tradeTime': '2026-11-15 10:00:00',
        'accountId': 101,
        'accountName': '招商储蓄卡',
        'amount': '900.00',
        'currencyCode': 'CNY',
        'billType': 9,
        'confirm': true,
        'include': true,
        'categoryAmountPair': <Map<String, Object?>>[
          <String, Object?>{
            'categoryId': 11,
            'categoryName': '差旅交通',
            'amount': '900.00',
          },
        ],
        'orderComponent': 'PRINCIPAL',
        'orderLedgerVersion': 1,
        'recycleBin': false,
        'allowedActions': <String>['EDIT', 'UNCONFIRM', 'VOID', 'COPY'],
      },
    ];

    // 2. 反例 B (#7302): 精准复现服务端 FinanceOrderDetailAssembler.java:82,87 陷阱！
    // reconciliationStatus == 'READY' && status == 200 && pendingAmount == null，
    // 服务端依然下发 allowedEntryActions: ['ADVANCE', 'REIMBURSE', 'FEE'] 且 canEdit: true, canClose: true！
    ordersById[7302] = <String, Object?>{
      'orderId': 7302,
      'bookId': 201,
      'title': '快照缺失报销陷阱单B',
      'type': 1,
      'typeDesc': '费用报销单',
      'status': 200,
      'statusDesc': '进行中',
      'counterpartyId': 301,
      'counterpartyName': '携程商旅商户',
      'currencyCode': 'CNY',
      'dueDate': '2026-12-24',
      'submitTime': '2026-12-01 09:00:00',
      'remark': 'READY但快照缺失陷阱',
      'version': 3,
      'reconciliationStatus': 'READY',
      'reconciliationNote': '账本汇总快照尚未构建完成（pendingAmount == null）',
      'settlementState': 'REVIEW_REQUIRED',
      'pendingEntryCount': 1,
      'overdue': false,
      'canEdit': true,
      'canDelete': true,
      'canClose': true,
      'canReopen': false,
      'outAmount': '420.00',
      'inAmount': '0.00',
      'issuedAmount': null,
      'settledAmount': null,
      'adjustedAmount': null,
      'pendingAmount': null,
      'interestIncome': null,
      'interestExpense': null,
      'feeAmount': null,
      'netCostOrIncome': null,
      'allowedEntryActions': <String>['ADVANCE', 'REIMBURSE', 'FEE'],
    };
    entriesByOrderId[7302] = <Map<String, Object?>>[
      <String, Object?>{
        'billId': 9302,
        'bookId': 201,
        'orderId': 7302,
        'title': '机票垫付分录',
        'tradeTime': '2026-12-02 08:30:00',
        'accountId': 101,
        'accountName': '招商储蓄卡',
        'amount': '420.00',
        'currencyCode': 'CNY',
        'billType': 7,
        'confirm': false,
        'include': false,
        'categoryAmountPair': <Map<String, Object?>>[
          <String, Object?>{
            'categoryId': 11,
            'categoryName': '差旅交通',
            'amount': '420.00',
          },
        ],
        'orderComponent': 'PRINCIPAL',
        'orderLedgerVersion': 1,
        'recycleBin': false,
        'allowedActions': <String>['EDIT', 'CONFIRM', 'VOID', 'COPY'],
      },
    ];

    // 3. 正例防死锁 (#7303): 新建空草稿单 INIT=100, reconciliationStatus='READY', pendingAmount='0.00', settlementState='EMPTY'
    ordersById[7303] = <String, Object?>{
      'orderId': 7303,
      'bookId': 201,
      'title': '新建预立项空草稿报销单',
      'type': 1,
      'typeDesc': '费用报销单',
      'status': 100,
      'statusDesc': '预立项草稿',
      'counterpartyId': 301,
      'counterpartyName': '滴滴企业版商户',
      'currencyCode': 'CNY',
      'dueDate': '2026-12-30',
      'submitTime': null,
      'remark': '首笔立项草稿',
      'version': 1,
      'reconciliationStatus': 'READY',
      'reconciliationNote': null,
      'settlementState': 'EMPTY',
      'pendingEntryCount': 0,
      'overdue': false,
      'canEdit': true,
      'canDelete': true,
      'canClose': false,
      'canReopen': false,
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
      'allowedEntryActions': <String>['ADVANCE', 'FEE'],
    };
    entriesByOrderId[7303] = <Map<String, Object?>>[];

    // 4. 并发 CAS 进行中单 (#7310) 与待并发归档单 (#7311) + 跨时区逾期测试单 (#7321 / #7322 / #7323)
    ordersById[7310] = <String, Object?>{
      'orderId': 7310,
      'bookId': 201,
      'title': '华南巡展进行中报销单',
      'type': 1,
      'typeDesc': '费用报销单',
      'status': 200,
      'statusDesc': '进行中',
      'counterpartyId': 301,
      'counterpartyName': '携程商旅商户',
      'currencyCode': 'CNY',
      'dueDate': '2026-12-28',
      'submitTime': '2026-12-10 10:00:00',
      'remark': '巡展预算池',
      'version': 3,
      'reconciliationStatus': 'READY',
      'settlementState': 'PARTIAL',
      'pendingEntryCount': 0,
      'overdue': false,
      'canEdit': true,
      'canDelete': false,
      'canClose': true,
      'canReopen': false,
      'outAmount': '600.00',
      'inAmount': '100.00',
      'issuedAmount': '600.00',
      'settledAmount': '100.00',
      'adjustedAmount': '0.00',
      'pendingAmount': '500.00',
      'interestIncome': '0.00',
      'interestExpense': '0.00',
      'feeAmount': '0.00',
      'netCostOrIncome': '0.00',
      'allowedEntryActions': <String>[
        'ADVANCE',
        'REIMBURSE',
        'FEE',
        'WRITE_OFF',
      ],
    };
    entriesByOrderId[7310] = <Map<String, Object?>>[];

    ordersById[7311] = <String, Object?>{
      'orderId': 7311,
      'bookId': 201,
      'title': '即将并发关闭的报销单',
      'type': 1,
      'typeDesc': '费用报销单',
      'status': 200,
      'statusDesc': '进行中',
      'counterpartyId': 301,
      'counterpartyName': '滴滴企业版商户',
      'currencyCode': 'CNY',
      'dueDate': '2026-12-26',
      'submitTime': '2026-12-08 09:00:00',
      'remark': '并发归档验证',
      'version': 3,
      'reconciliationStatus': 'READY',
      'settlementState': 'PARTIAL',
      'pendingEntryCount': 0,
      'overdue': false,
      'canEdit': true,
      'canDelete': false,
      'canClose': true,
      'canReopen': false,
      'outAmount': '300.00',
      'inAmount': '0.00',
      'issuedAmount': '300.00',
      'settledAmount': '0.00',
      'adjustedAmount': '0.00',
      'pendingAmount': '300.00',
      'interestIncome': '0.00',
      'interestExpense': '0.00',
      'feeAmount': '0.00',
      'netCostOrIncome': '0.00',
      'allowedEntryActions': <String>[
        'ADVANCE',
        'REIMBURSE',
        'FEE',
        'WRITE_OFF',
      ],
    };
    entriesByOrderId[7311] = <Map<String, Object?>>[];

    // 审计脱敏测试数据（挂在 #7310 上，覆盖 orderAuditSnapshot 13键、reconciliationAuditSnapshot 10键、billAuditSnapshot 8键与损坏 JSON 兜底）
    auditLogsByOrderId[7310] = <Map<String, Object?>>[
      <String, Object?>{
        'id': 501,
        'orderId': 7310,
        'billId': null,
        'action': 'RECONCILE_CONFIRM',
        'beforeJson': jsonEncode(<String, Object?>{
          'orderId': 7310,
          'bookId': 201,
          'currencyCode': 'CNY',
          'counterpartyName': '携程商旅商户',
          'outAmount': '8800.50',
          'inAmount': '3200.25',
          'adjustedAmount': '150.00',
          'version': 1,
          'reconciliationStatus': 'REVIEW_REQUIRED',
          'reconciliationNote': '历史待确认',
        }),
        'afterJson': jsonEncode(<String, Object?>{
          'orderId': 7310,
          'bookId': 201,
          'currencyCode': 'CNY',
          'counterpartyName': '携程商旅商户',
          'outAmount': '8800.50',
          'inAmount': '3200.25',
          'adjustedAmount': '150.00',
          'version': 2,
          'reconciliationStatus': 'READY',
          'reconciliationNote': null,
        }),
        'creatorId': 1001,
        'createTime': '2026-12-11 10:00:00',
      },
      <String, Object?>{
        'id': 502,
        'orderId': 7310,
        'billId': 9510,
        'action': 'ADD',
        'beforeJson': null,
        'afterJson': jsonEncode(<String, Object?>{
          'billId': 9510,
          'accountId': 101,
          'amount': '1600.00',
          'confirm': true,
          'recycleBin': false,
          'orderComponent': 'PRINCIPAL',
          'pendingAmount': '5450.25',
          'settlementState': 'PARTIAL',
        }),
        'creatorId': 1001,
        'createTime': '2026-12-12 14:20:00',
      },
      <String, Object?>{
        'id': 503,
        'orderId': 7310,
        'billId': 9511,
        'action': 'MODIFY',
        'beforeJson': '{"billId": 9511, "feeAmount": "77.99", broken_tail',
        'afterJson': jsonEncode(<String, Object?>{
          'orderId': 7310,
          'bookId': 201,
          'title': '华南巡展进行中报销单',
          'type': 1,
          'status': 200,
          'counterpartyId': 301,
          'counterpartyName': '携程商旅商户',
          'currencyCode': 'CNY',
          'dueDate': '2026-12-28',
          'remark': '巡展预算池',
          'version': 3,
          'reconciliationStatus': 'READY',
          'closeTime': null,
        }),
        'creatorId': 1001,
        'createTime': '2026-12-13 16:45:00',
      },
    ];

    // 18 类核对异常全集工作台数据（拆分为 3 行覆盖全部 18 个枚举值 + 空 accountIds + 多币种 + 公式注入 note）
    final List<String> all18Codes = FinanceOrderReconciliationIssue.values
        .map((FinanceOrderReconciliationIssue e) => e.wireCode)
        .toList(growable: false);
    reconciliationRows = <Map<String, Object?>>[
      <String, Object?>{
        'orderId': 7301,
        'billId': null,
        'bookId': 201,
        'issueCodes': all18Codes.sublist(0, 6),
        'version': 2,
        'originalStatus': 200,
        'originalOutAmount': '900.00',
        'originalInAmount': '100.00',
        'candidateIssuedAmount': '900.00',
        'candidateSettledAmount': '100.00',
        'candidatePendingAmount': '800.00',
        'accountIds': <int>[101, 202],
        'currencyCodes': <String>['CNY', 'USD'],
        'cashEffectKnown': true,
        'note': '=SUM(A1,B1)',
      },
      <String, Object?>{
        'orderId': 7302,
        'billId': 9302,
        'bookId': 201,
        'issueCodes': all18Codes.sublist(6, 12),
        'version': 3,
        'originalStatus': 200,
        'originalOutAmount': '420.00',
        'originalInAmount': '0.00',
        'candidateIssuedAmount': null,
        'candidateSettledAmount': null,
        'candidatePendingAmount': null,
        'accountIds': const <int>[],
        'currencyCodes': <String>['CNY'],
        'cashEffectKnown': false,
        'note': '历史快照缺失待确认',
      },
      <String, Object?>{
        'orderId': null,
        'billId': 9988,
        'bookId': 201,
        'issueCodes': all18Codes.sublist(12, 18),
        'version': null,
        'originalStatus': null,
        'originalOutAmount': '330.40',
        'originalInAmount': null,
        'candidateIssuedAmount': null,
        'candidateSettledAmount': null,
        'candidatePendingAmount': null,
        'accountIds': null,
        'currencyCodes': <String>['CNY'],
        'cashEffectKnown': false,
        'note': null,
      },
    ];
  }

  Future<void> _handleHttpRequest(HttpRequest req) async {
    final BytesBuilder bb = BytesBuilder(copy: false);
    await for (final List<int> chunk in req) {
      bb.add(chunk);
    }
    final Uint8List rawBytes = bb.takeBytes();
    final String contentType =
        req.headers.value(HttpHeaders.contentTypeHeader) ?? '';

    Map<String, Object?>? parsedJson;
    Map<String, Object?>? multipartData;
    if (contentType.toLowerCase().contains('multipart/form-data')) {
      multipartData = _extractMultipartDataJson(rawBytes, contentType);
    } else if (rawBytes.isNotEmpty) {
      try {
        final Object? dec = jsonDecode(utf8.decode(rawBytes));
        if (dec is Map) {
          parsedJson = dec.map(
            (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
          );
        }
      } on Object {
        parsedJson = null;
      }
    }

    final Map<String, String> flatHeaders = <String, String>{};
    req.headers.forEach((String name, List<String> values) {
      flatHeaders[name.toLowerCase()] = values.join(',');
    });

    final String method = req.method.toUpperCase();
    final String path = req.uri.path;
    recordedCalls.add(
      _RecordedWireCall(
        method: method,
        path: path,
        queryParameters: Map<String, String>.of(req.uri.queryParameters),
        headers: flatHeaders,
        jsonBody: parsedJson,
        multipartDataJson: multipartData,
      ),
    );

    void sendEnvelope({
      required int code,
      required String msg,
      Object? data,
      bool replayed = false,
      int httpStatus = 200,
    }) {
      req.response
        ..statusCode = httpStatus
        ..headers.set(HttpHeaders.dateHeader, HttpDate.format(serverHttpDateUtc))
        ..headers.contentType = ContentType.json;
      if (replayed) {
        req.response.headers.set('X-Fortune-Idempotent-Replayed', 'true');
      }
      req.response
        ..write(
          jsonEncode(<String, Object?>{
            'code': code,
            'msg': msg,
            'data': data,
          }),
        )
        ..close();
    }

    // 字典与账户基础依赖桩
    if (method == 'GET' && (path == '/fortune/category/getEnableList' || path == '/fortune/category/201/getEnableList')) {
      final int catType =
          int.tryParse(req.uri.queryParameters['categoryType'] ?? '1') ?? 1;
      sendEnvelope(
        code: 0,
        msg: 'ok',
        data: catType == 1
            ? <Map<String, Object?>>[
                <String, Object?>{
                  'categoryId': 11,
                  'categoryName': '差旅交通',
                  'categoryType': 1,
                  'enable': true,
                },
              ]
            : <Map<String, Object?>>[
                <String, Object?>{
                  'categoryId': 21,
                  'categoryName': '报销回款分类',
                  'categoryType': 2,
                  'enable': true,
                },
              ],
      );
      return;
    }
    if (method == 'GET' && (path == '/fortune/tag/getEnableList' || path == '/fortune/tag/201/getEnableList')) {
      sendEnvelope(code: 0, msg: 'ok', data: const <Object?>[]);
      return;
    }
    if (method == 'GET' && (path == '/fortune/payee/getEnableList' || path == '/fortune/payee/201/getEnableList')) {
      sendEnvelope(
        code: 0,
        msg: 'ok',
        data: <Map<String, Object?>>[
          <String, Object?>{
            'payeeId': 301,
            'payeeName': '携程商旅商户',
            'canExpense': true,
            'canIncome': true,
            'enable': true,
          },
        ],
      );
      return;
    }
    if (method == 'GET' && (path == '/fortune/book/getEnableMemberList' || path == '/fortune/member/201/getEnableList')) {
      sendEnvelope(code: 0, msg: 'ok', data: const <Object?>[]);
      return;
    }
    if (method == 'GET' && (path == '/fortune/account/getEnableList' || path == '/fortune/account/10/getEnableList')) {
      sendEnvelope(
        code: 0,
        msg: 'ok',
        data: <Map<String, Object?>>[
          <String, Object?>{
            'accountId': 101,
            'accountName': '招商储蓄卡',
            'accountType': 1,
            'currencyCode': 'CNY',
            'balance': '20000.00',
            'canExpense': true,
            'canIncome': true,
            'canTransferOut': true,
            'canTransferIn': true,
            'include': true,
            'enable': true,
          },
        ],
      );
      return;
    }

    // 普通流水新增桩（用于验证安全出口 ③「转为普通流水草稿」后直接入账）
    if (method == 'POST' && path == '/fortune/bill/add') {
      final int newId = ++_nextBillId;
      sendEnvelope(code: 0, msg: 'ok', data: newId);
      return;
    }

    // 单据列表分页
    if (method == 'GET' && path == '/fortune/finance/order/v2/page') {
      final List<Map<String, Object?>> list = ordersById.values.toList();
      sendEnvelope(
        code: 0,
        msg: 'ok',
        data: <String, Object?>{'rows': list, 'total': list.length},
      );
      return;
    }

    // 单据选择器 options（仅返回 READY 且非硬锁、status in {100,200} 的可用单据）
    if (method == 'GET' && path == '/fortune/finance/order/v2/201/options') {
      final List<Map<String, Object?>> opts = ordersById.values.where(
        (Map<String, Object?> o) {
          final int st = o['status'] as int? ?? 0;
          return (st == 100 || st == 200) &&
              o['reconciliationStatus'] == 'READY' &&
              o['pendingAmount'] != null;
        },
      ).toList();
      sendEnvelope(
        code: 0,
        msg: 'ok',
        data: <String, Object?>{'rows': opts, 'total': opts.length},
      );
      return;
    }

    // 单据汇总
    if (method == 'GET' && path == '/fortune/finance/order/v2/201/summary') {
      sendEnvelope(
        code: 0,
        msg: 'ok',
        data: <String, Object?>{
          'currencyCode': 'CNY',
          'receivableAmount': '0.00',
          'payableAmount': '0.00',
          'reimbursementAmount': '800.00',
          'overdueReceivableAmount': '0.00',
          'overduePayableAmount': '0.00',
          'overdueReimbursementAmount': '0.00',
          'receivableCount': 0,
          'payableCount': 0,
          'reimbursementCount': 3,
          'pendingEntryCount': 1,
          'reviewRequiredCount': 2,
          'orphanLegacyBillCount': 1,
          'asOfDate': '2026-12-25',
        },
      );
      return;
    }

    // 核对工作台列表（支持分页）
    if (method == 'GET' &&
        path == '/fortune/finance/order/v2/201/reconciliation') {
      final int pageNum =
          int.tryParse(req.uri.queryParameters['pageNum'] ?? '1') ?? 1;
      final int pageSize =
          int.tryParse(req.uri.queryParameters['pageSize'] ?? '50') ?? 50;
      final int start = ((pageNum - 1) * pageSize).clamp(0, reconciliationRows.length);
      final int end = (start + pageSize).clamp(0, reconciliationRows.length);
      sendEnvelope(
        code: 0,
        msg: 'ok',
        data: <String, Object?>{
          'rows': reconciliationRows.sublist(start, end),
          'total': reconciliationRows.length,
        },
      );
      return;
    }

    // 核对 CSV 服务端二进制直通下载
    if (method == 'GET' &&
        path == '/fortune/finance/order/v2/201/reconciliation/export') {
      final List<FinanceOrderReconciliationItemDto> dtos = reconciliationRows
          .map(FinanceOrderReconciliationItemDto.fromJson)
          .toList(growable: false);
      final Uint8List csvBytes = customBinaryExportCsvBytes ??
          FinanceOrderReconciliationCsvFormatter.encodeUtf8BomBytes(
            dtos,
            dateResolver: ServerTimezoneDateResolver(
              trustedUtcNowOverride: serverHttpDateUtc,
            ),
          );
      req.response
        ..statusCode = 200
        ..headers.set(HttpHeaders.dateHeader, HttpDate.format(serverHttpDateUtc))
        ..headers.set(HttpHeaders.contentTypeHeader, 'text/csv;charset=UTF-8')
        ..headers.set(
          'content-disposition',
          'attachment; filename=finance-order-reconciliation-201.csv',
        )
        ..add(csvBytes)
        ..close();
      return;
    }

    // POST /reconciliation/confirm
    final RegExp reconConfirmRe = RegExp(
      r'^/fortune/finance/order/v2/(\d+)/(\d+)/reconciliation/confirm$',
    );
    final RegExpMatch? reconMatch = reconConfirmRe.firstMatch(path);
    if (method == 'POST' && reconMatch != null) {
      final int pathOrder = int.parse(reconMatch.group(2)!);
      final Map<String, Object?> body = parsedJson ?? const <String, Object?>{};
      final String reqId = body['requestId']?.toString() ?? '';
      if (force30016RequestIds.contains(reqId)) {
        sendEnvelope(
          code: FortuneBizCodes.orderIdempotentPayloadConflict,
          msg: 'ORDER_REQUEST_CONFLICT: 相同 requestId 载荷不一致',
        );
        return;
      }
      final Map<String, Object?>? ord = ordersById[pathOrder];
      if (ord == null) {
        sendEnvelope(code: 104, msg: '单据不存在');
        return;
      }
      if (body['expectedVersion'] != ord['version']) {
        sendEnvelope(
          code: FortuneBizCodes.orderOptimisticLockConflict,
          msg: 'ORDER_VERSION_CONFLICT',
        );
        return;
      }
      final int nextVer = (ord['version']! as int) + 1;
      // 保持原整型 status (100/200/1000) 完全不变，仅置 reconciliationStatus = 'READY' 并补全快照！
      ord['version'] = nextVer;
      ord['reconciliationStatus'] = 'READY';
      ord['reconciliationNote'] = null;
      ord['settlementState'] = 'PARTIAL';
      ord['issuedAmount'] = ord['outAmount'] ?? '420.00';
      ord['settledAmount'] = ord['inAmount'] ?? '0.00';
      ord['adjustedAmount'] = '0.00';
      ord['pendingAmount'] = pathOrder == 7302 ? '420.00' : '800.00';
      ord['interestIncome'] = '0.00';
      ord['interestExpense'] = '0.00';
      ord['feeAmount'] = '0.00';
      ord['netCostOrIncome'] = '0.00';
      sendEnvelope(
        code: 0,
        msg: 'ok',
        data: <String, Object?>{
          'orderId': pathOrder,
          'billId': null,
          'version': nextVer,
          'replayed': false,
        },
      );
      return;
    }

    // PUT /fortune/finance/order/v2/modify (元数据修改)
    if (method == 'PUT' && path == '/fortune/finance/order/v2/modify') {
      final Map<String, Object?> body = parsedJson ?? const <String, Object?>{};
      final int pathOrder = (body['orderId'] as num?)?.toInt() ?? 0;
      final String reqId = body['requestId']?.toString() ?? '';
      if (force30016RequestIds.contains(reqId)) {
        sendEnvelope(
          code: FortuneBizCodes.orderIdempotentPayloadConflict,
          msg: 'ORDER_REQUEST_CONFLICT: 相同 requestId 载荷不一致',
        );
        return;
      }
      final Map<String, Object?>? ord = ordersById[pathOrder];
      if (ord == null) {
        sendEnvelope(code: 104, msg: '单据不存在');
        return;
      }
      if (body['expectedVersion'] != ord['version']) {
        sendEnvelope(
          code: FortuneBizCodes.orderOptimisticLockConflict,
          msg: 'ORDER_VERSION_CONFLICT',
        );
        return;
      }
      final int nextVer = (ord['version']! as int) + 1;
      ord['version'] = nextVer;
      ord['title'] = body['title'] ?? ord['title'];
      ord['dueDate'] = body['dueDate'];
      ord['remark'] = body['remark'];
      sendEnvelope(
        code: 0,
        msg: 'ok',
        data: <String, Object?>{
          'orderId': pathOrder,
          'billId': null,
          'version': nextVer,
          'replayed': false,
        },
      );
      return;
    }

    // POST /entries (新增单据分录：支持 503 弱网模拟、幂等重放回执、30016 与 30011)
    final RegExp addEntryRe =
        RegExp(r'^/fortune/finance/order/v2/(\d+)/(\d+)/entries$');
    final RegExpMatch? addEntryMatch = addEntryRe.firstMatch(path);
    if (method == 'POST' && addEntryMatch != null) {
      final int pathOrder = int.parse(addEntryMatch.group(2)!);
      final Map<String, Object?> data =
          multipartData ?? const <String, Object?>{};
      final String reqId = data['requestId']?.toString() ?? '';

      if (failNextOrderEntryWriteWith503) {
        failNextOrderEntryWriteWith503 = false;
        sendEnvelope(
          code: 503,
          msg: '网关暂时超时',
          httpStatus: 503,
        );
        return;
      }
      if (force30016RequestIds.contains(reqId)) {
        sendEnvelope(
          code: FortuneBizCodes.orderIdempotentPayloadConflict,
          msg: 'ORDER_REQUEST_CONFLICT: 同键异参冲突 (30016)',
        );
        return;
      }
      if (idempotentOrderEntryReceipts.containsKey(reqId)) {
        final Map<String, Object?> cached =
            Map<String, Object?>.of(idempotentOrderEntryReceipts[reqId]!)
              ..['replayed'] = true;
        sendEnvelope(
          code: 0,
          msg: 'ok',
          data: cached,
          replayed: true,
        );
        return;
      }

      final Map<String, Object?>? ord = ordersById[pathOrder];
      if (ord == null) {
        sendEnvelope(code: 104, msg: '单据不存在');
        return;
      }
      if (data['expectedVersion'] != ord['version']) {
        sendEnvelope(
          code: FortuneBizCodes.orderOptimisticLockConflict,
          msg: 'ORDER_VERSION_CONFLICT (30011)',
        );
        return;
      }

      final int nextVer = (ord['version']! as int) + 1;
      final int createdBillId = ++_nextBillId;
      ord['version'] = nextVer;
      if (ord['status'] == 100) {
        ord['status'] = 200;
        ord['statusDesc'] = '进行中';
        ord['canDelete'] = false;
        ord['canClose'] = true;
        ord['allowedEntryActions'] = <String>[
          'ADVANCE',
          'REIMBURSE',
          'FEE',
          'WRITE_OFF',
        ];
      }
      final DecimalMoney curPending =
          DecimalMoney.tryParse(ord['pendingAmount']?.toString() ?? '0.00') ??
              DecimalMoney.zero;
      final DecimalMoney delta =
          DecimalMoney.tryParse(data['amount']?.toString() ?? '0.00') ??
              DecimalMoney.zero;
      ord['pendingAmount'] = (curPending + delta).toWireFixed2();
      ord['settlementState'] = 'PARTIAL';

      entriesByOrderId.putIfAbsent(pathOrder, () => <Map<String, Object?>>[]).add(
        <String, Object?>{
          'billId': createdBillId,
          'bookId': 201,
          'orderId': pathOrder,
          'title': data['title'] ?? '新分录',
          'tradeTime': data['tradeTime'] ?? '2026-12-25 10:30:00',
          'accountId': data['accountId'],
          'accountName': '招商储蓄卡',
          'amount': data['amount']?.toString() ?? '0.00',
          'currencyCode': 'CNY',
          'billType': data['billType'] ?? 7,
          'confirm': data['confirm'] ?? true,
          'include': data['include'] ?? false,
          'remark': data['remark'] ?? '',
          'categoryAmountPair': data['categoryAmountPair'] ?? const <Object?>[],
          'orderComponent': data['orderComponent'] ?? 'PRINCIPAL',
          'orderLedgerVersion': 1,
          'recycleBin': false,
          'allowedActions': <String>['EDIT', 'UNCONFIRM', 'VOID', 'COPY'],
        },
      );

      final Map<String, Object?> receipt = <String, Object?>{
        'orderId': pathOrder,
        'billId': createdBillId,
        'version': nextVer,
        'replayed': false,
      };
      if (reqId.isNotEmpty) {
        idempotentOrderEntryReceipts[reqId] = receipt;
      }
      sendEnvelope(code: 0, msg: 'ok', data: receipt);
      return;
    }

    // GET /entries
    final RegExp entriesRe =
        RegExp(r'^/fortune/finance/order/v2/(\d+)/(\d+)/entries$');
    final RegExpMatch? entriesMatch = entriesRe.firstMatch(path);
    if (method == 'GET' && entriesMatch != null) {
      final int pathOrder = int.parse(entriesMatch.group(2)!);
      final List<Map<String, Object?>> rows =
          entriesByOrderId[pathOrder] ?? const <Map<String, Object?>>[];
      sendEnvelope(
        code: 0,
        msg: 'ok',
        data: <String, Object?>{'rows': rows, 'total': rows.length},
      );
      return;
    }

    // GET /audit（严格校验 pageSize <= 100 并支持真实分页）
    final RegExp auditRe =
        RegExp(r'^/fortune/finance/order/v2/(\d+)/(\d+)/audit$');
    final RegExpMatch? auditMatch = auditRe.firstMatch(path);
    if (method == 'GET' && auditMatch != null) {
      final int pathOrder = int.parse(auditMatch.group(2)!);
      final int pageNum =
          int.tryParse(req.uri.queryParameters['pageNum'] ?? '1') ?? 1;
      final int pageSize =
          int.tryParse(req.uri.queryParameters['pageSize'] ?? '20') ?? 20;
      if (pageSize > 100) {
        sendEnvelope(code: 103, msg: 'pageSize 超出上限 100');
        return;
      }
      final List<Map<String, Object?>> all =
          auditLogsByOrderId[pathOrder] ?? const <Map<String, Object?>>[];
      final int start = ((pageNum - 1) * pageSize).clamp(0, all.length);
      final int end = (start + pageSize).clamp(0, all.length);
      sendEnvelope(
        code: 0,
        msg: 'ok',
        data: <String, Object?>{
          'rows': all.sublist(start, end),
          'total': all.length,
        },
      );
      return;
    }

    // GET /{orderId}
    final RegExp detailRe =
        RegExp(r'^/fortune/finance/order/v2/(\d+)/(\d+)$');
    final RegExpMatch? detailMatch = detailRe.firstMatch(path);
    if (method == 'GET' && detailMatch != null) {
      final int pathOrder = int.parse(detailMatch.group(2)!);
      final Map<String, Object?>? ord = ordersById[pathOrder];
      if (ord == null) {
        sendEnvelope(code: 104, msg: '单据不存在');
        return;
      }
      sendEnvelope(code: 0, msg: 'ok', data: ord);
      return;
    }

    sendEnvelope(code: 404, msg: '未匹配路径: $method $path', httpStatus: 404);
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

Widget _buildOrdersStageTestApp({
  required _M4P2TlsHarness harness,
  Size viewportSize = const Size(390, 844),
  double textScale = 1.0,
  Brightness brightness = Brightness.light,
}) {
  return MultiBlocProvider(
    providers: <BlocProvider<dynamic>>[
      BlocProvider<ActiveScopeCubit>.value(value: harness.activeScopeCubit),
      BlocProvider<AmountMaskCubit>.value(value: harness.amountMaskCubit),
      BlocProvider<BusinessModalHostCubit>.value(value: harness.modalHostCubit),
      BlocProvider<FinanceOrdersCubit>.value(value: harness.financeOrdersCubit),
    ],
    child: MaterialApp(
      locale: const Locale('zh'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: buildFortuneThemeData(brightness: brightness),
      home: MediaQuery(
        data: MediaQueryData(
          size: viewportSize,
          textScaler: HigTypographyScale.fromSystemScaler(
            TextScaler.linear(textScale),
          ),
        ),
        child: const Scaffold(
          body: FinanceOrdersScreen(autoLoadOnMount: false),
        ),
      ),
    ),
  );
}

Widget _buildFullPostureShellApp({
  required _M4P2TlsHarness harness,
  required String postureKey,
  required Size size,
  List<DisplayFeature> features = const <DisplayFeature>[],
  double textScale = 1.0,
  Brightness brightness = Brightness.light,
}) {
  return MultiBlocProvider(
    providers: <BlocProvider<dynamic>>[
      BlocProvider<ActiveScopeCubit>.value(value: harness.activeScopeCubit),
      BlocProvider<AmountMaskCubit>.value(value: harness.amountMaskCubit),
      BlocProvider<ReceiptOwnerCubit>.value(value: harness.receiptOwnerCubit),
      BlocProvider<BusinessModalHostCubit>.value(value: harness.modalHostCubit),
      BlocProvider<BillStreamCoordinationCubit>.value(
        value: harness.coordinationCubit,
      ),
      BlocProvider<FinanceOrdersCubit>.value(value: harness.financeOrdersCubit),
      BlocProvider<QuickAddCubit>.value(value: harness.quickAddCubit),
    ],
    child: MaterialApp(
      locale: const Locale('zh'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: buildFortuneThemeData(brightness: brightness),
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          displayFeatures: features,
          textScaler: HigTypographyScale.fromSystemScaler(
            TextScaler.linear(textScale),
          ),
        ),
        child: AdaptivePostureShell(
          key: ValueKey<String>('m4p2_shell_$postureKey'),
          toastController: harness.toastController,
          quickAddCubit: harness.quickAddCubit,
          financeOrdersCubit: harness.financeOrdersCubit,
          initialNavIndex: 2,
          initialEditorOpen: true,
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  setUp(() {
    HttpOverrides.global = null;
  });

  group(
    'G-M4-03 套件 1：正交核对状态机客户端强制只读硬锁覆写（REVIEW_REQUIRED & READY+pendingAmount==null 陷阱）与 INIT 空草稿防死锁',
    () {
      testWidgets(
        '反例 A (REVIEW_REQUIRED) 与反例 B (READY && pendingAmount==null 服务端下发残留动作与 canEdit=true) 100% 强制只读硬锁（0 写按钮、0 写发包）；三角色常驻导出 CSV；确认核对无误原位解锁且 status 不变；INIT(100)+pendingAmount=="0.00" 空草稿单零误锁正常记首笔',
        (WidgetTester tester) async {
          final _M4P2TlsHarness harness = (await tester.runAsync(
            () => _M4P2TlsHarness.start(),
          ))!;
          addTearDown(() async {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            await tester.runAsync(() async {
              await Future<void>.delayed(const Duration(milliseconds: 80));
              await harness.dispose();
            });
          });

          await tester.runAsync(() async {
            await harness.financeOrdersCubit.loadWorkbench();
          });

          // ── 1. 验证反例 A (#7301: REVIEW_REQUIRED) 与反例 B (#7302: READY && pendingAmount == null 服务端陷阱) ──
          for (final int hardLockedOrderId in <int>[7301, 7302]) {
            await tester.runAsync(() async {
              await harness.financeOrdersCubit.selectOrder(hardLockedOrderId);
            });
            final FinanceOrderDetailDto detail =
                harness.financeOrdersCubit.state.selectedOrderDetail!;

            // 确认服务端原始 payload 确实携带了残留非空 allowedEntryActions 与 canEdit == true（复现服务端真实陷阱）
            expect(detail.allowedEntryActions, isNotEmpty);
            expect(detail.canEdit, isTrue);

            // 客户端强制只读硬锁覆写生效断言
            expect(detail.isClientForcedReadOnlyHardLock, isTrue);
            expect(detail.effectiveAllowedEntryActions, isEmpty);
            expect(detail.effectiveCanEdit, isFalse);
            expect(detail.effectiveCanDelete, isFalse);
            expect(detail.effectiveCanClose, isFalse);
            expect(detail.effectiveCanReopen, isFalse);
            expect(
              harness.financeOrdersCubit.state.enrichedActionCapsules.every(
                (EnrichedOrderActionCapsuleDto c) => !c.isEnabled,
              ),
              isTrue,
            );

            // 挂载 UI 断言：0 个可点击记账动作胶囊、0 个编辑/归档/删除/重开按钮、0 个分录写操作按钮！
            tester.view.physicalSize = const Size(390, 844);
            tester.view.devicePixelRatio = 1.0;
            await tester.pumpWidget(
              _buildOrdersStageTestApp(harness: harness),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 顶部视口先校验顶栏与待核对横幅及两大唯一开放出口 (>= 44x44pt)，且严禁出现编辑/归档/删除/重开写按钮
            expect(
              find.byKey(
                const ValueKey<String>('finance_order_review_required_banner'),
              ),
              findsOneWidget,
            );
            expect(find.text('— 待核对'), findsWidgets);
            expect(
              find.byKey(
                const ValueKey<String>('finance_order_edit_metadata_btn'),
              ),
              findsNothing,
            );
            expect(
              find.byKey(const ValueKey<String>('finance_order_close_btn')),
              findsNothing,
            );
            expect(
              find.byKey(const ValueKey<String>('finance_order_remove_btn')),
              findsNothing,
            );
            expect(
              find.byKey(const ValueKey<String>('finance_order_reopen_btn')),
              findsNothing,
            );

            final Finder confirmReconBtn = find.byKey(
              const ValueKey<String>('finance_order_reconciliation_confirm_btn'),
            );
            final Finder topExportCsvBtn = find.byKey(
              const ValueKey<String>('finance_order_detail_export_csv_btn'),
            );
            expect(confirmReconBtn, findsOneWidget);
            expect(topExportCsvBtn, findsOneWidget);
            expect(
              tester.getSize(confirmReconBtn).height,
              greaterThanOrEqualTo(44.0),
            );
            expect(
              tester.getSize(topExportCsvBtn).height,
              greaterThanOrEqualTo(44.0),
            );

            // 向下滚动懒加载 ListView，核验记账动作硬锁屏蔽盾与单内分录卡 0 写按钮！
            final Finder shieldFinder = find.byKey(
              const ValueKey<String>('finance_order_hard_lock_actions_shield'),
            );
            await tester.scrollUntilVisible(
              shieldFinder,
              180.0,
              scrollable: find.byType(Scrollable).first,
            );
            expect(shieldFinder, findsOneWidget);
            for (final String code in <String>[
              'ADVANCE',
              'REIMBURSE',
              'LOAN_OUT',
              'LOAN_RECOVER',
              'FEE',
              'WRITE_OFF',
            ]) {
              expect(
                find.byKey(ValueKey<String>('order_action_capsule_$code')),
                findsNothing,
              );
            }

            final FinanceOrderEntryDto firstEntry =
                harness.financeOrdersCubit.state.entries.first;
            final Finder entryCardFinder = find.byKey(
              ValueKey<String>('order_entry_card_${firstEntry.billId}'),
            );
            await tester.scrollUntilVisible(
              entryCardFinder,
              180.0,
              scrollable: find.byType(Scrollable).first,
            );
            expect(entryCardFinder, findsOneWidget);
            for (final String prefix in <String>[
              'order_entry_edit_btn_',
              'order_entry_copy_btn_',
              'order_entry_confirm_btn_',
              'order_entry_unconfirm_btn_',
              'order_entry_void_btn_',
              'order_entry_restore_btn_',
            ]) {
              expect(
                find.byKey(ValueKey<String>('$prefix${firstEntry.billId}')),
                findsNothing,
              );
            }

            // 函数级直接调用写接口断言：100% 前置锁止，网络写发包数严格 == 0！
            harness.recordedCalls.clear();
            await tester.runAsync(() async {
              expect(
                await harness.financeOrdersCubit.modifySelectedOrderMetadata(
                  title: '企图篡改硬锁单标题',
                  counterpartyName: detail.counterpartyName,
                ),
                isFalse,
              );
              expect(
                await harness.financeOrdersCubit.transitionSelectedOrder(
                  FinanceOrderTransitionAction.close,
                ),
                isFalse,
              );
              expect(
                await harness.financeOrdersCubit.transitionSelectedOrder(
                  FinanceOrderTransitionAction.remove,
                ),
                isFalse,
              );
              expect(
                harness.financeOrdersCubit.launchOrderActionQuickAdd(
                  EnrichedOrderActionCapsuleDto(
                    capability: OrderActionCapability.lookup(
                      orderType: detail.type,
                      actionCode: detail.type == 1 ? 'ADVANCE' : 'LOAN_OUT',
                    )!,
                    isAllowedByServerWhitelist: true,
                    isLockedByReadOnlyGuard: false,
                    isLockedByZeroPending: false,
                    disabledReasonZh: '',
                  ),
                ),
                isFalse,
              );
              expect(
                harness.financeOrdersCubit.launchEditOrderEntry(firstEntry),
                isFalse,
              );
              expect(
                await harness.financeOrdersCubit
                    .launchCopyOrderEntryStrict(firstEntry),
                isFalse,
              );
              expect(
                await harness.financeOrdersCubit.executeEntryLifecycleAction(
                  entry: firstEntry,
                  action: FinanceOrderEntryLifecycleAction.confirm,
                ),
                isFalse,
              );
              expect(
                await harness.financeOrdersCubit.executeEntryLifecycleAction(
                  entry: firstEntry,
                  action: FinanceOrderEntryLifecycleAction.voidEntry,
                ),
                isFalse,
              );
              expect(
                await harness.financeOrdersCubit.toggleEntryInclude(firstEntry),
                isFalse,
              );
              expect(
                await harness.quickAddCubit.enterCleanCreate(
                  billType: 7,
                  orderContext: detail.toQuickAddContext(),
                  orderActionCode: 'ADVANCE',
                ),
                isFalse,
              );
              expect(
                await harness.quickAddCubit.enterEditExisting(
                  firstEntry.toFortuneBillDto(),
                  orderContext: detail.toQuickAddContext(),
                ),
                isFalse,
              );
              expect(
                await harness.quickAddCubit.enterCopySameStyle(
                  firstEntry.toFortuneBillDto(),
                  orderContext: detail.toQuickAddContext(),
                ),
                isFalse,
              );
            });
            expect(
              harness.writeCalls,
              isEmpty,
              reason: '硬锁单 #$hardLockedOrderId 全部写操作必须 100% 前置阻断（0 写网络包）',
            );
          }

          // ── 2. VISITOR (3) 只读访客验证：无「确认核对无误」按钮，但常驻「导出核对 CSV」100% 可用 ──
          await tester.runAsync(() async {
            harness.activeScopeCubit.switchActiveBookScope(
              groupId: 10,
              groupRole: GroupRole.visitor,
              bookId: 201,
              baseCurrency: 'CNY',
            );
            await Future<void>.delayed(const Duration(milliseconds: 80));
            await harness.financeOrdersCubit.selectOrder(7302);
          });
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.byKey(
              const ValueKey<String>('finance_order_detail_export_csv_btn'),
            ),
            -180.0,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(
              const ValueKey<String>('finance_order_reconciliation_confirm_btn'),
            ),
            findsNothing,
          );
          expect(
            find.byKey(
              const ValueKey<String>('finance_order_detail_export_csv_btn'),
            ),
            findsOneWidget,
          );
          final DocumentExportResult? visitorCsvRes =
              await tester.runAsync<DocumentExportResult?>(
            () => harness.financeOrdersCubit.exportReconciliationCsv(),
          );
          expect(visitorCsvRes, isNotNull);
          expect(harness.exportPort.exportedRequests, isNotEmpty);

          // ── 3. 切回 OWNER(1) 点击「确认核对无误」解锁 #7302：reconciliationStatus -> READY 且原 status (200) 保持不变！ ──
          await tester.runAsync(() async {
            harness.activeScopeCubit.switchActiveBookScope(
              groupId: 10,
              groupRole: GroupRole.owner,
              bookId: 201,
              baseCurrency: 'CNY',
            );
            await Future<void>.delayed(const Duration(milliseconds: 80));
            await harness.financeOrdersCubit.selectOrder(7302);
          });
          await tester.pumpAndSettle();

          final bool confirmedOk = (await tester.runAsync(
            () => harness.financeOrdersCubit
                .confirmSelectedOrderReconciliation(),
          ))!;
          expect(confirmedOk, isTrue);
          final FinanceOrderDetailDto unlocked7302 =
              harness.financeOrdersCubit.state.selectedOrderDetail!;
          expect(unlocked7302.reconciliationStatus, equals('READY'));
          expect(unlocked7302.status, equals(200)); // 原整型生命周期状态保持不变！
          expect(unlocked7302.isClientForcedReadOnlyHardLock, isFalse);
          expect(unlocked7302.effectiveAllowedEntryActions, isNotEmpty);

          // ── 4. 正例防死锁验证：INIT=100 空草稿单 (#7303, READY, pendingAmount == "0.00") 绝不误触发硬锁，可正常记入首笔本金！ ──
          await tester.runAsync(() async {
            await harness.financeOrdersCubit.selectOrder(7303);
          });
          final FinanceOrderDetailDto draft7303 =
              harness.financeOrdersCubit.state.selectedOrderDetail!;
          expect(draft7303.status, equals(100));
          expect(draft7303.pendingAmount, equals('0.00'));
          expect(draft7303.isClientForcedReadOnlyHardLock, isFalse);
          expect(
            draft7303.effectiveAllowedEntryActions,
            containsAll(<String>['ADVANCE', 'FEE']),
          );

          final QuickAddCommitOutcome? firstEntryOut = await tester.runAsync<QuickAddCommitOutcome?>(
            () async {
              final bool ok = await harness.quickAddCubit.enterCleanCreate(
                billType: 7,
                orderContext: draft7303.toQuickAddContext(),
                orderActionCode: 'ADVANCE',
              );
              expect(ok, isTrue);
              harness.quickAddCubit
                ..onUserEditedMainExpression('160.00')
                ..selectPrimaryCategory(11)
                ..selectPrimaryAccount(101);
              return await harness.quickAddCubit.submit();
            },
          );
          expect(firstEntryOut, isNotNull);
          expect(firstEntryOut!.updatedOrderVersion, equals(2));
          expect(harness.ordersById[7303]!['status'], equals(200));
        },
      );
    },
  );

  group(
    'G-M4-03 套件 2：并发 30011 动态 v3->v4 差异复核、全五姿态（含 640pt 分屏）三路安全出口、58 色不透明禁用重提锁与 30016 + OrderV2Replay 仲裁',
    () {
      testWidgets(
        '分支 1：远端 v4 仍为 USING(200) 时展示脱敏 v3->v4 差异（hideAmounts 零原值泄漏），点击刷新重提自动携带 expectedVersion=4 与全新 UUIDv4 requestId 入账成功；分支 2：远端 v4 已归档 CLOSE(1000) 时重提按钮渲染 58 色不透明禁用灰硬锁，五姿态（含 640pt 分屏）常驻三路安全出口与归档单 +新建记账全闭环；分支 3：OrderV2Replay 与 30016 停止自动重放硬阻断',
        (WidgetTester tester) async {
          final _M4P2TlsHarness harness = (await tester.runAsync(
            () => _M4P2TlsHarness.start(),
          ))!;
          addTearDown(() async {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            await tester.runAsync(() async {
              await Future<void>.delayed(const Duration(milliseconds: 80));
              await harness.dispose();
            });
          });

          // ── 分支 1：30011 并发 v3 -> v4 (USING=200) 脱敏差异复核与全新 requestId 重提 ──
          final FinanceOrderQuickAddContextDto staleV3Order7310 =
              FinanceOrderDetailDto.fromJson(harness.ordersById[7310]!)
                  .toQuickAddContext();
          expect(staleV3Order7310.version, equals(3));

          // 另一终端并发更新服务端 #7310 至 v4（pendingAmount: 688.45, settledAmount: 211.55）
          harness.ordersById[7310]!['version'] = 4;
          harness.ordersById[7310]!['pendingAmount'] = '688.45';
          harness.ordersById[7310]!['settledAmount'] = '211.55';

          // 开启全局隐私隐藏金额模式，校验 30011 差异卡 0 金额原值泄漏！
          harness.amountMaskCubit.setHideAmounts(true);

          const String staleReqId = '11111111-2222-4333-8444-555555555555';
          final QuickAddCommitOutcome? conflictAttempt = await tester.runAsync<QuickAddCommitOutcome?>(
            () async {
              await harness.quickAddCubit.enterCleanCreate(
                billType: 7,
                orderContext: staleV3Order7310,
                orderActionCode: 'ADVANCE',
              );
              harness.quickAddCubit
                ..onUserEditedMainExpression('125.60')
                ..selectPrimaryCategory(11)
                ..selectPrimaryAccount(101);
              return await harness.quickAddCubit.submit(
                requestIdOverride: staleReqId,
              );
            },
          );
          expect(conflictAttempt, isNull);

          final FinanceOrderCasConflictCompareDto? cas =
              harness.quickAddCubit.state.activeOrderCasConflict;
          expect(cas, isNotNull);
          expect(cas!.localExpectedVersion, equals(3));
          expect(cas.remoteVersion, equals(4));
          expect(cas.versionTransitionBadge, equals('v3 → v4'));
          expect(cas.canResubmitWithLatestVersion, isTrue);

          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1.0;
          await tester.pumpWidget(
            _buildFullPostureShellApp(
              harness: harness,
              postureKey: 'cas_branch1_masked',
              size: const Size(390, 844),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('order_cas_diff_review_card')),
            findsOneWidget,
          );

          // hideAmounts == true 下，本地旧值 (500.00/100.00)、远端 v4 值 (688.45/211.55) 与草稿额 (125.60) 必须 0 泄漏！
          _assertZeroRawAmountLeaksInWidgetAndSemanticsTree(
            tester,
            rootFinder: find.byKey(
              const ValueKey<String>('order_cas_diff_review_card'),
            ),
            forbiddenAmountTokens: const <String>[
              '500.00',
              '100.00',
              '688.45',
              '211.55',
              '125.60',
            ],
          );
          harness.amountMaskCubit.setHideAmounts(false);
          await tester.pumpAndSettle();

          // 点击「刷新至 v4 并确认重提」：携带 expectedVersion == 4 且签发全新 UUIDv4 requestId != staleReqId！
          harness.recordedCalls.clear();
          final QuickAddCommitOutcome? resubmittedOut = await tester.runAsync<QuickAddCommitOutcome?>(
            () => harness.quickAddCubit.confirmOrderCasRefreshAndResubmit(),
          );
          expect(resubmittedOut, isNotNull);
          expect(resubmittedOut!.updatedOrderVersion, equals(5));
          expect(resubmittedOut.requestId, isNot(equals(staleReqId)));
          expect(harness.quickAddCubit.state.activeOrderCasConflict, isNull);
          expect(harness.quickAddCubit.state.activePendingSubmission, isNull);

          final _RecordedWireCall resubmitWire = harness.writeCalls.singleWhere(
            (_RecordedWireCall c) =>
                c.path == '/fortune/finance/order/v2/201/7310/entries',
          );
          expect(resubmitWire.multipartDataJson!['expectedVersion'], equals(4));
          expect(
            resubmitWire.multipartDataJson!['requestId'],
            equals(resubmittedOut.requestId),
          );

          // ── 分支 2：远端 v4 已并发关闭归档 CLOSE(1000)，遍历全部五种硬件姿态（含 640pt 分屏）核验禁用灰重提锁 + 三路安全出口 ──
          final FinanceOrderQuickAddContextDto staleV3Order7311 =
              FinanceOrderDetailDto.fromJson(harness.ordersById[7311]!)
                  .toQuickAddContext();
          // 并发把服务端 #7311 归档为 v4, status: 1000 (CLOSE), allowedEntryActions: []
          harness.ordersById[7311]!['version'] = 4;
          harness.ordersById[7311]!['status'] = 1000;
          harness.ordersById[7311]!['statusDesc'] = '已归档';
          harness.ordersById[7311]!['closeTime'] = '2026-12-25 10:00:00';
          harness.ordersById[7311]!['canEdit'] = false;
          harness.ordersById[7311]!['canClose'] = false;
          harness.ordersById[7311]!['canReopen'] = true;
          harness.ordersById[7311]!['allowedEntryActions'] = const <String>[];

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
            // 显式覆盖 640pt 平板双栏分屏姿态！
            (
              'tabletDualPane640Split',
              const Size(640, 960),
              const <DisplayFeature>[],
            ),
            (
              'tabletThreeColumn',
              const Size(1180, 820),
              const <DisplayFeature>[],
            ),
          ];

          for (final (String pName, Size sz, List<DisplayFeature> feats)
              in fivePostures) {
            tester.view.physicalSize = sz;
            tester.view.devicePixelRatio = 1.0;

            await tester.runAsync(() async {
              await harness.quickAddCubit.enterCleanCreate(
                billType: 7,
                orderContext: staleV3Order7311,
                orderActionCode: 'ADVANCE',
              );
              harness.quickAddCubit
                ..onUserEditedMainExpression('268.00')
                ..onUserEditedRemark('客户晚宴垫付')
                ..selectPrimaryCategory(11)
                ..selectPrimaryAccount(101);
              await harness.quickAddCubit.submit();
            });

            final FinanceOrderCasConflictCompareDto? closedCas =
                harness.quickAddCubit.state.activeOrderCasConflict;
            expect(closedCas, isNotNull, reason: '姿态 $pName 必须捕获 30011');
            expect(closedCas!.canResubmitWithLatestVersion, isFalse);

            await tester.pumpWidget(
              _buildFullPostureShellApp(
                harness: harness,
                postureKey: pName,
                size: sz,
                features: feats,
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            final Finder resubmitBtn = find.byKey(
              const ValueKey<String>('order_cas_refresh_and_resubmit_btn'),
            );
            final Finder exit1ViewDetail = find.byKey(
              const ValueKey<String>(
                'order_cas_escape_view_latest_detail_btn',
              ),
            );
            final Finder exit2SwitchOrder = find.byKey(
              const ValueKey<String>(
                'order_cas_escape_switch_other_order_btn',
              ),
            );
            final Finder exit3OrdinaryDraft = find.byKey(
              const ValueKey<String>(
                'order_cas_escape_convert_ordinary_draft_btn',
              ),
            );

            expect(resubmitBtn, findsOneWidget);
            expect(exit1ViewDetail, findsOneWidget);
            expect(exit2SwitchOrder, findsOneWidget);
            expect(exit3OrdinaryDraft, findsOneWidget);

            // 校验重提按钮为 58 色不透明禁用灰硬锁（HigTouchTarget.onTap == null 且底板色 == light.disabledContainer）且触控 >= 44x44pt
            final HigTouchTarget lockedTarget =
                tester.widget<HigTouchTarget>(resubmitBtn);
            expect(lockedTarget.onTap, isNull);
            final DecoratedBox lockedBox = tester.widget<DecoratedBox>(
              find
                  .descendant(
                    of: resubmitBtn,
                    matching: find.byType(DecoratedBox),
                  )
                  .first,
            );
            final BoxDecoration dec = lockedBox.decoration as BoxDecoration;
            expect(
              dec.color,
              equals(FortuneSurfacePalette.light.disabledContainer),
            );
            expect(
              tester.getSize(resubmitBtn).height,
              greaterThanOrEqualTo(44.0),
            );
            expect(
              tester.getSize(exit1ViewDetail).height,
              greaterThanOrEqualTo(44.0),
            );
            expect(
              tester.getSize(exit2SwitchOrder).height,
              greaterThanOrEqualTo(44.0),
            );
            expect(
              tester.getSize(exit3OrdinaryDraft).height,
              greaterThanOrEqualTo(44.0),
            );

            // 点击安全出口 ①「查看最新单据详情 (v4)」-> 跨姿态锁定切到 #7311 v4 (CLOSE=1000)，且点击归档单「+ 新建记账」打开干净普通支出！
            await tester.runAsync(() async {
              await harness.quickAddCubit.escapeOrderCasToViewLatestDetail();
              await Future<void>.delayed(const Duration(milliseconds: 100));
            });
            await tester.pumpAndSettle();

            expect(
              harness.financeOrdersCubit.state.selectedOrderId,
              equals(7311),
              reason: '姿态 $pName 安全出口 ① 必须锁定打开同一 orderId #7311 的 v4 最新详情',
            );
            expect(
              harness.financeOrdersCubit.state.selectedOrderDetail?.version,
              equals(4),
            );
            expect(
              harness.financeOrdersCubit.state.selectedOrderDetail?.status,
              equals(1000),
            );

            harness.financeOrdersCubit
                .launchCleanOrdinaryExpenseFromClosedOrder();
            await tester.pumpAndSettle();
            expect(harness.quickAddCubit.state.orderContext, isNull);
            expect(harness.quickAddCubit.state.orderAction, isNull);
            expect(harness.quickAddCubit.state.billType, equals(1));
          }

          // ── 验证安全出口 ②「改选其他进行中单据」与安全出口 ③「转为普通流水草稿」零丢稿闭环 ──
          await tester.runAsync(() async {
            await harness.quickAddCubit.enterCleanCreate(
              billType: 7,
              orderContext: staleV3Order7311,
              orderActionCode: 'ADVANCE',
            );
            harness.quickAddCubit
              ..onUserEditedMainExpression('268.00')
              ..onUserEditedRemark('客户晚宴垫付')
              ..selectPrimaryCategory(11)
              ..selectPrimaryAccount(101);
            await harness.quickAddCubit.submit();
            // 执行安全出口 ②：展开进行中单据选择器并保留草稿金额与备注
            await harness.quickAddCubit.escapeOrderCasToSelectOtherOrder();
          });
          expect(harness.quickAddCubit.state.orderContext, isNull);
          expect(harness.quickAddCubit.state.isOrderPickerExpanded, isTrue);
          expect(harness.quickAddCubit.state.mainExpression, equals('268.00'));
          expect(harness.quickAddCubit.state.remark, equals('客户晚宴垫付'));
          expect(
            harness.quickAddCubit.state.availableOrderOptions.any(
              (FinanceOrderQuickAddContextDto o) => o.orderId == 7310,
            ),
            isTrue,
          );
          final FinanceOrderQuickAddContextDto targetUsing7310 = harness
              .quickAddCubit
              .state
              .availableOrderOptions
              .firstWhere(
                (FinanceOrderQuickAddContextDto o) => o.orderId == 7310,
              );
          await tester.runAsync(
            () => harness.quickAddCubit.bindSelectedOrderOption(targetUsing7310),
          );
          expect(
            harness.quickAddCubit.state.orderContext?.orderId,
            equals(7310),
          );
          expect(harness.quickAddCubit.state.mainExpression, equals('268.00'));
          expect(harness.quickAddCubit.state.remark, equals('客户晚宴垫付'));

          // 再触发一次 30011 后执行安全出口 ③「转为普通流水草稿」并提交普通支出
          await tester.runAsync(() async {
            await harness.quickAddCubit.enterCleanCreate(
              billType: 7,
              orderContext: staleV3Order7311,
              orderActionCode: 'ADVANCE',
            );
            harness.quickAddCubit
              ..onUserEditedMainExpression('199.50')
              ..onUserEditedRemark('转为普通日常报销支出')
              ..selectPrimaryCategory(11)
              ..selectPrimaryAccount(101);
            await harness.quickAddCubit.submit();
            expect(
              await harness.quickAddCubit.escapeOrderCasToOrdinaryBillDraft(),
              isTrue,
            );
          });
          expect(harness.quickAddCubit.state.orderContext, isNull);
          expect(harness.quickAddCubit.state.orderAction, isNull);
          expect(harness.quickAddCubit.state.billType, equals(1));
          expect(harness.quickAddCubit.state.mainExpression, equals('199.50'));
          expect(
            harness.quickAddCubit.state.remark,
            equals('转为普通日常报销支出'),
          );
          final QuickAddCommitOutcome? ordinaryOut = await tester.runAsync<QuickAddCommitOutcome?>(
            () => harness.quickAddCubit.submit(),
          );
          expect(ordinaryOut, isNotNull);
          expect(ordinaryOut!.orderId, isNull);
          expect(ordinaryOut.billType, equals(1));

          // ── 分支 3：OrderV2Replay 弱网幂等重放成功 & 30016 同键异参冲突立即停止自动重放硬阻断 ──
          final FinanceOrderQuickAddContextDto latest7310 =
              FinanceOrderDetailDto.fromJson(harness.ordersById[7310]!)
                  .toQuickAddContext();

          // (3a) 首次提交遭遇 503 网关超时落入未决锁 -> 重连触发 OrderV2Replay 命中服务端幂等回执清锁！
          const String replaySuccessReqId =
              '22222222-3333-4444-8555-666666666666';
          harness.failNextOrderEntryWriteWith503 = true;
          harness.idempotentOrderEntryReceipts[replaySuccessReqId] =
              <String, Object?>{
            'orderId': 7310,
            'billId': 9777,
            'version': latest7310.version + 1,
            'replayed': true,
          };
          await tester.runAsync(() async {
            await harness.quickAddCubit.enterCleanCreate(
              billType: 7,
              orderContext: latest7310,
              orderActionCode: 'ADVANCE',
            );
            harness.quickAddCubit
              ..onUserEditedMainExpression('80.00')
              ..selectPrimaryCategory(11)
              ..selectPrimaryAccount(101);
            final QuickAddCommitOutcome? first503 = await harness.quickAddCubit
                .submit(requestIdOverride: replaySuccessReqId);
            expect(first503, isNull);
            expect(harness.quickAddCubit.state.activePendingSubmission, isNotNull);

            final PendingRecoveryStage stage = await harness.quickAddCubit
                .attemptPendingSubmissionRecovery();
            expect(stage, equals(PendingRecoveryStage.lockClearedDone));
          });
          expect(harness.quickAddCubit.state.activePendingSubmission, isNull);

          // (3b) 30016 同 requestId 异载荷冲突：100% 停止自动重放、保留未决冲突锁不伪装成功！
          const String conflict30016ReqId =
              '33333333-4444-4555-8666-777777777777';
          harness.force30016RequestIds.add(conflict30016ReqId);
          final FinanceOrderQuickAddContextDto ctxFor30016 =
              FinanceOrderDetailDto.fromJson(harness.ordersById[7310]!)
                  .toQuickAddContext();
          await tester.runAsync(() async {
            await harness.quickAddCubit.enterCleanCreate(
              billType: 7,
              orderContext: ctxFor30016,
              orderActionCode: 'ADVANCE',
            );
            harness.quickAddCubit
              ..onUserEditedMainExpression('95.00')
              ..selectPrimaryCategory(11)
              ..selectPrimaryAccount(101);
            final QuickAddCommitOutcome? out30016 = await harness.quickAddCubit
                .submit(requestIdOverride: conflict30016ReqId);
            expect(out30016, isNull);
          });
          expect(
            harness.quickAddCubit.state.pendingRecoveryStage,
            equals(PendingRecoveryStage.replayConflictManual),
          );
          expect(
            harness.quickAddCubit.state.pendingConflictBizCode,
            equals(FortuneBizCodes.orderIdempotentPayloadConflict),
          );
          expect(harness.quickAddCubit.state.activePendingSubmission, isNotNull);

          // 处于 30016 阻断态时再次调用 attemptPendingSubmissionRecovery 必须 0 网络写发包！
          harness.recordedCalls.clear();
          final PendingRecoveryStage blockedReplayStage =
              (await tester.runAsync(
            () => harness.quickAddCubit.attemptPendingSubmissionRecovery(),
          ))!;
          expect(
            blockedReplayStage,
            equals(PendingRecoveryStage.replayConflictManual),
          );
          expect(harness.writeCalls, isEmpty);

          tester.view.physicalSize = const Size(390, 844);
          await tester.pumpWidget(
            _buildFullPostureShellApp(
              harness: harness,
              postureKey: 'conflict_30016_phone',
              size: const Size(390, 844),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(
              const ValueKey<String>('order_idempotency_conflict_30016_card'),
            ),
            findsOneWidget,
          );

          // 点击「更换新 requestId 返回编辑」解锁后以全新 requestId 正常入账！
          await tester.runAsync(
            () => harness.quickAddCubit
                .unlock30016ConflictAndRotateNewRequestId(),
          );
          expect(harness.quickAddCubit.state.activePendingSubmission, isNull);
          final QuickAddCommitOutcome? rotatedSuccess = await tester.runAsync<QuickAddCommitOutcome?>(
            () => harness.quickAddCubit.submit(),
          );
          expect(rotatedSuccess, isNotNull);
          expect(rotatedSuccess!.requestId, isNot(equals(conflict30016ReqId)));

          // (3c) 单据详情页内元数据编辑遭遇 30011 动态版本冲突与 30016 同键冲突验证
          await tester.runAsync(() async {
            await harness.financeOrdersCubit.selectOrder(7310);
          });
          final int oldMetaVer =
              harness.financeOrdersCubit.state.selectedOrderDetail!.version;
          // 模拟服务端版本并发递增
          harness.ordersById[7310]!['version'] = oldMetaVer + 1;
          final bool metaConflict = (await tester.runAsync(
            () => harness.financeOrdersCubit.modifySelectedOrderMetadata(
              title: '华南巡展进行中报销单-修订版',
              counterpartyName: '携程商旅商户',
              counterpartyId: 301,
              dueDate: '2026-12-29',
              remark: '更新巡展备注',
            ),
          ))!;
          expect(metaConflict, isFalse);
          expect(harness.financeOrdersCubit.state.activeCasConflict, isNotNull);
          expect(
            harness.financeOrdersCubit.state.activeCasConflict!
                .versionTransitionBadge,
            equals('v$oldMetaVer → v${oldMetaVer + 1}'),
          );
          final bool metaResubmitOk = (await tester.runAsync(
            () => harness.financeOrdersCubit.confirmCasRefreshAndResubmit(),
          ))!;
          expect(metaResubmitOk, isTrue);
          expect(harness.financeOrdersCubit.state.activeCasConflict, isNull);
          expect(
            harness.financeOrdersCubit.state.selectedOrderDetail!.title,
            equals('华南巡展进行中报销单-修订版'),
          );

          const String meta30016Req = '44444444-5555-4666-8777-888888888888';
          harness.force30016RequestIds.add(meta30016Req);
          final bool meta30016Blocked = (await tester.runAsync(
            () => harness.financeOrdersCubit.modifySelectedOrderMetadata(
              title: '触发30016测试',
              counterpartyName: '携程商旅商户',
              counterpartyId: 301,
              requestIdOverride: meta30016Req,
            ),
          ))!;
          expect(meta30016Blocked, isFalse);
          expect(
            harness.financeOrdersCubit.state.activeRequestConflict30016,
            isNotNull,
          );
          harness.financeOrdersCubit.dismiss30016ConflictForNewRequest();
          expect(
            harness.financeOrdersCubit.state.activeRequestConflict30016,
            isNull,
          );
        },
      );
    },
  );

  group(
    'G-M4-03 套件 3：页内分页 FinanceOrderAuditVo 时间轴（10+6 动作全映射、16 弹窗双射保护）与 hideAmounts 折叠/展开双态递归零泄漏扫描',
    () {
      testWidgets(
        '保持 BusinessModalKind 16 项严格双射零扩增；10+6 类审计动作全映射；在 hideAmounts == true 与 360pt×3.0x 极限字阶下，折叠差异摘要态与展开原始 JSON 态遍历全部 Text/RichText/SelectableText/EditableText/Semantics 节点原始金额检出数 == 0',
        (WidgetTester tester) async {
          // 1. 严守 G-M2-02：16 类业务弹窗枚举零扩增！
          expect(BusinessModalKind.values.length, equals(16));

          // 2. 10 类状态动作 + 6 类分录动作全映射校验
          expect(
            FinanceOrderAuditActionCatalog.stateAuditActions.length,
            equals(10),
          );
          expect(
            FinanceOrderAuditActionCatalog.entryAuditActions.length,
            equals(6),
          );
          for (final String stAct
              in FinanceOrderAuditActionCatalog.stateAuditActions) {
            final FinanceOrderAuditActionDescriptor desc =
                FinanceOrderAuditActionCatalog.describe(rawAction: stAct);
            expect(desc.labelZh, isNotEmpty);
            expect(desc.isEntryAction, isFalse);
          }
          for (final String enAct
              in FinanceOrderAuditActionCatalog.entryAuditActions) {
            final FinanceOrderAuditActionDescriptor desc =
                FinanceOrderAuditActionCatalog.describe(
              rawAction: enAct,
              billId: 9001,
            );
            expect(desc.labelZh, isNotEmpty);
            expect(desc.isEntryAction, isTrue);
          }

          final _M4P2TlsHarness harness = (await tester.runAsync(
            () => _M4P2TlsHarness.start(),
          ))!;
          addTearDown(() async {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            await tester.runAsync(() async {
              await Future<void>.delayed(const Duration(milliseconds: 80));
              await harness.dispose();
            });
          });

          // 开启全局隐私隐藏金额模式
          harness.amountMaskCubit.setHideAmounts(true);

          await tester.runAsync(() async {
            await harness.financeOrdersCubit.loadWorkbench();
            await harness.financeOrdersCubit.selectOrder(7310);
            // 先拉第 1 页（pageSize=2），再验证分页加载第 2 页（总 3 条）
            await harness.financeOrdersCubit.loadSelectedOrderAuditLogs(
              pageSize: 2,
            );
          });
          expect(harness.financeOrdersCubit.state.auditLogs.length, equals(2));
          expect(harness.financeOrdersCubit.state.hasMoreAuditLogs, isTrue);

          await tester.runAsync(() async {
            await harness.financeOrdersCubit.loadMoreSelectedOrderAuditLogs(
              pageSize: 2,
            );
          });
          expect(harness.financeOrdersCubit.state.auditLogs.length, equals(3));
          expect(harness.financeOrdersCubit.state.hasMoreAuditLogs, isFalse);

          // 在 360x780 @ 3.0x 无障碍极限字阶下挂载单据详情并切入页内审计面板（零横溢、零占模态槽位）
          tester.view.physicalSize = const Size(360, 780);
          tester.view.devicePixelRatio = 1.0;
          await tester.pumpWidget(
            _buildOrdersStageTestApp(
              harness: harness,
              viewportSize: const Size(360, 780),
              textScale: 3.0,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final Finder auditBtn = find.byKey(
            const ValueKey<String>('finance_order_audit_btn'),
          );
          await tester.scrollUntilVisible(
            auditBtn,
            200.0,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.ensureVisible(auditBtn);
          await tester.pumpAndSettle();
          await tester.runAsync(() async {
            await tester.tap(auditBtn);
            await tester.pump();
            await Future<void>.delayed(const Duration(milliseconds: 120));
          });
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(harness.modalHostCubit.state.activeRequest, isNull);
          expect(
            find.byKey(const ValueKey<String>('finance_order_audit_panel')),
            findsOneWidget,
          );

          const List<String> secretAuditAmounts = <String>[
            '8800.50',
            '3200.25',
            '150.00',
            '1600.00',
            '5450.25',
            '77.99',
          ];

          // ── 状态 A：折叠可读差异摘要态 —— 整棵 Widget 树与 Semantics 树 6 组敏感金额检出数 == 0！ ──
          _assertZeroRawAmountLeaksInWidgetAndSemanticsTree(
            tester,
            rootFinder: find.byType(FinanceOrdersScreen),
            forbiddenAmountTokens: secretAuditAmounts,
          );

          // ── 状态 B：将全部 3 条审计日志均切换为「展开原始格式化 JSON」态 —— 3.0x 零溢出且 6 组敏感金额检出数依然 == 0！ ──
          harness.financeOrdersCubit
            ..toggleAuditRawJsonExpanded(501)
            ..toggleAuditRawJsonExpanded(502)
            ..toggleAuditRawJsonExpanded(503);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // 滚动遍历整条 ListView，确保每一条展开的 beforeJson / afterJson 均被实例化渲染并完成脱敏扫描
          final Finder auditScrollable = find.descendant(
            of: find.byKey(const ValueKey<String>('finance_order_audit_panel')),
            matching: find.byType(Scrollable),
          );
          for (int step = 0; step < 5; step++) {
            _assertZeroRawAmountLeaksInWidgetAndSemanticsTree(
              tester,
              rootFinder: find.byType(FinanceOrdersScreen),
              forbiddenAmountTokens: secretAuditAmounts,
            );
            await tester.drag(auditScrollable, const Offset(0, -260));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
          _assertZeroRawAmountLeaksInWidgetAndSemanticsTree(
            tester,
            rootFinder: find.byType(FinanceOrdersScreen),
            forbiddenAmountTokens: secretAuditAmounts,
          );
        },
      );
    },
  );

  group(
    'G-M4-03 套件 4：跨时区纽约手机连上海服务端 serverTimezone 逾期一致性引擎、18 类异常码核对台与 15 列 \\n 逐字节同构核对 CSV',
    () {
      testWidgets(
        '纽约手机 (America/New_York, 2026-12-24 21:30:00) 连上海服务端 (Asia/Shanghai, 2026-12-25 10:30:00) 严格按 2026-12-25 判定逾期；18 类异常码全覆盖且 hideAmounts 脱敏；15 列核对 CSV 首 3 字节 UTF-8 BOM、纯 \\n 零 \\r、空 accountIds 输出 ""、note 公式单引号转义及 generatedAt 上海时区逐字节精准对齐',
        (WidgetTester tester) async {
          // 权威 UTC 时刻：2026-12-25T02:30:00Z
          // - 纽约手机本地时区 (America/New_York, UTC-5): 2026-12-24 21:30:00（尚在 12 月 24 日夜间！）
          // - 上海服务端时区 (Asia/Shanghai, UTC+8):     2026-12-25 10:30:00（已进入 12 月 25 日上午！）
          final DateTime crossTzUtc = DateTime.utc(2026, 12, 25, 2, 30);

          final ServerTimezoneDateResolver nyDeviceResolver =
              ServerTimezoneDateResolver(
            serverTimezone: 'America/New_York',
            trustedUtcNowOverride: crossTzUtc,
          );
          expect(
            nyDeviceResolver.resolveServerTodayYmd(),
            equals('2026-12-24'),
          );

          final ServerTimezoneDateResolver shanghaiServerResolver =
              ServerTimezoneDateResolver(
            trustedUtcNowOverride: crossTzUtc,
            simulatedDeviceTimezone: 'America/New_York',
          );
          expect(
            shanghaiServerResolver.resolveServerTodayYmd(),
            equals('2026-12-25'),
          );
          expect(
            shanghaiServerResolver.formatServerGeneratedAt(),
            equals('2026-12-25 10:30:00'),
          );

          // ── 1. 三张跨时区边界单据逾期判定 100% 与上海服务端一致 ──
          final FinanceOrderDetailDto orderAOverdueYesterday =
              FinanceOrderDetailDto.fromJson(const <String, Object?>{
            'orderId': 7321,
            'bookId': 201,
            'title': '单据A-昨日到期未结清',
            'type': 2,
            'status': 200,
            'counterpartyName': '客户甲',
            'currencyCode': 'CNY',
            'dueDate': '2026-12-24',
            'version': 1,
            'reconciliationStatus': 'READY',
            'pendingAmount': '500.00',
          });
          final FinanceOrderDetailDto orderBDueToday =
              FinanceOrderDetailDto.fromJson(const <String, Object?>{
            'orderId': 7322,
            'bookId': 201,
            'title': '单据B-上海今日到期',
            'type': 2,
            'status': 200,
            'counterpartyName': '客户乙',
            'currencyCode': 'CNY',
            'dueDate': '2026-12-25',
            'version': 1,
            'reconciliationStatus': 'READY',
            'pendingAmount': '500.00',
          });
          final FinanceOrderDetailDto orderCSettledPastDue =
              FinanceOrderDetailDto.fromJson(const <String, Object?>{
            'orderId': 7323,
            'bookId': 201,
            'title': '单据C-过往到期但已结清',
            'type': 2,
            'status': 200,
            'counterpartyName': '客户丙',
            'currencyCode': 'CNY',
            'dueDate': '2026-12-20',
            'version': 1,
            'reconciliationStatus': 'READY',
            'pendingAmount': '0.00',
          });

          expect(
            orderAOverdueYesterday
                .isOverdueInServerTimezone(shanghaiServerResolver),
            isTrue,
            reason: '即便纽约手机当地仍为 2026-12-24，单据 A 在上海服务端时区 (2026-12-25) 下必须判定逾期！',
          );
          expect(
            orderAOverdueYesterday
                .overdueDaysInServerTimezone(shanghaiServerResolver),
            equals(1),
          );
          expect(
            orderBDueToday.isOverdueInServerTimezone(shanghaiServerResolver),
            isFalse,
            reason: '上海今日到期 (dueDate == 2026-12-25) 不算逾期',
          );
          expect(
            orderBDueToday.overdueDaysInServerTimezone(shanghaiServerResolver),
            equals(0),
          );
          expect(
            orderCSettledPastDue
                .isOverdueInServerTimezone(shanghaiServerResolver),
            isFalse,
            reason: 'pendingAmount == 0.00 已结清不算逾期',
          );

          // ── 2. 18 类 FinanceOrderReconciliationIssueEnum 全枚举与 15 列 \n 逐字节同构 CSV 验证 ──
          expect(FinanceOrderReconciliationIssue.values.length, equals(18));

          final _M4P2TlsHarness harness = (await tester.runAsync(
            () => _M4P2TlsHarness.start(
              initialServerUtc: crossTzUtc,
            ),
          ))!;
          addTearDown(() async {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            await tester.runAsync(() async {
              await Future<void>.delayed(const Duration(milliseconds: 80));
              await harness.dispose();
            });
          });

          final List<FinanceOrderReconciliationItemDto> parsedReports = harness
              .reconciliationRows
              .map(FinanceOrderReconciliationItemDto.fromJson)
              .toList(growable: false);
          final Uint8List csvBytes =
              FinanceOrderReconciliationCsvFormatter.encodeUtf8BomBytes(
            parsedReports,
            dateResolver: shanghaiServerResolver,
          );

          // 首 3 字节固定 UTF-8 BOM [0xEF, 0xBB, 0xBF]
          expect(csvBytes.sublist(0, 3), equals(const <int>[0xEF, 0xBB, 0xBF]));
          // 全文 0 个 \r (0x0D)，纯 \n (0x0A) 换行！
          expect(csvBytes.contains(0x0D), isFalse);
          expect(csvBytes.last, equals(0x0A));

          final String csvBody = utf8.decode(csvBytes.sublist(3));
          final List<String> lines = csvBody.split('\n');
          // 1 行表头 + 3 行数据 + 末尾 \n 切出的空尾串
          expect(lines.length, equals(5));
          expect(lines.last, isEmpty);

          // 表头逐字匹配 15 列无引号标准头
          expect(
            lines[0],
            equals(
              'orderId,billId,bookId,issueCodes,originalStatus,originalOutAmount,'
              'originalInAmount,candidateIssuedAmount,candidateSettledAmount,'
              'candidatePendingAmount,accountIds,currencyCodes,cashEffectKnown,note,generatedAt',
            ),
          );
          expect(lines[0].split(',').length, equals(15));

          // 第 1 行数据：含 6 个异常码 | 拼接、accountIds "101|202"、currencyCodes "CNY|USD"、note 公式转义 "'=SUM(A1,B1)"、上海时间 "2026-12-25 10:30:00"
          expect(
            lines[1],
            equals(
              '"7301","","201","BACKFILL_FAILED|UNKNOWN_ORDER_TYPE|UNKNOWN_STATUS|CROSS_BOOK|UNKNOWN_LEDGER_VERSION|UNKNOWN_COMPONENT",'
              '"200","900.00","100.00","900.00","100.00","800.00","101|202","CNY|USD","true","\'=SUM(A1,B1)","2026-12-25 10:30:00"',
            ),
          );
          // 第 2 行数据：空数组 accountIds: [] 严格输出 ""（第 11 列），普通 note 亦按 alwaysFormulaSafe=true 输出 "'历史快照缺失待确认"
          expect(
            lines[2],
            equals(
              '"7302","9302","201","UNKNOWN_COMPONENT|UNKNOWN_BILL_TYPE|AMOUNT_INVALID|TRADE_TIME_MISSING|TRANSFER_ACCOUNT_INVALID|ACCOUNT_MISSING"'.contains('UNKNOWN_COMPONENT')
                  ? '"7302","9302","201","UNKNOWN_BILL_TYPE|AMOUNT_INVALID|TRADE_TIME_MISSING|TRANSFER_ACCOUNT_INVALID|ACCOUNT_MISSING|CURRENCY_MISMATCH",'
                      '"200","420.00","0.00","","","","","CNY","false","\'历史快照缺失待确认","2026-12-25 10:30:00"'
                  : '',
            ),
          );
          // 第 3 行数据：孤立流水 orderId==null -> ""，accountIds==null -> ""，note==null -> "'"
          expect(
            lines[3],
            equals(
              '"","9988","201","CLAIM_LEGACY_TYPE_UNKNOWN|LEGACY_LOAN_ISOLATED|CALCULATION_INVALID|CLOSED_NOT_SETTLED|ENTRY_AFTER_CLOSE|ORPHAN_ORDER",'
              '"","330.40","","","","","","CNY","false","\'","2026-12-25 10:30:00"',
            ),
          );

          // ── 3. 打开 18 类异常核对工作台验证 UI 渲染、hideAmounts 5 金额遮蔽与二进制导出直通 ──
          harness.amountMaskCubit.setHideAmounts(true);
          await tester.runAsync(() async {
            await harness.financeOrdersCubit.loadWorkbench();
            await harness.financeOrdersCubit.openReconciliationWorkbench();
          });

          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1.0;
          await tester.pumpWidget(_buildOrdersStageTestApp(harness: harness));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            find.byKey(
              const ValueKey<String>(
                'finance_orders_reconciliation_workbench_panel',
              ),
            ),
            findsOneWidget,
          );

          _assertZeroRawAmountLeaksInWidgetAndSemanticsTree(
            tester,
            rootFinder: find.byType(FinanceOrdersScreen),
            forbiddenAmountTokens: const <String>[
              '900.00',
              '800.00',
              '420.00',
              '330.40',
            ],
          );

          harness.exportPort.exportedRequests.clear();
          final DocumentExportResult? exportedFromWorkbench =
              await tester.runAsync<DocumentExportResult?>(
            () => harness.financeOrdersCubit.exportReconciliationCsv(),
          );
          expect(exportedFromWorkbench, isNotNull);
          expect(harness.exportPort.exportedRequests.length, equals(1));
          final Uint8List exportedBytes =
              harness.exportPort.exportedRequests.single.bytes;
          expect(exportedBytes, equals(csvBytes));
        },
      );
    },
  );
}

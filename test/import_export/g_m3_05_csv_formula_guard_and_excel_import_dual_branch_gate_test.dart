import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/accounts/accounts.dart';
import 'package:fortuneboot/features/bills/bills.dart';
import 'package:fortuneboot/features/dictionaries/dictionaries.dart';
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
  String tag = 'm3p4',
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

Future<void> _runRealVoid(
  WidgetTester tester,
  Future<void> Function() action,
) async {
  await _runRealAsync<Object>(tester, () async {
    await action();
    return true;
  });
}

Future<void> _pumpSettledFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
  await tester.pump(const Duration(milliseconds: 240));
}

Future<void> _tapAndWaitSocket(
  WidgetTester tester,
  Finder finder, {
  Duration wait = const Duration(milliseconds: 240),
}) async {
  await tester.ensureVisible(finder);
  await _pumpSettledFrames(tester);
  await _runRealAsync<Object>(tester, () async {
    await tester.tap(finder);
    await tester.pump();
    await Future<void>.delayed(wait);
    return true;
  });
  await _pumpSettledFrames(tester);
}

void _assertZeroSensitiveSubstringLeakage(
  WidgetTester tester,
  List<String> forbiddenSubstrings,
) {
  for (final Element el in find.byType(Text).evaluate()) {
    final Text t = el.widget as Text;
    final String content = t.data ?? t.textSpan?.toPlainText() ?? '';
    for (final String secret in forbiddenSubstrings) {
      expect(
        content.contains(secret),
        isFalse,
        reason: 'Text 节点泄漏了敏感金额 "$secret": "$content"',
      );
    }
  }
  for (final Element el in find.byType(EditableText).evaluate()) {
    final EditableText et = el.widget as EditableText;
    final String val = et.controller.value.text;
    for (final String secret in forbiddenSubstrings) {
      expect(
        val.contains(secret),
        isFalse,
        reason: 'EditableText.controller.value 泄漏了敏感原值 "$secret": "$val"',
      );
    }
  }
  for (final Element el in find.byType(Semantics).evaluate()) {
    final RenderObject? ro = el.renderObject;
    if (ro is RenderSemanticsAnnotations) {
      final String semLabel = ro.properties.label ?? '';
      for (final String secret in forbiddenSubstrings) {
        expect(
          semLabel.contains(secret),
          isFalse,
          reason: 'Semantics 无障碍标签泄漏了敏感数值 "$secret": "$semLabel"',
        );
      }
    }
  }
}

class _RecordedHttpCall {
  const _RecordedHttpCall({
    required this.method,
    required this.path,
    required this.query,
    required this.headers,
    required this.rawBody,
  });

  final String method;
  final String path;
  final Map<String, String> query;
  final Map<String, String> headers;
  final Uint8List rawBody;
}

class _RecordingDocumentExportPort implements DocumentExportPort {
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

class _FakeImportFilePickerPort implements FilePickerPort {
  PickedAttachmentDescriptor? nextImportExcel;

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
  }) async {
    return const <PickedAttachmentDescriptor>[];
  }

  @override
  Future<PickedAttachmentDescriptor?> pickImportExcelFile() async {
    return nextImportExcel;
  }
}

enum _ServerImportReplyMode {
  jsonSuccess3Bills,
  jsonSuccess620Bills,
  jsonBusinessError103,
  binaryErrorWorkbookXlsx,
}

class _M3P4TlsHarness {
  _M3P4TlsHarness._({
    required this.server,
    required this.origin,
    required this.apiClient,
    required this.activeScopeCubit,
    required this.amountMaskCubit,
    required this.coordinationCubit,
    required this.modalHostCubit,
    required this.exportPort,
    required this.filePickerPort,
    required this.billsApiService,
    required this.importExportApiService,
    required this.importedBillsResolutionService,
    required this.billsStreamCubit,
    required this.billImportExportCubit,
    required this.recordedCalls,
  });

  final HttpServer server;
  final ServerOriginKey origin;
  final FortuneApiClient apiClient;
  final ActiveScopeCubit activeScopeCubit;
  final AmountMaskCubit amountMaskCubit;
  final BillStreamCoordinationCubit coordinationCubit;
  final BusinessModalHostCubit modalHostCubit;
  final _RecordingDocumentExportPort exportPort;
  final _FakeImportFilePickerPort filePickerPort;
  final BillsApiService billsApiService;
  final BillImportExportApiService importExportApiService;
  final ImportedBillsResolutionService importedBillsResolutionService;
  final BillsStreamCubit billsStreamCubit;
  final BillImportExportCubit billImportExportCubit;
  final List<_RecordedHttpCall> recordedCalls;

  int simulatedTotalCount = 505;
  int simulatedBookRevision = 10;
  bool mutateBookRevisionOnFirstSecondBatch = false;
  bool _hasTriggeredMidExportMutation = false;

  _ServerImportReplyMode importReplyMode =
      _ServerImportReplyMode.jsonSuccess3Bills;

  final Uint8List templateWorkbookBytes = Uint8List.fromList(<int>[
    0x50,
    0x4B,
    0x03,
    0x04,
    0x14,
    0x00,
    ...utf8.encode('FORTUNE_TEMPLATE_XLSX_V3'),
  ]);

  final Uint8List reimportableSubsetBytes = Uint8List.fromList(<int>[
    0x50,
    0x4B,
    0x03,
    0x04,
    0x14,
    0x00,
    ...utf8.encode('FORTUNE_REIMPORTABLE_SUBSET_320'),
  ]);

  /// 模拟含 ZIP/XLSX 魔数 `0x50, 0x4B, 0x03, 0x04` 与非 UTF-8 原始字节（`0xFF, 0xFE, 0x80, 0x99`）的《账单导入错误.xlsx》。
  final Uint8List errorWorkbookBinaryBytes = Uint8List.fromList(<int>[
    0x50,
    0x4B,
    0x03,
    0x04,
    0xFF,
    0xFE,
    0x80,
    0x99,
    0xC3,
    0x28,
    ...utf8.encode('ERROR_ANNOTATED_WORKBOOK_PAYLOAD'),
    0xFA,
    0xFB,
  ]);

  late List<Map<String, Object?>> dataset505Rows;

  static Future<_M3P4TlsHarness> start({
    GroupRole initialRole = GroupRole.owner,
    bool initialHideAmounts = false,
  }) async {
    HttpOverrides.global = null;
    final HttpServer server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      _buildTlsServerContext(),
    );

    final ServerOriginKey origin = ServerOriginKey.fromHostPort(
      host: '127.0.0.1',
      port: server.port,
    );
    final InMemorySecureVault secureVault = InMemorySecureVault();
    final TrustedCertFingerprintStore pinStore =
        TrustedCertFingerprintStore(secureVault: secureVault);
    await pinStore.savePinAndVerifyReadback(
      origin: origin,
      sha256Fingerprint: _kTestCertSha256,
    );

    final ActiveSessionVault sessionVault =
        ActiveSessionVault(secureVault: secureVault);
    await sessionVault.establishSession(
      serverId: origin.originId,
      serverBaseUrl: origin.baseUri.toString(),
      userId: 88,
      jwtToken: _buildTestJwt(userId: 88),
    );

    final ActiveScopeCubit activeScopeCubit = ActiveScopeCubit()
      ..establishAuthenticatedSession(
        serverId: origin.originId,
        userId: 88,
        username: 'captain_m3p4',
        groupId: 10,
        groupRole: initialRole,
        bookId: 201,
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
    final ServerRevocationOutboxStore outboxStore = ServerRevocationOutboxStore(
      secureVault: secureVault,
      tlsClientFactory: tlsFactory,
      clockTracker: clockTracker,
    );

    final FortuneApiClient apiClient = FortuneApiClient(
      origin: origin,
      tlsClientFactory: tlsFactory,
      activeSessionVault: sessionVault,
      outboxStore: outboxStore,
      clockTracker: clockTracker,
      scopeReader: activeScopeCubit,
    );

    final AmountMaskCubit amountMaskCubit = AmountMaskCubit(
      initialHideAmounts: initialHideAmounts,
    );
    final BillStreamCoordinationCubit coordinationCubit =
        BillStreamCoordinationCubit();
    final BusinessModalHostCubit modalHostCubit = BusinessModalHostCubit();
    final _RecordingDocumentExportPort exportPort =
        _RecordingDocumentExportPort();
    final _FakeImportFilePickerPort filePickerPort =
        _FakeImportFilePickerPort();

    final BillsApiService billsApiService = BillsApiService(
      apiClientProvider: () => apiClient,
    );
    final BillImportExportApiService importExportApiService =
        BillImportExportApiService(
      apiClientProvider: () => apiClient,
      billsApiService: billsApiService,
    );
    final ImportedBillsResolutionService importedBillsResolutionService =
        ImportedBillsResolutionService(
      apiClientProvider: () => apiClient,
    );

    final BillsStreamCubit billsStreamCubit = BillsStreamCubit(
      apiService: billsApiService,
      activeScopeCubit: activeScopeCubit,
      dictionariesLookupPort:
          DictionariesApiService(apiClientProvider: () => apiClient),
      accountsLookupPort:
          AccountsApiService(apiClientProvider: () => apiClient),
      coordinationCubit: coordinationCubit,
      modalHostCubit: modalHostCubit,
      importExportApiService: importExportApiService,
      documentExportPort: exportPort,
      nodeBaselineProvider: () => const ServerNodeBaselineInfo.modernFreeze(),
      autoLoadOnInit: false,
    );

    final BillImportExportCubit billImportExportCubit = BillImportExportCubit(
      apiService: importExportApiService,
      activeScopeCubit: activeScopeCubit,
      importedBillsResolutionService: importedBillsResolutionService,
      documentExportPort: exportPort,
      filePickerPort: filePickerPort,
      modalHostCubit: modalHostCubit,
      coordinationCubit: coordinationCubit,
      nodeBaselineProvider: () => const ServerNodeBaselineInfo.modernFreeze(),
    );

    final List<_RecordedHttpCall> recordedCalls = <_RecordedHttpCall>[];
    final _M3P4TlsHarness harness = _M3P4TlsHarness._(
      server: server,
      origin: origin,
      apiClient: apiClient,
      activeScopeCubit: activeScopeCubit,
      amountMaskCubit: amountMaskCubit,
      coordinationCubit: coordinationCubit,
      modalHostCubit: modalHostCubit,
      exportPort: exportPort,
      filePickerPort: filePickerPort,
      billsApiService: billsApiService,
      importExportApiService: importExportApiService,
      importedBillsResolutionService: importedBillsResolutionService,
      billsStreamCubit: billsStreamCubit,
      billImportExportCubit: billImportExportCubit,
      recordedCalls: recordedCalls,
    );
    harness.dataset505Rows = _build505RichTestRows();

    server.listen((HttpRequest req) async {
      final BytesBuilder bb = BytesBuilder(copy: false);
      await for (final List<int> chunk in req) {
        bb.add(chunk);
      }
      final Uint8List rawBody = bb.takeBytes();
      final Map<String, String> hdrs = <String, String>{};
      req.headers.forEach((String name, List<String> values) {
        hdrs[name.toLowerCase()] = values.join(',');
      });

      recordedCalls.add(
        _RecordedHttpCall(
          method: req.method,
          path: req.uri.path,
          query: req.uri.queryParameters,
          headers: hdrs,
          rawBody: rawBody,
        ),
      );

      req.response.headers.set(
        'Date',
        'Thu, 24 Dec 2026 12:00:00 GMT',
      );

      final String p = req.uri.path;

      if (p == '/fortune/bill/getPage') {
        harness._handleBillGetPage(req);
        return;
      }
      if (p == '/fortune/bill/201/excelTemplate') {
        req.response
          ..statusCode = HttpStatus.ok
          ..headers.set(
            HttpHeaders.contentTypeHeader,
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          )
          ..add(harness.templateWorkbookBytes);
        await req.response.close();
        return;
      }
      if (p == '/fortune/bill/import/excel') {
        req.response
          ..statusCode = HttpStatus.ok
          ..headers.set(
            HttpHeaders.contentTypeHeader,
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          )
          ..add(harness.reimportableSubsetBytes);
        await req.response.close();
        return;
      }
      if (p == '/fortune/bill/201/import' && req.method == 'POST') {
        await harness._handleBillImportPost(req);
        return;
      }

      // 字典与账户空列表默认响应
      if (p.endsWith('/getEnableList') || p.endsWith('/getList')) {
        _replyJson(req, data: const <Object?>[]);
        return;
      }

      _replyJson(
        req,
        code: 404,
        msg: 'Unmapped test endpoint: ${req.method} $p',
      );
    });

    return harness;
  }

  void _handleBillGetPage(HttpRequest req) {
    final Map<String, String> q = req.uri.queryParameters;

    // 分支 1：M0-S6 `billIds` 精确批量回查（服务端硬门禁：单次 > 500 个 ID 直接返 103！）
    final String? billIdsParam = q['billIds'];
    if (billIdsParam != null && billIdsParam.trim().isNotEmpty) {
      final List<int> ids = billIdsParam
          .split(',')
          .map((String s) => int.parse(s.trim()))
          .toList(growable: false);
      if (ids.length > 500) {
        _replyJson(
          req,
          code: FortuneBizCodes.invalidParameter,
          msg: 'billIds exceeds 500 cap: ${ids.length}',
        );
        return;
      }
      final List<Map<String, Object?>> matched = ids
          .map(
            (int id) => <String, Object?>{
              'billId': id,
              'bookId': 201,
              'title': '批量导入流水 #$id',
              'billType': 1,
              'amount': '358.75',
              'currencyCode': 'USD',
              'convertedAmount': '2596.40',
              'toCurrencyCode': 'CNY',
              'bookConvertedAmount': '2596.40',
              'accountName': '招行全币卡',
              'categoryName': '企业采购',
              'memberName': '',
              'tradeTime': '2026-12-24 10:00:00',
            },
          )
          .toList(growable: false);
      _replyJson(
        req,
        data: <String, Object?>{
          'rows': matched,
          'total': matched.length,
          'bookRevision': simulatedBookRevision,
          'paginationMode': 'OFFSET',
        },
      );
      return;
    }

    // 分支 2：模拟总笔数超限（如 10,001 / 12,000 / 6,500 / 320）
    final int pageSize = int.tryParse(q['pageSize'] ?? '20') ?? 20;
    if (simulatedTotalCount != 505) {
      final int sliceCount = simulatedTotalCount == 0
          ? 0
          : (pageSize < simulatedTotalCount ? pageSize : simulatedTotalCount);
      final List<Map<String, Object?>> stubRows = <Map<String, Object?>>[
        for (int i = 0; i < sliceCount && i < dataset505Rows.length; i++)
          dataset505Rows[i],
      ];
      _replyJson(
        req,
        data: <String, Object?>{
          'rows': stubRows,
          'total': simulatedTotalCount,
          'bookRevision': simulatedBookRevision,
          'paginationMode': 'KEYSET',
        },
      );
      return;
    }

    // 分支 3：505 笔真实同向键集游标分页 + 可选第二页首次 bookRevision 水位漂移仿真
    final int? cursorBillId = int.tryParse(q['cursorBillId'] ?? '');
    int startIdx = 0;
    if (cursorBillId != null) {
      final int found = dataset505Rows.indexWhere(
        (Map<String, Object?> r) => r['billId'] == cursorBillId,
      );
      startIdx = found >= 0 ? found + 1 : dataset505Rows.length;
      if (mutateBookRevisionOnFirstSecondBatch &&
          !_hasTriggeredMidExportMutation) {
        _hasTriggeredMidExportMutation = true;
        simulatedBookRevision += 1;
      }
    }

    final int endIdx = (startIdx + pageSize > dataset505Rows.length)
        ? dataset505Rows.length
        : (startIdx + pageSize);
    final List<Map<String, Object?>> pageRows =
        dataset505Rows.sublist(startIdx, endIdx);
    final bool hasMore = endIdx < dataset505Rows.length && pageRows.isNotEmpty;
    final Map<String, Object?>? lastRow =
        pageRows.isEmpty ? null : pageRows.last;

    _replyJson(
      req,
      data: <String, Object?>{
        'rows': pageRows,
        'total': dataset505Rows.length,
        'bookRevision': simulatedBookRevision,
        'paginationMode': 'KEYSET',
        'nextCursorTradeTime': hasMore ? lastRow!['tradeTime'] : null,
        'nextCursorBillId': hasMore ? lastRow!['billId'] : null,
      },
    );
  }

  Future<void> _handleBillImportPost(HttpRequest req) async {
    switch (importReplyMode) {
      case _ServerImportReplyMode.jsonSuccess3Bills:
        _replyJson(
          req,
          data: const <String, Object?>{
            'totalCount': 3,
            'successCount': 3,
            'failCount': 0,
            'billIdList': <int>[9001, 9002, 9003],
            'message': '全部校验通过并入账',
          },
        );
        return;

      case _ServerImportReplyMode.jsonSuccess620Bills:
        final List<int> ids620 = <int>[
          for (int id = 10001; id <= 10620; id++) id,
        ];
        _replyJson(
          req,
          data: <String, Object?>{
            'totalCount': 620,
            'successCount': 620,
            'failCount': 0,
            'billIdList': ids620,
            'message': '620 笔大批量导入成功',
          },
        );
        return;

      case _ServerImportReplyMode.jsonBusinessError103:
        _replyJson(
          req,
          code: FortuneBizCodes.invalidParameter,
          msg: '模板列头校验不匹配，请下载最新标准导入模板',
        );
        return;

      case _ServerImportReplyMode.binaryErrorWorkbookXlsx:
        req.response
          ..statusCode = HttpStatus.ok
          ..headers.set(
            HttpHeaders.contentTypeHeader,
            'application/octet-stream',
          )
          ..headers.set(
            'content-disposition',
            "attachment; filename*=UTF-8''%E8%B4%A6%E5%8D%95%E5%AF%BC%E5%85%A5%E9%94%99%E8%AF%AF.xlsx",
          )
          ..add(errorWorkbookBinaryBytes);
        await req.response.close();
        return;
    }
  }

  static List<Map<String, Object?>> _build505RichTestRows() {
    final List<Map<String, Object?>> rows = <Map<String, Object?>>[];

    // 第 1 行（billId=5505）：跨外币转账 100.0000 USD -> 780.00 HKD，CNY 账本 bookConvertedAmount=724.50，含多重公式注入文本！
    rows.add(<String, Object?>{
      'billId': 5505,
      'bookId': 201,
      'bookName': '全球育儿账本',
      'title': '=1+1',
      'tradeTime': '2026-12-24 20:00:00',
      'billType': 3,
      'accountId': 11,
      'accountName': '  =evil()',
      'toAccountId': 12,
      'toAccountName': '汇丰港币户',
      'currencyCode': 'USD',
      'amount': '100.1234',
      'toCurrencyCode': 'HKD',
      'convertedAmount': '780.00',
      'bookConvertedAmount': '724.50',
      'categoryAmountPair': const <Map<String, Object?>>[],
      'tagList': const <Map<String, Object?>>[
        <String, Object?>{'tagId': 1, 'tagName': '-SUM(A1:A5)'},
      ],
      'memberList': const <Map<String, Object?>>[
        <String, Object?>{'memberId': 1, 'memberName': '@SUM(1,2)'},
      ],
      'payeeName': '\t=1+1',
      'extras': const <Map<String, Object?>>[
        <String, Object?>{
          'extraType': 1,
          'amount': '2.5000',
          'remark': '电汇费',
        },
      ],
      'confirm': true,
      'include': true,
      'orderId': 77,
      'hasFile': true,
      'remark': '\r=1+1,\n"跨境附言"',
    });

    // 第 2 行（billId=5504）：历史 4 位小数负数消费退款 -12.3456 + `+cmd` 分类注入 + 空成员回显 `未指定`
    rows.add(<String, Object?>{
      'billId': 5504,
      'bookId': 201,
      'bookName': '全球育儿账本',
      'title': '母婴用品退货退款',
      'tradeTime': '2026-12-24 19:59:00',
      'billType': 1,
      'accountId': 13,
      'accountName': '招行储蓄卡',
      'currencyCode': 'CNY',
      'amount': '-12.3456',
      'bookConvertedAmount': '-12.3456',
      'categoryAmountPair': const <Map<String, Object?>>[
        <String, Object?>{
          'categoryId': 301,
          'categoryName': "+cmd|' /C calc'!A0",
          'amount': '-12.3456',
        },
      ],
      'tagList': const <Map<String, Object?>>[],
      'memberList': const <Map<String, Object?>>[],
      'payeeName': '京东自营',
      'confirm': true,
      'include': true,
      'hasFile': false,
      'remark': '原路退回 4 位精度无损',
    });

    // 第 3..505 行（共 503 行常规双页跨批流水，总计精确 505 行）
    for (int i = 3; i <= 505; i++) {
      final int billId = 5506 - i;
      final int minute = (505 - i) % 60;
      final int hour = ((505 - i) ~/ 60) % 18;
      final String hh = hour.toString().padLeft(2, '0');
      final String mm = minute.toString().padLeft(2, '0');
      rows.add(<String, Object?>{
        'billId': billId,
        'bookId': 201,
        'bookName': '全球育儿账本',
        'title': '日常开销流水 #$billId',
        'tradeTime': '2026-12-23 $hh:$mm:00',
        'billType': 1,
        'accountId': 13,
        'accountName': '招行储蓄卡',
        'currencyCode': 'CNY',
        'amount': '25.80',
        'bookConvertedAmount': '25.80',
        'categoryAmountPair': const <Map<String, Object?>>[
          <String, Object?>{
            'categoryId': 302,
            'categoryName': '餐饮生鲜',
            'amount': '25.80',
          },
        ],
        'memberList': const <Map<String, Object?>>[],
        'confirm': true,
        'include': true,
        'hasFile': false,
        'remark': '',
      });
    }
    return rows;
  }

  Future<void> dispose() async {
    await billImportExportCubit.close();
    await billsStreamCubit.close();
    await modalHostCubit.close();
    await coordinationCubit.close();
    await amountMaskCubit.close();
    await activeScopeCubit.close();
    apiClient.close(force: true);
    await server.close(force: true);
  }
}

void _replyJson(
  HttpRequest req, {
  int code = 0,
  String msg = 'ok',
  Object? data,
}) {
  final String encoded = jsonEncode(<String, Object?>{
    'code': code,
    'msg': msg,
    'data': data,
  });
  req.response
    ..statusCode = HttpStatus.ok
    ..headers.set(
      HttpHeaders.contentTypeHeader,
      'application/json; charset=utf-8',
    )
    ..write(encoded)
    ..close();
}

Widget _wrapWithFortuneTheme({
  required _M3P4TlsHarness harness,
  required Widget child,
  HigTypographyScale? scaleOverride,
}) {
  final ThemeData theme = buildFortuneThemeData(
    brightness: Brightness.light,
  );
  return MultiBlocProvider(
    providers: <BlocProvider<dynamic>>[
      BlocProvider<ActiveScopeCubit>.value(value: harness.activeScopeCubit),
      BlocProvider<AmountMaskCubit>.value(value: harness.amountMaskCubit),
      BlocProvider<BusinessModalHostCubit>.value(value: harness.modalHostCubit),
      BlocProvider<BillStreamCoordinationCubit>.value(
        value: harness.coordinationCubit,
      ),
    ],
    child: MaterialApp(
      theme: theme,
      locale: const Locale('zh'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (BuildContext context, Widget? inner) {
        if (scaleOverride == null) {
          return inner!;
        }
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: scaleOverride),
          child: inner!,
        );
      },
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  HttpOverrides.global = null;

  setUp(() {
    HttpOverrides.global = null;
  });

  group(
    'G-M3-05 (Suite 1) 本地双币种 \\uFEFF UTF-8 BOM + 防公式注入对账 CSV 导出、>10,000 硬阻断、bookRevision 重锚与三角色无障碍门禁',
    () {
      testWidgets(
        '1.1 total > 10,000 (10,001) 前置硬阻断（0 次 pageSize=500 拉取、0 次文件导出）且全仓 lib/ 0 处引用已废止 /fortune/bill/excel',
        (WidgetTester tester) async {
          // 静态全量扫描 lib/：断言 0 处引用 `/fortune/bill/excel`
          final Directory libDir = Directory('lib');
          final List<String> forbiddenHits = <String>[];
          for (final FileSystemEntity entity
              in libDir.listSync(recursive: true)) {
            if (entity is File && entity.path.endsWith('.dart')) {
              final String content = entity.readAsStringSync();
              if (content.contains('/fortune/bill/excel')) {
                forbiddenHits.add(entity.path);
              }
            }
          }
          expect(
            forbiddenHits,
            isEmpty,
            reason: '移动端已全面废止调用 /fortune/bill/excel，lib/ 中必须 0 引用',
          );

          final _M3P4TlsHarness harness = await _runRealAsync<_M3P4TlsHarness>(
            tester,
            () => _M3P4TlsHarness.start(),
          );
          addTearDown(() => tester.runAsync(harness.dispose));

          harness.simulatedTotalCount = 10001;
          await _runRealVoid(
            tester,
            () => harness.billsStreamCubit.loadFirstPage(),
          );

          await tester.pumpWidget(
            _wrapWithFortuneTheme(
              harness: harness,
              child: BillsStreamScreen(cubit: harness.billsStreamCubit),
            ),
          );
          await _pumpSettledFrames(tester);

          harness.recordedCalls.clear();
          harness.exportPort.exportedRequests.clear();

          await tester.tap(
            find.byKey(const ValueKey<String>('bills_top_more_menu_btn')),
          );
          await _pumpSettledFrames(tester);
          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('bills_export_dual_currency_csv_btn'),
            ),
          );

          // 仅允许 1 次 pageSize=1 预检，0 次 pageSize=500 批量拉取，0 次 /fortune/bill/excel，0 次文件导出！
          final Iterable<_RecordedHttpCall> batch500Calls = harness
              .recordedCalls
              .where((_RecordedHttpCall c) => c.query['pageSize'] == '500');
          expect(
            batch500Calls,
            isEmpty,
            reason: 'total=10,001 超限时必须 100% 本地前置阻断，严禁发起 pageSize=500 批量拉取',
          );
          expect(
            harness.recordedCalls.any(
              (_RecordedHttpCall c) => c.path == '/fortune/bill/excel',
            ),
            isFalse,
          );
          expect(harness.exportPort.exportedRequests, isEmpty);
          expect(
            find.byKey(
              const ValueKey<String>('bills_csv_export_blocked_banner'),
            ),
            findsOneWidget,
          );
          expect(find.textContaining('10,000'), findsOneWidget);
        },
      );

      testWidgets(
        '1.2 505 笔跨页 pageSize=500 + bookRevision 漂移重锚拉齐、首 3 字节 [0xEF,0xBB,0xBF]、三金额双币种、4 位小数负数保留与 =+-@\\t\\r/前导空白全量单引号转义 + 三角色常驻 >=44x44pt',
        (WidgetTester tester) async {
          final _M3P4TlsHarness harness = await _runRealAsync<_M3P4TlsHarness>(
            tester,
            _M3P4TlsHarness.start,
          );
          addTearDown(() => tester.runAsync(harness.dispose));

          harness.simulatedTotalCount = 505;
          harness.mutateBookRevisionOnFirstSecondBatch = true;
          await _runRealVoid(
            tester,
            () => harness.billsStreamCubit.loadFirstPage(),
          );

          final SemanticsHandle semanticsHandle = tester.ensureSemantics();

          await tester.pumpWidget(
            _wrapWithFortuneTheme(
              harness: harness,
              child: BillsStreamScreen(cubit: harness.billsStreamCubit),
            ),
          );
          await _pumpSettledFrames(tester);

          // 校验 OWNER / ACTOR / VISITOR 三角色下按钮常驻启用、触控热区 >= 44x44pt 且无障碍标签精确匹配
          for (final GroupRole role in <GroupRole>[
            GroupRole.owner,
            GroupRole.actor,
            GroupRole.visitor,
          ]) {
            harness.activeScopeCubit.switchActiveBookScope(
              groupId: 10,
              groupRole: role,
              bookId: 201,
              baseCurrency: 'CNY',
            );
            await _pumpSettledFrames(tester);

            await tester.tap(
              find.byKey(const ValueKey<String>('bills_top_more_menu_btn')),
            );
            await _pumpSettledFrames(tester);

            final Finder exportBtn = find.byKey(
              const ValueKey<String>('bills_export_dual_currency_csv_btn'),
            );
            expect(exportBtn, findsOneWidget);
            final Size btnSize = tester.getSize(exportBtn);
            expect(btnSize.width, greaterThanOrEqualTo(44.0));
            expect(btnSize.height, greaterThanOrEqualTo(44.0));
            expect(
              find.bySemanticsLabel('导出当前筛选流水双币种对账 CSV'),
              findsOneWidget,
            );
            final HigTouchTarget targetWidget =
                tester.widget<HigTouchTarget>(exportBtn);
            expect(
              targetWidget.onTap,
              isNotNull,
              reason: '角色 $role 下「导出账单明细 (CSV)」必须常驻启用',
            );
            Navigator.of(tester.element(exportBtn)).pop();
            await _pumpSettledFrames(tester);
          }

          // 以 VISITOR 访客身份触发 505 笔跨页双币种对账 CSV 导出（同时触发 1 次 bookRevision 水位突变重锚）
          harness.recordedCalls.clear();
          harness.exportPort.exportedRequests.clear();

          await tester.tap(
            find.byKey(const ValueKey<String>('bills_top_more_menu_btn')),
          );
          await _pumpSettledFrames(tester);
          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('bills_export_dual_currency_csv_btn'),
            ),
            wait: const Duration(milliseconds: 200),
          );
          if (harness.exportPort.exportedRequests.isEmpty) {
            await tester.runAsync(() async {
              for (int i = 0; i < 30; i++) {
                if (harness.exportPort.exportedRequests.isNotEmpty) {
                  break;
                }
                await Future<void>.delayed(const Duration(milliseconds: 40));
              }
            });
            await tester.pumpAndSettle();
          }

          expect(harness.exportPort.exportedRequests, hasLength(1));
          final DocumentExportRequest exported =
              harness.exportPort.exportedRequests.single;
          expect(exported.format, equals(ExportDocumentFormat.utf8BomCsv));

          // 1) 首 3 字节恒为 [0xEF, 0xBB, 0xBF] (\uFEFF UTF-8 BOM)
          expect(exported.bytes.length, greaterThan(3));
          expect(
            exported.bytes.sublist(0, 3),
            equals(const <int>[0xEF, 0xBB, 0xBF]),
          );

          // 2) 行分隔符严格为 RFC4180 \r\n
          final String utf8Body = utf8.decode(exported.bytes.sublist(3));
          expect(utf8Body.contains('\r\n'), isTrue);

          // 3) RFC4180 解析后精确 1 表头 + 505 数据行 = 506 行，无重行无漏行
          final List<List<String>> table =
              FormulaSafeCsvEncoder.decodeUtf8BomRfc4180(exported.bytes);
          expect(table.length, equals(506));
          expect(
            table.first,
            equals(DualCurrencyBillCsvFormatter.headerColumns),
          );

          // 4) 第 1 数据行（跨外币转账 + 6 类公式注入变体）逐列断言
          final List<String> row1 = table[1];
          expect(row1[0], equals('5505')); // 账单ID
          expect(row1[4], equals("'=1+1")); // 标题 `=1+1` -> `'=1+1`
          expect(
            row1[5],
            equals("'  =evil() -> 汇丰港币户"),
          ); // 前导空格公式 `  =evil()` -> `'  =evil()`
          expect(row1[6], equals('USD')); // 原币币种
          expect(row1[7], equals('100.1234')); // 原币金额 4 位小数保真
          expect(row1[8], equals('HKD')); // 目标账户币种
          expect(row1[9], equals('780.00')); // 目标折算金额
          expect(row1[10], equals('724.50')); // 账本本位币金额 bookConvertedAmount
          expect(row1[12], equals("'-SUM(A1:A5)")); // 标签 `-` 转义
          expect(row1[13], equals("'@SUM(1,2)")); // 成员 `@` 转义
          expect(row1[14], equals("'\t=1+1")); // 交易对象 `\t` 转义
          expect(row1[20], equals("'\r=1+1,\n\"跨境附言\"")); // 备注 `\r` + 换行 + 引号往返无错位

          // 5) 第 2 数据行（纯数字负数退款 `-12.3456` 保留原值不前置单引号 + `+cmd` 转义 + 空成员输出 `未指定`）
          final List<String> row2 = table[2];
          expect(row2[0], equals('5504'));
          expect(row2[7], equals('-12.3456')); // 纯十进制负数保留原值可 SUM 求和
          expect(row2[10], equals('-12.3456'));
          expect(row2[11], equals("'+cmd|' /C calc'!A0")); // `+cmd` 单引号转义
          expect(row2[13], equals('未指定')); // 空成员恒输出 `未指定`
          semanticsHandle.dispose();
        },
      );
    },
  );

  group(
    'G-M3-05 (Suite 2) View 5.2 标准模板下载、5,000/10,000 双阈值预检、POST /fortune/bill/{bookId}/import 双 Content-Type 分支与 #13 >500 分块回查门禁',
    () {
      testWidgets(
        '2.1 标准模板下载（VISITOR 可用）与可回导 Excel 子集 5,000 / 10,000 双阈值预检（>10,000 硬阻断、6,500 分段拦截 0 下载、<=5,000 正常下载）',
        (WidgetTester tester) async {
          final _M3P4TlsHarness harness = await _runRealAsync<_M3P4TlsHarness>(
            tester,
            () => _M3P4TlsHarness.start(initialRole: GroupRole.visitor),
          );
          addTearDown(() => tester.runAsync(harness.dispose));

          await tester.pumpWidget(
            _wrapWithFortuneTheme(
              harness: harness,
              child: BillImportExportCenterView(
                cubit: harness.billImportExportCubit,
              ),
            ),
          );
          await _pumpSettledFrames(tester);

          // 不可回导子集说明卡片显著披露
          expect(
            find.byKey(
              const ValueKey<String>('view_5_2_reimportable_subset_disclosure'),
            ),
            findsOneWidget,
          );

          // 1) VISITOR 下载标准模板：`GET /fortune/bill/201/excelTemplate` -> 导出 `账单导入模板.xlsx`
          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('view_5_2_download_template_btn'),
            ),
          );
          expect(harness.exportPort.exportedRequests, hasLength(1));
          expect(
            harness.exportPort.exportedRequests.single.suggestedFileName,
            equals('账单导入模板.xlsx'),
          );
          expect(
            harness.exportPort.exportedRequests.single.bytes,
            equals(harness.templateWorkbookBytes),
          );

          // 2) total = 12,000 (> 10,000) -> 100% 硬阻断，0 次 `/fortune/bill/import/excel` 请求
          harness.simulatedTotalCount = 12000;
          harness.recordedCalls.clear();
          harness.exportPort.exportedRequests.clear();

          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('view_5_2_export_reimportable_excel_btn'),
            ),
          );
          expect(
            harness.recordedCalls.any(
              (_RecordedHttpCall c) => c.path == '/fortune/bill/import/excel',
            ),
            isFalse,
          );
          expect(harness.exportPort.exportedRequests, isEmpty);
          expect(
            harness.billImportExportCubit.state.lastExcelPreflightOutcome,
            equals(ReimportableExcelPreflightOutcome.hardBlockedOver10000),
          );

          // 3) total = 6,500 (5,000 < total <= 10,000) -> 100% 前置分段筛选拦截，0 次静默下载超限表
          harness.simulatedTotalCount = 6500;
          harness.recordedCalls.clear();

          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('view_5_2_export_reimportable_excel_btn'),
            ),
          );
          expect(
            harness.recordedCalls.any(
              (_RecordedHttpCall c) => c.path == '/fortune/bill/import/excel',
            ),
            isFalse,
          );
          expect(harness.exportPort.exportedRequests, isEmpty);
          expect(
            harness.billImportExportCubit.state.lastExcelPreflightOutcome,
            equals(
              ReimportableExcelPreflightOutcome
                  .segmentedFilterInterceptedOver5000,
            ),
          );
          expect(find.textContaining('5,000'), findsWidgets);

          // 4) 缩小日期范围后 total = 320 (<= 5,000) -> 放行下载 `/fortune/bill/import/excel` 并落盘
          harness.simulatedTotalCount = 320;
          await tester.enterText(
            find.byKey(const ValueKey<String>('view_5_2_export_start_date')),
            '2026-10-01',
          );
          await tester.enterText(
            find.byKey(const ValueKey<String>('view_5_2_export_end_date')),
            '2026-12-24',
          );
          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('view_5_2_export_reimportable_excel_btn'),
            ),
          );

          final Iterable<_RecordedHttpCall> excelCalls =
              harness.recordedCalls.where(
            (_RecordedHttpCall c) => c.path == '/fortune/bill/import/excel',
          );
          expect(excelCalls, hasLength(1));
          expect(
            excelCalls.single.query['tradeTimeStartTime'],
            equals('2026-10-01'),
          );
          expect(harness.exportPort.exportedRequests, hasLength(1));
          expect(
            harness.exportPort.exportedRequests.single.bytes,
            equals(harness.reimportableSubsetBytes),
          );
        },
      );

      testWidgets(
        '2.2 POST /fortune/bill/{bookId}/import VISITOR 0 发包、本地三重门禁（禁 .csv/.pdf、禁 0B、禁 >10MB）0 发包、单数 @RequestPart("file") 与 JSON / 二进制《账单导入错误.xlsx》零崩溃双分支',
        (WidgetTester tester) async {
          final _M3P4TlsHarness harness = await _runRealAsync<_M3P4TlsHarness>(
            tester,
            () => _M3P4TlsHarness.start(initialRole: GroupRole.visitor),
          );
          addTearDown(() => tester.runAsync(harness.dispose));

          await tester.pumpWidget(
            _wrapWithFortuneTheme(
              harness: harness,
              child: BillImportExportCenterView(
                cubit: harness.billImportExportCubit,
              ),
            ),
          );
          await _pumpSettledFrames(tester);

          // 1) VISITOR 渲染不透明禁用灰锁止卡片，且函数级直调 submitImportExcel 0 发包！
          expect(
            find.byKey(
              const ValueKey<String>('view_5_2_visitor_import_lock_card'),
            ),
            findsOneWidget,
          );
          harness.recordedCalls.clear();
          final PickedAttachmentDescriptor validXlsx =
              PickedAttachmentDescriptor(
            fileName: '2026Q4账单.XLSX',
            sizeBytes: 128,
            bytes: Uint8List.fromList(<int>[0x50, 0x4B, 0x03, 0x04, 1, 2, 3]),
            mimeType: 'application/octet-stream',
          );
          await _runRealVoid(
            tester,
            () => harness.billImportExportCubit.submitImportExcel(
              fileOverride: validXlsx,
            ),
          );
          expect(
            harness.recordedCalls,
            isEmpty,
            reason: 'VISITOR 角色下任何导入调用必须 100% 0 发包拦截',
          );

          // 切换为 ACTOR 协作者角色测试本地三重门禁（① 禁 .csv/.pdf、② 禁 0 字节、③ 禁 > 10MB）
          harness.activeScopeCubit.switchActiveBookScope(
            groupId: 10,
            groupRole: GroupRole.actor,
            bookId: 201,
            baseCurrency: 'CNY',
          );
          await _pumpSettledFrames(tester);

          final List<PickedAttachmentDescriptor> invalidFiles =
              <PickedAttachmentDescriptor>[
            PickedAttachmentDescriptor(
              fileName: '非法CSV表格.csv',
              sizeBytes: 32,
              bytes: Uint8List.fromList(utf8.encode('a,b,c\n1,2,3')),
              mimeType: 'text/csv',
            ),
            PickedAttachmentDescriptor(
              fileName: '扫描件.pdf',
              sizeBytes: 32,
              bytes: Uint8List.fromList(utf8.encode('%PDF-1.7')),
              mimeType: 'application/pdf',
            ),
            PickedAttachmentDescriptor(
              fileName: '空工作簿.xlsx',
              sizeBytes: 0,
              bytes: Uint8List(0),
              mimeType:
                  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
            ),
            PickedAttachmentDescriptor(
              fileName: '超限大表.xls',
              sizeBytes: 10 * 1024 * 1024 + 1,
              bytes: Uint8List(10 * 1024 * 1024 + 1),
              mimeType: 'application/vnd.ms-excel',
            ),
          ];

          harness.recordedCalls.clear();
          for (final PickedAttachmentDescriptor badFile in invalidFiles) {
            final bool accepted = harness.billImportExportCubit
                .selectImportExcelFileDescriptor(badFile);
            expect(accepted, isFalse, reason: '${badFile.fileName} 必须被本地门禁拒绝');
            await _runRealVoid(
              tester,
              () => harness.billImportExportCubit.submitImportExcel(
                fileOverride: badFile,
              ),
            );
          }
          expect(
            harness.recordedCalls,
            isEmpty,
            reason: '所有违反本地三重门禁的文件必须 100% 0 网络发包',
          );

          // 2) 分支 A1（application/json code == 0）：验证单数分片名 `name="file"` 与成功回执 + 水位通知
          harness.importReplyMode = _ServerImportReplyMode.jsonSuccess3Bills;
          harness.filePickerPort.nextImportExcel = validXlsx;
          final int beforeMutationCount =
              harness.coordinationCubit.state.bookMutationCounter;

          await _tapAndWaitSocket(
            tester,
            find.byKey(const ValueKey<String>('view_5_2_pick_import_excel_btn')),
          );
          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('view_5_2_submit_import_excel_btn'),
            ),
          );

          final Iterable<_RecordedHttpCall> importCalls =
              harness.recordedCalls.where(
            (_RecordedHttpCall c) =>
                c.method == 'POST' && c.path == '/fortune/bill/201/import',
          );
          expect(importCalls, hasLength(1));
          final String multipartAscii =
              latin1.decode(importCalls.single.rawBody);
          expect(
            multipartAscii.contains('name="file"'),
            isTrue,
            reason: 'Multipart 分片名必须严格为单数 "file"',
          );
          expect(
            multipartAscii.contains('name="files"'),
            isFalse,
            reason: '严禁误用复数 "files" 导致服务端 @RequestPart("file") 400 拒绝',
          );
          expect(
            find.byKey(
              const ValueKey<String>('view_5_2_import_json_success_card'),
            ),
            findsOneWidget,
          );
          expect(
            find.byKey(
              const ValueKey<String>('view_5_2_open_imported_bills_modal_btn'),
            ),
            findsOneWidget,
          );
          expect(
            harness.coordinationCubit.state.bookMutationCounter,
            equals(beforeMutationCount + 1),
          );

          // 3) 分支 A2（application/json code != 0）：业务码错误卡片原位展示
          harness.importReplyMode = _ServerImportReplyMode.jsonBusinessError103;
          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('view_5_2_submit_import_excel_btn'),
            ),
          );
          expect(
            find.byKey(const ValueKey<String>('view_5_2_import_biz_error_card')),
            findsOneWidget,
          );

          // 4) 分支 B（application/octet-stream + ZIP/XLSX 魔数 + 非 UTF-8 字节）：零 JSON 解析崩溃 + 逐字节导出《账单导入错误.xlsx》
          harness.importReplyMode =
              _ServerImportReplyMode.binaryErrorWorkbookXlsx;
          harness.exportPort.exportedRequests.clear();

          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('view_5_2_submit_import_excel_btn'),
            ),
          );
          expect(tester.takeException(), isNull);
          expect(
            find.byKey(
              const ValueKey<String>('view_5_2_import_error_workbook_card'),
            ),
            findsOneWidget,
          );

          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('view_5_2_download_error_xlsx_btn'),
            ),
          );
          expect(harness.exportPort.exportedRequests, hasLength(1));
          final DocumentExportRequest errDoc =
              harness.exportPort.exportedRequests.single;
          expect(errDoc.suggestedFileName, equals('账单导入错误.xlsx'));
          expect(errDoc.format, equals(ExportDocumentFormat.excelXlsx));
          expect(errDoc.bytes, equals(harness.errorWorkbookBinaryBytes));
        },
      );

      testWidgets(
        '2.3 #13 imported_bills_modal > 500 (620 个 billId) 自动按 500 + 120 拆分为 2 次请求且 AmountMaskCubit(hideAmounts=true) 0 金额泄漏',
        (WidgetTester tester) async {
          final _M3P4TlsHarness harness = await _runRealAsync<_M3P4TlsHarness>(
            tester,
            () => _M3P4TlsHarness.start(
              initialHideAmounts: true,
            ),
          );
          addTearDown(() => tester.runAsync(harness.dispose));

          final SemanticsHandle semanticsHandle = tester.ensureSemantics();

          final EditorControllerRegistry editorRegistry =
              EditorControllerRegistry();
          addTearDown(editorRegistry.dispose);
          final MaskedToastController toastController = MaskedToastController();
          addTearDown(toastController.dispose);

          await tester.pumpWidget(
            FortuneApp(
              activeScopeCubit: harness.activeScopeCubit,
              amountMaskCubit: harness.amountMaskCubit,
              modalHostCubit: harness.modalHostCubit,
              billStreamCoordinationCubit: harness.coordinationCubit,
              billsStreamCubit: harness.billsStreamCubit,
              billImportExportCubit: harness.billImportExportCubit,
              editorRegistry: editorRegistry,
              toastController: toastController,
              initialNavIndex: 1,
            ),
          );
          await _pumpSettledFrames(tester);

          // 从极简顶栏右上角头像打开「设置与账本管理」面板进入导入导出中心
          await tester.tap(
            find.byKey(const ValueKey<String>('hig_header_avatar_settings_btn')),
          );
          await _pumpSettledFrames(tester);
          await tester.ensureVisible(
            find.byKey(
              const ValueKey<String>('top_open_import_export_center_chip'),
            ),
          );
          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('top_open_import_export_center_chip'),
            ),
          );
          expect(
            find.byKey(
              const ValueKey<String>(
                'view_5_2_bill_import_export_center_scroll',
              ),
            ),
            findsOneWidget,
          );

          // 上传并触发 620 笔导入成功回执
          harness.importReplyMode = _ServerImportReplyMode.jsonSuccess620Bills;
          harness.filePickerPort.nextImportExcel = PickedAttachmentDescriptor(
            fileName: 'batch_620.xls',
            sizeBytes: 64,
            bytes: Uint8List.fromList(<int>[0xD0, 0xCF, 0x11, 0xE0, 1, 2, 3]),
            mimeType: 'application/vnd.ms-excel',
          );

          await _tapAndWaitSocket(
            tester,
            find.byKey(const ValueKey<String>('view_5_2_pick_import_excel_btn')),
          );
          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('view_5_2_submit_import_excel_btn'),
            ),
          );

          harness.recordedCalls.clear();

          // 点击「查看本次入账明细」唤起 #13 imported_bills_modal
          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('view_5_2_open_imported_bills_modal_btn'),
            ),
            wait: const Duration(milliseconds: 360),
          );

          final List<_RecordedHttpCall> batchIdCalls = harness.recordedCalls
              .where(
                (_RecordedHttpCall c) =>
                    c.path == '/fortune/bill/getPage' &&
                    c.query.containsKey('billIds'),
              )
              .toList(growable: false);

          // 严格断言拆分为 2 次请求：第 1 块 500 个 ID，第 2 块 120 个 ID，pageSize 均为 500，0 次 >500 越界请求
          expect(batchIdCalls, hasLength(2));
          final List<String> chunk1Ids =
              batchIdCalls[0].query['billIds']!.split(',');
          final List<String> chunk2Ids =
              batchIdCalls[1].query['billIds']!.split(',');
          expect(chunk1Ids, hasLength(500));
          expect(chunk2Ids, hasLength(120));
          expect(batchIdCalls[0].query['pageSize'], equals('500'));
          expect(batchIdCalls[1].query['pageSize'], equals('500'));

          expect(
            find.byKey(
              const ValueKey<String>('imported_bills_state_exact_full_match'),
            ),
            findsOneWidget,
          );
          expect(find.textContaining('620 / 620'), findsOneWidget);

          // 在 AmountMaskCubit(initialHideAmounts: true) 下，所有原币金额与折算金额 0 处泄漏真实数字！
          _assertZeroSensitiveSubstringLeakage(
            tester,
            const <String>['358.75', '2,596.40', '2596.40'],
          );
          semanticsHandle.dispose();
        },
      );
    },
  );

  group(
    'G-M3-05 (Suite 3) 360×780 @ 3.0x AX5 极限字阶零溢出与 >=44×44pt 触控热区门禁',
    () {
      testWidgets(
        '3.1 主流水顶栏「导出对账 CSV」与 View 5.2 全部状态卡片在 360×780pt @ 3.0x 字阶下 0px 布局溢出',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(360.0 * 3.0, 780.0 * 3.0);
          tester.view.devicePixelRatio = 3.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final _M3P4TlsHarness harness = await _runRealAsync<_M3P4TlsHarness>(
            tester,
            () => _M3P4TlsHarness.start(initialRole: GroupRole.visitor),
          );
          addTearDown(() => tester.runAsync(harness.dispose));

          const HigTypographyScale ax5Scale = HigTypographyScale.ax3x;

          // 1) 主流水页顶栏在 360x780 @ 3.0x 下零溢出
          await tester.pumpWidget(
            _wrapWithFortuneTheme(
              harness: harness,
              scaleOverride: ax5Scale,
              child: BillsStreamScreen(
                cubit: harness.billsStreamCubit,
                onOpenImportExportCenter: () {},
              ),
            ),
          );
          await _pumpSettledFrames(tester);
          expect(tester.takeException(), isNull);
          await tester.tap(
            find.byKey(const ValueKey<String>('bills_top_more_menu_btn')),
          );
          await _pumpSettledFrames(tester);
          expect(tester.takeException(), isNull);
          final Size csvBtnSize = tester.getSize(
            find.byKey(
              const ValueKey<String>('bills_export_dual_currency_csv_btn'),
            ),
          );
          expect(csvBtnSize.width, greaterThanOrEqualTo(44.0));
          expect(csvBtnSize.height, greaterThanOrEqualTo(44.0));
          Navigator.of(
            tester.element(
              find.byKey(
                const ValueKey<String>('bills_export_dual_currency_csv_btn'),
              ),
            ),
          ).pop();
          await _pumpSettledFrames(tester);

          // 2) View 5.2 导入导出中心（含 VISITOR 锁止卡 + 6,500 行预检拦截卡）在 360x780 @ 3.0x 下零溢出
          harness.simulatedTotalCount = 6500;
          await tester.pumpWidget(
            _wrapWithFortuneTheme(
              harness: harness,
              scaleOverride: ax5Scale,
              child: BillImportExportCenterView(
                cubit: harness.billImportExportCubit,
                onBackToBillsStream: () {},
              ),
            ),
          );
          await _pumpSettledFrames(tester);
          expect(tester.takeException(), isNull);

          await _tapAndWaitSocket(
            tester,
            find.byKey(
              const ValueKey<String>('view_5_2_export_reimportable_excel_btn'),
            ),
          );
          expect(tester.takeException(), isNull);
        },
      );
    },
  );
}

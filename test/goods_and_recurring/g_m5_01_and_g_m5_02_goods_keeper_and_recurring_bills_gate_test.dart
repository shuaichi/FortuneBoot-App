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
import 'package:fortuneboot/features/goods_keeper/goods_keeper.dart';
import 'package:fortuneboot/features/recurring_bills/recurring_bills.dart';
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

/// 1×1 合法 PNG 像素样本（用于 Base64 附件往返与 `#12 goods_lightbox` 渲染核验）。
final Uint8List _kSamplePngBytesA = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

final Uint8List _kSamplePngBytesB = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

final Uint8List _kSampleNewPickedPngBytes = Uint8List.fromList(<int>[
  ..._kSamplePngBytesA,
  0x4D,
  0x35,
  0x50,
  0x31,
]);

SecurityContext _buildTlsServerContext() {
  return SecurityContext()
    ..useCertificateChainBytes(utf8.encode(_kTestCertPem))
    ..usePrivateKeyBytes(utf8.encode(_kTestCertKeyPem));
}

String _buildTestJwt({
  required int userId,
  int expEpochSeconds = 1950000000,
  String tag = 'm5p1',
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

class _CapturedMultipartFile {
  const _CapturedMultipartFile({
    required this.fieldName,
    required this.fileName,
    required this.contentType,
    required this.bytes,
  });

  final String fieldName;
  final String fileName;
  final String contentType;
  final Uint8List bytes;
}

class _ParsedMultipartPayload {
  const _ParsedMultipartPayload({
    required this.dataPartContentType,
    required this.dataJson,
    required this.files,
  });

  final String? dataPartContentType;
  final Map<String, Object?>? dataJson;
  final List<_CapturedMultipartFile> files;
}

/// 二进制无损 Multipart 解析器：精确提取 `@RequestPart("data")` 的 `Content-Type` + JSON，以及全部 `@RequestPart("files")` 原始字节。
_ParsedMultipartPayload _parseBinaryMultipart(
  Uint8List rawBytes,
  String contentTypeHeader,
) {
  final RegExp boundaryRe = RegExp(
    'boundary=(?:"([^"]+)"|([^;\\s]+))',
    caseSensitive: false,
  );
  final RegExpMatch? m = boundaryRe.firstMatch(contentTypeHeader);
  if (m == null) {
    return const _ParsedMultipartPayload(
      dataPartContentType: null,
      dataJson: null,
      files: <_CapturedMultipartFile>[],
    );
  }
  final String boundary = (m.group(1) ?? m.group(2) ?? '').trim();
  final List<int> delim = utf8.encode('--$boundary');

  int indexOfSublist(Uint8List data, List<int> pattern, int start) {
    final int maxPos = data.length - pattern.length;
    for (int i = start; i <= maxPos; i++) {
      bool ok = true;
      for (int j = 0; j < pattern.length; j++) {
        if (data[i + j] != pattern[j]) {
          ok = false;
          break;
        }
      }
      if (ok) {
        return i;
      }
    }
    return -1;
  }

  String? dataPartCt;
  Map<String, Object?>? dataJson;
  final List<_CapturedMultipartFile> files = <_CapturedMultipartFile>[];

  int pos = indexOfSublist(rawBytes, delim, 0);
  while (pos >= 0) {
    final int afterBoundary = pos + delim.length;
    if (afterBoundary + 2 <= rawBytes.length &&
        rawBytes[afterBoundary] == 45 &&
        rawBytes[afterBoundary + 1] == 45) {
      break; // `--boundary--` 结束标记
    }
    int partStart = afterBoundary;
    if (partStart + 2 <= rawBytes.length &&
        rawBytes[partStart] == 13 &&
        rawBytes[partStart + 1] == 10) {
      partStart += 2;
    }
    final int nextBoundary = indexOfSublist(rawBytes, delim, partStart);
    if (nextBoundary < 0) {
      break;
    }
    // 末尾紧邻下一 `--boundary` 前有 `\r\n`
    int partEnd = nextBoundary;
    if (partEnd >= 2 &&
        rawBytes[partEnd - 2] == 13 &&
        rawBytes[partEnd - 1] == 10) {
      partEnd -= 2;
    }

    final int headerSplit = indexOfSublist(
      rawBytes,
      const <int>[13, 10, 13, 10],
      partStart,
    );
    if (headerSplit >= 0 && headerSplit < partEnd) {
      final String headerBlock = utf8.decode(
        rawBytes.sublist(partStart, headerSplit),
        allowMalformed: true,
      );
      final Uint8List bodyBytes = Uint8List.fromList(
        rawBytes.sublist(headerSplit + 4, partEnd),
      );

      String partName = '';
      String? fileName;
      String partCt = '';
      for (final String line in headerBlock.split('\r\n')) {
        final String lower = line.toLowerCase();
        if (lower.startsWith('content-disposition:')) {
          final RegExpMatch? nm = RegExp('name="([^"]+)"').firstMatch(line);
          if (nm != null) {
            partName = nm.group(1) ?? '';
          }
          final RegExpMatch? fn = RegExp('filename="([^"]*)"').firstMatch(line);
          if (fn != null) {
            fileName = fn.group(1);
          }
        } else if (lower.startsWith('content-type:')) {
          partCt = line.substring('content-type:'.length).trim();
        }
      }

      if (partName == 'data') {
        dataPartCt = partCt;
        final Object? decoded = jsonDecode(utf8.decode(bodyBytes));
        if (decoded is Map) {
          dataJson = decoded.map(
            (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
          );
        }
      } else if (fileName != null) {
        files.add(
          _CapturedMultipartFile(
            fieldName: partName,
            fileName: fileName,
            contentType: partCt,
            bytes: bodyBytes,
          ),
        );
      }
    }
    pos = nextBoundary;
  }

  return _ParsedMultipartPayload(
    dataPartContentType: dataPartCt,
    dataJson: dataJson,
    files: files,
  );
}

class _RecordedM5WireCall {
  const _RecordedM5WireCall({
    required this.method,
    required this.path,
    required this.queryParameters,
    required this.headers,
    required this.rawBodyBytes,
    this.jsonBody,
    this.multipart,
  });

  final String method;
  final String path;
  final Map<String, String> queryParameters;
  final Map<String, String> headers;
  final Uint8List rawBodyBytes;
  final Map<String, Object?>? jsonBody;
  final _ParsedMultipartPayload? multipart;

  bool get isWriteMutation =>
      method == 'POST' ||
      method == 'PUT' ||
      method == 'PATCH' ||
      method == 'DELETE';
}

class _StubFilePickerPort implements FilePickerPort {
  List<PickedAttachmentDescriptor> queuedFiles = <PickedAttachmentDescriptor>[];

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
    return queuedFiles;
  }

  @override
  Future<PickedAttachmentDescriptor?> pickImportExcelFile() async => null;
}

class _StubDocumentExportPort implements DocumentExportPort {
  final List<DocumentExportRequest> exported = <DocumentExportRequest>[];

  @override
  Future<DocumentExportResult> exportOrShareDocument(
    DocumentExportRequest request,
  ) async {
    exported.add(request);
    return DocumentExportResult(
      outcome: DocumentExportOutcome.exported,
      targetUriOrPath: '/tmp/${request.suggestedFileName}',
    );
  }
}

class _StubImageSavePort implements ImageSavePort {
  final List<String> savedNames = <String>[];

  @override
  Future<ImageSaveResult> savePngToGallery({
    required Uint8List pngBytes,
    required String suggestedFileName,
  }) async {
    savedNames.add(suggestedFileName);
    return const ImageSaveResult(outcome: ImageSaveOutcome.saved);
  }
}

/// 真实本地钉扎 TLS 1.3 (`HttpServer.bindSecure`) 双模块联合靶场（完整承载 `FortuneGoodsKeeperRest` 8 端点 + `FortuneRecurringBillRest` 9 端点）。
class _M5P1TlsHarness {
  _M5P1TlsHarness._({
    required this.server,
    required this.apiClient,
    required this.activeScopeCubit,
    required this.amountMaskCubit,
    required this.modalHostCubit,
    required this.coordinationCubit,
    required this.toastController,
    required this.filePickerPort,
    required this.exportPort,
    required this.imageSavePort,
    required this.dictionariesApiService,
    required this.accountsApiService,
    required this.goodsKeeperApiService,
    required this.goodsKeeperCubit,
    required this.recurringBillsApiService,
    required this.recurringBillsCubit,
  });

  final HttpServer server;
  final FortuneApiClient apiClient;
  final ActiveScopeCubit activeScopeCubit;
  final AmountMaskCubit amountMaskCubit;
  final BusinessModalHostCubit modalHostCubit;
  final BillStreamCoordinationCubit coordinationCubit;
  final MaskedToastController toastController;
  final _StubFilePickerPort filePickerPort;
  final _StubDocumentExportPort exportPort;
  final _StubImageSavePort imageSavePort;
  final DictionariesApiService dictionariesApiService;
  final AccountsApiService accountsApiService;
  final GoodsKeeperApiService goodsKeeperApiService;
  final GoodsKeeperCubit goodsKeeperCubit;
  final RecurringBillsApiService recurringBillsApiService;
  final RecurringBillsCubit recurringBillsCubit;

  final List<_RecordedM5WireCall> recordedCalls = <_RecordedM5WireCall>[];

  /// 模拟旧 `db214a9` 服务端缺失 `/incrementUsage` 端点（返回 HTTP 404 或业务码 104）。
  bool simulateLegacy404OnIncrement = false;

  /// 为验证服务端并发延迟交错竞争可注入微延迟。
  Duration incrementServerDelay = const Duration(milliseconds: 12);

  /// 覆盖周期规则列表返回的 `total`（用于模拟单账本已满 `100` 条配额边界）。
  int? overrideRecurringRuleTotal;

  int _nextKeeperId = 590;
  int _nextRuleId = 120;

  Map<String, Object?> goodsStatsPayload = <String, Object?>{
    'allPrice': '48231.90',
    'allDailyPrice': '163.45',
    'activePrice': '39120.50',
    'activeDailyPrice': '128.88',
  };

  final Map<int, Map<String, Object?>> keepersById =
      <int, Map<String, Object?>>{};
  final Map<int, List<Map<String, Object?>>> keeperFilesById =
      <int, List<Map<String, Object?>>>{};

  final Map<int, Map<String, Object?>> rulesById =
      <int, Map<String, Object?>>{};
  final Map<int, List<Map<String, Object?>>> logsByRuleId =
      <int, List<Map<String, Object?>>>{};

  List<_RecordedM5WireCall> get writeCalls => recordedCalls
      .where((_RecordedM5WireCall c) => c.isWriteMutation)
      .toList(growable: false);

  static Future<_M5P1TlsHarness> start({
    GroupRole initialRole = GroupRole.owner,
    ServerNodeBaselineInfo nodeBaseline =
        const ServerNodeBaselineInfo.modernFreeze(),
    String serverTimezone = 'Asia/Shanghai',
    DateTime? fixedUtcNow,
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
      serverTimezone: serverTimezone,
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
        username: 'auditor_m5p1',
        groupId: 10,
        groupRole: initialRole,
        bookId: 201,
        serverTimezone: serverTimezone,
      );
    final AmountMaskCubit amountMaskCubit = AmountMaskCubit();
    final BusinessModalHostCubit modalHostCubit = BusinessModalHostCubit();
    final BillStreamCoordinationCubit coordinationCubit =
        BillStreamCoordinationCubit();
    final MaskedToastController toastController = MaskedToastController();
    final _StubFilePickerPort filePickerPort = _StubFilePickerPort();
    final _StubDocumentExportPort exportPort = _StubDocumentExportPort();
    final _StubImageSavePort imageSavePort = _StubImageSavePort();

    final FortuneApiClient apiClient = FortuneApiClient(
      origin: origin,
      tlsClientFactory: tlsFactory,
      activeSessionVault: sessionVault,
      outboxStore: outboxStore,
      clockTracker: clockTracker,
      scopeReader: activeScopeCubit,
    );

    final DictionariesApiService dictionariesApiService =
        DictionariesApiService(apiClientProvider: () => apiClient);
    final AccountsApiService accountsApiService =
        AccountsApiService(apiClientProvider: () => apiClient);
    final GoodsKeeperApiService goodsKeeperApiService =
        GoodsKeeperApiService(apiClientProvider: () => apiClient);
    final RecurringBillsApiService recurringBillsApiService =
        RecurringBillsApiService(apiClientProvider: () => apiClient);

    final DateTime anchorUtc =
        fixedUtcNow ?? DateTime.utc(2026, 6, 20, 4);

    final GoodsKeeperCubit goodsKeeperCubit = GoodsKeeperCubit(
      apiService: goodsKeeperApiService,
      activeScopeCubit: activeScopeCubit,
      dictionariesLookupPort: dictionariesApiService,
      filePickerPort: filePickerPort,
      documentExportPort: exportPort,
      imageSavePort: imageSavePort,
      modalHostCubit: modalHostCubit,
      toastController: toastController,
      nodeBaselineProvider: () => nodeBaseline,
      utcNowProvider: () => anchorUtc,
    );

    final RecurringBillsCubit recurringBillsCubit = RecurringBillsCubit(
      apiService: recurringBillsApiService,
      activeScopeCubit: activeScopeCubit,
      dictionariesLookupPort: dictionariesApiService,
      accountsLookupPort: accountsApiService,
      coordinationCubit: coordinationCubit,
      toastController: toastController,
      utcNowProvider: () => anchorUtc,
    );

    final _M5P1TlsHarness harness = _M5P1TlsHarness._(
      server: server,
      apiClient: apiClient,
      activeScopeCubit: activeScopeCubit,
      amountMaskCubit: amountMaskCubit,
      modalHostCubit: modalHostCubit,
      coordinationCubit: coordinationCubit,
      toastController: toastController,
      filePickerPort: filePickerPort,
      exportPort: exportPort,
      imageSavePort: imageSavePort,
      dictionariesApiService: dictionariesApiService,
      accountsApiService: accountsApiService,
      goodsKeeperApiService: goodsKeeperApiService,
      goodsKeeperCubit: goodsKeeperCubit,
      recurringBillsApiService: recurringBillsApiService,
      recurringBillsCubit: recurringBillsCubit,
    ).._seedBaselineRecords();

    server.listen(harness._handleHttpRequest);
    return harness;
  }

  void _seedBaselineRecords() {
    // ── 归物种子 ──
    // #501：在役 (status=1) + 按次计费 (useByTimes=true)，初始 usageNum = 10，price = 1500.00
    keepersById[501] = <String, Object?>{
      'goodsKeeperId': 501,
      'bookId': 201,
      'goodsName': '索尼全画幅微单机身',
      'categoryId': 11,
      'categoryName': '数码装备',
      'tagId': 41,
      'tagName': '主力生产力',
      'price': '1500.00',
      'purchaseDate': '2026-01-10',
      'warrantyDate': '2028-01-10',
      'useByTimes': true,
      'usageNum': 10,
      'status': 1,
      'retiredDate': null,
      'soldPrice': null,
      'remark': '每次外拍计一次折旧',
      'holdingDays': 162,
      'dailyAverageCost': '150.00',
      'hasFile': false,
    };

    // #502：已出售 (status=3) + 携带 2 张 Base64 附件（用于测试附件二次确认移除、未保存前一键撤销、保留旧图合并新图 PUT /modify 及 #12 灯箱）
    keepersById[502] = <String, Object?>{
      'goodsKeeperId': 502,
      'bookId': 201,
      'goodsName': '人体工学升降椅',
      'categoryId': 12,
      'categoryName': '家居办公',
      'tagId': 42,
      'tagName': '书房改造',
      'price': '6789.45',
      'purchaseDate': '2026-02-01',
      'warrantyDate': '2026-05-01',
      'useByTimes': false,
      'usageNum': 0,
      'status': 3,
      'retiredDate': '2026-06-01',
      'soldPrice': '2345.67',
      'remark': '搬家二手转让回血',
      'holdingDays': 121,
      'dailyAverageCost': '36.73',
      'hasFile': true,
    };
    keeperFilesById[502] = <Map<String, Object?>>[
      <String, Object?>{
        'fileId': 901,
        'originalName': 'chair_invoice_1.png',
        'contentType': 'image/png',
        'size': _kSamplePngBytesA.length,
        'fileData': base64Encode(_kSamplePngBytesA),
      },
      <String, Object?>{
        'fileId': 902,
        'originalName': 'chair_photo_2.png',
        'contentType': 'image/png',
        'size': _kSamplePngBytesB.length,
        'fileData': base64Encode(_kSamplePngBytesB),
      },
    ];

    // #503：已退役 (status=2)
    keepersById[503] = <String, Object?>{
      'goodsKeeperId': 503,
      'bookId': 201,
      'goodsName': '初代机械键盘',
      'categoryId': 11,
      'categoryName': '数码装备',
      'tagId': null,
      'tagName': '',
      'price': '699.00',
      'purchaseDate': '2024-03-01',
      'warrantyDate': '2025-03-01',
      'useByTimes': false,
      'usageNum': 0,
      'status': 2,
      'retiredDate': '2026-03-01',
      'soldPrice': null,
      'remark': '轴体老化退役收藏',
      'holdingDays': 731,
      'dailyAverageCost': '0.96',
      'hasFile': false,
    };

    // ── 周期记账规则种子（读接口 billRequest 严格按后端 FortuneRecurringBillRuleVo.java:36 序列化为 JSON 字符串！） ──
    rulesById[88] = <String, Object?>{
      'ruleId': 88,
      'bookId': 201,
      'ruleName': '每月1日首套房贷自动扣款',
      'cronExpression': '0 30 8 1 * ?',
      'enable': true,
      'billRequest': jsonEncode(<String, Object?>{
        'bookId': 201,
        'title': '首套房商业按揭月供',
        'billType': 1,
        'accountId': 101,
        'toAccountId': null,
        'amount': '8456.78',
        'payeeId': 301,
        'categoryAmountPair': <Map<String, Object?>>[
          <String, Object?>{
            'categoryId': 11,
            'amount': '8456.78',
          },
        ],
        'tagIdList': <int>[41],
        'memberIdList': <int>[801],
        'confirm': true,
        'include': true,
        'remark': '银行代扣',
      }),
      'startDate': '2026-01-10',
      'endDate': '2027-12-31',
      'maxExecutions': 24,
      'executedCount': 6,
      'nextExecutionTime': '2026-07-01 08:30:00',
      'lastExecutedTime': '2026-06-01 08:30:00',
      'recoveryStrategy': 2,
      'maxRecoveryCount': 5,
      'remark': '房贷按揭生命周期备注',
    };

    // #91：复杂自定义步长 Cron (`0 0 */6 * * ?`) -> 必须触发只读保护且 Widget 树移除「保存重复规则」按钮！
    rulesById[91] = <String, Object?>{
      'ruleId': 91,
      'bookId': 201,
      'ruleName': '每6小时跨网关自动归集探针',
      'cronExpression': '0 0 */6 * * ?',
      'enable': true,
      'billRequest': jsonEncode(<String, Object?>{
        'bookId': 201,
        'title': '自动资金池归集',
        'billType': 3,
        'accountId': 101,
        'toAccountId': 102,
        'amount': '1920.55',
        'categoryAmountPair': const <Object?>[],
        'tagIdList': const <int>[],
        'memberIdList': const <int>[],
        'confirm': true,
        'include': true,
        'remark': '外部高级Cron创建',
      }),
      'startDate': '2026-01-01',
      'endDate': null,
      'maxExecutions': null,
      'executedCount': 18,
      'nextExecutionTime': '2026-06-20 18:00:00',
      'lastExecutedTime': '2026-06-20 12:00:00',
      'recoveryStrategy': 3,
      'maxRecoveryCount': null,
      'remark': '高级6小时步长规则',
    };

    // #92：复杂自定义第3个周六 Cron (`0 15 10 ? * 6#3`) -> 同样必须只读且无保存按钮！
    rulesById[92] = <String, Object?>{
      'ruleId': 92,
      'bookId': 201,
      'ruleName': '每月第三个周五社团会费',
      'cronExpression': '0 15 10 ? * 6#3',
      'enable': false,
      'billRequest': jsonEncode(<String, Object?>{
        'bookId': 201,
        'title': '社团月度活动基金',
        'billType': 1,
        'accountId': 101,
        'amount': '260.00',
        'categoryAmountPair': <Map<String, Object?>>[
          <String, Object?>{'categoryId': 12, 'amount': '260.00'},
        ],
        'tagIdList': const <int>[],
        'memberIdList': const <int>[],
        'confirm': true,
        'include': true,
        'remark': '',
      }),
      'startDate': '2026-02-01',
      'endDate': null,
      'maxExecutions': null,
      'executedCount': 4,
      'nextExecutionTime': '2026-07-17 10:15:00',
      'lastExecutedTime': '2026-06-19 10:15:00',
      'recoveryStrategy': 1,
      'maxRecoveryCount': null,
      'remark': '',
    };

    // 非分页执行日志种子（精确覆盖 1=执行中 RUNNING / 2=执行成功 SUCCESS / 3=执行失败 FAILURE 三种状态）
    logsByRuleId[88] = <Map<String, Object?>>[
      <String, Object?>{
        'logId': 701,
        'ruleId': 88,
        'executionTime': '2026-06-20 08:30:00',
        'status': 1,
        'billId': null,
        'errorMsg': null,
        'executionDuration': 15,
      },
      <String, Object?>{
        'logId': 702,
        'ruleId': 88,
        'executionTime': '2026-06-01 08:30:01',
        'status': 2,
        'billId': 98765,
        'errorMsg': null,
        'executionDuration': 42,
      },
      <String, Object?>{
        'logId': 703,
        'ruleId': 88,
        'executionTime': '2026-05-01 08:30:02',
        'status': 3,
        'billId': null,
        'errorMsg': '扣款账户已移入回收站或被停用',
        'executionDuration': 9,
      },
    ];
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
    _ParsedMultipartPayload? multipart;
    if (contentType.toLowerCase().contains('multipart/form-data')) {
      multipart = _parseBinaryMultipart(rawBytes, contentType);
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
      _RecordedM5WireCall(
        method: req.method.toUpperCase(),
        path: req.uri.path,
        queryParameters: req.uri.queryParameters,
        headers: flatHeaders,
        rawBodyBytes: rawBytes,
        jsonBody: parsedJson,
        multipart: multipart,
      ),
    );

    final String path = req.uri.path;
    final String method = req.method.toUpperCase();

    void sendOk(Object? data) {
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..headers.set('date', 'Sat, 20 Jun 2026 04:00:00 GMT')
        ..write(
          jsonEncode(<String, Object?>{
            'code': 0,
            'msg': 'ok',
            'data': data,
          }),
        )
        ..close();
    }

    void sendErr(int bizCode, String msg, {int httpStatus = 200}) {
      req.response
        ..statusCode = httpStatus
        ..headers.contentType = ContentType.json
        ..headers.set('date', 'Sat, 20 Jun 2026 04:00:00 GMT')
        ..write(
          jsonEncode(<String, Object?>{
            'code': bizCode,
            'msg': msg,
            'data': null,
          }),
        )
        ..close();
    }

    // ── 共享只读字典与分组启用账户桩 ──
    if (method == 'GET' && path == '/fortune/category/getList') {
      final int? typeFilter =
          int.tryParse(req.uri.queryParameters['categoryType'] ?? '');
      final List<Map<String, Object?>> allCats = <Map<String, Object?>>[
        <String, Object?>{
          'categoryId': 11,
          'categoryName': '数码装备',
          'categoryType': 1,
          'parentId': -1,
          'enable': true,
        },
        <String, Object?>{
          'categoryId': 12,
          'categoryName': '家居办公',
          'categoryType': 1,
          'parentId': -1,
          'enable': true,
        },
        <String, Object?>{
          'categoryId': 21,
          'categoryName': '薪资奖金',
          'categoryType': 2,
          'parentId': -1,
          'enable': true,
        },
      ];
      final List<Map<String, Object?>> matched = typeFilter == null
          ? allCats
          : allCats
              .where((Map<String, Object?> c) => c['categoryType'] == typeFilter)
              .toList(growable: false);
      sendOk(matched);
      return;
    }

    if (method == 'GET' && path == '/fortune/tag/getList') {
      sendOk(<Map<String, Object?>>[
        <String, Object?>{
          'tagId': 41,
          'tagName': '主力生产力',
          'parentId': -1,
          'enable': true,
          'canExpense': true,
          'canIncome': true,
          'canTransfer': true,
        },
        <String, Object?>{
          'tagId': 42,
          'tagName': '书房改造',
          'parentId': -1,
          'enable': true,
          'canExpense': true,
          'canIncome': true,
          'canTransfer': true,
        },
      ]);
      return;
    }

    if (method == 'GET' && path == '/fortune/payee/201/getEnableList') {
      sendOk(<Map<String, Object?>>[
        <String, Object?>{
          'payeeId': 301,
          'payeeName': '招商银行按揭中心',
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
          'memberName': '家庭主理人',
          'enable': true,
        },
      ]);
      return;
    }

    if (method == 'GET' && path == '/fortune/account/10/getEnableAccountList') {
      sendOk(<Map<String, Object?>>[
        <String, Object?>{
          'accountId': 101,
          'accountName': '招商工资储蓄卡',
          'accountType': 1,
          'currencyCode': 'CNY',
          'balance': '56000.00',
          'enable': true,
          'canExpense': true,
          'canIncome': true,
          'canTransferOut': true,
          'canTransferIn': true,
        },
        <String, Object?>{
          'accountId': 102,
          'accountName': '工行房贷专户',
          'accountType': 1,
          'currencyCode': 'CNY',
          'balance': '18000.00',
          'enable': true,
          'canExpense': true,
          'canIncome': true,
          'canTransferOut': true,
          'canTransferIn': true,
        },
      ]);
      return;
    }

    // ══════════════════════════════════════════════════════════════════════
    // FortuneGoodsKeeperRest 全部 8 个端点真实契约响应
    // ══════════════════════════════════════════════════════════════════════

    // [GK-1] GET /fortune/goods/keeper/getPage
    if (method == 'GET' && path == '/fortune/goods/keeper/getPage') {
      final int pageNum =
          int.tryParse(req.uri.queryParameters['pageNum'] ?? '1') ?? 1;
      final int pageSize =
          int.tryParse(req.uri.queryParameters['pageSize'] ?? '20') ?? 20;
      final String kw =
          (req.uri.queryParameters['goodsName'] ?? '').trim().toLowerCase();

      final List<Map<String, Object?>> all = keepersById.values
          .where((Map<String, Object?> row) {
            if (kw.isEmpty) {
              return true;
            }
            return row['goodsName']
                .toString()
                .toLowerCase()
                .contains(kw);
          })
          .toList(growable: false);

      final int start = (pageNum - 1) * pageSize;
      final List<Map<String, Object?>> slice = start >= all.length
          ? const <Map<String, Object?>>[]
          : all.sublist(
              start,
              (start + pageSize) > all.length ? all.length : (start + pageSize),
            );
      sendOk(<String, Object?>{
        'rows': slice,
        'total': all.length,
      });
      return;
    }

    // [GK-2] GET /fortune/goods/keeper/{bookId}/getGoodsKeeperStatistics
    final RegExp gkStatsRe =
        RegExp(r'^/fortune/goods/keeper/(\d+)/getGoodsKeeperStatistics$');
    if (method == 'GET' && gkStatsRe.hasMatch(path)) {
      sendOk(goodsStatsPayload);
      return;
    }

    // [GK-3] POST /fortune/goods/keeper/add
    if (method == 'POST' && path == '/fortune/goods/keeper/add') {
      final Map<String, Object?>? data = multipart?.dataJson;
      if (data == null ||
          !(multipart?.dataPartContentType ?? '')
              .toLowerCase()
              .contains('application/json')) {
        sendErr(415, '缺少 application/json @RequestPart("data")', httpStatus: 415);
        return;
      }
      final int newId = ++_nextKeeperId;
      final List<_CapturedMultipartFile> uploaded =
          multipart?.files ?? const <_CapturedMultipartFile>[];
      keepersById[newId] = <String, Object?>{
        'goodsKeeperId': newId,
        'bookId': data['bookId'],
        'goodsName': data['goodsName'],
        'categoryId': data['categoryId'],
        'categoryName': data['categoryId'] == 12 ? '家居办公' : '数码装备',
        'tagId': data['tagId'],
        'tagName': data['tagId'] == 41 ? '主力生产力' : '',
        'price': data['price']?.toString() ?? '0.00',
        'purchaseDate': data['purchaseDate'],
        'warrantyDate': data['warrantyDate'],
        'useByTimes': data['useByTimes'] == true,
        'usageNum': data['usageNum'] ?? 0,
        'status': data['status'],
        'retiredDate': data['retiredDate'],
        'soldPrice': data['soldPrice'],
        'remark': data['remark'] ?? '',
        'holdingDays': 10,
        'dailyAverageCost': '10.00',
        'hasFile': uploaded.isNotEmpty,
      };
      if (uploaded.isNotEmpty) {
        int nextFid = newId * 10;
        keeperFilesById[newId] = uploaded
            .map(
              (_CapturedMultipartFile f) => <String, Object?>{
                'fileId': ++nextFid,
                'originalName': f.fileName,
                'contentType': f.contentType,
                'size': f.bytes.length,
                'fileData': base64Encode(f.bytes),
              },
            )
            .toList();
      }
      sendOk(true);
      return;
    }

    // [GK-4] PUT /fortune/goods/keeper/modify
    if (method == 'PUT' && path == '/fortune/goods/keeper/modify') {
      final Map<String, Object?>? data = multipart?.dataJson;
      if (data == null ||
          !(multipart?.dataPartContentType ?? '')
              .toLowerCase()
              .contains('application/json')) {
        sendErr(415, '缺少 application/json @RequestPart("data")', httpStatus: 415);
        return;
      }
      final Object? rawKeeperId = data['goodsKeeperId'];
      final int? keeperId = rawKeeperId is int
          ? rawKeeperId
          : int.tryParse('$rawKeeperId');
      if (keeperId == null || keeperId <= 0) {
        sendErr(103, 'goodsKeeperId 必填正整数');
        return;
      }
      final Map<String, Object?>? existing = keepersById[keeperId];
      if (existing == null) {
        sendErr(104, '归物不存在');
        return;
      }
      final List<_CapturedMultipartFile> uploaded =
          multipart?.files ?? const <_CapturedMultipartFile>[];
      existing
        ..['goodsName'] = data['goodsName']
        ..['categoryId'] = data['categoryId']
        ..['tagId'] = data['tagId']
        ..['price'] = data['price']?.toString() ?? '0.00'
        ..['purchaseDate'] = data['purchaseDate']
        ..['warrantyDate'] = data['warrantyDate']
        ..['useByTimes'] = data['useByTimes'] == true
        ..['usageNum'] = data['usageNum'] ?? 0
        ..['status'] = data['status']
        ..['retiredDate'] = data['retiredDate']
        ..['soldPrice'] = data['soldPrice']
        ..['remark'] = data['remark'] ?? ''
        ..['hasFile'] = uploaded.isNotEmpty;
      int nextFid = keeperId * 100;
      keeperFilesById[keeperId] = uploaded
          .map(
            (_CapturedMultipartFile f) => <String, Object?>{
              'fileId': ++nextFid,
              'originalName': f.fileName,
              'contentType': f.contentType,
              'size': f.bytes.length,
              'fileData': base64Encode(f.bytes),
            },
          )
          .toList();
      sendOk(true);
      return;
    }

    // [GK-5] GET /fortune/goods/keeper/{bookId}/{keeperId}/files
    final RegExp gkScopedFilesRe =
        RegExp(r'^/fortune/goods/keeper/(\d+)/(\d+)/files$');
    final RegExpMatch? gkScopedMatch = gkScopedFilesRe.firstMatch(path);
    if (method == 'GET' && gkScopedMatch != null) {
      final int keeperId = int.parse(gkScopedMatch.group(2)!);
      sendOk(keeperFilesById[keeperId] ?? const <Object?>[]);
      return;
    }

    // [GK-6] GET /fortune/goods/keeper/file/{keeperId}/getByGoodsKeeperId
    final RegExp gkLegacyFilesRe =
        RegExp(r'^/fortune/goods/keeper/file/(\d+)/getByGoodsKeeperId$');
    final RegExpMatch? gkLegacyMatch = gkLegacyFilesRe.firstMatch(path);
    if (method == 'GET' && gkLegacyMatch != null) {
      final int keeperId = int.parse(gkLegacyMatch.group(1)!);
      sendOk(keeperFilesById[keeperId] ?? const <Object?>[]);
      return;
    }

    // [GK-7] PATCH /fortune/goods/keeper/{bookId}/{goodsKeeperId}/incrementUsage
    final RegExp gkIncRe =
        RegExp(r'^/fortune/goods/keeper/(\d+)/(\d+)/incrementUsage$');
    final RegExpMatch? gkIncMatch = gkIncRe.firstMatch(path);
    if (method == 'PATCH' && gkIncMatch != null) {
      if (simulateLegacy404OnIncrement) {
        req.response
          ..statusCode = 404
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode(<String, Object?>{
              'status': 404,
              'error': 'Not Found',
              'path': path,
            }),
          )
          ..close();
        return;
      }
      if (incrementServerDelay > Duration.zero) {
        await Future<void>.delayed(incrementServerDelay);
      }
      final int keeperId = int.parse(gkIncMatch.group(2)!);
      final Map<String, Object?>? row = keepersById[keeperId];
      if (row == null) {
        sendErr(104, '归物不存在');
        return;
      }
      final int nextUsage = ((row['usageNum'] as int?) ?? 0) + 1;
      row['usageNum'] = nextUsage;
      final DecimalMoney price =
          DecimalMoney.tryParse(row['price']?.toString() ?? '0') ??
              DecimalMoney.zero;
      final DecimalMoney avgCost = nextUsage > 0
          ? DecimalMoney.parse(
              (price.value.toDouble() / nextUsage).toStringAsFixed(2),
            )
          : price;
      row['dailyAverageCost'] = avgCost.toWireFixed2();
      sendOk(<String, Object?>{
        'goodsKeeperId': keeperId,
        'usageNum': nextUsage,
        'dailyAverageCost': avgCost.toWireFixed2(),
      });
      return;
    }

    // [GK-8] DELETE /fortune/goods/keeper/{bookId}/{keeperId}/remove
    final RegExp gkDelRe =
        RegExp(r'^/fortune/goods/keeper/(\d+)/(\d+)/remove$');
    final RegExpMatch? gkDelMatch = gkDelRe.firstMatch(path);
    if (method == 'DELETE' && gkDelMatch != null) {
      final int keeperId = int.parse(gkDelMatch.group(2)!);
      keepersById.remove(keeperId);
      keeperFilesById.remove(keeperId);
      sendOk(true);
      return;
    }

    // ══════════════════════════════════════════════════════════════════════
    // FortuneRecurringBillRest 全部 9 个端点真实契约响应
    // ══════════════════════════════════════════════════════════════════════

    // [RB-1] GET /fortune/recurring/bill/getRulePage
    if (method == 'GET' && path == '/fortune/recurring/bill/getRulePage') {
      final String kw =
          (req.uri.queryParameters['ruleName'] ?? '').trim().toLowerCase();
      final String? enableParam = req.uri.queryParameters['enable'];
      final List<Map<String, Object?>> filtered = rulesById.values
          .where((Map<String, Object?> r) {
            if (kw.isNotEmpty &&
                !r['ruleName'].toString().toLowerCase().contains(kw)) {
              return false;
            }
            if (enableParam == 'true' && r['enable'] != true) {
              return false;
            }
            if (enableParam == 'false' && r['enable'] != false) {
              return false;
            }
            return true;
          })
          .toList(growable: false);
      sendOk(<String, Object?>{
        'rows': filtered,
        'total': overrideRecurringRuleTotal ?? filtered.length,
      });
      return;
    }

    // [RB-2] GET /fortune/recurring/bill/getRecoveryStrategy
    if (method == 'GET' &&
        path == '/fortune/recurring/bill/getRecoveryStrategy') {
      sendOk(<Map<String, Object?>>[
        <String, Object?>{'value': 1, 'label': '全部补偿'},
        <String, Object?>{'value': 2, 'label': '仅补偿最近N次'},
        <String, Object?>{'value': 3, 'label': '不补偿'},
      ]);
      return;
    }

    // [RB-3] POST /fortune/recurring/bill/checkCronExpression
    if (method == 'POST' &&
        path == '/fortune/recurring/bill/checkCronExpression') {
      final String cron =
          (req.uri.queryParameters['cronExpression'] ?? '').trim();
      final ValidationFailure? err =
          QuartzVisualCronCodec.validateCronPreflight(cron);
      sendOk(err == null);
      return;
    }

    // [RB-4] POST /fortune/recurring/bill/addRule
    if (method == 'POST' && path == '/fortune/recurring/bill/addRule') {
      final Map<String, Object?> body = parsedJson ?? const <String, Object?>{};
      if (body['billRequest'] is! Map) {
        sendErr(103, '写接口 billRequest 必须为嵌套 JSON Object');
        return;
      }
      final int newRuleId = ++_nextRuleId;
      rulesById[newRuleId] = <String, Object?>{
        'ruleId': newRuleId,
        'bookId': body['bookId'],
        'ruleName': body['ruleName'],
        'cronExpression': body['cronExpression'],
        'enable': body['enable'] ?? true,
        // 服务端落库后读接口返回 JSON String
        'billRequest': jsonEncode(body['billRequest']),
        'startDate': body['startDate'],
        'endDate': body['endDate'],
        'maxExecutions': body['maxExecutions'],
        'executedCount': 0,
        'nextExecutionTime': '2026-07-01 09:00:00',
        'lastExecutedTime': null,
        'recoveryStrategy': body['recoveryStrategy'],
        'maxRecoveryCount': body['maxRecoveryCount'],
        'remark': body['remark'] ?? '',
      };
      sendOk(true);
      return;
    }

    // [RB-5] PUT /fortune/recurring/bill/modifyRule
    if (method == 'PUT' && path == '/fortune/recurring/bill/modifyRule') {
      final Map<String, Object?> body = parsedJson ?? const <String, Object?>{};
      final Object? rawRuleId = body['ruleId'];
      final int? rid = rawRuleId is int
          ? rawRuleId
          : int.tryParse('$rawRuleId');
      if (rid == null || !rulesById.containsKey(rid)) {
        sendErr(104, '周期规则不存在');
        return;
      }
      if (body['billRequest'] is! Map) {
        sendErr(103, '写接口 billRequest 必须为嵌套 JSON Object');
        return;
      }
      rulesById[rid]!
        ..['ruleName'] = body['ruleName']
        ..['cronExpression'] = body['cronExpression']
        ..['enable'] = body['enable'] ?? true
        ..['billRequest'] = jsonEncode(body['billRequest'])
        ..['startDate'] = body['startDate']
        ..['endDate'] = body['endDate']
        ..['maxExecutions'] = body['maxExecutions']
        ..['recoveryStrategy'] = body['recoveryStrategy']
        ..['maxRecoveryCount'] = body['maxRecoveryCount']
        ..['remark'] = body['remark'] ?? '';
      sendOk(true);
      return;
    }

    // [RB-6] DELETE /fortune/recurring/bill/{bookId}/{ruleId}/removeRule
    final RegExp rbDelRe =
        RegExp(r'^/fortune/recurring/bill/(\d+)/(\d+)/removeRule$');
    final RegExpMatch? rbDelMatch = rbDelRe.firstMatch(path);
    if (method == 'DELETE' && rbDelMatch != null) {
      final int rid = int.parse(rbDelMatch.group(2)!);
      rulesById.remove(rid);
      logsByRuleId.remove(rid);
      sendOk(true);
      return;
    }

    // [RB-7] GET /fortune/recurring/bill/{bookId}/{ruleId}/getLogByRuleId
    final RegExp rbLogsRe =
        RegExp(r'^/fortune/recurring/bill/(\d+)/(\d+)/getLogByRuleId$');
    final RegExpMatch? rbLogsMatch = rbLogsRe.firstMatch(path);
    if (method == 'GET' && rbLogsMatch != null) {
      final int rid = int.parse(rbLogsMatch.group(2)!);
      // 严禁分页包装，直接返回 List<FortuneRecurringBillLogVo> JSON 数组！
      sendOk(logsByRuleId[rid] ?? const <Object?>[]);
      return;
    }

    // [RB-8 & RB-9] PATCH /fortune/recurring/bill/{bookId}/{ruleId}/(enableRule|disableRule)
    final RegExp rbToggleRe = RegExp(
      r'^/fortune/recurring/bill/(\d+)/(\d+)/(enableRule|disableRule)$',
    );
    final RegExpMatch? rbToggleMatch = rbToggleRe.firstMatch(path);
    if (method == 'PATCH' && rbToggleMatch != null) {
      final int rid = int.parse(rbToggleMatch.group(2)!);
      final bool enable = rbToggleMatch.group(3) == 'enableRule';
      final Map<String, Object?>? rule = rulesById[rid];
      if (rule == null) {
        sendErr(104, '周期规则不存在');
        return;
      }
      rule['enable'] = enable;
      sendOk(true);
      return;
    }

    sendErr(404, '未匹配 M5-P1 TLS 测试桩路径: $method $path', httpStatus: 404);
  }

  Future<void> dispose() async {
    await recurringBillsCubit.close();
    await goodsKeeperCubit.close();
    await coordinationCubit.close();
    await modalHostCubit.close();
    await amountMaskCubit.close();
    await activeScopeCubit.close();
    toastController.dispose();
    apiClient.close(force: true);
    await server.close(force: true);
  }
}

Widget _buildTestHost({
  required _M5P1TlsHarness harness,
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
      BlocProvider<GoodsKeeperCubit>.value(value: harness.goodsKeeperCubit),
      BlocProvider<RecurringBillsCubit>.value(
        value: harness.recurringBillsCubit,
      ),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('zh'),
      theme: theme,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (BuildContext context, Widget? appChild) {
        final MediaQueryData mq = MediaQuery.of(context);
        final PostureMetrics posture = PostureMetrics.fromMediaQuery(mq);
        final Widget content = Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Scaffold(body: appChild ?? const SizedBox.shrink()),
            BusinessModalDispatcher(posture: posture),
            MaskedToastOverlay(
              controller: harness.toastController,
              posture: posture,
            ),
          ],
        );
        if (scaleOverride == null) {
          return content;
        }
        return MediaQuery(
          data: mq.copyWith(textScaler: scaleOverride),
          child: content,
        );
      },
      home: child,
    ),
  );
}

/// 扫描当前整个 Widget 树（全部 `EditableText.controller.value.text`、`Text`、`RichText` 与 `SemanticsNode` 标签/值），
/// 收集全部可见或可读屏暴露的字符串，用于 `hideAmounts == true` 零泄漏硬断言。
List<String> _collectAllExposedTextsAndSemantics(WidgetTester tester) {
  final List<String> bucket = <String>[];

  for (final EditableText editable
      in tester.widgetList<EditableText>(find.byType(EditableText))) {
    final String rawVal = editable.controller.value.text;
    if (rawVal.isNotEmpty) {
      bucket.add('EditableText:${editable.controller.value.text}');
    }
  }
  for (final Text txt in tester.widgetList<Text>(find.byType(Text))) {
    final String s = txt.data ?? txt.textSpan?.toPlainText() ?? '';
    if (s.isNotEmpty) {
      bucket.add('Text:$s');
    }
  }
  for (final RichText rt in tester.widgetList<RichText>(find.byType(RichText))) {
    final String s = rt.text.toPlainText();
    if (s.isNotEmpty) {
      bucket.add('RichText:$s');
    }
  }

  void walkSemantics(SemanticsNode node) {
    final SemanticsData data = node.getSemanticsData();
    if (data.label.isNotEmpty) {
      bucket.add('Semantics.label:${data.label}');
    }
    if (data.value.isNotEmpty) {
      bucket.add('Semantics.value:${data.value}');
    }
    if (data.hint.isNotEmpty) {
      bucket.add('Semantics.hint:${data.hint}');
    }
    node.visitChildren((SemanticsNode child) {
      walkSemantics(child);
      return true;
    });
  }

  final SemanticsNode? rootSem =
      tester.binding.rootPipelineOwner.semanticsOwner?.rootSemanticsNode;
  if (rootSem != null) {
    walkSemantics(rootSem);
  }
  return bucket;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  setUp(() {
    HttpOverrides.global = null;
  });

  // ════════════════════════════════════════════════════════════════════════
  // G-M5-01：归物双基线并发原子 +1、旧 db214a9 禁点零写包、三态退役校验与 Base64 附件灯箱门禁
  // ════════════════════════════════════════════════════════════════════════
  group('G-M5-01 归物与资产折旧管理全闭环门禁 (FortuneGoodsKeeperRest 全 8 端点)', () {
    test(
      'G-M5-01 (1) 现代基线 (v1.8.2-freeze) 同一物品连续并发触发 5 次 +1 次使用：服务端精确收到 5 次 PATCH /incrementUsage、0 次 PUT /modify，客户端收敛至 usageNum == 15 且零丢数',
      () async {
        final _M5P1TlsHarness harness = await _M5P1TlsHarness.start();
        addTearDown(harness.dispose);

        await harness.goodsKeeperCubit.loadWorkspace();
        final FortuneGoodsKeeperVo before = harness.goodsKeeperCubit.state.items
            .firstWhere((FortuneGoodsKeeperVo e) => e.goodsKeeperId == 501);
        expect(before.usageNum, equals(10));
        expect(harness.goodsKeeperCubit.state.atomicIncrementSupported, isTrue);

        harness.recordedCalls.clear();

        // 并发打满 5 次 `+1 次使用`
        await Future.wait(<Future<void>>[
          for (int i = 0; i < 5; i++)
            harness.goodsKeeperCubit.incrementUsage(501),
        ]);

        final List<_RecordedM5WireCall> patchCalls = harness.recordedCalls
            .where(
              (_RecordedM5WireCall c) =>
                  c.method == 'PATCH' &&
                  c.path == '/fortune/goods/keeper/201/501/incrementUsage',
            )
            .toList();
        final List<_RecordedM5WireCall> putModifyCalls = harness.recordedCalls
            .where(
              (_RecordedM5WireCall c) =>
                  c.method == 'PUT' &&
                  c.path == '/fortune/goods/keeper/modify',
            )
            .toList();

        expect(patchCalls.length, equals(5));
        expect(putModifyCalls, isEmpty);

        final FortuneGoodsKeeperVo after = harness.goodsKeeperCubit.state.items
            .firstWhere((FortuneGoodsKeeperVo e) => e.goodsKeeperId == 501);
        expect(after.usageNum, equals(15));
        // 1500.00 / 15 = 100.00 次均成本
        expect(
          after.dailyAverageCost.toWireFixed2(),
          equals('100.00'),
        );
      },
    );

    testWidgets(
      'G-M5-01 (2) 旧 db214a9 基线双层禁用卡片 +1（静态引导标识 + 动态 HTTP 404 固化）：UI 呈 58 色禁用灰锁止 + 引导文案，点击与服务调用均发出 0 次 PATCH/PUT 写请求',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1024, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        // 场景 A：连接时已知为旧 db214a9 节点
        final _M5P1TlsHarness legacyHarness = (await tester.runAsync<_M5P1TlsHarness>(
          () => _M5P1TlsHarness.start(
            nodeBaseline: const ServerNodeBaselineInfo.legacyDb214a9(),
          ),
        ))!;

        await tester.runAsync(() => legacyHarness.goodsKeeperCubit.loadWorkspace());
        await tester.pumpWidget(
          _buildTestHost(
            harness: legacyHarness,
            child: GoodsKeeperScreen(cubit: legacyHarness.goodsKeeperCubit),
          ),
        );
        await tester.pump();

        final Finder incBtnFinder = find.byKey(
          const ValueKey<String>('goods_card_increment_btn_501'),
        );
        expect(incBtnFinder, findsOneWidget);
        final HigButton incBtn = tester.widget<HigButton>(incBtnFinder);
        expect(incBtn.onPressed, isNull, reason: '旧 db214a9 节点卡片 +1 按钮必须锁定置灰');
        expect(
          find.byKey(
            const ValueKey<String>('goods_card_legacy_increment_guide_501'),
          ),
          findsOneWidget,
        );

        legacyHarness.recordedCalls.clear();
        await tester.tap(incBtnFinder, warnIfMissed: false);
        await tester.pump();
        await tester.runAsync(
          () => legacyHarness.goodsKeeperCubit.incrementUsage(501),
        );
        await tester.pump();

        expect(
          legacyHarness.writeCalls,
          isEmpty,
          reason: '旧 db214a9 节点点击或调用 incrementUsage 必须 0 写请求（严禁回退 GET+PUT /modify）',
        );
        await tester.runAsync(legacyHarness.dispose);

        // 场景 B：动态探测首包命中 HTTP 404 后立即固化不支持并彻底禁点（0 次 PUT /modify 回退）
        final _M5P1TlsHarness dynamicHarness = (await tester.runAsync<_M5P1TlsHarness>(
          _M5P1TlsHarness.start,
        ))!;
        dynamicHarness.simulateLegacy404OnIncrement = true;
        await tester.runAsync(
          () => dynamicHarness.goodsKeeperCubit.loadWorkspace(),
        );
        dynamicHarness.recordedCalls.clear();

        await tester.runAsync(
          () => dynamicHarness.goodsKeeperCubit.incrementUsage(501),
        );
        expect(
          dynamicHarness.goodsKeeperCubit.state.atomicIncrementSupported,
          isFalse,
        );
        expect(
          dynamicHarness.recordedCalls
              .where((_RecordedM5WireCall c) => c.method == 'PUT'),
          isEmpty,
        );

        // 固化后再次调用必须 0 网络发包
        dynamicHarness.recordedCalls.clear();
        await tester.runAsync(
          () => dynamicHarness.goodsKeeperCubit.incrementUsage(501),
        );
        expect(dynamicHarness.recordedCalls, isEmpty);
        await tester.runAsync(dynamicHarness.dispose);
      },
    );

    testWidgets(
      'G-M5-01 (3) 三态生命周期与退役日硬校验：retiredDate < purchaseDate 本地 0 发包拦截；SOLD(500.00) 切回 RETIRED 严格隐藏 soldPrice 输入框且 POST/PUT Multipart data JSON 中 soldPrice 恒为 null',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1180, 960));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final _M5P1TlsHarness harness = (await tester.runAsync<_M5P1TlsHarness>(
          _M5P1TlsHarness.start,
        ))!;
        addTearDown(() => tester.runAsync(harness.dispose));

        await tester.runAsync(() => harness.goodsKeeperCubit.loadWorkspace());
        await tester.pumpWidget(
          _buildTestHost(
            harness: harness,
            child: GoodsKeeperScreen(cubit: harness.goodsKeeperCubit),
          ),
        );
        await tester.pump();

        // 打开新建表单
        harness.goodsKeeperCubit.openCreateForm();
        await tester.pump();

        // 1. 在役态 ACTIVE(1) 隐藏 retiredDate 与 soldPrice
        expect(
          find.byKey(const ValueKey<String>('goods_form_retired_date_field')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('goods_form_sold_price_field')),
          findsNothing,
        );

        // 2. 反例：purchaseDate = 2026-06-15, status = RETIRED(2), retiredDate = 2026-06-10 (< purchaseDate)
        harness.goodsKeeperCubit.updateFormFields(
          goodsName: '测试退役校验耳机',
          categoryId: 11,
          priceText: '1299.00',
          purchaseDate: '2026-06-15',
          status: GoodsKeeperStatusEnum.retired,
          retiredDate: '2026-06-10',
        );
        await tester.pump();

        harness.recordedCalls.clear();
        await tester.runAsync(() => harness.goodsKeeperCubit.submitForm());
        await tester.pump();

        expect(
          harness.writeCalls,
          isEmpty,
          reason: 'retiredDate < purchaseDate 必须在客户端前置 100% 阻断，0 网络发包',
        );
        expect(
          find.byKey(
            const ValueKey<String>('goods_form_validation_error_banner'),
          ),
          findsOneWidget,
        );
        expect(
          harness.goodsKeeperCubit.state.form.validationError,
          contains('不得早于购买日期'),
        );

        // 3. 切至 SOLD(3) 输入 soldPrice = 500.00，再切回 RETIRED(2) 并设合法 retiredDate = 2026-10-01
        harness.goodsKeeperCubit.updateFormFields(
          status: GoodsKeeperStatusEnum.sold,
          retiredDate: '2026-10-01',
          soldPriceText: '500.00',
        );
        await tester.pump();
        expect(
          find.byKey(const ValueKey<String>('goods_form_sold_price_field')),
          findsOneWidget,
        );

        harness.goodsKeeperCubit.updateFormFields(
          status: GoodsKeeperStatusEnum.retired,
        );
        await tester.pump();
        // RETIRED(2) 必须严格隐藏出售价输入框！
        expect(
          find.byKey(const ValueKey<String>('goods_form_sold_price_field')),
          findsNothing,
        );

        harness.recordedCalls.clear();
        await tester.runAsync(() => harness.goodsKeeperCubit.submitForm());
        await tester.pump();

        final _RecordedM5WireCall addCall = harness.recordedCalls.firstWhere(
          (_RecordedM5WireCall c) =>
              c.method == 'POST' && c.path == '/fortune/goods/keeper/add',
        );
        expect(
          addCall.multipart?.dataPartContentType?.toLowerCase(),
          contains('application/json'),
        );
        expect(addCall.multipart?.dataJson?.containsKey('soldPrice'), isTrue);
        expect(addCall.multipart?.dataJson?['soldPrice'], isNull);
        expect(addCall.multipart?.dataJson?['retiredDate'], equals('2026-10-01'));
        expect(addCall.multipart?.dataJson?['status'], equals(2));

        // 4. 编辑存量 SOLD 物品 #502 (原 soldPrice = 2345.67) 切为 RETIRED(2) 保存 PUT /modify：同样断言 soldPrice == null！
        final FortuneGoodsKeeperVo item502 = harness.goodsKeeperCubit.state.items
            .firstWhere((FortuneGoodsKeeperVo e) => e.goodsKeeperId == 502);
        await tester.runAsync(
          () => harness.goodsKeeperCubit.openEditForm(item502),
        );
        await tester.pump();

        harness.goodsKeeperCubit.updateFormFields(
          status: GoodsKeeperStatusEnum.retired,
          retiredDate: '2026-10-05',
        );
        await tester.pump();
        expect(
          find.byKey(const ValueKey<String>('goods_form_sold_price_field')),
          findsNothing,
        );

        harness.recordedCalls.clear();
        await tester.runAsync(() => harness.goodsKeeperCubit.submitForm());
        await tester.pump();

        final _RecordedM5WireCall modCall = harness.recordedCalls.firstWhere(
          (_RecordedM5WireCall c) =>
              c.method == 'PUT' && c.path == '/fortune/goods/keeper/modify',
        );
        expect(modCall.multipart?.dataJson?['goodsKeeperId'], equals(502));
        expect(modCall.multipart?.dataJson?.containsKey('soldPrice'), isTrue);
        expect(modCall.multipart?.dataJson?['soldPrice'], isNull);
      },
    );

    testWidgets(
      'G-M5-01 (4) Base64 附件二次确认移除、未保存前一键撤销、保留旧图合并新图 PUT /modify、#12 goods_lightbox 灯箱、pageSize=500 全页本地筛选与删除闭环',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1180, 960));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final _M5P1TlsHarness harness = (await tester.runAsync<_M5P1TlsHarness>(
          _M5P1TlsHarness.start,
        ))!;
        addTearDown(() => tester.runAsync(harness.dispose));

        // 核验兼容端点 6 GET /fortune/goods/keeper/file/{keeperId}/getByGoodsKeeperId
        final List<FortuneFileVo> legacyEndpointFiles =
            (await tester.runAsync<List<FortuneFileVo>>(
          () => harness.goodsKeeperApiService.getFilesByGoodsKeeperId(
            keeperId: 502,
            authorizer: harness.activeScopeCubit.state.authorizer,
            targetGroupRole: harness.activeScopeCubit.state.groupRole,
          ),
        ))!;
        expect(legacyEndpointFiles.length, equals(2));

        await tester.runAsync(() => harness.goodsKeeperCubit.loadWorkspace());
        await tester.pumpWidget(
          _buildTestHost(
            harness: harness,
            child: GoodsKeeperScreen(cubit: harness.goodsKeeperCubit),
          ),
        );
        await tester.pump();

        // 打开含 2 张 Base64 附件的物品 #502 编辑
        final FortuneGoodsKeeperVo item502 = harness.goodsKeeperCubit.state.items
            .firstWhere((FortuneGoodsKeeperVo e) => e.goodsKeeperId == 502);
        await tester.runAsync(
          () => harness.goodsKeeperCubit.openEditForm(item502),
        );
        await tester.pump();

        expect(
          harness.goodsKeeperCubit.state.form.existingAttachments.length,
          equals(2),
        );

        // 点击附件预览唤起 #12 goods_lightbox（16/16 双射枚举保持不变）
        expect(BusinessModalKind.values.length, equals(16));
        harness.goodsKeeperCubit.openGoodsLightboxFromForm();
        await tester.pump();
        expect(
          harness.modalHostCubit.state.activeRequest?.kind,
          equals(BusinessModalKind.goodsLightbox),
        );
        harness.modalHostCubit.closeModal();
        await tester.pump();

        // 移除第 1 张附件 (fileId=901)：先触发二次确认 -> 确认移除 -> 保存前一键撤销 -> 再次确认移除
        harness.goodsKeeperCubit.requestRemoveExistingAttachment(901);
        expect(
          harness.goodsKeeperCubit.state.form.existingAttachments.first
              .pendingRemovalConfirm,
          isTrue,
        );
        harness.goodsKeeperCubit.confirmRemoveExistingAttachment(901);
        expect(
          harness.goodsKeeperCubit.state.form.retainedExistingCount,
          equals(1),
        );

        // 未保存前一键撤销移除
        harness.goodsKeeperCubit.undoRemoveExistingAttachment(901);
        expect(
          harness.goodsKeeperCubit.state.form.retainedExistingCount,
          equals(2),
        );

        // 再次确认移除第 1 张 (901)，并新选 1 张本地图片合并提交 PUT /modify
        harness.goodsKeeperCubit
          ..requestRemoveExistingAttachment(901)
          ..confirmRemoveExistingAttachment(901);
        harness.filePickerPort.queuedFiles = <PickedAttachmentDescriptor>[
          PickedAttachmentDescriptor(
            fileName: 'chair_new_receipt.png',
            sizeBytes: _kSampleNewPickedPngBytes.length,
            mimeType: 'image/png',
            bytes: _kSampleNewPickedPngBytes,
          ),
        ];
        await tester.runAsync<void>(
          () => harness.goodsKeeperCubit.pickNewAttachmentsFromPlatform(),
        );
        await tester.pump();
        expect(
          harness.goodsKeeperCubit.state.form.totalEffectiveAttachmentCount,
          2,
        );

        harness.recordedCalls.clear();
        await tester.runAsync(() => harness.goodsKeeperCubit.submitForm());
        await tester.pump();

        final _RecordedM5WireCall putCall = harness.recordedCalls.firstWhere(
          (_RecordedM5WireCall c) =>
              c.method == 'PUT' && c.path == '/fortune/goods/keeper/modify',
        );
        expect(putCall.multipart?.dataJson?['goodsKeeperId'], equals(502));
        final List<_CapturedMultipartFile> uploadedFiles =
            putCall.multipart?.files ?? const <_CapturedMultipartFile>[];
        expect(uploadedFiles.length, equals(2));
        // 第 1 件为保留下来的旧附件 #902 Base64 解码字节，第 2 件为新选本地图片字节
        expect(uploadedFiles[0].fileName, equals('chair_photo_2.png'));
        expect(uploadedFiles[0].bytes, equals(_kSamplePngBytesB));
        expect(uploadedFiles[1].fileName, equals('chair_new_receipt.png'));
        expect(uploadedFiles[1].bytes, equals(_kSampleNewPickedPngBytes));

        // 开启本地状态+分类筛选：断言自动按 pageSize = 500 全量拉取并精确过滤，且顶部统计独立调用 getGoodsKeeperStatistics
        harness.recordedCalls.clear();
        await tester.runAsync<void>(
          () => harness.goodsKeeperCubit.updateLocalFilters(
            statusFilter: GoodsKeeperStatusEnum.retired,
            categoryIdFilter: 11,
          ),
        );
        await tester.pump();

        final _RecordedM5WireCall filterPageCall =
            harness.recordedCalls.firstWhere(
          (_RecordedM5WireCall c) =>
              c.method == 'GET' && c.path == '/fortune/goods/keeper/getPage',
        );
        expect(filterPageCall.queryParameters['pageSize'], equals('500'));
        expect(harness.goodsKeeperCubit.state.items.length, equals(1));
        expect(
          harness.goodsKeeperCubit.state.items.single.goodsKeeperId,
          equals(503),
        );

        // 绯红二次确认删除 #503 -> DELETE /fortune/goods/keeper/201/503/remove
        harness.goodsKeeperCubit.requestDeleteConfirm(503);
        await tester.runAsync(
          () => harness.goodsKeeperCubit.confirmDeleteGoodsKeeper(503),
        );
        expect(harness.keepersById.containsKey(503), isFalse);
      },
    );

    testWidgets(
      'G-M5-01 (5) hideAmounts 全树扫描（SensitiveAmountField .value + 顶部四统计 + 卡片 + 回执 Toast 零原值泄漏）与 VISITOR=3 零写包拦截',
      (WidgetTester tester) async {
        final SemanticsHandle semHandle = tester.ensureSemantics();
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(360, 780);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _M5P1TlsHarness harness = (await tester.runAsync<_M5P1TlsHarness>(
          _M5P1TlsHarness.start,
        ))!;
        addTearDown(() => tester.runAsync(harness.dispose));

        await tester.runAsync(() => harness.goodsKeeperCubit.loadWorkspace());
        final FortuneGoodsKeeperVo sold502 = harness.goodsKeeperCubit.state.items
            .firstWhere((FortuneGoodsKeeperVo e) => e.goodsKeeperId == 502);
        await tester.runAsync(
          () => harness.goodsKeeperCubit.openEditForm(sold502),
        );

        // 开启 hideAmounts 并使用 3.0x 极限字阶渲染
        harness.amountMaskCubit.setHideAmounts(true);

        await tester.pumpWidget(
          _buildTestHost(
            harness: harness,
            scaleOverride: HigTypographyScale.ax3x,
            child: GoodsKeeperScreen(cubit: harness.goodsKeeperCubit),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '360x780 @ 3.0x 零排版溢出');

        // 触发 +1 回执 Toast（内含次均成本金额）
        await tester.runAsync(
          () => harness.goodsKeeperCubit.incrementUsage(501),
        );
        await tester.pump();

        final List<String> exposed = _collectAllExposedTextsAndSemantics(tester);
        const List<String> forbiddenRawAmounts = <String>[
          '6789.45',
          '6,789.45',
          '2345.67',
          '2,345.67',
          '48231.90',
          '48,231.90',
          '163.45',
          '39120.50',
          '39,120.50',
          '128.88',
          '1500.00',
          '1,500.00',
        ];
        for (final String secret in forbiddenRawAmounts) {
          for (final String entry in exposed) {
            expect(
              entry.contains(secret),
              isFalse,
              reason: 'hideAmounts=true 下检出归物金额泄漏 [$secret] 于 [$entry]',
            );
          }
        }

        // 切为 VISITOR=3 角色：所有写动作必须 0 发包！
        harness.activeScopeCubit.establishAuthenticatedSession(
          serverId: harness.activeScopeCubit.state.snapshot.serverId,
          userId: 1001,
          username: 'visitor_m5',
          groupId: 10,
          groupRole: GroupRole.visitor,
          bookId: 201,
        );
        await tester.runAsync(() => harness.goodsKeeperCubit.loadWorkspace());
        await tester.pump();

        final HigButton createBtn = tester.widget<HigButton>(
          find.byKey(const ValueKey<String>('goods_open_create_btn')),
        );
        expect(createBtn.onPressed, isNull);

        harness.recordedCalls.clear();
        await tester.runAsync(
          () => harness.goodsKeeperCubit.incrementUsage(501),
        );
        await tester.runAsync(() => harness.goodsKeeperCubit.submitForm());
        await tester.runAsync(
          () => harness.goodsKeeperCubit.confirmDeleteGoodsKeeper(501),
        );
        expect(harness.writeCalls, isEmpty);
        semHandle.dispose();
      },
    );
  });

  // ════════════════════════════════════════════════════════════════════════
  // G-M5-02：周期规则 100 条上限、四频 >=1h Quartz Cron、复杂 Cron 只读移钮与转账空分类门禁
  // ════════════════════════════════════════════════════════════════════════
  group('G-M5-02 周期重复自动记账全闭环门禁 (FortuneRecurringBillRest 全 9 端点)', () {
    test(
      'G-M5-02 (1) Cron 本地前置守卫：空白串、101 字符超长串、非法双 * 串及 < 1h 高频 Cron ("0 */10 * * * ?") 100% 本地阻断且 POST /addRule 请求数为 0',
      () async {
        final _M5P1TlsHarness harness = await _M5P1TlsHarness.start();
        addTearDown(harness.dispose);

        await harness.recurringBillsCubit.loadWorkspace();
        harness.recordedCalls.clear();

        final List<String> invalidCrons = <String>[
          '',
          '   ',
          '0 0 8 * * ? ${'X' * 92}', // 104 字符 > 100
          '0 0 8 * * *', // 日与周均非 ?
          '0 */10 * * * ?', // 每 10 分钟触发 (< 1h)
          '0 0,30 8 * * ?', // 同小时触发 2 次 (< 1h)
        ];

        for (final String badCron in invalidCrons) {
          expect(
            QuartzVisualCronCodec.validateCronPreflight(badCron),
            isNotNull,
            reason: '非法或高频 Cron [$badCron] 必须被本地预检识别拒绝',
          );

          final RecurringRuleUpsertCommand badCmd = RecurringRuleUpsertCommand(
            bookId: 201,
            ruleName: '测试非法Cron拦截',
            cronExpression: badCron,
            enable: true,
            billTemplate: RecurringBillTemplateDto(
              bookId: 201,
              title: '测试模板',
              billType: 1,
              amount: DecimalMoney.parse('100.00'),
              accountId: 101,
              categoryAmountPair: <RecurringCategoryPairItem>[
                RecurringCategoryPairItem(
                  categoryId: 11,
                  amount: DecimalMoney.parse('100.00'),
                ),
              ],
            ),
          );
          expect(
            () => harness.recurringBillsApiService.addRule(
              command: badCmd,
              currentBookRuleTotal: 3,
              authorizer: harness.activeScopeCubit.state.authorizer,
              targetGroupRole: harness.activeScopeCubit.state.groupRole,
            ),
            throwsA(isA<ValidationFailure>()),
          );
        }

        expect(
          harness.recordedCalls.where(
            (_RecordedM5WireCall c) =>
                c.path == '/fortune/recurring/bill/addRule',
          ),
          isEmpty,
          reason: '全部非法/超长/<1h Cron 反例均须 0 网络发包拦截',
        );

        // 合法 Cron 在线复核 POST /fortune/recurring/bill/checkCronExpression?cronExpression=...
        final bool checkOk =
            await harness.recurringBillsApiService.checkCronExpression(
          cronExpression: '0 30 9 15 * ?',
          authorizer: harness.activeScopeCubit.state.authorizer,
          targetGroupRole: harness.activeScopeCubit.state.groupRole,
        );
        expect(checkOk, isTrue);
        final _RecordedM5WireCall checkCall = harness.recordedCalls.last;
        expect(checkCall.method, equals('POST'));
        expect(
          checkCall.path,
          equals('/fortune/recurring/bill/checkCronExpression'),
        );
        expect(
          checkCall.queryParameters['cronExpression'],
          equals('0 30 9 15 * ?'),
        );
      },
    );

    testWidgets(
      'G-M5-02 (2) 单账本 100 条规则配额上限：total == 100 时第 101 条新建请求 100% 本地硬阻断 (0 发包)，而编辑存量规则 (ruleId=88) 正常放行且全量保真回传可空生命周期字段',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1180, 960));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final _M5P1TlsHarness harness = (await tester.runAsync<_M5P1TlsHarness>(
          _M5P1TlsHarness.start,
        ))!;
        addTearDown(() => tester.runAsync(harness.dispose));

        harness.overrideRecurringRuleTotal = 100;
        await tester.runAsync(() => harness.recurringBillsCubit.loadWorkspace());

        await tester.pumpWidget(
          _buildTestHost(
            harness: harness,
            child: RecurringBillsScreen(cubit: harness.recurringBillsCubit),
          ),
        );
        await tester.pump();

        expect(harness.recurringBillsCubit.state.isBookQuotaExhausted, isTrue);
        final HigButton topCreateBtn = tester.widget<HigButton>(
          find.byKey(const ValueKey<String>('recurring_open_create_btn')),
        );
        expect(
          topCreateBtn.onPressed,
          isNull,
          reason: '配额满 100 条时顶部新建按钮必须锁定置灰',
        );

        // 强制尝试通过 Cubit 发起第 101 条新建提交：必须本地硬拦截且 0 发包！
        harness.recurringBillsCubit.openCreateRuleWizard();
        harness.recurringBillsCubit.updateRuleAndTemplateFields(
          ruleName: '第101条超额周期规则',
          billTitle: '超额测试',
          billAmountText: '88.00',
          accountId: 101,
          primaryCategoryId: 11,
        );
        harness.recordedCalls.clear();
        await tester.runAsync(
          () => harness.recurringBillsCubit.submitRuleForm(),
        );
        expect(
          harness.writeCalls,
          isEmpty,
          reason: '第 101 条新建规则必须前置硬拦截，POST /addRule 请求数必须为 0',
        );
        expect(
          harness.recurringBillsCubit.state.form.validationError,
          contains('100'),
        );

        // 编辑既有规则 ruleId = 88：不得重复扣减 100 条配额，且必须全量回传 startDate/endDate/maxExecutions/recoveryStrategy/maxRecoveryCount/remark！
        final FortuneRecurringBillRuleVo rule88 = harness
            .recurringBillsCubit.state.rules
            .firstWhere((FortuneRecurringBillRuleVo r) => r.ruleId == 88);
        harness.recurringBillsCubit.openEditRuleWizard(rule88);
        await tester.pump();

        harness.recurringBillsCubit.updateRuleAndTemplateFields(
          ruleName: '每月1日首套房贷自动扣款(已调额)',
        );
        harness.recordedCalls.clear();
        await tester.runAsync(
          () => harness.recurringBillsCubit.submitRuleForm(),
        );
        await tester.pump();

        final _RecordedM5WireCall modCall = harness.recordedCalls.firstWhere(
          (_RecordedM5WireCall c) =>
              c.method == 'PUT' &&
              c.path == '/fortune/recurring/bill/modifyRule',
        );
        final Map<String, Object?> sent = modCall.jsonBody!;
        expect(sent['ruleId'], equals(88));
        expect(sent['ruleName'], equals('每月1日首套房贷自动扣款(已调额)'));
        expect(sent['startDate'], equals('2026-01-10'));
        expect(sent['endDate'], equals('2027-12-31'));
        expect(sent['maxExecutions'], equals(24));
        expect(sent['recoveryStrategy'], equals(2));
        expect(sent['maxRecoveryCount'], equals(5));
        expect(sent['remark'], equals('房贷按揭生命周期备注'));
        expect(sent['billRequest'], isA<Map<String, Object?>>());
      },
    );

    testWidgets(
      'G-M5-02 (3) billRequest JSON 字符串解码与复杂自定义 Cron ("0 0 */6 * * ?" / "0 15 10 ? * 6#3") 只读保护：渲染只读横幅且 Widget 树中「保存重复规则」按钮实例数严格为 0',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1180, 960));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final _M5P1TlsHarness harness = (await tester.runAsync<_M5P1TlsHarness>(
          _M5P1TlsHarness.start,
        ))!;
        addTearDown(() => tester.runAsync(harness.dispose));

        await tester.runAsync(() => harness.recurringBillsCubit.loadWorkspace());
        await tester.pumpWidget(
          _buildTestHost(
            harness: harness,
            child: RecurringBillsScreen(cubit: harness.recurringBillsCubit),
          ),
        );
        await tester.pump();

        for (final int complexRuleId in <int>[91, 92]) {
          final FortuneRecurringBillRuleVo rule = harness
              .recurringBillsCubit.state.rules
              .firstWhere((FortuneRecurringBillRuleVo r) => r.ruleId == complexRuleId);
          expect(rule.rawBillRequestJsonString, isNotNull);
          expect(rule.isComplexReadOnlyCron, isTrue);

          await tester.runAsync<void>(() async {
            harness.recurringBillsCubit.openEditRuleWizard(rule);
          });
          await tester.pump();

          expect(
            find.byKey(
              const ValueKey<String>('recurring_complex_cron_readonly_card'),
            ),
            findsOneWidget,
          );
          expect(
            find.byWidgetPredicate(
              (Widget w) =>
                  w is BalancedCjkLabel &&
                  w.text == '自定义周期规则 · 暂不支持可视化修改',
            ),
            findsOneWidget,
          );
          expect(
            find.byKey(
              const ValueKey<String>('recurring_visual_cron_editor_box'),
            ),
            findsNothing,
            reason: '复杂自定义 Cron 必须隐藏四频可视化编辑控件',
          );
          // 核心硬门禁：复杂自定义 Cron 必须从 Widget 树彻底移除保存按钮（绝不仅置灰）！
          expect(
            find.text('保存重复规则'),
            findsNothing,
            reason: '复杂自定义 Cron 只读态下 Widget 树中「保存重复规则」按钮数量必须严格为 0',
          );
          expect(
            find.byWidgetPredicate(
              (Widget w) =>
                  w is BalancedCjkLabel && w.text.contains('保存重复规则'),
            ),
            findsNothing,
            reason: '复杂自定义 Cron 只读态下 BalancedCjkLabel 亦不得存在「保存重复规则」',
          );
          expect(
            find.byKey(const ValueKey<String>('recurring_save_rule_btn')),
            findsNothing,
          );
        }

        // 列表层的启停切换 PATCH /disableRule 与 PATCH /enableRule 依然正常可用
        final FortuneRecurringBillRuleVo rule91 = harness
            .recurringBillsCubit.state.rules
            .firstWhere((FortuneRecurringBillRuleVo r) => r.ruleId == 91);
        harness.recordedCalls.clear();
        await tester.runAsync(
          () => harness.recurringBillsCubit.toggleRuleEnabled(rule91),
        );
        expect(
          harness.recordedCalls.any(
            (_RecordedM5WireCall c) =>
                c.method == 'PATCH' &&
                c.path == '/fortune/recurring/bill/201/91/disableRule',
          ),
          isTrue,
        );
      },
    );

    testWidgets(
      'G-M5-02 (4) 四频可视化编辑器 24+ 按钮热区 >= 44x44pt、每周保底1天防空集、serverTimezone 短月/闰年预览与周期转账 categoryAmountPair: [] 硬契约',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1240, 1100));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final _M5P1TlsHarness harness = (await tester.runAsync<_M5P1TlsHarness>(
          () => _M5P1TlsHarness.start(
            serverTimezone: 'America/New_York',
            fixedUtcNow: DateTime.utc(2026, 2, 10, 14),
          ),
        ))!;
        addTearDown(() => tester.runAsync(harness.dispose));

        await tester.runAsync(() => harness.recurringBillsCubit.loadWorkspace());
        harness.recurringBillsCubit.openCreateRuleWizard();

        await tester.pumpWidget(
          _buildTestHost(
            harness: harness,
            child: RecurringBillsScreen(cubit: harness.recurringBillsCubit),
          ),
        );
        await tester.pump();

        // 1. 校验一屏式四频可视化编辑器内频率分段、日期/时间触发行与在线核对按钮热区均 >= 44.0 × 44.0 pt
        final Finder cronBox = find.byKey(
          const ValueKey<String>('recurring_visual_cron_editor_box'),
        );
        expect(cronBox, findsOneWidget);
        bool isCronInteractiveTarget(Widget w) =>
            w is HigActionChip ||
            w is HigButton ||
            w is FbPickerSummaryRow ||
            w is HigTouchTarget;
        final Iterable<Widget> chipAndBtnWidgets = tester.widgetList(
          find.descendant(
            of: cronBox,
            matching: find.byWidgetPredicate(isCronInteractiveTarget),
          ),
        );
        expect(
          chipAndBtnWidgets.length,
          greaterThanOrEqualTo(8),
          reason: '一屏式四频 Cron 编辑器须暴露频率分段、日期/时间触发行与在线核对等完备触控控件',
        );
        for (final Element el in find
            .descendant(
              of: cronBox,
              matching: find.byWidgetPredicate(isCronInteractiveTarget),
            )
            .evaluate()) {
          final RenderBox box = el.renderObject! as RenderBox;
          expect(box.size.width, greaterThanOrEqualTo(44.0));
          expect(box.size.height, greaterThanOrEqualTo(44.0));
        }

        // 2. 四频双向生成与边界断言：
        // ① 每日 09:30 -> "0 30 9 * * ?"
        harness.recurringBillsCubit
          ..selectVisualFrequency(VisualCronFrequency.daily)
          ..setVisualHour(9)
          ..setVisualMinute(30);
        expect(
          harness.recurringBillsCubit.state.form.cronExpression,
          equals('0 30 9 * * ?'),
        );

        // ② 每周：默认含 MON；尝试再次点击唯一选中的 MON 必须保底保留，绝不产生空集！
        harness.recurringBillsCubit
            .selectVisualFrequency(VisualCronFrequency.weekly);
        expect(
          harness.recurringBillsCubit.state.form.visualSpec.weekdays,
          equals(<QuartzWeekday>[QuartzWeekday.mon]),
        );
        harness.recurringBillsCubit.toggleVisualWeekday(QuartzWeekday.mon);
        expect(
          harness.recurringBillsCubit.state.form.visualSpec.weekdays,
          equals(<QuartzWeekday>[QuartzWeekday.mon]),
          reason: '仅剩最后 1 个星期时反选必须保底不清空',
        );
        harness.recurringBillsCubit
          ..toggleVisualWeekday(QuartzWeekday.wed)
          ..toggleVisualWeekday(QuartzWeekday.fri);
        expect(
          harness.recurringBillsCubit.state.form.cronExpression,
          equals('0 30 9 ? * MON,WED,FRI'),
        );
        // 兼容旧数字星期 1..7 双向解析（1=SUN, 2=MON, 6=FRI）
        final VisualCronSpec? parsedNumericDow =
            QuartzVisualCronCodec.tryParse('0 15 8 ? * 2,6');
        expect(
          parsedNumericDow?.weekdays,
          equals(<QuartzWeekday>[QuartzWeekday.mon, QuartzWeekday.fri]),
        );

        // ③ 每月最后一天 `L` -> "0 30 9 L * ?"，短月 2026 年 2 月 (28天) / 4 月 (30天) 精确对齐
        harness.recurringBillsCubit
          ..selectVisualFrequency(VisualCronFrequency.monthly)
          ..setVisualMonthlyMode(isLastDayOfMonth: true);
        expect(
          harness.recurringBillsCubit.state.form.cronExpression,
          equals('0 30 9 L * ?'),
        );
        final List<String> monthlyLastPreviews =
            harness.recurringBillsCubit.previewCurrentFormNextExecutions();
        expect(
          monthlyLastPreviews,
          equals(<String>[
            '2026-02-28 09:30:00',
            '2026-03-31 09:30:00',
            '2026-04-30 09:30:00',
            '2026-05-31 09:30:00',
          ]),
        );

        // ④ 每年：选择 31 日后切换到 2 月自动钳制为 29 日 -> "0 30 9 29 2 ?" 且精确推算至闰年 2028-02-29
        harness.recurringBillsCubit
          ..selectVisualFrequency(VisualCronFrequency.yearly)
          ..setVisualYearlyMonthAndDay(month: 1, dayOfMonth: 31)
          ..setVisualYearlyMonthAndDay(month: 2);
        expect(
          harness.recurringBillsCubit.state.form.cronExpression,
          equals('0 30 9 29 2 ?'),
        );
        final List<String> leapPreviews = harness.recurringBillsCubit
            .previewCurrentFormNextExecutions(count: 1);
        expect(leapPreviews.single, equals('2028-02-29 09:30:00'));

        // 3. 切换为周期转账 (billType == 3) 并提交 POST /addRule：断言 billRequest 为嵌套 Map 且 categoryAmountPair 严格等于 []！
        harness.recurringBillsCubit
          ..selectVisualFrequency(VisualCronFrequency.monthly)
          ..setVisualMonthlyMode(dayOfMonth: 10, isLastDayOfMonth: false)
          ..updateRuleAndTemplateFields(
            billType: 3,
            ruleName: '每月10日房贷专户自动划转',
            billTitle: '工资卡转房贷卡',
            billAmountText: '3500.00',
            accountId: 101,
            toAccountId: 102,
          );
        await tester.pump();

        harness.recordedCalls.clear();
        await tester.runAsync(
          () => harness.recurringBillsCubit.submitRuleForm(),
        );
        await tester.pump();

        final _RecordedM5WireCall addRuleCall =
            harness.recordedCalls.firstWhere(
          (_RecordedM5WireCall c) =>
              c.method == 'POST' &&
              c.path == '/fortune/recurring/bill/addRule',
        );
        final Map<String, Object?> wireBody = addRuleCall.jsonBody!;
        expect(wireBody['billRequest'], isA<Map<String, Object?>>());
        final Map<String, Object?> wireBillReq =
            wireBody['billRequest']! as Map<String, Object?>;
        expect(wireBillReq['billType'], equals(3));
        expect(wireBillReq['accountId'], equals(101));
        expect(wireBillReq['toAccountId'], equals(102));
        expect(wireBillReq.containsKey('categoryAmountPair'), isTrue);
        expect(
          wireBillReq['categoryAmountPair'],
          equals(const <Object?>[]),
          reason: '周期转账 categoryAmountPair 必须恒为严格空数组 []',
        );
      },
    );

    testWidgets(
      'G-M5-02 (5) 非分页 getLogByRuleId 三状态 (1/2/3) + #billId 穿透、删除二次确认、hideAmounts 模板输入框 .value 零泄漏与五姿态壳挂载零溢出',
      (WidgetTester tester) async {
        final SemanticsHandle semHandle = tester.ensureSemantics();
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(360, 780);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final _M5P1TlsHarness harness = (await tester.runAsync<_M5P1TlsHarness>(
          _M5P1TlsHarness.start,
        ))!;
        addTearDown(() => tester.runAsync(harness.dispose));

        await tester.runAsync(() => harness.goodsKeeperCubit.loadWorkspace());
        await tester.runAsync(() => harness.recurringBillsCubit.loadWorkspace());
        final FortuneRecurringBillRuleVo rule88 = harness
            .recurringBillsCubit.state.rules
            .firstWhere((FortuneRecurringBillRuleVo r) => r.ruleId == 88);

        // 打开执行日志（必须为非分页请求，0 个 pageNum/pageSize 参数，精确渲染 1/2/3 三状态）
        harness.recordedCalls.clear();
        await tester.runAsync(
          () => harness.recurringBillsCubit.openLogsForRule(rule88),
        );
        final _RecordedM5WireCall logCall = harness.recordedCalls.singleWhere(
          (_RecordedM5WireCall c) =>
              c.method == 'GET' &&
              c.path == '/fortune/recurring/bill/201/88/getLogByRuleId',
        );
        expect(logCall.queryParameters.containsKey('pageNum'), isFalse);
        expect(logCall.queryParameters.containsKey('pageSize'), isFalse);
        expect(harness.recurringBillsCubit.state.activeRuleLogs.length, 3);

        // 同时打开 rule88 编辑向导（预填模板金额 8456.78）并开启 hideAmounts + 360x780 @ 3.0x 字阶
        harness.recurringBillsCubit.openEditRuleWizard(rule88);
        harness.amountMaskCubit.setHideAmounts(true);

        await tester.pumpWidget(
          _buildTestHost(
            harness: harness,
            scaleOverride: HigTypographyScale.ax3x,
            child: RecurringBillsScreen(cubit: harness.recurringBillsCubit),
          ),
        );
        await tester.pump();
        expect(
          tester.takeException(),
          isNull,
          reason: '周期记账页在 360x780 @ 3.0x 下必须零溢出',
        );

        // 验证三状态消费级自然徽标存在（零裸露枚举数字、零「已跳过」等臆造第 4 状态）与 #98765 入账流水穿透协调器信号
        expect(find.text('执行中'), findsWidgets);
        expect(find.text('成功'), findsWidgets);
        expect(find.text('失败'), findsWidgets);
        expect(find.textContaining('已跳过'), findsNothing);

        harness.recurringBillsCubit.penetrateToLoggedBill(98765);
        expect(
          harness.coordinationCubit.state.pendingNavigationIntent?.focusBillId,
          equals(98765),
        );

        // 扫描全树断言模板金额 8456.78 / 1920.55 / 260.00 在 EditableText.value、Text、Semantics 中 0 泄漏
        final List<String> exposed = _collectAllExposedTextsAndSemantics(tester);
        for (final String secret in <String>[
          '8456.78',
          '8,456.78',
          '1920.55',
          '1,920.55',
          '260.00',
        ]) {
          for (final String entry in exposed) {
            expect(
              entry.contains(secret),
              isFalse,
              reason: 'hideAmounts=true 下检出周期模板金额泄漏 [$secret] 于 [$entry]',
            );
          }
        }

        // 删除规则 #92 绯红二次确认闭环 -> DELETE /fortune/recurring/bill/201/92/removeRule
        harness.recurringBillsCubit.requestDeleteRuleConfirm(92);
        await tester.runAsync(
          () => harness.recurringBillsCubit.confirmDeleteRule(92),
        );
        expect(harness.rulesById.containsKey(92), isFalse);

        // 验证 AdaptivePostureShell 顶栏入口与资产第三分段（归物资产 + 周期记账）在 360x780 @ 3.0x 下真实切换零异常
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<ActiveScopeCubit>.value(
                value: harness.activeScopeCubit,
              ),
              BlocProvider<ReceiptOwnerCubit>(
                create: (_) => ReceiptOwnerCubit(),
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
            ],
            child: MaterialApp(
              locale: const Locale('zh'),
              theme: buildFortuneThemeData(
                brightness: Brightness.light,
              ),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              builder: (BuildContext context, Widget? child) {
                final MediaQueryData mq = MediaQuery.of(context);
                return MediaQuery(
                  data: mq.copyWith(
                    textScaler: HigTypographyScale.ax3x,
                  ),
                  child: child ?? const SizedBox.shrink(),
                );
              },
              home: AdaptivePostureShell(
                goodsKeeperCubit: harness.goodsKeeperCubit,
                recurringBillsCubit: harness.recurringBillsCubit,
                initialNavIndex: 2,
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);

        // 验证资产页第 3 分段「归物资产」胶囊在 360x780 @ 3.0x 下真实点击切换零异常
        final Finder goodsSegFinder = find.byKey(
          const ValueKey<String>('assets_tab_segment_goods'),
        );
        await tester.ensureVisible(goodsSegFinder);
        await tester.pump();
        await tester.tap(goodsSegFinder);
        await tester.pump();
        expect(find.byType(GoodsKeeperScreen), findsOneWidget);
        expect(tester.takeException(), isNull);

        final AdaptivePostureShellState shellState =
            tester.state<AdaptivePostureShellState>(
          find.byType(AdaptivePostureShell),
        );
        shellState.showSecondarySubView(
          ShellSecondarySubView.goodsKeeperCenter,
        );
        await tester.pump();
        expect(find.byType(GoodsKeeperScreen), findsOneWidget);
        expect(tester.takeException(), isNull);

        shellState.showSecondarySubView(
          ShellSecondarySubView.recurringBillsCenter,
        );
        await tester.pump();
        expect(find.byType(RecurringBillsScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
        semHandle.dispose();
      },
    );
  });
}

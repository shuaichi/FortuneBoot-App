import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/crypto/sha256_fingerprint.dart';
import 'package:fortuneboot/core/errors/fortune_failure.dart';
import 'package:fortuneboot/core/network/dio_platform_adapter_stub.dart'
    if (dart.library.js_interop) 'package:fortuneboot/core/network/dio_platform_adapter_web.dart'
    if (dart.library.io) 'package:fortuneboot/core/network/dio_platform_adapter_io.dart'
    as platform_dio_adapter;
import 'package:fortuneboot/core/network/https_only_endpoint_guard.dart';
import 'package:fortuneboot/core/network/trusted_cert_fingerprint_store.dart';
import 'package:meta/meta.dart';

/// 已钉扎节点证书突变或中间人顶替阻断异常（错误分类固定为 `tls_mitm`，握手期熔断，0 HTTP 字节发出）。
class TlsPinMismatchException implements Exception {
  const TlsPinMismatchException({
    required this.originId,
    required this.expectedSha256,
    required this.actualSha256,
  });

  static const String classification = 'tls_mitm';

  final String originId;
  final String expectedSha256;
  final String? actualSha256;

  String get securityCode => classification;

  NetworkSecurityFailure toFailure() => NetworkSecurityFailure(
        securityCode: classification,
        message: 'TLS 证书钉扎不匹配 ($originId): 期望 $expectedSha256, 实际 $actualSha256',
      );

  @override
  String toString() =>
      'TlsPinMismatchException[$classification]($originId: '
      'expected=$expectedSha256, actual=$actualSha256)';
}

/// 未钉扎节点遇到自签或非系统受信 CA 证书阻断异常（引导进入 Stage 0 零字节取证配对）。
class UntrustedSelfSignedCertException implements Exception {
  const UntrustedSelfSignedCertException({
    required this.originId,
    this.observedSha256,
    this.subject,
  });

  static const String classification = 'untrusted_self_signed_cert';

  final String originId;
  final String? observedSha256;
  final String? subject;

  @override
  String toString() =>
      'UntrustedSelfSignedCertException($originId, observedSha256=$observedSha256)';
}

/// Stage 0 零业务字节纯 TLS 握手取证快照（供用户在 UI 层与服务端 `M0-S8` 指纹进行 256-bit 比对）。
@immutable
class Stage0TlsProbeResult extends Equatable {
  const Stage0TlsProbeResult({
    required this.origin,
    required this.sha256Fingerprint,
    required this.subject,
    required this.issuer,
    required this.startValidityUtc,
    required this.endValidityUtc,
  });

  final ServerOriginKey origin;
  final String sha256Fingerprint;
  final String subject;
  final String issuer;
  final DateTime startValidityUtc;
  final DateTime endValidityUtc;

  /// 只读 8 位大写视觉辅助尾码（`TLS-OOB-8`）。
  String get readOnlyOob8Suffix =>
      const Sha256Fingerprint().extractReadOnlyOob8Suffix(sha256Fingerprint);

  @override
  List<Object?> get props => <Object?>[
        origin,
        sha256Fingerprint,
        subject,
        issuer,
        startValidityUtc,
        endValidityUtc,
      ];
}

/// Stage 1 四个匿名引导端点探测聚合快照（仅在已钉扎或合法公网 CA 信道上采集）。
@immutable
class Stage1BootstrapConfigSnapshot extends Equatable {
  const Stage1BootstrapConfigSnapshot({
    required this.apiVersion,
    required this.isCaptchaOn,
    required this.registerEnabled,
    required this.passwordRsaTransportSupported,
    required this.serverTimezone,
    required this.icpRecordText,
    required this.rsaPublicKeyBase64,
  });

  final String apiVersion;
  final bool isCaptchaOn;
  final bool registerEnabled;

  /// 服务端 `M0-S2` `/getConfig` 返回的注册与改密 RSA 传输能力位（旧服务端缺失时为 `null` 或 `false`）。
  final bool? passwordRsaTransportSupported;
  final String serverTimezone;
  final String icpRecordText;
  final String rsaPublicKeyBase64;

  @override
  List<Object?> get props => <Object?>[
        apiVersion,
        isCaptchaOn,
        registerEnabled,
        passwordRsaTransportSupported,
        serverTimezone,
        icpRecordText,
        rsaPublicKeyBase64,
      ];
}

/// 反 DNS 重绑定 + 零重定向 + 两阶段 256-bit 自签 TLS 指纹强校信道工厂
/// （严格对齐《卷 C-01 §1.3 / UML 图 5 / 图 7A》及门禁 `G-M1-04`）。
class TofuTlsHttpClientFactory {
  TofuTlsHttpClientFactory({
    required TrustedCertFingerprintStore pinStore,
    HttpsOnlyEndpointGuard endpointGuard = const HttpsOnlyEndpointGuard(),
    TlsPinOutOfBandParser outOfBandParser = const TlsPinOutOfBandParser(),
    DnsLookupFn? dnsLookup,
    SecurityContext? baseSecurityContext,
    this.connectTimeout = const Duration(seconds: 10),
  })  : _pinStore = pinStore,
        _guard = endpointGuard,
        _oobParser = outOfBandParser,
        _dnsLookup = dnsLookup,
        _baseSecurityContext = baseSecurityContext;

  final TrustedCertFingerprintStore _pinStore;
  final HttpsOnlyEndpointGuard _guard;
  final TlsPinOutOfBandParser _oobParser;
  final DnsLookupFn? _dnsLookup;
  final SecurityContext? _baseSecurityContext;
  final Duration connectTimeout;

  TrustedCertFingerprintStore get pinStore => _pinStore;
  HttpsOnlyEndpointGuard get endpointGuard => _guard;

  /// 创建启用反 DNS 重绑定单次解析直连、环境变量代理隔离与双向证书钉扎强校验的 `HttpClient`。
  HttpClient createHttpClient() {
    final HttpClient client = HttpClient(context: _baseSecurityContext)
      ..connectionTimeout = connectTimeout
      // 强制直连：屏蔽未受控环境变量 HTTP_PROXY 劫持钉扎信道
      ..findProxy = ((Uri _) => 'DIRECT');

    client.connectionFactory = (
      Uri uri,
      String? proxyHost,
      int? proxyPort,
    ) async {
      // 1. 静态 URL 与变形 IPv4 / 元数据网段发包前零字节校验
      _guard.validateUri(uri);
      if (proxyHost != null) {
        throw const EndpointSecurityException(
          reason: EndpointBlockReason.blockedMalformedEndpoint,
          message: '受钉扎 HTTPS 信道严禁通过外部明文代理中转',
        );
      }

      Socket? pendingRawSocket;
      SecureSocket? pendingSecureSocket;
      bool cancelled = false;

      final Future<Socket> secureSocketFuture = () async {
        // 2. 单次解析全部 A/AAAA 记录并全量校验（任一污染记录在 Socket.connect 前整体熔断）
        final List<InternetAddress> validatedIps =
            await _guard.resolveAndValidateAllIps(
          uri,
          dnsLookup: _dnsLookup,
        );
        final InternetAddress targetIp = validatedIps.first;
        final int effectivePort = uri.hasPort && uri.port > 0
            ? uri.port
            : (uri.scheme.toLowerCase() == 'http' ? 80 : 443);
        final ServerOriginKey originKey = ServerOriginKey.fromValidatedUri(
          uri,
          endpointGuard: _guard,
        );

        // 3. 直接使用已校验 IP 对象发起原始 TCP 连接（消除底层二次 DNS 解析 TOCTOU 重绑定窗口！）
        final Socket rawSocket = await Socket.connect(
          targetIp,
          effectivePort,
          timeout: connectTimeout,
        );
        pendingRawSocket = rawSocket;
        if (cancelled) {
          rawSocket.destroy();
          // 【UI-P9A 防误报】dart:_http _ConnectionTarget.close 在调用 task.cancel() 后执行
          // task.socket.then((s) => s.destroy()) 且未挂载 onError，若此处抛异常将导致关闭后未捕获 Zone 崩溃。
          return await Completer<Socket>().future;
        }

        // 4. 建连后二次复核实际对端 remoteAddress
        try {
          _guard.assertIpAddressSafe(
            rawSocket.remoteAddress,
            contextLabel: 'remoteAddress(${rawSocket.remoteAddress.address})',
          );
        } on Object {
          rawSocket.destroy();
          if (cancelled) {
            return await Completer<Socket>().future;
          }
          rethrow;
        }

        // 4.5 仅在显式开启 Debug 本机回环明文 HTTP 联调且通过 _guard 校验时跳过 TLS 升级
        if (uri.scheme.toLowerCase() == 'http') {
          if (!_guard.isAllowedDebugLoopbackHttpUri(uri)) {
            rawSocket.destroy();
            throw EndpointSecurityException(
              reason: EndpointBlockReason.blockedPlaintextHttp,
              message: '未启用 Debug 本机回环 HTTP 联调，已熔断明文连接',
              offendingInput: uri.toString(),
            );
          }
          return rawSocket;
        }

        // 5. 读取当前源的 256-bit 钉扎记录并升级 TLS（保留原始域名 SNI）
        final PinnedCertRecord? pinnedRecord =
            await _pinStore.readPin(originKey);
        final String? expectedPin = pinnedRecord?.sha256Fingerprint;
        final String sniHost = originKey.normalizedHost;

        String? callbackObservedSha256;
        String? callbackObservedSubject;

        try {
          // 【工程约束 / 防误报】已钉扎节点在未显式注入 _baseSecurityContext 时使用独立空根 SecurityContext()：
          // 1. 零磁盘系统根证书加载开销，且强制所有已钉扎连接（含公网 CA 证书钉扎与自签证书钉扎）逐连接完整校验对端叶证书 256-bit 指纹；
          // 2. 隔离全局默认 SecurityContext 的 TLS 1.3 PSK Session Ticket 缓存，根绝会话复用跳过 Certificate 报文导致
          //    secureSocket.peerCertificate 与 callbackObservedSha256 双双为 null 而误报 TlsPinMismatchException(actual=null)。
          final SecurityContext? effectiveContext = expectedPin != null
              ? (_baseSecurityContext ?? SecurityContext())
              : _baseSecurityContext;
          final SecureSocket secureSocket = await SecureSocket.secure(
            rawSocket,
            host: sniHost,
            context: effectiveContext,
            onBadCertificate: (X509Certificate cert) {
              final String actualHex = _computeCertDerSha256(cert);
              callbackObservedSha256 = actualHex;
              callbackObservedSubject = cert.subject;
              if (expectedPin != null) {
                return actualHex == expectedPin;
              }
              return false;
            },
          );
          pendingSecureSocket = secureSocket;

          if (cancelled) {
            secureSocket.destroy();
            return await Completer<Socket>().future;
          }

          // 6. 双向钉扎后置强校验：即便对端伪造或替换为受信任 CA 的另一张证书（未触发 onBadCertificate），
          //    只要与已钉扎的 256-bit 指纹不一致，立即销毁连接并在 0 HTTP 字节发出前抛 TlsPinMismatchException！
          if (expectedPin != null) {
            final X509Certificate? peerCert = secureSocket.peerCertificate;
            final String? peerHex =
                peerCert == null ? null : _computeCertDerSha256(peerCert);
            final String? verifiedHex = peerHex ?? callbackObservedSha256;
            if (verifiedHex == null || verifiedHex != expectedPin) {
              secureSocket.destroy();
              throw TlsPinMismatchException(
                originId: originKey.originId,
                expectedSha256: expectedPin,
                actualSha256: verifiedHex,
              );
            }
          }

          return secureSocket;
        } on TlsPinMismatchException {
          rawSocket.destroy();
          rethrow;
        } on HandshakeException {
          rawSocket.destroy();
          // 【工程约束 / 防误报】4G 蜂窝弱网、NAT 超时或反向代理在 TLS ServerHello/Certificate 到达前直接 RST/EOF 断连时，
          // 底层同样抛出 HandshakeException，但此时尚未收到任何对端证书（callbackObservedSha256 == null）；
          // 必须原样重抛 HandshakeException 交由网络层按普通连接中断提示重试，严禁误判为 tls_mitm 证书篡改告警！
          // 当真实发生证书不匹配（如对端出示未授权 Cert B）时，onBadCertificate 必然先执行并记录非空 callbackObservedSha256。
          if (callbackObservedSha256 == null) {
            rethrow;
          }
          if (expectedPin != null) {
            throw TlsPinMismatchException(
              originId: originKey.originId,
              expectedSha256: expectedPin,
              actualSha256: callbackObservedSha256,
            );
          }
          throw UntrustedSelfSignedCertException(
            originId: originKey.originId,
            observedSha256: callbackObservedSha256,
            subject: callbackObservedSubject,
          );
        } on Object {
          rawSocket.destroy();
          rethrow;
        }
      }();

      // 防止同步/同微任务拒绝的 Future 在移交 dart:_http 挂载监听前触发 Zone 未捕获误报；
      // ConnectionTask.fromSocket 仍会向调用方原样传播全部安全阻断与握手异常。
      secureSocketFuture.ignore();

      return ConnectionTask.fromSocket(
        secureSocketFuture,
        () {
          cancelled = true;
          pendingSecureSocket?.destroy();
          pendingRawSocket?.destroy();
        },
      );
    };

    return client;
  }

  /// 创建供 `Dio` 使用的适配器（条件导入：`dart.library.js_interop` -> `BrowserHttpClientAdapter`；`dart.library.io` -> `IOHttpClientAdapter`）。
  HttpClientAdapter createDioAdapter() {
    return platform_dio_adapter.createPlatformDioAdapter(createHttpClient);
  }

  /// Stage 0（两阶段零业务字节预取证）：
  /// 仅建立纯 TLS 握手提取对端 `X509Certificate.der` 计算完整 64 位 `SHA-256` 指纹，随即立即关闭连接。
  /// **铁律：全程写入 0 字节应用层 HTTP 数据（不发任何请求行、Header 或探针报文）！**
  Future<Stage0TlsProbeResult> probeStage0Certificate(
    Uri serverUri, {
    String apiPrefix = '',
  }) async {
    _guard.validateUri(serverUri);
    final ServerOriginKey origin = ServerOriginKey.fromValidatedUri(
      serverUri,
      apiPrefix: apiPrefix,
      endpointGuard: _guard,
    );
    final List<InternetAddress> validatedIps =
        await _guard.resolveAndValidateAllIps(
      serverUri,
      dnsLookup: _dnsLookup,
    );

    final Socket rawSocket = await Socket.connect(
      validatedIps.first,
      origin.effectivePort,
      timeout: connectTimeout,
    );

    try {
      _guard.assertIpAddressSafe(rawSocket.remoteAddress);
      X509Certificate? capturedInCallback;

      // Stage 0 唯一目的为采集对端 X.509 DER 证书摘要以供用户带外 256-bit 核验，严禁写入任何字节！
      final SecureSocket secureSocket = await SecureSocket.secure(
        rawSocket,
        host: origin.normalizedHost,
        context: SecurityContext(),
        onBadCertificate: (X509Certificate cert) {
          capturedInCallback = cert;
          return true;
        },
      );

      final X509Certificate? peerCert =
          secureSocket.peerCertificate ?? capturedInCallback;
      // 立即优雅关闭 TLS 会话，0 字节应用层写入！
      await secureSocket.close();
      secureSocket.destroy();

      if (peerCert == null) {
        throw StateError('Stage 0 TLS 握手未获取到服务端 X.509 证书: ${origin.originId}');
      }

      final String sha256Hex = _computeCertDerSha256(peerCert);
      return Stage0TlsProbeResult(
        origin: origin,
        sha256Fingerprint: sha256Hex,
        subject: peerCert.subject,
        issuer: peerCert.issuer,
        startValidityUtc: peerCert.startValidity.toUtc(),
        endValidityUtc: peerCert.endValidity.toUtc(),
      );
    } finally {
      rawSocket.destroy();
    }
  }

  /// 校验用户扫码（`fortuneboot-pin://pair?...`）或粘贴的完整 64 位指纹与 Stage 0 实测指纹一致，
  /// 通过后原子持久化至 `TrustedCertFingerprintStore` 并逐字节回读确认。
  Future<PinnedCertRecord> verifyOutOfBandAndCommitInitialPin({
    required Stage0TlsProbeResult stage0Probe,
    required String userOutOfBandInput,
  }) async {
    final ParsedTlsPinPairingCode parsed =
        _oobParser.parse(userOutOfBandInput);

    if (parsed.port != null && parsed.port != stage0Probe.origin.effectivePort) {
      throw InvalidTlsPinFormatException(
        '配对码端口 (${parsed.port}) 与当前连接端口 (${stage0Probe.origin.effectivePort}) 不一致',
        rawInput: userOutOfBandInput,
      );
    }
    if (parsed.host != null &&
        HttpsOnlyEndpointGuard.stripBracketsAndLower(parsed.host!) !=
            stage0Probe.origin.normalizedHost) {
      throw InvalidTlsPinFormatException(
        '配对码主机 (${parsed.host}) 与当前连接主机 (${stage0Probe.origin.normalizedHost}) 不一致',
        rawInput: userOutOfBandInput,
      );
    }

    if (parsed.sha256Fingerprint != stage0Probe.sha256Fingerprint) {
      throw TlsPinMismatchException(
        originId: stage0Probe.origin.originId,
        expectedSha256: parsed.sha256Fingerprint,
        actualSha256: stage0Probe.sha256Fingerprint,
      );
    }

    return await _pinStore.savePinAndVerifyReadback(
      origin: stage0Probe.origin,
      sha256Fingerprint: parsed.sha256Fingerprint,
      subjectCommonName: stage0Probe.subject,
      certNotAfterUtcIso: stage0Probe.endValidityUtc.toIso8601String(),
    );
  }

  /// Stage 1（受认证 HTTPS 信道四步匿名引导探针）：
  /// 仅在完成 256-bit 指纹钉扎（或公网合法 CA 校验）后依次匿名探测
  /// `GET /getApiVersion`、`GET /getConfig`、`GET /getIcp`、`GET /getRsaPublicKey`。
  Future<Stage1BootstrapConfigSnapshot> runStage1BootstrapProbes({
    required ServerOriginKey origin,
  }) async {
    final Dio bootstrapDio = Dio(
      BaseOptions(
        baseUrl: origin.baseUri.toString(),
        connectTimeout: connectTimeout,
        receiveTimeout: connectTimeout,
        followRedirects: false,
        maxRedirects: 0,
        responseType: ResponseType.plain,
        validateStatus: (int? status) =>
            status != null && status >= 200 && status < 300,
      ),
    )..httpClientAdapter = createDioAdapter();

    try {
      final Map<String, Object?> versionDto =
          await _fetchAnonymousDto(bootstrapDio, '/getApiVersion');
      final Map<String, Object?> configDto =
          await _fetchAnonymousDto(bootstrapDio, '/getConfig');
      final Map<String, Object?> icpDto =
          await _fetchAnonymousDto(bootstrapDio, '/getIcp');
      final Map<String, Object?> rsaDto =
          await _fetchAnonymousDto(bootstrapDio, '/getRsaPublicKey');

      final String apiVersion = _extractStringData(versionDto);
      final String icpText = _extractStringData(icpDto);
      final String rsaPublicKey = _extractStringData(rsaDto);

      final Object? configDataRaw = configDto['data'];
      final Map<String, Object?> configMap = configDataRaw is Map
          ? configDataRaw.map(
              (Object? k, Object? v) =>
                  MapEntry<String, Object?>(k.toString(), v),
            )
          : const <String, Object?>{};

      final bool isCaptchaOn = configMap['isCaptchaOn'] == true ||
          configMap['captchaEnabled'] == true;
      final bool registerEnabled = configMap['registerEnabled'] != false;
      final Object? rsaSupportedRaw =
          configMap['passwordRsaTransportSupported'];
      final bool? passwordRsaSupported =
          rsaSupportedRaw is bool ? rsaSupportedRaw : null;
      final String timezone =
          (configMap['serverTimezone']?.toString().trim().isNotEmpty ?? false)
              ? configMap['serverTimezone']!.toString().trim()
              : 'Asia/Shanghai';

      return Stage1BootstrapConfigSnapshot(
        apiVersion: apiVersion,
        isCaptchaOn: isCaptchaOn,
        registerEnabled: registerEnabled,
        passwordRsaTransportSupported: passwordRsaSupported,
        serverTimezone: timezone,
        icpRecordText: icpText,
        rsaPublicKeyBase64: rsaPublicKey,
      );
    } on DioException catch (e) {
      final Object? inner = e.error;
      if (inner is EndpointSecurityException) {
        throw inner;
      }
      if (inner is TlsPinMismatchException) {
        throw inner;
      }
      if (inner is UntrustedSelfSignedCertException) {
        throw inner;
      }
      rethrow;
    } finally {
      bootstrapDio.close(force: true);
    }
  }

  Future<Map<String, Object?>> _fetchAnonymousDto(
    Dio dio,
    String path,
  ) async {
    final Response<String> resp = await dio.get<String>(
      path,
      options: Options(
        headers: const <String, Object?>{},
        followRedirects: false,
        maxRedirects: 0,
      ),
    );
    final String body = resp.data ?? '';
    final Object? decoded = jsonDecode(body);
    if (decoded is! Map) {
      throw FormatException('Stage 1 引导探针 $path 返回非 JSON 对象响应');
    }
    final Map<String, Object?> dto = decoded.map(
      (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
    );
    final int code = (dto['code'] as num?)?.toInt() ?? -1;
    if (code != FortuneBizCodes.success) {
      throw StateError(
        'Stage 1 引导探针 $path 返回非 0 业务码: code=$code, msg=${dto['msg']}',
      );
    }
    return dto;
  }

  static String _extractStringData(Map<String, Object?> dto) {
    final Object? data = dto['data'];
    if (data == null) {
      return '';
    }
    if (data is String) {
      return data.trim();
    }
    if (data is Map) {
      final Object? nested =
          data['version'] ?? data['apiVersion'] ?? data['icp'] ?? data['key'];
      return nested?.toString().trim() ?? jsonEncode(data);
    }
    return data.toString().trim();
  }

  static String _computeCertDerSha256(X509Certificate cert) {
    return const Sha256Fingerprint()
        .computeLowerHex(Uint8List.fromList(cert.der));
  }
}

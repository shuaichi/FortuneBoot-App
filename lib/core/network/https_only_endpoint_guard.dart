import 'dart:io';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/errors/fortune_failure.dart';
import 'package:meta/meta.dart';

/// 编译期非生产/非性能剖析构建常量（`Release` 与 `Profile` 生产包中恒为编译期常量 `false`，确保生产包零明文回退！）。
const bool kIsNonReleaseDebugBuild = !(bool.fromEnvironment('dart.vm.product') ||
    bool.fromEnvironment('dart.vm.profile'));

/// 纯 Dart 编译期 Web 运行时检测常量（零 `package:flutter/...` 依赖，严守 `L4B` 纯净边界）。
const bool kIsWebRuntime = bool.fromEnvironment('dart.library.js_interop');

/// 可注入 DNS 域名解析函数签名（单测可注入混合污染记录验证反 DNS 重绑定熔断）。
typedef DnsLookupFn = Future<List<InternetAddress>> Function(String host);

/// 端点安全拦截拒绝码枚举（严格对齐《卷 C-01 §1.3》与门禁 `G-M1-04`）。
enum EndpointBlockReason {
  /// 一切非 `https` 明文协议（含公网、RFC1918、Tailscale、ULA、`.local` 与默认守卫下的 `http://127.0.0.1`）。
  blockedPlaintextHttp('BLOCKED_PLAINTEXT_HTTP'),

  /// 全协议阻断云元数据与链路本地网段（`169.254.0.0/16`、`::ffff:169.254/112`、`fe80::/10`、`fd00:ec2::/64` 及变形 IPv4）。
  blockedMetadataSsrf('BLOCKED_METADATA_SSRF'),

  /// 空主机、含 `userInfo` 钓鱼凭证或非法端口。
  blockedMalformedEndpoint('BLOCKED_MALFORMED_ENDPOINT');

  const EndpointBlockReason(this.securityCode);

  final String securityCode;
}

/// 端点安全前置阻断异常（发首字节前零报文熔断）。
class EndpointSecurityException implements Exception {
  const EndpointSecurityException({
    required this.reason,
    required this.message,
    this.offendingInput,
  });

  final EndpointBlockReason reason;
  final String message;
  final String? offendingInput;

  String get securityCode => reason.securityCode;

  NetworkSecurityFailure toFailure() => NetworkSecurityFailure(
        securityCode: securityCode,
        message: message,
      );

  @override
  String toString() =>
      'EndpointSecurityException($securityCode): $message '
      '${offendingInput == null ? "" : "[input=$offendingInput]"}';
}

/// 规范化服务端源标识值对象（统一 `<host>:<effectivePort>`、`scheme` 与 `apiPrefix`）。
@immutable
class ServerOriginKey extends Equatable {
  const ServerOriginKey._({
    required this.normalizedHost,
    required this.effectivePort,
    required this.apiPrefix,
    this.scheme = 'https',
  });

  factory ServerOriginKey.fromValidatedUri(
    Uri uri, {
    String apiPrefix = '',
    HttpsOnlyEndpointGuard endpointGuard = const HttpsOnlyEndpointGuard(),
  }) {
    endpointGuard.validateUri(uri);
    final String scheme = uri.scheme.trim().toLowerCase();
    final String cleanHost = HttpsOnlyEndpointGuard.stripBracketsAndLower(
      uri.host,
    );
    final int defaultPort = scheme == 'http' ? 80 : 443;
    final int port = uri.hasPort && uri.port > 0 ? uri.port : defaultPort;
    return ServerOriginKey._(
      scheme: scheme,
      normalizedHost: cleanHost,
      effectivePort: port,
      apiPrefix: normalizeApiPrefix(apiPrefix),
    );
  }

  factory ServerOriginKey.fromHostPort({
    required String host,
    int port = 443,
    String apiPrefix = '',
    String scheme = 'https',
    HttpsOnlyEndpointGuard endpointGuard = const HttpsOnlyEndpointGuard(),
  }) {
    final String normalizedScheme = scheme.trim().toLowerCase();
    final String cleanHost = HttpsOnlyEndpointGuard.stripBracketsAndLower(host);
    final String uriHost =
        cleanHost.contains(':') ? '[$cleanHost]' : cleanHost;
    final Uri probe = Uri.parse('$normalizedScheme://$uriHost:$port/');
    return ServerOriginKey.fromValidatedUri(
      probe,
      apiPrefix: apiPrefix,
      endpointGuard: endpointGuard,
    );
  }

  /// 协议方案（生产与默认门禁下恒为 `https`，仅非 Release/Profile 且显式开启本机回环联调时允许回环 `http`）。
  final String scheme;

  /// 小写规范主机名（IPv6 字面量不含方括号，例如 `::1` 或 `ledger.example.com`）。
  final String normalizedHost;

  /// 生效端口（HTTPS 默认 `443`，Debug 回环 HTTP 默认 `80`）。
  final int effectivePort;

  /// 规范化路由前缀（`''` 或 `'/prod-api'`，无尾斜杠）。
  final String apiPrefix;

  /// 证书钉扎与会话隔离唯一主键（如 `127.0.0.1:8443`、`[::1]:8443`、`nas.example.com:443`）。
  String get originId => normalizedHost.contains(':')
      ? '[$normalizedHost]:$effectivePort'
      : '$normalizedHost:$effectivePort';

  String get uriHost =>
      normalizedHost.contains(':') ? '[$normalizedHost]' : normalizedHost;

  /// 规范化源地址（不含 `apiPrefix`，如 `https://nas.example.com:8443` 或显式 Debug 回环下的 `http://localhost:8080`）。
  String get originUrl => '$scheme://$uriHost:$effectivePort';

  Uri get baseUri => Uri.parse('$scheme://$uriHost:$effectivePort$apiPrefix');

  Uri buildEndpointUri(
    String endpointPath, {
    Map<String, String>? queryParameters,
  }) {
    final String cleanPath = endpointPath.startsWith('/')
        ? endpointPath
        : '/$endpointPath';
    final Uri built = Uri.parse(
      '$scheme://$uriHost:$effectivePort$apiPrefix$cleanPath',
    );
    if (queryParameters == null || queryParameters.isEmpty) {
      return built;
    }
    return built.replace(queryParameters: queryParameters);
  }

  String get logoutUrl => buildEndpointUri('/logout').toString();

  static String normalizeApiPrefix(String rawPrefix) {
    final String trimmed = rawPrefix.trim();
    if (trimmed.isEmpty || trimmed == '/') {
      return '';
    }
    String res = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    while (res.length > 1 && res.endsWith('/')) {
      res = res.substring(0, res.length - 1);
    }
    return res;
  }

  @override
  List<Object?> get props =>
      <Object?>[scheme, normalizedHost, effectivePort, apiPrefix];
}

/// 全场景强制 `AUTHENTICATED_HTTPS` 门禁与反 DNS 重绑定 SSRF 守卫（对齐《卷 C-01 §1.3 & UML 图 5》）。
///
/// 【工程约束 / 防误报】
/// 1. 默认构造 `const HttpsOnlyEndpointGuard()` 严格保持 `allowDebugLoopbackHttp = false`，100% 拦截一切 `http://`（含 `http://127.0.0.1`），确保 `G-M1-04` 零退化；
/// 2. 即便在本地联调入口显式传入 `allowDebugLoopbackHttp: true`，亦受编译期常量 `!(`dart.vm.product || dart.vm.profile`)` 双重硬门控，
///    且仅放行本机回环主机（`localhost` / `127.0.0.1` / `::1`），对 `http://192.168.*`、公网 `http://` 及全部云元数据 SSRF 仍 100% 阻断。
@immutable
class HttpsOnlyEndpointGuard {
  const HttpsOnlyEndpointGuard({
    bool allowDebugLoopbackHttp = false,
  }) : _allowDebugLoopbackHttp = allowDebugLoopbackHttp;

  /// 本地 Debug 联调显式构造（在 Release/Profile 编译产物中仍自动退化为全禁 `false`）。
  const HttpsOnlyEndpointGuard.debugLoopbackEnabled()
      : _allowDebugLoopbackHttp = true;

  final bool _allowDebugLoopbackHttp;

  /// 当前实例在当前编译模式下是否激活本机回环明文 HTTP 联调豁免。
  bool get isDebugLoopbackHttpActive =>
      kIsNonReleaseDebugBuild && _allowDebugLoopbackHttp;

  static final RegExp _canonicalDecimalOctetRegex =
      RegExp(r'^(?:0|[1-9]\d{0,2})$');
  static final RegExp _numericOrHexLabelRegex =
      RegExp(r'^(?:\d+|0[xX][0-9a-fA-F]+)$');

  /// 判断目标 URI 是否为本机回环 `http://`（严格限 `localhost`、`127.0.0.1`、`::1`）。
  static bool isLoopbackHttpUri(Uri uri) {
    if (uri.scheme.trim().toLowerCase() != 'http') {
      return false;
    }
    final String host = _stripIpv6ZoneId(stripBracketsAndLower(uri.host));
    return host == 'localhost' || host == '127.0.0.1' || host == '::1';
  }

  /// 当前守卫实例是否放行该本机回环明文 HTTP URI。
  bool isAllowedDebugLoopbackHttpUri(Uri uri) {
    return isDebugLoopbackHttpActive && isLoopbackHttpUri(uri);
  }

  /// 解析并校验原始 URL 字符串（在 `Uri.parse` 前额外捕获未转义 `%eth0` Zone ID 等畸形元数据地址）。
  Uri parseAndValidateUrl(String rawUrl) {
    final String trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      throw const EndpointSecurityException(
        reason: EndpointBlockReason.blockedMalformedEndpoint,
        message: '请求 URL 不能为空',
      );
    }

    // 兼容识别未进行 %25 转义的 IPv6 Zone ID（如 https://[fe80::1%eth0]/）
    final RegExp unescapedZonePattern = RegExp(
      r'^([a-zA-Z][a-zA-Z0-9+.-]*):\/\/\[([^\]]+)%[^\]]+\](.*)$',
    );
    final RegExpMatch? zoneMatch = unescapedZonePattern.firstMatch(trimmed);
    if (zoneMatch != null) {
      final String rewritten =
          '${zoneMatch.group(1)}://[${zoneMatch.group(2)}]${zoneMatch.group(3)}';
      final Uri parsedRewritten = _tryParseUriOrThrow(rewritten, trimmed);
      validateUri(parsedRewritten);
      return parsedRewritten;
    }

    final Uri uri = _tryParseUriOrThrow(trimmed, trimmed);
    validateUri(uri);
    return uri;
  }

  /// 对 `Uri` 执行发首字节前零报文静态安全核验。
  void validateUri(Uri uri) {
    final String scheme = uri.scheme.trim().toLowerCase();
    if (scheme.isEmpty) {
      throw EndpointSecurityException(
        reason: EndpointBlockReason.blockedMalformedEndpoint,
        message: '缺少协议头: "$uri"',
        offendingInput: uri.toString(),
      );
    }
    if (scheme != 'https' && !isAllowedDebugLoopbackHttpUri(uri)) {
      throw EndpointSecurityException(
        reason: EndpointBlockReason.blockedPlaintextHttp,
        message: '好记 v3.0 全场景硬阻断非 HTTPS 明文连接: "$scheme://"',
        offendingInput: uri.toString(),
      );
    }

    if (uri.userInfo.isNotEmpty) {
      throw EndpointSecurityException(
        reason: EndpointBlockReason.blockedMalformedEndpoint,
        message: '禁止在端点 URL 中携带 userInfo 凭证字段',
        offendingInput: uri.toString(),
      );
    }

    final String rawHost = stripBracketsAndLower(uri.host);
    if (rawHost.isEmpty) {
      throw EndpointSecurityException(
        reason: EndpointBlockReason.blockedMalformedEndpoint,
        message: '端点缺少有效主机名',
        offendingInput: uri.toString(),
      );
    }

    // 校验显式端口合法性（含捕获超界端口导致的 authority 残留）
    if (uri.hasPort && (uri.port <= 0 || uri.port > 65535)) {
      throw EndpointSecurityException(
        reason: EndpointBlockReason.blockedMalformedEndpoint,
        message: '非法端口号: ${uri.port}',
        offendingInput: uri.toString(),
      );
    }
    _assertAuthorityPortWellFormed(uri);

    // 1. IPv6 字面量路径（含剥离 %25eth0 / %eth0 Zone ID 后执行 16 字节二进制网段检查，Web 与原生端同构零死角）
    if (rawHost.contains(':')) {
      final String ipv6WithoutZone = _stripIpv6ZoneId(rawHost);
      if (kIsWebRuntime) {
        final Uint8List? webIpv6Bytes =
            _tryParsePureDartIpv6Bytes(ipv6WithoutZone);
        if (webIpv6Bytes == null) {
          throw EndpointSecurityException(
            reason: EndpointBlockReason.blockedMalformedEndpoint,
            message: '非法 IPv6 主机字面量: "$rawHost"',
            offendingInput: uri.toString(),
          );
        }
        _assertIpv6BytesSafe(
          webIpv6Bytes,
          displayAddress: rawHost,
          contextLabel: uri.toString(),
        );
        return;
      }
      final InternetAddress? parsedIpv6 =
          InternetAddress.tryParse(ipv6WithoutZone);
      if (parsedIpv6 == null ||
          parsedIpv6.type != InternetAddressType.IPv6) {
        throw EndpointSecurityException(
          reason: EndpointBlockReason.blockedMalformedEndpoint,
          message: '非法 IPv6 主机字面量: "$rawHost"',
          offendingInput: uri.toString(),
        );
      }
      assertIpAddressSafe(parsedIpv6, contextLabel: uri.toString());
      return;
    }

    // 2. 非 IPv6 主机：拦截变形数字 IPv4（八进制 0251.x、十六进制 0xa9fea9fe、单大整数 2852039166、缩写点分 169.254.43518）
    final List<String> labels = rawHost.split('.');
    if (labels.any((String l) => l.isEmpty)) {
      throw EndpointSecurityException(
        reason: EndpointBlockReason.blockedMalformedEndpoint,
        message: '非法域名标签结构: "$rawHost"',
        offendingInput: uri.toString(),
      );
    }

    final bool allLabelsNumericOrHex =
        labels.every(_numericOrHexLabelRegex.hasMatch);
    if (allLabelsNumericOrHex) {
      if (!_isCanonicalDecimalIpv4(labels)) {
        throw EndpointSecurityException(
          reason: EndpointBlockReason.blockedMetadataSsrf,
          message: '硬阻断非标准变形数值 IPv4 字面量（防八进制/十六进制/单整数 SSRF 绕过）: "$rawHost"',
          offendingInput: uri.toString(),
        );
      }
      if (kIsWebRuntime) {
        final List<int> octets = labels.map(int.parse).toList(growable: false);
        if (_isBlockedIpv4Bytes(octets[0], octets[1], octets[2], octets[3])) {
          throw EndpointSecurityException(
            reason: EndpointBlockReason.blockedMetadataSsrf,
            message: '硬阻断云元数据/链路本地/未指定 IPv4 地址: $rawHost',
            offendingInput: uri.toString(),
          );
        }
        return;
      }
      final InternetAddress? parsedIpv4 = InternetAddress.tryParse(rawHost);
      if (parsedIpv4 == null) {
        throw EndpointSecurityException(
          reason: EndpointBlockReason.blockedMetadataSsrf,
          message: '无法解析 IPv4 字面量: "$rawHost"',
          offendingInput: uri.toString(),
        );
      }
      assertIpAddressSafe(parsedIpv4, contextLabel: uri.toString());
    }
  }

  /// 执行单次 DNS 解析并校验返回的**全部** `A / AAAA` 候选 IP：
  /// 任一候选记录命中云元数据或链路本地网段（或 Debug 回环 `http://localhost` 被篡改指向非回环 IP），立即在 `Socket.connect` 前整体熔断！
  Future<List<InternetAddress>> resolveAndValidateAllIps(
    Uri uri, {
    DnsLookupFn? dnsLookup,
  }) async {
    validateUri(uri);
    final bool requireLoopbackOnly = uri.scheme.trim().toLowerCase() == 'http';
    final String cleanHost = _stripIpv6ZoneId(stripBracketsAndLower(uri.host));

    final InternetAddress? directLiteral = InternetAddress.tryParse(cleanHost);
    if (directLiteral != null) {
      assertIpAddressSafe(directLiteral, contextLabel: uri.toString());
      if (requireLoopbackOnly && !directLiteral.isLoopback) {
        throw EndpointSecurityException(
          reason: EndpointBlockReason.blockedPlaintextHttp,
          message: 'Debug 明文 HTTP 严格仅允许本机回环地址: ${directLiteral.address}',
          offendingInput: uri.toString(),
        );
      }
      return <InternetAddress>[directLiteral];
    }

    final DnsLookupFn resolver = dnsLookup ?? InternetAddress.lookup;
    final List<InternetAddress> candidates = await resolver(cleanHost);
    if (candidates.isEmpty) {
      throw SocketException('DNS 解析未返回任何 A/AAAA 记录: $cleanHost');
    }

    // 必须全量校验每一条返回记录，严禁挑一条安全 IP 侥幸放行！
    for (final InternetAddress candidate in candidates) {
      assertIpAddressSafe(
        candidate,
        contextLabel: 'DNS($cleanHost -> ${candidate.address})',
      );
      if (requireLoopbackOnly && !candidate.isLoopback) {
        throw EndpointSecurityException(
          reason: EndpointBlockReason.blockedPlaintextHttp,
          message: 'Debug 明文 HTTP 域名 $cleanHost 解析到非回环 IP (${candidate.address})，已硬阻断',
          offendingInput: uri.toString(),
        );
      }
    }
    return List<InternetAddress>.unmodifiable(candidates);
  }

  /// 校验单个 `InternetAddress` 的 4 字节 / 16 字节原始二进制地址未落入云元数据或链路本地禁区。
  void assertIpAddressSafe(
    InternetAddress address, {
    String? contextLabel,
  }) {
    final Uint8List bytes = address.rawAddress;
    if (address.type == InternetAddressType.IPv4 && bytes.length == 4) {
      if (_isBlockedIpv4Bytes(bytes[0], bytes[1], bytes[2], bytes[3])) {
        throw EndpointSecurityException(
          reason: EndpointBlockReason.blockedMetadataSsrf,
          message: '硬阻断云元数据/链路本地/未指定 IPv4 地址: ${address.address}',
          offendingInput: contextLabel ?? address.address,
        );
      }
      return;
    }

    if (address.type == InternetAddressType.IPv6 && bytes.length == 16) {
      _assertIpv6BytesSafe(
        bytes,
        displayAddress: address.address,
        contextLabel: contextLabel ?? address.address,
      );
    }
  }

  static void _assertIpv6BytesSafe(
    Uint8List bytes, {
    required String displayAddress,
    required String contextLabel,
  }) {
    // 1. 未指定全零地址 ::
    final bool allZero = bytes.every((int b) => b == 0);
    if (allZero) {
      throw EndpointSecurityException(
        reason: EndpointBlockReason.blockedMetadataSsrf,
        message: '硬阻断未指定全零 IPv6 地址 ::',
        offendingInput: contextLabel,
      );
    }

    // 2. IPv6 链路本地 fe80::/10
    if (bytes[0] == 0xfe && (bytes[1] & 0xc0) == 0x80) {
      throw EndpointSecurityException(
        reason: EndpointBlockReason.blockedMetadataSsrf,
        message: '硬阻断 IPv6 链路本地网段 fe80::/10: $displayAddress',
        offendingInput: contextLabel,
      );
    }

    // 3. AWS IPv6 IMDS 元数据段 fd00:ec2::/64
    if (bytes[0] == 0xfd &&
        bytes[1] == 0x00 &&
        bytes[2] == 0x0e &&
        bytes[3] == 0xc2 &&
        bytes[4] == 0x00 &&
        bytes[5] == 0x00 &&
        bytes[6] == 0x00 &&
        bytes[7] == 0x00) {
      throw EndpointSecurityException(
        reason: EndpointBlockReason.blockedMetadataSsrf,
        message: '硬阻断云元数据网段 fd00:ec2::/64: $displayAddress',
        offendingInput: contextLabel,
      );
    }

    // 4. 内嵌或映射 IPv4 的 IPv6 地址（::ffff:0:0/96、::ffff:0:x/96、::a.b.c.d、64:ff9b::/96 NAT64）
    if (_carriesEmbeddedIpv4(bytes) &&
        _isBlockedIpv4Bytes(bytes[12], bytes[13], bytes[14], bytes[15])) {
      throw EndpointSecurityException(
        reason: EndpointBlockReason.blockedMetadataSsrf,
        message: '硬阻断 IPv6 映射/内嵌云元数据地址: $displayAddress',
        offendingInput: contextLabel,
      );
    }
  }

  /// 纯 Dart RFC 4291 IPv6 16 字节解析器（供 Web 运行时在无 `InternetAddress.tryParse` 时执行 100% 同构二进制网段阻断）。
  static Uint8List? _tryParsePureDartIpv6Bytes(String input) {
    String raw = input.trim().toLowerCase();
    if (raw.isEmpty) {
      return null;
    }
    Uint8List? trailingV4;
    final int lastColon = raw.lastIndexOf(':');
    if (lastColon >= 0 && raw.substring(lastColon + 1).contains('.')) {
      final List<String> v4Parts = raw.substring(lastColon + 1).split('.');
      if (!_isCanonicalDecimalIpv4(v4Parts)) {
        return null;
      }
      trailingV4 = Uint8List.fromList(v4Parts.map(int.parse).toList());
      raw = '${raw.substring(0, lastColon)}:0:0';
    }

    final List<String> halves = raw.split('::');
    if (halves.length > 2) {
      return null;
    }
    final List<String> head = halves[0].isEmpty
        ? const <String>[]
        : halves[0].split(':');
    final List<String> tail = (halves.length == 2 && halves[1].isNotEmpty)
        ? halves[1].split(':')
        : const <String>[];
    if (halves.length == 1 && head.length != 8) {
      return null;
    }
    if (halves.length == 2 && head.length + tail.length > 7) {
      return null;
    }

    final Uint8List out = Uint8List(16);
    int wordIndex = 0;
    for (final String h in head) {
      if (h.isEmpty || h.length > 4) {
        return null;
      }
      final int? val = int.tryParse(h, radix: 16);
      if (val == null || val < 0 || val > 0xffff) {
        return null;
      }
      out[wordIndex * 2] = (val >> 8) & 0xff;
      out[wordIndex * 2 + 1] = val & 0xff;
      wordIndex += 1;
    }
    if (halves.length == 2) {
      wordIndex = 8 - tail.length;
    }
    for (final String t in tail) {
      if (t.isEmpty || t.length > 4) {
        return null;
      }
      final int? val = int.tryParse(t, radix: 16);
      if (val == null || val < 0 || val > 0xffff) {
        return null;
      }
      out[wordIndex * 2] = (val >> 8) & 0xff;
      out[wordIndex * 2 + 1] = val & 0xff;
      wordIndex += 1;
    }
    if (trailingV4 != null) {
      out[12] = trailingV4[0];
      out[13] = trailingV4[1];
      out[14] = trailingV4[2];
      out[15] = trailingV4[3];
    }
    return out;
  }

  /// 返回布尔判断版本（供门禁断言辅助调用）。
  bool verifyResolvedSocketIpSafe(InternetAddress ip) {
    try {
      assertIpAddressSafe(ip);
      return true;
    } on EndpointSecurityException {
      return false;
    }
  }

  static String stripBracketsAndLower(String host) {
    String clean = host.trim().toLowerCase();
    if (clean.startsWith('[') && clean.endsWith(']') && clean.length >= 2) {
      clean = clean.substring(1, clean.length - 1);
    }
    return clean;
  }

  static String _stripIpv6ZoneId(String rawIpv6) {
    final int pctIdx = rawIpv6.indexOf('%');
    if (pctIdx < 0) {
      return rawIpv6;
    }
    return rawIpv6.substring(0, pctIdx);
  }

  static bool _isCanonicalDecimalIpv4(List<String> labels) {
    if (labels.length != 4) {
      return false;
    }
    for (final String label in labels) {
      if (!_canonicalDecimalOctetRegex.hasMatch(label)) {
        return false;
      }
      final int? val = int.tryParse(label);
      if (val == null || val < 0 || val > 255) {
        return false;
      }
    }
    return true;
  }

  static bool _isBlockedIpv4Bytes(int b0, int b1, int b2, int b3) {
    // 169.254.0.0/16 云元数据与 IPv4 链路本地网段
    if (b0 == 169 && b1 == 254) {
      return true;
    }
    // 0.0.0.0/8 无效源地址段
    if (b0 == 0) {
      return true;
    }
    return false;
  }

  static bool _carriesEmbeddedIpv4(Uint8List bytes) {
    // IPv4-mapped ::ffff:a.b.c.d (0..9 == 0, 10 == 0xff, 11 == 0xff)
    bool prefix0To7Zero = true;
    for (int i = 0; i < 8; i++) {
      if (bytes[i] != 0) {
        prefix0To7Zero = false;
        break;
      }
    }
    if (prefix0To7Zero &&
        bytes[8] == 0 &&
        bytes[9] == 0 &&
        bytes[10] == 0xff &&
        bytes[11] == 0xff) {
      return true;
    }
    // SIIT IPv4-translated ::ffff:0:a.b.c.d
    if (prefix0To7Zero &&
        bytes[8] == 0xff &&
        bytes[9] == 0xff &&
        bytes[10] == 0 &&
        bytes[11] == 0) {
      return true;
    }
    // IPv4-compatible ::a.b.c.d (排除 ::1 加密回环)
    if (prefix0To7Zero &&
        bytes[8] == 0 &&
        bytes[9] == 0 &&
        bytes[10] == 0 &&
        bytes[11] == 0) {
      final bool isLoopbackV6 =
          bytes[12] == 0 && bytes[13] == 0 && bytes[14] == 0 && bytes[15] == 1;
      return !isLoopbackV6;
    }
    // NAT64 64:ff9b::/96 或 64:ff9b:1::/48
    if (bytes[0] == 0x00 &&
        bytes[1] == 0x64 &&
        bytes[2] == 0xff &&
        bytes[3] == 0x9b) {
      return true;
    }
    return false;
  }

  static void _assertAuthorityPortWellFormed(Uri uri) {
    final String auth = uri.authority;
    if (auth.isEmpty) {
      return;
    }
    String portTail = '';
    if (auth.startsWith('[')) {
      final int closeBracket = auth.indexOf(']');
      if (closeBracket < 0) {
        throw EndpointSecurityException(
          reason: EndpointBlockReason.blockedMalformedEndpoint,
          message: 'IPv6 方括号未闭合: "$auth"',
          offendingInput: uri.toString(),
        );
      }
      if (closeBracket + 1 < auth.length) {
        portTail = auth.substring(closeBracket + 1);
      }
    } else {
      final int colon = auth.indexOf(':');
      if (colon >= 0) {
        portTail = auth.substring(colon);
      }
    }
    if (portTail.isNotEmpty) {
      if (!portTail.startsWith(':') || portTail.length == 1) {
        throw EndpointSecurityException(
          reason: EndpointBlockReason.blockedMalformedEndpoint,
          message: '非法端口后缀: "$auth"',
          offendingInput: uri.toString(),
        );
      }
      final int? parsedPort = int.tryParse(portTail.substring(1));
      if (parsedPort == null || parsedPort <= 0 || parsedPort > 65535) {
        throw EndpointSecurityException(
          reason: EndpointBlockReason.blockedMalformedEndpoint,
          message: '端口超出 1..65535 合法范围: "$portTail"',
          offendingInput: uri.toString(),
        );
      }
    }
  }

  /// 解析动态头像路径（兼容反向代理路径前缀如 `/prod-api`）。
  ///
  /// - 绝对 `https://` 地址原样返回；`http://` 视为不安全直接返回空串；
  /// - 相对路径（如 `/profile/avatar/abc.png`）会拼接在 `<serverOrigin><apiPathPrefix>` 之下，
  ///   避免落到前端 SPA 根路径导致头像 404。
  static String resolveAvatarUrl({
    required String rawAvatar,
    required String serverBaseUrl,
    String apiPathPrefix = '',
  }) {
    final String trimmed = rawAvatar.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    final String lower = trimmed.toLowerCase();
    if (lower.startsWith('https://')) {
      return trimmed;
    }
    if (lower.startsWith('http://')) {
      return '';
    }
    final Uri? base = Uri.tryParse(serverBaseUrl.trim());
    if (base == null || base.scheme.toLowerCase() != 'https' || base.host.isEmpty) {
      return '';
    }
    final String origin = base.hasPort && base.port != 443
        ? 'https://${base.host}:${base.port}'
        : 'https://${base.host}';
    final String relativePath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    String prefix = apiPathPrefix.trim();
    if (prefix.isEmpty && base.path.isNotEmpty && base.path != '/') {
      prefix = base.path;
    }
    if (prefix.isNotEmpty && prefix != '/') {
      if (!prefix.startsWith('/')) {
        prefix = '/$prefix';
      }
      while (prefix.endsWith('/')) {
        prefix = prefix.substring(0, prefix.length - 1);
      }
      if (!relativePath.startsWith('$prefix/')) {
        return '$origin$prefix$relativePath';
      }
    }
    return '$origin$relativePath';
  }

  static Uri _tryParseUriOrThrow(String candidate, String rawOriginal) {
    try {
      return Uri.parse(candidate);
    } on FormatException catch (e) {
      throw EndpointSecurityException(
        reason: EndpointBlockReason.blockedMalformedEndpoint,
        message: 'URL 语法解析失败: ${e.message}',
        offendingInput: rawOriginal,
      );
    }
  }
}

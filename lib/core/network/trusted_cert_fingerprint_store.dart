import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/crypto/sha256_fingerprint.dart';
import 'package:fortuneboot/core/network/https_only_endpoint_guard.dart';
import 'package:fortuneboot/core/platform/secure_vault_port.dart';
import 'package:meta/meta.dart';

/// 非法 256-bit 证书指纹格式或 8 位短码（`TLS-OOB-8`）拒绝异常。
class InvalidTlsPinFormatException implements Exception {
  const InvalidTlsPinFormatException(this.message, {this.rawInput});

  final String message;
  final String? rawInput;

  @override
  String toString() => 'InvalidTlsPinFormatException: $message';
}

/// 带外扫码（`fortuneboot-pin://pair?...`）或完整 64 位十六进制指纹粘贴解析结果。
@immutable
class ParsedTlsPinPairingCode extends Equatable {
  const ParsedTlsPinPairingCode({
    required this.sha256Fingerprint,
    this.host,
    this.port,
    this.url,
    this.prefix,
  });

  /// 已验证的 64 位小写十六进制 `SHA-256(cert.der)` 指纹。
  final String sha256Fingerprint;

  /// 配对 URI 中可选携带的主机名。
  final String? host;

  /// 配对 URI 中可选携带的端口号（如 `8443`）。
  final int? port;

  /// 配对 URI 中可选携带的完整 HTTPS 服务器地址（`url=` 参数）。
  final String? url;

  /// 配对 URI 中可选携带的 API 路径前缀（如 `/prod-api`）。
  final String? prefix;

  /// 归一化后的目标 HTTPS 地址（优先使用 `url`，否则由 `host` + `port` + `prefix` 拼装）。
  String? get resolvedHttpsUrl {
    final String? directUrl = url?.trim();
    if (directUrl != null && directUrl.isNotEmpty) {
      return directUrl;
    }
    final String? rawHost = host?.trim();
    if (rawHost == null || rawHost.isEmpty) {
      return null;
    }
    final String hostSegment = rawHost.contains(':') && !rawHost.startsWith('[')
        ? '[$rawHost]'
        : rawHost;
    final String portSegment =
        (port != null && port != 443) ? ':$port' : '';
    final String cleanPrefix = (prefix ?? '').trim();
    return 'https://$hostSegment$portSegment$cleanPrefix';
  }

  /// 只读 8 位大写视觉复核尾码（仅在完整 64 位校验通过后派生展示）。
  String get readOnlyOob8Suffix =>
      const Sha256Fingerprint().extractReadOnlyOob8Suffix(sha256Fingerprint);

  @override
  List<Object?> get props =>
      <Object?>[sha256Fingerprint, host, port, url, prefix];
}

/// 服务端 `M0-S8` 自签证书带外配对 URI 与 64 位指纹解析器。
///
/// 【工程约束 / 防误报】100% 硬拒绝 8 位短码（`TLS-OOB-8`）及任何非 64 位十六进制截断串，
/// 保障 $2^{256}$ 第二原像抗性。
@immutable
class TlsPinOutOfBandParser {
  const TlsPinOutOfBandParser();

  static const String pairingScheme = 'fortuneboot-pin';

  ParsedTlsPinPairingCode parse(String rawInput) {
    final String trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      throw const InvalidTlsPinFormatException('证书指纹输入不能为空');
    }

    if (trimmed.toLowerCase().startsWith('$pairingScheme://')) {
      final Uri uri;
      try {
        uri = Uri.parse(trimmed);
      } on FormatException catch (e) {
        throw InvalidTlsPinFormatException(
          '配对二维码 URI 格式损坏: ${e.message}',
          rawInput: rawInput,
        );
      }
      if (uri.scheme.toLowerCase() != pairingScheme ||
          uri.host.toLowerCase() != 'pair') {
        throw InvalidTlsPinFormatException(
          '不支持的配对 URI 主机或协议: "$trimmed"',
          rawInput: rawInput,
        );
      }

      final String? rawFp =
          uri.queryParameters['fp'] ?? uri.queryParameters['sha256'];
      if (rawFp == null || rawFp.trim().isEmpty) {
        throw InvalidTlsPinFormatException(
          '配对 URI 缺少 fp 或 sha256 完整 64 位指纹参数',
          rawInput: rawInput,
        );
      }
      final String validated64 = _validateFull64OrThrow(rawFp);

      int? parsedPort;
      final String? rawPort = uri.queryParameters['port'];
      if (rawPort != null && rawPort.trim().isNotEmpty) {
        parsedPort = int.tryParse(rawPort.trim());
        if (parsedPort == null || parsedPort <= 0 || parsedPort > 65535) {
          throw InvalidTlsPinFormatException(
            '配对 URI 端口号非法: "$rawPort"',
            rawInput: rawInput,
          );
        }
      }

      final String? rawUrl = uri.queryParameters['url']?.trim();
      final String? rawPrefix = uri.queryParameters['prefix']?.trim();
      String? validatedUrl;
      String? derivedHost = uri.queryParameters['host']?.trim();
      int? derivedPort = parsedPort;
      if (rawUrl != null && rawUrl.isNotEmpty) {
        const HttpsOnlyEndpointGuard guard = HttpsOnlyEndpointGuard();
        try {
          final Uri validated = guard.parseAndValidateUrl(rawUrl);
          validatedUrl = validated.toString();
          if (derivedHost == null || derivedHost.isEmpty) {
            derivedHost = validated.host;
          }
          if (derivedPort == null && validated.hasPort) {
            derivedPort = validated.port;
          }
        } on EndpointSecurityException catch (e) {
          throw InvalidTlsPinFormatException(
            '配对 URI 目标地址安全校验未通过: ${e.message}',
            rawInput: rawInput,
          );
        }
      } else if (derivedHost != null && derivedHost.isNotEmpty) {
        const HttpsOnlyEndpointGuard guard = HttpsOnlyEndpointGuard();
        final String hostSegment =
            derivedHost.contains(':') && !derivedHost.startsWith('[')
                ? '[$derivedHost]'
                : derivedHost;
        final String portSegment =
            (derivedPort != null && derivedPort != 443) ? ':$derivedPort' : '';
        final String prefixSegment =
            (rawPrefix != null && rawPrefix.isNotEmpty)
                ? (rawPrefix.startsWith('/') ? rawPrefix : '/$rawPrefix')
                : '';
        try {
          guard.parseAndValidateUrl(
            'https://$hostSegment$portSegment$prefixSegment',
          );
        } on EndpointSecurityException catch (e) {
          throw InvalidTlsPinFormatException(
            '配对 URI 主机安全校验未通过: ${e.message}',
            rawInput: rawInput,
          );
        }
      }
      return ParsedTlsPinPairingCode(
        sha256Fingerprint: validated64,
        host: (derivedHost != null && derivedHost.isNotEmpty)
            ? derivedHost
            : null,
        port: derivedPort,
        url: validatedUrl,
        prefix: (rawPrefix != null && rawPrefix.isNotEmpty) ? rawPrefix : null,
      );
    }

    final String validated64 = _validateFull64OrThrow(trimmed);
    return ParsedTlsPinPairingCode(sha256Fingerprint: validated64);
  }

  String _validateFull64OrThrow(String candidate) {
    final String stripped = candidate
        .trim()
        .replaceAll(':', '')
        .replaceAll('-', '')
        .replaceAll(' ', '');
    if (stripped.length == 8) {
      throw InvalidTlsPinFormatException(
        '安全策略硬阻断：严禁仅凭 8 位短码 (TLS-OOB-8: "$stripped") 授予自签证书信任，请扫码或粘贴完整 64 位 SHA-256 指纹',
        rawInput: candidate,
      );
    }
    final String? normalized =
        const Sha256Fingerprint().normalizeAndValidateFull64Hex(candidate);
    if (normalized == null) {
      throw InvalidTlsPinFormatException(
        '自签证书指纹必须为精确 64 位十六进制 SHA-256 摘要（实际清理后长度 ${stripped.length}）',
        rawInput: candidate,
      );
    }
    return normalized;
  }
}

/// 持久化于 `VaultNamespace.trustedCertPins` 的单服务端 256-bit 证书钉扎记录。
@immutable
class PinnedCertRecord extends Equatable {
  const PinnedCertRecord({
    required this.originId,
    required this.sha256Fingerprint,
    required this.pinnedAtUtcIso,
    this.subjectCommonName,
    this.certNotAfterUtcIso,
  });

  factory PinnedCertRecord.fromJsonString(String rawJson) {
    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! Map) {
      throw const FormatException('PinnedCertRecord JSON 非对象结构');
    }
    final String fp = decoded['sha256Fingerprint']?.toString() ?? '';
    if (!Sha256Fingerprint.isValid64Hex(fp)) {
      throw const FormatException('存储中的证书指纹非合法 64 位 hex');
    }
    return PinnedCertRecord(
      originId: decoded['originId']?.toString() ?? '',
      sha256Fingerprint: fp.toLowerCase(),
      pinnedAtUtcIso: decoded['pinnedAtUtcIso']?.toString() ?? '',
      subjectCommonName: decoded['subjectCommonName']?.toString(),
      certNotAfterUtcIso: decoded['certNotAfterUtcIso']?.toString(),
    );
  }

  final String originId;
  final String sha256Fingerprint;
  final String pinnedAtUtcIso;
  final String? subjectCommonName;
  final String? certNotAfterUtcIso;

  String toJsonString() => jsonEncode(<String, Object?>{
        'originId': originId,
        'sha256Fingerprint': sha256Fingerprint,
        'pinnedAtUtcIso': pinnedAtUtcIso,
        'subjectCommonName': subjectCommonName,
        'certNotAfterUtcIso': certNotAfterUtcIso,
      });

  @override
  List<Object?> get props => <Object?>[
        originId,
        sha256Fingerprint,
        pinnedAtUtcIso,
        subjectCommonName,
        certNotAfterUtcIso,
      ];
}

/// 基于硬件安全金库 `VaultNamespace.trustedCertPins` 的 256-bit 自签 TLS 指纹持久化仓库。
class TrustedCertFingerprintStore {
  TrustedCertFingerprintStore({required SecureVaultPort secureVault})
      : _vault = secureVault;

  final SecureVaultPort _vault;

  Future<PinnedCertRecord?> readPin(ServerOriginKey origin) async {
    return await readPinByOriginId(origin.originId);
  }

  Future<PinnedCertRecord?> readPinByOriginId(String originId) async {
    final String? raw = await _vault.read(
      namespace: VaultNamespace.trustedCertPins,
      key: originId,
    );
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    return PinnedCertRecord.fromJsonString(raw);
  }

  /// 写入并立即逐字节回读校验 64 位小写 SHA-256 指纹（拒绝任何短码或回读不一致）。
  Future<PinnedCertRecord> savePinAndVerifyReadback({
    required ServerOriginKey origin,
    required String sha256Fingerprint,
    DateTime? pinnedAtUtc,
    String? subjectCommonName,
    String? certNotAfterUtcIso,
  }) async {
    return await savePinByOriginIdAndVerifyReadback(
      originId: origin.originId,
      sha256Fingerprint: sha256Fingerprint,
      pinnedAtUtc: pinnedAtUtc,
      subjectCommonName: subjectCommonName,
      certNotAfterUtcIso: certNotAfterUtcIso,
    );
  }

  Future<PinnedCertRecord> savePinByOriginIdAndVerifyReadback({
    required String originId,
    required String sha256Fingerprint,
    DateTime? pinnedAtUtc,
    String? subjectCommonName,
    String? certNotAfterUtcIso,
  }) async {
    final String? normalized = const Sha256Fingerprint()
        .normalizeAndValidateFull64Hex(sha256Fingerprint);
    if (normalized == null) {
      throw InvalidTlsPinFormatException(
        '写入 TrustedCertFingerprintStore 失败：指纹非合法 64 位 hex',
        rawInput: sha256Fingerprint,
      );
    }

    final PinnedCertRecord record = PinnedCertRecord(
      originId: originId,
      sha256Fingerprint: normalized,
      pinnedAtUtcIso: (pinnedAtUtc ?? DateTime.now().toUtc()).toIso8601String(),
      subjectCommonName: subjectCommonName,
      certNotAfterUtcIso: certNotAfterUtcIso,
    );
    final String encoded = record.toJsonString();

    await _vault.write(
      namespace: VaultNamespace.trustedCertPins,
      key: originId,
      value: encoded,
    );
    final String? readback = await _vault.read(
      namespace: VaultNamespace.trustedCertPins,
      key: originId,
    );
    if (readback != encoded) {
      throw StateError(
        'TrustedCertFingerprintStore 写入后逐字节回读校验不一致: $originId',
      );
    }
    return PinnedCertRecord.fromJsonString(readback!);
  }

  Future<void> deletePinAndVerifyEmpty(ServerOriginKey origin) async {
    await _vault.delete(
      namespace: VaultNamespace.trustedCertPins,
      key: origin.originId,
    );
    final String? readback = await _vault.read(
      namespace: VaultNamespace.trustedCertPins,
      key: origin.originId,
    );
    if (readback != null) {
      throw StateError(
        'TrustedCertFingerprintStore 删除后回读仍非空: ${origin.originId}',
      );
    }
  }
}

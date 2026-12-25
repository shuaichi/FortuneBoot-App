import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/contracts/request_scope_snapshot.dart';
import 'package:fortuneboot/core/network/https_only_endpoint_guard.dart';
import 'package:fortuneboot/core/storage/legacy_storage_keys.dart';
import 'package:fortuneboot/core/storage/legacy_storage_migrator.dart';
import 'package:meta/meta.dart';

/// 服务端 API 最低兼容版本校验器（强制要求 `/getApiVersion >= 1.8.1`）。
@immutable
class ServerApiVersionChecker {
  const ServerApiVersionChecker({
    this.minMajor = 1,
    this.minMinor = 8,
    this.minPatch = 1,
  });

  final int minMajor;
  final int minMinor;
  final int minPatch;

  bool isCompatible(String rawVersion) {
    final String cleaned = rawVersion.trim();
    if (cleaned.isEmpty) {
      return false;
    }
    final RegExp semverPrefix = RegExp(r'^[vV]?(\d+)\.(\d+)(?:\.(\d+))?');
    final RegExpMatch? match = semverPrefix.firstMatch(cleaned);
    if (match == null) {
      return false;
    }
    final int? major = int.tryParse(match.group(1)!);
    final int? minor = int.tryParse(match.group(2)!);
    final int patch = int.tryParse(match.group(3) ?? '0') ?? 0;
    if (major == null || minor == null) {
      return false;
    }
    if (major != minMajor) {
      return major > minMajor;
    }
    if (minor != minMinor) {
      return minor > minMinor;
    }
    return patch >= minPatch;
  }

  static bool isAtLeast181(String rawVersion) =>
      const ServerApiVersionChecker().isCompatible(rawVersion);
}

/// 持久化于历史列表的受认证 `https://` 自托管实例记录（View 1.1）。
@immutable
class SavedHttpsServerNode extends Equatable {
  const SavedHttpsServerNode({
    required this.originId,
    required this.baseUrl,
    required this.lastConnectedAtUtcIso,
    this.apiPrefix = '',
    this.apiVersion = '',
    this.serverTimezone = kDefaultServerTimezone,
    this.isCaptchaOn = false,
    this.registerEnabled,
    this.passwordRsaTransportSupported,
    this.icpRecordText = '',
  });

  factory SavedHttpsServerNode.fromJson(Map<String, Object?> json) {
    final Object? rawReg = json['registerEnabled'];
    final bool? regEnabled = rawReg is bool ? rawReg : null;
    final Object? rawRsa = json['passwordRsaTransportSupported'];
    final bool? rsaSupported = rawRsa is bool ? rawRsa : null;
    return SavedHttpsServerNode(
      originId: json['originId']?.toString().trim() ?? '',
      baseUrl: json['baseUrl']?.toString().trim() ?? '',
      apiPrefix: ServerOriginKey.normalizeApiPrefix(
        json['apiPrefix']?.toString() ?? '',
      ),
      apiVersion: json['apiVersion']?.toString().trim() ?? '',
      serverTimezone:
          json['serverTimezone']?.toString().trim() ?? kDefaultServerTimezone,
      isCaptchaOn: json['isCaptchaOn'] == true,
      registerEnabled: regEnabled,
      passwordRsaTransportSupported: rsaSupported,
      icpRecordText: json['icpRecordText']?.toString().trim() ?? '',
      lastConnectedAtUtcIso:
          json['lastConnectedAtUtcIso']?.toString().trim() ?? '',
    );
  }

  final String originId;
  final String baseUrl;
  final String apiPrefix;
  final String apiVersion;
  final String serverTimezone;
  final bool isCaptchaOn;
  final bool? registerEnabled;
  final bool? passwordRsaTransportSupported;
  final String icpRecordText;
  final String lastConnectedAtUtcIso;

  ServerOriginKey toServerOriginKey({
    HttpsOnlyEndpointGuard endpointGuard = const HttpsOnlyEndpointGuard(),
  }) {
    final Uri uri = Uri.parse(baseUrl);
    return ServerOriginKey.fromValidatedUri(
      uri,
      apiPrefix: apiPrefix,
      endpointGuard: endpointGuard,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'originId': originId,
        'baseUrl': baseUrl,
        'apiPrefix': apiPrefix,
        'apiVersion': apiVersion,
        'serverTimezone': serverTimezone,
        'isCaptchaOn': isCaptchaOn,
        'registerEnabled': registerEnabled,
        'passwordRsaTransportSupported': passwordRsaTransportSupported,
        'icpRecordText': icpRecordText,
        'lastConnectedAtUtcIso': lastConnectedAtUtcIso,
      };

  @override
  List<Object?> get props => <Object?>[
        originId,
        baseUrl,
        apiPrefix,
        apiVersion,
        serverTimezone,
        isCaptchaOn,
        registerEnabled,
        passwordRsaTransportSupported,
        icpRecordText,
        lastConnectedAtUtcIso,
      ];
}

/// 明文 `http://` 输入阻断与一键升级 `https://<host>:8443` 快捷纠正结果。
@immutable
class PlainHttpCorrectionSuggestion extends Equatable {
  const PlainHttpCorrectionSuggestion({
    required this.offendingHttpInput,
    required this.suggestedHttps8443Url,
    required this.extractedApiPrefix,
  });

  final String offendingHttpInput;
  final String suggestedHttps8443Url;
  final String extractedApiPrefix;

  @override
  List<Object?> get props => <Object?>[
        offendingHttpInput,
        suggestedHttps8443Url,
        extractedApiPrefix,
      ];
}

/// View 1.1 受认证 `https://` 自托管节点历史仓库（默认严禁任何 `http://` 明文节点落盘）。
class ServerHistoryStore {
  ServerHistoryStore({
    required LegacyPreferencesDriver preferencesDriver,
    HttpsOnlyEndpointGuard endpointGuard = const HttpsOnlyEndpointGuard(),
    this.maxHistoryEntries = 12,
  })  : _prefs = preferencesDriver,
        _guard = endpointGuard;

  final LegacyPreferencesDriver _prefs;
  final HttpsOnlyEndpointGuard _guard;
  final int maxHistoryEntries;

  /// 检测用户输入是否为被当前门禁阻断的明文 `http://` 地址；若是则生成「一键切换为 `https://<host>:8443`」纠正建议。
  static PlainHttpCorrectionSuggestion? detectPlainHttpUpgradeSuggestion(
    String rawInput, {
    HttpsOnlyEndpointGuard endpointGuard = const HttpsOnlyEndpointGuard(),
  }) {
    final String trimmed = rawInput.trim();
    if (!trimmed.toLowerCase().startsWith('http://')) {
      return null;
    }
    final Uri? parsed = Uri.tryParse(trimmed);
    if (parsed != null && endpointGuard.isAllowedDebugLoopbackHttpUri(parsed)) {
      return null;
    }
    if (parsed == null || parsed.host.trim().isEmpty) {
      return PlainHttpCorrectionSuggestion(
        offendingHttpInput: trimmed,
        suggestedHttps8443Url:
            'https://${trimmed.substring('http://'.length)}:8443',
        extractedApiPrefix: '',
      );
    }
    final String rawHost = HttpsOnlyEndpointGuard.stripBracketsAndLower(
      parsed.host,
    );
    final String hostFormatted =
        rawHost.contains(':') ? '[$rawHost]' : rawHost;
    final String extractedPrefix =
        ServerOriginKey.normalizeApiPrefix(parsed.path);
    final String upgradedUrl =
        'https://$hostFormatted:8443$extractedPrefix';
    return PlainHttpCorrectionSuggestion(
      offendingHttpInput: trimmed,
      suggestedHttps8443Url: upgradedUrl,
      extractedApiPrefix: extractedPrefix,
    );
  }

  /// 读取全部通过当前安全守卫核验的历史节点列表（自动过滤任何损坏或越权明文脏条目）。
  Future<List<SavedHttpsServerNode>> loadVerifiedHttpsNodes() async {
    final String? raw =
        await _prefs.readString(LegacyStorageKeys.v3ServerUrlHistory);
    if (raw == null || raw.trim().isEmpty) {
      return const <SavedHttpsServerNode>[];
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) {
        return const <SavedHttpsServerNode>[];
      }
      final List<SavedHttpsServerNode> valid = <SavedHttpsServerNode>[];
      for (final Object? entry in decoded) {
        if (entry is! Map) {
          continue;
        }
        final Map<String, Object?> map = entry.map(
          (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
        );
        final String candidateUrl = _extractCandidateUrlFromMap(map);
        if (candidateUrl.isEmpty) {
          continue;
        }
        try {
          final Uri validated = _guard.parseAndValidateUrl(candidateUrl);
          final String prefix = ServerOriginKey.normalizeApiPrefix(
            map['apiPrefix']?.toString() ?? validated.path,
          );
          final ServerOriginKey key = ServerOriginKey.fromValidatedUri(
            validated,
            apiPrefix: prefix,
            endpointGuard: _guard,
          );
          valid.add(
            SavedHttpsServerNode(
              originId: key.originId,
              baseUrl: key.originUrl,
              apiPrefix: key.apiPrefix,
              apiVersion: map['apiVersion']?.toString().trim() ?? '',
              serverTimezone: map['serverTimezone']?.toString().trim() ??
                  kDefaultServerTimezone,
              isCaptchaOn: map['isCaptchaOn'] == true,
              registerEnabled: map['registerEnabled'] is bool
                  ? map['registerEnabled']! as bool
                  : null,
              passwordRsaTransportSupported:
                  map['passwordRsaTransportSupported'] is bool
                      ? map['passwordRsaTransportSupported']! as bool
                      : null,
              icpRecordText: map['icpRecordText']?.toString().trim() ?? '',
              lastConnectedAtUtcIso:
                  map['lastConnectedAtUtcIso']?.toString().trim() ?? '',
            ),
          );
        } on EndpointSecurityException {
          continue;
        }
      }
      return List<SavedHttpsServerNode>.unmodifiable(valid);
    } on FormatException {
      return const <SavedHttpsServerNode>[];
    }
  }

  /// 将通过 Stage 1 四步探针核验的节点置顶写入历史仓库并同步当前节点指针。
  Future<List<SavedHttpsServerNode>> upsertVerifiedNode(
    SavedHttpsServerNode node,
  ) async {
    final Uri validated = _guard.parseAndValidateUrl(node.baseUrl);
    final ServerOriginKey key = ServerOriginKey.fromValidatedUri(
      validated,
      apiPrefix: node.apiPrefix,
      endpointGuard: _guard,
    );
    final SavedHttpsServerNode normalizedNode = SavedHttpsServerNode(
      originId: key.originId,
      baseUrl: key.originUrl,
      apiPrefix: key.apiPrefix,
      apiVersion: node.apiVersion,
      serverTimezone: node.serverTimezone,
      isCaptchaOn: node.isCaptchaOn,
      registerEnabled: node.registerEnabled,
      passwordRsaTransportSupported: node.passwordRsaTransportSupported,
      icpRecordText: node.icpRecordText,
      lastConnectedAtUtcIso: node.lastConnectedAtUtcIso.isEmpty
          ? DateTime.now().toUtc().toIso8601String()
          : node.lastConnectedAtUtcIso,
    );

    final List<SavedHttpsServerNode> current =
        List<SavedHttpsServerNode>.of(await loadVerifiedHttpsNodes());
    current.removeWhere(
      (SavedHttpsServerNode item) =>
          item.originId == normalizedNode.originId &&
          item.apiPrefix == normalizedNode.apiPrefix,
    );
    current.insert(0, normalizedNode);
    if (current.length > maxHistoryEntries) {
      current.removeRange(maxHistoryEntries, current.length);
    }

    await _prefs.writeString(
      LegacyStorageKeys.v3ServerUrlHistory,
      jsonEncode(
        current
            .map((SavedHttpsServerNode e) => e.toJson())
            .toList(growable: false),
      ),
    );
    await _prefs.writeString(
      LegacyStorageKeys.v3CurrentServerEndpoint,
      jsonEncode(<String, Object?>{
        'protocol': key.scheme,
        'host': key.normalizedHost,
        'port': '${key.effectivePort}',
        'apiPrefix': key.apiPrefix,
        'requiresHttpsUpgrade': false,
      }),
    );
    return List<SavedHttpsServerNode>.unmodifiable(current);
  }

  Future<List<SavedHttpsServerNode>> removeHistoryNode({
    required String originId,
    String? apiPrefix,
  }) async {
    final List<SavedHttpsServerNode> current =
        List<SavedHttpsServerNode>.of(await loadVerifiedHttpsNodes());
    current.removeWhere(
      (SavedHttpsServerNode item) =>
          item.originId == originId &&
          (apiPrefix == null || item.apiPrefix == apiPrefix),
    );
    await _prefs.writeString(
      LegacyStorageKeys.v3ServerUrlHistory,
      jsonEncode(
        current
            .map((SavedHttpsServerNode e) => e.toJson())
            .toList(growable: false),
      ),
    );
    return List<SavedHttpsServerNode>.unmodifiable(current);
  }

  String _extractCandidateUrlFromMap(Map<String, Object?> map) {
    final String baseUrl = map['baseUrl']?.toString().trim() ?? '';
    if (baseUrl.isNotEmpty) {
      return baseUrl;
    }
    final String proto =
        (map['protocol']?.toString() ?? '').trim().toLowerCase();
    final String host = (map['host']?.toString() ?? '').trim();
    final String port = (map['port']?.toString() ?? '').trim();
    if (host.isEmpty || map['requiresHttpsUpgrade'] == true) {
      return '';
    }
    final String cleanHost = HttpsOnlyEndpointGuard.stripBracketsAndLower(host);
    final String uriHost =
        cleanHost.contains(':') ? '[$cleanHost]' : cleanHost;
    if (proto == 'https') {
      final String effectivePort = port.isEmpty ? '443' : port;
      return 'https://$uriHost:$effectivePort';
    }
    if (proto == 'http' && _guard.isDebugLoopbackHttpActive) {
      final String effectivePort = port.isEmpty ? '80' : port;
      return 'http://$uriHost:$effectivePort';
    }
    return '';
  }
}

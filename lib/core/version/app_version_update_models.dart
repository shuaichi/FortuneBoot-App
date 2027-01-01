import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/network/https_only_endpoint_guard.dart';
import 'package:fortuneboot/core/platform/app_updater_port.dart';
import 'package:fortuneboot/core/version/pure_dart_sha256.dart';
import 'package:meta/meta.dart';

/// 版本检查命中的数据源类别。
enum AppUpdateSourceKind {
  /// 主源：`https://fortuneboot.com/app-version.json`（国内秒开静态 JSON）。
  officialJson,

  /// 自动兜底源：`https://api.github.com/repos/shuaichi/FortuneBoot-App/releases/latest`。
  githubReleasesFallback,
}

/// 纯 Dart 严谨语义化版本号三元组（`major.minor.patch`，兼容可选 `-preRelease` 与去前导 `v`）。
@immutable
final class SemVerTriplet extends Equatable implements Comparable<SemVerTriplet> {
  const SemVerTriplet({
    required this.major,
    required this.minor,
    required this.patch,
    this.preRelease,
  });

  static final RegExp _coreTripletPattern = RegExp(r'^(\d+)\.(\d+)\.(\d+)$');
  static final RegExp _digitsOnlyPattern = RegExp(r'^\d+$');

  final int major;
  final int minor;
  final int patch;
  final String? preRelease;

  /// 解析版本号字符串（支持前导单个 `v`/`V` 及 `+build` 构建后缀，非法格式返回 `null`）。
  static SemVerTriplet? tryParse(String? raw) {
    if (raw == null) {
      return null;
    }
    String cleaned = raw.trim();
    if (cleaned.isEmpty) {
      return null;
    }
    if (cleaned.startsWith('v') || cleaned.startsWith('V')) {
      cleaned = cleaned.substring(1);
    }
    if (cleaned.isEmpty || cleaned.startsWith('v') || cleaned.startsWith('V')) {
      return null;
    }

    final int plusIdx = cleaned.indexOf('+');
    if (plusIdx >= 0) {
      cleaned = cleaned.substring(0, plusIdx);
    }

    String? pre;
    final int dashIdx = cleaned.indexOf('-');
    if (dashIdx >= 0) {
      pre = cleaned.substring(dashIdx + 1).trim();
      if (pre.isEmpty) {
        return null;
      }
      cleaned = cleaned.substring(0, dashIdx);
    }

    final RegExpMatch? match = _coreTripletPattern.firstMatch(cleaned);
    if (match == null) {
      return null;
    }
    final int? maj = int.tryParse(match.group(1)!);
    final int? min = int.tryParse(match.group(2)!);
    final int? pat = int.tryParse(match.group(3)!);
    if (maj == null || min == null || pat == null) {
      return null;
    }
    return SemVerTriplet(
      major: maj,
      minor: min,
      patch: pat,
      preRelease: pre,
    );
  }

  /// 解析或抛出 `FormatException`。
  factory SemVerTriplet.parse(String raw) {
    final SemVerTriplet? parsed = tryParse(raw);
    if (parsed == null) {
      throw FormatException('Invalid semantic version: "$raw"');
    }
    return parsed;
  }

  String get canonical => preRelease == null
      ? '$major.$minor.$patch'
      : '$major.$minor.$patch-$preRelease';

  @override
  int compareTo(SemVerTriplet other) {
    if (major != other.major) {
      return major.compareTo(other.major);
    }
    if (minor != other.minor) {
      return minor.compareTo(other.minor);
    }
    if (patch != other.patch) {
      return patch.compareTo(other.patch);
    }
    final String? aPre = preRelease;
    final String? bPre = other.preRelease;
    if (aPre == null && bPre == null) {
      return 0;
    }
    if (aPre == null) {
      return 1;
    }
    if (bPre == null) {
      return -1;
    }
    return _comparePreRelease(aPre, bPre);
  }

  bool isStrictlyGreaterThan(SemVerTriplet other) => compareTo(other) > 0;

  bool isLessThan(SemVerTriplet other) => compareTo(other) < 0;

  static int _comparePreRelease(String a, String b) {
    final List<String> aParts = a.split('.');
    final List<String> bParts = b.split('.');
    final int minLen = aParts.length < bParts.length ? aParts.length : bParts.length;
    for (int i = 0; i < minLen; i++) {
      final String ap = aParts[i];
      final String bp = bParts[i];
      if (ap == bp) {
        continue;
      }
      final bool aNum = _digitsOnlyPattern.hasMatch(ap);
      final bool bNum = _digitsOnlyPattern.hasMatch(bp);
      if (aNum && bNum) {
        return int.parse(ap).compareTo(int.parse(bp));
      }
      if (aNum != bNum) {
        return aNum ? -1 : 1;
      }
      return ap.compareTo(bp);
    }
    return aParts.length.compareTo(bParts.length);
  }

  @override
  String toString() => canonical;

  @override
  List<Object?> get props => <Object?>[major, minor, patch, preRelease];
}

/// 标准化远端发布清单值对象（统一主源官网 JSON 与兜底 GitHub Releases 响应）。
@immutable
final class AppReleaseManifest extends Equatable {
  const AppReleaseManifest({
    required this.latestVersion,
    required this.latestSemVer,
    required this.releaseDate,
    required this.releaseNotesZh,
    required this.releaseNotesEn,
    required this.fallbackWebDownloadUrl,
    required this.source,
    this.minRequiredVersion,
    this.minRequiredSemVer,
    this.androidApkUrl,
    this.androidApkSha256,
    this.androidApkSizeBytes,
    this.iosAppStoreUrl,
  });

  static const String defaultOfficialWebUrl = 'https://fortuneboot.com';
  static const String defaultIosAppStoreId = 'id6745729066';
  static const String defaultIosAppStoreUrl =
      'itms-apps://itunes.apple.com/app/id6745729066';
  static const String defaultIosAppStoreWebUrl =
      'https://apps.apple.com/cn/app/id6745729066';

  final String latestVersion;
  final SemVerTriplet latestSemVer;
  final String? minRequiredVersion;
  final SemVerTriplet? minRequiredSemVer;
  final String releaseDate;
  final String releaseNotesZh;
  final String releaseNotesEn;
  final String? androidApkUrl;
  final String? androidApkSha256;
  final int? androidApkSizeBytes;
  final String? iosAppStoreUrl;
  final String fallbackWebDownloadUrl;
  final AppUpdateSourceKind source;

  /// 根据当前客户端语言选择对应更新日志（单语缺失时互为回退）。
  String releaseNotesForLocale(String languageCode) {
    final bool preferEn = languageCode.trim().toLowerCase().startsWith('en');
    final String primary = preferEn ? releaseNotesEn.trim() : releaseNotesZh.trim();
    if (primary.isNotEmpty) {
      return primary;
    }
    final String secondary = preferEn ? releaseNotesZh.trim() : releaseNotesEn.trim();
    return secondary;
  }

  /// 解析官网静态 `https://fortuneboot.com/app-version.json` 标准契约。
  factory AppReleaseManifest.fromOfficialJson(
    Map<String, Object?> json, {
    HttpsOnlyEndpointGuard endpointGuard = const HttpsOnlyEndpointGuard(),
  }) {
    final String rawLatest = (json['latestVersion'] ?? '').toString().trim();
    final SemVerTriplet? latestSemVer = SemVerTriplet.tryParse(rawLatest);
    if (latestSemVer == null) {
      throw FormatException('Invalid latestVersion in app-version.json: "$rawLatest"');
    }

    final String rawMinRequired =
        (json['minRequiredVersion'] ?? '').toString().trim();
    SemVerTriplet? minRequiredSemVer;
    if (rawMinRequired.isNotEmpty) {
      minRequiredSemVer = SemVerTriplet.tryParse(rawMinRequired);
      if (minRequiredSemVer == null) {
        throw FormatException(
          'Invalid minRequiredVersion in app-version.json: "$rawMinRequired"',
        );
      }
    }

    final String rawApkUrl = (json['androidApkUrl'] ?? '').toString().trim();
    String? validatedApkUrl;
    if (rawApkUrl.isNotEmpty) {
      validatedApkUrl = endpointGuard.parseAndValidateUrl(rawApkUrl).toString();
    }

    final String rawSha256 = (json['androidApkSha256'] ?? '').toString().trim();
    String? normalizedSha256;
    if (rawSha256.isNotEmpty) {
      normalizedSha256 = PureDartSha256.tryNormalizeSha256Hex(rawSha256);
      if (normalizedSha256 == null) {
        throw FormatException(
          'Invalid 64-hex androidApkSha256 in app-version.json: "$rawSha256"',
        );
      }
    }

    final int? sizeBytes = _parseOptionalPositiveInt(json['androidApkSizeBytes']);

    final String rawIosUrl = (json['iosAppStoreUrl'] ?? '').toString().trim();
    String? validatedIosUrl;
    if (rawIosUrl.isNotEmpty) {
      if (!MethodChannelAppUpdaterAdapter.isAllowedExternalUpdaterUrl(rawIosUrl)) {
        throw EndpointSecurityException(
          reason: EndpointBlockReason.blockedPlaintextHttp,
          message: 'iosAppStoreUrl must use itms-apps:// or https://',
          offendingInput: rawIosUrl,
        );
      }
      final String lowerScheme = Uri.parse(rawIosUrl).scheme.toLowerCase();
      if (lowerScheme != 'itms-apps' && lowerScheme != 'https') {
        throw EndpointSecurityException(
          reason: EndpointBlockReason.blockedPlaintextHttp,
          message: 'iosAppStoreUrl only allows itms-apps:// or https://',
          offendingInput: rawIosUrl,
        );
      }
      if (lowerScheme == 'https') {
        endpointGuard.parseAndValidateUrl(rawIosUrl);
      }
      validatedIosUrl = rawIosUrl;
    }

    final String rawFallbackUrl =
        (json['fallbackWebDownloadUrl'] ?? '').toString().trim();
    final String validatedFallbackUrl = rawFallbackUrl.isEmpty
        ? defaultOfficialWebUrl
        : endpointGuard.parseAndValidateUrl(rawFallbackUrl).toString();

    final String releaseDate = _normalizeReleaseDate(
      (json['releaseDate'] ?? '').toString(),
    );
    final String notesZh = (json['releaseNotesZh'] ?? '').toString().trim();
    final String notesEn = (json['releaseNotesEn'] ?? '').toString().trim();

    return AppReleaseManifest(
      latestVersion: latestSemVer.canonical,
      latestSemVer: latestSemVer,
      minRequiredVersion: minRequiredSemVer?.canonical,
      minRequiredSemVer: minRequiredSemVer,
      releaseDate: releaseDate,
      releaseNotesZh: notesZh,
      releaseNotesEn: notesEn,
      androidApkUrl: validatedApkUrl,
      androidApkSha256: normalizedSha256,
      androidApkSizeBytes: sizeBytes,
      iosAppStoreUrl: (validatedIosUrl == null ||
              RegExp('idx{3,}', caseSensitive: false).hasMatch(validatedIosUrl))
          ? defaultIosAppStoreUrl
          : validatedIosUrl,
      fallbackWebDownloadUrl: validatedFallbackUrl,
      source: AppUpdateSourceKind.officialJson,
    );
  }

  /// 解析 GitHub Releases `/releases/latest` 兜底响应：
  /// - `tag_name` 去前导 `v` 为 `latestVersion`；
  /// - `body` 为更新说明；
  /// - 从 `assets` 优先匹配 `arm64-v8a` APK，其次 `app-release.apk`，最后任意 `.apk`，提取 HTTPS `browser_download_url`、`size` 及 `sha256` `digest`。
  factory AppReleaseManifest.fromGitHubReleaseJson(
    Map<String, Object?> json, {
    HttpsOnlyEndpointGuard endpointGuard = const HttpsOnlyEndpointGuard(),
    bool allowPrerelease = false,
  }) {
    if (json['draft'] == true) {
      throw const FormatException('Draft GitHub release is ignored');
    }
    if (!allowPrerelease && json['prerelease'] == true) {
      throw const FormatException('Prerelease GitHub release is ignored');
    }

    final String rawTag = (json['tag_name'] ?? '').toString().trim();
    final SemVerTriplet? latestSemVer = SemVerTriplet.tryParse(rawTag);
    if (latestSemVer == null) {
      throw FormatException('Invalid tag_name in GitHub release: "$rawTag"');
    }

    final String body = (json['body'] ?? '').toString().trim();
    final String releaseDate = _normalizeReleaseDate(
      (json['published_at'] ?? json['created_at'] ?? '').toString(),
    );

    final String rawHtmlUrl = (json['html_url'] ?? '').toString().trim();
    String fallbackWebUrl = defaultOfficialWebUrl;
    if (rawHtmlUrl.isNotEmpty) {
      fallbackWebUrl = endpointGuard.parseAndValidateUrl(rawHtmlUrl).toString();
    }

    String? matchedApkUrl;
    String? matchedApkSha256;
    int? matchedApkSize;

    final Object? assetsRaw = json['assets'];
    if (assetsRaw is List) {
      final List<Map<String, Object?>> apkAssets = <Map<String, Object?>>[];
      for (final Object? item in assetsRaw) {
        if (item is Map) {
          final Map<String, Object?> casted = item.map<String, Object?>(
            (Object? k, Object? v) => MapEntry<String, Object?>('$k', v),
          );
          final String name = (casted['name'] ?? '').toString().trim();
          final String url =
              (casted['browser_download_url'] ?? '').toString().trim();
          if (name.toLowerCase().endsWith('.apk') && url.isNotEmpty) {
            apkAssets.add(casted);
          }
        }
      }

      Map<String, Object?>? chosen;
      for (final Map<String, Object?> asset in apkAssets) {
        final String lowerName =
            (asset['name'] ?? '').toString().trim().toLowerCase();
        if (lowerName.contains('arm64-v8a')) {
          chosen = asset;
          break;
        }
      }
      if (chosen == null) {
        for (final Map<String, Object?> asset in apkAssets) {
          final String lowerName =
              (asset['name'] ?? '').toString().trim().toLowerCase();
          if (lowerName == 'app-release.apk' ||
              lowerName.contains('app-release')) {
            chosen = asset;
            break;
          }
        }
      }
      chosen ??= apkAssets.isEmpty ? null : apkAssets.first;

      if (chosen != null) {
        final String rawDownloadUrl =
            (chosen['browser_download_url'] ?? '').toString().trim();
        matchedApkUrl =
            endpointGuard.parseAndValidateUrl(rawDownloadUrl).toString();
        matchedApkSize = _parseOptionalPositiveInt(chosen['size']);
        final String rawDigest = (chosen['digest'] ?? '').toString().trim();
        matchedApkSha256 = PureDartSha256.tryNormalizeSha256Hex(rawDigest);
        if (matchedApkSha256 == null && body.isNotEmpty) {
          final String assetName = (chosen['name'] ?? '').toString().trim();
          matchedApkSha256 = _extractSha256FromReleaseBody(body, assetName);
        }
      }
    }

    return AppReleaseManifest(
      latestVersion: latestSemVer.canonical,
      latestSemVer: latestSemVer,
      releaseDate: releaseDate,
      releaseNotesZh: body,
      releaseNotesEn: body,
      androidApkUrl: matchedApkUrl,
      androidApkSha256: matchedApkSha256,
      androidApkSizeBytes: matchedApkSize,
      iosAppStoreUrl: defaultIosAppStoreUrl,
      fallbackWebDownloadUrl: fallbackWebUrl,
      source: AppUpdateSourceKind.githubReleasesFallback,
    );
  }

  static int? _parseOptionalPositiveInt(Object? raw) {
    if (raw == null) {
      return null;
    }
    if (raw is int) {
      return raw > 0 ? raw : null;
    }
    if (raw is num) {
      final int asInt = raw.toInt();
      return asInt > 0 ? asInt : null;
    }
    final int? parsed = int.tryParse(raw.toString().trim());
    return (parsed != null && parsed > 0) ? parsed : null;
  }

  static String _normalizeReleaseDate(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.length >= 10 &&
        RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(trimmed)) {
      return trimmed.substring(0, 10);
    }
    return trimmed;
  }

  static String? _extractSha256FromReleaseBody(String body, String assetName) {
    if (assetName.isEmpty) {
      return null;
    }
    final RegExp linePattern = RegExp(
      '([0-9a-fA-F]{64})\\s+\\*?${RegExp.escape(assetName)}',
    );
    final RegExpMatch? match = linePattern.firstMatch(body);
    return match?.group(1)?.toLowerCase();
  }

  @override
  List<Object?> get props => <Object?>[
        latestVersion,
        minRequiredVersion,
        releaseDate,
        releaseNotesZh,
        releaseNotesEn,
        androidApkUrl,
        androidApkSha256,
        androidApkSizeBytes,
        iosAppStoreUrl,
        fallbackWebDownloadUrl,
        source,
      ];
}

/// 版本检查综合判定快照（含语义化比对、强制升级与节流状态）。
@immutable
final class AppUpdateCheckDecision extends Equatable {
  const AppUpdateCheckDecision({
    required this.localVersion,
    required this.hasUpdate,
    required this.isForceUpdate,
    required this.shouldPresentModal,
    this.manifest,
    this.isSuppressedBySnooze = false,
    this.isSuppressedBySkipVersion = false,
    this.errorMessage,
  });

  final String localVersion;
  final bool hasUpdate;
  final bool isForceUpdate;
  final bool shouldPresentModal;
  final AppReleaseManifest? manifest;
  final bool isSuppressedBySnooze;
  final bool isSuppressedBySkipVersion;
  final String? errorMessage;

  bool get isSucceeded => errorMessage == null && manifest != null;

  @override
  List<Object?> get props => <Object?>[
        localVersion,
        hasUpdate,
        isForceUpdate,
        shouldPresentModal,
        manifest,
        isSuppressedBySnooze,
        isSuppressedBySkipVersion,
        errorMessage,
      ];
}

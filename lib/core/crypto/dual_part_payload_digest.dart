import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/network/fortune_api_client.dart';
import 'package:meta/meta.dart';

/// 单件 Multipart `files` 附件摘要项（对齐 `M0-S7` 第二部分有序附件清单：`[index, originalName, byteLength, contentSha256]`）。
@immutable
class AttachmentPartDigestEntry extends Equatable {
  const AttachmentPartDigestEntry({
    required this.index,
    required this.originalName,
    required this.byteLength,
    required this.contentSha256,
  });

  factory AttachmentPartDigestEntry.fromJson(Map<String, Object?> json) {
    return AttachmentPartDigestEntry(
      index: (json['index'] as num?)?.toInt() ?? 0,
      originalName: json['originalName']?.toString() ?? '',
      byteLength: (json['byteLength'] as num?)?.toInt() ?? 0,
      contentSha256: json['contentSha256']?.toString() ?? '',
    );
  }

  final int index;
  final String originalName;
  final int byteLength;
  final String contentSha256;

  Map<String, Object?> toJson() => <String, Object?>{
        'byteLength': byteLength,
        'contentSha256': contentSha256,
        'index': index,
        'originalName': originalName,
      };

  @override
  List<Object?> get props =>
      <Object?>[index, originalName, byteLength, contentSha256];
}

/// `M0-S7` 普通流水与单据分录双部复合 SHA-256 幂等载荷摘要（对齐《卷 A-02 §5.6 #5》与《卷 C-02 M0-S7》）。
///
/// - [dataSha256]：字段名升序、空集合/空值统一归一化、十进制去尾零、`tagIdList / memberIdList` 主键升序后的 `data` JSON SHA-256；
/// - [filesSha256]：按上传顺序 `[index, originalName, byteLength, contentSha256]` 排列的 Multipart `files` 清单 SHA-256；
/// - [compositeSha256]：`SHA-256("$dataSha256::$filesSha256")` 64 位小写十六进制复合摘要。
@immutable
class DualPartPayloadDigest extends Equatable {
  DualPartPayloadDigest({
    required this.dataSha256,
    required this.filesSha256,
    required this.compositeSha256,
    List<AttachmentPartDigestEntry> fileManifest =
        const <AttachmentPartDigestEntry>[],
  }) : fileManifest =
            List<AttachmentPartDigestEntry>.unmodifiable(fileManifest);

  factory DualPartPayloadDigest.fromJson(Map<String, Object?> json) {
    final Object? rawManifest = json['fileManifest'];
    final List<AttachmentPartDigestEntry> manifest = <AttachmentPartDigestEntry>[];
    if (rawManifest is Iterable) {
      for (final Object? item in rawManifest) {
        if (item is Map) {
          manifest.add(
            AttachmentPartDigestEntry.fromJson(
              item.map(
                (Object? k, Object? v) =>
                    MapEntry<String, Object?>(k.toString(), v),
              ),
            ),
          );
        }
      }
    }
    return DualPartPayloadDigest(
      dataSha256: json['dataSha256']?.toString() ?? '',
      filesSha256: json['filesSha256']?.toString() ?? '',
      compositeSha256: json['compositeSha256']?.toString() ?? '',
      fileManifest: manifest,
    );
  }

  final String dataSha256;
  final String filesSha256;
  final String compositeSha256;
  final List<AttachmentPartDigestEntry> fileManifest;

  Map<String, Object?> toJson() => <String, Object?>{
        'compositeSha256': compositeSha256,
        'dataSha256': dataSha256,
        'fileManifest':
            fileManifest.map((AttachmentPartDigestEntry e) => e.toJson()).toList(),
        'filesSha256': filesSha256,
      };

  @override
  List<Object?> get props =>
      <Object?>[dataSha256, filesSha256, compositeSha256, fileManifest];
}

/// `M0-S7` 规范化双部复合 SHA-256 摘要计算器。
@immutable
final class DualPartPayloadHasher {
  const DualPartPayloadHasher();

  static const Set<String> _sortedIdSetKeys = <String>{
    'tagIdList',
    'memberIdList',
  };

  static const Set<String> _decimalNumericKeys = <String>{
    'amount',
    'convertedAmount',
  };

  DualPartPayloadDigest compute({
    required Map<String, Object?> dataJson,
    List<MultipartAttachmentPart> files = const <MultipartAttachmentPart>[],
  }) {
    final Object? canonicalData = _canonicalizeNode(
      dataJson,
      parentKey: null,
    );
    final String canonicalDataText = jsonEncode(canonicalData);
    final String dataSha = _sha256Utf8(canonicalDataText);

    final List<AttachmentPartDigestEntry> manifest =
        <AttachmentPartDigestEntry>[];
    for (int i = 0; i < files.length; i++) {
      final MultipartAttachmentPart part = files[i];
      manifest.add(
        AttachmentPartDigestEntry(
          index: i,
          originalName: part.fileName.trim(),
          byteLength: part.bytes.length,
          contentSha256: _sha256Bytes(part.bytes),
        ),
      );
    }
    final String canonicalFilesText = jsonEncode(
      manifest.map((AttachmentPartDigestEntry e) => e.toJson()).toList(),
    );
    final String filesSha = _sha256Utf8(canonicalFilesText);
    final String compositeSha = _sha256Utf8('$dataSha::$filesSha');

    return DualPartPayloadDigest(
      dataSha256: dataSha,
      filesSha256: filesSha,
      compositeSha256: compositeSha,
      fileManifest: manifest,
    );
  }

  static Object? _canonicalizeNode(Object? raw, {required String? parentKey}) {
    if (raw == null) {
      return null;
    }
    if (raw is Map) {
      final List<String> sortedKeys =
          raw.keys.map((Object? k) => k.toString()).toList()..sort();
      final Map<String, Object?> ordered = <String, Object?>{};
      for (final String k in sortedKeys) {
        final Object? v = raw[k];
        if (v == null) {
          ordered[k] = null;
          continue;
        }
        if (v is Iterable && v.isEmpty) {
          ordered[k] = const <Object?>[];
          continue;
        }
        ordered[k] = _canonicalizeNode(v, parentKey: k);
      }
      return ordered;
    }
    if (raw is Iterable) {
      final List<Object?> items = raw.toList(growable: false);
      if (items.isEmpty) {
        return const <Object?>[];
      }
      if (parentKey != null && _sortedIdSetKeys.contains(parentKey)) {
        final List<int> sortedIds = items
            .map((Object? e) => e is num ? e.toInt() : int.tryParse('$e') ?? 0)
            .toList()
          ..sort();
        return sortedIds;
      }
      return items
          .map((Object? e) => _canonicalizeNode(e, parentKey: null))
          .toList(growable: false);
    }
    if (raw is num) {
      if (parentKey != null && _decimalNumericKeys.contains(parentKey)) {
        return _normalizeDecimalString(raw.toString());
      }
      return raw;
    }
    if (raw is String) {
      if (parentKey != null && _decimalNumericKeys.contains(parentKey)) {
        return _normalizeDecimalString(raw);
      }
      return raw;
    }
    return raw;
  }

  static String _normalizeDecimalString(String raw) {
    final Decimal? parsed = Decimal.tryParse(raw.trim());
    if (parsed == null) {
      return raw.trim();
    }
    if (parsed == Decimal.zero) {
      return '0';
    }
    // Decimal.toString() 自动剥离小数末尾无效零（如 100.00 -> "100"、12.3450 -> "12.345"）。
    return parsed.toString();
  }

  static String _sha256Utf8(String text) =>
      crypto.sha256.convert(utf8.encode(text)).toString().toLowerCase();

  static String _sha256Bytes(Uint8List bytes) =>
      crypto.sha256.convert(bytes).toString().toLowerCase();
}

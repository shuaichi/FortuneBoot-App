import 'dart:math' as math;
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/errors/fortune_failure.dart';
import 'package:fortuneboot/core/network/fortune_api_client.dart';
import 'package:fortuneboot/core/platform/file_picker_port.dart';
import 'package:fortuneboot/domain_shared/master_data/dictionaries_and_insights_contracts.dart';
import 'package:meta/meta.dart';

/// 跨模块共享存量 `FortuneFileVo` Base64 附件保留/待删包装条目（供归物 `PUT /fortune/goods/keeper/modify` 等整组替换接口复用，严守 `L2` 零横向导入）。
///
/// 【工程约束 / 防误报】
/// 服务端 `FortuneGoodsKeeperService.modify` 与 `FortuneBillService.modify` 均执行「先物理删除旧关联附件、再从本次 Multipart `files` 重建」的全量替换策略：
/// - 每条未被确认移除（`!markedForRemoval`）的存量附件，在保存时必须将 `vo.fileDataBase64` 解码回原始二进制字节并与新增附件按序合并上传；
/// - 点击移除需经过二次确认（`pendingRemovalConfirm`），确认移除后置 `markedForRemoval = true`，在正式提交保存前随时支持一键撤销恢复。
@immutable
class ManagedExistingAttachment extends Equatable {
  const ManagedExistingAttachment({
    required this.vo,
    this.pendingRemovalConfirm = false,
    this.markedForRemoval = false,
  });

  final FortuneFileVo vo;

  /// 是否正在等待用户二次确认移除（点击「移除」后置 `true`，点「确认移除」转 `markedForRemoval = true`）。
  final bool pendingRemovalConfirm;

  /// 是否已确认标记为待移除（保存前仍可通过「撤销移除」一键恢复为 `false`）。
  final bool markedForRemoval;

  ManagedExistingAttachment copyWith({
    bool? pendingRemovalConfirm,
    bool? markedForRemoval,
  }) {
    return ManagedExistingAttachment(
      vo: vo,
      pendingRemovalConfirm:
          pendingRemovalConfirm ?? this.pendingRemovalConfirm,
      markedForRemoval: markedForRemoval ?? this.markedForRemoval,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        vo,
        pendingRemovalConfirm,
        markedForRemoval,
      ];
}

/// `L3` 票据与归物实景凭证五重前置校验及 Base64 整组重装器（严格对齐《卷 B-02 §5 第三段》《卷 C-01 §2.3》及 `UI-P7A` 全类型附件兼容规格）。
///
/// 五重前置门禁（任一违规 100% 本地硬拦截，0 网络字节外发）：
/// 1. 受控安全扩展名（图像 `jpg/jpeg/png/gif/bmp/webp` + 文档/归档 `pdf/zip/rar/7z/xlsx/xls/csv/docx/doc/txt`）与一致的可信 MIME 白名单（严防 `spoofed.png` 挂载 `text/html` 等伪装）；
/// 2. 单归物/单账单最多 `<= 10` 件附件（保留旧件 + 新增件合计）；
/// 3. 单个附件原始字节 `<= 5MB`（`5,242,880` bytes）且 `> 0`；
/// 4. 单次请求全部附件原始字节总计 `<= 18MB`（预留 `>= 2MB` Multipart 边界兼容网关 `20MB` 上限）；
/// 5. 文件名长度 `1..127` 字符。
@immutable
class MultipartAttachmentReassembler {
  const MultipartAttachmentReassembler();

  static const AttachmentConstraints _constraints = AttachmentConstraints();

  static const Map<String, String> canonicalMimeByExtension = <String, String>{
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'gif': 'image/gif',
    'bmp': 'image/bmp',
    'webp': 'image/webp',
    'pdf': 'application/pdf',
    'zip': 'application/zip',
    'rar': 'application/vnd.rar',
    '7z': 'application/x-7z-compressed',
    'xlsx':
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'xls': 'application/vnd.ms-excel',
    'csv': 'text/csv',
    'docx':
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'doc': 'application/msword',
    'txt': 'text/plain',
  };

  static const Set<String> _allowedImageMimes = <String>{
    'image/jpeg',
    'image/jpg',
    'image/pjpeg',
    'image/png',
    'image/gif',
    'image/bmp',
    'image/x-ms-bmp',
    'image/webp',
  };

  static const Set<String> allowedExplicitMimes = <String>{
    ..._allowedImageMimes,
    'application/pdf',
    'application/zip',
    'application/x-zip-compressed',
    'multipart/x-zip',
    'application/vnd.rar',
    'application/x-rar-compressed',
    'application/x-7z-compressed',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'application/vnd.ms-excel',
    'text/csv',
    'application/csv',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'application/msword',
    'text/plain',
    'application/octet-stream',
  };

  /// 校验扩展名与显式 MIME 是否兼容（例如 `.png` 绝不允许配 `text/html` 或 `text/plain` 伪装）。
  static bool isExplicitMimeCompatibleWithExtension({
    required String extension,
    required String cleanMime,
  }) {
    if (!allowedExplicitMimes.contains(cleanMime)) {
      return false;
    }
    if (cleanMime == 'application/octet-stream') {
      return true;
    }
    if (AttachmentConstraints.rasterImageExtensions.contains(extension)) {
      return _allowedImageMimes.contains(cleanMime);
    }
    if (extension == 'pdf') {
      return cleanMime == 'application/pdf';
    }
    return !_allowedImageMimes.contains(cleanMime);
  }

  /// 校验「未标记移除的存量 Base64 附件 + 新选本地附件」合并批次；合法返回 `null`，违规返回具体 [ValidationFailure]。
  ValidationFailure? validateCombined({
    required List<ManagedExistingAttachment> existingAttachments,
    required List<PickedAttachmentDescriptor> newAttachments,
  }) {
    final List<ManagedExistingAttachment> keptExisting = existingAttachments
        .where((ManagedExistingAttachment e) => !e.markedForRemoval)
        .toList(growable: false);

    final int totalCount = keptExisting.length + newAttachments.length;
    if (totalCount > AttachmentConstraints.maxAttachmentsPerOwner) {
      return ValidationFailure(
        '单个归物最多绑定 ${AttachmentConstraints.maxAttachmentsPerOwner} 个附件（当前保留 ${keptExisting.length} 个 + 新增 ${newAttachments.length} 个 = $totalCount 个）',
      );
    }

    int batchTotalBytes = 0;

    for (final ManagedExistingAttachment retained in keptExisting) {
      final Uint8List? decoded = retained.vo.tryDecodeBytes();
      if (decoded == null || decoded.isEmpty) {
        return ValidationFailure(
          '原有附件「${retained.vo.originalName}」内容无法读取，请移除后重新上传',
        );
      }
      final int effectiveSize =
          math.max(retained.vo.sizeBytes, decoded.length);
      final ValidationFailure? itemErr = validateSingleFileMeta(
        fileName: retained.vo.originalName,
        sizeBytes: effectiveSize,
        rawMimeType: retained.vo.contentType,
        isExistingServerAttachment: true,
      );
      if (itemErr != null) {
        return itemErr;
      }
      batchTotalBytes += decoded.length;
      if (batchTotalBytes >
          AttachmentConstraints.maxBatchTotalAttachmentBytes) {
        return ValidationFailure(
          '单次提交全部附件原始总字节不能超过 18MB（当前累计 $batchTotalBytes bytes）',
        );
      }
    }

    for (final PickedAttachmentDescriptor picked in newAttachments) {
      if (picked.bytes.isEmpty || picked.sizeBytes <= 0) {
        return ValidationFailure('新增附件「${picked.fileName}」内容为空（0 字节）');
      }
      final int effectiveSize = math.max(picked.sizeBytes, picked.bytes.length);
      final ValidationFailure? itemErr = validateSingleFileMeta(
        fileName: picked.fileName,
        sizeBytes: effectiveSize,
        rawMimeType: picked.mimeType,
      );
      if (itemErr != null) {
        return itemErr;
      }
      batchTotalBytes += effectiveSize;
      if (batchTotalBytes >
          AttachmentConstraints.maxBatchTotalAttachmentBytes) {
        return ValidationFailure(
          '单次提交全部附件原始总字节不能超过 18MB（当前累计 $batchTotalBytes bytes）',
        );
      }
    }

    return null;
  }

  /// 执行五重门禁校验并将「保留旧附件 Base64 解码字节 + 新增本地附件字节」按序组装为 Multipart `@RequestPart("files")`。
  List<MultipartAttachmentPart> reassembleOrThrow({
    required List<ManagedExistingAttachment> existingAttachments,
    required List<PickedAttachmentDescriptor> newAttachments,
  }) {
    final ValidationFailure? failure = validateCombined(
      existingAttachments: existingAttachments,
      newAttachments: newAttachments,
    );
    if (failure != null) {
      throw failure;
    }

    final List<MultipartAttachmentPart> parts = <MultipartAttachmentPart>[];
    for (final ManagedExistingAttachment retained in existingAttachments) {
      if (retained.markedForRemoval) {
        continue;
      }
      final Uint8List decoded = retained.vo.tryDecodeBytes()!;
      final String cleanName = retained.vo.originalName.trim();
      final String ext = _constraints.extractLowerExtension(cleanName);
      parts.add(
        MultipartAttachmentPart(
          fileName: cleanName,
          bytes: decoded,
          mimeType: resolveCanonicalMime(
            extension: ext,
            explicitMime: retained.vo.contentType,
          ),
        ),
      );
    }

    for (final PickedAttachmentDescriptor picked in newAttachments) {
      final String cleanName = picked.fileName.trim();
      final String ext = _constraints.extractLowerExtension(cleanName);
      parts.add(
        MultipartAttachmentPart(
          fileName: cleanName,
          bytes: picked.bytes,
          mimeType: resolveCanonicalMime(
            extension: ext,
            explicitMime: picked.mimeType,
          ),
        ),
      );
    }

    return List<MultipartAttachmentPart>.unmodifiable(parts);
  }

  ValidationFailure? validateSingleFileMeta({
    required String fileName,
    required int sizeBytes,
    String? rawMimeType,
    bool isExistingServerAttachment = false,
  }) {
    final String trimmed = fileName.trim();
    if (trimmed.isEmpty ||
        trimmed.length > AttachmentConstraints.maxFileNameLength ||
        trimmed.runes.length > AttachmentConstraints.maxFileNameLength) {
      return ValidationFailure(
        '附件文件名长度须在 1~${AttachmentConstraints.maxFileNameLength} 字符之间（当前 ${trimmed.runes.length} 字符）',
      );
    }

    final String ext = _constraints.extractLowerExtension(trimmed);
    if (!isExistingServerAttachment &&
        !AttachmentConstraints.allowedReceiptExtensions.contains(ext)) {
      return ValidationFailure(
        '不支持的附件格式「${ext.isEmpty ? trimmed : ".$ext"}」',
      );
    }

    if (!isExistingServerAttachment &&
        rawMimeType != null &&
        rawMimeType.trim().isNotEmpty) {
      final String cleanMime =
          rawMimeType.trim().toLowerCase().split(';').first.trim();
      if (!isExplicitMimeCompatibleWithExtension(
        extension: ext,
        cleanMime: cleanMime,
      )) {
        return ValidationFailure(
          '附件「$trimmed」的文件格式不受支持，已跳过上传',
        );
      }
    }

    if (sizeBytes <= 0 ||
        sizeBytes > AttachmentConstraints.maxSingleAttachmentBytes) {
      return ValidationFailure(
        '单个附件大小不能超过 5MB：「$trimmed」当前为 $sizeBytes bytes',
      );
    }

    return null;
  }

  static String resolveCanonicalMime({
    required String extension,
    String? explicitMime,
  }) {
    final String cleanExplicit =
        (explicitMime ?? '').trim().toLowerCase().split(';').first.trim();
    if (cleanExplicit.isNotEmpty &&
        cleanExplicit != 'application/octet-stream' &&
        allowedExplicitMimes.contains(cleanExplicit)) {
      return cleanExplicit;
    }
    return canonicalMimeByExtension[extension] ?? 'application/octet-stream';
  }
}

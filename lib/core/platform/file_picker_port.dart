import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// 票据附件五重前置门禁规范常量与校验器（严格对齐《卷 A-02 §6》《卷 B-02 §3.2》《卷 C-01 §2.3 & §4.1》）。
@immutable
class AttachmentConstraints {
  const AttachmentConstraints();

  /// 服务端 `FortuneFileModel.java:35-47` 法定 7 类票据扩展名白名单。
  static const Set<String> allowedReceiptExtensions = <String>{
    'jpg',
    'jpeg',
    'png',
    'gif',
    'bmp',
    'webp',
    'pdf',
  };

  /// 导入账单 Excel 允许扩展名。
  static const Set<String> allowedImportSpreadsheetExtensions = <String>{
    'xlsx',
    'xls',
  };

  /// 单笔流水 / 单个归物最大附件件数（`MAX_FILES_PER_OWNER = 10`）。
  static const int maxAttachmentsPerOwner = 10;

  /// 单个附件原始字节上限：`5 MB`（`5,242,880` bytes）。
  static const int maxSingleAttachmentBytes = 5 * 1024 * 1024;

  /// 单次请求全部附件原始总字节上限：`18 MB`（预留 >= 2MB Multipart 开销兼容网关 `20MB` 上限）。
  static const int maxBatchTotalAttachmentBytes = 18 * 1024 * 1024;

  /// 文件名最大字符长度：`127`。
  static const int maxFileNameLength = 127;

  /// 执行票据附件批次五重前置校验。
  AttachmentValidationResult validateBatch(
    List<PickedAttachmentDescriptor> attachments,
  ) {
    if (attachments.length > maxAttachmentsPerOwner) {
      return AttachmentValidationResult.invalid(
        AttachmentViolationKind.exceedsMaxCount,
        '单笔最多上传 $maxAttachmentsPerOwner 个附件（当前 ${attachments.length} 个）',
      );
    }

    int totalBytes = 0;
    for (final PickedAttachmentDescriptor item in attachments) {
      final String trimmedName = item.fileName.trim();
      if (trimmedName.isEmpty || trimmedName.length > maxFileNameLength) {
        return AttachmentValidationResult.invalid(
          AttachmentViolationKind.invalidFileNameLength,
          '附件文件名长度须在 1~$maxFileNameLength 字符内: "$trimmedName"',
        );
      }

      final String ext = extractLowerExtension(trimmedName);
      if (!allowedReceiptExtensions.contains(ext)) {
        return AttachmentValidationResult.invalid(
          AttachmentViolationKind.unsupportedExtension,
          '不支持的附件扩展名 ".$ext"（仅允许 ${allowedReceiptExtensions.join('/')}）',
        );
      }

      if (item.sizeBytes <= 0 || item.sizeBytes > maxSingleAttachmentBytes) {
        return AttachmentValidationResult.invalid(
          AttachmentViolationKind.exceedsSingleFileSize,
          '单个附件大小须大于 0 且不超过 5MB: "$trimmedName" (${item.sizeBytes} bytes)',
        );
      }

      totalBytes += item.sizeBytes;
      if (totalBytes > maxBatchTotalAttachmentBytes) {
        return AttachmentValidationResult.invalid(
          AttachmentViolationKind.exceedsBatchTotalSize,
          '整单附件总大小不能超过 18MB（当前累计 $totalBytes bytes）',
        );
      }
    }

    return AttachmentValidationResult.valid(totalBytes: totalBytes);
  }

  String extractLowerExtension(String fileName) {
    final int dotIndex = fileName.lastIndexOf('.');
    if (dotIndex <= 0 || dotIndex == fileName.length - 1) {
      return '';
    }
    return fileName.substring(dotIndex + 1).toLowerCase();
  }
}

enum AttachmentViolationKind {
  exceedsMaxCount,
  invalidFileNameLength,
  unsupportedExtension,
  exceedsSingleFileSize,
  exceedsBatchTotalSize,
}

@immutable
class AttachmentValidationResult extends Equatable {
  const AttachmentValidationResult._({
    required this.isValid,
    this.totalBytes = 0,
    this.violationKind,
    this.errorMessage,
  });

  const AttachmentValidationResult.valid({required int totalBytes})
      : this._(isValid: true, totalBytes: totalBytes);

  const AttachmentValidationResult.invalid(
    AttachmentViolationKind kind,
    String message,
  ) : this._(isValid: false, violationKind: kind, errorMessage: message);

  final bool isValid;
  final int totalBytes;
  final AttachmentViolationKind? violationKind;
  final String? errorMessage;

  @override
  List<Object?> get props => <Object?>[
        isValid,
        totalBytes,
        violationKind,
        errorMessage,
      ];
}

@immutable
class PickedAttachmentDescriptor extends Equatable {
  const PickedAttachmentDescriptor({
    required this.fileName,
    required this.sizeBytes,
    required this.bytes,
    this.mimeType,
  });

  final String fileName;
  final int sizeBytes;
  final Uint8List bytes;
  final String? mimeType;

  @override
  List<Object?> get props => <Object?>[fileName, sizeBytes, bytes, mimeType];
}

/// 三端零宽泛存储权限文件选取端口抽象（Photo Picker / SAF / UIDocumentPicker / OHOS Picker）。
abstract interface class FilePickerPort {
  Future<List<PickedAttachmentDescriptor>> pickReceiptAttachments({
    int remainingQuota = AttachmentConstraints.maxAttachmentsPerOwner,
  });

  Future<PickedAttachmentDescriptor?> pickImportExcelFile();
}

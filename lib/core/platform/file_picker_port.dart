import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// 三端原生相册与本地文档分流选取通道名（`iOS PHPicker / UIDocumentPicker`、`Android Image Picker / SAF`、`HarmonyOS PhotoViewPicker / DocumentViewPicker`）。
const String kMediaPickerChannelName = 'com.fortuneboot/media_picker';

/// 票据与表格附件前置五重强校验约束（《卷 C-01 §4.3 #1~5》）。
@immutable
class AttachmentConstraints {
  const AttachmentConstraints();

  static const int maxAttachmentsPerOwner = 10;
  static const int maxSingleAttachmentBytes = 5 * 1024 * 1024;
  static const int maxBatchTotalAttachmentBytes = 18 * 1024 * 1024;
  static const int maxFileNameLength = 127;

  static const Set<String> allowedReceiptExtensions = <String>{
    'jpg',
    'jpeg',
    'png',
    'gif',
    'bmp',
    'webp',
    'pdf',
    'zip',
    'rar',
    '7z',
    'xlsx',
    'xls',
    'csv',
    'docx',
    'doc',
    'txt',
  };

  static const Set<String> rasterImageExtensions = <String>{
    'jpg',
    'jpeg',
    'png',
    'gif',
    'bmp',
    'webp',
  };

  static const Set<String> allowedImportSpreadsheetExtensions = <String>{
    'xlsx',
    'xls',
  };

  String extractLowerExtension(String fileName) {
    final String trimmed = fileName.trim();
    final int dot = trimmed.lastIndexOf('.');
    if (dot <= 0 || dot == trimmed.length - 1) {
      return '';
    }
    return trimmed.substring(dot + 1).toLowerCase();
  }

  /// 对整批待挂接票据附件执行五重前置校验（数量、文件名长度、扩展名白名单、单件 <= 5MB、整单 <= 18MB）。
  AttachmentValidationResult validateBatch(
    List<PickedAttachmentDescriptor> attachments, {
    int existingCount = 0,
    int existingTotalBytes = 0,
  }) {
    if (existingCount + attachments.length > maxAttachmentsPerOwner) {
      return AttachmentValidationResult.invalid(
        AttachmentViolationKind.exceedsMaxCount,
        '单笔单据最多仅支持上传 $maxAttachmentsPerOwner 个附件（当前已选 ${existingCount + attachments.length} 个）',
      );
    }

    int batchBytes = existingTotalBytes;
    for (final PickedAttachmentDescriptor item in attachments) {
      final String cleanName = item.fileName.trim();
      if (cleanName.isEmpty || cleanName.length > maxFileNameLength) {
        return AttachmentValidationResult.invalid(
          AttachmentViolationKind.invalidFileNameLength,
          '附件文件名长度须在 1~$maxFileNameLength 个字符以内: "$cleanName"',
        );
      }

      final String ext = extractLowerExtension(cleanName);
      if (!allowedReceiptExtensions.contains(ext)) {
        return AttachmentValidationResult.invalid(
          AttachmentViolationKind.unsupportedExtension,
          '不支持该附件格式 (.$ext)，仅允许常见图片、PDF、Office 文档与压缩归档',
        );
      }

      if (item.mimeType != null &&
          item.mimeType!.trim().isNotEmpty &&
          rasterImageExtensions.contains(ext)) {
        final String lowerMime = item.mimeType!.trim().toLowerCase();
        if (lowerMime.startsWith('application/x-msdownload') ||
            lowerMime.startsWith('application/x-executable') ||
            lowerMime.startsWith('text/html')) {
          return AttachmentValidationResult.invalid(
            AttachmentViolationKind.unsupportedExtension,
            '检测到附件 MIME 类型与图片扩展名不符 ($lowerMime): "$cleanName"',
          );
        }
      }

      final int effectiveSize =
          item.sizeBytes > 0 ? item.sizeBytes : item.bytes.length;
      if (effectiveSize > maxSingleAttachmentBytes) {
        return AttachmentValidationResult.invalid(
          AttachmentViolationKind.exceedsSingleFileSize,
          '单个附件大小不能超过 5 MB: "$cleanName"',
        );
      }
      batchBytes += effectiveSize;
    }

    if (batchBytes > maxBatchTotalAttachmentBytes) {
      return const AttachmentValidationResult.invalid(
        AttachmentViolationKind.exceedsBatchTotalSize,
        '单笔流水全部附件累计总大小不能超过 18 MB',
      );
    }

    return AttachmentValidationResult.valid(totalBytes: batchBytes);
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

/// 三端零宽泛存储权限文件与相册分流选取端口抽象：
/// - `pickImageFromGallery`：直接拉起系统手机相册（iOS `PHPickerViewController` / Android Image Picker / HarmonyOS `PhotoViewPicker`）；
/// - `pickDocumentFile`：拉起本地文件/文档管理器（iOS `UIDocumentPickerViewController` / Android `ACTION_OPEN_DOCUMENT` / HarmonyOS `DocumentViewPicker`）。
abstract interface class FilePickerPort {
  /// 从系统手机相册直接选取图片（零相册宽泛读写权限弹窗）。
  Future<List<PickedAttachmentDescriptor>> pickImageFromGallery({
    int maxImages = 1,
  });

  /// 从本地文件管理器选取 PDF、电子发票、表格、压缩包或文档。
  Future<List<PickedAttachmentDescriptor>> pickDocumentFile({
    int remainingQuota = AttachmentConstraints.maxAttachmentsPerOwner,
  });

  /// 通用票据附件选取（兼容历史调用点，默认委托至 `pickDocumentFile`）。
  Future<List<PickedAttachmentDescriptor>> pickReceiptAttachments({
    int remainingQuota = AttachmentConstraints.maxAttachmentsPerOwner,
  });

  Future<PickedAttachmentDescriptor?> pickImportExcelFile();
}

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:file_selector/file_selector.dart' as fs;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:fortuneboot/core/platform/document_export_port.dart';
import 'package:fortuneboot/core/platform/file_picker_port.dart';
import 'package:fortuneboot/core/platform/image_save_port.dart';
import 'package:fortuneboot_ohos_security/fortuneboot_ohos_security.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 可注入系统相册保存回调（便于在无真机环境进行单元测试）。
typedef NativeGalleryImageSaver = Future<Map<Object?, Object?>?> Function(
  Uint8List pngBytes,
  String name,
);

/// L1 三端零宽泛存储权限相册与文档分流选取适配器：
/// - 优先通过原生 `com.fortuneboot/media_picker` 通道直达 iOS `PHPickerViewController` / `UIDocumentPickerViewController`、
///   Android 系统图像选择器 / `ACTION_OPEN_DOCUMENT`、HarmonyOS `PhotoViewPicker` / `DocumentViewPicker`；
/// - 桌面或无原生通道环境自动无损回退至 `image_picker` / `file_selector` / `file_picker`，并统一执行五重附件门禁校验。
class PlatformFilePickerAdapter implements FilePickerPort {
  PlatformFilePickerAdapter({
    AttachmentConstraints constraints = const AttachmentConstraints(),
    MethodChannel? mediaChannel,
    ImagePicker? imagePicker,
    FilePicker? filePicker,
    String? operatingSystemOverride,
    Future<List<fs.XFile>> Function(List<fs.XTypeGroup> groups)?
        openMultipleFilesOverride,
    Future<fs.XFile?> Function(List<fs.XTypeGroup> groups)?
        openSingleFileOverride,
  })  : _constraints = constraints,
        _mediaChannel =
            mediaChannel ?? const MethodChannel(kMediaPickerChannelName),
        _imagePicker = imagePicker,
        _filePicker = filePicker,
        _operatingSystemOverride = operatingSystemOverride,
        _openMultipleFilesOverride = openMultipleFilesOverride,
        _openSingleFileOverride = openSingleFileOverride;

  final AttachmentConstraints _constraints;
  final MethodChannel _mediaChannel;
  final ImagePicker? _imagePicker;
  final FilePicker? _filePicker;
  final String? _operatingSystemOverride;
  final Future<List<fs.XFile>> Function(List<fs.XTypeGroup> groups)?
      _openMultipleFilesOverride;
  final Future<fs.XFile?> Function(List<fs.XTypeGroup> groups)?
      _openSingleFileOverride;

  String get _effectiveOs {
    final String? osOverride = _operatingSystemOverride;
    if (osOverride != null) {
      return osOverride;
    }
    return kIsWeb ? 'web' : Platform.operatingSystem;
  }

  bool get _isOhos => _effectiveOs == 'ohos';

  bool get _supportsNativeMediaChannel {
    if (_openMultipleFilesOverride != null) {
      return false;
    }
    final String os = _effectiveOs;
    return os == 'ios' || os == 'android' || os == 'ohos';
  }

  @override
  Future<List<PickedAttachmentDescriptor>> pickImageFromGallery({
    int maxImages = 1,
  }) async {
    final int safeQuota = maxImages.clamp(
      0,
      AttachmentConstraints.maxAttachmentsPerOwner,
    );
    if (safeQuota <= 0) {
      throw const FormatException('当前单据附件数量已达 10 件上限');
    }

    List<PickedAttachmentDescriptor>? nativePicked;
    if (_supportsNativeMediaChannel) {
      nativePicked = await _tryInvokeNativeMediaChannel(
        method: 'pickImageFromGallery',
        arguments: <String, Object?>{'maxImages': safeQuota},
      );
    }

    List<PickedAttachmentDescriptor> descriptors;
    if (nativePicked != null) {
      descriptors = nativePicked;
    } else {
      descriptors = await _fallbackPickGalleryImages(safeQuota: safeQuota);
    }

    if (descriptors.isEmpty) {
      return const <PickedAttachmentDescriptor>[];
    }
    return _validatePickedBatch(descriptors: descriptors, safeQuota: safeQuota);
  }

  @override
  Future<List<PickedAttachmentDescriptor>> pickDocumentFile({
    int remainingQuota = AttachmentConstraints.maxAttachmentsPerOwner,
  }) async {
    final int safeQuota = remainingQuota.clamp(
      0,
      AttachmentConstraints.maxAttachmentsPerOwner,
    );
    if (safeQuota <= 0) {
      throw const FormatException('当前单据附件数量已达 10 件上限');
    }

    List<PickedAttachmentDescriptor>? nativePicked;
    if (_supportsNativeMediaChannel) {
      nativePicked = await _tryInvokeNativeMediaChannel(
        method: 'pickDocumentFile',
        arguments: <String, Object?>{'maxFiles': safeQuota},
      );
    }

    final List<PickedAttachmentDescriptor> descriptors = nativePicked ??
        await _fallbackPickDocumentFiles(safeQuota: safeQuota);

    if (descriptors.isEmpty) {
      return const <PickedAttachmentDescriptor>[];
    }
    return _validatePickedBatch(descriptors: descriptors, safeQuota: safeQuota);
  }

  @override
  Future<List<PickedAttachmentDescriptor>> pickReceiptAttachments({
    int remainingQuota = AttachmentConstraints.maxAttachmentsPerOwner,
  }) {
    return pickDocumentFile(remainingQuota: remainingQuota);
  }

  Future<List<PickedAttachmentDescriptor>?> _tryInvokeNativeMediaChannel({
    required String method,
    required Map<String, Object?> arguments,
  }) async {
    try {
      final List<Object?>? rawList =
          await _mediaChannel.invokeListMethod<Object?>(method, arguments);
      if (rawList == null) {
        return const <PickedAttachmentDescriptor>[];
      }
      final List<PickedAttachmentDescriptor> parsed =
          <PickedAttachmentDescriptor>[];
      for (final Object? entry in rawList) {
        if (entry is! Map<Object?, Object?>) {
          continue;
        }
        final Object? rawBytes = entry['bytes'];
        if (rawBytes is! Uint8List || rawBytes.isEmpty) {
          continue;
        }
        final String fileName =
            (entry['fileName']?.toString() ?? '').trim().isNotEmpty
                ? entry['fileName']!.toString().trim()
                : 'picked_attachment.jpg';
        final int sizeBytes = (entry['sizeBytes'] is int)
            ? entry['sizeBytes']! as int
            : rawBytes.length;
        final String? mimeType = entry['mimeType']?.toString() ??
            lookupMimeType(fileName);
        parsed.add(
          PickedAttachmentDescriptor(
            fileName: fileName,
            sizeBytes: sizeBytes,
            bytes: rawBytes,
            mimeType: mimeType,
          ),
        );
      }
      return parsed;
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      if (e.code == 'UNSUPPORTED') {
        return null;
      }
      rethrow;
    }
  }

  Future<List<PickedAttachmentDescriptor>> _fallbackPickGalleryImages({
    required int safeQuota,
  }) async {
    final List<String> imageExts =
        AttachmentConstraints.rasterImageExtensions.toList(growable: false);
    final Future<List<fs.XFile>> Function(List<fs.XTypeGroup>)? multiOverride =
        _openMultipleFilesOverride;
    if (multiOverride != null || _isOhos || kIsWeb || Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
      final fs.XTypeGroup imageGroup = fs.XTypeGroup(
        label: 'GalleryImages',
        extensions: imageExts,
      );
      final Future<fs.XFile?> Function(List<fs.XTypeGroup>)? singleOverride = _openSingleFileOverride;
      if (safeQuota == 1 && singleOverride != null) {
        final fs.XFile? one =
            await singleOverride(<fs.XTypeGroup>[imageGroup]);
        if (one == null) {
          return const <PickedAttachmentDescriptor>[];
        }
        final Uint8List bytes = await one.readAsBytes();
        final String name =
            one.name.isNotEmpty ? one.name : p.basename(one.path);
        return <PickedAttachmentDescriptor>[
          PickedAttachmentDescriptor(
            fileName: name,
            sizeBytes: bytes.length,
            bytes: bytes,
            mimeType: one.mimeType ?? lookupMimeType(name),
          ),
        ];
      }
      final List<fs.XFile> files = multiOverride != null
          ? await multiOverride(<fs.XTypeGroup>[imageGroup])
          : await fs.openFiles(acceptedTypeGroups: <fs.XTypeGroup>[imageGroup]);
      final List<PickedAttachmentDescriptor> out =
          <PickedAttachmentDescriptor>[];
      for (final fs.XFile xfile in files.take(safeQuota)) {
        final String resolvedName =
            xfile.name.isNotEmpty ? xfile.name : p.basename(xfile.path);
        final Uint8List data = await xfile.readAsBytes();
        out.add(
          PickedAttachmentDescriptor(
            fileName: resolvedName,
            sizeBytes: data.length,
            bytes: data,
            mimeType: xfile.mimeType ?? lookupMimeType(resolvedName),
          ),
        );
      }
      return out;
    }

    final ImagePicker picker = _imagePicker ?? ImagePicker();
    if (safeQuota > 1) {
      final List<XFile> pickedList = await picker.pickMultiImage();
      final List<PickedAttachmentDescriptor> out =
          <PickedAttachmentDescriptor>[];
      for (final XFile picked in pickedList.take(safeQuota)) {
        final Uint8List bytes = await picked.readAsBytes();
        out.add(
          PickedAttachmentDescriptor(
            fileName: picked.name,
            sizeBytes: bytes.length,
            bytes: bytes,
            mimeType: picked.mimeType ?? lookupMimeType(picked.name),
          ),
        );
      }
      return out;
    }

    final XFile? picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) {
      return const <PickedAttachmentDescriptor>[];
    }
    final Uint8List bytes = await picked.readAsBytes();
    return <PickedAttachmentDescriptor>[
      PickedAttachmentDescriptor(
        fileName: picked.name,
        sizeBytes: bytes.length,
        bytes: bytes,
        mimeType: picked.mimeType ?? lookupMimeType(picked.name),
      ),
    ];
  }

  Future<List<PickedAttachmentDescriptor>> _fallbackPickDocumentFiles({
    required int safeQuota,
  }) async {
    final List<String> allowedExts =
        AttachmentConstraints.allowedReceiptExtensions.toList(growable: false);
    final List<PickedAttachmentDescriptor> descriptors =
        <PickedAttachmentDescriptor>[];

    final Future<List<fs.XFile>> Function(List<fs.XTypeGroup>)? multiOverride =
        _openMultipleFilesOverride;
    if (multiOverride != null || _isOhos) {
      final fs.XTypeGroup receiptGroup = fs.XTypeGroup(
        label: 'ReceiptAttachments',
        extensions: allowedExts,
      );
      final List<fs.XFile> files = multiOverride != null
          ? await multiOverride(<fs.XTypeGroup>[receiptGroup])
          : await fs.openFiles(acceptedTypeGroups: <fs.XTypeGroup>[receiptGroup]);
      for (final fs.XFile xfile in files) {
        final String resolvedName =
            xfile.name.isNotEmpty ? xfile.name : p.basename(xfile.path);
        final Uint8List data = await xfile.readAsBytes();
        descriptors.add(
          PickedAttachmentDescriptor(
            fileName: resolvedName,
            sizeBytes: data.length,
            bytes: data,
            mimeType: xfile.mimeType ?? lookupMimeType(resolvedName),
          ),
        );
      }
    } else {
      final FilePicker picker = _filePicker ?? FilePicker.platform;
      final FilePickerResult? result = await picker.pickFiles(
        type: FileType.custom,
        allowedExtensions: allowedExts,
        allowMultiple: safeQuota > 1,
        withData: true,
      );
      if (result == null || result.files.isEmpty) {
        return const <PickedAttachmentDescriptor>[];
      }
      for (final PlatformFile pf in result.files) {
        final Uint8List data = pf.bytes ??
            (pf.path != null
                ? await File(pf.path!).readAsBytes()
                : Uint8List(0));
        descriptors.add(
          PickedAttachmentDescriptor(
            fileName: pf.name,
            sizeBytes: data.length,
            bytes: data,
            mimeType: lookupMimeType(pf.name),
          ),
        );
      }
    }
    return descriptors;
  }

  List<PickedAttachmentDescriptor> _validatePickedBatch({
    required List<PickedAttachmentDescriptor> descriptors,
    required int safeQuota,
  }) {
    if (descriptors.length > safeQuota) {
      throw FormatException(
        '所选附件数 (${descriptors.length}) 超出当前剩余配额 ($safeQuota)',
      );
    }
    final AttachmentValidationResult validation =
        _constraints.validateBatch(descriptors);
    if (!validation.isValid) {
      throw FormatException(validation.errorMessage ?? '票据附件五重门禁校验未通过');
    }
    return descriptors;
  }

  /// 从系统相机或无权限 Photo Picker 采集单张票据照片并执行五重附件门禁校验。
  Future<PickedAttachmentDescriptor?> pickSingleReceiptImage({
    ImageSource source = ImageSource.gallery,
  }) async {
    if (source == ImageSource.gallery) {
      final List<PickedAttachmentDescriptor> list =
          await pickImageFromGallery();
      return list.isEmpty ? null : list.first;
    }
    final ImagePicker picker = _imagePicker ?? ImagePicker();
    final XFile? picked = await picker.pickImage(source: source);
    if (picked == null) {
      return null;
    }
    final Uint8List bytes = await picked.readAsBytes();
    final PickedAttachmentDescriptor descriptor = PickedAttachmentDescriptor(
      fileName: picked.name,
      sizeBytes: bytes.length,
      bytes: bytes,
      mimeType: picked.mimeType ?? lookupMimeType(picked.name),
    );
    final AttachmentValidationResult validation =
        _constraints.validateBatch(<PickedAttachmentDescriptor>[descriptor]);
    if (!validation.isValid) {
      throw FormatException(validation.errorMessage ?? '票据附件校验未通过');
    }
    return descriptor;
  }

  @override
  Future<PickedAttachmentDescriptor?> pickImportExcelFile() async {
    final List<String> excelExts = AttachmentConstraints
        .allowedImportSpreadsheetExtensions
        .toList(growable: false);
    final fs.XTypeGroup excelGroup = fs.XTypeGroup(
      label: 'ExcelWorkbook',
      extensions: excelExts,
    );

    final Future<fs.XFile?> Function(List<fs.XTypeGroup>)? singleOverride =
        _openSingleFileOverride;
    final fs.XFile? picked = singleOverride != null
        ? await singleOverride(<fs.XTypeGroup>[excelGroup])
        : await fs.openFile(acceptedTypeGroups: <fs.XTypeGroup>[excelGroup]);
    if (picked == null) {
      return null;
    }

    final String ext = _constraints.extractLowerExtension(picked.name);
    if (!AttachmentConstraints.allowedImportSpreadsheetExtensions
        .contains(ext)) {
      throw FormatException('仅支持导入 .xlsx 或 .xls 账单表格: "${picked.name}"');
    }
    final Uint8List bytes = await picked.readAsBytes();
    if (bytes.isEmpty) {
      throw FormatException('导入表格文件为空: "${picked.name}"');
    }
    return PickedAttachmentDescriptor(
      fileName: picked.name,
      sizeBytes: bytes.length,
      bytes: bytes,
      mimeType: picked.mimeType ?? lookupMimeType(picked.name),
    );
  }
}

/// L1 三端系统相册图片保存适配器（统计长图与配对二维码保存）。
class PlatformImageSaveAdapter implements ImageSavePort {
  PlatformImageSaveAdapter({
    FortunebootOhosSecurity? ohosSecurity,
    NativeGalleryImageSaver? gallerySaverOverride,
    String? operatingSystemOverride,
  })  : _ohosSecurity = ohosSecurity ?? FortunebootOhosSecurity(),
        _gallerySaverOverride = gallerySaverOverride,
        _operatingSystemOverride = operatingSystemOverride;

  final FortunebootOhosSecurity _ohosSecurity;
  final NativeGalleryImageSaver? _gallerySaverOverride;
  final String? _operatingSystemOverride;

  bool get _isOhos {
    if (_operatingSystemOverride != null) {
      return _operatingSystemOverride == 'ohos';
    }
    return !kIsWeb && Platform.operatingSystem == 'ohos';
  }

  @override
  Future<ImageSaveResult> savePngToGallery({
    required Uint8List pngBytes,
    required String suggestedFileName,
  }) async {
    if (pngBytes.isEmpty) {
      return const ImageSaveResult(
        outcome: ImageSaveOutcome.storageFailure,
        errorMessage: '待保存图像字节流为空',
      );
    }

    final String cleanName = _sanitizeFileName(
      suggestedFileName,
      requiredExtension: 'png',
    );

    if (_isOhos) {
      try {
        final bool saved = await _ohosSecurity.saveImageToGallery(
          bytes: pngBytes,
          fileName: cleanName,
        );
        return ImageSaveResult(
          outcome: saved ? ImageSaveOutcome.saved : ImageSaveOutcome.canceled,
          savedIdentifierOrUri: saved ? cleanName : null,
        );
      } on PlatformException catch (e) {
        final bool denied = e.code.toLowerCase().contains('permission') ||
            (e.message?.toLowerCase().contains('permission') ?? false);
        return ImageSaveResult(
          outcome: denied
              ? ImageSaveOutcome.permissionDenied
              : ImageSaveOutcome.storageFailure,
          errorMessage: e.message ?? e.code,
        );
      } on Object catch (e) {
        return ImageSaveResult(
          outcome: ImageSaveOutcome.storageFailure,
          errorMessage: '$e',
        );
      }
    }

    try {
      final NativeGalleryImageSaver? saverOverride = _gallerySaverOverride;
      final Map<Object?, Object?>? rawResult = saverOverride != null
          ? await saverOverride(pngBytes, cleanName)
          : (await ImageGallerySaverPlus.saveImage(
              pngBytes,
              name: cleanName,
              quality: 100,
              isReturnImagePathOfIOS: true,
            ) as Map<Object?, Object?>?);

      final bool ok =
          rawResult != null &&
          (rawResult['isSuccess'] == true || rawResult['filePath'] != null);
      if (!ok) {
        return ImageSaveResult(
          outcome: ImageSaveOutcome.storageFailure,
          errorMessage: rawResult?['errorMessage']?.toString() ?? '相册写入未成功',
        );
      }
      return ImageSaveResult(
        outcome: ImageSaveOutcome.saved,
        savedIdentifierOrUri: rawResult['filePath']?.toString() ?? cleanName,
      );
    } on PlatformException catch (e) {
      final bool denied = e.code.toLowerCase().contains('permission');
      return ImageSaveResult(
        outcome: denied
            ? ImageSaveOutcome.permissionDenied
            : ImageSaveOutcome.storageFailure,
        errorMessage: e.message ?? e.code,
      );
    } on Object catch (e) {
      return ImageSaveResult(
        outcome: ImageSaveOutcome.storageFailure,
        errorMessage: '$e',
      );
    }
  }
}

/// L1 三端对账 CSV（强制 UTF-8 BOM 与防公式注入护栏）、Excel 与脱敏诊断日志导出适配器。
class PlatformDocumentExportAdapter implements DocumentExportPort {
  PlatformDocumentExportAdapter({
    FortunebootOhosSecurity? ohosSecurity,
    CsvExportGuard csvExportGuard = const CsvExportGuard(),
    Future<Directory> Function()? exportDirectoryProvider,
    String? operatingSystemOverride,
  })  : _ohosSecurity = ohosSecurity ?? FortunebootOhosSecurity(),
        _csvGuard = csvExportGuard,
        _exportDirectoryProvider =
            exportDirectoryProvider ?? getTemporaryDirectory,
        _operatingSystemOverride = operatingSystemOverride;

  final FortunebootOhosSecurity _ohosSecurity;
  final CsvExportGuard _csvGuard;
  final Future<Directory> Function() _exportDirectoryProvider;
  final String? _operatingSystemOverride;

  bool get _isOhos {
    if (_operatingSystemOverride != null) {
      return _operatingSystemOverride == 'ohos';
    }
    return !kIsWeb && Platform.operatingSystem == 'ohos';
  }

  /// 便捷方法：先通过 `CsvExportGuard` 执行 `10,000` 行上限与防公式注入 + UTF-8 BOM 编码，再落盘导出。
  Future<DocumentExportResult> exportSafeCsvRows({
    required String suggestedFileName,
    required List<List<String>> rows,
  }) async {
    if (_csvGuard.exceedsRowLimit(rows.length)) {
      return DocumentExportResult(
        outcome: DocumentExportOutcome.rowLimitExceeded,
        errorMessage: '导出行数 (${rows.length}) 超过单批上限 ${_csvGuard.maxRows}',
      );
    }
    final Uint8List csvBytes = _csvGuard.encodeUtf8BomCsv(rows);
    return await exportOrShareDocument(
      DocumentExportRequest(
        suggestedFileName: suggestedFileName,
        format: ExportDocumentFormat.utf8BomCsv,
        bytes: csvBytes,
      ),
    );
  }

  @override
  Future<DocumentExportResult> exportOrShareDocument(
    DocumentExportRequest request,
  ) async {
    if (request.bytes.isEmpty) {
      return const DocumentExportResult(
        outcome: DocumentExportOutcome.ioFailure,
        errorMessage: '待导出文档字节流为空',
      );
    }

    final String cleanFileName = _sanitizeFileName(
      request.suggestedFileName,
      requiredExtension: request.format.extension,
    );
    final Uint8List payloadBytes =
        request.format == ExportDocumentFormat.utf8BomCsv
            ? _ensureUtf8BomPrefix(request.bytes)
            : request.bytes;

    if (_isOhos) {
      try {
        final String status = await _ohosSecurity.saveDocument(
          bytes: payloadBytes,
          fileName: cleanFileName,
        );
        if (status == 'saved') {
          return DocumentExportResult(
            outcome: DocumentExportOutcome.exported,
            targetUriOrPath: cleanFileName,
          );
        }
        return const DocumentExportResult(
          outcome: DocumentExportOutcome.canceled,
        );
      } on PlatformException catch (e) {
        return DocumentExportResult(
          outcome: DocumentExportOutcome.ioFailure,
          errorMessage: e.message ?? e.code,
        );
      } on Object catch (e) {
        return DocumentExportResult(
          outcome: DocumentExportOutcome.ioFailure,
          errorMessage: '$e',
        );
      }
    }

    try {
      final Directory baseDir = await _exportDirectoryProvider();
      final Directory exportDir = Directory(
        p.join(baseDir.path, 'fortuneboot_exports'),
      );
      await exportDir.create(recursive: true);
      final File targetFile = File(p.join(exportDir.path, cleanFileName));
      await targetFile.writeAsBytes(payloadBytes, flush: true);
      return DocumentExportResult(
        outcome: DocumentExportOutcome.exported,
        targetUriOrPath: targetFile.path,
      );
    } on Object catch (e) {
      return DocumentExportResult(
        outcome: DocumentExportOutcome.ioFailure,
        errorMessage: '$e',
      );
    }
  }

  static Uint8List _ensureUtf8BomPrefix(Uint8List raw) {
    const List<int> bom = CsvExportGuard.utf8BomBytes;
    if (raw.length >= bom.length &&
        raw[0] == bom[0] &&
        raw[1] == bom[1] &&
        raw[2] == bom[2]) {
      return raw;
    }
    final Uint8List prefixed = Uint8List(bom.length + raw.length);
    prefixed.setRange(0, bom.length, bom);
    prefixed.setRange(bom.length, prefixed.length, raw);
    return prefixed;
  }
}

String _sanitizeFileName(
  String rawName, {
  required String requiredExtension,
}) {
  final String trimmed = rawName
      .trim()
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_');
  final String base = trimmed.isEmpty ? 'fortuneboot_export' : trimmed;
  final String lowerExt = '.$requiredExtension'.toLowerCase();
  if (base.toLowerCase().endsWith(lowerExt)) {
    return base;
  }
  return '$base.$requiredExtension';
}

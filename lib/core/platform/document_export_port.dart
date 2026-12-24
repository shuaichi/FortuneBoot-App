import 'dart:convert';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// 导出文档格式类型。
enum ExportDocumentFormat {
  utf8BomCsv('csv', 'text/csv;charset=utf-8'),
  excelXlsx(
    'xlsx',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  ),
  diagnosticLogTxt('txt', 'text/plain;charset=utf-8');

  const ExportDocumentFormat(this.extension, this.mimeType);

  final String extension;
  final String mimeType;
}

/// 文档导出结果枚举。
enum DocumentExportOutcome {
  exported,
  canceled,
  rowLimitExceeded,
  ioFailure,
}

/// CSV 对账导出安全护栏与公式注入转义编码器（对齐门禁 `G-M3-05`）。
@immutable
class CsvExportGuard {
  const CsvExportGuard({this.maxRows = maxCsvExportRows});

  /// 客户端本地 CSV 导出硬上限（超过 10,000 行前置阻断引导分段筛选）。
  static const int maxCsvExportRows = 10000;

  /// UTF-8 BOM 字节前缀（`\uFEFF` -> `EF BB BF`），确保 Excel 打开双币种中文零乱码。
  static const List<int> utf8BomBytes = <int>[0xEF, 0xBB, 0xBF];

  final int maxRows;

  bool exceedsRowLimit(int totalRowCount) => totalRowCount > maxRows;

  /// 转义以 `=`、`+`、`-`、`@`、`\t`、`\r` 开头的潜在电子表格公式触发文本并按 RFC4180 包裹引号。
  String encodeSafeCsvCell(String raw) {
    String sanitized = raw;
    if (sanitized.isNotEmpty) {
      final String first = sanitized[0];
      if (first == '=' ||
          first == '+' ||
          first == '-' ||
          first == '@' ||
          first == '\t' ||
          first == '\r') {
        sanitized = "'$sanitized";
      }
    }
    final bool needsQuotes = sanitized.contains(',') ||
        sanitized.contains('"') ||
        sanitized.contains('\n') ||
        sanitized.contains('\r');
    if (!needsQuotes) {
      return sanitized;
    }
    final String escaped = sanitized.replaceAll('"', '""');
    return '"$escaped"';
  }

  /// 将二维单元格编码为带 UTF-8 BOM 与 `\n` 换行的字节流。
  Uint8List encodeUtf8BomCsv(List<List<String>> rows) {
    final String body = rows
        .map((List<String> r) => r.map(encodeSafeCsvCell).join(','))
        .join('\n');
    final List<int> bodyBytes = utf8.encode(body);
    final Uint8List out = Uint8List(utf8BomBytes.length + bodyBytes.length);
    out.setRange(0, utf8BomBytes.length, utf8BomBytes);
    out.setRange(utf8BomBytes.length, out.length, bodyBytes);
    return out;
  }
}

@immutable
class DocumentExportRequest extends Equatable {
  const DocumentExportRequest({
    required this.suggestedFileName,
    required this.format,
    required this.bytes,
  });

  final String suggestedFileName;
  final ExportDocumentFormat format;
  final Uint8List bytes;

  @override
  List<Object?> get props => <Object?>[suggestedFileName, format, bytes];
}

@immutable
class DocumentExportResult extends Equatable {
  const DocumentExportResult({
    required this.outcome,
    this.targetUriOrPath,
    this.errorMessage,
  });

  final DocumentExportOutcome outcome;
  final String? targetUriOrPath;
  final String? errorMessage;

  bool get isExported => outcome == DocumentExportOutcome.exported;

  @override
  List<Object?> get props => <Object?>[outcome, targetUriOrPath, errorMessage];
}

/// 三端对账 CSV、可回导子集 Excel 与脱敏诊断日志落盘分享端口抽象。
abstract interface class DocumentExportPort {
  Future<DocumentExportResult> exportOrShareDocument(
    DocumentExportRequest request,
  );
}

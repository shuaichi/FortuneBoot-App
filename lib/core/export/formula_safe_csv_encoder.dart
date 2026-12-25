import 'dart:convert';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/money/decimal_money.dart';
import 'package:meta/meta.dart';

/// CSV 单元格语义类型：区分「纯十进制数值单元格」与「任意文本单元格」。
enum FormulaSafeCsvCellKind {
  text,
  numeric,
}

/// 具备防电子表格公式注入契约的强类型 CSV 单元格（对齐门禁 `G-M3-05`）：
/// - `FormulaSafeCsvCell.text`：一切文本列（标题、备注、分类、标签、成员、交易对象、账户名、币种代码等），
///   凡非空且首字符或去除前导空白字符后的首个可见字符属于 `= / + / - / @`，或首字符为 `\t / \r`，
///   一律在最前端前置单引号 `'`；
/// - `FormulaSafeCsvCell.numeric`：纯数字金额或整数 ID 列，仅当严格匹配纯十进制数字 `^-?\d+(\.\d+)?$`
///   且通过 `DecimalMoney.tryParse` 校验时保留原始有符号数值文本（如负数退款 `-12.3456`，方便表格直接 `SUM` 求和且零公式风险），
///   否则自动降级按文本列执行公式注入转义。
@immutable
class FormulaSafeCsvCell extends Equatable {
  const FormulaSafeCsvCell._({
    required this.kind,
    required this.rawValue,
  });

  const FormulaSafeCsvCell.text(String value)
      : this._(
          kind: FormulaSafeCsvCellKind.text,
          rawValue: value,
        );

  const FormulaSafeCsvCell.numeric(String rawDecimalOrEmpty)
      : this._(
          kind: FormulaSafeCsvCellKind.numeric,
          rawValue: rawDecimalOrEmpty,
        );

  factory FormulaSafeCsvCell.money(DecimalMoney? money) {
    if (money == null) {
      return const FormulaSafeCsvCell.numeric('');
    }
    return FormulaSafeCsvCell.numeric(
      money.toWirePreservingHistoricalScale(),
    );
  }

  factory FormulaSafeCsvCell.integer(int? value) {
    if (value == null) {
      return const FormulaSafeCsvCell.numeric('');
    }
    return FormulaSafeCsvCell.numeric(value.toString());
  }

  final FormulaSafeCsvCellKind kind;
  final String rawValue;

  @override
  List<Object?> get props => <Object?>[kind, rawValue];
}

/// 本地双币种对账 CSV 编码器（`\uFEFF` UTF-8 BOM + `=+-@\t\r` 防公式注入 + RFC4180 `\r\n` 标准转义）。
@immutable
class FormulaSafeCsvEncoder {
  const FormulaSafeCsvEncoder();

  /// UTF-8 BOM 固定 3 字节头（`\uFEFF` -> `0xEF, 0xBB, 0xBF`）。
  static const List<int> utf8BomBytes = <int>[0xEF, 0xBB, 0xBF];

  /// RFC4180 标准行分隔符 `\r\n`。
  static const String crlf = '\r\n';

  static final RegExp _strictDecimalPattern = RegExp(r'^-?\d+(\.\d+)?$');
  static final RegExp _leadingWhitespacePattern =
      RegExp(r'^[\s\u0085\u00A0\u1680\u2000-\u200A\u2028\u2029\u202F\u205F\u3000\uFEFF]+');

  /// 判断任意文本是否触发电子表格公式注入风险：
  /// 1. 原始首字符为 `\t` 或 `\r`；
  /// 2. 原始首字符或剥离全部前导空白字符后的首个可见字符属于 `{'=', '+', '-', '@'}`。
  static bool requiresFormulaSingleQuoteEscape(String raw) {
    if (raw.isEmpty) {
      return false;
    }
    final String firstRaw = raw[0];
    if (firstRaw == '\t' || firstRaw == '\r') {
      return true;
    }
    if (_isFormulaTriggerChar(firstRaw)) {
      return true;
    }
    final String stripped = raw.replaceFirst(_leadingWhitespacePattern, '');
    if (stripped.isEmpty) {
      return false;
    }
    return _isFormulaTriggerChar(stripped[0]);
  }

  /// 校验是否为严格安全的纯十进制数字（如 `-12.3456`、`100`、`0.00`）。
  static bool isStrictPureDecimalNumber(String raw) {
    if (raw.isEmpty || !_strictDecimalPattern.hasMatch(raw)) {
      return false;
    }
    return DecimalMoney.tryParse(raw) != null;
  }

  static bool _isFormulaTriggerChar(String ch) {
    return ch == '=' || ch == '+' || ch == '-' || ch == '@';
  }

  /// 编码单个强类型 CSV 单元格为 RFC4180 字段文本。
  String encodeCell(FormulaSafeCsvCell cell) {
    if (cell.kind == FormulaSafeCsvCellKind.numeric) {
      if (cell.rawValue.isEmpty) {
        return '';
      }
      if (isStrictPureDecimalNumber(cell.rawValue)) {
        return cell.rawValue;
      }
      // 防御式兜底：若传入非纯十进制文本，强制按文本单元格执行公式转义
    }
    return encodeTextCell(cell.rawValue);
  }

  /// 编码文本单元格：执行前导/去空白前导 `=+-@\t\r` 单引号转义 + RFC4180 双引号包裹。
  String encodeTextCell(String raw) {
    String sanitized = raw;
    bool escapedFormula = false;
    if (requiresFormulaSingleQuoteEscape(sanitized)) {
      sanitized = "'$sanitized";
      escapedFormula = true;
    }
    final bool needsQuotes = escapedFormula ||
        sanitized.contains(',') ||
        sanitized.contains('"') ||
        sanitized.contains('\r') ||
        sanitized.contains('\n');
    if (!needsQuotes) {
      return sanitized;
    }
    final String doubledQuotes = sanitized.replaceAll('"', '""');
    return '"$doubledQuotes"';
  }

  /// 编码二维强类型单元格矩阵为带 `\uFEFF` UTF-8 BOM 头与 `\r\n` 行尾的字节数组。
  Uint8List encodeRows(List<List<FormulaSafeCsvCell>> rows) {
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < rows.length; i++) {
      if (i > 0) {
        buffer.write(crlf);
      }
      final List<FormulaSafeCsvCell> row = rows[i];
      for (int j = 0; j < row.length; j++) {
        if (j > 0) {
          buffer.write(',');
        }
        buffer.write(encodeCell(row[j]));
      }
    }
    final List<int> bodyBytes = utf8.encode(buffer.toString());
    final Uint8List out = Uint8List(utf8BomBytes.length + bodyBytes.length);
    out.setRange(0, utf8BomBytes.length, utf8BomBytes);
    out.setRange(utf8BomBytes.length, out.length, bodyBytes);
    return out;
  }

  /// 编码全文本二维矩阵为带 `\uFEFF` UTF-8 BOM 头与 `\r\n` 行尾的字节数组。
  Uint8List encodeTextRows(List<List<String>> rows) {
    return encodeRows(
      rows
          .map(
            (List<String> row) =>
                row.map(FormulaSafeCsvCell.text).toList(growable: false),
          )
          .toList(growable: false),
    );
  }

  /// 校验字节流是否以标准 3 字节 UTF-8 BOM (`0xEF, 0xBB, 0xBF`) 开头。
  static bool hasUtf8BomPrefix(Uint8List bytes) {
    return bytes.length >= 3 &&
        bytes[0] == 0xEF &&
        bytes[1] == 0xBB &&
        bytes[2] == 0xBF;
  }

  /// 按 RFC4180 标准将带（或不带）UTF-8 BOM 的 CSV 字节流反向解析为二维字符串表（供门禁与自检核验）。
  static List<List<String>> decodeUtf8BomRfc4180(Uint8List bytes) {
    final Uint8List payload =
        hasUtf8BomPrefix(bytes) ? Uint8List.sublistView(bytes, 3) : bytes;
    if (payload.isEmpty) {
      return const <List<String>>[];
    }
    final String text = utf8.decode(payload, allowMalformed: false);
    final List<List<String>> rows = <List<String>>[];
    List<String> currentRow = <String>[];
    final StringBuffer cell = StringBuffer();
    bool inQuotes = false;

    int i = 0;
    while (i < text.length) {
      final String ch = text[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            cell.write('"');
            i += 2;
            continue;
          } else {
            inQuotes = false;
            i += 1;
            continue;
          }
        } else {
          cell.write(ch);
          i += 1;
          continue;
        }
      } else {
        if (ch == '"' && cell.isEmpty) {
          inQuotes = true;
          i += 1;
          continue;
        }
        if (ch == ',') {
          currentRow.add(cell.toString());
          cell.clear();
          i += 1;
          continue;
        }
        if (ch == '\r') {
          currentRow.add(cell.toString());
          cell.clear();
          rows.add(currentRow);
          currentRow = <String>[];
          if (i + 1 < text.length && text[i + 1] == '\n') {
            i += 2;
          } else {
            i += 1;
          }
          continue;
        }
        if (ch == '\n') {
          currentRow.add(cell.toString());
          cell.clear();
          rows.add(currentRow);
          currentRow = <String>[];
          i += 1;
          continue;
        }
        cell.write(ch);
        i += 1;
      }
    }

    if (inQuotes) {
      throw const FormatException('RFC4180 CSV 存在未闭合的双引号字段');
    }
    if (cell.isNotEmpty || currentRow.isNotEmpty) {
      currentRow.add(cell.toString());
      rows.add(currentRow);
    }
    return rows;
  }
}

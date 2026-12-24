import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// 设计规范强制要求的 Unicode 真负号（U+2212 `−`），替代连字符 `-`。
const String kUnicodeTrueMinus = '\u2212';

/// 账务除零异常。
class MoneyDivisionByZeroException implements Exception {
  const MoneyDivisionByZeroException([this.message = '除数不能为零']);

  final String message;

  @override
  String toString() => 'MoneyDivisionByZeroException: $message';
}

/// 会计定点十进制金额值对象（严禁使用 `double` 执行任何账务运算）。
///
/// 【工程约束 / 防误报】
/// 1. 服务端历史库表 `DECIMAL(20,4)` 可能返回最多 4 位有效小数（如 `12.3456`），
///    读取展示与“编辑未改金额原样回传”必须保留 `2~4` 位有效小数不截断；
/// 2. 客户端常规新建与修改金额写入统一按 `HALF_UP`（四舍五入，正负对称远离零）收敛至 2 位小数。
@immutable
class DecimalMoney extends Equatable implements Comparable<DecimalMoney> {
  const DecimalMoney(this.value);

  factory DecimalMoney.fromInt(int units) => DecimalMoney(Decimal.fromInt(units));

  factory DecimalMoney.parse(String raw) {
    final DecimalMoney? parsed = tryParse(raw);
    if (parsed == null) {
      throw FormatException('非法十进制金额字符串: "$raw"');
    }
    return parsed;
  }

  /// 安全解析 JSON 动态字段（支持 `String`、`int`、`BigInt` 及通过十进制字面量转换 `num`）。
  factory DecimalMoney.fromJsonDynamic(Object? raw) {
    if (raw == null) {
      throw const FormatException('金额字段不能为空');
    }
    if (raw is DecimalMoney) {
      return raw;
    }
    if (raw is Decimal) {
      return DecimalMoney(raw);
    }
    if (raw is int) {
      return DecimalMoney.fromInt(raw);
    }
    if (raw is BigInt) {
      return DecimalMoney(Decimal.fromBigInt(raw));
    }
    if (raw is String) {
      return DecimalMoney.parse(raw);
    }
    if (raw is num) {
      if (raw.isNaN || raw.isInfinite) {
        throw FormatException('非法浮点金额: $raw');
      }
      return DecimalMoney.parse(raw.toString());
    }
    throw FormatException('不支持的金额 JSON 类型: ${raw.runtimeType}');
  }

  static final DecimalMoney zero = DecimalMoney(Decimal.zero);

  final Decimal value;

  static DecimalMoney? tryParse(String? raw) {
    if (raw == null) {
      return null;
    }
    String normalized = raw
        .trim()
        .replaceAll(',', '')
        .replaceAll(' ', '')
        .replaceAll(kUnicodeTrueMinus, '-')
        .replaceAll('\uFF0D', '-');
    if (normalized.startsWith('+')) {
      normalized = normalized.substring(1);
    }
    if (normalized.isEmpty) {
      return null;
    }
    final Decimal? parsed = Decimal.tryParse(normalized);
    return parsed == null ? null : DecimalMoney(parsed);
  }

  int get scale => value.scale;

  /// 是否携带超过 2 位小数的历史高精度小数位（如 `12.3456`）。
  bool get hasHistoricalHighPrecision => value.scale > 2;

  bool get isZero => value == Decimal.zero;

  bool get isPositive => value > Decimal.zero;

  bool get isNegative => value < Decimal.zero;

  DecimalMoney abs() => DecimalMoney(value.abs());

  DecimalMoney operator -() => DecimalMoney(-value);

  DecimalMoney operator +(DecimalMoney other) =>
      DecimalMoney(value + other.value);

  DecimalMoney operator -(DecimalMoney other) =>
      DecimalMoney(value - other.value);

  DecimalMoney multiply(Decimal factor) => DecimalMoney(value * factor);

  DecimalMoney multiplyMoney(DecimalMoney factor) =>
      DecimalMoney(value * factor.value);

  /// 定点除法并按 `HALF_UP` 舍入至指定小数位（默认 2 位）。
  DecimalMoney divideHalfUp(Decimal divisor, {int scale = 2}) {
    if (divisor == Decimal.zero) {
      throw const MoneyDivisionByZeroException();
    }
    // 先保留 scale + 8 位十进制有效精度再做严格 HALF_UP，消除有理数无限循环小数截断误差。
    final Decimal highPrecision = (value / divisor).toDecimal(
      scaleOnInfinitePrecision: scale + 8,
    );
    return DecimalMoney(_roundDecimalHalfUp(highPrecision, scale));
  }

  /// 标准会计 `HALF_UP` 舍入（`.5` 向远离 `0` 方向进位，例如 `1.005 -> 1.01`、`-1.005 -> -1.01`）。
  DecimalMoney roundHalfUp({int scale = 2}) {
    if (scale < 0) {
      throw RangeError.value(scale, 'scale', '小数位数不能为负数');
    }
    return DecimalMoney(_roundDecimalHalfUp(value, scale));
  }

  /// 标准 2 位小数 ASCII 报文字符串（供新建/改额写入提交）。
  String toWireFixed2() => roundHalfUp().value.toStringAsFixed(2);

  /// 保留历史 `2~4` 位有效小数的报文字符串（供未修改金额的编辑回传，防止截断历史 4 位小数）。
  String toWirePreservingHistoricalScale({
    int minScale = 2,
    int maxScale = 4,
  }) {
    final int effectiveScale = value.scale.clamp(minScale, maxScale);
    final Decimal rounded = _roundDecimalHalfUp(value, effectiveScale);
    return rounded.toStringAsFixed(effectiveScale);
  }

  /// 面向 UI 的等宽金额格式化（强制使用 Unicode 真负号 `−`，默认保留历史 `2~4` 位有效小数）。
  String formatDisplay({
    String currencySymbol = '',
    bool forcePlusSign = false,
    int minFractionDigits = 2,
    int maxFractionDigits = 4,
    bool useGrouping = true,
  }) {
    final int targetScale = value.scale.clamp(
      minFractionDigits,
      maxFractionDigits,
    );
    final Decimal rounded = _roundDecimalHalfUp(value, targetScale);
    final bool negative = rounded < Decimal.zero;
    final bool positive = rounded > Decimal.zero;
    final String unsignedFixed = rounded.abs().toStringAsFixed(targetScale);

    final List<String> parts = unsignedFixed.split('.');
    final String integerPart = useGrouping
        ? _formatGroupingCommas(parts[0])
        : parts[0];
    final String fractionPart = parts.length > 1 ? parts[1] : '';

    final String signPrefix = negative
        ? kUnicodeTrueMinus
        : (forcePlusSign && positive ? '+' : '');
    final String decimals = fractionPart.isEmpty ? '' : '.$fractionPart';
    return '$signPrefix$currencySymbol$integerPart$decimals';
  }

  @override
  int compareTo(DecimalMoney other) => value.compareTo(other.value);

  @override
  List<Object?> get props => <Object?>[value];

  @override
  String toString() => toWirePreservingHistoricalScale();
}

/// JSON 转换辅助器（供 DTO 序列化/反序列化统一调用）。
class DecimalMoneyJsonConverter {
  const DecimalMoneyJsonConverter({this.preserveHistoricalScaleOnWrite = true});

  final bool preserveHistoricalScaleOnWrite;

  DecimalMoney fromJson(Object? json) => DecimalMoney.fromJsonDynamic(json);

  String toJson(DecimalMoney money) {
    return preserveHistoricalScaleOnWrite
        ? money.toWirePreservingHistoricalScale()
        : money.toWireFixed2();
  }
}

Decimal _roundDecimalHalfUp(Decimal input, int scale) {
  if (input == Decimal.zero) {
    return Decimal.zero;
  }
  final bool isNeg = input < Decimal.zero;
  final Decimal absVal = input.abs();
  final BigInt factorInt = BigInt.from(10).pow(scale);
  final Decimal factor = Decimal.fromBigInt(factorInt);
  final Decimal shifted = absVal * factor;
  final BigInt floorInt = shifted.floor().toBigInt();
  final Decimal remainder = shifted - Decimal.fromBigInt(floorInt);
  final Decimal half = Decimal.parse('0.5');
  final BigInt roundedInt = remainder >= half ? floorInt + BigInt.one : floorInt;
  final Decimal unsignedResult = (Decimal.fromBigInt(roundedInt) / factor)
      .toDecimal(scaleOnInfinitePrecision: scale);
  return isNeg ? -unsignedResult : unsignedResult;
}

String _formatGroupingCommas(String digits) {
  if (digits.length <= 3) {
    return digits;
  }
  final StringBuffer buffer = StringBuffer();
  int firstGroupLen = digits.length % 3;
  if (firstGroupLen == 0) {
    firstGroupLen = 3;
  }
  buffer.write(digits.substring(0, firstGroupLen));
  for (int i = firstGroupLen; i < digits.length; i += 3) {
    buffer
      ..write(',')
      ..write(digits.substring(i, i + 3));
  }
  return buffer.toString();
}

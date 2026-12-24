import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/money/decimal_money.dart';
import 'package:meta/meta.dart';

/// 极速记账台四则算式求值错误分类。
enum ExpressionErrorKind {
  invalidSyntax,
  mismatchedParentheses,
  divisionByZero,
}

/// 算式 AST 求值结果（不可变和类型）。
@immutable
class ExpressionEvalResult extends Equatable {
  const ExpressionEvalResult._({
    required this.isSuccess,
    this.rawExactValue,
    this.roundedMoney,
    this.errorKind,
    this.errorMessage,
    this.isEmptyExpression = false,
    this.hasTrailingIncompleteOperator = false,
  });

  factory ExpressionEvalResult.success({
    required Decimal rawExactValue,
    bool isEmptyExpression = false,
    bool hasTrailingIncompleteOperator = false,
  }) {
    final DecimalMoney rounded = DecimalMoney(rawExactValue).roundHalfUp();
    return ExpressionEvalResult._(
      isSuccess: true,
      rawExactValue: rawExactValue,
      roundedMoney: rounded,
      isEmptyExpression: isEmptyExpression,
      hasTrailingIncompleteOperator: hasTrailingIncompleteOperator,
    );
  }

  factory ExpressionEvalResult.failure({
    required ExpressionErrorKind kind,
    required String message,
  }) {
    return ExpressionEvalResult._(
      isSuccess: false,
      errorKind: kind,
      errorMessage: message,
    );
  }

  final bool isSuccess;
  final Decimal? rawExactValue;
  final DecimalMoney? roundedMoney;
  final ExpressionErrorKind? errorKind;
  final String? errorMessage;
  final bool isEmptyExpression;
  final bool hasTrailingIncompleteOperator;

  /// 输出 `toFixed(2)` 半四舍五入字符串；求值失败时返回 `null`。
  String? get fixed2OrNull => roundedMoney?.toWireFixed2();

  @override
  List<Object?> get props => <Object?>[
        isSuccess,
        rawExactValue,
        roundedMoney,
        errorKind,
        errorMessage,
        isEmptyExpression,
        hasTrailingIncompleteOperator,
      ];
}

/// 极速记账台确定性四则运算递归下降 AST 求值引擎。
///
/// 支持运算符：`+`、`-`、`−`（U+2212）、`*`、`×`、`/`、`÷` 与括号 `(...)`：
/// - 全程基于 `Decimal` 中间高精度（12 位小数）求值，零 `double` 精度损失；
/// - `allowTrailingOperator = true` 时容忍用户输入中途末尾悬挂运算符（如 `25.5 + 10 +` 实时回显 `35.50`）；
/// - 除零操作安全拦截并返回 `ExpressionErrorKind.divisionByZero`。
class ExpressionAstEvaluator {
  const ExpressionAstEvaluator({this.intermediateScale = 12});

  final int intermediateScale;

  ExpressionEvalResult evaluate(
    String rawExpression, {
    bool allowTrailingOperator = true,
  }) {
    final String normalized = rawExpression
        .trim()
        .replaceAll(',', '')
        .replaceAll(' ', '')
        .replaceAll(kUnicodeTrueMinus, '-')
        .replaceAll('\uFF0D', '-')
        .replaceAll('\u00D7', '*')
        .replaceAll('\u00F7', '/');

    if (normalized.isEmpty) {
      return ExpressionEvalResult.success(
        rawExactValue: Decimal.zero,
        isEmptyExpression: true,
      );
    }

    try {
      final List<_Token> tokens = _tokenize(normalized);
      if (tokens.isEmpty) {
        return ExpressionEvalResult.success(
          rawExactValue: Decimal.zero,
          isEmptyExpression: true,
        );
      }

      bool strippedTrailingOp = false;
      final List<_Token> workingTokens = List<_Token>.of(tokens);
      if (allowTrailingOperator) {
        while (workingTokens.isNotEmpty &&
            workingTokens.last.kind == _TokenKind.operatorToken) {
          workingTokens.removeLast();
          strippedTrailingOp = true;
        }
        if (workingTokens.isEmpty) {
          return ExpressionEvalResult.success(
            rawExactValue: Decimal.zero,
            isEmptyExpression: true,
            hasTrailingIncompleteOperator: strippedTrailingOp,
          );
        }
      }

      final _AstParser parser = _AstParser(
        workingTokens,
        intermediateScale: intermediateScale,
      );
      final Decimal value = parser.parseFullExpression();
      return ExpressionEvalResult.success(
        rawExactValue: value,
        hasTrailingIncompleteOperator: strippedTrailingOp,
      );
    } on MoneyDivisionByZeroException catch (e) {
      return ExpressionEvalResult.failure(
        kind: ExpressionErrorKind.divisionByZero,
        message: e.message,
      );
    } on _ParenthesisMismatchException catch (e) {
      return ExpressionEvalResult.failure(
        kind: ExpressionErrorKind.mismatchedParentheses,
        message: e.message,
      );
    } on FormatException catch (e) {
      return ExpressionEvalResult.failure(
        kind: ExpressionErrorKind.invalidSyntax,
        message: e.message,
      );
    }
  }

  List<_Token> _tokenize(String input) {
    final List<_Token> result = <_Token>[];
    int i = 0;
    while (i < input.length) {
      final String ch = input[i];
      if (ch == '+' || ch == '-' || ch == '*' || ch == '/') {
        result.add(_Token.operatorToken(ch));
        i++;
      } else if (ch == '(') {
        result.add(const _Token.leftParen());
        i++;
      } else if (ch == ')') {
        result.add(const _Token.rightParen());
        i++;
      } else if (_isDigit(ch) || ch == '.') {
        final int start = i;
        bool seenDot = false;
        while (i < input.length) {
          final String c = input[i];
          if (_isDigit(c)) {
            i++;
          } else if (c == '.') {
            if (seenDot) {
              throw FormatException('数字包含多个小数点: "${input.substring(start, i + 1)}"');
            }
            seenDot = true;
            i++;
          } else {
            break;
          }
        }
        String lexeme = input.substring(start, i);
        if (lexeme == '.') {
          throw const FormatException('孤立小数点不是合法金额');
        }
        if (lexeme.startsWith('.')) {
          lexeme = '0$lexeme';
        }
        if (lexeme.endsWith('.')) {
          lexeme = '${lexeme}0';
        }
        final Decimal? number = Decimal.tryParse(lexeme);
        if (number == null) {
          throw FormatException('无法解析数字: "$lexeme"');
        }
        result.add(_Token.number(number));
      } else {
        throw FormatException('算式包含非法字符: "$ch"');
      }
    }
    return result;
  }

  bool _isDigit(String ch) {
    final int code = ch.codeUnitAt(0);
    return code >= 0x30 && code <= 0x39;
  }
}

enum _TokenKind { number, operatorToken, leftParen, rightParen }

class _Token {
  const _Token._(this.kind, {this.numberValue, this.op});

  const _Token.number(Decimal value)
      : this._(_TokenKind.number, numberValue: value);

  const _Token.operatorToken(String operatorSymbol)
      : this._(_TokenKind.operatorToken, op: operatorSymbol);

  const _Token.leftParen() : this._(_TokenKind.leftParen);

  const _Token.rightParen() : this._(_TokenKind.rightParen);

  final _TokenKind kind;
  final Decimal? numberValue;
  final String? op;
}

class _ParenthesisMismatchException implements Exception {
  const _ParenthesisMismatchException(this.message);
  final String message;
}

class _AstParser {
  _AstParser(this._tokens, {required this.intermediateScale});

  final List<_Token> _tokens;
  final int intermediateScale;
  int _index = 0;

  bool get _isAtEnd => _index >= _tokens.length;

  _Token get _peek => _tokens[_index];

  _Token _advance() => _tokens[_index++];

  Decimal parseFullExpression() {
    final Decimal result = _parseAdditive();
    if (!_isAtEnd) {
      if (_peek.kind == _TokenKind.rightParen) {
        throw const _ParenthesisMismatchException('存在未匹配的右括号');
      }
      throw FormatException('算式末尾存在多余标记: ${_peek.op ?? _peek.kind}');
    }
    return result;
  }

  Decimal _parseAdditive() {
    Decimal left = _parseMultiplicative();
    while (!_isAtEnd &&
        _peek.kind == _TokenKind.operatorToken &&
        (_peek.op == '+' || _peek.op == '-')) {
      final String op = _advance().op!;
      final Decimal right = _parseMultiplicative();
      left = op == '+' ? left + right : left - right;
    }
    return left;
  }

  Decimal _parseMultiplicative() {
    Decimal left = _parseUnary();
    while (!_isAtEnd &&
        _peek.kind == _TokenKind.operatorToken &&
        (_peek.op == '*' || _peek.op == '/')) {
      final String op = _advance().op!;
      final Decimal right = _parseUnary();
      if (op == '*') {
        left = left * right;
      } else {
        if (right == Decimal.zero) {
          throw const MoneyDivisionByZeroException();
        }
        left = (left / right).toDecimal(
          scaleOnInfinitePrecision: intermediateScale,
        );
      }
    }
    return left;
  }

  Decimal _parseUnary() {
    if (!_isAtEnd &&
        _peek.kind == _TokenKind.operatorToken &&
        (_peek.op == '+' || _peek.op == '-')) {
      final String op = _advance().op!;
      final Decimal operand = _parseUnary();
      return op == '-' ? -operand : operand;
    }
    return _parsePrimary();
  }

  Decimal _parsePrimary() {
    if (_isAtEnd) {
      throw const FormatException('算式不完整，缺少操作数');
    }
    final _Token token = _advance();
    switch (token.kind) {
      case _TokenKind.number:
        return token.numberValue!;
      case _TokenKind.leftParen:
        if (!_isAtEnd && _peek.kind == _TokenKind.rightParen) {
          throw const FormatException('空括号内缺少算式');
        }
        final Decimal inner = _parseAdditive();
        if (_isAtEnd || _peek.kind != _TokenKind.rightParen) {
          throw const _ParenthesisMismatchException('缺少闭合右括号');
        }
        _advance();
        return inner;
      case _TokenKind.rightParen:
        throw const _ParenthesisMismatchException('意外的右括号');
      case _TokenKind.operatorToken:
        throw FormatException('非法的连续运算符: "${token.op}"');
    }
  }
}

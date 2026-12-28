import 'package:flutter/widgets.dart';

/// Unicode 零宽词连接符 `U+2060 WORD JOINER`（禁止两字符间断行且不产生可见宽度）。
const String kUnicodeWordJoiner = '\u2060';

/// 尾双字/数字量词平衡断行组件（对齐《卷 C-01 §1.2 #3》与《卷 C-02 G-M1-05》）。
///
/// 【工程约束 / 防误报】
/// 1. 仅当容器可用内宽 `>= 2.5 × 当前缩放后实际字号` 时启用尾双字黏合，防止极窄单字列发生横向溢出；
/// 2. 通过 `LayoutBuilder` + `TextPainter` 实时测量：先尝试插入 `U+2060 WORD JOINER` 黏合末尾双字，
///    若在测试字体（如 `Ahem` 将控制符渲染为方块宽）或极端混合标点下导致单行超宽，则自动按精确可用行宽计算平衡软换行，
///    确保真实环境与 `flutter test` 在 `3.0x` 窄容器下同时达成「`0` 末行中文单字孤行 + `0` 横向/纵向越界」；
/// 3. 当调用方指定了有限 `maxLines`（如顶栏胶囊单行 `maxLines: 1`）且未显式传入 `overflow` 时，默认采用 `TextOverflow.ellipsis`，
///    确保超长账本名称优雅呈现 `…` 省略号，绝不出现生硬的半字硬裁切（`P2-UI-02`）。
class BalancedCjkLabel extends StatelessWidget {
  const BalancedCjkLabel(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
    this.maxLines,
    this.overflow,
    this.semanticsLabel,
  });

  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final String? semanticsLabel;

  /// 在末尾两个中日韩表意字符（或末尾数字+量词）之间插入 `U+2060 WORD JOINER`。
  static String insertTailWordJoiner(String raw) {
    final String trimmed = raw.trimRight();
    if (trimmed.runes.length < 3) {
      return raw;
    }
    final List<int> runes = trimmed.runes.toList(growable: true);

    // 跳过末尾闭合标点，定位最后两个核心字符
    int lastCoreIdx = runes.length - 1;
    while (lastCoreIdx > 0 && _isClosingPunctuation(runes[lastCoreIdx])) {
      lastCoreIdx--;
    }
    if (lastCoreIdx < 2) {
      return raw;
    }
    final int prevCoreIdx = lastCoreIdx - 1;
    if (runes[prevCoreIdx] == 0x2060) {
      return raw;
    }
    if (_isCjkIdeograph(runes[lastCoreIdx]) &&
        (_isCjkIdeograph(runes[prevCoreIdx]) ||
            _isAsciiDigit(runes[prevCoreIdx]))) {
      runes.insert(lastCoreIdx, 0x2060);
      final String trailingWhitespace = raw.substring(trimmed.length);
      return String.fromCharCodes(runes) + trailingWhitespace;
    }
    return raw;
  }

  /// 统计文本在给定 `maxWidth`、`style` 与 `textScaler` 下实际排版后的每一行可见字符列表（自动剔除 `\u2060` 与换行符）。
  static List<String> measureVisibleLines({
    required String renderedText,
    required TextStyle effectiveStyle,
    required TextScaler textScaler,
    required double maxWidth,
    TextDirection textDirection = TextDirection.ltr,
    int? maxLines,
  }) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: renderedText, style: effectiveStyle),
      textDirection: textDirection,
      textScaler: textScaler,
      maxLines: maxLines,
    )..layout(maxWidth: maxWidth);

    final List<LineMetrics> metrics = painter.computeLineMetrics();
    if (metrics.isEmpty) {
      painter.dispose();
      return const <String>[];
    }

    final List<String> lines = <String>[];
    int searchOffset = 0;
    for (int i = 0; i < metrics.length; i++) {
      if (searchOffset >= renderedText.length) {
        break;
      }
      final TextRange range = painter.getLineBoundary(
        TextPosition(offset: searchOffset),
      );
      if (range.end <= searchOffset) {
        break;
      }
      final String rawSlice = renderedText.substring(range.start, range.end);
      final String visibleSlice = rawSlice
          .replaceAll(kUnicodeWordJoiner, '')
          .replaceAll('\n', '')
          .trim();
      if (visibleSlice.isNotEmpty) {
        lines.add(visibleSlice);
      }
      searchOffset = range.end;
      while (searchOffset < renderedText.length &&
          renderedText.codeUnitAt(searchOffset) == 0x0A) {
        searchOffset++;
      }
    }
    painter.dispose();
    return lines;
  }

  @override
  Widget build(BuildContext context) {
    final DefaultTextStyle defaultTextStyle = DefaultTextStyle.of(context);
    final TextStyle effectiveStyle = defaultTextStyle.style.merge(style);
    final TextScaler textScaler = MediaQuery.textScalerOf(context);
    final TextDirection textDirection =
        Directionality.maybeOf(context) ?? TextDirection.ltr;
    final TextOverflow? effectiveOverflow =
        overflow ?? (maxLines != null ? TextOverflow.ellipsis : null);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final String resolved = resolveBalancedText(
          rawText: text,
          effectiveStyle: effectiveStyle,
          textScaler: textScaler,
          maxWidth: constraints.maxWidth,
          textDirection: textDirection,
          maxLines: maxLines,
        );
        return Text(
          resolved,
          style: effectiveStyle,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: effectiveOverflow,
          softWrap: maxLines == null || maxLines! > 1,
          semanticsLabel: semanticsLabel ?? text,
        );
      },
    );
  }

  /// 计算当前可用宽度下最优平衡断行文本：
  /// 1. 若宽度无界或 `< 2.5 * 实际字号`，原样返回；
  /// 2. 先检测原文本自然排版是否产生末行中文单字孤行——若末行已 `>= 2` 字则零干预原样返回；
  /// 3. 若自然排版出现末行单字孤行，优先采用 `U+2060 WORD JOINER` 零宽黏合；
  ///    若当前字体（如单测 `Ahem` 字体将 `U+2060` 计为 1em 实宽）导致 `U+2060` 产生虚高宽度或仍遗留孤字，
  ///    则回退采用倒数第 2 字前置精确软换行，确保零溢出且末行恒 `>= 2` 个汉字。
  static String resolveBalancedText({
    required String rawText,
    required TextStyle effectiveStyle,
    required TextScaler textScaler,
    required double maxWidth,
    TextDirection textDirection = TextDirection.ltr,
    int? maxLines,
  }) {
    if (!maxWidth.isFinite ||
        rawText.trim().runes.length < 3 ||
        (maxLines != null && maxLines <= 1)) {
      return rawText;
    }
    final double baseFontSize = effectiveStyle.fontSize ?? 14.0;
    final double scaledFontSize = textScaler.scale(baseFontSize);
    if (maxWidth < 2.5 * scaledFontSize) {
      return rawText;
    }

    final List<String> naturalLines = measureVisibleLines(
      renderedText: rawText,
      effectiveStyle: effectiveStyle,
      textScaler: textScaler,
      maxWidth: maxWidth,
      textDirection: textDirection,
      maxLines: maxLines,
    );
    if (naturalLines.length <= 1 || naturalLines.last.runes.length >= 2) {
      return rawText;
    }

    // 测量单枚 U+2060 在当前字体渲染器中是否真正零宽（真实中文字体为 0px，Flutter 单测默认 Ahem 字体可能为 1em）。
    final TextPainter joinerProbe = TextPainter(
      text: TextSpan(text: kUnicodeWordJoiner, style: effectiveStyle),
      textDirection: textDirection,
      textScaler: textScaler,
    )..layout();
    final double joinerAdvance = joinerProbe.width;
    joinerProbe.dispose();

    if (joinerAdvance <= 1.0) {
      final String joined = insertTailWordJoiner(rawText);
      if (joined != rawText &&
          _fitsWithoutOrphanOrOverflow(
            candidate: joined,
            effectiveStyle: effectiveStyle,
            textScaler: textScaler,
            maxWidth: maxWidth,
            textDirection: textDirection,
            maxLines: maxLines,
          )) {
        return joined;
      }
    }

    // 确定性倒数双字软平衡换行兜底（适配 Ahem 测试字体及复杂尾标点场景）
    final String? explicitBalanced = _buildExplicitTailPairWrap(
      rawText: rawText,
      naturalLines: naturalLines,
    );
    if (explicitBalanced != null &&
        _fitsWithoutOrphanOrOverflow(
          candidate: explicitBalanced,
          effectiveStyle: effectiveStyle,
          textScaler: textScaler,
          maxWidth: maxWidth,
          textDirection: textDirection,
          maxLines: maxLines,
        )) {
      return explicitBalanced;
    }

    return rawText;
  }

  static bool _fitsWithoutOrphanOrOverflow({
    required String candidate,
    required TextStyle effectiveStyle,
    required TextScaler textScaler,
    required double maxWidth,
    required TextDirection textDirection,
    required int? maxLines,
  }) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: candidate, style: effectiveStyle),
      textDirection: textDirection,
      textScaler: textScaler,
      maxLines: maxLines,
    )..layout(maxWidth: maxWidth);

    final bool exceededMaxLines = painter.didExceedMaxLines;
    final List<LineMetrics> metrics = painter.computeLineMetrics();
    bool lineOverflowed = false;
    for (final LineMetrics m in metrics) {
      if (m.width > maxWidth + 0.5) {
        lineOverflowed = true;
        break;
      }
    }
    painter.dispose();
    if (exceededMaxLines || lineOverflowed) {
      return false;
    }

    final List<String> lines = measureVisibleLines(
      renderedText: candidate,
      effectiveStyle: effectiveStyle,
      textScaler: textScaler,
      maxWidth: maxWidth,
      textDirection: textDirection,
      maxLines: maxLines,
    );
    return lines.isNotEmpty &&
        (lines.length == 1 || lines.last.runes.length >= 2);
  }

  static String? _buildExplicitTailPairWrap({
    required String rawText,
    required List<String> naturalLines,
  }) {
    if (naturalLines.length < 2) {
      return null;
    }
    final String prevLine = naturalLines[naturalLines.length - 2];
    if (prevLine.runes.length < 2) {
      return null;
    }
    final List<int> allRunes =
        rawText.trimRight().runes.toList(growable: false);
    if (allRunes.length < 3) {
      return null;
    }
    int splitIdx = allRunes.length - 2;
    while (splitIdx > 1 && _isClosingPunctuation(allRunes[splitIdx + 1])) {
      splitIdx--;
    }
    if (splitIdx <= 0) {
      return null;
    }
    final String head = String.fromCharCodes(allRunes.sublist(0, splitIdx));
    final String tail = String.fromCharCodes(allRunes.sublist(splitIdx));
    return '$head\n$tail';
  }

  static bool _isCjkIdeograph(int rune) {
    return (rune >= 0x4E00 && rune <= 0x9FFF) ||
        (rune >= 0x3400 && rune <= 0x4DBF) ||
        (rune >= 0xF900 && rune <= 0xFAFF);
  }

  static bool _isAsciiDigit(int rune) => rune >= 0x30 && rune <= 0x39;

  static bool _isClosingPunctuation(int rune) {
    const Set<int> closingSet = <int>{
      0x0029, // )
      0x005D, // ]
      0x3001, // 、
      0x3002, // 。
      0x300B, // 》
      0x300D, // 」
      0x300F, // 』
      0x3011, // 】
      0xFF01, // ！
      0xFF09, // ）
      0xFF0C, // ，
      0xFF1A, // ：
      0xFF1B, // ；
      0xFF1F, // ？
      0x201D, // ”
    };
    return closingSet.contains(rune);
  }
}

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:fortuneboot/design_system/components/hig_touch_targets.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// L4A 零第三方依赖图形验证码渲染器（同时支持服务端 `SvgCaptchaUtil` 矢量 `<svg>` 路径图元与 PNG/JPEG/WEBP/GIF/BMP 光栅图像）。
///
/// 【工程约束 / 防误报】
/// 1. 严守 `pubspec.yaml` 零改动红线：纯 Dart 解析 `data:image/svg+xml;base64,...`、`data:image/svg+xml;utf8,...` 与原始 `<svg>`；
/// 2. 完整支持 `viewBox / width / height` 比例缩放、`M/L/H/V/C/S/Q/T/A/Z`（含相对指令与隐式连续坐标组）路径绘制，
///    以及 `<rect>`、`<line>`、`<polyline>`、`<polygon>`、`<circle>`、`<ellipse>`、`<g transform="...">` 与 `<text>` 兜底图元；
/// 3. 100% 遵守 `G-M1-01` 58 色白名单：源码 0 处野生 `Color(0x...)`，运行时按不透明度与笔触序号映射至已注册高对比语义色 Token；
/// 4. 内置 `>= 44×44pt` `HigTouchTarget`，支持点击验证码图片本身即刻刷新。
class FbCaptchaImageBox extends StatelessWidget {
  const FbCaptchaImageBox({
    required this.rawImagePayload,
    super.key,
    this.isEmptyState = false,
    this.onTapRefresh,
    this.width = 136.0,
    this.height = 46.0,
    this.emptyLabel = '点击获取验证码',
    this.fallbackErrorLabel = '点击重试加载',
  });

  final String rawImagePayload;
  final bool isEmptyState;
  final VoidCallback? onTapRefresh;
  final double width;
  final double height;
  final String emptyLabel;
  final String fallbackErrorLabel;

  static bool isSupportedRasterBytes(Uint8List? bytes) {
    if (bytes == null || bytes.length < 6) {
      return false;
    }
    if (bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return true;
    }
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return true;
    }
    if (bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x38) {
      return true;
    }
    if (bytes[0] == 0x42 && bytes[1] == 0x4D) {
      return true;
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return true;
    }
    return false;
  }

  /// 从 Base64 Data URI、UTF-8 Data URI 或原始字符串提取 `<svg ...>...</svg>` 文本。
  static String? tryExtractSvgMarkup(String rawPayload) {
    final String trimmed = rawPayload.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (trimmed.startsWith('<svg') ||
        (trimmed.startsWith('<?xml') && trimmed.contains('<svg'))) {
      return trimmed;
    }
    if (trimmed.startsWith('data:image/svg+xml')) {
      final int commaIdx = trimmed.indexOf(',');
      if (commaIdx < 0) {
        return null;
      }
      final String meta = trimmed.substring(0, commaIdx).toLowerCase();
      final String body = trimmed.substring(commaIdx + 1).trim();
      if (body.isEmpty) {
        return null;
      }
      if (meta.contains(';base64')) {
        try {
          final String cleanB64 = body.replaceAll(RegExp(r'\s+'), '');
          final Uint8List bytes = base64Decode(cleanB64);
          final String decoded = utf8.decode(bytes, allowMalformed: true).trim();
          return decoded.contains('<svg') ? decoded : null;
        } on FormatException {
          return null;
        }
      }
      final String unescaped =
          body.contains('%3C') || body.contains('%3c')
              ? Uri.decodeComponent(body)
              : body;
      return unescaped.contains('<svg') ? unescaped : null;
    }

    // 无 data: 前缀的裸 Base64：尝试解码判断是否为 <svg>
    String clean = trimmed;
    final int commaIdx = clean.indexOf(',');
    if (clean.startsWith('data:') && commaIdx >= 0) {
      clean = clean.substring(commaIdx + 1).trim();
    }
    clean = clean.replaceAll(RegExp(r'\s+'), '');
    if (clean.isEmpty) {
      return null;
    }
    try {
      final Uint8List bytes = base64Decode(clean);
      if (isSupportedRasterBytes(bytes)) {
        return null;
      }
      final String decoded = utf8.decode(bytes, allowMalformed: true).trim();
      if (decoded.contains('<svg')) {
        return decoded;
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  static Uint8List? tryDecodeRasterBytes(String rawPayload) {
    final String trimmed = rawPayload.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    String clean = trimmed;
    final int commaIdx = clean.indexOf(',');
    if (clean.startsWith('data:') && commaIdx >= 0) {
      if (clean.substring(0, commaIdx).toLowerCase().contains('image/svg+xml')) {
        return null;
      }
      clean = clean.substring(commaIdx + 1).trim();
    }
    clean = clean.replaceAll(RegExp(r'\s+'), '');
    if (clean.isEmpty) {
      return null;
    }
    try {
      final Uint8List bytes = base64Decode(clean);
      return isSupportedRasterBytes(bytes) ? bytes : null;
    } on FormatException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    final String? svgMarkup = tryExtractSvgMarkup(rawImagePayload);
    final ParsedSvgCaptchaScene? svgScene =
        svgMarkup == null ? null : ParsedSvgCaptchaScene.tryParse(svgMarkup);
    final Uint8List? rasterBytes =
        svgScene != null ? null : tryDecodeRasterBytes(rawImagePayload);

    Widget content;
    if (svgScene != null && svgScene.primitives.isNotEmpty) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(9.0),
        child: CustomPaint(
          key: const ValueKey<String>('fb_svg_captcha_custom_paint'),
          size: Size(width, height),
          painter: _FbSvgCaptchaPainter(
            scene: svgScene,
            semantic: semantic,
            surfaces: surfaces,
          ),
        ),
      );
    } else if (rasterBytes != null) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(9.0),
        child: Image.memory(
          rasterBytes,
          key: const ValueKey<String>('fb_raster_captcha_image'),
          fit: BoxFit.contain,
          width: width,
          height: height,
        ),
      );
    } else {
      content = Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6.0),
          child: Text(
            (isEmptyState || rawImagePayload.trim().isEmpty)
                ? (context.isEn && emptyLabel == '点击获取验证码'
                    ? 'Tap for code'
                    : emptyLabel)
                : (context.isEn && fallbackErrorLabel == '点击重试加载'
                    ? 'Tap to reload'
                    : fallbackErrorLabel),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.0,
              fontWeight: FontWeight.w600,
              color: surfaces.secondaryInk,
            ),
          ),
        ),
      );
    }

    final Widget box = DecoratedBox(
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: SizedBox(
        width: math.max(width, 44.0),
        height: math.max(height, 44.0),
        child: content,
      ),
    );

    if (onTapRefresh == null) {
      return box;
    }
    return HigTouchTarget(
      minWidth: math.max(width, 44.0),
      minHeight: math.max(height, 44.0),
      semanticsLabel: context.tr('图形验证码，点击刷新', 'Security code, tap to refresh'),
      onTap: onTapRefresh,
      child: box,
    );
  }
}

/// 解析后的轻量 SVG 验证码场景模型。
@immutable
class ParsedSvgCaptchaScene {
  const ParsedSvgCaptchaScene({
    required this.viewBox,
    required this.primitives,
  });

  final Rect viewBox;
  final List<_SvgPrimitive> primitives;

  static ParsedSvgCaptchaScene? tryParse(String svgText) {
    final RegExp svgTagRe = RegExp(
      r'<svg\b([^>]*)>',
      caseSensitive: false,
      dotAll: true,
    );
    final RegExpMatch? rootMatch = svgTagRe.firstMatch(svgText);
    if (rootMatch == null) {
      return null;
    }
    final Map<String, String> rootAttrs = _parseXmlAttributes(
      rootMatch.group(1) ?? '',
    );

    Rect viewBox = const Rect.fromLTWH(0.0, 0.0, 160.0, 60.0);
    final String? vbRaw = rootAttrs['viewbox'];
    if (vbRaw != null && vbRaw.trim().isNotEmpty) {
      final List<double> nums = _extractNumbers(vbRaw);
      if (nums.length >= 4 && nums[2] > 0 && nums[3] > 0) {
        viewBox = Rect.fromLTWH(nums[0], nums[1], nums[2], nums[3]);
      }
    } else {
      final double w = _parseDimension(rootAttrs['width']) ?? 160.0;
      final double h = _parseDimension(rootAttrs['height']) ?? 60.0;
      if (w > 0 && h > 0) {
        viewBox = Rect.fromLTWH(0.0, 0.0, w, h);
      }
    }

    final List<_SvgPrimitive> primitives = <_SvgPrimitive>[];
    final List<Matrix4> transformStack = <Matrix4>[Matrix4.identity()];

    final RegExp tokenRe = RegExp(
      r'<(/?)(g|path|rect|circle|ellipse|line|polyline|polygon|text)\b([^>]*?)(/?)>([^<]*)',
      caseSensitive: false,
      dotAll: true,
    );

    int colorSlotCounter = 0;
    for (final RegExpMatch m in tokenRe.allMatches(svgText)) {
      final bool isClosing = m.group(1) == '/';
      final String tag = (m.group(2) ?? '').toLowerCase();
      final String attrChunk = m.group(3) ?? '';
      final bool isSelfClosing = m.group(4) == '/';
      final String trailingText = m.group(5) ?? '';

      if (tag == 'g') {
        if (isClosing) {
          if (transformStack.length > 1) {
            transformStack.removeLast();
          }
        } else if (!isSelfClosing) {
          final Map<String, String> gAttrs = _parseXmlAttributes(attrChunk);
          final Matrix4 next = transformStack.last.clone();
          final Matrix4? local = _parseSvgTransform(gAttrs['transform']);
          if (local != null) {
            next.multiply(local);
          }
          transformStack.add(next);
        }
        continue;
      }
      if (isClosing) {
        continue;
      }

      final Map<String, String> attrs = _parseXmlAttributes(attrChunk);
      final Matrix4 combinedTransform = transformStack.last.clone();
      final Matrix4? elemTransform = _parseSvgTransform(attrs['transform']);
      if (elemTransform != null) {
        combinedTransform.multiply(elemTransform);
      }

      final double opacity =
          (double.tryParse(attrs['opacity'] ?? '') ?? 1.0).clamp(0.0, 1.0);
      final String fillRaw = (attrs['fill'] ?? '').trim().toLowerCase();
      final String strokeRaw = (attrs['stroke'] ?? '').trim().toLowerCase();
      final double strokeWidth =
          (double.tryParse(attrs['stroke-width'] ?? '') ?? 1.5).clamp(0.4, 12.0);
      final bool hasStroke = strokeRaw.isNotEmpty && strokeRaw != 'none';
      final bool hasFill = fillRaw != 'none' &&
          (fillRaw.isNotEmpty || !hasStroke);

      // 判断是否为全画布背景底板 <rect width="100%" height="100%">
      if (tag == 'rect') {
        final String wStr = (attrs['width'] ?? '').trim();
        final String hStr = (attrs['height'] ?? '').trim();
        final double rw = wStr.endsWith('%')
            ? viewBox.width * ((double.tryParse(wStr.replaceAll('%', '')) ?? 100.0) / 100.0)
            : (_parseDimension(wStr) ?? 0.0);
        final double rh = hStr.endsWith('%')
            ? viewBox.height * ((double.tryParse(hStr.replaceAll('%', '')) ?? 100.0) / 100.0)
            : (_parseDimension(hStr) ?? 0.0);
        if (rw >= viewBox.width * 0.92 && rh >= viewBox.height * 0.92) {
          primitives.add(
            _SvgPrimitive.backgroundRect(
              Rect.fromLTWH(
                _parseDimension(attrs['x']) ?? viewBox.left,
                _parseDimension(attrs['y']) ?? viewBox.top,
                rw,
                rh,
              ),
            ),
          );
          continue;
        }
      }

      if (tag == 'text') {
        final String content = trailingText.trim();
        if (content.isNotEmpty) {
          primitives.add(
            _SvgPrimitive.text(
              text: content,
              position: Offset(
                _parseDimension(attrs['x']) ?? 12.0,
                _parseDimension(attrs['y']) ?? (viewBox.height * 0.65),
              ),
              fontSize: _parseDimension(attrs['font-size']) ?? 22.0,
              transform: combinedTransform,
              opacity: opacity,
              colorSlot: colorSlotCounter++,
            ),
          );
        }
        continue;
      }

      ui.Path? path;
      switch (tag) {
        case 'path':
          final String d = attrs['d'] ?? '';
          if (d.trim().isNotEmpty) {
            path = parseSvgPathData(d);
          }
        case 'line':
          final double x1 = _parseDimension(attrs['x1']) ?? 0.0;
          final double y1 = _parseDimension(attrs['y1']) ?? 0.0;
          final double x2 = _parseDimension(attrs['x2']) ?? 0.0;
          final double y2 = _parseDimension(attrs['y2']) ?? 0.0;
          path = ui.Path()
            ..moveTo(x1, y1)
            ..lineTo(x2, y2);
        case 'rect':
          final double x = _parseDimension(attrs['x']) ?? 0.0;
          final double y = _parseDimension(attrs['y']) ?? 0.0;
          final double w = _parseDimension(attrs['width']) ?? 0.0;
          final double h = _parseDimension(attrs['height']) ?? 0.0;
          final double rx = _parseDimension(attrs['rx']) ?? 0.0;
          if (w > 0 && h > 0) {
            path = ui.Path();
            if (rx > 0) {
              path.addRRect(
                RRect.fromRectAndRadius(
                  Rect.fromLTWH(x, y, w, h),
                  Radius.circular(rx),
                ),
              );
            } else {
              path.addRect(Rect.fromLTWH(x, y, w, h));
            }
          }
        case 'circle':
          final double cx = _parseDimension(attrs['cx']) ?? 0.0;
          final double cy = _parseDimension(attrs['cy']) ?? 0.0;
          final double r = _parseDimension(attrs['r']) ?? 0.0;
          if (r > 0) {
            path = ui.Path()
              ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));
          }
        case 'ellipse':
          final double cx = _parseDimension(attrs['cx']) ?? 0.0;
          final double cy = _parseDimension(attrs['cy']) ?? 0.0;
          final double rx = _parseDimension(attrs['rx']) ?? 0.0;
          final double ry = _parseDimension(attrs['ry']) ?? 0.0;
          if (rx > 0 && ry > 0) {
            path = ui.Path()
              ..addOval(
                Rect.fromCenter(
                  center: Offset(cx, cy),
                  width: rx * 2.0,
                  height: ry * 2.0,
                ),
              );
          }
        case 'polyline':
        case 'polygon':
          final List<double> pts = _extractNumbers(attrs['points'] ?? '');
          if (pts.length >= 4) {
            path = ui.Path()..moveTo(pts[0], pts[1]);
            for (int i = 2; i + 1 < pts.length; i += 2) {
              path.lineTo(pts[i], pts[i + 1]);
            }
            if (tag == 'polygon') {
              path.close();
            }
          }
      }

      if (path != null) {
        primitives.add(
          _SvgPrimitive.vector(
            path: path.transform(combinedTransform.storage),
            hasFill: hasFill,
            hasStroke: hasStroke,
            strokeWidth: strokeWidth,
            opacity: opacity,
            colorSlot: colorSlotCounter++,
          ),
        );
      }
    }

    return ParsedSvgCaptchaScene(viewBox: viewBox, primitives: primitives);
  }
}

class _SvgPrimitive {
  const _SvgPrimitive._({
    this.path,
    this.bgRect,
    this.text,
    this.textOffset,
    this.fontSize = 20.0,
    this.textTransform,
    this.hasFill = false,
    this.hasStroke = false,
    this.strokeWidth = 1.5,
    this.opacity = 1.0,
    this.colorSlot = 0,
    this.isBackground = false,
  });

  factory _SvgPrimitive.backgroundRect(Rect rect) => _SvgPrimitive._(
        bgRect: rect,
        isBackground: true,
      );

  factory _SvgPrimitive.vector({
    required ui.Path path,
    required bool hasFill,
    required bool hasStroke,
    required double strokeWidth,
    required double opacity,
    required int colorSlot,
  }) =>
      _SvgPrimitive._(
        path: path,
        hasFill: hasFill,
        hasStroke: hasStroke,
        strokeWidth: strokeWidth,
        opacity: opacity,
        colorSlot: colorSlot,
      );

  factory _SvgPrimitive.text({
    required String text,
    required Offset position,
    required double fontSize,
    required Matrix4 transform,
    required double opacity,
    required int colorSlot,
  }) =>
      _SvgPrimitive._(
        text: text,
        textOffset: position,
        fontSize: fontSize,
        textTransform: transform,
        opacity: opacity,
        colorSlot: colorSlot,
      );

  final ui.Path? path;
  final Rect? bgRect;
  final String? text;
  final Offset? textOffset;
  final double fontSize;
  final Matrix4? textTransform;
  final bool hasFill;
  final bool hasStroke;
  final double strokeWidth;
  final double opacity;
  final int colorSlot;
  final bool isBackground;
}

class _FbSvgCaptchaPainter extends CustomPainter {
  const _FbSvgCaptchaPainter({
    required this.scene,
    required this.semantic,
    required this.surfaces,
  });

  final ParsedSvgCaptchaScene scene;
  final FortuneSemanticTheme semantic;
  final FortuneSurfacePalette surfaces;

  Color _resolveRegisteredAccent(int slot, double opacity) {
    // 严格仅使用已注册的 58 色白名单前景/强调色，确保明暗双主题均具备极高可读对比度
    final List<Color> palette = <Color>[
      surfaces.primaryInk,
      semantic.focusBlue.foreground,
      semantic.orderIndigo.foreground,
      semantic.transferPurple.foreground,
      semantic.positiveInflow.foreground,
      semantic.pendingAmber.foreground,
    ];
    final Color base = opacity < 0.72
        ? surfaces.secondaryInk
        : palette[slot % palette.length];
    return base.withValues(alpha: opacity.clamp(0.18, 1.0));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) {
      return;
    }
    final Rect vb = scene.viewBox;
    if (vb.width <= 0 || vb.height <= 0) {
      return;
    }

    canvas.save();
    // 底板填充
    final Paint bgPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = surfaces.insetSurface;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final double scaleX = size.width / vb.width;
    final double scaleY = size.height / vb.height;
    final double scale = math.min(scaleX, scaleY);
    final double dx = (size.width - vb.width * scale) * 0.5 - vb.left * scale;
    final double dy = (size.height - vb.height * scale) * 0.5 - vb.top * scale;

    canvas.translate(dx, dy);
    canvas.scale(scale, scale);

    for (final _SvgPrimitive prim in scene.primitives) {
      if (prim.isBackground) {
        continue;
      }
      final Color ink = _resolveRegisteredAccent(prim.colorSlot, prim.opacity);

      if (prim.text != null && prim.textOffset != null) {
        canvas.save();
        if (prim.textTransform != null) {
          canvas.transform(prim.textTransform!.storage);
        }
        final TextPainter tp = TextPainter(
          text: TextSpan(
            text: prim.text,
            style: TextStyle(
              fontSize: prim.fontSize,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(prim.textOffset!.dx, prim.textOffset!.dy - tp.height * 0.8),
        );
        canvas.restore();
        continue;
      }

      final ui.Path? p = prim.path;
      if (p == null) {
        continue;
      }
      if (prim.hasFill) {
        final Paint fillPaint = Paint()
          ..style = PaintingStyle.fill
          ..isAntiAlias = true
          ..color = ink;
        canvas.drawPath(p, fillPaint);
      }
      if (prim.hasStroke) {
        final Paint strokePaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = prim.strokeWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..isAntiAlias = true
          ..color = ink;
        canvas.drawPath(p, strokePaint);
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FbSvgCaptchaPainter oldDelegate) {
    return oldDelegate.scene != scene ||
        oldDelegate.semantic != semantic ||
        oldDelegate.surfaces != surfaces;
  }
}

Map<String, String> _parseXmlAttributes(String rawAttrs) {
  final Map<String, String> result = <String, String>{};
  final RegExp attrRe = RegExp(
    r'''([a-zA-Z_:][-a-zA-Z0-9_:.]*)\s*=\s*(?:"([^"]*)"|'([^']*)')''',
  );
  for (final RegExpMatch m in attrRe.allMatches(rawAttrs)) {
    final String key = (m.group(1) ?? '').toLowerCase();
    final String val = m.group(2) ?? m.group(3) ?? '';
    result[key] = val;
  }
  return result;
}

double? _parseDimension(String? raw) {
  if (raw == null) {
    return null;
  }
  final String cleaned =
      raw.trim().replaceAll(RegExp(r'(px|pt|em|rem)$', caseSensitive: false), '');
  return double.tryParse(cleaned);
}

List<double> _extractNumbers(String input) {
  final RegExp numRe = RegExp(r'[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?');
  return numRe
      .allMatches(input)
      .map((RegExpMatch m) => double.tryParse(m.group(0) ?? ''))
      .whereType<double>()
      .toList(growable: false);
}

Matrix4? _parseSvgTransform(String? raw) {
  if (raw == null || raw.trim().isEmpty) {
    return null;
  }
  final Matrix4 result = Matrix4.identity();
  final RegExp fnRe = RegExp(r'([a-zA-Z]+)\s*\(([^)]*)\)');
  for (final RegExpMatch m in fnRe.allMatches(raw)) {
    final String fn = (m.group(1) ?? '').toLowerCase();
    final List<double> args = _extractNumbers(m.group(2) ?? '');
    if (fn == 'translate' && args.isNotEmpty) {
      final double tx = args[0];
      final double ty = args.length > 1 ? args[1] : 0.0;
      result.multiply(Matrix4.translationValues(tx, ty, 0.0));
    } else if (fn == 'scale' && args.isNotEmpty) {
      final double sx = args[0];
      final double sy = args.length > 1 ? args[1] : sx;
      result.multiply(Matrix4.diagonal3Values(sx, sy, 1.0));
    } else if (fn == 'rotate' && args.isNotEmpty) {
      final double rad = args[0] * math.pi / 180.0;
      if (args.length >= 3) {
        final double cx = args[1];
        final double cy = args[2];
        result.multiply(Matrix4.translationValues(cx, cy, 0.0));
        result.multiply(Matrix4.rotationZ(rad));
        result.multiply(Matrix4.translationValues(-cx, -cy, 0.0));
      } else {
        result.multiply(Matrix4.rotationZ(rad));
      }
    }
  }
  return result;
}

/// 完整解析 SVG `<path d="...">` 指令序列（`M/m, L/l, H/h, V/v, C/c, S/s, Q/q, T/t, A/a, Z/z`）。
ui.Path parseSvgPathData(String d) {
  final ui.Path path = ui.Path();
  final RegExp tokenRe = RegExp(
    r'([MmLlHhVvCcSsQqTtAaZz])|([-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)',
  );
  final List<String> tokens = tokenRe
      .allMatches(d)
      .map((RegExpMatch m) => m.group(0)!)
      .toList(growable: false);

  int idx = 0;
  String cmd = '';
  double curX = 0.0;
  double curY = 0.0;
  double startX = 0.0;
  double startY = 0.0;
  double? lastCubicCtrlX;
  double? lastCubicCtrlY;
  double? lastQuadCtrlX;
  double? lastQuadCtrlY;

  bool hasNextNumber() {
    if (idx >= tokens.length) {
      return false;
    }
    final String t = tokens[idx];
    return !RegExp(r'^[A-Za-z]$').hasMatch(t);
  }

  double nextNum() => double.tryParse(tokens[idx++]) ?? 0.0;

  while (idx < tokens.length) {
    final String tok = tokens[idx];
    if (RegExp(r'^[A-Za-z]$').hasMatch(tok)) {
      cmd = tok;
      idx++;
    } else if (cmd.isEmpty) {
      idx++;
      continue;
    }

    switch (cmd) {
      case 'M':
      case 'm':
        bool firstPair = true;
        while (hasNextNumber()) {
          final double nx = nextNum();
          if (!hasNextNumber()) {
            break;
          }
          final double ny = nextNum();
          curX = cmd == 'm' ? curX + nx : nx;
          curY = cmd == 'm' ? curY + ny : ny;
          if (firstPair) {
            path.moveTo(curX, curY);
            startX = curX;
            startY = curY;
            firstPair = false;
          } else {
            path.lineTo(curX, curY);
          }
        }
        lastCubicCtrlX = null;
        lastCubicCtrlY = null;
        lastQuadCtrlX = null;
        lastQuadCtrlY = null;

      case 'L':
      case 'l':
        while (hasNextNumber()) {
          final double nx = nextNum();
          if (!hasNextNumber()) {
            break;
          }
          final double ny = nextNum();
          curX = cmd == 'l' ? curX + nx : nx;
          curY = cmd == 'l' ? curY + ny : ny;
          path.lineTo(curX, curY);
        }
        lastCubicCtrlX = null;
        lastCubicCtrlY = null;
        lastQuadCtrlX = null;
        lastQuadCtrlY = null;

      case 'H':
      case 'h':
        while (hasNextNumber()) {
          final double nx = nextNum();
          curX = cmd == 'h' ? curX + nx : nx;
          path.lineTo(curX, curY);
        }
        lastCubicCtrlX = null;
        lastCubicCtrlY = null;
        lastQuadCtrlX = null;
        lastQuadCtrlY = null;

      case 'V':
      case 'v':
        while (hasNextNumber()) {
          final double ny = nextNum();
          curY = cmd == 'v' ? curY + ny : ny;
          path.lineTo(curX, curY);
        }
        lastCubicCtrlX = null;
        lastCubicCtrlY = null;
        lastQuadCtrlX = null;
        lastQuadCtrlY = null;

      case 'C':
      case 'c':
        while (hasNextNumber()) {
          final double x1 = nextNum();
          if (!hasNextNumber()) break;
          final double y1 = nextNum();
          if (!hasNextNumber()) break;
          final double x2 = nextNum();
          if (!hasNextNumber()) break;
          final double y2 = nextNum();
          if (!hasNextNumber()) break;
          final double x = nextNum();
          if (!hasNextNumber()) break;
          final double y = nextNum();
          final double ax1 = cmd == 'c' ? curX + x1 : x1;
          final double ay1 = cmd == 'c' ? curY + y1 : y1;
          final double ax2 = cmd == 'c' ? curX + x2 : x2;
          final double ay2 = cmd == 'c' ? curY + y2 : y2;
          curX = cmd == 'c' ? curX + x : x;
          curY = cmd == 'c' ? curY + y : y;
          path.cubicTo(ax1, ay1, ax2, ay2, curX, curY);
          lastCubicCtrlX = ax2;
          lastCubicCtrlY = ay2;
          lastQuadCtrlX = null;
          lastQuadCtrlY = null;
        }

      case 'S':
      case 's':
        while (hasNextNumber()) {
          final double x2 = nextNum();
          if (!hasNextNumber()) break;
          final double y2 = nextNum();
          if (!hasNextNumber()) break;
          final double x = nextNum();
          if (!hasNextNumber()) break;
          final double y = nextNum();
          final double ax1 = lastCubicCtrlX != null
              ? 2.0 * curX - lastCubicCtrlX
              : curX;
          final double ay1 = lastCubicCtrlY != null
              ? 2.0 * curY - lastCubicCtrlY
              : curY;
          final double ax2 = cmd == 's' ? curX + x2 : x2;
          final double ay2 = cmd == 's' ? curY + y2 : y2;
          curX = cmd == 's' ? curX + x : x;
          curY = cmd == 's' ? curY + y : y;
          path.cubicTo(ax1, ay1, ax2, ay2, curX, curY);
          lastCubicCtrlX = ax2;
          lastCubicCtrlY = ay2;
          lastQuadCtrlX = null;
          lastQuadCtrlY = null;
        }

      case 'Q':
      case 'q':
        while (hasNextNumber()) {
          final double x1 = nextNum();
          if (!hasNextNumber()) break;
          final double y1 = nextNum();
          if (!hasNextNumber()) break;
          final double x = nextNum();
          if (!hasNextNumber()) break;
          final double y = nextNum();
          final double ax1 = cmd == 'q' ? curX + x1 : x1;
          final double ay1 = cmd == 'q' ? curY + y1 : y1;
          curX = cmd == 'q' ? curX + x : x;
          curY = cmd == 'q' ? curY + y : y;
          path.quadraticBezierTo(ax1, ay1, curX, curY);
          lastQuadCtrlX = ax1;
          lastQuadCtrlY = ay1;
          lastCubicCtrlX = null;
          lastCubicCtrlY = null;
        }

      case 'T':
      case 't':
        while (hasNextNumber()) {
          final double x = nextNum();
          if (!hasNextNumber()) break;
          final double y = nextNum();
          final double ax1 =
              lastQuadCtrlX != null ? 2.0 * curX - lastQuadCtrlX : curX;
          final double ay1 =
              lastQuadCtrlY != null ? 2.0 * curY - lastQuadCtrlY : curY;
          curX = cmd == 't' ? curX + x : x;
          curY = cmd == 't' ? curY + y : y;
          path.quadraticBezierTo(ax1, ay1, curX, curY);
          lastQuadCtrlX = ax1;
          lastQuadCtrlY = ay1;
          lastCubicCtrlX = null;
          lastCubicCtrlY = null;
        }

      case 'A':
      case 'a':
        while (hasNextNumber()) {
          final double rx = nextNum().abs();
          if (!hasNextNumber()) break;
          final double ry = nextNum().abs();
          if (!hasNextNumber()) break;
          final double rotDeg = nextNum();
          if (!hasNextNumber()) break;
          final bool largeArc = nextNum() != 0.0;
          if (!hasNextNumber()) break;
          final bool sweep = nextNum() != 0.0;
          if (!hasNextNumber()) break;
          final double x = nextNum();
          if (!hasNextNumber()) break;
          final double y = nextNum();
          curX = cmd == 'a' ? curX + x : x;
          curY = cmd == 'a' ? curY + y : y;
          if (rx == 0.0 || ry == 0.0) {
            path.lineTo(curX, curY);
          } else {
            path.arcToPoint(
              Offset(curX, curY),
              radius: Radius.elliptical(rx, ry),
              rotation: rotDeg,
              largeArc: largeArc,
              clockwise: sweep,
            );
          }
          lastCubicCtrlX = null;
          lastCubicCtrlY = null;
          lastQuadCtrlX = null;
          lastQuadCtrlY = null;
        }

      case 'Z':
      case 'z':
        path.close();
        curX = startX;
        curY = startY;
        lastCubicCtrlX = null;
        lastCubicCtrlY = null;
        lastQuadCtrlX = null;
        lastQuadCtrlY = null;

      default:
        if (hasNextNumber()) {
          idx++;
        }
    }
  }

  return path;
}

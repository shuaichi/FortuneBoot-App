import 'dart:io';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/app/fortune_app.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:path/path.dart' as p;

/// 五层架构层级枚举（对应《卷 C-01 §4.2 & 图 3》）。
enum ArchLayer {
  l1AppShell,
  l2Features,
  l3DomainShared,
  l4aDesignSystem,
  l4bCore,
}

class FileLayerCoord {
  const FileLayerCoord({
    required this.relativePath,
    required this.layer,
    this.featureModule,
  });

  final String relativePath;
  final ArchLayer layer;
  final String? featureModule;
}

/// `G-M1-01` 五层整洁架构跨层依赖静态扫描器（支持 `package:fortuneboot/...` 与任意相对路径解析）。
class ArchitectureDependencyScanner {
  const ArchitectureDependencyScanner();

  static const Set<String> legalTopLevelDirectories = <String>{
    'app',
    'features',
    'domain_shared',
    'design_system',
    'l10n',
    'core',
  };

  static const Set<String> legalTopLevelFiles = <String>{
    'main.dart',
  };

  static const Set<String> legalThirteenFeatures = <String>{
    'auth_onboarding',
    'groups_books',
    'dashboard',
    'quick_add',
    'bills',
    'accounts',
    'finance_orders',
    'goods_keeper',
    'recurring_bills',
    'dictionaries',
    'currencies',
    'stats_insights',
    'settings_diagnostics',
  };

  static const Set<String> l5NativePluginPackages = <String>{
    'fortuneboot_ohos_security',
    'shared_preferences_ohos',
    'path_provider_ohos',
    'image_picker_ohos',
    'file_selector_ohos',
  };

  /// 分类 `lib/` 下的相对路径（使用 `/` 分隔符）；非法顶层目录或第 14 个特性模块抛出描述性错误。
  FileLayerCoord classifyLibRelativePath(String relPath) {
    final List<String> segs = p.posix.split(p.posix.normalize(relPath));
    if (segs.isEmpty || segs.first == '..' || segs.first == '.') {
      throw FormatException('路径越出 lib/ 根目录: $relPath');
    }
    if (segs.length == 1) {
      if (legalTopLevelFiles.contains(segs.first)) {
        return FileLayerCoord(
          relativePath: relPath,
          layer: ArchLayer.l1AppShell,
        );
      }
      throw FormatException('非法 lib/ 顶层文件: $relPath');
    }

    final String top = segs.first;
    if (!legalTopLevelDirectories.contains(top)) {
      throw FormatException('非法 lib/ 顶层目录 "$top" ($relPath)');
    }
    switch (top) {
      case 'app':
        return FileLayerCoord(
          relativePath: relPath,
          layer: ArchLayer.l1AppShell,
        );
      case 'features':
        if (segs.length < 3) {
          throw FormatException('lib/features/ 下禁止直接放置散落文件: $relPath');
        }
        final String featureName = segs[1];
        if (!legalThirteenFeatures.contains(featureName)) {
          throw FormatException(
            '检测到未授权的第 14+ 特性目录 "lib/features/$featureName" ($relPath)',
          );
        }
        return FileLayerCoord(
          relativePath: relPath,
          layer: ArchLayer.l2Features,
          featureModule: featureName,
        );
      case 'domain_shared':
        return FileLayerCoord(
          relativePath: relPath,
          layer: ArchLayer.l3DomainShared,
        );
      case 'design_system':
      case 'l10n':
        return FileLayerCoord(
          relativePath: relPath,
          layer: ArchLayer.l4aDesignSystem,
        );
      case 'core':
        return FileLayerCoord(
          relativePath: relPath,
          layer: ArchLayer.l4bCore,
        );
      default:
        throw FormatException('未识别顶层目录: $top');
    }
  }

  /// 扫描单份虚拟或真实源码文件，返回所有违规依赖描述（空列表代表 0 违规）。
  List<String> scanDartSource({
    required String sourceRelPathInLib,
    required String dartSource,
  }) {
    final List<String> violations = <String>[];
    late final FileLayerCoord fromCoord;
    try {
      fromCoord = classifyLibRelativePath(sourceRelPathInLib);
    } on FormatException catch (e) {
      violations.add(e.message);
      return violations;
    }

    final String stripped = stripDartComments(dartSource);
    final RegExp directiveRegex = RegExp(
      r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''',
      multiLine: true,
    );

    for (final RegExpMatch match in directiveRegex.allMatches(stripped)) {
      final String uriText = match.group(1)!.trim();
      if (uriText.startsWith('dart:')) {
        continue;
      }

      // L3 严禁直接依赖 Flutter UI 组件层
      if (fromCoord.layer == ArchLayer.l3DomainShared &&
          uriText.startsWith('package:flutter/')) {
        violations.add(
          '[L3->UI 违规] $sourceRelPathInLib 严禁依赖 Flutter UI 包 "$uriText"',
        );
        continue;
      }

      // L4B (core) 严禁直接 import L5 鸿蒙原生插件包（须由 L5/L1 依赖倒置注入）
      if (fromCoord.layer == ArchLayer.l4bCore &&
          uriText.startsWith('package:')) {
        final String pkgName =
            uriText.substring('package:'.length).split('/').first;
        if (l5NativePluginPackages.contains(pkgName)) {
          violations.add(
            '[L4B->L5 逆向依赖违规] $sourceRelPathInLib 严禁直接引用原生适配包 "$uriText"',
          );
          continue;
        }
      }

      String? targetRelInLib;
      if (uriText.startsWith('package:fortuneboot/')) {
        targetRelInLib = p.posix.normalize(
          uriText.substring('package:fortuneboot/'.length),
        );
      } else if (!uriText.startsWith('package:')) {
        final String fromDir = p.posix.dirname(sourceRelPathInLib);
        targetRelInLib = p.posix.normalize(p.posix.join(fromDir, uriText));
      }

      if (targetRelInLib == null) {
        continue;
      }

      late final FileLayerCoord toCoord;
      try {
        toCoord = classifyLibRelativePath(targetRelInLib);
      } on FormatException catch (e) {
        violations.add(
          '[$sourceRelPathInLib -> $uriText] 目标路径非法: ${e.message}',
        );
        continue;
      }

      final String? edgeError = _validateDirectedEdge(
        from: fromCoord,
        to: toCoord,
        rawDirectiveUri: uriText,
      );
      if (edgeError != null) {
        violations.add(edgeError);
      }
    }
    return violations;
  }

  String? _validateDirectedEdge({
    required FileLayerCoord from,
    required FileLayerCoord to,
    required String rawDirectiveUri,
  }) {
    switch (from.layer) {
      case ArchLayer.l1AppShell:
        return null;
      case ArchLayer.l2Features:
        if (to.layer == ArchLayer.l1AppShell) {
          return '[L2->L1 逆向依赖违规] ${from.relativePath} 禁止引用 L1 ($rawDirectiveUri)';
        }
        if (to.layer == ArchLayer.l2Features &&
            to.featureModule != from.featureModule) {
          return '[L2<->L2 横向依赖违规] ${from.relativePath} (${from.featureModule}) '
              '禁止横向直接引用另一特性模块 ${to.featureModule} ($rawDirectiveUri)';
        }
        return null;
      case ArchLayer.l3DomainShared:
        if (to.layer != ArchLayer.l3DomainShared &&
            to.layer != ArchLayer.l4bCore) {
          return '[L3 越权依赖违规] ${from.relativePath} 仅允许依赖 L4B core， '
              '实际引用了 ${to.layer.name} ($rawDirectiveUri)';
        }
        return null;
      case ArchLayer.l4aDesignSystem:
        if (to.layer != ArchLayer.l4aDesignSystem &&
            to.layer != ArchLayer.l4bCore) {
          return '[L4A 越权依赖违规] ${from.relativePath} 仅允许依赖 L4A 自身或 L4B core， '
              '实际引用了 ${to.layer.name} ($rawDirectiveUri)';
        }
        return null;
      case ArchLayer.l4bCore:
        if (to.layer != ArchLayer.l4bCore) {
          return '[L4B 逆向依赖违规] ${from.relativePath} 必须保持零反向业务依赖， '
              '实际引用了 ${to.layer.name} ($rawDirectiveUri)';
        }
        return null;
    }
  }
}

/// `G-M1-01` 58 色严格白名单静态源码扫描器（覆盖 `Color(...)`、`fromARGB`、`fromRGBO`、`HSLColor`、`HSVColor`、`Colors.*` 与 `#RRGGBB`）。
class SourceColorWhitelistScanner {
  const SourceColorWhitelistScanner();

  /// 仅允许 `WcagColorAudit.compositeOverOpaque` 内部使用动态通道 `Color.fromARGB` 进行真 RGBA 对比度叠加计算。
  static const String allowedCompositeHelperRelPath =
      'design_system/tokens/registered_hex_whitelist.dart';

  List<String> scanDartSource({
    required String sourceRelPathInLib,
    required String dartSource,
  }) {
    const WcagColorAudit colorAudit = WcagColorAudit();
    final List<String> violations = <String>[];
    final String stripped = stripDartComments(dartSource);

    // 1. 严禁使用 Material `Colors.*` 或 Cupertino `CupertinoColors.*` 野生调色板
    final RegExp materialColorsRegex = RegExp(
      r'\b(?:Colors|CupertinoColors)\s*\.\s*[a-zA-Z_]\w*',
    );
    for (final RegExpMatch m in materialColorsRegex.allMatches(stripped)) {
      violations.add(
        '[野生色板违规] $sourceRelPathInLib 禁止使用未受控色板 "${m.group(0)}"',
      );
    }

    // 2. 严禁使用 HSLColor / HSVColor 动态派生非白名单色
    final RegExp hslHsvRegex = RegExp(r'\b(?:HSLColor|HSVColor)\b');
    for (final RegExpMatch m in hslHsvRegex.allMatches(stripped)) {
      violations.add(
        '[动态色彩空间违规] $sourceRelPathInLib 禁止使用 "${m.group(0)}" 派生未注册颜色',
      );
    }

    // 3. 扫描 Color(0xAARRGGBB) 或十进制整数构造
    final RegExp colorHexCtor = RegExp(
      r'\bColor\s*\(\s*(0x[0-9a-fA-F]+|\d+)\s*\)',
    );
    for (final RegExpMatch m in colorHexCtor.allMatches(stripped)) {
      final String literal = m.group(1)!;
      final int? argb = literal.startsWith('0x') || literal.startsWith('0X')
          ? int.tryParse(literal.substring(2), radix: 16)
          : int.tryParse(literal);
      if (argb == null) {
        violations.add('[$sourceRelPathInLib] 无法解析 Color 字面量: $literal');
        continue;
      }
      final String hex6 =
          '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
      if (!kRegisteredHexWhitelist.contains(hex6)) {
        violations.add(
          '[未注册 Color 字面量] $sourceRelPathInLib 出现白名单外颜色 $literal (归一化 $hex6)',
        );
      }
    }

    // 4. 扫描 Color.fromARGB(...) 与 Color.fromRGBO(...)
    final RegExp fromArgbRgbo = RegExp(
      r'\bColor\s*\.\s*(fromARGB|fromRGBO)\s*\(([^)]*)\)',
    );
    for (final RegExpMatch m in fromArgbRgbo.allMatches(stripped)) {
      final String ctorName = m.group(1)!;
      final List<String> args =
          m.group(2)!.split(',').map((String s) => s.trim()).toList();
      if (args.length != 4) {
        violations.add('[$sourceRelPathInLib] 非法 Color.$ctorName 参数数量');
        continue;
      }
      final List<int?> parsedInts = args.map(_parseIntLiteral).toList();
      final int? r = ctorName == 'fromARGB' ? parsedInts[1] : parsedInts[0];
      final int? g = ctorName == 'fromARGB' ? parsedInts[2] : parsedInts[1];
      final int? b = ctorName == 'fromARGB' ? parsedInts[3] : parsedInts[2];

      if (r == null || g == null || b == null) {
        if (sourceRelPathInLib != allowedCompositeHelperRelPath) {
          violations.add(
            '[动态 RGB 构造违规] $sourceRelPathInLib 禁止动态调用 Color.$ctorName(${m.group(2)})',
          );
        }
        continue;
      }
      final String hex6 = colorAudit.rgbToHex6(r, g, b);
      if (!kRegisteredHexWhitelist.contains(hex6)) {
        violations.add(
          '[未注册 RGB 色值] $sourceRelPathInLib Color.$ctorName 归一化为 $hex6，不在 58 色白名单内',
        );
      }
    }

    // 5. 扫描字符串中的 #RRGGBB / #AARRGGBB 字面量
    final RegExp inlineHexRegex = RegExp(
      r'#(?!\{)([0-9a-fA-F]{8}|[0-9a-fA-F]{6})\b',
    );
    for (final RegExpMatch m in inlineHexRegex.allMatches(stripped)) {
      final String rawDigits = m.group(1)!.toUpperCase();
      final String hex6 = rawDigits.length == 8
          ? '#${rawDigits.substring(2)}'
          : '#$rawDigits';
      if (!kRegisteredHexWhitelist.contains(hex6)) {
        violations.add(
          '[未注册 HEX 字符串] $sourceRelPathInLib 出现白名单外色号 "#$rawDigits" (归一化 $hex6)',
        );
      }
    }

    return violations;
  }

  static int? _parseIntLiteral(String raw) {
    if (raw.startsWith('0x') || raw.startsWith('0X')) {
      return int.tryParse(raw.substring(2), radix: 16);
    }
    return int.tryParse(raw);
  }
}

String stripDartComments(String source) {
  final StringBuffer out = StringBuffer();
  int i = 0;
  final int len = source.length;
  while (i < len) {
    if (i + 1 < len && source[i] == '/' && source[i + 1] == '/') {
      i += 2;
      while (i < len && source[i] != '\n') {
        i++;
      }
      continue;
    }
    if (i + 1 < len && source[i] == '/' && source[i + 1] == '*') {
      i += 2;
      while (i + 1 < len && !(source[i] == '*' && source[i + 1] == '/')) {
        if (source[i] == '\n') {
          out.write('\n');
        }
        i++;
      }
      i += 2;
      continue;
    }
    if (source[i] == "'" || source[i] == '"') {
      final String quote = source[i];
      final bool isTriple = i + 2 < len &&
          source[i + 1] == quote &&
          source[i + 2] == quote;
      if (isTriple) {
        out.write('$quote$quote$quote');
        i += 3;
        while (i < len) {
          if (source[i] == r'\' && i + 1 < len) {
            out
              ..write(source[i])
              ..write(source[i + 1]);
            i += 2;
            continue;
          }
          if (i + 2 < len &&
              source[i] == quote &&
              source[i + 1] == quote &&
              source[i + 2] == quote) {
            out.write('$quote$quote$quote');
            i += 3;
            break;
          }
          out.write(source[i]);
          i++;
        }
        continue;
      } else {
        out.write(quote);
        i++;
        while (i < len) {
          if (source[i] == r'\' && i + 1 < len) {
            out
              ..write(source[i])
              ..write(source[i + 1]);
            i += 2;
            continue;
          }
          out.write(source[i]);
          if (source[i] == quote) {
            i++;
            break;
          }
          i++;
        }
        continue;
      }
    }
    out.write(source[i]);
    i++;
  }
  return out.toString();
}

void main() {
  final Directory repoRoot = Directory.current;
  final Directory libDir = Directory(p.join(repoRoot.path, 'lib'));
  const ArchitectureDependencyScanner archScanner =
      ArchitectureDependencyScanner();
  const SourceColorWhitelistScanner colorScanner =
      SourceColorWhitelistScanner();
  const WcagColorAudit colorAudit = WcagColorAudit();

  group('G-M1-01 (1) 五层整洁架构目录与 10 条法定跨层依赖边门禁', () {
    test('lib/ 顶层目录与 features/ 唯一法定 13 模块 1:1 严格吻合（零历史遗留目录、零未跟踪 generated 目录）', () {
      expect(libDir.existsSync(), isTrue);

      final Set<String> actualTopDirs = <String>{};
      final Set<String> actualTopFiles = <String>{};
      for (final FileSystemEntity entity in libDir.listSync()) {
        final String name = p.basename(entity.path);
        if (entity is Directory) {
          actualTopDirs.add(name);
        } else if (entity is File) {
          actualTopFiles.add(name);
        }
      }

      expect(
        actualTopDirs,
        equals(ArchitectureDependencyScanner.legalTopLevelDirectories),
      );
      expect(
        actualTopFiles,
        equals(ArchitectureDependencyScanner.legalTopLevelFiles),
      );

      final Directory featuresDir = Directory(p.join(libDir.path, 'features'));
      final Set<String> actualFeatures = featuresDir
          .listSync()
          .whereType<Directory>()
          .map((Directory d) => p.basename(d.path))
          .toSet();
      expect(actualFeatures.length, equals(13));
      expect(
        actualFeatures,
        equals(ArchitectureDependencyScanner.legalThirteenFeatures),
      );
    });

    test('全仓 lib/**/*.dart 跨层依赖静态扫描 0 违规', () {
      final List<File> dartFiles = libDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((File f) => f.path.endsWith('.dart'))
          .toList();
      expect(dartFiles, isNotEmpty);

      final List<String> allViolations = <String>[];
      for (final File file in dartFiles) {
        final String relPath = p.posix.joinAll(
          p.split(p.relative(file.path, from: libDir.path)),
        );
        allViolations.addAll(
          archScanner.scanDartSource(
            sourceRelPathInLib: relPath,
            dartSource: file.readAsStringSync(),
          ),
        );
      }
      expect(allViolations, isEmpty, reason: allViolations.join('\n'));
    });

    test('负向反例自检：注入逆向边、L3->L4A、L2<->L2 横向引用、相对路径逃逸、第 14 模块与 L4B->L5 必须 100% 检出报错', () {
      expect(
        archScanner.scanDartSource(
          sourceRelPathInLib: 'core/bad_reverse.dart',
          dartSource:
              "import 'package:fortuneboot/domain_shared/domain_shared.dart';",
        ),
        isNotEmpty,
      );
      expect(
        archScanner.scanDartSource(
          sourceRelPathInLib: 'domain_shared/bad_ui.dart',
          dartSource:
              "import 'package:fortuneboot/design_system/design_system.dart';",
        ),
        isNotEmpty,
      );
      expect(
        archScanner.scanDartSource(
          sourceRelPathInLib: 'domain_shared/bad_material.dart',
          dartSource: "import 'package:flutter/material.dart';",
        ),
        isNotEmpty,
      );
      expect(
        archScanner.scanDartSource(
          sourceRelPathInLib: 'features/bills/bills_bad.dart',
          dartSource:
              "import 'package:fortuneboot/features/accounts/accounts.dart';",
        ),
        isNotEmpty,
      );
      expect(
        archScanner.scanDartSource(
          sourceRelPathInLib: 'features/accounts/widgets/escape.dart',
          dartSource: "import '../../bills/bills.dart';",
        ),
        isNotEmpty,
      );
      expect(
        archScanner.scanDartSource(
          sourceRelPathInLib: 'features/foo/foo.dart',
          dartSource: 'class Foo {}',
        ),
        isNotEmpty,
      );
      expect(
        archScanner.scanDartSource(
          sourceRelPathInLib: 'core/platform/bad_ohos_import.dart',
          dartSource:
              "import 'package:fortuneboot_ohos_security/fortuneboot_ohos_security.dart';",
        ),
        isNotEmpty,
      );
    });
  });

  group('G-M1-01 (2) 128 色机器可读白名单、零野生色静态门禁与 W3C WCAG 2.1 全 40 套主题矩阵对比度', () {
    test('REGISTERED_HEX_WHITELIST 精确包含 128 项标准 6 位大写 HEX 且与 HigColorTokens 1:1 双射', () {
      expect(kRegisteredHexWhitelist.length, equals(128));
      expect(HigColorTokens.entries.length, equals(128));

      final RegExp hex6Format = RegExp(r'^#[0-9A-F]{6}$');
      final Set<String> seenHex = <String>{};
      for (int i = 0; i < HigColorTokens.entries.length; i++) {
        final RegisteredColorTokenEntry entry = HigColorTokens.entries[i];
        expect(entry.index, equals(i + 1));
        expect(hex6Format.hasMatch(entry.hex), isTrue);
        expect(
          colorAudit.normalizeColorToHex6(entry.color),
          equals(entry.hex),
        );
        expect(kRegisteredHexWhitelist.contains(entry.hex), isTrue);
        seenHex.add(entry.hex);
      }
      expect(seenHex.length, equals(128));
      expect(seenHex, equals(kRegisteredHexWhitelist));
    });

    test('全仓 lib/**/*.dart 静态色彩扫描 0 野生色、0 Colors.*、0 HSLColor/HSVColor', () {
      final List<File> dartFiles = libDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((File f) => f.path.endsWith('.dart'))
          .toList();

      final List<String> colorViolations = <String>[];
      for (final File file in dartFiles) {
        final String relPath = p.posix.joinAll(
          p.split(p.relative(file.path, from: libDir.path)),
        );
        colorViolations.addAll(
          colorScanner.scanDartSource(
            sourceRelPathInLib: relPath,
            dartSource: file.readAsStringSync(),
          ),
        );
      }
      expect(colorViolations, isEmpty, reason: colorViolations.join('\n'));
    });

    test('负向反例自检：注入 Color(0xFF123456)、Color.fromRGBO(18,52,86,1.0)、Colors.pink、#ABCDEF 与 HSLColor 必报错', () {
      expect(
        colorScanner.scanDartSource(
          sourceRelPathInLib: 'features/dashboard/wild1.dart',
          dartSource: 'const c = Color(0xFF123456);',
        ),
        isNotEmpty,
      );
      expect(
        colorScanner.scanDartSource(
          sourceRelPathInLib: 'features/dashboard/wild2.dart',
          dartSource: 'final c = Color.fromRGBO(18, 52, 86, 1.0);',
        ),
        isNotEmpty,
      );
      expect(
        colorScanner.scanDartSource(
          sourceRelPathInLib: 'features/dashboard/wild3.dart',
          dartSource: 'final c = Colors.pink;',
        ),
        isNotEmpty,
      );
      expect(
        colorScanner.scanDartSource(
          sourceRelPathInLib: 'features/dashboard/wild4.dart',
          dartSource: "const rawHex = '#ABCDEF';",
        ),
        isNotEmpty,
      );
      expect(
        colorScanner.scanDartSource(
          sourceRelPathInLib: 'features/dashboard/wild5.dart',
          dartSource: 'final h = HSLColor.fromAHSL(1.0, 180.0, 0.5, 0.5);',
        ),
        isNotEmpty,
      );
    });

    test('W3C WCAG 2.1 基准锚点四位精度核对与 Mode A/B/C/D × Light/Dark 八套主题全表面对比度 >= 4.94:1', () {
      expect(
        colorAudit.computeContrastRatio(
          foreground: HigColorTokens.successTealLight,
          background: HigColorTokens.tealTintLight,
        ),
        closeTo(5.2480, 0.001),
      );
      expect(
        colorAudit.computeContrastRatio(
          foreground: HigColorTokens.orderIndigoDark,
          background: HigColorTokens.cardPrimaryDark,
        ),
        closeTo(5.7041, 0.001),
      );
      expect(
        colorAudit.computeContrastRatio(
          foreground: HigColorTokens.mutedSlateLight,
          background: HigColorTokens.cardDividerLight,
        ),
        closeTo(6.1468, 0.001),
      );
      expect(
        colorAudit.computeContrastRatio(
          foreground: HigColorTokens.mutedZincDark,
          background: HigColorTokens.disabledZincDark,
        ),
        closeTo(5.8116, 0.001),
      );

      for (final FortuneBrandTheme brand in FortuneBrandTheme.values) {
        for (final FinanceColorMode mode in FinanceColorMode.values) {
          for (final Brightness brightness in Brightness.values) {
            final ThemeData themeData = buildFortuneThemeData(
              brightness: brightness,
              financeColorMode: mode,
              brandTheme: brand,
            );
            final FortuneSemanticTheme semantic =
                themeData.extension<FortuneSemanticTheme>()!;

            final ColorScheme cs = themeData.colorScheme;
            final List<Color> themeColors = <Color>[
              themeData.scaffoldBackgroundColor,
              themeData.cardColor,
              themeData.dividerColor,
              themeData.disabledColor,
              themeData.hintColor,
              cs.primary,
              cs.onPrimary,
              cs.primaryContainer,
              cs.onPrimaryContainer,
              cs.secondary,
              cs.onSecondary,
              cs.secondaryContainer,
              cs.onSecondaryContainer,
              cs.tertiary,
              cs.onTertiary,
              cs.tertiaryContainer,
              cs.onTertiaryContainer,
              cs.error,
              cs.onError,
              cs.errorContainer,
              cs.onErrorContainer,
              cs.surface,
              cs.onSurface,
              cs.surfaceContainerHighest,
              cs.onSurfaceVariant,
              cs.outline,
              cs.outlineVariant,
            ];
            for (final Color c in themeColors) {
              expect(
                colorAudit.isRegisteredColor(c),
                isTrue,
                reason:
                    '($brand, $mode, $brightness) 出现非白名单颜色 ${colorAudit.normalizeColorToHex6(c)}',
              );
            }

            for (final AuditedContrastPair pair
                in semantic.buildAuditedContrastMatrix()) {
              expect(colorAudit.isRegisteredColor(pair.foreground), isTrue);
              expect(colorAudit.isRegisteredColor(pair.background), isTrue);
              final double ratio = pair.contrastRatio;
              expect(
                ratio,
                greaterThanOrEqualTo(WcagColorAudit.minimumSystemContrastFloor),
                reason:
                    '($brand, $mode, $brightness) ${pair.label} 对比度 $ratio 低于 4.94:1 底线',
              );
            }
          }
        }
      }

      final FortuneSemanticTheme lightA = FortuneSemanticTheme.resolve(
        brightness: Brightness.light,
      );
      final FortuneSemanticTheme lightB = FortuneSemanticTheme.resolve(
        brightness: Brightness.light,
        financeColorMode: FinanceColorMode.modeB,
      );
      expect(
        lightA.positiveInflow.foreground,
        equals(lightB.negativeOutflow.foreground),
      );
      expect(
        lightA.negativeOutflow.foreground,
        equals(lightB.positiveInflow.foreground),
      );
      expect(lightA.focusBlue, equals(lightB.focusBlue));
      expect(lightA.systemSuccessTeal, equals(lightB.systemSuccessTeal));
      expect(lightA.transferPurple, equals(lightB.transferPurple));
      expect(lightA.pendingAmber, equals(lightB.pendingAmber));
      expect(lightA.orderIndigo, equals(lightB.orderIndigo));
      expect(lightA.editingSlate, equals(lightB.editingSlate));
      expect(lightA.neutralGraphite, equals(lightB.neutralGraphite));
      expect(lightA.dangerCrimson, equals(lightB.dangerCrimson));

      expect(
        FinanceColorMode.convergeFromLegacy(legacyPresetName: 'deuteranopia'),
        equals(FinanceColorMode.modeC),
      );
      expect(
        FinanceColorMode.convergeFromLegacy(legacyPresetName: 'tritanopia'),
        equals(FinanceColorMode.modeD),
      );
      expect(
        FinanceColorMode.convergeFromLegacy(
          legacyPresetName: 'corrupted_unknown_value',
          legacyIncomeArgb: 0x00000000,
          legacyExpenseArgb: 0x00000000,
        ),
        equals(FinanceColorMode.modeA),
      );
    });
  });

  group('G-M1-01 (3) 非线性 HIG AX5 字阶、3.0x 零孤字 BalancedCjkLabel 与五姿态六 Profile 矩阵', () {
    test('HigTypographyScale 在 1.0x/1.35x/2.0x/3.0x 下严守 10pt/11pt 硬底线且主次字阶严格单调无倒挂', () {
      expect(HigTypographyScale.standard1x.scale(8.0), equals(10.0));
      expect(HigTypographyScale.standard1x.scale(9.0), equals(10.0));
      expect(
        HigTypographyScale.standard1x.scaleFinancialCents(9.0),
        equals(11.0),
      );

      const HigTypographyScale s3 = HigTypographyScale.ax3x;
      expect(s3.scale(28.0), closeTo(56.0, 0.01));
      expect(s3.scale(22.0), closeTo(49.0, 0.01));
      expect(s3.scale(18.0), closeTo(42.0, 0.01));
      expect(s3.scale(16.0), closeTo(35.0, 0.01));
      expect(s3.scale(13.0), closeTo(31.0, 0.01));
      expect(s3.scale(12.0), closeTo(28.0, 0.01));
      expect(s3.scale(11.0), closeTo(26.0, 0.01));
      expect(s3.scale(10.0), closeTo(24.0, 0.01));

      expect(
        HigTypographyScale.standard1x.isExpandedAccessibilityLayout,
        isFalse,
      );
      expect(
        HigTypographyScale.large135x.isExpandedAccessibilityLayout,
        isTrue,
      );
      expect(HigTypographyScale.ax3x.isExpandedAccessibilityLayout, isTrue);

      const List<double> hierarchyBases = <double>[
        10.0,
        11.0,
        12.0,
        13.0,
        14.0,
        15.0,
        16.0,
        18.0,
        20.0,
        22.0,
        24.0,
        28.0,
      ];
      const List<HigTypographyScale> scales = <HigTypographyScale>[
        HigTypographyScale.standard1x,
        HigTypographyScale.large135x,
        HigTypographyScale.ax2x,
        HigTypographyScale.ax3x,
      ];

      for (final HigTypographyScale scaler in scales) {
        for (int i = 0; i < hierarchyBases.length - 1; i++) {
          final double smaller = scaler.scale(hierarchyBases[i]);
          final double larger = scaler.scale(hierarchyBases[i + 1]);
          expect(
            larger,
            greaterThan(smaller),
            reason:
                '${scaler.scaleFactor}x 下 ${hierarchyBases[i + 1]}pt ($larger) 必须严格大于 ${hierarchyBases[i]}pt ($smaller)',
          );
        }
      }
    });

    testWidgets(
      'BalancedCjkLabel 在 3.0x 窄容器下对「私有节点连接」「育儿专项账本」「放弃复制并新建」0 溢出且 0 末行单字孤行',
      (WidgetTester tester) async {
        const HigTypographyScale ax3 = HigTypographyScale.ax3x;
        const TextStyle baseStyle = TextStyle(fontSize: 14.0);
        final List<(String, double)> cases = <(String, double)>[
          ('私有节点连接', 164.0),
          ('育儿专项账本', 164.0),
          ('放弃复制并新建', 102.0),
          ('放弃复制并新建', 196.0),
        ];

        for (final (String sample, double narrowWidth) in cases) {
          final List<String> unprotectedLines =
              BalancedCjkLabel.measureVisibleLines(
            renderedText: sample,
            effectiveStyle: baseStyle,
            textScaler: ax3,
            maxWidth: narrowWidth,
          );
          expect(
            unprotectedLines.last.runes.length,
            equals(1),
            reason: '前置条件：$sample 在宽度 $narrowWidth 下自然折行应触发 1 字孤行',
          );

          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(textScaler: ax3),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Center(
                  child: SizedBox(
                    width: narrowWidth,
                    child: BalancedCjkLabel(sample, style: baseStyle),
                  ),
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull);

          final Text renderedTextWidget = tester.widget<Text>(find.byType(Text));
          final String actualRenderedString = renderedTextWidget.data!;
          final List<String> balancedLines =
              BalancedCjkLabel.measureVisibleLines(
            renderedText: actualRenderedString,
            effectiveStyle: baseStyle,
            textScaler: ax3,
            maxWidth: narrowWidth,
          );

          expect(balancedLines.length, greaterThanOrEqualTo(2));
          expect(
            balancedLines.last.runes.length,
            greaterThanOrEqualTo(2),
            reason:
                '$sample 在 3.0x 宽度 $narrowWidth 下末行不能出现单字孤行，实际分行: $balancedLines',
          );
        }
      },
    );

    test('PostureMetrics 五姿态六组 LayoutProfile 与 24pt 物理折痕禁区零重叠校验', () {
      final PostureMetrics phonePortrait = PostureMetrics.resolve(
        viewportSize: const Size(390.0, 844.0),
      );
      expect(phonePortrait.layoutProfile, equals(LayoutProfile.phoneCompact));
      expect(phonePortrait.hasPhysicalHingeExclusion, isFalse);

      final PostureMetrics phoneLandscape = PostureMetrics.resolve(
        viewportSize: const Size(932.0, 430.0),
      );
      expect(phoneLandscape.layoutProfile, equals(LayoutProfile.phoneCompact));

      final PostureMetrics tabletCompact = PostureMetrics.resolve(
        viewportSize: const Size(640.0, 716.0),
      );
      expect(
        tabletCompact.layoutProfile,
        equals(LayoutProfile.tabletDualPaneCompactRail),
      );
      expect(tabletCompact.navigationRailWidth, equals(72.0));
      expect(tabletCompact.rightWorkbenchWidth, equals(336.0));

      final PostureMetrics tablet768 = PostureMetrics.resolve(
        viewportSize: const Size(768.0, 716.0),
      );
      final PostureMetrics tablet1055 = PostureMetrics.resolve(
        viewportSize: const Size(1055.0, 768.0),
      );
      expect(
        tablet768.layoutProfile,
        equals(LayoutProfile.tabletDualPaneExpandedTree),
      );
      expect(
        tablet1055.layoutProfile,
        equals(LayoutProfile.tabletDualPaneExpandedTree),
      );
      expect(tablet768.navigationRailWidth, equals(214.0));

      final PostureMetrics tablet1056 = PostureMetrics.resolve(
        viewportSize: const Size(1056.0, 768.0),
      );
      expect(
        tablet1056.layoutProfile,
        equals(LayoutProfile.tabletThreeColumnWorkspace),
      );
      expect(tablet1056.navigationRailWidth, equals(214.0));
      expect(tablet1056.rightWorkbenchWidth, equals(326.0));
      expect(
        tablet1056.primaryPaneRect!.width,
        greaterThanOrEqualTo(484.0),
      );

      final PostureMetrics bookDual = PostureMetrics.resolve(
        viewportSize: const Size(1800.0, 1600.0),
        displayFeatures: const <DisplayFeature>[
          DisplayFeature(
            bounds: Rect.fromLTWH(896.0, 0.0, 8.0, 1600.0),
            type: DisplayFeatureType.hinge,
            state: DisplayFeatureState.postureFlat,
          ),
        ],
      );
      expect(
        bookDual.layoutProfile,
        equals(LayoutProfile.foldableDualScreen),
      );
      expect(
        bookDual.hingeExclusionRect!.width,
        greaterThanOrEqualTo(kFoldableHingeExclusionExtent),
      );
      expect(bookDual.secondaryModalWidth, equals(360.0));
      expect(
        bookDual.isOverlayFreeFromHingeCrossing(
          const Rect.fromLTWH(1000.0, 100.0, 360.0, 400.0),
        ),
        isTrue,
      );
      expect(
        bookDual.isOverlayFreeFromHingeCrossing(
          const Rect.fromLTWH(720.0, 100.0, 360.0, 400.0),
        ),
        isFalse,
      );

      final PostureMetrics halfOpened = PostureMetrics.resolve(
        viewportSize: const Size(840.0, 1800.0),
        displayFeatures: const <DisplayFeature>[
          DisplayFeature(
            bounds: Rect.fromLTWH(0.0, 898.0, 840.0, 4.0),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ],
      );
      expect(
        halfOpened.layoutProfile,
        equals(LayoutProfile.foldableTabletopHalfOpened),
      );
      expect(
        halfOpened.hingeExclusionRect!.height,
        greaterThanOrEqualTo(kFoldableHingeExclusionExtent),
      );
      expect(halfOpened.secondaryModalWidth, equals(460.0));
    });

    testWidgets('L1 FortuneApp 宿主在 Light/Dark 与 3.0x 字阶下冷启动零异常引导', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const FortuneApp(
          themeMode: ThemeMode.dark,
          financeColorMode: FinanceColorMode.modeC,
          scaleOverride: HigTypographyScale.ax3x,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(FortuneApp), findsOneWidget);
    });
  });
}

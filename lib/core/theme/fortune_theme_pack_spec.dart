import 'dart:convert';
import 'dart:math' as math;

import 'package:fortuneboot/core/storage/legacy_storage_keys.dart';
import 'package:meta/meta.dart';

/// 单一明暗极性（`light` 或 `dark`）下的完整主题色彩令牌包契约（`L4B` 纯 Dart，零 `dart:ui` / `package:flutter` 依赖）。
///
/// 【分步插件化架构说明 / 防误报】
/// - 一期落地「好记多彩」「翡翠经典」「深海经典」三套官方内置主题，底层已 100% 统一运行在本声明式色彩令牌契约之上；
/// - 二期开放用户自定义 `.fbtheme.json` 导入/分享 UI 时，可直接调用 [FortuneThemePackSpec.parseAndValidateJson] 完成反序列化与
///   WCAG 2.1 AA（`>= 4.50:1`）防白屏瞎眼校验，无需重构 `L3` 状态模型或 `L4A` `FortuneSemanticTheme`。
@immutable
class FortuneThemePolarityTokens {
  const FortuneThemePolarityTokens({
    required this.groupedCanvasHex,
    required this.studioBackdropHex,
    required this.cardPrimaryHex,
    required this.sheetNeutralHex,
    required this.insetSurfaceHex,
    required this.subtleRowSurfaceHex,
    required this.elevatedBarSurfaceHex,
    required this.keypadKeySurfaceHex,
    required this.glassWorstCaseHex,
    required this.selectedRowHex,
    required this.disabledContainerHex,
    required this.disabledForegroundHex,
    required this.primaryInkHex,
    required this.headlineInkHex,
    required this.secondaryInkHex,
    required this.mutedInkHex,
    required this.placeholderInkHex,
    required this.cardDividerHex,
    required this.inputBorderHex,
    required this.brandForegroundHex,
    required this.brandTintHex,
    required this.brandSolidFillHex,
    required this.brandPressedFillHex,
    required this.brandOnSolidHex,
    required this.heroGradientStopHexes,
  });

  final String groupedCanvasHex;
  final String studioBackdropHex;
  final String cardPrimaryHex;
  final String sheetNeutralHex;
  final String insetSurfaceHex;
  final String subtleRowSurfaceHex;
  final String elevatedBarSurfaceHex;
  final String keypadKeySurfaceHex;
  final String glassWorstCaseHex;
  final String selectedRowHex;
  final String disabledContainerHex;
  final String disabledForegroundHex;
  final String primaryInkHex;
  final String headlineInkHex;
  final String secondaryInkHex;
  final String mutedInkHex;
  final String placeholderInkHex;
  final String cardDividerHex;
  final String inputBorderHex;
  final String brandForegroundHex;
  final String brandTintHex;
  final String brandSolidFillHex;
  final String brandPressedFillHex;
  final String brandOnSolidHex;
  final List<String> heroGradientStopHexes;

  Map<String, Object?> toJsonMap() => <String, Object?>{
        'groupedCanvas': groupedCanvasHex,
        'studioBackdrop': studioBackdropHex,
        'cardPrimary': cardPrimaryHex,
        'sheetNeutral': sheetNeutralHex,
        'insetSurface': insetSurfaceHex,
        'subtleRowSurface': subtleRowSurfaceHex,
        'elevatedBarSurface': elevatedBarSurfaceHex,
        'keypadKeySurface': keypadKeySurfaceHex,
        'glassWorstCase': glassWorstCaseHex,
        'selectedRow': selectedRowHex,
        'disabledContainer': disabledContainerHex,
        'disabledForeground': disabledForegroundHex,
        'primaryInk': primaryInkHex,
        'headlineInk': headlineInkHex,
        'secondaryInk': secondaryInkHex,
        'mutedInk': mutedInkHex,
        'placeholderInk': placeholderInkHex,
        'cardDivider': cardDividerHex,
        'inputBorder': inputBorderHex,
        'brandForeground': brandForegroundHex,
        'brandTint': brandTintHex,
        'brandSolidFill': brandSolidFillHex,
        'brandPressedFill': brandPressedFillHex,
        'brandOnSolid': brandOnSolidHex,
        'heroGradientStops': heroGradientStopHexes,
      };

  static FortuneThemePolarityTokens? tryFromJsonMap(
    Map<Object?, Object?> raw,
    List<String> errorsOut, {
    required String polarityLabel,
  }) {
    String? readHex(String key) {
      final String val = (raw[key]?.toString() ?? '').trim().toUpperCase();
      if (!FortuneThemePackSpec.isValidHex6(val)) {
        errorsOut.add('$polarityLabel.$key 非法 6 位大写色号: "$val"');
        return null;
      }
      return val;
    }

    final String? groupedCanvas = readHex('groupedCanvas');
    final String? studioBackdrop = readHex('studioBackdrop');
    final String? cardPrimary = readHex('cardPrimary');
    final String? sheetNeutral = readHex('sheetNeutral');
    final String? insetSurface = readHex('insetSurface');
    final String? subtleRowSurface = readHex('subtleRowSurface');
    final String? elevatedBarSurface = readHex('elevatedBarSurface');
    final String? keypadKeySurface = readHex('keypadKeySurface');
    final String? glassWorstCase = readHex('glassWorstCase');
    final String? selectedRow = readHex('selectedRow');
    final String? disabledContainer = readHex('disabledContainer');
    final String? disabledForeground = readHex('disabledForeground');
    final String? primaryInk = readHex('primaryInk');
    final String? headlineInk = readHex('headlineInk');
    final String? secondaryInk = readHex('secondaryInk');
    final String? mutedInk = readHex('mutedInk');
    final String? placeholderInk = readHex('placeholderInk');
    final String? cardDivider = readHex('cardDivider');
    final String? inputBorder = readHex('inputBorder');
    final String? brandForeground = readHex('brandForeground');
    final String? brandTint = readHex('brandTint');
    final String? brandSolidFill = readHex('brandSolidFill');
    final String? brandPressedFill = readHex('brandPressedFill');
    final String? brandOnSolid = readHex('brandOnSolid');

    final Object? rawStops = raw['heroGradientStops'];
    final List<String> stops = <String>[];
    if (rawStops is! Iterable || rawStops.length != 3) {
      errorsOut.add('$polarityLabel.heroGradientStops 必须精确包含 3 个渐变色标');
    } else {
      int idx = 0;
      for (final Object? item in rawStops) {
        final String s = (item?.toString() ?? '').trim().toUpperCase();
        if (!FortuneThemePackSpec.isValidHex6(s)) {
          errorsOut.add(
            '$polarityLabel.heroGradientStops[$idx] 非法 6 位色号: "$s"',
          );
        } else {
          stops.add(s);
        }
        idx++;
      }
    }

    if (errorsOut.isNotEmpty) {
      return null;
    }

    return FortuneThemePolarityTokens(
      groupedCanvasHex: groupedCanvas!,
      studioBackdropHex: studioBackdrop!,
      cardPrimaryHex: cardPrimary!,
      sheetNeutralHex: sheetNeutral!,
      insetSurfaceHex: insetSurface!,
      subtleRowSurfaceHex: subtleRowSurface!,
      elevatedBarSurfaceHex: elevatedBarSurface!,
      keypadKeySurfaceHex: keypadKeySurface!,
      glassWorstCaseHex: glassWorstCase!,
      selectedRowHex: selectedRow!,
      disabledContainerHex: disabledContainer!,
      disabledForegroundHex: disabledForeground!,
      primaryInkHex: primaryInk!,
      headlineInkHex: headlineInk!,
      secondaryInkHex: secondaryInk!,
      mutedInkHex: mutedInk!,
      placeholderInkHex: placeholderInk!,
      cardDividerHex: cardDivider!,
      inputBorderHex: inputBorder!,
      brandForegroundHex: brandForeground!,
      brandTintHex: brandTint!,
      brandSolidFillHex: brandSolidFill!,
      brandPressedFillHex: brandPressedFill!,
      brandOnSolidHex: brandOnSolid!,
      heroGradientStopHexes: List<String>.unmodifiable(stops),
    );
  }
}

/// 声明式主题包解析与无障碍对比度门禁核验结果。
@immutable
class FortuneThemePackValidationResult {
  const FortuneThemePackValidationResult._({
    this.pack,
    this.errors = const <String>[],
  });

  factory FortuneThemePackValidationResult.success(FortuneThemePackSpec pack) =>
      FortuneThemePackValidationResult._(pack: pack);

  factory FortuneThemePackValidationResult.failure(List<String> errors) =>
      FortuneThemePackValidationResult._(
        errors: List<String>.unmodifiable(errors),
      );

  final FortuneThemePackSpec? pack;
  final List<String> errors;

  bool get isValid => pack != null && errors.isEmpty;
}

/// 好记声明式主题插件规范（`schema: "fortuneboot.theme.v1"`，含三套官方内置主题与二期 `.fbtheme.json` 导入核验引擎）。
@immutable
class FortuneThemePackSpec {
  const FortuneThemePackSpec({
    required this.id,
    required this.nameZh,
    required this.nameEn,
    required this.light,
    required this.dark,
    this.schema = supportedSchema,
    this.author = 'FortuneBoot Official',
    this.isOfficialBuiltIn = false,
  });

  static const String supportedSchema = 'fortuneboot.theme.v1';

  /// 外部自定义主题插件导入最低无障碍可读对比度红线（WCAG 2.1 AA `4.50 : 1`，防止导入“白底白字”瞎眼包锁死设置页）。
  static const double pluginContrastFloor = 4.50;

  /// 官方内置三套主题严格遵循的系统级高可读对比度底线（`4.94 : 1`）。
  static const double officialSystemContrastFloor = 4.94;

  static final RegExp _hex6Pattern = RegExp(r'^#[0-9A-F]{6}$');

  final String schema;
  final String id;
  final String nameZh;
  final String nameEn;
  final String author;
  final bool isOfficialBuiltIn;
  final FortuneThemePolarityTokens light;
  final FortuneThemePolarityTokens dark;

  /// 官方默认主题 1：「好记多彩」（源于新版官网 3D 账本 LOGO 珊瑚红书脊与暖白账纸质感）。
  static const FortuneThemePackSpec officialVibrantCoral = FortuneThemePackSpec(
    id: 'vibrant_coral',
    nameZh: '好记多彩',
    nameEn: 'Vibrant Coral',
    isOfficialBuiltIn: true,
    light: FortuneThemePolarityTokens(
      groupedCanvasHex: '#F7F3EF',
      studioBackdropHex: '#EFE9E3',
      cardPrimaryHex: '#FFFFFF',
      sheetNeutralHex: '#FCF9F6',
      insetSurfaceHex: '#F5F0EB',
      subtleRowSurfaceHex: '#FAF7F4',
      elevatedBarSurfaceHex: '#FCF9F6',
      keypadKeySurfaceHex: '#FFFFFF',
      glassWorstCaseHex: '#ECE7E2',
      selectedRowHex: '#FFF1EE',
      disabledContainerHex: '#E6DFD7',
      disabledForegroundHex: '#475569',
      primaryInkHex: '#1C1C1E',
      headlineInkHex: '#0F172A',
      secondaryInkHex: '#334155',
      mutedInkHex: '#475569',
      placeholderInkHex: '#526071',
      cardDividerHex: '#E6DFD7',
      inputBorderHex: '#D5CCC2',
      brandForegroundHex: '#B82C1F',
      brandTintHex: '#FFF1EE',
      brandSolidFillHex: '#B82C1F',
      brandPressedFillHex: '#8F1F15',
      brandOnSolidHex: '#FFFFFF',
      heroGradientStopHexes: <String>['#B82C1F', '#8F1F15', '#5C120B'],
    ),
    dark: FortuneThemePolarityTokens(
      groupedCanvasHex: '#000000',
      studioBackdropHex: '#000000',
      cardPrimaryHex: '#1C1C1E',
      sheetNeutralHex: '#121214',
      insetSurfaceHex: '#2C2C2E',
      subtleRowSurfaceHex: '#2C2C2E',
      elevatedBarSurfaceHex: '#141416',
      keypadKeySurfaceHex: '#2C2C30',
      glassWorstCaseHex: '#2C2C30',
      selectedRowHex: '#2B1412',
      disabledContainerHex: '#27272A',
      disabledForegroundHex: '#A1A1AA',
      primaryInkHex: '#F5F5F7',
      headlineInkHex: '#F8FAFC',
      secondaryInkHex: '#CBD5E1',
      mutedInkHex: '#A1A1AA',
      placeholderInkHex: '#A1A7B3',
      cardDividerHex: '#1E232B',
      inputBorderHex: '#1E232B',
      brandForegroundHex: '#FF8577',
      brandTintHex: '#2B1412',
      brandSolidFillHex: '#B82C1F',
      brandPressedFillHex: '#9E2318',
      brandOnSolidHex: '#FFFFFF',
      heroGradientStopHexes: <String>['#9E2318', '#6E160E', '#3B0B07'],
    ),
  );

  /// 官方主题 2：「翡翠经典」（对齐新版官网翡翠青绿主色与清润青瓷纸面体系）。
  static const FortuneThemePackSpec officialEmeraldClassic =
      FortuneThemePackSpec(
    id: 'emerald_classic',
    nameZh: '翡翠经典',
    nameEn: 'Emerald Classic',
    isOfficialBuiltIn: true,
    light: FortuneThemePolarityTokens(
      groupedCanvasHex: '#EFF6F3',
      studioBackdropHex: '#E4EFEA',
      cardPrimaryHex: '#FFFFFF',
      sheetNeutralHex: '#F7FCFA',
      insetSurfaceHex: '#EAF3EE',
      subtleRowSurfaceHex: '#F3FAF6',
      elevatedBarSurfaceHex: '#F7FCFA',
      keypadKeySurfaceHex: '#FFFFFF',
      glassWorstCaseHex: '#E6EFEA',
      selectedRowHex: '#ECFDF5',
      disabledContainerHex: '#DCEAE3',
      disabledForegroundHex: '#475569',
      primaryInkHex: '#1C1C1E',
      headlineInkHex: '#0F172A',
      secondaryInkHex: '#334155',
      mutedInkHex: '#475569',
      placeholderInkHex: '#526071',
      cardDividerHex: '#DCEAE3',
      inputBorderHex: '#C4D7CE',
      brandForegroundHex: '#046C4E',
      brandTintHex: '#ECFDF5',
      brandSolidFillHex: '#046C4E',
      brandPressedFillHex: '#065F46',
      brandOnSolidHex: '#FFFFFF',
      heroGradientStopHexes: <String>['#046C4E', '#064E3B', '#022C22'],
    ),
    dark: FortuneThemePolarityTokens(
      groupedCanvasHex: '#000000',
      studioBackdropHex: '#000000',
      cardPrimaryHex: '#1C1C1E',
      sheetNeutralHex: '#121214',
      insetSurfaceHex: '#2C2C2E',
      subtleRowSurfaceHex: '#2C2C2E',
      elevatedBarSurfaceHex: '#141416',
      keypadKeySurfaceHex: '#2C2C30',
      glassWorstCaseHex: '#2C2C30',
      selectedRowHex: '#07261E',
      disabledContainerHex: '#27272A',
      disabledForegroundHex: '#A1A1AA',
      primaryInkHex: '#F5F5F7',
      headlineInkHex: '#F8FAFC',
      secondaryInkHex: '#CBD5E1',
      mutedInkHex: '#A1A1AA',
      placeholderInkHex: '#A1A7B3',
      cardDividerHex: '#1E232B',
      inputBorderHex: '#1E232B',
      brandForegroundHex: '#34D399',
      brandTintHex: '#07261E',
      brandSolidFillHex: '#046C4E',
      brandPressedFillHex: '#065F46',
      brandOnSolidHex: '#FFFFFF',
      heroGradientStopHexes: <String>['#065F46', '#064E3B', '#022C22'],
    ),
  );

  /// 官方主题 3：「深海经典」（100% 完整保留 v2.0.2 深海蓝渐变与 `#F2F2F7` Apple HIG 冷灰质感）。
  static const FortuneThemePackSpec officialClassicNavy = FortuneThemePackSpec(
    id: 'classic_navy',
    nameZh: '深海经典',
    nameEn: 'Classic Navy',
    isOfficialBuiltIn: true,
    light: FortuneThemePolarityTokens(
      groupedCanvasHex: '#F2F2F7',
      studioBackdropHex: '#ECEFF4',
      cardPrimaryHex: '#FFFFFF',
      sheetNeutralHex: '#F9F9FB',
      insetSurfaceHex: '#F1F5F9',
      subtleRowSurfaceHex: '#F8FAFC',
      elevatedBarSurfaceHex: '#F9F9FB',
      keypadKeySurfaceHex: '#FFFFFF',
      glassWorstCaseHex: '#EAEAEC',
      selectedRowHex: '#F0F7FF',
      disabledContainerHex: '#E2E8F0',
      disabledForegroundHex: '#475569',
      primaryInkHex: '#1C1C1E',
      headlineInkHex: '#0F172A',
      secondaryInkHex: '#334155',
      mutedInkHex: '#475569',
      placeholderInkHex: '#526071',
      cardDividerHex: '#E2E8F0',
      inputBorderHex: '#CBD5E1',
      brandForegroundHex: '#0059D6',
      brandTintHex: '#F0F7FF',
      brandSolidFillHex: '#0059D6',
      brandPressedFillHex: '#1B3B7B',
      brandOnSolidHex: '#FFFFFF',
      heroGradientStopHexes: <String>['#1B3B7B', '#0D1E42', '#09132B'],
    ),
    dark: FortuneThemePolarityTokens(
      groupedCanvasHex: '#000000',
      studioBackdropHex: '#000000',
      cardPrimaryHex: '#1C1C1E',
      sheetNeutralHex: '#121214',
      insetSurfaceHex: '#2C2C2E',
      subtleRowSurfaceHex: '#2C2C2E',
      elevatedBarSurfaceHex: '#141416',
      keypadKeySurfaceHex: '#2C2C30',
      glassWorstCaseHex: '#2C2C30',
      selectedRowHex: '#132038',
      disabledContainerHex: '#27272A',
      disabledForegroundHex: '#A1A1AA',
      primaryInkHex: '#F5F5F7',
      headlineInkHex: '#F8FAFC',
      secondaryInkHex: '#CBD5E1',
      mutedInkHex: '#A1A1AA',
      placeholderInkHex: '#A1A7B3',
      cardDividerHex: '#1E232B',
      inputBorderHex: '#1E232B',
      brandForegroundHex: '#60A5FA',
      brandTintHex: '#132038',
      brandSolidFillHex: '#0A60DB',
      brandPressedFillHex: '#0059D6',
      brandOnSolidHex: '#FFFFFF',
      heroGradientStopHexes: <String>['#1F3F85', '#11224A', '#0A1329'],
    ),
  );

  static const List<FortuneThemePackSpec> officialBuiltInPacks =
      <FortuneThemePackSpec>[
    officialVibrantCoral,
    officialEmeraldClassic,
    officialClassicNavy,
  ];

  static FortuneThemePackSpec forOfficialBrand(ConvergedBrandThemeId brandId) {
    return switch (brandId) {
      ConvergedBrandThemeId.vibrantCoral => officialVibrantCoral,
      ConvergedBrandThemeId.emeraldClassic => officialEmeraldClassic,
      ConvergedBrandThemeId.classicNavy => officialClassicNavy,
    };
  }

  static bool isValidHex6(String value) => _hex6Pattern.hasMatch(value);

  /// 纯 Dart W3C WCAG 2.1 sRGB 对比度计算（零 `dart:ui` 依赖，精确对齐 `0.04045` 伽马阈值）。
  static double computeHexContrastRatio(String fgHex6, String bgHex6) {
    final double l1 = _relativeLuminance(fgHex6);
    final double l2 = _relativeLuminance(bgHex6);
    final double hi = math.max(l1, l2);
    final double lo = math.min(l1, l2);
    return (hi + 0.05) / (lo + 0.05);
  }

  static double _relativeLuminance(String hex6) {
    final String clean = hex6.trim().toUpperCase();
    final int r = int.parse(clean.substring(1, 3), radix: 16);
    final int g = int.parse(clean.substring(3, 5), radix: 16);
    final int b = int.parse(clean.substring(5, 7), radix: 16);
    return 0.2126 * _srgbToLinear(r) +
        0.7152 * _srgbToLinear(g) +
        0.0722 * _srgbToLinear(b);
  }

  static double _srgbToLinear(int channel8Bit) {
    final double c = channel8Bit.clamp(0, 255) / 255.0;
    if (c <= 0.04045) {
      return c / 12.92;
    }
    return math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  /// 校验明暗两极核心文字与交互面对比度，返回低于 [minContrast] 的全部违规项。
  List<String> auditContrastViolations({
    double minContrast = pluginContrastFloor,
  }) {
    final List<String> violations = <String>[];
    void auditPolarity(String label, FortuneThemePolarityTokens p) {
      final List<(String, String, String)> pairs = <(String, String, String)>[
        ('primaryInk on groupedCanvas', p.primaryInkHex, p.groupedCanvasHex),
        ('primaryInk on cardPrimary', p.primaryInkHex, p.cardPrimaryHex),
        ('primaryInk on sheetNeutral', p.primaryInkHex, p.sheetNeutralHex),
        ('primaryInk on insetSurface', p.primaryInkHex, p.insetSurfaceHex),
        ('secondaryInk on cardPrimary', p.secondaryInkHex, p.cardPrimaryHex),
        ('mutedInk on groupedCanvas', p.mutedInkHex, p.groupedCanvasHex),
        ('mutedInk on cardPrimary', p.mutedInkHex, p.cardPrimaryHex),
        ('mutedInk on insetSurface', p.mutedInkHex, p.insetSurfaceHex),
        ('mutedInk on glassWorstCase', p.mutedInkHex, p.glassWorstCaseHex),
        (
          'placeholderInk on cardPrimary',
          p.placeholderInkHex,
          p.cardPrimaryHex,
        ),
        (
          'disabledForeground on disabledContainer',
          p.disabledForegroundHex,
          p.disabledContainerHex,
        ),
        (
          'brandForeground on cardPrimary',
          p.brandForegroundHex,
          p.cardPrimaryHex,
        ),
        ('brandForeground on brandTint', p.brandForegroundHex, p.brandTintHex),
        (
          'brandOnSolid on brandSolidFill',
          p.brandOnSolidHex,
          p.brandSolidFillHex,
        ),
        (
          'brandOnSolid on brandPressedFill',
          p.brandOnSolidHex,
          p.brandPressedFillHex,
        ),
        for (int i = 0; i < p.heroGradientStopHexes.length; i++)
          (
            'white on heroGradientStops[$i]',
            '#FFFFFF',
            p.heroGradientStopHexes[i],
          ),
      ];
      for (final (String desc, String fg, String bg) in pairs) {
        final double ratio = computeHexContrastRatio(fg, bg);
        if (ratio < minContrast) {
          violations.add(
            '[$label] $desc ($fg on $bg) 对比度 ${ratio.toStringAsFixed(2)}:1 低于安全底线 ${minContrast.toStringAsFixed(2)}:1',
          );
        }
      }
    }

    auditPolarity('light', light);
    auditPolarity('dark', dark);
    return violations;
  }

  Map<String, Object?> toJsonMap() => <String, Object?>{
        'schema': schema,
        'id': id,
        'nameZh': nameZh,
        'nameEn': nameEn,
        'author': author,
        'light': light.toJsonMap(),
        'dark': dark.toJsonMap(),
      };

  String toJsonString({bool pretty = true}) => pretty
      ? const JsonEncoder.withIndent('  ').convert(toJsonMap())
      : jsonEncode(toJsonMap());

  /// 解析并校验外部 `.fbtheme.json` 声明式主题包（拦截非法 JSON、不支持的 schema、非法 HEX 或低对比度不可读配色）。
  static FortuneThemePackValidationResult parseAndValidateJson(
    String rawJson, {
    double minContrast = pluginContrastFloor,
  }) {
    if (rawJson.trim().isEmpty) {
      return FortuneThemePackValidationResult.failure(
        const <String>['主题包 JSON 内容为空'],
      );
    }
    late final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException catch (e) {
      return FortuneThemePackValidationResult.failure(
        <String>['JSON 语法解析失败: ${e.message}'],
      );
    }
    if (decoded is! Map) {
      return FortuneThemePackValidationResult.failure(
        const <String>['主题包根节点必须为 JSON 对象'],
      );
    }
    final List<String> errors = <String>[];
    final String schema = (decoded['schema']?.toString() ?? '').trim();
    if (schema != supportedSchema) {
      errors.add('不支持的主题包 schema "$schema"，期望 "$supportedSchema"');
    }
    final String id = (decoded['id']?.toString() ?? '').trim();
    if (id.isEmpty || !RegExp(r'^[a-z0-9_\-]{2,48}$').hasMatch(id)) {
      errors.add('主题包 id "$id" 必须为 2~48 位小写字母、数字、下划线或连字符');
    }
    final String nameZh = (decoded['nameZh']?.toString() ?? '').trim();
    final String nameEn = (decoded['nameEn']?.toString() ?? '').trim();
    if (nameZh.isEmpty && nameEn.isEmpty) {
      errors.add('主题包必须提供非空 nameZh 或 nameEn 展示名称');
    }
    final String author =
        (decoded['author']?.toString() ?? 'Community').trim();

    final Object? lightRaw = decoded['light'];
    final Object? darkRaw = decoded['dark'];
    FortuneThemePolarityTokens? lightTokens;
    FortuneThemePolarityTokens? darkTokens;
    if (lightRaw is! Map) {
      errors.add('缺少 light 浅色极性令牌对象');
    } else {
      lightTokens = FortuneThemePolarityTokens.tryFromJsonMap(
        lightRaw,
        errors,
        polarityLabel: 'light',
      );
    }
    if (darkRaw is! Map) {
      errors.add('缺少 dark 暗色极性令牌对象');
    } else {
      darkTokens = FortuneThemePolarityTokens.tryFromJsonMap(
        darkRaw,
        errors,
        polarityLabel: 'dark',
      );
    }
    if (errors.isNotEmpty || lightTokens == null || darkTokens == null) {
      return FortuneThemePackValidationResult.failure(errors);
    }

    final FortuneThemePackSpec candidate = FortuneThemePackSpec(
      schema: schema,
      id: id,
      nameZh: nameZh.isEmpty ? nameEn : nameZh,
      nameEn: nameEn.isEmpty ? nameZh : nameEn,
      author: author.isEmpty ? 'Community' : author,
      light: lightTokens,
      dark: darkTokens,
    );
    final List<String> contrastErrors = candidate.auditContrastViolations(
      minContrast: minContrast,
    );
    if (contrastErrors.isNotEmpty) {
      return FortuneThemePackValidationResult.failure(contrastErrors);
    }
    return FortuneThemePackValidationResult.success(candidate);
  }
}

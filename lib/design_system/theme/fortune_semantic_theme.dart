import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:fortuneboot/design_system/theme/brand_theme_mode.dart';
import 'package:fortuneboot/design_system/theme/finance_color_mode.dart';
import 'package:fortuneboot/design_system/tokens/registered_hex_whitelist.dart';

/// 单张独立语义色卡（前景文本色、不透明语义浅底、实心胶囊填充底、按压深色填充与实心前景色）。
@immutable
class SemanticColorCard extends Equatable {
  const SemanticColorCard({
    required this.cardIndex,
    required this.roleName,
    required this.foreground,
    required this.tintSurface,
    required this.solidFill,
    this.pressedSolidFill,
    this.onSolidForeground = HigColorTokens.cardPrimaryLight,
  });

  final int cardIndex;
  final String roleName;
  final Color foreground;
  final Color tintSurface;
  final Color solidFill;
  final Color? pressedSolidFill;
  final Color onSolidForeground;

  Color get effectivePressedSolidFill => pressedSolidFill ?? solidFill;

  SemanticColorCard lerpTo(SemanticColorCard other, double t) {
    return SemanticColorCard(
      cardIndex: other.cardIndex,
      roleName: other.roleName,
      foreground:
          Color.lerp(foreground, other.foreground, t) ?? other.foreground,
      tintSurface:
          Color.lerp(tintSurface, other.tintSurface, t) ?? other.tintSurface,
      solidFill: Color.lerp(solidFill, other.solidFill, t) ?? other.solidFill,
      pressedSolidFill: Color.lerp(
            effectivePressedSolidFill,
            other.effectivePressedSolidFill,
            t,
          ) ??
          other.effectivePressedSolidFill,
      onSolidForeground:
          Color.lerp(onSolidForeground, other.onSolidForeground, t) ??
              other.onSolidForeground,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        cardIndex,
        roleName,
        foreground,
        tintSurface,
        solidFill,
        effectivePressedSolidFill,
        onSolidForeground,
      ];
}

/// 四级注册表面与中性墨色矩阵（100% 取自 128 色编译期注册白名单，覆盖五套官方内置主题明暗双极）。
@immutable
class FortuneSurfacePalette extends Equatable {
  const FortuneSurfacePalette({
    required this.groupedCanvas,
    required this.studioBackdrop,
    required this.cardPrimary,
    required this.sheetNeutral,
    required this.insetSurface,
    required this.subtleRowSurface,
    required this.elevatedBarSurface,
    required this.keypadKeySurface,
    required this.glassWorstCaseSurface,
    required this.selectedRowSurface,
    required this.disabledContainer,
    required this.disabledForeground,
    required this.primaryInk,
    required this.headlineInk,
    required this.secondaryInk,
    required this.mutedInk,
    required this.placeholderInk,
    required this.cardDivider,
    required this.inputBorder,
    required this.heroNavyGradientStops,
  });

  /// 官方默认主题 1：「好记多彩」浅色暖白账纸表面矩阵。
  static const FortuneSurfacePalette vibrantCoralLight = FortuneSurfacePalette(
    groupedCanvas: HigColorTokens.coralCanvasLight,
    studioBackdrop: HigColorTokens.coralStudioBackdropLight,
    cardPrimary: HigColorTokens.cardPrimaryLight,
    sheetNeutral: HigColorTokens.coralSheetNeutralLight,
    insetSurface: HigColorTokens.coralInsetLight,
    subtleRowSurface: HigColorTokens.coralSubtleRowLight,
    elevatedBarSurface: HigColorTokens.coralSheetNeutralLight,
    keypadKeySurface: HigColorTokens.cardPrimaryLight,
    glassWorstCaseSurface: HigColorTokens.coralGlassWorstCaseLight,
    selectedRowSurface: HigColorTokens.coralBrandTintLight,
    disabledContainer: HigColorTokens.coralDividerLight,
    disabledForeground: HigColorTokens.mutedSlateLight,
    primaryInk: HigColorTokens.cardPrimaryDark,
    headlineInk: HigColorTokens.primaryInkSlate,
    secondaryInk: HigColorTokens.secondarySlateLight,
    mutedInk: HigColorTokens.mutedSlateLight,
    placeholderInk: HigColorTokens.captionCoolGrayLight,
    cardDivider: HigColorTokens.coralDividerLight,
    inputBorder: HigColorTokens.coralInputBorderLight,
    heroNavyGradientStops: <Color>[
      HigColorTokens.brandCoralLight,
      HigColorTokens.coralStop4,
      HigColorTokens.coralStop2Dark,
    ],
  );

  /// 官方默认主题 1：「好记多彩」OLED 纯黑暗色表面矩阵。
  static const FortuneSurfacePalette vibrantCoralDark = FortuneSurfacePalette(
    groupedCanvas: HigColorTokens.oledCanvasDark,
    studioBackdrop: HigColorTokens.oledCanvasDark,
    cardPrimary: HigColorTokens.cardPrimaryDark,
    sheetNeutral: HigColorTokens.sheetNeutralDark,
    insetSurface: HigColorTokens.insetSecondaryDark,
    subtleRowSurface: HigColorTokens.insetSecondaryDark,
    elevatedBarSurface: HigColorTokens.elevatedBarDark,
    keypadKeySurface: HigColorTokens.keypadKeyDark,
    glassWorstCaseSurface: HigColorTokens.keypadKeyDark,
    selectedRowSurface: HigColorTokens.selectedCoralDark,
    disabledContainer: HigColorTokens.disabledZincDark,
    disabledForeground: HigColorTokens.mutedZincDark,
    primaryInk: HigColorTokens.primaryOffWhiteDark,
    headlineInk: HigColorTokens.subtleRowLight,
    secondaryInk: HigColorTokens.inputSlateLight,
    mutedInk: HigColorTokens.mutedZincDark,
    placeholderInk: HigColorTokens.captionCoolGrayDark,
    cardDivider: HigColorTokens.borderSubtleDark,
    inputBorder: HigColorTokens.borderSubtleDark,
    heroNavyGradientStops: <Color>[
      HigColorTokens.coralStop5Dark,
      HigColorTokens.coralStop3Dark,
      HigColorTokens.coralStop1Dark,
    ],
  );

  /// 官方主题 2：「翡翠经典」浅色青瓷薄荷纸面矩阵。
  static const FortuneSurfacePalette emeraldClassicLight =
      FortuneSurfacePalette(
    groupedCanvas: HigColorTokens.emeraldCanvasLight,
    studioBackdrop: HigColorTokens.emeraldStudioBackdropLight,
    cardPrimary: HigColorTokens.cardPrimaryLight,
    sheetNeutral: HigColorTokens.emeraldSheetNeutralLight,
    insetSurface: HigColorTokens.emeraldInsetLight,
    subtleRowSurface: HigColorTokens.emeraldSubtleRowLight,
    elevatedBarSurface: HigColorTokens.emeraldSheetNeutralLight,
    keypadKeySurface: HigColorTokens.cardPrimaryLight,
    glassWorstCaseSurface: HigColorTokens.emeraldGlassWorstCaseLight,
    selectedRowSurface: HigColorTokens.emeraldBrandTintLight,
    disabledContainer: HigColorTokens.emeraldDividerLight,
    disabledForeground: HigColorTokens.mutedSlateLight,
    primaryInk: HigColorTokens.cardPrimaryDark,
    headlineInk: HigColorTokens.primaryInkSlate,
    secondaryInk: HigColorTokens.secondarySlateLight,
    mutedInk: HigColorTokens.mutedSlateLight,
    placeholderInk: HigColorTokens.captionCoolGrayLight,
    cardDivider: HigColorTokens.emeraldDividerLight,
    inputBorder: HigColorTokens.emeraldInputBorderLight,
    heroNavyGradientStops: <Color>[
      HigColorTokens.brandEmeraldLight,
      HigColorTokens.emeraldStop2,
      HigColorTokens.emeraldStop1Dark,
    ],
  );

  /// 官方主题 2：「翡翠经典」OLED 纯黑暗色表面矩阵。
  static const FortuneSurfacePalette emeraldClassicDark = FortuneSurfacePalette(
    groupedCanvas: HigColorTokens.oledCanvasDark,
    studioBackdrop: HigColorTokens.oledCanvasDark,
    cardPrimary: HigColorTokens.cardPrimaryDark,
    sheetNeutral: HigColorTokens.sheetNeutralDark,
    insetSurface: HigColorTokens.insetSecondaryDark,
    subtleRowSurface: HigColorTokens.insetSecondaryDark,
    elevatedBarSurface: HigColorTokens.elevatedBarDark,
    keypadKeySurface: HigColorTokens.keypadKeyDark,
    glassWorstCaseSurface: HigColorTokens.keypadKeyDark,
    selectedRowSurface: HigColorTokens.selectedEmeraldDark,
    disabledContainer: HigColorTokens.disabledZincDark,
    disabledForeground: HigColorTokens.mutedZincDark,
    primaryInk: HigColorTokens.primaryOffWhiteDark,
    headlineInk: HigColorTokens.subtleRowLight,
    secondaryInk: HigColorTokens.inputSlateLight,
    mutedInk: HigColorTokens.mutedZincDark,
    placeholderInk: HigColorTokens.captionCoolGrayDark,
    cardDivider: HigColorTokens.borderSubtleDark,
    inputBorder: HigColorTokens.borderSubtleDark,
    heroNavyGradientStops: <Color>[
      HigColorTokens.emeraldStop3,
      HigColorTokens.emeraldStop2,
      HigColorTokens.emeraldStop1Dark,
    ],
  );

  /// 官方主题 3：「深海经典」浅色冷灰表面矩阵（100% 保留 v2.0.2 原版色值）。
  static const FortuneSurfacePalette classicNavyLight = FortuneSurfacePalette(
    groupedCanvas: HigColorTokens.groupedCanvasLight,
    studioBackdrop: HigColorTokens.studioBackdropLight,
    cardPrimary: HigColorTokens.cardPrimaryLight,
    sheetNeutral: HigColorTokens.sheetNeutralLight,
    insetSurface: HigColorTokens.insetSlateLight,
    subtleRowSurface: HigColorTokens.subtleRowLight,
    elevatedBarSurface: HigColorTokens.sheetNeutralLight,
    keypadKeySurface: HigColorTokens.cardPrimaryLight,
    glassWorstCaseSurface: HigColorTokens.glassWorstCaseLight,
    selectedRowSurface: HigColorTokens.focusBlueTintLight,
    disabledContainer: HigColorTokens.cardDividerLight,
    disabledForeground: HigColorTokens.mutedSlateLight,
    primaryInk: HigColorTokens.cardPrimaryDark,
    headlineInk: HigColorTokens.primaryInkSlate,
    secondaryInk: HigColorTokens.secondarySlateLight,
    mutedInk: HigColorTokens.mutedSlateLight,
    placeholderInk: HigColorTokens.captionCoolGrayLight,
    cardDivider: HigColorTokens.cardDividerLight,
    inputBorder: HigColorTokens.inputSlateLight,
    heroNavyGradientStops: <Color>[
      HigColorTokens.navyStop5Light,
      HigColorTokens.navyStop3,
      HigColorTokens.navyStop1Dark,
    ],
  );

  /// 官方主题 3：「深海经典」OLED 暗色表面矩阵（100% 保留 v2.0.2 原版色值）。
  static const FortuneSurfacePalette classicNavyDark = FortuneSurfacePalette(
    groupedCanvas: HigColorTokens.oledCanvasDark,
    studioBackdrop: HigColorTokens.oledCanvasDark,
    cardPrimary: HigColorTokens.cardPrimaryDark,
    sheetNeutral: HigColorTokens.sheetNeutralDark,
    insetSurface: HigColorTokens.insetSecondaryDark,
    subtleRowSurface: HigColorTokens.insetSecondaryDark,
    elevatedBarSurface: HigColorTokens.elevatedBarDark,
    keypadKeySurface: HigColorTokens.keypadKeyDark,
    glassWorstCaseSurface: HigColorTokens.keypadKeyDark,
    selectedRowSurface: HigColorTokens.selectedNavyDark,
    disabledContainer: HigColorTokens.disabledZincDark,
    disabledForeground: HigColorTokens.mutedZincDark,
    primaryInk: HigColorTokens.primaryOffWhiteDark,
    headlineInk: HigColorTokens.subtleRowLight,
    secondaryInk: HigColorTokens.inputSlateLight,
    mutedInk: HigColorTokens.mutedZincDark,
    placeholderInk: HigColorTokens.captionCoolGrayDark,
    cardDivider: HigColorTokens.borderSubtleDark,
    inputBorder: HigColorTokens.borderSubtleDark,
    heroNavyGradientStops: <Color>[
      HigColorTokens.navyStop6Light,
      HigColorTokens.navyStop4,
      HigColorTokens.navyStop2Dark,
    ],
  );

  /// 官方主题 4：「宣纸墨韵」浅色古法宣纸与松烟墨表面矩阵（对齐 Web 存单海报 `VERMILION · 朱印良楮` 并强化小字可读对比度 >= 5.15:1）。
  static const FortuneSurfacePalette xuanPaperInkLight = FortuneSurfacePalette(
    groupedCanvas: HigColorTokens.xuanCanvasLight,
    studioBackdrop: HigColorTokens.xuanStudioBackdropLight,
    cardPrimary: HigColorTokens.xuanCardPrimaryLight,
    sheetNeutral: HigColorTokens.xuanSheetNeutralLight,
    insetSurface: HigColorTokens.xuanInsetLight,
    subtleRowSurface: HigColorTokens.xuanSheetNeutralLight,
    elevatedBarSurface: HigColorTokens.xuanSheetNeutralLight,
    keypadKeySurface: HigColorTokens.xuanCardPrimaryLight,
    glassWorstCaseSurface: HigColorTokens.xuanGlassWorstCaseLight,
    selectedRowSurface: HigColorTokens.xuanBrandTintLight,
    disabledContainer: HigColorTokens.xuanDividerLight,
    disabledForeground: HigColorTokens.xuanMutedInkLight,
    primaryInk: HigColorTokens.xuanPrimaryInkLight,
    headlineInk: HigColorTokens.xuanPrimaryInkLight,
    secondaryInk: HigColorTokens.xuanSecondaryInkLight,
    mutedInk: HigColorTokens.xuanMutedInkLight,
    placeholderInk: HigColorTokens.xuanPlaceholderInkLight,
    cardDivider: HigColorTokens.xuanDividerLight,
    inputBorder: HigColorTokens.xuanInputBorderLight,
    heroNavyGradientStops: <Color>[
      HigColorTokens.brandXuanCinnabarLight,
      HigColorTokens.xuanStop3,
      HigColorTokens.xuanStop1Dark,
    ],
  );

  /// 官方主题 4：「宣纸墨韵」夜读乌金朱漆暗色表面矩阵。
  static const FortuneSurfacePalette xuanPaperInkDark = FortuneSurfacePalette(
    groupedCanvas: HigColorTokens.oledCanvasDark,
    studioBackdrop: HigColorTokens.oledCanvasDark,
    cardPrimary: HigColorTokens.cardPrimaryDark,
    sheetNeutral: HigColorTokens.sheetNeutralDark,
    insetSurface: HigColorTokens.insetSecondaryDark,
    subtleRowSurface: HigColorTokens.insetSecondaryDark,
    elevatedBarSurface: HigColorTokens.elevatedBarDark,
    keypadKeySurface: HigColorTokens.keypadKeyDark,
    glassWorstCaseSurface: HigColorTokens.keypadKeyDark,
    selectedRowSurface: HigColorTokens.selectedXuanDark,
    disabledContainer: HigColorTokens.disabledZincDark,
    disabledForeground: HigColorTokens.mutedZincDark,
    primaryInk: HigColorTokens.primaryOffWhiteDark,
    headlineInk: HigColorTokens.subtleRowLight,
    secondaryInk: HigColorTokens.inputSlateLight,
    mutedInk: HigColorTokens.mutedZincDark,
    placeholderInk: HigColorTokens.captionCoolGrayDark,
    cardDivider: HigColorTokens.borderSubtleDark,
    inputBorder: HigColorTokens.borderSubtleDark,
    heroNavyGradientStops: <Color>[
      HigColorTokens.xuanPressedCinnabar,
      HigColorTokens.xuanStop2Dark,
      HigColorTokens.xuanPrimaryInkLight,
    ],
  );

  /// 官方主题 5：「深海黑金」日间香槟铂金配私行黑卡主视觉表面矩阵（对齐 Web 存单海报 `OBSIDIAN · 流金岁月`）。
  static const FortuneSurfacePalette obsidianGoldLight = FortuneSurfacePalette(
    groupedCanvas: HigColorTokens.obsidianCanvasLight,
    studioBackdrop: HigColorTokens.obsidianStudioBackdropLight,
    cardPrimary: HigColorTokens.cardPrimaryLight,
    sheetNeutral: HigColorTokens.obsidianSheetNeutralLight,
    insetSurface: HigColorTokens.obsidianInsetLight,
    subtleRowSurface: HigColorTokens.obsidianSubtleRowLight,
    elevatedBarSurface: HigColorTokens.obsidianSheetNeutralLight,
    keypadKeySurface: HigColorTokens.cardPrimaryLight,
    glassWorstCaseSurface: HigColorTokens.obsidianGlassWorstCaseLight,
    selectedRowSurface: HigColorTokens.obsidianGoldTintLight,
    disabledContainer: HigColorTokens.obsidianDividerLight,
    disabledForeground: HigColorTokens.mutedSlateLight,
    primaryInk: HigColorTokens.obsidianInkDark,
    headlineInk: HigColorTokens.obsidianInkDark,
    secondaryInk: HigColorTokens.secondarySlateLight,
    mutedInk: HigColorTokens.mutedSlateLight,
    placeholderInk: HigColorTokens.captionCoolGrayLight,
    cardDivider: HigColorTokens.obsidianDividerLight,
    inputBorder: HigColorTokens.obsidianInputBorderLight,
    heroNavyGradientStops: <Color>[
      HigColorTokens.obsidianStop1,
      HigColorTokens.obsidianStop2,
      HigColorTokens.obsidianInkDark,
    ],
  );

  /// 官方主题 5：「深海黑金」夜间纯正黑曜鎏金表面矩阵。
  static const FortuneSurfacePalette obsidianGoldDark = FortuneSurfacePalette(
    groupedCanvas: HigColorTokens.oledCanvasDark,
    studioBackdrop: HigColorTokens.oledCanvasDark,
    cardPrimary: HigColorTokens.cardPrimaryDark,
    sheetNeutral: HigColorTokens.sheetNeutralDark,
    insetSurface: HigColorTokens.insetSecondaryDark,
    subtleRowSurface: HigColorTokens.insetSecondaryDark,
    elevatedBarSurface: HigColorTokens.elevatedBarDark,
    keypadKeySurface: HigColorTokens.keypadKeyDark,
    glassWorstCaseSurface: HigColorTokens.keypadKeyDark,
    selectedRowSurface: HigColorTokens.selectedObsidianGoldDark,
    disabledContainer: HigColorTokens.disabledZincDark,
    disabledForeground: HigColorTokens.mutedZincDark,
    primaryInk: HigColorTokens.primaryOffWhiteDark,
    headlineInk: HigColorTokens.subtleRowLight,
    secondaryInk: HigColorTokens.inputSlateLight,
    mutedInk: HigColorTokens.mutedZincDark,
    placeholderInk: HigColorTokens.captionCoolGrayDark,
    cardDivider: HigColorTokens.borderSubtleDark,
    inputBorder: HigColorTokens.borderSubtleDark,
    heroNavyGradientStops: <Color>[
      HigColorTokens.obsidianStop1,
      HigColorTokens.obsidianStop2,
      HigColorTokens.obsidianInkDark,
    ],
  );

  /// 默认明暗静态别名指向新装默认主题「好记多彩」（与 `buildFortuneThemeData()` 默认态严格一致）。
  static const FortuneSurfacePalette light = vibrantCoralLight;
  static const FortuneSurfacePalette dark = vibrantCoralDark;

  static FortuneSurfacePalette resolveFor({
    required Brightness brightness,
    FortuneBrandTheme brandTheme = FortuneBrandTheme.vibrantCoral,
  }) {
    final bool isDark = brightness == Brightness.dark;
    return switch (brandTheme) {
      FortuneBrandTheme.vibrantCoral =>
        isDark ? vibrantCoralDark : vibrantCoralLight,
      FortuneBrandTheme.emeraldClassic =>
        isDark ? emeraldClassicDark : emeraldClassicLight,
      FortuneBrandTheme.classicNavy =>
        isDark ? classicNavyDark : classicNavyLight,
      FortuneBrandTheme.xuanPaperInk =>
        isDark ? xuanPaperInkDark : xuanPaperInkLight,
      FortuneBrandTheme.obsidianGold =>
        isDark ? obsidianGoldDark : obsidianGoldLight,
    };
  }

  final Color groupedCanvas;
  final Color studioBackdrop;
  final Color cardPrimary;
  final Color sheetNeutral;
  final Color insetSurface;
  final Color subtleRowSurface;
  final Color elevatedBarSurface;
  final Color keypadKeySurface;
  final Color glassWorstCaseSurface;
  final Color selectedRowSurface;
  final Color disabledContainer;
  final Color disabledForeground;
  final Color primaryInk;
  final Color headlineInk;
  final Color secondaryInk;
  final Color mutedInk;
  final Color placeholderInk;
  final Color cardDivider;
  final Color inputBorder;
  final List<Color> heroNavyGradientStops;

  @override
  List<Object?> get props => <Object?>[
        groupedCanvas,
        studioBackdrop,
        cardPrimary,
        sheetNeutral,
        insetSurface,
        subtleRowSurface,
        selectedRowSurface,
        disabledContainer,
        primaryInk,
        mutedInk,
        placeholderInk,
        cardDivider,
        inputBorder,
        heroNavyGradientStops,
      ];
}

/// 供 `G-M1-01` 门禁逐对校验对比度的前景-背景审计项。
@immutable
class AuditedContrastPair {
  const AuditedContrastPair({
    required this.label,
    required this.foreground,
    required this.background,
  });

  final String label;
  final Color foreground;
  final Color background;

  double get contrastRatio => const WcagColorAudit().computeContrastRatio(
        foreground: foreground,
        background: background,
      );
}

/// 好记五套内置品牌主题 × 四档财务色觉语义 × 明暗双极零交叉主题扩展（`5 Brand × Mode A~D × Light/Dark = 40 套矩阵`）。
@immutable
class FortuneSemanticTheme extends ThemeExtension<FortuneSemanticTheme> {
  const FortuneSemanticTheme({
    required this.brightness,
    required this.financeColorMode,
    required this.surfaces,
    required this.focusBlue,
    required this.positiveInflow,
    required this.negativeOutflow,
    required this.systemSuccessTeal,
    required this.transferPurple,
    required this.pendingAmber,
    required this.orderIndigo,
    required this.editingSlate,
    required this.neutralGraphite,
    required this.dangerCrimson,
    this.brandTheme = FortuneBrandTheme.vibrantCoral,
  });

  factory FortuneSemanticTheme.of(BuildContext context) {
    final FortuneSemanticTheme? ext =
        Theme.of(context).extension<FortuneSemanticTheme>();
    if (ext != null) {
      return ext;
    }
    return FortuneSemanticTheme.resolve(
      brightness: Theme.of(context).brightness,
    );
  }

  factory FortuneSemanticTheme.resolve({
    required Brightness brightness,
    FinanceColorMode financeColorMode = FinanceColorMode.modeA,
    FortuneBrandTheme brandTheme = FortuneBrandTheme.vibrantCoral,
  }) {
    final bool isDark = brightness == Brightness.dark;
    final FortuneSurfacePalette surfaces = FortuneSurfacePalette.resolveFor(
      brightness: brightness,
      brandTheme: brandTheme,
    );

    final SemanticColorCard focusBlue = _resolveOfficialBrandAccent(
      brandTheme: brandTheme,
      isDark: isDark,
    );

    // 【无障碍与品牌正交约束 / 防误报】
    // `focusBlue` 承载当前激活品牌主色（好记多彩、翡翠经典、深海经典、宣纸墨韵、深海黑金）。
    // 但 `FinanceColorMode.modeC`（琥珀收蓝支 · 红绿色觉友好）与 `modeD`（蓝收绯红支 · 蓝黄色觉友好）属于医学色觉无障碍档位，
    // 必须固定绑定独立的高对比度无障碍蓝卡 `accessibleBluePair`（#0059D6 / #60A5FA），
    // 严禁随红色系品牌变成红收红支或随金色/绿色品牌破坏色盲辨识度！
    final SemanticColorCard accessibleBluePair = isDark
        ? const SemanticColorCard(
            cardIndex: 1,
            roleName: 'accessibleFinanceBlue',
            foreground: HigColorTokens.focusBlueDark,
            tintSurface: HigColorTokens.selectedNavyDark,
            solidFill: HigColorTokens.focusBlueHover,
            pressedSolidFill: HigColorTokens.focusBlueLight,
          )
        : const SemanticColorCard(
            cardIndex: 1,
            roleName: 'accessibleFinanceBlue',
            foreground: HigColorTokens.focusBlueLight,
            tintSurface: HigColorTokens.focusBlueTintLight,
            solidFill: HigColorTokens.focusBlueLight,
            pressedSolidFill: HigColorTokens.navyStop5Light,
          );

    final SemanticColorCard vermilionPair = isDark
        ? const SemanticColorCard(
            cardIndex: 2,
            roleName: 'vermilionFinance',
            foreground: HigColorTokens.coralRedDark,
            tintSurface: HigColorTokens.crimsonTintDark,
            solidFill: HigColorTokens.vermilionRedLight,
          )
        : const SemanticColorCard(
            cardIndex: 2,
            roleName: 'vermilionFinance',
            foreground: HigColorTokens.vermilionRedLight,
            tintSurface: HigColorTokens.crimsonTintLight,
            solidFill: HigColorTokens.vermilionRedLight,
          );

    final SemanticColorCard emeraldPair = isDark
        ? const SemanticColorCard(
            cardIndex: 3,
            roleName: 'emeraldFinance',
            foreground: HigColorTokens.emeraldDark,
            tintSurface: HigColorTokens.tealTintDark,
            solidFill: HigColorTokens.emeraldLight,
          )
        : const SemanticColorCard(
            cardIndex: 3,
            roleName: 'emeraldFinance',
            foreground: HigColorTokens.emeraldLight,
            tintSurface: HigColorTokens.tealTintLight,
            solidFill: HigColorTokens.emeraldLight,
          );

    final SemanticColorCard amberCard = isDark
        ? const SemanticColorCard(
            cardIndex: 6,
            roleName: 'pendingAmber',
            foreground: HigColorTokens.pendingAmberDark,
            tintSurface: HigColorTokens.amberTintDark,
            solidFill: HigColorTokens.pendingAmberLight,
          )
        : const SemanticColorCard(
            cardIndex: 6,
            roleName: 'pendingAmber',
            foreground: HigColorTokens.pendingAmberLight,
            tintSurface: HigColorTokens.amberTintLight,
            solidFill: HigColorTokens.pendingAmberLight,
          );

    final SemanticColorCard crimsonCard = isDark
        ? const SemanticColorCard(
            cardIndex: 10,
            roleName: 'dangerCrimson',
            foreground: HigColorTokens.dangerCrimsonDark,
            tintSurface: HigColorTokens.crimsonTintDark,
            solidFill: HigColorTokens.dangerCrimsonLight,
          )
        : const SemanticColorCard(
            cardIndex: 10,
            roleName: 'dangerCrimson',
            foreground: HigColorTokens.dangerCrimsonLight,
            tintSurface: HigColorTokens.crimsonTintLight,
            solidFill: HigColorTokens.dangerCrimsonLight,
          );

    late final SemanticColorCard inflowCard;
    late final SemanticColorCard outflowCard;
    switch (financeColorMode) {
      case FinanceColorMode.modeA:
        inflowCard = SemanticColorCard(
          cardIndex: 2,
          roleName: 'positiveInflow',
          foreground: vermilionPair.foreground,
          tintSurface: vermilionPair.tintSurface,
          solidFill: vermilionPair.solidFill,
        );
        outflowCard = SemanticColorCard(
          cardIndex: 3,
          roleName: 'negativeOutflow',
          foreground: emeraldPair.foreground,
          tintSurface: emeraldPair.tintSurface,
          solidFill: emeraldPair.solidFill,
        );
      case FinanceColorMode.modeB:
        inflowCard = SemanticColorCard(
          cardIndex: 2,
          roleName: 'positiveInflow',
          foreground: emeraldPair.foreground,
          tintSurface: emeraldPair.tintSurface,
          solidFill: emeraldPair.solidFill,
        );
        outflowCard = SemanticColorCard(
          cardIndex: 3,
          roleName: 'negativeOutflow',
          foreground: vermilionPair.foreground,
          tintSurface: vermilionPair.tintSurface,
          solidFill: vermilionPair.solidFill,
        );
      case FinanceColorMode.modeC:
        inflowCard = SemanticColorCard(
          cardIndex: 2,
          roleName: 'positiveInflow',
          foreground: amberCard.foreground,
          tintSurface: amberCard.tintSurface,
          solidFill: amberCard.solidFill,
        );
        outflowCard = SemanticColorCard(
          cardIndex: 3,
          roleName: 'negativeOutflow',
          foreground: accessibleBluePair.foreground,
          tintSurface: accessibleBluePair.tintSurface,
          solidFill: accessibleBluePair.solidFill,
        );
      case FinanceColorMode.modeD:
        inflowCard = SemanticColorCard(
          cardIndex: 2,
          roleName: 'positiveInflow',
          foreground: accessibleBluePair.foreground,
          tintSurface: accessibleBluePair.tintSurface,
          solidFill: accessibleBluePair.solidFill,
        );
        outflowCard = SemanticColorCard(
          cardIndex: 3,
          roleName: 'negativeOutflow',
          foreground: crimsonCard.foreground,
          tintSurface: crimsonCard.tintSurface,
          solidFill: crimsonCard.solidFill,
        );
    }

    return FortuneSemanticTheme(
      brightness: brightness,
      financeColorMode: financeColorMode,
      brandTheme: brandTheme,
      surfaces: surfaces,
      focusBlue: focusBlue,
      positiveInflow: inflowCard,
      negativeOutflow: outflowCard,
      systemSuccessTeal: isDark
          ? const SemanticColorCard(
              cardIndex: 4,
              roleName: 'systemSuccessTeal',
              foreground: HigColorTokens.successTealDark,
              tintSurface: HigColorTokens.tealTintDark,
              solidFill: HigColorTokens.successTealLight,
            )
          : const SemanticColorCard(
              cardIndex: 4,
              roleName: 'systemSuccessTeal',
              foreground: HigColorTokens.successTealLight,
              tintSurface: HigColorTokens.tealTintLight,
              solidFill: HigColorTokens.successTealLight,
            ),
      transferPurple: isDark
          ? const SemanticColorCard(
              cardIndex: 5,
              roleName: 'transferPurple',
              foreground: HigColorTokens.transferPurpleDark,
              tintSurface: HigColorTokens.indigoTintDark,
              solidFill: HigColorTokens.transferPurpleLight,
            )
          : const SemanticColorCard(
              cardIndex: 5,
              roleName: 'transferPurple',
              foreground: HigColorTokens.transferPurpleLight,
              tintSurface: HigColorTokens.indigoTintLight,
              solidFill: HigColorTokens.transferPurpleLight,
            ),
      pendingAmber: amberCard,
      // 【工程约束 / 防误报】暗色下 orderIndigoDark (#818CF8) 严格配对 #1C1C1E (5.70:1)、#121214 (6.27:1) 与 #181832 (5.79:1)，
      // 严禁直接置于 #2C2C2E（对齐《卷 A-02》第 62 行规范红线）。
      orderIndigo: isDark
          ? const SemanticColorCard(
              cardIndex: 7,
              roleName: 'orderIndigo',
              foreground: HigColorTokens.orderIndigoDark,
              tintSurface: HigColorTokens.indigoTintDark,
              solidFill: HigColorTokens.orderIndigoLight,
            )
          : const SemanticColorCard(
              cardIndex: 7,
              roleName: 'orderIndigo',
              foreground: HigColorTokens.orderIndigoLight,
              tintSurface: HigColorTokens.indigoTintLight,
              solidFill: HigColorTokens.orderIndigoLight,
            ),
      editingSlate: isDark
          ? const SemanticColorCard(
              cardIndex: 8,
              roleName: 'editingSlate',
              foreground: HigColorTokens.subtleRowLight,
              tintSurface: HigColorTokens.insetSecondaryDark,
              solidFill: HigColorTokens.slateInkLight,
            )
          : SemanticColorCard(
              cardIndex: 8,
              roleName: 'editingSlate',
              foreground: HigColorTokens.slateInkLight,
              tintSurface: surfaces.insetSurface,
              solidFill: HigColorTokens.slateInkLight,
            ),
      neutralGraphite: isDark
          ? const SemanticColorCard(
              cardIndex: 9,
              roleName: 'neutralGraphite',
              foreground: HigColorTokens.inputSlateLight,
              tintSurface: HigColorTokens.insetSecondaryDark,
              solidFill: HigColorTokens.secondarySlateLight,
            )
          : SemanticColorCard(
              cardIndex: 9,
              roleName: 'neutralGraphite',
              foreground: HigColorTokens.secondarySlateLight,
              tintSurface: surfaces.insetSurface,
              solidFill: HigColorTokens.secondarySlateLight,
            ),
      dangerCrimson: crimsonCard,
    );
  }

  static SemanticColorCard _resolveOfficialBrandAccent({
    required FortuneBrandTheme brandTheme,
    required bool isDark,
  }) {
    return switch (brandTheme) {
      FortuneBrandTheme.vibrantCoral => isDark
          ? const SemanticColorCard(
              cardIndex: 1,
              roleName: 'focusBlue',
              foreground: HigColorTokens.brandCoralDark,
              tintSurface: HigColorTokens.selectedCoralDark,
              solidFill: HigColorTokens.brandCoralLight,
              pressedSolidFill: HigColorTokens.coralStop5Dark,
            )
          : const SemanticColorCard(
              cardIndex: 1,
              roleName: 'focusBlue',
              foreground: HigColorTokens.brandCoralLight,
              tintSurface: HigColorTokens.coralBrandTintLight,
              solidFill: HigColorTokens.brandCoralLight,
              pressedSolidFill: HigColorTokens.coralStop4,
            ),
      FortuneBrandTheme.emeraldClassic => isDark
          ? const SemanticColorCard(
              cardIndex: 1,
              roleName: 'focusBlue',
              foreground: HigColorTokens.brandEmeraldDark,
              tintSurface: HigColorTokens.selectedEmeraldDark,
              solidFill: HigColorTokens.brandEmeraldLight,
              pressedSolidFill: HigColorTokens.emeraldStop3,
            )
          : const SemanticColorCard(
              cardIndex: 1,
              roleName: 'focusBlue',
              foreground: HigColorTokens.brandEmeraldLight,
              tintSurface: HigColorTokens.emeraldBrandTintLight,
              solidFill: HigColorTokens.brandEmeraldLight,
              pressedSolidFill: HigColorTokens.emeraldStop3,
            ),
      FortuneBrandTheme.classicNavy => isDark
          ? const SemanticColorCard(
              cardIndex: 1,
              roleName: 'focusBlue',
              foreground: HigColorTokens.focusBlueDark,
              tintSurface: HigColorTokens.selectedNavyDark,
              solidFill: HigColorTokens.focusBlueHover,
              pressedSolidFill: HigColorTokens.focusBlueLight,
            )
          : const SemanticColorCard(
              cardIndex: 1,
              roleName: 'focusBlue',
              foreground: HigColorTokens.focusBlueLight,
              tintSurface: HigColorTokens.focusBlueTintLight,
              solidFill: HigColorTokens.focusBlueLight,
              pressedSolidFill: HigColorTokens.navyStop5Light,
            ),
      FortuneBrandTheme.xuanPaperInk => isDark
          ? const SemanticColorCard(
              cardIndex: 1,
              roleName: 'focusBlue',
              foreground: HigColorTokens.brandXuanCinnabarDark,
              tintSurface: HigColorTokens.selectedXuanDark,
              solidFill: HigColorTokens.brandXuanCinnabarLight,
              pressedSolidFill: HigColorTokens.xuanPressedCinnabar,
              onSolidForeground: HigColorTokens.xuanCardPrimaryLight,
            )
          : const SemanticColorCard(
              cardIndex: 1,
              roleName: 'focusBlue',
              foreground: HigColorTokens.brandXuanCinnabarLight,
              tintSurface: HigColorTokens.xuanBrandTintLight,
              solidFill: HigColorTokens.brandXuanCinnabarLight,
              pressedSolidFill: HigColorTokens.xuanPressedCinnabar,
              onSolidForeground: HigColorTokens.xuanCardPrimaryLight,
            ),
      // 【深海黑金光学工程约束 / 防误报】
      // 夜间采用实心鎏金底 (#D4AF37) 配黑曜深墨字 (#14161A, 对比度 8.61:1，彻底规避鎏金配白字仅 2.10:1 糊字问题)；
      // 日间采用私行黑卡底 (#1B1F27) 配亮金字 (#F5D061, 对比度 10.48:1) + 古铜雅金正文强调色 (#785600, 白底对比度 6.45:1)。
      FortuneBrandTheme.obsidianGold => isDark
          ? const SemanticColorCard(
              cardIndex: 1,
              roleName: 'focusBlue',
              foreground: HigColorTokens.brandMetallicGoldDark,
              tintSurface: HigColorTokens.selectedObsidianGoldDark,
              solidFill: HigColorTokens.brandMetallicGoldDark,
              pressedSolidFill: HigColorTokens.obsidianGoldPressedDark,
              onSolidForeground: HigColorTokens.obsidianInkDark,
            )
          : const SemanticColorCard(
              cardIndex: 1,
              roleName: 'focusBlue',
              foreground: HigColorTokens.brandAntiqueGoldLight,
              tintSurface: HigColorTokens.obsidianGoldTintLight,
              solidFill: HigColorTokens.obsidianSurfaceSolid,
              pressedSolidFill: HigColorTokens.obsidianInkDark,
              onSolidForeground: HigColorTokens.obsidianOnSolidGoldLight,
            ),
    };
  }

  final Brightness brightness;
  final FinanceColorMode financeColorMode;
  final FortuneBrandTheme brandTheme;
  final FortuneSurfacePalette surfaces;

  final SemanticColorCard focusBlue;
  final SemanticColorCard positiveInflow;
  final SemanticColorCard negativeOutflow;
  final SemanticColorCard systemSuccessTeal;
  final SemanticColorCard transferPurple;
  final SemanticColorCard pendingAmber;
  final SemanticColorCard orderIndigo;
  final SemanticColorCard editingSlate;
  final SemanticColorCard neutralGraphite;
  final SemanticColorCard dangerCrimson;

  List<SemanticColorCard> get allTenSemanticCards => <SemanticColorCard>[
        focusBlue,
        positiveInflow,
        negativeOutflow,
        systemSuccessTeal,
        transferPurple,
        pendingAmber,
        orderIndigo,
        editingSlate,
        neutralGraphite,
        dangerCrimson,
      ];

  List<AuditedContrastPair> buildAuditedContrastMatrix() {
    final List<AuditedContrastPair> pairs = <AuditedContrastPair>[
      AuditedContrastPair(
        label: 'primaryInk on groupedCanvas',
        foreground: surfaces.primaryInk,
        background: surfaces.groupedCanvas,
      ),
      AuditedContrastPair(
        label: 'primaryInk on cardPrimary',
        foreground: surfaces.primaryInk,
        background: surfaces.cardPrimary,
      ),
      AuditedContrastPair(
        label: 'primaryInk on sheetNeutral',
        foreground: surfaces.primaryInk,
        background: surfaces.sheetNeutral,
      ),
      AuditedContrastPair(
        label: 'primaryInk on insetSurface',
        foreground: surfaces.primaryInk,
        background: surfaces.insetSurface,
      ),
      AuditedContrastPair(
        label: 'secondaryInk on cardPrimary',
        foreground: surfaces.secondaryInk,
        background: surfaces.cardPrimary,
      ),
      AuditedContrastPair(
        label: 'mutedInk on groupedCanvas',
        foreground: surfaces.mutedInk,
        background: surfaces.groupedCanvas,
      ),
      AuditedContrastPair(
        label: 'mutedInk on cardPrimary',
        foreground: surfaces.mutedInk,
        background: surfaces.cardPrimary,
      ),
      AuditedContrastPair(
        label: 'mutedInk on insetSurface',
        foreground: surfaces.mutedInk,
        background: surfaces.insetSurface,
      ),
      AuditedContrastPair(
        label: 'mutedInk on glassWorstCaseSurface',
        foreground: surfaces.mutedInk,
        background: surfaces.glassWorstCaseSurface,
      ),
      AuditedContrastPair(
        label: 'placeholderInk on cardPrimary',
        foreground: surfaces.placeholderInk,
        background: surfaces.cardPrimary,
      ),
      AuditedContrastPair(
        label: 'placeholderInk on insetSurface',
        foreground: surfaces.placeholderInk,
        background: surfaces.insetSurface,
      ),
      AuditedContrastPair(
        label: 'placeholderInk on glassWorstCaseSurface',
        foreground: surfaces.placeholderInk,
        background: surfaces.glassWorstCaseSurface,
      ),
      AuditedContrastPair(
        label: 'disabledForeground on disabledContainer',
        foreground: surfaces.disabledForeground,
        background: surfaces.disabledContainer,
      ),
      AuditedContrastPair(
        label: 'pendingAmber on dangerCrimson.tintSurface',
        foreground: pendingAmber.foreground,
        background: dangerCrimson.tintSurface,
      ),
      AuditedContrastPair(
        label: 'focusBlue.onSolidForeground on effectivePressedSolidFill',
        foreground: focusBlue.onSolidForeground,
        background: focusBlue.effectivePressedSolidFill,
      ),
    ];

    for (int i = 0; i < surfaces.heroNavyGradientStops.length; i++) {
      pairs.add(
        AuditedContrastPair(
          label: 'white on heroNavyStop[$i]',
          foreground: HigColorTokens.cardPrimaryLight,
          background: surfaces.heroNavyGradientStops[i],
        ),
      );
    }

    for (final SemanticColorCard card in allTenSemanticCards) {
      pairs
        ..add(
          AuditedContrastPair(
            label: '${card.roleName}.foreground on cardPrimary',
            foreground: card.foreground,
            background: surfaces.cardPrimary,
          ),
        )
        ..add(
          AuditedContrastPair(
            label: '${card.roleName}.foreground on sheetNeutral',
            foreground: card.foreground,
            background: surfaces.sheetNeutral,
          ),
        )
        ..add(
          AuditedContrastPair(
            label: '${card.roleName}.foreground on own tintSurface',
            foreground: card.foreground,
            background: card.tintSurface,
          ),
        )
        ..add(
          AuditedContrastPair(
            label: '${card.roleName}.onSolidForeground on solidFill',
            foreground: card.onSolidForeground,
            background: card.solidFill,
          ),
        );
    }
    return pairs;
  }

  @override
  FortuneSemanticTheme copyWith({
    Brightness? brightness,
    FinanceColorMode? financeColorMode,
    FortuneBrandTheme? brandTheme,
    FortuneSurfacePalette? surfaces,
    SemanticColorCard? focusBlue,
    SemanticColorCard? positiveInflow,
    SemanticColorCard? negativeOutflow,
    SemanticColorCard? systemSuccessTeal,
    SemanticColorCard? transferPurple,
    SemanticColorCard? pendingAmber,
    SemanticColorCard? orderIndigo,
    SemanticColorCard? editingSlate,
    SemanticColorCard? neutralGraphite,
    SemanticColorCard? dangerCrimson,
  }) {
    return FortuneSemanticTheme(
      brightness: brightness ?? this.brightness,
      financeColorMode: financeColorMode ?? this.financeColorMode,
      brandTheme: brandTheme ?? this.brandTheme,
      surfaces: surfaces ?? this.surfaces,
      focusBlue: focusBlue ?? this.focusBlue,
      positiveInflow: positiveInflow ?? this.positiveInflow,
      negativeOutflow: negativeOutflow ?? this.negativeOutflow,
      systemSuccessTeal: systemSuccessTeal ?? this.systemSuccessTeal,
      transferPurple: transferPurple ?? this.transferPurple,
      pendingAmber: pendingAmber ?? this.pendingAmber,
      orderIndigo: orderIndigo ?? this.orderIndigo,
      editingSlate: editingSlate ?? this.editingSlate,
      neutralGraphite: neutralGraphite ?? this.neutralGraphite,
      dangerCrimson: dangerCrimson ?? this.dangerCrimson,
    );
  }

  @override
  FortuneSemanticTheme lerp(
    covariant ThemeExtension<FortuneSemanticTheme>? other,
    double t,
  ) {
    if (other is! FortuneSemanticTheme) {
      return this;
    }
    return FortuneSemanticTheme(
      brightness: t < 0.5 ? brightness : other.brightness,
      financeColorMode: t < 0.5 ? financeColorMode : other.financeColorMode,
      brandTheme: t < 0.5 ? brandTheme : other.brandTheme,
      surfaces: t < 0.5 ? surfaces : other.surfaces,
      focusBlue: focusBlue.lerpTo(other.focusBlue, t),
      positiveInflow: positiveInflow.lerpTo(other.positiveInflow, t),
      negativeOutflow: negativeOutflow.lerpTo(other.negativeOutflow, t),
      systemSuccessTeal: systemSuccessTeal.lerpTo(other.systemSuccessTeal, t),
      transferPurple: transferPurple.lerpTo(other.transferPurple, t),
      pendingAmber: pendingAmber.lerpTo(other.pendingAmber, t),
      orderIndigo: orderIndigo.lerpTo(other.orderIndigo, t),
      editingSlate: editingSlate.lerpTo(other.editingSlate, t),
      neutralGraphite: neutralGraphite.lerpTo(other.neutralGraphite, t),
      dangerCrimson: dangerCrimson.lerpTo(other.dangerCrimson, t),
    );
  }
}

/// 构建 100% 收敛于 128 色注册白名单的 Flutter `ThemeData`（彻底屏蔽 Material 默认派生野生紫色与生硬水波纹）。
ThemeData buildFortuneThemeData({
  required Brightness brightness,
  FinanceColorMode financeColorMode = FinanceColorMode.modeA,
  FortuneBrandTheme brandTheme = FortuneBrandTheme.vibrantCoral,
}) {
  final FortuneSemanticTheme semantic = FortuneSemanticTheme.resolve(
    brightness: brightness,
    financeColorMode: financeColorMode,
    brandTheme: brandTheme,
  );
  final FortuneSemanticTheme inverseSemantic = FortuneSemanticTheme.resolve(
    brightness:
        brightness == Brightness.dark ? Brightness.light : Brightness.dark,
    financeColorMode: financeColorMode,
    brandTheme: brandTheme,
  );
  final FortuneSurfacePalette s = semantic.surfaces;

  final ColorScheme scheme = ColorScheme(
    brightness: brightness,
    primary: semantic.focusBlue.solidFill,
    onPrimary: semantic.focusBlue.onSolidForeground,
    primaryContainer: semantic.focusBlue.tintSurface,
    onPrimaryContainer: semantic.focusBlue.foreground,
    secondary: semantic.orderIndigo.foreground,
    onSecondary: HigColorTokens.cardPrimaryLight,
    secondaryContainer: semantic.orderIndigo.tintSurface,
    onSecondaryContainer: semantic.orderIndigo.foreground,
    tertiary: semantic.systemSuccessTeal.foreground,
    onTertiary: HigColorTokens.cardPrimaryLight,
    tertiaryContainer: semantic.systemSuccessTeal.tintSurface,
    onTertiaryContainer: semantic.systemSuccessTeal.foreground,
    error: semantic.dangerCrimson.foreground,
    onError: HigColorTokens.cardPrimaryLight,
    errorContainer: semantic.dangerCrimson.tintSurface,
    onErrorContainer: semantic.dangerCrimson.foreground,
    surface: s.cardPrimary,
    onSurface: s.primaryInk,
    surfaceContainerHighest: s.insetSurface,
    onSurfaceVariant: s.mutedInk,
    outline: s.inputBorder,
    outlineVariant: s.cardDivider,
    shadow: HigColorTokens.oledCanvasDark,
    scrim: HigColorTokens.oledCanvasDark,
    inverseSurface: brightness == Brightness.dark
        ? HigColorTokens.cardPrimaryLight
        : HigColorTokens.cardPrimaryDark,
    onInverseSurface: brightness == Brightness.dark
        ? HigColorTokens.cardPrimaryDark
        : HigColorTokens.primaryOffWhiteDark,
    inversePrimary: inverseSemantic.focusBlue.foreground,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: s.groupedCanvas,
    canvasColor: s.groupedCanvas,
    cardColor: s.cardPrimary,
    dividerColor: s.cardDivider,
    disabledColor: s.disabledContainer,
    hintColor: s.placeholderInk,
    splashFactory: NoSplash.splashFactory,
    splashColor: HigColorTokens.transparent,
    highlightColor: HigColorTokens.transparent,
    hoverColor: semantic.focusBlue.tintSurface,
    focusColor: semantic.focusBlue.tintSurface,
    appBarTheme: AppBarTheme(
      backgroundColor: s.elevatedBarSurface,
      foregroundColor: s.primaryInk,
      surfaceTintColor: HigColorTokens.transparent,
      elevation: 0,
    ),
    extensions: <ThemeExtension<dynamic>>[semantic],
  );
}

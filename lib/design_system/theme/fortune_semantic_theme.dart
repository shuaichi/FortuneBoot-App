import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:fortuneboot/design_system/theme/finance_color_mode.dart';
import 'package:fortuneboot/design_system/tokens/registered_hex_whitelist.dart';

/// 单张独立语义色卡（前景文本色、不透明语义浅底、实心胶囊填充底与实心反白前景色）。
@immutable
class SemanticColorCard extends Equatable {
  const SemanticColorCard({
    required this.cardIndex,
    required this.roleName,
    required this.foreground,
    required this.tintSurface,
    required this.solidFill,
    this.onSolidForeground = HigColorTokens.cardPrimaryLight,
  });

  final int cardIndex;
  final String roleName;
  final Color foreground;
  final Color tintSurface;
  final Color solidFill;
  final Color onSolidForeground;

  SemanticColorCard lerpTo(SemanticColorCard other, double t) {
    return SemanticColorCard(
      cardIndex: other.cardIndex,
      roleName: other.roleName,
      foreground: Color.lerp(foreground, other.foreground, t) ?? other.foreground,
      tintSurface:
          Color.lerp(tintSurface, other.tintSurface, t) ?? other.tintSurface,
      solidFill: Color.lerp(solidFill, other.solidFill, t) ?? other.solidFill,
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
        onSolidForeground,
      ];
}

/// 四级注册表面与中性墨色矩阵（100% 取自 58 色白名单，对齐《卷 A-02 §3.1》）。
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

  static const FortuneSurfacePalette light = FortuneSurfacePalette(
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

  static const FortuneSurfacePalette dark = FortuneSurfacePalette(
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
        cardPrimary,
        sheetNeutral,
        insetSurface,
        disabledContainer,
        primaryInk,
        mutedInk,
        placeholderInk,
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

/// 好记 v3.0 十色零交叉双主题扩展（`Mode A~D × Light/Dark`，对齐《卷 A-02 §3.1~§3.2》）。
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
  }) {
    final bool isDark = brightness == Brightness.dark;
    final FortuneSurfacePalette surfaces =
        isDark ? FortuneSurfacePalette.dark : FortuneSurfacePalette.light;

    final SemanticColorCard focusBlue = isDark
        ? const SemanticColorCard(
            cardIndex: 1,
            roleName: 'focusBlue',
            foreground: HigColorTokens.focusBlueDark,
            tintSurface: HigColorTokens.selectedNavyDark,
            solidFill: HigColorTokens.focusBlueHover,
          )
        : const SemanticColorCard(
            cardIndex: 1,
            roleName: 'focusBlue',
            foreground: HigColorTokens.focusBlueLight,
            tintSurface: HigColorTokens.focusBlueTintLight,
            solidFill: HigColorTokens.focusBlueLight,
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
          foreground: focusBlue.foreground,
          tintSurface: focusBlue.tintSurface,
          solidFill: focusBlue.solidFill,
        );
      case FinanceColorMode.modeD:
        inflowCard = SemanticColorCard(
          cardIndex: 2,
          roleName: 'positiveInflow',
          foreground: focusBlue.foreground,
          tintSurface: focusBlue.tintSurface,
          solidFill: focusBlue.solidFill,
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
          : const SemanticColorCard(
              cardIndex: 8,
              roleName: 'editingSlate',
              foreground: HigColorTokens.slateInkLight,
              tintSurface: HigColorTokens.insetSlateLight,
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
          : const SemanticColorCard(
              cardIndex: 9,
              roleName: 'neutralGraphite',
              foreground: HigColorTokens.secondarySlateLight,
              tintSurface: HigColorTokens.insetSlateLight,
              solidFill: HigColorTokens.secondarySlateLight,
            ),
      dangerCrimson: crimsonCard,
    );
  }

  final Brightness brightness;
  final FinanceColorMode financeColorMode;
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

/// 构建 100% 收敛于 58 色注册白名单的 Flutter `ThemeData`（彻底屏蔽 Material 默认派生野生紫色与生硬水波纹）。
ThemeData buildFortuneThemeData({
  required Brightness brightness,
  FinanceColorMode financeColorMode = FinanceColorMode.modeA,
}) {
  final FortuneSemanticTheme semantic = FortuneSemanticTheme.resolve(
    brightness: brightness,
    financeColorMode: financeColorMode,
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
    inversePrimary: brightness == Brightness.dark
        ? HigColorTokens.focusBlueLight
        : HigColorTokens.focusBlueDark,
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

import 'dart:math' as math;
import 'dart:ui';

import 'package:meta/meta.dart';

/// 注册色彩白名单元数据条目（覆盖好记多彩、翡翠经典、深海经典、宣纸墨韵、深海黑金五套官方内置主题全部 128 色）。
@immutable
class RegisteredColorTokenEntry {
  const RegisteredColorTokenEntry({
    required this.index,
    required this.hex,
    required this.tokenName,
    required this.nameZh,
    required this.color,
  });

  final int index;
  final String hex;
  final String tokenName;
  final String nameZh;
  final Color color;
}

/// 好记生产设计系统唯一法定 128 色注册白名单常量集合（`REGISTERED_HEX_WHITELIST`）。
///
/// 【工程约束 / 防误报】`lib/` 全仓任何源码禁止出现不在此注册白名单集合内的硬编码色值或 `Colors.*` 野生色，
/// 由 `G-M1-01` CI 静态源码扫描与运行时 40 套主题矩阵（5 官方品牌主题 × 4 财务色觉模式 × 明暗双极）对比度门禁双重强校。
const Set<String> kRegisteredHexWhitelist = <String>{
  '#000000', // 1 surface.oledCanvasDark
  '#0059D6', // 2 brand.focusBlueLight
  '#022C22', // 3 hero.emeraldStop1Dark
  '#046C4E', // 4 brand.emeraldThemeLight
  '#064E3B', // 5 hero.emeraldStop2
  '#065F46', // 6 hero.emeraldStop3
  '#07261E', // 7 surface.selectedEmeraldDark
  '#082421', // 8 semantic.tealTintDark
  '#09132B', // 9 hero.navyStop1Dark
  '#0A1329', // 10 hero.navyStop2Dark
  '#0A60DB', // 11 brand.focusBlueHover
  '#0D1E42', // 12 hero.navyStop3
  '#0F172A', // 13 text.primaryInkSlate
  '#0F766E', // 14 semantic.successTealLight
  '#11224A', // 15 hero.navyStop4
  '#121214', // 16 surface.sheetNeutralDark
  '#132038', // 17 surface.selectedNavyDark
  '#141416', // 18 surface.elevatedBarDark
  '#14161A', // 19 brand.obsidianInkDark
  '#157330', // 20 finance.emeraldLight
  '#181832', // 21 semantic.indigoTintDark
  '#1B1F27', // 22 brand.obsidianSurfaceSolid
  '#1B3B7B', // 23 hero.navyStop5Light
  '#1C1C1E', // 24 surface.cardPrimaryDark
  '#1E222B', // 25 hero.obsidianStop2
  '#1E232B', // 26 border.subtleDark
  '#1E293B', // 27 text.slateInkLight
  '#1F3F85', // 28 hero.navyStop6Light
  '#241A08', // 29 semantic.amberTintDark
  '#241C15', // 30 text.xuanPrimaryInkLight
  '#262010', // 31 surface.selectedObsidianGoldDark
  '#27272A', // 32 surface.disabledZincDark
  '#281114', // 33 semantic.crimsonTintDark
  '#2A1615', // 34 surface.selectedXuanDark
  '#2B1412', // 35 surface.selectedCoralDark
  '#2C2C2E', // 36 surface.insetSecondaryDark
  '#2C2C30', // 37 surface.keypadKeyDark
  '#2DD4BF', // 38 semantic.successTealDark
  '#2E2514', // 39 hero.obsidianStop1
  '#334155', // 40 text.secondarySlateLight
  '#34D364', // 41 finance.emeraldDark
  '#34D399', // 42 brand.emeraldThemeDark
  '#3A1514', // 43 hero.xuanStop1Dark
  '#3B0B07', // 44 hero.coralStop1Dark
  '#3E342B', // 45 text.xuanSecondaryInkLight
  '#4338CA', // 46 semantic.orderIndigoLight
  '#475569', // 47 text.mutedSlateLight
  '#4E1516', // 48 hero.xuanStop2Dark
  '#4E4337', // 49 text.xuanMutedInkLight
  '#526071', // 50 text.captionCoolGrayLight
  '#574B3E', // 51 text.xuanPlaceholderInkLight
  '#5C120B', // 52 hero.coralStop2Dark
  '#60A5FA', // 53 brand.focusBlueDark
  '#6E160E', // 54 hero.coralStop3Dark
  '#6E1D1E', // 55 hero.xuanStop3
  '#785600', // 56 brand.antiqueGoldLight
  '#7A1E1F', // 57 brand.xuanPressedCinnabar
  '#7D2AE8', // 58 finance.transferPurpleLight
  '#818CF8', // 59 semantic.orderIndigoDark
  '#8F1F15', // 60 hero.coralStop4
  '#991B1B', // 61 semantic.dangerCrimsonLight
  '#9A5200', // 62 semantic.pendingAmberLight
  '#9E2318', // 63 hero.coralStop5Dark
  '#9E2A2B', // 64 brand.xuanCinnabarLight
  '#A1A1AA', // 65 text.mutedZincDark
  '#A1A7B3', // 66 text.captionCoolGrayDark
  '#B82C1F', // 67 brand.coralLight
  '#C4D7CE', // 68 border.emeraldInputLight
  '#C91F16', // 69 finance.vermilionRedLight
  '#CBD5E1', // 70 border.inputSlateLight
  '#CFC8B8', // 71 border.obsidianInputLight
  '#D08BFF', // 72 finance.transferPurpleDark
  '#D4AF37', // 73 brand.metallicGoldDark
  '#D5CCC2', // 74 border.coralInputLight
  '#D8CBB3', // 75 border.xuanInputLight
  '#DCEAE3', // 76 border.emeraldDividerLight
  '#E2C04B', // 77 brand.obsidianGoldPressedDark
  '#E2D8C5', // 78 border.xuanDividerLight
  '#E2E8F0', // 79 border.cardDividerLight
  '#E4DFD4', // 80 border.obsidianDividerLight
  '#E4EFEA', // 81 surface.emeraldStudioBackdropLight
  '#E6DFD7', // 82 border.coralDividerLight
  '#E6EFEA', // 83 surface.emeraldGlassWorstCaseLight
  '#E9E5DD', // 84 surface.obsidianGlassWorstCaseLight
  '#EAE1CF', // 85 surface.xuanStudioBackdropLight
  '#EAE6DD', // 86 surface.obsidianStudioBackdropLight
  '#EAEAEC', // 87 surface.glassWorstCaseLight
  '#EAF3EE', // 88 surface.emeraldInsetLight
  '#EBE4D6', // 89 surface.xuanGlassWorstCaseLight
  '#ECE7E2', // 90 surface.coralGlassWorstCaseLight
  '#ECEFF4', // 91 surface.studioBackdropLight
  '#ECFDF5', // 92 brand.emeraldTintLight
  '#EEF2FF', // 93 semantic.indigoTintLight
  '#EFE9E3', // 94 surface.coralStudioBackdropLight
  '#EFF6F3', // 95 surface.emeraldCanvasLight
  '#F0EDE6', // 96 surface.obsidianInsetLight
  '#F0F7FF', // 97 brand.focusBlueTintLight
  '#F0FDFA', // 98 semantic.tealTintLight
  '#F1F5F9', // 99 surface.insetSlateLight
  '#F28B82', // 100 brand.xuanCinnabarDark
  '#F2ECE1', // 101 surface.xuanInsetLight
  '#F2F2F7', // 102 surface.groupedCanvasLight
  '#F3EDE0', // 103 surface.xuanCanvasLight
  '#F3FAF6', // 104 surface.emeraldSubtleRowLight
  '#F4F2ED', // 105 surface.obsidianCanvasLight
  '#F5D061', // 106 brand.obsidianOnSolidGoldLight
  '#F5F0EB', // 107 surface.coralInsetLight
  '#F5F5F7', // 108 text.primaryOffWhiteDark
  '#F7F3EF', // 109 surface.coralCanvasLight
  '#F7FCFA', // 110 surface.emeraldSheetNeutralLight
  '#F8F6F1', // 111 surface.obsidianSubtleRowLight
  '#F8FAFC', // 112 surface.subtleRowLight
  '#F9F9FB', // 113 surface.sheetNeutralLight
  '#FAF7F0', // 114 surface.xuanSheetNeutralLight
  '#FAF7F4', // 115 surface.coralSubtleRowLight
  '#FAF8F4', // 116 surface.obsidianSheetNeutralLight
  '#FBF0ED', // 117 brand.xuanTintLight
  '#FBF5E4', // 118 brand.obsidianGoldTintLight
  '#FCA5A5', // 119 semantic.dangerCrimsonDark
  '#FCF9F6', // 120 surface.coralSheetNeutralLight
  '#FEF2F2', // 121 semantic.crimsonTintLight
  '#FF6961', // 122 finance.coralRedDark
  '#FF8577', // 123 brand.coralDark
  '#FFB340', // 124 semantic.pendingAmberDark
  '#FFF1EE', // 125 brand.coralTintLight
  '#FFFBEB', // 126 semantic.amberTintLight
  '#FFFEFA', // 127 surface.xuanCardPrimaryLight
  '#FFFFFF', // 128 surface.cardPrimaryLight
};

/// 全部 128 项强类型常量色彩令牌。
abstract final class HigColorTokens {
  /// 基于 `#000000` 零不透明度的透明色（绝不引入 `Colors.transparent`）。
  static const Color transparent = Color(0x00000000);

  static const Color oledCanvasDark = Color(0xFF000000); // #1
  static const Color focusBlueLight = Color(0xFF0059D6); // #2
  static const Color emeraldStop1Dark = Color(0xFF022C22); // #3
  static const Color brandEmeraldLight = Color(0xFF046C4E); // #4
  static const Color emeraldStop2 = Color(0xFF064E3B); // #5
  static const Color emeraldStop3 = Color(0xFF065F46); // #6
  static const Color selectedEmeraldDark = Color(0xFF07261E); // #7
  static const Color tealTintDark = Color(0xFF082421); // #8
  static const Color navyStop1Dark = Color(0xFF09132B); // #9
  static const Color navyStop2Dark = Color(0xFF0A1329); // #10
  static const Color focusBlueHover = Color(0xFF0A60DB); // #11
  static const Color navyStop3 = Color(0xFF0D1E42); // #12
  static const Color primaryInkSlate = Color(0xFF0F172A); // #13
  static const Color successTealLight = Color(0xFF0F766E); // #14
  static const Color navyStop4 = Color(0xFF11224A); // #15
  static const Color sheetNeutralDark = Color(0xFF121214); // #16
  static const Color selectedNavyDark = Color(0xFF132038); // #17
  static const Color elevatedBarDark = Color(0xFF141416); // #18
  static const Color obsidianInkDark = Color(0xFF14161A); // #19
  static const Color emeraldLight = Color(0xFF157330); // #20
  static const Color indigoTintDark = Color(0xFF181832); // #21
  static const Color obsidianSurfaceSolid = Color(0xFF1B1F27); // #22
  static const Color navyStop5Light = Color(0xFF1B3B7B); // #23
  static const Color cardPrimaryDark = Color(0xFF1C1C1E); // #24
  static const Color obsidianStop2 = Color(0xFF1E222B); // #25
  static const Color borderSubtleDark = Color(0xFF1E232B); // #26
  static const Color slateInkLight = Color(0xFF1E293B); // #27
  static const Color navyStop6Light = Color(0xFF1F3F85); // #28
  static const Color amberTintDark = Color(0xFF241A08); // #29
  static const Color xuanPrimaryInkLight = Color(0xFF241C15); // #30
  static const Color selectedObsidianGoldDark = Color(0xFF262010); // #31
  static const Color disabledZincDark = Color(0xFF27272A); // #32
  static const Color crimsonTintDark = Color(0xFF281114); // #33
  static const Color selectedXuanDark = Color(0xFF2A1615); // #34
  static const Color selectedCoralDark = Color(0xFF2B1412); // #35
  static const Color insetSecondaryDark = Color(0xFF2C2C2E); // #36
  static const Color keypadKeyDark = Color(0xFF2C2C30); // #37
  static const Color successTealDark = Color(0xFF2DD4BF); // #38
  static const Color obsidianStop1 = Color(0xFF2E2514); // #39
  static const Color secondarySlateLight = Color(0xFF334155); // #40
  static const Color emeraldDark = Color(0xFF34D364); // #41
  static const Color brandEmeraldDark = Color(0xFF34D399); // #42
  static const Color xuanStop1Dark = Color(0xFF3A1514); // #43
  static const Color coralStop1Dark = Color(0xFF3B0B07); // #44
  static const Color xuanSecondaryInkLight = Color(0xFF3E342B); // #45
  static const Color orderIndigoLight = Color(0xFF4338CA); // #46
  static const Color mutedSlateLight = Color(0xFF475569); // #47
  static const Color xuanStop2Dark = Color(0xFF4E1516); // #48
  static const Color xuanMutedInkLight = Color(0xFF4E4337); // #49
  static const Color captionCoolGrayLight = Color(0xFF526071); // #50
  static const Color xuanPlaceholderInkLight = Color(0xFF574B3E); // #51
  static const Color coralStop2Dark = Color(0xFF5C120B); // #52
  static const Color focusBlueDark = Color(0xFF60A5FA); // #53
  static const Color coralStop3Dark = Color(0xFF6E160E); // #54
  static const Color xuanStop3 = Color(0xFF6E1D1E); // #55
  static const Color brandAntiqueGoldLight = Color(0xFF785600); // #56
  static const Color xuanPressedCinnabar = Color(0xFF7A1E1F); // #57
  static const Color transferPurpleLight = Color(0xFF7D2AE8); // #58
  static const Color orderIndigoDark = Color(0xFF818CF8); // #59
  static const Color coralStop4 = Color(0xFF8F1F15); // #60
  static const Color dangerCrimsonLight = Color(0xFF991B1B); // #61
  static const Color pendingAmberLight = Color(0xFF9A5200); // #62
  static const Color coralStop5Dark = Color(0xFF9E2318); // #63
  static const Color brandXuanCinnabarLight = Color(0xFF9E2A2B); // #64
  static const Color mutedZincDark = Color(0xFFA1A1AA); // #65
  static const Color captionCoolGrayDark = Color(0xFFA1A7B3); // #66
  static const Color brandCoralLight = Color(0xFFB82C1F); // #67
  static const Color emeraldInputBorderLight = Color(0xFFC4D7CE); // #68
  static const Color vermilionRedLight = Color(0xFFC91F16); // #69
  static const Color inputSlateLight = Color(0xFFCBD5E1); // #70
  static const Color obsidianInputBorderLight = Color(0xFFCFC8B8); // #71
  static const Color transferPurpleDark = Color(0xFFD08BFF); // #72
  static const Color brandMetallicGoldDark = Color(0xFFD4AF37); // #73
  static const Color coralInputBorderLight = Color(0xFFD5CCC2); // #74
  static const Color xuanInputBorderLight = Color(0xFFD8CBB3); // #75
  static const Color emeraldDividerLight = Color(0xFFDCEAE3); // #76
  static const Color obsidianGoldPressedDark = Color(0xFFE2C04B); // #77
  static const Color xuanDividerLight = Color(0xFFE2D8C5); // #78
  static const Color cardDividerLight = Color(0xFFE2E8F0); // #79
  static const Color obsidianDividerLight = Color(0xFFE4DFD4); // #80
  static const Color emeraldStudioBackdropLight = Color(0xFFE4EFEA); // #81
  static const Color coralDividerLight = Color(0xFFE6DFD7); // #82
  static const Color emeraldGlassWorstCaseLight = Color(0xFFE6EFEA); // #83
  static const Color obsidianGlassWorstCaseLight = Color(0xFFE9E5DD); // #84
  static const Color xuanStudioBackdropLight = Color(0xFFEAE1CF); // #85
  static const Color obsidianStudioBackdropLight = Color(0xFFEAE6DD); // #86
  static const Color glassWorstCaseLight = Color(0xFFEAEAEC); // #87
  static const Color emeraldInsetLight = Color(0xFFEAF3EE); // #88
  static const Color xuanGlassWorstCaseLight = Color(0xFFEBE4D6); // #89
  static const Color coralGlassWorstCaseLight = Color(0xFFECE7E2); // #90
  static const Color studioBackdropLight = Color(0xFFECEFF4); // #91
  static const Color emeraldBrandTintLight = Color(0xFFECFDF5); // #92
  static const Color indigoTintLight = Color(0xFFEEF2FF); // #93
  static const Color coralStudioBackdropLight = Color(0xFFEFE9E3); // #94
  static const Color emeraldCanvasLight = Color(0xFFEFF6F3); // #95
  static const Color obsidianInsetLight = Color(0xFFF0EDE6); // #96
  static const Color focusBlueTintLight = Color(0xFFF0F7FF); // #97
  static const Color tealTintLight = Color(0xFFF0FDFA); // #98
  static const Color insetSlateLight = Color(0xFFF1F5F9); // #99
  static const Color brandXuanCinnabarDark = Color(0xFFF28B82); // #100
  static const Color xuanInsetLight = Color(0xFFF2ECE1); // #101
  static const Color groupedCanvasLight = Color(0xFFF2F2F7); // #102
  static const Color xuanCanvasLight = Color(0xFFF3EDE0); // #103
  static const Color emeraldSubtleRowLight = Color(0xFFF3FAF6); // #104
  static const Color obsidianCanvasLight = Color(0xFFF4F2ED); // #105
  static const Color obsidianOnSolidGoldLight = Color(0xFFF5D061); // #106
  static const Color coralInsetLight = Color(0xFFF5F0EB); // #107
  static const Color primaryOffWhiteDark = Color(0xFFF5F5F7); // #108
  static const Color coralCanvasLight = Color(0xFFF7F3EF); // #109
  static const Color emeraldSheetNeutralLight = Color(0xFFF7FCFA); // #110
  static const Color obsidianSubtleRowLight = Color(0xFFF8F6F1); // #111
  static const Color subtleRowLight = Color(0xFFF8FAFC); // #112
  static const Color sheetNeutralLight = Color(0xFFF9F9FB); // #113
  static const Color xuanSheetNeutralLight = Color(0xFFFAF7F0); // #114
  static const Color coralSubtleRowLight = Color(0xFFFAF7F4); // #115
  static const Color obsidianSheetNeutralLight = Color(0xFFFAF8F4); // #116
  static const Color xuanBrandTintLight = Color(0xFFFBF0ED); // #117
  static const Color obsidianGoldTintLight = Color(0xFFFBF5E4); // #118
  static const Color dangerCrimsonDark = Color(0xFFFCA5A5); // #119
  static const Color coralSheetNeutralLight = Color(0xFFFCF9F6); // #120
  static const Color crimsonTintLight = Color(0xFFFEF2F2); // #121
  static const Color coralRedDark = Color(0xFFFF6961); // #122
  static const Color brandCoralDark = Color(0xFFFF8577); // #123
  static const Color pendingAmberDark = Color(0xFFFFB340); // #124
  static const Color coralBrandTintLight = Color(0xFFFFF1EE); // #125
  static const Color amberTintLight = Color(0xFFFFFBEB); // #126
  static const Color xuanCardPrimaryLight = Color(0xFFFFFEFA); // #127
  static const Color cardPrimaryLight = Color(0xFFFFFFFF); // #128

  /// 128 项完整有序注册表（`#1..#128`）。
  static const List<RegisteredColorTokenEntry> entries =
      <RegisteredColorTokenEntry>[
    RegisteredColorTokenEntry(
      index: 1,
      hex: '#000000',
      tokenName: 'surface.oledCanvasDark',
      nameZh: 'OLED 纯黑画布底色',
      color: oledCanvasDark,
    ),
    RegisteredColorTokenEntry(
      index: 2,
      hex: '#0059D6',
      tokenName: 'brand.focusBlueLight',
      nameZh: '焦点交互主蓝（亮）',
      color: focusBlueLight,
    ),
    RegisteredColorTokenEntry(
      index: 3,
      hex: '#022C22',
      tokenName: 'hero.emeraldStop1Dark',
      nameZh: '翡翠总览渐变深林色标 1',
      color: emeraldStop1Dark,
    ),
    RegisteredColorTokenEntry(
      index: 4,
      hex: '#046C4E',
      tokenName: 'brand.emeraldThemeLight',
      nameZh: '翡翠经典主翠绿（亮）',
      color: brandEmeraldLight,
    ),
    RegisteredColorTokenEntry(
      index: 5,
      hex: '#064E3B',
      tokenName: 'hero.emeraldStop2',
      nameZh: '翡翠总览渐变深翠色标 2',
      color: emeraldStop2,
    ),
    RegisteredColorTokenEntry(
      index: 6,
      hex: '#065F46',
      tokenName: 'hero.emeraldStop3',
      nameZh: '翡翠总览渐变与按压深翠色标 3',
      color: emeraldStop3,
    ),
    RegisteredColorTokenEntry(
      index: 7,
      hex: '#07261E',
      tokenName: 'surface.selectedEmeraldDark',
      nameZh: '选中态深翠底（暗）',
      color: selectedEmeraldDark,
    ),
    RegisteredColorTokenEntry(
      index: 8,
      hex: '#082421',
      tokenName: 'semantic.tealTintDark',
      nameZh: '达成青绿语义底（暗）',
      color: tealTintDark,
    ),
    RegisteredColorTokenEntry(
      index: 9,
      hex: '#09132B',
      tokenName: 'hero.navyStop1Dark',
      nameZh: '深海总览渐变色标 1',
      color: navyStop1Dark,
    ),
    RegisteredColorTokenEntry(
      index: 10,
      hex: '#0A1329',
      tokenName: 'hero.navyStop2Dark',
      nameZh: '深海总览渐变色标 2',
      color: navyStop2Dark,
    ),
    RegisteredColorTokenEntry(
      index: 11,
      hex: '#0A60DB',
      tokenName: 'brand.focusBlueHover',
      nameZh: '焦点交互悬停蓝',
      color: focusBlueHover,
    ),
    RegisteredColorTokenEntry(
      index: 12,
      hex: '#0D1E42',
      tokenName: 'hero.navyStop3',
      nameZh: '深海总览渐变色标 3',
      color: navyStop3,
    ),
    RegisteredColorTokenEntry(
      index: 13,
      hex: '#0F172A',
      tokenName: 'text.primaryInkSlate',
      nameZh: '主标题深墨石板（亮）',
      color: primaryInkSlate,
    ),
    RegisteredColorTokenEntry(
      index: 14,
      hex: '#0F766E',
      tokenName: 'semantic.successTealLight',
      nameZh: '系统达成青绿（亮）',
      color: successTealLight,
    ),
    RegisteredColorTokenEntry(
      index: 15,
      hex: '#11224A',
      tokenName: 'hero.navyStop4',
      nameZh: '深海总览渐变色标 4',
      color: navyStop4,
    ),
    RegisteredColorTokenEntry(
      index: 16,
      hex: '#121214',
      tokenName: 'surface.sheetNeutralDark',
      nameZh: '浮层与抽屉中性底（暗）',
      color: sheetNeutralDark,
    ),
    RegisteredColorTokenEntry(
      index: 17,
      hex: '#132038',
      tokenName: 'surface.selectedNavyDark',
      nameZh: '选中态深蓝底（暗）',
      color: selectedNavyDark,
    ),
    RegisteredColorTokenEntry(
      index: 18,
      hex: '#141416',
      tokenName: 'surface.elevatedBarDark',
      nameZh: '顶栏与导航条底（暗）',
      color: elevatedBarDark,
    ),
    RegisteredColorTokenEntry(
      index: 19,
      hex: '#14161A',
      tokenName: 'brand.obsidianInkDark',
      nameZh: '深海黑金黑曜底与金钮墨字',
      color: obsidianInkDark,
    ),
    RegisteredColorTokenEntry(
      index: 20,
      hex: '#157330',
      tokenName: 'finance.emeraldLight',
      nameZh: '财务翡翠绿（亮）',
      color: emeraldLight,
    ),
    RegisteredColorTokenEntry(
      index: 21,
      hex: '#181832',
      tokenName: 'semantic.indigoTintDark',
      nameZh: '单据靛蓝语义底（暗）',
      color: indigoTintDark,
    ),
    RegisteredColorTokenEntry(
      index: 22,
      hex: '#1B1F27',
      tokenName: 'brand.obsidianSurfaceSolid',
      nameZh: '深海黑金私行黑卡实心底',
      color: obsidianSurfaceSolid,
    ),
    RegisteredColorTokenEntry(
      index: 23,
      hex: '#1B3B7B',
      tokenName: 'hero.navyStop5Light',
      nameZh: '亮色总览渐变色标 5',
      color: navyStop5Light,
    ),
    RegisteredColorTokenEntry(
      index: 24,
      hex: '#1C1C1E',
      tokenName: 'surface.cardPrimaryDark',
      nameZh: '一级卡片主表面（暗）',
      color: cardPrimaryDark,
    ),
    RegisteredColorTokenEntry(
      index: 25,
      hex: '#1E222B',
      tokenName: 'hero.obsidianStop2',
      nameZh: '深海黑金总览渐变黑曜色标 2',
      color: obsidianStop2,
    ),
    RegisteredColorTokenEntry(
      index: 26,
      hex: '#1E232B',
      tokenName: 'border.subtleDark',
      nameZh: '卡片细描边灰蓝（暗）',
      color: borderSubtleDark,
    ),
    RegisteredColorTokenEntry(
      index: 27,
      hex: '#1E293B',
      tokenName: 'text.slateInkLight',
      nameZh: '编辑态深石板墨色（亮）',
      color: slateInkLight,
    ),
    RegisteredColorTokenEntry(
      index: 28,
      hex: '#1F3F85',
      tokenName: 'hero.navyStop6Light',
      nameZh: '亮色总览渐变色标 6',
      color: navyStop6Light,
    ),
    RegisteredColorTokenEntry(
      index: 29,
      hex: '#241A08',
      tokenName: 'semantic.amberTintDark',
      nameZh: '待核对琥珀语义底（暗）',
      color: amberTintDark,
    ),
    RegisteredColorTokenEntry(
      index: 30,
      hex: '#241C15',
      tokenName: 'text.xuanPrimaryInkLight',
      nameZh: '宣纸松烟深墨主字（亮）',
      color: xuanPrimaryInkLight,
    ),
    RegisteredColorTokenEntry(
      index: 31,
      hex: '#262010',
      tokenName: 'surface.selectedObsidianGoldDark',
      nameZh: '选中态黑金暗底（暗）',
      color: selectedObsidianGoldDark,
    ),
    RegisteredColorTokenEntry(
      index: 32,
      hex: '#27272A',
      tokenName: 'surface.disabledZincDark',
      nameZh: '禁用与次级槽底（暗）',
      color: disabledZincDark,
    ),
    RegisteredColorTokenEntry(
      index: 33,
      hex: '#281114',
      tokenName: 'semantic.crimsonTintDark',
      nameZh: '高危警示绯红底（暗）',
      color: crimsonTintDark,
    ),
    RegisteredColorTokenEntry(
      index: 34,
      hex: '#2A1615',
      tokenName: 'surface.selectedXuanDark',
      nameZh: '宣纸夜读选中朱漆深底（暗）',
      color: selectedXuanDark,
    ),
    RegisteredColorTokenEntry(
      index: 35,
      hex: '#2B1412',
      tokenName: 'surface.selectedCoralDark',
      nameZh: '选中态珊瑚深底（暗）',
      color: selectedCoralDark,
    ),
    RegisteredColorTokenEntry(
      index: 36,
      hex: '#2C2C2E',
      tokenName: 'surface.insetSecondaryDark',
      nameZh: '二级内嵌槽表面（暗）',
      color: insetSecondaryDark,
    ),
    RegisteredColorTokenEntry(
      index: 37,
      hex: '#2C2C30',
      tokenName: 'surface.keypadKeyDark',
      nameZh: '记账键盘按键底（暗）',
      color: keypadKeyDark,
    ),
    RegisteredColorTokenEntry(
      index: 38,
      hex: '#2DD4BF',
      tokenName: 'semantic.successTealDark',
      nameZh: '系统达成青绿（暗）',
      color: successTealDark,
    ),
    RegisteredColorTokenEntry(
      index: 39,
      hex: '#2E2514',
      tokenName: 'hero.obsidianStop1',
      nameZh: '深海黑金总览渐变暗金铜色标 1',
      color: obsidianStop1,
    ),
    RegisteredColorTokenEntry(
      index: 40,
      hex: '#334155',
      tokenName: 'text.secondarySlateLight',
      nameZh: '次级正文石板灰（亮）',
      color: secondarySlateLight,
    ),
    RegisteredColorTokenEntry(
      index: 41,
      hex: '#34D364',
      tokenName: 'finance.emeraldDark',
      nameZh: '财务翡翠绿（暗）',
      color: emeraldDark,
    ),
    RegisteredColorTokenEntry(
      index: 42,
      hex: '#34D399',
      tokenName: 'brand.emeraldThemeDark',
      nameZh: '翡翠经典主翠绿（暗）',
      color: brandEmeraldDark,
    ),
    RegisteredColorTokenEntry(
      index: 43,
      hex: '#3A1514',
      tokenName: 'hero.xuanStop1Dark',
      nameZh: '宣纸总览渐变松烟漆底色标 1',
      color: xuanStop1Dark,
    ),
    RegisteredColorTokenEntry(
      index: 44,
      hex: '#3B0B07',
      tokenName: 'hero.coralStop1Dark',
      nameZh: '多彩总览渐变色标 1（暗）',
      color: coralStop1Dark,
    ),
    RegisteredColorTokenEntry(
      index: 45,
      hex: '#3E342B',
      tokenName: 'text.xuanSecondaryInkLight',
      nameZh: '宣纸古褐次级正文墨色（亮）',
      color: xuanSecondaryInkLight,
    ),
    RegisteredColorTokenEntry(
      index: 46,
      hex: '#4338CA',
      tokenName: 'semantic.orderIndigoLight',
      nameZh: '报销借贷靛蓝（亮）',
      color: orderIndigoLight,
    ),
    RegisteredColorTokenEntry(
      index: 47,
      hex: '#475569',
      tokenName: 'text.mutedSlateLight',
      nameZh: '辅助说明石墨灰（亮）',
      color: mutedSlateLight,
    ),
    RegisteredColorTokenEntry(
      index: 48,
      hex: '#4E1516',
      tokenName: 'hero.xuanStop2Dark',
      nameZh: '宣纸总览渐变深朱漆色标 2（暗）',
      color: xuanStop2Dark,
    ),
    RegisteredColorTokenEntry(
      index: 49,
      hex: '#4E4337',
      tokenName: 'text.xuanMutedInkLight',
      nameZh: '宣纸老茶褐辅助说明墨色（亮）',
      color: xuanMutedInkLight,
    ),
    RegisteredColorTokenEntry(
      index: 50,
      hex: '#526071',
      tokenName: 'text.captionCoolGrayLight',
      nameZh: '毛玻璃次级冷灰（亮）',
      color: captionCoolGrayLight,
    ),
    RegisteredColorTokenEntry(
      index: 51,
      hex: '#574B3E',
      tokenName: 'text.xuanPlaceholderInkLight',
      nameZh: '宣纸次级占位古墨（亮）',
      color: xuanPlaceholderInkLight,
    ),
    RegisteredColorTokenEntry(
      index: 52,
      hex: '#5C120B',
      tokenName: 'hero.coralStop2Dark',
      nameZh: '多彩总览渐变色标 2',
      color: coralStop2Dark,
    ),
    RegisteredColorTokenEntry(
      index: 53,
      hex: '#60A5FA',
      tokenName: 'brand.focusBlueDark',
      nameZh: '焦点交互主蓝（暗）',
      color: focusBlueDark,
    ),
    RegisteredColorTokenEntry(
      index: 54,
      hex: '#6E160E',
      tokenName: 'hero.coralStop3Dark',
      nameZh: '多彩总览渐变色标 3（暗）',
      color: coralStop3Dark,
    ),
    RegisteredColorTokenEntry(
      index: 55,
      hex: '#6E1D1E',
      tokenName: 'hero.xuanStop3',
      nameZh: '宣纸总览渐变朱砂深印色标 3',
      color: xuanStop3,
    ),
    RegisteredColorTokenEntry(
      index: 56,
      hex: '#785600',
      tokenName: 'brand.antiqueGoldLight',
      nameZh: '深海黑金日间古铜雅金（亮）',
      color: brandAntiqueGoldLight,
    ),
    RegisteredColorTokenEntry(
      index: 57,
      hex: '#7A1E1F',
      tokenName: 'brand.xuanPressedCinnabar',
      nameZh: '宣纸朱印按压深红',
      color: xuanPressedCinnabar,
    ),
    RegisteredColorTokenEntry(
      index: 58,
      hex: '#7D2AE8',
      tokenName: 'finance.transferPurpleLight',
      nameZh: '内部流转紫（亮）',
      color: transferPurpleLight,
    ),
    RegisteredColorTokenEntry(
      index: 59,
      hex: '#818CF8',
      tokenName: 'semantic.orderIndigoDark',
      nameZh: '报销借贷靛蓝（暗）',
      color: orderIndigoDark,
    ),
    RegisteredColorTokenEntry(
      index: 60,
      hex: '#8F1F15',
      tokenName: 'hero.coralStop4',
      nameZh: '多彩总览渐变与按压珊瑚红',
      color: coralStop4,
    ),
    RegisteredColorTokenEntry(
      index: 61,
      hex: '#991B1B',
      tokenName: 'semantic.dangerCrimsonLight',
      nameZh: '高危警示深绯红（亮）',
      color: dangerCrimsonLight,
    ),
    RegisteredColorTokenEntry(
      index: 62,
      hex: '#9A5200',
      tokenName: 'semantic.pendingAmberLight',
      nameZh: '待核对深琥珀（亮）',
      color: pendingAmberLight,
    ),
    RegisteredColorTokenEntry(
      index: 63,
      hex: '#9E2318',
      tokenName: 'hero.coralStop5Dark',
      nameZh: '多彩总览渐变色标 5（暗）',
      color: coralStop5Dark,
    ),
    RegisteredColorTokenEntry(
      index: 64,
      hex: '#9E2A2B',
      tokenName: 'brand.xuanCinnabarLight',
      nameZh: '宣纸墨韵朱砂印泥主红（亮）',
      color: brandXuanCinnabarLight,
    ),
    RegisteredColorTokenEntry(
      index: 65,
      hex: '#A1A1AA',
      tokenName: 'text.mutedZincDark',
      nameZh: '辅助说明银灰（暗）',
      color: mutedZincDark,
    ),
    RegisteredColorTokenEntry(
      index: 66,
      hex: '#A1A7B3',
      tokenName: 'text.captionCoolGrayDark',
      nameZh: '次级元数据冷银（暗）',
      color: captionCoolGrayDark,
    ),
    RegisteredColorTokenEntry(
      index: 67,
      hex: '#B82C1F',
      tokenName: 'brand.coralLight',
      nameZh: '好记多彩书脊珊瑚主红（亮）',
      color: brandCoralLight,
    ),
    RegisteredColorTokenEntry(
      index: 68,
      hex: '#C4D7CE',
      tokenName: 'border.emeraldInputLight',
      nameZh: '翡翠青瓷输入框标准描边（亮）',
      color: emeraldInputBorderLight,
    ),
    RegisteredColorTokenEntry(
      index: 69,
      hex: '#C91F16',
      tokenName: 'finance.vermilionRedLight',
      nameZh: '财务朱砂红（亮）',
      color: vermilionRedLight,
    ),
    RegisteredColorTokenEntry(
      index: 70,
      hex: '#CBD5E1',
      tokenName: 'border.inputSlateLight',
      nameZh: '输入框标准描边（亮）',
      color: inputSlateLight,
    ),
    RegisteredColorTokenEntry(
      index: 71,
      hex: '#CFC8B8',
      tokenName: 'border.obsidianInputLight',
      nameZh: '黑金香槟输入框标准描边（亮）',
      color: obsidianInputBorderLight,
    ),
    RegisteredColorTokenEntry(
      index: 72,
      hex: '#D08BFF',
      tokenName: 'finance.transferPurpleDark',
      nameZh: '内部流转紫（暗）',
      color: transferPurpleDark,
    ),
    RegisteredColorTokenEntry(
      index: 73,
      hex: '#D4AF37',
      tokenName: 'brand.metallicGoldDark',
      nameZh: '深海黑金私行鎏金主色（暗）',
      color: brandMetallicGoldDark,
    ),
    RegisteredColorTokenEntry(
      index: 74,
      hex: '#D5CCC2',
      tokenName: 'border.coralInputLight',
      nameZh: '多彩暖褐输入框标准描边（亮）',
      color: coralInputBorderLight,
    ),
    RegisteredColorTokenEntry(
      index: 75,
      hex: '#D8CBB3',
      tokenName: 'border.xuanInputLight',
      nameZh: '宣纸良楮输入框描边（亮）',
      color: xuanInputBorderLight,
    ),
    RegisteredColorTokenEntry(
      index: 76,
      hex: '#DCEAE3',
      tokenName: 'border.emeraldDividerLight',
      nameZh: '翡翠青瓷分隔线与次键底（亮）',
      color: emeraldDividerLight,
    ),
    RegisteredColorTokenEntry(
      index: 77,
      hex: '#E2C04B',
      tokenName: 'brand.obsidianGoldPressedDark',
      nameZh: '深海黑金鎏金按压亮金（暗）',
      color: obsidianGoldPressedDark,
    ),
    RegisteredColorTokenEntry(
      index: 78,
      hex: '#E2D8C5',
      tokenName: 'border.xuanDividerLight',
      nameZh: '宣纸纤维分隔线与次键底（亮）',
      color: xuanDividerLight,
    ),
    RegisteredColorTokenEntry(
      index: 79,
      hex: '#E2E8F0',
      tokenName: 'border.cardDividerLight',
      nameZh: '卡片外框与分隔线（亮）',
      color: cardDividerLight,
    ),
    RegisteredColorTokenEntry(
      index: 80,
      hex: '#E4DFD4',
      tokenName: 'border.obsidianDividerLight',
      nameZh: '黑金香槟分隔线与次键底（亮）',
      color: obsidianDividerLight,
    ),
    RegisteredColorTokenEntry(
      index: 81,
      hex: '#E4EFEA',
      tokenName: 'surface.emeraldStudioBackdropLight',
      nameZh: '翡翠工作台与键盘青瓷底',
      color: emeraldStudioBackdropLight,
    ),
    RegisteredColorTokenEntry(
      index: 82,
      hex: '#E6DFD7',
      tokenName: 'border.coralDividerLight',
      nameZh: '多彩暖砂分隔线与次键底（亮）',
      color: coralDividerLight,
    ),
    RegisteredColorTokenEntry(
      index: 83,
      hex: '#E6EFEA',
      tokenName: 'surface.emeraldGlassWorstCaseLight',
      nameZh: '翡翠 93% 毛玻璃最坏合成底',
      color: emeraldGlassWorstCaseLight,
    ),
    RegisteredColorTokenEntry(
      index: 84,
      hex: '#E9E5DD',
      tokenName: 'surface.obsidianGlassWorstCaseLight',
      nameZh: '黑金日间 93% 毛玻璃最坏合成底',
      color: obsidianGlassWorstCaseLight,
    ),
    RegisteredColorTokenEntry(
      index: 85,
      hex: '#EAE1CF',
      tokenName: 'surface.xuanStudioBackdropLight',
      nameZh: '宣纸工作台与键盘桑皮底',
      color: xuanStudioBackdropLight,
    ),
    RegisteredColorTokenEntry(
      index: 86,
      hex: '#EAE6DD',
      tokenName: 'surface.obsidianStudioBackdropLight',
      nameZh: '黑金日间工作台与键盘铂金石底',
      color: obsidianStudioBackdropLight,
    ),
    RegisteredColorTokenEntry(
      index: 87,
      hex: '#EAEAEC',
      tokenName: 'surface.glassWorstCaseLight',
      nameZh: '亮色 93% 毛玻璃最坏合成底',
      color: glassWorstCaseLight,
    ),
    RegisteredColorTokenEntry(
      index: 88,
      hex: '#EAF3EE',
      tokenName: 'surface.emeraldInsetLight',
      nameZh: '翡翠二级内嵌浅青底（亮）',
      color: emeraldInsetLight,
    ),
    RegisteredColorTokenEntry(
      index: 89,
      hex: '#EBE4D6',
      tokenName: 'surface.xuanGlassWorstCaseLight',
      nameZh: '宣纸 93% 毛玻璃最坏合成底',
      color: xuanGlassWorstCaseLight,
    ),
    RegisteredColorTokenEntry(
      index: 90,
      hex: '#ECE7E2',
      tokenName: 'surface.coralGlassWorstCaseLight',
      nameZh: '多彩 93% 毛玻璃最坏合成暖底',
      color: coralGlassWorstCaseLight,
    ),
    RegisteredColorTokenEntry(
      index: 91,
      hex: '#ECEFF4',
      tokenName: 'surface.studioBackdropLight',
      nameZh: '工作台外围浅灰蓝底',
      color: studioBackdropLight,
    ),
    RegisteredColorTokenEntry(
      index: 92,
      hex: '#ECFDF5',
      tokenName: 'brand.emeraldTintLight',
      nameZh: '翡翠经典选中薄荷浅底（亮）',
      color: emeraldBrandTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 93,
      hex: '#EEF2FF',
      tokenName: 'semantic.indigoTintLight',
      nameZh: '报销借贷靛蓝浅底（亮）',
      color: indigoTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 94,
      hex: '#EFE9E3',
      tokenName: 'surface.coralStudioBackdropLight',
      nameZh: '多彩工作台与键盘暖石底',
      color: coralStudioBackdropLight,
    ),
    RegisteredColorTokenEntry(
      index: 95,
      hex: '#EFF6F3',
      tokenName: 'surface.emeraldCanvasLight',
      nameZh: '翡翠经典分组主画布浅青底（亮）',
      color: emeraldCanvasLight,
    ),
    RegisteredColorTokenEntry(
      index: 96,
      hex: '#F0EDE6',
      tokenName: 'surface.obsidianInsetLight',
      nameZh: '黑金日间二级内嵌香槟底（亮）',
      color: obsidianInsetLight,
    ),
    RegisteredColorTokenEntry(
      index: 97,
      hex: '#F0F7FF',
      tokenName: 'brand.focusBlueTintLight',
      nameZh: '焦点蓝选中浅底（亮）',
      color: focusBlueTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 98,
      hex: '#F0FDFA',
      tokenName: 'semantic.tealTintLight',
      nameZh: '达成青绿语义浅底（亮）',
      color: tealTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 99,
      hex: '#F1F5F9',
      tokenName: 'surface.insetSlateLight',
      nameZh: '二级内嵌浅石板底（亮）',
      color: insetSlateLight,
    ),
    RegisteredColorTokenEntry(
      index: 100,
      hex: '#F28B82',
      tokenName: 'brand.xuanCinnabarDark',
      nameZh: '宣纸夜读朱砂亮红（暗）',
      color: brandXuanCinnabarDark,
    ),
    RegisteredColorTokenEntry(
      index: 101,
      hex: '#F2ECE1',
      tokenName: 'surface.xuanInsetLight',
      nameZh: '宣纸二级内嵌温润槽底（亮）',
      color: xuanInsetLight,
    ),
    RegisteredColorTokenEntry(
      index: 102,
      hex: '#F2F2F7',
      tokenName: 'surface.groupedCanvasLight',
      nameZh: '分组主画布浅灰底（亮）',
      color: groupedCanvasLight,
    ),
    RegisteredColorTokenEntry(
      index: 103,
      hex: '#F3EDE0',
      tokenName: 'surface.xuanCanvasLight',
      nameZh: '宣纸墨韵分组主画布古法宣纸（亮）',
      color: xuanCanvasLight,
    ),
    RegisteredColorTokenEntry(
      index: 104,
      hex: '#F3FAF6',
      tokenName: 'surface.emeraldSubtleRowLight',
      nameZh: '翡翠斑马纹极浅薄荷白',
      color: emeraldSubtleRowLight,
    ),
    RegisteredColorTokenEntry(
      index: 105,
      hex: '#F4F2ED',
      tokenName: 'surface.obsidianCanvasLight',
      nameZh: '深海黑金日间分组主画布香槟白（亮）',
      color: obsidianCanvasLight,
    ),
    RegisteredColorTokenEntry(
      index: 106,
      hex: '#F5D061',
      tokenName: 'brand.obsidianOnSolidGoldLight',
      nameZh: '深海黑金日间黑卡按钮亮金字',
      color: obsidianOnSolidGoldLight,
    ),
    RegisteredColorTokenEntry(
      index: 107,
      hex: '#F5F0EB',
      tokenName: 'surface.coralInsetLight',
      nameZh: '多彩二级内嵌暖纸底（亮）',
      color: coralInsetLight,
    ),
    RegisteredColorTokenEntry(
      index: 108,
      hex: '#F5F5F7',
      tokenName: 'text.primaryOffWhiteDark',
      nameZh: '一级正文柔白（暗）',
      color: primaryOffWhiteDark,
    ),
    RegisteredColorTokenEntry(
      index: 109,
      hex: '#F7F3EF',
      tokenName: 'surface.coralCanvasLight',
      nameZh: '好记多彩分组主画布暖白账纸（亮）',
      color: coralCanvasLight,
    ),
    RegisteredColorTokenEntry(
      index: 110,
      hex: '#F7FCFA',
      tokenName: 'surface.emeraldSheetNeutralLight',
      nameZh: '翡翠浮层与顶栏清润白（亮）',
      color: emeraldSheetNeutralLight,
    ),
    RegisteredColorTokenEntry(
      index: 111,
      hex: '#F8F6F1',
      tokenName: 'surface.obsidianSubtleRowLight',
      nameZh: '黑金日间斑马纹极浅铂金白',
      color: obsidianSubtleRowLight,
    ),
    RegisteredColorTokenEntry(
      index: 112,
      hex: '#F8FAFC',
      tokenName: 'surface.subtleRowLight',
      nameZh: '斑马纹极浅石板白',
      color: subtleRowLight,
    ),
    RegisteredColorTokenEntry(
      index: 113,
      hex: '#F9F9FB',
      tokenName: 'surface.sheetNeutralLight',
      nameZh: '浮层与抽屉中性白（亮）',
      color: sheetNeutralLight,
    ),
    RegisteredColorTokenEntry(
      index: 114,
      hex: '#FAF7F0',
      tokenName: 'surface.xuanSheetNeutralLight',
      nameZh: '宣纸浮层与斑马纹熟宣暖白（亮）',
      color: xuanSheetNeutralLight,
    ),
    RegisteredColorTokenEntry(
      index: 115,
      hex: '#FAF7F4',
      tokenName: 'surface.coralSubtleRowLight',
      nameZh: '多彩斑马纹极浅暖纸白',
      color: coralSubtleRowLight,
    ),
    RegisteredColorTokenEntry(
      index: 116,
      hex: '#FAF8F4',
      tokenName: 'surface.obsidianSheetNeutralLight',
      nameZh: '黑金日间浮层与顶栏铂金白（亮）',
      color: obsidianSheetNeutralLight,
    ),
    RegisteredColorTokenEntry(
      index: 117,
      hex: '#FBF0ED',
      tokenName: 'brand.xuanTintLight',
      nameZh: '宣纸朱印选中浅底（亮）',
      color: xuanBrandTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 118,
      hex: '#FBF5E4',
      tokenName: 'brand.obsidianGoldTintLight',
      nameZh: '深海黑金日间选中香槟金浅底（亮）',
      color: obsidianGoldTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 119,
      hex: '#FCA5A5',
      tokenName: 'semantic.dangerCrimsonDark',
      nameZh: '高危警示浅绯红（暗）',
      color: dangerCrimsonDark,
    ),
    RegisteredColorTokenEntry(
      index: 120,
      hex: '#FCF9F6',
      tokenName: 'surface.coralSheetNeutralLight',
      nameZh: '多彩浮层与顶栏羊皮暖白（亮）',
      color: coralSheetNeutralLight,
    ),
    RegisteredColorTokenEntry(
      index: 121,
      hex: '#FEF2F2',
      tokenName: 'semantic.crimsonTintLight',
      nameZh: '高危警示绯红浅底（亮）',
      color: crimsonTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 122,
      hex: '#FF6961',
      tokenName: 'finance.coralRedDark',
      nameZh: '财务珊瑚红（暗）',
      color: coralRedDark,
    ),
    RegisteredColorTokenEntry(
      index: 123,
      hex: '#FF8577',
      tokenName: 'brand.coralDark',
      nameZh: '好记多彩书脊珊瑚主红（暗）',
      color: brandCoralDark,
    ),
    RegisteredColorTokenEntry(
      index: 124,
      hex: '#FFB340',
      tokenName: 'semantic.pendingAmberDark',
      nameZh: '待核对亮琥珀（暗）',
      color: pendingAmberDark,
    ),
    RegisteredColorTokenEntry(
      index: 125,
      hex: '#FFF1EE',
      tokenName: 'brand.coralTintLight',
      nameZh: '好记多彩选中浅珊瑚底（亮）',
      color: coralBrandTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 126,
      hex: '#FFFBEB',
      tokenName: 'semantic.amberTintLight',
      nameZh: '待核对琥珀浅底（亮）',
      color: amberTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 127,
      hex: '#FFFEFA',
      tokenName: 'surface.xuanCardPrimaryLight',
      nameZh: '宣纸一级卡片象牙宣白（亮）',
      color: xuanCardPrimaryLight,
    ),
    RegisteredColorTokenEntry(
      index: 128,
      hex: '#FFFFFF',
      tokenName: 'surface.cardPrimaryLight',
      nameZh: '一级卡片纯白主表面（亮）',
      color: cardPrimaryLight,
    ),
  ];
}
/// W3C WCAG 2.1 sRGB 对比度与 注册白名单核验引擎（对齐《卷 A-02 §3.1》`0.04045` 精确阈值）。
@immutable
class WcagColorAudit {
  const WcagColorAudit({
    this.contrastFloor = minimumSystemContrastFloor,
  });

  /// 全系统配对表面对比度实测硬底线（OLED 暗色最坏达 `4.94 : 1`，全量高于 WCAG AA `4.50 : 1`）。
  static const double minimumSystemContrastFloor = 4.94;
  static const double wcagAaStandardFloor = 4.50;

  final double contrastFloor;

  static int _channel8Bit(double component) =>
      (component * 255.0).round().clamp(0, 255);

  /// 将 `Color` 归一化为大写 6 位 `#RRGGBB` 字符串。
  String normalizeColorToHex6(Color color) {
    final int r = _channel8Bit(color.r);
    final int g = _channel8Bit(color.g);
    final int b = _channel8Bit(color.b);
    return '#${_toHex2(r)}${_toHex2(g)}${_toHex2(b)}';
  }

  /// 将 RGB 三通道整数归一化为大写 `#RRGGBB`。
  String rgbToHex6(int r, int g, int b) {
    return '#${_toHex2(r.clamp(0, 255))}${_toHex2(g.clamp(0, 255))}${_toHex2(b.clamp(0, 255))}';
  }

  /// 校验 `Color` 的基色是否登记在 注册白名单内。
  bool isRegisteredColor(Color color) =>
      kRegisteredHexWhitelist.contains(normalizeColorToHex6(color));

  /// W3C WCAG 2.1 sRGB 单通道伽马线性化（阈值 `0.04045`）。
  double srgbChannelToLinear(int channel8Bit) {
    final double c = channel8Bit.clamp(0, 255) / 255.0;
    if (c <= 0.04045) {
      return c / 12.92;
    }
    return math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  /// 计算不透明颜色的 W3C 相对亮度 $L \in [0, 1]$。
  double computeRelativeLuminance(Color color) {
    final double r = srgbChannelToLinear(_channel8Bit(color.r));
    final double g = srgbChannelToLinear(_channel8Bit(color.g));
    final double b = srgbChannelToLinear(_channel8Bit(color.b));
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  /// 将可能带透明度的前景色在给定不透明背景色上做真 RGBA Alpha 合成。
  Color compositeOverOpaque({
    required Color foreground,
    required Color opaqueBackground,
  }) {
    final double alpha = foreground.a.clamp(0.0, 1.0);
    if (alpha >= 0.9999) {
      return foreground;
    }
    final int r = ((foreground.r * alpha + opaqueBackground.r * (1.0 - alpha)) *
            255.0)
        .round()
        .clamp(0, 255);
    final int g = ((foreground.g * alpha + opaqueBackground.g * (1.0 - alpha)) *
            255.0)
        .round()
        .clamp(0, 255);
    final int b = ((foreground.b * alpha + opaqueBackground.b * (1.0 - alpha)) *
            255.0)
        .round()
        .clamp(0, 255);
    return Color.fromARGB(255, r, g, b);
  }

  /// 计算前景色在背景色上的精确 W3C WCAG 2.1 对比度 $(L_1 + 0.05) / (L_2 + 0.05)$。
  double computeContrastRatio({
    required Color foreground,
    required Color background,
  }) {
    final Color effectiveFg = compositeOverOpaque(
      foreground: foreground,
      opaqueBackground: background,
    );
    final double lum1 = computeRelativeLuminance(effectiveFg);
    final double lum2 = computeRelativeLuminance(background);
    final double lighter = math.max(lum1, lum2);
    final double darker = math.min(lum1, lum2);
    return (lighter + 0.05) / (darker + 0.05);
  }

  bool passesSystemFloor({
    required Color foreground,
    required Color background,
  }) =>
      computeContrastRatio(foreground: foreground, background: background) >=
      contrastFloor;

  static String _toHex2(int byteVal) =>
      byteVal.toRadixString(16).padLeft(2, '0').toUpperCase();
}

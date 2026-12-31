import 'dart:math' as math;
import 'dart:ui';

import 'package:meta/meta.dart';

/// 注册色彩白名单元数据条目（覆盖深海经典 58 基准色 + 好记多彩 / 翡翠经典两套官网同源官方主题令牌，共 90 色）。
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

/// 好记生产设计系统唯一法定 90 色注册白名单常量集合（`REGISTERED_HEX_WHITELIST`）。
///
/// 【工程约束 / 防误报】`lib/` 全仓任何源码禁止出现不在此注册白名单集合内的硬编码色值或 `Colors.*` 野生色，
/// 由 `G-M1-01` CI 静态源码扫描与运行时 24 套主题矩阵（3 品牌主题 × 4 财务色觉模式 × 明暗双极）对比度门禁双重强校。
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
  '#157330', // 19 finance.emeraldLight
  '#181832', // 20 semantic.indigoTintDark
  '#1B3B7B', // 21 hero.navyStop5Light
  '#1C1C1E', // 22 surface.cardPrimaryDark
  '#1E232B', // 23 border.subtleDark
  '#1E293B', // 24 text.slateInkLight
  '#1F3F85', // 25 hero.navyStop6Light
  '#241A08', // 26 semantic.amberTintDark
  '#27272A', // 27 surface.disabledZincDark
  '#281114', // 28 semantic.crimsonTintDark
  '#2B1412', // 29 surface.selectedCoralDark
  '#2C2C2E', // 30 surface.insetSecondaryDark
  '#2C2C30', // 31 surface.keypadKeyDark
  '#2DD4BF', // 32 semantic.successTealDark
  '#334155', // 33 text.secondarySlateLight
  '#34D364', // 34 finance.emeraldDark
  '#34D399', // 35 brand.emeraldThemeDark
  '#3B0B07', // 36 hero.coralStop1Dark
  '#4338CA', // 37 semantic.orderIndigoLight
  '#475569', // 38 text.mutedSlateLight
  '#526071', // 39 text.captionCoolGrayLight
  '#5C120B', // 40 hero.coralStop2Dark
  '#60A5FA', // 41 brand.focusBlueDark
  '#6E160E', // 42 hero.coralStop3Dark
  '#7D2AE8', // 43 finance.transferPurpleLight
  '#818CF8', // 44 semantic.orderIndigoDark
  '#8F1F15', // 45 hero.coralStop4
  '#991B1B', // 46 semantic.dangerCrimsonLight
  '#9A5200', // 47 semantic.pendingAmberLight
  '#9E2318', // 48 hero.coralStop5Dark
  '#A1A1AA', // 49 text.mutedZincDark
  '#A1A7B3', // 50 text.captionCoolGrayDark
  '#B82C1F', // 51 brand.coralLight
  '#C4D7CE', // 52 border.emeraldInputLight
  '#C91F16', // 53 finance.vermilionRedLight
  '#CBD5E1', // 54 border.inputSlateLight
  '#D08BFF', // 55 finance.transferPurpleDark
  '#D5CCC2', // 56 border.coralInputLight
  '#DCEAE3', // 57 border.emeraldDividerLight
  '#E2E8F0', // 58 border.cardDividerLight
  '#E4EFEA', // 59 surface.emeraldStudioBackdropLight
  '#E6DFD7', // 60 border.coralDividerLight
  '#E6EFEA', // 61 surface.emeraldGlassWorstCaseLight
  '#EAEAEC', // 62 surface.glassWorstCaseLight
  '#EAF3EE', // 63 surface.emeraldInsetLight
  '#ECE7E2', // 64 surface.coralGlassWorstCaseLight
  '#ECEFF4', // 65 surface.studioBackdropLight
  '#ECFDF5', // 66 brand.emeraldTintLight
  '#EEF2FF', // 67 semantic.indigoTintLight
  '#EFE9E3', // 68 surface.coralStudioBackdropLight
  '#EFF6F3', // 69 surface.emeraldCanvasLight
  '#F0F7FF', // 70 brand.focusBlueTintLight
  '#F0FDFA', // 71 semantic.tealTintLight
  '#F1F5F9', // 72 surface.insetSlateLight
  '#F2F2F7', // 73 surface.groupedCanvasLight
  '#F3FAF6', // 74 surface.emeraldSubtleRowLight
  '#F5F0EB', // 75 surface.coralInsetLight
  '#F5F5F7', // 76 text.primaryOffWhiteDark
  '#F7F3EF', // 77 surface.coralCanvasLight
  '#F7FCFA', // 78 surface.emeraldSheetNeutralLight
  '#F8FAFC', // 79 surface.subtleRowLight
  '#F9F9FB', // 80 surface.sheetNeutralLight
  '#FAF7F4', // 81 surface.coralSubtleRowLight
  '#FCA5A5', // 82 semantic.dangerCrimsonDark
  '#FCF9F6', // 83 surface.coralSheetNeutralLight
  '#FEF2F2', // 84 semantic.crimsonTintLight
  '#FF6961', // 85 finance.coralRedDark
  '#FF8577', // 86 brand.coralDark
  '#FFB340', // 87 semantic.pendingAmberDark
  '#FFF1EE', // 88 brand.coralTintLight
  '#FFFBEB', // 89 semantic.amberTintLight
  '#FFFFFF', // 90 surface.cardPrimaryLight
};

/// 全部 90 项强类型常量色彩令牌。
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
  static const Color emeraldLight = Color(0xFF157330); // #19
  static const Color indigoTintDark = Color(0xFF181832); // #20
  static const Color navyStop5Light = Color(0xFF1B3B7B); // #21
  static const Color cardPrimaryDark = Color(0xFF1C1C1E); // #22
  static const Color borderSubtleDark = Color(0xFF1E232B); // #23
  static const Color slateInkLight = Color(0xFF1E293B); // #24
  static const Color navyStop6Light = Color(0xFF1F3F85); // #25
  static const Color amberTintDark = Color(0xFF241A08); // #26
  static const Color disabledZincDark = Color(0xFF27272A); // #27
  static const Color crimsonTintDark = Color(0xFF281114); // #28
  static const Color selectedCoralDark = Color(0xFF2B1412); // #29
  static const Color insetSecondaryDark = Color(0xFF2C2C2E); // #30
  static const Color keypadKeyDark = Color(0xFF2C2C30); // #31
  static const Color successTealDark = Color(0xFF2DD4BF); // #32
  static const Color secondarySlateLight = Color(0xFF334155); // #33
  static const Color emeraldDark = Color(0xFF34D364); // #34
  static const Color brandEmeraldDark = Color(0xFF34D399); // #35
  static const Color coralStop1Dark = Color(0xFF3B0B07); // #36
  static const Color orderIndigoLight = Color(0xFF4338CA); // #37
  static const Color mutedSlateLight = Color(0xFF475569); // #38
  static const Color captionCoolGrayLight = Color(0xFF526071); // #39
  static const Color coralStop2Dark = Color(0xFF5C120B); // #40
  static const Color focusBlueDark = Color(0xFF60A5FA); // #41
  static const Color coralStop3Dark = Color(0xFF6E160E); // #42
  static const Color transferPurpleLight = Color(0xFF7D2AE8); // #43
  static const Color orderIndigoDark = Color(0xFF818CF8); // #44
  static const Color coralStop4 = Color(0xFF8F1F15); // #45
  static const Color dangerCrimsonLight = Color(0xFF991B1B); // #46
  static const Color pendingAmberLight = Color(0xFF9A5200); // #47
  static const Color coralStop5Dark = Color(0xFF9E2318); // #48
  static const Color mutedZincDark = Color(0xFFA1A1AA); // #49
  static const Color captionCoolGrayDark = Color(0xFFA1A7B3); // #50
  static const Color brandCoralLight = Color(0xFFB82C1F); // #51
  static const Color emeraldInputBorderLight = Color(0xFFC4D7CE); // #52
  static const Color vermilionRedLight = Color(0xFFC91F16); // #53
  static const Color inputSlateLight = Color(0xFFCBD5E1); // #54
  static const Color transferPurpleDark = Color(0xFFD08BFF); // #55
  static const Color coralInputBorderLight = Color(0xFFD5CCC2); // #56
  static const Color emeraldDividerLight = Color(0xFFDCEAE3); // #57
  static const Color cardDividerLight = Color(0xFFE2E8F0); // #58
  static const Color emeraldStudioBackdropLight = Color(0xFFE4EFEA); // #59
  static const Color coralDividerLight = Color(0xFFE6DFD7); // #60
  static const Color emeraldGlassWorstCaseLight = Color(0xFFE6EFEA); // #61
  static const Color glassWorstCaseLight = Color(0xFFEAEAEC); // #62
  static const Color emeraldInsetLight = Color(0xFFEAF3EE); // #63
  static const Color coralGlassWorstCaseLight = Color(0xFFECE7E2); // #64
  static const Color studioBackdropLight = Color(0xFFECEFF4); // #65
  static const Color emeraldBrandTintLight = Color(0xFFECFDF5); // #66
  static const Color indigoTintLight = Color(0xFFEEF2FF); // #67
  static const Color coralStudioBackdropLight = Color(0xFFEFE9E3); // #68
  static const Color emeraldCanvasLight = Color(0xFFEFF6F3); // #69
  static const Color focusBlueTintLight = Color(0xFFF0F7FF); // #70
  static const Color tealTintLight = Color(0xFFF0FDFA); // #71
  static const Color insetSlateLight = Color(0xFFF1F5F9); // #72
  static const Color groupedCanvasLight = Color(0xFFF2F2F7); // #73
  static const Color emeraldSubtleRowLight = Color(0xFFF3FAF6); // #74
  static const Color coralInsetLight = Color(0xFFF5F0EB); // #75
  static const Color primaryOffWhiteDark = Color(0xFFF5F5F7); // #76
  static const Color coralCanvasLight = Color(0xFFF7F3EF); // #77
  static const Color emeraldSheetNeutralLight = Color(0xFFF7FCFA); // #78
  static const Color subtleRowLight = Color(0xFFF8FAFC); // #79
  static const Color sheetNeutralLight = Color(0xFFF9F9FB); // #80
  static const Color coralSubtleRowLight = Color(0xFFFAF7F4); // #81
  static const Color dangerCrimsonDark = Color(0xFFFCA5A5); // #82
  static const Color coralSheetNeutralLight = Color(0xFFFCF9F6); // #83
  static const Color crimsonTintLight = Color(0xFFFEF2F2); // #84
  static const Color coralRedDark = Color(0xFFFF6961); // #85
  static const Color brandCoralDark = Color(0xFFFF8577); // #86
  static const Color pendingAmberDark = Color(0xFFFFB340); // #87
  static const Color coralBrandTintLight = Color(0xFFFFF1EE); // #88
  static const Color amberTintLight = Color(0xFFFFFBEB); // #89
  static const Color cardPrimaryLight = Color(0xFFFFFFFF); // #90

  /// 90 项完整有序注册表（`#1..#90`）。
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
      hex: '#157330',
      tokenName: 'finance.emeraldLight',
      nameZh: '财务翡翠绿（亮）',
      color: emeraldLight,
    ),
    RegisteredColorTokenEntry(
      index: 20,
      hex: '#181832',
      tokenName: 'semantic.indigoTintDark',
      nameZh: '单据靛蓝语义底（暗）',
      color: indigoTintDark,
    ),
    RegisteredColorTokenEntry(
      index: 21,
      hex: '#1B3B7B',
      tokenName: 'hero.navyStop5Light',
      nameZh: '亮色总览渐变色标 5',
      color: navyStop5Light,
    ),
    RegisteredColorTokenEntry(
      index: 22,
      hex: '#1C1C1E',
      tokenName: 'surface.cardPrimaryDark',
      nameZh: '一级卡片主表面（暗）',
      color: cardPrimaryDark,
    ),
    RegisteredColorTokenEntry(
      index: 23,
      hex: '#1E232B',
      tokenName: 'border.subtleDark',
      nameZh: '卡片细描边灰蓝（暗）',
      color: borderSubtleDark,
    ),
    RegisteredColorTokenEntry(
      index: 24,
      hex: '#1E293B',
      tokenName: 'text.slateInkLight',
      nameZh: '编辑态深石板墨色（亮）',
      color: slateInkLight,
    ),
    RegisteredColorTokenEntry(
      index: 25,
      hex: '#1F3F85',
      tokenName: 'hero.navyStop6Light',
      nameZh: '亮色总览渐变色标 6',
      color: navyStop6Light,
    ),
    RegisteredColorTokenEntry(
      index: 26,
      hex: '#241A08',
      tokenName: 'semantic.amberTintDark',
      nameZh: '待核对琥珀语义底（暗）',
      color: amberTintDark,
    ),
    RegisteredColorTokenEntry(
      index: 27,
      hex: '#27272A',
      tokenName: 'surface.disabledZincDark',
      nameZh: '禁用与次级槽底（暗）',
      color: disabledZincDark,
    ),
    RegisteredColorTokenEntry(
      index: 28,
      hex: '#281114',
      tokenName: 'semantic.crimsonTintDark',
      nameZh: '高危警示绯红底（暗）',
      color: crimsonTintDark,
    ),
    RegisteredColorTokenEntry(
      index: 29,
      hex: '#2B1412',
      tokenName: 'surface.selectedCoralDark',
      nameZh: '选中态珊瑚深底（暗）',
      color: selectedCoralDark,
    ),
    RegisteredColorTokenEntry(
      index: 30,
      hex: '#2C2C2E',
      tokenName: 'surface.insetSecondaryDark',
      nameZh: '二级内嵌槽表面（暗）',
      color: insetSecondaryDark,
    ),
    RegisteredColorTokenEntry(
      index: 31,
      hex: '#2C2C30',
      tokenName: 'surface.keypadKeyDark',
      nameZh: '记账键盘按键底（暗）',
      color: keypadKeyDark,
    ),
    RegisteredColorTokenEntry(
      index: 32,
      hex: '#2DD4BF',
      tokenName: 'semantic.successTealDark',
      nameZh: '系统达成青绿（暗）',
      color: successTealDark,
    ),
    RegisteredColorTokenEntry(
      index: 33,
      hex: '#334155',
      tokenName: 'text.secondarySlateLight',
      nameZh: '次级正文石板灰（亮）',
      color: secondarySlateLight,
    ),
    RegisteredColorTokenEntry(
      index: 34,
      hex: '#34D364',
      tokenName: 'finance.emeraldDark',
      nameZh: '财务翡翠绿（暗）',
      color: emeraldDark,
    ),
    RegisteredColorTokenEntry(
      index: 35,
      hex: '#34D399',
      tokenName: 'brand.emeraldThemeDark',
      nameZh: '翡翠经典主翠绿（暗）',
      color: brandEmeraldDark,
    ),
    RegisteredColorTokenEntry(
      index: 36,
      hex: '#3B0B07',
      tokenName: 'hero.coralStop1Dark',
      nameZh: '多彩总览渐变色标 1（暗）',
      color: coralStop1Dark,
    ),
    RegisteredColorTokenEntry(
      index: 37,
      hex: '#4338CA',
      tokenName: 'semantic.orderIndigoLight',
      nameZh: '报销借贷靛蓝（亮）',
      color: orderIndigoLight,
    ),
    RegisteredColorTokenEntry(
      index: 38,
      hex: '#475569',
      tokenName: 'text.mutedSlateLight',
      nameZh: '辅助说明石墨灰（亮）',
      color: mutedSlateLight,
    ),
    RegisteredColorTokenEntry(
      index: 39,
      hex: '#526071',
      tokenName: 'text.captionCoolGrayLight',
      nameZh: '毛玻璃次级冷灰（亮）',
      color: captionCoolGrayLight,
    ),
    RegisteredColorTokenEntry(
      index: 40,
      hex: '#5C120B',
      tokenName: 'hero.coralStop2Dark',
      nameZh: '多彩总览渐变色标 2',
      color: coralStop2Dark,
    ),
    RegisteredColorTokenEntry(
      index: 41,
      hex: '#60A5FA',
      tokenName: 'brand.focusBlueDark',
      nameZh: '焦点交互主蓝（暗）',
      color: focusBlueDark,
    ),
    RegisteredColorTokenEntry(
      index: 42,
      hex: '#6E160E',
      tokenName: 'hero.coralStop3Dark',
      nameZh: '多彩总览渐变色标 3（暗）',
      color: coralStop3Dark,
    ),
    RegisteredColorTokenEntry(
      index: 43,
      hex: '#7D2AE8',
      tokenName: 'finance.transferPurpleLight',
      nameZh: '内部流转紫（亮）',
      color: transferPurpleLight,
    ),
    RegisteredColorTokenEntry(
      index: 44,
      hex: '#818CF8',
      tokenName: 'semantic.orderIndigoDark',
      nameZh: '报销借贷靛蓝（暗）',
      color: orderIndigoDark,
    ),
    RegisteredColorTokenEntry(
      index: 45,
      hex: '#8F1F15',
      tokenName: 'hero.coralStop4',
      nameZh: '多彩总览渐变与按压珊瑚红',
      color: coralStop4,
    ),
    RegisteredColorTokenEntry(
      index: 46,
      hex: '#991B1B',
      tokenName: 'semantic.dangerCrimsonLight',
      nameZh: '高危警示深绯红（亮）',
      color: dangerCrimsonLight,
    ),
    RegisteredColorTokenEntry(
      index: 47,
      hex: '#9A5200',
      tokenName: 'semantic.pendingAmberLight',
      nameZh: '待核对深琥珀（亮）',
      color: pendingAmberLight,
    ),
    RegisteredColorTokenEntry(
      index: 48,
      hex: '#9E2318',
      tokenName: 'hero.coralStop5Dark',
      nameZh: '多彩总览渐变色标 5（暗）',
      color: coralStop5Dark,
    ),
    RegisteredColorTokenEntry(
      index: 49,
      hex: '#A1A1AA',
      tokenName: 'text.mutedZincDark',
      nameZh: '辅助说明银灰（暗）',
      color: mutedZincDark,
    ),
    RegisteredColorTokenEntry(
      index: 50,
      hex: '#A1A7B3',
      tokenName: 'text.captionCoolGrayDark',
      nameZh: '次级元数据冷银（暗）',
      color: captionCoolGrayDark,
    ),
    RegisteredColorTokenEntry(
      index: 51,
      hex: '#B82C1F',
      tokenName: 'brand.coralLight',
      nameZh: '好记多彩书脊珊瑚主红（亮）',
      color: brandCoralLight,
    ),
    RegisteredColorTokenEntry(
      index: 52,
      hex: '#C4D7CE',
      tokenName: 'border.emeraldInputLight',
      nameZh: '翡翠青瓷输入框标准描边（亮）',
      color: emeraldInputBorderLight,
    ),
    RegisteredColorTokenEntry(
      index: 53,
      hex: '#C91F16',
      tokenName: 'finance.vermilionRedLight',
      nameZh: '财务朱砂红（亮）',
      color: vermilionRedLight,
    ),
    RegisteredColorTokenEntry(
      index: 54,
      hex: '#CBD5E1',
      tokenName: 'border.inputSlateLight',
      nameZh: '输入框标准描边（亮）',
      color: inputSlateLight,
    ),
    RegisteredColorTokenEntry(
      index: 55,
      hex: '#D08BFF',
      tokenName: 'finance.transferPurpleDark',
      nameZh: '内部流转紫（暗）',
      color: transferPurpleDark,
    ),
    RegisteredColorTokenEntry(
      index: 56,
      hex: '#D5CCC2',
      tokenName: 'border.coralInputLight',
      nameZh: '多彩暖褐输入框标准描边（亮）',
      color: coralInputBorderLight,
    ),
    RegisteredColorTokenEntry(
      index: 57,
      hex: '#DCEAE3',
      tokenName: 'border.emeraldDividerLight',
      nameZh: '翡翠青瓷分隔线与次键底（亮）',
      color: emeraldDividerLight,
    ),
    RegisteredColorTokenEntry(
      index: 58,
      hex: '#E2E8F0',
      tokenName: 'border.cardDividerLight',
      nameZh: '卡片外框与分隔线（亮）',
      color: cardDividerLight,
    ),
    RegisteredColorTokenEntry(
      index: 59,
      hex: '#E4EFEA',
      tokenName: 'surface.emeraldStudioBackdropLight',
      nameZh: '翡翠工作台与键盘青瓷底',
      color: emeraldStudioBackdropLight,
    ),
    RegisteredColorTokenEntry(
      index: 60,
      hex: '#E6DFD7',
      tokenName: 'border.coralDividerLight',
      nameZh: '多彩暖砂分隔线与次键底（亮）',
      color: coralDividerLight,
    ),
    RegisteredColorTokenEntry(
      index: 61,
      hex: '#E6EFEA',
      tokenName: 'surface.emeraldGlassWorstCaseLight',
      nameZh: '翡翠 93% 毛玻璃最坏合成底',
      color: emeraldGlassWorstCaseLight,
    ),
    RegisteredColorTokenEntry(
      index: 62,
      hex: '#EAEAEC',
      tokenName: 'surface.glassWorstCaseLight',
      nameZh: '亮色 93% 毛玻璃最坏合成底',
      color: glassWorstCaseLight,
    ),
    RegisteredColorTokenEntry(
      index: 63,
      hex: '#EAF3EE',
      tokenName: 'surface.emeraldInsetLight',
      nameZh: '翡翠二级内嵌浅青底（亮）',
      color: emeraldInsetLight,
    ),
    RegisteredColorTokenEntry(
      index: 64,
      hex: '#ECE7E2',
      tokenName: 'surface.coralGlassWorstCaseLight',
      nameZh: '多彩 93% 毛玻璃最坏合成暖底',
      color: coralGlassWorstCaseLight,
    ),
    RegisteredColorTokenEntry(
      index: 65,
      hex: '#ECEFF4',
      tokenName: 'surface.studioBackdropLight',
      nameZh: '工作台外围浅灰蓝底',
      color: studioBackdropLight,
    ),
    RegisteredColorTokenEntry(
      index: 66,
      hex: '#ECFDF5',
      tokenName: 'brand.emeraldTintLight',
      nameZh: '翡翠经典选中薄荷浅底（亮）',
      color: emeraldBrandTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 67,
      hex: '#EEF2FF',
      tokenName: 'semantic.indigoTintLight',
      nameZh: '报销借贷靛蓝浅底（亮）',
      color: indigoTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 68,
      hex: '#EFE9E3',
      tokenName: 'surface.coralStudioBackdropLight',
      nameZh: '多彩工作台与键盘暖石底',
      color: coralStudioBackdropLight,
    ),
    RegisteredColorTokenEntry(
      index: 69,
      hex: '#EFF6F3',
      tokenName: 'surface.emeraldCanvasLight',
      nameZh: '翡翠经典分组主画布浅青底（亮）',
      color: emeraldCanvasLight,
    ),
    RegisteredColorTokenEntry(
      index: 70,
      hex: '#F0F7FF',
      tokenName: 'brand.focusBlueTintLight',
      nameZh: '焦点蓝选中浅底（亮）',
      color: focusBlueTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 71,
      hex: '#F0FDFA',
      tokenName: 'semantic.tealTintLight',
      nameZh: '达成青绿语义浅底（亮）',
      color: tealTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 72,
      hex: '#F1F5F9',
      tokenName: 'surface.insetSlateLight',
      nameZh: '二级内嵌浅石板底（亮）',
      color: insetSlateLight,
    ),
    RegisteredColorTokenEntry(
      index: 73,
      hex: '#F2F2F7',
      tokenName: 'surface.groupedCanvasLight',
      nameZh: '分组主画布浅灰底（亮）',
      color: groupedCanvasLight,
    ),
    RegisteredColorTokenEntry(
      index: 74,
      hex: '#F3FAF6',
      tokenName: 'surface.emeraldSubtleRowLight',
      nameZh: '翡翠斑马纹极浅薄荷白',
      color: emeraldSubtleRowLight,
    ),
    RegisteredColorTokenEntry(
      index: 75,
      hex: '#F5F0EB',
      tokenName: 'surface.coralInsetLight',
      nameZh: '多彩二级内嵌暖纸底（亮）',
      color: coralInsetLight,
    ),
    RegisteredColorTokenEntry(
      index: 76,
      hex: '#F5F5F7',
      tokenName: 'text.primaryOffWhiteDark',
      nameZh: '一级正文柔白（暗）',
      color: primaryOffWhiteDark,
    ),
    RegisteredColorTokenEntry(
      index: 77,
      hex: '#F7F3EF',
      tokenName: 'surface.coralCanvasLight',
      nameZh: '好记多彩分组主画布暖白账纸（亮）',
      color: coralCanvasLight,
    ),
    RegisteredColorTokenEntry(
      index: 78,
      hex: '#F7FCFA',
      tokenName: 'surface.emeraldSheetNeutralLight',
      nameZh: '翡翠浮层与顶栏清润白（亮）',
      color: emeraldSheetNeutralLight,
    ),
    RegisteredColorTokenEntry(
      index: 79,
      hex: '#F8FAFC',
      tokenName: 'surface.subtleRowLight',
      nameZh: '斑马纹极浅石板白',
      color: subtleRowLight,
    ),
    RegisteredColorTokenEntry(
      index: 80,
      hex: '#F9F9FB',
      tokenName: 'surface.sheetNeutralLight',
      nameZh: '浮层与抽屉中性白（亮）',
      color: sheetNeutralLight,
    ),
    RegisteredColorTokenEntry(
      index: 81,
      hex: '#FAF7F4',
      tokenName: 'surface.coralSubtleRowLight',
      nameZh: '多彩斑马纹极浅暖纸白',
      color: coralSubtleRowLight,
    ),
    RegisteredColorTokenEntry(
      index: 82,
      hex: '#FCA5A5',
      tokenName: 'semantic.dangerCrimsonDark',
      nameZh: '高危警示浅绯红（暗）',
      color: dangerCrimsonDark,
    ),
    RegisteredColorTokenEntry(
      index: 83,
      hex: '#FCF9F6',
      tokenName: 'surface.coralSheetNeutralLight',
      nameZh: '多彩浮层与顶栏羊皮暖白（亮）',
      color: coralSheetNeutralLight,
    ),
    RegisteredColorTokenEntry(
      index: 84,
      hex: '#FEF2F2',
      tokenName: 'semantic.crimsonTintLight',
      nameZh: '高危警示绯红浅底（亮）',
      color: crimsonTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 85,
      hex: '#FF6961',
      tokenName: 'finance.coralRedDark',
      nameZh: '财务珊瑚红（暗）',
      color: coralRedDark,
    ),
    RegisteredColorTokenEntry(
      index: 86,
      hex: '#FF8577',
      tokenName: 'brand.coralDark',
      nameZh: '好记多彩书脊珊瑚主红（暗）',
      color: brandCoralDark,
    ),
    RegisteredColorTokenEntry(
      index: 87,
      hex: '#FFB340',
      tokenName: 'semantic.pendingAmberDark',
      nameZh: '待核对亮琥珀（暗）',
      color: pendingAmberDark,
    ),
    RegisteredColorTokenEntry(
      index: 88,
      hex: '#FFF1EE',
      tokenName: 'brand.coralTintLight',
      nameZh: '好记多彩选中浅珊瑚底（亮）',
      color: coralBrandTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 89,
      hex: '#FFFBEB',
      tokenName: 'semantic.amberTintLight',
      nameZh: '待核对琥珀浅底（亮）',
      color: amberTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 90,
      hex: '#FFFFFF',
      tokenName: 'surface.cardPrimaryLight',
      nameZh: '一级卡片纯白主表面（亮）',
      color: cardPrimaryLight,
    ),
  ];

  static final Map<String, Color> _registeredByHex = <String, Color>{
    for (final RegisteredColorTokenEntry entry in entries)
      entry.hex: entry.color,
  };

  /// O(1) 解析注册白名单色值；若为经 `FortuneThemePackSpec.parseAndValidateJson` 审计通过的外部插件包色号，
  /// 在本白名单网关文件内安全构造不透明 sRGB `Color`（严格遵守 `G-M1-01` `allowedCompositeHelperRelPath` 唯一出口约束）。
  static Color resolveHexOrValidatedPluginColor(String hex6) {
    final String normalized = hex6.trim().toUpperCase();
    final Color? registered = _registeredByHex[normalized];
    if (registered != null) {
      return registered;
    }
    if (normalized.length == 7 && normalized.startsWith('#')) {
      final int? rgb = int.tryParse(normalized.substring(1), radix: 16);
      if (rgb != null) {
        final int r = (rgb >> 16) & 0xFF;
        final int g = (rgb >> 8) & 0xFF;
        final int b = rgb & 0xFF;
        return Color.fromARGB(255, r, g, b);
      }
    }
    return brandCoralLight;
  }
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

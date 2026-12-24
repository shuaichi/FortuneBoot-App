import 'dart:math' as math;
import 'dart:ui';

import 'package:meta/meta.dart';

/// 58 色注册白名单元数据条目（1:1 严格对齐《卷 C-01 §4.3》与《卷 A-02 §3.1.1》）。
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

/// 好记 v3.0 生产设计系统唯一法定 58 色白名单常量集合（`REGISTERED_HEX_WHITELIST`）。
///
/// 【工程约束 / 防误报】`lib/` 全仓任何源码禁止出现不在此 58 色集合内的硬编码色值或 `Colors.*` 野生色，
/// 由 `G-M1-01` CI 静态源码扫描与运行时计算样式门禁双重强校。
const Set<String> kRegisteredHexWhitelist = <String>{
  '#000000', // 1 surface.oledCanvasDark
  '#0059D6', // 2 brand.focusBlueLight
  '#082421', // 3 semantic.tealTintDark
  '#09132B', // 4 hero.navyStop1Dark
  '#0A1329', // 5 hero.navyStop2Dark
  '#0A60DB', // 6 brand.focusBlueHover
  '#0D1E42', // 7 hero.navyStop3
  '#0F172A', // 8 text.primaryInkSlate
  '#0F766E', // 9 semantic.successTealLight
  '#11224A', // 10 hero.navyStop4
  '#121214', // 11 surface.sheetNeutralDark
  '#132038', // 12 surface.selectedNavyDark
  '#141416', // 13 surface.elevatedBarDark
  '#157330', // 14 finance.emeraldLight
  '#181832', // 15 semantic.indigoTintDark
  '#1B3B7B', // 16 hero.navyStop5Light
  '#1C1C1E', // 17 surface.cardPrimaryDark
  '#1E232B', // 18 border.subtleDark
  '#1E293B', // 19 text.slateInkLight
  '#1F3F85', // 20 hero.navyStop6Light
  '#241A08', // 21 semantic.amberTintDark
  '#27272A', // 22 surface.disabledZincDark
  '#281114', // 23 semantic.crimsonTintDark
  '#2C2C2E', // 24 surface.insetSecondaryDark
  '#2C2C30', // 25 surface.keypadKeyDark
  '#2DD4BF', // 26 semantic.successTealDark
  '#334155', // 27 text.secondarySlateLight
  '#34D364', // 28 finance.emeraldDark
  '#4338CA', // 29 semantic.orderIndigoLight
  '#475569', // 30 text.mutedSlateLight
  '#526071', // 31 text.captionCoolGrayLight
  '#60A5FA', // 32 brand.focusBlueDark
  '#7D2AE8', // 33 finance.transferPurpleLight
  '#818CF8', // 34 semantic.orderIndigoDark
  '#991B1B', // 35 semantic.dangerCrimsonLight
  '#9A5200', // 36 semantic.pendingAmberLight
  '#A1A1AA', // 37 text.mutedZincDark
  '#A1A7B3', // 38 text.captionCoolGrayDark
  '#C91F16', // 39 finance.vermilionRedLight
  '#CBD5E1', // 40 border.inputSlateLight
  '#D08BFF', // 41 finance.transferPurpleDark
  '#E2E8F0', // 42 border.cardDividerLight
  '#EAEAEC', // 43 surface.glassWorstCaseLight
  '#ECEFF4', // 44 surface.studioBackdropLight
  '#EEF2FF', // 45 semantic.indigoTintLight
  '#F0F7FF', // 46 brand.focusBlueTintLight
  '#F0FDFA', // 47 semantic.tealTintLight
  '#F1F5F9', // 48 surface.insetSlateLight
  '#F2F2F7', // 49 surface.groupedCanvasLight
  '#F5F5F7', // 50 text.primaryOffWhiteDark
  '#F8FAFC', // 51 surface.subtleRowLight
  '#F9F9FB', // 52 surface.sheetNeutralLight
  '#FCA5A5', // 53 semantic.dangerCrimsonDark
  '#FEF2F2', // 54 semantic.crimsonTintLight
  '#FF6961', // 55 finance.coralRedDark
  '#FFB340', // 56 semantic.pendingAmberDark
  '#FFFBEB', // 57 semantic.amberTintLight
  '#FFFFFF', // 58 surface.cardPrimaryLight
};

/// 全部 58 项强类型常量色彩令牌。
abstract final class HigColorTokens {
  /// 基于 #1 `#000000` 零不透明度的透明色（绝不引入 `Colors.transparent`）。
  static const Color transparent = Color(0x00000000);

  static const Color oledCanvasDark = Color(0xFF000000); // #1
  static const Color focusBlueLight = Color(0xFF0059D6); // #2
  static const Color tealTintDark = Color(0xFF082421); // #3
  static const Color navyStop1Dark = Color(0xFF09132B); // #4
  static const Color navyStop2Dark = Color(0xFF0A1329); // #5
  static const Color focusBlueHover = Color(0xFF0A60DB); // #6
  static const Color navyStop3 = Color(0xFF0D1E42); // #7
  static const Color primaryInkSlate = Color(0xFF0F172A); // #8
  static const Color successTealLight = Color(0xFF0F766E); // #9
  static const Color navyStop4 = Color(0xFF11224A); // #10
  static const Color sheetNeutralDark = Color(0xFF121214); // #11
  static const Color selectedNavyDark = Color(0xFF132038); // #12
  static const Color elevatedBarDark = Color(0xFF141416); // #13
  static const Color emeraldLight = Color(0xFF157330); // #14
  static const Color indigoTintDark = Color(0xFF181832); // #15
  static const Color navyStop5Light = Color(0xFF1B3B7B); // #16
  static const Color cardPrimaryDark = Color(0xFF1C1C1E); // #17
  static const Color borderSubtleDark = Color(0xFF1E232B); // #18
  static const Color slateInkLight = Color(0xFF1E293B); // #19
  static const Color navyStop6Light = Color(0xFF1F3F85); // #20
  static const Color amberTintDark = Color(0xFF241A08); // #21
  static const Color disabledZincDark = Color(0xFF27272A); // #22
  static const Color crimsonTintDark = Color(0xFF281114); // #23
  static const Color insetSecondaryDark = Color(0xFF2C2C2E); // #24
  static const Color keypadKeyDark = Color(0xFF2C2C30); // #25
  static const Color successTealDark = Color(0xFF2DD4BF); // #26
  static const Color secondarySlateLight = Color(0xFF334155); // #27
  static const Color emeraldDark = Color(0xFF34D364); // #28
  static const Color orderIndigoLight = Color(0xFF4338CA); // #29
  static const Color mutedSlateLight = Color(0xFF475569); // #30
  static const Color captionCoolGrayLight = Color(0xFF526071); // #31
  static const Color focusBlueDark = Color(0xFF60A5FA); // #32
  static const Color transferPurpleLight = Color(0xFF7D2AE8); // #33
  static const Color orderIndigoDark = Color(0xFF818CF8); // #34
  static const Color dangerCrimsonLight = Color(0xFF991B1B); // #35
  static const Color pendingAmberLight = Color(0xFF9A5200); // #36
  static const Color mutedZincDark = Color(0xFFA1A1AA); // #37
  static const Color captionCoolGrayDark = Color(0xFFA1A7B3); // #38
  static const Color vermilionRedLight = Color(0xFFC91F16); // #39
  static const Color inputSlateLight = Color(0xFFCBD5E1); // #40
  static const Color transferPurpleDark = Color(0xFFD08BFF); // #41
  static const Color cardDividerLight = Color(0xFFE2E8F0); // #42
  static const Color glassWorstCaseLight = Color(0xFFEAEAEC); // #43
  static const Color studioBackdropLight = Color(0xFFECEFF4); // #44
  static const Color indigoTintLight = Color(0xFFEEF2FF); // #45
  static const Color focusBlueTintLight = Color(0xFFF0F7FF); // #46
  static const Color tealTintLight = Color(0xFFF0FDFA); // #47
  static const Color insetSlateLight = Color(0xFFF1F5F9); // #48
  static const Color groupedCanvasLight = Color(0xFFF2F2F7); // #49
  static const Color primaryOffWhiteDark = Color(0xFFF5F5F7); // #50
  static const Color subtleRowLight = Color(0xFFF8FAFC); // #51
  static const Color sheetNeutralLight = Color(0xFFF9F9FB); // #52
  static const Color dangerCrimsonDark = Color(0xFFFCA5A5); // #53
  static const Color crimsonTintLight = Color(0xFFFEF2F2); // #54
  static const Color coralRedDark = Color(0xFFFF6961); // #55
  static const Color pendingAmberDark = Color(0xFFFFB340); // #56
  static const Color amberTintLight = Color(0xFFFFFBEB); // #57
  static const Color cardPrimaryLight = Color(0xFFFFFFFF); // #58

  /// 58 项完整有序注册表（`#1..#58`）。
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
      hex: '#082421',
      tokenName: 'semantic.tealTintDark',
      nameZh: '达成青绿语义底（暗）',
      color: tealTintDark,
    ),
    RegisteredColorTokenEntry(
      index: 4,
      hex: '#09132B',
      tokenName: 'hero.navyStop1Dark',
      nameZh: '深海总览渐变色标 1',
      color: navyStop1Dark,
    ),
    RegisteredColorTokenEntry(
      index: 5,
      hex: '#0A1329',
      tokenName: 'hero.navyStop2Dark',
      nameZh: '深海总览渐变色标 2',
      color: navyStop2Dark,
    ),
    RegisteredColorTokenEntry(
      index: 6,
      hex: '#0A60DB',
      tokenName: 'brand.focusBlueHover',
      nameZh: '焦点交互悬停蓝',
      color: focusBlueHover,
    ),
    RegisteredColorTokenEntry(
      index: 7,
      hex: '#0D1E42',
      tokenName: 'hero.navyStop3',
      nameZh: '深海总览渐变色标 3',
      color: navyStop3,
    ),
    RegisteredColorTokenEntry(
      index: 8,
      hex: '#0F172A',
      tokenName: 'text.primaryInkSlate',
      nameZh: '主标题深墨石板（亮）',
      color: primaryInkSlate,
    ),
    RegisteredColorTokenEntry(
      index: 9,
      hex: '#0F766E',
      tokenName: 'semantic.successTealLight',
      nameZh: '系统达成青绿（亮）',
      color: successTealLight,
    ),
    RegisteredColorTokenEntry(
      index: 10,
      hex: '#11224A',
      tokenName: 'hero.navyStop4',
      nameZh: '深海总览渐变色标 4',
      color: navyStop4,
    ),
    RegisteredColorTokenEntry(
      index: 11,
      hex: '#121214',
      tokenName: 'surface.sheetNeutralDark',
      nameZh: '浮层与抽屉中性底（暗）',
      color: sheetNeutralDark,
    ),
    RegisteredColorTokenEntry(
      index: 12,
      hex: '#132038',
      tokenName: 'surface.selectedNavyDark',
      nameZh: '选中态深蓝底（暗）',
      color: selectedNavyDark,
    ),
    RegisteredColorTokenEntry(
      index: 13,
      hex: '#141416',
      tokenName: 'surface.elevatedBarDark',
      nameZh: '顶栏与导航条底（暗）',
      color: elevatedBarDark,
    ),
    RegisteredColorTokenEntry(
      index: 14,
      hex: '#157330',
      tokenName: 'finance.emeraldLight',
      nameZh: '财务翡翠绿（亮）',
      color: emeraldLight,
    ),
    RegisteredColorTokenEntry(
      index: 15,
      hex: '#181832',
      tokenName: 'semantic.indigoTintDark',
      nameZh: '单据靛蓝语义底（暗）',
      color: indigoTintDark,
    ),
    RegisteredColorTokenEntry(
      index: 16,
      hex: '#1B3B7B',
      tokenName: 'hero.navyStop5Light',
      nameZh: '亮色总览渐变色标 5',
      color: navyStop5Light,
    ),
    RegisteredColorTokenEntry(
      index: 17,
      hex: '#1C1C1E',
      tokenName: 'surface.cardPrimaryDark',
      nameZh: '一级卡片主表面（暗）',
      color: cardPrimaryDark,
    ),
    RegisteredColorTokenEntry(
      index: 18,
      hex: '#1E232B',
      tokenName: 'border.subtleDark',
      nameZh: '卡片细描边灰蓝（暗）',
      color: borderSubtleDark,
    ),
    RegisteredColorTokenEntry(
      index: 19,
      hex: '#1E293B',
      tokenName: 'text.slateInkLight',
      nameZh: '编辑态深石板墨色（亮）',
      color: slateInkLight,
    ),
    RegisteredColorTokenEntry(
      index: 20,
      hex: '#1F3F85',
      tokenName: 'hero.navyStop6Light',
      nameZh: '亮色总览渐变色标 6',
      color: navyStop6Light,
    ),
    RegisteredColorTokenEntry(
      index: 21,
      hex: '#241A08',
      tokenName: 'semantic.amberTintDark',
      nameZh: '待核对琥珀语义底（暗）',
      color: amberTintDark,
    ),
    RegisteredColorTokenEntry(
      index: 22,
      hex: '#27272A',
      tokenName: 'surface.disabledZincDark',
      nameZh: '禁用与次级槽底（暗）',
      color: disabledZincDark,
    ),
    RegisteredColorTokenEntry(
      index: 23,
      hex: '#281114',
      tokenName: 'semantic.crimsonTintDark',
      nameZh: '高危警示绯红底（暗）',
      color: crimsonTintDark,
    ),
    RegisteredColorTokenEntry(
      index: 24,
      hex: '#2C2C2E',
      tokenName: 'surface.insetSecondaryDark',
      nameZh: '二级内嵌槽表面（暗）',
      color: insetSecondaryDark,
    ),
    RegisteredColorTokenEntry(
      index: 25,
      hex: '#2C2C30',
      tokenName: 'surface.keypadKeyDark',
      nameZh: '记账键盘按键底（暗）',
      color: keypadKeyDark,
    ),
    RegisteredColorTokenEntry(
      index: 26,
      hex: '#2DD4BF',
      tokenName: 'semantic.successTealDark',
      nameZh: '系统达成青绿（暗）',
      color: successTealDark,
    ),
    RegisteredColorTokenEntry(
      index: 27,
      hex: '#334155',
      tokenName: 'text.secondarySlateLight',
      nameZh: '次级正文石板灰（亮）',
      color: secondarySlateLight,
    ),
    RegisteredColorTokenEntry(
      index: 28,
      hex: '#34D364',
      tokenName: 'finance.emeraldDark',
      nameZh: '财务翡翠绿（暗）',
      color: emeraldDark,
    ),
    RegisteredColorTokenEntry(
      index: 29,
      hex: '#4338CA',
      tokenName: 'semantic.orderIndigoLight',
      nameZh: '报销借贷靛蓝（亮）',
      color: orderIndigoLight,
    ),
    RegisteredColorTokenEntry(
      index: 30,
      hex: '#475569',
      tokenName: 'text.mutedSlateLight',
      nameZh: '辅助说明石墨灰（亮）',
      color: mutedSlateLight,
    ),
    RegisteredColorTokenEntry(
      index: 31,
      hex: '#526071',
      tokenName: 'text.captionCoolGrayLight',
      nameZh: '毛玻璃次级冷灰（亮）',
      color: captionCoolGrayLight,
    ),
    RegisteredColorTokenEntry(
      index: 32,
      hex: '#60A5FA',
      tokenName: 'brand.focusBlueDark',
      nameZh: '焦点交互主蓝（暗）',
      color: focusBlueDark,
    ),
    RegisteredColorTokenEntry(
      index: 33,
      hex: '#7D2AE8',
      tokenName: 'finance.transferPurpleLight',
      nameZh: '内部流转紫（亮）',
      color: transferPurpleLight,
    ),
    RegisteredColorTokenEntry(
      index: 34,
      hex: '#818CF8',
      tokenName: 'semantic.orderIndigoDark',
      nameZh: '报销借贷靛蓝（暗）',
      color: orderIndigoDark,
    ),
    RegisteredColorTokenEntry(
      index: 35,
      hex: '#991B1B',
      tokenName: 'semantic.dangerCrimsonLight',
      nameZh: '高危警示深绯红（亮）',
      color: dangerCrimsonLight,
    ),
    RegisteredColorTokenEntry(
      index: 36,
      hex: '#9A5200',
      tokenName: 'semantic.pendingAmberLight',
      nameZh: '待核对深琥珀（亮）',
      color: pendingAmberLight,
    ),
    RegisteredColorTokenEntry(
      index: 37,
      hex: '#A1A1AA',
      tokenName: 'text.mutedZincDark',
      nameZh: '辅助说明银灰（暗）',
      color: mutedZincDark,
    ),
    RegisteredColorTokenEntry(
      index: 38,
      hex: '#A1A7B3',
      tokenName: 'text.captionCoolGrayDark',
      nameZh: '次级元数据冷银（暗）',
      color: captionCoolGrayDark,
    ),
    RegisteredColorTokenEntry(
      index: 39,
      hex: '#C91F16',
      tokenName: 'finance.vermilionRedLight',
      nameZh: '财务朱砂红（亮）',
      color: vermilionRedLight,
    ),
    RegisteredColorTokenEntry(
      index: 40,
      hex: '#CBD5E1',
      tokenName: 'border.inputSlateLight',
      nameZh: '输入框标准描边（亮）',
      color: inputSlateLight,
    ),
    RegisteredColorTokenEntry(
      index: 41,
      hex: '#D08BFF',
      tokenName: 'finance.transferPurpleDark',
      nameZh: '内部流转紫（暗）',
      color: transferPurpleDark,
    ),
    RegisteredColorTokenEntry(
      index: 42,
      hex: '#E2E8F0',
      tokenName: 'border.cardDividerLight',
      nameZh: '卡片外框与分隔线（亮）',
      color: cardDividerLight,
    ),
    RegisteredColorTokenEntry(
      index: 43,
      hex: '#EAEAEC',
      tokenName: 'surface.glassWorstCaseLight',
      nameZh: '亮色 93% 毛玻璃最坏合成底',
      color: glassWorstCaseLight,
    ),
    RegisteredColorTokenEntry(
      index: 44,
      hex: '#ECEFF4',
      tokenName: 'surface.studioBackdropLight',
      nameZh: '工作台外围浅灰蓝底',
      color: studioBackdropLight,
    ),
    RegisteredColorTokenEntry(
      index: 45,
      hex: '#EEF2FF',
      tokenName: 'semantic.indigoTintLight',
      nameZh: '报销借贷靛蓝浅底（亮）',
      color: indigoTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 46,
      hex: '#F0F7FF',
      tokenName: 'brand.focusBlueTintLight',
      nameZh: '焦点蓝选中浅底（亮）',
      color: focusBlueTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 47,
      hex: '#F0FDFA',
      tokenName: 'semantic.tealTintLight',
      nameZh: '达成青绿语义浅底（亮）',
      color: tealTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 48,
      hex: '#F1F5F9',
      tokenName: 'surface.insetSlateLight',
      nameZh: '二级内嵌浅石板底（亮）',
      color: insetSlateLight,
    ),
    RegisteredColorTokenEntry(
      index: 49,
      hex: '#F2F2F7',
      tokenName: 'surface.groupedCanvasLight',
      nameZh: '分组主画布浅灰底（亮）',
      color: groupedCanvasLight,
    ),
    RegisteredColorTokenEntry(
      index: 50,
      hex: '#F5F5F7',
      tokenName: 'text.primaryOffWhiteDark',
      nameZh: '一级正文柔白（暗）',
      color: primaryOffWhiteDark,
    ),
    RegisteredColorTokenEntry(
      index: 51,
      hex: '#F8FAFC',
      tokenName: 'surface.subtleRowLight',
      nameZh: '斑马纹极浅石板白',
      color: subtleRowLight,
    ),
    RegisteredColorTokenEntry(
      index: 52,
      hex: '#F9F9FB',
      tokenName: 'surface.sheetNeutralLight',
      nameZh: '浮层与抽屉中性白（亮）',
      color: sheetNeutralLight,
    ),
    RegisteredColorTokenEntry(
      index: 53,
      hex: '#FCA5A5',
      tokenName: 'semantic.dangerCrimsonDark',
      nameZh: '高危警示浅绯红（暗）',
      color: dangerCrimsonDark,
    ),
    RegisteredColorTokenEntry(
      index: 54,
      hex: '#FEF2F2',
      tokenName: 'semantic.crimsonTintLight',
      nameZh: '高危警示绯红浅底（亮）',
      color: crimsonTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 55,
      hex: '#FF6961',
      tokenName: 'finance.coralRedDark',
      nameZh: '财务珊瑚红（暗）',
      color: coralRedDark,
    ),
    RegisteredColorTokenEntry(
      index: 56,
      hex: '#FFB340',
      tokenName: 'semantic.pendingAmberDark',
      nameZh: '待核对亮琥珀（暗）',
      color: pendingAmberDark,
    ),
    RegisteredColorTokenEntry(
      index: 57,
      hex: '#FFFBEB',
      tokenName: 'semantic.amberTintLight',
      nameZh: '待核对琥珀浅底（亮）',
      color: amberTintLight,
    ),
    RegisteredColorTokenEntry(
      index: 58,
      hex: '#FFFFFF',
      tokenName: 'surface.cardPrimaryLight',
      nameZh: '一级卡片纯白主表面（亮）',
      color: cardPrimaryLight,
    ),
  ];
}

/// W3C WCAG 2.1 sRGB 对比度与 58 色白名单核验引擎（对齐《卷 A-02 §3.1》`0.04045` 精确阈值）。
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

  /// 校验 `Color` 的基色是否登记在 58 色白名单内。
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

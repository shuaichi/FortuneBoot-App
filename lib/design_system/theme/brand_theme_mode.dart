import 'dart:ui';

import 'package:fortuneboot/core/l10n/compiled_locale_catalog.g.dart';
import 'package:fortuneboot/core/storage/legacy_storage_keys.dart';
import 'package:fortuneboot/core/theme/fortune_theme_pack_spec.dart';
import 'package:fortuneboot/design_system/tokens/registered_hex_whitelist.dart';

/// 三套官方内置品牌主题枚举（`L4A` 设计系统层，1:1 映射 `L4B` [ConvergedBrandThemeId]）。
///
/// - `vibrantCoral`（新装默认）：**好记多彩** —— 汲取新版官网 3D 账本 LOGO 珊瑚红书脊与暖白账纸质感；
/// - `emeraldClassic`：**翡翠经典** —— 对齐新版官网第二套翡翠青绿主色与清润青瓷纸感；
/// - `classicNavy`：**深海经典** —— 100% 完整保留 v2.0.2 深海蓝渐变与 `#F2F2F7` Apple HIG 冷灰经典风格。
enum FortuneBrandTheme {
  vibrantCoral('vibrant_coral', '好记多彩', 'Vibrant Coral'),
  emeraldClassic('emerald_classic', '翡翠经典', 'Emerald Classic'),
  classicNavy('classic_navy', '深海经典', 'Classic Navy');

  const FortuneBrandTheme(this.storageKey, this.labelZh, this.labelEn);

  final String storageKey;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String languageCode) =>
      CompiledLocaleCatalog.t(languageCode, 'domain.brand_theme.$storageKey');

  String descriptionForLocale(String languageCode) => CompiledLocaleCatalog.t(
        languageCode,
        'settings_diagnostics.brand_theme_desc_$storageKey',
      );

  ConvergedBrandThemeId toConverged() => switch (this) {
        FortuneBrandTheme.vibrantCoral => ConvergedBrandThemeId.vibrantCoral,
        FortuneBrandTheme.emeraldClassic =>
          ConvergedBrandThemeId.emeraldClassic,
        FortuneBrandTheme.classicNavy => ConvergedBrandThemeId.classicNavy,
      };

  FortuneThemePackSpec get officialPackSpec => switch (this) {
        FortuneBrandTheme.vibrantCoral =>
          FortuneThemePackSpec.officialVibrantCoral,
        FortuneBrandTheme.emeraldClassic =>
          FortuneThemePackSpec.officialEmeraldClassic,
        FortuneBrandTheme.classicNavy =>
          FortuneThemePackSpec.officialClassicNavy,
      };

  Color get previewPrimarySwatch => switch (this) {
        FortuneBrandTheme.vibrantCoral => HigColorTokens.brandCoralLight,
        FortuneBrandTheme.emeraldClassic => HigColorTokens.brandEmeraldLight,
        FortuneBrandTheme.classicNavy => HigColorTokens.focusBlueLight,
      };

  Color get previewCanvasSwatchLight => switch (this) {
        FortuneBrandTheme.vibrantCoral => HigColorTokens.coralCanvasLight,
        FortuneBrandTheme.emeraldClassic => HigColorTokens.emeraldCanvasLight,
        FortuneBrandTheme.classicNavy => HigColorTokens.groupedCanvasLight,
      };

  List<Color> get previewHeroGradientStops => switch (this) {
        FortuneBrandTheme.vibrantCoral => const <Color>[
            HigColorTokens.brandCoralLight,
            HigColorTokens.coralStop4,
            HigColorTokens.coralStop2Dark,
          ],
        FortuneBrandTheme.emeraldClassic => const <Color>[
            HigColorTokens.brandEmeraldLight,
            HigColorTokens.emeraldStop2,
            HigColorTokens.emeraldStop1Dark,
          ],
        FortuneBrandTheme.classicNavy => const <Color>[
            HigColorTokens.navyStop5Light,
            HigColorTokens.navyStop3,
            HigColorTokens.navyStop1Dark,
          ],
      };

  static FortuneBrandTheme fromConverged(ConvergedBrandThemeId converged) =>
      switch (converged) {
        ConvergedBrandThemeId.vibrantCoral => FortuneBrandTheme.vibrantCoral,
        ConvergedBrandThemeId.emeraldClassic =>
          FortuneBrandTheme.emeraldClassic,
        ConvergedBrandThemeId.classicNavy => FortuneBrandTheme.classicNavy,
      };
}

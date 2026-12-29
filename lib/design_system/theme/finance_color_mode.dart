import 'package:fortuneboot/core/l10n/compiled_locale_catalog.g.dart';
import 'package:fortuneboot/core/storage/legacy_storage_keys.dart';

/// 四档财务收支色觉语义模式（对齐《卷 A-02 §3.2》与《卷 C-01 §1.4.1 / §4.2》）。
///
/// - `modeA`：国内默认「红收绿支」（朱砂红 `#C91F16/#FF6961` 流入 · 翡翠绿 `#157330/#34D364` 流出）；
/// - `modeB`：国际惯例「绿收红支」（翡翠绿 `#157330/#34D364` 流入 · 朱砂红 `#C91F16/#FF6961` 流出）；
/// - `modeC`：红绿色觉无障碍（承接 `deuteranopia / protanopia`：深琥珀 `#9A5200/#FFB340` 流入 · 焦点蓝 `#0059D6/#60A5FA` 流出）；
/// - `modeD`：蓝黄色觉无障碍（承接 `tritanopia`：焦点蓝 `#0059D6/#60A5FA` 流入 · 深绯红 `#991B1B/#FCA5A5` 流出）。
enum FinanceColorMode {
  modeA('mode_a', '红收绿支（国内默认）', 'Red In / Green Out (CN Default)'),
  modeB('mode_b', '绿收红支（国际惯例）', 'Green In / Red Out (Global)'),
  modeC('mode_c', '琥珀收蓝支（红绿色觉友好）', 'Amber In / Blue Out (Red-Green Safe)'),
  modeD('mode_d', '蓝收绯红支（蓝黄色觉友好）', 'Blue In / Crimson Out (Blue-Yellow Safe)');

  const FinanceColorMode(this.storageKey, this.labelZh, this.labelEn);

  final String storageKey;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String languageCode) =>
      CompiledLocaleCatalog.t(languageCode, 'domain.color_mode.$storageKey');

  static FinanceColorMode fromConverged(ConvergedFinanceColorMode converged) {
    return switch (converged) {
      ConvergedFinanceColorMode.modeA => FinanceColorMode.modeA,
      ConvergedFinanceColorMode.modeB => FinanceColorMode.modeB,
      ConvergedFinanceColorMode.modeC => FinanceColorMode.modeC,
      ConvergedFinanceColorMode.modeD => FinanceColorMode.modeD,
    };
  }

  /// 将旧版 `v1.6.1` 色彩预设名或自定义 ARGB 整数确定性收敛至 58 色白名单内的四档模式；
  /// 任何无法解析的损坏值安全兜底为 `FinanceColorMode.modeA`（1:1 委托 L4B `LegacyColorConvergenceResolver`）。
  static FinanceColorMode convergeFromLegacy({
    String? legacyPresetName,
    int? legacyIncomeArgb,
    int? legacyExpenseArgb,
  }) {
    final String normalized = (legacyPresetName ?? '').trim().toLowerCase();
    if (normalized == 'green_up_red_down' ||
        normalized == 'international' ||
        normalized == 'green_income') {
      return FinanceColorMode.modeB;
    }
    if (normalized == 'red_green_blind') {
      return FinanceColorMode.modeC;
    }
    if (normalized == 'blue_yellow_blind') {
      return FinanceColorMode.modeD;
    }
    if (normalized == 'red_up_green_down' || normalized == 'cn_default') {
      return FinanceColorMode.modeA;
    }
    const LegacyColorConvergenceResolver resolver =
        LegacyColorConvergenceResolver();
    return fromConverged(
      resolver.converge(
        rawPreset: legacyPresetName,
        rawIncomeArgb: legacyIncomeArgb,
        rawExpenseArgb: legacyExpenseArgb,
      ),
    );
  }
}

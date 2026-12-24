/// 四档财务收支色觉语义模式（对齐《卷 A-02 §3.2》与《卷 C-01 §1.4.1 / §4.2》）。
///
/// - `modeA`：国内默认「红收绿支」（朱砂红 `#C91F16/#FF6961` 流入 · 翡翠绿 `#157330/#34D364` 流出）；
/// - `modeB`：国际惯例「绿收红支」（翡翠绿 `#157330/#34D364` 流入 · 朱砂红 `#C91F16/#FF6961` 流出）；
/// - `modeC`：红绿色觉无障碍（承接 `deuteranopia / protanopia`：深琥珀 `#9A5200/#FFB340` 流入 · 焦点蓝 `#0059D6/#60A5FA` 流出）；
/// - `modeD`：蓝黄色觉无障碍（承接 `tritanopia`：焦点蓝 `#0059D6/#60A5FA` 流入 · 深绯红 `#991B1B/#FCA5A5` 流出）。
enum FinanceColorMode {
  modeA('mode_a', '红收绿支（国内默认）'),
  modeB('mode_b', '绿收红支（国际惯例）'),
  modeC('mode_c', '琥珀收蓝支（红绿色觉友好）'),
  modeD('mode_d', '蓝收绯红支（蓝黄色觉友好）');

  const FinanceColorMode(this.storageKey, this.labelZh);

  final String storageKey;
  final String labelZh;

  /// 将旧版 `v1.6.1` 色彩预设名或自定义 ARGB 整数确定性收敛至 58 色白名单内的四档模式；
  /// 任何无法解析的损坏值安全兜底为 `FinanceColorMode.modeA`（对齐《卷 C-02 M1 范围 3》）。
  static FinanceColorMode convergeFromLegacy({
    String? legacyPresetName,
    int? legacyIncomeArgb,
    int? legacyExpenseArgb,
  }) {
    final String normalized = (legacyPresetName ?? '').trim().toLowerCase();
    if (normalized == 'mode_b' ||
        normalized == 'green_up_red_down' ||
        normalized == 'international' ||
        normalized == 'green_income') {
      return FinanceColorMode.modeB;
    }
    if (normalized == 'mode_c' ||
        normalized == 'deuteranopia' ||
        normalized == 'protanopia' ||
        normalized == 'red_green_blind') {
      return FinanceColorMode.modeC;
    }
    if (normalized == 'mode_d' ||
        normalized == 'tritanopia' ||
        normalized == 'blue_yellow_blind') {
      return FinanceColorMode.modeD;
    }
    if (normalized == 'mode_a' ||
        normalized == 'red_up_green_down' ||
        normalized == 'cn_default') {
      return FinanceColorMode.modeA;
    }

    // 若旧版未存标准预设名但存在自定义收入/支出 ARGB，按色相主导通道确定性映射至四档白名单模式。
    if (legacyIncomeArgb != null && legacyExpenseArgb != null) {
      final int inR = (legacyIncomeArgb >> 16) & 0xFF;
      final int inG = (legacyIncomeArgb >> 8) & 0xFF;
      final int inB = legacyIncomeArgb & 0xFF;
      final int exR = (legacyExpenseArgb >> 16) & 0xFF;
      final int exG = (legacyExpenseArgb >> 8) & 0xFF;
      final int exB = legacyExpenseArgb & 0xFF;

      if (inG > inR + 24 && exR > exG + 24) {
        return FinanceColorMode.modeB;
      }
      if (inR > inB + 40 && inG > inB + 20 && exB > exR + 24) {
        return FinanceColorMode.modeC;
      }
      if (inB > inR + 24 && exR > exG + 24) {
        return FinanceColorMode.modeD;
      }
    }

    return FinanceColorMode.modeA;
  }
}

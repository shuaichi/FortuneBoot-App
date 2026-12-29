import 'package:fortuneboot/core/l10n/compiled_locale_catalog.g.dart';
import 'package:meta/meta.dart';

/// 全球 205+ ISO-4217 & Unicode CLDR 币种展示标签清洗、多语言权威字典、智能默认币种与全维度搜索辅助类（L4A 零外部依赖）。
///
/// 【工程约束 / 防误报】
/// 1. 全部 205+ 币种多语言名称单一真值源收口于 `lib/l10n/locales/*.json`（`currency.name.<ISO>`），
///    通过 `L4B` `CompiledLocaleCatalog.resolveCurrencyName(languageCode, iso)` O(1) 同步查表；
/// 2. 服务端币种字典模板历史数据中可能混入脏前缀串（例如 `CURRENCYIDR`、`CURRENCY_IDR`、`currencyIdR`）；
///    本工具仅对 **UI 展示文本与本地搜索索引** 执行标准化还原（如中文展示为 `IDR · 印尼盾`，英文展示为 `IDR · Indonesian Rupiah`），
///    **严禁篡改提交回后端 DTO 的原始编码 `wireCode`**，确保与服务端模板契约 100% 严格对齐、零校验报错。
@immutable
class FbCurrencyDisplayHelper {
  const FbCurrencyDisplayHelper({this.fallbackIsoCode = 'CNY'});

  final String fallbackIsoCode;

  /// 高频快捷币种推荐顺序（上限 6 项，用于新建分组/账本/账户快捷胶囊栏）。
  static const List<String> defaultQuickIsoCodes = <String>[
    'CNY',
    'USD',
    'HKD',
    'EUR',
    'JPY',
    'SGD',
  ];

  /// 常见全球货币优先级顺序（用于在 180+ 币种选择面板顶部聚合「常用币种」分组）。
  static const List<String> commonPriorityIsoCodes = <String>[
    'CNY',
    'USD',
    'HKD',
    'EUR',
    'JPY',
    'GBP',
    'SGD',
    'AUD',
    'CAD',
    'KRW',
    'TWD',
    'MOP',
    'MYR',
    'THB',
    'CHF',
    'NZD',
  ];

  static final RegExp _cjkCharRegex = RegExp(r'[\u4e00-\u9fff]');

  /// 已收录标准币种数量（只读，供门禁与诊断校验）。
  static int get supportedCurrencyCount =>
      CompiledLocaleCatalog.supportedCurrencyIsoCodes.length;

  /// 已收录标准币种 ISO 代码只读集合。
  static Iterable<String> get supportedIsoCodes =>
      CompiledLocaleCatalog.supportedCurrencyIsoCodes;

  /// 从原始币种串提取干净的 ISO 货币代码（仅用于展示与搜索匹配，不改动提交 `wireCode`）。
  static String extractCleanIsoCode(String rawCode) {
    final String upper = rawCode.trim().toUpperCase();
    if (upper.isEmpty) {
      return '';
    }
    if ((upper.startsWith('CURRENCY_') || upper.startsWith('CURRENCY-')) &&
        upper.length > 9) {
      return upper.substring(9).trim();
    }
    if (upper.startsWith('CURRENCY') && upper.length >= 11) {
      final String suffix = upper.substring(8).trim();
      if (_isAsciiAlphaCode(suffix)) {
        return suffix;
      }
    }
    return upper;
  }

  /// [extractCleanIsoCode] 语义别名，供各业务模块快速清洗展示币种代码。
  static String cleanCurrencyCode(String rawCode) =>
      extractCleanIsoCode(rawCode);

  /// 清洗原始标签文本中可能残留的 `CURRENCY` 脏前缀。
  static String sanitizeRawLabel(String? rawLabel) {
    if (rawLabel == null) {
      return '';
    }
    final String trimmed = rawLabel.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    final String upper = trimmed.toUpperCase();
    if ((upper.startsWith('CURRENCY_') || upper.startsWith('CURRENCY-')) &&
        trimmed.length > 9) {
      return trimmed.substring(9).trim();
    }
    if (upper.startsWith('CURRENCY') && trimmed.length >= 11) {
      final String suffix = trimmed.substring(8).trim();
      if (_isAsciiAlphaCode(suffix.toUpperCase())) {
        return suffix.toUpperCase();
      }
    }
    return trimmed;
  }

  /// 查询标准 ISO 货币代码对应的权威简体中文名（未收录币种返回 `null`）。
  static String? chineseNameForIso(String rawOrIsoCode) {
    final String iso = extractCleanIsoCode(rawOrIsoCode);
    return CompiledLocaleCatalog.resolveCurrencyName('zh_CN', iso);
  }

  /// 查询标准 ISO 货币代码对应的标准英文名（未收录币种返回 `null`）。
  static String? englishNameForIso(String rawOrIsoCode) {
    final String iso = extractCleanIsoCode(rawOrIsoCode);
    return CompiledLocaleCatalog.resolveCurrencyName('en_US', iso);
  }

  /// 按当前应用语言代码（`'zh'` / `'en'` / `'ja'` / `'zh_TW'` 等任意已注册语言包）返回本地化货币名称。
  static String? localizedNameForIso(
    String rawOrIsoCode, {
    String languageCode = 'zh',
  }) {
    final String iso = extractCleanIsoCode(rawOrIsoCode);
    return CompiledLocaleCatalog.resolveCurrencyName(languageCode, iso);
  }

  /// 返回人性化纯币种名称（告别生硬裸 `CNY`）。
  static String formatLocalizedNameOnly(
    String? rawOrIsoCode, {
    String languageCode = 'zh',
    String fallbackIso = 'CNY',
  }) {
    final String iso = extractCleanIsoCode(rawOrIsoCode ?? '');
    final String effectiveIso = iso.isEmpty ? fallbackIso : iso;
    return localizedNameForIso(
          effectiveIso,
          languageCode: languageCode,
        ) ??
        effectiveIso;
  }

  /// 返回「本地化币种名 (ISO)」属性详情文本（如 `人民币 (CNY)` / `Chinese Yuan (CNY)`）。
  static String formatLocalizedNameWithIso(
    String? rawOrIsoCode, {
    String languageCode = 'zh',
    String fallbackIso = 'CNY',
  }) {
    final String iso = extractCleanIsoCode(rawOrIsoCode ?? '');
    final String effectiveIso = iso.isEmpty ? fallbackIso : iso;
    final String? name = localizedNameForIso(
      effectiveIso,
      languageCode: languageCode,
    );
    if (name != null && name.isNotEmpty && name.toUpperCase() != effectiveIso) {
      return '$name ($effectiveIso)';
    }
    return effectiveIso;
  }

  /// 将 ISO-4217 货币代码解析为符合 Apple HIG 金融习惯的标准货币符号。
  static String resolveCurrencySymbol(
    String? rawOrIsoCode, {
    bool disambiguateUsd = false,
  }) {
    final String iso = extractCleanIsoCode(rawOrIsoCode ?? '');
    return switch (iso) {
      '' || 'CNY' || 'CNH' || 'RMB' => '¥',
      'USD' => disambiguateUsd ? r'US$' : r'$',
      'EUR' => '€',
      'GBP' => '£',
      'HKD' => r'HK$',
      'JPY' => 'JP¥',
      'SGD' => r'S$',
      'TWD' => r'NT$',
      'AUD' => r'A$',
      'CAD' => r'CA$',
      'NZD' => r'NZ$',
      'MOP' => r'MOP$',
      'KRW' => '₩',
      'THB' => '฿',
      'INR' => '₹',
      'RUB' => '₽',
      'VND' => '₫',
      'PHP' => '₱',
      'MYR' => 'RM',
      final String other => other,
    };
  }

  /// 生成面向用户的多语言自适应展示标签（如 `AFN · 阿富汗尼` / `AFN · Afghan Afghani`）。
  static String formatDisplayLabel({
    String? rawCode,
    String? rawWireCode,
    String? rawLabel,
    String languageCode = 'zh',
  }) {
    final String effectiveCode = rawCode ?? rawWireCode ?? '';
    final String iso = extractCleanIsoCode(effectiveCode);
    final bool isEn = languageCode.trim().toLowerCase().startsWith('en');
    if (iso.isEmpty) {
      final String cleaned = sanitizeRawLabel(rawLabel);
      if (isEn && _cjkCharRegex.hasMatch(cleaned)) {
        return '';
      }
      return cleaned;
    }
    final String? localizedName =
        CompiledLocaleCatalog.resolveCurrencyName(languageCode, iso);
    final String cleanedLabel = sanitizeRawLabel(rawLabel);

    if (localizedName != null && localizedName.isNotEmpty) {
      return '$iso · $localizedName';
    }
    if (cleanedLabel.isNotEmpty && cleanedLabel.toUpperCase() != iso) {
      if (!isEn || !_cjkCharRegex.hasMatch(cleanedLabel)) {
        return '$iso · $cleanedLabel';
      }
    }
    return iso;
  }

  /// 生成快捷胶囊紧凑文本（`zh` 如 `CNY 人民币`，`en` 如 `CNY Chinese Yuan`）。
  static String formatQuickChipLabel({
    String? rawCode,
    String? rawWireCode,
    String? rawLabel,
    String languageCode = 'zh',
  }) {
    final String effectiveCode = rawCode ?? rawWireCode ?? '';
    final String iso = extractCleanIsoCode(effectiveCode);
    if (iso.isEmpty) {
      return sanitizeRawLabel(rawLabel);
    }
    final String? localizedName =
        CompiledLocaleCatalog.resolveCurrencyName(languageCode, iso);
    if (localizedName != null && localizedName.isNotEmpty) {
      return '$iso $localizedName';
    }
    return iso;
  }

  /// 构建用于即时搜索过滤的多维关键字列表（覆盖干净 ISO 码与所有已注册语言包的货币译名）。
  static List<String> buildSearchKeywords({
    String? rawCode,
    String? rawWireCode,
    String? rawLabel,
  }) {
    final String effectiveCode = rawCode ?? rawWireCode ?? '';
    final String iso = extractCleanIsoCode(effectiveCode);
    final Set<String> keywords = <String>{
      if (iso.isNotEmpty) iso,
    };
    if (iso.isNotEmpty) {
      for (final CompiledLocaleMeta meta
          in CompiledLocaleCatalog.supportedLocaleMetas) {
        final String? name =
            CompiledLocaleCatalog.resolveCurrencyName(meta.localeTag, iso);
        if (name != null && name.isNotEmpty) {
          keywords.add(name);
        }
      }
    }
    final String cleanedLabel = sanitizeRawLabel(rawLabel);
    if (cleanedLabel.isNotEmpty && cleanedLabel.toUpperCase() != iso) {
      keywords.add(cleanedLabel);
    }
    return keywords.toList(growable: false);
  }

  /// 判断某币种是否属于「常用币种」分组。
  static bool isCommonCurrency(String rawCode) {
    final String iso = extractCleanIsoCode(rawCode);
    return commonPriorityIsoCodes.contains(iso);
  }

  /// 从服务端下发的原始 `wireCode` 列表中决议默认币种原始值（严格对齐 `G-M2-03` 继承优先级）。
  static String resolveSmartDefaultWireCode({
    required List<String> availableWireCodes,
    String? activeGroupDefaultCurrency,
  }) {
    if (availableWireCodes.isEmpty) {
      final String fallback = (activeGroupDefaultCurrency ?? '').trim();
      return fallback.isNotEmpty ? fallback : 'CNY';
    }
    final String preferredIso =
        extractCleanIsoCode(activeGroupDefaultCurrency ?? '');
    if (preferredIso.isNotEmpty) {
      for (final String wire in availableWireCodes) {
        if (extractCleanIsoCode(wire) == preferredIso) {
          return wire;
        }
      }
    }
    for (final String wire in availableWireCodes) {
      if (extractCleanIsoCode(wire) == 'CNY') {
        return wire;
      }
    }
    return availableWireCodes.first;
  }

  /// 从全量候选币种中挑选最多 [maxCount]（默认 6）项高频快捷币种，保持原始 `wireCode`。
  static List<T> pickTopQuickOptions<T>({
    required List<T> allOptions,
    required String Function(T option) wireCodeOf,
    int maxCount = 6,
  }) {
    if (allOptions.isEmpty || maxCount <= 0) {
      return const <Never>[];
    }
    final List<T> picked = <T>[];
    final Set<String> seenIso = <String>{};

    for (final String targetIso in defaultQuickIsoCodes) {
      if (picked.length >= maxCount) {
        break;
      }
      for (final T opt in allOptions) {
        final String iso = extractCleanIsoCode(wireCodeOf(opt));
        if (iso == targetIso && seenIso.add(iso)) {
          picked.add(opt);
          break;
        }
      }
    }

    for (final T opt in allOptions) {
      if (picked.length >= maxCount) {
        break;
      }
      final String iso = extractCleanIsoCode(wireCodeOf(opt));
      if (iso.isNotEmpty && seenIso.add(iso)) {
        picked.add(opt);
      }
    }
    return picked;
  }

  /// 将任意币种列表按「常用币种优先 + 其余按干净 ISO 字母序」排序。
  static List<T> sortOptionsCommonFirst<T>({
    required Iterable<T> options,
    required String Function(T option) wireCodeOf,
  }) {
    final List<T> copy = options.toList(growable: false);
    final Map<String, int> priorityRank = <String, int>{
      for (int i = 0; i < commonPriorityIsoCodes.length; i++)
        commonPriorityIsoCodes[i]: i,
    };
    copy.sort((T a, T b) {
      final String isoA = extractCleanIsoCode(wireCodeOf(a));
      final String isoB = extractCleanIsoCode(wireCodeOf(b));
      final int? rankA = priorityRank[isoA];
      final int? rankB = priorityRank[isoB];
      if (rankA != null && rankB != null) {
        return rankA.compareTo(rankB);
      }
      if (rankA != null) {
        return -1;
      }
      if (rankB != null) {
        return 1;
      }
      return isoA.compareTo(isoB);
    });
    return copy;
  }

  static bool _isAsciiAlphaCode(String value) {
    if (value.length < 3 || value.length > 5) {
      return false;
    }
    for (int i = 0; i < value.length; i++) {
      final int c = value.codeUnitAt(i);
      if (c < 0x41 || c > 0x5A) {
        return false;
      }
    }
    return true;
  }
}

import 'package:meta/meta.dart';

/// 全球币种展示标签清洗、常用中文名映射、智能默认币种与搜索增强纯函数辅助类（L4A 零业务耦合）。
///
/// 【工程约束 / 防误报】
/// 1. 服务端币种字典模板历史数据中可能混入脏前缀串（例如 `CURRENCYIDR`、`CURRENCY_IDR`）；
///    本工具仅对 **UI 展示文本与本地搜索索引** 执行标准化还原（如展示为 `IDR · 印尼盾`），
///    **严禁篡改提交回后端 DTO 的原始编码 `wireCode`**，确保与服务端模板契约 100% 严格对齐、零校验报错。
/// 2. 币种智能默认值优先级严格对齐 `G-M2-03`：
///    - 无上级币种上下文的新建分组（`group_create`，传 `activeGroupDefaultCurrency: null`）：优先命中 `CNY`，彻底消灭字母序首项 `AED`；
///    - 在特定分组/账本下新建账本（`book_create`）或新建账户（`account_form`）：优先继承当前活跃分组/账本本位币 `activeGroupDefaultCurrency`，
///      无上下文或未命中时再兜底 `CNY`，最后退化至候选首项。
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

  /// 常见全球货币优先级顺序（用于在 170+ 币种选择面板顶部聚合「常用币种」分组）。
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

  static const Map<String, String> _isoChineseNames = <String, String>{
    'CNY': '人民币',
    'USD': '美元',
    'HKD': '港币',
    'EUR': '欧元',
    'JPY': '日元',
    'GBP': '英镑',
    'SGD': '新加坡元',
    'AUD': '澳元',
    'CAD': '加元',
    'KRW': '韩元',
    'TWD': '新台币',
    'MOP': '澳门元',
    'MYR': '马来西亚林吉特',
    'THB': '泰铢',
    'CHF': '瑞士法郎',
    'NZD': '新西兰元',
    'AED': '阿联酋迪拉姆',
    'IDR': '印尼盾',
    'VND': '越南盾',
    'PHP': '菲律宾比索',
    'INR': '印度卢比',
    'RUB': '俄罗斯卢布',
    'BRL': '巴西雷亚尔',
    'ZAR': '南非兰特',
    'SEK': '瑞典克朗',
    'NOK': '挪威克朗',
    'DKK': '丹麦克朗',
    'PLN': '波兰兹罗提',
    'TRY': '土耳其里拉',
    'SAR': '沙特里亚尔',
    'MXN': '墨西哥比索',
    'ARS': '阿根廷比索',
    'CLP': '智利比索',
    'COP': '哥伦比亚比索',
    'PEN': '秘鲁索尔',
    'EGP': '埃及镑',
    'ILS': '以色列新谢克尔',
    'KWD': '科威特第纳尔',
    'QAR': '卡塔尔里亚尔',
    'PKR': '巴基斯坦卢比',
    'BDT': '孟加拉塔卡',
    'LKR': '斯里兰卡卢比',
    'NPR': '尼泊尔卢比',
    'MMK': '缅元',
    'KHR': '柬埔寨瑞尔',
    'LAK': '老挝基普',
    'BND': '文莱元',
    'CZK': '捷克克朗',
    'HUF': '匈牙利福林',
    'RON': '罗马尼亚列伊',
  };

  /// 从原始币种串提取干净的 ISO 货币代码（仅用于展示与搜索匹配，不改动提交 `wireCode`）。
  ///
  /// 例如：`'CURRENCYIDR'` -> `'IDR'`，`'CURRENCY_USD'` -> `'USD'`，`'cny'` -> `'CNY'`。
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

  /// 查询标准 ISO 货币代码对应的友好中文名（未收录小众币种返回 `null`）。
  static String? chineseNameForIso(String rawOrIsoCode) {
    final String iso = extractCleanIsoCode(rawOrIsoCode);
    return _isoChineseNames[iso];
  }

  /// 生成面向用户的标准展示标签（如 `CNY · 人民币`、`IDR · 印尼盾`、`KZT`）。
  static String formatDisplayLabel({
    String? rawCode,
    String? rawWireCode,
    String? rawLabel,
  }) {
    final String effectiveCode = rawCode ?? rawWireCode ?? '';
    final String iso = extractCleanIsoCode(effectiveCode);
    if (iso.isEmpty) {
      return sanitizeRawLabel(rawLabel);
    }
    final String? zhName = _isoChineseNames[iso];
    final String cleanedLabel = sanitizeRawLabel(rawLabel);

    if (zhName != null && zhName.isNotEmpty) {
      return '$iso · $zhName';
    }
    if (cleanedLabel.isNotEmpty && cleanedLabel.toUpperCase() != iso) {
      return '$iso · $cleanedLabel';
    }
    return iso;
  }

  /// 生成快捷胶囊紧凑文本（如 `CNY 人民币`、`USD 美元`）。
  static String formatQuickChipLabel({
    String? rawCode,
    String? rawWireCode,
    String? rawLabel,
  }) {
    final String effectiveCode = rawCode ?? rawWireCode ?? '';
    final String iso = extractCleanIsoCode(effectiveCode);
    if (iso.isEmpty) {
      return sanitizeRawLabel(rawLabel);
    }
    final String? zhName = _isoChineseNames[iso];
    if (zhName != null && zhName.isNotEmpty) {
      return '$iso $zhName';
    }
    return iso;
  }

  /// 构建用于即时搜索过滤的多维关键字列表（覆盖干净 ISO 码、中文货币名与清洗后标签，剥离脏前缀）。
  static List<String> buildSearchKeywords({
    String? rawCode,
    String? rawWireCode,
    String? rawLabel,
  }) {
    final String effectiveCode = rawCode ?? rawWireCode ?? '';
    final String iso = extractCleanIsoCode(effectiveCode);
    final String? zhName = _isoChineseNames[iso];
    final String cleanedLabel = sanitizeRawLabel(rawLabel);
    return <String>[
      if (iso.isNotEmpty) iso,
      if (zhName != null && zhName.isNotEmpty) zhName,
      if (cleanedLabel.isNotEmpty && cleanedLabel.toUpperCase() != iso)
        cleanedLabel,
    ];
  }

  /// 判断某币种是否属于「常用币种」分组。
  static bool isCommonCurrency(String rawCode) {
    final String iso = extractCleanIsoCode(rawCode);
    return commonPriorityIsoCodes.contains(iso);
  }

  /// 从服务端下发的原始 `wireCode` 列表中决议默认币种原始值（严格对齐 `G-M2-03` 继承优先级）：
  /// 1. 若显式提供了上级分组/账本上下文币种 `activeGroupDefaultCurrency`（如 `book_create` / `account_form`），
  ///    优先在候选中匹配其干净 ISO 码并返回对应的原始 `wireCode`；
  /// 2. 无上级币种上下文（如 `group_create`）或上级币种未在候选中命中时，优先匹配 `CNY` 并返回其原始 `wireCode`；
  /// 3. 否则退化返回列表第一项（列表为空时兜底返回继承币种或 `'CNY'`）。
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

  /// 将任意币种列表按「常用币种优先 + 其余按干净 ISO 字母序」排序，不丢失任何项且不篡改元素本身。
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

import 'package:meta/meta.dart';

/// 全球 195+ ISO-4217 & Unicode CLDR 币种展示标签清洗、中英双语权威字典、智能默认币种与全维度搜索辅助类（L4A 零外部依赖）。
///
/// 【工程约束 / 防误报】
/// 1. 服务端币种字典模板历史数据中可能混入脏前缀串（例如 `CURRENCYIDR`、`CURRENCY_IDR`、`currencyIdR`）；
///    本工具仅对 **UI 展示文本与本地搜索索引** 执行标准化还原（如中文展示为 `IDR · 印尼盾`，英文展示为 `IDR · Indonesian Rupiah`），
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

  /// Unicode CLDR 标准全球 195+ ISO-4217 现行及常见历史法定货币、离岸货币与贵金属/特别提款权简体中文权威名称字典。
  static const Map<String, String> _isoChineseNames = <String, String>{
    'AED': '阿联酋迪拉姆',
    'AFN': '阿富汗尼',
    'ALL': '阿尔巴尼亚列克',
    'AMD': '亚美尼亚德拉姆',
    'ANG': '荷属安的列斯盾',
    'AOA': '安哥拉宽扎',
    'ARS': '阿根廷比索',
    'AUD': '澳元',
    'AWG': '阿鲁巴弗罗林',
    'AZM': '阿塞拜疆马纳特 (1993–2006)',
    'AZN': '阿塞拜疆马纳特',
    'BAM': '波黑可兑换马克',
    'BBD': '巴巴多斯元',
    'BDT': '孟加拉塔卡',
    'BGN': '保加利亚列弗',
    'BHD': '巴林第纳尔',
    'BIF': '布隆迪法郎',
    'BMD': '百慕大元',
    'BND': '文莱元',
    'BOB': '玻利维亚诺',
    'BOV': '玻利维亚 Mvdol（资金）',
    'BRL': '巴西雷亚尔',
    'BSD': '巴哈马元',
    'BTC': '比特币',
    'BTN': '不丹努尔特鲁姆',
    'BWP': '博茨瓦纳普拉',
    'BYN': '白俄罗斯卢布',
    'BYR': '白俄罗斯卢布 (2000–2016)',
    'BZD': '伯利兹元',
    'CAD': '加元',
    'CDF': '刚果法郎',
    'CHE': '欧元 (WIR)',
    'CHF': '瑞士法郎',
    'CHW': '法郎 (WIR)',
    'CLF': '智利记账单位 (UF)',
    'CLP': '智利比索',
    'CNH': '离岸人民币',
    'CNY': '人民币',
    'COP': '哥伦比亚比索',
    'COU': '哥伦比亚实值单位',
    'CRC': '哥斯达黎加科朗',
    'CUC': '古巴可兑换比索',
    'CUP': '古巴比索',
    'CVE': '佛得角埃斯库多',
    'CYP': '塞浦路斯镑',
    'CZK': '捷克克朗',
    'DEM': '德国马克',
    'DJF': '吉布提法郎',
    'DKK': '丹麦克朗',
    'DOP': '多米尼加比索',
    'DZD': '阿尔及利亚第纳尔',
    'EEK': '爱沙尼亚克朗',
    'EGP': '埃及镑',
    'ERN': '厄立特里亚纳克法',
    'ETB': '埃塞俄比亚比尔',
    'EUR': '欧元',
    'FJD': '斐济元',
    'FKP': '福克兰群岛镑',
    'FRF': '法国法郎',
    'GBP': '英镑',
    'GEL': '格鲁吉亚拉里',
    'GGP': '根西岛镑',
    'GHS': '加纳塞地',
    'GIP': '直布罗陀镑',
    'GMD': '冈比亚达拉西',
    'GNF': '几内亚法郎',
    'GTQ': '危地马拉格查尔',
    'GYD': '圭亚那元',
    'HKD': '港币',
    'HNL': '洪都拉斯伦皮拉',
    'HRK': '克罗地亚库纳',
    'HTG': '海地古德',
    'HUF': '匈牙利福林',
    'IDR': '印尼盾',
    'ILS': '以色列新谢克尔',
    'IMP': '马恩岛镑',
    'INR': '印度卢比',
    'IQD': '伊拉克第纳尔',
    'IRR': '伊朗里亚尔',
    'ISK': '冰岛克朗',
    'ITL': '意大利里拉',
    'JEP': '泽西岛镑',
    'JMD': '牙买加元',
    'JOD': '约旦第纳尔',
    'JPY': '日元',
    'KES': '肯尼亚先令',
    'KGS': '吉尔吉斯斯坦索姆',
    'KHR': '柬埔寨瑞尔',
    'KMF': '科摩罗法郎',
    'KPW': '朝鲜元',
    'KRW': '韩元',
    'KWD': '科威特第纳尔',
    'KYD': '开曼群岛元',
    'KZT': '哈萨克斯坦坚戈',
    'LAK': '老挝基普',
    'LBP': '黎巴嫩镑',
    'LKR': '斯里兰卡卢比',
    'LRD': '利比里亚元',
    'LSL': '莱索托洛蒂',
    'LTL': '立陶宛立特',
    'LVL': '拉脱维亚拉特',
    'LYD': '利比亚第纳尔',
    'MAD': '摩洛哥迪拉姆',
    'MDL': '摩尔多瓦列伊',
    'MGA': '马达加斯加阿里亚里',
    'MKD': '北马其顿第纳尔',
    'MMK': '缅元',
    'MNT': '蒙古图格里克',
    'MOP': '澳门元',
    'MRO': '毛里塔尼亚乌吉亚 (1973–2017)',
    'MRU': '毛里塔尼亚乌吉亚',
    'MTL': '马耳他里拉',
    'MUR': '毛里求斯卢比',
    'MVR': '马尔代夫拉菲亚',
    'MWK': '马拉维克瓦查',
    'MXN': '墨西哥比索',
    'MXV': '墨西哥投资单位 (UDI)',
    'MYR': '马来西亚林吉特',
    'MZM': '旧莫桑比克梅蒂卡尔',
    'MZN': '莫桑比克梅蒂卡尔',
    'NAD': '纳米比亚元',
    'NGN': '尼日利亚奈拉',
    'NIO': '尼加拉瓜科多巴',
    'NOK': '挪威克朗',
    'NPR': '尼泊尔卢比',
    'NZD': '新西兰元',
    'OMR': '阿曼里亚尔',
    'PAB': '巴拿马巴波亚',
    'PEN': '秘鲁索尔',
    'PGK': '巴布亚新几内亚基那',
    'PHP': '菲律宾比索',
    'PKR': '巴基斯坦卢比',
    'PLN': '波兰兹罗提',
    'PYG': '巴拉圭瓜拉尼',
    'QAR': '卡塔尔里亚尔',
    'ROL': '旧罗马尼亚列伊',
    'RON': '罗马尼亚列伊',
    'RSD': '塞尔维亚第纳尔',
    'RUB': '俄罗斯卢布',
    'RWF': '卢旺达法郎',
    'SAR': '沙特里亚尔',
    'SBD': '所罗门群岛元',
    'SCR': '塞舌尔卢比',
    'SDD': '旧苏丹第纳尔',
    'SDG': '苏丹镑',
    'SEK': '瑞典克朗',
    'SGD': '新加坡元',
    'SHP': '圣赫勒拿群岛磅',
    'SIT': '斯洛文尼亚托拉尔',
    'SKK': '斯洛伐克克朗',
    'SLE': '塞拉利昂新利昂',
    'SLL': '塞拉利昂利昂',
    'SOS': '索马里先令',
    'SRD': '苏里南元',
    'SSP': '南苏丹镑',
    'STD': '圣多美和普林西比多布拉 (1977–2017)',
    'STN': '圣多美和普林西比多布拉',
    'SVC': '萨尔瓦多科朗',
    'SYP': '叙利亚镑',
    'SZL': '斯威士兰里兰吉尼',
    'THB': '泰铢',
    'TJS': '塔吉克斯坦索莫尼',
    'TMM': '土库曼斯坦马纳特 (1993–2009)',
    'TMT': '土库曼斯坦马纳特',
    'TND': '突尼斯第纳尔',
    'TOP': '汤加潘加',
    'TRL': '旧土耳其里拉',
    'TRY': '土耳其里拉',
    'TTD': '特立尼达和多巴哥元',
    'TWD': '新台币',
    'TZS': '坦桑尼亚先令',
    'UAH': '乌克兰格里夫纳',
    'UGX': '乌干达先令',
    'USD': '美元',
    'USN': '美元（次日资金）',
    'UYI': '乌拉圭比索（索引单位）',
    'UYU': '乌拉圭比索',
    'UYW': '乌拉圭名义工资指数单位',
    'UZS': '乌兹别克斯坦苏姆',
    'VED': '委内瑞拉数字玻利瓦尔',
    'VEF': '委内瑞拉强势玻利瓦尔 (2008–2018)',
    'VES': '委内瑞拉玻利瓦尔',
    'VND': '越南盾',
    'VUV': '瓦努阿图瓦图',
    'WST': '萨摩亚塔拉',
    'XAF': '中非金融合作法郎',
    'XAG': '白银',
    'XAU': '黄金',
    'XBA': '欧洲复合单位',
    'XBB': '欧洲货币单位',
    'XBC': '欧洲记账单位 (XBC)',
    'XBD': '欧洲记账单位 (XBD)',
    'XCD': '东加勒比元',
    'XCG': '加勒比盾',
    'XDR': '特别提款权',
    'XOF': '西非金融合作法郎',
    'XPD': '钯金',
    'XPF': '太平洋法郎',
    'XPT': '铂金',
    'XSU': '苏克雷区域结算单位',
    'XUA': '非洲开发银行记账单位',
    'YER': '也门里亚尔',
    'ZAR': '南非兰特',
    'ZMK': '赞比亚克瓦查 (1968–2012)',
    'ZMW': '赞比亚克瓦查',
    'ZWD': '旧津巴布韦元',
    'ZWG': '津巴布韦金元',
    'ZWL': '津巴布韦元',
    'ZWR': '津巴布韦元 (2008)',
  };

  /// Unicode CLDR 标准全球 195+ ISO-4217 英文权威名称字典（1:1 严格对齐 `_isoChineseNames`）。
  static const Map<String, String> _isoEnglishNames = <String, String>{
    'AED': 'UAE Dirham',
    'AFN': 'Afghan Afghani',
    'ALL': 'Albanian Lek',
    'AMD': 'Armenian Dram',
    'ANG': 'Netherlands Antillean Guilder',
    'AOA': 'Angolan Kwanza',
    'ARS': 'Argentine Peso',
    'AUD': 'Australian Dollar',
    'AWG': 'Aruban Florin',
    'AZM': 'Azerbaijani Manat (1993–2006)',
    'AZN': 'Azerbaijani Manat',
    'BAM': 'Bosnia-Herzegovina Convertible Mark',
    'BBD': 'Barbadian Dollar',
    'BDT': 'Bangladeshi Taka',
    'BGN': 'Bulgarian Lev',
    'BHD': 'Bahraini Dinar',
    'BIF': 'Burundian Franc',
    'BMD': 'Bermudan Dollar',
    'BND': 'Brunei Dollar',
    'BOB': 'Bolivian Boliviano',
    'BOV': 'Bolivian Mvdol',
    'BRL': 'Brazilian Real',
    'BSD': 'Bahamian Dollar',
    'BTC': 'Bitcoin',
    'BTN': 'Bhutanese Ngultrum',
    'BWP': 'Botswanan Pula',
    'BYN': 'Belarusian Ruble',
    'BYR': 'Belarusian Ruble (2000–2016)',
    'BZD': 'Belize Dollar',
    'CAD': 'Canadian Dollar',
    'CDF': 'Congolese Franc',
    'CHE': 'WIR Euro',
    'CHF': 'Swiss Franc',
    'CHW': 'WIR Franc',
    'CLF': 'Chilean Unit of Account (UF)',
    'CLP': 'Chilean Peso',
    'CNH': 'Chinese Yuan (Offshore)',
    'CNY': 'Chinese Yuan',
    'COP': 'Colombian Peso',
    'COU': 'Colombian Real Value Unit',
    'CRC': 'Costa Rican Colon',
    'CUC': 'Cuban Convertible Peso',
    'CUP': 'Cuban Peso',
    'CVE': 'Cape Verdean Escudo',
    'CYP': 'Cypriot Pound',
    'CZK': 'Czech Koruna',
    'DEM': 'German Mark',
    'DJF': 'Djiboutian Franc',
    'DKK': 'Danish Krone',
    'DOP': 'Dominican Peso',
    'DZD': 'Algerian Dinar',
    'EEK': 'Estonian Kroon',
    'EGP': 'Egyptian Pound',
    'ERN': 'Eritrean Nakfa',
    'ETB': 'Ethiopian Birr',
    'EUR': 'Euro',
    'FJD': 'Fijian Dollar',
    'FKP': 'Falkland Islands Pound',
    'FRF': 'French Franc',
    'GBP': 'British Pound',
    'GEL': 'Georgian Lari',
    'GGP': 'Guernsey Pound',
    'GHS': 'Ghanaian Cedi',
    'GIP': 'Gibraltar Pound',
    'GMD': 'Gambian Dalasi',
    'GNF': 'Guinean Franc',
    'GTQ': 'Guatemalan Quetzal',
    'GYD': 'Guyanaese Dollar',
    'HKD': 'Hong Kong Dollar',
    'HNL': 'Honduran Lempira',
    'HRK': 'Croatian Kuna',
    'HTG': 'Haitian Gourde',
    'HUF': 'Hungarian Forint',
    'IDR': 'Indonesian Rupiah',
    'ILS': 'Israeli New Shekel',
    'IMP': 'Manx Pound',
    'INR': 'Indian Rupee',
    'IQD': 'Iraqi Dinar',
    'IRR': 'Iranian Rial',
    'ISK': 'Icelandic Krona',
    'ITL': 'Italian Lira',
    'JEP': 'Jersey Pound',
    'JMD': 'Jamaican Dollar',
    'JOD': 'Jordanian Dinar',
    'JPY': 'Japanese Yen',
    'KES': 'Kenyan Shilling',
    'KGS': 'Kyrgystani Som',
    'KHR': 'Cambodian Riel',
    'KMF': 'Comorian Franc',
    'KPW': 'North Korean Won',
    'KRW': 'South Korean Won',
    'KWD': 'Kuwaiti Dinar',
    'KYD': 'Cayman Islands Dollar',
    'KZT': 'Kazakhstani Tenge',
    'LAK': 'Laotian Kip',
    'LBP': 'Lebanese Pound',
    'LKR': 'Sri Lankan Rupee',
    'LRD': 'Liberian Dollar',
    'LSL': 'Lesotho Loti',
    'LTL': 'Lithuanian Litas',
    'LVL': 'Latvian Lats',
    'LYD': 'Libyan Dinar',
    'MAD': 'Moroccan Dirham',
    'MDL': 'Moldovan Leu',
    'MGA': 'Malagasy Ariary',
    'MKD': 'Macedonian Denar',
    'MMK': 'Myanmar Kyat',
    'MNT': 'Mongolian Tugrik',
    'MOP': 'Macanese Pataca',
    'MRO': 'Mauritanian Ouguiya (1973–2017)',
    'MRU': 'Mauritanian Ouguiya',
    'MTL': 'Maltese Lira',
    'MUR': 'Mauritian Rupee',
    'MVR': 'Maldivian Rufiyaa',
    'MWK': 'Malawian Kwacha',
    'MXN': 'Mexican Peso',
    'MXV': 'Mexican Investment Unit',
    'MYR': 'Malaysian Ringgit',
    'MZM': 'Mozambican Metical (1980–2006)',
    'MZN': 'Mozambican Metical',
    'NAD': 'Namibian Dollar',
    'NGN': 'Nigerian Naira',
    'NIO': 'Nicaraguan Cordoba',
    'NOK': 'Norwegian Krone',
    'NPR': 'Nepalese Rupee',
    'NZD': 'New Zealand Dollar',
    'OMR': 'Omani Rial',
    'PAB': 'Panamanian Balboa',
    'PEN': 'Peruvian Sol',
    'PGK': 'Papua New Guinean Kina',
    'PHP': 'Philippine Peso',
    'PKR': 'Pakistani Rupee',
    'PLN': 'Polish Zloty',
    'PYG': 'Paraguayan Guarani',
    'QAR': 'Qatari Rial',
    'ROL': 'Romanian Leu (1952–2006)',
    'RON': 'Romanian Leu',
    'RSD': 'Serbian Dinar',
    'RUB': 'Russian Ruble',
    'RWF': 'Rwandan Franc',
    'SAR': 'Saudi Riyal',
    'SBD': 'Solomon Islands Dollar',
    'SCR': 'Seychellois Rupee',
    'SDD': 'Sudanese Dinar (1992–2007)',
    'SDG': 'Sudanese Pound',
    'SEK': 'Swedish Krona',
    'SGD': 'Singapore Dollar',
    'SHP': 'St. Helena Pound',
    'SIT': 'Slovenian Tolar',
    'SKK': 'Slovak Koruna',
    'SLE': 'Sierra Leonean Leone',
    'SLL': 'Sierra Leonean Leone (1964–2022)',
    'SOS': 'Somali Shilling',
    'SRD': 'Surinamese Dollar',
    'SSP': 'South Sudanese Pound',
    'STD': 'Sao Tome & Principe Dobra (1977–2017)',
    'STN': 'Sao Tome & Principe Dobra',
    'SVC': 'Salvadoran Colon',
    'SYP': 'Syrian Pound',
    'SZL': 'Swazi Lilangeni',
    'THB': 'Thai Baht',
    'TJS': 'Tajikistani Somoni',
    'TMM': 'Turkmenistani Manat (1993–2009)',
    'TMT': 'Turkmenistani Manat',
    'TND': 'Tunisian Dinar',
    'TOP': 'Tongan Paʻanga',
    'TRL': 'Turkish Lira (1922–2005)',
    'TRY': 'Turkish Lira',
    'TTD': 'Trinidad & Tobago Dollar',
    'TWD': 'New Taiwan Dollar',
    'TZS': 'Tanzanian Shilling',
    'UAH': 'Ukrainian Hryvnia',
    'UGX': 'Ugandan Shilling',
    'USD': 'US Dollar',
    'USN': 'US Dollar (Next day)',
    'UYI': 'Uruguayan Peso (Indexed Units)',
    'UYU': 'Uruguayan Peso',
    'UYW': 'Uruguayan Nominal Wage Index Unit',
    'UZS': 'Uzbekistani Som',
    'VED': 'Venezuelan Bolivar Digital',
    'VEF': 'Venezuelan Bolivar (2008–2018)',
    'VES': 'Venezuelan Bolivar',
    'VND': 'Vietnamese Dong',
    'VUV': 'Vanuatu Vatu',
    'WST': 'Samoan Tala',
    'XAF': 'Central African CFA Franc',
    'XAG': 'Silver',
    'XAU': 'Gold',
    'XBA': 'European Composite Unit',
    'XBB': 'European Monetary Unit',
    'XBC': 'European Unit of Account (XBC)',
    'XBD': 'European Unit of Account (XBD)',
    'XCD': 'East Caribbean Dollar',
    'XCG': 'Caribbean Guilder',
    'XDR': 'Special Drawing Rights',
    'XOF': 'West African CFA Franc',
    'XPD': 'Palladium',
    'XPF': 'CFP Franc',
    'XPT': 'Platinum',
    'XSU': 'Sucre',
    'XUA': 'ADB Unit of Account',
    'YER': 'Yemeni Rial',
    'ZAR': 'South African Rand',
    'ZMK': 'Zambian Kwacha (1968–2012)',
    'ZMW': 'Zambian Kwacha',
    'ZWD': 'Zimbabwean Dollar (1980–2008)',
    'ZWG': 'Zimbabwean Gold',
    'ZWL': 'Zimbabwean Dollar',
    'ZWR': 'Zimbabwean Dollar (2008)',
  };

  /// 已收录标准币种数量（只读，供门禁与诊断校验）。
  static int get supportedCurrencyCount => _isoChineseNames.length;

  /// 已收录标准币种 ISO 代码只读集合。
  static Iterable<String> get supportedIsoCodes => _isoChineseNames.keys;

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

  /// 查询标准 ISO 货币代码对应的权威简体中文名（未收录币种返回 `null`）。
  static String? chineseNameForIso(String rawOrIsoCode) {
    final String iso = extractCleanIsoCode(rawOrIsoCode);
    return _isoChineseNames[iso];
  }

  /// 查询标准 ISO 货币代码对应的标准英文名（未收录币种返回 `null`）。
  static String? englishNameForIso(String rawOrIsoCode) {
    final String iso = extractCleanIsoCode(rawOrIsoCode);
    return _isoEnglishNames[iso];
  }

  /// 按当前应用语言代码（`'zh'` / `'en'`）返回本地化货币名称。
  static String? localizedNameForIso(
    String rawOrIsoCode, {
    String languageCode = 'zh',
  }) {
    final bool isEn = languageCode.trim().toLowerCase().startsWith('en');
    return isEn
        ? englishNameForIso(rawOrIsoCode)
        : chineseNameForIso(rawOrIsoCode);
  }

  /// 返回人性化纯币种名称（告别生硬裸 `CNY`）：
  /// - `zh`：`人民币`、`美元`、`港币`、`欧元`
  /// - `en`：`Chinese Yuan`、`US Dollar`、`Hong Kong Dollar`、`Euro`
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

  /// 将 ISO-4217 货币代码解析为符合 Apple HIG 金融习惯的标准货币符号（告别生硬 `CNY 3,935,250.00`）。
  ///
  /// 当处于跨币种混排场景时可开启 [disambiguateUsd] 将 `USD` 显式渲染为 `US$`。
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

  /// 生成面向用户的标准双语自适应展示标签：
  /// - `zh`（默认）：`AFN · 阿富汗尼`、`IDR · 印尼盾`
  /// - `en`：`AFN · Afghan Afghani`、`IDR · Indonesian Rupiah`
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
    final String? localizedName = isEn
        ? _isoEnglishNames[iso]
        : _isoChineseNames[iso];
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
    final bool isEn = languageCode.trim().toLowerCase().startsWith('en');
    if (iso.isEmpty) {
      return sanitizeRawLabel(rawLabel);
    }
    final String? localizedName = isEn
        ? _isoEnglishNames[iso]
        : _isoChineseNames[iso];
    if (localizedName != null && localizedName.isNotEmpty) {
      return '$iso $localizedName';
    }
    return iso;
  }

  /// 构建用于即时搜索过滤的多维关键字列表（同时覆盖干净 ISO 码、简体中文名、标准英文名与清洗后标签，剥离脏前缀）。
  static List<String> buildSearchKeywords({
    String? rawCode,
    String? rawWireCode,
    String? rawLabel,
  }) {
    final String effectiveCode = rawCode ?? rawWireCode ?? '';
    final String iso = extractCleanIsoCode(effectiveCode);
    final String? zhName = _isoChineseNames[iso];
    final String? enName = _isoEnglishNames[iso];
    final String cleanedLabel = sanitizeRawLabel(rawLabel);
    return <String>[
      if (iso.isNotEmpty) iso,
      if (zhName != null && zhName.isNotEmpty) zhName,
      if (enName != null && enName.isNotEmpty) enName,
      if (cleanedLabel.isNotEmpty &&
          cleanedLabel.toUpperCase() != iso &&
          cleanedLabel != zhName &&
          cleanedLabel != enName)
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

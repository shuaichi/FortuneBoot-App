import 'dart:convert';
import 'dart:typed_data';

import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/money/decimal_money.dart';
import 'package:meta/meta.dart';

/// 服务端 `TreeUtil` 分类与标签树唯一合法根节点 `parentId` 常量（对齐《卷 B-02 §4.2》与门禁 `G-M2-04`）。
///
/// 【工程约束 / 防误报】创建或修改一级根节点时，客户端必须显式序列化整型 `-1`，**绝对禁止传 `0` 或 `null`**！
const int kDictionaryRootParentId = -1;

/// 分类树与标签树最大嵌套深度上限（`L1 -> L2 -> L3`，严格 `3` 级封顶）。
const int kMaxDictionaryTreeDepth = 3;

/// 未绑定家庭/协作成员的账单明细全局唯一标准兜底文案（对齐《卷 B-02 §4.2 View 3.4》）。
const String kUnassignedMemberLabelZh = '未指定';
const String kUnassignedMemberLabelEn = 'Unassigned';

/// 四类账本级主数据字典域枚举（对应 Views 3.1 ~ 3.4）。
enum DictionaryDomainKind {
  category(
    wireSegment: 'category',
    labelZh: '收支分类',
    shortTabZh: '分类树',
    idJsonKey: 'categoryId',
    nameJsonKey: 'categoryName',
    viewCode: 'View 3.1',
    isTreeStructured: true,
    supportsExpenseSwitch: false,
    supportsIncomeSwitch: false,
    supportsTransferSwitch: false,
  ),
  tag(
    wireSegment: 'tag',
    labelZh: '交易标签',
    shortTabZh: '标签树',
    idJsonKey: 'tagId',
    nameJsonKey: 'tagName',
    viewCode: 'View 3.2',
    isTreeStructured: true,
    supportsExpenseSwitch: true,
    supportsIncomeSwitch: true,
    supportsTransferSwitch: true,
  ),
  payee(
    wireSegment: 'payee',
    labelZh: '交易对象',
    shortTabZh: '交易对象',
    idJsonKey: 'payeeId',
    nameJsonKey: 'payeeName',
    viewCode: 'View 3.3',
    isTreeStructured: false,
    supportsExpenseSwitch: true,
    supportsIncomeSwitch: true,
    supportsTransferSwitch: false,
  ),
  member(
    wireSegment: 'member',
    labelZh: '账本成员',
    shortTabZh: '账本成员',
    idJsonKey: 'memberId',
    nameJsonKey: 'memberName',
    viewCode: 'View 3.4',
    isTreeStructured: false,
    supportsExpenseSwitch: false,
    supportsIncomeSwitch: false,
    supportsTransferSwitch: false,
  );

  const DictionaryDomainKind({
    required this.wireSegment,
    required this.labelZh,
    required this.shortTabZh,
    required this.idJsonKey,
    required this.nameJsonKey,
    required this.viewCode,
    required this.isTreeStructured,
    required this.supportsExpenseSwitch,
    required this.supportsIncomeSwitch,
    required this.supportsTransferSwitch,
  });

  final String wireSegment;
  final String labelZh;
  final String shortTabZh;

  String get labelEn => switch (this) {
        DictionaryDomainKind.category => 'Categories',
        DictionaryDomainKind.tag => 'Tags',
        DictionaryDomainKind.payee => 'Payees',
        DictionaryDomainKind.member => 'Members',
      };

  String get shortTabEn => labelEn;

  String labelForLocale(String languageCode) =>
      languageCode.trim().toLowerCase().startsWith('en') ? labelEn : labelZh;

  String shortTabForLocale(String languageCode) =>
      languageCode.trim().toLowerCase().startsWith('en')
          ? shortTabEn
          : shortTabZh;
  final String idJsonKey;
  final String nameJsonKey;
  final String viewCode;
  final bool isTreeStructured;
  final bool supportsExpenseSwitch;
  final bool supportsIncomeSwitch;
  final bool supportsTransferSwitch;
}

/// 分类收支类型枚举（`1 支出分类` / `2 收入分类`，对齐服务端 `CategoryTypeEnum`）。
enum CategoryTypeEnum {
  expense(1, '支出分类', 'Expense Categories'),
  income(2, '收入分类', 'Income Categories');

  const CategoryTypeEnum(this.code, this.labelZh, this.labelEn);

  final int code;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String languageCode) =>
      languageCode.trim().toLowerCase().startsWith('en') ? labelEn : labelZh;

  static CategoryTypeEnum fromCode(int? raw) {
    return raw == 2 ? CategoryTypeEnum.income : CategoryTypeEnum.expense;
  }
}

/// 6 类主数据回收站全域治理维度（分组级：① 账本、② 资金账户；账本级：③ 分类、④ 标签、⑤ 交易对象、⑥ 成员）。
enum MasterRecycleBinDomain {
  books('账本回收站', 'Books Trash', true),
  accounts('账户回收站', 'Accounts Trash', true),
  categories('分类回收站', 'Categories Trash', false),
  tags('标签回收站', 'Tags Trash', false),
  payees('商户回收站', 'Payees Trash', false),
  members('成员回收站', 'Members Trash', false);

  const MasterRecycleBinDomain(this.labelZh, this.labelEn, this.isGroupScoped);

  final String labelZh;
  final String labelEn;
  final bool isGroupScoped;

  String labelForLocale(String languageCode) =>
      languageCode.trim().toLowerCase().startsWith('en') ? labelEn : labelZh;

  DictionaryDomainKind? get dictionaryKind => switch (this) {
        MasterRecycleBinDomain.categories => DictionaryDomainKind.category,
        MasterRecycleBinDomain.tags => DictionaryDomainKind.tag,
        MasterRecycleBinDomain.payees => DictionaryDomainKind.payee,
        MasterRecycleBinDomain.members => DictionaryDomainKind.member,
        MasterRecycleBinDomain.books || MasterRecycleBinDomain.accounts => null,
      };
}

/// `#9 dict_form` 上级父节点候选摘要（严格仅收录深度为 `L1` 或 `L2` 的有效同类型节点，杜绝选 `L3` 产生第 4 级）。
@immutable
class ParentSelectorCandidateDto extends Equatable {
  const ParentSelectorCandidateDto({
    required this.nodeId,
    required this.parentId,
    required this.depth,
    required this.name,
    required this.breadcrumbPath,
    this.categoryType,
    this.enable = true,
  });

  final int nodeId;
  final int parentId;

  /// 父候选节点自身层级（仅允许 `1` 或 `2`，选中后新建子节点层级为 `depth + 1 <= 3`）。
  final int depth;
  final String name;
  final String breadcrumbPath;
  final CategoryTypeEnum? categoryType;
  final bool enable;

  @override
  List<Object?> get props => <Object?>[
        nodeId,
        parentId,
        depth,
        name,
        breadcrumbPath,
        categoryType,
        enable,
      ];
}

/// 四类字典条目完整快照（供 `#9 dict_form` 编辑态执行 100% 全字段合并回传，防止仅改名把 `icon/sort/enable/remark` 抹空）。
@immutable
class DictionaryItemSnapshotDto extends Equatable {
  const DictionaryItemSnapshotDto({
    required this.domain,
    required this.bookId,
    required this.recordId,
    required this.name,
    this.parentId = kDictionaryRootParentId,
    this.depth = 1,
    this.maxSubtreeRelativeDepth = 0,
    this.hasChildren = false,
    this.categoryType = CategoryTypeEnum.expense,
    this.icon,
    this.sort = 0,
    this.enable = true,
    this.canExpense = true,
    this.canIncome = true,
    this.canTransfer = true,
    this.remark = '',
    this.recycleBin = false,
    this.breadcrumbPath = '',
  });

  final DictionaryDomainKind domain;
  final int bookId;
  final int recordId;
  final String name;
  final int parentId;

  /// 当前节点所处深度（`1 = L1 根`, `2 = L2 二级`, `3 = L3 三级`）。
  final int depth;

  /// 当前节点向下挂载的最大子孙相对深度（无子节点为 `0`，含直接子节点为 `1`，含孙子节点为 `2`）。
  /// 编辑父节点时必须满足 `newDepth + maxSubtreeRelativeDepth <= 3`，严防搬移父节点撑破 `L3` 上限。
  final int maxSubtreeRelativeDepth;
  final bool hasChildren;
  final CategoryTypeEnum categoryType;
  final String? icon;
  final int sort;
  final bool enable;
  final bool canExpense;
  final bool canIncome;
  final bool canTransfer;
  final String remark;
  final bool recycleBin;
  final String breadcrumbPath;

  @override
  List<Object?> get props => <Object?>[
        domain,
        bookId,
        recordId,
        name,
        parentId,
        depth,
        maxSubtreeRelativeDepth,
        hasChildren,
        categoryType,
        icon,
        sort,
        enable,
        canExpense,
        canIncome,
        canTransfer,
        remark,
        recycleBin,
        breadcrumbPath,
      ];
}

/// 常用主数据字典标准 Iconify 键名预设目录（全部严格 `<= 64` 字符，零野生色，与 19 张内置图标互补）。
@immutable
final class DictionaryIconPresetCatalog {
  const DictionaryIconPresetCatalog._();

  static const List<(String, String)> presets = <(String, String)>[
    ('mdi:food-fork-drink', '餐饮'),
    ('mdi:cart-outline', '购物'),
    ('mdi:train-car', '交通'),
    ('mdi:home-city-outline', '居家'),
    ('mdi:medical-bag', '医疗'),
    ('mdi:school-outline', '教育'),
    ('mdi:cash-plus', '薪资'),
    ('mdi:tag-outline', '标签'),
    ('mdi:storefront-outline', '商户'),
    ('mdi:account-outline', '成员'),
  ];

  static const Map<String, String> _presetLabelsEn = <String, String>{
    'mdi:food-fork-drink': 'Dining',
    'mdi:cart-outline': 'Shopping',
    'mdi:train-car': 'Transit',
    'mdi:home-city-outline': 'Housing',
    'mdi:medical-bag': 'Medical',
    'mdi:school-outline': 'Education',
    'mdi:cash-plus': 'Salary',
    'mdi:tag-outline': 'Tag',
    'mdi:storefront-outline': 'Payee',
    'mdi:account-outline': 'Member',
  };

  static String labelForPreset(String iconKey, String fallbackZh, String languageCode) {
    if (languageCode.trim().toLowerCase().startsWith('en')) {
      return _presetLabelsEn[iconKey] ?? fallbackZh;
    }
    return fallbackZh;
  }
}

/// 附件文件大类枚举（供账单详情与归物灯箱精确分流 `88x88pt` 图像缩略图 vs Apple Files 风格文件卡片）。
enum FortuneAttachmentFileKind {
  image,
  pdf,
  archive,
  spreadsheet,
  document,
  genericFile,
}

/// 服务端 `FortuneFileVo` JSON + Base64 票据/铭牌/文档附件安全值对象（对齐《卷 B-02 §5 第三段 & §6.4 #12》与 `UI-P7A` 规格 2）。
///
/// 【工程约束 / 防误报】
/// 1. 服务端通过 `ResponseDTO<List<FortuneFileVo>>` 返回 JSON 对象（`fileData` 为 Base64 编码字节串），兼容纯 Base64、多行换行 Base64、URL-safe Base64、缺省 `=` 填充以及 `data:<mime>;base64,...` URI；
/// 2. 精确按 MIME `image/*`、图像后缀（`jpg/jpeg/png/gif/bmp/webp`）或 PNG/JPEG/GIF/WEBP/BMP 字节头魔数判定 [isRasterImage]：
///    绝不将 `.zip/.rar/.7z/.xlsx/.xls/.csv/.docx/.doc/.txt` 等非图像文件误判为光栅图像送入 `Image.memory` 解码报错！
@immutable
class FortuneFileVo extends Equatable {
  const FortuneFileVo({
    required this.fileId,
    required this.contentType,
    required this.fileDataBase64,
    required this.sizeBytes,
    required this.originalName,
    this.billId,
    this.goodsKeeperId,
  });

  factory FortuneFileVo.fromJson(Map<String, Object?> json) {
    final String rawB64 = (json['fileData'] ??
                json['data'] ??
                json['fileDataBase64'] ??
                json['base64Data'])
            ?.toString()
            .trim() ??
        '';
    String rawMime =
        (json['contentType'] ?? json['mimeType'])?.toString().trim() ?? '';
    if ((rawMime.isEmpty || rawMime.toLowerCase() == 'application/octet-stream') &&
        rawB64.toLowerCase().startsWith('data:')) {
      final int semiIdx = rawB64.indexOf(';');
      final int commaIdx = rawB64.indexOf(',');
      final int endIdx = (semiIdx > 5 && (commaIdx < 0 || semiIdx < commaIdx))
          ? semiIdx
          : commaIdx;
      if (endIdx > 5) {
        final String uriMime = rawB64.substring(5, endIdx).trim();
        if (uriMime.isNotEmpty) {
          rawMime = uriMime;
        }
      }
    }
    final String rawName =
        (json['originalName'] ?? json['fileName'] ?? json['name'])
                ?.toString()
                .trim() ??
            'attachment';
    return FortuneFileVo(
      fileId: _parseInt(json['fileId'] ?? json['id']) ?? 0,
      contentType: rawMime.isEmpty ? 'application/octet-stream' : rawMime,
      fileDataBase64: rawB64,
      sizeBytes:
          _parseInt(json['size'] ?? json['fileSize'] ?? json['sizeBytes']) ?? 0,
      originalName: rawName.isEmpty ? 'attachment' : rawName,
      billId: _parseInt(json['billId']),
      goodsKeeperId: _parseInt(json['goodsKeeperId']),
    );
  }

  static const Set<String> supported7Extensions = <String>{
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
    'bmp',
    'pdf',
  };

  static const Set<String> rasterImageExtensions = <String>{
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
    'bmp',
  };

  static const Set<String> _archiveExtensions = <String>{
    'zip',
    'rar',
    '7z',
    'tar',
    'gz',
  };

  static const Set<String> _spreadsheetExtensions = <String>{
    'xlsx',
    'xls',
    'csv',
  };

  static const Set<String> _documentExtensions = <String>{
    'docx',
    'doc',
    'txt',
    'rtf',
    'md',
  };

  final int fileId;
  final String contentType;
  final String fileDataBase64;
  final int sizeBytes;
  final String originalName;
  final int? billId;
  final int? goodsKeeperId;

  String get normalizedExtension {
    final int dotIdx = originalName.lastIndexOf('.');
    if (dotIdx < 0 || dotIdx == originalName.length - 1) {
      if (contentType.toLowerCase().contains('application/pdf') ||
          contentType.toLowerCase().endsWith('/pdf')) {
        return 'pdf';
      }
      return '';
    }
    return originalName.substring(dotIdx + 1).trim().toLowerCase();
  }

  bool get isPdf =>
      contentType.toLowerCase().contains('application/pdf') ||
      contentType.toLowerCase().endsWith('/pdf') ||
      originalName.toLowerCase().endsWith('.pdf');

  /// 检测字节头魔数是否属于标准光栅图像（PNG / JPEG / GIF / WEBP / BMP）。
  static bool hasRasterImageMagicBytes(Uint8List? bytes) {
    if (bytes == null || bytes.length < 4) {
      return false;
    }
    // PNG: 89 50 4E 47
    if (bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return true;
    }
    // JPEG: FF D8 FF
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return true;
    }
    // GIF: 'GIF8' (47 49 46 38)
    if (bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x38) {
      return true;
    }
    // BMP: 'BM' (42 4D)
    if (bytes[0] == 0x42 && bytes[1] == 0x4D) {
      return true;
    }
    // WEBP: 'RIFF' .... 'WEBP'
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return true;
    }
    return false;
  }

  /// 仅当 MIME 为 `image/*`、扩展名为明确光栅图片后缀，或无扩展名但字节魔数为图片头时返回 `true`。
  bool get isRasterImage {
    if (isPdf) {
      return false;
    }
    final String lowerMime =
        contentType.trim().toLowerCase().split(';').first.trim();
    if (lowerMime.startsWith('image/')) {
      return true;
    }
    final String ext = normalizedExtension;
    if (rasterImageExtensions.contains(ext)) {
      return true;
    }
    if (ext.isNotEmpty) {
      return false;
    }
    if (lowerMime.isEmpty || lowerMime == 'application/octet-stream') {
      return hasRasterImageMagicBytes(tryDecodeBytes());
    }
    return false;
  }

  FortuneAttachmentFileKind get fileKind {
    if (isRasterImage) {
      return FortuneAttachmentFileKind.image;
    }
    if (isPdf) {
      return FortuneAttachmentFileKind.pdf;
    }
    final String ext = normalizedExtension;
    final String lowerMime = contentType.toLowerCase();
    if (_archiveExtensions.contains(ext) ||
        lowerMime.contains('zip') ||
        lowerMime.contains('rar') ||
        lowerMime.contains('7z') ||
        lowerMime.contains('compressed')) {
      return FortuneAttachmentFileKind.archive;
    }
    if (_spreadsheetExtensions.contains(ext) ||
        lowerMime.contains('spreadsheet') ||
        lowerMime.contains('excel') ||
        lowerMime.contains('csv')) {
      return FortuneAttachmentFileKind.spreadsheet;
    }
    if (_documentExtensions.contains(ext) ||
        lowerMime.contains('word') ||
        lowerMime.startsWith('text/')) {
      return FortuneAttachmentFileKind.document;
    }
    return FortuneAttachmentFileKind.genericFile;
  }

  /// Apple Files 风格 `36x36pt` 徽标短码（如 `PDF`、`ZIP`、`XLS`、`DOC`、`FILE`）。
  String get badgeShortCode {
    final String ext = normalizedExtension.toUpperCase();
    return switch (fileKind) {
      FortuneAttachmentFileKind.image => ext.isEmpty ? 'IMG' : ext,
      FortuneAttachmentFileKind.pdf => 'PDF',
      FortuneAttachmentFileKind.archive =>
        (ext == 'RAR' || ext == '7Z') ? ext : 'ZIP',
      FortuneAttachmentFileKind.spreadsheet => ext == 'CSV' ? 'CSV' : 'XLS',
      FortuneAttachmentFileKind.document => ext == 'TXT' ? 'TXT' : 'DOC',
      FortuneAttachmentFileKind.genericFile =>
        (ext.isNotEmpty && ext.length <= 4) ? ext : 'FILE',
    };
  }

  int get effectiveSizeBytes {
    if (sizeBytes > 0) {
      return sizeBytes;
    }
    return tryDecodeBytes()?.length ?? 0;
  }

  static String formatByteCount(int bytes) {
    if (bytes <= 0) {
      return '0 B';
    }
    if (bytes < 1024) {
      return '$bytes B';
    }
    if (bytes < 1024 * 1024) {
      final double kb = bytes / 1024.0;
      return kb >= 100.0
          ? '${kb.round()} KB'
          : '${kb.toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024.0 * 1024.0)).toStringAsFixed(2)} MB';
  }

  String get formattedSizeText => formatByteCount(effectiveSizeBytes);

  /// 安全解码 Base64 字节数组（兼容 `data:<mime>;base64,`、多行空白符、URL-safe `-`/`_` 与缺失 `=` 填充）；损坏 Base64 返回 `null` 永不崩溃。
  Uint8List? tryDecodeBytes() {
    String cleaned = fileDataBase64.trim();
    if (cleaned.isEmpty) {
      return null;
    }
    final int commaIdx = cleaned.indexOf(',');
    if (cleaned.toLowerCase().startsWith('data:') && commaIdx >= 0) {
      cleaned = cleaned.substring(commaIdx + 1);
    }
    cleaned = cleaned
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll('-', '+')
        .replaceAll('_', '/');
    if (cleaned.isEmpty) {
      return null;
    }
    final int mod4 = cleaned.length % 4;
    if (mod4 == 1) {
      return null;
    }
    if (mod4 == 2) {
      cleaned = '$cleaned==';
    } else if (mod4 == 3) {
      cleaned = '$cleaned=';
    }
    try {
      final Uint8List bytes = base64Decode(cleaned);
      return bytes.isEmpty ? null : bytes;
    } on FormatException {
      return null;
    }
  }

  @override
  List<Object?> get props => <Object?>[
        fileId,
        contentType,
        fileDataBase64,
        sizeBytes,
        originalName,
        billId,
        goodsKeeperId,
      ];
}

/// 跨特性轻量账单回执/日历单日明细值对象（供 `#13 imported_bills_modal` 与 `#15 calendar_day_drawer` 共享，严守 `L2` 零横向导入）。
@immutable
class BillPreviewItemDto extends Equatable {
  BillPreviewItemDto({
    required this.billId,
    required this.bookId,
    required this.title,
    required this.billType,
    DecimalMoney? amount,
    this.convertedAmount,
    this.currencyCode = 'CNY',
    this.bookBaseCurrencyCode = 'CNY',
    this.accountName = '',
    this.toAccountName = '',
    this.categoryBreadcrumb = '',
    this.payeeName = '',
    String? memberName,
    this.tagNames = const <String>[],
    this.tradeTime = '',
    this.confirm = true,
    this.include = true,
  })  : amount = amount ?? DecimalMoney.zero,
        memberName = _normalizeMemberDisplayName(memberName);

  factory BillPreviewItemDto.fromJson(
    Map<String, Object?> json, {
    String defaultBaseCurrency = 'CNY',
  }) {
    final Decimal rawAmt =
        Decimal.tryParse(json['amount']?.toString().trim() ?? '0') ??
            Decimal.zero;
    final String? rawConvStr =
        (json['convertedAmount'] ?? json['bookConvertedAmount'])
            ?.toString()
            .trim();
    final Decimal? parsedConv =
        (rawConvStr == null || rawConvStr.isEmpty)
            ? null
            : Decimal.tryParse(rawConvStr);

    final String curr = (json['currencyCode'] ?? json['currency'])
            ?.toString()
            .trim()
            .toUpperCase() ??
        '';
    final String baseCurr =
        (json['toCurrencyCode'] ?? json['baseCurrency'] ?? defaultBaseCurrency)
            .toString()
            .trim()
            .toUpperCase();

    final String extractedCategory = _extractCategoryBreadcrumb(json);
    final List<String> extractedTags = _extractTagNames(json);
    final int parsedBillType = _parseInt(json['billType']) ?? 1;
    final String rawTitle = json['title']?.toString().trim() ?? '';

    return BillPreviewItemDto(
      billId: _parseInt(json['billId'] ?? json['id']) ?? 0,
      bookId: _parseInt(json['bookId']) ?? 0,
      title: rawTitle.isNotEmpty
          ? rawTitle
          : (extractedCategory.isNotEmpty
              ? extractedCategory
              : billTypeLabelFor(parsedBillType)),
      billType: parsedBillType,
      amount: DecimalMoney(rawAmt),
      convertedAmount: parsedConv == null ? null : DecimalMoney(parsedConv),
      currencyCode: curr.isEmpty ? baseCurr : curr,
      bookBaseCurrencyCode: baseCurr.isEmpty ? 'CNY' : baseCurr,
      accountName: json['accountName']?.toString().trim() ?? '',
      toAccountName:
          (json['toAccountName'] ?? json['targetAccountName'])
                  ?.toString()
                  .trim() ??
              '',
      categoryBreadcrumb: extractedCategory,
      payeeName: json['payeeName']?.toString().trim() ?? '',
      memberName: json['memberName']?.toString(),
      tagNames: extractedTags,
      tradeTime: json['tradeTime']?.toString().trim() ?? '',
      confirm: _parseBool(json['confirm'], fallback: true),
      include: _parseBool(json['include'], fallback: true),
    );
  }

  final int billId;
  final int bookId;
  final String title;

  /// `1` 支出 / `2` 收入 / `3` 转账 / `4` 余额调整 / `7` 垫付 / `8` 报销 / `61` 退款等。
  final int billType;
  final DecimalMoney amount;
  final DecimalMoney? convertedAmount;
  final String currencyCode;
  final String bookBaseCurrencyCode;
  final String accountName;
  final String toAccountName;
  final String categoryBreadcrumb;
  final String payeeName;

  /// 未绑定成员时严格恒为 `未指定`（对齐《卷 B-02 §4.2 View 3.4》）。
  final String memberName;
  final List<String> tagNames;
  final String tradeTime;
  final bool confirm;
  final bool include;

  bool get isCrossCurrency =>
      currencyCode.toUpperCase() != bookBaseCurrencyCode.toUpperCase() &&
      convertedAmount != null;

  bool get isInflowType =>
      billType == 2 || billType == 8 || billType == 10 || billType == 61;

  bool get isTransferType => billType == 3;

  String get billTypeLabelZh => billTypeLabelFor(billType);

  String billTypeLabelForLocale(String languageCode) =>
      billTypeLabelFor(billType, languageCode: languageCode);

  static String billTypeLabelFor(int code, {String languageCode = 'zh'}) {
    if (languageCode.trim().toLowerCase().startsWith('en')) {
      return switch (code) {
        1 => 'Expense',
        2 => 'Income',
        3 => 'Transfer',
        4 => 'Adjust',
        5 => 'Gain',
        6 => 'Loss',
        7 => 'Advance',
        8 => 'Reimburse',
        9 => 'Borrow',
        10 => 'Lend',
        11 => 'Repay',
        12 => 'Collect',
        61 => 'Refund',
        _ => 'Entry',
      };
    }
    return switch (code) {
      1 => '支出',
      2 => '收入',
      3 => '转账',
      4 => '余额调整',
      7 => '垫付',
      8 => '报销',
      9 => '借入',
      10 => '借出',
      11 => '还款',
      12 => '收款',
      61 => '退款',
      _ => '流水',
    };
  }

  static String _normalizeMemberDisplayName(String? raw) {
    final String trimmed = (raw ?? '').trim();
    return trimmed.isEmpty ? kUnassignedMemberLabelZh : trimmed;
  }

  static String _extractCategoryBreadcrumb(Map<String, Object?> json) {
    final String direct =
        (json['categoryBreadcrumb'] ?? json['categoryName'])
                ?.toString()
                .trim() ??
            '';
    if (direct.isNotEmpty) {
      return direct;
    }
    final Object? pairList = json['categoryAmountPair'] ?? json['categoryList'];
    if (pairList is Iterable) {
      final List<String> names = <String>[];
      for (final Object? item in pairList) {
        if (item is Map) {
          final String n =
              (item['categoryName'] ?? item['name'])?.toString().trim() ?? '';
          if (n.isNotEmpty) {
            names.add(n);
          }
        }
      }
      if (names.isNotEmpty) {
        return names.join(' · ');
      }
    }
    return '';
  }

  static List<String> _extractTagNames(Map<String, Object?> json) {
    final Object? rawTags = json['tagList'] ?? json['tags'];
    if (rawTags is! Iterable) {
      return const <String>[];
    }
    final List<String> result = <String>[];
    for (final Object? t in rawTags) {
      if (t is Map) {
        final String name =
            (t['tagName'] ?? t['name'])?.toString().trim() ?? '';
        if (name.isNotEmpty) {
          result.add(name);
        }
      } else if (t != null) {
        final String name = t.toString().trim();
        if (name.isNotEmpty) {
          result.add(name);
        }
      }
    }
    return result;
  }

  @override
  List<Object?> get props => <Object?>[
        billId,
        bookId,
        title,
        billType,
        amount,
        convertedAmount,
        currencyCode,
        bookBaseCurrencyCode,
        accountName,
        toAccountName,
        categoryBreadcrumb,
        payeeName,
        memberName,
        tagNames,
        tradeTime,
        confirm,
        include,
      ];
}

/// `#13 imported_bills_modal` 四态回执命中模式（对齐《卷 B-02 §6.1 & §6.4 #13》与门禁 `G-M2-02`）。
enum ImportedBillsResolutionMode {
  /// 状态 ②：`M0-S6` `billIds` 精确全量命中（或旧节点有界扫描 100% 命中全部导入 ID）。
  exactFullMatch,

  /// 状态 ③：旧节点未升级 `M0-S6`，经 `<= 5 页 × 200 条` 有界扫描部分命中，剩余未命中 `#billId` 胶囊透明披露。
  legacyBoundedPartial,

  /// 状态 ④：`0` 笔入账空态（本次导入未产生任何新增账单 ID）。
  emptyZeroBills,
}

@immutable
class ImportedBillsResolveReport extends Equatable {
  const ImportedBillsResolveReport({
    required this.mode,
    required this.requestedBillIds,
    required this.matchedBills,
    required this.unmatchedBillIds,
    this.scannedPages = 1,
    this.usedLegacyBoundedFallback = false,
  });

  static const ImportedBillsResolveReport empty = ImportedBillsResolveReport(
    mode: ImportedBillsResolutionMode.emptyZeroBills,
    requestedBillIds: <int>[],
    matchedBills: <BillPreviewItemDto>[],
    unmatchedBillIds: <int>[],
    scannedPages: 0,
  );

  final ImportedBillsResolutionMode mode;
  final List<int> requestedBillIds;
  final List<BillPreviewItemDto> matchedBills;
  final List<int> unmatchedBillIds;
  final int scannedPages;
  final bool usedLegacyBoundedFallback;

  @override
  List<Object?> get props => <Object?>[
        mode,
        requestedBillIds,
        matchedBills,
        unmatchedBillIds,
        scannedPages,
        usedLegacyBoundedFallback,
      ];
}

/// `#16 include_policy` 服务端统计口径契约与 `sys.account.display` 全局默认显隐配置快照（对齐《卷 B-02 §6.2 & §6.4 #16》）。
@immutable
class IncludePolicySnapshotDto extends Equatable {
  const IncludePolicySnapshotDto({
    required this.excludeTransferFromExpense,
    required this.excludeLoanFromExpense,
    required this.includeUnconfirmed,
    required this.displayConfigRawString,
  });

  factory IncludePolicySnapshotDto.fromWireResponses({
    required Map<String, Object?> policyJson,
    required Object? displayConfigData,
  }) {
    final String rawDisplay =
        displayConfigData?.toString().trim().toLowerCase() ?? 'true';
    final String normalizedDisplay = rawDisplay == 'false' ? 'false' : 'true';
    return IncludePolicySnapshotDto(
      excludeTransferFromExpense: _parseBool(
        policyJson['excludeTransferFromExpense'],
        fallback: true,
      ),
      excludeLoanFromExpense: _parseBool(
        policyJson['excludeLoanFromExpense'],
        fallback: true,
      ),
      includeUnconfirmed: _parseBool(
        policyJson['includeUnconfirmed'],
        fallback: false,
      ),
      displayConfigRawString: normalizedDisplay,
    );
  }

  static const IncludePolicySnapshotDto defaultContract =
      IncludePolicySnapshotDto(
    excludeTransferFromExpense: true,
    excludeLoanFromExpense: true,
    includeUnconfirmed: false,
    displayConfigRawString: 'true',
  );

  final bool excludeTransferFromExpense;
  final bool excludeLoanFromExpense;
  final bool includeUnconfirmed;

  /// `GET /fortune/include/getDisplayConfig` 返回的原始 `"true"` / `"false"` 字符串。
  final String displayConfigRawString;

  bool get isAccountDisplayDefaultEnabled => displayConfigRawString == 'true';

  @override
  List<Object?> get props => <Object?>[
        excludeTransferFromExpense,
        excludeLoanFromExpense,
        includeUnconfirmed,
        displayConfigRawString,
      ];
}

int? _parseInt(Object? raw) {
  if (raw == null) {
    return null;
  }
  if (raw is int) {
    return raw;
  }
  if (raw is num) {
    return raw.toInt();
  }
  return int.tryParse(raw.toString().trim());
}

bool _parseBool(Object? raw, {required bool fallback}) {
  if (raw == null) {
    return fallback;
  }
  if (raw is bool) {
    return raw;
  }
  if (raw is num) {
    return raw != 0;
  }
  final String text = raw.toString().trim().toLowerCase();
  if (text == 'true' || text == '1') {
    return true;
  }
  if (text == 'false' || text == '0') {
    return false;
  }
  return fallback;
}

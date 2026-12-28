import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:meta/meta.dart';

/// 归物名称最大长度：`50` 字符（对齐 `FortuneGoodsKeeperAddCommand.goodsName`）。
const int kMaxGoodsNameLength = 50;

/// 归物备注最大长度：`512` 字符（对齐 `FortuneGoodsKeeperAddCommand.remark`）。
const int kMaxGoodsRemarkLength = 512;

/// 开启本地多维筛选（状态 / 分类 / 标签）时单页循环拉齐批量大小：`500`（对齐《卷 B-02 §5 第三段》）。
const int kGoodsLocalFilterFetchPageSize = 500;

/// 归物金额绝对值安全上界：`999,999,999,999.99`。
final Decimal kMaxGoodsMoneyUpperBound = Decimal.parse('999999999999.99');

/// 归物生命周期三态枚举（严格对齐 `GoodsKeeperStatusEnum` 与 `FortuneGoodsKeeperService.java:196-205`）。
enum GoodsKeeperStatusEnum {
  /// `1 在役 (ACTIVE)`：隐藏 `retiredDate` 与 `soldPrice`，提交时二者强制为 `null`。
  active(1, 'ACTIVE', '使用中', 'In Use'),

  /// `2 已退役 (RETIRED)`：强制展示并必填 `retiredDate >= purchaseDate`，**严格隐藏 `soldPrice` 并强制置 `soldPrice = null`**。
  retired(2, 'RETIRED', '已闲置', 'Retired'),

  /// `3 已出售 (SOLD)`：强制展示并必填 `retiredDate >= purchaseDate`，同时展示可填 `soldPrice` 计算回血净成本。
  sold(3, 'SOLD', '已出售', 'Sold');

  const GoodsKeeperStatusEnum(this.code, this.wireName, this.labelZh, this.labelEn);

  final int code;
  final String wireName;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String? languageCode) =>
      (languageCode ?? 'zh').toLowerCase().startsWith('en') ? labelEn : labelZh;

  /// 非在役态（`2 已退役` / `3 已出售`）必须填写合法 `retiredDate` 且不得早于 `purchaseDate`。
  bool get requiresRetiredDate => this != GoodsKeeperStatusEnum.active;

  /// 仅 `3 已出售 (SOLD)` 允许填写与携带非空 `soldPrice`；`1 在役` 与 `2 已退役` 必须隐藏输入框并置 `soldPrice = null`。
  bool get allowsSoldPrice => this == GoodsKeeperStatusEnum.sold;

  static GoodsKeeperStatusEnum fromCode(int? raw) {
    return switch (raw) {
      2 => GoodsKeeperStatusEnum.retired,
      3 => GoodsKeeperStatusEnum.sold,
      _ => GoodsKeeperStatusEnum.active,
    };
  }
}

/// 旧版 `db214a9` 服务端不支持 Compat P3 `PATCH /incrementUsage` 原子累加专用阻断异常（对齐《卷 C-01 §7.4 UML 图 7D》）。
class LegacyGoodsAtomicIncrementUnsupportedException implements Exception {
  const LegacyGoodsAtomicIncrementUnsupportedException({
    this.message =
        '当前旧版服务端不支持原子 +1，为防并发覆盖附件与次数，请升级服务端或进入详情页核对总次数后保存',
    this.detectedFromServerResponse = false,
  });

  final String message;

  /// `false` 表示客户端由节点能力标记前置硬阻断（`0` 网络包）；
  /// `true` 表示首次调用 `/incrementUsage` 收到 HTTP `404/405` 或 `code == 104` 后立即固化为不可用。
  final bool detectedFromServerResponse;

  @override
  String toString() =>
      'LegacyGoodsAtomicIncrementUnsupportedException(fromServer=$detectedFromServerResponse): $message';
}

/// 顶部四项独立统计汇总值对象（对接 `GET /fortune/goods/keeper/{bookId}/getGoodsKeeperStatistics`）。
@immutable
class FortuneGoodsKeeperStatisticsVo extends Equatable {
  FortuneGoodsKeeperStatisticsVo({
    DecimalMoney? allPrice,
    DecimalMoney? allDailyPrice,
    DecimalMoney? activePrice,
    DecimalMoney? activeDailyPrice,
  })  : allPrice = allPrice ?? DecimalMoney.zero,
        allDailyPrice = allDailyPrice ?? DecimalMoney.zero,
        activePrice = activePrice ?? DecimalMoney.zero,
        activeDailyPrice = activeDailyPrice ?? DecimalMoney.zero;

  factory FortuneGoodsKeeperStatisticsVo.fromJson(Map<String, Object?> json) {
    return FortuneGoodsKeeperStatisticsVo(
      allPrice: _parseGoodsMoney(json['allPrice'] ?? json['totalPrice']) ??
          DecimalMoney.zero,
      allDailyPrice:
          _parseGoodsMoney(json['allDailyPrice'] ?? json['totalDailyPrice']) ??
              DecimalMoney.zero,
      activePrice: _parseGoodsMoney(json['activePrice']) ?? DecimalMoney.zero,
      activeDailyPrice:
          _parseGoodsMoney(json['activeDailyPrice']) ?? DecimalMoney.zero,
    );
  }

  static final FortuneGoodsKeeperStatisticsVo zero =
      FortuneGoodsKeeperStatisticsVo();

  final DecimalMoney allPrice;
  final DecimalMoney allDailyPrice;
  final DecimalMoney activePrice;
  final DecimalMoney activeDailyPrice;

  @override
  List<Object?> get props => <Object?>[
        allPrice,
        allDailyPrice,
        activePrice,
        activeDailyPrice,
      ];
}

/// Compat P3 `PATCH /fortune/goods/keeper/{bookId}/{goodsKeeperId}/incrementUsage` 原子递增回执（对齐《卷 C-01 §7.4 UML 图 7D》）。
@immutable
class FortuneGoodsKeeperUsageIncrementVo extends Equatable {
  const FortuneGoodsKeeperUsageIncrementVo({
    required this.goodsKeeperId,
    required this.usageNum,
    required this.dailyAverageCost,
  });

  factory FortuneGoodsKeeperUsageIncrementVo.fromJson(
    Map<String, Object?> json, {
    int fallbackKeeperId = 0,
  }) {
    return FortuneGoodsKeeperUsageIncrementVo(
      goodsKeeperId:
          _parseGoodsInt(json['goodsKeeperId'] ?? json['id']) ?? fallbackKeeperId,
      usageNum: _parseGoodsInt(json['usageNum']) ?? 0,
      dailyAverageCost:
          _parseGoodsMoney(json['dailyAverageCost'] ?? json['dailyPrice']) ??
              DecimalMoney.zero,
    );
  }

  final int goodsKeeperId;
  final int usageNum;
  final DecimalMoney dailyAverageCost;

  @override
  List<Object?> get props => <Object?>[
        goodsKeeperId,
        usageNum,
        dailyAverageCost,
      ];
}

/// 归物分页响应包装（对接 `GET /fortune/goods/keeper/getPage`）。
@immutable
class GoodsKeeperPageDto extends Equatable {
  GoodsKeeperPageDto({
    required List<FortuneGoodsKeeperVo> rows,
    required this.total,
  }) : rows = List<FortuneGoodsKeeperVo>.unmodifiable(rows);

  factory GoodsKeeperPageDto.fromJson(Object? rawData) {
    final Map<String, Object?>? map = _asGoodsMap(rawData);
    if (map == null) {
      if (rawData is Iterable) {
        final List<FortuneGoodsKeeperVo> direct = _decodeGoodsList(rawData);
        return GoodsKeeperPageDto(rows: direct, total: direct.length);
      }
      return GoodsKeeperPageDto(
        rows: const <FortuneGoodsKeeperVo>[],
        total: 0,
      );
    }
    final List<FortuneGoodsKeeperVo> rows =
        _decodeGoodsList(map['rows'] ?? map['records'] ?? map['list']);
    final int total = _parseGoodsInt(map['total']) ?? rows.length;
    return GoodsKeeperPageDto(rows: rows, total: total);
  }

  final List<FortuneGoodsKeeperVo> rows;
  final int total;

  @override
  List<Object?> get props => <Object?>[rows, total];
}

/// 归物完整领域/传输值对象（1:1 对齐服务端 `FortuneGoodsKeeperVo`）。
@immutable
class FortuneGoodsKeeperVo extends Equatable {
  FortuneGoodsKeeperVo({
    required this.goodsKeeperId,
    required this.bookId,
    required this.goodsName,
    required this.categoryId,
    required this.price,
    required this.purchaseDate,
    required this.status,
    this.categoryName = '',
    this.tagId,
    this.tagName = '',
    this.warrantyDate,
    this.useByTimes = false,
    this.usageNum = 0,
    this.holdingTime = 1,
    DecimalMoney? dailyAverageCost,
    this.statusDesc = '',
    this.retiredDate,
    this.soldPrice,
    this.remark = '',
    this.hasFile = false,
  }) : dailyAverageCost = dailyAverageCost ?? DecimalMoney.zero;

  factory FortuneGoodsKeeperVo.fromJson(Map<String, Object?> json) {
    final GoodsKeeperStatusEnum parsedStatus = GoodsKeeperStatusEnum.fromCode(
      _parseGoodsInt(json['status']),
    );
    final int? rawTagId = _parseGoodsInt(json['tagId']);
    final DecimalMoney parsedPrice =
        _parseGoodsMoney(json['price']) ?? DecimalMoney.zero;
    final DecimalMoney? parsedSold = parsedStatus.allowsSoldPrice
        ? _parseGoodsMoney(json['soldPrice'])
        : null;
    final String parsedPurchase =
        _normalizeYmdString(json['purchaseDate']) ?? '';
    final String? parsedWarranty = _normalizeYmdString(json['warrantyDate']);
    final String? parsedRetired = parsedStatus.requiresRetiredDate
        ? _normalizeYmdString(json['retiredDate'])
        : null;
    final bool byTimes = _parseGoodsBool(json['useByTimes'], fallback: false);
    final int usage = _parseGoodsInt(json['usageNum']) ?? 0;
    final int holdDays =
        (_parseGoodsInt(json['holdingTime'] ?? json['holdDays']) ?? 1)
            .clamp(1, 365000);
    final DecimalMoney? wireAvg =
        _parseGoodsMoney(json['dailyAverageCost'] ?? json['dailyPrice']);

    return FortuneGoodsKeeperVo(
      goodsKeeperId: _parseGoodsInt(json['goodsKeeperId'] ?? json['id']) ?? 0,
      bookId: _parseGoodsInt(json['bookId']) ?? 0,
      goodsName: json['goodsName']?.toString().trim() ?? '',
      categoryId: _parseGoodsInt(json['categoryId']) ?? 0,
      categoryName: json['categoryName']?.toString().trim() ?? '',
      tagId: (rawTagId != null && rawTagId > 0) ? rawTagId : null,
      tagName: json['tagName']?.toString().trim() ?? '',
      price: parsedPrice,
      purchaseDate: parsedPurchase,
      warrantyDate: parsedWarranty,
      useByTimes: byTimes,
      usageNum: usage < 0 ? 0 : usage,
      holdingTime: holdDays,
      dailyAverageCost: wireAvg ??
          computeRealtimeAverageCost(
            price: parsedPrice,
            status: parsedStatus,
            soldPrice: parsedSold,
            useByTimes: byTimes,
            usageNum: usage,
            holdingDays: holdDays,
          ),
      status: parsedStatus,
      statusDesc: json['statusDesc']?.toString().trim() ?? parsedStatus.labelZh,
      retiredDate: parsedRetired,
      soldPrice: parsedSold,
      remark: json['remark']?.toString().trim() ?? '',
      hasFile: _parseGoodsBool(json['hasFile'], fallback: false),
    );
  }

  final int goodsKeeperId;
  final int bookId;
  final String goodsName;
  final int categoryId;
  final String categoryName;
  final int? tagId;
  final String tagName;
  final DecimalMoney price;
  final String purchaseDate;
  final String? warrantyDate;
  final bool useByTimes;
  final int usageNum;
  final int holdingTime;
  final DecimalMoney dailyAverageCost;
  final GoodsKeeperStatusEnum status;
  final String statusDesc;
  final String? retiredDate;
  final DecimalMoney? soldPrice;
  final String remark;
  final bool hasFile;

  /// 是否属于渲染 `+1 次使用` 快捷递增按钮的「在役 + 按次计费」归物。
  bool get isActiveUseByTimes =>
      status == GoodsKeeperStatusEnum.active && useByTimes;

  /// 实际持有净成本（`SOLD=3` 且填有 `soldPrice` 时为 `price - soldPrice`，否则为 `price`）。
  DecimalMoney get netCost {
    if (status == GoodsKeeperStatusEnum.sold && soldPrice != null) {
      return price - soldPrice!;
    }
    return price;
  }

  /// 按单实例 `serverTimezone` 今日 `yyyy-MM-dd` 判定保修是否已过保。
  bool isWarrantyExpired({required String serverTodayDate}) {
    final String cleanWarranty = (warrantyDate ?? '').trim();
    if (cleanWarranty.isEmpty || serverTodayDate.trim().isEmpty) {
      return false;
    }
    return cleanWarranty.compareTo(serverTodayDate.trim()) < 0;
  }

  /// 应用服务端 P3 原子递增返回快照（单调覆盖最新 `usageNum` 与 `dailyAverageCost`）。
  FortuneGoodsKeeperVo applyAtomicUsageIncrement(
    FortuneGoodsKeeperUsageIncrementVo vo,
  ) {
    return FortuneGoodsKeeperVo(
      goodsKeeperId: goodsKeeperId,
      bookId: bookId,
      goodsName: goodsName,
      categoryId: categoryId,
      categoryName: categoryName,
      tagId: tagId,
      tagName: tagName,
      price: price,
      purchaseDate: purchaseDate,
      warrantyDate: warrantyDate,
      useByTimes: useByTimes,
      usageNum: vo.usageNum,
      holdingTime: holdingTime,
      dailyAverageCost: vo.dailyAverageCost,
      status: status,
      statusDesc: statusDesc,
      retiredDate: retiredDate,
      soldPrice: soldPrice,
      remark: remark,
      hasFile: hasFile,
    );
  }

  /// 实时计算日均或次均折旧成本（`HALF_UP` 保留 2 位小数，分母保底 `>= 1` 防除零）。
  static DecimalMoney computeRealtimeAverageCost({
    required DecimalMoney price,
    required GoodsKeeperStatusEnum status,
    required DecimalMoney? soldPrice,
    required bool useByTimes,
    required int usageNum,
    required int holdingDays,
  }) {
    final DecimalMoney effectiveNet =
        (status == GoodsKeeperStatusEnum.sold && soldPrice != null)
            ? (price - soldPrice)
            : price;
    final int denom = useByTimes
        ? (usageNum <= 0 ? 1 : usageNum)
        : (holdingDays <= 0 ? 1 : holdingDays);
    return effectiveNet.divideHalfUp(Decimal.fromInt(denom));
  }

  @override
  List<Object?> get props => <Object?>[
        goodsKeeperId,
        bookId,
        goodsName,
        categoryId,
        categoryName,
        tagId,
        tagName,
        price,
        purchaseDate,
        warrantyDate,
        useByTimes,
        usageNum,
        holdingTime,
        dailyAverageCost,
        status,
        statusDesc,
        retiredDate,
        soldPrice,
        remark,
        hasFile,
      ];
}

/// 归物新建（`POST /add`）与全量编辑（`PUT /modify`）前置校验命令对象（对齐 `FortuneGoodsKeeperAddCommand` / `ModifyCommand`）。
@immutable
class GoodsKeeperUpsertCommand extends Equatable {
  const GoodsKeeperUpsertCommand({
    required this.bookId,
    required this.goodsName,
    required this.categoryId,
    required this.priceText,
    required this.purchaseDate,
    required this.status,
    this.goodsKeeperId,
    this.tagId,
    this.warrantyDate,
    this.useByTimes = false,
    this.usageNumText = '0',
    this.retiredDate,
    this.soldPriceText,
    this.remark = '',
  });

  final int? goodsKeeperId;
  final int bookId;
  final String goodsName;
  final int? categoryId;
  final int? tagId;
  final String priceText;
  final String purchaseDate;
  final String? warrantyDate;
  final bool useByTimes;
  final String usageNumText;
  final GoodsKeeperStatusEnum status;
  final String? retiredDate;
  final String? soldPriceText;
  final String remark;

  /// 执行全字段前置硬校验并生成 Multipart `@RequestPart("data")` JSON Map。
  ///
  /// 任何字段不合法（包括 `retiredDate < purchaseDate`、`goodsName` 为空或 `> 50` 字、负价格等）
  /// 立即抛出 [ValidationFailure]，保证 **0 网络包发出**！
  Map<String, Object?> validateAndToWireJson({required bool isModify}) {
    if (bookId <= 0) {
      throw const ValidationFailure('请先选择有效的当前账本');
    }
    if (isModify && (goodsKeeperId == null || goodsKeeperId! <= 0)) {
      throw const ValidationFailure(
        '未找到要编辑的物品记录，请刷新后重试',
      );
    }

    final String cleanName = goodsName.trim();
    if (cleanName.isEmpty) {
      throw const ValidationFailure('请输入物品名称（不能为空白）');
    }
    if (cleanName.runes.length > kMaxGoodsNameLength) {
      throw ValidationFailure(
        '物品名称长度不能超过 $kMaxGoodsNameLength 个字符（当前 ${cleanName.runes.length} 字符）',
      );
    }

    final int? catId = categoryId;
    if (catId == null || catId <= 0) {
      throw const ValidationFailure('请选择有效的所属支出分类');
    }

    final String cleanPriceText = priceText.trim();
    if (cleanPriceText.isEmpty) {
      throw const ValidationFailure('请输入有效的购入价格');
    }
    final DecimalMoney? parsedPrice = DecimalMoney.tryParse(cleanPriceText);
    if (parsedPrice == null || parsedPrice.isNegative) {
      throw const ValidationFailure('购入价格必须为大于或等于 0 的有效金额');
    }
    if (parsedPrice.value > kMaxGoodsMoneyUpperBound) {
      throw const ValidationFailure('购入价格超出系统上限');
    }

    final String cleanPurchaseDate = purchaseDate.trim();
    if (!isValidCalendarYmd(cleanPurchaseDate)) {
      throw const ValidationFailure('请按 年-月-日 格式填写购买日期');
    }

    final String cleanWarrantyRaw = (warrantyDate ?? '').trim();
    String? normalizedWarranty;
    if (cleanWarrantyRaw.isNotEmpty) {
      if (!isValidCalendarYmd(cleanWarrantyRaw)) {
        throw const ValidationFailure('保修到期日请按 年-月-日 格式填写');
      }
      normalizedWarranty = cleanWarrantyRaw;
    }

    int resolvedUsageNum = 0;
    if (useByTimes) {
      final String cleanUsageStr = usageNumText.trim();
      final int? parsedUsage =
          cleanUsageStr.isEmpty ? 0 : int.tryParse(cleanUsageStr);
      if (parsedUsage == null || parsedUsage < 0) {
        throw const ValidationFailure('开启按次计费时，累计使用次数须为 >= 0 的整数');
      }
      resolvedUsageNum = parsedUsage;
    } else {
      final int? parsedOptionalUsage = int.tryParse(usageNumText.trim());
      if (parsedOptionalUsage != null && parsedOptionalUsage >= 0) {
        resolvedUsageNum = parsedOptionalUsage;
      }
    }

    // 三态生命周期硬契约（对齐 FortuneGoodsKeeperService.java:196-205）：
    // - ACTIVE(1): retiredDate = null, soldPrice = null
    // - RETIRED(2): retiredDate 必填且 >= purchaseDate, soldPrice 强制为 null（防误填被服务端静默清空！）
    // - SOLD(3): retiredDate 必填且 >= purchaseDate, soldPrice 选填/可填 (>= 0 或空置为 null)
    String? resolvedRetiredDate;
    String? resolvedSoldPriceWire;

    if (status.requiresRetiredDate) {
      final String cleanRetired = (retiredDate ?? '').trim();
      if (cleanRetired.isEmpty || !isValidCalendarYmd(cleanRetired)) {
        throw ValidationFailure(
          '${status.labelZh}状态下请按 年-月-日 格式填写退役或出售日期',
        );
      }
      if (cleanRetired.compareTo(cleanPurchaseDate) < 0) {
        throw ValidationFailure(
          '退役/出售日期 ($cleanRetired) 不得早于购买日期 ($cleanPurchaseDate)',
        );
      }
      resolvedRetiredDate = cleanRetired;
    }

    if (status.allowsSoldPrice) {
      final String cleanSoldText = (soldPriceText ?? '').trim();
      if (cleanSoldText.isNotEmpty) {
        final DecimalMoney? parsedSold = DecimalMoney.tryParse(cleanSoldText);
        if (parsedSold == null || parsedSold.isNegative) {
          throw const ValidationFailure('二手出售价格必须为大于或等于 0 的有效金额');
        }
        if (parsedSold.value > kMaxGoodsMoneyUpperBound) {
          throw const ValidationFailure('二手出售价格超出系统上限');
        }
        resolvedSoldPriceWire = parsedSold.toWireFixed2();
      } else {
        resolvedSoldPriceWire = null;
      }
    } else {
      // ACTIVE(1) 与 RETIRED(2) 强制置 null，绝不夹带残留售价！
      resolvedSoldPriceWire = null;
    }

    final String cleanRemark = remark.trim();
    if (cleanRemark.runes.length > kMaxGoodsRemarkLength) {
      throw ValidationFailure(
        '归物备注长度不能超过 $kMaxGoodsRemarkLength 个字符（当前 ${cleanRemark.runes.length} 字符）',
      );
    }

    final int? normalizedTagId = (tagId != null && tagId! > 0) ? tagId : null;

    return <String, Object?>{
      if (isModify) 'goodsKeeperId': goodsKeeperId,
      'bookId': bookId,
      'goodsName': cleanName,
      'categoryId': catId,
      'tagId': normalizedTagId,
      'price': parsedPrice.toWireFixed2(),
      'purchaseDate': cleanPurchaseDate,
      'warrantyDate': normalizedWarranty,
      'useByTimes': useByTimes,
      'usageNum': resolvedUsageNum,
      'status': status.code,
      'retiredDate': resolvedRetiredDate,
      'soldPrice': resolvedSoldPriceWire,
      'remark': cleanRemark,
    };
  }

  /// 严格校验 `yyyy-MM-dd` 真实公历日期（含平闰年二月与大小月边界）。
  static bool isValidCalendarYmd(String raw) {
    final String clean = raw.trim();
    if (!ServerClockFormatter.localDateRegex.hasMatch(clean)) {
      return false;
    }
    final List<String> parts = clean.split('-');
    final int? y = int.tryParse(parts[0]);
    final int? m = int.tryParse(parts[1]);
    final int? d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) {
      return false;
    }
    if (y < 1900 || y > 2200 || m < 1 || m > 12 || d < 1) {
      return false;
    }
    final int maxDay = DateTime(y, m + 1, 0).day;
    return d <= maxDay;
  }

  @override
  List<Object?> get props => <Object?>[
        goodsKeeperId,
        bookId,
        goodsName,
        categoryId,
        tagId,
        priceText,
        purchaseDate,
        warrantyDate,
        useByTimes,
        usageNumText,
        status,
        retiredDate,
        soldPriceText,
        remark,
      ];
}

/// `FortuneGoodsKeeperRest` 全部 **8 个端点** 完整网络契约服务（严格对齐《01_追踪总表》第 14 项与门禁 `G-M5-01`）。
class GoodsKeeperApiService {
  GoodsKeeperApiService({
    required FortuneApiClient? Function() apiClientProvider,
    MultipartAttachmentReassembler attachmentReassembler =
        const MultipartAttachmentReassembler(),
  })  : _apiClientProvider = apiClientProvider,
        _attachmentReassembler = attachmentReassembler;

  final FortuneApiClient? Function() _apiClientProvider;
  final MultipartAttachmentReassembler _attachmentReassembler;

  FortuneApiClient _requireClient() {
    final FortuneApiClient? client = _apiClientProvider();
    if (client == null) {
      throw const UnauthenticatedSessionException('当前尚未连接服务器，请先完成登录连接');
    }
    return client;
  }

  /// 端点 1：`GET /fortune/goods/keeper/getPage`（`bookVisitorPermission`）
  Future<GoodsKeeperPageDto> getPage({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int pageNum = 1,
    int pageSize = 20,
    String goodsNameKeyword = '',
    String orderColumn = 'purchaseDate',
    String orderDirection = 'descending',
  }) async {
    if (bookId <= 0) {
      throw const ValidationFailure('请先选择有效的当前账本');
    }
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final int clampedPageSize = pageSize.clamp(1, kGoodsLocalFilterFetchPageSize);
    final Map<String, Object?> query = <String, Object?>{
      'bookId': bookId,
      'pageNum': pageNum < 1 ? 1 : pageNum,
      'pageSize': clampedPageSize,
      'orderColumn': orderColumn,
      'orderDirection': orderDirection,
    };
    final String cleanKw = goodsNameKeyword.trim();
    if (cleanKw.isNotEmpty) {
      query['goodsName'] = cleanKw;
    }
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/goods/keeper/getPage',
      queryParameters: query,
    );
    _ensureOk(resp, '查询归物分页列表失败');
    return GoodsKeeperPageDto.fromJson(resp.data);
  }

  /// 开启状态 / 分类 / 标签本地多维筛选时，按 `pageSize = 500` 循环分页拉齐 `total` 条归物记录（对齐《卷 B-02 §5 第三段》）。
  Future<List<FortuneGoodsKeeperVo>> fetchAllItemsForLocalFilter({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    String goodsNameKeyword = '',
    int maxSafetyPages = 40,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final List<FortuneGoodsKeeperVo> collected = <FortuneGoodsKeeperVo>[];
    final Set<int> seenIds = <int>{};
    int pageNum = 1;
    int expectedTotal = 0;

    while (pageNum <= maxSafetyPages) {
      final GoodsKeeperPageDto page = await getPage(
        bookId: bookId,
        authorizer: authorizer,
        targetGroupRole: targetGroupRole,
        pageNum: pageNum,
        pageSize: kGoodsLocalFilterFetchPageSize,
        goodsNameKeyword: goodsNameKeyword,
      );
      expectedTotal = page.total;
      if (page.rows.isEmpty) {
        break;
      }
      int newlyAdded = 0;
      for (final FortuneGoodsKeeperVo item in page.rows) {
        if (item.goodsKeeperId <= 0 || seenIds.add(item.goodsKeeperId)) {
          collected.add(item);
          newlyAdded += 1;
        }
      }
      if (collected.length >= expectedTotal ||
          page.rows.length < kGoodsLocalFilterFetchPageSize ||
          newlyAdded == 0) {
        break;
      }
      pageNum += 1;
    }
    return List<FortuneGoodsKeeperVo>.unmodifiable(collected);
  }

  /// 端点 2：`GET /fortune/goods/keeper/{bookId}/getGoodsKeeperStatistics`（`bookVisitorPermission`）
  Future<FortuneGoodsKeeperStatisticsVo> getGoodsKeeperStatistics({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    if (bookId <= 0) {
      throw const ValidationFailure('请先选择有效的当前账本');
    }
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/goods/keeper/$bookId/getGoodsKeeperStatistics',
    );
    _ensureOk(resp, '读取归物顶部统计汇总失败');
    final Map<String, Object?>? map = _asGoodsMap(resp.data);
    if (map == null) {
      return FortuneGoodsKeeperStatisticsVo.zero;
    }
    return FortuneGoodsKeeperStatisticsVo.fromJson(map);
  }

  /// 端点 3：`POST /fortune/goods/keeper/add`（`bookActorPermission`，Multipart `data` JSON + `files`）
  Future<int?> addGoodsKeeper({
    required GoodsKeeperUpsertCommand command,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    List<PickedAttachmentDescriptor> newAttachments =
        const <PickedAttachmentDescriptor>[],
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> dataJson =
        command.validateAndToWireJson(isModify: false);
    final List<MultipartAttachmentPart> files =
        _attachmentReassembler.reassembleOrThrow(
      existingAttachments: const <ManagedExistingAttachment>[],
      newAttachments: newAttachments,
    );
    final FortuneApiResponse<Object?> resp =
        await _requireClient().postMultipartDataAndFiles(
      '/fortune/goods/keeper/add',
      dataJson: dataJson,
      files: files,
    );
    _ensureOk(resp, '新增归物档案失败');
    return _parseGoodsInt(resp.data);
  }

  /// 端点 4：`PUT /fortune/goods/keeper/modify`（`bookActorPermission`，携带 `@NotNull @Positive goodsKeeperId` + Base64 整组替换 `files`）
  Future<void> modifyGoodsKeeper({
    required GoodsKeeperUpsertCommand command,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    List<ManagedExistingAttachment> existingAttachments =
        const <ManagedExistingAttachment>[],
    List<PickedAttachmentDescriptor> newAttachments =
        const <PickedAttachmentDescriptor>[],
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> dataJson =
        command.validateAndToWireJson(isModify: true);
    final List<MultipartAttachmentPart> files =
        _attachmentReassembler.reassembleOrThrow(
      existingAttachments: existingAttachments,
      newAttachments: newAttachments,
    );
    final FortuneApiResponse<Object?> resp =
        await _requireClient().putMultipartDataAndFiles(
      '/fortune/goods/keeper/modify',
      dataJson: dataJson,
      files: files,
    );
    _ensureOk(resp, '修改归物档案失败');
  }

  /// 端点 5：`GET /fortune/goods/keeper/{bookId}/{keeperId}/files`（`bookVisitorPermission`）
  Future<List<FortuneFileVo>> getGoodsKeeperFiles({
    required int bookId,
    required int keeperId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    bool allowLegacyKeeperIdFallback = true,
  }) async {
    if (bookId <= 0 || keeperId <= 0) {
      throw const ValidationFailure('账本 ID 与归物 ID 均须为正整数');
    }
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    try {
      final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
        '/fortune/goods/keeper/$bookId/$keeperId/files',
      );
      if (resp.httpStatus == 404 && allowLegacyKeeperIdFallback) {
        return await getFilesByGoodsKeeperId(
          keeperId: keeperId,
          authorizer: authorizer,
          targetGroupRole: targetGroupRole,
        );
      }
      _ensureOk(resp, '读取归物附件列表失败');
      return _decodeFortuneFiles(resp.data);
    } on FortuneBusinessException catch (e) {
      if (allowLegacyKeeperIdFallback &&
          (e.bizCode == -404 || e.bizCode == 404 || e.bizCode == 104)) {
        return await getFilesByGoodsKeeperId(
          keeperId: keeperId,
          authorizer: authorizer,
          targetGroupRole: targetGroupRole,
        );
      }
      rethrow;
    }
  }

  /// 端点 6：`GET /fortune/goods/keeper/file/{keeperId}/getByGoodsKeeperId`（`goodsKeeperVisitorPermission`）
  Future<List<FortuneFileVo>> getFilesByGoodsKeeperId({
    required int keeperId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    if (keeperId <= 0) {
      throw const ValidationFailure('未找到对应的物品记录');
    }
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/goods/keeper/file/$keeperId/getByGoodsKeeperId',
    );
    _ensureOk(resp, '按归物 ID 查询附件失败');
    return _decodeFortuneFiles(resp.data);
  }

  /// 端点 7：`PATCH /fortune/goods/keeper/{bookId}/{goodsKeeperId}/incrementUsage`（Compat P3 原子递增，`bookActorPermission`）
  ///
  /// 【`G-M5-01` 核心架构红线】
  /// 1. 当 `supportsAtomicIncrement == false`（如旧 `db214a9` 节点）时，函数入口前置硬拦截（**0 次网络请求**）；
  /// 2. 当服务端返回 HTTP `404 / 405` 或业务码 `104` 时，立即抛 [LegacyGoodsAtomicIncrementUnsupportedException] 供状态层固化禁用位；
  /// 3. **绝对禁止在后台回退拼接非原子的 `GET + PUT /fortune/goods/keeper/modify`！**
  Future<FortuneGoodsKeeperUsageIncrementVo> incrementUsage({
    required int bookId,
    required int goodsKeeperId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    bool supportsAtomicIncrement = true,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    if (!supportsAtomicIncrement) {
      throw const LegacyGoodsAtomicIncrementUnsupportedException();
    }
    if (bookId <= 0 || goodsKeeperId <= 0) {
      throw const ValidationFailure('账本 ID 与归物 ID 均须为正整数');
    }

    try {
      final FortuneApiResponse<Object?> resp = await _requireClient().patchJson(
        '/fortune/goods/keeper/$bookId/$goodsKeeperId/incrementUsage',
      );
      if (resp.httpStatus == 404 ||
          resp.httpStatus == 405 ||
          !resp.isValidJsonEnvelope) {
        throw const LegacyGoodsAtomicIncrementUnsupportedException(
          detectedFromServerResponse: true,
        );
      }
      _ensureOk(resp, '归物使用次数原子 +1 失败');
      final Map<String, Object?>? map = _asGoodsMap(resp.data);
      if (map == null) {
        throw const FortuneBusinessException(
          bizCode: -1,
          message: '归物原子递增返回数据为空',
        );
      }
      return FortuneGoodsKeeperUsageIncrementVo.fromJson(
        map,
        fallbackKeeperId: goodsKeeperId,
      );
    } on FortuneBusinessException catch (e) {
      if (e.bizCode == 104 ||
          e.bizCode == -404 ||
          e.bizCode == -405 ||
          e.bizCode == 404 ||
          e.bizCode == 405) {
        throw const LegacyGoodsAtomicIncrementUnsupportedException(
          detectedFromServerResponse: true,
        );
      }
      rethrow;
    }
  }

  /// 端点 8：`DELETE /fortune/goods/keeper/{bookId}/{keeperId}/remove`（`bookActorPermission`）
  Future<void> removeGoodsKeeper({
    required int bookId,
    required int keeperId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    if (bookId <= 0 || keeperId <= 0) {
      throw const ValidationFailure('账本 ID 与归物 ID 均须为正整数');
    }
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().deleteJson(
      '/fortune/goods/keeper/$bookId/$keeperId/remove',
    );
    _ensureOk(resp, '删除归物档案失败');
  }

  static void _ensureOk(FortuneApiResponse<Object?> resp, String fallback) {
    if (!resp.isValidJsonEnvelope) {
      throw FortuneBusinessException(
        bizCode: -resp.httpStatus,
        message: '$fallback（服务器返回数据不完整）',
      );
    }
    if (resp.code != FortuneBizCodes.success) {
      throw FortuneBusinessException(
        bizCode: resp.code,
        message: resp.message.trim().isNotEmpty ? resp.message.trim() : fallback,
      );
    }
  }

  static List<FortuneFileVo> _decodeFortuneFiles(Object? raw) {
    if (raw is! Iterable) {
      return const <FortuneFileVo>[];
    }
    final List<FortuneFileVo> out = <FortuneFileVo>[];
    for (final Object? item in raw) {
      final Map<String, Object?>? map = _asGoodsMap(item);
      if (map != null) {
        out.add(FortuneFileVo.fromJson(map));
      }
    }
    return List<FortuneFileVo>.unmodifiable(out);
  }
}

List<FortuneGoodsKeeperVo> _decodeGoodsList(Object? raw) {
  if (raw is! Iterable) {
    return const <FortuneGoodsKeeperVo>[];
  }
  final List<FortuneGoodsKeeperVo> list = <FortuneGoodsKeeperVo>[];
  for (final Object? item in raw) {
    final Map<String, Object?>? map = _asGoodsMap(item);
    if (map != null) {
      list.add(FortuneGoodsKeeperVo.fromJson(map));
    }
  }
  return list;
}

Map<String, Object?>? _asGoodsMap(Object? raw) {
  if (raw is Map<String, Object?>) {
    return raw;
  }
  if (raw is Map) {
    return raw.map(
      (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
    );
  }
  return null;
}

int? _parseGoodsInt(Object? raw) {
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

bool _parseGoodsBool(Object? raw, {required bool fallback}) {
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

DecimalMoney? _parseGoodsMoney(Object? raw) {
  if (raw == null) {
    return null;
  }
  final String clean = raw.toString().trim();
  if (clean.isEmpty) {
    return null;
  }
  return DecimalMoney.tryParse(clean);
}

String? _normalizeYmdString(Object? raw) {
  if (raw == null) {
    return null;
  }
  final String text = raw.toString().trim();
  if (text.isEmpty) {
    return null;
  }
  if (text.length >= 10 &&
      RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(text.substring(0, 10))) {
    return text.substring(0, 10);
  }
  return text;
}

/// 将 ISO 币种代码解析为受 `AmountPrivacyMasker` 100% 识别的标准货币前缀符号。
String resolveGoodsCurrencyPrefix(String rawCurrencyCode) {
  final String code = rawCurrencyCode.trim().toUpperCase();
  return switch (code) {
    '' || 'CNY' || 'RMB' || 'JPY' => '¥',
    'USD' => r'$',
    'EUR' => '€',
    'GBP' => '£',
    'HKD' => r'HK$',
    'TWD' => r'NT$',
    'SGD' => r'S$',
    _ => code,
  };
}

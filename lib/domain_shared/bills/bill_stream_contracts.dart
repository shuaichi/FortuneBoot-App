import 'package:bloc/bloc.dart';
import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/capabilities/bill_type_capability.dart';
import 'package:fortuneboot/domain_shared/master_data/dictionaries_and_insights_contracts.dart';
import 'package:fortuneboot/domain_shared/quick_add/quick_add_shared_contracts.dart';
import 'package:fortuneboot/domain_shared/rbac/orthogonal_rbac_authorizer.dart';
import 'package:fortuneboot/domain_shared/rbac/rbac_capabilities.dart';
import 'package:meta/meta.dart';

/// 服务端三阶能力基线识别快照（区分 `db214a9 (1.8.1)`、`839f0b2 (Compat P1~P5)` 与 `v1.8.2-freeze (M0-S1~S8)`）。
@immutable
class ServerNodeBaselineInfo extends Equatable {
  const ServerNodeBaselineInfo({
    required this.apiVersion,
    required this.isLegacyDb214a9,
    required this.supportsMultiBillTypesSqlIn,
    required this.supportsM0S4KeysetAndBookRevision,
    required this.supportsOrderV2SummaryExactLedgerFilter,
    this.isExplicitProbe = false,
  });

  /// `v1.8.2-freeze / v1.9.3+` 默认现代基线（未显式探测出低版本时允许直接调用服务端新端点并由 HTTP 404 兜底）。
  const ServerNodeBaselineInfo.modernFreeze({
    this.apiVersion = '1.8.2',
    this.isExplicitProbe = false,
  })  : isLegacyDb214a9 = false,
        supportsMultiBillTypesSqlIn = true,
        supportsM0S4KeysetAndBookRevision = true,
        supportsOrderV2SummaryExactLedgerFilter = true;

  /// `839f0b2` 兼容增强快照（已含 `Compat P1` `registerEnabled`、`Compat P4` `billTypes` 与 `order_ledger_version=1` 过滤，不含 `M0-S4`）。
  const ServerNodeBaselineInfo.compat839f0b2({
    this.apiVersion = '1.8.1',
    this.isExplicitProbe = true,
  })  : isLegacyDb214a9 = false,
        supportsMultiBillTypesSqlIn = true,
        supportsM0S4KeysetAndBookRevision = false,
        supportsOrderV2SummaryExactLedgerFilter = true;

  /// 最低向下兼容基线 `db214a9`（`1.8.1` 且无 `registerEnabled` / `passwordRsaTransportSupported` 能力位，仅单值 `billType` 与 Offset 分页）。
  const ServerNodeBaselineInfo.legacyDb214a9({
    this.apiVersion = '1.8.1',
    this.isExplicitProbe = true,
  })  : isLegacyDb214a9 = true,
        supportsMultiBillTypesSqlIn = false,
        supportsM0S4KeysetAndBookRevision = false,
        supportsOrderV2SummaryExactLedgerFilter = false;

  /// 由 Stage 1 四步握手探针（`/getApiVersion` + `/getConfig`）自动推导节点能力基线。
  factory ServerNodeBaselineInfo.fromProbe({
    required String apiVersion,
    bool? registerEnabled,
    bool? passwordRsaTransportSupported,
  }) {
    final String cleanVer = apiVersion.trim();
    if (_isAtLeast182(cleanVer) || passwordRsaTransportSupported == true) {
      return ServerNodeBaselineInfo.modernFreeze(
        apiVersion: cleanVer.isEmpty ? '1.8.2' : cleanVer,
        isExplicitProbe: cleanVer.isNotEmpty,
      );
    }
    if (registerEnabled != null) {
      return ServerNodeBaselineInfo.compat839f0b2(
        apiVersion: cleanVer.isEmpty ? '1.8.1' : cleanVer,
      );
    }
    return ServerNodeBaselineInfo.legacyDb214a9(
      apiVersion: cleanVer.isEmpty ? '1.8.1' : cleanVer,
    );
  }

  final String apiVersion;
  final bool isLegacyDb214a9;
  final bool supportsMultiBillTypesSqlIn;
  final bool supportsM0S4KeysetAndBookRevision;
  final bool supportsOrderV2SummaryExactLedgerFilter;
  final bool isExplicitProbe;

  /// 服务端握手版本是否支持 `v1.9.3+` 关联退款红字冲销（`POST /fortune/bill/refund`）。
  bool get supportsLinkedRefundV193 =>
      !isLegacyDb214a9 &&
      (!isExplicitProbe || _isAtLeastSemver(apiVersion, 1, 9, 3));

  static bool _isAtLeastSemver(
    String rawVersion,
    int reqMaj,
    int reqMin,
    int reqPat,
  ) {
    final String stripped = rawVersion.trim().replaceFirst(RegExp('^[vV]'), '');
    final String core = stripped.split(RegExp('[-+]')).first;
    final List<String> parts = core.split('.');
    if (parts.length < 3) {
      return false;
    }
    final int major = int.tryParse(parts[0]) ?? 0;
    final int minor = int.tryParse(parts[1]) ?? 0;
    final int patch = int.tryParse(parts[2]) ?? 0;
    if (major != reqMaj) return major > reqMaj;
    if (minor != reqMin) return minor > reqMin;
    return patch >= reqPat;
  }

  /// `>= 839f0b2 / v1.8.2-freeze` 原生支持 Compat P3 `PATCH /fortune/goods/keeper/{bookId}/{goodsKeeperId}/incrementUsage` 原子递增；
  /// 旧版 `db214a9` 不含该第 257 号端点，客户端必须双层禁用卡片一键 `+1` 快捷钮（0 非原子 GET+PUT 回退）。
  bool get supportsGoodsAtomicUsageIncrement => !isLegacyDb214a9;

  static bool _isAtLeast182(String rawVersion) {
    final String stripped = rawVersion.replaceFirst(RegExp('^[vV]'), '');
    final String core = stripped.split(RegExp('[-+]')).first;
    final List<String> parts = core.split('.');
    if (parts.length < 3) {
      return false;
    }
    final int major = int.tryParse(parts[0]) ?? 0;
    final int minor = int.tryParse(parts[1]) ?? 0;
    final int patch = int.tryParse(parts[2]) ?? 0;
    if (major != 1) {
      return major > 1;
    }
    if (minor != 8) {
      return minor > 8;
    }
    return patch >= 2;
  }

  @override
  List<Object?> get props => <Object?>[
        apiVersion,
        isLegacyDb214a9,
        supportsMultiBillTypesSqlIn,
        supportsM0S4KeysetAndBookRevision,
        supportsOrderV2SummaryExactLedgerFilter,
      ];
}

/// 真实有符号会计资金流向枚举（供 UI 匹配 Mode A~D 正向流入 / 负向流出 / 转账紫 / 中性色卡）。
enum AccountingFlowDirection {
  inflow,
  outflow,
  transfer,
  neutral,
}

/// 单笔流水真实有符号会计方向展示描述符（严格对齐《卷 A-02 §5.1》）。
///
/// 【工程约束 / 防误报】
/// 严禁盲目取 `abs()` 后按 `billType` 硬贴死正负号！
/// - 正支出展示 `−¥x`、负支出（消费退款）展示 `退款 +¥x`；
/// - 正收入/正理财收益展示 `+¥x`、负收入/负收益展示 `冲减 −¥x`；
/// - 余额调整正差额展示 `调增 +¥x`、负差额展示 `调减 −¥x`。
@immutable
class SignedBillAccountingDisplay extends Equatable {
  const SignedBillAccountingDisplay({
    required this.semanticPrefix,
    required this.signedDisplayMoney,
    required this.forcePlusSign,
    required this.flowDirection,
  });

  /// 反向冲正或系统调整前缀标签（如 `''`、`'退款'`、`'冲减'`、`'冲回'`、`'调增'`、`'调减'`）。
  final String semanticPrefix;

  /// 保留真实会计正负方向的金额值对象（交由 `SensitiveAmountText` / `AmountMaskCubit` 格式化与脱敏）。
  final DecimalMoney signedDisplayMoney;

  /// 正向流入（如正收入、消费退款 `+¥x`、调增 `+¥x`）是否显式输出 `+` 号。
  final bool forcePlusSign;

  final AccountingFlowDirection flowDirection;

  @override
  List<Object?> get props => <Object?>[
        semanticPrefix,
        signedDisplayMoney,
        forcePlusSign,
        flowDirection,
      ];
}

/// 账单分类拆分金额明细项（对齐服务端 `BillCategoryAmountVo.java`）。
@immutable
class BillCategoryAmountDto extends Equatable {
  const BillCategoryAmountDto({
    required this.categoryId,
    required this.categoryName,
    required this.amount,
    this.icon,
  });

  factory BillCategoryAmountDto.fromJson(Map<String, Object?> json) {
    return BillCategoryAmountDto(
      categoryId: _parseBillInt(json['categoryId'] ?? json['id']) ?? 0,
      categoryName:
          _preserveNonBlankBillText(json['categoryName'] ?? json['name']),
      icon: _normalizeBillOptStr(json['icon']),
      amount: _parseLosslessMoney(json['amount']) ?? DecimalMoney.zero,
    );
  }

  final int categoryId;
  final String categoryName;
  final String? icon;
  final DecimalMoney amount;

  @override
  List<Object?> get props => <Object?>[categoryId, categoryName, icon, amount];
}

/// 账单关联标签项（对齐服务端 `FortuneTagVo.java`）。
@immutable
class BillTagItemDto extends Equatable {
  const BillTagItemDto({
    required this.tagId,
    required this.tagName,
    this.bookId,
    this.parentId = kDictionaryRootParentId,
    this.icon,
    this.canExpense = true,
    this.canIncome = true,
    this.canTransfer = true,
    this.enable = true,
    this.sort = 0,
    this.remark = '',
  });

  factory BillTagItemDto.fromJson(Map<String, Object?> json) {
    final int? rawParent = _parseBillInt(json['parentId']);
    return BillTagItemDto(
      tagId: _parseBillInt(json['tagId'] ?? json['id']) ?? 0,
      tagName: _preserveNonBlankBillText(json['tagName'] ?? json['name']),
      bookId: _parseBillInt(json['bookId']),
      parentId:
          (rawParent == null || rawParent <= 0) ? kDictionaryRootParentId : rawParent,
      icon: _normalizeBillOptStr(json['icon']),
      canExpense: _parseBillBool(json['canExpense'], fallback: true),
      canIncome: _parseBillBool(json['canIncome'], fallback: true),
      canTransfer: _parseBillBool(json['canTransfer'], fallback: true),
      enable: _parseBillBool(json['enable'], fallback: true),
      sort: _parseBillInt(json['sort']) ?? 0,
      remark: _preserveNonBlankBillText(json['remark']),
    );
  }

  final int tagId;
  final String tagName;
  final int? bookId;
  final int parentId;
  final String? icon;
  final bool canExpense;
  final bool canIncome;
  final bool canTransfer;
  final bool enable;
  final int sort;
  final String remark;

  @override
  List<Object?> get props => <Object?>[
        tagId,
        tagName,
        bookId,
        parentId,
        icon,
        canExpense,
        canIncome,
        canTransfer,
        enable,
        sort,
        remark,
      ];
}

/// 账单关联成员项（对齐服务端 `FortuneMemberVo.java`）。
@immutable
class BillMemberItemDto extends Equatable {
  const BillMemberItemDto({
    required this.memberId,
    required this.memberName,
    this.bookId,
    this.icon,
    this.enable = true,
    this.sort = 0,
    this.remark = '',
  });

  factory BillMemberItemDto.fromJson(Map<String, Object?> json) {
    return BillMemberItemDto(
      memberId: _parseBillInt(json['memberId'] ?? json['id']) ?? 0,
      memberName:
          _preserveNonBlankBillText(json['memberName'] ?? json['name']),
      bookId: _parseBillInt(json['bookId']),
      icon: _normalizeBillOptStr(json['icon']),
      enable: _parseBillBool(json['enable'], fallback: true),
      sort: _parseBillInt(json['sort']) ?? 0,
      remark: _preserveNonBlankBillText(json['remark']),
    );
  }

  final int memberId;
  final String memberName;
  final int? bookId;
  final String? icon;
  final bool enable;
  final int sort;
  final String remark;

  @override
  List<Object?> get props => <Object?>[
        memberId,
        memberName,
        bookId,
        icon,
        enable,
        sort,
        remark,
      ];
}

/// 账单附加费（手续费 / 优惠）明细项（对齐服务端 `FortuneBillExtraVo.java`）。
@immutable
class BillExtraItemDto extends Equatable {
  const BillExtraItemDto({
    required this.extraType,
    required this.amount,
    this.extraId,
    this.billId,
    this.accountSide,
    this.categoryId,
    this.remark = '',
  });

  factory BillExtraItemDto.fromJson(Map<String, Object?> json) {
    return BillExtraItemDto(
      extraId: _parseBillInt(json['extraId'] ?? json['id']),
      billId: _parseBillInt(json['billId']),
      extraType: _parseBillInt(json['extraType']) ?? 1,
      amount: _parseLosslessMoney(json['amount']) ?? DecimalMoney.zero,
      accountSide: _parseBillInt(json['accountSide']),
      categoryId: _parseBillInt(json['categoryId']),
      remark: _preserveNonBlankBillText(json['remark']),
    );
  }

  final int? extraId;
  final int? billId;

  /// `1` 手续费 / `2` 优惠。
  final int extraType;
  final DecimalMoney amount;

  /// `1` 转出账户侧 (`from`) / `2` 转入账户侧 (`to`)。
  final int? accountSide;
  final int? categoryId;
  final String remark;

  bool get isFee => extraType == 1;
  bool get isDiscount => extraType == 2;
  bool get isToAccountSide => accountSide == 2;

  String get extraTypeLabelZh => isDiscount ? '优惠' : '手续费';

  String extraTypeLabelForLocale(String languageCode) =>
      languageCode.trim().toLowerCase().startsWith('en')
          ? (isDiscount ? 'Discount' : 'Fee')
          : extraTypeLabelZh;

  @override
  List<Object?> get props => <Object?>[
        extraId,
        billId,
        extraType,
        amount,
        accountSide,
        categoryId,
        remark,
      ];
}

/// 完整无损主流水领域/传输值对象（严格 1:1 对齐服务端 `FortuneBillVo.java` 全部字段，高精度金额保留历史 4 位小数）。
@immutable
class FortuneBillDto extends Equatable {
  FortuneBillDto({
    required this.billId,
    required this.bookId,
    required this.title,
    required this.tradeTime,
    required this.billType,
    required this.amount,
    this.bookName = '',
    this.orderId,
    this.accountId,
    this.accountName = '',
    this.accountIcon,
    this.toAccountId,
    this.toAccountName = '',
    this.toAccountIcon,
    this.payeeId,
    this.payeeName = '',
    this.payeeIcon,
    this.currencyCode = 'CNY',
    this.convertedAmount,
    this.toCurrencyCode,
    this.bookConvertedAmount,
    this.confirm = true,
    this.include = true,
    this.remark = '',
    this.hasFile = false,
    this.orderComponent,
    this.orderLedgerVersion,
    this.recycleBin = false,
    List<BillCategoryAmountDto> categoryAmountPair =
        const <BillCategoryAmountDto>[],
    List<BillTagItemDto> tagList = const <BillTagItemDto>[],
    List<BillMemberItemDto> memberList = const <BillMemberItemDto>[],
    List<BillExtraItemDto> extras = const <BillExtraItemDto>[],
      this.refundOfBillId,
    this.refundOfBillTitle,
    this.refundedAmount,
    this.refundableRemainingAmount,
    this.refundStatus = 'NONE',
})  : categoryAmountPair =
            List<BillCategoryAmountDto>.unmodifiable(categoryAmountPair),
        tagList = List<BillTagItemDto>.unmodifiable(tagList),
        memberList = List<BillMemberItemDto>.unmodifiable(memberList),
        extras = List<BillExtraItemDto>.unmodifiable(extras);

  factory FortuneBillDto.fromJson(
    Map<String, Object?> json, {
    String fallbackCurrencyCode = 'CNY',
  }) {
    final int parsedBillType = _parseBillInt(json['billType']) ?? 1;
    final List<BillCategoryAmountDto> parsedCategories =
        _decodeSubList<BillCategoryAmountDto>(
      json['categoryAmountPair'],
      BillCategoryAmountDto.fromJson,
    );
    final List<BillTagItemDto> parsedTags = _decodeSubList<BillTagItemDto>(
      json['tagList'],
      BillTagItemDto.fromJson,
    );
    final List<BillMemberItemDto> parsedMembers =
        _decodeSubList<BillMemberItemDto>(
      json['memberList'],
      BillMemberItemDto.fromJson,
    );
    final List<BillExtraItemDto> parsedExtras =
        _decodeSubList<BillExtraItemDto>(
      json['extras'],
      BillExtraItemDto.fromJson,
    );

    final String rawCurr =
        json['currencyCode']?.toString().trim().toUpperCase() ?? '';
    final String? rawToCurr = _normalizeBillOptStr(json['toCurrencyCode'])
        ?.toUpperCase();
    final String rawTitle = _preserveNonBlankBillText(json['title']);
    final String fallbackTitle = parsedCategories.isNotEmpty &&
            parsedCategories.first.categoryName.trim().isNotEmpty
        ? parsedCategories.first.categoryName
        : (BillTypeCapability.registry[parsedBillType]?.labelZh ?? '账单流水');

    return FortuneBillDto(
      billId: _parseBillInt(json['billId'] ?? json['id']) ?? 0,
      bookId: _parseBillInt(json['bookId']) ?? 0,
      bookName: _preserveNonBlankBillText(json['bookName']),
      title: rawTitle.isNotEmpty ? rawTitle : fallbackTitle,
      tradeTime: normalizeTradeTimeString(json['tradeTime']),
      billType: parsedBillType,
      orderId: _parseBillInt(json['orderId']),
      accountId: _parseBillInt(json['accountId']),
      accountName: _preserveNonBlankBillText(json['accountName']),
      accountIcon: _normalizeBillOptStr(json['accountIcon']),
      toAccountId: _parseBillInt(json['toAccountId']),
      toAccountName: _preserveNonBlankBillText(json['toAccountName']),
      toAccountIcon: _normalizeBillOptStr(json['toAccountIcon']),
      payeeId: _parseBillInt(json['payeeId']),
      payeeName: _preserveNonBlankBillText(json['payeeName']),
      payeeIcon: _normalizeBillOptStr(json['payeeIcon']),
      amount: _parseLosslessMoney(json['amount']) ?? DecimalMoney.zero,
      currencyCode:
          rawCurr.isEmpty ? fallbackCurrencyCode.toUpperCase() : rawCurr,
      convertedAmount: _parseLosslessMoney(json['convertedAmount']),
      toCurrencyCode: rawToCurr,
      bookConvertedAmount: _parseLosslessMoney(json['bookConvertedAmount']),
      confirm: _parseBillBool(json['confirm'], fallback: true),
      include: _parseBillBool(json['include'], fallback: true),
      remark: _preserveNonBlankBillText(json['remark']),
      hasFile: _parseBillBool(json['hasFile'], fallback: false),
      orderComponent: _normalizeBillOptStr(json['orderComponent'])?.toUpperCase(),
      orderLedgerVersion: _parseBillInt(json['orderLedgerVersion']),
      recycleBin: _parseBillBool(json['recycleBin'], fallback: false),
      categoryAmountPair: parsedCategories,
      tagList: parsedTags,
      memberList: parsedMembers,
      extras: parsedExtras,
      refundOfBillId: _parseBillInt(json['refundOfBillId']),
      refundOfBillTitle: _normalizeBillOptStr(json['refundOfBillTitle']),
      refundedAmount: _parseLosslessMoney(json['refundedAmount']),
      refundableRemainingAmount:
          _parseLosslessMoney(json['refundableRemainingAmount']),
      refundStatus:
          (_normalizeBillOptStr(json['refundStatus']) ?? 'NONE').toUpperCase(),
    );
  }

  final int billId;
  final int bookId;
  final String bookName;
  final String title;

  /// 秒级交易时间（归一化格式 `yyyy-MM-dd HH:mm:ss`）。
  final String tradeTime;

  /// `1..12` 对应 `BillTypeCapability` 12 行权威真值表。
  final int billType;
  final int? orderId;

  final int? accountId;
  final String accountName;
  final String? accountIcon;

  final int? toAccountId;
  final String toAccountName;
  final String? toAccountIcon;

  final int? payeeId;
  final String payeeName;
  final String? payeeIcon;

  final DecimalMoney amount;
  final String currencyCode;
  final DecimalMoney? convertedAmount;
  final String? toCurrencyCode;

  /// `M0-S4` 新增账本默认币种（本位币）折算金额。
  final DecimalMoney? bookConvertedAmount;

  final bool confirm;
  final bool include;
  final String remark;
  final bool hasFile;

  /// 单据 V2 组件分类（`'PRINCIPAL' | 'INTEREST' | 'FEE' | 'WRITE_OFF'`，普通流水或旧 V0 分录为 `null`）。
  final String? orderComponent;

  /// 单据 V2 账本版本（`1` 当前版本可编辑，`0` 历史旧版本禁原位编辑，普通流水为 `null`）。
  final int? orderLedgerVersion;

  /// 是否已作废移入回收站。
  final bool recycleBin;

  /// 是否属于旧账本 V0 单据历史流水（禁原位编辑）。
  bool get isLegacyOrderLedgerV0 => orderId != null && orderLedgerVersion == 0;

  final List<BillCategoryAmountDto> categoryAmountPair;
  final List<BillTagItemDto> tagList;
  final List<BillMemberItemDto> memberList;
  final List<BillExtraItemDto> extras;

  /// 关联 `BillTypeCapability` 12 行真值表能力对象。
  BillTypeCapability get capability =>
      BillTypeCapability.registry[billType] ?? BillTypeCapability.of(1);

  /// 交易自然日前缀（`yyyy-MM-dd`，无有效时间时返回 `'未知日期'`）。
  String get tradeDateKey {
    if (tradeTime.length >= 10) {
      return tradeTime.substring(0, 10);
    }
    return '未知日期';
  }

  String tradeDateKeyForLocale(String languageCode) {
    if (tradeTime.length >= 10) {
      return tradeTime.substring(0, 10);
    }
    return languageCode.trim().toLowerCase().startsWith('en')
        ? 'Unknown Date'
        : '未知日期';
  }

  /// 成员列表展示文案：**当 `memberList` 为空时恒显 `未指定`，绝不回退显示“本人”！**
  String get displayMemberNames {
    final List<String> names = memberList
        .map((BillMemberItemDto m) => m.memberName.trim())
        .where((String s) => s.isNotEmpty)
        .toList(growable: false);
    if (names.isEmpty) {
      return kUnassignedMemberLabelZh;
    }
    return names.join('、');
  }

  /// 分类汇总路径文案。
  String displayMemberNamesForLocale(String languageCode) {
    final bool isEn = languageCode.trim().toLowerCase().startsWith('en');
    final List<String> names = memberList
        .map((BillMemberItemDto m) => m.memberName.trim())
        .where((String s) => s.isNotEmpty)
        .toList(growable: false);
    if (names.isEmpty) {
      return isEn ? kUnassignedMemberLabelEn : kUnassignedMemberLabelZh;
    }
    return names.join(isEn ? ', ' : '、');
  }

  String get displayCategorySummary {
    final List<String> names = categoryAmountPair
        .map((BillCategoryAmountDto c) => c.categoryName.trim())
        .where((String s) => s.isNotEmpty)
        .toList(growable: false);
    if (names.isEmpty) {
      return capability.labelZh;
    }
    return names.join(' · ');
  }

  String displayCategorySummaryForLocale(String languageCode) {
    final List<String> names = categoryAmountPair
        .map((BillCategoryAmountDto c) => c.categoryName.trim())
        .where((String s) => s.isNotEmpty)
        .toList(growable: false);
    if (names.isEmpty) {
      return capability.labelForLocale(languageCode);
    }
    return names.join(' · ');
  }

  String displayTitleForLocale(String languageCode) {
    if (!languageCode.trim().toLowerCase().startsWith('en')) {
      return title;
    }
    if (title == capability.labelZh || title == '账单流水' || title == '单据分录') {
      return capability.labelEn;
    }
    return title;
  }

  /// 安全解析账本本位币折算额（对齐 `M0-S4 / M0-S5` 与旧 `< 1.8.2` 节点安全回退契约）：
  /// - `v1.8.2-freeze` 节点：直接返回 `bookConvertedAmount`（例如 `CNY` 账本下 `100 USD -> 780 HKD` 精确返回 `724.50`）；
  /// - 旧 `< 1.8.2` 节点 `bookConvertedAmount` 为空时：
  ///   1. 无账户（如无现金流核销单）或原币种已等于账本本位币 -> 安全回退 `amount`；
  ///   2. 跨币种非转账且 `convertedAmount` 非空（旧节点非转账 `convertedAmount` 即兑账本本位币）-> 回退 `convertedAmount`；
  ///   3. 跨币种转账且转入户币种恰好等于账本本位币且 `convertedAmount` 非空 -> 回退 `convertedAmount`；
  ///   4. 跨双外币转账（如 `USD -> HKD` 在 `CNY` 账本）且无 `bookConvertedAmount` -> 返回 `null`（绝不伪造汇率或误把 `780 HKD` 充作 `CNY`）。
  DecimalMoney? resolveEffectiveBookConvertedAmount({
    required String bookBaseCurrency,
  }) {
    if (bookConvertedAmount != null) {
      return bookConvertedAmount;
    }
    final String cleanBase = bookBaseCurrency.trim().toUpperCase();
    final String cleanOrig = currencyCode.trim().toUpperCase();
    if (accountId == null || cleanOrig.isEmpty || cleanOrig == cleanBase) {
      return amount;
    }
    if (billType != 3 && convertedAmount != null) {
      return convertedAmount;
    }
    if (billType == 3 &&
        toCurrencyCode != null &&
        toCurrencyCode!.trim().toUpperCase() == cleanBase &&
        convertedAmount != null) {
      return convertedAmount;
    }
    return null;
  }

  /// 是否存在跨币种原币/目标币与账本本位币差异（需在副行展示原币或双边折算流向）。
  bool hasCrossCurrencyDetail({required String bookBaseCurrency}) {
    final String base = bookBaseCurrency.trim().toUpperCase();
    final String orig = currencyCode.trim().toUpperCase();
    final String toCurr = (toCurrencyCode ?? '').trim().toUpperCase();
    if (orig.isNotEmpty && orig != base) {
      return true;
    }
    if (billType == 3 && toCurr.isNotEmpty && toCurr != orig) {
      return true;
    }
    return false;
  }

  /// 计算真实有符号会计方向展示契约（对齐《卷 A-02 §5.1》：禁止盲目 `abs()` 硬贴死正负号）。
  final int? refundOfBillId;
  final String? refundOfBillTitle;
  final DecimalMoney? refundedAmount;
  final DecimalMoney? refundableRemainingAmount;
  final String refundStatus;

  bool get isRefundBill => billType == 13;

  DecimalMoney get effectiveRefundedAmount =>
      refundedAmount ?? DecimalMoney.zero;

  DecimalMoney get effectiveRefundableRemaining {
    if (billType != 1 || refundStatus == 'FULL') {
      return DecimalMoney.zero;
    }
    if (refundableRemainingAmount != null) {
      return refundableRemainingAmount!.isNegative
          ? DecimalMoney.zero
          : refundableRemainingAmount!;
    }
    final DecimalMoney diff = amount.abs() - effectiveRefundedAmount.abs();
    return diff.isNegative ? DecimalMoney.zero : diff;
  }

  bool get isRefundableExpense =>
      billType == 1 &&
      !recycleBin &&
      amount.isPositive &&
      refundStatus != 'FULL' &&
      effectiveRefundableRemaining.isPositive;

  bool get hasRefundActivity =>
      billType == 1 &&
      (refundStatus == 'PARTIAL' ||
          refundStatus == 'FULL' ||
          effectiveRefundedAmount.isPositive);

  SignedBillAccountingDisplay resolveAccountingDisplay({
    DecimalMoney? targetAmount,
    String languageCode = 'zh',
  }) {
    final bool isEn = languageCode.trim().toLowerCase().startsWith('en');
    final DecimalMoney m = targetAmount ?? amount;
    if (billType == 13) {
      return SignedBillAccountingDisplay(
        semanticPrefix: '',
        signedDisplayMoney: m.abs(),
        forcePlusSign: true,
        flowDirection: AccountingFlowDirection.inflow,
      );
    }
    switch (billType) {
      // 支出向：正支出 `−¥x` vs 负支出（消费退款）`退款 +¥x`
      case 1:
      case 6:
      case 7:
      case 9:
      case 12:
        if (m.isPositive) {
          return SignedBillAccountingDisplay(
            semanticPrefix: '',
            signedDisplayMoney: -m.abs(),
            forcePlusSign: false,
            flowDirection: AccountingFlowDirection.outflow,
          );
        }
        if (m.isNegative) {
          return SignedBillAccountingDisplay(
            semanticPrefix: isEn ? 'Refund' : '退款',
            signedDisplayMoney: m.abs(),
            forcePlusSign: true,
            flowDirection: AccountingFlowDirection.inflow,
          );
        }
        return SignedBillAccountingDisplay(
          semanticPrefix: '',
          signedDisplayMoney: DecimalMoney.zero,
          forcePlusSign: false,
          flowDirection: AccountingFlowDirection.neutral,
        );

      // 收入与收益向：正收入/正收益 `+¥x` vs 负收入/负收益 `冲减 −¥x`
      case 2:
      case 5:
      case 8:
      case 10:
      case 11:
        if (m.isPositive) {
          return SignedBillAccountingDisplay(
            semanticPrefix: '',
            signedDisplayMoney: m.abs(),
            forcePlusSign: true,
            flowDirection: AccountingFlowDirection.inflow,
          );
        }
        if (m.isNegative) {
          return SignedBillAccountingDisplay(
            semanticPrefix: isEn ? 'Offset' : '冲减',
            signedDisplayMoney: -m.abs(),
            forcePlusSign: false,
            flowDirection: AccountingFlowDirection.outflow,
          );
        }
        return SignedBillAccountingDisplay(
          semanticPrefix: '',
          signedDisplayMoney: DecimalMoney.zero,
          forcePlusSign: false,
          flowDirection: AccountingFlowDirection.neutral,
        );

      // 内部转账：正转账保持无虚构正负号，负转账标注 `冲回 −¥x`
      case 3:
        if (m.isNegative) {
          return SignedBillAccountingDisplay(
            semanticPrefix: isEn ? 'Reversal' : '冲回',
            signedDisplayMoney: m,
            forcePlusSign: false,
            flowDirection: AccountingFlowDirection.transfer,
          );
        }
        return SignedBillAccountingDisplay(
          semanticPrefix: '',
          signedDisplayMoney: m,
          forcePlusSign: false,
          flowDirection: AccountingFlowDirection.transfer,
        );

      // 余额调整：按服务端有符号 delta 展示 `调增 +¥x` / `调减 −¥x`
      case 4:
        if (m.isPositive) {
          return SignedBillAccountingDisplay(
            semanticPrefix: isEn ? 'Adj+' : '调增',
            signedDisplayMoney: m,
            forcePlusSign: true,
            flowDirection: AccountingFlowDirection.inflow,
          );
        }
        if (m.isNegative) {
          return SignedBillAccountingDisplay(
            semanticPrefix: isEn ? 'Adj−' : '调减',
            signedDisplayMoney: m,
            forcePlusSign: false,
            flowDirection: AccountingFlowDirection.outflow,
          );
        }
        return SignedBillAccountingDisplay(
          semanticPrefix: isEn ? 'Adj' : '调平',
          signedDisplayMoney: DecimalMoney.zero,
          forcePlusSign: false,
          flowDirection: AccountingFlowDirection.neutral,
        );

      default:
        return SignedBillAccountingDisplay(
          semanticPrefix: '',
          signedDisplayMoney: m,
          forcePlusSign: false,
          flowDirection: AccountingFlowDirection.neutral,
        );
    }
  }

  /// 转化为跨特性轻量预览 DTO。
  BillPreviewItemDto toPreviewItem({String bookBaseCurrency = 'CNY'}) {
    return BillPreviewItemDto(
      billId: billId,
      bookId: bookId,
      title: title,
      billType: billType,
      amount: amount,
      convertedAmount: resolveEffectiveBookConvertedAmount(
        bookBaseCurrency: bookBaseCurrency,
      ),
      currencyCode: currencyCode,
      bookBaseCurrencyCode: bookBaseCurrency,
      accountName: accountName,
      toAccountName: toAccountName,
      categoryBreadcrumb: displayCategorySummary,
      payeeName: payeeName,
      memberName: displayMemberNames,
      tagNames: tagList.map((BillTagItemDto t) => t.tagName).toList(),
      tradeTime: tradeTime,
      confirm: confirm,
      include: include,
    );
  }

  FortuneBillDto copyWith({
    bool? confirm,
    bool? include,
    bool? hasFile,
    bool? recycleBin,
  }) {
    return FortuneBillDto(
      billId: billId,
      bookId: bookId,
      bookName: bookName,
      title: title,
      tradeTime: tradeTime,
      billType: billType,
      orderId: orderId,
      accountId: accountId,
      accountName: accountName,
      accountIcon: accountIcon,
      toAccountId: toAccountId,
      toAccountName: toAccountName,
      toAccountIcon: toAccountIcon,
      payeeId: payeeId,
      payeeName: payeeName,
      payeeIcon: payeeIcon,
      amount: amount,
      currencyCode: currencyCode,
      convertedAmount: convertedAmount,
      toCurrencyCode: toCurrencyCode,
      bookConvertedAmount: bookConvertedAmount,
      confirm: confirm ?? this.confirm,
      include: include ?? this.include,
      remark: remark,
      hasFile: hasFile ?? this.hasFile,
      orderComponent: orderComponent,
      orderLedgerVersion: orderLedgerVersion,
      recycleBin: recycleBin ?? this.recycleBin,
      categoryAmountPair: categoryAmountPair,
      tagList: tagList,
      memberList: memberList,
      extras: extras,
    );
  }

  /// 将服务端 Jackson `LocalDateTime`（`yyyy-MM-dd HH:mm:ss` 或 `yyyy-MM-ddTHH:mm:ss`）无损归一化为标准空格秒级串。
  static String normalizeTradeTimeString(Object? raw) {
    if (raw == null) {
      return '';
    }
    final String trimmed = raw.toString().trim();
    if (trimmed.isEmpty) {
      return '';
    }
    if (trimmed.length >= 19 &&
        (trimmed[10] == 'T' || trimmed[10] == 't' || trimmed[10] == ' ')) {
      return '${trimmed.substring(0, 10)} ${trimmed.substring(11, 19)}';
    }
    if (trimmed.length == 16 &&
        (trimmed[10] == 'T' || trimmed[10] == 't' || trimmed[10] == ' ')) {
      return '${trimmed.substring(0, 10)} ${trimmed.substring(11, 16)}:00';
    }
    if (trimmed.length == 10 && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(trimmed)) {
      return '$trimmed 00:00:00';
    }
    return trimmed;
  }

  @override
  List<Object?> get props => <Object?>[
        billId,
        bookId,
        bookName,
        title,
        tradeTime,
        billType,
        orderId,
        accountId,
        accountName,
        accountIcon,
        toAccountId,
        toAccountName,
        toAccountIcon,
        payeeId,
        payeeName,
        payeeIcon,
        amount,
        currencyCode,
        convertedAmount,
        toCurrencyCode,
        bookConvertedAmount,
        confirm,
        include,
        remark,
        hasFile,
        orderComponent,
        orderLedgerVersion,
        recycleBin,
        categoryAmountPair,
        tagList,
        memberList,
        extras,
              refundOfBillId,
        refundOfBillTitle,
        refundedAmount,
        refundableRemainingAmount,
        refundStatus,
];
}

/// 主流水分页模式枚举（对齐 `M0-S4 PageDTO.paginationMode`：`'KEYSET' | 'OFFSET'`）。
enum BillPaginationMode {
  keyset('KEYSET'),
  offset('OFFSET');

  const BillPaginationMode(this.wireCode);

  final String wireCode;

  /// 旧 `< 1.8.2` 节点 `paginationMode` 为 `null` 或空串时严格按 `'OFFSET'` 处理。
  static BillPaginationMode fromWire(Object? raw) {
    final String upper = raw?.toString().trim().toUpperCase() ?? '';
    if (upper == 'KEYSET') {
      return BillPaginationMode.keyset;
    }
    return BillPaginationMode.offset;
  }
}

/// 单一快照四象限分页结果 DTO（对齐 `M0-S4 / M0-S5 PageDTO<FortuneBillVo>`）。
///
/// 【工程约束 / 防误报】
/// `nextCursorAmount` 统一通过 `Decimal` 规范化为无科学计数法的无损十进制字符串承载，彻底杜绝 `double` 精度漂移！
@immutable
class BillPageResultDto extends Equatable {
  BillPageResultDto({
    required List<FortuneBillDto> rows,
    required this.total,
    this.bookRevision,
    this.paginationMode = BillPaginationMode.offset,
    this.nextCursorTradeTime,
    this.nextCursorAmount,
    this.nextCursorBillId,
    this.fxQuarantinedCount = 0,
    this.timeQuarantinedCount = 0,
    this.conversionIncomplete = false,
  }) : rows = List<FortuneBillDto>.unmodifiable(rows);

  factory BillPageResultDto.fromJson(
    Map<String, Object?> json, {
    String fallbackCurrencyCode = 'CNY',
  }) {
    final Object? rawRows = json['rows'] ?? json['records'] ?? json['list'];
    final List<FortuneBillDto> parsedRows = <FortuneBillDto>[];
    if (rawRows is Iterable) {
      for (final Object? item in rawRows) {
        if (item is Map) {
          parsedRows.add(
            FortuneBillDto.fromJson(
              item.map(
                (Object? k, Object? v) =>
                    MapEntry<String, Object?>(k.toString(), v),
              ),
              fallbackCurrencyCode: fallbackCurrencyCode,
            ),
          );
        }
      }
    }

    final int parsedTotal =
        _parseBillInt(json['total'] ?? json['count']) ?? parsedRows.length;
    final int? parsedRevision = _parseBillInt(json['bookRevision']);
    final BillPaginationMode mode =
        BillPaginationMode.fromWire(json['paginationMode']);
    final String? rawNextTime = _normalizeBillOptStr(json['nextCursorTradeTime']);
    final String? normalizedNextTime = rawNextTime == null
        ? null
        : FortuneBillDto.normalizeTradeTimeString(rawNextTime);
    final String? normalizedNextAmount =
        normalizeLosslessCursorAmountString(json['nextCursorAmount']);
    final int? parsedNextBillId = _parseBillInt(json['nextCursorBillId']);
    final int parsedFxQuarantined =
        _parseBillInt(json['fxQuarantinedCount']) ?? 0;
    final int parsedTimeQuarantined =
        _parseBillInt(json['timeQuarantinedCount']) ?? 0;
    final bool parsedIncomplete = _parseBillBool(
          json['conversionIncomplete'],
          fallback: false,
        ) ||
        parsedFxQuarantined > 0;

    return BillPageResultDto(
      rows: parsedRows,
      total: parsedTotal,
      bookRevision: parsedRevision,
      paginationMode: mode,
      nextCursorTradeTime:
          (normalizedNextTime == null || normalizedNextTime.isEmpty)
              ? null
              : normalizedNextTime,
      nextCursorAmount: normalizedNextAmount,
      nextCursorBillId: parsedNextBillId,
      fxQuarantinedCount: parsedFxQuarantined,
      timeQuarantinedCount: parsedTimeQuarantined,
      conversionIncomplete: parsedIncomplete,
    );
  }

  final List<FortuneBillDto> rows;
  final int total;

  /// `M0-S4` 账本流水单调修订水位号（`v1.8.2-freeze` 下恒非空，旧 `< 1.8.2` 节点为 `null`）。
  final int? bookRevision;
  final BillPaginationMode paginationMode;

  /// 下一页时间游标（`yyyy-MM-dd HH:mm:ss`，`OFFSET` 或空页时为 `null`）。
  final String? nextCursorTradeTime;

  /// 下一页本币折算额游标（无损十进制字符串，`OFFSET` 或空页时为 `null`）。
  final String? nextCursorAmount;

  /// 下一页同向二级主键决胜游标（`OFFSET` 或空页时为 `null`）。
  final int? nextCursorBillId;

  /// `M0-S5` 缺汇率隔离流水笔数。
  final int fxQuarantinedCount;

  /// `M0-S5` 双空/损坏时间隔离流水笔数。
  final int timeQuarantinedCount;

  /// `M0-S5` 是否存在未折算外币隔离流水。
  final bool conversionIncomplete;

  DecimalMoney? get nextCursorAmountMoney =>
      nextCursorAmount == null ? null : DecimalMoney.tryParse(nextCursorAmount);

  /// 将 JSON `BigDecimal` 数字或字符串规范化为无科学计数法的精确十进制字符串（绝不经 `double` 转换）。
  static String? normalizeLosslessCursorAmountString(Object? raw) {
    if (raw == null) {
      return null;
    }
    final String text = raw.toString().trim();
    if (text.isEmpty) {
      return null;
    }
    final Decimal? parsed = Decimal.tryParse(text);
    if (parsed == null) {
      return null;
    }
    if (RegExp(r'^-?\d+(\.\d+)?$').hasMatch(text)) {
      return text;
    }
    return parsed.toString();
  }

  @override
  List<Object?> get props => <Object?>[
        rows,
        total,
        bookRevision,
        paginationMode,
        nextCursorTradeTime,
        nextCursorAmount,
        nextCursorBillId,
        fxQuarantinedCount,
        timeQuarantinedCount,
        conversionIncomplete,
      ];
}

/// 主流水排序列枚举（对齐 `FortuneBillQuery.orderColumn`）。
enum BillSortColumn {
  /// 默认「按日分组」时间轴模式（走 `(bill.trade_time, bill.bill_id)` 同向复合索引）。
  tradeTime('tradeTime', '按日分组', 'By Time'),

  /// 「大额平铺」本位币金额分析模式（走 `(bill.book_converted_amount, bill.bill_id)` 同向复合索引）。
  convertedAmount('convertedAmount', '大额平铺', 'By Amount');

  const BillSortColumn(this.wireName, this.labelZh, this.labelEn);

  final String wireName;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String languageCode) => CompiledLocaleCatalog.t(
        languageCode,
        this == BillSortColumn.convertedAmount
            ? 'domain.bill_sort_col.converted_amount'
            : 'domain.bill_sort_col.trade_time',
      );
}

/// 主流水排序方向枚举（严格对齐服务端 `AbstractQuery.java:29-30`，**严禁发送缩写 `'desc'` / `'asc'`**！）。
enum BillSortDirection {
  descending('descending', '降序 ↓', 'Desc ↓'),
  ascending('ascending', '升序 ↑', 'Asc ↑');

  const BillSortDirection(this.wireName, this.labelZh, this.labelEn);

  final String wireName;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String languageCode) =>
      CompiledLocaleCatalog.t(languageCode, 'domain.bill_sort_dir.$wireName');
}

/// 主流水全量 13 项筛选控件 + 2 项显式排序参数（映射全部 17 个精确查询排序参数）。
@immutable
class BillStreamFilterQuery extends Equatable {
  BillStreamFilterQuery({
    this.tradeTimeStartTime,
    this.tradeTimeEndTime,
    this.amountMin,
    this.amountMax,
    this.accountId,
    List<int> billTypes = const <int>[],
    List<int> categoryIds = const <int>[],
    List<int> tagIds = const <int>[],
    List<int> memberIds = const <int>[],
    this.payeeId,
    this.title = '',
    this.remark = '',
    this.confirm,
    this.include,
    this.orderId,
    this.fileInclude,
    this.orderColumn = BillSortColumn.tradeTime,
    this.orderDirection = BillSortDirection.descending,
  })  : billTypes = List<int>.unmodifiable(_dedupPositiveInts(billTypes)),
        categoryIds = List<int>.unmodifiable(_dedupPositiveInts(categoryIds)),
        tagIds = List<int>.unmodifiable(_dedupPositiveInts(tagIds)),
        memberIds = List<int>.unmodifiable(_dedupPositiveInts(memberIds));

  static final BillStreamFilterQuery initial = BillStreamFilterQuery();

  static final RegExp _yyyyMmDdRegex = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  // ① 起止交易日期 (2 参数: tradeTimeStartTime / tradeTimeEndTime)
  final String? tradeTimeStartTime;
  final String? tradeTimeEndTime;

  // ② 账单原币金额区间 (2 参数: amountMin / amountMax，支持负数区间筛退款流水)
  final DecimalMoney? amountMin;
  final DecimalMoney? amountMax;

  // ③ 资金账户 (1 参数: accountId)
  final int? accountId;

  // ④ 流水类型多选 (1 参数: billTypes，覆盖 1..12 全 12 类)
  final List<int> billTypes;

  // ⑤ 分类 ID 集合 (1 参数: categoryIds，前置强校 <= 500)
  final List<int> categoryIds;

  // ⑥ 标签 ID 集合 (1 参数: tagIds，前置强校 <= 500)
  final List<int> tagIds;

  // ⑦ 记账成员 ID 集合 (1 参数: memberIds，前置强校 <= 500)
  final List<int> memberIds;

  // ⑧ 交易对象商户 (1 参数: payeeId)
  final int? payeeId;

  // ⑨ 标题关键字 (1 参数: title，与顶部快捷搜索框双向绑定)
  final String title;

  // ⑩ 独立备注关键字 (1 参数: remark，与 title 物理分离！)
  final String remark;

  // ⑪ 确认状态 (1 参数: confirm)
  final bool? confirm;

  // ⑫ 计入统计状态 (1 参数: include)
  final bool? include;

  // ⑬ 关联单据 ID (1 参数: orderId，及可选票据开关 fileInclude)
  final int? orderId;
  final bool? fileInclude;

  // ⑯ & ⑰ 显式排序列与全拼排序方向 (2 参数: orderColumn / orderDirection)
  final BillSortColumn orderColumn;
  final BillSortDirection orderDirection;

  /// 当前激活的筛选控件项数（`0..13`，与筛选胶囊徽章 1:1 严格联动）。
  int get activeFilterControlCount {
    int count = 0;
    if (_hasText(tradeTimeStartTime) || _hasText(tradeTimeEndTime)) {
      count += 1;
    }
    if (amountMin != null || amountMax != null) {
      count += 1;
    }
    if (accountId != null) {
      count += 1;
    }
    if (billTypes.isNotEmpty) {
      count += 1;
    }
    if (categoryIds.isNotEmpty) {
      count += 1;
    }
    if (tagIds.isNotEmpty) {
      count += 1;
    }
    if (memberIds.isNotEmpty) {
      count += 1;
    }
    if (payeeId != null) {
      count += 1;
    }
    if (_hasText(title)) {
      count += 1;
    }
    if (_hasText(remark)) {
      count += 1;
    }
    if (confirm != null) {
      count += 1;
    }
    if (include != null) {
      count += 1;
    }
    if (orderId != null || fileInclude != null) {
      count += 1;
    }
    return count;
  }

  bool get hasAnyActiveFilter => activeFilterControlCount > 0;

  /// 清空全部 13 项筛选条件（保留或可选重置当前排序模式）。
  BillStreamFilterQuery clearAll13Filters({bool resetSortToDefault = false}) {
    return BillStreamFilterQuery(
      orderColumn: resetSortToDefault ? BillSortColumn.tradeTime : orderColumn,
      orderDirection:
          resetSortToDefault ? BillSortDirection.descending : orderDirection,
    );
  }

  /// 发包前本地强校集合上界（`<= 500`）、枚举合法性（`billTypes ∈ 1..12`）、日期格式与有符号金额区间。
  ValidationFailure? validateBeforeRequest() {
    const BillContractBounds bounds = BillContractBounds();

    final ValidationFailure? btErr = bounds.validateQueryCollectionSize(
      billTypes,
      fieldName: 'billTypes',
    );
    if (btErr != null) {
      return btErr;
    }
    for (final int t in billTypes) {
      if (!BillTypeCapability.registry.containsKey(t)) {
        return ValidationFailure('流水类型筛选包含非法枚举值: $t（合法范围 1..12）');
      }
    }

    final ValidationFailure? catErr = bounds.validateQueryCollectionSize(
      categoryIds,
      fieldName: 'categoryIds',
    );
    if (catErr != null) {
      return catErr;
    }

    final ValidationFailure? tagErr = bounds.validateQueryCollectionSize(
      tagIds,
      fieldName: 'tagIds',
    );
    if (tagErr != null) {
      return tagErr;
    }

    final ValidationFailure? memErr = bounds.validateQueryCollectionSize(
      memberIds,
      fieldName: 'memberIds',
    );
    if (memErr != null) {
      return memErr;
    }

    final String? cleanStart = _cleanTrim(tradeTimeStartTime);
    final String? cleanEnd = _cleanTrim(tradeTimeEndTime);
    if (cleanStart != null && !_yyyyMmDdRegex.hasMatch(cleanStart)) {
      return ValidationFailure(
        '起始日期请按 年-月-日 格式填写（当前：$cleanStart）',
      );
    }
    if (cleanEnd != null && !_yyyyMmDdRegex.hasMatch(cleanEnd)) {
      return ValidationFailure(
        '结束日期请按 年-月-日 格式填写（当前：$cleanEnd）',
      );
    }
    if (cleanStart != null &&
        cleanEnd != null &&
        cleanStart.compareTo(cleanEnd) > 0) {
      return const ValidationFailure('起始交易日期不能晚于结束交易日期');
    }

    if (amountMin != null &&
        amountMax != null &&
        amountMin!.compareTo(amountMax!) > 0) {
      return const ValidationFailure('最小账单金额不能大于最大账单金额');
    }

    if (orderId != null && orderId! <= 0) {
      return const ValidationFailure('关联单据 ID 必须为正整数');
    }

    return null;
  }

  /// 构造严格对齐 `FortuneBillQuery.java` 的 HTTP Query 参数字典（含防 `103` 跨模式游标严格互斥硬校验！）。
  Map<String, Object?> toWireQueryParameters({
    required int bookId,
    required bool recycleBin,
    required int pageSize,
    int pageNum = 1,
    BillPaginationMode? explicitPaginationMode,
    String? cursorTradeTime,
    String? cursorAmount,
    int? cursorBillId,
    int? singleLegacyBillTypeOverride,
  }) {
    if (bookId <= 0) {
      throw const ValidationFailure('账本 ID 必须为正整数');
    }
    final ValidationFailure? filterErr = validateBeforeRequest();
    if (filterErr != null) {
      throw filterErr;
    }

    // ── 防 103 游标严格互斥校验 ──
    final bool hasTimeCursor =
        cursorTradeTime != null && cursorTradeTime.trim().isNotEmpty;
    final bool hasAmountCursor =
        cursorAmount != null && cursorAmount.trim().isNotEmpty;
    final bool hasIdCursor = cursorBillId != null;

    if (hasTimeCursor && hasAmountCursor) {
      throw const ValidationFailure(
        '游标互斥违规：严禁同时携带 cursorTradeTime 与 cursorAmount',
      );
    }
    if ((hasTimeCursor || hasAmountCursor) && !hasIdCursor) {
      throw const ValidationFailure(
        '半游标违规：传入主排序列游标时必须同时传入 cursorBillId',
      );
    }
    if (hasIdCursor && !hasTimeCursor && !hasAmountCursor) {
      throw const ValidationFailure(
        '半游标违规：传入 cursorBillId 时必须同时传入对应排序列的游标值',
      );
    }
    if (orderColumn == BillSortColumn.tradeTime && hasAmountCursor) {
      throw const ValidationFailure(
        '跨模式游标违规：tradeTime 排序模式下严禁携带 cursorAmount',
      );
    }
    if (orderColumn == BillSortColumn.convertedAmount && hasTimeCursor) {
      throw const ValidationFailure(
        '跨模式游标违规：convertedAmount 排序模式下严禁携带 cursorTradeTime',
      );
    }
    if (explicitPaginationMode == BillPaginationMode.offset &&
        (hasTimeCursor || hasAmountCursor || hasIdCursor)) {
      throw const ValidationFailure(
        'OFFSET 分页降级模式下严禁携带任何 cursor* 参数',
      );
    }

    final Map<String, Object?> params = <String, Object?>{
      'bookId': bookId,
      'recycleBin': recycleBin,
      'pageNum': (hasTimeCursor || hasAmountCursor) ? 1 : pageNum,
      'pageSize': pageSize,
      'orderColumn': orderColumn.wireName,
      'orderDirection': orderDirection.wireName,
    };

    if (explicitPaginationMode != null) {
      params['paginationMode'] = explicitPaginationMode.wireCode;
    }

    final String? cleanStart = _cleanTrim(tradeTimeStartTime);
    if (cleanStart != null) {
      params['tradeTimeStartTime'] = cleanStart;
    }
    final String? cleanEnd = _cleanTrim(tradeTimeEndTime);
    if (cleanEnd != null) {
      params['tradeTimeEndTime'] = cleanEnd;
    }
    if (amountMin != null) {
      params['amountMin'] = amountMin!.value.toString();
    }
    if (amountMax != null) {
      params['amountMax'] = amountMax!.value.toString();
    }
    if (accountId != null) {
      params['accountId'] = accountId;
    }

    if (singleLegacyBillTypeOverride != null) {
      params['billType'] = singleLegacyBillTypeOverride;
    } else if (billTypes.isNotEmpty) {
      params['billTypes'] = billTypes.join(',');
    }

    if (categoryIds.isNotEmpty) {
      params['categoryIds'] = categoryIds.join(',');
    }
    if (tagIds.isNotEmpty) {
      params['tagIds'] = tagIds.join(',');
    }
    if (memberIds.isNotEmpty) {
      params['memberIds'] = memberIds.join(',');
    }
    if (payeeId != null) {
      params['payeeId'] = payeeId;
    }
    final String? cleanTitle = _cleanTrim(title);
    if (cleanTitle != null) {
      params['title'] = cleanTitle;
    }
    final String? cleanRemark = _cleanTrim(remark);
    if (cleanRemark != null) {
      params['remark'] = cleanRemark;
    }
    if (confirm != null) {
      params['confirm'] = confirm;
    }
    if (include != null) {
      params['include'] = include;
    }
    if (orderId != null) {
      params['orderId'] = orderId;
    }
    if (fileInclude != null) {
      params['fileInclude'] = fileInclude;
    }

    if (hasTimeCursor && cursorBillId != null) {
      params['cursorTradeTime'] = cursorTradeTime.trim();
      params['cursorBillId'] = cursorBillId;
    } else if (hasAmountCursor && cursorBillId != null) {
      final String? normalizedAmt =
          BillPageResultDto.normalizeLosslessCursorAmountString(cursorAmount);
      if (normalizedAmt == null) {
        throw ValidationFailure('非法 cursorAmount 十进制数值: $cursorAmount');
      }
      params['cursorAmount'] = normalizedAmt;
      params['cursorBillId'] = cursorBillId;
    }

    return params;
  }

  BillStreamFilterQuery copyWith({
    String? tradeTimeStartTime,
    bool clearTradeTimeStart = false,
    String? tradeTimeEndTime,
    bool clearTradeTimeEnd = false,
    DecimalMoney? amountMin,
    bool clearAmountMin = false,
    DecimalMoney? amountMax,
    bool clearAmountMax = false,
    int? accountId,
    bool clearAccountId = false,
    List<int>? billTypes,
    List<int>? categoryIds,
    List<int>? tagIds,
    List<int>? memberIds,
    int? payeeId,
    bool clearPayeeId = false,
    String? title,
    String? remark,
    bool? confirm,
    bool clearConfirm = false,
    bool? include,
    bool clearInclude = false,
    int? orderId,
    bool clearOrderId = false,
    bool? fileInclude,
    bool clearFileInclude = false,
    BillSortColumn? orderColumn,
    BillSortDirection? orderDirection,
  }) {
    return BillStreamFilterQuery(
      tradeTimeStartTime: clearTradeTimeStart
          ? null
          : (tradeTimeStartTime ?? this.tradeTimeStartTime),
      tradeTimeEndTime:
          clearTradeTimeEnd ? null : (tradeTimeEndTime ?? this.tradeTimeEndTime),
      amountMin: clearAmountMin ? null : (amountMin ?? this.amountMin),
      amountMax: clearAmountMax ? null : (amountMax ?? this.amountMax),
      accountId: clearAccountId ? null : (accountId ?? this.accountId),
      billTypes: billTypes ?? this.billTypes,
      categoryIds: categoryIds ?? this.categoryIds,
      tagIds: tagIds ?? this.tagIds,
      memberIds: memberIds ?? this.memberIds,
      payeeId: clearPayeeId ? null : (payeeId ?? this.payeeId),
      title: title ?? this.title,
      remark: remark ?? this.remark,
      confirm: clearConfirm ? null : (confirm ?? this.confirm),
      include: clearInclude ? null : (include ?? this.include),
      orderId: clearOrderId ? null : (orderId ?? this.orderId),
      fileInclude: clearFileInclude ? null : (fileInclude ?? this.fileInclude),
      orderColumn: orderColumn ?? this.orderColumn,
      orderDirection: orderDirection ?? this.orderDirection,
    );
  }

  static List<int> _dedupPositiveInts(Iterable<int> items) {
    final List<int> out = <int>[];
    final Set<int> seen = <int>{};
    for (final int v in items) {
      if (v > 0 && seen.add(v)) {
        out.add(v);
      }
    }
    return out;
  }

  static bool _hasText(String? raw) => raw != null && raw.trim().isNotEmpty;

  static String? _cleanTrim(String? raw) {
    if (raw == null) {
      return null;
    }
    final String t = raw.trim();
    return t.isEmpty ? null : t;
  }

  @override
  List<Object?> get props => <Object?>[
        tradeTimeStartTime,
        tradeTimeEndTime,
        amountMin,
        amountMax,
        accountId,
        billTypes,
        categoryIds,
        tagIds,
        memberIds,
        payeeId,
        title,
        remark,
        confirm,
        include,
        orderId,
        fileInclude,
        orderColumn,
        orderDirection,
      ];
}

/// `L3` 跨模块共享轻量筛选与极速记账字典选项（供主流水 13 项筛选抽屉与极速记账分类/标签/商户/成员选择共用）。
@immutable
class FilterDictionaryOptionDto extends Equatable {
  const FilterDictionaryOptionDto({
    required this.id,
    required this.name,
    this.parentId = kDictionaryRootParentId,
    this.depth = 1,
    this.breadcrumbPath = '',
    this.categoryType,
    this.icon,
    this.enable = true,
    this.canExpense = true,
    this.canIncome = true,
    this.canTransfer = true,
    this.isLeaf = true,
  });

  final int id;
  final String name;
  final int parentId;
  final int depth;
  final String breadcrumbPath;
  final CategoryTypeEnum? categoryType;
  final String? icon;
  final bool enable;
  final bool canExpense;
  final bool canIncome;
  final bool canTransfer;
  final bool isLeaf;

  String get displayLabel =>
      breadcrumbPath.trim().isNotEmpty ? breadcrumbPath.trim() : name;

  /// 按当前流水类型（`1` 支出 / `2` 收入 / `3` 转账 / `5` 收益）过滤标签或商户的方向权限。
  bool supportsDirectionForBillType(int billType) {
    if (!enable) {
      return false;
    }
    return switch (billType) {
      1 || 7 || 9 || 12 || 13 => canExpense,
      2 || 5 || 8 || 10 || 11 => canIncome,
      3 => canTransfer,
      _ => false,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        name,
        parentId,
        depth,
        breadcrumbPath,
        categoryType,
        icon,
        enable,
        canExpense,
        canIncome,
        canTransfer,
        isLeaf,
      ];
}

/// 当前账本四类字典筛选选项预热快照（分类树、标签树、启用商户、启用成员）。
@immutable
class BookFilterDictionariesSnapshot extends Equatable {
  BookFilterDictionariesSnapshot({
    required this.bookId,
    List<FilterDictionaryOptionDto> categories =
        const <FilterDictionaryOptionDto>[],
    List<FilterDictionaryOptionDto> tags = const <FilterDictionaryOptionDto>[],
    List<FilterDictionaryOptionDto> payees =
        const <FilterDictionaryOptionDto>[],
    List<FilterDictionaryOptionDto> members =
        const <FilterDictionaryOptionDto>[],
  })  : categories = List<FilterDictionaryOptionDto>.unmodifiable(categories),
        tags = List<FilterDictionaryOptionDto>.unmodifiable(tags),
        payees = List<FilterDictionaryOptionDto>.unmodifiable(payees),
        members = List<FilterDictionaryOptionDto>.unmodifiable(members);

  static const BookFilterDictionariesSnapshot empty =
      BookFilterDictionariesSnapshot._empty();

  const BookFilterDictionariesSnapshot._empty()
      : bookId = 0,
        categories = const <FilterDictionaryOptionDto>[],
        tags = const <FilterDictionaryOptionDto>[],
        payees = const <FilterDictionaryOptionDto>[],
        members = const <FilterDictionaryOptionDto>[];

  final int bookId;
  final List<FilterDictionaryOptionDto> categories;
  final List<FilterDictionaryOptionDto> tags;
  final List<FilterDictionaryOptionDto> payees;
  final List<FilterDictionaryOptionDto> members;

  @override
  List<Object?> get props =>
      <Object?>[bookId, categories, tags, payees, members];
}

/// `L3` 跨特性读取账本级筛选字典预热只读抽象端口（由 `L2 dictionaries` 实现、`L1 app` 注入 `L2 bills`，零 `L2 <-> L2` 横向依赖）。
abstract interface class BookFilterDictionariesLookupPort {
  Future<BookFilterDictionariesSnapshot> fetchBookFilterDictionaries({
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  });
}

/// 单据 V2 详情快照（1:1 对齐服务端 `FinanceOrderDetailVo.java`，供极速记账台单据分录管线前置门禁与乐观锁 `expectedVersion` 使用）。
@immutable
class FinanceOrderQuickAddContextDto extends Equatable {
  FinanceOrderQuickAddContextDto({
    required this.orderId,
    required this.bookId,
    required this.orderType,
    required this.status,
    required this.reconciliationStatus,
    required this.currencyCode,
    required this.version,
    this.title = '',
    this.statusDesc,
    this.counterpartyName = '',
    this.dueDate,
    this.remark,
    this.reconciliationNote,
    this.pendingAmount,
    this.settledAmount,
    List<String> allowedEntryActions = const <String>[],
  }) : allowedEntryActions =
            List<String>.unmodifiable(allowedEntryActions);

  factory FinanceOrderQuickAddContextDto.fromJson(Map<String, Object?> json) {
    final Object? rawAllowed = json['allowedEntryActions'];
    final List<String> actions = rawAllowed is Iterable
        ? rawAllowed
            .map((Object? e) => e?.toString().trim().toUpperCase() ?? '')
            .where((String s) => s.isNotEmpty)
            .toList(growable: false)
        : const <String>[];
    final String rawCurr =
        json['currencyCode']?.toString().trim().toUpperCase() ?? '';
    return FinanceOrderQuickAddContextDto(
      orderId: _parseBillInt(json['orderId'] ?? json['id']) ?? 0,
      bookId: _parseBillInt(json['bookId']) ?? 0,
      orderType: _parseBillInt(json['type'] ?? json['orderType']) ?? 1,
      status: _parseBillInt(json['status']) ?? 100,
      statusDesc: _normalizeBillOptStr(json['statusDesc']),
      reconciliationStatus:
          json['reconciliationStatus']?.toString().trim().toUpperCase() ??
              'READY',
      reconciliationNote: _normalizeBillOptStr(json['reconciliationNote']),
      currencyCode: rawCurr.isEmpty ? 'CNY' : rawCurr,
      version: _parseBillInt(json['version']) ?? 0,
      title: json['title']?.toString().trim() ?? '',
      counterpartyName: json['counterpartyName']?.toString().trim() ?? '',
      dueDate: _normalizeBillOptStr(json['dueDate']),
      remark: _normalizeBillOptStr(json['remark']),
      pendingAmount: _parseLosslessMoney(json['pendingAmount']),
      settledAmount: _parseLosslessMoney(json['settledAmount']),
      allowedEntryActions: actions,
    );
  }

  final int orderId;
  final int bookId;

  /// `1` 报销单 / `2` 借出债权单 / `3` 借入债务单。
  final int orderType;

  /// `100` 预立项草稿 / `200` 进行中 / `1000` 已归档。
  final int status;
  final String? statusDesc;

  /// `'READY' | 'REVIEW_REQUIRED'`。
  final String reconciliationStatus;
  final String? reconciliationNote;
  final String currencyCode;
  final int version;
  final String title;
  final String counterpartyName;
  final String? dueDate;
  final String? remark;
  final DecimalMoney? pendingAmount;
  final DecimalMoney? settledAmount;
  final List<String> allowedEntryActions;

  /// 客户端正交核对状态强制只读硬锁覆写（`reconciliationStatus != 'READY'` 或 `pendingAmount == null`）。
  bool get isClientForcedReadOnlyHardLock {
    if (reconciliationStatus.trim().toUpperCase() != 'READY') {
      return true;
    }
    if (pendingAmount == null) {
      return true;
    }
    return false;
  }

  /// 对齐《卷 C-01 §8.3 图 8C》：`status` 属于 `{100 INIT, 200 USING}` 且 `READY && pendingAmount != null` 可写，`1000 CLOSE` 或待核对硬锁只读。
  bool get isReadOnlyLocked {
    if (status != 100 && status != 200) {
      return true;
    }
    return isClientForcedReadOnlyHardLock;
  }

  /// 客户端强制覆写后的有效允许分录动作白名单（硬锁或归档时强制返回 `const <String>[]`，兜底防御服务端组装器下发非空数组陷阱）。
  List<String> get effectiveAllowedEntryActions =>
      isReadOnlyLocked ? const <String>[] : allowedEntryActions;

  String get displayStatusLabel {
    if (statusDesc != null && statusDesc!.trim().isNotEmpty) {
      return '${statusDesc!.trim()} ($status)';
    }
    return switch (status) {
      100 => '草稿',
      200 => '进行中',
      1000 => '已归档',
      _ => '状态 ($status)',
    };
  }

  String displayStatusLabelForLocale(String languageCode) {
    if (!languageCode.trim().toLowerCase().startsWith('en')) {
      return displayStatusLabel;
    }
    return switch (status) {
      100 => 'Draft',
      200 => 'In Progress',
      1000 => 'Archived',
      _ => 'Status ($status)',
    };
  }

  @override
  List<Object?> get props => <Object?>[
        orderId,
        bookId,
        orderType,
        status,
        statusDesc,
        reconciliationStatus,
        reconciliationNote,
        currencyCode,
        version,
        title,
        counterpartyName,
        dueDate,
        remark,
        pendingAmount,
        settledAmount,
        allowedEntryActions,
      ];
}

/// 跨模块唤起极速记账台动作种类。
enum QuickAddLaunchKind {
  createNew,
  editExisting,
  copySameStyle,
}

/// `L3` 跨特性唤起极速记账台意图值对象（由主流水行「编辑 / 复制同款」、总览快捷记账卡或单据详情分发，零 `L2 <-> L2` 横向依赖）。
@immutable
class QuickAddLaunchIntent extends Equatable {
  const QuickAddLaunchIntent({
    required this.intentNonce,
    required this.kind,
    required this.bookId,
    this.groupId,
    this.initialBillType = 1,
    this.sourceBill,
    this.orderContext,
    this.sourceActionCode,
  });

  final int intentNonce;
  final QuickAddLaunchKind kind;
  final int bookId;
  final int? groupId;
  final int initialBillType;
  final FortuneBillDto? sourceBill;
  final FinanceOrderQuickAddContextDto? orderContext;
  final String? sourceActionCode;

  @override
  List<Object?> get props => <Object?>[
        intentNonce,
        kind,
        bookId,
        groupId,
        initialBillType,
        sourceBill,
        orderContext,
        sourceActionCode,
      ];
}

/// 总览看板或入账回执卡穿透跳转主流水意图对象（如左胶囊「普通待确认 `{confirm: false}`」、支出分类构成穿透、回执卡 `#billId` 直达高亮并展开详情抽屉）。
@immutable
class BillStreamNavigationIntent extends Equatable {
  const BillStreamNavigationIntent({
    required this.intentNonce,
    required this.bookId,
    required this.presetFilter,
    this.focusBillId,
    this.openDetailSheet = false,
    this.openRecycleBin = false,
    this.sourceLabel = '',
  });

  final int intentNonce;
  final int bookId;
  final BillStreamFilterQuery presetFilter;
  final int? focusBillId;
  final bool openDetailSheet;
  final bool openRecycleBin;
  final String sourceLabel;

  @override
  List<Object?> get props => <Object?>[
        intentNonce,
        bookId,
        presetFilter,
        focusBillId,
        openDetailSheet,
        openRecycleBin,
        sourceLabel,
      ];
}

/// 总览看板或单据回执穿透跳转「报销与借贷单据工作台」意图对象（零 `L2 <-> L2` 横向依赖）。
@immutable
class FinanceOrdersNavigationIntent extends Equatable {
  const FinanceOrdersNavigationIntent({
    required this.intentNonce,
    required this.bookId,
    this.focusOrderId,
    this.focusEntryBillId,
    this.presetType,
    this.presetStatus,
    this.presetSettlementState,
    this.openReconciliationWorkbench = false,
    this.collapseModalEditor = false,
    this.sourceLabel = '',
  });

  final int intentNonce;
  final int bookId;
  final int? focusOrderId;
  final int? focusEntryBillId;
  final int? presetType;
  final int? presetStatus;
  final String? presetSettlementState;
  final bool openReconciliationWorkbench;
  final bool collapseModalEditor;
  final String sourceLabel;

  @override
  List<Object?> get props => <Object?>[
        intentNonce,
        bookId,
        focusOrderId,
        focusEntryBillId,
        presetType,
        presetStatus,
        presetSettlementState,
        openReconciliationWorkbench,
        collapseModalEditor,
        sourceLabel,
      ];
}

/// 单据分录切换 `include / exclude` 等动作触发关联父单据刷新最新 `version` 通知事件（对齐《卷 C-01》图 7C）。
@immutable
class OrderVersionRefreshNotice extends Equatable {
  const OrderVersionRefreshNotice({
    required this.noticeNonce,
    required this.bookId,
    required this.orderId,
    required this.triggerBillId,
    required this.reason,
  });

  final int noticeNonce;
  final int bookId;
  final int orderId;
  final int triggerBillId;
  final String reason;

  @override
  List<Object?> get props =>
      <Object?>[noticeNonce, bookId, orderId, triggerBillId, reason];
}

/// 弱网超时执行「第一步：切回原账本并清空全部 13 项筛选」前保存的完整筛选与账本上下文快照（对齐《卷 A-02 §6.1》核对完成后一键恢复）。
@immutable
class BillStreamPreVerifySnapshot extends Equatable {
  const BillStreamPreVerifySnapshot({
    required this.filter,
    required this.recycleBinMode,
    this.groupId,
    this.groupRole,
    this.bookId,
    this.baseCurrency = 'CNY',
  });

  final BillStreamFilterQuery filter;
  final bool recycleBinMode;
  final int? groupId;
  final GroupRole? groupRole;
  final int? bookId;
  final String baseCurrency;

  @override
  List<Object?> get props => <Object?>[
        filter,
        recycleBinMode,
        groupId,
        groupRole,
        bookId,
        baseCurrency,
      ];
}

/// `L3` 总览、主流水、极速记账台与单据跨特性协同信号状态（严守 `L2` 零横向 `import`）。
@immutable
class BillStreamCoordinationState extends Equatable {
  const BillStreamCoordinationState({
    this.pendingNavigationIntent,
    this.pendingFinanceOrdersIntent,
    this.pendingQuickAddIntent,
    this.latestOrderVersionNotice,
    this.activeWeakNetPending,
    this.pendingWeakNetResolutionCommand,
    this.lastMutatedBookId,
    this.lastMasterDataGroupId,
    this.lastMasterDataBookId,
    this.lastMutationAction = '',
    this.bookMutationCounter = 0,
    this.masterDataMutationCounter = 0,
    this.nextNonce = 1,
  });

  static const BillStreamCoordinationState initial =
      BillStreamCoordinationState();

  final BillStreamNavigationIntent? pendingNavigationIntent;
  final FinanceOrdersNavigationIntent? pendingFinanceOrdersIntent;
  final QuickAddLaunchIntent? pendingQuickAddIntent;
  final OrderVersionRefreshNotice? latestOrderVersionNotice;
  final WeakNetPendingSummaryDto? activeWeakNetPending;
  final WeakNetManualResolutionCommand? pendingWeakNetResolutionCommand;
  final int? lastMutatedBookId;
  final int? lastMasterDataGroupId;
  final int? lastMasterDataBookId;
  final String lastMutationAction;
  final int bookMutationCounter;
  final int masterDataMutationCounter;
  final int nextNonce;

  BillStreamCoordinationState copyWith({
    BillStreamNavigationIntent? pendingNavigationIntent,
    bool clearNavigationIntent = false,
    FinanceOrdersNavigationIntent? pendingFinanceOrdersIntent,
    bool clearFinanceOrdersIntent = false,
    QuickAddLaunchIntent? pendingQuickAddIntent,
    bool clearQuickAddIntent = false,
    OrderVersionRefreshNotice? latestOrderVersionNotice,
    WeakNetPendingSummaryDto? activeWeakNetPending,
    bool clearActiveWeakNetPending = false,
    WeakNetManualResolutionCommand? pendingWeakNetResolutionCommand,
    bool clearWeakNetResolutionCommand = false,
    int? lastMutatedBookId,
    int? lastMasterDataGroupId,
    bool clearLastMasterDataGroupId = false,
    int? lastMasterDataBookId,
    bool clearLastMasterDataBookId = false,
    String? lastMutationAction,
    int? bookMutationCounter,
    int? masterDataMutationCounter,
    int? nextNonce,
  }) {
    return BillStreamCoordinationState(
      pendingNavigationIntent: clearNavigationIntent
          ? null
          : (pendingNavigationIntent ?? this.pendingNavigationIntent),
      pendingFinanceOrdersIntent: clearFinanceOrdersIntent
          ? null
          : (pendingFinanceOrdersIntent ?? this.pendingFinanceOrdersIntent),
      pendingQuickAddIntent: clearQuickAddIntent
          ? null
          : (pendingQuickAddIntent ?? this.pendingQuickAddIntent),
      latestOrderVersionNotice:
          latestOrderVersionNotice ?? this.latestOrderVersionNotice,
      activeWeakNetPending: clearActiveWeakNetPending
          ? null
          : (activeWeakNetPending ?? this.activeWeakNetPending),
      pendingWeakNetResolutionCommand: clearWeakNetResolutionCommand
          ? null
          : (pendingWeakNetResolutionCommand ??
              this.pendingWeakNetResolutionCommand),
      lastMutatedBookId: lastMutatedBookId ?? this.lastMutatedBookId,
      lastMasterDataGroupId: clearLastMasterDataGroupId
          ? null
          : (lastMasterDataGroupId ?? this.lastMasterDataGroupId),
      lastMasterDataBookId: clearLastMasterDataBookId
          ? null
          : (lastMasterDataBookId ?? this.lastMasterDataBookId),
      lastMutationAction: lastMutationAction ?? this.lastMutationAction,
      bookMutationCounter: bookMutationCounter ?? this.bookMutationCounter,
      masterDataMutationCounter:
          masterDataMutationCounter ?? this.masterDataMutationCounter,
      nextNonce: nextNonce ?? this.nextNonce,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        pendingNavigationIntent,
        pendingFinanceOrdersIntent,
        pendingQuickAddIntent,
        latestOrderVersionNotice,
        activeWeakNetPending,
        pendingWeakNetResolutionCommand,
        lastMutatedBookId,
        lastMasterDataGroupId,
        lastMasterDataBookId,
        lastMutationAction,
        bookMutationCounter,
        masterDataMutationCounter,
        nextNonce,
      ];
}

/// `L3` 总览 <-> 主流水 <-> 极速记账台 <-> 单据无耦合协调总线。
class BillStreamCoordinationCubit extends Cubit<BillStreamCoordinationState> {
  BillStreamCoordinationCubit() : super(BillStreamCoordinationState.initial);

  /// 由总览胶囊/卡片或入账回执卡发起穿透主流水并预填筛选条件 / `#billId` 高亮与详情展开。
  void requestNavigateToBillStream({
    required int bookId,
    required BillStreamFilterQuery presetFilter,
    int? focusBillId,
    bool openDetailSheet = false,
    bool openRecycleBin = false,
    String sourceLabel = '',
  }) {
    final int nonce = state.nextNonce;
    emit(
      state.copyWith(
        pendingNavigationIntent: BillStreamNavigationIntent(
          intentNonce: nonce,
          bookId: bookId,
          presetFilter: presetFilter,
          focusBillId: focusBillId,
          openDetailSheet: openDetailSheet,
          openRecycleBin: openRecycleBin,
          sourceLabel: sourceLabel,
        ),
        nextNonce: nonce + 1,
      ),
    );
  }

  /// 主流水消费穿透意图后幂等确认清除，避免重复覆盖用户后续筛选。
  void consumeNavigationIntent(int intentNonce) {
    if (state.pendingNavigationIntent?.intentNonce != intentNonce) {
      return;
    }
    emit(state.copyWith(clearNavigationIntent: true));
  }

  /// 由总览右胶囊「单据待确认分录」或单据回执穿透跳转至报销与借贷单据工作台。
  void requestNavigateToFinanceOrders({
    required int bookId,
    int? focusOrderId,
    int? focusEntryBillId,
    int? presetType,
    int? presetStatus,
    String? presetSettlementState,
    bool openReconciliationWorkbench = false,
    bool collapseModalEditor = false,
    String sourceLabel = '',
  }) {
    final int nonce = state.nextNonce;
    emit(
      state.copyWith(
        pendingFinanceOrdersIntent: FinanceOrdersNavigationIntent(
          intentNonce: nonce,
          bookId: bookId,
          focusOrderId: focusOrderId,
          focusEntryBillId: focusEntryBillId,
          presetType: presetType,
          presetStatus: presetStatus,
          presetSettlementState: presetSettlementState,
          openReconciliationWorkbench: openReconciliationWorkbench,
          collapseModalEditor: collapseModalEditor,
          sourceLabel: sourceLabel,
        ),
        nextNonce: nonce + 1,
      ),
    );
  }

  /// 单据工作台或宿主壳消费跳转意图后幂等确认清除。
  void consumeFinanceOrdersIntent(int intentNonce) {
    if (state.pendingFinanceOrdersIntent?.intentNonce != intentNonce) {
      return;
    }
    emit(state.copyWith(clearFinanceOrdersIntent: true));
  }

  /// 由主流水行「编辑 / 复制同款」、总览快捷记账卡或单据详情请求打开极速记账台。
  void requestOpenQuickAdd({
    required QuickAddLaunchKind kind,
    required int bookId,
    int? groupId,
    int initialBillType = 1,
    FortuneBillDto? sourceBill,
    FinanceOrderQuickAddContextDto? orderContext,
    String? sourceActionCode,
  }) {
    final int nonce = state.nextNonce;
    emit(
      state.copyWith(
        pendingQuickAddIntent: QuickAddLaunchIntent(
          intentNonce: nonce,
          kind: kind,
          bookId: bookId,
          groupId: groupId,
          initialBillType: initialBillType,
          sourceBill: sourceBill,
          orderContext: orderContext,
          sourceActionCode: sourceActionCode,
        ),
        nextNonce: nonce + 1,
      ),
    );
  }

  /// 极速记账台宿主消费启动意图后幂等确认清除。
  void consumeQuickAddIntent(int intentNonce) {
    if (state.pendingQuickAddIntent?.intentNonce != intentNonce) {
      return;
    }
    emit(state.copyWith(clearQuickAddIntent: true));
  }

  /// 极速记账未决提交恢复器向主流水页同步当前未决锁状态（`null` 表示未决锁已彻底清除）。
  void publishWeakNetPendingState(WeakNetPendingSummaryDto? summary) {
    if (summary == null) {
      emit(state.copyWith(clearActiveWeakNetPending: true));
    } else {
      emit(state.copyWith(activeWeakNetPending: summary));
    }
  }

  /// 主流水页第二步人工核对点击「已看到入账·清理未决」或「确认未入账·解锁提交」时发出裁决指令。
  void requestResolveWeakNetPending({
    required DraftSlotKey slotKey,
    required WeakNetManualResolutionAction action,
    bool legacyDuplicateRiskAcknowledged = false,
  }) {
    final int nonce = state.nextNonce;
    emit(
      state.copyWith(
        pendingWeakNetResolutionCommand: WeakNetManualResolutionCommand(
          commandNonce: nonce,
          slotKey: slotKey,
          action: action,
          legacyDuplicateRiskAcknowledged: legacyDuplicateRiskAcknowledged,
        ),
        nextNonce: nonce + 1,
      ),
    );
  }

  /// 极速记账未决恢复器消费主流水页人工裁决指令后幂等清除。
  void consumeWeakNetResolutionCommand(int commandNonce) {
    if (state.pendingWeakNetResolutionCommand?.commandNonce != commandNonce) {
      return;
    }
    emit(state.copyWith(clearWeakNetResolutionCommand: true));
  }

  /// 主流水或极速记账写操作成功后广播账本数据变更，驱动总览与主流水刷新最新水位；
  /// 若该流水关联 `orderId != null`，同步发出父单据刷新最新 `version` 信号。
  void notifyBillMutated({
    required int bookId,
    required int billId,
    int? orderId,
    String mutationAction = 'bill_mutated',
  }) {
    final int nonce = state.nextNonce;
    final OrderVersionRefreshNotice? orderNotice = orderId == null
        ? state.latestOrderVersionNotice
        : OrderVersionRefreshNotice(
            noticeNonce: nonce,
            bookId: bookId,
            orderId: orderId,
            triggerBillId: billId,
            reason: mutationAction,
          );
    emit(
      state.copyWith(
        latestOrderVersionNotice: orderNotice,
        lastMutatedBookId: bookId,
        lastMutationAction: mutationAction,
        bookMutationCounter: state.bookMutationCounter + 1,
        nextNonce: nonce + 1,
      ),
    );
  }

  /// 资金账户或账本字典（分类 / 标签 / 交易对象 / 成员）新增、编辑、启停、四向权限切换或回收站恢复后广播主数据变更，
  /// 驱动极速记账台在严守 `L2` 零横向导入的前提下实时热刷新可用账户与字典快照。
  void notifyMasterDataMutated({
    int? groupId,
    int? bookId,
    String mutationAction = 'master_data_mutated',
  }) {
    final int nonce = state.nextNonce;
    emit(
      state.copyWith(
        lastMasterDataGroupId: groupId,
        clearLastMasterDataGroupId: groupId == null,
        lastMasterDataBookId: bookId,
        clearLastMasterDataBookId: bookId == null,
        lastMutationAction: mutationAction,
        masterDataMutationCounter: state.masterDataMutationCounter + 1,
        nextNonce: nonce + 1,
      ),
    );
  }
}

String _preserveNonBlankBillText(Object? raw) {
  if (raw == null) {
    return '';
  }
  final String text = raw.toString();
  return text.trim().isEmpty ? '' : text;
}

DecimalMoney? _parseLosslessMoney(Object? raw) {
  if (raw == null) {
    return null;
  }
  final String text = raw.toString().trim();
  if (text.isEmpty) {
    return null;
  }
  return DecimalMoney.tryParse(text);
}

List<T> _decodeSubList<T>(
  Object? raw,
  T Function(Map<String, Object?> json) mapper,
) {
  if (raw is! Iterable) {
    return <T>[];
  }
  final List<T> out = <T>[];
  for (final Object? item in raw) {
    if (item is Map) {
      out.add(
        mapper(
          item.map(
            (Object? k, Object? v) =>
                MapEntry<String, Object?>(k.toString(), v),
          ),
        ),
      );
    }
  }
  return out;
}

int? _parseBillInt(Object? raw) {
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

bool _parseBillBool(Object? raw, {required bool fallback}) {
  if (raw == null) {
    return fallback;
  }
  if (raw is bool) {
    return raw;
  }
  if (raw is num) {
    return raw != 0;
  }
  final String s = raw.toString().trim().toLowerCase();
  if (s == 'true' || s == '1') {
    return true;
  }
  if (s == 'false' || s == '0') {
    return false;
  }
  return fallback;
}

String? _normalizeBillOptStr(Object? raw) {
  if (raw == null) {
    return null;
  }
  final String s = raw.toString().trim();
  return s.isEmpty ? null : s;
}

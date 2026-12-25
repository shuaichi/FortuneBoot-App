import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:meta/meta.dart';

/// 账户原子布尔开关动作枚举（完整映射 `FortuneAccountRest` 12 条原子切换端点）。
enum AccountAtomicSwitchKind {
  canExpense('canExpense'),
  cannotExpense('cannotExpense'),
  canIncome('canIncome'),
  cannotIncome('cannotIncome'),
  canTransferOut('canTransferOut'),
  cannotTransferOut('cannotTransferOut'),
  canTransferIn('canTransferIn'),
  cannotTransferIn('cannotTransferIn'),
  includeAccount('includeAccount'),
  excludeAccount('excludeAccount'),
  enable('enable'),
  disable('disable');

  const AccountAtomicSwitchKind(this.wireSuffix);

  final String wireSuffix;
}

/// 资金账户分页结果载体。
@immutable
class AccountsPageDto extends Equatable {
  const AccountsPageDto({
    required this.rows,
    required this.total,
  });

  final List<FortuneAccountVo> rows;
  final int total;

  @override
  List<Object?> get props => <Object?>[rows, total];
}

/// 分组总资产、总负债与净资产汇总实体（对齐 `FortuneAssetsLiabilitiesVo`）。
@immutable
class FortuneAssetsLiabilitiesVo extends Equatable {
  FortuneAssetsLiabilitiesVo({
    DecimalMoney? totalAssets,
    DecimalMoney? totalLiabilities,
    DecimalMoney? netAssets,
  })  : totalAssets = totalAssets ?? DecimalMoney.zero,
        totalLiabilities = totalLiabilities ?? DecimalMoney.zero,
        netAssets = netAssets ?? DecimalMoney.zero;

  factory FortuneAssetsLiabilitiesVo.fromJson(Map<String, Object?> json) {
    final DecimalMoney assets = _parseMoney(json['totalAssets']);
    final DecimalMoney liabilities = _parseMoney(json['totalLiabilities']);
    final DecimalMoney net = json['netAssets'] != null
        ? _parseMoney(json['netAssets'])
        : (assets - liabilities.abs());
    return FortuneAssetsLiabilitiesVo(
      totalAssets: assets,
      totalLiabilities: liabilities,
      netAssets: net,
    );
  }

  /// 基于当前分组计入净值（`include == true && !recycleBin`）账户的本地兜底聚合。
  factory FortuneAssetsLiabilitiesVo.computeFromAccounts(
    Iterable<FortuneAccountVo> accounts,
  ) {
    DecimalMoney assets = DecimalMoney.zero;
    DecimalMoney liabilities = DecimalMoney.zero;
    DecimalMoney net = DecimalMoney.zero;
    for (final FortuneAccountVo acc in accounts) {
      if (!acc.include || acc.recycleBin) {
        continue;
      }
      net = net + acc.balance;
      if (acc.accountType.isLiability) {
        if (acc.balance.isNegative) {
          liabilities = liabilities + acc.balance.abs();
        } else if (acc.balance.isPositive) {
          assets = assets + acc.balance;
        }
      } else {
        if (acc.balance.isNegative) {
          liabilities = liabilities + acc.balance.abs();
        } else {
          assets = assets + acc.balance;
        }
      }
    }
    return FortuneAssetsLiabilitiesVo(
      totalAssets: assets,
      totalLiabilities: liabilities,
      netAssets: net,
    );
  }

  final DecimalMoney totalAssets;
  final DecimalMoney totalLiabilities;
  final DecimalMoney netAssets;

  @override
  List<Object?> get props =>
      <Object?>[totalAssets, totalLiabilities, netAssets];
}

/// 四类资金账户完整详情视图对象（对齐服务端 `FortuneAccountVo`）。
@immutable
class FortuneAccountVo extends Equatable {
  FortuneAccountVo({
    required this.accountId,
    required this.groupId,
    required this.accountName,
    required this.accountType,
    this.currencyCode = 'CNY',
    DecimalMoney? balance,
    this.initialBalance,
    this.creditLimit,
    this.apr,
    this.billDay,
    this.repayDay,
    this.cardNo,
    this.icon,
    this.include = true,
    this.enable = true,
    this.canExpense = true,
    this.canIncome = true,
    this.canTransferOut = true,
    this.canTransferIn = true,
    this.recycleBin = false,
    this.sort,
    this.remark = '',
  }) : balance = balance ?? DecimalMoney.zero;

  factory FortuneAccountVo.fromJson(Map<String, Object?> json) {
    final String rawCurr =
        (json['currencyCode'] ?? json['currency'])
                ?.toString()
                .trim()
                .toUpperCase() ??
            '';
    return FortuneAccountVo(
      accountId: _parseInt(json['accountId'] ?? json['id']) ?? 0,
      groupId: _parseInt(json['groupId']) ?? 0,
      accountName:
          (json['accountName'] ?? json['name'])?.toString().trim() ?? '',
      accountType: AccountTypeEnum.fromCode(_parseInt(json['accountType'])),
      currencyCode: rawCurr.isEmpty ? 'CNY' : rawCurr,
      balance: _parseMoney(json['balance']),
      initialBalance: _parseOptionalMoney(json['initialBalance']),
      creditLimit: _parseOptionalMoney(json['creditLimit']),
      apr: _parseOptionalDecimal(json['apr']),
      billDay: _normalizeWireDate(json['billDay']),
      repayDay: _normalizeWireDate(json['repayDay']),
      cardNo: _normalizeOptionalText(json['cardNo']),
      icon: _normalizeOptionalText(json['icon']),
      include: _parseBool(json['include'], fallback: true),
      enable: _parseBool(json['enable'], fallback: true),
      canExpense: _parseBool(json['canExpense'], fallback: true),
      canIncome: _parseBool(json['canIncome'], fallback: true),
      canTransferOut: _parseBool(json['canTransferOut'], fallback: true),
      canTransferIn: _parseBool(json['canTransferIn'], fallback: true),
      recycleBin: _parseBool(json['recycleBin'], fallback: false),
      sort: _parseInt(json['sort']),
      remark: json['remark']?.toString().trim() ?? '',
    );
  }

  final int accountId;
  final int groupId;
  final String accountName;
  final AccountTypeEnum accountType;
  final String currencyCode;
  final DecimalMoney balance;
  final DecimalMoney? initialBalance;
  final DecimalMoney? creditLimit;
  final Decimal? apr;
  final String? billDay;
  final String? repayDay;
  final String? cardNo;
  final String? icon;
  final bool include;
  final bool enable;
  final bool canExpense;
  final bool canIncome;
  final bool canTransferOut;
  final bool canTransferIn;
  final bool recycleBin;
  final int? sort;
  final String remark;

  /// 解析匹配的 19 张内置银行/支付品牌图标（优先显式 `icon` 键，次选名称或卡号 BIN 推断）。
  BankIconDescriptor? get resolvedBankIcon =>
      BankIconCatalog.findByIconKey(icon) ??
      BankIconCatalog.inferFromNameOrCardNo(
        accountName: accountName,
        cardNo: cardNo,
      );

  /// 信用账户已用负债额（当 `balance < 0` 时为 `|balance|`，否则为 `0`）。
  DecimalMoney get creditUsedAmount {
    if (accountType != AccountTypeEnum.credit || !balance.isNegative) {
      return DecimalMoney.zero;
    }
    return balance.abs();
  }

  /// 信用账户剩余可用额度（`creditLimit + balance`）。
  DecimalMoney? get availableCreditAmount {
    final DecimalMoney? limit = creditLimit;
    if (accountType != AccountTypeEnum.credit ||
        limit == null ||
        !limit.isPositive) {
      return null;
    }
    final DecimalMoney rawAvail = limit + balance;
    return rawAvail.isNegative ? DecimalMoney.zero : rawAvail;
  }

  /// 信用账户额度使用率百分比（`0..100` `Decimal`，供 `SensitivePercentageText` 统一遮蔽为 `••%`）。
  Decimal? get creditUsagePercent {
    final DecimalMoney? limit = creditLimit;
    if (accountType != AccountTypeEnum.credit ||
        limit == null ||
        !limit.isPositive) {
      return null;
    }
    final Decimal used = creditUsedAmount.value;
    return (used * Decimal.fromInt(100) / limit.value).toDecimal(
      scaleOnInfinitePrecision: 4,
    );
  }

  /// 信用账户进度条比例（`0.0 ~ 1.0`，供 `AmountPrivacyMasker.neutralizeShareRatio` 在隐藏态归中脱敏）。
  double get creditUsageShareRatio {
    final Decimal? pct = creditUsagePercent;
    if (pct == null) {
      return 0.0;
    }
    final double raw = (double.tryParse(pct.toString()) ?? 0.0) / 100.0;
    return raw.clamp(0.0, 1.0);
  }

  EnabledAccountOptionDto toEnabledOptionDto() {
    return EnabledAccountOptionDto(
      accountId: accountId,
      groupId: groupId,
      accountName: accountName,
      accountType: accountType,
      currencyCode: currencyCode,
      balance: balance,
      canExpense: canExpense,
      canIncome: canIncome,
      canTransferOut: canTransferOut,
      canTransferIn: canTransferIn,
      enable: enable,
      include: include,
      recycleBin: recycleBin,
      icon: icon,
      cardNo: cardNo,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        accountId,
        groupId,
        accountName,
        accountType,
        currencyCode,
        balance,
        initialBalance,
        creditLimit,
        apr,
        billDay,
        repayDay,
        cardNo,
        icon,
        include,
        enable,
        canExpense,
        canIncome,
        canTransferOut,
        canTransferIn,
        recycleBin,
        sort,
        remark,
      ];
}

/// `POST /fortune/account/add` 新建账户请求指令（对齐 `FortuneAccountAddCommand`）。
///
/// 【工程约束 / 防误报】
/// 最低兼容基线 `Server@db214a9` 尚无 `balance <-> initialBalance` 双向兜底，
/// 因此新建账户必须在序列化 JSON 中将用户输入的初始金额**同步双写至 `'balance'` 与 `'initialBalance'`**！
@immutable
class FortuneAccountAddCommand extends Equatable {
  const FortuneAccountAddCommand({
    required this.groupId,
    required this.accountName,
    required this.accountType,
    required this.currencyCode,
    required this.initialAmount,
    this.creditLimit,
    this.apr,
    this.billDay,
    this.repayDay,
    this.cardNo,
    this.icon,
    this.include = true,
    this.enable = true,
    this.canExpense = true,
    this.canIncome = true,
    this.canTransferOut = true,
    this.canTransferIn = true,
    this.sort,
    this.remark = '',
  });

  final int groupId;
  final String accountName;
  final AccountTypeEnum accountType;
  final String currencyCode;
  final DecimalMoney initialAmount;
  final DecimalMoney? creditLimit;
  final Decimal? apr;
  final String? billDay;
  final String? repayDay;
  final String? cardNo;
  final String? icon;
  final bool include;
  final bool enable;
  final bool canExpense;
  final bool canIncome;
  final bool canTransferOut;
  final bool canTransferIn;
  final int? sort;
  final String remark;

  Map<String, Object?> toValidatedJson() {
    if (groupId <= 0) {
      throw const ValidationFailure('groupId 必须为正整数');
    }
    final String cleanName = accountName.trim();
    if (cleanName.isEmpty) {
      throw const ValidationFailure('账户名称不能为空');
    }
    if (cleanName.runes.length > 50) {
      throw const ValidationFailure('账户名称长度不能超过 50 个字符');
    }
    final String validCurrency =
        SelectOptionDto.requireValidCurrencyCode(currencyCode);
    final String? validIcon =
        BankIconCatalog.validateAndNormalizeOptionalIcon(icon);
    final String cleanRemark = remark.trim();
    if (cleanRemark.runes.length > 512) {
      throw const ValidationFailure('账户备注长度不能超过 512 个字符');
    }
    final String? validBillDay = ServerClockFormatter.normalizeOptionalLocalDate(
      billDay,
      fieldLabel: '账单日',
    );
    final String? validRepayDay =
        ServerClockFormatter.normalizeOptionalLocalDate(
      repayDay,
      fieldLabel: '还款日',
    );
    if (creditLimit != null && creditLimit!.isNegative) {
      throw const ValidationFailure('信用额度不能为负数');
    }
    if (apr != null && apr! < Decimal.zero) {
      throw const ValidationFailure('年化利率 (APR) 不能为负数');
    }

    final Object dualAmountJson = _decimalToWireNumber(initialAmount.value);

    return <String, Object?>{
      'groupId': groupId,
      'accountName': cleanName,
      'accountType': accountType.code,
      'currencyCode': validCurrency,
      // 双基线 100% 兼容：同步双写 balance 与 initialBalance！
      'balance': dualAmountJson,
      'initialBalance': dualAmountJson,
      'creditLimit':
          creditLimit == null ? null : _decimalToWireNumber(creditLimit!.value),
      'apr': apr == null ? null : _decimalToWireNumber(apr!),
      'billDay': validBillDay,
      'repayDay': validRepayDay,
      'cardNo': _normalizeOptionalText(cardNo),
      'icon': validIcon,
      'include': include,
      'enable': enable,
      'canExpense': canExpense,
      'canIncome': canIncome,
      'canTransferOut': canTransferOut,
      'canTransferIn': canTransferIn,
      'sort': sort,
      'remark': cleanRemark,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        groupId,
        accountName,
        accountType,
        currencyCode,
        initialAmount,
        creditLimit,
        apr,
        billDay,
        repayDay,
        cardNo,
        icon,
        include,
        enable,
        canExpense,
        canIncome,
        canTransferOut,
        canTransferIn,
        sort,
        remark,
      ];
}

/// `PUT /fortune/account/modify` 编辑账户完整保真回传请求指令（对齐 `FortuneAccountModifyCommand`）。
///
/// 【工程约束 / 防误报】
/// 1. 服务端 `FortuneAccountService.java:136` 强制 `setBalance(null)`（编辑态禁止直接篡改实时余额，调余额必须走 `balanceAdjust`）；
/// 2. 服务端使用全量属性更新，编辑任意字段时必须 100% 原样保留并完整回传 `initialBalance`、`icon`、`creditLimit`、`apr`、`billDay`、`repayDay`、`cardNo` 与四向开关，严防仅改名导致 `icon` 或 `initialBalance` 被清空！
@immutable
class FortuneAccountModifyCommand extends Equatable {
  const FortuneAccountModifyCommand({
    required this.accountId,
    required this.groupId,
    required this.accountName,
    required this.accountType,
    required this.currencyCode,
    this.initialBalance,
    this.creditLimit,
    this.apr,
    this.billDay,
    this.repayDay,
    this.cardNo,
    this.icon,
    this.include = true,
    this.enable = true,
    this.canExpense = true,
    this.canIncome = true,
    this.canTransferOut = true,
    this.canTransferIn = true,
    this.sort,
    this.remark = '',
  });

  /// 从既有账户视图对象一键水合全量保真编辑指令（仅覆盖用户显式修改的字段）。
  factory FortuneAccountModifyCommand.fromExisting(
    FortuneAccountVo existing, {
    String? accountName,
    String? currencyCode,
    DecimalMoney? initialBalance,
    DecimalMoney? creditLimit,
    bool clearCreditLimit = false,
    Decimal? apr,
    bool clearApr = false,
    String? billDay,
    bool clearBillDay = false,
    String? repayDay,
    bool clearRepayDay = false,
    String? cardNo,
    bool clearCardNo = false,
    String? icon,
    bool clearIcon = false,
    bool? include,
    bool? enable,
    bool? canExpense,
    bool? canIncome,
    bool? canTransferOut,
    bool? canTransferIn,
    int? sort,
    String? remark,
  }) {
    return FortuneAccountModifyCommand(
      accountId: existing.accountId,
      groupId: existing.groupId,
      accountName: accountName ?? existing.accountName,
      accountType: existing.accountType,
      currencyCode: currencyCode ?? existing.currencyCode,
      initialBalance:
          initialBalance ?? existing.initialBalance ?? existing.balance,
      creditLimit:
          clearCreditLimit ? null : (creditLimit ?? existing.creditLimit),
      apr: clearApr ? null : (apr ?? existing.apr),
      billDay: clearBillDay ? null : (billDay ?? existing.billDay),
      repayDay: clearRepayDay ? null : (repayDay ?? existing.repayDay),
      cardNo: clearCardNo ? null : (cardNo ?? existing.cardNo),
      icon: clearIcon ? null : (icon ?? existing.icon),
      include: include ?? existing.include,
      enable: enable ?? existing.enable,
      canExpense: canExpense ?? existing.canExpense,
      canIncome: canIncome ?? existing.canIncome,
      canTransferOut: canTransferOut ?? existing.canTransferOut,
      canTransferIn: canTransferIn ?? existing.canTransferIn,
      sort: sort ?? existing.sort,
      remark: remark ?? existing.remark,
    );
  }

  final int accountId;
  final int groupId;
  final String accountName;
  final AccountTypeEnum accountType;
  final String currencyCode;
  final DecimalMoney? initialBalance;
  final DecimalMoney? creditLimit;
  final Decimal? apr;
  final String? billDay;
  final String? repayDay;
  final String? cardNo;
  final String? icon;
  final bool include;
  final bool enable;
  final bool canExpense;
  final bool canIncome;
  final bool canTransferOut;
  final bool canTransferIn;
  final int? sort;
  final String remark;

  Map<String, Object?> toValidatedJson() {
    if (accountId <= 0 || groupId <= 0) {
      throw const ValidationFailure('accountId 与 groupId 必须为正整数');
    }
    final String cleanName = accountName.trim();
    if (cleanName.isEmpty) {
      throw const ValidationFailure('账户名称不能为空');
    }
    if (cleanName.runes.length > 50) {
      throw const ValidationFailure('账户名称长度不能超过 50 个字符');
    }
    final String validCurrency =
        SelectOptionDto.requireValidCurrencyCode(currencyCode);
    final String? validIcon =
        BankIconCatalog.validateAndNormalizeOptionalIcon(icon);
    final String cleanRemark = remark.trim();
    if (cleanRemark.runes.length > 512) {
      throw const ValidationFailure('账户备注长度不能超过 512 个字符');
    }
    final String? validBillDay = ServerClockFormatter.normalizeOptionalLocalDate(
      billDay,
      fieldLabel: '账单日',
    );
    final String? validRepayDay =
        ServerClockFormatter.normalizeOptionalLocalDate(
      repayDay,
      fieldLabel: '还款日',
    );
    if (creditLimit != null && creditLimit!.isNegative) {
      throw const ValidationFailure('信用额度不能为负数');
    }
    if (apr != null && apr! < Decimal.zero) {
      throw const ValidationFailure('年化利率 (APR) 不能为负数');
    }

    return <String, Object?>{
      'accountId': accountId,
      'groupId': groupId,
      'accountName': cleanName,
      'accountType': accountType.code,
      'currencyCode': validCurrency,
      'initialBalance': initialBalance == null
          ? null
          : _decimalToWireNumber(initialBalance!.value),
      'creditLimit':
          creditLimit == null ? null : _decimalToWireNumber(creditLimit!.value),
      'apr': apr == null ? null : _decimalToWireNumber(apr!),
      'billDay': validBillDay,
      'repayDay': validRepayDay,
      'cardNo': _normalizeOptionalText(cardNo),
      'icon': validIcon,
      'include': include,
      'enable': enable,
      'canExpense': canExpense,
      'canIncome': canIncome,
      'canTransferOut': canTransferOut,
      'canTransferIn': canTransferIn,
      'sort': sort,
      'remark': cleanRemark,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        accountId,
        groupId,
        accountName,
        accountType,
        currencyCode,
        initialBalance,
        creditLimit,
        apr,
        billDay,
        repayDay,
        cardNo,
        icon,
        include,
        enable,
        canExpense,
        canIncome,
        canTransferOut,
        canTransferIn,
        sort,
        remark,
      ];
}

/// `PATCH /fortune/account/balanceAdjust` 资金账户余额校准请求指令（对齐 `FortuneAccountAdjustCommand.java:22-52`）。
///
/// 【工程约束 / 防误报】
/// 1. 服务端 `@PreAuthorize("@fortune.bookActorPermission(#adjustCommand.getBookId())")` 走**账本级写鉴权**；
/// 2. 四项 `@NotNull` 必填字段：**`bookId`、`accountId`、`balance`、`tradeTime`（`yyyy-MM-dd HH:mm:ss`）** 缺一不可；
/// 3. 全基线客户端前置校验 `title <= 50`（`M0-S6`）、`remark <= 512`（`952d1dd`），越界 0 网络包即时阻断！
@immutable
class FortuneAccountAdjustCommand extends Equatable {
  const FortuneAccountAdjustCommand({
    required this.bookId,
    required this.accountId,
    required this.balance,
    required this.tradeTime,
    this.title,
    this.remark,
  });

  final int bookId;
  final int accountId;
  final DecimalMoney balance;
  final String tradeTime;
  final String? title;
  final String? remark;

  Map<String, Object?> toValidatedJson() {
    if (bookId <= 0) {
      throw const ValidationFailure('余额校准必须指定有效的当前账本 (bookId)');
    }
    if (accountId <= 0) {
      throw const ValidationFailure('余额校准必须指定有效的目标账户 (accountId)');
    }
    final String cleanTime = tradeTime.trim();
    if (!ServerClockFormatter.isValidTradeTime(cleanTime)) {
      throw ValidationFailure(
        '校准交易时间 (tradeTime) 格式必须为 yyyy-MM-dd HH:mm:ss（当前值：$tradeTime）',
      );
    }
    final String? cleanTitle = _normalizeOptionalText(title);
    if (cleanTitle != null && cleanTitle.runes.length > 50) {
      throw const ValidationFailure('余额校准标题 (title) 长度不能超过 50 个字符');
    }
    final String? cleanRemark = _normalizeOptionalText(remark);
    if (cleanRemark != null && cleanRemark.runes.length > 512) {
      throw const ValidationFailure('余额校准备注 (remark) 长度不能超过 512 个字符');
    }

    return <String, Object?>{
      'bookId': bookId,
      'accountId': accountId,
      'balance': _decimalToWireNumber(balance.value),
      'tradeTime': cleanTime,
      'title': ?cleanTitle,
      'remark': ?cleanRemark,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        bookId,
        accountId,
        balance,
        tradeTime,
        title,
        remark,
      ];
}

/// `FortuneAccountRest` 全量 20 个端点客户端 API 服务（同时实现 `L3` `GroupEnabledAccountsLookupPort` 与 `GroupQuickAddAccountsLookupPort`）。
class AccountsApiService
    implements GroupEnabledAccountsLookupPort, GroupQuickAddAccountsLookupPort {
  const AccountsApiService({
    required FortuneApiClient? Function() apiClientProvider,
  }) : _apiClientProvider = apiClientProvider;

  final FortuneApiClient? Function() _apiClientProvider;

  FortuneApiClient _requireClient() {
    final FortuneApiClient? client = _apiClientProvider();
    if (client == null) {
      throw const UnauthenticatedSessionException('尚未建立受认证 HTTPS 节点会话');
    }
    return client;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 1. 读端点（2 条 FortuneAccountRest + 1 条分组净值汇总，均门控 groupVisitorPermission）
  // ══════════════════════════════════════════════════════════════════════════

  /// 1/20 `GET /fortune/account/getPage`（必须显式携带 `groupId` 与布尔 `recycleBin: false/true`！）。
  Future<AccountsPageDto> getAccountPage({
    required int groupId,
    required bool recycleBin,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    int pageNum = 1,
    int pageSize = 200,
    int? accountType,
    bool? enable,
    bool? include,
    String? accountName,
  }) async {
    authorizer.requireGroupVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/account/getPage',
      queryParameters: <String, Object?>{
        'groupId': groupId,
        'recycleBin': recycleBin,
        'pageNum': pageNum,
        'pageSize': pageSize,
        'accountType': ?accountType,
        'enable': ?enable,
        'include': ?include,
        if (accountName != null && accountName.trim().isNotEmpty)
          'accountName': accountName.trim(),
      },
    );
    return _decodeAccountsPage(resp.data);
  }

  /// 2/20 `GET /fortune/account/{groupId}/getEnableList`。
  Future<List<FortuneAccountVo>> getEnabledAccounts(
    int groupId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/account/$groupId/getEnableList',
    );
    return _decodeAccountList(resp.data);
  }

  @override
  Future<List<EnabledAccountOptionDto>> fetchEnabledAccountsForGroup({
    required int groupId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    final List<FortuneAccountVo> list = await getEnabledAccounts(
      groupId,
      authorizer: authorizer,
      targetGroupRole: targetGroupRole,
    );
    return list
        .where((FortuneAccountVo a) => a.enable && !a.recycleBin)
        .map((FortuneAccountVo a) => a.toEnabledOptionDto())
        .toList(growable: false);
  }

  @override
  Future<GroupQuickAddAccountsSnapshot> fetchQuickAddAccountsSnapshot({
    required int groupId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    Set<int> inspectAccountIds = const <int>{},
  }) async {
    final List<FortuneAccountVo> rawEnabled = await getEnabledAccounts(
      groupId,
      authorizer: authorizer,
      targetGroupRole: targetGroupRole,
    );
    final List<EnabledAccountOptionDto> enabledOptions = <EnabledAccountOptionDto>[];
    final Map<int, EnabledAccountOptionDto> allKnown =
        <int, EnabledAccountOptionDto>{};
    for (final FortuneAccountVo vo in rawEnabled) {
      final EnabledAccountOptionDto dto = vo.toEnabledOptionDto();
      allKnown[dto.accountId] = dto;
      if (dto.enable && !dto.recycleBin) {
        enabledOptions.add(dto);
      }
    }

    final bool hasMissingInspectId = inspectAccountIds
        .any((int id) => id > 0 && !allKnown.containsKey(id));
    if (hasMissingInspectId) {
      for (final bool inRecycle in const <bool>[false, true]) {
        try {
          final AccountsPageDto page = await getAccountPage(
            groupId: groupId,
            recycleBin: inRecycle,
            authorizer: authorizer,
            targetGroupRole: targetGroupRole,
          );
          for (final FortuneAccountVo vo in page.rows) {
            final EnabledAccountOptionDto dto = vo.toEnabledOptionDto();
            allKnown[dto.accountId] = dto;
          }
        } on Object {
          // 若最小化测试桩仅挂载 getEnableList，保留 allKnown 既有诊断集合优雅降级
        }
      }
    }

    return GroupQuickAddAccountsSnapshot(
      groupId: groupId,
      enabledAccounts: enabledOptions,
      allKnownAccountsById: allKnown,
    );
  }

  /// 辅助净资产读取 `GET /fortune/include/{groupId}/getFortuneAssetsLiabilities`。
  Future<FortuneAssetsLiabilitiesVo?> tryGetGroupAssetsLiabilities(
    int groupId, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupVisitor(targetGroupRole: targetGroupRole);
    try {
      final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
        '/fortune/include/$groupId/getFortuneAssetsLiabilities',
      );
      final Map<String, Object?>? map = _asObjectMap(resp.data);
      return map == null ? null : FortuneAssetsLiabilitiesVo.fromJson(map);
    } on Object {
      return null;
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 2. 账户级写端点（17 条，统一门控 groupActorPermission：OWNER 与 ACTOR 可用，VISITOR 硬拦）
  // ══════════════════════════════════════════════════════════════════════════

  /// 3/20 `POST /fortune/account/add`（同步双写 `balance + initialBalance`）。
  Future<int?> addAccount(
    FortuneAccountAddCommand command, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupActor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> body = command.toValidatedJson();
    final FortuneApiResponse<Object?> resp = await _requireClient().postJson(
      '/fortune/account/add',
      body: body,
    );
    return _parseInt(resp.data);
  }

  /// 4/20 `PUT /fortune/account/modify`（锁定实时余额，完整回传 `initialBalance`、`icon` 及全部属性）。
  Future<void> modifyAccount(
    FortuneAccountModifyCommand command, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupActor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> body = command.toValidatedJson();
    await _requireClient().putJson(
      '/fortune/account/modify',
      body: body,
    );
  }

  /// 6/20 `PATCH /fortune/account/{groupId}/{accountId}/moveToRecycleBin`。
  Future<void> moveAccountToRecycleBin({
    required int groupId,
    required int accountId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupActor(targetGroupRole: targetGroupRole);
    await _requireClient().patchJson(
      '/fortune/account/$groupId/$accountId/moveToRecycleBin',
    );
  }

  /// 7/20 `DELETE /fortune/account/{groupId}/{accountId}/remove`（从账户回收站彻底删除）。
  Future<void> removeAccountPermanently({
    required int groupId,
    required int accountId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupActor(targetGroupRole: targetGroupRole);
    await _requireClient().deleteJson(
      '/fortune/account/$groupId/$accountId/remove',
    );
  }

  /// 8/20 `PATCH /fortune/account/{groupId}/{accountId}/putBack`（从账户回收站恢复）。
  Future<void> putBackAccount({
    required int groupId,
    required int accountId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupActor(targetGroupRole: targetGroupRole);
    await _requireClient().patchJson(
      '/fortune/account/$groupId/$accountId/putBack',
    );
  }

  /// 9..20/20 `PATCH /fortune/account/{groupId}/{accountId}/{action}`（12 条原子布尔开关统一通道）。
  Future<void> toggleAccountAtomicSwitch({
    required int groupId,
    required int accountId,
    required AccountAtomicSwitchKind action,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireGroupActor(targetGroupRole: targetGroupRole);
    await _requireClient().patchJson(
      '/fortune/account/$groupId/$accountId/${action.wireSuffix}',
    );
  }

  Future<void> setCanExpense({
    required int groupId,
    required int accountId,
    required bool enabled,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) =>
      toggleAccountAtomicSwitch(
        groupId: groupId,
        accountId: accountId,
        action: enabled
            ? AccountAtomicSwitchKind.canExpense
            : AccountAtomicSwitchKind.cannotExpense,
        authorizer: authorizer,
        targetGroupRole: targetGroupRole,
      );

  Future<void> setCanIncome({
    required int groupId,
    required int accountId,
    required bool enabled,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) =>
      toggleAccountAtomicSwitch(
        groupId: groupId,
        accountId: accountId,
        action: enabled
            ? AccountAtomicSwitchKind.canIncome
            : AccountAtomicSwitchKind.cannotIncome,
        authorizer: authorizer,
        targetGroupRole: targetGroupRole,
      );

  Future<void> setCanTransferOut({
    required int groupId,
    required int accountId,
    required bool enabled,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) =>
      toggleAccountAtomicSwitch(
        groupId: groupId,
        accountId: accountId,
        action: enabled
            ? AccountAtomicSwitchKind.canTransferOut
            : AccountAtomicSwitchKind.cannotTransferOut,
        authorizer: authorizer,
        targetGroupRole: targetGroupRole,
      );

  Future<void> setCanTransferIn({
    required int groupId,
    required int accountId,
    required bool enabled,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) =>
      toggleAccountAtomicSwitch(
        groupId: groupId,
        accountId: accountId,
        action: enabled
            ? AccountAtomicSwitchKind.canTransferIn
            : AccountAtomicSwitchKind.cannotTransferIn,
        authorizer: authorizer,
        targetGroupRole: targetGroupRole,
      );

  Future<void> setIncludeAccount({
    required int groupId,
    required int accountId,
    required bool include,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) =>
      toggleAccountAtomicSwitch(
        groupId: groupId,
        accountId: accountId,
        action: include
            ? AccountAtomicSwitchKind.includeAccount
            : AccountAtomicSwitchKind.excludeAccount,
        authorizer: authorizer,
        targetGroupRole: targetGroupRole,
      );

  Future<void> setEnableAccount({
    required int groupId,
    required int accountId,
    required bool enable,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) =>
      toggleAccountAtomicSwitch(
        groupId: groupId,
        accountId: accountId,
        action: enable
            ? AccountAtomicSwitchKind.enable
            : AccountAtomicSwitchKind.disable,
        authorizer: authorizer,
        targetGroupRole: targetGroupRole,
      );

  // ══════════════════════════════════════════════════════════════════════════
  // 3. 账本级余额校准端点（5/20，严格门控 bookActorPermission(#adjustCommand.getBookId())！）
  // ══════════════════════════════════════════════════════════════════════════

  /// 5/20 `PATCH /fortune/account/balanceAdjust`（必传 `bookId, accountId, balance, tradeTime` 四项 `@NotNull` 字段）。
  Future<void> adjustAccountBalance(
    FortuneAccountAdjustCommand command, {
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookActor(targetGroupRole: targetGroupRole);
    final Map<String, Object?> body = command.toValidatedJson();
    await _requireClient().patchJson(
      '/fortune/account/balanceAdjust',
      body: body,
    );
  }

  static AccountsPageDto _decodeAccountsPage(Object? rawData) {
    if (rawData is List) {
      final List<FortuneAccountVo> rows = _decodeAccountList(rawData);
      return AccountsPageDto(rows: rows, total: rows.length);
    }
    final Map<String, Object?>? map = _asObjectMap(rawData);
    if (map == null) {
      return const AccountsPageDto(rows: <FortuneAccountVo>[], total: 0);
    }
    final List<FortuneAccountVo> rows =
        _decodeAccountList(map['rows'] ?? map['records'] ?? map['list']);
    final int total = _parseInt(map['total']) ?? rows.length;
    return AccountsPageDto(rows: rows, total: total);
  }

  static List<FortuneAccountVo> _decodeAccountList(Object? rawList) {
    if (rawList is! Iterable) {
      return const <FortuneAccountVo>[];
    }
    final List<FortuneAccountVo> out = <FortuneAccountVo>[];
    for (final Object? entry in rawList) {
      final Map<String, Object?>? map = _asObjectMap(entry);
      if (map != null) {
        out.add(FortuneAccountVo.fromJson(map));
      }
    }
    return out;
  }
}

Map<String, Object?>? _asObjectMap(Object? raw) {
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

DecimalMoney _parseMoney(Object? raw) {
  if (raw == null) {
    return DecimalMoney.zero;
  }
  final Decimal parsed =
      Decimal.tryParse(raw.toString().trim()) ?? Decimal.zero;
  return DecimalMoney(parsed);
}

DecimalMoney? _parseOptionalMoney(Object? raw) {
  if (raw == null) {
    return null;
  }
  final String text = raw.toString().trim();
  if (text.isEmpty) {
    return null;
  }
  final Decimal? parsed = Decimal.tryParse(text);
  return parsed == null ? null : DecimalMoney(parsed);
}

Decimal? _parseOptionalDecimal(Object? raw) {
  if (raw == null) {
    return null;
  }
  final String text = raw.toString().trim();
  if (text.isEmpty) {
    return null;
  }
  return Decimal.tryParse(text);
}

String? _normalizeOptionalText(Object? raw) {
  if (raw == null) {
    return null;
  }
  final String trimmed = raw.toString().trim();
  return trimmed.isEmpty ? null : trimmed;
}

String? _normalizeWireDate(Object? raw) {
  final String? text = _normalizeOptionalText(raw);
  if (text == null) {
    return null;
  }
  if (text.length >= 10 &&
      ServerClockFormatter.localDateRegex.hasMatch(text.substring(0, 10))) {
    return text.substring(0, 10);
  }
  return text;
}

/// 将 `Decimal` 无损序列化为 JSON 数值（在 IEEE-754 精确整数与常规两位小数区间输出 `num`，超大精度回退字符串防截断）。
Object _decimalToWireNumber(Decimal value) {
  final String plain = value.toString();
  final int? asInt = int.tryParse(plain);
  if (asInt != null) {
    return asInt;
  }
  final double? asDouble = double.tryParse(plain);
  if (asDouble != null &&
      asDouble.isFinite &&
      Decimal.tryParse(asDouble.toString()) == value) {
    return asDouble;
  }
  return plain;
}

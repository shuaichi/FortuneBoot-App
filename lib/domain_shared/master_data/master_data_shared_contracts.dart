import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/rbac/orthogonal_rbac_authorizer.dart';
import 'package:fortuneboot/domain_shared/rbac/rbac_capabilities.dart';
import 'package:meta/meta.dart';

/// 服务端 `SelectOptionsVo(value, label)` 精确双语义映射值对象（对齐《卷 B-02 §4.1》）。
///
/// 【工程约束 / 防误报】
/// - `/fortune/group/getCurrencyTemplate` 返回 `{value: currencyId(如 1/2/33), label: currencyCode(如 "CNY"/"USD")}`：
///   提交 `FortuneGroupAddCommand.defaultCurrency` 或 `FortuneBookAddCommand.defaultCurrency` 时，
///   **必须取 [currencyCode]（源自 `label` 字符串，严禁误传数字 `value`！）**；
/// - `/fortune/group/getBookTemplate` 返回 `{value: templateId(int), label: templateName}`：
///   提交 `bookTemplate` 时，**必须取整型 [intValue]（源自 `value`）**！
@immutable
class SelectOptionDto extends Equatable {
  const SelectOptionDto({
    required this.rawValue,
    required this.label,
    this.intValue,
  });

  factory SelectOptionDto.fromJson(Map<String, Object?> json) {
    final Object? valObj = json['value'];
    final String rawVal = valObj?.toString().trim() ?? '';
    final int? parsedInt = switch (valObj) {
      final int v => v,
      final num v => v.toInt(),
      final String s => int.tryParse(s.trim()),
      _ => null,
    };
    final String rawLabel = json['label']?.toString().trim() ?? '';
    return SelectOptionDto(
      rawValue: rawVal,
      label: rawLabel.isNotEmpty ? rawLabel : rawVal,
      intValue: parsedInt,
    );
  }

  final String rawValue;
  final String label;
  final int? intValue;

  static final RegExp _digitsOnlyRegex = RegExp(r'^\d+$');

  /// 作为币种模板选项消费时，严格提取非数字的 ISO 币种代码（优先 `label`，兼容新服务端 `value` 已是币种代码）。
  String get currencyCode {
    final String cleanLabel = label.trim().toUpperCase();
    if (cleanLabel.isNotEmpty && !_digitsOnlyRegex.hasMatch(cleanLabel)) {
      return cleanLabel;
    }
    final String cleanVal = rawValue.trim().toUpperCase();
    if (cleanVal.isNotEmpty && !_digitsOnlyRegex.hasMatch(cleanVal)) {
      return cleanVal;
    }
    throw ValidationFailure(
      '币种代码格式不正确，请重新选择币种（$rawValue）',
    );
  }

  /// 校验并提取合法非数字币种代码（防御历史脏数字 ID 混入 `defaultCurrency` / `currencyCode`）。
  static String requireValidCurrencyCode(
    String raw, {
    List<SelectOptionDto> templates = const <SelectOptionDto>[],
  }) {
    final String trimmed = raw.trim().toUpperCase();
    if (trimmed.isEmpty) {
      throw const ValidationFailure('请选择或输入有效的币种代码');
    }
    if (_digitsOnlyRegex.hasMatch(trimmed)) {
      for (final SelectOptionDto opt in templates) {
        if (opt.rawValue.trim() == trimmed ||
            '${opt.intValue ?? ""}' == trimmed) {
          return opt.currencyCode;
        }
      }
      throw ValidationFailure(
        '币种代码非法 ($raw)：必须使用标准字母币种代码（如 CNY、USD），严禁传数字 ID',
      );
    }
    if (trimmed.length > 16) {
      throw const ValidationFailure('币种代码长度不能超过 16 个字符');
    }
    return trimmed;
  }

  @override
  List<Object?> get props => <Object?>[rawValue, label, intValue];
}

/// 权威资金账户类型枚举（对齐服务端 v1.9.1 `AccountTypeEnum`：`1 活期 / 2 信用 / 3 资产 / 4 贷款 / 5 定期存款受管总账`）。
enum AccountTypeEnum {
  current(1, 'CURRENT', '活期账户', 'Checking & Cash', false),
  credit(2, 'CREDIT', '信用账户', 'Credit Cards', true),
  asset(3, 'ASSET', '资产账户', 'Investments & Assets', false),
  loan(4, 'LOAN', '贷款账户', 'Loans & Liabilities', true),
  fixedDeposit(5, 'FIXED_DEPOSIT', '定期存款', 'Fixed Deposit', false);

  const AccountTypeEnum(
    this.code,
    this.wireName,
    this.labelZh,
    this.labelEn,
    this.isLiability,
  );

  final int code;
  final String wireName;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String languageCode) =>
      CompiledLocaleCatalog.t(languageCode, 'domain.account_type.$code');

  /// 是否属于负债类账户（`2 信用` 与 `4 贷款`）。
  final bool isLiability;

  /// 是否属于服务端自动托管的只读总账科目（`5 定期存款`，禁止手动记账/余额校准/删除以避免 `33019` 拦截）。
  bool get isManagedReadOnly => this == AccountTypeEnum.fixedDeposit;

  /// 允许用户在客户端手动创建的账户类型集合（自动排除 `accountType == 5` 受管定期存款科目）。
  static List<AccountTypeEnum> get manualCreatableValues => values
      .where((AccountTypeEnum t) => !t.isManagedReadOnly)
      .toList(growable: false);

  static AccountTypeEnum fromCode(int? code) {
    return switch (code) {
      1 => AccountTypeEnum.current,
      2 => AccountTypeEnum.credit,
      3 => AccountTypeEnum.asset,
      4 => AccountTypeEnum.loan,
      5 => AccountTypeEnum.fixedDeposit,
      _ => AccountTypeEnum.current,
    };
  }
}

/// 账本四向默认账户绑定槽位枚举（对齐 `FortuneBookModifyCommand` 四向默认账户字段）。
enum DefaultBookAccountSlot {
  expense('defaultExpenseAccountId', '默认支出账户', 'Default Expense Account'),
  income('defaultIncomeAccountId', '默认收入账户', 'Default Income Account'),
  transferOut('defaultTransferOutAccountId', '默认转出账户', 'Default Transfer-Out'),
  transferIn('defaultTransferInAccountId', '默认转入账户', 'Default Transfer-In');

  const DefaultBookAccountSlot(this.jsonFieldKey, this.labelZh, this.labelEn);

  final String jsonFieldKey;
  final String labelZh;
  final String labelEn;

  String labelForLocale(String languageCode) {
    final String slotKey = switch (this) {
      DefaultBookAccountSlot.expense => 'domain.book_slot.expense',
      DefaultBookAccountSlot.income => 'domain.book_slot.income',
      DefaultBookAccountSlot.transferOut => 'domain.book_slot.transfer_out',
      DefaultBookAccountSlot.transferIn => 'domain.book_slot.transfer_in',
    };
    return CompiledLocaleCatalog.t(languageCode, slotKey);
  }
}

/// `L3` 跨特性轻量账户摘要（供 `groups_books` 绑定四向默认户、`bills` 筛选与 `quick_add` 选户及撤权诊断共享，严守 `L2` 零横向导入）。
@immutable
class EnabledAccountOptionDto extends Equatable {
  EnabledAccountOptionDto({
    required this.accountId,
    required this.groupId,
    required this.accountName,
    required this.accountType,
    this.currencyCode = 'CNY',
    DecimalMoney? balance,
    this.canExpense = true,
    this.canIncome = true,
    this.canTransferOut = true,
    this.canTransferIn = true,
    this.enable = true,
    this.include = true,
    this.recycleBin = false,
    this.icon,
    this.cardNo,
  }) : balance = balance ?? DecimalMoney.zero;

  factory EnabledAccountOptionDto.fromJson(Map<String, Object?> json) {
    final String rawCurr = (json['currencyCode'] ?? json['currency'])
            ?.toString()
            .trim()
            .toUpperCase() ??
        '';
    final Decimal parsedBalance =
        Decimal.tryParse(json['balance']?.toString().trim() ?? '0') ??
            Decimal.zero;
    return EnabledAccountOptionDto(
      accountId: _parseFlexibleInt(json['accountId'] ?? json['id']) ?? 0,
      groupId: _parseFlexibleInt(json['groupId']) ?? 0,
      accountName:
          (json['accountName'] ?? json['name'])?.toString().trim() ?? '',
      accountType: AccountTypeEnum.fromCode(
        _parseFlexibleInt(json['accountType']),
      ),
      currencyCode: rawCurr.isEmpty ? 'CNY' : rawCurr,
      balance: DecimalMoney(parsedBalance),
      canExpense: _parseFlexibleBool(json['canExpense'], fallback: true),
      canIncome: _parseFlexibleBool(json['canIncome'], fallback: true),
      canTransferOut:
          _parseFlexibleBool(json['canTransferOut'], fallback: true),
      canTransferIn: _parseFlexibleBool(json['canTransferIn'], fallback: true),
      enable: _parseFlexibleBool(json['enable'], fallback: true),
      include: _parseFlexibleBool(json['include'], fallback: true),
      recycleBin: _parseFlexibleBool(json['recycleBin'], fallback: false),
      icon: json['icon']?.toString().trim(),
      cardNo: json['cardNo']?.toString().trim(),
    );
  }

  final int accountId;
  final int groupId;
  final String accountName;
  final AccountTypeEnum accountType;
  final String currencyCode;
  final DecimalMoney balance;
  final bool canExpense;
  final bool canIncome;
  final bool canTransferOut;
  final bool canTransferIn;
  final bool enable;
  final bool include;
  final bool recycleBin;
  final String? icon;
  final String? cardNo;

  bool supportsSlot(DefaultBookAccountSlot slot) {
    return switch (slot) {
      DefaultBookAccountSlot.expense => canExpense,
      DefaultBookAccountSlot.income => canIncome,
      DefaultBookAccountSlot.transferOut => canTransferOut,
      DefaultBookAccountSlot.transferIn => canTransferIn,
    };
  }

  /// 判断账户在给定 `billType` 与角色槽位（主账户 vs 转入目标账户）下是否满足方向权限与启用状态。
  bool supportsQuickAddDirection(
    int billType, {
    bool isTransferTarget = false,
  }) {
    if (!enable || recycleBin || accountType.isManagedReadOnly) {
      return false;
    }
    if (isTransferTarget) {
      return canTransferIn;
    }
    return switch (billType) {
      3 => canTransferOut,
      1 || 7 || 9 || 12 => canExpense,
      2 || 5 || 8 || 10 || 11 => canIncome,
      13 => canIncome || canExpense,
      _ => false,
    };
  }

  /// 返回指定记账方向所需的中文权限项名称（供撤权绯红原位锁定提示精确说明）。
  static String requiredPermissionLabelZh(
    int billType, {
    bool isTransferTarget = false,
  }) {
    if (isTransferTarget) {
      return '允许转入';
    }
    return switch (billType) {
      3 => '允许转出',
      1 || 7 || 9 || 12 => '允许支出',
      2 || 5 || 8 || 10 || 11 => '允许收入',
      _ => '可用记账',
    };
  }

  static String requiredPermissionLabelForLocale(
    int billType, {
    required String languageCode,
    bool isTransferTarget = false,
  }) {
    if (!languageCode.trim().toLowerCase().startsWith('en')) {
      return requiredPermissionLabelZh(
        billType,
        isTransferTarget: isTransferTarget,
      );
    }
    if (isTransferTarget) {
      return 'Allow Transfer In';
    }
    return switch (billType) {
      3 => 'Allow Transfer Out',
      1 || 7 || 9 || 12 => 'Allow Expense',
      2 || 5 || 8 || 10 || 11 => 'Allow Income',
      _ => 'Available for Entry',
    };
  }

  @override
  List<Object?> get props => <Object?>[
        accountId,
        groupId,
        accountName,
        accountType,
        currencyCode,
        balance,
        canExpense,
        canIncome,
        canTransferOut,
        canTransferIn,
        enable,
        include,
        recycleBin,
        icon,
        cardNo,
      ];
}

/// 分组级记账账户全集快照（包含当前启用账户列表 + 含已停用/已移入回收站在内的全量账户字典，供编辑/复制撤权账户精准诊断）。
@immutable
class GroupQuickAddAccountsSnapshot extends Equatable {
  GroupQuickAddAccountsSnapshot({
    required this.groupId,
    List<EnabledAccountOptionDto> enabledAccounts =
        const <EnabledAccountOptionDto>[],
    Map<int, EnabledAccountOptionDto> allKnownAccountsById =
        const <int, EnabledAccountOptionDto>{},
  })  : enabledAccounts =
            List<EnabledAccountOptionDto>.unmodifiable(enabledAccounts),
        allKnownAccountsById =
            Map<int, EnabledAccountOptionDto>.unmodifiable(
              allKnownAccountsById,
            );

  static const GroupQuickAddAccountsSnapshot empty =
      GroupQuickAddAccountsSnapshot._empty();

  const GroupQuickAddAccountsSnapshot._empty()
      : groupId = 0,
        enabledAccounts = const <EnabledAccountOptionDto>[],
        allKnownAccountsById = const <int, EnabledAccountOptionDto>{};

  final int groupId;
  final List<EnabledAccountOptionDto> enabledAccounts;
  final Map<int, EnabledAccountOptionDto> allKnownAccountsById;

  @override
  List<Object?> get props =>
      <Object?>[groupId, enabledAccounts, allKnownAccountsById];
}

/// `L3` 跨特性读取同分组已启用账户列表抽象端口（由 `L2 accounts` 实现、`L1 app` 注入 `L2 groups_books / bills`，零横向 `import`）。
abstract interface class GroupEnabledAccountsLookupPort {
  Future<List<EnabledAccountOptionDto>> fetchEnabledAccountsForGroup({
    required int groupId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  });
}

/// `L3` 跨特性读取同分组记账账户与停用/回收站撤权诊断快照端口（由 `L2 accounts` 实现、`L1 app` 注入 `L2 quick_add`）。
abstract interface class GroupQuickAddAccountsLookupPort {
  Future<GroupQuickAddAccountsSnapshot> fetchQuickAddAccountsSnapshot({
    required int groupId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
    Set<int> inspectAccountIds = const <int>{},
  });
}

/// `L3` 跨特性读取外币兑账本本位币实时参考汇率端口（由 `L2 currencies` 实现、`L1 app` 注入 `L2 quick_add`，零 `double` 运算）。
abstract interface class FxReferenceRateLookupPort {
  Future<Decimal?> lookupReferenceRate({
    required String fromCurrency,
    required String toCurrency,
  });
}

/// 跨分组/跨账本草稿归航预检 ① 目标作用域治理快照（对齐《卷 C-01 §8.2 图 8B》与《卷 A-02 §4.3》）。
@immutable
class GroupBookHomingGovernanceSnapshot extends Equatable {
  const GroupBookHomingGovernanceSnapshot({
    required this.groupId,
    required this.bookId,
    this.groupName = '',
    this.bookName = '',
    this.bookDefaultCurrency = 'CNY',
    this.groupRole,
    this.groupEnabled = true,
    this.bookExists = true,
    this.bookEnabled = true,
    this.bookInRecycleBin = false,
  });

  final int groupId;
  final int bookId;
  final String groupName;
  final String bookName;
  final String bookDefaultCurrency;
  final GroupRole? groupRole;
  final bool groupEnabled;
  final bool bookExists;
  final bool bookEnabled;
  final bool bookInRecycleBin;

  bool get isVisitorReadOnly => groupRole == GroupRole.visitor;

  bool get hasBookWritePermission =>
      groupRole != null &&
      BookPermission.fromGroupRole(groupRole).canWriteBillsAndOrders;

  /// 归航预检 ① 通过充要条件：拥有目标分组/账本写权限（`OWNER/ACTOR`），且分组与账本均处于启用非回收站状态。
  bool get passesWriteAndActiveCheck =>
      hasBookWritePermission &&
      groupEnabled &&
      bookExists &&
      bookEnabled &&
      !bookInRecycleBin;

  @override
  List<Object?> get props => <Object?>[
        groupId,
        bookId,
        groupName,
        bookName,
        bookDefaultCurrency,
        groupRole,
        groupEnabled,
        bookExists,
        bookEnabled,
        bookInRecycleBin,
      ];
}

/// `L3` 跨分组/跨账本归航写权限与启用态查询端口（由 `L2 groups_books` 实现、`L1 app` 注入 `L2 quick_add`，零横向导入）。
abstract interface class GroupBookScopeGovernanceLookupPort {
  Future<GroupBookHomingGovernanceSnapshot> inspectGroupBookScope({
    required int groupId,
    required int bookId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? fallbackGroupRole,
    String fallbackCurrency = 'CNY',
  });
}

/// 仓库内置 19 张银行/支付 PNG 品牌图标与标准 Iconify 键名目录（纯领域数据，零野生颜色，精确映射 `assets/images/banks/*.png`）。
@immutable
class BankIconDescriptor extends Equatable {
  const BankIconDescriptor({
    required this.iconKey,
    required this.shortLabelZh,
    required this.fullNameZh,
    required this.assetPath,
    this.keywords = const <String>[],
    this.binPrefixes = const <String>[],
  });

  final String iconKey;
  final String shortLabelZh;
  final String fullNameZh;
  final String assetPath;
  final List<String> keywords;
  final List<String> binPrefixes;

  String get shortLabelEn => switch (iconKey) {
        'huabei' => 'HB',
        'baitiao' => 'BT',
        'yunshanfu' => 'UP',
        'qqwallet' => 'QQ',
        'alipay' => 'ALI',
        'wechat' => 'WX',
        _ => iconKey.toUpperCase(),
      };

  String get fullNameEn => switch (iconKey) {
        'huabei' => 'Ant Huabei',
        'baitiao' => 'JD Baitiao',
        'yunshanfu' => 'UnionPay QuickPass',
        'qqwallet' => 'QQ Wallet',
        'alipay' => 'Alipay',
        'wechat' => 'WeChat Pay',
        'adbc' => 'Agricultural Development Bank of China',
        'abc' => 'Agricultural Bank of China',
        'pbc' => "People's Bank of China",
        'cdb' => 'China Development Bank',
        'eximbank' => 'Export-Import Bank of China',
        'icbc' => 'ICBC',
        'ccb' => 'China Construction Bank',
        'boc' => 'Bank of China',
        'bocom' => 'Bank of Communications',
        'cmb' => 'China Merchants Bank',
        'ceb' => 'China Everbright Bank',
        'psbc' => 'Postal Savings Bank of China',
        'lyb' => 'Bank of Luoyang',
        _ => iconKey.toUpperCase(),
      };

  String shortLabelForLocale(String languageCode) =>
      languageCode.trim().toLowerCase().startsWith('en')
          ? shortLabelEn
          : shortLabelZh;

  String fullNameForLocale(String languageCode) =>
      languageCode.trim().toLowerCase().startsWith('en')
          ? fullNameEn
          : fullNameZh;

  @override
  List<Object?> get props => <Object?>[iconKey, shortLabelZh, assetPath];
}

@immutable
final class BankIconCatalog {
  const BankIconCatalog({this.maxAllowedLength = maxIconKeyLength});

  static const int maxIconKeyLength = 64;

  final int maxAllowedLength;

  /// 仓库 `assets/images/banks/*.png` 全量 19 张受控内置品牌图标（更具体的名称排在前面以保障关键词匹配优先级）。
  static const List<BankIconDescriptor> builtIn19BankIcons =
      <BankIconDescriptor>[
    BankIconDescriptor(
      iconKey: 'huabei',
      shortLabelZh: '花呗',
      fullNameZh: '蚂蚁花呗',
      assetPath: 'assets/images/banks/huabei.png',
      keywords: <String>['花呗', '借呗'],
    ),
    BankIconDescriptor(
      iconKey: 'yuebao',
      shortLabelZh: '余额宝',
      fullNameZh: '天弘余额宝',
      assetPath: 'assets/images/banks/yuebao.png',
      keywords: <String>['余额宝'],
    ),
    BankIconDescriptor(
      iconKey: 'mybank',
      shortLabelZh: '网商',
      fullNameZh: '网商银行',
      assetPath: 'assets/images/banks/mybank.png',
      keywords: <String>['网商银行', '网商'],
    ),
    BankIconDescriptor(
      iconKey: 'zhima',
      shortLabelZh: '芝麻',
      fullNameZh: '芝麻信用',
      assetPath: 'assets/images/banks/zhima.png',
      keywords: <String>['芝麻信用', '芝麻'],
    ),
    BankIconDescriptor(
      iconKey: 'alipay',
      shortLabelZh: '支付宝',
      fullNameZh: '支付宝',
      assetPath: 'assets/images/banks/alipay.png',
      keywords: <String>['支付宝', 'ALIPAY'],
    ),
    BankIconDescriptor(
      iconKey: 'wechat',
      shortLabelZh: '微信',
      fullNameZh: '微信支付',
      assetPath: 'assets/images/banks/wechat.png',
      keywords: <String>['微信支付', '微信', 'WECHAT'],
    ),
    BankIconDescriptor(
      iconKey: 'adbc',
      shortLabelZh: '农发',
      fullNameZh: '中国农业发展银行',
      assetPath: 'assets/images/banks/adbc.png',
      keywords: <String>['农业发展银行', '农发行', '农发', 'ADBC'],
    ),
    BankIconDescriptor(
      iconKey: 'abc',
      shortLabelZh: '农行',
      fullNameZh: '中国农业银行',
      assetPath: 'assets/images/banks/abc.png',
      keywords: <String>['农业银行', '农行', 'ABC'],
      binPrefixes: <String>['622848', '622845'],
    ),
    BankIconDescriptor(
      iconKey: 'pbc',
      shortLabelZh: '人行',
      fullNameZh: '中国人民银行',
      assetPath: 'assets/images/banks/pbc.png',
      keywords: <String>['中国人民银行', '人民银行', '人行', 'PBC'],
    ),
    BankIconDescriptor(
      iconKey: 'cdb',
      shortLabelZh: '国开',
      fullNameZh: '国家开发银行',
      assetPath: 'assets/images/banks/cdb.png',
      keywords: <String>['国家开发银行', '国开行', '国开', 'CDB'],
    ),
    BankIconDescriptor(
      iconKey: 'eximbank',
      shortLabelZh: '口行',
      fullNameZh: '中国进出口银行',
      assetPath: 'assets/images/banks/eximbank.png',
      keywords: <String>['进出口银行', '进出口', 'EXIM'],
    ),
    BankIconDescriptor(
      iconKey: 'icbc',
      shortLabelZh: '工行',
      fullNameZh: '中国工商银行',
      assetPath: 'assets/images/banks/icbc.png',
      keywords: <String>['工商银行', '工行', '工商', 'ICBC'],
      binPrefixes: <String>['622202', '622208', '621226'],
    ),
    BankIconDescriptor(
      iconKey: 'ccb',
      shortLabelZh: '建行',
      fullNameZh: '中国建设银行',
      assetPath: 'assets/images/banks/ccb.png',
      keywords: <String>['建设银行', '建行', '建设', 'CCB'],
      binPrefixes: <String>['621700', '622280', '436742'],
    ),
    BankIconDescriptor(
      iconKey: 'boc',
      shortLabelZh: '中行',
      fullNameZh: '中国银行',
      assetPath: 'assets/images/banks/boc.png',
      keywords: <String>['中国银行', '中行', 'BOC'],
      binPrefixes: <String>['621661', '621660', '456351'],
    ),
    BankIconDescriptor(
      iconKey: 'bocom',
      shortLabelZh: '交行',
      fullNameZh: '交通银行',
      assetPath: 'assets/images/banks/bocom.png',
      keywords: <String>['交通银行', '交行', 'BOCOM'],
      binPrefixes: <String>['622260', '621002'],
    ),
    BankIconDescriptor(
      iconKey: 'cmb',
      shortLabelZh: '招行',
      fullNameZh: '招商银行',
      assetPath: 'assets/images/banks/cmb.png',
      keywords: <String>['招商银行', '招行', '招商', 'CMB'],
      binPrefixes: <String>['622588', '622580', '622576', '439225'],
    ),
    BankIconDescriptor(
      iconKey: 'ceb',
      shortLabelZh: '光大',
      fullNameZh: '中国光大银行',
      assetPath: 'assets/images/banks/ceb.png',
      keywords: <String>['光大银行', '光大', 'CEB'],
      binPrefixes: <String>['622666', '622655'],
    ),
    BankIconDescriptor(
      iconKey: 'psbc',
      shortLabelZh: '邮储',
      fullNameZh: '中国邮政储蓄银行',
      assetPath: 'assets/images/banks/psbc.png',
      keywords: <String>['邮政储蓄', '邮储银行', '邮储', 'PSBC'],
      binPrefixes: <String>['621799', '622150'],
    ),
    BankIconDescriptor(
      iconKey: 'lyb',
      shortLabelZh: '洛行',
      fullNameZh: '洛阳银行',
      assetPath: 'assets/images/banks/lyb.png',
      keywords: <String>['洛阳银行', 'LYB'],
    ),
  ];

  /// 常用标准 Iconify 图标键预设（均满足 `<= 64` 字符约束）。
  static const List<String> commonIconifyKeys = <String>[
    'mdi:wallet-outline',
    'mdi:credit-card-outline',
    'mdi:piggy-bank-outline',
    'mdi:bank-outline',
    'mdi:cash-multiple',
  ];

  static BankIconDescriptor? findByIconKey(String? rawIcon) {
    if (rawIcon == null || rawIcon.trim().isEmpty) {
      return null;
    }
    final String normalized = rawIcon.trim().toLowerCase();
    for (final BankIconDescriptor item in builtIn19BankIcons) {
      if (item.iconKey == normalized ||
          item.assetPath.toLowerCase() == normalized) {
        return item;
      }
    }
    return null;
  }

  static BankIconDescriptor? inferFromNameOrCardNo({
    String? accountName,
    String? cardNo,
  }) {
    final String cleanName = (accountName ?? '').trim();
    if (cleanName.isNotEmpty) {
      final String upper = cleanName.toUpperCase();
      for (final BankIconDescriptor brand in builtIn19BankIcons) {
        for (final String kw in brand.keywords) {
          if (cleanName.contains(kw) || upper.contains(kw.toUpperCase())) {
            return brand;
          }
        }
      }
    }
    final String digits = (cardNo ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 6) {
      final String prefix6 = digits.substring(0, 6);
      for (final BankIconDescriptor brand in builtIn19BankIcons) {
        for (final String bin in brand.binPrefixes) {
          if (prefix6.startsWith(bin)) {
            return brand;
          }
        }
      }
    }
    return null;
  }

  static String? validateAndNormalizeOptionalIcon(String? rawIcon) {
    if (rawIcon == null) {
      return null;
    }
    final String trimmed = rawIcon.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (trimmed.runes.length > maxIconKeyLength) {
      throw const ValidationFailure('图标键名长度不能超过 64 个字符');
    }
    return trimmed;
  }
}

/// 单实例 `serverTimezone` 秒级日期时间与 `LocalDate` 格式化校验器。
@immutable
final class ServerClockFormatter {
  const ServerClockFormatter({this.serverTimezone = 'Asia/Shanghai'});

  final String serverTimezone;

  static final RegExp secondPrecisionDateTimeRegex =
      RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$');

  static final RegExp localDateRegex = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  String formatNow({DateTime? utcInstantOverride}) =>
      formatNowInServerTimezone(
        serverTimezone: serverTimezone,
        utcInstantOverride: utcInstantOverride,
      );

  static Duration resolveFixedOffsetForTimezone(String serverTimezone) {
    final String tz = serverTimezone.trim();
    return switch (tz) {
      'UTC' || 'Etc/UTC' || 'GMT' => Duration.zero,
      'Asia/Tokyo' || 'Asia/Seoul' => const Duration(hours: 9),
      'Europe/London' => Duration.zero,
      'Europe/Berlin' || 'Europe/Paris' => const Duration(hours: 1),
      'America/New_York' => const Duration(hours: -5),
      'America/Los_Angeles' => const Duration(hours: -8),
      _ => const Duration(hours: 8),
    };
  }

  static String formatNowInServerTimezone({
    String serverTimezone = 'Asia/Shanghai',
    DateTime? utcInstantOverride,
  }) {
    final DateTime utcNow = (utcInstantOverride ?? DateTime.now()).toUtc();
    final DateTime shifted =
        utcNow.add(resolveFixedOffsetForTimezone(serverTimezone));
    return formatDateTimeToSecond(shifted);
  }

  static String formatDateTimeToSecond(DateTime dt) {
    final String y = dt.year.toString().padLeft(4, '0');
    final String m = dt.month.toString().padLeft(2, '0');
    final String d = dt.day.toString().padLeft(2, '0');
    final String hh = dt.hour.toString().padLeft(2, '0');
    final String mm = dt.minute.toString().padLeft(2, '0');
    final String ss = dt.second.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm:$ss';
  }

  static bool isValidTradeTime(String raw) =>
      secondPrecisionDateTimeRegex.hasMatch(raw.trim());

  /// 校验或规范化账户 `billDay` / `repayDay`（支持完整 `"yyyy-MM-dd"`，或输入纯日数 `"1".."28"` 自动锚定当月 `LocalDate`）。
  static String? normalizeOptionalLocalDate(
    String? raw, {
    String fieldLabel = '日期',
    DateTime? referenceDate,
  }) {
    if (raw == null) {
      return null;
    }
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (localDateRegex.hasMatch(trimmed)) {
      return trimmed;
    }
    final int? dayOnly = int.tryParse(trimmed);
    if (dayOnly != null && dayOnly >= 1 && dayOnly <= 31) {
      final DateTime ref = referenceDate ?? DateTime.now().toUtc();
      final int maxDayInMonth = DateTime(ref.year, ref.month + 1, 0).day;
      final int clampedDay = dayOnly > maxDayInMonth ? maxDayInMonth : dayOnly;
      final String y = ref.year.toString().padLeft(4, '0');
      final String m = ref.month.toString().padLeft(2, '0');
      final String d = clampedDay.toString().padLeft(2, '0');
      return '$y-$m-$d';
    }
    throw ValidationFailure('$fieldLabel 格式必须为 yyyy-MM-dd（例如 2026-12-15）');
  }
}

int? _parseFlexibleInt(Object? raw) {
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

bool _parseFlexibleBool(Object? raw, {required bool fallback}) {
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
